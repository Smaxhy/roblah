"""the last places' own bosses and mid-bosses (Games/BitLeveling/DungeonPlaces): glass wood, spine, kings, first gate"""
from mk_boss import *  # noqa: F401,F403
from mk_boss import A, G, K, W, X, math, np
from mk_fam_boss3 import key
from mk_fam_boss4 import design
from mk_fam_boss8 import UP
from mk_fam_boss9 import crownring
from mk_fam_kin2 import both_, slit
import mk_kinds as mk


def cut(m, *js):
    """these joints and all that hangs from them, gone"""
    gone = set()
    for j in js:
        if j in m.joints:
            gone |= set(kids(m, j))
    m.pieces = [p for p in m.pieces if p[0] not in gone]
    for j in gone:
        m.joints.pop(j, None)
    m.order = [j for j in m.order if j not in gone]
    return m


def bolt(slot, pts, r0, r1=0.03):
    """lightning: straight runs with sharp corners"""
    n = len(pts) - 1
    return join([limb(slot, [pts[i], pts[i + 1]], [r0 + (r1 - r0) * i / n, r0 + (r1 - r0) * (i + 1) / n], n=5, box=0.3) for i in range(n)])


# ── the glass wood ───────────────────────────────────────────────────────────
@design("tb_glasswood")
def _(k):
    """the Stag Struck Twice: the first bolt gave it antlers, the second never left"""
    m = body(k, skin=(150, 196, 204), skin2=(206, 234, 236), horn=(238, 248, 255), hair=(176, 226, 236), glass=(168, 224, 232), glow=(150, 214, 255), hoof=(70, 92, 112), eye=(214, 244, 255), cloth=(78, 108, 132), white=(246, 252, 255), burnt=(56, 62, 76))
    m.glow |= {"white"}
    m.clear["glass"] = 0.25
    c, r = A(m.F["headc"]), m.F["headr"]
    bare(m, "Head", "Neck", "Body")
    shedslots(m, "Head", {"horn", "rune", "glow", "trim"})
    for s in (1, -1):
        b = c + A((s * 0.22, 0.42, 0.15))
        P = [b, b + A((s * 0.55, 0.85, 0.15)), b + A((s * 0.35, 1.25, 0.05)), b + A((s * 1.25, 2.15, 0.20)), b + A((s * 1.00, 2.50, 0.10)), b + A((s * 1.75, 3.55, 0.0))]
        m.add("Head", bolt("horn", P, 0.17, 0.05), gear=True)
        m.add("Head", join([bolt("horn", [P[1], P[1] + A((s * 0.75, 0.30, -0.25)), P[1] + A((s * 0.70, 0.62, -0.30)), P[1] + A((s * 1.35, 1.05, -0.45))], 0.11, 0.03), bolt("horn", [P[3], P[3] + A((s * 0.85, 0.15, -0.1)), P[3] + A((s * 0.80, 0.45, -0.1)), P[3] + A((s * 1.45, 0.85, -0.15))], 0.10, 0.03), bolt("horn", [P[2], P[2] + A((-s * 0.30, 0.60, -0.1)), P[2] + A((-s * 0.10, 0.75, -0.1)), P[2] + A((-s * 0.22, 1.45, -0.15))], 0.09, 0.03)]), gear=True)
        m.add("Head", join([blob("glow", p, 0.15 - 0.02 * i, seg=(3, 6), box=0) for i, p in enumerate((P[1], P[2], P[3], P[4]))]), gear=True)
    # a mane, a back and knees of broken pane
    nl, nh = box(m, "Neck")
    for i in range(9):
        t = i / 8
        p = A((0, nl[1] + 0.75 + (nh[1] - nl[1] - 0.7) * t, nh[2] - 0.15 - (nh[2] - nl[2] - 0.75) * t))
        for s in (1, -1):
            m.add("Neck", gem("glass" if i % 2 else "skin2", p + A((s * 0.22, 0.10, 0.20)), 0.26, 1.15 - 0.35 * t, n=4, low=0.35, R=basis(unit(A((s * 0.75, 0.8, 0.9)))), box=0.3), gear=True)
    erupt(m, "Body", ("glass", "skin2"), 9, 0.95, 0.26, "crystal", BACK, 5, phase=0, apart=0.35)
    for j in ("ShinR1", "ShinL1", "ShinR2", "ShinL2"):
        lo, hi = box(m, j)
        s = 1 if "R" in j else -1
        m.add(j, gem("glass", A((s * 0.42, hi[1] - 0.15, (lo[2] + hi[2]) / 2)), 0.20, 0.72, n=4, R=rotm("z", -s * 22), box=0.2), gear=True)
    # (the burn down its side, where the first one came in; hurt: the second finds the way out)
    lo, hi = box(m, "Body")
    for s in (1, -1):
        m.add("Body", bolt("burnt", [A((s * (hi[0] - 0.02), hi[1] - 0.45, -0.9)), A((s * (hi[0] + 0.02), hi[1] - 0.75, -0.35)), A((s * (hi[0] + 0.0), hi[1] - 0.55, -0.1)), A((s * (hi[0] - 0.02), hi[1] - 0.95, 0.75))], 0.09, 0.04), gear=True, until=2)
        m.add("Body", bolt("white", [A((s * (hi[0] + 0.02), hi[1] - 0.45, -0.9)), A((s * (hi[0] + 0.05), hi[1] - 0.75, -0.35)), A((s * (hi[0] + 0.03), hi[1] - 0.55, -0.1)), A((s * (hi[0] + 0.02), hi[1] - 0.95, 0.75))], 0.11, 0.05), phase=2, gear=True)
    q = c + A((0, 2.2, 0.2))
    m.add("Head", join([bolt("glow", [q + A((-1.2, 0.0 + y, 0)), q + A((-0.55, 0.35 + y, 0.1)), q + A((-0.35, -0.05 + y, 0)), q + A((0.35, 0.40 + y, 0.1)), q + A((0.55, 0.0 + y, 0)), q + A((1.2, 0.25 + y, 0))], 0.08, 0.06) for y in (0, 1.0)]), phase=2, gear=True)
    erupt(m, "Body", "glow", 9, 1.35, 0.30, "crystal", BACK, 8)
    rage(m, "glow", back=None, crack=False)
    return m


def shedslots(m, J, slots):
    m.pieces = [p for p in m.pieces if not (p[0] == J and set(p[1].s) <= set(slots))]
    return m


