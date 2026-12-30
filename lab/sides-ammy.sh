#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Every screen of Ammy on a small and a large iPhone, upright and on both sides.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-side Ammy-scan
for ONE in 'se|iPhone SE \(3rd generation\)' 'promax|iPhone \d+ Pro Max'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large; trust
  export SIDE=all
  install Ammy-side; run -side AmmyTests/testFirst AmmyTests/testAccess
  install Ammy-side; music; LIMIT=1500 run -side AmmyTests/testMain AmmyTests/testEditing AmmyTests/testFailure AmmyTests/testAddresses; keep side
  install Ammy-scan; music; run -side AmmyTests/testScanner AmmyTests/testAbove
  settings dark accessibility-extra-extra-extra-large; install Ammy-side; music; run -side AmmyTests/testLarge
  limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
