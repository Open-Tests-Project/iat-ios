import Foundation
import Testing
@testable import IATCore

private func exampleData() throws -> Data {
    let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
    return try Data(contentsOf: root.appending(path: "examples/coffee-single-target.json"))
}

private func example() throws -> TestDefinition { try TestImport.read(exampleData()).definition }

private func edited(_ edit: (inout [String: Any]) -> Void) throws -> [String] {
    var json = try JSONSerialization.jsonObject(with: exampleData()) as! [String: Any]
    edit(&json)
    do {
        _ = try TestImport.read(JSONSerialization.data(withJSONObject: json))
        return []
    } catch let error as ImportError {
        return error.messages
    }
}

private func plan(_ definition: TestDefinition, seed: UInt64, order: PairingOrder = .random) -> SessionPlan {
    var rng = SeededGenerator(seed: seed)
    return SessionPlan(definition: definition, pairingOrder: order, using: &rng)
}

/// Plays a whole session; `latency` gives seconds by trial.
private func play(_ definition: TestDefinition, plan: SessionPlan,
                  latency: (SessionPlan.Block, SessionPlan.Trial, Int) -> Double) -> Session {
    var session = Session(definition: definition, plan: plan)
    var clock = 5.0
    while !session.isFinished {
        if case .instructions = session.phase { session.startBlock(); continue }
        guard let block = session.currentBlock, let trial = session.currentTrial else { break }
        session.stimulusShown(at: clock)
        clock += latency(block, trial, session.records.count)
        session.respond(trial.correctSide, at: clock)
        clock += 0.25
    }
    return session
}

@Suite("Single-target test")
struct SingleTargetTests {
    @Test func theExampleIsASingleTargetTest() throws {
        let definition = try example()
        #expect(definition.isSingleTarget)
        #expect(definition.targets.map(\.id) == ["coffee"])
        #expect(definition.attributes.map(\.id) == ["bad", "good"])
        #expect(definition.blocks.map(\.trials) == [20, 48, 48, 48, 48])
        #expect(definition.blocks.map { definition.categoriesShown(in: $0) } == [2, 3, 3, 3, 3])
        #expect(definition.problems() == [])
    }

    @Test func oneTargetSlotIsEmptyAndTheAttributesKeepTheirSides() throws {
        let definition = try example()
        var starts: Set<[String]> = []
        for seed in 1...60 {
            let plan = plan(definition, seed: UInt64(seed))
            #expect(plan.sides.attributes == ["bad", "good"])
            #expect(plan.sides.targets.sorted() == ["", "coffee"])
            starts.insert(plan.sides.targets)
            for block in plan.blocks {
                #expect(block.left.last?.categoryID == "bad")
                #expect(block.right.last?.categoryID == "good")
            }
        }
        #expect(starts == [["coffee", ""], ["", "coffee"]], "both starting sides occur")
    }

    @Test func combinedBlocksShowTheTargetOnOneSideOnly() throws {
        let definition = try example()
        let plan = plan(definition, seed: 4)
        #expect(plan.blocks[0].left.map(\.categoryID) == ["bad"])
        #expect(plan.blocks[0].right.map(\.categoryID) == ["good"])
        let targetStartsLeft = plan.sides.targets[0] == "coffee"
        for (index, block) in plan.blocks.enumerated().dropFirst() {
            let onLeft = (index <= 2) == targetStartsLeft
            #expect(block.left.map(\.categoryID) == (onLeft ? ["coffee", "bad"] : ["bad"]))
            #expect(block.right.map(\.categoryID) == (onLeft ? ["good"] : ["coffee", "good"]))
            #expect(block.isScored)
        }
        #expect(!plan.blocks[0].isScored)
    }

