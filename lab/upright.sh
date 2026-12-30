#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Ammy and Nuzzle upright on a small and a large iPhone, before and after they turn sideways, to compare each screen to the pixel, at the regular and at the largest text size. Then Ammy on an iPad, which has turned all along.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-before Ammy-side; APP=Nuzzle; unpack Nuzzle-before Nuzzle-side
build() { [ "$1" = before ] && echo before || echo side; }
for ONE in 'se|iPhone SE \(3rd generation\)' 'promax|iPhone \d+ Pro Max'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large; trust
  export SIDE=portrait
  for WAY in before after; do
    APP=Ammy; install "Ammy-$(build $WAY)"; run "-ammy-$WAY" AmmyTests/testFirst AmmyTests/testAccess
    install "Ammy-$(build $WAY)"; music; LIMIT=1200 run "-ammy-$WAY" AmmyTests/testMain AmmyTests/testEditing AmmyTests/testFailure AmmyTests/testAddresses
    APP=Nuzzle; install "Nuzzle-$(build $WAY)"; LIMIT=1200 run "-nuzzle-$WAY" NuzzleTests/testFirst NuzzleTests/testNoToy NuzzleTests/testDemo NuzzleTests/testToys
  done
  settings dark accessibility-extra-extra-extra-large
  for WAY in before after; do
    APP=Ammy; install "Ammy-$(build $WAY)"; music; run "-ammy-$WAY" AmmyTests/testLarge
    APP=Nuzzle; install "Nuzzle-$(build $WAY)"; run "-nuzzle-$WAY" NuzzleTests/testLarge
  done
  limit 60 xcrun simctl shutdown "$UDID"
done
device ipad 'iPad mini \(.*\)'; settings dark large; trust
export SIDE=all; APP=Ammy
for WAY in before after; do install "Ammy-$(build $WAY)"; music; LIMIT=900 run "-ammy-$WAY" AmmyTests/testMain AmmyTests/testEditing; done
cat out/*/log.txt
