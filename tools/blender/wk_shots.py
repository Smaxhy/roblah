"""
WEAPON KIT, IN THE GAME'S HANDS: draws tools/blender/wk_dump.luau's shots with the quick painter (or
Cycles: --cycles), the kit's meshes on every part that has one, exactly as Hunter/MeshLibrary does.
    python wk_shots.py shots.json out.png [cols=4] [px=420] [az=-35] [el=8] [blocks=1] [zoom=grip] [span=9]
"""

import gzip
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image

import wk_quick as Q

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
_kit = _wk = None


def weapon_meshes():
    global _wk
    if _wk is None:
        _wk = {}
        for name in ("weapon_mesh", "weapon_mesh_more", "weapon_mesh_carnival"):
            path = os.path.join(OUT, name + ".json.gz")
            if os.path.exists(path):
                _wk.update(json.load(gzip.open(path)))
    return _wk


def kit_meshes():
    global _kit
    if _kit is None:
        _kit = json.load(open(os.path.join(OUT, "kit_mesh.json")))["roles"]
    return _kit


def prim(shape):
    if shape in ("Ball", "Head", "Cylinder"):
        import math

        n, V, F = 14, [], []
        if shape == "Ball":
            rows = [(math.cos(math.pi * i / 8) * 0.5, math.sin(math.pi * i / 8) * 0.5) for i in range(9)]
        elif shape == "Head":
            rows = [(0.5, 0.001), (0.5, 0.32), (0.44, 0.44), (0.3, 0.5), (-0.3, 0.5), (-0.44, 0.44), (-0.5, 0.32), (-0.5, 0.001)]
        else:
            rows = [(0.5, 0.001), (0.5, 0.5), (-0.5, 0.5), (-0.5, 0.001)]
        for y, r in rows:
            for k in range(n):
                a = 2 * math.pi * k / n
                p = [r * math.cos(a), y, r * math.sin(a)]
                V.append([p[1], p[0], p[2]] if shape == "Cylinder" else p)
        for i in range(len(rows) - 1):
            for k in range(n):
                a, b, c, d = i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k
                F.append([a, b, c, d] if shape != "Cylinder" else [d, c, b, a])
        return np.array(V), F
    if shape == "Wedge":
        return np.array([[-.5, -.5, -.5], [.5, -.5, -.5], [.5, -.5, .5], [-.5, -.5, .5], [.5, .5, .5], [-.5, .5, .5]], float), [[0, 1, 2, 3], [3, 2, 4, 5], [0, 5, 4, 1], [0, 3, 5], [1, 4, 2]]
    v = np.array([[x, y, z] for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)], float)
    return v, [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]


def out(v, f):
    """faces turned out"""
    c = v.mean(0)
    vol = 0
    for q in f:
        p = v[q] - c
        for i in range(1, len(q) - 1):
            vol += float(np.dot(p[0], np.cross(p[i], p[i + 1])))
    return f if vol >= 0 else [q[::-1] for q in f]


_mesh = {}


def mesh_of(role):
    if role in _mesh:
        return _mesh[role]
    w = weapon_meshes().get(role)
    m = None
    if w:
        v = np.array(w["v"], float).reshape(-1, 3)
        t = np.array(w["t"]).reshape(-1, 3).tolist()
        m = (v, t, [tuple(x / 255 for x in w["pal"][c]) for c in w["c"]])
    else:
        r = kit_meshes().get(role)
        if r:
            v = np.array(r["v"], float).reshape(-1, 3)
            t = np.array(r["t"]).reshape(-1, 3).tolist()
            m = (v, out(v, t), None)
    _mesh[role] = m
    return m


OUTFIT = {}


