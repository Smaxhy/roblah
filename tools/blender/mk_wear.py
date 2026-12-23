"""
MONSTER KIT, WHAT THEY WEAR (BitLeveling): clothes, armour, headgear, packs and the weapon in hand,
each fitted to whatever body mk_bodies.biped left in m.F. mk_folk.folk puts them on by the kind's own
knobs (Hunter/Monsters' b table); a boss's design calls them by name.
"""
import math
import random

import numpy as np

from mk_core import *  # noqa: F401,F403
from mk_core import A, G, UP
import mk_gear as X
from mk_fam_dead import hood  # noqa: F401
from mk_fam_folk1 import bracers, greaves, hold, off, rags, strap  # noqa: F401

CJ = lambda m: m.F.get("chestJ", "Torso")  # noqa: E731


def ribs_at(m, u):
    """the trunk at u of the spine: its middle and (half width, half depth)"""
    F = m.F
    g, w = F["P"].get("gut_", 0.0), F["P"]["waist"]
    tw, td = F["tw"], F["td"]
    K = ((0.0, tw * 0.37, td * 0.42, 0), (0.36, tw * 0.41 * w, td * (0.40 + g * 0.5), td * g * 0.45), (0.70, tw * 0.51, td * 0.53, 0), (0.95, tw * 0.41, td * 0.43, 0), (1.1, tw * 0.30, td * 0.34, 0))
    for a, b in zip(K[:-1], K[1:]):
        if u <= b[0]:
            q = max(0, (u - a[0]) / (b[0] - a[0]))
            r = [a[i] + (b[i] - a[i]) * q for i in (1, 2, 3)]
            break
    else:
        r = K[-1][1:]
    return F["spine"](u) - F["back"] * r[2], (r[0], r[1])


def front(m, u, x=0.0, out=0.02):
    """a point on the front of the trunk: u up the spine, x across (-1..1 of its half width)"""
    c, (w, d) = ribs_at(m, u)
    x = max(-0.98, min(0.98, x))
    return c + A((x * w, 0, 0)) - m.F["back"] * (d * (1 - abs(x) ** 2.6) ** 0.5 + out)


def rear(m, u, x=0.0, out=0.02):
    c, (w, d) = ribs_at(m, u)
    return c + A((x * w, 0, 0)) + m.F["back"] * (d * (1 - abs(x) ** 2.6) ** 0.5 + out)


def shell(m, slot, u0, u1, fat=0.05, n=10, steps=3, joint=None, trim=None, tone=1.0, sq=0.30):
    """something close to the trunk: from u0 to u1 of the spine, standing off by fat"""
    P, R_ = [], []
    fat = fat + 0.10 * m.F["P"].get("gut_", 0)
    for i in range(steps + 1):
        c, (w, d) = ribs_at(m, u0 + (u1 - u0) * i / steps)
        P.append(c)
        R_.append((w + fat, d + fat))
    j = joint or (CJ(m) if u1 > 0.5 else "Torso")
    g = limb(slot, P, R_, n=n, sq=sq, cap=(0, 0.16 if u1 > 0.85 else 0), tone=tone, box=1.0)
    m.add(j, g, gear=True)
    if trim:
        for c, r in ((P[0], R_[0]),):
            m.add(j, band(trim, c, r[0], r[1], 0.13, 0.03, n=n, sq=sq, R=basis(unit(P[1] - P[0]), x=(1, 0, 0)), box=0), gear=True)
    return m


