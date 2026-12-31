#!/bin/bash
# LAB (albums-lab, Dec 31, 2026): never merged. How many taps on Stop and Start never come to Ammy on an iPhone SE, in the branch that turns sideways and in the version that's out.
mkdir -p out; exec > >(tee -a out/console-se.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-oneline Ammy-before
device se 'iPhone SE \(3rd generation\)'; settings dark large; trust
export SIDE=all
NAME=Ammy-oneline
new() { install $NAME; music; }
receiver() { curl -s --max-time 5 --cacert certs/ca.pem "https://$TEST_RUNNER_LAB_HOST/health" > /dev/null || serve; }
follow() { # Stops and starts the receiver each time the test's log asks for it
  local SEEN N; SEEN=$(grep -cE "WORDS (stop|start) the receiver" "$OUT/log.txt")
  while sleep 1; do
    N=$(grep -cE "WORDS (stop|start) the receiver" "$OUT/log.txt"); [ "$N" -gt "$SEEN" ] || continue; SEEN=$N
    if grep -E "WORDS (stop|start) the receiver" "$OUT/log.txt" | tail -n 1 | grep -q "WORDS stop"; then sudo pkill -f lab/receiver/receiver.py; else serve > /dev/null; fi
  done
}
stops() { # WHAT SUFFIX
  local W; receiver; new; follow & W=$!
  TEST_RUNNER_LAB_STOPS=$1 LIMIT=1200 run "-$1$2" AmmyTests/testStops; kill "$W" 2>/dev/null; keep "stops-$1$2"; receiver
}
XL=accessibility-extra-extra-extra-large
# A new simulator's first connections can take minutes.
for I in 1 2 3 4; do new; run -warm AmmyTests/testConnect; grep -q "warm: Ammy is connected" "$OUT/log.txt" && break; done
settings dark $XL; for W in turn reconnecting pull none; do stops $W -next; done
settings dark large; stops turn -nextregular
NAME=Ammy-before; settings dark $XL; for W in pull reconnecting none; do stops $W -released; done
limit 60 xcrun simctl shutdown "$UDID"
cat "$OUT/log.txt"
