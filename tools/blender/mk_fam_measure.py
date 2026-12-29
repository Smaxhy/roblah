"""the Measure's own (Games/BitLeveling/MeasureArc): brass, white paint, black ticks, nobody inside. A Weight, a
Rod, a Clerk, and THE WEIGHER, whose beam and pans hang on joints of their own (Beam, PanL, PanR: the server
leans them, server/HunterLive/Measure/Weigher)."""
from mk_fam_royal import *  # noqa: F401,F403
from mk_fam_royal import A, G, X, math, np, UP, both, both_z
from mk_kinds import design
import mk_kinds as mk

SLOTS = dict(under=(58, 48, 40), brass=(206, 160, 82), brass2=(132, 98, 54), paper=(238, 234, 222), paper2=(206, 200, 184), ink=(40, 38, 46), glow=(255, 240, 200), eye=(255, 246, 226), cloth=(226, 220, 204), cloth2=(96, 74, 58), white=(255, 252, 244))


def someone(k, **o):
    """person() for a kind that isn't a boss's"""
    k = dict(k)
    if not k.get("boss"):
        k["boss"] = {"kind": k["id"]}
    return person(k, **{**SLOTS, **o})


def disc_(slot, c, r, h, n=14, axis=(0, 1, 0), lip=None):
    """a slotted weight: a short thick round with a rim"""
    g = lathe(slot, [(-h / 2, r * 0.90), (-h * 0.34, r), (h * 0.34, r), (h / 2, r * 0.90)], n=n, box=1.0)
    if lip:
        g = g + ring(lip, (0, h * 0.40, 0), r * 0.93, 0.05, n=n, box=0) + ring(lip, (0, -h * 0.40, 0), r * 0.93, 0.05, n=n, box=0)
    return g.turn(basis(axis)).move(A(c))


def ticks_(slot, a, b, side, n, short, long_, t=0.035, every=5, w=0.05, out=(0, 0, -1), lift=0.05):
    """a ruler's marks from a to b along one edge"""
    a, b, side, out = A(a), A(b), unit(A(side)), unit(A(out))
    d = unit(b - a)
    g = G()
    for i in range(n + 1):
        L = long_ if i % every == 0 else short
        p = a + (b - a) * (i / n) + side * (L / 2) + out * lift
        g = g + block(slot, p, (L, w, t), 0, basis(d, x=side), box=0)
    return g


def ruler(slot, ink, L, w, t=0.10, n=20, brass=None, back=True):
    """a rule standing on the origin, its marks to the front and the back (back=False: nobody sees that side)"""
    g = block(slot, (0, L / 2, 0), (w, L, t), 0.04, box=1.0)
    g = g + ticks_(ink, (-w / 2, 0.15, 0), (-w / 2, L - 0.15, 0), (1, 0, 0), n, w * 0.30, w * 0.62, lift=t / 2 + 0.012)
    if back:
        g = g + ticks_(ink, (w / 2, 0.15, 0), (w / 2, L - 0.15, 0), (-1, 0, 0), n, w * 0.30, w * 0.62, out=(0, 0, 1), lift=t / 2 + 0.012)
    if brass:
        g = g + block(brass, (0, 0.10, 0), (w * 1.16, 0.22, t * 1.7), 0.03, box=0.3) + block(brass, (0, L - 0.10, 0), (w * 1.16, 0.22, t * 1.7), 0.03, box=0.3)
    return g


def eye_(m, J, c, r, glow="glow"):
    """what looks out of them: a round eye with brass lids"""
    c = A(c)
    m.add(J, blob("paper", c, r, seg=(5, 9), box=0.7) + blob(glow, c + A((0, 0, -r * 0.72)), (r * 0.52, r * 0.52, r * 0.36), seg=(4, 8), box=0.5) + blob("ink", c + A((0, 0, -r * 1.02)), (r * 0.17, r * 0.30, r * 0.1), seg=(3, 6), box=0.2))
    for s in (1, -1):
        m.add(J, ring("brass", c + A((0, s * r * 0.30, -r * 0.18)), r * 1.02, r * 0.16, n=12, axis=(0, 1, s * 0.55), box=0.3), gear=True)


# ── a Weight ─────────────────────────────────────────────────────────────────
@design("measure_weight")
def _(k):
    """three brass weights stacked for a body, the ring they are lifted by for a head, a weight for each fist"""
    m = someone(k, hip=1.95, knee=1.05, sh=(1.62, 3.95, 0.0), el=(2.06, 2.92, -0.06), wr=(2.12, 2.10, -0.34), neck=4.55, head=5.10, hr=0.42, st=0.66, chest=(1.0, 0.8), waist=(0.9, 0.7), thigh=0.40)
    m.glow |= {"white"}
    m.solid |= {"brass", "brass2"}
    T = lambda g, **o: m.add("Torso", g, gear=True, **o)  # noqa: E731
    T(disc_("brass2", (0, 2.05, 0), 1.20, 0.62, 14, lip="brass"))
    T(disc_("brass", (0, 2.92, 0), 1.52, 1.02, 16, lip="brass2"))
    T(disc_("brass", (0, 3.98, 0), 1.34, 0.94, 16, lip="brass2"))
    T(lathe("brass2", [(4.42, 1.02), (4.62, 0.78), (4.82, 0.40)], n=14, box=0.5))
    # its number, on a white plate let into the front
    T(plate("paper", [(-0.62, -0.36), (0.62, -0.36), (0.62, 0.36), (-0.62, 0.36)], (0, 2.95, -1.50), (1, 0, 0), UP, 0.06, 0.04, edge="brass2", edge_w=0.09, box=0.4))
    T(ticks_("ink", (-0.42, 2.72, -1.57), (0.42, 2.72, -1.57), UP, 6, 0.16, 0.42, w=0.06, every=3, lift=0.03))
    # the slot a weight has, down its back
    T(block("ink", (0, 3.4, 1.42), (0.30, 1.7, 0.30), 0.04, box=0.3))
    # the ring, and what looks through it
    m.add("Head", ring("brass", (0, 5.42, 0), 0.74, 0.17, n=16, axis=(0, 0, 1), box=0.9), gear=True)
    eye_(m, "Head", (0, 5.40, 0), 0.40)
    # arms: short jointed bars, the hands are weights
    m.pair("Arm", limb("brass2", [(1.45, 3.98, 0), (1.80, 3.60, 0), (2.06, 2.92, -0.06)], [0.42, 0.38, 0.30], n=8, box=0.9) + ring("brass", (1.98, 3.06, -0.05), 0.34, 0.09, n=10, axis=(0.3, 1, 0), box=0), gear=True)
    m.pair("Fore", limb("brass2", [(2.06, 2.92, -0.06), (2.14, 2.30, -0.28)], [0.28, 0.34], n=8, box=0.7) + disc_("brass", (2.16, 1.86, -0.42), 0.66, 0.74, 12, (0.05, 1, 0.3), "brass2") + block("ink", (2.16, 1.86, -1.02), (0.34, 0.10, 0.06), 0, box=0), gear=True)
    # legs: squat, on round feet
    m.pair("Leg", limb("brass2", [(0.62, 1.95, 0), (0.70, 1.05, -0.04)], [0.44, 0.38], n=8, box=0.9), gear=True)
    m.pair("Shin", limb("brass2", [(0.70, 1.05, -0.04), (0.74, 0.42, 0)], [0.34, 0.34], n=8, box=0.7) + disc_("brass", (0.76, 0.20, -0.08), 0.62, 0.40, 12, lip="brass2"), gear=True)
    return m


