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

        // A single target has no second target: the other end is its other attribute.
        let single = ScoreScale(d: 0, definition: try TestImport.read(exampleFile("coffee-single-target.json")).definition,
                                language: "en")
        XCTAssertEqual(single.positiveEnd, "Coffee + Good")
        XCTAssertEqual(single.negativeEnd, "Coffee + Bad")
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

// MARK: - Imported tests

/// The example files at the top of the repository.
private func exampleFile(_ name: String) throws -> Data {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    return try Data(contentsOf: root.appending(path: "examples/\(name)"))
}

@MainActor
final class ImportedTestsTests: XCTestCase {
    private var directory: URL!
    private var defaults: UserDefaults!
    private var suite: String!

    override func setUp() async throws {
        directory = FileManager.default.temporaryDirectory.appending(path: "iat-app-tests-\(UUID().uuidString)")
        suite = "iat-app-tests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: directory)
        defaults.removePersistentDomain(forName: suite)
    }

    private func makeLibrary() -> TestLibrary { TestLibrary(directory: directory.appending(path: "Tests")) }
    private func makeModel(_ library: TestLibrary) -> AppModel {
        AppModel(imported: library.definitions, preferredLanguages: ["it-IT"], defaults: defaults)
    }

    func testAnImportedTestIsListedAfterTheBuiltInOnesAndSelected() throws {
        let library = makeLibrary()
        let model = makeModel(library)
        let outcome = ImportOutcome.importing(.success(try exampleFile("coffee-tea.json")),
                                              library: library, model: model, strings: .english)

        guard case let .imported(test) = outcome else { return XCTFail("not imported: \(outcome)") }
        XCTAssertEqual(test.id, "example-coffee-tea")
        XCTAssertEqual(model.tests.map(\.id),
                       ["gender-career", "flowers-insects", "gender-science", "example-coffee-tea"])
        XCTAssertEqual(model.selectedTestID, "example-coffee-tea")
        // The test has no Italian, so the app speaks the test's language.
        XCTAssertEqual(model.language, "en")
        XCTAssertEqual(model.texts.title, "Coffee - Tea IAT")
    }

    func testImportedTestsAndTheSelectionSurviveARestart() throws {
        let first = makeLibrary()
        _ = ImportOutcome.importing(.success(try exampleFile("coffee-tea.json")),
                                    library: first, model: makeModel(first), strings: .english)

        let library = makeLibrary()
        let model = makeModel(library)
        XCTAssertEqual(library.imported.map(\.id), ["example-coffee-tea"])
        XCTAssertEqual(model.selectedTestID, "example-coffee-tea")
    }

    func testRemovingTheSelectedTestGoesBackToTheDefault() throws {
        let library = makeLibrary()
        let model = makeModel(library)
        _ = ImportOutcome.importing(.success(try exampleFile("coffee-tea.json")),
                                    library: library, model: model, strings: .english)

        library.remove(id: "example-coffee-tea")
        model.setImported(library.definitions)

        XCTAssertEqual(model.selectedTestID, AppModel.defaultTestID)
        XCTAssertEqual(model.language, "it")
        XCTAssertEqual(defaults.string(forKey: AppModel.selectedTestKey), AppModel.defaultTestID)
        XCTAssertFalse(model.tests.contains { $0.id == "example-coffee-tea" })
    }

    func testImportingAgainReplacesTheTestInUse() throws {
        let library = makeLibrary()
        let model = makeModel(library)
        _ = ImportOutcome.importing(.success(try exampleFile("coffee-tea.json")),
                                    library: library, model: model, strings: .english)
        var json = try JSONSerialization.jsonObject(with: exampleFile("coffee-tea.json")) as! [String: Any]
        json["version"] = "2.0.0"
        _ = ImportOutcome.importing(.success(try JSONSerialization.data(withJSONObject: json)),
                                    library: library, model: model, strings: .english)

        XCTAssertEqual(library.imported.count, 1)
        XCTAssertEqual(model.definition.version, "2.0.0")
        XCTAssertEqual(model.tests.count, 4)
    }

    func testAStudyFileOffersItsSettingsAndApplyingThemTurnsResearchModeOn() throws {
        let library = makeLibrary()
        let model = makeModel(library)
        let research = ResearchModel(defaults: defaults, directory: directory.appending(path: "Sessions"))
        research.showsScoreToParticipant = true
        let outcome = ImportOutcome.importing(.success(try exampleFile("coffee-tea-study.json")),
                                              library: library, model: model, strings: .english)

        guard case let .study(test, study) = outcome else { return XCTFail("not a study: \(outcome)") }
        XCTAssertFalse(research.isEnabled, "nothing changes before the researcher agrees")
        XCTAssertEqual(ImportStrings.english.summary(of: study, for: test.definition, language: "en"),
                       "Coffee and tea, pilot\nResearch mode: Yes\nShow the score to the participant: No\nFirst pairing: Coffee + Good first")

        research.apply(study)
        XCTAssertTrue(research.isEnabled)
        XCTAssertFalse(research.showsScoreToParticipant)
        XCTAssertEqual(research.chosenPairingOrder, .referenceFirst)
    }

