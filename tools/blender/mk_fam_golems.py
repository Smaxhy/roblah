"""golems and walking stone"""
import math
import random
from mk_core import *  # noqa: F401,F403
from mk_core import A, G
import mk_gear as X
from mk_kinds import design, new


def golem_body(m, stone="stone", crack="glow", leg=1.85, legw=0.62, tw=1.55, th=2.6, td=0.98, arm=3.0, fist=0.78, sh=2.02, head=0.52, seed=1, jag=0.10, k=3.4, joints=None, forearm=0.60, eyes_="slit", core=True, hx=0.80, hy=0.0):
    """boulders held together by what glows in the seams. Torso, LegR/L, ArmR/L, Head"""
    F = m.F
    j2 = joints or crack
    hip = A((0, leg + 0.35, 0))
    m.joint("Torso", None, hip)
    ch = hip + A((0, th * 0.62, 0.02))
    # belly, then a great chest over it, and a yoke of rock
    m.add("Torso", rock(stone, hip + A((0, th * 0.12, 0.02)), (tw * 0.62, th * 0.20, td * 0.72), seed + 1, k, jag, seg=(5, 8), tone=0.88))
    m.add("Torso", blob(j2, hip + A((0, th * 0.30, 0.02)), (tw * 0.55, th * 0.08, td * 0.62), seg=(4, 8), k=3, box=0))
    m.add("Torso", rock(stone, ch, (tw, th * 0.34, td), seed + 2, k, jag, seg=(6, 10)))
    for s in (1, -1):
        m.add("Torso", rock(stone, ch + A((s * tw * 0.52, th * 0.22, 0.10)), (tw * 0.50, th * 0.20, td * 0.86), seed + 3 + s, k, jag, seg=(5, 8), tone=1.05, box=0.5))
        m.add("Torso", rock(stone, ch + A((s * tw * 0.42, -0.02, -td * 0.80)), (tw * 0.40, th * 0.19, td * 0.30), seed + 6 + s, 4, jag * 0.7, seg=(4, 7), tone=1.06, box=0.4))
    if core:
        c = ch + A((0, -th * 0.01, -td * 0.98))
        m.add("Torso", X.mark_ and gem(crack, c, 0.46, 0.70, 0.40, n=6, low=0.5))
        for a in (35, 145, 215, 325):
            d = A((math.cos(math.radians(a)), math.sin(math.radians(a)), 0.12))
            m.add("Torso", limb(crack, [c + d * 0.28, c + d * 0.62 + A((0.08, 0.03, 0)), c + d * 1.02], [0.065, 0.05, 0.02], n=4, box=0))
    # the head, sunk between the shoulders
    hd = ch + A((0, th * 0.36, -td * 0.42))
    m.joint("Head", "Torso", hd - A((0, 0.12, 0)))
    r = head
    hc = hd + A((0, r * 0.75, -0.12))
    g = rock(stone, hc, (r * 1.12, r * 0.95, r * 1.05), seed + 9, 3.6, jag * 0.8, seg=(5, 8))
    g = g + block(stone, hc + A((0, r * 0.34, -r * 0.90)), (r * 2.0, r * 0.42, r * 0.62), 0.1, euler(x=10), tone=1.08, box=0.2)
    g = g + block(stone, hc + A((0, -r * 0.62, -r * 0.62)), (r * 1.7, r * 0.62, r * 0.95), 0.12, euler(x=-6), tone=0.94, box=0.3)
    if eyes_ == "slit":
        g = g + block("dark", hc + A((0, -r * 0.04, -r * 0.92)), (r * 1.62, r * 0.40, r * 0.22), 0.03, box=0)
        g = g + eyes(hc + A((r * 0.40, -r * 0.03, -r * 1.02)), r * 0.62, r * 0.34, 10, socket=None)
    elif eyes_ == "one":
        g = g + eye(hc + A((0, -r * 0.02, -r * 0.95)), r * 0.95, r * 0.55, 0)
    m.add("Head", g)
    F.update(hip=hip, chest=ch, headc=hc, headr=r, crown=hc + A((0, r * 0.9, 0)), td=td, tw=tw, th=th, sh=A((sh, ch[1] + th * 0.12, 0)))
    # arms: a shoulder boulder, a glowing seam, a forearm wider than it, a fist
    s0 = A((sh, ch[1] + th * 0.14, 0))
    m.jpair("Arm", "Torso", s0 - A((0.15, 0, 0)))
    e = s0 + A((0.20, -arm * 0.36, 0.02))
    w = s0 + A((0.16, -arm * 0.72, -0.14))
    g = rock(stone, s0 + A((0.04, 0.02, 0)), (0.66, 0.62, 0.68), seed + 12, k, jag, seg=(5, 8), tone=1.04)
    g = g + limb(j2, [s0 + A((0.10, -0.4, 0)), e], [0.26, 0.24], n=6, box=0)
    g = g + rock(stone, lerp(s0, e, 0.62), (0.40, 0.42, 0.42), seed + 13, k, jag, seg=(4, 7), box=0.4, tone=0.94)
    m.pair("Arm", g)
    m.jpair("Fore", "Arm*", e)
    g = limb(stone, [e + A((0, 0.12, 0)), lerp(e, w, 0.45), w], [(forearm * 0.72, forearm * 0.76), (forearm, forearm * 1.04), (forearm * 0.82, forearm * 0.86)], n=7, sq=0.4, cap=(0.2, 0.1))
    fc = w + A((0, -fist * 0.62, -0.06))
    g = g + rock(stone, fc, (fist * 0.74, fist * 0.72, fist * 0.82), seed + 15, 4.2, jag * 0.8, seg=(5, 8), tone=0.96)
    for i in range(3):
        g = g + block(stone, fc + A((-fist * 0.10, -fist * 0.58, (i - 1) * fist * 0.50)), (fist * 1.0, fist * 0.46, fist * 0.42), 0.09, tone=1.02 - 0.05 * (i % 2), box=0)
    g = g + block(stone, fc + A((-fist * 0.62, -fist * 0.10, -fist * 0.50)), (fist * 0.42, fist * 0.78, fist * 0.42), 0.09, euler(z=-16), box=0)
    m.pair("Fore", g)
    F.update(armJ="Fore", handJ="Fore", shinJ="Shin", hand=fc, el=e, wr=w, grip=fc + A((0, -fist * 0.3, 0)), fist=fist, armw=forearm * 1.4)
    # legs: a thigh stone, the seam, a shin like a pillar on a flat foot
    hp = A((hx, leg, 0))
    m.jpair("Leg", None, hp)
    g = rock(stone, hp + A((0, -0.22, 0)), (legw * 0.90, 0.46, legw * 0.95), seed + 17, k, jag, seg=(4, 8), box=0.7)
    g = g + limb(j2, [hp + A((0.02, -0.5, 0)), A((hx + 0.04, leg * 0.42, 0))], [0.28, 0.26], n=6, box=0)
    m.pair("Leg", g)
    m.jpair("Shin", "Leg*", A((hx + 0.03, leg * 0.50, 0)))
    g = limb(stone, [A((hx + 0.03, leg * 0.60, 0.02)), A((hx + 0.05, leg * 0.30, 0.0)), A((hx + 0.06, 0.22, 0.0))], [(legw * 0.78, legw * 0.80), (legw * 0.92, legw * 0.96), (legw, legw * 1.05)], n=7, sq=0.4, cap=(0.25, 0))
    g = g + block(stone, (hx + 0.06, 0.18, -0.14), (legw * 2.1, 0.36, legw * 2.5), 0.12, top=0.86, tone=0.92, box=0.4)
    m.pair("Shin", g)
    return m


