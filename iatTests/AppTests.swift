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

    func testASessionAnsweredWithTheKeyboardIgnoresTheScreenAndTheOtherWayRound() async throws {
        let definition = try TestDefinition.bundled("gender-career")
        let typed = TestRunner(definition: definition, language: "en", pairingOrder: .random,
                               participant: "Unit", input: .keyboard)
        typed.startBlock()
        let shown = await wait { typed.session.isStimulusShown }
        XCTAssertTrue(shown)
        let correct = try XCTUnwrap(typed.session.currentTrial?.correctSide)
        let time = CACurrentMediaTime() + 0.4

        typed.respond(correct == .left ? .right : .left, at: time, from: .touch)
        XCTAssertFalse(typed.showsError, "a touch is not an answer in a keyboard session")
        typed.respond(correct, at: time, from: .touch)
        XCTAssertTrue(typed.session.records.isEmpty)
        typed.respond(correct, at: time, from: .keyboard)
        XCTAssertEqual(typed.session.records.count, 1)
        XCTAssertEqual(typed.session.records.first?.errors, 0)

        let touched = try makeRunner()
        XCTAssertEqual(touched.input, .touch)
        touched.startBlock()
        let shownToo = await wait { touched.session.isStimulusShown }
        XCTAssertTrue(shownToo)
        let side = try XCTUnwrap(touched.session.currentTrial?.correctSide)
        touched.respond(side, at: CACurrentMediaTime() + 0.4, from: .keyboard)
        XCTAssertTrue(touched.session.records.isEmpty, "a key is not an answer in a touch session")
        touched.respond(side, at: CACurrentMediaTime() + 0.5)
        XCTAssertEqual(touched.session.records.count, 1)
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
        XCTAssertNotEqual(english.about, italian.about)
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
        let research = ResearchModel(defaults: defaults, directory: directory.appending(path: "Sessions"),
                      exports: directory.appending(path: "Exports"))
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
        let research = ResearchModel(defaults: defaults, directory: directory.appending(path: "Sessions"),
                      exports: directory.appending(path: "Exports"))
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

        let strings = AppStrings.english
        XCTAssertEqual(strings.label(for: .referenceFirst, in: test.definition, language: "en"), "Coffee + Good first")
        XCTAssertEqual(strings.label(for: .referenceLast, in: test.definition, language: "en"), "Coffee + Bad first")
        XCTAssertEqual(strings.label(for: .byParticipant, in: test.definition, language: "en"), "From the participant code")
        XCTAssertEqual(AppStrings.for("it").label(for: .byParticipant, in: test.definition, language: "it"),
                       "Dal codice partecipante")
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

        let research = ResearchModel(defaults: defaults, directory: directory.appending(path: "Sessions"),
                      exports: directory.appending(path: "Exports"))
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

// MARK: - What research mode saves and exports

@MainActor
final class ResearchDataTests: XCTestCase {
    private var directory: URL!
    private var defaults: UserDefaults!
    private var suite: String!

    override func setUp() async throws {
        directory = FileManager.default.temporaryDirectory.appending(path: "research-\(UUID().uuidString)")
        suite = "research-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: directory)
        defaults.removePersistentDomain(forName: suite)
    }

    func testTheFirstPairingFollowsTheParticipantCodeWhenTheResearcherAsksForIt() throws {
        let definition = try TestDefinition.bundled("gender-career")
        // Whatever is left to chance, a participant has the order of their code: P01 the reference pairing first, P02 last.
        for _ in 0..<12 {
            let first = TestRunner(definition: definition, language: "en", pairingOrder: .byParticipant, participant: " P01 ")
            XCTAssertTrue(first.session.plan.pairsReferenceFirst(in: definition))
            let last = TestRunner(definition: definition, language: "en", pairingOrder: .byParticipant, participant: "P02")
            XCTAssertFalse(last.session.plan.pairsReferenceFirst(in: definition))
        }

        // The choice is remembered, and counts only in research mode.
        let research = makeResearch()
        research.chosenPairingOrder = PairingOrder.byParticipant
        XCTAssertEqual(research.pairingOrder, PairingOrder.random)
        research.isEnabled = true
        XCTAssertEqual(research.pairingOrder, PairingOrder.byParticipant)
    }

    func testASessionSavesTheAppsMeasurementVersion() throws {
        XCTAssertEqual(SessionRecord.Environment.current(answeredWith: .touch).measurementVersion, measurementVersion)
        let definition = try TestDefinition.bundled("gender-career")
        let research = makeResearch()
        research.isEnabled = true
        let session = Session(definition: definition, plan: SessionPlan(definition: definition))
        XCTAssertTrue(research.save(session, participant: "P1", startedAt: Date(), finishedAt: Date().addingTimeInterval(1)))
        XCTAssertEqual(research.sessions.first?.environment.measurementVersion, measurementVersion)
    }

    private func makeResearch() -> ResearchModel {
        ResearchModel(defaults: defaults, directory: directory.appending(path: "Sessions"),
                      exports: directory.appending(path: "Exports"))
    }

    /// A whole session on a made-up clock; the reversed blocks take `slow` seconds a trial.
    private func finishedSession(slow: Double = 0.9) throws -> Session {
        let definition = try TestDefinition.bundled("gender-career")
        var session = Session(definition: definition, plan: SessionPlan(definition: definition, pairingOrder: .referenceFirst))
        var clock = 1.0
        while !session.isFinished {
            if case .instructions = session.phase { session.startBlock(); continue }
            guard case let .trial(block, _) = session.phase, let trial = session.currentTrial else { break }
            session.stimulusShown(at: clock)
            clock += (block >= 5 ? slow : 0.6) + Double(session.records.count % 7) * 0.02
            session.respond(trial.correctSide, at: clock)
        }
        return session
    }

    func testTheTimePointIsSavedWithEachSessionUntilItIsChanged() throws {
        let research = makeResearch()
        let session = try finishedSession()
        research.timePoint = " before "
        XCTAssertNil(research.currentTimePoint, "nothing is saved outside research mode")

        research.isEnabled = true
        XCTAssertEqual(research.currentTimePoint, "before")
        XCTAssertTrue(research.save(session, participant: "P1", startedAt: Date(), finishedAt: Date()))
        XCTAssertEqual(research.sessions.first?.timePoint, "before")

        // It stays for the next session and after a restart.
        XCTAssertEqual(makeResearch().currentTimePoint, "before")

        research.timePoint = "  "
        XCTAssertNil(research.currentTimePoint)
        XCTAssertTrue(research.save(session, participant: "P2", startedAt: Date().addingTimeInterval(1), finishedAt: Date().addingTimeInterval(2)))
        XCTAssertEqual(research.sessions.map(\.timePoint), [nil, "before"])
    }

    func testTheWayOfAnsweringIsTheResearchersChoiceAndIsSavedWithTheSession() throws {
        let research = makeResearch()
        let session = try finishedSession()
        XCTAssertEqual(research.chosenResponseInput, .touch)
        research.chosenResponseInput = .keyboard
        XCTAssertEqual(research.responseInput, .touch, "outside research mode the screen answers")

        research.isEnabled = true
        XCTAssertEqual(research.responseInput, .keyboard)
        XCTAssertEqual(makeResearch().responseInput, .keyboard, "the choice is kept after a restart")

        XCTAssertTrue(research.save(session, participant: "P1", startedAt: Date(), finishedAt: Date(),
                                    answeredWith: .keyboard))
        XCTAssertTrue(research.save(session, participant: "P2", startedAt: Date().addingTimeInterval(1),
                                    finishedAt: Date().addingTimeInterval(2)))
        XCTAssertEqual(research.sessions.map(\.environment.responseInput), [.touch, .keyboard])
        let typed = try XCTUnwrap(research.sessions.last)
        XCTAssertTrue(typed.environment.responseClock.contains("UIPress"))
        XCTAssertTrue(research.sessions[0].environment.responseClock.contains("UITouch"))
        XCTAssertEqual(SessionRecord.Environment.onsetClock, typed.environment.onsetClock)
    }

    func testTheWindowAndTheTextSizeAtTheStartAreSavedWithTheSession() throws {
        let definition = try TestDefinition.bundled("gender-career")
        let runner = TestRunner(definition: definition, language: "en", pairingOrder: .referenceFirst, participant: "P1")
        let window = try XCTUnwrap(runner.windowSize, "the tests run inside the app, which has a window")
        XCTAssertGreaterThan(window.width, 300)
        XCTAssertGreaterThan(window.height, 300)
        XCTAssertGreaterThan(runner.textScale, 0.5)
        XCTAssertLessThan(runner.textScale, 4)
        XCTAssertEqual(runner.textScale, (runner.textScale * 100).rounded() / 100, "two decimals")

        let research = makeResearch()
        research.isEnabled = true
        XCTAssertTrue(research.save(try finishedSession(), participant: "P1", startedAt: Date(), finishedAt: Date(),
                                    window: CGSize(width: 393, height: 852), textScale: 1.35))
        XCTAssertTrue(research.save(try finishedSession(), participant: "P2", startedAt: Date().addingTimeInterval(1),
                                    finishedAt: Date().addingTimeInterval(2)))
        let saved = research.sessions.sorted { $0.startedAt < $1.startedAt }.map(\.environment)
        XCTAssertEqual(saved.map(\.windowWidth), [393, nil])
        XCTAssertEqual(saved.map(\.windowHeight), [852, nil])
        XCTAssertEqual(saved.map(\.textScale), [1.35, nil])
    }

    func testTheExportIsOneZipWithACodebook() throws {
        let research = makeResearch()
        research.isEnabled = true
        research.timePoint = "after"
        let started = Date(timeIntervalSince1970: 1_800_000_000)
        XCTAssertTrue(research.save(try finishedSession(), participant: "P1", startedAt: started,
                                    finishedAt: started.addingTimeInterval(300)))
        research.timePoint = ""
        XCTAssertTrue(research.save(try finishedSession(), participant: "P2",
                                    startedAt: started.addingTimeInterval(86_400 * 2),
                                    finishedAt: started.addingTimeInterval(86_400 * 2 + 300)))

        let app = SessionRecord.Environment(
            app: "org.example.iat", appVersion: "2.1", appBuild: "7", deviceModel: "iPad16,3", system: "iPadOS",
            systemVersion: "27.0", displayHz: 120, onsetClock: "frame", responseClock: "touch")
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "Europe/Rome"))
        let now = Date(timeIntervalSince1970: 1_800_345_900)   // 09:05 in Rome on 19 January 2027
        let url = try research.exportZip(app: app, now: now, timeZone: calendar.timeZone)
        XCTAssertEqual(url.lastPathComponent, "iat-export-20270119-0905.zip")
        let files = try XCTUnwrap(Zip.files(of: Data(contentsOf: url)))
        XCTAssertEqual(files.map(\.name), [
            "iat-export-20270119-0905.json", "iat-trials-20270119-0905.csv", "iat-sessions-20270119-0905.csv",
            "iat-sessions-20270119-0905.json", "iat-codebook-20270119-0905.csv",
        ])
        let about = try XCTUnwrap(JSONSerialization.jsonObject(with: files[0].data) as? [String: Any])
        XCTAssertEqual(about["app"] as? String, "org.example.iat")
        XCTAssertEqual(about["sessions"] as? Int, 2)
        XCTAssertEqual(about["savedSessions"] as? Int, 2)
        XCTAssertEqual((about["selection"] as? [String: Any])?.isEmpty, true)

        let codebook = String(decoding: files[4].data, as: UTF8.self)
        XCTAssertTrue(codebook.hasPrefix("file,column,type,description\n"))
        // Every column of the two data files is in it.
        let sessions = String(decoding: files[2].data, as: UTF8.self)
        let header = try XCTUnwrap(sessions.split(separator: "\n").first).split(separator: ",")
        for column in header {
            XCTAssertTrue(codebook.contains("\nsessions,\(column),"), "no entry for \(column)")
        }
        XCTAssertTrue(sessions.contains(",after,"))

        // One time point, and the day it was run: one session of the two.
        let day = ExportSelection.instants(firstDay: started, lastDay: started, calendar: calendar)
        let chosen = ExportSelection(timePoints: ["after"], from: day.from, before: day.before)
        XCTAssertEqual(research.sessions(heldBy: chosen).map(\.participant), ["P1"])
        XCTAssertEqual(research.sessions(heldBy: ExportSelection(timePoints: [""])).map(\.participant), ["P2"])
        let part = try research.exportZip(chosen, app: app, now: now, timeZone: calendar.timeZone)
        let partFiles = try XCTUnwrap(Zip.files(of: Data(contentsOf: part)))
        let partAbout = try XCTUnwrap(JSONSerialization.jsonObject(with: partFiles[0].data) as? [String: Any])
        XCTAssertEqual(partAbout["sessions"] as? Int, 1)
        XCTAssertEqual(partAbout["savedSessions"] as? Int, 2)
        XCTAssertEqual(ExportSelection(json: try XCTUnwrap(partAbout["selection"])), chosen)
        XCTAssertEqual(try SessionRecord.loadAll(from: partFiles[3].data).map(\.participant), ["P1"])

        // What holds no session gives no export.
        XCTAssertThrowsError(try research.exportZip(ExportSelection(timePoints: ["before"]), app: app,
                                                    now: now, timeZone: calendar.timeZone)) { error in
            XCTAssertEqual(error as? ExportBundle.Failure, .noSession)
        }

        // The zip holds saved sessions, so it does not stay on the device
        // longer than they do: it goes when the app starts again, and when
        // a session or all of them are deleted in the app.
        func isThere(_ file: URL) -> Bool { FileManager.default.fileExists(atPath: file.path) }
        XCTAssertTrue(isThere(part))
        _ = makeResearch()
        XCTAssertFalse(isThere(part))
        let second = try research.exportZip(app: app, now: now, timeZone: calendar.timeZone)
        XCTAssertTrue(isThere(second))
        research.delete([research.sessions[0]])
        XCTAssertFalse(isThere(second))
        let third = try research.exportZip(app: app, now: now, timeZone: calendar.timeZone)
        XCTAssertTrue(isThere(third))
        research.deleteAll()
        XCTAssertFalse(isThere(third))
    }

    func testReliabilityIsShownFromTenScoredSessionsOfATest() throws {
        let research = makeResearch()
        research.isEnabled = true
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        for index in 0..<9 {
            let session = try finishedSession(slow: 0.7 + Double(index) * 0.05)
            XCTAssertTrue(research.save(session, participant: "P\(index)", startedAt: start.addingTimeInterval(Double(index)),
                                        finishedAt: start.addingTimeInterval(Double(index) + 300)))
        }
        XCTAssertTrue(research.reliabilities.isEmpty, "nine sessions are too few")

        XCTAssertTrue(research.save(try finishedSession(slow: 1.2), participant: "P9", startedAt: start.addingTimeInterval(9),
                                    finishedAt: start.addingTimeInterval(309)))
        let item = try XCTUnwrap(research.reliabilities.first)
        XCTAssertEqual(research.reliabilities.count, 1)
        XCTAssertEqual(item.testID, "gender-career")
        XCTAssertEqual(item.reliability.sessions, 10)
        XCTAssertGreaterThan(item.reliability.spearmanBrown, 0.9)
        XCTAssertLessThanOrEqual(item.reliability.spearmanBrown, 1)
    }
}

