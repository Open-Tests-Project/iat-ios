import Foundation

/// Session records kept as files in one directory: one `<id>.json` per session.
///
/// Nothing leaves the device through the archive. Exporting is the app's job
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

    /// Deletes every session record in the directory, and nothing else.
    public func deleteAll() throws {
        for record in loadAll() {
            try delete(id: record.id)
        }
    }
}
