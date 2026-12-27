import Foundation
import Testing
@testable import IATCore

private let definition = try! TestDefinition.bundled("gender-career")

private func plan(seed: UInt64 = 1, language: String = "en", sides: SideAssignment? = nil) -> SessionPlan {
    var rng = SeededGenerator(seed: seed)
    return SessionPlan(definition: definition, language: language, sides: sides, using: &rng)
}

@Suite("Session plan")
struct SessionPlanTests {
    @Test func blockSizesAndTotal() {
        let p = plan()
        #expect(p.blocks.map(\.trials.count) == [20, 20, 20, 40, 20, 20, 40])
        #expect(p.trialCount == 180)
        #expect(p.blocks.map(\.isScored) == [false, false, true, true, false, true, true])
    }

    @Test func sameSeedSamePlan() {
        #expect(plan(seed: 42) == plan(seed: 42))
        #expect(plan(seed: 42) != plan(seed: 43))
    }

    @Test(arguments: 1...40)
    func stimuliAreBalancedAndOnTheRightSide(seed: Int) {
        let p = plan(seed: UInt64(seed))
        for block in p.blocks {
            let shown = block.left + block.right
            let byCategory = Dictionary(grouping: block.trials, by: \.categoryID)
            // Every category on screen gets the same number of trials, and no other category appears.
            #expect(Set(byCategory.keys) == Set(shown.map(\.categoryID)))
            #expect(Set(byCategory.values.map(\.count)) == [block.trials.count / shown.count])
            for trial in block.trials {
                let expectedSide: Side = block.left.contains { $0.categoryID == trial.categoryID } ? .left : .right
                #expect(trial.correctSide == expectedSide)
                #expect(definition.category(trial.categoryID)!.stimuli["en"]!.contains(trial.stimulus))
            }
            // A category's words repeat only after all of them have been used.
            for trials in byCategory.values {
                let words = trials.map(\.stimulus)
                let available = definition.category(trials[0].categoryID)!.stimuli["en"]!.count
                let counts = Dictionary(grouping: words, by: { $0 }).values.map(\.count)
                #expect(counts.max()! - counts.min()! <= 1 || words.count < available)
                #expect(Set(words).count == min(words.count, available))
            }
        }
    }

    @Test func blockLayoutFollowsTheSideAssignment() {
        let sides = SideAssignment(targets: ["female", "male"], attributes: ["career", "family"])
        let p = plan(sides: sides)
        let ids = p.blocks.map { ($0.left.map(\.categoryID), $0.right.map(\.categoryID)) }
        #expect(ids[0] == (["female"], ["male"]))
        #expect(ids[1] == (["career"], ["family"]))
        #expect(ids[2] == (["female", "career"], ["male", "family"]))
        #expect(ids[4] == (["male"], ["female"]))
        #expect(ids[5] == (["male", "career"], ["female", "family"]))
    }

    @Test func labelsAndInstructionsUseTheLanguage() {
        let p = plan(language: "it", sides: SideAssignment(targets: ["male", "female"], attributes: ["career", "family"]))
        #expect(p.language == "it")
        #expect(p.blocks[2].left.map(\.text) == ["Maschi", "Lavoro"])
        #expect(p.blocks[0].instructions.hasPrefix("In alto sono indicate 2 categorie"))
    }

    @Test func sidesAreCounterbalanced() {
        var seen = Set<[String]>()
        for seed in 1...200 { seen.insert(plan(seed: UInt64(seed)).sides.targets + plan(seed: UInt64(seed)).sides.attributes) }
        #expect(seen.count == 4)
    }

    /// The 1.x app always read a positive D as "Male with Career", whichever
    /// pairing came first. The plan's orientation fixes that.
    @Test(arguments: [
        (["male", "female"], ["career", "family"], 1.0),
        (["female", "male"], ["family", "career"], 1.0),
        (["female", "male"], ["career", "family"], -1.0),
        (["male", "female"], ["family", "career"], -1.0),
    ])
    func orientation(targets: [String], attributes: [String], expected: Double) {
        let p = plan(sides: SideAssignment(targets: targets, attributes: attributes))
        #expect(p.orientation(firstBlock: 3, reference: definition.reference) == expected)
    }
}

