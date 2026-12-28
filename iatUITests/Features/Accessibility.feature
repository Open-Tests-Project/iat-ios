@smoke @accessibility @screens
Feature: Accessibility
  The screens around the test work with VoiceOver, larger text and enough
  contrast: Xcode's accessibility audit finds no issue on them.

  Scenario: The start, info, instructions and result screens pass the accessibility audit
    Given the app runs short sessions in English
    Then the screen passes the accessibility audit
    When I open the info page
    Then the screen passes the accessibility audit
    When I go back
    And I start the test
    Then the screen passes the accessibility audit
    When I complete every block, correcting my mistakes
    Then the screen passes the accessibility audit
