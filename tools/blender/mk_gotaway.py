"""
THE ONES THAT GET AWAY (BitLeveling; Hunter/GotAwayKin): each a body the game has already, made somebody. A dead
eye, a horn gone, clothes of its own, what it stole. In packs of their own (the way of mk_steppe.py):

    src/shared/Hunter/GotAwayPack      their meshes, joints and plain blocks (Hunter/MonsterKit reads it)
    src/shared/Hunter/GotAwaySolids    their stand-in shapes, where no mesh may be built (Hunter/MonsterSolids)

    <venv>/bin/python tools/blender/mk_gotaway.py pack
    <venv>/bin/python tools/blender/mk_gotaway.py fit out.pkl [ids]     the stand-ins: the fitting (some minutes)
    <venv>/bin/python tools/blender/mk_gotaway.py write out.pkl         the stand-ins: written down
    <venv>/bin/python tools/blender/mk_gotaway.py view out.png [ids] [views=0:4,-35:8] [px=420] [cols=2] [rank=1]
    <venv>/bin/python tools/blender/mk_gotaway.py sheet out.png [ids]   mesh, stand-ins, from afar

What they wear grows with the Gate they come back in (a piece's `rank`): at D the mark you left on it, in light; at C
the thing it took, on a string; at B all it ever took.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

# id: the body it is made on, size, gait, how many shapes stand in for it
KINDS = {
    "ga_latchkey": ("dire_wolf", 1.45, "quad", "boss"),
    "ga_threecount": ("minotaur_champion", 1.5, "biped", "boss"),
    "ga_thankyou": ("moss_troll", 1.5, "stomp", "boss"),
    "ga_shears": ("reaper_mantis", 2.0, "hexapod", "boss"),
    "ga_sayagain": ("gloom_crow", 2.3, "flyer", "boss"),
    "ga_doorstep": ("isleback_tortoise", 2.1, "quad", "boss"),
    "ga_sevenlights": ("duskcrown_stag", 1.45, "quad", "boss"),
    "ga_raincoat": ("bog_toad", 2.4, "hop", "boss"),
    "ga_nobody": ("living_armor", 1.45, "biped", "boss"),
    "ga_tumbledown": ("giant_marionette", 1.9, "float", "boss"),
    "ga_nib": ("goblin", 1.1, "biped", "boss"),
    "ga_sunday": ("ice_bear", 1.75, "quad", "boss"),
}
NEAR = {"boss": 48}
FIRST = {"boss": 36}
MINE = (120, 230, 255)  # (the mark you left on it)


def row(i):
    import mk_kinds as mk

    base, size, gait, _ = KINDS[i]
    b = mk.KINDS[base]
    k = dict(b)
    q = size / b["s"]
    k.update(id=i, fam="gotaway", rank=2, s=size, root=[x * q for x in b["root"]], rootY=b["rootY"] * q, gait=gait)
    if "hip" in b:
        k["hip"] = b["hip"] * q
    return k


def cut(m, joints, slots, where=None):
    """takes faces off: these slots on these joints, where(centre) if given"""
    out = []
    for j, g, r, p, e in m.pieces:
        if (joints is None or j in joints) and any(s in slots for s in g.s):
            keep = []
            for n, (f, s) in enumerate(zip(g.f, g.s)):
                c = sum(g.v[i] for i in f) / len(f)
                if not (s in slots and (where is None or where(c))):
                    keep.append(n)
            if len(keep) < len(g.f):
                g2 = type(g)(g.v, [g.f[n] for n in keep], [g.s[n] for n in keep], [g.t[n] for n in keep], [b for b in g.boxes if not (b[3] in slots and (where is None or where(b[0])))])
                used = sorted({i for f in g2.f for i in f})
                at = {o: n for n, o in enumerate(used)}
                g2.v = [g.v[o] for o in used]
                g2.f = [[at[i] for i in f] for f in g2.f]
                g = g2
                if not g.f:
                    continue
        out.append((j, g, r, p, e))
    m.pieces = out


def drop(m, test):
    """takes whole pieces off: test(joint, slots, gear)"""
    m.pieces = [q for q in m.pieces if not test(q[0], set(q[1].s), q[4])]


def recolor(m, **s):
    m.slots.update({k: v if isinstance(v, tuple) else K.hexc(v) for k, v in s.items()})


def slashes(m, joint, at, along, across, out, n=3, L=1.0, gap=0.2, w=0.045):
    """the mark you left: strokes of light, close together"""
    at, a, c, o = A(at), unit(A(along)), unit(A(across)), unit(A(out))
    for i in range(n):
        p = at + c * gap * (i - (n - 1) / 2)
        q = L * (1.0 if i == n // 2 else 0.78)
        m.add(joint, limb("mine", [p - a * q / 2, p + o * 0.05, p + a * q / 2], [0.012, w, 0.012], n=4, sq=0, box=0), rank=2, gear=True)


def charm(m, joint, at, k=1.0, d=(0, -1, 0)):
    """the thing it took: a small bright locket on a red ribbon"""
    at, d = A(at), unit(A(d))
    g = limb("ribbon", [at, at + d * 0.30 * k + A((0.04, 0, 0)) * k, at + d * 0.55 * k], [(0.05 * k, 0.02 * k)] * 3, n=4, sq=0, box=0)
    g = g + ring("trim", at + d * 0.62 * k, 0.07 * k, 0.022 * k, n=8, axis=(0, 0, 1), box=0) + gem("mine", at + d * 0.86 * k, 0.20 * k, 0.34 * k, 0.12 * k, n=6, box=0.2)
    g = g + tuft("ribbon", at + d * 0.5 * k, d + A((0.5, 0, 0)), 0.42 * k, 0.12 * k, 0.1) + tuft("ribbon", at + d * 0.5 * k, d + A((-0.5, 0, 0)), 0.36 * k, 0.12 * k, 0.1)
    m.add(joint, g, rank=3, gear=True)


def chain(slot, pts, r=0.11, t=0.035, box=0.0):
    """links along points"""
    P = K.resample([A(p) for p in pts], max(2, int(sum(float(np.linalg.norm(A(b) - A(a))) for a, b in zip(pts[:-1], pts[1:])) / (r * 1.45))))
    g = G()
    for i in range(len(P) - 1):
        c, d = (P[i] + P[i + 1]) / 2, unit(P[i + 1] - P[i])
        side = np.cross(d, A((0, 1, 0)))
        side = unit(side) if np.linalg.norm(side) > 0.2 else A((1, 0, 0))
        g = g + ring(slot, c, r, t, n=8, axis=side if i % 2 else unit(np.cross(side, d)), box=box, m=4)
    return g


def candle(c, h=0.5, r=0.11, flame=True):
    c = A(c)
    g = lathe("wax", [(-0.06, r * 1.25), (h * 0.8, r), (h, r * 0.7)], n=7, at=c, box=0.2)
    for i in range(3):
        a = i * 2.1 + c[0] * 5
        p = c + A((math.cos(a), 0, math.sin(a))) * r * 0.9 + A((0, h * 0.7, 0))
        g = g + limb("wax", [p, p - A((0, 0.16 + 0.10 * i, 0))], [r * 0.36, r * 0.16], n=4, sq=0, box=0)
    if flame:
        g = g + limb("flame", [c + A((0, h, 0)), c + A((0, h + r * 1.5, 0)), c + A((r * 0.3, h + r * 4.2, 0))], [r * 0.35, r * 0.85, 0.01], n=6, sq=0, box=0)
        g = g + limb("hot", [c + A((0, h, -r * 0.2)), c + A((0, h + r * 1.2, -r * 0.45)), c + A((0, h + r * 2.4, -r * 0.2))], [r * 0.2, r * 0.5, 0.01], n=5, sq=0, box=0)
    return g


# ── each of them ─────────────────────────────────────────────────────────────
def latchkey(m, F):
    """a wolf with a front door's chain round its neck. One eye is white. At B it wears the door"""
    recolor(m, skin=(66, 74, 98), skin2=(172, 180, 200), hair=(46, 52, 76), bone=(236, 228, 208), eye=(255, 190, 76), claw=(50, 50, 62), metal=(168, 174, 188), trim=(226, 176, 82), wood=(150, 62, 50), wood2=(112, 44, 40))
    c, r = F["headc"], F["headr"]
    cut(m, {"Head"}, {"eye"}, lambda p: p[0] < 0)
    e = c + A((-0.40, 0.22, -0.66)) * r
    m.add("Head", blob("blind", e, (0.13 * r, 0.11 * r, 0.10 * r), seg=(4, 7), box=0))
    m.add("Head", limb("gum", [e + A((0.10, 0.52, 0.05)) * r, e + A((-0.02, 0.05, -0.12)) * r, e + A((-0.20, -0.48, -0.12)) * r], [0.015, 0.05, 0.015], n=4, sq=0, box=0))
    # (half of one ear)
    cut(m, {"Head"}, {"skin", "skin2", "dark"}, lambda p: p[0] < -0.15 * r and p[1] > c[1] + 1.05 * r)
    # the chain, its lock, and a yard of it dragging
    n = lerp(A(F["n0"]), A(F["head"]), 0.62)
    ring_ = []
    for i in range(13):
        a = 2 * math.pi * i / 12
        ring_.append(n + A((math.sin(a) * 0.88, math.cos(a) * 0.80, math.cos(a) * 0.52 + 0.04)))
    m.add("Body", chain("metal", ring_, 0.15, 0.048, box=0.12), gear=True)
    low = n + A((0, -0.92, -0.62))
    m.add("Body", block("trim", low + A((0, -0.22, 0)), (0.52, 0.46, 0.20), 0.05) + ring("metal", low + A((0, 0.06, 0)), 0.17, 0.05, n=10, axis=(0, 0, 1), arc=(0, 180)) + blob("dark", low + A((0, -0.18, -0.11)), (0.07, 0.07, 0.03), seg=(3, 6), box=0) + block("dark", low + A((0, -0.29, -0.105)), (0.05, 0.14, 0.02), 0.0, box=0), gear=True)
    m.add("Body", chain("metal", [n + A((-0.85, -0.1, 0.1)), n + A((-1.02, -0.9, 0.35)), n + A((-0.95, -1.5, 0.75))], 0.13, 0.042), gear=True)
    y, rx, ry = F["section"](0.55)
    slashes(m, "Body", (rx * 0.98, y + 0.10, 0.45), (0, -1, 0.5), (0, 0.4, 1), (1, 0.2, 0), 3, 0.95, 0.22)
    charm(m, "Body", low + A((0.42, 0.05, 0.05)), 1.1)
    # the door it came out of, on its back like a saddle
    Q = K.euler(x=-86, z=0)
    top = A((0, y + ry + 0.30, 0.38))
    d = plate("wood", [(-0.72, -1.15), (0.72, -1.15), (0.72, 1.15), (-0.72, 1.15)], t=0.075, edge="wood2", edge_w=0.14)
    for v in (-0.52, 0.48):
        d = d + plate("wood2", [(-0.42, v - 0.34), (0.42, v - 0.34), (0.42, v + 0.34), (-0.42, v + 0.34)], at=(0, 0, -0.10), t=0.03, box=0)
    d = d + blob("trim", (0.52, -0.05, -0.17), (0.09, 0.09, 0.08), seg=(4, 7), box=0) + plate("trim", [(-0.10, 0.85), (0.10, 0.85), (0.10, 1.02), (-0.10, 1.02)], at=(0, 0, -0.12), t=0.02, box=0)
    m.add("Body", d.turn(K.euler(x=90)).move(top), rank=4, gear=True)
    for z in (-0.35, 0.95):
        y2, rx2, ry2 = F["section"](z)
        P = [A((math.sin(q) * (rx2 + 0.10), y2 + math.cos(q) * (ry2 + 0.10) + (0.12 if abs(q) < 0.5 else 0), z)) for q in [math.pi * 2 * i / 12 for i in range(13)]]
        m.add("Body", chain("metal", P, 0.13, 0.042), rank=4, gear=True)


