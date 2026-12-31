#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. The lifts and drags of lift.sh with the release's slider fix (fa5afb6) on a large iPhone alone. The small one had its run.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
APP=Nuzzle; unpack Nuzzle-fix-lab
device promax 'iPhone \d+ Pro Max'; settings dark large
export SIDE=portrait; install Nuzzle-fix-lab; LIMIT=1700 run -fix NuzzleTests/testLift NuzzleTests/testDrags; keep fix
limit 60 xcrun simctl shutdown "$UDID"
cat out/*/log.txt
exit 0
