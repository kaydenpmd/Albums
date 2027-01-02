# LAB (albums-lab, Jan 1, 2027): never merged. What lock-se.sh and lock-big.sh share: iOS's own Now Playing card at several text sizes.
. lab/common.sh
APP=Player
curl -s "https://itunes.apple.com/lookup?id=6812477308&country=us" | python3 -c '
import json, sys, urllib.request
urllib.request.urlretrieve(json.load(sys.stdin)["results"][0]["artworkUrl100"].replace("100x100bb", "600x600bb"), "cover.jpg")' && export TEST_RUNNER_LAB_COVER="$PWD/cover.jpg"
ls -la cover.jpg
card() { # TEXT_SIZE...
  local S
  limit 90 xcrun simctl install "$UDID" lab/dd/Build/Products/Debug-iphonesimulator/Player.app
  for S in "$@"; do
    settings dark "$S"; sleep 1; LIMIT=240 run "-$S" LockScreenTests/testLockScreen LockScreenTests/testClass
    cp "$(xcrun simctl get_app_container "$UDID" com.local.labplayer data)/Documents/card.txt" "$OUT/card-$S.txt"
  done
  settings dark large; LIMIT=240 run "-large" LockScreenTests/testControlCenter
  limit 60 xcrun simctl shutdown "$UDID"
}
SIZES="large extra-large extra-extra-extra-large accessibility-medium accessibility-extra-extra-extra-large"
