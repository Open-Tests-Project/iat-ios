# Third-party content and provenance

The code in this repository is released under the MIT License (see `LICENSE`).
This file records where the non-code content bundled in the app comes from, so
that it can be reused and relicensed with confidence.

## Inventory

| Content | Location | Origin | Terms |
|---|---|---|---|
| App code | `iat/App/`, `IATCore/Sources/`, tests | Written for this project | MIT |
| App icon | `iat/Images.xcassets/AppIcon.appiconset/AppIcon-1024.png` | Original artwork for this project (redrawn in 2026 from the 2013 icon) | MIT |
| Stimulus words (names, career and family words) | `IATCore/Sources/IATCore/Definitions/gender-career.json` | The Gender–Career IAT stimuli used by Project Implicit (Nosek, Banaji & Greenwald, 2002), as also published in Project Implicit's Minno task scripts | Short word lists; cited below. See the Apache-2.0 note |
| Task instructions and result wording (English and Italian) | `IATCore/Sources/IATCore/Definitions/*.json` | Adapted from the standard Project Implicit IAT instructions and feedback wording, as published in Project Implicit's Minno task scripts. Italian translation by the author | Apache-2.0 (see below) |
| Gender–Career test definition | `IATCore/Sources/IATCore/Definitions/gender-career.json` | The stimuli and texts of the 1.x app (`iat/lang.json`, on `master`) in the new definition format (the "not valid" message was reworded to describe the actual rule) | Apache-2.0, as stated in the file |
| Gender–Science test definition | `IATCore/Sources/IATCore/Definitions/gender-science.json` | Stimulus words, instructions and feedback wording from Project Implicit's Minno task scripts (`IAT/qualtrics/demogenderscience0002.js`). Italian translation written for this project | Apache-2.0, as stated in the file |
| Flowers–Insects test definition | `IATCore/Sources/IATCore/Definitions/flowers-insects.json` | Good and bad words, instructions and feedback wording from Project Implicit's Minno task scripts (`IAT/iat9.js`). The flower and insect names were chosen for this project; the flowers–insects contrast is the first IAT in Greenwald, McGhee & Schwartz (1998). Italian translation written for this project | Apache-2.0, as stated in the file |
| D-score conformance vectors | `IATCore/Tests/IATCoreTests/Resources/dscore-vectors.json` | Generated for this project by an independent Python implementation | MIT |
| Research-mode screens and their text | `iat/Research/` | Written for this project | MIT |
| Example custom tests and study file | `examples/` | Good and bad words, instructions and feedback wording from Project Implicit's Minno task scripts, as in the Flowers–Insects definition. The single-target example takes its procedure and feedback wording from the same project's `stiat/stiat6.js`; its instructions were written for this project. The coffee and tea names were chosen for this project. | Apache-2.0 |
| Info page text | `iat/App/AppStrings.swift` | Written for this project, with literature citations | MIT |
| Support and privacy pages | `docs/` | Written for this project | MIT |
| App Store screenshots and store text | `appstore/` | Generated or written for this project | MIT |
| D-score algorithm | `IATCore/Sources/IATCore/Scoring.swift` | Implementation of the improved scoring algorithm described in Greenwald, Nosek & Banaji (2003). Algorithms are not subject to copyright; the paper is cited | MIT (implementation) |

## Apache-2.0 material from Project Implicit

The Minno IAT task scripts maintained by Yoav Bar-Anan for Project Implicit,
which contain the standard IAT instructions, feedback wording and stimulus sets,
are published under the Apache License 2.0
(<https://github.com/baranan/minno-tasks>; a fork is kept at
<https://github.com/Open-Tests-Project/minno-tasks>). The instruction and result
texts in the test definitions are adapted from that material. Apache-2.0 allows
adaptation and redistribution under other terms, provided the source is
credited. A copy of the licence is at <https://www.apache.org/licenses/LICENSE-2.0>.

"Project Implicit" and "Harvard" are used here only as attribution. This app is
not affiliated with or endorsed by Project Implicit or Harvard University.

## References

- Greenwald, A. G., McGhee, D. E., & Schwartz, J. L. K. (1998). Measuring
  individual differences in implicit cognition: The Implicit Association Test.
  *Journal of Personality and Social Psychology, 74*(6), 1464–1480.
- Nosek, B. A., Banaji, M. R., & Greenwald, A. G. (2002). Harvesting implicit
  group attitudes and beliefs from a demonstration web site. *Group Dynamics:
  Theory, Research, and Practice, 6*(1), 101–115.
- Greenwald, A. G., Nosek, B. A., & Banaji, M. R. (2003). Understanding and
  using the Implicit Association Test: I. An improved scoring algorithm.
  *Journal of Personality and Social Psychology, 85*(2), 197–216.
- Nosek, B. A., Greenwald, A. G., & Banaji, M. R. (2007). The Implicit
  Association Test at age 7: A methodological and conceptual review. In J. A.
  Bargh (Ed.), *Automatic processes in social thinking and behavior*
  (pp. 265–292). Psychology Press.

## Adding new content

Any new stimuli, images, texts or sounds must come with a clear licence that
allows redistribution (for example CC0, CC BY, CC BY-SA, MIT or Apache-2.0).
Record each addition in the table above. Image sets in particular, such as face
databases, often allow only non-commercial research use. Check their terms
before adding them.
