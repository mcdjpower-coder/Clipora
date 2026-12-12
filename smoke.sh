#!/bin/bash
set -eu
adb shell wm size 1080x2200
adb shell wm density 320
adb shell input keyevent 82
adb install -g test.apk
adb shell am start -n io.github.mcdjpowercoder.clipora/.MainActivity -a android.intent.action.SEND -t text/plain --es android.intent.extra.TEXT https://raw.githubusercontent.com/mcdjpower-coder/Clipora/main/docs/demo.mp4
sleep 6
adb shell uiautomator dump /sdcard/screen.xml
adb pull /sdcard/screen.xml .
if ! grep -q 'Herunterladen' screen.xml; then
  if adb shell dumpsys input_method | grep -q 'mInputShown=true'; then
    adb shell input keyevent BACK
    sleep 1
  fi
  adb shell input swipe 500 760 500 300 500
  sleep 1
  adb shell uiautomator dump /sdcard/screen.xml
  adb pull /sdcard/screen.xml .
fi
grep -o 'text="[^"]*"' screen.xml || true
adb logcat -d -s AndroidRuntime
read -r x y < <(python3 -c 'import xml.etree.ElementTree as ET,re
for el in ET.parse("screen.xml").iter("node"):
 if "Herunterladen" in el.get("text",""):
  l,t,r,b=map(int,re.findall(r"[0-9]+",el.get("bounds")))
  print((l+r)//2,(t+b)//2)')
adb shell input tap "$x" "$y"
for i in {1..24}; do
 sleep 4
 if adb shell ls /sdcard/Movies/Clipora/ | grep -q mp4; then
   adb pull /sdcard/Movies/Clipora/ received
   sha256sum received/*.mp4 docs/demo.mp4
   cmp received/*.mp4 docs/demo.mp4
   exit 0
 fi
done
adb shell uiautomator dump /sdcard/screen.xml
adb shell cat /sdcard/screen.xml
adb logcat -d -s AndroidRuntime
exit 1




