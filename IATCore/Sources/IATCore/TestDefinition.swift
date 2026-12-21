import Foundation

/// A complete Implicit Association Test, as described by an
/// `open-tests/iat-definition` JSON file: categories and their stimuli, the
/// block structure, the scoring rules and every text the participant sees.
public struct TestDefinition: Codable, Sendable, Equatable {
    public static let format = "open-tests/iat-definition"
    public static let supportedFormatVersion = 1

    public var format: String
    public var formatVersion: Int
    public var id: String
    public var version: String
    public var name: [String: String]
    public var license: String
    public var sources: [String]
    public var defaultLanguage: String
    public var categories: [Category]
    public var reference: Reference
    public var counterbalancing: Counterbalancing
    public var interTrialIntervalMs: Int
    public var blocks: [BlockDefinition]
    public var scoring: ScoringRules
    public var texts: [String: Texts]

    public struct Category: Codable, Sendable, Equatable {
        public enum Role: String, Codable, Sendable { case target, attribute }
        public var id: String
        public var role: Role
        public var label: [String: String]
        public var stimuli: [String: [String]]
    }

    /// The pairing a positive D refers to: the reference target sharing a side
    /// with the reference attribute (and the other target with the other attribute).
    public struct Reference: Codable, Sendable, Equatable {
        public var target: String
        public var attribute: String
        public var note: String?
    }

    public enum Counterbalancing: String, Codable, Sendable {
        /// Each session shuffles, independently, which target and which
        /// attribute start on the left.
        case randomSides
        /// Always the order of the definition: first target and first attribute on the left.
        case fixed
    }

    /// A block lists the slots shown on each side. Slots are `T1`/`T2` (the two
    /// targets) and `A1`/`A2` (the two attributes), in the order chosen for the session.
    public struct BlockDefinition: Codable, Sendable, Equatable {
        public var left: [Slot]
        public var right: [Slot]
        public var trials: Int
    }

    public enum Slot: String, Codable, Sendable, CaseIterable {
        case T1, T2, A1, A2
    }

    public struct ScoringRules: Codable, Sendable, Equatable {
        public enum StandardDeviation: String, Codable, Sendable { case population, sample }
        public var method: String
        /// 1-based block numbers: each pair is (first pairing, reversed pairing).
        public var pairs: [[Int]]
        public var dropAboveMs: Double
        public var fastBelowMs: Double
        public var maxFastProportion: Double
        public var standardDeviation: StandardDeviation
        /// Band limits for |D|, ascending: little-or-none / slight / moderate / strong.
        public var thresholds: [Double]
    }

    public struct Texts: Codable, Sendable, Equatable {
        public var title: String
        /// One or two sentences saying what the test measures, for a list of tests. Optional.
        public var about: String?
        public var testType: String
        public var enterParticipantName: String
        public var participantName: String
        public var unknownParticipant: String
        public var start: String
        public var `continue`: String
        public var left: String
        public var right: String
        public var or: String
        public var yourScore: String
        public var whichSuggests: String
        public var notValid: String
        public var moreInfo: String
        /// One text per block, shown before it.
        public var instructions: [String]
        /// Seven texts, from a strong association in the reference direction
        /// to a strong association in the opposite direction.
        public var interpretation: [String]
    }

    public var languages: [String] { texts.keys.sorted() }

    public var targets: [Category] { categories.filter { $0.role == .target } }
    public var attributes: [Category] { categories.filter { $0.role == .attribute } }

    public func category(_ id: String) -> Category? { categories.first { $0.id == id } }

    /// The best language for a list of preferred languages such as
    /// `Locale.preferredLanguages` (`"it-IT"` matches `"it"`).
    public func language(for preferred: [String]) -> String {
        for tag in preferred {
            let code = tag.lowercased().split(whereSeparator: { $0 == "-" || $0 == "_" }).first.map(String.init) ?? ""
            if texts[code] != nil { return code }
        }
        return defaultLanguage
    }
}

// MARK: - Loading and validation

public enum DefinitionError: Error, Equatable, CustomStringConvertible {
    case unsupportedFormat(String, Int)
    case invalid(String)

    public var description: String {
        switch self {
        case let .unsupportedFormat(format, version):
            "unsupported definition format \(format) version \(version)"
        case let .invalid(reason):
            "invalid test definition: \(reason)"
        }
    }
}

