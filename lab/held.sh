#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. A finger on Nuzzle's slider while a small and a large iPhone turn, and then the thumb after turns and Stop, with the finished sideways build plus log lines of what iOS gives the slider, and the app's own pretend toy.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
APP=Nuzzle; unpack Nuzzle-side-lab
export SIDE=all
for ONE in 'se|iPhone SE \(3rd generation\)' 'promax|iPhone \d+ Pro Max'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large
  install Nuzzle-side-lab; LIMIT=900 run -held NuzzleTests/testHeldTurn; keep held
  install Nuzzle-side-lab; LIMIT=1200 run -stale NuzzleTests/testStale; keep stale
  limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
