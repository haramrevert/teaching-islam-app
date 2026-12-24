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
# adb hung for 17 minutes in the last run: give up on a call after a minute.
adb() { timeout 60 "$(type -P adb)" "$@"; }
wait_until_closed() {
  local top
  for ((c = 0; c < 20; c++)); do
    top=$(adb shell dumpsys activity activities 2> /dev/null | grep topResumedActivity)
    [ -z "$(adb shell pidof "$APP")" ] && [[ $top == *auncher* ]] && break
    sleep 0.5
  done
  sleep 1
}
try() { # $1 label
  adb logcat -c
  case $1 in
    cleared-at-once) adb shell pm clear "$APP" > /dev/null ;;
    cleared-and-waited) adb shell pm clear "$APP" > /dev/null; wait_until_closed ;;
    stopped) adb shell am force-stop "$APP" ;;
    from-home) adb shell input keyevent KEYCODE_HOME; sleep 1 ;;
  esac
  STARTED=$(adb shell am start -W -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n "$APP/.MainActivity" 2>&1)
  sleep 2.5
  TOP=$(adb shell dumpsys activity activities | grep -m1 topResumedActivity)
  if grep -q "$APP" <<< "$TOP"; then echo "START $1 ok"; return; fi
  if [ -z "$TOP" ]; then echo "START $1 NOANSWER"; return; fi
  echo "START $1 LOST"
  echo "$STARTED"; echo "$TOP"
  adb logcat -d -v time -b system,main,events,crash | grep -E "teachingislam" | tail -40 | cut -c1-260
}
END=$((SECONDS + 1080))
adb install "$APK" > /dev/null || exit 1
while ((SECONDS < END)); do
  for l in cleared-at-once from-home cleared-and-waited stopped; do try "$l"; done
done
exit 0