@Suite("Session")
struct SessionTests {
    /// Plays a whole session: answers each trial correctly after `latency(block)`
    /// seconds, making one wrong answer first when `wrongFirst` says so.
    private func play(
        _ session: inout Session,
        latency: (Int) -> Double,
        wrongFirst: (Int, Int) -> Bool = { _, _ in false }
    ) {
        var clock = 100.0
        while !session.isFinished {
            if case .instructions = session.phase {
                session.startBlock()
                clock += 5
                continue
            }
            guard case let .trial(block, trial) = session.phase, let current = session.currentTrial else { return }
            clock += 0.25
            session.stimulusShown(at: clock)
            let number = block + 1
            if wrongFirst(number, trial) {
                let wrong: Side = current.correctSide == .left ? .right : .left
                #expect(session.respond(wrong, at: clock + 0.2) == .incorrect)
            }
            clock += latency(number)
            _ = session.respond(current.correctSide, at: clock)
        }
    }

    @Test func ignoresResponsesBeforeTheStimulusIsShown() {
        var session = Session(definition: definition, plan: plan())
        #expect(session.respond(.left, at: 1) == .ignored)
        session.startBlock()
        #expect(session.respond(.left, at: 1) == .ignored)
        session.stimulusShown(at: 2)
        let side = session.currentTrial!.correctSide
        #expect(session.respond(side, at: 2.5) == .correct(latencyMs: 500))
    }

    @Test func errorsAddToTheLatencyAndAreCounted() {
        var session = Session(definition: definition, plan: plan())
        session.startBlock()
        session.stimulusShown(at: 10)
        let side = session.currentTrial!.correctSide
        let wrong: Side = side == .left ? .right : .left
        #expect(session.respond(wrong, at: 10.4) == .incorrect)
        #expect(session.respond(wrong, at: 10.6) == .incorrect)
        #expect(session.respond(side, at: 11.0) == .correct(latencyMs: 1000))
        #expect(session.records.first?.errors == 2)
        #expect(session.phase == .trial(block: 0, trial: 1))
    }

    @Test func fullSessionRecordsEveryTrialAndMovesThroughTheBlocks() throws {
        var session = Session(definition: definition, plan: plan(seed: 7))
        play(&session, latency: { _ in 0.7 }, wrongFirst: { _, trial in trial % 9 == 0 })
        #expect(session.isFinished)
        #expect(session.records.count == 180)
        #expect(session.latenciesByBlock.mapValues(\.count) == [1: 20, 2: 20, 3: 20, 4: 40, 5: 20, 6: 20, 7: 40])
        #expect(session.records.filter { $0.errors > 0 }.count == [20, 20, 20, 40, 20, 20, 40].map { ($0 + 8) / 9 }.reduce(0, +))
    }

    /// Slower blocks 6 and 7 mean the block 3/4 pairing was easier. Whether that
    /// is "Male with Career" depends on the sides chosen for the session.
    @Test(arguments: [
        (["male", "female"], ["career", "family"], 0),   // blocks 3/4 pair Male with Career
        (["female", "male"], ["career", "family"], 6),   // blocks 3/4 pair Female with Career
    ])
    func scoreIsOrientedToTheReference(targets: [String], attributes: [String], expectedBand: Int) throws {
        let sides = SideAssignment(targets: targets, attributes: attributes)
        var session = Session(definition: definition, plan: plan(seed: 3, sides: sides))
        // Slightly different latencies per trial so the blocks have variance.
        var jitter = 0.0
        play(&session, latency: { block in
            jitter = jitter >= 0.1 ? 0 : jitter + 0.01
            return (block == 6 || block == 7 ? 1.0 : 0.6) + jitter
        })
        let result = try session.score()
        #expect(result.isValid)
        #expect((result.rawD ?? 0) > 0.65)
        #expect(result.band == expectedBand)
        let sentence = try #require(session.interpretation(for: result))
        #expect(sentence.hasSuffix(definition.texts["en"]!.interpretation[expectedBand]))
    }

    @Test func tooManyFastResponsesIsNotValid() throws {
        var session = Session(definition: definition, plan: plan())
        play(&session, latency: { _ in 0.2 })
        let result = try session.score()
        #expect(!result.isValid)
        #expect(result.fastCount == 120)
        #expect(session.interpretation(for: result) == nil)
    }
}