# ── a Rod ────────────────────────────────────────────────────────────────────
@design("measure_rod")
def _(k):
    """folding rules for limbs, a plumb bob for a head, and the longest rule of all in its hand"""
    m = someone(k, hip=3.55, knee=1.90, sh=(0.82, 5.35, 0.02), el=(1.24, 4.05, 0.12), wr=(1.36, 2.92, -0.36), neck=5.62, head=6.30, hr=0.36, st=0.34, chest=(0.42, 0.26), waist=(0.22, 0.18), thigh=0.16)
    m.glow |= {"white"}
    m.solid |= {"brass"}
    F = m.F
    # (its limbs are the rules themselves: nothing under them)
    m.pieces = [q for q in m.pieces if q[0][:-1] not in ("Arm", "Leg", "Shin")]
    def bar(J, a, b, w, n, **o):
        a, b = A(a), A(b)
        d = b - a
        L = float(np.linalg.norm(d))
        g = ruler("paper", "ink", L, w, 0.12, n, "brass").turn(basis(unit(d), x=(1, 0, 0))).move(a)
        m.add(J, g, gear=True, **o)
    for s, S in ((1, "R"), (-1, "L")):
        f = A((s, 1, 1))
        bar("Arm" + S, F["sh"] * f, F["el"] * f, 0.44, 8)
        bar("Fore" + S, F["el"] * f, F["wr"] * f, 0.40, 7)
        bar("Leg" + S, A((0.34 * s, 3.50, 0)), F["knee"] * f, 0.54, 9)
        bar("Shin" + S, F["knee"] * f, F["ankle"] * f, 0.46, 9)
        m.add("Fore" + S, disc_("brass", F["el"] * f, 0.22, 0.26, 10, (0, 0, 1)), gear=True)
        m.add("Shin" + S, disc_("brass", F["knee"] * f, 0.26, 0.30, 10, (0, 0, 1)) + hull("brass", [A((s * (0.40 + x), y, z)) for x, y, z in ((-0.16, 0, 0.24), (0.16, 0, 0.24), (-0.12, 0, -0.72), (0.12, 0, -0.72), (-0.12, 0.26, 0.16), (0.12, 0.26, 0.16), (0, 0.12, -0.60))], box=0.8), gear=True)
        m.add("Torso", disc_("brass", F["sh"] * f, 0.30, 0.34, 10, (0, 0, 1)), gear=True)
    # the body: two set squares, one over the other, on a brass spine
    sq = [(-0.78, 1.95), (0.78, 1.95), (0.0, 0.0)]
    hole = [(-0.34, 1.66), (0.34, 1.66), (0.0, 0.80)]
    m.add("Torso", plate("paper", sq, (0, 3.55, -0.16), (1, 0, 0), UP, 0.07, 0.04, holes=[hole], box=0.9) + ticks_("ink", (-0.70, 5.46, -0.25), (0.70, 5.46, -0.25), (0, -1, 0), 14, 0.13, 0.26, lift=0.02), gear=True)
    m.add("Torso", plate("paper2", [(-x, y) for x, y in sq], (0, 3.62, 0.16), (1, 0, 0), UP, 0.06, 0.04, holes=[[(-x, y) for x, y in hole]], box=0.3), gear=True)
    m.add("Torso", limb("brass", [(0, 3.36, 0), (0, 4.6, 0.02), (0, 5.62, 0.02)], [0.15, 0.11, 0.14], n=8, box=0.7) + disc_("brass", (0, 3.55, 0), 0.40, 0.28, 12), gear=True)
    # the head: a plumb bob on its line, the eye in the thick of it
    m.add("Head", lathe("brass", [(5.66, 0.03), (6.02, 0.24), (6.34, 0.44), (6.58, 0.40), (6.70, 0.20), (6.84, 0.12)], n=12, box=1.0) + ring("brass2", (0, 6.34, 0), 0.45, 0.05, n=12, box=0) + limb("ink", [(0, 6.82, 0), (0, 7.30, 0)], 0.035, n=5, box=0.1), gear=True)
    m.add("Head", blob("glow", (0, 6.36, -0.36), (0.17, 0.20, 0.13), seg=(4, 7), box=0.5) + blob("ink", (0, 6.36, -0.49), (0.05, 0.11, 0.04), seg=(3, 5), box=0))
    # the long rule, its nought end first
    R = rotm("x", -62) @ rotm("z", -6)
    g = ruler("paper", "ink", 5.6, 0.40, 0.10, 24, "brass").move(0, -1.7, 0) + spike("brass", (0, 3.9, 0), (0, 4.75, 0), 0.20, n=4, flat=0.4, box=0.3)
    m.add("ForeR", g.turn(R).move(F["grip"]), gear=True)
    return m


# ── a Clerk ──────────────────────────────────────────────────────────────────
@design("measure_clerk")
def _(k):
    """a long white coat with nobody in it, an open ledger for a face, a pen as long as an arm"""
    m = someone(k, hip=2.75, knee=1.45, sh=(0.88, 4.42, 0.02), el=(1.22, 3.42, -0.02), wr=(1.10, 2.86, -0.70), neck=4.70, head=5.42, hr=0.40, st=0.34, chest=(0.56, 0.40), waist=(0.40, 0.30), thigh=0.26)
    m.glow |= {"white"}
    m.solid |= {"brass"}
    F = m.F
    T = lambda g, **o: m.add("Torso", g, gear=True, **o)  # noqa: E731
    # the coat: a bell of cloth to the floor, a front that never quite shuts, a high collar
    T(lathe("cloth", [(0.22, 1.18), (0.30, 1.22), (1.10, 0.98), (2.10, 0.74), (2.80, 0.56), (3.40, 0.58), (4.20, 0.74), (4.62, 0.52)], n=12, sz=0.82, box=1.0))
    T(lathe("cloth2", [(0.16, 1.14), (0.24, 1.25), (0.42, 1.21)], n=12, sz=0.82, box=0.2))
    for s in (1, -1):
        T(plate("paper2", [(0.0, 4.50), (0.34 * s, 4.42), (0.20 * s, 3.55), (0.02 * s, 3.05)], (0, 0, -0.66), (1, 0, 0), (0, 1, 0.03), 0.05, 0.03, box=0.2))
        T(plate("paper", [(0.10 * s, 4.45), (0.66 * s, 4.40), (0.86 * s, 5.05), (0.40 * s, 5.10)], (0, 0, 0.10), (1, 0, 0), (0, 1, -0.10), 0.05, 0.03, box=0.3))
    T(ticks_("ink", (0.06, 0.55, -0.99), (0.06, 2.70, -0.60), (1, 0, 0), 14, 0.16, 0.34, lift=0.03))
    T(band("brass", (0, 2.92, 0), 0.62, 0.52, 0.18, 0.05, n=12, box=0.3) + block("brass", (0, 2.92, -0.55), (0.30, 0.30, 0.10), 0.04, box=0.2))
    # (an inkpot and a bunch of seals on the belt)
    T(lathe("ink", [(2.30, 0.20), (2.60, 0.22), (2.72, 0.12), (2.84, 0.12)], n=8, box=0.4).move(0.66, 0, -0.30) + ring("brass", (0.66, 2.62, -0.30), 0.22, 0.03, n=8, box=0))
    # sleeves, wide at the wrist
    m.pair("Arm", limb("cloth", [F["sh"] * A((0.9, 1, 1)), F["el"]], [0.34, 0.30], n=8, box=0.9), gear=True)
    m.pair("Fore", limb("cloth", [F["el"], F["wr"]], [0.28, 0.44], n=8, box=0.9, cap=(0.3, 0.05)) + ring("cloth2", F["wr"], 0.42, 0.05, n=10, axis=unit(F["wr"] - F["el"]), box=0), gear=True)
    # the face: a ledger, open; an eye across the fold; a flat cap of brass
    c = A((0, 5.42, -0.30))
    for s in (1, -1):
        m.add("Head", block("cloth2", c + A((s * 0.46, 0, 0.13)), (0.90, 1.22, 0.10), 0.03, rotm("y", s * 16), box=0.8), gear=True)
        m.add("Head", block("paper", c + A((s * 0.44, 0, 0.0)), (0.82, 1.10, 0.20), 0.04, rotm("y", s * 16), box=0.6), gear=True)
        for i in range(5):
            m.add("Head", block("ink", c + A((s * 0.46, 0.40 - 0.19 * i, -0.13)), (0.50 - 0.08 * ((i * 2) % 3), 0.035, 0.03), 0, rotm("y", s * 16), box=0), gear=True)
    m.add("Head", blob("paper", c + A((0, 0.02, -0.12)), (0.30, 0.22, 0.14), seg=(4, 9), box=0.3) + blob("glow", c + A((0, 0.02, -0.22)), (0.15, 0.15, 0.09), seg=(4, 7), box=0.5) + blob("ink", c + A((0, 0.02, -0.30)), (0.045, 0.10, 0.04), seg=(3, 5), box=0))
    m.add("Head", lathe("brass", [(6.00, 0.50), (6.10, 0.52), (6.18, 0.34), (6.40, 0.30), (6.48, 0.10)], n=10, box=0.5).move(0, 0, -0.12), gear=True)
    # the pen: a feather, a brass nib; and a second book under the other arm
    g = limb("brass2", [(0, -0.62, 0), (0, 1.0, 0)], 0.055, n=6, box=0.4) + spike("brass", (0, -0.55, 0), (0, -1.05, 0), 0.10, n=4, flat=0.5, box=0.2) + plate("white", [(-0.05, 0.35), (0.34, 0.95), (0.40, 1.80), (0.16, 2.75), (-0.16, 2.30), (-0.30, 1.40), (-0.20, 0.70)], (0, 0, 0), (1, 0, 0), UP, 0.05, 0.03, box=0.7)
    m.add("ForeR", g.turn(rotm("x", -24) @ rotm("z", -14)).move(F["grip"]), gear=True)
    b = block("cloth2", (0, 0, 0), (0.86, 1.16, 0.34), 0.04, box=0.7) + block("paper", (0.05, 0, 0), (0.84, 1.06, 0.24), 0.02, box=0.2) + block("brass", (-0.42, 0, 0), (0.08, 1.18, 0.38), 0.02, box=0.1)
    m.add("ForeL", b.turn(rotm("y", 24) @ rotm("x", 12)).move(F["grip"] * A((-1, 1, 1)) + A((0.05, 0.05, -0.12))), gear=True)
    return m


