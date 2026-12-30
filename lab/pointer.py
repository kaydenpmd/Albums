# LAB (albums-lab, Dec 29, 2026): never merged. Whether the Mac's pointer over Device Hub's window reaches the iPad, from the lines of the lab's page that logs the pointer, and which place on the Mac's screen is which place on the iPad's.
# pointer.py find LOG MAP | go MAP X Y
import json, re, subprocess, sys, time

def mouse(x, y):
    subprocess.run(["./mouse", "at", str(int(x)), str(int(y))], timeout=10)

def places(log):
    with open(log, encoding="utf-8", errors="replace") as f:
        return [tuple(map(int, m)) for m in re.findall(r"pointer at (-?\d+) (-?\d+) ", f.read())]

if sys.argv[1] == "go":
    a = json.load(open(sys.argv[2])); x, y = float(sys.argv[3]), float(sys.argv[4])
    mx, my = a["x0"] + x * a["sx"], a["y0"] + y * a["sy"]
    mouse(mx - 6, my - 6); time.sleep(0.1); mouse(mx - 2, my); time.sleep(0.1); mouse(mx, my)
    print(f"the Mac's pointer went to {mx:.0f}, {my:.0f} for {x:.0f}, {y:.0f}")
    sys.exit()

log, where = sys.argv[2], sys.argv[3]
script = 'tell application "System Events" to tell process "DeviceHub" to get {position, size} of window 1'
out = subprocess.run(["osascript", "-e", script], capture_output=True, text=True, timeout=30)
print("window:", out.stdout.strip(), out.stderr.strip())
n = [int(v) for v in re.findall(r"-?\d+", out.stdout)]
left, top, width, height = n if len(n) == 4 else (0, 0, 1024, 768)
samples = []
for fy in (0.3, 0.45, 0.6, 0.75):
    for i in range(2, 20):
        x, y = left + width * i / 20, top + height * fy
        before = len(places(log)); mouse(x, y); time.sleep(0.12)
        now = places(log)
        if len(now) > before: samples.append((x, y, *now[-1]))
print(len(samples), "places reached the iPad, such as", samples[:3])
xs = [s for s in samples if 5 < s[2] < 1170]
if len(xs) < 4 or len({s[3] for s in xs}) < 2: sys.exit("the Mac's pointer doesn't reach the iPad")
def fit(pairs):
    k = len(pairs); mx = sum(p[0] for p in pairs) / k; my = sum(p[1] for p in pairs) / k
    s = sum((p[0] - mx) * (p[1] - my) for p in pairs) / sum((p[0] - mx) ** 2 for p in pairs)
    return my - s * mx, s
x0, sx = fit([(s[2], s[0]) for s in xs]); y0, sy = fit([(s[3], s[1]) for s in xs])
json.dump({"x0": x0, "sx": sx, "y0": y0, "sy": sy}, open(where, "w")); print("the Mac's places are", x0, sx, y0, sy)
