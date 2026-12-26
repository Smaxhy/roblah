"""the four Monarchs of the hourly invasion (docs/MONARCH_INVASION.md): each a person in two forms. What
the first form loses is until=2, what breaks out of it is phase=2: the server sets the model's Phase to 2."""
from mk_fam_royal import *  # noqa: F401,F403
from mk_fam_royal import A, G, X, math, np, UP, both, both_z
from mk_fam_boss4 import design
from mk_fam_boss10 import bolt


def swing(g, tilt, out, roll=0):
    """a thing turned as hold() turns it"""
    return g.turn(rotm("x", -tilt) @ rotm("z", -out) @ rotm("y", roll))


def bell_(slot, lip, k=1.0, n=8, tongue=None):
    """a small whole bell, its loop at the origin"""
    g = lathe(slot, [(-0.98, 0.52), (-0.86, 0.46), (-0.55, 0.33), (-0.25, 0.27), (-0.12, 0.12)], n=n, box=0.5) + lathe(lip, [(-1.04, 0.54), (-0.94, 0.56)], n=n, box=0) + ring(lip, (0, -0.02, 0), 0.10, 0.035, n=7, axis=(1, 0, 0), box=0)
    if tongue:
        g = g + blob(tongue, (0, -1.10, 0), 0.13, seg=(3, 6), box=0)
    return g.scale(k)


def chain_(slot, pts, n, k=1.0):
    """links, turned each way"""
    P = resample([A(p) for p in pts], n + 1)
    g = G()
    for i in range(n):
        d = P[i + 1] - P[i]
        g = g + block(slot, (P[i] + P[i + 1]) / 2, (0.15 * k, float(np.linalg.norm(d)) * 1.25, 0.05 * k) if i % 2 else (0.05 * k, float(np.linalg.norm(d)) * 1.25, 0.15 * k), 0, basis(unit(d)), box=0)
    return g


