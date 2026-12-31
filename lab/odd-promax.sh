#!/bin/bash
# LAB (albums-lab, Dec 31, 2026): never merged. Two odd things on the largest iPhone: a tap on Status at the page's end that opens nothing, and the page that goes back to Key by itself on a side.
mkdir -p out; exec > >(tee -a out/console-promax.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-word
device promax 'iPhone \d+ Pro Max'; settings dark large; trust
export SIDE=all
new() { install Ammy-word; music; }
# A new simulator's first connections can take minutes.
for I in 1 2 3 4; do new; run -warm AmmyTests/testConnect; grep -q "warm: Ammy is connected" "$OUT/log.txt" && break; done
new; LIMIT=900 film drags AmmyTests/testSideDrags; keep drags
new; LIMIT=1500 run -regular AmmyTests/testEditing; keep editing
settings dark accessibility-extra-extra-extra-large; new; LIMIT=900 run -largest AmmyTests/testHighTap; keep high
limit 60 xcrun simctl shutdown "$UDID"
cat "$OUT/log.txt"
