"""
THE KETTLEKIN (BitLeveling, the lava arc: docs/LAVA_ARC.md): twelve kinds, two guardians, two bosses, all this
game's own. Two sorts of them, and each says so by what it is made of:
    what the mountain made     poured slag and crust over a fire: thick, dripping, never cut
    what Lowharbor left        the Deepwrights' own: dark cloth, green copper, colored glass, a drum's skin
Packed by mk_lava.py into packs of their own (not a mk_fam_*.py: the big pack must not take these in).

A fire is never one flat orange: `seam` is a wide dark-red strip with a yellow one on it, `core` a red lump with a
white-hot heart. Joints the game turns by itself are client/LavaAnim's: PlateR/L, Ball, KickR/L, Lid, Drum, Chain,
Rack, Blow, Rib1..4R/L, Heart, ChimR/L.
"""
from mk_fam_royal import *  # noqa: F401,F403
from mk_fam_royal import A, G, B, X, W, K, math, np, UP, both, person
import random

import mk_kinds as mk

DESIGNS = {}
C = dict(crust=(66, 60, 68), crust2=(96, 86, 88), char=(42, 38, 46), ash=(158, 148, 142), hot=(255, 238, 178), flame2=(255, 206, 92), flame=(255, 138, 44), ember=(196, 58, 28), dark=(26, 22, 30),
         copper=(202, 124, 72), copper2=(134, 80, 54), verd=(92, 160, 144), verd2=(58, 110, 104), cloth=(48, 84, 94), cloth2=(214, 192, 150), cloth3=(30, 56, 66), bone=(232, 220, 194), under=(52, 46, 54), skin2=(74, 66, 72),
         edge=(176, 166, 186), glassy=(72, 62, 90), pane1=(240, 164, 62), pane2=(70, 170, 164), pane3=(156, 74, 118), pane4=(226, 214, 182), rope=(168, 138, 92), weed=(70, 116, 88), coral=(206, 104, 84))
GLOW = {"eye", "glow", "flame", "flame2", "hot", "ember"}
sn, cs = lambda d: math.sin(math.radians(d)), lambda d: math.cos(math.radians(d))


def design(i):
    def put(fn):
        DESIGNS[i] = fn
        return fn

    return put


def new(k, **o):
    m = mk.new(k, **{**C, **o})
    m.glow = set(GLOW)
    m.solid |= {"copper", "copper2"}
    return m


def someone(k, **o):
    k = dict(k)
    k["boss"] = k.get("boss") or {"kind": k["id"]}
    if not isinstance(k["boss"], dict):
        k["boss"] = {"kind": k["id"]}
    m = person(k, **{**C, **o})
    m.glow = set(GLOW)
    m.solid |= {"copper", "copper2"}
    return m


def seam(pts, w=0.10, out=(0, 0, -1), n=4):
    """a crack with fire in it: red and wide, yellow and narrow on top of it"""
    P = [A(p) for p in pts]
    o = unit(A(out))
    q = [w * (0.35 if i in (0, len(P) - 1) else 1.0) for i in range(len(P))]
    return limb("ember", P, q, n=n, sq=0, box=0) + limb("flame2", [p + o * w * 0.62 for p in P], [x * 0.52 for x in q], n=n, sq=0, box=0)


def core(c, r, box=0.4):
    """a hot lump: red, and white where it is hottest"""
    c = A(c)
    r = A(r if isinstance(r, (tuple, list, np.ndarray)) else (r, r, r))
    return blob("flame", c, r, seg=(5, 9), box=box) + blob("hot", c - A((0, 0, r[2] * 0.42)), r * 0.66, seg=(4, 8), box=0)


def fire_(c, h=0.8, w=0.35, n=3, lean=(0, 0, 0.2), seed=1):
    return X.fire(A(c), h, w, n, lean, "flame", "flame2", seed)


def pour(slot, c, rx, ry, rz, drips=7, L=0.5, w=0.13, seed=1, a0=0, a1=360, jag=0.05, tone=1.0, box=1.0, k=2.8):
    """one thick pour of slag: a flat heavy round, its rim run down in drips"""
    rng = random.Random(seed)
    c = A(c)
    g = blob(slot, c, (rx, ry, rz), seg=(5, 11), k=k, jag=jag, seed=seed, tone=tone, box=box)
    for i in range(drips):
        a = a0 + (a1 - a0) * (i + 0.5 * rng.random()) / drips
        d = A((sn(a), 0, -cs(a)))
        p = c + A((d[0] * rx * 0.88, ry * 0.05, d[2] * rz * 0.88))
        q = L * (0.45 + 0.75 * rng.random())
        e = p + d * 0.10 + A((0, -q, 0))
        g = g + limb(slot, [p + d * 0.02 + A((0, ry * 0.35, 0)), p + d * 0.10 - A((0, q * 0.45, 0)), e], [w * 1.5, w * 1.05, w * 1.25], n=5, sq=0, mid=0, cap=(0, 0.45), tone=tone * 0.97, box=0)
    return g


def hotface(m, J, c, w, h, eyes_=True, teeth_=5, brow=0.5, d=0.18):
    """a slag face: two fires under one heavy brow, a mouth like a torn seam"""
    c = A(c)
    m.add(J, hull("dark", [c + A((s * w * a, y, z)) for s in (1, -1) for a, y, z in ((0.50, -h * 0.20, -d * 0.2), (0.44, -h * 0.52, -d * 0.2), (0.50, -h * 0.20, d), (0.44, -h * 0.52, d), (0.10, -h * 0.60, -d * 0.3), (0.10, -h * 0.60, d))], box=0))
    m.add(J, hull("flame", [c + A((s * w * a, y, z - d * 0.35)) for s in (1, -1) for a, y, z in ((0.42, -h * 0.25, 0), (0.36, -h * 0.46, 0), (0.42, -h * 0.25, 0.12), (0.36, -h * 0.46, 0.12), (0.06, -h * 0.54, -0.02), (0.06, -h * 0.54, 0.12))], box=0.2))
    for i in range(teeth_):
        x = (i / max(1, teeth_ - 1) - 0.5) * w * 0.78
        m.add(J, spike("crust2", c + A((x, -h * 0.17, -d * 0.55)), c + A((x * 0.95, -h * (0.36 if i % 2 else 0.44), -d * 0.75)), w * 0.075, n=4, box=0))
    if eyes_:
        for s in (1, -1):
            e = c + A((s * w * 0.27, h * 0.14, -d * 0.5))
            m.add(J, blob("dark", e + A((0, 0, d * 0.35)), (w * 0.17, h * 0.16, d * 0.7), seg=(4, 7), box=0) + hull("eye", [e + A((x * w, y * h, z)) for x, y, z in ((s * -0.10, -0.06, -d * 0.4), (s * 0.11, 0.02, -d * 0.4), (s * 0.09, 0.09, -d * 0.35), (s * -0.09, 0.03, -d * 0.4), (0, 0, 0.1), (0, -0.09, -d * 0.35))], box=0.4))
            m.add(J, block("crust2", e + A((-s * w * 0.01, h * 0.15, -d * 0.45)), (w * 0.36, h * 0.15, d * 1.2), 0.05, euler(z=-s * 16, x=8), box=0.3))
    return m


# ── a Slagling ───────────────────────────────────────────────────────────────
@design("kk_slagling")
def _(k):
    """one ladle's worth: a lump that cooled with its mouth open, two stub arms, two feet, a lit chimney on top"""
    m = new(k)
    m.joint("Torso", None, (0, 0.80, 0))
    T = lambda g, **o: m.add("Torso", g, **o)  # noqa: E731
    T(blob("crust", (0, 1.02, 0), (0.78, 0.62, 0.70), seg=(6, 10), k=2.6, jag=0.06, seed=3, box=1.0))
    T(seam([(-0.72, 0.92, -0.22), (-0.42, 0.66, -0.58), (0.0, 0.60, -0.70), (0.45, 0.70, -0.56), (0.74, 0.98, -0.18)], 0.075))
    m.joint("Head", "Torso", (0, 1.30, 0.20))
    m.add("Head", pour("crust2", (0, 1.66, 0.02), 0.80, 0.42, 0.74, 9, 0.62, 0.12, seed=5, a0=40, a1=320))
    m.add("Head", pour("crust", (0.05, 2.02, 0.06), 0.48, 0.24, 0.46, 6, 0.36, 0.10, seed=8))
    hotface(m, "Head", (0, 1.52, -0.66), 1.05, 0.82, teeth_=5)
    m.add("Head", lathe("crust", [(2.10, 0.24), (2.44, 0.17), (2.52, 0.20), (2.56, 0.12)], n=7, at=(0.06, 0, 0.08), box=0.5) + blob("flame", (0.06, 2.55, 0.08), (0.13, 0.08, 0.13), seg=(3, 6), box=0) + fire_((0.06, 2.56, 0.08), 0.62, 0.17, 3))
    s0 = A((0.74, 1.12, -0.05))
    m.jpair("Arm", "Torso", s0)
    m.pair("Arm", limb("crust", [s0, s0 + A((0.34, -0.24, -0.14)), s0 + A((0.36, -0.52, -0.40))], [0.20, 0.19, 0.17], n=6, box=0.7) + blob("crust2", s0 + A((0.36, -0.62, -0.50)), (0.25, 0.22, 0.24), seg=(4, 7), jag=0.1, seed=2, box=0.5)
           + teeth("ash", [s0 + A((0.22, -0.72, -0.64)), s0 + A((0.52, -0.72, -0.62))], (0, -0.5, -1), 0.20, 0.07, 3))
    m.jpair("Leg", None, (0.34, 0.62, 0.02))
    m.pair("Leg", limb("crust", [(0.34, 0.66, 0.02), (0.38, 0.22, 0.0)], [0.25, 0.22], n=6, box=0.7) + blob("crust2", (0.40, 0.14, -0.12), (0.30, 0.17, 0.40), seg=(4, 8), flat=-0.8, k=3, box=0.6))
    return m


# ── a Crustback ──────────────────────────────────────────────────────────────
@design("kk_crustback")
def _(k):
    """a crab that wears a cooled pour: thick plates that ride open on the fire under them when it has struck
    (PlateR, PlateL), one claw a shield, one a hammer"""
    m = new(k, claw=(150, 134, 128))
    b = A((0, 1.12, 0))
    m.joint("Body", None, b)
    Bd = lambda g, **o: m.add("Body", g, **o)  # noqa: E731
    Bd(blob("crust", b, (1.42, 0.50, 1.12), seg=(6, 12), k=2.6, flat=-0.4, jag=0.03))
    # what is soft in it: a low hot dome, and a white heart
    Bd(blob("ember", b + A((0, 0.28, 0.08)), (1.34, 0.66, 1.06), seg=(5, 11), box=0.4) + blob("flame", b + A((0, 0.42, 0.08)), (1.16, 0.62, 0.92), seg=(5, 10), box=0) + blob("hot", b + A((0, 0.55, 0.05)), (0.50, 0.42, 0.42), seg=(4, 8), box=0))
    # the shell, in two halves that open: three heavy plates each, a spine of knobs
    for s, S in ((1, "R"), (-1, "L")):
        J = "Plate" + S
        m.joint(J, "Body", b + A((s * 1.18, 0.20, 0.10)))
        g = G()
        for i, (x, y, z, rx, ry, rz, t) in enumerate(((0.70, 0.62, -0.66, 0.60, 0.32, 0.40, -20), (0.76, 0.76, 0.14, 0.66, 0.38, 0.36, 2), (0.66, 0.56, 0.90, 0.56, 0.30, 0.34, 24))):
            R = euler(x=t, z=-24)
            c = b + A((x, y, z))
            g = g + blob("crust2", c, (rx, ry, rz), seg=(5, 9), k=3.4, jag=0.06, seed=i + 3, R=R, box=0.9)
            g = g + blob("ash" if i == 1 else "crust2", c + R @ A((0.10, ry * 0.66, 0)), (rx * 0.62, ry * 0.55, rz * 0.62), seg=(4, 8), k=3.0, jag=0.08, seed=i + 7, R=R, box=0.3)
            g = g + spike("ash", c + R @ A((0.16, ry * 0.9, 0)), c + R @ A((0.34, ry * 0.9 + 0.36 - 0.06 * i, 0.06)), 0.15, n=5, box=0.2)
        for a in (40, 75, 110, 145):  # (drips over its rim)
            p = b + A((sn(a) * 1.30, 0.40, -cs(a) * 1.02))
            g = g + limb("crust", [p, p + A((sn(a) * 0.10, -0.26, -cs(a) * 0.08)), p + A((sn(a) * 0.12, -0.52 - 0.1 * (a % 3), -cs(a) * 0.1))], [0.17, 0.12, 0.13], n=5, sq=0, box=0)
        m.add(J, g if s > 0 else g.mirror())
    # the face: two fires on short stalks, a row of small teeth over a lit mouth
    for s in (1, -1):
        p = b + A((s * 0.42, 0.22, -0.98))
        Bd(limb("crust", [p, p + A((s * 0.08, 0.42, -0.20))], [0.14, 0.12], n=6, box=0.4) + blob("eye", p + A((s * 0.09, 0.52, -0.26)), (0.17, 0.17, 0.15), seg=(4, 8), box=0.5) + block("crust2", p + A((s * 0.09, 0.68, -0.26)), (0.42, 0.13, 0.36), 0.04, euler(z=-s * 14), box=0.2))
    Bd(hull("flame", [b + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.40, 0.02, -1.08), (0.30, -0.16, -1.08), (0.40, 0.02, -0.9), (0.30, -0.16, -0.9))], box=0) + teeth("claw", [b + A((-0.36, 0.05, -1.12)), b + A((0.36, 0.05, -1.12))], (0, -1, -0.1), 0.24, 0.10, 6))
    # the claws
    s0 = b + A((1.05, 0.02, -0.70))
    m.jpair("Arm", "Body", s0)
    e, h_ = s0 + A((0.62, 0.22, -0.22)), s0 + A((0.40, 0.50, -0.82))
    arm = limb("crust", [s0, e], [0.24, 0.27], n=6) + limb("crust", [e, h_], [0.26, 0.24], n=6, box=0.4) + blob("crust2", e, (0.32, 0.30, 0.30), seg=(4, 7), jag=0.08, box=0.2)
    pc = h_ + A((-0.08, 0.14, -0.50))
    ham = blob("crust2", pc, (0.52, 0.60, 0.66), seg=(5, 9), k=3.2, jag=0.05, seed=4) + blob("crust", pc + A((0, 0.10, -0.62)), (0.58, 0.64, 0.34), seg=(5, 9), k=4, jag=0.05, seed=6)
    ham = ham + seam([pc + A((0.50, 0.30, -0.36)), pc + A((0.55, 0.0, -0.40)), pc + A((0.46, -0.34, -0.36))], 0.07, (1, 0, 0)) + horn("claw", [pc + A((0.05, -0.50, -0.30)), pc + A((0.05, -0.80, -0.80)), pc + A((0.0, -0.62, -1.15))], 0.20, 0.03, n=6, mid=1)
    m.add("ArmR", arm + ham)
    sh = plate("crust2", [(-0.62, -0.85), (0.50, -0.95), (0.86, -0.20), (0.74, 0.62), (0.0, 1.05), (-0.70, 0.62)], pc + A((-0.10, 0.10, -0.30)), unit(A((1, 0, 0.35))), UP, 0.14, 0.08, edge="crust", edge_w=0.14, crown=0.16, box=1.0)
    sh = sh + seam([pc + A((-0.42, 0.62, -0.52)), pc + A((0.02, 0.22, -0.62)), pc + A((-0.12, -0.18, -0.60)), pc + A((0.30, -0.62, -0.44))], 0.06) + horn("claw", [pc + A((0.0, -0.60, -0.40)), pc + A((0.0, -0.85, -0.85)), pc + A((-0.05, -0.62, -1.15))], 0.18, 0.03, n=6, mid=1)
    m.add("ArmL", (arm + sh).mirror())
    for i in range(3):
        at = b + A((1.12, -0.16, -0.22 + 0.44 * i))
        fz = at[2] + (-0.55, 0.12, 0.80)[i]
        B.bug_leg(m, "Leg*%d" % (i + 1), "Body", at, None, at + A((0.78, 0.62, (fz - at[2]) * 0.4)), A((2.62, 0, fz)), r=0.17, slot="crust", tip="claw", joint2="crust2")
    m.F.update(body=b, headc=b + A((0, 0.4, -0.9)), headr=0.4)
    return m


