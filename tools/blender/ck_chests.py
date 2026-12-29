"""
THE CHESTS (BitLeveling): the room chest by rank, E to S (room1 to room6), the boss's hoard (boss), and the
rare ones (enchanted, hollow, red). Each has an outline of its own. ck_core.py says how they are written;
    <bpy venv>/bin/python tools/blender/ck_pack.py look room1,boss out.png      a picture: shut, opening, from behind
    <bpy venv>/bin/python tools/blender/ck_pack.py pack                         into shared/Hunter/ChestPack
"""
import math
import random

import numpy as np

from ck_core import axis_turn, B, Chest, Geo, arc, both, coin, ext, face, gem, heap, hoop, horn, ico, inside, join, keyhole, lathe, loft, planks, ring_handle, rivet, shell, strip, tube, walls
import wk_core as W

ALL = {}


def chest(fn):
    ALL[fn.__name__] = fn
    return fn


def _std(c, back, y, lock_t=0.2):
    """how nearly all of them open: the lock gives, the lid swings on its hinge at the back"""
    c.joint("lid", (0, y, back))
    c.move("lid", 0.24, 0.92, turn=(1, 0, 0, -c.info["open"]))
    c.mark("mouth", (0, y, 0))


@chest
def room1():
    """E: a nailed coffer of raw boards, rope for handles, a peg for a lock"""
    c = Chest("room1", open=112, most=26, bw=3.9, bh=1.9, bd=2.5, by=0)
    c.ink("wood", (164, 118, 74)).ink("iron", (84, 88, 98), "metal").ink("rope", (196, 172, 122)).ink("trim", (128, 88, 54), slot="trim").ink("dark", (58, 40, 28))
    w, d, h = 3.7, 2.4, 1.6
    _std(c, -d / 2 + 0.02, h + 0.02)
    rng = random.Random(4)
    # two skids, boards, corner posts
    c.add("base", "trim", both(B(0.34, 0.2, d + 0.2, 1.25, 0.1, 0, 0.05)))
    for i, (y, s) in enumerate(planks(2, 0.2, h, 0.035)):
        for side in (1, -1):
            c.add("base", "wood", B(w - 0.12 - 0.05 * i, s, 0.16, rng.uniform(-0.03, 0.03), y, side * (d / 2 - 0.08), 0.03, rot=[("z", rng.uniform(-0.8, 0.8))]), tone=[1.0, 0.86][(i + (side > 0)) % 2])
        c.add("base", "wood", both(B(0.16, s, d - 0.3, w / 2 - 0.12, y, 0, 0.03)), tone=[0.92, 1.02][i])
    c.add("base", "trim", both(B(0.34, h - 0.24, 0.12, w / 2 - 0.2, h / 2 + 0.08, d / 2 + 0.05, 0.03) + B(0.12, h - 0.26, 0.34, w / 2 + 0.01, h / 2 + 0.08, d / 2 - 0.16, 0.03) + B(0.12, h - 0.26, 0.34, w / 2 + 0.01, h / 2 + 0.08, -d / 2 + 0.16, 0.03)), wear=dict(w=0.035, least=0.5, most=12))
    # a brace across the front
    c.add("base", "trim", B(2.92, 0.26, 0.1, 0, 0.9, d / 2 + 0.05, 0.03, rot=[("z", 21)]), wear=dict(w=0.035, least=0.5, most=4))
    c.add("base", "iron", both(rivet((w / 2 - 0.2, 0.4, d / 2 + 0.11), r=0.07) + rivet((w / 2 - 0.2, 1.38, d / 2 + 0.11), r=0.07)) + rivet((-1.22, 0.42, d / 2 + 0.1), r=0.06) + rivet((1.22, 1.38, d / 2 + 0.1), r=0.06))
    inside(c, w - 0.4, d - 0.34, 0.3, h - 0.03)
    # rope handles
    for s in (1, -1):
        p = [(s * (w / 2 + 0.05), 1.2, -0.46), (s * (w / 2 + 0.2), 1.04, -0.34), (s * (w / 2 + 0.28), 0.82, -0.12), (s * (w / 2 + 0.28), 0.8, 0.12), (s * (w / 2 + 0.2), 1.02, 0.34), (s * (w / 2 + 0.05), 1.2, 0.46)]
        c.add("base", "rope", tube(p, 0.075, 6) + B(0.2, 0.22, 0.2, s * (w / 2 + 0.08), 1.22, -0.47, 0.05) + B(0.2, 0.22, 0.2, s * (w / 2 + 0.08), 1.22, 0.47, 0.05))
    # the lid: three boards of uneven length, two battens
    for i, (z, s) in enumerate(planks(3, -d / 2 - 0.06, d / 2 + 0.12, 0.03)):
        L = [w + 0.3, w + 0.12, w + 0.26][i]
        c.add("lid", "wood", B(L, 0.16, s, [0.03, -0.05, 0.02][i], h + 0.1, z, 0.035, rot=[("z", [0.5, -0.4, 0.3][i])]), tone=[0.9, 1.04, 0.96][i], wear=dict(w=0.03, least=0.6, most=5))
    c.add("lid", "trim", both(B(0.36, 0.14, d + 0.1, 1.2, h + 0.24, 0.03, 0.04)), wear=dict(w=0.035, least=0.6, most=6))
    c.add("lid", "iron", both(join([rivet((1.2, h + 0.31, z), (0, 1, 0), 0.07) for z in (-0.86, 0.04, 0.9)])))
    # straw poking out under the lid
    straw = Geo()
    for i in range(9):
        x = -1.5 + i * 0.36 + rng.uniform(-0.1, 0.1)
        a = rng.uniform(-0.2, 0.2)
        straw = straw + horn([(x, h - 0.02, d / 2 - 0.1), (x + a, h + 0.03, d / 2 + 0.2), (x + a * 2, h - rng.uniform(0.06, 0.2), d / 2 + rng.uniform(0.3, 0.42))], [0.07, 0.06, 0.02], 0.03)
    c.ink("straw", (222, 190, 104))
    c.add("base", "straw", straw)
    # the hasp and its peg
    c.joint("lock", (0, h + 0.05, d / 2 + 0.14))
    c.add("lid", "iron", B(0.34, 0.16, 0.12, 0, h + 0.08, d / 2 + 0.17, 0.03))
    c.add("lock", "iron", B(0.32, 0.62, 0.08, 0, h - 0.26, d / 2 + 0.2, 0.03) + hoop(0.13, 0.07, 0.06, 10, axis="x").move(0, h - 0.4, d / 2 + 0.28))
    c.add("lock", "wood", B(0.62, 0.13, 0.13, 0.05, h - 0.4, d / 2 + 0.33, 0.03, rot=[("z", 6)]), tone=1.15)
    c.move("lock", 0.0, 0.26, turn=(1, 0, 0, -118), shift=(0, 0.02, 0.05), gone=False)
    c.mark("glint", (0, h - 0.4, d / 2 + 0.4))
    heap(c, w - 0.46, d - 0.4, 0.86, 0.66, 3, gems=2, coins=12)
    # the plain version
    c.pb("base", "wood", w - 0.1, h - 0.16, d - 0.06, 0, 0.16 + h / 2 - 0.08, 0)
    c.pb("base", "dark", w - 0.4, 0.04, d - 0.34, 0, h - 0.0, 0)
    c.pb("base", "dark", w - 0.08, 0.05, d - 0.04, 0, 0.9, 0)
    c.pb("base", "trim", 0.34, 0.2, d + 0.2, 1.25, 0.1, 0, mirror=True)
    c.pb("base", "trim", 0.36, h - 0.2, 0.36, w / 2 - 0.12, h / 2 + 0.08, d / 2 - 0.1, mirror=True)
    c.pb("base", "trim", 0.36, h - 0.2, 0.36, w / 2 - 0.12, h / 2 + 0.08, -d / 2 + 0.1, mirror=True)
    c.pb("base", "trim", 2.9, 0.26, 0.12, 0, 0.9, d / 2 + 0.03, rot=[("z", 21)])
    for i, (z, sz) in enumerate(planks(3, -d / 2 - 0.06, d / 2 + 0.12, 0.05)):
        c.pb("lid", "wood", [w + 0.3, w + 0.12, w + 0.26][i], 0.16, sz, [0.03, -0.05, 0.02][i], h + 0.1, z, tone=[0.9, 1.06, 0.97][i])
    c.pb("lid", "trim", 0.36, 0.14, d + 0.1, 1.2, h + 0.24, 0.03, mirror=True)
    c.pl("base", "rope", [(w / 2 + 0.06, 1.22, -0.46), (w / 2 + 0.24, 0.84, 0.0), (w / 2 + 0.06, 1.22, 0.46)], 0.15, "Cylinder", mirror=True)
    for x, a in ((-1.1, 14), (-0.5, -20), (0.75, 24), (1.2, -12)):
        c.pb("base", "straw", 0.07, 0.34, 0.05, x, h - 0.08, d / 2 + 0.08, rot=[("z", a), ("x", -24)])
    c.pb("lock", "iron", 0.34, 0.62, 0.1, 0, h - 0.24, d / 2 + 0.2)
    c.pb("lock", "wood", 0.64, 0.15, 0.15, 0.05, h - 0.4, d / 2 + 0.33, rot=[("z", 6)], tone=1.15)
    return c


@chest
def room2():
    """D: a traveller's trunk: a swelling lid with wooden slats, leather straps with buckles over it, brass corners"""
    c = Chest("room2", open=106, most=30, bw=4.1, bh=2.55, bd=2.6, by=0)
    c.ink("hide", (104, 66, 46)).ink("wood", (176, 126, 74)).ink("strap", (70, 42, 32)).ink("trim", (214, 176, 96), "metal", slot="trim").ink("dark", (76, 34, 38)).ink("iron", (84, 88, 98), "metal")
    w, d, h = 4.0, 2.4, 1.55
    _std(c, -d / 2, h)
    c.add("base", "hide", walls(w - 0.08, d, 0.16, h))
    inside(c, w - 0.42, d - 0.34, 0.3, h - 0.02)
    # slats round the box, a rim at its mouth
    c.add("base", "wood", both(B(0.24, h - 0.2, 0.09, 0.98, h / 2 + 0.06, d / 2 + 0.03, 0.03)) + B(w + 0.06, 0.2, d + 0.1, 0, 0.2, 0, 0.04) + walls(w + 0.02, d + 0.08, h - 0.16, h, 0.2, 0.04), wear=dict(w=0.035, least=0.5, most=14))
    # the lid
    prof = [(-d / 2, h + 0.04)] + arc(0, h + 0.3, d / 2 + 0.02, 0.66, 170, 10, 8) + [(d / 2, h + 0.04)]
    c.add("lid", "hide", ext(prof[::-1], -w / 2 + 0.02, w / 2 - 0.02, 0.06), tone=1.08)
    c.add("lid", "wood", B(w + 0.04, 0.16, d + 0.1, 0, h + 0.1, 0, 0.04), wear=dict(w=0.035, least=0.5, most=8))
    for a in (38, 90, 142):
        p = arc(0, h + 0.3, d / 2 + 0.05, 0.69, a, a + 1, 1)[0]
        c.add("lid", "wood", B(w + 0.1, 0.1, 0.28, 0, 0, 0, 0.03).rot("x", 90 - a if a != 90 else 0).move(0, p[1], p[0]), wear=dict(w=0.035, least=0.6, most=4))
    # end boards
    c.add("lid", "wood", both(ext(prof[::-1], w / 2 - 0.08, w / 2 + 0.06, 0.03)), tone=0.86)
    # two straps right over it, with buckles
    for s in (1, -1):
        x = s * 1.32
        c.add("lid", "strap", strip([(-d / 2 - 0.04, h + 0.05)] + arc(0, h + 0.3, d / 2 + 0.09, 0.75, 168, 12, 9) + [(d / 2 + 0.1, h - 0.02)], 0.36, 0.07, x))
        c.add("base", "strap", B(0.36, h - 0.52, 0.07, x, h / 2 - 0.14, d / 2 + 0.07, 0.02))
        c.joint("buckle" + ("R" if s > 0 else "L"), (x, h - 0.06, d / 2 + 0.14))
        k = "buckle" + ("R" if s > 0 else "L")
        c.add(k, "strap", B(0.32, 0.62, 0.06, x, h - 0.33, d / 2 + 0.15, 0.02, top=(1, 1)), tone=1.2)
        fr = hoop(0.29, 0.07, 0.08, 4, axis="z").rot("z", 45).scale(1.0, 0.86, 1).move(x, h - 0.36, d / 2 + 0.2)
        c.add(k, "trim", fr + B(0.05, 0.36, 0.06, x, h - 0.36, d / 2 + 0.23, 0.01))
        c.move(k, 0.0 if s > 0 else 0.07, 0.17 if s > 0 else 0.25, turn=(1, 0, 0, -138), shift=(0, 0, 0.04))
    # brass corners
    for y0 in (0.26,):
        for s in (1, -1):
            for f in (1, -1):
                c.add("base", "trim", B(0.42, 0.42, 0.42, s * (w / 2 - 0.16), y0, f * (d / 2 - 0.16), 0.1), wear=dict(w=0.03, least=0.2, most=6))
                c.add("lid", "trim", B(0.4, 0.3, 0.4, s * (w / 2 - 0.14), h + 0.12, f * (d / 2 - 0.14), 0.08), wear=dict(w=0.03, least=0.2, most=6))
    # a round lock, leather handles
    c.add("base", "trim", lathe([(0, 0.34), (0.05, 0.34), (0.09, 0.27), (0.1, 0.0)], 10).rot("x", 90).move(0, h - 0.44, d / 2 + 0.02))
    c.add("base", "iron", keyhole(0, h - 0.44, d / 2 + 0.13))
    c.add("lid", "trim", B(0.3, 0.3, 0.09, 0, h + 0.02, d / 2 + 0.08, 0.03))
    for s in (1, -1):
        p = [(s * (w / 2), 1.02, -0.44), (s * (w / 2 + 0.2), 0.98, -0.3), (s * (w / 2 + 0.25), 0.86, 0), (s * (w / 2 + 0.2), 0.98, 0.3), (s * (w / 2), 1.02, 0.44)]
        c.add("base", "strap", tube(p, 0.085, 5), tone=1.2)
        c.add("base", "trim", B(0.12, 0.26, 0.2, s * (w / 2 + 0.03), 1.02, -0.46, 0.03) + B(0.12, 0.26, 0.2, s * (w / 2 + 0.03), 1.02, 0.46, 0.03))
    c.mark("glint", (0, h - 0.44, d / 2 + 0.2))
    heap(c, w - 0.44, d - 0.38, 0.84, 0.66, 5, gems=3, coins=14)
    # the plain version
    c.pb("base", "hide", w - 0.08, h - 0.18, d, 0, h / 2 + 0.08, 0)
    c.pb("base", "dark", w - 0.4, 0.04, d - 0.34, 0, h, 0)
    c.pb("base", "wood", w + 0.06, 0.2, d + 0.1, 0, 0.2, 0)
    c.pb("base", "wood", w + 0.02, 0.15, d + 0.08, 0, h - 0.09, 0)
    c.pb("base", "wood", 0.24, h - 0.2, 0.1, 0.98, h / 2 + 0.06, d / 2 + 0.03, mirror=True)
    # (the swelling lid: a rod sunk into the box, a wider one for each hoop and strap)
    R = 2.5
    cy = h + 0.98 - R / 2
    c.pb("lid", "wood", w + 0.04, 0.2, d + 0.1, 0, h + 0.12, 0)
    ch = d * 0.72
    c.pb("lid", "hide", w - 0.1, 0.5, d - 0.1, 0, h + 0.4, 0, tone=1.05)
    c.pb("lid", "hide", w - 0.1, 0.34, ch, 0, h + 0.8, 0, tone=1.12)
    c.pw("lid", "hide", w - 0.1, 0.34, (d - ch) / 2 - 0.05, 0, h + 0.8, -(ch + (d - ch) / 2) / 2, tone=0.95)
    c.pw("lid", "hide", w - 0.1, 0.34, (d - ch) / 2 - 0.05, 0, h + 0.8, (ch + (d - ch) / 2) / 2, rot=[("y", 180)], tone=1.18)
    c.pb("lid", "wood", w + 0.06, 0.1, 0.3, 0, h + 0.99, 0)
    c.pb("lid", "wood", w + 0.06, 0.1, 0.28, 0, h + 0.7, d / 2 - 0.12, rot=[("x", 45)])
    c.pb("lid", "strap", 0.36, 0.08, ch + 0.06, 1.32, h + 1.02, 0, mirror=True)
    c.pb("lid", "strap", 0.36, 0.08, 0.54, 1.32, h + 0.82, d / 2 - 0.14, rot=[("x", 45)], mirror=True)
    c.pb("lid", "strap", 0.36, 0.66, 0.08, 1.32, h + 0.32, d / 2 + 0.07, mirror=True)
    c.pb("base", "strap", 0.36, h - 0.52, 0.09, 1.32, h / 2 - 0.14, d / 2 + 0.06, mirror=True)
    c.pb("buckleR", "trim", 0.5, 0.46, 0.09, 1.32, h - 0.36, d / 2 + 0.17, mirror="buckleL")
    c.pb("buckleR", "strap", 0.28, 0.64, 0.12, 1.32, h - 0.33, d / 2 + 0.17, tone=1.3, mirror="buckleL")
    for f in (1, -1):
        c.pb("base", "trim", 0.42, 0.4, 0.42, w / 2 - 0.16, 0.26, f * (d / 2 - 0.16), mirror=True)
        c.pb("lid", "trim", 0.4, 0.26, 0.4, w / 2 - 0.14, h + 0.12, f * (d / 2 - 0.14), mirror=True)
    c.pc("base", "trim", 0.14, 0.7, 0, h - 0.44, d / 2 + 0.06, "z")
    c.pb("base", "iron", 0.1, 0.26, 0.06, 0, h - 0.46, d / 2 + 0.13)
    c.pb("lid", "trim", 0.3, 0.32, 0.1, 0, h + 0.02, d / 2 + 0.09)
    c.pl("base", "strap", [(w / 2, 1.02, -0.44), (w / 2 + 0.22, 0.88, 0), (w / 2, 1.02, 0.44)], 0.16, tone=1.2, mirror=True)
    return c