# ── THE WEIGHER ──────────────────────────────────────────────────────────────
@design("measure_weigher")
def _(k):
    """a judge's body in brass and white, the beam of a great pair of scales across its shoulders, an eye with
    lids where a head would be. Its arms are folded: the pans do the reaching"""
    m = someone(k, hip=3.05, knee=1.62, sh=(1.30, 5.05, 0.02), el=(1.72, 3.86, -0.10), wr=(0.92, 3.30, -1.02), neck=5.36, head=6.10, hr=0.52, st=0.52, chest=(0.92, 0.62), waist=(0.62, 0.46), thigh=0.38)
    m.glow |= {"white"}
    m.solid |= {"brass", "brass2"}
    F = m.F
    h = F["hipy"]
    T = lambda g, **o: m.add("Torso", g, gear=True, **o)  # noqa: E731
    # the gown: long, stiff, ruled down the front like a tape
    T(lathe("cloth", [(0.20, 1.72), (0.32, 1.78), (1.20, 1.42), (2.20, 1.08), (3.10, 0.84), (3.70, 0.80)], n=14, sz=0.84, box=1.0))
    T(lathe("brass2", [(0.10, 1.66), (0.20, 1.84), (0.46, 1.76)], n=14, sz=0.84, box=0.4))
    for a in range(20, 341, 40):
        p = A((sn(a) * 1.18, 2.35, -cs(a) * 0.99))
        T(plate("paper", [(-0.30, 0.9), (0.30, 0.9), (0.42, -1.70), (-0.42, -1.70)], p, (cs(a), 0, sn(a)), unit(A((-sn(a) * 0.30, 1, cs(a) * 0.26))), 0.05, 0.03, edge="brass", edge_w=0.06, box=0.3))
        T(ticks_("ink", p + A((-cs(a) * 0.30 + sn(a) * 0.44, -1.5, -sn(a) * 0.30 - cs(a) * 0.40)), p + A((-cs(a) * 0.22 - sn(a) * 0.10, 0.75, -sn(a) * 0.22 + cs(a) * 0.12)), (cs(a), 0, sn(a)), 6, 0.14, 0.28, out=(sn(a), 0.2, -cs(a)), lift=0.07))
    # the breast: a box of weights, one short
    T(limb("brass", [(0, h + 0.55, 0), (0, h + 1.20, -0.03), (0, h + 1.85, 0), (0, h + 2.18, 0.02)], [(0.80, 0.62), (1.10, 0.78), (1.16, 0.76), (0.70, 0.52)], n=10, box=1.0))
    T(plate("cloth2", [(-0.66, -0.42), (0.66, -0.42), (0.78, 0.42), (-0.78, 0.42)], (0, h + 1.42, -0.82), (1, 0, 0), (0, 1, 0.04), 0.06, 0.03, edge="brass2", edge_w=0.09, box=0.4))
    for i, (x, r) in enumerate(((-0.52, 0.17), (-0.18, 0.15), (0.12, 0.12))):
        T(disc_("brass", (x, h + 1.34, -0.92), r, 0.44, 9, lip="brass2"))
    T(ring("ink", (0.48, h + 1.22, -0.90), 0.13, 0.03, n=9, axis=(0, 0, 1), box=0))
    T(band("brass2", (0, h + 0.60, 0), 0.88, 0.70, 0.30, 0.07, n=12, box=0.4))
    # shoulders like the ends of a yoke
    for s in (1, -1):
        T(disc_("brass", (s * 1.36, h + 2.02, 0.02), 0.58, 0.60, 12, (s, 0.35, 0), "brass2"))
    # the arms, folded over the front in white sleeves
    m.pair("Arm", limb("cloth", [F["sh"], lerp(F["sh"], F["el"], 0.55), F["el"]], [0.40, 0.42, 0.36], n=9, box=0.9) + ring("brass", lerp(F["sh"], F["el"], 0.62), 0.45, 0.07, n=12, axis=unit(F["el"] - F["sh"]), box=0.1), gear=True)
    m.pair("Fore", limb("cloth", [F["el"], F["wr"]], [0.35, 0.52], n=9, box=0.9, cap=(0.4, 0.05)) + ring("brass", F["wr"], 0.50, 0.07, n=12, axis=unit(F["wr"] - F["el"]), box=0.1), gear=True)
    # the head: the eye, a brass hood over it, a judge's fall of white plates behind
    c = A((0, 6.16, -0.04))
    eye_(m, "Head", c + A((0, 0, -0.16)), 0.66)
    m.add("Head", lathe("brass", [(0.20, 0.80), (0.42, 0.76), (0.70, 0.52), (0.92, 0.18)], n=12, box=0.7).turn(rotm("x", 24)).move(c + A((0, 0.10, 0.14))), gear=True)
    m.add("Head", fan_(("paper", "paper2"), 9, 6.42, 0.72, 0.66, 1.75, 0.34, 0.10, a0=62, a1=298, edge=None, point=0.12, crown=0.04), gear=True)
    T(lathe("brass2", [(5.20, 0.62), (5.46, 0.50), (5.64, 0.44)], n=12, box=0.4))

    # THE BEAM, on a joint of its own over the shoulders, and its hand
    by = 7.55
    m.joint("Beam", "Torso", (0, by, 0.42))
    T(limb("brass2", [(0, 5.0, 0.72), (0, 6.4, 0.86), (0, by, 0.46)], [(0.26, 0.20), (0.20, 0.17), (0.17, 0.17)], n=8, box=0.8))
    T(disc_("brass", (0, by, 0.42), 0.46, 0.52, 14, (0, 0, 1), "brass2"))
    W_ = 5.1
    B_ = lambda g, **o: m.add("Beam", g, gear=True, **o)  # noqa: E731
    out = [(0, 0.46), (1.6, 0.34), (3.6, 0.20), (W_ - 0.2, 0.22), (W_, 0.02), (W_ - 0.2, -0.16), (3.4, -0.10), (1.4, -0.22), (0, -0.30)]
    B_(both(plate("brass", out, (0, by, 0.42), (1, 0, 0), UP, 0.17, 0.05, edge="brass2", edge_w=0.07, box=1.0)))
    B_(both(ticks_("ink", (0.7, by + 0.02, 0.42), (W_ - 0.5, by + 0.06, 0.42), UP, 15, 0.10, 0.20, lift=0.225)))
    B_(both(blob("brass", (W_, by + 0.04, 0.42), 0.24, seg=(4, 8), box=0.5)))
    B_(spike("paper", (0, by + 0.38, 0.42), (0, by + 1.95, 0.42), 0.17, n=4, flat=0.35, box=0.5) + gem("glow", (0, by + 0.16, 0.10), 0.20, 0.34, n=6, box=0.2))
    for s, S in ((1, "R"), (-1, "L")):
        J = "Pan" + S
        top = A((s * W_, by - 0.10, 0.42))
        m.joint(J, "Beam", top)
        low = top - A((0, 4.35, 0))
        r = 1.55
        g = ring("brass2", top, 0.16, 0.045, n=8, axis=(1, 0, 0), box=0.1)
        for a in (0, 120, 240):
            p0, p1 = top - A((0, 0.12, 0)), low + A((sn(a) * r * 0.92, 0.22, -cs(a) * r * 0.92))
            g = g + limb("brass2", [p0, p1], 0.055, n=5, box=0.9)
            for q in (0.25, 0.5, 0.75):
                g = g + blob("brass", lerp(p0, p1, q), 0.11, seg=(3, 6), box=0.1)
        g = g + lathe("brass", [(-0.42, 0.30), (-0.34, 0.74), (-0.12, 1.24), (0.16, r), (0.26, r * 1.02), (0.18, r * 0.90), (-0.06, 1.10), (-0.20, 0.60)], n=16, box=1.0, cap=(True, True)).move(low)
        g = g + ring("brass2", low + A((0, 0.22, 0)), r, 0.07, n=16, box=0.2)
        m.add(J, g, gear=True)
        # (what it holds: the left one always has something in it)
        if s < 0:
            m.add(J, disc_("brass2", low + A((-0.30, 0.10, 0.1)), 0.42, 0.62, 10, lip="brass") + disc_("brass2", low + A((0.42, 0.0, -0.25)), 0.30, 0.46, 9, lip="brass"), gear=True)
    # badly hurt: the breast has come open, and there is nothing in it but numbers' light
    m.add("Torso", blob("glow", (0.44, h + 1.42, -0.78), (0.30, 0.52, 0.20), seg=(4, 8), box=0.4), gear=True, phase=2)
    cracks(m, "Torso", "glow", 6, 1.0, 0.07, FRONT, 9)
    m.add("Head", both(spike("glow", c + A((0.56, 0.30, -0.10)), c + A((1.05, 0.95, 0.0)), 0.09, n=4, box=0.1)), gear=True, phase=2)
    return m