# ── a Candlewing ─────────────────────────────────────────────────────────────
@design("kk_candlewing")
def _(k):
    """a moth of wax and burned paper: the tail is a candle, and it is lit"""
    from mk_fam_kin2 import moth

    f = [(0, 0.16), (0.55, 0.70), (1.35, 1.18), (1.75, 1.06), (1.95, 1.34), (2.30, 1.02), (2.12, 0.74), (2.42, 0.44), (1.90, 0.22), (1.98, -0.14), (1.35, -0.10), (0.95, -0.40), (0, -0.20)]
    h = [(0, 0.10), (0.85, 0.05), (1.38, -0.30), (1.18, -0.55), (1.45, -0.92), (0.98, -0.95), (0.86, -1.36), (0.52, -0.98), (0.25, -0.80), (0, -0.30)]
    m = moth(k, f, h, ks=1.06, kh=1.05, fur=0.9, ant=0.9, tilt=16, marks=False)
    m.slots.update({**C, "wing": (112, 78, 62), "wing2": (206, 172, 118), "fur": (230, 210, 170), "dark": (44, 32, 34)})
    m.glow = set(GLOW)
    w, U, V, N = m.F["w"], m.F["U"], m.F["V"], m.F["N"]
    # the burned rim still glows, and a hole in each wing is edged with it
    for pts, ks, off in ((f, 1.06, A((0, 0, 0))), (h, 1.05, A((0, -0.05, 0.22)))):
        P = [w + off + U * x * ks + V * y * ks for x, y in pts]
        rim = P[2:11] if pts is f else P[2:8]
        for sg in (1, -1):
            m.pair("Wing", limb("ember", [p + N * 0.015 * sg for p in rim], [0.052] * len(rim), n=4, sq=0, box=0) + limb("flame2", [p + N * 0.045 * sg for p in rim], [0.030] * len(rim), n=4, sq=0, box=0))
    for x, y, r in ((1.42, 0.62, 0.26), (0.92, 0.30, 0.13), (0.86, -0.52, 0.20)):
        c = w + U * x + V * y + (A((0, -0.05, 0.22)) if y < 0 else 0)
        for sg in (1, -1):
            ring_ = [(math.cos(j * math.pi / 4) * r * (1 + 0.16 * (j % 2)), math.sin(j * math.pi / 4) * r) for j in range(8)]
            m.pair("Wing", plate("ember", ring_, c + N * 0.026 * sg, U, V, 0.008, 0, box=0) + plate("flame2", [(x_ * 0.80, y_ * 0.80) for x_, y_ in ring_], c + N * 0.034 * sg, U, V, 0.008, 0, box=0) + plate("dark", [(x_ * 0.60, y_ * 0.60) for x_, y_ in ring_], c + N * 0.042 * sg, U, V, 0.008, 0, box=0))
    # the candle: a fat stub of wax bent up behind it, run down its sides, and the flame
    t = m.joints["Tail2"]["at"]
    q = [t + A((0, 0.02, 0.05)), t + A((0, -0.10, 0.48)), t + A((0, 0.12, 0.90)), t + A((0, 0.62, 1.12))]
    m.add("Tail2", limb("fur", q, [0.27, 0.32, 0.31, 0.29], n=9, sq=0, cap=(0.4, 0.1), mid=1))
    for a in range(0, 360, 60):
        p = q[3] + A((sn(a) * 0.27, -0.02, cs(a) * 0.27))
        m.add("Tail2", limb("fur", [p, p + A((sn(a) * 0.05, -0.18, cs(a) * 0.05)), p + A((sn(a) * 0.04, -0.34 - 0.12 * ((a // 60) % 3), cs(a) * 0.04 - 0.08))], [0.09, 0.07, 0.085], n=5, sq=0, box=0))
    m.add("Tail2", limb("dark", [q[3], q[3] + A((0, 0.24, 0.02))], [0.035, 0.03], n=4, box=0) + blob("flame", q[3] + A((0, 0.03, 0)), (0.20, 0.05, 0.20), seg=(3, 8), box=0) + fire_(q[3] + A((0, 0.10, 0)), 0.95, 0.24, 4, lean=(0, 0, 0.15)))
    return m


# ── a Tumbler ────────────────────────────────────────────────────────────────
@design("kk_tumbler")
def _(k):
    """a soot imp on top of a boulder half again its own size, running to keep it rolling"""
    m = new(k, skin=(70, 54, 58), skin2=(106, 82, 78))
    R0 = 1.22
    m.joint("Torso", None, (0, 2.42, 0.02))
    m.joint("Ball", None, (0, R0, 0))
    c = A((0, R0, 0))
    g = blob("crust2", c, (R0 * 0.97, R0 * 0.97, R0 * 0.97), seg=(7, 11), k=2.2, jag=0.07, seed=11)
    rng = random.Random(5)
    for i in range(7):  # (its cracks: great arcs that fork)
        n = unit(A((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))))
        u = unit(np.cross(n, (0.3, 1, 0.2)))
        v = np.cross(n, u)
        a0 = rng.uniform(0, 360)
        P = [c + (u * cs(a0 + 24 * j) + v * sn(a0 + 24 * j) + n * 0.22 * ((j % 2) * 2 - 1)) * R0 * 0.985 for j in range(5)]
        for a, b in zip(P, P[1:]):
            g = g + seam([a, (a + b) / 2 + unit((a + b) / 2 - c) * 0.05, b], 0.075, (a + b) / 2 - c)
    for i in range(9):
        n = unit(A((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))))
        g = g + blob("crust", c + n * R0 * 0.86, (0.44, 0.36, 0.40), seg=(4, 7), k=3.4, jag=0.1, seed=20 + i, box=0.3)
    m.add("Ball", g)
    # the imp: a pot belly, long arms out for balance, short legs that never stop
    T = lambda g, **o: m.add("Torso", g, **o)  # noqa: E731
    T(limb("skin", [(0, 2.52, 0.10), (0, 2.86, 0.02), (0, 3.30, 0.02), (0, 3.52, 0.0)], [(0.36, 0.33), (0.44, 0.44), (0.36, 0.32), (0.22, 0.20)], n=9, mid=1) + blob("skin2", (0, 2.86, -0.20), (0.30, 0.32, 0.28), seg=(4, 8), box=0))
    T(cloth("cloth", [A((x, 2.62, -0.40 + 0.3 * abs(x))) for x in (-0.34, 0, 0.34)], 0.55, 0.12, 0.5, rows=2) + band("rope", (0, 2.66, 0.04), 0.42, 0.40, 0.12, 0.05, n=9, box=0), gear=True)
    hd = A((0, 3.56, -0.02))
    m.joint("Head", "Torso", hd)
    h = hd + A((0, 0.36, -0.08))
    H = lambda g, **o: m.add("Head", g, **o)  # noqa: E731
    H(blob("skin", h, (0.56, 0.44, 0.48), seg=(6, 10), k=2.4) + blob("skin", h + A((0, -0.22, -0.12)), (0.46, 0.24, 0.40), seg=(4, 8), box=0.2))
    H(hull("flame", [h + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.40, -0.10, -0.40), (0.30, -0.28, -0.42), (0.38, -0.10, -0.26), (0.06, -0.34, -0.52), (0.06, -0.14, -0.54))], box=0.2) + teeth("bone", [h + A((-0.36, -0.10, -0.46)), h + A((0, -0.14, -0.57)), h + A((0.36, -0.10, -0.46))], (0, -1, -0.05), 0.15, 0.07, 8))
    for s in (1, -1):
        H(blob("dark", h + A((s * 0.22, 0.12, -0.40)), (0.17, 0.15, 0.12), seg=(4, 7), box=0) + blob("eye", h + A((s * 0.21, 0.11, -0.47)), (0.10, 0.09, 0.08), seg=(4, 7), box=0.4))
        H(horn("bone", [h + A((s * 0.36, 0.24, 0.04)), h + A((s * 0.62, 0.52, 0.06)), h + A((s * 0.60, 0.92, -0.10))], 0.12, 0.02, n=6, mid=1))
    H(fire_(h + A((0, 0.34, 0.10)), 0.80, 0.24, 5, lean=(0, 0, 0.5)))
    s0 = A((0.34, 3.34, 0.02))
    m.jpair("Arm", "Torso", s0)
    m.pair("Arm", limb("skin", [s0, s0 + A((0.52, 0.02, 0.10)), s0 + A((1.02, 0.30, -0.12))], [0.14, 0.12, 0.10], n=6, box=0.8) + blob("skin2", s0 + A((1.12, 0.36, -0.16)), (0.17, 0.15, 0.16), seg=(4, 7), box=0.4) + teeth("dark", [s0 + A((1.12, 0.46, -0.30)), s0 + A((1.26, 0.30, -0.22))], (0.8, 0.5, -0.3), 0.20, 0.06, 3))
    p = A((0.24, 2.62, 0.0))
    m.jpair("Kick", "Torso", p)
    m.pair("Kick", limb("skin", [p, p + A((0.14, -0.10, -0.26)), p + A((0.10, -0.32, -0.04))], [0.17, 0.14, 0.10], n=6, box=0.6) + blob("skin2", p + A((0.11, -0.36, -0.12)), (0.14, 0.09, 0.24), seg=(4, 7), box=0.4))
    m.F.update(headc=h, headr=0.5)
    return m


# ── a Pane Knight ────────────────────────────────────────────────────────────
@design("kk_paneknight")
def _(k):
    """a suit of black volcano glass, cut, not forged, with the lamp still on inside; a church window for a shield"""
    m = someone(k, hip=2.92, knee=1.56, sh=(1.02, 4.62, 0.02), el=(1.40, 3.66, 0.02), wr=(1.34, 2.88, -0.50), neck=4.86, head=5.46, hr=0.42, st=0.46, chest=(0.70, 0.48), waist=(0.44, 0.34), thigh=0.30, flesh="inner", hand="glassy", inner=(190, 84, 40))
    F = m.F
    T = lambda g, **o: m.add("Torso", g, gear=True, **o)  # noqa: E731

    def cut(slot, pts, lit="edge", **o):
        """a flake of glass: its facets, and one bright chipped edge"""
        return hull(slot, [A(p) for p in pts], **o)

    h = F["hipy"]
    for s in (1, -1):  # (the breast: two great flakes that meet on a ridge, two under them, a gap that glows)
        T(cut("glassy", [(s * x, y, z) for x, y, z in ((0.05, h + 1.90, -0.52), (0.05, h + 1.02, -0.80), (0.92, h + 1.78, -0.30), (0.86, h + 1.10, -0.46), (0.30, h + 0.86, -0.60), (0.98, h + 1.60, 0.10), (0.50, h + 1.98, 0.10), (0.10, h + 1.6, -0.2))], box=0.9))
        T(cut("glassy", [(s * x, y, z) for x, y, z in ((0.05, h + 0.92, -0.62), (0.05, h + 0.42, -0.56), (0.62, h + 0.80, -0.34), (0.50, h + 0.30, -0.36), (0.60, h + 0.62, 0.20), (0.1, h + 0.6, -0.2))], tone=0.9, box=0.6))
        T(cut("glassy", [(s * x, y, z) for x, y, z in ((0.08, h + 1.96, 0.30), (0.08, h + 0.60, 0.44), (0.94, h + 1.72, 0.22), (0.62, h + 0.70, 0.26), (0.2, h + 1.3, 0.62), (0.4, h + 1.3, 0.1))], tone=0.95, box=0.7))
        T(cut("edge", [(s * x, y, z) for x, y, z in ((0.04, h + 1.88, -0.55), (0.04, h + 1.02, -0.84), (0.13, h + 1.02, -0.80), (0.13, h + 1.86, -0.52))], box=0))
        # shoulders: a stack of flakes like roof slates, the top one long and sharp
        for i in range(3):
            c = A((s * (1.02 + 0.13 * i), h + 1.92 - 0.24 * i, 0.02))
            T(cut("glassy" if i else "edge", [c + A((s * x, y, z)) for x, y, z in ((-0.40, 0.14, -0.40), (-0.40, 0.14, 0.40), (0.34, -0.10, -0.36), (0.34, -0.10, 0.36), (0.62 + (0.42 if i == 0 else 0), 0.10 + (0.34 if i == 0 else 0), 0.0), (0.0, 0.26, 0.0), (0.0, -0.10, 0.0))], tone=1.0 - 0.06 * i, box=0.5))
        # a skirt of long splinters
    for i in range(10):
        a = 18 + 36 * i
        p = A((sn(a) * 0.52, h + 0.26, -cs(a) * 0.42))
        d = A((sn(a), 0, -cs(a)))
        T(cut("glassy", [p + A((cs(a) * u, y, sn(a) * u)) + d * o for u, y, o in ((-0.20, 0.12, 0), (0.20, 0.12, 0), (-0.22, -0.40, 0.18), (0.22, -0.40, 0.18), (0.0, -1.06 - 0.22 * (i % 2), 0.26), (0, -0.3, 0.30))], tone=1.0 if i % 2 else 0.88, box=0.35))
    # arms and legs: long flakes strapped over a light
    el, wr, sh = F["el"], F["wr"], F["sh"]
    m.pair("Arm", limb("glassy", [lerp(sh, el, 0.20), lerp(sh, el, 0.86)], [0.31, 0.24], n=5, sq=0, box=0.8) + spike("edge", el + A((0.06, 0.05, 0.12)), el + A((0.34, 0.34, 0.44)), 0.15, n=4, flat=0.6, box=0.2), gear=True)
    m.pair("Fore", limb("glassy", [lerp(el, wr, 0.10), lerp(el, wr, 0.92)], [0.32, 0.22], n=5, sq=0, box=0.8), gear=True)
    kn, an, st = F["knee"], F["ankle"], F["stance"]
    m.pair("Leg", limb("glassy", [(st, h - 0.22, -0.02), kn + A((0, 0.24, 0))], [0.38, 0.27], n=5, sq=0, box=0.8), gear=True)
    m.pair("Shin", limb("glassy", [kn - A((0, 0.16, 0)), an + A((0, 0.05, 0))], [0.33, 0.20], n=5, sq=0, box=0.8) + cut("edge", [kn + A(p) for p in ((0, 0.42, -0.24), (0.22, 0.02, -0.20), (-0.22, 0.02, -0.20), (0, -0.30, -0.26), (0, 0.04, -0.46))], box=0.3)
           + cut("glassy", [A((float(an[0]) + x, y, z)) for x, y, z in ((-0.20, 0, 0.30), (0.20, 0, 0.30), (-0.22, 0, -0.28), (0.22, 0, -0.28), (0, 0, -0.92), (0.16, 0.34, 0.20), (-0.16, 0.34, 0.20), (0, 0.38, -0.10))], box=0.7), gear=True)
    # the helm: a cut lantern with a crest like a broken pane
    c = F["headc"] + A((0, 0.06, 0))
    H = lambda g, **o: m.add("Head", g, gear=True, **o)  # noqa: E731
    H(blob("glow", c + A((0, -0.05, -0.06)), (0.32, 0.38, 0.34), seg=(4, 7), box=0.4))
    for s in (1, -1):
        H(cut("glassy", [c + A((s * x, y, z)) for x, y, z in ((0.06, 0.56, -0.44), (0.06, 0.12, -0.62), (0.50, 0.40, -0.20), (0.54, 0.08, -0.24), (0.52, 0.30, 0.34), (0.06, 0.66, 0.10), (0.06, 0.30, 0.50), (0.46, 0.05, 0.30))], box=0.7))
        H(cut("glassy", [c + A((s * x, y, z)) for x, y, z in ((0.05, -0.04, -0.60), (0.05, -0.62, -0.46), (0.50, -0.04, -0.24), (0.36, -0.50, -0.16), (0.48, -0.10, 0.30), (0.30, -0.46, 0.26))], tone=0.92, box=0.6))
        H(cut("edge", [c + A((s * x, y, z)) for x, y, z in ((0.0, 0.10, -0.66), (0.0, 0.24, -0.62), (0.54, 0.12, -0.26), (0.54, 0.22, -0.24), (0.3, 0.16, -0.3))], box=0))
    H(cut("edge", [c + A(p) for p in ((0.05, 0.56, -0.40), (-0.05, 0.56, -0.40), (0.05, 0.60, 0.42), (-0.05, 0.60, 0.42), (0, 1.36, 0.36), (0, 1.02, -0.06))], box=0.5) + cut("pane3", [c + A(p) for p in ((0.05, 0.62, 0.30), (-0.05, 0.62, 0.30), (0.04, 0.30, 0.62), (-0.04, 0.30, 0.62), (0, 1.02, 0.98), (0, 0.9, 0.5))], box=0.3))
    # THE SHIELD: a tall lancet window, leaded, its colors lit from behind
    g = F["grip"] * A((-1, 1, 1)) + A((-0.10, 0.42, -0.42))
    out = [(-0.82, -1.55), (0.82, -1.55), (0.92, 0.55), (0.62, 1.32), (0.0, 1.86), (-0.62, 1.32), (-0.92, 0.55)]
    U = unit(A((1, 0, -0.10)))
    S = plate("dark", out, g, U, UP, 0.09, 0.03, edge="copper2", edge_w=0.13, box=1.0)
    cells = [("pane1", [(-0.30, -0.10), (0.0, -0.44), (0.30, -0.10), (0.30, 0.42), (0.0, 0.78), (-0.30, 0.42)]), ("pane2", [(-0.72, -1.40), (-0.05, -1.40), (-0.05, -0.55), (-0.38, -0.18), (-0.75, -0.40)]), ("pane3", [(0.05, -1.40), (0.72, -1.40), (0.75, -0.40), (0.38, -0.18), (0.05, -0.55)]),
             ("pane4", [(-0.76, -0.30), (-0.38, -0.08), (-0.38, 0.46), (-0.80, 0.50)]), ("pane4", [(0.76, -0.30), (0.80, 0.50), (0.38, 0.46), (0.38, -0.08)]), ("pane3", [(-0.80, 0.60), (-0.36, 0.56), (-0.05, 0.92), (-0.05, 1.62), (-0.54, 1.20)]), ("pane2", [(0.80, 0.60), (0.54, 1.20), (0.05, 1.62), (0.05, 0.92), (0.36, 0.56)])]
    for sl, P in cells:
        for z in (-0.10, 0.10):
            S = S + plate(sl, P, g + np.cross(U, UP) * z, U, UP, 0.03, 0.02, box=0.3 if z < 0 else 0)
    S = S + blob("hot", g + np.cross(U, UP) * -0.14 + A((0, 0.16, 0)), (0.12, 0.12, 0.06), seg=(3, 6), box=0) + blob("hot", g + np.cross(U, UP) * 0.14 + A((0, 0.16, 0)), (0.12, 0.12, 0.06), seg=(3, 6), box=0)
    m.add("ForeL", S, gear=True)
    # the sword: one long splinter, still hot along the break
    p = F["grip"]
    bl = [(0, 0.10), (0.24, 0.40), (0.17, 1.15), (0.27, 1.55), (0.12, 2.50), (0.0, 3.05), (-0.13, 2.25), (-0.08, 1.60), (-0.20, 1.10), (-0.13, 0.35)]
    sw = plate("glassy", bl, (0, 0, 0), (0, 0, -1), UP, 0.07, 0.06, box=1.0) + limb("ember", [A((0, y, -x - 0.02)) for x, y in bl[1:6]], [0.05, 0.06, 0.06, 0.05, 0.02], n=4, sq=0, box=0) + limb("flame2", [A((0, y, -x - 0.055)) for x, y in bl[1:6]], [0.025, 0.03, 0.03, 0.025, 0.01], n=4, sq=0, box=0)
    sw = sw + limb("rope", [(0, -0.42, 0), (0, 0.12, 0)], 0.075, n=6, box=0.3) + block("copper", (0, 0.12, 0), (0.16, 0.12, 0.62), 0.04, box=0.2)
    m.add("ForeR", sw.turn(rotm("x", -52)).move(p), gear=True)
    return m


# ── a Slaghulk ───────────────────────────────────────────────────────────────
@design("kk_slaghulk")
def _(k):
    """four pours on top of each other that never quite set. There are two of them in there: look at the shoulders"""
    m = new(k)
    leg = 1.55
    m.joint("Torso", None, (0, leg + 0.2, 0))
    T = lambda g, **o: m.add("Torso", g, **o)  # noqa: E731
    T(pour("crust", (0, 1.95, 0.05), 1.22, 0.52, 0.98, 8, 0.62, 0.17, seed=1, tone=0.92))
    T(blob("ember", (0, 2.42, 0.02), (1.12, 0.26, 0.92), seg=(4, 11), box=0.2) + blob("flame2", (0, 2.44, -0.02), (1.02, 0.17, 0.93), seg=(3, 11), box=0))
    T(pour("crust2", (0, 2.92, 0.02), 1.52, 0.56, 1.18, 9, 0.78, 0.19, seed=2))
    T(blob("ember", (0.02, 3.44, 0.06), (1.36, 0.24, 1.06), seg=(4, 11), box=0.2) + blob("flame2", (0.02, 3.46, 0.02), (1.28, 0.15, 1.08), seg=(3, 11), box=0))
    T(pour("crust", (0, 3.98, 0.10), 1.92, 0.62, 1.22, 10, 0.86, 0.21, seed=3))
    T(core((0.05, 3.00, -1.06), (0.36, 0.42, 0.26)) + seam([(-0.95, 3.18, -0.92), (-0.48, 3.02, -1.16), (-0.2, 2.96, -1.24)], 0.09) + seam([(0.28, 2.92, -1.24), (0.62, 2.66, -1.10), (1.02, 2.80, -0.86)], 0.09) + seam([(0.02, 2.66, -1.22), (-0.10, 2.40, -1.12)], 0.08))
    # the two inside it, asleep on its shoulders
    for s in (1, -1):
        c = A((s * 1.34, 4.44, -0.10))
        T(pour("crust2", c, 0.72, 0.50, 0.66, 8, 0.50, 0.12, seed=9 + s, a0=60, a1=300))
        T(hull("ember", [c + A((x, y, z)) for x, y, z in ((-0.40, -0.02, -0.52), (0.40, -0.02, -0.52), (-0.30, -0.16, -0.56), (0.30, -0.16, -0.56), (0, -0.20, -0.66), (0, -0.04, -0.68), (0, -0.1, -0.3))], box=0) + teeth("crust", [c + A((-0.34, 0.02, -0.60)), c + A((0.34, 0.02, -0.60))], (0, -1, 0), 0.17, 0.08, 5))
        for q in (1, -1):
            T(limb("dark", [c + A((q * 0.34, 0.12, -0.55)), c + A((q * 0.20, 0.08, -0.64)), c + A((q * 0.08, 0.14, -0.64))], [0.035, 0.05, 0.03], n=4, sq=0, box=0))
    # the head: the last ladleful, its crater boiling over
    m.joint("Head", "Torso", (0, 4.42, -0.20))
    c = A((0, 4.92, -0.42))
    m.add("Head", blob("crust", c, (0.70, 0.56, 0.62), seg=(6, 10), k=3, jag=0.05, seed=4))
    hotface(m, "Head", c + A((0, -0.02, -0.56)), 1.05, 0.90, teeth_=6)
    m.add("Head", lathe("crust2", [(0.30, 0.66), (0.52, 0.58), (0.70, 0.52), (0.66, 0.36)], n=9, at=c, cap=(True, False), box=0.6) + blob("flame", c + A((0, 0.66, 0)), (0.40, 0.09, 0.40), seg=(3, 8), box=0.2) + blob("hot", c + A((0, 0.72, 0)), (0.22, 0.06, 0.22), seg=(3, 7), box=0))
    for a, L in ((-32, 0.72), (28, 0.44), (150, 0.8), (215, 0.55)):  # (what boiled over)
        p = c + A((sn(a) * 0.46, 0.68, -cs(a) * 0.46))
        m.add("Head", limb("flame", [p, p + A((sn(a) * 0.14, -0.10, -cs(a) * 0.14)), p + A((sn(a) * 0.18, -L * 0.6, -cs(a) * 0.16)), p + A((sn(a) * 0.14, -L, -cs(a) * 0.12))], [0.10, 0.11, 0.08, 0.10], n=6, sq=0, mid=1, box=0))
    m.F.update(headc=c, headr=0.6)
    # arms like two buckets of it: thin, then all of it in the fist
    s0 = A((1.72, 3.98, 0.0))
    m.jpair("Arm", "Torso", s0 - A((0.2, 0, 0)))
    e, w = s0 + A((0.42, -1.06, 0.02)), s0 + A((0.46, -1.98, -0.36))
    m.pair("Arm", limb("crust", [s0 - A((0.1, 0.1, 0)), lerp(s0, e, 0.5), e], [0.50, 0.40, 0.34], n=8, mid=1) + blob("ember", e, (0.36, 0.22, 0.36), seg=(4, 8), box=0.1) + blob("flame2", e, (0.38, 0.11, 0.38), seg=(3, 8), box=0))
    m.jpair("Fore", "Arm*", e)
    m.pair("Fore", limb("crust", [e - A((0, 0.10, 0)), lerp(e, w, 0.5), w], [0.36, 0.52, 0.62], n=8, mid=1) + pour("crust2", w + A((0, -0.22, -0.06)), 0.80, 0.62, 0.84, 7, 0.62, 0.16, seed=6)
           + seam([w + A((0.74, 0.02, -0.40)), w + A((0.58, -0.30, -0.70)), w + A((0.20, -0.42, -0.86)), w + A((-0.20, -0.22, -0.88))], 0.09, (0.4, 0, -1)))
    m.F.update(armJ="Fore", handJ="Fore", shinJ="Shin", hand=w, el=e, wr=w, grip=w, fist=0.8)
    hp = A((0.66, leg, 0.02))
    m.jpair("Leg", None, hp)
    m.pair("Leg", limb("crust", [hp + A((0, 0.15, 0)), A((0.72, 0.86, 0))], [0.52, 0.46], n=8))
    m.jpair("Shin", "Leg*", A((0.72, 0.82, 0)))
    m.pair("Shin", blob("ember", (0.72, 0.80, 0), (0.44, 0.14, 0.44), seg=(3, 8), box=0) + pour("crust2", (0.76, 0.40, -0.10), 0.62, 0.42, 0.74, 5, 0.24, 0.13, seed=7))
    return m


# ── a Lamplighter ────────────────────────────────────────────────────────────
def robe(slot, trim, low, prof, sz=0.84, n=12):
    """a Deepwright's robe: a bell of cloth, a band of copper at its hem, a pale one over it"""
    g = lathe(slot, prof, n=n, sz=sz, box=1.0)
    y, r = prof[0]
    return g + lathe(trim, [(y - 0.05, r * 0.98), (y + 0.02, r * 1.05), (y + 0.26, r * 1.02)], n=n, sz=sz, box=0.3) + lathe(low, [(y + 0.34, r * 1.0), (y + 0.42, r * 0.995)], n=n, sz=sz, box=0)


@design("kk_lamplighter")
def _(k):
    """the one who lit Lowharbor's lamps, tall and thin, a lamp where a head was. What burns low, it lights again"""
    m = someone(k, hip=3.20, knee=1.70, sh=(0.72, 5.02, 0.02), el=(1.06, 3.98, 0.04), wr=(1.22, 3.10, -0.44), neck=5.20, head=6.00, hr=0.40, st=0.30, chest=(0.46, 0.32), waist=(0.32, 0.25), thigh=0.18, legs=True)
    F = m.F
    T = lambda g, **o: m.add("Torso", g, gear=True, **o)  # noqa: E731
    T(robe("cloth", "copper2", "cloth2", [(0.34, 1.02), (1.20, 0.82), (2.20, 0.60), (3.10, 0.42), (3.60, 0.46), (4.50, 0.62), (4.96, 0.46)]))
    T(band("copper", (0, 3.14, 0), 0.46, 0.40, 0.16, 0.05, n=12, box=0.3))
    # (a sash of little lamps, all but one out)
    for i in range(6):
        a = -60 + 24 * i
        p = A((sn(a) * 0.66, 2.86 - 0.30 * i, -cs(a) * 0.56 - 0.02 * i))
        T(lathe("copper2", [(-0.12, 0.09), (0.10, 0.11), (0.15, 0.05)], n=6, at=p, box=0.1) + blob("flame2" if i == 2 else "dark", p + A((0, -0.01, -0.07)), (0.065, 0.08, 0.05), seg=(3, 5), box=0))
    # a wide cape collar in two layers, frayed
    T(fan_(("cloth3", "cloth"), 11, 5.02, 0.44, 0.40, 1.15, 0.50, 0.55, edge="copper2", edge_w=0.04, vary=0.12, box=0.4))
    T(fan_(("cloth2",), 9, 5.14, 0.34, 0.32, 0.55, 0.38, 0.75, off_=12, box=0.2))
    m.pair("Arm", limb("cloth", [F["sh"], F["el"]], [0.26, 0.22], n=8, box=0.9), gear=True)
    m.pair("Fore", limb("cloth", [F["el"], F["wr"]], [0.20, 0.36], n=8, box=0.9, cap=(0.3, 0.05)) + ring("copper2", F["wr"], 0.35, 0.045, n=10, axis=unit(F["wr"] - F["el"]), box=0), gear=True)
    # the head: glass in a copper cage, the flame leaning in it, a roof like a harbor lamp's
    c = A((0, 6.02, -0.02))
    H = lambda g, **o: m.add("Head", g, gear=True, **o)  # noqa: E731
    H(lathe("copper", [(-0.66, 0.18), (-0.58, 0.40), (-0.44, 0.44), (-0.40, 0.36)], n=8, at=c, box=0.5))
    H(blob("ember", c + A((0, -0.20, 0)), (0.27, 0.16, 0.27), seg=(4, 8), box=0) + fire_(c + A((0, -0.26, 0)), 0.72, 0.24, 4, lean=(0.05, 0, 0.1)) + blob("hot", c + A((0, -0.10, 0)), (0.15, 0.20, 0.15), seg=(4, 7), box=0.4))
    for i in range(8):
        a = 22.5 + 45 * i
        H(limb("copper2", [c + A((sn(a) * 0.40, -0.42, -cs(a) * 0.40)), c + A((sn(a) * 0.48, 0.05, -cs(a) * 0.48)), c + A((sn(a) * 0.38, 0.50, -cs(a) * 0.38))], [0.045, 0.045, 0.045], n=4, sq=0, box=0.12))
    H(lathe("copper", [(0.44, 0.66), (0.52, 0.68), (0.78, 0.36), (1.02, 0.22), (1.08, 0.28), (1.18, 0.12)], n=8, at=c, box=0.7) + ring("copper", c + A((0, 1.32, 0)), 0.14, 0.04, n=8, axis=(0, 0, 1), box=0))
    H(ring("copper2", c, 0.50, 0.04, n=8, box=0))
    # two dark slots in the light: it does look at you
    for s in (1, -1):
        H(hull("dark", [c + A((s * x, y, z)) for x, y, z in ((0.08, 0.10, -0.46), (0.28, 0.20, -0.42), (0.26, 0.02, -0.42), (0.10, 0.00, -0.46), (0.2, 0.1, -0.3))], box=0))
    # the pole: a hook, a wick, a small lamp that swings (Sway1)
    g = limb("copper2", [(0, -2.3, 0), (0, 3.2, 0)], [0.065, 0.055], n=6, box=0.7) + band("copper", (0, 0.32, 0), 0.075, 0.075, 0.2, 0.03, n=6, box=0) + band("copper", (0, -0.36, 0), 0.075, 0.075, 0.2, 0.03, n=6, box=0)
    g = g + limb("copper", [(0, 3.1, 0), (0, 3.62, -0.10), (0, 3.78, -0.46), (0, 3.52, -0.78), (0, 3.30, -0.66)], [0.06, 0.06, 0.055, 0.05, 0.02], n=5, box=0.4) + blob("flame", (0, 3.92, 0.02), (0.11, 0.20, 0.11), seg=(4, 6), box=0.2) + blob("hot", (0, 3.88, 0.02), (0.07, 0.10, 0.07), seg=(3, 5), box=0)
    R = rotm("x", 8)
    m.add("ForeR", g.turn(R).move(F["grip"]), gear=True)
    q = F["grip"] + R @ A((0, 3.34, -0.64))
    m.joint("Sway1", "ForeR", q)
    m.add("Sway1", limb("rope", [q, q - A((0, 0.34, 0))], 0.025, n=4, box=0) + lathe("copper", [(-0.86, 0.12), (-0.80, 0.20), (-0.76, 0.17)], n=6, at=q, box=0.2) + blob("hot", q - A((0, 0.60, 0)), (0.13, 0.17, 0.13), seg=(4, 6), box=0.5) + lathe("copper", [(-0.44, 0.22), (-0.34, 0.12), (-0.28, 0.04)], n=6, at=q, box=0.2)
          + join([limb("copper2", [q + A((sn(a) * 0.16, -0.78, cs(a) * 0.16)), q + A((sn(a) * 0.16, -0.42, cs(a) * 0.16))], 0.02, n=4, box=0) for a in (45, 135, 225, 315)]), gear=True)
    return m


# ── a Whistlepot ─────────────────────────────────────────────────────────────
@design("kk_whistlepot")
def _(k):
    """a harbor kettle that learned to walk on its trivet: a spout, a lid that rattles (Lid), two eyes under it"""
    m = new(k)
    c = A((0, 1.92, 0.05))
    m.joint("Body", None, c)
    Bd = lambda g, **o: m.add("Body", g, **o)  # noqa: E731
    prof = [(-0.98, 0.62), (-0.90, 0.86), (-0.55, 1.16), (-0.05, 1.28), (0.40, 1.18), (0.72, 0.92), (0.80, 0.80)]
    Bd(lathe("copper", prof, n=14, at=c, box=1.0, cap=(True, True)))
    # its belly glows where the metal has gone thin; a green sea stain; three hoops with rivets
    Bd(lathe("ember", [(-0.99, 0.56), (-0.93, 0.90), (-0.72, 1.06), (-0.70, 1.0)], n=14, at=c, box=0.2) + lathe("flame2", [(-1.01, 0.42), (-0.975, 0.76), (-0.86, 0.94), (-0.86, 0.8)], n=14, at=c, box=0))
    for y, r in ((-0.36, 1.25), (0.52, 1.13)):
        Bd(lathe("copper2", [(y - 0.09, r * 0.99), (y - 0.05, r * 1.045), (y + 0.05, r * 1.045), (y + 0.09, r * 0.98)], n=14, at=c, box=0.1))
        for i in range(14):
            a = 360 / 14 * i
            Bd(blob("copper", c + A((sn(a) * r * 1.04, y, -cs(a) * r * 1.04)), 0.055, seg=(3, 5), box=0))
    for a, y, r_, w, h in ((118, 0.12, 1.265, 0.62, 0.52), (205, -0.02, 1.27, 0.74, 0.44), (250, 0.22, 1.24, 0.46, 0.34)):
        p = c + A((sn(a) * r_, y, -cs(a) * r_))
        Bd(plate("verd", [(-w * 0.5, -h * 0.2), (-w * 0.1, -h * 0.55), (w * 0.4, -h * 0.40), (w * 0.52, h * 0.15), (w * 0.12, h * 0.5), (-w * 0.38, h * 0.36)], p, (cs(a), 0, sn(a)), UP, 0.025, 0.02, bend=0.0, box=0))
    # the spout, forward: a neck like a swan's, and what comes out of it
    P = [c + A((0, -0.20, -1.12)), c + A((0, 0.05, -1.62)), c + A((0, 0.62, -1.92)), c + A((0, 1.02, -2.26))]
    Bd(limb("copper", P, [0.36, 0.28, 0.21, 0.19], n=9, sq=0, mid=1, box=0.8) + ring("copper2", P[3], 0.20, 0.06, n=9, axis=unit(P[3] - P[2]), box=0) + blob("flame", P[3] + unit(P[3] - P[2]) * 0.03, 0.14, seg=(3, 7), box=0) + ring("copper2", P[0] - A((0, 0, 0.02)), 0.38, 0.07, n=10, axis=(0, -0.3, 1), box=0))
    # the handle behind, wrapped
    H_ = [c + A((0, 0.52, 1.10)), c + A((0, 0.86, 1.72)), c + A((0, 0.44, 2.14)), c + A((0, -0.22, 1.98)), c + A((0, -0.52, 1.22))]
    Bd(limb("copper2", H_, [0.13, 0.12, 0.12, 0.11, 0.13], n=6, mid=1, box=0.5) + limb("rope", [lerp(H_[1], H_[2], 0.1), H_[2], lerp(H_[2], H_[3], 0.7)], [0.165, 0.175, 0.165], n=7, sq=0, mid=1, box=0.2))
    # under the lid: the dark, the two of them, a mouthful of light
    Bd(lathe("dark", [(0.76, 0.84), (1.02, 0.80)], n=14, at=c, box=0.2))
    for s in (1, -1):
        e = c + A((s * 0.30, 0.92, -0.80))
        Bd(blob("eye", e, (0.17, 0.12, 0.09), seg=(4, 8), box=0.6) + blob("dark", e + A((-s * 0.03, 0, -0.08)), (0.045, 0.075, 0.03), seg=(3, 5), box=0))
    m.joint("Lid", "Body", c + A((0, 1.02, 0.78)))
    m.add("Lid", lathe("copper", [(1.02, 0.96), (1.10, 0.98), (1.28, 0.72), (1.44, 0.34), (1.48, 0.12)], n=14, at=c, box=0.9) + lathe("copper2", [(0.98, 0.92), (1.03, 1.02), (1.11, 1.00)], n=14, at=c, box=0.1) + lathe("copper2", [(1.46, 0.10), (1.60, 0.09), (1.72, 0.20), (1.86, 0.16), (1.92, 0.05)], n=8, at=c, box=0.3)
          + block("copper2", c + A((0.30, 1.16, -0.86)), (0.46, 0.12, 0.16), 0.04, euler(z=-12, x=-20), box=0) + block("copper2", c + A((-0.30, 1.16, -0.86)), (0.46, 0.12, 0.16), 0.04, euler(z=12, x=-20), box=0))
    # the trivet: four bowed iron legs on lion's knuckles
    for name, z in (("Leg*1", -0.62), ("Leg*2", 0.74)):
        at = c + A((0.62, -0.72, z - 0.05))
        m.jpair(name, "Body", at)
        q = [at, at + A((0.50, 0.06, z * 0.28)), at + A((0.66, -0.52, z * 0.40)), A((1.12, 0.20, 0.05 + z * 1.30))]
        m.pair(name, limb("char", q, [0.20, 0.19, 0.14, 0.17], n=7, mid=1, box=0.9) + blob("crust2", q[3] + A((0.02, -0.06, -0.08)), (0.24, 0.15, 0.30), seg=(4, 8), flat=-0.8, box=0.5) + ring("copper2", q[2], 0.17, 0.04, n=8, axis=unit(q[3] - q[2]), box=0))
    m.F.update(headc=c + A((0, 1.0, 0)), headr=0.8, body=c)
    return m


# ── a Tub Thumper ────────────────────────────────────────────────────────────
@design("kk_thumper")
def _(k):
    """the mountain's drum major: a barrel of slag in Lowharbor's sash, a hat of basalt, a copper drum on its belly
    (Drum) that it beats three times. After the third the mountain answers"""
    m = new(k)
    leg = 1.30
    m.joint("Torso", None, (0, leg + 0.15, 0))
    T = lambda g, **o: m.add("Torso", g, **o)  # noqa: E731
    T(limb("crust", [(0, 1.40, 0.10), (0, 2.10, 0.0), (0, 3.00, 0.05), (0, 3.95, 0.12), (0, 4.45, 0.12)], [(0.86, 0.76), (1.36, 1.16), (1.50, 1.22), (1.30, 1.00), (0.66, 0.56)], n=11, sq=0.05, mid=1))
    for i in range(6):  # (slabs down its back and sides)
        a = 100 + 32 * i
        c = A((sn(a) * 1.36, 3.0 + 0.5 * ((i % 2) - 0.5), 0.05 - cs(a) * 1.10))
        T(blob("crust2", c, (0.52, 0.62, 0.30), seg=(4, 8), k=3.4, jag=0.08, seed=i, R=euler(y=-a), box=0.3))
    T(seam([(-1.26, 3.72, -0.56), (-0.8, 3.60, -0.98), (-0.4, 3.78, -1.06), (0.1, 3.62, -1.08), (0.6, 3.80, -1.00), (1.2, 3.62, -0.64)], 0.10))
    # the sash, copper buttons, great epaulettes with a fringe of slag
    T(band("cloth", (0, 3.30, 0.06), 1.60, 1.30, 0.62, 0.05, n=12, R=euler(z=30), box=0.4) + band("cloth2", (0, 3.30, 0.06), 1.63, 1.33, 0.10, 0.05, n=12, R=euler(z=30), box=0), gear=True)
    for s in (1, -1):
        c = A((s * 1.42, 4.10, 0.08))
        T(lathe("copper", [(-0.10, 0.62), (0.02, 0.70), (0.16, 0.58), (0.28, 0.24)], n=10, at=c, R=euler(z=-s * 14), box=0.6), gear=True)
        for i in range(7):
            a = -90 + 30 * i if s > 0 else 90 + 30 * i
            p = c + A((sn(a + 90) * 0.60, -0.06, -cs(a + 90) * 0.60))
            T(limb("rope", [p, p + A((s * 0.05, -0.42, 0))], [0.055, 0.07], n=5, box=0), gear=True)
    # the head: no neck, jaw like an anvil, whiskers of slag, and the hat
    m.joint("Head", "Torso", (0, 4.40, -0.10))
    c = A((0, 4.92, -0.30))
    H = lambda g, **o: m.add("Head", g, **o)  # noqa: E731
    H(blob("crust", c, (0.66, 0.58, 0.60), seg=(6, 10), k=3.0, jag=0.04, seed=5))
    hotface(m, "Head", c + A((0, 0.0, -0.54)), 1.00, 0.86, teeth_=5)
    for s in (1, -1):  # (a drum major's mustache, in drips)
        H(limb("crust2", [c + A((s * 0.06, -0.12, -0.72)), c + A((s * 0.42, -0.16, -0.70)), c + A((s * 0.80, 0.06, -0.52)), c + A((s * 0.98, 0.34, -0.40))], [0.11, 0.15, 0.11, 0.03], n=6, mid=1, box=0.3))
    for i in range(6):  # (the hat: six pipes of basalt round a fire)
        a = 60 * i
        p = c + A((sn(a) * 0.33, 0.42, -cs(a) * 0.33 + 0.06))
        q = 1.55 + 0.26 * ((i * 2) % 3)
        H(limb("char" if i % 2 else "crust", [p, p + A((sn(a) * 0.10, q, -cs(a) * 0.10 + 0.12))], [0.27, 0.27], n=6, sq=0, cap=(0, 0.02), box=0.5), gear=True)
    H(band("copper", c + A((0, 0.56, 0.06)), 0.66, 0.66, 0.20, 0.05, n=12, sq=0, box=0.3) + gem("eye", c + A((0, 0.72, -0.64)), 0.24, 0.34, n=6, box=0.2) + fire_(c + A((0, 2.0, 0.20)), 1.35, 0.42, 6, lean=(0, 0, 0.35)), gear=True)
    H(plate("copper2", [(-0.60, 0), (0.60, 0), (0.46, 0.34), (0, 0.46), (-0.46, 0.34)], c + A((0, 0.42, -0.56)), (1, 0, 0), (0, -0.25, -1), 0.05, 0.03, box=0.2), gear=True)
    m.F.update(headc=c, headr=0.6)
    # THE DRUM: a copper kettle, its skin toward you, tuning screws, a crack mended with verdigris
    d = A((0, 2.42, -1.42))
    m.joint("Drum", "Torso", d + A((0, 0, 0.3)))
    R = basis(unit(A((0, 0.42, -1))))
    g = lathe("copper", [(-1.05, 0.36), (-0.86, 0.76), (-0.45, 1.12), (0.0, 1.28), (0.12, 1.30)], n=14, R=R, at=d, box=1.0) + lathe("copper2", [(0.05, 1.32), (0.10, 1.40), (0.26, 1.40), (0.30, 1.30)], n=14, R=R, at=d, box=0.3) + lathe("bone", [(0.20, 1.30), (0.31, 1.22), (0.34, 0.2)], n=14, R=R, at=d, box=0.4)
    g = g + ring("ember", d + R @ A((0, 0.345, 0)), 0.62, 0.05, n=14, axis=R @ A((0, 1, 0)), box=0) + ring("ember", d + R @ A((0, 0.35, 0)), 0.30, 0.045, n=10, axis=R @ A((0, 1, 0)), box=0)
    for i in range(8):
        a = 22.5 + 45 * i
        p = R @ A((sn(a) * 1.38, 0.18, cs(a) * 1.38)) + d
        g = g + limb("copper2", [p, p - R @ A((sn(a) * 0.06, 0.62, cs(a) * 0.06))], [0.07, 0.05], n=5, box=0)
    m.add("Drum", g, gear=True)
    # arms like hams, two mallets with heads of bone
    s0 = A((1.42, 3.86, 0.02))
    m.jpair("Arm", "Torso", s0 - A((0.15, 0, 0)))
    e, w = s0 + A((0.52, -1.0, 0.02)), s0 + A((0.24, -1.42, -0.96))
    m.jpair("Fore", "Arm*", e)
    m.pair("Arm", limb("crust", [s0 - A((0.1, 0.05, 0)), lerp(s0, e, 0.5), e], [0.46, 0.46, 0.34], n=8, mid=1) + blob("ember", e, (0.35, 0.16, 0.35), seg=(3, 8), box=0))
    m.pair("Fore", limb("crust2", [e - A((0, 0.06, 0)), lerp(e, w, 0.5), w], [0.35, 0.46, 0.38], n=8, mid=1) + blob("crust", w + A((-0.05, -0.05, -0.14)), (0.40, 0.36, 0.40), seg=(5, 8), k=3.4, jag=0.05, seed=2) + band("copper", lerp(e, w, 0.72), 0.44, 0.44, 0.24, 0.05, n=9, R=basis(unit(w - e)), box=0.1))
    gp = w + A((-0.05, -0.10, -0.18))
    g = limb("wood", [(0, -0.42, 0), (0, 1.35, 0)], [0.09, 0.075], n=6, box=0.6) + blob("bone", (0, 1.62, 0), (0.36, 0.34, 0.36), seg=(5, 9), k=2.6, box=0.8) + ring("copper", (0, 1.36, 0), 0.13, 0.05, n=8, box=0)
    m.add("ForeR", g.turn(euler(x=-34, z=16)).move(gp), gear=True)
    m.add("ForeL", g.turn(euler(x=-34, z=-16)).move(gp * A((-1, 1, 1))), gear=True)
    m.F.update(armJ="Fore", handJ="Fore", shinJ="Shin", hand=w, el=e, wr=w, grip=gp)
    hp = A((0.62, leg, 0.05))
    m.jpair("Leg", None, hp)
    m.pair("Leg", limb("crust", [hp + A((0, 0.25, 0)), A((0.68, 0.70, 0))], [0.50, 0.42], n=8))
    m.jpair("Shin", "Leg*", A((0.68, 0.68, 0)))
    m.pair("Shin", limb("crust2", [(0.68, 0.74, 0), (0.70, 0.30, 0)], [0.42, 0.44], n=8) + blob("char", (0.70, 0.20, -0.18), (0.48, 0.24, 0.70), seg=(4, 9), k=3, flat=-0.8) + band("copper", (0.68, 0.62, 0), 0.46, 0.46, 0.16, 0.05, n=9, box=0))
    return m


# ── a Cinder Eel ─────────────────────────────────────────────────────────────
def eel(m, n, r0, step, P, belly="ember", back="crust", plate_="crust2", sail=1.0, taper=0.12, w=1.0):
    """the front of it reared along P; n coils behind on the floor. Scutes down the back, fire under the belly"""
    n0 = A(P[0])
    m.joint("Neck", None, n0)
    rr = [r0 * (1.0 - 0.10 * i) for i in range(len(P))]
    m.add("Neck", limb(back, P, [(q * w, q) for q in rr], n=10, sq=0.05, mid=2))
    d = [unit(A(P[min(i + 1, len(P) - 1)]) - A(P[max(i - 1, 0)])) for i in range(len(P))]
    f = [unit(np.cross(q, (1, 0, 0))) for q in d]
    f = [q if q[2] < 0 or q[1] < -0.5 else -q for q in f]
    under = [A(p) + q * r * 0.30 for p, q, r in zip(P, f, rr)]
    m.add("Neck", limb(belly, under, [(q * 0.66 * w, q * 0.80) for q in rr], n=8, sq=0.2, mid=2, box=0.3) + limb("flame2", [p + q * r * 0.12 for p, q, r in zip(under, f, rr)], [(q * 0.36 * w, q * 0.74) for q in rr], n=6, sq=0.2, mid=2, box=0))
    # bands of crust over the belly, so that it shows in slits
    for i in range(1, 9):
        u = i / 9 * (len(P) - 1)
        j = min(int(u), len(P) - 2)
        p, q, r, dd = lerp(P[j], P[j + 1], u - j), lerp(f[j], f[j + 1], u - j), rr[j] + (rr[j + 1] - rr[j]) * (u - j), unit(lerp(d[j], d[j + 1], u - j))
        m.add("Neck", block(back, p + q * r * 0.94, (r * 1.02 * w, r * 0.17, r * 0.34), 0.05, basis(dd, z=q), box=0))
        m.add("Neck", spike(plate_, p - q * r * 0.72, p - q * r * (1.02 + 0.62 * sail) - dd * r * 0.55, r * 0.34, n=5, flat=0.5, box=0.25))
    # behind: joint after joint
    for i in range(n):
        J = "Seg%d" % (i + 1)
        a_, b_ = r0 * (1 - taper * i), r0 * (1 - taper * (i + 1))
        z0 = n0[2] + 0.55 * r0
        a, b = A((0, max(0.25, a_ * 1.0), z0 + step * i)), A((0, max(0.18, b_ * 1.0), z0 + step * (i + 1)))
        m.joint(J, None if i == 0 else "Seg%d" % i, a)
        last = i == n - 1
        m.add(J, limb(back, [a - A((0, 0, a_ * 0.25)), lerp(a, b, 0.5), b], [(a_ * w, a_), ((a_ + b_) / 2 * 1.05 * w, (a_ + b_) / 2 * 1.05), (b_ * w * (0.3 if last else 1), b_ * (0.3 if last else 1))], n=9, sq=0.05, cap=(0.4, 0.5)))
        for s in (1, -1):  # (a slit of fire along each side)
            m.add(J, limb("ember", [a + A((s * a_ * 0.93 * w, -a_ * 0.18, 0.1)), lerp(a, b, 0.5) + A((s * (a_ + b_) / 2 * 1.02 * w, -a_ * 0.22, 0)), b + A((s * b_ * 0.93 * w, -b_ * 0.18, -0.1))], [0.05, a_ * 0.17, 0.05], n=5, sq=0, box=0) + limb("flame2", [a + A((s * a_ * 0.99 * w, -a_ * 0.18, 0.2)), lerp(a, b, 0.5) + A((s * (a_ + b_) / 2 * 1.13 * w, -a_ * 0.22, 0)), b + A((s * b_ * 0.99 * w, -b_ * 0.18, -0.2))], [0.03, a_ * 0.08, 0.03], n=4, sq=0, box=0))
        for q in (0.12, 0.62):
            p = lerp(a, b, q)
            r = a_ + (b_ - a_) * q
            m.add(J, blob(plate_, p + A((0, r * 0.62, 0)), (r * 0.80 * w, r * 0.52, step * 0.30), seg=(4, 8), k=3.0, jag=0.05, seed=i * 2 + int(q * 9), box=0.4) + spike(plate_, p + A((0, r * 0.95, 0)), p + A((0, r * (1.25 + 0.5 * sail), r * 0.65)), r * 0.28, n=5, flat=0.5, box=0.2))
        if last:
            e = b
            m.add(J, fire_(e + A((0, 0.05, 0.05)), r0 * 1.5, r0 * 0.5, 5, lean=(0, -0.4, 1.4)))
    return m


@design("kk_cindereel")
def _(k):
    """a river eel that swims in lava: crusted on top, open fire below, a round mouth that never shuts"""
    m = new(k)
    P = [A((0, 0.70, 0.55)), A((0, 0.98, -0.35)), A((0, 1.95, -0.95)), A((0, 2.95, -0.75)), A((0, 3.45, -1.05))]
    eel(m, 6, 0.60, 1.02, P)
    hd = P[4]
    m.joint("Head", "Neck", hd)
    c = hd + A((0, 0.14, -0.30))
    H = lambda g, **o: m.add("Head", g, **o)  # noqa: E731
    H(limb("crust", [c + A((0, 0.05, 0.50)), c + A((0, 0.06, 0)), c + A((0, 0.02, -0.52)), c + A((0, -0.08, -1.12))], [(0.42, 0.40), (0.60, 0.42), (0.50, 0.28), (0.24, 0.13)], n=9, sq=0.2, mid=1))
    H(plate("crust2", [(-0.40, 0.42), (0.40, 0.42), (0.52, -0.1), (0.26, -0.95), (0, -1.12), (-0.26, -0.95), (-0.52, -0.1)], c + A((0, 0.36, 0)), (1, 0, 0), unit(A((0, 0.10, 1))), 0.07, 0.05, crown=0.14, box=0.4))
    H(hull("flame", [c + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.42, -0.12, -0.10), (0.36, -0.12, -0.55), (0.16, -0.14, -1.05), (0.36, -0.28, -0.1), (0.14, -0.24, -0.95))], box=0))
    for s in (1, -1):
        H(teeth("bone", [c + A((s * 0.44, -0.16, -0.30)), c + A((s * 0.14, -0.16, -1.10))], (0, -1, -0.12), 0.30, 0.09, 5))
        H(blob("dark", c + A((s * 0.42, 0.18, -0.36)), (0.13, 0.15, 0.20), seg=(4, 7), box=0) + blob("eye", c + A((s * 0.48, 0.18, -0.40)), (0.09, 0.10, 0.14), seg=(4, 7), box=0.4))
        # gill frills, burning at their ends (Pulse)
        J = "Pulse%d" % (1 if s > 0 else 2)
        g0 = c + A((s * 0.46, 0.02, 0.24))
        m.joint(J, "Head", g0)
        for i in range(3):
            q = g0 + A((s * (0.62 - 0.05 * i), 0.62 - 0.55 * i, 0.55))
            m.add(J, spike("ember", g0 + A((0, 0.14 - 0.14 * i, 0)), q, 0.15, n=4, flat=0.4, box=0.3) + spike("flame2", g0 + A((s * 0.03, 0.14 - 0.14 * i, -0.03)), lerp(g0, q, 0.82) + A((s * 0.03, 0, -0.03)), 0.07, n=4, flat=0.4, box=0))
    m.joint("Jaw", "Head", c + A((0, -0.20, 0.12)))
    m.add("Jaw", limb("crust", [c + A((0, -0.38, 0.20)), c + A((0, -0.56, -0.40)), c + A((0, -0.52, -1.00))], [(0.42, 0.14), (0.34, 0.13), (0.14, 0.09)], n=7, sq=0.3) + teeth("bone", [c + A((0.30, -0.44, -0.30)), c + A((0.10, -0.44, -0.95))], (0, 1, -0.1), 0.24, 0.08, 4) + teeth("bone", [c + A((-0.30, -0.44, -0.30)), c + A((-0.10, -0.44, -0.95))], (0, 1, -0.1), 0.24, 0.08, 4))
    m.F.update(headc=c, headr=0.55)
    return m


# ── an Ashcoat ───────────────────────────────────────────────────────────────
@design("kk_ashcoat")
def _(k):
    """what hunts in the ash of the Glasswood: a long low cat of cinders under a coat that never lies still"""
    m = new(k, skin=(74, 68, 74), skin2=(52, 46, 54), fur=(176, 166, 158), fur2=(130, 120, 118), claw=(232, 220, 194))
    B.quad(m, L=2.75, W_=1.05, H=1.10, leg=1.50, legw=0.34, chest=1.18, hips=0.82, waist=0.62, neck=(0.42, 0.62), nr=0.38, hump=0.22, hock=0.24, claws="claw", stance=0.40)
    F = m.F
    sec = F["section"]
    # the coat: rows of long flat locks from the shoulders back, pale outside, dark under
    rng = random.Random(4)
    for r_, (z, L) in enumerate(((-1.05, 1.05), (-0.70, 1.15), (-0.32, 1.10), (0.10, 1.0), (0.52, 0.95), (0.90, 0.9))):
        y, w_, h_ = sec(z)
        for i in range(7):
            a = -96 + 32 * i + (16 if r_ % 2 else 0)
            p = A((sn(a) * w_ * 0.94, y + cs(a) * h_ * 0.94, z))
            d = A((sn(a) * 0.75, cs(a) * 0.35 + 0.05, 1.05))
            m.add("Body", tuft("fur" if (i + r_) % 3 else "fur2", p, d, L * (0.8 + 0.4 * rng.random()), 0.40, 0.45, thick=0.22), gear=True)
    for z in (-0.55, -0.1, 0.38):  # (embers down in it)
        y, w_, h_ = sec(z)
        for s in (1, -1):
            m.add("Body", seam([A((s * w_ * sn(a) * 1.02, y + cs(a) * h_ * 1.02, z + 0.05 * i)) for i, a in enumerate((70, 95, 120, 140))], 0.07, (s, 0, 0)))
    # the head: long skull of cinder, no eyes to speak of but two pits that burn, a jaw full of glass
    hd = F["head"]
    m.joint("Head", "Body", hd)
    c = hd + A((0, 0.12, -0.30))
    H = lambda g, **o: m.add("Head", g, **o)  # noqa: E731
    H(limb("skin", [c + A((0, 0.02, 0.42)), c, c + A((0, -0.06, -0.55)), c + A((0, -0.18, -1.12))], [(0.38, 0.38), (0.46, 0.42), (0.30, 0.27), (0.19, 0.16)], n=9, sq=0.2, mid=1) + plate("fur2", [(-0.30, 0.34), (0.30, 0.34), (0.38, -0.06), (0.17, -0.55), (0.11, -1.16), (-0.11, -1.16), (-0.17, -0.55), (-0.38, -0.06)], c + A((0, 0.34, -0.02)), (1, 0, 0), unit(A((0, 0.20, 1))), 0.06, 0.04, crown=0.12, box=0.3))
    for s in (1, -1):
        H(blob("dark", c + A((s * 0.31, 0.10, -0.34)), (0.13, 0.13, 0.20), seg=(4, 7), box=0) + hull("eye", [c + A((s * x, y, z)) for x, y, z in ((0.36, 0.02, -0.56), (0.47, 0.20, -0.26), (0.49, 0.06, -0.28), (0.41, -0.02, -0.50), (0.30, 0.08, -0.3))], box=0.4) + block("fur2", c + A((s * 0.36, 0.26, -0.36)), (0.20, 0.10, 0.42), 0.03, euler(x=-14, z=-s * 14), box=0))
        H(teeth("pane4", [c + A((s * 0.24, -0.24, -0.45)), c + A((s * 0.10, -0.30, -1.10))], (0, -1, -0.05), 0.30, 0.08, 5))
        H(horn("char", [c + A((s * 0.26, 0.32, 0.12)), c + A((s * 0.50, 0.66, 0.50)), c + A((s * 0.44, 0.74, 1.05))], 0.13, 0.02, n=6, mid=1))
    for i in range(9):
        a = -120 + 30 * i
        H(tuft("fur" if i % 2 else "fur2", c + A((sn(a) * 0.40, cs(a) * 0.36, 0.30)), (sn(a) * 0.9, cs(a) * 0.7, 0.9), 0.95, 0.34, 0.3, thick=0.22), gear=True)
    m.joint("Jaw", "Head", c + A((0, -0.24, 0.0)))
    m.add("Jaw", limb("skin", [c + A((0, -0.30, 0.06)), c + A((0, -0.46, -0.45)), c + A((0, -0.50, -0.98))], [(0.28, 0.13), (0.20, 0.10), (0.10, 0.07)], n=7, sq=0.3) + blob("flame", c + A((0, -0.34, -0.40)), (0.15, 0.06, 0.34), seg=(3, 7), box=0) + teeth("pane4", [c + A((0.17, -0.38, -0.45)), c + A((0.07, -0.42, -0.92))], (0, 1, 0), 0.20, 0.06, 3) + teeth("pane4", [c + A((-0.17, -0.38, -0.45)), c + A((-0.07, -0.42, -0.92))], (0, 1, 0), 0.20, 0.06, 3))
    F.update(headc=c, headr=0.44)
    # a tail like a chimney's smoke: three thick curls, paler to the end
    m.joint("Tail", "Body", F["tail"])
    t = A(F["tail"])
    q = [t, t + A((0, 0.12, 0.55)), t + A((0, 0.10, 1.15)), t + A((0, 0.42, 1.75)), t + A((0, 1.02, 2.10)), t + A((0, 1.55, 2.0))]
    m.add("Tail", limb("skin", q[:3], [0.16, 0.22, 0.26], n=7, mid=1) + ruff("fur2", q[1], 0.18, 0.18, (0, 0, 1), 7, 0.62, 0.28, 0.6, axis=(0, 0, 1), seed=2))
    m.joint("Tail2", "Tail", q[2])
    m.add("Tail2", limb("fur2", q[2:], [0.26, 0.36, 0.30, 0.06], n=8, mid=1) + ruff("fur", q[3], 0.26, 0.26, (0, 0.6, 0.8), 8, 0.78, 0.32, 0.55, axis=(0, 0.6, 0.8), seed=3) + ruff("fur", q[4], 0.20, 0.20, (0, 1, 0.2), 7, 0.62, 0.28, 0.4, axis=(0, 1, 0.2), seed=5))
    return m


# ── a Hookhand ───────────────────────────────────────────────────────────────
@design("kk_hookhand")
def _(k):
    """a Lowharbor diver whose suit went on without him: three round windows with a fire behind them, lead boots, an
    anchor's fluke on a chain for a right hand (Chain)"""
    m = someone(k, hip=2.45, knee=1.32, sh=(1.10, 4.10, 0.02), el=(1.58, 3.12, 0.10), wr=(1.52, 2.72, -0.72), neck=4.36, head=5.05, hr=0.50, st=0.54, chest=(0.86, 0.62), waist=(0.66, 0.52), thigh=0.40, canvas=(198, 172, 124), canvas2=(150, 124, 86), lead=(104, 106, 118), flesh="canvas2", hand="canvas2")
    F = m.F
    T = lambda g, **o: m.add("Torso", g, gear=True, **o)  # noqa: E731
    h = F["hipy"]
    # the suit: quilted canvas in thick rolls, patched
    T(limb("canvas", [(0, h - 0.30, 0), (0, h + 0.30, 0), (0, h + 0.95, -0.02), (0, h + 1.55, 0), (0, h + 1.86, 0.02)], [(0.78, 0.66), (0.92, 0.76), (1.00, 0.82), (1.04, 0.80), (0.66, 0.56)], n=11, sq=0.1, mid=1, box=1.0))
    for i, y in enumerate((0.02, 0.42, 0.82)):
        T(ring("canvas2", (0, h + y, 0), 0.92 + 0.03 * i, 0.07, n=12, box=0).scale(1, 1, 0.82))
    T(plate("cloth", [(-0.30, -0.26), (0.28, -0.32), (0.34, 0.22), (-0.24, 0.30)], (-0.42, h + 0.62, -0.80), (1, 0, 0.35), UP, 0.03, 0.02, box=0) + seam([(0.30, h + 0.98, -0.80), (0.42, h + 0.62, -0.78), (0.30, h + 0.28, -0.78), (0.46, h - 0.04, -0.68)], 0.085))
    T(band("leather", (0, h + 0.06, 0), 0.94, 0.80, 0.24, 0.06, n=12, box=0.3))
    for a in (-60, -20, 20, 60, 120, 180, 240):  # (lead weights on the belt)
        T(block("lead", (sn(a) * 0.98, h + 0.02, -cs(a) * 0.84), (0.34, 0.40, 0.20), 0.05, euler(y=-a), box=0.1))
    # the corselet: a copper yoke with wing nuts
    T(lathe("copper", [(-0.52, 1.02), (-0.30, 1.16), (0.02, 1.02), (0.24, 0.66), (0.40, 0.60)], n=14, sz=0.82, at=(0, h + 1.72, 0.0), box=0.8))
    for i in range(10):
        a = 18 + 36 * i
        T(limb("copper2", [(sn(a) * 1.02, h + 1.42, -cs(a) * 0.84), (sn(a) * 1.12, h + 1.62, -cs(a) * 0.92)], 0.07, n=5, box=0))
    # the helmet: a copper ball, three windows barred with rods, sea things grown on it
    c = A((0, 5.12, -0.04))
    H = lambda g, **o: m.add("Head", g, gear=True, **o)  # noqa: E731
    H(lathe("copper2", [(-0.66, 0.62), (-0.52, 0.70), (-0.44, 0.62)], n=14, at=c, box=0.3) + blob("copper", c, (0.80, 0.80, 0.80), seg=(8, 14), k=2.1, box=1.0))
    for a, r in ((0, 0.42), (74, 0.30), (-74, 0.30)):
        d = A((sn(a), 0.06, -cs(a)))
        p = c + d * 0.72
        H(ring("copper2", p + d * 0.08, r, 0.10, n=12, axis=d, box=0.2) + blob("ember", p + d * 0.02, (r * 0.92, r * 0.92, r * 0.92), seg=(5, 9), box=0) + blob("flame", p + d * 0.08, (r * 0.72,) * 3, seg=(4, 8), box=0.2) + blob("hot", p + d * (0.16 + r * 0.3), (r * 0.36,) * 3, seg=(4, 7), box=0))
        R = basis(UP, z=d)
        for x in (-0.12, 0.12):
            H(limb("copper2", [p + d * (r * 0.62 + 0.10) + R @ A((x, -r * 0.92, 0)), p + d * (r * 0.62 + 0.10) + R @ A((x, r * 0.92, 0))], 0.035, n=5, box=0))
    H(limb("copper2", [c + A((0, 0.76, 0)), c + A((0, 1.02, 0))], [0.20, 0.17], n=8, box=0.2) + ring("copper2", c + A((0, 1.12, 0)), 0.15, 0.05, n=8, axis=(1, 0, 0), box=0))
    for x, y, z, r in ((0.46, 0.56, 0.22, 0.20), (0.62, 0.36, 0.34, 0.15), (0.34, 0.70, 0.34, 0.14), (-0.52, 0.52, 0.34, 0.16)):  # (barnacles)
        p = c + A((x, y, z))
        H(lathe("bone", [(-0.05, r), (r * 1.1, r * 0.55), (r * 1.0, r * 0.32)], n=6, R=basis(unit(p - c)), at=p, cap=(True, False), box=0.1))
    for i in range(3):
        p = c + A((-0.60 + 0.12 * i, 0.48 - 0.1 * i, 0.36))
        H(tuft("weed", p, (-0.5, 0.1, 0.7), 1.0 + 0.2 * i, 0.20, 0.9, thick=0.2))
    # the air hose: torn off, and still burning
    P = [A((0.30, h + 1.70, 0.72)), A((0.52, h + 1.92, 1.20)), A((0.40, h + 1.20, 1.62)), A((0.62, h + 0.40, 1.50))]
    T(limb("char", P, [0.15, 0.15, 0.15, 0.17], n=7, sq=0, mid=2, box=0.4) + blob("ember", P[3] - A((0, 0.05, 0)), 0.14, seg=(3, 6), box=0) + fire_(P[3] - A((0, 0.02, 0)), 0.55, 0.16, 3, lean=(0.3, 0, 0.6)))
    T(limb("copper2", [(-0.42, h + 0.72, 0.96), (-0.42, h + 1.72, 0.92)], [0.34, 0.34], n=10, sq=0, cap=(0.3, 0.3), box=0.6) + band("copper", (-0.42, h + 1.22, 0.94), 0.37, 0.37, 0.14, 0.03, n=10, sq=0, box=0))
    # sleeves and legs in rolls, lead boots with copper toes
    sh, el, wr = F["sh"], F["el"], F["wr"]
    m.pair("Arm", limb("canvas", [sh, lerp(sh, el, 0.5), el], [0.42, 0.40, 0.33], n=9, mid=1, box=0.9) + ring("canvas2", lerp(sh, el, 0.7), 0.38, 0.06, n=9, axis=unit(el - sh), box=0), gear=True)
    m.pair("Fore", limb("canvas", [el, lerp(el, wr, 0.6), wr], [0.32, 0.36, 0.30], n=9, mid=1, box=0.9) + ring("copper2", wr, 0.32, 0.07, n=10, axis=unit(wr - el), box=0.1), gear=True)
    kn, an, st = F["knee"], F["ankle"], F["stance"]
    m.pair("Leg", limb("canvas", [(st, h, 0), lerp(A((st, h, 0)), kn, 0.5), kn], [0.50, 0.48, 0.38], n=9, mid=1, box=0.8), gear=True)
    m.pair("Shin", limb("canvas", [kn, an + A((0, 0.12, 0))], [0.38, 0.40], n=9, mid=1, box=0.7) + blob("lead", (float(an[0]), 0.26, -0.16), (0.42, 0.28, 0.66), seg=(4, 9), k=3.4, flat=-0.85, box=0.7) + blob("copper", (float(an[0]), 0.26, -0.62), (0.36, 0.22, 0.26), seg=(4, 8), k=3, flat=-0.8, box=0.2) + ring("canvas2", kn, 0.41, 0.06, n=9, axis=unit(kn - an), box=0), gear=True)
    # the right hand: a shackle, chain, and half an anchor, white hot where it was broken
    hd = F["hand"]
    j = hd + A((0.02, -0.30, -0.06))
    m.joint("Chain", "ForeR", j)
    g = G()
    for i in range(2):
        g = g + ring("lead", j - A((0, 0.10 + 0.27 * i, 0)), 0.15, 0.05, n=8, axis=(1, 0, 0) if i % 2 else (0, 0, 1), box=0.1)
    o = j - A((0, 0.52, 0))
    g = g + ring("copper2", o, 0.18, 0.06, n=8, axis=(0, 0, 1), box=0) + limb("lead", [o - A((0, 0.12, 0)), o - A((0, 1.30, 0.06))], [0.13, 0.15], n=6, box=0.6)
    g = g + horn("lead", [o - A((0, 1.20, 0.0)), o - A((0, 1.72, 0.46)), o - A((0, 1.42, 1.02)), o - A((0, 0.94, 1.16))], 0.17, 0.06, n=7, mid=2, box=0.8) + hull("lead", [o - A((x, y, z)) for x, y, z in ((0.24, 1.10, 1.10), (-0.24, 1.10, 1.10), (0, 0.50, 1.24), (0.0, 1.0, 1.34), (0, 1.1, 0.92))], box=0.4)
    g = g + limb("flame", [o - A((0, 1.22, -0.02)), o - A((0, 1.38, -0.30))], [0.13, 0.05], n=6, box=0.1) + blob("hot", o - A((0, 1.36, -0.24)), 0.08, seg=(3, 5), box=0)
    m.add("Chain", g, gear=True)
    return m


# ══ THE GUARDIANS ════════════════════════════════════════════════════════════
@design("kk_rivermaw")
def _(k):
    """the river's mother: broad as a barge, crusted like the banks she sleeps under, a jaw that opens four ways
    (Jaw, MandR, MandL), four eyes, a crown of cooled splashes, a brood of fires along her back"""
    m = new(k)
    P = [A((0, 1.00, 0.80)), A((0, 1.35, -0.55)), A((0, 2.75, -1.45)), A((0, 4.25, -1.10)), A((0, 5.05, -1.55))]
    eel(m, 7, 0.98, 1.36, P, w=1.28, sail=1.35, taper=0.105)
    for i, (u, s) in enumerate(((0.32, 1), (0.40, -1), (0.55, 1), (0.63, -1), (0.78, 1), (0.84, -1))):  # (slabs of the bank, stuck to her)
        j = min(int(u * 4), 3)
        p = lerp(P[j], P[j + 1], u * 4 - j) + A((s * 0.98, 0, 0.30))
        m.add("Neck", blob("crust2", p, (0.42, 0.62, 0.52), seg=(4, 8), k=3.6, jag=0.10, seed=i, R=euler(z=-s * 14, y=s * 20), box=0.4) + spike("ash", p + A((s * 0.2, 0.2, 0.1)), p + A((s * 0.75, 0.75, 0.55)), 0.20, n=5, box=0.1))
    hd = P[4]
    m.joint("Head", "Neck", hd)
    c = hd + A((0, 0.30, -0.45))
    H = lambda g, **o: m.add("Head", g, **o)  # noqa: E731
    H(limb("crust", [c + A((0, 0.06, 0.85)), c + A((0, 0.10, 0.05)), c + A((0, 0.06, -0.85)), c + A((0, -0.05, -1.75))], [(0.80, 0.66), (1.10, 0.66), (0.88, 0.42), (0.40, 0.20)], n=11, sq=0.15, mid=1))
    H(plate("crust2", [(-0.70, 0.75), (0.70, 0.75), (1.00, 0.0), (0.66, -1.05), (0.30, -1.80), (-0.30, -1.80), (-0.66, -1.05), (-1.00, 0.0)], c + A((0, 0.58, 0)), (1, 0, 0), unit(A((0, 0.13, 1))), 0.10, 0.07, crown=0.26, box=0.6))
    H(seam([c + A((0, 0.98, 0.55)), c + A((0.12, 0.96, -0.1)), c + A((-0.08, 0.82, -0.75)), c + A((0.04, 0.50, -1.60))], 0.10, (0, 1, 0)))
    H(hull("ember", [c + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.80, -0.14, -0.10), (0.72, -0.14, -0.85), (0.30, -0.16, -1.68), (0.70, -0.46, -0.1), (0.26, -0.36, -1.55))], box=0) + hull("flame2", [c + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.5, -0.30, -0.10), (0.44, -0.30, -0.85), (0.14, -0.30, -1.50), (0.4, -0.52, -0.1), (0.1, -0.44, -1.40))], box=0))
    for s in (1, -1):
        H(teeth("bone", [c + A((s * 0.84, -0.18, -0.42)), c + A((s * 0.60, -0.18, -1.15)), c + A((s * 0.24, -0.18, -1.78))], (0, -1, -0.12), 0.52, 0.15, 7))
        for x, y, z, q in ((0.80, 0.26, -0.55, 1.0), (0.62, 0.30, -1.05, 0.66)):  # (two eyes a side)
            H(blob("dark", c + A((s * x, y, z)), (0.22 * q, 0.22 * q, 0.32 * q), seg=(4, 8), box=0) + blob("eye", c + A((s * (x + 0.08 * q), y, z - 0.05)), (0.17 * q, 0.13 * q, 0.24 * q), seg=(4, 8), box=0.5) + block("crust2", c + A((s * (x + 0.05), y + 0.22 * q, z)), (0.34 * q, 0.14, 0.66 * q), 0.04, euler(z=-s * 20, x=-8), box=0.1))
        # the crown: splashes that set in the air
        for i, (x, z, L) in enumerate(((0.30, 0.35, 1.25), (0.68, 0.45, 1.75), (1.00, 0.35, 1.30))):
            a = c + A((s * x, 0.52 - 0.15 * i, z))
            b_ = a + A((s * (0.25 + 0.42 * i), L, 0.95))
            H(horn("crust2", [a, lerp(a, b_, 0.5) + A((s * 0.14, -0.14, 0.12)), b_], 0.24, 0.03, n=6, mid=1, tip="ember", box=0.4))
        J = "Pulse%d" % (1 if s > 0 else 2)
        g0 = c + A((s * 0.86, 0.0, 0.48))
        m.joint(J, "Head", g0)
        for i in range(4):
            q = g0 + A((s * (1.20 - 0.10 * i), 0.90 - 0.62 * i, 0.95))
            m.add(J, spike("ember", g0 + A((0, 0.24 - 0.17 * i, 0)), q, 0.27, n=4, flat=0.35, box=0.3) + spike("flame2", g0 + A((s * 0.05, 0.24 - 0.17 * i, -0.05)), lerp(g0, q, 0.84) + A((s * 0.05, 0, -0.05)), 0.13, n=4, flat=0.35, box=0))
        # the side jaws
        J = "Mand" + ("R" if s > 0 else "L")
        a = c + A((s * 0.72, -0.34, -0.10))
        m.joint(J, "Head", a)
        m.add(J, horn("crust2", [a, a + A((s * 0.42, -0.30, -0.80)), a + A((s * 0.10, -0.42, -1.75))], 0.30, 0.05, n=7, mid=1, box=0.5) + teeth("bone", [a + A((s * 0.26, -0.24, -0.55)), a + A((s * 0.08, -0.36, -1.40))], (-s, 0.1, -0.1), 0.34, 0.11, 4))
    m.joint("Jaw", "Head", c + A((0, -0.40, 0.15)))
    m.add("Jaw", limb("crust", [c + A((0, -0.66, 0.30)), c + A((0, -0.95, -0.60)), c + A((0, -0.86, -1.50))], [(0.70, 0.24), (0.52, 0.22), (0.20, 0.15)], n=8, sq=0.3) + limb("ember", [c + A((0, -0.50, 0.2)), c + A((0, -0.76, -0.60)), c + A((0, -0.74, -1.35))], [(0.52, 0.14), (0.38, 0.12), (0.12, 0.08)], n=6, box=0)
          + both(G() + teeth("bone", [c + A((0.48, -0.74, -0.40)), c + A((0.16, -0.74, -1.42))], (0, 1, -0.1), 0.42, 0.13, 5)))
    for i, (x, z) in enumerate(((0.0, 0.25), (0.35, -0.3), (-0.32, -0.45))):  # (a beard of drips)
        p = c + A((x, -0.95, z))
        m.add("Jaw", limb("crust2", [p, p + A((0, -0.55 - 0.15 * i, 0.10))], [0.15, 0.10], n=5, box=0) + blob("flame", p + A((0, -0.62 - 0.15 * i, 0.10)), (0.10, 0.14, 0.10), seg=(3, 6), box=0))
    m.F.update(headc=c, headr=1.0)
    # badly hurt: the river runs out between the plates
    for i in range(5):
        J = "Seg%d" % (i + 1)
        a = m.joints[J]["at"]
        m.add(J, both(seam([a + A((0.35, 1.02 - 0.09 * i, 0.15)), a + A((0.72, 0.86 - 0.08 * i, 0.55)), a + A((0.52, 1.00 - 0.09 * i, 1.0))], 0.13, (0.4, 1, 0))), phase=2)
    m.add("Head", both(seam([c + A((0.30, 0.86, 0.5)), c + A((0.62, 0.70, -0.2)), c + A((0.46, 0.68, -0.95))], 0.11, (0.3, 1, 0))), phase=2)
    return m


