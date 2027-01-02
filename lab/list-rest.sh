#!/bin/bash
# LAB (albums-lab, Jan 1, 2027): never merged. Ammy's list under Status on the largest iPhone and on an iPad.
mkdir -p out; exec > >(tee -a out/console-rest.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-list
warm() { trust; for I in 1 2 3 4; do install Ammy-list; music; run -warm AmmyTests/testConnect; grep -q "warm: Ammy is connected" "$OUT/log.txt" && break; done; }
list() { export SIDE=$2 TEST_RUNNER_LAB_LISTS=$3; LIMIT=1500 run "$1" AmmyTests/testList; keep "list$1"; }
device promax 'iPhone \d+ Pro Max'; settings dark large; warm
list -dark all 3r
list -darkup portrait 6
settings dark accessibility-extra-extra-extra-large; list -largest portrait 3r
limit 60 xcrun simctl shutdown "$UDID"
device ipad 'iPad Pro 11-inch \(M\d+\)'; settings dark large; warm
list -dark all 3r
limit 60 xcrun simctl shutdown "$UDID"
cat out/*/log.txt