# ── THE AUDITOR (act 2) ──────────────────────────────────────────────────────
@design("measure_auditor")
def _(k):
    """a thin man's worth of black gown with a ledger as tall as a gate open on its back like wings (LeafR, LeafL:
    joints of their own), a roll of till paper for a beard, a brass visor, and a pen as long as a lance. The
    second pen comes out when it is badly hurt"""
    m = someone(k, cloth=(54, 50, 60), cloth2=(104, 36, 40), paper=(186, 178, 158), paper2=(158, 150, 130), white=(198, 190, 170), hip=3.25, knee=1.72, sh=(1.12, 5.35, 0.02), el=(1.86, 4.30, -0.10), wr=(1.96, 3.30, -0.92), neck=5.66, head=6.42, hr=0.48, st=0.44, chest=(0.74, 0.50), waist=(0.44, 0.34), thigh=0.32)
    # (its paper is grey-cream and gives no light of its own: white burns out in every close look at it)
    m.solid |= {"brass", "brass2"}
    F = m.F
    T = lambda g, **o: m.add("Torso", g, gear=True, **o)  # noqa: E731
    # the gown: narrow, floor-long, a white line down the front with a mark at every inch
    T(lathe("cloth", [(0.16, 1.42), (0.28, 1.48), (1.10, 1.12), (2.20, 0.80), (3.30, 0.58), (4.00, 0.62), (4.90, 0.84), (5.40, 0.62)], n=14, sz=0.82, box=1.0))
    T(lathe("brass", [(0.06, 1.38), (0.16, 1.54), (0.40, 1.46)], n=14, sz=0.82, box=0.4))
    T(plate("paper", [(-0.13, 0.30), (0.13, 0.30), (0.10, 4.80), (-0.10, 4.80)], (0, 0, -0.94), (1, 0, 0), unit(A((0, 1, 0.09))), 0.05, 0.02, box=0.5))
    T(ticks_("ink", (-0.12, 0.6, -1.20), (-0.09, 4.4, -0.72), (1, 0, 0), 22, 0.10, 0.20, lift=0.06))
    for s in (1, -1):
        T(plate("cloth2", [(0.12 * s, 5.30), (0.62 * s, 5.24), (0.44 * s, 3.9), (0.16 * s, 3.3)], (0, 0, -0.72), (1, 0, 0), (0, 1, 0.05), 0.06, 0.03, edge="brass2", edge_w=0.05, box=0.3))
        # (a clerk's black sleeves, with brass garters, and shoulders like two inkwells)
        T(lathe("brass2", [(-0.28, 0.46), (-0.18, 0.60), (0.16, 0.58), (0.30, 0.34), (0.42, 0.36)], n=12, box=0.6).turn(rotm("z", -s * 24)).move(s * 1.20, 5.52, 0.02))
        T(disc_("ink", (s * 1.36, 5.90, 0.02), 0.30, 0.10, 10))
    m.pair("Arm", limb("cloth", [F["sh"], lerp(F["sh"], F["el"], 0.5), F["el"]], [0.34, 0.32, 0.27], n=9, box=0.9) + ring("brass", lerp(F["sh"], F["el"], 0.66), 0.36, 0.06, n=12, axis=unit(F["el"] - F["sh"]), box=0.1), gear=True)
    m.pair("Fore", limb("paper", [F["el"], F["wr"]], [0.24, 0.30], n=9, box=0.9, cap=(0.3, 0.05)) + limb("cloth", [F["el"], lerp(F["el"], F["wr"], 0.45)], [0.30, 0.34], n=9, box=0.3) + ring("brass", F["wr"], 0.31, 0.05, n=12, axis=unit(F["wr"] - F["el"]), box=0.1), gear=True)
    # the head: long, bent forward, a visor like a bank clerk's, one lit slit under it
    c = A((0, 6.44, -0.10))
    m.add("Head", lathe("paper", [(-0.66, 0.10), (-0.50, 0.32), (-0.05, 0.50), (0.36, 0.54), (0.66, 0.40), (0.80, 0.10)], n=12, sz=1.06, box=1.0).move(c), gear=True)
    m.add("Head", block("ink", c + A((0, -0.02, -0.48)), (0.80, 0.24, 0.16), 0.04, box=0.3) + block("glow", c + A((0, -0.02, -0.56)), (0.58, 0.11, 0.08), 0.02, box=0.6), gear=True)
    m.add("Head", lathe("brass", [(0.22, 0.60), (0.36, 0.60), (0.40, 0.55)], n=14, sz=1.06, box=0.5).move(c), gear=True)
    m.add("Head", plate("cloth2", [(-0.58, 0.0), (0.58, 0.0), (0.74, 0.52), (0.40, 0.88), (-0.40, 0.88), (-0.74, 0.52)], c + A((0, 0.42, -0.34)), (1, 0, 0), unit(A((0, -0.05, -1))), 0.06, 0.03, edge="brass", edge_w=0.06, box=0.6), gear=True)
    for s in (1, -1):
        m.add("Head", limb("brass2", [c + A((s * 0.50, 0.1, 0.1)), c + A((s * 0.66, 0.62, 0.2)), c + A((s * 0.46, 1.10, 0.36))], [0.05, 0.05, 0.02], n=5, box=0.2), gear=True)
    # (the till roll: out of its mouth, over the chest, along the floor)
    roll = [(0, 5.98, -0.60), (0, 5.30, -1.02), (0, 4.20, -1.12), (0, 3.00, -1.20), (0, 1.70, -1.46), (0, 0.55, -1.86), (0, 0.16, -2.50), (0.2, 0.12, -3.20)]
    for a, b in zip(roll, roll[1:]):
        a, b = A(a), A(b)
        T(block("white", (a + b) / 2, (0.62, float(np.linalg.norm(b - a)) * 1.06, 0.06), 0.0, basis(unit(b - a), x=(1, 0, 0)), box=0.7))
        for i in range(3):
            T(block("ink", lerp(a, b, 0.2 + 0.3 * i) + A((-0.05 + 0.05 * i, 0, -0.05)), (0.40 - 0.08 * i, 0.05, 0.03), 0, basis(unit(b - a), x=(1, 0, 0)), box=0))
    # the belt: seals, and a stamp hung on a chain
    T(band("brass", (0, 3.42, 0), 0.60, 0.50, 0.22, 0.06, n=12, box=0.4))
    for x in (-0.42, 0.42):
        T(disc_("cloth2", (x, 3.08, -0.60), 0.20, 0.10, 9, (0, 0, 1), "brass2"))
    # THE LEDGER on its back: a brass spine, two leaves
    by = 5.1
    T(limb("brass2", [(0, 1.9, 0.92), (0, 8.7, 1.20)], [0.24, 0.20], n=8, box=0.8))
    for y in (2.6, 4.2, 5.8, 7.4):
        T(ring("brass", (0, y, 0.96 + y * 0.03), 0.27, 0.06, n=10, box=0))
    for s, S in ((1, "R"), (-1, "L")):
        J = "Leaf" + S
        m.joint(J, "Torso", (s * 0.22, by, 1.06))
        R = rotm("y", s * 20)
        L_ = lambda g, **o: m.add(J, g.turn(R).move(s * 0.22, by, 1.06), gear=True, **o)  # noqa: E731
        w_, h_ = 4.3, 3.55
        L_(block("cloth2", (s * (w_ / 2 + 0.06), 0, 0.17), (w_ + 0.12, h_ * 2 + 0.3, 0.16), 0.05, box=1.0))
        L_(block("paper", (s * w_ / 2, 0, -0.03), (w_ - 0.12, h_ * 2, 0.24), 0.05, box=1.0))
        L_(block("paper2", (s * (w_ / 2 - 0.12), 0.0, -0.19), (w_ - 0.5, h_ * 2 - 0.3, 0.08), 0.02, box=0.3))
        for i in range(11):
            long_ = w_ - 1.0 - 0.45 * ((i * 3) % 4)
            L_(block("ink", (s * (0.42 + long_ / 2), 2.95 - 0.58 * i, -0.25), (long_, 0.10, 0.04), 0, box=0.1))
        for y in (1, -1):
            L_(hull("brass", [A((s * (w_ + 0.16), y * (h_ + 0.18), z)) for z in (0.28, 0.0)] + [A((s * (w_ - 0.75), y * (h_ + 0.18), z)) for z in (0.28, 0.0)] + [A((s * (w_ + 0.16), y * (h_ - 0.75), z)) for z in (0.28, 0.0)], box=0.4))
        # (a red ribbon out of the foot of it)
        L_(plate("cloth2", [(-0.12, 0), (0.12, 0), (0.12, -1.5), (0.0, -1.25), (-0.12, -1.5)], (s * 1.1, -h_, -0.05), (1, 0, 0), UP, 0.05, 0.02, box=0.2))
    # the pen: a lance of brass with a split nib and a tall white feather
    def pen():
        g = limb("brass2", [(0, -1.9, 0), (0, 3.4, 0)], 0.10, n=7, box=0.8) + ring("brass", (0, 0.5, 0), 0.14, 0.05, n=8, box=0) + ring("brass", (0, -0.5, 0), 0.14, 0.05, n=8, box=0)
        g = g + spike("brass", (0, -1.8, 0), (0, -2.95, 0), 0.26, n=4, flat=0.45, box=0.5) + block("ink", (0, -2.4, -0.10), (0.05, 0.8, 0.08), 0, box=0)
        g = g + plate("white", [(-0.06, 1.3), (0.36, 2.0), (0.54, 3.0), (0.36, 4.2), (0.02, 5.2), (-0.32, 4.0), (-0.44, 2.8), (-0.28, 1.9)], (0, 0, 0), (1, 0, 0), UP, 0.06, 0.03, box=0.8)
        return g
    m.add("ForeR", pen().turn(rotm("x", 12) @ rotm("z", 8)).move(F["grip"]), gear=True)
    m.add("ForeL", pen().turn(rotm("x", 12) @ rotm("z", -8)).move(F["grip"] * A((-1, 1, 1))), gear=True, phase=2)
    # badly hurt: ink runs, and what is behind the pages shows
    cracks(m, "Torso", "glow", 5, 1.0, 0.06, FRONT, 9)
    return m


