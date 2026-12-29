"""the undead"""
import math
from mk_core import *  # noqa: F401,F403
from mk_core import A, G
import mk_bodies as B
import mk_gear as X
import mk_heads as H
from mk_fam_folk1 import hold
from mk_kinds import design, new


def shroud(m, y0=2.55, y1=0.15, rx=0.62, rz=0.42, flare=1.0, n=14, slot="cloth", low="cloth2", rag=0.5, seed=1, joint="Torso", tail_=0.7):
    """a robe with nobody's legs in it: narrow at the waist, spreading, torn into tongues that trail
    behind"""
    import random
    rng = random.Random(seed)
    rows = 5
    V, Fc, S, T = [], [], [], []
    for r in range(rows + 1):
        u = r / rows
        for i in range(n):
            a = 2 * math.pi * i / n
            k = 1 + flare * (0.9 * u - 0.35 * u * u) + (0.10 * (-1) ** i) * u
            cut = 1.0 - (rag * (0.15 + 0.85 * (i % 2)) * rng.uniform(0.7, 1.0) if r == rows else 0)
            y = y0 + (y1 - y0) * (u if r < rows else (rows - 1) / rows + cut / rows * (1 + rag * 1.4))
            bz = tail_ * u * u * (1.2 if math.sin(a) > 0 else 0.7)
            V.append(A((math.cos(a) * rx * k, y, math.sin(a) * rz * k + bz)))
    for r in range(rows):
        for i in range(n):
            a, b = r * n + i, r * n + (i + 1) % n
            Fc.append([a, b, b + n, a + n])
            S.append(slot if r < rows - 1 else low)
            T.append(1.0 if i % 2 else 0.86)
    nv = len(V)
    c = sum(V) / nv
    p = [V[q] for q in Fc[0]]
    nn = np.cross(p[1] - p[0], p[2] - p[0])
    if nn @ (sum(p) / 4 - A((c[0], p[0][1], p[0][2] * 0))) < 0:
        Fc = [q[::-1] for q in Fc]
    V += [v * A((0.90, 1, 0.90)) + A((0, 0.03, v[2] * 0.02)) for v in V[:nv]]
    m_ = len(Fc)
    Fc += [[i + nv for i in q[::-1]] for q in Fc[:m_]]
    S += ["dark"] * m_
    T += [0.9] * m_
    g = G(V, Fc, S, T)
    g.boxes = [(A((0, y0 + (y1 - y0) * 0.30, 0.10)), np.eye(3), A((rx * 2.5, (y0 - y1) * 0.6, rz * 2.5)), slot, 1.2, "Block"),
               (A((0, y0 + (y1 - y0) * 0.72, 0.10 + tail_ * 0.5)), np.eye(3), A((rx * 3.0, (y0 - y1) * 0.4, rz * 3.0)), slot, 1.0, "Block")]
    m.add(joint, g)
    return m


def ribs(m, c, w, h, d, n=4, slot="bone", joint="Torso", hunch=0):
    g = limb(slot, [c + A((0, -h * 0.62, d * 0.45)), c + A((0, h * 0.55, d * 0.40))], [0.09, 0.09], n=6, box=0)
    g = g + limb(slot, [c + A((0, h * 0.40, -d * 0.52)), c + A((0, -h * 0.10, -d * 0.60))], [(0.10, 0.05), (0.07, 0.04)], n=5, box=0)
    for i in range(n):
        y = h * (0.40 - 0.80 * i / (n - 1))
        k = 1 - 0.13 * abs(i - 1) - 0.10 * max(0, i - 2)
        for s in (1, -1):
            g = g + limb(slot, [c + A((0.04 * s, y + 0.06, d * 0.42)), c + A((s * w * 0.50 * k, y + 0.03, d * 0.12)), c + A((s * w * 0.46 * k, y - 0.06, -d * 0.34)), c + A((s * w * (0.07 + 0.1 * (i / n)), y - 0.12, -d * 0.56))], [(0.055, 0.085)] * 4, n=5, sq=0, box=0, tone=1.0 - 0.03 * i)
    g.boxes = [(c, rotm("x", -hunch), A((w * 0.95, h * 1.1, d * 0.9)), slot, 1.0, "Block")]
    m.add(joint, g)
    return m


