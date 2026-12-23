import Foundation

/// A complete Implicit Association Test, as described by an
/// `open-tests/iat-definition` JSON file: categories and their stimuli, the
/// block structure, the scoring rules and every text the participant sees.
///
/// A definition with two targets is a standard IAT. One with a single target
/// is a Single-Target (Single-Category) IAT: its second target slot is empty,
/// so in a combined block one side shows the target with an attribute and the
/// other side shows the other attribute alone.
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
        /// The attributes keep the sides of the definition (first on the left);
        /// each session draws at random which target starts on the left, and
        /// with it which pairing comes first.
        case randomPairingOrder
        /// Always the order of the definition: first target and first attribute on the left.
        case fixed
    }

    /// A block lists the slots shown on each side. Slots are `T1`/`T2` (the two
    /// targets) and `A1`/`A2` (the two attributes), in the order chosen for the
    /// session. In a single-target test one of `T1`/`T2` is empty.
    public struct BlockDefinition: Codable, Sendable, Equatable {
        public var left: [Slot]
        public var right: [Slot]
        public var trials: Int
        /// Single-target tests only: how many trials of each kind a mini-block
        /// has. Without it every category gets the same share of the block.
        public var proportions: Proportions?
    }

    /// The make-up of one mini-block of a combined single-target block. The
    /// block is built from mini-blocks of this size, each shuffled on its own,
    /// so the proportions hold throughout the block. Giving more trials to the
    /// attribute that is alone on its side keeps the two responses from being
    /// too unbalanced (7 : 7 : 10 gives 58% and 42%).
    public struct Proportions: Codable, Sendable, Equatable {
        /// Trials of the target.
        public var target: Int
        /// Trials of the attribute on the target's side.
        public var pairedAttribute: Int
        /// Trials of the attribute alone on the other side.
        public var otherAttribute: Int

        public var total: Int { target + pairedAttribute + otherAttribute }
    }

    public enum Slot: String, Codable, Sendable, CaseIterable {
        case T1, T2, A1, A2
    }

    public struct ScoringRules: Codable, Sendable, Equatable {
        public enum StandardDeviation: String, Codable, Sendable { case population, sample }
        public enum Pooling: String, Codable, Sendable {
            /// One ratio per pair of blocks; D is their mean. The default.
            case perPair
            /// One ratio over all the first blocks together and all the second blocks together.
            case pooled
        }
        public var method: String
        /// 1-based block numbers: each pair is (first pairing, reversed pairing).
        public var pairs: [[Int]]
        public var dropAboveMs: Double
        /// Trials faster than this are left out of the score. Optional: none are, without it.
        public var dropBelowMs: Double?
        /// How the pairs are combined. Optional: `perPair` without it.
        public var pooling: Pooling?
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
    /// A Single-Target IAT: one target, sorted with two attributes.
    public var isSingleTarget: Bool { targets.count == 1 }

    /// How many categories a block shows. In a single-target test the empty
    /// target slot does not count.
    public func categoriesShown(in block: BlockDefinition) -> Int {
        let slots = block.left + block.right
        let showsTarget = slots.contains(.T1) || slots.contains(.T2)
        return slots.count - (isSingleTarget && showsTarget && slots.contains(.T1) && slots.contains(.T2) ? 1 : 0)
    }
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

    /// Throws the first of `problems()`, or `unsupportedFormat` for a file of
    /// another format or version.
    public func validate() throws {
        guard format == Self.format, formatVersion == Self.supportedFormatVersion else {
            throw DefinitionError.unsupportedFormat(format, formatVersion)
        }
        if let first = problems().first {
            throw DefinitionError.invalid(first.message)
        }
    }

    /// Everything that keeps the definition from being used, each with its
    /// code, its place and a sentence in plain words. Empty when the
    /// definition is valid. The format and its version are
    /// checked by `validate()`.
    public func problems() -> [DefinitionProblem] {
        var problems: [DefinitionProblem] = []
        func add(_ code: DefinitionProblem.Code, block: Int? = nil, category: String? = nil,
                 categories: [String]? = nil, language: String? = nil, stimulus: String? = nil,
                 pair: [Int]? = nil, _ message: String) {
            problems.append(DefinitionProblem(code, block: block, category: category, categories: categories,
                                              language: language, stimulus: stimulus, pair: pair, message: message))
        }
        func blank(_ text: String) -> Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

        if id.wholeMatch(of: /[a-z0-9][a-z0-9-]{0,63}/) == nil {
            add(.invalidID, "the id “\(id)” must be 1 to 64 lowercase letters, digits or hyphens, starting with a letter or digit")
        }
        if blank(version) { add(.missingVersion, "the version is empty") }

        if !(1...2).contains(targets.count) || attributes.count != 2 {
            add(.wrongCategories, "a test needs one or two target categories and exactly two attribute categories")
        }
        if Set(categories.map(\.id)).count != categories.count {
            add(.repeatedCategory, "category ids must be unique")
        }
        for category in categories where category.id.wholeMatch(of: /[a-z0-9][a-z0-9-]{0,63}/) == nil {
            add(.invalidCategoryID, category: category.id, "the category id “\(category.id)” must be 1 to 64 lowercase letters, digits or hyphens")
        }

        if texts.isEmpty { add(.noTexts, "there are no texts in any language") }
        if texts[defaultLanguage] == nil {
            add(.defaultLanguageWithoutTexts, language: defaultLanguage, "no texts for the default language \(defaultLanguage)")
        }
        if blank(name[defaultLanguage] ?? "") {
            add(.missingName, language: defaultLanguage, "the test has no name in the default language \(defaultLanguage)")
        }
        for language in languages {
            guard let text = texts[language] else { continue }
            if language.wholeMatch(of: /[a-z]{2,3}/) == nil {
                add(.invalidLanguage, language: language, "the language code “\(language)” must be two or three lowercase letters, such as en or it")
            }
            for category in categories {
                if blank(category.label[language] ?? "") {
                    add(.missingLabel, category: category.id, language: language, "category \(category.id) has no label in \(language)")
                }
                let words = category.stimuli[language] ?? []
                if words.isEmpty {
                    add(.noStimuli, category: category.id, language: language, "category \(category.id) has no stimuli in \(language)")
                } else if words.contains(where: blank) {
                    add(.emptyStimulus, category: category.id, language: language, "category \(category.id) has an empty stimulus in \(language)")
                }
            }
            var seen: [String: String] = [:]
            for category in categories {
                for word in category.stimuli[language] ?? [] {
                    if let other = seen[word] {
                        if other == category.id {
                            add(.repeatedStimulus, category: category.id, language: language, stimulus: word,
                                "category \(category.id) lists “\(word)” twice in \(language)")
                        } else {
                            add(.sharedStimulus, categories: [other, category.id], language: language, stimulus: word,
                                "a stimulus appears in more than one category in \(language): “\(word)” (\(other) and \(category.id))")
                        }
                    }
                    seen[word] = category.id
                }
            }
            if text.instructions.count != blocks.count {
                add(.wrongInstructionCount, language: language, "\(language) needs one instruction text per block (\(blocks.count))")
            }
            if text.interpretation.count != 2 * scoring.thresholds.count + 1 {
                add(.wrongInterpretationCount, language: language, "\(language) needs \(2 * scoring.thresholds.count + 1) interpretation texts")
            }
            if blank(text.title) || blank(text.start) || blank(text.continue) {
                add(.missingTitleOrButtons, language: language, "\(language) needs a title and the texts of the start and continue buttons")
            }
        }

        if category(reference.target)?.role != .target || category(reference.attribute)?.role != .attribute {
            add(.invalidReference, "the reference must name a target and an attribute")
        }

        if blocks.isEmpty { add(.noBlocks, "there are no blocks") }
        for (number, block) in blocks.enumerated().map({ ($0.offset + 1, $0.element) }) {
            let slots = block.left + block.right
            guard !block.left.isEmpty, !block.right.isEmpty, Set(slots).count == slots.count else {
                add(.invalidSides, block: number, "block \(number) must show different slots on both sides")
                continue
            }
            var shown = slots.count
            if isSingleTarget {
                let leftTarget = block.left.contains(where: { $0 == .T1 || $0 == .T2 })
                let rightTarget = block.right.contains(where: { $0 == .T1 || $0 == .T2 })
                if slots.contains(.T1) != slots.contains(.T2) || (slots.contains(.T1) && leftTarget != rightTarget) {
                    // One of the two slots is empty and the session decides which,
                    // so a block that shows the target must offer both sides.
                    add(.singleTargetSlots, block: number, "block \(number): with a single target, a block that shows it needs T1 on one side and T2 on the other")
                    continue
                }
                guard block.left.contains(where: { $0 == .A1 || $0 == .A2 }),
                      block.right.contains(where: { $0 == .A1 || $0 == .A2 }) else {
                    add(.singleTargetNeedsAttributes, block: number, "block \(number): with a single target, each side needs an attribute")
                    continue
                }
                shown = categoriesShown(in: block)
            }
            if let proportions = block.proportions {
                guard isSingleTarget, shown == 3 else {
                    add(.proportionsNotAllowed, block: number, "block \(number): proportions are for blocks that show a single target with both attributes")
                    continue
                }
                if proportions.target <= 0 || proportions.pairedAttribute <= 0 || proportions.otherAttribute <= 0 {
                    add(.invalidProportions, block: number, "block \(number): the proportions must be positive whole numbers")
                } else if block.trials <= 0 || block.trials % proportions.total != 0 {
                    add(.unevenMiniBlocks, block: number, "block \(number): \(block.trials) trials can't be split into mini-blocks of \(proportions.total)")
                } else if block.trials > Self.maxTrialsPerBlock {
                    add(.tooManyTrials, block: number, "block \(number): \(block.trials) trials is more than the limit of \(Self.maxTrialsPerBlock)")
                }
            } else if block.trials <= 0 || block.trials % shown != 0 {
                add(.unevenTrials, block: number, "block \(number): \(block.trials) trials can't be split evenly over \(shown) categories")
            } else if block.trials > Self.maxTrialsPerBlock {
                add(.tooManyTrials, block: number, "block \(number): \(block.trials) trials is more than the limit of \(Self.maxTrialsPerBlock)")
            }
        }

        if scoring.method != "greenwald2003" {
            add(.unknownScoringMethod, "unknown scoring method \(scoring.method)")
        }
        let thresholds = scoring.thresholds
        if thresholds.isEmpty || thresholds.contains(where: { $0 <= 0 })
            || zip(thresholds, thresholds.dropFirst()).contains(where: { $0 >= $1 }) {
            add(.invalidThresholds, "scoring thresholds must be positive and ascending")
        }
        if !(scoring.fastBelowMs >= 0 && scoring.dropAboveMs > scoring.fastBelowMs) {
            add(.invalidLatencyLimits, "scoring: dropAboveMs must be larger than fastBelowMs, and neither may be negative")
        }
        if let low = scoring.dropBelowMs, !(low >= 0 && low < scoring.dropAboveMs) {
            add(.invalidDropBelow, "scoring: dropBelowMs must be between 0 and dropAboveMs")
        }
        if !(0...1).contains(scoring.maxFastProportion) {
            add(.invalidFastProportion, "scoring: maxFastProportion must be between 0 and 1")
        }
        if !(0...Self.maxInterTrialIntervalMs).contains(interTrialIntervalMs) {
            add(.invalidInterTrialInterval, "interTrialIntervalMs must be between 0 and \(Self.maxInterTrialIntervalMs)")
        }

        if scoring.pairs.isEmpty { add(.noScoringPairs, "scoring needs at least one pair of blocks") }
        /// Whether a combined block puts the first target on the side of the first attribute.
        func pairsFirstSlots(_ block: BlockDefinition) -> Bool? {
            let sides = [block.left, block.right]
            guard sides.allSatisfy({ side in
                side.count == 2 && side.contains(where: { $0 == .T1 || $0 == .T2 })
                    && side.contains(where: { $0 == .A1 || $0 == .A2 })
            }) else { return nil }
            return block.left.contains(.T1) == block.left.contains(.A1)
        }
        var firstPairings: [Bool] = []
        var scored: [Int] = []
        for pair in scoring.pairs {
            guard pair.count == 2, pair.allSatisfy({ $0 >= 1 && $0 <= blocks.count }) else {
                add(.invalidScoringPair, "each scoring pair must name two existing blocks")
                continue
            }
            scored += pair
            guard let first = pairsFirstSlots(blocks[pair[0] - 1]), let second = pairsFirstSlots(blocks[pair[1] - 1]) else {
                add(.scoredBlockNotCombined, "scored blocks must combine a target and an attribute on each side")
                continue
            }
            if first == second {
                add(.pairingNotReversed, pair: pair, "scoring pair \(pair[0]) and \(pair[1]): the second block must reverse the pairing of the first")
            }
            firstPairings.append(first)
        }
        if Set(firstPairings).count > 1 {
            add(.mixedFirstPairings, "the first blocks of all scoring pairs must show the same pairing")
        }
        if Set(scored).count != scored.count {
            add(.blockScoredTwice, "a block can be in one scoring pair only")
        }
        return problems
    }

    /// Limits that keep a mistyped file from producing an unusable session.
    public static let maxTrialsPerBlock = 400
    public static let maxInterTrialIntervalMs = 5000

    /// The test's name in a language, falling back to the default language and then the id.
    public func displayName(in language: String) -> String {
        name[language] ?? name[defaultLanguage] ?? id
    }

    /// The same test with every block cut down to one trial per category:
    /// a quick run to look at a test, not one to score.
    public func shortened() -> TestDefinition {
        var short = self
        for index in short.blocks.indices {
            short.blocks[index].trials = categoriesShown(in: short.blocks[index])
            short.blocks[index].proportions = nil
        }
        return short
    }

    /// The file for this definition: JSON with sorted keys, so that the same
    /// definition always gives the same bytes and the same fingerprint.
    public func fileData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(self) + Data("\n".utf8)
    }

    /// The contents of a bundled definition file, as shipped.
    public static func bundledData(_ id: String) throws -> Data {
        guard let url = Bundle.module.url(forResource: id, withExtension: "json") else {
            throw DefinitionError.invalid("no bundled definition named \(id)")
        }
        return try Data(contentsOf: url)
    }
}