# ── Corrow, Monarch of the Last Bell ─────────────────────────────────────────
@design("inv_corrow")
def _(k):
    """black plate edged in gold; the half of a cracked bell that he wears for a crown; a sword cast as its tongue"""
    m = person(k, hip=3.26, knee=1.76, sh=(1.12, 5.02, 0.02), el=(1.46, 3.96, 0.10), wr=(1.62, 3.04, -0.32), neck=5.26, head=5.92, hr=0.46, st=0.47, chest=(0.78, 0.54), waist=(0.50, 0.37), thigh=0.36, hand="plate2",
               under=(30, 28, 38), plate_=(40, 40, 52), plate2=(66, 66, 82), gold=(230, 182, 88), gold2=(158, 114, 54), bell=(182, 134, 66), bell2=(146, 104, 52), cloth=(38, 36, 54), cloth2=(112, 30, 42), glow=(255, 220, 130), white=(255, 244, 210), steel=(186, 184, 198), dark=(14, 12, 18), eye=(255, 220, 130), flame=(255, 206, 110), flame2=(255, 244, 204))
    m.glow |= {"white", "flame", "flame2"}
    h = m.F["hipy"]
    sh, c = m.F["sh"], m.F["headc"]
    T = lambda g, **o: m.add("Torso", g, gear=True, **o)  # noqa: E731
    cuirass(m, "plate_", "gold", 1.12, 3, "plate2")
    # (the right one goes)
    one = plate("plate_", [(0.0, -0.54), (0.41, -0.36), (0.76, -0.02), (0.73, 0.27), (0.48, 0.38), (0.0, 0.23)], (0.015, h + 1.44, m.F["pecz"]), (cs(26), 0, sn(26)), (0, 1, 0.10), 0.055, 0.04, edge="gold", edge_w=0.07, crown=0.10, box=0.4)
    T(one.mirror())
    T(one, until=2)
    T(plate("gold", [(-0.10, 0.18), (0.10, 0.18), (0.15, -0.10), (0.24, -0.22), (-0.24, -0.22), (-0.15, -0.10)], (0, h + 1.42, m.F["pecz"] - 0.14), (1, 0, 0), UP, 0.05, 0.03, box=0) + blob("gold", (0, h + 1.14, m.F["pecz"] - 0.14), 0.07, seg=(3, 6), box=0))
    # skirts of plate over skirts of cloth
    for i, a in enumerate(range(24, 337, 39)):
        p, u = A((sn(a) * 0.60, h + 0.08, -cs(a) * 0.48)), A((cs(a), 0, sn(a)))
        T(cloth("cloth", [p - u * 0.30, p, p + u * 0.30], 2.1 + 0.18 * (i % 2), 0.17, 0.12, out=(sn(a), 0, -cs(a)), rows=3, trim="gold2", trim_h=0.10, seed=i, box=0.5))
    T(fan_(("plate_", "plate2"), 9, h + 0.16, 0.68, 0.56, 1.02, 0.52, 0.34, a0=20, a1=340, edge="gold", edge_w=0.07, point=0.30, crown=0.06))
    T(limb("gold", [(0, h + 0.24, 0), (0, h + 0.08, 0)], [(0.66, 0.53), (0.68, 0.55)], n=10, cap=(0.1, 0.1), box=0.2) + lathe("gold", [(0, 0.26), (0.10, 0.20), (0.16, 0.08)], n=8, R=rotm("x", -90), at=(0, h + 0.14, -0.54), box=0.1))
    tabard(m, "cloth2", "gold", 0.36, 2.25, rag=0.16, y=h + 0.05, z=-0.60, mark=lambda p: plate("gold", [(-0.07, 0.22), (0.07, 0.22), (0.10, 0.0), (0.19, -0.14), (-0.19, -0.14), (-0.10, 0.0)], p, (1, 0, 0), (0, 1, 0.07), 0.03, 0.02, box=0) + blob("gold", p + A((0, -0.22, -0.01)), 0.055, seg=(3, 5), box=0))
    # shoulders cast as bells, one inside the next
    R = rotm("z", -26)
    pd = lambda y, k_: (lathe("plate_", [(0.0, 0.74), (0.12, 0.68), (0.34, 0.52), (0.56, 0.44), (0.72, 0.20)], n=11, box=0.7) + lathe("gold", [(-0.05, 0.77), (0.06, 0.78)], n=11, box=0) + ring("gold", (0, 0.40, 0), 0.50, 0.03, n=11, box=0)).scale(k_).turn(R).move(sh + A((0.12, y, 0)))  # noqa: E731
    top = lathe("gold", [(0.0, 0.20), (0.10, 0.22), (0.18, 0.12)], n=8, box=0.1).turn(R).move(sh + A((0.40, 0.60, 0))) + ring("gold", sh + A((0.50, 0.84, 0)), 0.13, 0.045, n=8, axis=(0, 0, 1), box=0)
    P_ = pd(-0.34, 0.92) + pd(-0.02, 1.0) + top
    m.add("ArmR", P_, gear=True)
    m.add("ArmL", P_.mirror(), gear=True, until=2)
    m.add("ArmL", lathe("plate2", [(-0.30, 0.42), (0.0, 0.46), (0.24, 0.34), (0.34, 0.12)], n=9, box=0.3).turn(rotm("z", 20)).move(sh * A((-1, 1, 1))) + join([gem("glow", sh * A((-1, 1, 1)) + A((-0.26 - 0.10 * i, 0.30 - 0.22 * i, -0.15 + 0.18 * i)), 0.13, 0.62, n=4, R=rotm("z", 34 + 18 * i), box=0.1) for i in range(3)]), gear=True, phase=2)
    gorget_(m, "plate_", "gold", 0.44, 0.46, 1.5)
    gauntlet(m, "plate_", "gold", 0.44)
    greaves_(m, "plate_", "gold", 0.34, foot=1.05)
    cloak(m, "cloth", "gold", 1.22, y=h + 1.80, z=0.56, rag=0.16, flare=0.24, n=7, rows=4, trim_h=0.16)
    cloak(m, "cloth2", None, 1.02, y=h + 1.70, z=0.50, rag=0.10, flare=0.20, n=5, rows=3)
    # small bells that never ring together
    for i, p in enumerate((A((0.72, h + 0.02, -0.28)), A((-0.74, h + 0.02, -0.22)))):
        J = "Sway%d" % (i + 2)
        m.joint(J, "Torso", p)
        m.add(J, chain_("gold2", [p, p - A((0, 0.32, 0))], 3, 0.6) + bell_("bell", "gold", 0.52, 7, "gold2").move(p - A((0, 0.32, 0))), gear=True)
    # the head, and what is left of the bell round it
    visor(m, "plate_", "gold", "glow", style="slit")
    prof = [(-0.62, 1.34), (-0.42, 1.16), (0.02, 0.94), (0.56, 0.82), (1.06, 0.74), (1.36, 0.50), (1.46, 0.12)]
    g = shell_("bell", prof, 50, 304, 11, 0.09, c + A((0, 0.18, 0.06)), "gold", jag=2, seed=5)
    g = g + both(limb("gold2", [c + A((0.0, 1.58, 0.06)), c + A((0.22, 1.86, 0.06)), c + A((0.0, 2.10, 0.06))], 0.08, n=5, box=0.1)) + bolt("dark", [c + A((-1.02, -0.30, -0.62)), c + A((-0.90, 0.05, -0.42)), c + A((-0.94, 0.36, -0.20)), c + A((-0.78, 0.72, -0.24)), c + A((-0.80, 1.05, 0.02))], 0.05, 0.02)
    m.add("Head", g, gear=True, until=2)
    m.add("Head", both(spike("gold", c + A((0.36, 0.30, 0.0)), c + A((0.62, 1.10, 0.22)), 0.12, n=4, flat=0.5, box=0.1)) + spike("gold", c + A((0, 0.42, -0.30)), c + A((0, 1.05, -0.24)), 0.11, n=4, flat=0.5, box=0.1), gear=True, phase=2)
    # the tongue of the bell: thin at the hand, all its weight at the end
    o = [(-0.15, 0), (0.15, 0), (0.12, 1.40), (0.17, 2.20), (0.34, 2.85), (0.64, 3.25), (0.78, 3.72), (0.66, 4.18), (0.34, 4.48), (0.0, 5.10), (-0.34, 4.48), (-0.66, 4.18), (-0.78, 3.72), (-0.64, 3.25), (-0.34, 2.85), (-0.17, 2.20), (-0.12, 1.40)]
    H = limb("under", [(0, -1.05, 0), (0, 0.25, 0)], 0.09, n=6, box=0.5) + ring("gold", (0, -1.28, 0), 0.20, 0.06, n=9, axis=(1, 0, 0), box=0.1) + lathe("gold", [(0.12, 0.44), (0.24, 0.40), (0.50, 0.24), (0.72, 0.18), (0.80, 0.08)], n=9, box=0.4) + join([ring("gold", (0, y, 0), 0.12, 0.035, n=7, box=0) for y in (-0.7, -0.35, 0.0)])
    S = plate("plate_", o, (0, 0.55, 0), (0, 0, 1), UP, 0.11, 0.08, edge="steel", edge_w=0.13, crown=0.05, box=1.4) + both(plate("gold", [(0, -0.32), (0.14, 0), (0, 0.32), (-0.14, 0)], (0.16, 4.26, 0), (0, 0, 1), UP, 0.03, 0.02, box=0) + plate("gold2", [(-0.04, 0), (0.04, 0), (0.03, 2.3), (-0.03, 2.3)], (0.135, 1.1, 0), (0, 0, 1), UP, 0.02, 0.0, box=0))
    tilt, out, roll = 26, 15, 45
    m.add("ForeR", swing(H, tilt, out, roll).move(m.F["grip"]), gear=True)
    m.add("ForeR", swing(S, tilt, out, roll).move(m.F["grip"]), gear=True, until=2)

    # ── form 2: the bell breaks
    m.add("Head", X.fire(c + A((0, 0.34, 0.06)), 1.9, 0.40, 5, slot="flame", core="flame2") + bolt("glow", [c + A((0.05, 0.42, -0.50)), c + A((0.18, 0.18, -0.56)), c + A((0.02, -0.04, -0.60)), c + A((0.14, -0.30, -0.52))], 0.05, 0.02), gear=True, phase=2)
    T(blob("glow", (0.36, h + 1.42, -0.40), (0.34, 0.40, 0.26), seg=(4, 7), box=0.2) + join([limb("plate2", [(0.06, h + 1.66 - 0.24 * i, -0.72), (0.42, h + 1.62 - 0.24 * i, -0.66), (0.70, h + 1.60 - 0.22 * i, -0.36)], [0.05, 0.06, 0.04], n=4, box=0) for i in range(3)]), phase=2)
    cracks(m, "Torso", "glow", 5, 0.9, 0.07, FRONT, 5)
    J = "Whirl1"
    q = A((0, h + 0.62, 0.05))
    m.joint(J, "Torso", q)
    big = [(-0.80, 3.28), (-0.52, 3.06), (0.02, 2.86), (0.58, 2.76)]
    for i in range(9):
        a = 40 * i
        R_ = euler(x=(-14, 10, -4, 16, -9, 6, -16, 12, 2)[i], z=(8, -12, 14, -6, 10, -15, 5, -9, 13)[i])
        w = (13, 8, 14, 9, 12, 7, 13, 9, 10)[i]
        g = shell_("bell" if i % 2 else "bell2", big if i % 3 else big[1:], a - w, a + w, 2, 0.16, lip="gold" if i % 3 else None, jag=1, seed=i * 7 + 1)
        cc = A((sn(a) * 2.95, -0.1, -cs(a) * 2.95))
        g = g.move(cc * -1).turn(R_).move(cc + A((0, (0.3, -0.35, 0.1, 0.45, -0.2, 0.25, -0.45, 0.15, -0.1)[i], 0)))
        m.add(J, g.move(q), gear=True, phase=2)
    m.add(J, join([gem("glow", q + A((sn(a) * 2.95, 0.55 * sn(a * 3), -cs(a) * 2.95)), 0.13, 0.42, n=4, box=0) for a in range(20, 380, 40)]), gear=True, phase=2)
    S2 = limb("white", [(0, 0.5, 0), (0, 3.2, 0), (0, 4.6, 0), (0, 6.2, 0)], [0.07, 0.12, 0.20, 0.03], n=6, box=0.4)
    for i, (y0, y1, w0, w1) in enumerate(((0.7, 1.9, 0.16, 0.20), (2.1, 3.1, 0.24, 0.42), (3.3, 4.2, 0.50, 0.66), (4.4, 5.5, 0.62, 0.10))):
        S2 = S2 + both_z(lambda s: plate("plate_", [(0, y0), (w0, y0 + 0.10), (w1, y1 - 0.12), (0.02, y1)], (0, 0, s * (0.16 + 0.05 * i)), (0, 0, s), UP, 0.10, 0.05, edge="gold", edge_w=0.07, box=0.5))
    m.add("ForeR", swing(S2, tilt, out, roll).move(m.F["grip"]), gear=True, phase=2)
    return m


