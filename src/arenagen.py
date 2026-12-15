# Spud Arena - horror arena art.  Four 512x512 arena variants (BG1, palette 3,
# 64x64 tile maps in SNES four-screen order), a screen-fixed darkness vignette
# (BG2, palette 6) and palette animation tables.
import math, os, random
import numpy as np
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "gfx")
W = H = 512
NVAR = 4

def c555(r, g, b): return (r >> 3) | ((g >> 3) << 5) | ((b >> 3) << 10)
def enc4(px):
    out = bytearray(32)
    for y in range(8):
        for x in range(8):
            v = px[y][x]
            for p in range(4):
                if v >> p & 1:
                    out[(p >> 1) * 16 + y * 2 + (p & 1)] |= 0x80 >> x
    return bytes(out)
def tkey(t): return tuple(tuple(r) for r in t)
def add_tile(t, tiles, index):
    k = tkey(t)
    if k in index: return index[k]
    for fl, f in ((0x4000, lambda q: [r[::-1] for r in q]), (0x8000, lambda q: q[::-1]),
                  (0xC000, lambda q: [r[::-1] for r in q[::-1]])):
        kk = tkey(f(t))
        if kk in index: return (index[kk][0], index[kk][1] ^ fl)
    tiles.append(t); index[k] = (len(tiles) - 1, 0)
    return index[k]
def to_map(img, tiles, index, pal, tw, th):
    words = []
    for ty in range(th):
        for tx in range(tw):
            t = [[int(v) for v in img[ty * 8 + y, tx * 8:tx * 8 + 8]] for y in range(8)]
            ti, fl = add_tile(t, tiles, index)
            words.append(ti | (pal << 10) | fl)
    return words
def wmap(name, words):
    with open(os.path.join(OUT, name), "wb") as f:
        for v in words: f.write(bytes([v & 255, v >> 8]))
def wpal(f, cols):
    cols = list(cols) + [(0, 0, 0)] * (16 - len(cols))
    for c in cols:
        v = c555(*c); f.write(bytes([v & 255, v >> 8]))
def w(c): return '$%04X' % c555(*c)
def lerp(a, b, t): return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))

PLAY = (8, 32, 503, 503)
def inplay(x, y, m=2): return PLAY[0] + m <= x <= PLAY[2] - m and PLAY[1] + m <= y <= PLAY[3] - m