extension TestDefinition {
    public static func load(from data: Data) throws -> TestDefinition {
        let definition = try JSONDecoder().decode(TestDefinition.self, from: data)
        try definition.validate()
        return definition
    }

    public static func load(contentsOf url: URL) throws -> TestDefinition {
        try load(from: Data(contentsOf: url))
    }

    /// The definitions bundled with IATCore, by id (for example `"gender-career"`).
    public static func bundled(_ id: String) throws -> TestDefinition {
        guard let url = Bundle.module.url(forResource: id, withExtension: "json") else {
            throw DefinitionError.invalid("no bundled definition named \(id)")
        }
        return try load(contentsOf: url)
    }

    /// The ids of the definitions bundled with IATCore, in alphabetical order.
    public static var bundledIDs: [String] {
        (Bundle.module.urls(forResourcesWithExtension: "json", subdirectory: nil) ?? [])
            .map { $0.deletingPathExtension().lastPathComponent }
            .sorted()
    }

    /// Every definition bundled with IATCore, in the order of `bundledIDs`.
    public static func allBundled() throws -> [TestDefinition] {
        try bundledIDs.map(bundled)
    }

    public func validate() throws {
        func fail(_ reason: String) -> DefinitionError { .invalid(reason) }

        guard format == Self.format, formatVersion == Self.supportedFormatVersion else {
            throw DefinitionError.unsupportedFormat(format, formatVersion)
        }
        guard targets.count == 2, attributes.count == 2 else {
            throw fail("an IAT needs exactly two target and two attribute categories")
        }
        guard Set(categories.map(\.id)).count == categories.count else {
            throw fail("category ids must be unique")
        }
        guard texts[defaultLanguage] != nil else {
            throw fail("no texts for the default language \(defaultLanguage)")
        }
        for (language, text) in texts {
            for category in categories {
                guard category.label[language] != nil else {
                    throw fail("category \(category.id) has no label in \(language)")
                }
                guard let words = category.stimuli[language], !words.isEmpty else {
                    throw fail("category \(category.id) has no stimuli in \(language)")
                }
            }
            let allWords = categories.flatMap { $0.stimuli[language] ?? [] }
            guard Set(allWords).count == allWords.count else {
                throw fail("a stimulus appears in more than one category in \(language)")
            }
            guard text.instructions.count == blocks.count else {
                throw fail("\(language) needs one instruction text per block (\(blocks.count))")
            }
            guard text.interpretation.count == 2 * scoring.thresholds.count + 1 else {
                throw fail("\(language) needs \(2 * scoring.thresholds.count + 1) interpretation texts")
            }
        }
        guard category(reference.target)?.role == .target,
              category(reference.attribute)?.role == .attribute else {
            throw fail("the reference must name a target and an attribute")
        }
        for (number, block) in blocks.enumerated().map({ ($0.offset + 1, $0.element) }) {
            let slots = block.left + block.right
            guard !block.left.isEmpty, !block.right.isEmpty, Set(slots).count == slots.count else {
                throw fail("block \(number) must show different slots on both sides")
            }
            guard block.trials > 0, block.trials % slots.count == 0 else {
                throw fail("block \(number): \(block.trials) trials can't be split evenly over \(slots.count) categories")
            }
        }
        guard scoring.method == "greenwald2003" else {
            throw fail("unknown scoring method \(scoring.method)")
        }
        guard scoring.thresholds == scoring.thresholds.sorted(), scoring.thresholds.allSatisfy({ $0 > 0 }) else {
            throw fail("scoring thresholds must be positive and ascending")
        }
        for pair in scoring.pairs {
            guard pair.count == 2, pair.allSatisfy({ (1...blocks.count).contains($0) }) else {
                throw fail("each scoring pair must name two existing blocks")
            }
            for block in [blocks[pair[0] - 1], blocks[pair[1] - 1]] {
                let sides = [block.left, block.right]
                guard sides.allSatisfy({ side in
                    side.count == 2 && side.contains(where: { $0 == .T1 || $0 == .T2 })
                        && side.contains(where: { $0 == .A1 || $0 == .A2 })
                }) else {
                    throw fail("scored blocks must combine a target and an attribute on each side")
                }
            }
        }
    }
}