@chest
def room3():
    """C: the one everybody draws: a round lid, iron hoops with rivets, claw feet, a padlock"""
    c = Chest("room3", open=104, most=34, bw=4.4, bh=3.1, bd=2.9, by=0)
    c.ink("wood", (134, 72, 44)).ink("trim", (92, 100, 116), "metal", slot="trim").ink("steel", (178, 186, 200), "metal").ink("gold", (236, 184, 70), "metal").ink("dark", (52, 30, 28))
    w, d, h = 4.2, 2.7, 1.75
    _std(c, -d / 2 + 0.02, h)
    r = d / 2 - 0.02
    # the box, a little wider at the top, of boards
    for i, (y, s) in enumerate(planks(3, 0.3, h - 0.02, 0.03)):
        z = d / 2 - 0.16 + 0.07 * (i - 1)
        for f in (1, -1):
            c.add("base", "wood", B(w - 0.3, s, 0.2, 0, y, f * z, 0.035), tone=[0.84, 1.02, 0.92][(i + (f > 0)) % 3])
        c.add("base", "wood", both(B(0.2, s, d - 0.5, w / 2 - 0.2 + 0.03 * i, y, 0, 0.035)), tone=[0.9, 1.0, 0.86][i])
    inside(c, w - 0.58, d - 0.54, 0.42, h - 0.03)
    c.add("base", "wood", B(w - 0.36, 0.12, d - 0.36, 0, 0.3, 0, 0.03), tone=0.7)
    # iron: a rim, uprights, corners
    iron = dict(w=0.04, least=0.4, most=20)
    rim = B(w + 0.04, 0.2, 0.14, 0, h - 0.1, d / 2 + 0.0, 0.04) + B(w + 0.04, 0.2, 0.14, 0, h - 0.1, -d / 2 + 0.0, 0.04) + both(B(0.14, 0.2, d, w / 2 - 0.02, h - 0.1, 0, 0.04))
    c.add("base", "trim", rim, wear=iron, wear_to="steel")
    for x in (-1.34, 1.34):
        c.add("base", "trim", B(0.34, h - 0.34, 0.1, x, h / 2 + 0.05, d / 2 + 0.0, 0.03) + B(0.34, h - 0.34, 0.1, x, h / 2 + 0.05, -d / 2 + 0.0, 0.03), wear=iron, wear_to="steel")
        c.add("base", "steel", rivet((x, 0.55, d / 2 + 0.06), r=0.085) + rivet((x, 1.1, d / 2 + 0.06), r=0.085))
    for s in (1, -1):
        for f in (1, -1):
            c.add("base", "trim", B(0.26, h - 0.3, 0.26, s * (w / 2 - 0.1), h / 2 + 0.05, f * (d / 2 - 0.1), 0.05))
            # a claw foot
            foot = lathe([(0, 0.2), (0.12, 0.27), (0.3, 0.2), (0.44, 0.24)], 6)
            for a in (-34, 0, 34):
                foot = foot + horn([(0, 0.2, 0.16), (0, 0.17, 0.36), (0, 0.0, 0.46)], [0.15, 0.13, 0.03], 0.12).rot("y", a)
            c.add("base", "trim", foot.rot("y", 45 * s if f > 0 else 180 - 45 * s).move(s * (w / 2 - 0.12), 0, f * (d / 2 - 0.12)))
    # the round lid, of staves
    n = 6
    for i in range(n):
        a0, a1 = 180 * i / n + 1.2, 180 * (i + 1) / n - 1.2
        c.add("lid", "wood", shell(arc(0, h + 0.04, r, r * 0.98, a0, a1, 2), arc(0, h + 0.04, r - 0.2, r * 0.98 - 0.2, a0, a1, 2), -w / 2 + 0.14, w / 2 - 0.14), tone=[0.86, 1.04, 0.94, 1.0, 0.88, 0.98][i])
    c.add("lid", "dark", shell(arc(0, h + 0.04, r - 0.2, r - 0.22, 2, 178, 8), arc(0, h + 0.04, r - 0.26, r - 0.28, 2, 178, 8), -w / 2 + 0.2, w / 2 - 0.2))
    half = [(r - 0.02, h + 0.02)] + arc(0, h + 0.04, r - 0.02, r - 0.04, 6, 174, 8) + [(-r + 0.02, h + 0.02)]
    c.add("lid", "wood", both(ext(half, w / 2 - 0.26, w / 2 - 0.08, 0.02)), tone=0.8)
    for x, bw in ((-w / 2 + 0.16, 0.36), (-1.34 + 0.0, 0.34), (1.34, 0.34), (w / 2 - 0.16, 0.36)):
        if abs(x) > 1.6 or True:
            c.add("lid", "trim", strip([(r + 0.02, h + 0.02)] + arc(0, h + 0.04, r, r * 0.98, 8, 172, 9) + [(-r - 0.02, h + 0.02)], bw, 0.1, x), wear=dict(w=0.04, least=0.3, most=24), wear_to="steel")
        for a in (32, 62, 90, 118, 148):
            q = math.radians(a)
            c.add("lid", "steel", rivet((x, h + 0.04 + (r * 0.98 + 0.1) * math.sin(q), (r + 0.1) * math.cos(q)), (0, math.sin(q), math.cos(q)), 0.085, 0.06))
    c.add("lid", "trim", B(w + 0.06, 0.16, 0.16, 0, h + 0.1, d / 2 - 0.01, 0.04) + B(w - 0.1, 0.16, 0.14, 0, h + 0.1, -d / 2 + 0.03, 0.04), wear=iron, wear_to="steel")
    # the lock plate and the padlock
    plate = [(-0.42, 0.34), (-0.42, -0.2), (0, -0.62), (0.42, -0.2), (0.42, 0.34)]
    c.add("base", "gold", face([(x, y + h - 0.46) for x, y in plate], d / 2 + 0.07, 0.08, 0.05))
    c.add("lid", "gold", face([(-0.3, h + 0.36), (-0.24, h - 0.02), (0.24, h - 0.02), (0.3, h + 0.36), (0, h + 0.54)], d / 2 + 0.05, 0.1, 0.05))
    c.joint("lock", (0, h - 0.22, d / 2 + 0.26))
    c.add("lock", "steel", hoop(0.2, 0.09, 0.08, 12, 0, 180, axis="z").rot("z", 180).scale(1, -1, 1).move(0, h - 0.42, d / 2 + 0.27))
    c.add("lock", "gold", B(0.62, 0.52, 0.26, 0, h - 0.68, d / 2 + 0.28, 0.07), wear=dict(w=0.035, least=0.2, most=8))
    c.add("lock", "dark", keyhole(0, h - 0.68, d / 2 + 0.42, 1.0))
    c.move("lock", 0.0, 0.14, turn=(0, 0, 1, 24), shift=(0, -0.1, 0.12))
    c.move("lock", 0.12, 0.36, turn=(1, 0, 0, 60), shift=(0.1, -1.0, 0.3), gone=True)
    for s in (1, -1):
        c.add("base", "trim", B(0.1, 0.34, 0.4, s * (w / 2 - 0.02), 1.12, 0, 0.03))
        c.add("base", "steel", ring_handle(s * (w / 2 + 0.1), 1.16, 0, 0.3, 0.08, s))
    c.mark("glint", (0, h - 0.6, d / 2 + 0.45))
    heap(c, w - 0.6, d - 0.56, 1.0, 0.76, 7, gems=4, coins=16)
    # the plain version
    c.pb("base", "wood", w - 0.24, h - 0.36, d - 0.22, 0, h / 2 + 0.08, 0)
    c.pb("base", "dark", w - 0.5, 0.04, d - 0.5, 0, h, 0)
    for y in (0.78, 1.24):
        c.pb("base", "dark", w - 0.2, 0.045, d - 0.18, 0, y, 0)
    c.pb("base", "trim", w + 0.06, 0.2, d + 0.12, 0, h - 0.1, 0)
    c.pb("base", "trim", 0.34, h - 0.3, d + 0.04, 1.34, h / 2 + 0.05, 0, mirror=True)
    for f in (1, -1):
        c.pb("base", "trim", 0.32, h - 0.1, 0.32, w / 2 - 0.1, h / 2, f * (d / 2 - 0.1), mirror=True)
        c.pb("base", "trim", 0.44, 0.24, 0.62, w / 2 + 0.0, 0.12, f * (d / 2 + 0.02), rot=[("y", 45 * f)], mirror=True)
    c.staves("lid", "wood", h + 0.04, r, r * 0.98, 0, w - 0.3, 0.2, tones=(1.0, 0.9, 1.05, 0.94, 0.86))
    c.halfends("lid", "wood", h + 0.04, r - 0.04, r * 0.94, w / 2 - 0.2, 0.2, tone=0.84)
    for x in (w / 2 - 0.16, 1.34):
        c.staves("lid", "trim", h + 0.04, r + 0.09, r * 0.98 + 0.09, x, 0.34, 0.12, tones=(1.08, 1.0, 1.0, 0.94, 0.9), mirror=True)
    c.pb("lid", "trim", w + 0.08, 0.17, 0.2, 0, h + 0.1, d / 2)
    c.pb("lid", "trim", w - 0.1, 0.17, 0.16, 0, h + 0.1, -d / 2 + 0.03)
    c.pb("base", "gold", 0.84, 0.72, 0.1, 0, h - 0.4, d / 2 + 0.08)
    c.pb("lid", "gold", 0.56, 0.42, 0.12, 0, h + 0.2, d / 2 + 0.07)
    c.pb("lock", "gold", 0.62, 0.5, 0.26, 0, h - 0.68, d / 2 + 0.26)
    c.pb("lock", "steel", 0.44, 0.3, 0.12, 0, h - 0.32, d / 2 + 0.2)
    c.pb("lock", "dark", 0.1, 0.26, 0.04, 0, h - 0.7, d / 2 + 0.39)
    c.pc("base", "steel", 0.1, 0.62, w / 2 + 0.03, 1.0, 0, mirror=True)
    return c


