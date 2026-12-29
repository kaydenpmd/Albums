#!/bin/bash
# LAB (albums-lab, Dec 29, 2026): never merged. The branch sideways-ipad on an iPad: drags in, out and inside, the keyboard, the pointer, and every screen both ways.
. lab/common.sh
unpack Albums Sideways
device ipad 'iPad Air 11-inch \(M\d+\)'; settings dark large
install Sideways; film own DragTests/testOwnDrag; film in DragTests/testDropIn; film out DragTests/testDragOut; keep drags
run -setup SetupTests/testFullScreenApps
install Sideways; run -headless KeysTests/testKeys; keep keys-headless
SIDE=portrait LIMIT=900 run -after ScreensTests/testScreens; SIDE=left LIMIT=900 run -left ScreensTests/testScreens
install Albums; SIDE=portrait LIMIT=900 run -before ScreensTests/testScreens
keyboard
install Sideways; run -keyboard KeysTests/testKeys KeysTests/testKeysSelecting KeysTests/testPointer; SIDE=left run -keyboard-left KeysTests/testKeys; keep keys
cat out/*/log.txt
