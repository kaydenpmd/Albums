"""App icon: the library's 2x2 album grid, with a bookmark on the first tile (saved for later). The tiles have Figma's 60% corner smoothing, the iOS squircle. Black on white, and white on the system's own dark background for dark mode, like the monochrome Music icon in iOS 27.2.

    python scripts/make_icon.py Albums/AppIcon.icon albums-icon.png

writes the document that Xcode makes the app's icon from, and the light icon as a picture for Kayden's Source. app_icon.py says more about both."""
import sys
from PIL import ImageDraw
from app_icon import S, gradient, save_picture, shape, squircle, write_document

MARGIN, GAP, RADIUS = 214, 48, 46
TILE = (S - 2 * MARGIN - GAP) / 2
starts = (MARGIN, MARGIN + TILE + GAP)
tiles = [squircle(x, y, x + TILE, y + TILE, RADIUS) for y in starts for x in starts]

# The bookmark is cut out of the first tile, so the background shows through it in every look.
right, width, height = MARGIN + TILE - RADIUS * 0.6, TILE * 0.26, TILE * 0.40
left, notch = right - width, width * 0.42
# The tile's outline starts at the top edge's right end. Its points past the bookmark stay first, and the cut goes where the outline comes back along the top edge.
quarter = len(tiles[0]) // 4
corner, rest = tiles[0][:quarter], tiles[0][quarter:]
after = next(i for i, (x, _) in enumerate(corner) if x > right)
(x0, y0), (x1, y1) = corner[after - 1], corner[after]
edge = y0 + (y1 - y0) * (right - x0) / (x1 - x0)
tiles[0] = corner[after:] + rest + [(left, MARGIN), (left, MARGIN + height), (left + width / 2, MARGIN + height - notch), (right, MARGIN + height), (right, edge)]

NAMES = ["bookmarked-album", "album-2", "album-3", "album-4"]
LIGHT = [(20, 20, 22), (88, 88, 92), (88, 88, 92), (160, 160, 166)]
DARK = [(250, 250, 252), (172, 172, 178), (172, 172, 178), (104, 104, 110)]
write_document(sys.argv[1], "system-light", [("Albums", [shape(*tile) for tile in zip(NAMES, tiles, LIGHT, DARK)])])

SS = 4  # supersample for smooth edges
img = gradient(((255, 255, 255), (238, 238, 242)), S * SS)
for points, light in zip(tiles, LIGHT):
    ImageDraw.Draw(img).polygon([(x * SS, y * SS) for x, y in points], fill=light)
save_picture(img, sys.argv[2])