# ── THE PLUMB LINE (act 3) ───────────────────────────────────────────────────
@design("measure_plumb")
def _(k):
    """a brass plumb bob as tall as a house with a figure standing in it to the waist: white, ruled, its arms
    straight down at its sides and ending in two smaller bobs, one eye under a brass cap, and out of the cap the
    line it hangs on. Nothing about it leans"""
    m = someone(k, legs=False, cloth2=(150, 116, 66), under=(150, 146, 136), hip=3.30, knee=1.85, sh=(1.02, 5.95, 0.0), el=(1.20, 4.62, -0.02), wr=(1.24, 3.42, -0.06), neck=6.26, head=7.00, hr=0.50, st=0.40, chest=(0.70, 0.50), waist=(0.44, 0.34), thigh=0.24)
    m.glow |= {"white"}
    m.solid |= {"brass", "brass2"}
    F = m.F
    T = lambda g, **o: m.add("Torso", g, gear=True, **o)  # noqa: E731
    # THE BOB: a steel-white point, a long brass cone, a round shoulder, a collar with a ruled band
    T(lathe("white", [(0.0, 0.02), (0.16, 0.07), (0.62, 0.24), (0.96, 0.36)], n=16, box=1.0))
    T(lathe("brass", [(0.92, 0.42), (1.05, 0.46), (1.80, 0.84), (2.55, 1.26), (3.05, 1.52), (3.40, 1.60), (3.70, 1.50), (3.94, 1.24)], n=18, box=1.0))
    T(lathe("brass2", [(3.90, 1.18), (4.00, 1.30), (4.16, 1.30), (4.26, 1.12)], n=18, box=0.7))
    for y, r in ((1.42, 0.68), (2.16, 1.06)):
        T(ring("brass2", (0, y, 0), r, 0.06, n=18, box=0))
    T(lathe("paper", [(3.18, 1.60), (3.22, 1.66), (3.60, 1.62), (3.64, 1.54)], n=20, box=0.4))
    for i in range(32):
        a = i * 360 / 32
        long_ = 0.32 if i % 4 == 0 else 0.18
        T(block("ink", (sn(a) * 1.665, 3.24 + long_ / 2, -cs(a) * 1.665), (0.05, long_, 0.05), 0, basis((0, 1, 0), x=(cs(a), 0, sn(a))), box=0))
    # who stands in it: a stiff white coat, buttoned to the neck, a line down the front of it
    T(lathe("cloth", [(4.20, 1.02), (4.36, 0.90), (4.80, 0.66), (5.30, 0.70), (5.80, 0.86), (6.10, 0.72), (6.30, 0.40)], n=14, sz=0.74, box=1.0))
    T(plate("ink", [(-0.03, 4.3), (0.03, 4.3), (0.03, 6.16), (-0.03, 6.16)], (0, 0, -0.70), (1, 0, 0), unit(A((0, 1, 0.02))), 0.04, 0.0, box=0.1))
    T(ticks_("ink", (0.05, 4.45, -0.72), (0.05, 6.05, -0.70), (1, 0, 0), 16, 0.10, 0.22, lift=0.05))
    for y in (4.62, 5.12, 5.62):
        T(disc_("brass", (-0.24, y, -0.66), 0.09, 0.08, 9, (0, 0, 1)))
    T(band("brass", (0, 4.44, 0), 0.92, 0.70, 0.16, 0.06, n=14, box=0.3))
    # shoulders: two flat brass caps, dead level
    for s in (1, -1):
        T(lathe("brass", [(-0.10, 0.50), (0.02, 0.58), (0.12, 0.54), (0.22, 0.30), (0.30, 0.08)], n=12, box=0.7).move(s * 1.06, 6.02, 0))
        T(ring("brass2", (s * 1.06, 6.02, 0), 0.57, 0.05, n=12, box=0))
    # the arms hang, and end in bobs of their own
    m.pair("Arm", limb("cloth", [F["sh"], F["el"]], [0.27, 0.22], n=9, box=0.9) + ring("brass", lerp(F["sh"], F["el"], 0.86), 0.26, 0.06, n=12, axis=unit(F["el"] - F["sh"]), box=0.1), gear=True)
    w = F["wr"]
    m.pair("Fore", limb("cloth", [F["el"], w], [0.21, 0.27], n=9, box=0.9, cap=(0.2, 0.05)) + ring("brass2", w, 0.29, 0.06, n=12, axis=unit(w - F["el"]), box=0.1) + lathe("brass", [(-1.55, 0.02), (-1.05, 0.16), (-0.55, 0.34), (-0.25, 0.40), (0.0, 0.30), (0.10, 0.12)], n=12, box=0.9).move(w + A((0, -0.12, 0))) + lathe("white", [(-1.95, 0.01), (-1.70, 0.06), (-1.48, 0.10)], n=8, box=0.2).move(w + A((0, -0.12, 0))), gear=True)
    # the head: one eye in a white face, a cap that comes to a point, and the line
    c = A((0, 7.02, -0.02))
    m.add("Head", lathe("paper", [(-0.74, 0.16), (-0.52, 0.40), (-0.05, 0.54), (0.30, 0.52), (0.44, 0.40)], n=14, box=1.0).move(c), gear=True)
    eye_(m, "Head", c + A((0, -0.02, -0.38)), 0.36)
    m.add("Head", lathe("brass", [(0.26, 0.60), (0.36, 0.64), (0.50, 0.56), (0.86, 0.26), (1.24, 0.12), (1.36, 0.16), (1.46, 0.10)], n=14, box=1.0).move(c), gear=True)
    m.add("Head", ring("brass2", c + A((0, 0.36, 0)), 0.64, 0.05, n=14, box=0) + ring("brass", c + A((0, 1.62, 0)), 0.17, 0.05, n=10, axis=(0, 0, 1), box=0.2), gear=True)
    m.add("Head", limb("white", [c + A((0, 1.70, 0)), c + A((0, 4.10, 0))], [0.055, 0.05], n=6, box=0.8), gear=True)
    for y in (2.2, 2.9, 3.6):
        m.add("Head", blob("brass", c + A((0, y, 0)), 0.10, seg=(4, 6), box=0.1), gear=True)
    # the last of it: the brass has split down one side, and what is in it is light
    cracks(m, "Torso", "glow", 7, 1.1, 0.07, FRONT, 9)
    m.add("Torso", both(spike("glow", (0.9, 3.7, -0.9), (1.5, 4.7, -1.3), 0.10, n=4, box=0.1)), gear=True, phase=2)
    return m


# ── LONG AND SHORT (act 4, the third floor) ───────────────────────────────────
@design("measure_long")
def _(k):
    """one end of a rule that was broken in two: twice as tall as anybody, thin as a door seen from the side, both
    forearms one long blade with every inch marked, a crown of nibs"""
    m = someone(k, cloth=(230, 226, 214), cloth2=(60, 66, 96), hip=4.55, knee=2.40, sh=(0.92, 7.25, 0.02), el=(1.62, 5.65, 0.10), wr=(1.72, 3.95, -0.62), neck=7.62, head=8.42, hr=0.40, st=0.40, chest=(0.56, 0.38), waist=(0.30, 0.24), thigh=0.20)
    m.solid |= {"brass", "brass2"}
    F = m.F
    m.pieces = [q for q in m.pieces if q[0][:-1] not in ("Arm", "Leg", "Shin")]
    T = lambda g, **o: m.add("Torso", g, gear=True, **o)  # noqa: E731
    def bar(J, a, b, w, n, t=0.16):
        a, b = A(a), A(b)
        d = b - a
        m.add(J, ruler("paper", "ink", float(np.linalg.norm(d)), w, t, n, "brass").turn(basis(unit(d), x=(1, 0, 0))).move(a), gear=True)
    for s, S in ((1, "R"), (-1, "L")):
        f = A((s, 1, 1))
        bar("Arm" + S, F["sh"] * f, F["el"] * f, 0.50, 10)
        bar("Leg" + S, A((0.40 * s, 4.50, 0)), F["knee"] * f, 0.62, 12)
        bar("Shin" + S, F["knee"] * f, F["ankle"] * f, 0.52, 12)
        m.add("Shin" + S, disc_("brass", F["knee"] * f, 0.32, 0.36, 10, (0, 0, 1)) + hull("brass", [A((s * (0.46 + x), y, z)) for x, y, z in ((-0.18, 0, 0.30), (0.18, 0, 0.30), (-0.13, 0, -0.95), (0.13, 0, -0.95), (-0.13, 0.32, 0.18), (0.13, 0.32, 0.18), (0, 0.12, -0.80))], box=0.8), gear=True)
        # (the blade each forearm is: past the hand, down to the floor, its point brass)
        d = unit(A(F["wr"]) - A(F["el"])) * f
        g = ruler("paper", "ink", 5.3, 0.56, 0.14, 26, "brass").turn(basis(unit(d), x=(1, 0, 0))).move(A(F["el"]) * f)
        g = g + spike("brass", (0, 0, 0), (0, 1.05, 0), 0.27, n=4, flat=0.4, box=0.4).turn(basis(unit(d), x=(1, 0, 0))).move(A(F["el"]) * f + d * 5.2)
        m.add("Fore" + S, g + disc_("brass", F["el"] * f, 0.28, 0.32, 10, (0, 0, 1)), gear=True)
        T(disc_("brass", A(F["sh"]) * f + A((s * 0.05, 0.05, 0)), 0.46, 0.44, 12, (s, 0.3, 0), "brass2"))
        # (epaulettes: a fan of short rules off each shoulder)
        for i in range(4):
            T(ruler("paper", "ink", 1.25 - 0.16 * i, 0.26, 0.08, 6).turn(rotm("z", -s * (40 + 22 * i))).move(s * 1.0, 7.32, 0.10 + 0.05 * i))
    # a coat front of night blue between two white rules, a brass spine
    T(limb("cloth2", [(0, 4.35, 0), (0, 5.10, 0), (0, 6.30, -0.02), (0, 7.20, 0.02)], [(0.50, 0.38), (0.36, 0.28), (0.62, 0.42), (0.74, 0.40)], n=10, box=1.0))
    for s in (1, -1):
        T(ruler("paper", "ink", 2.9, 0.24, 0.08, 14).turn(rotm("z", s * 7)).move(s * 0.16, 4.35, -0.44))
    T(band("brass", (0, 5.02, 0), 0.42, 0.34, 0.22, 0.06, n=10, box=0.3) + gem("glow", (0, 5.02, -0.42), 0.18, 0.30, n=4, box=0.2))
    for a in (-58, -20, 20, 58):
        T(plate("cloth2", [(-0.24, 0), (0.24, 0), (0.36, -2.6), (0, -3.0), (-0.36, -2.6)], (sn(a) * 0.46, 4.5, cs(a) * 0.36), (cs(a), 0, -sn(a)), unit(A((-sn(a) * 0.12, 1, -cs(a) * 0.14))), 0.05, 0.02, edge="brass2", edge_w=0.06, box=0.4))
    # the head: a long closed helm with one slit from top to chin, and a crown of pen nibs
    c = A((0, 8.40, -0.04))
    m.add("Head", limb("paper", [c + A((0, -0.86, 0.05)), c + A((0, -0.30, 0)), c + A((0, 0.40, 0.02)), c + A((0, 0.86, 0.04))], [(0.16, 0.20), (0.40, 0.46), (0.44, 0.50), (0.30, 0.34)], n=10, box=1.0), gear=True)
    m.add("Head", block("ink", c + A((0, -0.02, -0.46)), (0.17, 1.30, 0.12), 0.03, box=0.3) + block("glow", c + A((0, 0.02, -0.52)), (0.07, 1.06, 0.08), 0.02, box=0.5), gear=True)
    m.add("Head", ring("brass", c + A((0, 0.78, 0.04)), 0.42, 0.08, n=12, box=0.3), gear=True)
    for i in range(7):
        a = 360 / 7 * i
        h = 1.25 if i == 0 else 0.86
        m.add("Head", spike("brass", c + A((sn(a) * 0.40, 0.80, 0.04 - cs(a) * 0.40)), c + A((sn(a) * 0.62, 0.80 + h, 0.04 - cs(a) * 0.62)), 0.13, n=4, flat=0.5, box=0.3), gear=True)
    cracks(m, "Torso", "glow", 4, 1.0, 0.05, FRONT, 5)
    return m


