"""
A FILMED SCENE AS A STRIP, IN SECONDS (tools/front/cine.luau's frames, drawn by tools/front/fast.c): to
judge framing, pace, poses and what stands in the way before Blender draws the few worth showing.

    <venv>/bin/python tools/front/film.py <framesdir> <out.png> [--w 640] [--h 360] [--across 4] [--name part-of-a-name]
GARB_PKL as for tools/blender/front_shots.py, whose meshes it uses.
"""
import ctypes
import glob
import json
import math
import os
import random
import re
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "blender"))
argv, opts, i = [], {}, 1
while i < len(sys.argv):
    if sys.argv[i].startswith("--"):
        opts[sys.argv[i][2:]] = sys.argv[i + 1]
        i += 2
    else:
        argv.append(sys.argv[i])
        i += 1
sys.argv = sys.argv[:1]
import front_shots as FS  # noqa: E402
import world_shots as WS  # noqa: E402

so = os.path.join(tempfile.gettempdir(), f"film_fast_{os.getuid()}_{int(os.path.getmtime(os.path.join(HERE, 'fast.c')))}.so")
if not os.path.exists(so):
    subprocess.run(["cc", "-O3", "-march=native", "-ffast-math", "-shared", "-fPIC", "-o", so, os.path.join(HERE, "fast.c"), "-lm"], check=True)
C = ctypes.CDLL(so)
FP = ctypes.POINTER(ctypes.c_float)
AA = 2


def fp(a):
    return a.ctypes.data_as(FP)


def arr(a):
    return np.ascontiguousarray(a, np.float32)


def flat_normals(tv):
    n = np.cross(tv[:, 1] - tv[:, 0], tv[:, 2] - tv[:, 0])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    return np.repeat(n[:, None], 3, 1)


KIT = None
WORLD = {}


def world(f, eye):
    """the room (the same from frame to frame but for what moved): triangles, normals, colours, kinds; and glass"""
    global KIT
    KIT = KIT or WS.Kit()
    solid, clear = [], []

    def put(name, material, v, t, color, tr):
        k = 1 if material == "Neon" else 2
        if tuple(color) == (196, 198, 204) and not name:  # (the kit's chrome on a wheel: dark steel in the film, OpeningSet:grip)
            color = (58, 62, 72)
        tv = np.asarray(v)[np.asarray(t)]
        col = np.tile(WS.lin(np.array(color) / 255), (len(tv), 3, 1))
        (solid if tr < .5 else clear).append((tv, flat_normals(tv), col, np.full(len(tv), k), tr))
    near = float(opts.get("kit", 160))
    key = (tuple(np.round(eye / 40)), len(f["parts"]))
    hidden = KIT.lay(f["parts"], eye, near, put)
    for i, p in enumerate(f["parts"]):
        if i in hidden or p[0] == "Terrain":
            continue
        R, pos = WS.matrix(p[2])
        # (the lens inside of a closed part sees through it, as in the game: only its outside is drawn)
        q = np.abs(R.T @ (eye - pos)) - np.array(p[1]) / 2
        if q.max() < 0 and (p[5] == "Block" or np.linalg.norm((R.T @ (eye - pos))[1:]) < min(p[1][1:]) / 2):
            continue
        sv, st = WS.SHAPES.get({"Sphere": "Ball"}.get(p[5], p[5])) or WS.SHAPES["Block"]
        size = np.full(3, min(p[1])) if p[5] == "Ball" else np.array([p[1][0], min(p[1][1:]), min(p[1][1:])]) if p[5] == "Cylinder" else np.array(p[1])
        put(p[0], p[4], (np.array(sv) * size) @ R.T + pos, st, p[3], p[6])
    return solid, clear


