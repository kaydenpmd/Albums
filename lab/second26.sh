#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Both apps upright, before and after they turn sideways. One Mac does both, because GitHub has few tonight. Each one's results get a folder of their own.
for X in upright-nuzzle upright-ammy; do
  bash "lab/$X.sh"; mkdir -p "kept/$X"; mv out/* "kept/$X/" 2>/dev/null
  xcrun simctl shutdown all; xcrun simctl delete all
done
mkdir -p out; mv kept/* out/
