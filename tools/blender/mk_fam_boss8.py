"""the six places that closed and never went home (Games/BitLeveling/DungeonPlaces): the funfair, the night
school, the wreck, the empty opera house, the observatory and the glass of hours, boss and mid-boss"""
from mk_boss import *  # noqa: F401,F403
from mk_boss import A, G, K, W, X, math, np
from mk_fam_boss3 import bell
from mk_fam_boss4 import design
from mk_fam_kin1 import glassman, hermit
from mk_fam_kin2 import OVAL, both_, cog, doll, face, masque, orrery, planet, slit, tumble
import mk_kinds as mk

UP = A((0, 1, 0))


def base(k, fn, *a, **o):
    """a family's bare body, under the boss's own name"""
    row = dict(k, id=k["boss"]["kind"])
    m = fn(row, *a, **o)
    m = m if hasattr(m, "pieces") else m[0]
    m.id, m.kind = k["id"], k
    return m


def gores(slots, c, r0, r1, L, n=12, tip=0.2, t=0.05, a0=0.0, arc=360, box_=0.5, sz=1.0, edge=None):
    """striped canvas from a ring at c down and out to a scalloped hem: a tent, an awning, a skirt"""
    g = G()
    c = A(c)
    for i in range(n):
        a = a0 + arc / n * (i + 0.5)
        d = A((sn(a), 0, -cs(a) * sz))
        top, low = c + d * r0, c + d * r1 - UP * L
        v = low - top
        q = float(np.linalg.norm(v))
        k = math.tan(math.radians(arc / n / 2)) * 1.04
        g = g + plate(slots[i % len(slots)], [(-r0 * k, 0), (r0 * k, 0), (r1 * k, q), (r1 * k * 0.55, q + tip * 0.75), (0, q + tip), (-r1 * k * 0.55, q + tip * 0.75), (-r1 * k, q)], top, (cs(a), 0, sn(a)), unit(v), t, 0.02, box=box_, edge=edge)
    return g


def bulbs(slot, c, r, n, k=0.09, y=0.0, a0=0, arc=360, sz=1.0):
    c = A(c)
    return join([blob(slot, c + A((sn(a0 + arc / n * i) * r, y, -cs(a0 + arc / n * i) * r * sz)), k, seg=(3, 6), box=0.1) for i in range(n)])


