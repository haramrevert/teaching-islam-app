#!/usr/bin/env bash
# Installs an APK on the running Android emulator and runs every script in e2e/flows.
# Used by the "e2e" job in .github/workflows/build.yml.
#
#   bash tool/e2e/run_android.sh app.apk results-folder [times]
#
# [times] repeats every script, to see whether one fails now and then.
set -uo pipefail
APK=$1
OUT=$2
TIMES=${3:-1}
APP=org.teachingislam.teaching_islam
export MAESTRO_CLI_NO_ANALYTICS=1 MAESTRO_DRIVER_STARTUP_TIMEOUT=180000
mkdir -p "$OUT"

adb install -r "$APK" || exit 1
adb logcat -c

STATUS=0
for ((n = 1; n <= TIMES; n++)); do
  for flow in e2e/flows/*.yaml; do
    name=$(basename "$flow" .yaml)-run$n
    maestro test --test-output-dir "$OUT/$name" "$flow" && continue
    STATUS=1
    echo "::error::End-to-end script failed: $flow (run $n)"
    adb exec-out screencap -p > "$OUT/$name-failed.png"
    echo "--- Texts on the screen at that moment"
    adb shell uiautomator dump /sdcard/screen.xml > /dev/null &&
      adb shell cat /sdcard/screen.xml |
      grep -oE '(text|content-desc)="[^"]+"[^>]*bounds="[^"]+"' |
      sed -E 's/" .*bounds=/" /' | cut -c1-200
  done
done

adb logcat -d > "$OUT/logcat.txt"

# A crash or an uncaught error fails the run even if every script reached its end.
if grep -E "FATAL EXCEPTION|ANR in $APP|E flutter *:" "$OUT/logcat.txt"; then
  echo "::error::The app crashed or logged an error during the end-to-end tests"
  STATUS=1
fi
exit "$STATUS"
