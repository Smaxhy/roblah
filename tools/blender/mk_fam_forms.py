"""THE FORMS (Hunter/Forms: the Z key): what closes round a Hunter while it is on. One suit a class for
an S-rank, one a Monarch for S+, SS+ and SSS+ (each step puts more of it on: rank 1, 2, 3).
Drawn over an R6 body at its own scale: a stud a unit, the ground at 0, the torso x -1..1, y 2..4, the arms
x 1..2, the legs y 0..2, the head's middle at y 4.6; it looks along -Z, its right is +X.
client/FormSuit welds each joint's piece to the limb it belongs to and moves the wings, tails and the wheel.
    MK_FORM_BODY=1 python mk_view.py form_fighter out.png     (with somebody in it)"""
import os
from math import cos, pi, radians, sin

from mk_core import *  # noqa: F401,F403
from mk_core import A, G, _loft, _section
import mk_kinds as mk
from mk_kinds import new

# (the pack holds 250 names of colours, for every design together: a suit's own ones share x1, x2, ...)
OURS = {"plate", "plate2", "deep", "trim", "glow", "cloth", "cloth2", "pale", "steel", "dark", "skin", "hair"}


def design(id_):
    def on(fn):
        def made(k):
            m = fn(k)
            names = {}
            for i, (joint, g, *rest) in enumerate(m.pieces):
                for q in list(g.s) + [b[3] for b in g.boxes]:
                    if q not in OURS and q not in names:
                        names[q] = "x%d" % (len(names) + 1)
                g.s = [names.get(q, q) for q in g.s]
                g.boxes = [(c, R, z, names.get(q, q), w, h) for c, R, z, q, w, h in g.boxes]
            for old, now in names.items():
                m.slots[now] = m.slots[old]
                if old in m.solid:
                    m.solid.add(now)
            return m
        return mk.design(id_)(made)
    return on


sn, cs = (lambda a: sin(radians(a))), (lambda a: cos(radians(a)))
#        name, main colour, metal, light
FORMS = dict(
    form_fighter=("War Form", "3a2a30", "d9a24c", "ff6a3c"),
    form_mage=("Star Form", "2c2a4c", "c9b6ff", "9c7cff"),
    form_assassin=("Night Form", "1f1c2a", "8a6cb8", "d86cff"),
    form_tanker=("Rampart Form", "4c4a50", "e0b060", "ffc45c"),
    form_ranger=("Wild Form", "28402f", "c9b06a", "7cffae"),
    form_healer=("Light Form", "f0e8da", "e8bf62", "ffe08a"),
    form_edges=("Thousand Edges", "39415a", "e9dcb4", "bcd8ff"),
    form_anvil=("Unbending Anvil", "3c3a42", "b9a184", "ff8a34"),
    form_wilds=("Roaring Wilds", "5a3a26", "eadcb8", "ffb04c"),
    form_codex=("Codex", "352c5e", "f0d48a", "b08cff"),
    form_storm=("Storm", "2a3058", "d8dcf4", "8fa8ff"),
    form_furnace=("Furnace", "2e2426", "8a5a40", "ff5a22"),
    form_veil=("Veil", "2a2638", "b6accf", "a892e8"),
    form_venoms=("Venoms", "2c3f24", "c8c070", "a4f04c"),
    form_winter=("Winter", "3c5a7c", "e4f2ff", "8edcff"),
    form_mountain=("Mountain", "7a6a58", "b39a72", "ffc66a"),
    form_bastion=("Bastion", "e9e2d0", "e8b84c", "ffe08a"),
    form_tide=("Tide", "1f4c66", "e6d8b0", "5cdcff"),
    form_horizon=("Horizon", "24523f", "ecd9a0", "8affc4"),
    form_sky=("Sky", "e6eef4", "9cc4dc", "a8e4ff"),
    form_host=("Host", "5a2424", "e6b84e", "ff8a5c"),
    form_bloom=("Bloom", "34562e", "c8a26a", "ff9ec4"),
    form_dawn=("Dawn", "f2e4c4", "f0bc4a", "ffd87a"),
    form_choir=("Choir", "5a3c5c", "e6c06a", "ffb0e0"),
    form_grave=("Grave", "24373a", "d9cba6", "46e6b8"),
)
for i_, (nm, c_, a_, e_) in FORMS.items():
    mk.BOSSES[i_] = dict(id=i_, group="form", kind="goblin", name=nm, pal=dict(c="#" + c_, a="#" + a_, e="#" + e_), pieces=[], rank=0)


