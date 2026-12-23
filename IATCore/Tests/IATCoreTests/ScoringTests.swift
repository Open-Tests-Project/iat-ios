import Foundation
import Testing
@testable import IATCore

/// The D-score must match the conformance vectors, whose expected values were
/// computed by an independent Python implementation.
struct ConformanceVectors: Decodable {
    struct Method: Decodable { var dropAboveMs: Double; var fastBelowMs: Double; var tolerance: Double }
    struct Mean: Decodable {
        var values: [Double]; var expectedMean: Double
        var expectedPopulationSD: Double; var expectedSampleSD: Double
    }
    struct Case: Decodable, CustomTestStringConvertible {
        struct Expected: Decodable { var valid: Bool; var trialCount: Int; var fastCount: Int; var rawD: Double? }
        var name: String
        var latenciesMs: [String: [Double]]
        var expected: Expected
        var testDescription: String { name }
    }
    struct Bands: Decodable {
        struct Case: Decodable { var d: Double; var expectedBand: Int }
        var thresholds: [Double]
        var cases: [Case]
    }
    var method: Method
    var mean: Mean
    var cases: [Case]
    var bands: Bands

    static let shared: ConformanceVectors = {
        let url = Bundle.module.url(forResource: "dscore-vectors", withExtension: "json")!
        return try! JSONDecoder().decode(ConformanceVectors.self, from: Data(contentsOf: url))
    }()
}

private let rules = try! TestDefinition.bundled("gender-career").scoring

@Suite("D-score")
struct ScoringTests {
    let vectors = ConformanceVectors.shared

    @Test func meanAndStandardDeviations() {
        #expect(abs(DScore.mean(vectors.mean.values) - vectors.mean.expectedMean) < 1e-9)
        #expect(abs(DScore.standardDeviation(vectors.mean.values, kind: .population) - vectors.mean.expectedPopulationSD) < 1e-9)
        #expect(abs(DScore.standardDeviation(vectors.mean.values, kind: .sample) - vectors.mean.expectedSampleSD) < 1e-9)
    }

    /// The bundled tests divide by n − 1, as the reference implementations of
    /// the algorithm do; the vectors are computed that way.
    @Test func bundledTestsUseTheSampleStandardDeviation() throws {
        for id in TestDefinition.bundledIDs {
            #expect(try TestDefinition.bundled(id).scoring.standardDeviation == .sample, "\(id)")
        }
    }

    @Test(arguments: ConformanceVectors.shared.cases)
    func conformance(_ vector: ConformanceVectors.Case) throws {
        let latencies = Dictionary(uniqueKeysWithValues: vector.latenciesMs.map { (Int($0.key)!, $0.value) })
        let result = try DScore.compute(latencies: latencies, rules: rules)

        #expect(result.isValid == vector.expected.valid)
        #expect(result.trialCount == vector.expected.trialCount)
        #expect(result.fastCount == vector.expected.fastCount)
        if let expected = vector.expected.rawD {
            let raw = try #require(result.rawD)
            #expect(abs(raw - expected) < vectors.method.tolerance)
        } else {
            #expect(result.rawD == nil)
        }
    }

    @Test func rulesMatchTheVectors() {
        #expect(rules.dropAboveMs == vectors.method.dropAboveMs)
        #expect(rules.fastBelowMs == vectors.method.fastBelowMs)
        #expect(rules.thresholds == vectors.bands.thresholds)
    }

    @Test(arguments: ConformanceVectors.shared.bands.cases.map { ($0.d, $0.expectedBand) })
    func interpretationBand(d: Double, expected: Int) {
        #expect(DScore.band(for: d, thresholds: rules.thresholds) == expected)
    }

    @Test func orientationFlipsTheSign() throws {
        let latencies = Dictionary(uniqueKeysWithValues: vectors.cases[0].latenciesMs.map { (Int($0.key)!, $0.value) })
        let asIs = try DScore.compute(latencies: latencies, rules: rules, orientation: 1)
        let flipped = try DScore.compute(latencies: latencies, rules: rules, orientation: -1)
        #expect(asIs.rawD == flipped.rawD)
        #expect(asIs.d == -(flipped.d ?? 0))
        #expect(asIs.band == 0)
        #expect(flipped.band == 6)
    }

    @Test func missingBlockIsAnError() {
        #expect(throws: DScore.ScoringError.missingBlock(7)) {
            try DScore.compute(latencies: [3: [700], 4: [700], 6: [800]], rules: rules)
        }
    }

    /// With several blocks missing, the error names the first of them, every time.
    @Test func theFirstMissingBlockIsNamed() {
        for _ in 0..<50 {
            #expect(throws: DScore.ScoringError.missingBlock(4)) {
                try DScore.compute(latencies: [3: [700]], rules: rules)
            }
        }
    }

    @Test func noVarianceIsAnError() {
        let same = Array(repeating: 700.0, count: 20)
        #expect(throws: DScore.ScoringError.noVariance(blocks: [3, 6])) {
            try DScore.compute(latencies: [3: same, 4: same, 6: same, 7: same], rules: rules)
        }
    }
}
