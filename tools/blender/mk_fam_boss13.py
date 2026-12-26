"""three classic bosses who stood in their own soldiers' bodies (Games/BitLeveling/Bosses): one of their own each.
Their ids are also a kind's, so the boss's model is "boss_" and its id (Hunter/MonsterKit.forBoss)."""
from mk_fam_royal import *  # noqa: F401,F403
from mk_fam_royal import A, G, K, W, X, math, np, B, mk, UP, both
from mk_fam_boss4 import design
from mk_fam_boss9 import crownring
from mk_fam_boss10 import bolt


@design("boss_hollow_king")
def _(k):
    """the Hollow King: a crown wider than a man, two gauntlets, banners; and between them, no one"""
    m = mk.new(dict(k, id="hollow_king"), iron=(74, 72, 88), iron2=(108, 106, 126), gold=(214, 170, 84), cloth=(126, 32, 44), cloth2=(82, 22, 36), glow=(255, 84, 72), eye=(255, 96, 80), void=(16, 10, 18), bone=(216, 208, 188), gem_=(206, 40, 58), dark=(16, 10, 18), flame=(255, 96, 70), flame2=(255, 206, 150))
    m.id, m.kind = k["id"], k
    m.glow |= {"flame", "flame2"}
    F = m.F
    m.joint("Torso", None, (0, 2.9, 0))
    T = lambda g, **o: m.add("Torso", g, **o)  # noqa: E731
    # the cage: a spine, ribs of plate standing open, a coal where a heart was
    T(limb("iron", [(0, 2.2, 0.35), (0, 3.2, 0.42), (0, 4.4, 0.30), (0, 5.0, 0.12)], [0.16, 0.20, 0.22, 0.20], n=6, box=0.8) + blob("void", (0, 3.75, 0.0), (0.62, 0.95, 0.42), seg=(6, 9), box=1.4))
    for i in range(5):
        y = 4.55 - 0.40 * i
        r = 1.10 - 0.09 * i
        T(both(limb("iron2" if i % 2 else "iron", [(0.12, y + 0.10, 0.45), (r * 0.80, y + 0.05, 0.22), (r * 0.95, y - 0.08, -0.28), (r * 0.58, y - 0.26, -0.72), (r * 0.30, y - 0.34, -0.84)], [(0.06, 0.18), (0.07, 0.20), (0.07, 0.20), (0.06, 0.16), (0.03, 0.05)], n=6, box=0.6)))
    T(gem("glow", (0, 3.75, -0.42), 0.22, 0.62, n=6, box=0.1) + ring("gold", (0, 3.75, -0.42), 0.36, 0.05, n=12, axis=(0, 0, 1), box=0))
    # shoulders like the finials of a throne
    s0 = A((1.45, 4.62, 0.0))
    m.jpair("Arm", "Torso", s0)
    e, w = s0 + A((0.62, -1.10, 0.0)), s0 + A((0.72, -2.05, -0.75))
    pl = lambda i, y, r: plate("iron" if i % 2 else "iron2", [(-r, 0), (-r * 0.6, 0.34), (0, 0.46), (r * 0.6, 0.34), (r, 0), (r * 0.8, -0.55), (0, -0.82), (-r * 0.8, -0.55)], s0 + A((0.18 + 0.16 * i, y, 0)), (0, 0, 1), unit(A((-0.62, 1, 0))), 0.08, 0.05, edge="gold", edge_w=0.08, crown=0.16, box=0.6)  # noqa: E731
    m.pair("Arm", blob("iron", s0 + A((0.05, 0.02, 0)), (0.52, 0.42, 0.62), seg=(5, 8), box=0.7) + pl(0, 0.36, 0.78) + pl(1, 0.02, 0.70) + pl(2, -0.32, 0.58) + limb("gold", [s0 + A((0.05, 0.35, 0.15)), s0 + A((0.12, 1.30, 0.25))], [0.13, 0.08], n=6, box=0.4) + blob("gold", s0 + A((0.13, 1.45, 0.27)), 0.20, seg=(4, 7), box=0.2) + spike("gold", s0 + A((0.13, 1.55, 0.27)), s0 + A((0.15, 2.15, 0.33)), 0.11, n=4, box=0.2) + limb("void", [s0, e], [0.22, 0.16], n=6, box=0.4))
    m.jpair("Fore", "Arm*", e)
    d = unit(e - w)
    g = limb("void", [e, w], [0.15, 0.15], n=6, box=0.3) + lathe("iron", [(-0.05, 0.28), (0.25, 0.32), (0.85, 0.50), (0.98, 0.62), (1.02, 0.46)], n=9, R=basis(d), at=w, box=1.0) + ring("gold", w + d * 0.98, 0.62, 0.06, n=12, axis=tuple(d), box=0)
    h = w - d * 0.34
    m.pair("Fore", g)
    m.add("ForeR", B.hand("iron2", h, 0.44, None, 4))
    # the left hand points: that is the Decree
    P = lambda *q: [(h + A(p)) * A((-1, 1, 1)) for p in q]  # noqa: E731
    m.add("ForeL", blob("iron2", h * A((-1, 1, 1)), (0.30, 0.34, 0.40), seg=(4, 7), box=0.4) + limb("iron2", P((0, 0.10, -0.25), (0, 0.16, -0.72), (0, 0.10, -1.25)), [0.13, 0.11, 0.04], n=5, box=0.4) + join([limb("iron2", P((0.05 * i - 0.05, -0.04 - 0.14 * i, -0.30), (0.05 * i - 0.05, -0.18 - 0.14 * i, -0.60), (0.05 * i - 0.05, -0.34 - 0.10 * i, -0.36)), [0.12, 0.10, 0.07], n=5, box=0.2) for i in range(3)]) + ring("gold", h * A((-1, 1, 1)) + A((0, 0.16, -0.55)), 0.15, 0.04, n=8, axis=(0, 0, 1), box=0))
    # the banners of everyone he beat, for a robe
    for i in range(9):
        a = 40 * i + 20
        p = A((sn(a) * 0.62, 2.75, -cs(a) * 0.52 + 0.1))
        u = A((cs(a), 0, sn(a)))
        T(cloth("cloth" if i % 2 else "cloth2", [p - u * 0.34, p, p + u * 0.34], 2.35 + 0.25 * (i % 3), 0.30, 0.34, out=(sn(a), 0, -cs(a)), rows=3, trim="gold" if i % 2 else None, trim_h=0.12, seed=i + 2, box=0.5))
    T(lathe("iron", [(-0.22, 0.80), (0.0, 0.92), (0.16, 0.66), (0.30, 0.62)], n=10, sz=0.82, at=(0, 2.72, 0.08), box=0.8) + join([gem("gem_", (sn(a) * 0.86, 2.72, 0.08 - cs(a) * 0.72), 0.12, 0.24, n=4, box=0) for a in range(0, 360, 60)]) + band("gold", (0, 2.90, 0.08), 0.68, 0.56, 0.10, 0.05, n=10, box=0), gear=True)
    # the crown: it is most of him
    m.joint("Head", "Torso", (0, 5.0, 0.0))
    h = A((0, 5.55, -0.10))
    F.update(chest=A((0, 3.75, -0.6)), chestJ="Torso", headc=h, headr=0.62, sh=s0, el=e, wr=w, grip=w - d * 0.5 + A((0, -0.10, -0.05)), hand=w - d * 0.34, armJ="Fore", handJ="Fore", neck=A((0, 5.0, 0)), crown=h + A((0, 0.6, 0)))
    m.add("Head", blob("void", h, (0.60, 0.62, 0.56), seg=(6, 9), box=1.0) + both(plate("eye", [(0.08, -0.03), (0.42, 0.16), (0.36, 0.0), (0.12, -0.10)], h + A((0, 0.02, -0.58)), (1, 0, 0.25), UP, 0.03, 0.0, box=0)))
    H = lathe("gold", [(0.0, 0.92), (0.10, 1.00), (0.42, 1.02), (0.50, 0.96)], n=14, cap=(False, False), at=h + A((0, 0.16, 0)), box=0.9) + ring("iron", h + A((0, 0.42, 0)), 1.02, 0.05, n=14, box=0)
    for i in range(9):
        a = 40 * i
        L = 1.75 if i == 0 else 1.25 if i % 2 == 0 else 0.85
        p = h + A((sn(a) * 0.98, 0.62, -cs(a) * 0.98))
        H = H + plate("gold", [(-0.27, 0), (0.27, 0), (0.17, L * 0.45), (0.24, L * 0.62), (0, L), (-0.24, L * 0.62), (-0.17, L * 0.45)], p, (cs(a), 0, sn(a)), unit(A((sn(a) * 0.24, 1, -cs(a) * 0.24))), 0.05, 0.04, crown=0.05, box=0.4) + gem("gem_", p + A((sn(a) * 0.09, -0.16, -cs(a) * 0.09)), 0.12, 0.26, n=4, box=0)
    m.add("Head", H)
    # the sceptre has a hand on it, and the hand has a finger out
    S = limb("iron", [(0, -1.3, 0), (0, 2.5, 0)], [0.09, 0.11], n=7, box=0.9) + join([ring("gold", (0, y, 0), 0.15, 0.05, n=8, box=0) for y in (-0.6, 0.5, 1.5)]) + lathe("gold", [(0, 0.14), (0.20, 0.34), (0.34, 0.24)], n=9, at=(0, 2.35, 0), box=0.4) + blob("gold", (0, 3.02, 0), (0.24, 0.36, 0.32), seg=(4, 7), box=0.4) + limb("gold", [(0, 3.25, -0.16), (0, 3.80, -0.18), (0, 4.35, -0.16)], [0.12, 0.10, 0.04], n=5, box=0.4) + join([limb("gold", [(0, 3.22, -0.02 + 0.15 * i), (0, 3.52, -0.02 + 0.15 * i), (-0.16, 3.36, -0.02 + 0.15 * i)], [0.10, 0.09, 0.06], n=5, box=0.1) for i in range(3)]) + spike("gem_", (0, -1.3, 0), (0, -1.85, 0), 0.12, n=4, box=0.2)
    hold(m, S, tilt=16, out=10, roll=25)
    # (hurt: the crown flares, and the court gets up)
    m.add("Head", join([X.fire(h + A((sn(a) * 0.95, 0.75, -cs(a) * 0.95)), 1.7, 0.40, 2, slot="flame", core="flame2") for a in range(20, 360, 40)]), phase=2, gear=True)
    T(join([X.fire((sn(a) * 0.5, 3.0 + 0.3 * (i % 2), 0.1 - cs(a) * 0.4), 1.6, 0.34, 2, slot="flame", core="flame2", seed=i) for i, a in enumerate(range(0, 360, 60))]), phase=2, gear=True)
    for i in range(6):
        J = "Orb%d" % (i + 1)
        m.joint(J, "Torso", (0, 2.6, 0))
        a = 60 * i + 30
        p = A((sn(a) * 2.5, 1.5 + 0.35 * (i % 2), -cs(a) * 2.5))
        m.add(J, limb("bone", [p - A((0, 0.75, 0)), p], [0.12, 0.10], n=5, box=0.4) + blob("bone", p + A((0, 0.18, 0)), (0.20, 0.24, 0.14), seg=(3, 6), box=0.2) + join([limb("bone", [p + A((-0.15 + 0.10 * q, 0.34, 0)), p + A((-0.24 + 0.16 * q, 0.66, -0.05)), p + A((-0.22 + 0.15 * q, 0.86, -0.20))], [0.06, 0.05, 0.02], n=4, sq=0, box=0) for q in range(4)]) + ring("gold", p - A((0, 0.12, 0)), 0.15, 0.04, n=7, box=0), phase=2, gear=True)
    return m


