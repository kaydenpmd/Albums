#!/bin/bash
# LAB (albums-lab, Jan 1, 2027): never merged. Nuzzle's first row with its words first, with Bold Text on, on an iPhone SE at the largest and the first accessibility text size.
mkdir -p out; exec > >(tee -a out/console-se.txt) 2>&1
. lab/common.sh
APP=Nuzzle; unpack Nuzzle-below
device se 'iPhone SE \(3rd generation\)'
export SIDE=all
limit 60 xcrun simctl spawn "$UDID" defaults write com.apple.Accessibility EnhancedTextLegibilityEnabled -bool true
limit 90 xcrun simctl shutdown "$UDID"; xcrun simctl boot "$UDID"; limit 300 xcrun simctl bootstatus "$UDID" -b > /dev/null
settings dark accessibility-extra-extra-extra-large; install Nuzzle-below; LIMIT=600 run -boldxl NuzzleTests/testLooking; LIMIT=900 run -boldxl NuzzleTests/testLarge
settings dark accessibility-medium; LIMIT=600 run -boldax1 NuzzleTests/testLooking
limit 60 xcrun simctl shutdown "$UDID"
cat "$OUT/log.txt"
