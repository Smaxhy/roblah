"""riders and centaurs: two bodies on one set of joints"""
import math
from mk_core import *  # noqa: F401,F403
from mk_core import A, G
import mk_core as K
import mk_bodies as B
import mk_gear as X
import mk_heads as H
import mk_wear as W
import mk_fam_beasts as BE
from mk_fam_folk1 import hold
from mk_fam_folk2 import folk
from mk_fam_wolves import wolf
from mk_kinds import design, new

KEEP = {"eye", "glow", "dark", "bone", "flame", "flame2"}


def graft(m, sub, prefix="", names=None, k=1.0, move=(0, 0, 0), parent=None, into=None, drop=()):
    """another body put onto this one: its joints (renamed by names), its colours (prefixed). into:
    joints whose pieces go on another joint, with the turn they are held at: {joint: (new, fn)}"""
    names, into = names or {}, into or {}
    mv = A(move)
    f = lambda p: A(p) * k + mv  # noqa: E731
    nm = lambda s: s if s in KEEP or not prefix else prefix + s  # noqa: E731
    for s, c in sub.slots.items():
        m.slots[nm(s)] = c
    m.glow |= {nm(s) for s in sub.glow}
    m.solid |= {nm(s) for s in sub.solid}
    m.clear.update({nm(s): v for s, v in sub.clear.items()})
    for j in sub.order:
        if j in into or j in drop:
            continue
        q = sub.joints[j]
        pa = q["parent"]
        while pa in into:
            pa = into[pa][0]
        m.joint(names.get(j, j), parent if pa is None else names.get(pa, pa), f(q["at"]))
    for j, g, r, p, e in sub.pieces:
        if j in drop:
            continue
        g = G(list(g.v), list(g.f), [nm(s) for s in g.s], list(g.t), [(c, R, z, nm(s), t, sh) for c, R, z, s, t, sh in g.boxes])
        if j in into:
            to, fn = into[j]
            g = fn(g)
            j = to
        m.pieces.append((names.get(j, j), g.scale(k).move(*mv), r, p, e))
    return m


def seated(sub, up=72, out=30, knee=-78):
    """a rider's legs, bent round a saddle: what `into` needs"""
    F = sub.F
    into = {}
    for s, S in ((1, "R"), (-1, "L")):
        hp = sub.joints["Leg" + S]["at"]
        kn = sub.joints["Shin" + S]["at"]
        R1 = rotm("z", s * out * 0.35) @ rotm("y", -s * out) @ rotm("x", up)
        R2 = R1 @ rotm("x", knee)
        into["Leg" + S] = ("Torso", lambda g, R=R1, o=hp: g.move(*-o).turn(R).move(*o))
        into["Shin" + S] = ("Torso", lambda g, R=R2, R0=R1, o=hp, q=kn: g.move(*-q).turn(R).move(*(o + R0 @ (q - o))))
    return into


def rider(k, mount, rk, scale, seat, lean=0, **o):
    """mount: a Mon on all fours; rk: the rider's own row"""
    m = new(k)
    m.slots = {}
    graft(m, mount, "m", {"Head": "HeadM", "Jaw": "JawM"})
    m.F = dict(mount.F)
    r = folk(rk)
    hip = r.F["hip"]
    graft(m, r, "", None, scale, A(seat) - hip * scale, "Body", seated(r, **o))
    return m, r


