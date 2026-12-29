"""bosses made over since the first pack: each takes the place of the one of its name before it"""
from mk_boss import *  # noqa: F401,F403
from mk_boss import A, G, K, W, X, math  # noqa: F401
from mk_fam_boss2 import rose  # noqa: F401
from mk_fam_boss4 import design as stood
from mk_fam_boss5 import broadcollar


def shed(m, joint, *slots):
    """what is painted in these colours, off this joint"""
    out = []
    for j, g, *rest in m.pieces:
        if j == joint and any(x in slots for x in g.s):
            idx = [i for i, x in enumerate(g.s) if x not in slots]
            if not idx:
                continue
            n = G([g.v[v] for i in idx for v in g.f[i]], [], [], [])
            at = 0
            for i in idx:
                n.f.append(list(range(at, at + len(g.f[i]))))
                at += len(g.f[i])
            n.s, n.t = [g.s[i] for i in idx], [g.t[i] for i in idx]
            n.boxes = [b for b in g.boxes if b[3] not in slots]
            g = n
        out.append((j, g, *rest))
    m.pieces = out


@design("tb_thornmaze")
def _(k):
    m = body(k, bark=(92, 74, 60), rosec=(196, 36, 74), rosec2=(240, 96, 130), leaf=(74, 110, 60), thorn=(236, 210, 190), glow=(255, 150, 180), trim=(230, 190, 120), cloth=(130, 26, 60))
    c, r, J = hr_(m)
    bare(m, J)
    shed(m, J, "leaf", "leaf2")
    # a queen, not a tree: narrow waist, a skirt of briar to the ground, a rose bigger than her head for a crown
    crown_(m, "bark", None, 11, 1.7, 0.45, w=0.15, lean=0.55, style="point")
    onhead(m, rose("rosec", (0, 1.15, 0.25), 2.0, (0, 1, 0.35)))
    for i in range(6):
        a = 60 * i
        onhead(m, tuft("leaf", (sn(a) * 0.9, 0.95, 0.2 - cs(a) * 0.9), (sn(a), 0.15, -cs(a)), 1.7, 0.75, 0.3, thick=0.12))
    for i in range(6):
        a = 60 * i + 30
        onhead(m, rose("rosec" if i % 2 else "rosec2", (sn(a) * 1.0, 0.75, -cs(a) * 1.0), 0.48, (sn(a), 0.5, -cs(a))))
    t = trunk(m)
    lo, hi = box(m, t)
    n = 15
    y0 = lo[1] + (hi[1] - lo[1]) * 0.42
    for i in range(n):
        a = 360 / n * i
        w = (hi[0] - lo[0]) * 0.30
        P = [A((sn(a) * w, y0, -cs(a) * w)), A((sn(a + 8) * (w + 0.75), y0 * 0.62, -cs(a + 8) * (w + 0.75))), A((sn(a + 20) * (w + 1.25), y0 * 0.28, -cs(a + 20) * (w + 1.25))), A((sn(a + 10) * (w + 1.7), 0.12, -cs(a + 10) * (w + 1.7)))]
        g = limb("bark" if i % 2 else "leaf", P, [0.22, 0.20, 0.15, 0.04], n=5, box=0.3)
        for u in range(3):
            q = lerp(P[u], P[u + 1], 0.5)
            g = g + spike("thorn", q, q + A((sn(a + 60 * u - 60) * 0.42, 0.20, -cs(a + 60 * u - 60) * 0.42)), 0.09, n=4, box=0)
        m.add(t, g, gear=True)
        if i % 3 == 0:
            m.add(t, rose("rosec", P[2], 0.46, (sn(a), 0.35, -cs(a))), gear=True)
        elif i % 3 == 1:
            m.add(t, tuft("leaf", P[1], (sn(a), 0.3, -cs(a)), 0.75, 0.42, 0.3, thick=0.12), gear=True)
    mantle(m, "cloth", trim="trim", w=1.25, rag=0.5)
    for s in (1, -1):
        for i in range(4):
            b = A((s * (hi[0] - lo[0]) * (0.24 + 0.08 * i), hi[1] - 0.25 - 0.08 * i, 0.25))
            m.add(t, horn("bark", [b, b + A((s * 0.55, 0.9 - 0.12 * i, 0.35)), b + A((s * 0.35, 1.9 - 0.3 * i, 0.55))], 0.15, 0.02, n=5, mid=1, box=0.2), gear=True)
    onhead(m, rose("glow", (0, 1.35, 0.25), 1.5, (0, 1, 0.1)), phase=2)
    for i in range(8):
        a = 45 * i
        P = [mid(m, t) + A((sn(a) * 0.5, 0.2, 0.4)), mid(m, t) + A((sn(a) * 2.2, 1.6 * cs(a) + 1.0, 0.9)), mid(m, t) + A((sn(a + 15) * 3.3, 2.6 * cs(a) + 1.6, 0.2))]
        m.add(t, limb("glow", P, [0.20, 0.15, 0.03], n=5, mid=2, box=0.3) + spike("thorn", P[1], P[1] + A((0.3, 0.35, 0)), 0.10, n=4, box=0), phase=2, gear=True)
    rage(m, "glow", back=None)
    return m


