"""goblins, hobgoblins (mk_kinds: the greenskins)"""
from mk_core import *  # noqa: F401,F403
from mk_core import A, G
import mk_bodies as B
import mk_gear as X
import mk_heads as H
from mk_kinds import design, new


def hold(m, g, tilt=52, side="R", out=0, roll=0, at=None):
    """a weapon in the fist, its head up and ahead"""
    p = m.F["grip"] if at is None else A(at)
    R = rotm("x", -tilt) @ rotm("z", -out) @ rotm("y", roll)
    q = g.turn(R).move(p)
    if side == "L":
        q = g.turn(R).move(p).mirror()
    m.F.setdefault("held", []).append((side, q))
    m.add(m.F.get("handJ", "Arm") + side, q, gear=True)


def off(m, g, at=(0.3, 0.25, -0.12), turn=(0, 0, 0), **o):
    """something strapped to the left forearm (g's face toward -Z), given for a right arm and mirrored"""
    F = m.F
    p = lerp(F["el"], F["wr"], 0.6) + A((F["armw"] * at[0], at[1], at[2] - F["armw"] * 0.4))
    q = g.turn(euler(*turn)).move(p).mirror()
    F.setdefault("held", []).append(("L", q))
    m.add(F.get("armJ", "Arm") + "L", q, gear=True, **o)


def rags(m, slot="cloth", L=0.75, belt="leather", back=True, bk=True, w=0.62, rag=0.35, seed=1, trim=None):
    """a belt and a ragged loincloth"""
    F = m.F
    hy = F["hip"][1]
    tw, td = F["tw"], F["td"]
    P = F["P"]
    m.add("Torso", band(belt, (0, hy + 0.06, 0), tw * 0.40, td * 0.47, 0.22, 0.05, n=10, sq=0.3), gear=True)
    if bk:
        m.add("Torso", X.buckle((0, hy + 0.06, -td * 0.47 - 0.09), 0.9), gear=True)
    f = [(-tw * w * 0.42, hy, -td * 0.46), (-tw * w * 0.16, hy, -td * 0.50), (tw * w * 0.16, hy, -td * 0.50), (tw * w * 0.42, hy, -td * 0.46)]
    m.add("Torso", cloth(slot, f, L, 0.12, rag, seed=seed, trim=trim), gear=True)
    if back:
        m.add("Torso", cloth(slot, [(p[0], p[1], -p[2]) for p in f], L * 1.05, 0.14, rag, out=(0, 0, 1), seed=seed + 3, trim=trim), gear=True)


def strap(m, slot="leather", side=1, w=0.09, t=0.035, fr=0.53):
    """a belt across the chest, over one shoulder"""
    F = m.F
    tw, td = F["tw"], F["td"]
    c, bk = F["chest"], F["back"]
    a = F["spine"](0.98) + A((side * tw * 0.34, 0.02, 0))
    b = F["spine"](0.10) - A((side * tw * 0.36, 0, 0))
    f = [a + bk * 0.0 + A((0, 0.06, 0)), lerp(a, b, 0.30) - bk * td * fr, lerp(a, b, 0.62) - bk * td * fr, b - bk * td * 0.30]
    r = [a + A((0, 0.06, 0)), lerp(a, b, 0.30) + bk * td * 0.56, lerp(a, b, 0.62) + bk * td * 0.54, b + bk * td * 0.30]
    for P in (f, r):
        m.add(F.get("chestJ", "Torso"), limb(slot, P, (t, w), n=6, sq=0.6, cap=(0, 0), ref=F["back"], box=0), gear=True)


def greaves(m, slot="leather", trim=None):
    F = m.F
    kn, an, lw = F["knee"], F["ankle"], F["legw"]
    p = lerp(kn, an, 0.42) + A((0, 0, 0.03))
    m.pair(F.get("shinJ", "Leg"), band(slot, p, lw * 0.44, lw * 0.48, abs(kn[1] - an[1]) * 0.62, 0.05, n=8, box=0.5), gear=True)
    if trim:
        m.pair(F.get("shinJ", "Leg"), band(trim, p + A((0, abs(kn[1] - an[1]) * 0.27, 0)), lw * 0.47, lw * 0.51, 0.09, 0.05, n=8, box=0), gear=True)


def bracers(m, slot="leather", trim=None, k=0.6, spikes=None):
    F = m.F
    el, wr, aw = F["el"], F["wr"], F["armw"]
    d = wr - el
    p = lerp(el, wr, 0.52)
    L = float(np.linalg.norm(d))
    g = band(slot, (0, 0, 0), aw * 0.46, aw * 0.48, L * k, 0.05, n=8, box=0.5)
    if trim:
        g = g + band(trim, (0, L * k * 0.42, 0), aw * 0.49, aw * 0.51, 0.08, 0.05, n=8, box=0) + band(trim, (0, -L * k * 0.42, 0), aw * 0.45, aw * 0.47, 0.08, 0.05, n=8, box=0)
    if spikes:
        for i in (-1, 1):
            g = g + spike(spikes, (aw * 0.5, i * L * 0.12, 0), (aw * 1.15, i * L * 0.12 + 0.1, 0), aw * 0.14, n=4, box=0)
    m.pair(F.get("armJ", "Arm"), g.turn(basis(-d, x=(1, 0, 0))).move(p), gear=True)


def goblin_body(m, **o):
    a = dict(build="lean", hunch=24, claws="claw", feet="bare", gut=0.25, armout=0.16, armw=0.44, leg=1.42, legw=0.54, td=1.0, head=0.80, stance=0.40, fingers=3, headz=0.02, pecs=False)
    a.update(o)
    return B.biped(m, a.pop("build"), **a)


@design("goblin")
def goblin(k):
    m = new(k, cloth=(124, 78, 50))
    goblin_body(m)
    H.goblin(m, ears=1.1)
    rags(m, L=0.72)
    strap(m)
    m.add("Torso", X.pouch((-0.52, m.F["hip"][1] - 0.06, -0.24), 0.9, R=euler(y=50)), gear=True)
    bracers(m, "leather")
    # a scrap of armour on one shoulder, and a bone through its topknot
    sh = m.F["sh"]
    g = plate("metal", [(-0.34, -0.26), (0, -0.36), (0.34, -0.24), (0.30, 0.2), (0, 0.30), (-0.30, 0.2)], sh + A((-0.02, 0.24, -0.02)), (0, 0, 1), unit(A((-0.75, 0.8, 0))), 0.04, 0.05, bend=-60, crown=0.06)
    g = g + spike("bone", sh + A((0.02, 0.20, 0.0)), sh + A((0.26, 0.70, 0.02)), 0.11, n=5, box=0.1)
    m.add("ArmL", g.mirror(), gear=True)
    h, r = m.F["headc"], m.F["headr"]
    for i in range(4):
        m.add("Head", tuft("hair", h + A((0, r * 0.82, 0.12 + 0.04 * i)), ((i - 1.5) * 0.35, 1, 0.35 + 0.2 * i), 0.55, 0.2, 0.2))
    m.add("Head", band("leather", h + A((0, r * 0.90, 0.2)), 0.1, 0.1, 0.12, 0.03, n=6, box=0) + limb("bone", [h + A((-0.3, r * 0.92, 0.2)), h + A((0.3, r * 0.98, 0.2))], 0.045, n=5, box=0))
    hold(m, X.club(1.35, 0.27))
    return m