# ── the body it goes on ──────────────────────────────────────────────────────
def suit(k, tails=False, wings=False, wheel=None, **slots):
    c, a, e = K_hex(k["c"]), K_hex(k["a"]), K_hex(k["eye"])
    s = dict(plate=c, plate2=mix(c, (255, 255, 255), 0.14), deep=mul(c, 0.62), trim=a, glow=e, cloth=mul(c, 0.9), cloth2=mul(c, 0.66), pale=mix(a, (255, 255, 255), 0.55))
    s.update(slots)
    m = new(k, **s)
    m.solid |= {"trim", "steel"}
    m.root, m.rootY = (2, 2, 1), 3.0
    m.joint("Body", None, (0, 3, 0)).joint("Head", "Body", (0, 4, 0)).joint("Back", "Body", (0, 3.4, 0.5))
    m.jpair("Arm", "Body", (1, 3.5, 0)).jpair("Leg", "Body", (0.5, 2, 0))
    if wings:
        m.jpair("Wing", "Back", (0.34, 3.6, 0.62))
    if tails:
        m.jpair("Tail", "Body", (0.42, 2.7, 0.6))
    if wheel:
        m.joint("Halo", "Back", wheel)
    if os.environ.get("MK_FORM_BODY"):
        dummy(m)
    return m


def two(m, joint, g, **o):
    """it and its mirror, both on the one joint"""
    m.add(joint, g + g.mirror(), **o)


def K_hex(h):
    h = h.lstrip("#")
    return tuple(int(h[i : i + 2], 16) for i in (0, 2, 4))


def dummy(m):
    """somebody to wear it, to look at: never packed"""
    m.slots.update(d_skin=(232, 190, 158), d_top=(70, 74, 88), d_leg=(46, 48, 58), d_hair=(58, 44, 40))
    m.add("Body", block("d_top", (0, 3, 0), (2, 2, 1), 0.06))
    m.pair("Arm", block("d_top", (1.5, 3.2, 0), (1, 1.6, 1), 0.06) + block("d_skin", (1.5, 2.2, 0), (1, 0.4, 1), 0.06))
    m.pair("Leg", block("d_leg", (0.5, 1, 0), (0.99, 2, 1), 0.06))
    h = blob("d_skin", (0, 4.6, 0), (0.62, 0.6, 0.62), seg=(8, 12), k=2.8) + blob("d_hair", (0, 4.86, 0.06), (0.7, 0.5, 0.7), seg=(6, 12), k=2.4, jag=0.1)
    for s in (-1, 1):
        h = h + block("dark", (s * 0.22, 4.62, -0.61), (0.12, 0.2, 0.04), 0.01)
    m.add("Head", h)


# ── its parts (the right side's; pair() mirrors them) ────────────────────────
def shell(slot, cx, cz, prof, sq=0.72, n=12, lip=0.07, tone=1.0):
    """a hard case round an upright limb: prof = [(y, half across, half deep)] from the bottom, its lips
    turned in to the limb"""
    sec = _section(n, sq)
    pr = [(prof[0][0] + 0.01, prof[0][1] - lip, prof[0][2] - lip)] + list(prof) + [(prof[-1][0] - 0.01, prof[-1][1] - lip, prof[-1][2] - lip)]
    g = _loft(slot, [[A((cx + rx * a, y, cz + rz * b)) for a, b in sec] for y, rx, rz in pr], False, False, tone)
    ys = [p[0] for p in prof]
    w, d = max(p[1] for p in prof), max(p[2] for p in prof)
    g.boxes = [(A((cx, (ys[0] + ys[-1]) / 2, cz)), np.eye(3), A((w * 1.9, ys[-1] - ys[0], d * 1.9)), slot, 1.0, "Block")]
    return g


def line(slot, *pts, r=0.035):
    return limb(slot, [A(p) for p in pts], r, n=4, sq=0.4, cap=(0.2, 0.2), box=0.05)