// MARK: - Tests written in the app

@MainActor
final class TestEditorTests: XCTestCase {
    private var directory: URL!
    private var defaults: UserDefaults!

    override func setUp() {
        directory = FileManager.default.temporaryDirectory.appending(path: "editor-\(UUID().uuidString)")
        defaults = UserDefaults(suiteName: "editor-\(UUID().uuidString)")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: directory)
    }

    private func makeLibrary() -> TestLibrary { TestLibrary(directory: directory.appending(path: "Tests")) }

    private func teaDraft(takenIDs: Set<String>) -> TestDraft {
        var draft = TestDraft(new: .singleTarget, language: "en", takenIDs: takenIDs)
        draft.setName("Tea study", language: "en")
        for (index, (label, words)) in [("Tea", ["Assam", "Sencha"]), ("Good", ["Joy", "Love"]), ("Bad", ["Evil", "Hurt"])].enumerated() {
            draft.setLabel(label, category: index, language: "en")
            draft.setWords(words, category: index, language: "en")
        }
        return draft
    }

    func testTheTemplatesAreNotOfferedAsTests() {
        XCTAssertEqual(AppModel.bundledTests().map(\.id), ["gender-career", "flowers-insects", "gender-science"])
    }

    func testATestWrittenInTheAppIsKeptLikeAnImportedOne() throws {
        let library = makeLibrary()
        XCTAssertEqual(library.takenIDs, ["gender-career", "gender-science", "flowers-insects"])
        let draft = teaDraft(takenIDs: library.takenIDs)
        XCTAssertTrue(draft.isReady)

        let saved = try library.add(draft.fileData())
        XCTAssertEqual(saved.id, "tea-study")
        XCTAssertEqual(saved.sha256, TestImport.sha256(try draft.fileData()))
        XCTAssertTrue(library.takenIDs.contains("tea-study"))
        XCTAssertEqual(try Data(contentsOf: XCTUnwrap(library.fileURL(forTestID: "tea-study"))), try draft.fileData())

        // After a restart it is still there, and a second new test gets another id.
        let later = makeLibrary()
        XCTAssertEqual(later.definitions.map(\.id), ["tea-study"])
        XCTAssertEqual(teaDraft(takenIDs: later.takenIDs).definition.id, "tea-study-2")

        // Editing in place replaces the file and changes its fingerprint.
        var edit = TestDraft(editing: later.definitions[0])
        edit.setVersion("1.1.0")
        let edited = try later.add(edit.fileData())
        XCTAssertEqual(later.imported.count, 1)
        XCTAssertEqual(edited.definition.version, "1.1.0")
        XCTAssertNotEqual(edited.sha256, saved.sha256)
    }

    func testAStudyFileToShareCarriesTheTestAndTheSettings() throws {
        let definition = teaDraft(takenIDs: []).cleanDefinition
        let settings = StudySettings(showScoreToParticipant: false, pairingOrder: .referenceLast)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let file = try TestLibrary.writeStudyFile(for: definition, settings: settings, in: directory)
        XCTAssertEqual(file.lastPathComponent, "tea-study-study.json")

        let read = try TestImport.read(Data(contentsOf: file), reservedIDs: Set(TestDefinition.bundledIDs))
        XCTAssertEqual(read.definition, definition)
        XCTAssertEqual(read.study, settings)
    }

    func testEveryIssueHasWordsInBothLanguages() {
        var draft = TestDraft(new: .standard, language: "en", takenIDs: ["drinks"])
        draft.setLabel("Tea", category: 0, language: "en")
        draft.setWords(["Assam", "Assam", "Joy"], category: 0, language: "en")
        draft.setLabel("Good", category: 2, language: "en")
        draft.setWords(["Joy"], category: 2, language: "en")
        draft.setID("drinks")
        draft.setVersion("")
        draft.setText("", for: \.start, language: "en")

        let english = draft.issues.map { EditorStrings.english.text(for: $0, in: draft.definition) }
        XCTAssertEqual(english, [
            "The test has no name.",
            "Another test already has this identifier.",
            "The version is empty.",
            "Tea lists “Assam” twice.",
            "Target 2 has no label.",
            "Target 2 has no words.",
            "“Joy” is in both Tea and Good.",
            "Attribute 2 has no label.",
            "Attribute 2 has no words.",
            "The start or the continue button has no text.",
        ])
        let italian = draft.issues.map { EditorStrings.italian.text(for: $0, in: draft.definition) }
        XCTAssertEqual(italian[3], "Tea contiene «Assam» due volte.")
        XCTAssertEqual(italian[6], "«Joy» è sia in Tea sia in Good.")
        XCTAssertEqual(Set(italian).count, english.count)
        XCTAssertTrue(zip(english, italian).allSatisfy { $0 != $1 })

        // With more than one language, an issue says which one it is in.
        draft.addLanguage("it")
        XCTAssertTrue(draft.issues.map { EditorStrings.english.text(for: $0, in: draft.definition) }
            .contains("Target 2 has no words. (it)"))
    }

    func testResultTextsAreLabelledWithTheirScoreRange() {
        let thresholds = [0.15, 0.35, 0.65]
        XCTAssertEqual((0..<7).map { EditorStrings.scoreRange(band: $0, thresholds: thresholds) }, [
            "D ≥ 0.65", "0.35 … 0.65", "0.15 … 0.35", "−0.15 … 0.15", "−0.35 … −0.15", "−0.65 … −0.35", "D < −0.65",
        ])
        // The labels agree with the band a score falls in.
        XCTAssertEqual([0.7, 0.5, 0.2, 0, -0.2, -0.5, -0.7].map { DScore.band(for: $0, thresholds: thresholds) }, Array(0..<7))
    }

    func testCategoriesAreCalledByTheirRoleUntilTheyHaveALabel() {
        var draft = TestDraft(new: .singleTarget, language: "it")
        let strings = EditorStrings.italian
        XCTAssertEqual((0..<3).map { strings.name(ofCategory: $0, in: draft.definition, language: "it") },
                       ["Target", "Attributo 1", "Attributo 2"])
        draft.setLabel("Tè", category: 0, language: "it")
        XCTAssertEqual(strings.name(ofCategory: 0, in: draft.definition, language: "it"), "Tè")
        XCTAssertEqual(strings.role(ofCategory: 0, in: draft.definition), "Target")
    }
}


