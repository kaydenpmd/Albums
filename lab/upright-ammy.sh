#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Ammy upright on a small and a large iPhone, before and after it turns sideways, to compare each screen to the pixel, at the regular and at the largest text size. Then Ammy on an iPad, which has turned all along.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-before Ammy-side
build() { [ "$1" = before ] && echo Ammy-before || echo Ammy-side; }
for ONE in 'se|iPhone SE \(3rd generation\)' 'promax|iPhone \d+ Pro Max'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large; trust
  export SIDE=portrait
  for WAY in before after; do
    install "$(build $WAY)"; run "-ammy-$WAY" AmmyTests/testFirst AmmyTests/testAccess
    install "$(build $WAY)"; music; LIMIT=1200 run "-ammy-$WAY" AmmyTests/testMain AmmyTests/testEditing AmmyTests/testFailure AmmyTests/testAddresses
  done
  settings dark accessibility-extra-extra-extra-large
  for WAY in before after; do install "$(build $WAY)"; music; run "-ammy-$WAY" AmmyTests/testLarge; done
  limit 60 xcrun simctl shutdown "$UDID"
done
device ipad 'iPad mini \(.*\)'; settings dark large; trust
export SIDE=all
for WAY in before after; do install "$(build $WAY)"; music; LIMIT=900 run "-ammy-$WAY" AmmyTests/testMain AmmyTests/testEditing; done
cat out/*/log.txt