def gauntlet(plate_="plate", trim="trim", glow="glow", top=3.02, flare=0.80, fat=0.0, lines=2):
    f = fat
    g = shell(plate_, 1.5, 0, [(1.98, 0.55 + f, 0.55 + f), (2.16, 0.62 + f, 0.62 + f), (2.60, 0.59 + f, 0.59 + f), (top, flare, flare * 0.94)])
    g = g + shell(trim, 1.5, 0, [(top - 0.06, flare + 0.02, flare * 0.94 + 0.02), (top + 0.06, flare + 0.05, flare * 0.94 + 0.05)], lip=0.12)
    g = g + shell(trim, 1.5, 0, [(2.10, 0.64 + f, 0.64 + f), (2.20, 0.65 + f, 0.65 + f)], lip=0.06)
    # a plate over the back of the hand, and the light in its seams
    x = 1.5 + 0.66 + f
    g = g + plate("deep", [(-0.36, 2.26), (0.36, 2.26), (0.44, 2.9), (0, 3.12), (-0.44, 2.9)], at=(x, 0, 0), u=(0, 0, 1), t=0.05, edge=trim, edge_w=0.06)
    for i in range(lines):
        z = (i - (lines - 1) / 2) * 0.28
        g = g + line(glow, (x + 0.09, 2.36, z), (x + 0.12, 2.84, z * 1.25))
    return g


def pauldron(plate_="plate", trim="trim", r=0.80, n=3, drop=0.27, tilt=16, high=0.56, deep=0.74, x=1.56, y=3.86, step=0.09, k=2.7):
    """a shoulder: n domes, one under the other, each a rim of metal"""
    g = G()
    for i in range(n)[::-1]:
        c = A((x + step * i, y - drop * i, 0))
        R = rotm("z", -tilt - 9 * i)
        rr = (r + 0.05 * i, high * (1 - 0.16 * i), deep + 0.03 * i)
        g = g + blob(plate_ if i % 2 == 0 else "plate2", c, rr, seg=(5, 12), k=k, R=R, flat=-0.10)
        g = g + shell(trim, 0, 0, [(-0.13, rr[0] * 0.99, rr[2] * 0.99), (-0.03, rr[0] * 1.035, rr[2] * 1.035)], sq=0.45, lip=0.10).turn(R).move(c).plain()
    return g


def greave(plate_="plate", trim="trim", glow="glow", top=1.24, knee="point", fat=0.0):
    f = fat
    g = shell(plate_, 0.53, 0, [(0.04, 0.545, 0.60 + f), (0.24, 0.54, 0.60 + f), (0.62, 0.53, 0.56 + f), (top, 0.555, 0.66 + f)])
    g = g + shell(trim, 0.53, 0, [(top - 0.05, 0.56, 0.68 + f), (top + 0.05, 0.57, 0.70 + f)], lip=0.10)
    g = g + block(plate_, (0.53, 0.16, -0.62 - f), (0.86, 0.30, 0.34), 0.10) + block(trim, (0.53, 0.05, -0.60 - f), (0.94, 0.10, 0.42), 0.03)
    z = -0.70 - f
    if knee == "point":
        g = g + plate("deep", [(-0.32, 1.0), (0.32, 1.0), (0.36, 1.38), (0, 1.80), (-0.36, 1.38)], at=(0.52, 0, z), u=(-1, 0, 0), t=0.06, edge=trim, edge_w=0.07, crown=0.06)
    elif knee == "round":
        g = g + blob("deep", (0.52, 1.30, z + 0.02), (0.34, 0.36, 0.16), seg=(5, 9), k=2.3)
    elif knee == "spike":
        g = g + spike(trim, (0.52, 1.20, z + 0.08), (0.52, 1.86, z - 0.34), 0.24, n=5, flat=0.7)
    g = g + line(glow, (0.52, 0.42, z + 0.07), (0.52, 0.94, z + 0.03))
    return g


def breast(m, plate_="plate", trim="trim", glow="glow", core=0.24, back=True, lines=True, low=2.34, kind="star"):
    """the breastplate and what burns in it"""
    o = [(-0.98, 3.84), (-0.52, 3.98), (0.52, 3.98), (0.98, 3.84), (1.04, 3.24), (0.64, 2.52), (0, low), (-0.64, 2.52), (-1.04, 3.24)]
    g = plate(plate_, o, at=(0, 0, -0.64), u=(-1, 0, 0), t=0.07, edge=trim, edge_w=0.09, crown=0.13)
    z = -0.84
    if kind == "star":
        g = g + gem(glow, (0, 3.36, z), core * 1.5, core * 2.2, core * 0.9, n=4)
    else:
        g = g + blob(glow, (0, 3.36, z), (core, core, core * 0.55), seg=(6, 10), k=2.0)
    g = g + ring(trim, (0, 3.36, z + 0.02), core * 1.22, 0.05, n=12, axis=(0, 0, 1), w=0.10)
    if lines:
        for s in (-1, 1):
            g = g + line(glow, (s * 0.34, 3.50, z + 0.07), (s * 0.66, 3.66, z + 0.10), (s * 0.90, 3.52, z + 0.14), r=0.03)
            g = g + line(glow, (s * 0.22, 3.06, z + 0.07), (s * 0.42, 2.72, z + 0.10), r=0.03)
    m.add("Body", g)
    if back:
        b = [(-0.98, 3.86), (0.98, 3.86), (1.02, 3.1), (0.5, 2.4), (-0.5, 2.4), (-1.02, 3.1)]
        m.add("Body", plate("deep", b, at=(0, 0, 0.60), t=0.05, edge=plate_, edge_w=0.12, crown=0.05) + line(glow, (0, 2.6, 0.72), (0, 3.7, 0.72), r=0.04))
    m.add("Body", shell(trim, 0, 0, [(2.10, 1.07, 0.60), (2.30, 1.08, 0.61)], lip=0.08))
    return m