@design("boss_ice_elf_warchief")
def _(k):
    """the Warchief of the hunt: a white bear's head over his own, and an axe that is mostly winter"""
    m = person(k, chest=(0.74, 0.50), waist=(0.50, 0.36), hand="mail", hr=0.45, **SNOW)
    m.clear["ice"] = 0.10
    h = m.F["hipy"]
    cuirass(m, "steel2", "trim", 1.12, 3, "leather")
    m.add("Torso", pecs("steel", "trim", h + 1.42, m.F["pecz"], 0.72, 0.84), gear=True)
    # belts, a horn to call the hunt, trophies
    m.add("Torso", limb("leather", [(0, h + 0.16, 0), (0, h - 0.10, 0)], [(0.60, 0.46), (0.62, 0.48)], n=10, cap=(0.1, 0.1), box=0.3) + plate("bone", [(-0.26, 0.20), (0.26, 0.20), (0.20, -0.12), (0, -0.34), (-0.20, -0.12)], (0, h + 0.05, -0.50), (1, 0, 0), UP, 0.06, 0.04, crown=0.08, box=0.1) + horn("bone", [(-0.62, h - 0.05, -0.30), (-0.86, h - 0.45, -0.38), (-0.72, h - 0.85, -0.58), (-0.42, h - 0.92, -0.70)], 0.22, 0.06, n=7, mid=1, box=0.3) + ring("trim", (-0.63, h - 0.04, -0.30), 0.23, 0.04, n=9, axis=(0.3, 1, 0.1), box=0), gear=True)
    m.add("Torso", fan_(("fur", "fur2"), 11, h + 0.02, 0.62, 0.50, 0.95, 0.46, 0.34, edge=None, point=0.45, vary=0.12, a0=30, a1=330), gear=True)
    tabard(m, "cloth", "trim", 0.40, 1.75, rag=0.10, mark=lambda p: plate("trim", [(0, 0.34), (0.10, 0.08), (0.34, 0), (0.10, -0.08), (0, -0.34), (-0.10, -0.08), (-0.34, 0), (-0.10, 0.08)], p, (1, 0, 0), UP, 0.03, 0.02, box=0))
    greaves_(m, "steel", "trim", 0.26)
    m.pair("Shin", join([tuft("fur", m.F["knee"] + A((sn(a) * 0.26, -0.10, -cs(a) * 0.26 + 0.02)), (sn(a) * 0.6, -1, -cs(a) * 0.6), 0.55, 0.26, 0.0, thick=0.4) for a in range(0, 360, 60)]), gear=True)
    gauntlet(m, "steel", "trim", 0.36)
    # the bear: its head is his hood, its arms lie down his chest, its hide is the cape
    c, r, J = hr_(m)
    m.add(J, blob("under", c, (r * 0.80, r * 0.95, r * 0.86), seg=(5, 8), box=0.8) + plate("steel", [(-0.30, 0.16), (0.30, 0.16), (0.27, -0.22), (0, -0.46), (-0.27, -0.22)], c + A((0, -0.06, -0.38)), (1, 0, 0), UP, 0.05, 0.03, edge="trim", edge_w=0.05, crown=0.10, box=0.2) + both(plate("eye", [(0.05, 0.0), (0.24, 0.08), (0.22, 0.0), (0.08, -0.05)], c + A((0, 0.05, -0.50)), (1, 0, 0.25), UP, 0.025, 0.0, box=0)))
    b = c + A((0, 0.42, -0.02))
    m.add(J, blob("pelt", b + A((0, 0.12, 0.16)), (0.66, 0.50, 0.66), seg=(6, 9), box=0.9) + hull("pelt", [b + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.44, 0.28, -0.30), (0.46, -0.06, -0.30), (0.25, 0.10, -0.98), (0.25, -0.12, -0.98), (0.20, 0.22, -0.80))], box=0.7) + block("dark", b + A((0, 0.10, -1.00)), (0.24, 0.16, 0.10), 0.04, box=0) + both(blob("pelt", b + A((0.50, 0.55, 0.20)), (0.20, 0.22, 0.12), seg=(4, 6), box=0.2) + plate("glow", [(0.0, 0.0), (0.20, 0.07), (0.18, -0.03)], b + A((0.24, 0.22, -0.62)), (1, 0, 0.6), UP, 0.03, 0.0, box=0) + spike("bone", b + A((0.19, -0.10, -0.86)), b + A((0.20, -0.44, -0.88)), 0.07, n=5, box=0.1) + spike("bone", b + A((0.28, -0.08, -0.62)), b + A((0.30, -0.30, -0.64)), 0.05, n=4, box=0)), gear=True)
    m.add(J, join([tuft("fur" if i % 2 else "pelt", c + A((sn(a) * 0.52, -0.10, 0.12 - cs(a) * 0.46)), (sn(a) * 0.9, -0.75, -cs(a) * 0.5), 0.85, 0.42, 0.1, thick=0.4) for i, a in enumerate(range(50, 311, 26))]), gear=True)
    m.pair("Arm", blob("pelt", m.F["sh"] + A((0.10, 0.12, 0)), (0.52, 0.38, 0.56), seg=(5, 8), jag=0.08, box=0.7) + join([tuft("fur" if i % 2 else "fur2", m.F["sh"] + A((0.22 + 0.10 * cs(a), 0.02, sn(a) * 0.46)), (0.75, -0.9, sn(a) * 0.5), 0.72, 0.34, 0.05, thick=0.4) for i, a in enumerate(range(-90, 91, 30))]) + crystals("ice", m.F["sh"] + A((0.20, 0.36, 0.12)), (0.5, 1, 0.25), 4, 0.95, 0.24, 0.6, 3, k=5), gear=True)
    m.add("Torso", both(limb("pelt", [(0.52, h + 1.88, -0.30), (0.42, h + 1.30, -0.74), (0.30, h + 0.72, -0.72)], [(0.20, 0.10), (0.17, 0.10), (0.14, 0.10)], n=6, box=0.3) + join([spike("claw", (0.20 + 0.10 * i, h + 0.66, -0.76), (0.19 + 0.10 * i, h + 0.40, -0.84), 0.05, n=4, box=0) for i in range(3)])), gear=True)
    cloak(m, "fur", "fur2", 1.10, rag=0.30, flare=0.24, n=9, z=0.50, seed=4)
    # the axe: a haft of whalebone, two moons of blue ice
    def moon(k_, s, slot="ice", edge="ice2"):
        o = [(0.10, -0.42), (0.42, -0.34), (0.62, -1.15), (1.05, -1.45), (1.50, -0.80), (1.62, 0.05), (1.45, 0.95), (0.95, 1.50), (0.60, 1.05), (0.42, 0.34), (0.10, 0.42)]
        return plate(slot, [(x * k_, y * k_) for x, y in o], (0, 3.0, 0), (0, 0, s), UP, 0.10, 0.09, edge=edge, edge_w=0.16, box=0.9)
    X_ = limb("bone", [(0, -1.5, 0), (0, 1.0, 0.05), (0, 3.9, 0)], [0.09, 0.10, 0.10], n=7, mid=1, box=1.0) + join([ring("leather", (0, y, 0), 0.12, 0.05, n=8, w=0.2, box=0) for y in (-0.6, 0.0, 0.6)]) + block("steel", (0, 3.0, 0), (0.32, 0.95, 0.44), 0.06, box=0.4) + spike("ice2", (0, 3.8, 0), (0, 4.9, 0), 0.17, n=5, box=0.4) + spike("steel", (0, -1.4, 0), (0, -1.95, 0), 0.12, n=5, box=0.2)
    hold(m, X_ + moon(1.0, -1) + moon(0.72, 1), tilt=22, out=14, roll=40)
    # (hurt: frost runs up his arms, and the axe is wider than the hall's door)
    for s in "RL":
        m.add("Fore" + s, join([gem("ice" if i % 2 else "glow", lerp(m.F["el"], m.F["wr"], 0.15 + 0.2 * i) * A((1 if s == "R" else -1, 1, 1)) + A((0.26 * sn(a) * (1 if s == "R" else -1), 0.05, -0.26 * cs(a))), 0.24, 1.15, n=5, R=basis(unit(A((sn(a) * 0.8 * (1 if s == "R" else -1), 0.8, -cs(a) * 0.8)))), box=0.3) for i, a in enumerate((60, 140, -20, 90, 10))]), phase=2, gear=True)
    q = rotm("x", -22) @ rotm("z", -14) @ rotm("y", 40)
    m.add("ForeR", join([gem("ice2" if i % 2 else "glow", (0, 3.0 + 1.5 * cs(a), -1.75 * abs(sn(a)) - 0.1), 0.28, 1.35, n=5, R=basis(A((0, cs(a), -abs(sn(a))))), box=0.3) for i, a in enumerate(range(25, 160, 26))]).turn(q).move(m.F["grip"]), phase=2, gear=True)
    erupt(m, "Torso", ("ice", "glow"), 9, 1.7, 0.36, "crystal", BACK, 4)
    m.add(J, join([gem("glow" if i % 2 else "ice2", b + A((-0.60 + 0.2 * i, 0.62 + 0.25 * (1 - abs(i - 3) / 3), 0.20)), 0.17, 1.2 - 0.18 * abs(i - 3), n=5, R=rotm("z", 24 - 8 * i), box=0.3) for i in range(7)]), phase=2, gear=True)
    return m


