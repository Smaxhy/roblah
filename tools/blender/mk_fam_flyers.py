"""what flies: bats, birds, harpies, wyverns, a cockatrice, a gargoyle, imps"""
import math
from mk_core import *  # noqa: F401,F403
from mk_core import A, G
import mk_bodies as B
import mk_gear as X
import mk_heads as H
import mk_wear as W
from mk_fam_folk1 import hold
from mk_kinds import design, new


def talons(slot, at, r=0.12, L=0.42, toes=3, skin="skin2"):
    """a bird's foot hanging: toes forward and one back, hooked"""
    at = A(at)
    g = blob(skin, at, r * 1.2, seg=(4, 6), box=0.8)
    for i in range(toes):
        a = (i - (toes - 1) / 2) * 0.55
        e = at + A((math.sin(a) * L * 0.6, -L * 0.30, -L * 0.75))
        g = g + limb(skin, [at, e], [r * 0.75, r * 0.55], n=5, box=0) + spike(slot, e, e + A((math.sin(a) * L * 0.1, -L * 0.62, -L * 0.18)), r * 0.62, n=4, box=0)
    e = at + A((0, -L * 0.25, L * 0.55))
    return g + limb(skin, [at, e], [r * 0.75, r * 0.5], n=5, box=0) + spike(slot, e, e + A((0, -L * 0.55, 0.05)), r * 0.6, n=4, box=0)


def fan(m, joint, at, d, n, L, w, slot="wing", tip="wing2", spread=60, up=(0, 1, 0), droop=0.0):
    """a tail of feathers"""
    d = unit(A(d))
    s = unit(np.cross(d, A(up)))
    for i in range(n):
        a = math.radians((i - (n - 1) / 2) * spread / max(1, n - 1))
        q = d * math.cos(a) + s * math.sin(a)
        m.add(joint, B._feather(slot, tip, A(at) + s * math.sin(a) * w * 0.4, q + A((0, -droop, 0)), L * (1 - 0.18 * abs(i - (n - 1) / 2) / n * 2), w))


# ── bats ─────────────────────────────────────────────────────────────────────
def bat(m, body=(0.42, 0.46, 0.55), ears=1.0, span=2.5, chord=1.5, ruff_=True, maw=1.0, rag=0.0, head=0.42, y=1.4):
    F = m.F
    b = A((0, y, 0.05))
    m.joint("Body", None, b)
    m.add("Body", blob("skin", b, body, seg=(6, 9), R=rotm("x", 25)) + blob("skin2", b + A((0, -0.02, -0.22)), (body[0] * 0.75, body[1] * 0.8, body[2] * 0.6), seg=(5, 8), R=rotm("x", 25), box=0))
    c = b + A((0, body[1] * 0.75, -body[2] * 1.05))
    m.joint("Head", "Body", b + A((0, body[1] * 0.45, -body[2] * 0.6)))
    r = head
    g = blob("skin", c, (r, r * 0.95, r * 0.95), seg=(6, 9))
    # an open mouth with two long teeth, a leaf of a nose
    g = g + blob("dark", c + A((0, -r * 0.42, -r * 0.72)), (r * 0.55 * maw, r * 0.42 * maw, r * 0.40), seg=(4, 8), box=0)
    for s in (1, -1):
        g = g + spike("bone", c + A((s * r * 0.28 * maw, -r * 0.12, -r * 0.98)), c + A((s * r * 0.24 * maw, -r * 0.75, -r * 1.02)), r * 0.13, n=4, box=0)
        g = g + spike("bone", c + A((s * r * 0.18 * maw, -r * 0.80 * maw, -r * 0.95)), c + A((s * r * 0.18 * maw, -r * 0.45, -r * 1.05)), r * 0.09, n=4, box=0)
    g = g + spike("skin2", c + A((0, 0.0, -r * 0.95)), c + A((0, r * 0.62, -r * 1.12)), r * 0.24, n=4, box=0)
    g = g + eyes(c + A((r * 0.42, r * 0.28, -r * 0.82)), r * 0.42, r * 0.32, 14)
    e = H.ear("skin", "skin2", c + A((r * 0.45, r * 0.62, 0.02)), c + A((r * (0.75 + 0.25 * ears), r * (0.8 + 1.35 * ears), 0.10)), r * (0.55 + 0.20 * ears))
    g = g + e + e.mirror()
    m.add("Head", g)
    F.update(headc=c, headr=r, crown=c + A((0, r, 0)), body=b)
    if ruff_:
        m.add("Body", ruff("hair", b + A((0, body[1] * 0.55, -body[2] * 0.55)), 0.38, 0.38, (0, 0.5, -1), 10, 0.36, 0.26, 0.7, seed=4))
    B.bat_wings(m, "Body", b + A((body[0] * 0.72, body[1] * 0.45, 0)), span, chord, r=0.075, rag=rag, up=0.34)
    at = b + A((0.18, -body[1] * 0.75, 0.25))
    m.jpair("Leg", None, at)
    f = at + A((0.04, -0.42, 0.05))
    m.pair("Leg", limb("skin2", [at, f], [0.10, 0.06], n=5) + talons("claw", f, 0.07, 0.26))
    m.add("Body", plate("wing", [(-0.30, 0), (0.30, 0), (0.18, 0.42), (0, 0.32), (-0.18, 0.42)], b + A((0, -body[1] * 0.6, body[2] * 0.55)), (1, 0, 0), (0, -0.7, 0.7), 0.02, 0.02))
    return m


@design("cave_bat")
def _(k):
    m = new(k, skin2=(142, 104, 96), hair=(150, 122, 108), wing=(120, 78, 76), claw=(60, 46, 46), bone=(240, 232, 210))
    return bat(m)


@design("shriek_bat")
def _(k):
    m = new(k, skin2=(190, 150, 176), hair=(220, 200, 214), wing=(150, 96, 140), claw=(70, 50, 70), bone=(246, 236, 226), glow=(255, 150, 230))
    bat(m, body=(0.34, 0.40, 0.46), ears=2.1, span=2.2, chord=1.75, maw=1.55, rag=0.7, head=0.46)
    c = m.F["headc"]
    for i in range(3):  # (rings of the scream in its mouth)
        m.add("Head", ring("glow", c + A((0, -0.18 - 0.02 * i, -0.62 - 0.22 * i)), 0.16 + 0.09 * i, 0.022, n=12, axis=(0, 0.05, 1), m=4))
    return m


