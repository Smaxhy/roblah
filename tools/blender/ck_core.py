"""
CHESTS, CASES AND CRYSTALS, THE TOOLS (BitLeveling): what ck_chests.py, ck_cases.py and ck_crystals.py
model with, and how a design is looked at. ck_pack.py packs them for shared/Hunter/ChestLooks.

DESIGN SPACE (studs): it stands on y = 0, its middle at x = z = 0, its FRONT (the lock) looks to +Z.
Everything is flat shaded facets, painted (wk_core's Geo: verts, faces, tones).

    c = Chest("room1", open=108)
    c.ink("wood", (150, 108, 66))                    a colour; kind: "", "metal", "glow", "glass"
    c.ink("trim", (190, 190, 200), "metal", slot="trim")     slot: the game may give it another colour
    c.joint("lid", (0, 1.6, -1.2))                   what moves, and the point it turns about
    c.add("lid", "wood", geo)                        geo in design space, whatever joint it hangs on
    c.move("lock", 0.0, 0.18, turn=(1, 0, 0, -40), shift=(0, -0.8, 0.5), gone=True)
        from when to when (0..1 of the opening), how far it turns (axis, degrees) and goes; gone: then it's away
"""
import math
import random

import numpy as np

import wk_core as W
from wk_core import Geo, box, gem, hoop, horn, ico, join, lathe, loft, normal, tube  # noqa: F401

LIGHT = np.array([0.38, 0.66, 0.65])
LIGHT = LIGHT / np.linalg.norm(LIGHT)
KINDS = ("", "metal", "glow", "glass")