@chest
def room4():
    """B: a strongbox of dark steel: sloped walls, a roof like a coffin's with a fin at every corner, three bolts
    that a wheel draws back"""
    c = Chest("room4", open=100, most=34, bw=4.5, bh=2.8, bd=3.0, by=0)
    c.ink("steel", (70, 82, 110), "metal").ink("plate", (112, 128, 162), "metal").ink("trim", (188, 200, 224), "metal", slot="trim").ink("dark", (26, 28, 40)).ink("glow", (172, 116, 255), "glow", slot="gem")
    w, d, h = 4.4, 2.8, 1.75
    _std(c, -d / 2 + 0.06, h)
    # walls that lean out: narrower at the foot
    k = 0.84
    out = lambda y: k + (1 - k) * (y - 0.3) / (h - 0.3)
    ring = lambda y, e=0.0, cut=0.34: [[sx * (w / 2 * out(y) - e - (cut if a else 0)), y, sz * (d / 2 * out(y) - e - (0 if a else cut))] for sx, sz, a in ((1, 1, 0), (1, 1, 1), (-1, 1, 1), (-1, 1, 0), (-1, -1, 0), (-1, -1, 1), (1, -1, 1), (1, -1, 0))]
    rs = [ring(0.3), ring(h)]
    inn = [ring(h, 0.2), ring(0.5, 0.2)]
    c.add("base", "steel", loft([rs[0], rs[1], inn[0]], cap1=False))
    g = loft(inn, cap0=False)
    c.add("base", "dark", Geo(g.v, [q[::-1] for q in g.f], g.t))
    # a heavy rim at the mouth and at the foot
    for y0, y1, e in ((h - 0.24, h, -0.07), (0.3, 0.5, -0.08)):
        r0, r1 = ring(y0, e), ring(y1, e)
        i0, i1 = ring(y0, 0.12), ring(y1, 0.12)
        c.add("base", "trim", loft([i0, r0, r1, i1], cap0=False, cap1=False), wear=dict(w=0.04, least=0.5, most=14))
    # panels let into the walls
    for x in (-1.32, 1.32):
        c.add("base", "plate", face([(x - 0.52, 0.62), (x + 0.52, 0.62), (x + 0.6, h - 0.34), (x - 0.6, h - 0.34)], 0, 0.07, 0.07).rot("x", 8.5, (0, 0.5, 0)).move(0, 0, d / 2 * out(0.5) + 0.0), wear=dict(w=0.03, least=0.4, most=6))
    for s in (1, -1):
        c.add("base", "plate", face([(-0.62, 0.62), (0.62, 0.62), (0.7, h - 0.34), (-0.7, h - 0.34)], 0, 0.07, 0.07).rot("x", 13, (0, 0.5, 0)).move(0, 0, w / 2 * out(0.5)).rot("y", 90 * s))
    # legs: blades bent out at the corners
    for s in (1, -1):
        for f in (1, -1):
            leg = join([horn([(0, 0.62, 0.0), (0, 0.3, 0.2), (0, 0.0, 0.3)], [0.42, 0.42, 0.16], 0.2, 0.3)])
            c.add("base", "trim", leg.rot("y", 45 if f > 0 else 135).scale(s, 1, 1).move(s * (w / 2 * k - 0.12), 0, f * (d / 2 * k - 0.12)))
    # the lid: a coffin's roof, cut corners, a ridge along it
    lr = lambda y, sx, sz, cut: [[a * (sx - (cut if q else 0)), y, b * (sz - (0 if q else cut))] for a, b, q in ((1, 1, 0), (1, 1, 1), (-1, 1, 1), (-1, 1, 0), (-1, -1, 0), (-1, -1, 1), (1, -1, 1), (1, -1, 0))]
    c.add("lid", "steel", loft([lr(h + 0.07, w / 2, d / 2, 0.34), lr(h + 0.26, w / 2, d / 2, 0.34), lr(h + 0.98, w / 2 - 0.78, 0.36, 0.16)], cap0=False))
    c.ink("lining", (92, 58, 132))
    c.add("lid", "lining", B(w - 0.36, 0.02, d - 0.36, 0, h + 0.06, 0, 0))
    c.add("lid", "trim", loft([lr(h + 0.02, w / 2 - 0.1, d / 2 - 0.1, 0.34), lr(h + 0.02, w / 2 + 0.07, d / 2 + 0.07, 0.36), lr(h + 0.24, w / 2 + 0.07, d / 2 + 0.07, 0.36), lr(h + 0.24, w / 2 - 0.1, d / 2 - 0.1, 0.34)], cap0=False, cap1=False), wear=dict(w=0.04, least=0.5, most=14))
    c.add("lid", "trim", B(w - 1.4, 0.2, 0.5, 0, h + 1.02, 0, 0.08), wear=dict(w=0.04, least=0.4, most=6))
    for s in (1, -1):
        for f in (1, -1):
            # the fins: up and out, like a crown's
            fin = horn([(s * (w / 2 - 0.62), h + 0.62, f * (d / 2 - 0.66)), (s * (w / 2 - 0.04), h + 0.62, f * (d / 2 - 0.12)), (s * (w / 2 + 0.3), h + 1.02, f * (d / 2 + 0.16)), (s * (w / 2 + 0.36), h + 1.5, f * (d / 2 + 0.2))], [0.5, 0.52, 0.34, 0.05], 0.18, 0.3)
            c.add("lid", "plate", fin, wear=dict(w=0.035, least=0.3, most=6))
    for x in (-1.1, 0, 1.1):
        g = face([(x - 0.4, 0), (x + 0.4, 0), (x + 0.3, 0.62), (x - 0.3, 0.62)], 0, 0.06, 0.06)
        c.add("lid", "plate", g.rot("x", -55).move(0, h + 0.33, d / 2 - 0.12))
    # the wheel and its bolts
    c.add("base", "trim", lathe([(0, 0.56), (0.08, 0.56), (0.14, 0.46), (0.14, 0.2)], 8).rot("x", 90).move(0, h - 0.62, d / 2 * 0.95 + 0.02), wear=dict(w=0.03, least=0.3, most=10))
    c.joint("lock", (0, h - 0.62, d / 2 + 0.2))
    wh = hoop(0.33, 0.1, 0.09, 10, axis="z") + join([B(0.6, 0.09, 0.07, rot=[("z", a)], ch=0.02) for a in (0, 60, 120)]) + lathe([(-0.05, 0.13), (0.08, 0.13), (0.13, 0.07)], 6).rot("x", 90)
    c.add("lock", "plate", wh.move(0, h - 0.62, d / 2 + 0.24))
    c.add("lock", "glow", gem(0.17, 0.2, 0.12, 6).move(0, h - 0.62, d / 2 + 0.37))
    c.move("lock", 0.0, 0.26, turn=(0, 0, 1, -210))
    for i, x in enumerate((-0.62, 0.0, 0.62)):
        j = "bolt%d" % (i + 1)
        c.joint(j, (x, h, d / 2 + 0.12))
        c.add(j, "trim", B(0.2, 0.62, 0.14, x, h + 0.02, d / 2 + 0.14, 0.04), wear=dict(w=0.03, least=0.3, most=4))
        c.add("base", "plate", B(0.36, 0.16, 0.22, x, h - 0.16, d / 2 + 0.11, 0.04))
        c.add("lid", "plate", B(0.36, 0.16, 0.22, x, h + 0.2, d / 2 + 0.11, 0.04))
        c.move(j, 0.04 + 0.05 * i, 0.16 + 0.05 * i, shift=(0, -0.42, 0))
    c.mark("glint", (0, h - 0.62, d / 2 + 0.5))
    heap(c, w * 0.86, d * 0.78, 1.0, 0.78, 9, gems=6, coins=14)
    # the plain version
    lean = 9.0
    c.pb("base", "steel", w - 0.62, h - 0.36, d - 0.42, 0, h / 2 + 0.12, 0)
    c.pb("base", "dark", w - 0.5, 0.04, d - 0.5, 0, h, 0)
    for x in (1.32,):
        c.pb("base", "plate", 1.24, 0.86, 0.14, x, h / 2 + 0.12, d / 2 - 0.16, rot=[("x", lean)], mirror=True)
    c.pb("base", "plate", 0.14, 0.86, 1.5, w / 2 - 0.26, h / 2 + 0.12, 0, rot=[("z", -lean - 3)], mirror=True)
    c.pb("base", "trim", w - 0.5, 0.2, d - 0.26, 0, 0.4, 0)
    c.pb("base", "trim", w + 0.14, 0.24, d - 0.5, 0, h - 0.12, 0)
    c.pb("base", "trim", w - 0.5, 0.24, d + 0.14, 0, h - 0.12, 0)
    for f in (1, -1):
        c.pw("base", "trim", 0.34, 0.66, 0.6, w / 2 - 0.32, 0.33, f * (d / 2 - 0.26), rot=[("x", 0), ("y", (225 if f > 0 else -45))], mirror=True)
        # (its cut corners, below and above the gap)
        c.pb("base", "trim", 0.56, 0.24, 0.3, w / 2 - 0.2, h - 0.12, f * (d / 2 - 0.2), rot=[("y", 45 * f)], mirror=True)
        c.pb("lid", "trim", 0.56, 0.22, 0.3, w / 2 - 0.2, h + 0.13, f * (d / 2 - 0.2), rot=[("y", 45 * f)], mirror=True)
        c.pb("lid", "plate", 0.18, 0.4, 0.9, w / 2 - 0.12, h + 0.72, f * (d / 2 - 0.2), rot=[("x", -14 * f), ("y", 45 * f)], mirror=True)
        c.pw("lid", "plate", 0.18, 0.44, 0.84, w / 2 + 0.26, h + 1.22, f * (d / 2 + 0.12), rot=[("x", 90), ("y", 45 if f > 0 else 135)], mirror=True)
    c.pb("lid", "trim", w + 0.14, 0.22, d - 0.5, 0, h + 0.13, 0)
    c.pb("lid", "trim", w - 0.5, 0.22, d + 0.14, 0, h + 0.13, 0)
    c.pb("lid", "steel", w - 1.6, 0.72, 0.72, 0, h + 0.6, 0)
    c.pw("lid", "steel", w - 1.6, 0.72, 1.04, 0, h + 0.6, (0.72 + 1.04) / 2, rot=[("y", 180)], tone=1.12)
    c.pw("lid", "steel", w - 1.6, 0.72, 1.04, 0, h + 0.6, -(0.72 + 1.04) / 2, tone=0.9)
    c.pw("lid", "steel", 0.72, 0.72, 0.8, (w - 1.6) / 2 + 0.4, h + 0.6, 0, rot=[("y", -90)], mirror=True)
    c.pb("lid", "lining", w - 0.5, 0.05, d - 0.5, 0, h + 0.02, 0)
    c.pb("lid", "plate", 0.66, 0.08, 0.7, 1.05, h + 0.62, d / 2 - 0.5, rot=[("x", 34.7)], mirror=True)
    c.pb("lid", "trim", w - 1.4, 0.2, 0.5, 0, h + 1.02, 0)
    c.pc("base", "trim", 0.16, 1.1, 0, h - 0.62, d / 2 + 0.06, "z")
    c.pc("lock", "plate", 0.1, 0.8, 0, h - 0.62, d / 2 + 0.2, "z")
    c.pb("lock", "trim", 0.86, 0.1, 0.12, 0, h - 0.62, d / 2 + 0.24, rot=[("z", 30)])
    c.pb("lock", "trim", 0.86, 0.1, 0.12, 0, h - 0.62, d / 2 + 0.24, rot=[("z", -60)])
    c.pb("lock", "glow", 0.18, 0.18, 0.14, 0, h - 0.62, d / 2 + 0.3, rot=[("z", 45)])
    for i, x in enumerate((-0.62, 0.0, 0.62)):
        c.pb("bolt%d" % (i + 1), "trim", 0.22, 0.62, 0.16, x, h + 0.02, d / 2 + 0.14)
    return c


