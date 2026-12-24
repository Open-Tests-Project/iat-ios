import Foundation
import Testing
@testable import IATCore

/// The cases every app of the project must agree on: saved sessions to
/// refuse and saved sessions to read, with what the trials give when they
/// are scored again and what the tables then hold.
///
/// `Resources/session-cases.json` is a copy of `iat/cases/session-cases.json`
/// of the shared repository (github.com/Open-Tests-Project/open-tests-spec),
/// which describes its own format. Change the cases there, then copy the file
/// here again. Each case starts from one of the five sessions of
/// `Resources/shared-sessions.json` (see `SharedExportTests`).
///
/// What a case says of the schema is not checked here: IATCore has no reader
/// of JSON Schema.
@Suite("Shared cases of a saved session being read")
struct SessionCasesTests {
    static func resource(_ name: String) throws -> Any {
        let url = try #require(Bundle.module.url(forResource: name, withExtension: "json"))
        return try JSONSerialization.jsonObject(with: Data(contentsOf: url))
    }

    /// One case, kept as its JSON text so that it can be handed to a test.
    struct Case: Sendable, CustomTestStringConvertible {
        var name: String
        var json: Data

        var testDescription: String { name }

        var item: [String: Any] {
            (try? JSONSerialization.jsonObject(with: json) as? [String: Any]) ?? [:]
        }
    }

    static func load() throws -> [Case] {
        let document = try #require(try resource("session-cases") as? [String: Any])
        #expect(document["format"] as? String == "open-tests/iat-session-cases")
        #expect(document["formatVersion"] as? Int == 1)
        return try #require(document["cases"] as? [[String: Any]]).map { item in
            Case(name: try #require(item["name"] as? String), json: try text(item))
        }
    }

    /// Loaded once for the arguments of the tests below; an unreadable file gives none, and
    /// `theFileOfCasesIsRead` then says why.
    static let cases: [Case] = (try? load()) ?? []

    static var readable: [Case] { cases.filter { $0.item["read"] as? String == "accepts" } }

    // MARK: Writing JSON

    /// A value read from JSON as JSON text. Unlike `JSONSerialization`, it writes a
    /// number that was read with a fraction with one: 1.0 stays `1.0`, which one of
    /// the cases is about, and 0.4 stays `0.4`.
    static func text(_ value: Any) throws -> Data {
        var out = ""
        func write(_ value: Any) throws {
            switch value {
            case let object as [String: Any]:
                out += "{"
                for (index, key) in object.keys.sorted().enumerated() {
                    if index > 0 { out += "," }
                    try write(key)
                    out += ":"
                    try write(object[key] as Any)
                }
                out += "}"
            case let list as [Any]:
                out += "["
                for (index, member) in list.enumerated() {
                    if index > 0 { out += "," }
                    try write(member)
                }
                out += "]"
            case let number as NSNumber where CFGetTypeID(number) != CFBooleanGetTypeID() && CFNumberIsFloatType(number):
                // The shortest text that reads back as the same number; a whole one ends in `.0`.
                out += "\(number.doubleValue)"
            default:
                out += String(decoding: try JSONSerialization.data(withJSONObject: value, options: [.fragmentsAllowed]),
                              as: UTF8.self)
            }
        }
        try write(value)
        return Data(out.utf8)
    }

    // MARK: The file of a case

