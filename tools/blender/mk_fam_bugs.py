"""the crawling families: ants, wasps, beetles, mantises, spiders, scorpions, centipedes"""
import math
from mk_core import *  # noqa: F401,F403
from mk_core import A, G
import mk_core as K
import mk_bodies as B
import mk_gear as X
from mk_fam_spiders import spider_body
from mk_kinds import design, new


# ── six legs ─────────────────────────────────────────────────────────────────
def antenna(m, at, L=1.0, club=False, up=0.7, r=0.05, slot="skin", fan=0):
    at = A(at)
    m.jpair("Ant", "Head", at)
    e = at + A((0.22, 0.42 * up, -0.35)) * L
    t = e + A((0.18, 0.10 * up, -0.75)) * L
    g = limb(slot, [at, e, t], [r * 1.2, r, r * 0.5], n=5, sq=0, box=0.6)
    if club:
        g = g + blob(slot, t, (r * 2.2, r * 1.8, r * 3.4), seg=(3, 6), box=0)
    for i in range(fan):
        g = g + limb(slot, [t, t + A((-0.10 + 0.14 * i, 0.10 + 0.04 * i, -0.34)) * L], [r * 0.9, r * 1.2], n=4, box=0)
    m.pair("Ant", g)


def mandibles(m, at, L=0.6, w=0.13, slot="claw", hook=1.0, teeth_=2, wide=0.3):
    at = A(at)
    m.jpair("Mand", "Head", at)
    P = [at, at + A((wide * L, -0.02, -0.42 * L)), at + A((wide * 0.75 * L, -0.04, -0.85 * L)), at + A((-0.18 * hook * L, -0.05, -1.12 * L))]
    g = horn(slot, P, w, 0.02, n=6, mid=1, flat=0.7)
    for i in range(teeth_):
        p = lerp(P[1], P[2], 0.2 + 0.6 * i)
        g = g + spike(slot, p, p + A((-0.30 * L, 0, -0.10 * L)), w * 0.55, n=4, box=0)
    m.pair("Mand", g)


def bughead(m, c, r, eyes_=(0.30, 0.34), eyex=0.62, slot="skin", face="skin2", brow=True, ey=0.18, ez=-0.42, slant=10):
    """a hard mask of a head: a wedge, great side eyes"""
    c = A(c)
    g = blob(slot, c, (r[0], r[1], r[2]), seg=(6, 9), k=2.5)
    g = g + blob(face, c + A((0, -r[1] * 0.35, -r[2] * 0.55)), (r[0] * 0.62, r[1] * 0.55, r[2] * 0.52), seg=(4, 7), k=2.8, box=0)
    g = g + eyes(c + A((r[0] * eyex, r[1] * ey, r[2] * ez * 1.25)), eyes_[0], eyes_[1], slant, out=1.3)
    if brow:
        for s in (1, -1):
            g = g + limb(slot, [c + A((s * r[0] * 0.18, r[1] * 0.55, -r[2] * 0.72)), c + A((s * r[0] * 0.70, r[1] * 0.72, -r[2] * 0.40))], [0.09, 0.07], n=5, box=0, tone=0.9)
    m.add("Head", g)
    m.F.update(headc=c, headr=max(r), crown=c + A((0, r[1], 0)))


def bug(m, kind="ant", th=(0.46, 0.46, 0.62), y=1.25, ab=(0.68, 0.62, 0.95), abc=None, waist=True, head=(0.56, 0.48, 0.56), hc=None, legs=3, legx=1.75, legr=0.085, knee=0.85, legz=None, legslot="skin", tip="claw", hair=None, bands=None, abslot="skin", segs=4, thslot="skin"):
    """Body, Abdomen, Head and the legs"""
    F = m.F
    b = A((0, y, 0))
    m.joint("Body", None, b)
    m.add("Body", blob(thslot, b, th, seg=(6, 10), k=2.4) + blob(thslot, b + A((0, th[1] * 0.35, -th[2] * 0.42)), (th[0] * 0.80, th[1] * 0.75, th[2] * 0.52), seg=(5, 8), k=2.5, tone=1.06, box=0))
    w = b + A((0, 0.02, th[2] * 0.9))
    abc = A(abc) if abc is not None else b + A((0, 0.18, th[2] + ab[2] * 1.12))
    m.joint("Abdomen", "Body", w)
    if waist:
        m.add("Abdomen", limb(thslot, [w - A((0, 0, 0.08)), lerp(w, abc, 0.38)], [0.13, 0.20], n=6, box=0) + blob(thslot, w + A((0, 0.10, 0.08)), 0.17, seg=(4, 6), box=0))
    # the abdomen: rings that lap each other
    g = G()
    for i in range(segs):
        u = -0.72 + 1.5 * i / max(1, segs - 1)
        k = max(0.30, (1 - (u * 0.82) ** 2) ** 0.5)
        sl = abslot if not bands or i % 2 == 0 else bands
        g = g + limb(sl, [abc + A((0, -0.03 * i, (u - 0.24) * ab[2])), abc + A((0, -0.03 * i, (u + 0.30) * ab[2]))], [(ab[0] * k * 0.94, ab[1] * k * 0.94), (ab[0] * k * 1.05, ab[1] * k * 1.05)], n=10, sq=0, cap=(0.2, 0.45 if i == segs - 1 else 0.12), tone=1 - 0.05 * (i % 2), box=1.0 if i in (1, 2) else 0.2)
    m.add("Abdomen", g)
    F.update(y=y, th=th, ab=ab, abc=abc, body=b, abend=abc + A((0, -0.10, ab[2] * 1.05)))
    hc = A(hc) if hc is not None else b + A((0, 0.06, -th[2] - head[2] * 0.80))
    m.joint("Head", "Body", b + A((0, 0.04, -th[2] * 0.85)))
    m.add("Head", limb(thslot, [b + A((0, 0.02, -th[2] * 0.70)), hc], [0.20, 0.22], n=6, box=0))
    bughead(m, hc, head)
    legz = legz or (-0.40, 0.0, 0.40)
    names = ("Leg*1", "Leg*2", "Leg*3")[:legs]
    spread = (-1.25, 0.05, 1.55) if legs == 3 else (-0.6, 1.3)
    for i, nm in enumerate(names):
        at = b + A((th[0] * 0.75, -th[1] * 0.30, legz[i] * th[2] / 0.62))
        fz = at[2] + spread[i] * 0.95
        kn = at + A((legx * 0.50, knee, (fz - at[2]) * 0.40))
        B.bug_leg(m, nm, "Body", at, None, kn, A((th[0] * 0.75 + legx * (0.98 if i != 1 else 1.12), 0, fz)), r=legr, slot=legslot, tip=tip, hair=hair, joint2="skin2")
    return m


def bugwings(m, span=2.3, w=0.62, y=0.3, slot="wing", n=2, up=0.42, alpha=0.35, vein="skin2", rake=0.5):
    """clear wings, two a side, veined"""
    F = m.F
    at = F["body"] + A((F["th"][0] * 0.45, F["th"][1] * 0.85, 0.02))
    m.jpair("Wing", "Body", at)
    m.clear[slot] = alpha
    for i in range(n):
        d = unit(A((1, up - 0.32 * i, rake + 0.45 * i)))
        L = span * (1 - 0.28 * i)
        ww = w * (1 - 0.15 * i)
        side = unit(np.cross(d, UP))
        side = side if side[2] > 0 else -side
        o = [(0, 0), (L * 0.25, -ww * 0.18), (L * 0.80, -ww * 0.22), (L, ww * 0.12), (L * 0.88, ww * 0.62), (L * 0.45, ww * 0.78), (L * 0.10, ww * 0.35)]
        g = plate(slot, o, at, d, side, 0.015, 0.02, box=0.8)
        v = limb(vein, [at, at + d * L * 0.8 - side * ww * 0.18, at + d * L * 0.98 + side * ww * 0.06], [0.05, 0.03, 0.012], n=4, sq=0, box=0) + limb(vein, [at, at + d * L * 0.5 + side * ww * 0.25, at + d * L * 0.86 + side * ww * 0.5], [0.035, 0.022, 0.01], n=4, sq=0, box=0)
        m.pair("Wing", g + v)
    return m


def stinger(m, L=0.7, slot="claw", r=0.12):
    e = m.F["abend"]
    m.add("Abdomen", horn(slot, [e - A((0, 0, 0.1)), e + A((0, -0.06, L * 0.5)), e + A((0, -0.25 * L, L))], r, 0.012, n=6, mid=1))


BUG = dict(claw=(38, 26, 24))


@design("ant_worker")
def _(k):
    m = new(k, skin2=(168, 90, 62), **BUG, leaf=(120, 172, 70), stone=(150, 140, 126))
    bug(m, th=(0.42, 0.42, 0.58), ab=(0.58, 0.54, 0.78), head=(0.50, 0.44, 0.50))
    antenna(m, m.F["headc"] + A((0.20, 0.34, -0.28)), 1.0)
    mandibles(m, m.F["headc"] + A((0.20, -0.16, -0.45)), 0.65)
    # it carries: a crumb bigger than its head
    m.add("Head", rock("stone", m.F["headc"] + A((0, 0.02, -1.15)), (0.46, 0.42, 0.42), 4), gear=True)
    m.add("Body", plate("leaf", [(-0.75, -0.1), (0, -0.35), (0.85, -0.05), (0.55, 0.65), (0, 0.95), (-0.6, 0.6)], m.F["body"] + A((0, 0.62, 0.15)), (0.25, 0.1, 1), (0.15, 1, 0), 0.03, 0.03), gear=True)
    return m


