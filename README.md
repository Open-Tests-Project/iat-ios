# Implicit Association Test (IAT) for iOS

[![Tests](https://github.com/Open-Tests-Project/iat-ios/actions/workflows/tests.yml/badge.svg?event=push)](https://github.com/Open-Tests-Project/iat-ios/actions/workflows/tests.yml)
[![Quality gate status](https://sonarcloud.io/api/project_badges/measure?project=Open-Tests-Project_iat-ios&metric=alert_status)](https://sonarcloud.io/summary/new_code?id=Open-Tests-Project_iat-ios)
[![Coverage](https://sonarcloud.io/api/project_badges/measure?project=Open-Tests-Project_iat-ios&metric=coverage)](https://sonarcloud.io/summary/new_code?id=Open-Tests-Project_iat-ios)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

A free and open-source iOS app that runs **Implicit Association Tests** and
computes the IAT score (D-score) with the improved scoring algorithm of
Greenwald, Nosek & Banaji (2003). It comes with three tests (Gender–Career,
Gender–Science and Flowers–Insects), in English and Italian, and has a
**research mode** that saves every session with its trial-level data for export.

It is part of [Open-Tests-Project](https://github.com/Open-Tests-Project), an
open platform for running psychological tests for research, with iOS, Android
and web clients.

- **App Store:** "Implicit Association Test". Version 2.1.1 was submitted for review on 29 December 2026.
- **Releases:** <https://github.com/Open-Tests-Project/iat-ios/releases>: what each version brings and the commit it was built from, made from the files in [`releases/`](releases/).
- **Support page:** <https://open-tests-project.github.io/iat-ios/>
- **For researchers:** <https://open-tests-project.github.io/iat-ios/researchers.html>: what is recorded, how the score is computed, what has been verified and what has not, and how to cite the app.
- **Privacy policy:** <https://open-tests-project.github.io/iat-ios/privacy.html>. The app sends no data anywhere and makes no network requests.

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

## Research mode

Research mode is for running a study. It is off until someone turns it on in
the settings (the gear on the start screen). While it is on:

- every finished session is saved on the device: participant code, test,
  language, side assignment, each trial with its word, onset, latency to the
  first response, latency to the correct response and errors, the score, and
  the device model, iOS version, display refresh rate and app version;
- the researcher chooses whether the participant sees the score at the end or
  a neutral thank-you screen;
- the researcher can fix which pairing the first combined blocks show (for
  example *Male + Career first*), to balance it across participants, or leave
  it random. The app can also take it **from the
  participant code**: a participant then has the same order in every
  session, and codes that end in a number take turns (an odd last digit puts
  the reference pairing first), so a sample numbered one after the other is
  balanced without a list to keep. A code that does not end in a digit is
  decided by a hash of the code, which over a sample comes close to half and
  half and promises no more; with no code the order is drawn. The rule is in
  the shared description of the test, with 27 codes every app must agree on;
- the researcher can label the **time point** of the next sessions
  ("before", "after", "2"); the label is saved with each session until it is
  changed;
- the researcher can take the answers from a **hardware keyboard** in place of
  the touch screen: the E key for the left and the I key for the right, the
  space bar to leave the instructions. The buttons on the screen then do not
  answer, a session does not start without a keyboard connected, and each
  session says which of the two it was answered with. A key is known by its
  place on the keyboard, whatever layout is chosen. The time of an answer is
  the system's time stamp of the key going down; the delay the keyboard adds
  before that is not measured;
- **Saved sessions** lists the sessions and exports them through the share
  sheet as one zip (`iat-export-….zip`): all of them, or those of some tests,
  some time points and some days. The zip holds `iat-trials-….csv` (one row
  per trial), `iat-sessions-….csv` (one row per session),
  `iat-sessions-….json` (everything), `iat-codebook-….csv`, which describes
  every column of the two CSV files, and a first file that says what the
  export holds, so that a part is never taken for the whole;
- for reporting **reliability**, each session's row carries the D of its
  odd-numbered and of its even-numbered trials and the ratio of each pair of
  blocks, with the share of trials with an error and the mean latency. From
  ten scored sessions of a test on, the list of saved sessions shows their
  split-half reliability.

**The measurement version.** Every saved session names
the app's version, which changes for many reasons that leave the measurement
alone. So it also names a second number, `environment.measurementVersion`,
in the sessions table `measurement_version`: it is raised only when a change
touches what is measured (the timing, what is shown during a trial and
where, the procedure, how an answer is taken), so sessions of this app with
one number were measured in the same way. A session saved before has none.
The number is this app's own: the same number in the Android app says
nothing about this one. [`measurement.json`](measurement.json) names the
files that measure, each with its SHA-256, and has the log of the numbers;
the shared repository's README has the rule.

```sh
python3 scripts/measurement.py check                           # the measuring files are the ones recorded
python3 scripts/measurement.py update                          # one changed, and what is measured did not
python3 scripts/measurement.py update --raise "What changed."  # it did: the next number, in the code and in the log
```

`scripts/ci-test.sh` runs the check first, and stops when a measuring file
was changed without one of the two answers. The files that measure are the
session and its plan in `IATCore`, with the design tokens, and in the app
the runner of a session, its screen, the two answer buttons, the keys, the
decoding of pictures and the colours and sizes the screen is drawn with. Not
among them: the scoring, which a session carries with it and which can be
worked out again; what saves and exports a session; the settings and the
editor; the test files, which have their own version.

Outside research mode the app saves nothing. Nothing is ever sent by the app
itself: the files leave the device only through the share sheet. The columns
and the JSON format are described in the [IATCore README](IATCore/README.md#research-data-open-testsiat-session-version-1).

## Your own tests

A researcher can give the app their own IAT without changing the app: other
categories, other words, another language. There are two ways: write the test
in the app, or import a file.

### Writing a test in the app

In the settings, **New test…** starts a test from a blank one (a standard IAT
with two targets, or a Single-Target IAT with one) or from a copy of any test
on the device.

- You fill in the name, the categories with their labels and words (a list can
  be pasted, one word per line or separated by commas), and, if you want, any
  text the participant reads. Everything else is filled in for you: the
  instructions, and the result texts, which are written from your category
  names until you edit them.
- A category can show **pictures** as well as words, or in their place: add
  them from Photos or from Files, as many at a time as you like. Each picture
  is made to fit a test file: at most 720 pixels on its longer side, upright,
  and without what a camera writes into a photo (where and when it was taken,
  and with what). A drawing stays a PNG and a photo becomes a JPEG. Give each
  picture a name, which is what the data files show for it, and say what it
  shows, which is what VoiceOver reads in its place. The pictures of one test
  may weigh 6 MB together, which is some forty photos.
- The editor lists what is still missing or wrong, and saves only a test that
  works. **Try it** runs a short session, one trial per category in each
  block, without saving anything.
- The blocks and the scoring rules come from the kind of test and are not
  edited in the app. For anything else, edit the file and import it.
- A test can have several languages; a new one starts as a copy to translate.
- A saved test is a file like an imported one. Its page in the settings lets
  you edit it, share the file, or share it as a study file together with this
  device's research settings.

The identifier is written in every saved session, together with the file's
fingerprint. Change the version when you change a test you have already
collected data with.

### Importing a file

1. Copy [`examples/coffee-tea.json`](examples/coffee-tea.json) and edit it:
   the `id` and `name`, the two target and two attribute categories with their
   words, and the texts the participant reads. The fields are described in the
   [IATCore README](IATCore/README.md#test-definition-format-open-testsiat-definition-versions-1-and-2).
2. Put the file where the device can reach it (AirDrop, iCloud Drive, email).
3. In the app, open the settings and choose **Import a test…**.

The app checks the file and lists what is wrong with it, in words: a missing
text, a word in two categories, a block whose trials cannot be split evenly.
A file with mistakes changes nothing. An imported test appears in the test
picker with the built-in ones; its page in the settings shows what it contains
and lets you remove it.

A test with a single target category is a **Single-Target IAT**: one category
sorted with good words, then with bad words, for topics without a natural
opposite. [`examples/coffee-single-target.json`](examples/coffee-single-target.json)
is one to start from; it follows the procedure of Bar-Anan & Nosek (2014), as
[the IATCore README](IATCore/README.md#single-target-tests) explains.

A test can show **pictures** as well as words. The pictures are inside the
test file, so there is still one file to pass around; it may be up to 10 MB,
and a picture up to 1 MB. [`examples/shapes-pictures.json`](examples/shapes-pictures.json)
is one to look at, and [the IATCore README](IATCore/README.md#pictures) says
how a file holds them. The editor in the app adds and removes them (see
above). Versions of the app up to 2.0 do not read a test with pictures.

A **study file** ([`examples/coffee-tea-study.json`](examples/coffee-tea-study.json))
wraps a test with the study's research settings: whether the participant sees
the score, and which pairing comes first. Importing it offers to apply them
and turn research mode on, so every device of a lab is set up the same way
from one file.

Every saved session records the SHA-256 of the file its test came from (what
`shasum -a 256 your-test.json` prints), so the data can be traced to the exact
file, also when two files share an id and version.

You are responsible for what your test says and shows: the feedback texts are
yours, and a single IAT score is not a diagnosis of anyone. Use only words,
pictures and texts you have the right to use, and no picture of a person who
has not agreed to it.

To add a test to the app itself, add a definition JSON file to
`IATCore/Sources/IATCore/Definitions/`; the app lists every bundled definition.
The three that are there come from the
[shared repository](https://github.com/Open-Tests-Project/open-tests-spec) and
are changed there first; so are most of the app's texts
([how](CONTRIBUTING.md#translations)). `shared.json` records the commit.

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
- **End-to-end tests** (`iatUITests/`): written in Gherkin and run with [CucumberSwift](https://cucumberswift.org/) on XCUITest. The feature files are in `iatUITests/Features/`. Each has one of four tags, `@editor`, `@research`, `@session` and `@screens`, which together are the full run; `@smoke` marks the scenarios run at every push:
  - `@smoke`: the app speaks the device language (English and Italian), the info and licence pages work, the test picker and the research settings work, and a short research session is saved and can be exported;
  - `@editor`: writing a test in the app, the pictures, the texts at the largest size, and that no letter is lost when typing fast;
  - `@research`: collecting data in research mode and tests added from a file, including short sessions of the other two tests, with the score shown and outside research mode (short sessions show each category once per block: 22 trials);
  - `@screens`: the start and information pages, the accessibility audit, and the pictures of every screen;
  - `@session @slow`: a complete 180-trial session in each language, ending with a valid D-score (about 9 minutes each).
  - `@accessibility` (also `@smoke`): Xcode's accessibility audit (contrast, Dynamic Type, hit areas, labels) on the start, info, instructions and result screens;
  - `@screenshots`: a short session and research mode in each language, with a screenshot of every screen.

```sh
scripts/ci-test.sh unit      # unit tests only
scripts/ci-test.sh smoke     # unit tests + @smoke scenarios (about 11 minutes)
scripts/ci-test.sh tags research   # unit tests + @research scenarios
IOS_VERSION=18 DEVICE="iPhone 16" scripts/ci-test.sh smoke   # on a given system and device
scripts/ci-test.sh full      # everything, including both full sessions (about an hour)
```

To check layouts, or to make the App Store screenshots in `appstore/screenshots/`:

```sh
scripts/screenshots.sh <simulator-udid> <output-dir> [light|dark] [content-size]
scripts/screenshots.sh $UDID /tmp/shots dark accessibility-extra-extra-extra-large
```

It sets the status bar to 9:41, runs the `@screenshots` scenarios and saves
the images without alpha (App Store Connect rejects it), named `en-3-trial.png`
and so on.

From the first instructions to the last trial the screen is light on every
device, whatever its appearance setting, so that every participant sees the
same screen; the result and the rest of the app follow the device.

The script picks the newest iPhone simulator (or the one in `SIMULATOR_ID`) and
writes the result bundle to `build/test-results/iat.xcresult`.

GitHub Actions runs the same script (`.github/workflows/tests.yml`): `smoke` on
every push to `master` and on every pull request, on iOS 18, 26 and 27; every
scenario each Monday, on iOS 18 and 27; and any mode on demand from the Actions
tab. The page of a run says which scenarios ran and what failed. The app also
supports iOS 17, which these runs do not cover yet.

When GitHub has no free Mac, it ends a job after 15 minutes without running a
test. `.github/workflows/retry.yml` then starts that job again. It never repeats
a test that failed.

## Repository layout

| Path | Contents |
|---|---|
| `iat/App/` | The SwiftUI app: start and info screens, the test (`TestRunner`, `TestFlowView`), the result; `Design.swift` gives the screens their colours and sizes from the project's design tokens |
| `iat/Research/` | Research mode: settings, saved sessions, CSV/JSON export, imported tests |
| `examples/` | A custom test, a single-target test, a test with pictures and a study file to start from |
| `iat/` | Info.plist, privacy manifest, assets |
| `IATCore/` | Swift package for the 2.0 rewrite: test definitions (JSON), session engine and D-score, with its own tests ([README](IATCore/README.md)) |
| `iatTests/` | Unit tests of the app (the scoring is tested in `IATCore`) |
| `iatUITests/` | Gherkin features and step definitions |
| `docs/` | GitHub Pages: support, researchers and privacy pages |
| `validation/` | The check of the scoring against two R packages, with its script and output ([README](validation/scoring-check/README.md)) |
| `appstore/` | App Store text and screenshots |

## Using it in research and citing it

The app may be used in research and teaching without asking. The
[page for researchers](https://open-tests-project.github.io/iat-ios/researchers.html)
says plainly what has been checked: the computation of the score agrees with
two independent implementations ([`validation/scoring-check`](validation/scoring-check/README.md)),
and **no validation study with participants and no norms exist**.

To cite it, use "Cite this repository" on GitHub (from
[`CITATION.cff`](CITATION.cff)), with the version you ran, and cite the paper
of the method (Greenwald, Nosek & Banaji, 2003):

> Sacchi, S., & Open-Tests-Project contributors. (2026). *Implicit Association
> Test (IAT) for iOS* (Version 2.1.1) [Computer software].
> https://github.com/Open-Tests-Project/iat-ios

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
- Bar-Anan, Y., & Nosek, B. A. (2014). A comparative investigation of seven indirect attitude measures. *Behavior Research Methods, 46*(3), 668–688.
- Greenwald, A. G., Nosek, B. A., & Banaji, M. R. (2003). Understanding and using the Implicit Association Test: I. An improved scoring algorithm. *JPSP, 85*(2), 197–216.