@chest
def room5():
    """A: a reliquary, a small golden house: four turned columns, arches along its front, a steep roof with a crest"""
    c = Chest("room5", open=96, most=40, bw=4.6, bh=3.5, bd=2.9, by=0)
    c.ink("lacquer", (34, 52, 96)).ink("trim", (232, 186, 88), "metal", slot="trim").ink("gold", (255, 214, 120), "metal").ink("ivory", (232, 222, 200)).ink("dark", (20, 24, 44)).ink("glow", (255, 152, 64), "glow", slot="gem")
    w, d, h = 4.4, 2.6, 2.0
    _std(c, -d / 2 + 0.1, h)
    # a stepped foot
    c.add("base", "trim", B(w + 0.36, 0.2, d + 0.36, 0, 0.22, 0, 0.06) + B(w + 0.1, 0.16, d + 0.1, 0, 0.4, 0, 0.05), wear=dict(w=0.04, least=0.5, most=10), wear_to="gold")
    for s in (1, -1):
        for f in (1, -1):
            paw = lathe([(0, 0.24), (0.1, 0.27), (0.2, 0.2)], 6).move(0, 0, 0) + horn([(0, 0.18, 0.1), (0, 0.14, 0.3), (0, 0.0, 0.38)], [0.24, 0.2, 0.06], 0.3)
            c.add("base", "trim", paw.rot("y", 45 if f > 0 else 135).scale(s, 1, 1).move(s * (w / 2), 0, f * (d / 2)))
    c.add("base", "lacquer", walls(w - 0.24, d - 0.24, 0.44, h - 0.1, 0.2))
    inside(c, w - 0.68, d - 0.68, 0.5, h - 0.12, ink="dark")
    c.add("base", "trim", walls(w + 0.02, d + 0.02, h - 0.2, h, 0.34, 0.05), wear=dict(w=0.04, least=0.5, most=8), wear_to="gold")
    # arches along the front and at the ends: gold frames on dark ground, a figure's light in the middle one
    def arch(x, wd, y0, y1, z, on, ink_in="ivory"):
        n = 6
        o = [(x - wd / 2, y0)] + [(x + wd / 2 * -math.cos(math.pi * i / n), y1 - wd * 0.62 + wd * 0.62 * math.sin(math.pi * i / n) ** 0.8) for i in range(n + 1)] + [(x + wd / 2, y0)]
        return o
    for x, wd, ink in ((-1.32, 0.86, "ivory"), (0, 1.16, "glow"), (1.32, 0.86, "ivory")):
        o = arch(x, wd, 0.56, h - 0.28, 0, 0)
        i_ = arch(x, wd - 0.24, 0.56, h - 0.42, 0, 0)
        for a, b in zip(range(len(o) - 1), range(1, len(o))):
            q = [o[a], o[b], i_[b], i_[a]]
            if W.area2(q) == 0:
                continue
            c.add("base", "trim", loft([[[p[0], p[1], d / 2 - 0.13] for p in q], [[p[0], p[1], d / 2 + 0.06] for p in q]]), tone=1.08)
        c.add("base", "dark", face(i_, d / 2 - 0.12, 0.02, 0.02))
        if ink == "ivory":
            # (a standing figure in each: a robe and a head, no more)
            c.add("base", "ivory", lathe([(0.6, 0.2), (0.75, 0.17), (1.12, 0.1), (1.22, 0.16), (1.3, 0.05)], 6, sz=0.6).move(x, 0, d / 2 - 0.04) + ico(0.11, 0).move(x, 1.4, d / 2 - 0.02))
        else:
            c.add("base", "glow", gem(0.34, 0.66, 0.2, 6, 0.42).move(0, 1.12, d / 2 + 0.02))
            c.add("base", "gold", join([B(0.05, 0.24, 0.05, 0, 0.52, 0, 0.0, top=(0.3, 1)).rot("z", a).move(0, 1.12, d / 2 - 0.02) for a in (30, 60, 90, 120, 150, -30, -60, -90, -120, -150)]))
    # columns at the corners, a ball on each
    for s in (1, -1):
        for f in (1, -1):
            col = lathe([(0.46, 0.26), (0.58, 0.26), (0.64, 0.18), (h - 0.42, 0.15), (h - 0.34, 0.25), (h - 0.2, 0.27)], 8)
            c.add("base", "trim", col.move(s * (w / 2 - 0.1), 0, f * (d / 2 - 0.1)))
            c.add("lid", "gold", lathe([(h + 0.04, 0.25), (h + 0.2, 0.25), (h + 0.28, 0.12), (h + 0.36, 0.12), (h + 0.52, 0.22), (h + 0.7, 0.18), (h + 0.86, 0.04), (h + 1.12, 0.01)], 7).move(s * (w / 2 - 0.1), 0, f * (d / 2 - 0.1)))
    # the roof
    hw, top = d / 2 + 0.06, h + 1.6
    c.add("lid", "trim", walls(w - 0.3, d + 0.02, h + 0.02, h + 0.2, 0.34, 0.05) , wear=dict(w=0.04, least=0.5, most=6), wear_to="gold")
    prof = [(-hw + 0.1, h + 0.16), (hw - 0.1, h + 0.16), (0.12, top), (-0.12, top)]
    c.add("lid", "lacquer", ext(prof, -w / 2 + 0.32, w / 2 - 0.32, 0.0))
    c.ink("lining", (150, 48, 60))
    c.add("lid", "lining", B(w - 0.8, 0.02, d - 0.6, 0, h + 0.06, 0, 0))
    # ribs down both slopes, scales between them
    for x in (-w / 2 + 0.34, -0.72, 0.72, w / 2 - 0.34):
        for f in (1, -1):
            a, b = np.array([x, h + 0.16, f * (hw - 0.06)]), np.array([x, top, f * 0.12])
            m, L = (a + b) / 2, float(np.linalg.norm(b - a))
            an = math.degrees(math.atan2(-f * (b - a)[2], (b - a)[1]))
            c.add("lid", "trim", B(0.2, L + 0.1, 0.12, rot=[("x", -an * f)], ch=0.03).move(*m), wear=dict(w=0.03, least=0.5, most=4), wear_to="gold")
    for s in (1, -1):
        # the gables: a gold edge, a stone in the middle, a horn at the point
        gx = s * (w / 2 - 0.26)
        c.add("lid", "trim", ext([(-hw + 0.02, h + 0.2), (hw - 0.02, h + 0.2), (0.16, top + 0.06), (-0.16, top + 0.06)], gx - 0.08, gx + 0.08, 0.03))
        c.add("lid", "lacquer", ext([(-hw + 0.42, h + 0.32), (hw - 0.42, h + 0.32), (0.1, top - 0.34), (-0.1, top - 0.34)], gx + s * 0.02, gx + s * 0.12) if s > 0 else ext([(-hw + 0.42, h + 0.32), (hw - 0.42, h + 0.32), (0.1, top - 0.34), (-0.1, top - 0.34)], gx - 0.12, gx - 0.02))
        c.add("lid", "glow", gem(0.14, 0.4, 0.36, 6).move(gx + s * 0.12, h + 0.62, 0))
        c.add("lid", "gold", horn([(gx, top - 0.1, 0), (gx + s * 0.18, top + 0.24, 0), (gx + s * 0.5, top + 0.5, 0), (gx + s * 0.62, top + 0.86, 0)], [0.34, 0.28, 0.2, 0.03], 0.22))
    # the crest
    c.add("lid", "trim", B(w - 0.7, 0.16, 0.34, 0, top + 0.03, 0, 0.05))
    for i in range(7):
        x = -1.35 + 0.45 * i
        t = 0.62 if i == 3 else 0.34 if i % 2 else 0.24
        c.add("lid", "gold", gem(0.3 if i == 3 else 0.24, t, 0.1, 4, 0.35).move(x, top + 0.1 + t / 2, 0))
    # the hasp: a golden sun on the lid's edge
    c.joint("lock", (0, h + 0.16, d / 2 + 0.12))
    sun = join([B(0.1, 0.32, 0.08, 0, 0.3, 0, 0.0, top=(0.2, 1)).rot("z", 45 * i) for i in range(8)]) + lathe([(-0.06, 0.24), (0.04, 0.24), (0.1, 0.14)], 8).rot("x", 90)
    c.add("lock", "gold", sun.move(0, h - 0.02, d / 2 + 0.22) + B(0.2, 0.3, 0.1, 0, h + 0.1, d / 2 + 0.13, 0.03))
    c.add("lock", "glow", gem(0.2, 0.22, 0.14, 6).move(0, h - 0.02, d / 2 + 0.32))
    c.move("lock", 0.0, 0.14, turn=(0, 0, 1, 90))
    c.move("lock", 0.14, 0.28, turn=(1, 0, 0, -120), shift=(0, 0.05, 0.05))
    c.mark("glint", (0, 1.12, d / 2 + 0.3))
    heap(c, w - 0.8, d - 0.78, 1.2, 0.86, 11, gems=7, coins=14)
    # the plain version
    c.pb("base", "lacquer", w - 0.24, h - 0.5, d - 0.24, 0, h / 2 + 0.2, 0)
    c.pb("base", "dark", w - 0.68, 0.05, d - 0.68, 0, h, 0)
    c.pb("lid", "lining", w - 0.8, 0.04, d - 0.6, 0, h + 0.02, 0)
    c.pb("base", "trim", w + 0.36, 0.2, d + 0.36, 0, 0.22, 0)
    c.pb("base", "trim", w + 0.1, 0.16, d + 0.1, 0, 0.4, 0)
    c.pb("base", "trim", w + 0.02, 0.2, d + 0.02, 0, h - 0.1, 0)
    for f in (1, -1):
        c.pb("base", "trim", 0.44, 0.16, 0.44, w / 2 + 0.05, 0.08, f * (d / 2 + 0.05), rot=[("y", 45)], mirror=True)
        c.pc("base", "trim", h - 0.5, 0.36, w / 2 - 0.1, h / 2 + 0.16, f * (d / 2 - 0.1), "y", mirror=True)
        c.put("lid", "gold", "Ball", (0.46, 0.5, 0.46), (w / 2 - 0.1, h + 0.5, f * (d / 2 - 0.1)), mirror=True)
        c.pc("lid", "gold", 0.4, 0.13, w / 2 - 0.1, h + 0.86, f * (d / 2 - 0.1), "y", mirror=True)
    # (each arch: a gold round and its post, dark inside)
    for x, wd in ((1.32, 0.86), (0, 1.16)):
        m = x > 0
        c.pb("base", "trim", wd, h - 0.98, 0.16, x, 0.48 + (h - 0.98) / 2, d / 2 - 0.05, mirror=m)
        c.pc("base", "trim", 0.16, wd, x, h - 0.28 - wd / 2, d / 2 - 0.05, "z", mirror=m)
        c.pb("base", "dark", wd - 0.24, h - 1.02, 0.18, x, 0.5 + (h - 1.02) / 2, d / 2 - 0.04, mirror=m)
        c.pc("base", "dark", 0.18, wd - 0.24, x, h - 0.28 - wd / 2, d / 2 - 0.04, "z", mirror=m)
    c.pc("base", "ivory", 0.62, 0.26, 1.32, 0.88, d / 2 - 0.02, "y", mirror=True)
    c.put("base", "ivory", "Ball", (0.24, 0.24, 0.24), (1.32, 1.34, d / 2 - 0.01), mirror=True)
    c.pb("base", "glow", 0.36, 0.36, 0.14, 0, 1.12, d / 2 + 0.05, rot=[("z", 45)])
    # (the roof: two wedges back to back)
    H_ = 1.5
    W_ = w - 0.64
    c.pb("lid", "trim", w - 0.3, 0.2, d + 0.04, 0, h + 0.12, 0)
    c.pw("lid", "lacquer", W_, H_, hw - 0.1, 0, h + 0.2 + H_ / 2, (hw - 0.1) / 2, rot=[("y", 180)], tone=1.14)
    c.pw("lid", "lacquer", W_, H_, hw - 0.1, 0, h + 0.2 + H_ / 2, -(hw - 0.1) / 2, tone=0.92)
    c.pw("lid", "trim", 0.16, H_ + 0.08, hw, w / 2 - 0.26, h + 0.2 + H_ / 2, hw / 2, rot=[("y", 180)], mirror=True)
    c.pw("lid", "trim", 0.16, H_ + 0.08, hw, w / 2 - 0.26, h + 0.2 + H_ / 2, -hw / 2, mirror=True)
    an = math.degrees(math.atan2(hw - 0.1, H_))
    c.pb("lid", "trim", 0.18, math.hypot(H_, hw - 0.1), 0.12, 0.72, h + 0.22 + H_ / 2, (hw - 0.1) / 2 + 0.02, rot=[("x", -an)], mirror=True)
    c.pb("lid", "trim", w - 0.6, 0.16, 0.36, 0, h + 0.22 + H_, 0)
    c.pb("lid", "gold", 0.24, 0.24, 0.1, 0.9, h + 0.4 + H_, 0, rot=[("z", 45)], mirror=True)
    c.spike("lid", "gold", (0, h + 0.26 + H_, 0), 0.34, 0.66, 0.12)
    c.pb("lid", "gold", 0.24, 0.6, 0.2, w / 2 - 0.12, h + H_ + 0.46, 0, rot=[("z", -26)], mirror=True)
    c.pw("lid", "gold", 0.18, 0.5, 0.24, w / 2 + 0.14, h + H_ + 0.9, 0, rot=[("y", -90), ("z", -30)], mirror=True)
    c.pb("lid", "glow", 0.12, 0.28, 0.28, w / 2 - 0.2, h + 0.66, 0, rot=[("x", 45)], mirror=True)
    c.pb("lock", "gold", 0.46, 0.46, 0.12, 0, h - 0.02, d / 2 + 0.22)
    c.pb("lock", "gold", 0.46, 0.46, 0.12, 0, h - 0.02, d / 2 + 0.23, rot=[("z", 45)], tone=0.92)
    c.pc("lock", "glow", 0.12, 0.24, 0, h - 0.02, d / 2 + 0.28, "z")
    return c


@chest
def room6():
    """S: what a king was buried with: a chest that flares like a tomb, a crown standing on its lid, wings folded
    round it, and a sword through the lock"""
    c = Chest("room6", open=98, most=46, bw=4.8, bh=3.0, bd=3.1, by=0)
    c.ink("stone", (58, 32, 48)).ink("trim", (244, 204, 112), "metal", slot="trim").ink("gold", (255, 226, 150), "metal").ink("white", (240, 236, 228)).ink("steel", (206, 216, 232), "metal").ink("dark", (34, 14, 24)).ink("glow", (255, 72, 84), "glow", slot="gem")
    w, d, h = 4.6, 2.9, 2.1
    _std(c, -d / 2 + 0.02, h)
    oct_ = lambda y, k, cut=0.42: [[a * (w / 2 * k - (cut if q else 0)), y, b * (d / 2 * k - (0 if q else cut))] for a, b, q in ((1, 1, 0), (1, 1, 1), (-1, 1, 1), (-1, 1, 0), (-1, -1, 0), (-1, -1, 1), (1, -1, 1), (1, -1, 0))]
    gold = dict(w=0.045, least=0.5, most=12)
    c.add("base", "trim", loft([oct_(0, 1.0), oct_(0.18, 1.0), oct_(0.26, 0.94)]) + loft([oct_(0.26, 0.86), oct_(0.42, 0.86), oct_(0.5, 0.78)]), wear=gold, wear_to="gold")
    c.add("base", "stone", loft([oct_(0.46, 0.76), oct_(0.9, 0.78), oct_(1.5, 0.88), oct_(h - 0.1, 1.0), oct_(h - 0.1, 0.84)], cap1=False))
    g = loft([oct_(h - 0.06, 0.86), oct_(0.7, 0.72)], cap0=False)
    c.add("base", "dark", Geo(g.v, [q[::-1] for q in g.f], g.t))
    c.add("base", "trim", loft([oct_(h - 0.26, 0.96), oct_(h - 0.2, 1.05), oct_(h, 1.05), oct_(h, 0.86)], cap0=False, cap1=False), wear=gold, wear_to="gold")
    # ribs up the corners and flames of gold between them
    for s in (1, -1):
        for f in (1, -1):
            c.add("base", "trim", horn([(s * w * 0.35, 0.46, f * d * 0.33), (s * w * 0.36, 0.9, f * d * 0.35), (s * w * 0.41, 1.5, f * d * 0.4), (s * w * 0.475, h - 0.14, f * d * 0.46)], [0.22, 0.24, 0.26, 0.34], 0.16, 0.4))
    for x, t in ((-1.02, 0.86), (1.02, 0.86)):
        o = [(x, 0.62), (x + 0.3, 1.0), (x + 0.2, 1.3), (x + 0.3, 1.5), (x, 0.7 + t), (x - 0.3, 1.5), (x - 0.2, 1.3), (x - 0.3, 1.0)]
        c.add("base", "trim", face(o, 0, 0.07, 0.05).rot("x", 12, (0, 0.6, 0)).move(0, 0, d / 2 * 0.8), wear=dict(w=0.03, least=0.2, most=6), wear_to="gold")
        c.add("base", "glow", gem(0.17, 0.26, 0.12, 6).move(x, 1.14, d / 2 * 0.8 + 0.2))
    # the lid: a low dome, cut like a stone
    c.add("lid", "stone", loft([oct_(h + 0.07, 0.98), oct_(h + 0.3, 1.0), oct_(h + 0.62, 0.8), oct_(h + 0.86, 0.5, 0.26)], cap0=False))
    c.ink("lining", (158, 34, 54))
    c.add("lid", "lining", loft([oct_(h + 0.05, 0.93), oct_(h + 0.06, 0.93)]))
    c.add("lid", "trim", loft([oct_(h + 0.02, 0.9), oct_(h + 0.02, 1.05), oct_(h + 0.2, 1.05), oct_(h + 0.26, 0.96)], cap0=False, cap1=False), wear=gold, wear_to="gold")
    # the crown on it
    n = 14
    cy = h + 0.8
    R, r2 = 1.22, 0.8
    ring = [[R * math.cos(2 * math.pi * i / n), r2 * math.sin(2 * math.pi * i / n)] for i in range(n)]
    c.add("lid", "trim", loft([[[p[0] * k, cy + y, p[1] * k] for p in ring] for y, k in ((0.0, 0.96), (0.0, 1.04), (0.12, 1.06), (0.3, 1.02), (0.36, 1.06), (0.42, 1.06), (0.42, 0.94), (0.0, 0.92))], cap0=False, cap1=False))
    for i in range(n):
        a = 2 * math.pi * (i + 0.5) / n
        big = i % 2 == 0
        x, z = R * 1.03 * math.cos(a), r2 * 1.03 * math.sin(a)
        L = 0.92 if big else 0.46
        o = np.array([math.cos(a), 0, math.sin(a)])
        sp = horn([(0, 0, 0), (0, L * 0.4, 0.02), (0, L * 0.8, 0.09), (0, L, 0.15)], [0.36 if big else 0.26, 0.3 if big else 0.2, 0.14, 0.02], 0.1).rot("y", 90)
        # (its broad side to the outside)
        sp = Geo([[p[2], p[1], p[0]] for p in sp.v], [q[::-1] for q in sp.f], sp.t).rot("y", math.degrees(math.atan2(o[0], o[2])))
        c.add("lid", "gold" if big else "trim", sp.move(x, cy + 0.38, z))
        if big:
            c.add("lid", "glow" if i % 4 == 0 else "white", ico(0.1, 0).move(x + o[0] * 0.17, cy + 0.38 + L + 0.06, z + o[2] * 0.17))
    c.add("lid", "glow", gem(0.9, 1.0, 0.62, 6, 0.4).move(0, cy + 0.34, 0))
    for i in range(0, n, 1):
        a = 2 * math.pi * i / n
        if math.sin(a) > -0.2:
            c.add("lid", "white" if i % 2 else "glow", gem(0.14, 0.16, 0.12, 6).move(R * 1.07 * math.cos(a), cy + 0.2, r2 * 1.07 * math.sin(a)))
    # wings from the front corners back along the sides
    for s in (1, -1):
        j = "wingR" if s > 0 else "wingL"
        c.joint(j, (s * w * 0.47, h - 0.1, d * 0.34))
        for i, (L, up, t) in enumerate(((2.9, 0.9, 1.1), (2.5, 0.5, 1.0), (2.05, 0.14, 0.92), (1.5, -0.2, 0.84))):
            x0 = s * (w * 0.5 + 0.06 + 0.02 * i)
            y0, z0 = h - 0.05 - 0.22 * i, d * 0.42
            c.add(j, "white", horn([(x0, y0 - 0.1, z0), (x0 + s * 0.16, y0 + up * 0.3 + 0.05, z0 - L * 0.34), (x0 + s * 0.22, y0 + up * 0.75, z0 - L * 0.7), (x0 + s * 0.16, y0 + up * 1.25 + 0.1, z0 - L)], [0.26, 0.52, 0.44, 0.06], 0.12), tone=t)
        c.add(j, "gold", horn([(s * w * 0.36, h - 0.5, d * 0.5), (s * (w * 0.5 + 0.12), h - 0.22, d * 0.46), (s * (w * 0.5 + 0.22), h + 0.16, d * 0.2), (s * (w * 0.5 + 0.2), h + 0.4, -d * 0.04)], [0.2, 0.34, 0.26, 0.05], 0.2))
        c.move(j, 0.12, 0.5, turn=(0, 1, 0, -40 * s))
        c.move(j, 0.3, 0.8, turn=(0, 0, 1, 14 * s))
    # the sword through the lock
    c.joint("lock", (0, h, d / 2 + 0.2))
    z = d / 2 + 0.2
    blade = loft([[[-0.17, y, z], [0, y, z + 0.07], [0.17, y, z], [0, y, z - 0.07]] for y in (0.5, h + 0.5)] )
    tipb = loft([[[-0.17, 0.5, z], [0, 0.5, z + 0.07], [0.17, 0.5, z], [0, 0.5, z - 0.07]], [[-0.01, 0.16, z], [0, 0.16, z + 0.01], [0.01, 0.16, z], [0, 0.16, z - 0.01]]])
    c.add("lock", "steel", blade + tipb)
    c.add("lock", "gold", both(horn([(0.0, h + 0.5, z), (0.4, h + 0.5, z), (0.62, h + 0.66, z)], [0.22, 0.18, 0.04], 0.16)) + lathe([(h + 0.56, 0.08), (h + 1.06, 0.08)], 6).move(0, 0, z) + lathe([(h + 1.04, 0.06), (h + 1.12, 0.15), (h + 1.24, 0.15), (h + 1.34, 0.04)], 6).move(0, 0, z))
    c.add("lock", "glow", gem(0.2, 0.24, 0.24, 6).move(0, h + 0.52, z + 0.05))
    c.add("base", "trim", B(0.7, 0.3, 0.24, 0, h - 0.14, d / 2 + 0.16, 0.06) + B(0.56, 0.22, 0.24, 0, 0.9, d / 2 * 0.8 + 0.24, 0.05))
    c.add("lid", "trim", B(0.7, 0.24, 0.24, 0, h + 0.16, d / 2 + 0.16, 0.06))
    c.move("lock", 0.0, 0.1, turn=(0, 1, 0, 20))
    c.move("lock", 0.06, 0.34, shift=(0, 2.3, 0.2), gone=True)
    c.mark("glint", (0, h + 0.55, z + 0.25))
    heap(c, w * 0.76, d * 0.72, 1.2, 0.96, 13, gems=9, coins=14)
    # the plain version
    c.pb("base", "trim", w, 0.22, d - 0.5, 0, 0.11, 0)
    c.pb("base", "trim", w - 0.5, 0.22, d, 0, 0.11, 0)
    c.pb("base", "trim", w * 0.84, 0.2, d * 0.84, 0, 0.36, 0)
    c.pb("base", "stone", w * 0.78, h - 0.6, d * 0.78, 0, h / 2 + 0.16, 0)
    c.pb("base", "dark", w * 0.82, 0.04, d * 0.78, 0, h + 0.005, 0)
    c.pb("lid", "lining", w * 0.84, 0.05, d * 0.8, 0, h + 0.03, 0)
    # (the walls lean out)
    c.pb("base", "stone", w * 0.7, 1.5, 0.24, 0, 1.24, d * 0.4 + 0.02, rot=[("x", 10)], tone=1.1)
    c.pb("base", "stone", w * 0.7, 1.5, 0.24, 0, 1.24, -d * 0.4 - 0.02, rot=[("x", -10)], tone=0.9)
    c.pb("base", "stone", 0.24, 1.5, d * 0.7, w * 0.42, 1.24, 0, rot=[("z", -12)], mirror=True)
    c.pb("base", "trim", w + 0.2, 0.24, d - 0.5, 0, h - 0.12, 0)
    c.pb("base", "trim", w - 0.5, 0.24, d + 0.16, 0, h - 0.12, 0)
    for f in (1, -1):
        c.pb("base", "trim", 0.32, 1.6, 0.2, w * 0.41, 1.2, f * d * 0.39, rot=[("x", 10 * f), ("z", -8), ("y", 0)], mirror=True)
        c.pb("lid", "trim", 0.66, 0.22, 0.36, w / 2 - 0.22, h + 0.13, f * (d / 2 - 0.22), rot=[("y", 45 * f)], mirror=True)
    c.pb("base", "trim", 0.44, 0.8, 0.1, 1.02, 1.2, d * 0.4 + 0.16, rot=[("x", 10)], mirror=True)
    c.pb("base", "glow", 0.18, 0.18, 0.1, 1.02, 1.2, d * 0.4 + 0.22, rot=[("z", 45), ("x", 10)], mirror=True)
    c.pb("lid", "trim", w + 0.2, 0.2, d - 0.6, 0, h + 0.13, 0)
    c.pb("lid", "trim", w - 0.6, 0.2, d + 0.16, 0, h + 0.13, 0)
    c.pb("lid", "stone", w - 0.3, 0.3, d - 0.3, 0, h + 0.36, 0)
    c.pb("lid", "stone", w * 0.74, 0.3, d * 0.7, 0, h + 0.62, 0, tone=1.12)
    # (the crown: a low rod for its hoop, points round it)
    c.pc("lid", "trim", 0.36, 2.2, 0, h + 0.94, 0, "y")
    c.pc("lid", "dark", 0.38, 1.9, 0, h + 0.94, 0, "y")
    for i in range(8):
        a = 2 * math.pi * i / 8
        L = 0.95 if i % 2 == 0 else 0.55
        c.spike("lid", "gold", (1.02 * math.sin(a), h + 1.08, 1.02 * math.cos(a)), 0.42, L, 0.14, rot=[("x", 7), ("y", math.degrees(a))])
        if i % 2 == 0:
            c.put("lid", "glow", "Ball", (0.2, 0.2, 0.2), (1.14 * math.sin(a), h + 1.12 + L, 1.14 * math.cos(a)))
    c.pb("lid", "glow", 0.6, 0.6, 0.6, 0, h + 1.2, 0, rot=[("x", 45), ("z", 35)])
    for i, (L, a, t) in enumerate(((2.4, 34, 1.1), (2.1, 22, 1.0), (1.7, 10, 0.92))):
        c.pw("wingR", "white", 0.12, 0.46, L, w * 0.5 + 0.2 + 0.03 * i, h + 0.1 - 0.26 * i + 0.5 * L * math.sin(math.radians(a)), d * 0.42 - 0.5 * L * math.cos(math.radians(a)), rot=[("x", a)], tone=t, mirror="wingL")
    c.pb("wingR", "gold", 0.24, 0.5, 0.56, w * 0.5 + 0.1, h - 0.24, d * 0.42, rot=[("x", 40)], mirror="wingL")
    c.pb("lock", "steel", 0.3, h - 0.0, 0.1, 0, h / 2 + 0.5, z)
    c.spike("lock", "steel", (0, 0.5, z), 0.3, 0.36, 0.1, rot=[("z", 180)])
    c.pb("lock", "gold", 1.2, 0.18, 0.18, 0, h + 0.55, z)
    c.pb("lock", "gold", 0.16, 0.66, 0.16, 0, h + 0.92, z)
    c.pb("lock", "glow", 0.2, 0.2, 0.22, 0, h + 0.55, z + 0.02, rot=[("z", 45)])
    c.pb("base", "trim", 0.7, 0.3, 0.26, 0, h - 0.14, d / 2 + 0.14)
    return c


