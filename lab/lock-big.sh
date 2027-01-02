#!/bin/bash
# LAB (albums-lab, Jan 1, 2027): never merged. The Lock Screen's card on the largest iPhone and on an iPad.
mkdir -p out; exec > >(tee -a out/console-lock-big.txt) 2>&1
. lab/lock-common.sh
device promax 'iPhone \d+ Pro Max'; card $SIZES
device ipad 'iPad Pro 11-inch \(M\d+\)'; card $SIZES
cat out/*/log.txt
