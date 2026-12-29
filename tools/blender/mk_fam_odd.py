"""slimes, elementals, naga, merfolk, serpents, crabs, krakens, plants, chests, centaurs, riders, a toad,
a clockwork hound, the great dead"""
import math
import random
from mk_core import *  # noqa: F401,F403
from mk_core import A, G
import mk_core as K
import mk_bodies as B
import mk_gear as X
import mk_heads as H
import mk_wear as W
from mk_fam_folk1 import hold, off
from mk_fam_dead import shroud, ribs, hood, bone_arm
from mk_kinds import design, new


# ── slimes ───────────────────────────────────────────────────────────────────
def slime(m, r=1.45, h=1.5, sag=1.0, nuc=0.42, alpha=0.32, face_=True, lumps=5, seed=1, top=0.0):
    """a drop of jelly you can see into: a lit core, things it ate, a foot that spreads"""
    F = m.F
    m.clear["gel"] = alpha
    b = A((0, h * 0.62, 0))
    m.joint("Body", None, b)
    rng = random.Random(seed)
    m.add("Body", lathe("gel", [(0.0, r * 1.16 * sag), (h * 0.12, r * 1.20 * sag), (h * 0.38, r * 1.04), (h * 0.75, r * 0.84), (h * 1.05, r * 0.52), (h * (1.18 + top), r * 0.14)], n=13))
    m.add("Body", lathe("skin", [(0.0, r * 1.22 * sag), (h * 0.10, r * 1.24 * sag), (h * 0.20, r * 1.06)], n=13, box=0.4))
    for i in range(lumps):
        a = 2 * math.pi * (i + rng.random() * 0.4) / lumps
        m.add("Body", blob("skin", (math.cos(a) * r * 1.12 * sag, h * 0.10, math.sin(a) * r * 1.12 * sag), (r * 0.30, h * 0.17, r * 0.30), seg=(4, 7), box=0))
    m.add("Body", hull("shine", [A((-0.34 * r, h * 0.92, -0.60 * r)), A((-0.10 * r, h * 0.98, -0.60 * r)), A((-0.42 * r, h * 0.70, -0.80 * r)), A((-0.26 * r, h * 0.74, -0.86 * r)), A((-0.25 * r, h * 0.80, -0.55 * r))], box=0))
    m.joint("Nucleus", "Body", b)
    m.add("Nucleus", blob("glow", b, nuc, seg=(5, 8), box=1.0) + blob("skin", b + A((0, 0, 0.1)), nuc * 0.7, seg=(4, 7), box=0))
    if face_:
        for s in (1, -1):
            m.add("Body", eye(A((s * r * 0.36, h * 0.72, -r * 0.75)), r * 0.24, r * 0.34, 0, slot="eye", socket=None))
        m.add("Body", limb("eye", [(-r * 0.20, h * 0.46, -r * 1.02), (0, h * 0.40, -r * 1.05), (r * 0.20, h * 0.46, -r * 1.02)], [0.05, 0.07, 0.05], n=4, box=0))
    F.update(top=A((0, h * (1.15 + top), 0)), r=r, h=h, body=b)
    return m


@design("slime")
def _(k):
    m = new(k, gel=(96, 214, 176), skin=(66, 176, 142), shine=(230, 255, 246), glow=(170, 255, 220), eye=(24, 48, 44), bone=(232, 226, 206), leaf=(110, 170, 80))
    m.glow = m.glow - {"eye"}
    slime(m)
    m.add("Body", limb("bone", [(0.55, 0.65, 0.25), (0.75, 1.05, 0.05)], [0.07, 0.07], n=5, box=0) + blob("bone", (0.55, 0.62, 0.25), 0.11, seg=(3, 5), box=0) + blob("bone", (0.76, 1.08, 0.05), 0.11, seg=(3, 5), box=0))
    p = m.F["top"]
    m.add("Body", limb("leaf", [p - A((0, 0.15, 0)), p + A((0.05, 0.35, 0.05))], [0.06, 0.04], n=5, box=0) + tuft("leaf", p + A((0.05, 0.32, 0.05)), (1, 0.5, 0), 0.55, 0.28, 0.2) + tuft("leaf", p + A((0.05, 0.32, 0.05)), (-1, 0.6, 0.2), 0.45, 0.24, 0.2))
    return m


@design("acid_slime")
def _(k):
    m = new(k, gel=(176, 226, 70), skin=(120, 170, 40), shine=(250, 255, 210), glow=(236, 255, 130), eye=(40, 52, 18), bone=(232, 230, 200), metal=(140, 146, 140), wood=(110, 88, 56), trim=(190, 160, 90), leather=(100, 76, 50), edge=(200, 206, 200))
    m.glow = m.glow - {"eye"}
    slime(m, 1.3, 1.9, 1.15, 0.36, top=0.35, lumps=7, seed=4)
    # what is left of the last hunter: a skull, a blade half eaten; it boils
    m.add("Body", X.skull("bone", A((0.48, 0.72, -0.35)), 0.26).turn(euler(z=0)))
    m.add("Body", X.sword(1.7).turn(euler(z=38, x=20)).move(-0.30, 0.95, 0.25), gear=True)
    for i in range(7):
        a = i * 2.4
        q = 0.10 + 0.05 * (i % 3)
        m.add("Body", blob("glow" if i % 2 else "gel", (math.cos(a) * (0.4 + 0.1 * (i % 3)), 1.75 + 0.22 * (i % 4), math.sin(a) * 0.45), q, seg=(4, 6), box=0.05))
    return m


@design("magma_slime")
def _(k):
    m = new(k, gel=(255, 120, 40), skin=(66, 50, 50), shine=(255, 236, 170), glow=(255, 214, 90), eye=(255, 230, 130), stone=(74, 60, 60), flame=(255, 140, 44), flame2=(255, 224, 120))
    m.clear["gel"] = 0.05
    slime(m, 1.4, 1.45, 1.05, 0.5, alpha=0.05, lumps=6)
    m.glow = m.glow | {"gel"}
    m.clear = {}
    # a cooled crust in plates over the fire
    rng = random.Random(8)
    for r, (y, rr, n) in enumerate(((0.52, 1.36, 8), (0.98, 1.14, 7), (1.38, 0.74, 5))):
        for i in range(n):
            a = 2 * math.pi * (i + 0.5 * r) / n
            if r == 1 and math.sin(a) < -0.75:
                continue
            m.add("Body", blob("stone", (math.cos(a) * rr, y, math.sin(a) * rr), (0.44 - 0.05 * r, 0.27, 0.20), seg=(4, 6), k=2.8, jag=0.1, seed=i + r, R=euler(y=90 - math.degrees(a)) @ rotm("x", 18 + 22 * r), tone=rng.uniform(0.85, 1.2), box=0.25), gear=True)
    m.add("Body", X.fire(m.F["top"] - A((0, 0.25, 0)), 0.9, 0.30, 4), gear=True)
    return m


@design("crowned_slime")
def _(k):
    m = new(k, gel=(100, 150, 255), skin=(62, 100, 206), shine=(240, 248, 255), glow=(200, 230, 255), eye=(24, 34, 66), trim=(250, 206, 96), ruby=(230, 70, 90), cloth=(196, 50, 70), hair=(248, 244, 236), metal=(230, 190, 90))
    m.glow = m.glow - {"eye"}
    slime(m, 1.6, 1.7, 1.05, 0.46, lumps=9)
    p = m.F["top"] - A((0, 0.28, 0))
    m.add("Body", band("trim", p + A((0, 0.10, 0)), 0.62, 0.62, 0.32, 0.08, n=10, sq=0, box=0.6))
    for i in range(6):
        a = 2 * math.pi * i / 6 - math.pi / 2
        q = p + A((math.cos(a) * 0.64, 0.25, math.sin(a) * 0.64))
        m.add("Body", spike("trim", q, q + A((math.cos(a) * 0.14, 0.62, math.sin(a) * 0.14)), 0.20, n=4, box=0.3) + blob("ruby" if i % 2 else "glow", q + A((math.cos(a) * 0.15, 0.66, math.sin(a) * 0.15)), 0.10, seg=(4, 6), box=0))
    m.add("Body", blob("cloth", p + A((0, 0.32, 0)), (0.52, 0.42, 0.52), seg=(5, 9), box=0.3))
    # a king's robe of ermine about its middle, two small subjects at its hem
    for i in range(12):
        a = math.radians(-52 + 25.8 * i)
        m.add("Body", blob("hair", (math.cos(a) * 1.44, 1.0 + 0.05 * (i % 2), math.sin(a) * 1.44), (0.36, 0.24, 0.30), seg=(4, 7), jag=0.08, seed=i, box=0.15), gear=True)
        m.add("Body", blob("dark", (math.cos(a) * 1.72, 1.0, math.sin(a) * 1.72), (0.07, 0.09, 0.07), seg=(3, 5), box=0), gear=True)
    m.add("Body", gem("ruby", (0, 1.02, -1.50), 0.30, 0.40, n=6, box=0.2), gear=True)
    for x, z, r in ((1.55, -0.65, 0.40), (-1.65, -0.30, 0.46)):
        m.add("Body", blob("skin", (x, r * 0.75, z), (r, r * 0.85, r), seg=(5, 8), box=0.4) + eye(A((x - 0.14, r * 0.95, z - r * 0.86)), 0.11, 0.15, 0, socket=None) + eye(A((x + 0.14, r * 0.95, z - r * 0.86)), 0.11, 0.15, 0, socket=None))
    return m


# ── elementals ───────────────────────────────────────────────────────────────
def orbits(m, n, r, y, fn, tilt=0.0, k0=1):
    """joints Orb1..n on the middle, each with what it carries round"""
    c = A(y)
    for i in range(n):
        nm = "Orb%d" % (i + k0)
        m.joint(nm, "Torso", c)
        a = 2 * math.pi * i / n
        fn(nm, c + A((math.cos(a) * r, math.sin(a) * tilt, math.sin(a) * r)), i, a)


@design("mana_wisp")
def _(k):
    m = new(k, ice=(130, 200, 255), rune=(226, 244, 255), glow=(180, 226, 255), skin=(96, 160, 236))
    c = A((0, 1.55, 0))
    m.joint("Torso", None, c)
    m.add("Torso", blob("rune", c, 0.42, seg=(5, 8)) + eyes(c + A((0.17, 0.05, -0.40)), 0.16, 0.24, 0, slot="skin", socket=None))
    for i in range(7):  # (a flame's tail, streaming up and back)
        a = i * 2 * math.pi / 7
        p = c + A((math.cos(a) * 0.26, 0.08, math.sin(a) * 0.26))
        m.add("Torso", tuft("glow" if i % 2 else "ice", p, (math.cos(a) * 0.55, 1.0, math.sin(a) * 0.4 + 0.35), 1.05 + 0.25 * (i % 3), 0.34, -0.2, thick=0.6))
    m.add("Torso", spike("ice", c - A((0, 0.2, 0)), c - A((0, 1.0, -0.15)), 0.26, n=6))

    def orb(J, p, i, a):
        m.add(J, gem("ice" if i % 2 else "rune", p, 0.15, 0.42, n=5))

    orbits(m, 4, 0.95, c, orb, 0.3)
    return m


@design("earth_elemental")
def _(k):
    m = new(k, stone=(130, 106, 80), stone2=(98, 80, 64), moss=(112, 156, 74), glow=(200, 255, 140), leaf=(130, 180, 84), wood=(104, 80, 58), ice=(170, 206, 110))
    c = A((0, 2.35, 0))
    m.joint("Torso", None, c)
    F = m.F
    # a floating keel of rock with a meadow on top
    m.add("Torso", hull("stone", [c + A(p) for p in ((-1.15, 0.75, -0.4), (1.10, 0.80, -0.45), (0.95, 0.75, 0.65), (-0.95, 0.70, 0.70), (0, 0.80, -0.85), (0.75, -0.2, -0.55), (-0.80, -0.25, -0.45), (0.45, -0.5, 0.55), (-0.45, -0.45, 0.55), (0.1, -1.75, 0.05), (-0.15, -1.2, -0.3))]))
    m.add("Torso", blob("moss", c + A((0, 0.80, 0)), (1.12, 0.22, 0.78), seg=(4, 10), jag=0.1, seed=3, box=0.4))
    m.add("Torso", eyes(c + A((0.36, 0.28, -0.76)), 0.38, 0.28, 16) + hull("dark", [c + A(p) for p in ((-0.42, -0.10, -0.72), (0.42, -0.10, -0.72), (0.2, -0.32, -0.64), (-0.2, -0.32, -0.64), (0, -0.2, -0.4))], box=0))
    m.add("Torso", limb("wood", [c + A((0.35, 0.85, 0.15)), c + A((0.45, 1.6, 0.2)), c + A((0.25, 2.1, 0.15))], [0.13, 0.10, 0.06], n=6, box=0.4) + blob("leaf", c + A((0.25, 2.35, 0.15)), (0.62, 0.48, 0.58), seg=(5, 8), jag=0.14, seed=2, box=0.6), gear=True)
    for i in range(4):
        m.add("Torso", tuft("leaf", c + A((-0.75 + 0.2 * i, 0.9, 0.1 - 0.15 * i)), (0.2 * (i - 1.5), 1, 0), 0.45, 0.10, 0.1), gear=True)
    s0 = c + A((1.25, 0.35, 0))
    m.jpair("Arm", "Torso", s0)
    m.pair("Arm", rock("stone", s0 + A((0.35, -0.10, 0)), (0.42, 0.40, 0.42), 5) + blob("glow", s0 + A((0.42, -0.62, -0.05)), 0.16, seg=(4, 6), box=0) + rock("stone2", s0 + A((0.50, -1.25, -0.12)), (0.52, 0.56, 0.52), 7) + rock("stone", s0 + A((0.52, -1.85, -0.35)), (0.42, 0.34, 0.44), 9, box=0.4) + blob("moss", s0 + A((0.38, 0.25, 0)), (0.36, 0.12, 0.34), seg=(4, 7), jag=0.1, box=0))
    F.update(headc=c, headr=0.9)

    def orb(J, p, i, a):
        m.add(J, rock("stone" if i % 2 else "stone2", p, (0.26, 0.22, 0.26), i + 3))

    orbits(m, 5, 1.95, c - A((0, 0.9, 0)), orb, 0.25)
    return m