@chest
def boss():
    """the boss's hoard: a great chest on two steps of stone, a horned skull for its lock, chains crossed over it"""
    c = Chest("boss", open=102, most=64, bw=6.2, bh=4.4, bd=4.0, by=0.7)
    c.ink("stone", (112, 112, 122)).ink("wood", (112, 44, 38)).ink("trim", (226, 172, 70), "metal", slot="trim").ink("gold", (255, 214, 110), "metal").ink("iron", (66, 70, 82), "metal").ink("bone", (226, 214, 186)).ink("dark", (40, 20, 22)).ink("glow", (255, 206, 90), "glow", slot="gem")
    w, d, y0, h = 6.0, 3.7, 0.7, 3.3
    _std(c, -d / 2 + 0.02, h)
    rng = random.Random(8)
    # two steps, their edges knocked about, a carved line round the upper one
    def step(sx, sz, y, t, cut, n):
        out = []
        for i in range(n):
            pass
        g = loft([[[a * (sx / 2 - (q and cut)), yy, b * (sz / 2 - ((not q) and cut))] for a, b, q in ((1, 1, 0), (1, 1, 1), (-1, 1, 1), (-1, 1, 0), (-1, -1, 0), (-1, -1, 1), (1, -1, 1), (1, -1, 0))] for yy, sx, sz in ((y, sx, sz), (y + t - 0.08, sx, sz), (y + t, sx - 0.16, sz - 0.16))])
        return g
    c.add("base", "stone", step(8.2, 5.6, 0, 0.36, 0.5, 8), tone=0.86)
    c.add("base", "stone", step(7.0, 4.6, 0.36, 0.34, 0.36, 8))
    c.add("base", "trim", both(B(2.3, 0.1, 0.05, 1.85, 0.53, 2.31, 0.01)) + B(0.34, 0.34, 0.06, 0, 0.53, 2.31, 0.02, rot=[("z", 45)]))
    for x, z, s in ((-3.6, 2.2, 0.5), (3.75, 1.7, 0.4), (3.3, 2.5, 0.28), (-3.95, 1.3, 0.3)):
        c.add("base", "stone", B(s, s * 0.6, s * 0.8, x, 0.36 + s * 0.24, z, 0.06, rot=[("y", rng.uniform(0, 80)), ("z", rng.uniform(-14, 14))]), tone=0.94)
    # the box: boards that lean out, iron over them
    for i, (y, s) in enumerate(planks(4, y0 + 0.24, h - 0.04, 0.035)):
        k = 0.1 * (i - 3)
        for f in (1, -1):
            c.add("base", "wood", B(w - 0.4 + 2 * k, s, 0.26, 0, y, f * (d / 2 - 0.2 + k), 0.045), tone=[0.86, 1.02, 0.92, 1.0][(i + (f > 0)) % 4])
        c.add("base", "wood", both(B(0.26, s, d - 0.7 + 2 * k, w / 2 - 0.24 + k, y, 0, 0.045)), tone=[1.0, 0.88, 1.02, 0.92][i])
    inside(c, w - 1.2, d - 1.0, y0 + 0.4, h - 0.04)
    iron = dict(w=0.05, least=0.5, most=16)
    c.add("base", "trim", walls(w + 0.1, d + 0.08, h - 0.3, h, 0.4, 0.07), wear=iron, wear_to="gold")
    c.add("base", "trim", walls(w - 0.42, d - 0.42, y0 + 0.02, y0 + 0.36, 0.4, 0.07), wear=iron, wear_to="gold")
    lean = lambda g, s, f: g
    for x in (-1.75, 1.75):
        for f in (1, -1):
            g = B(0.5, h - y0 - 0.4, 0.14, x, (h + y0) / 2, f * (d / 2 - 0.08), 0.04, rot=None).rot("x", 6.6 * f, (0, (h + y0) / 2, f * (d / 2 - 0.08)))
            c.add("base", "iron", g, wear=dict(w=0.045, least=0.5, most=4))
            if f > 0:
                for y in (1.25, 1.95, 2.6):
                    c.add("base", "gold", rivet((x, y, d / 2 - 0.26 + (y - y0) * 0.115 + 0.12), r=0.13, h=0.09))
    for s in (1, -1):
        for f in (1, -1):
            c.add("base", "iron", horn([(s * (w / 2 - 0.46), y0 + 0.2, f * (d / 2 - 0.44)), (s * (w / 2 - 0.26), (y0 + h) / 2, f * (d / 2 - 0.24)), (s * (w / 2 - 0.06), h - 0.16, f * (d / 2 - 0.06))], [0.6, 0.56, 0.62], 0.5, 0.45))
    # the lid: a great round of staves under iron and gold
    r, ry = d / 2 - 0.02, 1.62
    n = 7
    for i in range(n):
        a0, a1 = 180 * i / n + 1.0, 180 * (i + 1) / n - 1.0
        c.add("lid", "wood", shell(arc(0, h + 0.08, r, ry, a0, a1, 2), arc(0, h + 0.08, r - 0.24, ry - 0.24, a0, a1, 2), -w / 2 + 0.2, w / 2 - 0.2), tone=[0.86, 1.04, 0.94, 1.0, 0.9, 1.02, 0.86][i])
    c.ink("lining", (150, 34, 40))
    c.add("lid", "lining", shell(arc(0, h + 0.08, r - 0.24, ry - 0.26, 2, 178, 8), arc(0, h + 0.08, r - 0.3, ry - 0.32, 2, 178, 8), -w / 2 + 0.3, w / 2 - 0.3))
    half = [(r - 0.02, h + 0.04)] + arc(0, h + 0.08, r - 0.02, ry - 0.02, 5, 175, 9) + [(-r + 0.02, h + 0.04)]
    c.add("lid", "wood", both(ext(half, w / 2 - 0.4, w / 2 - 0.12, 0.03)), tone=0.82)
    for x, ink, bw in ((-w / 2 + 0.24, "trim", 0.6), (w / 2 - 0.24, "trim", 0.6), (-1.75, "iron", 0.5), (1.75, "iron", 0.5)):
        c.add("lid", ink, strip([(r + 0.03, h + 0.04)] + arc(0, h + 0.08, r, ry, 7, 173, 10) + [(-r - 0.03, h + 0.04)], bw, 0.15, x), wear=dict(w=0.05, least=0.3, most=26), wear_to="gold" if ink == "trim" else None)
        for a in (40, 66, 90, 114, 140):
            q = math.radians(a)
            c.add("lid", "gold", rivet((x, h + 0.08 + (ry + 0.14) * math.sin(q), (r + 0.14) * math.cos(q)), (0, math.sin(q), math.cos(q)), 0.12, 0.09))
    c.add("lid", "trim", B(w + 0.12, 0.24, 0.22, 0, h + 0.16, d / 2 - 0.02, 0.06) + B(w - 0.1, 0.24, 0.2, 0, h + 0.16, -d / 2 + 0.06, 0.06), wear=iron, wear_to="gold")
    # a ridge of blunt spikes along the top
    for i in range(5):
        x = -1.2 + 0.6 * i
        c.add("lid", "trim", horn([(x, h + ry, 0.0), (x, h + ry + 0.28, -0.06), (x, h + ry + (0.66 if i == 2 else 0.5), -0.24)], [0.5, 0.36, 0.04], 0.3))
    # the skull, on the lid's front, and its horns
    sk = lambda pts: [(p[0], p[1] + h + 0.36) for p in pts]
    z = d / 2 + 0.05
    crown = loft([[[x * k, y + h + 0.36, zz] for x, y in ((-0.62, 0.0), (-0.84, 0.42), (-0.7, 0.9), (-0.3, 1.14), (0.3, 1.14), (0.7, 0.9), (0.84, 0.42), (0.62, 0.0))] for k, zz in ((1.0, z - 0.5), (1.0, z + 0.12), (0.72, z + 0.42))])
    c.add("lid", "bone", crown, wear=dict(w=0.04, least=0.3, most=14))
    snout = loft([[[x * k, y + dy + h + 0.36, zz] for x, y in ((-0.44, -0.34), (-0.5, 0.1), (-0.26, 0.5), (0.26, 0.5), (0.5, 0.1), (0.44, -0.34))] for k, dy, zz in ((1.0, 0.0, z), (0.92, -0.04, z + 0.5), (0.62, -0.16, z + 0.86))])
    c.add("lid", "bone", snout, tone=1.05)
    for s in (1, -1):
        # brows, sockets, teeth, cheek
        c.add("lid", "dark", gem(0.42, 0.36, 0.2, 6).rot("z", 22 * s).move(s * 0.46, h + 0.86, z + 0.38))
        c.add("lid", "glow", gem(0.17, 0.15, 0.12, 6).move(s * 0.46, h + 0.84, z + 0.48))
        c.add("lid", "bone", horn([(s * 0.12, h + 0.96, z + 0.5), (s * 0.5, h + 1.1, z + 0.46), (s * 0.86, h + 1.12, z + 0.2)], [0.18, 0.24, 0.16], 0.22), tone=1.08)
        c.add("lid", "dark", gem(0.13, 0.2, 0.1, 4).move(s * 0.13, h + 0.5, z + 0.82))
        for i, zz in enumerate((0.78, 0.6, 0.42)):
            c.add("lid", "bone", horn([(s * (0.24 + 0.08 * i), h + 0.12, z + zz), (s * (0.24 + 0.08 * i), h - 0.08, z + zz + 0.02), (s * (0.23 + 0.08 * i), h - (0.3 if i == 0 else 0.2), z + zz)], [0.16, 0.12, 0.02], 0.12))
        # the horns: out, up, and in again at the points
        P = [(s * 0.62, h + 1.2, z + 0.04), (s * 1.2, h + 1.36, z + 0.1), (s * 1.95, h + 1.42, z + 0.02), (s * 2.6, h + 1.74, z - 0.12), (s * 2.9, h + 2.3, z - 0.2), (s * 2.76, h + 2.92, z - 0.12), (s * 2.42, h + 3.3, z + 0.0)]
        c.add("lid", "bone", tube(P, [0.34, 0.33, 0.29, 0.24, 0.18, 0.1, 0.015], 7), tone=0.92)
        for k in (1, 2):
            a, b = np.array(P[k], float), np.array(P[k + 1], float)
            m, dv = a * 0.7 + b * 0.3, (b - a) / np.linalg.norm(b - a)
            c.add("lid", "gold", hoop([0, 0.34, 0.3][k], 0.17, 0.09, 8, axis="x").rot("z", math.degrees(math.atan2(dv[1], dv[0]))).move(*m))
    # the jaw is the hasp: it holds the staple till the lock gives
    c.joint("lock", (0, h + 0.12, z + 0.1))
    jaw = both(horn([(0.5, h + 0.24, z + 0.1), (0.46, h - 0.12, z + 0.36), (0.26, h - 0.34, z + 0.82)], [0.26, 0.26, 0.2], 0.2)) + B(0.62, 0.2, 0.26, 0, h - 0.34, z + 0.82, 0.05)
    c.add("lock", "bone", jaw, tone=0.96)
    c.add("lock", "bone", both(join([horn([(0.2 - 0.1 * i, h - 0.28, z + 0.86), (0.2 - 0.1 * i, h - 0.1, z + 0.88), (0.2 - 0.1 * i, h + (0.06 if i == 0 else -0.02), z + 0.86)], [0.13, 0.1, 0.02], 0.1) for i in range(2)])))
    c.add("base", "gold", hoop(0.26, 0.13, 0.12, 8, axis="x").move(0, h - 0.28, z + 0.36) + B(0.8, 0.5, 0.14, 0, h - 0.3, z + 0.04, 0.05))
    c.move("lock", 0.0, 0.16, turn=(1, 0, 0, 52))
    # chains, crossed over the front from the lid's corners to the steps
    for s in (1, -1):
        j = "chainR" if s > 0 else "chainL"
        c.joint(j, (s * 2.9, 0.9, d / 2 + 0.3))
        P = [(s * 2.62, h + 0.5, d / 2 + 0.0), (s * 2.5, h - 0.06, d / 2 + 0.26), (s * 1.5, 2.36, d / 2 + 0.3), (s * 0.4, 1.66, d / 2 + 0.24), (s * -0.1 - s * 0.5, 1.2, d / 2 + 0.2), (s * -1.8, 0.78, d / 2 + 0.36)]
        c.add(j, "iron", W.chain(P, 0.5, 0.075, 3, 6), tone=1.25)
        c.move(j, 0.05, 0.3, turn=(0, 0, 1, -8 * s), shift=(s * 0.5, -1.5, 0.5), gone=True)
    # (gold that ran over: it lies on the steps)
    for i in range(13):
        a = rng.uniform(-3.2, 3.2)
        up = rng.random() < 0.55
        c.add("base", "gold", coin(0.2, 0.06, 8).rot("x", rng.uniform(-12, 12)).move(a, 0.76 if up else 0.4, (2.12 if up else 2.52) + rng.uniform(-0.12, 0.12)), tone=rng.uniform(0.95, 1.2))
    c.mark("glint", (0, h + 0.84, z + 0.7))
    heap(c, w - 1.14, d - 0.94, h - 1.25, 1.15, 17, gems=10, coins=24)
    # the plain version
    c.pb("base", "stone", 8.2, 0.36, 4.6, 0, 0.18, 0, tone=0.86)
    c.pb("base", "stone", 7.2, 0.36, 5.6, 0, 0.18, 0, tone=0.86)
    c.pb("base", "stone", 7.0, 0.34, 4.6, 0, 0.53, 0)
    c.pb("base", "trim", 2.3, 0.12, 0.08, 1.85, 0.53, 2.3, mirror=True)
    c.pb("base", "wood", w - 0.8, h - y0 - 0.2, d - 0.8, 0, (h + y0) / 2, 0, tone=0.9)
    c.pb("base", "wood", w - 0.6, h - y0 - 0.3, 0.3, 0, (h + y0) / 2, d / 2 - 0.26, rot=[("x", 6.6)])
    c.pb("base", "wood", w - 0.6, h - y0 - 0.3, 0.3, 0, (h + y0) / 2, -d / 2 + 0.26, rot=[("x", -6.6)], tone=0.9)
    c.pb("base", "wood", 0.3, h - y0 - 0.3, d - 0.6, w / 2 - 0.32, (h + y0) / 2, 0, rot=[("z", -5)], mirror=True)
    for y in (1.42, 2.02, 2.62):
        c.pb("base", "dark", w - 0.7, 0.05, 0.06, 0, y, d / 2 - 0.36 + (y - y0) * 0.115 + 0.2)
    c.pb("base", "dark", w - 0.9, 0.05, d - 0.8, 0, h, 0)
    c.pb("base", "trim", w + 0.1, 0.3, d + 0.08, 0, h - 0.15, 0)
    c.pb("base", "trim", w - 0.42, 0.34, d - 0.42, 0, y0 + 0.18, 0)
    for f in (1, -1):
        c.pb("base", "iron", 0.5, h - y0 - 0.4, 0.2, 1.75, (h + y0) / 2, f * (d / 2 - 0.12), rot=[("x", 6.6 * f)], mirror=True)
        c.pb("base", "iron", 0.5, h - y0 - 0.2, 0.5, w / 2 - 0.26, (h + y0) / 2, f * (d / 2 - 0.26), rot=[("x", 5 * f), ("z", -5)], mirror=True)
    c.staves("lid", "wood", h + 0.06, r, ry, 0, w - 0.5, 0.24, tones=(1.0, 0.9, 1.05, 0.94, 0.86))
    c.staves("lid", "lining", h + 0.06, r - 0.22, ry - 0.22, 0, w - 0.6, 0.06, n=5, tones=(0.7, 0.85, 1.0, 1.0, 1.05))
    c.halfends("lid", "wood", h + 0.06, r - 0.04, ry - 0.04, w / 2 - 0.34, 0.24, tone=0.84)
    c.staves("lid", "trim", h + 0.06, r + 0.13, ry + 0.13, w / 2 - 0.24, 0.6, 0.2, tones=(1.08, 1.0, 1.0, 0.94, 0.9), mirror=True)
    c.staves("lid", "iron", h + 0.06, r + 0.11, ry + 0.11, 1.75, 0.5, 0.18, tones=(1.08, 1.0, 1.0, 0.94, 0.9), mirror=True)
    c.pb("lid", "trim", w + 0.12, 0.24, 0.24, 0, h + 0.16, d / 2)
    c.pb("lid", "trim", w - 0.1, 0.24, 0.2, 0, h + 0.16, -d / 2 + 0.06)
    D = 2 * ry
    c.pw("lid", "trim", 0.3, 0.6, 0.5, 0, h + D / 2 + 0.24, -0.1, rot=[("y", 180)])
    c.pw("lid", "trim", 0.3, 0.46, 0.5, 0.62, h + D / 2 + 0.2, -0.1, rot=[("y", 180)], mirror=True)
    c.pw("lid", "trim", 0.3, 0.46, 0.5, 1.24, h + D / 2 + 0.2, -0.1, rot=[("y", 180)], mirror=True)
    # (the skull and its horns)
    c.pb("lid", "bone", 1.5, 0.9, 0.7, 0, h + 0.92, z + 0.02)
    c.pb("lid", "bone", 1.1, 0.34, 0.6, 0, h + 1.4, z - 0.04, tone=1.06)
    c.pb("lid", "bone", 0.92, 0.66, 0.9, 0, h + 0.42, z + 0.42, tone=1.05)
    c.pb("lid", "bone", 0.62, 0.42, 0.4, 0, h + 0.3, z + 0.9, tone=1.0)
    c.pb("lid", "dark", 0.42, 0.34, 0.1, 0.46, h + 0.88, z + 0.36, rot=[("z", 22)], mirror=True)
    c.pb("lid", "glow", 0.16, 0.16, 0.1, 0.46, h + 0.87, z + 0.39, rot=[("z", 45)], mirror=True)
    c.pb("lid", "dark", 0.12, 0.2, 0.06, 0.14, h + 0.4, z + 1.09, mirror=True)
    c.pl("lid", "bone", [(0.6, h + 1.24, z + 0.02), (1.95, h + 1.44, z), (2.7, h + 1.9, z - 0.14), (2.88, h + 2.6, z - 0.14)], [0.6, 0.5, 0.36], "Cylinder", tone=0.92, mirror=True, over=0.16)
    c.pl("lid", "bone", [(2.88, h + 2.54, z - 0.14), (2.5, h + 3.2, z)], 0.18, "Cylinder", tone=0.98, mirror=True)
    c.pc("lid", "gold", 0.2, 0.68, 1.3, h + 1.35, z + 0.01, rot=[("z", 9)], mirror=True)
    c.pb("lock", "bone", 0.86, 0.22, 0.8, 0, h - 0.24, z + 0.5, tone=0.96)
    c.pb("lock", "bone", 0.12, 0.26, 0.1, 0.24, h - 0.02, z + 0.84, mirror=True)
    c.pb("base", "gold", 0.8, 0.5, 0.2, 0, h - 0.3, z + 0.02)
    c.pl("chainR", "iron", [(2.62, h + 0.4, d / 2 + 0.06), (2.4, h - 0.1, d / 2 + 0.28), (0.4, 1.66, d / 2 + 0.16), (-1.8, 0.8, d / 2 + 0.3)], 0.2, tone=1.3, mirror="chainL")
    for x, zz, y in ((-1.4, 2.1, 0.74), (0.9, 2.2, 0.74), (2.3, 2.5, 0.4), (-0.4, 2.56, 0.4), (-2.7, 2.5, 0.4)):
        c.pc("base", "gold", 0.08, 0.42, x, y, zz, "y")
    return c


