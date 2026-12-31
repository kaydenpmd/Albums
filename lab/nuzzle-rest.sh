#!/bin/bash
# LAB (albums-lab, Dec 31, 2026): never merged. What sides-nuzzle.sh leaves out of Nuzzle's finished build, on a small and a large iPhone, upright and on both sides: the other pretend toys, and the largest text size.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
APP=Nuzzle; unpack Nuzzle-side
for ONE in 'se|iPhone SE \(3rd generation\)' 'promax|iPhone \d+ Pro Max'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large
  export SIDE=all
  install Nuzzle-side; LIMIT=900 run -side NuzzleTests/testToys
  settings dark accessibility-extra-extra-extra-large; install Nuzzle-side; LIMIT=900 run -side NuzzleTests/testLarge
  limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
