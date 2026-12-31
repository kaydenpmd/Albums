#!/bin/bash
# LAB (albums-lab, Dec 31, 2026): never merged. Nuzzle's first row with its words under the symbol, on an iPhone SE with iOS 27, also with Bold Text, and the whole page with a pretend toy at the largest text size.
mkdir -p out; exec > >(tee -a out/console-se.txt) 2>&1
. lab/common.sh
APP=Nuzzle; unpack Nuzzle-look Nuzzle-stacked
device se 'iPhone SE \(3rd generation\)'
export SIDE=all
XL=accessibility-extra-extra-extra-large
settings dark $XL; install Nuzzle-look; LIMIT=600 run -look NuzzleTests/testLooking
install Nuzzle-stacked; LIMIT=600 run -stacked NuzzleTests/testLooking; LIMIT=900 run -stacked NuzzleTests/testLarge
settings dark large; LIMIT=600 run -regular NuzzleTests/testLooking
limit 60 xcrun simctl spawn "$UDID" defaults write com.apple.Accessibility EnhancedTextLegibilityEnabled -bool true
limit 90 xcrun simctl shutdown "$UDID"; xcrun simctl boot "$UDID"; limit 300 xcrun simctl bootstatus "$UDID" -b > /dev/null
settings dark $XL; LIMIT=600 run -bold NuzzleTests/testLooking
limit 60 xcrun simctl shutdown "$UDID"
cat "$OUT/log.txt"