@design("goblin_wolfrider")
def _(k):
    mt = new(dict(k, c="6a6668", a="50484c"), hair=(66, 58, 62), skin2=(150, 140, 134), claw=(60, 54, 58), bone=(232, 222, 196), leather=(122, 82, 54), cloth=(176, 60, 48), trim=(196, 150, 80), rope=(180, 150, 110))
    wolf(mt, 1.1, hs=0.62, L=2.5, leg=1.45, W_=1.05, H=1.25)
    F = mt.F
    # saddle, girth, reins, a muzzle strap, bones at its collar
    y, rx, ry = F["section"](0.05)
    mt.add("Body", band("leather", (0, y, 0.05), rx * 1.04, ry * 1.04, 0.22, 0.05, n=10, sq=0.1, R=rotm("x", 90), box=0), gear=True)
    mt.add("Body", blob("cloth", (0, y + ry * 0.92, 0.10), (rx * 1.05, 0.22, 0.62), seg=(4, 9), box=0.5) + blob("leather", (0, y + ry + 0.12, 0.08), (rx * 0.62, 0.17, 0.42), seg=(4, 8), box=0) + block("leather", (0, y + ry + 0.32, 0.44), (rx * 1.0, 0.34, 0.12), 0.05, euler(x=-14), box=0), gear=True)
    c = F["headc"]
    m, r = rider(k, mt, dict(k, id="goblin_rider_"), 0.60, (0, y + ry + 0.20, 0.10), up=64, out=34)
    for s in (1, -1):
        p = c + A((s * 0.30, -0.10, -0.55))
        q = A((s * 0.34, y + ry + 0.85, -0.35))
        m.add("HeadM", limb("mleather", [p, p + A((s * 0.10, 0.10, 0.55))], 0.035, n=4, box=0), gear=True)
        m.add("Body", limb("mleather", [F["head"] + A((s * 0.28, 0.10, 0.1)), q], 0.025, n=3, box=0), gear=True)
    return m


@design("orc_boar_rider")
def _(k):
    mt = new(dict(k, c="82604a", a="786e64"), hair=(64, 46, 36), skin2=(166, 118, 96), leather=(112, 76, 52), metal=(126, 126, 134), trim=(200, 150, 76), bone=(238, 226, 196), claw=(70, 60, 54))
    BE.boar(mt, 0.72, 1.5, L=2.35, leg=1.05, W_=1.35, H=1.55)
    F = mt.F
    y, rx, ry = F["section"](0.10)
    mt.add("Body", band("leather", (0, y, 0.10), rx * 1.03, ry * 1.03, 0.26, 0.05, n=10, sq=0.1, R=rotm("x", 90), box=0) + blob("leather", (0, y + ry + 0.05, 0.10), (rx * 0.75, 0.22, 0.55), seg=(4, 8), box=0.4) + block("leather", (0, y + ry + 0.35, 0.58), (rx * 1.1, 0.45, 0.14), 0.05, euler(x=-14), box=0.2), gear=True)
    h, hr = F["headc"], F["headr"]
    # iron on its brow and its shoulders
    mt.add("Head", hull("metal", [h + A((s * x * hr, y_ * hr, z * hr)) for s in (1, -1) for x, y_, z in ((0.45, 0.85, -0.10), (0.36, 0.55, -1.05), (0.5, 0.45, -0.3), (0.10, 0.95, -0.4))]) + spike("metal", h + A((0, 0.75 * hr, -0.7 * hr)), h + A((0, 1.45 * hr, -1.35 * hr)), 0.13, n=5), gear=True)
    for s in (1, -1):
        mt.add("Body", blob("metal", A((s * F["W"] * 0.46, F["y"] + 0.30, F["zf"])), (0.22, 0.46, 0.50), seg=(4, 8), box=0.4) + spike("trim", A((s * F["W"] * 0.58, F["y"] + 0.35, F["zf"])), A((s * (F["W"] * 0.58 + 0.45), F["y"] + 0.65, F["zf"] - 0.1)), 0.12, n=5, box=0), gear=True)
    m, r = rider(k, mt, dict(k, id="orc_rider_", b=dict(k["b"], outfit="leather", head="orc")), 0.74, (0, y + ry + 0.28, 0.12), up=70, out=38)
    return m


