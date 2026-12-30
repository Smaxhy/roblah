"""
THE HOLLOW STEPPE'S OWN BODIES (BitLeveling), in packs of their own beside the other monsters', so making those
again never touches these (the way of mk_carnival.py):

    src/shared/Hunter/SteppePack      their meshes, joints and plain blocks (Hunter/MonsterKit reads it)
    src/shared/Hunter/SteppeSolids    their stand-in shapes, where no mesh may be built (Hunter/MonsterSolids)

    <venv>/bin/python tools/blender/mk_steppe.py pack
    <venv>/bin/python tools/blender/mk_steppe.py fit out.pkl [ids]     the stand-ins: the fitting (some minutes)
    <venv>/bin/python tools/blender/mk_steppe.py write out.pkl         the stand-ins: written down
    <venv>/bin/python tools/blender/mk_steppe.py view out.png [ids] [views=0:4,-35:8] [px=420] [cols=2]
    <venv>/bin/python tools/blender/mk_steppe.py sheet out.png [ids]   mesh, stand-ins, from afar

THE HOLLOW RIDER: a rider in armor of white salt on a horse as dark as deep water. Where his head should be hangs a
hollow sun: a ring with rays, and nothing in it. You see the sky through him.
THE LAST DROVER: the last boss, at the Edge. A giant's body that grows out of the backs of three horses running side by
side; the middle one is whole, the two beside it end in dust. A cloak of dry grass, a mask of old bone, a crown of
broken lances, and a herder's crook as tall as a house with a bell in it.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

SALT, SALT2, NIGHT, NIGHT2, LIGHT = (226, 234, 244), (178, 194, 216), (30, 40, 68), (52, 68, 108), (110, 190, 255)
# id: size, gait, how many shapes stand in for it
KINDS = {"hollow_rider": (1.9, "centaur", "boss"), "last_drover": (2.5, "centaur", "boss")}
DUSK, DUSK2, OLD, OLD2, GRASS, GRASS2, AMBER, FLAME = (46, 44, 80), (74, 72, 118), (236, 226, 204), (190, 174, 150), (150, 164, 118), (92, 108, 92), (255, 184, 92), (120, 190, 255)
NEAR = {"boss": 51}
FIRST = {"boss": 38}


def row(i):
    size, gait, big = KINDS[i]
    if i == "last_drover":
        return dict(id=i, fam="steppe", rank=6, s=size, root=[2, 2, 3], rootY=1.0, hip=0.0, gait=gait, boss=True, c="2e2c50", a="ece2cc", eye="ffb85c", b=dict(plan="rider"))
    return dict(id=i, fam="steppe", rank=5, s=size, root=[2, 2, 3], rootY=1.0, hip=0.0, gait=gait, boss=True, c="1e2844", a="e2eaf4", eye="6ebeff", b=dict(plan="rider"))


def rider(k):
    import mk_core as K
    import mk_gear as X
    import mk_wear as W
    from mk_core import A, G, band, block, blob, cloth, gem, hull, join, lerp, limb, plate, ring, rotm, spike, tuft  # noqa: F401
    from mk_fam_beasts import over
    from mk_fam_folk1 import hold
    from mk_fam_folk2 import folk
    from mk_fam_kin1 import deer
    from mk_fam_mounted import graft, seated
    from mk_kinds import new

    # ── the horse: dark water, a mane that is light, salt grown over its face and breast
    mt = deer(dict(k, id="steppe_horse_"), 1.36, 1.30, L=3.05, leg=2.3, hs=0.56, ears=0.25, tail_=False,
              skin=NIGHT, skin2=NIGHT2, hoof=SALT2, hair=(132, 196, 255), horn=SALT, metal=SALT2, trim=SALT, cloth=(36, 74, 150), leather=(58, 66, 92), rune=LIGHT, glow=LIGHT)
    mt.glow |= {"rune", "hair", "glow"}
    F = mt.F
    c, r = F["headc"], F["headr"]
    # (a horse's face is long and its nose blunt)
    mt.add("Head", limb("skin", [c + A((0, r * 0.1, r * 0.2)), c + A((0, -r * 0.35, -r * 1.2)), c + A((0, -r * 0.62, -r * 2.25))], [(r * 0.62, r * 0.78), (r * 0.46, r * 0.58), (r * 0.40, r * 0.42)], n=8, sq=0.25))
    # a mask of salt with no eyes: a blade down the nose, crystals standing back from the brow
    mt.add("Head", hull("horn", [c + A(p) * r for p in ((0, 0.95, -0.05), (0.42, 0.72, -0.25), (-0.42, 0.72, -0.25), (0.40, 0.15, -1.15), (-0.40, 0.15, -1.15), (0.26, -0.22, -2.2), (-0.26, -0.22, -2.2), (0, 0.42, -1.2), (0, -0.05, -2.32), (0.34, 0.35, -0.3), (-0.34, 0.35, -0.3))]), gear=True)
    for s in (1, -1):
        mt.add("Head", limb("rune", [c + A((s * 0.47, 0.50, -0.42)) * r, c + A((s * 0.46, 0.14, -1.0)) * r, c + A((s * 0.32, -0.14, -1.9)) * r], [0.035, 0.05, 0.012], n=4, sq=0, box=0.3), gear=True)
        for i, (h, b_) in enumerate(((1.25, 0.9), (0.85, 0.65))):
            mt.add("Head", spike("horn", c + A((s * (0.30 + 0.16 * i), 0.62 - 0.1 * i, 0.0)) * r, c + A((s * (0.55 + 0.5 * i), 0.7 + h, b_ + 0.5)) * r, 0.105 - 0.02 * i, n=5, box=0.5), gear=True)
    n0, n1 = F["head"], c
    for i in range(8):
        p = lerp(n0 + A((0, -0.15, 0.1)), n1 + A((0, r * 0.6, r * 0.4)), i / 7.0) + A((0, 0.05, 0.30 - 0.018 * i))
        mt.add("Neck", tuft("hair", p, ((0.16 if i % 2 else -0.16), 0.5, 1), 1.25 - 0.06 * i, 0.30, 0.55, thick=0.35))
    t = F["tail"]
    mt.joint("Tail", "Body", t)
    for i in range(5):
        mt.add("Tail", tuft("hair", t + A((0.06 * (i - 2), 0, -0.05)), (0.12 * (i - 2), -0.15, 1), 2.5 - 0.22 * abs(i - 2), 0.30, 0.65, thick=0.35))
    # salt at the feet: it came up out of the lake
    for J, z in (("Shin*1", F["zf"]), ("Shin*2", F["zb"] + 0.16)):
        for i in range(3):
            a = i * 2.1 + 0.5
            x = F["W"] * 0.33 * 1.05
            mt.pair(J, spike("horn", (x + math.cos(a) * 0.12, 0.42, z + math.sin(a) * 0.12), (x + math.cos(a) * 0.30, 1.0 + 0.16 * i, z + 0.10 + math.sin(a) * 0.26), 0.085, n=4, box=0.4))
    # plates over the breast and the rump, a long cloth under the saddle
    y, rx, ry = F["section"](0.0)
    for z, a, w in ((F["zf"] - 0.12, 100, 0.36), (F["zf"] + 0.30, 82, 0.30), (0.98, 78, 0.34), (1.30, 62, 0.30)):
        for s in (1, -1):
            pts = []
            for q in (3, 34, 62, a):
                u = math.radians(q)
                y_, rx_, ry_ = F["section"](z)
                pts.append(A((s * math.sin(u) * (rx_ + 0.09), y_ + math.cos(u) * (ry_ + 0.09), z)))
            mt.add("Body", limb("horn", pts, [(w, 0.05)] * 3 + [(w * 0.6, 0.04)], n=5, sq=0, ref=(0, 0, 1), cap=(0, 0), box=0.4), gear=True)
    for s in (1, -1):
        T = [A((s * (rx + 0.10), y + 0.12, z)) for z in (-0.55, -0.1, 0.35, 0.8)]
        mt.add("Body", cloth("cloth", T, 1.75, 0.12, 0.35, out=(s, 0, 0), trim="horn", trim_h=0.12, rows=3), gear=True)
        mt.add("Body", ring("rune", (s * (rx + 0.24), y - 0.62, 0.12), 0.26, 0.035, n=14, axis=(1, 0, 0), box=0), gear=True)
    mt.add("Body", hull("metal", [A((s * x, y + ry + v, z)) for s in (1, -1) for x, v, z in ((0.34, -0.05, -0.50), (0.26, 0.34, -0.55), (0.36, 0.02, 0.55), (0.30, 0.52, 0.66), (0.40, -0.15, 0.1))]), gear=True)

    # ── the rider
    def sun(m, b, _k):
        """where a head should be: a ring with rays, and nothing in it"""
        import mk_heads as H

        h = H._at(m, None, None, "Head")[2]
        o = h + A((0, 0.22, 0))
        R = 0.62
        m.add("Head", ring("salt", o, R, 0.105, n=22, axis=(0, 0, 1), w=0.10, box=0.5) + ring("glow", o, R - 0.125, 0.035, n=22, axis=(0, 0, 1), box=0))
        for i in range(12):
            a = math.radians(30 * i + 15)
            d = A((math.sin(a), math.cos(a), 0))
            long = 0.62 if i % 2 == 0 else 0.34
            if d[1] < -0.8:
                continue
            m.add("Head", spike("salt", o + d * (R + 0.05), o + d * (R + 0.08 + long), 0.095, n=4, flat=0.6, box=0.4))
        # (it hangs over the collar on nothing but light)
        m.add("Head", gem("glow", h + A((0, -0.55, 0)), 0.09, 0.34, n=5, box=0))

    rk = dict(k, id="steppe_rider_", c="e2eaf4", a="244a96", b=dict(build="lean", outfit="plate", head="human", armor=True))
    rm = folk(rk, slots=dict(skin=NIGHT, skin2=NIGHT2, torso=NIGHT, sleeve=NIGHT, legs=NIGHT, foot=SALT2, metal=SALT, trim=LIGHT, cloth=(36, 74, 150), cloth2=(28, 56, 120), belt=(58, 66, 92), leather=(58, 66, 92), salt=SALT, glow=LIGHT), headfn=sun, weapon=False, dressed=False,
              over=dict(leg=2.0, legw=0.42, tw=1.42, th=1.95, td=0.82, arm=2.05, armw=0.38, waist=0.70, neck=0.16, head=0.60, stance=0.32, pecs=False, hunch=3))
    rm.glow |= {"glow", "trim"}
    W.shell(rm, "metal", 0.16, 0.92, 0.09, trim="salt")
    f0, f1, f2 = W.front(rm, 0.92, 0, 0.12), W.front(rm, 0.60, 0, 0.16), W.front(rm, 0.20, 0, 0.12)
    rm.add("Torso", limb("glow", [f0, f1, f2], [(0.03, 0.03), (0.055, 0.04), (0.02, 0.03)], n=4, box=0), gear=True)
    W.tassets(rm, "metal", n=6, L=0.75, w=0.34, trim=None)
    W.pads(rm, "metal", 0.74, None, layers=2)
    W.gorget(rm, "metal", None, k=1.25, h=0.40)
    W.cape(rm, "cloth2", L=3.3, trim=None, rag=0.55, flare=0.75, w=1.25)
    P = rm.F
    # crystals grown out of one shoulder and down the back
    W.shards(rm, "Torso", P["sh"] + A((-2 * P["sh"][0], 0.25, 0.12)), (-0.5, 1, 0.45), n=5, L=0.8, w=0.16, slot="salt")
    lance = join([
        limb("dark", [(0, -1.7, 0), (0, 3.0, 0)], 0.075, n=6, sq=0, box=0.6),
        ring("salt", (0, 0.62, 0), 0.30, 0.06, n=14, axis=(0, 1, 0), box=0.3), ring("glow", (0, 0.76, 0), 0.20, 0.03, n=12, axis=(0, 1, 0), box=0),
        K.lathe("salt", [(0.55, 0.10), (0.8, 0.20), (1.4, 0.15), (3.0, 0.09)], n=8, box=0.6),
        gem("salt", (0, 3.9, 0), 0.20, 2.0, 0.09, n=4, low=0.28, box=0.8), limb("glow", [(0, 3.2, 0), (0, 5.2, 0)], [(0.028, 0.115), (0.01, 0.02)], n=4, sq=0, box=0),
        spike("salt", (0, -1.7, 0), (0, -2.3, 0), 0.10, n=5, box=0.4),
        cloth("cloth", [A((0.05, 2.55, 0.02)), A((0.05, 2.55, 0.42)), A((0.05, 2.55, 0.80))], 1.05, 0.05, 0.6, out=(1, 0, 0), rows=2),
    ])
    hold(rm, lance, 62)

    m = new(k)
    m.slots = {}
    graft(m, mt, "m", {"Head": "HeadM", "Jaw": "JawM"})
    m.F = dict(mt.F)
    hip = rm.F["hip"]
    k_ = 0.92
    graft(m, rm, "", None, k_, A((0, y + ry + 0.26, 0.12)) - hip * k_, "Body", seated(rm, up=58, out=30, knee=-66))
    m.slots["dark"] = (40, 50, 80)
    return m


def drover(k):
    import mk_wear as W
    from mk_core import A, blob, cloth, gem, hull, join, lerp, limb, ring, spike, tuft
    from mk_fam_folk1 import hold
    from mk_fam_folk2 import folk
    from mk_fam_kin1 import deer
    from mk_fam_mounted import graft, seated
    from mk_kinds import new

    # ── the horse in the middle: dusk, its mane a blue fire
    mt = deer(dict(k, id="steppe_team_"), 1.5, 1.42, L=3.3, leg=2.35, hs=0.60, ears=0.27, tail_=False,
              skin=DUSK, skin2=DUSK2, hoof=OLD2, hair=FLAME, horn=OLD, metal=OLD2, trim=OLD, cloth=GRASS2, leather=(70, 58, 66), rune=FLAME, glow=FLAME)
    mt.glow |= {"rune", "hair", "glow"}
    F = mt.F
    c, r = F["headc"], F["headr"]

    def face(joint, c, r, tilt=0.0):
        """a horse's long face, its brow of old bone, an eye like a coal"""
        t = math.sin(tilt)
        mt.add(joint, limb("skin", [c + A((0, r * 0.1, r * 0.2)), c + A((t * r * 0.7, -r * 0.40, -r * 1.2)), c + A((t * r * 1.3, -r * 0.72, -r * 2.2))], [(r * 0.62, r * 0.80), (r * 0.46, r * 0.58), (r * 0.40, r * 0.42)], n=8, sq=0.25))
        o = lambda x, y, z: c + A((x + t * (-z) * 0.6, y, z)) * r  # noqa: E731
        mt.add(joint, hull("horn", [o(0, 0.92, -0.05), o(0.40, 0.70, -0.25), o(-0.40, 0.70, -0.25), o(0.34, 0.12, -1.10), o(-0.34, 0.12, -1.10), o(0.16, -0.18, -1.9), o(-0.16, -0.18, -1.9), o(0, 0.38, -1.15)]), gear=True)
        for s in (1, -1):
            mt.add(joint, gem("rune", o(s * 0.50, 0.30, -0.62), 0.10 * r / 0.5, 0.22 * r / 0.5, n=5, box=0))

    face("Head", c, r)
    n0, n1 = F["head"], c
    for i in range(8):
        p = lerp(n0 + A((0, -0.15, 0.1)), n1 + A((0, r * 0.6, r * 0.4)), i / 7.0) + A((0, 0.05, 0.30 - 0.018 * i))
        mt.add("Neck", tuft("hair", p, ((0.2 if i % 2 else -0.2), 0.75, 1), 1.75 - 0.07 * i, 0.34, 0.62, thick=0.35))
    t = F["tail"]
    mt.joint("Tail", "Body", t)
    for i in range(5):
        mt.add("Tail", tuft("hair", t + A((0.08 * (i - 2), 0, -0.05)), (0.16 * (i - 2), 0.05, 1), 3.2 - 0.3 * abs(i - 2), 0.36, 0.75, thick=0.35))
    y, rx, ry = F["section"](0.0)
    # ── the two beside it: breast, neck and head; behind that they are only dust and wind
    for s in (1, -1):
        zf = F["zf"]
        at = A((s * (rx + 0.86), y - 0.05, zf + 0.55))
        mt.add("Body", blob("skin", at, (0.78, 1.0, 1.25), (7, 10)))
        mt.add("Body", limb("skin", [at + A((0, 0.2, -0.5)), at + A((s * 0.25, 1.25, -1.35)), at + A((s * 0.42, 2.05, -1.85))], [(0.62, 0.82), (0.44, 0.60), (0.36, 0.46)], n=8, sq=0.2))
        h = at + A((s * 0.46, 2.25, -2.0))
        face("Body", h, 0.52, s * 0.35)
        for e in (1, -1):
            mt.add("Body", spike("skin", h + A((e * 0.2, 0.32, 0.1)), h + A((e * 0.3, 0.85, 0.2)), 0.12, n=5, flat=0.6, box=0))
        for i in range(6):
            p = lerp(at + A((0, 0.75, -0.1)), h + A((0, 0.25, 0.25)), i / 5.0)
            mt.add("Body", tuft("hair", p, (s * 0.28, 0.6, 1), 1.55 - 0.08 * i, 0.30, 0.55, thick=0.35))
        # its forelegs reach out, and its rump is torn away into wind
        for e, up in ((1, 0.35), (-1, -0.1)):
            a = at + A((e * 0.32, -0.65, -0.55))
            kn = a + A((s * 0.1, -0.75 + up * 0.7, -1.05))
            ft = kn + A((0, -1.0 + up * 0.5, 0.12 - up))
            mt.add("Body", limb("skin", [a, kn, ft], [0.30, 0.20, 0.15], n=6))
            mt.add("Body", limb("horn", [ft, ft + A((0, -0.26, -0.06))], [0.17, 0.22], n=6, sq=0, cap=(1, 1)))
        for i in range(6):
            u = i / 5.0
            mt.add("Body", tuft("hair" if i % 3 == 0 else "skin2", at + A((s * (0.1 + 0.2 * (i % 2)), 0.65 - 1.35 * u, 0.75)), (s * 0.18, 0.18 - 0.35 * u, 1), 2.3 - 0.5 * abs(u - 0.4), 0.42, 0.7, thick=0.35))
        # one bar of old wood across all three
        mt.add("Body", limb("leather", [A((0, y + ry * 0.35, zf - 0.62)), A((s * (rx + 0.5), y + 0.75, zf - 0.50)), A((s * (rx + 1.65), y + 0.55, zf - 0.25))], [0.13, 0.13, 0.10], n=6, sq=0, box=0.5), gear=True)
        for i in range(2):
            mt.add("Body", ring("metal", (s * (rx + 0.2 + 0.8 * i), y + 0.72, zf - 0.52), 0.20, 0.05, n=10, axis=(1, 0, 0), box=0), gear=True)
    # grass and dry flowers over their backs, where he grows out of them
    for i in range(16):
        a = 2 * math.pi * i / 16
        p = A((math.cos(a) * 0.95, y + ry * 0.72 + 0.05, 0.12 + math.sin(a) * 0.95))
        mt.add("Body", tuft("cloth" if i % 2 else "trim", p, (math.cos(a) * 1.0, -0.35, math.sin(a) * 1.0), 1.5 + 0.35 * (i % 3), 0.36, 0.6, thick=0.3))

    # ── he himself
    def mask(m, b, _k):
        """a long mask of old bone with two coals in it, and a crown of broken lances"""
        import mk_heads as H

        h = H._at(m, None, None, "Head")[2]
        R = 0.78
        o = lambda x, y_, z: h + A((x, y_, z)) * R  # noqa: E731
        m.add("Head", blob("skin", h + A((0, 0.05, 0.08)), (0.50, 0.62, 0.52), (7, 10)))
        m.add("Head", hull("bone", [o(0, 1.15, -0.45), o(0.72, 0.85, -0.42), o(-0.72, 0.85, -0.42), o(0.82, 0.2, -0.55), o(-0.82, 0.2, -0.55), o(0.42, -0.9, -1.15), o(-0.42, -0.9, -1.15), o(0.24, -1.75, -1.35), o(-0.24, -1.75, -1.35), o(0, 0.1, -1.18), o(0, -1.3, -1.62), o(0.6, 0.4, 0.1), o(-0.6, 0.4, 0.1)]))
        for s in (1, -1):
            m.add("Head", gem("glow", o(s * 0.42, 0.26, -0.98), 0.13, 0.20, n=6, box=0))
            m.add("Head", limb("dark", [o(s * 0.12, 0.70, -1.0), o(s * 0.42, 0.58, -0.98), o(s * 0.82, 0.62, -0.62)], [0.05, 0.09, 0.04], n=5, box=0))
            m.add("Head", limb("glow", [o(s * 0.40, -0.05, -1.10), o(s * 0.30, -0.9, -1.36), o(s * 0.16, -1.6, -1.50)], [0.035, 0.028, 0.008], n=4, box=0))
        for i in range(9):
            a = math.radians(-100 + 25 * i)
            d = A((math.sin(a), 0, math.cos(a)))
            p = h + A((0, 0.42, 0.05)) + d * 0.46
            long = (1.5, 1.0, 1.35, 0.9, 2.0, 0.9, 1.35, 1.0, 1.5)[i]
            q = p + A((d[0] * 0.95, long, d[2] * 0.75))
            m.add("Head", limb("wood", [p, q], [0.085, 0.065], n=5, box=0.4))
            if i % 2 == 0:
                m.add("Head", spike("steel", q, q + (q - p) / long * 0.62, 0.15, n=4, flat=0.45, box=0.4))
            else:
                m.add("Head", spike("wood", q, q + (q - p) / long * 0.25, 0.065, n=4, box=0))
        m.add("Head", ring("bone2", h + A((0, 0.42, 0.05)), 0.50, 0.10, n=16, axis=(0, 1, 0), box=0.3))
        for i in range(7):
            a = math.radians(-110 + 220 * i / 6)
            d = A((math.sin(a), 0, math.cos(a)))
            m.add("Head", tuft("cloth2", h + A((0, 0.30, 0.05)) + d * 0.48, (d[0] * 0.5, -1, d[2] * 0.7), 1.7 + 0.3 * (i % 2), 0.28, 0.5, thick=0.3))

    rk = dict(k, id="steppe_drover_", c="4a4876", a="ece2cc", b=dict(build="brute", outfit="hide", head="human", armor=False))
    rm = folk(rk, slots=dict(skin=DUSK2, skin2=DUSK, torso=DUSK2, sleeve=DUSK2, legs=DUSK, foot=DUSK, metal=OLD2, trim=OLD, cloth=GRASS, cloth2=GRASS2, belt=(96, 74, 62), leather=(96, 74, 62), bone=OLD, bone2=OLD2, wood=(122, 90, 70), steel=(200, 212, 232), dark=(30, 28, 48), glow=AMBER, blue=FLAME), headfn=mask, weapon=False, dressed=False,
              over=dict(leg=1.6, legw=0.5, tw=2.15, th=2.5, td=1.15, arm=2.75, armw=0.56, waist=0.86, neck=0.22, head=0.72, stance=0.4, pecs=False, hunch=8))
    rm.glow |= {"glow", "blue"}
    P = rm.F
    # ribs of old bone laid over his chest, a blue light between them
    for i in range(4):
        u = 0.86 - 0.18 * i
        for s in (1, -1):
            f0, f1 = W.front(rm, u, s * 0.06, 0.10), W.front(rm, u - 0.05, s * 0.62, 0.07)
            rm.add("Torso", limb("bone", [f0, lerp(f0, f1, 0.5) + A((0, 0.05, -0.10)), f1], [(0.10, 0.06), (0.12, 0.07), (0.05, 0.04)], n=5, box=0.4), gear=True)
    g0, g1, g2 = W.front(rm, 0.90, 0, 0.05), W.front(rm, 0.55, 0, 0.10), W.front(rm, 0.18, 0, 0.05)
    rm.add("Torso", limb("blue", [g0, g1, g2], [(0.05, 0.03), (0.09, 0.05), (0.03, 0.03)], n=4, box=0), gear=True)
    # the cloak: long dry grass from his shoulders, two layers
    sh = P["sh"]
    for layer, (n, long, slot) in enumerate(((13, 3.2, "cloth2"), (11, 2.2, "cloth"))):
        for i in range(n):
            u = i / (n - 1.0)
            a = math.radians(-118 + 236 * u)
            d = A((math.sin(a), 0, math.cos(a)))
            p = A((d[0] * (abs(sh[0]) * 1.02), sh[1] + 0.32 - 0.12 * layer * 0 + 0.10 * layer, 0.10 + d[2] * 0.62))
            rm.add("Torso", tuft(slot if (i + layer) % 4 else "bone2", p, (d[0] * 0.42, -1, 0.45 + max(0, d[2]) * 0.8), long + 0.5 * (i % 2), 0.52, 0.8, thick=0.25), gear=True)
    for s in (1, -1):
        for i in range(4):
            rm.add("Torso", spike("bone", A((s * (abs(sh[0]) + 0.05 + 0.12 * i), sh[1] + 0.30, 0.28 - 0.24 * i)), A((s * (abs(sh[0]) + 0.55 + 0.1 * i), sh[1] + 1.05 - 0.14 * i, 0.55 - 0.34 * i)), 0.13, n=5, box=0.4), gear=True)
    # the crook: a tall staff that bends over; in the bend a bell with a blue tongue
    bend = [(0, 4.4, 0), (0.05, 5.4, 0), (0.0, 6.2, -0.12), (0, 6.75, -0.62), (0, 6.85, -1.25), (0, 6.45, -1.78), (0, 5.85, -1.86), (0, 5.45, -1.55)]
    crook = join([
        limb("wood", [(0, -2.6, 0), (0.05, 0.4, 0.05), (-0.04, 2.6, -0.03), (0, 4.4, 0)], [0.13, 0.12, 0.13, 0.12], n=7, sq=0, box=0.7),
        limb("bone", bend, [0.13, 0.17, 0.19, 0.19, 0.17, 0.14, 0.11, 0.03], n=7, sq=0, box=0.6),
        ring("steel", (0, 4.35, 0), 0.19, 0.07, n=10, axis=(0, 1, 0), box=0), ring("steel", (0, 1.1, 0), 0.18, 0.06, n=10, axis=(0, 1, 0), box=0),
        limb("dark", [(0, 6.8, -0.92), (0, 6.2, -0.92)], [0.035, 0.035], n=4, box=0),
        limb("bell", [(0, 6.24, -0.92), (0, 6.12, -0.92), (0, 5.72, -0.92), (0, 5.34, -0.92), (0, 5.16, -0.92)], [0.10, 0.28, 0.36, 0.50, 0.60], n=12, sq=0, box=0.8),
        gem("blue", (0, 5.02, -0.92), 0.17, 0.42, n=6, box=0), ring("glow", (0, 5.24, -0.92), 0.56, 0.035, n=14, axis=(0, 1, 0), box=0),
        spike("steel", (0, -2.6, 0), (0, -3.5, 0), 0.17, n=5, box=0.4),
        cloth("cloth", [A((0.05, 4.1, 0.05)), A((0.05, 4.1, 0.50)), A((0.05, 4.1, 0.92))], 1.6, 0.05, 0.6, out=(1, 0, 0), rows=2),
    ])
    rm.slots["bell"] = (232, 178, 88)
    hold(rm, crook, 14)

    m = new(k)
    m.slots = {}
    graft(m, mt, "m", {"Head": "HeadM", "Jaw": "JawM"})
    m.F = dict(mt.F)
    hip = rm.F["hip"]
    k_ = 1.0
    graft(m, rm, "", None, k_, A((0, y + ry + 0.35, 0.30)) - hip * k_, "Body", seated(rm, up=58, out=20, knee=-60))
    return m


