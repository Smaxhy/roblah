"""bosses made over since the first pack: each takes the place of the one of its name before it"""
from mk_boss import *  # noqa: F401,F403
from mk_boss import A, G, K, W, X, math  # noqa: F401
from mk_fam_boss2 import rose  # noqa: F401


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
    rage(m, "flame", back="fire", L=1.7, n=7, w=0.4)
    shoulders(m, lambda r_: X.fire((0.2 * r_, 0.6 * r_, 0), 1.9 * r_, 0.5 * r_, 4), phase=2)
    return m
