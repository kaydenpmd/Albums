#!/bin/bash
# LAB (albums-lab, Dec 31, 2026): never merged. Ammy's Status row keeps its word in one line at the largest text size on an iPhone SE, also with Bold Text, and the popup still fits.
mkdir -p out; exec > >(tee -a out/console-se.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-oneline
device se 'iPhone SE \(3rd generation\)'; settings dark large; trust
export SIDE=all
new() { install Ammy-oneline; music; }
receiver() { curl -s --max-time 5 --cacert certs/ca.pem "https://$TEST_RUNNER_LAB_HOST/health" > /dev/null || serve; }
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
settings dark large; words -regular
new; LIMIT=900 run -regular AmmyTests/testPopup
# iOS's Bold Text, which simctl has no switch for.
xcrun simctl ui 2>&1 | grep -vE "^$" | head -30
limit 60 xcrun simctl spawn "$UDID" defaults write com.apple.Accessibility EnhancedTextLegibilityEnabled -bool true
limit 90 xcrun simctl shutdown "$UDID"; xcrun simctl boot "$UDID"; limit 300 xcrun simctl bootstatus "$UDID" -b > /dev/null
settings dark large; words -bold
settings dark $XL; words -boldlargest
new; LIMIT=900 run -boldlargest AmmyTests/testPopupRoom; keep boldroom
limit 60 xcrun simctl shutdown "$UDID"
cat "$OUT/log.txt"
# with the same certificate after a restart