@design("ant_soldier")
def _(k):
    m = new(k, skin2=(180, 92, 60), **BUG, bone=(214, 180, 140))
    bug(m, th=(0.55, 0.52, 0.70), ab=(0.62, 0.58, 0.85), head=(0.86, 0.66, 0.78), y=1.35)
    antenna(m, m.F["headc"] + A((0.30, 0.52, -0.45)), 0.85)
    mandibles(m, m.F["headc"] + A((0.42, -0.20, -0.62)), 1.25, 0.20, teeth_=2, wide=0.36)
    for i in range(3):
        p = m.F["body"] + A((0.24, 0.40, -0.35 + 0.35 * i))
        g = spike("claw", p, p + A((0.20, 0.55, 0.12)), 0.11, n=5)
        m.add("Body", g + g.mirror())
    return m


@design("ant_spitter")
def _(k):
    m = new(k, skin2=(206, 128, 66), **BUG, glow=(196, 240, 90))
    bug(m, th=(0.42, 0.42, 0.55), ab=(1.02, 0.98, 1.20), head=(0.50, 0.46, 0.52), bands="glow", segs=5, abc=(0, 2.05, 1.55), y=1.15)
    antenna(m, m.F["headc"] + A((0.20, 0.34, -0.28)), 0.9)
    mandibles(m, m.F["headc"] + A((0.18, -0.16, -0.45)), 0.45)
    c = m.F["headc"]
    m.add("Head", lathe("skin2", [(0, 0.20), (0.35, 0.14), (0.42, 0.19)], n=7, R=rotm("x", -90), at=c + A((0, 0.02, -0.45))) + blob("glow", c + A((0, 0.02, -0.88)), 0.10, seg=(3, 6), box=0))
    return m


@design("winged_ant")
def _(k):
    m = new(k, skin2=(168, 90, 62), wing=(230, 206, 160), **BUG)
    bug(m, th=(0.50, 0.56, 0.72), ab=(0.48, 0.46, 1.05), head=(0.48, 0.44, 0.50), knee=0.45, legx=1.25)
    antenna(m, m.F["headc"] + A((0.20, 0.34, -0.28)), 1.1)
    mandibles(m, m.F["headc"] + A((0.18, -0.16, -0.45)), 0.6)
    return bugwings(m, 2.7, 0.75)


@design("ant_royal_guard")
def _(k):
    m = new(k, skin2=(150, 64, 48), metal=(222, 176, 74), trim=(255, 222, 130), plume=(190, 40, 44), claw=(240, 214, 150))
    bug(m, th=(0.60, 0.58, 0.78), ab=(0.70, 0.64, 1.0), head=(0.84, 0.68, 0.76), y=1.5, legx=1.9, legr=0.105, bands="metal", thslot="metal")
    c = m.F["headc"]
    antenna(m, c + A((0.30, 0.52, -0.40)), 0.95)
    mandibles(m, c + A((0.40, -0.20, -0.60)), 1.35, 0.20, "claw", wide=0.42)
    m.add("Head", blob("metal", c + A((0, 0.16, 0.08)), (0.90, 0.62, 0.72), seg=(5, 9), k=2.5, flat=0.0, box=0.4), gear=True)
    for i in range(6):
        a = math.radians(-40 + 22 * i)
        p = c + A((0, 0.16 + 0.62 * math.cos(a), 0.72 * math.sin(a)))
        m.add("Head", tuft("plume", p, (0, math.cos(a), math.sin(a) + 0.4), 0.85, 0.34, 0.05, up=(1, 0, 0), thick=0.3), gear=True)
    for s in (1, -1):
        m.add("Body", blob("metal", m.F["body"] + A((s * 0.52, 0.30, -0.1)), (0.34, 0.30, 0.55), seg=(4, 8), flat=-0.2, box=0.3, R=euler(z=-s * 24)) + spike("trim", m.F["body"] + A((s * 0.62, 0.45, -0.1)), m.F["body"] + A((s * 1.1, 1.0, 0.0)), 0.13, n=5), gear=True)
    return m


# ── wasps ────────────────────────────────────────────────────────────────────
def wasp(m, sting=0.8, **o):
    a = dict(th=(0.46, 0.50, 0.60), ab=(0.50, 0.48, 1.05), head=(0.50, 0.46, 0.42), knee=0.25, legx=0.95, legr=0.06, bands="accent", segs=6, y=1.3)
    a.update(o)
    a.setdefault("abc", (0, a["y"] - 0.35, a["th"][2] + a["ab"][2] * 0.95))
    bug(m, **a)
    c = m.F["headc"]
    antenna(m, c + A((0.16, 0.34, -0.24)), 0.85, r=0.045, slot="accent")
    mandibles(m, c + A((0.16, -0.26, -0.28)), 0.38, 0.09)
    stinger(m, sting)
    m.add("Body", ruff("hair", m.F["body"] + A((0, 0.05, -0.35)), 0.34, 0.36, (0, 0, -1), 9, 0.34, 0.24, 0.6, seed=3))
    return m


@design("wasp_drone")
def _(k):
    m = new(k, accent=(52, 42, 38), skin2=(255, 226, 140), hair=(255, 236, 170), wing=(230, 240, 250), claw=(48, 36, 32))
    wasp(m, 0.55, ab=(0.48, 0.46, 0.75), head=(0.56, 0.52, 0.48))
    return bugwings(m, 1.7, 0.62)


@design("wasp_lancer")
def _(k):
    m = new(k, accent=(48, 38, 36), skin2=(246, 206, 110), hair=(240, 206, 120), wing=(236, 226, 200), claw=(46, 34, 30), metal=(190, 196, 206))
    wasp(m, 0.3, ab=(0.42, 0.40, 1.35), th=(0.42, 0.46, 0.60))
    e = m.F["abend"]
    m.add("Abdomen", horn("metal", [e - A((0, 0, 0.1)), e + A((0, -0.15, 0.9)), e + A((0, -0.45, 1.9))], 0.17, 0.012, n=6, mid=1))
    for i in range(3):
        p = m.F["body"] + A((0.16, 0.42, -0.25 + 0.28 * i))
        g = spike("accent", p, p + A((0.14, 0.42, 0.25)), 0.09, n=4)
        m.add("Body", g + g.mirror())
    return bugwings(m, 2.1, 0.45, rake=0.9)


@design("wasp_spitter")
def _(k):
    m = new(k, accent=(56, 46, 40), skin2=(226, 240, 150), hair=(226, 236, 150), wing=(220, 244, 200), claw=(48, 40, 30), glow=(190, 250, 90))
    wasp(m, 0.2, ab=(0.80, 0.78, 1.0), abc=(0, 0.95, 1.3), y=1.6)
    e = m.F["abend"]
    m.add("Abdomen", lathe("accent", [(-0.1, 0.34), (0.30, 0.20), (0.40, 0.28)], n=8, R=euler(x=110), at=e) + blob("glow", e + A((0, -0.14, 0.40)), 0.20, seg=(4, 7)))
    return bugwings(m, 1.9, 0.75)


@design("wasp_hornet_guard")
def _(k):
    m = new(k, accent=(50, 42, 40), skin2=(214, 130, 70), hair=(230, 160, 90), wing=(240, 206, 160), metal=(120, 112, 116), trim=(236, 168, 74), claw=(40, 32, 30))
    wasp(m, 0.95, th=(0.66, 0.66, 0.74), ab=(0.64, 0.60, 1.10), head=(0.66, 0.58, 0.52), y=1.5)
    c = m.F["headc"]
    m.add("Head", blob("metal", c + A((0, 0.16, 0.06)), (0.70, 0.56, 0.50), seg=(5, 9), flat=0.0, box=0.4) + spike("trim", c + A((0, 0.5, -0.15)), c + A((0, 1.25, -0.55)), 0.15, n=5), gear=True)
    for s in (1, -1):
        g = blob("metal", m.F["body"] + A((s * 0.62, 0.28, -0.15)), (0.42, 0.36, 0.55), seg=(4, 9), flat=-0.2, R=euler(z=-s * 26), box=0.5)
        for i in range(2):
            p = m.F["body"] + A((s * (0.70 + 0.12 * i), 0.55 - 0.1 * i, -0.35 + 0.42 * i))
            g = g + spike("trim", p, p + A((s * 0.45, 0.55, 0)), 0.11, n=5, box=0)
        m.add("Body", g, gear=True)
    return bugwings(m, 2.3, 0.70)


@design("wasp_matriarch")
def _(k):
    m = new(k, accent=(84, 40, 66), skin2=(255, 224, 130), hair=(255, 244, 210), wing=(255, 200, 226), trim=(255, 214, 110), claw=(90, 40, 60), glow=(255, 120, 180))
    wasp(m, 0.9, th=(0.60, 0.62, 0.72), ab=(0.86, 0.80, 1.75), abc=(0, 0.95, 2.1), y=1.9, segs=7, head=(0.56, 0.54, 0.46))
    c = m.F["headc"]
    for i in range(7):
        a = math.radians(-66 + 22 * i)
        d = A((math.sin(a), math.cos(a), 0.12))
        m.add("Head", spike("trim", c + d * 0.42, c + d * (1.35 if i % 2 == 0 else 1.0), 0.11, n=4))
    m.add("Head", gem("glow", c + A((0, 0.52, -0.38)), 0.22, 0.32, n=6, box=0))
    m.add("Body", ruff("hair", m.F["body"] + A((0, 0.1, -0.3)), 0.50, 0.52, (0, 0.2, -1), 12, 0.62, 0.30, 0.75, rows=2, seed=5))
    return bugwings(m, 3.0, 0.95)


