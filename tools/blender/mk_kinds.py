"""
MONSTER KIT, THE KINDS (BitLeveling): every kind's own design, by id. A family's module (mk_fam_*.py)
fills DESIGNS[id] = fn(k) -> Mon; k is the kind's row (tools/blender/mk_dump.luau's out/mk_kinds.json).
    python mk_kinds.py list | pack | check
"""
import importlib
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import mk_core as K

OUT = os.path.join(HERE, "out")
KINDS = {k["id"]: k for k in json.load(open(os.path.join(OUT, "mk_kinds.json")))}
BOSSES = {k["id"]: k for k in json.load(open(os.path.join(OUT, "mk_bosses.json")))}
FAMS = {}
for k in KINDS.values():
    FAMS.setdefault(k["fam"], []).append(k["id"])

BASE = dict(dark=(28, 24, 30), bone=(228, 218, 190), wood=(104, 74, 48), leather=(104, 72, 46), metal=(128, 130, 140), edge=(214, 216, 224), trim=(196, 158, 78), stone=(120, 116, 110), claw=(226, 214, 186), horn=(196, 180, 146),
            gum=(150, 60, 66), hair=(60, 46, 40), cloth=(120, 60, 50), leaf=(92, 146, 62), glow=(140, 220, 255), flame=(255, 140, 50), flame2=(255, 214, 110), wing=(90, 70, 80), wing2=(60, 50, 60), moss=(96, 126, 60))


def new(k, **slots):
    """a Mon with the kind's own numbers (its root box: the size it is hit at) and colours"""
    s = dict(BASE)
    c, a, e = K.hexc(k["c"]), K.hexc(k["a"]), K.hexc(k["eye"])
    s.update(skin=c, skin2=K.mix(K.mul(c, 1.18), (236, 214, 170), 0.28), accent=a, eye=e, glow=e)
    b = k.get("b") or {}
    for n, v in (("cloth", b.get("cloth")), ("leather", b.get("leather")), ("metal", b.get("metal")), ("hair", b.get("hair")), ("trim", b.get("trim"))):
        if v:
            s[n] = K.hexc(v)
    s.update(slots)
    z = k["s"]
    m = K.Mon(k["id"], [x / z for x in k["root"]], k["rootY"] / z, s)
    m.size = z
    m.kind = k
    return m


DESIGNS = {}


def design(*ids):
    def put(fn):
        for i in ids:
            DESIGNS[i] = fn
        return fn

    return put


def bossids(id):
    """the bosses a design is for: itself, or the same one at each Gate rank (tb_place_a, _b...)"""
    id = id[5:] if id.startswith("boss_") else id  # (a boss whose id is a kind's too: Hunter/MonsterKit.forBoss)
    return [b for b in BOSSES if b == id or (b.startswith(id + "_") and len(b) == len(id) + 2)]


def design_of(id):
    """the design a kind or a boss id wears"""
    return id if id in DESIGNS else id[:-2] if id[:-2] in DESIGNS else id


def bossrow(id):
    """a boss's row: the kind it is, in its own colours"""
    b = BOSSES[bossids(id)[0]]
    p = b["pal"]
    k = dict(KINDS[b["kind"]])
    k.update(id=id, boss=b, c=p.get("c", k["c"]).lstrip("#"), a=p.get("a", k["a"]).lstrip("#"), eye=p.get("e", k["eye"]).lstrip("#"))
    return k


def make(id):
    k = KINDS.get(id) or bossrow(id)
    m = DESIGNS[id](k)
    return m


def expand(text):
    out = []
    for t in text.split(","):
        if t in FAMS:
            out += [i for i in FAMS[t] if i in DESIGNS]
        elif t == "all":
            out += [i for i in KINDS if i in DESIGNS]
        else:
            out.append(t)
    return out


sys.modules["mk_kinds"] = sys.modules[__name__]
for f in sorted(os.listdir(HERE)):
    if f.startswith("mk_fam_") and f.endswith(".py"):
        importlib.import_module(f[:-3])

LATE = ["form_grave"]

if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "list"
    if what == "list":
        for f, ids in FAMS.items():
            print("%-14s %s" % (f, " ".join(i if i in DESIGNS else i.upper() for i in ids)))
        print("%d of %d kinds" % (sum(i in DESIGNS for i in KINDS), len(KINDS)))
    elif what == "pack":
        import mk_pack

        # (LATE: added after the rest was packed. They go last, so the pages before them stay as they are)
        mk_pack.main([i for i in KINDS if i in DESIGNS] + sorted(i for i in DESIGNS if i not in KINDS and i not in LATE) + [i for i in LATE if i in DESIGNS], make)
