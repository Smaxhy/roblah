"""the world bosses (wb_*: Hunter/Colossi's ten): what stands up in the street. client/ColossusAnim
turns their joints, so each ends in colossus(), which gives them its names, height and hit box"""
from mk_boss import *  # noqa: F401,F403
from mk_boss import A, G, K, W, X, math, np
from mk_kinds import new
from mk_fam_boss3 import fist, lefthand  # noqa: F401
from mk_fam_boss4 import design, stand, inhand  # noqa: F401
import mk_bodies as BO

# Hunter/Colossi.BODY: form, how tall it stands, how tall it was drawn there
WB = dict(rimeheart=("giant", 7.3, 9.63), winterjarl=("giant", 7.6, 9.20), oldcairn=("giant", 7.0, 9.21), bastion=("golem", 6.2, 8.40), cinderjaw=("golem", 6.4, 8.75), ashmaw=("drake", 6.0, 7.98), stormcrown=("wyvern", 5.6, 11.17), oldmarrow=("wyvern", 5.2, 9.96), hollowcoil=("wyrm", 5.4, 13.25), deepcoil=("serpent", 5.2, 11.37))
ROOT = dict(giant=((2, 2, 1.4), 3.4), golem=((2, 2, 1.4), 3.0), drake=((2.6, 2.2, 4.32), 3.0), wyvern=((2.6, 2.2, 3.68), 3.8), wyrm=((5, 1.6, 5), 0.8), serpent=((4, 2, 4), 1.0))


def rename(m, **n):
    """joints under other names"""
    f = lambda j: n.get(j, j)  # noqa: E731
    m.order = [f(j) for j in m.order]
    m.joints = {f(j): dict(d, parent=f(d["parent"]), part=f(d["part"])) for j, d in m.joints.items()}
    m.pieces = [(f(j), g, r, p, e) for j, g, r, p, e in m.pieces]
    m.points = {q: (f(j), p) for q, (j, p) in m.points.items()}
    for q, x in list(m.F.items()):
        if isinstance(x, str):
            m.F[q] = f(x)
    return m


def colossus(m):
    """ColossusAnim's joints, the height and the hit box Hunter/Colossi gives this one"""
    form, h, base = WB[m.id[3:]]
    stand(m)
    if form in ("giant", "golem"):
        hp = A(m.F["hip"])
        t = trunk(m)
        m.joint("Hips", None, hp)
        m.order.remove("Hips")
        m.order.insert(0, "Hips")
        for j in (t, "LegR", "LegL"):
            m.joints[j]["parent"] = "Hips"
        out = []
        for j, g, r, p, e in m.pieces:
            lo, hi = g.bounds()
            out.append(("Hips" if j == t and (lo[1] + hi[1]) / 2 < hp[1] + 0.25 else j, g, r, p, e))
        m.pieces = out
        if t != "Torso":
            rename(m, **{t: "Torso"})
        if "Jaw" not in m.joints:
            c, r, J = hr_(m)
            m.joint("Jaw", J, c + A((0, -0.45 * r, -0.2 * r)))
    lo, hi = m.bounds(0, 0)
    k = h / (hi[1] - lo[1])
    m.scaled(k)
    m.shift(-float(lo[1]) * k)
    (x, y, z), up = ROOT[form]
    k = h / base
    m.root, m.rootY = (x * k, y * k, z * k), up * k
    return m


def onjaw(m, g, **o):
    c, r, J = hr_(m)
    if "Jaw" not in m.joints:
        m.joint("Jaw", J, c + A((0, -0.45 * r, -0.2 * r)))
    m.add("Jaw", g.scale(r).move(c), gear=True, **o)
    return m


def cut(g, p, n):
    """g in two along a plane: what lies behind it, what lies before it (along n)"""
    p, n = A(p), unit(A(n))
    V = [A(v) for v in g.v]
    D = [float((v - p) @ n) for v in V]
    sides = []
    for sg in (-1, 1):
        nv, at, F_, S_, T_ = [], {}, [], [], []

        def vid(key, q):
            if key not in at:
                at[key] = len(nv)
                nv.append(q)
            return at[key]

        for f, s, t in zip(g.f, g.s, g.t):
            out = []
            for i in range(len(f)):
                a, b = f[i], f[(i + 1) % len(f)]
                da, db = D[a] * sg, D[b] * sg
                if da >= 0:
                    out.append(vid(a, V[a]))
                if da * db < 0:
                    u = da / (da - db)
                    out.append(vid((min(a, b), max(a, b)), V[a] + (V[b] - V[a]) * u))
            if len(set(out)) >= 3:
                F_.append(out)
                S_.append(s)
                T_.append(t)
        bx = [b for b in g.boxes if float((A(b[0]) - p) @ n) * sg >= 0]
        sides.append(G(nv, F_, S_, T_, bx))
    return sides


def part(m, j, new_, p, n, keep=lambda lo, hi: True, parent=None):
    """joint `new_` at p, holding all of j before the plane there"""
    m.joint(new_, parent or j, p)
    n = unit(A(n))
    out = []
    for q, g, r, ph, e in m.pieces:
        if q != j or not keep(*g.bounds()):
            out.append((q, g, r, ph, e))
            continue
        a, b = cut(g, p, n)
        for J, x in ((j, a), (new_, b)):
            if x.f:
                out.append((J, x, r, ph, e))
    m.pieces = out
    for o in m.order:  # (what hung there now hangs from the new one)
        d = m.joints[o]
        if o != new_ and d["parent"] == j and float((A(d["at"]) - A(p)) @ n) > 0:
            d["parent"] = new_
    m.order.remove(new_)
    m.order.insert(m.order.index(j) + 1, new_)
    return m


def lumps(g):
    """a piece's lumps: faces that hang together by their corners"""
    up = list(range(len(g.v)))

    def find(i):
        while up[i] != i:
            i = up[i]
        return i

    at = {}
    for i, p in enumerate(g.v):
        up[find(i)] = find(at.setdefault(tuple(np.round(p, 3)), i))
    for f in g.f:
        for i in f[1:]:
            up[find(i)] = find(f[0])
    L = {}
    for f in g.f:
        L.setdefault(find(f[0]), []).append(f)
    V = np.array([np.asarray(p, float) for p in g.v])
    return [(V, fs) for fs in L.values()]


def wrists(m, u=0.60):
    """WingR2 and WingL2: the outer wing on a joint of its own"""
    at = A(m.joints["WingR"]["at"])
    hi = np.max([g.bounds()[1] for j, g, *_ in m.pieces if j == "WingR"], 0)
    # (on the arm itself: of all that crosses that line, the lump that is thickest both ways)
    X_, best, p = float(at[0] + (hi[0] - at[0]) * u), 0, None
    for j, g, *_ in m.pieces:
        if j != "WingR":
            continue
        for V, F_ in lumps(g):
            C = []
            for f in F_:
                for q in range(len(f)):
                    v, w = V[f[q]], V[f[q - 1]]
                    if (v[0] - X_) * (w[0] - X_) < 0:
                        C.append(v + (w - v) * (X_ - v[0]) / (w[0] - v[0]))
            if len(C) > 3:
                C = np.array(C)
                k = float(min(np.ptp(C[:, 1]), np.ptp(C[:, 2])))
                if k > best:
                    best, p = k, C.mean(0)
    if p is None:
        p = at + A((X_ - at[0], 0, 0))
    part(m, "WingR", "WingR2", p, (1, 0, 0))
    part(m, "WingL", "WingL2", p * A((-1, 1, 1)), (-1, 0, 0))
    return m


