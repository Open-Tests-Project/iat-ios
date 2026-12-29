import Foundation

/// A finished session as research data: who took which test, on what device,
/// every trial with its timing, and the score.
///
/// This is the `open-tests/iat-session` format, version 1. A record is
/// self-contained: it carries the side assignment, the block layout and the
/// scoring rules, so the score can be recomputed from the trials without the
/// test definition.
public struct SessionRecord: Codable, Sendable, Equatable, Identifiable {
    public static let format = "open-tests/iat-session"
    public static let currentFormatVersion = 1

    public var format: String
    public var formatVersion: Int
    public var id: UUID
    /// The participant code or name the researcher typed. May be empty.
    public var participant: String
    /// The researcher's label for when in a study the session took place, for
    /// example "before", "after" or "2". Missing when none was set.
    public var timePoint: String?
    /// Wall-clock times, kept to the millisecond. They place the session in
    /// the day; the trial timings come from a monotonic clock instead.
    public var startedAt: Date
    public var finishedAt: Date
    public var test: Test
    public var sides: SideAssignment
    /// Whether the first combined blocks paired the reference target with the
    /// reference attribute (for Gender–Career: Male with Career).
    public var referencePairingFirst: Bool
    public var blocks: [Block]
    public var trials: [Session.TrialRecord]
    public var scoring: TestDefinition.ScoringRules
    /// Missing when the score could not be computed; `scoreError` says why.
    public var score: DScore.Result?
    public var scoreError: String?
    public var environment: Environment

    public struct Test: Codable, Sendable, Equatable {
        public var id: String
        public var version: String
        public var name: String
        public var language: String
        /// The reference pairing a positive D refers to.
        public var reference: TestDefinition.Reference
        /// SHA-256 of the definition or study file the test was loaded from, in
        /// lowercase hexadecimal, when known. It tells exactly which file
        /// produced the data, also for two files with the same id and version.
        public var fileSHA256: String?
    }

    public struct Block: Codable, Sendable, Equatable {
        public var number: Int
        /// Category ids shown on each side.
        public var left: [String]
        public var right: [String]
        public var trials: Int
        public var isScored: Bool
    }

    /// Where the session ran and how its times were measured. The app fills
    /// this in; IATCore only stores it.
    public struct Environment: Codable, Sendable, Equatable {
        public var app: String
        public var appVersion: String
        public var appBuild: String
        /// The hardware identifier, for example `iPhone17,3`.
        public var deviceModel: String
        public var system: String
        public var systemVersion: String
        /// The display's highest refresh rate in Hz, when known. One frame at
        /// this rate is the resolution of the stimulus onset times.
        public var displayHz: Double?
        /// How stimulus onsets were timestamped, in words.
        public var onsetClock: String
        /// How responses were timestamped, in words.
        public var responseClock: String
        /// What the participant answered with. Missing in records written
        /// before there was a choice, which were all answered on the touch
        /// screen: read `input` for the value with that default.
        public var responseInput: ResponseInput?
        /// The size of the app's window when the session started, in points
        /// (dp on Android): a size of the layout, not millimetres. Missing in
        /// records written before the app saved it.
        public var windowWidth: Double?
        public var windowHeight: Double?
        /// The system's text size setting, as the factor it applies to
        /// ordinary body text: 1 when untouched. Larger text may be scaled by
        /// less, so this is not how much larger the stimulus was.
        public var textScale: Double?
        /// The app's measurement version: a whole number from 1 that the app
        /// raises only when a change touches what is measured (the timing, what
        /// is shown and where, the procedure, how an answer is taken). Missing in
        /// records written before the app saved it.
        public var measurementVersion: Int?

        /// What the participant answered with; the touch screen when the record does not say.
        public var input: ResponseInput { responseInput ?? .touch }

        public init(app: String, appVersion: String, appBuild: String, deviceModel: String,
                    system: String, systemVersion: String, displayHz: Double?,
                    onsetClock: String, responseClock: String, responseInput: ResponseInput? = nil,
                    windowWidth: Double? = nil, windowHeight: Double? = nil, textScale: Double? = nil,
                    measurementVersion: Int? = nil) {
            self.app = app
            self.appVersion = appVersion
            self.appBuild = appBuild
            self.deviceModel = deviceModel
            self.system = system
            self.systemVersion = systemVersion
            self.displayHz = displayHz
            self.onsetClock = onsetClock
            self.responseClock = responseClock
            self.responseInput = responseInput
            self.windowWidth = windowWidth
            self.windowHeight = windowHeight
            self.textScale = textScale
            self.measurementVersion = measurementVersion
        }
    }