def collar(slot="plate", trim="trim", n=7, h=0.9, r=0.86, a=118, lean=16, w=0.40, y=3.92, tall=0.35):
    """a high collar round the back of the head: panels, the middle one tallest"""
    g = G()
    for i in range(n):
        t = -a + 2 * a * i / (n - 1)
        hh = h * (1 - tall * (abs(t) / a) ** 1.4)
        d = A((sn(t), 0, cs(t)))
        v = unit(A((0, 1, 0)) * cs(lean) + d * sn(lean))
        g = g + plate(slot, [(-w / 2, 0), (w / 2, 0), (w * 0.56, hh * 0.72), (0, hh), (-w * 0.56, hh * 0.72)], at=d * A((r * 1.15, 0, r * 0.72)) + A((0, y, 0)), u=unit(np.cross(v, d)), v=v, t=0.045, edge=trim, edge_w=0.05, box=0.6)
    return g


def leafy(L, w, kind="sword"):
    """the outline of one blade, its foot at 0, its point at L"""
    h = w / 2
    if kind == "sword":
        return [(-h * 0.8, 0), (h * 0.8, 0), (h, L * 0.12), (h * 0.78, L * 0.84), (0, L), (-h * 0.78, L * 0.84), (-h, L * 0.12)]
    if kind == "feather":
        return [(-h * 0.35, 0), (h * 0.35, 0), (h * 0.95, L * 0.35), (h * 0.9, L * 0.72), (h * 0.25, L), (-h * 0.5, L * 0.86), (-h, L * 0.5)]
    if kind == "shard":
        return [(-h * 0.4, 0), (h * 0.4, 0), (h, L * 0.46), (h * 0.12, L), (-h * 0.9, L * 0.56)]
    if kind == "flame":
        return [(-h * 0.6, 0), (h * 0.6, 0), (h, L * 0.3), (h * 0.35, L * 0.58), (h * 0.6, L * 0.8), (-h * 0.25, L), (-h * 0.35, L * 0.66), (-h, L * 0.4)]
    if kind == "petal":
        return [(-h * 0.25, 0), (h * 0.25, 0), (h * 0.9, L * 0.42), (h, L * 0.7), (h * 0.45, L * 0.94), (0, L), (-h * 0.45, L * 0.94), (-h, L * 0.7), (-h * 0.9, L * 0.42)]
    return [(-h, 0), (h, 0), (h, L), (-h, L)]


def blade(slot, at, d, L, w, kind="sword", edge=None, t=0.05, face=(0, 0, 1), ridge=None, crown=0.05, box=1.0):
    """one of them, standing at `at` along d, flat to `face`"""
    v = unit(d)
    f = unit(A(face) - v * float(A(face) @ v))
    g = plate(slot, leafy(L, w, kind), at=at, u=np.cross(v, f), v=v, t=t, edge=edge, edge_w=min(0.09, w * 0.2), crown=crown, box=box)
    if ridge:
        g = g + limb(ridge, [A(at) + v * L * 0.08 + f * (t + crown), A(at) + v * L * 0.86 + f * (t + crown * 0.7)], [w * 0.09, w * 0.03], n=4, sq=0.2, cap=(0.2, 0.2), box=0)
    return g