@design("fire_elemental", "inferno_elemental")
def _(k):
    big = k["id"] == "inferno_elemental"
    m = new(k, flame=(255, 130, 40), flame2=(255, 224, 120), glow=(255, 190, 70), skin=(214, 74, 34), stone=(66, 52, 52), metal=(84, 70, 72), trim=(255, 200, 90), eye=(255, 250, 220))
    F = m.F
    c = A((0, 2.75, 0))
    m.joint("Torso", None, c)
    # a body of flame: a twist narrowing to nothing, a chest, a head of fire, arms that lick
    m.add("Torso", limb("flame", [c + A((0.12, -2.45, 0.35)), c + A((-0.18, -1.7, 0.10)), c + A((0.12, -0.9, -0.05)), c + A((0, 0.0, 0)), c + A((0, 0.65, 0))], [0.03, 0.30, 0.48, 0.82, 0.55], n=9, sq=0.1, mid=1) + limb("skin", [c + A((0.10, -1.9, 0.30)), c + A((-0.05, -0.9, 0.08)), c + A((0, 0.05, 0.12))], [0.10, 0.38, 0.72], n=8, sq=0.1, box=0))
    for i in range(10):
        a = i * 2 * math.pi / 10
        y = -0.35 - 0.55 * (i % 3)
        r = 0.72 + 0.2 * y
        p = c + A((math.cos(a) * r, y, math.sin(a) * r * 0.85))
        m.add("Torso", tuft("flame" if i % 2 else "flame2", p, (math.cos(a) * 0.55, 1.0, math.sin(a) * 0.55), 0.95, 0.42, -0.3, thick=0.3))
    m.add("Torso", hull("flame2", [c + A(p) for p in ((-0.30, 0.25, -0.70), (0.30, 0.25, -0.70), (0, -0.55, -0.62), (0, 0.1, -0.86), (0, 0, -0.4))], box=0.3))
    h = c + A((0, 1.05, -0.12))
    m.joint("Head", "Torso", c + A((0, 0.65, 0)))
    m.add("Head", blob("skin", h, (0.44, 0.46, 0.44), seg=(6, 9)) + eyes(h + A((0.17, 0.05, -0.38)), 0.26, 0.20, 24, socket="dark") + hull("flame2", [h + A(p) for p in ((-0.24, -0.18, -0.40), (0.24, -0.18, -0.40), (0.12, -0.34, -0.36), (-0.12, -0.34, -0.36), (0, -0.2, -0.2))], box=0))
    for i in range(6):
        a = math.radians(-80 + 32 * i)
        m.add("Head", tuft("flame" if i % 2 else "flame2", h + A((math.sin(a) * 0.28, 0.25, 0.08)), (math.sin(a) * 0.7, 1.0, 0.35), 1.05 - 0.15 * abs(i - 2.5), 0.36, -0.2, thick=0.4))
    F.update(headc=h, headr=0.45, crown=h + A((0, 0.45, 0)), chest=c)
    s0 = c + A((0.80, 0.42, 0))
    m.jpair("Arm", "Torso", s0)
    e, w = s0 + A((0.45, -0.75, 0)), s0 + A((0.55, -1.45, -0.35))
    m.pair("Arm", limb("flame", [s0 - A((0.2, 0, 0)), s0, e], [0.30, 0.36, 0.24], n=7, sq=0) + tuft("flame2", s0 + A((0.1, 0.1, 0)), (0.6, 1, 0.2), 0.8, 0.4, -0.2, thick=0.4))
    m.jpair("Fore", "Arm*", e)
    fist = blob("skin", w, 0.32, seg=(5, 7))
    for i in range(4):
        fist = fist + tuft("flame" if i % 2 else "flame2", w + A((0, 0.05, 0)), (math.cos(i * 1.6) * 0.6, 1.0, math.sin(i * 1.6) * 0.6 + 0.3), 0.75, 0.32, -0.2, thick=0.4)
    m.pair("Fore", limb("flame", [e, w], [0.23, 0.27], n=7, sq=0) + fist)

    def orb(J, p, i, a):
        m.add(J, (rock("stone", p, (0.24, 0.22, 0.24), i) if big else X.fire(p - A((0, 0.2, 0)), 0.45, 0.16, 2)) if big or i % 2 else blob("flame2", p, 0.13, seg=(4, 6)))

    orbits(m, 5, 1.55, c - A((0, 0.5, 0)), orb, 0.45)
    if big:
        # a lord of it: a black iron crown and collar, broken shackles, a mantle of slag
        for i in range(7):
            a = math.radians(-90 + 30 * i)
            p = h + A((math.sin(a) * 0.46, 0.22, -math.cos(a) * 0.44 + 0.06))
            m.add("Head", spike("metal", p, p + A((math.sin(a) * 0.35, 0.95 if i % 2 else 0.65, -math.cos(a) * 0.12)), 0.15, n=4), gear=True)
        m.add("Head", band("metal", h + A((0, 0.18, 0.04)), 0.48, 0.48, 0.22, 0.06, n=9, sq=0, box=0.3), gear=True)
        for s in (1, -1):
            for i in range(3):
                m.add("Torso", rock("stone", c + A((s * (0.62 + 0.42 * i), 0.72 - 0.20 * i, 0.02)), (0.46 - 0.05 * i, 0.26, 0.62 - 0.08 * i), 4 + i, box=0.5), gear=True)
                m.add("Torso", spike("metal", c + A((s * (0.72 + 0.42 * i), 0.85 - 0.18 * i, 0.05)), c + A((s * (1.0 + 0.52 * i), 1.65 - 0.25 * i, 0.12)), 0.15, n=5, box=0.1), gear=True)
        m.pair("Fore", band("metal", lerp(e, w, 0.55), 0.32, 0.32, 0.34, 0.07, n=8, sq=0) + limb("metal", [lerp(e, w, 0.6) + A((0.3, 0, 0)), lerp(e, w, 0.6) + A((0.42, -0.45, 0.1)), lerp(e, w, 0.6) + A((0.36, -0.9, 0.2))], [0.09, 0.07, 0.06], n=5, box=0), gear=True)
    return m


@design("frost_elemental")
def _(k):
    m = new(k, ice=(172, 222, 255), rune=(236, 248, 255), glow=(214, 242, 255), snow=(244, 250, 255), skin=(120, 180, 226), eye=(60, 150, 255), dark=(48, 84, 130))
    F = m.F
    c = A((0, 2.55, 0))
    m.joint("Torso", None, c)
    # a snowflake stood on end with a face at its heart: a queen of splinters
    m.add("Torso", gem("ice", c, 0.72, 2.5, 0.60, n=6, low=0.62) + gem("rune", c + A((0, 0.1, -0.20)), 0.40, 1.5, 0.45, n=6, low=0.55, box=0))
    for i in range(6):
        a = math.radians(60 * i + 30)
        d = A((math.cos(a), math.sin(a), 0.10))
        m.add("Torso", gem("ice", c + d * 1.05, 0.26, 1.7, 0.18, n=4, R=rotm("z", math.degrees(a) - 90), box=0.4))
        for s in (1, -1):
            b = c + d * 1.15
            d2 = A((math.cos(a + s * 0.95), math.sin(a + s * 0.95), 0.08))
            m.add("Torso", spike("rune", b, b + d2 * 0.62, 0.11, n=4, box=0))
    h = c + A((0, 0.55, -0.42))
    m.add("Torso", hull("snow", [h + A(p) for p in ((-0.36, 0.42, 0), (0.36, 0.42, 0), (0, 0.60, -0.05), (0, 0.10, -0.22), (0.30, -0.10, -0.02), (-0.30, -0.10, -0.02), (0, -0.52, -0.05), (0, 0, 0.3))]) + eyes(h + A((0.17, 0.12, -0.14)), 0.24, 0.12, 16, socket="dark"))
    F.update(headc=h, headr=0.5)

    def orb(J, p, i, a):
        m.add(J, gem("rune" if i % 2 else "ice", p, 0.18, 0.85, n=5, R=rotm("x", 12)))

    orbits(m, 5, 1.75, c - A((0, 0.7, 0)), orb, 0.2)
    return m


@design("storm_elemental")
def _(k):
    m = new(k, cloud=(92, 100, 128), cloud2=(130, 140, 170), glow=(190, 232, 255), skin=(60, 66, 90), rune=(230, 246, 255))
    F = m.F
    c = A((0, 3.0, 0))
    m.joint("Torso", None, c)
    # a thunderhead on a waterspout, two great cloud fists
    for i in range(6):
        u = i / 5
        m.add("Torso", limb("cloud" if i % 2 else "cloud2", [c + A((0.18 * math.sin(i * 1.7), -2.75 + 0.45 * i, 0.18 * math.cos(i * 1.7))), c + A((0.18 * math.sin(i * 1.7 + 1), -2.35 + 0.45 * i, 0.18 * math.cos(i * 1.7 + 1)))], [0.12 + 0.62 * u, 0.24 + 0.68 * u], n=9, sq=0, cap=(0.1, 0.1), box=0.7))
    rng = random.Random(4)
    for x, y, z, r in ((0, 0.45, 0, 0.92), (0.82, 0.38, 0.05, 0.66), (-0.82, 0.42, 0.05, 0.68), (0.42, 0.98, 0.1, 0.62), (-0.40, 1.02, 0.1, 0.60), (0, 0.55, 0.62, 0.72), (0.40, 0.02, -0.40, 0.52), (-0.42, 0.0, -0.40, 0.54)):
        m.add("Torso", blob("cloud" if y < 0.6 else "cloud2", c + A((x, y, z)), (r, r * 0.78, r * 0.9), seg=(5, 9), k=2.1, box=0.7 if r > 0.6 else 0))
    h = c + A((0, 0.55, -0.82))
    m.add("Torso", blob("skin", h, (0.55, 0.42, 0.25), seg=(5, 8), box=0) + eyes(h + A((0.22, 0.06, -0.22)), 0.32, 0.20, 26, socket=None) + limb("glow", [h + A((-0.32, -0.20, -0.18)), h + A((-0.12, -0.14, -0.24)), h + A((0.08, -0.24, -0.24)), h + A((0.32, -0.16, -0.18))], [0.02, 0.05, 0.05, 0.02], n=4, sq=0, box=0))
    F.update(headc=h, headr=0.6)
    for s in (1, -1):
        z = [c + A((s * 0.35, 1.45, 0.05)), c + A((s * 0.75, 1.95, 0.0)), c + A((s * 0.62, 2.0, 0.0)), c + A((s * 1.15, 2.75, 0.05))]
        m.add("Torso", limb("glow", z, [0.13, 0.12, 0.13, 0.015], n=4, sq=0, box=0.5))

    def orb(J, p, i, a):
        if i < 2:
            m.add(J, blob("cloud", p, (0.62, 0.52, 0.62), seg=(5, 8), k=2.1) + blob("cloud2", p + A((0.1, 0.30, 0.05)), 0.40, seg=(4, 7), box=0) + limb("glow", [p + A((0, -0.35, 0)), p + A((0.18, -0.75, 0)), p + A((-0.05, -0.80, 0)), p + A((0.12, -1.45, 0))], [0.08, 0.07, 0.08, 0.01], n=4, sq=0, box=0.2))
        else:
            m.add(J, gem("rune", p, 0.12, 0.6, n=4, R=rotm("z", 30 * i)))

    c1 = c - A((0, 0.35, 0))
    for i in range(5):
        nm = "Orb%d" % (i + 1)
        m.joint(nm, "Torso", c1)
        a = (0, math.pi, 0.9, 2.4, 4.7)[i]
        orb(nm, c1 + A((math.cos(a) * 1.95, 0.1 * i, math.sin(a) * 1.95)), i, a)
    return m


# ── naga: a warrior to the waist, a serpent after ────────────────────────────
def coil(m, y=0.9, n=6, L=1.3, r0=0.78, r1=0.10, parent=None, slot="skin", belly="skin2", spine_=None, tip=None):
    """Seg1..n along the ground behind"""
    for i in range(n):
        u0, u1 = i / n, (i + 1) / n
        ra, rb = r0 + (r1 - r0) * u0 ** 1.2, r0 + (r1 - r0) * u1 ** 1.2
        a = A((0.12 * math.sin(i * 1.4) * 0, max(ra * 0.92, y * (1 - 1.6 * u0)), L * i))
        b = A((0, max(rb * 0.92, y * (1 - 1.6 * u1)), L * (i + 1)))
        J = "Seg%d" % (i + 1)
        m.joint(J, parent if i == 0 else "Seg%d" % i, a)
        m.add(J, limb(slot, [a - A((0, 0, ra * 0.25)), lerp(a, b, 0.5), b], [(ra, ra * 0.92), ((ra + rb) / 2 * 1.03, (ra + rb) / 2 * 0.95), (rb, rb * 0.92)], n=9, sq=0.05, cap=(0.4, 0.4 if i < n - 1 else 1.5)))
        m.add(J, limb(belly, [a - A((0, ra * 0.28, 0)), b - A((0, rb * 0.28, 0))], [(ra * 0.80, ra * 0.74), (rb * 0.80, rb * 0.74)], n=8, sq=0.25, box=0))
        if spine_:
            for q in range(2):
                p = lerp(a, b, 0.25 + 0.5 * q) + A((0, (ra + rb) * 0.45, 0))
                m.add(J, spike(spine_, p, p + A((0, 0.45, 0.30)) * (1 - 0.6 * u0), 0.14 * (1 - 0.5 * u0), n=4, box=0, flat=0.5))
        m.F["segend"] = (J, b, rb)
    return m


