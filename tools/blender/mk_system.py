"""
THE SYSTEM AND WHAT GUARDS IT (BitLeveling, the dungeon beneath: docs/DUNGEON_BENEATH.md). All ORIGINAL: black stone broken
along pale veins, and old dark metal over it. Packs of their own beside the other monsters' (the way of mk_lava.py):

    src/shared/Hunter/SystemPack      their meshes, joints and plain blocks (Hunter/MonsterKit reads it)
    src/shared/Hunter/SystemSolids    their stand-in shapes, where no mesh may be built (Hunter/MonsterSolids)

    <venv>/bin/python tools/blender/mk_system.py pack               the first
    <venv>/bin/python tools/blender/mk_system.py fit out.pkl [ids]  the second: the fitting (some minutes)
    <venv>/bin/python tools/blender/mk_system.py write out.pkl      the second: written down
    <venv>/bin/python tools/blender/mk_system.py sheet out.png [ids]       mesh, stand-ins, from afar
    <venv>/bin/python tools/blender/mk_system.py view out.png [ids] [views=0:4,-35:8] [form=calm|combat|broken] [px=300]
    <venv>/bin/python tools/blender/mk_system.py poses in.json out.png     what tests/system_poses.luau wrote

The stone itself: sys_stone.py. They are drawn in real studs (THE SYSTEM is 32 tall) and made smaller by `s` at the end.
A piece's `phase` says in which look it is there (Hunter/MonsterKit.shows): 0 always, 10 until it breaks (calm, combat),
11 only calm, 4 only combat, 2 only broken.
"""
import hashlib
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import numpy as np

import mk_core as K
from mk_core import A, G, Mon, UP, basis, blob, block, both, gem, hull, join, limb, lerp, plate, ring, rotm, spike, unit
from sys_stone import Form, along, boxed, stone

sn = lambda a: math.sin(math.radians(a))  # noqa: E731
cs = lambda a: math.cos(math.radians(a))  # noqa: E731

# id: how tall (studs, floor to top of the head: shared/Beneath/Lay.TALL), its size in the game (the design is so much
# smaller), gait, how high it hangs, how many shapes stand in for it
KINDS = {
    "the_system": (32, 6.0, "biped", 0, "system"),
    "sys_sentinel": (19, 3.6, "biped", 0, "boss"),
    "sys_judicator": (17, 3.3, "biped", 0, "boss"),
    "sys_hollow": (13, 2.6, "biped", 0, "mid"),
    "sys_architect": (16, 3.1, "biped", 0, "boss"),
    "sys_vigil": (8, 1.6, "biped", 0, "kind"),
    "sys_shard": (4, 1.1, "float", 2.2, "kind"),
}
NEAR = {"kind": 60, "mid": 68, "boss": 74, "system": 120}
FIRST = {"kind": 30, "mid": 40, "boss": 46, "system": 60}
CALM, COMBAT, BROKEN, WHOLE = 11, 4, 2, 10

INK = dict(
    stone=(58, 56, 68), stone2=(74, 72, 86), deep=(16, 14, 22), pale=(168, 164, 172), pale2=(126, 122, 134),
    iron=(92, 88, 92), iron2=(62, 60, 68), edge=(146, 140, 138), gold=(128, 112, 88),
    vein=(226, 228, 255), violet=(150, 112, 236), eye=(255, 255, 255), core=(244, 244, 255), cloth=(40, 37, 50),
)
DESIGNS = {}


def design(i):
    def put(fn):
        DESIGNS[i] = fn
        return fn

    return put


def new(k):
    m = Mon(k["id"], (2, 2, 2), 1.0, INK)
    m.size, m.kind = k["s"], k
    m.glow = {"vein", "violet", "eye", "core"}
    m.solid = {"iron", "iron2", "edge", "gold"}
    return m