def make(i):
    import mk_kinds as mk

    return (drover if i == "last_drover" else rider)(mk.KINDS[i])


def kit():
    """the packers, for these alone"""
    import mk_kinds as mk
    import mk_pack as P
    import mk_rough as MR
    import mk_solids as S

    mk.KINDS.clear()
    mk.DESIGNS.clear()
    mk.BOSSES.clear()
    for i in KINDS:
        mk.KINDS[i] = row(i)
        mk.DESIGNS[i] = make
    mk.FAMS.clear()
    mk.FAMS["steppe"] = list(KINDS)
    mk.make = make
    P.MAKE = make
    P.DEST = os.path.join(P.ROOT, "src", "shared", "Hunter", "SteppePack")
    S.DEST = os.path.join(P.ROOT, "src", "shared", "Hunter", "SteppeSolids")
    S.NEAR, S.FIRST = NEAR, FIRST
    MR.size_of = lambda i, kinds: KINDS[i][2]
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
        V.sheet([S.model(i) for i in ids], a[0], int(opt.get("px", 420)), views, False, False, cols=int(opt.get("cols", 1)))
    else:
        raise SystemExit(__doc__)


if __name__ == "__main__":
    # (its designs are looked up by their module's name: this one's, not __main__'s)
    import mk_steppe

    mk_steppe.main()