def threecount(m, F):
    """a bull that counts to three. One horn is a stump in a brass cap; three stripes down its face"""
    # (its banner has three stripes on it, no skull; no skulls on its belt either)
    cut(m, {"Torso"}, {"bone", "dark"})
    recolor(m, skin=(78, 62, 66), torso=(44, 62, 108), belly=(44, 62, 108), sleeve=(44, 62, 108), legs=(58, 54, 70), cloth=(40, 78, 160), cloth2=(214, 220, 236), plume=(40, 78, 160), metal=(126, 134, 156), trim=(230, 176, 78), horn=(228, 214, 184), eye=(255, 176, 60), glow=(255, 176, 60), fur=(190, 180, 170), leather=(92, 62, 48), foot=(72, 58, 54), hair=(52, 42, 48), paint=(246, 244, 236))
    c, r = F["headc"], F["headr"]
    cut(m, {"Head"}, {"bone", "horn"}, lambda p: p[0] < -0.95 * r and p[1] > c[1] - 0.1 * r)
    b = c + A((-1.02, 0.50, 0.10)) * r
    m.add("Head", lathe("trim", [(-0.24, 0.25), (0.12, 0.27), (0.20, 0.20)], n=8, R=K.rotm("z", 78), at=b, box=0.4) + ring("metal", b + A((-0.02, 0, 0)), 0.27, 0.045, n=10, axis=(1, 0.2, 0)), gear=True)
    # three stripes of white paint down the face
    for i in (-1, 0, 1):
        m.add("Head", limb("paint", [c + A((0.30 * i, 0.74, -0.70)) * r, c + A((0.26 * i, 0.34, -1.10)) * r, c + A((0.20 * i, -0.02, -1.42)) * r], [(0.075, 0.03), (0.085, 0.045), (0.03, 0.03)], n=5, sq=0, box=0))
    flag = [p for j, g, *_ in m.pieces if j == "Torso" for f, s in zip(g.f, g.s) if s == "plume" for p in [sum(g.v[i] for i in f) / len(f)] if p[1] > c[1] + r]
    if flag:
        q = sum(flag) / len(flag)
        for i in (-1, 0, 1):
            m.add("Torso", limb("paint", [q + A((0.34 * i + 0.10, 0.62, 0)), q + A((0.34 * i - 0.10, -0.42, 0))], [(0.075, 0.10)] * 2, n=4, sq=0.6, box=0), gear=True)
    # three knots of rope round the chest, one for each count
    W.beads(m, "trim", "glow", n=9, drop=0.34)
    f = W.front(m, 0.60, 0.0, 0.22)
    slashes(m, W.CJ(m), f + A((0.35, 0.1, 0)), (0.5, -1, 0), (1, 0.2, 0), (0, 0, -1), 3, 1.25, 0.28, 0.06)
    charm(m, W.CJ(m), W.front(m, 0.42, -0.62, 0.25), 1.5)
    # (at B: a bell off a tower, on its back, and a fourth stripe nobody has heard it count)
    p = W.rear(m, 0.70, 0, 0.75)
    m.add(W.CJ(m), lathe("trim", [(-0.85, 0.86), (-0.72, 0.74), (-0.2, 0.52), (0.42, 0.40), (0.58, 0.18)], n=10, at=p, box=1.0) + ring("trim", p + A((0, 0.72, 0)), 0.16, 0.06, n=8, axis=(0, 0, 1)) + ring("metal", p + A((0, -0.62, 0)), 0.72, 0.06, n=12, axis=(0, 1, 0)), rank=4, gear=True)
    m.add("Head", spike("glow", b + A((-0.12, 0.05, 0)), b + A((-1.05, 0.95, -0.35)), 0.17, n=5, bend=(-0.25, -0.18, 0), box=0.3), rank=4)


