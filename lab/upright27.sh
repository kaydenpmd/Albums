#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Ammy and Nuzzle upright on an iPhone SE with iOS 27, before and after they turn sideways, to compare each screen to the pixel. The iOS 26 lab does the same on a large iPhone too.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-before Ammy-side; APP=Nuzzle; unpack Nuzzle-before Nuzzle-side
build() { [ "$2" = before ] && echo "$1-before" || echo "$1-side"; }
device se 'iPhone SE \(3rd generation\)'; settings dark large; trust
export SIDE=portrait
for WAY in before after; do
  APP=Ammy; install "$(build Ammy $WAY)"; run "-ammy-$WAY" AmmyTests/testFirst
  install "$(build Ammy $WAY)"; music; LIMIT=900 run "-ammy-$WAY" AmmyTests/testMain AmmyTests/testEditing
  APP=Nuzzle; install "$(build Nuzzle $WAY)"; LIMIT=900 run "-nuzzle-$WAY" NuzzleTests/testFirst NuzzleTests/testDemo NuzzleTests/testRunning
done
cat out/*/log.txt