def fan(slot, at, n, a0, a1, L0, L1, w, kind="sword", edge=None, ridge=None, sweep=0.18, peak=None, out=0.0, dz=0.035, t=0.05, alt=None):
    """a wing's worth of them: from a0 to a1 degrees off upright, out to the right. peak: where along it the
    longest is (0..1)"""
    g = G()
    for i in range(n):
        u = i / max(1, n - 1)
        a = a0 + (a1 - a0) * u
        L = L0 + (L1 - L0) * u if peak is None else L0 + (L1 - L0) * (1 - abs(u - peak) / max(peak, 1 - peak)) ** 0.8
        d = A((sn(a), cs(a), sweep))
        g = g + blade(alt if alt and i % 2 else slot, A(at) + A((sn(a) * out, cs(a) * out, dz * i)), d, L, w * (0.8 + 0.2 * L / max(L0, L1)), kind, edge, t=t, ridge=ridge)
    return g


def crown(slot="trim", gem_="glow", n=7, r=0.62, y=5.52, h=0.62, tall=0.6, style="point", back=True):
    """over the hair, round the head: its front points the highest"""
    g = ring(slot, (0, y, 0), r, 0.055, n=18, w=0.14)
    for i in range(n):
        a = 360 / n * i
        if not back and 100 < a < 260:
            continue
        f = 0.5 + 0.5 * cs(a)
        hh = h * (1 - tall * (1 - f))
        d = A((sn(a), 0, -cs(a)))
        at = A((0, y + 0.04, 0)) + d * r
        v = unit(A((0, 1, 0)) + d * 0.28)
        if style == "point":
            g = g + blade(slot, at, v, hh, 0.26, "sword", t=0.035, face=d, crown=0.03, box=0.3)
        elif style == "flame":
            g = g + blade(gem_, at, v, hh, 0.32, "flame", t=0.04, face=d, box=0.3)
        else:
            g = g + gem(slot, at + v * hh * 0.42, 0.20, hh, n=5, R=basis(v), box=0.3)
    return g + gem(gem_, (0, y + 0.10, -r - 0.07), 0.17, 0.30, 0.12, n=4, box=0.1)


def horns(slot="trim", pts=((0.60, 4.98, -0.05), (1.00, 5.36, 0.02), (1.02, 5.92, -0.16), (0.74, 6.36, -0.42)), r=0.19, tip="glow", rings=0.12):
    return horn(slot, pts, r, 0.02, n=7, rings=rings, mid=2, tip=tip)


def tail(slot, x0, x1, L, rag=0.35, flare=0.30, trim=None, y=2.62, z=0.60, n=5, seed=1, rows=3):
    return cloth(slot, [(x0, y, z), (x1, y - 0.04, z)], L, flare=flare, rag=rag, out=(0, 0, 1), n=n, trim=trim, seed=seed, rows=rows, sway=0.03)


def skirt(slot="plate", trim="trim", n=3, L=0.72, w=0.46):
    """plates from the belt over the hips (short: legs run under them)"""
    g = G()
    for i in range(n):
        a = 48 + 84 * i / max(1, n - 1)
        d = A((sn(a), 0, -cs(a)))
        v = unit(A((0, -1, 0)) + d * 0.26)
        g = g + plate(slot, [(-w / 2, 0), (w / 2, 0), (w * 0.56, L * 0.66), (0, L), (-w * 0.56, L * 0.66)], at=A((d[0] * 1.10, 2.20, d[2] * 0.66)), u=unit(np.cross(v, d)), v=v, t=0.045, edge=trim, edge_w=0.055, box=0.6)
    return g


