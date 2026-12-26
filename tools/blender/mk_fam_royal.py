"""kings and queens (BitLeveling): a tall body of our own and the armour it is dressed in, layer on layer.
No kind is made here: mk_fam_boss13 and mk_fam_invade borrow it."""
from mk_boss import *  # noqa: F401,F403
from mk_boss import A, G, K, W, X, math, np
import mk_bodies as B
import mk_kinds as mk
from mk_fam_boss8 import UP

both = K.both


def both_z(fn):
    """fn(1) and fn(-1): fore and aft"""
    return fn(1) + fn(-1)


def person(k, hip=3.10, knee=1.68, sh=(1.04, 4.86, 0.02), el=(1.34, 3.84, 0.10), wr=(1.50, 2.96, -0.30), neck=5.10, head=5.72, hr=0.46, st=0.44, chest=(0.68, 0.46), waist=(0.44, 0.32), thigh=0.33, flesh="under", hand="under", legs=True, **slots):
    """someone tall, plain, in what is worn under armour; what stands on it is added after"""
    m = mk.new(dict(k, id=k["boss"]["kind"]), **slots)
    m.id, m.kind = k["id"], k
    sh, el, wr = A(sh), A(el), A(wr)
    m.joint("Torso", None, (0, hip, 0))
    m.joint("Head", "Torso", (0, neck, 0.03))
    m.jpair("Arm", "Torso", sh)
    m.jpair("Fore", "Arm*", el)
    kn, an = A((st + 0.03, knee, -0.06)), A((st + 0.06, 0.26, 0.06))
    if legs:
        m.jpair("Leg", None, (st, hip - 0.04, 0))
        m.jpair("Shin", "Leg*", kn)
        m.pair("Leg", limb(flesh, [(st, hip + 0.02, 0), (st + 0.03, (hip + knee) / 2, -0.04), kn], [thigh, thigh * 0.92, 0.23], n=7, box=0.9))
        m.pair("Shin", limb(flesh, [kn, an], [0.22, 0.15], n=6, box=0.8))
    m.add("Torso", limb(flesh, [(0, hip - 0.22, 0), (0, hip + 0.30, 0), (0, hip + 0.62, 0), (0, hip + 1.30, -0.03), (0, hip + 1.80, 0.03)], [(0.46, 0.34), (waist[0] * 1.08, waist[1] * 1.05), waist, chest, (chest[0] * 0.86, chest[1] * 0.72)], n=9, mid=1, box=1.0))
    m.add("Torso", limb(flesh, [(0, neck - 0.28, 0.05), (0, head - 0.25, 0.0)], [0.26, 0.19], n=7, box=0.3))
    m.add("Torso", limb(flesh, [sh * A((-0.92, 1, 1)) + A((0, 0.02, 0)), A((0, sh[1] + 0.14, 0.05)), sh * A((0.92, 1, 1)) + A((0, 0.02, 0))], [(0.24, 0.24), (0.30, 0.30), (0.24, 0.24)], n=7, mid=1, box=0.5))
    m.pair("Arm", limb(flesh, [sh, lerp(sh, el, 0.5), el], [0.25, 0.23, 0.18], n=7, box=0.9))
    hd = wr + unit(wr - el) * 0.24
    m.pair("Fore", limb(flesh, [el, wr], [0.18, 0.14], n=6, box=0.8) + B.hand(hand, hd, 0.27, None, 4))
    m.F.update(hip=A((0, hip, 0)), chest=A((0, hip + 1.35, -chest[1])), chestJ="Torso", neck=A((0, neck, 0.03)), headc=A((0, head, -0.02)), headr=hr, crown=A((0, head + hr, 0)), sh=sh, el=el, wr=wr, hand=hd, grip=hd + A((0, -0.12, -0.06)), armJ="Fore", handJ="Fore", shinJ="Shin", tw=chest[0] * 2, td=chest[1] * 2, armw=0.5, back=A((0, 0, 1)), spine=lambda u: A((0, hip + 1.8 * u, 0)), knee=kn, ankle=an, stance=st, chestr=chest, waistr=waist, hipy=hip)
    return m


