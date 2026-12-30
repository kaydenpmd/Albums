#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Apple's own pages on an iPhone's side, for Ammy, Albums and Nuzzle: welcome pages with a wide Continue, and text fields with the keyboard.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
for ONE in 'se|iPhone SE \(3rd generation\)' 'promax|iPhone \d+ Pro Max'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large
  SIDE=all LIMIT=1500 run -apple WelcomeTests/testWelcome WelcomeTests/testFields
  limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
