#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Ammy and Nuzzle on an iPhone Duo, for the size classes that iOS gives them there, which each app writes to its log. It ends at once when this Xcode has no iPhone Duo.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
xcrun simctl list devicetypes | grep 'iPhone'
xcrun simctl list devicetypes | grep -q 'iPhone Duo' || { echo "no iPhone Duo here"; exit 0; }
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-side; APP=Nuzzle; unpack Nuzzle-side
device duo 'iPhone Duo.*'; settings dark large; trust
export SIDE=all
APP=Ammy; install Ammy-side; music; LIMIT=900 run -side AmmyTests/testMain AmmyTests/testEditing; keep ammy
APP=Nuzzle; install Nuzzle-side; LIMIT=900 run -side NuzzleTests/testRunning; keep nuzzle
cat out/*/log.txt
