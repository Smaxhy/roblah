"""the seven world bosses that were a Gate monster grown large (server/HunterLive/WorldBoss): each a body of its own"""
from mk_boss import *  # noqa: F401,F403
from mk_boss import A, G, K, W, X, math, np
from mk_fam_boss4 import design
from mk_fam_boss8 import UP, face_
from mk_fam_boss9 import crownring
from mk_fam_boss10 import bolt, cut, shedslots
from mk_fam_boss11 import arc, tower
from mk_fam_kin2 import both_, cog, slit
import mk_kinds as mk


def jag(slot, p, d, up, L, w, t=0.05, edge=None):
    """one stroke of lightning, flat: a feather of it"""
    return plate(slot, [(0, -w * 0.7), (L * 0.40, -w), (L * 0.36, -w * 0.10), (L * 0.74, -w * 0.62), (L * 0.68, w * 0.12), (L, w * 0.30), (L * 0.52, w * 0.95), (L * 0.56, w * 0.35), (L * 0.16, w * 0.85), (0, w * 0.6)], p, unit(A(d)), unit(A(up)), t, 0.03, edge=edge, edge_w=0.07, box=0.7)


@design("wb_arcflash")
def _(k):
    """Arcflash: black glass and gold, and wings that are not wings but the strike itself"""
    m = body(k, skin=(42, 42, 56), skin2=(74, 74, 92), wing=(34, 34, 46), horn=(250, 214, 104), claw=(232, 192, 88), bone=(250, 240, 210), glow=(255, 236, 140), bolt=(255, 226, 110), white=(255, 252, 232), gold=(226, 176, 72), eye=(255, 246, 190), dark=(20, 20, 28))
    m.glow |= {"bolt", "white"}
    m.pieces = [p for p in m.pieces if p[0] not in ("WingR", "WingL")]
    bare(m)
    grow(m, "Head", 1.35)
    broad(m, 1.35, 1.0, 1.05)
    w = A(m.joints["WingR"]["at"])
    e, h = w + A((1.25, 1.25, 0.25)), w + A((2.45, 1.85, -0.25))
    g = limb("skin", [w, e, h], [0.30, 0.22, 0.17], n=7, box=0.8) + join([blob("gold", p, r, seg=(4, 7), box=0.2) for p, r in ((e, 0.27), (h, 0.24))]) + spike("horn", h, h + A((0.15, 0.95, -0.55)), 0.15, n=5, box=0.2)
    for i in range(7):
        q = i / 6
        p = lerp(h, e, max(0, q - 0.35) / 0.65)
        a = 62 - 128 * q
        L = (3.3, 3.9, 3.7, 3.3, 2.8, 2.3, 1.8)[i]
        g = g + jag("bolt" if i % 2 else "wing", p + A((0, 0, 0.10 * i)), (cs(a), sn(a), 0.22 + 0.12 * i), (-sn(a), cs(a), 0), L, 0.42 - 0.02 * i, edge="gold" if i % 2 == 0 else None)
    m.pair("Wing", g, gear=False)
    # two tall horns and the arc that will not stop between them
    for s in (1, -1):
        onhead(m, bolt("horn", [(s * 0.45, 0.45, 0.4), (s * 0.95, 1.45, 0.9), (s * 0.70, 1.70, 0.8), (s * 1.15, 3.1, 1.1)], 0.22, 0.05) + spike("horn", (s * 0.62, 0.05, 0.6), (s * 1.35, 0.25, 1.7), 0.16, n=5, box=0.2))
    onhead(m, bolt("white", [(-1.10, 2.9, 1.1), (-0.55, 2.55, 1.0), (-0.25, 3.0, 1.1), (0.25, 2.5, 1.0), (0.55, 2.95, 1.1), (1.10, 2.9, 1.1)], 0.07, 0.07) + plate("gold", [(-0.30, 0), (0.30, 0), (0.20, 0.8), (0, 1.25), (-0.20, 0.8)], (0, 0.42, -0.75), (1, 0, 0), (0, 0.55, 1), 0.10, 0.04, box=0.2))
    # a breastplate with a storm in the middle of it; plates down the back
    lo, hi = box(m, "Body")
    c = A((0, (lo[1] + hi[1]) / 2 + 0.15, lo[2] + 0.55))
    m.add("Body", blob("bolt", c + A((0, 0.0, -0.45)), (0.36, 0.44, 0.26), seg=(5, 8), box=0.2) + both_(lambda s: plate("gold", [(0.10, -0.75), (0.62, -0.35), (0.80, 0.35), (0.48, 0.85), (0.22, 0.52), (0.42, 0.05)], c + A((0, 0, -0.42)), (s, 0, 0.45), UP, 0.09, 0.04, box=0.5)) + ring("gold", c + A((0, 0, -0.50)), 0.44, 0.07, n=12, axis=(0, 0, 1), box=0), gear=True)
    for i in range(6):
        b = A((0, hi[1] - 0.30 - 0.10 * i, lo[2] + 0.75 + 0.48 * i))
        m.add("Body", jag("bolt" if i % 2 else "skin2", b, (0, 1, 0.65), (0, -0.65, 1), 1.5 - 0.14 * i, 0.30, edge=None if i % 2 else "gold"), gear=True)
    # the tail forks
    t = [j for j in m.order if j.startswith("Tail")][-1]
    p = A((0, box(m, t)[0][1] + 0.15, box(m, t)[1][2] - 0.2))
    m.add(t, join([jag("bolt", p, (s * 0.75, 0.25, 1), (s * -1, 0, 0.7), 2.1, 0.26) for s in (1, -1)]) + jag("horn", p, (0, 0.55, 1), (0, 1, -0.5), 1.4, 0.22), gear=True)
    for s in "RL":
        l2, h2 = box(m, "Shin" + s)
        m.add("Shin" + s, band("gold", A(((l2[0] + h2[0]) / 2, l2[1] + 0.75, (l2[2] + h2[2]) / 2 + 0.05)), 0.24, 0.26, 0.42, 0.06, n=8, box=0.2), gear=True)
    # (hurt: every bone of it strikes)
    m.pair("Wing", join([bolt("white", [h, h + A((cs(a) * 1.3, sn(a) * 1.3 + 0.3, 0.1)), h + A((cs(a - 9) * 2.4, sn(a - 9) * 2.4, 0.2)), h + A((cs(a) * 4.6, sn(a) * 4.6, 0.3))], 0.15, 0.03) for a in (78, 38, 2)]), phase=2, gear=True)
    erupt(m, "Body", ("bolt", "white"), 9, 1.7, 0.30, "crystal", BACK, 4)
    onhead(m, join([bolt("white", [(sn(a) * 0.9, 1.6 + cs(a) * 0.6, 1.0), (sn(a) * 1.7 + 0.2, 1.9 + cs(a) * 1.2, 1.1), (sn(a) * 1.6 - 0.2, 2.2 + cs(a) * 1.4, 1.2), (sn(a) * 2.9, 2.2 + cs(a) * 2.6, 1.3)], 0.14, 0.03) for a in (-80, -40, 0, 40, 80)]), phase=2)
    return m


