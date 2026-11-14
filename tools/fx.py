"""Small numpy image toolkit shared by the Night City generators.

Images are float32 arrays shaped (H, W, 3) in 0..1. Light that should bloom is
painted into a separate "emit" buffer and added back with glow().
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont

# Rajdhani, Share Tech Mono and Orbitron (Google Fonts, OFL); tools/get-fonts downloads them.
FONT_DIR = os.environ.get("NC_FONT_DIR", os.path.expanduser("~/.local/share/fonts/night-city"))
FONTS = {
    "raj": os.path.join(FONT_DIR, "Rajdhani-Bold.ttf"),
    "raj-semi": os.path.join(FONT_DIR, "Rajdhani-SemiBold.ttf"),
    "raj-med": os.path.join(FONT_DIR, "Rajdhani-Medium.ttf"),
    "mono": os.path.join(FONT_DIR, "ShareTechMono-Regular.ttf"),
    "orb": os.path.join(FONT_DIR, "Orbitron-Variable.ttf"),
    "jp": "/usr/share/fonts/noto-cjk/NotoSansCJK-Bold.ttc",
}

KATAKANA = "アイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワヲン"
NEON_WORDS = ["ネオン", "ラーメン", "バー", "ホテル", "クラブ", "サイバー", "夜の街", "電脳", "未来", "酒場",
              "診療所", "義体", "データ", "東京", "カラオケ", "寿司", "薬局", "ネット"]


def hexc(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)


def canvas(w, h, color="#000000"):
    img = np.empty((h, w, 3), np.float32)
    img[:] = hexc(color) if isinstance(color, str) else color
    return img


def vgradient(w, h, stops):
    """stops: list of (pos 0..1, hex)."""
    ys = np.linspace(0, 1, h, dtype=np.float32)
    out = np.empty((h, 3), np.float32)
    pos = [s[0] for s in stops]
    cols = np.array([hexc(s[1]) for s in stops])
    for c in range(3):
        out[:, c] = np.interp(ys, pos, cols[:, c])
    return np.repeat(out[:, None, :], w, axis=1)


def _box(a, r, axis):
    if r < 1:
        return a
    pad = [(0, 0)] * a.ndim
    pad[axis] = (r + 1, r)
    p = np.pad(a, pad, mode="edge")
    c = np.cumsum(p, axis=axis, dtype=np.float32)
    n = a.shape[axis]
    hi = np.take(c, np.arange(2 * r + 1, 2 * r + 1 + n), axis=axis)
    lo = np.take(c, np.arange(0, n), axis=axis)
    return (hi - lo) / (2 * r + 1)


def blur(a, radius):
    """Approximate gaussian: three box passes per axis. Large radii run on a downscaled copy."""
    if radius <= 0:
        return a
    scale = 1
    while radius / scale > 24:
        scale *= 2
    src = a
    if scale > 1:
        h, w = a.shape[:2]
        src = resize(a, w // scale, h // scale)
    r = max(1, int(radius / scale / 1.7))
    for _ in range(3):
        src = _box(src, r, 0)
        src = _box(src, r, 1)
    if scale > 1:
        src = resize(src, a.shape[1], a.shape[0])
    return src


def resize(a, w, h):
    chans = [Image.fromarray(a[..., c].astype(np.float32), "F").resize((w, h), Image.BILINEAR) for c in range(a.shape[2])] \
        if a.ndim == 3 else None
    if chans is None:
        return np.asarray(Image.fromarray(a.astype(np.float32), "F").resize((w, h), Image.BILINEAR))
    return np.stack([np.asarray(c) for c in chans], axis=-1)


def glow(img, emit, layers=((4, 0.9), (18, 0.7), (70, 0.5), (220, 0.35))):
    out = img + emit
    for r, k in layers:
        out += blur(emit, r) * k
    return out


def noise2d(w, h, cells, rng, octaves=4):
    """Smooth value noise in 0..1."""
    acc = np.zeros((h, w), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        cw, ch = max(2, int(cells * 2 ** o)), max(2, int(cells * 2 ** o * h / w))
        small = rng.random((ch, cw)).astype(np.float32)
        acc += resize(small, w, h) * amp
        tot += amp
        amp *= 0.5
    return acc / tot


def put(img, x0, y0, x1, y1, color, alpha=1.0):
    h, w = img.shape[:2]
    x0, x1 = max(0, int(x0)), min(w, int(x1))
    y0, y1 = max(0, int(y0)), min(h, int(y1))
    if x1 <= x0 or y1 <= y0:
        return
    col = hexc(color) if isinstance(color, str) else np.asarray(color, np.float32)
    if alpha >= 1:
        img[y0:y1, x0:x1] = col
    else:
        img[y0:y1, x0:x1] = img[y0:y1, x0:x1] * (1 - alpha) + col * alpha


def add(img, x0, y0, x1, y1, color, k=1.0):
    h, w = img.shape[:2]
    x0, x1 = max(0, int(x0)), min(w, int(x1))
    y0, y1 = max(0, int(y0)), min(h, int(y1))
    if x1 <= x0 or y1 <= y0:
        return
    col = hexc(color) if isinstance(color, str) else np.asarray(color, np.float32)
    img[y0:y1, x0:x1] += col * k


def font(name, size):
    if name == "jp":
        return ImageFont.truetype(FONTS["jp"], size, index=0)
    f = ImageFont.truetype(FONTS[name], size)
    if name == "orb":
        try:
            f.set_variation_by_name("Bold")
        except Exception:
            pass
    return f


def text_mask(w, h, items):
    """items: list of (x, y, text, fontname, size, opts). Returns float mask (h, w)."""
    m = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(m)
    for it in items:
        x, y, s, fn, size = it[:5]
        opts = it[5] if len(it) > 5 else {}
        f = font(fn, size)
        if opts.get("vertical"):
            yy = y
            for ch in s:
                d.text((x, yy), ch, font=f, fill=255, anchor="mt")
                yy += int(size * opts.get("lead", 1.05))
        else:
            d.text((x, y), s, font=f, fill=255, anchor=opts.get("anchor", "la"),
                   spacing=opts.get("spacing", 4))
    return np.asarray(m, np.float32) / 255


def paint(img, mask, color, alpha=1.0):
    col = hexc(color) if isinstance(color, str) else np.asarray(color, np.float32)
    a = (mask * alpha)[..., None]
    img[:] = img * (1 - a) + col * a


def emit_mask(emit, mask, color, k=1.0):
    col = hexc(color) if isinstance(color, str) else np.asarray(color, np.float32)
    emit += mask[..., None] * col * k


def polygon_mask(w, h, polys, ss=1):
    m = Image.new("L", (w * ss, h * ss), 0)
    d = ImageDraw.Draw(m)
    for p in polys:
        d.polygon([(x * ss, y * ss) for x, y in p], fill=255)
    if ss > 1:
        m = m.resize((w, h), Image.LANCZOS)
    return np.asarray(m, np.float32) / 255


def line_mask(w, h, lines, width=1, ss=2):
    m = Image.new("L", (w * ss, h * ss), 0)
    d = ImageDraw.Draw(m)
    for l in lines:
        d.line([(x * ss, y * ss) for x, y in l], fill=255, width=max(1, int(width * ss)))
    if ss > 1:
        m = m.resize((w, h), Image.LANCZOS)
    return np.asarray(m, np.float32) / 255


def chamfer(x0, y0, x1, y1, c, corners="tl br"):
    """Polygon for a rectangle with 45-degree cut corners."""
    pts = []
    pts += [(x0, y0 + c), (x0 + c, y0)] if "tl" in corners else [(x0, y0)]
    pts += [(x1 - c, y0), (x1, y0 + c)] if "tr" in corners else [(x1, y0)]
    pts += [(x1, y1 - c), (x1 - c, y1)] if "br" in corners else [(x1, y1)]
    pts += [(x0 + c, y1), (x0, y1 - c)] if "bl" in corners else [(x0, y1)]
    return pts


def scanlines(img, period=3, strength=0.08):
    h = img.shape[0]
    rows = (np.arange(h) % period == 0).astype(np.float32)
    img *= (1 - strength * rows)[:, None, None]


def aberration(img, shift=2):
    out = img.copy()
    out[:, shift:, 0] = img[:, :-shift, 0]
    out[:, :-shift, 2] = img[:, shift:, 2]
    return out


def vignette(img, strength=0.55, power=2.2):
    h, w = img.shape[:2]
    y, x = np.ogrid[-1:1:h * 1j, -1:1:w * 1j]
    d = np.sqrt((x * 0.85) ** 2 + y ** 2) / np.sqrt(0.85 ** 2 + 1)
    img *= (1 - strength * d ** power)[..., None]


def grain(img, rng, amount=0.025):
    img += (rng.standard_normal(img.shape[:2]).astype(np.float32) * amount)[..., None]


def tonemap(img, knee=0.7):
    # Linear below the knee, soft shoulder above, so bright neon rolls off
    # instead of clipping flat.
    x = np.maximum(img, 0)
    s = 1 - knee
    return np.where(x < knee, x, knee + s * (1 - np.exp(-(x - knee) / s)))


def save(img, path, tm=True, quality=94):
    a = tonemap(img) if tm else img
    a = np.clip(a, 0, 1)
    im = Image.fromarray((a * 255 + 0.5).astype(np.uint8), "RGB")
    if path.endswith(".jpg"):
        im.save(path, quality=quality, subsampling=0)
    else:
        im.save(path)
    return im
