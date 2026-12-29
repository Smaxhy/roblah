"""the rest of the later places (Games/BitLeveling/DungeonPlaces), boss and mid-boss, and the three trials:
until now each of these stood there as its ordinary kind with a hat on"""
from mk_boss import *  # noqa: F401,F403
from mk_boss import A, G, K, W, X, math, np
from mk_fam_boss3 import key
from mk_fam_boss4 import design
from mk_fam_boss8 import UP, base, bulbs, cannon, face_, gores  # noqa: F401
from mk_fam_kin2 import OVAL, both_, cog, orrery, slit
import mk_kinds as mk


def apple(slot, p, r, stalk="wood", leaf="leaf"):
    p = A(p)
    return blob(slot, p, (r, r * 0.92, r), seg=(5, 8), k=2.2, box=0.5) + limb(stalk, [p + A((0, r * 0.8, 0)), p + A((r * 0.12, r * 1.25, 0))], r * 0.10, n=4, box=0) + tuft(leaf, p + A((r * 0.08, r * 0.95, 0)), (1, 0.5, 0.2), r * 0.8, r * 0.4, 0.1, thick=0.2)


def crownring(slot, p, r, h, n=7, gem_=None, t=0.05, R=None):
    """a plain gold crown, its band's middle at p"""
    g = band(slot, (0, 0, 0), r, r, h * 0.5, t, n=max(9, n), sq=0, box=0.4)
    for i in range(n):
        a = 360 / n * i
        g = g + spike(slot, (sn(a) * r, h * 0.15, -cs(a) * r), (sn(a) * r * 1.12, h, -cs(a) * r * 1.12), r * 0.20, n=4, flat=0.5, box=0.1)
        if gem_ and i % 2 == 0:
            g = g + blob(gem_, (sn(a) * r * 1.08, 0, -cs(a) * r * 1.08), r * 0.11, seg=(3, 5), box=0)
    return (g if R is None else g.turn(R)).move(*p)


def shedslots(m, J, slots, far=None):
    """a joint's pieces made only of these slots, off it (far: only those that reach past it)"""
    m.pieces = [p for p in m.pieces if not (p[0] == J and set(p[1].s) <= set(slots) and (far is None or far(*p[1].bounds())))]
    return m


# ── the windfall orchard ─────────────────────────────────────────────────────
@design("tb_orchard")
def _(k):
    """Old Russet: an apple tree has taken root in him"""
    m = body(k, bark=(112, 78, 52), leaf=(96, 138, 62), leaf2=(138, 168, 72), apple=(206, 52, 44), moss=(112, 136, 74), glow=(255, 214, 110), bone=(244, 230, 196), wood=(90, 62, 44), blossom=(255, 214, 224))
    broad(m, 1.28, 1.05, 1.12)
    t = trunk(m)
    lo, hi = box(m, t)
    b = A((0, hi[1] - 0.22, 0.15))
    m.add(t, limb("bark", [b, b + A((0.12, 0.70, 0.10)), b + A((-0.10, 1.35, 0.05)), b + A((0.05, 1.95, 0.15))], [0.36, 0.25, 0.22, 0.12], n=7, box=1.0) + join([limb("bark", [b + A((0, 1.2, 0.05)), b + A((sn(a) * 0.6, 1.7, cs(a) * 0.6)), b + A((sn(a) * 1.1, 2.15, cs(a) * 0.95))], [0.14, 0.10, 0.04], n=5, box=0.2) for a in (75, 190, 300)]) + join([limb("bark", [b + A((0, 0.12, 0)), b + A((sn(a) * 0.45, 0.10, cs(a) * 0.55)), b + A((sn(a) * 0.80, -0.35, cs(a) * 0.95))], [0.16, 0.12, 0.03], n=5, box=0) for a in (20, 80, 150, 215, 290, 340)]), gear=True)
    for i, (x, y, z, r) in enumerate(((0, 2.55, 0.15, 0.85), (1.05, 2.25, 0.25, 0.62), (-1.0, 2.30, 0.35, 0.66), (0.10, 2.20, -0.75, 0.60), (0.05, 2.15, 1.05, 0.62))):
        m.add(t, blob("leaf" if i % 2 else "leaf2", b + A((x, y, z)), (r, r * 0.78, r), seg=(5, 8), jag=0.13, seed=i + 2, box=0.9), gear=True)
    for i, (x, y, z) in enumerate(((0.62, 1.72, -0.72), (-0.70, 1.62, -0.45), (1.42, 1.62, 0.2), (-1.35, 1.66, 0.5), (0.05, 1.50, -1.02), (-0.35, 2.75, -0.55))):
        m.add(t, apple("apple", b + A((x, y, z)), 0.20), gear=True)
    # tusks like pruning hooks, a windfall on one of them, moss along his back
    bare(m, "Jaw")
    for s in (1, -1):
        m.add("Head", horn("bone", [A((s * 0.42, 1.52, -2.35)), A((s * 0.78, 1.50, -2.95)), A((s * 0.92, 2.15, -3.20)), A((s * 0.70, 2.70, -2.95))], 0.17, 0.02, n=7, mid=2, box=0.4), gear=True)
    m.add("Head", apple("apple", (0.90, 2.12, -3.18), 0.24), gear=True)
    erupt(m, t, "moss", 9, 0.55, 0.55, "tuft", BACK, 4, phase=0, apart=0.4)
    # (hurt: he has found the golden one, and the tree flowers)
    m.add("Head", apple("glow", (0, 1.20, -3.10), 0.36), phase=2, gear=True)
    for i in range(14):
        a = 137.5 * i
        y = 1.75 + 1.35 * (i / 13)
        w = 1.55 * math.sqrt(max(0.1, 1 - ((y - 2.2) / 1.25) ** 2))
        m.add(t, (apple("glow", b + A((sn(a) * w, y, 0.15 + cs(a) * w)), 0.24) if i % 2 else blob("blossom", b + A((sn(a) * w, y, 0.15 + cs(a) * w)), 0.32, seg=(3, 6), jag=0.2, seed=i, box=0.2)), phase=2, gear=True)
    rage(m, "glow", back=None)
    return m


