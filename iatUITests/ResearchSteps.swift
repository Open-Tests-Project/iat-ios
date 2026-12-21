//
//  ResearchSteps.swift
//  iatUITests
//
//  Steps for choosing the test and for research mode (Features/Research.feature).
//

import XCTest
import CucumberSwift

/// Registers the research steps. `app` gives the app launched by the scenario.
func setupResearchSteps(app: @escaping () -> XCUIApplication) {
    When("I choose the test {string}") { match, _ in
        let name = try match.first(\.string)
        app().buttons["testPicker"].firstMatch.tap()
        let choice = app().buttons[name].firstMatch
        XCTAssertTrue(choice.waitForExistence(timeout: 5), "the test menu does not offer: \(name)")
        choice.tap()
    }

    // The settings must survive a restart, so the app comes back without the reset.
    When("I restart the app") { _, _ in
        let app = app()
        app.terminate()
        app.launchArguments.removeAll { $0 == "-UITestReset" || $0 == "YES" }
        app.launch()
        XCTAssertTrue(app.buttons["startButton"].waitForExistence(timeout: 15), "start screen did not appear")
    }

    When("I open the settings") { _, _ in
        app().buttons["settings"].firstMatch.tap()
        XCTAssertTrue(app().switches["researchModeToggle"].waitForExistence(timeout: 5))
    }

    When("I turn on research mode") { _, _ in
        let toggle = app().switches["researchModeToggle"]
        XCTAssertEqual(toggle.value as? String, "0", "research mode should start off")
        // In a form the row is the switch element; the control itself is inside it.
        let control = toggle.switches.firstMatch
        (control.exists ? control : toggle).tap()
        XCTAssertTrue(reveal(app().switches["showScoreToggle"], in: app()), "research mode did not turn on")
    }

    When("I open the saved sessions") { _, _ in
        let link = app().buttons["savedSessionsLink"].firstMatch
        XCTAssertTrue(reveal(link, in: app()), "no link to the saved sessions")
        link.tap()
    }

    // The back button of the frontmost navigation bar. On iPad the settings are
    // a form sheet and the start screen's bar stays in the hierarchy behind it.
    When("I go back") { _, _ in
        let bars = app().navigationBars
        XCTAssertTrue(bars.firstMatch.waitForExistence(timeout: 5))
        bars.element(boundBy: bars.count - 1).buttons.element(boundBy: 0).tap()
    }

    When("I close the settings") { _, _ in
        app().buttons["settingsDone"].firstMatch.tap()
        XCTAssertTrue(app().buttons["startButton"].waitForExistence(timeout: 5))
    }

    When("I let the participant see the score") { _, _ in
        let toggle = app().switches["showScoreToggle"]
        XCTAssertTrue(reveal(toggle, in: app()))
        let control = toggle.switches.firstMatch
        (control.exists ? control : toggle).tap()
        XCTAssertEqual(toggle.value as? String, "1")
    }

    When("I open the saved session of {string}") { match, _ in
        savedSession(of: try match.first(\.string), in: app()).tap()
    }

    When("I export the saved sessions") { _, _ in
        app().buttons["exportSessions"].firstMatch.tap()
    }

    When("I delete all saved sessions") { _, _ in
        app().buttons["deleteAllSessions"].firstMatch.tap()
        let confirm = app().buttons["confirmDeleteAllSessions"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
    }

    // A row reads: participant, test, date and the D-score with three decimals.
    Then("the saved sessions list {string} for {string} with a D-score") { match, _ in
        let strings = try match.allParameters(\.string)
        let row = savedSession(of: strings[0], in: app())
        XCTAssertTrue(row.waitForExistence(timeout: 10), "no saved session of \(strings[0])")
        XCTAssertTrue(row.label.contains(strings[1]), "the session of \(strings[0]) is not for \(strings[1]): \(row.label)")
        XCTAssertNotNil(row.label.range(of: "-?[0-9]\\.[0-9]{3}$", options: .regularExpression),
                        "the session of \(strings[0]) has no D-score: \(row.label)")
    }

    Then("there is {int} saved session") { match, _ in
        let rows = app().buttons.matching(NSPredicate(format: "identifier == 'savedSession'"))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 10))
        XCTAssertEqual(rows.count, try match.first(\.int))
    }

    // The system share sheet, with the three exported files.
    Then("the share sheet offers the exported files") { _, _ in
        let sheet = app().otherElements["ActivityListView"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 15), "the share sheet did not open")
    }

    Then("I do not see the text {string}") { match, _ in
        XCTAssertFalse(app().staticTexts[try match.first(\.string)].exists)
    }

    Then("the start screen shows research mode") { _, _ in
        XCTAssertTrue(app().descendants(matching: .any)["researchBadge"].waitForExistence(timeout: 5))
    }

    Then("the start screen does not show research mode") { _, _ in
        XCTAssertFalse(app().descendants(matching: .any)["researchBadge"].exists)
    }
}

/// The row of a participant in the saved sessions list.
private func savedSession(of participant: String, in app: XCUIApplication) -> XCUIElement {
    app.buttons.matching(NSPredicate(format: "identifier == 'savedSession' AND label BEGINSWITH %@", participant)).firstMatch
}

/// Scrolls the settings form until `element` is on screen. A form only creates
/// the rows it shows, so at large text sizes the lower ones do not exist yet.
private func reveal(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
    if element.waitForExistence(timeout: 2), element.isHittable { return true }
    for _ in 0..<6 {
        app.swipeUp(velocity: .slow)
        if element.waitForExistence(timeout: 1), element.isHittable { return true }
    }
    return false
}