# ── the giants and golems ────────────────────────────────────────────────────
@design("wb_rimeheart")
def _(k):
    m = body(k, skin=(150, 184, 222), ice=(130, 206, 255), rime=(236, 248, 255), glow=(170, 244, 255), fur=(238, 242, 250), dark=(30, 44, 70), bone=(236, 242, 248))
    m.solid.discard("ice")
    drop(m)
    grow(m, "ArmL", 1.22)
    F = m.F
    # antlers of ice for a crown, as wide as his shoulders; a beard of icicles
    horns(m, [(0.45, 0.75, 0.0), (1.25, 1.45, 0.1), (2.1, 1.9, 0.0), (2.6, 2.9, -0.2)], 0.30, "ice", n=5)
    horns(m, [(1.25, 1.45, 0.1), (1.35, 2.5, 0.15), (1.1, 3.3, 0.1)], 0.22, "ice", n=5)
    horns(m, [(2.1, 1.9, 0.0), (2.0, 2.7, 0.15), (1.8, 3.2, 0.15)], 0.16, "ice", n=5)
    onhead(m, join([gem("rime", (x * 0.45, 1.05 + 0.25 * (1 - abs(x)), -0.45), 0.24, 1.5 - 0.35 * abs(x), n=5, R=rotm("z", -14 * x), box=0.2) for x in (-1.5, -0.5, 0.5, 1.5)]) + blob("rime", (0, 0.42, -0.72), (0.95, 0.2, 0.4), seg=(4, 9), k=2.8, box=0.1))
    onjaw(m, join([spike("ice" if i % 2 else "rime", (0.17 * (i - 4), -0.45 + 0.02 * (i - 4) ** 2, -0.88 + 0.025 * (i - 4) ** 2), (0.24 * (i - 4), -2.5 + 0.30 * abs(i - 4), -0.95), 0.17, n=5, box=0.15) for i in range(9)]))
    # the heart shows: a hole in his chest, ribs of ice across it
    c = W.front(m, 0.62, 0, 0.0)
    w = F["tw"] * 0.42
    m.add(trunk(m), blob("dark", c + A((0, 0, 0.05)), (w * 1.05, w * 1.0, 0.22), seg=(5, 11), box=0) + join([limb("rime", [c + A((s * w * 1.15, w * y, 0.06)), c + A((s * w * 0.75, w * (y + 0.05), -0.30)), c + A((s * w * 0.18, w * (y - 0.16), -0.34))], [0.13, 0.12, 0.03], n=5, box=0.1) for s in (1, -1) for y in (0.75, 0.25, -0.28)]), gear=True)
    m.joint("Pulse3", trunk(m), c)
    m.add("Pulse3", gem("glow", c + A((0, 0, -0.10)), 0.34, 0.72, 0.22, n=6, box=0.2), gear=True)
    shoulders(m, cluster("ice", 6, 2.2, 0.5, (0.6, 1, 0.1), "rime"))
    # a club that was a frozen fir
    g = limb("wood", [(0, -1.0, 0), (0, 2.6, 0)], [0.14, 0.20], n=7) + lathe("ice", [(1.0, 0.30), (1.35, 0.72), (2.6, 0.95), (3.7, 0.70), (4.2, 0.12)], n=7, box=1.4) + join([gem("rime", (sn(72 * i) * 0.8, 1.7 + 0.42 * i, cs(72 * i) * 0.8), 0.26, 1.2, n=5, R=euler(z=-sn(72 * i) * 62, x=cs(72 * i) * 62), box=0.1) for i in range(5)])
    hold(m, g, 38)
    for u in (0.85, 0.5):
        for s in (1, -1):
            m.add(trunk(m), crystals("ice", W.rear(m, u, s * 0.45, -0.05), (s * 0.35, 0.7, 1), 4, 1.5, 0.34, 0.5, int(u * 10) + s, tip="rime", k=5), gear=True)
    # broken open: the heart's light comes out through him
    m.add("Pulse3", join([spike("glow", c + A((sn(45 * i), cs(45 * i), -0.2)) * 0.3, c + A((sn(45 * i) * 1.5, cs(45 * i) * 1.5, -0.8)), 0.16, n=4, box=0) for i in range(8)]), phase=2, gear=True)
    rage(m, "glow", back="crystal", L=2.8, n=9, w=0.5)
    return colossus(m)


@design("wb_winterjarl")
def _(k):
    m = body(k, skin=(142, 170, 206), metal=(124, 136, 164), gold=(240, 200, 100), trim=(240, 200, 100), fur=(232, 228, 214), hair=(236, 240, 250), cloth=(70, 60, 100), glow=(150, 234, 255), horn=(238, 228, 206), wood=(110, 80, 58), leather=(80, 60, 50), ice=(160, 220, 255), edgeice=(190, 240, 255))
    m.glow |= {"edgeice"}
    m.solid.discard("ice")
    drop(m)
    bare(m, "Head", "Cape")
    # a helm with a king's crown beaten round it, horns off it like a ship's prow
    onhead(m, blob("metal", (0, 0.30, 0.05), (1.08, 1.0, 1.10), seg=(6, 11), k=2.6, flat=-0.25, box=0.8) + limb("metal", [(0, 0.75, -1.05), (0, 0.10, -1.22), (0, -0.35, -1.18)], (0.13, 0.08), n=4, box=0) + band("gold", (0, 0.42, 0.03), 1.12, 1.14, 0.30, 0.08, n=14, sq=0, box=0.1) + join([plate("gold", [(-0.17, 0), (0.17, 0), (0.0, 0.72)], (sn(36 * i) * 1.12, 0.52, 0.03 - cs(36 * i) * 1.14), (cs(36 * i), 0, sn(36 * i)), (sn(36 * i) * 0.12, 1, -cs(36 * i) * 0.12), 0.05, 0.03, box=0) for i in range(10)]) + gem("glow", (0, 0.45, -1.22), 0.17, 0.32, 0.08, n=6, box=0))
    horns(m, [(0.95, 0.45, 0.05), (1.9, 0.55, 0.0), (2.75, 1.25, -0.15), (2.95, 2.4, -0.5), (2.5, 3.2, -0.9)], 0.36, "horn", rings=5)
    # a beard to the belt in three plaits, gold on each
    onjaw(m, blob("hair", (0, -0.62, -0.72), (0.85, 0.60, 0.42), seg=(5, 9), box=0.3) + join([limb("hair", [(0.42 * x, -0.95, -0.85), (0.52 * x, -1.7, -1.05), (0.50 * x, -2.7 - 0.5 * (x == 0), -1.0)], [0.30, 0.26, 0.10], n=6, box=0.2) + ring("gold", (0.52 * x, -1.75, -1.05), 0.27, 0.07, n=8) + ring("gold", (0.51 * x, -2.35, -1.03), 0.20, 0.06, n=8) for x in (-1, 0, 1)]))
    onhead(m, both(limb("hair", [(0.15, -0.38, -1.05), (0.7, -0.45, -0.98), (1.1, -0.95, -0.85)], [0.15, 0.13, 0.03], n=5, box=0)))
    W.collar(m, "fur", n=16, L=1.1, w=0.6, rows=2, spread=0.9, k=1.35)
    W.cape(m, "cloth", None, 1.35, 0.35, "gold")
    shoulders(m, lambda r: pauldron("metal", "gold", 3, 1.5, 2, "ice")(r))
    f = lambda u, x, o=0.10: W.front(m, u, x, o)  # noqa: E731
    m.add(trunk(m), plate("metal", [(-0.72, 0.55), (0, 0.75), (0.72, 0.55), (0.62, -0.35), (0, -0.85), (-0.62, -0.35)], f(0.62, 0, 0.12), (1, 0, 0), (0, 1, 0), 0.08, 0.08, edge="gold", edge_w=0.10, crown=0.15, box=0.4) + X.skull("horn", f(0.62, 0, 0.36), 0.32), gear=True)
    # the great axe: two blades, each a man's height, edged in ice
    hold(m, X.axe(4.4, 2.6, 2.4, "metal", True, "wood", 0.15, True, "edgeice", None, None, 1.25), 34)
    m.add(trunk(m), crystals("ice", W.rear(m, 0.9, 0.0, 0.1), (0, 1, 0.6), 5, 2.4, 0.45, 0.9, 4, tip="glow", k=5), gear=True, phase=2)
    rage(m, "glow", back="crystal", L=2.8, n=10, w=0.5)
    onhead(m, join([spike("edgeice", (sn(36 * i) * 1.0, 0.7, -cs(36 * i) * 1.0), (sn(36 * i) * 1.7, 2.3, -cs(36 * i) * 1.7), 0.18, n=4, box=0) for i in range(10)]), phase=2)
    return colossus(m)