    @Test func everyMiniBlockHasSevenSevenAndTen() throws {
        let definition = try example()
        for seed in [1, 2, 3, 4, 5] as [UInt64] {
            let plan = plan(definition, seed: seed)
            #expect(plan.blocks[0].trials.count == 20)
            #expect(plan.blocks[0].trials.filter { $0.categoryID == "bad" }.count == 10)
            for block in plan.blocks.dropFirst() {
                #expect(block.trials.count == 48)
                let targetSide = block.trials.first { $0.role == .target }!.correctSide
                for start in stride(from: 0, to: 48, by: 24) {
                    let mini = block.trials[start..<start + 24]
                    #expect(mini.filter { $0.role == .target }.count == 7)
                    #expect(mini.filter { $0.role == .attribute && $0.correctSide == targetSide }.count == 7)
                    #expect(mini.filter { $0.role == .attribute && $0.correctSide != targetSide }.count == 10)
                    // 14 responses on the target's side, 10 on the other: 58% and 42%.
                    #expect(mini.filter { $0.correctSide == targetSide }.count == 14)
                }
            }
        }
    }

    @Test func aCategoryUsesAllItsWordsBeforeRepeatingAny() throws {
        let definition = try example()
        let block = plan(definition, seed: 8).blocks[1]
        // 14 target trials over 8 words: each word once before any comes back.
        let words = block.trials.filter { $0.role == .target }.map(\.stimulus)
        #expect(words.count == 14)
        #expect(Set(words).count == 8)
        #expect(Dictionary(grouping: words, by: { $0 }).values.map(\.count).max() == 2)
    }

    @Test func theResearcherCanFixWhichPairingComesFirst() throws {
        let definition = try example()
        for seed in 1...30 {
            let first = plan(definition, seed: UInt64(seed), order: .referenceFirst)
            #expect(first.pairsReferenceFirst(in: definition))
            #expect(first.sides.attributes == ["bad", "good"], "the attributes do not move")
            #expect(first.blocks[1].right.map(\.categoryID) == ["coffee", "good"])

            let last = plan(definition, seed: UInt64(seed), order: .referenceLast)
            #expect(!last.pairsReferenceFirst(in: definition))
            #expect(last.blocks[1].left.map(\.categoryID) == ["coffee", "bad"])
        }
    }

    @Test func aPositiveScoreMeansTheTargetWentWithTheReferenceAttribute() throws {
        let definition = try example()
        for order in [PairingOrder.referenceFirst, .referenceLast] {
            let plan = plan(definition, seed: 11, order: order)
            // Slower whenever Coffee shares a side with Bad.
            let session = play(definition, plan: plan) { block, _, count in
                let withBad = block.left.contains { $0.categoryID == "coffee" }
                return (withBad ? 0.95 : 0.65) + Double(count % 9) * 0.01
            }
            let score = try session.score()
            #expect(score.isValid)
            #expect((score.d ?? 0) > 0.65, "\(order)")
            #expect(score.band == 0)
            #expect(score.trialCount == 192)
            #expect(session.interpretation(for: score) == "which suggests a strong positive automatic attitude toward Coffee.")
        }
    }

    // MARK: Scoring

    /// The scorer of Project Implicit's ST-IAT script, written out from its
    /// source (minno-time, dscore/parcelMng.js, with the settings of
    /// stiat6.js: one parcel, errors kept with their latency). It keeps
    /// 400...10,000 ms and divides the difference of the two means by the
    /// root of: squared deviations of the scored trials, over n - 1. The
    /// deviations are taken around the mean of every trial of the parcel,
    /// and the practice block belongs to the parcel too.
    private func scriptD(condition1: [Double], condition2: [Double], practice: [Double]) -> Double {
        func inLimits(_ values: [Double]) -> [Double] { values.filter { $0 >= 400 && $0 <= 10_000 } }
        let first = inLimits(condition1), second = inLimits(condition2)
        let parcel = first + second + inLimits(practice)
        let mean = parcel.reduce(0, +) / Double(parcel.count)
        let scored = first + second
        let variance = scored.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(scored.count - 1)
        return (first.reduce(0, +) / Double(first.count) - second.reduce(0, +) / Double(second.count)) / variance.squareRoot()
    }