@chest
def enchanted():
    """the Enchanted Hoard: a six-sided casket held in rings that turn by themselves, crystal bursting from its ends"""
    c = Chest("enchanted", open=100, most=48, bw=4.4, bh=3.75, bd=2.9, by=0)
    c.ink("shell", (72, 48, 128)).ink("trim", (240, 196, 104), "metal", slot="trim").ink("gold", (255, 226, 150), "metal").ink("dark", (30, 20, 58)).ink("glow", (255, 192, 87), "glow", slot="gem").ink("crystal", (206, 168, 255), "glass", clear=0.18).ink("lining", (240, 214, 160))
    w, r, y = 4.2, 1.4, 2.5
    _std(c, -r * 0.92, y)
    six = lambda k: [(r * k * math.cos(math.radians(a)), y + r * k * 0.98 * math.sin(math.radians(a))) for a in (0, 60, 120, 180, 240, 300)]
    lo, up = [(r, y), (r / 2, y - 1.18), (-r / 2, y - 1.18), (-r, y)], [(r, y + 0.03), (r / 2, y + 1.22), (-r / 2, y + 1.22), (-r, y + 0.03)]
    i_lo = [(r - 0.26, y), (r / 2 - 0.14, y - 0.98), (-r / 2 + 0.14, y - 0.98), (-r + 0.26, y)]
    c.add("base", "shell", shell(lo, i_lo, -w / 2, w / 2) + both(ext(lo, w / 2 - 0.2, w / 2, 0.02)))
    c.add("base", "dark", shell([(p[0] * 0.985, p[1] - 0.004 if i in (0, 3) else p[1] + 0.02) for i, p in enumerate(i_lo)], [(p[0] * 0.93, p[1] if i in (0, 3) else p[1] + 0.05) for i, p in enumerate(i_lo)], -w / 2 + 0.2, w / 2 - 0.2))
    c.add("lid", "shell", ext(up, -w / 2, w / 2, 0.02), tone=1.1)
    c.add("lid", "lining", B(w - 0.5, 0.02, 2 * r - 0.5, 0, y + 0.015, 0, 0))
    gold = dict(w=0.04, least=0.4, most=12)
    for x, bw in ((-w / 2 + 0.05, 0.3), (w / 2 - 0.05, 0.3), (0, 0.44)):
        c.add("base", "trim", strip(lo, bw, 0.09, x), wear=gold, wear_to="gold")
        c.add("lid", "trim", strip(up, bw, 0.09, x), wear=gold, wear_to="gold")
    c.add("base", "trim", walls(w + 0.1, 2 * r + 0.14, y - 0.16, y, 0.32, 0.04), wear=gold, wear_to="gold")
    c.add("lid", "trim", walls(w + 0.1, 2 * r + 0.14, y + 0.03, y + 0.17, 0.32, 0.04), wear=gold, wear_to="gold")
    # signs cut in its sides, alight
    def sign(x, yy, k, n):
        g = Geo()
        for a, b in n:
            m, L = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), math.hypot(b[0] - a[0], b[1] - a[1])
            g = g + B(L * k + 0.05, 0.06, 0.04, 0, 0, 0, 0.0).rot("z", math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))).move(m[0] * k, m[1] * k, 0)
        return g
    S1 = [((0, 0.5), (0.3, 0)), ((0.3, 0), (0, -0.5)), ((0, -0.5), (-0.3, 0)), ((-0.3, 0), (0, 0.5)), ((0, 0.8), (0, 0.5)), ((-0.3, 0), (-0.6, 0)), ((0.3, 0), (0.6, 0))]
    S2 = [((-0.3, 0.5), (0.3, 0.5)), ((0.3, 0.5), (-0.3, -0.5)), ((-0.3, -0.5), (0.3, -0.5)), ((0, 0.75), (0, -0.75))]
    for x, s in ((-1.12, S1), (1.12, S1)):
        c.add("base", "glow", sign(x, 0, 0.62, s).rot("x", 23).move(x, y - 0.62, r * 0.75 + 0.05))
        c.add("lid", "glow", sign(x, 0, 0.62, S2 if s is S1 else S1).rot("x", -23).move(x, y + 0.64, r * 0.75 + 0.05))
    # crystal out of both ends
    rng = random.Random(3)
    for s in (1, -1):
        for i, (L, up_, bk, wd) in enumerate(((1.9, 58, 0, 0.5), (1.5, 30, 26, 0.44), (1.35, 36, -28, 0.42), (1.15, 84, 12, 0.36), (1.0, 4, -8, 0.36), (0.85, -26, 18, 0.3))):
            g = gem(wd, L, wd * 0.9, 6, 0.62, 0.12).move(0, L / 2 - 0.22, 0).rot("z", -(90 - up_)).rot("y", bk)
            g = g if s > 0 else g.scale(-1, 1, 1)
            c.add("base" if up_ < 30 else "lid", "crystal", g.move(s * (w / 2 - 0.02), y + (0.3 if up_ > 40 else 0.12 if up_ > 0 else -0.4), 0.0 + 0.012 * bk), tone=rng.uniform(0.9, 1.08))
        c.add("base", "glow", gem(0.24, 0.3, 0.24, 6).move(s * (w / 2 + 0.06), y - 0.1, 0))
    # a cradle: three curved feet a side
    for s in (1, -1):
        for f in (1, -1):
            c.add("base", "trim", horn([(s * 1.4, y - 0.8, f * 1.0), (s * 1.56, y - 1.3, f * 1.24), (s * 1.6, 0.8, f * 1.0), (s * 1.9, 0.1, f * 1.3), (s * 2.2, 0.06, f * 1.62)], [0.3, 0.36, 0.3, 0.26, 0.05], 0.2), wear=dict(w=0.03, least=0.3, most=6), wear_to="gold")
    c.add("base", "trim", B(3.1, 0.14, 0.24, 0, 0.8, 0.98, 0.04) + B(3.1, 0.14, 0.24, 0, 0.8, -0.98, 0.04))
    # the rings, tilted against each other; they turn
    for j, R, t, wd, ax in (("ringA", 2.34, 14, 0.2, "x"), ("ringB", 2.04, -20, 0.15, "x")):
        c.joint(j, (0, y, 0))
        g = hoop(R, wd, 0.08, 28, axis=ax)
        c.add(j, "gold" if j == "ringB" else "trim", g.rot("z", t).move(0, y, 0))
        for i in range(6 if j == "ringA" else 4):
            a = 360 * i / (6 if j == "ringA" else 4)
            c.add(j, "glow", gem(0.2, 0.44, 0.14, 4).move(0, R + 0.02, 0).rot("x", a).rot("z", t).move(0, y, 0))
    c.info["spin"] = "ringA:26:14,ringB:-38:-20"
    c.joint("lock", (0, y, r + 0.2))
    c.add("lock", "gold", hoop(0.36, 0.12, 0.1, 8, axis="z").move(0, y, r + 0.2))
    c.add("lock", "glow", gem(0.42, 0.62, 0.26, 6).move(0, y, r + 0.24))
    c.move("lock", 0.0, 0.2, turn=(0, 0, 1, 180))
    c.move("lock", 0.16, 0.34, turn=(0, 0, 1, 90), shift=(0, 0.2, 0.9), gone=True)
    c.move("ringA", 0.1, 0.8, turn=(0, 0, 1, 72))
    c.move("ringB", 0.1, 0.8, turn=(0, 0, 1, 116))
    c.mark("glint", (0, y, r + 0.5))
    heap(c, w - 0.5, 2 * r - 0.62, y - 0.78, 0.86, 19, gems=8, coins=14)
    # the plain version
    # (each half: a slab and a wedge before and behind it)
    H_, D2 = 1.2, r
    for jn, sg, y0, k in (("base", -1, y - 0.01, 1.0), ("lid", 1, y + 0.03, 1.1)):
        c.pb(jn, "shell", w - 0.02, H_, D2, 0, y0 + sg * H_ / 2, 0, tone=k)
        for f in (1, -1):
            c.pw(jn, "shell", w - 0.02, H_, r / 2, 0, y0 + sg * H_ / 2, f * r * 0.75, rot=[("y", 180 if f > 0 else 0)] if sg > 0 else [("z", 180), ("y", 0 if f < 0 else 180)], tone=k * (1.1 if f > 0 else 0.9))
            an = 90 - math.degrees(math.atan2(H_, r / 2))
            for x, bw in ((w / 2 - 0.1, 0.3), (0, 0.44)):
                c.pb(jn, "trim", bw, math.hypot(H_, r / 2) + 0.06, 0.12, x, y0 + sg * H_ / 2, f * (r * 0.75 + 0.03), rot=[("x", -an * f * sg)], mirror=x > 0)
        c.pb(jn, "trim", 0.44, 0.12, r + 0.1, 0, y0 + sg * (H_ + 0.03), 0)
        c.pb(jn, "trim", 0.3, 0.12, r + 0.1, w / 2 - 0.1, y0 + sg * (H_ + 0.03), 0, mirror=True)
        c.pb(jn, "trim", w + 0.1, 0.14, 2 * r + 0.14, 0, y0 + sg * 0.07, 0)
    c.pb("base", "dark", w - 0.5, 0.05, 2 * r - 0.5, 0, y - 0.01, 0)
    c.pb("lid", "lining", w - 0.5, 0.05, 2 * r - 0.46, 0, y + 0.03, 0)
    for yy, a in ((y + 0.66, -23), (y - 0.64, 23)):
        c.pb("lid" if a < 0 else "base", "glow", 0.42, 0.42, 0.08, 1.12, yy, r * 0.75 + 0.06, rot=[("z", 45), ("x", a)], mirror=True)
        c.pb("lid" if a < 0 else "base", "shell", 0.26, 0.26, 0.1, 1.12, yy, r * 0.75 + 0.07, rot=[("z", 45), ("x", a)], mirror=True)
    for (L, up_, bk, wd) in ((1.7, 58, 0, 0.42), (1.4, 28, 26, 0.38), (1.3, 32, -28, 0.36), (1.0, 2, -8, 0.32)):
        a, b = math.radians(up_), math.radians(bk)
        dr = np.array([math.cos(a) * math.cos(b), math.sin(a), -math.cos(a) * math.sin(b)])
        o = np.array([w / 2 - 0.04, y + (0.3 if up_ > 40 else 0.12 if up_ > 10 else -0.4), 0.012 * bk])
        jn = "base" if up_ < 10 else "lid"
        c.pb(jn, "crystal", wd, L * 0.7, wd, *(o + dr * L * 0.3), rot=[("y", 45), ("z", up_ - 90), ("y", bk)], mirror=True)
        c.spike(jn, "crystal", o + dr * L * 0.64, wd * 1.3, L * 0.36, wd * 0.8, rot=[("z", up_ - 90), ("y", bk)], tone=1.08, mirror=True)
    for f in (1, -1):
        c.pl("base", "trim", [(1.4, y - 0.8, f * 1.0), (1.6, 0.8, f * 1.0), (2.1, 0.06, f * 1.5)], 0.26, mirror=True)
        c.pb("base", "trim", 3.1, 0.14, 0.24, 0, 0.8, f * 0.98)
    for j, R_, t, ink, n_ in (("ringA", 2.34, 14, "trim", 8), ("ringB", 2.04, -20, "gold", 8)):
        for i in range(n_):
            a = 360 * i / n_
            q = axis_turn((0, 0, 1), t) @ axis_turn((1, 0, 0), a) @ np.array([0, R_, 0])
            c.pb(j, ink, 0.18, 0.1, 2 * R_ * math.sin(math.pi / n_) + 0.06, q[0], y + q[1], q[2], rot=[("x", a), ("z", t)])
    c.pc("lock", "gold", 0.12, 0.72, 0, y, r + 0.18, "z")
    c.pb("lock", "glow", 0.36, 0.36, 0.2, 0, y, r + 0.24, rot=[("z", 45)])
    return c


