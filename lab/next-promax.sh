#!/bin/bash
# LAB (albums-lab, Dec 31, 2026): never merged. Ammy as it would be released next, on the largest iPhone: the popup behind Status upright and on both sides, and the address and the key tapped again after an edit, now that Ammy's own scroll no longer runs with the keyboard.
mkdir -p out; exec > >(tee -a out/console-promax.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-next
fresh() { settings dark "$1"; install Ammy-next; music; }
popup() { fresh "$1"; SIDE=all LIMIT=700 run "-$2" AmmyTests/testPopup; keep "$2"; }
again() { fresh "$1"; SIDE=$2 LIMIT=900 run "-$3" AmmyTests/testTapAgain; keep "$3"; }
XXXL=accessibility-extra-extra-extra-large
device promax 'iPhone \d+ Pro Max'; settings dark large; trust
# This simulator's first connections take minutes.
for I in 1 2 3 4; do fresh large; SIDE=all run -warm AmmyTests/testConnect; grep -q "warm: Ammy is connected" "$OUT/log.txt" && break; done
popup large regular; popup $XXXL largest
again $XXXL portrait again-1; again $XXXL all again-2; again large portrait again-regular
limit 60 xcrun simctl shutdown "$UDID"
cat "$OUT/log.txt"