# ── the trunk ────────────────────────────────────────────────────────────────
def belt(m, slot="leather", buckle="trim", h=0.24, fat=0.05, y=0.05, pouches=0):
    c, (w, d) = ribs_at(m, y)
    m.add("Torso", band(slot, c, w + fat * 0.4, d + fat * 0.4, h, fat, n=10, sq=0.3), gear=True)
    if buckle:
        m.add("Torso", X.buckle(c - A((0, 0, d + fat + 0.05)), h / 0.24, buckle), gear=True)
    for i in range(pouches):
        s = -1 if i % 2 else 1
        q = 0.62 + 0.25 * (i // 2)
        m.add("Torso", X.pouch(c + A((s * w * q, -0.10, -d * (1 - q * q) ** 0.5 - 0.08)), 0.9, R=euler(y=-s * 40 * q)), gear=True)
    return m


def tassets(m, slot="leather", n=5, L=0.62, w=0.36, trim=None, back=True, spread=0.95, point=0.12, y=0.02, edge=None, fat=0.10):
    """plates or straps hanging from the belt, all round or before"""
    c, (rw, rd) = ribs_at(m, y)
    for side in ((-1, 1) if back else (-1,)):
        for i in range(n):
            a = math.pi * (0.5 + (i + 0.5 - n / 2) / n * spread)
            p = c + A((math.cos(a) * (rw + fat), 0, side * math.sin(a) * (rd + fat)))
            o = unit(A((math.cos(a), 0, side * math.sin(a))))
            x = unit(np.cross(UP, o))
            LL = L * (1.0 if i % 2 == 0 else 0.90)
            m.add("Torso", plate(slot, [(-w / 2, 0), (w / 2, 0), (w * 0.46, -LL), (0, -LL - point), (-w * 0.46, -LL)], p, x, unit(UP - o * 0.20), 0.03, 0.03, box=0.3, edge=edge, edge_w=0.05), gear=True)
            if trim:
                m.add("Torso", blob(trim, p + o * (0.05 + LL * 0.2) - A((0, LL * 0.9, 0)), 0.06, seg=(3, 5), box=0), gear=True)
    return m


def skirt(m, slot="cloth", hem="trim", y0=None, y1=0.12, flare=0.55, n=12, rag=0.0, split=False, seed=2, rows=3, low=None, u=0.06, fat=0.05):
    """a robe from the waist to the floor"""
    c, (rw, rd) = ribs_at(m, u)
    y0 = c[1] if y0 is None else y0
    rng = random.Random(seed)
    st = m.F["stance"]
    V, Fc, S, T = [], [], [], []
    lv = [0, 0.38, 0.86, 1.0] if hem else [i / rows for i in range(rows + 1)]
    for r, q in enumerate(lv):
        for i in range(n):
            a = 2 * math.pi * (i + 0.5) / n
            k = 1 + (0.05 * (-1) ** i) * q
            w = (rw + fat) + (max(st + m.F["legw"] * 0.62, rw) + flare * 0.5 - rw) * q ** 0.8
            d = (rd + fat) + (max(m.F["legw"] * 0.7, rd) + flare * 0.55 - rd) * q ** 0.8
            cut = rag * (i % 2) * rng.uniform(0.6, 1) * (y0 - y1) if r == len(lv) - 1 else 0
            V.append(A((c[0] + math.cos(a) * w * k, y0 + (y1 - y0) * q + cut, c[2] * (1 - q) + math.sin(a) * d * k)))
    R_ = len(lv)
    for r in range(R_ - 1):
        for i in range(n):
            a, b = r * n + i, r * n + (i + 1) % n
            Fc.append([a, b, b + n, a + n])
            S.append(hem if hem and r == R_ - 2 else slot)
            T.append(1.0 if i % 2 else 0.86)
    p = [V[q] for q in Fc[0]]
    nn = np.cross(p[1] - p[0], p[2] - p[0])
    if nn @ (sum(p) / 4 - A((0, p[0][1], 0))) < 0:
        Fc = [q[::-1] for q in Fc]
    nv = len(V)
    V += [v * A((0.93, 1, 0.93)) + A((0, 0.02, 0)) for v in V[:nv]]
    k = len(Fc)
    Fc += [[i + nv for i in q[::-1]] for q in Fc[n:k]]
    S += ["dark"] * (k - n)
    T += [0.9] * (k - n)
    g = G(V, Fc, S, T)
    H = y0 - y1
    g.boxes = [(A((0, y0 - H * 0.28, 0)), np.eye(3), A((rw * 2.2, H * 0.56, rd * 2.2)), slot, 1.1, "Block"), (A((0, y0 - H * 0.76, 0)), np.eye(3), A(((st + m.F["legw"]) * 2.0, H * 0.46, rd * 2.6)), slot, 1.2, "Block")]
    m.add("Torso", g, gear=True)
    return m


def sleeves(m, slot="cloth", hem="trim", k=1.0, L=1.0):
    """wide sleeves, falling open at the wrist"""
    F = m.F
    e, w, aw = F["el"], F["wr"], F["armw"]
    d = unit(w - e)
    q = limb(slot, [e - d * aw * 0.3, lerp(e, w, 0.5), lerp(e, w, 0.92 * L)], [(aw * 0.56, aw * 0.56), (aw * 0.72 * k, aw * 0.80 * k), (aw * 0.86 * k, aw * 1.15 * k)], n=8, sq=0.15, cap=(0.4, 0), box=1.0)
    if hem:
        c = lerp(e, w, 0.92 * L)
        q = q + limb(hem, [c - d * 0.10, c + d * 0.03], [(aw * 0.90 * k, aw * 1.18 * k), (aw * 0.92 * k, aw * 1.22 * k)], n=8, sq=0.15, cap=(0, 0), box=0)
    m.pair(F["armJ"], q, gear=True)
    return m


def pads(m, slot="leather", r=0.62, trim=None, layers=1, spikes=None, tilt=26, side="B", flat=-0.2, big=1.0, k=2.6, crest=None):
    """on the shoulders; side: R, L or B"""
    F = m.F
    sh, aw = F["sh"], F["armw"]
    r = r * aw * big
    g = G()
    for i in range(layers):
        q = 1 - 0.12 * i
        c = sh + A((aw * (0.10 + 0.16 * i), aw * (0.18 - 0.30 * i), 0))
        g = g + blob(slot, c, (r * q * 1.16, r * q * 0.78, r * q * 1.22), seg=(4, 9), k=k, flat=flat, R=euler(z=-tilt - 9 * i), box=0.9 if i == 0 else 0, tone=1.04 - 0.07 * i)
        if trim:
            R_ = euler(z=-tilt - 9 * i)
            o = [A((math.cos(a), 0, math.sin(a))) for a in [2 * math.pi * (j + 0.5) / 9 for j in range(9)]]
            y = flat * 0.78 * r * q
            f = (1 - abs(flat) ** k) ** (1 / k)
            g = g + limb_ring(trim, [c + R_ @ A((p[0] * r * q * 1.18 * f, y, p[2] * r * q * 1.24 * f)) for p in o], 0.045 * (0.6 + 0.4 * aw))
    if spikes:
        for i in range(3):
            b = sh + A((aw * (-0.06 + 0.24 * i), aw * (0.62 - 0.16 * i), 0))
            g = g + spike(spikes, b, b + A((0.35 + 0.35 * i, 1.0 - 0.2 * i, 0)) * r * 0.95, r * 0.26, n=5, box=0)
    if crest:
        g = g + plate(crest, [(-r * 0.9, 0), (r * 0.9, 0), (r * 0.62, r * 0.75), (-r * 0.4, r * 1.0)], sh + A((-aw * 0.02, aw * 0.42, 0)), (0, 0, 1), unit(A((0.25, 1, 0))), 0.035, 0.05, box=0.3)
    if side in "BR":
        m.add("ArmR", g, gear=True)
    if side in "BL":
        m.add("ArmL", g.mirror(), gear=True)
    return m


def limb_ring(slot, P, r, n=4):
    """a cord round a loop of points"""
    g = G()
    k = len(P)
    V, Fc = [], []
    c = sum(P) / k
    for i in range(k):
        d = unit(P[(i + 1) % k] - P[i - 1])
        o = unit(P[i] - c)
        u = unit(np.cross(d, o))
        for j in range(n):
            a = 2 * math.pi * j / n + 0.785
            V.append(P[i] + o * math.cos(a) * r + u * math.sin(a) * r)
    for i in range(k):
        for j in range(n):
            a, b = i * n + j, i * n + (j + 1) % n
            c2, d2 = ((i + 1) % k) * n + (j + 1) % n, ((i + 1) % k) * n + j
            Fc.append([a, b, c2, d2])
    p = [V[q] for q in Fc[0]]
    if np.cross(p[1] - p[0], p[2] - p[0]) @ (sum(p) / 4 - P[0]) < 0:
        Fc = [q[::-1] for q in Fc]
    return G(V, Fc, [slot] * len(Fc), [1.0] * len(Fc))


def breast(m, slot="metal", trim="trim", mark=None, fat=0.09, ridge=True, back=True):
    """a cuirass: the shell, a keel, two plates over the chest, its hem"""
    shell(m, slot, 0.16, 0.92, fat, trim=trim)
    F = m.F
    hu = F["hunch"]
    for s in (1, -1):
        c = front(m, 0.72, s * 0.44, fat)
        m.add(CJ(m), blob(slot, c, (F["tw"] * 0.23, F["th"] * 0.16, F["td"] * 0.12), seg=(4, 7), k=3, R=euler(x=-hu, y=-s * 16), tone=1.08, box=0), gear=True)
    if ridge:
        m.add(CJ(m), limb(trim, [front(m, 0.90, 0, fat + 0.02), front(m, 0.62, 0, fat + 0.05), front(m, 0.26, 0, fat + 0.02)], [(0.07, 0.03), (0.09, 0.05), (0.05, 0.03)], n=4, box=0), gear=True)
    if mark:
        m.add(CJ(m), gem(mark, front(m, 0.74, 0, fat + 0.06), 0.26, 0.38, 0.16, n=6, box=0.1), gear=True)
    return m


def gorget(m, slot="metal", trim=None, k=1.0, h=0.26):
    F = m.F
    nk = F["P"]["neck"] * k
    R_ = basis(F["spine"](1.0) - F["spine"](0.9), x=(1, 0, 0))
    m.add(CJ(m), band(slot, F["spine"](0.98), nk * 1.55, nk * 1.55, h, 0.05, n=8, sq=0.1, R=R_, taper=1.12), gear=True)
    if trim:
        m.add(CJ(m), band(trim, F["spine"](0.98) + A((0, h * 0.45, 0)), nk * 1.75, nk * 1.75, 0.07, 0.03, n=8, sq=0.1, R=R_, box=0), gear=True)
    return m


def collar(m, slot="hair", n=12, L=0.42, w=0.34, rows=1, spread=0.72, k=1.0, u=0.96, droop=0.3):
    """fur round the shoulders"""
    F = m.F
    c, (rw, rd) = ribs_at(m, u)
    g = G()
    for q in range(rows):
        for i in range(n):
            a = 2 * math.pi * (i + 0.5 * (q % 2) + 0.5) / n
            o = A((math.cos(a) * rw * k, 0, math.sin(a) * rd * k))
            d = unit(A((o[0], 0, o[2]))) * spread + A((0, -0.45, 0)) + F["back"] * 0.1
            g = g + tuft(slot, c + o * (0.92 + 0.12 * q) + A((0, 0.05 - 0.16 * q, 0)), d, L * (1 if i % 2 else 0.84), w, droop, tone=1.0 - 0.10 * (i % 2))
    g.boxes = [(c, np.eye(3), A((rw * 2.5, L * 0.6, rd * 2.7)), slot, 0.9, "Block")]
    m.add(CJ(m), g, gear=True)
    return m


def cape(m, slot="cloth2", L=None, w=1.0, rag=0.2, trim=None, clasp="trim", flare=0.22, u=0.96, joint="Cape"):
    """from the shoulders, on a joint of its own so it swings"""
    F = m.F
    c, (rw, rd) = ribs_at(m, u)
    L = L or (c[1] - F["leg"] * 0.28)
    at = c + F["back"] * (rd + 0.02)
    m.joint(joint, CJ(m), at)
    k = max(rw * 1.05, F["sh"][0] * 0.62) * w
    T = [c + A((x * k, 0.03 - 0.10 * abs(x), 0)) + F["back"] * (rd * (1 - 0.35 * x * x) + 0.05) for x in (-1, -0.5, 0, 0.5, 1)]
    m.add(joint, cloth(slot, T, L, flare, rag, out=(0, 0, 1), trim=trim, trim_h=0.16, seed=5, rows=3, box=1.1), gear=True)
    # (over the shoulders to the front)
    for s in (1, -1):
        m.add(CJ(m), limb(slot, [c + A((s * k * 0.96, 0.0, 0)) + F["back"] * rd * 0.62, c + A((s * k * 0.80, 0.14, 0)), front(m, 0.90, s * 0.55, 0.04)], [(0.13, 0.08), (0.17, 0.09), (0.09, 0.05)], n=5, box=0, ref=(0, 0, 1)), gear=True)
        if clasp:
            m.add(CJ(m), gem(clasp, front(m, 0.89, s * 0.55, 0.09), 0.17, 0.19, 0.1, n=6, box=0), gear=True)
    return m


# ── outfits by name ──────────────────────────────────────────────────────────
def outfit(m, o, b):
    F = m.F
    tw = F["tw"]
    metal = "metal"
    if o == "rags":
        rags(m, L=F["leg"] * 0.42, rag=0.4)
    elif o == "leather":
        shell(m, "leather", 0.10, 0.90, 0.055, trim=None)
        m.add(CJ(m), join([limb("trim", [front(m, 0.84 - 0.15 * i, -0.17, 0.07), front(m, 0.78 - 0.15 * i, 0.17, 0.07)], 0.03, n=4, box=0) for i in range(4)]), gear=True)
        belt(m, "belt", "trim", pouches=1)
        tassets(m, "leather", 5, F["leg"] * 0.30, tw * 0.22, edge=None)
        pads(m, "leather", 0.60, "belt", 1)
        bracers(m, "leather", "belt", k=0.55)
        cuffs(m, "belt")
    elif o == "fur":
        shell(m, "leather", 0.08, 0.88, 0.05)
        collar(m, "fur", 11, 0.46, 0.40, rows=2)
        belt(m, "belt", "bone")
        furkilt(m)
        cuffs(m, "fur", True)
        bracers(m, "belt", "fur", k=0.5)
    elif o == "plate":
        breast(m, metal, "trim")
        gorget(m, metal, "trim")
        belt(m, "belt", "trim")
        tassets(m, metal, 5, F["leg"] * 0.28, tw * 0.23, edge="trim")
        pads(m, metal, 0.68, "trim", 2)
        bracers(m, metal, "trim", k=0.66)
        greaves(m, metal, "trim")
    elif o in ("robe", "robe_tatters"):
        t = o == "robe_tatters"
        shell(m, "cloth", 0.02, 0.96, 0.06)
        skirt(m, "cloth", None if t else "trim", rag=0.35 if t else 0.0)
        sleeves(m, "cloth", None if t else "trim")
        belt(m, "belt", "trim", h=0.28)
        # the stole: a strip down the front in the trim's colour
        c, (rw, rd) = ribs_at(m, 0.06)
        top = [c + A((x, 0.0, -rd - 0.10)) for x in (-tw * 0.10, 0, tw * 0.10)]
        m.add("Torso", cloth("cloth2", top, c[1] * (0.72 if not t else 0.5), 0.20, 0.3 if t else 0.10, trim=None if t else "trim", seed=3, box=0.4), gear=True)
        for s in (1, -1):
            m.add(CJ(m), limb("cloth2", [front(m, 0.95, s * 0.42, 0.07), front(m, 0.55, s * 0.16, 0.09), front(m, 0.10, s * 0.06, 0.08)], [(0.12, 0.04), (0.13, 0.04), (0.10, 0.03)], n=4, box=0), gear=True)
    elif o == "tunic":
        shell(m, "cloth", 0.06, 0.92, 0.05, trim="trim")
        belt(m, "belt", "trim")
        tassets(m, "cloth", 4, F["leg"] * 0.34, tw * 0.28, back=True)
        bracers(m, "leather", None, k=0.55)
        cuffs(m, "belt")
    elif o == "none":
        pass
    return m


def cuffs(m, slot="belt", fur=False):
    """boots' tops"""
    F = m.F
    kn, an, lw = F["knee"], F["ankle"], F["legw"]
    p = lerp(kn, an, 0.30)
    if fur:
        g = G()
        for i in range(8):
            a = 2 * math.pi * (i + 0.5) / 8
            o = A((math.cos(a), 0, math.sin(a)))
            g = g + tuft(slot, p + o * lw * 0.40, o * 0.6 + A((0, -1, 0)), lw * 0.55, lw * 0.42, 0.1, tone=1 - 0.1 * (i % 2))
        m.pair(F["shinJ"], g, gear=True)
    else:
        m.pair(F["shinJ"], band(slot, p, lw * 0.45, lw * 0.49, lw * 0.26, 0.05, n=8, box=0), gear=True)
    return m


def furkilt(m, slot="fur", rows=2):
    F = m.F
    c, (rw, rd) = ribs_at(m, 0.0)
    g = G()
    for q in range(rows):
        for i in range(10):
            a = 2 * math.pi * (i + 0.5 * (q % 2)) / 10
            o = A((math.cos(a) * rw, 0, math.sin(a) * rd))
            g = g + tuft(slot, c + o * (1.0 + 0.10 * q) - A((0, 0.24 * q, 0)), unit(o) * 0.35 + A((0, -1, 0)), F["leg"] * 0.36, F["tw"] * 0.26, 0.05, tone=1.0 - 0.1 * (i % 2))
    m.add("Torso", g, gear=True)
    return m


def boneplate(m, slot="bone"):
    """a harness of ribs and a skull"""
    F = m.F
    for i in range(3):
        for s in (1, -1):
            u = 0.80 - 0.17 * i
            m.add(CJ(m), limb(slot, [front(m, u + 0.03, s * 0.95, 0.02), front(m, u, s * 0.62, 0.05), front(m, u - 0.05, s * 0.10, 0.06)], [0.05, 0.075, 0.04], n=5, box=0), gear=True)
    m.add(CJ(m), limb("leather", [front(m, 0.90, 0, 0.05), front(m, 0.30, 0, 0.05)], [(0.08, 0.04), (0.06, 0.04)], n=4, box=0), gear=True)
    return m


# ── on the head ──────────────────────────────────────────────────────────────
def helm(m, style="plain", slot="metal", trim="trim", k=1.0, J="Head", horn_="horn", glow="eye"):
    h, r = m.F["headc"], m.F["headr"] * k
    wide = m.F.get("wide", 1.0)
    if style == "none":
        return m
    up = m.F.get("helmy", 0.24)
    g = blob(slot, h + A((0, up * r, 0.06 * r)), (0.98 * r * wide, 0.84 * r, 1.02 * r), seg=(5, 10), k=2.6, flat=-0.10, box=1.0)
    y = h[1] + up * r - 0.08 * r
    if style != "cap":
        g = g + band(trim, (h[0], y, h[2] + 0.06 * r), 0.95 * r * wide, 0.99 * r, 0.20 * r, 0.035, n=10, sq=0.12, box=0)
    top = h + A((0, (up + 0.84) * r, 0.06 * r))
    if style in ("horned", "greathorned"):
        q = 1.5 if style == "greathorned" else 1.0
        a = horn(horn_, [h + A((0.80 * r * wide, 0.42 * r, 0.05 * r)), h + A(((0.95 + 0.35 * q) * r * wide, 0.55 * r, 0.05 * r)), h + A(((1.02 + 0.50 * q) * r * wide, (0.6 + 0.65 * q) * r, -0.05 * r)), h + A(((0.92 + 0.40 * q) * r * wide, (0.7 + 1.15 * q) * r, -0.25 * r))], 0.21 * r, n=6, mid=1, rings=0.08, box=0.6)
        a = a + band(trim, h + A((0.93 * r * wide, 0.46 * r, 0.05 * r)), 0.23 * r, 0.23 * r, 0.12 * r, 0.03, n=6, sq=0, R=euler(z=-74), box=0)
        g = g + a + a.mirror() + spike(slot, h + A((0, (up - 0.1) * r, -1.02 * r)), h + A((0, -0.30 * r, -1.06 * r)), 0.13 * r, n=4, box=0)
    elif style == "crest":
        for i in range(7):
            a = math.radians(-52 + 24 * i)
            p = h + A((0, (up + 0.80 * math.cos(a)) * r, (0.06 + 0.98 * math.sin(a)) * r))
            g = g + tuft("plume", p, A((0, math.cos(a), math.sin(a) + 0.25)), 0.75 * r, 0.40 * r, 0.05, up=(1, 0, 0), thick=0.25)
        g = g + limb(trim, [h + A((0, (up + 0.1) * r, -0.98 * r)), top - A((0, 0, 0.1 * r)), h + A((0, (up + 0.2) * r, 1.02 * r))], [(0.10 * r, 0.05)] * 3, n=4, mid=2, box=0)
        g = g + cheeks(h, r, wide, slot)
    elif style == "dwarf":
        g = g + cheeks(h, r, wide, slot) + block(trim, h + A((0, 0.0, -1.03 * r)), (0.17 * r, 0.70 * r, 0.12 * r), 0.03, box=0)
        g = g + lathe(trim, [(0, 0.24 * r), (0.12 * r, 0.20 * r), (0.34 * r, 0.02)], n=6, at=top - A((0, 0.06 * r, 0)), box=0.3)
    elif style == "miner":
        g = g + band("leather", (h[0], y + 0.02, h[2] + 0.04 * r), 1.10 * r * wide, 1.20 * r, 0.10 * r, 0.04, n=10, sq=0.1, box=0)
        g = g + lathe("metal", [(0, 0.20 * r), (0.12 * r, 0.27 * r)], n=7, R=rotm("x", -90), at=h + A((0, (up + 0.36) * r, -0.86 * r)), box=0) + blob("lamp", h + A((0, (up + 0.36) * r, -1.0 * r)), 0.19 * r, seg=(4, 7), box=0.4)
    elif style == "spiked":
        g = g + spike(slot, top - A((0, 0.1 * r, 0)), top + A((0, 0.75 * r, 0)), 0.17 * r, n=6, box=0.4) + cheeks(h, r, wide, slot)
    elif style == "visor":
        g = blob(slot, h + A((0, 0.06 * r, 0)), (0.98 * r * wide, 1.04 * r, 1.04 * r), seg=(6, 10), k=2.9, box=1.0)
        g = g + block("dark", h + A((0, 0.10 * r, -0.96 * r)), (1.25 * r, 0.20 * r, 0.20 * r), 0.02, box=0) + eyes(h + A((0.32 * r, 0.10 * r, -1.02 * r)), 0.30 * r, 0.15 * r, 10, slot=glow, socket=None)
        g = g + limb(trim, [h + A((0, 1.06 * r, -0.2 * r)), h + A((0, 0.55 * r, -0.98 * r)), h + A((0, -0.85 * r, -0.92 * r))], [(0.08 * r, 0.05 * r)] * 3, n=4, box=0)
        for i in (-2, -1, 1, 2):
            g = g + block("dark", h + A((i * 0.17 * r, -0.42 * r, -0.98 * r)), (0.06 * r, 0.34 * r, 0.10 * r), 0.01, box=0)
        g = g + band(trim, h + A((0, -0.80 * r, 0)), 0.80 * r * wide, 0.84 * r, 0.16 * r, 0.03, n=10, box=0)
    m.add(J, g, gear=True)
    return m


def cheeks(h, r, wide, slot):
    g = G()
    for s in (1, -1):
        g = g + plate(slot, [(-0.34 * r, 0.40 * r), (0.30 * r, 0.40 * r), (0.26 * r, -0.30 * r), (-0.10 * r, -0.62 * r), (-0.34 * r, -0.20 * r)], h + A((s * 0.90 * r * wide, -0.05 * r, -0.30 * r)), (0, 0, s), UP, 0.03, 0.04, bend=0, box=0)
    return g


def crown(m, slot="trim", gems="glow", tall=1.0, n=7, k=1.0, J="Head", style="points", y=0.52):
    h, r = m.F["headc"], m.F["headr"] * k
    w = m.F.get("wide", 1.0)
    c = h + A((0, y * r, 0.05 * r))
    g = band(slot, c, 0.88 * r * w, 0.92 * r, 0.24 * r, 0.05, n=10, sq=0.05, box=0.8)
    for i in range(n):
        a = 2 * math.pi * i / n - math.pi / 2
        o = A((math.cos(a) * 0.93 * r * w, 0, math.sin(a) * 0.97 * r))
        f = 1.35 if i == 0 else 1.0
        L = 0.62 * r * tall * f
        if style == "ice":
            g = g + gem("ice", c + o + A((0, L * 0.45, 0)), 0.24 * r, L * 1.5, n=5, low=0.35, box=0.1, R=rotm(np.cross(UP, unit(o)) if abs(o[1]) < 2 else (1, 0, 0), 10))
        elif style == "thorn":
            g = g + spike(slot, c + o, c + o * 1.25 + A((0, L * 1.2, 0)), 0.12 * r, n=4, bend=o * 0.25, box=0)
        else:
            g = g + spike(slot, c + o * 0.98 + A((0, 0.02, 0)), c + o * 1.12 + A((0, L, 0)), 0.17 * r, n=4, box=0.1)
        if gems and style == "points" and i % 2 == 0:
            g = g + gem(gems, c + o * 1.05, 0.14 * r, 0.20 * r, 0.1 * r, n=4, box=0)
    m.add(J, g, gear=True)
    return m


def circlet(m, slot="trim", gem_="glow", J="Head"):
    h, r = m.F["headc"], m.F["headr"]
    w = m.F.get("wide", 1.0)
    g = band(slot, h + A((0, 0.44 * r, 0.02 * r)), 0.80 * r * w, 0.90 * r, 0.13 * r, 0.04, n=10, sq=0.05, R=euler(x=6), box=0)
    f = h + A((0, 0.46 * r, -0.95 * r))
    g = g + plate(slot, [(-0.22 * r, 0), (0, -0.16 * r), (0.22 * r, 0), (0, 0.55 * r)], f, (-1, 0, 0), (0, 1, 0.1), 0.03, 0.03, box=0) + gem(gem_, f + A((0, 0.08 * r, -0.05 * r)), 0.18 * r, 0.26 * r, 0.12 * r, n=6, box=0)
    m.add(J, g, gear=True)
    return m


def halo(m, slot="glow", r=1.0, joint="Whirl1"):
    """a broken ring that turns behind the head"""
    h, hr = m.F["headc"], m.F["headr"]
    c = h + A((0, 0.35 * hr, 0.95 * hr))
    g = G()
    for i in range(4):
        g = g + ring(slot, c, 1.45 * hr * r, 0.045 * hr, n=10, axis=(0, 0.1, 1), arc=(i * 90 + 8, i * 90 + 70), m=4, box=0.2)
    for i in range(8):
        a = i * math.pi / 4
        o = A((math.cos(a), math.sin(a), 0)) * hr * r
        g = g + spike(slot, c + o * 1.55, c + o * (1.95 if i % 2 == 0 else 1.75), 0.09 * hr, n=4, box=0)
    m.add("Head", g, gear=True)
    return m


def antlers(m, slot="horn", k=1.0, J="Head", tips=3):
    h, r = m.F["headc"], m.F["headr"]
    P = [h + A((0.42 * r, 0.72 * r, 0.10 * r)), h + A((0.85 * r * k, 1.35 * r * k, 0.30 * r)), h + A((1.35 * r * k, 1.95 * r * k, 0.20 * r)), h + A((1.25 * r * k, 2.75 * r * k, -0.15 * r))]
    g = horn(slot, P, 0.15 * r, 0.02, n=5, mid=1, box=0.5)
    for i in range(tips):
        b = lerp(P[1 + i // 2], P[2 + i // 2], 0.25 + 0.5 * (i % 2)) if i < 4 else P[2]
        g = g + spike(slot, b, b + A((0.10 + 0.30 * (i % 2), 0.55, -0.55 + 0.35 * i)) * r * k, 0.10 * r, n=4, box=0)
    m.add(J, g + g.mirror(), gear=True)
    return m


def plumes(m, slot="plume", n=5, k=1.0, J="Head", back=0.5, d=None):
    h, r = m.F["headc"], m.F["headr"]
    g = G()
    for i in range(n):
        a = (i - (n - 1) / 2) / max(1, (n - 1) / 2)
        b = h + A((a * 0.45 * r, 0.78 * r, 0.20 * r))
        g = g + tuft(slot, b, d or (a * 0.75, 1.0 - 0.2 * abs(a), back), (1.35 - 0.35 * abs(a)) * r * k, 0.36 * r, 0.10, up=(0, 0, -1), thick=0.15, tone=1 - 0.12 * (i % 2))
    m.add(J, g, gear=True)
    return m


def goggles(m, slot="leather", glass="lamp", J="Head", up=0.0):
    h, r = m.F["headc"], m.F["headr"]
    w = m.F.get("wide", 1.0)
    y = (0.10 + up) * r
    g = band(slot, h + A((0, y, 0.04 * r)), 0.90 * r * w, 0.92 * r, 0.18 * r, 0.04, n=10, sq=0.1, box=0)
    for s in (1, -1):
        c = h + A((s * 0.34 * r * w, y, -0.94 * r))
        g = g + lathe("trim", [(0, 0.27 * r), (0.18 * r, 0.24 * r)], n=8, R=rotm("x", -90), at=c, box=0) + blob(glass, c + A((0, 0, -0.14 * r)), (0.19 * r, 0.19 * r, 0.08 * r), seg=(3, 8), box=0)
    m.add(J, g, gear=True)
    return m


def headband(m, slot="cloth", J="Head", tail_=True, y=0.36):
    h, r = m.F["headc"], m.F["headr"]
    w = m.F.get("wide", 1.0)
    g = band(slot, h + A((0, y * r, 0.05 * r)), 0.90 * r * w, 0.92 * r, 0.20 * r, 0.04, n=10, sq=0.1, box=0)
    if tail_:
        for i in (0, 1):
            g = g + tuft(slot, h + A((0.1 * r * (1 - 2 * i), y * r, 0.95 * r)), (0.35 * (1 - 2 * i), -0.35, 1), (1.1 + 0.25 * i) * r, 0.26 * r, 0.35, thick=0.12)
    m.add(J, g, gear=True)
    return m


def facemask(m, slot="bone", style="plain", J="Head", glow="eye"):
    """a carved mask over the face"""
    h, r = m.F["headc"], m.F["headr"]
    o = [(-0.62, 0.55), (0, 0.80), (0.62, 0.55), (0.66, 0.0), (0.36, -0.72), (0, -0.95), (-0.36, -0.72), (-0.66, 0.0)]
    if style == "beak":
        o = [(-0.62, 0.55), (0, 0.70), (0.62, 0.55), (0.60, 0.0), (0.25, -0.35), (-0.25, -0.35), (-0.60, 0.0)]
    f = h + A((0, 0, -0.98 * r))
    g = plate(slot, [(x * r, y * r) for x, y in o], f, (-1, 0, 0), UP, 0.05, 0.06, crown=0.20 * r, bend=28 / r, box=0.4)
    g = g + eyes(f + A((0.30 * r, 0.14 * r, -0.14 * r)), 0.32 * r, 0.20 * r, 14, slot=glow)
    if style == "beak":
        g = g + horn(slot, [f + A((0, 0.0, -0.10 * r)), f + A((0, -0.10 * r, -0.70 * r)), f + A((0, -0.45 * r, -1.15 * r))], 0.26 * r, n=6, mid=1, box=0.4)
    m.add(J, g, gear=True)
    return m


def shawl(m, slot="cloth", n=9, L=0.5, trim=None):
    """a hood's skirt over the shoulders"""
    c, (rw, rd) = ribs_at(m, 0.97)
    P = [c + A((math.cos(a) * rw * 0.62, 0.10, math.sin(a) * rd * 0.72)) for a in [2 * math.pi * i / n for i in range(n)]]
    Q = [c + A((math.cos(a) * (rw * 1.12 + 0.06), -L * (1.0 if i % 2 else 0.78), math.sin(a) * (rd * 1.22 + 0.06))) for i, a in enumerate([2 * math.pi * i / n for i in range(n)])]
    V = P + Q
    F_ = [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
    p = [V[q] for q in F_[0]]
    if np.cross(p[1] - p[0], p[2] - p[0]) @ (sum(p) / 4 - c) < 0:
        F_ = [q[::-1] for q in F_]
    g = G(V, F_ + [q[::-1] for q in F_], [slot] * n * 2, [1.0 - 0.1 * (i % 2) for i in range(n)] + [0.7] * n)
    g.boxes = [(c - A((0, L * 0.35, 0)), np.eye(3), A((rw * 2.2, L * 0.7, rd * 2.4)), slot, 0.7, "Block")]
    m.add(CJ(m), g, gear=True)
    if trim:
        m.add(CJ(m), limb_ring(trim, Q, 0.04), gear=True)
    return m


# ── packs and trinkets ───────────────────────────────────────────────────────
def onback(m, g, u=0.62, out=0.12, x=0.0, R=None):
    p = rear(m, u, 0, out) + A((x * m.F["tw"] * 0.5, 0, 0))
    Q = euler(x=-m.F["hunch"]) if R is None else euler(x=-m.F["hunch"]) @ R
    m.add(CJ(m), g.turn(Q).move(p), gear=True)
    return m


def quiver(m, k=1.0, side=1):
    return onback(m, X.quiver(1.15 * k * m.F["th"] / 1.9, "leather", "plume"), 0.66, 0.22, 0.28 * side, euler(z=-side * 24))


def bandolier(m, side=1, pots=True):
    strap(m, "belt", side, w=0.10, t=0.045)
    F = m.F
    for i in range(4):
        x = side * (0.55 - 0.36 * i)
        u = 0.86 - 0.18 * i
        m.add(CJ(m), blob("glass" if pots else "metal", front(m, u, x, 0.10), (0.10, 0.13, 0.10), seg=(4, 6), box=0) + lathe("wood", [(0.10, 0.05), (0.19, 0.04)], n=5, at=front(m, u, x, 0.10), box=0), gear=True)
    return m


def sack(m, k=1.0, slot="cloth3"):
    r = 0.42 * m.F["tw"] * k
    g = blob(slot, (0, -r * 0.2, r * 0.55), (r, r * 1.10, r * 0.85), seg=(6, 8), k=2.3, jag=0.05, seed=4) + band("belt", (0, r * 0.80, r * 0.45), r * 0.34, r * 0.34, r * 0.18, 0.04, n=7, box=0)
    for i in range(5):
        a = i * 1.257
        g = g + tuft(slot, (math.cos(a) * r * 0.2, r * 0.86, r * 0.45 + math.sin(a) * r * 0.2), (math.cos(a), 1.2, math.sin(a)), r * 0.45, r * 0.34, 0.1)
    return onback(m, g, 0.62, 0.0)


def pots(m, n=3, glow="flame"):
    c, (w, d) = ribs_at(m, 0.02)
    for i in range(n):
        a = math.radians(-150 + 120 * i / max(1, n - 1)) if n > 1 else -1.57
        m.add("Torso", X.firepot(c + A((math.cos(a) * (w + 0.14), -0.18, math.sin(a) * (d + 0.14))), 0.17, "pot", glow), gear=True)
    return m


def rope(m, slot="rope"):
    F = m.F
    c, (w, d) = ribs_at(m, 0.70)
    g = G()
    for i in range(3):
        a = F["spine"](0.97 - 0.03 * i) + A((-F["tw"] * (0.34 - 0.05 * i), 0.05, 0))
        b = F["spine"](0.16 + 0.04 * i) + A((F["tw"] * 0.40, 0, 0))
        P = [a, lerp(a, b, 0.33) - F["back"] * (d + 0.06), lerp(a, b, 0.70) - F["back"] * (d + 0.05), b, lerp(a, b, 0.66) + F["back"] * (d + 0.05), lerp(a, b, 0.30) + F["back"] * (d + 0.06)]
        g = g + limb_ring(slot, P, 0.055, 5)
    m.add(CJ(m), g, gear=True)
    return m


def trophies(m, n=3, slot="bone"):
    c, (w, d) = ribs_at(m, 0.02)
    for i in range(n):
        x = (i - (n - 1) / 2) * w * 0.85
        m.add("Torso", X.skull(slot, c + A((x, -0.28, -d * (1 - (x / w / 1.05) ** 2) ** 0.5 - 0.12)), 0.15 * (0.6 + 0.2 * m.F["tw"])), gear=True)
    return m


def beads(m, slot="bone", glow=None, n=9, drop=0.30):
    g = G()
    for i in range(n):
        a = -1 + 2 * i / (n - 1)
        p = front(m, 0.92 - drop * (1 - a * a), a * 0.62, 0.07)
        g = g + (gem(glow, p, 0.12, 0.2, n=5, box=0) if glow and i == n // 2 else blob(slot, p, 0.075 if i % 2 else 0.055, seg=(3, 5), box=0))
    m.add(CJ(m), g, gear=True)
    return m


def fangs_necklace(m, slot="bone", n=7):
    g = G()
    for i in range(n):
        a = -1 + 2 * i / (n - 1)
        p = front(m, 0.92 - 0.22 * (1 - a * a), a * 0.62, 0.05)
        g = g + spike(slot, p, p - A((0, 0.26, 0.02)), 0.05, n=4, box=0)
    m.add(CJ(m), g, gear=True)
    return m


def onhead(m, g, at=(0, 0.8, 0), k=1.0, J="Head"):
    h, r = m.F["headc"], m.F["headr"]
    m.add(J, g.scale(r * k).move(h + A(at) * r), gear=True)
    return m


def candle(k=1.0):
    g = lathe("bone", [(-0.05, 0.20), (0.34, 0.17), (0.40, 0.12)], n=7, box=0.3) + X.fire((0, 0.46, 0), 0.42, 0.14, 1)
    for i in range(3):
        g = g + limb("bone", [(math.cos(i * 2.1) * 0.17, 0.30, math.sin(i * 2.1) * 0.17), (math.cos(i * 2.1) * 0.24, -0.10 - 0.1 * i, math.sin(i * 2.1) * 0.24)], 0.05, n=4, sq=0, box=0)
    return g.scale(k)


def mushrooms(at, k=1.0, n=3, cap="cap", stem="stem", seed=1, d=(0, 1, 0)):
    rng = random.Random(seed)
    g = G()
    for i in range(n):
        q = k * (1.0 if i == 0 else rng.uniform(0.45, 0.7))
        a = i * 2.3
        b = A(at) + A((math.cos(a), 0, math.sin(a))) * (0 if i == 0 else 0.26 * k)
        e = b + unit(A(d) + A((math.cos(a), 0, math.sin(a))) * (0.1 if i == 0 else 0.5)) * q * 0.42
        g = g + limb(stem, [b, e], [0.085 * q, 0.06 * q], n=5, box=0) + blob(cap, e, (0.27 * q, 0.19 * q, 0.27 * q), seg=(4, 7), k=2.1, flat=-0.15, box=0.4 if i == 0 else 0)
    return g


def moss(m, joint, c, r, seed=1, slot="moss", drips=4):
    c = A(c)
    r = (r, r) if not isinstance(r, tuple) else r
    g = blob(slot, c, (r[0], 0.13 + 0.10 * r[0], r[1]), seg=(4, 8), k=2.5, jag=0.12, seed=seed, box=0)
    for i in range(drips):
        a = i * 1.7 + seed
        p = c + A((math.cos(a) * r[0] * 0.8, 0, math.sin(a) * r[1] * 0.8))
        g = g + spike(slot, p, p + A((math.cos(a) * 0.08, -0.30 - 0.14 * (i % 3), math.sin(a) * 0.08)), 0.11, n=4, box=0)
    m.add(joint, g, gear=True)
    return m


def icicles(m, joint, line, L=0.4, w=0.09, n=6, slot="ice", d=(0, -1, 0)):
    m.add(joint, teeth(slot, line, d, L, w, n, alt=0.45), gear=True)
    return m


def shards(m, joint, at, d, n=4, L=0.8, w=0.22, slot="ice", tip=None, seed=1, pair=False, gear=True):
    g = crystals(slot, at, d, n, L, w, 0.5, seed, tip, k=5)
    (m.pair if pair else m.add)(joint, g, gear=gear)
    return m


def vines(m, slot="leaf", stem="moss"):
    """round the trunk and an arm, with leaves"""
    F = m.F
    for q in range(2):
        P = []
        for i in range(9):
            a = i * 0.9 + q * 3.1
            c, (w, d) = ribs_at(m, 0.05 + 0.10 * i)
            P.append(c + A((math.cos(a) * (w + 0.05), 0, math.sin(a) * (d + 0.05))))
        g = limb(stem, P, 0.055, n=5, sq=0, box=0)
        for i in range(1, 9, 2):
            o = unit(P[i] - F["spine"](0.05 + 0.10 * i))
            g = g + tuft(slot, P[i], o + A((0, 0.4, 0)), 0.36, 0.24, 0.3, thick=0.15)
        m.add(CJ(m), g, gear=True)
    return m


def rockhide(m, slot="stone", n=7, seed=3, k=1.0):
    """plates of stone grown over the back, shoulders and arms"""
    F = m.F
    for i in range(n):
        u = 0.98 - 0.11 * i
        for s in ((1, -1) if i % 2 else (0,)):
            m.add(CJ(m), rock(slot, rear(m, max(0.1, u), s * 0.52, 0.0), (F["tw"] * 0.17 * k, F["th"] * 0.10 * k, F["td"] * 0.17 * k), seed + i, 3, 0.12, seg=(4, 6), box=0.3), gear=True)
    e, w, aw = F["el"], F["wr"], F["armw"]
    m.pair("Arm", rock(slot, F["sh"] + A((aw * 0.20, aw * 0.22, 0)), (aw * 0.60, aw * 0.44, aw * 0.62), seed, 3, 0.12, seg=(4, 7)), gear=True)
    m.pair(F["armJ"], rock(slot, lerp(e, w, 0.45) + A((aw * 0.26, 0, 0.05)), (aw * 0.36, aw * 0.55, aw * 0.44), seed + 2, 3, 0.12, seg=(4, 6), box=0.5), gear=True)
    return m


# ── the weapon in hand ───────────────────────────────────────────────────────
def weapon(m, w, off_=None, b=None, k=1.0):
    """by the kind's knob; sized to the arm that holds it"""
    b = b or {}
    F = m.F
    q = k * F["arm"] / 2.2
    big = F["armw"]
    ice = b.get("iceWeapon")
    blade = "ice" if ice else "metal"
    if w in (None, "none"):
        pass
    elif w == "club":
        hold(m, X.club(1.7 * q, 0.24 + 0.20 * big), tilt=50)
    elif w == "greatclub":
        hold(m, X.club(2.4 * q, 0.22 + 0.30 * big, n=8, seed=3), tilt=50)
    elif w == "axe":
        hold(m, X.axe(1.7 * q, 0.70 * q, 0.95 * q, blade), tilt=48)
    elif w == "greataxe":
        hold(m, X.axe(2.6 * q, 0.95 * q, 1.35 * q, blade, True, r=0.085, down=1.3 * q, trim="trim"), tilt=40)
    elif w == "hammer":
        hold(m, X.hammer(1.9 * q, 0.95 * q, 0.62 * q, 0.62 * q, blade, down=0.6, glow="glow" if b.get("forge") else None), tilt=46)
    elif w == "sword":
        hold(m, X.sword(1.95 * q, 0.34 * q, blade), tilt=54)
    elif w == "greatsword":
        hold(m, X.sword(2.9 * q, 0.55 * q, blade, t=0.06, style="straight"), tilt=44)
    elif w == "scimitar":
        hold(m, X.sword(1.9 * q, 0.44 * q, blade, style="curved"), tilt=52)
    elif w == "cleaver":
        hold(m, X.sword(1.9 * q, 0.50 * q, blade, style="cleaver"), tilt=50)
    elif w == "dagger":
        hold(m, X.dagger(1.05 * q, blade, 0.24 * q), tilt=62)
    elif w == "spear":
        hold(m, X.spear(3.1 * q, blade, tip="ice" if ice else "leaf", down=1.35 * q, size=1.05 * q), tilt=24)
    elif w == "glaive":
        hold(m, X.spear(3.1 * q, blade, tip="ice" if ice else "glaive", down=1.35 * q, size=1.15 * q), tilt=26)
    elif w == "trident":
        hold(m, X.spear(3.0 * q, blade, tip="trident", down=1.35 * q, size=1.0 * q), tilt=24)
    elif w == "lance":
        hold(m, X.spear(3.6 * q, blade, tip="lance", down=1.1 * q, size=1.1 * q), tilt=68)
    elif w == "javelin":
        hold(m, X.spear(2.5 * q, blade, tip="barb", down=0.9 * q, r=0.045, size=0.8 * q), tilt=42)
    elif w == "pick":
        hold(m, X.pick(1.55 * q, 0.80 * q), tilt=50)
    elif w == "wrench":
        hold(m, X.wrench(1.6 * q).scale(1.15), tilt=52)
    elif w == "sling":
        m.add(F["handJ"] + "R", X.sling(1.25 * q).move(F["grip"]), gear=True)
    elif w == "whip":
        hold(m, X.whip(1.2 * q, "leather", "flame" if b.get("flame") else None), tilt=30)
    elif w == "crossbow":
        hold(m, X.crossbow(1.15 * q), tilt=78, roll=0)
    elif w == "staff":
        hold(m, X.staff(2.75 * q, b.get("staffTop", "orb"), 1.15 * q, feathers="plume" if b.get("feathers") else None, r=0.07), tilt=14)
    if b.get("twin") and w not in (None, "none", "staff"):
        g = {"dagger": lambda: X.dagger(1.05 * q, blade, 0.24 * q), "axe": lambda: X.axe(1.7 * q, 0.70 * q, 0.95 * q, blade), "sword": lambda: X.sword(1.95 * q, 0.34 * q, blade), "scimitar": lambda: X.sword(1.9 * q, 0.44 * q, blade, style="curved")}.get(w)
        if g:
            hold(m, g(), tilt=50, side="L")
    if off_ == "bow":
        H_ = (3.4 if b.get("longbow") else 2.7) * q
        g = X.bow(H_, "wood", "trim", "ice" if ice else "bone", depth=0.62 * q, t=0.075, w=0.13)
        hold(m, g, tilt=4, side="L")
    elif off_ and off_.startswith("shield_"):
        kd = off_[7:]
        r = {"round": 0.92, "kite": 0.88, "tower": 0.98}.get(kd, 0.9) * (0.45 + 0.30 * F["tw"])
        off(m, X.shield(kd, r, "wood" if kd == "round" and not b.get("metal") else "shield", "metal", "trim", mark=None if kd == "round" else "trim"), at=(0.45, -0.10, -0.12), turn=(0, -34, 0))
    return m


# ── what makes one of them itself ────────────────────────────────────────────
def pelthood(m, slot="fur", kind="wolf", drape=True):
    """a beast's head worn as a hood, its hide down the back"""
    h, r = m.F["headc"], m.F["headr"]
    c = h + A((0, 0.42 * r, 0.05 * r))
    g = blob(slot, c, (1.06 * r, 0.74 * r, 1.15 * r), seg=(5, 9), k=2.4, flat=-0.2)
    e = c + A((0, 0.05 * r, -1.35 * r))
    g = g + limb(slot, [c + A((0, 0.12 * r, -0.70 * r)), e], [(0.52 * r, 0.34 * r), (0.30 * r, 0.20 * r)], n=7, sq=0.3, cap=(0.2, 0.4), box=0.8) + blob("dark", e + A((0, 0.10 * r, -0.10 * r)), (0.14 * r, 0.10 * r, 0.10 * r), seg=(3, 6), box=0)
    g = g + eyes(c + A((0.40 * r, 0.30 * r, -0.80 * r)), 0.22 * r, 0.12 * r, 20, slot="dark", socket=None)
    for s in (1, -1):
        g = g + teeth("bone", [e + A((s * 0.24 * r, -0.12 * r, 0.05 * r)), c + A((s * 0.46 * r, -0.12 * r, -0.70 * r))], (0, -1, 0), 0.22 * r, 0.06 * r, 4)
        if kind == "bear":
            g = g + blob(slot, c + A((s * 0.68 * r, 0.62 * r, 0.05 * r)), (0.27 * r, 0.27 * r, 0.12 * r), seg=(4, 7), box=0.3)
        else:
            g = g + spike(slot, c + A((s * 0.52 * r, 0.50 * r, 0.10 * r)), c + A((s * 0.72 * r, 1.30 * r, 0.20 * r)), 0.30 * r, n=4, flat=0.4, box=0.3)
    m.add("Head", g, gear=True)
    if drape:
        c2, (w, d) = ribs_at(m, 0.95)
        T = [c2 + A((x * w * 0.95, 0.12, 0)) + m.F["back"] * (d + 0.03) for x in (-1, -0.33, 0.33, 1)]
        m.add(CJ(m), cloth(slot, T, m.F["th"] * 0.95, 0.12, 0.5, out=(0, 0, 1), seed=8, rows=3), gear=True)
    return m


def keg(m, k=1.0, glow=None):
    r = 0.30 * m.F["tw"] * k
    g = lathe("wood", [(-r * 1.25, r * 0.80), (0, r), (r * 1.25, r * 0.80)], n=10) + band("metal", (0, r * 0.7, 0), r * 0.92, r * 0.92, r * 0.18, 0.03, n=10, sq=0, box=0) + band("metal", (0, -r * 0.7, 0), r * 0.92, r * 0.92, r * 0.18, 0.03, n=10, sq=0, box=0)
    if glow:
        g = g + limb("rope", [(0, r * 1.2, 0), (r * 0.2, r * 1.55, 0.1), (r * 0.05, r * 1.85, 0)], 0.04, n=4, box=0) + X.fire((r * 0.05, r * 1.85, 0), r * 0.7, r * 0.25, 1)
    return onback(m, g, 0.60, r * 0.85)


def bigpack(m, k=1.0, things=True):
    """a pack as big as whoever carries it"""
    w, h = m.F["tw"] * 0.86 * k, m.F["th"] * 0.95 * k
    d = m.F["td"] * 0.75 * k
    g = block("leather", (0, 0.05, d * 0.5), (w, h, d), 0.14, box=1.2) + limb("cloth3", [(-w * 0.62, h * 0.62, d * 0.5), (w * 0.62, h * 0.62, d * 0.5)], h * 0.16, n=8, sq=0, box=0.8)
    for s in (1, -1):
        g = g + block("belt", (s * w * 0.28, 0.05, d * 0.5), (w * 0.10, h * 1.04, d * 1.06), 0.02, box=0)
    if things:
        g = g + X.pouch((0, -h * 0.18, d + 0.10), 1.4 * k, R=euler(y=180))
        g = g + lathe("metal", [(-0.22, 0.20), (0.02, 0.26), (0.06, 0.30)], n=8, at=(w * 0.60, -h * 0.15, d * 0.5), box=0.4)
        g = g + limb("wood", [(-w * 0.52, -h * 0.5, d * 0.6), (-w * 0.60, h * 1.05, d * 0.6)], 0.05, n=5, box=0)
    return onback(m, g, 0.55, -0.02)


def pal(m, kind="hawk", k=1.0, side=-1):
    """an animal on the shoulder"""
    F = m.F
    p = F["sh"] * A((side, 1, 1)) + A((0, F["armw"] * 0.55, 0))
    q = 0.42 * k * (0.6 + 0.35 * F["tw"])
    if kind == "hawk":
        g = blob("feather", (0, q * 0.95, 0), (q * 0.42, q * 0.72, q * 0.50), seg=(5, 7), R=rotm("x", 14)) + blob("feather", (0, q * 1.75, -q * 0.16), q * 0.34, seg=(4, 7), box=0.4) + spike("trim", (0, q * 1.72, -q * 0.42), (0, q * 1.55, -q * 0.82), q * 0.13, n=4, box=0)
        g = g + eyes((q * 0.18, q * 1.84, -q * 0.38), q * 0.14, q * 0.12, 15, socket=None) + tuft("feather", (0, q * 0.5, q * 0.3), (0, -0.7, 1), q * 1.3, q * 0.5, 0.05, thick=0.15, tone=0.8)
        for s in (1, -1):
            g = g + tuft("feather", (s * q * 0.38, q * 1.25, 0), (s * 0.5, -0.9, 0.6), q * 1.45, q * 0.55, 0.05, up=(s, 0.2, 0), thick=0.18, tone=0.86)
    elif kind == "spider":
        g = blob("dark", (0, q * 0.5, q * 0.35), (q * 0.55, q * 0.45, q * 0.62), seg=(4, 7)) + blob("dark", (0, q * 0.42, -q * 0.28), q * 0.32, seg=(4, 6), box=0) + eyes((q * 0.13, q * 0.52, -q * 0.56), q * 0.14, q * 0.12, 0, socket=None) + gem("glow", (0, q * 0.85, q * 0.45), q * 0.26, q * 0.36, n=4, box=0)
        for i in range(4):
            for s in (1, -1):
                a = math.radians(-50 + 34 * i)
                o = A((s * math.cos(a), 0, math.sin(a)))
                g = g + limb("dark", [A((0, q * 0.4, 0)) + o * q * 0.2, A((0, q * 0.85, 0)) + o * q * 0.75, A((0, 0, 0)) + o * q * 1.15], [q * 0.09, q * 0.08, q * 0.03], n=4, sq=0, box=0)
    elif kind == "raven":
        g = blob("dark", (0, q * 0.7, q * 0.05), (q * 0.34, q * 0.42, q * 0.66), seg=(5, 7)) + blob("dark", (0, q * 1.15, -q * 0.52), q * 0.29, seg=(4, 6), box=0) + spike("horn", (0, q * 1.12, -q * 0.74), (0, q * 1.02, -q * 1.2), q * 0.11, n=4, box=0) + tuft("dark", (0, q * 0.6, q * 0.6), (0, -0.2, 1), q * 0.9, q * 0.45, 0.1, thick=0.15) + eyes((q * 0.15, q * 1.2, -q * 0.74), q * 0.10, q * 0.10, 0, socket=None)
    m.add(CJ(m), g.move(p), gear=True)
    return m


def hat(m, style="wide", slot="cloth", trim="trim", k=1.0):
    h, r = m.F["headc"], m.F["headr"] * k
    w = m.F.get("wide", 1.0)
    c = h + A((0, 0.46 * r, 0.05 * r))
    if style == "wide":
        g = lathe(slot, [(-0.10 * r, 1.75 * r), (0.0, 1.70 * r), (0.12 * r, 0.95 * r), (0.70 * r, 0.62 * r), (0.95 * r, 0.30 * r)], n=11, at=c, box=1.2) + band(trim, c + A((0, 0.20 * r, 0)), 0.86 * r, 0.86 * r, 0.16 * r, 0.03, n=11, sq=0, box=0)
    elif style == "witch":
        g = lathe(slot, [(-0.06 * r, 1.70 * r), (0.04, 1.62 * r), (0.14 * r, 0.92 * r)], n=11, at=c, box=0.8) + horn(slot, [c + A((0, 0.05 * r, 0)), c + A((0, 1.0 * r, 0.10 * r)), c + A((0, 1.75 * r, 0.45 * r)), c + A((0, 2.0 * r, 1.0 * r))], 0.92 * r, 0.04, n=9, mid=1, box=0.7) + band(trim, c + A((0, 0.22 * r, 0)), 0.88 * r, 0.88 * r, 0.18 * r, 0.03, n=11, sq=0, box=0)
    elif style == "mitre":
        g = plate(slot, [(-0.80 * r * w, 0), (0.80 * r * w, 0), (0.86 * r * w, 0.75 * r), (0, 1.95 * r), (-0.86 * r * w, 0.75 * r)], c + A((0, -0.05 * r, -0.62 * r)), (-1, 0, 0), (0, 1, 0.12), 0.05, 0.05, bend=30 / r, edge=trim, edge_w=0.11 * r) + blob(slot, c + A((0, 0.2 * r, 0.1 * r)), (0.90 * r * w, 0.95 * r, 0.80 * r), seg=(4, 9), flat=-0.2, box=0.6) + gem("glow", c + A((0, 0.72 * r, -0.86 * r)), 0.30 * r, 0.46 * r, 0.14 * r, n=6, box=0)
    elif style == "cone":
        g = lathe(slot, [(-0.10 * r, 1.05 * r), (0.55 * r, 0.80 * r), (1.75 * r, 0.10 * r)], n=9, at=c, box=1.0) + band(trim, c, 1.0 * r, 1.0 * r, 0.2 * r, 0.03, n=9, sq=0, box=0)
    m.add("Head", g, gear=True)
    return m


def feathercloak(m, slot="feather", rows=4, n=9, L=0.62, k=1.0):
    """a mantle of long feathers, from the shoulders down the back"""
    F = m.F
    for q in range(rows):
        u = 0.98 - 0.20 * q
        c, (w, d) = ribs_at(m, max(0.0, u))
        for i in range(n):
            a = math.pi * (-0.12 + 1.24 * (i + 0.5 * (q % 2)) / (n - 0.5))
            o = A((math.cos(a) * (w + 0.10 + 0.08 * q) * 1.12, 0, math.sin(a) * (d + 0.10 + 0.10 * q)))
            m.add(CJ(m), tuft(slot, c + o * 0.92 - A((0, max(0, 0.18 - u) * F["th"], 0)), unit(o) * 0.42 + A((0, -1, 0)), F["th"] * 0.42 * k, F["tw"] * 0.24, 0.05, up=unit(o), thick=0.12, tone=1.0 - 0.12 * (i % 2) - 0.05 * q), gear=True)
    return m


def backspikes(m, slot="bone", n=5, L=0.6, r=0.14, x=0.0, lean=0.7, joint=None):
    for i in range(n):
        u = 1.0 - 0.17 * i
        for s in ((1, -1) if x else (0,)):
            p = rear(m, u, x * s, -0.04)
            m.add(joint or CJ(m), spike(slot, p, p + m.F["back"] * L * (1 - 0.10 * i) + A((x * s * 0.4, L * lean, 0)), r, n=5, bend=A((0, -0.1, 0))), gear=True)
    return m


def poles(m, tops=("skull",), k=1.0, spread=0.5, slot="wood"):
    """stakes on the back, something on each"""
    n = len(tops)
    for i, t in enumerate(tops):
        x = (i - (n - 1) / 2) * spread * 2 / max(1, n - 1) if n > 1 else 0
        H = m.F["th"] * (1.35 - 0.18 * abs(x)) * k
        g = limb(slot, [(0, -m.F["th"] * 0.45, 0.08), (0, H, 0.10)], 0.055 * (0.6 + 0.2 * m.F["tw"]), n=5, box=0.5)
        q = 0.16 * m.F["tw"]
        if t == "skull":
            g = g + X.skull("bone", (0, H + q * 0.5, 0.05), q)
        elif t == "horn":
            g = g + horn("horn", [(-q * 1.8, H + q * 1.4, 0.1), (-q, H, 0.1), (0, H - q * 0.2, 0.1), (q, H, 0.1), (q * 1.8, H + q * 1.4, 0.1)], q * 0.26, q * 0.05, n=5, mid=1)
        elif t == "lamp":
            g = g + limb("wood", [(0, H, 0.1), (0, H + q * 0.3, -q * 1.5)], 0.045, n=4, box=0) + block("lamp", (0, H - q * 0.9, -q * 1.5), (q * 0.8, q * 1.1, q * 0.8), 0.04, box=0.4) + lathe("metal", [(0, q * 0.7), (q * 0.4, q * 0.1)], n=4, at=(0, H - q * 0.35, -q * 1.5), box=0)
        elif t == "flame":
            g = g + lathe("metal", [(0, q * 0.4), (q * 0.6, q * 0.9)], n=6, at=(0, H, 0.1), box=0.3) + X.fire((0, H + q * 0.6, 0.1), q * 2.4, q * 0.8, 3)
        elif t == "flag":
            g = g + plate("paint", [(0, 0), (q * 3.4, -q * 0.5), (q * 2.6, -q * 1.1), (q * 3.2, -q * 2.0), (0, -q * 1.9)], (0.03, H, 0.1), (1, 0, 0.2), UP, 0.025, 0.03, box=0.7)
        elif t == "gem":
            g = g + gem("glow", (0, H + q * 0.7, 0.1), q * 1.1, q * 2.2, n=6)
        onback(m, g, 0.55, 0.06, x, euler(z=-x * 34))
    return m


def trap(m):
    """a steel jaw trap on the hip"""
    c, (w, d) = ribs_at(m, 0.0)
    g = G()
    for s in (1, -1):
        g = g + ring("metal", (0, 0, 0), 0.34, 0.04, n=7, axis=(0, s * 0.35, 1), arc=(0, 180) if s > 0 else (180, 360), m=4)
        for i in range(5):
            a = math.radians(18 + 36 * i) * s
            p = A((math.cos(a) * 0.34, math.sin(a) * 0.34, 0))
            g = g + spike("metal", p, p * 0.62 + A((0, 0, -0.10)), 0.05, n=4, box=0)
    g.boxes = [(A((0, 0, 0)), np.eye(3), A((0.7, 0.7, 0.1)), "metal", 0.8, "Block")]
    m.add("Torso", g.turn(rotm("y", 70)).move(c + A((w + 0.16, -0.38, 0.05))), gear=True)
    return m


def tusks(m, slot="bone", k=1.0):
    """great tusks round the shoulders"""
    F = m.F
    s_ = F["sh"]
    aw = F["armw"] * k
    P = [s_ + A((-aw * 0.2, aw * 0.35, aw * 0.5)), s_ + A((aw * 0.5, aw * 0.75, aw * 0.1)), s_ + A((aw * 0.75, aw * 1.0, -aw * 0.7)), s_ + A((aw * 0.45, aw * 1.35, -aw * 1.3))]
    m.pair("Arm", horn(slot, P, aw * 0.20, 0.02, n=5, mid=1), gear=True)
    return m


def wrap(m, slot="cloth", low="cloth2", loose=True):
    """a scarf round the neck and jaw, its ends flying"""
    F = m.F
    p = F["neck"] + A((0, 0.02, -0.02))
    k = max(F["P"]["neck"] * 1.6, F["headr"] * 0.62)
    m.add(CJ(m), band(slot, p, k, k * 1.05, F["headr"] * 0.55, 0.06, n=9, sq=0.05), gear=True)
    if loose:
        for i in (0, 1):
            m.add(CJ(m), tuft(low if i else slot, p + A(((-1) ** i * 0.12, 0, k)), (0.3 * (-1) ** i, -0.45, 1), F["th"] * (0.75 + 0.15 * i), k * 0.55, 0.45, thick=0.10), gear=True)
    return m


def slate(m, slot="stone", rune="glow", k=1.0):
    """a slab of runes on the back"""
    w, h = m.F["tw"] * 0.62 * k, m.F["th"] * 1.05 * k
    g = plate(slot, [(-w / 2, -h * 0.5), (w / 2, -h * 0.5), (w * 0.55, h * 0.30), (w * 0.15, h * 0.62), (-w * 0.45, h * 0.45)], (0, 0, 0.12), (1, 0, 0), UP, 0.11, 0.08, box=1.2)
    for i in range(3):
        g = g + limb(rune, [(-w * 0.22, h * (0.22 - 0.24 * i), 0.26), (w * 0.05, h * (0.30 - 0.24 * i), 0.26), (w * 0.24, h * (0.16 - 0.24 * i), 0.26)], [(0.05, 0.03)] * 3, n=4, box=0)
    return onback(m, g, 0.72, 0.05)
