#!/bin/bash
# LAB (albums-lab, Dec 29, 2026): never merged. First whether the same albums stay on the screen when an iPhone turns. Then what's new in Albums on an iPad: the arrow keys and Return on a keyboard that stays attached, and the pointer. The lab's own grids come before Albums, to see which kinds the arrow keys move through.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
DEVDIR=$(xcode-select -p); HOST=com.local.albumslabhost; WAY=none; KEYFILE="$PWD/keys-to-press.txt"
MORE=$(grep -oE '[0-9]{9,10}(,[0-9]{9,10})+' .github/workflows/listing-pictures.yml | head -1); echo "$(echo "$MORE" | tr ',' '\n' | wc -l) albums"
KIT=$(ls -d "$DEVDIR/../SharedFrameworks/SimulatorKit.framework/SimulatorKit" "$DEVDIR/Library/PrivateFrameworks/SimulatorKit.framework/SimulatorKit" 2>/dev/null | head -1); echo "SimulatorKit: $KIT"
clang -fno-objc-arc -framework Foundation -Wl,-rpath,"$DEVDIR/../SharedFrameworks" -Wl,-rpath,"$DEVDIR/../Frameworks" -Wl,-rpath,"$DEVDIR/Library/PrivateFrameworks" -o simkeys lab/simkeys.m || echo "couldn't build simkeys"
xcrun -sdk iphonesimulator clang -dynamiclib -arch arm64 -mios-simulator-version-min=26.0 -framework UIKit -framework Foundation -o labkeys.dylib lab/labkeys.m || echo "couldn't build labkeys"
unpack Sideways
for ONE in 'promax|iPhone \d+ Pro Max' 'se|iPhone SE \(3rd generation\)'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large; install Sideways; ALBUMS="$MORE" run -place ScreensTests/testPlace; keep place; limit 60 xcrun simctl shutdown "$UDID"
done
device ipad 'iPad Air 11-inch \(M\d+\)'; settings dark large
limit 90 xcrun simctl install "$UDID" lab/dd/Build/Products/Debug-iphonesimulator/Host.app
limit 2400 xcrun simctl spawn "$UDID" log stream --level debug --predicate 'category CONTAINS[c] "focus" OR eventMessage CONTAINS "labkeys"' > "$OUT/focus-log.txt" 2>&1 & FOCUS=$!