def fan_(slot, n, y, rx, rz, L, w, splay=0.25, a0=0.0, a1=360.0, edge=None, edge_w=0.06, point=0.22, top=0.8, t=0.045, z0=0.0, crown=0.0, off_=0.0, vary=0.0, box=0.4):
    """plates hung side by side round a body: 0 is the front, 90 its right"""
    g = G()
    sl = slot if isinstance(slot, (tuple, list)) else (slot,)
    whole = abs(a1 - a0) >= 359
    for i in range(n):
        a = a0 + off_ + (a1 - a0) * (i / n if whole else i / max(1, n - 1))
        L_ = L * (1 + vary * (((i * 5) % 3) - 1))
        p = A((sn(a) * rx, y, z0 - cs(a) * rz))
        o = [(-w * top / 2, 0), (w * top / 2, 0), (w / 2, -L_ * (1 - point)), (0, -L_), (-w / 2, -L_ * (1 - point))]
        g = g + plate(sl[i % len(sl)], o, p, (cs(a), 0, sn(a)), unit(A((-sn(a) * splay, 1, cs(a) * splay))), t, 0.03, edge=edge, edge_w=edge_w, crown=crown, box=box)
    return g


def cuirass(m, main, trim=None, k=1.10, lames=3, low=None):
    """a shell over the chest, bands down the belly"""
    h, c, w = m.F["hipy"], m.F["chestr"], m.F["waistr"]
    m.F["pecz"] = -(c[1] * 1.14 * k + 0.15)  # (where a breast plate lies on it)
    m.add("Torso", limb(main, [(0, h + 0.78, -0.02), (0, h + 1.26, -0.05), (0, h + 1.66, -0.01), (0, h + 1.90, 0.02)], [(w[0] * 1.16 * k, w[1] * 1.16 * k), (c[0] * 1.10 * k, c[1] * 1.14 * k), (c[0] * 1.02 * k, c[1] * 0.98 * k), (c[0] * 0.60 * k, c[1] * 0.66 * k)], n=10, mid=1, box=1.1), gear=True)
    for i in range(lames):
        y = h + 0.74 - 0.21 * i
        m.add("Torso", limb(low or main, [(0, y + 0.13, -0.02), (0, y - 0.11, -0.02)], [(w[0] * (1.13 + 0.05 * i) * k, w[1] * (1.13 + 0.05 * i) * k), (w[0] * (1.22 + 0.05 * i) * k, w[1] * (1.24 + 0.05 * i) * k)], n=10, cap=(0.1, 0.1), tone=1.0 if i % 2 else 0.86, box=0.2), gear=True)
    if trim:
        m.add("Torso", band(trim, (0, h + 0.80, -0.02), w[0] * 1.20 * k, w[1] * 1.22 * k, 0.09, 0.05, n=10, box=0), gear=True)
    return m


def pecs(main, trim, y, z, w=0.72, h=0.86, crown=0.10, turn=24, edge_w=0.07, **o):
    """two breast plates that meet on a ridge"""
    P = [(0.0, -h * 0.60), (w * 0.52, -h * 0.40), (w * 0.98, -h * 0.02), (w * 0.94, h * 0.30), (w * 0.62, h * 0.42), (0.0, h * 0.26)]
    return both(plate(main, P, (0.015, y, z), (cs(turn), 0, sn(turn)), (0, 1, 0.10), 0.055, 0.04, edge=trim, edge_w=edge_w, crown=crown, box=0.4))


def sabaton(slot, trim, x, L=1.0, h=0.36):
    """a pointed iron shoe"""
    g = hull(slot, [A((x + s * a, y, z * L)) for s in (1, -1) for a, y, z in ((0.17, 0, 0.30), (0.23, 0, -0.28), (0.05, 0, -0.86), (0.15, h, 0.24), (0.17, h, -0.06), (0.04, 0.10, -0.80))], box=0.9)
    return g + hull(trim, [A((x + s * a, y, z * L)) for s in (1, -1) for a, y, z in ((0.245, 0.02, -0.24), (0.21, 0.16, -0.24), (0.235, 0.02, -0.36), (0.19, 0.16, -0.36))] , box=0.1)