# ── beetles ──────────────────────────────────────────────────────────────────
def beetle_(m, w=1.05, h=0.80, L=1.35, y=1.0, shell="skin", seam="accent", head=(0.52, 0.40, 0.46), pron=(0.88, 0.62, 0.50), legx=1.75, legr=0.10, split=True, k=2.5, knee=0.55):
    """Body (the plate behind the head), Abdomen (the wing cases), Head, LegR1..3"""
    F = m.F
    b = A((0, y, 0))
    m.joint("Body", None, b)
    m.add("Body", blob("skin2", b + A((0, -h * 0.20, L * 0.25)), (w * 0.86, h * 0.45, L * 0.95), seg=(5, 9), k=2.8, box=0.6))
    pc = b + A((0, h * 0.10, -L * 0.48))
    m.add("Body", blob(shell, pc, pron, seg=(5, 11), k=2.6, flat=-0.4, tone=1.08))
    w0 = b + A((0, 0.05, -L * 0.18))
    m.joint("Abdomen", "Body", w0)
    c = b + A((0, h * 0.02, L * 0.42))
    for s in (1, -1):
        g = blob(shell, c, (w, h, L * 0.88), seg=(6, 12), k=k, flat=-0.25)
        f = [i for i, q in enumerate(g.f) if (sum(g.v[j][0] for j in q) / len(q)) * s > 0]
        half = G(g.v, [g.f[i] for i in f], [g.s[i] for i in f], [g.t[i] for i in f], []).turn(euler(z=-s * 3)).move(s * 0.025, 0, 0)
        half.boxes = [(c + A((s * w * 0.46, h * 0.18, 0)), np.eye(3), A((w * 0.90, h * 1.15, L * 1.55)), shell, 1.0, "Block")]
        m.add("Abdomen", half)
    m.add("Abdomen", blob("dark" if not split else seam, c, (w * 0.96, h * 0.965, L * 0.86), seg=(5, 10), k=k, flat=-0.2, box=0))
    F.update(body=b, th=(w * 0.8, h * 0.7, L * 0.5), y=y, sh=c, w=w, h=h, L=L, k=k, pc=pc, pron=pron, abend=c + A((0, 0, L * 0.9)))

    def top(x, z, out=0.0):
        q = max(0.0, 1 - abs(x) ** k - abs(z) ** k) ** (1 / k)
        n = unit(A((x / w * 1.3, q / h, z / L)))
        return c + A((x * w, q * h, z * L * 0.88)) + n * out, n

    F["dome"] = top
    hc = pc + A((0, -h * 0.05, -pron[2] - head[2] * 0.55))
    m.joint("Head", "Body", pc + A((0, 0, -pron[2] * 0.8)))
    bughead(m, hc, head, (0.22, 0.24), 0.78)
    for i, nm in enumerate(("Leg*1", "Leg*2", "Leg*3")):
        at = b + A((w * 0.72, -h * 0.22, (-0.42 + 0.42 * i) * L * 0.9))
        fz = at[2] + (-0.95, 0.05, 1.05)[i]
        kn = at + A((legx * 0.45, knee, (fz - at[2]) * 0.45))
        B.bug_leg(m, nm, "Body", at, None, kn, A((w * 0.72 + legx * 0.92, 0, fz)), r=legr, slot="skin2", tip="claw", joint2="skin2")
    return m


@design("scarab")
def _(k):
    m = new(k, skin=(44, 116, 104), skin2=(34, 66, 62), accent=(255, 214, 110), claw=(24, 44, 42), trim=(250, 206, 96), glow=(255, 226, 130))
    beetle_(m, 0.95, 0.85, 1.15, k=2.3)
    c = m.F["headc"]
    antenna(m, c + A((0.18, 0.28, -0.2)), 0.55, fan=3)
    mandibles(m, c + A((0.18, -0.14, -0.35)), 0.35)
    # it carries the sun
    p = c + A((0, 0.95, -0.25))
    m.add("Head", limb("trim", [c + A((-0.25, 0.25, -0.2)), c + A((-0.55, 0.75, -0.25)), c + A((-0.42, 1.25, -0.25))], [0.08, 0.07, 0.02], n=5) + limb("trim", [c + A((0.25, 0.25, -0.2)), c + A((0.55, 0.75, -0.25)), c + A((0.42, 1.25, -0.25))], [0.08, 0.07, 0.02], n=5) + lathe("glow", [(-0.05, 0.34), (0.05, 0.34)], n=11, R=rotm("x", 90), at=p, box=0.5) + ring("trim", p, 0.37, 0.05, n=11, axis=(0, 0, 1), m=4))
    return m


@design("beetle")
def _(k):
    m = new(k, skin=(74, 82, 112), skin2=(48, 52, 74), accent=(150, 214, 255), claw=(40, 42, 58), horn=(70, 76, 102), metal=(150, 160, 186), glow=(140, 220, 255))
    beetle_(m, 1.10, 0.92, 1.35, k=2.9)
    c = m.F["headc"]
    antenna(m, c + A((0.2, 0.26, -0.2)), 0.6)
    mandibles(m, c + A((0.2, -0.14, -0.35)), 0.45)
    m.add("Head", horn("horn", [c + A((0, 0.28, -0.25)), c + A((0, 0.55, -0.85)), c + A((0, 1.25, -1.15)), c + A((0, 1.75, -1.0))], 0.20, 0.03, n=6, mid=1))
    top = m.F["dome"]
    for z in (-0.45, 0.0, 0.45):
        for s in (1, -1):
            p, n = top(s * 0.45, z, -0.02)
            m.add("Abdomen", lathe("metal", [(-0.05, 0.34), (0.08, 0.30), (0.12, 0.10)], n=6, R=basis(n), at=p, box=0.2))
    return m


@design("bombardier_beetle")
def _(k):
    m = new(k, skin=(178, 86, 40), skin2=(84, 46, 32), accent=(255, 190, 80), claw=(58, 34, 26), metal=(120, 112, 108), glow=(255, 206, 100))
    beetle_(m, 1.12, 1.05, 1.5, head=(0.44, 0.36, 0.42), pron=(0.72, 0.55, 0.45), k=2.2)
    c = m.F["headc"]
    antenna(m, c + A((0.2, 0.26, -0.2)), 0.9)
    mandibles(m, c + A((0.18, -0.12, -0.3)), 0.35)
    # a gun that comes over its back
    s = m.F["sh"]
    P = [s + A((0, 0.55, 1.05)), s + A((0, 1.25, 0.95)), s + A((0, 1.60, 0.20)), s + A((0, 1.55, -0.60))]
    m.add("Abdomen", limb("skin2", P, [0.36, 0.33, 0.28, 0.24], n=8, sq=0, mid=1) + band("metal", P[3], 0.28, 0.28, 0.22, 0.05, n=8, sq=0, R=euler(x=90), box=0.2) + blob("glow", P[3] + A((0, 0, -0.1)), 0.18, seg=(4, 7), box=0.2))
    for z in (-0.3, 0.15, 0.55):
        p = [m.F["dome"](x, z, 0.01)[0] for x in (-0.75, -0.4, 0, 0.4, 0.75)]
        m.add("Abdomen", limb("accent", p, [(0.02, 0.03), (0.09, 0.03), (0.11, 0.03), (0.09, 0.03), (0.02, 0.03)], n=4, sq=0, cap=(0, 0), box=0, ref=(0, 0, 1)))
    return m


@design("rhino_beetle")
def _(k):
    m = new(k, skin=(92, 66, 50), skin2=(56, 42, 36), accent=(220, 168, 106), claw=(48, 36, 30), horn=(206, 160, 100))
    beetle_(m, 1.20, 1.05, 1.35, y=1.15, head=(0.58, 0.44, 0.52), pron=(1.05, 0.86, 0.62), legr=0.14, legx=1.65)
    c, p = m.F["headc"], m.F["pc"]
    antenna(m, c + A((0.22, 0.26, -0.2)), 0.5, fan=3)
    mandibles(m, c + A((0.22, -0.16, -0.35)), 0.4)
    # one horn from the head, forked; one from the shoulders over it
    q = [c + A((0, 0.25, -0.35)), c + A((0, 0.55, -1.15)), c + A((0, 1.45, -1.65)), c + A((0, 2.0, -1.55))]
    g = horn("horn", q, 0.27, 0.10, n=7, mid=1)
    for s in (1, -1):
        g = g + horn("horn", [q[3] - A((0, 0.15, 0)), q[3] + A((s * 0.30, 0.25, 0)), q[3] + A((s * 0.34, 0.60, 0.1))], 0.13, 0.02, n=5)
    m.add("Head", g)
    m.add("Body", horn("horn", [p + A((0, 0.55, -0.30)), p + A((0, 1.05, -0.75)), p + A((0, 1.15, -1.40))], 0.24, 0.03, n=6, mid=1))
    for s in (1, -1):
        m.add("Body", spike("horn", p + A((s * 0.80, 0.35, -0.2)), p + A((s * 1.35, 0.75, -0.55)), 0.16, n=5))
    return m


