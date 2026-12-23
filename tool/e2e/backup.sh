#!/usr/bin/env bash
# Proves on the running emulator what Android's backup does with a learner's progress:
# it comes back after a reinstall when the backup is encrypted, and is not copied when not.
# Uses Android's local test backup, so nothing leaves the emulator.
#
#   bash tool/e2e/backup.sh app.apk
set -uo pipefail
APK=$1
APP=org.teachingislam.teaching_islam
DIR=/data/data/$APP/shared_prefs
LOCAL=com.android.localtransport/.LocalTransport
STATUS=0

adb root > /dev/null
sleep 3
adb wait-for-device
adb shell bmgr enable true
adb shell bmgr transport "$LOCAL"

# Someone who finished one lesson. Written straight into the app's own file.
SAVED=$(mktemp)
cat > "$SAVED" <<'XML'
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
<string name="flutter.profile.v1">VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIGxpc3Qu![&quot;muslim=no&quot;,&quot;knowledge=new&quot;,&quot;family=&quot;,&quot;tradition=compare&quot;,&quot;madhab=&quot;,&quot;aqeedah=&quot;,&quot;rulingsView=&quot;,&quot;sufism=&quot;,&quot;done=foundations.core-beliefs.1&quot;]</string>
</map>
XML

# What the first screen says: the first question, or the learner's progress.
first_screen() {
  local found=
  adb shell am start -W -n "$APP/.MainActivity" > /dev/null
  for ((t = 0; t < 15; t++)); do
    adb shell uiautomator dump /sdcard/screen.xml > /dev/null 2>&1
    found=$(adb shell cat /sdcard/screen.xml | grep -oE 'Are you Muslim|[0-9]+ of [0-9]+ steps done' | head -n1)
    [ -n "$found" ] && break
    sleep 1
  done
  echo "${found:-nothing known}"
}

# try <name> <encrypted: true or false> <what the first screen must say after a reinstall>
try() {
  local result shown owner
  # Android must not bring back the last backup while this one is being prepared.
  adb shell bmgr autorestore false > /dev/null
  adb shell bmgr wipe "$LOCAL" "$APP" > /dev/null
  adb uninstall "$APP" > /dev/null
  adb install "$APK" > /dev/null
  adb shell mkdir -p "$DIR"
  adb push "$SAVED" "$DIR/FlutterSharedPreferences.xml" > /dev/null
  owner=$(adb shell stat -c %U "/data/data/$APP" | tr -d '\r')
  adb shell "chown -R $owner:$owner $DIR && chmod 771 $DIR && chmod 660 $DIR/*.xml && restorecon -R $DIR"
  shown=$(first_screen)
  if [[ "$shown" != "1 of "* ]]; then
    echo "::error::Backup test, $1: could not prepare the progress (screen: $shown)"
    STATUS=1
    return
  fi
  # Android does not back up an app that is open or was force-stopped.
  adb shell input keyevent HOME
  sleep 2
  adb shell settings put secure backup_local_transport_parameters "is_encrypted=$2"
  result=$(adb shell bmgr backupnow "$APP" | grep -F "$APP with result" | tr -d '\r')
  adb shell bmgr autorestore true > /dev/null
  adb uninstall "$APP" > /dev/null
  adb install "$APK" > /dev/null
  shown=$(first_screen)
  echo "Backup test, $1: $result; after the reinstall: $shown"
  if ! [[ "$shown" =~ $3 ]]; then
    echo "::error::Backup test, $1: expected '$3' after the reinstall, but saw '$shown'"
    STATUS=1
  fi
}

try 'encrypted' true '^1 of '
try 'not encrypted' false '^Are you Muslim'

rm "$SAVED"
exit "$STATUS"
