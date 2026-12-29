import CryptoKit
import Foundation

public enum Side: String, Codable, Sendable { case left, right }

/// Which target and which attribute start on the left in a session.
public struct SideAssignment: Codable, Sendable, Equatable {
    /// The id that stands for the empty target slot of a single-target test.
    public static let emptySlot = ""

    /// Category ids for the slots T1 and T2. In a single-target test one of
    /// them is `emptySlot`.
    public var targets: [String]
    /// Category ids for the slots A1 and A2.
    public var attributes: [String]

    public init(targets: [String], attributes: [String]) {
        self.targets = targets
        self.attributes = attributes
    }

    public func categoryID(for slot: TestDefinition.Slot) -> String {
        switch slot {
        case .T1: targets[0]
        case .T2: targets[1]
        case .A1: attributes[0]
        case .A2: attributes[1]
        }
    }
}

/// Which pairing the first combined blocks show. The order of the two
/// pairings shifts the D-score a little, so studies usually balance it
/// across participants instead of leaving it to chance.
public enum PairingOrder: String, Codable, Sendable, CaseIterable {
    /// As the definition's `counterbalancing` decides.
    case random
    /// The first combined blocks pair the reference target with the reference attribute.
    case referenceFirst
    /// The first combined blocks pair the reference target with the other attribute.
    case referenceLast
    /// Worked out from the participant code, so that a participant has the
    /// same order in every session and a sample is balanced without a list
    /// to keep. See `referenceFirst(forParticipant:)`.
    case byParticipant

    /// Whether a participant code puts the reference pairing first, for
    /// `byParticipant`. Nil for an empty code, where there is nothing to go
    /// by and the order is drawn.
    ///
    /// The code is taken as it is saved, without spaces around it, in
    /// Unicode's normalization form C. A code whose last character is one of
    /// the digits 0 to 9 has the reference pairing first when that digit is
    /// odd, so codes numbered one after the other take turns. Any other code
    /// is decided by the SHA-256 of its UTF-8 bytes: first, when the first
    /// byte of the hash is even. The shared cases
    /// (`iat/cases/pairing-order-cases.json`) hold every app to this.
    public static func referenceFirst(forParticipant participant: String) -> Bool? {
        let code = participant.trimmingCharacters(in: .whitespacesAndNewlines).precomposedStringWithCanonicalMapping
        // The last code point, not the last character as a reader sees it: a
        // digit with a combining accent after it does not end the code.
        guard let last = code.unicodeScalars.last else { return nil }
        if ("0"..."9").contains(last) { return (last.value - 48) % 2 == 1 }
        return Array(SHA256.hash(data: Data(code.utf8)))[0] % 2 == 0
    }

    /// The order a session of this participant has: `byParticipant` as the
    /// code decides, and `random` for an empty code; any other order as it is.
    public func resolved(forParticipant participant: String) -> PairingOrder {
        guard self == .byParticipant else { return self }
        switch Self.referenceFirst(forParticipant: participant) {
        case true?: return .referenceFirst
        case false?: return .referenceLast
        case nil: return .random
        }
    }
}

/// Everything a session will show, decided up front: the side assignment,
/// and for every block its labels and its shuffled trials.
public struct SessionPlan: Codable, Sendable, Equatable {
    public var definitionID: String
    public var definitionVersion: String
    public var language: String
    public var sides: SideAssignment
    public var blocks: [Block]

    public struct Block: Codable, Sendable, Equatable {
        /// 1-based, as in the scoring rules.
        public var number: Int
        public var instructions: String
        public var left: [Label]
        public var right: [Label]
        public var trials: [Trial]
        public var isScored: Bool

        /// Whether the block shows targets and attributes together. In such
        /// blocks the two kinds are told apart by colour.
        public var combinesRoles: Bool { Set((left + right).map(\.role)).count > 1 }
    }

    public struct Label: Codable, Sendable, Equatable {
        public var categoryID: String
        public var text: String
        public var role: TestDefinition.Category.Role
    }

    public struct Trial: Codable, Sendable, Equatable {
        public var stimulus: String
        public var categoryID: String
        public var role: TestDefinition.Category.Role
        public var correctSide: Side
    }

    public var trialCount: Int { blocks.reduce(0) { $0 + $1.trials.count } }
}