# ── Isaura, Monarch of Glass Rain ────────────────────────────────────────────
@design("inv_isaura")
def _(k):
    """pale steel and glass: a mask, a crown of tall shards, a cloak made of panes, a spear longer than she is"""
    m = person(k, hip=3.42, knee=1.84, sh=(0.90, 5.12, 0.03), el=(1.18, 4.12, 0.12), wr=(1.36, 3.22, -0.28), neck=5.36, head=5.98, hr=0.42, st=0.36, chest=(0.56, 0.40), waist=(0.32, 0.25), thigh=0.28, hand="steel",
               under=(44, 58, 98), steel=(214, 224, 238), steel2=(162, 180, 208), trim=(246, 250, 255), deep=(64, 112, 190), glass=(112, 194, 242), glass2=(186, 232, 255), mask=(240, 244, 252), hair=(206, 224, 246), cloth=(48, 66, 116), cloth2=(34, 48, 90), glow=(196, 242, 255), white=(244, 252, 255), dark=(20, 26, 46), eye=(170, 236, 255), gold=(206, 214, 232))
    m.glow |= {"white"}
    m.clear["glass"], m.clear["glass2"] = 0.14, 0.08
    h = m.F["hipy"]
    sh, c = m.F["sh"], m.F["headc"]
    T = lambda g, **o: m.add("Torso", g, gear=True, **o)  # noqa: E731
    cuirass(m, "steel", "trim", 1.10, 3, "steel2")
    one = plate("steel", [(0.0, -0.44), (0.30, -0.36), (0.55, -0.05), (0.54, 0.26), (0.34, 0.36), (0.0, 0.16)], (0.012, h + 1.40, m.F["pecz"]), (cs(24), 0, sn(24)), (0, 1, 0.16), 0.05, 0.04, edge="trim", edge_w=0.05, crown=0.15, box=0.4)
    T(both(one) + gem("glass", (0, h + 1.34, m.F["pecz"] - 0.12), 0.14, 0.52, n=4, box=0) + both(plate("deep", [(0.05, 0.36), (0.22, 0.30), (0.12, -0.42), (0.03, -0.50)], (0, h + 0.72, -0.36), (1, 0, 0.3), UP, 0.04, 0.02, box=0)))
    # a gown: cloth under, long panes over, open in front
    for i, a in enumerate(range(0, 360, 40)):
        p, u = A((sn(a) * 0.40, h + 0.10, -cs(a) * 0.33)), A((cs(a), 0, sn(a)))
        T(cloth("cloth" if i % 2 else "cloth2", [p - u * 0.24, p, p + u * 0.24], 3.0 if 90 < a < 270 else 2.6, 0.25, 0.06, out=(sn(a), 0, -cs(a)), rows=3, trim="trim", trim_h=0.09, seed=i, box=0.5))
    for i, a in enumerate((34, 66, 98, 130, 230, 262, 294, 326)):
        p, v = A((sn(a) * 0.48, h + 0.16, -cs(a) * 0.40)), unit(A((-sn(a) * 0.36, 1, cs(a) * 0.36)))
        L = 2.25 + 0.30 * (i % 2)
        T(plate("glass" if i % 2 else "deep", [(-0.13, 0), (0.13, 0), (0.27, -L * 0.62), (0, -L), (-0.27, -L * 0.62)], p, (cs(a), 0, sn(a)), v, 0.04, 0.03, edge="steel", edge_w=0.05, crown=0.04, box=0.4))
    T(fan_("steel", 8, h + 0.20, 0.44, 0.36, 0.50, 0.32, 0.5, a0=20, a1=340, edge="trim", edge_w=0.045, point=0.5) + limb("trim", [(0, h + 0.26, 0), (0, h + 0.14, 0)], [(0.42, 0.34), (0.43, 0.35)], n=10, cap=(0.1, 0.1), box=0.1))
    # shoulders: blades swept up and out
    def pau(gl="glass"):
        g = blob("steel", sh + A((0.05, 0.06, 0)), (0.34, 0.27, 0.36), seg=(4, 8), box=0.5)
        for i, (a, L, z) in enumerate(((62, 1.55, 0.10), (38, 1.30, 0.02), (14, 1.05, -0.06), (-12, 0.80, -0.10))):
            g = g + plate(("steel", gl)[i % 2], [(-0.02, -0.15), (L * 0.45, -0.24), (L, 0.0), (L * 0.40, 0.17), (0.0, 0.13)], sh + A((0.12, 0.14 - 0.06 * i, z)), (cs(a), sn(a), 0.20), (-sn(a), cs(a), -0.15), 0.05, 0.03, edge="trim", edge_w=0.045, box=0.4)
        return g
    m.add("ArmL", pau().mirror(), gear=True)
    m.add("ArmR", pau(), gear=True, until=2)
    m.add("ArmR", blob("steel2", sh + A((0.05, 0.04, 0)), (0.30, 0.24, 0.32), seg=(4, 7), box=0.3) + join([gem("white" if i == 1 else "glass2", sh + A((0.14 + 0.13 * i, 0.26 - 0.12 * i, 0.06 * i)), 0.13, 0.80 - 0.15 * i, n=4, R=rotm("z", -22 - 24 * i), box=0.1) for i in range(3)]), gear=True, phase=2)
    gorget_(m, "steel", "trim", 0.33, 0.50, 1.35)
    gauntlet(m, "steel", "trim", 0.34)
    m.pair("Fore", plate("glass", [(0, -0.45), (0.30, 0.30), (0.12, 0.85), (0, 0.55)], lerp(m.F["el"], m.F["wr"], 0.5) + A((0.20, 0, 0.06)), (1, 0, 0.35), unit(m.F["el"] - m.F["wr"]), 0.04, 0.03, box=0.2), gear=True)
    greaves_(m, "steel", "trim", 0.22, foot=0.95)
    # the cloak: five falls of panes, each row over the next
    m.joint("Cape", "Torso", (0, h + 1.72, 0.34))
    for r_ in range(5):
        y = h + 1.80 - 0.92 * r_
        n = 4 + r_ % 2
        w = 0.66 + 0.20 * r_
        for i in range(n):
            q = -1 + 2 * i / (n - 1)
            z = 0.36 + 0.15 * r_ - 0.26 * q * q
            sl = ("glass", "deep", "glass2", "glass")[(i + r_ * 2) % 4]
            L = 1.22 if r_ < 4 else 1.0
            ww = 1.25 * w * 2 / n / 2
            m.add("Cape", plate(sl, [(-ww * 0.8, 0.06), (ww * 0.8, 0.06), (ww, -L * 0.62), (0, -L), (-ww, -L * 0.62)], (q * w, y, z), unit(A((1, 0, -0.5 * q))), unit(A((-0.12 * q, 1, -0.24))), 0.035, 0.03, edge="steel", edge_w=0.045, box=0.5), gear=True, until=2)
    m.add("Cape", limb("steel", [(-0.92, h + 1.72, 0.14), (-0.4, h + 1.92, 0.36), (0.4, h + 1.92, 0.36), (0.92, h + 1.72, 0.14)], 0.075, n=5, box=0.2), gear=True)
    # the head: long straight hair, a mask in two halves, seven shards standing
    r = m.F["headr"]
    m.add("Head", blob("dark", c + A((0, 0, 0.02)), (r * 0.72, r * 0.98, r * 0.78), seg=(6, 9), box=1.0))
    m.add("Head", join([tuft("hair", c + A((sn(a) * 0.28, 0.24, 0.02 - cs(a) * 0.26)), (sn(a) * 0.35, -0.9, -cs(a) * 0.30 + 0.12), 2.1 if 120 < a < 240 else 1.45, 0.32, 0.0, thick=0.35) for a in (78, 108, 138, 166, 194, 222, 252, 282)]) + blob("hair", c + A((0, 0.18, 0.09)), (r * 0.90, r * 0.86, r * 0.86), seg=(4, 9), box=0.3))
    half = hull("mask", [c + A(p) for p in ((0.0, 0.36, -0.36), (0.26, 0.30, -0.24), (0.33, 0.06, -0.18), (0.27, -0.24, -0.22), (0.0, -0.44, -0.36), (0.12, -0.42, -0.34), (0.0, 0.0, -0.44), (0.18, 0.02, -0.42), (0.0, -0.26, -0.425), (0.18, -0.22, -0.385))], box=0.4)
    slit_ = plate("dark", [(0.05, -0.01), (0.25, 0.07), (0.24, 0.02), (0.08, -0.05)], c + A((0, 0.04, -0.445)), (1, 0, 0.30), UP, 0.02, 0.0, box=0) + plate("eye", [(0.09, 0.0), (0.22, 0.05), (0.21, 0.03), (0.10, -0.02)], c + A((0, 0.04, -0.468)), (1, 0, 0.30), UP, 0.02, 0.0, box=0)
    tear = plate("deep", [(-0.022, 0), (0.022, 0), (0, -0.30)], c + A((0.14, -0.03, -0.435)), (1, 0, 0.3), (0, 1, -0.2), 0.02, 0.0, box=0)
    m.add("Head", (half + slit_ + tear).mirror(), gear=True)
    m.add("Head", half + slit_ + tear, gear=True, until=2)
    m.add("Head", band("steel", c + A((0, 0.32, 0.0)), 0.36, 0.40, 0.12, 0.05, n=10, box=0.2) + join([gem("glass2" if i % 2 else "glass", c + A((sn(a) * 0.36, 0.40 + L * 0.42, -cs(a) * 0.40)), w, L, n=4, low=0.35, R=basis(unit(A((sn(a) * 0.20, 1, -cs(a) * 0.12)))), box=0.3) for i, (a, L, w) in enumerate(((0, 2.30, 0.17), (34, 1.70, 0.14), (-34, 1.70, 0.14), (68, 1.25, 0.12), (-68, 1.25, 0.12), (106, 0.85, 0.11), (-106, 0.85, 0.11)))]) + gem("deep", c + A((0, 0.34, -0.45)), 0.10, 0.24, n=4, box=0), gear=True)
    # the spear
    H = limb("steel2", [(0, -2.9, 0), (0, 3.2, 0)], [0.055, 0.065], n=6, box=1.0) + join([ring("trim", (0, y, 0), 0.10, 0.035, n=7, box=0) for y in (-1.4, 0.5, 2.0)]) + gem("glass", (0, -3.25, 0), 0.12, 0.8, n=4, box=0.2)
    S = gem("glass2", (0, 4.35, 0), 0.24, 2.7, n=4, low=0.30, box=0.9) + both_z(lambda s: gem("glass", (0, 3.55, s * 0.24), 0.12, 1.25, n=4, low=0.35, R=rotm("x", s * 14), box=0.3)) + lathe("steel", [(-0.10, 0.10), (0.10, 0.20), (0.24, 0.10)], n=6, at=(0, 3.10, 0), box=0.2)
    tilt, out, roll = 14, 12, 45
    m.add("ForeR", swing(H, tilt, out, roll).move(m.F["grip"]), gear=True)
    m.add("ForeR", swing(S, tilt, out, roll).move(m.F["grip"]), gear=True, until=2)

    # ── form 2: six wings, and half a face
    m.add("Head", plate("white", [(0.05, -0.03), (0.27, 0.12), (0.26, -0.02), (0.10, -0.10)], c + A((0, 0.05, -0.34)), (1, 0, 0.30), UP, 0.04, 0.0, box=0) + join([gem("glass2", c + A((0.36 + 0.14 * i, 0.34 - 0.30 * i, -0.30 - 0.04 * i)), 0.07, 0.24, n=4, R=rotm("z", 40 * i), box=0) for i in range(4)]) + bolt("white", [c + A((0.02, 0.34, -0.42)), c + A((-0.10, 0.14, -0.47)), c + A((-0.03, -0.02, -0.49)), c + A((-0.12, -0.24, -0.41))], 0.022, 0.01), gear=True, phase=2)

    def wing(at_, a0, a1, n, L, w, back_, cols):
        g = blob("steel", at_, (0.14, 0.18, 0.14), seg=(3, 6), box=0.1)
        for i in range(n):
            a = a0 + (a1 - a0) * i / (n - 1)
            l_ = L * (1 - 0.13 * i)
            d = A((cs(a), sn(a), back_ + 0.05 * i))
            g = g + plate(cols[i % len(cols)], [(0.0, -0.05), (l_ * 0.55, -w), (l_ * 0.90, -w * 0.42), (l_, 0.02), (l_ * 0.72, w * 0.62), (0.0, 0.06)], at_ + A((0.04 * i, -0.06 * i, 0.05 * i)), unit(d), (-sn(a), cs(a), 0), 0.035, 0.03, edge="trim", edge_w=0.05, crown=0.03, box=0.5)
        return g
    w0, w1, w2 = A((0.26, h + 1.62, 0.40)), A((0.24, h + 1.28, 0.42)), A((0.22, h + 0.94, 0.40))
    m.jpair("Wing", "Torso", w0)
    m.pair("Wing", wing(w0, 74, 28, 4, 4.4, 0.34, 0.30, ("glass2", "glass", "deep")), gear=True, phase=2)
    for i, (w_, a0, a1, n, L) in enumerate(((w1, 20, -14, 3, 3.9), (w2, -28, -58, 3, 3.1))):
        g = wing(w_, a0, a1, n, L, 0.30, 0.34, ("glass", "glass2", "deep") if i else ("deep", "glass2", "glass"))
        for q, s in enumerate("RL"):
            J = "Pulse%d" % (1 + 2 * i + q)
            m.joint(J, "Torso", w_ * A((1 - 2 * q, 1, 1)))
            m.add(J, g.mirror() if q else g, gear=True, phase=2)
    S2 = gem("white", (0, 4.55, 0), 0.20, 3.2, n=4, low=0.28, box=0.7) + join([gem(("glass2", "glass", "deep")[i % 3], (sn(a) * 0.42, 3.9 + 0.35 * (i % 2), cs(a) * 0.42), 0.15, 1.7, n=4, low=0.35, R=basis(unit(A((sn(a) * 0.22, 1, cs(a) * 0.22)))), box=0.3) for i, a in enumerate(range(0, 360, 60))]) + ring("trim", (0, 3.30, 0), 0.40, 0.045, n=10, box=0)
    m.add("ForeR", swing(S2, tilt, out, roll).move(m.F["grip"]), gear=True, phase=2)
    cracks(m, "Torso", "white", 5, 0.8, 0.05, FRONT, 4)
    return m