# ── birds ────────────────────────────────────────────────────────────────────
def beak(m, c, r, L=1.0, h=1.0, hook=0.35, slot="claw"):
    p = c + A((0, -r * 0.05, -r * 0.75))
    m.add("Head", horn(slot, [p, p + A((0, r * 0.06, -r * 0.8 * L)), p + A((0, -r * hook, -r * 1.45 * L))], r * 0.42 * h, 0.012, n=6, mid=1, flat=0.8))
    m.add("Head", horn(slot, [p - A((0, r * 0.28 * h, 0)), p + A((0, -r * 0.34 * h, -r * 0.62 * L)), p + A((0, -r * 0.40 * h, -r * 1.0 * L))], r * 0.26 * h, 0.012, n=5, mid=1, flat=0.8, tone=0.85))


def bird(m, body=(0.46, 0.50, 0.85), span=3.4, chord=1.4, head=0.36, neck=0.35, n=8, tailn=5, tailL=1.2, tailw=0.34, spread=50, up=0.30, y=1.6, legL=0.55, tal=0.40, rows=2):
    F = m.F
    b = A((0, y, 0))
    m.joint("Body", None, b)
    m.add("Body", blob("skin", b, body, seg=(6, 10), k=2.2) + blob("skin2", b + A((0, -body[1] * 0.22, -body[2] * 0.35)), (body[0] * 0.80, body[1] * 0.78, body[2] * 0.65), seg=(5, 8), box=0))
    for i in range(5):  # (breast feathers)
        m.add("Body", tuft("skin2", b + A(((i - 2) * body[0] * 0.32, -0.02 * (i % 2), -body[2] * 0.82 + abs(i - 2) * 0.10)), (0, -1, -0.35), 0.45, 0.26, 0.1, up=(0, 0, -1), thick=0.25))
    n0 = b + A((0, body[1] * 0.45, -body[2] * 0.72))
    c = n0 + A((0, neck, -neck * 0.7 - head * 0.3))
    m.add("Body", limb("skin", [n0 - A((0, 0.05, -0.12)), lerp(n0, c, 0.5)], [body[0] * 0.70, head * 0.90], n=8, sq=0))
    m.joint("Head", "Body", lerp(n0, c, 0.4))
    m.add("Head", limb("skin", [lerp(n0, c, 0.35), c], [head * 0.88, head * 0.8], n=8, sq=0, box=0) + blob("skin", c, (head, head * 0.96, head * 1.08), seg=(6, 9)))
    m.add("Head", eyes(c + A((head * 0.62, head * 0.22, -head * 0.62)), head * 0.46, head * 0.38, 18) + limb("skin", [c + A((head * 0.20, head * 0.42, -head * 0.98)), c + A((head * 0.82, head * 0.66, -head * 0.45))], [0.06, 0.07], n=4, box=0) + limb("skin", [c + A((-head * 0.20, head * 0.42, -head * 0.98)), c + A((-head * 0.82, head * 0.66, -head * 0.45))], [0.06, 0.07], n=4, box=0))
    F.update(headc=c, headr=head, crown=c + A((0, head, 0)), body=b, bz=body)
    B.feather_wings(m, "Body", b + A((body[0] * 0.75, body[1] * 0.55, -body[2] * 0.12)), span, chord, n=n, up=up, rows=rows)
    t = b + A((0, 0.05, body[2] * 0.85))
    m.joint("Tail", "Body", t)
    m.add("Tail", blob("skin", t, (body[0] * 0.45, body[1] * 0.35, 0.30), seg=(4, 7), box=0))
    fan(m, "Tail", t + A((0, 0.02, 0.05)), (0, 0.05, 1), tailn, tailL, tailw, spread=spread)
    at = b + A((body[0] * 0.42, -body[1] * 0.72, 0.18))
    m.jpair("Leg", None, at)
    f = at + A((0.04, -legL, -0.02))
    m.pair("Leg", blob("skin", at + A((0, -0.06, 0)), (0.16, 0.26, 0.20), seg=(4, 6), box=0) + limb("leg", [at, f], [0.09, 0.07], n=5) + talons("claw", f, 0.09, tal, skin="leg"))
    return m


@design("gloom_crow")
def _(k):
    m = new(k, skin=(46, 46, 58), skin2=(70, 68, 88), wing=(40, 40, 52), wing2=(82, 78, 110), claw=(96, 92, 100), leg=(70, 66, 74), hair=(74, 72, 94))
    bird(m, (0.42, 0.44, 0.72), 2.9, 1.25, 0.36, 0.28, 7, 5, 1.05, 0.30, 34)
    beak(m, m.F["headc"], 0.36, 1.35, 1.15, 0.15)
    m.add("Body", ruff("hair", m.F["headc"] + A((0, -0.25, 0.22)), 0.36, 0.36, (0, -0.25, -1), 11, 0.50, 0.24, 0.8, rows=2, seed=6))
    for i in range(4):
        m.add("Head", tuft("hair", m.F["crown"] + A(((i - 1.5) * 0.09, -0.08, 0.05)), ((i - 1.5) * 0.35, 1, 0.9), 0.42, 0.10, 0.1))
    return m


@design("cliff_shrike")
def _(k):
    m = new(k, skin=(150, 150, 164), skin2=(226, 222, 214), wing=(112, 112, 126), wing2=(48, 46, 54), claw=(60, 54, 56), leg=(150, 130, 96), accent=(44, 42, 50), bone=(236, 226, 200))
    bird(m, (0.44, 0.48, 0.90), 3.6, 1.15, 0.42, 0.24, 7, 4, 1.7, 0.26, 26, up=0.42)
    c = m.F["headc"]
    beak(m, c, 0.42, 1.15, 1.25, 0.75)
    # the butcher's mask, thorns it keeps its catch on
    m.add("Head", limb("accent", [c + A((0.02, 0.10, -0.46)), c + A((0.34, 0.10, -0.28)), c + A((0.46, 0.06, 0.12)), c + A((0.30, 0.02, 0.42))], [(0.06, 0.13), (0.05, 0.16), (0.04, 0.12), (0.02, 0.03)], n=5, sq=0, box=0) + limb("accent", [c + A((-0.02, 0.10, -0.46)), c + A((-0.34, 0.10, -0.28)), c + A((-0.46, 0.06, 0.12)), c + A((-0.30, 0.02, 0.42))], [(0.06, 0.13), (0.05, 0.16), (0.04, 0.12), (0.02, 0.03)], n=5, sq=0, box=0))
    for i in range(5):
        p = m.F["body"] + A((0, 0.42, -0.35 + 0.28 * i))
        m.add("Body", spike("bone", p, p + A((0, 0.62 - 0.08 * i, 0.30)), 0.09, n=5, box=0.2))
    e = m.F["wingtip"]
    m.pair("Wing", spike("bone", A((1.35, 3.05, -0.05)), A((1.45, 3.65, -0.55)), 0.10, n=5, box=0))
    return m


