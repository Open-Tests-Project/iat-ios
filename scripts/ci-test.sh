#!/usr/bin/env bash
# Build the app and run its tests on an iOS simulator.
#
# Usage:
#   scripts/ci-test.sh unit      # unit tests only (iatTests)
#   scripts/ci-test.sh smoke     # unit tests + Gherkin scenarios tagged @smoke
#   scripts/ci-test.sh full      # unit tests + every Gherkin scenario (about an hour)
#   scripts/ci-test.sh tags x,y  # unit tests + Gherkin scenarios tagged @x or @y (names without @)
#
# Every feature has one of the tags @editor, @research, @session and @screens,
# so that the four together are the full run, and can run side by side.
#
# Environment:
#   SIMULATOR_ID   simulator UDID to use (default: newest available iPhone)
#   IOS_VERSION    take a simulator with this version of iOS, such as 18 or 18.2
#   DEVICE         take the simulator with this name, such as "iPhone Air"
#   RESULTS_DIR    where to write iat.xcresult (default: build/test-results)
set -euo pipefail

cd "$(dirname "$0")/.."

mode="${1:-smoke}"
tags=""
only=(-only-testing:iatTests -only-testing:iatUITests)
case "$mode" in
  unit)  only=(-only-testing:iatTests) ;;
  smoke) tags="smoke" ;;
  full)  tags="" ;;
  tags)  tags="${2:?tag names required, e.g. smoke or session}"; tags="${tags//@/}" ;;
  *) echo "unknown mode: $mode" >&2; exit 2 ;;
esac

# A feature in none of the four groups would be left out of the weekly run unseen.
for feature in iatUITests/Features/*.feature; do
  groups="$(head -1 "$feature" | grep -oE '@(editor|research|session|screens)( |$)' | wc -l || true)"
  if [[ "$groups" -ne 1 ]]; then
    echo "$feature: its first line needs one of @editor, @research, @session, @screens" >&2
    exit 1
  fi
done

# Pick the iPhone simulator with the newest iOS runtime unless one is given.
if [[ -z "${SIMULATOR_ID:-}" ]]; then
  SIMULATOR_ID="$(xcrun simctl list devices available -j | python3 -c '
import json, os, re, sys
wanted, name = os.environ.get("IOS_VERSION", ""), os.environ.get("DEVICE", "")
devices = json.load(sys.stdin)["devices"]
best = None
for runtime, items in devices.items():
    m = re.search(r"iOS-(\d+)-(\d+)", runtime)
    if not m:
        continue
    version = (int(m.group(1)), int(m.group(2)))
    if wanted and [str(v) for v in version][:len(wanted.split("."))] != wanted.split("."):
        continue
    for d in items:
        if d.get("isAvailable") and (d["name"] == name if name else d["name"].startswith("iPhone")):
            key = (version, d["name"])
            if best is None or key > best[0]:
                best = (key, d["udid"])
print(best[1] if best else "")
')"
fi
if [[ -z "$SIMULATOR_ID" ]]; then
  echo "no available simulator found${DEVICE:+ named $DEVICE}${IOS_VERSION:+ with iOS $IOS_VERSION}" >&2
  exit 1
fi
echo "Simulator: $(xcrun simctl list devices | grep "$SIMULATOR_ID" | sed 's/^ *//')"

RESULTS_DIR="${RESULTS_DIR:-build/test-results}"
rm -rf "$RESULTS_DIR/iat.xcresult"
mkdir -p "$RESULTS_DIR"

# xcodebuild passes TEST_RUNNER_-prefixed variables to the test runner, where
# CucumberSwift reads CUCUMBER_TAGS: comma-separated patterns matched against
# each scenario's tags. Leave it unset to run every scenario.
unset TEST_RUNNER_CUCUMBER_TAGS
if [[ -n "$tags" ]]; then
  export TEST_RUNNER_CUCUMBER_TAGS="$tags"
fi
echo "Mode: $mode${tags:+ (tags: $tags)}"

status=0
xcodebuild test \
  -project iat.xcodeproj \
  -scheme iat \
  -destination "platform=iOS Simulator,id=$SIMULATOR_ID" \
  -resultBundlePath "$RESULTS_DIR/iat.xcresult" \
  -parallel-testing-enabled NO \
  -skipPackagePluginValidation \
  -skipMacroValidation \
  CODE_SIGNING_ALLOWED=NO \
  "${only[@]}" || status=$?

# What was run and what failed, in plain text.
if [[ -d "$RESULTS_DIR/iat.xcresult" ]]; then
  python3 scripts/test_report.py "$RESULTS_DIR/iat.xcresult" "$mode${tags:+ ($tags)}" || status=1
fi
exit "$status"
