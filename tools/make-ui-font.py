"""Builds the "NightCity UI" family from Rajdhani: SemiBold becomes Regular and
Bold stays Bold. The shell renders text with distance fields, which wash out
Rajdhani's hairline Regular; the heavier cut stays crisp at 12-14px.

usage: make-ui-font.py <rajdhani-dir> <out-dir>
"""
import os
import sys
from fontTools.ttLib import TTFont

src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
FAMILY = "NightCity UI"
for file, style, weight, bold in (("Rajdhani-SemiBold.ttf", "Regular", 400, False), ("Rajdhani-Bold.ttf", "Bold", 700, True)):
    f = TTFont(os.path.join(src, file))
    name = f["name"]
    full = f"{FAMILY} {style}" if style != "Regular" else FAMILY
    ps = f"NightCityUI-{style}"
    for rec in list(name.names):
        if rec.nameID in (16, 17, 21, 22):
            name.removeNames(nameID=rec.nameID)
    for nid, val in ((1, FAMILY), (2, style), (3, f"nightcity;{ps}"), (4, full), (6, ps)):
        name.setName(val, nid, 3, 1, 0x409)
        name.setName(val, nid, 1, 0, 0)
    f["OS/2"].usWeightClass = weight
    f["OS/2"].fsSelection = (f["OS/2"].fsSelection & ~0b1100001) | (0b100000 if bold else 0b1000000)
    f["head"].macStyle = 1 if bold else 0
    f.save(os.path.join(out, f"NightCityUI-{style}.ttf"))
    print(ps)