@design("mid_orchard")
def _(k):
    """the Orchard Keeper: shears as long as a man, a ladder on its back, and it prunes what moves"""
    m = body(k, metal=(178, 186, 196), wood=(136, 96, 60), apple=(206, 52, 44), straw=(226, 190, 104), cloth=(86, 104, 72), leaf=(96, 138, 62), glow=(255, 206, 100), rope=(196, 170, 120))
    drop(m)
    c, r, J = hr_(m)
    # the ladder
    z = 1.35
    for s in (1, -1):
        m.add("Torso", limb("wood", [(s * 0.46, 0.55, z), (s * 0.34, 7.3, z + 0.35)], [0.10, 0.09], n=6, box=0.8), gear=True)
    m.add("Torso", join([limb("wood", [(-0.44 + 0.012 * i, 1.1 + 0.68 * i, z + 0.03 * i), (0.44 - 0.012 * i, 1.1 + 0.68 * i, z + 0.03 * i)], 0.065, n=5, box=0.2) for i in range(9)]), gear=True)
    # the shears: two blades and two long handles, both hands
    S = G()
    for s in (1, -1):
        S = S + limb("wood", [(s * 0.40, -1.5, 0), (s * 0.22, -0.6, 0), (0, 0.15, 0)], [0.08, 0.09, 0.08], n=6, box=0.5) + plate("metal", [(-0.12 * s, 0), (0.12 * s, -0.05), (0.42 * s, 0.75), (0.36 * s, 1.55), (0.06 * s, 2.25), (0.10 * s, 1.1)], (0, 0.15, 0.04 * s), (1, 0, 0), UP, 0.05, 0.05, edge="edge", edge_w=0.07, box=0.9)
    S = S + blob("trim", (0, 0.15, 0), 0.14, seg=(4, 7), box=0)
    hold(m, S.scale(1.15), tilt=38)
    q = m.F["hand"] * A((-1, 1, 1)) + A((-0.05, -0.55, -0.1))
    m.add("ForeL", lathe("rope", [(-0.40, 0.34), (-0.05, 0.50), (0.05, 0.52)], n=10, at=q, box=0.6) + ring("wood", q + A((0, 0.05, 0)), 0.51, 0.05, n=10, box=0) + ring("wood", q + A((0, 0.12, 0)), 0.46, 0.04, n=12, axis=(0, 0, 1), box=0, arc=(-90, 90)) + join([apple("apple", q + A((sn(120 * i) * 0.24, 0.14, cs(120 * i) * 0.24)), 0.22) for i in range(3)]), gear=True)
    # a wide straw hat with a bird that has given up being afraid
    onhead(m, lathe("straw", [(0.62, 1.35), (0.70, 1.38), (0.78, 0.78), (1.10, 0.66), (1.16, 0.2)], n=12, box=1.0) + lathe("cloth", [(0.77, 0.80), (0.90, 0.75)], n=12, box=0))
    p = c + A((0.55 * r, 1.12 * r, 0))
    m.add(J, blob("dark", p + A((0, 0.22, 0)), (0.20, 0.22, 0.34), seg=(4, 7), box=0.3) + blob("dark", p + A((0, 0.46, -0.26)), 0.16, seg=(4, 6), box=0) + spike("straw", p + A((0, 0.45, -0.38)), p + A((0, 0.40, -0.66)), 0.06, n=4, box=0) + tuft("dark", p + A((0, 0.22, 0.25)), (0, 0.1, 1), 0.5, 0.22, 0.05, thick=0.2), gear=True)
    erupt(m, "Torso", "leaf", 7, 0.8, 0.5, "tuft", BACK, 3, phase=2)
    m.add(J, join([X.fire(c + A((sn(a) * r * 0.75, r * 0.85, -cs(a) * r * 0.70)), 1.2 + 0.3 * (i % 2), 0.36, 4, slot="glow", core="flame2") for i, a in enumerate(range(0, 360, 60))]), phase=2, gear=True)
    rage(m, "glow", back=None)
    return m


# ── the giant's pantry ───────────────────────────────────────────────────────
@design("tb_pantry")
def _(k):
    """the Larder King: as round as his cheese, crowned with the forks"""
    m = body(k, cheese=(246, 196, 88), cheese2=(214, 150, 58), rind=(190, 70, 52), metal=(204, 210, 220), check=(196, 58, 56), white=(246, 240, 226), glassw=(206, 226, 226), jam=(186, 34, 58), glow=(255, 214, 120), bread=(206, 146, 84), trim=(240, 196, 92), leaf=(110, 150, 74))
    broad(m, 1.75, 1.12, 1.42)
    t = trunk(m)
    lo, hi = box(m, t)
    c, r, J = hr_(m)
    # forks for a crown, a napkin for a mantle
    F = band("metal", (0, 0.62, 0.1), 0.80, 0.80, 0.26, 0.06, n=11, sq=0, box=0.5)
    for i in range(7):
        a = 360 / 7 * i
        b, d = A((sn(a) * 0.80, 0.70, 0.1 - cs(a) * 0.80)), A((sn(a) * 0.22, 1, -cs(a) * 0.22))
        u = A((cs(a), 0, sn(a)))
        F = F + limb("metal", [b, b + d * 0.62], 0.07, n=4, sq=0.4, box=0.1) + limb("metal", [b + d * 0.62 - u * 0.17, b + d * 0.62 + u * 0.17], 0.06, n=4, box=0) + join([limb("metal", [b + d * 0.62 + u * q, b + d * 1.15 + u * q], [0.05, 0.02], n=4, box=0) for q in (-0.15, 0, 0.15)])
    onhead(m, F.scale(1.25))
    n = A((0, hi[1] - 0.35, lo[2] + 0.55))
    for i in range(9):
        a = -112 + 28 * i
        m.add(t, plate("check" if i % 2 else "white", [(-0.24, 0), (0.24, 0), (0.34, -0.62), (0, -1.02), (-0.34, -0.62)], n + A((sn(a) * 0.62, 0.05, 0.40 - cs(a) * 0.45)), (cs(a), 0, sn(a)), unit(A((-sn(a) * 0.75, 1, cs(a) * 0.55))), 0.04, 0.02, box=0.2), gear=True)
    # his larder, on his back: a wheel of cheese, a jar, a loaf, a string of something
    b = A((0, hi[1] - 0.10, 0.45))
    m.add(t, lathe("cheese", [(-0.30, 0.86), (-0.24, 0.92), (0.24, 0.92), (0.30, 0.86)], n=14, R=euler(z=78, x=8), at=b + A((-0.35, 0.70, 0.10)), box=1.0) + lathe("rind", [(-0.18, 0.94), (0.18, 0.94)], n=14, R=euler(z=78, x=8), at=b + A((-0.35, 0.70, 0.10)), box=0) + join([blob("cheese2", b + A((-0.66, 0.70 + y, 0.10 + z)), 0.12, seg=(3, 6), box=0) for y, z in ((0.35, 0.2), (-0.1, -0.4), (0.0, 0.45), (0.5, -0.3))]), gear=True)
    m.add(t, lathe("glassw", [(0, 0.38), (0.10, 0.42), (0.70, 0.42), (0.82, 0.32)], n=10, at=b + A((0.62, 0.05, -0.25)), R=rotm("z", -14), box=0.8) + lathe("jam", [(0.04, 0.435), (0.56, 0.435)], n=10, at=b + A((0.62, 0.05, -0.25)), R=rotm("z", -14), box=0) + gores(("check", "white"), (0.62 + 0.24, b[1] + 0.93, b[2] - 0.25), 0.02, 0.46, 0.10, 8, 0.14, box_=0.1) + limb("bread", [b + A((0.75, 0.10, 0.15)), b + A((0.95, 0.95, 0.75)), b + A((1.00, 1.85, 1.25))], [0.20, 0.27, 0.12], n=7, box=0.6), gear=True)
    for i in range(5):
        p = lerp(b + A((-0.95, 0.15, 0.55)), b + A((0.95, 0.15, 0.75)), i / 4) - A((0, 0.32 * math.sin(math.pi * i / 4), 0))
        m.add(t, limb("rind", [p - A((0.20, 0, 0)), p, p + A((0.20, 0, 0))], [0.05, 0.13, 0.05], n=6, box=0.1), gear=True)
    # (hurt: the shelf has come down on him, jam and all)
    erupt(m, t, "glow", 8, 0.9, 0.30, "fire", BACK, 3)
    for i, (p, d) in enumerate(skin(m, t, 9, lambda p, d: 0.7 + d[1], 5, 0.5)):
        m.add(t, blob("jam", p, (0.34, 0.10, 0.34), seg=(3, 7), jag=0.15, seed=i, R=basis(d), box=0.1), phase=2, gear=True)
    rage(m, "glow", back=None, crack=False)
    return m