@design("stag_beetle")
def _(k):
    m = new(k, skin=(112, 60, 40), skin2=(66, 38, 32), accent=(224, 182, 96), claw=(58, 34, 28), trim=(224, 182, 96))
    beetle_(m, 1.0, 0.80, 1.45, head=(0.78, 0.46, 0.52), pron=(1.0, 0.62, 0.45), y=1.1, legx=2.0)
    c = m.F["headc"]
    antenna(m, c + A((0.52, 0.22, -0.25)), 0.6, fan=2)
    at = c + A((0.40, 0.02, -0.42))
    m.jpair("Mand", "Head", at)
    P = [at, at + A((0.55, 0.16, -0.65)), at + A((0.62, 0.30, -1.45)), at + A((0.02, 0.34, -2.05))]
    g = horn("claw", P, 0.21, 0.04, n=6, mid=2, flat=0.75)
    for a, b in ((0.35, 0.42), (0.75, 0.55), (1.0, 0.3)):
        p = lerp(P[1], P[2], a)
        g = g + spike("claw", p, p + A((-b, 0.05, -0.18)), 0.12, n=5, box=0)
    m.pair("Mand", g)
    for z in (-0.35, 0.35):
        for s in (1, -1):
            p, n = m.F["dome"](s * 0.42, z, 0.0)
            m.add("Abdomen", blob("trim", p, (0.17, 0.05, 0.24), seg=(3, 7), R=basis(n), box=0))
    return m


# ── mantises ─────────────────────────────────────────────────────────────────
def mantis(m, blade=1.0, scythe=False, rear=0.0, th=(0.30, 0.34, 0.60), neck=(0, 2.45, -0.62), ab=(0.46, 0.40, 1.15), y=1.7, head=(0.50, 0.34, 0.36), legx=1.55, legr=0.07, wings=True, armslot="skin", bladeslot="claw", two=False, abup=0.25):
    """a body reared up: Body, Abdomen, Head on a long neck, ArmR/L that strike, LegR1/2"""
    F = m.F
    b = A((0, y, 0))
    n = A(neck)
    m.joint("Body", None, b)
    m.add("Body", limb("skin", [b + A((0, -0.05, 0.75)), b, lerp(b, n, 0.55) + A((0, 0.06, 0.12)), n], [(0.30, 0.28), (0.34, 0.32), (th[0], 0.27), (0.20, 0.20)], n=8, sq=0.05, mid=1))
    w = b + A((0, -0.02, 0.70))
    m.joint("Abdomen", "Body", w)
    e = w + A((0, abup, ab[2] * 2.0))
    m.add("Abdomen", limb("skin2", [w, lerp(w, e, 0.35), lerp(w, e, 0.72), e], [(ab[0] * 0.6, ab[1] * 0.7), (ab[0], ab[1]), (ab[0] * 0.8, ab[1] * 0.8), (0.06, 0.06)], n=9, sq=0, cap=(0.4, 0.1), mid=1))
    if wings:
        for s in (1, -1):  # (the folded wings, a leaf each)
            m.add("Abdomen", plate("skin", [(-0.15, 0), (0.30, -0.05), (0.42, ab[2] * 0.9), (0.16, ab[2] * 2.15), (-0.12, ab[2] * 1.7)], w + A((s * 0.10, ab[1] * 0.95, -0.15)), (s * 1.0, -0.35, 0), unit(A((0, abup * 0.4, 1))), 0.03, 0.05, tone=1.05))
    F.update(body=b, y=y, th=th, neckp=n, abend=e, wst=w)
    m.joint("Head", "Body", n)
    c = n + A((0, 0.20, -0.16))
    g = hull("skin", [c + A(p) for p in ((-head[0], head[1] * 0.55, 0), (head[0], head[1] * 0.55, 0), (0, head[1] * 0.75, 0.10), (0, head[1] * 0.70, -0.14), (-head[0] * 0.55, head[1] * 0.75, 0.0), (head[0] * 0.55, head[1] * 0.75, 0.0), (0, -head[1] * 1.15, -0.30), (-0.12, -head[1] * 1.05, -0.14), (0.12, -head[1] * 1.05, -0.14), (0, 0, 0.24), (0.18, 0, -0.26), (-0.18, 0, -0.26))])
    g = g + eyes(c + A((head[0] * 0.78, head[1] * 0.42, -0.08)), 0.34, 0.42, -16, out=0.8)
    m.add("Head", g)
    F.update(headc=c, headr=0.45, crown=c + A((0, head[1], 0)))
    antenna(m, c + A((0.14, head[1] * 0.7, -0.08)), 0.95, r=0.035)
    mandibles(m, c + A((0.09, -head[1] * 0.95, -0.22)), 0.26, 0.05, teeth_=0)
    # the arms: out and up, then a toothed blade that folds back

    def arm(nm, s0, q):
        m.jpair(nm, "Body", s0)
        el = s0 + A((0.42, 0.48, -0.50)) * q
        wr = el + A((0.10, 0.30, -0.95)) * q
        tp = wr + A((-0.05, -1.55, -0.35)) * q * blade
        g = limb(armslot, [s0, el], [0.12 * q, 0.13 * q], n=6) + limb(armslot, [el, lerp(el, wr, 0.5), wr], [(0.12 * q, 0.15 * q), (0.17 * q, 0.22 * q), (0.09 * q, 0.10 * q)], n=6, sq=0)
        if scythe:
            R = [wr, wr + A((0.05, 0.25, -0.65)) * q * blade, wr + A((0.02, -0.45, -1.55)) * q * blade, wr + A((-0.05, -1.65, -1.75)) * q * blade]
            g = g + horn(bladeslot, R, 0.20 * q, 0.02, n=5, mid=2, flat=0.42)
        else:
            d = tp - wr
            g = g + plate(bladeslot, [(-0.10 * q, 0.05), (0.17 * q, 0.02), (0.24 * q, 0.55 * np.linalg.norm(d)), (0.05 * q, np.linalg.norm(d)), (-0.05 * q, 0.55 * np.linalg.norm(d))], wr, unit(A((0, 0.25, 1.0))) if d[1] else (0, 0, 1), unit(d), 0.045 * q, 0.05 * q, box=0.7)
        g = g + teeth(armslot, [el + A((0, -0.18, -0.10)) * q, wr + A((0, -0.12, 0.12)) * q], (0, -1, -0.1), 0.20 * q, 0.06 * q, 5)
        m.pair(nm, g)

    s0 = lerp(b, n, 0.62) + A((0.24, 0.0, -0.05))
    arm("Arm", s0, 1.0)
    if two:
        arm("Arm*2", lerp(b, n, 0.20) + A((0.26, -0.05, -0.10)), 0.72)
    for i, nm in enumerate(("Leg*1", "Leg*2")):
        at = b + A((0.24, -0.12, 0.12 + 0.55 * i))
        fz = at[2] + (-0.95, 1.35)[i]
        kn = at + A((legx * 0.50, 0.75, (fz - at[2]) * 0.42))
        B.bug_leg(m, nm, "Body", at, None, kn, A((0.24 + legx, 0, fz)), r=legr, slot="skin", tip="claw", joint2="skin2")
    return m


@design("blade_mantis")
def _(k):
    return mantis(new(k, skin2=(160, 206, 104), claw=(222, 240, 170)), 1.0)


@design("ghost_mantis")
def _(k):
    m = new(k, skin2=(178, 200, 214), claw=(200, 240, 255), leaf=(196, 212, 224), glow=(120, 220, 255))
    mantis(m, 1.15, th=(0.26, 0.3, 0.6), ab=(0.62, 0.30, 1.05), legr=0.055, abup=0.75)
    # dead leaves for a disguise: ragged flaps on neck, arms, legs, a twisted crown
    b, n = m.F["body"], m.F["neckp"]
    for s in (1, -1):
        m.add("Body", plate("leaf", [(0, -0.6), (0.62, -0.42), (0.40, -0.05), (0.75, 0.25), (0.30, 0.42), (0, 0.62)], lerp(b, n, 0.6) + A((s * 0.1, 0.05, 0.05)), (s, 0.1, 0.25), unit(n - b), 0.02, 0.03))
        m.add("Abdomen", plate("leaf", [(0, 0), (0.85, 0.35), (0.55, 0.75), (0.95, 1.25), (0.35, 1.55), (0, 2.1)], m.F["wst"] + A((s * 0.15, 0.15, 0.1)), (s, 0.05, 0), unit(A((0, 0.30, 1))), 0.02, 0.03))
    c = m.F["headc"]
    m.add("Head", horn("skin2", [c + A((0, 0.22, 0)), c + A((0.12, 0.75, 0.05)), c + A((-0.15, 1.25, 0.1)), c + A((0.05, 1.65, 0.25))], 0.20, 0.03, n=5, flat=0.5))
    return m


