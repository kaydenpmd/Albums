#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. What a person may do upright between a level and Stop in the released Nuzzle, and a finger on the thumb afterward, with a lab build that logs where iOS draws the thumb and what each touch sends.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
APP=Nuzzle; unpack Nuzzle-rel-lab
export SIDE=portrait
for ONE in 'se|iPhone SE \(3rd generation\)' 'promax|iPhone \d+ Pro Max'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large
  install Nuzzle-rel-lab; LIMIT=2400 run -stale NuzzleTests/testStaleUpright; keep stale
  limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
