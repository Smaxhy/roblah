"""the humanoids: every kind with a body like a man's, built from its own knobs (Hunter/Monsters' b),
then given what makes it itself (EXTRA)"""
import math
from mk_core import *  # noqa: F401,F403
from mk_core import A, G
import mk_bodies as B
import mk_gear as X
import mk_heads as H
import mk_wear as W_
from mk_kinds import DESIGNS, KINDS, design, new
import mk_core as K

EXTRA = {}
OVER = {}  # id -> p: the body's numbers, b: knobs, s: colours of its own


def extra(*ids):
    def put(fn):
        for i in ids:
            EXTRA[i] = fn
        return fn

    return put


# the bodies, by head and build: numbers for mk_bodies.biped
BODY = {
    ("goblin", "lean"): dict(build="lean", hunch=24, claws="claw", feet="bare", gut=0.25, armout=0.16, armw=0.44, leg=1.42, legw=0.54, td=1.0, head=0.80, stance=0.40, headz=0.02, pecs=False),
    ("goblin", "normal"): dict(build="normal", hunch=10, claws="claw", feet="bare", gut=0.15, armout=0.18, armw=0.66, leg=1.85, legw=0.72, tw=2.05, head=0.82, stance=0.48),
    ("goblin", "slender"): dict(build="slender", hunch=16, claws="claw", feet="bare", gut=0.2, armout=0.14, armw=0.40, leg=1.7, legw=0.48, tw=1.30, th=1.55, td=0.90, head=0.82, stance=0.36, pecs=False),
    ("goblin", "stocky"): dict(build="stocky", hunch=16, claws="claw", feet="bare", gut=0.35, armout=0.18, armw=0.62, leg=1.25, legw=0.70, tw=1.95, th=1.6, td=1.25, head=0.84, stance=0.50, pecs=False),
    ("kobold", "lean"): dict(build="lean", hunch=24, claws="claw", feet="bare", digi=True, gut=0.20, armout=0.14, armw=0.40, leg=1.50, legw=0.56, tw=1.35, th=1.6, td=0.95, head=0.70, stance=0.38, pecs=False, headz=0.10),
    ("kobold", "slender"): dict(build="slender", hunch=16, claws="claw", feet="bare", digi=True, armout=0.12, armw=0.34, leg=2.1, legw=0.50, tw=1.12, th=1.75, td=0.78, head=0.62, stance=0.32, pecs=False, headz=0.10),
    ("kobold", "stocky"): dict(build="stocky", hunch=28, claws="claw", feet="bare", digi=True, gut=0.30, armout=0.20, armw=0.56, leg=1.20, legw=0.66, tw=1.70, th=1.5, td=1.20, head=0.74, stance=0.46, pecs=False, headz=0.12),
    ("orc", "normal"): dict(build="normal", hunch=9, feet="boot", tw=2.35, armw=0.80, legw=0.86, th=2.15, arm=2.35, head=0.72, armout=0.22, waist=0.84),
    ("orc", "hulking"): dict(build="hulking", hunch=12, feet="boot", tw=2.95, armw=1.0, legw=1.0, leg=1.9, head=0.76, armout=0.24),
    ("orc", "slender"): dict(build="normal", hunch=12, feet="boot", tw=1.80, armw=0.60, legw=0.66, th=2.1, arm=2.3, head=0.70, armout=0.18, waist=0.80),
    ("orc", "stocky"): dict(build="stocky", hunch=10, feet="boot", tw=2.5, armw=0.86, legw=0.9, gut=0.25, head=0.76, armout=0.20),
    ("orc", "lean"): dict(build="normal", hunch=14, feet="boot", tw=1.95, armw=0.62, legw=0.68, th=2.0, arm=2.35, head=0.72, armout=0.18, waist=0.78),
    ("troll", None): dict(build="hulking", hunch=26, feet="bare", claws="claw", tw=2.55, th=2.55, td=1.55, armw=0.84, arm=3.55, leg=1.95, legw=0.92, gut=0.25, head=0.78, armout=0.30, headz=0.16),
    ("ogre", None): dict(build="hulking", hunch=17, claws="claw", feet="bare", gut=0.55, waist=1.02, head=0.80, headz=0.08, leg=1.95, legw=1.12, armw=1.02, arm=2.62, armout=0.24),
    ("human", "giant"): dict(build="giant", hunch=8, feet="boot", tw=2.75, armw=0.95, legw=1.0, head=0.62, armout=0.22, gut=0.10),
    ("human", None): dict(build="normal", hunch=4, feet="boot", head=0.62),
    ("elf", "slender"): dict(build="slender", hunch=3, feet="boot", head=0.52, armout=0.12, pecs=False, tw=1.42, armw=0.40, legw=0.50, leg=2.45),
    ("elf", "normal"): dict(build="normal", hunch=3, feet="boot", head=0.56, armout=0.15, tw=1.75, armw=0.54, legw=0.64, leg=2.3, waist=0.74),
    ("dwarf", "stocky"): dict(build="stocky", hunch=6, feet="boot", tw=2.35, th=1.75, td=1.45, armw=0.80, arm=1.95, leg=1.15, legw=0.88, head=0.80, stance=0.56, armout=0.20, gut=0.25),
    ("lizard", None): dict(build="normal", hunch=16, feet="bare", claws="claw", digi=True, tw=1.90, armw=0.62, legw=0.82, leg=2.1, head=0.66, armout=0.18, waist=0.78, headz=0.22),
    ("draconic", None): dict(build="normal", hunch=12, feet="bare", claws="claw", digi=True, tw=2.35, armw=0.80, legw=0.95, leg=2.25, th=2.25, head=0.72, armout=0.22, waist=0.80, headz=0.24),
    ("demon", None): dict(build="normal", hunch=8, feet="hoof", claws="claw", digi=True, tw=2.20, armw=0.72, legw=0.86, leg=2.35, head=0.66, armout=0.20, waist=0.74),
    ("lycan", None): dict(build="hulking", hunch=24, feet="bare", claws="claw", digi=True, tw=2.55, th=2.35, td=1.45, armw=0.78, arm=3.05, legw=0.95, leg=2.25, head=0.68, armout=0.24, waist=0.70, headz=0.26),
    ("skull", None): dict(build="skeletal", hunch=8, feet="bare", pecs=False, armout=0.12, fingers=3),
    ("ghoul", None): dict(build="lean", hunch=30, feet="bare", claws="claw", tw=1.45, th=1.9, td=0.80, armw=0.40, arm=2.75, leg=1.75, legw=0.48, head=0.66, armout=0.18, waist=0.62, pecs=False, headz=0.10),
    ("mushroom", None): dict(build="stocky", hunch=4, feet="bare", tw=1.55, th=1.35, td=1.30, armw=0.50, arm=1.45, leg=0.85, legw=0.66, head=0.62, armout=0.18, gut=0.25, pecs=False, stance=0.44),
    ("helm", None): dict(build="normal", hunch=2, feet="boot", tw=2.3, armw=0.78, legw=0.86, head=0.64, armout=0.22, pecs=False),
    ("bull", None): dict(build="hulking", hunch=11, claws=None, feet="hoof", digi=True, waist=0.80, head=0.82, headz=0.10, leg=2.35, legw=1.02, armw=1.04, arm=2.75, tw=3.15, th=2.55),
    ("croc", None): dict(build="hulking", hunch=22, feet="bare", claws="claw", tw=2.65, th=2.25, td=1.60, armw=0.95, arm=2.65, leg=1.75, legw=1.05, head=0.80, armout=0.24, gut=0.35, headz=0.30),
}