def cobra(m, J="Head", hood_=1.0, slot="skin", low="skin2", mark="accent"):
    """a snake's head with a spread hood"""
    c, r = m.F["head"] + A((0, 0.42, -0.12)), 0.46
    g = limb(slot, [c + A((0, 0, 0.42)), c, c + A((0, -0.05, -0.45)), c + A((0, -0.12, -0.85))], [(0.30, 0.28), (0.44, 0.36), (0.38, 0.27), (0.20, 0.14)], n=8, sq=0.2, mid=1)
    g = g + eyes(c + A((0.31, 0.12, -0.38)), 0.24, 0.17, 24) + spike("bone", c + A((0.12, -0.18, -0.74)), c + A((0.11, -0.52, -0.80)), 0.05, n=4, box=0) + spike("bone", c + A((-0.12, -0.18, -0.74)), c + A((-0.11, -0.52, -0.80)), 0.05, n=4, box=0)
    if hood_:
        q = hood_
        for s, sl in ((0.0, slot), (-0.06, low)):
            pts = [(-0.18, 0.55), (-0.62 * q, 0.35), (-0.88 * q, -0.10), (-0.72 * q, -0.62), (-0.32, -1.02), (0.32, -1.02), (0.72 * q, -0.62), (0.88 * q, -0.10), (0.62 * q, 0.35), (0.18, 0.55)]
            m.add(J, plate(sl, [(x * (0.86 if s else 1), y_ * (0.88 if s else 1)) for x, y_ in pts], c + A((0, 0.02, 0.30 + s)), (1, 0, 0), (0, 1, 0.18), 0.05, 0.06, bend=0.0, box=0.8 if not s else 0))
        for s in (1, -1):
            m.add(J, blob(mark, c + A((s * 0.48 * q, -0.15, 0.17)), (0.13, 0.22, 0.05), seg=(3, 7), box=0))
    m.add(J, g)
    m.joint("Jaw", J, c + A((0, -0.18, 0.02)))
    m.add("Jaw", limb(low, [c + A((0, -0.25, 0.10)), c + A((0, -0.32, -0.40)), c + A((0, -0.28, -0.74))], [(0.28, 0.10), (0.24, 0.09), (0.12, 0.06)], n=6, sq=0.3, box=0.5) + limb("gum", [c + A((0, -0.25, -0.5)), c + A((0, -0.34, -1.05))], [(0.03, 0.02), (0.015, 0.01)], n=4, box=0))
    m.F.update(headc=c, headr=r, crown=c + A((0, 0.36, 0)))
    return m


NAGA = dict(bone=(244, 238, 220), gum=(190, 70, 80), claw=(60, 70, 66), wood=(110, 84, 60), dark=(26, 34, 36), leather=(116, 84, 58), belt=(96, 68, 50))


def naga_(m, build="normal", hood_=1.0, two=False, n=6, spine_=None, r0=0.78, **o):
    B.biped(m, build, hunch=8, legs=False, leg=2.35, claws="claw", **o)
    F = m.F
    hip = F["hip"]
    # the waist runs down into the first coil
    m.add("Torso", limb("skin", [hip + A((0, 0.35, 0)), A((0, 1.45, -0.12)), A((0, 0.95, 0.15))], [(F["tw"] * 0.36, F["td"] * 0.42), (0.66, 0.62), (0.76, 0.70)], n=9, sq=0.1, mid=1) + limb("skin2", [hip + A((0, 0.35, -0.12)), A((0, 1.45, -0.28)), A((0, 0.85, -0.05))], [(F["tw"] * 0.26, F["td"] * 0.38), (0.50, 0.56), (0.56, 0.62)], n=8, sq=0.2, mid=1, box=0))
    coil(m, 0.9, n, 1.3, r0, 0.10, spine_=spine_)
    if two:
        sh, a, w = F["sh"], F["arm"], F["armw"] * 0.88
        s0 = sh + A((-0.06, -0.72, -0.02))
        m.jpair("Arm*2", "Torso", s0)
        e = s0 + A((0.80, -0.70, -0.15))
        h = e + A((0.12, -0.25, -0.95))
        m.pair("Arm*2", limb("skin", [s0, e], [w * 0.52, w * 0.40], n=7) + limb("skin", [e, h], [w * 0.44, w * 0.32], n=7) + B.hand("skin", h + A((0, -0.08, -0.10)), w * 0.55, "claw", 3))
        F["hand2"] = h + A((0, -0.18, -0.12))
    return m


@design("naga")
def _(k):
    m = new(k, skin2=(224, 214, 150), trim=(220, 180, 90), metal=(176, 180, 186), edge=(226, 230, 236), **NAGA)
    naga_(m)
    cobra(m)
    W.bandolier(m, pots=False) if False else None
    W.limb_ring and m.pair("Arm", band("trim", lerp(m.F["sh"], m.F["el"], 0.6), 0.36, 0.36, 0.16, 0.05, n=8, box=0), gear=True)
    W.weapon(m, "spear")
    return m


@design("naga_siren")
def _(k):
    m = new(k, skin2=(222, 232, 214), hair=(70, 60, 120), trim=(236, 196, 110), glow=(170, 246, 236), cloth=(214, 120, 150), fin=(120, 196, 206), **NAGA)
    naga_(m, "slender", spine_="fin", r0=0.62, pecs=True)
    F = m.F
    H.human(m, slot="skin", ears=0.0, hair="hair", style="long")
    c, r = F["headc"], F["headr"]
    for s in (1, -1):  # (fins for ears)
        m.add("Head", plate("fin", [(0, -0.12), (0.35, 0.05), (0.72, 0.42), (0.52, 0.02), (0.68, -0.18), (0.30, -0.28)], c + A((s * r * 0.8, 0.05, 0.05)), (s, 0, 0.45), (0, 1, 0), 0.02, 0.03))
    W.circlet(m)
    W.beads(m, "trim", "glow")
    m.add("Torso", W.G() if hasattr(W, "W") else G())
    for u, w_ in ((0.10, 0.0),):
        m.add("Torso", band("trim", F["spine"](0.10), F["tw"] * 0.40, F["td"] * 0.48, 0.18, 0.05, n=10, box=0), gear=True)
        for i in range(7):
            a = 2 * math.pi * i / 7
            p = F["spine"](0.08) + A((math.cos(a) * F["tw"] * 0.42, 0, math.sin(a) * F["td"] * 0.5))
            m.add("Torso", tuft("cloth", p, (math.cos(a) * 0.4, -1, math.sin(a) * 0.4), 0.95, 0.42, 0.0, up=(math.cos(a), 0, math.sin(a)), thick=0.12), gear=True)
    # the song in her hands
    for s in (1, -1):
        h = F["hand"] * A((s, 1, 1))
        m.add(F["armJ"] + ("R" if s > 0 else "L"), gem("glow", h + A((0, -0.25, -0.25)), 0.20, 0.42, n=6, box=0.4), gear=True)
    return m


@design("naga_myrmidon")
def _(k):
    m = new(k, skin2=(206, 210, 150), metal=(214, 176, 92), trim=(250, 218, 130), edge=(255, 240, 190), cloth=(150, 50, 56), plume=(190, 56, 60), **NAGA)
    naga_(m, "hulking", two=True, r0=0.95, spine_="metal", head=0.6)
    F = m.F
    cobra(m, hood_=1.15)
    W.breast(m, "metal", "trim", mark=None)
    W.pads(m, "metal", 0.62, "trim", layers=2)
    c = F["headc"]
    m.add("Head", blob("metal", c + A((0, 0.16, 0.02)), (0.48, 0.32, 0.52), seg=(5, 9), flat=0.0) + spike("trim", c + A((0, 0.42, -0.25)), c + A((0, 0.95, -0.50)), 0.12, n=5), gear=True)
    W.tassets(m, "metal", 7, 0.8, 0.5, trim="trim")
    W.weapon(m, "scimitar")
    hold(m, X.sword(2.1, 0.30, "metal", style="curved"), 40, "L")
    for s in (1, -1):
        g = X.sword(1.6, 0.26, "metal", style="curved").turn(rotm("x", -62)).move(*F["hand2"])
        m.add("Arm" + ("R" if s > 0 else "L") + "2", g if s > 0 else g.mirror(), gear=True)
    return m


@design("naga_tidecaller")
def _(k):
    m = new(k, skin2=(190, 226, 220), metal=(236, 194, 96), trim=(255, 226, 140), edge=(255, 244, 200), glow=(120, 236, 255), cloth=(44, 96, 150), cloth2=(70, 150, 196), fin=(80, 190, 214), **NAGA)
    naga_(m, "normal", r0=0.88, n=6, spine_="fin")
    F = m.F
    cobra(m, hood_=1.45, mark="glow")
    c = F["headc"]
    for i in range(7):  # (a crown like a breaking wave)
        a = math.radians(-60 + 20 * i)
        d = A((math.sin(a), math.cos(a) * 0.9, -0.1))
        p = c + A((math.sin(a) * 0.40, 0.18 + 0.18 * math.cos(a), -0.02))
        m.add("Head", spike("trim", p, p + d * (1.05 if i % 2 else 0.72), 0.12, n=4, box=0.2), gear=True)
    m.add("Head", gem("glow", c + A((0, 0.42, -0.30)), 0.18, 0.28, n=6, box=0), gear=True)
    W.gorget(m, "metal", "trim", 1.2)
    W.sleeves(m, "cloth", "trim")
    W.cape(m, "cloth", L=2.4, trim="trim", rag=0.1)
    W.beads(m, "trim", "glow")
    W.tassets(m, "cloth2", 7, 1.0, 0.5, trim="trim")
    W.weapon(m, "trident", k=1.15)
    return m


# ── merfolk ──────────────────────────────────────────────────────────────────
MER = dict(bone=(240, 236, 214), claw=(56, 76, 80), wood=(120, 104, 84), dark=(20, 34, 42), leather=(90, 110, 104), belt=(70, 96, 96), metal=(196, 206, 210), edge=(234, 242, 244), trim=(226, 200, 130), rope=(190, 170, 120))


def mer(m, build="normal", crest=1.0, fin="fin", **o):
    """a scaled swimmer: a fish's tail hanging below, fins, a sharp face"""
    o.setdefault("hunch", 6)
    B.biped(m, build, legs=False, leg=4.1, claws="claw", **o)
    F = m.F
    hip = F["hip"]
    w, d = F["tw"] * 0.40, F["td"] * 0.48
    P = [hip + A((0, 0.10, 0)), hip + A((0, -0.85, -0.10)), hip + A((0, -1.70, 0.05)), hip + A((0, -2.50, 0.35)), hip + A((0, -3.15, 0.80))]
    R = [1.0, 0.92, 0.68, 0.42, 0.20]
    for i in range(4):
        J = "Seg%d" % (i + 1)
        m.joint(J, "Torso" if i == 0 else "Seg%d" % i, P[i])
        m.add(J, limb("skin", [P[i] + A((0, 0.08, 0)), P[i + 1]], [(w * R[i], d * R[i]), (w * R[i + 1], d * R[i + 1])], n=9, sq=0.05, cap=(0.3, 0.4)))
        m.add(J, limb("skin2", [P[i] + A((0, 0.05, -d * 0.18)), P[i + 1] + A((0, 0, -d * 0.12))], [(w * R[i] * 0.72, d * R[i] * 0.90), (w * R[i + 1] * 0.72, d * R[i + 1] * 0.95)], n=8, sq=0.1, box=0))
        if i in (1, 2):
            g = plate(fin, [(0, -0.35), (0.55, -0.55), (0.42, -0.10), (0.30, 0.25), (0, 0.35)], lerp(P[i], P[i + 1], 0.4) + A((w * R[i] * 0.8, 0, 0)), (1, 0, 0.35), (0, 1, 0), 0.02, 0.03, box=0.2)
            m.add(J, g + g.mirror())
    e = P[4]
    for s in (1, -1):
        m.add("Seg4", plate(fin, [(0, 0.12), (s * 0.42, 0.55), (s * 1.25, 0.78), (s * 0.85, 0.42), (s * 0.98, 0.10), (s * 0.45, 0.10), (0, -0.15)], e, (1, 0, 0), unit(A((0, -0.75, 0.75))), 0.03, 0.04))
    # the head: a wedge with gills, a crest of spines and skin
    c = F["head"] + A((0, 0.42, -0.10))
    r = F["hr"] * 0.78
    m.add("Head", limb("skin", [c + A((0, 0.05, r * 0.6)), c, c + A((0, -0.08, -r * 0.7)), c + A((0, -0.22, -r * 1.05))], [(r * 0.55, r * 0.68), (r * 0.80, r * 0.95), (r * 0.62, r * 0.66), (r * 0.36, r * 0.34)], n=9, sq=0.15, mid=1) + eyes(c + A((r * 0.60, 0.05, -r * 0.62)), r * 0.52, r * 0.42, 14))
    m.joint("Jaw", "Head", c + A((0, -r * 0.55, 0)))
    m.add("Jaw", limb("skin2", [c + A((0, -r * 0.72, 0.05)), c + A((0, -r * 0.72, -r * 0.88))], [(r * 0.48, r * 0.18), (r * 0.30, r * 0.12)], n=6, sq=0.3, box=0.4) + teeth("bone", [c + A((-r * 0.3, -r * 0.58, -r * 0.72)), c + A((0, -r * 0.58, -r * 0.95)), c + A((r * 0.3, -r * 0.58, -r * 0.72))], (0, 1, 0), r * 0.24, r * 0.09, 5))
    F.update(headc=c, headr=r, crown=c + A((0, r * 0.95, 0)))
    q = crest
    m.add("Head", plate(fin, [(-0.42, 0.10), (-0.30, 0.55 * q), (-0.05, 0.42 * q), (0.12, 0.95 * q), (0.35, 0.60 * q), (0.70, 0.90 * q), (0.72, 0.30 * q), (0.95, 0.12), (0.45, -0.25)], c + A((0, r * 0.55, 0)), (0, 0, 1), (0, 1, 0), 0.03, 0.04))
    for s in (1, -1):
        m.add("Head", plate(fin, [(0, -0.18), (0.42, -0.22), (0.30, 0.02), (0.55, 0.28), (0.10, 0.22)], c + A((s * r * 0.72, -0.02, 0.10)), (s, 0, 0.6), (0, 1, 0), 0.02, 0.03, box=0.3))
    m.pair(F["armJ"], plate(fin, [(-0.30, 0), (-0.42, 0.48), (0.0, 0.32), (0.42, 0.42), (0.38, 0)], lerp(F["el"], F["wr"], 0.4) + A((0.10, 0, 0.16)), (0, 1, 0), (0.3, 0, 1), 0.02, 0.03, box=0))
    return m