@design("reaper_mantis")
def _(k):
    m = new(k, skin=(74, 84, 62), skin2=(52, 58, 48), claw=(220, 72, 58), accent=(190, 52, 44), cloth=(62, 54, 60), cloth2=(96, 40, 42), dark=(24, 22, 26))
    mantis(m, 1.05, True, th=(0.36, 0.4, 0.7), y=1.85, neck=(0, 2.75, -0.68), two=True, legr=0.09, ab=(0.50, 0.42, 1.2))
    c = m.F["headc"]
    m.F.update(headc=c, headr=0.52)
    import mk_wear as W
    m.F["armJ"] = "Arm"
    W.hood(m, "cloth", "cloth2", 1.15, 0.5)
    b, n = m.F["body"], m.F["neckp"]
    T = [n + A((x * 0.55, -0.15, 0.22 + 0.1 * (1 - abs(x)))) for x in (-1, -0.4, 0.4, 1)]
    m.joint("Cape", "Body", n + A((0, -0.1, 0.3)))
    m.add("Cape", cloth("cloth", T, 1.9, 0.75, 0.45, out=(0, 0, 1), rows=3), gear=True)
    return m


@design("orchid_mantis")
def _(k):
    m = new(k, skin=(246, 204, 226), skin2=(255, 236, 246), claw=(236, 120, 170), accent=(236, 120, 170), leaf=(255, 214, 232), glow=(150, 220, 140))
    mantis(m, 0.75, ab=(0.40, 0.42, 0.75), abup=0.95, wings=False, y=1.55, neck=(0, 2.15, -0.5))
    w = m.F["wst"]
    for i in range(6):  # (a flower for a body)
        a = math.radians(-150 + 60 * i)
        d = A((math.sin(a), 0.35 + 0.65 * max(0, math.cos(a)), 0.75))
        m.add("Abdomen", tuft("leaf" if i % 2 else "skin", w + A((0, 0.1, 0.25)), d, 1.55, 0.95, 0.05, up=(0, 0.3, -1), thick=0.12))
    for j, z in (("Leg*1", 0.12), ("Leg*2", 0.67)):
        at = m.F["body"] + A((0.24 + 0.6, 0.35, z + (-0.3 if j.endswith("1") else 0.45)))
        m.pair(j, plate("leaf", [(-0.35, -0.2), (0, -0.42), (0.40, -0.15), (0.30, 0.35), (-0.15, 0.42)], at, (0.6, 0.75, 0), (0, 0.1, 1), 0.02, 0.03, box=0.3))
    c = m.F["headc"]
    m.add("Head", spike("accent", c + A((0, 0.22, 0)), c + A((0, 0.75, 0.1)), 0.14, n=5))
    return m


# ── spiders ──────────────────────────────────────────────────────────────────
def crystals_on(m, slot, n=5, L=0.9, w=0.25, seed=1):
    for i in range(n):
        p = m.F["onab"](i * 2.4, 0.35 + 0.16 * (i % 3))
        m.add("Abdomen", crystals(slot, p - unit(p - m.F["ab"]) * 0.1, unit(p - m.F["ab"]) + A((0, 0.5, 0)), 3, L * (1 - 0.1 * (i % 3)), w, 0.5, seed + i, k=5))


@design("spiderling")
def _(k):
    m = new(k, skin=(66, 58, 68), skin2=(110, 70, 66), hair=(120, 106, 108), claw=(44, 36, 40), accent=(210, 60, 50))
    return spider_body(m, ab=(1.15, 1.10, 1.15), abz=1.05, aby=1.75, head=(0.72, 0.58, 0.78), legs=0.72, r=0.10, eyes_=4, fang=0.6, mark=None, knee=0.75)


@design("weaver_spider")
def _(k):
    m = new(k, skin=(96, 82, 68), skin2=(150, 128, 104), hair=(190, 174, 150), claw=(60, 50, 42), accent=(236, 226, 206), silk=(240, 238, 230))
    spider_body(m, ab=(1.25, 1.12, 1.65), abz=1.65, aby=2.35, head=(0.66, 0.48, 0.90), legs=1.25, r=0.095, hair=None, mark="stripes", knee=1.35)
    # bundles of silk carried under it and a spool on its back
    for x, y, z, r in ((0.55, 0.75, 1.0, 0.36), (-0.5, 0.70, 1.6, 0.42), (0.1, 0.55, 2.2, 0.34)):
        m.add("Abdomen", blob("silk", (x, y, z), (r, r * 1.25, r), seg=(5, 7)) + limb("silk", [(x, y + r, z), (x * 0.6, 1.5, z)], 0.025, n=3, box=0))
    p = m.F["onab"](1.57, 0.55)
    m.add("Abdomen", limb("silk", [p + A((-0.75, 0.3, 0)), p + A((0.75, 0.3, 0))], 0.36, n=9, sq=0) + limb("claw", [p + A((-1.0, 0.3, 0)), p + A((1.0, 0.3, 0))], 0.08, n=5, box=0))
    return m


@design("phase_spider")
def _(k):
    m = new(k, skin=(74, 62, 128), skin2=(120, 100, 200), claw=(200, 180, 255), accent=(170, 140, 255), glow=(180, 150, 255), ice=(150, 124, 240))
    spider_body(m, ab=(0.92, 0.85, 1.45), abz=1.45, head=(0.62, 0.48, 0.95), legs=1.15, r=0.09, hair=None, mark=None, knee=1.25)
    crystals_on(m, "ice", 6, 1.15, 0.26, 3)
    for i in range(3):  # (rings of itself that lag behind)
        m.add("Abdomen", ring("glow", m.F["ab"] + A((0, 0.05, -0.55 + 0.6 * i)), 1.12 - 0.12 * abs(i - 1), 0.03, n=14, axis=(0, 0.2, 1), m=4))
    return m


@design("silkline_spider")
def _(k):
    m = new(k, skin=(206, 200, 184), skin2=(168, 176, 190), hair=(236, 232, 220), claw=(90, 110, 130), accent=(130, 176, 214), silk=(244, 246, 250))
    spider_body(m, ab=(0.86, 0.80, 2.05), abz=1.9, aby=1.70, head=(0.60, 0.46, 0.92), legs=0.92, r=0.085, mark=None, knee=0.95, hair=None)
    e = m.F["ab"] + A((0, -0.45, 1.95))
    m.add("Abdomen", lathe("silk", [(-0.2, 0.30), (0.25, 0.22), (0.5, 0.10)], n=7, R=euler(x=100), at=e))
    for i in range(4):
        u = -0.7 + 0.45 * i
        m.add("Abdomen", ring("accent", m.F["ab"] + rotm("x", 14) @ A((0, 0, 2.05 * u)), 0.86 * (1 - u * u) ** 0.5 + 0.02, 0.05, n=10, axis=rotm("x", 14) @ A((0, 0, 1)), w=0.08, m=4))
    for s in (1, -1):  # (a line held between its front legs)
        m.add("Body", limb("silk", [(s * 0.2, 1.3, -1.5), (s * 0.9, 1.15, -2.2)], 0.02, n=3, box=0))
    return m


@design("trapdoor_spider")
def _(k):
    m = new(k, skin=(132, 104, 78), skin2=(170, 134, 96), hair=(104, 80, 58), claw=(70, 52, 40), accent=(206, 158, 92), wood=(112, 84, 58), moss=(110, 136, 72), stone=(136, 122, 100))
    spider_body(m, ab=(0.95, 0.88, 1.10), abz=1.25, aby=1.55, head=(0.98, 0.62, 1.15), legs=0.80, r=0.15, mark=None, knee=0.70, fang=1.35, hair=None)
    # its door, worn on its back: a lid of earth and grass
    c = m.F["ab"] + A((0, 0.80, 0.0))
    m.add("Abdomen", lathe("stone", [(-0.12, 1.35), (0.05, 1.45), (0.16, 1.30)], n=12, at=c, R=euler(x=10)) + blob("moss", c + A((0, 0.12, 0)), (1.22, 0.20, 1.22), seg=(4, 10), jag=0.12, seed=4, box=0.4))
    for i in range(8):
        a = i * 2.4
        q = c + A((math.cos(a) * 0.75, 0.22, math.sin(a) * 0.75))
        m.add("Abdomen", tuft("moss", q, (math.cos(a) * 0.4, 1, math.sin(a) * 0.4), 0.55, 0.16, 0.1))
    return m


@design("ember_widow")
def _(k):
    m = new(k, skin=(52, 42, 44), skin2=(84, 54, 50), claw=(255, 150, 70), accent=(255, 120, 44), glow=(255, 130, 50))
    spider_body(m, ab=(1.35, 1.32, 1.42), abz=1.45, aby=2.15, head=(0.58, 0.46, 0.78), legs=1.12, r=0.08, hair=None, mark=None, knee=1.25)
    a = m.F["ab"]
    for s in (1, -1):  # (the hourglass, lit from inside, on top and beneath)
        m.add("Abdomen", hull("glow", [a + rotm("x", 14) @ A(p) for p in ((-0.12, 1.31, s * 0.02), (0.12, 1.31, s * 0.02), (-0.46, 1.24, s * 0.62), (0.46, 1.24, s * 0.62), (0, 1.40, s * 0.45))], box=0.3))
    m.add("Abdomen", X.fire(m.F["ab"] + A((0, 0.3, 1.25)), 0.9, 0.3, 3, lean=(0, 0, 0.9)))
    return m


@design("cave_huntsman")
def _(k):
    m = new(k, skin=(166, 144, 112), skin2=(120, 98, 74), hair=(200, 180, 148), claw=(70, 56, 44), accent=(96, 72, 54))
    spider_body(m, ab=(0.86, 0.62, 1.15), abz=1.15, aby=1.50, head=(0.92, 0.50, 1.10), legs=1.45, r=0.13, mark=None, knee=0.62, spread=1.12, fang=1.1)
    for i in range(3):
        m.add("Abdomen", limb("accent", [m.F["onab"](1.57 + s, 0.62)[...] * 1.0 for s in (-0.9, 0, 0.9)] if i == 0 else [m.F["ab"] + rotm("x", 14) @ A((x, 0.60 * (1 - (0.2 + 0.3 * i) ** 2) ** 0.5 + 0.02, 0.3 * i + abs(x) * 0.4)) for x in (-0.5, 0, 0.5)], [(0.04, 0.03), (0.08, 0.04), (0.04, 0.03)], n=4, box=0))
    return m