@design("wb_vesper")
def _(k):
    """Vesper: a furnace on four legs: stacks on its shoulders, a grate for ribs, three doors that open"""
    m = body(k, skin=(58, 46, 48), skin2=(92, 70, 64), hair=(44, 36, 40), iron=(72, 72, 84), iron2=(50, 50, 60), brass=(196, 136, 66), flame=(255, 132, 48), flame2=(255, 216, 110), glow=(255, 160, 64), claw=(36, 34, 40), bone=(238, 224, 196), gum=(255, 104, 44), eye=(255, 220, 120), dark=(22, 18, 22), soot=(34, 32, 38))
    m.glow |= {"flame", "flame2", "gum"}
    bare(m)
    lo, hi = box(m, "Body")
    m.pieces = [p for p in m.pieces if not (p[0] == "Body" and set(p[1].s) <= {"hair", "flame", "flame2", "glow"})]
    # boiler plates along the barrel of it, a grate on each flank with the coals behind
    for s in (1, -1):
        x = 0.98
        m.add("Body", block("iron", (s * x, 2.55, 0.05), (0.22, 1.35, 2.1), 0.08, rotm("z", s * 6), box=0.8) + block("flame", (s * (x + 0.10), 2.52, 0.05), (0.08, 0.95, 1.65), 0.02, rotm("z", s * 6), box=0) + join([limb("iron2", [(s * (x + 0.22), 1.98, -0.66 + 0.34 * i), (s * (x + 0.12), 3.08, -0.66 + 0.34 * i)], 0.065, n=4, sq=0, box=0) for i in range(5)]) + both_(lambda q: limb("brass", [(s * (x + 0.22), 1.98 if q > 0 else 3.10, -0.92), (s * (x + 0.22), 1.98 if q > 0 else 3.10, 1.02)], 0.07, n=5, box=0)), gear=True)
        # stacks
        for i, (z, h_) in enumerate(((-0.85, 1.9), (-0.10, 1.55), (0.65, 1.2))):
            p = A((s * 0.58, 3.45 - 0.12 * i, z))
            d = unit(A((s * 0.30, 1, 0.45)))
            R = basis(d)
            m.add("Body", lathe("iron2", [(-0.25, 0.30), (0.15, 0.30), (0.20, 0.24), (h_ - 0.25, 0.22), (h_ - 0.18, 0.34), (h_, 0.36), (h_ + 0.02, 0.22)], n=7, R=R, at=p, box=0.9) + ring("brass", p + d * 0.45, 0.25, 0.05, n=7, axis=tuple(d), box=0) + X.fire(p + d * (h_ - 0.05), 0.85 - 0.12 * i, 0.30, 2, slot="flame", core="flame2", lean=(s * 0.1, 0, 0.35), seed=i), gear=True)
    m.add("Body", join([band("brass", (0, 2.72, z), 1.06, 0.06, 0.20, 0.10, n=12, R=rotm("x", 90), box=0) for z in ()]) + join([hull("iron", [A((s * 0.42, 3.62 - 0.10 * i, z)) for s in (1, -1) for z in (-0.95 + 0.52 * i, -0.55 + 0.52 * i)] + [A((s * 0.16, 3.92 - 0.10 * i, -0.62 + 0.52 * i)) for s in (1, -1)], box=0.3) for i in range(5)]), gear=True)
    # three heads: iron muzzles hinged like doors, a collar of links on each, horns of slag
    for J, Jw in (("Head", "Jaw"), ("Head2", "Jaw2"), ("Head3", "Jaw3")):
        l2, h2 = box(m, Jw)
        cx = (l2[0] + h2[0]) / 2
        l1 = A(m.joints[J]["at"])
        y, z0 = h2[1], l2[2]
        m.add(Jw, hull("iron", [A((cx + s * x_, l2[1] - 0.06 + y_, z0 + z_)) for s in (1, -1) for x_, y_, z_ in ((0.20, 0.0, -0.10), (0.24, 0.24, -0.12), (0.32, 0.0, 0.75), (0.36, 0.26, 0.80))], box=0.4) + join([block("flame2", (cx - 0.12 + 0.12 * i, l2[1] + 0.08, z0 - 0.12), (0.06, 0.16, 0.06), 0, box=0) for i in range(3)]), gear=True)
        k_ = 1.15 if J == "Head" else 0.95
        for s in (1, -1):
            b = A((cx + s * 0.28 * k_, y + 0.62 * k_, z0 + 1.15))
            m.add(J, horn("iron2", [b, b + A((s * 0.35, 0.45, 0.35)) * k_, b + A((s * 0.42, 1.0, 0.25)) * k_, b + A((s * 0.22, 1.4, -0.15)) * k_], 0.17 * k_, 0.02, n=6, mid=1, box=0.3), gear=True)
        c = lerp(l1, A((cx, y, z0)), 0.18) + A((0, 0.02, 0.0))
        d = unit(A((cx, y, z0)) - l1)
        m.add(J, ring("brass", c, 0.62 * k_, 0.11, n=9, axis=tuple(d), box=0.3, w=0.20) + join([spike("iron", c + basis(d) @ A((sn(a) * 0.66 * k_, 0, cs(a) * 0.66 * k_)), c + basis(d) @ A((sn(a) * 1.05 * k_, 0, cs(a) * 1.05 * k_)), 0.10, n=4, box=0) for a in range(30, 360, 60)]) + join([tuft("flame" if i % 2 else "flame2", c + A((sn(a) * 0.45 * k_, 0.35 * cs(a) * k_ + 0.1, 0.12)), (sn(a) * 0.8, 0.8 * cs(a) + 0.35, 1.0), 0.95, 0.30, -0.1, thick=0.4) for i, a in enumerate(range(-90, 91, 45))]), gear=True)
    # shod in iron; a chain for a tail and a coal on the end
    for j in ("ShinR1", "ShinL1", "ShinR2", "ShinL2"):
        l2, h2 = box(m, j)
        c = A(((l2[0] + h2[0]) / 2, l2[1] + 0.62, (l2[2] + h2[2]) / 2 + 0.10))
        m.add(j, band("iron", c, 0.30, 0.34, 0.50, 0.07, n=8, box=0.3) + band("brass", c + A((0, 0.27, 0)), 0.33, 0.37, 0.10, 0.07, n=8, box=0), gear=True)
    l2, h2 = box(m, "Tail2")
    p = A((0, h2[1] - 0.15, h2[2] - 0.1))
    m.add("Tail2", join([ring("iron", p + A((0, 0.05 * i, 0.26 * i)), 0.17, 0.05, n=6, axis=(1, 0, 0) if i % 2 else (0, 1, 0), box=0) for i in range(4)]) + rock("soot", p + A((0, 0.25, 1.35)), 0.46, 4, box=0.5) + X.fire(p + A((0, 0.45, 1.35)), 1.1, 0.42, 3, slot="flame", core="flame2"), gear=True)
    # (hurt: the doors are off)
    for s in (1, -1):
        m.add("Body", join([X.fire((s * 1.22, 2.35 + 0.1 * (i % 2), -0.55 + 0.60 * i), 1.6, 0.46, 2, slot="flame", core="flame2", lean=(s * 0.7, 0, 0.3), seed=i) for i in range(3)]), phase=2, gear=True)
    erupt(m, "Body", ("flame", "flame2"), 6, 1.8, 0.45, "spike", BACK, 4, phase=2)
    cracks(m, "Body", "flame2", 4, 1.3, 0.10, FRONT, 3)
    return m


