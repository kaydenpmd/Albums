#!/bin/bash
# LAB (albums-lab, Dec 31, 2026): never merged. Whether a double tap of VoiceOver on Ammy's Stop stops, in the bar as it is (0) and with an accessibility content shape (4).
mkdir -p out; exec > >(tee -a out/console-se.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-activate
device se 'iPhone SE \(3rd generation\)'; settings dark large; trust
new() { install Ammy-activate; music; }
# A new simulator's first connections can take minutes.
for I in 1 2 3 4; do new; run -warm AmmyTests/testConnect; grep -q "warm: Ammy is connected" "$OUT/log.txt" && break; done
export TEST_RUNNER_LAB_BARS=0,4
settings dark accessibility-extra-extra-extra-large; new; LIMIT=600 run -largest AmmyTests/testActivate; keep activate-largest
settings dark large; new; LIMIT=600 run -regular AmmyTests/testActivate; keep activate-regular
limit 60 xcrun simctl shutdown "$UDID"
cat "$OUT/log.txt"