def params(b):
    h, bd = b.get("head"), b.get("build", "normal")
    p = BODY.get((h, bd)) or BODY.get((h, None)) or BODY[("human", None)]
    return dict(p)


def colours(k, b):
    """what the body's and the clothes' slots are for this kind"""
    c, a = K.hexc(k["c"]), K.hexc(k["a"])
    g = lambda n, d: K.hexc(b[n]) if isinstance(b.get(n), str) and b[n].startswith("#") else d  # noqa: E731
    o = b.get("outfit", "none")
    skin = c
    s = dict(torso=skin, sleeve=skin, legs=skin, foot=skin)
    leather = g("leather", (104, 74, 50))
    lum = sum(leather) / 3
    if lum < 58:  # (never so dark that its folds are lost)
        leather = tuple(x * (58 / max(lum, 1)) * 0.75 + 58 * 0.25 for x in leather)
    metal = g("metal", (126, 130, 142))
    lum = sum(metal) / 3
    if lum < 74:
        metal = tuple(x * (74 / max(lum, 1)) * 0.8 + 74 * 0.2 for x in metal)
    cloth = g("cloth", g("cloak", g("cape", a)))
    if o in ("leather", "plate", "fur", "tunic"):
        s.update(legs=K.mul(leather, 0.62), foot=K.mul(leather, 0.80), sleeve=K.mul(cloth, 0.85) if o == "leather" else skin if o == "fur" else K.mul(metal, 0.55) if o == "plate" else cloth)
    if o in ("robe", "robe_tatters"):
        s.update(torso=cloth, sleeve=cloth, legs=K.mul(cloth, 0.6), foot=K.mul(leather, 0.7))
    belly = g("belly", K.mix(K.mul(c, 1.16), (236, 214, 170), 0.26))
    if o in ("robe", "robe_tatters", "plate", "leather", "tunic", "fur"):
        s["torso"] = K.mul(cloth, 0.8) if o != "fur" else skin
        belly = s["torso"] if o != "fur" else K.mul(leather, 1.1)
    s.update(belly=belly, skin2=belly, leather=leather, metal=metal, cloth=cloth, cloth2=K.mix(cloth, K.mul(a, 0.8), 0.55) if K.hexc(k["a"]) != tuple(cloth) else K.mul(cloth, 0.62), cloth3=(168, 142, 104),
             belt=K.mul(leather, 0.62), fur=g("maneC", K.mix(g("pelt", (150, 132, 112)), (230, 226, 220), 0.15)), hair=g("hair", (62, 48, 42)), trim=g("trim", (198, 160, 82)), plume=g("cape", K.mix(a, (190, 60, 48), 0.5)), glass=(120, 206, 150), lamp=(255, 224, 150), pot=(116, 72, 54), rope=(176, 148, 102),
             ice=(168, 220, 248), shield=K.mix(metal, a, 0.35), cap=a, stem=(226, 212, 184), paint=g("paint", (196, 60, 48)))
    s["skin"] = skin
    if isinstance(b.get("runes"), str):
        s["glow"] = K.hexc(b["runes"])
    return s