@design("merfolk_warrior")
def _(k):
    m = new(k, skin2=(214, 224, 186), fin=(232, 150, 96), shell=(232, 206, 176), **MER)
    mer(m)
    F = m.F
    for s in (1, -1):  # (a scallop on each shoulder, a third for a shield)
        c = F["sh"] * A((s, 1, 1)) + A((s * 0.12, 0.18, 0))
        for i in range(5):
            a = math.radians(-50 + 25 * i)
            m.add("Torso", spike("shell", c + A((-s * 0.12, 0, 0)), c + A((s * (0.42 * math.cos(a)), 0.30 * math.cos(a) - 0.1, math.sin(a) * 0.55)), 0.15, n=5, box=0.3 if i == 2 else 0), gear=True)
    W.belt(m)
    W.weapon(m, "trident")
    g = G()
    for i in range(7):
        a = math.radians(-60 + 20 * i)
        g = g + limb("shell", [A((0, -0.35, 0)), A((math.sin(a) * 0.45, -0.35 + math.cos(a) * 0.65, -0.14)), A((math.sin(a) * 0.72, -0.35 + math.cos(a) * 1.05, -0.02))], [(0.06, 0.05), (0.16, 0.08), (0.12, 0.05)], n=5, sq=0, box=0.6 if i == 3 else 0)
    off(m, g + blob("trim", (0, -0.35, -0.05), (0.18, 0.15, 0.12), seg=(4, 6), box=0))
    return m


@design("merfolk_tidecaller")
def _(k):
    m = new(k, skin2=(206, 232, 226), fin=(170, 120, 210), cloth=(66, 110, 150), cloth2=(120, 176, 196), glow=(150, 240, 255), pearl=(250, 244, 250), coral=(236, 110, 110), **MER)
    mer(m, "slender", crest=1.35)
    F = m.F
    c = F["headc"]
    for s in (1, -1):  # (coral antlers)
        p = c + A((s * 0.20, 0.32, 0.05))
        q = p + A((s * 0.35, 0.62, 0.08))
        m.add("Head", limb("coral", [p, lerp(p, q, 0.5) + A((s * 0.08, 0, 0)), q], [0.08, 0.07, 0.03], n=5, box=0.3) + limb("coral", [lerp(p, q, 0.5), lerp(p, q, 0.5) + A((s * 0.42, 0.22, 0))], [0.06, 0.02], n=5, box=0) + limb("coral", [q, q + A((-s * 0.12, 0.32, 0))], [0.05, 0.015], n=4, box=0), gear=True)
    W.beads(m, "pearl", "glow")
    W.shawl(m, "cloth2", trim="trim")
    W.tassets(m, "cloth", 7, 1.1, 0.42, trim="trim")
    hold(m, X.staff(2.8, "orb", 1.2, haft="coral"), 14)
    return m


@design("merfolk_harpooner")
def _(k):
    m = new(k, skin2=(222, 220, 176), fin=(96, 170, 120), cloth=(96, 120, 96), glass=(180, 230, 240), **MER)
    mer(m, "lean", crest=0.55, hunch=14)
    F = m.F
    W.bandolier(m, pots=False)
    W.rope(m)
    m.add("Torso", X.javelins(3, 2.6, "bone").turn(rotm("z", 24)).move(*(F["spine"](0.6) + F["back"] * F["td"] * 0.62)), gear=True)
    c, r = F["headc"], F["headr"]
    m.add("Head", limb("bone", [c + A((0, -0.18, -r * 0.95)), c + A((0, 0.02, -r * 1.9)), c + A((0, 0.08, -r * 2.7))], [0.12, 0.07, 0.015], n=5), gear=False)  # (a swordfish's bill)
    hold(m, X.spear(3.0, "bone", "wood", tip="barb", down=1.2, size=1.2), 60)
    return m


# ── sea things ───────────────────────────────────────────────────────────────
def crab(m, w=1.35, h=0.62, d=0.95, claw=(1.0, 1.0), y=1.05, legx=1.55, eyel=0.55, legs=3):
    F = m.F
    b = A((0, y, 0))
    m.joint("Body", None, b)
    m.add("Body", blob("skin", b + A((0, 0.05, 0)), (w, h, d), seg=(6, 12), k=2.4, flat=-0.35) + blob("skin2", b - A((0, h * 0.30, 0)), (w * 0.85, h * 0.45, d * 0.85), seg=(4, 9), box=0))
    for s in (1, -1):
        p = b + A((s * w * 0.30, h * 0.45, -d * 0.80))
        e = p + A((s * 0.10, eyel, -0.12))
        m.add("Body", limb("skin", [p, e], [0.09, 0.07], n=6, box=0.4) + blob("eye", e + A((0, 0.10, 0)), 0.15, seg=(5, 7), box=0.5) + blob("bone", e + A((0, 0.12, -0.11)), 0.055, seg=(3, 5), box=0))
        for i in range(2):
            m.add("Body", spike("skin", b + A((s * w * (0.86 + 0.05 * i), h * 0.1, -d * 0.35 + 0.45 * i)), b + A((s * w * 1.22, h * 0.25, -d * 0.55 + 0.45 * i)), 0.13, n=4, box=0))
    m.add("Body", teeth("skin2", [b + A((-0.32, -h * 0.05, -d * 0.93)), b + A((0.32, -h * 0.05, -d * 0.93))], (0, -1, -0.1), 0.26, 0.09, 5))
    F.update(body=b, w=w, h=h, d=d)
    s0 = b + A((w * 0.72, 0.0, -d * 0.62))
    for S, q in (("R", claw[0]), ("L", claw[1])):
        m.joint("Arm" + S, "Body", s0 * A((1 if S == "R" else -1, 1, 1)))
        e = s0 + A((0.62, 0.18, -0.25))
        h_ = e + A((-0.10, 0.22, -0.55))
        g = limb("skin", [s0, e], [0.17, 0.20], n=6) + limb("skin", [e, h_], [0.19, 0.18], n=6, box=0.4)
        pc = h_ + A((-0.02, 0.08 * q, -0.42 * q))
        g = g + blob("skin", pc, (0.40 * q, 0.46 * q, 0.55 * q), seg=(5, 9), k=2.4)
        g = g + horn("skin", [pc + A((0.02, 0.22 * q, -0.30 * q)), pc + A((0.02, 0.45 * q, -0.85 * q)), pc + A((-0.02, 0.10 * q, -1.30 * q))], 0.23 * q, 0.03, n=6, mid=1) + horn("skin2", [pc + A((0, -0.24 * q, -0.30 * q)), pc + A((0, -0.30 * q, -0.75 * q)), pc + A((0, -0.05 * q, -1.10 * q))], 0.17 * q, 0.03, n=6, mid=1, tone=0.95)
        g = g + teeth("bone", [pc + A((0.02, 0.18 * q, -0.55 * q)), pc + A((0.0, 0.12 * q, -1.05 * q))], (0, -1, 0), 0.13 * q, 0.06 * q, 3)
        m.add("Arm" + S, g if S == "R" else g.mirror())
    for i in range(legs):
        at = b + A((w * 0.78, -h * 0.20, -d * 0.25 + 0.42 * i))
        fz = at[2] + (-0.45, 0.10, 0.70)[i]
        B.bug_leg(m, "Leg*%d" % (i + 1), "Body", at, None, at + A((legx * 0.48, 0.55, (fz - at[2]) * 0.4)), A((w * 0.78 + legx, 0, fz)), r=0.13, slot="skin", tip="claw", joint2="skin2")
    return m


@design("reef_crab")
def _(k):
    m = new(k, eye=(34, 30, 34), coral=(240, 120, 140), coral2=(250, 190, 90), weed=(90, 160, 110), bone=(250, 246, 236), claw=(90, 50, 40), glow=(255, 255, 255))
    m.glow = m.glow - {"eye"}
    crab(m, claw=(1.45, 0.75))
    b, h = m.F["body"], m.F["h"]
    # a reef on its back: a branch coral, a brain, a fan, weed
    p = b + A((0.35, h * 0.85, 0.15))
    for i in range(5):
        a = -0.9 + 0.45 * i
        q = p + A((math.sin(a) * 0.55, 0.75 + 0.2 * (i % 2), 0.1 * i - 0.2))
        m.add("Body", limb("coral", [p, lerp(p, q, 0.55) + A((math.sin(a) * 0.12, 0, 0)), q], [0.12, 0.10, 0.07], n=6, box=0.25) + blob("coral", q, 0.10, seg=(3, 6), box=0), gear=True)
    m.add("Body", blob("coral2", b + A((-0.45, h * 0.95, 0.10)), (0.42, 0.34, 0.40), seg=(5, 8), jag=0.1, seed=3), gear=True)
    for i in range(4):
        m.add("Body", tuft("weed", b + A((-0.2 + 0.15 * i, h * 0.8, 0.55)), (0.2 * (i - 1.5), 1, 0.3), 1.0 + 0.2 * (i % 2), 0.16, 0.2), gear=True)
    return m


@design("brine_crab")
def _(k):
    m = new(k, eye=(34, 30, 34), shell=(222, 214, 198), bone=(250, 246, 236), claw=(60, 76, 84), glow=(255, 255, 255), skin2=(214, 224, 220))
    m.glow = m.glow - {"eye"}
    crab(m, w=0.95, h=0.70, d=0.90, claw=(0.95, 0.95), y=1.2, legx=1.25, eyel=0.85)
    b = m.F["body"]
    for i, (x, z, q) in enumerate(((0.1, 0.0, 1.0), (-0.42, 0.25, 0.75), (0.45, 0.35, 0.8), (-0.25, -0.35, 0.6), (0.42, -0.25, 0.55), (0.0, 0.55, 0.65))):
        p = b + A((x, 0.58 - 0.22 * (x * x + z * z), z))
        m.add("Body", lathe("shell", [(-0.05, 0.27 * q), (0.38 * q, 0.15 * q), (0.36 * q, 0.10 * q), (0.12 * q, 0.06 * q)], n=7, R=basis(unit(A((x * 0.9, 1, z * 0.9)))), at=p, cap=(True, False), box=0.35), gear=True)
    return m