def figures(f):
    out = []
    for rec in f["rigs"]:
        P, T, N, Cc = FS.geo(rec)
        R, pos = WS.matrix(rec["cf"])
        s = np.array(rec["s"])
        v = (P * s) @ R.T + pos
        T = np.asarray(T)
        tv = v[T]
        if N is None:
            n = flat_normals(tv)
        else:
            n = (N / np.maximum(s, .01)) @ R.T
            n = (n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9))[T]
        tint = np.array(rec["c"], float)
        col = Cc[T] * tint if Cc is not None else np.tile(tint, (len(tv), 3, 1))
        col = np.where(col <= .04045, col / 12.92, ((col + .055) / 1.055) ** 2.4)
        lit = rec["m"] == "Neon"
        if rec.get("fill"):  # (a Highlight's colour over it)
            q = np.array(rec["fill"][:3], float)
            col = col * (1 - rec["fill"][3]) + q ** 2.2 * rec["fill"][3]
            lit = lit or rec["fill"][3] > .4
        if rec["t"] < .6:
            out.append((tv, n, col, np.full(len(tv), 1 if lit else 3), rec["t"]))
    return out


def light_cards(f, eye, right, up):
    rnd = random.Random(7)
    Q, c, m, far = [], [], [], []
    for e in f["emitters"]:
        R, pos = WS.matrix(e["cf"])
        d = np.array(e["dir"])
        for _ in range(int(min(160, e["rate"] * e["life"]))):
            age = rnd.random() * e["life"]
            box = np.array([(rnd.random() - .5) * s for s in e["box"]])
            sp = math.tan(math.radians(min(80, e["spread"])))
            v = d + np.array([rnd.uniform(-1, 1) for _ in range(3)]) * sp
            v = v / max(1e-6, np.linalg.norm(v)) * e["speed"]
            q = pos + R @ box + v * age + .5 * np.array(e["accel"]) * age * age
            s = max(.05, e["size"]) / 2
            Q.append([q - right * s - up * s, q + right * s - up * s, q + right * s + up * s, q - right * s + up * s])
            c.append([*WS.lin(np.array(e["color"]) / 255), max(0, min(1, e["alpha"] * (.55 if e["smoke"] else 1)))])
            m.append(1 if e["smoke"] else 0)
    for b in f["beams"]:
        Ra, pa = WS.matrix(b["a"])
        Rb, pb = WS.matrix(b["b"])
        if b.get("soft") and not b["c0"] and not b["c1"]:  # (a round light's picture stretched over it)
            side = np.cross(pb - pa, eye - (pa + pb) / 2)
            side = side / max(1e-6, np.linalg.norm(side)) / 2
            fade = b.get("fade") or [b["alpha"]] * 8
            smoke = b.get("light", 1) < .5  # (it covers what is behind it: a puff of smoke, not a light)
            if smoke and b.get("z"):
                to = eye - (pa + pb) / 2
                to = to / max(1e-6, np.linalg.norm(to)) * b["z"]
                pa, pb = pa + to, pb + to
            for k in range(8):  # (in eight pieces: it has its own width and fade along it)
                a, z = pa + (pb - pa) * k / 8, pa + (pb - pa) * (k + 1) / 8
                w0, w1 = [b["w0"] + (b["w1"] - b["w0"]) * x / 8 for x in (k, k + 1)]
                Q.append([a - side * w0, a + side * w0, z + side * w1, z - side * w1])
                c.append([*WS.lin(np.array(b["color"]) / 255), fade[k]])
                m.append((32 if smoke else 16) + k)
                far.append((len(Q) - 1, float(np.linalg.norm((pa + pb) / 2 - eye))))  # (a beam is one thing: its pieces stay together)
            continue
        p = [pa, pa + Ra[:, 0] * b["c0"], pb - Rb[:, 0] * b["c1"], pb]
        pts = [(1 - t) ** 3 * p[0] + 3 * (1 - t) ** 2 * t * p[1] + 3 * (1 - t) * t * t * p[2] + t ** 3 * p[3] for t in np.linspace(0, 1, 9)]
        for k in range(8):
            a, z = pts[k], pts[k + 1]
            side = np.cross(z - a, eye - a)
            side = side / max(1e-6, np.linalg.norm(side))
            w0, w1 = [(b["w0"] + (b["w1"] - b["w0"]) * x / 8) / 2 for x in (k, k + 1)]
            Q.append([a - side * w0, a + side * w0, z + side * w1, z - side * w1])
            c.append([*WS.lin(np.array(b["color"]) / 255), b["along"][k] if "along" in b else b["alpha"]])
            m.append(2)
    # (the far ones first: smoke covers what is behind it)
    far = dict(far)
    order = sorted(range(len(Q)), key=lambda i: -(far[i] if i in far else float(np.linalg.norm(np.mean(Q[i], 0) - eye)))) if any(k >= 32 for k in m) else range(len(Q))
    return [Q[i] for i in order], [c[i] for i in order], [m[i] for i in order]


