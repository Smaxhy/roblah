"""spiders"""
import math
from mk_core import *  # noqa: F401,F403
from mk_core import A, G
import mk_bodies as B
from mk_kinds import design, new


def spider_body(m, ab=(1.12, 1.0, 1.42), abz=1.35, aby=1.95, head=(0.74, 0.52, 0.98), y=1.38, legs=1.0, r=0.115, hair="hair", eyes_=8, fang=1.0, mark="hourglass", knee=1.0, legslot="skin", spread=1.0, band_=None):
    """Body (head and chest), Abdomen, LegR1..R4 front to back, MandR/L"""
    F = m.F
    c = A((0, y, -0.35))
    m.joint("Body", None, c)
    m.add("Body", blob("skin", c, head, seg=(6, 10), k=2.4))
    m.add("Body", blob("skin", c + A((0, 0.16, -0.55)), (head[0] * 0.70, head[1] * 0.86, head[2] * 0.52), seg=(5, 9), k=2.6, tone=1.05))
    f = c + A((0, 0.24, -0.55 - head[2] * 0.47))
    # the eyes: two great ones, then the rest in a row over them
    big = eye(f + A((0.17, 0.02, 0.0)), 0.30, 0.28, 12, d=(0.25, 0.1, -1))
    m.add("Body", big + big.mirror())
    for i, (x, yy, z, q) in enumerate(((0.40, 0.10, 0.10, 0.17), (0.22, 0.27, 0.08, 0.16), (0.44, 0.30, 0.26, 0.13))[: max(0, eyes_ // 2 - 1)]):
        e = eye(f + A((x, yy, z)), q, q, 0, d=(0.5, 0.4, -1))
        m.add("Body", e + e.mirror())
    if hair:
        for i in range(7):
            a = math.radians(-60 + 20 * i)
            m.add("Body", tuft(hair, c + A((math.sin(a) * 0.62, 0.38 + 0.1 * math.cos(a), 0.10)), (math.sin(a), 0.9, 0.7), 0.42, 0.16, 0.0))
    # the abdomen, on a waist
    w = c + A((0, 0.10, head[2] * 0.85))
    m.joint("Abdomen", "Body", w)
    ac = A((0, aby, abz))
    m.add("Abdomen", limb("skin", [w - A((0, 0, 0.1)), lerp(w, ac, 0.4)], [0.22, 0.34], n=7, box=0))
    m.add("Abdomen", blob("skin", ac, ab, seg=(7, 12), k=2.25, R=euler(x=14)))
    F.update(ab=ac, abr=ab, body=c, front=f, y=y)
    back = lambda u, v: ac + rotm("x", 14) @ A((ab[0] * math.sin(v) * math.cos(u), ab[1] * math.cos(v), ab[2] * math.sin(v) * math.sin(u)))  # noqa: E731
    F["onab"] = back
    if mark == "hourglass":
        X14 = rotm("x", 14)
        for s in (1, -1):  # (two red leaves laid over the top, and one low on each side)
            for u, z0, z1, w in ((0.0, 0.06, 0.62, 0.34),):
                P = []
                for q in range(4):
                    zz = s * (z0 + (z1 - z0) * q / 3)
                    P.append(ac + X14 @ A((0, ab[1] * math.sqrt(max(0.02, 1 - zz * zz)) * 1.0, ab[2] * zz)))
                m.add("Abdomen", limb("accent", P, [(0.07, 0.05), (w * 0.8, 0.07), (w, 0.07), (0.05, 0.04)], n=6, sq=0, cap=(0, 0), box=0))
            for zz in (-0.35, 0.05, 0.42):
                y_ = 0.42
                x_ = math.sqrt(max(0.02, 1 - zz * zz - y_ * y_))
                p = ac + X14 @ A((s * ab[0] * x_, ab[1] * y_, ab[2] * zz))
                m.add("Abdomen", blob("accent", p, (0.09, 0.20, 0.13), seg=(4, 6), box=0, R=euler(z=s * 40)))
    elif mark == "stripes":
        for i in range(4):
            u = -0.62 + 0.40 * i
            rx = ab[0] * math.sqrt(max(0.05, 1 - u * u)) * 1.02
            m.add("Abdomen", ring("accent", ac + rotm("x", 14) @ A((0, 0, ab[2] * u)), rx, 0.06, n=12, axis=rotm("x", 14) @ A((0, 0, 1)), w=0.10, arc=(180, 360) if True else (0, 360)))
    if hair:
        for i in range(14):
            u = i * 2.4
            v = 0.35 + 0.09 * i
            p = back(u, v)
            n = unit(p - ac)
            m.add("Abdomen", tuft(hair, p - n * 0.05, n + A((0, 0.1, 0.8)), 0.42, 0.17, 0.05))
    sp = ac + rotm("x", 14) @ A((0, -ab[1] * 0.25, ab[2] * 0.95))
    for x in (-0.13, 0, 0.13):
        m.add("Abdomen", spike("skin", sp + A((x, 0, -0.1)), sp + A((x * 1.6, -0.05, 0.34)), 0.11, n=5, tone=0.8, box=0))
    # fangs
    j = c + A((0.24, 0.02, -0.55 - head[2] * 0.40))
    m.jpair("Mand", "Body", j)
    g = blob("skin", j + A((0, -0.14, -0.12)), (0.20, 0.30, 0.22), seg=(5, 7), k=2.4, tone=1.08)
    g = g + horn("claw", [j + A((0.02, -0.34, -0.18)), j + A((0.04, -0.62 * fang, -0.36)), j + A((-0.10, -0.92 * fang, -0.22))], 0.11, n=5, mid=1)
    m.pair("Mand", g)
    # legs: up over the body to high knees, down to points
    P = [(-0.95, 2.05, -2.25, 1.0), (-0.40, 2.60, -0.95, 1.0), (0.12, 2.65, 0.55, 1.0), (0.55, 2.35, 2.35, 1.05)]
    for i, (z, x, fz, q) in enumerate(P):
        at = A((head[0] * 0.80, y - 0.04, c[2] + z * 0.42 + 0.05))
        kn = A((at[0] + (x - at[0]) * 0.46 * spread, y + 1.28 * knee * q, at[2] + (fz - at[2]) * 0.48))
        ft = A((x * legs * spread, 0, fz * legs))
        B.bug_leg(m, "Leg*%d" % (i + 1), "Body", at, None, kn, ft, r=r, slot=legslot, tip="claw", hair=hair, joint2=band_ or "skin2")
    return m


@design("spider")
def spider(k):
    m = new(k, skin=(52, 46, 56), skin2=(92, 60, 58), hair=(86, 74, 78), claw=(34, 28, 32), accent=(190, 40, 38))
    return spider_body(m)
