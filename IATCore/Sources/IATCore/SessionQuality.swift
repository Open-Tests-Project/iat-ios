import Foundation

/// Figures a researcher reports next to the scores of a sample: how carefully
/// each session was answered, and scores of parts of the session from which
/// the reliability of the sample's scores is estimated.
///
/// Nothing here is stored in the record: every value follows from the trials,
/// the block layout and the scoring rules the record carries.
extension SessionRecord {
    public struct Quality: Sendable, Equatable {
        /// Trials of the scored blocks.
        public var trials: Int
        /// The share of those trials with at least one wrong response, 0 to 1.
        public var errorRate: Double?
        /// Trials of the scored blocks slower than the rules' upper limit,
        /// which the score leaves out.
        public var slowTrials: Int
        /// Mean latency, in milliseconds, of the trials the score is computed from.
        public var meanLatencyMs: Double?
        /// D from the odd-numbered trials of each scored block (the first, the
        /// third, …) and from the even-numbered ones, in the reference
        /// direction. Present when the session's score is valid.
        public var dOdd: Double?
        public var dEven: Double?
        /// The ratio of each pair of blocks on its own, in the order of the
        /// scoring rules and in the reference direction. Present when the
        /// session's score is valid.
        public var dPairs: [Double?]
    }

    /// +1 when the session's first scored block showed the reference pairing, −1 otherwise.
    var orientation: Double { referencePairingFirst ? 1 : -1 }

    public var quality: Quality {
        let scoredBlocks = Set(scoring.pairs.flatMap { $0 })
        let scored = trials.filter { scoredBlocks.contains($0.block) }
        let used = DScore.kept(Dictionary(grouping: scored, by: \.block).mapValues { $0.map(\.latencyMs) },
                               rules: scoring).values.flatMap { $0 }
        let isValid = score?.isValid == true && score?.d != nil

        func latencies(_ keep: (Session.TrialRecord) -> Bool) -> [Int: [Double]] {
            Dictionary(grouping: scored.filter(keep), by: \.block).mapValues { $0.map(\.latencyMs) }
        }
        func d(_ keep: @escaping (Session.TrialRecord) -> Bool) -> Double? {
            isValid ? DScore.partial(latencies: latencies(keep), rules: scoring, orientation: orientation) : nil
        }

        return Quality(
            trials: scored.count,
            errorRate: scored.isEmpty ? nil : Double(scored.filter { $0.errors > 0 }.count) / Double(scored.count),
            slowTrials: scored.filter { $0.latencyMs > scoring.dropAboveMs }.count,
            meanLatencyMs: used.isEmpty ? nil : DScore.mean(used),
            dOdd: d { $0.trial % 2 == 1 },
            dEven: d { $0.trial % 2 == 0 },
            dPairs: isValid
                ? DScore.pairRatios(latencies: latencies { _ in true }, rules: scoring, orientation: orientation)
                : scoring.pairs.map { _ in nil })
    }
}

// MARK: - Reliability of a sample

/// The split-half reliability of the scores of a sample: the correlation, over
/// the sessions, between D from the odd-numbered trials and D from the
/// even-numbered ones, stepped up to the full length of the test with the
/// Spearman–Brown formula.
public struct SplitHalfReliability: Sendable, Equatable {
    /// Sessions with both half scores.
    public var sessions: Int
    /// Pearson's r between the two halves.
    public var correlation: Double
    /// 2r / (1 + r).
    public var spearmanBrown: Double

    /// Nil with fewer than three such sessions, or when a half does not vary.
    public init?(_ records: [SessionRecord]) {
        self.init(halves: records.compactMap { record in
            let quality = record.quality
            guard let odd = quality.dOdd, let even = quality.dEven else { return nil }
            return (odd, even)
        })
    }

    public init?(halves: [(odd: Double, even: Double)]) {
        guard halves.count >= 3 else { return nil }
        let odd = halves.map(\.odd), even = halves.map(\.even)
        let meanOdd = DScore.mean(odd), meanEven = DScore.mean(even)
        var products = 0.0, squaresOdd = 0.0, squaresEven = 0.0
        for (x, y) in zip(odd, even) {
            products += (x - meanOdd) * (y - meanEven)
            squaresOdd += (x - meanOdd) * (x - meanOdd)
            squaresEven += (y - meanEven) * (y - meanEven)
        }
        guard squaresOdd > 0, squaresEven > 0 else { return nil }
        let r = products / (squaresOdd * squaresEven).squareRoot()
        guard r > -1 else { return nil }
        sessions = halves.count
        correlation = r
        spearmanBrown = 2 * r / (1 + r)
    }
}
