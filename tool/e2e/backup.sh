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

fail() {
  echo "::error::Backup test: $1"
  adb shell ls -lZ "$DIR"
  rm -f "$SAVED"
  exit 1
}

# Backs up the app and says whether the learner's progress is in the backup.
# $1: whether the phone can encrypt the backup (true or false).
in_backup() {
  adb shell settings put secure backup_local_transport_parameters "is_encrypted=$1"
  adb shell bmgr backupnow "$APP" | grep -F "$APP with result" >&2
  if adb shell "find /data /cache -path '*/_full/$APP' -exec grep -l flutter.profile.v1 {} + 2> /dev/null" |
    grep -q .; then echo yes; else echo no; fi
}

# A new install that already holds the progress above. Clearing the app is not enough: the
# scripts before this one change its icon, which switches .MainActivity off.
adb uninstall "$APP" > /dev/null
adb install "$APK" > /dev/null
adb shell mkdir -p "$DIR"
adb push "$SAVED" "$DIR/FlutterSharedPreferences.xml" > /dev/null
OWNER=$(adb shell stat -c %U "/data/data/$APP" | tr -d '\r')
adb shell "chown -R $OWNER:$OWNER $DIR && chmod 771 $DIR && chmod 660 $DIR/*.xml && restorecon -R $DIR"
SHOWN=$(first_screen)
[[ "$SHOWN" == "1 of "* ]] || fail "could not prepare the progress (screen: $SHOWN)"

# Android does not back up an app that is open or was force-stopped.
adb shell input keyevent HOME
sleep 2
adb shell bmgr wipe "$LOCAL" "$APP" > /dev/null

# Without encryption first: the same phone and progress then prove that the check sees it.
[ "$(in_backup false)" = no ] || fail 'progress was copied without encryption'
echo 'Backup test: without encryption, the progress is not copied'
[ "$(in_backup true)" = yes ] || fail 'progress is missing from an encrypted backup'
echo 'Backup test: with encryption, the progress is copied'

adb uninstall "$APP" > /dev/null
adb install "$APK" > /dev/null
SHOWN=$(first_screen)
[[ "$SHOWN" == "1 of "* ]] || fail "the progress did not come back after a reinstall (screen: $SHOWN)"
echo "Backup test: after a reinstall the app shows '$SHOWN'"

rm "$SAVED"