@design("thunderbird")
def _(k):
    m = new(k, skin=(48, 70, 126), skin2=(232, 214, 130), wing=(42, 62, 116), wing2=(240, 220, 120), claw=(240, 206, 96), leg=(214, 176, 80), hair=(240, 226, 140), glow=(170, 232, 255), trim=(240, 206, 96))
    bird(m, (0.62, 0.66, 1.05), 4.6, 1.95, 0.46, 0.45, 9, 7, 1.6, 0.42, 88, up=0.40, tal=0.55, legL=0.65)
    c = m.F["headc"]
    beak(m, c, 0.46, 1.0, 1.2, 0.60)
    for i in range(5):  # (a crest like a crown of lightning)
        p = c + A((0, 0.32 - 0.05 * i, -0.15 + 0.17 * i))
        d = unit(A((0, 1.0 - 0.12 * i, 0.35 + 0.28 * i)))
        m.add("Head", limb("glow" if i % 2 else "hair", [p, p + d * 0.42 + A((0.06, 0, 0)), p + d * 0.55 - A((0.06, 0, 0)), p + d * (1.15 - 0.1 * i)], [0.08, 0.07, 0.07, 0.012], n=4, sq=0, box=0.4))
    b = m.F["body"]
    m.add("Body", ruff("hair", c + A((0, -0.45, 0.30)), 0.46, 0.46, (0, -0.4, -1), 11, 0.60, 0.30, 0.7, seed=6))
    z = [A((0.9, 0.45, 0)), A((1.5, 0.95, 0.35)), A((1.65, 0.80, 0.25)), A((2.4, 1.35, 0.65))]
    m.pair("Wing", limb("glow", [b + p + A((0, 0.18, 0)) for p in z], [0.05, 0.08, 0.05, 0.015], n=4, sq=0, box=0.2))
    return m


# ── harpies ──────────────────────────────────────────────────────────────────
def harpy(m, build="lean", span=3.2, chord=1.6, hair_="wild", n=7, tailn=5, tailL=1.1, spread=60, nose="hook", crest=0, hunch=20, up=0.32):
    """a gaunt woman's trunk, wings for arms, a bird from the hips down"""
    F = m.F
    B.biped(m, build, hunch=hunch, arms=False, legs=False, belly="skin2", leg=2.35, th=1.45, tw=0.95, td=0.62, neck=0.17, head=0.40)
    hip, ch = F["hip"], F["chest"]
    sp = F["spine"]
    # feathers on the breast and hips
    for r in range(3):
        for i in range(8):
            a = math.pi * 2 * (i + 0.5 * (r % 2)) / 8
            p = sp(0.62 - 0.30 * r) + A((math.cos(a) * (0.46 - 0.02 * r), 0, math.sin(a) * 0.32))
            m.add("Torso", tuft("wing" if r else "hair", p, (math.cos(a) * 0.7, -1.0, math.sin(a) * 0.7), 0.52, 0.30, 0.0, up=(math.cos(a), 0, math.sin(a)), thick=0.25))
    c = F["head"] + A((0, 0.34, -0.12))
    r = 0.40
    m.add("Head", blob("skin2", c, (r * 0.88, r * 1.05, r * 0.92), seg=(6, 9)) + limb("skin2", [c + A((0, -0.15, -0.15)), c + A((0, -r * 1.15, -0.28))], [0.22, 0.10], n=6, box=0))
    m.add("Head", eyes(c + A((0.16, 0.08, -0.34)), 0.20, 0.13, 20) + limb("skin", [c + A((0.03, 0.17, -0.40)), c + A((0.32, 0.30, -0.28))], [0.05, 0.05], n=4, box=0) + limb("skin", [c + A((-0.03, 0.17, -0.40)), c + A((-0.32, 0.30, -0.28))], [0.05, 0.05], n=4, box=0))
    m.add("Head", horn("claw", [c + A((0, 0.08, -0.34)), c + A((0, 0.02, -0.62)), c + A((0, -0.20, -0.72))], 0.11, 0.015, n=5, mid=1))
    m.joint("Jaw", "Head", c + A((0, -0.18, -0.05)))
    m.add("Jaw", horn("claw", [c + A((0, -0.18, -0.25)), c + A((0, -0.24, -0.52)), c + A((0, -0.28, -0.60))], 0.10, 0.015, n=5, mid=1, flat=0.7))
    F.update(headc=c, headr=r, crown=c + A((0, r, 0)))
    if hair_ == "wild":
        for i in range(11):
            a = math.radians(-100 + 20 * i)
            d = A((math.sin(a), 0.55 + 0.5 * math.cos(a), 0.75))
            m.add("Head", tuft("hair", c + A((math.sin(a) * 0.28, 0.18 + 0.18 * math.cos(a), 0.05)), d, 0.72 + 0.15 * (i % 2), 0.20, 0.35))
    s0 = F["sh"] - A((0.12, 0, 0))
    B.feather_wings(m, "Torso", s0, span, chord, n=n, up=up, r=0.11)
    w = s0 + A((span * 0.62, span * up * 0.92, -0.03 * span))
    m.pair("Wing", spike("claw", w, w + A((0.05, 0.10, -0.42)), 0.07, n=4, box=0) + spike("claw", w - A((0.10, 0, 0)), w + A((-0.12, 0.05, -0.34)), 0.06, n=4, box=0))
    t = hip + A((0, 0.0, 0.22))
    m.joint("Tail", "Torso", t)
    fan(m, "Tail", t, (0, -0.42, 1), tailn, tailL, 0.32, spread=spread)
    hp = hip + A((0.26, -0.02, 0))
    m.jpair("Leg", None, hp)
    kn = hp + A((0.04, -0.72, -0.28))
    m.pair("Leg", limb("wing", [hp, lerp(hp, kn, 0.45), kn], [(0.24, 0.28), (0.27, 0.33), (0.15, 0.17)], n=7, sq=0))
    m.pair("Leg", tuft("wing", kn + A((0, 0.12, 0.08)), (0, -1, 0.4), 0.35, 0.24, 0) if True else G())
    m.jpair("Shin", "Leg*", kn)
    f = A((kn[0] + 0.02, 0.62, 0.10))
    m.pair("Shin", limb("leg", [kn, f], [0.11, 0.085], n=6) + talons("claw", f, 0.12, 0.55, skin="leg"))
    return m


