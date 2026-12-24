import CryptoKit
import Foundation

/// A study file (`open-tests/iat-study`, version 1): a test definition
/// together with the research settings a study uses, so that every device of
/// a lab can be set up the same way from one file.
public struct StudyFile: Codable, Sendable, Equatable {
    public static let format = "open-tests/iat-study"
    public static let supportedFormatVersion = 1

    public var format: String
    public var formatVersion: Int
    /// The study's name, for the researcher. Optional.
    public var name: String?
    /// Whether the participant sees the score at the end. Optional.
    public var showScoreToParticipant: Bool?
    /// Which pairing the first combined blocks show. Optional.
    public var pairingOrder: PairingOrder?
    public var definition: TestDefinition

    public var settings: StudySettings {
        StudySettings(name: name, showScoreToParticipant: showScoreToParticipant, pairingOrder: pairingOrder)
    }

    public init(definition: TestDefinition, settings: StudySettings) {
        format = Self.format
        formatVersion = Self.supportedFormatVersion
        name = settings.name
        showScoreToParticipant = settings.showScoreToParticipant
        pairingOrder = settings.pairingOrder
        self.definition = definition
    }

    /// The study file: JSON with sorted keys, as `TestDefinition.fileData()`.
    public func fileData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(self) + Data("\n".utf8)
    }
}

/// The research settings a study file asks for. A missing value leaves the
/// device's own setting as it is.
public struct StudySettings: Sendable, Equatable {
    public var name: String?
    public var showScoreToParticipant: Bool?
    public var pairingOrder: PairingOrder?

    public init(name: String? = nil, showScoreToParticipant: Bool? = nil, pairingOrder: PairingOrder? = nil) {
        self.name = name
        self.showScoreToParticipant = showScoreToParticipant
        self.pairingOrder = pairingOrder
    }
}

/// A test read from a file a researcher supplied.
public struct ImportedTest: Sendable, Equatable, Identifiable {
    public var definition: TestDefinition
    /// Present when the file was a study file.
    public var study: StudySettings?
    /// SHA-256 of the file, in lowercase hexadecimal: what `shasum -a 256` prints.
    public var sha256: String

    public var id: String { definition.id }
}

/// Why a file cannot be used as a test. `messages` are meant to be shown to
/// the researcher who wrote the file.
public enum ImportError: Error, Equatable {
    case tooLarge(bytes: Int)
    case notJSON(String)
    /// Valid JSON, but not a test definition or a study file.
    case notATest(format: String?)
    case unsupportedVersion(format: String, version: Int)
    /// A value is missing or of the wrong kind.
    case malformed(String)
    /// Read, but not a test that can be used: everything wrong with it.
    case invalid([DefinitionProblem])

    public var messages: [String] {
        switch self {
        case let .tooLarge(bytes):
            ["The file is too large (\(bytes / 1024) KB). A test file may be up to \(TestImport.maxFileBytes / 1_048_576) MB."]
        case let .notJSON(detail):
            ["The file is not valid JSON: \(detail)"]
        case let .notATest(format):
            [format.map { "The file's format is “\($0)”." } ?? "The file has no “format” value.",
             "Expected “\(TestDefinition.format)” or “\(StudyFile.format)”."]
        case let .unsupportedVersion(format, version):
            [format == TestDefinition.format
                ? "This app reads versions \(TestDefinition.formatVersions.lowerBound) and \(TestDefinition.formatVersions.upperBound) of “\(format)”; the file is version \(version)."
                : "This app reads version \(StudyFile.supportedFormatVersion) of “\(format)”; the file is version \(version)."]
        case let .malformed(detail):
            [detail]
        case let .invalid(problems):
            problems.map(\.message)
        }
    }
}

public enum TestImport {
    /// 10 MB: room for a test with pictures.
    public static let maxFileBytes = 10_485_760