@design("mantle_weaver")
def _(k):
    m = new(k, skin=(146, 86, 62), skin2=(196, 128, 84), hair=(224, 170, 100), claw=(80, 48, 38), accent=(214, 164, 92), cloth=(196, 88, 56), trim=(240, 196, 110), glow=(255, 190, 90))
    spider_body(m, ab=(1.0, 0.95, 1.35), head=(0.66, 0.50, 0.92), legs=1.28, r=0.10, hair=None, mark=None, knee=1.45, aby=2.2)
    # a mantle of woven cloth over the abdomen
    a = m.F["ab"]
    for s in (1, -1):
        T = [a + A((s * 0.10, 1.0, -1.0)), a + A((s * 0.12, 1.12, -0.2)), a + A((s * 0.12, 1.10, 0.6)), a + A((s * 0.10, 0.9, 1.3))]
        m.add("Abdomen", cloth("cloth", T, 1.75, 0.78, 0.2, out=(s, 0, 0), trim="trim", trim_h=0.18, rows=3, seed=3 + s), gear=True)
    for z in (-0.6, 0.15, 0.9):
        m.add("Abdomen", gem("glow", a + A((0, 1.22 - 0.15 * abs(z), z)), 0.26, 0.55, n=5), gear=True)
    return m


@design("prism_mother")
def _(k):
    m = new(k, skin=(70, 54, 106), skin2=(110, 92, 170), claw=(150, 240, 224), accent=(130, 226, 200), ice=(134, 230, 204), rune=(240, 200, 255), glow=(240, 200, 255))
    spider_body(m, ab=(1.45, 1.35, 1.95), abz=1.95, aby=2.75, head=(0.88, 0.64, 1.10), legs=1.30, r=0.14, hair=None, mark=None, knee=1.35, y=1.65)
    crystals_on(m, "ice", 9, 1.6, 0.42, 5)
    # a crown of prisms, eggs of light under her
    c = m.F["front"]
    for i in range(5):
        a = math.radians(-60 + 30 * i)
        m.add("Body", gem("rune" if i % 2 else "ice", c + A((math.sin(a) * 0.6, 0.55 + math.cos(a) * 0.45, 0.35)), 0.24, 1.15 - 0.12 * abs(i - 2), n=5, R=rotm("z", -math.degrees(a) * 0.6)))
    for i in range(5):
        m.add("Abdomen", blob("glow", m.F["ab"] + A((0.55 * math.cos(i * 1.26), -1.35 - 0.1 * (i % 2), 0.55 * math.sin(i * 1.26))), 0.25, seg=(4, 7), box=0.2))
    return m


# ── scorpions ────────────────────────────────────────────────────────────────
def scorpion(m, w=0.85, claw=1.0, segs=5, tails=1, r=0.26, ridge_=False, y=1.0, legx=1.75, legr=0.095, sting=1.0, L=1.0, high=1.0, plate_="skin"):
    """Body, Abdomen (its rings), ArmR/L (pincers with their own jaw shape), Tail..Tail5, LegR1..4"""
    F = m.F
    b = A((0, y, -0.65))
    m.joint("Body", None, b)
    m.add("Body", blob("skin", b, (w * 1.02, 0.46, 0.82), seg=(6, 10), k=2.8, flat=-0.6) + blob("skin", b + A((0, 0.16, -0.22)), (w * 0.72, 0.42, 0.55), seg=(5, 9), k=2.6, tone=1.06, box=0))
    m.add("Body", eyes(b + A((0.18, 0.42, -0.60)), 0.20, 0.17, 10) + eyes(b + A((0.46, 0.28, -0.58)), 0.12, 0.10, 10, socket=None))
    ab0 = b + A((0, 0, 0.70))
    m.joint("Abdomen", "Body", ab0)
    for i in range(4):
        k = 1 - 0.10 * abs(i - 0.8)
        z = ab0[2] + 0.10 + 0.42 * L * i
        m.add("Abdomen", limb(plate_ if i % 2 == 0 else "skin2", [(0, y + 0.02, z - 0.20), (0, y + 0.02, z + 0.26)], [(w * k * 0.94, 0.40), (w * k * 1.04, 0.47)], n=10, sq=0.15, cap=(0, 0.1), box=0.9 if i in (0, 2) else 0.3))
        if ridge_:
            for s in (1, -1):
                m.add("Abdomen", spike("claw", (s * w * k * 0.55, y + 0.42, z), (s * w * k * 0.80, y + 0.85, z + 0.25), 0.11, n=4, box=0.2))
    p0 = A((0, y + 0.10, ab0[2] + 0.10 + 1.45 * L))
    turns = {3: (12, 62, 118), 5: (6, 40, 76, 112, 146)}[segs]
    ln = 0.86 * high if segs == 3 else 0.78 * high

    def tail_(x0, ry, pre=""):
        p = p0 + A((x0, 0, 0))
        par = "Abdomen"
        for i, a in enumerate(turns):
            nm = pre + ("Tail" if i == 0 else "Tail%d" % (i + 1))
            if not pre:
                m.joint(nm, par, p)
            t = math.radians(a)
            d = rotm("y", ry) @ A((0, math.sin(t), math.cos(t)))
            q = p + d * ln
            k = 1 - 0.07 * i
            J = nm if not pre else nm[len(pre):]
            m.add(J, limb("skin" if i % 2 == 0 else "skin2", [p, lerp(p, q, 0.55), q], [r * 0.80 * k, r * 1.12 * k, r * 0.82 * k], n=7, sq=0.2, cap=(0.4, 0.4)))
            if ridge_ and i:
                m.add(J, spike("claw", lerp(p, q, 0.6) + (d @ A((0, 0, 1)) * 0 + unit(np.cross(A((1, 0, 0)), d))) * r * 0.8 * -1, lerp(p, q, 0.6) - unit(np.cross(A((1, 0, 0)), d)) * r * 2.0, 0.09, n=4, box=0))
            p, par = q, nm
        t = math.radians(turns[-1] + 24)
        d = rotm("y", ry) @ A((0, math.sin(t), math.cos(t)))
        J = "Tail%d" % segs
        c = p + d * r * 0.9 * sting
        m.add(J, blob("accent", c, (r * 1.15 * sting, r * 1.05 * sting, r * 1.35 * sting), seg=(5, 8)))
        n_ = rotm("y", ry) @ A((0, -0.75, -0.85))
        m.add(J, horn("claw", [c + d * r * 0.6, c + d * r * 1.6 * sting + A((0, 0.05, 0)), c + d * r * 2.0 * sting + unit(n_) * r * 1.5 * sting], r * 0.55 * sting, 0.012, n=6, mid=1))

    if tails == 1:
        tail_(0, 0)
    else:
        tail_(0.30, 14)
        tail_(-0.30, -14, "~")
    # pincers
    s0 = b + A((w * 0.72, 0.0, -0.55))
    m.jpair("Arm", "Body", s0)
    e = s0 + A((0.62, 0.22, -0.35))
    h = e + A((0.05, 0.02, -0.80))
    q = claw
    g = limb("skin", [s0, lerp(s0, e, 0.5) + A((0, 0.1, 0)), e], [0.15, 0.17, 0.17], n=6) + limb("skin", [e, h], [0.17, 0.16], n=6)
    pc = h + A((0.02, 0.02, -0.42 * q))
    g = g + blob("skin", pc, (0.38 * q, 0.34 * q, 0.52 * q), seg=(5, 9), k=2.5, tone=1.05)
    f1 = [pc + A((0.18 * q, 0, -0.36 * q)), pc + A((0.40 * q, 0.02, -0.80 * q)), pc + A((0.26 * q, 0.0, -1.32 * q)), pc + A((0.02, -0.02, -1.55 * q))]
    f2 = [pc + A((-0.20 * q, -0.02, -0.34 * q)), pc + A((-0.36 * q, 0, -0.72 * q)), pc + A((-0.20 * q, 0, -1.12 * q)), pc + A((0.0, -0.02, -1.34 * q))]
    g = g + horn("claw" if False else "skin", f1, 0.20 * q, 0.03, n=6, mid=1, tone=0.95) + horn("skin2", f2, 0.15 * q, 0.03, n=6, mid=1)
    g = g + teeth("claw", [f1[1] - A((0.1 * q, 0, 0)), f1[2] - A((0.08 * q, 0, 0))], (-1, 0, 0), 0.12 * q, 0.05 * q, 3)
    m.pair("Arm", g)
    for i, nm in enumerate(("Leg*1", "Leg*2", "Leg*3", "Leg*4")):
        at = b + A((w * 0.85, -0.12, -0.25 + 0.42 * i))
        fz = at[2] + (-0.95, -0.25, 0.55, 1.35)[i]
        kn = at + A((legx * 0.46, 0.62, (fz - at[2]) * 0.45))
        B.bug_leg(m, nm, "Body", at, None, kn, A((w * 0.85 + legx * (0.9 if i in (0, 3) else 1.0), 0, fz)), r=legr, slot="skin", tip="claw", joint2="skin2")
    F.update(body=b, y=y)
    return m


