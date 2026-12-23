#!/usr/bin/env bash
# Installs an APK on the running Android emulator and runs every script in e2e/flows.
# Used by the "e2e" job in .github/workflows/build.yml.
#
#   bash tool/e2e/run_android.sh app.apk results-folder
set -uo pipefail
APK=$1
OUT=$2
APP=org.teachingislam.teaching_islam
export MAESTRO_CLI_NO_ANALYTICS=1 MAESTRO_DRIVER_STARTUP_TIMEOUT=180000
mkdir -p "$OUT"

adb install -r "$APK" || exit 1
adb logcat -c

maestro test --test-output-dir "$OUT" --format junit --output "$OUT/report.xml" e2e/flows
STATUS=$?

adb logcat -d > "$OUT/logcat.txt"
if [ "$STATUS" -ne 0 ]; then
  echo "--- What was on the screen when the run ended"
  adb exec-out screencap -p > "$OUT/last-screen.png"
  adb shell uiautomator dump /sdcard/screen.xml > /dev/null &&
    adb shell cat /sdcard/screen.xml | grep -oE '(text|content-desc)="[^"]+"' | sort -u
fi

# A crash or an uncaught error fails the run even if every script reached its end.
if grep -E "FATAL EXCEPTION|ANR in $APP|E flutter *:" "$OUT/logcat.txt"; then
  echo "::error::The app crashed or logged an error during the end-to-end tests"
  STATUS=1
fi
exit "$STATUS"
