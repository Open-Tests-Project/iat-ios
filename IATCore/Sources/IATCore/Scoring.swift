import Foundation

/// The IAT D-score: the improved scoring algorithm of Greenwald, Nosek &
/// Banaji (2003), with the built-in error penalty (latencies run until the
/// correct response), as used by the original IAT app.
///
/// 1. Drop trials slower than `dropAboveMs` (10,000 ms).
/// 2. Over all scored trials, the test is not valid when more than
///    `maxFastProportion` (10%) are faster than `fastBelowMs` (300 ms).
/// 3. For each pair of blocks (3 with 6, 4 with 7):
///    (mean of the second − mean of the first) / SD of both blocks together.
///    The rules say which SD: `sample` divides by n − 1, as the reference
///    implementations of the algorithm do, and is what the bundled tests use
///    since their version 1.1.0; `population` divides by n, as the original
///    app did, and gives a D about 1% larger.
/// 4. D is the mean of those ratios. A positive raw D means the first block's
///    pairing was answered faster.
public enum DScore {
    public struct Result: Codable, Sendable, Equatable {
        public var isValid: Bool
        /// Reaction times kept after dropping slow trials.
        public var trialCount: Int
        /// Kept trials faster than the fast limit.
        public var fastCount: Int
        /// D as computed from the blocks: positive when the first block of each pair was faster.
        public var rawD: Double?
        /// D in the reference direction of the definition: positive means the
        /// reference pairing (for Gender–Career, Male with Career) was easier.
        public var d: Double?
        /// 0 = strong association in the reference direction, the middle band =
        /// little or none, the last = strong association in the opposite direction.
        public var band: Int?
    }

    public enum ScoringError: Error, Equatable {
        case missingBlock(Int)
        case noVariance(blocks: [Int])
    }

    /// Scores latencies (milliseconds) by block number.
    public static func compute(
        latencies: [Int: [Double]],
        rules: TestDefinition.ScoringRules,
        orientation: Double = 1
    ) throws -> Result {
        var kept: [Int: [Double]] = [:]
        for number in Set(rules.pairs.flatMap { $0 }) {
            guard let values = latencies[number] else { throw ScoringError.missingBlock(number) }
            kept[number] = values.filter { $0 <= rules.dropAboveMs }
        }

        let all = kept.values.flatMap { $0 }
        let fast = all.filter { $0 < rules.fastBelowMs }.count
        // Integer arithmetic, as in the original app: with 120 trials and 10%,
        // up to 12 fast trials are allowed.
        let allowed = Int((Double(all.count) * rules.maxFastProportion + 1e-9).rounded(.down))
        guard fast <= allowed else {
            return Result(isValid: false, trialCount: all.count, fastCount: fast, rawD: nil, d: nil, band: nil)
        }

        var ratios: [Double] = []
        for pair in rules.pairs {
            let first = kept[pair[0]]!, second = kept[pair[1]]!
            let sd = standardDeviation(first + second, kind: rules.standardDeviation)
            guard sd > 0, !first.isEmpty, !second.isEmpty else {
                throw ScoringError.noVariance(blocks: pair)
            }
            ratios.append((mean(second) - mean(first)) / sd)
        }
        let rawD = mean(ratios)
        let d = rawD * orientation
        return Result(isValid: true, trialCount: all.count, fastCount: fast,
                      rawD: rawD, d: d, band: band(for: d, thresholds: rules.thresholds))
    }

    /// The interpretation band for a reference-oriented D, with the same
    /// boundaries as the original app: for the default thresholds,
    /// D ≥ 0.65 strong, ≥ 0.35 moderate, ≥ 0.15 slight, ≥ −0.15 little or none,
    /// ≥ −0.35 slight opposite, ≥ −0.65 moderate opposite, below that strong opposite.
    public static func band(for d: Double, thresholds: [Double]) -> Int {
        let descending = thresholds.sorted(by: >)
        for (index, limit) in descending.enumerated() where d >= limit {
            return index
        }
        let middle = descending.count
        guard let smallest = descending.last else { return 0 }
        if d >= -smallest { return middle }
        for (index, limit) in thresholds.sorted().dropFirst().enumerated() where d >= -limit {
            return middle + 1 + index
        }
        return 2 * descending.count
    }

    public static func mean(_ values: [Double]) -> Double {
        values.reduce(0, +) / Double(values.count)
    }

    public static func standardDeviation(
        _ values: [Double],
        kind: TestDefinition.ScoringRules.StandardDeviation = .population
    ) -> Double {
        let m = mean(values)
        let squares = values.reduce(0) { $0 + ($1 - m) * ($1 - m) }
        let divisor = kind == .population ? Double(values.count) : Double(values.count - 1)
        return (squares / divisor).squareRoot()
    }
}