    /// What a participant answers with.
    public enum ResponseInput: String, Codable, Sendable, CaseIterable {
        /// The two buttons on the touch screen.
        case touch
        /// Two keys of a hardware keyboard.
        case keyboard
    }

    /// Builds the record of a session. The session should be finished; an
    /// unfinished one is stored with the trials it has and a `scoreError`.
    public init(session: Session, participant: String, startedAt: Date, finishedAt: Date,
                environment: Environment, testFileSHA256: String? = nil, timePoint: String? = nil,
                id: UUID = UUID()) {
        let definition = session.definition
        let plan = session.plan
        self.format = Self.format
        self.formatVersion = Self.currentFormatVersion
        self.id = id
        self.participant = participant
        let label = timePoint?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.timePoint = label.isEmpty ? nil : label
        self.startedAt = Timestamp.rounded(startedAt)
        self.finishedAt = Timestamp.rounded(finishedAt)
        self.test = Test(id: definition.id, version: definition.version,
                         name: definition.displayName(in: plan.language),
                         language: plan.language, reference: definition.reference,
                         fileSHA256: testFileSHA256)
        self.sides = plan.sides
        self.referencePairingFirst = plan.pairsReferenceFirst(in: definition)
        self.blocks = plan.blocks.map {
            Block(number: $0.number, left: $0.left.map(\.categoryID), right: $0.right.map(\.categoryID),
                  trials: $0.trials.count, isScored: $0.isScored)
        }
        self.trials = session.records
        self.scoring = definition.scoring
        do {
            self.score = try session.score()
            self.scoreError = nil
        } catch {
            self.score = nil
            self.scoreError = String(describing: error)
        }
        self.environment = environment
    }

    /// From the start of the session to its end, in whole milliseconds, as the
    /// two times are saved.
    public var durationMilliseconds: Int64 {
        Timestamp.milliseconds(finishedAt) - Timestamp.milliseconds(startedAt)
    }

    public var durationSeconds: Double { Double(durationMilliseconds) / 1000 }
    public var errorCount: Int { trials.reduce(0) { $0 + $1.errors } }
}

// MARK: - JSON

extension SessionRecord {
    public enum RecordError: Error, Equatable, CustomStringConvertible {
        case unsupportedFormat(String, Int)

        public var description: String {
            switch self {
            case let .unsupportedFormat(format, version):
                "unsupported session format \(format) version \(version)"
            }
        }
    }

    private static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(Timestamp.string(date))
        }
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return encoder
    }

    private static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            guard let date = Timestamp.date(text) else {
                throw DecodingError.dataCorruptedError(in: container, debugDescription: "not an ISO 8601 date: \(text)")
            }
            return date
        }
        return decoder
    }

    /// The record as a JSON document (dates in ISO 8601, UTC, with milliseconds).
    public func jsonData() throws -> Data {
        try Self.encoder().encode(self)
    }

    /// Several records as one JSON array, oldest first.
    public static func jsonData(for records: [SessionRecord]) throws -> Data {
        try encoder().encode(records.sorted { $0.startedAt < $1.startedAt })
    }

    /// Reads an array written by `jsonData(for:)`.
    public static func loadAll(from data: Data) throws -> [SessionRecord] {
        let records = try decoder().decode([SessionRecord].self, from: data)
        if let other = records.first(where: { $0.format != format || $0.formatVersion != currentFormatVersion }) {
            throw RecordError.unsupportedFormat(other.format, other.formatVersion)
        }
        return records
    }

    // MARK: The export

    /// What the first file of an export calls itself.
    public static let exportFormat = "open-tests/iat-export"

    /// The saved sessions a selection holds.
    public static func held(by selection: ExportSelection, among saved: [SessionRecord]) -> [SessionRecord] {
        saved.filter { selection.holds(test: $0.test.id, timePoint: $0.timePoint, startedAt: $0.startedAt) }
    }

    /// The zip a researcher takes away: what the export is, the two tables,
    /// the sessions as they were saved and the codebook, for the sessions
    /// the selection holds among those saved on the device. Throws
    /// `ExportBundle.Failure.noSession` when it holds none.
    ///
    /// `app` is the app that makes the export, as a saved session names it;
    /// `calendar` is the Gregorian calendar in the time zone of the device.
    public static func export(_ saved: [SessionRecord], selection: ExportSelection = ExportSelection(),
                              app: Environment, at moment: Date, calendar: Calendar) throws -> ExportBundle {
        let held = held(by: selection, among: saved)
        return try ExportBundle.make(
            prefix: "iat", format: exportFormat, app: app.app, appVersion: app.appVersion, appBuild: app.appBuild,
            exportedAt: moment, calendar: calendar, selection: selection,
            sessions: held.count, savedSessions: saved.count,
            tables: [
                ("trials.csv", Data(trialsCSV(held).utf8)),
                ("sessions.csv", Data(sessionsCSV(held).utf8)),
                ("sessions.json", try jsonData(for: held)),
                ("codebook.csv", Data(codebookCSV(for: held).utf8)),
            ])
    }

    public static func load(from data: Data) throws -> SessionRecord {
        let record = try decoder().decode(SessionRecord.self, from: data)
        guard record.format == format, record.formatVersion == currentFormatVersion else {
            throw RecordError.unsupportedFormat(record.format, record.formatVersion)
        }
        return record
    }
}

