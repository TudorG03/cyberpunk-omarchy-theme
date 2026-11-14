"""Theme-switch intro. A centered link screen (NC tag, tracked caption, a
hairline progress bar), then the city opens from a line in the middle like a
CRT powering on, with glitch slices that settle. The last frames are the
still itself, as Omarchy expects.

usage: intro.py <background.jpg> <out.mp4>
"""
import os
import subprocess
import sys
import numpy as np
from PIL import Image, ImageDraw
import fx

BG, OUT = sys.argv[1], sys.argv[2]
FPS = 30
DUR = 3.6
still = np.asarray(Image.open(BG).convert("RGB"), np.float32) / 255
H, W = still.shape[:2]
rng = np.random.default_rng(2077)
CORAL, CORAL_DIM, YELLOW, INK, CYAN = (255, 97, 88), (130, 52, 50), (252, 238, 10), (11, 10, 15), (94, 246, 255)
UI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "fonts", "NightCityUI-Regular.ttf")
UI_BOLD = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "fonts", "NightCityUI-Bold.ttf")
from PIL import ImageFont


def ease(x):
    x = min(1, max(0, x))
    return 1 - (1 - x) ** 3


def tracked(d, cx, y, text, font, fill, spacing):
    widths = [d.textlength(ch, font=font) for ch in text]
    total = sum(widths) + spacing * (len(text) - 1)
    x = cx - total / 2
    for ch, w in zip(text, widths):
        d.text((x, y), ch, font=font, fill=fill)
        x += w + spacing


f_tag = ImageFont.truetype(UI_BOLD, 64)
f_cap = ImageFont.truetype(UI, 26)
f_small = ImageFont.truetype(UI, 20)
CAPTION = "ESTABLISHING NEURAL LINK"
STATUS = ["NET.OS 2077  //  BIOS 7.21", "ICE  //  3 DAEMONS ARMED", "UPLINK  //  NIGHT CITY"]


def link_screen(t):
    """t in seconds, 0..1.3."""
    im = Image.new("RGB", (W, H), (5, 4, 7))
    d = ImageDraw.Draw(im)
    cx, cy = W // 2, H // 2 - 40
    a = ease(t / 0.35)
    # Tag.
    tw, th, c = 200, 70, 14
    x0, y0 = cx - tw // 2, cy - th // 2
    tag = [(x0, y0), (x0 + tw - c, y0), (x0 + tw, y0 + c), (x0 + tw, y0 + th), (x0 + c, y0 + th), (x0, y0 + th - c)]
    col = tuple(int(5 + (v - 5) * a) for v in YELLOW)
    d.polygon(tag, fill=col)
    d.text((cx, cy + 2), "NC//", font=f_tag, fill=tuple(int(5 + (v - 5) * a) for v in INK) if a > 0.5 else col, anchor="mm")
    # Caption, typed.
    n = int(len(CAPTION) * ease((t - 0.15) / 0.55))
    tracked(d, cx, cy + 66, CAPTION[:n], f_cap, CORAL, 7)
    # Progress hairline.
    p = ease((t - 0.2) / 1.0)
    bw = 560
    d.line([(cx - bw // 2, cy + 118), (cx + bw // 2, cy + 118)], fill=(40, 18, 18), width=2)
    d.line([(cx - bw // 2, cy + 118), (cx - bw // 2 + int(bw * p), cy + 118)], fill=CORAL, width=2)
    d.text((cx + bw // 2, cy + 132), f"{int(p * 100):3d}%", font=f_small, fill=CORAL_DIM, anchor="ra")
    # Status lines, bottom left.
    for i, s in enumerate(STATUS):
        if t > 0.25 + i * 0.25:
            d.text((90, H - 150 + i * 32), s, font=f_small, fill=CORAL_DIM)
    arr = np.asarray(im, np.float32) / 255
    arr[(np.arange(H) % 3 == 0)] *= 0.85
    return arr


frames = int(DUR * FPS)
ff = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                       "-c:v", "libx264", "-preset", "slow", "-crf", "18", "-pix_fmt", "yuv420p", "-movflags", "+faststart", OUT],
                      stdin=subprocess.PIPE)

ys = np.arange(H)[:, None]
last_link = link_screen(1.3)
for n in range(frames):
    t = n / FPS
    if t < 1.3:
        img = link_screen(t)
    elif t < 2.4:
        # Open from the centre line outward; glitch slices shrink as it opens.
        p = ease((t - 1.3) / 1.1)
        half = max(1, int(p * H / 2))
        band = (np.abs(ys - H / 2) < half).astype(np.float32)[..., None]
        city = still.copy()
        amp = (1 - p) * 90
        for _ in range(int(10 * (1 - p)) + 1):
            y0 = int(rng.uniform(0, H))
            h = int(rng.uniform(4, 40))
            city[y0:y0 + h] = np.roll(city[y0:y0 + h], int(rng.uniform(-amp, amp)), axis=1)
        sh = max(1, int(8 * (1 - p)))
        city[:, sh:, 0] = city[:, :-sh, 0].copy()
        city[:, :-sh, 2] = city[:, sh:, 2].copy()
        img = last_link * (1 - band) * (1 - p) + city * band
        # Bright edges on the opening band.
        edge = np.exp(-((np.abs(ys - H / 2) - half) / 3.0) ** 2).astype(np.float32)[..., None]
        img += edge * np.array(CYAN, np.float32) / 255 * 0.6 * (1 - p)
    elif t < 3.0:
        p = (t - 2.4) / 0.6
        img = still.copy()
        if rng.random() < (1 - p) * 0.6:
            y0 = int(rng.uniform(0, H))
            h = int(rng.uniform(3, 18))
            img[y0:y0 + h] = np.roll(img[y0:y0 + h], int(rng.uniform(-24, 24) * (1 - p)), axis=1)
    else:
        img = still
    frame = (np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)
    ff.stdin.write(frame.tobytes())

ff.stdin.close()
ff.wait()
print(OUT)
