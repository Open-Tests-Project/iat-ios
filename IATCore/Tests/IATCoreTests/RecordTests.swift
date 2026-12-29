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
                    startedAt: Date = start, lasting duration: TimeInterval = 312.5,
                    timePoint: String? = nil) -> SessionRecord {
    SessionRecord(session: session, participant: participant, startedAt: startedAt,
                  finishedAt: startedAt.addingTimeInterval(duration), environment: environment,
                  timePoint: timePoint, id: id)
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
        #expect(SessionRecord.sessionColumns().contains("test_file_sha256"))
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
        #expect(rows[0] == SessionRecord.sessionColumns())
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

@Suite("Quality figures and reliability")
struct QualityTests {
    private let scoredBlocks: Set<Int> = [3, 4, 6, 7]

    /// D from some of the scored trials, computed here from the record's trials.
    private func d(of r: SessionRecord, where keep: (Session.TrialRecord) -> Bool) throws -> Double {
        let latencies = Dictionary(grouping: r.trials.filter { scoredBlocks.contains($0.block) && keep($0) }, by: \.block)
            .mapValues { $0.map(\.latencyMs) }
        return try #require(try DScore.compute(latencies: latencies, rules: r.scoring,
                                               orientation: r.referencePairingFirst ? 1 : -1).d)
    }

    @Test func countsErrorsAndSlowTrialsInTheScoredBlocks() throws {
        var r = record(try finishedSession())
        let scored = r.trials.filter { scoredBlocks.contains($0.block) }
        #expect(r.quality.trials == 120)
        #expect(r.quality.errorRate == Double(scored.filter { $0.errors > 0 }.count) / 120)
        #expect(r.quality.errorRate! > 0.1 && r.quality.errorRate! < 0.12)   // every ninth trial
        #expect(r.quality.slowTrials == 0)
        let used = scored.map(\.latencyMs)
        #expect(abs(r.quality.meanLatencyMs! - used.reduce(0, +) / 120) < 1e-9)

        // A trial over the upper limit is counted, and left out of the mean.
        let index = try #require(r.trials.firstIndex { $0.block == 4 })
        r.trials[index].latencyMs = 12_000
        #expect(r.quality.slowTrials == 1)
        #expect(r.quality.meanLatencyMs! < 1_100)
        // A slow trial in a practice block is not.
        r.trials[0].latencyMs = 12_000
        #expect(r.quality.slowTrials == 1 && r.quality.trials == 120)
    }

    @Test func givesTheScoreOfEachHalfAndOfEachPair() throws {
        let r = record(try finishedSession())
        let quality = r.quality
        let whole = try #require(r.score?.d)
        #expect(abs(quality.dOdd! - (try d(of: r) { $0.trial % 2 == 1 })) < 1e-12)
        #expect(abs(quality.dEven! - (try d(of: r) { $0.trial % 2 == 0 })) < 1e-12)
        #expect(quality.dOdd != quality.dEven)
        #expect(abs(quality.dOdd! - whole) < 0.2 && abs(quality.dEven! - whole) < 0.2)

        // With per-pair scoring, D is the mean of the pairs.
        #expect(quality.dPairs.count == 2)
        #expect(abs((quality.dPairs[0]! + quality.dPairs[1]!) / 2 - whole) < 1e-12)
        // The first pair by hand: blocks 3 and 6, with the standard deviation the rules ask for.
        let third = r.trials.filter { $0.block == 3 }.map(\.latencyMs)
        let sixth = r.trials.filter { $0.block == 6 }.map(\.latencyMs)
        let byHand = (DScore.mean(sixth) - DScore.mean(third))
            / DScore.standardDeviation(third + sixth, kind: r.scoring.standardDeviation)
        #expect(abs(quality.dPairs[0]! - byHand) < 1e-12)
    }

    @Test func halvesAndPairsFollowTheReferenceDirection() throws {
        // The reversed pairing first: the raw score changes sign, D does not.
        let reversed = record(try finishedSession(
            sides: SideAssignment(targets: ["male", "female"], attributes: ["family", "career"])))
        #expect(!reversed.referencePairingFirst)
        let whole = try #require(reversed.score?.d)
        let quality = reversed.quality
        #expect(whole < 0 && quality.dOdd! < 0 && quality.dEven! < 0)
        #expect(abs((quality.dPairs[0]! + quality.dPairs[1]!) / 2 - whole) < 1e-12)
    }

    @Test func aSessionThatIsNotValidHasNoHalves() throws {
        let quality = record(try finishedSession(latency: { _ in 0.2 })).quality
        #expect(quality.dOdd == nil && quality.dEven == nil)
        #expect(quality.dPairs == [nil, nil])
        #expect(quality.errorRate != nil && quality.meanLatencyMs != nil)
    }

    @Test func splitHalfReliabilityIsTheSteppedUpCorrelationOfTheHalves() throws {
        // r = 0.8 by hand: deviations (−1.5, −0.5, 0.5, 1.5) and (−1.5, 0.5, −0.5, 1.5).
        let reliability = try #require(SplitHalfReliability(halves: [(1, 1), (2, 3), (3, 2), (4, 4)]))
        #expect(reliability.sessions == 4)
        #expect(abs(reliability.correlation - 0.8) < 1e-12)
        #expect(abs(reliability.spearmanBrown - 1.6 / 1.8) < 1e-12)
        #expect(abs(SplitHalfReliability(halves: [(1, 2), (2, 4), (3, 6)])!.spearmanBrown - 1) < 1e-12)

        // Too few sessions, or a half that does not vary.
        #expect(SplitHalfReliability(halves: [(1, 2), (2, 4)]) == nil)
        #expect(SplitHalfReliability(halves: [(1, 2), (1, 4), (1, 6)]) == nil)
        #expect(SplitHalfReliability(halves: [(1, 3), (2, 2), (3, 1)]) == nil)   // r = −1
    }

    @Test func splitHalfReliabilityOfRecordsLeavesOutSessionsWithoutAScore() throws {
        let records = try [1.0, 0.9, 0.8, 0.7].map { slow in
            record(try finishedSession(latency: { $0 >= 6 ? slow : 0.6 }))
        } + [record(try finishedSession(latency: { _ in 0.2 }))]
        let reliability = try #require(SplitHalfReliability(records))
        #expect(reliability.sessions == 4)
        #expect(reliability.correlation > 0.9)
        #expect(reliability.spearmanBrown > reliability.correlation)
        #expect(SplitHalfReliability(Array(records.suffix(2))) == nil)
    }
}