@design("mid_glasswood")
def _(k):
    """the Woodcutter: glass will not grow back, and he has not stopped"""
    m = body(k, "minotaur_raider", skin=(206, 178, 156), torso=(158, 58, 56), sleeve=(158, 58, 56), legs=(66, 74, 98), foot=(62, 48, 42), hair=(222, 214, 204), glass=(150, 218, 230), glass2=(206, 240, 246), wood=(112, 82, 60), metal=(150, 162, 178), glow=(170, 232, 255), strap=(70, 50, 40), check=(52, 40, 50), white=(240, 236, 226), eye=(196, 240, 255), leather=(84, 62, 48), horn=(150, 218, 230))
    m.clear["glass"] = 0.2
    drop(m)
    c, r, J = hr_(m)
    cut(m, "Tail", "Jaw")
    m.pieces = [p for p in m.pieces if p[0] != J]
    # his own head: a round wool cap, a frozen beard to the belt, two pale eyes
    m.add(J, blob("skin", c + A((0, -0.05, -0.02)), (0.62 * r, 0.72 * r, 0.62 * r), seg=(6, 9), box=1.0) + blob("skin", c + A((0, -0.12 * r, -0.70 * r)), (0.17 * r, 0.20 * r, 0.20 * r), seg=(4, 6), box=0) + limb("skin", [c + A((0, -0.4 * r, 0.1)), c + A((0, -1.15 * r, 0.30))], [0.45 * r, 0.52 * r], n=7, box=0.3) + both_(lambda s: slit("dark", c + A((s * 0.26 * r, 0.08 * r, -0.57 * r)), 0.36 * r, 0.18 * r, s * 10, -0.03) + slit("eye", c + A((s * 0.26 * r, 0.08 * r, -0.62 * r)), 0.24 * r, 0.10 * r, s * 10, -0.02)))
    onhead(m, lathe("check", [(0.30, 0.74), (0.52, 0.76), (0.58, 0.62)], n=11, box=0.2) + lathe("torso", [(0.45, 0.70), (0.85, 0.58), (1.12, 0.25), (1.18, 0.05)], n=11, box=0.6) + blob("white", (0, 1.24, 0), 0.20, seg=(4, 7), box=0.1) + both_(lambda s: blob("torso", (s * 0.66, 0.02, 0.08), (0.14, 0.34, 0.26), seg=(4, 6), box=0.1)))
    for i in range(9):
        a = -64 + 16 * i
        m.add(J, tuft("hair" if i % 3 else "glass2", c + A((sn(a) * 0.52 * r, -0.38 * r, -cs(a) * 0.52 * r)), (sn(a) * 0.35, -1, -0.30), (2.1 - 0.9 * abs(i - 4) / 4) * r, 0.36 * r, 0.04, thick=0.5), gear=True)
    # the axe: a tree's heart, split; its head is one great pane
    H = limb("wood", [(0, -1.9, 0), (0, 2.5, 0)], [0.10, 0.12], n=7, box=0.9) + join([ring("strap", (0, y, 0), 0.13, 0.035, n=7, box=0) for y in (-0.6, -0.35, 1.45)])
    H = H + block("metal", (0, 2.15, 0), (0.34, 0.75, 0.30), 0.05, box=0.4)
    H = H + plate("glass", [(0.10, -0.42), (0.75, -0.75), (1.35, -1.35), (1.62, -0.45), (1.62, 0.50), (1.25, 1.25), (0.70, 0.62), (0.10, 0.42)], (0, 2.15, 0), (0, 0, -1), UP, 0.10, 0.06, edge="glass2", edge_w=0.16, box=1.2) + plate("glass", [(-0.10, -0.32), (-0.70, -0.45), (-0.95, 0), (-0.70, 0.45), (-0.10, 0.32)], (0, 2.15, 0), (0, 0, -1), UP, 0.10, 0.06, edge="glass2", edge_w=0.10, box=0.5)
    hold(m, H, tilt=34, out=16)
    # what he has cut today
    F = G()
    for i, (x, y, L_) in enumerate(((-0.42, 0, 2.7), (0.42, 0.02, 2.4), (0, 0.10, 2.9), (-0.22, 0.62, 2.5), (0.25, 0.66, 2.7), (0.02, 1.15, 2.2))):
        F = F + limb("glass" if i % 2 else "glass2", [(-L_ / 2, y, 0.35 + x), (L_ / 2, y + 0.06, 0.35 + x)], 0.30, n=6, box=0.8) + blob("white", (L_ / 2, y + 0.06, 0.35 + x), (0.06, 0.22, 0.22), seg=(3, 6), box=0)
    F = F + both_(lambda s: limb("strap", [(s * 0.6, -0.35, -0.25), (s * 0.6, -0.38, 0.75), (s * 0.6, 0.75, 1.15), (s * 0.6, 1.55, 0.45), (s * 0.6, 0.7, -0.30), (s * 0.6, -0.35, -0.25)], 0.05, n=4, box=0))
    back(m, F, 0.62, 0.05)
    lo, hi = box(m, "Torso")
    for x in (-0.45, 0, 0.45):  # (the checks of his shirt)
        m.add("Torso", limb("check", [p for p, d in ((m_[0] + m_[1] * 0.02, 0) for m_ in skin(m, "Torso", 5, lambda p, d, x=x: -d[2] * 1.2 - abs(p[0] - x * hi[0]) * 2, 3, 0.28))] or [(x, hi[1] - 0.5, lo[2]), (x, lo[1] + 0.5, lo[2])], 0.03, n=4, sq=0, box=0), gear=True) if False else None
    for s in (1, -1):
        m.add("Arm" + ("R" if s > 0 else "L"), crystals("glass", A(m.joints["ArmR"]["at"]) * A((s, 1, 1)) + A((s * 0.12, 0.25, 0.05)), (s * 0.5, 1, 0.1), 5, 0.75, 0.24, 0.5, 3, k=5), gear=True)
    # (hurt: the wood has begun to grow in him)
    erupt(m, "Torso", ("glow", "glass"), 10, 1.5, 0.34, "crystal", BACK, 4)
    for q in "RL":
        erupt(m, "Fore" + q, "glow", 4, 0.8, 0.22, "crystal", lambda p, d: abs(d[0]), 3)
    rage(m, "glow", back=None)
    return m


