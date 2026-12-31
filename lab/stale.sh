#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Where iOS draws the thumb of Nuzzle's slider after turns and Stop, on a small and a large iPhone, with a lab-only build that logs iOS's sliders and has four ways to keep the thumb at its level.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
APP=Nuzzle; unpack Nuzzle-lab
export SIDE=all
for ONE in 'se|iPhone SE \(3rd generation\)' 'promax|iPhone \d+ Pro Max'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large
  install Nuzzle-lab; LIMIT=2400 run -stale NuzzleTests/testStale; keep stale
  limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
