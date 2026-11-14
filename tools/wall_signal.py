"""Wallpaper: a menu-screen composition. Glitched title, frames, readouts."""
import sys
import numpy as np
import fx

W, H = 3440, 1440
OUT = sys.argv[1] if len(sys.argv) > 1 else "signal.jpg"
rng = np.random.default_rng(int(sys.argv[2]) if len(sys.argv) > 2 else 451)

RED, CYAN, YEL = "#ff6158", "#5ef6ff", "#fcee0a"

img = fx.vgradient(W, H, [(0, "#0a080d"), (0.6, "#100a10"), (1, "#1a0a10")])
emit = np.zeros_like(img)
yy, xx = np.ogrid[0:H, 0:W]

# Red bloom behind the title.
b = np.exp(-(((xx - W * 0.36) / (W * 0.33)) ** 2 + ((yy - H * 0.52) / (H * 0.42)) ** 2)).astype(np.float32)
img += b[..., None] * fx.hexc("#ff3040") * 0.16

# Fine dot grid.
grid = ((xx % 24 == 0) & (yy % 24 == 0)).astype(np.float32)
img += grid[..., None] * fx.hexc(RED) * 0.10

# Diagonal hatch band in the lower right.
hatch = (((xx + yy) % 22) < 2).astype(np.float32)
band = ((xx > W * 0.70) & (xx < W - 90) & (yy > H * 0.74) & (yy < H * 0.80)).astype(np.float32)
img += (hatch * band)[..., None] * fx.hexc(RED) * 0.35

lines = []
# Outer frame with cut corners, broken on the top edge.
m = 70
c = 46
lines += [[(m, m + c), (m + c, m), (m + 900, m)], [(m + 960, m), (m + 980, m)],
          [(W - m - 600, m), (W - m - c, m), (W - m, m + c), (W - m, H * 0.42)],
          [(W - m, H * 0.47), (W - m, H - m - c), (W - m - c, H - m), (W * 0.55, H - m)],
          [(W * 0.52, H - m), (m + c, H - m), (m, H - m - c), (m, m + c)]]
fx.emit_mask(emit, fx.line_mask(W, H, lines, 2), RED, 0.55)

# Ticks along the left edge.
ticks = [[(m + 10, y), (m + (30 if i % 5 == 0 else 20), y)] for i, y in enumerate(range(260, int(H - 200), 18))]
fx.emit_mask(emit, fx.line_mask(W, H, ticks, 1.2), RED, 0.5)

# Title with glitch slices and RGB split.
tx, ty = int(W * 0.09), int(H * 0.30)
title = fx.text_mask(W, H, [(tx, ty, "NIGHT CITY", "raj", 330)])
sub = fx.text_mask(W, H, [(tx + 12, ty + 330, "ナイトシティ  //  FREE STATE OF NORTHERN CALIFORNIA", "jp", 40)])


def glitch(mask, n=7, maxs=34):
    out = mask.copy()
    for _ in range(n):
        y0 = int(rng.uniform(ty, ty + 330))
        h = int(rng.uniform(4, 26))
        s = int(rng.uniform(-maxs, maxs))
        out[y0:y0 + h] = np.roll(mask[y0:y0 + h], s, axis=1)
    return out


g = glitch(title)
img += np.roll(g, -6, axis=1)[..., None] * fx.hexc("#ff0040") * 0.35
img += np.roll(g, 6, axis=1)[..., None] * fx.hexc("#00e5ff") * 0.30
fx.paint(img, g, RED, 1.0)
fx.emit_mask(emit, g, RED, 0.12)
fx.paint(img, sub, "#ff8a80", 0.9)

# Yellow tag above the title.
tag = fx.chamfer(tx + 10, ty - 64, tx + 330, ty - 18, 12, "tr bl")
fx.paint(img, fx.polygon_mask(W, H, [tag], 2), YEL, 1)
fx.paint(img, fx.text_mask(W, H, [(tx + 26, ty - 64, "SYSTEM // ONLINE", "raj", 38)]), "#0b0a0f", 1)