@design("tb_warcamp")
def _(k):
    m = body(k, metal=(104, 104, 112), metal2=(70, 68, 78), cloth=(156, 36, 36), cloth2=(96, 26, 32), trim=(214, 158, 84), bone=(236, 224, 196), wood=(112, 80, 54), glow=(255, 130, 70), fur=(80, 62, 52), edge=(200, 204, 214))
    drop(m)
    broad(m, 1.15)
    bare(m, "Head")
    # iron from the neck to the knees, a jaw of iron too; a banner that says who is coming; a door for a cleaver
    onhead(m, blob("metal", (0, 0.36, 0.05), (1.08, 0.86, 1.10), seg=(5, 10), k=2.7, flat=-0.15, box=1.0) + limb("metal2", [(0, 1.22, 0.9), (0, 1.35, -0.1), (0, 0.55, -1.12), (0, -0.1, -1.16)], [(0.12, 0.10)] * 4, n=4, mid=1, box=0) + block("metal", (0, -0.62, -0.55), (1.5, 0.55, 1.2), 0.08, box=0.6) + join([spike("metal2", (-0.5 + 0.25 * i, -0.40, -1.12), (-0.5 + 0.25 * i, 0.05, -1.22), 0.11, n=4, box=0) for i in range(5)]))
    horns(m, [(0.9, 0.55, 0.0), (1.75, 0.45, -0.1), (2.35, 1.05, -0.35), (2.45, 1.95, -0.75)], 0.32, "bone", rings=4, until=2)
    c, r, J = hr_(m)
    m.add(J, horn("bone", [c + A(p) * r for p in ((0.9, 0.55, 0.0), (1.75, 0.45, -0.1), (2.35, 1.05, -0.35), (2.45, 1.95, -0.75))], 0.32 * r, 0.02, n=6, mid=1, rings=4, box=0.5) + limb("bone", [c + A((-0.9, 0.55, 0)) * r, c + A((-1.5, 0.48, -0.05)) * r], [0.32 * r, 0.27 * r], n=6, box=0.2) + spike("bone", c + A((-1.45, 0.48, -0.05)) * r, c + A((-1.8, 0.62, -0.12)) * r, 0.24 * r, n=5, box=0), phase=2, gear=True)
    shoulders(m, pauldron("metal", "trim", 3, 1.4, 3, "bone"))
    W.breast(m, "metal", "trim")
    W.tassets(m, "metal", n=5, L=1.0, w=0.66, edge="trim")
    W.collar(m, "fur", n=11, L=0.9, w=0.65, rows=1, spread=0.8, k=1.3)
    g = limb("wood", [(0, -1.2, 0), (0, 0.8, 0)], 0.11, n=6) + plate("metal", [(-0.35, 0.7), (0.55, 0.7), (0.95, 1.6), (0.95, 3.3), (0.35, 3.7), (-0.35, 3.2)], (0, 0, 0), (0, 0, -1), (0, 1, 0), 0.10, 0.07, edge="edge", edge_w=0.12, box=1.6) + join([lathe("dark", [(-0.13, 0.13), (0.13, 0.13)], n=8, R=rotm("z", 90), at=(0, 1.5 + 0.7 * i, 0.12), box=0) for i in range(3)]) + limb("cloth", [(0, 0.55, 0), (0.3, 0.1, 0.35), (0.25, -0.65, 0.55)], [(0.12, 0.03), (0.16, 0.03), (0.04, 0.02)], n=4, sq=0, box=0)
    hold(m, g, 40)
    back(m, X.banner(4.4, 1.6, 2.1, "cloth", "wood", "bone", "bone", "trim").move(0.55, -0.4, 0.2), 0.6, 0.05)
    W.trophies(m, 3)
    rage(m, "flame", back="fire", L=1.7, n=6, w=0.45)
    shoulders(m, lambda r_: X.fire((0.2 * r_, 0.6 * r_, 0), 1.9 * r_, 0.5 * r_, 4), phase=2)
    return m