# ── the world's spine ────────────────────────────────────────────────────────
@design("tb_worldspine")
def _(k):
    """What the Mountains Grew On: ridges, ruins and a road along its back, and one ember still in its ribs"""
    m = body(k, bone=(224, 212, 182), stone=(120, 116, 120), stone2=(150, 144, 142), snow=(236, 242, 248), wing=(96, 90, 98), claw=(74, 70, 76), glow=(255, 150, 66), moss=(104, 130, 78), trim=(206, 180, 120), roof=(96, 74, 70), dark=(34, 28, 32), horn=(140, 132, 128), pine=(62, 92, 70), eye=(255, 190, 96))
    broad(m, 1.45, 1.05, 1.10)
    grow(m, "WingR", 0.72)
    grow(m, "WingL", 0.72)
    grow(m, "Head", 1.45)
    lo, hi = box(m, "Body")
    # the mountains, first the highest
    Z = [lo[2] + 0.55, lo[2] + 1.15, 0.15, 0.75, hi[2] - 0.15]
    for i, (z, h_, w) in enumerate(zip(Z, (1.20, 1.95, 2.45, 1.80, 1.10), (0.52, 0.66, 0.78, 0.66, 0.50))):
        x = (-0.20, 0.25, -0.12, 0.28, 0)[i]
        b = A((x, hi[1] - 0.55, z))
        g = hull("stone" if i % 2 else "stone2", [b + A((sn(a) * w * (0.8 + 0.3 * ((i + a) % 3) / 2), 0.1 * (a % 5), -cs(a) * w)) for a in range(0, 360, 60)] + [b + A((0.05, h_, 0.05)), b + A((0.18, h_ * 0.75, -0.12)), b + A((-0.16, h_ * 0.62, 0.14))], box=1.0)
        t = b + A((0.05, h_, 0.05))
        g = g + hull("snow", [t + A((0, 0.05, 0))] + [t + A((sn(a) * w * 0.36, -h_ * (0.26 + 0.08 * (a % 7) / 6), -cs(a) * w * 0.36)) for a in range(0, 360, 60)], box=0.2)
        m.add("Body", g, gear=True)
    for i, (x, z, h_) in enumerate(((-0.62, -0.5, 0.55), (-0.72, -0.1, 0.42), (0.75, 0.35, 0.50), (0.62, 0.65, 0.38))):
        p = A((x, hi[1] - 0.45, z))
        m.add("Body", join([spike("pine", p + A((0, h_ * 0.30 * q, 0)), p + A((0, h_ * (0.75 + 0.30 * q), 0)), h_ * (0.36 - 0.09 * q), n=6, box=0.1) for q in range(3)]), gear=True)
    # a gatehouse nobody remembers building, its pillars, and the road going on over the tail
    p = A((0.78, hi[1] - 0.45, -0.55))
    m.add("Body", block("trim", p + A((0, 0.05, 0)), (0.62, 0.16, 0.72), 0.03, box=0.3) + join([limb("snow", [p + A((x, 0.1, z)), p + A((x, 0.72, z))], 0.07, n=6, box=0.1) for x in (-0.22, 0.22) for z in (-0.26, 0.26)]) + block("trim", p + A((0, 0.76, 0)), (0.66, 0.10, 0.76), 0.02, box=0.1) + hull("roof", [p + A((x, 0.81, z)) for x in (-0.36, 0.36) for z in (-0.40, 0.40)] + [p + A((0, 1.08, z)) for z in (-0.40, 0.40)], box=0.2), gear=True)
    for i, j in enumerate(("Tail", "Tail2", "Tail3")):
        l2, h2 = box(m, j)
        z = (l2[2] + h2[2]) / 2
        m.add(j, hull("stone", [A((s * 0.26, h2[1] - 0.30, z + q * 0.36)) for s in (1, -1) for q in (1, -1)] + [A((0.04, h2[1] + 0.72 - 0.16 * i, z + 0.08)), A((-0.05, h2[1] + 0.50 - 0.12 * i, z - 0.10))], box=0.5) + rock("moss", A((0.1, h2[1] - 0.02, z - 0.28)), (0.20, 0.10, 0.18), i + 1, box=0.1), gear=True)
    # the skull of something that was a continent: a brow of cliff, two horns, a jaw of stalactites
    c, r, J = hr_(m)
    m.add(J, hull("stone2", [c + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.50, 0.20, -0.25), (0.62, 0.20, 0.45), (0.22, 0.62, -0.05), (0.30, 0.55, 0.55), (0.18, 0.30, -0.62))], box=0.8), gear=True)
    for s in (1, -1):
        m.add(J, horn("horn", [c + A((s * 0.42, 0.30, 0.40)), c + A((s * 1.05, 0.75, 0.75)), c + A((s * 1.35, 1.45, 0.45)), c + A((s * 1.15, 2.05, -0.15))], 0.24, 0.03, n=7, mid=2, rings=3, box=0.5), gear=True)
    # (what is left of the fire it swallowed; hurt: every mountain on it wakes)
    m.add("Body", gem("glow", (0, (lo[1] + hi[1]) / 2 - 0.05, -0.45), 0.42, 0.62, n=6, box=0.3), gear=True)
    for i, z in enumerate(Z):
        x = (-0.20, 0.25, -0.12, 0.28, 0)[i]
        h_ = (1.20, 1.95, 2.45, 1.80, 1.10)[i]
        m.add("Body", X.fire((x + 0.05, hi[1] - 0.68 + h_, z + 0.05), 1.0, 0.44, 4, slot="glow", core="snow"), phase=2, gear=True)
        m.add("Body", bolt("glow", [A((x + 0.05, hi[1] - 0.80 + h_, z - 0.18)), A((x - 0.10, hi[1] - 0.90 + h_ * 0.60, z - 0.36)), A((x + 0.12, hi[1] - 0.75 + h_ * 0.30, z - 0.50))], 0.08, 0.06), phase=2, gear=True)
    rage(m, "glow", back=None, arms=False)
    return m


