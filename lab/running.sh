#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. What a turn does to a pretend toy that runs, with the finished sideways build of Nuzzle on a small and a large iPhone.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
APP=Nuzzle; unpack Nuzzle-side
for ONE in 'se|iPhone SE \(3rd generation\)' 'promax|iPhone \d+ Pro Max'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large
  export SIDE=all
  install Nuzzle-side; run -side NuzzleTests/testRunning; keep running
  limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