def thankyou(m, F):
    """a troll in a good coat too small for it, a top hat, and a sack of everything it said thank you for"""
    drop(m, lambda j, s, e: s & {"moss", "leaf", "cap", "stem", "leather"} or (e and s <= {"cloth"}))
    PLUM, PL2 = (118, 48, 84), (88, 34, 64)
    recolor(m, skin=(158, 150, 142), torso=PLUM, sleeve=PLUM, belly=(226, 178, 74), legs=(62, 58, 76), foot=(158, 150, 142), hair=(240, 234, 220), eye=(120, 230, 200), glow=(120, 230, 200), cloth=PLUM, cloth2=PL2, cloth3=(196, 164, 112), metal=(210, 206, 214), trim=(240, 196, 88), claw=(236, 226, 200), wood=(134, 88, 56), belt=(92, 60, 44), hatc=(44, 36, 56))
    drop(m, lambda j, s, e: j == "Head" and s == {"hair"})
    c, r = F["headc"], F["headr"]
    # the hat: tall, bent, a card in its band
    h = lathe("hatc", [(0, 1.22), (0.08, 1.24), (0.10, 0.74), (0.62, 0.70), (1.30, 0.80), (1.36, 0.74)], n=12, box=1.0) + band("ribbon", (0, 0.26, 0), 0.76, 0.76, 0.24, 0.03, n=12, box=0) + plate("bone", [(-0.15, 0.10), (0.17, 0.10), (0.17, 0.56), (-0.15, 0.56)], at=(0.36, 0, -0.80), t=0.02, box=0)
    m.add("Head", h.scale(r * 0.92).turn(K.euler(x=-6, z=9)).move(c + A((0.04, 0.72, 0.06)) * r), gear=True)
    # a mustache with manners, and one eyeglass
    for s in (1, -1):
        m.add("Head", limb("hair", [c + A((s * 0.06, -0.20, -1.12)) * r, c + A((s * 0.55, -0.34, -1.10)) * r, c + A((s * 1.02, -0.06, -0.86)) * r], [(0.11, 0.09), (0.12, 0.08), (0.02, 0.02)], n=5, sq=0, box=0.3))
    m.add("Head", ring("trim", c + A((0.36, 0.20, -0.98)) * r, 0.24 * r, 0.035, n=12, axis=(0.1, 0, 1)) + chain("trim", [c + A((0.60, 0.12, -0.95)) * r, c + A((0.86, -0.35, -0.8)) * r, c + A((0.70, -0.85, -0.6)) * r], 0.045, 0.014), gear=True)
    # tails, lapels, a bow, buttons that don't meet
    W.cape(m, "cloth", L=2.6, w=0.72, rag=0.0, trim="cloth2", clasp=None, flare=0.35)
    for s in (1, -1):
        a, b_, d = W.front(m, 0.97, s * 0.34, 0.10), W.front(m, 0.60, s * 0.52, 0.12), W.front(m, 0.28, s * 0.66, 0.10)
        m.add(W.CJ(m), limb("cloth2", [a, b_, d], [(0.16, 0.05), (0.26, 0.06), (0.10, 0.05)], n=5, sq=0, box=0.4), gear=True)
        m.add(W.CJ(m), tuft("ribbon", W.front(m, 0.98, 0, 0.22), (s, 0.12, -0.1), 0.52, 0.42, 0.05, thick=0.4), gear=True)
    m.add(W.CJ(m), blob("ribbon", W.front(m, 0.98, 0, 0.26), 0.12, seg=(4, 6), box=0), gear=True)
    for u in (0.24, 0.42, 0.60):
        m.add("Torso", blob("trim", W.front(m, u, 0.0, 0.05), (0.09, 0.09, 0.05), seg=(4, 7), box=0), gear=True)
    # the sack, and what sticks out of it
    W.sack(m, 0.95, "cloth3")
    p = W.rear(m, 0.94, 0, 0.55)
    m.add(W.CJ(m), limb("trim", [p + A((-0.35, 0, 0)), p + A((-0.55, 1.0, 0.1))], 0.06, n=5, box=0.2) + lathe("trim", [(0, 0.05), (0.10, 0.22), (0.16, 0.20)], n=7, at=p + A((-0.55, 0.95, 0.1)), box=0) + lathe("metal", [(-0.09, 0.32), (0.09, 0.32)], n=12, R=K.rotm("x", 90), at=p + A((0.32, 0.42, 0.12)), box=0.2) + lathe("bone", [(-0.11, 0.26), (0.02, 0.26)], n=12, R=K.rotm("x", 90), at=p + A((0.32, 0.42, 0.06)), box=0), gear=True)
    slashes(m, "ArmL", A((-F["sh"][0], F["sh"][1] - 0.7, F["sh"][2] - 0.52)), (0.2, -1, 0), (1, 0, 0), (0, 0, -1), 3, 0.95, 0.2)
    charm(m, W.CJ(m), W.front(m, 0.55, 0.62, 0.22), 1.2)
    # (at B: a second sack and a street lamp)
    q = W.rear(m, 0.50, 0, 0.5)
    for s in (1, -1):
        m.add(W.CJ(m), blob("cloth3", q + A((s * 1.35, -0.1, 0.1)), (0.72, 0.80, 0.66), seg=(5, 8), k=2.3, jag=0.06, seed=7 + s) + band("belt", q + A((s * 1.35, 0.66, 0.1)), 0.26, 0.26, 0.16, 0.04, n=7, box=0), rank=4, gear=True)
    m.add(W.CJ(m), limb("hatc", [q + A((0.9, -0.6, 0.55)), q + A((1.25, 3.1, 0.75))], 0.09, n=6, box=0.6) + lathe("glow", [(0, 0.16), (0.42, 0.24)], n=6, at=q + A((1.26, 3.05, 0.75)), box=0.3) + lathe("hatc", [(0, 0.34), (0.22, 0.06)], n=6, at=q + A((1.28, 3.48, 0.75)), box=0), rank=4, gear=True)


def shears(m, F):
    """a mantis that sews. Pale, small round glasses, red thread, a bun with two needles in it"""
    recolor(m, skin=(222, 212, 206), skin2=(190, 150, 160), claw=(196, 206, 226), accent=(196, 60, 76), eye=(70, 214, 190), glow=(70, 214, 190), cloth=(84, 52, 104), cloth2=(196, 60, 76), dark=(38, 30, 44), hair=(150, 144, 160), metal=(196, 206, 226), trim=(232, 184, 92))
    drop(m, lambda j, s, e: j == "Head" and s <= {"cloth", "cloth2", "dark"})
    m.solid.add("claw")
    c, r = F["headc"], F["headr"]
    for s in (1, -1):
        m.add("Head", ring("trim", c + A((s * 0.46, 0.18, -0.80)) * r, 0.36 * r, 0.035, n=14, axis=(s * 0.5, 0, 1)), gear=True)
    m.add("Head", limb("trim", [c + A((0.14, 0.22, -1.0)) * r, c + A((-0.14, 0.22, -1.0)) * r], 0.03, n=4, box=0), gear=True)
    b = c + A((0, 1.0, 0.35)) * r
    m.add("Head", blob("hair", b, (0.34, 0.30, 0.34), seg=(5, 8), jag=0.05, seed=3, box=0.6) + blob("hair", c + A((0, 0.62, 0.12)) * r, (0.42, 0.24, 0.42), seg=(4, 8), box=0))
    for s in (1, -1):
        m.add("Head", limb("metal", [b + A((-s * 0.35, -0.12, 0.05)), b + A((s * 0.62, 0.45, 0.0))], [0.035, 0.022], n=5, sq=0, box=0) + blob("cloth2", b + A((s * 0.66, 0.48, 0)), 0.09, seg=(4, 6), box=0), gear=True)
    # a shawl, a tape measure round the neck, spools down the back
    n = A(F["neckp"])
    for s in (1, -1):
        T = [n + A((s * x, y, z)) for x, y, z in ((0.05, 0.02, 0.42), (0.34, 0.0, 0.26), (0.44, -0.04, -0.05), (0.30, -0.08, -0.34))]
        m.add("Body", cloth("cloth", T, 0.95, 0.30, 0.25, out=(s, 0, 0), trim="cloth2", trim_h=0.12, rows=2), gear=True)
        m.add("Body", limb("tape", [n + A((s * 0.12, 0.08, -0.36)), n + A((s * 0.24, -0.45, -0.52)), n + A((s * 0.18, -1.10, -0.50))], [(0.07, 0.02)] * 3, n=4, sq=0, box=0), gear=True)
    w, e = A(F["wst"]), A(F["abend"])
    for i, u in enumerate((0.18, 0.42, 0.66)):
        p = lerp(w, e, u) + A((0, 0.52 - 0.05 * i, 0))
        col = ("cloth2", "trim", "cloth")[i]
        m.add("Abdomen", lathe("wood", [(-0.28, 0.24), (-0.22, 0.24), (-0.20, 0.10), (0.20, 0.10), (0.22, 0.24), (0.28, 0.24)], n=10, R=K.rotm("z", 90), at=p, box=0.3) + lathe(col, [(-0.19, 0.19), (0.19, 0.19)], n=10, R=K.rotm("z", 90), at=p, box=0.3), gear=True)
        m.add("Abdomen", limb("cloth2" if i == 0 else col, [p + A((0.1, 0.1, 0.1)), p + A((0.38, -0.3, 0.4)), p + A((0.3, -1.0, 0.75))], 0.018, n=4, sq=0, box=0), gear=True)
    slashes(m, "Abdomen", lerp(w, e, 0.40) + A((0.44, 0.10, 0)), (0, -0.6, 1), (0, 1, 0.3), (1, 0.2, 0), 3, 0.85, 0.17)
    charm(m, "Body", n + A((-0.36, -0.42, -0.50)), 0.9)
    # (at B: a skirt of banners, each from somebody's guild)
    y = F["y"]
    for i, (s, z) in enumerate(((1, -0.15), (-1, -0.15), (1, 0.42), (-1, 0.42))):
        x = 0.42
        T = [A((s * x, y + 0.12, z + q)) for q in (-0.24, 0.0, 0.24)]
        m.add("Body", cloth(("cloth2", "trim", "cloth", "cloth2")[i], T, 1.15, 0.40, 0.4, out=(s, 0, 0), trim="bone", trim_h=0.08, rows=2, seed=i), rank=4, gear=True)
    m.add("Body", ring("cloth2", n + A((0, -0.05, 0.05)), 0.52, 0.045, n=14, axis=(0, 1, 0.1)), rank=4, gear=True)