# Readout panel on the right.
px, py, pw, ph = int(W * 0.70), int(H * 0.20), 760, 560
poly = fx.chamfer(px, py, px + pw, py + ph, 30, "tr bl")
fx.paint(img, fx.polygon_mask(W, H, [poly], 2), "#07060a", 0.75)
fx.emit_mask(emit, fx.line_mask(W, H, [poly + [poly[0]]], 1.5), RED, 0.7)
fx.put(img, px, py, px + 8, py + 120, RED)
head = [(px + 40, py + 30, "NETWORK STATUS", "raj", 46)]
fx.paint(img, fx.text_mask(W, H, head), RED, 1)
fx.put(img, px + 40, py + 92, px + pw - 40, py + 94, RED, 0.6)
rows = [("UPLINK", "SECURE", CYAN), ("ICE", "ACTIVE", CYAN), ("DAEMONS", "04 / 06", CYAN),
        ("STREET CRED", "", YEL), ("HEAT", "LOW", "#3df5a0"), ("CYBERPSYCHOSIS", "0.3%", CYAN)]
for i, (k, v, col) in enumerate(rows):
    y = py + 120 + i * 62
    fx.paint(img, fx.text_mask(W, H, [(px + 40, y, k, "raj-semi", 34)]), "#c9a9a4", 1)
    vm = fx.text_mask(W, H, [(px + pw - 40, y, v, "raj-semi", 34, {"anchor": "ra"})])
    fx.paint(img, vm, col, 1)
    fx.emit_mask(emit, vm, col, 0.25)
    fx.put(img, px + 40, y + 50, px + pw - 40, y + 51, RED, 0.18)
    if v == "":
        for j in range(10):
            x1 = px + pw - 40 - (10 - j) * 26
            fx.put(img, x1, y + 12, x1 + 20, y + 34, col, 1.0 if j < 8 else 0.18)

# Hex dump column at the far left.
hexrows = []
for i in range(46):
    addr = 0x7A3F0000 + i * 16
    bytes_ = " ".join(f"{rng.integers(256):02X}" for _ in range(6))
    hexrows.append((m + 46, 200 + i * 24, f"{addr:08X}  {bytes_}", "mono", 16))
hm = fx.text_mask(W, H, hexrows)
fade = np.clip(1 - np.abs(np.linspace(-1, 1, H)) ** 3, 0, 1)[:, None].astype(np.float32)
img += (hm * fade)[..., None] * fx.hexc(RED) * 0.22

# Barcode and serial bottom-left of the title.
bx0 = tx + 14
x = bx0
by = int(H * 0.73)
while x < bx0 + 420:
    w = int(rng.choice([2, 2, 4, 6]))
    if rng.random() < 0.6:
        fx.put(img, x, by, x + w, by + 60, RED, 0.85)
    x += w + int(rng.choice([2, 3, 4]))
fx.paint(img, fx.text_mask(W, H, [(bx0, by + 70, "NC-2077-RX // V0.1 // TRAUMA-READY", "mono", 20)]), RED, 0.8)

# Caution stripes, bottom right.
sx0, sy0 = int(W * 0.70), int(H * 0.83)
stripes = []
for i in range(14):
    x0 = sx0 + i * 40
    stripes.append([(x0, sy0), (x0 + 20, sy0), (x0 + 40, sy0 + 26), (x0 + 20, sy0 + 26)])
fx.paint(img, fx.polygon_mask(W, H, stripes, 2), YEL, 0.95)
fx.paint(img, fx.text_mask(W, H, [(sx0 + 600, sy0 - 4, "RESTRICTED", "raj", 34)]), YEL, 1)

# Thin cyan cross-hair accent.
cx, cy = int(W * 0.57), int(H * 0.62)
cl = [[(cx - 40, cy), (cx - 10, cy)], [(cx + 10, cy), (cx + 40, cy)], [(cx, cy - 40), (cx, cy - 10)], [(cx, cy + 10), (cx, cy + 40)]]
fx.emit_mask(emit, fx.line_mask(W, H, cl, 1.5), CYAN, 0.8)
fx.paint(img, fx.text_mask(W, H, [(cx + 50, cy + 8, "TARGET LOCK 37.7749 / -122.4194", "mono", 18)]), CYAN, 0.8)

img = fx.glow(img, emit, ((3, 0.7), (12, 0.5), (50, 0.35), (200, 0.25)))
img = fx.aberration(img, 2)
fx.scanlines(img, 3, 0.07)
fx.vignette(img, 0.5)
fx.grain(img, rng, 0.015)
fx.save(img, OUT)
print(OUT)
