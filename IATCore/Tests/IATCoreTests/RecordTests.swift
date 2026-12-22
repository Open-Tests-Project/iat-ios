import Foundation
import Testing
@testable import IATCore

private let environment = SessionRecord.Environment(
    app: "iat-ios", appVersion: "2.0", appBuild: "1", deviceModel: "iPhone17,3",
    system: "iOS", systemVersion: "27.3", displayHz: 120,
    onsetClock: "test onset clock", responseClock: "test response clock")

private let start = Date(timeIntervalSince1970: 1_800_000_000)   // 2027-01-15T08:00:00Z

/// Plays a whole session on a made-up clock. Blocks 6 and 7 are slower, and
/// every ninth trial starts with a wrong answer 200 ms after the onset.
private func finishedSession(
    _ id: String = "gender-career",
    sides: SideAssignment? = SideAssignment(targets: ["male", "female"], attributes: ["career", "family"]),
    latency: (Int) -> Double = { $0 >= 6 ? 1.0 : 0.6 }
) throws -> Session {
    let definition = try TestDefinition.bundled(id)
    var rng = SeededGenerator(seed: 9)
    var session = Session(definition: definition,
                          plan: SessionPlan(definition: definition, language: "en", sides: sides, using: &rng))
    var clock = 50.0
    var count = 0
    while !session.isFinished {
        if case .instructions = session.phase {
            session.startBlock()
            continue
        }
        guard case let .trial(block, _) = session.phase, let trial = session.currentTrial else { break }
        clock += 0.25
        session.stimulusShown(at: clock)
        if count % 9 == 0 {
            session.respond(trial.correctSide == .left ? .right : .left, at: clock + 0.2)
        }
        clock += latency(block + 1) + Double(count % 7) * 0.01
        session.respond(trial.correctSide, at: clock)
        count += 1
    }
    return session
}

private func record(_ session: Session, participant: String = "P01", id: UUID = UUID(),
                    startedAt: Date = start) -> SessionRecord {
    SessionRecord(session: session, participant: participant, startedAt: startedAt,
                  finishedAt: startedAt.addingTimeInterval(312.5), environment: environment, id: id)
}

/// A minimal RFC 4180 reader, to check the writer against.
private func parseCSV(_ text: String) -> [[String]] {
    var rows: [[String]] = [], row: [String] = [], field = "", quoted = false
    var characters = text.makeIterator()
    var pending = characters.next()
    while let character = pending {
        pending = characters.next()
        if quoted {
            if character == "\"" {
                if pending == "\"" { field.append("\""); pending = characters.next() } else { quoted = false }
            } else {
                field.append(character)
            }
        } else if character == "\"" {
            quoted = true
        } else if character == "," {
            row.append(field); field = ""
        } else if character == "\n" {
            row.append(field); field = ""
            rows.append(row); row = []
        } else {
            field.append(character)
        }
    }
    return rows
}

@Suite("Trial records")
struct TrialRecordTests {
    @Test func onsetsAndFirstResponsesAreRecorded() throws {
        let session = try finishedSession()
        let trials = session.records
        #expect(trials.count == 180)
        #expect(trials[0].onsetMs == 0)
        #expect(zip(trials, trials.dropFirst()).allSatisfy { $0.onsetMs < $1.onsetMs })
        for (index, trial) in trials.enumerated() {
            if index % 9 == 0 {
                #expect(trial.errors == 1)
                #expect(abs(trial.firstLatencyMs - 200) < 1e-6)
                #expect(trial.latencyMs > trial.firstLatencyMs)
            } else {
                #expect(trial.errors == 0)
                #expect(trial.firstLatencyMs == trial.latencyMs)
            }
            #expect(trial.role == session.definition.category(trial.categoryID)?.role)
        }
        // The second trial starts one latency and one 250 ms pause after the first.
        #expect(abs(trials[1].onsetMs - (trials[0].latencyMs + 250)) < 1e-6)
    }
}