@design("mid_pantry")
def _(k):
    """the Jam Thing: still half in its jar"""
    m = body(k, skin=(198, 30, 62), gel=(226, 58, 86), glassw=(214, 234, 236), white=(248, 242, 226), check=(206, 60, 58), leaf=(96, 146, 66), seed_=(255, 220, 140), metal=(206, 212, 222), glow=(255, 206, 110), berry=(230, 46, 60), bread=(214, 156, 92), ink=(120, 26, 40))
    m.clear["glassw"] = 0.5
    t = trunk(m)
    m.pieces = [p for p in m.pieces if not set(p[1].s) <= {"bone", "leaf"}]
    # the broken jar round it, its label, the cloth lid pushed up on top of its head
    n = 13
    for i in range(n):
        a = 360 / n * i
        h_ = 1.35 + 0.95 * abs(sn(a * 1.7 + 20))
        w = 2.12 * math.tan(math.radians(180 / n)) * 1.05
        m.add(t, plate("glassw", [(-w, 0.05), (w, 0.05), (w, h_), (w * 0.2, h_ + 0.42), (-w, h_ - 0.15)], (sn(a) * 2.12, 0, 0.1 - cs(a) * 2.12), (cs(a), 0, sn(a)), UP, 0.05, 0.02, box=0.5), gear=True)
    m.add(t, ring("glassw", (0, 0.12, 0.1), 2.15, 0.12, n=16, box=0.2), gear=True)
    m.add(t, plate("white", [(-0.72, -0.42), (0.72, -0.42), (0.80, 0), (0.72, 0.42), (-0.72, 0.42), (-0.80, 0)], (0, 0.72, -2.10), (1, 0, 0), UP, 0.05, 0.03, edge="check", edge_w=0.07, box=0.2) + apple("berry", (-0.36, 0.70, -2.20), 0.17, "leaf") + join([limb("ink", [(0.0, 0.86 - 0.15 * i, -2.19), (0.52 - 0.1 * i, 0.86 - 0.15 * i, -2.19)], 0.028, n=4, sq=0, box=0) for i in range(3)]), gear=True)
    m.add(t, gores(("check", "white"), (0, 2.62, 0.1), 0.05, 1.35, 0.22, 14, 0.34, box_=0.5) + ring("seed_", (0, 2.40, 0.1), 1.33, 0.055, n=16, box=0) + blob("leaf", (0, 2.72, 0.1), 0.16, seg=(3, 6), box=0), gear=True)
    # a spoon that went in and never came out; toast; strawberries
    m.add(t, limb("metal", [(1.1, 1.6, 0.5), (1.55, 3.0, 0.85), (1.75, 3.7, 1.0)], [0.08, 0.10, 0.14], n=6, box=0.6) + blob("metal", (1.88, 4.05, 1.07), (0.34, 0.50, 0.14), seg=(4, 9), R=rotm("z", -16), box=0.3), gear=True)
    m.add(t, block("bread", (-1.15, 2.05, -0.55), (0.95, 0.95, 0.22), 0.12, euler(z=24, x=-20), box=0.4), gear=True)
    for i, (x, y, z) in enumerate(((-0.75, 1.9, 0.95), (0.80, 2.05, -0.75), (0.25, 1.55, -1.45))):
        p = A((x, y, z))
        m.add(t, spike("berry", p + A((0, 0.20, 0)), p - A((0, 0.38, 0)), 0.32, n=8, box=0.3) + blob("berry", p + A((0, 0.18, 0)), (0.33, 0.20, 0.33), seg=(4, 8), box=0) + join([tuft("leaf", p + A((0, 0.34, 0)), (sn(q), 0.2, cs(q)), 0.34, 0.14, 0.1, thick=0.2) for q in range(0, 360, 72)]), gear=True)
    # (hurt: it boils)
    for i in range(9):
        a = 40 * i
        w = 1.0 + 0.5 * (i % 3) / 2
        m.add(t, blob("glow", (sn(a) * w, 1.95 + 0.22 * (i % 3), 0.1 - cs(a) * w), 0.20 + 0.09 * (i % 3), seg=(4, 7), box=0.2), phase=2, gear=True)
    m.add(t, join([X.fire((sn(a) * 1.9, 0.6, 0.1 - cs(a) * 1.9), 1.5, 0.42, 4, slot="glow", core="seed_") for a in range(20, 380, 60)]), phase=2, gear=True)
    return m


