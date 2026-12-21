import Foundation

/// One run of a test, from the first instructions to the score.
///
/// The session never reads a clock. The UI reports when each stimulus
/// actually appeared on screen and when each response happened, as
/// timestamps on one monotonic clock in seconds (for example
/// `CACurrentMediaTime()` for the frame and `UITouch.timestamp` for the touch).
/// That keeps the timing testable and lets the UI use the most precise source
/// it has.
public struct Session: Sendable {
    public let definition: TestDefinition
    public let plan: SessionPlan
    public private(set) var phase: Phase
    public private(set) var records: [TrialRecord] = []

    private var onset: TimeInterval?
    private var firstOnset: TimeInterval?
    private var firstResponse: TimeInterval?
    private var errorsInTrial = 0

    public enum Phase: Equatable, Sendable {
        /// Showing the instructions before a block (index into `plan.blocks`).
        case instructions(block: Int)
        /// Waiting for the response to a trial.
        case trial(block: Int, trial: Int)
        case finished
    }

    public enum ResponseOutcome: Equatable, Sendable {
        /// Right side. The trial is over; `latencyMs` runs from stimulus onset to this response.
        case correct(latencyMs: Double)
        /// Wrong side: show the error mark and wait for the other side.
        case incorrect
        /// No trial is waiting for a response, or the stimulus isn't on screen yet.
        case ignored
    }

    public struct TrialRecord: Codable, Sendable, Equatable {
        public var block: Int
        public var trial: Int
        public var stimulus: String
        public var categoryID: String
        public var role: TestDefinition.Category.Role
        public var correctSide: Side
        /// When the stimulus appeared, in milliseconds since the session's first stimulus.
        public var onsetMs: Double
        /// From stimulus onset to the first response, right or wrong.
        public var firstLatencyMs: Double
        /// From stimulus onset to the correct response. This is the latency the
        /// D-score uses: it includes the time spent correcting an error.
        public var latencyMs: Double
        /// Wrong responses before the correct one.
        public var errors: Int
    }

    public init(definition: TestDefinition, plan: SessionPlan) {
        self.definition = definition
        self.plan = plan
        self.phase = plan.blocks.isEmpty ? .finished : .instructions(block: 0)
    }

    public var currentBlock: SessionPlan.Block? {
        switch phase {
        case let .instructions(block), let .trial(block, _): plan.blocks[block]
        case .finished: nil
        }
    }

    public var currentTrial: SessionPlan.Trial? {
        guard case let .trial(block, trial) = phase else { return nil }
        return plan.blocks[block].trials[trial]
    }

    /// Whether the current trial's stimulus has been reported on screen.
    public var isStimulusShown: Bool { onset != nil }

    public var isFinished: Bool { phase == .finished }

    /// Leaves the instructions and starts the block's first trial.
    public mutating func startBlock() {
        guard case let .instructions(block) = phase else { return }
        phase = .trial(block: block, trial: 0)
        onset = nil
        errorsInTrial = 0
    }

    /// The current trial's stimulus became visible at `time` (seconds).
    public mutating func stimulusShown(at time: TimeInterval) {
        guard case .trial = phase, onset == nil else { return }
        onset = time
        if firstOnset == nil { firstOnset = time }
    }

    /// The participant answered `side` at `time` (seconds, same clock as `stimulusShown`).
    @discardableResult
    public mutating func respond(_ side: Side, at time: TimeInterval) -> ResponseOutcome {
        guard case let .trial(block, trial) = phase, let onset else { return .ignored }
        let current = plan.blocks[block].trials[trial]
        if firstResponse == nil { firstResponse = time }
        guard side == current.correctSide else {
            errorsInTrial += 1
            return .incorrect
        }
        let latency = max(0, (time - onset) * 1000)
        records.append(TrialRecord(block: plan.blocks[block].number, trial: trial + 1,
                                   stimulus: current.stimulus, categoryID: current.categoryID,
                                   role: current.role, correctSide: current.correctSide,
                                   onsetMs: (onset - (firstOnset ?? onset)) * 1000,
                                   firstLatencyMs: max(0, ((firstResponse ?? time) - onset) * 1000),
                                   latencyMs: latency, errors: errorsInTrial))
        self.onset = nil
        firstResponse = nil
        errorsInTrial = 0
        if trial + 1 < plan.blocks[block].trials.count {
            phase = .trial(block: block, trial: trial + 1)
        } else if block + 1 < plan.blocks.count {
            phase = .instructions(block: block + 1)
        } else {
            phase = .finished
        }
        return .correct(latencyMs: latency)
    }

    /// The latencies recorded so far, by block number.
    public var latenciesByBlock: [Int: [Double]] {
        Dictionary(grouping: records, by: \.block).mapValues { $0.map(\.latencyMs) }
    }

    /// The score. Available once every scored block is complete.
    public func score() throws -> DScore.Result {
        let first = definition.scoring.pairs.first?.first ?? 1
        return try DScore.compute(
            latencies: latenciesByBlock,
            rules: definition.scoring,
            orientation: plan.orientation(firstBlock: first, reference: definition.reference)
        )
    }

    /// The interpretation sentence for a valid result, in the session's language.
    public func interpretation(for result: DScore.Result) -> String? {
        guard let band = result.band, let texts = definition.texts[plan.language] else { return nil }
        return texts.whichSuggests + texts.interpretation[band]
    }
}