def shapes(shot, kit=True, body=(176, 178, 190), weapon_only=False):
    res = []
    covered = set()
    if kit:
        covered = {p["meshId"] for p in shot["parts"] if p.get("meshId") and p.get("role") and mesh_of(p["role"])}
    order = {}
    for p in shot["parts"]:
        if weapon_only and not p["weapon"]:
            continue
        if kit and p.get("meshCover") in covered and p.get("meshCover"):
            continue
        if "Wrist" in p["name"] or "Pivot" in p["name"]:
            continue
        dress = OUTFIT.get(p.get("outfit") or "")
        if dress:
            v, f = np.array(dress["v"], float), dress["f"]
            c = p["cf"]
            R = np.array([[c[3], c[4], c[5]], [c[6], c[7], c[8]], [c[9], c[10], c[11]]])
            v = ((v * np.array(p["size"])) @ R.T + np.array(c[:3])) * np.array([-1, 1, -1])
            res.append((v, f, None, p["color"], p["material"]))
            continue
        m = mesh_of(p["role"]) if kit and p.get("role") else None
        if m is None and (p["transparency"] > 0.9 or p.get("meshId")):
            continue
        if not p["weapon"]:
            m = None
        if m:
            v, f, t = m
        else:
            v, f = prim("Head" if p["name"] == "Head" else p["shape"])
            f = out(v, f)
            t = None
        c = p["cf"]
        R = np.array([[c[3], c[4], c[5]], [c[6], c[7], c[8]], [c[9], c[10], c[11]]])
        v = (v * np.array(p["size"])) @ R.T + np.array(c[:3])
        # (the game's space: a rig faces -Z; the picture's eye is at +Z)
        v = v * np.array([-1, 1, -1])
        res.append((v, f, t, p["color"] if p["weapon"] else body, p["material"]))
    return res


def main():
    a = dict(x.split("=", 1) for x in sys.argv[3:] if "=" in x)
    shots = json.load(open(sys.argv[1]))
    if os.path.exists(sys.argv[1] + ".outfit"):
        OUTFIT.update({k: v for k, v in json.load(open(sys.argv[1] + ".outfit")).items() if v})
    px, cols = int(a.get("px", 420)), int(a.get("cols", 4))
    az, el = float(a.get("az", -35)), float(a.get("el", 8))
    span = float(a.get("span", 9))
    tiles = []
    from PIL import ImageDraw, ImageFont

    f = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
    font = ImageFont.truetype(f, 13) if os.path.exists(f) else None
    for s in shots:
        ang = [(az, el)]
        if a.get("back") and s["pose"] == "carry":
            ang = [({"hipL": 62, "hipR": -62, "hips": -62}.get(s.get("slot"), 152), el)]
        for z in ang:
            sh = shapes(s, a.get("blocks") != "1", weapon_only=a.get("alone") == "1")
            if a.get("alone") == "1":
                im = Q.auto(sh, px, px, *z)
            else:
                R = Q.view(*z)
                at = [float(x) for x in a.get("at", "0,0,0").split(",")]
                if a.get("zoom") == "grip":
                    w = next((p for p in s["parts"] if p["name"].startswith("WeaponWrist")), None)
                    at = [-w["cf"][0], w["cf"][1], -w["cf"][2]]
                im = Q.paint(sh, px, px, span, np.array(at), R)
            ImageDraw.Draw(im).text((5, 4), "%s · %s%s" % (s["family"] if a.get("fam") else s["name"], s["pose"], "" if s["pose"] != "carry" else " %s %.2f" % (s.get("slot"), s.get("gap") or 0)) + ("" if not a.get("grade") else " · " + "EDCBAS"[s["grade"] - 1]), fill=(20, 20, 40), font=font)
            tiles.append(im)
    rows = (len(tiles) + cols - 1) // cols
    big = Image.new("RGB", (cols * px, rows * px), (214, 217, 230))
    for i, t in enumerate(tiles):
        big.paste(t, (i % cols * px, i // cols * px))
    big.save(sys.argv[2])
    print("wrote", sys.argv[2], len(tiles))


if __name__ == "__main__":
    main()
