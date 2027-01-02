"""
WHAT SOMEBODY WEARS, DRAWN AND MEASURED from the triangles the game itself builds (tools/avatar/body_tris).
    python3 tools/avatar/body_fit.py draw SCENE OUT.png [--view front,back,top,...] [--size 420] [--cols 6] [--one-side] [--mark]
        --one-side  as a game that hides faces turned away; --mark  red where you look at the back of a face
"""
import ctypes, json, math, os, subprocess, sys, tempfile
import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
def lib():
    so = os.path.join(tempfile.gettempdir(), "body_draw_%d.so" % int(os.path.getmtime(os.path.join(HERE, "body_draw.c"))))
    if not os.path.exists(so):
        subprocess.run(["gcc", "-O2", "-shared", "-fPIC", os.path.join(HERE, "body_draw.c"), "-o", so, "-lm"], check=True)
    return ctypes.CDLL(so)
LIB = None
def load(scene):
    return json.load(open(scene + ".json")), np.memmap(scene + ".bin", dtype=np.float32, mode="r").reshape(-1, 27)
# (the front of a figure looks along -Z)
VIEWS = {"front": (180, 8), "q": (215, 18), "left": (270, 8), "right": (90, 8), "back": (0, 10), "qb": (35, 20), "top": (200, 52), "topb": (20, 52), "over": (205, 78)}
def look(yaw, pitch, at, dist):
    a, b = math.radians(yaw), math.radians(pitch)
    d = np.array([math.sin(a) * math.cos(b), math.sin(b), math.cos(a) * math.cos(b)])
    eye = np.array(at) + d * dist
    r = np.cross([0, 1, 0], d); r /= np.linalg.norm(r)
    u = np.cross(d, r)
    R = np.array([r, u, d])
    return np.hstack([R, (-R @ eye)[:, None]]).astype(np.float32), eye
def gather(cell, tri):
    idx, col, al = [], [], []
    for i, p in enumerate(cell["parts"]):
        if p["nt"]:
            idx.append(np.array(tri[p["at"]:p["at"] + p["nt"]]))
            col.append(np.tile(np.array(p["c"], np.float32), (p["nt"], 1)))
            al.append(np.full(p["nt"], 2.0 if p["glow"] else (0.0 if p["t"] > 0.5 else 1.0), np.float32))
    return np.concatenate(idx), np.concatenate(col), np.concatenate(al), np.concatenate([np.full(p["nt"], i) for i, p in enumerate(cell["parts"]) if p["nt"]])
def shot(T, col, al, view, w, h, at=(0, 3.1, 0), dist=12.0, lens=None, both=True):
    global LIB
    LIB = LIB or lib()
    V, eye = look(*view, at, dist)
    V = V.copy()
    rgb = np.full((h, w, 3), 0.62, np.float32); dep = np.zeros((h, w), np.float32); who = np.full((h, w), -1, np.int32); back = np.zeros((h, w), np.uint8)
    L = np.array([-0.35, 0.8, -0.5], np.float32); L /= np.linalg.norm(L)
    f = lambda a: a.ctypes.data_as(ctypes.c_void_p)
    T = np.ascontiguousarray(T, np.float32)
    LIB.draw(f(T), f(np.ascontiguousarray(col)), f(al), len(T), f(V), ctypes.c_float(lens or h * dist / 6.6), w, h, int(both), f(L), f(rgb), f(dep), f(who), f(back))
    return rgb, who, back, dep
