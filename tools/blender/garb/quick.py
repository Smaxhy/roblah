"""
A QUICK SHEET of the rigs (the same scenes and options as shot.py, drawn by raster.c in a second or
two instead of minutes by Blender): for looking at the work as it goes.

    python tools/blender/garb/quick.py scene.json out.jpg [--views front,q,side,back] [--px 260]
        [--cols 4] [--zoom head|body] [--label 1]
"""
import ctypes
import json
import math
import os
import pickle
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
args = sys.argv[1:]


def opt(name, d):
    if name in args:
        i = args.index(name)
        v = args[i + 1]
        del args[i : i + 2]
        return v
    return d


VIEWS = opt("--views", "front,q,side,back").split(",")
PX, COLS, ZOOM, LABEL = int(opt("--px", "260")), int(opt("--cols", "0")), opt("--zoom", "body"), opt("--label", "1")
opt("--samples", "")
SS = 3
so = os.path.join(HERE, "..", "out", "raster.so")
src = os.path.join(HERE, "raster.c")
if not os.path.exists(so) or os.path.getmtime(so) < os.path.getmtime(src):
    subprocess.check_call(["gcc", "-O3", "-march=native", "-ffast-math", "-shared", "-fPIC", "-o", so, src, "-lm"])
lib = ctypes.CDLL(so)
cells = json.load(open(args[0]))
garb = pickle.load(open(os.path.join(HERE, "..", "out", "garb.pkl"), "rb"))
if os.path.exists(os.path.join(HERE, "..", "out", "garb_more.pkl")):  # (the second pack: make.py --more)
    garb.update(pickle.load(open(os.path.join(HERE, "..", "out", "garb_more.pkl"), "rb")))
if os.path.exists(os.path.join(HERE, "..", "out", "garb_late.pkl")):  # (the late book: make.py --late)
    garb.update(pickle.load(open(os.path.join(HERE, "..", "out", "garb_late.pkl"), "rb")))
sys.path.insert(0, HERE)
import hairpic  # noqa: E402

kit = None
FEM = None
for ln in open(os.path.join(HERE, "make.py")):
    if ln.startswith("FEM = "):
        FEM = eval(ln[6:])
lin = lambda c: np.where(np.asarray(c, float) <= 0.04045, np.asarray(c, float) / 12.92, ((np.asarray(c, float) + 0.055) / 1.055) ** 2.4)
G = {}


def flat(P, T):
    A = P[T]
    n = np.cross(A[:, 1] - A[:, 0], A[:, 2] - A[:, 0])
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
    return A, np.repeat(n[:, None], 3, 1)


def lathe(rows, n=28):
    P = np.array([[r * math.cos(2 * math.pi * i / n), y, r * math.sin(2 * math.pi * i / n)] for r, y in rows for i in range(n)])
    T = []
    for j in range(len(rows) - 1):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n
            T += [(a, a + n, b), (b, a + n, b + n)]
    N = P / (np.linalg.norm(P, axis=1, keepdims=True) + 1e-9)
    T = np.array(T)
    return P[T], N[T]