extension SessionPlan {
    /// Builds the plan for one session.
    ///
    /// Every category in a block gets the same share of its trials. Each
    /// category's stimuli are shuffled and, when the share is larger than the
    /// list, repeated from the start of that same shuffled list; the block is
    /// then shuffled as a whole. This reproduces the stimulus selection of the
    /// original IAT app (1.x). A single-target block with `proportions` is
    /// built from mini-blocks instead, each shuffled on its own.
    ///
    /// `pairingOrder` fixes which pairing comes first; `byParticipant` takes
    /// it from `participant`, the code as it will be saved. It is ignored when
    /// `sides` are given. Left and right stay random where the definition
    /// allows it: the order is met by swapping the two attributes if needed.
    public init<R: RandomNumberGenerator>(
        definition: TestDefinition,
        language requested: String? = nil,
        sides fixedSides: SideAssignment? = nil,
        pairingOrder requestedOrder: PairingOrder = .random,
        participant: String = "",
        using rng: inout R
    ) {
        let pairingOrder = requestedOrder.resolved(forParticipant: participant)
        let language = requested.flatMap { definition.texts[$0] != nil ? $0 : nil } ?? definition.defaultLanguage
        let texts = definition.texts[language]!

        var targets = definition.targets.map(\.id)
        if targets.count == 1 { targets.append(SideAssignment.emptySlot) }
        var attributes = definition.attributes.map(\.id)
        switch definition.counterbalancing {
        case .randomSides:
            targets.shuffle(using: &rng)
            attributes.shuffle(using: &rng)
        case .randomPairingOrder:
            targets.shuffle(using: &rng)
        case .fixed:
            break
        }
        var sides = fixedSides ?? SideAssignment(targets: targets, attributes: attributes)
        if fixedSides == nil, pairingOrder != .random,
           Self.pairsReferenceFirst(definition: definition, sides: sides) != (pairingOrder == .referenceFirst) {
            // Either swap reverses the pairing; this one keeps what the definition holds still.
            if definition.counterbalancing == .randomPairingOrder {
                sides.targets.reverse()
            } else {
                sides.attributes.reverse()
            }
        }
        let scoredBlocks = Set(definition.scoring.pairs.flatMap { $0 })

        func label(_ slot: TestDefinition.Slot) -> Label? {
            guard let category = definition.category(sides.categoryID(for: slot)) else { return nil }   // the empty slot
            return Label(categoryID: category.id, text: category.label[language]!, role: category.role)
        }

        var blocks: [Block] = []
        for (index, block) in definition.blocks.enumerated() {
            let slots = (block.left.map { ($0, Side.left) } + block.right.map { ($0, Side.right) })
                .compactMap { slot, side in definition.category(sides.categoryID(for: slot)).map { ($0, side) } }
            var trials: [Trial] = []
            if let proportions = block.proportions, let targetSide = slots.first(where: { $0.0.role == .target })?.1 {
                // Mini-blocks with fixed numbers of each kind, each shuffled on its own.
                // A category's shuffled stimuli run on from one mini-block to the next.
                let words = slots.map { definition.stimuli(of: $0.0, in: language).shuffled(using: &rng) }
                var used = Array(repeating: 0, count: slots.count)
                for _ in 0..<(block.trials / proportions.total) {
                    var mini: [Trial] = []
                    for (position, (category, side)) in slots.enumerated() {
                        let count = category.role == .target ? proportions.target
                            : side == targetSide ? proportions.pairedAttribute : proportions.otherAttribute
                        for _ in 0..<count {
                            mini.append(Trial(stimulus: words[position][used[position] % words[position].count],
                                              categoryID: category.id, role: category.role, correctSide: side))
                            used[position] += 1
                        }
                    }
                    mini.shuffle(using: &rng)
                    trials += mini
                }
            } else {
                let share = block.trials / slots.count
                for (category, side) in slots {
                    let words = definition.stimuli(of: category, in: language).shuffled(using: &rng)
                    for i in 0..<share {
                        trials.append(Trial(stimulus: words[i % words.count], categoryID: category.id,
                                            role: category.role, correctSide: side))
                    }
                }
                trials.shuffle(using: &rng)
            }
            blocks.append(Block(number: index + 1,
                                instructions: texts.instructions[index],
                                left: block.left.compactMap(label),
                                right: block.right.compactMap(label),
                                trials: trials,
                                isScored: scoredBlocks.contains(index + 1)))
        }

        self.init(definitionID: definition.id, definitionVersion: definition.version,
                  language: language, sides: sides, blocks: blocks)
    }

    public init(definition: TestDefinition, language: String? = nil, pairingOrder: PairingOrder = .random,
                participant: String = "") {
        var rng = SystemRandomNumberGenerator()
        self.init(definition: definition, language: language, pairingOrder: pairingOrder, participant: participant,
                  using: &rng)
    }

    /// Whether, with these sides, the first scored block puts the reference
    /// target on the same side as the reference attribute.
    static func pairsReferenceFirst(definition: TestDefinition, sides: SideAssignment) -> Bool {
        let number = definition.scoring.pairs.first?.first ?? 1
        let left = definition.blocks[number - 1].left.map(sides.categoryID(for:))
        return left.contains(definition.reference.target) == left.contains(definition.reference.attribute)
    }

    /// Whether this session's first scored block pairs the reference target
    /// with the reference attribute.
    public func pairsReferenceFirst(in definition: TestDefinition) -> Bool {
        let first = definition.scoring.pairs.first?.first ?? 1
        return orientation(firstBlock: first, reference: definition.reference) > 0
    }

    /// +1 when the first block of a scoring pair puts the reference target on
    /// the same side as the reference attribute, -1 otherwise. Multiplying the
    /// raw D by this sign makes a positive D always mean the reference pairing
    /// (for Gender–Career: Male with Career) was the easier one.
    public func orientation(firstBlock number: Int, reference: TestDefinition.Reference) -> Double {
        let block = blocks[number - 1]
        let referenceTargetOnLeft = block.left.contains { $0.categoryID == reference.target }
        let referenceAttributeOnLeft = block.left.contains { $0.categoryID == reference.attribute }
        return referenceTargetOnLeft == referenceAttributeOnLeft ? 1 : -1
    }
}

/// A small, fast, seedable generator (SplitMix64) so that tests and research
/// replications can rebuild exactly the same session.
public struct SeededGenerator: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) { state = seed }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
