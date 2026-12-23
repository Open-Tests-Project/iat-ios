import Foundation
import Testing
@testable import IATCore

/// The cases every app of the project must agree on: test files and study
/// files to refuse, each with what is wrong with it, and files to accept.
///
/// `Resources/definition-cases.json` is a copy of
/// `iat/cases/definition-cases.json` of the shared repository
/// (github.com/Open-Tests-Project/open-tests-spec), which describes its own
/// format. Change the cases there, then copy the file here again.
///
/// The cases name each problem by a code; IATCore words its problems as
/// sentences for the researcher. `sentences` below gives every sentence its
/// code, so a sentence that is reworded has to be reworded here as well.
@Suite("Shared cases of test files")
struct DefinitionCasesTests {
    /// A problem as the cases write it: a code and the values that say where it is.
    struct Problem: Hashable, Comparable, CustomStringConvertible {
        var code: String
        var values: [String: String] = [:]

        var description: String {
            ([code] + values.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }).joined(separator: " ")
        }

        static func < (a: Problem, b: Problem) -> Bool { a.description < b.description }
    }

    // MARK: The sentences of IATCore, each with its code

    /// A pattern for the whole sentence, the code, and the names of the values the pattern captures.
    static let sentences: [(pattern: String, code: String, values: [String])] = [
        (#"the id “.*” must be 1 to 64 lowercase letters, digits or hyphens, starting with a letter or digit"#, "invalidID", []),
        (#"the version is empty"#, "missingVersion", []),
        (#"a test needs one or two target categories and exactly two attribute categories"#, "wrongCategories", []),
        (#"category ids must be unique"#, "repeatedCategory", []),
        (#"the category id “(.*)” must be 1 to 64 lowercase letters, digits or hyphens"#, "invalidCategoryID", ["category"]),
        (#"there are no texts in any language"#, "noTexts", []),
        (#"no texts for the default language (.*)"#, "defaultLanguageWithoutTexts", ["language"]),
        (#"the test has no name in the default language (.*)"#, "missingName", ["language"]),
        (#"the language code “(.*)” must be two or three lowercase letters, such as en or it"#, "invalidLanguage", ["language"]),
        (#"category (.*) has no label in (.*)"#, "missingLabel", ["category", "language"]),
        (#"category (.*) has no stimuli in (.*)"#, "noStimuli", ["category", "language"]),
        (#"category (.*) has an empty stimulus in (.*)"#, "emptyStimulus", ["category", "language"]),
        (#"category (.*) lists “(.*)” twice in (.*)"#, "repeatedStimulus", ["category", "stimulus", "language"]),
        (#"a stimulus appears in more than one category in (.*): “(.*)” \((.*) and (.*)\)"#, "sharedStimulus", ["language", "stimulus", "first", "second"]),
        (#"(.*) needs one instruction text per block \(\d+\)"#, "wrongInstructionCount", ["language"]),
        (#"(.*) needs \d+ interpretation texts"#, "wrongInterpretationCount", ["language"]),
        (#"(.*) needs a title and the texts of the start and continue buttons"#, "missingTitleOrButtons", ["language"]),
        (#"the reference must name a target and an attribute"#, "invalidReference", []),
        (#"there are no blocks"#, "noBlocks", []),
        (#"block (\d+) must show different slots on both sides"#, "invalidSides", ["block"]),
        (#"block (\d+): with a single target, a block that shows it needs T1 on one side and T2 on the other"#, "singleTargetSlots", ["block"]),
        (#"block (\d+): with a single target, each side needs an attribute"#, "singleTargetNeedsAttributes", ["block"]),
        (#"block (\d+): proportions are for blocks that show a single target with both attributes"#, "proportionsNotAllowed", ["block"]),
        (#"block (\d+): the proportions must be positive whole numbers"#, "invalidProportions", ["block"]),
        (#"block (\d+): \d+ trials can't be split into mini-blocks of \d+"#, "unevenMiniBlocks", ["block"]),
        (#"block (\d+): -?\d+ trials is more than the limit of 400"#, "tooManyTrials", ["block"]),
        (#"block (\d+): -?\d+ trials can't be split evenly over \d+ categories"#, "unevenTrials", ["block"]),
        (#"unknown scoring method .*"#, "unknownScoringMethod", []),
        (#"scoring thresholds must be positive and ascending"#, "invalidThresholds", []),
        (#"scoring: dropAboveMs must be larger than fastBelowMs, and neither may be negative"#, "invalidLatencyLimits", []),
        (#"scoring: dropBelowMs must be between 0 and dropAboveMs"#, "invalidDropBelow", []),
        (#"scoring: maxFastProportion must be between 0 and 1"#, "invalidFastProportion", []),
        (#"interTrialIntervalMs must be between 0 and 5000"#, "invalidInterTrialInterval", []),
        (#"scoring needs at least one pair of blocks"#, "noScoringPairs", []),
        (#"each scoring pair must name two existing blocks"#, "invalidScoringPair", []),
        (#"scored blocks must combine a target and an attribute on each side"#, "scoredBlockNotCombined", []),
        (#"scoring pair (\d+) and (\d+): the second block must reverse the pairing of the first"#, "pairingNotReversed", ["first", "second"]),
        (#"the first blocks of all scoring pairs must show the same pairing"#, "mixedFirstPairings", []),
        (#"a block can be in one scoring pair only"#, "blockScoredTwice", []),
        (#"the definition inside the study must be “open-tests/iat-definition” version 1"#, "studyDefinitionFormat", []),
        (#"the id “(.*)” belongs to a test that comes with the app; choose another id"#, "reservedID", ["id"]),
    ]

    /// The code and values of one sentence. A sentence that no pattern fits,
    /// or that more than one fits, comes back as itself and fails the case.
    static func problem(for sentence: String) -> Problem {
        var found: [Problem] = []
        for (pattern, code, names) in sentences {
            guard let regex = try? NSRegularExpression(pattern: "^" + pattern + "$"),
                  let match = regex.firstMatch(in: sentence, range: NSRange(sentence.startIndex..., in: sentence)) else { continue }
            var values: [String: String] = [:]
            for (index, name) in names.enumerated() {
                if let range = Range(match.range(at: index + 1), in: sentence) { values[name] = String(sentence[range]) }
            }
            // The cases give the two categories, and the two blocks of a pair, as one list.
            if code == "sharedStimulus", let first = values.removeValue(forKey: "first"),
               let second = values.removeValue(forKey: "second") {
                values["categories"] = "[\(first),\(second)]"
            }
            if code == "pairingNotReversed", let first = values.removeValue(forKey: "first"),
               let second = values.removeValue(forKey: "second") {
                values["pair"] = "[\(first),\(second)]"
            }
            found.append(Problem(code: code, values: values))
        }
        return found.count == 1 ? found[0] : Problem(code: "\(found.count) codes for the sentence: \(sentence)")
    }

    /// What IATCore finds in a file, as codes.
    static func problems(in data: Data, reserved: Set<String>) -> [Problem] {
        do {
            _ = try TestImport.read(data, reservedIDs: reserved)
            return []
        } catch let error as ImportError {
            switch error {
            case .tooLarge: return [Problem(code: "tooLarge")]
            case .notJSON, .malformed: return [Problem(code: "unreadable")]
            case let .notATest(format): return [Problem(code: "notATest", values: format.map { ["format": $0] } ?? [:])]
            case let .unsupportedVersion(format, version):
                return [Problem(code: "unsupportedVersion", values: ["format": format, "version": "\(version)"])]
            case let .invalid(sentences): return sentences.map(problem(for:))
            }
        } catch {
            return [Problem(code: "unexpected error: \(error)")]
        }
    }

    // MARK: The cases

    struct Case: Sendable, CustomTestStringConvertible {
        var name: String
        var file: Data
        var reserved: Set<String>
        var problems: [Problem]

        var testDescription: String { name }
    }

    /// A value of the cases file as text: a list as `[a,b]`, anything else as it prints.
    private static func text(_ value: Any) -> String {
        if let list = value as? [Any] { return "[" + list.map(text).joined(separator: ",") + "]" }
        return "\(value)"
    }

    /// The steps of a JSON Pointer (RFC 6901).
    private static func steps(_ pointer: String) -> ArraySlice<String> {
        pointer.split(separator: "/", omittingEmptySubsequences: false).dropFirst()
            .map { $0.replacingOccurrences(of: "~1", with: "/").replacingOccurrences(of: "~0", with: "~") }[...]
    }

    private struct BadPointer: Error { var step: String }

    private static func value(in document: Any, at path: ArraySlice<String>) throws -> Any {
        guard let step = path.first else { return document }
        if let list = document as? [Any], let index = Int(step), list.indices.contains(index) {
            return try value(in: list[index], at: path.dropFirst())
        }
        if let object = document as? [String: Any], let member = object[step] {
            return try value(in: member, at: path.dropFirst())
        }
        throw BadPointer(step: step)
    }

    /// The document with `new` at the path, or without what is there when `new` is nil.
    private static func changed(_ document: Any, at path: ArraySlice<String>, to new: Any?) throws -> Any {
        guard let step = path.first else { throw BadPointer(step: "") }
        if var list = document as? [Any] {
            guard let index = Int(step), index >= 0, index <= list.count else { throw BadPointer(step: step) }
            if path.count > 1 {
                guard index < list.count else { throw BadPointer(step: step) }
                list[index] = try changed(list[index], at: path.dropFirst(), to: new)
            } else if let new {
                if index == list.count { list.append(new) } else { list[index] = new }
            } else {
                guard index < list.count else { throw BadPointer(step: step) }
                list.remove(at: index)
            }
            return list
        }
        guard var object = document as? [String: Any] else { throw BadPointer(step: step) }
        if path.count > 1 {
            guard let member = object[step] else { throw BadPointer(step: step) }
            object[step] = try changed(member, at: path.dropFirst(), to: new)
        } else {
            object[step] = new
        }
        return object
    }

    /// The file a case starts from: a bundled test by its id, or an example of the repository.
    private static func base(_ name: String) throws -> Data {
        guard name.hasPrefix("examples/") else { return try TestDefinition.bundledData(name) }
        let root = URL(fileURLWithPath: #filePath)   // …/IATCore/Tests/IATCoreTests/DefinitionCasesTests.swift
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        return try Data(contentsOf: root.appending(path: name + ".json"))
    }

    static func load() throws -> [Case] {
        let url = try #require(Bundle.module.url(forResource: "definition-cases", withExtension: "json"))
        let document = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        #expect(document["format"] as? String == "open-tests/iat-definition-cases")
        #expect(document["formatVersion"] as? Int == 1)
        return try #require(document["cases"] as? [[String: Any]]).map { item in
            let name = try #require(item["name"] as? String)
            let file: Data
            if let text = item["text"] as? String {
                file = Data(text.utf8)
            } else {
                var json = try JSONSerialization.jsonObject(with: base(try #require(item["base"] as? String)))
                for change in try #require(item["changes"] as? [[String: Any]]) {
                    if let from = change["copy"] as? String {
                        json = try changed(json, at: steps(try #require(change["to"] as? String)),
                                           to: value(in: json, at: steps(from)))
                    } else if let pointer = change["set"] as? String {
                        json = try changed(json, at: steps(pointer), to: try #require(change["to"]))
                    } else {
                        json = try changed(json, at: steps(try #require(change["remove"] as? String)), to: nil)
                    }
                }
                file = try JSONSerialization.data(withJSONObject: json)
            }
            let problems = try #require(item["problems"] as? [[String: Any]]).map { problem in
                Problem(code: try #require(problem["code"] as? String),
                        values: problem.filter { $0.key != "code" }.mapValues(text))
            }
            return Case(name: name, file: file, reserved: Set(item["reserved"] as? [String] ?? []), problems: problems)
        }
    }

    /// Loaded once for the arguments of the test below; an unreadable file gives none, and
    /// `theFileOfCasesIsRead` then says why.
    static let cases: [Case] = (try? load()) ?? []

    @Test func theFileOfCasesIsRead() throws {
        let cases = try Self.load()
        #expect(cases.count == 90)
        #expect(Set(cases.map(\.name)).count == cases.count, "two cases have the same name")
    }

    @Test(arguments: cases)
    func findsWhatTheCaseLists(_ item: Case) {
        var found = Self.problems(in: item.file, reserved: item.reserved)
        var listed = item.problems
        // For a file that cannot be read only the code counts.
        if listed.map(\.code) == ["unreadable"] { found = found.map { Problem(code: $0.code) } }
        listed.sort()
        found.sort()
        #expect(found == listed, "\(item.name)")
    }

    /// The table holds no sentence that IATCore has stopped saying: each of its
    /// codes is asked for by at least one case. The one exception is a code
    /// the shared file describes but has no case for yet.
    @Test func everyCodeOfTheTableIsMetByACase() throws {
        let met = Set(try Self.load().flatMap { $0.problems.map(\.code) })
        let table = Set(Self.sentences.map(\.code))
        #expect(table.subtracting(met) == ["noTexts"], "codes of the table that no case asks for")
    }

    /// The table knows every code the shared file describes for a file that was read.
    @Test func theTableKnowsEveryCodeOfTheSharedFile() throws {
        let url = try #require(Bundle.module.url(forResource: "definition-cases", withExtension: "json"))
        let document = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let described = Set(try #require(document["codes"] as? [String: String]).keys)
        // These three come from reading the file, before any sentence is written.
        let fromReading: Set = ["unreadable", "notATest", "unsupportedVersion"]
        #expect(described.subtracting(fromReading) == Set(Self.sentences.map(\.code)))
    }
}
