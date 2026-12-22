import Foundation
import Testing
@testable import IATCore

/// The example files at the top of the repository, which the README points researchers to.
private func example(_ name: String) throws -> Data {
    let root = URL(fileURLWithPath: #filePath)   // …/IATCore/Tests/IATCoreTests/ImportTests.swift
        .deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
    return try Data(contentsOf: root.appending(path: "examples/\(name)"))
}

/// The example test as JSON, changed by `edit`.
private func edited(_ name: String = "coffee-tea.json", _ edit: (inout [String: Any]) -> Void) throws -> Data {
    var json = try JSONSerialization.jsonObject(with: example(name)) as! [String: Any]
    edit(&json)
    return try JSONSerialization.data(withJSONObject: json)
}

private func problems(of data: Data, reservedIDs: Set<String> = []) -> [String] {
    do {
        _ = try TestImport.read(data, reservedIDs: reservedIDs)
        return []
    } catch let error as ImportError {
        return error.messages
    } catch {
        return ["unexpected error: \(error)"]
    }
}

@Suite("Importing a test")
struct ImportTests {
    @Test func theBundledDefinitionsHaveNoProblems() throws {
        for definition in try TestDefinition.allBundled() {
            #expect(definition.problems() == [], "\(definition.id)")
        }
    }

    @Test func readsTheExampleDefinition() throws {
        let data = try example("coffee-tea.json")
        let test = try TestImport.read(data)
        #expect(test.id == "example-coffee-tea")
        #expect(test.study == nil)
        #expect(test.definition.languages == ["en"])
        #expect(test.definition.targets.map(\.id) == ["coffee", "tea"])
        #expect(test.definition.displayName(in: "it") == "Coffee – Tea IAT (example)")
        #expect(test.sha256 == TestImport.sha256(data))
        #expect(test.sha256.wholeMatch(of: /[0-9a-f]{64}/) != nil)
    }

    @Test func readsTheExampleStudyWithItsSettings() throws {
        let test = try TestImport.read(try example("coffee-tea-study.json"))
        #expect(test.id == "example-coffee-tea-study")
        #expect(test.study == StudySettings(name: "Coffee and tea, pilot",
                                            showScoreToParticipant: false, pairingOrder: .referenceFirst))
    }

    @Test func aStudyMayLeaveSettingsOut() throws {
        let data = try edited("coffee-tea-study.json") {
            $0["showScoreToParticipant"] = nil
            $0["pairingOrder"] = nil
            $0["name"] = nil
        }
        #expect(try TestImport.read(data).study == StudySettings())
    }

    @Test func theDigestIsSHA256OfTheFile() {
        // The well-known digests of the empty string and of "abc".
        #expect(TestImport.sha256(Data()) == "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
        #expect(TestImport.sha256(Data("abc".utf8)) == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
    }

    @Test func anImportedTestRunsAndScores() throws {
        let definition = try TestImport.read(try example("coffee-tea.json")).definition
        var rng = SeededGenerator(seed: 3)
        var session = Session(definition: definition, plan: SessionPlan(definition: definition, using: &rng))
        #expect(session.plan.trialCount == 180)
        var clock = 10.0
        while !session.isFinished {
            if case .instructions = session.phase { session.startBlock(); continue }
            guard case let .trial(block, _) = session.phase, let trial = session.currentTrial else { break }
            session.stimulusShown(at: clock)
            clock += block >= 5 ? 0.9 : 0.6
            clock += Double(session.records.count % 5) * 0.01
            session.respond(trial.correctSide, at: clock)
        }
        let score = try session.score()
        #expect(score.isValid)
        #expect(abs(score.d ?? 0) > 0.65)
    }

    // MARK: Files that are not tests

    @Test func rejectsWhatIsNotJSON() {
        #expect(throws: ImportError.self) { try TestImport.read(Data("not json".utf8)) }
        #expect(problems(of: Data("[1, 2]".utf8)) == ["The file is not valid JSON: the file must contain one JSON object"])
    }

    @Test func rejectsOtherJSONFiles() {
        #expect(problems(of: Data(#"{"name": "x"}"#.utf8)).first == "The file has no “format” value.")
        #expect(problems(of: Data(#"{"format": "open-tests/iat-session", "formatVersion": 1}"#.utf8)).first
                == "The file's format is “open-tests/iat-session”.")
    }

    @Test func rejectsANewerFormatVersion() throws {
        let data = try edited { $0["formatVersion"] = 2 }
        #expect(throws: ImportError.unsupportedVersion(format: "open-tests/iat-definition", version: 2)) {
            try TestImport.read(data)
        }
    }

    @Test func rejectsAFileThatIsTooLarge() {
        let data = Data(repeating: 0x20, count: TestImport.maxFileBytes + 1)
        #expect(throws: ImportError.tooLarge(bytes: data.count)) { try TestImport.read(data) }
    }

    // MARK: Values missing or of the wrong kind

    @Test func namesTheMissingValue() throws {
        let data = try edited {
            var texts = $0["texts"] as! [String: Any]
            var english = texts["en"] as! [String: Any]
            english["title"] = nil
            texts["en"] = english
            $0["texts"] = texts
        }
        #expect(problems(of: data) == ["In “texts”, “en”: “title” is missing."])
    }

    @Test func namesTheValueOfTheWrongKind() throws {
        let data = try edited {
            var blocks = $0["blocks"] as! [[String: Any]]
            blocks[2]["trials"] = "twenty"
            $0["blocks"] = blocks
        }
        #expect(problems(of: data) == ["In “blocks”, item 3, “trials”: the value should be a whole number."])
    }

    @Test func namesAnUnknownSlot() throws {
        let data = try edited {
            var blocks = $0["blocks"] as! [[String: Any]]
            blocks[0]["left"] = ["T3"]
            $0["blocks"] = blocks
        }
        #expect(problems(of: data) == ["In “blocks”, item 1, “left”, item 1: the value is not one of the allowed ones."])
    }

    // MARK: Definitions that cannot work

    @Test func listsEveryProblemAtOnce() throws {
        let data = try edited {
            $0["id"] = "Coffee Tea"
            $0["interTrialIntervalMs"] = 60_000
            var blocks = $0["blocks"] as! [[String: Any]]
            blocks[3]["trials"] = 42
            $0["blocks"] = blocks
        }
        #expect(problems(of: data) == [
            "the id “Coffee Tea” must be 1 to 64 lowercase letters, digits or hyphens, starting with a letter or digit",
            "block 4: 42 trials can't be split evenly over 4 categories",
            "interTrialIntervalMs must be between 0 and 5000",
        ])
    }

    @Test(arguments: ["../../evil", "a/b", "", ".hidden", "UPPER", String(repeating: "a", count: 65)])
    func rejectsIdsThatAreNotSafeFileNames(id: String) throws {
        let data = try edited { $0["id"] = id }
        #expect(problems(of: data).count == 1)
        #expect(problems(of: data).first?.hasPrefix("the id “") == true)
    }

    @Test func rejectsTheIdOfABundledTest() throws {
        let data = try edited { $0["id"] = "gender-career" }
        #expect(problems(of: data, reservedIDs: ["gender-career"])
                == ["the id “gender-career” belongs to a test that comes with the app; choose another id"])
        #expect(problems(of: data) == [])
    }

    @Test func rejectsAWordInTwoCategoriesAndNamesIt() throws {
        let data = try edited {
            var categories = $0["categories"] as! [[String: Any]]
            var stimuli = categories[1]["stimuli"] as! [String: [String]]
            stimuli["en"]![0] = "Espresso"
            categories[1]["stimuli"] = stimuli
            $0["categories"] = categories
        }
        #expect(problems(of: data) == ["a stimulus appears in more than one category in en: “Espresso” (coffee and tea)"])
    }

    @Test func rejectsAWordListedTwice() throws {
        let data = try edited {
            var categories = $0["categories"] as! [[String: Any]]
            var stimuli = categories[0]["stimuli"] as! [String: [String]]
            stimuli["en"]![1] = "Espresso"
            categories[0]["stimuli"] = stimuli
            $0["categories"] = categories
        }
        #expect(problems(of: data) == ["category coffee lists “Espresso” twice in en"])
    }

    @Test func rejectsScoringPairsThatDoNotReverseThePairing() throws {
        let data = try edited {
            var scoring = $0["scoring"] as! [String: Any]
            scoring["pairs"] = [[3, 4], [6, 7]]
            $0["scoring"] = scoring
        }
        #expect(problems(of: data) == [
            "scoring pair 3 and 4: the second block must reverse the pairing of the first",
            "scoring pair 6 and 7: the second block must reverse the pairing of the first",
            "the first blocks of all scoring pairs must show the same pairing",
        ])
    }

    @Test func rejectsABlockInTwoScoringPairs() throws {
        let data = try edited {
            var scoring = $0["scoring"] as! [String: Any]
            scoring["pairs"] = [[3, 6], [3, 7]]
            $0["scoring"] = scoring
        }
        #expect(problems(of: data) == ["a block can be in one scoring pair only"])
    }

    @Test func rejectsScoringLimitsThatMakeNoSense() throws {
        let data = try edited {
            var scoring = $0["scoring"] as! [String: Any]
            scoring["fastBelowMs"] = 20_000
            scoring["maxFastProportion"] = 1.5
            scoring["thresholds"] = [0.35, 0.15, 0.65]
            $0["scoring"] = scoring
        }
        #expect(problems(of: data) == [
            "scoring thresholds must be positive and ascending",
            "scoring: dropAboveMs must be larger than fastBelowMs, and neither may be negative",
            "scoring: maxFastProportion must be between 0 and 1",
        ])
    }

    @Test func rejectsALanguageCodeThatCannotMatchADevice() throws {
        let data = try edited {
            $0["defaultLanguage"] = "English"
            $0["name"] = ["English": "Coffee"]
            $0["texts"] = ["English": ($0["texts"] as! [String: Any])["en"]!]
            var categories = $0["categories"] as! [[String: Any]]
            for index in categories.indices {
                categories[index]["label"] = ["English": (categories[index]["label"] as! [String: String])["en"]!]
                categories[index]["stimuli"] = ["English": (categories[index]["stimuli"] as! [String: [String]])["en"]!]
            }
            $0["categories"] = categories
        }
        #expect(problems(of: data) == ["the language code “English” must be two or three lowercase letters, such as en or it"])
    }

    @Test func rejectsTooManyTrialsInABlock() throws {
        let data = try edited {
            var blocks = $0["blocks"] as! [[String: Any]]
            blocks[0]["trials"] = 2000
            $0["blocks"] = blocks
        }
        #expect(problems(of: data) == ["block 1: 2000 trials is more than the limit of 400"])
    }
}