@design("stone_golem")
def stone_golem(k):
    m = new(k, stone=(134, 130, 122), moss=(98, 122, 62), glow=(255, 176, 70), eye=(255, 190, 80))
    golem_body(m)
    F = m.F
    rng = random.Random(3)
    ch, tw, td = F["chest"], F["tw"], F["td"]
    # moss over the shoulders and brow, in slabs that hang; a cairn of slabs on its back
    for x, y, z, r in ((0.95, 0.96, 0.05, 0.62), (-0.70, 1.02, 0.15, 0.70), (0.15, 0.80, 0.45, 0.50)):
        m.add("Torso", blob("moss", ch + A((x, y - 0.12, z)), (r, 0.20, r * 0.9), seg=(4, 8), k=2.6, jag=0.12, seed=int(x * 10) + 20, box=0), gear=True)
        for i in range(4):
            a = i * 1.7 + x
            m.add("Torso", spike("moss", ch + A((x + math.cos(a) * r * 0.8, y - 0.15, z + math.sin(a) * r * 0.8)), ch + A((x + math.cos(a) * r * 1.0, y - 0.55 - 0.15 * (i % 2), z + math.sin(a) * r * 1.0)), 0.13, n=4, box=0), gear=True)
    for i, (x, y, z, sx, sy, tilt) in enumerate(((-0.55, 1.25, 0.45, 0.55, 1.25, 12), (0.55, 1.10, 0.55, 0.46, 0.95, -14), (0.0, 1.0, 0.75, 0.50, 1.05, 3))):
        m.add("Torso", block("stone", ch + A((x, y, z)), (sx, sy, 0.34), 0.10, euler(x=22, z=tilt), top=0.62, tone=0.92 + 0.05 * i, box=0.4), gear=True)
        m.add("Torso", block("glow", ch + A((x, y + 0.08, z - 0.16)), (0.07, sy * 0.42, 0.06), 0.01, euler(x=22, z=tilt), box=0), gear=True)
    m.add("Head", blob("moss", F["headc"] + A((0.12, F["headr"] * 0.82, 0.05)), (0.48, 0.16, 0.44), seg=(4, 7), jag=0.12, seed=5, box=0), gear=True)
    sh = F["sh"]
    g = block("glow", F["el"] + A((0.06, -0.55, -0.58)), (0.09, 0.62, 0.08), 0.01, euler(z=10), box=0) + block("glow", F["el"] + A((0.26, -0.62, -0.55)), (0.09, 0.38, 0.08), 0.01, euler(z=-14), box=0)
    m.pair("Fore", g, gear=True)
    return m


# ── the other golems ─────────────────────────────────────────────────────────
def on(m, J, pts, slot="glow", w=0.07):
    """runes and cracks: strokes laid on a surface"""
    m.add(J, limb(slot, [A(p) for p in pts], [w] * len(pts), n=4, sq=0, box=0), gear=True)