def sayagain(m, F):
    """a crow with a gramophone's horn on its back. It plays you back to yourself"""
    recolor(m, skin=(44, 46, 72), skin2=(226, 224, 232), hair=(58, 62, 98), wing=(36, 38, 62), wing2=(110, 112, 160), claw=(206, 158, 74), leg=(206, 158, 74), eye=(255, 210, 90), glow=(255, 210, 90), trim=(232, 178, 82), metal=(150, 112, 62), dark=(24, 22, 34), wood=(120, 66, 44))
    c, r = F["headc"], F["headr"]
    b = A(F["body"])
    # one eye behind a round of white cloth
    cut(m, {"Head"}, {"eye"}, lambda p: p[0] < 0)
    m.add("Head", blob("bone", c + A((-0.62, 0.14, -0.30)) * r, (0.10, 0.17, 0.17), seg=(4, 7), box=0) + ring("bone", c + A((0, 0.12, 0.02)) * r, r * 1.02, 0.035, n=12, axis=(0.32, 1, 0.12), w=0.05), gear=True)
    # the box and the horn
    p = b + A((0, 0.42, 0.10))
    m.add("Body", block("wood", p + A((0, 0.12, 0)), (0.56, 0.30, 0.56), 0.04) + band("trim", p + A((0, 0.0, 0)), 0.30, 0.30, 0.06, 0.02, n=4, sq=1.0, box=0) + lathe("dark", [(0, 0.25), (0.04, 0.25)], n=12, at=p + A((0, 0.28, 0)), box=0), gear=True)
    neck = [p + A((0, 0.30, 0.18)), p + A((0, 0.62, 0.36)), p + A((0, 0.98, 0.20)), p + A((0, 1.20, -0.22)), p + A((0, 1.30, -0.62))]
    m.add("Body", limb("trim", neck, [0.05, 0.07, 0.11, 0.24, 0.52], n=9, sq=0, cap=(0, 0), box=0.8, mid=1) + ring("metal", neck[-1] + A((0, 0.0, -0.02)), 0.53, 0.05, n=14, axis=(0, 0.2, -1)) + limb("dark", [neck[-1] + A((0, 0, 0.02)), neck[-1] + A((0, 0.02, -0.03))], [0.40, 0.46], n=9, sq=0, cap=(0, 0), box=0), gear=True)
    m.add("Body", limb("belt", [b + A((0.44, 0.1, -0.1)), b + A((0, -0.50, -0.12)), b + A((-0.44, 0.1, -0.1))], [(0.06, 0.03)] * 3, n=4, box=0) if "belt" in m.slots else limb("leather", [b + A((0.44, 0.1, -0.1)), b + A((0, -0.50, -0.12)), b + A((-0.44, 0.1, -0.1))], [(0.06, 0.03)] * 3, n=4, box=0), gear=True)
    slashes(m, "Body", b + A((0.40, -0.02, 0.25)), (0, -1, 0.5), (0, 0.4, 1), (1, 0, 0), 3, 0.42, 0.11, 0.03)
    charm(m, "Head", c + A((0.0, -0.55, -1.3)) * r, 0.62)
    # (at B: records round its neck, and a second, smaller horn)
    for i, a in enumerate((-50, 0, 50)):
        q = b + A((math.sin(math.radians(a)) * 0.40, -0.10 - 0.12 * math.cos(math.radians(a)), -0.44))
        m.add("Body", lathe("dark", [(-0.012, 0.21), (0.012, 0.21)], n=12, R=K.rotm("x", 84), at=q, box=0) + lathe("trim", [(-0.02, 0.07), (0.02, 0.07)], n=8, R=K.rotm("x", 84), at=q, box=0), rank=4, gear=True)
    for s in (1, -1):
        m.add("Body", limb("trim", [p + A((s * 0.25, 0.2, 0.1)), p + A((s * 0.55, 0.55, 0.12)), p + A((s * 0.92, 0.72, -0.12))], [0.04, 0.09, 0.27], n=8, sq=0, cap=(0, 0), box=0.4, mid=1), rank=4, gear=True)


def doorstep(m, F):
    """a tortoise with a house on its back. There is a light in the window"""
    drop(m, lambda j, s, e: j == "Body" and s and s <= {"wood", "leaf", "stone"})
    recolor(m, skin=(96, 122, 126), skin2=(176, 184, 170), shell=(120, 98, 84), shell2=(88, 70, 64), moss=(104, 152, 84), eye=(255, 206, 110), glow=(255, 214, 120), claw=(70, 66, 70), wall=(234, 216, 180), wood=(104, 66, 50), roof=(178, 66, 58), roof2=(134, 46, 46), stone=(150, 146, 146), door=(48, 112, 118))
    y = F["shc"][1] + F["shh"] * 0.80
    z0 = 0.10
    X0, Z0, H = 0.82, 0.92, 0.98
    c = A((0, y + H / 2, z0))
    m.add("Body", block("wall", c, (X0 * 2, H, Z0 * 2), 0.03), gear=True)
    for sx in (1, -1):
        for sz in (1, -1):
            m.add("Body", block("wood", c + A((sx * X0, 0, sz * Z0)), (0.13, H + 0.04, 0.13), 0.02, box=0.2), gear=True)
    # the roof: two slopes with an edge, a chimney
    top, e = y + H + 0.92, y + H - 0.10
    for s in (1, -1):
        for k, (u0, u1, sl) in enumerate(((0.0, 0.36, "roof"), (0.33, 0.70, "roof2"), (0.66, 1.06, "roof"))):
            a, b_ = A((0, top, 0)), A((s * (X0 + 0.30), e, 0))
            p0, p1 = lerp(a, b_, u0), lerp(a, b_, u1)
            n = unit(A((s * (top - e), X0 + 0.30, 0)))
            pts = [q + n * d + A((0, 0, zz)) for q, d in ((p0, 0.0), (p0, 0.08), (p1, 0.02), (p1, 0.14)) for zz in (z0 - Z0 - 0.24, z0 + Z0 + 0.24)]
            m.add("Body", hull(sl, pts, box=0.9 if k == 1 else 0.3), gear=True)
    for sz in (1, -1):
        m.add("Body", hull("wall", [A((x, yy, z0 + sz * (Z0 - 0.02 + q))) for q in (0, 0.03) for x, yy in ((X0, y + H), (-X0, y + H), (0, top - 0.10))], box=0.3), gear=True)
    m.add("Body", block("stone", (0.48, top + 0.05, z0 + 0.42), (0.34, 0.95, 0.34), 0.03) + block("roof2", (0.48, top + 0.54, z0 + 0.42), (0.44, 0.10, 0.44), 0.02, box=0), gear=True)
    # the front: a door, a step, a window with somebody home, a lamp
    f = z0 - Z0 - 0.02
    m.add("Body", plate("door", [(-0.24, 0), (0.24, 0), (0.24, 0.72), (0, 0.84), (-0.24, 0.72)], at=(-0.32, y + 0.02, f), t=0.04, edge="wood", edge_w=0.07) + blob("trim", (-0.16, y + 0.36, f - 0.08), 0.045, seg=(3, 6), box=0) + block("stone", (-0.32, y - 0.02, f - 0.18), (0.70, 0.12, 0.40), 0.03, box=0.3), gear=True)
    for at, u in (((0.40, y + 0.52, f - 0.01), (1, 0, 0)), ((X0 + 0.02, y + 0.52, z0 + 0.05), (0, 0, 1)), ((-X0 - 0.02, y + 0.52, z0 + 0.05), (0, 0, -1))):
        w = plate("glow", [(-0.24, -0.24), (0.24, -0.24), (0.24, 0.24), (-0.24, 0.24)], at=at, u=u, t=0.03, box=0.3)
        o = unit(np.cross(A(u), A((0, 1, 0))))
        o = -o if o @ (A(at) - c) < 0 else o
        for a, b_ in (((-0.27, 0), (0.27, 0)), ((0, -0.27), (0, 0.27)), ((-0.27, -0.27), (0.27, -0.27)), ((-0.27, 0.27), (0.27, 0.27)), ((-0.27, -0.27), (-0.27, 0.27)), ((0.27, -0.27), (0.27, 0.27))):
            w = w + limb("wood", [A(at) + A(u) * a[0] + A((0, a[1], 0)) + o * 0.05, A(at) + A(u) * b_[0] + A((0, b_[1], 0)) + o * 0.05], 0.035, n=4, box=0)
        m.add("Body", w, gear=True)
    m.add("Body", limb("wood", [(0.02, y + 0.86, f), (0.02, y + 0.92, f - 0.26)], 0.03, n=4, box=0) + lathe("glow", [(-0.12, 0.07), (0.06, 0.09), (0.10, 0.03)], n=6, at=(0.02, y + 0.76, f - 0.26), box=0), gear=True)
    slashes(m, "Body", (F["shw"] * 0.90, F["shc"][1] + 0.55, -0.35), (0, -1, 0.6), (0, 0.5, 1), (1, 0.3, 0), 3, 0.85, 0.2)
    charm(m, "Body", (0.68, y + 0.95, f - 0.12), 0.8)
    # (at B: the shed, the fence and the mailbox of three other houses)
    q = A((0, y - 0.10, z0 + Z0 + 0.55))
    m.add("Body", block("wall", q + A((0, 0.36, 0)), (1.0, 0.72, 0.8), 0.03) + hull("roof2", [q + A((x, yy, zz)) for zz in (-0.45, 0.5) for x, yy in ((0.62, 0.70), (-0.62, 0.70), (0, 1.20))]) + plate("glow", [(-0.15, 0.2), (0.15, 0.2), (0.15, 0.5), (-0.15, 0.5)], at=q + A((0, 0, 0.42)), u=(-1, 0, 0), t=0.03, box=0), rank=4, gear=True)
    for s in (1, -1):
        for i in range(5):
            z = -0.95 + 0.48 * i
            m.add("Body", plate("bone", [(-0.07, 0), (0.07, 0), (0.07, 0.46), (0, 0.58), (-0.07, 0.46)], at=(s * (F["shw"] * 0.80), y - 0.42, z), u=(0, 0, 1), t=0.03, box=0.15), rank=4, gear=True)
        m.add("Body", limb("bone", [(s * F["shw"] * 0.80, y - 0.18, -1.05), (s * F["shw"] * 0.80, y - 0.18, 1.08)], 0.035, n=4, box=0.1), rank=4, gear=True)