# ── the lost luggage hall ────────────────────────────────────────────────────
@design("tb_luggage")
def _(k):
    """Unclaimed Item No. 9: a steamer trunk, and something in it wearing everyone's clothes"""
    m = mk.new(dict(k, id=k["boss"]["kind"]), hide=(140, 82, 52), hide2=(104, 58, 40), strap=(62, 40, 34), trim=(232, 186, 88), gum=(150, 40, 54), bone=(246, 236, 210), dark=(26, 18, 24), shirt=(226, 226, 232), shirt2=(110, 140, 176), tie=(200, 52, 54), glow=(255, 222, 130), glove=(236, 222, 196), tag=(244, 226, 176), cloth=(70, 92, 78), green=(74, 124, 108), ink=(110, 40, 40))
    m.id, m.kind = k["id"], k
    b = A((0, 1.05, 0))
    m.joint("Body", None, b)
    w, d, h_ = 1.85, 0.85, 1.35
    m.add("Body", block("hide", (0, 0.35 + h_ / 2, 0), (2 * w, h_, 2 * d), 0.10, box=1.4) + block("dark", (0, 0.36 + h_, 0), (2 * w - 0.25, 0.08, 2 * d - 0.25), 0.02, box=0))
    ly = 0.35 + h_
    m.joint("Lid", "Body", A((0, ly, d)))
    o = lambda g: g.turn(rotm("x", 30), at=(0, ly, d))  # noqa: E731  (ajar)
    m.add("Lid", o(block("hide", (0, ly + 0.42, 0), (2 * w, 0.78, 2 * d), 0.12, box=1.2) + block("gum", (0, ly + 0.04, -0.02), (2 * w - 0.25, 0.10, 2 * d - 0.25), 0.02, box=0)))
    for x in (-1.05, 1.05):
        m.add("Body", block("strap", (x, 0.35 + h_ / 2, 0), (0.30, h_ + 0.06, 2 * d + 0.10), 0.03, box=0), gear=True)
        m.add("Lid", o(block("strap", (x, ly + 0.42, 0), (0.30, 0.86, 2 * d + 0.10), 0.03, box=0) + block("trim", (x, ly + 0.16, -d - 0.08), (0.36, 0.30, 0.08), 0.03, box=0)), gear=True, until=2)
        m.add("Body", tuft("strap", (x, 0.35 + h_ - 0.15, -d - 0.06), (0.08 * x, -1, -0.2), 0.95, 0.24, 0.0, thick=0.15), gear=True)
    for s in (1, -1):
        for q in (1, -1):
            m.add("Body", block("trim", (s * (w - 0.10), 0.47, q * (d - 0.10)), (0.36, 0.34, 0.36), 0.06, box=0) + block("trim", (s * (w - 0.10), ly - 0.14, q * (d - 0.10)), (0.36, 0.28, 0.36), 0.06, box=0), gear=True)
            m.add("Lid", o(block("trim", (s * (w - 0.10), ly + 0.68, q * (d - 0.10)), (0.36, 0.34, 0.36), 0.06, box=0)), gear=True)
    m.add("Lid", o(limb("strap", [(-0.5, ly + 0.80, 0), (-0.38, ly + 1.08, 0), (0.38, ly + 1.08, 0), (0.5, ly + 0.80, 0)], 0.09, n=6, box=0.2) + block("green", (0.35, ly + 0.42, -d - 0.03), (0.80, 0.42, 0.05), 0.03, rotm("z", 9), box=0) + block("tag", (-0.42, ly + 0.46, -d - 0.03), (0.52, 0.46, 0.05), 0.03, rotm("z", -12), box=0)), gear=True)
    # teeth where the clasps should be, a tongue that was a tie, eyes at the back of the dark
    m.add("Lid", o(teeth("bone", [(-w + 0.2, ly + 0.03, -d + 0.03), (0, ly + 0.03, -d - 0.03), (w - 0.2, ly + 0.03, -d + 0.03)], (0, -1, 0), 0.52, 0.30, 10)))
    m.add("Body", teeth("bone", [(-w + 0.2, ly - 0.02, -d + 0.05), (0, ly - 0.02, -d - 0.02), (w - 0.2, ly - 0.02, -d + 0.05)], (0, 1, 0), 0.42, 0.28, 11))
    m.add("Body", limb("tie", [(0.1, ly + 0.10, 0.1), (0.15, ly + 0.22, -d - 0.05), (0.25, ly - 0.45, -d - 0.45), (0.35, ly - 1.05, -d - 0.55)], [(0.30, 0.05), (0.34, 0.06), (0.36, 0.05), (0.42, 0.04)], n=6, sq=0, box=0.5) + spike("tie", (0.35, ly - 1.0, -d - 0.55), (0.40, ly - 1.48, -d - 0.50), 0.36, n=4, flat=0.15, box=0) + join([limb("bone", [(0.0 + 0.10 * i, ly - 0.25 - 0.35 * i, -d - 0.40 - 0.05 * i), (0.42 + 0.10 * i, ly - 0.05 - 0.35 * i, -d - 0.38 - 0.05 * i)], 0.035, n=4, sq=0, box=0) for i in range(3)]))
    for x, y, r in ((-0.55, 0.42, 0.20), (0.45, 0.50, 0.25), (-0.05, 0.62, 0.13), (1.05, 0.38, 0.12), (-1.10, 0.40, 0.14)):
        m.add("Body", blob("eye", (x, ly + y * 0.8, 0.25), (r, r * 0.85, r * 0.5), seg=(4, 8), box=0.1) + blob("dark", (x, ly + y * 0.8, 0.25 - r * 0.45), (r * 0.25, r * 0.6, r * 0.2), seg=(3, 5), box=0))
    # two arms made of shirts, in gloves nobody claimed
    s0 = A((w - 0.20, ly + 0.10, -0.25))
    m.jpair("Arm", "Body", s0)
    e, g = s0 + A((0.85, 0.25, -0.15)), s0 + A((1.15, -1.05, -0.60))
    for s, sl in (("R", "shirt"), ("L", "shirt2")):
        q = 1 if s == "R" else -1
        T = limb(sl, [s0, e, lerp(e, g, 0.6), g], [0.24, 0.30, 0.24, 0.32], n=8, cap=(0.4, 0.0), box=0.8) + band("trim" if s == "R" else "tie", lerp(e, g, 0.95), 0.31, 0.31, 0.16, 0.04, n=8, sq=0, box=0) + blob("glove", g + A((0, -0.20, -0.05)), (0.25, 0.28, 0.24), seg=(4, 8), box=0.5) + join([limb("glove", [g + A((0.13 * (i - 1.5), -0.38, -0.10)), g + A((0.17 * (i - 1.5), -0.72, -0.20)), g + A((0.15 * (i - 1.5), -0.92, -0.05))], [0.08, 0.075, 0.03], n=5, box=0.1) for i in range(4)])
        m.add("Arm" + s, T if q > 0 else T.mirror())
    # on top of it, everything it has eaten: a hat box, a case, an umbrella
    m.add("Lid", o(block("green", (-0.75, ly + 1.10, 0.05), (1.25, 0.62, 1.05), 0.07, rotm("y", 12), box=0.8) + block("trim", (-0.75, ly + 1.10, -0.50), (0.30, 0.16, 0.06), 0.02, rotm("y", 12), box=0) + lathe("shirt2", [(0, 0.46), (0.50, 0.46), (0.52, 0.52), (0.70, 0.52), (0.72, 0.2)], n=12, at=(0.85, ly + 0.80, 0.05), box=0.7) + limb("dark", [(-0.95, ly + 1.45, 0.35), (0.65, ly + 2.35, 0.55)], [0.13, 0.05], n=7, box=0.5) + limb("strap", [(-0.95, ly + 1.45, 0.35), (-1.30, ly + 1.25, 0.31), (-1.42, ly + 1.45, 0.30)], 0.05, n=5, box=0.1)), gear=True)
    t = A((-1.45, ly - 0.25, -d - 0.10))
    m.joint("Sway1", "Body", t)
    m.add("Sway1", limb("strap", [t, t - A((0, 0.28, 0))], 0.025, n=4, sq=0, box=0) + plate("tag", [(-0.22, 0), (0, 0.14), (0.22, 0), (0.22, -0.62), (-0.22, -0.62)], t - A((0, 0.38, 0)), (1, 0, 0), UP, 0.03, 0.02, box=0.2) + ring("ink", t - A((0, 0.58, 0.05)), 0.10, 0.03, n=8, axis=(0, 0, 1), box=0) + limb("ink", [t + A((0.10, -0.60, -0.05)), t + A((0.04, -0.88, -0.05))], 0.03, n=4, box=0), gear=True)
    for s, z in ((1, -0.45), (-1, -0.45), (1, 0.50), (-1, 0.50)):
        J = "Leg%s%d" % ("R" if s > 0 else "L", 1 if z < 0 else 2)
        p = A((s * 1.35, 0.42, z))
        m.joint(J, "Body", p)
        m.add(J, limb("trim", [p, p - A((0, 0.18, 0))], [0.16, 0.13], n=6, box=0.5) + blob("bone", p + A((0, -0.27, -0.08)), (0.26, 0.15, 0.34), seg=(4, 7), box=0.6) + join([spike("bone", p + A((0.13 * q, -0.31, -0.34)), p + A((0.16 * q, -0.40, -0.62)), 0.07, n=4, box=0) for q in (-1, 0, 1)]))
    m.F.update(headc=A((0, ly + 0.4, -0.2)), headr=0.9, grip=g + A((0, -0.3, 0)), hand=g + A((0, -0.3, 0)), armJ="Arm", handJ="Arm")
    # (hurt: the straps are off: more of it comes out than went in)
    for i in range(7):
        a = -78 + 26 * i
        p = A((sn(a) * 1.1, ly + 0.25, 0.25))
        q = p + A((sn(a) * 1.0, 1.35 + 0.35 * (i % 2), -0.45))
        e2 = q + A((sn(a) * 0.55, -0.25 + 0.5 * (i % 2), -0.85))
        m.add("Body", limb(("shirt", "tie", "shirt2")[i % 3], [p, q, e2], [0.13, 0.17, 0.19], n=6, cap=(0.4, 0), box=0.4) + blob("glove", e2 + unit(e2 - q) * 0.14, 0.17, seg=(4, 6), box=0.2), phase=2, gear=True)
    m.add("Body", join([X.fire((-1.2 + 0.4 * i, ly + 0.15, 0.1), 1.0 + 0.3 * (i % 2), 0.34, 3, slot="glow", core="bone") for i in range(7)]), phase=2, gear=True)
    return m


