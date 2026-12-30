#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Ammy and Nuzzle on both sides of a small and a large iPhone with iOS 26, for the first row without a title, the buttons and Stop.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-side; APP=Nuzzle; unpack Nuzzle-side
export SIDE=all
for ONE in 'se|iPhone SE \(3rd generation\)' 'promax|iPhone \d+ Pro Max'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large; trust
  APP=Ammy; install Ammy-side; run -ammy AmmyTests/testFirst; install Ammy-side; music; LIMIT=1200 run -ammy AmmyTests/testMain AmmyTests/testEditing; keep ammy
  APP=Nuzzle; install Nuzzle-side; LIMIT=1200 run -nuzzle NuzzleTests/testFirst NuzzleTests/testRunning NuzzleTests/testHeldTurn; keep nuzzle
  limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