@design("mud_golem")
def _(k):
    m = new(k, stone=(122, 94, 66), mud=(92, 68, 50), glow=(190, 226, 120), leaf=(118, 158, 70), wood=(120, 92, 62), cap=(196, 92, 66), stem=(232, 214, 180))
    golem_body(m, leg=1.25, legw=0.82, tw=1.75, th=2.9, td=1.35, arm=3.3, fist=0.72, sh=1.95, head=0.62, k=2.2, jag=0.05, joints="mud", forearm=0.74, eyes_=None, core=False, hx=0.92)
    F = m.F
    h, r, ch = F["headc"], F["headr"], F["chest"]
    m.add("Head", blob("dark", h + A((0, -r * 0.45, -r * 0.98)), (r * 0.55, r * 0.34, r * 0.25), seg=(4, 8), box=0) + eyes(h + A((r * 0.42, r * 0.18, -r * 1.0)), 0.34, 0.30, 0, socket="dark"))
    for i in range(9):  # (it runs: drips from the arms, the brow, the belly)
        a = i * 0.7
        p = ch + A((math.cos(a) * F["tw"] * 0.85, -0.7, math.sin(a) * F["td"] * 0.85))
        m.add("Torso", spike("mud", p, p - A((0, 0.65 + 0.3 * (i % 3), 0)), 0.22, n=5, box=0))
    g = G()
    for i in range(3):
        p = F["el"] + A((0.45 - 0.4 * i, -0.45, 0.2 * i - 0.2))
        g = g + spike("mud", p, p - A((0, 0.9 - 0.2 * i, 0)), 0.18, n=5, box=0)
    m.pair("Fore", g)
    # what the swamp left in it: reeds, a branch, a few toadstools
    for i in range(5):
        p = ch + A((-0.9 + 0.22 * i, 0.8, 0.45))
        m.add("Torso", tuft("leaf", p, (-0.4 + 0.2 * i, 1, 0.3), 1.3 + 0.3 * (i % 2), 0.13, 0.1), gear=True)
    m.add("Torso", limb("wood", [ch + A((0.7, 0.5, 0.5)), ch + A((1.1, 1.5, 0.8)), ch + A((1.0, 2.3, 0.7))], [0.17, 0.12, 0.04], n=6) + limb("wood", [ch + A((1.1, 1.5, 0.8)), ch + A((1.7, 2.0, 0.9))], [0.09, 0.03], n=5, box=0), gear=True)
    import mk_wear as W
    m.add("Torso", W.mushrooms(ch + A((-1.1, 0.55, -0.35)), 1.3, 3), gear=True)
    return m


@design("clay_golem")
def _(k):
    """thrown on a wheel: a great jar with arms, one eye, a word on its brow"""
    m = new(k, clay=(184, 116, 84), clay2=(214, 150, 108), glow=(255, 220, 150), rune=(255, 220, 150), dark=(70, 40, 34))
    leg = 1.35
    F = m.F
    hip = A((0, leg + 0.2, 0))
    m.joint("Torso", None, hip)
    m.add("Torso", lathe("clay", [(-0.25, 0.75), (0.35, 1.25), (1.15, 1.62), (1.95, 1.55), (2.55, 1.05), (2.80, 0.80), (2.95, 0.92), (3.10, 0.90)], n=12, sz=0.80, at=hip))
    for y, r in ((0.80, 1.52), (2.25, 1.36)):
        m.add("Torso", band("clay2", hip + A((0, y, 0)), r, r * 0.80, 0.16, 0.05, n=12, sq=0, box=0))
    for s in (1, -1):  # (the jar's handles)
        m.add("Torso", limb("clay2", [hip + A((s * 0.9, 2.85, 0)), hip + A((s * 1.45, 3.15, 0)), hip + A((s * 1.75, 2.7, 0)), hip + A((s * 1.52, 2.05, 0))], [0.13, 0.14, 0.14, 0.13], n=6, box=0.3))
    c = hip + A((0, 3.35, -0.05))
    m.joint("Head", "Torso", hip + A((0, 3.0, 0)))
    m.add("Head", lathe("clay", [(-0.35, 0.42), (0.0, 0.66), (0.45, 0.62), (0.72, 0.35)], n=10, at=c) + band("clay2", c + A((0, 0.50, 0)), 0.60, 0.60, 0.14, 0.05, n=10, sq=0, box=0))
    m.add("Head", eye(c + A((0, 0.10, -0.62)), 0.62, 0.42, 0))
    m.add("Head", lathe("clay2", [(0.72, 0.40), (0.82, 0.40), (0.95, 0.12), (1.15, 0.16)], n=9, at=c))
    ch = hip + A((0, 1.4, 0))
    F.update(chest=ch, headc=c, headr=0.66, hip=hip)
    f = lambda x, y: ch + A((x, y, -1.29 + abs(x) ** 2 * 0.42 + abs(y) ** 2 * 0.25))  # noqa: E731
    on(m, "Torso", [f(-0.5, 0.45), f(0, 0.65), f(0.5, 0.45)], "rune")
    on(m, "Torso", [f(0, 0.65), f(0, -0.45)], "rune")
    on(m, "Torso", [f(-0.45, 0.0), f(0.0, -0.45), f(0.45, 0.0)], "rune")
    s0 = hip + A((1.62, 2.0, 0))
    m.jpair("Arm", "Torso", s0)
    e, w = s0 + A((0.35, -1.0, 0)), s0 + A((0.40, -1.85, -0.2))
    m.pair("Arm", blob("clay2", s0, 0.42, seg=(5, 8)) + limb("clay", [s0, e], [0.30, 0.34], n=8, sq=0))
    m.jpair("Fore", "Arm*", e)
    m.pair("Fore", lathe("clay", [(-0.05, 0.36), (0.5, 0.55), (0.95, 0.50), (1.05, 0.38)], n=9, R=basis(w - e), at=e) + rock("clay2", w + A((0, -0.40, -0.05)), (0.52, 0.46, 0.56), 4, 3, 0.06) + on_finger(w))
    hp = A((0.68, leg, 0))
    m.jpair("Leg", None, hp)
    m.pair("Leg", limb("clay", [hp + A((0, 0.2, 0)), A((0.72, leg * 0.5, 0))], [0.44, 0.36], n=8, sq=0))
    m.jpair("Shin", "Leg*", (0.72, leg * 0.5, 0))
    m.pair("Shin", lathe("clay", [(leg * 0.5 + 0.05, 0.34), (0.30, 0.46), (0.12, 0.62), (0.0, 0.62)], n=9, at=(0.74, 0, -0.05)))
    return m


def on_finger(w):
    g = G()
    for i in range(3):
        g = g + limb("clay2", [w + A((0.25 - 0.28 * i, -0.6, -0.30)), w + A((0.22 - 0.28 * i, -0.98, -0.25))], [0.15, 0.12], n=6, box=0)
    return g


