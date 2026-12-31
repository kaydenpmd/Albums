#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Nuzzle's slider where an SE's side has it right over Stop, with the page at its top: which part of it takes a finger, with iOS's own room over the buttons and with less. Then a finger that stays on the slider while the phone turns.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
APP=Nuzzle; unpack Nuzzle-side-lab
device se 'iPhone SE \(3rd generation\)'; settings dark large
export SIDE=all; install Nuzzle-side-lab; LIMIT=700 run -top NuzzleTests/testTopOfPage; keep top
install Nuzzle-side-lab; LIMIT=900 run -held NuzzleTests/testHeldTurn; keep held
[ -n "${LIFTS:-}" ] && { export SIDE=portrait; install Nuzzle-side-lab; LIMIT=1700 run -side NuzzleTests/testLift NuzzleTests/testDrags; keep side; }
limit 60 xcrun simctl shutdown "$UDID"
cat out/*/log.txt
exit 0
