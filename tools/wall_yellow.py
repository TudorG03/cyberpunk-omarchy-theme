"""Wallpaper: signature yellow poster. Halftone skyline, black type, red cut."""
import sys
import numpy as np
import fx

W, H = 3440, 1440
OUT = sys.argv[1] if len(sys.argv) > 1 else "yellow.jpg"
rng = np.random.default_rng(int(sys.argv[2]) if len(sys.argv) > 2 else 99)
YEL, INK, RED, CYAN = "#fcee0a", "#0b0a0f", "#ff2a3d", "#00c8d6"

img = fx.canvas(W, H, YEL)
yy, xx = np.ogrid[0:H, 0:W]
# Paper: faint mottling.
img *= (0.93 + 0.07 * fx.noise2d(W, H, 8, rng, 4))[..., None]

# Halftone skyline: dot radius grows toward the base of each building.
sky = np.zeros((H, W), np.float32)
x = 0
while x < W:
    bw = int(rng.uniform(70, 230))
    top = int(H * rng.uniform(0.38, 0.78))
    if W * 0.60 < x < W * 0.68:
        top = int(H * 0.16)
    sky[top:, x:x + bw] = np.linspace(0.25, 1.0, H - top, dtype=np.float32)[:, None]
    x += bw + int(rng.uniform(0, 14))
cell = 12
cy = (yy % cell - cell / 2)
cx = (xx % cell - cell / 2)
d = np.sqrt(cx ** 2 + cy ** 2)
gy = (yy // cell) * cell
gx = (xx // cell) * cell
dens = sky[np.clip(gy + cell // 2, 0, H - 1), np.clip(gx + cell // 2, 0, W - 1)]
dots = np.clip((dens * cell * 0.62 - d) * 1.5, 0, 1).astype(np.float32)
fx.paint(img, dots, INK, 0.92)

# Red diagonal cut through the composition.
cut = [(W * 0.52, 0), (W * 0.58, 0), (W * 0.40, H), (W * 0.34, H)]
fx.paint(img, fx.polygon_mask(W, H, [cut], 2), RED, 0.95)

# Big type.
fx.paint(img, fx.text_mask(W, H, [(120, 110, "NIGHT", "raj", 300), (120, 360, "CITY", "raj", 300)]), INK, 1)
fx.paint(img, fx.text_mask(W, H, [(130, 680, "WAKE UP. THE CITY NEVER SLEEPS.", "raj-semi", 52)]), INK, 1)
fx.paint(img, fx.text_mask(W, H, [(W - 200, 90, "夜の街", "jp", 190, {"vertical": True, "lead": 1.02})]), INK, 1)

# Technical block, bottom left.
bx, by = 130, int(H * 0.80)
fx.put(img, bx - 24, by - 24, bx + 1024, by + 140, YEL)
fx.put(img, bx, by, bx + 640, by + 4, INK)
rows = ["REF. NC/2077/OS", "BUILD 0.1  // NETRUNNER EDITION", "LAT 37.7749 N  LON 122.4194 W"]
fx.paint(img, fx.text_mask(W, H, [(bx, by + 18 + i * 34, r, "mono", 26) for i, r in enumerate(rows)]), INK, 1)
x = bx + 680
while x < bx + 1000:
    w = int(rng.choice([3, 3, 5, 8]))
    if rng.random() < 0.6:
        fx.put(img, x, by, x + w, by + 110, INK)
    x += w + int(rng.choice([3, 4, 6]))

# Tag.
tag = fx.chamfer(130, 60, 520, 104, 12, "tr bl")
fx.paint(img, fx.polygon_mask(W, H, [tag], 2), INK, 1)
fx.paint(img, fx.text_mask(W, H, [(146, 60, "SYSTEM REBOOT // 01", "raj", 40)]), YEL, 1)

# Cyan registration marks, a misprint feel.
for (mx, my) in [(W - 120, H - 120), (100, H - 60)]:
    fx.paint(img, fx.line_mask(W, H, [[(mx - 30, my), (mx + 30, my)], [(mx, my - 30), (mx, my + 30)]], 3), CYAN, 1)

# Print misregistration and grain.
ink_r = img.copy()
img[:, 3:, 2] = ink_r[:, :-3, 2]
fx.grain(img, rng, 0.02)
fx.save(img, OUT, tm=False)
print(OUT)