def head(m, b, k):
    h = b.get("head")
    if h == "goblin":
        H.goblin(m, ears=1.05 if not b.get("hood") else 0.8)
    elif h == "kobold":
        reptile(m, muzzle=0.85, mw=0.9, horns=0.7, crest=0, ears=True)
    elif h == "orc":
        H.brute(m, ears=0.45, tusks=1.0)
    elif h == "troll":
        H.brute(m, ears=0.9, tusks=0.65, nose="long", jawk=0.95, brow=1.0)
        hr = b.get("hair")
        if hr:
            H.hairdo(m, m.F["headc"], m.F["headr"], "hair", b.get("hairStyle", "wild"))
    elif h == "ogre":
        H.brute(m, ears=0.45, tusks=1.2, jawk=1.12, brow=1.1, eyek=1.15)
    elif h in ("human", "elf", "dwarf"):
        e = 1.5 if h == "elf" else 0
        hs = "hair" if b.get("hair") or h == "dwarf" else None
        H.human(m, ears=e, hair=hs if not b.get("hood") and b.get("helm", "none") == "none" else None, style=b.get("hairStyle", "long"), chin=1.05 if h == "elf" else 0.95, wide=1.12 if h == "dwarf" else 0.96 if h == "elf" else 1.0, eslant=14 if h == "elf" else 6, brow=0.7, beard=None)
        if h == "dwarf":
            m.F["wide"] = 1.12
            H.beard_(m, m.F["headc"], m.F["headr"], "beard" if False else "hair", wide=1.12, L=1.75, braid=bool(b.get("beads") or k["rank"] >= 4))
    elif h == "lizard":
        reptile(m, muzzle=1.15, crest=5)
    elif h == "draconic":
        reptile(m, muzzle=1.05, horns=1.5, crest=4, mw=1.1)
    elif h == "croc":
        reptile(m, muzzle=1.9, mw=1.15, crest=4, bumps=True)
    elif h == "demon":
        H.brute(m, ears=0.8, tusks=0.55, jawk=0.88, brow=1.05, eyek=1.15)
        c, r = m.F["headc"], m.F["headr"]
        g = horn("horn", [c + A((0.45 * r, 0.62 * r, -0.30 * r)), c + A((0.85 * r, 1.05 * r, -0.10 * r)), c + A((1.15 * r, 1.45 * r, 0.35 * r)), c + A((0.95 * r, 2.05 * r, 0.45 * r))], 0.21 * r, n=6, rings=0.1, mid=1)
        m.add("Head", g + g.mirror())
    elif h == "lycan":
        H.beast(m, muzzle=0.95, ears="wolf", eark=1.0, fangs=1.25, cheek="hair", brow=1.1)
    elif h == "skull":
        bonehead(m)
    elif h == "ghoul":
        H.brute(m, ears=0.5, tusks=0, nose="none", jawk=0.85, brow=0.7, eyek=1.3)
        c, r = m.F["headc"], m.F["headr"]
        m.add("Head", spike("dark", c + A((0, -0.22 * r, -0.92 * r)), c + A((0, 0.02 * r, -0.90 * r)), 0.10 * r, n=3, box=0) + teeth("bone", [c + A((-0.4 * r, -0.26 * r, -0.86 * r)), c + A((0, -0.28 * r, -1.0 * r)), c + A((0.4 * r, -0.26 * r, -0.86 * r))], (0, -1, 0), 0.22 * r, 0.07 * r, 7))
    elif h == "mushroom":
        mushroom_head(m, b)
    elif h == "helm":
        c, r, q = H._at(m, None, None, "Head", 0.85, -0.05)
        W_.helm(m, "visor", "metal", "trim", 1.0)
    elif h == "bull":
        H.bull(m, horns=1.0, mane="hair")
    return m


