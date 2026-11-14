"""Wallpaper: cyberspace. Perspective grid, data rain, a ring of ICE."""
import sys
import math
import numpy as np
import fx

W, H = 3440, 1440
OUT = sys.argv[1] if len(sys.argv) > 1 else "netrun.jpg"
rng = np.random.default_rng(int(sys.argv[2]) if len(sys.argv) > 2 else 7)
RED, CYAN = "#ff6158", "#5ef6ff"

img = fx.vgradient(W, H, [(0, "#020407"), (0.55, "#04121a"), (0.62, "#0a0a12"), (1, "#020205")])
emit = np.zeros_like(img)
yy, xx = np.ogrid[0:H, 0:W]
HZ = int(H * 0.60)
VX = W * 0.5

# Horizon glow.
hg = np.exp(-((yy - HZ) / 60.0) ** 2) * np.exp(-((xx - VX) / (W * 0.45)) ** 2)
emit += hg[..., None].astype(np.float32) * fx.hexc("#ff2a4a") * 0.35

# Floor grid in perspective.
lines = []
for i in range(-60, 61):
    x_far = VX + i * 22
    x_near = VX + i * 260
    lines.append([(x_far, HZ), (x_near, H + 200)])
z = 1.0
while z < 60:
    y = HZ + (H - HZ) * (1.0 / z) * 1.0
    lines.append([(0, y), (W, y)])
    z *= 1.18
gm = fx.line_mask(W, H, lines, 1.3)
depth = np.clip((yy - HZ) / (H - HZ), 0, 1).astype(np.float32)
fx.emit_mask(emit, gm * (0.15 + depth * 0.9), RED, 0.8)

# Ceiling grid, fainter and cyan.
lines = []
for i in range(-60, 61):
    lines.append([(VX + i * 22, HZ - 40), (VX + i * 300, -300)])
z = 1.0
while z < 60:
    y = (HZ - 40) - (HZ - 40) * (1.0 / z)
    lines.append([(0, y), (W, y)])
    z *= 1.25
cm = fx.line_mask(W, H, lines, 1)
cd = np.clip((HZ - yy) / HZ, 0, 1).astype(np.float32)
fx.emit_mask(emit, cm * cd * 0.5, CYAN, 0.35)

# Data columns.
items = []
for _ in range(110):
    x = rng.uniform(0, W)
    if abs(x - VX) < 480:
        continue
    size = int(rng.choice([14, 16, 18, 22, 26]))
    y0 = rng.uniform(-200, HZ - 100)
    n = int(rng.uniform(6, 26))
    s = "".join(rng.choice(list(fx.KATAKANA + "0123456789ABCDEF")) for _ in range(n))
    items.append(((x, y0, s, "jp", size, {"vertical": True, "lead": 1.1}), size))
for it, size in items:
    m = fx.text_mask(W, H, [it])
    # Fade toward the head of each column.
    x, y0 = it[0], it[1]
    L = len(it[2]) * size * 1.1
    ramp = np.clip((yy - y0) / max(L, 1), 0, 1).astype(np.float32)
    k = (size / 26) ** 1.5
    below = np.clip(1 - (yy - HZ) / 160.0, 0, 1).astype(np.float32)
    fx.emit_mask(emit, m * ramp ** 1.5 * below, CYAN, 0.55 * k)

# The ICE: concentric segmented rings at the vanishing point.
cx, cy = VX, HZ - 230
for r, segs, gap, col, k, wdt in [(300, 24, 0.35, RED, 1.0, 5), (250, 60, 0.5, CYAN, 0.7, 2), (360, 8, 0.2, RED, 0.6, 2), (200, 6, 0.55, "#fcee0a", 0.8, 3)]:
    lines = []
    for sgi in range(segs):
        a0 = sgi / segs * 2 * math.pi
        a1 = a0 + (1 - gap) * 2 * math.pi / segs
        pts = [(cx + r * math.cos(a0 + t * (a1 - a0)), cy + r * math.sin(a0 + t * (a1 - a0))) for t in np.linspace(0, 1, 12)]
        lines.append(pts)
    fx.emit_mask(emit, fx.line_mask(W, H, lines, wdt), col, k)
# Core.
core = np.exp(-(((xx - cx) ** 2 + (yy - cy) ** 2) / (2 * 60.0 ** 2))).astype(np.float32)
emit += core[..., None] * fx.hexc("#ff4655") * 0.9
hexagon = [(cx + 90 * math.cos(a), cy + 90 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 7) + math.pi / 6]
fx.emit_mask(emit, fx.line_mask(W, H, [hexagon], 3), "#fff1f0", 0.9)

# Floating wireframe cubes.
def cube(cx, cy, s, rot):
    pts = []
    for dx in (-1, 1):
        for dy in (-1, 1):
            for dz in (-1, 1):
                x = dx * math.cos(rot) - dz * math.sin(rot)
                z = dx * math.sin(rot) + dz * math.cos(rot)
                y = dy * math.cos(0.5) - z * math.sin(0.5)
                z2 = dy * math.sin(0.5) + z * math.cos(0.5)
                f = 1 / (3.5 + z2)
                pts.append((cx + x * s * f * 3.5, cy + y * s * f * 3.5))
    edges = [(0, 1), (2, 3), (4, 5), (6, 7), (0, 2), (1, 3), (4, 6), (5, 7), (0, 4), (1, 5), (2, 6), (3, 7)]
    return [[pts[a], pts[b]] for a, b in edges]


for _ in range(9):
    x = rng.uniform(W * 0.05, W * 0.95)
    if abs(x - VX) < 500:
        continue
    y = rng.uniform(H * 0.1, HZ - 100)
    s = rng.uniform(25, 80)
    fx.emit_mask(emit, fx.line_mask(W, H, cube(x, y, s, rng.uniform(0, 3)), 1.5), CYAN if rng.random() < 0.6 else RED, 0.8)

# HUD labels.
hud = [(cx + 400, cy - 140, "ICE: BLACKWALL-CLASS", "mono", 22), (cx + 400, cy - 112, "BREACH WINDOW 00:07.31", "mono", 22),
       (cx - 660, cy + 120, "SUBNET 0x7F.21 // TRACE 34%", "mono", 22)]
fx.emit_mask(emit, fx.text_mask(W, H, hud), CYAN, 0.8)
fx.emit_mask(emit, fx.line_mask(W, H, [[(cx + 210, cy - 210), (cx + 390, cy - 130), (cx + 720, cy - 130)],
                                       [(cx - 250, cy + 170), (cx - 330, cy + 150), (cx - 660, cy + 150)]], 1.5), CYAN, 0.6)

img = fx.glow(img, emit, ((3, 0.8), (12, 0.6), (50, 0.4), (220, 0.35)))
img = fx.aberration(img, 2)
fx.scanlines(img, 3, 0.06)
fx.vignette(img, 0.55)
fx.grain(img, rng, 0.012)
fx.save(img, OUT)
print(OUT)