# ---------------------------------------------------------------- shared decoration drawers
def snap(v): return int(v) // 8 * 8
class Scene:
    def __init__(self, seed, cols, glow):
        self.R = random.Random(seed)
        self.cols = cols
        self.glow = glow
        self.img = np.zeros((H, W), dtype=np.uint8)     # ground
        self.dec = np.zeros((H, W), dtype=np.uint8)     # decorations (0 = transparent)
        self.im = None; self.dr = None
        self.gtile = None
    def pil(self):
        self.im = Image.fromarray(self.dec); self.dr = ImageDraw.Draw(self.im); return self.dr
    def back(self):
        self.dec = np.array(self.im)
    def composite(self):
        # cells touched by a decoration get the plain ground tile so identical props dedupe
        for ty in range(3, 64):
            for tx in range(64):
                cell = self.dec[ty * 8:ty * 8 + 8, tx * 8:tx * 8 + 8]
                if cell.any():
                    g = self.img[ty * 8:ty * 8 + 8, tx * 8:tx * 8 + 8]
                    if self.gtile is not None and 1 <= tx <= 62 and 4 <= ty <= 62:
                        g[:] = self.gtile
                    m = cell != 0
                    g[m] = cell[m]
                    g[cell == 16] = 0
    def ground(self, base, specks, nspeck=9, extra=None, ntiles=6):
        tiles = []
        for s in range(ntiles):
            r = random.Random(s * 31 + 7 + hash(tuple(specks)) % 1000)
            t = np.full((8, 8), base, dtype=np.uint8)
            for _ in range(nspeck):
                t[r.randrange(8), r.randrange(8)] = r.choice(specks)
            if extra: extra(t, r, s)
            tiles.append(t)
        self.gtile = tiles[0]
        for ty in range(4, 63):
            for tx in range(1, 63):
                self.img[ty * 8:ty * 8 + 8, tx * 8:tx * 8 + 8] = tiles[self.R.randrange(ntiles)]
    def pool(self, x, y, s, dark, mid, hi):
        x, y = snap(x) + 4, snap(y) + 4
        dr, R = self.dr, random.Random(s * 7 + dark)
        for _ in range(s * 3):
            rx, ry = R.uniform(1, s), R.uniform(1, s * 0.7)
            ox, oy = R.uniform(-s, s), R.uniform(-s * 0.6, s * 0.6)
            dr.ellipse([x + ox - rx, y + oy - ry, x + ox + rx, y + oy + ry], fill=dark)
        for _ in range(s * 2):
            rx = R.uniform(1, s * 0.6)
            ox, oy = R.uniform(-s * 0.7, s * 0.7), R.uniform(-s * 0.4, s * 0.4)
            dr.ellipse([x + ox - rx, y + oy - rx * 0.6, x + ox + rx, y + oy + rx * 0.6], fill=mid)
        dr.point([(x - s * 0.3, y - s * 0.25), (x - s * 0.3 + 1, y - s * 0.25)], fill=hi)
        for _ in range(s * 2):
            a = R.uniform(0, 6.28); d = R.uniform(s * 1.2, s * 2.4)
            px, py = x + math.cos(a) * d, y + math.sin(a) * d * 0.7
            if inplay(px, py): dr.point([(px, py)], fill=R.choice([dark, mid]))
    def crack(self, x, y, a, n, depth, col):
        dr, R = self.dr, self.R
        for _ in range(n):
            x2 = x + math.cos(a) * 3; y2 = y + math.sin(a) * 3
            if not inplay(x2, y2): return
            dr.line([(x, y), (x2, y2)], fill=col)
            x, y = x2, y2
            a += R.uniform(-0.6, 0.6)
            if depth and R.random() < 0.12:
                self.crack(x, y, a + R.choice([-1, 1]) * 0.9, n // 2, depth - 1, col)
    def skull(self, x, y, bone=10, shade=11):
        x, y = snap(x), snap(y)
        dr = self.dr
        dr.ellipse([x, y, x + 6, y + 5], fill=bone)
        dr.rectangle([x + 1, y + 5, x + 5, y + 7], fill=bone)
        dr.point([(x + 2, y + 3), (x + 4, y + 3)], fill=16)
        dr.point([(x + 2, y + 7), (x + 4, y + 7)], fill=shade)
        dr.line([(x + 6, y + 2), (x + 6, y + 5)], fill=shade)
    def bone(self, x, y, a, bone=10):
        x, y = snap(x) + 4, snap(y) + 3
        a = round(a / (math.pi / 4)) * (math.pi / 4)
        dr = self.dr
        dx, dy = math.cos(a) * 5, math.sin(a) * 5
        dr.line([(x - dx, y - dy), (x + dx, y + dy)], fill=bone)
        for s in (-1, 1):
            dr.point([(x + s * dx - 1, y + s * dy), (x + s * dx + 1, y + s * dy), (x + s * dx, y + s * dy - 1)], fill=bone)
    def ribs(self, x, y, bone=10, shade=11):
        x, y = snap(x), snap(y) + 5
        dr = self.dr
        dr.line([(x, y), (x + 14, y)], fill=shade)
        for k in range(4):
            dr.arc([x + k * 3, y - 5, x + k * 3 + 6, y + 5], 200, 340, fill=bone)
            dr.arc([x + k * 3, y - 1, x + k * 3 + 6, y + 9], 20, 160, fill=bone)
    def tomb(self, x, y, broken, lit=8, dark=7, hi=9):
        x, y = snap(x) + 1, snap(y)
        dr = self.dr
        if broken:
            dr.polygon([(x, y + 14), (x, y + 4), (x + 3, y + 2), (x + 5, y + 6), (x + 9, y + 1), (x + 9, y + 14)], fill=lit)
        else:
            dr.rectangle([x, y + 4, x + 9, y + 14], fill=lit); dr.ellipse([x, y, x + 9, y + 8], fill=lit)
        dr.line([(x + 9, y + 4), (x + 9, y + 14)], fill=dark)
        dr.line([(x + 2, y + 6), (x + 7, y + 6)], fill=dark); dr.line([(x + 3, y + 9), (x + 6, y + 9)], fill=dark)
        dr.line([(x - 1, y + 15), (x + 11, y + 15)], fill=16)
        dr.line([(x + 1, y + 2), (x + 1, y + 12)], fill=hi)
    def stake(self, x, y, wood=11, dark=7):
        x, y = snap(x) + 3, snap(y) + 6
        dr = self.dr
        dr.line([(x, y), (x, y + 16)], fill=wood); dr.line([(x + 1, y + 2), (x + 1, y + 16)], fill=dark)
        self.skull(x - 3, y - 6)
        dr.point([(x, y + 3), (x, y + 6), (x + 1, y + 4)], fill=5)
    def candle(self, x, y, bone=10):
        x, y = snap(x) + 3, snap(y) + 4
        dr = self.dr
        dr.rectangle([x - 1, y - 2, x + 1, y + 3], fill=bone)
        dr.point([(x, y - 3)], fill=15); dr.point([(x, y - 4)], fill=14)
    def ring(self, cx, cy, rad, star=True, segs=True):
        # ritual circle carved into the ground, glow colours 12..15 rotate by angle
        arr = self.dec
        y0, y1 = max(0, int(cy - rad - 2)), min(H, int(cy + rad + 3))
        x0, x1 = max(0, int(cx - rad - 2)), min(W, int(cx + rad + 3))
        for y in range(y0, y1):
            for x in range(x0, x1):
                d = math.hypot(x - cx, y - cy)
                if d > rad + 1: continue
                ang = math.degrees(math.atan2(y - cy, x - cx)) % 360
                g = 12 + int(ang // 22.5) % 4
                if rad - 1.2 <= d <= rad + 0.6 or rad - 9.6 <= d <= rad - 8.8:
                    arr[y, x] = g
                elif segs and rad - 7.5 <= d <= rad - 2.5 and int(ang) % 30 < 4:
                    arr[y, x] = g
                elif d < rad - 9.6 and (x + y) % 2 == 0:
                    arr[y, x] = 1
        if star:
            dr = self.pil()
            pts = [(cx + (rad - 10) * math.cos(math.radians(-90 + 144 * k)), cy + (rad - 10) * math.sin(math.radians(-90 + 144 * k))) for k in range(6)]
            for k in range(5):
                dr.line([pts[k], pts[k + 1]], fill=13, width=1)
            self.back()
            arr = self.dec
            for y in range(y0, y1):
                for x in range(x0, x1):
                    if arr[y, x] == 13 and math.hypot(x - cx, y - cy) < rad - 9.6:
                        arr[y, x] = 12 + int(math.hypot(x - cx, y - cy) // 9) % 4
    def border(self, kind):
        self.composite()
        arr = self.img
        arr[0:24, :] = 0
        if kind == 'iron':
            pat = ["9..9..9.", "9..9..9.", "89889889", "88888888", "77777777", "17.17.17", "17.17.17", "07707707"]
            post = [[0, 9, 9, 9, 9, 9, 0, 0], [0, 10, 10, 10, 10, 10, 11, 0], [0, 10, 0, 10, 0, 10, 11, 0], [0, 10, 10, 10, 10, 10, 11, 0],
                    [0, 0, 10, 11, 10, 11, 0, 0], [0, 0, 5, 7, 8, 7, 0, 0], [0, 0, 4, 8, 8, 7, 0, 0], [0, 7, 7, 8, 8, 7, 7, 0]]
        elif kind == 'stakes':
            pat = ["..B..B..", ".BB..BB.", ".B7..B7.", "BB7.BB7.", "B77.B77.", "B77BB77B", "7777777.", "07707707"]
            post = [[0, 0, 10, 10, 10, 0, 0, 0], [0, 10, 10, 10, 10, 10, 0, 0], [0, 10, 0, 10, 0, 10, 0, 0], [0, 10, 10, 10, 10, 10, 0, 0],
                    [0, 0, 10, 11, 10, 0, 0, 0], [0, 0, 11, 7, 11, 0, 0, 0], [0, 0, 11, 7, 11, 0, 0, 0], [0, 7, 11, 7, 11, 7, 0, 0]]
        elif kind == 'bone':
            pat = ["A..AA..A", "AA.AA.AA", ".AAAAAA.", "..AAAA..", "BBBBBBBB", "A.B..B.A", "AAB..BAA", ".ABBBBA."]
            post = [[0, 10, 10, 10, 10, 10, 10, 0], [10, 10, 11, 10, 10, 11, 10, 10], [10, 0, 0, 10, 10, 0, 0, 10], [10, 10, 11, 10, 10, 11, 10, 10],
                    [0, 10, 10, 11, 11, 10, 10, 0], [0, 0, 10, 10, 10, 10, 0, 0], [0, 0, 11, 10, 10, 11, 0, 0], [0, 11, 11, 11, 11, 11, 11, 0]]
        else:  # chains
            pat = ["8..88..8", ".8.88.8.", "..8..8..", ".8.88.8.", "8..88..8", "7..77..7", "7777777.", "0E700E70"]
            post = [[0, 0, 8, 8, 8, 0, 0, 0], [0, 8, 14, 15, 14, 8, 0, 0], [0, 8, 15, 15, 15, 8, 0, 0], [0, 8, 14, 15, 14, 8, 0, 0],
                    [0, 0, 8, 8, 8, 0, 0, 0], [0, 0, 7, 7, 7, 0, 0, 0], [0, 0, 7, 7, 7, 0, 0, 0], [0, 7, 7, 7, 7, 7, 0, 0]]
        tile = np.array([[0 if ch == '.' else int(ch, 16) for ch in row] for row in pat], dtype=np.uint8)
        for tx in range(64):
            arr[24:32, tx * 8:tx * 8 + 8] = tile
            arr[504:512, tx * 8:tx * 8 + 8] = tile[::-1]
        side = tile.T.copy()
        for ty in range(3, 64):
            arr[ty * 8:ty * 8 + 8, 0:8] = side
            arr[ty * 8:ty * 8 + 8, 504:512] = side[:, ::-1]
        post = np.array(post, dtype=np.uint8)
        for tx in list(range(0, 64, 8)) + [63]:
            arr[24:32, tx * 8:tx * 8 + 8] = post
            arr[504:512, tx * 8:tx * 8 + 8] = post
        for ty in list(range(3, 64, 8)) + [63]:
            arr[ty * 8:ty * 8 + 8, 0:8] = post
            arr[ty * 8:ty * 8 + 8, 504:512] = post

# ---------------------------------------------------------------- variant 0: graveyard ritual (waves 1-5)
def graveyard():
    cols = [(0, 0, 0), (26, 15, 19), (38, 23, 27), (56, 36, 38), (64, 4, 12), (116, 10, 20), (180, 26, 34),
            (40, 38, 50), (82, 76, 94), (134, 126, 146), (150, 138, 118), (92, 82, 70),
            (40, 6, 30), (80, 10, 50), (140, 20, 70), (220, 50, 90)]
    glow = [(30, 4, 24), (70, 8, 44), (140, 16, 60), (230, 50, 80)]
    S = Scene(666, cols, glow)
    S.ground(1, [2, 2, 2, 3], 9, lambda t, r, s: (t.__setitem__((r.randrange(6), slice(0, 2)), 3) if s >= 4 else None))
    dr = S.pil()
    for _ in range(5):
        S.crack(S.R.randrange(20, 490), S.R.randrange(44, 490), S.R.uniform(0, 6.28), 10, 1, 1)
    S.back()
    S.ring(255.5, 267.5, 56)
    dr = S.pil()
    for (x, y, s) in ((70, 90, 9), (430, 100, 8), (60, 420, 10), (440, 430, 9), (256, 410, 6), (250, 120, 6), (140, 260, 7), (380, 270, 7)):
        S.pool(x, y, s, 4, 5, 6)
    def trail(x, y, a, n):
        for i in range(n):
            x += math.cos(a) * 2; y += math.sin(a) * 2; a += S.R.uniform(-0.2, 0.2)
            if not inplay(x, y): return
            if S.R.random() < 0.8:
                dr.point([(x, y)], fill=4 if i % 3 else 5); dr.point([(x, y + 1)], fill=4)
    trail(76, 96, 0.4, 24); trail(430, 430, -2.6, 20)
    for (x, y) in ((120, 320), (380, 110), (470, 250), (40, 220), (330, 440), (190, 70), (300, 380), (90, 160), (420, 350)):
        S.skull(x, y)
    for _ in range(12):
        x, y = S.R.randrange(16, 490), S.R.randrange(42, 490)
        if math.hypot(x - 256, y - 268) > 70: S.bone(x, y, S.R.uniform(0, 3.14))
    S.ribs(400, 300); S.ribs(110, 180); S.ribs(300, 460)
    for (x, y, b) in ((30, 44, 0), (470, 40, 1), (26, 470, 1), (472, 460, 0), (180, 430, 1), (330, 420, 0), (120, 60, 1), (360, 60, 0),
                      (40, 300, 0), (460, 180, 1), (200, 180, 0), (330, 190, 1)):
        S.tomb(x, y, b)
    S.stake(140, 420); S.stake(380, 70); S.stake(80, 280); S.stake(440, 300)
    for k in range(5):
        a = math.radians(-90 + 72 * k)
        S.candle(int(255.5 + 64 * math.cos(a)), int(267.5 + 64 * math.sin(a)))
    S.back()
    S.border('iron')
    return S

# ---------------------------------------------------------------- variant 1: blood swamp (waves 6-10)
def swamp():
    cols = [(0, 0, 0), (14, 20, 14), (22, 30, 20), (34, 42, 26), (60, 6, 14), (110, 14, 24), (170, 30, 40),
            (28, 22, 16), (54, 42, 28), (86, 70, 44), (150, 142, 120), (96, 88, 72),
            (10, 40, 20), (20, 90, 40), (50, 160, 70), (140, 240, 150)]
    glow = [(8, 30, 16), (16, 70, 34), (40, 140, 60), (120, 230, 140)]
    S = Scene(777, cols, glow)
    def reeds(t, r, s):
        if s >= 3:
            x = r.randrange(7); t[2:8, x] = 3; t[1, x] = 2
    S.ground(1, [2, 2, 3], 8, reeds)
    dr = S.pil()
    # murky water pools (dark) with blood seeping in
    for (x, y, s) in ((90, 110, 14), (420, 90, 12), (100, 410, 13), (410, 420, 14), (256, 160, 10), (256, 400, 10), (170, 280, 9), (350, 290, 9)):
        S.pool(x, y, s, 7, 4, 5)
        S.pool(x + 6, y + 4, max(3, s // 2), 4, 5, 6)
    # rotten logs
    def log(x, y, ln, a):
        x, y = snap(x), snap(y) + 4
        dx, dy = math.cos(a) * ln, math.sin(a) * ln
        dr.line([(x, y), (x + dx, y + dy)], fill=8, width=5)
        dr.line([(x, y - 1), (x + dx, y + dy - 1)], fill=9, width=1)
        dr.line([(x + 2, y + 2), (x + dx - 2, y + dy + 2)], fill=7, width=1)
        for k in range(3):
            px, py = x + dx * (k + 1) / 4, y + dy * (k + 1) / 4
            dr.point([(px, py - 2), (px + 1, py + 1)], fill=12 + k % 2)
    log(60, 250, 40, 0.3); log(400, 230, 36, -0.5); log(230, 60, 30, 0.1); log(300, 470, 34, -0.2); log(150, 360, 28, 1.1)
    # drowned bones and skulls poking out of the mud
    for (x, y) in ((140, 130), (380, 150), (70, 330), (440, 330), (256, 300), (210, 220), (320, 370), (470, 470), (30, 60)):
        S.skull(x, y)
    for _ in range(14):
        S.bone(S.R.randrange(16, 490), S.R.randrange(42, 490), S.R.uniform(0, 3.14))
    S.ribs(330, 100); S.ribs(130, 450)
    # dead reed clumps
    REED = [[(0, 6, 0, 3), (2, 8, 1, 9), (4, 5, -1, 3)], [(1, 7, 0, 9), (3, 4, 1, 3), (5, 8, 0, 3), (7, 6, -1, 9)], [(0, 4, 1, 9), (2, 7, 0, 3)]]
    for _ in range(40):
        x, y = snap(S.R.randrange(16, 490)), snap(S.R.randrange(44, 490)) + 7
        for (k, h, dx, c) in REED[S.R.randrange(3)]:
            dr.line([(x + k, y), (x + k + dx, y - h)], fill=c)
    # wooden stakes with skulls
    S.stake(200, 420, 9, 7); S.stake(330, 80, 9, 7); S.stake(60, 180, 9, 7); S.stake(450, 400, 9, 7)
    S.back()
    # will-o'-wisp glow rings (small, no star) at the five points of a pentagon
    for k in range(5):
        a = math.radians(-90 + 72 * k)
        S.ring(255.5 + 110 * math.cos(a), 267.5 + 110 * math.sin(a), 18, star=False, segs=False)
    S.ring(255.5, 267.5, 30, star=True, segs=False)
    S.border('stakes')
    return S

# ---------------------------------------------------------------- variant 2: bone crypt (waves 11-15)
def crypt():
    cols = [(0, 0, 0), (30, 28, 36), (40, 38, 48), (54, 50, 64), (70, 6, 14), (120, 12, 22), (180, 30, 40),
            (18, 16, 22), (92, 86, 104), (140, 132, 156), (196, 186, 160), (120, 110, 96),
            (10, 20, 50), (20, 50, 110), (50, 110, 200), (160, 220, 255)]
    glow = [(8, 16, 40), (16, 40, 100), (40, 100, 190), (150, 220, 255)]
    S = Scene(888, cols, glow)
    # flagstones: 16x16 slabs with mortar lines
    tiles = []
    for s in range(8):
        r = random.Random(s + 50)
        t = np.full((8, 8), 2, dtype=np.uint8)
        if s & 1: t[:, 7] = 7
        if s & 2: t[7, :] = 7
        for _ in range(5):
            t[r.randrange(8), r.randrange(8)] = r.choice([1, 3, 3])
        if s >= 6:
            t[r.randrange(7), r.randrange(7)] = 1
        tiles.append(t)
    for ty in range(4, 63):
        for tx in range(1, 63):
            k = ((tx & 1) | ((ty & 1) << 1)) ^ (S.R.randrange(2) * 4 if S.R.random() < 0.25 else 0)
            S.img[ty * 8:ty * 8 + 8, tx * 8:tx * 8 + 8] = tiles[k & 7]
    dr = S.pil()
    for _ in range(4):
        S.crack(S.R.randrange(20, 490), S.R.randrange(44, 490), S.R.uniform(0, 6.28), 10, 0, 7)
    # dried blood on the stones
    for (x, y, s) in ((80, 80, 7), (430, 120, 6), (90, 440, 7), (420, 440, 8), (250, 140, 5), (260, 420, 6)):
        S.pool(x, y, s, 4, 5, 6)
    # pillars (broken) and sarcophagi
    def pillar(x, y, h):
        x, y = snap(x) + 3, snap(y) + 4
        dr.rectangle([x, y, x + 9, y + h], fill=8); dr.line([(x + 9, y), (x + 9, y + h)], fill=7)
        dr.line([(x + 1, y), (x + 1, y + h)], fill=9)
        dr.rectangle([x - 2, y + h - 2, x + 11, y + h + 1], fill=9); dr.line([(x - 2, y + h + 2), (x + 11, y + h + 2)], fill=16)
        dr.polygon([(x, y), (x + 3, y - 4), (x + 6, y - 1), (x + 9, y)], fill=8)
    for (x, y, h) in ((40, 60, 26), (460, 56, 20), (36, 440, 22), (460, 436, 28), (150, 100, 16), (360, 410, 18)):
        pillar(x, y, h)
    def coffin(x, y, open_):
        x, y = snap(x), snap(y)
        dr.polygon([(x + 3, y), (x + 13, y), (x + 16, y + 6), (x + 14, y + 26), (x + 2, y + 26), (x, y + 6)], fill=9)
        dr.polygon([(x + 4, y + 2), (x + 12, y + 2), (x + 14, y + 6), (x + 13, y + 24), (x + 3, y + 24), (x + 2, y + 6)], fill=7 if open_ else 8)
        dr.line([(x + 2, y + 27), (x + 15, y + 27)], fill=16)
        if open_:
            S.skull(x + 5, y + 5); dr.line([(x + 6, y + 15), (x + 10, y + 22)], fill=10); dr.line([(x + 10, y + 15), (x + 6, y + 22)], fill=10)
        else:
            dr.line([(x + 8, y + 5), (x + 8, y + 20)], fill=11); dr.line([(x + 5, y + 9), (x + 11, y + 9)], fill=11)
    coffin(100, 220, 1); coffin(400, 230, 0); coffin(230, 60, 0); coffin(250, 430, 1); coffin(60, 330, 0); coffin(430, 340, 1)
    # bone piles
    for (x, y) in ((180, 400), (330, 110), (470, 250), (30, 220), (200, 160), (320, 350)):
        for k in range(6):
            S.bone(x + S.R.randrange(-8, 9), y + S.R.randrange(-5, 6), S.R.uniform(0, 3.14))
        S.skull(x - 2, y - 4)
    for _ in range(8):
        S.skull(S.R.randrange(16, 480), S.R.randrange(44, 480))
    S.ribs(130, 300); S.ribs(380, 170)
    # soul candles in a ring
    for k in range(8):
        a = math.radians(45 * k)
        S.candle(int(255.5 + 84 * math.cos(a)), int(267.5 + 84 * math.sin(a)))
    S.back()
    S.ring(255.5, 267.5, 72, star=True, segs=True)
    S.border('bone')
    return S

# ---------------------------------------------------------------- variant 3: hellmouth (waves 16-20)
def hell():
    cols = [(0, 0, 0), (18, 8, 8), (28, 12, 10), (40, 18, 14), (60, 10, 10), (120, 20, 14), (190, 40, 20),
            (30, 26, 30), (60, 52, 56), (100, 88, 92), (110, 100, 90), (60, 54, 48),
            (120, 10, 0), (200, 50, 0), (255, 130, 10), (255, 230, 90)]
    glow = [(100, 8, 0), (190, 40, 0), (250, 120, 10), (255, 235, 110)]
    S = Scene(999, cols, glow)
    S.ground(1, [2, 2, 3, 0], 10)
    dr = S.pil()
    # lava fissures: random walks on the 8px grid stamped from four segment tiles
    FIS = {
        'h': ["........", "..44..4.", "4CCCCC44", "CDDEEDDC", "4CDEEDC4", ".44CC4..", "........", "........"],
        'v': ["...4C4..", "..4CDC4.", "..4DEC4.", "..CDED..", "..4EDC4.", "..4CDC4.", "...CD4..", "..4C4..."],
        'a': ["44......", "4CC4....", ".4DEC4..", "..4DEC4.", "...4DEC4", "....4CC4", ".....44.", "........"],
        'b': ["......44", "....4CC4", "..4CED4.", ".4CED4..", "4CED4...", "4CC4....", ".44.....", "........"],
    }
    FT = {k: np.array([[0 if ch == '.' else int(ch, 16) for ch in row] for row in rows], dtype=np.uint8) for k, rows in FIS.items()}
    DIRS = [(1, 0, 'h'), (-1, 0, 'h'), (0, 1, 'v'), (0, -1, 'v'), (1, 1, 'a'), (-1, -1, 'a'), (1, -1, 'b'), (-1, 1, 'b')]
    def fissure(tx, ty, d, n):
        for i in range(n):
            if not (2 <= tx <= 61 and 5 <= ty <= 61): return
            dx, dy, k = DIRS[d]
            cell = S.dec[ty * 8:ty * 8 + 8, tx * 8:tx * 8 + 8]
            t = FT[k]
            m = t != 0
            cell[m] = np.maximum(cell[m], t[m])
            tx += dx; ty += dy
            if S.R.random() < 0.5: d = S.R.choice([x for x in range(8) if DIRS[x][0] * dx + DIRS[x][1] * dy > 0 and x != d])
            if S.R.random() < 0.08: fissure(tx, ty, S.R.randrange(8), n // 2)
    S.back()
    for (tx, ty, d) in ((5, 10, 4), (58, 8, 7), (7, 57, 6), (56, 56, 5), (32, 5, 2), (4, 33, 0), (60, 34, 1), (32, 61, 3)):
        fissure(tx, ty, d, 22)
    dr = S.pil()
    # charred skulls and bones
    for (x, y) in ((120, 120), (400, 100), (90, 400), (420, 400), (256, 150), (256, 390), (180, 300), (330, 240), (470, 200), (40, 330)):
        S.skull(x, y, 10, 11)
    for _ in range(16):
        S.bone(S.R.randrange(16, 490), S.R.randrange(42, 490), S.R.uniform(0, 3.14), 10)
    S.ribs(350, 420, 10, 11); S.ribs(150, 90, 10, 11)
    # fire pits
    def pit(x, y):
        x, y = snap(x) + 4, snap(y) + 4
        dr.ellipse([x - 9, y - 5, x + 9, y + 5], fill=7)
        dr.ellipse([x - 7, y - 4, x + 7, y + 4], fill=12)
        dr.ellipse([x - 5, y - 3, x + 5, y + 3], fill=13)
        dr.ellipse([x - 3, y - 2, x + 3, y + 2], fill=14)
        dr.point([(x, y - 1), (x - 1, y)], fill=15)
    for (x, y) in ((70, 70), (440, 70), (70, 470), (440, 470), (256, 90), (256, 450), (60, 270), (450, 270)):
        pit(x, y)
    # obsidian spikes
    def spike(x, y, h):
        x, y, h = snap(x) + 1, snap(y) + 7, (h // 4) * 4
        dr.polygon([(x, y), (x + 3, y - h), (x + 6, y)], fill=8); dr.line([(x + 3, y - h), (x + 3, y)], fill=9)
        dr.line([(x - 1, y + 1), (x + 7, y + 1)], fill=16)
    for _ in range(14):
        x, y = S.R.randrange(20, 480), S.R.randrange(50, 480)
        if math.hypot(x - 256, y - 268) > 100: spike(x, y, S.R.randrange(8, 18))
    S.back()
    S.ring(255.5, 267.5, 80, star=True, segs=True)
    S.border('chains')
    return S

# ---------------------------------------------------------------- build all variants
variants = [graveyard(), swamp(), crypt(), hell()]
pal_file = open(os.path.join(OUT, "arenapal.bin"), "wb")
glow_lines = ["; generated by arenagen.py", "ArenaGlowTab:"]
for v, S in enumerate(variants):
    arr = S.img
    arr[0:24, :] = 0
    tiles = [[[0] * 8 for _ in range(8)]]
    index = {tkey(tiles[0]): (0, 0)}
    # SNES 64x64 map = four 32x32 screens: top-left, top-right, bottom-left, bottom-right
    words = []
    for sy in range(2):
        for sx in range(2):
            sub = arr[sy * 256:(sy + 1) * 256, sx * 256:(sx + 1) * 256]
            words += to_map(sub, tiles, index, 3, 32, 32)
    print("arena %d BG1 tiles: %d" % (v, len(tiles)))
    if os.environ.get('DBG'):
        import collections
        print(len(tiles))
    assert len(tiles) <= 512, len(tiles)
    with open(os.path.join(OUT, "arena%d_bg1.bin" % v), "wb") as f:
        for t in tiles: f.write(enc4(t))
    wmap("arena%d.map" % v, words)
    wpal(pal_file, S.cols)
    for ph in range(8):
        cols = []
        for k in range(4):
            b = 0.5 + 0.5 * math.cos((k * 2 - ph) * math.pi / 4)
            cols.append(lerp(S.glow[0], S.glow[3], b ** 2))
        glow_lines.append("    .word " + ", ".join(w(c) for c in cols))
    # preview
    pal = S.cols
    rgb = np.array([pal[q] for q in arr.flatten()], dtype=np.uint8).reshape(H, W, 3)
    Image.fromarray(rgb).save(os.path.join(OUT, "..", "arena%d_preview.png" % v))

# ------------------------------------------------------------------ BG2: darkness vignette (subtracted), screen-fixed
vig = np.zeros((256, 256), dtype=np.uint8)
B = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
for y in range(256):
    for x in range(256):
        if y < 24 or y >= 224:
            continue
        dx, dy = ((x & ~7) + 4 - 128) / 150.0, ((y & ~7) + 4 - 122) / 118.0
        d = math.sqrt(dx * dx + dy * dy)
        v = min(3.0, max(0.0, (d - 0.42) / 0.5) * 3.0)
        lv, fr = int(v), int((v - int(v)) * 8) / 8.0
        q = min(3, lv + (1 if fr > (B[y % 4][x % 4] + 0.5) / 16.0 else 0))
        vig[y, x] = max(0, q)
btiles = [[[0] * 8 for _ in range(8)]]
bindex = {tkey(btiles[0]): (0, 0)}
bw = to_map(vig, btiles, bindex, 6, 32, 32)
print("arena BG2 tiles:", len(btiles))
assert len(btiles) <= 256
with open(os.path.join(OUT, "arena_bg2.bin"), "wb") as f:
    for t in btiles: f.write(enc4(t))
wmap("arena_bg2.map", bw)
VIG = [(0, 0, 0), (8, 24, 22), (20, 52, 48), (36, 88, 80)]
wpal(pal_file, VIG)
pal_file.close()

# ------------------------------------------------------------------ animation tables
L = glow_lines
L.append("ArenaHeartTab:")   # 16 phases: colour 0..3 of the vignette palette, beating red
for ph in range(16):
    beat = max(math.exp(-((ph - 1) / 1.2) ** 2), 0.7 * math.exp(-((ph - 4) / 1.2) ** 2))
    cols = [(0, 0, 0)]
    for k in range(1, 4):
        base = VIG[k]
        hot = (0, min(248, int(base[1] * 1.6) + 30), min(248, int(base[2] * 1.6) + 30))
        cols.append(lerp(base, hot, beat))
    L.append("    .word " + ", ".join(w(c) for c in cols))
L.append("ArenaCalmTab:")
L.append("    .word " + ", ".join(w(c) for c in VIG))
open(os.path.join(OUT, "arena.inc"), "w").write("\n".join(L) + "\n")
