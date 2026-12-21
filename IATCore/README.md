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

One JSON file describes a complete IAT. See
`Sources/IATCore/Definitions/gender-career.json`.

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
| `texts` | Per language: interface texts, one `instructions` text per block, and `2 × thresholds + 1` `interpretation` texts from strongest in the reference direction to strongest in the opposite direction |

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
4. The raw D is the mean of those ratios: positive when the first block's pairing was faster.
5. D is the raw D multiplied by the session's **orientation**: +1 when the first scored block put the reference target with the reference attribute, −1 otherwise. A positive D therefore always means the reference pairing was easier, whichever sides the session used.

`Tests/IATCoreTests/Resources/dscore-vectors.json` holds conformance vectors
for steps 1–4 and the interpretation bands, computed by an independent Python
implementation. Other clients (Android, web) should pass the same vectors.
