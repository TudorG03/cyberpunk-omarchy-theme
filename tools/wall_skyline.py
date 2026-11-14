"""Wallpaper: megacity skyline in red smog, neon signage and rain."""
import sys
import numpy as np
import fx

W, H = 3440, 1440
OUT = sys.argv[1] if len(sys.argv) > 1 else "skyline.jpg"
SEED = int(sys.argv[2]) if len(sys.argv) > 2 else 2077
rng = np.random.default_rng(SEED)

HORIZON = int(H * 0.80)

img = fx.vgradient(W, H, [(0, "#040208"), (0.35, "#0d0512"), (0.62, "#2a0818"), (0.8, "#5a1222"), (1, "#1a0610")])
emit = np.zeros_like(img)

# Smog: low-frequency noise tinted red-magenta, densest near the horizon.
n = fx.noise2d(W, H, 5, rng, 5)
ys = np.linspace(0, 1, H, dtype=np.float32)[:, None]
band = np.exp(-((ys - 0.72) / 0.22) ** 2)
img += (n ** 2 * band)[..., None] * fx.hexc("#ff2d55") * 0.22
img += (n * np.exp(-((ys - 0.25) / 0.2) ** 2))[..., None] * fx.hexc("#2a1240") * 0.25

# A city-wide glow bleeding up from below the skyline, off-centre.
yy, xx = np.ogrid[0:H, 0:W]
blob = np.exp(-(((xx - W * 0.62) / (W * 0.35)) ** 2 + ((yy - HORIZON) / (H * 0.30)) ** 2))
img += blob[..., None].astype(np.float32) * fx.hexc("#ff3355") * 0.35
blob2 = np.exp(-(((xx - W * 0.18) / (W * 0.2)) ** 2 + ((yy - HORIZON) / (H * 0.22)) ** 2))
img += blob2[..., None].astype(np.float32) * fx.hexc("#ff7a3d") * 0.18

WINDOW_WARM = ["#ffb070", "#ffcf8a", "#ff8a5c", "#fff1c0"]
WINDOW_COOL = ["#5ef6ff", "#8ad8ff", "#b8f6ff"]
WINDOW_PINK = ["#ff4fa8", "#ff7ac0"]


