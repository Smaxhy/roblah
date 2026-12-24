"""WEAPON KIT: a sheet of the pictures the game paints of each weapon (tests/weapon_icon_check with
WK_ICONS=<folder> writes them):  python3 tools/blender/wk_icons.py <folder> <out.png> [columns]"""

import glob
import math
import os
import sys

from PIL import Image, ImageDraw

fs = sorted(glob.glob(os.path.join(sys.argv[1], "*.rgba")))
cols = int(sys.argv[3]) if len(sys.argv) > 3 else 14
c = max(140, int((os.path.getsize(fs[0]) // 4) ** 0.5) + 12)
im = Image.new("RGB", (cols * c, math.ceil(len(fs) / cols) * (c + 12)), (34, 38, 56))
dr = ImageDraw.Draw(im)
for i, f in enumerate(fs):
    b = open(f, "rb").read()
    s = int((len(b) // 4) ** 0.5)
    t = Image.frombytes("RGBA", (s, s), b)
    x, y = i % cols * c, i // cols * (c + 12)
    im.paste(t, (x + (c - s) // 2, y + 4), t)
    dr.text((x + 4, y + c - 4), os.path.basename(f)[:-5][:22], fill=(180, 186, 210))
im.save(sys.argv[2])
print(sys.argv[2], len(fs))