@design("wb_oldcairn")
def _(k):
    m = body(k, stone=(134, 128, 116), stone2=(110, 106, 100), moss=(106, 146, 72), pine=(48, 98, 66), pine2=(70, 124, 78), wood=(108, 78, 54), glow=(255, 204, 110), snow=(240, 244, 248), leaf=(106, 146, 72), petal=(255, 180, 206))
    F = m.F
    t = trunk(m)
    grow(m, "Arm*", 1.12)
    # a mountain grew on him while he slept: three peaks, snow on the tallest, firs between
    b = W.rear(m, 0.75, 0, -0.35)
    for x, y, z, h, w, sl in ((0.0, 0.0, 0.55, 3.6, 1.35, "stone"), (1.15, -0.2, 0.35, 2.3, 1.0, "stone2"), (-1.2, -0.1, 0.40, 2.7, 1.05, "stone2"), (0.55, -0.4, 1.0, 1.7, 0.9, "stone"), (-0.65, -0.5, 1.05, 1.5, 0.9, "stone")):
        p = b + A((x, y, z))
        m.add(t, lathe(sl, [(-1.2, w * 1.15), (0.2, w), (h * 0.55, w * 0.52), (h * 0.85, w * 0.20), (h, 0.03)], n=7, at=p, turn=0.3 * x + 0.5, box=1.0), gear=True)
        if h > 2.5:
            m.add(t, lathe("snow", [(h * 0.60, w * 0.56), (h * 0.72, w * 0.46), (h * 0.88, w * 0.24), (h + 0.07, 0.03)], n=7, at=p, turn=0.3 * x + 0.5, box=0.1), gear=True)
    for i, (x, y, z, s) in enumerate(((1.9, 0.6, -0.1, 1.0), (-1.95, 0.7, -0.05, 1.1), (1.75, 0.5, 0.7, 0.8), (-1.85, 0.5, 0.8, 0.8), (0.75, 1.2, 0.0, 0.7), (-0.6, 1.25, -0.05, 0.75))):
        p = b + A((x, y, z))
        m.add(t, limb("wood", [p - A((0, 0.4, 0)), p + A((0, 0.6 * s, 0))], 0.10 * s, n=5, box=0) + join([lathe("pine" if q % 2 else "pine2", [(0, 0.62 * s * (1 - 0.24 * q)), (0.75 * s, 0.03)], n=6, at=p + A((0, (0.3 + 0.42 * q) * s, 0)), turn=0.3 * q, box=0.25 if q == 1 else 0) for q in range(3)]), gear=True)
    shoulders(m, lambda r: rock("stone", (0.25 * r, 0.45 * r, 0), (1.05 * r, 0.8 * r, 1.0 * r), 4, 3, 0.16, box=0.6) + blob("moss", (0.25 * r, 1.05 * r, 0), (0.85 * r, 0.25 * r, 0.8 * r), seg=(4, 8), jag=0.12, box=0) + tuft("moss", (0.7 * r, 0.8 * r, -0.4 * r), (0.6, -1, -0.4), 1.2 * r, 0.6 * r, 0.1, thick=0.25))
    # a cairn for a crown, a beard of moss with flowers in it
    onhead(m, join([rock("stone" if i % 2 else "stone2", (0.10 * sn(130 * i), 0.95 + 0.42 * i, 0.10 * cs(130 * i)), (0.85 - 0.16 * i, 0.27, 0.78 - 0.14 * i), i + 2, 3, 0.12, R=rotm("y", 40 * i), box=0.2) for i in range(4)]) + block("stone2", (0, 0.35, -0.92), (1.9, 0.40, 0.5), 0.1, euler(x=10), box=0.1))
    onjaw(m, blob("stone2", (0, -0.62, -0.55), (0.75, 0.35, 0.55), seg=(4, 7), k=3, box=0.2) + join([tuft("moss" if i % 2 else "pine2", (0.16 * (i - 4), -0.62, -0.95 + 0.02 * (i - 4) ** 2), (0.05 * (i - 4), -1, -0.18), 1.9 - 0.16 * abs(i - 4), 0.42, 0.1, up=(0, 0, -1), thick=0.25) for i in range(9)]) + join([gem("petal", (0.25 * (i - 2), -1.2 - 0.25 * (i % 3), -1.16), 0.12, 0.2, 0.08, n=5, box=0) for i in range(5)]))
    m.pair(armj(m), rock("stone2", A(F["grip"]) + A((0.1, 0.1, 0)), (0.75, 0.62, 0.75), 6, 3.4, 0.12, box=0.6), gear=True)
    # the mountain wakes: its tops blow off with light
    for x, y, z, h in ((0.0, 0.0, 0.55, 3.6), (1.15, -0.2, 0.35, 2.3), (-1.2, -0.1, 0.40, 2.7)):
        m.add(t, X.fire(b + A((x, y + h * 0.82, z)), 1.9, 0.55, 5, slot="glow", core="snow"), gear=True, phase=2)
    rage(m, "glow", back=None)
    cracks(m, t, "glow", 7, 1.7, 0.13, FRONT, 3)
    return colossus(m)


def armj(m):
    return "Fore" if "ForeR" in m.joints else "Arm"


@design("wb_bastion")
def _(k):
    m = body(k, stone=(156, 146, 126), stone2=(120, 112, 100), glow=(150, 226, 255), rune=(150, 226, 255), eye=(200, 244, 255), moss=(120, 140, 90))
    t = trunk(m)
    F = m.F
    grow(m, "Fore*", 1.18)
    # menhirs for shoulders, a lintel across them: he is the standing stones the city was built round
    def men(s, w, d):
        return hull("stone", [(x * w * q, y * s, z * d * q) for x in (1, -1) for z in (1, -1) for y, q in ((-0.5, 1.0), (0.42, 0.78))] + [(0.1 * w, 0.52 * s, 0)], box=1.0)

    def runes(x, y, z, u, k_=1.0):
        P = ([(0, 0.6), (0, -0.6)], [(0, 0.6), (0.35, 0.3), (0, 0.05)], [(0, -0.2), (-0.35, -0.5)]) if u % 2 else ([(-0.3, 0.6), (0.3, 0.2), (-0.3, -0.2), (0.3, -0.6)], [(-0.3, 0.6), (-0.3, -0.6)])
        return join([limb("rune", [(x + a * k_, y + b * k_, z) for a, b in q], 0.055 * k_, n=4, box=0) for q in P])

    shoulders(m, lambda r: (men(4.4 * r, 0.62 * r, 0.62 * r) + runes(0, 0.7 * r, -0.62 * r, 1, 1.2 * r) + runes(0, -0.7 * r, -0.68 * r, 2, 0.9 * r)).turn(rotm("z", -7)).move((0.45 * r, 1.3 * r, 0.05)))
    lo, hi = box(m, t)
    m.add(t, hull("stone2", [(x, hi[1] + y, z) for x, y in ((-1.9, 0.75), (1.9, 0.75), (-1.75, 1.35), (1.75, 1.30)) for z in (0.35, 1.25)], box=1.0) + join([limb("rune", [(-1.35 + 0.9 * i, hi[1] + 0.85, 0.31), (-1.1 + 0.9 * i, hi[1] + 1.2, 0.31), (-0.85 + 0.9 * i, hi[1] + 0.85, 0.31)], 0.05, n=4, box=0) for i in range(4)]), gear=True)
    # slabs on the forearms like tower shields
    q = A(F["el"]) * 0.45 + A(F["grip"]) * 0.55
    m.pair("Fore", (men(3.0, 0.24, 0.85) + runes(0, 0, 0, 1).turn(rotm("y", 90)).move((0.27, 0.35, 0)) + runes(0, 0, 0, 2).turn(rotm("y", 90)).move((0.27, -0.75, 0))).turn(rotm("z", 4)).move(q + A((0.85, 0, 0))), gear=True)
    # stones that go round him
    c = A((0, (lo[1] + hi[1]) / 2 - 0.3, 0))
    m.joint("Whirl1", t, c)
    m.add("Whirl1", join([(men(1.5 + 0.35 * (i % 3), 0.32, 0.30) + runes(0, 0.1, -0.33, i, 0.7)).turn(euler(z=8 * (i % 3 - 1))).turn(rotm("y", -60 * i)).move(c + A((sn(60 * i) * 3.3, 0.25 * sn(150 * i), -cs(60 * i) * 3.3))) for i in range(6)]), gear=True)
    onhead(m, block("stone2", (0, 0.95, 0.1), (2.3, 0.45, 1.9), 0.10, box=0.3) + join([limb("rune", [(x, 1.02, -0.88), (x, 0.82, -0.9)], 0.06, n=4, box=0) for x in (-0.7, -0.35, 0, 0.35, 0.7)]))
    onjaw(m, block("stone2", (0, -0.72, -0.55), (1.7, 0.45, 1.1), 0.12, box=0.3))
    # the runes catch: a ring of them opens behind him
    p = A((0, hi[1] + 0.3, hi[2] + 0.75))
    m.joint("Whirl2", t, p)
    m.add("Whirl2", ring("glow", p, 2.7, 0.07, n=20, axis=(0, 0, 1)) + ring("glow", p, 2.05, 0.05, n=18, axis=(0, 0, 1)) + join([runes(0, 0, 0, i, 0.42).turn(rotm("z", -45 * i)).move(p + A((sn(45 * i) * 2.38, cs(45 * i) * 2.38, 0))) for i in range(8)]), phase=2, gear=True)
    rage(m, "glow", back="crystal", L=1.8, n=7, w=0.4)
    return colossus(m)


