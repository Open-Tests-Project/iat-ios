import Foundation
import Testing
@testable import IATCore

/// Saved sessions every app of the project must read, with the tables they
/// must give.
///
/// `Resources/shared-sessions.json`, `shared-trials.csv`, `shared-sessions.csv`
/// and `shared-codebook.csv` are copies of the four files of `iat/export` of
/// the shared repository (github.com/Open-Tests-Project/open-tests-spec).
/// Change them there, then copy them here again. The JSON file was written by
/// another implementation, so its text is not what `jsonData(for:)` writes;
/// its content is.
@Suite("Shared examples of saved sessions")
struct SharedExportTests {
    private static func file(_ name: String, _ ext: String) throws -> Data {
        try Data(contentsOf: try #require(Bundle.module.url(forResource: name, withExtension: ext)))
    }

    private static func text(_ name: String) throws -> String {
        String(decoding: try file(name, "csv"), as: UTF8.self)
    }

    private static func sessions() throws -> [SessionRecord] {
        try SessionRecord.loadAll(from: file("shared-sessions", "json"))
    }

    @Test func theSessionsAreRead() throws {
        let sessions = try Self.sessions()
        #expect(sessions.count == 5)
        // One was answered with a keyboard, and one, written before there was a choice, does not say.
        #expect(sessions.filter { $0.environment.responseInput == .keyboard }.count == 1)
        #expect(sessions.contains { $0.environment.responseInput == nil })
        // One cannot be scored, and says why.
        #expect(sessions.filter { $0.score == nil }.map(\.scoreError) == ["missingBlock(7)"])
    }

    @Test func theTrialsTableIsTheSharedOne() throws {
        #expect(SessionRecord.trialsCSV(try Self.sessions()) == (try Self.text("shared-trials")))
    }

    @Test func theSessionsTableIsTheSharedOne() throws {
        #expect(SessionRecord.sessionsCSV(try Self.sessions()) == (try Self.text("shared-sessions")))
    }

    @Test func theCodebookIsTheSharedOne() throws {
        #expect(SessionRecord.codebookCSV(for: try Self.sessions()) == (try Self.text("shared-codebook")))
    }

    /// The score saved with each session is the one its trials give.
    @Test func everySavedScoreComesOutOfTheTrialsAgain() throws {
        for session in try Self.sessions() {
            let latencies = Dictionary(grouping: session.trials, by: \.block).mapValues { $0.map(\.latencyMs) }
            do {
                let score = try DScore.compute(latencies: latencies, rules: session.scoring,
                                               orientation: session.orientation)
                #expect(score == session.score, "\(session.participant)")
            } catch {
                #expect(session.score == nil, "\(session.participant)")
                #expect(session.scoreError == String(describing: error), "\(session.participant)")
            }
        }
    }

    @Test func theSessionsAreTheSameAfterWritingAndReading() throws {
        let sessions = try Self.sessions()
        #expect(try SessionRecord.loadAll(from: SessionRecord.jsonData(for: sessions)) == sessions)
    }
}