HARPY = dict(leg=(206, 160, 84), claw=(70, 56, 50))


@design("harpy")
def _(k):
    m = new(k, skin=(178, 138, 116), skin2=(214, 176, 150), wing=(150, 116, 92), wing2=(98, 72, 58), hair=(116, 82, 64), **HARPY)
    return harpy(m)


@design("harpy_shrieker")
def _(k):
    m = new(k, skin=(166, 128, 160), skin2=(222, 190, 214), wing=(140, 86, 142), wing2=(214, 140, 210), hair=(226, 170, 226), glow=(255, 150, 255), trim=(230, 196, 120), accent=(190, 110, 190), **HARPY)
    harpy(m, span=3.6, chord=1.35, hair_=None, n=9, tailn=3, tailL=1.9, spread=36)
    c = m.F["headc"]
    # a frill it opens when it screams, a mouth too wide
    for i in range(9):
        a = math.radians(-96 + 24 * i)
        d = A((math.sin(a), math.cos(a), 0.25))
        m.add("Head", B._feather("hair", "accent", c + d * 0.25 + A((0, 0, 0.12)), d, 1.05, 0.36))
    m.add("Jaw", blob("dark", c + A((0, -0.26, -0.34)), (0.20, 0.16, 0.16), seg=(4, 7), box=0))
    m.add("Torso", ring("trim", m.F["neck"] + A((0, 0.02, -0.02)), 0.24, 0.06, n=10, box=0) + gem("glow", m.F["neck"] + A((0, -0.16, -0.30)), 0.20, 0.30, n=6), gear=True)
    return m


@design("harpy_matron")
def _(k):
    m = new(k, skin=(150, 104, 84), skin2=(206, 164, 132), wing=(124, 82, 66), wing2=(222, 184, 126), hair=(236, 214, 172), trim=(240, 192, 96), metal=(214, 164, 84), glow=(255, 190, 100), bone=(236, 224, 196), cloth=(150, 54, 52), **HARPY)
    harpy(m, "slender", span=4.0, chord=2.0, n=9, tailn=7, tailL=1.4, spread=90, hunch=12)
    c = m.F["headc"]
    for i in range(7):
        a = math.radians(-60 + 20 * i)
        d = A((math.sin(a), math.cos(a), 0.15))
        m.add("Head", (spike("trim", c + d * 0.36, c + d * (1.35 if i % 2 else 1.0), 0.08, n=4) if i % 2 else B._feather("wing", "wing2", c + d * 0.34 + A((0, 0, 0.08)), d, 1.45, 0.30)), gear=True)
    m.add("Head", gem("glow", c + A((0, 0.36, -0.32)), 0.16, 0.24, n=6, box=0), gear=True)
    n = m.F["neck"]
    for r in range(2):
        for i in range(9):
            a = math.radians(-160 + 40 * i)
            p = n + A((math.sin(a) * (0.30 + 0.12 * r), -0.05 - 0.22 * r, -math.cos(a) * (0.26 + 0.1 * r)))
            m.add("Torso", spike("metal" if r else "bone", p, p + A((math.sin(a) * 0.12, -0.42, -math.cos(a) * 0.16)), 0.10, n=4, box=0.1), gear=True)
    # bronze over the talons
    m.pair("Shin", limb("metal", [A((0.31, 1.45, -0.20)), A((0.29, 0.85, 0.02))], [0.16, 0.13], n=7, sq=0.2) + spike("trim", A((0.31, 1.4, -0.30)), A((0.31, 1.75, -0.48)), 0.09, n=4, box=0), gear=True)
    return m