// MARK: - Pictures

@MainActor
final class PictureTests: XCTestCase {
    private var directory: URL!

    override func setUp() async throws {
        directory = FileManager.default.temporaryDirectory.appending(path: "iat-app-tests-\(UUID().uuidString)")
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: directory)
    }

    func testThePicturesOfTheExampleCanBeDrawn() throws {
        let test = try TestImport.read(try exampleFile("shapes-pictures.json")).definition
        for (name, picture) in try XCTUnwrap(test.pictures) {
            XCTAssertTrue(PictureDecoder.canShow(try XCTUnwrap(picture.bytes)), name)
        }
        // Decoded no larger than they are shown: the example's are 720 pixels a side.
        let small = PictureDecoder.images(of: test, side: 44, displayScale: 2)
        XCTAssertEqual(small.count, 10)
        XCTAssertTrue(small.values.allSatisfy { max($0.size.width, $0.size.height) <= 88 })
        let shown = PictureDecoder.images(of: test, side: 220, displayScale: 3)
        XCTAssertTrue(shown.values.allSatisfy { $0.size.width == 660 && $0.size.height == 660 }, "reduced to the screen")
        let large = PictureDecoder.images(of: test, side: 400, displayScale: 3)
        XCTAssertTrue(large.values.allSatisfy { $0.size.width == 720 && $0.size.height == 720 }, "never enlarged")
    }

    func testAFileThatOnlyStartsAsAPictureCannotBeDrawn() {
        let start = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
        XCTAssertFalse(PictureDecoder.canShow(start + Data(repeating: 0, count: 64)))
        XCTAssertFalse(PictureDecoder.canShow(Data()))
    }

    // MARK: A picked picture is made to fit

    /// A picture file of a type, drawn here. Noise stands for a photo: it
    /// does not shrink as a drawing does.
    private func pictureFile(type: String, width: Int, height: Int, noise: Bool, alpha: Bool,
                             properties: [CFString: Any] = [:]) throws -> Data {
        let info: CGImageAlphaInfo = alpha ? .premultipliedLast : .noneSkipLast
        let context = try XCTUnwrap(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                              space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: info.rawValue))
        if noise {
            let bytes = try XCTUnwrap(context.data).bindMemory(to: UInt8.self, capacity: context.bytesPerRow * height)
            var generator = SystemRandomNumberGenerator()
            for index in 0..<(context.bytesPerRow * height) {
                // Premultiplied: with full alpha every colour is allowed.
                bytes[index] = alpha && index % 4 == 3 ? 255 : UInt8.random(in: 0...(alpha ? 200 : 255), using: &generator)
            }
            if alpha { context.clear(CGRect(x: 0, y: 0, width: width / 4, height: height / 4)) }
        } else {
            if !alpha {
                context.setFillColor(UIColor.white.cgColor)
                context.fill(CGRect(x: 0, y: 0, width: width, height: height))
            }
            context.setFillColor(UIColor.systemTeal.cgColor)
            context.fillEllipse(in: CGRect(x: width / 8, y: height / 8, width: width * 3 / 4, height: height * 3 / 4))
        }
        let image = try XCTUnwrap(context.makeImage())
        let data = NSMutableData()
        let destination = try XCTUnwrap(CGImageDestinationCreateWithData(data, type as CFString, 1, nil))
        CGImageDestinationAddImage(destination, image, properties as CFDictionary)
        XCTAssertTrue(CGImageDestinationFinalize(destination))
        return data as Data
    }

    private func properties(of file: Data) throws -> [CFString: Any] {
        let source = try XCTUnwrap(CGImageSourceCreateWithData(file as CFData, nil))
        return try XCTUnwrap(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
    }

    func testAPhotoBecomesASmallUprightJPEGWithoutItsPlace() throws {
        // As a phone held upright writes it: lying on its side, with the turn and the place in the file.
        let photo = try pictureFile(type: "public.jpeg", width: 3000, height: 2000, noise: true, alpha: false, properties: [
            kCGImagePropertyOrientation: 6,
            kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 45.4, kCGImagePropertyGPSLatitudeRef: "N",
                                            kCGImagePropertyGPSLongitude: 9.2, kCGImagePropertyGPSLongitudeRef: "E"],
            kCGImagePropertyTIFFDictionary: [kCGImagePropertyTIFFModel: "A phone"],
        ])
        XCTAssertNotNil(try properties(of: photo)[kCGImagePropertyGPSDictionary], "the photo says where it was taken")
        XCTAssertGreaterThan(photo.count, TestDefinition.Picture.maxBytes)

        let file = try XCTUnwrap(PictureMaker.file(from: photo))
        XCTAssertEqual(TestDefinition.Picture.type(of: file), TestDefinition.Picture.jpeg)
        XCTAssertLessThanOrEqual(file.count, TestDefinition.Picture.maxBytes)
        let size = try XCTUnwrap(PictureMaker.pixelSize(of: file))
        XCTAssertEqual(size.width, 480)
        XCTAssertEqual(size.height, 720, "upright, 720 pixels on its longer side")
        let kept = try properties(of: file)
        XCTAssertNil(kept[kCGImagePropertyGPSDictionary], "the place is not kept")
        XCTAssertNil((kept[kCGImagePropertyTIFFDictionary] as? [CFString: Any])?[kCGImagePropertyTIFFModel], "nor the device")
        XCTAssertEqual(kept[kCGImagePropertyOrientation] as? Int ?? 1, 1)
        XCTAssertNil(TestDraft(new: .standard, language: "en").pictureRefusal(for: file))
        XCTAssertTrue(PictureDecoder.canShow(file))
    }

    func testADrawingStaysAPNGAndASmallPictureIsNotEnlarged() throws {
        let drawing = try pictureFile(type: "public.png", width: 1200, height: 1200, noise: false, alpha: false)
        let file = try XCTUnwrap(PictureMaker.file(from: drawing))
        XCTAssertEqual(TestDefinition.Picture.type(of: file), TestDefinition.Picture.png)
        XCTAssertEqual(try XCTUnwrap(PictureMaker.pixelSize(of: file)).width, 720)
        XCTAssertEqual(try XCTUnwrap(PictureMaker.pixelSize(of: file)).height, 720)

        let cutOut = try pictureFile(type: "public.png", width: 400, height: 300, noise: false, alpha: true)
        let small = try XCTUnwrap(PictureMaker.file(from: cutOut))
        XCTAssertEqual(TestDefinition.Picture.type(of: small), TestDefinition.Picture.png)
        XCTAssertEqual(try XCTUnwrap(PictureMaker.pixelSize(of: small)).width, 400)
        XCTAssertEqual(try XCTUnwrap(PictureMaker.pixelSize(of: small)).height, 300)
        XCTAssertEqual(try properties(of: small)[kCGImagePropertyHasAlpha] as? Bool, true, "what was see-through stays so")
    }

    func testAPhotoSavedAsAPNGOrInAnotherFormatBecomesAJPEG() throws {
        let asPNG = try pictureFile(type: "public.png", width: 1000, height: 800, noise: true, alpha: false)
        let fromPNG = try XCTUnwrap(PictureMaker.file(from: asPNG))
        XCTAssertEqual(TestDefinition.Picture.type(of: fromPNG), TestDefinition.Picture.jpeg)
        XCTAssertEqual(try XCTUnwrap(PictureMaker.pixelSize(of: fromPNG)).width, 720)

        let asTIFF = try pictureFile(type: "public.tiff", width: 300, height: 200, noise: true, alpha: false)
        XCTAssertNil(TestDefinition.Picture.type(of: asTIFF), "a test file takes no TIFF")
        let fromTIFF = try XCTUnwrap(PictureMaker.file(from: asTIFF))
        XCTAssertEqual(TestDefinition.Picture.type(of: fromTIFF), TestDefinition.Picture.jpeg)
        XCTAssertEqual(try XCTUnwrap(PictureMaker.pixelSize(of: fromTIFF)).width, 300)
    }

    func testAPictureThatIsStillTooHeavyIsMadeSmaller() throws {
        // See-through, so it cannot be a JPEG, and noise, so it hardly shrinks.
        let heavy = try pictureFile(type: "public.png", width: 1600, height: 1600, noise: true, alpha: true)
        let file = try XCTUnwrap(PictureMaker.file(from: heavy))
        XCTAssertEqual(TestDefinition.Picture.type(of: file), TestDefinition.Picture.png)
        XCTAssertLessThanOrEqual(file.count, TestDefinition.Picture.maxBytes)
        let size = try XCTUnwrap(PictureMaker.pixelSize(of: file))
        XCTAssertLessThan(size.width, 720)
        XCTAssertGreaterThanOrEqual(size.width, 300)
    }

    func testWhatIsNotAPictureGivesNoFile() {
        XCTAssertNil(PictureMaker.file(from: Data("{\"format\": \"open-tests/iat-definition\"}".utf8)))
        XCTAssertNil(PictureMaker.file(from: Data()))
        XCTAssertNil(PictureMaker.file(from: Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]) + Data(repeating: 0, count: 64)))
    }

    func testATestWithAPictureThatCannotBeDrawnIsNotImported() throws {
        var test = try TestImport.read(try exampleFile("shapes-pictures.json")).definition
        let start = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
        test.pictures?["ring"] = .init(type: "image/png", data: (start + Data(repeating: 0, count: 64)).base64EncodedString())
        let file = try test.fileData()
        // The package alone takes the file: the bytes follow the rules of the format.
        XCTAssertNoThrow(try TestImport.read(file))

        let library = TestLibrary(directory: directory.appending(path: "Tests"))
        XCTAssertThrowsError(try library.add(file)) { error in
            guard case let ImportError.invalid(problems)? = error as? ImportError else { return XCTFail("\(error)") }
            XCTAssertEqual(problems.map(\.code), [.unreadablePicture])
            XCTAssertEqual(problems.first?.picture, "ring")
        }
        XCTAssertTrue(library.definitions.isEmpty)
        XCTAssertNoThrow(try library.add(try exampleFile("shapes-pictures.json")))
        XCTAssertEqual(library.definitions.map(\.id), ["shapes-pictures"])
    }

    func testASessionHasItsPicturesReadyBeforeTheFirstBlock() throws {
        let test = try TestImport.read(try exampleFile("shapes-pictures.json")).definition
        let runner = TestRunner(definition: test, language: "it", pairingOrder: .random, participant: "Unit")
        XCTAssertEqual(Set(runner.pictures.keys), Set(try XCTUnwrap(test.pictures).keys))
        XCTAssertTrue(runner.isShowingInstructions)
        XCTAssertEqual(runner.spokenText(for: "star"), "Una stella a cinque punte")
        XCTAssertEqual(runner.spokenText(for: "Gioia"), "Gioia")

        let words = TestRunner(definition: try TestDefinition.bundled("gender-career"), language: "en",
                               pairingOrder: .random, participant: "Unit")
        XCTAssertTrue(words.pictures.isEmpty)
    }
}

