"""Builds the NightCity Xcursor theme: angular coral arrow, reticle pointer,
cyan text beam and an animated segmented busy ring.

usage: cursors.py <out-dir>   (writes <out-dir>/NightCity)
"""
import math
import os
import struct
import sys
from PIL import Image, ImageDraw

OUT = os.path.join(sys.argv[1] if len(sys.argv) > 1 else ".", "NightCity")
SIZES = (24, 32, 48, 64)
SS = 4
CORAL = (255, 97, 88, 255)
CYAN = (94, 246, 255, 255)
YELLOW = (252, 238, 10, 255)
INK = (8, 6, 10, 255)


def canvas(n):
    return Image.new("RGBA", (n * SS, n * SS), (0, 0, 0, 0))


def finish(img, n):
    return img.resize((n, n), Image.LANCZOS)


def poly(d, pts, n, fill, outline=None, width=0):
    s = n * SS / 32
    p = [(x * s, y * s) for x, y in pts]
    if outline:
        d.line(p + [p[0]], fill=outline, width=max(1, int(width * s)), joint="curve")
    d.polygon(p, fill=fill)


def arrow(n, color=CORAL, accent=CYAN):
    img = canvas(n)
    d = ImageDraw.Draw(img)
    pts = [(3, 2), (3, 25), (9, 19.5), (13.5, 28), (17.5, 26), (13.2, 18), (21, 18)]
    poly(d, pts, n, INK, INK, 3.2)
    poly(d, pts, n, color)
    # Inner cut and a cyan data tick.
    poly(d, [(5.2, 7), (5.2, 19.5), (10.5, 15.2)], n, INK)
    s = n * SS / 32
    d.rectangle([22 * s, 21 * s, 27 * s, 22.6 * s], fill=accent)
    d.rectangle([22 * s, 24.2 * s, 25 * s, 25.8 * s], fill=accent)
    return finish(img, n), (3 * n / 32, 2 * n / 32)


def reticle(n, color=CYAN, dot=CORAL):
    img = canvas(n)
    d = ImageDraw.Draw(img)
    s = n * SS / 32
    c = 16 * s
    for (x0, y0, x1, y1) in [(4, 16, 11, 16), (21, 16, 28, 16), (16, 4, 16, 11), (16, 21, 16, 28)]:
        d.line([(x0 * s, y0 * s), (x1 * s, y1 * s)], fill=INK, width=int(4.5 * s))
        d.line([(x0 * s, y0 * s), (x1 * s, y1 * s)], fill=color, width=int(2 * s))
    # Corner brackets.
    for sx, sy in [(-1, -1), (1, -1), (-1, 1), (1, 1)]:
        pts = [(c + sx * 9 * s, c + sy * 5 * s), (c + sx * 9 * s, c + sy * 9 * s), (c + sx * 5 * s, c + sy * 9 * s)]
        d.line(pts, fill=INK, width=int(4 * s))
        d.line(pts, fill=color, width=int(1.8 * s))
    d.ellipse([c - 2.6 * s, c - 2.6 * s, c + 2.6 * s, c + 2.6 * s], fill=INK)
    d.ellipse([c - 1.6 * s, c - 1.6 * s, c + 1.6 * s, c + 1.6 * s], fill=dot)
    return finish(img, n), (n / 2, n / 2)


def beam(n):
    img = canvas(n)
    d = ImageDraw.Draw(img)
    s = n * SS / 32
    for w, col in ((5, INK), (2.2, CYAN)):
        d.line([(16 * s, 5 * s), (16 * s, 27 * s)], fill=col, width=int(w * s))
        d.line([(11 * s, 5 * s), (21 * s, 5 * s)], fill=col, width=int(w * s))
        d.line([(11 * s, 27 * s), (21 * s, 27 * s)], fill=col, width=int(w * s))
    return finish(img, n), (n / 2, n / 2)