@chest
def hollow():
    """the Hollow Cache: an ark of black stone nobody made with tools: four leaning pillars, a slab for a lid that
    lies on nothing, a ring cut through it, and a cold light in the gap"""
    c = Chest("hollow", open=0, most=44, bw=5.4, bh=2.9, bd=3.8, by=0)
    c.ink("rock", (44, 48, 60)).ink("edge", (70, 78, 96)).ink("trim", (190, 200, 220), "metal", slot="trim").ink("dark", (12, 14, 22)).ink("glow", (120, 220, 255), "glow", slot="gem")
    w, d, h = 4.4, 2.8, 2.3
    c.joint("lid", (0, h + 0.2, -d / 2))
    c.mark("mouth", (0, h, 0))
    q = lambda y, a, b, ox=0.0: [[a, y, b], [a, y, -b], [-a, y, -b], [-a, y, b]]
    # the box: wider at the top, stepped foot
    c.add("base", "rock", loft([q(0, 2.5, 1.75), q(0.24, 2.5, 1.75), q(0.3, 2.4, 1.65)]), tone=1.05, wear=dict(w=0.04, least=0.6, most=8), wear_to="edge")
    c.add("base", "rock", loft([q(0.3, 1.66, 1.0), q(1.0, 1.72, 1.06), q(h - 0.36, 2.1, 1.36), q(h, 2.2, 1.42), q(h, 1.86, 1.08)], cap1=False), wear=dict(w=0.04, least=0.6, most=10), wear_to="edge")
    g = loft([q(h, 1.86, 1.08), q(0.8, 1.5, 0.86)], cap0=False)
    c.add("base", "dark", Geo(g.v, [k[::-1] for k in g.f], g.t))
    # silver bands, thin; seams of cold light in the stone
    for y0, a, b in ((h - 0.3, 2.13, 1.38),):
        c.add("base", "trim", loft([q(y0, a - 0.1, b - 0.1), q(y0, a + 0.04, b + 0.04), q(y0 + 0.13, a + 0.07, b + 0.07), q(y0 + 0.13, a - 0.1, b - 0.1)], cap0=False, cap1=False))
    for x in (-1.22, 1.22):
        L = [(x, 0.5), (x * 1.04, 0.86), (x * 0.86, 1.12), (x * 1.08, 1.46), (x * 1.0, 1.86)]
        for a, b in zip(L[:-1], L[1:]):
            m, n_ = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), math.hypot(b[0] - a[0], b[1] - a[1])
            zz = 1.0 + (max(0, m[1] - 1.0) / (h - 1.36)) * 0.31 + max(0, 1.0 - m[1]) * -0.06 + 0.07
            c.add("base", "glow", B(0.07, n_ + 0.04, 0.05, rot=[("x", 8 if m[1] < 1 else 14), ("z", -math.degrees(math.atan2(b[0] - a[0], b[1] - a[1])))], ch=0.0).move(m[0], m[1], zz))
    # four pillars that lean in over it, broken at different heights
    for s, f, L in ((1, 1, 4.1), (-1, 1, 3.7), (-1, -1, 4.6), (1, -1, 4.3)):
        P = [(s * 2.42, 0.1, f * 1.62), (s * 2.62, 1.6, f * 1.76), (s * 2.6, L * 0.72, f * 1.7), (s * 2.3, L, f * 1.44)]
        g = tube(P, [0.42, 0.36, 0.29, 0.2], 4)
        c.add("base", "rock", g, tone=1.0, wear=dict(w=0.035, least=0.6, most=8), wear_to="edge")
        tip = gem(0.42, 0.8, 0.42, 4, 0.3, turn=0.5).rot("z", 14 * s).move(s * 2.22, L + 0.28, f * 1.38)
        c.add("base", "rock", tip, wear=dict(w=0.03, least=0.3, most=6), wear_to="edge")
        c.add("base", "trim", hoop(0.42, 0.13, 0.08, 4, axis="y").rot("y", 0).move(s * 2.61, L * 0.56, f * 1.73))
        c.add("base", "glow", gem(0.13, 0.44, 0.08, 4).move(s * 2.58, L * 0.72, f * (1.7 + 0.3)))
    # the slab, floating a hand over it
    y = h + 0.22
    c.add("lid", "rock", loft([q(y, 1.9, 1.12), q(y + 0.14, 2.26, 1.48), q(y + 0.44, 2.26, 1.48), q(y + 0.62, 1.96, 1.18)]), tone=1.1, wear=dict(w=0.045, least=0.6, most=10), wear_to="edge")
    c.add("lid", "glow", walls(3.6, 2.06, y - 0.03, y + 0.01, 0.1, 0.0))
    c.add("lid", "trim", B(0.5, 0.03, 0.5, 0, y, 0, 0.0, rot=[("y", 45)]))
    c.add("lid", "trim", loft([q(y + 0.2, 2.2, 1.4), q(y + 0.2, 2.31, 1.53), q(y + 0.32, 2.31, 1.53), q(y + 0.32, 2.2, 1.4)], cap0=False, cap1=False))
    # a standing ring on the slab with nothing in it, but light
    c.add("lid", "rock", hoop(0.92, 0.4, 0.36, 12, axis="z").move(0, y + 1.5, 0), wear=dict(w=0.03, least=0.3, most=24), wear_to="edge")
    c.add("lid", "trim", hoop(0.74, 0.44, 0.05, 12, axis="z").move(0, y + 1.5, 0))
    c.add("lid", "rock", loft([q(y + 0.6, 0.66, 0.4), q(y + 0.94, 0.42, 0.28)]))
    c.joint("lock", (0, y + 1.5, 0))
    c.add("lock", "glow", gem(0.4, 0.86, 0.26, 4).move(0, y + 1.5, 0))
    c.info["spin"] = "lock:40:90"
    c.move("lock", 0.0, 0.3, shift=(0, 0.0, 0.0))
    # it does not swing: the slab rises, turns and stands on its end behind the box
    c.move("lid", 0.2, 0.46, shift=(0, 0.7, 0.0))
    c.move("lid", 0.4, 0.95, turn=(1, 0, 0, -84), shift=(0, -0.5, -0.5))
    c.move("lock", 0.2, 0.46, shift=(0, 0.7, 0.0), gone=True)
    c.mark("glint", (0, y + 1.5, 0.4))
    heap(c, 3.3, 1.86, 1.5, 0.82, 23, gems=9, coins=12)
    c.ink("gold", (206, 216, 236), "metal")
    # the plain version
    c.pb("base", "rock", 5.0, 0.26, 3.5, 0, 0.13, 0, tone=1.05)
    c.pb("base", "rock", 3.4, h - 0.5, 2.1, 0, h / 2 + 0.1, 0)
    c.pb("base", "dark", 3.7, 0.04, 2.1, 0, h, 0)
    c.pb("base", "rock", 3.9, h - 0.3, 0.3, 0, h / 2 + 0.12, 1.1, rot=[("x", 11)], tone=1.12)
    c.pb("base", "rock", 3.9, h - 0.3, 0.3, 0, h / 2 + 0.12, -1.1, rot=[("x", -11)], tone=0.9)
    c.pb("base", "rock", 0.3, h - 0.3, 2.3, 1.78, h / 2 + 0.12, 0, rot=[("z", -12)], mirror=True)
    c.pb("base", "rock", 4.4, 0.3, 2.84, 0, h - 0.15, 0, tone=1.1)
    c.pb("base", "trim", 4.5, 0.12, 2.94, 0, h - 0.24, 0)
    for f, L, L2 in ((1, 4.1, 3.7), (-1, 4.3, 4.6)):
        c.pl("base", "rock", [(2.44, 0.1, f * 1.62), (2.62, 1.7, f * 1.76), (2.56, L * 0.76, f * 1.68)], [0.62, 0.52], tone=1.05, mirror=True)
        c.pl("base", "rock", [(2.56, L * 0.74, f * 1.68), (2.28, L, f * 1.42)], 0.4, tone=1.15, mirror=True)
        c.spike("base", "rock", (2.28, L - 0.04, f * 1.42), 0.44, 0.66, 0.3, rot=[("z", 14)], tone=1.3, mirror=True)
        c.pb("base", "trim", 0.68, 0.14, 0.68, 2.61, L * 0.52, f * 1.73, mirror=True)
        c.pb("base", "glow", 0.12, 0.42, 0.08, 2.6, L * 0.66, f * 2.0, mirror=True)
    for a, b in zip([(1.22, 0.5), (1.27, 0.86), (1.05, 1.12), (1.32, 1.46)], [(1.27, 0.86), (1.05, 1.12), (1.32, 1.46), (1.22, 1.86)]):
        m, n_ = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), math.hypot(b[0] - a[0], b[1] - a[1])
        c.pb("base", "glow", 0.07, n_ + 0.04, 0.06, m[0], m[1], 1.0 + 0.195 * (m[1] - 0.35) + 0.14, rot=[("z", -math.degrees(math.atan2(b[0] - a[0], b[1] - a[1]))), ("x", 11)], mirror=True)
    c.pb("lid", "rock", 4.5, 0.32, 2.94, 0, y + 0.28, 0, tone=1.12)
    c.pb("lid", "rock", 3.9, 0.2, 2.34, 0, y + 0.52, 0, tone=1.24)
    c.pb("lid", "trim", 4.62, 0.12, 3.06, 0, y + 0.26, 0)
    for f in (1, -1):
        c.pb("lid", "glow", 3.6, 0.06, 0.1, 0, y + 0.11, f * 0.98)
    c.pb("lid", "glow", 0.1, 0.06, 2.06, 1.76, y + 0.11, 0, mirror=True)
    c.pb("lid", "trim", 0.5, 0.06, 0.5, 0, y + 0.11, 0, rot=[("y", 45)])
    c.pb("lid", "rock", 1.1, 0.4, 0.7, 0, y + 0.74, 0)
    for i in range(10):
        a = math.radians(36 * i)
        c.pb("lid", "rock", 0.66, 0.34, 0.38, 0.95 * math.sin(a), y + 1.5 + 0.95 * math.cos(a), 0, rot=[("z", -36 * i)], tone=1.2 if i % 2 else 1.0)
    c.pb("lock", "glow", 0.46, 0.46, 0.2, 0, y + 1.5, 0, rot=[("z", 45)])
    return c