@design("wb_cinderjaw")
def _(k):
    m = body(k, stone=(62, 52, 52), crust=(84, 68, 64), lava=(255, 128, 40), glow=(255, 226, 120), eye=(255, 226, 120), smoke=(90, 80, 84), dark=(40, 18, 14))
    m.glow |= {"lava"}
    t = trunk(m)
    F = m.F
    lo, hi = box(m, t)
    # a maw across the whole chest: he eats with the furnace
    c = A((0, lo[1] + (hi[1] - lo[1]) * 0.50, lo[2] + 0.05))
    w = F["tw"] * 0.92
    m.add(t, blob("dark", c, (w * 0.92, 0.85, 0.35), seg=(5, 12), box=0) + blob("lava", c + A((0, -0.05, 0.02)), (w * 0.72, 0.60, 0.36), seg=(4, 10), box=0) + blob("glow", c + A((0, -0.10, -0.02)), (w * 0.42, 0.32, 0.36), seg=(4, 8), box=0) + limb("crust", [c + A((-w * 1.05, 0.15, 0.05)), c + A((-w * 0.6, 0.85, -0.22)), c + A((0, 1.02, -0.32)), c + A((w * 0.6, 0.85, -0.22)), c + A((w * 1.05, 0.15, 0.05))], [0.25, 0.32, 0.36, 0.32, 0.25], n=6, box=0.3) + join([spike("crust", c + A((x * w * 0.82, 0.78 - 0.35 * x * x, -0.35 + 0.2 * abs(x))), c + A((x * w * 0.74, 0.05 - 0.25 * (i % 2), -0.42 + 0.2 * abs(x))), 0.20, n=5, box=0) for i, x in enumerate((-0.9, -0.54, -0.18, 0.18, 0.54, 0.9))]), gear=True)
    m.joint("Jaw", t, c + A((0, -0.45, 0.25)))
    m.add("Jaw", limb("crust", [c + A((-w * 1.02, -0.25, 0.05)), c + A((-w * 0.6, -0.85, -0.32)), c + A((0, -1.02, -0.48)), c + A((w * 0.6, -0.85, -0.32)), c + A((w * 1.02, -0.25, 0.05))], [0.26, 0.38, 0.44, 0.38, 0.26], n=6, box=0.5) + join([spike("crust", c + A((x * w * 0.80, -0.72 + 0.30 * x * x, -0.50 + 0.25 * abs(x))), c + A((x * w * 0.78, 0.10 + 0.22 * (i % 2), -0.62 + 0.25 * abs(x))), 0.21, n=5, box=0) for i, x in enumerate((-0.72, -0.36, 0.0, 0.36, 0.72))]), gear=True)
    # the head is a crater, the shoulders are vents
    onhead(m, lathe("crust", [(0.10, 1.55), (0.75, 1.35), (1.75, 0.85), (1.85, 0.62), (1.35, 0.45)], n=9, box=1.0) + lathe("lava", [(1.35, 0.60), (1.55, 0.56)], n=9, box=0.1) + join([limb("lava", [(sn(a) * 0.72, 1.82, cs(a) * 0.72), (sn(a + 7) * 1.12, 1.2, cs(a + 7) * 1.12), (sn(a - 5) * 1.42, 0.55, cs(a - 5) * 1.42)], [0.10, 0.15, 0.03], n=4, box=0) for a in (20, 95, 170, 250, 320)]) + blob("smoke", (0.05, 2.6, 0.15), (0.42, 0.35, 0.42), seg=(4, 7), jag=0.1, box=0) + blob("smoke", (0.3, 3.3, 0.35), (0.62, 0.45, 0.6), seg=(4, 7), jag=0.1, seed=2, box=0))
    shoulders(m, lambda r: rock("crust", (0.15 * r, 0.35 * r, 0), (1.0 * r, 0.7 * r, 0.95 * r), 5, 3, 0.16, box=0.5) + lathe("stone", [(0.3 * r, 0.62 * r), (1.5 * r, 0.42 * r), (1.55 * r, 0.30 * r), (1.3 * r, 0.24 * r)], n=8, at=(0.25 * r, 0.3 * r, 0.1 * r), R=rotm("z", -16), box=0.5) + blob("lava", (0.62 * r, 1.65 * r, 0.1 * r), (0.26 * r, 0.12 * r, 0.26 * r), seg=(3, 7), box=0))
    cracks(m, t, "lava", 7, 1.3, 0.12, BACK, 3, phase=0)
    m.pair("Fore", join([limb("lava", [A(F["el"]) + A((0.5 - 0.35 * i, -0.2, -0.62)), A(F["el"]) + A((0.35 - 0.2 * i, -0.75, -0.72)), A(F["el"]) + A((0.45 - 0.35 * i, -1.25, -0.66))], [0.05, 0.11, 0.03], n=4, box=0) for i in range(3)]), gear=True)
    onhead(m, X.fire((0, 1.5, 0), 4.2, 1.1, 7) + join([rock("crust", (sn(72 * i) * 1.6, 3.0 + 0.5 * (i % 3), cs(72 * i) * 1.6), 0.28, i, 3, 0.2, box=0) for i in range(5)]), phase=2)
    shoulders(m, lambda r: X.fire((0.62 * r, 1.5 * r, 0.1 * r), 2.4 * r, 0.6 * r, 5), phase=2)
    m.add("Jaw", X.fire(c + A((-0.7, -0.5, -0.45)), 1.4, 0.42, 3) + X.fire(c + A((0.7, -0.5, -0.45)), 1.4, 0.42, 3), phase=2, gear=True)
    rage(m, "glow", back=None)
    return colossus(m)


