#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Whether Albums keeps its place when an iPhone turns, on an SE and a Pro Max, and what else moves the page after a turn. The released app shows the same changes without the turns.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
MORE=$(grep -oE '[0-9]{9,10}(,[0-9]{9,10})+' .github/workflows/listing-pictures.yml | head -1)
unpack Albums Sideways
device se 'iPhone SE \(3rd generation\)'; settings dark large
install Sideways; LIMIT=900 run -after ScreensTests/testPlaceChanges; keep changes
install Albums; SIDE=none LIMIT=900 run -before ScreensTests/testPlaceChanges
install Sideways; ALBUMS="$MORE" run -after ScreensTests/testPlace; keep place; limit 60 xcrun simctl shutdown "$UDID"
device promax 'iPhone \d+ Pro Max'; settings dark large
install Sideways; ALBUMS="$MORE" run -after ScreensTests/testPlace; keep place
install Sideways; LIMIT=900 run -after ScreensTests/testPlaceChanges; keep changes
cat out/*/log.txt
