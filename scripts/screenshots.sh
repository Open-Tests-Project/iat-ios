#!/bin/bash
#
# Takes a screenshot of every screen (iatUITests/Features/Screenshots.feature)
# on one simulator and saves them as PNGs without alpha, ready for App Store
# Connect or for checking layouts. With GALLERY=1 it also takes the screens of
# iatUITests/Features/Gallery.feature: the editor, a test with pictures, a
# saved session and the rest, in English.
#
#   scripts/screenshots.sh <simulator-udid> <output-dir> [light|dark] [content-size]
#
# content-size is a simctl name such as large (the default),
# extra-extra-extra-large or accessibility-extra-extra-extra-large.
# The status bar shows 9:41 and a full battery while it runs.
set -euo pipefail

if [ $# -lt 2 ]; then
    sed -n '3,12p' "$0"; exit 64
fi
UDID=$1
OUT=$2
APPEARANCE=${3:-light}
SIZE=${4:-large}
TAGS=screenshots
if [ -n "${GALLERY:-}" ]; then TAGS=screenshots,gallery; fi
cd "$(dirname "$0")/.."
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" >/dev/null
xcrun simctl ui "$UDID" appearance "$APPEARANCE"
xcrun simctl ui "$UDID" content_size "$SIZE"
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 \
    --cellularMode active --cellularBars 4 --wifiBars 3
restore() {
    xcrun simctl status_bar "$UDID" clear || true
    xcrun simctl ui "$UDID" content_size large || true
    xcrun simctl ui "$UDID" appearance light || true
    rm -rf "$WORK"
}
trap restore EXIT

TEST_RUNNER_CUCUMBER_TAGS=$TAGS xcodebuild test \
    -project iat.xcodeproj -scheme iat \
    -destination "platform=iOS Simulator,id=$UDID" \
    -resultBundlePath "$WORK/screens.xcresult" \
    -only-testing:iatUITests -parallel-testing-enabled NO \
    -skipPackagePluginValidation -skipMacroValidation CODE_SIGNING_ALLOWED=NO \
    > "$WORK/xcodebuild.log" 2>&1 || {
        mkdir -p "$OUT"; cp "$WORK/xcodebuild.log" "$OUT/"; rm -rf "$OUT/failed.xcresult"
        cp -R "$WORK/screens.xcresult" "$OUT/failed.xcresult" 2>/dev/null || true
        grep -E "' failed \(|XCTAssert|\*\* TEST" "$WORK/xcodebuild.log" | tail -10
        echo "log and result bundle kept in $OUT"; exit 1; }

xcrun xcresulttool export attachments --path "$WORK/screens.xcresult" --output-path "$WORK/attachments" >/dev/null
mkdir -p "$OUT"
python3 - "$WORK/attachments" "$OUT" <<'PY'
import json, re, shutil, sys
src, out = sys.argv[1], sys.argv[2]
for test in json.load(open(f"{src}/manifest.json")):
    for a in test["attachments"]:
        name = a.get("suggestedHumanReadableName", "")
        m = re.match(r"([a-z]{2}-\d+-[A-Za-z-]+)_", name)
        if m:
            shutil.copy(f"{src}/{a['exportedFileName']}", f"{out}/{m.group(1)}.png")
            print(f"{out}/{m.group(1)}.png")
PY
swift scripts/strip-alpha.swift "$OUT"/*.png >/dev/null