@design("kraken_spawn")
def _(k):
    m = new(k, skin2=(236, 176, 206), accent=(240, 180, 214), claw=(60, 40, 58), bone=(240, 230, 210), sucker=(250, 214, 226), horn=(90, 56, 86))
    F = m.F
    b = A((0, 3.1, 0.35))
    m.joint("Body", None, b)
    # a mantle thrown back, two great eyes, a beak in a nest of arms
    m.add("Body", limb("skin", [b + A((0, -0.75, -0.35)), b + A((0, 0.0, -0.1)), b + A((0, 1.0, 0.45)), b + A((0, 2.0, 1.15))], [(0.72, 0.68), (1.02, 0.95), (0.98, 0.90), (0.20, 0.18)], n=10, sq=0, mid=1))
    for s in (1, -1):
        m.add("Body", plate("accent", [(0, -0.55), (0.75, -0.25), (0.95, 0.35), (0.35, 0.75), (0, 0.85)], b + A((s * 0.62, 1.15, 0.65)), (s, 0.15, 0.2), unit(A((0, 1, 0.7))), 0.05, 0.05))
        e = b + A((s * 0.72, -0.25, -0.62))
        m.add("Body", blob("skin", e, 0.40, seg=(5, 8), box=0.4) + eye(e + A((s * 0.10, 0.02, -0.30)), 0.46, 0.34, 14 * s, d=unit(A((s * 0.35, 0, -1))), pupil="dark"))
        m.add("Body", limb("skin", [e + A((-s * 0.25, 0.30, -0.20)), e + A((s * 0.32, 0.42, -0.10))], [0.13, 0.12], n=5, box=0))
    for i in range(5):
        m.add("Body", spike("horn", b + A((0, 0.55 + 0.32 * i, -0.72 + 0.34 * i)), b + A((0, 1.05 + 0.32 * i, -0.85 + 0.34 * i)), 0.14, n=5, box=0))
    m.add("Body", horn("horn", [b + A((0, -0.75, -0.65)), b + A((0, -0.85, -1.05)), b + A((0, -1.10, -1.15))], 0.24, 0.02, n=6, mid=1))
    F.update(body=b, headc=b, headr=0.9)
    for i in range(8):
        a = math.radians(-157.5 + 45 * i)
        d = A((math.sin(a), 0, -math.cos(a)))
        p0 = b + A((0, -0.85, -0.25)) + d * 0.45
        p1 = p0 + d * 0.95 + A((0, -0.35 + 0.15 * (i % 2), 0))
        p2 = p1 + d * 0.75 + A((0, -1.25, 0))
        p2[1] = 0.45
        p3 = p2 + d * 0.95 + A((0, -0.18, 0))
        p4 = p3 + d * 0.55 + A((0, 0.45 + 0.2 * (i % 2), 0))
        J = "Tent%d" % (i + 1)
        m.joint(J, "Body", p0)
        m.add(J, limb("skin", [p0, p1, p2], [0.30, 0.29, 0.22], n=7, sq=0, mid=1) + limb("sucker", [p0 - A((0, 0.09, 0)), p1 - d * 0.10 - A((0, 0.10, 0)), p2 - d * 0.10], [0.21, 0.20, 0.14], n=5, sq=0, mid=1, box=0))
        m.joint(J + "b", J, p2)
        m.add(J + "b", limb("skin", [p2, p3, p4], [0.22, 0.16, 0.03], n=7, sq=0, mid=1) + limb("sucker", [p2 - A((0, 0.05, 0)), p3 + A((0, 0.07, 0)) + d * 0.06, p4 + d * 0.02], [0.15, 0.11, 0.02], n=5, sq=0, mid=1, box=0))
    return m


@design("abyss_serpent")
def _(k):
    m = new(k, skin2=(120, 200, 220), fin=(70, 170, 214), glow=(110, 246, 255), horn=(150, 200, 226), claw=(40, 60, 90), bone=(236, 246, 246), gum=(60, 90, 130), dark=(12, 18, 34))
    F = m.F
    kj = {j["name"]: j["at"] for j in k["joints"]} if isinstance(k["joints"][0], dict) else {}
    # the coils on the ground, the front of it reared high
    n0 = A((0, 1.0, 0.2))
    m.joint("Neck", None, n0)
    P = [A((0, 0.95, 0.75)), A((0, 1.1, -0.35)), A((0, 2.6, -1.15)), A((0, 4.0, -0.75)), A((0, 4.85, -1.05))]
    m.add("Neck", limb("skin", P, [(0.86, 0.80), (0.88, 0.84), (0.80, 0.80), (0.66, 0.68), (0.50, 0.52)], n=10, sq=0.05, mid=2))
    m.add("Neck", limb("skin2", [p + A((0, -0.10 if i < 2 else 0, -0.18 if i > 0 else 0)) for i, p in enumerate(P)], [(0.66, 0.66), (0.68, 0.72), (0.60, 0.70), (0.48, 0.58), (0.36, 0.44)], n=8, sq=0.25, mid=2, box=0))
    hd = P[4]
    m.joint("Head", "Neck", hd)
    c = hd + A((0, 0.30, -0.35))
    r = 0.62
    m.add("Head", limb("skin", [c + A((0, 0, 0.62)), c, c + A((0, -0.02, -0.62)), c + A((0, -0.18, -1.55))], [(0.50, 0.46), (0.66, 0.52), (0.50, 0.36), (0.24, 0.18)], n=9, sq=0.2, mid=1) + eyes(c + A((0.50, 0.18, -0.42)), 0.42, 0.24, 26))
    for s in (1, -1):
        m.add("Head", teeth("bone", [c + A((s * 0.36, -0.30, -0.45)), c + A((s * 0.16, -0.30, -1.50))], (0, -1, -0.1), 0.36, 0.10, 5))
        m.add("Head", horn("horn", [c + A((s * 0.36, 0.32, 0.20)), c + A((s * 0.75, 0.75, 0.95)), c + A((s * 0.62, 1.25, 1.75))], 0.18, 0.02, n=6, mid=1))
        m.add("Head", plate("fin", [(0, -0.35), (0.62, -0.62), (0.50, -0.22), (0.95, 0.05), (0.60, 0.22), (0.80, 0.62), (0, 0.42)], c + A((s * 0.58, 0.0, 0.30)), (s, 0, 0.65), (0, 1, 0), 0.03, 0.04))
    m.joint("Jaw", "Head", c + A((0, -0.28, 0.10)))
    m.add("Jaw", limb("skin", [c + A((0, -0.42, 0.25)), c + A((0, -0.62, -0.55)), c + A((0, -0.55, -1.40))], [(0.46, 0.16), (0.36, 0.15), (0.16, 0.10)], n=7, sq=0.3) + teeth("bone", [c + A((0.28, -0.48, -0.45)), c + A((0.12, -0.46, -1.32))], (0, 1, 0), 0.28, 0.09, 4) + teeth("bone", [c + A((-0.28, -0.48, -0.45)), c + A((-0.12, -0.46, -1.32))], (0, 1, 0), 0.28, 0.09, 4) + limb("gum", [c + A((0, -0.38, 0.1)), c + A((0, -0.44, -1.1))], [(0.26, 0.05), (0.10, 0.03)], n=5, box=0))
    F.update(headc=c, headr=r, crown=c + A((0, 0.5, 0)))
    # a sail from the brow down the back, lamps along the side
    m.add("Neck", plate("fin", [(4.75, -1.0 + 0.50), (4.9, 0.25), (4.2, 0.05 + 0.35), (3.9, 0.75), (3.2, 0.15), (2.8, 0.55), (2.2, 0.0), (1.9, 0.60), (1.75, 1.0), (1.6, 0.2), (2.6, -0.7), (3.9, -0.4)], (0, 0, 0), (0, 1, 0), (0, 0, 1), 0.04, 0.04, box=0.5))
    for i in range(4):
        u = 0.25 + 0.18 * i
        p = P[1] + (P[3] - P[1]) * u + A((0.74 - 0.05 * i, 0, -0.18 * math.sin(math.pi * u)))
        m.add("Neck", blob("glow", p, (0.08, 0.14, 0.14), seg=(3, 6), box=0) + blob("glow", p * A((-1, 1, 1)), (0.08, 0.14, 0.14), seg=(3, 6), box=0))
    n = 6
    for i in range(n):
        J = "Seg%d" % (i + 1)
        r0, r1 = 0.86 * (1 - 0.13 * i), 0.86 * (1 - 0.13 * (i + 1))
        a, b = A((0, max(0.35, r0 * 1.02), 0.75 + 1.35 * i)), A((0, max(0.30, r1 * 1.02), 0.75 + 1.35 * (i + 1)))
        m.joint(J, None if i == 0 else "Seg%d" % i, a)
        m.add(J, limb("skin", [a - A((0, 0, 0.2)), lerp(a, b, 0.5), b], [(r0, r0), ((r0 + r1) / 2 * 1.04, (r0 + r1) / 2 * 1.04), (r1, r1)], n=9, sq=0.05, cap=(0.4, 0.5)) + limb("skin2", [a - A((0, r0 * 0.22, 0)), b - A((0, r1 * 0.22, 0))], [(r0 * 0.8, r0 * 0.82), (r1 * 0.8, r1 * 0.82)], n=8, sq=0.2, box=0))
        m.add(J, plate("fin", [(-0.05, 0), (0.35, 0.75 * (1 - 0.1 * i)), (0.70, 0.30), (1.05, 0.62 * (1 - 0.1 * i)), (1.30, 0)], a + A((0, r0 * 0.85, 0)), (0, 0, 1), (0, 1, 0), 0.03, 0.04, box=0.2))
        q = lerp(a, b, 0.5)
        m.add(J, blob("glow", q + A(((r0 + r1) / 2, 0, 0)), (0.07, 0.13, 0.13), seg=(3, 6), box=0) + blob("glow", q - A(((r0 + r1) / 2, 0, 0)), (0.07, 0.13, 0.13), seg=(3, 6), box=0))
        if i == n - 1:
            for s in (1, -1):
                m.add(J, plate("fin", [(0, 0), (0.35, 0.55), (1.15, 1.35), (0.55, 1.25), (0, 0.75)], b, (s, 0.15, 0), (0, 0.1, 1), 0.03, 0.04, box=0.5))
    return m


# ── plants ───────────────────────────────────────────────────────────────────
@design("mandrake")
def _(k):
    m = new(k, skin2=(236, 210, 160), leaf=(106, 176, 78), leaf2=(150, 206, 96), flower=(180, 110, 210), trim=(250, 220, 120), eye=(40, 30, 22), dark=(60, 36, 26))
    m.glow = m.glow - {"eye"}
    F = m.F
    hip = A((0, 0.85, 0))
    b = hip + A((0, 0.45, 0))
    m.joint("Body", None, b)
    m.add("Body", limb("skin", [hip - A((0, 0.10, 0)), b, b + A((0, 0.62, 0)), b + A((0, 1.0, 0))], [(0.36, 0.34), (0.62, 0.56), (0.55, 0.50), (0.34, 0.32)], n=9, sq=0, mid=1))
    for i in range(3):
        m.add("Body", ring("skin2", b + A((0, -0.10 + 0.32 * i, 0)), 0.60 - 0.05 * abs(i - 1), 0.03, n=9, m=4))
    for i in range(6):
        a = i * 1.9
        p = b + A((math.cos(a) * 0.55, -0.1 + 0.12 * i, math.sin(a) * 0.5))
        m.add("Body", limb("skin2", [p, p + A((math.cos(a) * 0.30, -0.12, math.sin(a) * 0.30))], [0.05, 0.012], n=4, box=0))
    h = b + A((0, 1.45, 0))
    m.joint("Head", "Body", b + A((0, 0.98, 0)))
    m.add("Head", blob("skin", h, (0.60, 0.52, 0.55), seg=(6, 9), k=2.1))
    # the scream: a mouth as wide as its face
    m.add("Head", blob("dark", h + A((0, -0.16, -0.46)), (0.30, 0.30, 0.14), seg=(5, 8), box=0.3) + eye(h + A((0.24, 0.20, -0.46)), 0.24, 0.13, -24, socket=None) + eye(h + A((-0.24, 0.20, -0.46)), 0.24, 0.13, 24, socket=None))
    for i in range(9):
        a = i * 2 * math.pi / 9
        m.add("Head", tuft("leaf" if i % 2 else "leaf2", h + A((math.cos(a) * 0.12, 0.45, math.sin(a) * 0.12)), (math.cos(a) * 0.75, 1.0, math.sin(a) * 0.75), 1.15 + 0.25 * (i % 2), 0.36, 0.55, thick=0.12))
    for i in range(5):
        a = i * 2 * math.pi / 5
        m.add("Head", tuft("flower", h + A((0.05, 0.95, 0)), (math.cos(a), 0.6, math.sin(a)), 0.34, 0.24, 0.1, thick=0.2))
    m.add("Head", limb("leaf", [h + A((0, 0.4, 0)), h + A((0.05, 0.95, 0))], 0.05, n=5, box=0) + blob("trim", h + A((0.05, 1.0, 0)), 0.10, seg=(4, 6), box=0))
    F.update(headc=h, headr=0.55)
    s0 = b + A((0.52, 0.62, 0))
    m.jpair("Arm", "Body", s0)
    e, w = s0 + A((0.42, -0.30, 0)), s0 + A((0.62, -0.95, -0.15))
    g = limb("skin", [s0 - A((0.12, 0, 0)), e, w], [0.17, 0.13, 0.09], n=6, sq=0, mid=1)
    for i in range(3):
        g = g + limb("skin2", [w, w + A((0.16 * (i - 1), -0.28, -0.14))], [0.06, 0.012], n=4, box=0)
    m.pair("Arm", g)
    hp = hip + A((0.22, 0, 0))
    m.jpair("Leg", None, hp)
    g = limb("skin", [hp + A((0, 0.1, 0)), A((0.34, 0.42, -0.02)), A((0.32, 0.10, -0.08))], [0.24, 0.17, 0.12], n=6, sq=0, mid=1)
    for i in range(3):
        g = g + limb("skin2", [A((0.32, 0.12, -0.08)), A((0.32 + 0.20 * (i - 1), 0.02, -0.42))], [0.07, 0.015], n=4, box=0)
    m.pair("Leg", g)
    return m