# ── the last night of the fair ───────────────────────────────────────────────
@design("tb_funfair")
def _(k):
    """Mister Ha'penny: he wears the big top for a coat and carries the High Striker on his back"""
    m = base(k, doll, 1.12, legs=1.05, hs=0.60, bar=False, cloth=(198, 46, 50), cloth2=(248, 234, 206), cloth3=(40, 74, 120), trim=(246, 196, 78), wood=(150, 96, 58), wood2=(108, 66, 42), pale=(250, 238, 220), glow=(255, 226, 130), red=(198, 46, 50), cream=(248, 234, 206), tin=(150, 158, 172), copper=(196, 112, 62), blush=(230, 70, 70))
    c, r, J = hr_(m)
    # the coat: a striped tent from the waist, bulbs along its hem, a small one on each shoulder
    m.add("Torso", gores(("red", "cream"), (0, 2.52, 0), 0.46, 1.28, 1.20, 14, 0.20, box_=0.7) + ring("trim", (0, 2.52, 0), 0.47, 0.07, n=14, box=0) + bulbs("glow", (0, 1.33, 0), 1.26, 14, 0.075, a0=12.9), gear=True)
    for s in (1, -1):
        m.add("Torso", gores(("cream", "red"), m.F["sh"] * A((s, 1, 1)) + A((s * 0.04, 0.34, 0)), 0.05, 0.50, 0.30, 10, 0.13, box_=0.4) + blob("trim", m.F["sh"] * A((s, 1, 1)) + A((s * 0.04, 0.42, 0)), 0.11, seg=(4, 6), box=0), gear=True)
    n = m.F["neck"]
    m.add("Torso", join([tuft("cream" if i % 2 else "red", n + A((sn(30 * i) * 0.18, -0.02, -cs(30 * i) * 0.16)), (sn(30 * i), 0.05, -cs(30 * i)), 0.72, 0.34, 0.12, thick=0.2) for i in range(12)]), gear=True)
    # a grin from ear to ear, a nose, and a hat as tall as he is broad with the last ha'penny on it
    z = -0.90
    bare(m, J)
    m.pieces = [p for p in m.pieces if not (p[0] == J and any(s in ("blush", "dark") for s in p[1].s))]
    for s in (1, -1):
        onhead(m, slit("dark", A((s * 0.40, 0.18, z)), 0.46, 0.34, s * 10, 0.10) + blob("glow", (s * 0.38, 0.20, z - 0.10), (0.10, 0.12, 0.07), seg=(4, 6), box=0) + blob("blush", (s * 0.66, -0.12, z + 0.22), (0.17, 0.13, 0.08), seg=(4, 7), box=0) + limb("dark", [(s * 0.14, 0.48, z), (s * 0.45, 0.66, z + 0.08), (s * 0.74, 0.44, z + 0.26)], [0.03, 0.05, 0.02], n=4, sq=0, box=0))
    onhead(m, limb("dark", [(-0.80, 0.02, -0.55), (-0.52, -0.34, z + 0.02), (0, -0.50, z - 0.02), (0.52, -0.34, z + 0.02), (0.80, 0.02, -0.55)], [(0.03, 0.05), (0.15, 0.06), (0.20, 0.06), (0.15, 0.06), (0.03, 0.05)], n=6, sq=0, ref=(0, 1, 0), box=0) + teeth("cream", [(-0.56, -0.20, z - 0.05), (0, -0.34, z - 0.10), (0.56, -0.20, z - 0.05)], (0, -1, 0), 0.20, 0.15, 8, alt=0) + spike("blush", (0, 0.02, z + 0.05), (0.05, 0.02, z - 0.75), 0.17, n=6, box=0.3))
    H = lathe("cloth3", [(0.50, 1.62), (0.60, 1.66), (0.66, 1.0), (1.30, 0.92), (2.30, 1.06), (2.42, 1.12), (2.48, 0.6)], n=12, box=1.0) + lathe("red", [(0.68, 1.05), (1.05, 1.00)], n=12, box=0) + lathe("trim", [(0, 0.44), (0.08, 0.46), (0.12, 0.38)], n=12, R=rotm("x", -90), at=(0, 1.55, -0.92), box=0.3) + slit("copper", A((0, 1.55, -1.06)), 0.10, 0.46, 0, 0) + bulbs("glow", (0, 0.62, 0), 1.58, 10, 0.10)
    onhead(m, H.turn(rotm("z", -9) @ rotm("x", 5)))
    # the mallet
    hold(m, X.hammer(2.5, 1.35, 0.86, 0.86, slot="red", haft="wood", trim="cream", down=0.6, r=0.085), tilt=16, out=24)
    # the hoops he never lets you win, on the other arm
    q = lerp(m.F["el"], m.F["wr"], 0.55) * A((-1, 1, 1))
    for i in range(3):
        m.add("ForeL", ring("tin" if i % 2 else "trim", q + A((-0.10 - 0.14 * i, -0.44, -0.03)), 0.62 + 0.05 * i, 0.055, n=16, axis=(1, 0.25 - 0.2 * i, 0.12 * i), box=0.5, m=5), gear=True)
    # the High Striker: a scale to ring the bell on, twice his height
    b = A((0, 0, 0.66))
    S = block("wood", b + A((0, 3.55, 0.06)), (0.92, 4.9, 0.16), 0.05, box=1.0) + block("cream", b + A((0, 3.55, -0.05)), (0.70, 4.7, 0.10), 0.02, box=0) + block("dark", b + A((0, 3.55, -0.11)), (0.09, 4.5, 0.05), 0.0, box=0)
    for i in range(9):
        y = 1.5 + 0.48 * i
        S = S + block(("cloth3", "trim", "red")[i // 3], b + A((0.23, y, -0.11)), (0.16, 0.20, 0.04), 0.0, box=0) + block("dark", b + A((-0.22, y, -0.11)), (0.18, 0.05, 0.04), 0.0, box=0)
    S = S + gores(("cream", "red"), b + A((0, 6.35, 0.05)), 0.05, 0.85, 0.30, 10, 0.14, box_=0.4, sz=0.6)
    m.add("Torso", S, gear=True)
    m.add("Torso", bell(0.62, "trim").move(*(b + A((0, 6.80, 0.02)))), gear=True)
    m.add("Torso", block("tin", b + A((0, 1.75, -0.20)), (0.36, 0.22, 0.16), 0.05, box=0.1), gear=True, until=2)
    for s in (1, -1):
        m.add("Torso", limb("leather", [A((s * 0.34, 3.5, 0.55)), A((s * 0.36, 3.55, -0.1)), A((s * 0.30, 2.7, -0.42))], (0.07, 0.03), n=4, sq=0.3, box=0), gear=True)
    # (hurt: the puck has rung the bell, and every light in the fair is on)
    m.add("Torso", block("glow", b + A((0, 6.02, -0.22)), (0.42, 0.26, 0.18), 0.05, box=0.1) + join([limb("glow", [b + A((sn(a) * 0.55, 6.85 + cs(a) * 0.50, -0.05)), b + A((sn(a) * (1.35 if i % 2 else 1.0), 6.85 + cs(a) * (1.30 if i % 2 else 0.95), -0.05))], [0.075, 0.02], n=4, sq=0, box=0.3) for i, a in enumerate(range(-150, 180, 30))]), phase=2, gear=True)
    for i in range(10):
        for s in (1, -1):
            m.add("Torso", blob("glow", b + A((s * 0.50, 1.35 + 0.50 * i, -0.04)), 0.10, seg=(3, 6), box=0.05), phase=2, gear=True)
    for i, a in enumerate((-30, 55, 150, 235)):
        p0 = A((sn(a) * 0.95, 1.75, -cs(a) * 0.95))
        m.add("Torso", limb("tin", [p0 + A((sn(70 * u) * 0.12 + sn(a) * 0.10 * u, cs(70 * u) * 0.12, -cs(a) * 0.10 * u)) for u in range(13)], 0.035, n=4, sq=0, box=0) + blob("glow", p0 + A((sn(a) * 1.30, 0, -cs(a) * 1.30)), 0.17, seg=(4, 6), box=0.3), phase=2, gear=True)
    rage(m, "glow", back=None, crack=False)
    return m


@design("mid_funfair")
def _(k):
    """the Ticket Taker: a booth that has got up, with his face at the window"""
    m = base(k, doll, 1.0, legs=1.15, hs=0.42, bar=False, cloth=(52, 92, 132), cloth2=(248, 236, 210), trim=(244, 196, 84), pale=(246, 232, 210), glow=(255, 230, 150), red=(196, 52, 54), cream=(248, 236, 210), wood=(156, 104, 66), wood2=(112, 72, 48), metal=(176, 182, 194), paper=(255, 214, 120))
    c, r, J = hr_(m)
    # the booth: a counter, four posts, a striped roof with a flag, the hatch his head looks out of
    lo, w, d = 1.75, 0.98, 0.80
    B = block("red", (0, lo + 0.62, 0.05), (2 * w, 1.24, 2 * d), 0.08, box=1.0) + block("trim", (0, lo + 1.27, -0.10), (2 * w + 0.35, 0.14, 2 * d + 0.35), 0.04, box=0.4) + block("wood2", (0, lo + 2.10, d - 0.02), (2 * w, 1.6, 0.12), 0.02, box=0.6)
    for i in range(5):
        B = B + block("cream", (-0.78 + 0.39 * i, lo + 0.62, -d + 0.03), (0.17, 1.1, 0.06), 0.02, box=0)
    for s in (1, -1):
        for q in (1, -1):
            B = B + limb("cream", [(s * (w - 0.10), lo + 1.3, q * (d - 0.08) + 0.05), (s * (w - 0.10), lo + 2.95, q * (d - 0.08) + 0.05)], 0.075, n=6, box=0.3)
    B = B + gores(("red", "cream"), (0, lo + 3.80, 0.05), 0.06, 1.50, 0.85, 12, 0.24, box_=0.8, sz=0.88) + blob("trim", (0, lo + 3.88, 0.05), 0.15, seg=(4, 7), box=0.1)
    m.add("Torso", B, gear=True)
    m.add("Torso", limb("wood2", [(0, lo + 3.9, 0.05), (0, lo + 4.75, 0.05)], 0.035, n=5, box=0.2) + plate("cloth", [(0, 0), (0.85, -0.22), (0, -0.48)], (0.03, lo + 4.72, 0.05), (1, 0, 0), UP, 0.03, 0.01, box=0.3), gear=True)
    m.add("Torso", block("cloth", (0, lo + 2.98, -d - 0.12), (1.55, 0.40, 0.10), 0.03, box=0.3) + block("trim", (0, lo + 2.98, -d - 0.18), (1.30, 0.07, 0.03), 0.0, box=0) + bulbs("glow", (0, lo + 2.72, 0.05), 1.05, 12, 0.07, sz=0.86), gear=True)
    # a collector's cap, a moustache, a monocle that has seen a forged ticket before
    onhead(m, lathe("cloth", [(0.50, 1.06), (0.80, 1.12), (0.95, 1.25), (1.05, 1.0)], n=10, box=0.5) + block("dark", (0, 0.52, -1.10), (1.5, 0.08, 0.55), 0.03, box=0) + blob("trim", (0, 0.78, -1.12), (0.18, 0.16, 0.06), seg=(3, 6), box=0) + both_(lambda s: limb("dark", [(s * 0.05, -0.20, -1.05), (s * 0.55, -0.26, -0.98), (s * 1.05, 0.05, -0.80)], [0.12, 0.14, 0.03], n=5, box=0.1)) + ring("trim", (0.38, 0.10, -1.02), 0.32, 0.05, n=10, axis=(0, 0, 1), box=0))
    # the punch, as long as his arm; the roll of tickets in his other hand
    P = G()
    for s in (1, -1):
        P = P + limb("metal", [(s * 0.10, 0.0, 0), (s * 0.26, 0.45, 0), (0, 0.95, 0), (-s * 0.20, 1.35, 0), (-s * 0.13, 1.95, 0)], [0.07, 0.09, 0.12, 0.15, 0.13], n=6, sq=0.4, box=0.5)
    P = P + lathe("trim", [(-0.14, 0.20), (0.14, 0.20)], n=9, R=rotm("x", 90), at=(0, 0.95, 0), box=0.1) + spike("metal", (0.13, 1.85, 0), (-0.05, 1.85, 0), 0.10, n=6, box=0)
    hold(m, P.scale(1.15), tilt=52)
    q = m.F["hand"] * A((-1, 1, 1)) + A((-0.12, -0.10, -0.12))
    m.add("ForeL", lathe("paper", [(-0.16, 0.38), (0.16, 0.38)], n=12, R=rotm("z", 90), at=q, box=0.5) + lathe("red", [(-0.18, 0.14), (0.18, 0.14)], n=8, R=rotm("z", 90), at=q, box=0), gear=True)
    t = q + A((0, -0.30, -0.24))
    m.joint("Sway3", "ForeL", t)
    pts = [t, t + A((0, -0.45, -0.10)), t + A((-0.05, -0.80, 0.10)), t + A((0, -1.05, 0.45))]
    for i in range(3):
        u = pts[i + 1] - pts[i]
        m.add("Sway3", plate("paper", [(-0.16, 0.02), (0.16, 0.02), (0.16, float(np.linalg.norm(u)) - 0.04), (-0.16, float(np.linalg.norm(u)) - 0.04)], pts[i], (1, 0, 0), unit(u), 0.02, 0.0, box=0.2), gear=True)
    # (hurt: the shutter is up in splinters, every ticket is out, the roof is alight)
    m.add("Torso", X.fire((0, lo + 3.4, 0.05), 1.9, 0.7, 6, slot="glow", core="paper"), phase=2, gear=True)
    for i in range(9):
        a = 40 * i
        m.add("Torso", plate("paper", [(-0.16, -0.30), (0.16, -0.30), (0.16, 0.30), (-0.16, 0.30)], (sn(a) * (1.7 + 0.25 * (i % 3)), lo + 0.4 + 0.42 * (i % 7), -cs(a) * 1.55), (cs(a), 0.3, sn(a)), (sn(a) * 0.4, 1, 0.2), 0.02, 0.0, box=0.2), phase=2, gear=True)
    rage(m, "glow", back=None, crack=False)
    return m


# ── the night school ─────────────────────────────────────────────────────────
@design("tb_nightschool")
def _(k):
    """Old Miss Ledger: a mortarboard, half-moon glasses, sixty years of marking and a ruler as long as a corridor"""
    m = base(k, masque, 2.75, 0.74, folds=11, mask=(232, 220, 200), cloth=(44, 66, 62), cloth2=(28, 40, 42), trim=(226, 190, 98), glove=(226, 214, 196), glow=(255, 226, 150), hair=(196, 196, 190), paper=(246, 238, 218), ink=(196, 40, 48), wood=(226, 180, 96), leather=(110, 60, 44), dark=(24, 24, 28))
    c, r, J = hr_(m)
    # a long thin face with nothing kind in it, a bun with the pens she has taken off you stuck through it
    face(m, c, [(-0.34, 0.66), (0.34, 0.66), (0.52, 0.24), (0.42, -0.34), (0.15, -0.98), (-0.15, -0.98), (-0.42, -0.34), (-0.52, 0.24)], crown_=0.24)
    z = -0.36
    m.add(J, both_(lambda s: slit("dark", c + A((s * 0.22, 0.10, z)), 0.30, 0.12, s * 14, -0.04) + slit("glow", c + A((s * 0.22, 0.09, z - 0.04)), 0.16, 0.06, s * 14, 0) + limb("dark", [c + A((s * 0.06, 0.24, z - 0.02)), c + A((s * 0.26, 0.34, z)), c + A((s * 0.46, 0.30, z + 0.10))], [0.025, 0.04, 0.01], n=4, sq=0, box=0) + ring("trim", c + A((s * 0.22, 0.00, z - 0.10)), 0.19, 0.025, n=10, axis=(0, 0, 1), box=0, arc=(90, 270))) + limb("mask", [c + A((0, 0.12, z)), c + A((0, -0.26, z - 0.22))], [0.05, 0.10], n=5, box=0.2) + slit("ink", c + A((0, -0.60, z + 0.04)), 0.30, 0.07, 0, 0.06))
    m.add(J, blob("hair", c + A((0, 0.40, 0.30)), (0.56, 0.52, 0.50), seg=(5, 9), box=0.5) + blob("hair", c + A((0, 0.42, 0.92)), (0.36, 0.40, 0.34), seg=(5, 8), box=0.6) + both_(lambda s: limb("hair", [c + A((s * 0.40, 0.45, -0.10)), c + A((s * 0.56, 0.0, 0.10)), c + A((s * 0.40, -0.30, 0.30))], [0.10, 0.13, 0.04], n=6, box=0.2)))
    for i, s in enumerate(("ink", "trim", "wood")):
        a = -50 + 50 * i
        m.add(J, limb(s, [c + A((-sn(a) * 0.55, 0.42 - cs(a) * 0.55, 0.92)), c + A((sn(a) * 0.68, 0.42 + cs(a) * 0.68, 0.96))], 0.035, n=5, box=0.1) + spike("dark", c + A((sn(a) * 0.68, 0.42 + cs(a) * 0.68, 0.96)), c + A((sn(a) * 0.84, 0.42 + cs(a) * 0.84, 0.97)), 0.04, n=5, box=0), gear=True)
    M = lathe("cloth2", [(0.42, 0.62), (0.80, 0.58)], n=10, sz=1.0, box=0.4) + block("cloth2", (0, 0.86, 0.10), (1.85, 0.10, 1.85), 0.02, rotm("y", 45), box=0.9) + blob("trim", (0, 0.94, 0.10), 0.08, seg=(3, 6), box=0)
    R = rotm("x", -8) @ rotm("z", 5)
    m.add(J, M.turn(R).move(*(c + A((0, 0.10, 0.18)))), gear=True)
    p = c + A((0, 0.10, 0.18)) + R @ A((1.25, 0.86, 0.10))
    m.add(J, limb("trim", [c + A((0, 0.10, 0.18)) + R @ A((0, 0.94, 0.1)), p], 0.022, n=4, sq=0, box=0), gear=True)
    m.joint("Sway4", J, p)
    m.add("Sway4", limb("trim", [p, p - A((0, 0.42, 0))], 0.025, n=4, sq=0, box=0) + tuft("trim", p - A((0, 0.38, 0)), (0, -1, 0), 0.50, 0.20, 0, thick=0.7), gear=True)
    # the high collar, a cameo, the hem of her dress marked work
    m.add("Torso", lathe("cloth", [(-0.25, 0.42), (0.10, 0.26), (0.36, 0.30)], n=10, at=(0, 2.95, -0.02), box=0.3) + lathe("paper", [(0.34, 0.34), (0.44, 0.36), (0.46, 0.28)], n=10, at=(0, 2.95, -0.02), box=0) + blob("ink", (0, 2.92, -0.38), (0.13, 0.16, 0.06), seg=(4, 7), box=0.1), gear=True)
    for i in range(13):
        a = 360 / 13 * i
        m.add("Torso", plate("paper", [(-0.20, 0), (0.20, 0), (0.24, 0.62), (0.05, 0.55), (-0.20, 0.70)], (sn(a) * 0.62, 1.10 - 0.06 * (i % 3), 0.18 - cs(a) * 0.52), (cs(a), 0, sn(a)), unit(A((sn(a) * 0.35, -1, -cs(a) * 0.35))), 0.02, 0.0, box=0.2) + block("ink", (sn(a) * 0.76, 0.80 - 0.06 * (i % 3), 0.18 - cs(a) * 0.66), (0.20, 0.03, 0.03), 0, rotm("y", -a), box=0), gear=True)
    # the ruler, the book
    L = 4.1
    q = block("wood", (0, L / 2 - 0.9, 0), (0.42, L, 0.10), 0.02, box=1.2) + block("trim", (0.0, L - 0.86, 0), (0.46, 0.10, 0.13), 0.01, box=0) + block("trim", (0.0, -0.86, 0), (0.46, 0.10, 0.13), 0.01, box=0)
    for i in range(18):
        for s in (1, -1):
            q = q + block("dark", (0.21 - 0.02 - (0.10 if i % 3 == 0 else 0.055), -0.62 + 0.215 * i, s * 0.056), (0.20 if i % 3 == 0 else 0.11, 0.03, 0.01), 0, box=0)
    hold(m, q, tilt=20, out=20)
    b = m.F["hand"] * A((-1, 1, 1)) + A((0.02, 0.10, -0.30))
    O = G()
    for s in (1, -1):
        O = O + block("leather", (s * 0.47, 0.10, 0), (0.98, 0.07, 1.25), 0.02, rotm("z", s * 14), box=0.6) + block("paper", (s * 0.45, 0.19, 0), (0.86, 0.13, 1.12), 0.02, rotm("z", s * 14), box=0.2) + join([block("ink" if i in (1, 4) else "dark", (s * 0.44, 0.27, -0.40 + 0.17 * i), (0.60, 0.012, 0.035), 0, rotm("z", s * 14), box=0) for i in range(6)])
    m.add("ArmL", O.turn(rotm("x", 26)).move(*b), gear=True)
    # (hurt: the book is shut. Every pen in the school is out, and what they write is red)
    for i in range(9):
        a = -72 + 18 * i
        d = A((sn(a), cs(a) * 0.95 + 0.1, 0.12))
        p = A((0, 2.55, 0.75)) + d * 1.0
        m.add("Torso", limb("ink" if i % 2 else "trim", [p, p + d * 2.1], [0.085, 0.10], n=6, box=0.5) + spike("glow", p + d * 2.1, p + d * 2.75, 0.13, n=6, box=0.2), phase=2, gear=True)
    for i in range(7):
        a = 360 / 7 * i
        m.add("Torso", limb("ink", [A((sn(a) * 0.52, 1.9, 0.15 - cs(a) * 0.40)), A((sn(a + 25) * 0.70, 1.2, 0.18 - cs(a + 25) * 0.55)), A((sn(a) * 0.62, 0.35, 0.2 - cs(a) * 0.52))], [0.02, 0.07, 0.03], n=4, sq=0, box=0), phase=2, gear=True)
    rage(m, "ink", back=None, crack=False)
    return m


@design("mid_nightschool")
def _(k):
    """the Prefect: all neck. It can look into any room without going in"""
    m = base(k, masque, 1.9, 1.05, folds=8, mask=(238, 232, 220), cloth=(38, 44, 72), cloth2=(28, 32, 52), trim=(232, 190, 90), glove=(236, 232, 224), glow=(255, 236, 160), scarf=(168, 44, 54), scarf2=(232, 196, 110), wood=(96, 62, 44), hair=(60, 44, 40), dark=(24, 22, 28), paper=(246, 240, 226))
    c, r, J = hr_(m)
    # the head goes up on a neck like a swan's, the scarf wound all the way
    up = A((0, 1.75, -0.45))
    m.pieces = [(j, g.move(*up) if j == J else g, *rest) for j, g, *rest in m.pieces if not (j == J and "cloth2" in g.s)]
    n0 = A((0, 2.85, 0.05))
    m.joint("Neck", "Torso", n0)
    m.joints[J]["parent"] = "Neck"
    m.order.remove("Neck")
    m.order.insert(m.order.index(J), "Neck")
    c = c + up
    m.joints[J]["at"] = c + A((0, -0.55, 0.30))
    m.F["headc"], m.F["crown"] = c, c + A((0, 0.75, 0.1))
    P = [n0, n0 + A((0, 0.65, 0.22)), n0 + A((0, 1.25, 0.10)), c + A((0, -0.35, 0.25))]
    m.add("Neck", limb("mask", P, [0.20, 0.17, 0.16, 0.20], n=8, box=0.8))
    for i in range(7):
        q = lerp(P[0], P[1], i / 3) if i <= 3 else lerp(P[1], P[2], (i - 3) / 3)
        m.add("Neck", ring("scarf" if i % 2 else "scarf2", q, 0.24, 0.13, n=9, axis=(0.1 * (-1) ** i, 1, 0.1), box=0.2, m=5), gear=True)
    for s, L in ((1, 1.7), (-1, 1.25)):
        J2 = "Sway%d" % (4 if s > 0 else 5)
        p = n0 + A((s * 0.14, 0.05, 0.22))
        m.joint(J2, "Neck", p)
        for i in range(6):
            q = p + A((s * 0.09 * i, -0.02 * i * i, L / 6 * i + 0.1))
            m.add(J2, block("scarf" if i % 2 else "scarf2", q, (0.34, 0.09, L / 6 + 0.04), 0.02, rotm("x", 4 * i), box=0.4), gear=True)
    face(m, c, [(x * 1.02, y * 0.98) for x, y in OVAL], crown_=0.2)
    z = -0.34
    m.add(J, blob("hair", c + A((0, 0.15, 0.32)), (0.64, 0.74, 0.44), seg=(5, 9), box=0.5) + both_(lambda s: lathe("dark", [(0, 0.24), (0.05, 0.22)], n=10, R=rotm("x", -90), at=c + A((s * 0.27, 0.16, z + 0.05)), box=0.1) + lathe("glow", [(0.04, 0.13), (0.09, 0.11)], n=9, R=rotm("x", -90), at=c + A((s * 0.27, 0.16, z + 0.05)), box=0) + blob("dark", c + A((s * 0.27, 0.16, z - 0.05)), 0.045, seg=(3, 5), box=0)) + slit("dark", c + A((0, -0.42, z)), 0.62, 0.16, 0, -0.16) + teeth("mask", [c + A((-0.22, -0.36, z - 0.05)), c + A((0.22, -0.36, z - 0.05))], (0, -1, 0), 0.09, 0.10, 5, alt=0))
    m.add(J, (lathe("cloth", [(0.44, 0.76), (0.62, 0.82), (0.82, 0.62), (0.92, 0.10)], n=10, box=0.6) + block("dark", (0, 0.48, -0.86), (0.95, 0.06, 0.55), 0.02, rotm("x", 12), box=0.2) + blob("trim", (0, 0.95, 0), 0.09, seg=(3, 6), box=0) + join([limb("trim", [(sn(a) * 0.80, 0.63, -cs(a) * 0.80), (sn(a) * 0.40, 0.88, -cs(a) * 0.40)], 0.025, n=4, sq=0, box=0) for a in range(0, 360, 60)])).move(*(c + A((0, 0.12, 0.08)))), gear=True)
    # wide square shoulders, a badge the size of a plate, the whistle of authority
    m.add("Torso", block("cloth", (0, 2.62, 0.15), (2.05, 0.36, 0.80), 0.12, box=0.8) + both_(lambda s: block("trim", (s * 0.92, 2.84, 0.15), (0.34, 0.07, 0.62), 0.02, box=0)) + both_(lambda s: plate("cloth2", [(0, 0), (0.42 * s, 0.05), (0.10 * s, -1.15)], (s * 0.03, 2.75, -0.34), (1, 0, 0), UP, 0.05, 0.02, box=0)) + plate("scarf", [(-0.07, 0), (0.07, 0), (0.13, -0.85), (0, -1.02), (-0.13, -0.85)], (0, 2.72, -0.40), (1, 0, 0), UP, 0.03, 0.02, box=0) + plate("trim", [(sn(a) * (0.30 if i % 2 else 0.21), cs(a) * (0.30 if i % 2 else 0.21)) for i, a in enumerate(range(0, 360, 30))], (0.58, 2.25, -0.44), (1, 0, 0), UP, 0.05, 0.02, box=0.1) + blob("glow", (0.58, 2.25, -0.51), 0.09, seg=(3, 6), box=0), gear=True)
    # a cane with a hook on it, for catching whoever runs
    C = limb("wood", [(0, -0.7, 0), (0, 2.0, 0), (0.05, 2.45, 0), (0.35, 2.72, 0), (0.68, 2.50, 0), (0.72, 2.15, 0)], [0.06, 0.075, 0.08, 0.08, 0.075, 0.05], n=6, box=0.8) + band("trim", (0, 1.9, 0), 0.10, 0.10, 0.12, 0.02, n=7, sq=0, box=0)
    hold(m, C, tilt=36)
    m.add("ArmL", block("paper", m.F["hand"] * A((-1, 1, 1)) + A((0, -0.15, -0.15)), (0.62, 0.80, 0.06), 0.02, euler(x=-24), box=0.4) + join([block("dark", m.F["hand"] * A((-1, 1, 1)) + A((0, 0.05 - 0.13 * i, -0.24 + 0.055 * i)), (0.42, 0.03, 0.02), 0, euler(x=-24), box=0) for i in range(4)]), gear=True)
    # (hurt: it has seen what you did, with all of them)
    for i, (x, y, k_) in enumerate(((0.55, 3.35, 0.20), (-0.50, 3.75, 0.17), (0.42, 4.15, 0.15), (-0.75, 2.55, 0.22), (0.95, 2.20, 0.18), (-0.45, 1.75, 0.20), (0.35, 1.45, 0.17))):
        p = A((x, y, -0.42 if y < 3 else -0.25))
        m.add("Torso" if y < 3 else "Neck", lathe("dark", [(-0.05, k_ * 1.25), (0.04, k_ * 1.15)], n=9, R=rotm("x", -90), at=p, box=0.1) + blob("glow", p + A((0, 0, -0.07)), (k_ * 0.8, k_ * 0.8, 0.06), seg=(4, 8), box=0) + blob("dark", p + A((0, 0, -0.12)), k_ * 0.3, seg=(3, 5), box=0), phase=2, gear=True)
    for i in range(7):
        a = -60 + 20 * i
        m.add(J, limb("glow", [c + A((sn(a) * 0.80, cs(a) * 0.80 + 0.2, 0.15)), c + A((sn(a) * (1.55 + 0.25 * (i % 2)), cs(a) * (1.55 + 0.25 * (i % 2)) + 0.2, 0.25))], [0.07, 0.015], n=4, sq=0, box=0.2), phase=2, gear=True)
    return m


# ── the long way home ────────────────────────────────────────────────────────
def cannon(L=1.6, r=0.22, slot="iron", rim="trim"):
    """a ship's gun, its mouth toward +Y"""
    return lathe(slot, [(-0.18, 0.06), (-0.10, r * 0.8), (0.0, r * 1.25), (L * 0.35, r * 1.12), (L * 0.36, r * 1.22), (L * 0.42, r * 1.0), (L * 0.92, r * 0.80), (L * 0.95, r * 1.08), (L, r * 0.98)], n=9, box=1.0) + lathe("dark", [(L - 0.02, r * 0.66), (L + 0.015, r * 0.64)], n=8, box=0) + band(rim, (0, L * 0.38, 0), r * 1.20, r * 1.20, 0.05, 0.03, n=9, sq=0, box=0) + blob(slot, (0, -0.24, 0), r * 0.42, seg=(3, 6), box=0)


def anchor(L=2.6, slot="iron", k=1.0):
    """held by its ring, the flukes at the far end"""
    g = limb(slot, [(0, -0.2, 0), (0, L, 0)], [0.09 * k, 0.13 * k], n=6, box=0.9) + ring("trim", (0, -0.42 * k, 0), 0.26 * k, 0.07 * k, n=10, axis=(0, 0, 1), box=0.2) + limb("wood", [(0, 0.12, -0.72 * k), (0, 0.12, 0.72 * k)], [0.09 * k, 0.09 * k], n=6, box=0.4)
    P = [(-1.12 * k, L - 0.75 * k, 0), (-0.80 * k, L - 0.18 * k, 0), (0, L + 0.10 * k, 0), (0.80 * k, L - 0.18 * k, 0), (1.12 * k, L - 0.75 * k, 0)]
    g = g + limb(slot, P, [0.06 * k, 0.14 * k, 0.19 * k, 0.14 * k, 0.06 * k], n=6, box=0.8)
    for s in (1, -1):
        g = g + hull(slot, [(s * 1.38 * k, L - 0.68 * k, 0), (s * 1.12 * k, L - 1.10 * k, 0), (s * 0.84 * k, L - 0.62 * k, 0.05), (s * 0.84 * k, L - 0.62 * k, -0.05), (s * 1.08 * k, L - 0.52 * k, 0.09), (s * 1.08 * k, L - 0.52 * k, -0.09)], box=0.4)
    return g


@design("tb_wreck")
def _(k):
    """Captain Barnacle Joss: he wears the whole stern of her, lamps lit and guns run out"""
    m = base(k, hermit, 1.7, eyel=0.75, skin=(196, 92, 62), skin2=(232, 160, 110), claw=(110, 52, 42), wood=(112, 80, 58), wood2=(80, 56, 44), trim=(232, 190, 98), iron=(84, 92, 104), glow=(140, 246, 220), lamp=(255, 220, 130), glassw=(255, 226, 150), barn=(214, 206, 186), cloth=(44, 58, 92), white=(238, 232, 216), rope=(196, 172, 124), leaf=(84, 130, 90))
    m.glow |= {"lamp", "glassw"}
    J = "Abdomen"
    h = m.F["house"]
    # the stern castle: narrow at the keel, a gallery of lit windows, a rail, two great lamps
    y0, z0 = h[1] - 0.30, h[2] + 0.35
    H = hull("wood", [(s * x, y0 + y, z0 + z) for s in (1, -1) for x, y, z in ((0.45, 0.0, -0.85), (0.35, 0.0, 0.70), (1.22, 1.10, -0.95), (1.05, 1.05, 0.98), (1.30, 1.75, -0.92), (1.15, 1.85, 1.12))], box=1.6)
    H = H + hull("wood2", [(s * x, y0 + y, z0 + z) for s in (1, -1) for x, y, z in ((1.22, 1.80, 0.02), (1.08, 1.85, 1.10), (1.14, 2.75, 0.10), (1.00, 2.95, 1.32))], box=1.2)
    for y, w, zf in ((1.12, 1.30, -0.98), (1.78, 1.38, -0.95)):
        H = H + both_(lambda s: limb("trim", [(s * 0.1, y0 + y, z0 + zf - 0.04), (s * w * 0.96, y0 + y, z0 + zf), (s * (w - 0.16), y0 + y + 0.08, z0 + 1.10)], 0.065, n=4, sq=0.6, box=0))
    # (the bow end of the deck, planked; the gun deck's ports along both sides)
    H = H + block("wood2", (0, y0 + 1.84, z0 - 0.45), (2.5, 0.12, 1.0), 0.03, box=0.4)
    m.add(J, H, gear=True)
    for s in (1, -1):
        for i in range(3):
            p = A((s * (1.12 - 0.03 * i), y0 + 1.42, z0 - 0.55 + 0.62 * i))
            m.add(J, block("dark", p, (0.16, 0.46, 0.46), 0.02, box=0) + block("wood2", p + A((s * 0.18, 0.34, 0)), (0.44, 0.06, 0.46), 0.02, rotm("z", s * 24), box=0.1) + cannon(0.95, 0.17).turn(rotm("z", -s * 90)).move(*(p + A((-s * 0.10, -0.02, 0)))), gear=True)
            m.add(J, X.fire(p + A((s * 1.05, -0.12, 0)), 0.75, 0.34, 4, lean=(s * 0.8, 0, 0), slot="glow", core="white"), phase=2, gear=True)
        for i in range(3):  # (the captain's cabin, the lamps lit)
            m.add(J, block("trim", (s * (1.18 - 0.02 * i), y0 + 2.36, z0 + 0.34 + 0.34 * i), (0.10, 0.56, 0.28), 0.02, rotm("z", s * 6), box=0) + block("glassw", (s * (1.23 - 0.02 * i), y0 + 2.36, z0 + 0.34 + 0.34 * i), (0.05, 0.44, 0.19), 0.01, rotm("z", s * 6), box=0), gear=True)
        lantern_on(m, J, (s * 0.92, y0 + 3.75, z0 + 1.15), 1.05, 0.12, "trim", "lamp")
        m.add(J, limb("trim", [(s * 0.92, y0 + 2.9, z0 + 1.25), (s * 0.95, y0 + 3.55, z0 + 1.55), (s * 0.92, y0 + 3.78, z0 + 1.15)], [0.06, 0.05, 0.04], n=5, box=0.2), gear=True)
        m.add(J, limb("trim", [(s * 1.10, y0 + 3.15, z0 + 0.10), (s * 0.98, y0 + 3.32, z0 + 1.30)], 0.05, n=5, box=0.2) + join([limb("wood2", [(s * (1.12 - 0.03 * i), y0 + 2.78 + 0.04 * i, z0 + 0.12 + 0.3 * i), (s * (1.09 - 0.03 * i), y0 + 3.18 + 0.04 * i, z0 + 0.12 + 0.3 * i)], 0.04, n=4, box=0) for i in range(5)]), gear=True)
    for i in range(4):
        m.add(J, block("trim", (-0.66 + 0.44 * i, y0 + 2.38, z0 + 1.30), (0.38, 0.62, 0.08), 0.02, rotm("x", -9), box=0) + block("glassw", (-0.66 + 0.44 * i, y0 + 2.38, z0 + 1.35), (0.28, 0.50, 0.05), 0.01, rotm("x", -9), box=0), gear=True)
    # the wheel on the quarterdeck, a stump of the mizzen with what is left of her colours
    c = A((0, y0 + 2.62, z0 - 0.10))
    m.joint("Whirl1", J, c)
    m.add("Whirl1", ring("wood", c, 0.52, 0.085, n=14, axis=(0, 0, 1), box=0.6) + join([limb("wood", [c + A((sn(a) * 0.10, cs(a) * 0.10, 0)), c + A((sn(a) * 0.78, cs(a) * 0.78, 0))], [0.05, 0.045], n=5, box=0.1) for a in range(0, 360, 45)]) + blob("trim", c, 0.13, seg=(4, 7), box=0), gear=True)
    m.add(J, limb("wood2", [(0, y0 + 1.85, z0 - 0.02), (0, y0 + 2.62, z0 + 0.02)], [0.14, 0.08], n=6, box=0.2), gear=True)
    mast = limb("wood2", [(0.1, y0 + 2.8, z0 + 0.75), (0.25, y0 + 5.2, z0 + 0.95)], [0.15, 0.09], n=6, box=0.8) + limb("wood2", [(-0.85, y0 + 4.55, z0 + 0.75), (1.25, y0 + 4.85, z0 + 0.98)], 0.07, n=5, box=0.3)
    m.add(J, mast, gear=True)
    m.add(J, plate("cloth", [(-0.8, 0), (1.1, 0.26), (1.0, -0.9), (0.62, -0.62), (0.30, -1.35), (-0.10, -0.85), (-0.55, -1.25)], (0.1, y0 + 4.62, z0 + 0.86), (1, 0, 0.1), UP, 0.03, 0.01, box=0.8) + plate("trim", [(sn(a) * (0.30 if i % 2 else 0.13), cs(a) * (0.30 if i % 2 else 0.13)) for i, a in enumerate(range(0, 360, 36))], (0.25, y0 + 4.25, z0 + 0.80), (1, 0, 0.1), UP, 0.03, 0.0, box=0), gear=True, until=2)
    m.add(J, plate("glow", [(-0.95, 0), (1.25, 0.26), (1.7, -0.7), (1.05, -0.62), (1.2, -1.5), (0.45, -1.0), (0.2, -1.75), (-0.25, -1.0), (-0.9, -1.5)], (0.1, y0 + 4.66, z0 + 0.86), (1, 0, 0.1), UP, 0.03, 0.01, box=0.8), phase=2, gear=True)
    for i, (p, d) in enumerate(skin(m, J, 9, lambda p, d: (0.9 - abs(d[1])) if p[1] < y0 + 1.2 else 0, 5, 0.42)):
        m.add(J, lathe("barn", [(0, 0.19), (0.17, 0.11), (0.19, 0.06)], n=6, R=basis(d), at=p, box=0.1), gear=True)
    # his hat between his eyes, his beard of weed
    b = m.F["body"]
    q = b + A((0, 0.52, -0.42))
    m.add("Body", blob("cloth", q + A((0, 0.10, 0)), (0.36, 0.28, 0.32), seg=(4, 8), box=0.4) + hull("cloth", [q + A(p) for p in ((-0.92, 0.18, 0.12), (0.92, 0.18, 0.12), (-0.80, 0.50, 0.10), (0.80, 0.50, 0.10), (0, 0.02, -0.52), (0, 0.42, -0.44), (0.3, 0.0, 0.35), (-0.3, 0.0, 0.35), (0, 0.62, 0.10))], box=0.7) + limb("trim", [q + A((-0.86, 0.44, 0.05)), q + A((0, 0.32, -0.52)), q + A((0.86, 0.44, 0.05))], 0.045, n=4, sq=0, box=0) + X.skull("white", q + A((0, 0.24, -0.50)), 0.13), gear=True)
    for i in range(7):
        x = -0.42 + 0.14 * i
        m.add("Body", tuft("leaf", b + A((x, -0.02, -0.58)), (x * 0.4, -1, -0.25), 0.55 + 0.22 * (3 - abs(i - 3)) / 3, 0.17, 0.05, thick=0.35), gear=True)
    # the anchor in his great claw, his chain dragging
    c = A(m.joints["ArmR"]["at"]) + A((0.30, 0.25, -1.25))
    g = anchor(2.5, "iron", 1.0).turn(rotm("x", -28) @ rotm("z", -14)).move(*c)
    m.add("ArmR", g, gear=True)
    for i in range(7):
        a = i / 6
        p = c + A((0.10 + 0.10 * i, -0.30 - 0.42 * math.sin(a * 2.4), 0.30 + 0.24 * i))
        m.add("ArmR", ring("iron", p, 0.12, 0.035, n=8, axis=(1, 0, 0) if i % 2 else (0, 0.4, 1), box=0.1), gear=True)
    # (hurt: every gun is firing, the windows have gone green, and she is burning)
    for i in range(6):
        a = 60 * i
        m.add(J, X.fire((sn(a) * 0.75, y0 + 2.95, z0 + 0.7 + cs(a) * 0.45), 1.35 + 0.35 * (i % 2), 0.42, 4, slot="glow", core="white"), phase=2, gear=True)
    cracks(m, J, "glow", 7, 1.3, 0.10, lambda p, d: 1 - abs(d[1]), 3, apart=0.6)
    for q in "RL":
        cracks(m, "Arm" + q, "glow", 3, 0.7, 0.07, OUTW, 4, apart=0.3)
    return m


@design("mid_wreck")
def _(k):
    """the Bosun: a crab under the bow chaser, the gun nobody could get him to leave"""
    m = base(k, hermit, 1.25, eyel=0.42, skin=(92, 128, 132), skin2=(176, 200, 188), claw=(46, 66, 76), wood=(128, 90, 62), wood2=(88, 62, 48), trim=(226, 180, 92), iron=(72, 78, 90), glow=(150, 246, 226), rope=(206, 182, 132), white=(240, 234, 218), red=(176, 52, 48), barn=(214, 206, 186), metal=(176, 184, 196))
    J, h = "Abdomen", m.F["house"]
    o = h + A((0, 0.42, 0.05))
    # a gun carriage lashed to his back, the barrel out over his head
    m.add(J, block("wood", o + A((0, -0.22, 0.10)), (1.10, 0.34, 1.9), 0.06, box=0.9) + both_(lambda s: hull("wood2", [o + A((s * x, y, z)) for x, y, z in ((0.52, -0.40, -0.85), (0.52, -0.40, 1.05), (0.52, 0.55, -0.70), (0.52, 0.30, 0.35), (0.52, 0.05, 1.05), (0.68, -0.40, -0.85), (0.68, -0.40, 1.05), (0.68, 0.55, -0.70), (0.68, 0.30, 0.35), (0.68, 0.05, 1.05))], box=0.7) + join([lathe("wood", [(0, 0.26), (0.14, 0.26)], n=9, R=rotm("z", -s * 90), at=o + A((s * 0.68, -0.42, z)), box=0.2) for z in (-0.55, 0.75)])), gear=True)
    g = cannon(3.1, 0.46).turn(rotm("x", -76)).move(*(o + A((0, 0.42, 1.15))))
    m.add(J, g, gear=True)
    m.add(J, join([limb("rope", [o + A((-0.60, 0.05, z)), o + A((-0.42, 0.95, z)), o + A((0, 1.12, z)), o + A((0.42, 0.95, z)), o + A((0.60, 0.05, z))], 0.065, n=5, box=0) for z in (0.05, 0.22, 0.62)]), gear=True)
    for i, (x, y, z) in enumerate(((-0.30, 0.06, 1.40), (0.30, 0.06, 1.40), (0, 0.06, 1.60), (0, 0.44, 1.46))):
        m.add(J, blob("iron", o + A((x, y - 0.15, z)), 0.24, seg=(5, 8), box=0.5), gear=True)
    m.add(J, block("wood2", o + A((0, -0.28, 1.45)), (1.1, 0.16, 0.85), 0.04, box=0.4), gear=True)
    # a bandana, an earring, the whistle, and a boarding pike in the big claw
    b = m.F["body"]
    m.add("Body", blob("red", b + A((0, 0.34, -0.30)), (0.50, 0.26, 0.42), seg=(4, 9), box=0.4) + both_(lambda s: tuft("red", b + A((-0.44, 0.34, -0.12)), (-1, 0.35 * s - 0.1, 0.5), 0.75, 0.24, 0.1, thick=0.2)) + join([blob("white", b + A((sn(a) * 0.46, 0.38, -0.30 - cs(a) * 0.38)), 0.055, seg=(3, 5), box=0) for a in range(-70, 71, 35)]), gear=True)
    p = b + A((0.14, -0.18, -0.74))
    m.joint("Sway1", "Body", p)
    m.add("Sway1", limb("trim", [p, p - A((0, 0.30, 0))], 0.022, n=4, sq=0, box=0) + limb("trim", [p + A((-0.24, -0.36, -0.05)), p + A((0.05, -0.32, -0.05)), p + A((0.28, -0.42, -0.05))], [0.04, 0.05, 0.05], n=6, box=0.3) + blob("trim", p + A((0.28, -0.52, -0.05)), 0.13, seg=(4, 7), box=0.2), gear=True)
    c = A(m.joints["ArmR"]["at"]) + A((0.32, 0.18, -0.95))
    W_ = X.spear(3.8, "metal", haft="wood", tip="leaf", down=1.2, r=0.07, size=1.35) + horn("metal", [(0.05, 2.35, 0), (0.45, 2.45, 0), (0.62, 2.10, 0)], 0.10, 0.02, n=5, mid=1, box=0.2)
    m.add("ArmR", W_.turn(rotm("x", -40) @ rotm("z", -16)).move(*c), gear=True)
    for i, (q, d) in enumerate(skin(m, J, 6, lambda p, d: 0.9 - abs(d[1]), 3, 0.40)):
        m.add(J, lathe("barn", [(0, 0.15), (0.14, 0.09), (0.16, 0.05)], n=6, R=basis(d), at=q, box=0.05), gear=True)
    # (hurt: the fuse is lit, and the gun is loaded with whatever he drowned in)
    t = o + A((0, 0.42, 1.15)) + rotm("x", -76) @ A((0, 3.1, 0))
    m.add(J, blob("glow", t, 0.36, seg=(5, 8), box=0.2) + join([limb("glow", [t, t + rotm("x", -76) @ A((sn(a) * 0.45, 0.95 + 0.4 * (i % 2), cs(a) * 0.45))], [0.17, 0.02], n=5, box=0.2) for i, a in enumerate(range(0, 360, 51))]) + X.fire(o + A((0, 0.85, 1.05)), 1.2, 0.35, 4, slot="glow", core="white"), phase=2, gear=True)
    cracks(m, J, "glow", 5, 1.0, 0.09, UPW, 3, apart=0.5)
    for q in "RL":
        cracks(m, "Arm" + q, "glow", 3, 0.6, 0.06, OUTW, 4, apart=0.3)
    return m


# ── the empty house ──────────────────────────────────────────────────────────
@design("tb_opera")
def _(k):
    """the Understudy: she comes with her own stage. The mask is in her hand, and there is a better one under it"""
    m = base(k, doll, 0.82, legs=1.0, face="none", hs=0.42, bar=False, clothes=True, cloth=(150, 26, 48), cloth2=(98, 14, 34), trim=(236, 192, 98), pale=(246, 232, 222), glow=(255, 224, 150), hair=(58, 34, 40), mask=(252, 246, 236), velvet=(168, 30, 52), velvet2=(118, 18, 38), dark=(26, 16, 24), paint=(200, 40, 60), white=(250, 244, 234), glove=(250, 244, 234))
    c, r, J = hr_(m)
    # the gown: a bell to the floor, swagged with gold, a waist you could close two hands on
    m.add("Torso", lathe("velvet", [(-2.36, 1.62), (-2.05, 1.66), (-1.35, 1.42), (-0.60, 0.92), (-0.12, 0.40), (0.10, 0.30)], n=16, at=(0, 2.42, 0.05), box=1.6), gear=True)
    for i in range(8):
        a, b = 45 * i, 45 * (i + 1)
        P = [A((sn(q) * w, y, 0.05 - cs(q) * w)) for q, w, y in ((a, 1.28, 1.42), ((a + b) / 2, 1.58, 0.98), (b, 1.28, 1.42))]
        m.add("Torso", limb("trim", P, [0.05, 0.10, 0.05], n=5, box=0) + blob("trim", P[0], 0.13, seg=(3, 6), box=0) + tuft("trim", P[0], (sn(a) * 0.35, -1, -cs(a) * 0.35), 0.62, 0.16, 0, thick=0.7), gear=True)
    m.add("Torso", band("trim", (0, 0.20, 0.05), 1.64, 1.64, 0.16, 0.05, n=16, sq=0, box=0) + band("trim", (0, 2.46, 0.02), 0.34, 0.30, 0.14, 0.05, n=10, sq=0, box=0), gear=True)
    # the stage on her back: two gilt columns, the arch, and the curtain drawn back to either side
    z = 0.80
    for s in (1, -1):
        m.add("Torso", limb("trim", [(s * 1.72, 0.5, z), (s * 1.72, 4.45, z)], 0.155, n=8, sq=0.1, box=1.0) + block("trim", (s * 1.72, 4.55, z), (0.52, 0.22, 0.46), 0.05, box=0.3) + block("trim", (s * 1.72, 0.45, z), (0.52, 0.26, 0.46), 0.05, box=0.3) + blob("glow", (s * 1.72, 4.86, z), 0.17, seg=(4, 7), box=0.2), gear=True)
        J2 = "Sway%d" % (4 if s > 0 else 5)
        p = A((s * 1.0, 4.55, z + 0.02))
        m.joint(J2, "Torso", p)
        for i in range(5):
            x0 = s * (0.15 + 0.32 * i)
            P = [A((x0, 4.6 + 0.16 * (1 - i / 5), z + 0.04)), A((s * (0.85 + 0.17 * i), 3.4, z - 0.06)), A((s * (1.38 + 0.05 * i), 2.35, z - 0.02)), A((s * (1.18 + 0.13 * i), 0.62, z - 0.04))]
            m.add(J2, limb("velvet" if i % 2 else "velvet2", P, [(0.17, 0.10), (0.15, 0.12), (0.08, 0.10), (0.17, 0.12)], n=6, sq=0.1, box=0.7), gear=True)
        m.add(J2, ring("trim", (s * 1.48, 2.35, z - 0.02), 0.22, 0.075, n=9, box=0), gear=True)
    P = [A((sn(a) * 1.72, 4.62 + cs(a) * 0.95, z)) for a in range(-90, 91, 18)]
    m.add("Torso", limb("trim", P, 0.14, n=6, box=0.6), gear=True)
    for i in range(9):  # (the pelmet: a row of swags with gold under them)
        x = -1.44 + 0.36 * i
        y = 4.62 + 0.95 * math.sqrt(max(0, 1 - (x / 1.72) ** 2)) - 0.05
        m.add("Torso", plate("velvet" if i % 2 else "velvet2", [(-0.19, 0.06), (0.19, 0.06), (0.17, -0.42), (0, -0.62), (-0.17, -0.42)], (x, y, z - 0.10), (1, 0, 0), UP, 0.05, 0.03, box=0.3) + blob("trim", (x, y - 0.66, z - 0.12), 0.07, seg=(3, 5), box=0), gear=True)
    for s in (1, -1):  # (one laughs, one weeps, over the arch)
        q = A((s * 0.42, 5.78, z - 0.12))
        m.add("Torso", face_(q, 0.46, s), gear=True)
    # her own head: hair up in a tower with roses, no face yet, only paint
    m.add(J, blob("hair", c + A((0, 0.12, 0.10)), (0.46, 0.46, 0.44), seg=(5, 9), box=0.5) + blob("hair", c + A((0, 0.62, 0.14)), (0.42, 0.42, 0.38), seg=(5, 9), box=0.6) + blob("hair", c + A((0.06, 1.05, 0.12)), (0.28, 0.30, 0.27), seg=(5, 8), box=0.5) + both_(lambda s: limb("hair", [c + A((s * 0.42, 0.10, 0.12)), c + A((s * 0.54, -0.35, 0.08)), c + A((s * 0.42, -0.72, -0.02))], [0.10, 0.12, 0.03], n=6, box=0.2)) + join([blob("paint", c + A((x, y, zz)), 0.12, seg=(3, 6), box=0) for x, y, zz in ((0.36, 0.52, -0.16), (0.24, 0.72, -0.18), (-0.30, 0.92, -0.10))]) + both_(lambda s: slit("dark", c + A((s * 0.17, 0.06, -0.41)), 0.20, 0.06, s * 8, -0.02) + blob("paint", c + A((s * 0.24, -0.10, -0.37)), (0.08, 0.05, 0.03), seg=(3, 6), box=0)) + slit("paint", c + A((0, -0.22, -0.40)), 0.16, 0.06, 0, -0.02), gear=True)
    for i in range(9):  # (the collar that every part of hers has)
        a = -104 + 26 * i
        m.add("Torso", plate("white", [(-0.10, 0), (0.10, 0), (0.17, 0.62), (0, 0.86), (-0.17, 0.62)], A((sn(a) * 0.24, 3.28, 0.10 + cs(a) * 0.20)), (cs(a), 0, -sn(a)), unit(A((sn(a) * 0.75, 1, cs(a) * 0.55))), 0.03, 0.02, box=0.3, edge="trim", edge_w=0.03), gear=True)
    # the mask on its stick in one hand, held where a face should be; a fan in the other
    g = m.F["grip"]
    hold(m, limb("trim", [(0, -0.3, 0), (0, 1.35, 0)], 0.04, n=6, box=0.3) + face_(A((0, 1.75, -0.03)), 0.62, 1), tilt=12, side="L", out=-6)
    F = G()
    for i in range(9):
        a = -64 + 16 * i
        F = F + plate("velvet" if i % 2 else "white", [(-0.03, 0), (0.03, 0), (0.17, 1.05), (0, 1.16), (-0.17, 1.05)], (0, 0, 0.012 * i), (cs(a), -sn(a), 0), (sn(a), cs(a), 0), 0.02, 0.0, box=0.3, edge="trim", edge_w=0.025)
    hold(m, F.scale(1.15), tilt=58)
    # (hurt: the mask is off. Under it: a sun, and the house lights go up)
    c2 = c + A((0, 0.12, -0.36))
    S = face_(c2, 0.72, 1, "trim")
    for i in range(16):
        a = 22.5 * i
        S = S + spike("glow", c2 + A((sn(a) * 0.62, cs(a) * 0.66, 0.05)), c2 + A((sn(a) * (1.45 if i % 2 else 1.0), cs(a) * (1.48 if i % 2 else 1.04), 0.08)), 0.13, n=4, flat=0.5, box=0.3)
    m.add(J, S, phase=2, gear=True)
    for i in range(13):
        a = -90 + 15 * i
        m.add("Torso", blob("glow", (sn(a) * 1.92, 4.62 + cs(a) * 1.15, z - 0.02), 0.125, seg=(3, 6), box=0.1), phase=2, gear=True)
    for i in range(9):
        a = 40 * i
        m.add("Torso", X.fire((sn(a) * 1.45, 0.25, 0.05 - cs(a) * 1.45), 1.1 + 0.3 * (i % 2), 0.34, 3, slot="glow", core="white"), phase=2, gear=True)
    return m


def face_(p, k, s=1, slot="mask"):
    """a stage mask: s 1 laughs, -1 weeps"""
    z = -0.17 * k
    g = plate(slot, [(x * k, y * k) for x, y in OVAL], p, (1, 0, 0), UP, 0.05 * k, 0.05 * k, crown=0.16 * k, edge="trim", edge_w=0.05 * k, box=1.0)
    for q in (1, -1):
        g = g + slit("dark", A(p) + A((q * 0.27 * k, 0.16 * k, z)), 0.36 * k, 0.16 * k, -q * s * 14, 0.10 * k * s, d=0.04 * k)
    return g + slit("dark", A(p) + A((0, -0.36 * k, z)), 0.62 * k, 0.20 * k, 0, -0.18 * k * s, d=0.04 * k)


@design("mid_opera")
def _(k):
    """the Prompter: out of her box under the stage, with all of your lines"""
    m = base(k, doll, 0.95, legs=0.8, face="none", hs=0.40, bar=False, clothes=True, cloth=(52, 46, 66), cloth2=(34, 30, 46), trim=(230, 188, 96), pale=(214, 202, 190), glow=(255, 214, 120), shellc=(206, 62, 66), shell2=(240, 214, 150), hair=(208, 202, 196), paper=(248, 238, 214), dark=(22, 20, 28), wood=(110, 76, 56), brass=(226, 178, 86), white=(250, 244, 234))
    c, r, J = hr_(m)
    # the hood of the prompter's box: a scallop shell as big as she is, gilt ribs, footlights round the front
    o = A((0, 1.05, 0.55))
    n = 11
    for i in range(n):
        a = -80 + 160 / (n - 1) * i
        L = 3.55 - 0.55 * abs(sn(a)) ** 2
        w = 0.40
        P = [o + A((sn(a) * 0.35, cs(a) * 0.35, 0.05)), o + A((sn(a) * L * 0.55, cs(a) * L * 0.55, 0.42)), o + A((sn(a) * L * 0.88, cs(a) * L * 0.88, 0.20)), o + A((sn(a) * L, cs(a) * L, -0.28))]
        m.add("Torso", limb("shellc" if i % 2 else "shell2", P, [(0.10, 0.06), (w * 0.85, 0.09), (w * 1.05, 0.09), (w * 0.75, 0.06)], n=6, sq=0.2, ref=(cs(a), -sn(a), 0), box=0.8), gear=True)
        m.add("Torso", blob("trim", P[3] + A((0, 0, -0.02)), 0.17, seg=(4, 6), box=0.2), gear=True)
    m.add("Torso", block("wood", (0, 0.62, 0.15), (2.5, 0.30, 1.6), 0.08, box=0.9) + block("trim", (0, 0.78, 0.15), (2.62, 0.08, 1.72), 0.02, box=0), gear=True)
    for i in range(5):
        x = -1.0 + 0.5 * i
        p = A((x, 0.82, -0.62 + 0.12 * abs(x)))
        m.add("Torso", lathe("brass", [(0, 0.17), (0.10, 0.20), (0.34, 0.10)], n=7, at=p, box=0.1) + plate("brass", [(-0.20, 0), (0.20, 0), (0.24, 0.36), (0, 0.48), (-0.24, 0.36)], p + A((0, 0.02, -0.16)), (1, 0, 0), UP, 0.03, 0.02, box=0.1) + X.fire(p + A((0, 0.28, 0)), 0.42, 0.14, 2, slot="glow", core="white"), gear=True)
    # wild white hair, half spectacles, ink on her cuffs, a speaking trumpet for a mouth
    m.add(J, blob("hair", c + A((0, 0.18, 0.12)), (0.50, 0.44, 0.44), seg=(5, 9), box=0.5) + join([tuft("hair", c + A((sn(a) * 0.30, 0.25, 0.10 + cs(a) * 0.22)), (sn(a), 0.55 - 0.3 * abs(sn(a)), cs(a) * 0.7), 0.72, 0.30, 0.1, thick=0.4) for a in range(-110, 111, 37)]) + both_(lambda s: lathe("glow", [(0, 0.13), (0.03, 0.11)], n=9, R=rotm("x", -90), at=c + A((s * 0.17, 0.04, -0.40)), box=0) + ring("trim", c + A((s * 0.17, 0.04, -0.42)), 0.15, 0.03, n=10, axis=(0, 0, 1), box=0)) + lathe("brass", [(0, 0.10), (0.35, 0.13), (0.62, 0.22), (0.80, 0.40), (0.84, 0.40)], n=10, R=rotm("x", -98), at=c + A((0, -0.18, -0.36)), box=0.7) + lathe("dark", [(0.80, 0.34), (0.82, 0.30)], n=10, R=rotm("x", -98), at=c + A((0, -0.18, -0.36)), box=0), gear=True)
    # the script: it comes out of one hand, goes through the other, and does not end
    a_, b_ = m.F["hand"] * A((-1, 1, 1)), A(m.F["hand"])
    m.add("ForeL", lathe("paper", [(-0.62, 0.17), (0.62, 0.17)], n=9, R=rotm("z", 90), at=a_ + A((0.10, -0.05, -0.18)), box=0.4) + both_(lambda s: blob("trim", a_ + A((0.10 + s * 0.68, -0.05, -0.18)), 0.11, seg=(4, 6), box=0)), gear=True)
    p = a_ + A((0.10, -0.12, -0.32))
    m.joint("Sway3", "ForeL", p)
    Q_ = [p, p + A((0, -0.60, -0.28)), p + A((0.05, -1.00, -0.75)), p + A((0.10, -1.05, -1.35)), p + A((0.15, -0.85, -1.75))]
    for i in range(4):
        u = Q_[i + 1] - Q_[i]
        L = float(np.linalg.norm(u))
        m.add("Sway3", plate("paper", [(-0.50, 0), (0.50, 0), (0.50, L + 0.03), (-0.50, L + 0.03)], Q_[i], (1, 0, 0), unit(u), 0.02, 0.0, box=0.3) + join([limb("dark", [Q_[i] + u * t + A((-0.36, 0.03, -0.03)), Q_[i] + u * t + A((0.30 - 0.2 * (j % 2), 0.03, -0.03))], 0.018, n=3, box=0) for j, t in enumerate((0.25, 0.5, 0.75))]), gear=True)
    q = tuft("white", (0, 0.35, 0), (0.12, 1, 0.05), 1.5, 0.42, 0.2, thick=0.2) + limb("trim", [(0, -0.55, 0), (0, 0.5, 0)], [0.02, 0.04], n=5, box=0.1) + spike("dark", (0, -0.5, 0), (0, -0.85, 0), 0.05, n=5, box=0)
    hold(m, q, tilt=30)
    # (hurt: it is reading your line out loud, all the pages at once)
    for i in range(8):
        a = -98 + 28 * i
        d = A((sn(a), cs(a), 0))
        p = A((0, 1.9, -0.1)) + d * (2.35 + 0.35 * (i % 2))
        m.add("Torso", plate("paper", [(-0.34, -0.48), (0.34, -0.48), (0.34, 0.48), (-0.34, 0.48)], p, unit(A((cs(a), -sn(a), 0.35))), unit(A((sn(a), cs(a), 0.2))), 0.02, 0.0, box=0.4, edge="glow", edge_w=0.06), phase=2, gear=True)
    t = c + A((0, -0.18, -0.36)) + rotm("x", -98) @ A((0, 0.9, 0))
    for i in range(3):
        m.add(J, ring("glow", t + A((0, 0.03 * i, -0.32 * i)), 0.42 + 0.24 * i, 0.05, n=14, axis=(0, 0.1, 1), box=0.1), phase=2, gear=True)
    m.add("Torso", join([X.fire((-1.0 + 0.5 * i, 1.1, -0.62 + 0.12 * abs(-1.0 + 0.5 * i)), 1.0, 0.28, 3, slot="glow", core="white") for i in range(5)]), phase=2, gear=True)
    return m


# ── the night observatory ────────────────────────────────────────────────────
@design("tb_observatory")
def _(k):
    """the Last Astronomer: a robe of sky, a telescope where a face would be, the great lens in its hand"""
    m, o = orrery(dict(k, id=k["boss"]["kind"]), y=2.6, brass=(214, 164, 82), brass2=(142, 102, 58), trim=(248, 216, 130), enamel=(38, 52, 112), enamel2=(24, 32, 78), glow=(170, 220, 255), ice=(190, 226, 250), dark=(20, 22, 38), sea=(80, 150, 210), rust=(214, 104, 72), sand=(236, 204, 140), leaf=(112, 186, 150), white=(240, 244, 252), paper=(240, 230, 206))
    m.id, m.kind = k["id"], k
    # the robe: a long cone of night with the stars it has counted sewn on in gold
    m.add("Torso", limb("enamel", [o + A((0, 0.55, 0.05)), o + A((0, 0.20, 0.05)), o + A((0, -0.75, 0.08)), o + A((0, -1.75, 0.20))], [(0.46, 0.38), (0.98, 0.60), (0.80, 0.56), (0.30, 0.26)], n=11, sq=0.05, mid=1, box=1.0))
    for i in range(11):
        a = 360 / 11 * i + 8
        L = 1.75 - 0.30 * (i % 3)
        p = o + A((sn(a) * 0.72, -0.72, 0.08 - cs(a) * 0.50))
        m.add("Torso", tuft("enamel" if i % 2 else "enamel2", p, (sn(a) * 0.12, -1, -cs(a) * 0.12 + 0.10), L, 0.62, 0.0, up=(sn(a), 0, -cs(a)), thick=0.22))
    for i, (p, d) in enumerate(skin(m, "Torso", 16, lambda p, d: 0.8 - abs(d[1]), 3, 0.42)):
        q = 0.16 if i % 3 == 0 else 0.10
        R = basis(d)
        m.add("Torso", plate("trim", [(math.cos(t * math.pi / 4) * (q if t % 2 == 0 else q * 0.36), math.sin(t * math.pi / 4) * (q if t % 2 == 0 else q * 0.36)) for t in range(8)], p + d * 0.02, R @ A((1, 0, 0)), R @ A((0, 0, 1)), 0.02, 0.0, box=0), gear=True)
    # shoulders like two small domes, slit open to the sky
    for s in (1, -1):
        p = o + A((s * 0.98, 0.32, 0.06))
        m.add("Torso", lathe("brass", [(-0.06, 0.50), (0.06, 0.54), (0.10, 0.48), (0.30, 0.42), (0.46, 0.24), (0.52, 0.05)], n=11, at=p, R=rotm("z", -s * 16), box=0.8) + limb("glow", [p + A((s * 0.02, 0.12, -0.50)), p + A((s * 0.08, 0.36, -0.34)), p + A((s * 0.13, 0.53, -0.02))], [0.05, 0.06, 0.03], n=4, sq=0, box=0) + ring("trim", p + A((0, 0.02, 0)), 0.54, 0.05, n=12, axis=(s * 0.28, 1, 0), box=0), gear=True)
    # the head: a collar of gears and a brass telescope as long as its body, looking at you
    n0 = o + A((0, 0.62, -0.02))
    m.joint("Head", "Torso", n0)
    h = n0 + A((0, 0.55, -0.10))
    m.F.update(headc=h, headr=0.5, chest=o)
    m.add("Torso", cog("brass", n0 + A((0, -0.05, 0.05)), 0.72, 14, 0.10, (0, 1, 0)) + cog("brass2", n0 + A((0, 0.06, 0.05)), 0.52, 11, 0.10, (0, 1, 0)), gear=True)
    m.add("Head", limb("brass2", [n0 - A((0, 0.05, 0)), h], [0.20, 0.17], n=8, box=0.3) + blob("brass", h, 0.36, seg=(5, 9), box=0.5))
    R = rotm("x", -97)
    T = lathe("brass2", [(-0.95, 0.10), (-0.90, 0.20), (-0.62, 0.20), (-0.58, 0.28)], n=11, R=R, at=h + A((0, 0.14, 0)), box=0.5) + lathe("brass", [(-0.60, 0.28), (0.35, 0.33), (0.38, 0.40), (0.52, 0.40), (0.55, 0.36), (1.35, 0.44), (1.40, 0.54), (1.62, 0.58), (1.66, 0.48)], n=13, R=R, at=h + A((0, 0.14, 0)), box=1.2) + lathe("trim", [(1.38, 0.55), (1.63, 0.60)], n=13, R=R, at=h + A((0, 0.14, 0)), box=0)
    T = T + lathe("ice", [(1.50, 0.47), (1.60, 0.40), (1.68, 0.22), (1.71, 0.02)], n=12, R=R, at=h + A((0, 0.14, 0)), box=0.2) + lathe("dark", [(1.690, 0.20), (1.725, 0.16)], n=9, R=R, at=h + A((0, 0.14, 0)), box=0)
    T = T + limb("brass2", [h + A((0.34, 0.50, 0.35)), h + A((0.34, 0.60, -0.85))], [0.08, 0.11], n=7, box=0.4) + blob("glow", h + A((0.34, 0.61, -0.92)), (0.09, 0.09, 0.05), seg=(4, 6), box=0) + join([ring("trim", h + A((0, 0.14, 0)) + R @ A((0, y, 0)), q, 0.03, n=12, axis=tuple(R @ A((0, 1, 0))), box=0) for y, q in ((-0.3, 0.31), (0.75, 0.40), (1.1, 0.43))])
    m.add("Head", T)
    for s in (1, -1):
        m.add("Head", cog("trim", h + A((s * 0.40, 0.08, 0.02)), 0.24, 9, 0.07, (1, 0, 0)), gear=True)
    # sleeves, long brass fingers; a lens as wide as a cartwheel in one hand, the log of the stars in the other
    s0 = o + A((1.05, 0.12, 0.05))
    m.jpair("Arm", "Torso", s0)
    w = A((1.62, o[1] - 0.72, -0.52))
    m.pair("Arm", limb("enamel", [s0, lerp(s0, w, 0.5) + A((0.10, 0.06, 0.12)), w], [0.22, 0.25, 0.38], n=8, mid=1, cap=(0.4, 0.0)) + ring("trim", w, 0.37, 0.04, n=10, axis=tuple(unit(w - s0)), box=0) + join([limb("brass", [w + A((0.08 * (i - 1.5), -0.02, -0.02)), w + A((0.11 * (i - 1.5), -0.36, -0.14)), w + A((0.10 * (i - 1.5), -0.62, -0.02))], [0.055, 0.05, 0.02], n=5, box=0.1) for i in range(4)]))
    g = w + A((0, -0.40, -0.12))
    m.F.update(sh=s0, el=lerp(s0, w, 0.5), wr=w, hand=g, grip=g, armJ="Arm", handJ="Arm", armw=0.4)
    m.clear["glassw"] = 0.35
    m.slots["glassw"] = (196, 230, 252)
    c = A((0, 2.05, 0))
    L = limb("brass2", [(0, -0.75, 0), (0, 1.0, 0)], [0.075, 0.10], n=7, box=0.5) + ring("brass", c, 1.05, 0.12, n=22, axis=(0, 0, 1), box=1.0) + ring("trim", c + A((0, 0, -0.08)), 1.05, 0.05, n=22, axis=(0, 0, 1), box=0) + join([blob("trim", c + A((sn(a) * 1.16, cs(a) * 1.16, 0)), 0.10, seg=(3, 6), box=0) for a in range(0, 360, 45)])
    G_ = lathe("glassw", [(-0.10, 0.10), (-0.05, 0.75), (0, 0.98), (0.05, 0.75), (0.10, 0.10)], n=16, R=rotm("x", 90), at=c, box=1.0)
    hold(m, L, tilt=20, out=16)
    hold(m, G_, tilt=20, out=16)
    b = g * A((-1, 1, 1)) + A((0.05, 0.05, -0.25))
    m.add("ArmL", (block("enamel2", (0, 0, 0), (1.05, 0.08, 1.30), 0.02, box=0.6) + block("paper", (0, 0.09, 0), (0.94, 0.10, 1.18), 0.01, box=0) + join([limb("trim", [(-0.30 + 0.2 * i, 0.15, -0.40 + 0.25 * (i * 7 % 4)), (-0.10 + 0.2 * i, 0.15, -0.40 + 0.25 * ((i + 1) * 7 % 4))], 0.02, n=3, box=0) for i in range(3)])).turn(rotm("x", 34)).move(*b), gear=True)
    # the rings behind it, and the small worlds it sends round you
    r0 = o + A((0, 0.75, 0.62))
    for i, (r, ax, t) in enumerate(((1.72, (0.12, 0.25, 1), 0.085), (1.36, (-0.45, 0.10, 1), 0.070))):
        J = "Tumble%d" % (i + 1)
        m.joint(J, "Torso", r0)
        m.add(J, ring("brass" if i == 0 else "brass2", r0, r, t, n=22, w=t * 2.0, axis=ax, box=0.7, m=4), gear=True)
        B_ = basis(unit(A(ax)))
        for q in range(12):
            a = 30 * q
            m.add(J, (spike("trim", r0 + B_ @ A((sn(a) * r, 0, cs(a) * r)), r0 + B_ @ A((sn(a) * (r + (0.42 if q % 3 == 0 else 0.2)), 0, cs(a) * (r + (0.42 if q % 3 == 0 else 0.2)))), 0.07, n=4, box=0) if i == 0 else blob("trim", r0 + B_ @ A((sn(a) * r, 0, cs(a) * r)), 0.075, seg=(3, 5), box=0)), gear=True)
    m.add("Torso", limb("brass2", [o + A((0, 0.35, 0.35)), r0], [0.12, 0.16], n=7, box=0.3) + blob("glow", r0, 0.20, seg=(4, 8), box=0.1), gear=True)
    for i, (r, sl, rg) in enumerate(((0.30, "sea", False), (0.40, "rust", True), (0.24, "sand", False), (0.33, "leaf", True))):
        q = o + A((0, -0.35 + 0.45 * (i % 2), 0))
        J = "Orb%d" % (i + 1)
        m.joint(J, "Torso", q)
        a = 90 * i + 40
        m.add(J, planet(q + A((sn(a) * 2.45, 0, cs(a) * 2.45)), r, sl, rg), gear=True)
    # (hurt: the dome is open and it leans in: the lens is an eye, the rings burn)
    e = h + A((0, 0.14, 0)) + R @ A((0, 1.72, 0))
    m.add("Head", blob("glow", e, (0.50, 0.50, 0.24), seg=(5, 11), box=0.3) + blob("dark", e + A((0, 0, -0.20)), (0.12, 0.34, 0.08), seg=(4, 7), box=0) + join([limb("glow", [e + A((sn(a) * 0.62, cs(a) * 0.62, 0.12)), e + A((sn(a) * (1.35 if i % 2 else 1.0), cs(a) * (1.35 if i % 2 else 1.0), 0.02))], [0.08, 0.015], n=4, sq=0, box=0.2) for i, a in enumerate(range(0, 360, 30))]), phase=2, gear=True)
    m.add("Torso", join([gem("glow", r0 + A((sn(a) * (2.25 + 0.35 * (i % 2)), cs(a) * (2.25 + 0.35 * (i % 2)), 0.1)), 0.20 + 0.06 * (i % 2), 0.75 + 0.25 * (i % 2), n=4, R=rotm("z", -a), box=0.3) for i, a in enumerate(range(-100, 101, 25))]), phase=2, gear=True)
    cracks(m, "Torso", "glow", 6, 1.2, 0.08, FRONT, 5, apart=0.5)
    return m


@design("mid_observatory")
def _(k):
    """the Lens Grinder: a wheel for one hand, and on the other the only lens it has ever made"""
    m, c, h = base3(k, glassman, y=2.6, ice=(150, 186, 224), rune=(214, 236, 255), trim=(230, 188, 104), brass=(204, 154, 78), brass2=(134, 96, 56), glow=(180, 226, 255), spark=(255, 214, 130), stone=(150, 146, 150), dark=(26, 30, 44), leather=(98, 66, 48), white=(244, 248, 255))
    m.glow |= {"spark"}
    m.clear["glassw"] = 0.32
    m.slots["glassw"] = (190, 226, 250)
    # its head: a stack of loupes on a stalk
    H = lathe("brass", [(-0.38, 0.30), (-0.30, 0.44), (0.16, 0.44), (0.24, 0.32), (0.46, 0.30), (0.50, 0.40), (0.66, 0.40), (0.72, 0.30)], n=12, R=rotm("x", -90), at=h + A((0, 0.10, 0.05)), box=0.9) + lathe("glow", [(0.66, 0.31), (0.74, 0.24), (0.78, 0.04)], n=10, R=rotm("x", -90), at=h + A((0, 0.10, 0.05)), box=0.1)
    for s, q in ((1, 0.24), (-1, 0.30)):
        a = h + A((s * 0.42, 0.42, -0.30))
        H = H + limb("brass2", [h + A((s * 0.38, 0.12, 0.0)), a, a + A((s * 0.10, 0.22, -0.30))], 0.04, n=5, box=0.1) + ring("trim", a + A((s * 0.12, 0.22 + q, -0.34)), q, 0.045, n=12, axis=(0, 0, 1), box=0.3) + lathe("rune", [(-0.02, q * 0.9), (0.02, q * 0.9)], n=11, R=rotm("x", -90), at=a + A((s * 0.12, 0.22 + q, -0.34)), box=0)
    m.add("Torso", H, gear=True)
    # an apron of brass scales, a belt of tools, cones of finished glass on its shoulders
    m.add("Torso", plate("brass", [(-0.52, 0.45), (0.52, 0.45), (0.62, -0.10), (0.40, -0.85), (0, -1.15), (-0.40, -0.85), (-0.62, -0.10)], c + A((0, 0.05, -0.45)), (1, 0, 0), unit(A((0, 1, 0.12))), 0.05, 0.05, edge="trim", box=0.7) + join([gem("glow", c + A((x, -0.10, -0.52)), 0.10, 0.20, n=6, box=0) for x in (-0.28, 0.28)]) + limb("leather", [c + A((-0.62, 0.62, -0.32)), c + A((0.55, -0.25, -0.50))], (0.08, 0.03), n=4, sq=0.2, box=0), gear=True)
    for s in (1, -1):
        p = c + A((s * 0.98, 0.72, 0.05))
        m.add("Torso", lathe("ice", [(0, 0.40), (0.14, 0.44), (0.22, 0.30), (0.62, 0.20), (0.95, 0.03)], n=8, R=rotm("z", -s * 28), at=p, box=0.7) + ring("trim", p + A((s * 0.04, 0.08, 0)), 0.43, 0.05, n=9, axis=(s * 0.5, 1, 0), box=0), gear=True)
    # the grindstone on the right arm, throwing sparks; it turns
    g = A(m.F["grip"])
    w = g + A((0.12, -0.55, -0.45))
    m.add("ArmR", limb("brass2", [g + A((0, 0.25, 0.05)), g + A((-0.14, -0.10, -0.10)), w + A((-0.26, 0, 0))], [0.14, 0.14, 0.11], n=6, box=0.5) + limb("brass2", [w + A((-0.32, 0, 0)), w + A((0.34, 0, 0))], 0.10, n=7, box=0.2), gear=True)
    m.joint("Whirl1", "ArmR", w)
    m.add("Whirl1", lathe("stone", [(-0.17, 0.95), (-0.13, 1.02), (0.13, 1.02), (0.17, 0.95)], n=16, R=rotm("z", 90), at=w, box=1.0) + lathe("brass", [(-0.21, 0.34), (0.21, 0.34)], n=9, R=rotm("z", 90), at=w, box=0) + join([block("brass2", w + A((s * 0.18, sn(a) * 0.62, cs(a) * 0.62)), (0.05, 0.16, 0.16), 0.02, box=0) for a in range(0, 360, 60) for s in (1, -1)]), gear=True)
    m.add("ArmR", join([limb("spark", [w + A((0, -0.55, -0.85)), w + A((0.10 * (i - 2), -0.55 + 0.20 * i, -1.45 - 0.12 * (i % 2)))], [0.05, 0.01], n=4, sq=0, box=0) for i in range(5)]), gear=True)
    # the lens: a shield it can see you through
    q = g * A((-1, 1, 1)) + A((-0.15, 0.05, -0.55))
    R = euler(y=-8, x=-4)
    m.add("ArmL", (ring("brass", (0, 0, 0), 1.18, 0.13, n=22, axis=(0, 0, 1), box=1.0) + ring("trim", (0, 0, -0.09), 1.16, 0.05, n=22, axis=(0, 0, 1), box=0) + join([blob("trim", (sn(a) * 1.28, cs(a) * 1.28, 0), 0.11, seg=(3, 6), box=0) for a in range(0, 360, 40)]) + limb("brass2", [(0, 0, 0.42), (0.55, 0.55, 0.2), (0.85, 0.8, 0.05)], 0.07, n=5, box=0.1) + limb("brass2", [(0, 0, 0.42), (-0.55, -0.55, 0.2), (-0.85, -0.8, 0.05)], 0.07, n=5, box=0)).turn(R).move(*q), gear=True)
    m.add("ArmL", lathe("glassw", [(-0.18, 0.12), (-0.08, 0.85), (0, 1.10), (0.08, 0.85), (0.18, 0.12)], n=18, R=R @ rotm("x", 90), at=q, box=1.0), gear=True)
    # (hurt: the lens has caught the light)
    m.add("ArmL", blob("glow", q + R @ A((0, 0, -0.12)), (0.62, 0.62, 0.14), seg=(4, 11), box=0.1) + join([limb("glow", [q + R @ A((sn(a) * 0.65, cs(a) * 0.65, -0.12)), q + R @ A((sn(a) * (1.95 if i % 2 else 1.6), cs(a) * (1.95 if i % 2 else 1.6), -0.10))], [0.10, 0.015], n=4, sq=0, box=0.2) for i, a in enumerate(range(0, 360, 36))]), phase=2, gear=True)
    erupt(m, "Torso", "glow", 7, 1.1, 0.26, "crystal", BACK, 3)
    cracks(m, "Torso", "glow", 5, 1.0, 0.08, FRONT, 5, apart=0.45)
    return m


def base3(k, fn, **o):
    m, c, h = fn(dict(k, id=k["boss"]["kind"]), **o)
    m.id, m.kind = k["id"], k
    # (its own glass face comes off: another goes on)
    lo = h - A((0.45, 0.40, 0.45))
    hi = h + A((0.45, 0.60, 0.45))
    m.pieces = [p for p in m.pieces if not (p[0] == "Torso" and np.all(A(p[1].bounds()[0]) >= lo) and np.all(A(p[1].bounds()[1]) <= hi))]
    return m, c, h


# ── the glass of hours ───────────────────────────────────────────────────────
@design("tb_hourglass")
def _(k):
    """the One Who Turns It: its body is the glass, and the sand is nearly through"""
    m = mk.new(dict(k, id=k["boss"]["kind"]), stone=(176, 142, 96), stone2=(128, 98, 68), brass=(214, 160, 80), brass2=(146, 104, 58), trim=(248, 214, 128), sand=(240, 200, 122), glow=(255, 224, 140), glassw=(196, 226, 230), dark=(50, 36, 32), rune=(255, 232, 170), white=(250, 240, 214))
    m.id, m.kind = k["id"], k
    F = m.F
    m.clear["glassw"] = 0.6
    leg = 1.75
    hip = A((0, leg + 0.30, 0))
    m.joint("Torso", None, hip)
    # hips of stone, the lower plate; four posts; the upper plate it carries its shoulders on
    y0, y1 = hip[1] + 0.55, hip[1] + 3.55
    ym = (y0 + y1) / 2
    m.add("Torso", hull("stone", [hip + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.80, -0.35, -0.55), (0.80, -0.35, 0.55), (1.20, 0.35, -0.80), (1.20, 0.35, 0.80), (0.30, -0.65, 0))], box=1.0))
    m.add("Torso", lathe("brass", [(y0 - 0.28, 1.12), (y0 - 0.20, 1.36), (y0 - 0.02, 1.36), (y0 + 0.06, 1.12)], n=16, box=1.0) + lathe("brass", [(y1 - 0.06, 1.20), (y1 + 0.02, 1.62), (y1 + 0.26, 1.62), (y1 + 0.36, 1.30)], n=16, box=1.0) + ring("trim", (0, y0 - 0.11, 0), 1.37, 0.06, n=16, box=0) + ring("trim", (0, y1 + 0.14, 0), 1.63, 0.07, n=16, box=0))
    prof = [(y0, 0.95), (y0 + 0.45, 1.14), (y0 + 0.90, 0.95), (ym - 0.12, 0.26), (ym + 0.12, 0.26), (y1 - 0.90, 1.05), (y1 - 0.42, 1.26), (y1 - 0.02, 1.05)]
    m.add("Torso", lathe("glassw", prof, n=14, box=1.6))
    m.add("Torso", lathe("sand", [(y0 + 0.02, 0.86), (y0 + 0.40, 1.02), (y0 + 0.62, 0.78), (y0 + 1.02, 0.06)], n=11, box=0.8) + limb("sand", [(0, ym + 0.35, 0), (0, y0 + 0.95, 0)], [0.10, 0.06], n=6, box=0.3) + lathe("sand", [(ym + 0.10, 0.14), (y1 - 1.05, 0.80), (y1 - 0.92, 0.88), (y1 - 1.10, 0.05)], n=11, box=0.6))
    for a in (45, 135, 225, 315):
        P = [A((sn(a) * 1.22, y0 - 0.1, -cs(a) * 1.22)), A((sn(a) * 1.36, ym, -cs(a) * 1.36)), A((sn(a) * 1.42, y1 + 0.1, -cs(a) * 1.42))]
        m.add("Torso", limb("brass2", P, [0.13, 0.11, 0.14], n=7, box=0.7) + blob("trim", P[1], 0.21, seg=(5, 7), box=0.2) + join([ring("trim", lerp(P[0], P[1], t), 0.15, 0.04, n=7, box=0) for t in (0.35, 0.65)]))
    m.add("Torso", band("brass", (0, ym, 0), 0.32, 0.32, 0.30, 0.08, n=10, sq=0, box=0.2) + gem("glow", (0, ym, -0.42), 0.20, 0.34, n=6, box=0.1))
    # shoulders like two blocks off a pyramid
    sh = A((1.95, y1 + 0.10, 0))
    for s in (1, -1):
        m.add("Torso", hull("stone", [A((s * x, y1 + y, z)) for x, y, z in ((0.95, 0.20, -0.75), (0.95, 0.20, 0.75), (2.55, 0.05, -0.95), (2.55, 0.05, 0.95), (2.35, 0.85, -0.70), (2.35, 0.85, 0.70), (1.15, 0.98, -0.55), (1.15, 0.98, 0.55))], box=1.0) + block("trim", (s * 1.72, y1 + 0.92, 0), (0.95, 0.10, 0.95), 0.03, rotm("z", -s * 6), box=0) + plate("rune", [(-0.20, 0.30), (0.20, 0.30), (0.03, 0), (0.20, -0.30), (-0.20, -0.30), (-0.03, 0)], (s * 1.80, y1 + 0.46, -0.92), (1, 0, 0), UP, 0.04, 0.0, box=0), gear=True)
    # a small hooded head low between them: the face is a sundial, and the hand throws its shadow at you
    n0 = A((0, y1 + 0.35, -0.15))
    m.joint("Head", "Torso", n0)
    h = n0 + A((0, 0.68, -0.30))
    F.update(chest=A((0, ym, 0)), headc=h, headr=0.62, hip=hip)
    m.add("Head", limb("stone2", [n0 - A((0, 0.1, 0)), h + A((0, -0.2, 0.2))], [0.42, 0.40], n=8, box=0.3) + hull("stone", [h + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.58, -0.52, 0.62), (0.80, -0.15, 0.10), (0.72, 0.45, 0.05), (0.42, 0.95, 0.42), (0.50, 0.35, 0.72), (0.12, 1.25, 0.30))], box=0.9) + lathe("brass", [(0, 0.76), (0.12, 0.80), (0.20, 0.70)], n=16, R=rotm("x", -84), at=h + A((0, 0.08, 0.0)), box=0.8) + lathe("white", [(0.17, 0.70), (0.22, 0.67)], n=16, R=rotm("x", -84), at=h + A((0, 0.08, 0.0)), box=0))
    f = h + A((0, 0.08, -0.24))
    R = rotm("x", 6)
    for i in range(12):
        a = 30 * i
        m.add("Head", limb("dark", [f + R @ A((sn(a) * 0.48, cs(a) * 0.48, 0)), f + R @ A((sn(a) * 0.62, cs(a) * 0.62, 0))], 0.045 if i % 3 == 0 else 0.022, n=4, sq=0, box=0))
    m.add("Head", both_(lambda s: slit("dark", f + A((s * 0.24, 0.10, -0.02)), 0.34, 0.15, s * 16, -0.03) + slit("glow", f + A((s * 0.24, 0.10, -0.06)), 0.24, 0.08, s * 16, -0.02)) + hull("brass", [f + R @ A(p) for p in ((-0.03, 0.42, 0), (0.03, 0.42, 0), (-0.03, -0.42, 0), (0.03, -0.42, 0), (0, 0.10, -0.62))], box=0.3))
    # arms of cut stone, and hands big enough to pick the whole place up
    m.jpair("Arm", "Torso", sh)
    e, w = sh + A((0.62, -1.45, 0.05)), sh + A((0.62, -2.80, -0.35))
    m.pair("Arm", limb("stone2", [sh, e], [0.42, 0.36], n=7, sq=0.4) + rock("stone", lerp(sh, e, 0.45) + A((0.08, 0, 0)), (0.55, 0.62, 0.60), 3, 2.8, 0.10) + ring("trim", lerp(sh, e, 0.86), 0.44, 0.08, n=9, axis=tuple(unit(e - sh)), box=0))
    m.jpair("Fore", "Arm*", e)
    m.pair("Fore", hull("stone", [e + A(p) for p in ((-0.40, 0.10, -0.42), (0.42, 0.10, -0.42), (-0.40, 0.10, 0.42), (0.42, 0.10, 0.42), (-0.62, -1.10, -0.95), (0.66, -1.10, -0.95), (-0.62, -1.10, 0.28), (0.66, -1.10, 0.28))]) + band("brass", lerp(e, w, 0.62), 0.66, 0.66, 0.26, 0.06, n=8, sq=0.6, R=rotm("x", 14), box=0) + block("stone2", w + A((0, -0.18, -0.12)), (1.20, 0.62, 1.05), 0.16, box=0.9))
    for i in range(4):
        x = -0.45 + 0.30 * i
        m.pair("Fore", limb("stone", [w + A((x, -0.36, -0.52)), w + A((x * 1.12, -0.86, -0.66)), w + A((x * 1.05, -1.20, -0.36))], [0.17, 0.16, 0.10], n=5, sq=0.4, box=0.2))
    m.pair("Fore", limb("stone", [w + A((-0.58, -0.20, -0.30)), w + A((-0.84, -0.62, -0.50)), w + A((-0.62, -0.95, -0.52))], [0.19, 0.17, 0.10], n=5, sq=0.4, box=0.2))
    F.update(sh=sh, el=e, wr=w, hand=w + A((0, -0.6, -0.4)), grip=w + A((0, -0.7, -0.4)), armJ="Fore", handJ="Fore", armw=0.8)
    # legs: two short stepped pillars
    hp, kn = A((0.78, leg + 0.10, 0)), A((0.86, leg * 0.52, -0.05))
    m.jpair("Leg", None, hp)
    m.pair("Leg", limb("stone2", [hp + A((0, 0.15, 0)), kn], [(0.56, 0.60), (0.46, 0.50)], n=7, sq=0.5))
    m.jpair("Shin", "Leg*", kn)
    m.pair("Shin", hull("stone", [A((0.88 + x, y, z)) for x, y, z in ((-0.44, kn[1] + 0.12, -0.46), (0.46, kn[1] + 0.12, -0.46), (-0.44, kn[1] + 0.12, 0.46), (0.46, kn[1] + 0.12, 0.46), (-0.62, 0.0, -0.85), (0.70, 0.0, -0.85), (-0.62, 0.0, 0.66), (0.70, 0.0, 0.66))]) + band("brass", (0.90, kn[1] - 0.12, 0), 0.52, 0.54, 0.18, 0.06, n=8, sq=0.6, box=0) + join([block("stone2", (0.52 + 0.38 * i, 0.12, -0.92), (0.34, 0.26, 0.34), 0.06, box=0) for i in range(3)]))
    # a cloth of sand-coloured linen front and back, the kind a king is wrapped in
    for s in (1, -1):
        m.add("Torso", plate("white", [(-0.45, 0), (0.45, 0), (0.36, -1.45), (0, -1.70), (-0.36, -1.45)], (0, hip[1] + 0.30, -s * 0.86), (s, 0, 0), UP, 0.05, 0.04, edge="trim", box=0.4), gear=True)
    # (hurt: it has turned it over. The glass is cracked, and the last of the sand is on fire)
    for i in range(6):
        a = 60 * i + 10
        P = [A((sn(a) * 1.28, y1 - 0.45, -cs(a) * 1.28)), A((sn(a + 14) * 1.18, y1 - 0.85, -cs(a + 14) * 1.18)), A((sn(a - 6) * 0.70, ym + 0.55, -cs(a - 6) * 0.70)), A((sn(a + 10) * 0.34, ym + 0.05, -cs(a + 10) * 0.34))]
        m.add("Torso", limb("glow", P, [0.03, 0.09, 0.08, 0.03], n=4, sq=0, box=0), phase=2, gear=True)
    m.add("Torso", lathe("glow", [(y0 + 0.05, 0.90), (y0 + 0.42, 1.06), (y0 + 0.75, 0.82), (y0 + 1.15, 0.06)], n=11, box=0.2) + join([X.fire((sn(a) * 1.75, y1 + 0.75, cs(a) * 0.65 + 0.2), 1.5 + 0.4 * (i % 2), 0.45, 4, slot="glow", core="white") for i, a in enumerate((60, 100, 140, 220, 260, 300))]), phase=2, gear=True)
    for q in "RL":
        cracks(m, "Fore" + q, "glow", 4, 1.0, 0.10, lambda p, d: -d[2] + abs(d[0]) * 0.6, 4, apart=0.4)
        cracks(m, "Shin" + q, "glow", 2, 0.8, 0.09, FRONT, 4, apart=0.3)
    return m


