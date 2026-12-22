# IATCore

The UI-free core of the IAT app: it reads a test from a JSON definition, plans a
session, records responses and computes the D-score. It has no dependencies
beyond Foundation and runs on iOS 17+ and macOS 14+.

```sh
swift test --package-path IATCore
```

## Using it

```swift
import IATCore

let definition = try TestDefinition.bundled("gender-career")
let language = definition.language(for: Locale.preferredLanguages)   // "it-IT" → "it"
var session = Session(definition: definition,
                      plan: SessionPlan(definition: definition, language: language))

// For each block: show session.currentBlock?.instructions, then
session.startBlock()
// For each trial: draw session.currentTrial?.stimulus, then report when it
// actually reached the screen and when the participant answered, on the same
// monotonic clock (seconds), e.g. CACurrentMediaTime() and UITouch.timestamp.
session.stimulusShown(at: frameTimestamp)
switch session.respond(.left, at: touch.timestamp) {
case .correct: break        // next trial after definition.interTrialIntervalMs
case .incorrect: break      // show the red X; the trial waits for the other side
case .ignored: break
}

// When session.isFinished:
let result = try session.score()      // valid?, D, band
let sentence = session.interpretation(for: result)
```

The session never reads a clock itself, so timing can be tested exactly and the
UI can use the most precise timestamps it has.

## Test definition format (`open-tests/iat-definition`, version 1)

One JSON file describes a complete IAT. Three are bundled, in
`Sources/IATCore/Definitions/`, each in English and Italian:

| Id | Targets | Attributes | A positive D means |
|---|---|---|---|
| `gender-career` | Male, Female | Career, Family | Male with Career |
| `gender-science` | Male, Female | Science, Liberal Arts | Male with Science |
| `flowers-insects` | Flowers, Insects | Good, Bad | a preference for Flowers |

`TestDefinition.bundledIDs` lists them and `TestDefinition.allBundled()` loads
them. To add a test, add a JSON file to that folder: `swift test` checks every
bundled file. Only add stimuli and texts with a licence that allows
redistribution, and record them in `THIRD_PARTY_NOTICES.md`.

| Field | Meaning |
|---|---|
| `id`, `version`, `name`, `license`, `sources` | Identity, licence of the content and where it comes from |
| `defaultLanguage` | Used when none of the participant's languages is available |
| `categories` | Exactly two with `role: "target"` and two with `role: "attribute"`, each with a `label` and `stimuli` per language. A stimulus may appear in only one category |
| `reference` | The pairing a **positive D** refers to: `target` sharing a side with `attribute` (for Gender–Career, Male with Career) |
| `counterbalancing` | `randomSides`: each session shuffles, independently, which target (`T1`) and which attribute (`A1`) start on the left. `fixed`: always the definition's order |
| `interTrialIntervalMs` | Pause between a correct response and the next stimulus |
| `blocks` | In order. `left`/`right` list slots (`T1`, `T2`, `A1`, `A2`); `trials` must divide evenly over the categories shown |
| `scoring` | `greenwald2003` with `pairs` of 1-based block numbers (first pairing, reversed pairing), the drop and fast limits, the allowed proportion of fast responses, `population` or `sample` standard deviation, and the band `thresholds` |
| `texts` | Per language: interface texts, an optional `about` sentence for lists of tests, one `instructions` text per block, and `2 × thresholds + 1` `interpretation` texts from strongest in the reference direction to strongest in the opposite direction |

### Pairing order

