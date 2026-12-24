"""
MONSTER KIT, EVERY KIND ON ONE SHEET (three-quarter view, its name under it), by rank and family.
    python mk_all.py out.jpg [px=170] [cols=15] [ids=all]
    python mk_all.py out.jpg pose=blow live=mk_live.json ids=a,b,c px=420 cols=5      in a pose of the game's animator
    python mk_all.py out.jpg dark=1 ids=a,b                                           as in an unlit hall, and how dark each is
Reads the packer's own finished models (mk_pack.kept), so it is quick after a pack.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageDraw, ImageFont

import mk_kinds as MK
import mk_pack as P
import mk_paint as Q
import mk_sheet as S

FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
RANK = "E D C B A S".split()


def tile(a):
    i, px, pose, dark = a
    _, m, e = P.one(i)
    if m is None:
        return i, None, e
    M = S.live(m, pose) if pose else None
    sh = S.shapes(m, M or (S.poses(m)[0] if pose in ("blow", "attack") else None))
    im = Q.auto(sh, px, px, -35, 9, 1.12, **({"bg": (44, 44, 56)} if dark else {}))
    if dark:  # (a hall between two lamps: a fifth of the light, a little blue)
        x = (np.asarray(im, float) / 255) ** 2.2 * np.array([0.20, 0.21, 0.26])
        im = Image.fromarray((np.clip(x, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8))
    return i, im, None


def lum(m):
    """how light its surface is: linear, by area (the glow apart)"""
    A_, L_ = 0.0, 0.0
    for j, g, r, p, e in m.pieces:
        for f, s, t in zip(g.f, g.s, g.t):
            v = [g.v[q] for q in f]
            a = sum(np.linalg.norm(np.cross(v[q] - v[0], v[q + 1] - v[0])) for q in range(1, len(v) - 1))
            c = np.array(MK.K.shade(m.slots.get(s, (128,) * 3), t)) if hasattr(MK, "K") else np.array(m.slots.get(s, (128,) * 3)) / 255 * min(1, t)
            c = np.asarray(c, float)
            c = c / 255 if c.max() > 1.5 else c
            A_ += a
            L_ += a * float((c ** 2.2) @ np.array([0.2126, 0.7152, 0.0722]))
    return L_ / max(A_, 1e-9)


def main():
    a = dict(x.split("=", 1) for x in sys.argv[2:] if "=" in x)
    P.MAKE = MK.make
    px, cols = int(a.get("px", 170)), int(a.get("cols", 15))
    ids = MK.expand(a.get("ids", "all"))
    if a.get("ids", "all") == "all":
        fam = {}
        for i in ids:
            fam.setdefault(MK.KINDS[i]["fam"], []).append(i)
        ids = [i for f in sorted(fam, key=lambda f: min(MK.KINDS[i]["rank"] for i in fam[f])) for i in sorted(fam[f], key=lambda i: MK.KINDS[i]["rank"])]
    if "live" in a:
        for x in json.load(open(os.path.join(S.HERE, "out", a["live"]))):
            S.LIVE[(MK.design_of(x["id"]), x["pose"])] = x
    import multiprocessing as mp

    f = ImageFont.truetype(FONT, max(9, px // 17))
    lh = max(9, px // 17) + 6
    rows = -(-len(ids) // cols)
    big = Image.new("RGB", (cols * px, rows * (px + lh)), tuple(int(x * 255) for x in Q.Q.BG) if "dark" not in a else (24, 24, 32))
    d = ImageDraw.Draw(big)
    with mp.get_context("fork").Pool(int(a.get("jobs", 2))) as pool:
        for n, (i, im, e) in enumerate(pool.imap(tile, [(i, px, a.get("pose"), "dark" in a) for i in ids], 2)):
            x, y = n % cols * px, n // cols * (px + lh)
            if im:
                big.paste(im, (x, y))
            else:
                print(i, e)
            k = MK.KINDS.get(i) or MK.bossrow(i)
            t = "%s  %s" % ((k.get("boss") or {}).get("name") or k.get("name") or i, RANK[min(5, max(0, int(k["rank"]) - 1))])
            while d.textlength(t, font=f) > px - 6 and len(t) > 6:
                t = t[:-4] + ".."
            d.text((x + (px - d.textlength(t, font=f)) / 2, y + px), t, fill=(230, 230, 240) if "dark" in a else (30, 30, 50), font=f)
    big.save(sys.argv[1], quality=int(a.get("q", 86)))
    print("wrote", sys.argv[1], big.size, len(ids), "kinds")


if __name__ == "__main__":
    if sys.argv[1] == "lum":
        P.MAKE = MK.make
        L = sorted((lum(P.one(i)[1]), i) for i in (MK.expand(sys.argv[2]) if len(sys.argv) > 2 else MK.expand("all")))
        print("darkest:", ", ".join("%s %.3f" % (i, x) for x, i in L[:24]))
        print("middle %.3f, lightest %s %.3f" % (L[len(L) // 2][0], L[-1][1], L[-1][0]))
    else:
        main()