# ── the winged ones ──────────────────────────────────────────────────────────
def tail5(m, g):
    """one more link on the tail, ending in g (made at the middle of the world, along +Z)"""
    p = A(m.F["tailend"]) if "tailend" in m.F else A(m.F["tailtip"])
    last = [j for j in m.order if j.startswith("Tail")][-1]
    m.joint("Tail5", last, p)
    m.add("Tail5", g.move(p), gear=True)
    return m


@design("wb_ashmaw")
def _(k):
    m = body(k, skin=(74, 52, 52), skin2=(200, 96, 56), wing=(120, 44, 40), horn=(66, 54, 56), horn2=(120, 84, 74), glow=(255, 206, 96), ember=(255, 132, 44), eye=(255, 220, 110), metal=(84, 60, 56), trim=(255, 132, 44), bone=(240, 226, 200), claw=(50, 40, 42))
    m.glow |= {"ember", "trim"}
    F = m.F
    grow(m, "Wing*", 1.45)
    grow(m, "Head", 1.22)
    # great horns swept back, two pairs, and tusks
    horns(m, [(0.42, 0.45, 0.2), (0.95, 0.95, 0.9), (1.35, 1.0, 1.9), (1.35, 1.7, 2.9)], 0.28, "horn", rings=5)
    horns(m, [(0.62, 0.05, 0.3), (1.25, 0.0, 0.9), (1.6, -0.3, 1.7)], 0.18, "horn")
    # the back is a ridge of cinders, lit between
    lo, hi = box(m, "Body")
    for i in range(8):
        u = i / 7
        z = lo[2] * 0.45 + (hi[2] - 0.2 - lo[2] * 0.45) * u
        y = float(max((v[1] for j, g, r, p, e in m.pieces if j == "Body" and not e for v in g.v if abs(v[2] - z) < 0.25 and abs(v[0]) < 0.4), default=hi[1]))
        h = 1.45 - 0.7 * u
        m.add("Body", plate("horn2" if i % 2 else "horn", [(-0.32, -0.25), (0.34, -0.25), (0.42, h * 0.5), (0.52, h), (0.0, h * 0.62)], (0, y, z), (0, 0, 1), (0, 1, 0), 0.10, 0.10, edge="ember", edge_w=0.07, box=0.3), gear=True)
    # the belly glows through its scales
    cracks(m, "Body", "ember", 9, 1.2, 0.12, lambda p, d: 0.7 - abs(d[1] + 0.35) + abs(d[0]) * 0.3, 3, phase=0)
    tail5(m, limb("horn", [(0, 0, -0.1), (0, 0.05, 0.7)], [0.20, 0.13], n=6) + join([spike("horn2", (0, 0.03, 0.45), A((0, 0.03, 0.45)) + A((sn(60 * i), cs(60 * i), 0.55)) * 0.75, 0.13, n=4, box=0.1) for i in range(6)]) + X.fire((0, 0.0, 0.75), 1.3, 0.38, 5, lean=(0, 0, 0.9)))
    n0, h1 = A(F["n0"]), A(m.joints["Head"]["at"])
    d = unit(h1 - n0)
    near = lambda lo, hi: (lo[2] + hi[2]) / 2 < n0[2] + 0.9 and hi[0] - lo[0] < F["nr"] * 4.5 and (lo[1] + hi[1]) / 2 > n0[1] - 0.6  # noqa: E731
    # hurt: it burns from the inside, the wings' edges first
    for q, d_ in skin(m, "WingR", 7, lambda p, d: p[0] * 0.2 + 0.3, 5, 0.8):
        m.pair("Wing", X.fire(q, 1.6, 0.5, 4), phase=2, gear=True)
    erupt(m, "Body", "ember", 9, 1.8, 0.4, "crystal", UPW, 5)
    onhead(m, X.fire((0, 0.6, 0.5), 2.6, 0.7, 5, lean=(0, 0, 0.6)), phase=2)
    part(m, "Body", "Neck1", n0 + d * 0.15, d, near)
    near2 = lambda lo, hi: True  # noqa: E731
    part(m, "Neck1", "Neck2", lerp(n0, h1, 0.58), d, near2)
    rename(m, Tail="Tail1")
    wrists(m)
    return colossus(m)


def neck3(m, P, r, slot="skin", low="skin2", ridge_=None):
    """a neck of three links along P (four points), the head on the last"""
    m.pieces = [p for p in m.pieces if p[0] != "Neck"]
    rename(m, Neck="Neck1")
    m.joints["Neck1"]["at"] = A(P[0])
    m.joint("Neck2", "Neck1", P[1])
    m.joint("Neck3", "Neck2", P[2])
    for n in ("Neck3", "Neck2"):
        m.order.remove(n)
        m.order.insert(m.order.index("Neck1") + 1, n)
    m.joints["Head"]["parent"] = "Neck3"
    for i in range(3):
        a, b = A(P[i]), A(P[i + 1])
        r0, r1 = r * (1.35 - 0.2 * i), r * (1.15 - 0.2 * i)
        J = "Neck%d" % (i + 1)
        m.add(J, limb(slot, [a, b], [r0, r1], n=8, sq=0, cap=(0.5, 0.5)) + limb(low, [a + A((0, -0.05, -r0 * 0.45)), b + A((0, -0.05, -r1 * 0.45))], [r0 * 0.72, r1 * 0.72], n=6, sq=0, box=0))
        if ridge_:
            u = unit(b - a)
            v = unit(np.cross(u, A((1, 0, 0))))
            v = v if v[1] + v[2] > 0 else -v
            for q in (0.2, 0.65):
                p = lerp(a, b, q) + v * r0 * 0.8
                m.add(J, spike(ridge_, p, p + v * 0.75 + A((0, 0.15, 0.15)), 0.15, n=4, flat=1.8, box=0.1), gear=True)
    return m