def centaur(k, style):
    b = k["b"]
    big = style == "lancer"
    coat = K.hexc(b["coat"].lstrip("#"))
    coat = {"skirmisher": (168, 122, 82), "archer": (112, 78, 56), "lancer": (74, 60, 58)}[style]
    m = new(k, coat=coat, coat2=K.mix(coat, (236, 224, 204), 0.55 if style != "lancer" else 0.2), hoof=(58, 46, 42), hair={"skirmisher": (232, 206, 150), "archer": (58, 40, 32), "lancer": (36, 32, 36)}[style], skin=(206, 158, 120), skin2=(222, 180, 142), leather=(146, 104, 68), belt=(98, 66, 46), metal=(168, 174, 188), trim=(222, 178, 90), cloth=(140, 52, 48), cloth2=(98, 38, 40), edge=(222, 226, 234), wood=(116, 82, 56), plume=(196, 50, 48), feather=(232, 226, 212), eye=(255, 226, 140), glow=(255, 226, 140), rope=(200, 180, 140))
    B.quad(m, L=2.55, W_=1.08 if not big else 1.3, H=1.2 if not big else 1.42, leg=2.05, legw=0.36 if not big else 0.44, chest=1.0, hips=1.02, waist=0.90, neck=(0.45, 0.02), nr=0.44, slot="coat", belly="coat2" if style != "lancer" else "coat", paw="hoof", claws=None, pawslot="hoof", hock=0.30, stance=0.32)
    F = dict(m.F)
    # stockings of pale hair, a tail of it
    for J, z in (("Shin*1", F["zf"]), ("Shin*2", F["zb"] + 0.16)):
        for i in range(4):
            a = i * math.pi / 2 + 0.6
            x = F["W"] * 0.32 * 1.05 + 0.03
            m.pair(J, tuft("coat2", (x + math.cos(a) * 0.10, 0.52, z + math.sin(a) * 0.10), (math.cos(a) * 0.5, -1, math.sin(a) * 0.5), 0.42, 0.24, 0.0, up=(math.cos(a), 0, math.sin(a)), thick=0.3))
    t = F["tail"]
    m.joint("Tail", "Body", t)
    m.joint("Tail2", "Tail", t + A((0, -0.55, 0.42)))
    for i in range(3):
        m.add("Tail", tuft("hair", t + A(((i - 1) * 0.08, 0.02, -0.05)), ((i - 1) * 0.10, -0.45, 1), 1.0, 0.30, 0.45, thick=0.7))
        m.add("Tail2", tuft("hair", t + A(((i - 1) * 0.10, -0.45, 0.40)), ((i - 1) * 0.12, -1, 0.35), 1.45 - 0.2 * abs(i - 1), 0.32, 0.1, up=(0, 0, 1), thick=0.6))
    # the man, from the belt up
    n = F["head"]
    del m.joints["Head"]
    m.order.remove("Head")
    m.slots["beard"] = m.slots["hair"]
    r = new(dict(k, b={}), **m.slots)
    B.biped(r, "normal" if not big else "hulking", legs=False, hunch=4 if style != "lancer" else 8, tw=1.65 if not big else 2.25, th=1.85, td=0.92 if not big else 1.2, arm=2.05 if not big else 2.35, armw=0.56 if not big else 0.82, head=0.56)
    rf = r.F
    H.human(r, ears=0.6, hair="hair", style={"skirmisher": "long", "archer": "tail", "lancer": "long"}[style] if style != "archer" else "long", beard="short" if style == "lancer" else None)
    hip = rf["hip"]
    r.add("Torso", limb("skin", [hip + A((0, 0.25, 0)), hip - A((0, 0.45, 0.0))], [(rf["tw"] * 0.40, rf["td"] * 0.44), (0.48 if not big else 0.62, 0.50 if not big else 0.62)], n=9, sq=0.2, box=0.4))
    mv = n + A((0, 0.30, 0.02)) - hip
    graft(m, r, "", None, 1.0, mv, "Body")
    # (what it wears is fitted to the man, moved up with him)
    m.F = {q: v for q, v in rf.items()}
    for q in ("hip", "chest", "neck", "head", "sh", "el", "wr", "hand", "grip", "headc", "crown"):
        if q in m.F:
            m.F[q] = A(m.F[q]) + mv
    sp = rf["spine"]
    m.F["spine"] = lambda u: sp(u) + mv
    m.F["P"]["gut_"] = 0.0
    m.F["horse"] = F
    return m