    func testAStudyLeavesAloneTheSettingsItDoesNotMention() {
        let research = ResearchModel(defaults: defaults, directory: directory.appending(path: "Sessions"))
        research.showsScoreToParticipant = true
        research.chosenPairingOrder = .referenceLast
        research.apply(StudySettings())
        XCTAssertTrue(research.isEnabled)
        XCTAssertTrue(research.showsScoreToParticipant)
        XCTAssertEqual(research.chosenPairingOrder, .referenceLast)
    }

    func testASingleTargetTestCanBeImportedAndItsFirstPairingChosen() throws {
        let library = makeLibrary()
        let model = makeModel(library)
        let outcome = ImportOutcome.importing(.success(try exampleFile("coffee-single-target.json")),
                                              library: library, model: model, strings: .english)
        guard case let .imported(test) = outcome else { return XCTFail("not imported: \(outcome)") }
        XCTAssertTrue(test.definition.isSingleTarget)

        let strings = ResearchStrings.english
        XCTAssertEqual(strings.label(for: .referenceFirst, in: test.definition, language: "en"), "Coffee + Good first")
        XCTAssertEqual(strings.label(for: .referenceLast, in: test.definition, language: "en"), "Coffee + Bad first")
    }

    func testARejectedFileChangesNothingAndSaysWhy() throws {
        let library = makeLibrary()
        let model = makeModel(library)
        var json = try JSONSerialization.jsonObject(with: exampleFile("coffee-tea.json")) as! [String: Any]
        json["id"] = "gender-career"
        let outcome = ImportOutcome.importing(.success(try JSONSerialization.data(withJSONObject: json)),
                                              library: library, model: model, strings: .english)

        guard case let .rejected(reasons) = outcome else { return XCTFail("not rejected: \(outcome)") }
        XCTAssertEqual(reasons, ["the id “gender-career” belongs to a test that comes with the app; choose another id"])
        XCTAssertTrue(library.imported.isEmpty)
        XCTAssertEqual(model.tests.count, 3)
        XCTAssertEqual(model.selectedTestID, AppModel.defaultTestID)
    }

    func testAFileThatCannotBeReadIsRejectedInTheAppLanguage() {
        let library = makeLibrary()
        let outcome = ImportOutcome.importing(.failure(CocoaError(.fileReadNoPermission)),
                                              library: library, model: makeModel(library), strings: .italian)
        guard case let .rejected(reasons) = outcome else { return XCTFail("not rejected") }
        XCTAssertEqual(reasons, ["Non è stato possibile leggere il file."])
    }

    func testLongListsOfProblemsAreShortened() {
        let reasons = (1...8).map { "problem \($0)" }
        XCTAssertEqual(ImportStrings.english.summary(of: reasons),
                       "• problem 1\n• problem 2\n• problem 3\n• problem 4\n• problem 5\n…and 3 more.")
        XCTAssertEqual(ImportStrings.english.summary(of: ["one"]), "• one")
    }

    func testEverySessionCarriesTheFingerprintOfItsTestFile() throws {
        let library = makeLibrary()
        let data = try exampleFile("coffee-tea.json")
        try library.add(data)
        XCTAssertEqual(library.fileSHA256(forTestID: "example-coffee-tea"), TestImport.sha256(data))
        XCTAssertEqual(library.fileSHA256(forTestID: "gender-career"),
                       TestImport.sha256(try TestDefinition.bundledData("gender-career")))
        XCTAssertNil(library.fileSHA256(forTestID: "no-such-test"))

        let research = ResearchModel(defaults: defaults, directory: directory.appending(path: "Sessions"))
        research.testFileSHA256 = { library.fileSHA256(forTestID: $0) }
        research.isEnabled = true
        let definition = library.definitions[0]
        var session = Session(definition: definition, plan: SessionPlan(definition: definition))
        var clock = 1.0
        while !session.isFinished {
            if case .instructions = session.phase { session.startBlock(); continue }
            guard let trial = session.currentTrial else { break }
            session.stimulusShown(at: clock)
            clock += 0.5 + Double(session.records.count % 7) * 0.02
            session.respond(trial.correctSide, at: clock)
        }
        XCTAssertTrue(research.save(session, participant: "P1", startedAt: Date(), finishedAt: Date()))
        XCTAssertEqual(research.sessions.first?.test.fileSHA256, TestImport.sha256(data))
        XCTAssertEqual(research.sessions.first?.test.id, "example-coffee-tea")
    }
}