def greaves_(m, main, trim, cop=0.30, cuisse=True, foot=1.0):
    """thigh plate, a winged knee, a ridged shin, an iron shoe"""
    kn, an, st, h = m.F["knee"], m.F["ankle"], m.F["stance"], m.F["hipy"]
    x = float(an[0])
    g = limb(main, [kn - A((0, 0.10, 0)), lerp(kn, an, 0.36), an + A((0, 0.02, 0))], [(0.24, 0.25), (0.29, 0.31), (0.19, 0.20)], n=8, mid=1, box=0.9)
    g = g + plate(main, [(-0.17, 0), (0.17, 0), (0.12, -0.95), (0, -1.12), (-0.12, -0.95)], kn + A((0.01, -0.08, -0.31)), (1, 0, 0), (0, 1, -0.12), 0.05, 0.03, edge=trim, edge_w=0.055, crown=0.07, box=0.2)
    g = g + hull(main, [kn + A(p) for p in ((0, 0.10, -0.42), (0.24, 0.06, -0.12), (-0.24, 0.06, -0.12), (0.17, 0.28, -0.12), (-0.17, 0.28, -0.12), (0, 0.42, -0.20), (0.15, -0.22, -0.16), (-0.15, -0.22, -0.16), (0, -0.28, -0.26))], box=0.4)
    g = g + spike(trim, kn + A((0.20, 0.08, -0.05)), kn + A((0.20 + cop, 0.24, 0.14)), 0.11, n=4, flat=0.5, box=0)
    m.pair("Shin", g + sabaton(main, trim, x, foot), gear=True)
    if cuisse:
        m.pair("Leg", limb(main, [(st + 0.01, h - 0.30, -0.02), lerp(A((st, h, 0)), kn, 0.60), kn + A((0, 0.22, 0))], [(0.37, 0.38), (0.35, 0.37), (0.28, 0.29)], n=8, mid=1, box=0.8) + band(trim, kn + A((0, 0.30, 0.0)), 0.30, 0.31, 0.08, 0.04, n=8, box=0), gear=True)
    return m


def gauntlet(m, main, trim, flare=0.42, L=1.0):
    """a cuff that opens toward the elbow, plates over the knuckles"""
    el, wr, hd = m.F["el"], m.F["wr"], m.F["hand"]
    d = unit(el - wr)
    q = float(np.linalg.norm(el - wr))
    R = basis(d)
    g = lathe(main, [(-0.06, 0.18), (0.10, 0.20), (q * 0.55 * L, 0.27), (q * 0.86 * L, flare), (q * 0.90 * L, flare * 0.80)], n=8, R=R, at=wr, box=0.9) + ring(trim, wr + d * q * 0.86 * L, flare, 0.045, n=10, axis=tuple(d), box=0)
    g = g + hull(main, [hd + A(p) for p in ((0.24, 0.16, -0.20), (0.24, 0.16, 0.20), (0.26, -0.16, -0.24), (0.26, -0.16, 0.24), (0.10, 0.22, -0.20), (0.10, 0.22, 0.20), (0.36, -0.02, 0.0))], box=0.2)
    m.pair("Fore", g, gear=True)
    el2 = el + A((0.10, 0.02, 0.10))
    m.pair("Arm", limb(main, [lerp(m.F["sh"], el, 0.30), lerp(m.F["sh"], el, 0.88)], [0.29, 0.25], n=8, box=0.5) + spike(trim, el2, el2 + A((0.34, 0.16, 0.30)), 0.13, n=4, flat=0.6, box=0.1), gear=True)
    return m


def gorget_(m, main, trim, r=0.40, h=0.42, open_=1.45):
    c = m.F["neck"] + A((0, -0.20, 0.02))
    m.add("Torso", lathe(main, [(-0.10, r * 1.75), (0.05, r * 1.25), (h * 0.55, r * 0.92), (h, r * open_ * 0.86)], n=10, sz=0.86, at=c, cap=(True, False), box=0.5) + ring(trim, c + A((0, h, 0)), r * open_ * 0.86, 0.04, n=12, box=0), gear=True)
    return m


def cloak(m, slot, trim="trim", w=1.05, L=None, y=None, z=0.44, rag=0.18, flare=0.20, n=7, rows=4, seed=1, trim_h=0.14, joint="Cape", wrap_=0.30, **o):
    """cloth from the shoulders to the heels, round them a little"""
    y = m.F["hipy"] + 1.72 if y is None else y
    L = L or y - 0.22
    if joint not in m.joints:
        m.joint(joint, "Torso", (0, y, z))
    P = [A((w * q, y - 0.10 * q * q, z - wrap_ * q * q)) for q in np.linspace(-1, 1, n)]
    m.add(joint, cloth(slot, P, L, flare, rag, out=(0, 0, 1), rows=rows, trim=trim, trim_h=trim_h, seed=seed), gear=True, **o)
    return m


