#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Two songs of one album dropped together, and then again when the album is in the library, on the fixed build. Run 52810039815 has the build from before the fix, e485f24, and run 52803627367 the other drags between the two apps and the list of Apple's apps.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
unpack TwoSongs
device ipad 'iPad Air 11-inch \(M\d+\)'; settings dark large
switcher() { # Opens the app that a test names, after so many seconds
  local WAIT_FOR WHAT; while sleep 0.2; do
    [ -s "$OUT/switch" ] || continue
    sleep 0.1; read -r WAIT_FOR WHAT < "$OUT/switch"; rm -f "$OUT/switch"; sleep "$WAIT_FOR"
    limit 30 xcrun simctl launch "$UDID" "$WHAT" > /dev/null; echo "$(date +%T) $WHAT came to the front"
  done
}
switcher & SWITCHER=$!
run -setup SetupTests/testFullScreenApps
for ONE in TwoSongs; do install $ONE; run -$ONE DragTests/testDropTwoSongs; keep $ONE; done
kill $SWITCHER 2>/dev/null
cat out/*/log.txt