def reptile(m, c=None, r=None, J="Head", slot="skin", low="skin2", muzzle=1.0, mw=1.0, horns=0.0, crest=5, bumps=False, ears=False, frill=0.0, wide=1.0, eyek=1.0, fangs=1.0, hornslot="horn"):
    """a lizard's, a kobold's, a dragon's: a wedge of a skull, a scaled brow, a jaw full of teeth"""
    c, r, h = H._at(m, c, r, J, 0.30, -0.40)
    k = r
    ml = 1.25 * k * muzzle
    g = limb(slot, [h + A((0, 0.02 * k, 0.66 * k)), h + A((0, 0.14 * k, 0.05 * k)), h + A((0, 0.05 * k, -0.52 * k))], [(0.52 * k * wide, 0.56 * k), (0.74 * k * wide, 0.68 * k), (0.52 * k * wide, 0.46 * k)], n=8, sq=0.2, cap=(0.4, 0.2))
    a = h + A((0, -0.02 * k, -0.48 * k))
    e = a + A((0, -0.16 * k, -ml))
    g = g + limb(slot, [a, lerp(a, e, 0.55) + A((0, 0.03 * k, 0)), e], [(0.46 * k * mw * wide, 0.34 * k), (0.36 * k * mw, 0.24 * k), (0.27 * k * mw, 0.19 * k)], n=8, sq=0.4, cap=(0.1, 0.4), box=0.8)
    for s in (1, -1):
        g = g + blob("dark", e + A((s * 0.14 * k * mw, 0.12 * k, -0.02 * k)), 0.055 * k, seg=(3, 5), box=0)
        g = g + limb(slot, [h + A((s * 0.16 * k, 0.36 * k, -0.78 * k)), h + A((s * 0.46 * k * wide, 0.50 * k, -0.48 * k)), h + A((s * 0.66 * k * wide, 0.52 * k, -0.02 * k))], [0.08 * k, 0.15 * k, 0.05 * k], n=5, box=0, tone=0.94)
        g = g + teeth("bone", [e + A((s * 0.24 * k * mw, -0.12 * k, 0.08 * k)), a + A((s * 0.40 * k * mw, -0.20 * k, 0.05 * k))], (0, -1, 0), 0.17 * k * fangs, 0.055 * k, 5)
        if bumps:
            for i in range(4):
                g = g + blob(slot, lerp(e, a, 0.15 + 0.25 * i) + A((s * 0.20 * k, (0.20 + 0.03 * i) * k, 0)), 0.08 * k, seg=(3, 5), box=0, tone=1.12)
    g = g + eyes(h + A((0.47 * k * wide, 0.26 * k, -0.52 * k)), 0.32 * k * eyek, 0.24 * k * eyek, 20, out=0.95, pupil="dark")
    if horns:
        q = horn(hornslot, [h + A((0.40 * k, 0.52 * k, 0.35 * k)), h + A((0.55 * k, 0.75 * k, 0.75 * k * horns)), h + A((0.62 * k, 0.70 * k, 1.35 * k * horns)), h + A((0.55 * k, 0.95 * k, 1.75 * k * horns))], 0.17 * k, n=5, mid=1, rings=0.08)
        g = g + q + q.mirror()
    if ears or frill:
        f = frill or 0.55
        q = plate("skin2", [(0, -0.30 * k), (0.55 * k * f * 1.6, -0.55 * k * f), (0.85 * k * f * 1.6, 0.05 * k), (0.60 * k * f * 1.6, 0.55 * k * f), (0, 0.30 * k)], h + A((0.60 * k * wide, 0.10 * k, 0.40 * k)), unit(A((0.8, 0.1, 0.6))), UP, 0.03, 0.04, box=0.3)
        g = g + q + q.mirror()
    for i in range(crest):
        p = h + A((0, (0.72 - 0.05 * i) * k, (-0.35 + 0.27 * i) * k))
        g = g + spike("horn2", p, p + A((0, 0.42 - 0.03 * i, 0.28)) * k, 0.13 * k, n=4, flat=0.5, ref=(0, 0, 1), box=0)
    m.add(J, g)
    jw = "Jaw" + J[4:]
    jp = h + A((0, -0.24 * k, 0.05 * k))
    m.joint(jw, J, jp)
    R = rotm("x", -10)
    ja = a + A((0, -0.34 * k, 0.05 * k)) - jp
    jb = e + A((0, -0.22 * k, 0.08 * k)) - jp
    q = limb(low, [A((0, 0, 0.1 * k)), ja, jb], [(0.46 * k * mw * wide, 0.17 * k), (0.36 * k * mw, 0.14 * k), (0.22 * k * mw, 0.10 * k)], n=7, sq=0.4, cap=(0.2, 0.4), box=0.6)
    q = q + limb("gum", [ja + A((0, 0.10 * k, 0)), jb + A((0, 0.08 * k, 0.05 * k))], [(0.27 * k * mw, 0.05 * k), (0.14 * k * mw, 0.04 * k)], n=6, box=0)
    for s in (1, -1):
        q = q + teeth("bone", [jb + A((s * 0.18 * k * mw, 0.05 * k, 0.06 * k)), ja + A((s * 0.32 * k * mw, 0.09 * k, 0.05 * k))], (0, 1, 0), 0.15 * k * fangs, 0.05 * k, 4)
    m.add(jw, q.turn(R).move(jp))
    m.F["muzzle"] = e
    m.F["helmy"] = 0.20
    return m


