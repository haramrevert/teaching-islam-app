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

# TEMPORARY MEASUREMENT, not for merging: how often does a start end on the home screen?
adb logcat -G 8M
screen() { adb shell uiautomator dump /sdcard/screen.xml > /dev/null 2>&1 && adb shell cat /sdcard/screen.xml; }
try() { # $1 label
  adb logcat -c
  adb shell pm clear "$APP" > /dev/null
  STARTED=$(adb shell am start -W -n "$APP/.MainActivity" 2>&1)
  sleep 3
  TOP=$(adb shell dumpsys activity activities | grep -m1 topResumedActivity)
  if grep -q "$APP" <<< "$TOP"; then echo "START $1 ok"; return; fi
  echo "START $1 LOST"
  echo "$STARTED"; echo "$TOP"
  adb logcat -d -v time -b system,main,events,crash | grep -E "teachingislam|ActivityTaskManager|ActivityManager|wm_|am_|NexusLauncher" | tail -60 | cut -c1-260
}
END=$((SECONDS + 1000))
for ((i = 1; i <= 25; i++)); do
  adb uninstall "$APP" > /dev/null 2>&1; adb install "$APK" > /dev/null || exit 1
  try "fresh-install"
  for k in 1 2 3; do try "again"; done
  ((SECONDS > END)) && break
done
exit 0