# ═══ an S-rank's own: one suit a class ═══════════════════════════════════════
@design("form_fighter")
def _(k):
    # (one great shoulder with a ram's horn on it, a fist like a furnace door, a torn war scarf)
    m = suit(k, tails=True, scarf=(186, 48, 40), scarf2=(128, 30, 32))
    breast(m)
    m.add("ArmR", pauldron(r=0.98, n=4, high=0.70, deep=0.88, tilt=12) + horn("trim", [(1.95, 4.20, -0.2), (2.55, 4.55, -0.25), (2.80, 5.10, -0.55), (2.55, 5.55, -0.95)], 0.28, 0.03, n=7, rings=0.14, tip="glow") + horn("trim", [(1.7, 4.36, 0.25), (2.10, 4.92, 0.35), (2.05, 5.42, 0.30)], 0.20, 0.03, n=6, rings=0.12))
    m.add("ArmR", gauntlet(fat=0.10, flare=0.94, lines=3) + join([spike("trim", (2.2, 3.0 - 0.02 * i, z), (2.82, 3.44, z * 1.3), 0.13, n=4) for i, z in enumerate((-0.42, 0, 0.42))]))
    m.add("ArmL", (pauldron(r=0.76, n=2) + gauntlet()).mirror())
    m.pair("Leg", greave(knee="spike"))
    two(m, "Body", skirt("plate", n=3))
    # (the scarf: a knot at the neck, two long ends)
    m.add("Body", shell("scarf", 0, 0.02, [(3.82, 0.92, 0.74), (4.02, 0.86, 0.72), (4.20, 0.74, 0.66)], sq=0.3, lip=0.12) + shell("scarf2", 0, 0.02, [(3.74, 0.98, 0.76), (3.90, 0.98, 0.78)], sq=0.3, lip=0.1))
    m.joints["TailR"]["at"], m.joints["TailL"]["at"] = A((0.3, 3.86, 0.66)), A((-0.3, 3.86, 0.66))
    m.add("TailR", tail("scarf", 0.02, 0.80, 3.3, y=3.92, z=0.74, flare=0.42, rag=0.3, seed=3, rows=5))
    m.add("TailL", tail("scarf2", -0.80, -0.06, 2.6, y=3.92, z=0.70, flare=0.34, rag=0.36, seed=5, rows=4))
    m.add("Head", both(horn("trim", [(0.50, 5.02, -0.46), (0.74, 5.36, -0.72), (0.66, 5.84, -0.86)], 0.13, 0.02, n=6, rings=0.1, tip="glow")) + plate("plate", [(-0.52, 4.92), (0.52, 4.92), (0.40, 5.18), (0, 5.36), (-0.40, 5.18)], at=(0, 0, -0.69), u=(-1, 0, 0), t=0.05, edge="trim", edge_w=0.06, crown=0.05))
    return m


@design("form_mage")
def _(k):
    # (a wheel of rune plates behind the head, a mantle, long panels, a star in the chest)
    m = suit(k, tails=True, wheel=(0, 4.75, 1.0))
    breast(m, kind="orb", core=0.27)
    m.pair("Arm", pauldron(r=0.84, n=2, high=0.50, k=2.2) + gem("glow", (2.05, 4.42, 0), 0.30, 0.62, n=6) + gauntlet(flare=0.98, top=3.1) + ring("trim", (1.5, 2.56, 0), 0.98, 0.045, n=18, w=0.10) + join([gem("glow", (1.5 + 0.98 * sn(a), 2.56, 0.98 * cs(a)), 0.13, 0.30, n=4) for a in (45, 135, 225, 315)]))
    m.pair("Leg", greave(knee="round"))
    m.add("Body", collar("plate", h=1.0, n=7, lean=20))
    m.pair("Tail", tail("cloth", 0.02, 0.98, 2.35, rag=0.18, trim="trim", flare=0.22, seed=2, rows=4))
    two(m, "Body", skirt("cloth", n=2, L=1.05, w=0.6))
    m.add("Halo", ring("trim", (0, 4.75, 1.0), 1.05, 0.06, n=28, axis=(0, 0, 1), w=0.10) + ring("glow", (0, 4.75, 1.0), 1.86, 0.045, n=32, axis=(0, 0, 1), w=0.06))
    for i in range(6):
        a = 60 * i
        d = A((sn(a), cs(a), 0))
        L = 1.25 if i % 2 == 0 else 0.92
        m.add("Halo", blade("plate2", A((0, 4.75, 1.0)) + d * 1.12, d, L, 0.46, "shard", edge="trim", ridge="glow"))
    m.add("Head", crown("trim", n=5, style="gem", h=0.7, back=False))
    return m