@design("measure_short")
def _(k):
    """the other end: as wide as it is high, a stack of weights in a night blue apron, a face let into its belly,
    fists like the weights on a clock"""
    m = someone(k, cloth=(230, 226, 214), cloth2=(60, 66, 96), hip=1.55, knee=0.86, sh=(1.92, 3.55, 0.0), el=(2.62, 2.45, -0.10), wr=(2.62, 1.55, -0.55), neck=4.25, head=4.62, hr=0.40, st=0.86, chest=(1.3, 1.0), waist=(1.2, 0.9), thigh=0.46)
    m.solid |= {"brass", "brass2"}
    T = lambda g, **o: m.add("Torso", g, gear=True, **o)  # noqa: E731
    T(lathe("brass", [(1.10, 1.30), (1.30, 1.78), (2.10, 2.02), (3.10, 1.92), (3.80, 1.46), (4.10, 0.86), (4.20, 0.50)], n=18, sz=0.88, box=1.0))
    for y, r in ((1.42, 1.86), (2.62, 2.05), (3.66, 1.62)):
        T(ring("brass2", (0, y, 0), r, 0.12, n=18, box=0.2, w=0.10))
    # its apron, and its face over it: two round eyes, a mouth like the slot in a till
    T(plate("cloth2", [(-1.05, 0.42), (1.05, 0.42), (1.28, -0.9), (0, -1.25), (-1.28, -0.9)], (0, 1.92, -1.80), (1, 0, 0), unit(A((0, 1, -0.05))), 0.08, 0.04, edge="paper", edge_w=0.12, box=0.5))
    for s in (1, -1):
        c = A((s * 0.62, 3.02, -1.60))
        T(ring("brass2", c, 0.42, 0.10, n=14, axis=(s * 0.3, 0.1, -1), box=0.3) + blob("ink", c, (0.38, 0.38, 0.16), seg=(4, 10), box=0.2) + blob("glow", c + A((0, 0, -0.14)), (0.17, 0.20, 0.10), seg=(4, 8), box=0.5))
        T(block("brass2", c + A((0, 0.52, -0.02)), (0.92, 0.18, 0.26), 0.05, rotm("z", s * 14), box=0.4))
    T(block("ink", (0, 2.42, -1.84), (1.30, 0.20, 0.12), 0.03, box=0.3))
    for x in (-0.44, -0.15, 0.15, 0.44):
        T(block("paper", (x, 2.42, -1.90), (0.20, 0.24, 0.08), 0.02, box=0.1))
    # the head is only what it is lifted by: a neck, a ring, and in the ring a plain gold circlet
    m.add("Head", lathe("brass2", [(4.12, 0.56), (4.32, 0.40), (4.52, 0.34)], n=12, box=0.4) + ring("brass", (0, 5.12, 0), 0.62, 0.16, n=16, axis=(0, 0, 1), box=0.9), gear=True)
    for i in range(6):
        a = 60 * i
        m.add("Head", spike("paper", (sn(a) * 0.50, 4.36, -cs(a) * 0.50), (sn(a) * 0.74, 4.98, -cs(a) * 0.74), 0.13, n=4, flat=0.5, box=0.2), gear=True)
    m.pair("Arm", limb("cloth2", [(1.80, 3.62, 0), (2.36, 3.20, -0.02), (2.62, 2.45, -0.10)], [0.62, 0.56, 0.42], n=9, box=0.9) + ring("brass", (2.56, 2.66, -0.08), 0.46, 0.10, n=12, axis=(0.3, 1, 0.1), box=0.1), gear=True)
    m.pair("Fore", limb("brass2", [(2.62, 2.45, -0.10), (2.66, 1.80, -0.42)], [0.40, 0.46], n=8, box=0.7) + disc_("brass", (2.66, 1.20, -0.66), 1.02, 1.10, 14, (0.05, 1, 0.35), "brass2") + plate("paper", [(-0.44, -0.28), (0.44, -0.28), (0.44, 0.28), (-0.44, 0.28)], (2.68, 1.14, -1.66), (1, 0, 0), unit(A((0, 1, -0.35))), 0.05, 0.03, edge="brass2", edge_w=0.07, box=0.2) + ticks_("ink", (2.40, 1.02, -1.72), (2.96, 1.02, -1.72), UP, 6, 0.12, 0.28, w=0.05, every=3, lift=0.03), gear=True)
    m.pair("Leg", limb("brass2", [(0.86, 1.55, 0), (0.94, 0.86, -0.04)], [0.60, 0.50], n=9, box=0.9), gear=True)
    m.pair("Shin", limb("brass2", [(0.94, 0.86, -0.04), (0.98, 0.40, 0)], [0.46, 0.46], n=8, box=0.6) + disc_("brass", (1.02, 0.22, -0.12), 0.82, 0.44, 14, lip="brass2"), gear=True)
    cracks(m, "Torso", "glow", 4, 1.6, 0.07, FRONT, 7)
    return m


