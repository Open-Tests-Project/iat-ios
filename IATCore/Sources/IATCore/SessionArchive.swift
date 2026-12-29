import Foundation

/// Session records kept as files in one directory: one `<id>.json` per session.
///
/// Nothing leaves the device through the archive, not in a backup of the
/// device either. Exporting is the app's job
/// (see `SessionRecord.trialsCSV` and `SessionRecord.jsonData(for:)`).
public struct SessionArchive: Sendable {
    public let directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    private func url(for id: UUID) -> URL {
        directory.appendingPathComponent(id.uuidString).appendingPathExtension("json")
    }

    /// Writes the record, replacing an earlier one with the same id.
    public func save(_ record: SessionRecord) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        keepOutOfBackups()
        var options: Data.WritingOptions = [.atomic]
        #if os(iOS)
        // Encrypted while the device is locked.
        options.insert(.completeFileProtection)
        #endif
        try record.jsonData().write(to: url(for: record.id), options: options)
    }

    /// Every readable record, newest first. A file that is not a session
    /// record of a supported version is skipped and left in place.
    public func loadAll() -> [SessionRecord] {
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        // What an earlier version of the app left in the backups is taken
        // out of them the first time it is read.
        keepOutOfBackups()
        return files
            .filter { $0.pathExtension == "json" }
            .compactMap { try? SessionRecord.load(from: Data(contentsOf: $0)) }
            .sorted { $0.startedAt > $1.startedAt }
    }

    public func delete(id: UUID) throws {
        let file = url(for: id)
        guard FileManager.default.fileExists(atPath: file.path) else { return }
        try FileManager.default.removeItem(at: file)
    }

    /// Keeps the directory, and with it every record, out of the backups of
    /// the device, to iCloud or to a computer: a saved session leaves the
    /// device only when the researcher exports it. The mark is on the
    /// directory because a mark on a record is lost when the record is
    /// written again. Does nothing while the directory is not there. A mark
    /// that cannot be set is no error here: the session is saved all the same.
    private func keepOutOfBackups() {
        var directory = directory
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? directory.setResourceValues(values)
    }

    /// Deletes every session record in the directory, and nothing else.
    public func deleteAll() throws {
        for record in loadAll() {
            try delete(id: record.id)
        }
    }
}