@design("scorpling")
def _(k):
    m = new(k, skin=(178, 134, 78), skin2=(216, 176, 116), claw=(74, 48, 40), accent=(226, 120, 70))
    return scorpion(m, 0.72, 0.62, 3, sting=1.25, L=0.72, legx=1.3, legr=0.08)


@design("sand_scorpion")
def _(k):
    m = new(k, skin=(186, 142, 84), skin2=(142, 100, 62), claw=(70, 46, 38), accent=(212, 96, 54))
    return scorpion(m, 0.92, 1.25, 5, ridge_=True)


@design("emperor_scorpion")
def _(k):
    m = new(k, skin=(82, 70, 112), skin2=(56, 48, 82), claw=(196, 160, 255), accent=(160, 110, 240), glow=(180, 130, 255), trim=(214, 180, 255))
    scorpion(m, 1.05, 1.65, 5, 2, r=0.25, y=1.15, legr=0.12, legx=1.9)
    b = m.F["body"]
    for i in range(5):
        a = math.radians(-60 + 30 * i)
        m.add("Body", spike("claw", b + A((math.sin(a) * 0.5, 0.40, -0.05)), b + A((math.sin(a) * 0.95, 0.75 + 0.5 * math.cos(a), 0.15)), 0.14, n=5))
    for i in range(3):
        m.add("Abdomen", gem("glow", (0, 1.62, 0.25 + 0.45 * i), 0.24, 0.42, n=6, box=0.1))
    return m


@design("dune_stalker")
def _(k):
    m = new(k, skin=(222, 194, 136), skin2=(176, 134, 86), claw=(120, 76, 50), accent=(196, 96, 62), cloth=(206, 172, 116))
    scorpion(m, 0.70, 0.85, 5, 1, r=0.22, y=1.35, legx=2.3, legr=0.075, high=1.25, L=1.15, sting=1.4)
    b = m.F["body"]
    for i in range(4):  # (blades of shell that lie like the ripples of a dune)
        z = 0.15 + 0.44 * i
        m.add("Abdomen", plate("skin", [(-0.85, 0), (0.85, 0), (0.45, 0.62), (0, 0.85), (-0.45, 0.62)], (0, 1.65, z), (1, 0, 0), unit(A((0, 0.75, 0.85))), 0.05, 0.06, box=0.4))
    return m


# ── centipedes and worms ─────────────────────────────────────────────────────
def centipede(m, n=6, w=0.66, h=0.44, L=0.84, y=0.62, legs=1, legL=0.62, taper=0.05, head=(0.60, 0.42, 0.56), plate_="skin", under="skin2", first="Body", gap=0.0, legslot="accent", seg_=None, mand=1.0, ant=1.0):
    """Head and Seg1..n on the ground, each with its pair of legs"""
    F = m.F
    kk = m.kind
    m.joint("Seg1", None, (0, y, 0.70))
    m.joint("Head", None, (0, y + 0.04, -0.62))
    # (the first ring belongs to the root: it is the second's front)
    F["segs"] = []

    def ringg(J, z, k, i):
        c = A((0, y, z))
        if seg_:
            seg_(J, c, k, i)
        else:
            m.add(J, limb(under, [c - A((0, h * 0.18, L * 0.46)), c + A((0, -h * 0.18, L * 0.46))], [(w * k * 0.82, h * k * 0.70)] * 2, n=8, sq=0.2, box=0))
            m.add(J, limb(plate_, [c + A((0, h * 0.06, -L * 0.50)), c + A((0, h * 0.10, L * 0.10)), c + A((0, h * 0.12, L * 0.56))], [(w * k * 0.86, h * k * 0.82), (w * k, h * k), (w * k * 1.06, h * k * 0.98)], n=10, sq=0.2, cap=(0, 0.05), tone=1.0 if i % 2 else 0.92))
        for s in (1, -1):
            for q in range(legs):
                a = c + A((s * w * k * 0.80, -h * 0.25, (q - (legs - 1) / 2) * L * 0.5))
                e = a + A((s * legL * 0.75, legL * 0.42, -0.08))
                f = A((e[0] + s * legL * 0.35, 0.0, e[2] - 0.10))
                m.add(J, limb(legslot, [a, e, f], [0.085, 0.075, 0.02], n=5, sq=0, box=0.15))
        F["segs"].append((J, c, k))

    ringg("Head", 0.0 - 0.18, 0.96, 0) if False else None
    ringg("Seg1", 0.70 - L * 0.55, 0.98, 1)
    for i in range(n):
        J = "Seg%d" % (i + 1)
        z = 0.70 + L * (i + 0.5)
        if i:
            m.joint(J, "Seg%d" % i, (0, y, 0.70 + L * i))
        ringg(J, z, 1.0 - taper * max(0, i - n * 0.35), i)
    e = A((0, y, 0.70 + L * n))
    J = "Seg%d" % n
    k = 1.0 - taper * n * 0.65
    for s in (1, -1):
        m.add(J, limb(legslot, [e + A((s * w * k * 0.5, 0, 0)), e + A((s * w * 0.9, 0.18, 0.55)), e + A((s * w * 0.7, 0.05, 1.15))], [0.10, 0.08, 0.015], n=5, sq=0, box=0.3))
    c = A((0, y + 0.08, -0.78))
    if head:
        bughead(m, c, head, (0.22, 0.24), 0.80, slot=plate_)
        if ant:
            antenna(m, c + A((0.24, 0.26, -0.30)), 1.25 * ant, slot=legslot)
        mandibles(m, c + A((0.28, -0.16, -0.40)), 0.72 * mand, 0.15)
    F.update(tip=e, tipJ=J, y=y)
    return m


@design("tunnel_centipede")
def _(k):
    m = new(k, skin=(150, 76, 52), skin2=(206, 130, 84), accent=(236, 180, 74), claw=(70, 44, 36), metal=(150, 150, 158))
    centipede(m, 6, legL=0.66)
    c = m.F["headc"]
    for s in (1, -1):  # (spades for hands)
        a = c + A((s * 0.50, -0.10, -0.05))
        m.add("Head", limb("skin", [a, a + A((s * 0.42, 0.10, -0.25))], [0.15, 0.14], n=6) + plate("claw", [(-0.22, 0), (0.22, 0), (0.34, 0.45), (0.12, 0.62), (0, 0.50), (-0.12, 0.62), (-0.30, 0.45)], a + A((s * 0.42, 0.05, -0.22)), (s, 0.1, 0.25), (s * 0.15, -0.25, -1), 0.05, 0.04))
    return m


@design("ironback_centipede")
def _(k):
    m = new(k, skin=(92, 96, 108), skin2=(60, 56, 62), accent=(196, 70, 48), claw=(214, 90, 58), metal=(140, 146, 160), trim=(196, 70, 48))
    centipede(m, 9, w=0.78, h=0.52, legL=0.70, head=(0.72, 0.50, 0.62), mand=1.4, plate_="metal")
    for J, c, k_ in m.F["segs"]:
        g = spike("accent", c + A((0.42, 0.40, 0.1)), c + A((0.80, 1.05, 0.45)), 0.14, n=5)
        m.add(J, g + g.mirror())
        m.add(J, spike("accent", c + A((0, 0.50, 0.1)), c + A((0, 0.95, 0.5)), 0.12, n=5, box=0.2))
    return m


@design("amber_larva")
def _(k):
    m = new(k, skin=(232, 178, 82), skin2=(250, 218, 150), accent=(110, 86, 58), claw=(96, 66, 44), glow=(255, 214, 110))
    F = m.F

    def seg_(J, c, k_, i):  # fat, soft rings, each with a pair of false feet
        m.add(J, blob("skin", c + A((0, 0.12, 0)), (0.76 * k_, 0.70 * k_, 0.56), seg=(6, 10), k=2.2, tone=1.0 if i % 2 else 0.95))
        m.add(J, blob("glow", c + A((0, 0.74 * k_, 0)), (0.18, 0.12, 0.18), seg=(3, 6), box=0.1))
        for s in (1, -1):
            m.add(J, tuft("accent", c + A((s * 0.5, 0.45, 0)), (s * 0.8, 0.9, 0.3), 0.5, 0.06, 0.0, thick=0.5))

    centipede(m, 5, y=0.66, seg_=seg_, legL=0.32, taper=0.09, head=(0.56, 0.50, 0.48), mand=0.7, ant=0.5, legslot="accent")
    return m


