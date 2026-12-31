#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. What Stop, Turn Off and a lost toy do to the thumb of Nuzzle's slider, and what a drag sends, in the released app and with the fix. Both are lab builds that log what iOS gives the slider. More phones come as arguments, "TAG|NAME PATTERN".
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
APP=Nuzzle; for B in ${BUILDS:-rel fix}; do unpack Nuzzle-$B-lab; done
export SIDE=portrait
for ONE in 'se|iPhone SE \(3rd generation\)' "$@"; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large
  for B in ${BUILDS:-rel fix}; do install Nuzzle-$B-lab; LIMIT=1700 run "-$B" NuzzleTests/testLift NuzzleTests/testDrags; keep "$B"; done
  limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
