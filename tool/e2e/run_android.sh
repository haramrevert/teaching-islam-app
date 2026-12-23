#!/usr/bin/env bash
# TEMPORARY, never to be merged: does Android's own backup carry progress over?
set -uo pipefail
APK=$1; OUT=$2; APP=org.teachingislam.teaching_islam
PREFS=/data/data/$APP/shared_prefs/FlutterSharedPreferences.xml
export MAESTRO_CLI_NO_ANALYTICS=1 MAESTRO_DRIVER_STARTUP_TIMEOUT=180000
mkdir -p "$OUT"
say() { echo "RESULT $*"; }
adb install -r "$APK" || exit 1
maestro test --test-output-dir "$OUT/flow" e2e/flows/1-first-lesson-and-restart.yaml || exit 1
adb shell am force-stop $APP
adb root; sleep 5; adb wait-for-device
saved() { adb shell cat $PREFS 2>&1 | tr -d '\n' | cut -c1-1500; echo; }
look() { # opens the app without clearing it and prints what the first screen says
  adb shell am start -W -n $APP/.MainActivity > /dev/null
  for ((t = 0; t < 15; t++)); do
    adb shell uiautomator dump /sdcard/s.xml > /dev/null 2>&1
    X=$(adb shell cat /sdcard/s.xml 2>/dev/null)
    F=$(grep -oE 'Are you Muslim\?|[0-9]+ of [0-9]+ steps done' <<< "$X" | head -1)
    [ -n "$F" ] && break; sleep 2
  done
  say "$1 screen: ${F:-nothing recognised}"
  adb shell am force-stop $APP
}
again() { adb uninstall $APP; adb install "$APK"; sleep 5; say "$1 file after reinstall: $(saved)"; look "$1"; }
# Android refuses to back up an app that was force-stopped, so open it and go to the home screen.
awake() { adb shell am start -W -n $APP/.MainActivity > /dev/null; sleep 8; adb shell input keyevent HOME; sleep 5; say "stopped flag: $(adb shell dumpsys package $APP | grep -oE 'stopped=(true|false)' | head -1)"; }
say "START file: $(saved)"
say "transports: $(adb shell bmgr list transports | tr '\n' ' ')"
adb shell dumpsys package $APP | grep -iE 'flags=|ALLOW_BACKUP' | head
adb shell bmgr enable true

say "=== CLOUD (local transport)"
adb shell bmgr transport com.android.localtransport/.LocalTransport
adb shell settings put secure backup_local_transport_parameters 'is_encrypted=true'
awake
say "backup: $(adb shell bmgr backupnow $APP | tr '\n' ' ')"
again CLOUD

say "=== D2D (phone to phone)"
adb shell settings put secure backup_enable_d2d_test_mode 1
D=com.google.android.gms/.backup.migrate.service.D2dTransport
say "$(adb shell bmgr transport $D)"
adb shell bmgr init $D
awake
say "backup: $(adb shell bmgr backupnow $APP | tr '\n' ' ')"
adb uninstall $APP
adb shell bmgr transport com.google.android.gms/.backup.BackupTransportService
adb install "$APK"; sleep 5
say "D2D file after reinstall: $(saved)"; look D2D
adb shell settings put secure backup_enable_d2d_test_mode 0

say "=== CONTROL (backup switched off)"
adb shell bmgr enable false
again CONTROL
adb logcat -d | grep -iE 'BackupManager|PFTBT|FullBackup|RestoreEngine' | tail -60
exit 0
