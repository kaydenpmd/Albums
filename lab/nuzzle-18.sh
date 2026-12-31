#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Nuzzle on iOS 18, where its bar has a background: every screen on a small and a large iPhone, upright and on both sides, with what a turn does to a pretend toy that runs. Then upright, before and after it turns sideways. Each part's results get a folder of their own.
for X in sides-nuzzle upright-nuzzle; do
  bash "lab/$X.sh"; mkdir -p "kept/$X"; mv out/* "kept/$X/" 2>/dev/null
  xcrun simctl shutdown all; xcrun simctl delete all
done
mkdir -p out; mv kept/* out/
