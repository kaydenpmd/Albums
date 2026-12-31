# LAB (albums-lab, Dec 30, 2026): never merged. The receiver of Ammy's listing pictures, on this Mac, for the scripts that show Ammy sending. An earlier script's receiver has another certificate, so it goes first.
export TEST_RUNNER_LAB_HOST=issun-pc.example-tailnet.ts.net TEST_RUNNER_LAB_SONG=6812477308
sudo pkill -f lab/receiver/receiver.py; sleep 1
bash lab/receiver/receiver_certs.sh certs "$TEST_RUNNER_LAB_HOST"
grep -q "$TEST_RUNNER_LAB_HOST" /etc/hosts || printf '127.0.0.1 %s\n::1 %s\n' "$TEST_RUNNER_LAB_HOST" "$TEST_RUNNER_LAB_HOST" | sudo tee -a /etc/hosts > /dev/null
sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder
# Starts the receiver with the certificate it has. A script that stops it starts it again with this, because this whole file makes a new certificate, which the simulator doesn't trust.
serve() {
  sudo nohup python3 lab/receiver/receiver.py certs/server.pem certs/server.key "$PWD/out/receiver.log" 443 >> out/receiver-console.log 2>&1 &
  sleep 3; echo "health: $(curl -sS --max-time 5 --cacert certs/ca.pem "https://$TEST_RUNNER_LAB_HOST/health")"
}
serve
music() { limit 60 xcrun simctl privacy "$UDID" grant media-library com.local.ammy; }
trust() { limit 60 xcrun simctl keychain "$UDID" add-root-cert certs/ca.pem; }
