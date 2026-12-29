#!/bin/bash
# LAB (albums-lab, Dec 29, 2026): never merged. What Apple's Photos and Files do on an iPad with a pointer, the Tab key, the arrow keys, Return and a drag, and how they look on an iPhone on its side.
. lab/common.sh
mkdir -p photos; for N in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16; do sips -s format jpeg -z 900 1200 /System/Library/Desktop\ Pictures/*.heic --out photos 2>/dev/null | tail -1; break; done
ls photos | head -20
media() { limit 120 xcrun simctl addmedia "$UDID" photos/*.jpeg photos/*.jpg 2>/dev/null; }
files() { # Three folders and six pictures in On My iPad
  local D; D=$(find "$HOME/Library/Developer/CoreSimulator/Devices/$UDID/data/Containers/Shared/AppGroup" -maxdepth 2 -name 'File Provider Storage' | head -1)
  [ -z "$D" ] && { echo "no File Provider Storage"; return; }
  mkdir -p "$D/Lab/One" "$D/Lab/Two" "$D/Lab/Three"; for N in 1 2 3 4 5 6 7 8 9; do cp "$(ls photos/* | sed -n "$((N % $(ls photos | wc -l) + 1))p")" "$D/Lab/Picture $N.jpg"; done; ls "$D/Lab"
}
device ipad 'iPad Air 11-inch \(M\d+\)'; settings dark large; media; files
run -setup SetupTests/testFullScreenApps
LIMIT=900 run -ipad AppleTests/testPhotosKeys AppleTests/testFilesKeys AppleTests/testPhotosDrag
limit 60 xcrun simctl shutdown "$UDID"
device promax 'iPhone \d+ Pro Max'; settings dark large; media; files
LIMIT=900 run -side AppleTests/testSideways
limit 60 xcrun simctl shutdown "$UDID"
device se 'iPhone SE \(3rd generation\)'; settings dark large; media; files
LIMIT=900 run -side AppleTests/testSideways
cat out/*/log.txt
