#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Typing in Ammy's Address and Key, upright and on both sides of an iPhone SE and an iPhone 17 Pro, with a tap on Key while Address is edited, before and after a letter is typed.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-side
export SIDE=all
for ONE in 'se|iPhone SE \(3rd generation\)' 'pro|iPhone 17 Pro'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large; trust
  install Ammy-side; music; LIMIT=900 run -side AmmyTests/testEditing; keep typing
  limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