@design("kk_glazier")
def _(k):
    """the warden of the Glasswood: a glassblower twice the height of his furnace door, a mirror where a face was, a
    pipe as long as a mast with a gather still glowing on it, and every window he ever made on his back (Rack)"""
    m = someone(k, hip=3.45, knee=1.84, sh=(1.18, 5.62, 0.02), el=(1.72, 4.38, 0.06), wr=(1.52, 3.36, -0.72), neck=5.92, head=6.70, hr=0.50, st=0.50, chest=(0.80, 0.54), waist=(0.50, 0.38), thigh=0.34, mirror=(206, 224, 232), flesh="under", hand="leather", leather=(112, 78, 56))
    F = m.F
    h = F["hipy"]
    m.solid |= {"mirror"}
    T = lambda g, **o: m.add("Torso", g, gear=True, **o)  # noqa: E731
    T(robe("cloth", "copper2", "cloth2", [(0.42, 1.30), (1.40, 1.06), (2.60, 0.80), (3.42, 0.60), (4.10, 0.66), (4.95, 0.92), (5.62, 0.66)]))
    # the apron: thick hide, scorched in a fan, tools through its belt
    T(plate("leather", [(-0.72, 5.20), (0.72, 5.20), (0.62, 3.70), (0.98, 0.95), (0.0, 0.62), (-0.98, 0.95), (-0.62, 3.70)], (0, 0, -0.98), (1, 0, 0), unit(A((0, 1, 0.115))), 0.07, 0.04, edge="copper2", edge_w=0.08, box=0.7))
    for i in range(5):
        a = -36 + 18 * i
        p = A((sn(a) * 0.35, 2.0, -1.17))
        T(seam([p, p + A((sn(a) * 0.45, -0.42, -0.06)), p + A((sn(a) * 0.72, -0.86, -0.10))], 0.05))
    T(band("copper", (0, 3.50, -0.04), 0.70, 0.66, 0.20, 0.06, n=12, box=0.3))
    for x, L in ((-0.46, 0.95), (-0.26, 0.72), (0.42, 0.88)):  # (shears, a paddle, a jack)
        T(limb("lead" if False else "char", [(x, 3.66, -0.78), (x * 1.05, 3.60 - L, -0.92)], [0.055, 0.075], n=5, box=0.1) + ring("copper", (x, 3.78, -0.77), 0.11, 0.035, n=8, axis=(0, 0, 1), box=0))
    # shoulders: two half globes of blown glass with a fire in each
    for s in (1, -1):
        q = A((s * 1.26, 5.78, 0.04))
        T(blob("ember", q, (0.46, 0.40, 0.46), seg=(5, 9), box=0.2) + blob("flame2", q + A((0, 0.06, -0.06)), (0.34, 0.32, 0.38), seg=(4, 8), box=0) + lathe("copper", [(-0.30, 0.66), (-0.16, 0.72), (-0.02, 0.66)], n=12, at=q, R=euler(z=-s * 12), box=0.4))
        for a in range(0, 360, 45):
            T(limb("copper2", [q + A((sn(a) * 0.64, -0.06, -cs(a) * 0.64)), q + A((sn(a) * 0.46, 0.36, -cs(a) * 0.46)), q + A((0, 0.58, 0))], [0.05, 0.05, 0.05], n=4, sq=0, box=0))
    m.pair("Arm", limb("cloth", [F["sh"], lerp(F["sh"], F["el"], 0.5), F["el"]], [0.38, 0.37, 0.30], n=9, mid=1, box=0.9), gear=True)
    m.pair("Fore", limb("leather", [F["el"], F["wr"]], [0.29, 0.40], n=9, box=0.9, cap=(0.3, 0.05)) + ring("copper", F["wr"], 0.39, 0.06, n=10, axis=unit(F["wr"] - F["el"]), box=0) + ring("copper2", lerp(F["el"], F["wr"], 0.4), 0.35, 0.05, n=10, axis=unit(F["wr"] - F["el"]), box=0), gear=True)
    # THE MIRROR: an oval of silvered glass in a copper frame, cracked from one corner; behind it a hood of cloth
    c = A((0, 6.74, -0.06))
    H = lambda g, **o: m.add("Head", g, gear=True, **o)  # noqa: E731
    H(limb("cloth3", [c + A((0, -0.72, 0.22)), c + A((0, 0.0, 0.26)), c + A((0, 0.62, 0.28)), c + A((0, 1.08, 0.62))], [(0.60, 0.50), (0.76, 0.62), (0.56, 0.50), (0.10, 0.10)], n=11, mid=1, box=1.0))
    oval = [(sn(a) * 0.56, cs(a) * 0.80) for a in range(0, 360, 30)]
    H(plate("mirror", oval, c + A((0, 0, -0.46)), (1, 0, 0), unit(A((0, 1, 0.06))), 0.05, 0.05, edge="copper", edge_w=0.13, crown=0.07, box=0.8))
    for i in range(12):
        a = 30 * i + 15
        H(spike("copper", c + A((sn(a) * 0.60, cs(a) * 0.84, -0.44)), c + A((sn(a) * (0.86 + 0.16 * (i % 2)), cs(a) * (1.12 + 0.18 * (i % 2)), -0.38)), 0.09, n=4, flat=0.5, box=0.1))
    H(limb("dark", [c + A((0.40, 0.44, -0.56)), c + A((0.12, 0.20, -0.59)), c + A((0.02, -0.18, -0.59)), c + A((-0.22, -0.40, -0.57))], [0.012, 0.028, 0.022, 0.008], n=4, sq=0, box=0) + limb("dark", [c + A((0.12, 0.20, -0.59)), c + A((-0.20, 0.30, -0.58)), c + A((-0.40, 0.18, -0.55))], [0.022, 0.018, 0.008], n=4, sq=0, box=0))
    for s in (1, -1):  # (two coals behind the silver)
        H(blob("eye", c + A((s * 0.21, 0.10, -0.555)), (0.105, 0.055, 0.03), seg=(3, 7), box=0.4))
    # THE RACK: a fan of nine windows
    r0 = A((0, 5.25, 0.86))
    m.joint("Rack", "Torso", r0)
    pal = ["pane1", "pane2", "pane3", "pane4", "pane1", "pane4", "pane3", "pane2", "pane1"]
    for i in range(9):
        a = -88 + 22 * i
        L = (2.5, 3.1, 3.6, 4.0, 4.4, 4.0, 3.6, 3.1, 2.5)[i]
        U, V = A((cs(a), -sn(a), 0)), unit(A((sn(a), cs(a), 0.18)))
        o = r0 + A((0, 0, 0.10 + 0.05 * (i % 2)))
        w_ = 0.52
        shape = [(-0.16, 0.55), (0.16, 0.55), (w_, L * 0.72), (w_ * 0.62, L * 0.92), (0, L), (-w_ * 0.62, L * 0.92), (-w_, L * 0.72)]
        m.add("Rack", plate("char", shape, o, U, V, 0.05, 0.02, edge="copper2", edge_w=0.07, box=0.6), gear=True)
        N = np.cross(U, V)
        up_, mid_ = [(-w_ * 0.72, L * 0.70), (w_ * 0.72, L * 0.70), (w_ * 0.42, L * 0.87), (0, L * 0.93), (-w_ * 0.42, L * 0.87)], [(-0.12, 0.72), (0.12, 0.72), (w_ * 0.70, L * 0.65), (-w_ * 0.70, L * 0.65)]
        for z in (0.07, -0.07):
            m.add("Rack", plate(pal[i], mid_, o + N * z, U, V, 0.012, 0.01, box=0) + plate(pal[(i + 3) % 9], up_, o + N * z, U, V, 0.012, 0.01, box=0), gear=True)
        m.add("Rack", blob("hot", o - unit(A((0, 0, 1))) * 0.10 + V * L * 0.80, (0.09, 0.09, 0.04), seg=(3, 6), box=0), gear=True)
    m.add("Rack", blob("copper", r0, (0.52, 0.52, 0.26), seg=(5, 10), box=0.3) + blob("ember", r0 + A((0, 0, 0.18)), (0.30, 0.30, 0.16), seg=(4, 8), box=0), gear=True)
    # THE PIPE and its gather (Blow: it swells as he blows)
    R = euler(x=-58, z=-10)
    gp = F["grip"]
    g = limb("copper2", [(0, -2.2, 0), (0, 3.9, 0)], [0.10, 0.085], n=7, box=0.9) + ring("copper", (0, -2.2, 0), 0.11, 0.05, n=8, box=0) + limb("rope", [(0, -0.7, 0), (0, 0.7, 0)], 0.13, n=7, box=0.1) + limb("ember", [(0, 3.4, 0), (0, 3.95, 0)], [0.10, 0.13], n=7, box=0)
    m.add("ForeR", g.turn(R).move(gp), gear=True)
    q = gp + R @ A((0, 3.95, 0))
    m.joint("Blow", "ForeR", q)
    m.add("Blow", (blob("ember", (0, 0.50, 0), (0.50, 0.58, 0.50), seg=(6, 10), box=0.6) + blob("flame", (0, 0.56, -0.02), (0.44, 0.56, 0.52), seg=(5, 9), box=0) + blob("hot", (0.06, 0.62, -0.10), (0.30, 0.42, 0.46), seg=(5, 8), box=0)).turn(R).move(q), gear=True)
    # the left hand: a long splinter he uses for a knife
    kn = plate("pane2", [(0, 0.1), (0.20, 0.35), (0.13, 1.3), (0.0, 2.3), (-0.12, 1.2), (-0.17, 0.3)], (0, 0, 0), (0, 0, -1), UP, 0.05, 0.05, box=0.7) + limb("rope", [(0, -0.35, 0), (0, 0.2, 0)], 0.09, n=6, box=0.1)
    m.add("ForeL", kn.turn(euler(x=-70)).move(gp * A((-1, 1, 1))), gear=True)
    # badly hurt: the mirror is in pieces, and there is the furnace
    m.add("Head", both(spike("flame2", c + A((0.10, 0.05, -0.58)), c + A((0.62, 0.62, -0.70)), 0.10, n=4, flat=0.4, box=0.1) + spike("ember", c + A((0.10, -0.05, -0.58)), c + A((0.58, -0.62, -0.68)), 0.12, n=4, flat=0.4, box=0.1)) + blob("hot", c + A((0, 0.02, -0.56)), (0.17, 0.24, 0.08), seg=(4, 8), box=0.2), gear=True, phase=2)
    T(seam([(-0.55, 4.9, -0.70), (-0.15, 4.4, -0.80), (-0.35, 3.9, -0.72)], 0.09) + seam([(0.60, 4.7, -0.66), (0.25, 4.2, -0.78), (0.45, 3.8, -0.70)], 0.09), phase=2)
    return m


