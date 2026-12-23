"""golems and walking stone"""
import math
import random
from mk_core import *  # noqa: F401,F403
from mk_core import A, G
import mk_gear as X
from mk_kinds import design, new


def golem_body(m, stone="stone", crack="glow", leg=1.85, legw=0.62, tw=1.55, th=2.6, td=0.98, arm=3.0, fist=0.78, sh=2.02, head=0.52, seed=1, jag=0.10, k=3.4, joints=None, forearm=0.60, eyes_="slit", core=True, hx=0.80, hy=0.0):
    """boulders held together by what glows in the seams. Torso, LegR/L, ArmR/L, Head"""
    F = m.F
    j2 = joints or crack
    hip = A((0, leg + 0.35, 0))
    m.joint("Torso", None, hip)
    ch = hip + A((0, th * 0.62, 0.02))
    # belly, then a great chest over it, and a yoke of rock
    m.add("Torso", rock(stone, hip + A((0, th * 0.12, 0.02)), (tw * 0.62, th * 0.20, td * 0.72), seed + 1, k, jag, seg=(5, 8), tone=0.88))
    m.add("Torso", blob(j2, hip + A((0, th * 0.30, 0.02)), (tw * 0.55, th * 0.08, td * 0.62), seg=(4, 8), k=3, box=0))
    m.add("Torso", rock(stone, ch, (tw, th * 0.34, td), seed + 2, k, jag, seg=(6, 10)))
    for s in (1, -1):
        m.add("Torso", rock(stone, ch + A((s * tw * 0.52, th * 0.22, 0.10)), (tw * 0.50, th * 0.20, td * 0.86), seed + 3 + s, k, jag, seg=(5, 8), tone=1.05, box=0.5))
        m.add("Torso", rock(stone, ch + A((s * tw * 0.42, -0.02, -td * 0.80)), (tw * 0.40, th * 0.19, td * 0.30), seed + 6 + s, 4, jag * 0.7, seg=(4, 7), tone=1.06, box=0.4))
    if core:
        c = ch + A((0, -th * 0.01, -td * 0.98))
        m.add("Torso", X.mark_ and gem(crack, c, 0.46, 0.70, 0.40, n=6, low=0.5))
        for a in (35, 145, 215, 325):
            d = A((math.cos(math.radians(a)), math.sin(math.radians(a)), 0.12))
            m.add("Torso", limb(crack, [c + d * 0.28, c + d * 0.62 + A((0.08, 0.03, 0)), c + d * 1.02], [0.065, 0.05, 0.02], n=4, box=0))
    # the head, sunk between the shoulders
    hd = ch + A((0, th * 0.36, -td * 0.42))
    m.joint("Head", "Torso", hd - A((0, 0.12, 0)))
    r = head
    hc = hd + A((0, r * 0.75, -0.12))
    g = rock(stone, hc, (r * 1.12, r * 0.95, r * 1.05), seed + 9, 3.6, jag * 0.8, seg=(5, 8))
    g = g + block(stone, hc + A((0, r * 0.34, -r * 0.90)), (r * 2.0, r * 0.42, r * 0.62), 0.1, euler(x=10), tone=1.08, box=0.2)
    g = g + block(stone, hc + A((0, -r * 0.62, -r * 0.62)), (r * 1.7, r * 0.62, r * 0.95), 0.12, euler(x=-6), tone=0.94, box=0.3)
    if eyes_ == "slit":
        g = g + block("dark", hc + A((0, -r * 0.04, -r * 0.92)), (r * 1.62, r * 0.40, r * 0.22), 0.03, box=0)
        g = g + eyes(hc + A((r * 0.40, -r * 0.03, -r * 1.02)), r * 0.62, r * 0.34, 10, socket=None)
    elif eyes_ == "one":
        g = g + eye(hc + A((0, -r * 0.02, -r * 0.95)), r * 0.95, r * 0.55, 0)
    m.add("Head", g)
    F.update(hip=hip, chest=ch, headc=hc, headr=r, crown=hc + A((0, r * 0.9, 0)), td=td, tw=tw, th=th, sh=A((sh, ch[1] + th * 0.12, 0)))
    # arms: a shoulder boulder, a glowing seam, a forearm wider than it, a fist
    s0 = A((sh, ch[1] + th * 0.14, 0))
    m.jpair("Arm", "Torso", s0 - A((0.15, 0, 0)))
    e = s0 + A((0.20, -arm * 0.36, 0.02))
    w = s0 + A((0.16, -arm * 0.72, -0.14))
    g = rock(stone, s0 + A((0.04, 0.02, 0)), (0.66, 0.62, 0.68), seed + 12, k, jag, seg=(5, 8), tone=1.04)
    g = g + limb(j2, [s0 + A((0.10, -0.4, 0)), e], [0.26, 0.24], n=6, box=0)
    g = g + rock(stone, lerp(s0, e, 0.62), (0.40, 0.42, 0.42), seed + 13, k, jag, seg=(4, 7), box=0.4, tone=0.94)
    g = g + limb(stone, [e + A((0, 0.12, 0)), lerp(e, w, 0.45), w], [(forearm * 0.72, forearm * 0.76), (forearm, forearm * 1.04), (forearm * 0.82, forearm * 0.86)], n=7, sq=0.4, cap=(0.2, 0.1))
    fc = w + A((0, -fist * 0.62, -0.06))
    g = g + rock(stone, fc, (fist * 0.74, fist * 0.72, fist * 0.82), seed + 15, 4.2, jag * 0.8, seg=(5, 8), tone=0.96)
    for i in range(3):
        g = g + block(stone, fc + A((-fist * 0.10, -fist * 0.58, (i - 1) * fist * 0.50)), (fist * 1.0, fist * 0.46, fist * 0.42), 0.09, tone=1.02 - 0.05 * (i % 2), box=0)
    g = g + block(stone, fc + A((-fist * 0.62, -fist * 0.10, -fist * 0.50)), (fist * 0.42, fist * 0.78, fist * 0.42), 0.09, euler(z=-16), box=0)
    m.pair("Arm", g)
    F.update(hand=fc, el=e, wr=w, grip=fc + A((0, -fist * 0.3, 0)), fist=fist, armw=forearm * 1.4)
    # legs: a thigh stone, the seam, a shin like a pillar on a flat foot
    hp = A((hx, leg, 0))
    m.jpair("Leg", None, hp)
    g = rock(stone, hp + A((0, -0.22, 0)), (legw * 0.90, 0.46, legw * 0.95), seed + 17, k, jag, seg=(4, 8), box=0.7)
    g = g + limb(j2, [hp + A((0.02, -0.5, 0)), A((hx + 0.04, leg * 0.42, 0))], [0.28, 0.26], n=6, box=0)
    g = g + limb(stone, [A((hx + 0.03, leg * 0.60, 0.02)), A((hx + 0.05, leg * 0.30, 0.0)), A((hx + 0.06, 0.22, 0.0))], [(legw * 0.78, legw * 0.80), (legw * 0.92, legw * 0.96), (legw, legw * 1.05)], n=7, sq=0.4, cap=(0.25, 0))
    g = g + block(stone, (hx + 0.06, 0.18, -0.14), (legw * 2.1, 0.36, legw * 2.5), 0.12, top=0.86, tone=0.92, box=0.4)
    m.pair("Leg", g)
    return m