def hood(m, slot="cloth", low="cloth2", k=1.0, point=0.7, J="Head"):
    """a deep cowl: the skull looks out of the dark of it"""
    h, r = m.F["headc"], m.F["headr"] * k
    n = 9
    rings = []
    for q, (z, w, up, dn, y) in enumerate(((-1.18, 0.80, 0.98, 0.70, 0.04), (-0.72, 1.02, 1.10, 0.98, 0.04), (0.10, 1.04, 1.12, 1.10, 0.02), (0.78, 0.70, 0.80, 0.85, 0.00), (1.12 + point, 0.10, 0.10, 0.10, 0.30))):
        R = []
        for i in range(n):
            a = math.radians(-60 + 300 * i / (n - 1))
            c, s = math.cos(a), math.sin(a)
            R.append(h + A((c * w * r, (s * (up if s > 0 else dn) + y) * r, z * r + (0.16 * r if s < 0 else 0))))
        rings.append(R)
    V = [p for R in rings for p in R]
    Fc, S, T = [], [], []
    for q in range(len(rings) - 1):
        for i in range(n - 1):
            a = q * n + i
            Fc.append([a, a + 1, a + 1 + n, a + n])
            S.append(low if q == 0 else slot)
            T.append((1.0 if i % 2 else 0.92) * (1.1 if q == 0 else 1.0))
    c = h
    p = [V[i] for i in Fc[n]]
    nn = np.cross(p[1] - p[0], p[2] - p[0])
    if nn @ (sum(p) / 4 - c) < 0:
        Fc = [q[::-1] for q in Fc]
    nv = len(V)
    V += [h + (v - h) * 0.90 + A((0, 0, 0.0)) for v in V]
    mm = len(Fc)
    Fc += [[i + nv for i in q[::-1]] for q in Fc[:mm]]
    S += ["dark"] * mm
    T += [0.8] * mm
    for i in range(n - 1):  # (the front edge)
        a = [i, i + 1, i + 1 + nv, i + nv]
        Fc += [a, a[::-1]]
        S += [low] * 2
        T += [1.15] * 2
    g = G(V, Fc, S, T)
    g.boxes = [(h + A((0, 0.12 * r, 0.25 * r)), np.eye(3), A((r * 1.9, r * 2.0, r * 1.7)), slot, 1.0, "Block")]
    m.add(J, g)
    return m


def bone_arm(m, hand_="claw", slot="bone", sleeve="cloth", low="cloth2", el=(0.34, -0.95, 0.0), wr=(0.42, -1.75, -0.42), sh=(0.86, 3.70, 0.0), r=0.085, big=1.0):
    """a sleeve cut to ribbons with a dead hand out of it"""
    s = A(sh)
    m.jpair("Arm", "Torso", s)
    e, w = s + A(el), s + A(wr)
    g = limb(slot, [s, e], [r * 1.3, r * 1.1], n=6, box=0) + limb(slot, [e, w], [(r * 1.5, r), (r * 1.1, r * 0.9)], n=6, box=0.4)
    g = g + blob(slot, e, r * 1.7, seg=(4, 6), box=0)
    d = unit(w - e)
    x = unit(np.cross(d, A((0, 0.3, 1))))
    f = np.cross(d, x)
    for i in range(4):
        a = (i - 1.5) / 1.5
        b = w + x * a * 0.13 * big + d * 0.05
        q = b + d * 0.30 * big + x * a * 0.12 * big
        t = q + d * 0.26 * big - f * 0.16 * big * (1 if f[1] > 0 else -1)
        g = g + limb(slot, [b, q, t], [r * 0.62, r * 0.52, r * 0.12], n=5, sq=0, box=0)
    g = g + limb(slot, [w, w + x * -0.24 * big + d * 0.16 * big], [r * 0.6, r * 0.3], n=5, sq=0, box=0)
    if sleeve:
        g = g + limb(sleeve, [s + A((-0.12, 0.10, 0.02)), lerp(s, e, 0.6), lerp(e, w, 0.30)], [(0.32, 0.34), (0.27, 0.30), (0.30, 0.40)], n=8, sq=0.1, cap=(0.5, 0), box=1.0)
        c = lerp(e, w, 0.28)
        for i in range(7):
            a = 2 * math.pi * i / 7
            o = x * math.cos(a) * 0.28 + f * math.sin(a) * 0.36
            g = g + tuft(low, c + o * 0.8, d * 0.8 + o * 0.7 + A((0, -0.75, 0.25)), 0.75 + 0.28 * (i % 2), 0.32, 0.12, thick=0.12)
    m.pair("Arm", g)
    m.F.update(sh=s, el=e, wr=w, hand=w + d * 0.22, grip=w + d * 0.24, armw=0.5)
    return m


