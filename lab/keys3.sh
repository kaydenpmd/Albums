#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. The arrow keys and Return in Albums on an iPad while nothing is being chosen. In final-keys.sh the Tab key stayed down there, because a time limit stopped simkeys between down and up.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
DEVDIR=$(xcode-select -p)
MORE=$(grep -oE '[0-9]{9,10}(,[0-9]{9,10})+' .github/workflows/listing-pictures.yml | head -1)
KIT=$(ls -d "$DEVDIR/../SharedFrameworks/SimulatorKit.framework/SimulatorKit" "$DEVDIR/Library/PrivateFrameworks/SimulatorKit.framework/SimulatorKit" 2>/dev/null | head -1)
clang -fno-objc-arc -framework Foundation -Wl,-rpath,"$DEVDIR/../SharedFrameworks" -Wl,-rpath,"$DEVDIR/../Frameworks" -Wl,-rpath,"$DEVDIR/Library/PrivateFrameworks" -o simkeys lab/simkeys.m || echo "couldn't build simkeys"
unpack Sideways
device ipad 'iPad Air 11-inch \(M\d+\)'; settings dark large; install Sideways

albums_log() { find "$HOME/Library/Developer/CoreSimulator/Devices/$UDID/data/Containers/Shared/AppGroup" -name albums.log 2>/dev/null | head -1; }
picture() { limit 30 xcrun simctl io "$UDID" screenshot "$OUT/$1.png" > /dev/null 2>&1; }
code() { case $1 in tab) echo 43;; return) echo 40;; escape) echo 41;; right) echo 79;; left) echo 80;; down) echo 81;; up) echo 82;; esac; }
press() { echo "$(date -u +%H:%M:%S) KEY $1"; limit 20 ./simkeys "$DEVDIR" "$KIT" "$UDID" key "$(code "$1")" || echo "simkeys: $?"; sleep 1; }
on() { grep -E 'keyboard is on|Return pressed|opened|opening' "$(albums_log)" | tail -1 | cut -c1-150; }
keys() { local N=$1 K I=0; shift; for K in "$@"; do I=$((I + 1)); press "$K"; echo "   $(on)"; picture "$N-$(printf %02d $I)-$K"; done; }
start() { limit 30 xcrun simctl terminate "$UDID" com.local.albums 2>/dev/null; limit 60 xcrun simctl launch "$UDID" com.local.albums -ShareLog NO -demoAlbumIDs "$MORE"; sleep "$1"; limit 30 ./simkeys "$DEVDIR" "$KIT" "$UDID" attach; sleep 2; }

echo "== the arrow keys, and Return"
start 35; picture library
keys arrows tab right right right down down down down down down down down down left up up
keys open return; sleep 8; picture opened
xcrun simctl listapps "$UDID" > /dev/null; limit 30 xcrun simctl terminate "$UDID" com.apple.mobilesafari 2>/dev/null
echo "== Tab out of the albums and back"
start 15; keys tabs tab down tab tab tab
echo "== a key held down for a moment, as iPadOS repeats it"
start 15; keys again tab; for I in 1 2 3 4 5 6; do limit 20 ./simkeys "$DEVDIR" "$KIT" "$UDID" key 81; done; sleep 1; echo "   $(on)"; picture again-down-6
keep keys
grep -hE 'keyboard is on|Return pressed|open' "$(albums_log)" | cut -c1-160
limit 30 ./simkeys "$DEVDIR" "$KIT" "$UDID" detach