def geo(rec):
    """-> corner positions (unit box), normals, colours (linear, or None)"""
    global kit
    if "mesh" in rec:  # (a joined far shape: Hunter/GarbFar)
        P, c, T = (np.array(x) for x in rec["mesh"])
        T = T.astype(int).reshape(-1, 3) - 1
        c = c.astype(int)
        return (*flat(P, T), lin(np.stack([c >> 16, c >> 8 & 255, c & 255], 1) / 255.0)[T])
    if rec.get("garb", "").startswith("hair_"):
        a, n, c, own = hairpic.picture(rec["garb"].split(".")[0], rec.get("tint"), rec["c"])
        if own:
            rec["c"] = [1, 1, 1]
        return a, n, lin(c)
    key = rec.get("garb") or ("kit:" + rec["kit"] if "kit" in rec else "sh:" + rec["sh"])
    if key in G:
        return G[key]
    if "garb" in rec or "kit" in rec:
        C = None
        if "garb" in rec:
            base, *fl = key.split("~")
            name, slot = base.split(".")
            P, N, C, T = garb[name]["slots"][slot]
            if "f" in fl:
                ys = [k[0] for k in FEM]
                P = P.copy()
                P[:, 0] *= np.interp(P[:, 1], ys, [k[1] for k in FEM])
                P[:, 2] *= np.interp(P[:, 1], ys, [k[2] for k in FEM])
            lo, hi = P.min(0), P.max(0)
            P = (P - (lo + hi) / 2) / np.maximum(hi - lo, 0.004)
            if "m" in fl:
                P, N, T = P * (-1, 1, 1), N * (-1, 1, 1), T[:, ::-1]
        else:
            if kit is None:
                kit = json.load(open(os.path.join(HERE, "..", "out", "kit_mesh.json")))["roles"]
            e = kit[rec["kit"]]
            P, N, T = (np.array(e[k]).reshape(-1, 3) for k in "vnt")
            C = np.array(e["c"]).reshape(-1, 3) if "c" in e else None
        out = (P[T], N[T], None if C is None else lin(C / 255.0)[T])
    elif rec["sh"] in ("Sphere", "Ball"):
        out = (*lathe([(0.5 * math.cos(a), 0.5 * math.sin(a)) for a in np.linspace(-math.pi / 2, math.pi / 2, 13)]), None)
    elif rec["sh"] == "Head":
        out = (*lathe([(0.5 * abs(math.cos(a)) ** 0.45, 0.5 * math.copysign(abs(math.sin(a)) ** 0.45, math.sin(a))) for a in np.linspace(-math.pi / 2, math.pi / 2, 21)]), None)
    elif rec["sh"] == "Cylinder":
        A, N = lathe([(0.001, -0.5), (0.5, -0.5), (0.5, 0.5), (0.001, 0.5)])
        out = (A[..., [1, 0, 2]] * (1, 1, 1), None, None)
        A = out[0][:, ::-1]
        n = np.cross(A[:, 1] - A[:, 0], A[:, 2] - A[:, 0])
        n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
        out = (A, np.repeat(n[:, None], 3, 1), None)
    else:
        P = np.array([(x, y, z) for x in (-0.5, 0.5) for y in (-0.5, 0.5) for z in (-0.5, 0.5)])
        q = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        out = (*flat(P, np.array([t for a, b, c, d in q for t in ((a, b, c), (a, c, d))])), None)
    G[key] = out
    return out


ANGLE = {"front": 180, "q": 142, "side": 90, "back": 0, "q2": 218, "backq": 35, "side2": 270}
W, H = (4.7, 6.3) if ZOOM == "body" else (6.2, 7.6) if ZOOM == "wide" else (2.4, 3.4)
YC = 2.95 if ZOOM == "body" else 3.4 if ZOOM == "wide" else 4.2
if len(VIEWS) > 1:
    ncols, nrows = len(VIEWS), len(cells)
else:
    ncols = COLS or min(8, len(cells))
    nrows = math.ceil(len(cells) / ncols)
