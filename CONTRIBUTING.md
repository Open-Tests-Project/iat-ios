# Contributing

Thanks for your interest in improving the IAT app. Bug reports, translations,
new tests, accessibility fixes and code are all welcome.

## Ground rules

- By contributing, you agree that your contribution is released under the
  [MIT License](LICENSE), the licence of this repository.
- Follow the [Code of Conduct](CODE_OF_CONDUCT.md).
- Only add content (stimuli, images, texts, sounds) that you have the right to
  share under an open licence, and record its origin in
  [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
- Scoring changes affect research results. Any change to the D-score calculation
  or to trial timing must come with unit tests, with expected values computed
  independently (for example in Python or R), and a reference to the method.

## Workflow

1. Open an issue describing the bug or the proposal, so it can be discussed before a large change.
2. Fork the repository and create a branch from `master`.
3. Make your change and add or update tests:
   - unit tests in `iatTests/` for logic and scoring;
   - Gherkin scenarios in `iatUITests/Features/` for user-visible behaviour.
4. Run the tests (see the README). At least the unit tests and the `@smoke` scenarios must pass.
5. Open a pull request that explains what changed and why.

## Translations

The texts and stimuli of each test, per language, are in its definition in
`IATCore/Sources/IATCore/Definitions/`; the app's own text (info page, buttons)
is in `iat/App/AppStrings.swift`, and the research screens' text in
`iat/Research/ResearchStrings.swift`. A new language needs all three, plus a
Gherkin example row in `iatUITests/Features/StartAndInfo.feature`.

## Reporting a problem

Open an issue on GitHub, or write to zsimolabs@gmail.com.
