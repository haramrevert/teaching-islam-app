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

# When the emulator's own home screen hangs, Android puts "Pixel Launcher isn't responding"
# over the app and every script fails. Hide such messages, and close one that is already
# there. A crash or hang of our own app is still caught, in the log at the end.
adb shell settings put global hide_error_dialogs 1
adb shell am force-stop com.google.android.apps.nexuslauncher

adb install -r "$APK" || exit 1
adb logcat -c

STATUS=0

# The texts on the screen, read by Android itself.
screen() {
  adb shell uiautomator dump /sdcard/screen.xml > /dev/null 2>&1 &&
    adb shell cat /sdcard/screen.xml
}

# The app must open from nothing every time, within 20 seconds.
for start in 1 2 3 4 5; do
  adb shell pm clear "$APP" > /dev/null
  adb shell am start -W -n "$APP/.MainActivity" | grep TotalTime
  for ((t = 0; t < 10; t++)); do
    screen | grep -q 'Are you Muslim' && continue 2
    sleep 2
  done
  echo "::error::The app did not show its first question (start $start of 5)"
  adb exec-out screencap -p > "$OUT/start-$start-failed.png"
  STATUS=1
done

for ((n = 1; n <= TIMES; n++)); do
  for flow in e2e/flows/*.yaml; do
    name=$(basename "$flow" .yaml)-run$n
    maestro test --test-output-dir "$OUT/$name" "$flow" && continue
    STATUS=1
    echo "::error::End-to-end script failed: $flow (run $n)"
    adb exec-out screencap -p > "$OUT/$name-failed.png"
    echo "--- Texts on the screen at that moment"
    screen |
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

bash "$(dirname "$0")/backup.sh" "$APK" || STATUS=1
exit "$STATUS"