def sevenlights(m, F):
    """a white stag with seven candles in its horns. It bows first"""
    drop(m, lambda j, s, e: j in ("Whirl1", "Sway1", "Sway2"))
    recolor(m, skin=(222, 220, 230), skin2=(246, 244, 248), hair=(238, 236, 244), horn=(56, 48, 62), hoof=(48, 42, 54), cloth=(38, 34, 52), cloth2=(80, 60, 110), trim=(222, 178, 96), rune=(255, 196, 96), glow=(255, 196, 96), eye=(255, 176, 70), dark=(34, 30, 40), wax=(244, 236, 214), flame=(255, 150, 52), hot=(255, 236, 170), accent=(222, 178, 96))
    c, r = F["headc"], F["headr"]
    # where the horns end: the highest points of it, spread out
    pts = [p for j, g, *_ in m.pieces if j == "Head" for f, s in zip(g.f, g.s) if s == "horn" for p in [g.v[i] for i in f]]
    spots = []
    for p in sorted(pts, key=lambda q: -q[1]):
        if p[0] >= -0.02 and all(np.linalg.norm(p - q) > 0.50 for q in spots):
            spots.append(p)
        if len(spots) == 3:
            break
    for p in spots:
        for s in (1, -1):
            m.add("Head", candle((s * p[0], p[1] - 0.03, p[2]), 0.42, 0.105), gear=True)
    m.add("Head", candle(c + A((0, 0.98, 0.10)) * r, 0.52, 0.13), gear=True)
    # wax run down the horns; a black veil, a long black cloth with a bright hem
    for p in spots[:2]:
        for s in (1, -1):
            q = A((s * p[0], p[1], p[2]))
            m.add("Head", limb("wax", [q, q + A((-s * 0.03, -0.32, 0.02)), q + A((-s * 0.10, -0.62, 0.03))], [0.07, 0.05, 0.015], n=4, sq=0, box=0), gear=True)
    for s in (1, -1):
        T = [c + A((s * x, y_, z)) * r for x, y_, z in ((0.10, 0.92, -0.35), (0.62, 0.70, -0.05), (0.66, 0.42, 0.55))]
        m.add("Head", cloth("cloth", T, 1.15, 0.12, 0.35, out=(s, 0, 0), trim="cloth2", trim_h=0.09, rows=2), gear=True)
    y, rx, ry = F["section"](0.0)
    for s in (1, -1):
        T = [A((s * (rx * 0.55 + 0.05), y + ry * 0.86, z)) for z in (-0.75, -0.25, 0.3, 0.85, 1.2)]
        m.add("Body", cloth("cloth", T, 1.75, 0.22, 0.30, out=(s, 0, 0), trim="trim", trim_h=0.10, rows=3), gear=True)
    slashes(m, "Neck", lerp(A(F["head"]), c, 0.45) + A((0.30, 0.0, -0.12)), (0.1, -1, -0.2), (0, 0.2, 1), (1, 0, -0.2), 3, 0.75, 0.17)
    charm(m, "Head", c + A((0.75, 1.15, 0.0)) * r, 0.9)
    # (at B: more lights than seven. They are not its own)
    for i, z in enumerate((-0.55, 0.15, 0.80)):
        m.add("Body", candle((0.16 * (-1) ** i, y + ry + 0.02, z), 0.40 + 0.1 * (i % 2), 0.12), rank=4, gear=True)
    n = lerp(A(F["head"]), c, 0.6)
    m.add("Neck", ring("trim", n + A((0, -0.1, 0.05)), 0.46, 0.05, n=14, axis=(0, 1, -0.4)), rank=4, gear=True)


def raincoat(m, F):
    """a toad in somebody's yellow raincoat. It is always raining when it comes"""
    drop(m, lambda j, s, e: s & {"cap", "stem", "leaf"})
    Y1, Y2 = (252, 200, 56), (222, 160, 34)
    recolor(m, skin=(84, 128, 132), skin2=(206, 222, 200), wart=(120, 168, 160), eye=(255, 160, 60), glow=(255, 160, 60), gum=(226, 120, 132), coat=Y1, coat2=Y2, metal=(196, 204, 214), trim=(240, 244, 248), cloth=(214, 60, 58), wood=(128, 84, 56))
    c, r = F["headc"], F["headr"]
    # the coat over its back, open in front, one button left
    m.add("Body", blob("coat", (0, 1.28, 0.36), (1.12, 0.98, 1.10), seg=(7, 12), k=2.4, flat=-0.42, box=1.0), gear=True)
    for s in (1, -1):
        m.add("Body", limb("coat2", [(s * 0.82, 2.0, -0.30), (s * 1.06, 1.35, -0.44), (s * 1.02, 0.78, -0.40)], [(0.07, 0.05)] * 3, n=5, box=0), gear=True)
        m.pair("Arm", G()) if False else None
    m.add("Body", ring("coat2", (0, 0.88, 0.36), 1.10, 0.06, n=16, axis=(0, 1, 0), w=0.08), gear=True)
    m.pair("Arm", limb("coat", [(0.62, 1.24, -0.30), (0.88, 0.84, -0.66)], [0.34, 0.36], n=8, box=0.6) + ring("coat2", (0.89, 0.82, -0.68), 0.36, 0.05, n=10, axis=(0.4, -1, -0.8)), gear=True)
    # the hood, down over its brow between the eyes, and a rain hat's brim
    m.add("Head", blob("coat", c + A((0, 0.40, 0.42)) * r, (r * 0.98, r * 0.72, r * 0.86), seg=(6, 11), k=2.4, flat=-0.25, box=0.8), gear=True)
    m.add("Head", limb("coat2", [c + A((-1.0, 0.30, -0.06)) * r, c + A((-0.62, 0.98, -0.30)) * r, c + A((0, 1.06, -0.42)) * r, c + A((0.62, 0.98, -0.30)) * r, c + A((1.0, 0.30, -0.06)) * r], [(0.06, 0.14)] * 5, n=5, ref=(0, 1, 0), box=0), gear=True)
    for i, yy in enumerate((1.62, 1.28, 0.96)):
        m.add("Body", blob("trim", (1.08 - 0.02 * i, yy, -0.36), (0.06, 0.09, 0.09), seg=(3, 7), box=0), gear=True)
    # the umbrella stuck through the coat, inside out
    b, d = A((-0.35, 1.95, 0.75)), unit(A((-0.42, 1.0, 0.45)))
    t = b + d * 1.55
    g = limb("wood", [b - d * 0.3, t], 0.045, n=5, box=0.4)
    for i in range(7):
        a = i * 0.8976
        o = unit(np.cross(d, A((math.cos(a), 0.1, math.sin(a)))))
        o2 = unit(np.cross(d, A((math.cos(a + 0.8976), 0.1, math.sin(a + 0.8976)))))
        e0, e1 = t + o * 0.80 + d * (0.42 if i % 3 else -0.05), t + o2 * 0.80 + d * (0.42 if (i + 1) % 3 else -0.05)
        g = g + G([t, e0, e1, t - d * 0.02, e0 - d * 0.03, e1 - d * 0.03], [[0, 1, 2], [3, 5, 4], [0, 2, 1], [3, 4, 5]], ["cloth" if i % 2 else "trim"] * 4, [1, 0.8, 1, 0.8]) + limb("metal", [t, e0], 0.018, n=4, box=0)
    m.add("Body", g, gear=True)
    slashes(m, "Head", c + A((0.62, -0.30, -0.62)) * r, (0.2, -1, 0), (1, 0.1, 0.4), (0.5, 0, -1), 3, 0.62, 0.16)
    charm(m, "Body", (0.92, 0.86, -0.52), 0.85)
    # (at B: four more umbrellas, and a road sign it has bitten)
    for i, (x, z, l) in enumerate(((0.55, 0.75, 1.5), (0.1, 1.05, 1.8), (-0.75, 0.35, 1.2))):
        p = A((x, 2.0, z))
        q = unit(A((x * 0.6, 1.0, z * 0.5)))
        m.add("Body", limb("wood", [p - q * 0.2, p + q * l], 0.045, n=5, box=0.2) + lathe(("coat2", "cloth", "trim")[i], [(0.0, 0.16), (0.22, 0.15), (0.75, 0.02)], n=7, R=K.basis(q), at=p + q * (l - 0.5), box=0.2), rank=4, gear=True)
    m.add("Body", limb("metal", [(0.7, 1.5, 0.9), (1.35, 3.0, 1.0)], 0.05, n=5, box=0.3) + plate("cloth", [(-0.42, -0.36), (0.42, -0.36), (0.0, 0.40)], at=(1.38, 3.05, 0.93), t=0.03, edge="trim", edge_w=0.09, box=0.4), rank=4, gear=True)