@design("cobble_golem")
def _(k):
    """a wall that got up: courses of round stones, a gate for a mouth"""
    m = new(k, stone=(148, 138, 126), stone2=(112, 104, 98), mortar=(78, 72, 66), moss=(120, 156, 76), glow=(200, 255, 140), metal=(96, 92, 92), wood=(112, 80, 54))
    golem_body(m, stone="mortar", leg=1.5, tw=1.45, th=2.7, td=0.95, arm=3.2, fist=0.70, head=0.56, k=3.0, jag=0.04, eyes_="slit", core=False, forearm=0.52)
    F = m.F
    rng = random.Random(5)
    ch = F["chest"]
    for r in range(4):
        n = 10
        for i in range(n):
            a = 2 * math.pi * (i + 0.5 * (r % 2)) / n
            y = -0.95 + 0.55 * r
            kx = (1.05, 1.45, 1.55, 1.25)[r]
            c = ch + A((math.cos(a) * kx, y, math.sin(a) * kx * 0.66))
            if r in (0, 1) and math.sin(a) < -0.85:
                continue
            m.add("Torso", blob("stone" if rng.random() < 0.7 else "stone2", c, (0.36, 0.31, 0.30), seg=(4, 6), k=2.7, R=rotm("y", -math.degrees(a) + 90), tone=rng.uniform(0.88, 1.1), box=0.15))
    # a portcullis in its belly
    m.add("Torso", block("dark", ch + A((0, -0.62, -0.92)), (1.0, 0.95, 0.12), 0.03, box=0))
    for i in range(4):
        m.add("Torso", limb("metal", [ch + A((-0.36 + 0.24 * i, -0.15, -1.02)), ch + A((-0.36 + 0.24 * i, -1.05, -1.02))], [0.05, 0.04], n=4, box=0), gear=True)
    m.add("Torso", limb("metal", [ch + A((-0.5, -0.5, -1.02)), ch + A((0.5, -0.5, -1.02))], 0.05, n=4, box=0), gear=True)
    g = G()
    for i in range(6):
        a = i * 1.05
        g = g + blob("stone" if i % 3 else "stone2", F["el"] + A((0.05 + 0.48 * math.cos(a), -0.40 - 0.42 * (i % 2), 0.50 * math.sin(a) - 0.05)), (0.30, 0.27, 0.27), seg=(4, 6), box=0, tone=0.9 + 0.04 * i)
    m.pair("Fore", g)
    # battlements for shoulders, moss between them
    for s in (1, -1):
        for i in range(3):
            m.add("Torso", block("stone", ch + A((s * (0.65 + 0.48 * i), 1.12 - 0.16 * i, 0.05)), (0.36, 0.55, 0.85), 0.06, tone=1.0 - 0.05 * i, box=0.4), gear=True)
    for x in (-1.0, 0.4, 1.1):
        m.add("Torso", blob("moss", ch + A((x, 0.92, -0.25)), (0.42, 0.14, 0.36), seg=(4, 7), jag=0.12, seed=int(x * 9), box=0), gear=True)
    return m