# ══ THE BOSSES ═══════════════════════════════════════════════════════════════
@design("kk_thrum")
def _(k):
    """THRUM, THE LAST DRUMMER: a man as wide as a door who burned where he sat and went on playing. His robe is burned
    off to the waist, a copper mask of a sleeping face hangs where his was, half of the great drum is still strapped
    to his back, and the two mallets are harbor stones roped to beams"""
    m = someone(k, hip=2.70, knee=1.44, sh=(1.52, 4.98, 0.02), el=(2.16, 3.78, 0.10), wr=(1.86, 2.86, -0.80), neck=5.24, head=6.00, hr=0.54, st=0.66, chest=(1.20, 0.80), waist=(0.78, 0.60), thigh=0.46, char=(56, 48, 52), charlit=(84, 70, 70), flesh="char", hand="charlit")
    F = m.F
    h = F["hipy"]
    T = lambda g, **o: m.add("Torso", g, gear=True, **o)  # noqa: E731
    # the body: burned muscle, split like bark
    for s in (1, -1):
        T(blob("charlit", (s * 0.56, h + 1.62, -0.62), (0.60, 0.44, 0.30), seg=(5, 9), k=2.8, jag=0.05, seed=3, box=0.4))
        T(blob("charlit", (s * 1.06, h + 2.20, 0.02), (0.62, 0.46, 0.62), seg=(5, 9), k=2.8, jag=0.05, seed=5, box=0.5))
        for i in range(3):
            T(blob("charlit", (s * 0.26, h + 1.06 - 0.34 * i, -0.60 + 0.03 * i), (0.26, 0.17, 0.16), seg=(4, 7), k=3, box=0.1))
    T(seam([(0.0, h + 2.02, -0.76), (0.05, h + 1.60, -0.94), (-0.05, h + 1.20, -0.84), (0.03, h + 0.60, -0.74), (0, h + 0.20, -0.66)], 0.11))
    T(both(seam([(0.08, h + 1.30, -0.88), (0.50, h + 1.16, -0.86), (0.98, h + 1.34, -0.62), (1.16, h + 1.60, -0.40)], 0.085)))
    # what is left of the robe: a skirt of heavy cloth, its edge still burning; copper and rope at the waist
    T(robe("cloth", "ember", "cloth3", [(0.30, 1.52), (1.00, 1.36), (1.90, 1.14), (2.70, 0.92), (2.98, 0.88)], sz=0.86, n=14))
    T(fan_(("cloth3", "cloth"), 11, h + 0.32, 0.98, 0.84, 1.55, 0.62, 0.32, edge="copper2", edge_w=0.05, vary=0.22, off_=8, box=0.4))
    T(band("rope", (0, h + 0.36, 0), 1.02, 0.90, 0.20, 0.10, n=14, box=0.3) + band("rope", (0, h + 0.14, 0), 1.06, 0.94, 0.20, 0.10, n=14, box=0) + band("copper", (0, h + 0.25, -0.02), 1.12, 1.00, 0.10, 0.05, n=14, box=0))
    for i, a in enumerate((-46, -16, 16, 46)):  # (four little copper drums on his belt: the four he answers to)
        c = A((sn(a) * 1.16, h - 0.10, -cs(a) * 1.04))
        T(lathe("copper", [(-0.36, 0.12), (-0.22, 0.28), (0.10, 0.31), (0.16, 0.33), (0.22, 0.31)], n=9, at=c, box=0.2) + lathe("bone", [(0.20, 0.29), (0.25, 0.27)], n=9, at=c, box=0.1))
    # THE HALF DRUM on his back: staves, hoops, a torn skin
    dc = A((0, h + 1.55, 0.95))
    staves = 12
    for i in range(staves):
        a = -84 + 168 / (staves - 1) * i
        top = (2.55, 2.9, 3.2, 3.3, 3.05, 3.4, 3.2, 3.45, 3.1, 2.9, 3.05, 2.6)[i]
        P = [(sn(a) * 1.30, 0.20, cs(a) * 0.98), (sn(a) * 1.58, 1.55, cs(a) * 1.22), (sn(a) * 1.36, top, cs(a) * 1.02)]
        o = dc - A((0, 1.55, 0.20))
        w_ = 0.21
        u = A((cs(a), 0, -sn(a)))
        n_ = A((sn(a), 0, cs(a)))
        for p0, p1 in zip(P, P[1:]):
            p0, p1 = o + A(p0), o + A(p1)
            T(hull("wood" if i % 2 else "leather", [p + u * x + n_ * z for p in (p0, p1) for x in (-w_, w_) for z in (-0.07, 0.07)], tone=1.0 - 0.06 * (i % 3), box=0.35))
    for y, rx, rz in ((0.62, 1.50, 1.14), (2.35, 1.56, 1.20)):
        P = [dc + A((sn(a) * rx, y - 1.55, cs(a) * rz - 0.20)) for a in range(-84, 85, 21)]
        T(limb("copper2", P, [0.11] * len(P), n=5, box=0.1))
    for i in range(7):  # (rope lacing, up and down)
        a = -72 + 24 * i
        q0, q1 = dc + A((sn(a) * 1.54, -0.90, cs(a) * 1.18 - 0.18)), dc + A((sn(a + 12) * 1.60, 0.78, cs(a + 12) * 1.24 - 0.18))
        T(limb("rope", [q0, q1], 0.05, n=4, box=0))
    T(both(limb("rope", [(0.95, h + 0.75, 0.62), (1.05, h + 1.6, -0.55), (0.86, h + 2.36, -0.42), (0.80, h + 2.52, 0.40)], [0.10, 0.10, 0.10, 0.10], n=6, mid=1, box=0.1)))
    # the arms: burned black, rope wound round them, hot at the elbow
    sh, el, wr = F["sh"], F["el"], F["wr"]
    m.pair("Arm", limb("char", [sh, lerp(sh, el, 0.45), el], [0.50, 0.50, 0.36], n=9, mid=1, box=0.9) + blob("charlit", lerp(sh, el, 0.35) + A((0.10, 0.04, -0.10)), (0.44, 0.46, 0.42), seg=(5, 8), k=2.6, jag=0.05, box=0.2) + blob("ember", el, (0.37, 0.18, 0.37), seg=(3, 8), box=0), gear=True)
    fd = unit(wr - el)
    m.pair("Fore", limb("char", [el, lerp(el, wr, 0.45), wr], [0.37, 0.46, 0.34], n=9, mid=1, box=0.9) + join([ring("rope", lerp(el, wr, u), 0.47 - 0.10 * abs(u - 0.45), 0.065, n=10, axis=fd + A((0.12 * (-1) ** i, 0, 0)), box=0.05) for i, u in enumerate((0.24, 0.38, 0.52, 0.66, 0.80))]), gear=True)
    # THE MASK: a broad copper face asleep; behind it the head is a coal with a mane of fire
    c = A((0, 6.02, -0.06))
    H = lambda g, **o: m.add("Head", g, gear=True, **o)  # noqa: E731
    H(blob("char", c + A((0, 0.02, 0.12)), (0.62, 0.68, 0.60), seg=(6, 10), k=2.6, jag=0.05, seed=4, box=1.0) + blob("ember", c + A((0, 0.0, -0.20)), (0.62, 0.68, 0.34), seg=(5, 9), box=0))
    face = [(-0.50, 0.66), (0.0, 0.82), (0.50, 0.66), (0.68, 0.16), (0.60, -0.36), (0.28, -0.78), (0, -0.88), (-0.28, -0.78), (-0.60, -0.36), (-0.68, 0.16)]
    H(plate("copper", face, c + A((0, 0, -0.56)), (1, 0, 0), UP, 0.07, 0.06, edge="copper2", edge_w=0.09, crown=0.20, box=0.9))
    z = -0.80
    for s in (1, -1):  # (two long shut lids, light under them; the brows; a slow mouth)
        H(limb("flame2", [c + A((s * 0.12, 0.08, z)), c + A((s * 0.30, 0.01, z)), c + A((s * 0.48, 0.09, z + 0.10))], [0.02, 0.05, 0.02], n=4, sq=0, box=0.1) + limb("copper", [c + A((s * 0.10, 0.17, z + 0.02)), c + A((s * 0.30, 0.14, z - 0.02)), c + A((s * 0.52, 0.18, z + 0.12))], [0.05, 0.085, 0.04], n=5, sq=0, box=0) + limb("copper2", [c + A((s * 0.06, 0.34, z + 0.02)), c + A((s * 0.34, 0.42, z + 0.05)), c + A((s * 0.58, 0.28, z + 0.18))], [0.06, 0.07, 0.03], n=5, sq=0, box=0))
        H(limb("verd", [c + A((s * 0.30, -0.12, z + 0.02)), c + A((s * 0.32, -0.46, z + 0.08)), c + A((s * 0.26, -0.74, z + 0.20))], [0.05, 0.035, 0.015], n=4, sq=0, box=0))
        H(ring("copper2", c + A((s * 0.72, -0.20, -0.30)), 0.17, 0.045, n=9, axis=(1, 0, 0), box=0))
    H(limb("dark", [c + A((-0.20, -0.42, z + 0.05)), c + A((0, -0.46, z + 0.01)), c + A((0.20, -0.42, z + 0.05))], [0.02, 0.045, 0.02], n=4, sq=0, box=0) + gem("verd", c + A((0, 0.60, z + 0.06)), 0.22, 0.30, n=6, box=0))
    for i in range(9):
        a = -100 + 25 * i
        p = c + A((sn(a) * 0.50, cs(a) * 0.52 + 0.06, 0.22))
        H(X.fire(p, 0.95 + 0.35 * cs(a), 0.26, 2, (sn(a) * 0.75, cs(a) * 0.2 - 0.15, 0.95), "flame", "flame2", i))
    H(lathe("copper2", [(0.60, 0.60), (0.72, 0.62), (0.80, 0.52)], n=10, at=c + A((0, 0, 0.10)), box=0.1))
    # THE MALLETS: a beam, rope, a harbor stone with a green copper ring
    def mallet():
        g = limb("wood", [(0, -0.75, 0), (0, 2.1, 0)], [0.13, 0.11], n=6, box=0.8)
        g = g + blob("stone", (0, 2.55, 0), (0.74, 0.60, 0.74), seg=(6, 9), k=3.2, jag=0.06, seed=8, box=1.0) + ring("verd", (0, 2.55, 0), 0.74, 0.11, n=12, w=0.20, box=0.1)
        g = g + join([limb("rope", [(sn(a) * 0.12, 1.75, cs(a) * 0.12), (sn(a) * 0.62, 2.28, cs(a) * 0.62), (sn(a) * 0.70, 2.56, cs(a) * 0.70), (sn(a) * 0.40, 3.02, cs(a) * 0.40), (0, 3.14, 0)], [0.05, 0.06, 0.06, 0.06, 0.05], n=4, sq=0, box=0) for a in (20, 110, 200, 290)])
        return g + seam([(0.20, 2.86, -0.62), (0.05, 2.55, -0.74), (0.28, 2.25, -0.64)], 0.07)
    m.slots["stone"] = (132, 138, 140)
    m.add("ForeR", mallet().turn(euler(x=-30, z=-8)).move(F["grip"]), gear=True)
    m.add("ForeL", mallet().turn(euler(x=-30, z=8)).move(F["grip"] * A((-1, 1, 1))), gear=True)
    # badly hurt: the mask has split and his chest is a furnace door
    H(seam([c + A((0.10, 0.80, z + 0.06)), c + A((-0.06, 0.42, z - 0.05)), c + A((0.12, 0.05, z - 0.07)), c + A((-0.04, -0.40, z - 0.03)), c + A((0.06, -0.84, z + 0.2))], 0.075), phase=2)
    T(core((0, h + 1.52, -0.80), (0.36, 0.46, 0.24)) + both(seam([(0.30, h + 1.80, -0.92), (0.72, h + 2.02, -0.76), (1.10, h + 2.30, -0.50)], 0.10)), phase=2)
    return m