# ── wyverns ──────────────────────────────────────────────────────────────────
def wyvern(m, body=(0.62, 0.66, 1.15), span=4.2, chord=2.2, neck=(0, 1.35, -1.55), head=0.42, tails=4, tailL=1.0, tailr=0.30, leg=1.4, muzzle=1.0, spines=True, y=2.15, bone=False, wslot="wing", rag=0.0, tailtip=None, up=0.36, horns=1.0, nr=0.34):
    F = m.F
    b = A((0, y, 0))
    sk = "skin"
    m.joint("Body", None, b)
    if not bone:
        m.add("Body", limb(sk, [b + A((0, -0.05, body[2])), b + A((0, 0.05, 0.1)), b + A((0, 0.10, -body[2] * 0.75))], [(body[0] * 0.55, body[1] * 0.55), (body[0], body[1]), (body[0] * 0.82, body[1] * 0.88)], n=10, sq=0.05, mid=1, cap=(0.4, 0.5)))
        m.add("Body", limb("skin2", [b + A((0, -body[1] * 0.40, body[2] * 0.7)), b + A((0, -body[1] * 0.50, 0)), b + A((0, -body[1] * 0.12, -body[2] * 0.95))], [(body[0] * 0.40, body[1] * 0.35), (body[0] * 0.68, body[1] * 0.60), (body[0] * 0.52, body[1] * 0.66)], n=8, sq=0.2, mid=1, box=0))
    n0 = b + A((0, body[1] * 0.35, -body[2] * 0.80))
    hd = b + A(neck)
    md = lerp(n0, hd, 0.55) + A((0, -0.10, -0.22))
    if not bone:
        m.add("Body", limb(sk, [n0 + A((0, 0, 0.25)), md], [nr * 1.35, nr], n=8, sq=0, box=0.8))
    m.joint("Neck", "Body", md)
    if not bone:
        m.add("Neck", limb(sk, [md, hd], [nr * 1.02, nr * 0.85], n=8, sq=0) + limb("skin2", [md + A((0, -0.05, -nr * 0.45)), hd + A((0, -0.06, -nr * 0.30))], [nr * 0.72, nr * 0.62], n=6, sq=0, box=0))
    m.joint("Head", "Neck", hd)
    r = head
    c = hd + A((0, r * 0.35, -r * 0.55))
    F.update(headc=c, headr=r, crown=c + A((0, r * 0.7, 0)), body=b, bz=body, neck0=n0, neckm=md, neckh=hd)
    if not bone:
        g = limb(sk, [c + A((0, 0, r * 0.75)), c, c + A((0, -r * 0.05, -r * 0.8)), c + A((0, -r * 0.18, -r * (1.0 + 1.15 * muzzle)))], [(r * 0.62, r * 0.60), (r * 0.80, r * 0.70), (r * 0.52, r * 0.45), (r * 0.26, r * 0.24)], n=8, sq=0.2, mid=1)
        g = g + eyes(c + A((r * 0.60, r * 0.22, -r * 0.55)), r * 0.42, r * 0.30, 24)
        g = g + teeth("bone", [c + A((r * 0.34, -r * 0.42, -r * 0.7)), c + A((r * 0.18, -r * 0.40, -r * (0.95 + 1.1 * muzzle)))], (0, -1, 0), r * 0.34, r * 0.11, 4) + teeth("bone", [c + A((-r * 0.34, -r * 0.42, -r * 0.7)), c + A((-r * 0.18, -r * 0.40, -r * (0.95 + 1.1 * muzzle)))], (0, -1, 0), r * 0.34, r * 0.11, 4)
        m.add("Head", g)
        if horns:
            for s in (1, -1):
                m.add("Head", horn("horn", [c + A((s * r * 0.48, r * 0.42, 0.05)), c + A((s * r * 0.85, r * 0.85, r * 0.9 * horns)), c + A((s * r * 0.8, r * 1.35, r * 2.1 * horns))], r * 0.24, 0.02, n=6, mid=1))
        m.joint("Jaw", "Head", c + A((0, -r * 0.35, 0.0)))
        m.add("Jaw", limb(sk, [c + A((0, -r * 0.45, r * 0.1)), c + A((0, -r * 0.62, -r * 0.8)), c + A((0, -r * 0.58, -r * (0.85 + 1.05 * muzzle)))], [(r * 0.45, r * 0.22), (r * 0.34, r * 0.18), (r * 0.15, r * 0.10)], n=6, sq=0.3, box=0.6, tone=0.95) + teeth("bone", [c + A((r * 0.22, -r * 0.48, -r * 0.6)), c + A((r * 0.12, -r * 0.52, -r * (0.75 + 1.0 * muzzle)))], (0, 1, 0), r * 0.26, r * 0.09, 3) + teeth("bone", [c + A((-r * 0.22, -r * 0.48, -r * 0.6)), c + A((-r * 0.12, -r * 0.52, -r * (0.75 + 1.0 * muzzle)))], (0, 1, 0), r * 0.26, r * 0.09, 3))
    B.bat_wings(m, "Body", b + A((body[0] * 0.62, body[1] * 0.62, -body[2] * 0.30)), span, chord, arm="bone" if bone else sk, mem=wslot, r=0.15, up=up, rag=rag, fingers=4)
    if tails:
        B.tail(m, "Body", b + A((0, 0.0, body[2] * 0.9)), (0, 0.05, 1), tails, tailL, tailr, slot="bone" if bone else sk, spines=("horn" if spines else None), tip=tailtip)
    hp = b + A((body[0] * 0.72, -body[1] * 0.25, body[2] * 0.42))
    kn = hp + A((0.14, -0.55, -0.42))
    f = A((hp[0] + 0.14, 0.18, hp[2] - 0.02))
    hk = A((hp[0] + 0.14, max(0.55, hp[1] * 0.42), hp[2] + 0.30))
    L = "bone" if bone else sk
    m.jpair("Leg", None, hp)
    th = (0.10, 0.10) if bone else (0.30, 0.42)
    m.pair("Leg", limb(L, [hp, lerp(hp, kn, 0.5), kn], [th, (th[0] * 1.1, th[1] * 1.1) if not bone else (0.07, 0.07), (0.17, 0.20) if not bone else (0.11, 0.11)], n=7, sq=0))
    m.jpair("Shin", "Leg*", kn)
    q = 0.55 if bone else 1.0
    g = limb(L, [kn, hk], [0.16 * q, 0.12 * q], n=6) + limb(L, [hk, f], [0.12 * q, 0.13 * q], n=6)
    for i in range(3):
        a = (i - 1) * 0.5
        e = f + A((math.sin(a) * 0.45, -0.08, -math.cos(a) * 0.42))
        g = g + limb(L, [f, e], [0.12 * (0.7 if bone else 1), 0.08], n=5, box=0.3 if i == 1 else 0) + spike("claw", e, e + A((math.sin(a) * 0.16, -0.09, -0.22)), 0.07, n=4, box=0)
    m.pair("Shin", g)
    if spines and not bone:
        for i in range(5):
            p = lerp(hd, b + A((0, body[1] * 1.0, body[2] * 0.6)), i / 4.4) + A((0, 0.16 + 0.42 * math.sin(math.pi * i / 4.4) * 0, 0.12))
        for i in range(4):
            p = b + A((0, body[1] * (0.95 - 0.10 * abs(i - 1)), -body[2] * 0.6 + 0.42 * i))
            m.add("Body", spike("horn", p, p + A((0, 0.42, 0.24)), 0.13, n=4, box=0.1, flat=0.5))
        for i in range(2):
            p = lerp(md, hd, 0.15 + 0.5 * i) + A((0, nr * 0.85, 0.12))
            m.add("Neck", spike("horn", p, p + A((0, 0.32, 0.22)), 0.10, n=4, box=0, flat=0.5))
    return m