@Suite("Session record")
struct SessionRecordTests {
    @Test func describesTheSession() throws {
        let session = try finishedSession()
        let r = record(session)
        #expect(r.format == "open-tests/iat-session")
        #expect(r.formatVersion == 1)
        #expect(r.test.id == "gender-career")
        #expect(r.test.name == "Gender – Career IAT")
        #expect(r.test.language == "en")
        #expect(r.test.reference.target == "male")
        #expect(r.referencePairingFirst)
        #expect(r.blocks.count == 7)
        #expect(r.blocks[2].left == ["male", "career"])
        #expect(r.blocks[2].right == ["female", "family"])
        #expect(r.blocks.map(\.isScored) == [false, false, true, true, false, true, true])
        #expect(r.trials == session.records)
        #expect(r.errorCount == 20)
        #expect(r.durationSeconds == 312.5)
        #expect(r.scoreError == nil)
        let score = try #require(r.score)
        #expect(score == (try session.score()))
        #expect(score.isValid)
        #expect((score.d ?? 0) > 0.65)
    }

    @Test func theScoreFollowsTheReferenceWhenThePairingIsReversed() throws {
        let sides = SideAssignment(targets: ["female", "male"], attributes: ["career", "family"])
        let r = record(try finishedSession(sides: sides))
        #expect(!r.referencePairingFirst)
        #expect((r.score?.rawD ?? 0) > 0.65)
        #expect((r.score?.d ?? 0) < -0.65)
    }

    @Test func theScoreCanBeRecomputedFromTheRecordAlone() throws {
        let r = record(try finishedSession("flowers-insects", sides: nil))
        let latencies = Dictionary(grouping: r.trials, by: \.block).mapValues { $0.map(\.latencyMs) }
        let again = try DScore.compute(latencies: latencies, rules: r.scoring,
                                       orientation: r.referencePairingFirst ? 1 : -1)
        #expect(again == r.score)
    }

    @Test func anUnfinishedSessionIsStoredWithItsError() throws {
        let definition = try TestDefinition.bundled("gender-career")
        var session = Session(definition: definition, plan: SessionPlan(definition: definition))
        session.startBlock()
        session.stimulusShown(at: 1)
        session.respond(session.currentTrial!.correctSide, at: 1.5)
        let r = record(session)
        #expect(r.trials.count == 1)
        #expect(r.score == nil)
        #expect(r.scoreError?.contains("missingBlock") == true)
    }

    @Test func carriesTheDigestOfTheTestFileWhenGiven() throws {
        let session = try finishedSession()
        let digest = String(repeating: "ab", count: 32)
        let withDigest = SessionRecord(session: session, participant: "P01", startedAt: start,
                                       finishedAt: start.addingTimeInterval(300), environment: environment,
                                       testFileSHA256: digest)
        #expect(withDigest.test.fileSHA256 == digest)
        #expect(try SessionRecord.load(from: withDigest.jsonData()) == withDigest)
        #expect(SessionRecord.sessionsCSV([withDigest]).contains(digest))

        // Records written before the digest existed have no such value.
        var json = try JSONSerialization.jsonObject(with: record(session).jsonData()) as! [String: Any]
        var test = json["test"] as! [String: Any]
        #expect(test["fileSHA256"] == nil)
        test["fileSHA256"] = nil
        json["test"] = test
        let old = try SessionRecord.load(from: JSONSerialization.data(withJSONObject: json))
        #expect(old.test.fileSHA256 == nil)
        #expect(SessionRecord.sessionColumns.last == "test_file_sha256")
    }

    @Test func survivesJSON() throws {
        let r = record(try finishedSession())
        let data = try r.jsonData()
        #expect(try SessionRecord.load(from: data) == r)
        let text = try #require(String(data: data, encoding: .utf8))
        #expect(text.contains("\"startedAt\" : \"2027-01-15T08:00:00.000Z\""))
        #expect(text.contains("\"finishedAt\" : \"2027-01-15T08:05:12.500Z\""))
        #expect(text.contains("\"format\" : \"open-tests/iat-session\""))
    }