    @Test func theScoreIsTheDifferenceOverTheDeviationOfTheScoredTrials() throws {
        let rules = try example().scoring
        var rng = SeededGenerator(seed: 21)
        func latencies(_ count: Int, around center: Double) -> [Double] {
            (0..<count).map { _ in center + Double.random(in: -250...600, using: &rng) }
        }
        // Blocks 2 and 3 are the first pairing, 4 and 5 the second; a few
        // trials fall outside the limits on both ends.
        let blocks: [Int: [Double]] = [
            2: latencies(48, around: 700) + [120, 399.9],
            3: latencies(48, around: 720) + [10_000.1],
            4: latencies(48, around: 860) + [401],
            5: latencies(48, around: 840) + [25_000, 60],
        ]
        let result = try DScore.compute(latencies: blocks, rules: rules)
        // In the script condition 1 is the pairing a positive score counts against.
        let slower = blocks[4]! + blocks[5]!, faster = blocks[2]! + blocks[3]!

        // Without practice trials the script's divisor is the standard
        // deviation of the scored trials, as Bar-Anan & Nosek (2014) define D.
        let expected = scriptD(condition1: slower, condition2: faster, practice: [])
        #expect(abs(result.rawD! - expected) < 1e-12)
        #expect(result.trialCount == 193, "192 inside the limits plus the 401 ms trial")
        #expect(result.fastCount == 2, "the two trials under 150 ms")
        #expect(result.isValid)

        // With them, the script's divisor grows and its score moves toward
        // zero. IATCore does not follow the script there.
        let withPractice = scriptD(condition1: slower, condition2: faster, practice: latencies(20, around: 1500))
        #expect(withPractice > 0 && withPractice < expected)
    }

    @Test func pooledAndPerPairScoresDiffer() throws {
        var rules = try example().scoring
        let blocks: [Int: [Double]] = [2: [500, 600, 700], 3: [900, 950, 1000], 4: [800, 900, 1000], 5: [1200, 1300, 1400]]
        let pooled = try DScore.compute(latencies: blocks, rules: rules).rawD!
        rules.pooling = .perPair
        let perPair = try DScore.compute(latencies: blocks, rules: rules).rawD!
        rules.pooling = nil
        #expect(try DScore.compute(latencies: blocks, rules: rules).rawD! == perPair, "per pair is the default")
        #expect(abs(pooled - perPair) > 0.1)
    }

    @Test func tooManyVeryFastResponsesMakeTheTestNotValid() throws {
        let rules = try example().scoring
        var blocks: [Int: [Double]] = [2: [], 3: [], 4: [], 5: []]
        for number in 2...5 {
            blocks[number] = (0..<48).map { $0 < 6 ? 100 : 600 + Double($0) }   // 12.5% under 150 ms
        }
        let result = try DScore.compute(latencies: blocks, rules: rules)
        #expect(!result.isValid)
        #expect(result.fastCount == 24)
    }

    // MARK: Records

    @Test func theRecordSaysWhereTheTargetStarted() throws {
        let definition = try example()
        let plan = plan(definition, seed: 2, order: .referenceLast)
        let session = play(definition, plan: plan) { _, _, count in 0.6 + Double(count % 5) * 0.02 }
        let record = SessionRecord(
            session: session, participant: "P1", startedAt: Date(timeIntervalSince1970: 1_800_000_000),
            finishedAt: Date(timeIntervalSince1970: 1_800_000_300),
            environment: .init(app: "test", appVersion: "1", appBuild: "1", deviceModel: "x", system: "iOS",
                               systemVersion: "27", displayHz: 60, onsetClock: "a", responseClock: "b"))
        #expect(record.sides.targets == ["coffee", ""])
        #expect(!record.referencePairingFirst)
        #expect(record.blocks.map(\.left) == [["bad"], ["coffee", "bad"], ["coffee", "bad"], ["bad"], ["bad"]])
        #expect(record.blocks.map(\.right) == [["good"], ["good"], ["good"], ["coffee", "good"], ["coffee", "good"]])
        #expect(record.trials.count == 212)
        #expect(try SessionRecord.load(from: record.jsonData()) == record)
        let csv = SessionRecord.trialsCSV([record])
        #expect(csv.contains(",coffee+bad,good,"))
        #expect(csv.contains(",bad,coffee+good,"))
    }

