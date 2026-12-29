"""THE CLASSES' OWN MOUNTS (Hunter/Rides.KIN: every class but the Mage, who flies): a beast with a saddle
and reins, the young one first, the great one later. Built from the families' own bodies, then dressed.
Drawn like the rides: a stud a unit, the ground at 0, the rider's middle over x = 0, z = 0."""
from mk_core import *  # noqa: F401,F403
from mk_core import A, G
import os
from math import cos, radians, sin
import mk_bodies as B
import mk_wear as W
from mk_kinds import design, new
import mk_kinds as mk
from mk_fam_beasts import bear, bigtail, cat, mane, over, plates, stripes
from mk_fam_kin1 import deer, rack
from mk_fam_wolves import wolf

sn, cs = (lambda a: sin(radians(a))), (lambda a: cos(radians(a)))

MOUNTS = dict(
    mount_sabre=("sabre_cat", "Sabre Cat", "b0824e", "704c2c", "ffc85a"),
    mount_tiger=("thunder_tiger", "Storm Tiger", "e09a4a", "2c2c3c", "a0e0ff"),
    mount_panther=("dusk_panther", "Dusk Panther", "3e3a52", "605880", "d8a0ff"),
    mount_shade=("dusk_panther", "Night Panther", "24222e", "7a4cff", "c89cff"),
    mount_bear=("cave_bear", "Mountain Bear", "7c5a42", "967658", "ffd27a"),
    mount_warbear=("cave_bear", "Iron Bear", "565e70", "d2a95a", "9fe0ff"),
    mount_wolf=("dire_wolf", "Grey Runner", "7c7e88", "c4beba", "ffd66e"),
    mount_moonwolf=("moon_wolf", "Moon Runner", "dfe6f6", "9cb8e6", "9fe0ff"),
    mount_hart=("duskcrown_stag", "White Hart", "ece4d4", "c4a862", "b6f0c8"),
    mount_dawnhart=("duskcrown_stag", "Dawn Hart", "fbf2de", "f0cc70", "ffe9a0"),
)
for i_, (kd, nm, c_, a_, e_) in MOUNTS.items():
    mk.BOSSES[i_] = dict(id=i_, group="ride", kind=kd, name=nm, pal=dict(c="#" + c_, a="#" + a_, e="#" + e_), pieces=[], rank=0)


