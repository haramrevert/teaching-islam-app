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
# Android opens the home screen again by itself. Wait for it, or it can appear on top of
# the app's first start.
adb shell am start -W -a android.intent.action.MAIN -c android.intent.category.HOME > /dev/null

adb install -r "$APK" || exit 1
adb logcat -c

# When the emulator's own launcher hangs, Android puts "Pixel Launcher isn't responding"
# over our app and every script fails. Hide such dialogs. A crash or hang of our own app
# is still caught, in the log at the end.
adb shell settings put global hide_error_dialogs 1

STATUS=0

# The texts on the screen, read by Android itself.
screen() {
  adb shell uiautomator dump /sdcard/screen.xml > /dev/null 2>&1 &&
    adb shell cat /sdcard/screen.xml
}

# Clears the app's data, and waits until Android has closed the old app and shows the home
# screen. Android does that part a moment later: an app opened too early was closed with it
# ("LaunchState: UNKNOWN", with the home screen on top).
clear_app() {
  adb shell pm clear "$APP" > /dev/null
  local top
  for ((c = 0; c < 20; c++)); do
    top=$(adb shell dumpsys activity activities 2> /dev/null | grep topResumedActivity)
    [ -z "$(adb shell pidof "$APP")" ] && [[ $top == *auncher* ]] && break
    sleep 0.5
  done
  sleep 1
}

# Opens the app from nothing. Now and then the emulator's Android itself stops answering
# for a while, and "am start" says nothing at all, not even an error. Then this waits until
# Android answers and opens the app once more. If Android did answer, nothing is repeated,
# so an app that starts badly still fails.
open_from_nothing() {
  clear_app
  STARTED=$(adb shell am start -W -n "$APP/.MainActivity" 2>&1)
  [ -n "${STARTED//[[:space:]]/}" ] && return
  echo "::warning::Android did not answer when the app was opened; waiting for it and opening once more"
  for ((w = 0; w < 30; w++)); do
    adb shell dumpsys activity activities 2> /dev/null | grep -q ResumedActivity && break
    sleep 2
  done
  clear_app
  STARTED=$(adb shell am start -W -n "$APP/.MainActivity" 2>&1)
}

# The app must open from nothing every time, within 20 seconds.
for start in 1 2 3 4 5; do
  open_from_nothing
  grep TotalTime <<< "$STARTED"
  for ((t = 0; t < 10; t++)); do
    screen | grep -q 'Are you Muslim' && continue 2
    sleep 2
  done
  echo "::error::The app did not show its first question (start $start of 5)"
  echo "$STARTED"
  adb shell dumpsys activity activities | grep -i ResumedActivity
  # Who closed it: Android's own notes about the app.
  adb logcat -d | grep -E "ActivityManager|ActivityTaskManager|AndroidRuntime" | grep "$APP" | tail -n 25
  adb exec-out screencap -p > "$OUT/start-$start-failed.png"
  STATUS=1
done

for ((n = 1; n <= TIMES; n++)); do
  for flow in e2e/flows/*.yaml; do
    name=$(basename "$flow" .yaml)-run$n
    # A progress file from an earlier run would be found instead of the new one.
    adb shell content delete --uri content://media/external/file \
      --where "\"_display_name LIKE 'learn-islam-progress%'\"" > /dev/null 2>&1
    adb shell rm -f '/sdcard/Download/learn-islam-progress*'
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

# The last script chose the icon "Woven star". The home screen must offer the app exactly
# once, under that icon, also after an update, and the app must open from it.
launchers() {
  adb shell cmd package query-activities --components \
    -a android.intent.action.MAIN -c android.intent.category.LAUNCHER |
    tr -d '\r ' | grep "^$APP/"
}
check_icon() {
  local found
  found=$(launchers)
  echo "Home screen entry $1: $found"
  [ "$found" = "$APP/.icon.woven_star" ] || [ "$found" = "$APP/$APP.icon.woven_star" ] && return
  echo "::error::Wrong home screen entry $1"
  STATUS=1
}
check_icon "after changing the icon"
adb install -r "$APK" || STATUS=1
check_icon "after an update"
adb shell am force-stop "$APP"
adb shell am start -W -n "$APP/.icon.woven_star" | grep TotalTime
for ((t = 0; t < 10; t++)); do
  screen | grep -q 'My path' && break
  sleep 2
done
if ((t == 10)); then
  echo "::error::The app did not open from the chosen icon after an update"
  adb exec-out screencap -p > "$OUT/icon-start-failed.png"
  STATUS=1
fi

adb logcat -d > "$OUT/logcat.txt"

# A crash or an uncaught error fails the run even if every script reached its end.
if grep -E "FATAL EXCEPTION|ANR in $APP|E flutter *:" "$OUT/logcat.txt"; then
  echo "::error::The app crashed or logged an error during the end-to-end tests"
  STATUS=1
fi

bash "$(dirname "$0")/backup.sh" "$APK" || STATUS=1
exit "$STATUS"
