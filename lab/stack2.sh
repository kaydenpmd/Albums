#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. What stays under the finger when a drag takes three albums and Albums was in the background before: the later ways in the lab's own app, then Albums with the build of run.txt, and the drags from one app to the other once more.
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
APP=Host LIMIT=500 film stack DragTests/testStackTwo; keep stack; cat "$OUT"/kept-stack/*grid.log
install Sideways; ALBUMS="$MORE" film background DragTests/testDragAfterBackground; keep background
install Sideways; LIMIT=1000 film across DragTests/testDragAcross; keep across
kill $SWITCHER 2>/dev/null
cat out/*/log.txt
