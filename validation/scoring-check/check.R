# Compares the D-score of the app's core (IATCore, via the dcheck tool) with two
# independent R implementations, on the same trial data.
suppressMessages({library(IAT); library(IATscores); library(dplyr)})
args <- commandArgs(trailingOnly = TRUE)
dcheck <- args[1]
cat("R", as.character(getRversion()), "| IAT", as.character(packageVersion("IAT")),
    "| IATscores", as.character(packageVersion("IATscores")), "| dplyr", as.character(packageVersion("dplyr")), "\n")

# --- The 2016 IAT package calls dplyr functions that have since been retired.
# These stand-ins do what those functions did; the package's own code is untouched.
q <- function(x) lapply(x, rlang::as_quosure)
shims <- new.env(parent = environment(IAT::cleanIAT))
shims$tbl_df     <- function(data) tibble::as_tibble(data)
shims$filter_    <- function(.data, ...) dplyr::filter(.data, !!!q(list(...)))
shims$group_by_  <- function(.data, ...) dplyr::group_by(.data, !!!rlang::syms(c(...)))
shims$summarise_ <- function(.data, ...) suppressMessages(dplyr::summarise(.data, !!!q(list(...))))
shims$mutate_    <- function(.data, ...) dplyr::mutate(.data, !!!q(list(...)))
cleanIAT <- IAT::cleanIAT
environment(cleanIAT) <- shims

# --- Data set 1: the trial data shipped with the IAT package (real sessions).
data(IATData)
real <- as.data.frame(IATData)
real <- real[real$BLOCK_NAME_S %in% c("BLOCK2", "BLOCK3", "BLOCK5", "BLOCK6"), ]
real <- data.frame(session = paste0("real", real$SESSION_ID),
                   block = c(BLOCK2 = 3, BLOCK3 = 4, BLOCK5 = 6, BLOCK6 = 7)[as.character(real$BLOCK_NAME_S)],
                   latency = real$TRIAL_LATENCY, error = real$TRIAL_ERROR)

# --- Data set 2: simulated sessions with the app's block lengths (20, 40, 20, 40),
# including very fast and very slow answers.
set.seed(20261222)
sim <- do.call(rbind, lapply(1:300, function(i) {
  speed <- rnorm(1, 0, 60); effect <- rnorm(1, 80, 120); careless <- runif(1) < 0.15
  do.call(rbind, lapply(c(3, 4, 6, 7), function(b) {
    n <- if (b %in% c(3, 6)) 20 else 40
    lat <- 350 + speed + (b >= 6) * effect + rexp(n, 1 / 250) + rnorm(n, 0, 60)
    if (careless) { k <- rbinom(1, n, 0.12); if (k > 0) lat[sample(n, k)] <- runif(k, 120, 299) }
    if (runif(1) < 0.2) lat[sample(n, 1)] <- runif(1, 9000, 14000)
    err <- rbinom(n, 1, 0.07)
    data.frame(session = sprintf("sim%03d", i), block = b, latency = round(pmax(lat, 100) + err * rexp(n, 1 / 400)), error = err)
  }))
}))
all <- rbind(real, sim)
write.csv(all[, c("session", "block", "latency")], "trials.csv", row.names = FALSE, quote = FALSE)
cat(length(unique(real$session)), "real sessions,", length(unique(sim$session)), "simulated sessions,", nrow(all), "trials\n")

# --- Reference 1: IAT::cleanIAT, built-in error penalty, no lower cut-off, SD of all trials.
all$blockname <- paste0("B", all$block)
ref1 <- as.data.frame(cleanIAT(all, "blockname", c("B3", "B4", "B6", "B7"), "session", "latency", "error",
                               v_error = 1, v_extreme = 1, v_std = 1))[, c("session", "SUBEXCL", "FASTM", "IAT")]
names(ref1) <- c("session", "ref1_excluded", "ref1_fast", "ref1_d")

# --- Reference 2: IATscores, same choices (no trimming, errors ignored, D-score,
# practice and critical blocks kept apart).
all$pair <- ifelse(all$block %in% c(3, 4), "pair1", "pair2")
all$praccrit <- ifelse(all$block %in% c(3, 6), "prac", "crit")
all$correct <- 1 - all$error
pre <- Pretreatment(all, label_subject = "session", label_latency = "latency", label_accuracy = "correct",
                    label_block = "pair", block_pair1 = "pair1", block_pair2 = "pair2",
                    label_praccrit = "praccrit", block_prac = "prac", block_crit = "crit")
rs <- suppressWarnings(RobustScores(pre, P1 = "none", P2 = "ignore", P3 = "dscore", P4 = "dist", verbose = FALSE, autoremove = FALSE))
cat("IATscores columns:", paste(names(rs), collapse = " "), "\n")
ref2 <- data.frame(session = as.character(rs$subject), ref2_d = rs[[setdiff(names(rs), "subject")[1]]])

# --- The app's core.
system2(dcheck, "trials.csv", stdout = "core.csv")
core <- read.csv("core.csv", stringsAsFactors = FALSE)
m <- merge(merge(core, ref1, by = "session"), ref2, by = "session", all.x = TRUE)
write.csv(m, "comparison.csv", row.names = FALSE)

report <- function(label, a, b) {
  ok <- !is.na(a) & !is.na(b)
  cat(sprintf("%-58s n=%3d  max |diff| = %.2e  r = %.6f\n", label, sum(ok), max(abs(a[ok] - b[ok])), cor(a[ok], b[ok])))
}
for (set in c("real", "sim")) {
  s <- m[startsWith(m$session, set), ]
  cat("\n==", set, ":", nrow(s), "sessions\n")
  cat("core: valid", sum(s$valid == 1), "not valid", sum(s$valid != 1), "| ref1: excluded for speed", sum(s$ref1_excluded == 1), "\n")
  cat("validity agrees with ref1 in", sum((s$valid == 1) == (s$ref1_excluded == 0)), "of", nrow(s), "\n")
  dis <- s[(s$valid == 1) != (s$ref1_excluded == 0), c("session", "valid", "trials", "fast", "ref1_fast")]
  if (nrow(dis) > 0) print(dis, row.names = FALSE)
  v <- s[s$valid == 1, ]
  report("core (sample SD)     vs ref1 IAT::cleanIAT", v$d_sample, v$ref1_d)
  report("core (sample SD)     vs ref2 IATscores", v$d_sample, v$ref2_d)
  report("ref1 vs ref2", v$ref1_d, v$ref2_d)
  report("core (population SD, as before app 2.0) vs ref1", v$d_population, v$ref1_d)
  ratio <- v$d_population / v$ref1_d
  cat(sprintf("population/sample ratio: %.4f to %.4f (median %.4f)\n", min(ratio, na.rm = TRUE), max(ratio, na.rm = TRUE), median(ratio, na.rm = TRUE)))
}
