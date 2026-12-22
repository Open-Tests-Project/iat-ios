# Scoring check

Compares the D-score of the app's core (`IATCore`) with two R packages
written by other researchers, on the same trial data:

- `IAT` 0.3 (Martin, 2016), whose documentation says its output is identical
  to the standard SAS macro for the algorithm of Greenwald, Nosek & Banaji
  (2003);
- `IATscores` 0.2.8 (Costantini, 2025).

Data: the 88 real sessions shipped with the `IAT` package, and 300 simulated
sessions with the app's block lengths (20, 40, 20, 40 trials), including very
fast and very slow answers. The simulation has a fixed seed. Settings in all
three: latency until the correct response (built-in error penalty), no lower
cut-off, standard deviation over all trials of both blocks.

## Result

[`results.txt`](results.txt) is the output of the last run (22 December 2026,
R 4.6.2, the bundled Gender–Career test at version 1.1.0).

- **Same D as both packages** in all 300 sessions that were valid (87 real,
  213 simulated). The largest difference is 5 × 10⁻¹¹, the rounding of the
  printed numbers.
- **Before version 2.0 the app divided the standard deviation by n instead of
  n − 1**, which gives a D about 1% larger (the line "population SD"). Each
  saved session records which divisor was used.
- **The rule that rejects a session for answering too fast differs at the
  boundary.** `IATCore` counts the answers under 300 ms over all scored
  trials and rejects the session when they are more than 10%, as the paper's
  wording says. The `IAT` package averages the four blocks' percentages, so
  the short blocks weigh as much as the long ones. The two agree on all 88
  real sessions and on 293 of the 300 simulated ones; the 7 that differ have
  between 9% and 12% fast answers. `IATscores` has no such rule and was run
  with its automatic removal of participants switched off.
- **Read in the code, not met in the data:** `IATCore` keeps an answer of
  exactly 10,000 ms, the `IAT` package drops it.

## Running it

You need R and the Swift toolchain (Xcode).

```sh
# 1. The tool that scores a CSV of trials with IATCore
cd dcheck && swift build -c release && cd ..

# 2. The R packages. IAT is archived on CRAN, so it comes from the archive.
Rscript -e 'install.packages(c("IATscores", "dplyr", "ggplot2", "lazyeval"))'
Rscript -e 'install.packages("https://cran.r-project.org/src/contrib/Archive/IAT/IAT_0.3.tar.gz", repos = NULL, type = "source")'

# 3. The comparison
Rscript check.R "$PWD/dcheck/.build/release/dcheck" > results.txt 2>&1
```

The `IAT` package calls functions that current versions of `dplyr` have
retired. `check.R` supplies stand-ins for those functions and leaves the
package's own code untouched; they are at the top of the script.

`check.R` also writes `trials.csv` (the data), `core.csv` (IATCore's scores)
and `comparison.csv` (all three side by side). They are not kept in the
repository.

## What this does not show

It checks the arithmetic of the score. It says nothing about how well the app
measures time on a given device, and it is not a validation study with
participants.