@Suite("Duration of a session")
struct DurationTests {
    /// The duration in the sessions file of a session that starts `offset` ms
    /// after the reference start and lasts `milliseconds`.
    private func written(_ milliseconds: Int, startingAfter offset: Int = 0) throws -> String {
        let session = try finishedSession()
        let begin = start.addingTimeInterval(Double(offset) / 1000)
        let finish = Date(timeIntervalSince1970: begin.timeIntervalSince1970 + Double(milliseconds) / 1000)
        let saved = SessionRecord(session: session, participant: "P01", startedAt: begin, finishedAt: finish,
                                  environment: environment)
        #expect(saved.durationMilliseconds == Int64(milliseconds))
        let rows = parseCSV(SessionRecord.sessionsCSV([saved]))
        return try #require(Dictionary(uniqueKeysWithValues: zip(rows[0], rows[1]))["duration_s"])
    }

    @Test func isTheNearestTenthOfASecond() throws {
        #expect(try written(312_500) == "312.5")
        #expect(try written(312_449) == "312.4")
        #expect(try written(312_451) == "312.5")
        #expect(try written(0) == "0.0")
        #expect(try written(49) == "0.0")
        #expect(try written(59_960) == "60.0")
    }

    /// The difference of two dates is not an exact number of milliseconds, so
    /// a duration that ends in 50 ms once went up or down by chance.
    @Test func halfATenthAlwaysRoundsUp() throws {
        #expect(try written(265_650) == "265.7")
        #expect(try written(50) == "0.1")
        let session = try finishedSession()
        var down: [Int] = []
        for step in 0..<2000 {
            let milliseconds = 100_050 + step * 100          // 100.05 s, 100.15 s, …
            let begin = start.addingTimeInterval(Double(step * 7919 % 1000) / 1000)
            let finish = Date(timeIntervalSince1970: begin.timeIntervalSince1970 + Double(milliseconds) / 1000)
            let saved = SessionRecord(session: session, participant: "P01", startedAt: begin, finishedAt: finish,
                                      environment: environment)
            let rows = parseCSV(SessionRecord.sessionsCSV([saved]))
            let text = rows[1][rows[0].firstIndex(of: "duration_s") ?? 0]
            let tenths = (milliseconds + 50) / 100
            if text != "\(tenths / 10).\(tenths % 10)" { down.append(milliseconds) }
        }
        #expect(down.isEmpty, "\(down.count) of 2000 durations went down, the first \(down.first ?? 0) ms")
    }

    @Test func aClockSetBackGivesANegativeDuration() throws {
        let session = try finishedSession()
        let saved = SessionRecord(session: session, participant: "P01", startedAt: start,
                                  finishedAt: start.addingTimeInterval(-0.25), environment: environment)
        let rows = parseCSV(SessionRecord.sessionsCSV([saved]))
        #expect(rows[1][rows[0].firstIndex(of: "duration_s") ?? 0] == "-0.2")
        #expect(saved.durationSeconds == -0.25)
    }
}

