#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Whether Albums keeps its place when an iPhone turns, on an SE and a Pro Max, and what else moves the page after a turn. The released app shows the same changes without the turns.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
# Once more when the app didn't start, which happened on a Pro Max in run 52718965019.
changes() { install Sideways; LIMIT=1100 run -after ScreensTests/testPlaceChanges; if grep -q 'does not have a process ID' out/$1/xcodebuild-*testPlaceChanges-after.log; then install Sideways; LIMIT=1100 run -after ScreensTests/testPlaceChanges; fi; keep changes; }
MORE=$(grep -oE '[0-9]{9,10}(,[0-9]{9,10})+' .github/workflows/listing-pictures.yml | head -1)
unpack Albums Sideways
device se 'iPhone SE \(3rd generation\)'; settings dark large
changes se
install Sideways; ALBUMS="$MORE" run -after ScreensTests/testPlace; keep place; limit 60 xcrun simctl shutdown "$UDID"
device promax 'iPhone \d+ Pro Max'; settings dark large
install Sideways; ALBUMS="$MORE" run -after ScreensTests/testPlace; keep place
changes promax
cat out/*/log.txt