# ── THE EMPTY CROWN (act 4, the fourth floor) ─────────────────────────────────
@design("measure_crown")
def _(k):
    """a Monarch with nobody in it: white plate and brass, a long cloak, an open collar with nothing over it but
    the crown, hanging where a head would be, and two lights under it"""
    m = someone(k, cloth=(216, 210, 196), cloth2=(44, 40, 58), hip=3.45, knee=1.86, sh=(1.18, 5.42, 0.02), el=(1.62, 4.20, 0.06), wr=(1.74, 3.18, -0.42), neck=5.70, head=6.60, hr=0.50, st=0.50, chest=(0.80, 0.54), waist=(0.50, 0.38), thigh=0.36)
    m.solid |= {"brass", "brass2"}
    F = m.F
    # (nothing of anybody: the neck and the head are taken away)
    m.pieces = [q for q in m.pieces if q[0] != "Head"]
    cuirass(m, "cloth", "brass", k=1.12)
    m.add("Torso", pecs("cloth", "brass", 5.10, -0.72, w=0.80, h=0.94), gear=True)
    greaves_(m, "cloth", "brass", cop=0.36, foot=1.05)
    gauntlet(m, "cloth", "brass", flare=0.48)
    T = lambda g, **o: m.add("Torso", g, gear=True, **o)  # noqa: E731
    # the collar: high, open, dark inside
    c = A(F["neck"]) + A((0, -0.18, 0.04))
    T(lathe("cloth", [(-0.12, 0.86), (0.06, 0.62), (0.40, 0.58), (0.80, 0.80)], n=14, sz=0.88, at=c, cap=(True, False), box=0.6) + ring("brass", c + A((0, 0.80, 0)), 0.80, 0.06, n=16, box=0.1))
    T(disc_("ink", c + A((0, 0.36, 0)), 0.56, 0.08, 14))
    # shoulders: three plates each, a spike like the hand of a clock on the uppermost
    for s in (1, -1):
        for i in range(3):
            T(lathe("cloth" if i % 2 == 0 else "cloth2", [(-0.20, 0.70 - 0.08 * i), (0.10, 0.62 - 0.08 * i), (0.30, 0.30)], n=12, sz=0.9, box=0.5 if i == 0 else 0.2).turn(rotm("z", -s * (22 + 24 * i))).move(s * (1.16 + 0.20 * i), 5.62 - 0.26 * i, 0.02))
        T(ring("brass", (s * 1.20, 5.50, 0.02), 0.70, 0.06, n=14, axis=(s * 0.4, 1, 0), box=0.1))
        T(spike("brass", (s * 1.30, 5.86, 0.04), (s * 1.86, 7.05, 0.20), 0.20, n=4, flat=0.4, box=0.5))
    # a medal where a heart would be: a plain nought
    T(ring("brass", (0, 4.86, -0.98), 0.26, 0.07, n=14, axis=(0, 0, 1), box=0.2) + disc_("ink", (0, 4.86, -0.94), 0.22, 0.05, 12, (0, 0, 1)))
    T(band("brass2", (0, 3.70, 0), 0.66, 0.54, 0.26, 0.07, n=12, box=0.3))
    tabard(m, "cloth2", "brass", w=0.52, L=2.3)
    cloak(m, "cloth2", "brass", w=1.30, L=5.2, y=5.60, z=0.60, flare=0.26, n=9, seed=4)
    # THE CROWN, and what is under it: nothing, looking at you
    h = A((0, 6.95, -0.02))
    m.add("Head", ring("brass", h, 0.66, 0.10, n=18, box=0.8, w=0.20) + ring("cloth", h + A((0, -0.16, 0)), 0.64, 0.05, n=18, box=0), gear=True)
    for i in range(8):
        a = 45 * i
        L = 1.35 if i == 0 else (0.98 if i % 2 == 0 else 0.66)
        p = h + A((sn(a) * 0.64, 0.02, -cs(a) * 0.64))
        m.add("Head", plate("brass", [(-0.20, 0), (0.20, 0), (0.11, L * 0.55), (0, L), (-0.11, L * 0.55)], p, (cs(a), 0, sn(a)), unit(A((sn(a) * 0.20, 1, -cs(a) * 0.20))), 0.06, 0.03, box=0.4) + gem("glow", p + A((sn(a) * 0.08, 0.20, -cs(a) * 0.08)), 0.10, 0.17, n=4, box=0), gear=True)
    for s in (1, -1):
        m.add("Head", plate("glow", [(0.06, -0.03), (0.34, 0.10), (0.30, -0.05), (0.10, -0.13)] if s > 0 else [(-0.06, -0.03), (-0.10, -0.13), (-0.30, -0.05), (-0.34, 0.10)], h + A((0, -0.52, -0.42)), (1, 0, 0), UP, 0.05, 0.0, box=0.4))
    m.add("Head", blob("ink", h + A((0, -0.50, 0.06)), (0.36, 0.40, 0.34), seg=(6, 10), box=0.6))
    # its weapon: a judge's sword, as long as it is tall, a rule for a blade
    g = ruler("paper", "ink", 5.2, 0.52, 0.12, 24).move(0, 0.55, 0) + spike("paper", (0, 5.7, 0), (0, 6.6, 0), 0.27, n=4, flat=0.3, box=0.4) + block("brass", (0, 0.42, 0), (1.7, 0.22, 0.30), 0.05, box=0.5) + limb("cloth2", [(0, 0.34, 0), (0, -0.70, 0)], 0.11, n=7, box=0.3) + blob("brass", (0, -0.80, 0), 0.20, seg=(4, 8), box=0.2)
    m.add("ForeR", g.turn(rotm("x", -68)).move(F["grip"]), gear=True)
    cracks(m, "Torso", "glow", 5, 1.0, 0.06, FRONT, 6)
    return m


# ── THE GATEWRIGHT (act 4, the last floor) ────────────────────────────────────
@design("measure_gatewright")
def _(k):
    """whoever built every Gate there is: a mason as wide as a door, a leather apron, a keystone for a face, dividers
    as tall as itself in one hand, a maul in the other, and on its back an arch it hasn't finished"""
    m = someone(k, cloth=(206, 198, 178), cloth2=(112, 74, 48), stone=(150, 146, 140), stone2=(112, 110, 112), hip=2.95, knee=1.58, sh=(1.62, 5.00, 0.0), el=(2.22, 3.86, -0.06), wr=(2.30, 2.86, -0.62), neck=5.36, head=5.98, hr=0.52, st=0.62, chest=(1.10, 0.76), waist=(0.86, 0.62), thigh=0.44)
    m.solid |= {"brass", "brass2", "stone", "stone2"}
    F = m.F
    T = lambda g, **o: m.add("Torso", g, gear=True, **o)  # noqa: E731
    # a white smock, a leather apron over it, tools in a row along the belt
    T(limb("cloth", [(0, 1.70, 0), (0, 2.75, 0), (0, 3.60, 0), (0, 4.60, -0.04), (0, 5.30, 0.02)], [(1.16, 0.96), (0.98, 0.76), (0.96, 0.72), (1.34, 0.92), (0.96, 0.66)], n=12, box=1.0))
    T(plate("cloth2", [(-0.66, 1.50), (0.66, 1.50), (0.98, 0.10), (1.04, -1.75), (0, -2.05), (-1.04, -1.75), (-0.98, 0.10)], (0, 3.42, -1.02), (1, 0, 0), unit(A((0, 1, -0.02))), 0.08, 0.04, edge="brass2", edge_w=0.09, box=0.7))
    T(band("cloth2", (0, 3.40, 0), 1.06, 0.88, 0.30, 0.08, n=14, box=0.3) + block("brass", (0, 3.40, -1.12), (0.50, 0.42, 0.14), 0.04, box=0.3))
    for i, x in enumerate((-0.76, -0.50, 0.50, 0.78)):
        T(limb("brass2", [(x, 3.34, -1.06), (x, 2.60 - 0.12 * i, -1.12)], [0.06, 0.05], n=6, box=0.1) + (spike("stone", (x, 2.62, -1.12), (x, 2.22, -1.12), 0.12, n=4, flat=0.4, box=0.1) if i % 2 else disc_("brass", (x, 2.44, -1.12), 0.16, 0.10, 8, (0, 0, 1))))
    # shoulders of dressed stone, and rolled sleeves
    for s in (1, -1):
        T(block("stone", (s * 1.66, 5.24, 0.0), (1.10, 0.66, 1.16), 0.12, rotm("z", -s * 16), box=0.8) + block("stone2", (s * 1.86, 4.80, 0.0), (0.90, 0.34, 1.02), 0.08, rotm("z", -s * 24), box=0.3))
        T(block("brass", (s * 1.62, 5.60, 0.0), (0.34, 0.10, 1.02), 0.03, rotm("z", -s * 16), box=0))
    m.pair("Arm", limb("cloth", [F["sh"], lerp(F["sh"], F["el"], 0.5), F["el"]], [0.50, 0.52, 0.42], n=9, box=0.9) + ring("cloth2", lerp(F["sh"], F["el"], 0.86), 0.48, 0.10, n=12, axis=unit(F["el"] - F["sh"]), box=0.1), gear=True)
    m.pair("Fore", limb("stone", [F["el"], lerp(F["el"], F["wr"], 0.6), F["wr"]], [0.34, 0.42, 0.34], n=8, box=0.9) + ring("brass", F["wr"], 0.38, 0.08, n=10, axis=unit(F["wr"] - F["el"]), box=0.1), gear=True)
    m.pair("Shin", limb("stone2", [F["knee"], F["ankle"]], [0.36, 0.44], n=8, box=0.8) + hull("stone", [A((0.70 + x, y, z)) for x, y, z in ((-0.36, 0, 0.44), (0.36, 0, 0.44), (-0.30, 0, -0.90), (0.30, 0, -0.90), (-0.30, 0.46, 0.34), (0.30, 0.46, 0.34), (-0.20, 0.36, -0.62), (0.20, 0.36, -0.62))], box=0.8), gear=True)
    # the face: a keystone, a slit through it like the gap between two stones
    c = A((0, 6.06, -0.06))
    key = [(-0.62, 0.72), (0.62, 0.72), (0.40, -0.66), (-0.40, -0.66)]
    m.add("Head", plate("stone", key, c + A((0, 0, -0.06)), (1, 0, 0), UP, 0.44, 0.10, box=1.0) + block("stone2", c + A((0, 0.84, 0.0)), (1.42, 0.22, 0.98), 0.05, box=0.5), gear=True)
    m.add("Head", block("ink", c + A((0, 0.12, -0.50)), (0.92, 0.20, 0.10), 0.02, box=0.3) + block("glow", c + A((0, 0.12, -0.55)), (0.72, 0.08, 0.08), 0.01, box=0.5) + block("ink", c + A((0, -0.34, -0.50)), (0.06, 0.52, 0.06), 0, box=0), gear=True)
    # THE ARCH on its back, a stone short at the top: what is through it isn't this room
    r, y0 = 2.35, 5.2
    for s in (1, -1):
        for i in range(3):
            T(block("stone" if i % 2 == 0 else "stone2", (s * r, 2.35 + 0.98 * i, 1.32), (0.86, 0.94, 0.80), 0.07, box=0.7))
        for i in range(4):
            a = 12 + 21 * i
            T(block("stone2" if i % 2 == 0 else "stone", (s * r * cs(a), y0 + r * sn(a), 1.32), (0.86, 0.90, 0.80), 0.07, rotm("z", s * a), box=0.7))
        T(block("brass", (s * r, 1.76, 1.32), (1.10, 0.24, 1.0), 0.04, box=0.3))
    T(limb("brass2", [(-2.0, 4.0, 1.30), (2.0, 4.0, 1.30)], 0.14, n=6, box=0.3))
    m.joint("Gate", "Torso", (0, 5.0, 1.40))
    m.add("Gate", plate("glow", [(1.86 * sn(a), 1.86 * cs(a)) for a in range(0, 360, 24)], (0, 5.0, 1.40), (1, 0, 0), UP, 0.05, 0.02, box=0.9), gear=True)
    # in the right hand the dividers, points down; in the left a maul
    g = disc_("brass", (0, 3.2, 0), 0.30, 0.26, 12, (0, 0, 1), "brass2") + limb("brass", [(0, 3.2, 0), (0, 3.9, 0)], [0.10, 0.07], n=6, box=0.2)
    for s in (1, -1):
        g = g + limb("brass", [(0, 3.1, 0), (s * 0.62, 0.0, 0), (s * 0.92, -2.2, 0)], [0.14, 0.12, 0.05], n=5, box=0.6) + spike("paper", (s * 0.90, -2.1, 0), (s * 1.02, -2.9, 0), 0.09, n=4, box=0.1)
    g = g + ring("brass2", (0, 1.4, 0), 0.42, 0.05, n=12, axis=(0, 0, 1), box=0)
    m.add("ForeR", g.move(F["grip"]), gear=True)
    q = limb("cloth2", [(0, -1.1, 0), (0, 1.9, 0)], 0.12, n=7, box=0.5) + block("stone", (0, 2.2, 0), (1.05, 1.0, 1.7), 0.12, box=1.0) + ring("brass", (0, 2.2, 0.55), 0.68, 0.07, n=4, axis=(0, 0, 1), box=0) + ring("brass", (0, 2.2, -0.55), 0.68, 0.07, n=4, axis=(0, 0, 1), box=0)
    m.add("ForeL", q.turn(rotm("x", -24)).move(A(F["grip"]) * A((-1, 1, 1))), gear=True)
    cracks(m, "Torso", "glow", 5, 1.3, 0.07, FRONT, 8)
    return m


