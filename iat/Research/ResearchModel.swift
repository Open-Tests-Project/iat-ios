//
//  ResearchModel.swift
//  iat
//
//  Research mode: the settings a researcher chooses and the sessions saved on
//  this device. With research mode off the app saves nothing.
//

import Foundation
import IATCore
import Observation

@MainActor
@Observable
final class ResearchModel {
    private enum Key {
        static let isEnabled = "researchMode"
        static let showsScore = "researchShowsScore"
        static let pairingOrder = "researchPairingOrder"
    }

    /// Saves every finished session on the device.
    var isEnabled: Bool {
        didSet { defaults.set(isEnabled, forKey: Key.isEnabled) }
    }

    /// Whether a participant sees the score at the end, in research mode.
    var showsScoreToParticipant: Bool {
        didSet { defaults.set(showsScoreToParticipant, forKey: Key.showsScore) }
    }

    /// The pairing order the researcher chose for the next sessions.
    var chosenPairingOrder: PairingOrder {
        didSet { defaults.set(chosenPairingOrder.rawValue, forKey: Key.pairingOrder) }
    }

    /// Newest first.
    private(set) var sessions: [SessionRecord] = []

    /// Gives the SHA-256 of the file a test came from, by test id, so that
    /// each saved session says exactly which file produced it.
    @ObservationIgnored var testFileSHA256: (String) -> String? = { _ in nil }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let archive: SessionArchive

    init(defaults: UserDefaults = .standard, directory: URL = ResearchModel.sessionsDirectory) {
        self.defaults = defaults
        self.archive = SessionArchive(directory: directory)
        self.isEnabled = defaults.bool(forKey: Key.isEnabled)
        self.showsScoreToParticipant = defaults.bool(forKey: Key.showsScore)
        self.chosenPairingOrder = defaults.string(forKey: Key.pairingOrder).flatMap(PairingOrder.init) ?? .random
        self.sessions = archive.loadAll()
    }

    static var sessionsDirectory: URL {
        URL.applicationSupportDirectory.appending(path: "Sessions", directoryHint: .isDirectory)
    }

    // MARK: What a session should do

    /// The pairing order for the next session: the researcher's choice in
    /// research mode, random otherwise.
    var pairingOrder: PairingOrder { isEnabled ? chosenPairingOrder : .random }

    /// Whether the result screen shows the score. Always, outside research mode.
    var showsScore: Bool { !isEnabled || showsScoreToParticipant }

    /// Sets the device up for a study: research mode on, and the settings the
    /// study file gives. A setting the file leaves out stays as it is.
    func apply(_ study: StudySettings) {
        isEnabled = true
        if let shows = study.showScoreToParticipant { showsScoreToParticipant = shows }
        if let order = study.pairingOrder { chosenPairingOrder = order }
    }

    // MARK: Saved sessions

    /// Saves a finished session. Does nothing outside research mode.
    /// Returns whether the session was written.
    @discardableResult
    func save(_ session: Session, participant: String, startedAt: Date, finishedAt: Date) -> Bool {
        guard isEnabled else { return false }
        let record = SessionRecord(
            session: session,
            participant: participant.trimmingCharacters(in: .whitespacesAndNewlines),
            startedAt: startedAt, finishedAt: finishedAt, environment: .current,
            testFileSHA256: testFileSHA256(session.definition.id))
        do {
            try archive.save(record)
            sessions = archive.loadAll()
            return true
        } catch {
            return false
        }
    }

    func delete(_ records: [SessionRecord]) {
        for record in records {
            try? archive.delete(id: record.id)
        }
        sessions = archive.loadAll()
    }

    func deleteAll() {
        try? archive.deleteAll()
        sessions = archive.loadAll()
    }

    // MARK: Export

    /// Writes the saved sessions to a new temporary folder and returns the
    /// files: trials (CSV), sessions (CSV) and everything (JSON).
    func exportFiles(now: Date = Date()) throws -> [URL] {
        let exports = FileManager.default.temporaryDirectory.appending(path: "Exports", directoryHint: .isDirectory)
        try? FileManager.default.removeItem(at: exports)   // earlier exports
        try FileManager.default.createDirectory(at: exports, withIntermediateDirectories: true)

        let stamp = now.formatted(.verbatim(
            "\(year: .defaultDigits)\(month: .twoDigits)\(day: .twoDigits)-\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased))\(minute: .twoDigits)",
            locale: Locale(identifier: "en_US_POSIX"), timeZone: .current, calendar: Calendar(identifier: .gregorian)))
        let files: [(String, Data)] = [
            ("iat-trials-\(stamp).csv", Data(SessionRecord.trialsCSV(sessions).utf8)),
            ("iat-sessions-\(stamp).csv", Data(SessionRecord.sessionsCSV(sessions).utf8)),
            ("iat-sessions-\(stamp).json", try SessionRecord.jsonData(for: sessions)),
        ]
        return try files.map { name, data in
            let url = exports.appending(path: name)
            try data.write(to: url, options: [.atomic, .completeFileProtection])
            return url
        }
    }
}
