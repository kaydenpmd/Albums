#!/bin/bash
# LAB (albums-lab, Jan 1, 2027): never merged. Ammy's list under Status on an iPhone SE, at the regular and at the largest text size, with one endpoint and with more.
mkdir -p out; exec > >(tee -a out/console-se.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-list
device se 'iPhone SE \(3rd generation\)'; settings dark large; trust
# A new simulator's first connections can take minutes.
for I in 1 2 3 4; do install Ammy-list; music; run -warm AmmyTests/testConnect; grep -q "warm: Ammy is connected" "$OUT/log.txt" && break; done
list() { export SIDE=$2 TEST_RUNNER_LAB_LISTS=$3; LIMIT=1500 run "$1" AmmyTests/testList; keep "list$1"; }
list -dark all 3,3r
list -darkup portrait 1,2,4,2l
settings light large; list -light portrait 3r
settings dark accessibility-extra-extra-extra-large; list -largest all 3r
list -largestup portrait 1,2l
limit 60 xcrun simctl shutdown "$UDID"
cat "$OUT/log.txt"