@chest
def red():
    """the Red Hoard: a hollow log of blood-red wood, held by roots, branches like antlers over it, red resin in the wounds"""
    c = Chest("red", open=104, most=54, bw=4.7, bh=3.1, bd=3.0, by=0)
    c.ink("bark", (74, 40, 40)).ink("wood", (188, 112, 84)).ink("root", (56, 34, 36)).ink("dark", (44, 14, 18)).ink("trim", (214, 200, 188), "metal", slot="trim").ink("glow", (255, 70, 70), "glow", slot="gem").ink("resin", (214, 34, 44), "glass", clear=0.12)
    w, r, y = 4.5, 1.36, 1.72
    _std(c, -r + 0.02, y)
    rng = random.Random(12)
    n = 5
    R = lambda i, k=1.0: r * k * (1 + 0.05 * ((i * 7) % 3 - 1))
    # bark in long plates, each with its own thickness: the lower half and the upper
    for half, jn in ((0, "base"), (1, "lid")):
        for i in range(n):
            a0 = (180 if half == 0 else 0) + 180 * i / n + 1.0
            a1 = (180 if half == 0 else 0) + 180 * (i + 1) / n - 1.0
            o = R(i + 3 * half)
            c.add(jn, "bark", shell(arc(0, y + 0.02 * (2 * half - 1), o, o, a0, a1, 2), arc(0, y + 0.02 * (2 * half - 1), r - 0.3, r - 0.3, a0, a1, 2), -w / 2 + rng.uniform(0, 0.14), w / 2 - rng.uniform(0, 0.14)), tone=[0.86, 1.1, 0.95, 1.2, 0.9][(i * 2 + half) % 5])
            # a rib of bark along it
            a = math.radians((a0 + a1) / 2 + rng.uniform(-8, 8))
            L = rng.uniform(1.5, 3.0)
            c.add(jn, "bark", B(L, 0.14, 0.2, 0, 0, 0, 0.05).rot("x", 90 - math.degrees(a)).move(rng.uniform(-0.6, 0.6), y + (o + 0.03) * math.sin(a), (o + 0.03) * math.cos(a)), tone=1.25)
        half_ = [(r - 0.24, y)] + arc(0, y, r - 0.24, r - 0.24, 6, 174, 7) + [(-r + 0.24, y)]
        if half == 0:
            half_ = [(p[0], 2 * y - p[1] - 0.01) for p in half_]
        else:
            half_ = [(p[0], p[1] + 0.03) for p in half_]
        # the cut ends: rings of pale wood
        c.add(jn, "wood", both(ext(half_, w / 2 - 0.3, w / 2 - 0.02, 0.04)))
        for k, t in ((0.74, 0.8), (0.48, 0.86), (0.24, 0.72)):
            q = [(p[0] * k, y + (p[1] - y) * k + (0.0 if half else 0.0)) for p in half_]
            c.add(jn, "wood", both(ext(q, w / 2 - 0.06, w / 2 + 0.0 + 0.012 * (1 - k) * 3, 0.01)), tone=t)
    c.add("base", "dark", shell(arc(0, y, r - 0.3, r - 0.3, 181, 359, 7), arc(0, y, r - 0.36, r - 0.36, 181, 359, 7), -w / 2 + 0.3, w / 2 - 0.3))
    c.add("lid", "dark", shell(arc(0, y + 0.03, r - 0.3, r - 0.3, 2, 178, 7), arc(0, y + 0.03, r - 0.36, r - 0.36, 2, 178, 7), -w / 2 + 0.3, w / 2 - 0.3), tone=1.7)
    # roots: out of the floor, round it, over the lid (those let go when it opens)
    def root(j, pts, w0, w1, tone=1.0):
        P = W.smooth(pts, 2)
        m = len(P)
        c.add(j, "root", tube(P, [w0 + (w1 - w0) * i / (m - 1) for i in range(m)], 6), tone=tone)
    for s in (1, -1):
        root("base", [(s * 2.7, 0.02, 1.7), (s * 2.0, 0.3, 1.42), (s * 1.5, 0.62, 1.3), (s * 0.9, 0.42, 1.26), (s * 0.4, 0.1, 1.7)], 0.12, 0.05)
        root("base", [(s * 3.0, 0.02, -0.4), (s * 2.5, 0.5, 0.1), (s * 2.36, 1.1, 0.6), (s * 2.1, 1.5, 1.2), (s * 1.6, 1.6, 1.44)], 0.22, 0.07, 1.15)
        root("base", [(s * 2.8, 0.02, -1.7), (s * 2.2, 0.5, -1.4), (s * 1.6, 1.0, -1.42), (s * 1.0, 0.5, -1.36), (s * 0.5, 0.05, -1.8)], 0.2, 0.08)
        j = "gripR" if s > 0 else "gripL"
        c.joint(j, (s * 1.2, 0.3, 1.5))
        root(j, [(s * 1.1, 0.1, 1.72), (s * 1.24, 0.9, 1.5), (s * 1.06, 1.72, 1.5), (s * 1.3, 2.5, 1.2), (s * 1.16, 3.0, 0.7), (s * 1.0, 3.2, 0.3)], 0.17, 0.04, 1.3)
        root(j, [(s * 1.18, 1.9, 1.44), (s * 0.72, 2.24, 1.36), (s * 0.4, 2.2, 1.44)], 0.09, 0.02, 1.3)
        for k in range(3):
            c.add(j, "root", horn([(s * (1.16 - 0.02 * k), 0.8 + 0.66 * k, 1.5 - 0.1 * k), (s * (1.3), 0.96 + 0.66 * k, 1.72 - 0.1 * k), (s * 1.34, 1.2 + 0.66 * k, 1.82 - 0.12 * k)], [0.14, 0.09, 0.01], 0.09), tone=1.3)
        c.move(j, 0.0, 0.3, turn=(1, 0, 0, 100), shift=(s * 0.2, -0.2, 0.2), gone=True)
        # antlers: branches from the lid's back
        A0 = [(s * 1.5, y + 0.9, -0.7), (s * 1.9, y + 1.7, -0.86), (s * 2.6, y + 2.3, -0.8), (s * 2.9, y + 3.1, -0.6)]
        root("base", [(s * 1.7, 0.2, -1.5), (s * 1.8, 1.4, -1.6), (s * 1.86, 2.6, -1.56), (s * 2.3, 3.5, -1.4), (s * 2.9, 4.2, -1.1), (s * 3.0, 5.0, -0.8)], 0.26, 0.03, 1.1)
        root("base", [(s * 1.84, 2.4, -1.56), (s * 1.3, 3.2, -1.5), (s * 1.1, 4.0, -1.3), (s * 1.3, 4.5, -1.1)], 0.15, 0.02, 1.1)
        root("base", [(s * 2.3, 3.5, -1.4), (s * 3.0, 3.6, -1.2), (s * 3.5, 4.0, -1.0)], 0.12, 0.02, 1.1)
        root("base", [(s * 2.7, 4.0, -1.2), (s * 2.3, 4.5, -1.2), (s * 2.2, 5.0, -1.0)], 0.1, 0.02, 1.1)
    # resin: it welled up out of the cracks and set
    for x, yy, zz, L, tz, tx in ((-1.9, y + 1.3, 0.4, 1.2, 24, 24), (-1.5, y + 1.36, 0.1, 0.8, 6, 10), (1.8, y + 1.4, 0.0, 1.4, -18, 6), (2.0, y + 1.1, 0.5, 0.9, -34, 34), (1.4, y + 1.3, -0.3, 0.7, 4, -16), (0.0, y + 1.38, -0.2, 0.6, -6, -10)):
        c.add("lid", "resin", gem(L * 0.42, L, L * 0.4, 5, 0.4).rot("z", tz).rot("x", tx).move(x, yy, zz))
    for s in (1, -1):
        c.add("base", "resin", gem(0.3, 0.7, 0.3, 5, 0.4).rot("z", -40 * s).move(s * 2.4, 0.9, 0.9) + gem(0.24, 0.5, 0.24, 5, 0.4).rot("z", -14 * s).rot("x", 30).move(s * 2.1, 0.6, 1.5))
    for x0, L in ((-1.0, 0.9), (0.5, 1.1)):
        c.add("lid", "glow", B(L, 0.05, 0.05, x0 + L / 2, y + 0.84, 1.1, 0.0, rot=[("z", 6)]).move(0, 0, 0))
    # the lock: a knot with an eye of resin in it
    c.joint("lock", (0, y, r + 0.12))
    c.add("lock", "root", hoop(0.34, 0.2, 0.17, 9, axis="z").move(0, y, r + 0.14) + both(horn([(0.3, y + 0.1, r + 0.12), (0.7, y + 0.3, r + 0.04), (1.0, y + 0.1, r)], [0.18, 0.14, 0.03], 0.12)), tone=1.4)
    c.add("lock", "glow", gem(0.42, 0.56, 0.24, 6).move(0, y, r + 0.16))
    c.move("lock", 0.0, 0.12, turn=(0, 0, 1, -40))
    c.move("lock", 0.12, 0.34, turn=(1, 0, 0, 80), shift=(0, -1.0, 0.5), gone=True)
    c.mark("glint", (0, y, r + 0.4))
    heap(c, w - 0.66, 2 * r - 0.7, y - 0.8, 0.9, 29, gems=10, coins=12)
    # the plain version
    # (the log: two halves of boards, their cut ends paler)
    c.staves("base", "bark", y - 0.02, r, r, 0, w - 0.1, 0.3, up=-1, tones=(1.0, 0.86, 1.05, 0.9, 0.8))
    c.staves("lid", "bark", y + 0.02, r, r, 0, w - 0.1, 0.3, tones=(1.05, 0.9, 1.15, 0.95, 0.86))
    for jn, u in (("base", -1), ("lid", 1)):
        c.halfends(jn, "wood", y + 0.02 * u, r - 0.1, r - 0.1, w / 2 - 0.12, 0.24, up=u)
        c.pb(jn, "wood", 0.28, r * 0.6, r * 1.2, w / 2 - 0.12, y + u * r * 0.31, 0, tone=0.84, mirror=True)
        c.pb(jn, "wood", 0.32, r * 0.24, r * 0.48, w / 2 - 0.12, y + u * r * 0.13, 0, tone=0.72, mirror=True)
    for a, L, x in ((24, 3.0, 0.3), (58, 2.4, -0.7), (92, 3.2, 0.4), (128, 2.6, -0.4)):
        q = math.radians(a)
        c.pb("lid", "bark", L, 0.12, 0.2, x, y + (r + 0.0) * math.sin(q), (r + 0.0) * math.cos(q), rot=[("x", 90 - a)], tone=1.3)
    c.pb("base", "bark", 3.0, 0.24, 0.12, -0.3, y - 0.7, r * 0.9, rot=[("x", 32)], tone=1.3)
    c.pl("base", "root", [(3.0, 0.05, -0.4), (2.4, 0.8, 0.4), (2.1, 1.5, 1.2)], [0.4, 0.28], "Cylinder", tone=1.2, mirror=True)
    c.pl("base", "root", [(2.7, 0.05, 1.7), (1.7, 0.42, 1.36), (0.5, 0.1, 1.6)], [0.3, 0.2], "Cylinder", mirror=True)
    c.pl("base", "root", [(2.8, 0.05, -1.7), (1.6, 0.7, -1.4)], 0.36, "Cylinder", mirror=True)
    c.pl("base", "root", [(1.74, 0.3, -1.54), (1.86, 2.6, -1.56), (2.6, 3.9, -1.2), (3.0, 5.0, -0.8)], [0.46, 0.32, 0.18], "Cylinder", tone=1.1, mirror=True)
    c.pl("base", "root", [(1.84, 2.4, -1.56), (1.15, 3.9, -1.32), (1.3, 4.5, -1.1)], [0.24, 0.12], "Cylinder", tone=1.1, mirror=True)
    c.pl("base", "root", [(2.3, 3.4, -1.4), (3.5, 4.0, -1.0)], 0.16, "Cylinder", tone=1.1, mirror=True)
    c.pl("gripR", "root", [(1.1, 0.1, 1.72), (1.16, 1.72, 1.52), (1.26, 2.6, 1.14), (1.04, 3.16, 0.3)], [0.3, 0.24, 0.16], "Cylinder", tone=1.4, mirror="gripL")
    for x, yy, zz, L, tz, tx in ((-1.9, y + 1.2, 0.4, 1.1, 24, 24), (1.8, y + 1.2, 0.0, 1.3, -18, 6), (2.0, y + 1.0, 0.5, 0.8, -34, 34), (0.0, y + 1.2, -0.2, 0.6, -6, -10)):
        c.spike("lid", "resin", (x, yy - 0.1, zz), L * 0.42, L, L * 0.3, rot=[("z", tz), ("x", tx)])
    c.spike("base", "resin", (2.3, 0.6, 0.9), 0.32, 0.8, 0.26, rot=[("z", -40)], mirror=True)
    c.pb("lid", "glow", 1.0, 0.07, 0.07, -0.55, y + 0.86, 1.08, rot=[("z", 4)])
    c.pb("lid", "glow", 1.0, 0.07, 0.07, 1.0, y + 0.92, 1.03, rot=[("z", 4)])
    c.pc("lock", "root", 0.24, 0.8, 0, y, r + 0.12, "z", tone=1.4)
    c.pb("lock", "glow", 0.36, 0.36, 0.2, 0, y, r + 0.2, rot=[("z", 45)])
    return c