@design("wyvern_hatchling")
def _(k):
    m = new(k, skin2=(236, 214, 158), wing=(212, 150, 104), horn=(230, 206, 160), claw=(120, 96, 76), bone=(246, 238, 220), shell=(236, 226, 206), shell2=(150, 176, 150))
    wyvern(m, (0.66, 0.66, 0.85), 2.4, 1.35, (0, 1.0, -0.95), 0.62, 2, 0.75, 0.30, muzzle=0.55, horns=0.45, spines=False, y=1.75, up=0.44, nr=0.36)
    c = m.F["headc"]
    # still half in the egg: a cap of shell, and the bottom of it round its hips
    n = 9
    V = [(math.cos(2 * math.pi * i / n) * 0.62, 0.22 + (0.18 if i % 2 else -0.08), math.sin(2 * math.pi * i / n) * 0.60) for i in range(n)]
    m.add("Head", hull("shell", [c + A(v) for v in V] + [c + A((0, 0.85, 0.02)), c + A((0.32, 0.70, 0.0)), c + A((-0.32, 0.70, 0.0)), c + A((0, 0.68, 0.34)), c + A((0, 0.68, -0.30))]), gear=True)
    for p in ((0.25, 0.62, -0.32), (-0.35, 0.55, 0.1)):
        m.add("Head", blob("shell2", c + A(p), 0.10, seg=(3, 6), box=0), gear=True)
    b = m.F["body"]
    for i in range(7):
        a = 2 * math.pi * i / 7
        p = b + A((math.cos(a) * 0.66, -0.35, 0.35 + math.sin(a) * 0.66))
        m.add("Body", plate("shell", [(-0.32, -0.38), (0.32, -0.38), (0.36, 0.15), (0.12, 0.42 + 0.1 * (i % 2)), (-0.30, 0.12)], p, (-math.sin(a), 0, math.cos(a)), (math.cos(a) * 0.25, 1, math.sin(a) * 0.25), 0.03, 0.03, box=0.3), gear=True)
    return m


@design("wyvern")
def _(k):
    m = new(k, skin2=(222, 196, 140), wing=(168, 96, 76), horn=(224, 200, 156), claw=(70, 56, 50), bone=(244, 236, 214))
    wyvern(m, tailtip="spade")
    e = m.F.get("tailend")
    return m


@design("storm_wyvern")
def _(k):
    m = new(k, skin=(74, 90, 136), skin2=(170, 190, 222), wing=(96, 116, 176), horn=(214, 226, 246), claw=(50, 56, 76), bone=(240, 244, 250), glow=(170, 226, 255))
    wyvern(m, (0.56, 0.60, 1.30), 5.0, 2.0, (0, 1.75, -1.75), 0.42, 5, 1.0, 0.26, muzzle=1.3, horns=1.6, y=2.3, up=0.46)
    b, md, hd, c = m.F["body"], m.F["neckm"], m.F["neckh"], m.F["headc"]
    # a sail that sparks down its back, a rod of a horn on the nose
    P = [b + A((0, 0.55, -0.85)), b + A((0, 1.55, -0.65)), b + A((0, 1.15, -0.25)), b + A((0, 1.70, 0.05)), b + A((0, 1.10, 0.38)), b + A((0, 1.30, 0.72)), b + A((0, 0.45, 1.05))]
    m.add("Body", plate("wing", [(p[2] - b[2], p[1] - b[1]) for p in P] + [(0, 0.35)], b, (0, 0, 1), (0, 1, 0), 0.03, 0.03, edge="glow"))
    m.add("Head", horn("glow", [c + A((0, 0.10, -0.75)), c + A((0, 0.55, -0.95)), c + A((0, 1.05, -0.88))], 0.10, 0.012, n=5, mid=1))
    z = [md + A((0.30, -0.2, 0.1)), lerp(md, hd, 0.35) + A((0.34, 0.15, 0)), lerp(md, hd, 0.5) + A((0.26, 0.0, 0)), hd + A((0.30, 0.0, 0.1))]
    g = limb("glow", z, [0.03, 0.06, 0.05, 0.012], n=4, sq=0, box=0)
    m.add("Neck", g + g.mirror())
    return m


@design("crag_wyvern")
def _(k):
    m = new(k, skin=(140, 128, 112), skin2=(190, 172, 142), wing=(150, 120, 96), horn=(110, 100, 92), claw=(66, 58, 54), bone=(236, 226, 200), stone=(156, 146, 134), moss=(116, 146, 78), glow=(255, 190, 90))
    wyvern(m, (0.86, 0.82, 1.15), 3.9, 2.0, (0, 0.75, -1.65), 0.56, 3, 0.95, 0.42, muzzle=0.8, horns=0.0, spines=False, y=2.1, nr=0.50, tailtip="club")
    b, c = m.F["body"], m.F["headc"]
    # a hide of boulders, a ram's boss on the head
    for i, (x, y, z, r) in enumerate(((0, 0.95, -0.55, 0.55), (0.5, 0.75, 0.05, 0.50), (-0.5, 0.78, 0.0, 0.52), (0, 0.98, 0.45, 0.55), (0.42, 0.62, 0.80, 0.40), (-0.40, 0.62, 0.78, 0.42))):
        m.add("Body", rock("stone", b + A((x, y, z)), (r, r * 0.72, r), i + 2, 3.2, 0.14, box=0.3), gear=True)
    m.add("Body", blob("moss", b + A((0.1, 1.32, 0.42)), (0.42, 0.12, 0.40), seg=(4, 7), jag=0.12, seed=3, box=0), gear=True)
    m.add("Head", rock("stone", c + A((0, 0.42, -0.25)), (0.62, 0.36, 0.52), 5, 3.4, 0.12, box=0.5))
    for s in (1, -1):
        m.add("Head", horn("horn", [c + A((s * 0.45, 0.42, -0.05)), c + A((s * 1.0, 0.50, 0.25)), c + A((s * 1.15, 0.05, -0.15)), c + A((s * 0.95, -0.20, -0.50))], 0.24, 0.04, n=6, mid=1))
    return m


