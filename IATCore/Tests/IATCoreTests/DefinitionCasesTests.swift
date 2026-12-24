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
/// The cases name each problem by a code and by where it is; IATCore gives
/// both with every problem it finds (`DefinitionProblem`), next to its own
/// sentence, which the cases leave to each app.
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

    /// A problem IATCore found, written as the cases write one.
    static func problem(_ found: DefinitionProblem) -> Problem {
        var values: [String: String] = [:]
        values["block"] = found.block.map(String.init)
        values["category"] = found.category
        values["categories"] = found.categories.map { "[" + $0.joined(separator: ",") + "]" }
        values["language"] = found.language
        values["stimulus"] = found.stimulus
        values["pair"] = found.pair.map { "[" + $0.map(String.init).joined(separator: ",") + "]" }
        values["id"] = found.id
        values["picture"] = found.picture
        return Problem(code: found.code.rawValue, values: values)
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
            case let .invalid(found): return found.map(problem)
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
    static func steps(_ pointer: String) -> ArraySlice<String> {
        pointer.split(separator: "/", omittingEmptySubsequences: false).dropFirst()
            .map { $0.replacingOccurrences(of: "~1", with: "/").replacingOccurrences(of: "~0", with: "~") }[...]
    }

    struct BadPointer: Error { var step: String }

    static func value(in document: Any, at path: ArraySlice<String>) throws -> Any {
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
    static func base(_ name: String) throws -> Data {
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
        #expect(cases.count == 91)
        #expect(Set(cases.map(\.name)).count == cases.count, "two cases have the same name")
    }

    // MARK: Until the shared file knows pictures
    //
    // Pictures brought version 2 of the format and codes of their own. The
    // shared cases still take version 2 for a version no app reads, and do
    // not list the new codes. Both lists below go when the copy of the shared
    // file is one that has them.

    /// Cases that expect a version 2 file to be refused.
    static let casesOfVersion2: Set = ["A later version of the format", "A study whose test is of a later version"]

    /// The codes that came with pictures.
    static let pictureCodes: Set<String> = [
        "picturesNeedVersion2", "invalidPictureName", "invalidPicture", "pictureTooLarge", "unknownPicture",
        "unusedPicture", "repeatedPicture", "sharedPicture", "pictureNamedAsWord", "unreadablePicture",
    ]

    @Test(arguments: cases.filter { !casesOfVersion2.contains($0.name) })
    func findsWhatTheCaseLists(_ item: Case) {
        var found = Self.problems(in: item.file, reserved: item.reserved)
        var listed = item.problems
        // For a file that cannot be read only the code counts.
        if listed.map(\.code) == ["unreadable"] { found = found.map { Problem(code: $0.code) } }
        listed.sort()
        found.sort()
        #expect(found == listed, "\(item.name)")
    }

    /// IATCore has no code that it has stopped giving: each one is asked for
    /// by at least one case.
    @Test func everyCodeIsMetByACase() throws {
        let met = Set(try Self.load().flatMap { $0.problems.map(\.code) })
        let own = Set(DefinitionProblem.Code.allCases.map(\.rawValue)).subtracting(Self.pictureCodes)
        #expect(own.subtracting(met) == [], "codes that no case asks for")
    }

    /// IATCore's codes are the ones the shared file describes for a file that was read.
    @Test func theCodesAreThoseOfTheSharedFile() throws {
        let url = try #require(Bundle.module.url(forResource: "definition-cases", withExtension: "json"))
        let document = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let described = Set(try #require(document["codes"] as? [String: String]).keys)
        // These three come from reading the file, before a definition is there to check.
        let fromReading: Set = ["unreadable", "notATest", "unsupportedVersion"]
        let own = Set(DefinitionProblem.Code.allCases.map(\.rawValue))
        #expect(described.subtracting(fromReading) == own.subtracting(Self.pictureCodes))
        #expect(Self.pictureCodes.isSubset(of: own))
    }
}