@design("vine_lasher")
def _(k):
    m = new(k, skin=(92, 140, 66), skin2=(140, 184, 90), petal=(226, 86, 124), petal2=(255, 170, 180), trim=(255, 226, 130), claw=(74, 60, 44), leaf=(110, 170, 74), bone=(250, 240, 214), gum=(150, 36, 66), soil=(104, 78, 58))
    F = m.F
    b = A((0, 0.75, 0))
    m.joint("Body", None, b)
    m.add("Body", blob("skin", b, (0.62, 0.72, 0.62), seg=(6, 9), k=2.1) + blob("soil", (0, 0.16, 0), (1.0, 0.24, 0.95), seg=(4, 10), jag=0.12, seed=2, box=0.6))
    st = [b + A((0, 0.45, 0)), b + A((0.10, 1.15, 0.20)), b + A((0, 1.9, 0.0)), b + A((0, 2.25, -0.35))]
    m.add("Body", limb("skin", st, [0.26, 0.20, 0.18, 0.22], n=7, sq=0, mid=1))
    for i, u in enumerate((0.3, 0.6)):
        p = lerp(st[0], st[2], u)
        for s in (1, -1):
            m.add("Body", tuft("leaf", p, (s, 0.4, 0.2 * (i * 2 - 1)), 0.95, 0.42, 0.4, thick=0.12))
    # a trap of a flower: two toothed jaws in a ring of petals
    h = st[3] + A((0, 0.12, -0.10))
    m.joint("Head", "Body", st[2] + A((0, 0.15, -0.1)))
    d = unit(A((0, 0.15, -1)))
    R = basis(d, x=(1, 0, 0))
    for i in range(8):
        a = 2 * math.pi * i / 8
        o = R @ A((math.cos(a), 0, math.sin(a)))
        m.add("Head", tuft("petal" if i % 2 else "petal2", h + o * 0.32 - d * 0.05, o + d * 0.25, 1.05 + 0.15 * (i % 2), 0.55, 0.0, up=d, thick=0.14))
    m.add("Head", lathe("petal", [(-0.35, 0.22), (0.0, 0.52), (0.45, 0.58), (0.55, 0.50)], n=9, R=R, at=h, cap=(True, False)) + lathe("gum", [(0.52, 0.50), (0.1, 0.35), (-0.05, 0.05)], n=9, R=R, at=h, cap=(False, True), box=0.2))
    for i in range(12):
        a = 2 * math.pi * i / 12
        p = h + R @ A((math.cos(a) * 0.54, 0.50, math.sin(a) * 0.54))
        m.add("Head", spike("bone", p, h + R @ A((math.cos(a) * 0.32, 0.92, math.sin(a) * 0.32)), 0.07, n=4, box=0))
    F.update(headc=h, headr=0.6)
    for i in range(5):
        a = math.radians(-144 + 72 * i)
        dd = A((math.sin(a), 0, -math.cos(a)))
        p0 = A((0, 0.55, 0)) + dd * 0.45
        p1 = p0 + dd * 0.75 + A((0, 0.95 + 0.25 * (i % 2), 0))
        p2 = p1 + dd * 0.95 + A((0, -0.35, 0))
        p3 = p2 + dd * 0.65 + A((0, -0.95, 0))
        p4 = p3 + dd * 0.35 + A((0, 0.15, 0))
        J = "Tent%d" % (i + 1)
        m.joint(J, "Body", p0)
        g = limb("skin", [p0, p1, p2], [0.19, 0.16, 0.13], n=6, sq=0, mid=1)
        for q in range(3):
            p = lerp(p0, p1, 0.3 + 0.3 * q) + A((0, 0.05, 0)) + dd * 0.10
            g = g + spike("claw", p, p + dd * 0.12 + A((0.1 * (-1) ** q, 0.28, 0)), 0.055, n=4, box=0)
        m.add(J, g)
        m.joint(J + "b", J, p2)
        m.add(J + "b", limb("skin", [p2, p3, p4], [0.13, 0.09, 0.03], n=6, sq=0, mid=1) + spike("petal", p4 - dd * 0.05, p4 + dd * 0.35 + A((0, 0.12, 0)), 0.12, n=5, box=0.1) + spike("claw", lerp(p2, p3, 0.4), lerp(p2, p3, 0.4) + dd * 0.35, 0.05, n=4, box=0))
    return m


def treant_(m, old=False):
    """a tree that walks: a split trunk, a knot of a face, boughs for arms, a crown"""
    F = m.F
    hip = A((0, 3.0, 0))
    m.joint("Torso", None, hip)
    m.add("Torso", limb("skin", [hip - A((0, 0.35, 0)), hip + A((0, 1.0, 0)), hip + A((0, 2.35, 0.05)), hip + A((0, 3.1, 0))], [(0.95, 0.80), (0.82, 0.70), (1.12, 0.90), (0.92, 0.78)], n=9, sq=0, mid=1))
    for i in range(7):  # (bark in ribs)
        a = 2 * math.pi * i / 7 + 0.3
        o = A((math.cos(a), 0, math.sin(a) * 0.85))
        if abs(math.sin(a) + 1) < 0.12:
            continue
        m.add("Torso", limb("bark", [hip + o * 0.92 + A((0, -0.4, 0)), hip + o * 0.84 + A((0.05, 0.95, 0)), hip + o * 1.10 + A((0, 2.4, 0))], [(0.13, 0.10), (0.16, 0.12), (0.10, 0.08)], n=4, sq=0, box=0))
    # the face, hollow and lit, on the trunk: brows of bark, a beard of moss or roots
    h = hip + A((0, 2.55, -0.80))
    m.joint("Head", "Torso", hip + A((0, 3.0, -0.2)))
    m.add("Torso", blob("dark", h + A((0.34, 0.10, -0.05)), (0.26, 0.22, 0.12), seg=(4, 7), box=0) + blob("dark", h + A((-0.34, 0.10, -0.05)), (0.26, 0.22, 0.12), seg=(4, 7), box=0) + eyes(h + A((0.33, 0.10, -0.12)), 0.30, 0.22, 12, socket=None))
    m.add("Torso", limb("bark", [h + A((-0.08, -0.62, -0.05)), h + A((0, 0.0, -0.32)), h + A((0, 0.5, -0.05))], [(0.16, 0.12), (0.14, 0.16), (0.10, 0.08)], n=5, sq=0, box=0.2))
    for s in (1, -1):
        m.add("Torso", limb("bark", [h + A((s * 0.08, 0.28, -0.18)), h + A((s * 0.70, 0.52, 0.0))], [0.13, 0.15], n=5, box=0))
    m.add("Torso", hull("dark", [h + A(p) for p in ((-0.42, -0.70, 0.02), (0.42, -0.70, 0.02), (0.22, -0.98, 0.05), (-0.22, -0.98, 0.05), (0, -0.62, -0.02), (0, -0.8, 0.3))], box=0))
    # the crown
    F.update(headc=h, headr=0.7, hip=hip, crown=hip + A((0, 3.4, 0)))
    top = hip + A((0, 3.0, 0.05))
    for x, y, z in ((0.9, 1.2, 0.2), (-0.95, 1.1, 0.25), (0.1, 1.5, 0.5), (-0.2, 1.1, -0.6)):
        m.add("Head", limb("skin", [top, top + A((x * 0.5, y * 0.45, z * 0.4)), top + A((x, y, z))], [0.30, 0.20, 0.10], n=6, sq=0, mid=1, box=0.4))
    # arms: boughs that fork into fingers
    s0 = hip + A((1.05, 2.45, 0.0))
    m.jpair("Arm", "Torso", s0)
    e, w = s0 + A((0.85, -1.05, 0.05)), s0 + A((1.05, -2.65, -0.45))
    g = limb("skin", [s0 - A((0.3, -0.05, 0)), s0 + A((0.35, -0.15, 0)), e], [0.38, 0.36, 0.28], n=7, sq=0, mid=1) + limb("skin", [lerp(s0, e, 0.6), lerp(s0, e, 0.6) + A((0.55, 0.45, 0.1)), lerp(s0, e, 0.6) + A((0.70, 0.95, 0.1))], [0.14, 0.09, 0.03], n=5, box=0)
    m.pair("Arm", g)
    m.jpair("Fore", "Arm*", e)
    g = limb("skin", [e, lerp(e, w, 0.5) + A((0.05, 0, 0)), w], [0.27, 0.30, 0.22], n=7, sq=0, mid=1)
    for i in range(4):
        a = (i - 1.5) * 0.42
        q = w + A((0.10 * (i - 1.5) * 2, -0.42, -0.25 - 0.1 * abs(i - 1.5)))
        g = g + limb("skin", [w, q, q + A((0.12 * (i - 1.5), -0.45, -0.05))], [0.13, 0.09, 0.02], n=5, sq=0, box=0)
    m.pair("Fore", g)
    F.update(el=e, wr=w, armJ="Fore", hand=w)
    hp = A((0.62, 2.85, 0))
    kn = A((0.85, 1.45, -0.15))
    m.jpair("Leg", None, hp)
    m.pair("Leg", limb("skin", [hp + A((0, 0.2, 0)), kn], [0.50, 0.36], n=7, sq=0))
    m.jpair("Shin", "Leg*", kn)
    g = limb("skin", [kn + A((0, 0.05, 0)), A((0.92, 0.55, 0.0)), A((0.95, 0.14, 0))], [0.35, 0.40, 0.55], n=7, sq=0, mid=1)
    for i in range(5):
        a = math.radians(-70 + 62 * i)
        d = A((math.sin(a), 0, -math.cos(a)))
        g = g + limb("bark", [A((0.95, 0.30, 0)) + d * 0.35, A((0.95, 0.14, 0)) + d * 0.85, A((0.95, 0.03, 0)) + d * 1.25], [0.20, 0.13, 0.03], n=5, sq=0, box=0)
    m.pair("Shin", g)
    return top


@design("treant")
def _(k):
    m = new(k, bark=(82, 62, 46), leaf=(98, 160, 74), leaf2=(130, 188, 84), moss=(120, 160, 80), skin=(118, 88, 62), dark=(30, 24, 20), glow=(220, 255, 130))
    top = treant_(m)
    for i, (x, y, z, r) in enumerate(((0, 1.75, 0.25, 1.05), (1.05, 1.35, 0.15, 0.85), (-1.10, 1.30, 0.2, 0.88), (0.25, 1.2, -0.75, 0.72), (-0.2, 1.35, 0.95, 0.80))):
        m.add("Head", blob("leaf" if i % 2 else "leaf2", top + A((x, y, z)), (r, r * 0.72, r * 0.95), seg=(5, 8), jag=0.16, seed=i + 2, box=0.9))
    m.pair("Arm", blob("leaf", m.F["el"] + A((0.45, 0.85, 0.1)), (0.42, 0.32, 0.40), seg=(4, 7), jag=0.16, seed=4, box=0.3))
    h = m.F["headc"]
    for i in range(5):
        m.add("Torso", tuft("moss", h + A((-0.36 + 0.18 * i, -0.92, -0.02)), (0, -1, -0.15), 0.75 - 0.12 * abs(i - 2), 0.22, 0.0, up=(0, 0, -1)))
    return m


@design("elder_treant")
def _(k):
    m = new(k, bark=(78, 66, 54), leaf=(122, 158, 90), blossom=(250, 176, 206), blossom2=(255, 226, 236), moss=(136, 170, 100), skin=(108, 90, 72), dark=(28, 24, 20), glow=(255, 214, 120), cap=(224, 110, 74), stem=(236, 222, 190), horn=(176, 150, 116), trim=(240, 200, 110))
    top = treant_(m, True)
    F = m.F
    h = F["headc"]
    # a stag's crown of dead wood, hung with blossom and lamps; a beard to the belt; shelves of fungus
    for s in (1, -1):
        P = [top + A((s * 0.45, 0.35, 0)), top + A((s * 1.35, 1.15, 0.05)), top + A((s * 1.75, 2.35, -0.05)), top + A((s * 1.45, 3.35, -0.25))]
        m.add("Head", limb("horn", P, [0.28, 0.22, 0.15, 0.03], n=6, sq=0, mid=1))
        for a, b in ((P[1], A((s * 1.05, 0.55, -0.15))), (P[2], A((s * 0.95, 0.55, -0.25))), (lerp(P[1], P[2], 0.5), A((-s * 0.55, 0.85, -0.25)))):
            m.add("Head", limb("horn", [a, a + b * 0.6, a + b], [0.15, 0.10, 0.02], n=5, sq=0, box=0))
        for q, p in enumerate((P[1] + A((s * 0.75, 0.35, 0)), P[2] + A((s * 0.55, 0.30, 0)), P[3])):
            m.add("Head", blob("blossom" if q % 2 else "blossom2", p, (0.52, 0.40, 0.50), seg=(5, 7), jag=0.16, seed=q + 3, box=0.6))
        p = P[1] + A((s * 0.95, 0.40, -0.05))
        m.add("Head", limb("bark", [p, p - A((0, 0.75, 0))], 0.02, n=3, box=0) + gem("glow", p - A((0, 0.95, 0)), 0.18, 0.42, n=6, box=0.3), gear=True)
    for i, (x, y, z, r) in enumerate(((0, 1.05, 0.35, 0.85), (0.75, 0.65, 0.55, 0.62), (-0.75, 0.65, 0.5, 0.62))):
        m.add("Head", blob("leaf" if i else "blossom", top + A((x, y, z)), (r, r * 0.66, r * 0.9), seg=(5, 8), jag=0.16, seed=i + 2, box=0.7))
    for r in range(3):
        for i in range(5):
            m.add("Torso", tuft("moss", h + A((-0.42 + 0.21 * i, -0.90 - 0.42 * r, -0.04 + 0.10 * r)), (0, -1, -0.12), 1.15 - 0.15 * abs(i - 2), 0.28, 0.0, up=(0, 0, -1)))
    for i, (x, y) in enumerate(((0.85, 0.75), (-0.85, 1.25), (0.80, 1.65), (-0.80, 0.45))):
        c = F["hip"] + A((x, y, -0.25))
        m.add("Torso", blob("cap", c, (0.42, 0.10, 0.36), seg=(4, 8), flat=0.0, box=0.2) + blob("stem", c - A((0, 0.05, 0)), (0.32, 0.08, 0.27), seg=(3, 7), box=0), gear=True)
    m.pair("Arm", W.mushrooms(F["el"] + A((0.1, 0.45, 0.1)), 1.2, 3), gear=True)
    return m