@design("kk_bellows")
def _(k):
    """OLD BELLOWS: the mountain, sitting up. He comes out of the lava at the waist: a chest that is a pair of bellows
    (Chest rises and falls; Rib1..3R/L swing open on the fire in him, Heart), two hollow horns that smoke, a beard of
    slow lava, arms like headlands. A street of Lowharbor still stands on his left shoulder: that is how big he is"""
    m = new(k, fold=(116, 58, 46), fold2=(80, 40, 38), stone=(150, 142, 134), stone2=(118, 112, 112), roof=(74, 100, 108), moss=(86, 112, 82))
    m.joint("Torso", None, (0, 0.6, 0.2))
    T = lambda g, **o: m.add("Torso", g, **o)  # noqa: E731
    # the seat: a skirt of slabs the lava laps at
    T(lathe("crust", [(-0.60, 2.70), (0.10, 2.62), (0.70, 2.10), (1.30, 1.72), (1.70, 1.60)], n=13, sz=0.86, at=(0, 0, 0.35), box=1.0))
    rng = random.Random(7)
    for i in range(13):
        a = 27.7 * i + 6
        q = 0.75 + 0.45 * rng.random()
        c = A((sn(a) * 2.45, 0.10 + 0.25 * q, 0.35 - cs(a) * 2.12))
        T(blob("crust2" if i % 3 else "crust", c, (0.62 * q, 0.72 * q, 0.50 * q), seg=(4, 8), k=3.6, jag=0.10, seed=i, R=euler(y=-a, x=-16), box=0.5))
    for i in range(9):
        a = 40 * i + 14
        T(seam([A((sn(a) * r, y, 0.35 - cs(a) * r * 0.86)) for r, y in ((1.72, 1.35), (1.98, 0.95), (2.30, 0.62), (2.72, 0.05))], 0.10, A((sn(a), 0.4, -cs(a)))))
    # the folds of the bellows: pleats of hide with fire in the creases
    for i in range(4):
        y, r = 1.62 + 0.42 * i, 1.62 + 0.05 * i
        T(lathe("fold" if i % 2 else "fold2", [(y - 0.02, r * 0.90), (y + 0.21, r * 1.10), (y + 0.44, r * 0.90)], n=13, sz=0.84, at=(0, 0, 0.32), box=0.7))
        T(lathe("ember", [(y - 0.07, r * 0.925), (y + 0.03, r * 0.93)], n=13, sz=0.84, at=(0, 0, 0.32), box=0))
    # THE CHEST: goes up as he breathes in
    m.joint("Chest", "Torso", (0, 2.6, 0.3))
    Ch = lambda g, **o: m.add("Chest", g, **o)  # noqa: E731
    Ch(limb("crust", [(0, 2.70, 0.62), (0, 3.60, 0.66), (0, 4.80, 0.62), (0, 5.70, 0.55), (0, 6.15, 0.45)], [(1.55, 1.05), (1.98, 1.20), (2.30, 1.28), (1.95, 1.12), (0.90, 0.76)], n=14, sq=0.1, mid=1, box=1.0))
    # inside it: the furnace, and the heart on a joint of its own
    Ch(blob("dark", (0, 4.05, -0.10), (1.42, 1.52, 0.92), seg=(5, 10), k=2.6, box=0) + blob("ember", (0, 3.95, -0.34), (1.18, 1.30, 0.86), seg=(5, 10), k=2.4, box=0.2))
    m.joint("Heart", "Chest", (0, 3.95, -0.70))
    m.add("Heart", blob("flame", (0, 3.95, -0.72), (0.78, 0.92, 0.62), seg=(5, 10), box=0.5) + blob("flame2", (0, 3.98, -0.98), (0.56, 0.70, 0.44), seg=(5, 9), box=0) + blob("hot", (0, 4.02, -1.16), (0.36, 0.46, 0.32), seg=(5, 9), box=0.2)
          + join([limb("crust", [A((sn(a) * 0.72, 3.95 + cs(a) * 0.86, -0.92)), A((sn(a) * 0.36, 3.95 + cs(a) * 0.44, -1.40))], [0.13, 0.05], n=5, box=0) for a in (20, 95, 150, 215, 290)]))
    # the ribs: slabs like the staves of a boat, three a side, hinged at his flank
    for i, (y, L, hgt) in enumerate(((5.02, 1.0, 0.40), (4.12, 1.06, 0.44), (3.20, 0.98, 0.40))):
        for s, S in ((1, "R"), (-1, "L")):
            J = "Rib%d%s" % (i + 1, S)
            root = A((s * 1.92 * L, y, 0.02))
            m.joint(J, "Chest", root)
            P = [root, A((s * 1.72 * L, y - 0.08, -0.84)), A((s * 1.05 * L, y - 0.18, -1.44)), A((s * 0.16, y - 0.26, -1.62))]
            g = G()
            for a_, b_ in zip(P, P[1:]):
                u = unit(b_ - a_)
                n_ = unit(np.cross(u, UP)) * (-s)
                g = g + hull("crust2" if i != 1 else "crust", [p + UP * yy + n_ * z for p, q in ((a_, 1.0), (b_, 1.0)) for yy in (-hgt, hgt) for z in (-0.16, 0.20)], box=0.7)
                g = g + hull("ash", [p + UP * yy + n_ * z for p in (lerp(a_, b_, 0.06), lerp(a_, b_, 0.94)) for yy in (hgt * 0.50, hgt * 0.92) for z in (0.16, 0.30)], tone=0.9, box=0.1)
            for q in (0.34, 0.80):  # (drips over the lip, a crack along it)
                p = lerp(P[1], P[3], q) - UP * hgt * 0.8
                g = g + limb("crust", [p, p - UP * (0.26 + 0.12 * ((i + int(q * 9)) % 3))], [0.13, 0.09], n=5, box=0)
            g = g + limb("flame", [lerp(P[1], P[2], 0.1) + A((s * 0.10, -0.06, -0.20)), P[2] + A((s * 0.04, 0.10, -0.24)), lerp(P[2], P[3], 0.5) + A((0, -0.10, -0.24)), P[3] + A((s * 0.1, 0.04, -0.22))], [0.03, 0.075, 0.07, 0.03], n=4, sq=0, box=0)  # (one color: a mesh for each would be too many)
            m.add(J, g)
    # a yoke of rock over it, basalt pipes down his back, two copper valves the Deepwrights bolted on (ValveR, ValveL)
    for s, S in ((1, "R"), (-1, "L")):
        Ch(blob("crust2", (s * 1.52, 5.72, 0.12), (1.22, 0.62, 1.10), seg=(6, 10), k=3.0, jag=0.07, seed=3 + s, box=0.9))
        Ch(blob("crust", (s * 2.46, 5.52, 0.18), (0.98, 0.78, 1.02), seg=(6, 10), k=3.0, jag=0.08, seed=6 + s, box=0.8))
        c = A((s * 0.98, 5.72, -1.02))
        J = "Valve" + S
        m.joint(J, "Chest", c)
        m.add(J, lathe("copper2", [(-0.30, 0.24), (0.10, 0.24), (0.14, 0.34), (0.26, 0.34)], n=10, R=basis((0, 0, -1)), at=c, box=0.3) + ring("copper", c + A((0, 0, -0.40)), 0.44, 0.08, n=12, axis=(0, 0, 1), box=0.4) + join([limb("copper", [c + A((0, 0, -0.40)), c + A((sn(a) * 0.44, cs(a) * 0.44, -0.40))], 0.055, n=5, box=0) for a in range(0, 360, 60)]) + blob("verd", c + A((0, 0, -0.44)), 0.13, seg=(3, 7), box=0))
    for i in range(9):
        a = 180 + (-64 + 16 * i)
        q = 0.8 + 0.9 * ((i * 5) % 4) / 3
        p = A((sn(a) * 1.95, 3.0, 0.62 - cs(a) * 1.06))
        Ch(limb("char" if i % 2 else "crust2", [p, p + A((sn(a) * 0.25, 2.6 + q, 0.35))], [0.36, 0.33], n=6, sq=0, cap=(0, 0.02), box=0.6))
    # LOWHARBOR on the left shoulder: five houses, a bell tower, steps, and three windows with a light
    base = A((-2.40, 6.22, 0.16))
    Ch(blob("stone2", base - A((0, 0.06, 0)), (0.92, 0.20, 0.92), seg=(4, 9), k=3.4, jag=0.05, box=0.3))
    for x, z, w_, h_, d_, r_ in ((-0.45, -0.42, 0.40, 0.46, 0.36, 8), (0.10, -0.52, 0.36, 0.60, 0.34, -6), (0.52, -0.20, 0.34, 0.42, 0.40, 14), (-0.55, 0.12, 0.38, 0.56, 0.40, -10), (0.05, 0.10, 0.42, 0.40, 0.36, 4)):
        R = euler(y=r_, z=5)
        p = base + A((x, 0.10 + h_ / 2, z))
        Ch(block("stone", p, (w_, h_, d_), 0.02, R, box=0.4) + hull("roof", [p + R @ A(q) for q in ((-w_ * 0.60, h_ / 2, -d_ * 0.6), (w_ * 0.60, h_ / 2, -d_ * 0.6), (-w_ * 0.60, h_ / 2, d_ * 0.6), (w_ * 0.60, h_ / 2, d_ * 0.6), (-w_ * 0.5, h_ / 2 + 0.26, 0), (w_ * 0.5, h_ / 2 + 0.26, 0))], box=0.2))
        for qx in (-0.22, 0.22):
            Ch(block("flame2" if (x > 0.3 or z > 0.05) else "dark", p + R @ A((w_ * qx, 0.02, -d_ / 2 - 0.005)), (0.07, 0.13, 0.03), 0, R, box=0))
    p = base + A((0.42, 0.05, 0.42))
    Ch(lathe("stone", [(0, 0.24), (1.05, 0.19), (1.08, 0.25), (1.16, 0.25)], n=8, at=p, box=0.6) + join([limb("stone2", [p + A((sn(a) * 0.19, 1.16, cs(a) * 0.19)), p + A((sn(a) * 0.19, 1.46, cs(a) * 0.19))], 0.04, n=4, box=0) for a in (45, 135, 225, 315)]) + lathe("roof", [(1.44, 0.29), (1.52, 0.28), (1.86, 0.03)], n=8, at=p, box=0.2) + lathe("copper", [(1.18, 0.10), (1.30, 0.07), (1.36, 0.03)], n=7, at=p, box=0))
    for a, L in ((-40, 0.9), (30, 0.7), (100, 1.1)):
        q = base + A((sn(a) * 0.86, -0.05, -cs(a) * 0.86))
        Ch(limb("moss", [q, q + A((sn(a) * 0.12, -L * 0.5, -cs(a) * 0.12)), q + A((sn(a) * 0.12, -L, -cs(a) * 0.12))], [0.12, 0.09, 0.03], n=5, box=0))
    # THE HEAD: low between the shoulders, an old man's: heavy lids, a beard that runs
    m.joint("Head", "Chest", (0, 6.10, -0.10))
    c = A((0, 6.92, -0.62))
    H = lambda g, **o: m.add("Head", g, **o)  # noqa: E731
    H(limb("crust", [c + A((0, -0.95, 0.45)), c + A((0, -0.35, 0.12)), c + A((0, 0.40, 0.14)), c + A((0, 0.98, 0.34))], [(0.72, 0.62), (0.98, 0.92), (0.96, 0.90), (0.56, 0.56)], n=11, sq=0.25, mid=1, box=1.0))
    H(hull("crust2", [c + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.20, 0.40, -0.98), (0.98, 0.46, -0.66), (0.20, 0.62, -0.96), (1.02, 0.78, -0.52), (0.10, 0.50, -0.70), (0.94, 0.60, -0.10))], box=0.6))
    for s in (1, -1):
        H(blob("crust2", c + A((s * 0.62, -0.10, -0.72)), (0.36, 0.26, 0.30), seg=(4, 8), k=3, jag=0.06, seed=2, box=0.2))
        H(blob("dark", c + A((s * 0.46, 0.22, -0.78)), (0.30, 0.19, 0.18), seg=(4, 8), box=0) + hull("eye", [c + A((s * x, y, -0.97 + 0.12 * x)) for x, y in ((0.24, 0.16), (0.44, 0.27), (0.68, 0.21), (0.62, 0.12), (0.40, 0.10))] + [c + A((s * 0.45, 0.18, -0.7))], box=0.5) + limb("ember", [c + A((s * 0.24, 0.10, -0.98)), c + A((s * 0.44, 0.03, -0.98)), c + A((s * 0.70, 0.10, -0.90))], [0.03, 0.05, 0.03], n=4, sq=0, box=0))
        # the horns the mountain is named for: hollow, ringed, lit from inside
        P = [c + A((s * 0.78, 0.62, 0.10)), c + A((s * 1.62, 0.92, 0.22)), c + A((s * 2.12, 1.62, 0.10)), c + A((s * 1.92, 2.52, -0.22))]
        H(limb("crust2", P, [0.44, 0.40, 0.31, 0.23], n=9, sq=0, mid=2, cap=(0.3, 0.02), box=0.8))
        for q in (0.5, 1.2, 1.9, 2.5):
            j = min(int(q), 2)
            pq = lerp(P[j], P[j + 1], q - j)
            H(ring("ash", pq, (0.44, 0.40, 0.31, 0.23)[j] * 1.04 - 0.05 * (q - j), 0.07, n=9, axis=unit(P[j + 1] - P[j]), box=0.05))
        d = unit(P[3] - P[2])
        H(blob("flame", P[3] + d * 0.02, (0.17, 0.06, 0.17), seg=(3, 7), R=basis(d), box=0.2) + ring("char", P[3], 0.22, 0.06, n=9, axis=d, box=0))
        m.point("Chim" + ("R" if s > 0 else "L"), "Head", P[3] + d * 0.2)
    # (what burns on his crown)
    H(lathe("crust2", [(0.86, 0.66), (1.16, 0.52), (1.24, 0.44), (1.10, 0.30)], n=10, at=c + A((0, 0, 0.30)), cap=(True, False), box=0.4) + blob("flame", c + A((0, 1.16, 0.30)), (0.36, 0.06, 0.36), seg=(3, 9), box=0.1) + blob("hot", c + A((0, 1.20, 0.30)), (0.20, 0.05, 0.20), seg=(3, 8), box=0))
    # the jaw and its beard
    m.joint("Jaw", "Head", c + A((0, -0.40, 0.10)))
    J = lambda g, **o: m.add("Jaw", g, **o)  # noqa: E731
    J(limb("crust", [c + A((0, -0.62, 0.20)), c + A((0, -0.82, -0.40)), c + A((0, -0.86, -0.82))], [(0.86, 0.34), (0.74, 0.30), (0.46, 0.24)], n=9, sq=0.3, mid=1, box=0.8))
    J(hull("ember", [c + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.62, -0.46, -0.52), (0.30, -0.48, -1.00), (0.58, -0.58, -0.56), (0.28, -0.60, -1.02), (0.5, -0.5, 0.1))], box=0.1))
    H(hull("dark", [c + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.66, -0.30, -0.70), (0.28, -0.32, -0.98), (0.62, -0.50, -0.62), (0.26, -0.52, -0.92), (0.5, -0.4, 0.1))], box=0))
    for i, x in enumerate((-0.58, -0.36, -0.13, 0.13, 0.36, 0.58)):
        L = (1.15, 1.75, 2.25, 2.10, 1.60, 1.05)[i]
        p = c + A((x, -0.78, -0.96 + 0.45 * abs(x)))
        J(limb("crust2", [p, p + A((x * 0.12, -L * 0.45, -0.18)), p + A((x * 0.10, -L, -0.10))], [0.21, 0.18, 0.11], n=6, mid=1, box=0.35) + limb("ember", [p + A((0, -0.05, -0.17)), p + A((x * 0.12, -L * 0.45, -0.34)), p + A((x * 0.10, -L * 0.95, -0.18))], [0.07, 0.08, 0.05], n=4, sq=0, box=0) + limb("flame2", [p + A((0, -0.15, -0.21)), p + A((x * 0.12, -L * 0.45, -0.39)), p + A((x * 0.10, -L * 0.85, -0.24))], [0.03, 0.045, 0.02], n=4, sq=0, box=0) + blob("flame", p + A((x * 0.10, -L - 0.05, -0.12)), (0.11, 0.16, 0.11), seg=(3, 7), box=0))
    m.F.update(headc=c, headr=1.0)
    # THE ARMS: headlands. Rested on their knuckles, in front of him
    s0, e, w = A((2.62, 5.35, 0.10)), A((3.95, 3.30, -0.10)), A((3.05, 1.35, -1.90))
    m.jpair("Arm", "Chest", s0)
    m.pair("Arm", limb("crust", [s0 + A((-0.1, 0.1, 0)), lerp(s0, e, 0.5) + A((0.18, 0.05, 0)), e], [0.86, 0.80, 0.66], n=10, sq=0.1, mid=1, box=1.0) + blob("crust2", lerp(s0, e, 0.42) + A((0.36, 0.20, -0.05)), (0.70, 0.82, 0.74), seg=(5, 9), k=3.2, jag=0.08, seed=4, R=euler(z=-30), box=0.4) + blob("ember", e, (0.66, 0.30, 0.66), seg=(4, 10), box=0.1) + blob("flame2", e, (0.69, 0.14, 0.69), seg=(3, 10), box=0)
           + seam([s0 + A((0.30, -0.10, -0.80)), s0 + A((0.62, -0.72, -0.78)), s0 + A((0.78, -1.30, -0.72))], 0.10))
    m.jpair("Fore", "Arm*", e)
    fd = unit(w - e)
    g = limb("crust", [e, lerp(e, w, 0.45), w], [0.64, 0.98, 0.80], n=10, sq=0.1, mid=1, box=1.0)
    for i in range(6):
        a = 60 * i
        R = basis(fd)
        p = lerp(e, w, 0.55) + R @ A((sn(a) * 0.80, 0, cs(a) * 0.80))
        g = g + blob("crust2" if i % 2 else "ash", p, (0.46, 0.78, 0.34), seg=(4, 8), k=3.4, jag=0.09, seed=i, R=basis(fd, z=R @ A((sn(a), 0, cs(a)))), tone=0.95, box=0.2)
    fc = w + fd * 0.55
    g = g + blob("crust", fc, (0.98, 0.86, 0.98), seg=(5, 9), k=3.4, jag=0.06, seed=9, box=0.9)
    for i in range(4):  # (four knuckles, each with a coal in it)
        p = fc + A((-0.66 + 0.44 * i, -0.22, -0.84 + 0.06 * abs(i - 1.5)))
        g = g + blob("crust2", p, (0.26, 0.42, 0.36), seg=(4, 8), k=3.4, jag=0.06, seed=i, box=0.15) + blob("flame", p + A((0, 0.18, -0.32)), (0.10, 0.10, 0.07), seg=(3, 6), box=0)
    g = g + blob("crust2", fc + A((-0.80, 0.05, -0.34)), (0.30, 0.34, 0.52), seg=(4, 8), k=3.2, jag=0.06, seed=5, box=0.15) + band("copper2", lerp(e, w, 0.84), 0.98, 0.98, 0.24, 0.10, n=12, R=basis(fd), box=0.1)
    m.pair("Fore", g)
    for i in range(3):  # (a harbor chain still round the right one)
        a = 40 + 70 * i
        R = basis(fd)
        m.add("ForeR", ring("char", lerp(e, w, 0.84) + R @ A((sn(a) * 1.06, -0.3 * i, cs(a) * 1.06)), 0.22, 0.07, n=8, axis=R @ A((cs(a), 0.3, -sn(a))), box=0))
    m.F.update(armJ="Fore", handJ="Fore", hand=fc, el=e, wr=w, grip=fc)
    # badly hurt: he splits along every line he has
    Ch(both(seam([(0.30, 6.05, -0.80), (0.90, 5.98, -0.98), (1.60, 6.18, -0.86), (2.20, 6.02, -0.70), (2.90, 5.70, -0.55)], 0.15)) + both(seam([(1.90, 2.9, -0.4), (2.15, 3.6, -0.35), (2.05, 4.5, -0.45), (2.40, 5.1, -0.6)], 0.13, (0.6, 0, -1))), phase=2)
    H(seam([c + A((0.05, 1.05, -0.36)), c + A((-0.10, 0.72, -0.92)), c + A((0.06, 0.40, -1.02))], 0.10) + both(seam([c + A((0.78, 0.35, -0.72)), c + A((0.90, -0.05, -0.60)), c + A((0.70, -0.35, -0.78))], 0.08)), phase=2)
    T(fire_((1.7, 1.2, -1.0), 1.5, 0.42, 4) + fire_((-1.9, 1.1, -0.7), 1.3, 0.40, 4), phase=2)
    return m


