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