def draw(path, w, h):
    f = json.load(open(path))
    W, H = w * AA, h * AA
    c = f["cam"]
    eye = np.array(c[:3])
    R, _ = WS.matrix(c)
    cam = arr(np.concatenate([R[:, 0], R[:, 1], R[:, 2], eye]))
    foc = H / 2 / math.tan(math.radians(f["fov"]) / 2)
    solid, clear = world(f, eye)
    figs = figures(f)
    sets = solid + figs
    v = arr(np.concatenate([s[0] for s in sets]))
    n = arr(np.concatenate([s[1] for s in sets]))
    col = arr(np.concatenate([s[2] for s in sets]))
    kind = np.ascontiguousarray(np.concatenate([s[3] for s in sets]), np.uint8)
    zb = np.full(W * H, 1e9, np.float32)
    nb, cb = np.zeros(W * H * 3, np.float32), np.zeros(W * H * 3, np.float32)
    kb = np.zeros(W * H, np.uint8)
    UB = ctypes.POINTER(ctypes.c_ubyte)
    fl = ctypes.c_float
    C.raster(len(v), fp(v), fp(n), fp(col), kind.ctypes.data_as(UB), W, H, fp(cam), fl(foc), fp(zb), fp(nb), fp(cb), kb.ctypes.data_as(UB))
    S, cell = 360, .5
    top = np.zeros(S * S, np.float32)
    mid = eye - R[:, 2] * 30
    if figs:
        fv = arr(np.concatenate([s[0] for s in figs]))
        low = float(np.percentile(fv[:, :, 1], 1))
        ctr = np.median(fv.reshape(-1, 3), 0)
        mid = ctr if np.linalg.norm(ctr - eye) < 140 else mid
        C.above(len(fv), fp(fv), fl(low), S, fl(mid[0] - S * cell / 2), fl(mid[2] - S * cell / 2), fl(cell), fp(top))
        top = arr(np.asarray(Image.fromarray((top.reshape(S, S) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3))).ravel() / 255)
    mood = f["mood"]
    L = []
    for l in sorted(f["lights"], key=lambda l: np.linalg.norm(np.array(l["at"]) - eye))[:70]:
        L.append([*l["at"], *WS.lin(np.array(l["color"])), min(l["range"], 60) * 1.15, min(l["brightness"], 8) * 1.1, *l["dir"], math.cos(math.radians(l["angle"] / 2)) if l["spot"] else -1])
    L = arr(L or [[0] * 12])
    night = mood["clock"] < 6 or mood["clock"] > 18
    d = np.array(mood["sun"], float) * (-1 if night else 1)
    d[1] = max(.16, abs(d[1]))
    d /= np.linalg.norm(d)
    low = 0 if night else max(0, 1 - mood["sun"][1] / .3)  # (a low sun is gold, and there is more of it on what stands up)
    suncol = np.array((.72, .82, 1) if night else (1, .96 - .24 * low, .9 - .46 * low)) * (.13 if night else .4 + .2 * low) * mood["brightness"]
    fog = np.array(WS.lin(np.array(mood["air"]["color"]))) * (.34 if night else 1)
    out = np.zeros(W * H * 3, np.float32)
    C.shade(W, H, fp(cam), fl(foc), fp(zb), fp(nb), fp(cb), kb.ctypes.data_as(UB), len(L), fp(L), fp(arr(np.maximum(WS.lin(np.array(mood["ambient"])), WS.lin(np.array(mood["outdoor"])) * .6))), fp(arr(d)), fp(arr(suncol)), fp(arr(fog)), fl(.0078 * mood["air"]["density"] ** 2 * (1 + .12 * mood["air"].get("haze", 0))), fp(top), S, fl(mid[0] - S * cell / 2), fl(mid[2] - S * cell / 2), fl(cell), fp(out))
    if low:  # (the sky of a morning: gold round the sun and along the water, blue above)
        Y, X = np.mgrid[0:H, 0:W]
        ray = R[:, 0] * ((X + .5 - W / 2) / foc)[..., None] - R[:, 1] * ((Y + .5 - H / 2) / foc)[..., None] - R[:, 2]
        ray /= np.linalg.norm(ray, axis=2, keepdims=True)
        by = np.clip((ray * (np.array(mood["sun"]) / np.linalg.norm(mood["sun"]))).sum(2), 0, 1)
        up = np.clip(ray[..., 1], 0, 1)[..., None]
        edge, top_ = np.array(WS.lin(np.array(mood["air"]["color"]))), np.array(WS.lin(np.array((.42, .56, .84))))
        sky = edge * np.exp(-up * 7) + top_ * (1 - np.exp(-up * 7)) * .8 + np.array((1, .5, .2)) * (by ** 30 * .5)[..., None] + np.array((1, .7, .4)) * (by ** 400 * .7)[..., None]
        void = (zb.reshape(H, W) > 1e8)[..., None]
        out = arr(np.where(void, sky, out.reshape(H, W, 3)).ravel())
    lid = mood.get("clouds")
    if lid and lid["cover"] > .6:  # (a closed sky: the storm's clouds, darker where they are thick, pale along the horizon)
        Y, X = np.mgrid[0:H, 0:W]
        ray = R[:, 0] * ((X + .5 - W / 2) / foc)[..., None] - R[:, 1] * ((Y + .5 - H / 2) / foc)[..., None] - R[:, 2]
        ray /= np.linalg.norm(ray, axis=2, keepdims=True)
        yy = np.clip(ray[..., 1], .035, 1)
        u, v, n = ray[..., 0] / yy * .8, ray[..., 2] / yy * .8, 0
        for k, (a, much) in enumerate(((1.1, .5), (2.3, .28), (5.1, .14), (10.7, .08))):
            n = n + much * np.sin(u * a + 1.7 * np.sin(v * a * .7 + k)) * np.sin(v * a * 1.1 + 1.3 * np.sin(u * a * .8 + 2 * k))
        n = np.clip(.5 + .9 * n, 0, 1)[..., None]
        near = np.exp(-np.clip(ray[..., 1], 0, 1) * 6)[..., None]
        cloud = np.array(WS.lin(np.array(lid["color"]))) * (.45 + 1.1 * n) * min(1.2, .5 + .25 * mood["brightness"])
        k = min(1, (lid["cover"] - .5) * 2.1)
        void = (zb.reshape(H, W) > 1e8)[..., None]
        was = out.reshape(H, W, 3)
        out = arr(np.where(void, was * (1 - k) + k * (cloud * (1 - near) + fog * near * .9), was).ravel())
    # glass: over the picture, the far ones first
    for tv, nn, cc, kk, tr in sorted(clear, key=lambda s: -np.linalg.norm(s[0].mean((0, 1)) - eye)):
        if tr > .96:
            continue
        z2, n2, c2, k2 = zb.copy(), np.zeros_like(nb), np.zeros_like(cb), np.zeros_like(kb)
        a, b, e, g = arr(tv), arr(nn), arr(cc), np.ascontiguousarray(kk, np.uint8)
        C.raster(len(a), fp(a), fp(b), fp(e), g.ctypes.data_as(UB), W, H, fp(cam), fl(foc), fp(z2), fp(n2), fp(c2), k2.ctypes.data_as(UB))
        hit = np.nonzero(k2)[0]
        if len(hit):
            o3 = out.reshape(-1, 3)
            lit = 1.6 if kk[0] == 1 else .45
            o3[hit] = o3[hit] * tr + c2.reshape(-1, 3)[hit] * lit * (1 - tr)
    Q, qc, qm = light_cards(f, eye, R[:, 0], R[:, 1])
    if Q:
        Q, qc, qm = arr(Q), arr(qc), np.ascontiguousarray(qm, np.int32)
        C.cards(len(Q), fp(Q), fp(qc), qm.ctypes.data_as(ctypes.POINTER(ctypes.c_int)), W, H, fp(cam), fl(foc), fp(zb), fp(out))
    im = np.clip(out.reshape(H, W, 3), 0, None)
    im = np.where(im <= .0031308, im * 12.92, 1.055 * np.maximum(im, 1e-9) ** (1 / 2.4) - .055)
    dof = f.get("dof")
    im = Image.fromarray((np.clip(im, 0, 1) * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS)
    if dof and dof["far"] + dof["near"] > .05:
        z = np.asarray(Image.fromarray(zb.reshape(H, W)).resize((w, h)))
        k = np.clip((np.abs(z - dof["focus"]) - dof.get("radius", 10)) / 60, 0, 1) * np.where(z > dof["focus"], dof["far"], dof["near"])
        bl = np.asarray(im.filter(ImageFilter.GaussianBlur(h * .012))).astype(float)
        a = np.asarray(im).astype(float)
        k = np.clip(k * 1.4, 0, 1)[..., None]
        im = Image.fromarray((a * (1 - k) + bl * k).astype(np.uint8))
    a = np.asarray(im).astype(float) / 255
    hot = Image.fromarray((np.clip((a - .62) / .38, 0, 1) * a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(h * .02))
    a = 1 - (1 - a) * (1 - np.asarray(hot).astype(float) / 255 * .8)
    tmp = path[:-5] + ".film.png"
    Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(tmp)
    WS.grade(tmp, mood)
    return Image.open(tmp).convert("RGB")


def words(im, path):
    """the title card's words, plainly: that they are there and where"""
    try:
        g = json.load(open(path[:-5] + ".gui.json"))
    except OSError:
        return im
    d = ImageDraw.Draw(im, "RGBA")
    W, H = im.size
    sw, sh = (g.get("size") or g.get("screen") or [1366, 768])[:2] if isinstance(g.get("size") or g.get("screen"), list) else (1366, 768)

    def walk(n):
        if isinstance(n, dict):
            t = n.get("text")
            b = n.get("rect") or n.get("abs") or n.get("box")
            if isinstance(t, str) and t.strip() and isinstance(b, list) and len(b) == 4:
                d.text((b[0] / sw * W, b[1] / sh * H), re.sub("<[^>]+>", "", t)[:40], fill=(255, 255, 255, 230))
            for v in n.values():
                walk(v)
        elif isinstance(n, list):
            for v in n:
                walk(v)
    walk(g)
    return im


w, h = int(opts.get("w", 640)), int(opts.get("h", 360))
files = [p for p in glob.glob(argv[0] + "/*.json") if not p.endswith(".gui.json") and opts.get("name", "") in os.path.basename(p)]
files.sort(key=lambda p: [int(x) if x.isdigit() else x for x in re.split(r"(\d+)", os.path.basename(p))])
ims = [draw(p, w, h) for p in files]
n = int(opts.get("across", 4))
sheet = Image.new("RGB", (n * w + (n - 1) * 4, math.ceil(len(ims) / n) * (h + 4)), (8, 8, 12))
for i, im in enumerate(ims):
    d = ImageDraw.Draw(im)
    d.text((6, 4), os.path.basename(files[i])[:-5], fill=(255, 255, 255))
    sheet.paste(im, (i % n * (w + 4), i // n * (h + 4)))
sheet.save(argv[1])
print("STRIP", argv[1], len(ims))
