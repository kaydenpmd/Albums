#!/bin/bash
# LAB (albums-lab, Dec 29, 2026): never merged. The App Analytics page of Albums beside Ammy's, the switch in Settings, the iPad's keys behind the page, and what the shared log leaves out.
. lab/common.sh
unpack Albums Albums-before Ammy
both() { for APP in Albums Ammy; do install $APP; run -dark AnalyticsTests/testShare; keep "share-$APP"; done; APP=Albums; }
device se 'iPhone SE \(3rd generation\)'; settings dark large
both
install Albums; run -dark AnalyticsTests/testDontShare; keep dont-share
install Albums; run -dark AnalyticsTests/testLeavesOut; keep leaves-out
settings dark large enabled; install Albums; run -contrast AnalyticsTests/testDontShare
limit 60 xcrun simctl shutdown "$UDID"
device pro 'iPhone \d+ Pro'; settings dark large
both
limit 60 xcrun simctl shutdown "$UDID"
device ipad 'iPad Air 11-inch \(M\d+\)'; settings dark large
run -setup SetupTests/testFullScreenApps
both
install Albums-before; run -before AnalyticsTests/testKeysBehindPage
install Albums; run -after AnalyticsTests/testKeysBehindPage
cat out/*/log.txt