@stood("mid_ruin")
def _(k):
    m = body(k, trim=(226, 206, 130), fin=(70, 190, 170), fin2=(40, 130, 130), glow=(170, 255, 255), marble=(226, 226, 220), cloth=(60, 110, 140), metal=(150, 176, 180))
    drop(m)
    bare(m, "Head")
    onhead(m, blob("metal", (0, 0.25, 0.05), (1.02, 1.0, 1.06), seg=(5, 10), k=2.6, flat=-0.3, box=0.8) + plate("fin", [(-0.9, 0), (0.9, 0.0), (1.7, 1.3), (0.7, 1.0), (0.6, 1.9), (-0.1, 1.2), (-0.6, 1.5)], (0, 0.9, 0.1), (0, 0, 1), (0, 1, 0), 0.06, 0.05, edge="trim", box=0.5) + both(plate("fin", [(0, 0.35), (1.0, 0.95), (0.8, 0.25), (1.05, -0.35), (0, -0.4)], (0.95, 0.1, 0.1), (0.8, 0, 0.6), (0, 1, 0), 0.04, 0.03, edge="trim", box=0.2)))
    broadcollar(m, ("trim", "fin", "trim"))
    # a broken column in one hand; the colonnade is hers
    hold(m, lathe("marble", [(-1.3, 0.42), (-1.15, 0.42), (-1.1, 0.32), (1.5, 0.30)], n=10, box=1.2) + join([limb("marble", [(sn(45 * i) * 0.31, -1.1, cs(45 * i) * 0.31), (sn(45 * i) * 0.30, 1.4, cs(45 * i) * 0.30)], 0.05, n=4, box=0) for i in range(8)]) + rock("marble", (0, 1.55, 0), (0.32, 0.25, 0.32), 3, 3, 0.2, box=0.2), 40)
    for J in [j for j in m.order if j.startswith("Seg")][1:4]:
        l2, h2 = box(m, J)
        m.add(J, band("trim", (l2 + h2) / 2, (h2[0] - l2[0]) * 0.52, (h2[1] - l2[1]) * 0.52, 0.2, 0.05, n=11, sq=0, R=rotm("x", 90), box=0.1), gear=True)
    lo, hi = box(m, trunk(m))
    # (what's left of the arch she guards, on a slab of its own wall that she carries on her back)
    w, y, z = (hi[0] - lo[0]) * 0.5 - 0.05, hi[1] - 0.55, hi[2] + 0.30
    slab = lambda x, h, d, at: limb("marble", [(-x, at, z), (x, at, z)], [(h, d), (h, d)], n=4, sq=0, box=1.0)
    m.add(trunk(m), slab(w + 0.55, 0.34, 0.50, y) + slab(w + 0.40, 0.44, 0.40, y - 0.70) + limb("trim", [(-w - 0.5, y + 0.02, z + 0.42), (w + 0.5, y + 0.02, z + 0.42)], 0.09, n=4, box=0.1), gear=True)
    for s_, top in ((1, 3.5), (-1, 2.1)):
        m.add(trunk(m), lathe("marble", [(0.1, 0.42), (0.38, 0.42), (0.43, 0.30), (top - 0.35, 0.27), (top - 0.3, 0.42), (top, 0.42)], n=8, at=(s_ * w, y, z), box=1.1), gear=True)
    m.add(trunk(m), limb("marble", [(w, y + 3.4, z), (w * 0.62, y + 4.35, z), (-w * 0.05, y + 4.75, z)], [(0.38, 0.34), (0.38, 0.34), (0.28, 0.24)], n=4, sq=0, box=1.0) + limb("marble", [(-w, y + 2.0, z), (-w * 0.86, y + 2.75, z)], [(0.38, 0.34), (0.24, 0.20)], n=4, sq=0, box=0.6), gear=True)
    erupt(m, trunk(m), ("fin", "glow"), 9, 1.7, 0.42, "tuft", BACK, 4)
    rage(m, "glow", back=None)
    return m


