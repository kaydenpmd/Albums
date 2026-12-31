#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Three scripts in one step, because the job has four steps for scripts. Each one's results get a folder of their own.
for X in upright27 duo lift-fix-promax; do
  bash "lab/$X.sh"; mkdir -p "kept/$X"; mv out/* "kept/$X/" 2>/dev/null
  xcrun simctl shutdown all; xcrun simctl delete all
done
mkdir -p out; mv kept/* out/
