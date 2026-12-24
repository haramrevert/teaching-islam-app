#!/usr/bin/env bash
# Installs a newer APK over an older one on the running Android emulator, and checks that the
# learner's choices and progress are still there. Used by .github/workflows/update-test.yml.
#
#   bash tool/e2e/run_update.sh older.apk newer.apk results-folder
set -uo pipefail
OLD=$1
NEW=$2
OUT=$3
APP=org.teachingislam.teaching_islam
export MAESTRO_CLI_NO_ANALYTICS=1 MAESTRO_DRIVER_STARTUP_TIMEOUT=180000
mkdir -p "$OUT"
adb shell settings put global hide_error_dialogs 1
adb shell am force-stop com.google.android.apps.nexuslauncher
adb shell am start -W -a android.intent.action.MAIN -c android.intent.category.HOME > /dev/null

screen() {
  adb shell uiautomator dump /sdcard/screen.xml > /dev/null 2>&1 &&
    adb shell cat /sdcard/screen.xml
}
version() { adb shell dumpsys package "$APP" | grep -oE 'versionCode=[0-9]+' | head -1; }
steps() { screen | grep -oE '[0-9]+ of [0-9]+ steps done' | head -1; }
fail() {
  echo "::error::$1"
  adb exec-out screencap -p > "$OUT/failed.png"
  screen | grep -oE '(text|content-desc)="[^"]+"' | cut -c1-200
  exit 1
}

adb install -r "$OLD" || fail "The older version could not be installed"
BEFORE=$(version)
maestro test --test-output-dir "$OUT/before" e2e/update/1-before.yaml ||
  fail "The older version could not be used"
DONE_BEFORE=$(steps)
# Give the app a moment to write, as a learner would by leaving it.
adb shell input keyevent HOME
sleep 3

adb logcat -c
# Android itself refuses this when the two are signed with different keys.
adb install -r "$NEW" || fail "The newer version could not be installed over the older one"
AFTER=$(version)
[ "$BEFORE" != "$AFTER" ] || fail "Both files are the same version ($AFTER)"
adb shell am start -W -n "$APP/.MainActivity" | grep TotalTime
for ((t = 0; t < 10; t++)); do
  DONE_AFTER=$(steps)
  [ -n "$DONE_AFTER" ] && break
  sleep 2
done
echo "Before ($BEFORE): $DONE_BEFORE"
echo "After ($AFTER): $DONE_AFTER"
# A newer version may have more steps in all, but the finished ones must stay.
[ -n "$DONE_BEFORE" ] && [ "${DONE_BEFORE%% *}" = "${DONE_AFTER%% *}" ] ||
  fail "The finished steps changed with the update"
maestro test --test-output-dir "$OUT/after" e2e/update/2-after.yaml ||
  fail "Something was lost in the update"

adb logcat -d > "$OUT/logcat.txt"
if grep -E "FATAL EXCEPTION|ANR in $APP|E flutter *:" "$OUT/logcat.txt"; then
  fail "The app crashed or logged an error after the update"
fi
