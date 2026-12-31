#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. A finger on Nuzzle's slider while a small and a large iPhone with iOS 26 turn, with the finished build and the app's own pretend toy.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
APP=Nuzzle; unpack Nuzzle-side
export SIDE=all
for ONE in 'se|iPhone SE \(3rd generation\)' 'promax|iPhone \d+ Pro Max'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large
  install Nuzzle-side; LIMIT=900 run -side NuzzleTests/testHeldTurn; keep held
  limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
