//
//  AppTests.swift
//  iatTests
//
//  Unit tests of the app around IATCore. The scoring itself is tested in the
//  IATCore package (swift test --package-path IATCore).
//

import IATCore
import XCTest
@testable import iat

@MainActor
final class TestRunnerTests: XCTestCase {
    private func makeRunner() throws -> TestRunner {
        let definition = try TestDefinition.bundled("gender-career")
        return TestRunner(definition: definition, language: "en", pairingOrder: .random, participant: "Unit")
    }

    /// Waits for `condition` on the main actor, letting display frames and timers run.
    private func wait(timeout: TimeInterval = 3, for condition: () -> Bool) async -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition() {
            if Date() > deadline { return false }
            try? await Task.sleep(for: .milliseconds(5))
        }
        return true
    }

    func testStartsWithTheFirstBlockInstructions() throws {
        let runner = try makeRunner()
        XCTAssertTrue(runner.isShowingInstructions)
        XCTAssertEqual(runner.block?.index, 0)
        XCTAssertFalse(runner.isStimulusVisible)
    }

    func testResponsesBeforeTheStimulusAreIgnored() throws {
        let runner = try makeRunner()
        runner.respond(.left, at: CACurrentMediaTime())
        runner.startBlock()
        runner.respond(.left, at: CACurrentMediaTime())   // still in the inter-trial interval
        XCTAssertTrue(runner.session.records.isEmpty)
        XCTAssertFalse(runner.showsError)
    }

    func testTheStimulusAppearsAfterTheIntervalAndItsOnsetIsRecorded() async throws {
        let runner = try makeRunner()
        let started = CACurrentMediaTime()
        runner.startBlock()
        let shown = await wait { runner.session.isStimulusShown }
        XCTAssertTrue(shown, "no display frame reported the stimulus")
        XCTAssertTrue(runner.isStimulusVisible)
        XCTAssertGreaterThanOrEqual(CACurrentMediaTime() - started, 0.25, "the inter-trial interval is 250 ms")
    }

    func testAWrongResponseShowsTheXAndTheLatencyRunsToTheCorrectOne() async throws {
        let runner = try makeRunner()
        runner.startBlock()
        let shown = await wait { runner.session.isStimulusShown }
        XCTAssertTrue(shown)
        let correct = try XCTUnwrap(runner.session.currentTrial?.correctSide)
        let wrong: Side = correct == .left ? .right : .left

        let firstTouch = CACurrentMediaTime() + 0.4
        runner.respond(wrong, at: firstTouch)
        XCTAssertTrue(runner.showsError)
        XCTAssertTrue(runner.isStimulusVisible, "the stimulus stays until the correct response")
        XCTAssertTrue(runner.session.records.isEmpty)

        runner.respond(correct, at: firstTouch + 0.3)
        XCTAssertFalse(runner.showsError)
        XCTAssertFalse(runner.isStimulusVisible)
        let record = try XCTUnwrap(runner.session.records.first)
        XCTAssertEqual(record.errors, 1)
        XCTAssertEqual(record.onsetMs, 0, accuracy: 1e-9)
        XCTAssertEqual(record.latencyMs - record.firstLatencyMs, 300, accuracy: 1e-6)
        XCTAssertGreaterThan(record.firstLatencyMs, 0)

        let next = await wait { runner.session.isStimulusShown }
        XCTAssertTrue(next, "the next trial did not start")
        XCTAssertEqual(runner.session.phase, .trial(block: 0, trial: 1))
    }

    func testTheScreenRunsAtFullFrameRateOnlyDuringABlock() throws {
        let runner = try makeRunner()
        XCTAssertFalse(runner.keepsFullFrameRate, "not during the instructions")
        runner.startBlock()
        XCTAssertTrue(runner.keepsFullFrameRate)
        runner.stop()
        XCTAssertFalse(runner.keepsFullFrameRate)
    }

    func testStopCancelsThePendingStimulus() async throws {
        let runner = try makeRunner()
        runner.startBlock()
        runner.stop()
        try await Task.sleep(for: .milliseconds(400))
        XCTAssertFalse(runner.isStimulusVisible)
        XCTAssertFalse(runner.session.isStimulusShown)
    }
}

