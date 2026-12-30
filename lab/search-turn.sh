#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. A search on both iPhones, which turn with the keyboard up and with it down.
. lab/common.sh
unpack Sideways
device se 'iPhone SE \(3rd generation\)'; settings dark large; install Sideways; run -search ScreensTests/testSearchTurn; keep search; xcrun simctl shutdown "$UDID"
device promax 'iPhone \d+ Pro Max'; settings dark large; install Sideways; run -search ScreensTests/testSearchTurn; keep search
cat out/*/log.txt
