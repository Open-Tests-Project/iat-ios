# Implicit Association Test (IAT) for iOS

[![Tests](https://github.com/Open-Tests-Project/iat-ios/actions/workflows/tests.yml/badge.svg)](https://github.com/Open-Tests-Project/iat-ios/actions/workflows/tests.yml)

A free and open-source iOS app that runs the **Gender–Career Implicit Association
Test** and computes the IAT score (D-score) with the improved scoring algorithm
of Greenwald, Nosek & Banaji (2003). It is available in English and Italian.

It is part of [Open-Tests-Project](https://github.com/Open-Tests-Project), an
open platform for running psychological tests for research, with iOS, Android
and web clients.

- **App Store:** "Implicit Association Test". Version 1.1 was submitted for review in December 2026.
- **Support page:** <https://open-tests-project.github.io/iat-ios/>
- **Privacy policy:** <https://open-tests-project.github.io/iat-ios/privacy.html>. The app collects no data and makes no network requests.

> The result is meant for education and self-reflection. It is not a diagnosis,
> and a single test is not an absolute measure of anyone's beliefs or behaviour.

## How the test works

Seven blocks, 180 trials in total. Words appear one at a time and the
participant sorts them into categories with a left and a right button. Blocks 3,
4, 6 and 7 pair the categories (for example *Male or Career* / *Female or
Family*, then the reverse). The D-score compares the reaction times between the
two pairings:

- a trial's latency runs from the display frame that shows the word to the
  touch-down on the correct button, so an error adds the time spent correcting it;
- trials over 10,000 ms are dropped;
- the test is marked invalid when more than 10% of the trials are faster than 300 ms;
- D is the mean of (M6 − M3) / SD(3 ∪ 6) and (M7 − M4) / SD(4 ∪ 7).

## Building

Requirements: Xcode 16.3 or later (tested with Xcode 27.3). On this branch the app runs on iOS 17 and later; the 1.x app on `master` runs on iOS 15.

```sh
open iat.xcodeproj        # scheme "iat"
```

From the command line:

```sh
xcodebuild -project iat.xcodeproj -scheme iat \
  -destination 'platform=iOS Simulator,name=iPhone 17' build
```

If `xcode-select` points at the Command Line Tools, prefix the commands with
`DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`.

## Tests

- **Unit tests** (`iatTests/`): D-score calculation, standard deviation, the 300 ms validity rule and the 10,000 ms filter, checked against values computed independently.
- **End-to-end tests** (`iatUITests/`): written in Gherkin and run with [CucumberSwift](https://cucumberswift.org/) on XCUITest. The feature files are in `iatUITests/Features/`:
  - `@smoke`: the app speaks the device language (English and Italian), and the info and licence pages work;
  - `@session @slow`: a complete 180-trial session in each language, ending with a valid D-score (about 9 minutes each).

```sh
scripts/ci-test.sh unit      # unit tests only
scripts/ci-test.sh smoke     # unit tests + @smoke scenarios (about 1 minute)
scripts/ci-test.sh full      # everything, including both full sessions (about 20 minutes)
```

The script picks the newest iPhone simulator (or the one in `SIMULATOR_ID`) and
writes the result bundle to `build/test-results/iat.xcresult`.

GitHub Actions runs the same script (`.github/workflows/tests.yml`): `smoke` on
every push to `master` or `swift-rewrite` and on every pull request, `full` every
Monday, and any mode on demand from the Actions tab.

## Repository layout

| Path | Contents |
|---|---|
| `iat/App/` | The SwiftUI app: start and info screens, the test (`TestRunner`, `TestFlowView`), the result |
| `iat/Research/` | Research mode: settings, saved sessions, CSV/JSON export |
| `iat/` | Info.plist, privacy manifest, assets |
| `IATCore/` | Swift package for the 2.0 rewrite: test definitions (JSON), session engine and D-score, with its own tests ([README](IATCore/README.md)) |
| `iatTests/` | Unit tests of the app (the scoring is tested in `IATCore`) |
| `iatUITests/` | Gherkin features and step definitions |
| `docs/` | GitHub Pages: support and privacy pages |
| `appstore/` | App Store text and screenshots |

## Contributing

Contributions are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md) and the
[Code of Conduct](CODE_OF_CONDUCT.md).

## Licence

The code is released under the [MIT License](LICENSE). The task instructions and
stimuli are adapted from Project Implicit's openly licensed materials (Apache-2.0).
See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for the origin of every
piece of bundled content. This app is not affiliated with Project Implicit or
Harvard University.

## References

- Greenwald, A. G., McGhee, D. E., & Schwartz, J. L. K. (1998). Measuring individual differences in implicit cognition: The Implicit Association Test. *JPSP, 74*(6), 1464–1480.
- Greenwald, A. G., Nosek, B. A., & Banaji, M. R. (2003). Understanding and using the Implicit Association Test: I. An improved scoring algorithm. *JPSP, 85*(2), 197–216.