// MARK: - CSV

extension SessionRecord {
    public static let trialColumns = [
        "session_id", "participant", "test_id", "test_version", "language", "started_at",
        "reference_pairing_first", "block", "block_scored", "block_left", "block_right",
        "trial", "stimulus", "category", "role", "correct_side",
        "onset_ms", "first_latency_ms", "latency_ms", "errors", "time_point", "response_input",
    ]

    /// The columns of the sessions file. `pairs` is the largest number of
    /// scoring pairs among the sessions: there is one `d_pair_` column for
    /// each, and never fewer than two.
    public static func sessionColumns(pairs: Int = 2) -> [String] {
        [
            "session_id", "participant", "test_id", "test_version", "language", "started_at", "finished_at",
            "duration_s", "reference_pairing_first", "left_target", "left_attribute",
            "valid", "d_score", "raw_d", "band", "scored_trials", "fast_trials", "errors", "score_error",
            "device_model", "system", "system_version", "display_hz", "app_version", "app_build",
            "window_width", "window_height", "text_scale",
            "test_file_sha256", "time_point", "response_input",
            "error_rate", "slow_trials", "mean_latency_ms", "d_odd", "d_even",
            "measurement_version",
        ] + (1...max(2, pairs)).map { "d_pair_\($0)" }
    }

    static func pairColumns(for records: [SessionRecord]) -> Int {
        max(2, records.map(\.scoring.pairs.count).max() ?? 0)
    }

    /// One row per trial, in long format, for R, Python, SPSS or a spreadsheet.
    /// UTF-8, comma-separated, with a header row. Sessions are ordered oldest first.
    public static func trialsCSV(_ records: [SessionRecord]) -> String {
        var rows = [trialColumns]
        for record in records.sorted(by: { $0.startedAt < $1.startedAt }) {
            let blocks = Dictionary(uniqueKeysWithValues: record.blocks.map { ($0.number, $0) })
            for trial in record.trials {
                let block = blocks[trial.block]
                rows.append([
                    record.id.uuidString, record.participant, record.test.id, record.test.version,
                    record.test.language, timestamp(record.startedAt),
                    flag(record.referencePairingFirst), String(trial.block),
                    block.map { flag($0.isScored) } ?? "",
                    block?.left.joined(separator: "+") ?? "", block?.right.joined(separator: "+") ?? "",
                    String(trial.trial), trial.stimulus, trial.categoryID, trial.role.rawValue,
                    trial.correctSide.rawValue,
                    number(trial.onsetMs, decimals: 1), number(trial.firstLatencyMs, decimals: 1),
                    number(trial.latencyMs, decimals: 1), String(trial.errors),
                    record.timePoint ?? "", record.environment.input.rawValue,
                ])
            }
        }
        return csv(rows)
    }

