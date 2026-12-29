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
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

SALT, SALT2, NIGHT, NIGHT2, LIGHT = (226, 234, 244), (178, 194, 216), (30, 40, 68), (52, 68, 108), (110, 190, 255)
# id: size, gait, how many shapes stand in for it
KINDS = {"hollow_rider": (1.9, "centaur", "boss")}
NEAR = {"boss": 72}
FIRST = {"boss": 44}


def row(i):
    size, gait, big = KINDS[i]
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


def make(i):
    import mk_kinds as mk

    return rider(mk.KINDS[i])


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
