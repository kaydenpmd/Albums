#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. A finger that stays on Nuzzle's slider while a small and a large iPhone turn, while the toy goes and comes back and while its levels go to 0, and one that takes the slider where it's right over Stop. Then lift.sh's lifts and drags. All with the finished sideways build plus log lines of what iOS gives the slider, and the app's own pretend toy.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
APP=Nuzzle; unpack Nuzzle-side-lab
for ONE in 'se|iPhone SE \(3rd generation\)' 'promax|iPhone \d+ Pro Max'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large
  export SIDE=all; install Nuzzle-side-lab; LIMIT=900 run -held NuzzleTests/testHeldTurn; keep held
  install Nuzzle-side-lab; LIMIT=700 run -top NuzzleTests/testScrollOnSide NuzzleTests/testTopOfPage; keep top
  export SIDE=portrait; install Nuzzle-side-lab; LIMIT=700 run -rest NuzzleTests/testHeld; keep rest
  install Nuzzle-side-lab; LIMIT=1700 run -side NuzzleTests/testLift NuzzleTests/testDrags; keep side
  limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
