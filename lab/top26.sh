#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Nuzzle on its side: whether the page scrolls there, from which places, and which part of the slider takes a finger where an SE has it right over Stop. Then a finger that stays on the slider while the phone turns. The lab build logs which view each finger is on and where the page is.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
APP=Nuzzle; unpack Nuzzle-side-lab
for ONE in 'se|iPhone SE \(3rd generation\)' "$@"; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large
  export SIDE=all; install Nuzzle-side-lab; LIMIT=900 run -top NuzzleTests/testScrollOnSide NuzzleTests/testTopOfPage; keep top
  install Nuzzle-side-lab; LIMIT=900 run -held NuzzleTests/testHeldTurn; keep held
  [ -n "${LIFTS:-}" ] && { export SIDE=portrait; install Nuzzle-side-lab; LIMIT=1700 run -side NuzzleTests/testLift NuzzleTests/testDrags; keep side; }
  limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
exit 0
