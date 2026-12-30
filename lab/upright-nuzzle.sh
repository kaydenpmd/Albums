#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Nuzzle upright on a small and a large iPhone, before and after it turns sideways, to compare each screen to the pixel, at the regular and at the largest text size.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
APP=Nuzzle; unpack Nuzzle-before Nuzzle-side
build() { [ "$1" = before ] && echo Nuzzle-before || echo Nuzzle-side; }
export SIDE=portrait
for ONE in 'se|iPhone SE \(3rd generation\)' 'promax|iPhone \d+ Pro Max'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large
  for WAY in before after; do install "$(build $WAY)"; LIMIT=1200 run "-nuzzle-$WAY" NuzzleTests/testFirst NuzzleTests/testNoToy NuzzleTests/testDemo NuzzleTests/testToys; done
  settings dark accessibility-extra-extra-extra-large
  for WAY in before after; do install "$(build $WAY)"; run "-nuzzle-$WAY" NuzzleTests/testLarge; done
  limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