def building(x0, top, bw, base_col, haze, lit, cell, palette, k, steps=True):
    x1 = x0 + bw
    col = fx.hexc(base_col) * (1 - haze) + fx.hexc("#5a1222") * haze
    fx.put(img, x0, top, x1, H, col)
    # Set-backs on the crown.
    if steps and bw > 60 and rng.random() < 0.6:
        s = int(bw * rng.uniform(0.15, 0.3))
        sh = int(rng.uniform(20, 70))
        fx.put(img, x0 + s, top - sh, x1 - s, top, col)
        if rng.random() < 0.7:
            ax = x0 + bw // 2 + int(rng.uniform(-bw * 0.2, bw * 0.2))
            ah = int(rng.uniform(40, 160))
            fx.put(img, ax - 1, top - sh - ah, ax + 2, top - sh, col)
            fx.add(emit, ax - 2, top - sh - ah - 3, ax + 3, top - sh - ah + 2, "#ff2030", 2.0)
    # Edge highlight from the smog glow.
    fx.add(img, x0, top, x0 + 2, H, "#ff3355", 0.06 * (1 - haze))
    # Windows.
    cw, chh = cell
    gx, gy = max(1, cw // 3), max(1, chh // 3)
    rows = (H - top) // chh
    cols = max(1, (bw - 6) // cw)
    if rows <= 0:
        return
    on = rng.random((rows, cols)) < lit
    # Whole floors switched on or off, as offices are.
    floor = rng.random(rows) < 0.25
    on[floor] = rng.random((floor.sum(), cols)) < lit * 2.5
    pal = [fx.hexc(c) for c in palette]
    for r in range(rows):
        y = top + 4 + r * chh
        if y > H:
            break
        for c in np.nonzero(on[r])[0]:
            x = x0 + 3 + c * cw
            colw = pal[rng.integers(len(pal))] * rng.uniform(0.35, 1.0)
            fx.add(emit, x, y, x + cw - gx, y + chh - gy, colw, k)


# Far layer: hazy, dense, small windows.
x = -20
while x < W:
    bw = int(rng.uniform(30, 110))
    top = HORIZON - int(rng.gamma(2.2, 70)) - 30
    building(x, top, bw, "#1c0a16", 0.55, 0.05, (5, 7), WINDOW_WARM, 0.14)
    x += bw + int(rng.uniform(-10, 6))

# Mid layer.
mid_haze = fx.vgradient(W, H, [(0, "#000000"), (1, "#000000")])
x = -40
while x < W:
    bw = int(rng.uniform(60, 190))
    top = HORIZON - int(rng.gamma(2.0, 130)) - 60
    building(x, top, bw, "#12060e", 0.3, 0.055, (7, 10), WINDOW_WARM + WINDOW_COOL, 0.26)
    x += bw + int(rng.uniform(4, 40))

# Fog band between mid and near.
fog = np.exp(-((ys - 0.83) / 0.06) ** 2) * (0.6 + 0.4 * n)
img += fog[..., None] * fx.hexc("#ff3b5c") * 0.10

# Near layer: two megatowers and dark blocks with signage.
sign_items = []
emit_signs = []


def tower(x0, bw, top, crown=True):
    col = fx.hexc("#07030a")
    fx.put(img, x0, top, x0 + bw, H, col)
    # Stepped crown with a lit band.
    if crown:
        for i in range(3):
            s = int(bw * (0.08 + 0.1 * i))
            h = int(40 + 30 * i)
            t = top - h * (i + 1) // 1
            fx.put(img, x0 + s, t, x0 + bw - s, top - h * i, col)
            fx.add(emit, x0 + s, top - h * i - 4, x0 + bw - s, top - h * i - 1, "#ff6158", 0.9)
        mast_x = x0 + bw // 2
        mt = top - 3 * 70 - 260
        fx.put(img, mast_x - 3, mt, mast_x + 3, top - 200, col)
        fx.add(emit, mast_x - 4, mt - 4, mast_x + 4, mt + 4, "#ff2030", 3.0)
    # Vertical light strips running the full height.
    for sx in (x0 + 6, x0 + bw - 9):
        fx.add(emit, sx, top, sx + 3, H, "#ff6158", 0.35)
    # Sparse window grid with a cool cast.
    rows = (H - top) // 14
    cols = (bw - 30) // 12
    on = rng.random((rows, cols)) < 0.06
    for r, c in zip(*np.nonzero(on)):
        x = x0 + 15 + c * 12
        y = top + 8 + r * 14
        fx.add(emit, x, y, x + 8, y + 9, fx.hexc(WINDOW_COOL[rng.integers(3)]) * rng.uniform(0.2, 0.7), 0.6)


tower(int(W * 0.56), 260, int(H * 0.30))
tower(int(W * 0.30), 170, int(H * 0.45))

x = -30
while x < W:
    bw = int(rng.uniform(120, 300))
    top = HORIZON - int(rng.uniform(80, 340)) + 40
    if int(W * 0.54) < x < int(W * 0.66) or int(W * 0.28) < x < int(W * 0.36):
        top += 160
    fx.put(img, x, top, x + bw, H, "#050207")
    rows = (H - top) // 12
    cols = (bw - 8) // 10
    if rows > 0 and cols > 0:
        on = rng.random((rows, cols)) < 0.025
        for r, c in zip(*np.nonzero(on)):
            xx0 = x + 5 + c * 10
            y = top + 6 + r * 12
            fx.add(emit, xx0, y, xx0 + 6, y + 7, fx.hexc(WINDOW_WARM[rng.integers(4)]) * 0.5, 0.5)
    # Neon signage on some near buildings.
    if rng.random() < 0.65:
        palette = ["#ff2a9d", "#5ef6ff", "#fcee0a", "#ff4655", "#3df5a0", "#ff9b3d"]
        c = palette[rng.integers(len(palette))]
        word = fx.NEON_WORDS[rng.integers(len(fx.NEON_WORDS))]
        size = int(rng.uniform(26, 44))
        if rng.random() < 0.6:
            # Vertical sign hanging off the side.
            sx = x + (8 if rng.random() < 0.5 else bw - size - 18)
            sy = top + int(rng.uniform(20, 120))
            box_h = int(len(word) * size * 1.08 + 20)
            fx.put(img, sx - 6, sy - 6, sx + size + 10, sy + box_h, "#0a0408")
            m = fx.line_mask(W, H, [[(sx - 6, sy - 6), (sx + size + 10, sy - 6), (sx + size + 10, sy + box_h), (sx - 6, sy + box_h), (sx - 6, sy - 6)]], 2)
            fx.emit_mask(emit, m, c, 0.8)
            sign_items.append(((sx + size // 2 + 2, sy + 4, word, "jp", size, {"vertical": True}), c))
        else:
            sx = x + int(rng.uniform(10, max(11, bw - 200)))
            sy = top + int(rng.uniform(30, 90))
            sign_items.append(((sx, sy, word, "jp", size), c))
    x += bw + int(rng.uniform(0, 30))

for item, c in sign_items:
    m = fx.text_mask(W, H, [item])
    flicker = 0.25 if rng.random() < 0.12 else 1.0
    fx.emit_mask(emit, m, c, 1.6 * flicker)

# Holographic billboard on the big tower: an angular panel of cyan scan text.
bx, by, bw_, bh_ = int(W * 0.56) - 210, int(H * 0.40), 200, 300
poly = fx.chamfer(bx, by, bx + bw_, by + bh_, 22)
pm = fx.polygon_mask(W, H, [poly], 2)
fx.paint(img, pm, "#05141a", 0.85)
edge = fx.line_mask(W, H, [poly + [poly[0]]], 2)
fx.emit_mask(emit, edge, "#5ef6ff", 1.1)
for sy in (by + 40, by + bh_ - 40):
    fx.put(img, bx + bw_, sy, int(W * 0.56) + 2, sy + 6, "#07030a")
    fx.add(emit, bx + bw_, sy + 2, int(W * 0.56), sy + 3, "#5ef6ff", 0.4)
hud = [(bx + 18, by + 18, "NIGHT", "raj", 64), (bx + 18, by + 78, "CITY", "raj", 64),
       (bx + 20, by + 160, "ナイトシティ", "jp", 26), (bx + 20, by + 205, "DISTRICT 07 // ONLINE", "mono", 15),
       (bx + 20, by + 228, "POP 6.4M  //  DENSITY MAX", "mono", 15), (bx + 20, by + 251, "WEATHER: ACID RAIN", "mono", 15)]
fx.emit_mask(emit, fx.text_mask(W, H, hud), "#5ef6ff", 1.0)

# Street glow at the bottom.
street = np.exp(-((ys - 1.0) / 0.05) ** 2)
emit += street[..., None] * fx.hexc("#ff4655") * 0.25

# Flying cars: short light streaks.
for _ in range(7):
    fx_ = rng.uniform(0, W)
    fy = rng.uniform(H * 0.42, H * 0.62)
    L = rng.uniform(18, 60)
    m = fx.line_mask(W, H, [[(fx_, fy), (fx_ + L, fy - L * 0.04)]], 1.6)
    fx.emit_mask(emit, m, "#ff3040" if rng.random() < 0.5 else "#fff1d0", 1.2)

img = fx.glow(img, emit, ((3, 0.8), (14, 0.65), (60, 0.45), (240, 0.35)))

# The live wallpaper animates its own rain over this.
if len(sys.argv) > 3:
    np.save(sys.argv[3], img)

# Rain: thin slanted streaks, brighter where they catch neon.
rain = np.zeros((H, W), np.float32)
lines = []
for _ in range(2600):
    x0 = rng.uniform(-200, W)
    y0 = rng.uniform(-50, H)
    L = rng.uniform(15, 55)
    lines.append([(x0, y0), (x0 + L * 0.18, y0 + L)])
rain = fx.line_mask(W, H, lines, 1, 1)
lum = fx.blur(img, 40).mean(axis=2)
img += rain[..., None] * (0.03 + lum[..., None] * 0.35) * fx.hexc("#ffd0d8")

# Lens dressing.
img = fx.aberration(img, 2)
fx.vignette(img, 0.6)
fx.scanlines(img, 3, 0.05)
fx.grain(img, rng, 0.012)
fx.save(img, OUT)
print(OUT)
