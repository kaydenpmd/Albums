#!/bin/bash
# LAB (albums-lab, Dec 31, 2026): never merged. Nuzzle's first row on an iPhone SE while it looks for a toy and when Bluetooth is off, as it is and with its words under the symbol, at three text sizes.
mkdir -p out; exec > >(tee -a out/console-se.txt) 2>&1
. lab/common.sh
APP=Nuzzle; unpack Nuzzle-look Nuzzle-stacked
device se 'iPhone SE \(3rd generation\)'
export SIDE=all
for SIZE in accessibility-extra-extra-extra-large accessibility-medium large; do
  settings dark $SIZE
  for BUILD in look stacked; do install Nuzzle-$BUILD; LIMIT=600 run "-$BUILD-$SIZE" NuzzleTests/testLooking; done
done
limit 60 xcrun simctl shutdown "$UDID"
cat "$OUT/log.txt"