@design("iron_golem")
def _(k):
    """a furnace on legs: riveted plate, a grate for a face, chimneys, one hand a press"""
    m = new(k, metal=(118, 122, 132), iron=(78, 80, 90), trim=(196, 130, 70), glow=(255, 150, 60), dark=(24, 22, 26))
    F = m.F
    leg = 1.8
    hip = A((0, leg + 0.35, 0))
    m.joint("Torso", None, hip)
    m.add("Torso", limb("iron", [hip, hip + A((0, 0.7, 0))], [(0.78, 0.60), (0.66, 0.56)], n=8, sq=0.4))
    ch = hip + A((0, 1.75, 0))
    m.add("Torso", limb("metal", [ch + A((0, -1.0, 0)), ch + A((0, 0.2, 0)), ch + A((0, 1.05, 0.05))], [(1.15, 0.85), (1.68, 1.08), (1.35, 0.85)], n=8, sq=0.5, cap=(0.1, 0.15)))
    for y, w, d in ((-0.62, 1.38, 0.97), (0.62, 1.55, 1.0)):
        m.add("Torso", band("iron", ch + A((0, y, 0.0)), w, d, 0.22, 0.05, n=8, sq=0.5, box=0.2))
        for i in range(7):
            a = math.radians(200 + 23.3 * i)
            m.add("Torso", blob("trim", ch + A((math.cos(a) * w * 1.02, y, math.sin(a) * d * 1.06)), 0.075, seg=(3, 5), box=0))
    # the firebox: a round door, bars, the coals behind
    f = ch + A((0, 0.0, -1.06))
    m.add("Torso", lathe("glow", [(0, 0.50), (0.06, 0.46)], n=10, R=rotm("x", -90), at=f, box=0.6) + ring("trim", f + A((0, 0, -0.06)), 0.55, 0.10, n=12, axis=(0, 0, 1), box=0))
    for i in range(3):
        m.add("Torso", limb("iron", [f + A((-0.28 + 0.28 * i, 0.46, -0.10)), f + A((-0.28 + 0.28 * i, -0.46, -0.10))], 0.055, n=4, box=0))
    for s in (1, -1):
        m.add("Torso", lathe("iron", [(0.0, 0.30), (1.15, 0.24), (1.20, 0.36), (1.45, 0.34)], n=9, at=ch + A((s * 0.62, 0.95, 0.55)), box=0.8) + X.fire(ch + A((s * 0.62, 2.38, 0.55)), 0.5, 0.2, 2), gear=True)
    hc = ch + A((0, 1.35, -0.45))
    m.joint("Head", "Torso", ch + A((0, 1.05, -0.2)))
    m.add("Head", block("metal", hc, (1.10, 0.86, 1.0), 0.14, top=0.82) + block("dark", hc + A((0, -0.06, -0.50)), (0.86, 0.44, 0.08), 0.02, box=0) + eyes(hc + A((0.22, 0.02, -0.55)), 0.28, 0.20, 12, socket=None) + block("iron", hc + A((0, 0.30, -0.52)), (1.2, 0.20, 0.22), 0.05, box=0.2))
    for i in range(4):
        m.add("Head", limb("trim", [hc + A((-0.27 + 0.18 * i, -0.16, -0.57)), hc + A((-0.27 + 0.18 * i, -0.36, -0.54))], 0.04, n=4, box=0))
    F.update(chest=ch, headc=hc, headr=0.55, hip=hip)
    s0 = ch + A((1.85, 0.62, 0))
    m.jpair("Arm", "Torso", s0 - A((0.2, 0, 0)))
    e, w = s0 + A((0.15, -1.25, 0.05)), s0 + A((0.12, -2.35, -0.12))
    m.pair("Arm", blob("metal", s0 + A((0.05, 0.1, 0)), (0.72, 0.62, 0.78), seg=(5, 9), k=2.8, flat=-0.4) + limb("iron", [s0 + A((0.1, -0.2, 0)), e], [0.27, 0.24], n=8, sq=0) + lathe("trim", [(-0.24, 0.28), (0.24, 0.28)], n=8, R=rotm("z", 90), at=e, box=0))
    m.jpair("Fore", "Arm*", e)
    fore = limb("metal", [e + A((0, -0.10, 0)), lerp(e, w, 0.6), w], [(0.34, 0.36), (0.56, 0.60), (0.50, 0.54)], n=8, sq=0.4)
    m.pair("Fore", fore + band("trim", lerp(e, w, 0.62), 0.57, 0.61, 0.16, 0.05, n=8, sq=0.4, box=0))
    fist = block("iron", w + A((0, -0.45, -0.05)), (0.95, 0.80, 1.05), 0.12)
    for i in range(3):
        fist = fist + block("iron", w + A((-0.08, -0.92, -0.38 + 0.34 * i)), (0.85, 0.32, 0.28), 0.06, box=0)
    m.add("ForeL", fist.mirror())
    # the right hand is the hammer it was built to work
    m.add("ForeR", block("iron", w + A((0, -0.20, 0)), (0.62, 0.35, 0.62), 0.08, box=0.3) + block("metal", w + A((0, -0.85, -0.05)), (1.45, 1.05, 1.45), 0.16) + block("trim", w + A((0, -1.35, -0.05)), (1.58, 0.20, 1.58), 0.05, box=0.2))
    hp = A((0.72, leg, 0))
    kn = A((0.76, leg * 0.52, -0.05))
    m.jpair("Leg", None, hp)
    m.pair("Leg", blob("metal", hp + A((0.05, 0, 0)), (0.46, 0.46, 0.54), seg=(5, 8), k=3) + limb("iron", [hp, kn], [0.30, 0.27], n=7, sq=0))
    m.jpair("Shin", "Leg*", kn)
    m.pair("Shin", limb("metal", [kn + A((0, 0.12, 0)), (0.80, 0.55, 0), (0.80, 0.28, 0)], [(0.36, 0.40), (0.55, 0.62), (0.58, 0.68)], n=8, sq=0.5) + spike("trim", kn + A((0, 0.05, -0.32)), kn + A((0, 0.18, -0.72)), 0.18, n=5, box=0) + block("iron", (0.80, 0.18, -0.15), (1.15, 0.36, 1.55), 0.10, top=0.88))
    return m


@design("crystal_golem")
def _(k):
    """a geode: a broken shell of dull stone, split open on the crystal inside"""
    m = new(k, stone=(112, 108, 132), ice=(178, 150, 255), rune=(226, 208, 255), glow=(200, 180, 255))
    golem_body(m, joints="ice", leg=1.75, tw=1.40, th=2.6, arm=2.9, fist=0.62, sh=1.95, head=0.48, core=False, forearm=0.46, legw=0.56, eyes_="one", k=2.8)
    F = m.F
    ch, h, r = F["chest"], F["headc"], F["headr"]
    m.add("Torso", blob("dark", ch + A((0, -0.1, -0.82)), (0.80, 0.92, 0.30), seg=(5, 9), box=0))
    for i in range(9):
        a = i * 2 * math.pi / 9
        p = ch + A((math.cos(a) * 0.62, -0.1 + math.sin(a) * 0.74, -0.86))
        m.add("Torso", gem("ice" if i % 2 else "rune", p, 0.24, 0.85, n=5, R=rotm("z", math.degrees(a) + 90) @ rotm("x", -28), box=0.1))
    m.add("Torso", gem("glow", ch + A((0, -0.1, -1.0)), 0.34, 0.75, n=6, box=0.3))
    # a crest of it down the back, a shoulder of it, one arm a blade
    m.add("Torso", crystals("ice", ch + A((0, 0.7, 0.55)), (0, 1, 0.75), 6, 2.3, 0.48, 0.55, 3, tip="rune"), gear=True)
    m.add("Torso", crystals("ice", ch + A((-1.25, 0.75, 0)), (-0.8, 1, 0.1), 5, 1.7, 0.42, 0.6, 7, tip="rune"), gear=True)
    m.add("Head", crystals("ice", h + A((0, r * 0.6, 0)), (0, 1, 0.2), 4, 0.95, 0.24, 0.6, 9), gear=True)
    hd = F["hand"]
    m.add("ForeR", gem("ice", hd + A((0.10, -0.55, -0.35)), 0.62, 3.0, n=5, low=0.35, R=euler(x=24)) + gem("rune", hd + A((0.45, -0.1, 0.1)), 0.30, 1.4, n=5, R=euler(z=-24, x=10)), gear=True)
    return m