@design("mid_worldspine")
def _(k):
    """the Marrow Miner: a lamp, a pick made of a rib, and a barrel of what mountains have inside"""
    m = body(k, "hill_giant", skin=(176, 142, 122), torso=(92, 78, 70), sleeve=(150, 128, 104), legs=(72, 66, 74), hair=(196, 120, 64), metal=(156, 160, 168), bone=(238, 226, 194), wood=(118, 82, 56), glow=(255, 176, 84), lamp=(255, 232, 160), trim=(214, 170, 84), marrow=(255, 146, 92), strap=(66, 46, 38), foot=(50, 42, 42), leather=(96, 68, 50), eye=(255, 214, 130))
    m.glow |= {"lamp"}
    drop(m)
    bare(m)
    c, r, J = hr_(m)
    onhead(m, lathe("metal", [(0.32, 1.22), (0.40, 1.24), (0.48, 0.98), (0.85, 0.88), (1.15, 0.52), (1.24, 0.1)], n=12, box=0.9) + limb("trim", [(0, 0.50, -1.0), (0, 1.15, -0.62), (0, 1.32, 0.1), (0, 1.0, 0.80)], [0.09, 0.10, 0.10, 0.08], n=5, box=0.1) + lathe("trim", [(0, 0.34), (0.26, 0.38), (0.30, 0.30)], n=10, R=rotm("x", -90), at=(0, 0.74, -0.88), box=0.4) + lathe("lamp", [(0.24, 0.30), (0.34, 0.26)], n=10, R=rotm("x", -90), at=(0, 0.74, -0.88), box=0.1))
    beard(m, "hair", 1.5, 7, 0.42)
    # the pick: a rib on a rib
    P = limb("wood", [(0, -2.0, 0), (0, 2.6, 0)], [0.13, 0.15], n=7, box=0.9) + horn("bone", [A((0, 2.45, 0.05)), A((0, 2.62, -0.95)), A((0, 2.30, -1.85)), A((0, 1.55, -2.45))], 0.26, 0.03, n=7, mid=2, box=0.8) + horn("bone", [A((0, 2.45, -0.05)), A((0, 2.62, 0.85)), A((0, 2.30, 1.55))], 0.26, 0.06, n=7, mid=2, box=0.5) + ring("trim", (0, 2.10, 0), 0.20, 0.06, n=8, box=0) + limb("strap", [(-0.2, 2.25, -0.2), (0.2, 2.65, 0.2)], 0.06, n=4, box=0) + limb("strap", [(0.2, 2.25, -0.2), (-0.2, 2.65, 0.2)], 0.06, n=4, box=0)
    hold(m, P.scale(1.05), tilt=36, out=14)
    # the barrel, a tap in it, still warm
    B = lathe("wood", [(-1.15, 0.72), (-0.6, 0.92), (0, 0.98), (0.6, 0.92), (1.15, 0.72)], n=12, at=(0, 0, 0.95), box=1.2) + join([lathe("metal", [(y - 0.08, w), (y + 0.08, w)], n=12, at=(0, 0, 0.95), box=0) for y, w in ((-0.75, 0.93), (0, 1.02), (0.75, 0.93))]) + lathe("marrow", [(1.10, 0.66), (1.22, 0.60), (1.30, 0.3)], n=11, at=(0, 0, 0.95), box=0.2) + join([blob("marrow", (sn(a) * 0.72, 0.85 - 0.25 * (i % 3), 0.95 - cs(a) * 0.72), (0.13, 0.42, 0.13), seg=(4, 6), box=0) for i, a in enumerate((35, 130, 200, 300))]) + limb("metal", [(0.75, -0.65, 1.3), (1.15, -0.65, 1.5)], 0.09, n=6, box=0.1)
    back(m, B, 0.62, 0.0)
    lo, hi = box(m, "Torso")
    lantern_on(m, "Torso", A((-(hi[0] - 0.25), lo[1] + 0.35, lo[2] + 0.1)), 1.7, frame="trim", glow="lamp", name="Sway1")
    # bones he liked: pads of vertebra on each shoulder
    for s in (1, -1):
        a0 = A(m.joints["ArmR"]["at"]) * A((s, 1, 1))
        m.add("Arm" + ("R" if s > 0 else "L"), blob("bone", a0 + A((s * 0.15, 0.42, 0)), (0.62, 0.36, 0.62), seg=(5, 8), box=0.6) + join([spike("bone", a0 + A((s * (0.15 + 0.34 * q), 0.60, 0)), a0 + A((s * (0.25 + 0.55 * q), 1.35 - 0.2 * abs(q), 0.1)), 0.18, n=5, flat=0.6, box=0.2) for q in (-1, 0, 1)]), gear=True)
    # (hurt: he has drunk the barrel)
    m.add("Torso", join([X.fire(A((sn(a) * 0.5, hi[1] - 0.05, hi[2] + 0.75 + cs(a) * 0.45)), 1.9, 0.55, 4, slot="glow", core="lamp") for a in (0, 120, 240)]), phase=2, gear=True)
    erupt(m, "Torso", "bone", 7, 1.3, 0.34, "spike", BACK, 4, phase=2)
    rage(m, "glow", back=None)
    return m