def bonehead(m, c=None, r=None, J="Head", slot="bone", horns=None):
    c, r, h = H._at(m, c, r, J, 0.80, -0.08)
    k = r
    g = blob(slot, h + A((0, 0.18 * k, 0.10 * k)), (0.82 * k, 0.80 * k, 0.90 * k), seg=(6, 10), k=2.5)
    g = g + block(slot, h + A((0, -0.36 * k, -0.44 * k)), (0.88 * k, 0.48 * k, 0.66 * k), 0.10 * k, box=0.3)
    for s in (1, -1):
        g = g + blob("dark", h + A((s * 0.34 * k, 0.04 * k, -0.72 * k)), (0.26 * k, 0.23 * k, 0.16 * k), seg=(4, 7), box=0)
        g = g + limb(slot, [h + A((s * 0.62 * k, -0.14 * k, -0.40 * k)), h + A((s * 0.52 * k, -0.18 * k, -0.76 * k))], 0.10 * k, n=5, box=0, tone=1.06)
        g = g + limb(slot, [h + A((s * 0.08 * k, 0.26 * k, -0.84 * k)), h + A((s * 0.40 * k, 0.34 * k, -0.84 * k)), h + A((s * 0.70 * k, 0.22 * k, -0.52 * k))], 0.10 * k, n=5, box=0)
    g = g + eyes(h + A((0.34 * k, 0.04 * k, -0.82 * k)), 0.22 * k, 0.18 * k, 8, socket=None)
    g = g + spike("dark", h + A((0, -0.28 * k, -0.80 * k)), h + A((0, -0.04 * k, -0.82 * k)), 0.12 * k, n=3, box=0)
    for i in range(5):
        g = g + block(slot, h + A(((i - 2) * 0.17 * k, -0.62 * k, -0.68 * k)), (0.13 * k, 0.17 * k, 0.12 * k), 0.01, box=0, tone=1.1)
    m.add(J, g)
    jw = "Jaw" + J[4:]
    jp = h + A((0, -0.38 * k, 0.12 * k))
    m.joint(jw, J, jp)
    q = limb(slot, [h + A((-0.62 * k, -0.42 * k, 0.10 * k)), h + A((-0.52 * k, -0.86 * k, -0.34 * k)), h + A((0, -0.94 * k, -0.72 * k)), h + A((0.52 * k, -0.86 * k, -0.34 * k)), h + A((0.62 * k, -0.42 * k, 0.10 * k))], [(0.10 * k, 0.12 * k)] * 5, n=5, box=0.3, ref=(0, 0, 1))
    for i in range(5):
        q = q + block(slot, h + A(((i - 2) * 0.16 * k, -0.78 * k, -0.66 * k + 0.05 * abs(i - 2) * k)), (0.12 * k, 0.17 * k, 0.11 * k), 0.01, box=0, tone=1.08)
    m.add(jw, q)
    return m


def mushroom_head(m, b, cap=1.0, tall=1.0, spots=6):
    c, r, h = H._at(m, None, None, "Head", 0.62, -0.05)
    k = r
    g = blob("stem", h + A((0, -0.05 * k, 0)), (0.74 * k, 0.70 * k, 0.70 * k), seg=(5, 9), k=2.4)
    g = g + eyes(h + A((0.27 * k, 0.05 * k, -0.68 * k)), 0.30 * k, 0.26 * k, 12)
    g = g + block("dark", h + A((0, -0.32 * k, -0.66 * k)), (0.30 * k, 0.09 * k, 0.08 * k), 0.01, box=0)
    y = h + A((0, 0.42 * k, 0.05 * k))
    R0 = 1.75 * k * cap
    g = g + lathe("cap", [(-0.20 * k, R0 * 0.98), (0.0, R0 * 1.04), (0.42 * k * tall, R0 * 0.86), (0.86 * k * tall, R0 * 0.50), (1.06 * k * tall, R0 * 0.12)], n=12, at=y, box=1.2)
    g = g + lathe("gill", [(-0.10 * k, 0.55 * k), (-0.24 * k, R0 * 0.95)], n=12, at=y, box=0)
    for i in range(spots):
        a = i * 2.4
        q = 0.80 if i % 2 else 0.45
        p = y + A((math.cos(a) * R0 * q, (0.50 if i % 2 else 0.92) * k * tall, math.sin(a) * R0 * q))
        g = g + blob("spot", p, (0.20 * k, 0.12 * k, 0.20 * k), seg=(3, 6), box=0)
    m.add("Head", g)
    m.F["capr"] = R0
    m.F["crown"] = y + A((0, 1.0 * k * tall, 0))
    return m