@design("magma_golem")
def _(k):
    """a crust over a fire: black slabs that don't meet, a volcano for a back"""
    m = new(k, stone=(62, 52, 54), crust=(88, 72, 70), flame=(255, 120, 34), flame2=(255, 214, 90), glow=(255, 130, 40))
    golem_body(m, joints="flame", leg=1.7, legw=0.70, tw=1.70, th=2.7, td=1.10, arm=3.1, fist=0.95, sh=2.15, head=0.56, k=2.7, jag=0.12, core=False, forearm=0.70)
    F = m.F
    ch, h, r = F["chest"], F["headc"], F["headr"]
    m.add("Torso", hull("flame", [ch + A(p) for p in ((-0.75, 0.35, -1.02), (-0.15, 0.55, -1.12), (0.70, 0.30, -1.04), (0.35, -0.10, -1.16), (0.55, -0.75, -0.98), (-0.10, -0.35, -1.18), (-0.45, -0.85, -0.98), (0, 0, -0.7))], box=0.5))
    for x, y, a in ((-0.95, -0.2, 15), (0.95, -0.15, -18), (0.05, 0.85, 4), (0.0, -1.05, -5)):
        m.add("Torso", block("crust", ch + A((x, y, -1.05)), (0.75, 0.62, 0.35), 0.12, euler(z=a), box=0.2))
    c = ch + A((0, 0.85, 0.35))
    m.add("Torso", lathe("crust", [(-0.3, 1.20), (0.55, 0.85), (1.15, 0.52), (1.25, 0.40)], n=9, at=c, R=euler(x=14)) + lathe("flame", [(1.10, 0.42), (1.28, 0.34)], n=9, at=c, R=euler(x=14), box=0.2), gear=True)
    m.add("Torso", X.fire(c + A((0, 1.35, 0.35)), 1.3, 0.42, 4), gear=True)
    for a in (-60, 20, 100, 200):
        d = A((math.cos(math.radians(a)), 0, math.sin(math.radians(a))))
        on(m, "Torso", [c + A((0, 1.2, 0.3)) + d * 0.40, c + A((0, 0.7, 0.2)) + d * 0.80, c + A((0, 0.1, 0)) + d * 1.12], "flame", 0.10)
    m.add("Head", hull("flame", [h + A((x * r, -0.55 * r, -1.12 * r)) for x in (-0.6, 0.6)] + [h + A((x * r, -0.78 * r, -1.02 * r)) for x in (-0.45, 0, 0.45)] + [h + A((0, -0.65 * r, -0.6 * r))], box=0.2))
    e = F["el"]
    g = X.fire(F["hand"] + A((0.1, 0.2, 0.25)), 0.9, 0.32, 3, lean=(0.2, 0, 0.5))
    g = g + limb("flame", [e + A((0.55, -0.3, -0.35)), e + A((0.62, -0.7, -0.4)), e + A((0.45, -1.05, -0.55))], [0.07, 0.08, 0.05], n=4, box=0)
    m.pair("Fore", g, gear=True)
    return m


@design("colossus")
def _(k):
    """an old king's statue that got off its plinth: a carved mask, a crown of stone, a stole of runes,
    ivy, one arm mended with iron"""
    m = new(k, stone=(164, 154, 134), stone2=(134, 124, 108), rune=(120, 210, 255), glow=(120, 210, 255), trim=(214, 178, 98), moss=(110, 146, 78), metal=(110, 112, 122), dark=(52, 48, 46))
    golem_body(m, leg=2.15, legw=0.58, tw=1.55, th=2.75, td=0.95, arm=3.35, fist=0.72, sh=2.0, head=0.52, k=4.0, jag=0.03, joints="stone2", eyes_=None, core=False, forearm=0.55)
    F = m.F
    ch, h, r = F["chest"], F["headc"], F["headr"]
    # the mask: long, calm, a beard cut in steps
    f = h + A((0, 0.1, -0.52))
    m.add("Head", hull("stone", [f + A(p) for p in ((-0.50, 0.55, 0.1), (0.50, 0.55, 0.1), (0.52, 0.0, 0.05), (-0.52, 0.0, 0.05), (0.30, -0.55, -0.10), (-0.30, -0.55, -0.10), (0, 0.45, -0.12), (0, -0.1, -0.24), (0.4, 0.3, 0.5), (-0.4, 0.3, 0.5))]))
    m.add("Head", block("stone2", f + A((0, 0.26, -0.14)), (0.98, 0.16, 0.20), 0.04, box=0) + spike("stone2", f + A((0, 0.22, -0.14)), f + A((0, -0.14, -0.36)), 0.12, n=4, box=0))
    m.add("Head", eyes(f + A((0.22, 0.10, -0.16)), 0.28, 0.15, 6, socket="dark"))
    for i in range(3):
        m.add("Head", block("stone2" if i % 2 else "stone", f + A((0, -0.50 - 0.34 * i, -0.12)), (0.72 - 0.16 * i, 0.36, 0.34), 0.06, box=0.4))
    for i in range(7):
        a = math.radians(-90 + 30 * i)
        m.add("Head", block("trim" if i == 3 else "stone", h + A((math.sin(a) * 0.62, 0.78 + 0.16 * math.cos(a), -math.cos(a) * 0.52 + 0.05)), (0.26, 0.85 if i % 2 else 0.60, 0.20), 0.05, euler(y=-math.degrees(a)), top=0.7, box=0.4), gear=True)
    # a stole of runes down the front, a broad collar
    m.add("Torso", band("trim", ch + A((0, 0.78, -0.05)), 1.32, 0.98, 0.26, 0.10, n=12, sq=0.2, box=0.3), gear=True)
    for s in (1, -1):
        m.add("Torso", block("stone2", ch + A((s * 0.45, -0.62, -0.98)), (0.46, 2.6, 0.16), 0.04, euler(x=-3), box=0.5), gear=True)
        for i in range(4):
            c = ch + A((s * 0.45, 0.30 - 0.60 * i, -1.10 + 0.02 * i))
            q = 0.13
            m.add("Torso", limb("rune", [c + A((-q, q, 0)), c + A((q, 0, 0)), c + A((-q, -q, 0))] if (i + (s > 0)) % 2 else [c + A((-q, -q, 0)), c + A((0, q, 0)), c + A((q, -q, 0))], 0.05, n=4, sq=0, box=0), gear=True)
    m.add("Torso", gem("glow", ch + A((0, 0.55, -1.10)), 0.38, 0.55, n=6, box=0.3), gear=True)
    for s in (1, -1):  # (shoulders carved as lions' plates, steps)
        for i in range(3):
            m.add("Torso", block("stone" if i % 2 == 0 else "stone2", ch + A((s * (1.55 + 0.30 * i), 1.10 - 0.24 * i, 0)), (0.95 - 0.1 * i, 0.30, 1.35 - 0.12 * i), 0.07, euler(z=-s * 16), box=0.5 if i == 0 else 0.2), gear=True)
    e, w = F["el"], F["wr"]
    for u in (0.2, 0.5, 0.8):  # (the mended arm: iron hoops and a pin)
        m.add("ForeR", band("metal", lerp(e, w, u), 0.62, 0.64, 0.18, 0.06, n=8, sq=0.4, box=0), gear=True)
    m.add("ForeL", limb("rune", [(-x, y, z) for x, y, z in (e + A((0.1, -0.2, -0.55)), e + A((0.3, -0.6, -0.60)), e + A((0.0, -0.9, -0.64)), e + A((0.2, -1.2, -0.60)))], 0.06, n=4, sq=0, box=0), gear=True)
    for x, y in ((-1.3, 0.95), (0.9, 1.0), (-0.5, 0.95)):
        m.add("Torso", blob("moss", ch + A((x, y + 0.12, 0.25)), (0.46, 0.15, 0.42), seg=(4, 7), jag=0.12, seed=int(x * 9), box=0), gear=True)
        for i in range(3):
            p = ch + A((x + 0.2 * i - 0.2, y, 0.65))
            m.add("Torso", limb("moss", [p, p + A((0.05, -0.8 - 0.3 * i, 0.32))], [0.07, 0.03], n=4, box=0), gear=True)
    return m


