"""wolves (and what is built on a wolf: hounds, lynxes and bears have files of their own)"""
from mk_core import *  # noqa: F401,F403
from mk_core import A, G
import mk_bodies as B
import mk_heads as H
from mk_kinds import design, new


def wolf(m, ruff_=1.0, back="tufts", tail_="bush", head=None, fur="hair", hs=0.62, **o):
    """a lean chest-heavy runner: mane, brush of a tail"""
    a = dict(L=2.75, W_=1.10, H=1.30, leg=1.62, legw=0.37, chest=1.12, hips=0.80, waist=0.62, neck=(0.62, 0.62), nr=0.42, hump=0.10, hock=0.26, claws="claw")
    a.update(o)
    B.quad(m, **a)
    F = m.F
    h = dict(r=hs, muzzle=1.05, ears="wolf", cheek=fur, eslant=24)
    h.update(head or {})
    H.beast(m, **h)
    n0, n1 = F["n0"], F["head"]
    if ruff_:
        d = unit(n0 - n1 + A((0, -0.25, 0.25)))
        c = lerp(n0, n1, 0.62)
        m.add("Body", ruff(fur, c, 0.46, 0.50, d, 11, 0.85 * ruff_, 0.44, 0.34, axis=n1 - n0, rows=2, droop=0.12, seed=4))
        m.add("Body", ruff(fur, lerp(n0, n1, 0.05) + A((0, -0.1, 0)), 0.52, 0.60, A((0, -0.15, 1)), 9, 0.95 * ruff_, 0.50, 0.30, axis=(0, 0.3, -1), droop=0.1, seed=9, a0=-30, a1=210))
        # (the chest's shag)
        for i in range(3):
            m.add("Body", tuft(fur, (0.22 * (i - 1), F["y"] - 0.20, F["zf"] - 0.50 + 0.1 * abs(i - 1)), (0.12 * (i - 1), -1, 0.15), 0.62 * ruff_, 0.34, 0.0))
    if back == "tufts":
        for i in range(6):
            z = F["zf"] + 0.35 + i * 0.30
            m.add("Body", tuft(fur, (0, F["top"](z) - 0.10, z), (0, 0.50, 1), 0.58 - 0.03 * i, 0.34, 0.1))
    if tail_ == "bush":
        t = F["tail"]
        m.joint("Tail", "Body", t)
        p = t + A((0, 0.10, 0.75))
        m.add("Tail", limb(fur, [t - A((0, 0, 0.12)), lerp(t, p, 0.6), p], [0.15, 0.24, 0.28], n=7, sq=0.05))
        m.joint("Tail2", "Tail", p)
        q = p + A((0, 0.05, 0.95))
        m.add("Tail2", limb(fur, [p, lerp(p, q, 0.45) + A((0, 0.05, 0)), q], [0.27, 0.27, 0.05], n=7, sq=0.05, cap=(0.3, 0)))
        for i in range(5):
            m.add("Tail2", tuft(fur, lerp(p, q, 0.1 + 0.12 * i) + A((0, -0.12 + 0.22 * (i % 2), 0)), ((i - 2) * 0.14, -0.35 + 0.6 * (i % 2), 1), 0.6, 0.30, 0.05))
    return m


@design("grey_wolf")
def grey_wolf(k):
    m = new(k, hair=(92, 92, 102), skin2=(196, 190, 186), claw=(70, 66, 70))
    return wolf(m)