@design("mid_luggage")
def _(k):
    """the Porter: a pillbox cap under a tower of other people's things"""
    m = body(k, torso=(150, 40, 48), sleeve=(150, 40, 48), legs=(44, 44, 58), trim=(240, 196, 92), hide=(146, 92, 58), green=(70, 120, 108), blue=(72, 100, 150), cream=(236, 222, 190), strap=(62, 42, 36), metal=(176, 182, 194), glow=(255, 224, 130), foot=(34, 30, 36))
    drop(m)
    bare(m)
    c, r, J = hr_(m)
    onhead(m, lathe("torso", [(0.55, 0.84), (1.15, 0.80), (1.20, 0.3)], n=11, box=0.6) + lathe("trim", [(0.58, 0.88), (0.74, 0.87)], n=11, box=0) + limb("strap", [(-0.86, 0.6, -0.1), (-0.70, -0.55, -0.55), (0, -0.95, -0.72), (0.70, -0.55, -0.55), (0.86, 0.6, -0.1)], 0.05, n=4, sq=0, box=0) + blob("trim", (0, 0.86, -0.84), (0.16, 0.16, 0.06), seg=(3, 6), box=0))
    for s in (1, -1):
        for i in range(4):
            m.add("Torso", blob("trim", (s * 0.28, 3.55 - 0.34 * i, -0.62), 0.09, seg=(3, 6), box=0), gear=True)

    def case(sl, p, w, h_, d, a=0, tag=False):
        R = rotm("y", a)
        g = block(sl, (0, 0, 0), (w, h_, d), 0.07, box=1.0) + both_(lambda s: block("strap", (s * w * 0.28, 0, 0), (0.14, h_ + 0.05, d + 0.06), 0.02, box=0) + block("trim", (s * (w / 2 - 0.08), h_ / 2 - 0.08, -d / 2 + 0.06), (0.22, 0.20, 0.20), 0.03, box=0) + block("trim", (s * (w / 2 - 0.08), -h_ / 2 + 0.08, -d / 2 + 0.06), (0.22, 0.20, 0.20), 0.03, box=0)) + limb("strap", [(-0.20, h_ / 2, 0), (-0.14, h_ / 2 + 0.16, 0), (0.14, h_ / 2 + 0.16, 0), (0.20, h_ / 2, 0)], 0.045, n=5, box=0)
        if tag:
            g = g + block("cream", (0.05, 0.05, -d / 2 - 0.02), (0.42, 0.30, 0.04), 0.02, rotm("z", 10), box=0)
        return g.turn(R).move(*p)

    y, z = 1.7, 1.05
    m.add("Torso", limb("metal", [(-0.62, 0.55, 0.75), (-0.62, 6.1, 1.25)], 0.06, n=5, box=0.3) + limb("metal", [(0.62, 0.55, 0.75), (0.62, 6.1, 1.25)], 0.06, n=5, box=0.3) + block("metal", (0, 1.30, 1.15), (1.5, 0.10, 0.95), 0.02, box=0.3), gear=True)
    for i, (sl, w, h_, d, a, x) in enumerate((("hide", 2.0, 1.05, 0.90, 3, 0), ("green", 1.75, 0.80, 0.85, -8, 0.1), ("blue", 1.95, 0.95, 0.80, 6, -0.12), ("cream", 1.5, 0.62, 0.75, -12, 0.15), ("hide", 1.25, 0.72, 0.65, 16, -0.05))):
        m.add("Torso", case(sl, (x, y + h_ / 2, z + 0.14 + 0.06 * i), w, h_, d, a, i % 2 == 0), gear=True)
        y += h_ + 0.03
    m.add("Torso", lathe("torso", [(0, 0.42), (0.42, 0.42), (0.44, 0.48), (0.60, 0.48), (0.62, 0.1)], n=11, at=(0.05, y, z + 0.4), box=0.5) + limb("strap", [(-1.05, 1.5, 0.75), (-0.4, 4.4, 0.70), (0.55, y - 0.2, 1.05)], 0.05, n=4, box=0), gear=True)
    g = m.F["grip"]
    m.add("ForeR", case("green", g + A((0.05, -0.62, -0.05)), 0.55, 0.85, 1.35, 0, False), gear=True)
    m.add("ForeL", case("hide", g * A((-1, 1, 1)) + A((-0.05, -0.55, -0.05)), 0.55, 0.72, 1.20, 0, False), gear=True)
    # (hurt: the tower has come open)
    for i in range(8):
        a = -84 + 24 * i
        m.add("Torso", limb(("glow", "cream", "blue")[i % 3], [(sn(a) * 0.8, 3.4 + 0.35 * i, 1.0), (sn(a) * 1.9, 4.2 + 0.40 * i, 0.8), (sn(a) * 2.4, 3.6 + 0.40 * i, 0.3)], [(0.20, 0.05), (0.26, 0.05), (0.10, 0.03)], n=5, sq=0, box=0.3), phase=2, gear=True)
    m.add("Torso", join([X.fire((sn(a) * 0.7, y - 0.2, 1.4 + cs(a) * 0.4), 1.5, 0.42, 4, slot="glow", core="cream") for a in range(0, 360, 90)]), phase=2, gear=True)
    rage(m, "glow", back=None)
    return m


# ── the lily ponds ───────────────────────────────────────────────────────────
def lily(p, r, slot="petal", core="glow", rows=2):
    p = A(p)
    g = G()
    for q in range(rows):
        n = 9 - 2 * q
        for i in range(n):
            a = 360 / n * i + 20 * q
            up = 0.45 + 0.75 * q
            g = g + tuft(slot, p + A((0, 0.04 * r * q, 0)), (sn(a), up, -cs(a)), r * (1.0 - 0.18 * q), r * 0.42, -0.15, thick=0.22)
    return g + blob(core, p + A((0, 0.22 * r, 0)), (0.20 * r, 0.24 * r, 0.20 * r), seg=(4, 7), box=0.2)


