#!/bin/bash
# LAB (albums-lab, Dec 29, 2026): never merged. An iPad with a keyboard that stays attached, a pointer and two windows: which kind of grid the arrow keys move through, and Albums as it is. The keys come from outside the simulator, because XCUITest's typeKey attaches a keyboard for each key alone.
. lab/common.sh
DEVDIR=$(xcode-select -p); HOST=com.local.albumslabhost; WAY=none
MORE=$(grep -oE '[0-9]{9,10}(,[0-9]{9,10})+' .github/workflows/listing-pictures.yml | head -1); echo "$(echo "$MORE" | tr ',' '\n' | wc -l) albums"
KIT=$(ls -d "$DEVDIR/../SharedFrameworks/SimulatorKit.framework/SimulatorKit" "$DEVDIR/Library/PrivateFrameworks/SimulatorKit.framework/SimulatorKit" 2>/dev/null | head -1); echo "SimulatorKit: $KIT"
clang -fno-objc-arc -framework Foundation -Wl,-rpath,"$DEVDIR/../SharedFrameworks" -Wl,-rpath,"$DEVDIR/../Frameworks" -Wl,-rpath,"$DEVDIR/Library/PrivateFrameworks" -o simkeys lab/simkeys.m || echo "couldn't build simkeys"
clang -framework ApplicationServices -framework Foundation -o mouse lab/mouse.m || echo "couldn't build mouse"
unpack Sideways
device ipad 'iPad Air 11-inch \(M\d+\)'; settings dark large
{ dyld_info -exports "$KIT" | grep -iE 'indigo|hid'; ls "$DEVDIR/Applications" "$DEVDIR/../Applications"; } > "$OUT/indigo.txt" 2>&1
{ xcrun simctl help; xcrun simctl help ui; xcrun simctl help io; xcrun devicectl --help; xcrun devicectl help device; } > "$OUT/tools-help.txt" 2>&1

# Two windows, before anything changes how the iPad shows apps.
install Sideways; film home DragTests/testDragToHomeScreen; keep home
install Sideways; LIMIT=700 film windows DragTests/testTwoWindows; keep windows

limit 90 xcrun simctl install "$UDID" lab/dd/Build/Products/Debug-iphonesimulator/Host.app
HOSTLOG="$(xcrun simctl get_app_container "$UDID" $HOST data)/Documents/grid.log"
open_grid() { limit 30 xcrun simctl terminate "$UDID" $HOST 2>/dev/null; limit 60 xcrun simctl launch "$UDID" $HOST -grid "$1" > /dev/null; sleep "${2:-5}"; }
last_part() { awk '/ ==== /{s=""} {s=s $0 "\n"} END{printf "%s", s}' "$HOSTLOG"; }
state() { grep 'state:' "$HOSTLOG" | tail -1; }
places() { last_part | grep -oE '(KitItemView|keyboard is on) [0-9]+' | grep -oE '[0-9]+$' | uniq | tr '\n' ' '; }
picture() { limit 30 xcrun simctl io "$UDID" screenshot "$OUT/$1.png" > /dev/null 2>&1; }
code() { case "$1 $2" in 'hid tab') echo 43;; 'hid return') echo 40;; 'hid right') echo 79;; 'hid left') echo 80;; 'hid down') echo 81;; 'hid up') echo 82;; esac; }
press() {
  case $WAY in
    hid) limit 15 ./simkeys "$DEVDIR" "$KIT" "$UDID" key "$(code hid "$1")" || echo "simkeys: $?";;
    axe) limit 15 axe key "$(code hid "$1")" --udid "$UDID" > /dev/null || echo "axe: $?";;
  esac
  sleep 0.6
}
keys() { # NAME KEY...: a picture after each key whose number is in SHOTS, or after all
  local N=$1 K I=0; shift
  for K in "$@"; do I=$((I + 1)); echo "$(date '+%Y-%m-%d %H:%M:%S') $N $I $K" >> "$OUT/keys.txt"; press "$K"
    case " ${SHOTS:-all} " in *" all "*|*" $I "*) picture "key-$N-$(printf %02d $I)-$K";; esac
  done
}
into_grid() { local T; for T in 1 2 3; do press tab; press right; [ "$(places | wc -w)" -ge 2 ] && return 0; done; return 1; }

albums() { limit 30 xcrun simctl terminate "$UDID" com.local.albums 2>/dev/null; limit 60 xcrun simctl launch "$UDID" com.local.albums -ShareLog NO -UIFocusLoggingEnabled YES -demoAlbumIDs "$1" > /dev/null; sleep "${2:-25}"; }
albums_log() { find "$HOME/Library/Developer/CoreSimulator/Devices/$UDID/data/Containers/Shared/AppGroup" -name albums.log 2>/dev/null | head -1; }
to_albums() { # NAME: Tab until Albums' log says that the keyboard is on an album
  local L T B; L=$(albums_log); B=$(grep -c 'the keyboard is on' "$L")
  for T in 1 2 3; do keys "$1-tab$T" tab; sleep 1.5; [ "$(grep -c 'the keyboard is on' "$L")" -gt "$B" ] && return 0; done; echo "$1: Tab didn't reach an album"; return 1
}

