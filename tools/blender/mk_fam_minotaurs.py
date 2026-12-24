"""minotaurs, and The Grand Champion"""
import math
from mk_core import *  # noqa: F401,F403
from mk_core import A, G
import mk_bodies as B
import mk_gear as X
import mk_heads as H
from mk_fam_folk1 import bracers, hold, off, rags, strap
from mk_kinds import design, new


def bull_body(m, fur="hair", shag=1.0, **o):
    a = dict(build="hulking", hunch=11, claws=None, feet="hoof", digi=True, belly="skin", waist=0.80, head=0.82, headz=0.10, leg=2.35, legw=1.02, armw=1.04, arm=2.75, tw=3.15, th=2.55, footslot="claw", fingers=3)
    a.update(o)
    B.biped(m, a.pop("build"), **a)
    F = m.F
    # shag on the thighs, and a mane down the neck and back
    for i in range(7):
        a_ = math.radians(-60 + 45 * i)
        d = A((math.cos(a_), 0, math.sin(a_)))
        for q in range(2):
            p = A((F["stance"], F["leg"] - 0.25 - 0.45 * q, -0.05 - 0.14 * q)) + d * F["legw"] * 0.44
            m.pair("Leg", tuft(fur, p, d * 0.45 + A((0, -1, 0)), 0.62 * shag, 0.42, 0.0, tone=1.0 - 0.1 * (i % 2)))
    for i in range(6):
        for s in (1, -1):
            p = F["spine"](1.0 - 0.09 * i) + F["back"] * F["td"] * 0.46 + A((s * (0.16 + 0.05 * i), 0, 0))
            m.add(F["chestJ"], tuft(fur, p, A((s * 0.35, -0.7, 0)) + F["back"] * 0.9, 0.75 * shag, 0.50, 0.05))
    m.joint("Tail", "Torso", F["hip"] + A((0, 0.15, F["td"] * 0.42)))
    p = F["hip"] + A((0, 0.12, F["td"] * 0.40))
    m.add("Tail", limb("skin", [p, p + A((0, -0.15, 0.55)), p + A((0, -1.0, 0.75))], [0.10, 0.08, 0.06], n=6, sq=0))
    for i in range(4):
        m.add("Tail", tuft(fur, p + A((0, -0.95, 0.74)), (math.cos(i * 1.6) * 0.3, -1, math.sin(i * 1.6) * 0.3), 0.55, 0.26, 0.0))
    return m