@Suite("Imported test store")
struct ImportedTestStoreTests {
    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "iat-tests-\(UUID().uuidString)", directoryHint: .isDirectory)
    }

    @Test func keepsTheFileAsItCame() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = ImportedTestStore(directory: directory)
        let data = try example("coffee-tea.json")

        let added = try store.add(data)
        #expect(try Data(contentsOf: directory.appending(path: "example-coffee-tea.json")) == data)
        #expect(store.loadAll() == [added])
    }

    @Test func aSecondImportWithTheSameIdReplacesTheFirst() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = ImportedTestStore(directory: directory)
        let first = try store.add(try example("coffee-tea.json"))
        let second = try store.add(try edited { $0["version"] = "1.1.0" })

        #expect(store.loadAll().map(\.definition.version) == ["1.1.0"])
        #expect(first.sha256 != second.sha256)
    }

    @Test func listsByIdAndDeletes() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = ImportedTestStore(directory: directory)
        try store.add(try example("coffee-tea-study.json"))
        try store.add(try example("coffee-tea.json"))
        #expect(store.loadAll().map(\.id) == ["example-coffee-tea", "example-coffee-tea-study"])

        try store.delete(id: "example-coffee-tea")
        try store.delete(id: "not-there")
        try store.delete(id: "../outside")
        #expect(store.loadAll().map(\.id) == ["example-coffee-tea-study"])
    }

    @Test func aRejectedFileIsNotStored() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = ImportedTestStore(directory: directory, reservedIDs: ["gender-career"])
        #expect(throws: ImportError.self) { try store.add(try edited { $0["id"] = "gender-career" }) }
        #expect(throws: ImportError.self) { try store.add(try edited { $0["id"] = "../escape" }) }
        #expect(store.loadAll().isEmpty)
        #expect(!FileManager.default.fileExists(atPath: directory.deletingLastPathComponent().appending(path: "escape.json").path))
    }

    @Test func skipsFilesThatAreNotItsOwn() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = ImportedTestStore(directory: directory)
        try store.add(try example("coffee-tea.json"))
        try Data("junk".utf8).write(to: directory.appending(path: "junk.json"))
        try example("coffee-tea.json").write(to: directory.appending(path: "renamed.json"))
        try Data("note".utf8).write(to: directory.appending(path: "notes.txt"))
        #expect(store.loadAll().map(\.id) == ["example-coffee-tea"])
    }

    @Test func anEmptyOrMissingDirectoryHasNoTests() {
        #expect(ImportedTestStore(directory: temporaryDirectory()).loadAll().isEmpty)
    }
}