@design("sand_wyrm")
def _(k):
    m = new(k, skin=(206, 174, 120), skin2=(236, 210, 164), accent=(160, 114, 82), claw=(150, 100, 70), horn=(120, 84, 62), gum=(170, 62, 60), bone=(240, 226, 190))
    F = m.F
    m.joint("Neck", None, (0, 1.15, -0.40))
    m.joint("Head", "Neck", (0, 3.55, -1.15))
    # the front rises out of the sand; the head is all mouth
    P = [A((0, 1.0, 0.9)), A((0, 1.15, 0.1)), A((0, 2.2, -0.75)), A((0, 3.5, -1.10))]
    for i in range(6):
        u0, u1 = i / 6, (i + 1.15) / 6

        def at(u):
            u = min(1, u) * 3
            j = min(2, int(u))
            a = u - j
            return lerp(P[j], P[j + 1], a) + A((0, 0, 0.18 * math.sin(math.pi * a) * (1 if j == 0 else -0.3)))

        r = 0.98 - 0.04 * i
        m.add("Neck", limb("skin" if i % 2 == 0 else "skin2", [at(u0), at(u1)], [(r * 0.96, r * 0.96), (r * 1.05, r * 1.05)], n=10, sq=0, cap=(0, 0.06), box=0.8))
    for i in range(7):
        J = "Seg%d" % (i + 1)
        z = 1.0 + 1.4 * i
        m.joint(J, None if i == 0 else "Seg%d" % i, (0, 0.9, z))
        k_ = 1.02 - 0.10 * i
        for q in range(2):
            zz = z + 0.70 * q
            kk = k_ - 0.05 * q
            m.add(J, limb("skin" if q == 0 else "skin2", [(0, 0.95 * kk, zz), (0, 0.95 * kk, zz + 0.78)], [(kk * 0.98, kk * 0.92), (kk * 1.06, kk * 0.98)], n=10, sq=0, cap=(0, 0.1 if i < 6 or q == 0 else 0.9)))
        for s in (1, -1):
            m.add(J, spike("horn", (s * 0.55 * k_, 1.65 * k_, z + 0.6), (s * 0.95 * k_, 2.35 * k_, z + 1.2), 0.20 * k_, n=5))
    c = A((0, 3.75, -1.35))
    d = unit(A((0, 0.35, -1)))
    R = basis(d, x=(1, 0, 0))
    m.add("Head", lathe("skin", [(-0.75, 0.86), (0.0, 1.08), (0.55, 1.12), (0.62, 0.98)], n=12, R=R, at=c, cap=(True, False)))
    m.add("Head", lathe("gum", [(0.60, 0.98), (0.10, 0.62), (-0.25, 0.10)], n=12, R=R, at=c, cap=(False, True), box=0.3))
    for ringi, (rr, h_, n) in enumerate(((0.95, 0.55, 12), (0.74, 0.28, 10), (0.52, 0.05, 8))):
        for i in range(n):
            a = 2 * math.pi * (i + 0.5 * ringi) / n
            b = c + R @ A((math.cos(a) * rr, h_, math.sin(a) * rr))
            t = c + R @ A((math.cos(a) * rr * 0.55, h_ + 0.30, math.sin(a) * rr * 0.55))
            m.add("Head", spike("bone", b, t, 0.10 - 0.02 * ringi, n=4, box=0))
    for i in range(4):  # (four plates that open round the mouth)
        a = math.pi / 4 + i * math.pi / 2
        o = R @ A((math.cos(a), 0, math.sin(a)))
        t = R @ A((-math.sin(a), 0, math.cos(a)))
        m.add("Head", plate("skin", [(-0.72, -0.3), (0.72, -0.3), (0.62, 0.55), (0, 1.15), (-0.62, 0.55)], c + o * 1.02 + d * 0.25, t, unit(d + o * 0.55), 0.09, 0.10, box=0.6) + spike("horn", c + o * 1.1 + d * 0.9, c + o * 1.75 + d * 1.9, 0.15, n=5))
    for s in (1, -1):
        for q in range(2):
            m.add("Head", eye(c + R @ A((s * 0.80, 0.0 - 0.35 * q, 0.72)), 0.26, 0.22, 10, d=unit(A((s * 0.8, 0.8, -0.3)))))
    return m


@design("furnace_train")
def _(k):
    m = new(k, skin=(84, 78, 84), skin2=(54, 48, 52), accent=(120, 112, 118), claw=(196, 188, 190), metal=(112, 106, 114), trim=(206, 140, 76), glow=(255, 150, 60), dark=(26, 22, 26))
    F = m.F

    def seg_(J, c, k_, i):
        # a riveted wagon, its firebox door aglow; every third one has a stack
        m.add(J, block("metal", c + A((0, 0.16, 0)), (1.35 * k_, 0.92 * k_, 0.76), 0.12))
        m.add(J, block("trim", c + A((0, 0.62 * k_, 0)), (1.42 * k_, 0.12, 0.80), 0.03, box=0))
        for s in (1, -1):
            m.add(J, block("dark", c + A((s * 0.66 * k_, 0.18, 0)), (0.10, 0.46, 0.44), 0.02, box=0) + block("glow", c + A((s * 0.70 * k_, 0.16, 0)), (0.07, 0.30, 0.30), 0.01, box=0.1))
        if i % 3 == 0:
            m.add(J, lathe("skin2", [(0.55, 0.20), (1.20, 0.17), (1.26, 0.27), (1.45, 0.27)], n=8, at=c) + X.fire(c + A((0, 1.45, 0)), 0.45, 0.17, 2))

    centipede(m, 11, y=0.72, seg_=seg_, legL=0.55, taper=0.035, head=None, legslot="skin2", ant=0)
    # an engine for a head: a boiler, a cow-catcher that bites, one lamp
    c = A((0, 1.0, -0.95))
    m.add("Head", limb("metal", [c + A((0, 0, 0.55)), c + A((0, 0, -0.75))], [0.72, 0.68], n=11, sq=0) + band("trim", c + A((0, 0, -0.55)), 0.70, 0.70, 0.16, 0.05, n=11, sq=0, R=rotm("x", 90), box=0) + lathe("dark", [(0, 0.55), (0.06, 0.50)], n=11, R=rotm("x", -90), at=c + A((0, 0, -0.85)), box=0))
    m.add("Head", lathe("skin2", [(0.45, 0.24), (1.25, 0.20), (1.32, 0.36), (1.62, 0.32)], n=9, at=c + A((0, 0, -0.35))) + X.fire(c + A((0, 1.6, -0.35)), 0.7, 0.24, 3))
    m.add("Head", eyes(c + A((0.26, 0.12, -0.93)), 0.30, 0.20, 18, socket=None) + blob("glow", c + A((0, 0.62, -0.72)), 0.18, seg=(4, 7), box=0.2))
    at = c + A((0.10, -0.50, -0.75))
    m.jpair("Mand", "Head", at)
    g = G()
    for i in range(3):
        g = g + limb("claw", [at + A((0.12 + 0.18 * i, 0.12, 0.05 * i)), at + A((0.10 + 0.22 * i, -0.38, -0.55 + 0.14 * i))], [0.07, 0.03], n=4, box=0.2)
    m.pair("Mand", g + limb("trim", [at + A((0.0, 0.10, 0)), at + A((0.55, 0.12, 0.15))], 0.08, n=5))
    F.update(headc=c, headr=0.7)
    return m


@design("cave_crawler")
def _(k):
    """a pale cricket, all legs and feelers"""
    m = new(k, skin=(214, 202, 176), skin2=(170, 154, 128), claw=(120, 104, 84), eye=(50, 44, 44), glow=(50, 44, 44))
    m.glow = m.glow - {"eye"}
    F = m.F
    b = A((0, 1.05, -0.30))
    m.joint("Body", None, b)
    m.add("Body", blob("skin", b, (0.44, 0.44, 0.52), seg=(6, 9)) + blob("skin", b + A((0, 0.12, -0.15)), (0.40, 0.42, 0.36), seg=(5, 8), tone=1.06, box=0))
    w = b + A((0, 0, 0.40))
    m.joint("Abdomen", "Body", w)
    for i in range(4):
        k_ = (0.42, 0.40, 0.32, 0.20)[i]
        m.add("Abdomen", limb("skin" if i % 2 == 0 else "skin2", [w + A((0, -0.02 * i, 0.26 * i - 0.05)), w + A((0, -0.03 * i, 0.26 * i + 0.28))], [k_ * 0.94, k_ * 1.04], n=9, sq=0, cap=(0.1, 0.3)))
    F.update(body=b, th=(0.4, 0.4, 0.5))
    m.joint("Head", "Body", b + A((0, 0.05, -0.42)))
    bughead(m, b + A((0, 0.05, -0.70)), (0.36, 0.42, 0.32), (0.24, 0.28), 0.7, brow=False)
    c = F["headc"]
    antenna(m, c + A((0.12, 0.32, -0.12)), 2.1, up=1.4, r=0.03)
    mandibles(m, c + A((0.10, -0.32, -0.20)), 0.26, 0.06, teeth_=0)
    B.bug_leg(m, "Leg*1", "Body", b + A((0.30, -0.15, -0.25)), None, b + A((0.80, 0.18, -0.65)), A((1.05, 0, -1.25)), r=0.05, slot="skin2")
    # the great leaping legs
    at = b + A((0.32, 0.0, 0.40))
    kn, ft = A((0.85, 2.35, 1.35)), A((0.95, 0.0, 1.75))
    m.jpair("Leg", None, at)
    m.pair("Leg", limb("skin", [at, lerp(at, kn, 0.35) + A((0.05, 0.05, 0)), kn], [(0.13, 0.16), (0.17, 0.24), (0.06, 0.07)], n=7, sq=0) + limb("skin2", [kn, ft + A((0, 0.05, 0))], [0.07, 0.04], n=5) + limb("skin2", [ft + A((0, 0.05, 0)), ft + A((0.02, 0.0, -0.35))], [0.05, 0.03], n=4) + teeth("claw", [lerp(kn, ft, 0.25) + A((0, 0, 0.05)), lerp(kn, ft, 0.8) + A((0, 0, 0.04))], (0, -0.2, 1), 0.14, 0.035, 5))
    return m