def pad(slot, p, r, R=None, t=0.05):
    o = [(sn(a) * r, cs(a) * r) for a in range(14, 347, 24)] + [(0, 0.08 * r)]
    R = np.eye(3) if R is None else R
    return plate(slot, o, p, R @ A((1, 0, 0)), R @ A((0, 0, 1)), t, 0.03, box=0.5, crown=-0.03)


@design("tb_lilypond")
def _(k):
    """Grandfather Croak: eyebrows, a beard of weed, and the pond's best lily for a hat"""
    m = body(k, petal=(250, 170, 200), pad_=(84, 140, 76), leaf=(92, 126, 66), white=(236, 238, 226), reed=(126, 144, 76), seedh=(112, 70, 46), glow=(255, 236, 150), throat=(236, 220, 150), stone=(150, 156, 150), lamp=(255, 226, 140))
    m.glow |= {"lamp"}
    m.clear["throat"] = 0.15
    broad(m, 1.12, 1.0, 1.06)
    t = trunk(m)
    c, r, J = hr_(m)
    lo, hi = box(m, t)
    bare(m)
    hl, hh = box(m, J)
    top = A((0, hh[1] - 0.12, (hl[2] + hh[2]) / 2 + 0.10))
    m.add(J, pad("pad_", top + A((0, 0.10, 0)), 1.45, euler(x=6, z=-5)) + lily(top + A((0.12, 0.12, 0.05)), 1.05), gear=True)
    for s in (1, -1):  # (eyebrows, barbels, cheeks)
        m.add(J, limb("white", [A((s * 0.30, hh[1] - 0.25, hl[2] + 0.40)), A((s * 0.85, hh[1] + 0.05, hl[2] + 0.32)), A((s * 1.45, hh[1] - 0.45, hl[2] + 0.42)), A((s * 1.62, hh[1] - 1.05, hl[2] + 0.45))], [0.09, 0.17, 0.12, 0.02], n=6, box=0.2) + limb("white", [A((s * 0.25, c[1] - 0.18, hl[2] + 0.02)), A((s * 0.95, c[1] - 0.10, hl[2] - 0.10)), A((s * 1.35, c[1] - 0.75, hl[2] - 0.05))], [0.06, 0.09, 0.02], n=5, box=0.1), gear=True)
    jw = "Jaw" if "Jaw" in m.joints else J
    jl, jh = box(m, jw)
    for i in range(9):
        x = -0.92 + 0.23 * i
        m.add(jw, tuft("leaf" if i % 2 else "white", (x, jl[1] + 0.12, jl[2] + 0.30 + 0.12 * abs(x)), (x * 0.25, -1, -0.15), 0.75 + 0.35 * (4 - abs(i - 4)) / 4, 0.26, 0.05, thick=0.35), gear=True)
    # his back is a garden: bulrushes, a stone lantern, small pads with small frogs on them
    b = A((0, hi[1] - 0.18, hi[2] * 0.45))
    for i, (x, z, h_) in enumerate(((-0.75, 0.1, 1.9), (-0.50, 0.45, 2.4), (-0.95, 0.40, 1.5), (0.85, 0.50, 2.0), (0.62, 0.20, 1.4))):
        p = b + A((x, -0.05, z))
        m.add(t, limb("reed", [p, p + A((x * 0.15, h_, 0.1))], [0.05, 0.035], n=5, box=0.1) + limb("seedh", [p + A((x * 0.11, h_ * 0.72, 0.075)), p + A((x * 0.15, h_ * 0.98, 0.1))], 0.12, n=7, box=0.4) + tuft("reed", p, (x * 0.6, 1, 0.2), h_ * 0.7, 0.16, 0.2, thick=0.2), gear=True)
    q = b + A((0.10, 0, 0.15))
    m.add(t, block("stone", q + A((0, 0.05, 0)), (0.75, 0.24, 0.75), 0.06, box=0.4) + limb("stone", [q, q + A((0, 0.62, 0))], 0.15, n=6, box=0.3) + block("stone", q + A((0, 0.70, 0)), (0.62, 0.14, 0.62), 0.04, box=0.2) + block("lamp", q + A((0, 0.92, 0)), (0.38, 0.34, 0.38), 0.04, box=0.2) + lathe("stone", [(1.08, 0.62), (1.16, 0.60), (1.42, 0.12), (1.62, 0.10), (1.68, 0.02)], n=6, at=q, box=0.6), gear=True)
    for i, (p, d) in enumerate(skin(m, t, 5, lambda p, d: d[1] * 0.6 + abs(d[0]) * 0.6, 5, 0.75)):
        m.add(t, pad("pad_", p + d * 0.05, 0.45, basis(d)) + (lily(p + d * 0.06, 0.34, rows=1) if i % 2 else G()), gear=True)
    # (hurt: his throat fills until it lights the pond)
    p = A((0, jl[1] - 0.15, jl[2] + 0.72))
    m.add(jw, blob("glow", p, (1.12, 0.92, 0.85), seg=(6, 12), box=0.6) + join([limb("leaf", [p + A((sn(a) * 1.05, 0.55, -0.42)), p + A((sn(a) * 1.12, 0, -0.72)), p + A((sn(a) * 0.7, -0.72, -0.50))], [0.02, 0.05, 0.02], n=4, sq=0, box=0) for a in (-50, -20, 20, 50)]), phase=2, gear=True)
    for i in range(6):
        a = 60 * i
        m.add(t, blob("glow", (sn(a) * 1.75, hi[1] + 0.35 + 0.35 * (i % 3), cs(a) * 1.5), 0.17 + 0.05 * (i % 2), seg=(4, 6), box=0.1), phase=2, gear=True)
    return m