    /// One row per session, with the score and the device.
    public static func sessionsCSV(_ records: [SessionRecord]) -> String {
        let pairs = pairColumns(for: records)
        var rows = [sessionColumns(pairs: pairs)]
        for record in records.sorted(by: { $0.startedAt < $1.startedAt }) {
            let score = record.score
            let environment = record.environment
            let quality = record.quality
            func decimals6(_ value: Double?) -> String { value.map { number($0, decimals: 6) } ?? "" }
            let row: [String] = [
                record.id.uuidString, record.participant, record.test.id, record.test.version,
                record.test.language, timestamp(record.startedAt), timestamp(record.finishedAt),
                tenthsOfASecond(record.durationMilliseconds), flag(record.referencePairingFirst),
                record.sides.targets.first ?? "", record.sides.attributes.first ?? "",
                score.map { flag($0.isValid) } ?? "",
                score?.d.map { number($0, decimals: 6) } ?? "",
                score?.rawD.map { number($0, decimals: 6) } ?? "",
                score?.band.map(String.init) ?? "",
                score.map { String($0.trialCount) } ?? "", score.map { String($0.fastCount) } ?? "",
                String(record.errorCount), record.scoreError ?? "",
                environment.deviceModel, environment.system, environment.systemVersion,
                environment.displayHz.map { number($0, decimals: 0) } ?? "",
                environment.appVersion, environment.appBuild,
                environment.windowWidth.map { number($0, decimals: 1) } ?? "",
                environment.windowHeight.map { number($0, decimals: 1) } ?? "",
                environment.textScale.map { number($0, decimals: 2) } ?? "",
                record.test.fileSHA256 ?? "", record.timePoint ?? "", environment.input.rawValue,
                decimals6(quality.errorRate), String(quality.slowTrials),
                quality.meanLatencyMs.map { number($0, decimals: 1) } ?? "",
                decimals6(quality.dOdd), decimals6(quality.dEven),
                environment.measurementVersion.map(String.init) ?? "",
            ]
            let ratios: [String] = (0..<pairs).map { decimals6($0 < quality.dPairs.count ? quality.dPairs[$0] : nil) }
            rows.append(row + ratios)
        }
        return csv(rows)
    }

    private static func flag(_ value: Bool) -> String { value ? "1" : "0" }

    /// A fixed number of decimals with a dot, whatever the device's region.
    private static func number(_ value: Double, decimals: Int) -> String {
        String(format: "%.\(decimals)f", locale: Locale(identifier: "en_US_POSIX"), value)
    }

    /// Milliseconds as seconds with one decimal. Half a tenth rounds up
    /// (265 650 ms is `265.7`), worked out in whole numbers: the difference of
    /// two dates as a `Double` falls just above or just below the half by chance.
    static func tenthsOfASecond(_ milliseconds: Int64) -> String {
        let shifted = milliseconds + 50
        let tenths = shifted >= 0 ? shifted / 100 : -((99 - shifted) / 100)   // rounded down
        return (tenths < 0 ? "-" : "") + "\(abs(tenths) / 10).\(abs(tenths) % 10)"
    }

    private static func timestamp(_ date: Date) -> String {
        Timestamp.string(date)
    }

    /// RFC 4180: fields with a comma, a quote or a line break are quoted, and
    /// quotes inside them doubled.
    static func csv(_ rows: [[String]]) -> String {
        rows.map { row in
            row.map { field in
                guard field.contains(where: { $0 == "," || $0 == "\"" || $0.isNewline }) else { return field }
                return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
            }.joined(separator: ",")
        }.joined(separator: "\n") + "\n"
    }
}

// MARK: - Dates

/// ISO 8601 in UTC with milliseconds, for example `2027-01-15T08:00:00.000Z`.
enum Timestamp {
    static func milliseconds(_ date: Date) -> Int64 {
        Int64((date.timeIntervalSince1970 * 1000).rounded())
    }

    /// The date to the nearest millisecond, so that it reads back unchanged.
    static func rounded(_ date: Date) -> Date {
        Date(timeIntervalSince1970: Double(milliseconds(date)) / 1000)
    }

    static func string(_ date: Date) -> String {
        let total = milliseconds(date)
        let seconds = Int64((Double(total) / 1000).rounded(.down))
        let whole = Date(timeIntervalSince1970: Double(seconds)).formatted(.iso8601)
        return whole.dropLast() + String(format: ".%03dZ", Int(total - seconds * 1000))
    }

    static func date(_ text: String) -> Date? {
        let parsed = (try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(text))
            ?? (try? Date.ISO8601FormatStyle().parse(text))
        return parsed.map(rounded)
    }
}