@design("bone_drake")
def _(k):
    m = new(k, bone=(226, 218, 196), claw=(120, 108, 96), horn=(196, 184, 158), wing=(74, 66, 84), glow=(140, 255, 190), eye=(140, 255, 190), dark=(30, 28, 32))
    wyvern(m, (0.62, 0.66, 1.15), 4.6, 2.2, (0, 1.5, -1.75), 0.46, 4, 1.0, 0.17, bone=True, rag=1.0, y=2.25)
    F = m.F
    b, n0, md, hd, c, r = F["body"], F["neck0"], F["neckm"], F["neckh"], F["headc"], F["headr"]
    # a spine of beads, ribs hooped under it, a cold light where a heart was
    sp = [b + A((0, 0.20, 1.10)), b + A((0, 0.48, 0.1)), n0 + A((0, 0.05, 0.1))]
    for i in range(8):
        u = i / 7 * 2
        p = lerp(sp[int(min(1, u // 1))], sp[int(min(1, u // 1)) + 1], u - min(1, u // 1))
        m.add("Body", blob("bone", p, (0.15, 0.16, 0.13), seg=(4, 6), box=0.15) + spike("bone", p, p + A((0, 0.48, 0.12)), 0.08, n=4, box=0))
        if 1 <= i <= 6:
            k_ = 1 - 0.12 * abs(i - 4)
            for s in (1, -1):
                m.add("Body", limb("bone", [p, p + A((s * 0.62 * k_, -0.20, 0)), p + A((s * 0.66 * k_, -0.80 * k_, -0.05)), p + A((s * 0.20, -1.15 * k_, -0.10))], [0.07, 0.085, 0.07, 0.03], n=5, sq=0, box=0.1))
    m.F["ribbox"] = True
    m.add("Body", blob("glow", b + A((0, 0.0, -0.35)), (0.26, 0.32, 0.30), seg=(4, 7), box=0.8))
    for J, a, q in (("Body", n0, md), ("Neck", md, hd)):
        for i in range(4):
            p = lerp(a, q, (i + 0.5) / 4)
            m.add(J, blob("bone", p, (0.15, 0.15, 0.15), seg=(4, 6), box=0.5) + spike("bone", p, p + A((0, 0.28, 0.20)), 0.07, n=4, box=0))
    g = limb("bone", [c + A((0, 0, r * 0.7)), c, c + A((0, -r * 0.05, -r * 0.8)), c + A((0, -r * 0.20, -r * 2.2))], [(r * 0.55, r * 0.55), (r * 0.78, r * 0.62), (r * 0.42, r * 0.36), (r * 0.18, r * 0.16)], n=8, sq=0.25, mid=1)
    g = g + eyes(c + A((r * 0.55, r * 0.10, -r * 0.55)), r * 0.50, r * 0.42, 20) + teeth("bone", [c + A((r * 0.32, -r * 0.36, -r * 0.7)), c + A((r * 0.14, -r * 0.34, -r * 2.05))], (0, -1, 0), r * 0.42, r * 0.10, 5) + teeth("bone", [c + A((-r * 0.32, -r * 0.36, -r * 0.7)), c + A((-r * 0.14, -r * 0.34, -r * 2.05))], (0, -1, 0), r * 0.42, r * 0.10, 5)
    for s in (1, -1):
        g = g + horn("horn", [c + A((s * r * 0.5, r * 0.35, 0.05)), c + A((s * r * 1.1, r * 0.75, r * 1.0)), c + A((s * r * 0.95, r * 0.55, r * 2.4))], r * 0.22, 0.02, n=5, mid=1)
    m.add("Head", g)
    m.joint("Jaw", "Head", c + A((0, -r * 0.35, 0.05)))
    m.add("Jaw", limb("bone", [c + A((0, -r * 0.55, r * 0.15)), c + A((0, -r * 0.80, -r * 0.9)), c + A((0, -r * 0.72, -r * 1.95))], [(r * 0.40, r * 0.12), (r * 0.26, r * 0.12), (r * 0.12, r * 0.08)], n=5, sq=0.3, box=0.6) + teeth("bone", [c + A((r * 0.20, -r * 0.68, -r * 0.7)), c + A((r * 0.10, -r * 0.66, -r * 1.85))], (0, 1, 0), r * 0.32, r * 0.09, 4) + teeth("bone", [c + A((-r * 0.20, -r * 0.68, -r * 0.7)), c + A((-r * 0.10, -r * 0.66, -r * 1.85))], (0, 1, 0), r * 0.32, r * 0.09, 4))
    return m


# ── the cockatrice ───────────────────────────────────────────────────────────
@design("cockatrice")
def _(k):
    m = new(k, wing2=(92, 66, 48), comb=(214, 58, 48), leg=(226, 180, 80), claw=(80, 62, 50), scale=(112, 146, 84), scale2=(200, 206, 130), wing=(178, 124, 74), hair=(228, 170, 90))
    F = m.F
    b = A((0, 3.0, 0))
    m.joint("Torso", None, b)
    m.add("Torso", limb("skin", [b + A((0, -0.15, 1.0)), b + A((0, 0.0, 0.1)), b + A((0, 0.45, -0.70))], [(0.40, 0.42), (0.85, 0.86), (0.62, 0.66)], n=10, sq=0, mid=1) + limb("skin", [b + A((0, 0.45, -0.60)), b + A((0, 1.15, -0.92))], [0.50, 0.32], n=8, sq=0))
    m.add("Torso", ruff("hair", b + A((0, 1.0, -0.85)), 0.36, 0.36, (0, -0.8, -0.5), 11, 0.75, 0.32, 0.55, rows=2, seed=7))
    c = b + A((0, 1.62, -1.05))
    m.joint("Head", "Torso", b + A((0, 1.20, -0.90)))
    r = 0.42
    m.add("Head", blob("skin", c, (r * 0.95, r, r), seg=(6, 9)) + eyes(c + A((r * 0.62, r * 0.18, -r * 0.62)), r * 0.62, r * 0.55, 10))
    F.update(headc=c, headr=r, crown=c + A((0, r, 0)), body=b)
    beak(m, c, r, 1.1, 1.2, 0.55, "leg")
    m.add("Head", plate("comb", [(-0.42, 0), (-0.55, 0.42), (-0.28, 0.30), (-0.15, 0.72), (0.05, 0.38), (0.28, 0.78), (0.38, 0.35), (0.62, 0.52), (0.50, 0)], c + A((0, r * 0.72, 0)), (0, 0, 1), (0, 1, 0), 0.06, 0.05))
    for s in (1, -1):
        m.add("Head", blob("comb", c + A((s * 0.12, -r * 0.95, -r * 0.75)), (0.09, 0.26, 0.12), seg=(4, 6), box=0))
    B.feather_wings(m, "Torso", b + A((0.62, 0.42, -0.10)), 2.4, 1.5, n=6, up=0.24)
    # a snake for a tail, its own head on the end
    P = B.tail(m, "Torso", b + A((0, 0.0, 0.95)), (0, 0.45, 1), 3, 1.0, 0.30, slot="scale", spines="scale2", up=0.35)
    fan(m, "Torso", b + A((0, 0.35, 0.85)), (0, 1.0, 0.75), 5, 1.35, 0.36, "wing", "comb", spread=70)
    hp = b + A((0.42, -0.45, 0.10))
    m.jpair("Leg", None, hp)
    kn = hp + A((0.06, -0.85, -0.20))
    m.pair("Leg", limb("skin", [hp, lerp(hp, kn, 0.4), kn], [(0.34, 0.42), (0.34, 0.42), (0.17, 0.19)], n=7, sq=0))
    m.jpair("Shin", "Leg*", kn)
    f = A((kn[0], 0.14, 0.0))
    g = limb("leg", [kn, f], [0.13, 0.11], n=6) + spike("claw", lerp(kn, f, 0.65), lerp(kn, f, 0.65) + A((0, 0.12, 0.55)), 0.09, n=4, box=0)
    for i in range(3):
        a = (i - 1) * 0.55
        e = f + A((math.sin(a) * 0.6, -0.05, -math.cos(a) * 0.6))
        g = g + limb("leg", [f, e], [0.12, 0.08], n=5, box=0.4 if i == 1 else 0) + spike("claw", e, e + A((math.sin(a) * 0.18, -0.07, -0.26)), 0.08, n=4, box=0)
    m.pair("Shin", g)
    return m


# ── the gargoyle, the imps ───────────────────────────────────────────────────
@design("gargoyle")
def _(k):
    m = new(k, skin=(140, 140, 138), skin2=(170, 168, 160), stone=(112, 112, 112), wing=(120, 118, 118), claw=(88, 86, 88), horn=(100, 98, 98), moss=(116, 138, 84), glow=(255, 130, 60), bone=(206, 202, 190))
    B.biped(m, "hulking", hunch=24, claws="claw", digi=True, belly="skin", tw=2.3, th=2.0, td=1.3, arm=2.5, armw=0.75, legw=0.85, leg=1.9, stance=0.6, elbows=True, knees=True)
    F = m.F
    H.beast(m, muzzle=0.55, mw=1.35, ears="big", eark=0.9, fangs=1.5, nose="stone", low="skin", jawslot="skin")
    c, r = F["headc"], F["headr"]
    for s in (1, -1):
        m.add("Head", horn("horn", [c + A((s * r * 0.42, r * 0.55, 0)), c + A((s * r * 1.05, r * 1.25, 0.15)), c + A((s * r * 0.9, r * 2.0, -0.10))], r * 0.28, 0.02, n=6, mid=1))
    B.bat_wings(m, F["chestJ"], F["spine"](0.85) + A((0.35, 0, 0.42)), 3.3, 1.9, r=0.14, up=0.62, back=0.25, sweep=0.5)
    # it came off a cathedral: cracks, lichen, the block it sat on still on its ankles
    for i, (x, y) in enumerate(((0.3, 0.85), (-0.42, 0.75))):
        m.add("Torso", blob("moss", W.rear(m, y, x, 0.05), (0.32, 0.18, 0.16), seg=(4, 7), jag=0.12, seed=i, box=0), gear=True)
    p = [W.front(m, u, x, 0.02) for u, x in ((0.92, 0.35), (0.75, 0.10), (0.62, 0.22), (0.45, -0.05))]
    m.add("Torso", limb("glow", p, [0.03, 0.05, 0.04, 0.012], n=4, sq=0, box=0), gear=True)
    a = F["ankle"]
    m.pair(F["shinJ"], block("stone", (a[0], 0.16, -0.05), (0.78, 0.32, 1.05), 0.06, box=0.6), gear=True)
    B.tail(m, "Torso", F["hip"] + A((0, 0.05, 0.35)), (0, 0.1, 1), 2, 0.95, 0.16, slot="skin", tip="spade")
    return m


def imp_(m, horns=1.0, wingk=1.0):
    B.biped(m, "lean", hunch=22, claws="claw", digi=True, toes=2, tw=1.15, th=1.25, td=0.78, arm=1.85, armw=0.32, legw=0.44, leg=1.45, stance=0.28, head=0.66)
    F = m.F
    H.goblin(m, ears=0.8, nose=0.5, eslant=26, tusks=1.2)
    c, r = F["headc"], F["headr"]
    for s in (1, -1):
        m.add("Head", horn("horn", [c + A((s * r * 0.45, r * 0.62, -0.05)), c + A((s * r * 0.95 * horns, r * 1.35, 0.0)), c + A((s * r * 0.70 * horns, r * (1.5 + 0.8 * horns), -0.18))], r * 0.24, 0.02, n=6, mid=1))
    B.bat_wings(m, F["chestJ"], F["spine"](0.80) + A((0.16, 0, 0.22)), 2.5 * wingk, 1.4 * wingk, r=0.07, up=0.52, back=0.12)
    B.tail(m, "Torso", F["hip"] + A((0, 0.0, 0.18)), (0, 0.0, 1), 2, 0.85, 0.09, slot="skin", tip="spade", up=0.4)
    return m


@design("imp")
def _(k):
    m = new(k, skin2=(236, 150, 110), wing=(150, 50, 52), horn=(74, 58, 58), claw=(60, 46, 48), bone=(246, 236, 210), cloth=(76, 60, 66), wood=(110, 80, 60), metal=(150, 152, 160), trim=(220, 176, 84))
    imp_(m)
    W.tassets(m, "cloth", 3, 0.42, 0.30)
    hold(m, X.spear(2.0, "metal", "wood", tip="trident", down=0.9, size=0.7), 30)
    return m


@design("imp_firestarter")
def _(k):
    m = new(k, skin2=(255, 196, 120), wing=(120, 48, 40), horn=(60, 48, 50), claw=(54, 42, 44), bone=(246, 236, 210), cloth=(80, 60, 54), leather=(110, 74, 54), flame=(255, 140, 44), flame2=(255, 226, 120), glow=(255, 160, 60), metal=(120, 112, 116), stone=(110, 98, 96), belt=(84, 58, 46), cloth3=(110, 80, 60), glass=(255, 170, 80), pot=(150, 92, 60), wood=(110, 80, 60), trim=(220, 170, 90))
    imp_(m, 1.5, 0.75)
    F = m.F
    c, r = F["headc"], F["headr"]
    m.add("Head", X.fire(c + A((0, r * 0.65, 0.10)), 1.0, 0.30, 4), gear=True)
    W.belt(m)
    W.bandolier(m)
    h = F["hand"]
    for s, J in ((1, "R"), (-1, "L")):
        p = A((h[0] * s, h[1] - 0.12, h[2] - 0.12))
        m.add(F["armJ"] + J, X.fire(p, 0.62, 0.20, 3), gear=True)
    W.pots(m)
    return m
