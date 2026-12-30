"""
THE SHATTERED SKY (BitLeveling): its creatures and beasts, as they came (sources/sky/*/*.glb, read by glb_pack.py:
nothing is modelled here), in packs of their own beside the other monsters' (the way of mk_carnival.py):

    src/shared/Hunter/SkyPack      their meshes, joints and plain blocks (Hunter/MonsterKit reads it)
    src/shared/Hunter/SkySolids    their stand-in shapes, where no mesh may be built (Hunter/MonsterSolids)

    <venv>/bin/python tools/blender/mk_sky.py pack
    <venv>/bin/python tools/blender/mk_sky.py fit out.pkl [ids]     the stand-ins: the fitting (some minutes)
    <venv>/bin/python tools/blender/mk_sky.py write out.pkl         the stand-ins: written down
    <venv>/bin/python tools/blender/mk_sky.py sheet out.png [ids]   mesh, stand-ins, from afar
    <venv>/bin/python tools/blender/mk_sky.py view out.png [ids] [views=0:4,-35:8] [px=300] [cols=1]
What is built out of the kit (islands, stones, trees): mk_sky_kit.py. Weapons and worn things: sky_items.py.
"""
import hashlib
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
SRC = os.path.join(HERE, "sources", "sky")

# id: file, size (what the game makes the kind bigger by), gait, how high it hangs over the floor, soft (round shapes
# stand in for it, not blocks), how many shapes stand in for it, scale (what is made of the file's own size)
KINDS = {
    "burrowbud": ("monsters/burrowbud", 0.9, "quad", 0, True, "kind", 1),
    "millseed": ("monsters/millseed", 1.0, "biped", 0, False, "kind", 1),
    "kilnclaw": ("monsters/kilnclaw", 1.4, "spider", 0, False, "kind", 1),
    "coalskip": ("monsters/coalskip", 1.4, "spider", 0, False, "kind", 1),
    # (a beast's design is as big as it is ridden: Hunter/Rides.SEAT)
    "mount_longwake": ("mounts/longwake", 1.0, "quad", 0, True, "kind", 0.7),
}
# (a beast that is ridden walks by client/BeastGait: its joints have the names that knows)
WALKS = {"Torso": "Body", "ArmR": "LegR1", "ForearmR": "ShinR1", "HandR": "PawR1", "LegR": "LegR2", "ShinR": "ShinR2", "FootR": "PawR2",
         "ArmL": "LegL1", "ForearmL": "ShinL1", "HandL": "PawL1", "LegL": "LegL2", "ShinL": "ShinL2", "FootL": "PawL2"}
NEAR = {"kind": 60, "mid": 68, "boss": 72}
FIRST = {"kind": 30, "mid": 40, "boss": 44}


def path(i):
    return os.path.join(SRC, KINDS[i][0] + ".glb")


def painted():
    """these files keep a material's color in the corners (COLOR_0), one for each material: put back where it is looked for"""
    import glb_pack

    if getattr(glb_pack, "painted", False):
        return glb_pack
    was = glb_pack.load

    def load(p):
        doc, data = was(p)
        for m in doc["meshes"]:
            for q in m["primitives"]:
                if "COLOR_0" in q["attributes"]:
                    c = glb_pack.numbers(doc, data, q["attributes"]["COLOR_0"]).astype(float)
                    doc["materials"][q["material"]].setdefault("pbrMetallicRoughness", {})["baseColorFactor"] = [float(x) for x in c.mean(0)[:3]] + [1]
        return doc, data

    parts = glb_pack.parts

    def named(p):
        out, names = parts(p)
        if os.path.basename(p)[:-4] in ("longwake", "driftsaber"):
            out = {WALKS.get(n, n): dict(q, parent=WALKS.get(q["parent"], q["parent"])) for n, q in out.items()}
        return out, names

    glb_pack.load, glb_pack.parts, glb_pack.painted = load, named, True
    return glb_pack


def row(i):
    f, size, gait, hover, soft, big, scale = KINDS[i]
    return dict(id=i, fam="sky", rank=6, s=size, root=[2, 2, 2], rootY=1.0, hip=float(hover), gait=gait, boss=big in ("mid", "boss") or None, scale=scale,
                file=hashlib.sha1(open(path(i), "rb").read() + open(os.path.join(HERE, "glb_pack.py"), "rb").read()).hexdigest())


def make(i):
    import mk_kinds as mk

    k = mk.KINDS[i]
    m = painted().mon(i, path(i), k, k["s"] / KINDS[i][6], KINDS[i][4])
    m.size = k["s"]
    return m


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
    mk.FAMS["sky"] = list(KINDS)
    mk.make = make
    P.MAKE = make
    P.DEST = os.path.join(P.ROOT, "src", "shared", "Hunter", "SkyPack")
    S.DEST = os.path.join(P.ROOT, "src", "shared", "Hunter", "SkySolids")
    S.NEAR, S.FIRST = NEAR, FIRST
    S.OWN = {}
    MR.size_of = lambda i, kinds: KINDS[i][5]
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
        # (that list is the other monsters')
        if had is not None:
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
        V.sheet([S.model(i) for i in ids], a[0], int(opt.get("px", 300)), views, False, False, cols=int(opt.get("cols", 1)))
    else:
        raise SystemExit(__doc__)


if __name__ == "__main__":
    # (its designs are looked up by their module's name: this one's, not __main__'s)
    import mk_sky

    mk_sky.main()