@design("wraith")
def wraith(k):
    m = new(k, cloth=(58, 56, 88), cloth2=(82, 82, 132), bone=(206, 206, 214), eye=(178, 160, 255), glow=(150, 120, 255), metal=(120, 124, 150), wood=(56, 48, 60))
    c = A((0, 2.70, 0))
    m.joint("Torso", None, c)
    shroud(m, 2.75, 0.10, 0.58, 0.40, 1.15, tail_=0.95)
    ribs(m, A((0, 3.28, 0.02)), 1.15, 1.15, 0.78)
    m.add("Torso", blob("glow", (0, 3.20, 0.02), (0.22, 0.30, 0.18), seg=(4, 6), box=0))
    m.add("Torso", limb("bone", [(-0.80, 3.80, 0.05), (0, 3.92, -0.12), (0.80, 3.80, 0.05)], [0.09, 0.08, 0.09], n=6, box=0))
    # a mantle over the shoulders, torn
    for i in range(12):
        a = 2 * math.pi * (i + 0.5) / 12
        o = A((math.cos(a) * 0.78, 0, math.sin(a) * 0.44))
        if o[2] < -0.3:
            continue
        m.add("Torso", tuft("cloth2" if i % 2 else "cloth", A((0, 3.98, 0.05)) + o * 0.72, o * 1.2 + A((0, -1.0, 0.1)), 1.25 + 0.3 * (i % 3), 0.62, 0.05, thick=0.16))
    m.add("Torso", band("cloth", (0, 4.0, 0.05), 0.44, 0.36, 0.34, 0.06, n=9))
    m.F.update(head=A((0, 4.16, -0.06)), hr=0.52, hip=c)
    m.joint("Head", "Torso", (0, 4.16, -0.02))
    h = A((0, 4.66, -0.14))
    m.F.update(headc=h, headr=0.56, crown=h + A((0, 0.6, 0)))
    m.add("Head", X.skull("bone", h + A((0, -0.02, -0.10)), 0.50, eyeslot="dark"))
    m.add("Head", eyes(h + A((0.19, 0.04, -0.52)), 0.20, 0.17, 10, socket=None))
    hood(m, point=0.55, k=1.05)
    bone_arm(m, sh=(0.86, 3.72, 0.0), big=1.25)
    m.F["grip"] = m.F["hand"]
    hold(m, X.spear(3.6, "metal", "wood", "scythe", down=1.6, r=0.06, size=1.25), tilt=20)
    for s, L in ((1, 5), (-1, 4)):  # (a broken chain at the waist)
        for i in range(L):
            m.add("Torso", ring("metal", (s * 0.40, 2.62 - i * 0.19, -0.44 - 0.05 * i), 0.085, 0.03, n=6, axis=(1, 0, 0) if i % 2 else (0, 0, 1), m=4), gear=True)
    return m