@design("form_assassin")
def _(k):
    # (a mask with a grin of light, long blades off the forearms, a coat cut to ribbons)
    m = suit(k, tails=True, wings=True, cape=(46, 38, 62))
    breast(m, core=0.18, kind="star")
    m.pair("Arm", pauldron(r=0.74, n=3, high=0.44, tilt=24, drop=0.24) + spike("deep", (1.9, 4.05, 0), (2.70, 4.62, 0.18), 0.22, n=4, flat=0.5) + spike("deep", (2.0, 3.72, 0), (2.76, 4.02, 0.16), 0.18, n=4, flat=0.5) + gauntlet(flare=0.72))
    m.pair("Arm", blade("steel", (2.20, 2.50, 0.10), (0.30, 1.0, 0.62), 2.1, 0.40, "shard", edge="glow", face=(1, 0, 0)))
    m.slots["steel"] = (120, 116, 140)
    m.pair("Leg", greave(knee="point"))
    m.joints["TailR"]["at"], m.joints["TailL"]["at"] = A((0.4, 2.8, 0.62)), A((-0.4, 2.8, 0.62))
    m.pair("Tail", tail("cape", 0.04, 0.56, 2.5, rag=0.5, flare=0.30, seed=4, rows=4) + tail("deep", 0.50, 1.04, 2.0, rag=0.5, flare=0.44, seed=6, rows=4, z=0.56))
    # (what blows off the shoulders: two torn wings of cloth, low)
    m.pair("Wing", fan("cape", (0.36, 3.7, 0.66), 4, 78, 152, 2.5, 2.9, 0.52, "flame", sweep=0.55, ridge="glow"))
    m.add("Body", shell("cape", 0, 0.02, [(3.78, 0.98, 0.76), (4.02, 0.92, 0.76), (4.30, 0.80, 0.74)], sq=0.3, lip=0.10))
    g = plate("deep", [(-0.60, 4.10), (0.60, 4.10), (0.64, 4.46), (0.30, 4.52), (0, 4.44), (-0.30, 4.52), (-0.64, 4.46)], at=(0, 0, -0.68), u=(-1, 0, 0), t=0.04, crown=0.08, bend=24)
    for s in (-1, 1):
        g = g + line("glow", (s * 0.06, 4.22, -0.80), (s * 0.30, 4.28, -0.78), (s * 0.50, 4.40, -0.72), r=0.028)
    g = g + both(blade("deep", (0.56, 4.92, -0.1), (0.42, 1, 0.42), 1.25, 0.34, "shard", edge="trim", face=(1, 0, 0)))
    m.add("Head", g)
    return m


@design("form_tanker")
def _(k):
    # (a gatehouse: walls for shoulders, a wall on the back, a helm with a crest)
    m = suit(k, stone=(128, 122, 116))
    breast(m, core=0.30, kind="orb", low=2.26)
    g = pauldron(r=1.10, n=4, high=0.78, deep=0.98, tilt=8, drop=0.30, x=1.72, y=4.00, k=3.4)
    g = g + plate("plate", [(-0.80, 0), (0.80, 0), (0.86, 1.05), (0.50, 1.35), (-0.50, 1.35), (-0.86, 1.05)], at=(1.32, 4.12, 0), u=(0, 0, 1), v=unit((-0.18, 1, 0)), t=0.09, edge="trim", edge_w=0.12)
    g = g + line("glow", (1.36, 4.4, 0), (1.18, 5.1, 0), r=0.05)
    m.pair("Arm", g + gauntlet(fat=0.16, flare=1.04, top=3.06, lines=3))
    m.pair("Leg", greave(knee="round", fat=0.10))
    two(m, "Body", skirt("plate", n=3, L=0.9, w=0.62))
    m.add("Back", plate("plate", [(-0.95, 2.1), (0.95, 2.1), (1.25, 3.6), (0.9, 4.7), (0, 5.15), (-0.9, 4.7), (-1.25, 3.6)], at=(0, 0, 0.86), t=0.10, edge="trim", edge_w=0.14, crown=0.16) + gem("glow", (0, 3.8, 1.14), 0.46, 0.92, 0.24, n=4) + both(line("glow", (0.32, 3.5, 1.08), (0.72, 2.7, 1.00), r=0.045)))
    two(m, "Back", plate("plate2", [(-0.42, 0), (0.42, 0), (0.42, 1.9), (0, 2.3), (-0.42, 1.9)], at=(1.42, 2.7, 0.72), v=unit((0.42, 1, 0.1)), t=0.08, edge="trim", edge_w=0.10))
    h = shell("plate", 0, 0.04, [(4.86, 0.76, 0.76), (5.06, 0.80, 0.80), (5.22, 0.80, 0.80)], sq=0.3, lip=0.1) + shell("trim", 0, 0.04, [(4.80, 0.79, 0.79), (4.90, 0.82, 0.82)], sq=0.3, lip=0.1)
    h = h + both(plate("plate", [(0, 4.10), (0.42, 4.24), (0.46, 4.84), (0, 4.90)], at=(0.74, 0, -0.44), u=(0, 0, 1), t=0.05, edge="trim", edge_w=0.05)) + both(horn("trim", [(0.74, 5.12, 0), (1.20, 5.30, -0.02), (1.42, 5.72, -0.12), (1.30, 6.14, -0.26)], 0.22, 0.03, n=7, rings=0.12, tip="glow"))
    m.add("Head", h)
    return m