def wrap(m, slot, z0, z1, a, out=0.06, thick=0.06, nz=4, na=9):
    """a cloth laid over its back: from a degrees left to a degrees right, on the skin all the way"""
    rings = []
    for i in range(nz + 1):
        z = lerp(z0, z1, i / nz)
        deg = [-a + 2 * a * q / (na - 1) for q in range(na)]
        rings.append([over(m, z, d, out + thick) for d in deg] + [over(m, z, d, out - 0.05) for d in reversed(deg)])
    n = 2 * na
    V = [q for r in rings for q in r]
    F = [[k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i] for k in range(nz) for i in range(n)]
    # (its two ends: an arch's own strip, not a wall across it)
    F += [[i, i + 1, n - 2 - i, n - 1 - i][::-1] for i in range(na - 1)] + [[nz * n + q for q in (i, i + 1, n - 2 - i, n - 1 - i)] for i in range(na - 1)]
    v = np.array(V)
    q = F[na // 2]
    if np.cross(v[q[1]] - v[q[0]], v[q[2]] - v[q[0]])[1] < 0:  # (outward at the top)
        F = [f[::-1] for f in F]
    g = G(V, F, [slot] * len(F), [1.0] * len(F))
    g.boxes = []
    return g


# ── the rider: an R6 body's hips and legs, as client/PlayerAnim holds them (degrees) ─────────────────
def leg_at(out, fwd, bow):
    """the right leg's frame, measured from the middle of the torso's underside: (turn, its middle)"""
    R = rotm("z", out) @ rotm("x", fwd)
    c = A((1, -1, 0)) + R @ A((-0.5, -1, 0))
    B = rotm("x", -bow)  # (leaning forward, about the torso's middle)
    return B @ R, B @ c + A((0, 1, 0))


def samples(g, step=0.16):
    """points all over a piece's faces"""
    V = np.array(g.v)
    out = [V]
    for q in g.f:
        for i in range(1, len(q) - 1):
            a, b, c = V[q[0]], V[q[i]], V[q[i + 1]]
            n = int(min(14, max(1, max(np.linalg.norm(b - a), np.linalg.norm(c - a), np.linalg.norm(c - b)) / step)))
            uv = [(x / n, y / n) for x in range(n + 1) for y in range(n + 1 - x)]
            out.append(np.array([a + (b - a) * u + (c - a) * v for u, v in uv]))
    return np.concatenate(out)


def depth(P, R, c, half):
    """how deep in a block the deepest of the points is (0: none of them is in it)"""
    q = (P - c) @ R
    d = (A(half) - np.abs(q)).min(1)
    return max(0.0, float(d.max())) if len(d) else 0.0


def comps(g):
    """a piece's separate lumps (each tuft of a mane by itself)"""
    up = list(range(len(g.v)))

    def root(i):
        while up[i] != i:
            up[i] = up[up[i]]
            i = up[i]
        return i

    for q in g.f:
        for i in q[1:]:
            up[root(i)] = root(q[0])
    by = {}
    for k, q in enumerate(g.f):
        by.setdefault(root(q[0]), []).append(k)
    return by


def fit(m, K_, z, fwd, bow, fat=0.05, give=0.05):
    """how high the underside of the rider's torso comes, and how far out the legs go, so that no part of
    the beast is in either: (height, degrees out), in studs at the size it will have. The trunk and the
    blanket say how high; fur, plates and the like that would still be in the rider's legs are cut off."""
    trunk = {id(g) for j, g, r, p, e in m.pieces if e} | {id(next(g for j, g, *_ in m.pieces if j == n)) for n in ("Body", "Rear")}
    P = np.concatenate([samples(g, 0.16 / K_) for j, g, *_ in m.pieces if j in ("Body", "Rear") and g.f and id(g) in trunk]) * K_ - A((0, 0, z * K_))
    P = P[(np.abs(P[:, 2]) < 2.6) & (P[:, 0] > -0.2)]
    back = P[(np.abs(P[:, 0]) < 0.5) & (np.abs(P[:, 2]) < 0.6)][:, 1].max()

    def worst(Q, out, y):
        R, c = leg_at(out, fwd, bow)
        at = A((0, y, 0))
        return max(depth(Q, R, c + at, A((0.5, 1, 0.5)) + fat), depth(Q, rotm("x", -bow), at + A((0, 1, 0)), A((1, 1, 0.5)) + fat))

    best = None
    for out in range(38, 67, 4):
        lo, hi = back - 0.2, back + 2.5
        for _ in range(12):
            y = (lo + hi) / 2
            lo, hi = (y, hi) if worst(P, out, y) > give + fat else (lo, y)
        cost = hi + 0.022 * max(0, out - 48) + 0.01 * max(0, 48 - out)
        if best is None or cost < best[0]:
            best = (cost, hi, out)
    y, out = best[1], best[2]
    keep = []
    for j, g, r, p, e in m.pieces:
        if j in ("Body", "Rear", "Neck") and g.f and id(g) not in trunk:
            bad = set()
            for ix in comps(g).values():
                one = G(g.v, [g.f[i] for i in ix], [g.s[i] for i in ix], [g.t[i] for i in ix])
                Q = samples(one, 0.16 / K_)[len(g.v):] * K_ - A((0, 0, z * K_))
                Q = np.concatenate([Q, Q * A((-1, 1, 1))])
                if len(Q) and worst(Q, out, y) > give + fat:
                    bad |= set(ix)
            if bad:
                ok = [i for i in range(len(g.f)) if i not in bad]
                g = G(g.v, [g.f[i] for i in ok], [g.s[i] for i in ok], [g.t[i] for i in ok], g.boxes if len(ok) > len(bad) else [])
        keep.append((j, g, r, p, e))
    m.pieces = [q for q in keep if q[1].f]
    return y, out, back


def on_feet(fn, *a, **o):
    """one of the families' bodies, with hocks and ankles"""
    B.ANKLES[0] = True
    try:
        return fn(*a, **o)
    finally:
        B.ANKLES[0] = False


def broad(m, k):
    """a trunk and legs that much wider: a Roblox rider is as broad as a cupboard"""
    if k == 1:
        return m
    F = m.F
    m.pieces = [(j, g.scale(k, 1, 1) if j == "Body" or j[:3] in ("Leg", "Shi", "Paw", "Hoc") else g, r, p, e) for j, g, r, p, e in m.pieces]
    for n, j in m.joints.items():
        j["at"] = j["at"] * A((k, 1, 1))
    sec = F["section"]
    F["section"] = lambda z: (lambda y, rx, ry: (y, rx * k, ry))(*sec(z))
    F["W"] = F["W"] * k
    return m


def loosen(m):
    """a trunk that bends: the hindquarters on a joint of their own behind the saddle (Rear), the neck on
    another (Neck; a deer has one already). What lies on them goes with them."""
    F = m.F
    zf, zb = F["zf"], F["zb"]
    zc = zb - 0.40
    y = F["section"](zc)[0]
    m.joints["Rear"] = {"parent": "Body", "at": A((0, y, zc)), "part": "Rear"}
    m.order.insert(m.order.index("Body") + 1, "Rear")
    neck = "Neck" not in m.joints
    if neck:
        yn, _, ry = F["section"](zf)
        m.joints["Neck"] = {"parent": "Body", "at": A((0, yn + ry * 0.25, zf + 0.04)), "part": "Neck"}
        m.order.insert(m.order.index("Rear") + 1, "Neck")
        m.joints["Head"]["parent"] = "Neck"
    for n in ("LegR2", "LegL2", "Tail"):
        if n in m.joints and m.joints[n]["parent"] == "Body":
            m.joints[n]["parent"] = "Rear"
    out, trunk = [], True
    for j, g, r, p, e in m.pieces:
        if j != "Body" or not g.f:
            out.append((j, g, r, p, e))
            continue
        lo, hi = g.bounds()
        if trunk:  # (the first piece of all: cut in two that slide over one another under the blanket)
            trunk = False
            cen = [np.array([g.v[i] for i in q]).mean(0)[2] for q in g.f]

            def part(ok):
                ix = [i for i, x in enumerate(cen) if ok(x)]
                return G(g.v, [g.f[i] for i in ix], [g.s[i] for i in ix], [g.t[i] for i in ix], [])

            fr, rr_ = part(lambda q: q < zc + 0.30), part(lambda q: q > zc - 0.34)
            fr.boxes = [b for b in g.boxes if b[0][2] < zc] or g.boxes[:1]
            rr_.boxes = [b for b in g.boxes if b[0][2] >= zc] or [(A((0, y, zb)), np.eye(3), A((F["section"](zb)[1] * 1.8, F["section"](zb)[2] * 1.8, 0.9)), g.s[0], 1.0, "Block")]

            def draw_in(q):
                k = 1 - 0.09 * max(0.0, min(1.0, (zc + 0.10 - q[2]) / 0.44))
                return (q[0] * k, y + (q[1] - y) * k, q[2])

            bx = rr_.boxes
            rr_ = rr_.warp(draw_in)
            rr_.boxes = bx
            out += [("Body", fr, r, p, e), ("Rear", rr_, r, p, e)]
            continue
        out.append((j, g, r, p, e))
    m.pieces = out
    F["bends"] = (zc + 0.05, zf - 0.10 if neck else -1e9)
    return settle(m)


def settle(m):
    """what lies on the hindquarters or the neck, on their joints"""
    zc, zn = m.F["bends"]
    out = []
    for j, g, r, p, e in m.pieces:
        if j == "Body" and g.f and not e:
            lo, hi = g.bounds()
            mid = (lo[2] + hi[2]) / 2
            j = "Rear" if mid > zc else "Neck" if mid < zn else j
        out.append((j, g, r, p, e))
    m.pieces = out
    return m


SEATS = {}  # id -> what Hunter/Rides.SEAT says of it (tools/blender/mk_seats.py writes it there)


def rider(m, u, o, out, fwd, bow):
    """somebody up there, to look at: never packed"""
    m.slots.update(d_skin=(232, 190, 158), d_top=(206, 84, 70), d_leg=(66, 74, 104))
    B = rotm("x", -bow)
    mid = A((0, 1, 0))
    at = lambda c, R=np.eye(3): (B @ R, o + (B @ A(c) + mid) * u)  # noqa: E731  (from the torso's middle)
    for sl, c, R, z in (("d_top", (0, 0, 0), np.eye(3), (2, 2, 1)), ("d_skin", (0, 1.6, 0), np.eye(3), (1.2, 1.2, 1.2))):
        T, q = at(c, R)
        m.add("Body", block(sl, (0, 0, 0), A(z) * u, 0.05 * u).turn(T).move(q), gear=True)
    R, c = leg_at(out, fwd, bow)
    g = block("d_leg", (0, 0, 0), A((1, 2, 1)) * u, 0.05 * u).turn(R).move(o + c * u)
    Ra = rotm("z", -6) @ rotm("x", 40)
    T, q = at(A((1, 0.5, 0)) + Ra @ A((0.5, -0.5, 0)), Ra)
    g = g + block("d_top", (0, 0, 0), A((1, 2, 1)) * u, 0.05 * u).turn(T).move(q)
    m.add("Body", g + g.mirror(), gear=True)


def tack(m, K_, wide=1.0, z=0.10, mw=1.0, jewel=None, pad=0.0, fwd=18, bow=5, slots=("cloth", "trim", "leather", "metal")):
    """a blanket, a saddle that fills what is between the rider and the back, stirrups under the feet, a
    bridle and the reins. K_: the size it will have (Mon.scaled): the tack is the rider's size, not its."""
    cl, tr, le, me = slots
    loosen(broad(m, wide))
    F = m.F
    u = 1 / K_  # (a stud)
    P0 = pad * u
    m.add("Body", wrap(m, cl, z - 1.02 * u, z + 1.16 * u, 88, 0.05 * u + P0, 0.07 * u), gear=True)
    for q in (z - 1.02 * u, z + 1.16 * u):
        m.add("Body", wrap(m, tr, q - 0.08 * u, q + 0.08 * u, 90, 0.07 * u + P0, 0.09 * u, nz=1), gear=True)
    m.add("Body", wrap(m, le, z - 0.70 * u, z + 0.74 * u, 70, 0.12 * u + P0, 0.09 * u, nz=3), gear=True)
    m.add("Body", wrap(m, le, z - 0.14 * u, z + 0.10 * u, 124, 0.08 * u + P0, 0.09 * u, nz=1, na=13), gear=True)  # (the girth)
    y, out, back = fit(m, K_, z, fwd, bow)
    o = A((0, y * u, z))
    F["seat"] = o
    S = lambda *q: o + A(q) * u  # noqa: E731  (a place from the middle of the torso's underside, in studs)
    ca, sa, dn = 1 - cs(out), sn(out), back - y - 0.02
    # the seat: as wide as the rider on top, cut to the legs' own tops below, down to the back
    g = hull(le, [S(s * x, yy, q) for s in (1, -1) for x, yy, q in ((0.93, -0.03, -0.46), (0.93, -0.03, 0.52), (ca * 0.92, -sa * 0.96, -0.46), (ca * 0.92, -sa * 0.96, 0.52), (min(0.34, ca * 0.9), min(-sa, dn), -0.40), (min(0.34, ca * 0.9), min(-sa, dn), 0.46))], box=1.0)
    # a pommel in front and a high back, rimmed with metal
    g = g + hull(le, [S(s * x, yy, q) for s in (1, -1) for x, yy, q in ((0.62, -0.30, -0.50), (0.30, 0.10, -0.62), (0.16, 0.34, -0.80), (0.16, 0.30, -0.92), (0.66, dn * 0.8, -0.98), (0.70, dn, -0.60))], box=0.6)
    g = g + blob(tr, S(0, 0.40, -0.88), (0.17 * u, 0.15 * u, 0.17 * u), seg=(4, 8), box=0.1)
    g = g + hull(le, [S(s * x, yy, q) for s in (1, -1) for x, yy, q in ((0.90, -0.10, 0.56), (0.86, 0.34, 0.76), (0.50, 0.66, 0.86), (0.50, 0.62, 1.00), (0.86, 0.26, 0.98), (0.72, dn, 1.02), (0.74, dn, 0.60))], box=0.8)
    g = g + limb(tr, [S(x, 0.70 - 0.42 * abs(x / 0.92) ** 2.2, 0.90 - 0.06 * abs(x)) for x in (-0.92, -0.60, 0, 0.60, 0.92)], [0.05 * u, 0.08 * u, 0.09 * u, 0.08 * u, 0.05 * u], n=5, box=0)
    m.add("Body", g, gear=True)
    # the stirrups: a tread under each sole, its bow over the foot, a strap up to the saddle
    R, c = leg_at(out, fwd, bow)
    L = lambda *q: o + (c + R @ A(q)) * u  # noqa: E731  (a place in the leg's own frame: its middle, 2 long)
    t = block(me, (0, 0, 0), A((1.12, 0.09, 0.46)) * u, 0.02 * u, box=0.4).turn(R).move(L(0, -1.13, -0.04))
    for s in (1, -1):
        t = t + limb(me, [L(s * 0.56, -1.12, -0.04), L(s * 0.62, -0.86, -0.04), L(s * 0.60, -0.62, -0.04)], [0.05 * u, 0.055 * u, 0.04 * u], n=5, box=0)
    top = over(m, z, 78, 0.24 * u + P0)
    t = t + limb(le, [L(-0.60, -0.62, -0.04), lerp(L(-0.60, -0.62, -0.04), top, 0.5), top], (0.10 * u, 0.03 * u), n=4, box=0, ref=(0, 0, 1))
    t = t + limb(le, [L(0.60, -0.62, -0.04), L(0.57, 0.1, -0.52), L(0.10, 0.62, -0.60), L(-0.52, 0.72, -0.56)], (0.09 * u, 0.03 * u), n=4, box=0, ref=(0, 0, 1))
    m.add("Body", t + t.mirror(), gear=True)
    if os.environ.get("MK_FORM_BODY"):
        rider(m, u, o, out, fwd, bow)
    SEATS[m.id] = dict(lift=round(y - 2, 2), z=round(z * K_, 2), legs=(fwd, out), bow=bow)
    c, r = F["headc"], F["headr"]
    hand = S(0.30, 0.42, -0.86)
    if m.joints["Head"]["parent"] == "Neck" and "neckup" in F:
        bit = c + A((0.46 * r, -0.2 * r, -0.95 * r))
        m.add("Head", band(tr, c + A((0, -0.22 * r, -1.1 * r)), 0.46 * r, 0.50 * r, 0.13, 0.05, n=8, sq=0, R=rotm("x", 70), box=0) + both(limb(le, [c + A((0.44 * r, -0.15 * r, -1.0 * r)), c + A((0.72 * r, 0.25 * r, 0.0)), c + A((0.45 * r, 0.62 * r, 0.42 * r))], 0.04, n=4, box=0)), gear=True)
        n0 = m.joints["Neck"]["at"]
        m.add("Neck", both(limb(le, [bit, lerp(bit, hand, 0.45) + A((0.36, -0.35, 0)), hand], 0.05 * u, n=4, mid=2, box=0)), gear=True)
        return m
    # the bridle: over the nose (the jaw stays free), up the cheeks, behind the ears
    mz = c + A((0, -0.06 * r, -0.52 * r))
    p = lerp(mz, F["muzzle"], 0.42)
    w, h = 0.44 * r * mw, 0.36 * r
    nose = [p + A((sn(a) * w, cs(a) * h - 0.01, 0)) for a in (-105, -65, -25, 25, 65, 105)]
    m.add("Head", limb(le, nose, (0.035, 0.085 * r), n=4, box=0, ref=(0, 0, 1)), gear=True)
    for s in (1, -1):
        a0, a1, a2 = p + A((s * w, -0.02 * r, 0.02)), c + A((s * 0.86 * r, 0.02 * r, -0.12 * r)), c + A((s * 0.52 * r, 0.80 * r, 0.44 * r))
        m.add("Head", limb(le, [a0, a1, a2], (0.035, 0.07 * r), n=4, box=0, ref=(0, 0, 1)) + ring(me, a0 + A((s * 0.03, -0.02, 0)), 0.11 * r, 0.03, n=7, axis=(1, 0, 0)), gear=True)
        h_ = A((s * hand[0], hand[1], hand[2]))
        m.add("Neck", limb(le, [a0 + A((s * 0.04, 0, 0)), lerp(a0, h_, 0.45) + A((s * (0.62 + 0.1 * r), 0.06, 0)), h_], 0.05 * u, n=4, mid=2, box=0), gear=True)
    m.add("Head", limb(le, [c + A((x * r, (0.92 - 0.3 * x * x) * r, 0.42 * r)) for x in (-0.52, -0.2, 0.2, 0.52)], (0.07 * r, 0.03), n=4, box=0), gear=True)
    if jewel:
        m.add("Head", gem(jewel, p + A((0, h + 0.05 * r, -0.02)), 0.09 * r, 0.22 * r, n=5, box=0), gear=True)
    return m


def finish(m, k, root, up):
    settle(m)
    m.scaled(k)
    m.root, m.rootY = root, up
    return m


@design("mount_sabre")
def _(k):
    m = new(k, hair=(110, 74, 46), skin2=(238, 212, 164), claw=(236, 226, 200), accent=(112, 76, 44), cloth=(150, 48, 44), trim=(206, 164, 84), leather=(92, 58, 40))
    on_feet(cat, m, 0.70, tail_=0, L=2.75, W_=1.24, H=1.40, legw=0.50, leg=1.60, hump=0.30, chest=1.18, hips=0.88, nr=0.52, head=dict(muzzle=0.72, fangs=3.2, eark=0.45, brow=1.15))
    stripes(m, "accent", (-0.95, 0.85, 1.1), 0.11)
    mane(m, "skin2", 0.7, 1, 11)
    tack(m, 1.8, wide=1.1, bow=7)
    return finish(m, 1.8, (2, 2, 4), 3.4)


@design("mount_tiger")
def _(k):
    m = new(k, hair=(250, 238, 200), skin2=(252, 242, 218), claw=(240, 236, 226), glow=(160, 224, 255), accent=(40, 40, 54), cloth=(52, 60, 112), trim=(226, 188, 98), leather=(70, 48, 40), metal=(196, 202, 216))
    m.glow |= {"glow"}
    on_feet(cat, m, 0.70, L=3.0, W_=1.20, H=1.36, legw=0.48, leg=1.72, tail_=2.1, head=dict(muzzle=0.62, fangs=1.7, cheek="hair", eark=0.6), tip="accent")
    stripes(m, "accent", (-1.1, -0.8, 0.95, 1.2), 0.11, 14, 115)
    mane(m, "hair", 1.1, 2, 13)
    F = m.F
    tack(m, 2.1, wide=1.16, bow=7)
    # (a plate on its brow and its breast, runes of storm along the flanks)
    c, r = F["headc"], F["headr"]
    m.add("Head", plate("trim", [(-0.34 * r, 0.5 * r), (0.34 * r, 0.5 * r), (0.2 * r, -0.4 * r), (0, -0.9 * r), (-0.2 * r, -0.4 * r)], c + A((0, 0.56 * r, -0.62 * r)), (-1, 0, 0), (0, 0.42, 0.91), 0.07, box=0) + gem("glow", c + A((0, 0.62 * r, -0.70 * r)), 0.13 * r, 0.34 * r, n=5, box=0), gear=True)
    for s in (1, -1):
        m.add("Body", limb("glow", [over(m, z, s * a, 0.03) for z, a in ((-1.25, 60), (-1.05, 92), (-0.90, 62), (-0.78, 96))], [0.02, 0.055, 0.055, 0.01], n=4, sq=0, box=0))
        m.add("Body", limb("glow", [over(m, z, s * a, 0.03) for z, a in ((0.95, 58), (1.08, 90), (1.20, 62), (1.32, 86))], [0.02, 0.055, 0.055, 0.01], n=4, sq=0, box=0))
    return finish(m, 2.1, (2, 2, 4), 3.4)


@design("mount_panther")
def _(k):
    m = new(k, skin=(62, 58, 82), hair=(38, 35, 52), skin2=(104, 96, 134), claw=(190, 190, 208), cloth=(74, 36, 96), trim=(176, 168, 196), leather=(44, 38, 50))
    on_feet(cat, m, L=3.1, H=1.12, W_=1.02, leg=1.66, legw=0.40, tail_=2.6)
    tack(m, 1.98, wide=1.3, fwd=20, bow=9)
    return finish(m, 1.98, (2, 2, 4), 3.4)


@design("mount_shade")
def _(k):
    m = new(k, skin=(38, 34, 50), hair=(24, 22, 34), skin2=(66, 56, 92), claw=(206, 180, 255), rune=(176, 120, 255), cloth=(60, 30, 104), trim=(196, 170, 236), leather=(30, 27, 38), flame=(150, 92, 240))
    m.glow |= {"rune", "flame"}
    on_feet(cat, m, L=3.2, H=1.16, W_=1.06, leg=1.74, legw=0.42, tail_=2.9, tip="flame", head=dict(cheek="hair"))
    F = m.F
    # (a mane and heels of dark fire, lines of light over the shoulder and the hip)
    for i in range(5):
        z = F["zf"] + 0.10 - 0.12 * i
        m.add("Body", tuft("flame", over(m, F["zf"] + 0.1, -40 + 20 * i, -0.04), (0.25 * (i - 2), 0.7, 1), 0.9, 0.34, 0.25, thick=0.3))
    for s in (1, -1):
        for zz in ((-1.22, -1.02, -0.86), (0.92, 1.10, 1.26)):
            m.add("Body", limb("rune", [over(m, zz[0], s * 48, 0.03), over(m, zz[1], s * 84, 0.03), over(m, zz[2], s * 54, 0.03)], [0.02, 0.06, 0.01], n=4, sq=0, box=0))
    tack(m, 2.18, wide=1.32, fwd=20, bow=9)
    return finish(m, 2.18, (2, 2, 4), 3.4)


@design("mount_bear")
def _(k):
    m = new(k, hair=(94, 68, 50), skin2=(172, 134, 98), claw=(226, 212, 180), cloth=(56, 88, 74), trim=(196, 158, 84), leather=(98, 64, 42))
    on_feet(bear, m, hump=0.42, W_=1.62, H=1.62, L=2.75, leg=1.42, legw=0.60, shag=0.9)
    tack(m, 1.68, wide=1.0, z=0.14, mw=1.12, pad=0.10, bow=4)
    return finish(m, 1.68, (2, 2, 4), 3.4)


@design("mount_warbear")
def _(k):
    m = new(k, hair=(70, 78, 94), skin2=(150, 160, 178), claw=(220, 226, 236), cloth=(40, 58, 104), trim=(222, 182, 96), leather=(66, 48, 42), metal=(150, 160, 178), glow=(150, 224, 255))
    m.glow |= {"glow"}
    on_feet(bear, m, hump=0.46, W_=1.70, H=1.70, L=2.85, leg=1.52, legw=0.64, shag=1.0, head=dict(brow=1.2))
    plates(m, "metal", "trim", (-1.02, 1.05, 1.35), 74)
    F = m.F
    c, r = F["headc"], F["headr"]
    m.add("Head", plate("metal", [(-0.55 * r, 0.6 * r), (0.55 * r, 0.6 * r), (0.38 * r, -0.4 * r), (0, -1.0 * r), (-0.38 * r, -0.4 * r)], c + A((0, 0.60 * r, -0.56 * r)), (-1, 0, 0), (0, 0.40, 0.92), 0.09, box=0) + gem("glow", c + A((0, 0.68 * r, -0.70 * r)), 0.14 * r, 0.36 * r, n=5, box=0), gear=True)
    tack(m, 1.92, wide=1.0, z=0.14, mw=1.12, pad=0.10, bow=4)
    return finish(m, 1.92, (2, 2, 4), 3.4)


@design("mount_wolf")
def _(k):
    m = new(k, hair=(104, 106, 118), skin2=(206, 200, 196), claw=(76, 72, 76), cloth=(70, 96, 58), trim=(188, 160, 100), leather=(100, 70, 46))
    on_feet(wolf, m, 1.0, back=None, L=2.85, W_=1.16, H=1.32, leg=1.80, legw=0.42)
    tack(m, 1.8, wide=1.16, bow=8)
    return finish(m, 1.8, (2, 2, 4), 3.4)


@design("mount_moonwolf")
def _(k):
    m = new(k, hair=(238, 243, 255), skin2=(250, 251, 255), claw=(120, 140, 180), rune=(140, 206, 255), cloth=(46, 66, 120), trim=(206, 216, 236), leather=(64, 58, 72))
    m.glow |= {"rune"}
    on_feet(wolf, m, 1.25, back=None, L=3.0, W_=1.18, H=1.34, leg=1.98, legw=0.42, head=dict(eark=1.15))
    F = m.F
    c, r = F["headc"], F["headr"]
    # (a crescent on its brow, lines of moonlight over shoulder and hip)
    m.add("Head", limb("rune", [c + A((sn(a) * 0.42 * r, (0.36 + 0.34 * (1 - cs(a))) * r, -(0.92 - 0.40 * (1 - cs(a))) * r)) for a in (-80, -40, 0, 40, 80)], [0.01, 0.05 * r, 0.075 * r, 0.05 * r, 0.01], n=4, sq=0, box=0))
    for s in (1, -1):
        for zz in ((-1.18, -0.98, -0.82), (0.92, 1.08, 1.24)):
            m.add("Body", limb("rune", [over(m, zz[0], s * 50, 0.03), over(m, zz[1], s * 88, 0.03), over(m, zz[2], s * 56, 0.03)], [0.02, 0.055, 0.01], n=4, sq=0, box=0))
    tack(m, 2.02, wide=1.18, bow=8)
    return finish(m, 2.02, (2, 2, 4), 3.4)


@design("mount_hart")
def _(k):
    m = on_feet(deer, k, 1.24, 1.26, L=2.65, leg=2.05, hs=0.44, skin=(238, 230, 214), skin2=(255, 250, 240), horn=(206, 176, 120), hair=(252, 248, 238), cloth=(70, 128, 96), trim=(206, 170, 90), leather=(118, 82, 56), hoof=(110, 92, 76))
    rack(m, 4, 1.0, 1.25, r=0.11)
    F = m.F
    for i in range(6):
        p = lerp(F["head"], F["headc"], 0.08 + 0.17 * i) + A((0, 0.05, 0.30 - 0.02 * i))
        m.add("Neck", tuft("hair", p, (0, 0.3, 1), 0.66 - 0.05 * i, 0.32, 0.3, thick=0.5))
    m.add("Tail", tuft("hair", F["tail"], (0, -0.2, 1), 0.8, 0.34, 0.3, thick=0.6))
    tack(m, 1.72, wide=1.34, fwd=16)
    return finish(m, 1.72, (2, 2, 4), 3.4)


@design("mount_dawnhart")
def _(k):
    m = on_feet(deer, k, 1.40, 1.45, L=2.85, leg=2.2, hs=0.46, skin=(252, 244, 226), skin2=(255, 253, 246), horn=(248, 206, 110), glow=(190, 255, 214), rune=(150, 240, 190), hair=(255, 240, 200), cloth=(44, 112, 92), trim=(240, 200, 104), leather=(110, 74, 48), hoof=(206, 166, 90))
    m.glow |= {"rune"}
    t, P = rack(m, 6, 1.25, 1.6, r=0.13)
    F = m.F
    c = F["headc"]
    for i in range(7):
        p = lerp(F["head"], c, 0.05 + 0.15 * i) + A((0, 0.05, 0.34 - 0.02 * i))
        m.add("Neck", tuft("hair", p, (0, 0.4, 1), 1.0 - 0.06 * i, 0.38, 0.45, thick=0.5))
    for i in range(3):
        m.add("Tail", tuft("hair", F["tail"], (0.24 * (i - 1), -0.1, 1), 1.5, 0.32, 0.5, thick=0.5))
    # (leaves of light on the horns, a band of flowers round the neck)
    for i, p in enumerate(P[:6]):
        for s in (1, -1):
            m.add("Head", gem("rune", A((s * abs(p[0]), p[1] - 0.10, p[2])), 0.07, 0.24, n=4, box=0))
    m.add("Neck", band("trim", F["head"] + A((0, 0.30, -0.05)), 0.50, 0.56, 0.22, 0.07, n=10, sq=0, R=rotm("x", 14), box=0), gear=True)
    for s in (1, -1):
        for zz in ((-1.15, -0.98, -0.80), (0.95, 1.10, 1.25)):
            m.add("Body", limb("rune", [over(m, zz[0], s * 50, 0.03), over(m, zz[1], s * 88, 0.03), over(m, zz[2], s * 58, 0.03)], [0.02, 0.055, 0.01], n=4, sq=0, box=0))
    tack(m, 1.86, wide=1.3, fwd=16)
    return finish(m, 1.86, (2, 2, 4), 3.4)
