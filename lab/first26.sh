#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Typing in Ammy, and then a finger that stays on Nuzzle's slider. One Mac does both, because GitHub has few tonight. Each one's results get a folder of their own.
for X in typing-26 held; do
  bash "lab/$X.sh"; mkdir -p "kept/$X"; mv out/* "kept/$X/" 2>/dev/null
  xcrun simctl shutdown all; xcrun simctl delete all
done
mkdir -p out; mv kept/* out/