def nobody(m, F):
    """armor with nobody in it: you see through where arms should be. It salutes"""
    drop(m, lambda j, s, e: (j in ("ArmR", "ArmL", "ForeR", "ForeL", "LegR", "LegL") and not e and s <= {"sleeve", "skin", "legs", "glow"}) or (j == "Head" and "plume" in s))
    recolor(m, metal=(208, 214, 230), edge=(240, 244, 252), trim=(86, 112, 196), skin=(22, 24, 42), torso=(22, 24, 42), belly=(22, 24, 42), legs=(22, 24, 42), foot=(150, 156, 176), cloth=(52, 78, 168), cloth2=(40, 58, 130), plume=(52, 78, 168), glow=(150, 200, 255), eye=(150, 200, 255), flame=(110, 160, 255), flame2=(206, 230, 255), belt=(70, 60, 74), leather=(70, 60, 74), shield=(52, 78, 168))
    c, r = F["headc"], F["headr"]
    # the visor is up. Inside: only a small light
    cut(m, {"Head"}, {"eye"})
    m.add("Head", gem("glow", c + A((0, 0.02, -0.55)) * r, 0.22, 0.40, 0.2, n=6, box=0))
    m.add("Head", ring("dark", c + A((0, 0.0, -0.92)) * r, 0.30 * r, 0.05, n=12, axis=(0, 0, 1)) + limb("metal", [c + A((-0.62, 0.92, -0.62)) * r, c + A((0, 1.08, -1.05)) * r, c + A((0.62, 0.92, -0.62)) * r], [(0.05, 0.22)] * 3, n=5, ref=(0, 1, 0), box=0.3), gear=True)
    # one torn plume, a torn blue cape, a medal
    for i in range(4):
        m.add("Head", tuft("plume", c + A((0, 1.0 - 0.12 * i, 0.10 + 0.22 * i)) * r, (0, 0.8 - 0.35 * i, 1), 0.95 - 0.10 * i, 0.24, 0.55), gear=True)
    W.cape(m, "cloth", L=3.1, w=1.0, rag=0.55, trim=None, flare=0.40)
    m.add("Torso", cloth("cloth", [W.front(m, 0.04, x, 0.16) for x in (-0.42, 0, 0.42)], 1.45, 0.08, 0.4, trim="edge", trim_h=0.08, rows=2), gear=True)
    f = W.front(m, 0.74, 0.46, 0.16)
    m.add(W.CJ(m), tuft("ribbon", f + A((0, 0.22, 0)), (0, -1, 0), 0.40, 0.16, 0) + lathe("gold", [(-0.03, 0.15), (0.03, 0.15)], n=8, R=K.rotm("x", 90), at=f + A((0, -0.20, -0.02)), box=0), gear=True)
    # (small lights where the joints were)
    m.jpair and m.pair("Fore", gem("glow", A(F["el"]) + A((0, 0.05, 0)), 0.16, 0.30, n=5, box=0))
    slashes(m, W.CJ(m), W.front(m, 0.56, -0.15, 0.24), (0.55, -1, 0), (1, 0.3, 0), (0, 0, -1), 3, 1.0, 0.2)
    charm(m, "Torso", W.front(m, 0.05, -0.72, 0.22), 0.95)
    # (at B: four swords at its back, each somebody's)
    for i, a in enumerate((-52, -18, 18, 52)):
        p = W.rear(m, 0.66, 0, 0.28 + 0.03 * i)
        s = limb("leather", [(0, -0.25, 0), (0, 0.35, 0)], 0.06, n=5, box=0.1) + block("gold", (0, 0.38, 0), (0.52, 0.09, 0.12), 0.02, box=0.1)
        s = join([limb("metal", [(0, -2.0, 0), (0, 0.3, 0)], [(0.02, 0.02), (0.13, 0.035)], n=4, sq=0, box=0.4), s.move(0, 0.0, 0)])
        m.add(W.CJ(m), s.turn(K.rotm("z", a)).move(p + A((math.sin(math.radians(-a)) * 0.95, math.cos(math.radians(a)) * 0.95, 0))), rank=4, gear=True)