@design("wb_stormcrown")
def _(k):
    from mk_fam_flyers import wyvern
    m = new(k, skin=(60, 70, 112), skin2=(150, 172, 214), wing=(84, 100, 164), horn=(224, 234, 250), claw=(40, 44, 64), bone=(240, 244, 250), glow=(190, 230, 255), eye=(236, 246, 255), bolt=(226, 242, 255), cloud=(120, 130, 164))
    m.glow |= {"bolt"}
    wyvern(m, (0.72, 0.74, 1.35), 5.6, 2.3, (0, 2.35, -2.05), 0.58, 5, 1.05, 0.30, muzzle=1.35, horns=0, y=2.5, up=0.50, leg=1.5)
    F = m.F
    b, n0, hd, c = A(F["body"]), A(F["neck0"]), A(F["neckh"]), A(F["headc"])
    neck3(m, [n0 + A((0, 0.05, -0.05)), n0 + A((0, 0.75, -0.62)), n0 + A((0, 1.55, -0.72)), hd], 0.42, ridge_="horn")
    # a crown of seven horns, a storm caught between them
    for i in range(7):
        a = -75 + 25 * i
        s = 1.35 - 0.25 * abs(i - 3) / 3
        onhead(m, horn("horn", [(sn(a) * 0.55, 0.35 + 0.35 * cs(a), 0.15), (sn(a) * 1.25, 0.65 + 0.75 * cs(a), 0.9), (sn(a) * 1.75 * s, 0.9 + 1.75 * cs(a) * s, 1.35)], 0.20, 0.02, n=5, mid=1))
    onhead(m, limb("bolt", [(sn(-75 + 12.5 * i) * (1.55 if i % 2 else 1.25), 0.75 + (1.45 if i % 2 else 1.0) * cs(-75 + 12.5 * i), 1.0) for i in range(13)], 0.05, n=4, box=0))
    # a mane of cloud down the neck, lightning in the wings
    for J in ("Neck1", "Neck2", "Neck3"):
        lo, hi = box(m, J)
        m.add(J, both(join([tuft("cloud", (0.28, lerp(lo, hi, 0.25 + 0.4 * q)[1], (lo[2] + hi[2]) / 2 + 0.12), (0.9, 0.2, 0.9), 0.95, 0.5, 0.3, thick=0.4) for q in range(2)])), gear=True)
    el, wr, tp = b + A((0.45 + 5.6 * 0.36, 0.46 + 5.6 * 0.36, -0.2)), b + A((0.45 + 5.6 * 0.62, 0.46 + 5.6 * 0.47, -0.45)), b + A((0.45 + 5.6, 0.46 + 5.6 * 0.37, 0.4))
    Z = lambda P, w: limb("bolt", [A(p) + A((0, 0.12, 0.06 * (i % 2 * 2 - 1))) for i, p in enumerate(P)], [w] * (len(P) - 1) + [0.02], n=4, sq=0, box=0)  # noqa: E731
    m.pair("Wing", Z([lerp(el, wr, 0.3 * i) + A((0, 0.10 * (i % 2), 0)) for i in range(4)], 0.06) + Z([wr] + [lerp(wr, tp, 0.25 * i) + A((0, -0.12 * (i % 2), 0.22 * (i % 2))) for i in range(1, 5)], 0.06), gear=True)
    m.add("Body", join([plate("wing", [(-0.32, 0), (0.32, 0), (0.55, 1.35 - 0.12 * abs(i - 2)), (0.1, 0.75)], b + A((0, 0.60, -0.75 + 0.42 * i)), (0, 0, 1), (0, 1, 0), 0.04, 0.04, edge="bolt", box=0.2) for i in range(5)]), gear=True)
    t = [j for j in m.order if j.startswith("Tail")][-1]
    p = box(m, t)[1]
    m.add(t, join([spike("horn", (0, p[1] - 0.15, p[2] - 0.2), A((0, p[1] - 0.15, p[2] - 0.2)) + A((sn(a), cs(a), 0.8)) * 0.8, 0.13, n=4, box=0.1) for a in (0, 90, 180, 270)]), gear=True)
    # hurt: the storm gets out
    m.pair("Wing", join([Z([wr, wr + d * 0.6 + A((0.15, 0.1, 0.1)), wr + d * 0.8 + A((-0.12, 0.2, 0.2)), wr + d * 1.9], 0.09) for d in (A((0.8, 1.2, 0)), A((1.4, 0.5, 0.6)), A((0.1, 1.4, 0.5)))]) + Z([el, el + A((0.2, 0.6, 0.1)), el + A((-0.1, 0.8, 0.2)), el + A((0.2, 1.7, 0.4))], 0.09), phase=2, gear=True)
    onhead(m, join([limb("bolt", [(0, 1.2, 0.9), (sn(a) * 0.9 + 0.15, 1.2 + cs(a) * 0.9, 1.0), (sn(a) * 1.0 - 0.15, 1.2 + cs(a) * 1.2, 1.1), (sn(a) * 2.2, 1.2 + cs(a) * 2.4, 1.3)], [0.13, 0.11, 0.09, 0.02], n=4, sq=0, box=0) for a in (-80, -40, 0, 40, 80)]), phase=2)
    erupt(m, "Body", "bolt", 8, 1.7, 0.32, "crystal", UPW, 5)
    rename(m, Tail="Tail1")
    wrists(m)
    return colossus(m)


@design("wb_oldmarrow")
def _(k):
    m = body(k, bone=(232, 224, 204), claw=(130, 118, 104), horn=(206, 194, 168), wing=(92, 84, 100), glow=(180, 255, 214), eye=(200, 255, 220), dark=(34, 30, 36), rot=(120, 130, 110))
    F = m.F
    b, n0, hd = A(F["body"]), A(F["neck0"]), A(F["neckh"])
    # ribs like a ship's, and a grey fire in the hold
    m.add("Body", X.fire(b + A((0, -0.55, 0.05)), 1.35, 0.55, 6, slot="glow", core="bone") + X.fire(b + A((0, -0.45, -0.65)), 1.0, 0.40, 5, slot="glow", core="bone"), gear=True)
    for i in range(5):
        p = b + A((0, 0.42, -0.85 + 0.42 * i))
        w = 0.95 - 0.10 * abs(i - 1.5)
        m.add("Body", both(limb("bone", [p, p + A((w * 0.9, -0.15, 0)), p + A((w, -0.95, -0.05)), p + A((w * 0.42, -1.55, -0.15))], [0.09, 0.12, 0.10, 0.02], n=5, mid=1, box=0.15)) + spike("bone", p, p + A((0, 1.15 - 0.1 * abs(i - 2), 0.35)), 0.13, n=4, box=0.1), gear=True)
    # the neck beads carry on; a ram's skull on the end of it
    kn = lerp(n0, hd, 0.1)
    d = unit(hd - A(m.joints["Neck"]["at"]))
    rename(m, Neck="Neck1", Tail="Tail1")
    a0 = A(m.joints["Neck1"]["at"])
    part(m, "Neck1", "Neck2", lerp(a0, hd, 0.36), d)
    part(m, "Neck2", "Neck3", lerp(a0, hd, 0.70), d)
    ramhorns(m, "horn", 1.5, 0.30, 1.15, 0.55, 0.35, 0.25)
    grow(m, "Head", 1.35)
    onhead(m, both(limb("dark", [(0.12, 0.35, -1.0), (0.30, 0.45, -0.7)], 0.05, n=4, box=0)))
    # rags that were wings, a flail of a tail
    m.pair("Wing", join([tuft("wing", A(F["wingtip"]) * u + b * (1 - u) + A((0, -0.1, 0.3)), (0.15, -1, 0.4), 1.5, 0.42, 0.1, thick=0.05) for u in (0.45, 0.62, 0.8)]), gear=True)
    tail5(m, join([blob("bone", (0, 0.02, 0.18 + 0.30 * i), 0.13 - 0.015 * i, seg=(4, 6), box=0.1) for i in range(3)]) + blob("bone", (0, 0, 1.15), 0.34, seg=(5, 7), k=2.6, box=0.3) + join([spike("bone", (0, 0, 1.15), A((0, 0, 1.15)) + A(unit(A(q))) * 0.95, 0.13, n=4, box=0) for q in ((1, 0, 0.2), (-1, 0, 0.2), (0, 1, 0.2), (0, -1, 0.2), (0.6, 0.6, 1), (-0.6, 0.6, 1), (0, -0.7, 1))]))
    # what kept it up all these years gets out
    m.add("Body", X.fire(b + A((0, -0.4, -0.2)), 3.6, 1.2, 8, slot="glow", core="bone"), phase=2, gear=True)
    onhead(m, X.fire((0, 0.5, 0.2), 2.8, 0.8, 5, slot="glow", core="bone"), phase=2)
    for q, d_ in skin(m, "WingR", 5, lambda p, d: p[0] * 0.2 + 0.3, 5, 0.9, gear=False):
        m.pair("Wing", X.fire(q, 1.3, 0.38, 4, slot="glow", core="bone"), phase=2, gear=True)
    wrists(m)
    return colossus(m)