def folk(k, slots=None, dressed=True, weapon=True, over=None, headfn=None, b=None):
    """a kind, from its knobs"""
    b = dict(k.get("b") or {}) if b is None else dict(b)
    O = OVER.get(k["id"], {})
    b.update(O.get("b", {}))
    p = params(b)
    p.update(O.get("p", {}))
    p.update(over or {})
    s = colours(k, b)
    s.update(horn2=K.mul(K.hexc(k["a"]), 0.9), gill=K.mul(s["stem"], 0.8), spot=(240, 228, 206))
    s.update(O.get("s", {}))
    s.update(slots or {})
    o = b.get("outfit", "none")
    if o in ("none", "rags", "bones") and p.get("feet") == "boot" and b.get("head") not in ("elf", "human", "dwarf", "helm"):
        p["feet"] = "bare"
        p.setdefault("claws", "claw")
    m = new(k, **s)
    gut = p.get("gut", 0.0)
    if b.get("head") == "skull":
        skeleton(m, p)
    else:
        B.biped(m, p.pop("build"), torsoslot="torso", sleeve="sleeve", legslot="legs", footslot="foot", belly="belly", **p)
    m.F["P"]["gut_"] = gut
    (headfn or head)(m, b, k)
    if b.get("tail"):
        F = m.F
        t = b.get("head") in ("kobold", "lizard", "draconic", "croc")
        B.tail(m, "Torso", F["hip"] + A((0, 0.12, F["td"] * 0.38)), (0, -0.30, 1), n=3 if t else 2, L=F["leg"] * (0.42 if t else 0.5), r=F["td"] * (0.24 if t else 0.12), slot="skin", droop=0.18, tip="spade" if b.get("head") == "demon" else None, up=0.15 if not t else 0.12, spines="horn2" if b.get("head") in ("draconic", "croc", "lizard") else None)
    if dressed:
        wear_(m, k, b)
    if weapon:
        W_.weapon(m, b.get("weapon"), b.get("off"), b)
    return m


def skeleton(m, p):
    """bones: a spine, ribs, a hip, long limbs with knobs at the joints"""
    from mk_fam_dead import ribs

    bd = p.pop("build")
    B.biped(m, bd, flesh=False, skin="bone", belly=None, **p)
    F = m.F
    hip, ch, tw, td, th = F["hip"], F["chest"], F["tw"], F["td"], F["th"]
    sp = F["spine"]
    g = limb("bone", [sp(0.02), sp(0.30) + F["back"] * 0.05, sp(0.60) + F["back"] * td * 0.2, sp(1.02)], [0.12, 0.10, 0.11, 0.09], n=6, box=0.4)
    for i in range(6):
        g = g + spike("bone", sp(0.12 + 0.15 * i) + F["back"] * 0.12, sp(0.10 + 0.15 * i) + F["back"] * 0.30, 0.08, n=4, box=0)
    for s in (1, -1):
        g = g + plate("bone", [(-0.30, 0.26), (0.10, 0.34), (0.34, 0.10), (0.24, -0.22), (-0.10, -0.30), (-0.32, -0.02)], hip + A((s * tw * 0.20, 0.04, 0)), unit(A((s, 0, -0.45))), UP, 0.07, 0.06, box=0.4)
    m.add("Torso", g)
    ribs(m, ch - A((0, th * 0.06, 0)), tw * 0.96, th * 0.56, td * 0.98, joint=F["chestJ"], hunch=F["hunch"])
    m.add(F["chestJ"], limb("bone", [sp(0.93) + A((-tw * 0.5, 0, 0)), sp(0.96) - F["back"] * td * 0.3, sp(0.93) + A((tw * 0.5, 0, 0))], 0.075, n=5, box=0))

    def bone(a, b, r):
        d = unit(b - a)
        return limb("bone", [a, lerp(a, b, 0.14), lerp(a, b, 0.5), lerp(a, b, 0.86), b], [r * 1.65, r * 1.0, r * 0.85, r * 1.0, r * 1.6], n=6, sq=0.05, cap=(0.4, 0.4), box=1.0)

    r = F["armw"] * 0.34
    m.pair("Arm", bone(F["sh"], F["el"], r))
    m.pair(F["armJ"], bone(F["el"], F["wr"], r * 0.95))
    m.pair(F["handJ"], B.hand("bone", F["hand"], F["armw"] * 0.75, None, 3))
    hp = A((F["stance"], F["leg"] + 0.02, 0))
    r = F["legw"] * 0.36
    m.pair("Leg", bone(hp, F["knee"], r))
    m.pair(F["shinJ"], bone(F["knee"], F["ankle"], r))
    m.pair(F["shinJ"], B.foot("bone", F["ankle"][0], F["ankle"][2], F["legw"] * 2.6, F["legw"] * 1.35, 0.17, 3, "bone"))
    return m


