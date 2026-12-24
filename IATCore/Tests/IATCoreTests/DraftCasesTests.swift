import Foundation
import Testing
@testable import IATCore

/// The cases every editor of the project must agree on: a test being
/// written, what is done to it, and what it has to be afterwards.
///
/// `Resources/draft-cases.json` is a copy of `iat/cases/draft-cases.json` of
/// the shared repository (github.com/Open-Tests-Project/open-tests-spec),
/// which describes its own format. Change the cases there, then copy the file
/// here again.
///
/// The cases count categories and blocks from 1; `TestDraft` counts them from 0.
@Suite("Shared cases of a test being written")
struct DraftCasesTests {
    static func document() throws -> [String: Any] {
        let url = try #require(Bundle.module.url(forResource: "draft-cases", withExtension: "json"))
        return try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
    }

    /// One case, kept as its JSON text so that it can be handed to a test.
    struct Case: Sendable, CustomTestStringConvertible {
        var name: String
        var json: Data

        var testDescription: String { name }
    }

    static func load() throws -> [Case] {
        try #require(try document()["cases"] as? [[String: Any]]).map { item in
            Case(name: try #require(item["name"] as? String), json: try JSONSerialization.data(withJSONObject: item))
        }
    }

    /// Loaded once for the arguments of the test below; an unreadable file gives none, and
    /// `theFileOfCasesIsRead` then says why.
    static let cases: [Case] = (try? load()) ?? []

    // MARK: Comparing JSON values

    /// Whether two values read from JSON are the same: a number is not a yes or no,
    /// and the order of an object's members does not count.
    static func same(_ a: Any, _ b: Any) -> Bool {
        switch (a, b) {
        case let (a as [String: Any], b as [String: Any]):
            return a.count == b.count && a.allSatisfy { key, value in b[key].map { same(value, $0) } ?? false }
        case let (a as [Any], b as [Any]):
            return a.count == b.count && zip(a, b).allSatisfy(same)
        case let (a as String, b as String):
            return a == b
        case let (a as NSNumber, b as NSNumber):
            return isBoolean(a) == isBoolean(b) && a == b
        case (is NSNull, is NSNull):
            return true
        default:
            return false
        }
    }

    private static func isBoolean(_ number: NSNumber) -> Bool {
        CFGetTypeID(number) == CFBooleanGetTypeID()
    }

    private static func text(_ value: Any) -> String {
        let data = try? JSONSerialization.data(withJSONObject: value, options: [.sortedKeys, .fragmentsAllowed, .withoutEscapingSlashes])
        return data.map { String(decoding: $0, as: UTF8.self) } ?? "\(value)"
    }

    // MARK: A draft, as the cases write it

    /// An issue of `TestDraft` as the cases write one.
    static func issue(_ issue: TestDraft.Issue) -> [String: Any] {
        switch issue {
        case let .noName(language): ["code": "noName", "language": language]
        case .invalidID: ["code": "invalidID"]
        case .idTaken: ["code": "idTaken"]
        case .noVersion: ["code": "noVersion"]
        case let .noLabel(category, language): ["code": "noLabel", "category": category + 1, "language": language]
        case let .noWords(category, language): ["code": "noWords", "category": category + 1, "language": language]
        case let .repeatedWord(word, category, language):
            ["code": "repeatedWord", "word": word, "category": category + 1, "language": language]
        case let .sharedWord(word, categories, language):
            ["code": "sharedWord", "word": word, "categories": categories.map { $0 + 1 }, "language": language]
        case let .noButtonText(language): ["code": "noButtonText", "language": language]
        case let .invalidLanguage(language): ["code": "invalidLanguage", "language": language]
        case let .pictureNamedAsWord(picture): ["code": "pictureNamedAsWord", "picture": picture]
        }
    }

    static let issueCodes: Set = ["noName", "invalidID", "idTaken", "noVersion", "noLabel", "noWords",
                                  "repeatedWord", "sharedWord", "noButtonText", "invalidLanguage",
                                  "pictureNamedAsWord"]