echo "== a keyboard"
open_grid z 8; echo "at first: $(state)"
limit 30 ./simkeys "$DEVDIR" "$KIT" "$UDID" attach; sleep 2; echo "after simkeys: $(state)"
WAY=hid; into_grid; echo "simkeys' keys went to: $(places); $(state)"
if [ "$(places | wc -w)" -lt 2 ]; then
  limit 300 brew install cameroncooke/axe/axe > "$OUT/axe.txt" 2>&1; tail -3 "$OUT/axe.txt"
  WAY=axe; open_grid z 5; into_grid; echo "AXe's keys went to: $(places); $(state)"
fi
if [ "$(places | wc -w)" -lt 2 ]; then
  WAY=none; echo "NO KEYBOARD WORKED FROM OUTSIDE"; LIMIT=900 run -grids GridTests/testGrids; cp "$HOSTLOG" "$OUT/grid-typekey.log"
fi
echo "the keys come by: $WAY"

if [ $WAY != none ]; then
echo "== the kinds of grid"
for KIND in z a b e f c g d; do
  open_grid $KIND 5; into_grid && echo "$KIND: in the grid" || echo "$KIND: the arrow keys didn't move in three tries"
  SHOTS="3 9 15 16" keys "grid-$KIND" right right down down down down down down down down down down down down left up return
  echo "$KIND went to: $(places)"; last_part | grep -iE 'return|primary|tap on' | cut -c26- | head -5
done
cp "$HOSTLOG" "$OUT/grid.log"

echo "== Albums"
install Sideways; albums "$MORE" 30; picture key-albums-00
to_albums albums
keys albums right right down down down down down down down down down down left up up return
sleep 6; picture key-albums-returned
limit 30 xcrun simctl terminate "$UDID" com.apple.mobilesafari 2>/dev/null; albums "$MORE" 15; keys albums-tab tab tab tab tab
keep keys
rm -f "$OUT/ready-select" "$OUT/done-select"
run -select KeysTests/testSelectWait & RUN=$!
for I in $(seq 1 200); do [ -e "$OUT/ready-select" ] && break; sleep 1; done
to_albums select
keys select return right right return down return return left; touch "$OUT/done-select"; wait $RUN; keep select

fi

echo "== the pointer"
limit 200 ./simkeys "$DEVDIR" "$KIT" "$UDID" service IndigoHIDMessageToCreatePointerService service IndigoHIDMessageToCreateMouseService hold 170 > "$OUT/services.txt" 2>&1 & SERVICES=$!
sleep 4; cat "$OUT/services.txt"
install Sideways; film pointer KeysTests/testPointer
kill $SERVICES 2>/dev/null
open "devices://device/open?id=$UDID" || open -a DeviceHub; sleep 25
open_grid pointer 5; screencapture -x "$OUT/mac-1.png"
limit 90 osascript > "$OUT/devicehub.txt" 2>&1 <<'SCRIPT'
tell application "System Events" to tell process "DeviceHub"
  set frontmost to true
  set t to ""
  repeat with m in menu bar items of menu bar 1
    set t to t & "== " & (name of m as text) & linefeed
    repeat with i in menu items of menu 1 of m
      set t to t & "    " & (name of i as text) & linefeed
    end repeat
  end repeat
  repeat with w in windows
    set t to t & "window " & (name of w as text) & linefeed
    repeat with e in entire contents of w
      try
        set t to t & (role of e as text) & " | " & (description of e as text) & " | " & (name of e as text) & linefeed
      end try
    end repeat
  end repeat
  return t
end tell
SCRIPT
head -c 6000 "$OUT/devicehub.txt"
if limit 90 python3 lab/pointer.py find "$HOSTLOG" map.json; then
  albums "$MORE" 15
  for PLACE in "cover 311 225" "words 300 350" "next 509 225" "bar 560 40"; do
    read -r NAME X Y <<< "$PLACE"; limit 20 python3 lab/pointer.py go map.json "$X" "$Y"; sleep 0.8; picture "pointer-$NAME"; sleep 1; picture "pointer-$NAME-later"
  done
fi
screencapture -x "$OUT/mac-2.png"; grep pointer "$HOSTLOG" | tail -80 > "$OUT/pointer.log"
run -setup SetupTests/testFullScreenApps
install Sideways; film held KeysTests/testPointerHeld
cat out/*/log.txt