# ── a chest with teeth ───────────────────────────────────────────────────────
@design("mimic")
def _(k):
    m = new(k, wood=(140, 96, 60), wood2=(110, 74, 48), trim=(226, 184, 92), gum=(176, 52, 70), bone=(246, 236, 206), claw=(80, 60, 46), skin=(150, 60, 80), glow=(255, 220, 100), dark=(30, 16, 22), gold=(250, 206, 90))
    F = m.F
    b = A((0, 1.15, 0))
    m.joint("Body", None, b)
    w, d = 1.25, 0.82
    m.add("Body", block("wood", b, (w * 2, 1.05, d * 2), 0.05, top=1.04) + block("gum", b + A((0, 0.50, 0)), (w * 1.86, 0.14, d * 1.84), 0.03, box=0))
    for x in (-0.62, 0, 0.62):
        m.add("Body", block("wood2", b + A((x, -0.02, -d - 0.015)), (0.05, 0.96, 0.05), 0.01, box=0))
    for s in (1, -1):
        m.add("Body", block("trim", b + A((s * (w - 0.10), 0, 0)), (0.28, 1.14, d * 2 + 0.12), 0.04, top=1.04, box=0.4))
    m.add("Body", block("trim", b + A((0, 0.44, 0)), (w * 2 + 0.12, 0.18, d * 2 + 0.12), 0.03, box=0))
    # the hoard and a tongue out over the lip
    for i in range(9):
        a = i * 2.4
        m.add("Body", lathe("gold", [(-0.03, 0.15), (0.03, 0.15)], n=7, R=euler(x=20 * (i % 3) - 20, z=18 * (i % 4) - 25), at=b + A((math.cos(a) * 0.7, 0.60, 0.15 + math.sin(a) * 0.4)), box=0), gear=True)
    m.add("Body", limb("gum", [b + A((0.1, 0.55, 0.1)), b + A((0.12, 0.75, -0.85)), b + A((0.18, 0.15, -1.35)), b + A((0.35, -0.55, -1.45)), b + A((0.55, -0.70, -1.85))], [(0.30, 0.10), (0.30, 0.10), (0.25, 0.09), (0.17, 0.08), (0.03, 0.03)], n=7, sq=0, mid=1, box=0.4))
    T = [b + A((-w * 0.92, 0.52, 0.5)), b + A((-w * 0.92, 0.52, -d * 0.84)), b + A((w * 0.92, 0.52, -d * 0.84)), b + A((w * 0.92, 0.52, 0.5))]
    for p, q, n in ((T[0], T[1], 3), (T[1], T[2], 7), (T[2], T[3], 3)):
        m.add("Body", teeth("bone", [p, q], (0, 1, 0), 0.42, 0.12, n))
    lj = b + A((0, 0.55, d * 0.95))
    m.joint("Lid", "Body", lj)
    # the lid, shut at rest (the animator lifts it): a barrel top, teeth, two eyes in the dark of it
    R = rotm("x", 0)
    g = limb("wood", [(-w * 0.98, 0, 0), (w * 0.98, 0, 0)], (d * 1.02, 0.72), n=12, sq=0, ref=(0, 0, 1), cap=(0, 0))
    keep = [i for i, f in enumerate(g.f) if sum(g.v[j][1] for j in f) / len(f) > -0.05]
    g = G(g.v, [g.f[i] for i in keep], [g.s[i] for i in keep], [g.t[i] for i in keep], [(A((0, 0.30, 0)), np.eye(3), A((w * 1.96, 0.66, d * 1.9)), "wood", 1.0, "Block")])
    g = g + block("dark", (0, 0.02, 0), (w * 1.9, 0.10, d * 1.9), 0.02, box=0)
    for s in (1, 0, -1):
        g = g + band("trim", A((s * (w - 0.10), 0.0, 0)), d * 1.08, 0.78, 0.26, 0.02, n=12, sq=0, R=rotm("z", 90) @ rotm("y", 90), box=0) if False else g + block("trim", (s * (w - 0.10), 0.36, 0), (0.24, 0.78, d * 1.2), 0.25, box=0)
    g = g + block("trim", (0, 0.02, -d * 1.0), (w * 2.0, 0.16, 0.14), 0.03, box=0) + block("trim", (0, 0.02, -d * 1.08), (0.42, 0.42, 0.14), 0.04, box=0)
    for n_, p, q in ((7, A((-w * 0.92, -0.04, -d * 0.92)), A((w * 0.92, -0.04, -d * 0.92))), (3, A((w * 0.95, -0.04, -d * 0.9)), A((w * 0.95, -0.04, 0.3))), (3, A((-w * 0.95, -0.04, 0.3)), A((-w * 0.95, -0.04, -d * 0.9)))):
        g = g + teeth("bone", [p, q], (0, -1, 0), 0.46, 0.13, n_)
    g = g + eye(A((0.42, -0.14, -0.10)), 0.42, 0.30, 10, d=unit(A((0, -0.8, -0.6)))) + eye(A((-0.42, -0.14, -0.10)), 0.42, 0.30, -10, d=unit(A((0, -0.8, -0.6))))
    m.add("Lid", g.turn(R).move(*(lj + R @ A((0, 0.05, -d * 0.95)))))
    F.update(headc=lj, headr=0.8)
    for i, z in ((1, -0.45), (2, 0.45)):
        at = b + A((w * 0.85, -0.40, z))
        B.bug_leg(m, "Leg*%d" % i, "Body", at, None, at + A((0.55, 0.45, z * 0.4)), A((w * 0.85 + 0.75, 0, z * 2.0)), r=0.13, slot="skin", tip="claw", joint2="skin")
    return m


# ── the hopping toad, the clockwork hound ────────────────────────────────────
@design("bog_toad")
def _(k):
    m = new(k, wart=(170, 190, 90), claw=(90, 80, 54), gum=(214, 110, 120), leaf=(120, 170, 80), cap=(200, 90, 70), stem=(232, 220, 190), dark=(26, 26, 18))
    F = m.F
    b = A((0, 1.15, 0.10))
    m.joint("Body", None, b)
    m.add("Body", limb("skin", [b + A((0, -0.30, 0.95)), b + A((0, 0.0, 0.25)), b + A((0, 0.25, -0.55))], [(0.62, 0.50), (1.12, 0.92), (0.98, 0.72)], n=10, sq=0, mid=1) + limb("skin2", [b + A((0, -0.35, 0.65)), b + A((0, -0.30, 0.0)), b + A((0, -0.10, -0.80))], [(0.62, 0.42), (0.98, 0.72), (0.86, 0.58)], n=9, sq=0.1, box=0))
    rng = random.Random(3)
    for i in range(10):
        a = rng.uniform(0.35, 2.8)
        z = rng.uniform(-0.45, 0.8)
        q = 1 - 0.35 * max(0, z)
        p = b + A((math.cos(a) * 1.02 * q, 0.10 - 0.25 * z + math.sin(a) * 0.80 * q, z))
        m.add("Body", blob("wart", p, rng.uniform(0.11, 0.20), seg=(3, 6), box=0))
    hj = b + A((0, 0.25, -0.60))
    m.joint("Head", "Body", hj)
    c = hj + A((0, 0.22, -0.42))
    m.add("Head", limb("skin", [c + A((0, 0.10, 0.45)), c + A((0, 0.10, -0.15)), c + A((0, -0.02, -0.72))], [(0.92, 0.42), (0.96, 0.40), (0.62, 0.26)], n=10, sq=0.05, mid=1))
    for s in (1, -1):
        e = c + A((s * 0.58, 0.46, -0.05))
        m.add("Head", blob("skin", e, 0.32, seg=(5, 8), box=0.4) + eye(e + A((s * 0.08, 0.04, -0.24)), 0.36, 0.26, 0, d=unit(A((s * 0.4, 0.1, -1))), pupil="dark"))
    m.joint("Jaw", "Head", c + A((0, -0.18, 0.30)))
    m.add("Jaw", limb("skin2", [c + A((0, -0.36, 0.35)), c + A((0, -0.40, -0.20)), c + A((0, -0.28, -0.70))], [(0.86, 0.30), (0.88, 0.32), (0.56, 0.18)], n=9, sq=0.05, mid=1) + blob("skin2", c + A((0, -0.62, -0.05)), (0.62, 0.42, 0.52), seg=(5, 8), box=0.4))
    F.update(headc=c, headr=0.9)
    s0 = b + A((0.72, -0.15, -0.55))
    m.jpair("Arm", "Body", s0)
    g = limb("skin", [s0, s0 + A((0.42, -0.42, 0.10)), A((1.05, 0.12, -0.85))], [0.28, 0.20, 0.14], n=7, sq=0, mid=1)
    for i in range(3):
        g = g + limb("skin", [A((1.05, 0.10, -0.85)), A((1.05 + 0.24 * (i - 0.8), 0.05, -1.25 + 0.05 * abs(i - 1)))], [0.09, 0.08], n=5, box=0)
    m.pair("Arm", g)
    hp = b + A((0.68, -0.35, 0.62))
    m.jpair("Leg", None, hp)
    g = limb("skin", [hp, hp + A((0.62, 0.35, -0.55)), hp + A((0.60, 0.30, -0.60))], [0.46, 0.42, 0.30], n=8, sq=0, mid=1) + limb("skin", [hp + A((0.62, 0.32, -0.55)), hp + A((0.70, -0.45, 0.35))], [0.26, 0.17], n=7, sq=0) + limb("skin", [hp + A((0.70, -0.48, 0.38)), A((1.45, 0.12, 0.05))], [0.15, 0.13], n=6)
    for i in range(3):
        a = (i - 1) * 0.42
        q = A((1.45 + math.sin(a) * 0.6, 0.05, 0.05 - math.cos(a) * 0.62))
        g = g + limb("skin", [A((1.45, 0.10, 0.05)), q], [0.11, 0.09], n=5, box=0)
    g = g + plate("skin2", [(-0.25, 0.42), (0, 0.55), (0.25, 0.42), (0, -0.05)], A((1.45, 0.08, 0.05)), (1, 0, 0), (0, 0, -1), 0.02, 0.02, box=0)
    m.pair("Leg", g)
    # a garden grew on it: lily pad, toadstools
    m.add("Body", plate("leaf", [(math.cos(math.radians(a)) * 0.55, math.sin(math.radians(a)) * 0.55) for a in range(20, 341, 40)] + [(0.05, 0)], b + A((-0.25, 0.92, 0.10)), (1, 0.25, 0), (0, 0.2, 1), 0.03, 0.03), gear=True)
    m.add("Body", W.mushrooms(b + A((0.42, 0.72, 0.45)), 1.2, 3), gear=True)
    return m


@design("clockwork_hound")
def _(k):
    m = new(k, metal=(196, 162, 96), iron=(98, 88, 84), trim=(250, 212, 120), glow=(120, 226, 255), eye=(130, 230, 255), dark=(36, 30, 30), skin=(180, 148, 88), skin2=(120, 100, 76), bone=(226, 220, 206), claw=(120, 116, 120))
    F = m.F
    b = A((0, 2.15, 0))
    m.joint("Body", None, b)
    # two shells on a barrel of springs, a gear in each hip and shoulder, a key in its back
    m.add("Body", limb("metal", [b + A((0, 0.05, -1.05)), b + A((0, 0.08, -0.55)), b + A((0, 0.05, -0.10))], [(0.42, 0.48), (0.62, 0.66), (0.50, 0.55)], n=9, sq=0.1, mid=1) + limb("metal", [b + A((0, 0.02, 0.55)), b + A((0, 0.05, 1.05))], [(0.46, 0.50), (0.42, 0.44)], n=9, sq=0.1) + limb("dark", [b + A((0, 0, -0.2)), b + A((0, 0, 0.7))], 0.28, n=8, sq=0, box=0))
    for i in range(4):
        m.add("Body", ring("trim", b + A((0, 0.0, -0.02 + 0.17 * i)), 0.38, 0.055, n=10, axis=(0, 0, 1), m=4))

    def cog(at, r, axis, slot="trim", n=8):
        R = basis(A(axis))
        g = lathe(slot, [(-0.07, r), (0.07, r)], n=n * 2, R=R, at=at, box=0.4) + lathe("iron", [(-0.09, r * 0.45), (0.09, r * 0.45)], n=8, R=R, at=at, box=0)
        for i in range(n):
            a = 2 * math.pi * i / n
            g = g + block(slot, A(at) + R @ A((math.cos(a) * r * 1.08, 0, math.sin(a) * r * 1.08)), (r * 0.30, 0.12, r * 0.30), 0.01, R @ rotm("y", -math.degrees(a)), box=0)
        return g

    k0 = b + A((0, 0.55, 0.30))
    m.joint("Whirl1", "Body", k0)
    m.add("Whirl1", limb("iron", [k0, k0 + A((0, 0.55, 0))], 0.08, n=6, box=0.2) + ring("trim", k0 + A((0.34, 0.85, 0)), 0.26, 0.10, n=9, axis=(0, 0, 1), box=0.5) + ring("trim", k0 + A((-0.34, 0.85, 0)), 0.26, 0.10, n=9, axis=(0, 0, 1), box=0.5))
    n1 = b + A((0, 0.35, -1.0))
    m.joint("Head", "Body", n1)
    c = n1 + A((0, 0.55, -0.55))
    m.add("Head", limb("iron", [n1 - A((0, 0.1, -0.1)), c + A((0, 0, 0.15))], [0.26, 0.22], n=8, sq=0) + hull("metal", [c + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.38, 0.32, 0.35), (0.42, -0.10, 0.35), (0.40, 0.30, -0.25), (0.34, -0.12, -0.30), (0.20, 0.10, -1.05), (0.18, -0.12, -1.05))]) + eyes(c + A((0.30, 0.16, -0.38)), 0.24, 0.20, 18, socket="dark") + block("iron", c + A((0, 0.06, -1.08)), (0.26, 0.18, 0.10), 0.03, box=0))
    for s in (1, -1):
        m.add("Head", plate("metal", [(-0.20, 0), (0.20, 0), (0.05, 0.75)], c + A((s * 0.28, 0.28, 0.20)), (0.4, 0, 1), (s * 0.3, 1, 0.25), 0.05, 0.05, edge="trim", box=0.6))
        m.add("Head", teeth("bone", [c + A((s * 0.28, -0.12, -0.45)), c + A((s * 0.16, -0.12, -1.0))], (0, -1, 0), 0.20, 0.08, 4))
    m.joint("Jaw", "Head", c + A((0, -0.15, 0.05)))
    m.add("Jaw", hull("iron", [c + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.30, -0.18, 0.15), (0.28, -0.36, 0.10), (0.15, -0.24, -0.95), (0.13, -0.34, -0.92))]) + teeth("bone", [c + A((0.22, -0.22, -0.4)), c + A((0.12, -0.24, -0.88))], (0, 1, 0), 0.18, 0.07, 3) + teeth("bone", [c + A((-0.22, -0.22, -0.4)), c + A((-0.12, -0.24, -0.88))], (0, 1, 0), 0.18, 0.07, 3))
    F.update(headc=c, headr=0.42)
    for i, z in ((1, -0.72), (2, 0.92)):
        at = b + A((0.55, -0.02, z))
        kn = at + A((0.08, -0.85, -0.12 if i == 1 else -0.35))
        hk = A((kn[0], 0.65, kn[2] + (0.05 if i == 1 else 0.62)))
        f = A((kn[0], 0.12, z - 0.05))
        m.jpair("Leg*%d" % i, "Body", at)
        m.pair("Leg*%d" % i, cog(at + A((0.10, 0, 0)), 0.34, (1, 0, 0)) + limb("metal", [at, kn], [0.20, 0.14], n=6, sq=0.3))
        m.jpair("Shin*%d" % i, "Leg*%d" % i, kn)
        m.pair("Shin*%d" % i, limb("iron", [kn, hk], [0.12, 0.09], n=6) + limb("metal", [hk, f], [0.09, 0.12], n=6, box=0.4) + blob("trim", kn, 0.15, seg=(4, 6), box=0) + block("metal", f + A((0, 0.0, -0.12)), (0.34, 0.22, 0.52), 0.05) + teeth("claw", [f + A((0.12, 0, -0.38)), f + A((-0.12, 0, -0.38))], (0, -0.2, -1), 0.20, 0.09, 3))
    t = b + A((0, 0.22, 1.05))
    B.tail(m, "Body", t, (0, 0.55, 1), 2, 0.70, 0.12, slot="iron", up=0.35)
    m.add("Tail2", spike("trim", F["tailtip"], F["tailtip"] + A((0, 0.35, 0.25)), 0.14, n=4, box=0.2))
    return m