def main():
    a = sys.argv[1:]
    def opt(n, d):
        return a[a.index(n) + 1] if n in a else d
    cells, tri = load(a[1])
    views = opt("--view", "front,q,back,top").split(",")
    s = int(opt("--size", "340")); cols = int(opt("--cols", "2"))
    at = [float(x) for x in opt("--at", "0,3.1,0").split(",")]; tall = float(opt("--tall", "6.6"))
    rows = -(-len(cells) // cols)
    W = int(s * 0.8)
    sheet = Image.new("RGB", (cols * W * len(views), rows * (s + 14)), (30, 30, 36))
    d = ImageDraw.Draw(sheet)
    for i, c in enumerate(cells):
        T, col, al, _ = gather(c, tri)
        for j, v in enumerate(views):
            rgb, who, back, dep = shot(T, col, al, VIEWS[v], W * 2, s * 2, at=at, lens=s * 2 * 12 / tall, both="--one-side" not in a)
            if "--mark" in a:
                rgb[back > 0] = rgb[back > 0] * 0.4 + np.array([0.6, 0, 0])
            im = Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).resize((W, s), Image.LANCZOS)
            sheet.paste(im, ((i % cols * len(views) + j) * W, i // cols * (s + 14) + 14))
        d.text((i % cols * len(views) * W + 4, i // cols * (s + 14) + 1), c["label"], fill=(230, 230, 230))
    sheet.save(a[2])

SIDES = [(180, 0), (0, 0), (90, 0), (270, 0), (180, 89), (180, 40), (0, 40), (90, 40), (270, 40)]
def skins(cell, tri, near=0.006, k=55):
    """{ (a piece, another): studs squared where both lie at one height, in other colours } seen from nine sides"""
    global LIB
    LIB = LIB or lib()
    T, col, al, part = gather(cell, tri)
    T = np.ascontiguousarray(T, np.float32); part = np.ascontiguousarray(part, np.int32)
    w, h = 300, 400
    f = lambda a: a.ctypes.data_as(ctypes.c_void_p)
    out = {}
    P = cell["parts"]
    for yaw, pitch in SIDES:
        V = look(yaw, pitch, (0, 3.1, 0), 20)[0].copy()
        one = np.zeros(w * h, np.int32); two = one.copy(); d1 = np.zeros(w * h, np.float32); gap = d1.copy()
        LIB.close_(f(T), f(al), f(part), len(T), f(V), ctypes.c_float(k), w, h, ctypes.c_float(near), f(one), f(two), f(d1), f(gap))
        m = two >= 0
        keys, n = np.unique(np.stack([one[m], two[m]]), axis=1, return_counts=True)
        for (a, b), c in zip(keys.T, n):
            A, B = P[a], P[b]
            if sum(abs(x - y) for x, y in zip(A["c"], B["c"])) < 0.06:
                continue
            key = tuple(sorted((A.get("garb", A["n"]).split("~")[0], B.get("garb", B["n"]).split("~")[0])))
            if c / k / k > out.get(key, (0,))[0]:
                at = m & ((one == a) & (two == b))
                out[key] = (c / k / k, float(np.median(gap[at])), "%d,%d" % (yaw, pitch))
    return out
def dist(P, T, most=2.0):
    global LIB
    LIB = LIB or lib()
    f = lambda a: a.ctypes.data_as(ctypes.c_void_p)
    P = np.ascontiguousarray(P, np.float32); T = np.ascontiguousarray(T, np.float32); out = np.zeros(len(P), np.float32)
    LIB.dist(f(P), len(P), f(T), len(T), ctypes.c_float(most), f(out))
    return out
def pieces(cell):
    return {(p["n"], p.get("limb"), p.get("garb")) for p in cell["parts"]}
def worn(cell, tri, pick):
    """how the parts `pick` lie on everything else: { near: the least gap, gap: the middle one, far: the widest, seen: how
    much of them shows from its best side, low/high: their ends, missing: no mesh }"""
    mine = [i for i, p in enumerate(cell["parts"]) if pick(p)]
    if not mine:
        return None
    T, col, al, part = gather(cell, tri)
    me = np.isin(part, mine)
    out = {"missing": [cell["parts"][i]["n"] for i in mine if not cell["parts"][i]["nt"]]}
    A, B = T[me], T[~me & (al > 0)]
    if not len(A):
        return out
    rng = np.random.default_rng(1)
    P = A[:, :9].reshape(-1, 3)
    P = P[rng.permutation(len(P))[:400]]
    g = dist(P, B)
    out.update(near=float(g.min()), gap=float(np.median(g)), far=float(g.max()), low=float(P[:, 1].min()), high=float(P[:, 1].max()))
    best = 0
    for yaw, pitch in SIDES:
        s1 = shot(T, col, al, (yaw, pitch), 240, 320, both=True)[1]
        s2 = shot(A, col[me], np.maximum(al[me], 1), (yaw, pitch), 240, 320, both=True)[1]
        alone = (s2 >= 0).sum()
        ids = np.where(me)[0]
        seen = np.isin(s1, ids).sum()
        if alone > 15:
            best = max(best, seen / alone)
    out["seen"] = float(best)
    return out
def skins_main():
    cells, tri = load(sys.argv[2])
    least = float(sys.argv[3]) if len(sys.argv) > 3 else 0.02
    all_ = {}
    for c in cells:
        for key, n in skins(c, tri, float(sys.argv[4]) if len(sys.argv) > 4 else 0.006).items():
            e = all_.setdefault(key, [(0,), []])
            e[0] = max(e[0], n); e[1].append(c["label"])
    for key, (n, who) in sorted(all_.items(), key=lambda x: -x[1][0][0]):
        if n[0] >= least:
            print("%.3f gap %.4f from %-6s %-26s %-26s %3d  %s" % (*n, key[0], key[1], len(who), ", ".join(who[:4])))
def worn_main():
    """each cell's `own` pieces (names, from the looks list: body_tris copies it)"""
    cells, tri = load(sys.argv[2])
    for c in cells:
        names = c.get("own") or []
        r = worn(c, tri, lambda p: p["n"] in names)
        print(json.dumps({"label": c["label"], "ctx": c.get("ctx"), "spot": c.get("spot"), "kind": c.get("kind"), **(r or {"none": True})}))
if __name__ == "__main__":
    {"draw": main, "skins": skins_main, "worn": worn_main}[sys.argv[1]]()
