#!/bin/bash
# LAB (albums-lab, Dec 29, 2026): never merged. Albums' drags on an iPad: a cover onto the Home Screen, links and albums carried from one app to the other, and two windows beside each other.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
unpack Sideways
device ipad 'iPad Air 11-inch \(M\d+\)'; settings dark large

echo "== a cover onto the Home Screen"
install Sideways; film home DragTests/testDragToHomeScreen; keep home

echo "== a drag from one app to the other"
switcher() { # Opens the app that a test names, while the test holds a drag
  local WAIT_FOR ID; while sleep 0.2; do
    [ -s "$OUT/switch" ] || continue
    sleep 0.1; read -r WAIT_FOR ID < "$OUT/switch"; rm -f "$OUT/switch"; sleep "$WAIT_FOR"; limit 30 xcrun simctl launch "$UDID" "$ID" > /dev/null; echo "$(date +%T) $ID came to the front"
  done
}
switcher & SWITCHER=$!
run -setup SetupTests/testFullScreenApps
install Sideways; LIMIT=900 film across DragTests/testDragAcross; keep across
kill $SWITCHER 2>/dev/null

echo "== two windows"
run -setup SetupTests/testWindowedApps
install Sideways; limit 60 xcrun simctl launch "$UDID" com.local.albums -ShareLog NO > /dev/null; sleep 5; limit 90 xcrun simctl shutdown "$UDID"
python3 - "$HOME/Library/Developer/CoreSimulator/Devices/$UDID/data/Library/SpringBoard/IconState.plist" <<'PY'
import plistlib, sys
path, ours = sys.argv[1], ["com.local.albums", "com.local.albumslabhost"]
try: state = plistlib.load(open(path, "rb"))
except OSError as error: sys.exit(f"no IconState.plist: {error}")
print("the Dock had", state.get("buttonBar"))
others = lambda icons: [i for i in icons if i not in ours]
state["iconLists"] = [others(page) for page in state.get("iconLists", [])]
state["buttonBar"] = others(state.get("buttonBar", []))[:2] + ours
plistlib.dump(state, open(path, "wb"), fmt=plistlib.FMT_BINARY)
PY
limit 60 xcrun simctl boot "$UDID"; limit 300 xcrun simctl bootstatus "$UDID" -b > /dev/null; settings dark large
LIMIT=700 film windows DragTests/testTwoWindows; keep windows
cat out/*/log.txt