# ── the road of dead kings ───────────────────────────────────────────────────
@design("tb_kingsroad")
def _(k):
    """the King of the Road: every crown on it, one above the other, and the throne he will not leave behind"""
    m = body(k, trim=(238, 192, 84), silver=(206, 212, 226), iron2=(92, 92, 108), rust=(168, 96, 62), gemr=(214, 52, 66), gemb=(70, 128, 224), gemg=(76, 190, 120), cloth=(96, 30, 52), cloth2=(66, 22, 40), white=(240, 234, 222), glow=(168, 220, 255), eye=(168, 220, 255), wood=(74, 52, 50), metal=(118, 122, 142), rim=(238, 192, 84), stone=(148, 144, 152))
    m.glow |= {"glow"}
    drop(m)
    c, r, J = hr_(m)
    m.pieces = [p for p in m.pieces if not (p[0] == J and p[4])]
    y = 0.42
    for i, (sl, w, h_, n, gm) in enumerate((("trim", 0.62, 0.62, 8, "gemr"), ("iron2", 0.56, 0.55, 5, "gemg"), ("silver", 0.52, 0.58, 7, "gemb"), ("rust", 0.46, 0.50, 6, None), ("trim", 0.42, 0.55, 5, "gemg"), ("silver", 0.36, 0.48, 6, "gemr"), ("trim", 0.30, 0.95, 5, "gemb"))):
        lean = euler(z=(0, 5, -6, 7, -4, 6, 0)[i], x=(0, -3, 4, 2, -4, 3, 0)[i])
        m.add(J, crownring(sl, c + A((0.03 * (i % 3 - 1), y, 0.03 * (i % 2))), w, h_, n, gm, R=lean), gear=True)
        y += h_ * 0.62 + 0.03
    # his throne: carried on his back by its own two front legs over the shoulders
    z = 0.95
    T = block("wood", (0, 2.15, z + 0.10), (2.3, 0.26, 0.95), 0.05, box=0.7) + plate("wood", [(-1.10, 0), (1.10, 0), (1.22, 2.9), (0.75, 3.6), (0, 4.35), (-0.75, 3.6), (-1.22, 2.9)], (0, 2.2, z + 0.42), (1, 0, 0), UP, 0.12, 0.05, edge="trim", edge_w=0.14, box=1.4) + plate("cloth", [(-0.78, 0.3), (0.78, 0.3), (0.86, 2.7), (0, 3.55), (-0.86, 2.7)], (0, 2.2, z + 0.28), (1, 0, 0), UP, 0.05, 0.03, box=0.2)
    T = T + both_(lambda s: limb("trim", [(s * 1.15, 2.1, z + 0.45), (s * 1.28, 5.4, z + 0.45)], [0.13, 0.11], n=6, box=0.5) + blob("trim", (s * 1.28, 5.62, z + 0.45), 0.24, seg=(4, 7), box=0.2) + limb("wood", [(s * 1.05, 2.0, z + 0.4), (s * 1.15, 0.55, z + 0.75)], [0.13, 0.08], n=6, box=0.6) + limb("wood", [(s * 1.12, 3.35, z + 0.30), (s * 1.30, 3.45, z - 0.55), (s * 1.30, 2.9, z - 0.75)], [0.11, 0.12, 0.10], n=6, box=0.3))
    m.add("Torso", T + gem("gemr", (0, 6.0, z + 0.26), 0.30, 0.50, n=6, box=0.1), gear=True)
    # a cloak's collar of everyone's fur; a chain of seals
    lo, hi = box(m, "Torso")
    ch = m.F.get("chest", (0, 3.4, -0.6))
    for i in range(7):
        a = -66 + 22 * i
        m.add("Torso", blob("trim" if i % 2 else "silver", (sn(a) * 0.85, 3.62 - 0.55 * cs(a), -0.52 - 0.32 * cs(a)), (0.17, 0.17, 0.07), seg=(3, 7), box=0.1), gear=True)
    # the sword: he was buried with it, and with the stone it was in
    S = K.sword(1) if hasattr(K, "sword") else G()
    S = limb("cloth2", [(0, -0.75, 0), (0, 0.35, 0)], 0.09, n=6, box=0.4) + blob("trim", (0, -0.85, 0), 0.17, seg=(4, 6), box=0.1) + block("trim", (0, 0.42, 0), (0.24, 0.20, 1.25), 0.05, box=0.4) + gem("gemb", (0.12, 0.42, 0), 0.14, 0.20, n=5, box=0) + plate("metal", [(-0.24, 0), (0.24, 0), (0.30, 2.6), (0, 3.7), (-0.30, 2.6)], (0, 0.5, 0), (0, 0, 1), UP, 0.07, 0.06, edge="edge", edge_w=0.09, box=1.2) + rock("stone", (0, 3.35, 0), (0.48, 0.62, 0.62), 4, box=0.9)
    hold(m, S, tilt=48, out=10)
    # (hurt: the crowns light, and the kings come back for them)
    y = 0.42
    m.add(J, join([X.fire(c + A((sn(a) * 0.55, 0.55 + 0.42 * i, -cs(a) * 0.55)), 1.05, 0.38, 2, slot="glow", core="white") for i, a in enumerate(range(30, 360, 90))]), phase=2, gear=True)
    orbit(m, 4, 2.3, lambda p, i, a: crownring(("trim", "silver", "rust")[i % 3], p, 0.36, 0.42, 6, None) + blob("glow", p + A((0, -0.32, 0)), (0.24, 0.30, 0.24), seg=(4, 6), box=0.1), y=3.6, phase=2)
    rage(m, "glow", back="fire")
    return m


@design("mid_kingsroad")
def _(k):
    """the Kingmaker: crowns threaded on his horns like rings on a finger, and one more in the tongs"""
    m = body(k, trim=(240, 194, 86), silver=(204, 210, 224), skin=(150, 52, 58), torso=(48, 34, 58), sleeve=(48, 34, 58), fur=(240, 236, 228), spots=(38, 30, 38), horn=(58, 46, 54), gemr=(222, 54, 70), gemb=(86, 140, 236), glow=(255, 158, 70), metal=(110, 112, 126), hot=(255, 176, 84), cloth=(120, 26, 46), iron2=(70, 70, 82))
    m.glow |= {"hot"}
    drop(m)
    cut(m, "WingR", "WingL", "Tail")
    c, r, J = hr_(m)
    shedslots(m, J, {"horn"})
    shedslots(m, J, {"plume"})
    shedslots(m, J, {"flame", "flame2"})
    for s in (1, -1):
        P = [c + A((s * 0.42, 0.45, 0.10)), c + A((s * 1.15, 0.80, 0.20)), c + A((s * 1.65, 1.55, 0.10)), c + A((s * 1.55, 2.55, -0.15)), c + A((s * 1.15, 3.15, -0.30))]
        m.add(J, horn("horn", P, 0.27, 0.04, n=6, mid=1, box=0.9), gear=True)
        C = resample([A(p) for p in P], 9)
        for i, (q, sl) in enumerate(((2, "trim"), (4, "silver"), (6, "trim"))):
            d = unit(C[min(8, q + 1)] - C[q - 1])
            m.add(J, crownring(sl, C[q], 0.42 - 0.04 * i, 0.48, 5, "gemr" if i % 2 else "gemb", R=basis(d)), gear=True)
    # ermine to the ground, a chain of office made of small crowns
    lo, hi = box(m, "Torso")
    if "Cape" in m.joints:
        m.pieces = [p for p in m.pieces if p[0] != "Cape"]
    mantle(m, "cloth", w=1.45, rag=0.12, trim="fur")
    for i in range(9):
        a = -124 + 31 * i
        p = A((sn(a) * 1.15, hi[1] - 0.25 - 0.10 * abs(cs(a)), 0.02 - cs(a) * 0.80))
        m.add("Torso", blob("fur", p, (0.42, 0.34, 0.40), seg=(3, 6), jag=0.12, seed=i + 1, box=0.4) + spike("spots", p + A((0, 0.05, -0.36) if abs(a) < 90 else (0, 0.32, 0)), p + A((0, -0.22, -0.42) if abs(a) < 90 else (0, 0.36, 0.2)), 0.07, n=4, box=0), gear=True)
    # the tongs and the crown not yet cold; in the other hand the hammer that shapes them
    T = limb("iron2", [(0.16, -1.1, 0), (0.12, 0.1, 0), (-0.10, 0.55, 0), (-0.34, 1.05, 0), (-0.10, 1.65, 0)], 0.07, n=5, box=0.4) + limb("iron2", [(-0.16, -1.1, 0), (-0.12, 0.1, 0), (0.10, 0.55, 0), (0.34, 1.05, 0), (0.10, 1.65, 0)], 0.07, n=5, box=0.4) + crownring("hot", (0, 2.0, 0), 0.62, 0.66, 8, None)
    hold(m, T.scale(1.15), tilt=30, out=14)
    H = limb("wood", [(0, -0.6, 0), (0, 1.5, 0)], 0.09, n=6, box=0.6) + block("metal", (0, 1.65, 0), (0.62, 0.55, 1.05), 0.10, box=0.9) + ring("trim", (0, 1.65, 0), 0.40, 0.06, n=8, axis=(0, 0, 1), box=0)
    hold(m, H.scale(1.1), tilt=42, side="L", out=8)
    # (hurt: every crown on him is as hot as the last)
    for i in range(3):
        a = -90 + 90 * i
        m.add(J, X.fire(c + A((sn(a) * 1.35, 1.05 + 0.9 * abs(sn(a)), 0.05)), 1.45, 0.46, 2, slot="glow", core="hot"), phase=2, gear=True)
    m.add(J, crownring("hot", c + A((0, 1.15, 0)), 0.80, 1.2, 9, None), phase=2, gear=True)
    m.pieces = [p for p in m.pieces if not (p[0] == "Torso" and p[3] == 2)]
    rage(m, "glow", back="fire")
    return m