# ── the Kettle Ram: what comes when you have put Old Bellows back to sleep (Hunter/Rides.STABLE "ram") ───────
@design("mount_ram")
def _(k):
    """a great ram of the mountain's own: a fleece of slag that has gone cold in lumps with the fire still in the
    seams, copper horns wound twice round and green where the sea was at them, a small fire at each heel"""
    from mk_fam_kin1 import deer
    from mk_fam_mounts import finish, on_feet, tack
    from mk_fam_beasts import over

    k = dict(k)
    m = on_feet(deer, k, 1.62, 0.98, L=2.75, leg=1.74, hs=0.58, ears=0.0, tail_=False, **{**C, **dict(skin=(74, 68, 76), skin2=(112, 100, 100), hair=(66, 60, 68), horn=C["copper"], hoof=(52, 46, 52), cloth=(40, 96, 98), trim=(214, 144, 82), leather=(84, 54, 42), metal=(150, 160, 156))})
    m.glow = set(GLOW)
    m.solid |= {"copper", "copper2"}
    F = m.F
    c, r = F["headc"], F["headr"]
    rng = random.Random(12)
    # the fleece: lumps in rows, biggest at the chest and the haunch, none where the saddle lies
    for z, n, q in ((-1.22, 7, 0.44), (-0.92, 8, 0.42), (1.02, 7, 0.40), (1.26, 6, 0.42)):
        for i in range(n):
            a = -118 + 236 * (i + 0.5 * (n % 2)) / n
            p = over(m, z + 0.10 * (rng.random() - 0.5), a, 0.02)
            w = q * (0.85 + 0.35 * rng.random())
            m.add("Body", blob("crust" if (i + n) % 3 else "crust2", p, (w, w * 0.82, w * 0.92), seg=(5, 8), jag=0.045, seed=i + int(z * 10), box=0.5 if i % 2 else 0))
    # (the fire between them: a crack down each side, wide where it is low)
    for z, o_ in ((-1.08, 0.31), (1.15, 0.30), (-0.74, 0.20)):
        for s in (1, -1):
            m.add("Body", seam([over(m, z + 0.09 * (-1) ** i, s * a, o_ - 0.05 * (i % 2)) for i, a in enumerate((8, 37, 54, 81, 98, 124))], 0.115, (s, 0.2, 0)))
    n0, n1 = F["head"], c
    for j in range(3):
        q = lerp(n0, n1, 0.04 + 0.30 * j) + A((0, -0.02, 0.10 - 0.05 * j))
        w = 0.62 - 0.10 * j
        for i in range(7):
            a = -150 + 300 * i / 6
            p = q + A((sn(a) * w * 0.86, 0.10, cs(a) * w))
            m.add("Neck", blob("crust" if (i + j) % 3 else "crust2", p, (0.30, 0.27, 0.29), seg=(5, 8), jag=0.045, seed=i + 9 * j, box=0.5 if i % 2 else 0))
        m.add("Neck", both(seam([q + A((sn(a) * w * 1.36, 0.26 + 0.05 * (-1) ** i, -cs(a) * w * 1.2)) for i, a in enumerate((25, 50, 75, 100, 125))], 0.12, (1, 0, -0.3))))
    # a brow like an anvil, coals for eyes, a beard of slag
    m.add("Head", hull("crust2", [c + A((s * x * r, y * r, z * r)) for s in (1, -1) for x, y, z in ((0.62, 0.52, 0.45), (0.58, 0.86, 0.10), (0.50, 0.70, -0.62), (0.40, 0.34, -0.98), (0.66, 0.36, -0.30))], box=0.7))
    for s in (1, -1):
        m.add("Head", hull("eye", [c + A((s * x * r, y * r, z * r)) for x, y, z in ((0.56, 0.12, -0.72), (0.76, 0.32, -0.46), (0.76, 0.12, -0.42), (0.62, 0.04, -0.62), (0.44, 0.16, -0.50))], box=0.4))
    for i in range(3):
        m.add("Jaw", tuft("crust2", c + A((0.14 * (i - 1), -0.62 * r, -0.62 * r)), (0.16 * (i - 1), -1, 0.15), 0.60 - 0.12 * abs(i - 1), 0.20, 0.2, thick=0.6))
    # the horns: copper, wound once and a half round, out and forward at the tip, with green bands
    P, R = [], []
    for i in range(15):
        u = i / 14
        a = 62 + 470 * u
        q = 0.98 * r * (1.50 - 0.62 * u)
        P.append(c + A(((0.60 + 1.05 * u + 0.10 * u * u) * r, 0.42 * r + sn(a) * q, 0.52 * r - cs(a) * q * 0.96)))
        R.append(r * (0.46 * (1 - u) ** 0.72 + 0.05))
    h = limb("copper", P, R, n=8, sq=0.12, mid=1)
    for i in (2, 4, 6, 8, 10):
        h = h + limb("verd" if i % 4 else "copper2", [lerp(P[i], P[i + 1], 0.20), lerp(P[i], P[i + 1], 0.62)], [R[i] * 1.16, R[i + 1] * 1.18], n=8, sq=0.12, box=0)
    m.add("Head", h + h.mirror())
    # a fire for a tail, and a small one at each heel
    t = A(F["tail"])
    m.joint("Tail", "Body", t)
    m.add("Tail", tuft("ember", t, (0, 0.45, 1), 1.55, 0.72, 0.45, thick=0.6) + tuft("flame", t + A((0, 0.05, 0.05)), (0, 0.8, 1), 1.30, 0.52, 0.45, thick=0.7) + tuft("flame2", t + A((0, 0.06, 0.10)), (0, 1.1, 0.9), 0.95, 0.34, 0.4, thick=0.8))
    for j in ("PawR1", "PawR2"):
        if j in m.joints:
            f = A(m.joints[j]["at"])
            for s, n in ((1, j), (-1, j.replace("R", "L"))):
                q = A((s * f[0], f[1], f[2]))
                m.add(n, tuft("flame", q + A((s * 0.10, 0.02, 0.10)), (s * 0.4, 0.8, 1), 0.46, 0.18, 0.3, thick=0.5) + tuft("ember", q + A((s * -0.06, 0.0, 0.12)), (s * -0.2, 0.5, 1), 0.40, 0.16, 0.3, thick=0.5))
    tack(m, 1.74, wide=1.06, fwd=16, pad=0.02)
    return finish(m, 1.74, (2, 2, 4), 3.4)
