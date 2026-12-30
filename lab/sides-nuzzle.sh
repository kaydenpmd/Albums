#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Every screen of Nuzzle on a small and a large iPhone, upright and on both sides, and what a turn does to a pretend toy that runs.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
APP=Nuzzle; unpack Nuzzle-side
for ONE in 'se|iPhone SE \(3rd generation\)' 'promax|iPhone \d+ Pro Max'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large
  export SIDE=all
  install Nuzzle-side; run -side NuzzleTests/testRunning NuzzleTests/testHeldTurn NuzzleTests/testHeldTurnThread; keep running
  install Nuzzle-side; LIMIT=1500 run -side NuzzleTests/testFirst NuzzleTests/testNoToy NuzzleTests/testDemo NuzzleTests/testToys; keep screens
  settings dark accessibility-extra-extra-extra-large; install Nuzzle-side; run -side NuzzleTests/testLarge
  limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