# ── the first gate ───────────────────────────────────────────────────────────
@design("tb_firstgate")
def _(k):
    """the First Gate, standing up: two pillars to walk on, a door in the middle, and the keystone looks at you"""
    m = mk.new(dict(k, id=k["boss"]["kind"]), stone=(142, 138, 156), stone2=(108, 104, 126), stone3=(176, 172, 188), trim=(214, 186, 116), door=(74, 58, 92), door2=(52, 40, 70), rune=(178, 150, 255), glow=(196, 168, 255), void=(18, 12, 30), core=(246, 238, 255), dark=(26, 20, 36), chain=(120, 118, 134), moss=(104, 124, 102))
    m.id, m.kind = k["id"], k
    m.glow |= {"core"}
    F = m.F
    hip = A((0, 2.55, 0))
    m.joint("Torso", None, hip)
    y0, ym = 2.35, 5.15  # (the sill, where the arch springs)
    R0, R1 = 1.10, 1.95
    # sill and jambs of cut blocks, the arch above them stone by stone
    m.add("Torso", block("stone2", (0, y0 + 0.05, 0), (3.9, 0.55, 1.45), 0.12, box=1.0) + block("trim", (0, y0 + 0.36, 0), (2.3, 0.12, 1.30), 0.03, box=0))
    for s in (1, -1):
        for i in range(4):
            h_ = (ym - y0 - 0.3) / 4
            m.add("Torso", block(("stone", "stone3", "stone2", "stone")[(i + (s > 0)) % 4], (s * (R0 + R1) / 2 + s * 0.03 * (i % 2), y0 + 0.33 + h_ * (i + 0.5), 0), (0.98 - 0.05 * (i % 2), h_ - 0.03, 1.35 - 0.08 * (i % 2)), 0.09, box=0.9))
        m.add("Torso", block("trim", (s * (R0 + R1) / 2, ym + 0.06, 0), (1.15, 0.20, 1.50), 0.05, box=0.2), gear=True)
    for i in range(8):
        if i in (3, 4):
            continue
        a0, a1 = 180 - 22.5 * i, 180 - 22.5 * (i + 1)
        P = [A((cs(a) * q, ym + 0.15 + sn(a) * q, z)) for a in (a0 - 0.7, a1 + 0.7) for q in (R0, R1 + 0.10 * (i % 2)) for z in (-0.66, 0.66)]
        m.add("Torso", hull(("stone", "stone3", "stone2")[i % 3], P, box=0.9))
        a = (a0 + a1) / 2
        q = A((cs(a) * 1.52, ym + 0.15 + sn(a) * 1.52, -0.69))
        m.add("Torso", plate("rune", [(-0.05, -0.22), (0.05, -0.22), (0.05, 0.02), (0.18, 0.18), (0.05, 0.12), (0.05, 0.26), (-0.05, 0.26), (-0.05, 0.10), (-0.18, 0.02)], q, (sn(a), -cs(a), 0), (cs(a), sn(a), 0), 0.03, 0.0, box=0), gear=True)
    # what is behind the door, and the door: two leaves, banded, chained shut
    m.add("Torso", plate("void", [(-R0, 0), (R0, 0), (R0, ym - y0 - 0.2)] + [(cs(a) * R0, ym - y0 - 0.15 + sn(a) * R0) for a in range(20, 170, 20)] + [(-R0, ym - y0 - 0.2)], (0, y0 + 0.30, 0.25), (1, 0, 0), UP, 0.20, 0.0, box=1.0))
    H = ym - y0 - 0.2
    for s in (1, -1):
        L = plate("door" if s > 0 else "door2", [(0.03 * s, 0), (s * R0, 0), (s * R0, H)] + [(s * cs(a) * R0, H + 0.05 + sn(a) * R0) for a in (22, 45, 68)] + [(0.03 * s, H + R0)], (0, y0 + 0.33, -0.30), (1, 0, 0), UP, 0.14, 0.03, box=0.8)
        for y in (0.45, 1.35, 2.25):
            L = L + block("trim", (s * R0 * 0.52, y0 + 0.33 + y, -0.40), (R0 * 0.90, 0.13, 0.08), 0.02, box=0) + join([blob("trim", (s * R0 * q, y0 + 0.33 + y, -0.45), 0.06, seg=(3, 5), box=0) for q in (0.25, 0.55, 0.85)])
        L = L + ring("trim", (s * 0.28, y0 + 1.55, -0.50), 0.17, 0.045, n=9, axis=(0, 0, 1), box=0)
        m.add("Torso", L, gear=True, until=2)
        w = A((s * R0, 0, -0.30))  # (hurt: both leaves stand open)
        m.add("Torso", L.turn(rotm("y", s * 105), at=w), phase=2, gear=True)
        m.add("Torso", limb("chain", [(-s * 0.95, y0 + 0.75, -0.52), (0, y0 + 1.95, -0.56), (s * 0.95, y0 + 3.05, -0.52)], 0.075, n=4, sq=0.3, box=0.1), gear=True, until=2)
    m.add("Torso", block("trim", (0, y0 + 1.92, -0.62), (0.50, 0.46, 0.18), 0.05, box=0.1) + slit("void", A((0, y0 + 1.90, -0.72)), 0.10, 0.24, 0, 0.0), gear=True, until=2)
    for i, (w, sl) in enumerate(((0.98, "rune"), (0.70, "glow"), (0.38, "core"))):
        m.add("Torso", blob(sl, (0, y0 + 1.90, 0.05 - 0.12 * i), (w, w * 1.55, 0.16), seg=(5, 12), box=0.3), phase=2, gear=True)
    for i in range(6):
        a = 60 * i + 15
        p = A((sn(a) * 0.55, y0 + 1.9 + cs(a) * 0.95, -0.3))
        m.add("Torso", limb("core", [p, p * A((1.5, 1, 1)) + A((0, cs(a) * 0.3, -0.55)), p * A((1.1, 1, 1)) + A((0, cs(a) * 0.6, -1.05))], [0.10, 0.06, 0.015], n=4, box=0.1), phase=2, gear=True)
    # the keystone: a long face with one lit eye over two shut ones
    n0 = A((0, ym + 1.20, -0.05))
    m.joint("Head", "Torso", n0)
    h = n0 + A((0, 0.55, -0.22))
    F.update(chest=A((0, y0 + 1.9, -0.4)), headc=h, headr=0.62, hip=hip)
    m.add("Head", hull("stone3", [h + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.34, -0.95, -0.32), (0.34, -0.95, 0.62), (0.72, 0.55, -0.42), (0.72, 0.55, 0.85), (0.50, 0.95, -0.25), (0.50, 0.95, 0.65), (0.14, -0.45, -0.66), (0.28, 0.45, -0.60))], box=1.2) + both_(lambda s: slit("dark", h + A((s * 0.27, 0.02, -0.58)), 0.32, 0.09, s * 12, -0.03)) + block("dark", h + A((0, -0.62, -0.60)), (0.30, 0.05, 0.10), 0.0, box=0))
    m.add("Head", slit("dark", h + A((0, 0.38, -0.66)), 0.62, 0.26, 0, 0.04) + gem("eye" if "eye" in m.slots else "glow", h + A((0, 0.40, -0.68)), 0.17, 0.26, n=6, box=0.1) + plate("trim", [(-0.80, 0), (0.80, 0), (0.95, 0.40), (0.42, 0.30), (0, 0.72), (-0.42, 0.30), (-0.95, 0.40)], h + A((0, 0.86, -0.36)), (1, 0, 0), UP, 0.12, 0.03, box=0.3), gear=True)
    # rings that open by themselves, over it
    for i, (w, z) in enumerate(((2.75, 0.55), (3.25, 0.75))):
        J = "Tumble%d" % (i + 1)
        m.joint(J, "Torso", A((0, ym + 0.15, z)))
        P = [(sn(a) * w, ym + 0.15 + cs(a) * w, z) for a in range(-100 + 35 * i, 101 - 35 * i, 12)]
        m.add(J, limb("stone2" if i else "trim", P, (0.13, 0.10), n=5, box=0.3) + join([gem("rune", A(p) + A((0, 0, -0.10)), 0.16, 0.30, n=4, box=0) for p in P[1::4]]), gear=True)
    # arms of gatepost, hands of sill
    sh = A((R1 + 0.50, ym - 0.10, 0))
    m.jpair("Arm", "Torso", sh)
    e, w = sh + A((0.42, -1.45, 0.08)), sh + A((0.40, -2.75, -0.32))
    m.pair("Arm", rock("stone", sh + A((0.02, 0.12, 0)), (0.72, 0.66, 0.70), 3, 3.0, 0.10) + limb("stone2", [sh, e], [0.42, 0.36], n=6, sq=0.5) + band("trim", lerp(sh, e, 0.72), 0.46, 0.46, 0.16, 0.06, n=8, sq=0.4, box=0) + rock("moss", sh + A((0.05, 0.62, 0.1)), (0.42, 0.14, 0.40), 2, box=0.1))
    m.jpair("Fore", "Arm*", e)
    m.pair("Fore", hull("stone", [e + A(p) for p in ((-0.36, 0.12, -0.40), (0.38, 0.12, -0.40), (-0.36, 0.12, 0.40), (0.38, 0.12, 0.40), (-0.50, -1.05, -0.80), (0.54, -1.05, -0.80), (-0.50, -1.05, 0.26), (0.54, -1.05, 0.26))]) + block("stone3", w + A((0, -0.15, -0.10)), (1.08, 0.60, 0.95), 0.14, box=0.9) + join([block("stone2", w + A((-0.38 + 0.26 * i, -0.60, -0.30)), (0.22, 0.42, 0.34), 0.06, rotm("x", 12), box=0.3) for i in range(4)]) + plate("rune", [(-0.16, -0.30), (0.16, -0.30), (0, 0.02), (0.16, 0.30), (-0.16, 0.30), (0, 0.02)], e + A((0.04, -0.52, -0.68)), (1, 0, 0), unit(A((0, 1, 0.35))), 0.03, 0.0, box=0))
    F.update(grip=w + A((0, -0.3, -0.2)), hand=w + A((0, -0.3, -0.2)), handJ="Fore")
    # legs like two gateposts, feet like steps
    l0 = A((1.20, y0 - 0.05, 0))
    m.jpair("Leg", "Torso", l0)
    kn = l0 + A((0.06, -1.05, -0.05))
    m.pair("Leg", hull("stone2", [l0 + A(p) for p in ((-0.42, 0.05, -0.50), (0.46, 0.05, -0.50), (-0.42, 0.05, 0.50), (0.46, 0.05, 0.50), (-0.36, -1.12, -0.42), (0.44, -1.12, -0.42), (-0.36, -1.12, 0.42), (0.44, -1.12, 0.42))]) + band("trim", l0 + A((0.03, -0.82, 0)), 0.44, 0.46, 0.14, 0.05, n=8, sq=0.6, box=0))
    m.jpair("Shin", "Leg*", kn)
    m.pair("Shin", block("stone", kn + A((0, -0.42, 0)), (0.98, 0.92, 1.02), 0.12, box=0.9) + block("stone3", (kn[0], 0.30, -0.12), (1.22, 0.36, 1.40), 0.08, box=0.6) + block("stone2", (kn[0], 0.11, -0.25), (1.40, 0.22, 1.75), 0.05, box=0.6))
    orbit(m, 6, 3.2, lambda p, i, a: gem("stone3", p, 0.30, 0.62, n=5, box=0.3) + gem("rune", p + A((0, 0, -0.12)), 0.12, 0.30, n=4, box=0), y=ym + 0.6, phase=2)
    cracks(m, "Torso", "glow", 6, 1.3, 0.10, FRONT, 3)
    return m