# ── Marrowen, Monarch of the Red Harvest ─────────────────────────────────────
@design("inv_marrowen")
def _(k):
    """a reaper in a long leather coat, red to the lining: a hood under a crown of thorns, a sheaf on her back"""
    m = person(k, hip=3.38, knee=1.82, sh=(0.94, 5.08, 0.02), el=(1.24, 4.04, 0.12), wr=(1.42, 3.14, -0.30), neck=5.32, head=5.92, hr=0.43, st=0.38, chest=(0.60, 0.42), waist=(0.36, 0.28), thigh=0.29, hand="glove",
               under=(46, 30, 36), glove=(58, 40, 42), leather=(74, 48, 48), leather2=(104, 68, 60), cloth=(172, 30, 46), cloth2=(112, 18, 34), hood=(148, 24, 40), thorn=(58, 36, 40), thorn2=(96, 50, 50), metal=(122, 112, 122), edge=(230, 220, 222), trim=(196, 146, 92), grain=(206, 58, 58), grain2=(236, 116, 84), glow=(255, 84, 96), white=(255, 206, 196), eye=(255, 104, 108), dark=(18, 10, 14), wood=(70, 46, 46))
    m.glow |= {"white"}
    h = m.F["hipy"]
    sh, c = m.F["sh"], m.F["headc"]
    T = lambda g, **o: m.add("Torso", g, gear=True, **o)  # noqa: E731
    cuirass(m, "leather", None, 1.08, 0)
    T(limb("leather2", [(0, h + 0.86, -0.02), (0, h + 0.44, 0), (0, h + 0.10, 0)], [(0.46, 0.37), (0.42, 0.33), (0.50, 0.40)], n=10, mid=1, box=0.5) + join([both(limb("trim", [(0.13, h + 0.24 + 0.17 * i, -0.42), (-0.13, h + 0.34 + 0.17 * i, -0.42)], 0.025, n=4, sq=0, box=0)) for i in range(4)]))
    front_ = plate("cloth", [(-0.22, 0.50), (0.22, 0.50), (0.34, 0.10), (0.14, -0.62), (-0.14, -0.62), (-0.34, 0.10)], (0, h + 1.36, -0.56), (1, 0, 0), (0, 1, 0.04), 0.05, 0.04, edge="trim", edge_w=0.05, crown=0.10, box=0.3)
    T(front_, until=2)
    T(both(plate("leather", [(0.10, 0.52), (0.50, 0.46), (0.60, 0.05), (0.34, -0.60), (0.20, -0.66), (0.36, 0.0)], (0, h + 1.34, -0.56), (cs(20), 0, sn(20)), UP, 0.05, 0.03, edge="leather2", edge_w=0.06, box=0.3)) + limb("leather2", [(-0.66, h + 1.72, -0.30), (-0.10, h + 1.10, -0.62), (0.46, h + 0.42, -0.30)], [(0.09, 0.04)] * 3, n=4, box=0) + block("trim", (-0.10, h + 1.10, -0.65), (0.20, 0.20, 0.06), 0.03, rotm("z", 42), box=0))
    # coat tails: leather outside, red within
    for i, a in enumerate((28, 60, 94, 128, 162, 198, 232, 266, 300, 332)):
        p, u = A((sn(a) * 0.46, h + 0.14, -cs(a) * 0.37)), A((cs(a), 0, sn(a)))
        L = 3.0 if 90 < a < 270 else 2.65
        T(cloth("leather" if i % 2 else "leather2", [p - u * 0.25, p, p + u * 0.25], L, 0.27, 0.22, out=(sn(a), 0, -cs(a)), rows=3, trim="cloth", trim_h=0.13, seed=i + 3, box=0.5))
    for i, a in enumerate((0, 45, 315, 135, 180, 225)):
        p, u = A((sn(a) * 0.40, h + 0.06, -cs(a) * 0.32)), A((cs(a), 0, sn(a)))
        T(cloth("cloth2" if i % 2 else "cloth", [p - u * 0.24, p, p + u * 0.24], 2.7, 0.18, 0.30, out=(sn(a), 0, -cs(a)), rows=3, seed=i + 20, box=0.3))
    T(limb("leather", [(0, h + 0.22, 0), (0, h + 0.06, 0)], [(0.54, 0.44), (0.56, 0.46)], n=10, cap=(0.1, 0.1), box=0.2) + plate("metal", [(-0.17, 0.14), (0.17, 0.14), (0.12, -0.10), (0, -0.22), (-0.12, -0.10)], (0, h + 0.13, -0.48), (1, 0, 0), UP, 0.05, 0.03, edge="edge", edge_w=0.04, box=0))
    sick = [(0, 0), (0.10, -0.02), (0.44, -0.18), (0.60, -0.52), (0.46, -0.92), (0.40, -0.56), (0.26, -0.30), (0.0, -0.14)]
    for i, (p, s) in enumerate(((A((0.60, h + 0.02, -0.12)), 1), (A((-0.60, h + 0.02, -0.12)), -1))):
        J = "Sway%d" % (i + 1)
        m.joint(J, "Torso", p)
        m.add(J, limb("wood", [p, p - A((0, 0.42, 0))], 0.05, n=5, box=0.1) + plate("metal", sick, p - A((0, 0.36, 0)), (0, 0, -1), UP, 0.03, 0.02, edge="edge", edge_w=0.05, box=0.2), gear=True)
    # shoulders: leaves of leather with thorns through them
    pau = blob("leather", sh + A((0.05, 0.02, 0)), (0.36, 0.26, 0.38), seg=(4, 8), box=0.4)
    for i in range(3):
        pau = pau + plate("leather2" if i % 2 else "leather", [(-0.40, 0.10), (0.40, 0.10), (0.44, -0.18), (0.18, -0.46), (0, -0.60), (-0.18, -0.46), (-0.44, -0.18)], sh + A((0.18 + 0.12 * i, 0.26 - 0.25 * i, 0)), (0, 0, 1), unit(A((-0.60 + 0.10 * i, 1, 0))), 0.05, 0.03, edge="cloth", edge_w=0.05, crown=0.10, box=0.4)
    pau = pau + join([horn("thorn", [sh + A((0.16 + 0.12 * i, 0.24 - 0.10 * i, z)), sh + A((0.46 + 0.20 * i, 0.62 - 0.12 * i, z * 1.5)), sh + A((0.52 + 0.30 * i, 1.12 - 0.26 * i, z * 1.4))], 0.10, 0.012, n=5, mid=1, box=0.3) for i, z in ((0, 0.14), (1, -0.14), (2, 0.10))])
    m.pair("Arm", pau, gear=True)
    gauntlet(m, "leather", "trim", 0.33)
    m.pair("Fore", join([spike("thorn", lerp(m.F["el"], m.F["wr"], 0.25 + 0.25 * i) + A((0.24, 0, 0.06)), lerp(m.F["el"], m.F["wr"], 0.05 + 0.25 * i) + A((0.62, 0.05, 0.16)), 0.075, n=4, box=0.1) for i in range(3)]), gear=True)
    greaves_(m, "leather", "trim", 0.18, foot=0.98)
    for i, a in enumerate((-140, -100, -62, 62, 100, 140)):  # a collar of petals
        T(plate("leather", [(-0.22, 0), (0.22, 0), (0.30, 0.44), (0, 0.86), (-0.30, 0.44)], m.F["neck"] + A((sn(a) * 0.38, -0.22, 0.10 - cs(a) * 0.30)), (cs(a), 0, sn(a)), unit(A((sn(a) * 0.50, 1, -cs(a) * 0.40))), 0.045, 0.03, edge="cloth", edge_w=0.05, box=0.3))
    # the head
    r = m.F["headr"]
    m.add("Head", blob("dark", c, (r * 0.76, r * 0.98, r * 0.80), seg=(6, 9), box=1.0) + both(plate("eye", [(0.06, -0.02), (0.27, 0.09), (0.25, 0.01), (0.10, -0.06)], c + A((0, 0.06, -0.36)), (1, 0, 0.30), UP, 0.03, 0.0, box=0)) + hull("leather2", [c + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.27, -0.06, -0.26), (0.05, -0.05, -0.43), (0.18, -0.38, -0.22), (0.04, -0.44, -0.32))], box=0.2) + join([both(limb("dark", [c + A((0.07 + 0.06 * i, -0.14, -0.42 + 0.03 * i)), c + A((0.06 + 0.05 * i, -0.33, -0.37 + 0.03 * i))], 0.016, n=3, sq=0, box=0)) for i in range(2)]))
    ho = []
    for y, x, z0, z1 in ((-0.66, 0.50, -0.16, 0.42), (-0.20, 0.50, -0.38, 0.46), (0.22, 0.44, -0.52, 0.48), (0.52, 0.24, -0.50, 0.44)):
        ho.append((y, x, z0, z1))
    g = G()
    for i in range(3):
        (y, x, z0, z1), (Y, X1, Z0, Z1) = ho[i], ho[i + 1]
        g = g + both(hull("hood", [c + A(p) for p in ((x * 0.86, y, z0), (x, y, 0.05), (X1 * 0.86, Y, Z0), (X1, Y, 0.05), (x * 0.86 - 0.07, y, z0 + 0.03), (x - 0.08, y, 0.05), (X1 * 0.86 - 0.07, Y, Z0 + 0.03), (X1 - 0.08, Y, 0.05))], tone=1.0 - 0.06 * i, box=0.3) + hull("hood", [c + A(p) for p in ((x, y, 0.05), (0.0, y, z1), (X1, Y, 0.05), (0.0, Y, Z1), (x - 0.08, y, 0.05), (0, y, z1 - 0.08), (X1 - 0.08, Y, 0.05), (0, Y, Z1 - 0.08))], tone=0.90 + 0.05 * i, box=0.3))
    g = g + hull("hood", [c + A(p) for p in ((0.22, 0.50, -0.50), (-0.22, 0.50, -0.50), (0.26, 0.50, 0.05), (-0.26, 0.50, 0.05), (0, 0.50, 0.46), (0, 0.78, 0.0), (0, 0.62, -0.60), (0, 0.72, 0.62))], box=0.3)
    m.add("Head", g, gear=True, until=2)

    def thorns(k_, up, n=13, sd=1):
        t = c + A((0, 0.36 + up, 0.0))
        g = join([limb("thorn" if q else "thorn2", [t + A((sn(a) * 0.52 * k_, 0.07 * sn(a * 3 + 180 * q), -cs(a) * 0.56 * k_)) for a in range(0, 361, 30)], 0.055, n=4, box=0) for q in (0, 1)])
        for i in range(n):
            a = 360 / n * i
            L = (1.25, 0.62, 0.95, 0.55, 1.10)[i % 5] * (1.35 if i == 0 else 1) * k_
            p = t + A((sn(a) * 0.54 * k_, 0, -cs(a) * 0.58 * k_))
            g = g + horn("thorn" if i % 2 else "thorn2", [p, p + A((sn(a) * L * 0.42, L * 0.30, -cs(a) * L * 0.42)), p + A((sn(a) * L * 0.50, L * 0.95, -cs(a) * L * 0.50))], 0.085 * k_, 0.012, n=4, mid=1, box=0.2)
        return g
    m.add("Head", thorns(1.0, 0.04), gear=True)
    # the harvest on her back
    b = A((0, h + 1.10, 0.52))
    S = G()
    for i in range(11):
        a = -50 + 10 * i
        L = 2.6 + 0.35 * (i % 3)
        t = b + A((sn(a) * L, cs(a) * L, 0.16 + 0.10 * (i % 2)))
        S = S + limb("trim", [b + A((sn(a) * -0.5, -0.8, 0.1)), b, t], 0.03, n=3, sq=0, box=0.1) + gem("grain" if i % 2 else "grain2", t + A((sn(a) * 0.25, cs(a) * 0.25, 0)), 0.16, 0.95, n=5, R=rotm("z", -a), box=0.3)
    T(S + ring("leather2", b, 0.24, 0.07, n=8, box=0.1), until=2)
    # the scythe
    def scythe():
        g = limb("wood", [(0, -2.9, 0.10), (0, -1.0, -0.06), (0, 1.0, 0.06), (0, 3.0, -0.02), (0, 4.3, 0.12)], [0.07, 0.08, 0.08, 0.09, 0.10], n=5, mid=1, box=1.0) + join([ring("leather2", (0, y, z), 0.11, 0.04, n=7, w=0.14, box=0) for y, z in ((-0.35, -0.02), (0.35, 0.03), (2.2, 0.02))]) + spike("metal", (0, -2.8, 0.1), (0, -3.5, 0.14), 0.09, n=4, box=0.2)
        o = [(-0.35, 0.10), (-0.10, 0.42), (0.70, 0.62), (1.80, 0.48), (2.80, -0.08), (3.45, -1.05), (3.70, -2.05), (3.10, -1.25), (2.35, -0.62), (1.40, -0.28), (0.50, -0.26), (-0.10, -0.30)]
        g = g + plate("metal", o, (0, 4.15, 0.05), (0, 0, -1), UP, 0.07, 0.06, edge="edge", edge_w=0.12, box=1.2) + plate("cloth", [(0.05, 0.06), (0.70, 0.26), (1.65, 0.16), (2.45, -0.24), (1.40, 0.02), (0.55, 0.02)], (0, 4.15, 0.05), (0, 0, -1), UP, 0.10, 0.02, box=0) + join([horn("thorn", [(0, 4.2 - 0.30 * i, 0.12), (0, 4.45 - 0.30 * i, 0.52), (0, 4.75 - 0.36 * i, 0.70)], 0.09, 0.012, n=4, mid=1, box=0.2) for i in range(3)]) + block("leather", (0, 4.05, 0.06), (0.22, 0.60, 0.30), 0.05, box=0.2)
        return g
    tilt, out, roll = 8, 12, -52
    Z = swing(scythe(), tilt, out, roll).move(m.F["grip"])
    m.add("ForeR", Z, gear=True)

    # ── form 2: the thorns come through
    m.add("ForeL", swing(scythe(), tilt + 10, out + 6, roll).move(m.F["grip"]).mirror(), gear=True, phase=2)
    T(blob("glow", (0, h + 1.34, -0.40), (0.24, 0.42, 0.22), seg=(4, 8), box=0.2) + both(join([horn("thorn2", [(0.46, h + 1.70 - 0.32 * i, -0.46), (0.34, h + 1.64 - 0.32 * i, -0.86), (0.05, h + 1.48 - 0.32 * i, -0.84)], 0.075, 0.012, n=4, mid=1, box=0.1) for i in range(3)])), phase=2)
    w0 = A((0.20, h + 1.45, 0.38))
    m.jpair("Wing", "Torso", w0)
    g = G()
    for i, (a, L, f) in enumerate(((68, 4.3, -0.5), (40, 4.1, -0.9), (12, 3.6, -1.1), (-18, 2.9, -1.0))):
        d = A((cs(a), sn(a), 0))
        b_ = w0 + A((0, -0.24 * i, 0))
        P_ = [b_, b_ + d * L * 0.36 + A((0, 0.10, 0.75)), b_ + d * L * 0.74 + A((0, 0.45, 0.45)), b_ + d * L * 0.98 + A((0.10, 0.85 if a > 0 else 0.35, f))]
        g = g + horn("thorn" if i % 2 else "thorn2", P_, 0.21 - 0.02 * i, 0.02, n=5, mid=1, box=0.7) + join([spike("thorn2", lerp(P_[q], P_[q + 1], 0.5), lerp(P_[q], P_[q + 1], 0.5) + A((0.12 * d[0], 0.50, 0.30)), 0.075, n=4, box=0.1) for q in range(2)]) + limb("glow", [P_[1] + A((0, 0.02, -0.17)), P_[2] + A((0, 0.0, -0.13))], [0.04, 0.02], n=4, sq=0, box=0)
    m.pair("Wing", g, gear=True, phase=2)
    m.add("Head", join([horn("thorn" if i % 2 else "thorn2", [c + A((sn(a) * 0.24, 0.22, 0.06 - cs(a) * 0.24)), c + A((sn(a) * 0.60, 0.35, 0.55)), c + A((sn(a) * 0.95, 0.10 + 0.25 * (i % 3), 1.25))], 0.15, 0.02, n=5, mid=1, box=0.2) for i, a in enumerate((70, 100, 130, 160, 200, 230, 260, 290))]) + both(spike("glow", c + A((0.16, 0.08, -0.37)), c + A((0.50, 0.42, -0.10)), 0.06, n=4, flat=0.6, box=0)), gear=True, phase=2)
    cracks(m, "Torso", "glow", 5, 0.8, 0.055, FRONT, 3)
    return m