    private static func withTrials(_ document: Any, _ change: ([[String: Any]]) throws -> [[String: Any]]) throws -> Any {
        var session = try #require(document as? [String: Any])
        session["trials"] = try change(try #require(session["trials"] as? [[String: Any]]))
        return session
    }

    private static func isIn(_ trial: [String: Any], _ block: Int) -> Bool {
        (trial["block"] as? NSNumber)?.doubleValue == Double(block)
    }

    /// The file a case describes.
    static func file(_ item: [String: Any]) throws -> Data {
        if let text = item["text"] as? String { return Data(text.utf8) }
        let sessions = try #require(try resource("shared-sessions") as? [Any])
        var document = sessions[try #require(item["session"] as? Int) - 1]
        for change in item["changes"] as? [[String: Any]] ?? [] {
            if let block = change["inBlock"] as? Int {
                let field = try #require(change["set"] as? String)
                let value = try #require(change["to"])
                document = try withTrials(document) { trials in
                    trials.map { isIn($0, block) ? $0.merging([field: value]) { $1 } : $0 }
                }
            } else if let block = change["removeBlock"] as? Int {
                document = try withTrials(document) { trials in trials.filter { !isIn($0, block) } }
            } else if let added = change["addTrial"] as? [String: Any] {
                let block = try #require(added["block"] as? Int)
                let latency = try #require(added["latencyMs"])
                document = try withTrials(document) { trials in
                    let place = 1 + trials.filter { isIn($0, block) }.count
                    return trials + [try #require(trials.first).merging([
                        "block": block, "trial": place, "latencyMs": latency, "firstLatencyMs": latency, "errors": 0,
                    ]) { $1 }]
                }
            } else if let from = change["copy"] as? String {
                document = try DefinitionCasesTests.changed(
                    document, at: DefinitionCasesTests.steps(try #require(change["to"] as? String)),
                    to: DefinitionCasesTests.value(in: document, at: DefinitionCasesTests.steps(from)))
            } else if let pointer = change["set"] as? String {
                document = try DefinitionCasesTests.changed(document, at: DefinitionCasesTests.steps(pointer),
                                                            to: try #require(change["to"]))
            } else {
                document = try DefinitionCasesTests.changed(
                    document, at: DefinitionCasesTests.steps(try #require(change["remove"] as? String)), to: nil)
            }
        }
        return try text(item["asList"] as? Bool == true ? [document] : document)
    }

    private static func record(_ item: Case) throws -> SessionRecord {
        try SessionRecord.load(from: file(item.item))
    }

    /// The rows of a table, each a list of fields (RFC 4180).
    static func rows(_ csv: String) -> [[String]] {
        var rows: [[String]] = [], row: [String] = [], field = "", quoted = false
        var characters = Array(csv)[...]
        while let character = characters.popFirst() {
            if quoted {
                if character != "\"" {
                    field.append(character)
                } else if characters.first == "\"" {
                    field.append(characters.removeFirst())
                } else {
                    quoted = false
                }
            } else if character == "\"" {
                quoted = true
            } else if character == "," {
                row.append(field); field = ""
            } else if character == "\n" {
                rows.append(row + [field]); row = []; field = ""
            } else {
                field.append(character)
            }
        }
        return rows
    }

    // MARK: The tests

    @Test func theFileOfCasesIsRead() throws {
        let cases = try Self.load()
        #expect(cases.count == 51)
        #expect(Set(cases.map(\.name)).count == cases.count, "two cases have the same name")
        #expect(cases.filter { $0.item["rescored"] != nil }.count == 19)
        #expect(cases.filter { $0.item["table"] != nil || $0.item["trialRow"] != nil }.count == 20)
        // Whatever is said of the trials or the tables is said of a session that is read.
        for item in cases where item.item["read"] as? String != "accepts" {
            #expect(item.item["rescored"] == nil && item.item["table"] == nil && item.item["trialRow"] == nil,
                    "\(item.name)")
        }
    }

    @Test func aNumberReadWithAFractionIsWrittenWithOne() throws {
        let text = #"{"a":1.0,"b":1,"c":0.4,"d":true,"e":[600.0,null,"x\"y"],"f":20000.0,"g":0.7609912259385149}"#
        let written = String(decoding: try Self.text(try JSONSerialization.jsonObject(with: Data(text.utf8))), as: UTF8.self)
        #expect(written == text)
    }

    @Test(arguments: cases)
    func isReadOrRefusedAsTheCaseSays(_ item: Case) throws {
        let found: String
        do {
            _ = try Self.record(item)
            found = "accepts"
        } catch let SessionRecord.RecordError.unsupportedFormat(format, version) {
            found = "unsupportedFormat"
            #expect(item.item["format"] as? String == format, "\(item.name)")
            #expect(item.item["version"] as? Int == version, "\(item.name)")
        } catch {
            found = "unreadable"
        }
        #expect(found == item.item["read"] as? String, "\(item.name)")
    }

    @Test(arguments: readable.filter { $0.item["rescored"] != nil })
    func theTrialsGiveWhatTheCaseSaysWhenScoredAgain(_ item: Case) throws {
        let expected = try #require(item.item["rescored"] as? [String: Any])
        let record = try Self.record(item)
        let latencies = Dictionary(grouping: record.trials, by: \.block).mapValues { $0.map(\.latencyMs) }
        let score: DScore.Result
        do {
            score = try DScore.compute(latencies: latencies, rules: record.scoring, orientation: record.orientation)
        } catch {
            #expect(expected["scoreError"] as? String == String(describing: error), "\(item.name)")
            #expect(expected["score"] == nil, "\(item.name)")
            return
        }
        #expect(expected["scoreError"] == nil, "\(item.name): the trials give a score")
        let wanted = try #require(expected["score"] as? [String: Any], "\(item.name)")
        let found = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(score)) as? [String: Any])
        #expect(Set(found.keys) == Set(wanted.keys), "\(item.name)")
        for (key, value) in wanted {
            if key == "d" || key == "rawD" {
                // D and raw D are compared to nine decimals.
                let a = try #require(value as? Double), b = try #require(found[key] as? Double, "\(item.name): \(key)")
                #expect(abs(a - b) < 1e-9, "\(item.name): \(key) is \(b), the case says \(a)")
            } else {
                #expect(found[key].map { DraftCasesTests.same($0, value) } == true, "\(item.name): \(key)")
            }
        }
    }

    @Test(arguments: readable.filter { $0.item["table"] != nil || $0.item["trialRow"] != nil })
    func theTablesHoldWhatTheCaseSays(_ item: Case) throws {
        let record = try Self.record(item)
        if let table = item.item["table"] as? [String: String] {
            let rows = Self.rows(SessionRecord.sessionsCSV([record]))
            try #require(rows.count == 2)
            let values = Dictionary(uniqueKeysWithValues: zip(rows[0], rows[1]))
            for (column, value) in table {
                #expect(values[column] == value, "\(item.name): \(column)")
            }
        }
        if let trialRow = item.item["trialRow"] as? [String: Any] {
            let rows = Self.rows(SessionRecord.trialsCSV([record]))
            let row = try #require(trialRow["row"] as? Int)
            try #require(rows.indices.contains(row), "\(item.name): the trials table has no row \(row)")
            let values = Dictionary(uniqueKeysWithValues: zip(rows[0], rows[row]))
            for (column, value) in try #require(trialRow["values"] as? [String: String]) {
                #expect(values[column] == value, "\(item.name): trials table, \(column)")
            }
        }
    }

    /// A session that is read is the same after it is written and read again.
    @Test(arguments: readable)
    func isTheSameAfterWritingAndReading(_ item: Case) throws {
        let record = try Self.record(item)
        #expect(try SessionRecord.load(from: record.jsonData()) == record, "\(item.name)")
    }
}
