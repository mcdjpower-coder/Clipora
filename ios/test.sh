#!/bin/bash
set -euo pipefail
device=$(xcrun simctl list devices available -j | python3 -c 'import json,sys; print(next(d["udid"] for os,ds in reversed(list(json.load(sys.stdin)["devices"].items())) if ".iOS-" in os for d in ds if "iPhone" in d["name"]))')
xcrun simctl boot "$device" || true
xcodebuild -project Clipora.xcodeproj -scheme Clipora -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath out ARCHS="$(uname -m)" ONLY_ACTIVE_ARCH=NO build | tee simulator.log | tail -15
xcrun simctl bootstatus "$device" -b
xcrun simctl install "$device" out/Build/Products/Debug-iphonesimulator/Clipora.app
id=io.github.mcdjpowercoder.clipora
xcrun simctl launch "$device" "$id" --smoke
dir=$(xcrun simctl get_app_container "$device" "$id" data)/Documents
for i in {1..60}; do
  if test -f "$dir/check.txt"; then break; fi
  sleep 2
done
xcrun simctl io "$device" screenshot screen.png
cat "$dir/check.txt"
grep -q '^PASS' "$dir/check.txt"
cmp "$dir/"*.mp4 ../docs/demo.mp4
xcrun simctl terminate "$device" "$id"
xcrun simctl launch "$device" "$id"
sleep 3
xcrun simctl io "$device" screenshot home.png