    /// The texts a `setText` step may name, as the test file names them.
    static var fields: [String: WritableKeyPath<TestDefinition.Texts, String>] { [
        "title": \.title, "testType": \.testType, "enterParticipantName": \.enterParticipantName,
        "participantName": \.participantName, "unknownParticipant": \.unknownParticipant,
        "start": \.start, "continue": \.continue, "left": \.left, "right": \.right, "or": \.or,
        "yourScore": \.yourScore, "whichSuggests": \.whichSuggests, "notValid": \.notValid, "moreInfo": \.moreInfo,
    ] }

    /// The steps this test can carry out. `step(_:on:)` has a branch for each.
    static let stepNames: Set = ["setName", "setID", "setVersion", "setLicense", "setSources", "setLabel", "setWords",
                                 "setReference", "setText", "setAbout", "setInstructions", "setResultText",
                                 "writeResultTexts", "addLanguage", "removeLanguage", "setTakenIDs",
                                 "addPicture", "removePicture", "renamePicture", "setPictureDescription"]

    private struct BadStep: Error, CustomStringConvertible { var description: String }

    static func start(_ start: [String: Any]) throws -> TestDraft {
        let taken = Set(start["takenIDs"] as? [String] ?? [])
        if let kind = start["new"] as? String {
            return TestDraft(new: try #require(TestDraft.Kind(rawValue: kind)),
                             language: try #require(start["language"] as? String), takenIDs: taken)
        }
        if let base = start["copyOf"] as? String {
            let source = try TestDefinition.load(from: DefinitionCasesTests.base(base))
            return TestDraft(copyOf: source, copySuffix: start["suffix"] as? String ?? "(copy)", takenIDs: taken)
        }
        let base = try #require(start["editing"] as? String)
        var draft = TestDraft(editing: try TestDefinition.load(from: DefinitionCasesTests.base(base)))
        draft.takenIDs = taken
        return draft
    }

    /// The file of an `addPicture` step: whole in base64, or its first bytes
    /// in hexadecimal followed by zeros up to a number of bytes.
    static func file(_ file: [String: Any]) throws -> Data {
        if let text = file["base64"] as? String { return try #require(Data(base64Encoded: text)) }
        let hex = try #require(file["hex"] as? String)
        var bytes = Data()
        var rest = Substring(hex)
        while !rest.isEmpty {
            bytes.append(try #require(UInt8(rest.prefix(2), radix: 16)))
            rest = rest.dropFirst(2)
        }
        if let count = file["bytes"] as? Int { bytes.append(Data(repeating: 0, count: max(0, count - bytes.count))) }
        return bytes
    }

    /// Carries out one step. The answer of a step that gives one (yes, no or
    /// a name), nil for the others.
    static func step(_ step: [String: Any], on draft: inout TestDraft) throws -> Any? {
        func text(_ key: String) throws -> String {
            guard let value = step[key] as? String else { throw BadStep(description: "no text “\(key)” in \(step)") }
            return value
        }
        func place(_ key: String) throws -> Int {
            guard let value = step[key] as? Int else { throw BadStep(description: "no number “\(key)” in \(step)") }
            return value
        }
        let names = Self.stepNames.intersection(step.keys)
        guard names.count == 1, let name = names.first else { throw BadStep(description: "not one step: \(step)") }
        switch name {
        case "setName": draft.setName(try text(name), language: try text("language"))
        case "setID": draft.setID(try text(name))
        case "setVersion": draft.setVersion(try text(name))
        case "setLicense": draft.setLicense(try text(name))
        case "setSources": draft.setSources(try #require(step[name] as? [String]))
        case "setLabel": draft.setLabel(try text(name), category: try place("category") - 1, language: try text("language"))
        case "setWords":
            draft.setWords(try #require(step[name] as? [String]), category: try place("category") - 1, language: try text("language"))
        case "setReference":
            let pairing = try #require(step[name] as? [String: String])
            draft.setReference(target: try #require(pairing["target"]), attribute: try #require(pairing["attribute"]))
        case "setText":
            draft.setText(try text(name), for: try #require(fields[try text("field")]), language: try text("language"))
        case "setAbout": draft.setAbout(try text(name), language: try text("language"))
        case "setInstructions":
            draft.setInstructions(try text(name), block: try place("block") - 1, language: try text("language"))
        case "setResultText": draft.setResultText(try text(name), band: try place("band"), language: try text("language"))
        case "writeResultTexts": return draft.writeResultTexts(language: try text(name))
        case "addLanguage": return draft.addLanguage(try text(name))
        case "removeLanguage": return draft.removeLanguage(try text(name))
        case "setTakenIDs": draft.takenIDs = Set(try #require(step[name] as? [String]))
        case "addPicture":
            let file = try Self.file(try #require(step["file"] as? [String: Any]))
            #expect(draft.pictureRefusal(for: file)?.rawValue == step["why"] as? String, "why: \(Self.text(step))")
            return draft.addPicture(file: file, named: try text(name), category: try place("category") - 1) ?? false
        case "removePicture": return draft.removePicture(try text(name))
        case "renamePicture": return draft.renamePicture(try text(name), to: try text("to")) ?? false
        case "setPictureDescription":
            draft.setPictureDescription(try text(name), picture: try text("picture"), language: try text("language"))
        default: throw BadStep(description: "unknown step \(name)")
        }
        return nil
    }

    // MARK: The tests

    @Test func theFileOfCasesIsRead() throws {
        let document = try Self.document()
        #expect(document["format"] as? String == "open-tests/iat-draft-cases")
        #expect(document["formatVersion"] as? Int == 1)
        let cases = try Self.load()
        #expect(cases.count == 77)
        #expect(Set(cases.map(\.name)).count == cases.count, "two cases have the same name")
    }

    /// The steps and the issues the shared file describes are the ones known here.
    @Test func theStepsAndTheIssuesAreThoseOfTheSharedFile() throws {
        let document = try Self.document()
        #expect(Set(try #require(document["steps"] as? [String: String]).keys) == Self.stepNames)
        #expect(Set(try #require(document["issues"] as? [String: String]).keys) == Self.issueCodes)
    }

    @Test(arguments: cases)
    func endsAsTheCaseSays(_ item: Case) throws {
        let item = try #require(try JSONSerialization.jsonObject(with: item.json) as? [String: Any])
        var draft = try Self.start(try #require(item["start"] as? [String: Any]))
        for (number, step) in (item["steps"] as? [[String: Any]] ?? []).enumerated() {
            let answer = try Self.step(step, on: &draft)
            let expected = step["gives"]
            #expect(answer == nil && expected == nil || Self.same(answer ?? NSNull(), expected ?? NSNull()),
                    "step \(number + 1) gave \(answer.map(Self.text) ?? "nothing"): \(Self.text(step))")
        }

        #expect(draft.definition.id == item["id"] as? String)
        let issues = draft.issues.map(Self.issue)
        let listed = try #require(item["issues"] as? [[String: Any]])
        #expect(issues.map(Self.text) == listed.map(Self.text), "the issues, in their order")
        #expect(draft.isReady == item["ready"] as? Bool)

        let file = try JSONSerialization.jsonObject(with: draft.fileData())
        for (pointer, expected) in item["values"] as? [String: Any] ?? [:] {
            let found = try? DefinitionCasesTests.value(in: file, at: DefinitionCasesTests.steps(pointer))
            #expect(found.map { Self.same($0, expected) } == true,
                    "\(pointer) is \(found.map(Self.text) ?? "not there"), not \(Self.text(expected))")
        }
        for pointer in item["absent"] as? [String] ?? [] {
            let found = try? DefinitionCasesTests.value(in: file, at: DefinitionCasesTests.steps(pointer))
            #expect(found == nil, "\(pointer) should not be there")
        }
        if let whole = item["file"] {
            #expect(Self.same(file, whole), "the whole file")
        }
    }

    @Test func aNameGivesTheSharedID() throws {
        let slugs = try #require(try Self.document()["slugs"] as? [[String: String]])
        #expect(slugs.count == 19)
        for item in slugs {
            let text = try #require(item["text"])
            #expect(TestDraft.slug(text) == item["slug"], "“\(text)”")
        }
    }

    @Test func aTypedListGivesTheSharedWords() throws {
        let lists = try #require(try Self.document()["words"] as? [[String: Any]])
        #expect(lists.count == 11)
        for item in lists {
            let text = try #require(item["text"] as? String)
            #expect(TestDraft.words(in: text) == item["words"] as? [String], "“\(text)”")
        }
    }
}
