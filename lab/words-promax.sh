#!/bin/bash
# LAB (albums-lab, Dec 31, 2026): never merged. Ammy's Status row keeps its word in one line at the largest text size on the largest iPhone, and the popup opens wherever the row is.
mkdir -p out; exec > >(tee -a out/console-promax.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-oneline
device promax 'iPhone \d+ Pro Max'; settings dark large; trust
export SIDE=all
new() { install Ammy-oneline; music; }
receiver() { curl -s --max-time 5 --cacert certs/ca.pem "https://$TEST_RUNNER_LAB_HOST/health" > /dev/null || . lab/ammy-receiver.sh; }
words() { # SUFFIX: every word, with the receiver stopped when the test asks for it
  local HAD; HAD=$(grep -c "WORDS stop the receiver" "$OUT/log.txt"); receiver; new
  ( for I in $(seq 1 900); do [ "$(grep -c "WORDS stop the receiver" "$OUT/log.txt")" -gt "$HAD" ] && { sudo pkill -f lab/receiver/receiver.py; echo "the receiver is stopped"; break; }; sleep 1; done ) &
  local W=$!; LIMIT=900 run "$1" AmmyTests/testWords; kill "$W" 2>/dev/null; keep "words$1"; receiver
}
XL=accessibility-extra-extra-extra-large
# A new simulator's first connections can take minutes.
for I in 1 2 3 4; do new; run -warm AmmyTests/testConnect; grep -q "warm: Ammy is connected" "$OUT/log.txt" && break; done
settings dark $XL; words -largest
new; LIMIT=900 run -largest AmmyTests/testPopupRoom; keep room
new; LIMIT=900 run -twice AmmyTests/testPopupRoom; keep twice
settings dark large; new; LIMIT=900 run -regular AmmyTests/testPopup
new; LIMIT=1500 run -regular AmmyTests/testEditing; keep editing
limit 60 xcrun simctl shutdown "$UDID"
cat "$OUT/log.txt"
