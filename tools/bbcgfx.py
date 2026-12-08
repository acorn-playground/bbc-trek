"""Shared asset loading and a 4-colour Mode 1 canvas model used by the asset
tools and by the layout mock-up. Colours: 0 black, 1 red, 2 yellow, 3 white."""
import math
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PIECES = os.path.join(ROOT, "assets/board-pieces")
RGB = [(0, 0, 0), (255, 0, 0), (255, 255, 0), (255, 255, 255)]

# Dither patterns: 2x2 cell -> colour per (x&1, y&1)
DITHER = {
    "g50": lambda c: [[c, 0], [0, c]],
    "g25": lambda c: [[c, 0], [0, 0]],
}


def load_font(path=os.path.join(ROOT, "assets/font.txt")):
    glyphs, cur = {}, None
    for line in open(path).read().splitlines():
        if line.startswith("#") and cur is None:
            continue
        if line.startswith("[") and line.endswith("]") and len(line) == 3:
            cur = line[1]
            glyphs[cur] = []
        elif cur is not None and line:
            glyphs[cur].append(line)
    return glyphs


def sprite(name, size, rot=0):
    """Sticker-style conversion: white edge ring, black ring, dithered body.
    Returns rows of colour indices (0 = transparent/black)."""
    src = Image.open(os.path.join(PIECES, name + ".png")).convert("RGBA")
    if rot:
        src = src.rotate(rot, Image.BICUBIC)
    im = src.resize((size, size), Image.BOX)
    a = [[im.getpixel((x, y))[3] > 100 for x in range(size)] for y in range(size)]
    lum = [[sum(im.getpixel((x, y))[:3]) / 3 for x in range(size)] for y in range(size)]

    def inside(x, y):
        return 0 <= x < size and 0 <= y < size and a[y][x]

    def depth(x, y):
        for d in range(1, 3):
            for dx in range(-d, d + 1):
                for dy in range(-d, d + 1):
                    if abs(dx) + abs(dy) <= d and not inside(x + dx, y + dy):
                        return d
        return 9

    rows = []
    for y in range(size):
        row = []
        for x in range(size):
            c = 0
            if a[y][x]:
                d = depth(x, y)
                l = lum[y][x]
                if d == 1:
                    c = 3
                elif d == 2:
                    c = 0
                elif l > 170:
                    c = 3
                elif l > 100:
                    c = 3 if (x + y) % 2 == 0 else 0
                elif l > 60:
                    c = 3 if (x % 2 == 0 and y % 2 == 0) else 0
            row.append(c)
        rows.append(row)
    return rows


class Canvas:
    W, H = 320, 256

    def __init__(self):
        self.px = [[0] * self.W for _ in range(self.H)]

    def plot(self, x, y, c):
        if 0 <= x < self.W and 0 <= y < self.H:
            self.px[y][x] = c

    def fill(self, x0, y0, x1, y1, c, pattern=None):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if pattern:
                    self.plot(x, y, DITHER[pattern](c)[y & 1][x & 1])
                else:
                    self.plot(x, y, c)

    def rect(self, x0, y0, x1, y1, c):
        self.fill(x0, y0, x1, y0, c)
        self.fill(x0, y1, x1, y1, c)
        self.fill(x0, y0, x0, y1, c)
        self.fill(x1, y0, x1, y1, c)

    def dotted_h(self, x0, x1, y, c):
        for x in range(x0, x1 + 1):
            if (x & 1) == 0:
                self.plot(x, y, c)

    def dotted_v(self, x, y0, y1, c):
        for y in range(y0, y1 + 1):
            if (y & 1) == 0:
                self.plot(x, y, c)

    def blit(self, rows, x, y):
        for j, row in enumerate(rows):
            for i, c in enumerate(row):
                if c:
                    self.plot(x + i, y + j, c)

    def text_width(self, font, s):
        return sum(len(font[ch][0]) + 1 for ch in s) - 1 if s else 0

    def text(self, font, s, x, y, c):
        for ch in s:
            g = font[ch]
            for j, row in enumerate(g):
                for i, b in enumerate(row):
                    if b == "#":
                        self.plot(x + i, y + j, c)
            x += len(g[0]) + 1
        return x

    def arc_ring(self, cx, cy, r0, r1, a0, a1, c, pattern=None):
        """Fill ring between radii r0..r1 for angles a0..a1 (deg, 0=up, clockwise)."""
        for y in range(cy - r1 - 1, cy + r1 + 2):
            for x in range(cx - r1 - 1, cx + r1 + 2):
                d = math.hypot(x - cx, y - cy)
                if r0 - 0.5 <= d <= r1 + 0.5:
                    ang = (math.degrees(math.atan2(x - cx, cy - y)) + 360) % 360
                    if (a0 <= ang <= a1) or (a0 > a1 and (ang >= a0 or ang <= a1)):
                        col = DITHER[pattern](c)[y & 1][x & 1] if pattern else c
                        self.plot(x, y, col)

    def save(self, path, scale=3):
        im = Image.new("RGB", (self.W, self.H))
        im.putdata([RGB[c] for row in self.px for c in row])
        im.resize((self.W * scale, self.H * scale), Image.NEAREST).save(path)