@design("centaur_skirmisher")
def _(k):
    m = centaur(k, "skirmisher")
    W.belt(m)
    W.bandolier(m, pots=False)
    W.headband(m, "cloth")
    F, Q = m.F, m.F["horse"]
    # javelins in a case on the flank, a painted hand on its rump, feathers in the hair
    y, rx, ry = Q["section"](0.55)
    for s in (1, -1):
        m.add("Body", limb("leather", [(s * (rx + 0.14), y - 0.30, 0.95), (s * (rx + 0.14), y + 0.45, 0.35)], 0.17, n=7, box=0.6), gear=True)
        for i in range(3):
            p = A((s * (rx + 0.08 + 0.06 * i), y + 0.30, 0.45))
            m.add("Body", limb("wood", [p, p + A((0, 1.05 + 0.15 * i, -0.85))], 0.035, n=4, box=0) + spike("metal", p + A((0, 1.0 + 0.15 * i, -0.80)), p + A((0, 1.35 + 0.15 * i, -1.10)), 0.08, n=4, box=0), gear=True)
    for i in range(2):
        m.add("Head", B._feather("feather", "plume", F["headc"] + A((0.30, 0.25, 0.30)), A((0.35 + 0.2 * i, 0.9, 0.55)), 0.85, 0.20), gear=True)
    hold(m, X.spear(2.7, tip="leaf", down=1.1, size=0.9), 62)
    return m


@design("centaur_archer")
def _(k):
    m = centaur(k, "archer")
    W.outfit(m, "leather", k["b"]) if False else W.belt(m)
    W.pads(m, "leather", 0.40, "trim", side="L")
    W.headband(m, "cloth")
    W.beads(m, "bone")
    W.quiver(m)
    import mk_fam_folk1 as F1
    p = m.F["hand"] * A((-1, 1, 1))
    m.add(m.F["armJ"] + "L", X.bow(2.7, "wood", "trim").move(*(p + A((0, 0, -0.15)))), gear=True)
    Q = m.F["horse"]
    y, rx, ry = Q["section"](0.45)
    m.add("Body", blob("cloth", (0, y + ry * 0.80, 0.55), (rx * 1.12, 0.30, 0.55), seg=(4, 10), box=0.5) + block("leather", (rx + 0.12, y + 0.05, 0.6), (0.26, 0.52, 0.55), 0.08, box=0.4) + block("leather", (-rx - 0.12, y + 0.05, 0.6), (0.26, 0.52, 0.55), 0.08, box=0.4) + limb("cloth2", [(-0.42, y + ry + 0.20, 1.02), (0.42, y + ry + 0.20, 1.02)], 0.18, n=8, sq=0), gear=True)
    return m


@design("centaur_lancer")
def _(k):
    m = centaur(k, "lancer")
    W.breast(m, "metal", "trim")
    W.pads(m, "metal", 0.62, "trim", layers=2)
    W.gorget(m, "metal", "trim")
    W.helm(m, "crest")
    W.cape(m, "cloth", L=1.9, trim="trim", rag=0.15)
    Q = m.F["horse"]
    # barding: a peytral over the chest, crupper plates, a skirt of cloth
    for z, a in ((Q["zf"] - 0.10, 95), (0.35, 70), (0.80, 78)):
        for s in (1, -1):
            pts = []
            for q in (4, 32, 60, a):
                t = math.radians(q)
                y, rx, ry = Q["section"](z)
                pts.append(A((s * math.sin(t) * (rx + 0.08), y + math.cos(t) * (ry + 0.08), z)))
            m.add("Body", limb("metal", pts, [(0.32, 0.05)] * 4, n=5, sq=0, ref=(0, 0, 1), cap=(0, 0), box=0.4), gear=True)
    y, rx, ry = Q["section"](Q["zf"])
    m.add("Body", hull("metal", [A((s * x, y + v, Q["zf"] - 0.42 + w)) for s in (1, -1) for x, v, w in ((0.52, 0.32, 0.10), (0.42, -0.42, 0.08), (0.12, -0.15, -0.22), (0.55, 0.0, 0.32))]) + spike("trim", A((0, y - 0.05, Q["zf"] - 0.55)), A((0, y - 0.02, Q["zf"] - 1.15)), 0.16, n=5), gear=True)
    for s in (1, -1):
        T = [A((s * (rx + 0.12), y - 0.02, z)) for z in (-0.35, 0.05, 0.5, 0.95)]
        m.add("Body", cloth("cloth", T, 1.15, 0.10, 0.12, out=(s, 0, 0), trim="trim", trim_h=0.14, rows=2), gear=True)
    hold(m, X.spear(4.6, tip="lance" if False else "leaf", down=1.7, size=1.5, r=0.08) + lathe("trim", [(-0.15, 0.10), (0.05, 0.30), (0.12, 0.30), (0.5, 0.09)], n=8, at=(0, 0.35, 0)), 74)
    return m