    // MARK: Definitions that cannot work

    @Test func aBlockMustOfferTheTargetOnBothSides() throws {
        let messages = try edited {
            var blocks = $0["blocks"] as! [[String: Any]]
            blocks[1]["right"] = ["A2"]
            $0["blocks"] = blocks
        }
        // Block 2 is also a scored block, which brings a second, more general message.
        #expect(messages == [
            "block 2: with a single target, a block that shows it needs T1 on one side and T2 on the other",
            "scored blocks must combine a target and an attribute on each side",
        ])
    }

    @Test func aBlockCannotShowTheTargetAlone() throws {
        let messages = try edited {
            var blocks = $0["blocks"] as! [[String: Any]]
            blocks[0] = ["left": ["T1"], "right": ["T2"], "trials": 20]
            $0["blocks"] = blocks
        }
        #expect(messages == ["block 1: with a single target, each side needs an attribute"])
    }

    @Test func trialsMustFillWholeMiniBlocks() throws {
        let messages = try edited {
            var blocks = $0["blocks"] as! [[String: Any]]
            blocks[2]["trials"] = 40
            blocks[3]["proportions"] = ["target": 7, "pairedAttribute": 0, "otherAttribute": 10]
            $0["blocks"] = blocks
        }
        #expect(messages == [
            "block 3: 40 trials can't be split into mini-blocks of 24",
            "block 4: the proportions must be positive whole numbers",
        ])
    }

    @Test func withoutProportionsTheThreeCategoriesShareTheBlock() throws {
        let messages = try edited {
            var blocks = $0["blocks"] as! [[String: Any]]
            blocks[1]["proportions"] = nil
            blocks[1]["trials"] = 20
            $0["blocks"] = blocks
        }
        #expect(messages == ["block 2: 20 trials can't be split evenly over 3 categories"])
    }

    @Test func proportionsAreNotForTestsWithTwoTargets() throws {
        var definition = try TestDefinition.bundled("gender-career")
        definition.blocks[2].proportions = .init(target: 7, pairedAttribute: 7, otherAttribute: 10)
        #expect(definition.problems() == [DefinitionProblem(
            .proportionsNotAllowed, block: 3,
            message: "block 3: proportions are for blocks that show a single target with both attributes")])
    }

    @Test func aTestNeedsAtLeastOneTarget() throws {
        let messages = try edited {
            $0["categories"] = ($0["categories"] as! [[String: Any]]).filter { $0["role"] as? String != "target" }
        }
        #expect(messages.first == "a test needs one or two target categories and exactly two attribute categories")
    }

    @Test func theLowerLimitMustBeBelowTheUpperOne() throws {
        let messages = try edited {
            var scoring = $0["scoring"] as! [String: Any]
            scoring["dropBelowMs"] = 20_000
            $0["scoring"] = scoring
        }
        #expect(messages == ["scoring: dropBelowMs must be between 0 and dropAboveMs"])
    }
}

@Suite("Pairing order drawn at random, attributes fixed")
struct RandomPairingOrderTests {
    @Test func aStandardTestKeepsItsAttributesAndDrawsTheTargets() throws {
        var definition = try TestDefinition.bundled("gender-career")
        definition.counterbalancing = .randomPairingOrder
        var targets: Set<[String]> = []
        for seed in 1...60 {
            let plan = plan(definition, seed: UInt64(seed))
            #expect(plan.sides.attributes == definition.attributes.map(\.id))
            targets.insert(plan.sides.targets)
        }
        #expect(targets.count == 2)

        let fixed = plan(definition, seed: 5, order: .referenceLast)
        #expect(fixed.sides.attributes == definition.attributes.map(\.id))
        #expect(!fixed.pairsReferenceFirst(in: definition))
    }
}
