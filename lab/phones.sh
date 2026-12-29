#!/bin/bash
# LAB (albums-lab, Dec 29, 2026): never merged. Every screen of Albums on a small and a large iPhone, upright and on its side: before (12232ef) and after (the branch sideways-ipad).
. lab/common.sh
unpack Albums Sideways
for D in 'se|iPhone SE \(3rd generation\)' 'promax|iPhone \d+ Pro Max'; do
  device "${D%%|*}" "${D#*|}"; settings dark large
  install Albums; SIDE=portrait LIMIT=900 run -before ScreensTests/testFirst ScreensTests/testScreens
  install Sideways; SIDE=left LIMIT=900 run -after ScreensTests/testFirst; SIDE=portrait LIMIT=900 run -after ScreensTests/testScreens
  SIDE=left LIMIT=900 run -left ScreensTests/testScreens
  SIDE=right run -right ScreensTests/testLibrary
  run -turn ScreensTests/testTurning
  LINK=https://music.apple.com/us/album/1452859406 SHARE=album SIDE=left run -left ShareTests/testShare
  keep Sideways
  settings dark accessibility-extra-extra-extra-large; install Sideways; SIDE=left LIMIT=900 run -left-ax5 ScreensTests/testFirst ScreensTests/testScreens
  LINK=https://music.apple.com/us/album/1452859406 SHARE=album SIDE=left run -left-ax5 ShareTests/testShare
  limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
