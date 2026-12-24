import Foundation
import Testing
@testable import IATCore

// The export as a researcher takes it away: which saved sessions a selection
// holds, by the shared cases (`iat/export/selection-cases.json` of the shared
// repository, copied to `Resources/shared-selection-cases.json`), and the
// one zip, made here from the shared example sessions.
//
// The shared repository's scripts/check_zip.py says whether a zip is one any
// reader opens and whether its tables are those the reference writes. To
// give it a zip made by this core:
//     IAT_WRITE_ZIP=/some/folder swift test --filter theZipCanBeWrittenForTheSharedCheck
//     python3 ../open-tests-spec/scripts/check_zip.py /some/folder/iat-export-*.zip

private func shared(_ name: String, _ kind: String) throws -> Data {
    try Data(contentsOf: try #require(Bundle.module.url(forResource: name, withExtension: kind)))
}

private func savedSessions() throws -> [SessionRecord] {
    try SessionRecord.loadAll(from: shared("shared-sessions", "json"))
}

private func instant(_ text: String) throws -> Date {
    try Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(text)
}

private let rome: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Rome")!
    return calendar
}()

private let app = SessionRecord.Environment(
    app: "org.open-tests.iat", appVersion: "2.1", appBuild: "7", deviceModel: "iPad16,3", system: "iPadOS",
    systemVersion: "27.0", displayHz: 120, onsetClock: "frame", responseClock: "touch")

private let exported = Date(timeIntervalSince1970: 1_800_345_900)   // 2027-01-19T08:05:00Z

@Suite("Export zip")
struct ExportZipTests {
    @Test func aSelectionHoldsTheSessionsTheSharedCasesSay() throws {
        let saved = try savedSessions()
        let document = try #require(JSONSerialization.jsonObject(
            with: shared("shared-selection-cases", "json")) as? [String: Any])
        #expect(document["format"] as? String == "open-tests/iat-selection-cases")
        #expect(document["formatVersion"] as? Int == 1)
        let cases = try #require(document["cases"] as? [[String: Any]])
        #expect(cases.count == 21)
        for item in cases {
            let name = try #require(item["name"] as? String)
            let written = try #require(item["selection"])
            let selection = try #require(ExportSelection(json: written), "\(name)")
            let expected = try #require(item["sessions"] as? [Int])
            let held = Set(SessionRecord.held(by: selection, among: saved).map(\.id))
            let places = saved.indices.filter { held.contains(saved[$0].id) }
            #expect(places == expected, "\(name)")
        }
    }

    @Test func theZipHoldsWhatTheExportIsTheTablesTheSessionsAndTheCodebook() throws {
        let saved = try savedSessions()
        let selection = ExportSelection(tests: ["example-coffee-tea"], timePoints: [""])
        let held = SessionRecord.held(by: selection, among: saved)
        #expect(!held.isEmpty && held.count < saved.count)
        // Given newest first, as the app keeps them: the export is oldest first.
        let bundle = try SessionRecord.export(saved.reversed(), selection: selection, app: app,
                                              at: exported, calendar: rome)
        #expect(bundle.name == "iat-export-20270119-0905.zip")
        let files = try #require(Zip.files(of: bundle.data))
        #expect(files.map(\.name) == [
            "iat-export-20270119-0905.json", "iat-trials-20270119-0905.csv", "iat-sessions-20270119-0905.csv",
            "iat-sessions-20270119-0905.json", "iat-codebook-20270119-0905.csv",
        ])
        #expect(files[1].data == Data(SessionRecord.trialsCSV(held).utf8))
        #expect(files[2].data == Data(SessionRecord.sessionsCSV(held).utf8))
        #expect(try SessionRecord.loadAll(from: files[3].data).map(\.id) == held.map(\.id))
        #expect(files[4].data == Data(SessionRecord.codebookCSV(for: held).utf8))

        let about = try #require(JSONSerialization.jsonObject(with: files[0].data) as? [String: Any])
        #expect(about["format"] as? String == "open-tests/iat-export")
        #expect(about["app"] as? String == "org.open-tests.iat")
        #expect(about["appVersion"] as? String == "2.1")
        #expect(about["appBuild"] as? String == "7")
        #expect(about["sessions"] as? Int == held.count)
        #expect(about["savedSessions"] as? Int == saved.count)
        let written = try #require(about["selection"])
        #expect(ExportSelection(json: written) == selection)
    }

    /// With every session asked for, the tables are the shared examples,
    /// byte for byte, and the selection is written as `{}`.
    @Test func everySessionGivesTheSharedTables() throws {
        let saved = try savedSessions()
        let bundle = try SessionRecord.export(saved, app: app, at: exported, calendar: rome)
        let files = try #require(Zip.files(of: bundle.data))
        #expect(files[1].data == (try shared("shared-trials", "csv")))
        #expect(files[2].data == (try shared("shared-sessions", "csv")))
        #expect(files[4].data == (try shared("shared-codebook", "csv")))
        let about = try #require(JSONSerialization.jsonObject(with: files[0].data) as? [String: Any])
        #expect((about["selection"] as? [String: Any])?.isEmpty == true)
        #expect(about["sessions"] as? Int == 5)
        #expect(about["savedSessions"] as? Int == 5)
    }

    @Test func aSelectionThatHoldsNoSessionGivesNoExport() throws {
        let saved = try savedSessions()
        #expect(throws: ExportBundle.Failure.noSession) {
            try SessionRecord.export(saved, selection: ExportSelection(timePoints: ["a time point no session has"]),
                                     app: app, at: exported, calendar: rome)
        }
    }

    @Test func theZipCanBeWrittenForTheSharedCheck() throws {
        guard let folder = ProcessInfo.processInfo.environment["IAT_WRITE_ZIP"] else { return }
        let saved = try savedSessions()
        let selections = [
            ExportSelection(),
            ExportSelection(tests: ["example-coffee-tea"], timePoints: [""],
                            from: try instant("2027-01-15T00:00:00.000Z"),
                            before: try instant("2027-01-17T00:00:00.000Z")),
        ]
        for (place, selection) in selections.enumerated() {
            // A minute apart, so that the two zips have names of their own.
            let bundle = try SessionRecord.export(saved, selection: selection, app: app,
                                                  at: exported.addingTimeInterval(Double(place) * 60), calendar: rome)
            try bundle.data.write(to: URL(fileURLWithPath: folder).appendingPathComponent(bundle.name))
        }
    }
}
