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
        XCTAssertTrue(app().switches["showScoreToggle"].waitForExistence(timeout: 5), "research mode did not turn on")
    }

    When("I open the saved sessions") { _, _ in
        app().buttons["savedSessionsLink"].firstMatch.tap()
    }

    When("I go back") { _, _ in
        app().navigationBars.buttons.element(boundBy: 0).tap()
    }

    When("I close the settings") { _, _ in
        app().buttons["settingsDone"].firstMatch.tap()
        XCTAssertTrue(app().buttons["startButton"].waitForExistence(timeout: 5))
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
