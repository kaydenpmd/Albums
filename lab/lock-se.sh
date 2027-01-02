#!/bin/bash
# LAB (albums-lab, Jan 1, 2027): never merged. The Lock Screen's card on an iPhone SE.
mkdir -p out; exec > >(tee -a out/console-lock-se.txt) 2>&1
. lab/lock-common.sh
device se 'iPhone SE \(3rd generation\)'; card $SIZES
cat out/*/log.txt