@stood("mid_ridge")
def _(k):
    m = body(k, trim=(230, 236, 250), crag=(96, 98, 116), bolt=(200, 240, 255), glow=(200, 240, 255))
    m.glow |= {"bolt"}
    BW = [(0.10, 0.16), (0.09, 0.15), (0.08, 0.13), 0.02]
    onhead(m, both(limb("bolt", [(0.45, 0.7, 0.1), (0.70, 1.6, 0.35), (0.35, 1.55, 0.6), (0.80, 2.9, 1.0)], BW, n=4, sq=0, box=0.1)) + limb("bolt", [(0, 0.7, 0.1), (0.12, 1.8, 0.35), (-0.12, 1.75, 0.6), (0, 3.2, 1.0)], BW, n=4, sq=0, box=0.1))
    lo, hi = box(m, "Body")
    for i, z in enumerate((-0.35, 0.35)):
        p = A((0, hi[1] + 0.35, z + 0.2))
        ax = unit(A((0.3 * (1 if i else -1), 1, 0.2)))
        r = 1.35 - 0.3 * i
        m.joint("Whirl%d" % (i + 1), "Body", p)
        m.add("Whirl%d" % (i + 1), ring("trim", p, r, 0.07, n=16, axis=ax, box=0.2) + join([gem("bolt", p + basis(ax) @ A((sn(90 * q), 0, cs(90 * q))) * r, 0.13, 0.42, n=4, box=0) for q in range(4)]), gear=True)
    for x, y, z, h, w in ((0, 0.1, 0.55, 2.6, 0.75), (0.75, -0.05, 0.75, 1.7, 0.55), (-0.8, -0.05, 0.6, 1.9, 0.55), (0.1, -0.1, 1.35, 1.5, 0.6)):
        m.add("Body", spike("crag", (x, hi[1] + y - 0.5, z), (x * 1.35, hi[1] + y + h, z + 0.45), w, n=5, box=0.8) + spike("trim", (x * 1.22, hi[1] + y + h * 0.62, z + 0.28), (x * 1.36, hi[1] + y + h + 0.05, z + 0.46), w * 0.42, n=5, box=0), gear=True)
    m.add("Body", both(limb("bolt", [(0.3, lo[1] + 0.8, hi[2] - 0.3), (1.0, lo[1] + 0.9, hi[2] + 1.2), (0.7, lo[1] + 1.1, hi[2] + 1.5), (1.9, lo[1] + 1.3, hi[2] + 3.4)], [(0.16, 0.10), (0.15, 0.09), (0.13, 0.08), 0.02], n=4, sq=0, box=0.5)), gear=True)
    for q, d in skin(m, "WingR", 6, lambda p, d: p[0] * 0.25 + 0.3, 5, 0.7):
        m.pair("Wing", limb("bolt", [q, q + A((0.3, 0.08, 0.3)), q + A((0.2, 0.08, 0.55)), q + A((0.7, 0.04, 1.1))], [0.10, 0.09, 0.07, 0.02], n=4, sq=0, box=0), phase=2, gear=True)
    erupt(m, "Body", "bolt", 8, 1.6, 0.3, "crystal", UPW, 5)
    onhead(m, both(limb("bolt", [(0, 0.8, 0.2), (1.05, 2.0, 0.6), (0.9, 2.2, 0.8), (1.9, 3.5, 1.2)], [0.10, 0.09, 0.07, 0.02], n=4, sq=0, box=0)), phase=2)
    return m
