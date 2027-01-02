#!/bin/bash
# LAB (albums-lab, Jan 1, 2027): never merged. Ammy's Now Playing card at the text sizes of lock-common.sh, as released (plain) and with the Lock Screen's limit (limit), on the same device.
mkdir -p out; exec > >(tee -a out/console-card-ammy.txt) 2>&1
. lab/common.sh
. lab/ammy-receiver.sh
APP=Ammy; unpack Ammy-plain Ammy-limit
warm() { trust; for I in 1 2 3 4; do install Ammy-plain; music; run -warm AmmyTests/testConnect; grep -q "warm: Ammy is connected" "$OUT/log.txt" && break; done; }
cards() { # TEXT_SIZE...
  local S B
  for B in plain limit; do
    install "Ammy-$B"; music
    for S in "$@"; do settings dark "$S"; sleep 1; LIMIT=300 run "-$B-$S" AmmyTests/testCard; done
  done
  limit 60 xcrun simctl shutdown "$UDID"
}
SIZES="large extra-large extra-extra-extra-large accessibility-medium accessibility-extra-extra-extra-large"
device se 'iPhone SE \(3rd generation\)'; settings dark large; warm; cards $SIZES
device promax 'iPhone \d+ Pro Max'; settings dark large; warm; cards $SIZES
device ipad 'iPad Pro 11-inch \(M\d+\)'; settings dark large; warm; cards $SIZES
cat out/*/log.txt
