#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. A tap on Ammy's Key while Address is edited, before and after a letter is typed, on both sides of an iPhone SE and an iPhone 17 Pro and upright. Each finger goes to a place on the screen.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-side
export SIDE=all
for ONE in 'se|iPhone SE \(3rd generation\)' 'pro|iPhone 17 Pro'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large; trust
  install Ammy-side; music; LIMIT=1100 run -side AmmyTests/testKeyTaps; keep typing
  limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
