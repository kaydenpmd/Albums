#!/bin/bash
# LAB (albums-lab, Dec 31, 2026): never merged. Every screen of the Ammy that would be released, on the largest iPhone, upright and on both sides: what sides-ammy.sh and ammy-rest.sh show.
mkdir -p out; exec > >(tee -a out/console-promax.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-last
device promax 'iPhone \d+ Pro Max'; settings dark large; trust
export SIDE=all
new() { install Ammy-last; music; }
# A new simulator's first connections can take minutes.
for I in 1 2 3 4; do new; run -warm AmmyTests/testConnect; grep -q "warm: Ammy is connected" "$OUT/log.txt" && break; done
new; LIMIT=1500 run -side AmmyTests/testMain AmmyTests/testEditing; keep side
new; LIMIT=700 run -side AmmyTests/testTurnTyping
new; LIMIT=900 run -side AmmyTests/testKeyTaps; keep typing
new; LIMIT=1200 run -side AmmyTests/testFailure AmmyTests/testAddresses
install Ammy-last; run -side AmmyTests/testFirst
install Ammy-last; LIMIT=500 run -side AmmyTests/testScanner AmmyTests/testAccess; keep rest
settings dark accessibility-extra-extra-extra-large; new; LIMIT=900 run -side AmmyTests/testLarge
new; LIMIT=900 run -side AmmyTests/testPopupRoom; keep large
limit 60 xcrun simctl shutdown "$UDID"
cat "$OUT/log.txt"