@design("stone_golem")
def stone_golem(k):
    m = new(k, stone=(134, 130, 122), moss=(98, 122, 62), glow=(255, 176, 70), eye=(255, 190, 80))
    golem_body(m)
    F = m.F
    rng = random.Random(3)
    ch, tw, td = F["chest"], F["tw"], F["td"]
    # moss over the shoulders and brow, in slabs that hang; a cairn of slabs on its back
    for x, y, z, r in ((0.95, 0.96, 0.05, 0.62), (-0.70, 1.02, 0.15, 0.70), (0.15, 0.80, 0.45, 0.50)):
        m.add("Torso", blob("moss", ch + A((x, y - 0.12, z)), (r, 0.20, r * 0.9), seg=(4, 8), k=2.6, jag=0.12, seed=int(x * 10) + 20, box=0), gear=True)
        for i in range(4):
            a = i * 1.7 + x
            m.add("Torso", spike("moss", ch + A((x + math.cos(a) * r * 0.8, y - 0.15, z + math.sin(a) * r * 0.8)), ch + A((x + math.cos(a) * r * 1.0, y - 0.55 - 0.15 * (i % 2), z + math.sin(a) * r * 1.0)), 0.13, n=4, box=0), gear=True)
    for i, (x, y, z, sx, sy, tilt) in enumerate(((-0.55, 1.25, 0.45, 0.55, 1.25, 12), (0.55, 1.10, 0.55, 0.46, 0.95, -14), (0.0, 1.0, 0.75, 0.50, 1.05, 3))):
        m.add("Torso", block("stone", ch + A((x, y, z)), (sx, sy, 0.34), 0.10, euler(x=22, z=tilt), top=0.62, tone=0.92 + 0.05 * i, box=0.4), gear=True)
        m.add("Torso", block("glow", ch + A((x, y + 0.08, z - 0.16)), (0.07, sy * 0.42, 0.06), 0.01, euler(x=22, z=tilt), box=0), gear=True)
    m.add("Head", blob("moss", F["headc"] + A((0.12, F["headr"] * 0.82, 0.05)), (0.48, 0.16, 0.44), seg=(4, 7), jag=0.12, seed=5, box=0), gear=True)
    sh = F["sh"]
    g = block("glow", F["el"] + A((0.06, -0.55, -0.58)), (0.09, 0.62, 0.08), 0.01, euler(z=10), box=0) + block("glow", F["el"] + A((0.26, -0.62, -0.55)), (0.09, 0.38, 0.08), 0.01, euler(z=-14), box=0)
    m.pair("Arm", g, gear=True)
    return m
