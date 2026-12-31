#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. nuzzle-18.sh on the large iPhone. The small one had its run, and has only the App Analytics page here.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
APP=Nuzzle; unpack Nuzzle-before Nuzzle-side
export SIDE=all
device se 'iPhone SE \(3rd generation\)'; settings dark large
install Nuzzle-side; run -side NuzzleTests/testFirst; limit 60 xcrun simctl shutdown "$UDID"
device promax 'iPhone \d+ Pro Max'; settings dark large
install Nuzzle-side; run -side NuzzleTests/testRunning; keep running
install Nuzzle-side; LIMIT=1500 run -side NuzzleTests/testFirst NuzzleTests/testNoToy NuzzleTests/testDemo; keep screens
export SIDE=portrait
for WAY in before side; do install Nuzzle-$WAY; LIMIT=1200 run "-nuzzle-$WAY" NuzzleTests/testFirst NuzzleTests/testNoToy NuzzleTests/testDemo NuzzleTests/testToys; done
cat out/*/log.txt
exit 0
