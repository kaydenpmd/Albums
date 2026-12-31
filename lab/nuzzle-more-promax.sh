#!/bin/bash
# LAB (albums-lab, Dec 31, 2026): never merged. The parts of Nuzzle's pages on a side that nuzzle-rest.sh never showed, because its drags started on the buttons or beside them: the largest text size, and the other pretend toys, on the largest iPhone.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
APP=Nuzzle; unpack Nuzzle-next
device promax 'iPhone \d+ Pro Max'; settings dark large; export SIDE=all
install Nuzzle-next; LIMIT=1200 run -side NuzzleTests/testToys
settings dark accessibility-extra-extra-extra-large; install Nuzzle-next; LIMIT=1200 run -side NuzzleTests/testLarge
cat out/*/log.txt
