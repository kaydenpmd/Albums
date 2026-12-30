#!/bin/bash
# LAB (albums-lab, Dec 29, 2026): never merged. Every screen of Albums on one iPhone, upright before (the released app) and after (the branch), and the branch on its side. final-se.sh and final-promax.sh name the iPhone.
. lab/common.sh
unpack Albums Sideways
device "$NAME" "$PATTERN"; settings dark large
install Albums; SIDE=portrait LIMIT=900 run -before ScreensTests/testFirst ScreensTests/testScreens
install Sideways; SIDE=portrait LIMIT=900 run -after ScreensTests/testFirst ScreensTests/testScreens; keep after
install Sideways; SIDE=left LIMIT=1100 run -left ScreensTests/testFirst ScreensTests/testScreens; keep left
SIDE=right run -right ScreensTests/testLibrary
run -turn ScreensTests/testTurning; keep turn
ALBUMS=$(grep -oE '[0-9]{9,10}(,[0-9]{9,10})+' .github/workflows/listing-pictures.yml | head -1) run -place ScreensTests/testPlace; keep place
LINK=https://music.apple.com/us/album/1871258329 SHARE=album SIDE=left run -left ShareTests/testShare
settings dark accessibility-extra-extra-extra-large; install Sideways; SIDE=left LIMIT=1100 run -left-ax5 ScreensTests/testFirst ScreensTests/testScreens
cat out/*/log.txt
