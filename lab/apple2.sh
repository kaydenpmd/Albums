#!/bin/bash
# LAB (albums-lab, Dec 29, 2026): never merged. Apple's Photos and Files on an iPhone: how their grids look on the side, what they show after a turn, and Select.
. lab/common.sh
files() { # Sixty numbered pictures in On My iPhone
  local D; for D in "$HOME/Library/Developer/CoreSimulator/Devices/$UDID/data/Containers/Shared/AppGroup"/*/; do
    [ "$(/usr/libexec/PlistBuddy -c 'Print :MCMMetadataIdentifier' "$D.com.apple.mobile_container_manager.metadata.plist" 2>/dev/null)" = group.com.apple.FileProvider.LocalStorage ] || continue
    mkdir -p "$D/File Provider Storage/Lab"; cp lab/numbers/*.jpg "$D/File Provider Storage/Lab/"; ls "$D/File Provider Storage/Lab" | wc -l; return
  done; echo "no local storage for Files"
}
for ONE in 'promax|iPhone \d+ Pro Max' 'se|iPhone SE \(3rd generation\)'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large
  limit 180 xcrun simctl addmedia "$UDID" lab/numbers/*.jpg
  limit 60 xcrun simctl launch "$UDID" com.apple.DocumentsApp; sleep 15; limit 60 xcrun simctl terminate "$UDID" com.apple.DocumentsApp; files
  LIMIT=900 run -apple AppleTests/testTurningPhotos AppleTests/testTurningFiles
  limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
