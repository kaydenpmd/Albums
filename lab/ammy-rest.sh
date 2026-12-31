#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. What sides-ammy.sh leaves out of Ammy's finished build, on a large and a small iPhone, upright and on both sides: a turn while the address is edited, the taps on Key, a failure with its alert and History, the addresses that need an answer, the scanner, iOS's question about Apple Music and the largest text size. The large one has the main screen again, while Ammy sends.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-side
for ONE in 'promax|iPhone \d+ Pro Max' 'se|iPhone SE \(3rd generation\)'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large; trust
  export SIDE=all
  install Ammy-side; music; run -warm AmmyTests/testConnect
  if [ "$TAG" = promax ]; then install Ammy-side; music; LIMIT=900 run -side AmmyTests/testMain; fi
  install Ammy-side; music; LIMIT=700 run -side AmmyTests/testTurnTyping
  install Ammy-side; music; LIMIT=900 run -side AmmyTests/testKeyTaps; keep typing
  install Ammy-side; music; LIMIT=1200 run -side AmmyTests/testFailure AmmyTests/testAddresses
  install Ammy-side; LIMIT=500 run -side AmmyTests/testScanner AmmyTests/testAccess; keep rest
  settings dark accessibility-extra-extra-extra-large; install Ammy-side; music; LIMIT=900 run -side AmmyTests/testLarge
  limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
