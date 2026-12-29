#!/bin/bash
# LAB (albums-lab, Dec 29, 2026): never merged. Albums' page in the Settings app after a yes, on a simulator whose list of apps is already filled in, and what the share extension adds to the shared log.
. lab/common.sh
unpack Albums
device pro 'iPhone \d+ Pro'; settings dark large
run -warm SetupTests/testWarmSettings
install Albums; run -dark AnalyticsTests/testShare; keep share-Albums
install Albums; run -yes AnalyticsTests/testYes; keep before-extension
LINK=https://music.apple.com/us/album/1440881047 SHARE=album run -dark ShareTests/testShare; keep extension
limit 60 xcrun simctl shutdown "$UDID"
device ipad 'iPad Air 11-inch \(M\d+\)'; settings dark large
run -setup SetupTests/testFullScreenApps
run -warm SetupTests/testWarmSettings
install Albums; run -dark AnalyticsTests/testShare; keep share-Albums
cat out/*/log.txt
