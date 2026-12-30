#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. Two songs of one album dropped together, on the build from before the fix, e485f24, and on the fixed one. Then the drags between the two apps again, with the fixed one.
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
unpack Sideways TwoSongs
device ipad 'iPad Air 11-inch \(M\d+\)'; settings dark large
# Which of Apple's own apps in this iOS turn on an iPhone, by the orientations that each one's Info.plist names. A key for the iPhone alone counts before the general one.
ROOT=$(xcrun simctl list runtimes -j | RT="$RUNTIME" python3 -c 'import json, os, sys; print(next(r["runtimeRoot"] for r in json.load(sys.stdin)["runtimes"] if r["identifier"] == os.environ["RT"]))')
python3 - "$ROOT" > out/apple-orientations.txt <<'PY'
import glob, os, plistlib, sys
for folder in ("Applications", "System/Applications"):
    for path in sorted(glob.glob(os.path.join(sys.argv[1], folder, "*.app", "Info.plist"))):
        with open(path, "rb") as f: d = plistlib.load(f)
        keys = [k for k in ("UISupportedInterfaceOrientations~iphone", "UISupportedInterfaceOrientations") if k in d]
        ways = [w.replace("UIInterfaceOrientation", "") for w in d[keys[0]]] if keys else None
        print("\t".join([os.path.basename(os.path.dirname(path)), d.get("CFBundleDisplayName") or d.get("CFBundleName") or "", d.get("CFBundleShortVersionString") or "", "families " + ",".join(map(str, d.get("UIDeviceFamily", []))), "hidden" if "hidden" in d.get("SBAppTags", []) else "", keys[0] if keys else "no key", ",".join(ways) if ways else ""]))
PY
wc -l out/apple-orientations.txt; cat out/apple-orientations.txt
switcher() { # Opens the app that a test names, after so many seconds
  local WAIT_FOR WHAT; while sleep 0.2; do
    [ -s "$OUT/switch" ] || continue
    sleep 0.1; read -r WAIT_FOR WHAT < "$OUT/switch"; rm -f "$OUT/switch"; sleep "$WAIT_FOR"
    limit 30 xcrun simctl launch "$UDID" "$WHAT" > /dev/null; echo "$(date +%T) $WHAT came to the front"
  done
}
switcher & SWITCHER=$!
run -setup SetupTests/testFullScreenApps
for ONE in Sideways TwoSongs; do install $ONE; run -$ONE DragTests/testDropTwoSongs; keep $ONE; done
install TwoSongs; run -across DragTests/testDragAcross; keep across
kill $SWITCHER 2>/dev/null
cat out/*/log.txt