def tumbledown(m, F):
    """a puppet that cut its own strings and carries the bar they hung from. Everything about it is off the beat"""
    drop(m, lambda j, s, e: e and (s == {"rope"} or s == {"trim", "wood2"} or s == {"metal"}))
    recolor(m, wood=(226, 194, 146), wood2=(186, 146, 100), pale=(248, 236, 214), skin=(226, 194, 146), dark=(40, 32, 44), eye=(255, 214, 96), glow=(255, 214, 96), blush=(232, 88, 84), cloth=(206, 56, 70), cloth2=(60, 112, 190), metal=(150, 142, 150), trim=(240, 200, 96), rope=(240, 232, 214))
    c, r = F["headc"], F["headr"]
    ch, hip, sh = A(F["chest"]), A(F["hip"]), A(F["sh"])
    # half red, half blue, a big ruff, a paper crown with a corner gone
    m.add("Torso", limb("cloth", [hip + A((0.24, 0.15, 0)), ch + A((0.30, 0.35, 0))], [(0.34, 0.42), (0.42, 0.42)], n=8, box=0.6) + limb("cloth2", [hip + A((-0.24, 0.15, 0)), ch + A((-0.30, 0.35, 0))], [(0.34, 0.42), (0.42, 0.42)], n=8, box=0.6), gear=True)
    for i in range(3):
        m.add("Torso", blob("trim", hip + A((0, 0.32 + 0.34 * i, -0.46)), (0.09, 0.09, 0.05), seg=(4, 7), box=0), gear=True)
    m.add("Torso", K.ruff("pale", A(F["neck"]) + A((0, -0.06, 0)), 0.30, 0.30, (0, 0.10, 0.0001), 12, 0.46, 0.30, spread=0.96, axis=(0, 1, 0.001), droop=0.12), gear=True)
    for s, sl in ((1, "cloth2"), (-1, "cloth")):
        J = "ArmR" if s > 0 else "ArmL"
        m.add(J, lathe(sl, [(-0.42, 0.34), (-0.1, 0.42), (0.22, 0.26)], n=9, at=(s * sh[0], sh[1] - 0.05, 0), box=0.5), gear=True)
    k = r * 0.96
    for i in range(6):
        if i == 4:
            continue
        a = math.radians(60 * i + 30)
        a2 = math.radians(60 * i + 90)
        p0, p1 = c + A((math.sin(a) * k, r * 0.86, -math.cos(a) * k)), c + A((math.sin(a2) * k, r * 0.86, -math.cos(a2) * k))
        u = A((0, 0.30, 0))
        t = (p0 + p1) / 2 * 1.0 + A((0, 0.72 if i != 1 else 0.40, 0))
        o = unit((p0 + p1) / 2 - c) * 0.03
        m.add("Head", hull("trim", [p0 + o, p1 + o, p0 - o, p1 - o, p0 + u + o, p1 + u + o, p0 + u - o, p1 + u - o, t + o, t - o], box=0.15), gear=True)
    # one eye is a button
    cut(m, {"Head"}, {"eye"}, lambda p: p[0] < 0)
    e = c + A((-0.42, 0.10, -1.02)) * r
    m.add("Head", lathe("cloth2", [(-0.03, 0.17), (0.03, 0.17)], n=10, R=K.rotm("x", 90), at=e, box=0) + blob("dark", e + A((0.05, 0.05, -0.04)), 0.025, seg=(3, 5), box=0) + blob("dark", e + A((-0.05, -0.05, -0.04)), 0.025, seg=(3, 5), box=0))
    # the bar on its back, and the strings it cut
    p = ch + A((0.1, 0.55, 0.62))
    bar = limb("wood2", [(-1.25, 0, 0), (1.25, 0, 0)], [(0.10, 0.07)] * 2, n=5, box=0.6) + limb("wood2", [(0, 0, 0.06), (0, 1.5, 0.06)], [(0.10, 0.07)] * 2, n=5, box=0.4)
    m.add("Torso", bar.turn(K.rotm("z", 34)).move(p), gear=True)
    for s, L in ((1, 1.5), (-1, 1.1), (0.45, 1.9), (-0.5, 0.8)):
        q = p + K.rotm("z", 34) @ A((s * 1.15, -0.04, 0.0))
        m.add("Torso", limb("rope", [q, q + A((0.06, -L * 0.5, 0.10)), q + A((-0.05, -L, 0.04))], 0.022, n=4, sq=0, box=0), gear=True)
    slashes(m, "Torso", ch + A((0.30, 0.0, -0.46)), (0.4, -1, 0), (1, 0.2, 0), (0, 0, -1), 3, 0.62, 0.15)
    charm(m, "ForeL", A((-F["wr"][0], F["wr"][1] + 0.12, F["wr"][2] - 0.16)), 0.8)
    # (at B: other puppets' hands on its strings, and a crown over the crown)
    for s in (1, -1):
        q = p + K.rotm("z", 34) @ A((s * 0.75, 0, 0))
        for i, L in enumerate((1.1, 1.6)):
            q2 = q + A((s * 0.35 * i, -L, 0.12))
            m.add("Torso", limb("rope", [q, q2], 0.022, n=4, sq=0, box=0) + block("wood", q2 + A((0, -0.12, 0)), (0.22, 0.26, 0.10), 0.03, box=0.2) + join([limb("wood", [q2 + A((0.07 * t, -0.22, 0)), q2 + A((0.10 * t, -0.42, 0))], 0.035, n=4, box=0) for t in (-1, 0, 1)]), rank=4, gear=True)
    m.add("Head", ring("trim", c + A((0, 1.75, 0)) * r, 0.52, 0.06, n=12, axis=(0.15, 1, 0.1)) + join([spike("trim", c + A((0, 1.75, 0)) * r + A((math.sin(i * 1.047) * 0.52, 0, math.cos(i * 1.047) * 0.52)), c + A((0, 1.75, 0)) * r + A((math.sin(i * 1.047) * 0.66, 0.48, math.cos(i * 1.047) * 0.66)), 0.09, n=4, box=0) for i in range(6)]), rank=4, gear=True)


def nib(m, F):
    """a goblin with a cooking pot for a helmet and a towel for a cape. It means to be a king"""
    drop(m, lambda j, s, e: (j == "Head" and s <= {"hair", "bone", "leather"} and not ("eye" in s)) or (j == "ForeR" and "wood" in s) or (j == "ArmL" and "metal" in s))
    recolor(m, skin=(98, 176, 116), skin2=(176, 218, 150), eye=(255, 226, 70), glow=(255, 226, 70), metal=(170, 178, 192), cloth=(216, 62, 60), cloth2=(216, 62, 60), leather=(116, 78, 54), trim=(244, 196, 74), wood=(176, 126, 78), belt=(96, 66, 50), bone=(240, 232, 212), claw=(236, 228, 206), fur=(246, 240, 230))
    c, r = F["headc"], F["headr"]
    # the pot, its handle, the dent
    pot = lathe("metal", [(0.0, 1.02), (0.07, 1.06), (0.10, 0.98), (0.62, 0.92), (0.74, 0.70), (0.76, 0.0)], n=14, box=1.0) + limb("metal", [(0.98, 0.16, 0), (1.9, 0.34, 0.05)], [(0.09, 0.05), (0.13, 0.06)], n=6, box=0.4) + ring("dark", (1.86, 0.34, 0.05), 0.07, 0.03, n=8, axis=(0, 1, 0)) + blob("dark", (0, 0.42, -0.90), (0.22, 0.10, 0.10), seg=(3, 6), box=0, tone=1.6)
    m.add("Head", pot.scale(r * 0.92).turn(K.euler(x=8, z=-9)).move(c + A((0, 0.42, 0.04)) * r), gear=True)
    # a gold tooth in a wide grin
    m.add("Head", block("gold", c + A((0.26, -0.50, -1.02)) * r, (0.11, 0.17, 0.06), 0.01, box=0), gear=True)
    W.cape(m, "cloth", L=1.75, w=1.0, rag=0.0, trim="trim", clasp=None, flare=0.35)
    m.add(W.CJ(m), block("wood", W.front(m, 0.93, 0.0, 0.12), (0.10, 0.36, 0.08), 0.01, box=0) + block("wood", W.front(m, 0.93, 0.18, 0.12), (0.10, 0.36, 0.08), 0.01, box=0), gear=True)
    # the ladle: a mace, when you believe in it
    from mk_fam_folk1 import hold

    lad = limb("wood", [(0, -0.7, 0), (0, 1.5, 0)], 0.07, n=6, box=0.6) + limb("metal", [(0, 1.45, 0), (0, 1.95, 0)], [0.05, 0.06], n=6, box=0.2) + blob("metal", (0, 2.18, 0), (0.36, 0.30, 0.36), seg=(5, 9), box=0.8)
    hold(m, lad, 62)
    slashes(m, W.CJ(m), W.front(m, 0.60, 0.1, 0.08), (0.5, -1, 0), (1, 0.2, 0), (0, 0, -1), 3, 0.62, 0.14, 0.035)
    charm(m, "Torso", W.front(m, 0.08, -0.66, 0.14), 0.7)
    # (at C: lids for shoulders. At B: the crown, over the pot, and a coat of fur)
    for s in (1, -1):
        p = A((s * F["sh"][0] * 1.12, F["sh"][1] + 0.18, F["sh"][2]))
        m.add("ArmR" if s > 0 else "ArmL", lathe("metal", [(-0.06, 0.52), (0.0, 0.54), (0.16, 0.30), (0.20, 0.08)], n=12, R=K.rotm("z", -s * 32), at=p, box=0.6) + blob("trim", p + A((s * 0.14, 0.24, 0)), 0.08, seg=(3, 6), box=0), rank=3, gear=True)
    top = c + A((0, 1.12, 0.10)) * r
    crown = ring("gold", (0, 0, 0), 0.62, 0.06, n=14, axis=(0, 1, 0), w=0.12) + join([spike("gold", (math.sin(i * 0.8976) * 0.62, 0.05, math.cos(i * 0.8976) * 0.62), (math.sin(i * 0.8976) * 0.74, 0.62, math.cos(i * 0.8976) * 0.74), 0.13, n=4, box=0.1) for i in range(7)]) + join([gem("mine", (math.sin(i * 0.8976 + 0.45) * 0.66, 0.02, math.cos(i * 0.8976 + 0.45) * 0.66), 0.11, 0.16, n=5, box=0) for i in range(7)])
    m.add("Head", crown.turn(K.euler(x=8, z=-9)).move(top), rank=4, gear=True)
    W_r = len(m.pieces)
    W.collar(m, "fur", n=12, L=0.62, w=0.42, rows=2, spread=0.8, k=1.15)
    m.pieces = m.pieces[:W_r] + [(j, g, 4, p, e) for j, g, r_, p, e in m.pieces[W_r:]]


