"""Live wallpaper: the skyline with falling rain, drifting cars and a lightning
flash, as a seamless loop.

usage: live.py <skyline-base.npy> <out.mp4>
"""
import subprocess
import sys
import numpy as np
import fx

BASE, OUT = sys.argv[1], sys.argv[2]
FPS, T = 24, 6.0
base = np.load(BASE)
H, W = base.shape[:2]
rng = np.random.default_rng(77)
lum = fx.blur(base, 40).mean(axis=2)[..., None]
tint = fx.hexc("#ffd0d8")

# Streaks fall a whole number of screen-heights per loop, so the loop is seamless.
N = 2600
span = H + 120
x0 = rng.uniform(-300, W, N)
y0 = rng.uniform(0, span, N)
L = rng.uniform(15, 55, N)
k = rng.choice([2, 3, 3, 4], N)

# Dressing that does not change between frames.
yy, xx = np.ogrid[-1:1:H * 1j, -1:1:W * 1j]
d = np.sqrt((xx * 0.85) ** 2 + yy ** 2) / np.sqrt(0.85 ** 2 + 1)
vig = (1 - 0.6 * d ** 2.2)[..., None].astype(np.float32)
scan = (1 - 0.05 * (np.arange(H) % 3 == 0)).astype(np.float32)[:, None, None]

cars = [(rng.uniform(0, W), rng.uniform(H * 0.42, H * 0.62), rng.choice([-1, 1]) * rng.choice([1, 2]), rng.uniform(20, 50)) for _ in range(6)]
sky = np.exp(-((np.arange(H) / H - 0.15) / 0.35) ** 2)[:, None, None].astype(np.float32)

ff = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                       "-c:v", "libx264", "-preset", "slow", "-crf", "23", "-pix_fmt", "yuv420p", "-tune", "film", "-movflags", "+faststart", OUT],
                      stdin=subprocess.PIPE)
frames = int(FPS * T)
for n in range(frames):
    t = n / frames
    y = (y0 + k * span * t) % span - 60
    lines = [[(x0[i] + 0.18 * y[i], y[i]), (x0[i] + 0.18 * (y[i] + L[i]), y[i] + L[i])] for i in range(N)]
    rain = fx.line_mask(W, H, lines, 1, 1)[..., None]
    img = base + rain * (0.05 + lum * 0.5) * tint
    em = np.zeros_like(img)
    for cx, cy, dirn, cl in cars:
        x = (cx + dirn * W * t) % W
        m = fx.line_mask(W, H, [[(x, cy), (x + cl * dirn, cy - cl * 0.04)]], 1.6, 1)
        fx.emit_mask(em, m, "#ff3040" if dirn > 0 else "#fff1d0", 1.2)
    img += fx.blur(em, 4) * 0.8 + em
    # Lightning: two flashes a little apart, once per loop.
    for ft, a in ((0.62, 0.35), (0.655, 0.22)):
        if abs(t - ft) < 0.5 / frames * 2:
            img += sky * fx.hexc("#c9b6ff") * a
    img = fx.aberration(img, 2)
    img *= vig
    img *= scan
    frame = (np.clip(fx.tonemap(img), 0, 1) * 255 + 0.5).astype(np.uint8)
    ff.stdin.write(frame.tobytes())
ff.stdin.close()
ff.wait()
print(OUT)
