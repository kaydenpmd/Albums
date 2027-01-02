#!/bin/bash
# LAB (albums-lab, Jan 1, 2027): never merged. Ammy's Status words without the popup at the largest text size on an iPhone SE, in the version before (Ammy-before) and in the next release (Ammy-plain), also with Bold Text.
mkdir -p out; exec > >(tee -a out/console-se.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-before Ammy-plain
device se 'iPhone SE \(3rd generation\)'; settings dark large; trust
export SIDE=all
receiver() { curl -s --max-time 5 --cacert certs/ca.pem "https://$TEST_RUNNER_LAB_HOST/health" > /dev/null || serve; }
words() { # APP SUFFIX: every word, with the receiver stopped when the test asks for it
  local HAD; HAD=$(grep -c "WORDS stop the receiver" "$OUT/log.txt"); receiver; install "$1"; music
  ( for I in $(seq 1 900); do [ "$(grep -c "WORDS stop the receiver" "$OUT/log.txt")" -gt "$HAD" ] && { sudo pkill -f lab/receiver/receiver.py; echo "the receiver is stopped"; break; }; sleep 1; done ) &
  local W=$!; LIMIT=900 run "$2" AmmyTests/testWords; kill "$W" 2>/dev/null; keep "words$2"; receiver
}
XL=accessibility-extra-extra-extra-large
# A new simulator's first connections can take minutes.
for I in 1 2 3 4; do install Ammy-plain; music; run -warm AmmyTests/testConnect; grep -q "warm: Ammy is connected" "$OUT/log.txt" && break; done
words Ammy-plain -regular
settings dark $XL; words Ammy-plain -largest; words Ammy-before -beforelargest
# iOS's Bold Text, which simctl has no switch for.
limit 60 xcrun simctl spawn "$UDID" defaults write com.apple.Accessibility EnhancedTextLegibilityEnabled -bool true
limit 90 xcrun simctl shutdown "$UDID"; xcrun simctl boot "$UDID"; limit 300 xcrun simctl bootstatus "$UDID" -b > /dev/null
settings dark $XL; words Ammy-plain -boldlargest
limit 60 xcrun simctl shutdown "$UDID"
cat "$OUT/log.txt"