@design("mid_lilypond")
def _(k):
    """the Heron's Regret: the heron is still trying to walk away"""
    m = body(k, skin=(112, 132, 84), skin2=(214, 206, 150), feather=(182, 198, 214), feather2=(96, 116, 142), beak=(240, 178, 74), leg=(224, 172, 84), petal=(250, 176, 204), pad_=(84, 140, 76), glow=(255, 236, 150), white=(240, 244, 248))
    m.scaled(1.15)
    m.F["headc"], m.F["headr"] = m.F["headc"] * 1.15, m.F["headr"] * 1.15
    m.shift(1.55)
    c = A(m.F["headc"]) + A((0, 1.55, 0))
    m.F["headc"] = c
    r = m.F["headr"]
    t = trunk(m)
    # a heron's two long legs under a fish: it swallowed it from the wrong end
    for s in (1, -1):
        J = "Leg" + ("R" if s > 0 else "L")
        h = A((s * 0.42, 2.0, 0.15))
        kn, an = A((s * 0.55, 1.05, 0.42)), A((s * 0.50, 0.10, 0.02))
        m.joint(J, None, h)
        m.add(J, limb("feather", [h + A((0, 0.25, 0)), lerp(h, kn, 0.55)], [0.30, 0.12], n=7, box=0.5) + limb("leg", [lerp(h, kn, 0.4), kn], 0.075, n=5, box=0.3) + blob("leg", kn, 0.12, seg=(4, 6), box=0.1))
        m.joint("Shin" + J[3:], J, kn)
        m.add("Shin" + J[3:], limb("leg", [kn, an], [0.075, 0.07], n=5, box=0.5) + join([limb("leg", [an, an + A((0.30 * q, -0.06, -0.52))], [0.06, 0.02], n=4, box=0.1) for q in (-1, 0, 1)]) + limb("leg", [an, an + A((0, -0.06, 0.38))], [0.06, 0.02], n=4, box=0))
    # its wings stick out of the gills, its head and beak out between the teeth
    for s in (1, -1):
        p = c + A((s * r * 0.72, 0.10, r * 0.85))
        for i in range(6):
            a = 62 - 24 * i
            m.add(t, tuft("feather" if i % 2 else "feather2", p, (s * cs(a), sn(a), 0.45), 1.75 - 0.12 * abs(i - 2), 0.36, 0.05, up=(0, 0, 1), thick=0.14), gear=True)
    mo = c + A((0, -0.18 * r, -r * 0.75))
    N = [mo + A((0, 0, 0.35)), mo + A((0.05, -0.05, -0.45)), mo + A((0.12, 0.45, -0.95)), mo + A((0.10, 0.98, -0.85))]
    m.add("Head", limb("feather", N, [0.17, 0.14, 0.12, 0.14], n=7, box=0.5) + blob("white", N[3] + A((0, 0.12, -0.08)), (0.20, 0.19, 0.26), seg=(4, 8), box=0.4) + spike("beak", N[3] + A((0, 0.14, -0.28)), N[3] + A((0, 0.02, -1.15)), 0.11, n=5, box=0.4) + tuft("feather2", N[3] + A((0, 0.25, 0.05)), (0, 0.25, 1), 0.9, 0.14, 0.1, thick=0.3) + both_(lambda s: blob("dark", N[3] + A((s * 0.17, 0.16, -0.18)), 0.055, seg=(3, 5), box=0)), gear=True)
    # a lily for its lure, a pad for a hat
    lb = A(m.joints["Lure"]["at"])
    ll, lh = box(m, "Lure", gear=True)
    m.add("Lure", lily(((ll[0] + lh[0]) / 2, ll[1] + 0.05, ll[2] + 0.15), 0.62), gear=True)
    m.add("Head", pad("pad_", c + A((0, r * 0.95, 0.2)), 0.95, euler(x=8, z=8)), gear=True)
    erupt(m, t, "glow", 6, 0.9, 0.24, "crystal", BACK, 3)
    rage(m, "glow", back=None)
    for i in range(7):
        a = -75 + 25 * i
        m.add("Head", tuft("feather", c + A((sn(a) * r * 0.75, r * 0.75, 0.1)), (sn(a), 0.9, 0.3), 1.35, 0.34, 0.05, thick=0.15), phase=2, gear=True)
    return m


# ── the paper garden ─────────────────────────────────────────────────────────
@design("tb_papergarden")
def _(k):
    """the Thousandth Crane: three pairs of wings, a train of the nine hundred and ninety-nine"""
    m = mk.new(dict(k, id=k["boss"]["kind"]), paper=(250, 244, 230), paper2=(222, 208, 186), red=(210, 52, 50), gold=(236, 190, 96), ink=(46, 42, 58), glow=(255, 226, 150), blue=(90, 130, 170))
    m.id, m.kind = k["id"], k
    b = A((0, 2.35, 0))
    m.joint("Body", None, b)
    m.add("Body", hull("paper", [b + A(p) for p in ((0, -0.62, -0.75), (0, -0.70, 0.55), (0.50, 0.12, -0.10), (-0.50, 0.12, -0.10), (0, 0.42, -0.95), (0, 0.50, 0.95), (0.30, 0.30, 0.35), (-0.30, 0.30, 0.35))], box=1.0) + limb("red", [b + A((0, -0.66, -0.76)), b + A((0, 0.10, -0.98))], 0.04, n=4, sq=0, box=0))

    def sheet(p, tip, back_, fore, s, sl="paper", ed="red"):
        """a folded wing: two leaves along a crease from p to tip"""
        p, tip, back_, fore = [A(q) * A((s, 1, 1)) for q in (p, tip, back_, fore)]
        up = A((0, 0.045, 0))
        g = hull(sl, [p + up, tip + up * 0.3, back_, p - up, tip - up * 0.3], box=0.7) + hull(sl, [p + up, tip + up * 0.3, fore, p - up, tip - up * 0.3], box=0.7, tone=0.93)
        return g + limb(ed, [back_ * 0.995 + tip * 0.005, tip], 0.028, n=4, sq=0, box=0) + limb(ed, [fore, tip], 0.028, n=4, sq=0, box=0)

    m.jpair("Wing", "Body", b + A((0.30, 0.25, -0.05)))
    for s in "RL":
        q = 1 if s == "R" else -1
        o = b + A((0.25, 0.25, 0))
        W_ = sheet(o, o + A((2.75, 1.75, 0.15)), o + A((0.75, 0.10, 1.35)), o + A((0.90, 0.35, -0.85)), q) + sheet(o + A((0, 0.05, 0.25)), o + A((2.35, 0.35, 1.05)), o + A((0.55, -0.10, 1.75)), o + A((1.0, 0.05, -0.05)), q, "paper2", "gold") + sheet(o + A((0, 0.12, -0.15)), o + A((1.55, 2.55, -0.10)), o + A((0.25, 0.65, 0.65)), o + A((0.35, 0.80, -0.70)), q, "paper", "red")
        m.add("Wing" + s, W_)
        # (what is painted on them: a red sun each, waves in gold)
        m.add("Wing" + s, blob("red", (o + A((1.50, 1.04, 0.30))) * A((q, 1, 1)), (0.40, 0.05, 0.34), seg=(3, 9), R=rotm("z", q * 32), box=0) + join([limb("gold", [(o + A((0.75 + 0.35 * i, 0.32 + 0.24 * i, 0.72 - 0.10 * i))) * A((q, 1, 1)), (o + A((1.05 + 0.35 * i, 0.52 + 0.24 * i, 0.50 - 0.10 * i))) * A((q, 1, 1))], 0.025, n=3, box=0) for i in range(3)]))
    n = b + A((0, 0.25, -0.80))
    h = b + A((0, 1.95, -1.75))
    m.joint("Head", "Body", n)
    m.add("Head", hull("paper", [n + A((0.17, 0, 0)), n - A((0.17, 0, 0)), n + A((0, -0.35, 0.05)), h + A((0.07, -0.1, 0)), h - A((0.07, 0.1, 0)), h + A((0, 0.12, 0.12)), lerp(n, h, 0.5) + A((0, 0.12, 0.30))], box=1.0) + hull("paper2", [h + A((0.17, 0.02, 0.10)), h + A((-0.17, 0.02, 0.10)), h + A((0, 0.26, 0.12)), h + A((0, -0.05, 0.25)), h + A((0, -0.42, -1.10)), h + A((0.10, 0.02, -0.35)), h + A((-0.10, 0.02, -0.35))], box=0.6) + hull("red", [h + A((0.10, 0.18, 0.05)), h + A((-0.10, 0.18, 0.05)), h + A((0, 0.72, 0.42)), h + A((0, 0.20, 0.30))], box=0.2) + both_(lambda s: blob("glow", h + A((s * 0.13, 0.06, -0.12)), (0.05, 0.08, 0.11), seg=(3, 6), box=0)))
    m.F.update(headc=h, headr=0.3)
    # the tail: folded points, and a string of small cranes behind it
    tl = b + A((0, 0.30, 0.80))
    m.joint("Tail", "Body", tl)
    m.add("Tail", join([hull("paper" if i % 2 else "paper2", [tl + A((0.12 * x, 0, 0)), tl + A((x * 0.9, 0.95 - 0.2 * abs(x), 1.55)), tl + A((x * 0.9 + 0.22, 0.60 - 0.2 * abs(x), 1.70)), tl + A((0.12 * x, -0.22, 0.15))], box=0.4) for i, x in enumerate((-1, -0.5, 0, 0.5, 1))]))
    prev = "Tail"
    for j in range(3):
        J = "Tail%d" % (j + 2)
        p = tl + A((0, 0.10 - 0.15 * j, 1.15 + 1.05 * j))
        m.joint(J, prev, p)
        prev = J
        m.add(J, limb("red", [p, p + A((0, -0.15, 1.1))], 0.022, n=3, box=0.2))
        for i in range(2):
            q, z = p + A((0.45 * (-1) ** i, -0.32, 0.30 + 0.5 * i)), 0.36
            m.add(J, limb("red", [p + A((0, -0.05, 0.30 + 0.5 * i)), q], 0.016, n=3, box=0) + hull(("red", "blue", "gold")[(j + i) % 3], [q + A(v) * z for v in ((0, -0.4, -0.5), (0, -0.4, 0.5), (0.3, 0, 0), (-0.3, 0, 0), (0, 0.35, -1.1), (0, 0.45, 1.1))], box=0.2) + both_(lambda s: hull("paper", [q + A(v) * z for v in ((s * 0.1, 0.05, -0.35), (s * 0.1, 0.05, 0.4), (s * 1.3, 0.95, 0))], box=0.1)))
    # (hurt: it unfolds: the sheet it was made from, creases and all)
    c = b + A((0, 1.0, 1.05))
    L = 2.9
    S = plate("paper", [(0, L), (L, 0), (0, -L), (-L, 0)], c, (1, 0, 0), unit(A((0, 1, 0.22))), 0.04, 0.02, box=0.5, edge="glow", edge_w=0.10)
    for a, b_ in (((0, L), (0, -L)), ((L, 0), (-L, 0)), ((L / 2, L / 2), (-L / 2, -L / 2)), ((-L / 2, L / 2), (L / 2, -L / 2)), ((L / 2, L / 2), (-L / 2, L / 2)), ((L / 2, -L / 2), (-L / 2, -L / 2))):
        v = unit(A((0, 1, 0.22)))
        S = S + limb("glow", [c + A((a[0], 0, -0.08)) + v * a[1], c + A((b_[0], 0, -0.08)) + v * b_[1]], 0.035, n=4, sq=0, box=0)
    m.add("Body", S, phase=2, gear=True)
    for s in "RL":
        q = 1 if s == "R" else -1
        o = b + A((0.25, 0.30, 0))
        m.add("Wing" + s, limb("glow", [(o + A((0.1, 0.05, 0))) * A((q, 1, 1)), (o + A((2.75, 1.80, 0.15))) * A((q, 1, 1))], [0.05, 0.03], n=4, sq=0, box=0), phase=2, gear=True)
    return m


