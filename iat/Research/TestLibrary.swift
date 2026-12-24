//
//  TestLibrary.swift
//  iat
//
//  The tests a researcher imported into the app, kept on this device as the
//  files they came from.
//

import Foundation
import IATCore
import Observation

@MainActor
@Observable
final class TestLibrary {
    /// By id.
    private(set) var imported: [ImportedTest] = []

    @ObservationIgnored private let store: ImportedTestStore
    @ObservationIgnored private var builtInDigests: [String: String] = [:]

    init(directory: URL = TestLibrary.directory) {
        store = ImportedTestStore(directory: directory, reservedIDs: Set(TestDefinition.bundledIDs))
        imported = store.loadAll()
    }

    static var directory: URL {
        URL.applicationSupportDirectory.appending(path: "Tests", directoryHint: .isDirectory)
    }

    var definitions: [TestDefinition] { imported.map(\.definition) }

    func isImported(_ id: String) -> Bool { imported.contains { $0.id == id } }

    /// Checks a file and adds it, replacing an earlier import with the same id.
    /// Throws `ImportError` with the reasons when the file cannot be used.
    @discardableResult
    func add(_ data: Data) throws -> ImportedTest {
        let test = try store.add(data, canShow: PictureDecoder.canShow)
        imported = store.loadAll()
        return test
    }

    /// The contents of a file the person chose in the system's file picker.
    nonisolated static func read(_ url: URL) throws -> Data {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
        guard size <= TestImport.maxFileBytes else { throw ImportError.tooLarge(bytes: size) }
        return try Data(contentsOf: url)
    }

    /// Ids a new test may not take: the tests that come with the app and the ones already here.
    var takenIDs: Set<String> { Set(TestDefinition.bundledIDs).union(imported.map(\.id)) }

    /// The stored file of a test, to share it.
    func fileURL(forTestID id: String) -> URL? { store.fileURL(id: id) }

    /// Writes a study file for a test into the temporary folder, to share it:
    /// the test together with the research settings of this device.
    nonisolated static func writeStudyFile(for definition: TestDefinition, settings: StudySettings,
                                           in folder: URL = .temporaryDirectory) throws -> URL {
        let file = folder.appending(path: "\(definition.id)-study.json", directoryHint: .notDirectory)
        try StudyFile(definition: definition, settings: settings).fileData().write(to: file, options: .atomic)
        return file
    }

    func remove(id: String) {
        try? store.delete(id: id)
        imported = store.loadAll()
    }

    /// SHA-256 of the file a test was loaded from: the imported file, or the
    /// definition file that ships with the app.
    func fileSHA256(forTestID id: String) -> String? {
        if let test = imported.first(where: { $0.id == id }) { return test.sha256 }
        if let known = builtInDigests[id] { return known }
        guard let data = try? TestDefinition.bundledData(id) else { return nil }
        let digest = TestImport.sha256(data)
        builtInDigests[id] = digest
        return digest
    }
}