@design("wb_cathedral")
def _(k):
    """Salt Cathedral: a drowned church in white salt, two towers and a rose window, walking"""
    m = body(k, skin=(94, 136, 134), skin2=(196, 214, 200), shell=(150, 176, 170), shell2=(108, 140, 138), stone=(232, 236, 228), stone2=(196, 208, 204), roof=(96, 150, 150), glass1=(120, 232, 220), glass2=(250, 190, 120), glass3=(228, 110, 130), glow=(150, 255, 230), brass=(206, 170, 92), coral=(238, 128, 116), coral2=(250, 190, 160), claw=(228, 226, 210), eye=(150, 255, 230), moss=(120, 166, 136), dark=(28, 44, 50), horn=(214, 224, 214), horn2=(214, 224, 214), accent=(196, 208, 204))
    m.glow |= {"glass1", "glass2", "glass3"}
    m.pieces = [p for p in m.pieces if not (p[0] == "Body" and p[4])]
    lo, hi = box(m, "Body")
    m.pieces = [p for p in m.pieces if not (p[0] == "Body" and p[1].bounds()[0][1] > 1.95)]
    y = 2.05
    B = lambda g: m.add("Body", g, gear=True)  # noqa: E731
    # the hill of its shell, crusted: then steps, nave, aisles
    B(blob("shell", (0, 1.75, 0), (1.95, 0.75, 2.25), seg=(4, 12), k=2.6, jag=0.05, box=1.0) + block("stone2", (0, y + 0.22, 0.05), (2.5, 0.42, 3.3), 0.08, box=0.9))
    B(block("stone", (0, y + 1.15, 0.25), (1.15, 1.75, 2.75), 0.05, box=1.2) + hull("roof", [A((s * 0.68, y + 2.0, z)) for s in (1, -1) for z in (-1.15, 1.70)] + [A((0, y + 2.85, z)) for z in (-1.15, 1.70)], box=0.8) + both_(lambda s: block("stone2", (s * 0.88, y + 0.75, 0.30), (0.62, 0.95, 2.5), 0.04, box=0.8) + hull("roof", [A((s * x_, y + y_, z)) for z in (-0.98, 1.58) for x_, y_ in ((0.56, 1.22), (1.24, 1.20), (0.56, 1.62))], box=0.3)))
    for s in (1, -1):  # flying buttresses, side windows
        for i in range(4):
            z = -0.65 + 0.68 * i
            B(limb("stone", [(s * 1.42, y + 0.35, z), (s * 1.42, y + 1.35, z), (s * 0.60, y + 1.90, z)], [0.13, 0.12, 0.08], n=5, box=0.3) + spike("stone2", (s * 1.42, y + 1.35, z), (s * 1.42, y + 2.0, z), 0.13, n=4, box=0.2))
            if i < 3:
                B(plate(("glass1", "glass2", "glass3")[i], [(-0.14, 0), (0.14, 0), (0.14, 0.42), (0, 0.66), (-0.14, 0.42)], (s * 1.21, y + 0.50, z + 0.34), (0, 0, 1), UP, 0.04, 0.0, box=0))
    # the west front: two towers, a rose between them, a door like a mouth
    z = -1.35
    for s in (1, -1):
        x = s * 0.92
        H = 3.1 if s > 0 else 2.7
        B(block("stone", (x, y + H / 2, z), (0.78, H, 0.78), 0.05, box=1.1) + block("stone2", (x, y + H * 0.52, z), (0.88, 0.12, 0.88), 0.03, box=0) + block("stone2", (x, y + H, z), (0.92, 0.16, 0.92), 0.03, box=0.2) + spike("roof", (x, y + H + 0.06, z), (x, y + H + 1.75, z), 0.56, n=4, box=0.7) + join([spike("stone2", (x + a * 0.38, y + H + 0.05, z + b * 0.38), (x + a * 0.38, y + H + 0.62, z + b * 0.38), 0.10, n=4, box=0) for a in (-1, 1) for b in (-1, 1)]) + limb("brass", [(x, y + H + 1.65, z), (x, y + H + 2.15, z)], 0.035, n=4, box=0) + limb("brass", [(x - 0.14, y + H + 1.98, z), (x + 0.14, y + H + 1.98, z)], 0.03, n=4, box=0))
        for a in (0, s * 90):
            R = rotm("y", -a)
            B((plate("dark", [(-0.17, 0), (0.17, 0), (0.17, 0.55), (0, 0.82), (-0.17, 0.55)], (0, 0, -0.41), (1, 0, 0), UP, 0.03, 0.0, box=0) + lathe("brass", [(0.10, 0.17), (0.22, 0.13), (0.42, 0.09), (0.48, 0.02)], n=8, at=(0, 0.05, -0.44), box=0)).turn(R).move(x, y + H * 0.62, z))
            B(plate("glass1", [(-0.11, 0), (0.11, 0), (0.11, 0.7), (0, 0.95), (-0.11, 0.7)], (0, 0, -0.41), (1, 0, 0), UP, 0.03, 0.0, box=0).turn(R).move(x, y + 0.45, z))
    f = A((0, y + 1.75, z - 0.02))
    B(block("stone", (0, y + 1.2, z + 0.12), (1.12, 2.3, 0.42), 0.03, box=0.7) + hull("stone", [A((s * 0.56, y + 2.3, z + q)) for s in (1, -1) for q in (-0.10, 0.32)] + [A((0, y + 3.0, z + q)) for q in (-0.10, 0.32)], box=0.2) + ring("stone2", f + A((0, 0, -0.10)), 0.46, 0.09, n=14, axis=(0, 0, 1), box=0) + join([plate(("glass1", "glass3", "glass2")[i % 3], [(-0.05, 0.10), (0.05, 0.10), (0.15, 0.34), (0, 0.44), (-0.15, 0.34)], f + A((0, 0, -0.12)), (cs(30 * i), -sn(30 * i), 0), (sn(30 * i), cs(30 * i), 0), 0.03, 0.0, box=0) for i in range(12)]) + blob("glass2", f + A((0, 0, -0.14)), (0.11, 0.11, 0.05), seg=(3, 7), box=0))
    B(plate("stone2", [(-0.44, 0), (0.44, 0), (0.44, 0.62), (0, 1.12), (-0.44, 0.62)], (0, y + 0.10, z - 0.12), (1, 0, 0), UP, 0.05, 0.02, box=0) + plate("dark", [(-0.30, 0), (0.30, 0), (0.30, 0.55), (0, 0.95), (-0.30, 0.55)], (0, y + 0.10, z - 0.17), (1, 0, 0), UP, 0.04, 0.0, box=0))
    # a spire over the crossing; coral where candles were; salt running down the shell
    B(lathe("stone", [(0, 0.42), (0.55, 0.40), (0.62, 0.50), (0.70, 0.42)], n=8, at=(0, y + 2.35, 0.75), box=0.4) + spike("roof", (0, y + 3.0, 0.75), (0, y + 4.9, 0.75), 0.42, n=8, box=0.7) + gem("glow", (0, y + 5.0, 0.75), 0.13, 0.36, n=5, box=0))
    for i, (p, d) in enumerate(skin(m, "Body", 13, lambda p, d: abs(d[0]) + d[1] * 0.3 - (p[1] > 2.4) * 2, 6, 0.6)):
        if i % 3 == 0:
            B(join([limb("coral" if i % 2 else "coral2", [p, p + unit(d + A((sn(a) * 0.5, 0.5, cs(a) * 0.5))) * 0.35, p + unit(d + A((sn(a) * 0.8, 1.0, cs(a) * 0.8))) * 0.75], [0.11, 0.08, 0.05], n=5, box=0.1) for a in (0, 120, 240)]))
        else:
            B(crystals("stone", p, tuple(unit(d + A((0, 0.4, 0)))), 4, 0.62, 0.22, 0.6, i, k=5))
    c, r, J = hr_(m)
    m.add(J, hull("stone", [c + A((s * x_, y_, z_)) for s in (1, -1) for x_, y_, z_ in ((0.50, 0.25, -0.35), (0.55, 0.20, 0.45), (0.20, 0.60, -0.10), (0.26, 0.58, 0.50), (0.12, 0.30, -0.72))], box=0.5) + crystals("stone2", c + A((0, 0.52, 0.15)), (0, 1, 0.5), 6, 0.95, 0.24, 0.6, 3, k=5), gear=True)
    # (hurt: the bells ring, and every window burns)
    m.add("Body", join([gem("glow", (sn(a) * 1.75, y + 0.35, 0.1 - cs(a) * 2.05), 0.34, 1.7, n=5, R=basis(unit(A((sn(a) * 0.5, 1, -cs(a) * 0.5)))), box=0.3) for a in range(0, 360, 40)]), phase=2, gear=True)
    m.add("Body", join([X.fire((s * 0.92, y + h_ + 0.9, z), 1.7, 0.5, 4, slot="glow", core="stone") for s, h_ in ((1, 3.1), (-1, 2.7))]) + blob("glow", f + A((0, 0, -0.20)), (0.44, 0.44, 0.10), seg=(4, 12), box=0) + join([gem("glow", (0, y + 3.4 + 0.1 * i, 0.75), 0.75 - 0.2 * i, 0.5, n=6, box=0) for i in range(3)]), phase=2, gear=True)
    return m


