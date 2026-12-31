#!/bin/bash
# LAB (albums-lab, Dec 31, 2026): never merged. Ammy's popup behind Status at the largest text size on the largest iPhone: as it is (next), and with iOS picking its side (edge).
mkdir -p out; exec > >(tee -a out/console-promax.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-next; unpack Ammy-edge
fresh() { settings dark "$2"; install "$1"; music; }
XXXL=accessibility-extra-extra-extra-large
device promax 'iPhone \d+ Pro Max'; settings dark large; trust
# A new simulator's first connections can take minutes.
for I in 1 2 3 4; do fresh Ammy-next large; SIDE=all run -warm AmmyTests/testConnect; grep -q "warm: Ammy is connected" "$OUT/log.txt" && break; done
for V in edge next; do fresh Ammy-$V $XXXL; SIDE=all LIMIT=900 run -$V AmmyTests/testPopupRoom; keep $V; done
limit 60 xcrun simctl shutdown "$UDID"
cat "$OUT/log.txt"
