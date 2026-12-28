@gallery @screens
Feature: A gallery of the other screens
  Not a test of behaviour: with Screenshots.feature it keeps a picture of
  every screen of the app, to look at after a change and to show to a
  designer. The App Store's pictures are those of Screenshots.feature alone.
  Run both with: GALLERY=1 scripts/screenshots.sh <simulator-udid> <output-dir>

  Scenario: A mistake in a trial
    Given the app runs short sessions in English
    When I enter the participant name "Alex"
    And I start the test
    And I continue
    And I answer until a mistake is shown
    And I take the screenshot "en-10-trial-mistake"

  Scenario: Research mode from the settings to a saved session
    Given the app runs short sessions in English
    When I open the settings
    And I take the screenshot "en-11-settings"
    And I turn on research mode
    And I let the participant see the score
    And I set the time point to "before"
    And I close the settings
    And I enter the participant name "P01"
    And I take the screenshot "en-12-start-research"
    And I start the test
    And I complete every block, correcting my mistakes
    And I take the screenshot "en-13-result-research"
    And I close the results
    And I open the settings
    And I open the saved sessions
    And I open the saved session of "P01"
    And I take the screenshot "en-14-session"
    And I go back
    And I open the page of the export and choose only some days
    And I take the screenshot "en-33-export"

  Scenario: A test with pictures
    Given the app runs short sessions in English with the file "shapes-pictures.json" to import
    When I open the settings
    And I import the test file
    Then I see an alert titled "Test imported"
    When I take the screenshot "en-15-import-done"
    And I dismiss the alert
    And I close the settings
    And I enter the participant name "Alex"
    And I start the test
    And I take the screenshot "en-16-instructions-pictures"
    And I continue
    Then a picture is shown
    When I take the screenshot "en-17-trial-picture"
    And I complete every block, correcting my mistakes
    And I close the results
    And I open the settings
    And I open the imported test "Round – Angular shapes IAT (pictures)"
    And I take the screenshot "en-18-test-page"

  Scenario: A file that is refused
    Given the app runs short sessions in English with the file "test-with-mistakes.json" to import
    When I open the settings
    And I import the test file
    Then I see an alert titled "This file can't be used"
    When I take the screenshot "en-19-import-refused"

  Scenario: A study file
    Given the app runs short sessions in English with the file "coffee-tea-study.json" to import
    When I open the settings
    And I import the test file
    Then I see an alert titled "Apply the study's settings?"
    When I take the screenshot "en-20-study-question"

  Scenario: The editor
    Given the app runs short sessions in English
    When I open the settings
    And I start a new standard test
    And I take the screenshot "en-21-editor-new"
    And I name the test "Drinks"
    And I open "Languages" in the editor
    And I take the screenshot "en-22-editor-languages"
    And I go back
    And I fill category 1 with the label "Tea" and the words "Assam, Joy"
    And I fill category 2 with the label "Coffee" and the words "Latte, Mocha"
    And I fill category 3 with the label "Good" and the words "Joy, Love"
    And I open "Result" in the editor
    And I take the screenshot "en-23-editor-result"
    And I go back
    Then the editor lists the problem "“Joy” is in both Tea and Good."
    When I take the screenshot "en-24-editor-problems"

  Scenario: A Single-Target IAT
    Given the app runs short sessions in English
    When I open the settings
    And I start a new single-target test
    And I name the test "Tea study"
    And I fill category 1 with the label "Tea" and the words "Assam, Sencha, Matcha"
    And I fill category 2 with the label "Good" and the words "Joy, Love"
    And I fill category 3 with the label "Bad" and the words "Evil, Hurt"
    Then the editor says the test can be saved
    When I take the screenshot "en-25-editor-ready"
    And I save the test
    And I close the settings
    And I enter the participant name "Alex"
    And I start the test
    And I play until the instructions of block 2
    And I continue
    And I wait for a word
    And I take the screenshot "en-26-trial-single-target"

  Scenario: Answers from a keyboard
    Given the app runs short sessions in English with a keyboard
    When I open the settings
    And I turn on research mode
    And I choose to take the answers from the keyboard
    And I take the screenshot "en-30-settings-keyboard"
    And I close the settings
    Then the start screen says that the keyboard answers
    When I enter the participant name "P05"
    And I take the screenshot "en-27-start-keyboard"
    And I start the test
    And I take the screenshot "en-28-instructions-keyboard"
    And I continue
    And I wait for a word
    And I take the screenshot "en-29-trial-keyboard"

  Scenario: Pictures in the editor
    Given the app runs short sessions in English with the file "shapes-pictures.json" to import
    When I open the settings
    And I import the test file
    And I dismiss the alert
    And I start a copy of "Round – Angular shapes IAT (pictures)"
    And I open category 1 and label it "Round"
    And I take the screenshot "en-31-editor-category-pictures"
    And I open the picture "cloud"
    And I take the screenshot "en-32-editor-picture"