def tabard(m, slot, trim, w=0.62, L=2.1, y=None, z=None, rag=0.12, joint="Sway1", side=-1, seed=1, mark=None, **o):
    """a long cloth down the front (side 1: down the back), on a joint that swings"""
    y = m.F["hipy"] + 0.18 if y is None else y
    z = side * (m.F["waistr"][1] * 1.55) if z is None else z
    if joint not in m.joints:
        m.joint(joint, "Torso", (0, y, z))
    P = [A((w * q, y, z + side * 0.05 * (1 - q * q))) for q in (-1, -0.34, 0.34, 1)]
    g = cloth(slot, P, L, 0.07, rag, out=(0, 0, side), rows=3, trim=trim, trim_h=0.14, seed=seed)
    m.add(joint, g + (mark(A((0, y - L * 0.38, z + side * 0.16))) if mark else G()), gear=True, **o)
    return m


def shell_(slot, prof, a0, a1, n, t=0.07, c=(0, 0, 0), lip=None, jag=0, seed=1, R=None, tones=True, box=0.5, squash=1.0):
    """a bell's side, from a0 to a1 round (0 the front): prof is (height, radius) from its lip up; jag:
    how many columns at either end are broken off short"""
    import random as rnd
    rng = rnd.Random(seed)
    g = G()
    rows = len(prof) - 1
    P = lambda i, a, q: A((sn(a) * (prof[i][1] - q), prof[i][0], -cs(a) * (prof[i][1] - q) * squash))  # noqa: E731
    for j in range(n):
        b0, b1 = a0 + (a1 - a0) * j / n, a0 + (a1 - a0) * (j + 1) / n
        near = min(j, n - 1 - j)
        cut_ = rng.randint(1, rows - 1) if near < jag else 0
        for i in range(rows):
            if cut_ and (i >= rows - cut_ if j < n / 2 else i < cut_) and rows > 1:
                continue
            V = [P(i + u, a, q) for u in (0, 1) for a in (b0, b1) for q in (0, t)]
            if cut_:  # (a slant along the break)
                V[4 if j < n / 2 else 6] = V[4 if j < n / 2 else 6] * 0.6 + V[6 if j < n / 2 else 4] * 0.4
            g = g + hull(lip if (lip and i == 0) else slot, V, tone=(1.0 if (i + j) % 2 else 0.90) if tones else 1.0, box=box)
    if R is not None:
        g = g.turn(R)
    return g.move(A(c))


def visor(m, slot, trim, glow="glow", w=0.40, style="slit", k=1.0):
    """a helm with nobody's features on it"""
    c, r, J = hr_(m)
    g = limb(slot, [(0, -1.05, 0.05), (0, -0.30, 0.0), (0, 0.45, 0.02), (0, 0.95, 0.10)], [(0.66, 0.76), (0.86, 0.96), (0.88, 0.98), (0.46, 0.56)], n=10, mid=1, box=1.0)
    face = [(-0.62, 0.42), (0, 0.62), (0.62, 0.42), (0.58, -0.40), (0, -1.10), (-0.58, -0.40)]
    g = g + plate(slot, face, (0, 0, -0.98), (1, 0, 0), UP, 0.07, 0.04, edge=trim, edge_w=0.10, crown=0.24, bend=0, box=0.4)
    if style == "slit":
        g = g + block("dark", (0, -0.20, -1.24), (0.10, 0.90, 0.10), 0.02, box=0) + both(plate("dark", [(0.06, 0.02), (0.50, 0.20), (0.50, 0.04), (0.06, -0.14)], (0, 0.06, -1.17), (1, 0, 0.25), UP, 0.03, 0.0, box=0) + plate(glow, [(0.10, 0.0), (0.44, 0.14), (0.44, 0.06), (0.10, -0.08)], (0, 0.06, -1.21), (1, 0, 0.25), UP, 0.03, 0.0, box=0))
    elif style == "eyes":
        g = g + both(plate(glow, [(0.12, -0.02), (0.46, 0.13), (0.42, -0.01), (0.16, -0.12)], (0, 0.04, -1.19), (1, 0, 0.30), UP, 0.03, 0.0, box=0))
    m.add(J, g.scale(r * k).move(c), gear=False)
    return m