/// The app's colours are those of the shared design tokens.
@MainActor
final class DesignTests: XCTestCase {
    private func parts(_ colour: UIColor, dark: Bool) -> [CGFloat] {
        let resolved = colour.resolvedColor(with: UITraitCollection(userInterfaceStyle: dark ? .dark : .light))
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        resolved.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return [red, green, blue, alpha]
    }

    /// The accent is a colour of the asset catalogue, where the system looks
    /// for it; it has to be the one the tokens name for the IAT.
    func testTheAccentOfTheCatalogueIsTheTokens() throws {
        let catalogue = try XCTUnwrap(UIColor(named: "AccentColor"))
        for dark in [false, true] {
            // The catalogue writes three decimals; half an eighth bit is the room.
            for (found, wanted) in zip(parts(catalogue, dark: dark), parts(Design.accent, dark: dark)) {
                XCTAssertEqual(found, wanted, accuracy: 0.002, dark ? "on a dark screen" : "on a light screen")
            }
        }
    }

    func testAColourOfTheTrialScreenIsTheSameOnADarkDevice() {
        let attribute = Design.instrument(.attribute)
        XCTAssertEqual(parts(attribute, dark: false), parts(attribute, dark: true))
    }

    func testAColourAroundTheTrialScreenFollowsTheDevice() {
        let text = Design.interface(.textSecondary)
        XCTAssertNotEqual(parts(text, dark: false), parts(text, dark: true))
    }
}