@design("polar_husk")
def _(k):
    """a drowned thing walled in ice: slabs of floe, a dark shape inside, a frozen prow for a jaw"""
    m = new(k, stone=(96, 142, 182), ice=(176, 224, 246), rune=(214, 246, 255), snow=(238, 246, 252), glow=(150, 230, 255), eye=(255, 176, 70), dark=(26, 42, 62), wood=(96, 76, 62), metal=(92, 100, 112))
    golem_body(m, joints="dark", leg=1.6, legw=0.68, tw=1.65, th=2.8, td=1.05, arm=3.45, fist=0.85, sh=2.1, head=0.50, k=5.0, jag=0.10, core=False, forearm=0.60, eyes_="slit")
    F = m.F
    ch, h, r = F["chest"], F["headc"], F["headr"]
    m.add("Torso", hull("dark", [ch + A(p) for p in ((-0.42, 0.55, -0.98), (0.42, 0.55, -0.98), (0.30, -0.75, -0.95), (-0.30, -0.75, -0.95), (0, 0, -1.10), (0, 0, -0.7))], box=0.2))
    m.add("Torso", X.skull("snow", ch + A((0, 0.18, -1.05)), 0.26))
    for i in range(3):  # (ribs of an old ship, frozen into its back)
        y = -0.55 + 0.62 * i
        for s in (1, -1):
            m.add("Torso", limb("wood", [ch + A((0, y, 1.05)), ch + A((s * 0.95, y + 0.25, 1.35)), ch + A((s * 1.75, y + 0.95, 0.95)), ch + A((s * 1.85, y + 1.55, 0.35))], [0.14, 0.14, 0.12, 0.07], n=5, box=0.5 if i == 2 else 0), gear=True)
    m.add("Torso", crystals("ice", ch + A((-1.0, 0.9, 0.2)), (-0.5, 1, 0.3), 5, 1.9, 0.44, 0.5, 4, tip="rune"), gear=True)
    m.add("Torso", crystals("ice", ch + A((1.05, 0.9, 0.2)), (0.6, 1, 0.2), 4, 1.2, 0.38, 0.5, 8, tip="rune"), gear=True)
    import mk_wear as W
    W.icicles(m, "Torso", [ch + A((-1.4, -0.55, -0.75)), ch + A((0, -0.75, -0.98)), ch + A((1.4, -0.55, -0.75))], 0.75, 0.13, 9)
    # a jaw of icicles
    m.joint("Jaw", "Head", h + A((0, -0.2, -0.1)))
    m.add("Jaw", block("ice", h + A((0, -0.58, -0.42)), (1.15, 0.30, 0.85), 0.08, box=0.6) + teeth("rune", [h + A((-0.5, -0.45, -0.75)), h + A((0, -0.45, -0.88)), h + A((0.5, -0.45, -0.75))], (0, 1, -0.15), 0.38, 0.10, 6))
    m.add("Head", crystals("ice", h + A((0, 0.35, 0.05)), (0, 1, 0.5), 5, 0.9, 0.22, 0.7, 11), gear=True)
    g = G()
    for i in range(4):
        p = F["hand"] + A((-0.25 + 0.2 * i, -0.55, -0.45))
        g = g + spike("rune", p, p + A((0.02 * i, -0.75, -0.35)), 0.15, n=5, box=0.1)
    m.pair("Fore", g, gear=True)
    m.add("Torso", blob("snow", ch + A((0.2, 1.02, 0.1)), (1.05, 0.16, 0.62), seg=(4, 8), jag=0.1, seed=2, box=0), gear=True)
    return m


