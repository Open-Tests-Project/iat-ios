@screenshots @screens
Feature: Screenshots of every screen
  For the App Store and for checking layouts (sizes, languages, dark mode,
  text sizes): scripts/screenshots.sh runs this feature and exports the images.

  Scenario Outline: Every screen of a short session in <language>
    Given the app runs short sessions in <language>
    When I enter the participant name "Alex"
    And I take the screenshot "<code>-1-start"
    And I open the info page
    And I take the screenshot "<code>-5-info"
    And I go back
    And I start the test
    And I take the screenshot "<code>-2-instructions"
    And I play until the instructions of block 3
    And I continue
    And I wait for a word
    And I take the screenshot "<code>-3-trial"
    And I complete every block, correcting my mistakes
    And I take the screenshot "<code>-4-result"

    Examples:
      | language | code |
      | English  | en   |
      | Italian  | it   |

  Scenario Outline: Research mode in <language>
    Given the app runs short sessions in <language>
    When I open the settings
    And I turn on research mode
    And I take the screenshot "<code>-6-research"
    And I close the settings
    And I enter the participant name "P01"
    And I start the test
    And I complete every block, correcting my mistakes
    And I close the results
    And I open the settings
    And I open the saved sessions
    And I take the screenshot "<code>-7-sessions"
    And I open the page of the export and choose only some days
    And I take the screenshot "<code>-9-export"

    Examples:
      | language | code |
      | English  | en   |
      | Italian  | it   |

  Scenario Outline: A test of one's own in <language>
    Given the app runs short sessions in <language>
    When I open the settings
    And I start a new standard test
    And I name the test "<name>"
    And I take the screenshot "<code>-8-editor"

    Examples:
      | language | code | name    |
      | English  | en   | Drinks  |
      | Italian  | it   | Bevande |
