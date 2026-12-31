#!/bin/bash
# LAB (albums-lab, Dec 31, 2026): never merged. The last build of Ammy: the Status row and its popup at the largest and the regular text size, and the screens that the tests didn't reach on iOS 26.
mkdir -p out; exec > >(tee -a out/console-se.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-final
device se 'iPhone SE \(3rd generation\)'; settings dark large; trust
export SIDE=all
new() { install Ammy-final; music; }
# A new simulator's first connections can take minutes.
for I in 1 2 3 4; do new; run -warm AmmyTests/testConnect; grep -q "warm: Ammy is connected" "$OUT/log.txt" && break; done
new; LIMIT=900 run -regular AmmyTests/testPopup; keep regular
settings dark accessibility-extra-extra-extra-large; new; LIMIT=900 run -side AmmyTests/testLarge
new; LIMIT=900 run -side AmmyTests/testPopupRoom; keep large
new; LIMIT=900 run -twice AmmyTests/testPopupRoom; keep twice
settings dark large; new; LIMIT=1800 run -side AmmyTests/testMain AmmyTests/testEditing; keep side
limit 60 xcrun simctl shutdown "$UDID"
cat "$OUT/log.txt"