# ── the long ones ────────────────────────────────────────────────────────────
@design("wb_hollowcoil")
def _(k):
    m = new(k, skin=(184, 152, 108), skin2=(238, 214, 170), accent=(128, 92, 66), horn=(104, 78, 60), gum=(156, 52, 52), bone=(246, 234, 206), road=(92, 92, 100), line=(236, 214, 130), dirt=(120, 96, 72), glow=(255, 160, 70), lava=(255, 160, 70))
    F = m.F
    P = [A(p) for p in ((0, 0.0, 1.0), (0, 1.9, 1.25), (0, 3.7, 1.15), (0, 5.4, 0.85), (0, 7.0, 0.55), (0, 8.4, 0.15), (0, 9.6, -0.45), (0, 10.5, -1.35))]
    R_ = [2.05, 1.95, 1.85, 1.72, 1.58, 1.42, 1.28, 1.18]
    prev = None
    for i in range(7):
        J = "Seg%d" % (i + 1)
        a, b = P[i], P[i + 1]
        m.joint(J, prev, a)
        prev = J
        u = unit(b - a)
        v = unit(np.cross(A((1, 0, 0)), u))  # (its belly side)
        v = v if v[2] < 0 else -v
        r0, r1 = R_[i], R_[i + 1]
        # each a ring of armour that flares over the next, glowing where they part
        m.add(J, limb("accent", [a - u * 0.25, b], [r0 * 0.86, r1 * 0.86], n=10, sq=0, box=1.0))
        for q in range(2):
            c0, c1 = lerp(a, b, 0.5 * q + 0.03), lerp(a, b, 0.5 * q + 0.50)
            w0, w1 = r0 + (r1 - r0) * 0.5 * q, r0 + (r1 - r0) * (0.5 * q + 0.5)
            m.add(J, limb("skin" if q == 0 else "skin2", [c0, c1], [w0 * 0.95, w1 * 1.10], n=12, sq=0, cap=(0, 0.0), box=0.5))
        for s in (1, -1):
            p = lerp(a, b, 0.7) + A((s * r1 * 0.72, 0, 0)) - v * r1 * 0.78
            m.add(J, horn("horn", [p, p + A((s * 0.7, 0.5, 0)) - v * 0.65, p + A((s * 0.75, 1.35, 0)) - v * 0.95], 0.32 - 0.02 * i, 0.03, n=5, mid=1, box=0.2), gear=True)
        m.add(J, plate("skin2", [(-r1 * 0.55, -0.1), (r1 * 0.55, -0.1), (r1 * 0.42, 1.25), (-r1 * 0.42, 1.25)], lerp(a, b, 0.08) + v * r0 * 1.02, (1, 0, 0), u, 0.06, 0.08, box=0), gear=True)
        m.add(J, join([limb("lava", [lerp(a, b, 0.52) + (A((sn(x), 0, 0)) + v * cs(x)) * r1 * 1.02, lerp(a, b, 0.75) + (A((sn(x + 7), 0, 0)) + v * cs(x + 7)) * r1 * 1.16, lerp(a, b, 1.0) + (A((sn(x - 4), 0, 0)) + v * cs(x - 4)) * r1 * 1.12], [0.06, 0.16, 0.05], n=4, box=0) for x in (-70, 70, 125, -125)]), phase=2, gear=True)
    # the hole it came up through: slabs of road tipped on end
    m.joint("Body", None, (0, 0.2, 1.0))
    for i in range(9):
        a = 40 * i + 12
        o = A((sn(a), 0, -cs(a)))
        m.add("Body", block("road", (0, 0, 0), (1.55 + 0.4 * (i % 2), 0.35, 1.5 + 0.5 * (i % 3)), 0.05, box=0.3).turn(rotm("x", 38 + 12 * (i % 3))).turn(rotm("y", -a)).move(A((0, 0.42, 1.0)) + o * (2.9 + 0.3 * (i % 2))) + rock("dirt", A((0, 0.25, 1.0)) + o * 2.35, (0.75, 0.5, 0.65), i, 3, 0.2, box=0.1), gear=True)
        if i % 3 == 0:
            m.add("Body", block("line", (0, 0.19, 0), (0.18, 0.03, 0.9), 0.0, box=0).turn(rotm("x", 38)).turn(rotm("y", -a)).move(A((0, 0.42, 1.0)) + o * 2.9), gear=True)
    # the maw: a well of teeth, four jaws round it like a flower
    h = P[7]
    d = unit(A((0, -0.05, -1)))
    R = basis(d, x=(1, 0, 0))
    m.joint("Head", "Seg7", h)
    c = h + d * 0.55
    m.add("Head", lathe("skin", [(-0.9, 1.0), (0.1, 1.35), (0.75, 1.45), (0.85, 1.28)], n=12, R=R, at=c, cap=(True, False), box=1.2) + lathe("gum", [(0.82, 1.28), (0.25, 0.85), (-0.35, 0.25)], n=12, R=R, at=c, cap=(False, True), box=0.2) + blob("glow", c - d * 0.1, (0.42, 0.42, 0.2), seg=(4, 8), box=0))
    for ri, (rr, h_, n) in enumerate(((1.18, 0.75, 14), (0.92, 0.40, 11), (0.66, 0.10, 8))):
        for i in range(n):
            a = 2 * math.pi * (i + 0.5 * ri) / n
            m.add("Head", spike("bone", c + R @ A((math.cos(a) * rr, h_, math.sin(a) * rr)), c + R @ A((math.cos(a) * rr * 0.55, h_ + 0.42, math.sin(a) * rr * 0.55)), 0.13 - 0.025 * ri, n=4, box=0))
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        o, t = R @ A((math.cos(a), 0, math.sin(a))), R @ A((-math.sin(a), 0, math.cos(a)))
        p = c + d * 0.70 + o * 1.30
        J = "Petal%d" % (i + 1)
        m.joint(J, "Head", p)
        u = unit(d * 0.86 + o * 0.52)  # (half open)
        nn = unit(np.cross(t, u))
        nn = nn if nn @ o < 0 else -nn  # (the inside of it)
        ol = [(-0.95, -0.15), (0.95, -0.15), (1.15, 0.9), (0.70, 2.0), (0, 2.75), (-0.70, 2.0), (-1.15, 0.9)]
        m.add(J, plate("skin", ol, p - nn * 0.06, t, u, 0.12, 0.10, crown=-0.0, box=0.8) + plate("gum", [(x * 0.82, y * 0.90 + 0.05) for x, y in ol], p + nn * 0.10, t, u, 0.05, 0.05, box=0.1))
        m.add(J, limb("accent", [p - nn * 0.22, p + u * 1.3 - nn * 0.32, p + u * 2.6 - nn * 0.15], [0.24, 0.20, 0.05], n=5, box=0.1) + horn("horn", [p + u * 2.45, p + u * 3.1 + nn * 0.05, p + u * 3.55 + nn * 0.45], 0.22, 0.02, n=5, mid=1, box=0.2))
        for s in (1, -1):
            for q in range(4):
                e = p + t * s * (1.02 - 0.14 * q - 0.10 * (q == 3)) + u * (0.45 + 0.52 * q) + nn * 0.10
                m.add(J, spike("bone", e, e + nn * 0.55 - t * s * 0.16 + u * 0.12, 0.13, n=4, box=0))
        m.add(J, limb("lava", [p + nn * 0.17, p + u * 1.0 + t * 0.15 + nn * 0.17, p + u * 1.5 - t * 0.12 + nn * 0.17, p + u * 2.3 + nn * 0.17], [0.13, 0.16, 0.12, 0.03], n=4, box=0), phase=2)
    m.add("Head", X.fire(c + d * 0.9, 1.8, 0.7, 5, lean=(0, 0, -1.6)), phase=2)
    F.update(headc=c, headr=1.3, crown=c + A((0, 1.4, 0)), body=P[2])
    return colossus(m)