    /// Real clocks are finer than a millisecond; what is saved must read back equal.
    @Test(arguments: [0.0004, 0.0005, 0.1234567, 0.9996, 59.9999])
    func datesAreKeptToTheMillisecond(fraction: Double) throws {
        let r = record(try finishedSession(), startedAt: start.addingTimeInterval(fraction))
        #expect(try SessionRecord.load(from: r.jsonData()) == r)
        #expect(abs(r.startedAt.timeIntervalSince(start) - fraction) <= 0.0005 + 1e-9)
    }

    @Test func readsDatesWithoutMilliseconds() {
        #expect(Timestamp.date("2027-01-15T08:00:00Z") == start)
        #expect(Timestamp.date("2027-01-15T08:00:00.250Z") == start.addingTimeInterval(0.25))
        #expect(Timestamp.date("yesterday") == nil)
        #expect(Timestamp.string(start.addingTimeInterval(0.9996)) == "2027-01-15T08:00:01.000Z")
    }

    @Test func rejectsAnotherFormatVersion() throws {
        var r = record(try finishedSession())
        r.formatVersion = 2
        let data = try r.jsonData()
        #expect(throws: SessionRecord.RecordError.unsupportedFormat("open-tests/iat-session", 2)) {
            try SessionRecord.load(from: data)
        }
    }

    @Test func exportsSeveralRecordsOldestFirst() throws {
        let session = try finishedSession()
        let late = record(session, participant: "late", startedAt: start.addingTimeInterval(3600))
        let early = record(session, participant: "early")
        let data = try SessionRecord.jsonData(for: [late, early])
        #expect(try SessionRecord.loadAll(from: data) == [early, late])
    }
}

@Suite("CSV export")
struct CSVTests {
    @Test func trialsHaveOneRowPerTrial() throws {
        let id = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
        let r = record(try finishedSession(), id: id)
        let rows = parseCSV(SessionRecord.trialsCSV([r]))
        #expect(rows.count == 181)
        #expect(rows[0] == SessionRecord.trialColumns)
        #expect(rows.allSatisfy { $0.count == SessionRecord.trialColumns.count })

        let first = Dictionary(uniqueKeysWithValues: zip(rows[0], rows[1]))
        #expect(first["session_id"] == "11111111-2222-3333-4444-555555555555")
        #expect(first["participant"] == "P01")
        #expect(first["test_id"] == "gender-career")
        #expect(first["started_at"] == "2027-01-15T08:00:00.000Z")
        #expect(first["reference_pairing_first"] == "1")
        #expect(first["block"] == "1")
        #expect(first["block_scored"] == "0")
        #expect(first["block_left"] == "male")
        #expect(first["block_right"] == "female")
        #expect(first["trial"] == "1")
        #expect(first["onset_ms"] == "0.0")
        #expect(first["first_latency_ms"] == "200.0")
        #expect(first["latency_ms"] == "600.0")
        #expect(first["errors"] == "1")
        #expect(first["role"] == "target")

        let block3 = Dictionary(uniqueKeysWithValues: zip(rows[0], rows[41]))
        #expect(block3["block"] == "3")
        #expect(block3["block_scored"] == "1")
        #expect(block3["block_left"] == "male+career")
        #expect(block3["block_right"] == "female+family")

        // The latencies in the file give back the score.
        let column = rows[0].firstIndex(of: "latency_ms")!, block = rows[0].firstIndex(of: "block")!
        let latencies = Dictionary(grouping: rows.dropFirst(), by: { Int($0[block])! })
            .mapValues { $0.map { Double($0[column])! } }
        let again = try DScore.compute(latencies: latencies, rules: r.scoring)
        #expect(abs((again.d ?? 0) - (r.score?.d ?? 1)) < 1e-3)
    }