class Chest:
    def __init__(self, id, open=108, **info):
        self.id, self.info = id, dict(info, open=open)
        self.inks, self.joints, self.moves = {}, {"base": (0.0, 0.0, 0.0)}, []
        self.g = {}
        self.marks = {}
        self.most = info.pop("most", 30)
        self.info.pop("most", None)

    def ink(self, name, rgb, kind="", slot=None, clear=0.0, refl=0.0):
        self.inks[name] = dict(rgb=tuple(rgb), kind=kind, slot=slot, clear=clear, refl=refl)
        return self

    def joint(self, name, at):
        self.joints[name] = tuple(float(x) for x in at)
        return self

    def mark(self, name, at):
        self.marks[name] = tuple(float(x) for x in at)
        return self

    def add(self, joint, ink, g, tone=None, wear=None, wear_to=None):
        assert joint in self.joints and ink in self.inks, (joint, ink)
        if isinstance(g, (list, tuple)):
            g = join(g)
        if tone is not None:
            g = g.tone(tone)
        if wear:
            o = dict(w=0.05, least=0.3, most=40) if wear is True else dict(wear)
            e = W.worn(g, **o)
            if e.f:
                self.add(joint, wear_to or ink, e, tone=1.32 if not wear_to else None)
        k = (joint, ink)
        self.g[k] = self.g[k] + g if k in self.g else g.copy()
        return self

    def move(self, joint, t0, t1, turn=None, shift=None, gone=False):
        self.moves.append(dict(joint=joint, t0=t0, t1=t1, turn=turn, shift=shift, gone=gone))
        return self

    # ── THE PLAIN VERSION, for a place that builds no meshes: Roblox's own shapes, placed by hand (a round lid is
    # one rod, its hoops are wider ones). shape: "Block", "Ball", "Cylinder" (lies along X: length, across, across),
    # "Wedge" (highest at +Z, down to nothing at -Z). mirror: True, or the joint its mirror image hangs on
    def put(self, joint, ink, shape, size, at, rot=(), tone=1.0, mirror=False):
        R = np.eye(3)
        for ax, d in rot:
            R = axis_turn({"x": (1, 0, 0), "y": (0, 1, 0), "z": (0, 0, 1)}[ax], d) @ R
        i, js = self.inks[ink], list(self.joints)
        assert joint in self.joints, joint
        tone = 1 + (tone - 1) * 0.4 if tone > 1 else tone  # (a plain face catches the light by itself)
        look = {"": "", "metal": "metal", "glow": "glow", "glass": "clear"}[i["kind"]]
        self.__dict__.setdefault("plain", []).append(dict(
            shape=shape, c=np.array(at, float), R=R, z=np.maximum(np.array(size, float), 0.02), paint=list(self.inks).index(ink), rgb=i["rgb"], look=look,
            clear=i["clear"], tone=tone, group=js.index(joint), keep=i["kind"] == "glow", twin=None if not mirror else js.index(joint if mirror is True else mirror)))
        return self

    def pb(self, joint, ink, sx, sy, sz, x, y, z, rot=(), tone=1.0, mirror=False):
        return self.put(joint, ink, "Block", (sx, sy, sz), (x, y, z), rot, tone, mirror)

    def pc(self, joint, ink, L, d, x, y, z, axis="x", rot=(), tone=1.0, mirror=False):
        return self.put(joint, ink, "Cylinder", (L, d, d), (x, y, z), {"x": [], "y": [("z", 90)], "z": [("y", 90)]}[axis] + list(rot), tone, mirror)

    def pw(self, joint, ink, sx, sy, sz, x, y, z, rot=(), tone=1.0, mirror=False):
        return self.put(joint, ink, "Wedge", (sx, sy, sz), (x, y, z), rot, tone, mirror)

    def pl(self, joint, ink, pts, w, shape="Block", tone=1.0, mirror=False, over=0.1):
        """from point to point: w thick (a number, one for every length, or (wide, thick) pairs)"""
        P = [np.array(p, float) for p in pts]
        for k, (a, b) in enumerate(zip(P[:-1], P[1:])):
            q = w[k] if isinstance(w, (list,)) else w
            q = q if isinstance(q, tuple) else (q, q)
            d = b - a
            L = float(np.linalg.norm(d))
            x = d / L
            up = np.array([0, 0, 1.0]) if abs(x[2]) < 0.9 else np.array([0, 1.0, 0])
            z = up - x * (up @ x)
            z /= np.linalg.norm(z)
            y = np.cross(z, x)
            i, js = self.inks[ink], list(self.joints)
            self.put(joint, ink, shape, (L + over, q[0], q[1]), (a + b) / 2, (), tone, mirror)
            self.plain[-1]["R"] = np.stack([x, y, z], 1)
        return self

    def staves(self, joint, ink, cy, rz, ry, x, L, t, up=1, n=5, tones=(1,), mirror=False):
        """half a barrel lying along X, open below: n boards round it (L long, t thick, their middle at x); up -1: the lower half"""
        for i in range(n):
            a0, a1 = (math.radians(180 * k / n) for k in (i, i + 1))
            p, q = (np.array([up * ry * math.sin(a), rz * math.cos(a)]) for a in (a0, a1))
            m, d = (p + q) / 2, q - p
            w_ = float(np.linalg.norm(d))
            an = math.degrees(math.atan2(-d[0], d[1]))
            out = m / np.linalg.norm(m)
            self.pb(joint, ink, L, t, w_ + t * 0.3, x, cy + m[0] - out[0] * t / 2, m[1] - out[1] * t / 2, rot=[("x", an)], tone=tones[i % len(tones)], mirror=mirror)
        return self

    def halfends(self, joint, ink, cy, rz, ry, x, t, up=1, tone=1.0):
        """the two ends of such a half: three steps each"""
        for k0, k1, w_ in ((0.0, 0.44, 0.94), (0.42, 0.74, 0.8), (0.72, 0.93, 0.5)):
            self.pb(joint, ink, t, ry * (k1 - k0), 2 * rz * w_, x, cy + up * ry * (k0 + k1) / 2, 0, tone=tone, mirror=True)
        return self

    def spike(self, joint, ink, at, w, h, t, rot=(), tone=1.0, mirror=False):
        """a point: two wedges back to back (w wide, h high, t thick), standing on `at`"""
        for s in (1, -1):
            R = np.eye(3)
            for ax, d in rot:
                R = axis_turn({"x": (1, 0, 0), "y": (0, 1, 0), "z": (0, 0, 1)}[ax], d) @ R
            at_ = np.array(at, float) + R @ np.array([s * w / 4, h / 2, 0])
            self.pw(joint, ink, t, h, w / 2, *at_, rot=[("y", -90 * s)] + list(rot), tone=tone * (1.0 if s > 0 else 0.9), mirror=mirror)
        return self

    def finish(self):
        if getattr(self, "done", False):
            return self
        self.done = True
        rng = random.Random(self.id)
        for (jn, ink), g in self.g.items():
            v = np.array(g.v)
            soft = self.inks[ink]["kind"] in ("glow", "glass")
            out = []
            for q, t in zip(g.f, g.t):
                if isinstance(t, (tuple, list, np.ndarray)):
                    out.append(tuple(t))
                    continue
                n = normal(v[q])
                d = float(np.array([abs(n[0]), n[1], n[2] if n[2] > 0 else -0.62 * n[2]]) @ LIGHT)
                lit = (0.8 + 0.2 * d) if soft else (0.70 + 0.30 * d)
                out.append(max(0.0, (1.0 if t is None else t) * lit * (1 + rng.uniform(-0.035, 0.035))))
            g.t = out
        return self

    # ── how it stands `k` of the way open (0..1): a turn and a shift for every joint, or None: it's away
    def pose(self, k, has_loot=True):
        out = {}
        for j, at in self.joints.items():
            M, gone = np.eye(4), False
            for m in self.moves:
                if m["joint"] != j:
                    continue
                u = min(1.0, max(0.0, (k - m["t0"]) / max(1e-6, m["t1"] - m["t0"])))
                u = u * u * (3 - 2 * u)
                if u >= 1 and m["gone"]:
                    gone = True
                R = np.eye(3)
                if m["turn"]:
                    R = axis_turn(m["turn"][:3], m["turn"][3] * u)
                p = np.array(at)
                N = np.eye(4)
                N[:3, :3] = R
                N[:3, 3] = p - R @ p + np.array(m["shift"] or (0, 0, 0), float) * u
                M = N @ M
            out[j] = None if gone else M
        if not has_loot or k <= 0:
            out["loot"] = None
        return out

    def shapes(self, k=0.0, loot=True, slots=None):
        """for mk_paint"""
        P = self.pose(k, loot)
        out = []
        for (j, ink), g in self.g.items():
            M = P.get(j)
            if M is None:
                continue
            v = np.array(g.v) @ M[:3, :3].T + M[:3, 3]
            i = self.inks[ink]
            rgb = (slots or {}).get(i["slot"], i["rgb"])
            out.append((v, g.f, g.t, rgb, {"glow": "Neon", "metal": "Metal"}.get(i["kind"], "SmoothPlastic")))
        return out

    def tris(self):
        return sum(len(q) - 2 for g in self.g.values() for q in g.f)

    def bounds(self):
        v = np.concatenate([np.array(g.v) for (j, _), g in self.g.items() if j != "loot"])
        return v.min(0), v.max(0)


