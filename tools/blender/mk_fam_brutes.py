"""ogres, trolls, giants (stompers: the biggest folk)"""
from mk_core import *  # noqa: F401,F403
from mk_core import A, G
import mk_bodies as B
import mk_gear as X
import mk_heads as H
from mk_fam_folk1 import bracers, greaves, hold, off, rags, strap  # noqa: F401
from mk_kinds import design, new


def ogre_body(m, **o):
    a = dict(build="hulking", hunch=17, claws="claw", feet="bare", gut=0.55, belly="skin2", waist=1.02, head=0.80, headz=0.08, leg=1.95, legw=1.12, armw=1.02, arm=2.62, armout=0.24)
    a.update(o)
    return B.biped(m, a.pop("build"), **a)


@design("ogre")
def ogre(k):
    m = new(k, cloth=(108, 78, 52), hair=(52, 40, 34))
    ogre_body(m)
    F = m.F
    H.brute(m, ears=0.45, tusks=1.2, jawk=1.12, brow=1.1, eyek=1.15)
    rags(m, L=1.15, w=0.7, rag=0.4)
    # a hide over one shoulder, held by a chain of skulls
    sh = F["sh"]
    for i in range(7):
        a = i / 6
        p = lerp(F["spine"](0.98) + A((0.35, 0.10, 0)), sh + A((0.30, 0.10, 0)), a)
        for s in (-1, 1):
            m.add("Torso", tuft("hair", p + A((0, 0.10, 0.06 * s)), (0.35 + 0.5 * a, -0.45, s * (0.9 - 0.3 * a)), 1.0, 0.44, 0.25, tone=1.0 - 0.1 * (i % 2)), gear=True)
    strap(m, side=1, w=0.15, t=0.05, fr=0.74)
    m.add("Torso", X.skull("bone", F["chest"] + A((0.10, -0.42, -F["td"] * 0.72)), 0.27), gear=True)
    bracers(m, "leather", "metal")
    # warts, a scar, a mohawk of bristle
    for i, (x, y) in enumerate(((0.7, -0.5), (-0.62, -0.35), (-0.95, 0.2), (0.35, -0.9))):
        m.add("Torso", blob("skin", F["chest"] + A((x, y, -F["td"] * (0.60 - 0.12 * abs(x)))), 0.11 + 0.02 * (i % 2), seg=(3, 6), box=0, tone=0.86))
    h, r = F["headc"], F["headr"]
    for i in range(6):
        m.add("Head", tuft("hair", h + A((0, r * (0.86 - 0.05 * i * i * 0.3), -0.25 + 0.17 * i)), (0, 1, 0.25 + 0.22 * i), 0.55, 0.26, 0.05, up=(1, 0, 0)))
    # a tree for a club
    g = X.club(2.9, 0.50, n=8, seed=3)
    hold(m, g, tilt=50)
    return m