    /// Reads a test definition or a study file and checks it completely.
    /// - Parameters:
    ///   - reservedIDs: ids the file may not use, such as those of the bundled tests.
    ///   - canShow: whether the device can draw a picture, given its file; see `TestDefinition.problems(canShow:)`.
    public static func read(_ data: Data, reservedIDs: Set<String> = [],
                            canShow: ((Data) -> Bool)? = nil) throws -> ImportedTest {
        guard data.count <= maxFileBytes else { throw ImportError.tooLarge(bytes: data.count) }

        let object: Any
        do {
            object = try JSONSerialization.jsonObject(with: data)
        } catch {
            let detail = (error as NSError).userInfo[NSDebugDescriptionErrorKey] as? String
            throw ImportError.notJSON(detail ?? error.localizedDescription)
        }
        guard let top = object as? [String: Any] else {
            throw ImportError.notJSON("the file must contain one JSON object")
        }
        let format = top["format"] as? String
        let version = (top["formatVersion"] as? NSNumber)?.intValue

        let definition: TestDefinition
        var study: StudySettings?
        switch format {
        case TestDefinition.format:
            guard let version, TestDefinition.formatVersions.contains(version) else {
                throw ImportError.unsupportedVersion(format: TestDefinition.format, version: version ?? 0)
            }
            definition = try decode(TestDefinition.self, from: data)
        case StudyFile.format:
            guard version == StudyFile.supportedFormatVersion else {
                throw ImportError.unsupportedVersion(format: StudyFile.format, version: version ?? 0)
            }
            let file = try decode(StudyFile.self, from: data)
            definition = file.definition
            study = file.settings
        default:
            throw ImportError.notATest(format: format)
        }

        var problems: [DefinitionProblem] = []
        if definition.format != TestDefinition.format || !TestDefinition.formatVersions.contains(definition.formatVersion) {
            problems.append(DefinitionProblem(.studyDefinitionFormat, message: "the definition inside the study must be “\(TestDefinition.format)” version \(TestDefinition.formatVersions.lowerBound) or \(TestDefinition.formatVersions.upperBound)"))
        }
        problems += definition.problems(canShow: canShow)
        if reservedIDs.contains(definition.id) {
            problems.append(DefinitionProblem(.reservedID, id: definition.id, message: "the id “\(definition.id)” belongs to a test that comes with the app; choose another id"))
        }
        guard problems.isEmpty else { throw ImportError.invalid(problems) }
        return ImportedTest(definition: definition, study: study, sha256: sha256(data))
    }

    /// SHA-256 in lowercase hexadecimal.
    public static func sha256(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    private static func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch let error as DecodingError {
            throw ImportError.malformed(describe(error))
        }
    }

    /// A decoding error in words a person writing the file can act on.
    static func describe(_ error: DecodingError) -> String {
        func place(_ path: [any CodingKey]) -> String {
            let parts = path.map { key in key.intValue.map { "item \($0 + 1)" } ?? "“\(key.stringValue)”" }
            return parts.isEmpty ? "" : "In \(parts.joined(separator: ", ")): "
        }
        switch error {
        case let .keyNotFound(key, context):
            return "\(place(context.codingPath))“\(key.stringValue)” is missing."
        case let .valueNotFound(_, context):
            return "\(place(context.codingPath))a value is missing (null)."
        case let .typeMismatch(type, context):
            return "\(place(context.codingPath))the value should be \(kind(type))."
        case let .dataCorrupted(context):
            return "\(place(context.codingPath))the value is not one of the allowed ones."
        @unknown default:
            return "The file could not be read."
        }
    }

    private static func kind(_ type: Any.Type) -> String {
        switch type {
        case is String.Type: "text"
        case is Int.Type: "a whole number"
        case is Double.Type: "a number"
        case is Bool.Type: "true or false"
        case is [Any].Type: "a list"
        default: String(describing: type).hasPrefix("Array") ? "a list"
            : String(describing: type).hasPrefix("Dictionary") ? "an object" : "of another kind"
        }
    }
}

/// The tests a researcher imported, kept as the files they came from: one
/// `<id>.json` per test in a directory the app owns.
public struct ImportedTestStore: Sendable {
    public let directory: URL
    public var reservedIDs: Set<String>

    public init(directory: URL, reservedIDs: Set<String> = []) {
        self.directory = directory
        self.reservedIDs = reservedIDs
    }

    private func url(for id: String) -> URL {
        directory.appending(path: "\(id).json", directoryHint: .notDirectory)
    }

    /// Checks the file and keeps it, replacing an earlier import with the same id.
    @discardableResult
    public func add(_ data: Data, canShow: ((Data) -> Bool)? = nil) throws -> ImportedTest {
        let test = try TestImport.read(data, reservedIDs: reservedIDs, canShow: canShow)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try data.write(to: url(for: test.id), options: .atomic)
        return test
    }

    /// Every stored test that can still be read, by name. A file that no
    /// longer passes the checks is left on disk and skipped.
    public func loadAll() -> [ImportedTest] {
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        return files
            .filter { $0.pathExtension == "json" }
            .compactMap { file -> ImportedTest? in
                guard let data = try? Data(contentsOf: file),
                      let test = try? TestImport.read(data, reservedIDs: reservedIDs),
                      test.id == file.deletingPathExtension().lastPathComponent else { return nil }
                return test
            }
            .sorted { $0.id < $1.id }
    }

    /// Where the file of a stored test is, to share it.
    public func fileURL(id: String) -> URL? {
        guard id.wholeMatch(of: /[a-z0-9][a-z0-9-]{0,63}/) != nil else { return nil }
        let file = url(for: id)
        return FileManager.default.fileExists(atPath: file.path) ? file : nil
    }

    public func delete(id: String) throws {
        guard id.wholeMatch(of: /[a-z0-9][a-z0-9-]{0,63}/) != nil else { return }
        let file = url(for: id)
        guard FileManager.default.fileExists(atPath: file.path) else { return }
        try FileManager.default.removeItem(at: file)
    }
}