# ── THE MEASURE (act 5) ───────────────────────────────────────────────────────
@design("measure_end")
def _(k):
    """what looks through every orb: a tall coat of night hung all round with rules, a collar like the lids of an
    eye, and between them no head but the eye itself, in a ruled ring with nine blank faces on it; its hands are
    dividers"""
    m = someone(k, cloth=(214, 208, 194), cloth2=(38, 40, 60), hip=3.60, knee=1.90, sh=(1.26, 5.86, 0.02), el=(1.86, 4.52, 0.04), wr=(2.16, 3.40, -0.62), neck=6.20, head=7.50, hr=0.60, st=0.52, chest=(0.86, 0.56), waist=(0.52, 0.40), thigh=0.38)
    m.solid |= {"brass", "brass2"}
    F = m.F
    # (nobody in it: the neck and the head are taken away)
    m.pieces = [q for q in m.pieces if q[0] != "Head"]
    T = lambda g, **o: m.add("Torso", g, gear=True, **o)  # noqa: E731
    # the coat: a bell of night to the floor, a brass hem
    T(lathe("cloth2", [(0.34, 1.66), (1.10, 1.46), (2.30, 1.10), (3.50, 0.80), (4.10, 0.66)], n=16, sz=0.84, box=1.0))
    T(ring("brass", (0, 0.36, 0), 1.66, 0.09, n=16, box=0.2, w=0.14))
    T(limb("cloth2", [(0, 4.00, 0), (0, 4.80, 0), (0, 5.70, 0.02), (0, 6.20, 0.04)], [(0.66, 0.50), (0.74, 0.54), (1.04, 0.62), (0.72, 0.48)], n=12, box=1.0))
    T(band("brass", (0, 4.04, 0), 0.72, 0.60, 0.28, 0.08, n=12, box=0.3))
    # the rules it is hung with, long and short, all the way round
    for i in range(12):
        a = 30 * i + 15
        L = (2.75, 2.2, 2.5)[i % 3]
        top = A((sn(a) * 0.86, 3.92, -cs(a) * 0.74))
        low = A((sn(a) * 1.62, 3.92 - L, -cs(a) * 1.40))
        T(ruler("paper", "ink", L, 0.34, 0.08, 10, "brass", back=False).turn(basis(unit(low - top), x=(-cs(a), 0, -sn(a)))).move(top))
    # down its front a plain white rule, and across its chest a chain of weights
    T(ruler("paper", "ink", 2.0, 0.42, 0.10, 10, "brass", back=False).move(0, 4.18, -0.66))
    for i in range(5):
        x = (i - 2) * 0.44
        T(disc_("brass", (x, 5.36 - 0.22 * (1 - (x / 0.9) ** 2), -0.74), 0.17 + 0.03 * (2 - abs(i - 2)), 0.12, 10, (0, 0, 1)))
    # shoulders: weights, one on the other, and out of each a fan of short rules
    for s in (1, -1):
        f = A((s, 1, 1))
        for i, (r, h, y) in enumerate(((0.74, 0.34, 5.98), (0.58, 0.30, 6.28), (0.40, 0.26, 6.54))):
            T(disc_("brass" if i % 2 == 0 else "brass2", (s * 1.36, y, 0.02), r, h, 14, (s * 0.24, 1, 0), "brass2" if i % 2 == 0 else "brass"))
        for i in range(4):
            T(ruler("paper", "ink", 1.7 - 0.2 * i, 0.28, 0.08, 5, "brass").turn(rotm("z", -s * (52 + 20 * i))).move(s * 1.30, 6.05, 0.22 + 0.05 * i))
        # arms: a sleeve of night, a white rule for the bone below it; the hands are dividers
        sh, e, w = A(F["sh"]) * f, A(F["el"]) * f, A(F["wr"]) * f
        S = "R" if s > 0 else "L"
        m.add("Arm" + S, limb("cloth2", [sh, sh + (e - sh) * 0.5, e], [0.46, 0.42, 0.34], n=9, box=0.9) + disc_("brass", e, 0.34, 0.40, 12, (1, 0, 0)), gear=True)
        m.add("Fore" + S, ruler("paper", "ink", float(np.linalg.norm(w - e)), 0.46, 0.20, 8, "brass").turn(basis(unit(w - e), x=(1, 0, 0))).move(e) + disc_("brass", w, 0.34, 0.24, 12, (1, 0, 0)), gear=True)
        for t in (-1, 1):
            tip = w + A((t * 0.42, -1.55, -0.95))
            m.add("Fore" + S, limb("brass2", [w, w + A((t * 0.36, -0.66, -0.36)), tip], [0.15, 0.14, 0.08], n=6, box=0.7) + spike("brass", tip, tip + A((-t * 0.10, -0.62, -0.30)), 0.10, n=4, box=0.3), gear=True)
    # the collar: two lids standing open round where a head would be
    c = A((0, 7.55, -0.02))
    for s in (1, -1):
        T(plate("cloth2", [(-0.55, 0), (0.55, 0), (0.80, 1.15), (0.25, 1.75), (-0.62, 1.25)], (s * 0.80, 6.00, 0.24), unit(A((s * 0.35, 0, 1))), unit(A((s * 0.42, 1, 0.10))), 0.08, 0.04, edge="brass", edge_w=0.10, box=0.5))
    # THE EYE: white, blue, black; two brass lids half shut over it
    H = lambda g, **o: m.add("Head", g, gear=True, **o)  # noqa: E731
    H(blob("paper", c, (0.92, 0.92, 0.80), seg=(7, 14), box=1.0))
    H(disc_("eye", c + A((0, 0, -0.74)), 0.50, 0.14, 16, (0, 0, 1)) + disc_("ink", c + A((0, 0, -0.84)), 0.25, 0.12, 12, (0, 0, 1)) + gem("glow", c + A((0.16, 0.18, -0.92)), 0.09, 0.12, n=4, box=0.2))
    for s in (1, -1):
        H(lathe("brass" if s > 0 else "brass2", [(0.40, 0.98), (0.66, 0.84), (0.92, 0.46), (1.02, 0.10)], n=14, sz=0.92, box=0.7).turn(rotm("x", 0 if s > 0 else 180)).move(c))
        H(ring("brass", c + A((0, s * 0.42, 0)), 0.98, 0.07, n=16, box=0.1))
    for i in range(7):
        a = -60 + 20 * i
        H(spike("brass", c + A((sn(a) * 0.86, 0.52, -cs(a) * 0.80)), c + A((sn(a) * 1.18, 0.86, -cs(a) * 1.16)), 0.06, n=4, flat=0.5, box=0))
    # the ruled ring round it, a tick for every ten degrees, and the blank faces
    R = 1.86
    H(ring("brass", c + A((0, 0, 0.36)), R, 0.09, n=30, axis=(0, 0, 1), box=0.8, w=0.16))
    for i in range(36):
        a = 10 * i
        L = 0.34 if i % 3 == 0 else 0.18
        H(block("paper", c + A((sn(a) * (R - 0.10 - L / 2), cs(a) * (R - 0.10 - L / 2), 0.34)), (0.05, L, 0.06), 0, rotm("z", -a), box=0))
    for i in range(9):
        a = -120 + 30 * i
        p = c + A((sn(a) * (R + 0.44), cs(a) * (R + 0.44), 0.30))
        H(blob("paper", p, (0.27, 0.36, 0.14), seg=(5, 9), box=0.5) + ring("brass2", p + A((0, 0, 0.04)), 0.32, 0.05, n=12, axis=(0, 0, 1), box=0))
    H(ruler("brass", "ink", 1.5, 0.22, 0.12, 6).move(0, 6.05, 0.36))
    cracks(m, "Torso", "glow", 4, 1.0, 0.05, FRONT, 5)
    return m