# ── Saverne, Monarch of the Drowned Crown ────────────────────────────────────
@design("inv_saverne")
def _(k):
    """a king the sea kept: green bronze, barnacles, chain across him, and the anchor that took him down"""
    m = person(k, hip=3.20, knee=1.72, sh=(1.26, 5.00, 0.02), el=(1.64, 3.90, 0.10), wr=(1.80, 2.94, -0.34), neck=5.26, head=5.88, hr=0.48, st=0.54, chest=(0.88, 0.62), waist=(0.62, 0.47), thigh=0.40, hand="bronze2",
               under=(34, 50, 60), bronze=(84, 152, 138), bronze2=(54, 104, 102), brass=(206, 164, 88), barn=(228, 220, 198), barn2=(150, 138, 124), kelp=(58, 92, 60), kelp2=(90, 128, 72), chain=(120, 126, 134), cloth=(44, 78, 98), cloth2=(28, 50, 68), coral=(232, 112, 100), water=(84, 186, 214), water2=(168, 234, 240), glow=(150, 244, 232), white=(224, 252, 250), eye=(150, 244, 232), dark=(12, 22, 28), iron=(74, 84, 96), edge=(196, 214, 212), trim=(206, 164, 88))
    m.glow |= {"white"}
    m.clear["water"], m.clear["water2"] = 0.28, 0.18
    h = m.F["hipy"]
    sh, c = m.F["sh"], m.F["headc"]
    T = lambda g, **o: m.add("Torso", g, gear=True, **o)  # noqa: E731

    def barnacles(p, d, n=3, r_=0.15, sd=0):
        d = unit(A(d))
        R = basis(d)
        g = G()
        for i in range(n):
            a = 137 * i + sd * 40
            q = A(p) + R @ A((cs(a), 0, sn(a))) * r_ * 1.25 * (i > 0)
            z = r_ * (1.0, 0.7, 0.55, 0.62)[i % 4]
            g = g + lathe("barn", [(-0.05, z), (z * 0.95, z * 0.50)], n=5, R=R, at=q, cap=(False, False), box=0) + lathe("barn2", [(z * 0.62, z * 0.62), (z * 0.70, z * 0.60)], n=5, R=R, at=q, cap=(False, True), box=0)
        return g
    cuirass(m, "bronze", "brass", 1.12, 3, "bronze2")
    one = plate("bronze", [(0.0, -0.60), (0.48, -0.44), (0.86, -0.04), (0.83, 0.28), (0.56, 0.40), (0.0, 0.26)], (0.015, h + 1.42, m.F["pecz"]), (cs(26), 0, sn(26)), (0, 1, 0.10), 0.06, 0.04, edge="brass", edge_w=0.08, crown=0.12, box=0.4)
    T(both(one), until=2)
    q = A((0, h + 1.36, m.F["pecz"] - 0.12))
    T(ring("brass", q, 0.26, 0.055, n=12, axis=(0, 0, 1), box=0) + blob("glow", q + A((0, 0, 0.02)), (0.20, 0.20, 0.10), seg=(4, 8), box=0) + both(limb("brass", [q + A((0.18, 0.18, -0.02)), q + A((-0.18, -0.18, -0.02))], 0.03, n=4, box=0)), until=2)
    # skirts, sail and kelp
    for i, a in enumerate(range(20, 341, 40)):
        p, u = A((sn(a) * 0.72, h + 0.06, -cs(a) * 0.58)), A((cs(a), 0, sn(a)))
        T(cloth("cloth" if i % 2 else "cloth2", [p - u * 0.34, p, p + u * 0.34], 2.15, 0.16, 0.34, out=(sn(a), 0, -cs(a)), rows=3, trim=None, seed=i + 5, box=0.5))
    T(fan_(("bronze", "bronze2"), 8, h + 0.16, 0.80, 0.66, 1.05, 0.62, 0.34, a0=22, a1=338, edge="brass", edge_w=0.07, point=0.16, crown=0.07))
    T(join([tuft("kelp" if i % 2 else "kelp2", A((sn(a) * 0.80, h + 0.12, -cs(a) * 0.66)), (sn(a) * 0.28, -1, -cs(a) * 0.28), 1.55 + 0.3 * (i % 3), 0.22, 0.0, thick=0.3) for i, a in enumerate(range(8, 368, 45))]))
    T(limb("iron", [(0, h + 0.26, 0), (0, h + 0.06, 0)], [(0.78, 0.63), (0.80, 0.65)], n=10, cap=(0.1, 0.1), box=0.2) + ring("brass", (0, h + 0.14, -0.70), 0.24, 0.06, n=8, axis=(0, 0, 1), box=0))
    tabard(m, "cloth", "brass", 0.38, 2.2, rag=0.30, y=h + 0.02, z=-0.72, seed=3)
    # chain across him, and a length of it left hanging
    T(chain_("chain", [(-1.02, h + 1.72, -0.42), (-0.50, h + 1.30, -0.98), (0.15, h + 0.82, -0.84), (0.70, h + 0.30, -0.50)], 15, 1.25) + chain_("chain", [(1.02, h + 1.72, 0.40), (0.45, h + 1.30, 0.80), (-0.25, h + 0.82, 0.70), (-0.74, h + 0.30, 0.42)], 13, 1.25))
    p = A((0.70, h + 0.06, -0.40))
    m.joint("Sway2", "Torso", p)
    m.add("Sway2", chain_("chain", [p, p - A((0, 1.35, 0))], 7, 1.2) + gem("iron", p - A((0, 1.55, 0)), 0.16, 0.42, n=5, box=0.1), gear=True)
    # shoulders: great shells
    def shell_p():
        g = G()
        for j, (y, k_) in enumerate(((-0.24, 0.90), (0.10, 1.08))):
            o = sh + A((0.10, y, 0))
            for i in range(5):
                a0, a1 = -72 + 29 * i, -72 + 29 * (i + 1)
                V = []
                for a, w in ((a0, 0.96), ((a0 + a1) / 2, 1.06), (a1, 0.96)):
                    V += [o + A((cs(a) * 0.82 * w, -0.36, sn(a) * 0.86 * w)) * k_, o + A((cs(a) * 0.56 * w, 0.20, sn(a) * 0.60 * w)) * k_, o + A((cs(a) * 0.66 * w, -0.40, sn(a) * 0.70 * w)) * k_]
                V += [o + A((0.0, 0.44, 0.0)) * k_, o + A((0.0, 0.20, 0.0)) * k_]
                g = g + hull("bronze" if (i + j) % 2 else "bronze2", V, box=0.4)
            g = g + limb("brass", [o + A((cs(a) * 0.86 * k_, -0.38 * k_, sn(a) * 0.90 * k_)) for a in range(-74, 75, 21)], 0.05, n=4, box=0)
        return g + barnacles(sh + A((0.46, 0.46, -0.20)), (0.6, 1, -0.3), 4, 0.17) + barnacles(sh + A((0.72, 0.10, 0.34)), (1, 0.5, 0.5), 3, 0.14, 2)
    m.add("ArmR", shell_p(), gear=True)
    m.add("ArmL", shell_p().mirror(), gear=True, until=2)
    gorget_(m, "bronze", "brass", 0.48, 0.40, 1.45)
    gauntlet(m, "bronze", "brass", 0.48)
    greaves_(m, "bronze", "brass", 0.30, foot=1.12)
    m.add("ShinR", barnacles(m.F["knee"] + A((0.24, -0.55, -0.20)), (1, 0.1, -0.7), 4, 0.13), gear=True)
    m.add("LegL", barnacles(A((-0.82, h - 0.75, -0.15)), (-1, 0.1, -0.4), 4, 0.15, 3), gear=True)
    m.add("ForeL", barnacles(lerp(m.F["el"], m.F["wr"], 0.4) * A((-1, 1, 1)) + A((-0.30, 0, -0.10)), (-1, 0.3, -0.4), 3, 0.13, 1), gear=True)
    T(barnacles((-0.52, h + 0.92, -0.62), (-0.5, 0, -1), 4, 0.13, 2) + barnacles((0.55, h + 1.72, 0.52), (0.3, 0.5, 1), 4, 0.16, 1))
    cloak(m, "cloth", "kelp", 1.34, y=h + 1.78, z=0.64, rag=0.40, flare=0.22, n=9, rows=4, trim_h=0.20, seed=8)
    m.add("Cape", join([tuft("kelp2" if i % 2 else "kelp", A((-1.1 + 0.37 * i, h + 1.70, 0.68 - 0.10 * abs(i - 3))), (0.05 * (i - 3), -1, 0.22), 2.2 + 0.4 * (i % 3), 0.30, 0.0, thick=0.25) for i in range(7)]), gear=True)
    # the head: a barred helm, a beard of weed, and the crown, come up crooked
    visor(m, "bronze", "brass", "glow", style="eyes")
    r = m.F["headr"]
    m.add("Head", join([limb("iron", [c + A((x, -0.10, -0.60 + 0.20 * abs(x))), c + A((x * 0.8, -0.46, -0.50 + 0.12 * abs(x)))], 0.03, n=4, box=0) for x in (-0.24, -0.12, 0, 0.12, 0.24)]) + join([tuft("kelp" if i % 2 else "kelp2", c + A((-0.30 + 0.10 * i, -0.42, -0.42 + 0.10 * abs(i - 3) / 3)), (0.06 * (i - 3), -1, -0.18), 0.95 + 0.30 * (1 - abs(i - 3) / 3) + 0.12 * (i % 2), 0.20, 0.0, thick=0.4) for i in range(7)]), gear=True)
    R = euler(z=-9, x=4)
    g = lathe("bronze", [(0.0, 0.54), (0.08, 0.60), (0.30, 0.60), (0.36, 0.55)], n=11, cap=(False, False), box=0.6) + ring("brass", (0, 0.18, 0), 0.615, 0.04, n=12, box=0)
    for i, L in enumerate((1.55, 1.05, 1.35, 0.55, 1.20, 1.45, 0.45, 1.25, 1.0)):
        a = 40 * i
        p = A((sn(a) * 0.57, 0.34, -cs(a) * 0.57))
        broken = L < 0.6
        g = g + plate("bronze" if i % 2 else "bronze2", [(-0.17, 0), (0.17, 0), (0.12, L * 0.40), (0.17, L * 0.60), (0.02 if not broken else 0.14, L), (-0.17, L * (0.60 if not broken else 0.75)), (-0.12, L * 0.40)], p, (cs(a), 0, sn(a)), unit(A((sn(a) * 0.20, 1, -cs(a) * 0.20))), 0.05, 0.03, edge="brass" if not broken else None, edge_w=0.045, box=0.3)
    g = g + join([limb("coral", [(sn(a) * 0.60, 0.22, -cs(a) * 0.60), (sn(a) * 0.76, 0.55, -cs(a) * 0.76), (sn(a + 14) * 0.86, 0.92, -cs(a + 14) * 0.86)], [0.075, 0.055, 0.025], n=5, box=0.1) + limb("coral", [(sn(a) * 0.74, 0.52, -cs(a) * 0.74), (sn(a - 16) * 0.92, 0.74, -cs(a - 16) * 0.92)], [0.05, 0.02], n=4, box=0) for a in (62, 205, 300)]) + barnacles((sn(-30) * 0.60, 0.20, -cs(-30) * 0.60), (sn(-30), 0.1, -cs(-30)), 3, 0.11) + join([tuft("kelp", (sn(a) * 0.60, 0.10, -cs(a) * 0.60), (sn(a) * 0.25, -1, -cs(a) * 0.25), L, 0.17, 0.0, thick=0.3) for a, L in ((112, 1.1), (150, 1.5), (210, 1.4), (250, 1.0))])
    m.add("Head", g.turn(R).move(c + A((0.02, 0.32, 0.0))), gear=True)
    # the anchor that took him down, on a pole
    A_ = list(range(-84, 85, 14))
    P_ = [A((0, 2.75 + 1.45 * (1 - cs(a)), sn(a) * 1.62)) for a in A_]
    H = limb("iron", [(0, -2.9, 0), (0, 5.0, 0)], [0.09, 0.13], n=7, box=1.1) + block("brass", (0, 4.45, 0), (0.22, 0.22, 1.75), 0.05, box=0.3) + both_z(lambda s: blob("brass", (0, 4.45, 0.90 * s), 0.17, seg=(4, 6), box=0.1)) + ring("brass", (0, 5.32, 0), 0.34, 0.08, n=10, axis=(1, 0, 0), box=0.2) + spike("brass", (0, -2.8, 0), (0, -3.5, 0), 0.13, n=5, box=0.2) + join([ring("chain", (0, y, 0), 0.14, 0.05, n=7, w=0.12, box=0) for y in (-0.55, 0.0, 0.55)])
    blade = limb("iron", P_, [(0.10, 0.13 + 0.14 * cs(a)) for a in A_], n=6, box=1.0) + limb("edge", [q - A((0, 0.25 * cs(a) + 0.03, -0.22 * sn(a))) for q, a in zip(P_, A_)], [(0.035, 0.08)] * len(P_), n=4, sq=0, box=0) + lathe("brass", [(-0.30, 0.20), (0.0, 0.24), (0.30, 0.20)], n=7, at=(0, 2.80, 0), box=0.1)
    fl = both_z(lambda s: plate("bronze", [(-0.52, -0.22), (0, 0.95), (0.52, -0.22), (0, -0.02)], P_[-1] * A((1, 1, s)) + A((0, 0.05, 0)), (0, 0, s), UP, 0.09, 0.05, edge="edge", edge_w=0.09, box=0.5))
    tilt, out, roll = 14, 14, 40
    m.add("ForeR", swing(H + blade + fl + barnacles((0.12, 3.7, 0.0), (1, 0, 0.2), 4, 0.13), tilt, out, roll).move(m.F["grip"]), gear=True)

    # ── form 2: the sea holds him together
    T(blob("water", (0, h + 1.22, -0.10), (0.98, 0.98, 0.80), seg=(6, 10), box=0.3) + blob("white", (0, h + 1.34, -0.42), (0.26, 0.34, 0.24), seg=(5, 8), box=0.1), phase=2)
    far = one.move(A((0.42, 0.14, -0.42)))
    T(both(far) + chain_("chain", [(-1.35, h + 1.45, -0.62), (-0.4, h + 1.62, -1.32), (0.4, h + 1.20, -1.34), (1.35, h + 1.35, -0.62)], 13, 1.4) + chain_("chain", [(-1.10, h + 0.80, -0.52), (0, h + 0.72, -1.12), (1.10, h + 0.90, -0.52)], 11, 1.4), phase=2)
    L_ = lambda q: A(q) * A((-1, 1, 1))  # noqa: E731
    m.add("ArmL", blob("water", L_(sh + A((0.16, 0.02, 0))), (0.66, 0.56, 0.62), seg=(5, 8), box=0.3) + join([limb("water2", [L_(sh + A((0.30, 0.20, sn(a) * 0.3))), L_(sh + A((0.80, 0.75, sn(a) * 0.7))), L_(sh + A((1.35, 0.60, sn(a) * 1.0))), L_(sh + A((1.60, 0.10, sn(a) * 1.0)))], [0.17, 0.13, 0.08, 0.02], n=5, box=0.1) for a in (-60, 0, 60)]), gear=True, phase=2)
    m.add("Head", join([limb("water2" if i % 2 else "water", [c + A((sn(a) * 0.45, 0.60, -cs(a) * 0.45)), c + A((sn(a) * 0.60, 1.50, -cs(a) * 0.60)), c + A((sn(a) * 1.15, 1.95 + 0.25 * (i % 2), -cs(a) * 1.15)), c + A((sn(a) * 1.45, 1.40, -cs(a) * 1.45))], [0.16, 0.14, 0.10, 0.02], n=5, box=0.1) for i, a in enumerate(range(0, 360, 60))]), gear=True, phase=2)
    q = A((0, h - 0.6, 0.0))
    m.joint("Whirl1", "Torso", q)
    for w in range(3):
        a0 = 120 * w
        P2 = [q + A((sn(a0 + a) * (1.75 + 0.006 * a), -0.50 + 0.009 * a + 0.22 * sn(a * 3), -cs(a0 + a) * (1.75 + 0.006 * a))) for a in range(0, 151, 15)]
        n2 = len(P2)
        m.add("Whirl1", limb("water" if w % 2 else "water2", P2, [(0.05 + 0.10 * math.sin(math.pi * i / (n2 - 1)), 0.05 + 0.34 * math.sin(math.pi * i / (n2 - 1))) for i in range(n2)], n=5, box=0.1) + join([gem("white", P2[i] + A((0, 0.55 + 0.2 * (i % 2), 0)), 0.09, 0.26, n=4, box=0) for i in (3, 7)]), gear=True, phase=2)
    S2 = both_z(lambda s: join([plate("water2" if i % 2 else "water", [(0, -0.12), (0.9 - 0.18 * i, -0.30), (1.7 - 0.35 * i, 0.10), (0.8 - 0.15 * i, 0.22)], (0, 2.75 + 0.62 * i, s * (0.75 + 0.45 * i)), (0, -0.35 + 0.45 * i, s), (0, 1, 0.4 * s), 0.05, 0.03, box=0.2) for i in range(3)])) + limb("white", [(0, 3.0, 0), (0, 5.2, 0), (0, 7.0, 0)], [0.05, 0.19, 0.02], n=5, box=0.2) + chain_("chain", [(0, 2.4, 0.5), (0, 1.5, 1.15), (0, 0.4, 0.9), (0, -0.8, 0.2)], 9, 1.3)
    m.add("ForeR", swing(S2, tilt, out, roll).move(m.F["grip"]), gear=True, phase=2)
    cracks(m, "Torso", "glow", 4, 0.9, 0.07, BACK, 3)
    return m
