#!/bin/bash
# LAB (albums-lab, Dec 31, 2026): never merged. Nuzzle's first row with its words first, on an iPhone SE, and iOS's own rows at the same text sizes.
mkdir -p out; exec > >(tee -a out/console-se.txt) 2>&1
. lab/common.sh
APP=Nuzzle; unpack Nuzzle-below
device se 'iPhone SE \(3rd generation\)'
export SIDE=all
XL=accessibility-extra-extra-extra-large
settings dark $XL; LIMIT=600 run -xl AppleTests/testRows
install Nuzzle-below; LIMIT=600 run -xl NuzzleTests/testLooking; LIMIT=900 run -xl NuzzleTests/testLarge
settings dark accessibility-medium; LIMIT=600 run -ax1 AppleTests/testRows; LIMIT=600 run -ax1 NuzzleTests/testLooking
settings dark large; LIMIT=600 run -regular NuzzleTests/testLooking
limit 60 xcrun simctl shutdown "$UDID"
cat "$OUT/log.txt"