@design("rune_sentinel")
def _(k):
    """a gatekeeper of black steel: a slab of a body, one eye, a tower for a shield arm, a spear arm"""
    m = new(k, metal=(92, 100, 118), iron=(56, 60, 74), rune=(120, 224, 255), glow=(120, 224, 255), trim=(168, 180, 200), dark=(20, 24, 32))
    F = m.F
    leg = 1.95
    hip = A((0, leg + 0.3, 0))
    m.joint("Torso", None, hip)
    m.add("Torso", limb("iron", [hip, hip + A((0, 0.75, 0))], [(0.60, 0.48), (0.50, 0.44)], n=8, sq=0.6))
    ch = hip + A((0, 1.75, 0))
    m.add("Torso", hull("metal", [ch + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.75, -1.05, -0.55), (0.75, -1.05, 0.55), (1.65, 0.55, -0.75), (1.65, 0.55, 0.75), (1.25, 1.10, -0.55), (1.25, 1.10, 0.70), (0.25, -0.25, -1.0), (0.25, 0.65, -1.02))]))
    m.add("Torso", hull("iron", [ch + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.55, 0.45, -0.98), (0.32, -0.55, -0.98), (0.55, 0.45, -0.85), (0.32, -0.55, -0.80))], box=0))
    for i in range(3):
        y = 0.28 - 0.32 * i
        m.add("Torso", limb("rune", [ch + A((-0.34 + 0.06 * i, y, -1.06)), ch + A((0, y - 0.16, -1.10)), ch + A((0.34 - 0.06 * i, y, -1.06))], 0.05, n=4, sq=0, box=0.2 if i == 0 else 0))
    hc = ch + A((0, 1.45, -0.18))
    m.joint("Head", "Torso", ch + A((0, 1.05, 0)))
    m.add("Head", hull("metal", [hc + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.42, -0.42, -0.42), (0.42, -0.42, 0.42), (0.48, 0.30, -0.45), (0.48, 0.30, 0.45), (0.12, 0.95, 0.25), (0.10, 0.75, -0.30))]) + block("dark", hc + A((0, 0.02, -0.45)), (0.80, 0.34, 0.14), 0.03, box=0) + eye(hc + A((0, 0.02, -0.52)), 0.44, 0.30, 0, socket=None))
    for s in (1, -1):  # (two standing wings of steel behind the head)
        m.add("Torso", plate("metal", [(-0.35, 0), (0.40, 0), (0.55, 1.1), (0.10, 2.2), (-0.25, 1.2)], ch + A((s * 1.15, 0.95, 0.35)), (s, 0, 0), (0.12 * s, 1, 0.10), 0.09, 0.08, edge="trim") + limb("rune", [ch + A((s * 1.2, 1.25, 0.26)), ch + A((s * 1.32, 2.4, 0.38))], 0.05, n=4, box=0.2), gear=True)
    F.update(chest=ch, headc=hc, headr=0.5, hip=hip)
    s0 = ch + A((1.85, 0.62, 0))
    m.jpair("Arm", "Torso", s0 - A((0.2, 0, 0)))
    e, w = s0 + A((0.12, -1.15, 0.05)), s0 + A((0.10, -2.15, -0.15))
    m.pair("Arm", block("metal", s0 + A((0.10, 0.12, 0)), (0.95, 0.95, 1.25), 0.18, euler(z=-12)) + limb("iron", [s0, e], [0.27, 0.25], n=6, sq=0.4) + blob("trim", e, 0.32, seg=(4, 7), box=0))
    m.jpair("Fore", "Arm*", e)
    m.pair("Fore", limb("metal", [e, lerp(e, w, 0.5), w], [(0.30, 0.32), (0.46, 0.50), (0.40, 0.44)], n=6, sq=0.5))
    h_ = w + A((0, -0.35, -0.05))
    m.add("ForeR", block("iron", h_, (0.66, 0.62, 0.78), 0.10) + plate("trim", [(-0.30, 0), (0.30, 0), (0.42, 0.9), (0, 2.9), (-0.42, 0.9)], h_ + A((0, -0.05, -0.35)), (0, 0, 1), (0, -0.55, -1), 0.09, 0.12, edge="rune", box=0.9), gear=False)
    t = h_ + A((0.42, 0.35, -0.15))
    m.add("ForeL", block("iron", h_ * A((-1, 1, 1)), (0.66, 0.62, 0.78), 0.10, box=0.5) + plate("metal", [(-0.95, -1.7), (0.95, -1.7), (0.95, 1.5), (0.55, 2.1), (-0.55, 2.1), (-0.95, 1.5)], t * A((-1, 1, 1)), (0, 0, 1), (0, 1, 0), 0.16, 0.12, edge="trim") + limb("rune", [t * A((-1, 1, 1)) + A((-0.26, 1.2, 0)), t * A((-1, 1, 1)) + A((-0.26, 0.2, 0.55)), t * A((-1, 1, 1)) + A((-0.26, -1.1, 0)), t * A((-1, 1, 1)) + A((-0.26, 0.2, -0.55)), t * A((-1, 1, 1)) + A((-0.26, 1.2, 0))], 0.07, n=4, sq=0, box=0))
    hp = A((0.62, leg, 0))
    kn = A((0.66, leg * 0.52, -0.05))
    m.jpair("Leg", None, hp)
    m.pair("Leg", limb("metal", [hp + A((0, 0.15, 0)), kn], [(0.42, 0.48), (0.32, 0.36)], n=6, sq=0.5))
    m.jpair("Shin", "Leg*", kn)
    m.pair("Shin", limb("metal", [kn + A((0, 0.1, 0)), (0.70, 0.50, 0.02), (0.70, 0.22, 0)], [(0.34, 0.38), (0.48, 0.56), (0.42, 0.50)], n=6, sq=0.5) + block("iron", (0.70, 0.16, -0.15), (0.90, 0.32, 1.35), 0.08, top=0.85) + block("trim", kn + A((0, -0.02, -0.36)), (0.44, 0.5, 0.14), 0.05, euler(x=-6), box=0) + limb("rune", [(0.70, 1.0, -0.42), (0.70, 0.45, -0.58)], 0.05, n=4, box=0))
    return m