@design("mid_hourglass")
def _(k):
    """Half Past: one half of it has been in here an hour, the other half a thousand years"""
    m = mk.new(dict(k, id=k["boss"]["kind"]), metal=(226, 178, 92), metal2=(158, 114, 62), old=(150, 138, 118), old2=(102, 94, 84), trim=(250, 222, 142), face=(248, 240, 216), dark=(40, 30, 32), glow=(255, 226, 150), sand=(232, 196, 128), cloth=(60, 72, 118), rag=(140, 122, 96), bone=(228, 218, 192))
    m.id, m.kind = k["id"], k
    F = m.F
    leg = 1.80
    hip = A((0, leg + 0.25, 0))
    m.joint("Torso", None, hip)
    both2 = lambda j, fn, **o: (m.add(j[0], fn(1, "metal", "metal2"), **o), m.add(j[1], fn(-1, "old", "old2"), **o))  # noqa: E731
    # a narrow waist and a great round clock for a chest and head in one; his right half new, his left half worn
    ch = hip + A((0, 1.15, 0))
    m.add("Torso", limb("metal2", [hip - A((0, 0.1, 0)), hip + A((0, 0.55, 0))], [(0.62, 0.46), (0.44, 0.38)], n=8, sq=0.4))
    for s, a_, b_ in ((1, "metal", "metal2"), (-1, "old", "old2")):
        m.add("Torso", hull(a_, [ch + A((s * x, y, z)) for x, y, z in ((0.0, -0.65, -0.42), (0.0, -0.65, 0.42), (0.58, -0.62, -0.32), (0.58, -0.62, 0.32), (1.28, 0.35, -0.42), (1.28, 0.35, 0.42), (0.95, 0.72, -0.30), (0.95, 0.72, 0.36), (0.0, 0.78, -0.40), (0.0, 0.78, 0.45), (0.0, 0.10, -0.62), (0.60, 0.15, -0.58))], box=1.0))
        m.add("Torso", hull(b_, [ch + A((s * 1.32, 0.52, 0)) + A((s * x, y, z)) for x, y, z in ((-0.42, -0.10, -0.52), (-0.42, -0.10, 0.52), (0.45, -0.25, -0.42), (0.45, -0.25, 0.42), (0.28, 0.40, -0.30), (0.28, 0.40, 0.30), (-0.35, 0.48, 0))], box=0.7), gear=True)
    # the clock, at half past
    n0 = ch + A((0, 0.72, 0))
    m.joint("Head", "Torso", n0)
    h = n0 + A((0, 1.12, -0.05))
    F.update(chest=ch, headc=h, headr=0.62, hip=hip)
    q = 1.02
    R = rotm("x", -90)
    half = lambda s, r: [(0, r)] + [(s * sn(a) * r, cs(a) * r) for a in range(15, 180, 15)] + [(0, -r)]  # noqa: E731
    for s, sl in ((1, "metal"), (-1, "old")):
        m.add("Head", plate(sl, half(s, q * 1.12), h, (1, 0, 0), UP, 0.26, 0.10, box=1.2))
        m.add("Head", plate("face" if s > 0 else "bone", half(s, q * 0.92), h + A((0, 0, -0.27)), (1, 0, 0), UP, 0.04, 0.02, box=0))
        m.add("Head", limb("trim" if s > 0 else "old2", [h + A((s * sn(a) * q * 1.08, cs(a) * q * 1.08, -0.24)) for a in range(0, 181, 18)], 0.085, n=5, box=0), gear=True)
        for i in range(1 if s > 0 else 0, 6 if s > 0 else 7):
            a = s * 30 * i
            if s < 0 and i in (2, 5):
                continue  # (some of the old half's hours have dropped off)
            m.add("Head", limb("dark", [h + A((sn(a) * 0.72, cs(a) * 0.72, -0.32)), h + A((sn(a) * 0.86, cs(a) * 0.86, -0.32))], 0.055 if i % 3 == 0 else 0.032, n=4, sq=0, box=0))
    m.add("Head", limb("metal2", [n0 - A((0, 0.1, 0)), h - A((0, 0.9, 0))], [0.26, 0.30], n=8, box=0.3) + both_(lambda s: slit("dark", h + A((s * 0.36, 0.22, -0.31)), 0.36, 0.14, s * 14, -0.02) + slit("glow", h + A((s * 0.36, 0.22, -0.34)), 0.24, 0.07, s * 14, -0.01)))
    z = h[2] - 0.40
    m.add("Head", plate("dark", [(-0.07, 0.18), (0.07, 0.18), (0.10, -0.45), (0, -0.82), (-0.10, -0.45)], (0, h[1], z), (1, 0, 0), UP, 0.03, 0.02, box=0.1) + plate("dark", [(-0.09, 0.14), (0.09, 0.14), (0.13, -0.28), (0, -0.55), (-0.13, -0.28)], (0, h[1], z - 0.06), (cs(15), sn(15), 0), (-sn(15), cs(15), 0), 0.03, 0.02, box=0) + blob("trim", (0, h[1], z - 0.10), 0.10, seg=(3, 7), box=0), gear=True)
    # two alarm bells on top and the hammer between them
    for s, sl in ((1, "metal"), (-1, "old")):
        p = h + A((s * 0.72, 1.12, 0))
        m.add("Head", lathe(sl, [(0, 0.46), (0.10, 0.44), (0.32, 0.30), (0.42, 0.08)], n=11, R=rotm("z", -s * 32), at=p, box=0.7) + limb("dark", [p - A((s * 0.10, 0.18, 0)), p], 0.06, n=5, box=0), gear=True)
    m.joint("Sway1", "Head", h + A((0, 1.02, 0)))
    m.add("Sway1", limb("dark", [h + A((0, 1.02, 0)), h + A((0, 1.52, 0))], 0.05, n=5, box=0.1) + blob("trim", h + A((0, 1.60, 0)), (0.20, 0.12, 0.12), seg=(4, 7), box=0.2), gear=True)
    # arms; the minute hand for a sword, the old arm holds what is left of a shield
    s0 = ch + A((1.42, 0.42, 0))
    m.jpair("Arm", "Torso", s0)
    e, w = s0 + A((0.20, -1.0, 0.05)), s0 + A((0.18, -1.90, -0.25))
    both2(("ArmR", "ArmL"), lambda s, a_, b_: limb(b_, [s0 * A((s, 1, 1)), e * A((s, 1, 1))], [0.27, 0.23], n=7, sq=0.3) + blob(a_, e * A((s, 1, 1)), 0.29, seg=(4, 7), box=0.2))
    m.jpair("Fore", "Arm*", e)
    both2(("ForeR", "ForeL"), lambda s, a_, b_: limb(a_, [e * A((s, 1, 1)), lerp(e, w, 0.55) * A((s, 1, 1)), w * A((s, 1, 1))], [(0.24, 0.26), (0.38, 0.40), (0.32, 0.34)], n=7, sq=0.4) + block(b_, (w + A((0, -0.26, -0.03))) * A((s, 1, 1)), (0.48, 0.46, 0.56), 0.09, box=0.8))
    F.update(sh=s0, el=e, wr=w, hand=w + A((0, -0.28, 0)), grip=w + A((0, -0.28, -0.05)), armJ="Fore", handJ="Fore", armw=0.5, tw=1.0)
    S = plate("metal", [(-0.12, 0), (0.12, 0), (0.17, 1.35), (0.42, 1.60), (0.20, 2.10), (0.10, 3.30), (0, 3.80), (-0.10, 3.30), (-0.20, 2.10), (-0.42, 1.60), (-0.17, 1.35)], (0, 0.35, 0), (1, 0, 0), UP, 0.07, 0.05, edge="trim", edge_w=0.05, box=1.0) + ring("trim", (0, 0.28, 0), 0.24, 0.07, n=10, axis=(0, 0, 1), box=0.2) + limb("dark", [(0, -0.45, 0), (0, 0.25, 0)], 0.075, n=6, box=0.3) + gem("glow", (0, 1.62, -0.08), 0.13, 0.30, n=4, box=0)
    hold(m, S, tilt=48)
    p = lerp(e, w, 0.7) * A((-1, 1, 1)) + A((-0.42, 0, -0.10))
    m.add("ForeL", plate("old", [(-0.75, 0.90), (-0.10, 1.05), (0.05, 0.55), (0.35, 0.75), (0.78, 0.30), (0.62, -0.45), (0.20, -0.70), (0.05, -1.25), (-0.40, -0.85), (-0.72, -0.20)], p, (0, 0, -1), UP, 0.09, 0.07, edge="old2", box=0.9) + join([cog("old2", p + A((-0.12, y, zz)), 0.26, 8, 0.05, (1, 0, 0)) for y, zz in ((0.45, 0.25), (-0.15, -0.10))]), gear=True)
    # half a cloak: blue where it is new, rags where it is not
    m.joint("Cape", "Torso", ch + A((0, 0.62, 0.48)))
    m.add("Cape", cloth("cloth", [ch + A((x, 0.62, 0.50)) for x in (0.0, 0.5, 1.0)], 2.9, 0.20, 0.05, out=(0, 0, 1), trim="trim", trim_h=0.14, rows=3, box=0.8) + cloth("rag", [ch + A((x, 0.62, 0.50)) for x in (-1.0, -0.5, 0.0)], 1.9, 0.20, 0.75, out=(0, 0, 1), rows=3, seed=4, box=0.6), gear=True)
    # legs
    hp, kn = A((0.52, leg + 0.05, 0)), A((0.58, leg * 0.53, -0.05))
    m.jpair("Leg", None, hp)
    both2(("LegR", "LegL"), lambda s, a_, b_: limb(b_, [(hp + A((0, 0.12, 0))) * A((s, 1, 1)), kn * A((s, 1, 1))], [(0.34, 0.38), (0.26, 0.29)], n=7, sq=0.4))
    m.jpair("Shin", "Leg*", kn)
    both2(("ShinR", "ShinL"), lambda s, a_, b_: limb(a_, [(kn + A((0, 0.08, 0))) * A((s, 1, 1)), A((s * 0.60, 0.52, 0.02)), A((s * 0.60, 0.20, 0))], [(0.27, 0.30), (0.40, 0.46), (0.34, 0.40)], n=7, sq=0.4) + block(b_, (s * 0.60, 0.14, -0.14), (0.66, 0.28, 1.05), 0.07, top=0.85, box=0.7) + blob(b_, (kn + A((0, 0.02, -0.24))) * A((s, 1, 1)), (0.24, 0.26, 0.16), seg=(4, 6), box=0))
    # (hurt: the hands run back; the old half is sand held up by light)
    m.add("Head", join([limb("glow", [h + A((sn(a) * q * 1.18, cs(a) * q * 1.18, 0)), h + A((sn(a) * q * (1.75 if i % 2 else 1.45), cs(a) * q * (1.75 if i % 2 else 1.45), 0.02))], [0.11, 0.02], n=4, sq=0, box=0.2) for i, a in enumerate(range(-135, 136, 22))]) + ring("glow", h + A((0, 0, -0.33)), q * 0.60, 0.045, n=18, axis=(0, 0, 1), box=0), phase=2, gear=True)
    for J in ("ArmL", "ForeL", "LegL", "ShinL"):
        cracks(m, J, "glow", 3, 0.8, 0.08, OUTW, 4, apart=0.3)
    m.add("Torso", join([X.fire(ch + A((-0.35 - 0.38 * i, 0.72, 0.15)), 1.3 + 0.35 * (i % 2), 0.36, 4, slot="glow", core="sand") for i in range(4)]), phase=2, gear=True)
    cracks(m, "Torso", "glow", 4, 1.0, 0.09, lambda p, d: -d[2] - p[0] * 0.8, 6, apart=0.4)
    return m