def axis_turn(axis, deg):
    a = np.array(axis, float)
    a /= np.linalg.norm(a)
    t = math.radians(deg)
    K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
    return np.eye(3) + math.sin(t) * K + (1 - math.cos(t)) * (K @ K)


# ── shapes ───────────────────────────────────────────────────────────────────
def B(sx, sy, sz, x=0, y=0, z=0, ch=0.04, top=None, rot=None):
    """a block with cut edges, its middle at x y z; rot: [(axis, degrees)]"""
    g = box(sx, sy, sz, ch, top)
    for ax, d in rot or ():
        g = g.rot(ax, d)
    return g.move(x, y, z)


def both(g):
    """itself and its mirror image across X"""
    return g + g.scale(-1, 1, 1)


def arc(cz, cy, rz, ry, a0, a1, n):
    """points (z, y) round an ellipse; 0 is +Z (the front), 90 the top"""
    return [(cz + rz * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def ext(prof, x0, x1, ch=0.0):
    """a convex outline (z, y) drawn out along X, its two ends' edges cut by ch"""
    P = [np.array(p, float) for p in prof]
    c = sum(P) / len(P)
    ring = lambda x, d: [[x, *(p + (c - p) / max(1e-6, np.linalg.norm(c - p)) * d)[::-1]] for p in P]
    rs = [ring(x0, ch), ring(x0 + ch, 0), ring(x1 - ch, 0), ring(x1, ch)] if ch else [ring(x0, 0), ring(x1, 0)]
    return loft(rs)


def shell(outer, inner, x0, x1):
    """a curved wall between two open lines of as many points (z, y), drawn out along X"""
    n = len(outer)
    V = []
    for x in (x0, x1):
        V += [[x, p[1], p[0]] for p in outer] + [[x, p[1], p[0]] for p in inner]
    F = []
    s = 2 * n
    for i in range(n - 1):
        F += [[i, i + 1, i + 1 + s, i + s], [n + i + 1, n + i, n + i + s, n + i + 1 + s], [i + 1, i, n + i, n + i + 1], [i + s, i + 1 + s, n + i + 1 + s, n + i + s]]
    F += [[0, s, n + s, n], [n - 1, 2 * n - 1, 2 * n - 1 + s, n - 1 + s]]
    return W.outward(Geo(V, F))


def strip(line, w, t, x=0.0, lift=0.0, ch=0.3):
    """a band w wide (along X) and t thick laid on the outside of a line (z, y); its two long edges bevelled"""
    P = [np.array(p, float) for p in line]
    c = sum(P) / len(P)
    rings = []
    for i, p in enumerate(P):
        d = P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]
        d /= max(1e-9, np.linalg.norm(d))
        n = np.array([-d[1], d[0]])
        if i > 0 and i < len(P) - 1:
            a, b = p - P[i - 1], P[i + 1] - p
            a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
            n = n / max(0.5, float(np.array([-a[1], a[0]]) @ n))
        if (p - c) @ n < 0:
            n = -n
        lo, hi = p + n * lift, p + n * (lift + t)
        e = w / 2
        rings.append([[x - e, lo[1], lo[0]], [x + e, lo[1], lo[0]], [x + e * (1 - ch), hi[1], hi[0]], [x - e * (1 - ch), hi[1], hi[0]]])
    return loft(rings)


def rivet(at, n=(0, 0, 1), r=0.08, h=0.05, k=6):
    """a nail's head, looking along n"""
    n = np.array(n, float)
    n /= np.linalg.norm(n)
    u = np.cross(n, [0, 1, 0]) if abs(n[1]) < 0.9 else np.cross(n, [1, 0, 0])
    u /= np.linalg.norm(u)
    w = np.cross(n, u)
    at = np.array(at, float)
    ring = lambda q, e: [list(at + (u * math.cos(2 * math.pi * i / k) + w * math.sin(2 * math.pi * i / k)) * q + n * e) for i in range(k)]
    return loft([ring(r, -0.02), ring(r * 0.6, h)], cap0=False)


def ring_handle(x, y, z, r, t, side=1, tilt=12):
    """a ring hanging on a chest's side (side: +1 right, -1 left)"""
    return hoop(r, t, t, n=12, axis="x").rot("z", -tilt * side, (0, r, 0)).move(x, y - r, z)


def face(outline, z, t=0.06, bevel=0.03, back=0.0):
    """a plate on the front: outline (x, y), standing t out from z"""
    g = W.relief([(p[1], -p[0]) for p in outline], [(q[0], q[1], t) for q in W.inset([(p[1], -p[0]) for p in outline], bevel)],
                 [(i, (i + 1) % len(outline)) for i in range(len(outline))], rim=t * 0.35, two=False, base=-0.02)
    # (relief stands up along +X, over (y, z): turned to look to +Z, with x where -z was)
    return Geo([[-p[2], p[1], p[0] + z] for p in g.v], g.f, g.t).copy()


def keyhole(x, y, z, k=1.0):
    return lathe([(-0.02, 0.075 * k), (0.02, 0.07 * k)], 8).rot("x", 90).move(x, y + 0.04 * k, z) + B(0.07 * k, 0.17 * k, 0.04, x, y - 0.07 * k, z, 0.0, top=(0.5, 1))


def coin(r=0.17, t=0.05, n=9):
    return lathe([(-t / 2, r * 0.94), (-t / 2 + t * 0.25, r), (t / 2 - t * 0.25, r), (t / 2, r * 0.9)], n)


def heap(c, w, d, y, h=0.5, seed=2, gems=4, coins=16):
    """what a chest holds, seen while it opens: a mound of coins with stones in it"""
    rng = random.Random(seed)
    if "gold" not in c.inks:
        c.ink("gold", (236, 184, 70), "metal")
    if "jewel" not in c.inks:
        c.ink("jewel", (110, 180, 255), "", slot="gem")
    c.joint("loot", (0, y, 0))
    nx, nz = 6, 4
    H = lambda x, z: y + h * max(0.12, (1 - (2 * x / w) ** 2 * 0.8) * (1 - (2 * z / d) ** 2 * 0.75))
    V, F = [], []
    for i in range(nx + 1):
        for j in range(nz + 1):
            x, z = -w / 2 + w * i / nx, -d / 2 + d * j / nz
            V.append([x, H(x, z) + (rng.uniform(-0.06, 0.06) if 0 < i < nx and 0 < j < nz else 0), z])
    for i in range(nx):
        for j in range(nz):
            a = i * (nz + 1) + j
            q = [a, a + 1, a + nz + 2, a + nz + 1]
            F += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]] if (i + j) % 2 else [[q[0], q[1], q[3]], [q[1], q[2], q[3]]]
    g = Geo(V, F)
    if normal(np.array(g.v)[g.f[0]])[1] < 0:
        g.f = [q[::-1] for q in g.f]
    c.add("loot", "gold", g.paint(lambda p, n, t: rng.uniform(0.62, 0.86)))
    for _ in range(coins):
        x, z = rng.uniform(-w * 0.44, w * 0.44), rng.uniform(-d * 0.42, d * 0.42)
        c.add("loot", "gold", coin(rng.uniform(0.15, 0.2)).rot("x", rng.uniform(-46, 46)).rot("z", rng.uniform(-46, 46)).move(x, H(x, z) + 0.05, z), tone=rng.uniform(1.0, 1.25))
    for i in range(gems):
        x, z = rng.uniform(-w * 0.36, w * 0.36), rng.uniform(-d * 0.3, d * 0.34)
        s = rng.uniform(0.8, 1.2)
        c.add("loot", "jewel", gem(0.26 * s, 0.4 * s, n=6, low=0.4).rot("z", rng.uniform(-50, 50)).rot("x", rng.uniform(-40, 40)).move(x, H(x, z) + 0.12, z))


