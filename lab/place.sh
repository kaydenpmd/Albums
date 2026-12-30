#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Ten ways to keep the same album in the middle when an iPhone turns, in the lab's own app (Host/Place.swift), on a Pro Max and an SE.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
for ONE in 'promax|iPhone \d+ Pro Max' 'se|iPhone SE \(3rd generation\)'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large
  LINK="n r h i p q y t f e" LIMIT=2400 run -ways PlaceTests/testWays; keep ways; limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
