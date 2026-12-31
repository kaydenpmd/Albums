#!/bin/bash
# LAB (albums-lab, Dec 31, 2026): never merged. What VoiceOver finds where Ammy's buttons are, with each way of giving the buttons to it.
mkdir -p out; exec > >(tee -a out/console-se.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-axhit
device se 'iPhone SE \(3rd generation\)'; settings dark large; trust
new() { install Ammy-axhit; music; }
# A new simulator's first connections can take minutes.
for I in 1 2 3 4; do new; run -warm AmmyTests/testConnect; grep -q "warm: Ammy is connected" "$OUT/log.txt" && break; done
export TEST_RUNNER_LAB_BARS=0,1,2,3,4,5
settings dark accessibility-extra-extra-extra-large; new; LIMIT=1500 run -largest AmmyTests/testHitPoints; keep bars-largest
settings dark large; new; LIMIT=1500 run -regular AmmyTests/testHitPoints; keep bars-regular
limit 60 xcrun simctl shutdown "$UDID"
cat "$OUT/log.txt"
