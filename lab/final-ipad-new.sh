#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. What's new in Albums on an iPad, with the last build: the arrow keys and Return, the pointer, links and albums dragged from one app to the other, Safari in a window beside Albums, and a window that changes its size.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
DEVDIR=$(xcode-select -p)
MORE=$(grep -oE '[0-9]{9,10}(,[0-9]{9,10})+' .github/workflows/listing-pictures.yml | head -1)
KIT=$(ls -d "$DEVDIR/../SharedFrameworks/SimulatorKit.framework/SimulatorKit" "$DEVDIR/Library/PrivateFrameworks/SimulatorKit.framework/SimulatorKit" 2>/dev/null | head -1)
clang -fno-objc-arc -framework Foundation -Wl,-rpath,"$DEVDIR/../SharedFrameworks" -Wl,-rpath,"$DEVDIR/../Frameworks" -Wl,-rpath,"$DEVDIR/Library/PrivateFrameworks" -o simkeys lab/simkeys.m || echo "couldn't build simkeys"
unpack Sideways
device ipad 'iPad Air 11-inch \(M\d+\)'; settings dark large; install Sideways


echo "== what a dragged link is as data"
limit 90 xcrun simctl install "$UDID" lab/dd/Build/Products/Debug-iphonesimulator/Host.app; limit 60 xcrun simctl launch "$UDID" com.local.albumslabhost -place n; sleep 8; keep linkdata; cut -c1-330 "$OUT"/kept-linkdata/*grid.log | head -20
limit 30 xcrun simctl terminate "$UDID" com.local.albumslabhost

albums_log() { find "$HOME/Library/Developer/CoreSimulator/Devices/$UDID/data/Containers/Shared/AppGroup" -name albums.log 2>/dev/null | head -1; }
picture() { limit 90 xcrun simctl io "$UDID" screenshot "$OUT/$1.png" > /dev/null 2>&1; }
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

echo "== the pointer"
limit 400 ./simkeys "$DEVDIR" "$KIT" "$UDID" service IndigoHIDMessageToCreatePointerService service IndigoHIDMessageToCreateMouseService hold 380 & SERVICES=$!
sleep 4; install Sideways; film pointer KeysTests/testPointer; film held KeysTests/testPointerHeld; keep pointer
kill $SERVICES 2>/dev/null

switcher() { # Opens the app or the page that a test names, after so many seconds
  local WAIT_FOR WHAT; while sleep 0.2; do
    [ -s "$OUT/switch" ] || continue
    sleep 0.1; read -r WAIT_FOR WHAT < "$OUT/switch"; rm -f "$OUT/switch"; sleep "$WAIT_FOR"
    case $WHAT in http*) limit 30 xcrun simctl openurl "$UDID" "$WHAT";; *) limit 30 xcrun simctl launch "$UDID" "$WHAT" > /dev/null;; esac; echo "$(date +%T) $WHAT came to the front"
  done
}
switcher & SWITCHER=$!
echo "== a drag from one app to the other"
run -setup SetupTests/testFullScreenApps
install Sideways; LIMIT=1000 film across DragTests/testDragAcross; keep across
film chosen DragTests/testDragChosen

echo "== Safari in a window beside Albums"
mkdir -p page; cat > page/links.html <<'HTML'
<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><meta name="color-scheme" content="dark"><title>Links</title>
<style>body{font:-apple-system-body;margin:20px}a{display:block;margin:0 0 24px;padding:36px 20px;border-radius:12px;background:#1c1c1e;color:#0a84ff;font-size:24px}</style>
<a href="https://music.apple.com/us/album/1710637196">An album</a>
<a href="https://music.apple.com/us/album/1440881047?i=1440881710">A song</a>
<a href="https://www.apple.com/">A web page</a></html>
HTML
python3 -m http.server 8123 --bind 127.0.0.1 --directory page > "$OUT/server.txt" 2>&1 & SERVER=$!
run -setup SetupTests/testWindowedApps
LIMIT=700 film beside DragTests/testBesideSafari; keep beside
kill $SWITCHER $SERVER 2>/dev/null

echo "== a window that changes its size"
install Sideways; ALBUMS="$MORE" run -window DragTests/testWindowPlace; keep window
cat out/*/log.txt