@design("wb_deepcoil")
def _(k):
    m = new(k, skin=(34, 82, 108), skin2=(150, 214, 214), fin=(66, 200, 190), fin2=(40, 130, 150), glow=(170, 255, 236), eye=(200, 255, 236), bone=(240, 248, 244), horn=(196, 224, 220), gum=(80, 60, 110), dark=(12, 26, 40), gold=(230, 196, 110))
    F = m.F
    # two turns of it lie on the street, thick as a bus
    o = A((0, 0, 1.0))
    m.joint("Coil", None, o + A((0, 0.9, 0)))
    n = 26
    T = []
    for i in range(n + 1):
        a = -150 + 720 * i / n
        u = i / n
        r = 3.7 - 1.5 * u
        T.append((o + A((sn(a) * r, 0.62 + 1.15 * u ** 1.4 + 0.5 * u, cs(a) * r)), 0.35 + 0.72 * min(1, u * 2.2)))
    m.add("Coil", limb("skin", [p for p, _ in T], [w for _, w in T], n=8, sq=0, cap=(0.6, 0.5), box=2.4))
    m.add("Coil", limb("skin2", [p + A((0, -0.30 * w, 0)) for p, w in T], [w * 0.86 for _, w in T], n=6, sq=0.1, box=0))
    for i in range(3, n - 2, 2):
        p, w = T[i]
        d = unit(T[i + 1][0] - T[i - 1][0])
        m.add("Coil", plate("fin" if i % 4 == 1 else "fin2", [(-0.45, -0.1), (0.40, -0.1), (0.62, 0.62), (0.05, 0.42)], p + A((0, w * 0.95, 0)), d, (0, 1, 0), 0.04, 0.04, box=0.1), gear=True)
        q = unit(np.cross(d, A((0, 1, 0))))
        q = q if q @ (p - o) > 0 else -q
        m.add("Coil", blob("glow", p + q * w * 0.98 + A((0, 0.1, 0)), 0.13, seg=(3, 6), box=0), gear=True)
    p, w = T[0]
    d = unit(T[0][0] - T[1][0])
    m.add("Coil", both(G()) + join([plate("fin", [(0, -0.12), (1.5, 0.25 + 0.55 * s), (1.9, 0.9 * s), (1.0, 0.55 * s), (0, 0.12)][:: 1], p + A((0, 0.05, 0)), unit(d + A((0, 0.35, 0))), (0, 1, 0), 0.05, 0.04, box=0.2) for s in (1, -1)]), gear=True)
    # the neck, straight up out of the middle and over
    P = [A(q) for q in ((0, 1.3, 1.2), (0, 2.9, 1.65), (0, 4.6, 1.75), (0, 6.2, 1.25), (0, 7.5, 0.35), (0, 8.4, -0.75), (0, 8.75, -1.75))]
    W_ = [1.22, 1.18, 1.10, 1.02, 0.92, 0.80, 0.70]
    prev = None
    for i in range(6):
        J = "Seg%d" % (i + 1)
        a, b = P[i], P[i + 1]
        m.joint(J, prev, a)
        prev = J
        u = unit(b - a)
        v = unit(np.cross(A((1, 0, 0)), u))
        v = v if v[2] < 0 else -v
        m.add(J, limb("skin", [a - u * 0.1, lerp(a, b, 0.5), b], [W_[i], (W_[i] + W_[i + 1]) / 2 * 1.03, W_[i + 1]], n=10, sq=0, cap=(0.4, 0.45), box=1.0))
        for q in range(3):  # (belly scales, one over another)
            c0 = lerp(a, b, 0.05 + 0.32 * q)
            w = W_[i] + (W_[i + 1] - W_[i]) * 0.33 * q
            m.add(J, limb("skin2", [c0 + v * w * 0.42, c0 + u * 0.62 + v * w * 0.50], [(w * 0.72, w * 0.66), (w * 0.62, w * 0.60)], n=8, sq=0.1, cap=(0.1, 0.1), box=0))
        m.add(J, plate("fin", [(-0.1, 0), (1.35, 0), (1.75, 1.15 - 0.05 * i), (0.95, 0.75), (0.65, 1.35 - 0.05 * i), (0.2, 0.55)], a - v * W_[i] * 0.85, u, -v, 0.05, 0.05, edge="glow", edge_w=0.05, box=0.3), gear=True)
        m.add(J, both(join([blob("glow", lerp(a, b, 0.3 + 0.45 * q) + A((W_[i] * 0.98, 0, 0)), (0.08, 0.20, 0.16), seg=(3, 6), box=0) for q in range(2)])), gear=True)
        m.add(J, both(join([tuft("glow", lerp(a, b, 0.3 + 0.45 * q) + A((W_[i] * 0.9, 0, 0)), (1, 0.6, 0.2), 1.25, 0.40, 0.2, thick=0.2) for q in range(2)])), phase=2, gear=True)
    # the head: a long crocodile's jaw, antlers of coral, a hood of fins that opens
    c = P[6] + A((0, 0.25, -0.45))
    r = 0.95
    m.joint("Head", "Seg6", P[6])
    m.add("Head", limb("skin", [c + A((0, 0, 0.8)), c, c + A((0, -0.05, -0.95)), c + A((0, -0.25, -2.5))], [(0.72, 0.66), (0.95, 0.72), (0.70, 0.50), (0.36, 0.26)], n=10, sq=0.2, mid=1) + eyes(c + A((0.70, 0.30, -0.62)), 0.56, 0.34, 26) + both(teeth("bone", [c + A((0.52, -0.40, -0.65)), c + A((0.24, -0.45, -2.4))], (0, -1, -0.1), 0.55, 0.14, 6) + blob("dark", c + A((0.16, 0.02, -2.42)), (0.08, 0.07, 0.10), seg=(3, 5), box=0)))
    m.joint("Jaw", "Head", c + A((0, -0.38, 0.15)))
    m.add("Jaw", limb("skin", [c + A((0, -0.55, 0.35)), c + A((0, -0.88, -0.85)), c + A((0, -0.80, -2.25))], [(0.66, 0.24), (0.52, 0.22), (0.24, 0.15)], n=8, sq=0.3) + limb("gum", [c + A((0, -0.50, 0.1)), c + A((0, -0.64, -1.8))], [(0.40, 0.07), (0.16, 0.05)], n=5, box=0) + both(teeth("bone", [c + A((0.42, -0.70, -0.65)), c + A((0.17, -0.68, -2.1))], (0, 1, 0), 0.45, 0.13, 5)) + tuft("fin", c + A((0, -0.95, -1.7)), (0, -1, 0.25), 1.2, 0.35, 0.1, thick=0.15))
    F.update(headc=c, headr=r, crown=c + A((0, 0.8, 0)), body=P[2])
    onhead(m, both(horn("horn", [(0.42, 0.55, 0.2), (0.85, 1.25, 0.85), (1.15, 1.7, 1.9)], 0.20, 0.03, n=6, mid=1) + horn("horn", [(0.82, 1.2, 0.8), (1.35, 1.75, 0.7), (1.5, 2.35, 0.9)], 0.13, 0.02, n=5, mid=1, box=0.1) + horn("horn", [(1.0, 1.5, 1.4), (0.9, 2.2, 1.55), (1.05, 2.75, 1.8)], 0.11, 0.02, n=5, mid=1, box=0.1)))
    for s, J in ((1, "Pulse1"), (-1, "Pulse2")):
        p = c + A((s * 0.80, 0.0, 0.35))
        m.joint(J, "Head", p)
        g = join([plate("fin2" if q % 2 else "fin", [(0, -0.20), (1.25, -0.34), (2.5 - 0.16 * abs(q - 2) * 2, 0.0), (1.25, 0.34), (0, 0.20)], (0, 0, 0), (cs(62 - 31 * q), sn(62 - 31 * q), 0.42), (-sn(62 - 31 * q), cs(62 - 31 * q), 0), 0.04, 0.04, edge="glow", edge_w=0.045, box=0.3) for q in range(5)]) + join([limb("horn", [(0, 0, 0), A((cs(62 - 31 * q), sn(62 - 31 * q), 0.42)) * 2.45], [0.09, 0.02], n=4, box=0) for q in range(5)])
        m.add(J, (g if s > 0 else g.mirror()).move(p), gear=True)
        g = join([tuft("glow", A((cs(62 - 31 * q), sn(62 - 31 * q), 0.42)) * 1.5, (cs(62 - 31 * q), sn(62 - 31 * q), 0.5), 1.9, 0.4, 0.1, thick=0.2) for q in range(5)])
        m.add(J, (g if s > 0 else g.mirror()).move(p), gear=True, phase=2)
    onhead(m, join([spike("glow", (0, 0.65, 0.1 + 0.3 * i), (0, 2.1 - 0.15 * i, 0.5 + 0.5 * i), 0.2, n=4, flat=1.6, box=0) for i in range(4)]), phase=2)
    return colossus(m)
