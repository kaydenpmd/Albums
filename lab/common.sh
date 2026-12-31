# LAB (albums-lab, Dec 29, 2026): never merged. What the run scripts share. From the lab guidelines-lab-albums of Dec 26, 2026.
set -uo pipefail
RUNTIME=$(cat runtime.txt)
# The first 24 of listing-pictures.yml's albums, in that order.
ALBUMS="6766353206,1871258329,1753900450,1710637196,6820626270,1793499562,6769568449,6778183551,6785932395,1840171745,6809309044,6813344608,1635469682,1651945753,1440881047,577740831,1806614239,1750576829,1852344560,1540691197,261199230,1418213110,1700325763,1489092914"
APP=Albums
limit() { perl -e 'alarm shift; exec @ARGV' "$@"; }
unpack() { # NAME... from lab/apps
  mkdir -p apps
  for A in "$@"; do
    rm -rf unpacked; mkdir unpacked; ditto -x -k "lab/apps/$A.ipa" unpacked; rm -rf "apps/$A.app"; mv unpacked/Payload/*.app "apps/$A.app"
    echo "$A: $(/usr/libexec/PlistBuddy -c 'Print :GitCommit' "apps/$A.app/Info.plist") $(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "apps/$A.app/Info.plist")"
  done
}
device() { # TAG "DEVICE NAME PATTERN": makes and starts the simulator
  TAG=$1; OUT="$PWD/out/$TAG"; mkdir -p "$OUT"
  local TYPE
  # Only a type that this iOS runs on. An iPhone 17 Pro Max can't have iOS 18.6.
  TYPE=$(xcrun simctl list runtimes -j | PATTERN="$2" RUNTIME="$RUNTIME" python3 -c '
import json, os, re, sys
ts = [t for r in json.load(sys.stdin)["runtimes"] if r["identifier"] == os.environ["RUNTIME"] for t in r["supportedDeviceTypes"] if re.fullmatch(os.environ["PATTERN"], t["name"])]
ts.sort(key=lambda t: [int(n) for n in re.findall(r"\d+", t["name"])], reverse=True)
print(ts[0]["identifier"])')
  UDID=$(xcrun simctl create "Look $TAG" "$TYPE" "$RUNTIME")
  xcrun simctl boot "$UDID"; limit 300 xcrun simctl bootstatus "$UDID" -b > /dev/null
  { echo "device type: $TYPE"; echo "runtime: $RUNTIME"; xcodebuild -version; } | tee "$OUT/device.txt"
}
settings() { # APPEARANCE CONTENT_SIZE CONTRAST
  local T; for T in 1 2 3; do limit 60 xcrun simctl ui "$UDID" appearance "$1"; [ "$(limit 60 xcrun simctl ui "$UDID" appearance)" = "$1" ] && break; sleep 3; done
  limit 60 xcrun simctl ui "$UDID" content_size "$2"; limit 60 xcrun simctl ui "$UDID" increase_contrast "${3:-disabled}"
  limit 60 xcrun simctl status_bar "$UDID" override --time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 --cellularMode active --cellularBars 4 --operatorName "" --batteryState discharging --batteryLevel 100; sleep 2
}
install() { # NAME: a fresh install, as someone who just installed the app has
  local ID=com.local.$(echo "$APP" | tr '[:upper:]' '[:lower:]')
  limit 60 xcrun simctl terminate "$UDID" "$ID" 2>/dev/null; limit 60 xcrun simctl uninstall "$UDID" "$ID"; limit 60 xcrun simctl privacy "$UDID" reset all "$ID" 2>/dev/null
  limit 90 xcrun simctl install "$UDID" "apps/$1.app"
}
run() { # SUFFIX CLASS/TEST...
  local S=$1 T A=() START=$SECONDS; shift
  for T in "$@"; do A+=(-only-testing:"LabUITests/$T"); done
  local L="$OUT/xcodebuild-$(echo "$APP $*" | tr '/ ' '-+')$S.log"
  TEST_RUNNER_LAB_OUT="$OUT" TEST_RUNNER_LAB_SUFFIX="$S" TEST_RUNNER_LAB_ALBUMS="$ALBUMS" TEST_RUNNER_LAB_APP="$APP" TEST_RUNNER_LAB_SIDE="${SIDE:-portrait}" TEST_RUNNER_LAB_LINK="${LINK:-}" TEST_RUNNER_LAB_SHARE="${SHARE:-}" TEST_RUNNER_LAB_INSERT="${INSERT:-}" TEST_RUNNER_LAB_KEYS="${KEYFILE:-}" limit "${LIMIT:-600}" xcodebuild test-without-building \
    -project lab/AlbumsLab.xcodeproj -scheme Host -destination "id=$UDID" -derivedDataPath lab/dd -parallel-testing-enabled NO "${A[@]}" CODE_SIGNING_ALLOWED=NO > "$L" 2>&1 || echo "$S $*: xcodebuild exited $?"
  grep -E "Test Case.*(passed|failed)|error:" "$L" | tail -8
  echo "$TAG $APP $S $*: $((SECONDS - START)) s"
}
keep() { # NAME: Albums' own log, the shared one and the settings, before an uninstall takes them
  local TO="$OUT/kept-$1" F N=0; mkdir -p "$TO"
  while read -r F; do N=$((N + 1)); echo "$N ${F#*/data/}" >> "$TO/files.txt"; cp "$F" "$TO/$N-$(basename "$F")"; done < <(find "$HOME/Library/Developer/CoreSimulator/Devices/$UDID/data/Containers" \( -name 'albums.log' -o -name 'grid.log' -o -name 'ammy*.log' -o -name 'nuzzle*.log' -o -name 'log-outbox.txt' -o -name 'log-waiting.txt' \) 2>/dev/null)
  cat "$TO/files.txt" 2>/dev/null
}
film() { # NAME CLASS/TEST...: a run with a film of the screen
  local N=$1 P; shift
  xcrun simctl io "$UDID" recordVideo --codec h264 --force "$OUT/film-$N.mp4" > /dev/null 2>&1 & P=$!; sleep 2
  run "-$N" "$@"; kill -INT "$P"; wait "$P" 2>/dev/null; ls -la "$OUT/film-$N.mp4"
}
keyboard() { # The Mac's keyboard, attached to the simulator as an iPad's own keyboard is
  defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool true
  open -a "$(xcode-select -p)/Applications/Simulator.app" --args -CurrentDeviceUDID "$UDID"; sleep 25
}