@design("wb_tessera")
def _(k):
    """Tessera: a spider set in lead: her back is a church window and her legs are what fell out of it"""
    C = ("g1", "g2", "g3", "g4", "g5")
    m = body(k, skin=(46, 48, 66), skin2=(84, 90, 116), lead=(38, 40, 52), g1=(96, 170, 236), g2=(236, 112, 130), g3=(246, 200, 104), g4=(116, 214, 182), g5=(166, 128, 232), gold=(226, 186, 96), ice=(206, 232, 246), glow=(214, 240, 255), rune=(214, 240, 255), eye=(255, 236, 190), claw=(206, 232, 246), dark=(22, 22, 32), white=(246, 250, 255))
    for g_ in C:
        m.clear[g_] = 0.12
    m.pieces = [p for p in m.pieces if not (p[0] == "Abdomen" or p[4])]
    a0 = A(m.joints["Abdomen"]["at"])
    o = A((0, 3.0, 2.15))
    rx, ry, rz = 1.85, 1.65, 2.05
    m.add("Abdomen", limb("lead", [a0, lerp(a0, o, 0.55)], [0.34, 0.55], n=8, box=0.5) + blob("ice", o, (rx * 0.80, ry * 0.80, rz * 0.80), seg=(6, 10), box=1.0))
    # the dome: panes between bars of lead
    N, L = 12, (-62, -30, 2, 34, 62)
    at = lambda la, lo_: o + A((sn(lo_) * cs(la) * rx, sn(la) * ry, -cs(lo_) * cs(la) * rz))  # noqa: E731
    for i in range(len(L) - 1):
        for q in range(N):
            a1, a2 = 360 / N * q, 360 / N * (q + 1)
            P = [at(L[i], a1), at(L[i], a2), at(L[i + 1], a2), at(L[i + 1], a1)]
            c = sum(P) / 4
            n = unit((c - o) / A((rx, ry, rz)))
            P = [c + (p - c) * 0.90 for p in P]
            m.add("Abdomen", hull(C[(i * 2 + q * 3 + (q // 4)) % 5], P + [p + n * 0.09 for p in P], box=0.12), gear=True)
    for i, la in enumerate(L):
        m.add("Abdomen", limb("lead", [at(la, 360 / N * q) for q in range(N + 1)], 0.065 if i else 0.09, n=4, sq=0, box=0), gear=True)
    for q in range(N):
        m.add("Abdomen", limb("lead", [at(la, 360 / N * q) for la in L], 0.06, n=4, sq=0, box=0), gear=True)
    # the rose on top, as a crown of petals standing open
    t = o + A((0, ry * 0.88, 0))
    m.add("Abdomen", ring("gold", t, 0.92, 0.09, n=14, box=0.1) + blob("glow", t + A((0, 0.12, 0)), (0.34, 0.24, 0.34), seg=(4, 8), box=0.1) + join([plate(C[i % 5], [(-0.16, 0), (0.16, 0), (0.30, 0.55), (0, 1.15), (-0.30, 0.55)], t + A((sn(a) * 0.80, 0, -cs(a) * 0.80)), (cs(a), 0, sn(a)), (sn(a) * 0.75, 1, -cs(a) * 0.75), 0.05, 0.02, edge="lead", edge_w=0.05, box=0.3) for i, a in enumerate(range(0, 360, 40))]), gear=True)
    # spinneret: a shard; the legs: each a long pane in a gold socket
    m.add("Abdomen", gem("ice", o + A((0, -0.6, rz + 0.2)), 0.35, 1.5, n=5, R=rotm("x", 65), box=0.3), gear=True)
    for i in range(1, 5):
        for s, S_ in ((1, "R"), (-1, "L")):
            j = "Leg%s%d" % (S_, i)
            a = A(m.joints[j]["at"])
            l2, h2 = box(m, j)
            m.pieces = [p for p in m.pieces if p[0] != j]
            out = A((s * max(abs(l2[0]), abs(h2[0])), 0, l2[2] if i <= 2 else h2[2] if i == 4 else (l2[2] + h2[2]) / 2 + 0.2))
            kn = A((lerp(a, out, 0.52)[0], h2[1] + 0.45, lerp(a, out, 0.50)[2]))
            an = lerp(kn, out, 0.72) - A((0, 0.10, 0))
            u = unit(kn - a)
            m.add(j, limb("lead", [a, kn], [0.17, 0.13], n=6, box=0.6) + gem(C[(i + (s > 0)) % 5], lerp(a, kn, 0.55), 0.26, 1.05, n=4, R=basis(u), box=0.3) + blob("gold", kn, 0.22, seg=(4, 7), box=0.2) + spike("ice", kn, kn + A((s * 0.10, 0.75, 0)), 0.15, n=4, box=0.2) + limb("lead", [kn, an], [0.12, 0.09], n=5, box=0.4) + gem(C[(i * 2 + (s > 0)) % 5], lerp(kn, an, 0.50), 0.24, 1.35, n=4, R=basis(unit(an - kn)), box=0.3) + spike("ice", an, out, 0.14, n=5, box=0.5))
    # a face like a jeweller's tray, and a veil of pendants under it
    lo, hi = box(m, "Body")
    f = A((0, (lo[1] + hi[1]) / 2 + 0.10, lo[2] + 0.25))
    m.add("Body", both_(lambda s: join([gem("eye", f + A((s * x_, y_, z_)), w, w * 1.4, n=6, box=0.1) for x_, y_, z_, w in ((0.20, 0.10, -0.28, 0.20), (0.48, 0.30, -0.05, 0.14), (0.26, 0.45, -0.12, 0.11), (0.60, 0.02, 0.05, 0.10))])) + plate("gold", [(-0.62, 0), (-0.30, 0.18), (0, 0.10), (0.30, 0.18), (0.62, 0), (0.75, 0.85), (0.35, 0.50), (0, 1.25), (-0.35, 0.50), (-0.75, 0.85)], f + A((0, 0.58, -0.05)), (1, 0, 0), (0, 1, 0.35), 0.08, 0.03, box=0.4) + gem("g2", f + A((0, 0.95, -0.02)), 0.16, 0.32, n=6, box=0) + join([limb("gold", [f + A((-0.6 + 0.2 * i, -0.35, 0.05)), f + A((-0.6 + 0.2 * i, -0.62 - 0.12 * (i % 2), 0.05))], 0.02, n=3, sq=0, box=0) + gem(C[i % 5], f + A((-0.6 + 0.2 * i, -0.80 - 0.12 * (i % 2), 0.05)), 0.09, 0.30, n=4, box=0) for i in range(7)]), gear=True)
    # her brood, in her own colours, on her back
    for i, a in enumerate((35, 150, 265)):
        p = at(48, a) + A((0, 0.22, 0))
        m.add("Abdomen", blob("lead", p, 0.17, seg=(4, 6), box=0.1) + gem(C[i], p + A((0, 0.10, 0.22)), 0.20, 0.36, n=5, R=rotm("x", 70), box=0.1) + join([limb("lead", [p, p + A((sn(q) * 0.30, 0.20, cs(q) * 0.30)), p + A((sn(q) * 0.45, -0.12, cs(q) * 0.45))], 0.025, n=3, sq=0, box=0) for q in range(20, 380, 60)]), gear=True)
    # (hurt: the lead gives; light comes through)
    for i in range(12):
        la, lo_ = (50, 18, -14)[i % 3], 30 * i + 15
        p = at(la, lo_)
        n = unit((p - o) / A((rx, ry, rz)))
        m.add("Abdomen", gem(("glow",) [0] if i % 2 else C[i % 5], p + n * 0.75, 0.30, 1.6, n=4, R=basis(n), box=0.3), phase=2, gear=True)
    m.add("Abdomen", blob("glow", o, (rx * 0.93, ry * 0.93, rz * 0.93), seg=(6, 10), box=0.1), phase=2, gear=True)
    orbit(m, 6, 3.6, lambda p, i, a: plate(C[i % 5], [(-0.35, -0.6), (0.30, -0.45), (0.45, 0.35), (0, 0.8), (-0.40, 0.3)], p, unit(A((cs(a), 0.2, sn(a)))), UP, 0.06, 0.02, edge="lead", edge_w=0.06, box=0.3), y=4.2, phase=2, parent="Body")
    return m


@design("wb_kiln")
def _(k):
    """Kiln: a real engine at last: a boiler with a face in the smokebox door, driving wheels, and a train of fire"""
    m = body(k, metal=(66, 68, 82), iron=(48, 50, 62), brass=(214, 160, 76), red=(172, 52, 46), glow=(255, 150, 60), flame=(255, 128, 44), flame2=(255, 220, 116), skin2=(110, 92, 84), claw=(150, 152, 166), lamp=(255, 240, 190), coal=(40, 36, 42), eye=(255, 206, 96), trim=(214, 160, 76), dark=(20, 18, 22), wood=(118, 76, 52), ember=(255, 96, 40))
    m.glow |= {"flame", "flame2", "lamp", "ember"}
    segs = ["Seg%d" % i for i in range(1, 12)]
    m.pieces = [p for p in m.pieces if p[0] in ("MandR", "MandL") or (p[0] in segs and "claw" in p[1].s and p[1].bounds()[1][1] < 1.0)]
    legs_ = [p for p in m.pieces if p[0] in segs]
    m.pieces = [p for p in m.pieces if p[0] not in segs] + legs_
    z = {j: float(m.joints[j]["at"][2]) for j in segs}
    Y = 1.55
    # the head: smokebox, door, lamp, funnel; a cow-catcher under it
    H = lathe("iron", [(-0.15, 1.12), (0.0, 1.22), (1.75, 1.22), (1.85, 1.10)], n=16, R=rotm("x", 90), at=(0, Y, -2.15), box=1.4)
    H = H + lathe("metal", [(-0.02, 1.08), (0.10, 1.04), (0.16, 0.5)], n=16, R=rotm("x", -90), at=(0, Y, -2.12), box=0.3) + ring("brass", (0, Y, -2.18), 1.14, 0.08, n=16, axis=(0, 0, 1), box=0) + join([block("brass", (sn(a) * 0.98, Y + cs(a) * 0.98, -2.24), (0.11, 0.11, 0.08), 0, rotm("z", -a), box=0) for a in range(0, 360, 45)])
    f = A((0, Y, -2.30))
    H = H + both_(lambda s: slit("dark", f + A((s * 0.42, 0.28, 0.02)), 0.52, 0.30, s * 14, -0.03) + slit("flame2", f + A((s * 0.42, 0.28, -0.03)), 0.38, 0.17, s * 14, -0.02) + limb("brass", [f + A((s * 0.12, 0.34, -0.02)), f + A((s * 0.82, 0.62, 0.02))], [0.06, 0.05], n=4, box=0))
    H = H + plate("dark", [(-0.62, 0.05), (0.62, 0.05), (0.48, -0.42), (0, -0.52), (-0.48, -0.42)], f + A((0, -0.20, 0.02)), (1, 0, 0), UP, 0.05, 0.0, box=0) + plate("flame", [(-0.52, 0), (0.52, 0), (0.40, -0.34), (0, -0.42), (-0.40, -0.34)], f + A((0, -0.20, -0.02)), (1, 0, 0), UP, 0.04, 0.0, box=0) + join([limb("iron", [f + A((x_, -0.14, -0.07)), f + A((x_ * 0.9, -0.66, -0.05))], 0.055, n=4, sq=0.3, box=0) for x_ in (-0.42, -0.14, 0.14, 0.42)])
    H = H + lathe("brass", [(0, 0.34), (0.20, 0.40), (0.26, 0.34)], n=12, R=rotm("x", -90), at=(0, Y + 0.98, -2.10), box=0.4) + blob("lamp", (0, Y + 0.98, -2.34), (0.28, 0.28, 0.10), seg=(4, 10), box=0) + block("iron", (0, Y + 0.70, -2.0), (0.62, 0.20, 0.35), 0.04, box=0.1)
    H = H + lathe("iron", [(0, 0.40), (0.28, 0.32), (1.05, 0.34), (1.45, 0.62), (1.62, 0.64), (1.66, 0.40)], n=12, at=(0, Y + 1.10, -1.35), box=0.9) + lathe("brass", [(1.40, 0.66), (1.52, 0.68)], n=12, at=(0, Y + 1.10, -1.35), box=0) + X.fire((0, Y + 2.65, -1.35), 1.2, 0.5, 5, slot="flame", core="flame2")
    H = H + hull("red", [(s * 1.25, 0.62, -1.75) for s in (1, -1)] + [(s * 1.25, 0.30, -1.80) for s in (1, -1)] + [(s * 1.10, 0.62, -2.05) for s in (1, -1)] + [(s * 1.10, 0.35, -2.10) for s in (1, -1)], box=0.4)
    m.add("Head", H)
    m.add("Head", join([limb("metal", [(x_ * 1.05, 0.55, -2.05), (x_ * 0.55, 0.06, -3.0 + 0.35 * abs(x_))], [0.08, 0.05], n=5, box=0.3) for x_ in (-1.0, -0.66, -0.33, 0, 0.33, 0.66, 1.0)]) + limb("red", [(-1.05, 0.08, -2.60), (-0.5, 0.06, -2.85), (0, 0.06, -3.02), (0.5, 0.06, -2.85), (1.05, 0.08, -2.60)], 0.09, n=5, box=0.3), gear=True)

    def wheel(x_, y_, z_, r_, sp=8):
        s = 1 if x_ > 0 else -1
        c = A((x_, y_, z_))
        return ring("red", c, r_, 0.10, n=14 if r_ > 0.7 else 10, axis=(1, 0, 0), box=0.4, w=0.16) + join([block("red", c, (0.07, 2 * r_, 0.10), 0, rotm("x", a), box=0) for a in range(0, 180, 360 // sp)]) + (lathe("brass", [(-0.10, 0.16), (0.14, 0.14)], n=7, R=rotm("z", -90 * s), at=c, box=0) if r_ > 0.5 else G())

    # its body: boiler, boiler with a dome, cab; then the tender and its wagons
    for i, j in enumerate(segs):
        a, b = z[j] - 0.05, (z[segs[i + 1]] if i < 10 else z[j] + 0.90) - 0.05
        c, L_ = (a + b) / 2, b - a
        if i < 3:
            g = lathe("metal", [(-L_ / 2, 1.05), (L_ / 2, 1.05)], n=12, R=rotm("x", 90), at=(0, Y, c), box=1.2) + ring("brass", (0, Y, a + 0.08), 1.08, 0.05, n=12, axis=(0, 0, 1), box=0) + block("iron", (0, 0.52, c), (1.7, 0.36, L_ + 0.06), 0.04, box=0.5) + both_(lambda s: limb("brass", [(s * 0.98, Y + 0.45, a), (s * 0.98, Y + 0.45, b)], 0.045, n=5, box=0))
            g = g + join([block("ember", (0, Y + 1.03 * cs(q), c), (0.18, 0.06, L_ * 0.55), 0, box=0) for q in ()]) + (wheel(1.22, 0.86, c, 0.80) + wheel(-1.22, 0.86, c, 0.80))
            if i == 1:
                g = g + lathe("brass", [(0, 0.44), (0.25, 0.42), (0.50, 0.24), (0.56, 0.05)], n=11, at=(0, Y + 0.98, c), box=0.4)
            if i == 2:
                g = g + limb("brass", [(0.35, Y + 0.95, c), (0.35, Y + 1.45, c)], 0.09, n=6, box=0.1) + lathe("brass", [(0, 0.15), (0.12, 0.16), (0.3, 0.05)], n=8, at=(0.35, Y + 1.42, c), box=0)
        elif i == 3:
            g = block("red", (0, 1.65, c), (2.35, 2.1, L_ - 0.04), 0.06, box=1.2) + hull("iron", [A((s * 1.35, 2.72, q)) for s in (1, -1) for q in (a - 0.1, b + 0.1)] + [A((s * 0.7, 3.10, q)) for s in (1, -1) for q in (a - 0.1, b + 0.1)], box=0.6) + both_(lambda s: block("flame2", (s * 1.18, 2.05, c), (0.06, 0.60, L_ * 0.55), 0.02, box=0) + block("brass", (s * 1.19, 1.55, c), (0.06, 0.10, L_ * 0.95), 0, box=0)) + wheel(1.24, 0.60, c, 0.55, 6) + wheel(-1.24, 0.60, c, 0.55, 6)
        elif i in (4, 7):
            g = block("iron", (0, 1.05, c), (2.2, 0.95, L_ - 0.08), 0.06, box=1.0) + both_(lambda s: block("brass", (s * 1.12, 1.50, c), (0.08, 0.10, L_ - 0.05), 0, box=0)) + join([rock("coal" if (q + i) % 3 else "ember", (-0.70 + 0.35 * q, 1.65 + 0.18 * ((q * 2 + i) % 3), c + 0.18 * (q % 2 * 2 - 1)), 0.34, q + i, box=0.2) for q in range(5)]) + X.fire((0.2, 1.85, c), 0.9, 0.38, 2, slot="flame", core="flame2", seed=i) + wheel(1.15, 0.46, c, 0.40, 6) + wheel(-1.15, 0.46, c, 0.40, 6)
        elif i in (5, 8):
            g = lathe("metal", [(-L_ / 2 + 0.05, 0.72), (-L_ / 2 + 0.12, 0.88), (L_ / 2 - 0.12, 0.88), (L_ / 2 - 0.05, 0.72)], n=12, R=rotm("x", 90), at=(0, 1.42, c), box=1.0) + ring("glow", (0, 1.42, c), 0.91, 0.06, n=12, axis=(0, 0, 1), box=0) + lathe("iron", [(0, 0.30), (0.18, 0.28), (0.24, 0.1)], n=9, at=(0, 2.26, c), box=0.1) + block("iron", (0, 0.55, c), (1.6, 0.30, L_), 0.03, box=0.3) + wheel(1.10, 0.44, c, 0.38, 6) + wheel(-1.10, 0.44, c, 0.38, 6)
        elif i in (6, 9):
            g = block("wood", (0, 1.30, c), (2.0, 1.45, L_ - 0.10), 0.05, box=1.0) + hull("iron", [A((s * 1.12, 2.02, q)) for s in (1, -1) for q in (a, b)] + [A((0, 2.42, q)) for q in (a, b)], box=0.4) + both_(lambda s: join([block("flame", (s * 1.01, 1.20 + 0.34 * q, c), (0.05, 0.14, L_ * 0.6), 0, box=0) for q in (0, 1)]) + block("iron", (s * 1.0, 0.78, c), (0.08, 0.14, L_), 0, box=0)) + wheel(1.10, 0.44, c, 0.38, 6) + wheel(-1.10, 0.44, c, 0.38, 6)
        else:
            g = block("red", (0, 1.25, c - 0.1), (1.9, 1.35, 0.85), 0.05, box=1.0) + hull("iron", [A((s * 1.08, 1.95, c + q)) for s in (1, -1) for q in (-0.55, 0.40)] + [A((0, 2.40, c + q)) for q in (-0.55, 0.40)], box=0.3) + block("iron", (0, 0.62, c + 0.55), (1.9, 0.14, 0.60), 0.03, box=0.2) + both_(lambda s: limb("brass", [(s * 0.85, 0.65, c + 0.80), (s * 0.85, 1.35, c + 0.80)], 0.05, n=4, box=0)) + limb("brass", [(-0.85, 1.35, c + 0.80), (0.85, 1.35, c + 0.80)], 0.05, n=4, box=0) + both_(lambda s: blob("ember", (s * 0.70, 1.75, c + 0.42), 0.16, seg=(4, 6), box=0)) + wheel(1.10, 0.44, c, 0.38, 6) + wheel(-1.10, 0.44, c, 0.38, 6)
        m.add(j, g)
        if i < 10:
            m.add(j, limb("iron", [(0, 0.55, b - 0.12), (0, 0.55, b + 0.14)], 0.13, n=5, box=0.1), gear=True)
        if i < 3:  # (the rods that turn its wheels)
            m.add(j, both_(lambda s: block("brass", (s * 1.40, 0.62, c), (0.07, 0.13, L_ + 0.04), 0, box=0)), gear=True)
    # (hurt: the firebox is open from end to end)
    m.add("Head", join([X.fire((sn(a) * 1.15, Y + cs(a) * 1.15, -1.95), 1.45, 0.50, 2, slot="flame", core="flame2", lean=(sn(a) * 0.7, 0, 0.4)) for a in range(-100, 101, 50)]), phase=2, gear=True)
    for i, j in enumerate(segs):
        c = z[j] + 0.4
        m.add(j, (join([bolt("flame2", [(s * 1.06, Y + 0.55, c - 0.35), (s * 1.10, Y + 0.10, c - 0.05), (s * 1.10, Y + 0.30, c + 0.05), (s * 1.06, Y - 0.35, c + 0.35)], 0.07, 0.05) for s in (1, -1)]) if i < 3 else X.fire((0, 2.2, c), 1.5, 0.55, 2, slot="flame", core="flame2", seed=i)), phase=2, gear=True)
    return m


@design("wb_lastwinter")
def _(k):
    """Last Winter: a white wolf, and the avalanche behind it that has not landed"""
    m = body(k, skin=(226, 234, 244), skin2=(188, 206, 226), hair=(240, 246, 252), ice=(150, 206, 242), ice2=(198, 232, 250), deep=(84, 138, 196), claw=(96, 128, 168), glow=(170, 226, 255), eye=(120, 214, 255), bone=(244, 250, 255), dark=(48, 62, 88), gum=(110, 146, 196), aur1=(120, 240, 196), aur2=(150, 170, 255))
    m.glow |= {"aur1", "aur2"}
    m.clear["ice"] = 0.08
    bare(m)
    lo, hi = box(m, "Body")
    m.pieces = [p for p in m.pieces if not (p[0] in ("Body", "Head") and set(p[1].s) <= {"ice", "hair", "horn", "glow"})]
    lo, hi = box(m, "Body")
    top = hi[1]
    # the wave: ribs of ice that rise from the hips and break over the shoulders
    for i in range(9):
        q = i / 8
        z = 1.45 - 2.75 * q
        h_ = 1.0 + 3.0 * q ** 1.15
        for s in (1, -1, 0) if i % 2 == 0 else (1, -1):
            x = s * (0.42 + 0.35 * q)
            b = A((x * 0.9, top - 0.40, z))
            k_ = 1.0 if s == 0 else 0.80 - 0.10 * (i % 2)
            P = [b, b + A((x * 0.45, h_ * 0.55 * k_, 0.30 + 0.1 * q)), b + A((x * 0.75, h_ * 0.95 * k_, 0.05 - 0.35 * q)), b + A((x * 0.80, h_ * 1.06 * k_, -0.45 - 1.15 * q))]
            m.add("Body", horn(("ice", "ice2", "deep")[(i + s + 1) % 3], P, 0.36 + 0.12 * q, 0.03, n=6, mid=2, flat=0.7, box=0.7), gear=True)
    # drifts along its sides, icicles under them
    for i in range(7):
        z = -1.35 + 0.45 * i
        for s in (1, -1):
            p = A((s * (hi[0] - 0.12), top - 0.75 - 0.05 * i, z))
            m.add("Body", blob("hair", p, (0.36, 0.42, 0.42), seg=(4, 7), jag=0.12, seed=i + 1, box=0.4) + join([spike("ice2", p + A((s * 0.10, -0.25, -0.12 + 0.24 * w)), p + A((s * 0.14, -0.85 - 0.35 * ((i + w) % 3) / 2, -0.12 + 0.24 * w)), 0.09, n=5, box=0.1) for w in (0, 1)]), gear=True)
    # a ruff like a frozen fall, beard and brows; two sabres; ears tipped with ice
    c, r, J = hr_(m)
    for w, (n, rr, L) in enumerate(((13, 0.92, 1.75), (11, 0.70, 1.25))):
        for i in range(n):
            a = -140 + 280 * i / (n - 1)
            p = c + A((sn(a) * rr * 0.95, -cs(a) * rr * 0.95 + 0.05, 0.55 - 0.25 * w))
            m.add(J, tuft("ice2" if (i + w) % 3 == 0 else "hair", p, (sn(a) * 0.8, -cs(a) * 0.9 - 0.25, 0.55), L * (0.8 + 0.4 * ((i * 7) % 3) / 2), 0.42, 0.18, thick=0.4), gear=True)
    l2, h2 = box(m, "Head")
    for s in (1, -1):
        m.add(J, horn("bone", [A((s * 0.26, c[1] - 0.18, l2[2] + 0.42)), A((s * 0.32, c[1] - 0.75, l2[2] + 0.22)), A((s * 0.28, c[1] - 1.35, l2[2] + 0.40))], 0.11, 0.015, n=6, mid=1, box=0.3) + crystals("ice", c + A((s * 0.42, 0.55, 0.05)), (s * 0.5, 1, 0.45), 4, 1.25, 0.24, 0.45, 2, k=5) + tuft("hair", c + A((s * 0.30, 0.28, -0.60)), (s * 1.0, 0.35, 0.4), 0.75, 0.24, 0.0, thick=0.4), gear=True)
    jl, jh = box(m, "Jaw")
    m.add("Jaw", join([spike("ice2", (x_, jl[1] + 0.10, jl[2] + 0.35 + 0.35 * abs(x_)), (x_ * 1.15, jl[1] - 0.70 - 0.5 * (1 - abs(x_) / 0.3), jl[2] + 0.45 + 0.35 * abs(x_)), 0.09, n=5, box=0.1) for x_ in (-0.24, -0.12, 0, 0.12, 0.24)]), gear=True)
    for j in ("ShinR1", "ShinL1", "ShinR2", "ShinL2"):
        l2, h2 = box(m, j)
        s = 1 if "R" in j else -1
        m.add(j, join([gem(("ice", "deep", "ice2")[q], A((s * (abs(h2[0] if s > 0 else l2[0]) - 0.12), l2[1] + 0.55 + 0.28 * q, (l2[2] + h2[2]) / 2 + 0.15 * q)), 0.17, 0.85, n=5, R=rotm("z", -s * 24), box=0.2) for q in range(3)]), gear=True)
    t = [j for j in m.order if j.startswith("Tail")][-1]
    l2, h2 = box(m, t)
    m.add(t, join([gem(("ice", "ice2")[i % 2], A((sn(a) * 0.22, (l2[1] + h2[1]) / 2 + cs(a) * 0.22, h2[2] + 0.35)), 0.22, 1.6, n=5, R=basis(unit(A((sn(a) * 0.45, cs(a) * 0.45 + 0.2, 1)))), box=0.3) for i, a in enumerate(range(0, 360, 60))]), gear=True)
    # (hurt: the sky it brings with it)
    for i, (sl, R_, y_) in enumerate((("aur1", 3.2, 0.0), ("aur2", 3.8, 0.35))):
        P = [A((sn(a) * R_ * 0.9, top + 1.2 + y_ + 0.35 * sn(a * 3 + 60 * i), 0.9 + cs(a) * 0.6)) for a in range(-90, 91, 15)]
        for q in range(len(P) - 1):
            m.add("Body", hull(sl, [P[q], P[q + 1], P[q] + A((0, 1.5 + 0.35 * (q % 2), 0.25)), P[q + 1] + A((0, 1.5 + 0.35 * ((q + 1) % 2), 0.25)), P[q] + A((0, 0, 0.06)), P[q + 1] + A((0, 0, 0.06))], box=0.1), phase=2, gear=True)
    erupt(m, "Body", ("glow", "ice"), 8, 1.5, 0.34, "crystal", lambda p, d: abs(d[0]) + d[1] * 0.2, 5)
    return m


@design("wb_vigil")
def _(k):
    """Vigil: nobody is on the throne, and the throne is what fights you"""
    m = mk.new(dict(k, id=k["boss"]["kind"]), stone=(62, 58, 84), stone2=(44, 42, 62), stone3=(92, 88, 118), silver=(206, 200, 232), silver2=(150, 146, 182), cloth=(54, 36, 84), cloth2=(38, 26, 62), glow=(178, 208, 255), eye=(200, 224, 255), void=(12, 10, 22), moon=(232, 234, 255), gem_=(146, 120, 236), metal=(110, 108, 138), trim=(206, 200, 232), dark=(16, 14, 26))
    m.id, m.kind = k["id"], k
    m.glow |= {"moon"}
    F = m.F
    hip = A((0, 1.6, 0.1))
    m.joint("Torso", None, hip)
    T = lambda g, **o: m.add("Torso", g, **o)  # noqa: E731
    # dais, seat, the tall back of it
    T(block("stone2", (0, 0.25, 0.1), (3.5, 0.50, 3.1), 0.08, box=0.8) + block("stone", (0, 0.68, 0.2), (2.9, 0.40, 2.5), 0.07, box=0.8) + block("silver2", (0, 0.50, 0.1), (3.3, 0.08, 2.9), 0.02, box=0))
    T(block("stone", (0, 1.30, 0.35), (2.35, 0.95, 1.9), 0.10, box=1.0) + block("cloth", (0, 1.86, 0.15), (1.75, 0.24, 1.55), 0.08, box=0.5) + block("silver", (0, 1.72, -0.62), (2.2, 0.12, 0.10), 0.02, box=0) + plate("stone3", [(-0.8, 0), (0.8, 0), (0.55, -0.62), (0, -0.85), (-0.55, -0.62)], (0, 1.62, -0.64), (1, 0, 0), UP, 0.07, 0.03, edge="silver", edge_w=0.07, box=0.2))
    B = [(-1.18, 0), (1.18, 0), (1.30, 2.4), (1.05, 3.5), (0.55, 4.1), (0, 4.95), (-0.55, 4.1), (-1.05, 3.5), (-1.30, 2.4)]
    T(plate("stone", B, (0, 1.6, 1.05), (1, 0, 0), (0, 1, 0.10), 0.34, 0.08, edge="silver", edge_w=0.13, box=1.6) + plate("cloth", [(x_ * 0.70, 0.30 + y_ * 0.76) for x_, y_ in B], (0, 1.6, 0.84), (1, 0, 0), (0, 1, 0.10), 0.08, 0.04, box=0.3) + join([blob("silver", (x_, 1.95 + y_, 0.76 + 0.10 * y_), 0.07, seg=(3, 5), box=0) for x_, y_ in ((-0.4, 0.9), (0.4, 0.9), (0, 1.5), (-0.4, 2.1), (0.4, 2.1), (0, 2.7))]))
    for s in (1, -1):  # posts with lamps, wings of blades behind
        T(limb("stone2", [(s * 1.42, 0.8, 1.05), (s * 1.50, 5.2, 1.45)], [0.20, 0.15], n=7, box=0.8) + join([ring("silver", (s * (1.42 + 0.02 * q), 0.8 + 1.1 * q, 1.05 + 0.10 * q), 0.22, 0.05, n=8, box=0) for q in range(1, 4)]) + spike("silver", (s * 1.50, 5.2, 1.45), (s * 1.55, 6.6, 1.60), 0.20, n=4, box=0.4) + gem("glow", (s * 1.50, 5.25, 1.45), 0.24, 0.5, n=6, box=0.1))
        for i in range(4):
            a = 18 + 20 * i
            T(plate("metal" if i % 2 else "stone3", [(-0.13, 0), (0.13, 0), (0.20, (3.0 - 0.45 * i) * 0.7), (0, 3.0 - 0.45 * i), (-0.20, (3.0 - 0.45 * i) * 0.7)], (s * 1.25, 3.4 - 0.45 * i, 1.55), (cs(a), -s * sn(a), 0), (s * sn(a), cs(a), 0.12), 0.07, 0.03, edge="silver", edge_w=0.05, box=0.5), gear=True)
        # an arm of stone each side with a beast's skull on the end of it
        T(block("stone", (s * 1.42, 2.55, 0.05), (0.42, 0.34, 1.85), 0.06, box=0.6) + block("stone2", (s * 1.42, 1.75, 0.55), (0.36, 1.4, 0.5), 0.05, box=0.5) + block("stone2", (s * 1.42, 1.75, -0.60), (0.32, 1.35, 0.32), 0.05, box=0.4) + blob("silver", (s * 1.42, 2.62, -0.98), (0.26, 0.26, 0.34), seg=(4, 7), box=0.2) + spike("silver", (s * 1.52, 2.80, -0.85), (s * 1.78, 3.25, -0.65), 0.09, n=4, box=0) + spike("silver", (s * 1.32, 2.80, -0.85), (s * 1.10, 3.25, -0.65), 0.09, n=4, box=0) + blob("dark", (s * 1.52, 2.68, -1.22), 0.07, seg=(3, 5), box=0) + blob("dark", (s * 1.32, 2.68, -1.22), 0.07, seg=(3, 5), box=0))
    # the mantle left on it: thrown over the seat, down the steps
    T(plate("cloth2", [(-0.72, 0), (0.72, 0), (0.95, -1.5), (0.55, -1.35), (0.25, -1.85), (-0.15, -1.45), (-0.55, -1.75), (-0.90, -1.4)], (0, 1.98, -0.68), (1, 0, 0), (0, 1, 0.22), 0.07, 0.02, edge="silver", edge_w=0.06, box=0.4), gear=True)
    # who is not there: a crown at the height of a head, two eyes, a collar with no neck in it
    n0 = A((0, 3.85, 0.15))
    m.joint("Head", "Torso", n0)
    h = A((0, 4.75, 0.05))
    F.update(chest=A((0, 3.0, -0.3)), headc=h, headr=0.60, hip=hip)
    m.add("Head", blob("void", h + A((0, -0.05, 0.05)), (0.46, 0.60, 0.40), seg=(6, 9), box=0.8) + both_(lambda s: slit("moon", h + A((s * 0.19, 0.05, -0.38)), 0.30, 0.10, s * 12, -0.02)) + crownring("silver", h + A((0, 0.52, 0.05)), 0.62, 1.15, 9, "gem_") + spike("silver", h + A((0, 0.70, -0.55)), h + A((0, 2.2, -0.62)), 0.17, n=4, flat=0.5, box=0.3))
    m.add("Head", join([plate("silver2" if i % 2 else "silver", [(-0.24, 0), (0.24, 0), (0.30, 0.62), (0, 1.0), (-0.30, 0.62)], h + A((sn(a) * 0.52, -1.10, 0.10 - cs(a) * 0.46)), (cs(a), 0, sn(a)), unit(A((sn(a) * 0.65, 1, -cs(a) * 0.65))), 0.06, 0.03, box=0.3) for i, a in enumerate(range(60, 301, 40))]) + limb("void", [h - A((0, 0.45, 0)), n0 - A((0, 0.3, 0))], [0.30, 0.42], n=7, box=0.3), gear=True)
    # his shoulders, and two gauntlets with nothing between
    sh = A((1.55, 3.75, -0.05))
    m.jpair("Arm", "Torso", sh)
    e, w = sh + A((0.62, -0.95, -0.35)), sh + A((0.65, -1.75, -1.15))
    m.pair("Arm", hull("metal", [sh + A(p) for p in ((-0.75, 0.05, -0.55), (-0.75, 0.05, 0.55), (0.55, -0.25, -0.60), (0.55, -0.25, 0.60), (0.20, 0.55, -0.35), (0.20, 0.55, 0.35), (-0.55, 0.50, 0))], box=0.9) + plate("silver", [(-0.5, 0), (0.5, 0), (0.62, -0.5), (0, -0.85), (-0.62, -0.5)], sh + A((0.55, -0.10, 0)), (0, 0, 1), unit(A((-0.45, 1, 0))), 0.08, 0.04, box=0.3) + spike("silver", sh + A((0.20, 0.50, 0)), sh + A((0.75, 1.55, 0.15)), 0.20, n=5, box=0.3) + limb("void", [sh, e], [0.30, 0.22], n=7, box=0.5))
    m.jpair("Fore", "Arm*", e)
    m.pair("Fore", limb("void", [e, w], [0.20, 0.18], n=6, box=0.3) + lathe("metal", [(-0.05, 0.26), (0.15, 0.30), (0.85, 0.42), (0.95, 0.46), (0.98, 0.36)], n=9, R=basis(unit(e - w)), at=w, box=0.8) + ring("silver", lerp(w, e, 0.75), 0.45, 0.06, n=10, axis=tuple(unit(e - w)), box=0) + blob("metal", w + A((0, -0.10, -0.15)), (0.36, 0.28, 0.40), seg=(4, 8), box=0.4) + join([limb("silver2", [w + A((-0.26 + 0.17 * i, -0.15, -0.42)), w + A((-0.30 + 0.20 * i, -0.38, -0.75)), w + A((-0.26 + 0.17 * i, -0.70, -0.72))], [0.10, 0.09, 0.03], n=5, box=0.2) for i in range(4)]))
    F.update(grip=w + A((0, -0.3, -0.5)), hand=w + A((0, -0.3, -0.5)), handJ="Fore", sh=sh)
    # the moon it holds court under: a great thin crescent, on a joint of its own
    o = A((0, 4.7, 1.95))
    m.joint("Tumble1", "Torso", o)
    P = [o + A((sn(a) * 2.75, cs(a) * 2.75, 0)) for a in range(-145, 146, 14)]
    m.add("Tumble1", limb("moon", P, [(0.03 + 0.34 * math.cos(math.radians(a * 0.61)), 0.10) for a in range(-145, 146, 14)], n=6, box=0.6) + join([gem("gem_", o + A((sn(a) * 3.35, cs(a) * 3.35, 0)), 0.17, 0.52, n=4, R=rotm("z", -a), box=0) for a in (-90, -60, -30, 0, 30, 60, 90)]), gear=True)
    # chains from the posts to the dais
    for s in (1, -1):
        T(limb("silver2", [(s * 1.52, 4.6, 1.35), (s * 2.05, 2.4, 0.8), (s * 1.75, 0.5, 0.2)], 0.05, n=4, sq=0.3, box=0.1), gear=True)
    # (hurt: the seat is taken)
    T(join([X.fire((sn(a) * 0.55, 2.0, 0.15 - cs(a) * 0.45), 2.2, 0.50, 4, slot="glow", core="moon", seed=i) for i, a in enumerate(range(0, 360, 60))]) + blob("glow", (0, 2.9, 0.15), (0.62, 0.95, 0.45), seg=(5, 9), box=0.2), phase=2, gear=True)
    m.add("Head", join([X.fire(h + A((sn(a) * 0.62, 0.75, -cs(a) * 0.62)), 1.3, 0.28, 3, slot="glow", core="moon") for a in range(0, 360, 45)]), phase=2, gear=True)
    cracks(m, "Torso", "glow", 7, 1.4, 0.10, FRONT, 3)
    orbit(m, 6, 3.2, lambda p, i, a: crownring("silver", p, 0.40, 0.55, 6, None), y=3.2, phase=2)
    return m