def planks(n, lo, hi, gap=0.03):
    """n boards between lo and hi -> [(middle, width)]"""
    w = (hi - lo - gap * (n - 1)) / n
    return [(lo + w / 2 + i * (w + gap), w) for i in range(n)]


def walls(w, d, y0, y1, t=0.16, ch=0.03):
    """four boards round a hollow (w, d: outside)"""
    m, s = (y0 + y1) / 2, y1 - y0
    return B(w, s, t, 0, m, d / 2 - t / 2, ch) + B(w, s, t, 0, m, t / 2 - d / 2, ch) + both(B(t, s, d - 2 * t + 0.02, w / 2 - t / 2, m, 0, 0))


def inside(c, w, d, y0, y1, t=0.05, ink="dark", floor=None):
    """the lining you see when it stands open: four walls and a floor (w, d: the hollow's size)"""
    if ink not in c.inks:
        c.ink(ink, (44, 32, 28))
    f = floor if floor is not None else y0
    c.add("base", ink, B(w, 0.06, d, 0, f, 0, 0))
    c.add("base", ink, B(w, y1 - f, t, 0, (f + y1) / 2, -d / 2 - t / 2, 0) + B(w, y1 - f, t, 0, (f + y1) / 2, d / 2 + t / 2, 0) + both(B(t, y1 - f, d, w / 2 + t / 2, (f + y1) / 2, 0, 0)))


# ── pictures ─────────────────────────────────────────────────────────────────
def picture(shapes, px, scale, at, az=-28, el=16, floor=True, bg=(46, 50, 60)):
    import mk_paint as MP
    from wk_quick import view

    s = list(shapes)
    if floor:
        n = 9
        V = [[-n, 0, -n], [n, 0, -n], [n, 0, n], [-n, 0, n]]
        s.append((np.array(V, float) - np.array([0, 0.01, 0]), [[0, 3, 2, 1]], None, (74, 78, 88), "SmoothPlastic"))
    return MP.paint(s, px[0], px[1], scale, at, view(az, el), bg=bg)