# ── half horse ───────────────────────────────────────────────────────────────
def centaur(m, build="normal", coat="coat", mane="hair", **o):
    F = m.F
    B.quad(m, L=2.5, W_=0.95, H=1.15, leg=2.05, legw=0.32, chest=1.0, hips=1.0, waist=0.92, neck=(0.4, -0.3), nr=0.36, slot=coat, belly=coat, paw="hoof", claws="hoof")
    return m


# ── the great dead ───────────────────────────────────────────────────────────
@design("lich")
def _(k):
    m = new(k, bone=(226, 220, 198), cloth=(66, 48, 92), cloth2=(104, 70, 140), trim=(220, 180, 96), glow=(140, 255, 190), eye=(140, 255, 190), dark=(24, 20, 30), wood=(84, 66, 58), metal=(196, 160, 90), edge=(230, 230, 214), hair=(214, 214, 206), page=(232, 222, 190))
    c = A((0, 2.70, 0))
    m.joint("Torso", None, c)
    F = m.F
    shroud(m, 2.95, 0.10, 0.62, 0.46, 0.95, rag=0.22, tail_=0.55, seed=4)
    # a long face under a mitre of bone, a high collar like two tombstones, a stole
    m.add("Torso", limb("cloth", [(0, 2.75, 0), (0, 3.55, 0.02), (0, 4.05, 0.05)], [(0.66, 0.46), (0.92, 0.58), (0.72, 0.48)], n=10, sq=0.2, mid=1))
    for s in (1, -1):
        m.add("Torso", plate("cloth2", [(-0.45, 0), (0.42, 0), (0.55, 0.85), (0.05, 1.55), (-0.38, 0.9)], (s * 0.60, 3.95, 0.25), (s * 0.45, 0, -1), (s * 0.22, 1, 0.18), 0.05, 0.05, edge="trim"), gear=True)
        m.add("Torso", block("trim", (s * 0.30, 2.75, -0.62), (0.26, 2.3, 0.06), 0.02, euler(x=-6), box=0.3), gear=True)
        for i in range(3):
            m.add("Torso", gem("glow", (s * 0.30, 3.45 - 0.62 * i, -0.68 - 0.05 * i), 0.09, 0.22, n=4, box=0), gear=True)
        m.add("Torso", blob("cloth2", (s * 0.82, 4.0, 0.05), (0.46, 0.34, 0.52), seg=(5, 8), flat=-0.2) + X.skull("bone", A((s * 0.92, 4.22, -0.32)), 0.22), gear=True)
    h = A((0, 4.72, -0.12))
    m.joint("Head", "Torso", (0, 4.25, 0))
    m.add("Torso", limb("bone", [(0, 3.95, 0.05), (0, 4.45, 0)], [0.12, 0.10], n=6, box=0))
    F.update(headc=h, headr=0.48, crown=h + A((0, 0.42, 0)), neck=A((0, 4.1, 0)))
    m.add("Head", X.skull("bone", h, 0.46, eyeslot="dark"))
    m.add("Head", eyes(h + A((0.18, 0.03, -0.42)), 0.18, 0.16, 10, socket=None))
    for i in range(7):
        a = math.radians(-66 + 22 * i)
        p = h + A((math.sin(a) * 0.44, 0.28, -math.cos(a) * 0.40 + 0.04))
        m.add("Head", spike("trim", p, p + A((math.sin(a) * 0.20, 1.35 - 0.30 * abs(i - 3), 0.0)), 0.13, n=4, box=0.4), gear=True)
    m.add("Head", band("trim", h + A((0, 0.24, 0.02)), 0.47, 0.47, 0.18, 0.05, n=9, sq=0, box=0.2) + gem("glow", h + A((0, 0.34, -0.48)), 0.16, 0.30, n=6, box=0), gear=True)
    for i in range(5):
        m.add("Head", tuft("hair", h + A((-0.16 + 0.08 * i, -0.42, -0.30)), (0.05 * (i - 2), -1, -0.05), 1.15 - 0.18 * abs(i - 2), 0.13, 0.0, up=(0, 0, -1)))
    bone_arm(m, sh=(0.88, 3.88, 0), low="cloth2", big=1.15)
    hold(m, X.staff(3.3, "skull", 1.5, haft="wood", glow="glow", r=0.07), 12)
    # the book that turns its own pages
    p = A((-1.55, 3.05, -0.75))
    m.joint("Whirl1", "Torso", p)
    for s in (1, -1):
        m.add("Whirl1", block("cloth", p + A((s * 0.34, 0.02, 0.0)), (0.66, 0.09, 0.85), 0.02, euler(x=-24, z=s * 14), box=0.6) + block("page", p + A((s * 0.32, 0.10, 0.0)), (0.58, 0.10, 0.76), 0.02, euler(x=-24, z=s * 14), box=0.3), gear=True)
    m.add("Whirl1", limb("glow", [p + A((-0.3, 0.24, 0.05)), p + A((0, 0.18, -0.1)), p + A((0.3, 0.24, 0.05))], 0.03, n=4, box=0), gear=True)
    return m


@design("hollow_king")
def _(k):
    """armour with no one in it, a crown over nothing"""
    m = new(k, metal=(92, 96, 112), trim=(214, 176, 96), cloth=(104, 36, 48), cloth2=(70, 28, 40), glow=(140, 190, 255), eye=(150, 200, 255), dark=(14, 14, 22), edge=(190, 200, 220), wood=(70, 58, 56), leather=(74, 60, 58), belt=(74, 60, 58), hair=(226, 226, 232), bone=(214, 208, 192), flame=(130, 180, 255), flame2=(220, 236, 255), horn=(180, 176, 170))
    c = A((0, 2.85, 0))
    m.joint("Torso", None, c)
    F = m.F
    shroud(m, 2.75, 0.10, 0.70, 0.52, 0.85, slot="cloth", low="cloth2", rag=0.45, tail_=0.9, seed=6)
    m.add("Torso", limb("metal", [(0, 2.65, 0), (0, 3.45, -0.02), (0, 4.10, 0.02)], [(0.70, 0.50), (1.08, 0.70), (0.80, 0.52)], n=10, sq=0.3, mid=1) + lathe("dark", [(4.0, 0.50), (4.16, 0.50)], n=10, sz=0.75, box=0))
    # the hole where a heart was
    m.add("Torso", blob("dark", (0, 3.50, -0.62), (0.34, 0.42, 0.14), seg=(5, 9), box=0.2) + X.fire(A((0, 3.32, -0.68)), 0.5, 0.17, 3))
    for i in range(7):
        a = 2 * math.pi * i / 7
        p = A((math.cos(a) * 0.36, 3.50 + math.sin(a) * 0.44, -0.70))
        m.add("Torso", spike("trim", p, p + A((math.cos(a) * 0.24, math.sin(a) * 0.24, -0.04)), 0.10, n=4, box=0))
    for s in (1, -1):
        for i in range(3):
            m.add("Torso", blob("metal", (s * (0.95 + 0.20 * i), 4.0 - 0.26 * i, 0.02), (0.55 - 0.05 * i, 0.26, 0.62 - 0.05 * i), seg=(5, 8), flat=-0.1, R=euler(z=-s * (18 + 14 * i)), box=0.6 if i == 0 else 0.2), gear=True)
        m.add("Torso", spike("trim", (s * 1.05, 4.15, 0), (s * 1.62, 5.05, 0.1), 0.17, n=5), gear=True)
    for i in range(6):
        a = math.radians(-75 + 30 * i)
        m.add("Torso", block("metal", (math.sin(a) * 0.82, 2.38, -math.cos(a) * 0.60), (0.42, 0.72, 0.08), 0.03, euler(y=-math.degrees(a), x=-10), top=1.15, box=0.2), gear=True)
    h = A((0, 4.85, -0.05))
    m.joint("Head", "Torso", (0, 4.3, 0))
    F.update(headc=h, headr=0.5, crown=h + A((0, 0.4, 0)), neck=A((0, 4.2, 0)), chest=A((0, 3.4, 0)), chestJ="Torso", td=1.2, tw=2.0, back=A((0, 0, 1)), spine=lambda u: A((0, 2.7 + 1.5 * u, 0)))
    # nothing but two lights between a gorget and a crown that hangs in the air
    m.add("Head", blob("dark", h, (0.30, 0.36, 0.30), seg=(5, 8)) + eyes(h + A((0.14, 0.05, -0.28)), 0.22, 0.13, 20, socket=None))
    m.add("Torso", lathe("metal", [(4.05, 0.62), (4.45, 0.46), (4.62, 0.52)], n=10, cap=(True, False), sz=0.85), gear=True)
    m.add("Head", band("trim", h + A((0, 0.48, 0.0)), 0.52, 0.52, 0.24, 0.06, n=10, sq=0), gear=True)
    for i in range(8):
        a = 2 * math.pi * i / 8 - math.pi / 2
        p = h + A((math.cos(a) * 0.52, 0.56, math.sin(a) * 0.52))
        m.add("Head", spike("trim", p, p + A((math.cos(a) * 0.12, 0.95 if i % 2 == 0 else 0.55, math.sin(a) * 0.12)), 0.13, n=4, box=0.2), gear=True)
    s0 = A((1.12, 3.92, 0))
    m.jpair("Arm", "Torso", s0)
    e, w = s0 + A((0.22, -1.05, 0.05)), s0 + A((0.26, -1.95, -0.25))
    m.pair("Arm", limb("metal", [s0, lerp(s0, e, 0.5), e], [0.30, 0.32, 0.24], n=8, sq=0.2) + spike("trim", e + A((0.12, 0, 0.1)), e + A((0.55, 0.25, 0.35)), 0.12, n=4, box=0))
    m.jpair("Fore", "Arm*", e)
    m.pair("Fore", limb("metal", [e, lerp(e, w, 0.45), w], [0.23, 0.31, 0.24], n=8, sq=0.2) + B.hand("metal", w + A((0, -0.22, -0.06)), 0.34, None, 3) + band("trim", lerp(e, w, 0.25), 0.30, 0.31, 0.12, 0.04, n=8, box=0))
    F.update(sh=s0, el=e, wr=w, hand=w + A((0, -0.22, -0.06)), grip=w + A((0, -0.40, -0.10)), armJ="Fore", handJ="Fore", armw=0.6)
    hold(m, X.sword(3.4, 0.48, "metal", glow="glow"), 46)
    m.joint("Cape", "Torso", (0, 4.05, 0.45))
    m.add("Cape", cloth("cloth", [A((x, 4.10, 0.42 + 0.14 * (1 - abs(x)))) for x in (-0.95, -0.4, 0.4, 0.95)], 3.5, 0.5, 0.5, out=(0, 0, 1), rows=3, trim="trim", trim_h=0.16), gear=True)
    return m
