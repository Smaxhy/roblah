"""
WEAPON KIT, THE SHEETS: for each named weapon, the owner's sheet beside the model alone, its grip in
the R6 arm, held at rest, in the fight stance, and carried.
    RAIDKIT=<folder> python wk_sheets.py <out folder> [ids...]     (runs wk_dump.luau with lune)
"""

import json
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageDraw, ImageFont

import weapons_kit as W
import wk_quick as Q
import wk_shots as S

GAME = {"orbit": "orbit_staff", "eclipse": "eclipse_orb", "seraph": "seraph_book", "redline": "redline_bow"}


def main():
    dest = sys.argv[1]
    ids = sys.argv[2:] or list(W.NAMED)
    ref = os.environ.get("RAIDKIT")
    tmp = os.path.join(W.OUT, "_wk_sheet.json")
    root = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
    subprocess.run(["lune", "run", "tools/blender/wk_dump.luau", tmp] + ["%s:rest,stance,blow,carry" % GAME.get(i, i) for i in ids], check=True, cwd=root)
    shots = json.load(open(tmp))
    os.remove(tmp)
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 15)
    px = 460
    rows = []
    for k, id in enumerate(ids):
        d = W.NAMED[id]().finish()
        r, box = W.REFS[id]
        im = Image.open(os.path.join(ref, r + ".png")).convert("RGB").crop(box)
        im.thumbnail((px * 2, px), Image.LANCZOS)
        sh = W.shapes_of(d)
        if id in ("night_needle", "sunder"):
            sh = W.shapes_of(d, np.array([[0, 1, 0], [0, 0, 1], [1, 0, 0]], float))
        al = Q.auto(sh, px * 2, None, -14, 10)
        al.thumbnail((px * 2, px), Image.LANCZOS)
        tiles = [(im, "the sheet", px * 2), (al, "%s alone: %d triangles, %d pieces" % (id, d.tris(), len(d.groups)), px * 2)]
        s4 = shots[k * 4:k * 4 + 4]
        wr = next(p for p in s4[0]["parts"] if p["name"].startswith("WeaponWrist"))
        at = np.array([-wr["cf"][0], wr["cf"][1], -wr["cf"][2]])
        left = wr["cf"][0] < 0
        tiles.append((Q.paint(S.shapes(s4[0]), px, px, 3.4, at, Q.view(58 if left else -58, 10)), "in the arm's end", px))
        for s, lab, az in ((s4[0], "held", 32 if left else -32), (s4[1], "fight stance", -40), (s4[2], "a blow's end", -30), (s4[3], "carried", 150)):
            tiles.append((Q.paint(S.shapes(s), px, px, 9.5, np.zeros(3), Q.view(az, 8)), lab, px))
        row = Image.new("RGB", (px * 9, px), (214, 217, 230))
        x = 0
        dr = ImageDraw.Draw(row)
        for t, lab, w in tiles:
            row.paste(t, (x + (w - t.width) // 2, (px - t.height) // 2))
            dr.text((x + 8, 6), lab, fill=(20, 20, 40), font=font)
            x += w
        row.save(os.path.join(dest, "named_%s.png" % id))
        rows.append(row)
    for n in range(0, len(rows), 4):
        part = rows[n:n + 4]
        big = Image.new("RGB", (part[0].width, px * len(part)))
        for i, r in enumerate(part):
            big.paste(r, (0, i * px))
        big = big.resize((big.width // 2, big.height // 2), Image.LANCZOS)
        big.save(os.path.join(dest, "named_all_%d.png" % (n // 4 + 1)))
    print("wrote", len(rows), "sheets in", dest)


if __name__ == "__main__":
    main()