@design("mid_firstgate")
def _(k):
    """the Doorkeeper: he has never let anyone in, and carries the door to be sure"""
    m = body(k, "grave_knight", metal=(108, 104, 126), trim=(214, 186, 116), rim=(214, 186, 116), door=(84, 62, 98), door2=(60, 44, 74), glow=(190, 160, 255), rune=(178, 150, 255), key=(236, 204, 120), cloth=(66, 50, 88), cloth2=(46, 34, 64), stone=(142, 138, 156), eye=(206, 182, 255), iron2=(74, 70, 88), edge=(206, 204, 226))
    drop(m)
    c, r, J = hr_(m)
    bare(m, J)
    onhead(m, lathe("metal", [(-0.95, 0.98), (-0.55, 1.05), (0.45, 1.02), (0.95, 0.72), (1.25, 0.22)], n=10, box=1.0) + block("trim", (0, 0.05, -1.02), (0.16, 1.9, 0.14), 0.03, box=0.1) + both_(lambda s: slit("dark", A((s * 0.42, 0.22, -1.0)), 0.62, 0.16, s * 4, 0.02) + slit("eye", A((s * 0.42, 0.22, -1.05)), 0.44, 0.08, s * 4, 0.02) + block("trim", (s * 0.98, 0.1, 0.05), (0.16, 0.8, 0.5), 0.04, box=0.1)) + key(1.35, "key", 0.17).turn(rotm("x", 8)).move(0, 1.35, 0.1))
    # the door, on his left arm
    p = A((-(m.F["grip"][0] + 0.30), m.F["grip"][1] + 0.95, m.F["grip"][2] - 0.62))
    o = [(-1.0, -2.2), (1.0, -2.2), (1.0, 1.15), (0.78, 1.72), (0.40, 2.08), (0, 2.2), (-0.40, 2.08), (-0.78, 1.72), (-1.0, 1.15)]
    D = plate("stone", [(x * 1.20, y * 1.08) for x, y in o], p + A((0, 0, 0.10)), (1, 0, 0), UP, 0.16, 0.05, box=1.2) + plate("door", o, p, (1, 0, 0), UP, 0.16, 0.04, box=0.8)
    D = D + join([limb("door2", [p + A((x, -2.1, -0.10)), p + A((x, 1.6, -0.10))], 0.03, n=4, sq=0, box=0) for x in (-0.5, 0, 0.5)]) + join([block("trim", p + A((0, y, -0.12)), (1.95, 0.20, 0.08), 0.03, box=0) + join([blob("trim", p + A((x, y, -0.18)), 0.08, seg=(3, 5), box=0) for x in (-0.8, -0.3, 0.3, 0.8)]) for y in (-1.45, 0.95)]) + ring("trim", p + A((0, -0.35, -0.24)), 0.34, 0.07, n=11, axis=(0, 0, 1), box=0.1) + blob("trim", p + A((0, 0.0, -0.20)), (0.20, 0.20, 0.14), seg=(4, 7), box=0) + slit("dark", p + A((0, 1.42, -0.14)), 0.85, 0.22, 0, 0.03) + both_(lambda s: slit("eye", A((s * 0.20, 0, 0)), 0.24, 0.12, s * 8, 0.0)).move(*(p + A((0, 1.42, -0.20))))
    m.add("ForeL", D, gear=True)
    # the spear: a key to nothing else
    S = limb("iron2", [(0, -2.4, 0), (0, 2.2, 0)], [0.09, 0.10], n=7, box=0.9) + ring("key", (0, -2.65, 0), 0.30, 0.08, n=10, axis=(1, 0, 0), box=0.2) + spike("edge", (0, 2.2, 0), (0, 3.6, 0), 0.24, n=4, flat=0.5, box=0.8) + join([block("key", (0, y, -0.42), (0.16, 0.20, 0.75 - 0.18 * i), 0.03, box=0.2) for i, y in enumerate((2.05, 1.70, 1.35))]) + block("key", (0, 1.70, -0.80), (0.16, 0.50, 0.16), 0.03, box=0.1) + ring("trim", (0, 2.2, 0), 0.17, 0.05, n=8, box=0)
    hold(m, S.scale(1.1), tilt=14, out=6)
    # the ring of keys at his belt
    lo, hi = box(m, "Torso")
    b = A((hi[0] * 0.55, lo[1] + 0.55, lo[2] - 0.05))
    m.joint("Sway1", "Torso", b)
    m.add("Sway1", ring("key", b - A((0, 0.30, 0)), 0.30, 0.045, n=10, axis=(0, 0, 1), box=0.1) + join([key(0.75, "key" if i % 2 else "edge", 0.09).turn(rotm("z", 180 + a)).move(b[0] + sn(a) * 0.30, b[1] - 0.30 - cs(a) * 0.30, b[2]) for i, a in enumerate((-36, 0, 36))]), gear=True)
    # (hurt: the door has opened on his arm)
    m.add("ForeL", blob("glow", p + A((0, -0.1, -0.16)), (0.80, 1.65, 0.12), seg=(5, 12), box=0.2) + blob("edge", p + A((0, -0.1, -0.24)), (0.42, 1.10, 0.10), seg=(5, 10), box=0) + join([limb("glow", [p + A((sn(a) * 0.5, cs(a) * 1.1, -0.2)), p + A((sn(a) * 1.1, cs(a) * 1.7, -0.75)), p + A((sn(a) * 0.8, cs(a) * 2.1, -1.25))], [0.11, 0.06, 0.015], n=4, box=0.1) for a in range(20, 380, 60)]), phase=2, gear=True)
    orbit(m, 4, 2.1, lambda q, i, a: key(0.95, "key", 0.12).move(*(q - A((0, 0.4, 0)))), y=4.2, phase=2)
    rage(m, "glow")
    return m