final class TextTests: XCTestCase {
    func testDefinitionTextBecomesMarkdown() {
        XCTAssertEqual(
            ResultView.markdown(fromDefinitionText: "Visit:<br>https://implicit.harvard.edu/implicit/"),
            "Visit:\n[https://implicit.harvard.edu/implicit/](https://implicit.harvard.edu/implicit/)")
        XCTAssertEqual(ResultView.markdown(fromDefinitionText: "No links"), "No links")
    }

    func testEveryLanguageHasTheSameInfoPage() {
        let english = AppStrings.english, italian = AppStrings.italian
        XCTAssertEqual(english.about.count, italian.about.count)
        XCTAssertEqual(english.howItWorks.count, italian.howItWorks.count)
        XCTAssertEqual(AppStrings.for("it").done, italian.done)
        XCTAssertEqual(AppStrings.for("fr").done, english.done, "other languages fall back to English")
    }

    @MainActor
    func testTheAppFollowsTheDeviceLanguage() {
        let defaults = UserDefaults(suiteName: "TextTests")!
        defaults.removePersistentDomain(forName: "TextTests")
        XCTAssertEqual(AppModel(preferredLanguages: ["it-IT"], defaults: defaults).language, "it")
        XCTAssertEqual(AppModel(preferredLanguages: ["en-GB"], defaults: defaults).language, "en")
        XCTAssertEqual(AppModel(preferredLanguages: ["fr-FR"], defaults: defaults).language, "en")
    }
}

final class ScoreScaleTests: XCTestCase {
    func testPositionsClampToTheEnds() {
        XCTAssertEqual(ScoreScale.position(of: 0), 0.5)
        XCTAssertEqual(ScoreScale.position(of: 0.5), 0.75)
        XCTAssertEqual(ScoreScale.position(of: -1), 0)
        XCTAssertEqual(ScoreScale.position(of: 1.7), 1, "beyond +1 sits at the right end")
        XCTAssertEqual(ScoreScale.position(of: -2.4), 0, "beyond -1 sits at the left end")
    }

    func testBandEdgesFollowTheThresholds() throws {
        let scale = ScoreScale(d: 0.2, definition: try TestDefinition.bundled("gender-career"), language: "en")
        let expected = [-0.65, -0.35, -0.15, 0.15, 0.35, 0.65].map(ScoreScale.position(of:))
        XCTAssertEqual(scale.bandEdges.count, expected.count)
        for (edge, value) in zip(scale.bandEdges, expected) {
            XCTAssertEqual(edge, value, accuracy: 1e-12)
        }
        XCTAssertEqual(scale.markerPosition, 0.6, accuracy: 1e-12)
    }

    /// A positive D means the definition's reference pairing: that pairing is the right end.
    func testTheEndsNameThePairings() throws {
        let career = try TestDefinition.bundled("gender-career")
        let english = ScoreScale(d: 0, definition: career, language: "en")
        XCTAssertEqual(english.positiveEnd, "Male + Career")
        XCTAssertEqual(english.negativeEnd, "Female + Career")
        let italian = ScoreScale(d: 0, definition: career, language: "it")
        XCTAssertEqual(italian.positiveEnd, "Maschi + Lavoro")
        XCTAssertEqual(italian.negativeEnd, "Femmine + Lavoro")
        let flowers = ScoreScale(d: 0, definition: try TestDefinition.bundled("flowers-insects"), language: "en")
        XCTAssertEqual(flowers.positiveEnd, "Flowers + Good")
        XCTAssertEqual(flowers.negativeEnd, "Insects + Good")
    }

    func testPlaceholdersAreFilled() {
        XCTAssertEqual(AppStrings.fill(AppStrings.english.fastResponses, ["fast": "13", "total": "120", "limit": "300"]),
                       "13 of 120 responses were faster than 300 ms.")
        for strings in [AppStrings.english, AppStrings.italian] {
            let filled = AppStrings.fill(strings.scaleDescription, ["score": "0.412", "from": "A", "to": "B"])
            XCTAssertFalse(filled.contains("{"), filled)
        }
    }
}