def wear_(m, k, b):
    F = m.F
    o = b.get("outfit", "none")
    if o == "bones" and b.get("head") != "skull":
        W_.boneplate(m)
    W_.outfit(m, o, b)
    if b.get("pelt"):
        W_.collar(m, "fur", 12, 0.6, 0.5, rows=2)
    if b.get("mantle") or b.get("furCollar"):
        W_.collar(m, "fur", 12, 0.44, 0.36, rows=2 if b.get("mantle") else 1)
    if b.get("cape") or b.get("cloak"):
        W_.cape(m, "cape" if False else "cloth2" if not b.get("cape") else "plume", trim="trim" if o in ("plate", "robe") else None, rag=0.32 if o in ("rags", "robe_tatters") else 0.12)
    if b.get("hood"):
        W_.hood(m, "cloth", "cloth2", 1.06, 0.45)
        W_.shawl(m, "cloth", L=0.42)
    h = b.get("helm", "none")
    if h not in ("none", None):
        W_.helm(m, h)
    if b.get("crown") and h == "none":
        W_.crown(m, tall=1.5 if b.get("crownTall") else 1.0)
    if b.get("iceCrown"):
        W_.crown(m, "ice", None, 1.3, style="ice")
    if b.get("circlet"):
        W_.circlet(m)
    if b.get("halo"):
        W_.halo(m)
    if b.get("antlers"):
        W_.antlers(m)
    if b.get("plumes"):
        W_.plumes(m)
    if b.get("headband"):
        W_.headband(m, "paint")
    if b.get("goggles"):
        W_.goggles(m)
    if b.get("mask"):
        W_.facemask(m, "bone")
    if b.get("candle"):
        W_.onhead(m, W_.candle(0.9), (0, 0.85, 0.05))
    if b.get("quiver"):
        W_.quiver(m)
    if b.get("sheath"):
        g = X.sword(1.5 * F["arm"] / 2.2, 0.30, "belt", "trim", wearslot=None)
        c, (w, d) = W_.ribs_at(m, 0.05)
        m.add("Torso", g.turn(euler(x=148, z=12)).move(c + A((-w - 0.10, 0.10, -0.05))), gear=True)
    if b.get("bandolier"):
        W_.bandolier(m)
    if b.get("sack"):
        W_.sack(m)
    if b.get("pots"):
        W_.pots(m)
    if b.get("rope"):
        W_.rope(m)
    if b.get("trophies"):
        W_.trophies(m)
    if b.get("beads"):
        W_.beads(m, "bone", "glow")
    if b.get("banner"):
        g = X.banner(F["th"] * 1.75, F["tw"] * 0.46, F["th"] * 0.80, "paint", "wood")
        W_.onback(m, g, 0.45, 0.10, 0.0)
    if b.get("javelins"):
        W_.onback(m, X.javelins(3, 2.3 * F["arm"] / 2.2), 0.72, 0.16, 0.1, euler(z=-20))
    if b.get("moss"):
        W_.moss(m, F["chestJ"], F["spine"](1.0) + A((F["tw"] * 0.30, 0.02, 0.1)), 0.52, 2)
        W_.moss(m, F["chestJ"], F["spine"](0.99) + A((-F["tw"] * 0.34, 0.0, 0.1)), 0.46, 5)
        W_.moss(m, "Head", F["crown"] - A((0, 0.10 * F["headr"], 0)), 0.8 * F["headr"], 3)
    if b.get("mushrooms"):
        for i, (u, x) in enumerate(((0.96, 0.7), (0.80, -0.6), (0.66, 0.4), (0.92, -0.2))):
            m.add(F["chestJ"], W_.mushrooms(W_.rear(m, u, x, -0.05), 1.15 - 0.12 * i, 3, seed=i, d=F["back"] + A((x * 0.5, 0.7, 0))), gear=True)
    if b.get("vines"):
        W_.vines(m)
    if b.get("rockhide") or b.get("stony"):
        W_.rockhide(m)
    if b.get("icicles") or b.get("ice"):
        W_.icicles(m, F["armJ"] + "R", [F["el"] + A((0.1, 0, -0.2)), F["wr"] + A((0.1, 0, -0.2))], 0.45, 0.11, 5)
        W_.icicles(m, F["armJ"] + "L", [(F["el"] + A((0.1, 0, -0.2))) * A((-1, 1, 1)), (F["wr"] + A((0.1, 0, -0.2))) * A((-1, 1, 1))], 0.45, 0.11, 5)
        for s in (1, -1):
            W_.shards(m, F["chestJ"], F["spine"](0.95) + A((s * F["tw"] * 0.40, 0.05, 0.05)), (s * 0.7, 1, 0.3), 4, F["th"] * 0.40, 0.26, seed=3 + s)
    if b.get("frostfists"):
        W_.shards(m, F["handJ"] + "*", F["hand"] + A((0.1, 0, 0)), (0.5, -0.6, -0.8), 5, F["armw"] * 1.2, F["armw"] * 0.40, pair=True)
    if b.get("shards"):
        for i in range(3):
            W_.shards(m, F["chestJ"], W_.rear(m, 0.88 - 0.22 * i, 0.5 * (i % 2 * 2 - 1) * (i > 0), 0), F["back"] + A((0, 0.8, 0)), 4, 0.8, 0.24, "glow" if b.get("head") != "elf" else "ice", seed=i)
    if b.get("runes"):
        for s in (1, -1):
            for i in range(3):
                m.add(F["chestJ"], gem("glow", W_.front(m, 0.74 - 0.16 * i, s * (0.52 - 0.1 * i), 0.06), 0.09, 0.26, 0.06, n=4, box=0), gear=True)
    if b.get("forge"):
        g = block("metal", (0, 0, 0.26), (F["tw"] * 0.52, F["th"] * 0.44, 0.5), 0.10) + block("flame", (0, -0.05, 0.53), (F["tw"] * 0.30, F["th"] * 0.20, 0.06), 0.02, box=0.4)
        for s in (1, -1):
            g = g + lathe("metal", [(0, 0.12), (0.75, 0.11), (0.80, 0.16)], n=7, at=(s * F["tw"] * 0.18, F["th"] * 0.18, 0.28), box=0.5) + X.fire((s * F["tw"] * 0.18, F["th"] * 0.18 + 0.82, 0.28), 0.34, 0.14, 1)
        W_.onback(m, g, 0.62, 0.0)
    if b.get("drum"):
        g = lathe("wood", [(-0.32, 0.42), (0, 0.50), (0.32, 0.42)], n=10) + lathe("bone", [(0.32, 0.43), (0.38, 0.40)], n=10, box=0) + lathe("bone", [(-0.38, 0.40), (-0.32, 0.43)], n=10, box=0) + band("paint", (0, 0, 0), 0.50, 0.50, 0.14, 0.03, n=10, sq=0, box=0)
        c, (w, d) = W_.ribs_at(m, 0.12)
        m.add("Torso", g.turn(euler(x=-18)).move(c + A((0, 0.05, -d - 0.45))), gear=True)
    if b.get("shackles"):
        m.pair(F["armJ"], band("metal", F["wr"] + A((0, 0.05, 0)), F["armw"] * 0.42, F["armw"] * 0.42, 0.24, 0.07, n=8, box=0) + join([ring("metal", F["wr"] + A((F["armw"] * 0.4, -0.15 - 0.17 * i, 0.05)), 0.085, 0.03, n=6, axis=(1, 0, 0) if i % 2 else (0, 0, 1), m=4) for i in range(4)]), gear=True)
    if b.get("windkey"):
        g = limb("trim", [(0, 0, 0), (0, 0, 0.5)], 0.07, n=6, box=0)
        for s in (1, -1):
            g = g + ring("trim", (s * 0.24, 0, 0.62), 0.20, 0.06, n=9, axis=(0, 0, 1), m=4, box=0.3)
        W_.onback(m, g, 0.62, 0.0)
    if b.get("wings"):
        B.bat_wings(m, F["chestJ"], W_.rear(m, 0.86, 0.32, 0.02), span=F["th"] * 1.45, chord=F["th"] * 0.85, arm="skin", mem="wing", up=0.42, back=0.25)
    if b.get("paint"):
        for s in (1, -1):
            m.add("Head", limb("paint", [F["headc"] + A((s * 0.20 * F["headr"], -0.16 * F["headr"], -0.98 * F["headr"])), F["headc"] + A((s * 0.72 * F["headr"], -0.10 * F["headr"], -0.72 * F["headr"]))], [(0.05, 0.03)] * 2, n=4, box=0), gear=True)
        for i in range(3):
            m.add(F["chestJ"], limb("paint", [W_.front(m, 0.80 - 0.10 * i, -0.72, 0.03), W_.front(m, 0.76 - 0.10 * i, -0.30, 0.03)], [(0.06, 0.03)] * 2, n=4, box=0), gear=True)
    if b.get("scar"):
        m.add("Head", limb("skin2", [F["headc"] + A((0.52 * F["headr"], 0.45 * F["headr"], -0.74 * F["headr"])), F["headc"] + A((0.24 * F["headr"], -0.40 * F["headr"], -0.98 * F["headr"]))], [(0.045, 0.03)] * 2, n=4, box=0), gear=True)
    if b.get("flame") and b.get("weapon") != "whip":
        m.add("Head", X.fire(F["crown"] - A((0, 0.15, -0.1)), F["headr"] * 1.4, F["headr"] * 0.6, 4))
    fn = EXTRA.get(k["id"])
    if fn:
        fn(m, k, b)
    return m


def enlist():
    for i, k in KINDS.items():
        if (k.get("b") or {}).get("plan") == "humanoid" and i not in DESIGNS:
            DESIGNS[i] = folk
