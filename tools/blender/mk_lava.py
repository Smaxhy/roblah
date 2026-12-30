"""
THE KETTLEKIN (BitLeveling, the lava arc): their designs are lava_kin.py's, in packs of their own beside the other
monsters', so making those again never touches these:

    src/shared/Hunter/LavaPack      their meshes, joints and plain blocks (Hunter/MonsterKit reads it)
    src/shared/Hunter/LavaSolids    their stand-in shapes, where no mesh may be built (Hunter/MonsterSolids)

    <venv>/bin/python tools/blender/mk_lava.py pack               the first (a minute)
    <venv>/bin/python tools/blender/mk_lava.py fit out.pkl [ids]  the second: the fitting (some minutes)
    <venv>/bin/python tools/blender/mk_lava.py write out.pkl      the second: written down
    <venv>/bin/python tools/blender/mk_lava.py sheet out.png [ids]       mesh, stand-ins, from afar
    <venv>/bin/python tools/blender/mk_lava.py view out.png [ids] [views=0:4,-35:8]
"""
import hashlib
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

# id: size (Hunter/LavaKin's s), gait, how high it hangs over the floor in studs, how many shapes stand in for it,
# its colours (LavaKin's c, a, eye)
KINDS = {
    "kk_slagling": (0.95, "biped", 0, "kind", "42 3c 44", "ff8a2c", "ffe08a"),
    "kk_crustback": (1.45, "crawler", 0, "kind", "42 3c 44", "ff8a2c", "ffe08a"),
    "kk_candlewing": (1.25, "flyer", 1.6, "moth", "6e4c3c", "ff8a2c", "ffe08a"),
    "kk_tumbler": (1.15, "biped", 0, "kind", "46363a", "ff8a2c", "ffe08a"),
    "kk_paneknight": (1.45, "biped", 0, "kind", "483e5a", "46aaa4", "ffca6a"),
    "kk_slaghulk": (1.9, "stomp", 0, "kind", "42 3c 44", "ff8a2c", "ffe08a"),
    "kk_lamplighter": (1.35, "biped", 0, "kind", "30545e", "ca7c48", "ffd87a"),
    "kk_whistlepot": (1.4, "quad", 0, "kind", "ca7c48", "5ca090", "ffe08a"),
    "kk_thumper": (1.35, "stomp", 0, "kind", "42 3c 44", "ca7c48", "ffd87a"),
    "kk_cindereel": (1.35, "slither", 0, "kind", "42 3c 44", "ff8a2c", "ffe08a"),
    "kk_ashcoat": (1.45, "quad", 0, "kind", "9e948e", "42 3c 44", "ff9a3a"),
    "kk_hookhand": (1.6, "biped", 0, "kind", "d6c096", "5ca090", "ffb04a"),
    "kk_rivermaw": (3.0, "slither", 0, "mid", "42 3c 44", "ff8a2c", "fff0b0"),
    "kk_glazier": (2.9, "biped", 0, "mid", "30545e", "46aaa4", "ffd87a"),
    "kk_thrum": (3.3, "biped", 0, "drum", "2a262e", "5ca090", "ffd87a"),
    "kk_bellows": (7.5, "stomp", 0, "boss", "42 3c 44", "ff8a2c", "fff0b0"),
    # (nobody fights this one: Hunter/Rides.BEASTS.ram)
    "mount_ram": (1.0, "quad", 0, "ride", "42 3c 44", "ca7c48", "ffd87a"),
}
# (at most 80 with what every one has of its own: tests/monster_solids_check)
NEAR = {"kind": 64, "ride": 66, "moth": 60, "mid": 68, "drum": 60, "boss": 72}
FIRST = {"kind": 30, "ride": 34, "moth": 30, "mid": 40, "drum": 38, "boss": 44}


def row(i):
    size, gait, hover, big, c, a, eye = KINDS[i]
    src = open(os.path.join(HERE, "lava_kin.py"), "rb").read()
    return dict(id=i, fam="kettlekin", rank=6, s=size, root=[2, 2, 2], rootY=1.0, hip=float(hover), gait=gait, boss=big not in ("kind", "moth") or None,
                c=c.replace(" ", ""), a=a, eye=eye, file=hashlib.sha1(src).hexdigest())


def make(i):
    import mk_kinds as mk
    import lava_kin

    return lava_kin.DESIGNS[i](mk.KINDS[i])


def kit():
    """the packers, for these alone"""
    import mk_kinds as mk  # (first: the families it reads look for each other)
    import lava_kin
    import mk_pack as P
    import mk_rough as MR
    import mk_solids as S

    have = [i for i in KINDS if i in lava_kin.DESIGNS]
    for t in (mk.KINDS, mk.DESIGNS, mk.BOSSES, mk.FAMS):
        t.clear()
    for i in have:
        mk.KINDS[i] = row(i)
        mk.DESIGNS[i] = make
    mk.FAMS["kettlekin"] = have
    mk.make = make
    P.MAKE = make
    P.DEST = os.path.join(P.ROOT, "src", "shared", "Hunter", "LavaPack")
    S.DEST = os.path.join(P.ROOT, "src", "shared", "Hunter", "LavaSolids")
    S.NEAR, S.FIRST = NEAR, FIRST
    MR.size_of = lambda i, kinds: KINDS[i][3]
    S.OWN = {}
    return mk, P, S, have


def main():
    what = sys.argv[1] if len(sys.argv) > 1 else "pack"
    a = [x for x in sys.argv[2:] if "=" not in x]
    opt = dict(x.split("=", 1) for x in sys.argv[2:] if "=" in x)
    mk, P, S, have = kit()
    ids = a[1].split(",") if len(a) > 1 else have
    if what == "pack":
        stats = os.path.join(P.pk.OUT, "mk_pack.json")
        had = open(stats).read() if os.path.exists(stats) else None
        P.main(have, make)
        if had is not None:  # (that list is the other monsters')
            open(stats, "w").write(had)
    elif what == "fit":
        S.fit(a[0], ",".join(ids))
    elif what == "write":
        S.write(a[0])
    elif what == "sheet":
        import pickle

        S.sheet(a[0], ids, int(opt.get("px", 230)), None, (-35, 9), pickle.load(open(opt["have"], "rb")) if "have" in opt else None)
    elif what == "view":
        import mk_view as V

        views = [tuple(float(q) for q in v.split(":")) for v in opt.get("views", "0:4,-35:8,-90:4").split(",")]
        ms = [S.model(i) for i in ids]
        for m in ms:
            print(m.id, m.tris(), "tris", [round(float(x), 2) for x in (m.bounds()[1] - m.bounds()[0])], "studs", [round(float(x), 1) for x in (m.bounds()[1] - m.bounds()[0]) * KINDS[m.id][0]])
        V.sheet(ms, a[0], int(opt.get("px", 300)), views, False, False, cols=int(opt.get("cols", 1)))
    elif what == "poses":
        # what tools/blender/carnival_poses.luau wrote, drawn as mk_carnival.py draws it
        import mk_carnival as MC

        MC.KINDS.update(KINDS)
        MC.poses(a[0], a[1], int(opt.get("px", 200)), [tuple(float(q) for q in v.split(":")) for v in opt.get("views", "-35:8").split(",")], int(opt.get("cols", 0)), S)
    else:
        raise SystemExit(__doc__)


if __name__ == "__main__":
    # (its designs are looked up by their module's name: this one's, not __main__'s)
    import mk_lava

    mk_lava.main()
