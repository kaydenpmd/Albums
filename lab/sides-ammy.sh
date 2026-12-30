#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Every screen of Ammy on a small and a large iPhone, upright and on both sides. The receiver is the one of Ammy's listing pictures, on this Mac.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
APP=Ammy; export TEST_RUNNER_LAB_HOST=issun-pc.example-tailnet.ts.net TEST_RUNNER_LAB_SONG=6812477308
bash lab/receiver/receiver_certs.sh certs "$TEST_RUNNER_LAB_HOST"
printf '127.0.0.1 %s\n::1 %s\n' "$TEST_RUNNER_LAB_HOST" "$TEST_RUNNER_LAB_HOST" | sudo tee -a /etc/hosts > /dev/null; sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder
sudo nohup python3 lab/receiver/receiver.py certs/server.pem certs/server.key "$PWD/out/receiver.log" 443 > out/receiver-console.log 2>&1 &
sleep 3; echo "health: $(curl -sS --cacert certs/ca.pem "https://$TEST_RUNNER_LAB_HOST/health")"
music() { limit 60 xcrun simctl privacy "$UDID" grant media-library com.local.ammy; }
unpack Ammy-side Ammy-scan
for ONE in 'se|iPhone SE \(3rd generation\)' 'promax|iPhone \d+ Pro Max'; do
  device "${ONE%%|*}" "${ONE#*|}"; settings dark large; limit 60 xcrun simctl keychain "$UDID" add-root-cert certs/ca.pem
  export SIDE=all
  install Ammy-side; run -side AmmyTests/testFirst AmmyTests/testAccess
  install Ammy-side; music; LIMIT=1500 run -side AmmyTests/testMain AmmyTests/testEditing AmmyTests/testFailure AmmyTests/testAddresses; keep side
  install Ammy-scan; music; run -side AmmyTests/testScanner
  settings dark accessibility-extra-extra-extra-large; install Ammy-side; music; run -side AmmyTests/testLarge
  limit 60 xcrun simctl shutdown "$UDID"
done
cat out/*/log.txt