@design("tb_colosseum")
def grand_champion(k):
    """the arena's undefeated: laurel and gold, a gladiator's one great pauldron, the champion's belt,
    a round shield with a sun on it and an axe the height of a man; hurt, the plume and pauldron burn"""
    m = new(k, skin=(122, 76, 52), skin2=(74, 48, 40), hair=(58, 34, 30), claw=(52, 44, 46), horn=(226, 214, 184), metal=(176, 132, 62), edge=(250, 222, 150), trim=(226, 178, 80), cloth=(156, 34, 40), leather=(84, 54, 40), leaf=(214, 188, 92), eye=(255, 96, 60), steel=(150, 154, 166), glow=(255, 150, 60))
    bull_body(m, th=2.7, tw=3.35, armw=1.12, waist_=True, neck_=True, wrist=True)
    F = m.F
    H.bull(m, horns=1.12, mane="hair", low="skin2", snap="L")
    h, r = F["headc"], F["headr"]
    # the laurel, gold, round the brow behind the horns
    for i in range(7):
        for s in (1, -1):
            a = math.radians(12 + 24 * i)
            p = h + A((s * math.cos(a) * r * 0.80, r * 0.42 + math.sin(a) * r * 0.62, -r * 0.30 + 0.05 * i))
            m.add("Head", plate("leaf", [(0, -0.05), (0.10, 0.12), (0, 0.38), (-0.10, 0.12)], p, unit(A((0.3 * s, 0, -1))), unit(A((-s * math.sin(a) * 0.5 + s * 0.6, math.cos(a) * 0.4 + 0.6, -0.4))), 0.02, 0.03, box=0), gear=True)
    # the champion's belt: plates and a great round boss, a pteruges skirt
    hy, tw, td = F["hip"][1], F["tw"], F["td"]
    m.add("Torso", band("leather", (0, hy + 0.14, 0), tw * 0.40, td * 0.50, 0.52, 0.06, n=12), gear=True)
    for s in (-1, 1):
        for q in (0.52, 0.92):
            m.add("Torso", plate("trim", [(-0.24, -0.24), (0.24, -0.24), (0.24, 0.24), (-0.24, 0.24)], (s * tw * 0.40 * q, hy + 0.14, -td * (0.60 - 0.22 * q * q)), unit(A((1, 0, s * 0.55 * q))), (0, 1, 0), 0.05, 0.05, edge="edge", edge_w=0.05, box=0), gear=True)
    c = A((0, hy + 0.20, -td * 0.60))
    m.add("Torso", X.shield("round", 0.50, "trim", "edge", "metal").move(c), gear=True)
    n = 9
    for i in range(n):
        a = math.pi * (i + 0.5) / n
        for s in (-1, 1):
            p = A((math.cos(a) * tw * 0.42, hy - 0.06, s * math.sin(a) * td * 0.52))
            o = unit(A((p[0] * 0.6, 0, p[2] * 1.3)))
            x = unit(np.cross(UP, o))
            L = 0.86 if i % 2 else 0.74
            m.add("Torso", plate("leather" if i % 2 else "cloth", [(-0.19, 0), (0.19, 0), (0.17, -L), (0, -L - 0.14), (-0.17, -L)], p, x, unit(A((0, 1, 0)) - o * 0.22), 0.03, 0.03, box=0.25), gear=True)
            m.add("Torso", blob("trim", p - A((0, L - 0.02, 0)) + o * (0.24 + 0.04), (0.09, 0.09, 0.05), seg=(3, 6), box=0), gear=True)
    # a harness to the one great pauldron, layered, spiked, with a lion's boss
    strap(m, side=1, w=0.17, t=0.06)
    strap(m, side=-1, w=0.13, t=0.05)
    sh = F["sh"]
    for q in range(3):
        k_ = 1.0 - 0.17 * q
        c = sh + A((0.10 + 0.10 * q, 0.28 - 0.36 * q, 0))
        m.add("ArmR", blob("metal", c, (0.86 * k_, 0.46 * k_, 0.92 * k_), seg=(5, 10), k=2.5, flat=-0.25, R=euler(z=-24 - 8 * q), box=0.7 if q == 0 else 0.3, tone=1.06 - 0.08 * q), gear=True)
        m.add("ArmR", ring("edge", c + A((0.10, -0.12 * k_, 0)), 0.86 * k_, 0.05, n=12, axis=unit(A((0.42 + 0.1 * q, 1, 0))), m=4), gear=True)
    for i in range(3):
        b = sh + A((0.02 + 0.30 * i, 0.68 - 0.20 * i, 0))
        m.add("ArmR", horn("horn", [b, b + A((0.12 + 0.10 * i, 0.42, 0)), b + A((0.08 + 0.22 * i, 0.86 - 0.16 * i, -0.12))], 0.15, n=6, mid=1), gear=True)
    # wraps on the fighting arm, a bracer on the other, old scars
    bracers(m, "leather", "trim", k=0.72)
    for (x, y, a) in ((0.62, 0.05, 25), (0.72, -0.12, 25), (-0.66, -0.55, -20)):
        m.add("Chest", limb("skin2", [F["chest"] + A((x - 0.24, y - 0.10, -td * 0.60)), F["chest"] + A((x + 0.20, y + 0.12, -td * 0.52))], [(0.03, 0.05), (0.02, 0.03)], n=4, box=0))
    # the shield: a sun of gold on red, held out on the left arm
    g = X.shield("round", 1.30, "cloth", "metal", "trim", spikes=0)
    for i in range(12):
        a = 2 * math.pi * i / 12
        d = A((math.cos(a), math.sin(a), 0))
        g = g + plate("trim", [(-0.10, 0.34), (0.10, 0.34), (0, 0.98 if i % 2 == 0 else 0.74)], (0, 0, -0.17), unit(np.cross(d, A((0, 0, 1)))), d, 0.03, 0.02, box=0)
    off(m, g, at=(0.42, -0.05, -0.18), turn=(0, -32, 0), until=2)
    # (split: the half that is left of it, hanging off the arm)
    o = [(-1.12, -0.62), (-0.44, -1.16), (-0.10, -0.80), (-0.26, -0.42), (0.10, -0.12), (-0.16, 0.22), (0.16, 0.52), (-0.10, 0.86), (-0.44, 1.18), (-1.10, 0.66), (-1.28, 0.02)]
    g = plate("cloth", o, (0, 0, 0), (-1, 0, 0), (0, 1, 0), 0.06, 0.06, edge="metal", edge_w=0.18, crown=0.18) + X.cracks([[(0.24, 0.95, -0.24), (0.02, 0.5, -0.30), (0.26, 0.1, -0.30), (0.06, -0.35, -0.3), (0.3, -0.85, -0.22)]], 0.09)
    off(m, g, at=(0.42, -0.25, -0.18), turn=(0, -32, 24), phase=2)
    # the axe: two moons on a long haft
    g = X.axe(4.4, 1.55, 1.95, "steel", True, "wood", 0.10, True, "edge", "trim", down=1.5, big=1.0)
    hold(m, g, tilt=38)
    # (hurt: a horn gone, the shield split, the pauldron's spikes and the mane on fire, the hide
    # splitting over what burns inside)
    ch, D = F["chest"], td
    for i in range(3):
        b = sh + A((0.02 + 0.30 * i, 0.70 - 0.20 * i, 0))
        m.add("ArmR", X.fire(b, 1.7 - 0.3 * i, 0.55, 3, (0.15, 0, 0.35), seed=i), phase=2)
    for i in range(4):
        p = h + A((0, r * (0.75 - 0.34 * i), r * (0.35 + 0.22 * i)))
        m.add("Head", X.fire(p, 1.5 - 0.1 * i, 0.50, 3, (0, 0, 0.7), seed=9 + i), phase=2)
    m.add("Chest", X.cracks([
        [ch + A((-1.10, 0.42, -D * 0.50)), ch + A((-0.70, 0.20, -D * 0.66)), ch + A((-0.52, -0.15, -D * 0.68)), ch + A((-0.10, -0.22, -D * 0.62)), ch + A((0.05, -0.62, -D * 0.62)), ch + A((0.40, -0.85, -D * 0.60))],
        [ch + A((-0.52, -0.12, -D * 0.68)), ch + A((-0.66, -0.55, -D * 0.60)), ch + A((-0.50, -0.95, -D * 0.52))],
        [ch + A((1.15, 0.15, -D * 0.52)), ch + A((0.78, -0.02, -D * 0.67)), ch + A((0.62, -0.42, -D * 0.60)), ch + A((0.86, -0.72, -D * 0.46))]], 0.13), phase=2)
    e, w, aw = F["el"], F["wr"], F["armw"]
    m.add("ArmL", X.cracks([[sh + A((0.05, 0.25, -aw * 0.55)), sh + A((0.16, -0.25, -aw * 0.62)), sh + A((-0.02, -0.6, -aw * 0.56)), e + A((0.0, 0.2, -aw * 0.45))]], 0.11).mirror(), phase=2)
    kn = F["knee"]
    m.pair("Leg", X.cracks([[lerp(F["hip"], kn, 0.35) + A((F["stance"] * 0.7, 0, -F["legw"] * 0.70)), lerp(F["hip"], kn, 0.65) + A((F["stance"] * 0.2, 0, -F["legw"] * 0.62)), kn + A((0.05, 0.12, -F["legw"] * 0.40))]], 0.09), phase=2)
    for s in (1, -1):
        m.add("Head", spike("flame", h + A((s * 0.5 * r, 0.2 * r, -0.5 * r)), h + A((s * 1.2 * r, 1.0 * r, 0.2 * r)), 0.18 * r, n=4), phase=2)
    return m
