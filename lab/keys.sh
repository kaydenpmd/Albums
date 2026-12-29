#!/bin/bash
# LAB (albums-lab, Dec 29, 2026): never merged. The keyboard, the pointer and drags on an iPad: which kind of grid the arrow keys move through, and Albums as it is.
. lab/common.sh
unpack Sideways
device ipad 'iPad Air 11-inch \(M\d+\)'; settings dark large
run -setup SetupTests/testFullScreenApps
xcrun simctl spawn "$UDID" log stream --level debug --style compact --predicate 'category CONTAINS[c] "focus" OR eventMessage CONTAINS[c] "UIFocus"' > "$OUT/focus.log" 2>&1 & STREAM=$!
keyboard
LIMIT=900 run -grids GridTests/testGrids
install Sideways; run -keyboard KeysTests/testKeys KeysTests/testKeysSelecting; keep keys
kill "$STREAM"
film pointer KeysTests/testPointer
install Sideways; film drop DragTests/testDropText; keep drop
install Sideways; film field DragTests/testDragToField; keep field
install Sideways; film windows DragTests/testTwoWindows; keep windows
cat out/*/log.txt