# ── pieces ───────────────────────────────────────────────────────────────────
def shell(slot, a, b, ra, rb, a0, a1, t=0.3, n=5, ref=(0, 0, -1), edge="edge", ew=0.35, flare=0.0, rows=1, tone=1.0, box=0.7, deep=1.0, back=True):
    """armour round a limb: from a to b, so far from its middle at each end, over the degrees a0..a1 from `ref` (to its
    right), t thick, a raised border at both ends. deep: so much as far the way `ref` points"""
    a, b = A(a), A(b)
    d = unit(b - a)
    L = float(np.linalg.norm(b - a))
    f = A(ref) - d * float(A(ref) @ d)
    f = unit(f)
    s = np.cross(d, f)
    if s @ A((1, 0, 0)) < 0:
        s = -s
    ew = min(ew, L * 0.3)
    us = [0.0, ew / L, 1 - ew / L, 1.0]
    lv = [(0.0, 1.0), (ew / L, 1.0), (ew / L, 0.45), (1 - ew / L, 0.45), (1 - ew / L, 1.0), (1.0, 1.0)]
    V, F, S, T = [], [], [], []
    m = n + 1

    def pt(u, q, h):
        an = math.radians(a0 + (a1 - a0) * q / n)
        r = ra + (rb - ra) * u + h + flare * u * u
        return a + d * L * u + f * math.cos(an) * r * deep + s * math.sin(an) * r

    for u, h in lv:
        V += [pt(u, q, h * t) for q in range(m)]
    k = len(lv)
    back0 = len(V)
    for u in (0.0, 1.0):
        V += [pt(u, q, -t * 0.4) for q in range(m)]
    for r in range(k - 1):
        for q in range(n):
            F.append([r * m + q, r * m + q + 1, (r + 1) * m + q + 1, (r + 1) * m + q])
            S.append(slot if r == 2 else edge)
            T.append(tone * (1.0 if r != 1 and r != 3 else 0.7))
    for q in range(n):  # (ends, and the inside)
        F.append([back0 + q, back0 + q + 1, q + 1, q])
        F.append([(k - 1) * m + q, (k - 1) * m + q + 1, back0 + m + q + 1, back0 + m + q])
        S += [edge, edge]
        T += [0.9, 0.9]
        if back:
            F.append([back0 + m + q, back0 + m + q + 1, back0 + q + 1, back0 + q])
            S.append("deep")
            T.append(1.0)
    for q in (0, n):
        poly = [r * m + q for r in range(k)] + [back0 + m + q, back0 + q]
        F.append(poly if q == 0 else poly[::-1])
        S.append(edge)
        T.append(0.85)
    g = G(V, F, S, T)
    mid = pt(0.5, n / 2, 0)
    nrm = unit(mid - (a + b) / 2)
    q = F[2 * n + n // 2]
    P = np.array([V[i] for i in q])
    if np.cross(P[1] - P[0], P[2] - P[0]) @ nrm < 0:
        g.f = [x[::-1] for x in g.f]
    if box:
        g.boxes = boxed(g, slot, box, basis(d, x=s))
    return g


def hoop(slot, c, r, w, t, arcs, n=28, axis=(0, 0, 1), chan="iron2", edge="edge", marks=None, mark="vein", every=1, lit=0.3, seed=1, broken=True, step=0.0, tone=1.0):
    """a broken ring: r across its middle, w wide (outward), t thick (along its axis), only over the degrees of `arcs`,
    a channel cut in its face with marks in it, its ends torn. step: some of its stones slipped out of the round"""
    rng = random.Random(seed)
    R = basis(axis)
    out = []
    for a0, a1 in arcs:
        k = max(2, int(round(n * (a1 - a0) / 360)))
        sec = [(-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (0.24, 0.5), (0.18, 0.34), (-0.18, 0.34), (-0.24, 0.5), (-0.5, 0.5)]
        slot_of = [slot, slot, edge, slot, chan, slot, edge, slot]
        V, F, S, T = [], [], [], []
        ms = len(sec)
        for i in range(k + 1):
            a = a0 + (a1 - a0) * i / k
            slip = (rng.uniform(-step, step) if 0 < i < k else 0)
            e = 0 if 0 < i < k or not broken else 1
            for j, (x, y) in enumerate(sec):
                aa = a + (rng.uniform(-0.5, 0.5) * 360 / n * 0.55 if e else 0)
                rr = r + x * w + slip
                V.append(A((math.sin(math.radians(aa)) * rr, y * t, -math.cos(math.radians(aa)) * rr)))
        for i in range(k):
            for j in range(ms):
                F.append([i * ms + j, i * ms + (j + 1) % ms, (i + 1) * ms + (j + 1) % ms, (i + 1) * ms + j])
                S.append(slot_of[j])
                T.append(tone * (1.0 + 0.10 * ((i * 7 + j) % 3 - 1)))
        F.append(list(range(ms))[::-1])
        F.append([k * ms + j for j in range(ms)])
        S += ["deep", "deep"]
        T += [1.0, 1.0]
        g = G(V, F, S, T)
        P = np.array([V[i] for i in F[1]])
        if np.cross(P[1] - P[0], P[2] - P[0]) @ A((V[0][0], 0, V[0][2])) < 0:
            g.f = [q[::-1] for q in g.f]
        for i in range(k):
            if i % every:
                continue
            a = a0 + (a1 - a0) * (i + 0.5) / k
            d = A((math.sin(math.radians(a)), 0, -math.cos(math.radians(a))))
            x = A((math.cos(math.radians(a)), 0, math.sin(math.radians(a))))
            kind = (i * 5 + seed) % 4
            s_ = mark if rng.random() < lit else edge
            L = w * 0.30
            th = w * 0.045
            put = lambda c_, z, ang=0: block(s_, d * (r + c_[0]) + x * c_[1] + UP * (t * 0.36), z, 0, basis(UP, x=d) @ rotm("y", ang), box=0)  # noqa: E731,B023
            if kind == 0:
                g = g + put((0, 0), (L, t * 0.1, th * 2)) + put((L * 0.3, w * 0.12), (th * 2, t * 0.1, w * 0.22))
            elif kind == 1:
                g = g + put((0, 0), (L, t * 0.1, th * 2), 35)
            elif kind == 2:
                g = g + put((L * 0.3, 0), (th * 2, t * 0.1, L)) + put((-L * 0.3, 0), (th * 2, t * 0.1, L * 0.6))
            else:
                g = g + put((0, 0), (L * 0.35, t * 0.1, L * 0.35), 45)
        # (splinters where it broke)
        if broken:
            for a, sgn in ((a0, -1), (a1, 1)):
                for q in range(2):
                    aa = a + sgn * (4 + 5 * q) * 16 / r
                    c_ = A((math.sin(math.radians(aa)), 0, -math.cos(math.radians(aa)))) * (r + rng.uniform(-0.25, 0.25) * w)
                    z = w * (0.34 - 0.14 * q)
                    g = g + K.rock(slot, c_, (z, t * 0.3, z * 1.3), seed=seed * 9 + q, seg=(3, 5), jag=0.25, box=0)
        out.append(g)
    g = join(out)
    g.boxes = []
    for a0, a1 in arcs:
        k = max(1, int((a1 - a0) / 40))
        for i in range(k):
            a = math.radians(a0 + (a1 - a0) * (i + 0.5) / k)
            o, x = A((math.sin(a), 0, -math.cos(a))), A((math.cos(a), 0, math.sin(a)))
            g.boxes.append((o * r, basis(x, x=o), A((w * 0.95, 2 * r * math.sin(math.radians((a1 - a0) / k / 2)) * 1.02, t)), slot, 0.35, "Block"))
    return g.turn(R).move(A(c))


def rubble(slot, at, n, r, size, seed=1, dark=None):
    """loose pieces round a place"""
    rng = random.Random(seed)
    out = G()
    for _ in range(n):
        d = unit(A((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))))
        z = size * rng.uniform(0.5, 1.2)
        out = out + K.rock(slot, A(at) + d * r * rng.uniform(0.6, 1.1), (z, z * rng.uniform(0.6, 1.2), z * rng.uniform(0.6, 1.0)), seed=rng.randint(1, 9999), seg=(3, 5), jag=0.22, box=0)
    return out


def finger(m, S, name, hand, base, L, r, side=(0, 0, -1), out=(1, 0, 0), phase=0, slot="stone", lean=0.0, claw=False):
    """two joints of stone hanging from a knuckle (the right hand's; S says whose it is)"""
    f = A((1 if S == "R" else -1, 1, 1))
    b = A(base)
    d = unit(A((-0.10, -1, lean)))
    mid = b + d * L[0]
    tip = mid + unit(d + A((-0.12, 0, 0))) * L[1]
    a1, a2 = name + S, name + S + "2"
    m.joint(a1, hand + S, b * f)
    m.joint(a2, a1, mid * f)
    g1 = limb(slot, [b + A((0, r * 0.3, 0)), lerp(b, mid, 0.5), mid], [r * 1.08, r, r * 1.02], n=6, sq=0.5, cap=(0.3, 0.3), box=0.5) + blob("iron2", b + A((r * 0.35, 0.05, 0)), (r * 0.9, r * 0.75, r * 0.8), seg=(3, 6), k=4, box=0)
    g2 = limb(slot, [mid, lerp(mid, tip, 0.55), tip], [r * 0.98, r * 0.86, r * 0.55 if not claw else r * 0.2], n=6, sq=0.5, cap=(0.3, 0.4), box=0.4)
    for j, g in ((a1, g1), (a2, g2)):
        m.add(j, g if S == "R" else g.mirror(), phase=phase)


def hand(m, S, w, k=1.0, fingers=("Index", "Middle", "Rest"), phase=0, slot="stone", fat=1.0, tris=70, seed=5, claw=False):
    """a hand hanging from the wrist w, its palm to the thigh: a palm, two fingers of their own, the last two as one,
    a thumb. k: its size (1: THE SYSTEM's)"""
    f = A((1 if S == "R" else -1, 1, 1))
    w = A(w)
    at = lambda x, y, z: w + A((x, y, z)) * k  # noqa: E731
    fm = Form(0.35 * k).slab(at(0, -1.45, -0.1), A((1.25, 2.3, 2.7)) * k * A((fat, 1, 1)), rnd=0.45 * k).egg(at(-0.35, -1.3, -1.0), A((0.6, 1.0, 0.7)) * k).cone(at(0, 0.3, 0.05), at(0, -0.8, 0), 0.95 * k, 0.95 * k)
    g = along(stone(fm, tris, 12, crack=0.05 * k, deep=0.12 * k, seed=seed, n=30, slot=slot), at(0, 0, 0), at(0, -2.4, 0), slot, 0.9)
    g = g + plate("iron2", [(-0.9 * k, -0.7 * k), (0.9 * k, -0.7 * k), (1.05 * k, 0.5 * k), (0, 1.0 * k), (-1.05 * k, 0.5 * k)], at(0.68 * fat, -1.35, -0.1), (0, 0, -1), UP, 0.10 * k, 0.04 * k, edge="edge", edge_w=0.18 * k, box=0)
    m.add("Hand" + S, g if S == "R" else g.mirror(), phase=phase)
    r = 0.44 * k * fat
    finger(m, S, "Index", "Hand", at(-0.02, -2.5, -1.02), (1.45 * k, 1.25 * k), r, slot=slot, phase=phase, claw=claw)
    finger(m, S, "Middle", "Hand", at(-0.02, -2.62, -0.28), (1.6 * k, 1.35 * k), r * 1.04, slot=slot, phase=phase, claw=claw)
    # (the last two go together)
    b, L = at(-0.02, -2.5, 0.72), (1.42 * k, 1.2 * k)
    finger(m, S, "Rest", "Hand", b, L, r, slot=slot, phase=phase, claw=claw)
    for j, x, y in (("Rest" + S, 0, 0), ("Rest" + S + "2", -0.10 * L[0], -L[0])):
        p = b + A((x, y, -0.36 * k))
        q = limb(slot, [p + A((0, r * 0.3, 0)), p + A((-0.1, -1, 0)) * (L[0] if y == 0 else L[1] * 0.95)], [r * 0.98, r * 0.94] if y == 0 else [r * 0.92, r * (0.55 if not claw else 0.2)], n=6, sq=0.5, cap=(0.3, 0.3), box=0)
        m.add(j, q if S == "R" else q.mirror(), phase=phase)
    b = at(-0.25, -0.75, -1.25)
    mid, tip = b + A((-0.35, -0.95, -0.75)) * k, b + A((-0.55, -2.05, -1.05)) * k
    m.joint("Thumb" + S, "Hand" + S, b * f)
    q = limb(slot, [b + A((0.1, 0.2, 0.3)) * k, mid, tip], [r * 1.25, r * 1.1, r * (0.6 if not claw else 0.25)], n=6, sq=0.5, cap=(0.3, 0.4), box=0.4)
    m.add("Thumb" + S, q if S == "R" else q.mirror(), phase=phase)


def foot(slot, c, z, tris=70, seed=4, k=1.0, metal=True, floor=0.0):
    """a stone foot on the floor: heel, arch, a broad toe cap of old metal"""
    c = A(c)
    w, h, L = z
    fm = Form(0.3 * k).slab(c + A((0, h * 0.5, 0)), (w, h, L), rnd=0.35 * k).cone(c + A((0, h * 1.25, L * 0.22)), c + A((0, h * 0.5, L * 0.1)), w * 0.46, w * 0.5)
    fm = fm.slab(c + A((0, h * 0.34, -L * 0.40)), (w * 1.12, h * 0.68, L * 0.42), rnd=0.3 * k)
    g = stone(fm, tris, 12, crack=0.06 * k, deep=0.14 * k, seed=seed, n=32, slot=slot, hide=lambda p, n: n[1] < -0.8 and p[1] < floor + 0.2 * k)
    lo = min(p[1] for p in g.v)
    g = g.move(0, floor - lo, 0)
    if metal:
        o = [(-0.60 * w, 0), (0.60 * w, 0), (0.5 * w, 0.42 * L), (0.0, 0.56 * L), (-0.5 * w, 0.42 * L)]
        g = g + plate("iron", o, c + A((0, h * 0.80, -L * 0.16)), (1, 0, 0), unit(A((0, -0.42, -1))), 0.10 * k, 0.05 * k, edge="edge", edge_w=0.22 * k, crown=0.25 * k, box=0.3)
    g.boxes = [(c + A((0, h * 0.5, -L * 0.1)), np.eye(3), A((w * 1.05, h, L)), slot, 1.0, "Block")]
    return g


def near_line(pts, w):
    """is a place near this line?"""
    P = [A(p) for p in pts]

    def f(c, rng=None):
        for a, b in zip(P, P[1:]):
            ab = b - a
            h = max(0.0, min(1.0, float((c - a) @ ab) / float(ab @ ab)))
            if np.linalg.norm(c - a - ab * h) < w:
                return True
        return False

    return f


# ══ THE SYSTEM ═══════════════════════════════════════════════════════════════
@design("the_system")
def the_system(k):
    m = new(k)
    J = m.joint
    J("Body", None, (0, 15.4, 0.2))
    J("Torso", "Body", (0, 16.8, 0.3))
    J("Chest", "Torso", (0, 20.4, 0.5))
    J("Head", "Chest", (0, 28.2, 0.1))
    SH, EL, WR = A((6.3, 25.4, 0.3)), A((7.9, 19.7, 0.5)), A((8.7, 13.9, -0.5))
    HI, KN, AN = A((2.6, 15.3, 0.1)), A((3.3, 8.7, -0.2)), A((3.5, 1.9, 0.5))
    m.jpair("Arm*", "Chest", SH).jpair("Fore*", "Arm*", EL).jpair("Hand*", "Fore*", WR)
    m.jpair("Leg*", "Body", HI).jpair("Shin*", "Leg*", KN).jpair("Foot*", "Shin*", AN)
    J("Halo", None, (0, 24.0, 5.6))

    heart = A((0, 23.4, -3.4))
    # ── the chest: whole until it breaks ──
    chest = Form(0.9).egg((0, 23.3, 0.5), (4.5, 4.3, 3.2)).cone((4.5, 23.9, 1.2), (2.5, 18.9, 0.9), 1.9, 1.3).egg((2.45, 24.3, -2.05), (2.65, 1.9, 1.5), rotm("z", -8)).cone((1.3, 27.2, 1.0), (4.9, 26.1, 0.7), 1.35, 1.5).egg((2.7, 24.4, 3.0), (2.2, 2.7, 1.3)).egg((1.5, 20.6, 2.6), (1.5, 2.4, 1.0))
    chest = chest.both().cone((0, 26.0, 0.7), (0, 28.9, 0.1), 1.9, 1.6)
    chest.cut((0, 24.2, -4.35), (0.45, 2.6, 1.2)).cut((0, 23.5, 4.9), (0.5, 4.2, 1.1))
    veins = near_line([(0, 25.0, -3.4), (0.3, 22.0, -3.2), (1.2, 20.0, -2.6)], 1.15)
    arms = near_line([(0.4, 23.6, -3.6), (2.6, 22.6, -3.4), (4.6, 24.4, -2.0), (6.0, 25.5, -0.6)], 0.95)
    spine = near_line([(0, 27.0, 3.0), (0, 19.0, 3.4)], 1.0)
    both_ = lambda fs: lambda c, r: any(f(A((abs(c[0]), c[1], c[2]))) for f in fs)  # noqa: E731
    g = stone(chest, 330, 42, crack=0.10, deep=0.34, seed=11, lit=both_([veins, arms, spine]), lift=0.10, half=True, n=52, gap=lambda p: 1.25 if arms(A((abs(p[0]), p[1], p[2]))) or veins(A((abs(p[0]), p[1], p[2]))) else 1)
    g.boxes = [(A((0, 23.4, 0.4)), np.eye(3), A((9.6, 7.6, 6.4)), "stone", 1.0, "Block"), (A((0, 27.0, 0.6)), np.eye(3), A((5.4, 2.4, 3.2)), "stone", 0.6, "Block")]
    m.add("Chest", g, phase=WHOLE)
    # ── the belly ──
    belly = Form(0.55).egg((0, 18.6, 0.4), (3.3, 3.0, 2.3)).cone((3.0, 20.0, 0.3), (2.7, 16.6, 0.2), 1.25, 1.35)
    for y, w in ((17.2, 1.0), (18.75, 1.1), (20.2, 1.15)):
        belly.egg((1.05, y, -1.75), (w, 0.82, 0.85))
    belly = belly.both()
    vb = near_line([(0, 21.0, -2.4), (0, 16.6, -2.4)], 0.5)
    g = stone(belly, 170, 24, crack=0.09, deep=0.26, seed=5, lit=both_([vb]), half=True, n=40)
    g.boxes = [(A((0, 18.5, 0.3)), np.eye(3), A((6.8, 4.6, 4.4)), "stone", 1.0, "Block")]
    m.add("Torso", g)
    # ── the hips ──
    hips = Form(0.7).egg((0, 15.7, 0.3), (3.5, 1.9, 2.3)).egg((1.8, 14.6, 1.5), (1.9, 1.9, 1.5)).cone((3.0, 16.6, -0.6), (0.6, 14.2, -1.5), 0.9, 0.9).both()
    g = stone(hips, 130, 16, crack=0.09, deep=0.26, seed=8, half=True, n=36)
    g.boxes = [(A((0, 15.3, 0.4)), np.eye(3), A((7.0, 3.4, 4.6)), "stone", 1.0, "Block")]
    m.add("Body", g)
    # ── arms ──
    arm = Form(0.55).egg(SH + A((0.35, 0.0, 0)), (2.35, 2.6, 2.4)).cone(SH, EL, 1.8, 1.25).egg((7.0, 22.3, -0.75), (1.35, 2.3, 1.3)).egg((7.7, 22.5, 1.35), (1.4, 2.5, 1.25))
    va = near_line([(6.0, 25.2, -2.2), (7.0, 22.6, -2.0), (8.0, 19.6, -0.8)], 0.8)
    fore = Form(0.5).cone(EL, WR, 1.45, 0.98).egg((8.75, 17.9, -0.25), (1.25, 2.5, 1.35)).egg((7.75, 17.6, 0.5), (1.2, 2.3, 1.2)).egg(EL + A((0.1, 0, 0.7)), (0.95, 1.1, 0.9))
    vf = near_line([(7.9, 19.6, -1.0), (8.5, 16.6, -1.7), (8.8, 13.9, -1.5)], 0.75)
    m.pair("Arm*", along(stone(arm, 200, 26, crack=0.10, deep=0.28, seed=3, lit=lambda c, r: va(c), n=40), SH, EL, "stone"))
    m.pair("Fore*", along(stone(fore, 170, 22, crack=0.09, deep=0.26, seed=6, lit=lambda c, r: vf(c), n=40), EL, WR, "stone"))
    for S in "RL":
        hand(m, S, WR, 1.0)
    # ── legs ──
    leg = Form(0.6).cone(HI, KN, 2.35, 1.45).egg((3.7, 12.2, -0.9), (1.6, 3.2, 1.6)).egg((2.3, 10.5, -0.9), (1.05, 1.8, 1.05)).egg((3.0, 12.2, 1.35), (1.6, 3.1, 1.3))
    shin = Form(0.45).cone(KN, AN, 1.4, 0.95).egg((3.5, 6.4, 1.0), (1.35, 2.4, 1.25)).egg(KN + A((0, 0.1, -1.0)), (1.05, 1.15, 0.75)).cone(KN + A((0.1, -1, -0.9)), AN + A((0, 1, -0.7)), 0.55, 0.45)
    vl = near_line([(2.2, 15.2, -2.2), (3.0, 12.0, -2.4), (3.0, 9.4, -1.6)], 0.7)
    vs = near_line([(3.9, 8.6, -1.4), (4.2, 5.6, -0.8), (4.0, 2.6, -0.4)], 0.6)
    m.pair("Leg*", along(stone(leg, 210, 26, crack=0.10, deep=0.28, seed=9, lit=lambda c, r: vl(c), n=42), HI, KN, "stone"))
    m.pair("Shin*", along(stone(shin, 180, 22, crack=0.09, deep=0.26, seed=12, lit=lambda c, r: vs(c), n=42), KN, AN, "stone"))
    m.pair("Foot*", foot("stone", (3.6, 0, -0.5), (2.5, 1.5, 4.8)))
    # ── the head: a broken mask, two eyes, no more ──
    skull = Form(0.4).egg((0, 30.1, 0.1), (1.45, 1.9, 1.7)).egg((0, 31.0, 0.6), (1.4, 1.0, 1.5)).cone((0, 28.0, 0.1), (0, 29.4, 0.1), 1.35, 1.2)
    g = stone(skull, 90, 12, crack=0.06, deep=0.15, seed=2, half=True, n=30)
    g.boxes = [(A((0, 30.1, 0.1)), np.eye(3), A((2.8, 3.6, 3.0)), "stone", 1.0, "Block")]
    mask = Form(0.25).egg((0, 30.1, -0.5), (1.5, 2.0, 1.45)).cone((0, 31.6, -1.35), (0, 28.6, -1.75), 0.55, 0.4).cone((0.2, 30.7, -1.6), (1.35, 31.15, -0.9), 0.42, 0.4).cone((1.05, 29.9, -1.3), (0.4, 28.5, -1.5), 0.5, 0.35).both()
    mask.cut((0.72, 30.25, -1.98), (0.62, 0.3, 0.5), rotm("z", 14)).cut((-0.72, 30.25, -1.98), (0.62, 0.3, 0.5), rotm("z", -14))
    vm = near_line([(0.5, 32.0, -1.0), (0.2, 31.0, -2.0), (0.9, 29.6, -1.8), (0.6, 28.4, -1.6)], 0.34)
    g = g + stone(mask, 210, 20, crack=0.045, deep=0.16, seed=21, slot="pale", lit=lambda c, r: vm(c), n=46, hide=lambda c, n_: c[2] > -0.25, slots=lambda M, N, r: "pale" if r < 0.62 else "pale2", flat=0.25, box=0)
    J("Gaze", "Head", (0, 30.24, -1.5))
    for s in (1, -1):
        o = [(-0.52, -0.05), (-0.30, -0.17), (0.34, -0.06), (0.58, 0.13), (0.1, 0.10), (-0.40, 0.06)]
        o = o if s > 0 else [(-x, y) for x, y in o][::-1]
        m.add("Gaze", plate("eye", o, (s * 0.72, 30.24, -1.74), unit(A((1, s * 0.24, 0.30 * s))), UP, 0.10, 0.02, box=0.05))
    m.add("Head", g)
    m.point("Eyes", "Head", (0, 30.24, -2.1))
    # ── old metal it always wears: a collar, a belt with a broken seal, bracers, greaves ──
    for s in (1, -1):
        for i in range(2):
            m.add("Chest", shell("iron" if i == 0 else "iron2", (0, 26.6 + 0.55 * i, 0.5), (0, 27.7 + 0.55 * i, 0.35), 3.5 - 0.8 * i, 2.7 - 0.6 * i, s * 18, s * 168, 0.22, 6, ew=0.25, box=0.2, flare=0.25), phase=WHOLE)
    for s in (1, -1):
        m.add("Body", shell("iron", (0, 15.6, 0.2), (0, 16.9, 0.25), 3.55, 3.45, s * 12, s * 172, 0.26, 6, ew=0.25, deep=0.78, box=0.3))
        for i, a in enumerate((38, 74, 112, 148)):
            d = A((s * sn(a), 0, -cs(a)))
            c = A((d[0] * 3.75, 15.7, 0.2 + d[2] * 3.0))
            L = (4.2, 3.4, 3.4, 4.4)[i]
            m.add("Body", plate("iron2" if i % 2 else "iron", [(-0.95, 0), (0.95, 0), (1.05, -L * 0.72), (0.2, -L), (-1.05, -L * 0.8)], c, (d[2] * -1, 0, d[0]) if True else 0, unit(A((d[0] * -0.16, 1, d[2] * -0.16))), 0.12, 0.05, edge="edge", edge_w=0.22, box=0.3))
    m.add("Body", hoop("iron", (0, 15.9, -3.0), 0.95, 0.55, 0.5, [(20, 305)], n=12, axis=unit(A((0, 0.06, -1))), marks=1, lit=0.5, seed=4).plain() + gem("pale2", (0, 15.9, -2.95), 0.62, 0.62, 0.4, n=6))
    m.pair("Fore*", shell("iron", lerp(EL, WR, 0.52), lerp(EL, WR, 0.98), 1.62, 1.25, -150, 150, 0.2, 8, ref=(1, 0, 0), ew=0.28, box=0.3))
    m.pair("Shin*", shell("iron", lerp(KN, AN, 0.16), lerp(KN, AN, 0.92), 1.62, 1.30, -78, 78, 0.22, 6, ew=0.3, box=0.3))
    # ── THE RINGS, each broken in its own way ──
    H = (0, 24.0, 5.6)
    for i, (r, w, t, arcs, n, ax, slot, lit_, step, ev) in enumerate((
        (8.6, 1.7, 1.5, [(-150, 64), (92, 176)], 22, (0.10, 0.06, 1), "stone", 0.35, 0.0, 1),
        (12.4, 0.8, 0.7, [(-28, 118), (140, 300)], 36, (-0.16, 0.10, 1), "iron", 0.25, 0.0, 1),
        (16.0, 2.3, 1.0, [(-96, 20), (48, 148), (172, 236)], 34, (0.05, -0.14, 1), "stone2", 0.3, 0.12, 1),
        (19.6, 1.1, 1.3, [(20, 96), (120, 250), (286, 352)], 40, (-0.06, 0.16, 1), "iron2", 0.2, 0.0, 2))):
        c, R = A(H) + A((0, 0, 0.9 * i)), basis(unit(A(ax)) * -1)
        J("Ring%d" % (i + 1), "Halo", c)
        # (each torn piece of it on a joint of its own, at its middle: a ring can come apart)
        for q, (a0, a1) in enumerate(arcs):
            am = (a0 + a1) / 2
            J("Ring%d%s" % (i + 1, "abc"[q]), "Ring%d" % (i + 1), c + R @ (A((sn(am), 0, -cs(am))) * r))
            m.add("Ring%d%s" % (i + 1, "abc"[q]), hoop(slot, c, r, w, t, [(a0, a1)], n, unit(A(ax)) * -1, lit=lit_, seed=10 * i + q + 2, step=step, every=ev))
    mantle(m)
    risen(m, SH, EL, WR, HI, KN, AN)
    bare(m, SH, EL, WR, HI, KN, AN)
    m.point("Palm", "HandR", WR + A((-0.9, -1.6, 0)))
    m.point("PalmL", "HandL", (WR + A((-0.9, -1.6, 0))) * A((-1, 1, 1)))
    m.point("Pinch", "HandR", WR + A((-1.6, -3.4, -1.0)))
    m.point("Heart", "Chest", heart)
    return m


def mantle(m):
    """calm: slabs of stone and metal over its shoulders, down its back to the calves, two narrow ones before"""
    J = m.joint
    J("Mantle", "Chest", (0, 26.6, 1.0))
    q = G()
    for s in (1, -1):
        # (the shoulders: three slabs over one another, sloping out and down)
        for i, (x0, x1, y0, y1, z0, z1, sl) in enumerate(((1.6, 6.4, 28.1, 27.2, -2.7, 3.6, "iron"), (5.0, 9.4, 27.5, 25.9, -2.9, 3.5, "stone2"), (8.3, 10.8, 26.2, 23.0, -2.5, 3.1, "iron2"))):
            u = unit(A((x1 - x0, y1 - y0, 0)))
            w, L = (z1 - z0) / 2, float(np.hypot(x1 - x0, y1 - y0)) / 2
            o = [(-L, -w * 0.8), (L * 0.5, -w), (L, -w * 0.55), (L * 0.9, w * 0.4), (L * 0.6, w), (-L, w * 0.9)]
            o = o if s > 0 else [(-a, b) for a, b in o][::-1]
            q = q + plate(sl, o, (s * (x0 + x1) / 2, (y0 + y1) / 2 + 0.2, (z0 + z1) / 2), u * A((1, s, 1)) if s > 0 else A((u[0], -u[1], 0)), (0, 0, -1) if True else 0, 0.26, 0.1, edge="edge", edge_w=0.32, box=0.7)
    m.add("Mantle", q, phase=CALM)
    # (down its back: five long slabs in two rows, the upper over the lower)
    J("Drape", "Mantle", (0, 27.0, 3.6))
    J("Drape2", "Drape", (0, 17.0, 5.4))
    for i, x in enumerate((-6.6, -3.3, 0, 3.3, 6.6)):
        a = x * 3.2
        u, L = unit(A((cs(a), 0, -sn(a) * 0.9))), 10.6 - abs(x) * 0.22
        o = [(-1.72, 0), (1.72, 0), (1.9, -L * 0.9), (0.5, -L), (-1.9, -L * 0.94)]
        z = 4.3 - abs(x) * 0.18
        m.add("Drape", plate("stone2" if i % 2 else "iron2", o, (x, 27.0 - abs(x) * 0.14, z), u * -1, unit(A((-x * 0.018, 1, -0.16))), 0.22, 0.08, edge="iron", edge_w=0.26, box=0.6), phase=CALM)
        L2 = 11.2 - (i % 2) * 1.3 - abs(x) * 0.25
        o = [(-1.85, 0.6), (1.85, 0.6), (2.0, -L2 * 0.72), (0.9, -L2), (-0.4, -L2 * 0.8), (-1.95, -L2 * 0.93)]
        m.add("Drape2", plate("iron2" if i % 2 else "stone2", o, (x * 1.05, 17.1 - abs(x) * 0.1, z + 1.35), u * -1, unit(A((-x * 0.018, 1, -0.10))), 0.2, 0.08, edge="iron", edge_w=0.24, box=0.6), phase=CALM)
    for s in (1, -1):
        S = "R" if s > 0 else "L"
        J("Stole" + S, "Mantle", (s * 2.5, 27.2, -2.6))
        L = 15.5 if s > 0 else 13.2
        o = [(-1.0, 0), (1.0, 0), (1.05, -L * 0.94), (0.2, -L), (-1.05, -L * 0.9)]
        g = plate("cloth", o, (s * 2.5, 27.4, -3.6), (1, 0, 0), unit(A((0, 1, 0.04))), 0.14, 0.05, edge="iron", edge_w=0.2, box=0.5)
        for i in range(5):
            y = 25.2 - 2.5 * i
            z = -3.62 - 0.04 * (27.4 - y) - 0.16
            g = g + (block("gold", (s * 2.5, y, z), (1.1, 0.14, 0.1), 0, box=0) + block("gold", (s * (2.5 + 0.3 * (-1) ** i), y - 0.5, z), (0.14, 0.9, 0.1), 0, box=0) if i % 2 == 0 else gem("gold", (s * 2.5, y, z), 0.42, 0.62, 0.12, n=4, box=0))
        m.add("Stole" + S, g, phase=CALM)


def risen(m, SH, EL, WR, HI, KN, AN):
    """combat: plates that come up round the body and stand off it a little, each on its own joint"""
    J = m.joint
    P = COMBAT
    m.jpair("PlSh*", "Chest", SH + A((0.6, 1.6, 0)))
    g = G()
    for i in range(3):
        g = g + shell("iron" if i % 2 == 0 else "iron2", (5.0 + 0.9 * i, 28.0 - 0.2 * i, 0.2), (7.6 + 1.1 * i, 25.0 - 0.9 * i, 0.3), 2.5 + 0.25 * i, 3.1 - 0.1 * i, -100, 100, 0.34, 7, ref=(0.5, 1, 0), ew=0.34, box=0.7 if i == 0 else 0.4)
    # (three horns of stone, as a torn battlement)
    for i, (z, h, out) in enumerate(((-2.0, 4.2, 1.3), (0.2, 6.6, 2.2), (2.3, 4.8, 1.8))):
        b = A((7.4 + 0.2 * i, 28.0, z))
        g = g + spike("stone2", b, b + A((out, h, 0.5 * z)), 0.95, n=4, flat=0.55, bend=(0.7, 0, 0), box=0.6) + spike("edge", b + A((0.35, 0.2, 0)), b + A((out * 0.7 + 0.25, h * 0.55, 0.3 * z)), 0.35, n=4, flat=0.6, box=0)
    m.pair("PlSh*", g, phase=P)
    # (the breast: two plates, a slit of light between them)
    m.jpair("PlCh*", "Chest", (2.6, 24.0, -3.2))
    o = [(0.35, 2.9), (3.4, 3.3), (5.0, 1.4), (4.4, -1.4), (2.6, -3.5), (0.9, -4.6), (0.35, -2.4)]
    g = plate("iron", o, (0, 24.0, -4.35), unit(A((1, 0, 0.34))), unit(A((0, 1, -0.10))), 0.26, 0.1, edge="edge", edge_w=0.38, box=0.9)
    o2 = [(0.9, 2.0), (2.9, 2.3), (3.6, 1.0), (2.2, -0.6), (0.9, -0.9)]
    g = g + plate("iron2", o2, (0, 24.0, -4.75), unit(A((1, 0, 0.34))), unit(A((0, 1, -0.10))), 0.16, 0.06, edge="edge", edge_w=0.18, box=0)
    for i in range(3):
        g = g + block("vein" if i == 1 else "edge", A((1.5 + 0.55 * i, 21.9 - 0.55 * i, -4.35 + 0.16 * i)), (0.85, 0.12, 0.16), 0, rotm("z", 28) @ rotm("y", -19), box=0)
    m.pair("PlCh*", g, phase=P)
    # (the forearms: a long guard over the back of the hand, two fins)
    m.jpair("PlFo*", "Fore*", lerp(EL, WR, 0.4) + A((1.0, 0, 0)))
    g = shell("iron", lerp(EL, WR, 0.02) + A((0.35, 0.5, 0)), lerp(EL, WR, 1.12) + A((0.35, 0, 0)), 2.05, 1.72, -95, 95, 0.34, 7, ref=(1, 0, -0.25), ew=0.36, box=0.8)
    for i in range(2):
        b = lerp(EL, WR, 0.25 + 0.36 * i) + A((2.1, 0, 0.3))
        g = g + plate("iron2", [(-0.5, -1.7), (0.9, 0.4), (3.0 - 0.7 * i, 2.9 - 0.5 * i), (0.9, 1.9), (-0.5, 1.2)], b, unit(A((1, 0.1, 0.2))), UP, 0.16, 0.08, edge="edge", edge_w=0.2, box=0.4)
    m.pair("PlFo*", g, phase=P)
    # (thighs and shins)
    m.jpair("PlTh*", "Leg*", lerp(HI, KN, 0.3) + A((1.6, 0, -1.0)))
    g = shell("iron", lerp(HI, KN, 0.10) + A((0.3, 0, -0.2)), lerp(HI, KN, 0.78) + A((0.2, 0, -0.3)), 2.75, 2.05, -62, 74, 0.32, 6, ref=(0.5, 0, -1), ew=0.34, box=0.7)
    m.pair("PlTh*", g + shell("iron2", lerp(HI, KN, -0.02) + A((0.6, 0.3, 0)), lerp(HI, KN, 0.34) + A((0.7, 0, 0)), 3.0, 3.1, 0, 110, 0.3, 5, ref=(0.5, 0, -1), ew=0.3, box=0.3), phase=P)
    m.jpair("PlSn*", "Shin*", lerp(KN, AN, 0.3) + A((0, 0, -1.4)))
    g = shell("iron", lerp(KN, AN, 0.05) + A((0, 0, -0.1)), lerp(KN, AN, 1.05), 2.0, 1.95, -96, 96, 0.34, 7, ew=0.36, flare=0.35, box=0.8)
    g = g + hull("iron2", [KN + A(p) for p in ((-1.0, 1.1, -1.5), (1.0, 1.1, -1.5), (-1.2, -0.9, -1.6), (1.2, -0.9, -1.6), (0, 3.0, -2.6), (0, 0.4, -3.3), (0, -1.5, -2.5))], box=0.5)
    m.pair("PlSn*", g, phase=P)
    # (the back frame: half of a gate it carries, its arms out past its shoulders)
    J("PlBack", "Chest", (0, 24.5, 4.2))
    g = G()
    for s in (1, -1):
        for i, (x, y, L, w, a) in enumerate(((2.3, 25.5, 9.8, 1.5, 24), (3.6, 23.4, 9.0, 1.3, 52), (3.6, 21.0, 7.4, 1.1, 84), (2.9, 18.8, 5.8, 1.0, 116))):
            d = A((s * sn(a), cs(a), 0.16))
            o = [(-w * 0.5, 0), (w * 0.5, 0), (w * 0.62, L * 0.55), (w * 0.2, L * 0.62), (w * 0.34, L), (-w * 0.3, L * 0.86), (-w * 0.62, L * 0.5)]
            o = o if s > 0 else [(-p, q_) for p, q_ in o][::-1]
            g = g + plate("iron" if i % 2 == 0 else "stone2", o, (s * x, y, 4.6), unit(np.cross(d, A((0, 0, 1)))) * 1, unit(d), 0.34, 0.14, edge="edge", edge_w=0.26, box=0.5)
    g = g + block("iron2", (0, 22.6, 4.5), (3.0, 10.5, 1.3), 0.3, box=0.6)
    for i in range(4):
        g = g + block("vein" if i % 2 == 0 else "gold", (0, 26.4 - 2.3 * i, 5.2), (1.5, 0.18, 0.16), 0, rotm("z", 45 if i % 2 else 0), box=0)
    m.add("PlBack", g, phase=P)
    # (and over the mask a brow that closes, three points on it)
    J("PlHead", "Head", (0, 31.2, -0.4))
    g = G()
    for s in (1, -1):
        g = g + shell("iron", (0, 29.6, 0.1), (0, 32.3, 0.3), 2.0, 1.6, s * 40, s * 165, 0.24, 5, ew=0.24, box=0.3)
        g = g + spike("iron2", (s * 1.5, 31.6, -0.6), (s * 2.5, 35.0, 0.6), 0.42, n=4, flat=0.5, bend=(s * 0.5, 0, 0), box=0.4)
    g = g + plate("iron", [(-1.35, 0.1), (0, -0.55), (1.35, 0.1), (0.9, 1.1), (0, 2.5), (-0.9, 1.1)], (0, 31.25, -1.72), (1, 0, 0), unit(A((0, 1, 0.34))), 0.16, 0.06, edge="edge", edge_w=0.2, box=0.4)
    m.add("PlHead", g, phase=P)


def bare(m, SH, EL, WR, HI, KN, AN):
    """broken: the chest in two halves with the core bare between them, and pieces of it hanging round it"""
    J = m.joint
    P = BROKEN
    for s in (1, -1):
        S = "R" if s > 0 else "L"
        J("Split" + S, "Chest", (s * 2.2, 20.8, 2.4))
        f = Form(0.8).egg((s * 1.9, 23.3, 0.9), (3.0, 4.2, 2.8)).cone((s * 4.6, 23.9, 1.2), (s * 2.6, 18.9, 0.9), 1.9, 1.2).egg((s * 3.0, 24.4, -1.8), (2.2, 1.9, 1.4), rotm("z", -8 * s)).cone((s * 1.5, 27.0, 1.0), (s * 4.9, 26.1, 0.7), 1.2, 1.5).egg((s * 2.7, 24.4, 3.0), (2.1, 2.7, 1.2))
        f.cut((0, 23.2, -2.0), (2.3, 3.6, 3.4), k=0.3).cut((s * 0.2, 25.9, -2.6), (0.9, 1.9, 2.0), k=0.2)
        inner = lambda c, r, s=s: np.linalg.norm((c - A((0, 23.2, -1.8))) / A((3.0, 4.4, 3.8))) < 1.02 or r.random() < 0.10  # noqa: E731
        g = stone(f, 250, 30, crack=0.17, deep=0.42, seed=31 if s > 0 else 32, lit=inner, lift=0.28, n=46, vary=0.2)
        g.boxes = [(A((s * 2.9, 23.5, 0.8)), np.eye(3), A((4.4, 7.4, 5.6)), "stone", 1.0, "Block")]
        m.add("Split" + S, g, phase=P)
    # (the neck goes with neither)
    m.add("Chest", along(stone(Form(0.4).cone((0, 25.4, 1.6), (0, 28.8, 0.1), 1.25, 1.35), 50, 8, crack=0.12, deep=0.25, seed=3, n=24, lit=lambda c, r: r.random() < 0.3), (0, 25, 1.5), (0, 28.8, 0), "stone", 0.5), phase=P)
    J("Core", "Chest", (0, 23.3, -1.5))
    c = A((0, 23.3, -1.5))
    g = gem("core", c, 1.9, 2.9, 1.9, n=6, low=0.5, waist=0.3, box=0.8)
    for i in range(6):
        a = 60 * i + 20
        d = A((sn(a), 0.5 * (-1) ** i, -cs(a)))
        g = g + gem("violet" if i % 2 else "core", c + d * 1.45, 0.34, 1.1, n=4, R=basis(unit(d + UP * 1.5)), box=0)
    m.add("Core", g, phase=P)
    J("CoreRing", "Core", c)
    m.add("CoreRing", hoop("stone2", c, 2.1, 0.42, 0.34, [(-140, -20), (10, 120), (140, 205)], n=16, axis=(0.2, 1, 0.1), lit=0.5, seed=8).plain(), phase=P)
    for i, (at, r, par) in enumerate((((9.6, 27.4, -0.6), 1.25, "Chest"), ((-10.2, 24.6, 0.8), 1.5, "Chest"), ((5.6, 20.4, -4.4), 0.9, "Chest"), ((-4.8, 28.9, 2.6), 1.0, "Chest"), ((-5.6, 18.6, -3.6), 1.0, "Torso"), ((6.4, 12.4, -2.6), 1.15, "Body"), ((-6.6, 9.8, -1.6), 0.95, "Body"), ((2.4, 29.9, 3.2), 0.85, "Chest"))):
        J("Loose%d" % (i + 1), par, at)
        g = stone(Form(0.3).slab(at, (r * 1.7, r * 2.1, r * 1.2), rotm("z", 20 * i) @ rotm("x", 31 * i), rnd=0.2).egg(A(at) + A((r * 0.4, r * 0.5, 0)), r * 0.9), 46, 7, crack=0.09, deep=0.24, seed=40 + i, n=22, lit=lambda c, q: q.random() < 0.22, flat=0.6, box=0.6)
        m.add("Loose%d" % (i + 1), g + rubble("stone2", at, 3, r * 1.7, r * 0.26, seed=i + 3), phase=P)


# ══ THE GUARDIANS ════════════════════════════════════════════════════════════
def man(m, P, tris=1.0, veins=0.0, seed=1, slot="stone", crack=0.07, deep=0.2, skip=(), feet=True, fists=True, metal=True):
    """a body of stone by its joints (P: hip, belly, chest, neck, head, sh, el, wr, leg, knee, ankle; w: how wide the chest,
    d: how deep, t: how thick a limb): the joints, and the stone of each"""
    J = m.joint
    w, d, t = P["w"], P["d"], P["t"]
    y = lambda q: A(P[q])  # noqa: E731
    J("Body", None, y("hip"))
    J("Torso", "Body", y("belly"))
    J("Chest", "Torso", y("chest"))
    J("Head", "Chest", y("neck"))
    SH, EL, WR, HI, KN, AN = (y(q) for q in ("sh", "el", "wr", "leg", "knee", "ankle"))
    m.jpair("Arm*", "Chest", SH)
    m.jpair("Fore*", "Arm*", EL)
    m.jpair("Hand*", "Fore*", WR)
    lit = (lambda c, r: r.random() < veins) if veins else None
    N = lambda q: int(q * tris)  # noqa: E731
    o = dict(crack=crack, deep=deep, slot=slot, lit=lit)
    k = w / 4.0
    top, low = y("neck"), y("chest")
    H = float(top[1] - low[1])
    c = (top + low) / 2
    if "Chest" not in skip:
        f = Form(0.8 * k).egg(c + A((0, H * 0.10, 0.1 * d)), (w * 0.98, H * 0.60, d)).cone(SH * A((0.72, 1, 1)) + A((0, -0.1 * H, 0.2 * d)), low + A((w * 0.55, -0.1 * H, 0.1 * d)), 0.44 * w, 0.30 * w).egg(c + A((0.54 * w, 0.20 * H, -0.62 * d)), (0.56 * w, 0.27 * H, 0.45 * d), rotm("z", -8)).cone(top + A((0.25 * w, -0.12 * H, 0.2 * d)), SH * A((0.8, 1, 1)) + A((0, 0.02 * H, 0.1)), 0.28 * w, 0.32 * w).both().cone(top + A((0, -0.15 * H, 0.1)), top + A((0, 0.10 * H, 0)), 0.36 * w, 0.30 * w)
        g = stone(f, N(200), 24, seed=seed, half=True, n=40, **o)
        g.boxes = [(c + A((0, 0, 0.1 * d)), np.eye(3), A((w * 2.0, H * 1.0, d * 1.8)), slot, 1.0, "Block")]
        m.add("Chest", g)
    if "Torso" not in skip:
        a, b = low + A((0, 0.10 * H, 0)), y("hip")
        h = float(a[1] - b[1])
        f = Form(0.5 * k).egg((a + b) / 2, (w * 0.68, h * 0.72, d * 0.72)).egg((a + b) / 2 + A((0.24 * w, 0.16 * h, -0.55 * d)), (0.25 * w, 0.20 * h, 0.24 * d)).egg((a + b) / 2 + A((0.22 * w, -0.18 * h, -0.55 * d)), (0.23 * w, 0.19 * h, 0.24 * d)).both()
        g = stone(f, N(110), 14, seed=seed + 1, half=True, n=34, **o)
        g.boxes = [((a + b) / 2, np.eye(3), A((w * 1.4, h * 1.1, d * 1.3)), slot, 1.0, "Block")]
        m.add("Torso", g)
    if "Body" not in skip:
        b = y("hip")
        f = Form(0.5 * k).egg(b, (w * 0.74, 0.42 * w, d * 0.74)).egg(HI + A((-0.1 * w, -0.1 * w, 0.35 * d)), (0.42 * w, 0.46 * w, 0.48 * d)).both()
        g = stone(f, N(80), 10, seed=seed + 2, half=True, n=30, **o)
        g.boxes = [(b, np.eye(3), A((w * 1.5, 0.8 * w, d * 1.45)), slot, 1.0, "Block")]
        m.add("Body", g)
    u = lambda a, b, q: lerp(a, b, q)  # noqa: E731
    if "Arm" not in skip:
        L = float(np.linalg.norm(EL - SH))
        f = Form(0.4 * k).egg(SH + A((0.08 * t, 0, 0)), (1.32 * t, 1.42 * t, 1.32 * t)).cone(SH, EL, t, 0.72 * t).egg(u(SH, EL, 0.55) + A((-0.15 * t, 0, -0.55 * t)), (0.72 * t, 0.3 * L, 0.66 * t)).egg(u(SH, EL, 0.5) + A((0.1 * t, 0, 0.6 * t)), (0.74 * t, 0.34 * L, 0.62 * t))
        m.pair("Arm*", along(stone(f, N(110), 14, seed=seed + 3, n=32, **o), SH, EL, slot))
    if "Fore" not in skip:
        L = float(np.linalg.norm(WR - EL))
        f = Form(0.35 * k).cone(EL, WR, 0.82 * t, 0.55 * t).egg(u(EL, WR, 0.32) + A((0.36 * t, 0, -0.2 * t)), (0.66 * t, 0.36 * L, 0.72 * t)).egg(u(EL, WR, 0.36) + A((-0.25 * t, 0, 0.2 * t)), (0.6 * t, 0.34 * L, 0.62 * t))
        m.pair("Fore*", along(stone(f, N(96), 12, seed=seed + 4, n=32, **o), EL, WR, slot))
    if fists:
        for S in "RL":
            fist(m, S, WR, P.get("hand", t * 0.52), seed + 5, slot)
    if "Leg" not in skip:
        m.jpair("Leg*", "Body", HI)
        m.jpair("Shin*", "Leg*", KN)
        m.jpair("Foot*", "Shin*", AN)
        tl = P.get("tl", t * 1.22)
        L = float(np.linalg.norm(KN - HI))
        f = Form(0.45 * k).cone(HI, KN, 1.05 * tl, 0.72 * tl).egg(u(HI, KN, 0.48) + A((0.22 * tl, 0, -0.42 * tl)), (0.76 * tl, 0.42 * L, 0.72 * tl)).egg(u(HI, KN, 0.5) + A((0, 0, 0.55 * tl)), (0.74 * tl, 0.42 * L, 0.62 * tl))
        m.pair("Leg*", along(stone(f, N(110), 14, seed=seed + 6, n=32, **o), HI, KN, slot))
        L = float(np.linalg.norm(AN - KN))
        f = Form(0.35 * k).cone(KN, AN, 0.72 * tl, 0.48 * tl).egg(u(KN, AN, 0.34) + A((0.05 * tl, 0, 0.45 * tl)), (0.64 * tl, 0.32 * L, 0.62 * tl)).egg(KN + A((0, 0.05 * L, -0.5 * tl)), (0.5 * tl, 0.16 * L, 0.36 * tl))
        m.pair("Shin*", along(stone(f, N(96), 12, seed=seed + 7, n=32, **o), KN, AN, slot))
        if feet:
            z = P.get("foot", (1.25 * tl, 0.75 * tl, 2.5 * tl))
            m.pair("Foot*", foot(slot, AN * A((1, 0, 1)) + A((0.02, 0, -0.18 * z[2])), z, tris=50, seed=seed + 8, k=k * 0.8, metal=metal))
    return SH, EL, WR, HI, KN, AN


def fist(m, S, w, k, seed=1, slot="stone"):
    """a hand shut round something that lies front to back in it (k: half as wide as it is)"""
    w = A(w)
    c = w + A((-0.10 * k, -1.5 * k, 0))
    g = stone(Form(0.3 * k).slab(c + A((0.35 * k, 0.1 * k, 0)), (1.5 * k, 2.3 * k, 2.5 * k), rnd=0.4 * k).cone(w + A((0, 0.4 * k, 0)), c, 0.95 * k, 1.0 * k), 50, 9, crack=0.06 * k, deep=0.16 * k, seed=seed, n=26, slot=slot)
    for i in range(4):
        z = (-0.95 + 0.63 * i) * k
        p = [c + A((0.55 * k, -1.05 * k, z)), c + A((-0.35 * k, -1.45 * k, z)), c + A((-1.05 * k, -0.95 * k, z)), c + A((-1.0 * k, -0.25 * k, z))]
        g = g + limb(slot, p, [0.36 * k, 0.36 * k, 0.34 * k, 0.28 * k], n=5, sq=0.5, cap=(0.2, 0.3), box=0)
    g = g + limb(slot, [c + A((0, 0.6 * k, -1.2 * k)), c + A((-0.9 * k, 0.1 * k, -1.35 * k)), c + A((-1.25 * k, -0.6 * k, -1.0 * k))], [0.42 * k, 0.38 * k, 0.28 * k], n=5, sq=0.5, cap=(0.2, 0.3), box=0)
    g.boxes = [(c, np.eye(3), A((2.3 * k, 2.6 * k, 2.6 * k)), slot, 0.8, "Block")]
    m.add("Hand" + S, g if S == "R" else g.mirror())
    f = 1 if S == "R" else -1
    m.point("Grip" + S, "Hand" + S, c * A((f, 1, 1)) + A((-0.45 * k * f, -0.4 * k, 0)))


def flip(o, s):
    """an outline for the left side, still the same way round"""
    return o if s > 0 else [(-a, b) for a, b in o][::-1]


def held(b, gr, edge=1):
    """what was drawn standing, its edge to the right, laid forward in the hand with its edge down"""
    return b.turn(basis((0, 0, -1), x=(0, -edge, 0))).move(gr)


def blade(slot, L, w, t, chips=6, seed=1, tip=0.0, edge="edge", runes=0, y0=0.0):
    """a slab of a blade standing on the origin, flat to the front, its edges eaten away. tip: how much its end slopes"""
    rng = random.Random(seed)
    R_, L_ = [], []
    n = 7
    for i in range(n + 1):
        u = i / n
        for side, out in ((1, R_), (-1, L_)):
            x = side * w * 0.5 * (1.0 if 0 < i else 0.86)
            out.append((x + (rng.uniform(-0.12, 0.03) * w * side if 0 < i < n else 0), y0 + (L - (tip * w if side > 0 else 0)) * u))
    for q in range(chips):
        side = R_ if rng.random() < 0.7 else L_
        i = rng.randint(1, n - 2)
        p = side[i]
        sg = 1 if p[0] > 0 else -1
        side[i] = (p[0] - sg * w * rng.uniform(0.07, 0.15), p[1])
    o = R_ + L_[::-1]
    g = plate(slot, o, (0, 0, 0), (1, 0, 0), UP, t * 0.5, t * 0.42, rim=t * 0.06, box=0)
    for s in (1, -1):
        g = g + plate("deep", [(-w * 0.10, y0 + L * 0.06), (w * 0.10, y0 + L * 0.06), (w * 0.10, y0 + L * 0.76), (0, y0 + L * 0.82), (-w * 0.10, y0 + L * 0.76)], (0, 0, -s * t * 0.5), (s, 0, 0), UP, 0.02, 0.0, box=0)
        for i in range(runes):
            y = y0 + L * (0.12 + 0.62 * i / max(1, runes - 1))
            g = g + block("vein" if i % 3 == 1 else edge, (0, y, -s * (t * 0.5 + 0.03)), (w * 0.13, L * 0.012, 0.06), 0, rotm("z", 45 * ((i * 3) % 4)), box=0)
    g.boxes = [(A((0, y0 + L / 2, 0)), np.eye(3), A((w, L, t)), slot, 1.0, "Block")]
    return g


@design("sys_sentinel")
def sentinel(k):
    """as broad as a gate, all plate; a helm with no more than a slit; the blade they ended people with"""
    m = new(k)
    P = dict(hip=(0, 8.6, 0.1), belly=(0, 9.4, 0.2), chest=(0, 11.2, 0.3), neck=(0, 15.9, 0.0), sh=(3.9, 14.6, 0.2), el=(5.1, 11.2, 0.3), wr=(5.6, 8.0, -0.5), leg=(1.7, 8.5, 0.1), knee=(2.3, 4.8, -0.2), ankle=(2.5, 1.3, 0.3), w=2.9, d=2.0, t=1.15, tl=1.4, hand=0.66, foot=(1.9, 1.1, 3.3))
    SH, EL, WR, HI, KN, AN = man(m, P, 0.9, veins=0.05, seed=50)
    c = A((0, 17.3, -0.1))
    sec = lambda y, r, z: [A((x * r, y, c[2] + q * z)) for x, q in ((-0.55, -1.0), (0.55, -1.0), (1.0, -0.25), (0.95, 0.75), (0.4, 1.0), (-0.4, 1.0), (-0.95, 0.75), (-1.0, -0.25))]  # noqa: E731
    pts = [p for y, r, z in ((15.7, 1.05, 1.25), (16.6, 1.25, 1.45), (17.9, 1.22, 1.42), (18.6, 1.0, 1.15), (19.0, 0.5, 0.6)) for p in sec(y, r, z)]
    g = hull("iron", pts, box=1.0)
    g = g + block("deep", (0, 17.35, -1.42), (1.9, 0.34, 0.5), 0.05, box=0) + block("eye", (0, 17.35, -1.60), (1.35, 0.12, 0.2), 0, box=0.1)
    g = g + plate("iron2", [(-0.22, -1.6), (0.22, -1.6), (0.3, 1.2), (0, 1.9), (-0.3, 1.2)], (0, 17.2, -1.62), (1, 0, 0), unit(A((0, 1, 0.12))), 0.12, 0.05, edge="edge", edge_w=0.1, box=0)
    for s in (1, -1):
        for i in range(3):
            g = g + block("deep", (s * (0.45 + 0.22 * i), 16.4, -1.48 + 0.10 * i), (0.09, 0.6, 0.12), 0, box=0)
        g = g + plate("iron2", [(-0.5, 0), (0.6, -0.2), (0.9, 1.4), (0.3, 2.3), (-0.3, 1.2)], (s * 1.25, 17.4, 0.3), (0, 0, 1), unit(A((s * 0.22, 1, 0))), 0.10, 0.10, edge="edge", edge_w=0.12, box=0.2)
    m.add("Head", g)
    m.point("Eyes", "Head", (0, 17.35, -1.9))
    T = lambda g: m.add("Chest", g, gear=True)  # noqa: E731
    for s in (1, -1):
        T(plate("iron", flip([(0.05, 2.2), (0.05, -2.9), (1.6, -2.3), (2.9, -0.9), (3.3, 1.0), (2.3, 2.4)], s), (0, 13.6, -2.45), unit(A((1, 0, s * 0.34))), unit(A((0, 1, -0.08))), 0.20, 0.08, edge="edge", edge_w=0.26, box=0.6))
        T(plate("iron2", flip([(0.3, 1.4), (0.3, -0.7), (1.3, -0.5), (2.3, 0.7), (1.9, 1.6)], s), (0, 13.8, -2.75), unit(A((1, 0, s * 0.34))), unit(A((0, 1, -0.08))), 0.12, 0.05, edge="edge", edge_w=0.14, box=0))
        T(shell("iron", (0, 14.9, 0.2), (0, 16.9, 0.1), 2.1, 1.9, s * 24, s * 172, 0.2, 6, ew=0.2, flare=0.3, box=0.3))
        T(plate("iron2", [(-1.3, 2.0), (-1.1, -1.6), (0.2, -2.6), (1.5, -1.0), (1.3, 2.3)], (s * 1.5, 13.4, 2.25), (-1, 0, 0), unit(A((0, 1, 0.06))), 0.2, 0.08, edge="edge", edge_w=0.22, box=0.5))
    m.jpair("PlSh*", "Chest", SH + A((0.3, 0.8, 0)))
    g = G()
    for i in range(3):
        g = g + shell("iron" if i % 2 == 0 else "iron2", (3.1 + 0.55 * i, 16.4 - 0.25 * i, 0.15), (4.7 + 0.75 * i, 14.2 - 0.75 * i, 0.15), 1.75 + 0.18 * i, 2.2 - 0.02 * i, -104, 104, 0.24, 7, ref=(0.55, 1, 0), ew=0.24, box=0.7 if i == 0 else 0.4)
    g = g + hull("stone2", [A((4.0, 17.0, 0.1)) + A(p) for p in ((-0.9, -0.6, -1.3), (0.9, -1.2, -1.3), (-0.9, -0.6, 1.3), (0.9, -1.2, 1.3), (-0.7, 0.7, -0.9), (0.2, 0.9, -0.5), (-0.7, 0.5, 0.9), (0.3, 0.6, 0.4))], box=0.3)
    m.pair("PlSh*", g, gear=True)
    m.pair("Fore*", shell("iron", lerp(EL, WR, 0.06), lerp(EL, WR, 1.0), 1.22, 1.0, -140, 140, 0.18, 8, ref=(1, 0, -0.3), ew=0.22, box=0.5), gear=True)
    m.add("Body", shell("iron2", (0, 8.5, 0.1), (0, 9.3, 0.1), 2.5, 2.35, -180, 180, 0.18, 14, ew=0.16, deep=0.8, box=0.4), gear=True)
    for i in range(8):
        a = 22.5 + 45 * i
        d = A((sn(a), 0, -cs(a)))
        L = 3.3 if abs(cs(a)) > 0.5 else 2.7
        m.add("Body", plate("iron" if i % 2 else "iron2", [(-0.95, 0), (-1.15, -L * 0.8), (0, -L), (1.15, -L * 0.8), (0.95, 0)], A((d[0] * 2.65, 8.6, 0.1 + d[2] * 2.1)), (-d[2], 0, d[0]), unit(A((-d[0] * 0.22, 1, -d[2] * 0.22))), 0.13, 0.05, edge="edge", edge_w=0.2, box=0.3), gear=True)
    m.pair("Leg*", shell("iron", lerp(HI, KN, 0.3), lerp(HI, KN, 0.95), 1.55, 1.35, -90, 100, 0.18, 6, ref=(0.3, 0, -1), ew=0.2, box=0.4), gear=True)
    m.pair("Shin*", shell("iron", lerp(KN, AN, 0.0), lerp(KN, AN, 1.02), 1.32, 1.22, -110, 110, 0.2, 7, ew=0.22, flare=0.25, box=0.5) + hull("iron2", [KN + A(p) for p in ((-0.7, 0.7, -1.0), (0.7, 0.7, -1.0), (-0.8, -0.6, -1.0), (0.8, -0.6, -1.0), (0, 1.5, -1.5), (0, 0.1, -2.0), (0, -1.0, -1.5))], box=0.2), gear=True)
    gr = m.points["GripR"][1]
    m.joint("Weapon", "HandR", gr)
    b = blade("iron", 12.2, 3.1, 0.62, chips=7, seed=4, tip=0.16, runes=7, y0=1.3)
    b = b + block("iron2", (0, 0.95, 0), (3.9, 0.7, 1.0), 0.18, box=0.5) + block("edge", (0, 1.45, 0), (2.6, 0.4, 0.86), 0.1, box=0) + limb("deep", [(0, 0.8, 0), (0, -3.6, 0)], 0.26, n=7, sq=0, box=0.4) + blob("iron", (0, -3.9, 0), (0.55, 0.55, 0.55), seg=(4, 6), k=4, box=0.2)
    for i in range(5):
        b = b + ring("iron2", (0, 0.2 - 0.75 * i, 0), 0.27, 0.06, n=7, box=0)
    m.add("Weapon", held(b, gr), gear=True)
    m.point("Tip", "Weapon", gr + A((0, 0, -13.4))).point("Grip2", "Weapon", gr + A((0, 0, 2.3))).point("Edge", "Weapon", gr + A((0, -1.5, -8)))
    return m


@design("sys_judicator")
def judicator(k):
    """tall and narrow, a robe of stone slabs to the floor, arms out like a balance; round its head and its hands hang
    broken figures, and what it judges with comes out of those"""
    m = new(k)
    P = dict(hip=(0, 7.6, 0.1), belly=(0, 8.4, 0.1), chest=(0, 9.9, 0.1), neck=(0, 13.6, 0.0), sh=(2.3, 12.7, 0.1), el=(3.2, 9.4, 0.2), wr=(3.6, 6.3, -0.3), leg=(0.9, 7, 0), knee=(1, 4, 0), ankle=(1, 1, 0), w=1.75, d=1.25, t=0.6, hand=0.5)
    SH, EL, WR = man(m, P, 0.8, veins=0.06, seed=70, skip=("Leg",), fists=False)[:3]
    for S in "RL":
        hand(m, S, WR, 0.62, tris=50, seed=9, fat=0.9)
    g = G()
    for s in (1, -1):
        g = g + plate("pale", flip([(0.04, -1.3), (0.5, -1.1), (0.78, 0.3), (0.72, 1.7), (0.34, 2.75 if s > 0 else 2.3), (0.10, 1.9)], s), (0, 14.9, -0.75), unit(A((1, 0, s * 0.55))), unit(A((0, 1, 0.05))), 0.13, 0.05, edge="pale2", edge_w=0.13, box=0.5)
    g = g + block("vein", (0, 15.1, -0.66), (0.10, 2.5, 0.16), 0, box=0.1) + along(stone(Form(0.3).egg((0, 15.1, 0.1), (0.85, 1.6, 0.85)).cone((0, 13.3, 0), (0, 14.6, 0), 0.55, 0.6), 56, 9, crack=0.05, deep=0.12, seed=3, n=24, half=True), (0, 13.6, 0), (0, 16.6, 0), "stone", 1.0)
    m.add("Head", g)
    m.point("Eyes", "Head", (0, 15.1, -1.0))
    for s in (1, -1):
        m.add("Chest", plate("iron", flip([(-1.9, -0.35), (1.7, -0.5), (2.1, 0.25), (0.2, 0.6), (-1.9, 0.5)], s), (s * 2.0, 13.75, 0.0), (1, 0, 0), (0, 0, -1), 0.16, 0.06, edge="edge", edge_w=0.16, box=0.4), gear=True)
        m.add("Chest", plate("iron2", flip([(0, 0), (0, -2.9), (0.5, -3.3), (1.35, -2.4), (1.25, 0)], s), (s * 0.15, 13.2, -1.35), unit(A((1, 0, s * 0.3))), UP, 0.12, 0.05, edge="edge", edge_w=0.14, box=0.3), gear=True)
    for n, a0 in (("RobeF", 0), ("RobeR", 90), ("RobeB", 180), ("RobeL", 270)):
        d = A((sn(a0), 0, -cs(a0)))
        m.joint(n, "Body", A((0, 7.7, 0.1)) + d * 1.0)
        for i in range(3):
            a = a0 + (i - 1) * 30
            d = A((sn(a), 0, -cs(a)))
            L = 7.5 - 0.35 * (i % 2)
            o = [(-0.62, 0.1), (-0.9, -L), (0.1, -L * 0.965), (0.86, -L), (0.98, -L * 0.72), (0.62, 0.1)]
            m.add(n, plate("stone" if i % 2 else "stone2", o, A((d[0] * 1.35, 7.6, 0.1 + d[2] * 1.05)), (-d[2], 0, d[0]), unit(A((-d[0] * 0.17, 1, -d[2] * 0.17))), 0.16, 0.07, edge="iron", edge_w=0.15, box=0.7), gear=True)
            if i == 1:
                for q in range(4):
                    y = 6.4 - 1.35 * q
                    r = 1.05 + (7.6 - y) * 0.175 + 0.28
                    m.add(n, block("vein" if q == 1 else "gold", A((d[0] * (r + 0.25), y, 0.1 + d[2] * r)), (0.7, 0.09, 0.09), 0, basis(UP, x=(-d[2], 0, d[0])) @ rotm("z", 45 * (q % 3)), box=0), gear=True)
    m.add("Body", shell("iron", (0, 7.4, 0.1), (0, 8.3, 0.1), 1.5, 1.35, -180, 180, 0.14, 12, ew=0.14, deep=0.8, box=0.3), gear=True)
    m.add("Body", along(stone(Form(0.5).cone((0, 7.4, 0.1), (0, 0.9, 0.1), 1.1, 1.9), 60, 8, crack=0.08, deep=0.2, seed=5, n=24, hide=lambda c, n: n[1] < -0.8), (0, 7.4, 0), (0, 0.6, 0), "stone", 0.8))
    figures(m, (0, 15.3, 0.9), WR)
    return m


def strut(slot, a, b, w=0.22, d=0.3, lit=None):
    """a straight bar of a figure, torn at one end, a line of light in it"""
    a, b = A(a), A(b)
    R = basis(unit(b - a), x=np.cross(unit(b - a), A((0, 0, 1))) if abs(unit(b - a)[2]) < 0.9 else (1, 0, 0))
    L = float(np.linalg.norm(b - a))
    g = block(slot, (a + b) / 2, (w, L, d), 0.05, R, box=0.6)
    if lit:
        for s in (1, -1):
            g = g + block(lit, (a + b) / 2 + R @ A((0, 0, s * d * 0.5)), (w * 0.3, L * 0.72, 0.06), 0, R, box=0)
    return g + K.rock(slot, b + unit(b - a) * w * 1.3, (w * 0.5, w * 0.5, w * 0.4), seed=int(L * 100) % 97, seg=(3, 5), jag=0.2, box=0)


def figures(m, h, WR):
    h = A(h)
    m.joint("FrameHead", "Head", h)
    m.joint("FrameHead2", "Head", h + A((0, 0, 0.5)))
    R = 3.1
    q = [A((R * sn(a), R * cs(a), 0)) for a in (0, 90, 180, 270)]
    m.add("FrameHead", strut("iron", h + q[0], h + lerp(q[0], q[1], 0.96), lit="vein") + strut("iron", h + q[2], h + lerp(q[2], q[1], 0.62), lit="vein") + strut("iron", h + q[2], h + lerp(q[2], q[3], 0.95)) + strut("iron", h + q[0], h + lerp(q[0], q[3], 0.5), lit="vein"), gear=True)
    R = 4.3
    t = [A((R * sn(a), R * cs(a) - 0.2, 0.5)) for a in (0, 120, 240)]
    m.add("FrameHead2", strut("edge", h + lerp(t[0], t[1], 0.12), h + lerp(t[0], t[1], 0.9), 0.16, 0.2) + strut("edge", h + lerp(t[2], t[0], 0.05), h + lerp(t[2], t[0], 0.55), 0.16, 0.2) + strut("edge", h + lerp(t[1], t[2], 0.3), h + lerp(t[1], t[2], 0.95), 0.16, 0.2), gear=True)
    for s in (1, -1):
        S = "R" if s > 0 else "L"
        c = (WR + A((0, -1.7, 0))) * A((s, 1, 1))
        m.joint("Frame" + S, "Hand" + S, c)
        g = G()
        r = 1.9
        for i, (a, f) in enumerate(((0, 1.0), (60, 1.0), (120, 0.6), (240, 0.9), (300, 0.45))):
            p, e = A((r * sn(a), 0, -r * cs(a))), A((r * sn(a + 60), 0, -r * cs(a + 60)))
            g = g + strut("iron", c + p, c + lerp(p, e, 0.94 * f), 0.17, 0.17, lit="vein" if i in (0, 3) else None)
        m.add("Frame" + S, g, gear=True)


@design("sys_hollow")
def hollow(k):
    """long thin limbs, a head like an egg with a hole where a face would be, rags of stone, two short hooks"""
    import sys_stone

    m = new(k)
    P = dict(hip=(0, 6.5, 0.2), belly=(0, 7.1, 0.3), chest=(0, 8.3, 0.2), neck=(0, 10.7, -0.5), sh=(1.75, 10.1, -0.1), el=(2.5, 7.2, 0.4), wr=(2.8, 4.3, -0.4), leg=(0.8, 6.4, 0.2), knee=(1.15, 3.6, -0.5), ankle=(1.25, 0.85, 0.5), w=1.35, d=0.95, t=0.46, tl=0.56, hand=0.34, foot=(0.72, 0.5, 1.9))
    SH, EL, WR, HI, KN, AN = man(m, P, 0.85, veins=0.05, seed=90, crack=0.045, deep=0.13, metal=False)
    c = A((0, 11.85, -0.75))
    f = Form(0.2).egg(c, (0.82, 1.18, 0.98)).cone((0, 10.4, -0.4), (0, 11.2, -0.6), 0.36, 0.42)
    f.cut(c + A((0, -0.02, -0.92)), (0.52, 0.80, 0.85), k=0.12)
    v, fc = sys_stone.rough(f, 300, 40, True)
    v, fc = np.array(v), np.array(fc)
    dark = lambda p: ((p[0] / 0.56) ** 2 + ((p[1] - c[1]) / 0.84) ** 2) < 1 and p[2] < c[2] + 0.1 and np.linalg.norm((p - c) / A((0.82, 1.18, 0.98))) < 0.93  # noqa: E731
    g = G(v, fc.tolist(), ["deep" if dark(p) else "pale" for p in v[fc].mean(1)], [1.0] * len(fc))
    g.boxes = [(c, np.eye(3), A((1.5, 2.2, 1.8)), "pale", 1.0, "Block")]
    m.add("Head", g)
    m.point("Eyes", "Head", c + A((0, 0, -0.9)))
    for s in (1, -1):
        m.add("Chest", plate("cloth", flip([(0, 0), (0, -1.5), (0.4, -2.6), (0.9, -1.3), (1.3, -2.2), (2.0, -0.9), (1.5, 0.1)], s), (s * 0.1, 10.9, -1.05), unit(A((1, 0, s * 0.45))), unit(A((0, 1, 0.12))), 0.08, 0.03, edge="stone2", edge_w=0.09, box=0.4), gear=True)
        m.add("Chest", shell("cloth", (0, 10.0, -0.1), (0, 11.2, -0.4), 1.55, 0.95, s * 20, s * 178, 0.12, 5, ew=0.12, edge="stone2", box=0.3), gear=True)
    for n, at, L, w, out, lean in (("ClothB", (0, 10.3, 1.0), 6.4, 0.9, (0, 0, 1), 0.16), ("ClothF", (0, 6.6, -0.9), 3.7, 0.62, (0, 0, -1), 0.05), ("ClothR", (0.95, 6.6, 0.3), 4.3, 0.55, (1, 0, 0.3), 0.10), ("ClothL", (-0.95, 6.6, 0.3), 3.3, 0.55, (-1, 0, 0.3), 0.10)):
        out = unit(A(out))
        m.joint(n, "Chest" if n == "ClothB" else "Body", at)
        u = np.cross(UP, out)
        o = [(-w * 0.8, 0), (-w * 1.05, -L * 0.62), (-w * 0.35, -L * 0.95), (w * 0.05, -L * 0.78), (w * 0.62, -L), (w * 0.55, -L * 0.72), (w, -L * 0.6), (w * 0.8, 0)]
        m.add(n, plate("cloth", o, A(at) + out * 0.08, u, unit(UP - out * lean), 0.08, 0.03, edge="stone2", edge_w=0.09, box=0.6), gear=True)
    m.pair("Fore*", shell("iron2", lerp(EL, WR, 0.35), lerp(EL, WR, 0.98), 0.50, 0.42, -130, 130, 0.08, 6, ref=(1, 0, -0.2), ew=0.1, box=0.2), gear=True)
    for s in (1, -1):
        gr = m.points["Grip" + ("R" if s > 0 else "L")][1]
        n = "Weapon" if s > 0 else "WeaponL"
        m.joint(n, "Hand" + ("R" if s > 0 else "L"), gr)
        o = [(-0.10, -0.55), (0.10, -0.55), (0.14, 0.5), (0.46, 0.7), (0.50, 2.2), (0.16, 3.1), (-0.75, 3.75), (-1.55, 3.55), (-0.72, 3.15), (-0.34, 2.4), (-0.30, 1.0), (-0.14, 0.5)]
        b = plate("iron", o, (0, 0, 0), (1, 0, 0), UP, 0.10, 0.09, edge="edge", edge_w=0.10, box=0.9) + limb("deep", [(0, -0.9, 0), (0, 0.5, 0)], 0.13, n=6, box=0)
        m.add(n, held(b, gr), gear=True)
        m.point("Tip" if s > 0 else "TipL", n, gr + A((0, 1.3, -3.6)))
    return m


@design("sys_architect")
def architect(k):
    """built of courses of stone, one on another; four arms: two long ones with its tools, two short ones to build with;
    over its head a crown of blocks that hang in the air, and plumb stones under them"""
    m = new(k)
    P = dict(hip=(0, 6.0, 0.1), belly=(0, 6.8, 0.1), chest=(0, 8.6, 0.1), neck=(0, 12.6, -0.1), sh=(3.1, 11.9, 0.1), el=(4.5, 8.9, 0.2), wr=(5.0, 5.9, -0.4), leg=(1.5, 5.9, 0.1), knee=(1.9, 3.5, -0.1), ankle=(2.0, 1.0, 0.2), w=2.4, d=1.6, t=0.78, tl=1.05, hand=0.5, foot=(1.7, 1.0, 2.7))
    SH, EL, WR, HI, KN, AN = man(m, P, 0.85, veins=0.04, seed=110, skip=("Chest", "Torso"))
    rng = random.Random(3)
    for j, y0, y1, w0, w1, n in (("Torso", 6.5, 8.7, 1.75, 1.9, 2), ("Chest", 8.7, 12.7, 2.1, 3.0, 4)):
        for q in range(n):
            y = y0 + (y1 - y0) * (q + 0.5) / n
            w = w0 + (w1 - w0) * (q + 0.5) / n
            h = (y1 - y0) / n
            cut = (-1.0, -0.36, 0.42, 1.0) if q % 2 else (-1.0, 0.0, 1.0)
            for a, b in zip(cut, cut[1:]):
                z = 1.5 + 0.14 * (q % 2) + rng.uniform(-0.1, 0.1)
                m.add(j, block("stone" if rng.random() < 0.6 else "stone2", ((a + b) / 2 * w, y, 0.1 - rng.uniform(-0.08, 0.12)), ((b - a) * w - 0.10, h - 0.10, 2 * z), 0.14, box=0.8))
            m.add(j, block("deep", (0, y, 0.1), (w * 1.9, h, 2.6), 0, box=0))
    for s in (1, -1):
        m.add("Chest", block("stone2", (s * 2.9, 12.5, 0.1), (2.6, 0.9, 2.9), 0.2, rotm("z", -s * 9), box=0.6) + block("iron", (s * 2.9, 13.05, 0.1), (1.5, 0.22, 3.1), 0.05, rotm("z", -s * 9), box=0.1), gear=True)
    m.add("Chest", plate("iron", [(-1.5, 1.1), (-1.1, -1.6), (0, -2.5), (1.1, -1.6), (1.5, 1.1)], (0, 10.9, -1.72), (1, 0, 0), UP, 0.14, 0.05, edge="edge", edge_w=0.18, box=0.3), gear=True)
    m.add("Chest", strut("gold", (-0.8, 9.6, -1.95), (0.0, 11.5, -1.95), 0.13, 0.1) + strut("gold", (0.8, 9.6, -1.95), (0.0, 11.5, -1.95), 0.13, 0.1) + gem("vein", (0, 10.3, -1.95), 0.24, 0.4, 0.14, n=4, box=0), gear=True)
    for n, at, out in (("RobeF", (0, 6.3, -1.5), -1), ("RobeB", (0, 6.3, 1.6), 1)):
        m.joint(n, "Body", at)
        for i in range(3):
            x = (i - 1) * 1.35
            L = 4.4 if i == 1 else 3.5
            m.add(n, plate("stone2" if i == 1 else "iron2", [(-0.66, 0), (-0.74, -L * 0.94), (0.74, -L), (0.66, 0)], (x, 6.4, at[2] + 0.1 * abs(i - 1) * -out), (-out, 0, 0), unit(A((0, 1, -0.08 * out))), 0.13, 0.05, edge="edge", edge_w=0.14, box=0.5), gear=True)
    m.add("Body", shell("iron", (0, 6.0, 0.1), (0, 6.7, 0.1), 2.05, 1.95, -180, 180, 0.16, 12, ew=0.14, deep=0.8, box=0.3), gear=True)
    c = A((0, 13.9, -0.2))
    g = hull("pale", [c + A(p) for p in ((-0.85, 1.3, -0.8), (0.85, 1.3, -0.8), (-0.75, -1.2, -0.95), (0.75, -1.2, -0.95), (-0.9, 1.4, 0.8), (0.9, 1.4, 0.8), (-0.7, -1.1, 0.8), (0.7, -1.1, 0.8), (0, 1.9, -0.2), (0, -1.5, -0.6))], box=1.0) + block("deep", c + A((0, 0.25, -0.90)), (1.35, 0.55, 0.12), 0.02, box=0)
    for i in (-1, 0, 1):
        g = g + block("eye", c + A((i * 0.42, 0.25 + (0.12 if i == 0 else 0), -0.97)), (0.13, 0.34, 0.1), 0, box=0)
    g = g + block("iron", c + A((0, 0.95, -0.02)), (2.05, 0.26, 1.95), 0.05, box=0.1) + limb("stone", [(0, 12.2, 0), (0, 13.0, -0.1)], 0.62, n=7, box=0.3)
    m.add("Head", g)
    m.point("Eyes", "Head", c + A((0, 0.25, -1.1)))
    m.joint("Crown", "Chest", (0, 16.9, 0.2))
    spots = []
    for i in range(6):
        a = 60 * i + 15
        at = A((2.7 * sn(a), 17.1 + 0.35 * (i % 2), 0.2 - 2.7 * cs(a)))
        spots.append(at)
        z = (1.25, 0.9, 1.5, 0.8, 1.1, 1.35)[i]
        m.joint("Block%d" % (i + 1), "Crown", at)
        m.add("Block%d" % (i + 1), block("stone2" if i % 2 else "stone", at, (z * 1.1, z * (1.5 if i % 3 == 0 else 0.9), z), 0.12, rotm("y", -a), box=1.0) + block("vein" if i % 3 == 0 else "gold", at + A((sn(a), 0, -cs(a))) * (z * 0.52), (z * 0.6, 0.08, 0.08), 0, rotm("y", -a), box=0), gear=True)
    for i, q in enumerate((2, 4, 6)):
        at = spots[q - 1] + A((0, -0.5, 0))
        m.joint("Plumb%d" % (i + 1), "Block%d" % q, at)
        L = 2.3 + 0.7 * i
        m.add("Plumb%d" % (i + 1), limb("edge", [at, at - UP * L], 0.045, n=4, box=0.1) + K.lathe("iron", [(-0.9, 0.03), (-0.3, 0.3), (0.05, 0.34), (0.2, 0.12)], n=7, at=at - UP * L, box=0.5), gear=True)
    S2, E2, W2 = A((2.1, 9.9, -0.9)), A((3.0, 8.2, -2.2)), A((2.1, 7.4, -4.0))
    m.jpair("Arm*2", "Chest", S2)
    m.jpair("Fore*2", "Arm*2", E2)
    m.jpair("Hand*2", "Fore*2", W2)
    m.pair("Arm*2", along(stone(Form(0.2).cone(S2, E2, 0.62, 0.46).egg(S2, (0.72, 0.72, 0.72)), 56, 8, crack=0.05, deep=0.14, seed=7, n=24), S2, E2, "stone"))
    m.pair("Fore*2", along(stone(Form(0.2).cone(E2, W2, 0.5, 0.34).egg(lerp(E2, W2, 0.3), (0.58, 0.58, 0.58)), 50, 7, crack=0.05, deep=0.14, seed=8, n=24), E2, W2, "stone"))
    d = unit(W2 - E2)
    g = blob("stone", W2 + d * 0.45, (0.45, 0.4, 0.5), seg=(4, 6), k=4, box=0.5)
    side = unit(np.cross(d, UP))
    for i in (-1, 0, 1):
        p = W2 + d * 0.8 + side * 0.28 * i
        g = g + limb("stone", [p, p + d * 0.55 + A((0, -0.1, 0)), p + d * 0.95 + A((0, -0.35, 0))], [0.15, 0.14, 0.09], n=5, sq=0.4, box=0.1)
    g = g + limb("stone", [W2 + d * 0.3, W2 + d * 0.5 - side * 0.45 - UP * 0.1, W2 + d * 0.9 - side * 0.55 - UP * 0.3], [0.16, 0.14, 0.09], n=5, sq=0.4, box=0)
    m.pair("Hand*2", g)
    gr = m.points["GripR"][1]
    m.joint("Weapon", "HandR", gr)
    b = limb("iron2", [(0, -5.0, 0), (0, 8.2, 0)], 0.20, n=6, box=0.8) + block("iron", (0, 8.0, 0), (0.5, 1.0, 0.5), 0.06, box=0.2) + plate("iron", [(-0.3, 7.6), (4.4, 7.6), (4.4, 8.3), (0.4, 8.3), (0.4, 11.4), (-0.3, 11.4)], (0, 0, 0), (1, 0, 0), UP, 0.14, 0.14, edge="edge", edge_w=0.12, box=0.8) + strut("edge", (0.3, 10.6, 0), (3.6, 8.3, 0), 0.14, 0.16) + spike("iron", (0, -5.0, 0), (0, -6.3, 0), 0.26, n=5, box=0.1)
    for i in range(6):
        b = b + block("gold", (0, -3.5 + 1.9 * i, 0), (0.5, 0.1, 0.5), 0, box=0)
    m.add("Weapon", held(b, gr), gear=True)
    m.point("Tip", "Weapon", gr + A((0, 0, -11)))
    gl = m.points["GripL"][1]
    m.joint("WeaponL", "HandL", gl)
    b = limb("iron2", [(0, -2.4, 0), (0, 4.2, 0)], 0.19, n=6, box=0.6) + block("stone2", (0, 4.6, 0), (3.3, 1.9, 1.9), 0.24, box=1.0) + block("iron", (1.0, 4.6, 0), (0.4, 2.1, 2.1), 0.06, box=0) + block("iron", (-1.0, 4.6, 0), (0.4, 2.1, 2.1), 0.06, box=0) + block("vein", (1.68, 4.6, 0), (0.08, 0.12, 0.9), 0, rotm("x", 45), box=0)
    m.add("WeaponL", held(b, gl), gear=True)
    m.point("TipL", "WeaponL", gl + A((0, 0, -4.6)))
    return m


@design("sys_vigil")
def vigil(k):
    """a statue off one of the walls, half worn away, with a halberd"""
    m = new(k)
    P = dict(hip=(0, 3.75, 0.05), belly=(0, 4.1, 0.05), chest=(0, 4.9, 0.1), neck=(0, 6.75, 0), sh=(1.35, 6.25, 0.05), el=(1.75, 4.9, 0.1), wr=(1.95, 3.6, -0.25), leg=(0.62, 3.7, 0), knee=(0.82, 2.1, -0.1), ankle=(0.88, 0.55, 0.1), w=1.08, d=0.74, t=0.42, tl=0.52, hand=0.26, foot=(0.72, 0.46, 1.25))
    SH, EL, WR, HI, KN, AN = man(m, P, 0.62, veins=0.0, seed=130, crack=0.035, deep=0.09, metal=False)
    c = A((0, 7.35, -0.05))
    g = along(stone(Form(0.15).egg(c, (0.52, 0.66, 0.6)).cone((0, 6.5, 0), (0, 7.0, 0), 0.34, 0.34), 50, 8, crack=0.03, deep=0.08, seed=4, n=24, half=True), (0, 6.7, 0), (0, 8, 0), "stone", 1.0)
    g = g + plate("stone2", [(-0.46, -0.55), (0, -0.85), (0.46, -0.55), (0.52, 0.3), (0, 0.62), (-0.52, 0.3)], c + A((0, 0.02, -0.52)), (1, 0, 0), unit(A((0, 1, 0.06))), 0.09, 0.03, edge="pale2", edge_w=0.08, box=0.3)
    g = g + plate("stone2", [(-0.6, 0), (0.5, 0.2), (0.9, 0.75), (0.2, 1.0), (-0.5, 0.62)], c + A((0, 0.5, 0.1)), (0, 0, 1), UP, 0.10, 0.10, edge="pale2", edge_w=0.08, box=0.3)
    for s in (1, -1):
        g = g + block("eye", c + A((s * 0.2, 0.08, -0.62)), (0.22, 0.06, 0.06), 0, rotm("z", s * 10), box=0)
    m.add("Head", g)
    m.point("Eyes", "Head", c + A((0, 0.08, -0.7)))
    for s in (1, -1):
        m.add("Chest", shell("stone2", (s * 1.0, 6.75, 0.05), (s * 1.75, 5.95, 0.05), 0.62, 0.78, -95, 95, 0.1, 5, ref=(s * 0.5, 1, 0), ew=0.1, edge="pale2", box=0.4), gear=True)
        L = 2.9 if s > 0 else 2.6
        m.add("Body", plate("stone2", [(-0.5, 0), (-0.55, -L * 0.97), (0.1, -L * 0.88), (0.58, -L), (0.5, 0)], (0, 3.95, 0.05 + s * 0.72), (-s, 0, 0), unit(A((0, 1, -s * 0.12))), 0.09, 0.04, edge="pale2", edge_w=0.1, box=0.4), gear=True)
    m.add("Chest", plate("stone2", [(-0.95, 0.75), (-1.0, -0.3), (0, -1.2), (1.0, -0.3), (0.95, 0.75)], (0, 5.85, -0.80), (1, 0, 0), UP, 0.1, 0.04, edge="pale2", edge_w=0.11, box=0.3), gear=True)
    gr = m.points["GripR"][1]
    m.joint("Weapon", "HandR", gr)
    b = limb("iron2", [(0, -3.3, 0), (0, 4.4, 0)], 0.10, n=6, box=0.8) + plate("iron", [(0.1, 3.3), (0.9, 2.9), (1.45, 3.7), (1.25, 4.7), (0.6, 4.3), (0.1, 4.4)], (0, 0, 0), (1, 0, 0), UP, 0.08, 0.07, edge="edge", edge_w=0.1, box=0.8) + plate("iron", [(-0.1, 3.6), (-0.1, 4.1), (-0.9, 3.95)], (0, 0, 0), (1, 0, 0), UP, 0.07, 0.05, box=0.2) + spike("iron", (0, 4.3, 0), (0, 5.9, 0), 0.17, n=4, flat=0.5, box=0.3)
    m.add("Weapon", held(b, gr), gear=True)
    m.point("Tip", "Weapon", gr + A((0, 0, -5.8)))
    return m


@design("sys_shard")
def shard(k):
    """an eye of broken stone that hangs in the air: two lids, a white light between them, its splinters round it"""
    m = new(k)
    c = A((0, 2.1, 0))
    m.joint("Body", None, c)
    m.add("Body", blob("deep", c, (1.05, 0.95, 1.0), seg=(5, 9), box=0.4))
    m.joint("Iris", "Body", c)
    m.add("Iris", gem("eye", c + A((0, 0, -0.92)), 0.62, 0.62, 0.5, n=8, box=0.3) + ring("violet", c + A((0, 0, -0.92)), 0.50, 0.06, n=12, axis=(0, 0, 1), box=0) + ring("iron", c + A((0, 0, -0.84)), 0.66, 0.1, n=12, axis=(0, 0, 1), box=0.1))
    m.point("Eyes", "Iris", c + A((0, 0, -1.3)))
    for n, s in (("LidU", 1), ("LidD", -1)):
        m.joint(n, "Body", c)
        f = Form(0.2).egg(c, (1.62, 1.42, 1.5))
        f.cut(c + A((0, -s * 0.95, -0.5)), (3.0, 1.0, 3.0), k=0.1).cut(c + A((0, 0, -1.6)), (0.95, 0.62, 1.2), k=0.1)
        m.add(n, along(stone(f, 150, 20, crack=0.045, deep=0.13, seed=6 + s, n=36, lit=lambda q, r: r.random() < 0.10, lift=0.07, flat=0.5), c + A((0, s * 0.2, 0)), c + A((0, s * 1.4, 0)), "stone", 1.0))
    for i in range(3):
        m.add("LidU", spike("stone2", c + A((-0.7 + 0.7 * i, 1.1, 0.1)), c + A((-1.1 + 1.1 * i, 2.5 - 0.3 * abs(i - 1), 0.5)), 0.30, n=4, flat=0.6, box=0.2))
    m.add("LidD", spike("stone2", c + A((0, -1.1, 0.2)), c + A((0.1, -2.1, 0.4)), 0.32, n=4, flat=0.6, box=0.2))
    for i in range(5):
        a = 72 * i + 20
        at = c + A((sn(a) * 2.25, 0.5 * sn(a * 2), -cs(a) * 2.25))
        m.joint("Bit%d" % (i + 1), "Body", at)
        z = 0.36 - 0.03 * i
        m.add("Bit%d" % (i + 1), hull("stone" if i % 2 else "stone2", [at + A(p) * z for p in ((-0.8, 0.1, -0.5), (0.7, 0.5, -0.4), (0.1, 1.9, 0), (-0.4, -1.6, 0.2), (0.6, -0.8, 0.5), (-0.5, 0.6, 0.7))], box=0.5))
    return m


# ── the packers, for these alone ─────────────────────────────────────────────
def row(i):
    tall, s, gait, hover, big = KINDS[i]
    src = b"".join(open(os.path.join(HERE, f), "rb").read() for f in ("mk_system.py", "sys_stone.py"))
    return dict(id=i, fam="beneath", rank=6, s=s, root=[2, 2, 2], rootY=1.0, hip=float(hover), gait=gait, boss=big in ("boss", "system", "mid") or None,
                c="%02x%02x%02x" % INK["stone"], a="%02x%02x%02x" % INK["vein"], eye="ffffff", file=hashlib.sha1(src).hexdigest())


def make(i):
    import mk_kinds as mk

    m = DESIGNS[i](mk.KINDS[i])
    m.asis = True  # (its hands stay where they are drawn: mk_stand, mk_wrist)
    return m.scaled(1 / KINDS[i][1])


def kit():
    import mk_kinds as mk
    import mk_pack as P
    import mk_rough as MR
    import mk_solids as S
    import mk_stand as ST

    have = [i for i in KINDS if i in DESIGNS]
    for t in (mk.KINDS, mk.DESIGNS, mk.BOSSES, mk.FAMS):
        t.clear()
    for i in have:
        mk.KINDS[i] = row(i)
        mk.DESIGNS[i] = make
    mk.FAMS["beneath"] = have
    mk.make = make
    P.MAKE = make
    P.DEST = os.path.join(P.ROOT, "src", "shared", "Hunter", "SystemPack")
    S.DEST = os.path.join(P.ROOT, "src", "shared", "Hunter", "SystemSolids")
    S.NEAR, S.FIRST = NEAR, FIRST
    MR.size_of = lambda i, kinds: KINDS[i][4]
    S.OWN = {}
    # (what hangs round a body isn't what a blow is measured to)
    ST.THIN = ST.THIN + AROUND
    MR.LOOSE = MR.LOOSE + AROUND
    return mk, P, S, have


AROUND = ("Ring", "Halo", "Pl", "Loose", "Core", "Drape", "Stole", "Mantle", "Frame", "Block", "Plumb", "Bit", "Robe", "Cloth", "Weapon", "Index", "Middle", "Rest", "Thumb", "Gaze")


def main():
    what = sys.argv[1] if len(sys.argv) > 1 else "pack"
    a = [x for x in sys.argv[2:] if "=" not in x]
    opt = dict(x.split("=", 1) for x in sys.argv[2:] if "=" in x)
    mk, P, S, have = kit()
    ids = a[1].split(",") if len(a) > 1 else have
    if what == "pack":
        stats = os.path.join(P.pk.OUT, "mk_pack.json")
        had = open(stats).read() if os.path.exists(stats) else None
        P.main(have, make)
        if had is not None:  # (that list is the other monsters')
            open(stats, "w").write(had)
    elif what == "fit":
        S.fit(a[0], ",".join(ids))
    elif what == "write":
        S.write(a[0])
    elif what == "sheet":
        import pickle

        S.sheet(a[0], ids, int(opt.get("px", 230)), None, (-35, 9), pickle.load(open(opt["have"], "rb")) if "have" in opt else None)
    elif what == "view":
        look(a[0], ids, opt)
    elif what == "poses":
        poses(a[0], a[1], opt)
    else:
        raise SystemExit(__doc__)


SHOWN = {"calm": (0, 10, 11), "combat": (0, 10, 4), "broken": (0, 2), "all": tuple(range(16))}


def shapes_of(m, form="calm", M=None, only=None):
    """for mk_paint: what shows in a look, each joint moved by M[joint] (4x4)"""
    flip = A((-1, 1, -1))
    res = []
    for j, g, r, p, _ in m.pieces:
        if p not in SHOWN[form] or (only and j not in only) or not g.f:
            continue
        v = np.array(g.v)
        if M is not None:
            v = v @ M[j][:3, :3].T + M[j][:3, 3]
        v = v * flip
        for kind in ("SmoothPlastic", "Neon", "Metal"):
            ix = [i for i, s in enumerate(g.s) if ("Neon" if s in m.glow else "Metal" if s in m.solid else "SmoothPlastic") == kind]
            if ix:
                res.append((v, [g.f[i] for i in ix], [K.shade(m.slots[g.s[i]], g.t[i]) for i in ix], (255, 255, 255), kind))
    return res


def tris_of(m, form):
    return sum(g.tris() for j, g, r, p, _ in m.pieces if p in SHOWN[form])


def look(out, ids, opt):
    from PIL import Image, ImageDraw

    import mk_paint as Q

    views = [tuple(float(q) for q in v.split(":")) for v in opt.get("views", "0:4,-35:8,-90:4,180:6").split(",")]
    px = int(opt.get("px", 300))
    bg = tuple(int(x) for x in opt["bg"].split("-")) if "bg" in opt else None
    rows = []
    for i in ids:
        m = make(i)
        K.CULL = opt.get("cull", "0") == "1"
        m.finish()
        for form in opt.get("form", "calm").split(","):
            ims = [Q.auto(shapes_of(m, form, only=opt["only"].split(",") if "only" in opt else None), px, int(px * float(opt.get("tall", 1.15))), *v, bg=bg) for v in views]
            R = Image.new("RGB", (px * len(ims), ims[0].height))
            for q, im in enumerate(ims):
                R.paste(im, (q * px, 0))
            lo, hi = m.bounds(9, 0)
            ImageDraw.Draw(R).text((5, 4), "%s %s: %d triangles, %d joints" % (i, form, tris_of(m, form), len(m.order)), fill=(20, 20, 40) if bg is None else (240, 240, 250))
            rows.append(R)
            by = {}
            for j, g, r, p, _ in m.pieces:
                if p in SHOWN[form]:
                    by[j] = by.get(j, 0) + g.tris()
            print(i, form, tris_of(m, form), " ".join("%s:%d" % x for x in sorted(by.items(), key=lambda x: -x[1])))
    big = Image.new("RGB", (max(r.width for r in rows), sum(r.height for r in rows)))
    y = 0
    for r in rows:
        big.paste(r, (0, y))
        y += r.height
    big.save(out)
    print(out, big.size)


def poses(src, out, opt):
    """what tests/system_poses.luau wrote: each row a body in an act, a tile for each moment"""
    import json

    from PIL import Image, ImageDraw

    import mk_paint as Q

    data = json.load(open(src))
    px, view = int(opt.get("px", 190)), tuple(float(q) for q in opt.get("view", "-35:8").split(":"))
    span = float(opt.get("span", 1.5))
    made, rows = {}, []
    for row in data:
        i = row["design"]
        if i not in made:
            made[i] = make(i)
            K.CULL = False
            made[i].finish()
        m, s = made[i], KINDS[i][1]
        tiles = []
        for f in row["frames"]:
            M = {}
            for j, q in f["joints"].items():
                X = np.eye(4)
                X[:3, :3] = A(q[3:]).reshape(3, 3)
                X[:3, 3] = A(q[:3]) / s - X[:3, :3] @ A(m.joints[j]["at"] if "at" in m.joints[j] else m.joints[j])
                M[j] = X
            sh = shapes_of(m, row.get("form", "calm"), M)
            # (always the same ground and the same size: a frame of the body's own height)
            h = KINDS[i][0] / s
            sh.append((A([(-h, 0, -h), (h, 0, -h), (h, 0, h), (-h, 0, h)]) * A((0.5, 1, 0.5)) * span, [[0, 1, 2, 3]], [(150, 152, 168)], (255, 255, 255), "SmoothPlastic"))
            box = (A((-0.5 * span * h, -0.06 * h, -0.5 * span * h)), A((0.5 * span * h, 1.25 * h * float(opt.get("up", 1)), 0.5 * span * h)))
            tiles.append(frame(Q, sh, px, view, box, opt))
            ImageDraw.Draw(tiles[-1]).text((3, 2), f["name"], fill=(20, 20, 40))
        R = Image.new("RGB", (px * len(tiles), tiles[0].height))
        for q, t in enumerate(tiles):
            R.paste(t, (q * px, 0))
        ImageDraw.Draw(R).text((3, 14), "%s %s" % (i, row["act"]), fill=(120, 20, 40))
        rows.append(R)
    big = Image.new("RGB", (max(r.width for r in rows), sum(r.height for r in rows)), (214, 216, 228))
    y = 0
    for r in rows:
        big.paste(r, (0, y))
        y += r.height
    big.save(out)
    print(out, big.size)


def frame(Q, sh, px, view, box, opt):
    """as mk_paint.auto, but the frame is given and not fitted to what is in it"""
    R = Q.view(*view)
    w, h = px, int(px * float(opt.get("tall", 1.0)))
    flip = A((-1, 1, -1))
    lo, hi = box[0] * flip, box[1] * flip
    c = (lo + hi) / 2
    P = np.array([[x, y, z] for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])]) @ R.T
    sw, sh_ = P.max(0)[:2] - P.min(0)[:2]
    return Q.paint(Q.tri(sh), w, h, max(sw, sh_ * w / h), c, R)


if __name__ == "__main__":
    # (its designs are looked up by their module's name: this one's, not __main__'s)
    import mk_system

    mk_system.main()