Which pairing comes first shifts the D-score a little, so studies usually
balance it across participants. `SessionPlan(definition:language:pairingOrder:)`
takes `.random` (the default: the definition's `counterbalancing` decides),
`.referenceFirst` or `.referenceLast`. Left and right stay random.

### Stimulus selection

Every category shown in a block gets the same share of its trials. Each
category's stimuli are shuffled; when the share is larger than the list, the
same shuffled list is used again from its start. Then the whole block is
shuffled. This reproduces the original app's selection: 10 trials per category
in 20-trial single blocks, 5 per category in 20-trial combined blocks, and 10
per category in 40-trial combined blocks.

### Scoring

The improved algorithm of Greenwald, Nosek & Banaji (2003), with latencies
measured to the correct response (built-in error penalty):

1. Drop trials slower than `dropAboveMs`.
2. Not valid when more than `maxFastProportion` of the remaining scored trials are faster than `fastBelowMs`.
3. For each pair: (mean of the second block − mean of the first) / standard deviation of both blocks together.
   `standardDeviation` chooses the divisor: `sample` (n − 1) or `population` (n).
4. The raw D is the mean of those ratios: positive when the first block's pairing was faster.
5. D is the raw D multiplied by the session's **orientation**: +1 when the first scored block put the reference target with the reference attribute, −1 otherwise. A positive D therefore always means the reference pairing was easier, whichever sides the session used.

The bundled tests use `sample` since their version 1.1.0. This is what the
reference implementations do: with it, `IATCore` gives the same D as the R
packages `IAT` 0.3 and `IATscores` 0.2.8 on 300 sessions (largest difference
5 × 10⁻¹¹). Version 1.0.0 of the bundled tests, like the original app, used
`population`, which gives a D about 1% larger (a factor of 1.013 for a pair of
20-trial blocks, 1.006 for a pair of 40-trial blocks). A saved session records
the rules it was scored with, so the two can always be told apart.

One difference from those packages remains, in step 2. `IATCore` counts the
fast trials over all scored trials, as the paper's wording says; the `IAT`
package and the SAS macro it follows average the four blocks' percentages.
The two can disagree for a session with close to 10% fast trials.

`Tests/IATCoreTests/Resources/dscore-vectors.json` holds conformance vectors
for steps 1–4 and the interpretation bands, computed by an independent Python
implementation with the sample standard deviation (format version 2; version 1
used the population one). Other clients (Android, web) should pass the same
vectors.

## Research data (`open-tests/iat-session`, version 1)

A `SessionRecord` is one finished session as data. It carries the side
assignment, the block layout and the scoring rules, so the score can be
recomputed from the record alone.

```swift
let record = SessionRecord(session: session, participant: "P01",
                           startedAt: start, finishedAt: Date(),
                           environment: environment)   // device, OS, app, how times were taken

let archive = SessionArchive(directory: sessionsFolder)
try archive.save(record)                 // one <id>.json per session
let all = archive.loadAll()              // newest first

SessionRecord.trialsCSV(all)             // one row per trial
SessionRecord.sessionsCSV(all)           // one row per session
try SessionRecord.jsonData(for: all)     // everything, as a JSON array
```

IATCore writes files only where the app tells it to. It never sends anything.

### What is recorded for each trial

| Field (CSV column) | Meaning |
|---|---|
| `block`, `trial` | 1-based block number and position in the block |
| `stimulus`, `categoryID` (`category`), `role` | The word, its category and whether that is a target or an attribute |
| `correctSide` (`correct_side`) | `left` or `right` |
| `onsetMs` (`onset_ms`) | When the stimulus appeared, in ms since the session's first stimulus |
| `firstLatencyMs` (`first_latency_ms`) | From onset to the first response, right or wrong |
| `latencyMs` (`latency_ms`) | From onset to the correct response. The D-score uses this one |
| `errors` | Wrong responses before the correct one |

The trials file repeats the session's id, participant, test, language, start
time and `reference_pairing_first` on every row, and adds each block's layout
(`block_left`, `block_right`, for example `male+career`) and `block_scored`.

The sessions file has one row per session: duration, which target and attribute
were on the left, `valid`, `d_score` (oriented to the reference pairing),
`raw_d`, `band`, the counts of scored, fast and wrong responses, and the device
model, OS, display refresh rate and app version.

Both files are UTF-8 with a header row and a dot as decimal separator. Dates
are ISO 8601 in UTC with milliseconds. Flags are `1` or `0`.

### Timing

The app, not IATCore, measures time. It describes how in
`environment.onsetClock` and `environment.responseClock`, and the display
refresh rate in `environment.displayHz`: one frame at that rate is the
resolution of the onset times. Keep those fields truthful when changing the UI.
