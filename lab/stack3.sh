#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Drags of one album, three and all of them after Albums was in the background, twice, and the drags from one app to the other. The first drag after the simulator starts can be lost, so one in the lab's own app comes before them.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
MORE=$(grep -oE '[0-9]{9,10}(,[0-9]{9,10})+' .github/workflows/listing-pictures.yml | head -1)
unpack Sideways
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
APP=Host LIMIT=500 film stack DragTests/testStackTwo; keep stack
install Sideways; ALBUMS="$MORE" film background DragTests/testDragAfterBackground; keep background
install Sideways; limit 60 xcrun simctl launch "$UDID" com.local.albums -ShareLog NO; sleep 10; limit 60 xcrun simctl terminate "$UDID" com.local.albums
for TRY in 1 2; do LIMIT=1000 film across DragTests/testDragAcross; [ "$(grep -c "in the library" "$OUT/log.txt")" -ge 6 ] && break; echo "the drags between apps start again"; done; keep across
kill $SWITCHER 2>/dev/null
cat out/*/log.txt