    @Test func sessionsHaveOneRowEachOldestFirst() throws {
        let session = try finishedSession()
        let late = record(session, participant: "late", startedAt: start.addingTimeInterval(3600))
        let early = record(session, participant: "early")
        let rows = parseCSV(SessionRecord.sessionsCSV([late, early]))
        #expect(rows.count == 3)
        #expect(rows[0] == SessionRecord.sessionColumns)
        let first = Dictionary(uniqueKeysWithValues: zip(rows[0], rows[1]))
        #expect(first["participant"] == "early")
        #expect(rows[2][1] == "late")
        #expect(first["finished_at"] == "2027-01-15T08:05:12.500Z")
        #expect(first["duration_s"] == "312.5")
        #expect(first["left_target"] == "male")
        #expect(first["left_attribute"] == "career")
        #expect(first["valid"] == "1")
        #expect(first["d_score"] == String(format: "%.6f", early.score!.d!))
        #expect(first["band"] == "0")
        #expect(first["scored_trials"] == "120")
        #expect(first["fast_trials"] == "0")
        #expect(first["errors"] == "20")
        #expect(first["device_model"] == "iPhone17,3")
        #expect(first["display_hz"] == "120")
        #expect(first["app_version"] == "2.0")
    }

    @Test func fieldsWithCommasQuotesAndLineBreaksAreQuoted() throws {
        let r = record(try finishedSession(), participant: "Rossi, \"Mario\"\nroom 2")
        let text = SessionRecord.sessionsCSV([r])
        #expect(text.contains("\"Rossi, \"\"Mario\"\"\nroom 2\""))
        let rows = parseCSV(text)
        #expect(rows.count == 2)
        #expect(rows[1][1] == "Rossi, \"Mario\"\nroom 2")
        #expect(parseCSV(SessionRecord.trialsCSV([r])).count == 181)
    }

    @Test func numbersUseADotWhateverTheRegion() throws {
        let r = record(try finishedSession())
        let rows = parseCSV(SessionRecord.trialsCSV([r]))
        let column = rows[0].firstIndex(of: "latency_ms")!
        #expect(rows.dropFirst().allSatisfy { $0[column].wholeMatch(of: /[0-9]+\.[0-9]/) != nil })
    }

    @Test func aTooFastSessionIsExportedAsNotValid() throws {
        let r = record(try finishedSession(latency: { _ in 0.2 }))
        let rows = parseCSV(SessionRecord.sessionsCSV([r]))
        let row = Dictionary(uniqueKeysWithValues: zip(rows[0], rows[1]))
        #expect(row["valid"] == "0")
        #expect(row["d_score"] == "")
        #expect(row["band"] == "")
        #expect(row["fast_trials"] == "120")
    }

    @Test func noRecordsGiveOnlyTheHeader() {
        #expect(SessionRecord.trialsCSV([]) == SessionRecord.trialColumns.joined(separator: ",") + "\n")
    }
}

@Suite("Session archive")
struct SessionArchiveTests {
    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("IATCoreTests-\(UUID().uuidString)", isDirectory: true)
            .appendingPathComponent("Sessions", isDirectory: true)
    }

    @Test func savesLoadsAndDeletes() throws {
        let archive = SessionArchive(directory: temporaryDirectory())
        defer { try? FileManager.default.removeItem(at: archive.directory.deletingLastPathComponent()) }
        #expect(archive.loadAll().isEmpty)

        let session = try finishedSession()
        let early = record(session, participant: "early")
        let late = record(session, participant: "late", startedAt: start.addingTimeInterval(3600))
        try archive.save(early)
        try archive.save(late)
        #expect(archive.loadAll() == [late, early])   // newest first

        var renamed = early
        renamed.participant = "renamed"
        try archive.save(renamed)
        #expect(archive.loadAll().map(\.participant) == ["late", "renamed"])

        try archive.delete(id: late.id)
        try archive.delete(id: late.id)   // deleting twice is fine
        #expect(archive.loadAll() == [renamed])
    }

    @Test func deleteAllRemovesOnlySessionRecords() throws {
        let archive = SessionArchive(directory: temporaryDirectory())
        defer { try? FileManager.default.removeItem(at: archive.directory.deletingLastPathComponent()) }
        let session = try finishedSession()
        try archive.save(record(session))
        try archive.save(record(session))
        let stranger = archive.directory.appendingPathComponent("notes.json")
        try Data("{\"mine\": true}".utf8).write(to: stranger)

        #expect(archive.loadAll().count == 2)   // the other file is skipped
        try archive.deleteAll()
        #expect(archive.loadAll().isEmpty)
        #expect(FileManager.default.fileExists(atPath: stranger.path))
    }
}
