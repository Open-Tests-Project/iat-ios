//
//  StepDefinitions.swift
//  iatUITests
//
//  CucumberSwift step definitions for the .feature files in Features/.
//  https://cucumberswift.org
//

import XCTest
import CucumberSwift

/// Marks this test bundle, so CucumberSwift can find the Features folder in it.
final class IATFeatures: XCTestCase {}

extension Cucumber: @retroactive StepImplementation {
    public var bundle: Bundle { Bundle(for: IATFeatures.self) }

    /// A full session takes several minutes; give long steps room.
    public var asyncStepTimeout: TimeInterval { 30 * 60 }

    public func setupSteps() {
        // setupSteps() runs while the test bundle loads, before XCUIApplication can be
        // created, so the app is created by the launch step of each scenario.
        var launchedApp: XCUIApplication?
        var app: XCUIApplication {
            guard let launchedApp else { fatalError("Start the scenario with: Given the app is launched in <language>") }
            return launchedApp
        }
        var trials = 0

        // Device languages as iOS reports them (language plus region).
        let languages = ["English": "en-US", "Italian": "it-IT"]

        func resultText(_ fragment: String) -> XCUIElement {
            app.descendants(matching: .any)["resultPage"].staticTexts
                .containing(NSPredicate(format: "label CONTAINS %@", fragment)).firstMatch
        }

        BeforeScenario { _ in
            trials = 0
        }

        setupResearchSteps { app }

        AfterScenario { _ in
            guard let app = launchedApp else { return }
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.lifetime = .keepAlways
            XCTContext.runActivity(named: "Final screen") { $0.add(shot) }
            app.terminate()
            launchedApp = nil
        }

        // MARK: Given

        func launch(in name: String, extraArguments: [String] = [], environment: [String: String] = [:]) {
            guard let code = languages[name] else {
                return XCTFail("Unknown language \(name); add it to `languages` in StepDefinitions.swift")
            }
            let app = XCUIApplication()
            launchedApp = app
            let region = code.replacingOccurrences(of: "-", with: "_")
            app.launchArguments += ["-AppleLanguages", "(\(code))", "-AppleLocale", region]
            // Every scenario starts from a clean app: default test, research mode off, no saved sessions.
            app.launchArguments += ["-UITestReset", "YES"]
            app.launchArguments += extraArguments
            app.launchEnvironment.merge(environment) { $1 }
            // On iOS 18 the test tool itself crashes the app now and then, while it
            // reads a line of the system's log (27 December 2026). Without the log
            // there is nothing to read.
            if #unavailable(iOS 26) { app.launchEnvironment["OS_ACTIVITY_MODE"] = "disable" }
            app.launch()
            XCTAssertTrue(app.buttons["startButton"].waitForExistence(timeout: 15), "start screen did not appear")
        }

        Given("the app is launched in {word}") { match, _ in
            launch(in: try match.first(\.word))
        }

        // A session of 22 trials instead of 180: every block shows each category once.
        Given("the app runs short sessions in {word}") { match, _ in
            launch(in: try match.first(\.word), extraArguments: ["-UITestShortSession", "YES"])
        }

        // The largest of the accessibility text sizes, for this launch only.
        Given("the app runs short sessions in {word} at the largest text size") { match, _ in
            launch(in: try match.first(\.word),
                   extraArguments: ["-UITestShortSession", "YES",
                                    "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        }

        // The app takes a keyboard to be connected; the scenario types the keys.
        Given("the app runs short sessions in {word} with a keyboard") { match, _ in
            launch(in: try match.first(\.word), extraArguments: ["-UITestShortSession", "YES", "-UITestKeyboard", "YES"])
        }

        // "Import a test" in the settings then takes this file, without the system's file picker.
        Given("the app runs short sessions in {word} with the file {string} to import") { match, _ in
            launch(in: try match.first(\.word), extraArguments: ["-UITestShortSession", "YES"],
                   environment: ["UITEST_IMPORT_FILE": try testFile(try match.first(\.string)).base64EncodedString()])
        }

        // "Add pictures from Files" in the editor then takes this picture,
        // drawn here larger than a test keeps one, without the system's file picker.
        Given("the app runs short sessions in {word} with a picture to add") { match, _ in
            let size = CGSize(width: 900, height: 600)
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            format.opaque = true
            let picture = UIGraphicsImageRenderer(size: size, format: format).pngData { context in
                UIColor.white.setFill()
                context.fill(CGRect(origin: .zero, size: size))
                UIColor.systemRed.setFill()
                context.cgContext.fillEllipse(in: CGRect(x: 250, y: 100, width: 400, height: 400))
            }
            launch(in: try match.first(\.word), extraArguments: ["-UITestShortSession", "YES"],
                   environment: ["UITEST_PICTURE_FILE": picture.base64EncodedString()])
        }

        // MARK: When

        When("I open the info page") { _, _ in
            app.buttons["info"].firstMatch.tap()
            XCTAssertTrue(app.descendants(matching: .any)["infoPage"].waitForExistence(timeout: 10))
        }

        When("I open the licence") { _, _ in
            app.buttons["eula"].firstMatch.tap()
        }

        When("I close the alert") { _, _ in
            app.alerts.firstMatch.buttons["OK"].tap()
        }

        When("I enter the participant name {string}") { match, _ in
            let name = try match.first(\.string)
            let field = app.textFields["participantName"]
            XCTAssertTrue(field.waitForExistence(timeout: 10))
            // The start screen keeps the code of the session before: it goes first.
            let before = (field.value as? String) ?? ""
            let kept = before == (field.placeholderValue ?? "") ? "" : before
            field.tap()   // the cursor goes to the end of what is there
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: kept.count) + name + "\n") // Return dismisses the keyboard
        }

        When("I start the test") { _, _ in
            XCTAssertTrue(app.buttons["startButton"].waitForExistence(timeout: 10), "no start button")
            app.buttons["startButton"].tap()
        }

        When("I close the results") { _, _ in
            let done = app.buttons["doneButton"].firstMatch
            XCTAssertTrue(done.waitForExistence(timeout: 10))
            done.tap()
        }

        // Answers every trial without knowing the categories: tap left, and if the
        // red X appears (wrong side) tap right, which is how the app asks for a correction.
        /// Answers trials without knowing the categories: tap left, and if the red X
        /// appears (wrong side) tap right, which is how the app asks for a correction.
        /// Goes on through the instructions until `done` is true.
        func play(until done: () -> Bool) {
            // A word is a text and a picture an image; either is the stimulus.
            let stimulus = app.descendants(matching: .any).matching(identifier: "stimulus").firstMatch
            let errorX = app.images["errorX"]
            let left = app.buttons["leftButton"]
            let right = app.buttons["rightButton"]
            let continueButton = app.buttons["continueButton"]

            let deadline = Date().addingTimeInterval(25 * 60)
            while !done() {
                guard Date() < deadline else {
                    return XCTFail("session did not get there in time (after \(trials) trials)")
                }
                if continueButton.exists && continueButton.isHittable {
                    continueButton.tap()
                    continue
                }
                guard stimulus.waitForExistence(timeout: 1) else { continue }
                // Stay above the app's 300 ms "too fast" threshold, like a person would.
                Thread.sleep(forTimeInterval: 0.35)
                left.tap()
                if errorX.waitForExistence(timeout: 0.4) {
                    right.tap()
                }
                trials += 1
            }
        }

        When("I complete every block, correcting my mistakes") { _, _ in
            let result = app.descendants(matching: .any)["resultPage"]
            play { result.exists }
        }

        // The same with the keys: E for the left, I for the right, the space bar to go on.
        When("I complete every block with the keyboard, correcting my mistakes") { _, _ in
            let result = app.descendants(matching: .any)["resultPage"]
            let stimulus = app.staticTexts["stimulus"]
            let errorX = app.images["errorX"]
            let instructions = app.buttons["continueButton"]
            let deadline = Date().addingTimeInterval(10 * 60)
            while !result.exists {
                guard Date() < deadline else {
                    return XCTFail("session did not get there in time (after \(trials) trials)")
                }
                if instructions.exists {
                    app.typeKey(.space, modifierFlags: [])
                    continue
                }
                guard stimulus.waitForExistence(timeout: 1) else { continue }
                Thread.sleep(forTimeInterval: 0.35)
                app.typeKey("e", modifierFlags: [])
                if errorX.waitForExistence(timeout: 0.4) {
                    app.typeKey("i", modifierFlags: [])
                }
                trials += 1
            }
        }

        // For a picture of the red X: the left answer until it is the wrong one.
        When("I answer until a mistake is shown") { _, _ in
            let stimulus = app.descendants(matching: .any).matching(identifier: "stimulus").firstMatch
            let errorX = app.images["errorX"]
            for _ in 0..<12 {
                guard stimulus.waitForExistence(timeout: 2) else { break }
                Thread.sleep(forTimeInterval: 0.35)
                app.buttons["leftButton"].tap()
                if errorX.waitForExistence(timeout: 0.4) { return }
                trials += 1
            }
            XCTFail("no mistake was shown")
        }

        When("I tap where the left button would be") { _, _ in
            let hint = app.descendants(matching: .any)["leftKey"].firstMatch
            XCTAssertTrue(hint.waitForExistence(timeout: 5), "no key hint on the left")
            hint.tap()
        }

        Then("the word is still there and no mistake is shown") { _, _ in
            XCTAssertTrue(app.staticTexts["stimulus"].exists)
            XCTAssertFalse(app.images["errorX"].waitForExistence(timeout: 0.6))
        }

        When("I play until the instructions of block {int}") { match, _ in
            let block = try match.first(\.int)
            let progress = app.staticTexts["blockProgress"]
            let continueButton = app.buttons["continueButton"]
            play { continueButton.exists && progress.exists && progress.label.hasPrefix("\(block)/") }
        }

        When("I continue") { _, _ in
            app.buttons["continueButton"].tap()
        }

        Then("a picture is shown") { _, _ in
            XCTAssertTrue(app.images["stimulus"].waitForExistence(timeout: 5), "no picture appeared")
        }

        When("I wait for a word") { _, _ in
            XCTAssertTrue(app.staticTexts["stimulus"].waitForExistence(timeout: 5), "no word appeared")
        }

        // Screenshots for the App Store and for checking layouts; export them from
        // the result bundle (see scripts/screenshots.sh).
        When("I take the screenshot {string}") { match, _ in
            let name = try match.first(\.string)
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = name
            shot.lifetime = .keepAlways
            XCTContext.runActivity(named: "Screenshot \(name)") { $0.add(shot) }
        }

        // MARK: Then

        /// Runs Xcode's accessibility audit, and fails once with the list of all it found.
        func audit(_ checks: XCUIAccessibilityAuditType) throws {
            var issues: [String] = []
            // Contrast on its own and first. For the other checks the audit makes the
            // texts larger and smaller, and it now and then judged the contrast while
            // the screen was still changing: the category names and a button failed on
            // iOS 26, though the same screen had passed before (28 December 2026).
            for part in [XCUIAccessibilityAuditType.contrast, checks.subtracting(.contrast)] {
                try app.performAccessibilityAudit(for: part) { issue in
                    // The D-score is a number, which VoiceOver reads well ("minus zero point two…").
                    if issue.auditType == .sufficientElementDescription,
                       issue.element?.identifier == "dScore" { return true }
                    issues.append("\(issue.auditType): \(issue.compactDescription) — \(issue.element?.debugDescription.prefix(120) ?? "no element: \(issue.detailedDescription)")")
                    return true
                }
            }
            XCTAssertTrue(issues.isEmpty, "accessibility issues:\n" + issues.joined(separator: "\n"))
        }

        Then("the screen passes the accessibility audit") { _, _ in
            try audit(.all)
        }

        // During the trials the text grows with the text size only up to a
        // point, so that the labels, the word and the buttons always fit
        // without scrolling. The audit reports that for every text; the rest
        // of what it checks is asked here.
        Then("the trial screen passes the accessibility audit") { _, _ in
            try audit(.all.subtracting(.dynamicType))
        }

        Then("I see the text {string}") { match, _ in
            let text = try match.first(\.string)
            XCTAssertTrue(app.staticTexts[text].waitForExistence(timeout: 10), "text not shown: \(text)")
        }

        Then("I see the {string} button") { match, _ in
            let title = try match.first(\.string)
            XCTAssertEqual(app.buttons["startButton"].label, title)
        }

        Then("the info page says {string}") { match, _ in
            let text = try match.first(\.string)
            let found = app.descendants(matching: .any)["infoPage"].staticTexts
                .containing(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
            XCTAssertTrue(found.waitForExistence(timeout: 10), "info page does not contain: \(text)")
        }

        // The line that says whose app this is: at the end of the page, just
        // above the app's version, and nowhere on the start screen.
        Then("the info page ends with the line {string} above the app's version") { match, _ in
            let text = try match.first(\.string)
            let line = app.descendants(matching: .any)["partOfProject"].firstMatch
            XCTAssertTrue(line.waitForExistence(timeout: 10), "no line of the project on the info page")
            XCTAssertEqual(line.label, text)
            let version = app.descendants(matching: .any)["appVersion"].firstMatch
            XCTAssertTrue(version.exists, "no version on the info page")
            XCTAssertLessThanOrEqual(line.frame.maxY, version.frame.minY, "the line is not above the version")
            XCTAssertLessThan(version.frame.minY - line.frame.maxY, 40, "something stands between the line and the version")
        }

        Then("I see an alert titled {string}") { match, _ in
            let title = try match.first(\.string)
            XCTAssertTrue(app.alerts[title].waitForExistence(timeout: 5))
        }

        Then("no alert is shown") { _, _ in
            XCTAssertFalse(app.alerts.firstMatch.waitForExistence(timeout: 1))
        }

        Then("I have answered {int} trials") { match, _ in
            XCTAssertEqual(trials, try match.first(\.int))
        }

        Then("the result page shows {string}") { match, _ in
            let text = try match.first(\.string)
            XCTAssertTrue(resultText(text).waitForExistence(timeout: 15), "result page does not show: \(text)")
        }

        Then("the result page shows the score scale from {string} to {string}") { match, _ in
            let ends = try match.allParameters(\.string)
            let scale = app.descendants(matching: .any)["scoreScale"]
            XCTAssertTrue(scale.waitForExistence(timeout: 15), "no score scale")
            XCTAssertTrue(scale.label.contains(ends[0]) && scale.label.contains(ends[1]),
                          "scale label: \(scale.label)")
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = "Result"
            shot.lifetime = .keepAlways
            XCTContext.runActivity(named: "Result screen") { $0.add(shot) }
        }

        Then("the result page does not show {string}") { match, _ in
            XCTAssertFalse(resultText(try match.first(\.string)).exists)
        }

        Then("the result page shows a D-score with {int} decimals") { match, _ in
            let decimals = try match.first(\.int)
            let pattern = "^ *-?[0-9]+\\.[0-9]{\(decimals)} *$"
            let score = app.descendants(matching: .any)["resultPage"].staticTexts
                .matching(NSPredicate(format: "label MATCHES %@", pattern)).firstMatch
            XCTAssertTrue(score.waitForExistence(timeout: 15), "no D-score with \(decimals) decimals")
        }
    }
}