pw, ph = PX, int(PX * H / W)
sheet = Image.new("RGB", (ncols * pw, nrows * ph), (206, 210, 226))
tilt = math.radians(5)
TX = np.array([[1, 0, 0], [0, math.cos(tilt), -math.sin(tilt)], [0, math.sin(tilt), math.cos(tilt)]])
Lz = np.array([-0.42, 0.72, 0.62])
Lz /= np.linalg.norm(Lz)
P_ = lambda a: a.astype(np.float32).ravel().ctypes.data_as(ctypes.POINTER(ctypes.c_float))
tris_of = []
for i, cell in enumerate(cells):
    A, N, C, E = [], [], [], []
    for rec in cell["parts"]:
        c = rec["cf"]
        if ZOOM == "head" and (c[1] < 3.0 or rec["n"].startswith("Garb_body") or ("garb" in rec and not rec["garb"].startswith("hair_") and garb[rec["garb"].split(".")[0]]["limb"] != "head")):
            continue
        rec = dict(rec)
        a, n, col = geo(rec)
        R = np.array(c[3:]).reshape(3, 3)
        a = (a * rec["s"]) @ R.T + c[:3]
        n = n @ R.T
        base = lin(rec["c"])
        k = np.broadcast_to(base, a.shape) if col is None else col * base
        A.append(a), N.append(n), C.append(k), E.append(np.full(len(a), 1.0 if rec["m"] == "Neon" else 0.0))
    A, N, C, E = np.concatenate(A), np.concatenate(N), np.concatenate(C), np.concatenate(E)
    tris_of.append(len(A))
    for j, v in enumerate(VIEWS):
        cx, cy = (j, i) if len(VIEWS) > 1 else (i % ncols, i // ncols)
        t = math.radians(ANGLE[v])
        R = TX @ np.array([[math.cos(t), 0, math.sin(t)], [0, 1, 0], [-math.sin(t), 0, math.cos(t)]])
        a, n = (A - (0, YC, 0)) @ R.T, N @ R.T
        w, h = pw * SS, ph * SS
        rgb, dep, nb = np.zeros(w * h * 3, np.float32), np.full(w * h, -1e9, np.float32), np.zeros(w * h * 3, np.float32)
        s = w / W
        f = ctypes.POINTER(ctypes.c_float)
        bufs = [x.astype(np.float32).ravel() for x in (a, n, C, E, Lz)]
        q = [b.ctypes.data_as(f) for b in bufs]
        fl = ctypes.c_float
        lib.raster(q[0], q[1], q[2], q[3], len(a), w, h, fl(s), fl(s), fl(w / 2), fl(h / 2), q[4], rgb.ctypes.data_as(f), dep.ctypes.data_as(f), nb.ctypes.data_as(f))
        rgb, dep, nb = rgb.reshape(h, w, 3), dep.reshape(h, w), nb.reshape(h, w, 3)
        hit = dep > -1e8
        # (where something close stands in front, a touch darker)
        occ = np.zeros((h, w), np.float32)
        for r in (0.05, 0.11):
            o = max(1, int(r * s))
            for dx, dy in ((o, 0), (-o, 0), (0, o), (0, -o), (o, o), (-o, o), (o, -o), (-o, -o)):
                d = np.roll(dep, (dy, dx), (0, 1)) - dep
                occ += np.where((d > 0.015) & (d < 0.45), 1.0 - d / 0.45, 0)
        rgb *= (1 - np.minimum(0.42, occ[..., None] / 16 * 0.62))
        srgb = np.where(rgb <= 0.0031308, rgb * 12.92, 1.055 * np.maximum(rgb, 1e-6) ** (1 / 2.4) - 0.055)
        bg = np.empty((h, w, 3), np.float32)
        yy = np.linspace(0, 1, h)[:, None, None]
        bg[:] = np.array([206, 210, 226]) / 255.0 * (1.02 - 0.05 * yy)
        if ZOOM != "head":
            # a soft shadow on the ground
            gx = (np.arange(w) - w / 2) / s
            gy = (np.arange(h) - (h / 2 + (YC + 0.02) * s * math.cos(tilt))) / s
            bg *= (1 - 0.32 * np.exp(-((gx[None, :] - 0.35) / 1.5) ** 2 - ((gy[:, None]) / 0.16) ** 2))[..., None]
        im = np.where(hit[..., None], srgb, bg)
        im = np.clip(im, 0, 1).reshape(ph, SS, pw, SS, 3).mean((1, 3))
        sheet.paste(Image.fromarray((im * 255).astype(np.uint8)), (cx * pw, cy * ph))
if LABEL == "1":
    d = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", max(11, PX // 21))
    except OSError:
        font = None
    for i, cell in enumerate(cells):
        cx, cy = (0, i) if len(VIEWS) > 1 else (i % ncols, i // ncols)
        d.text((cx * pw + 6, cy * ph + 4), cell["label"], fill=(20, 20, 30), font=font)
sheet.save(args[1], quality=90)
print("drew", args[1], sheet.size, "triangles a rig: %d to %d" % (min(tris_of), max(tris_of)))