@design("mid_papergarden")
def _(k):
    """the First Fold: one square of paper, one fold in every place it matters, standing on its brush"""
    m = body(k, paper=(252, 248, 238), paper2=(226, 216, 198), ink=(40, 38, 52), ink2=(200, 48, 48), glow=(255, 214, 150), wood=(130, 92, 64), gold=(232, 188, 96))
    t = trunk(m)
    c, r, J = hr_(m)
    # the corners of the sheet still show: a high collar of paper behind the head, a great seal on it
    b = mid(m, t)
    m.add(t, plate("paper", [(0, 2.6), (1.35, 1.1), (0.55, -0.1), (-0.55, -0.1), (-1.35, 1.1)], b + A((0, 0.20, 0.42)), (1, 0, 0), unit(A((0, 1, 0.42))), 0.04, 0.02, edge="ink2", edge_w=0.09, box=0.9) + block("ink2", b + A((0, 1.55, 0.86)), (0.72, 0.72, 0.05), 0.02, rotm("x", -23), box=0) + join([limb("paper", [b + A((-0.24 + 0.16 * i, 1.30, 0.70)), b + A((-0.18 + 0.12 * i, 1.78, 0.88))], 0.035, n=4, sq=0, box=0) for i in range(4)]), gear=True)
    for s in (1, -1):
        m.add("Wing" + ("R" if s > 0 else "L"), limb("ink", [b + A((s * 0.6, 0.55, -0.15)), b + A((s * 1.5, 1.05, -0.05)), b + A((s * 2.2, 1.15, 0.3))], [0.05, 0.10, 0.02], n=5, sq=0, box=0) + limb("ink", [b + A((s * 0.7, 0.35, 0.35)), b + A((s * 1.4, 0.80, 0.50))], [0.07, 0.015], n=5, sq=0, box=0), gear=True)
    # a brush carried in its beak like a halberd
    B = limb("wood", [(-1.7, 0, 0), (1.35, 0.05, 0)], [0.07, 0.09], n=7, box=0.7) + band("gold", (1.30, 0.05, 0), 0.12, 0.12, 0.22, 0.03, n=7, sq=0, R=rotm("z", 90), box=0) + limb("paper2", [(1.35, 0.05, 0), (1.65, 0.06, 0), (2.25, 0.02, 0)], [0.11, 0.20, 0.02], n=7, box=0.4) + limb("ink", [(1.80, 0.055, 0), (2.27, 0.02, 0)], [0.175, 0.02], n=7, box=0)
    m.add(J, B.move(*(c + A((0, -0.02, -0.62)))), gear=True)
    # (hurt: the ink runs, and the crease down its middle is open)
    m.add(t, limb("glow", [b + A((0, 2.75, 1.25)), b + A((0.10, 1.4, 0.72)), b + A((-0.05, 0.2, 0.42))], [0.02, 0.11, 0.04], n=4, sq=0, box=0) + join([plate("paper", [(-0.28, -0.28), (0.28, -0.28), (0.28, 0.28), (-0.28, 0.28)], b + A((sn(a) * 1.9, 1.3 + cs(a) * 1.5, 0.5)), unit(A((cs(a), 0.5, 0.3))), unit(A((-sn(a) * 0.4, 1, 0.3))), 0.025, 0.0, edge="glow", edge_w=0.05, box=0.2) for a in range(-120, 121, 40)]), phase=2, gear=True)
    for s in "RL":
        cracks(m, "Wing" + s, "glow", 3, 1.2, 0.08, UPW, 4, apart=0.5)
    return m