@Suite("Time point and codebook")
struct CodebookTests {
    @Test func theTimePointIsSavedAndExported() throws {
        let session = try finishedSession()
        let before = record(session, timePoint: "  before ")
        #expect(before.timePoint == "before")
        #expect(record(session, timePoint: "  ").timePoint == nil)
        #expect(record(session).timePoint == nil)
        #expect(try SessionRecord.load(from: before.jsonData()) == before)

        // Records written before the label existed have none.
        var json = try JSONSerialization.jsonObject(with: before.jsonData()) as! [String: Any]
        json["timePoint"] = nil
        #expect(try SessionRecord.load(from: JSONSerialization.data(withJSONObject: json)).timePoint == nil)

        let sessions = parseCSV(SessionRecord.sessionsCSV([before]))
        #expect(Dictionary(uniqueKeysWithValues: zip(sessions[0], sessions[1]))["time_point"] == "before")
        let trials = parseCSV(SessionRecord.trialsCSV([before]))
        let column = try #require(trials[0].firstIndex(of: "time_point"))
        #expect(trials.dropFirst().allSatisfy { $0[column] == "before" })
    }

    @Test func theWindowAndTheTextSizeAreSavedWhenKnown() throws {
        let session = try finishedSession()
        var seen = environment
        seen.windowWidth = 393
        seen.windowHeight = 852
        seen.textScale = 1.35
        let known = SessionRecord(session: session, participant: "P01", startedAt: start,
                                  finishedAt: start.addingTimeInterval(300), environment: seen)
        let read = try SessionRecord.load(from: known.jsonData())
        #expect(read == known)
        #expect(read.environment.windowWidth == 393 && read.environment.windowHeight == 852)
        #expect(read.environment.textScale == 1.35)

        // Records written before the app saved them do not have the fields, and are written back without them.
        let earlier = record(session)
        #expect(earlier.environment.windowWidth == nil && earlier.environment.textScale == nil)
        let text = String(decoding: try earlier.jsonData(), as: UTF8.self)
        #expect(!text.contains("windowWidth") && !text.contains("windowHeight") && !text.contains("textScale"))
        #expect(try SessionRecord.load(from: earlier.jsonData()) == earlier)
    }

    @Test func theMeasurementVersionIsSavedAndWrittenToTheSessionsTable() throws {
        let session = try finishedSession()
        var measured = environment
        measured.measurementVersion = 3
        let known = SessionRecord(session: session, participant: "P01", startedAt: start,
                                  finishedAt: start.addingTimeInterval(300), environment: measured)
        #expect(String(decoding: try known.jsonData(), as: UTF8.self).contains("\"measurementVersion\" : 3"))
        #expect(try SessionRecord.load(from: known.jsonData()).environment.measurementVersion == 3)

        // A session saved before the app wrote the number is read, and its column is empty.
        let earlier = record(session, startedAt: start.addingTimeInterval(600))
        #expect(earlier.environment.measurementVersion == nil)
        #expect(!String(decoding: try earlier.jsonData(), as: UTF8.self).contains("measurementVersion"))
        #expect(try SessionRecord.load(from: earlier.jsonData()) == earlier)

        let table = parseCSV(SessionRecord.sessionsCSV([known, earlier]))
        let column = try #require(table[0].firstIndex(of: "measurement_version"))
        // After the figures that follow from the trials, before the columns of the pairs.
        #expect(table[0][column - 1] == "d_even" && table[0][column + 1] == "d_pair_1")
        #expect(table[1][column] == "3" && table[2][column] == "")
        let codebook = parseCSV(SessionRecord.codebookCSV(for: [known]))
        #expect(codebook.contains { $0[0] == "sessions" && $0[1] == "measurement_version" && $0[2] == "integer" })

        // The number the app saves is a whole number from 1.
        #expect(measurementVersion >= 1)
    }

    @Test func theWayOfAnsweringIsSavedAndExported() throws {
        let session = try finishedSession()
        var keyboard = environment
        keyboard.responseInput = .keyboard
        let typed = SessionRecord(session: session, participant: "P01", startedAt: start,
                                  finishedAt: start.addingTimeInterval(300), environment: keyboard)
        #expect(typed.environment.input == .keyboard)
        #expect(try SessionRecord.load(from: typed.jsonData()) == typed)

        // Records written before there was a choice do not say: they were answered on the screen.
        let touched = record(session)
        #expect(touched.environment.responseInput == nil)
        #expect(touched.environment.input == .touch)
        #expect(try SessionRecord.load(from: touched.jsonData()) == touched)
        // Such a record is written back as it was, without the field.
        #expect(!String(decoding: try touched.jsonData(), as: UTF8.self).contains("responseInput"))
        #expect(String(decoding: try typed.jsonData(), as: UTF8.self).contains("\"responseInput\" : \"keyboard\""))

        let sessions = parseCSV(SessionRecord.sessionsCSV([typed, touched]))
        let column = try #require(sessions[0].firstIndex(of: "response_input"))
        #expect(Set(sessions.dropFirst().map { $0[column] }) == ["keyboard", "touch"])
        let trials = parseCSV(SessionRecord.trialsCSV([typed]))
        let trialColumn = try #require(trials[0].firstIndex(of: "response_input"))
        #expect(trials.dropFirst().allSatisfy { $0[trialColumn] == "keyboard" })
    }