def ring(n, phase, color=CORAL):
    img = canvas(n)
    d = ImageDraw.Draw(img)
    s = n * SS / 32
    c = 16 * s
    segs = 8
    for i in range(segs):
        a0 = (i / segs) * 360 + phase
        lit = (i - int(phase / 45)) % segs
        col = YELLOW if lit == 0 else (color if lit < 4 else (90, 30, 34, 255))
        box = [c - 12 * s, c - 12 * s, c + 12 * s, c + 12 * s]
        d.arc(box, a0, a0 + 30, fill=INK, width=int(6 * s))
        d.arc(box, a0 + 2, a0 + 28, fill=col, width=int(3.4 * s))
    d.rectangle([c - 2 * s, c - 2 * s, c + 2 * s, c + 2 * s], fill=CYAN)
    return finish(img, n), (n / 2, n / 2)


def progress_arrow(n, phase):
    a, hot = arrow(n)
    r, _ = ring(n, phase)
    r = r.resize((n * 5 // 8, n * 5 // 8), Image.LANCZOS)
    a.alpha_composite(r, (n - r.width, n - r.height))
    return a, hot


def forbidden(n):
    img = canvas(n)
    d = ImageDraw.Draw(img)
    s = n * SS / 32
    c = 16 * s
    box = [c - 10 * s, c - 10 * s, c + 10 * s, c + 10 * s]
    d.ellipse(box, outline=INK, width=int(5.5 * s))
    d.ellipse(box, outline=(255, 70, 85, 255), width=int(3 * s))
    d.line([(c - 7 * s, c + 7 * s), (c + 7 * s, c - 7 * s)], fill=INK, width=int(5.5 * s))
    d.line([(c - 7 * s, c + 7 * s), (c + 7 * s, c - 7 * s)], fill=(255, 70, 85, 255), width=int(3 * s))
    return finish(img, n), (n / 2, n / 2)


def double_arrow(n, angle):
    img = canvas(n)
    d = ImageDraw.Draw(img)
    s = n * SS / 32
    pts = [(16, 3), (22, 10), (18, 10), (18, 22), (22, 22), (16, 29), (10, 22), (14, 22), (14, 10), (10, 10)]
    poly(d, pts, n, INK, INK, 3)
    poly(d, pts, n, CORAL)
    img = img.rotate(-angle, resample=Image.BICUBIC)
    return finish(img, n), (n / 2, n / 2)


def move(n):
    img = canvas(n)
    d = ImageDraw.Draw(img)
    for ang in (0, 90):
        pts = [(16, 2), (21, 8), (17.5, 8), (17.5, 24), (21, 24), (16, 30), (11, 24), (14.5, 24), (14.5, 8), (11, 8)]
        layer = canvas(n)
        ld = ImageDraw.Draw(layer)
        poly(ld, pts, n, INK, INK, 3)
        poly(ld, pts, n, CORAL)
        img.alpha_composite(layer.rotate(ang, resample=Image.BICUBIC))
    s = n * SS / 32
    d.rectangle([14 * s, 14 * s, 18 * s, 18 * s], fill=CYAN)
    return finish(img, n), (n / 2, n / 2)


def write_cursor(name, frames_fn, nframes=1, delay=60):
    chunks = []
    for size in SIZES:
        for f in range(nframes):
            img, (hx, hy) = frames_fn(size, f)
            chunks.append((size, img, int(hx), int(hy), delay if nframes > 1 else 0))
    header = struct.pack("<4sIII", b"Xcur", 16, 0x10000, len(chunks))
    toc, body = b"", b""
    pos = 16 + 12 * len(chunks)
    for size, img, hx, hy, dl in chunks:
        w, h = img.size
        px = img.load()
        data = bytearray()
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                data += struct.pack("<BBBB", b * a // 255, g * a // 255, r * a // 255, a)
        chunk = struct.pack("<IIIIIIIII", 36, 0xFFFD0002, size, 1, w, h, hx, hy, dl) + bytes(data)
        toc += struct.pack("<III", 0xFFFD0002, size, pos)
        body += chunk
        pos += len(chunk)
    with open(os.path.join(OUT, "cursors", name), "wb") as fh:
        fh.write(header + toc + body)


ALIASES = {
    "default": ["left_ptr", "arrow", "top_left_arrow", "context-menu", "copy", "alias", "dnd-copy", "dnd-link", "dnd-move", "dnd-none", "openhand", "grab", "default"],
    "pointer": ["hand1", "hand2", "pointing_hand", "hand", "pointer", "grabbing", "closedhand", "crosshair", "cross", "tcross", "cell", "color-picker", "zoom-in", "zoom-out", "help", "question_arrow", "whats_this"],
    "text": ["xterm", "ibeam", "text", "vertical-text"],
    "wait": ["watch", "wait"],
    "progress": ["left_ptr_watch", "half-busy", "progress", "08e8e1c95fe2fc01f976f1e063a24ccd", "3ecb610c1bf2410f44200f48c40d3599"],
    "not-allowed": ["crossed_circle", "circle", "forbidden", "no-drop", "not-allowed", "pirate", "X_cursor"],
    "ns-resize": ["sb_v_double_arrow", "v_double_arrow", "n-resize", "s-resize", "ns-resize", "row-resize", "top_side", "bottom_side", "size_ver"],
    "ew-resize": ["sb_h_double_arrow", "h_double_arrow", "e-resize", "w-resize", "ew-resize", "col-resize", "left_side", "right_side", "size_hor"],
    "nwse-resize": ["nw-resize", "se-resize", "nwse-resize", "top_left_corner", "bottom_right_corner", "size_fdiag", "fd_double_arrow"],
    "nesw-resize": ["ne-resize", "sw-resize", "nesw-resize", "top_right_corner", "bottom_left_corner", "size_bdiag", "bd_double_arrow"],
    "move": ["fleur", "move", "all-scroll", "size_all"],
}

os.makedirs(os.path.join(OUT, "cursors"), exist_ok=True)
write_cursor("default", lambda n, f: arrow(n))
write_cursor("pointer", lambda n, f: reticle(n))
write_cursor("text", lambda n, f: beam(n))
write_cursor("wait", lambda n, f: ring(n, f * 45), nframes=8, delay=70)
write_cursor("progress", lambda n, f: progress_arrow(n, f * 45), nframes=8, delay=70)
write_cursor("not-allowed", lambda n, f: forbidden(n))
write_cursor("ns-resize", lambda n, f: double_arrow(n, 0))
write_cursor("ew-resize", lambda n, f: double_arrow(n, 90))
write_cursor("nwse-resize", lambda n, f: double_arrow(n, -45))
write_cursor("nesw-resize", lambda n, f: double_arrow(n, 45))
write_cursor("move", lambda n, f: move(n))
for target, names in ALIASES.items():
    for nm in names:
        if nm == target:
            continue
        link = os.path.join(OUT, "cursors", nm)
        if os.path.lexists(link):
            os.unlink(link)
        os.symlink(target, link)
with open(os.path.join(OUT, "index.theme"), "w") as fh:
    fh.write("[Icon Theme]\nName=NightCity\nComment=Night City HUD cursors\nInherits=Adwaita\n")

# Contact sheet for review.
sheet = Image.new("RGBA", (64 * 11 + 20, 84), (30, 20, 26, 255))
for i, fn in enumerate([lambda n: arrow(n), lambda n: reticle(n), lambda n: beam(n), lambda n: ring(n, 0), lambda n: progress_arrow(n, 90),
                        lambda n: forbidden(n), lambda n: double_arrow(n, 0), lambda n: double_arrow(n, 90), lambda n: double_arrow(n, -45),
                        lambda n: double_arrow(n, 45), lambda n: move(n)]):
    im, _ = fn(64)
    sheet.alpha_composite(im, (10 + i * 64, 10))
sheet.save(os.path.join(OUT, "..", "cursor-sheet.png"))
print(OUT)
