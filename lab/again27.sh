#!/bin/bash
# LAB (albums-lab, Dec 31, 2026): never merged. Where a field ends up when it's tapped after the address was edited, on a large iPhone at the largest text size in the base and in the finished build, and on a small one in the finished build at the regular and the largest size. Then the large one's pictures of Ammy sending, and a turn while the address is edited, which the run before couldn't start.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-before Ammy-side
again() { # BUILD SIDE SIZE NAME
  settings dark "$3"; install "Ammy-$1"; music; SIDE=$2 LIMIT=900 run "-$4" AmmyTests/testTapAgain; keep "$4"
}
XXXL=accessibility-extra-extra-extra-large
device promax 'iPhone \d+ Pro Max'; settings dark large; trust
# This simulator's first connections take minutes.
for I in 1 2 3 4; do install Ammy-side; music; SIDE=all run -warm AmmyTests/testConnect; grep -q "warm: Ammy is connected" "$OUT/log.txt" && break; done
again side all $XXXL again-side; again before portrait $XXXL again-before
settings dark large; install Ammy-side; music; SIDE=all LIMIT=700 run -side AmmyTests/testTurnTyping; keep typing
install Ammy-side; music; SIDE=all LIMIT=900 run -side AmmyTests/testMain
limit 60 xcrun simctl shutdown "$UDID"
device se 'iPhone SE \(3rd generation\)'; settings dark large; trust
install Ammy-side; music; SIDE=all run -warm AmmyTests/testConnect
again side all large again-regular; again side all $XXXL again-largest
limit 60 xcrun simctl shutdown "$UDID"
cat out/*/log.txt