    @Test func theSessionsFileCarriesTheQualityFigures() throws {
        let r = record(try finishedSession())
        let rows = parseCSV(SessionRecord.sessionsCSV([r]))
        #expect(rows.allSatisfy { $0.count == rows[0].count })
        let row = Dictionary(uniqueKeysWithValues: zip(rows[0], rows[1]))
        let quality = r.quality
        #expect(row["error_rate"] == String(format: "%.6f", quality.errorRate!))
        #expect(row["slow_trials"] == "0")
        #expect(row["mean_latency_ms"] == String(format: "%.1f", quality.meanLatencyMs!))
        #expect(row["d_odd"] == String(format: "%.6f", quality.dOdd!))
        #expect(row["d_even"] == String(format: "%.6f", quality.dEven!))
        #expect(row["d_pair_1"] == String(format: "%.6f", quality.dPairs[0]!))
        #expect(row["d_pair_2"] == String(format: "%.6f", quality.dPairs[1]!))

        let invalid = parseCSV(SessionRecord.sessionsCSV([record(try finishedSession(latency: { _ in 0.2 }))]))
        let empty = Dictionary(uniqueKeysWithValues: zip(invalid[0], invalid[1]))
        #expect(empty["d_odd"] == "" && empty["d_even"] == "" && empty["d_pair_1"] == "")
        #expect(empty["error_rate"] != "")
    }

    @Test func thereIsOneColumnForEachPairAndNeverFewerThanTwo() {
        #expect(SessionRecord.sessionColumns(pairs: 1).suffix(2) == ["d_pair_1", "d_pair_2"])
        #expect(SessionRecord.sessionColumns().suffix(2) == ["d_pair_1", "d_pair_2"])
        #expect(SessionRecord.sessionColumns(pairs: 3).suffix(3) == ["d_pair_1", "d_pair_2", "d_pair_3"])
    }

    @Test func theCodebookDescribesEveryColumnOfBothFiles() throws {
        let entries = SessionRecord.codebook()
        #expect(entries.filter { $0.file == .trials }.map(\.column) == SessionRecord.trialColumns)
        #expect(entries.filter { $0.file == .sessions }.map(\.column) == SessionRecord.sessionColumns())
        #expect(entries.allSatisfy { $0.description.count > 15 && $0.description.hasSuffix(".") })
        #expect(SessionRecord.codebook(pairs: 3).last?.column == "d_pair_3")

        let rows = parseCSV(SessionRecord.codebookCSV(for: [record(try finishedSession())]))
        #expect(rows[0] == ["file", "column", "type", "description"])
        #expect(rows.count == 1 + entries.count)
        #expect(rows.allSatisfy { $0.count == 4 })
        #expect(rows[1] == ["trials", "session_id", "text", entries[0].description])
        #expect(rows.contains { $0[0] == "sessions" && $0[1] == "d_score" && $0[2] == "number" })
        #expect(rows.contains { $0[0] == "sessions" && $0[1] == "valid" && $0[2] == "flag" })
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

    @Test func keepsSessionsOutOfTheBackups() throws {
        let archive = SessionArchive(directory: temporaryDirectory())
        defer { try? FileManager.default.removeItem(at: archive.directory.deletingLastPathComponent()) }
        func excluded(_ url: URL) throws -> Bool {
            var url = url
            url.removeAllCachedResourceValues()
            return try url.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true
        }
        func include(_ url: URL) throws {
            var url = url
            var values = URLResourceValues()
            values.isExcludedFromBackup = false
            try url.setResourceValues(values)
        }

        var saved = record(try finishedSession(), participant: "first")
        try archive.save(saved)
        let file = archive.directory.appendingPathComponent(saved.id.uuidString).appendingPathExtension("json")
        #expect(try excluded(archive.directory))
        #expect(try excluded(file))

        // Written again, the record is a new file, and is kept out with its
        // directory.
        saved.participant = "again"
        try archive.save(saved)
        #expect(try excluded(file))

        // Sessions that an earlier version of the app left in the backups
        // are taken out of them when they are read.
        try include(archive.directory)
        #expect(try !excluded(archive.directory))
        #expect(try !excluded(file))
        #expect(archive.loadAll().count == 1)
        #expect(try excluded(archive.directory))
        #expect(try excluded(file))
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