@design("form_ranger")
def _(k):
    # (a hawk's half-cloak of long feathers, a branching crown, light in the bracers)
    m = suit(k, wings=True, tails=True, quill=(66, 128, 90), quill2=(168, 214, 150))
    breast(m, core=0.18)
    m.add("ArmL", (pauldron(r=0.90, n=3, high=0.54, tilt=20) + join([blade("quill", (1.70 + 0.10 * i, 4.12 - 0.12 * i, 0.34 - 0.24 * i), (1, 0.42 - 0.26 * i, 0.24), 1.35 - 0.10 * i, 0.38, "feather", edge="quill2", face=(0, 1, -0.2)) for i in range(4)]) + gauntlet(flare=0.86, lines=3)).mirror())
    m.add("ArmR", pauldron(r=0.70, n=2, high=0.42) + gauntlet(flare=0.74) + blade("steel", (2.18, 2.3, 0), (0.24, 1, 0.4), 1.5, 0.34, "feather", edge="glow", face=(1, 0, 0)))
    m.slots["steel"] = (170, 178, 160)
    m.pair("Leg", greave(knee="point"))
    m.pair("Wing", fan("quill", (0.36, 3.72, 0.66), 7, 28, 142, 2.2, 3.1, 0.50, "feather", edge="quill2", sweep=0.40, peak=0.45) + fan("quill2", (0.40, 3.70, 0.80), 5, 44, 128, 1.1, 1.5, 0.42, "feather", sweep=0.40, peak=0.4))
    m.pair("Tail", tail("cloth", 0.02, 0.86, 1.7, rag=0.35, trim="trim", flare=0.24, seed=8))
    m.add("Head", both(horn("trim", [(0.54, 5.0, 0.0), (0.92, 5.42, 0.18), (1.18, 6.02, 0.20), (1.12, 6.60, 0.02)], 0.14, 0.02, n=6, tip="glow") + horn("trim", [(0.94, 5.46, 0.18), (1.42, 5.66, 0.10), (1.66, 6.02, -0.06)], 0.09, 0.02, n=5, tip="glow") + horn("trim", [(1.14, 5.96, 0.2), (1.50, 6.26, 0.24), (1.58, 6.60, 0.2)], 0.07, 0.02, n=5, tip="glow")) + plate("plate", [(-0.46, 4.94), (0.46, 4.94), (0, 5.40)], at=(0, 0, -0.69), u=(-1, 0, 0), t=0.04, edge="trim", edge_w=0.06))
    return m


@design("form_healer")
def _(k):
    # (white and gold: a halo of rays, a small pair of wings, long clean linen)
    m = suit(k, wings=True, tails=True, wheel=(0, 5.0, 0.95), linen=(250, 244, 230), quill=(255, 250, 240), quill2=(250, 224, 160))
    breast(m, core=0.24, kind="star")
    m.pair("Arm", pauldron(r=0.82, n=3, high=0.56, tilt=14, k=2.2) + gauntlet(flare=0.90) + tail("linen", 1.14, 1.96, 1.5, y=3.3, z=0.52, rag=0.2, flare=0.36, trim="trim", seed=3))
    m.pair("Leg", greave(knee="point"))
    m.pair("Wing", fan("quill", (0.34, 3.66, 0.68), 7, 34, 138, 1.7, 2.7, 0.44, "feather", edge="quill2", sweep=0.30, peak=0.35) + fan("quill", (0.38, 3.64, 0.82), 5, 50, 124, 0.9, 1.3, 0.38, "feather", sweep=0.30, peak=0.35))
    m.pair("Tail", tail("linen", 0.02, 0.96, 2.4, rag=0.10, trim="trim", flare=0.20, seed=9, rows=4))
    two(m, "Body", skirt("linen", n=2, L=1.0, w=0.6))
    m.add("Halo", ring("glow", (0, 5.0, 0.95), 0.98, 0.07, n=28, axis=(0, 0, 1), w=0.09) + ring("trim", (0, 5.0, 0.95), 1.18, 0.05, n=28, axis=(0, 0, 1), w=0.10))
    for i in range(12):
        a = 30 * i
        d = A((sn(a), cs(a), 0))
        m.add("Halo", blade("trim", A((0, 5.0, 0.95)) + d * 1.22, d, 0.95 if i % 3 == 0 else 0.5, 0.24, "sword", t=0.035, ridge="glow" if i % 3 == 0 else None))
    m.add("Head", crown("trim", n=7, h=0.42, y=5.46, style="point", back=False))
    return m