# A test installs the lab's app again, and its log is then in another folder.
grid_log() { ls -t "$HOME/Library/Developer/CoreSimulator/Devices/$UDID/data/Containers/Data/Application"/*/Documents/grid.log 2>/dev/null | head -1; }
albums_log() { find "$HOME/Library/Developer/CoreSimulator/Devices/$UDID/data/Containers/Shared/AppGroup" -name albums.log 2>/dev/null | head -1; }
launch() { # BUNDLE ARGUMENT...: with the lab's library in the app when the keys come from inside
  limit 30 xcrun simctl terminate "$UDID" "$1" 2>/dev/null; : > "$KEYFILE"
  if [ $WAY = inside ]; then SIMCTL_CHILD_DYLD_INSERT_LIBRARIES="$PWD/labkeys.dylib" SIMCTL_CHILD_LAB_KEYS="$KEYFILE" limit 60 xcrun simctl launch "$UDID" "$@"; else limit 60 xcrun simctl launch "$UDID" "$@"; fi
}
open_grid() { launch $HOST -grid "$1" -UIFocusLoggingEnabled YES; sleep "${2:-5}"; }
last_part() { awk '/ ==== /{s=""} {s=s $0 "\n"} END{printf "%s", s}' "$(grid_log)"; }
state() { grep 'state:' "$(grid_log)" | tail -1 | cut -c26-; }
places() { last_part | grep -oE '(KitItemView|keyboard is on) [0-9]+' | grep -oE '[0-9]+$' | uniq | tr '\n' ' '; }
picture() { limit 30 xcrun simctl io "$UDID" screenshot "$OUT/$1.png" > /dev/null 2>&1; }
code() { case $1 in tab) echo 43;; return) echo 40;; right) echo 79;; left) echo 80;; down) echo 81;; up) echo 82;; esac; }
stamp() { perl -MTime::HiRes=time -MPOSIX=strftime -e '$t = time; printf "%s.%03dZ", strftime("%Y-%m-%dT%H:%M:%S", gmtime $t), ($t - int $t) * 1000'; }
press() {
  local C; C=$(code "$1"); echo "$(stamp) KEY $1" >> "$OUT/keys.txt"
  case $WAY in
    outside) limit 15 ./simkeys "$DEVDIR" "$KIT" "$UDID" key "$C" || echo "simkeys: $?";;
    axe) limit 15 axe key "$C" --udid "$UDID" > /dev/null || echo "axe: $?";;
    inside) echo "$C" >> "$KEYFILE";;
  esac
  sleep 0.7
}
attach() { [ $WAY = inside ] || limit 30 ./simkeys "$DEVDIR" "$KIT" "$UDID" attach; sleep 2; }
keys() { # NAME KEY...: a picture after each key whose number is in SHOTS, or after all
  local N=$1 K I=0; shift
  for K in "$@"; do I=$((I + 1)); echo "$(stamp) ---- $N $I" >> "$OUT/keys.txt"; press "$K"
    case " ${SHOTS:-all} " in *" all "*|*" $I "*) picture "key-$N-$(printf %02d $I)-$K";; esac
  done
}
into_grid() { # Tab, and Down from the search field, until the keyboard is on an album. Then two to the right
  local T K N=0; for T in 1 2 3 4 5; do for K in tab down; do press $K; N=$((N + 1)); [ "$(places | wc -w)" -ge 1 ] && break 2; done; done
  echo "$N keys: $(places); $(state)"; press right; press right; [ "$(places | wc -w)" -ge 2 ]
}
timeline() { sort "$OUT/keys.txt" "$(grid_log)" > "$OUT/$1.txt"; } # Each key among the lines of the lab's app
to_albums() { # NAME: Tab, and Down from the search field, until Albums' log says that the keyboard is on an album
  local L T K B; L=$(albums_log); B=$(grep -c 'the keyboard is on' "$L")
  for T in 1 2 3 4 5; do for K in tab down; do keys "$1-$T$K" $K; sleep 1; [ "$(grep -c 'the keyboard is on' "$L")" -gt "$B" ] && { echo "$1: on an album after $T times Tab, the last key was $K"; return 0; }; done; done; echo "$1: no key reached an album"; return 1
}

echo "== a keyboard"
open_grid z 8; echo "at first: $(state)"
for WAY in outside axe inside; do
  if [ $WAY = axe ]; then limit 300 brew install cameroncooke/axe/axe > "$OUT/axe.txt" 2>&1 || tail -3 "$OUT/axe.txt"; fi
  open_grid z 6; attach; echo "$WAY, attached: $(state)"
  into_grid && { echo "$WAY: the arrow keys went to $(places)"; break; }
  echo "$WAY: the arrow keys didn't move, $(places)"; picture "keyboard-$WAY"; last_part | tail -12; WAY=none
done
timeline timeline-keyboard
echo "THE KEYS COME BY: $WAY"

try() { # KIND
  open_grid "$1" 5; attach; local MOVED=no; into_grid && MOVED=yes
  SHOTS="3 9 15 16" keys "grid-$1" right right down down down down down down down down down down down down left up return
  echo "RESULT $1: moved $MOVED, went to $(places)"; last_part | grep -iE 'return|primary|tap on|key 40' | cut -c26- | head -5; [ $MOVED = yes ]
}
if [ $WAY != none ]; then
  echo "== the kinds of grid"
  for KIND in z b; do open_grid $KIND 5; attach; for N in 1 2 3 4 5; do press tab; echo "$KIND, $N times Tab: $(state)"; done; done
  try z; try b || for KIND in a e f c g d; do try $KIND; done
  cp "$(grid_log)" "$OUT/grid.log"; timeline timeline-grids

  echo "== Albums"
  install Sideways; launch com.local.albums -ShareLog NO -UIFocusLoggingEnabled YES -demoAlbumIDs "$MORE"; sleep 30; attach; picture key-albums-00
  keys albums-tabs tab tab tab tab tab
  launch com.local.albums -ShareLog NO -UIFocusLoggingEnabled YES -demoAlbumIDs "$MORE"; sleep 12; attach
  to_albums albums
  keys albums right right down down down down down down down down down down left up up return
  sleep 6; picture key-albums-returned
  limit 30 xcrun simctl terminate "$UDID" com.apple.mobilesafari 2>/dev/null
  launch com.local.albums -ShareLog NO -UIFocusLoggingEnabled YES -demoAlbumIDs "$MORE"; sleep 15; attach; to_albums past; keys albums-past tab tab
  keep keys
  rm -f "$OUT/ready-select" "$OUT/done-select"; [ $WAY = inside ] && INSERT="$PWD/labkeys.dylib"; : > "$KEYFILE"
  run -select KeysTests/testSelectWait & RUN=$!
  for I in $(seq 1 200); do [ -e "$OUT/ready-select" ] && break; sleep 1; done
  attach; to_albums select
  keys select return right right return down return return left; touch "$OUT/done-select"; wait $RUN; keep select; INSERT=
  grep -hE 'keyboard is on|Return pressed|opened|chosen' "$(albums_log)" | cut -c1-140 | tail -40
fi
kill $FOCUS 2>/dev/null; limit 30 ./simkeys "$DEVDIR" "$KIT" "$UDID" detach

echo "== the pointer"
limit 400 ./simkeys "$DEVDIR" "$KIT" "$UDID" service IndigoHIDMessageToCreatePointerService service IndigoHIDMessageToCreateMouseService hold 380 & SERVICES=$!
sleep 4; install Sideways; film pointer KeysTests/testPointer; film held KeysTests/testPointerHeld; keep pointer
kill $SERVICES 2>/dev/null

cat out/*/log.txt