def sunday(m, F):
    """a bear in a nightcap with a quilt on its back. It would sooner be asleep"""
    recolor(m, skin=(240, 228, 206), skin2=(222, 200, 170), hair=(246, 238, 220), claw=(112, 92, 82), eye=(120, 170, 230), glow=(120, 170, 230), bone=(240, 234, 216), dark=(56, 44, 48), cloth=(66, 98, 168), cloth2=(236, 238, 246), q1=(204, 84, 84), q2=(244, 204, 112), q3=(92, 150, 158), q4=(142, 108, 170), trim=(236, 238, 246))
    c, r = F["headc"], F["headr"]
    # (the ridge of fur along its back goes: the quilt lies there)
    drop(m, lambda j, s, e: j == "Body" and s == {"hair"})
    # heavy eyelids
    for s in (1, -1):
        m.add("Head", limb("skin2", [c + A((s * 0.16, 0.34, -0.92)) * r, c + A((s * 0.42, 0.40, -0.86)) * r, c + A((s * 0.64, 0.26, -0.66)) * r], [(0.05, 0.09), (0.07, 0.11), (0.03, 0.06)], n=5, box=0))
    # the nightcap: striped, falling to one side, a pompom at its end
    P = [c + A(q) * r for q in ((0, 0.70, 0.10), (0.06, 1.25, 0.20), (0.42, 1.72, 0.36), (1.02, 1.62, 0.50), (1.42, 1.02, 0.55))]
    R = [0.72 * r, 0.56 * r, 0.40 * r, 0.24 * r, 0.09 * r]
    for i in range(4):
        m.add("Head", limb("cloth" if i % 2 == 0 else "cloth2", [P[i], P[i + 1]], [R[i], R[i + 1]], n=10, sq=0, cap=(0, 0), box=0.5), gear=True)
    m.add("Head", ring("cloth2", c + A((0, 0.66, 0.10)) * r, 0.74 * r, 0.10, n=14, axis=(0, 1, 0.12), w=0.11, box=0.2) + blob("cloth2", P[-1] + A((0.02, -0.12, 0)), 0.19, seg=(5, 8), jag=0.10, seed=5, box=0.3), gear=True)
    # the quilt: squares of four colors, over the back and down both sides
    zs = [-0.95, -0.40, 0.15, 0.70, 1.25]
    ang = [-104, -66, -30, 0, 30, 66, 104]
    for i in range(4):
        for j in range(6):
            pts = []
            for z in (zs[i], zs[i + 1]):
                y, rx, ry = F["section"](z)
                for a in (ang[j], ang[j + 1]):
                    q = math.radians(a)
                    for d in (0.06, 0.15):
                        pts.append(A((math.sin(q) * (rx + d), y + math.cos(q) * (ry + d + 0.03), z)))
            m.add("Body", hull("q%d" % (1 + (i * 3 + j + (i // 2)) % 4), pts, box=0.35), gear=True)
    # the pillow, tied under its chin
    n = lerp(A(F["n0"]), A(F["head"]), 0.55)
    m.add("Body", blob("cloth2", n + A((0, -0.72, -0.28)), (0.62, 0.30, 0.42), seg=(5, 9), k=3.2, box=0.7) + ring("cloth", n + A((0, -0.05, 0)), 0.80, 0.05, n=14, axis=(0, 0.45, 1)), gear=True)
    y, rx, ry = F["section"](F["zb"])
    slashes(m, "LegR2", (F["W"] * 0.33 + F["legw"] * 0.95, F["y"] - 0.35, F["zb"]), (0, -1, 0.35), (0, 0.3, 1), (1, 0, 0), 3, 0.85, 0.2)
    charm(m, "Head", P[-1] + A((0.0, -0.26, 0)), 0.9)
    # (at B: two more quilts, a bed's brass rail, and a clock that has rung)
    y, rx, ry = F["section"](1.25)
    rail = G()
    for x in (-0.95, -0.48, 0, 0.48, 0.95):
        rail = rail + limb("gold", [(x, y + 0.2, 1.42), (x, y + ry + 1.25 - 0.35 * abs(x), 1.55)], 0.05, n=5, box=0.12)
    rail = rail + limb("gold", [(-1.0, y + ry + 0.78, 1.52), (-0.5, y + ry + 1.12, 1.55), (0, y + ry + 1.28, 1.56), (0.5, y + ry + 1.12, 1.55), (1.0, y + ry + 0.78, 1.52)], 0.07, n=6, box=0.3) + blob("gold", (-1.0, y + ry + 0.88, 1.52), 0.12, seg=(4, 7), box=0) + blob("gold", (1.0, y + ry + 0.88, 1.52), 0.12, seg=(4, 7), box=0)
    m.add("Body", rail, rank=4, gear=True)
    q = A((0, y + ry + 0.42, 0.25))
    m.add("Body", lathe("q1", [(-0.14, 0.40), (0.14, 0.40)], n=14, R=K.rotm("x", 90), at=q, box=0.5) + lathe("bone", [(-0.16, 0.32), (0.16, 0.32)], n=14, R=K.rotm("x", 90), at=q, box=0) + limb("dark", [q + A((0, 0, -0.18)), q + A((0.0, 0.24, -0.18))], 0.025, n=4, box=0) + limb("dark", [q + A((0, 0, -0.18)), q + A((0.18, 0.05, -0.18))], 0.025, n=4, box=0) + blob("gold", q + A((0.24, 0.42, 0)), 0.15, seg=(4, 7), box=0) + blob("gold", q + A((-0.24, 0.42, 0)), 0.15, seg=(4, 7), box=0), rank=4, gear=True)


MADE = dict(ga_latchkey=latchkey, ga_threecount=threecount, ga_thankyou=thankyou, ga_shears=shears, ga_sayagain=sayagain, ga_doorstep=doorstep, ga_sevenlights=sevenlights, ga_raincoat=raincoat, ga_nobody=nobody, ga_tumbledown=tumbledown, ga_nib=nib, ga_sunday=sunday)


def make(i):
    global K, W, X, A, G, band, blob, block, cloth, gem, hull, join, lathe, lerp, limb, plate, ring, spike, tuft, unit, np
    import numpy as np
    import mk_core as K
    import mk_gear as X
    import mk_kinds as mk
    import mk_wear as W
    from mk_core import A, G, band, blob, block, cloth, gem, hull, join, lathe, lerp, limb, plate, ring, spike, tuft, unit  # noqa: F401

    base = KINDS[i][0]
    m = DESIGNS[base](dict(BASES[base]))
    k = row_(i)
    # (the numbers of the body it is made on, at its own size)
    m.id, m.kind, m.size = i, k, k["s"]
    m.slots.update(mine=MINE, ribbon=(222, 60, 66), gold=(250, 204, 84), blind=(226, 232, 240), tape=(250, 216, 92), wax=(244, 236, 214), hot=(255, 236, 170))
    m.glow |= {"mine", "hot"}
    MADE[i](m, m.F)
    return m


DESIGNS, BASES, ROWS = {}, {}, {}


def row_(i):
    return ROWS[i]


def kit():
    """the packers, for these alone"""
    import mk_kinds as mk
    import mk_pack as P
    import mk_rough as MR
    import mk_solids as S

    if not DESIGNS:
        for i in KINDS:
            ROWS[i] = row(i)
        DESIGNS.update(mk.DESIGNS)
        BASES.update({k: dict(v) for k, v in mk.KINDS.items()})
    mk.KINDS.clear()
    mk.DESIGNS.clear()
    mk.BOSSES.clear()
    for i in KINDS:
        mk.KINDS[i] = ROWS[i]
        mk.DESIGNS[i] = make
    mk.FAMS.clear()
    mk.FAMS["gotaway"] = list(KINDS)
    mk.make = make
    P.MAKE = make
    P.DEST = os.path.join(P.ROOT, "src", "shared", "Hunter", "GotAwayPack")
    S.DEST = os.path.join(P.ROOT, "src", "shared", "Hunter", "GotAwaySolids")
    S.NEAR, S.FIRST = NEAR, FIRST
    MR.size_of = lambda i, kinds: KINDS[i][3]
    return mk, P, S


def main():
    what = sys.argv[1] if len(sys.argv) > 1 else "pack"
    a = [x for x in sys.argv[2:] if "=" not in x]
    opt = dict(x.split("=", 1) for x in sys.argv[2:] if "=" in x)
    ids = a[1].split(",") if len(a) > 1 else list(KINDS)
    mk, P, S = kit()
    if what == "pack":
        stats = os.path.join(P.pk.OUT, "mk_pack.json")
        had = open(stats).read() if os.path.exists(stats) else None
        P.main(list(KINDS), make)
        if had is not None:
            open(stats, "w").write(had)
    elif what == "fit":
        S.fit(a[0], ",".join(ids))
    elif what == "write":
        S.write(a[0])
    elif what == "sheet":
        S.sheet(a[0], ids, int(opt.get("px", 230)), None, (-35, 9), None)
    elif what == "view":
        import mk_view as V

        views = [tuple(float(q) for q in v.split(":")) for v in opt.get("views", "-35:8,0:4,-90:4,145:10").split(",")]
        V.sheet([make(i).finish() for i in ids], a[0], int(opt.get("px", 420)), views, False, False, rank=int(opt.get("rank", 9)), cols=int(opt.get("cols", 1)))
    else:
        raise SystemExit(__doc__)


if __name__ == "__main__":
    # (its designs are looked up by their module's name: this one's, not __main__'s)
    import mk_gotaway

    mk_gotaway.main()