SNOW = dict(under=(58, 66, 92), mail=(86, 100, 134), steel=(150, 170, 200), steel2=(108, 128, 164), trim=(214, 222, 236), fur=(236, 242, 250), fur2=(190, 206, 228), pelt=(244, 248, 255), ice=(110, 188, 244), ice2=(196, 234, 255), glow=(150, 230, 255), eye=(130, 226, 255), leather=(84, 66, 66), bone=(236, 228, 206), dark=(26, 30, 46), cloth=(44, 74, 128), cloth2=(34, 52, 96), claw=(60, 66, 84))


@design("boss_demon_noble")
def _(k):
    """the Noble: a high collar, a coat to the floor, wings worn as a cloak, and a sword nobody asked to see lit"""
    m = person(k, hip=3.25, chest=(0.66, 0.44), waist=(0.40, 0.30), sh=(1.0, 5.0, 0.02), el=(1.32, 3.95, 0.12), wr=(1.52, 3.05, -0.28), neck=5.24, head=5.86, hr=0.44, hand="glove", under=(44, 24, 34), glove=(40, 30, 38), coat=(122, 24, 40), coat2=(76, 16, 32), plate_=(58, 46, 60), plate2=(88, 70, 86), gold=(232, 184, 92), skin=(158, 44, 48), horn=(46, 36, 44), wing=(92, 22, 38), wing2=(54, 16, 30), bone=(226, 212, 190), glow=(255, 170, 70), eye=(255, 208, 96), flame=(255, 122, 48), flame2=(255, 220, 128), metal=(120, 112, 128), edge=(214, 208, 220), dark=(24, 14, 22), white=(240, 230, 224), gem_=(255, 150, 60))
    m.glow |= {"flame", "flame2"}
    h = m.F["hipy"]
    cuirass(m, "coat", None, 1.12, 0)
    m.add("Torso", limb("plate_", [(0, h + 0.86, -0.02), (0, h + 0.40, 0), (0, h + 0.08, 0)], [(0.56, 0.42), (0.50, 0.38), (0.60, 0.46)], n=10, mid=1, box=0.5) + plate("white", [(-0.20, 0.42), (0.20, 0.42), (0.14, 0.0), (0.20, -0.30), (0, -0.52), (-0.20, -0.30), (-0.14, 0.0)], (0, h + 1.40, -0.60), (1, 0, 0), (0, 1, -0.05), 0.06, 0.03, crown=0.06, box=0) + gem("gem_", (0, h + 1.72, -0.60), 0.15, 0.30, n=6, box=0) + both(plate("coat2", [(0.06, 0.55), (0.52, 0.52), (0.60, 0.10), (0.22, -0.42), (0.10, -0.30)], (0, h + 1.30, -0.58), (cs(22), 0, sn(22)), UP, 0.05, 0.03, edge="gold", edge_w=0.055, box=0.2) + join([blob("gold", (0.18, h + 0.80 - 0.22 * i, -0.44), 0.055, seg=(3, 5), box=0) for i in range(4)])), gear=True)
    # the collar: taller than his head
    n = m.F["neck"]
    for i, a in enumerate((-150, -112, -74, 74, 112, 150)):
        m.add("Torso", plate("coat", [(-0.30, 0), (0.30, 0), (0.42, 1.15), (0.10, 1.62 - 0.10 * (i in (0, 5))), (-0.34, 1.25)] if a > 0 else [(0.30, 0), (-0.30, 0), (-0.42, 1.15), (-0.10, 1.62 - 0.10 * (i in (0, 5))), (0.34, 1.25)], n + A((sn(a) * 0.46, -0.30, 0.12 - cs(a) * 0.36)), (cs(a), 0, sn(a)), unit(A((sn(a) * 0.42, 1, -cs(a) * 0.30))), 0.05, 0.03, edge="gold", edge_w=0.07, box=0.5), gear=True)
    # shoulders, a coat in long tails, boots
    m.pair("Arm", limb("coat", [m.F["sh"], m.F["el"]], [0.32, 0.27], n=8, box=0.7) + hull("plate_", [m.F["sh"] + A(p) for p in ((-0.30, 0.26, -0.34), (-0.30, 0.26, 0.34), (0.52, 0.16, -0.38), (0.52, 0.16, 0.38), (0.20, 0.46, -0.20), (0.20, 0.46, 0.20), (0.46, -0.26, -0.32), (0.46, -0.26, 0.32))], box=0.6) + both_z(lambda q: plate("gold", [(-0.10, 0.08), (0.10, 0.08), (0.05, -0.42), (0, -0.55), (-0.05, -0.42)], m.F["sh"] + A((0.50, -0.16, 0.20 * q)), (0, 0, 1), (-0.1, 1, 0), 0.03, 0.02, box=0)) + spike("plate2", m.F["sh"] + A((0.30, 0.34, 0)), m.F["sh"] + A((0.92, 0.95, 0.12)), 0.17, n=5, box=0.4), gear=True)
    gauntlet(m, "plate_", "gold", 0.40)
    m.pair("Fore", cloth("white", [m.F["wr"] + A((sn(a) * 0.20, 0.05, cs(a) * 0.20)) for a in (90, 210, 330, 450)], 0.30, 0.5, 0.2, out=(1, 0, 0), rows=1, box=0), gear=True)
    for i, a in enumerate((38, 72, 106, 140, 180, 220, 254, 288, 322)):
        p = A((sn(a) * 0.54, h + 0.14, -cs(a) * 0.42))
        u = A((cs(a), 0, sn(a)))
        m.add("Torso", cloth("coat" if i % 2 else "coat2", [p - u * 0.27, p, p + u * 0.27], 2.55 if a in (140, 180, 220) else 2.2, 0.20, 0.10, out=(sn(a), 0, -cs(a)), rows=3, trim="gold", trim_h=0.10, seed=i, box=0.5), gear=True)
    m.add("Torso", limb("gold", [(0, h + 0.22, 0), (0, h + 0.06, 0)], [(0.62, 0.48), (0.63, 0.49)], n=10, cap=(0.1, 0.1), box=0.2) + gem("gem_", (0, h + 0.14, -0.52), 0.16, 0.26, n=6, box=0), gear=True)
    greaves_(m, "plate_", "gold", 0.24, cuisse=False)
    # the head: a smooth face, a coronet the horns grow through
    c, r, J = hr_(m)
    m.add(J, limb("skin", [(0, -0.95, -0.12), (0, -0.40, -0.04), (0, 0.35, 0.02), (0, 0.85, 0.10)], [(0.36, 0.44), (0.70, 0.78), (0.82, 0.90), (0.50, 0.60)], n=9, mid=1, box=1.0).scale(r).move(c) + both(plate("dark", [(0.10, -0.02), (0.60, 0.22), (0.62, 0.02), (0.22, -0.16)], (0, 0.06, -0.86), (1, 0, 0.35), UP, 0.05, 0.0, box=0) + plate("eye", [(0.18, -0.02), (0.54, 0.15), (0.52, 0.04), (0.24, -0.10)], (0, 0.06, -0.92), (1, 0, 0.35), UP, 0.04, 0.0, box=0)).scale(r).move(c) + plate("dark", [(-0.30, 0.03), (0.30, 0.03), (0.20, -0.05), (0, -0.02), (-0.20, -0.05)], c + A((0, -0.27, -0.33)), (1, 0, 0), UP, 0.02, 0.0, box=0))
    m.add(J, join([tuft("dark", c + A((sn(a) * 0.30, 0.22, 0.06 - cs(a) * 0.30)), (sn(a) * 0.7, 0.25, 0.9), 1.05, 0.34, 0.45, thick=0.4) for a in (60, 100, 140, 180, 220, 260, 300)]) + band("gold", c + A((0, 0.24, 0.02)), 0.39, 0.43, 0.13, 0.05, n=10, box=0.1) + gem("gem_", c + A((0, 0.32, -0.44)), 0.13, 0.32, n=6, box=0) + both(horn("horn", [c + A(p) for p in ((0.26, 0.22, -0.02), (0.78, 0.50, 0.08), (1.18, 1.15, 0.05), (1.05, 1.95, -0.10), (0.62, 2.45, -0.25))], 0.19, 0.025, n=7, mid=1, rings=0, box=0.8) + join([ring("gold", c + A(p), rr, 0.035, n=8, axis=ax, box=0) for p, rr, ax in (((0.78, 0.50, 0.08), 0.19, (0.8, 0.8, 0)), ((1.19, 1.20, 0.05), 0.15, (0.1, 1, 0)))]) + limb("gold", [c + A((1.10, 1.70, -0.05)), c + A((0.95, 1.05, -0.02)), c + A((1.12, 1.18, 0.05))], 0.02, n=3, sq=0, box=0)), gear=True)
    # the wings: folded about him, a cloak with claws for a clasp
    m.joint("Cape", "Torso", (0, h + 1.72, 0.42))
    for s in (1, -1):
        b = A((s * 0.35, h + 1.75, 0.50))
        top = A((s * 1.05, h + 2.45, 0.62))
        Q = [A((s * x, y, z)) for x, y, z in ((1.55, h + 1.1, 0.42), (1.60, h - 0.4, 0.52), (1.30, h - 1.6, 0.80), (0.85, h - 2.4, 1.05), (0.25, h - 2.7, 1.10))]
        g = limb("wing2", [b, top], [0.14, 0.10], n=6, box=0.4) + spike("bone", top, top + A((s * 0.12, 0.62, -0.20)), 0.10, n=5, box=0.2) + join([limb("wing2", [top, lerp(top, q, 0.5) + A((s * 0.14, 0, 0.05)), q], [0.08, 0.06, 0.02], n=4, box=0.2) for q in Q])
        for i in range(len(Q) - 1):
            mid_ = (Q[i] + Q[i + 1]) / 2 + A((-s * 0.02, 0.38, -0.02))
            V = [top, Q[i], mid_, Q[i + 1]]
            nn = unit(np.cross(Q[i] - top, Q[i + 1] - top)) * 0.03
            g = g + hull("wing", [v + nn for v in V] + [v - nn for v in V], tone=1.0 if i % 2 else 0.86, box=0.7)
        m.add("Cape", g, until=2, gear=True)
    # the sword, still only warm
    o = [(-0.30, 0), (0.30, 0), (0.42, 0.45), (0.34, 1.0), (0.46, 3.4), (0.30, 4.1), (0, 4.75), (-0.30, 4.1), (-0.46, 3.4), (-0.34, 1.0), (-0.42, 0.45)]
    S = limb("leather", [(0, -0.95, 0), (0, 0.25, 0)], 0.09, n=6, box=0.4) + gem("gem_", (0, -1.10, 0), 0.17, 0.36, n=6, box=0.2) + both_z(lambda q: horn("horn", [(0, 0.30, 0.10 * q), (0, 0.36, 0.62 * q), (0, 0.80, 1.00 * q)], 0.14, 0.03, n=6, mid=1, box=0.3)) + plate("metal", o, (0, 0.42, 0), (0, 0, 1), UP, 0.09, 0.07, edge="edge", edge_w=0.12, box=1.3) + plate("dark", [(-0.13, 0), (0.13, 0), (0.09, 3.0), (0, 3.3), (-0.09, 3.0)], (0, 0.72, 0), (0, 0, 1), UP, 0.125, 0.02, box=0) + join([gem("glow", (0, 1.1 + 0.62 * i, 0), 0.17, 0.42, n=4, waist=0, box=0) for i in range(5)])
    hold(m, S, tilt=24, out=14, roll=40)
    # (hurt: the wings open, everything that can burn does)
    m.jpair("Wing", "Torso", (0.34, h + 1.62, 0.40))
    b = A((0.34, h + 1.62, 0.42))
    e_, tip = b + A((1.35, 1.35, 0.55)), b + A((3.05, 2.35, 0.75))
    Q = [tip, b + A((4.10, 1.10, 0.85)), b + A((3.85, -0.35, 0.90)), b + A((3.0, -1.45, 0.90)), b + A((1.8, -2.0, 0.80)), b + A((0.5, -1.7, 0.50))]
    g = limb("wing2", [b, e_, tip], [0.18, 0.15, 0.08], n=6, box=0.6) + spike("bone", e_, e_ + A((0.05, 0.75, -0.25)), 0.13, n=5, box=0.2) + join([limb("wing2", [e_, lerp(e_, q, 0.5) + A((0, 0.12, 0.05)), q], [0.10, 0.07, 0.02], n=4, box=0.2) for q in Q[1:]])
    for i in range(len(Q) - 1):
        mid_ = (Q[i] + Q[i + 1]) / 2 * 0.86 + e_ * 0.14
        V = [e_, Q[i], mid_, Q[i + 1]]
        nn = unit(np.cross(Q[i] - e_, Q[i + 1] - e_)) * 0.03
        g = g + hull("wing" if i % 2 else "coat", [v + nn for v in V] + [v - nn for v in V], box=0.8)
        g = g + X.fire(Q[i + 1], 0.75, 0.26, 1, slot="flame", core="flame2", lean=(0.3, 0, 0.2))
    m.pair("Wing", g, phase=2, gear=True)
    q = rotm("x", -24) @ rotm("z", -14) @ rotm("y", 40)
    m.add("ForeR", join([X.fire((0, 1.0 + 0.85 * i, 0.42 * (1 if i % 2 else -1)), 1.15, 0.30, 2, slot="flame", core="flame2", lean=(0, 0, 0.35 * (1 if i % 2 else -1)), seed=i) for i in range(5)]).turn(q).move(m.F["grip"]), phase=2, gear=True)
    m.add(J, join([X.fire(c + A((s * 0.62, 2.42, -0.25)), 0.75, 0.22, 2, slot="flame", core="flame2") for s in (1, -1)]) + X.fire(c + A((0, 0.42, 0.05)), 1.3, 0.34, 3, slot="flame", core="flame2"), phase=2, gear=True)
    cracks(m, "Torso", "glow", 6, 0.9, 0.07, FRONT, 3)
    return m
