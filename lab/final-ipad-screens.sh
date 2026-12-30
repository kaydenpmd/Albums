#!/bin/bash
# LAB (albums-lab, Dec 29, 2026): never merged. Every screen of Albums on an iPad, upright and on its side, before (the released app) and after (the branch).
. lab/common.sh
unpack Albums Sideways
device ipad 'iPad Air 11-inch \(M\d+\)'; settings dark large
run -setup SetupTests/testFullScreenApps
install Albums; SIDE=portrait LIMIT=900 run -before ScreensTests/testFirst ScreensTests/testScreens; SIDE=left LIMIT=900 run -before-left ScreensTests/testScreens
install Sideways; SIDE=portrait LIMIT=900 run -after ScreensTests/testFirst ScreensTests/testScreens; SIDE=left LIMIT=900 run -after-left ScreensTests/testScreens; keep after
cat out/*/log.txt
