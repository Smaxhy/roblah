"""what a Hunter rides: the "ride" gear (Hunter/Rides, H) and the summoner's beasts (client/RideModels
builds them and turns their joints). Drawn at the game's own scale, a stud a unit, the ground at 0 and
the rider's own middle over x = 0, z = 0 (so a car is drawn a little to his right: he drives from the left)."""
from mk_boss import *  # noqa: F401,F403
from mk_boss import A, G, K, W, X, math, np
from mk_kinds import new
import mk_kinds as mk

RIDES = dict(
    ride_bike=("goblin", "City Bicycle", "609278", "f0c878", "fff0c0"),
    ride_scooter=("goblin", "Delivery Scooter", "dea052", "f4f0e6", "fff0c0"),
    ride_raid_bike=("goblin", "Raid Motorbike", "3a3e4a", "e0763a", "8fd8ff"),
    ride_hatchback=("goblin", "Used Hatchback", "8ea8ba", "e8e4da", "fff0c0"),
    ride_van=("goblin", "Armoured Raid Van", "5a6458", "d8a03c", "fff0c0"),
    ride_sports=("goblin", "Sports Car", "c83232", "f2e6d2", "fff4d8"),
    ride_limo=("goblin", "Chauffeured Limousine", "262a36", "d8b46c", "fff0c0"),
    ride_heli=("goblin", "Private Helicopter", "2a3244", "e0c070", "bfe8ff"),
    mount_stag=("duskcrown_stag", "Mana Stag", "e2ded2", "c4a862", "9fe0ff"),
    mount_royal_stag=("duskcrown_stag", "The Royal Mount", "f2ecdc", "f0cc70", "ffe9a0"),
)
for i_, (kd, nm, c_, a_, e_) in RIDES.items():
    mk.BOSSES[i_] = dict(id=i_, group="ride", kind=kd, name=nm, pal=dict(c="#" + c_, a="#" + a_, e="#" + e_), pieces=[], rank=0)

COMMON = dict(tyre=(44, 44, 50), hub=(176, 180, 190), chrome=(206, 210, 220), black=(38, 38, 44), glass=(120, 160, 180), lamp=(255, 240, 200), tail=(255, 74, 62), leather=(120, 80, 56), seat=(66, 58, 60), under=(52, 52, 58), dash=(74, 70, 74), plate_=(240, 240, 236), wood=(150, 106, 66))


def ride(k, root, up, glass=0.55, **slots):
    m = new(k, **dict(COMMON, **slots))
    m.glow |= {"lamp", "tail"}
    m.clear["glass"] = glass
    m.solid |= {"chrome"}
    m.root, m.rootY = root, up
    return m


def wheel(m, name, parent, at, r, w, spokes=6, hub="hub", tyre="tyre", rim=0.62, knobs=0, turn=None):
    """a wheel on a joint of its own (it turns about x); turn: the joint that steers it"""
    at = A(at)
    j = parent
    if turn:
        m.joint(turn, parent, at)
        j = turn
    m.joint(name, j, at)
    R = rotm("z", 90)
    n = 14 if r > 0.8 else 11
    g = lathe(tyre, [(-w / 2, r * rim), (-w / 2, r * 0.90), (-w * 0.28, r), (w * 0.28, r), (w / 2, r * 0.90), (w / 2, r * rim)], n=n, R=R, at=at, cap=(False, False), box=1.0)
    if spokes:
        g = g + ring(hub, at, r * rim, max(0.03, w * 0.22), n=n, axis=(1, 0, 0), w=w * 0.8) + limb(hub, [at - A((w * 0.42, 0, 0)), at + A((w * 0.42, 0, 0))], r * 0.16, n=7, sq=0, box=0)
        for i in range(spokes):
            a = 360 / spokes * i
            g = g + limb(hub, [at, at + A((0, cs(a), sn(a))) * r * rim], (max(0.025, w * 0.16), r * 0.055 if spokes > 7 else r * 0.12), n=4, sq=0.5, ref=(1, 0, 0), box=0)
    else:
        g = g + lathe(hub, [(-w * 0.40, r * rim * 0.98), (0, r * rim * 0.80), (w * 0.40, r * rim * 0.98)], n=n, R=R, at=at, box=0)
    for i in range(knobs):
        a = 360 / knobs * i
        g = g + block(tyre, (0, r + 0.02, 0), (w * 0.94, 0.12, r * 0.24), 0.02, box=0).turn(rotm("x", a)).move(at)
    m.add(name, g)
    return m


def tube(slot, *pts, r=0.07, n=6, box=0.4):
    return limb(slot, [A(p) for p in pts], r, n=n, sq=0, box=box)


@design("ride_bike")
def _(k):
    m = ride(k, (2, 2, 3), 2.0, frame=(96, 146, 126), trim=(240, 200, 120), basket=(196, 150, 96), bread=(226, 176, 108))
    m.joint("Body", None, (0, 1.4, 0))
    B_, F_ = A((0, 1.18, 1.85)), A((0, 1.18, -2.25))
    seat, crank, head = A((0, 2.55, 0.35)), A((0, 1.05, 0.30)), A((0, 2.75, -1.45))
    m.add("Body", tube("frame", crank, seat, r=0.085) + tube("frame", crank, head - A((0, 0.55, -0.12)), r=0.10) + tube("frame", seat - A((0, 0.35, 0)), head, r=0.075) + both(tube("frame", crank + A((0.10, 0, 0)), B_ + A((0.16, 0, 0)), r=0.05, box=0) + tube("frame", seat - A((-0.10, 0.4, 0)), B_ + A((0.16, 0, 0)), r=0.05, box=0)) + tube("chrome", seat, seat + A((0, 0.18, 0)), r=0.05, box=0) + blob("leather", seat + A((0, 0.24, 0.12)), (0.34, 0.12, 0.42), seg=(4, 8), k=2.6, box=0.5) + blob("leather", seat + A((0, 0.24, -0.25)), (0.14, 0.10, 0.32), seg=(4, 6), box=0))
    # mudguards, a carrier with a rolled coat, a lamp, a bell
    for c in (B_,):
        m.add("Body", ring("frame", c, 1.30, 0.05, n=16, axis=(1, 0, 0), w=0.30, arc=(62, 200)))
    m.add("Body", tube("chrome", (0.30, 2.42, 1.0), (0.30, 2.42, 2.3), r=0.04, box=0) + tube("chrome", (-0.30, 2.42, 1.0), (-0.30, 2.42, 2.3), r=0.04, box=0) + join([tube("chrome", (-0.3, 2.42, z), (0.3, 2.42, z), r=0.035, box=0) for z in (1.0, 1.6, 2.3)]) + both(tube("chrome", (0.30, 2.42, 1.9), (0.2, 1.2, 1.85), r=0.035, box=0)) + limb("trim", [(-0.55, 2.62, 1.6), (0.55, 2.62, 1.6)], 0.22, n=8, sq=0, box=0.4) + blob("tail", (0, 2.2, 2.75), (0.12, 0.10, 0.06), seg=(3, 6), box=0))
    m.joint("Bars", "Body", head)
    g = tube("frame", head + A((0, 0.55, 0.05)), head - A((0, 0.45, 0.08)), r=0.085) + both(tube("chrome", head - A((0, 0.40, 0.08)), F_ + A((0.17, 0, 0)), r=0.055, box=0.2)) + ring("frame", F_, 1.30, 0.05, n=16, axis=(1, 0, 0), w=0.30, arc=(150, 250))
    g = g + tube("chrome", head + A((0, 0.55, 0.05)), head + A((0, 0.85, -0.02)), r=0.05, box=0) + both(limb("chrome", [head + A((0, 0.85, -0.02)), head + A((0.55, 0.98, 0.0)), head + A((0.95, 0.88, 0.45))], 0.05, n=6, sq=0, mid=1, box=0.2) + limb("leather", [head + A((0.92, 0.89, 0.40)), head + A((1.02, 0.86, 0.78))], 0.085, n=6, sq=0, box=0)) + blob("chrome", head + A((0.42, 1.05, 0.0)), (0.12, 0.10, 0.12), seg=(4, 7), box=0)
    # the basket: woven, a loaf and a bottle in it
    c = head + A((0, 0.35, -0.75))
    g = g + hull("basket", [c + A((x, y, z)) for y, q in ((-0.42, 0.72), (0.0, 1.0)) for x in (-0.62 * q, 0.62 * q) for z in (-0.45 * q, 0.42 * q)], box=0.6) + join([band("basket", c + A((0, 0.04 + 0.13 * i, 0)), 0.64 + 0.02 * i, 0.47 + 0.02 * i, 0.09, 0.05, n=10, sq=0.7, box=0, tone=1.0 if i % 2 else 0.86) for i in range(3)]) + limb("bread", [c + A((-0.35, 0.10, 0.15)), c + A((0.25, 0.75, -0.05))], [0.15, 0.13], n=7, sq=0, box=0) + lathe("frame", [(0, 0.12), (0.45, 0.12), (0.6, 0.05), (0.8, 0.05)], n=7, at=c + A((0.32, 0, 0.1)), box=0)
    m.add("Bars", g + lathe("chrome", [(0, 0.10), (0.2, 0.20)], n=9, R=rotm("x", -90), at=head + A((0, -0.15, -0.15)), box=0) + blob("lamp", head + A((0, -0.15, -0.36)), (0.17, 0.17, 0.06), seg=(3, 8), box=0))
    wheel(m, "WheelF", "Bars", F_, 1.18, 0.17, 10, rim=0.90)
    wheel(m, "WheelB", "Body", B_, 1.18, 0.17, 10, rim=0.90)
    m.joint("Crank", "Body", crank)
    m.add("Crank", lathe("trim", [(-0.03, 0.34), (0.03, 0.34)], n=12, R=rotm("z", 90), at=crank + A((0.14, 0, 0)), box=0) + both(G()) + limb("chrome", [crank + A((0.20, 0, 0)), crank + A((0.22, -0.55, 0))], 0.045, n=5, box=0) + limb("chrome", [crank - A((0.20, 0, 0)), crank + A((-0.22, 0.55, 0))], 0.045, n=5, box=0) + block("black", crank + A((0.36, -0.55, 0)), (0.30, 0.09, 0.30), 0.02, box=0) + block("black", crank + A((-0.36, 0.55, 0)), (0.30, 0.09, 0.30), 0.02, box=0))
    return m


@design("ride_scooter")
def _(k):
    m = ride(k, (2, 2, 3), 2.0, paint=(226, 162, 82), cream=(246, 238, 222), box_=(206, 66, 56), trim=(246, 238, 222))
    m.joint("Body", None, (0, 1.4, 0))
    W_ = 0.62
    # a step-through: a leg shield, a flat floor, a round tail, a red delivery box
    m.add("Body", hull("paint", [(s * x, y, z) for s in (1, -1) for x, y, z in ((W_ * 0.8, 0.72, 0.35), (W_, 1.25, 0.55), (W_, 1.95, 0.65), (W_ * 0.62, 2.25, 0.45), (W_ * 0.75, 2.15, 2.1), (W_ * 0.9, 1.6, 2.35), (W_ * 0.55, 0.95, 2.05))], box=1.4) + hull("paint", [(s * x, y, z) for s in (1, -1) for x, y, z in ((0.55, 0.62, -1.25), (0.55, 0.82, -1.25), (0.62, 0.62, 0.6), (0.62, 0.82, 0.6))], box=0.7) + block("black", (0, 0.86, -0.32), (0.95, 0.05, 1.5), 0.02, box=0) + plate("paint", [(-0.85, 0), (0.85, 0), (0.95, 1.0), (0.62, 1.75), (-0.62, 1.75), (-0.95, 1.0)], (0, 0.72, -1.25), (1, 0, 0), (0, 1, -0.22), 0.09, 0.08, edge="cream", edge_w=0.09, crown=0.12, box=0.8))
    m.add("Body", both(plate("cream", [(0.9, 1.15), (1.9, 1.25), (1.95, 1.65), (1.0, 1.85)], (W_ * 0.94, 0, 0), (0, 0, 1), (0, 1, 0), 0.03, 0.03, box=0)) + blob("seat", (0, 2.38, 0.85), (0.52, 0.17, 1.0), seg=(5, 9), k=3, box=0.6) + blob("tail", (0, 1.75, 2.42), (0.28, 0.12, 0.06), seg=(3, 7), box=0) + limb("chrome", [(0.55, 0.75, 1.1), (0.62, 0.72, 2.6)], [0.12, 0.17], n=8, sq=0, box=0.2))
    c = A((0, 3.05, 2.15))
    m.add("Body", block("box_", c, (1.65, 1.25, 1.35), 0.12, box=1.0) + block("cream", c + A((0, 0.42, 0)), (1.70, 0.16, 1.40), 0.04, box=0) + both(block("cream", c + A((0.84, -0.12, 0)), (0.04, 0.5, 0.75), 0.01, box=0)) + block("cream", c + A((0, -0.12, 0.69)), (0.9, 0.5, 0.04), 0.01, box=0) + limb("black", [c + A((-0.4, 0.62, 0)), c + A((0, 0.80, 0)), c + A((0.4, 0.62, 0))], 0.05, n=5, box=0))
    head = A((0, 2.55, -1.62))
    m.joint("Bars", "Body", head)
    F_ = A((0, 0.72, -1.95))
    m.add("Bars", tube("chrome", head, head + A((0, 0.55, 0.12)), r=0.10) + hull("paint", [head + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.38, 0.25, -0.20), (0.50, 0.75, 0.05), (0.32, 0.92, 0.25), (0.30, 0.30, 0.25))], box=0.6) + blob("lamp", head + A((0, 0.52, -0.16)), (0.26, 0.26, 0.10), seg=(4, 9), box=0) + both(limb("chrome", [head + A((0.35, 0.72, 0.12)), head + A((0.72, 0.80, 0.22))], 0.055, n=6, sq=0, box=0) + limb("black", [head + A((0.68, 0.79, 0.20)), head + A((1.08, 0.80, 0.32))], 0.09, n=6, sq=0, box=0.2) + limb("chrome", [head + A((0.55, 0.78, 0.15)), head + A((0.72, 1.35, 0.05))], 0.03, n=4, box=0) + blob("chrome", head + A((0.75, 1.45, 0.05)), (0.18, 0.15, 0.05), seg=(4, 8), box=0)) + both(tube("chrome", head - A((-0.12, 0.2, 0.05)), F_ + A((0.24, 0, 0)), r=0.07, box=0.1)) + ring("paint", F_, 0.82, 0.07, n=14, axis=(1, 0, 0), w=0.50, arc=(140, 256)))
    wheel(m, "WheelF", "Bars", F_, 0.72, 0.36, 5, rim=0.55)
    wheel(m, "WheelB", "Body", (0, 0.72, 1.75), 0.72, 0.38, 5, rim=0.55)
    return m


@design("ride_raid_bike")
def _(k):
    m = ride(k, (2, 2, 4), 2.0, paint=(70, 76, 92), paint2=(224, 118, 58), trim=(224, 118, 58), glow=(143, 216, 255), canvas=(112, 104, 82), steel=(150, 156, 170), rag=(170, 60, 50))
    m.joint("Body", None, (0, 1.5, 0))
    # an engine slung low, a tank like a clenched fist, plates off a Gate beast on the flanks
    m.add("Body", block("steel", (0, 1.05, -0.35), (0.95, 0.85, 1.35), 0.14, box=1.0) + both(join([block("chrome", (0.30, 1.30 + 0.0, -0.75 + 0.22 * i), (0.55, 0.75, 0.11), 0.03, R=rotm("z", -26), box=0) for i in range(5)])) + limb("black", [(0, 0.75, 0.6), (0, 0.75, 1.9)], (0.26, 0.20), n=6, box=0.3) + limb("black", [(0, 2.15, 1.7), (0, 1.9, 0.5), (0, 2.0, -0.9)], 0.17, n=6, box=0.4))
    m.add("Body", hull("paint", [(s * x, y, z) for s in (1, -1) for x, y, z in ((0.55, 2.00, -0.10), (0.72, 2.35, -0.55), (0.45, 2.85, -0.75), (0.66, 2.20, -1.55), (0.34, 2.70, -1.65), (0.34, 2.45, 0.05))], box=1.0) + both(plate("paint2", [(-1.45, 2.25), (-0.35, 2.20), (-0.65, 2.55), (-1.35, 2.58)], (0.62, 0, 0), (0, 0, 1), (-0.25, 1, 0), 0.05, 0.04, box=0)) + blob("chrome", (0, 2.86, -1.05), (0.13, 0.06, 0.13), seg=(3, 7), box=0) + blob("seat", (0, 2.40, 0.62), (0.46, 0.17, 0.85), seg=(5, 9), k=3, box=0.6) + blob("seat", (0, 2.62, 1.45), (0.42, 0.18, 0.42), seg=(4, 8), k=3, box=0.2))
    m.add("Body", hull("paint", [(s * x, y, z) for s in (1, -1) for x, y, z in ((0.40, 2.30, 1.2), (0.50, 2.10, 1.3), (0.30, 2.75, 2.65), (0.36, 2.45, 2.65))], box=0.5) + block("tail", (0, 2.55, 2.68), (0.5, 0.12, 0.06), 0.01, box=0) + both(limb("chrome", [(0.42, 0.85, -0.5), (0.68, 0.72, 0.3), (0.72, 0.95, 1.5), (0.74, 1.25, 2.5)], [0.10, 0.12, 0.15, 0.19], n=8, sq=0, mid=1, box=0.3) + limb("chrome", [(0.40, 1.7, 1.25), (0.42, 1.1, 2.15)], 0.09, n=7, box=0)))
    # the rack: a greatsword on one side, panniers and a bedroll
    m.add("Body", both(block("canvas", (0.80, 1.85, 1.75), (0.55, 0.85, 1.05), 0.12, box=0.6) + block("leather", (1.09, 1.98, 1.75), (0.05, 0.60, 0.22), 0.01, box=0) + blob("chrome", (1.12, 1.85, 1.75), (0.05, 0.08, 0.08), seg=(3, 5), box=0)) + limb("canvas", [(-0.75, 3.0, 2.15), (0.75, 3.0, 2.15)], 0.28, n=8, sq=0, box=0.4) + both(ring("leather", (0.4, 3.0, 2.15), 0.29, 0.05, n=8, axis=(1, 0, 0))))
    m.add("Body", X.sword(3.6, 0.44, "steel", "paint2", glow="glow").turn(euler(x=100)).move((0.95, 1.15, 1.2)), gear=True)
    head = A((0, 2.65, -1.75))
    F_, B_ = A((0, 1.18, -2.75)), A((0, 1.18, 2.05))
    m.joint("Bars", "Body", head)
    g = both(tube("chrome", head + A((0.32, 0.15, 0.05)), F_ + A((0.42, 0, 0)), r=0.12, box=0.5) + tube("paint2", head + A((0.32, -0.35, -0.2)), lerp(head, F_, 0.62) + A((0.39, 0, 0)), r=0.16, box=0)) + block("steel", head + A((0, 0.10, 0)), (0.95, 0.16, 0.40), 0.04, box=0.2)
    g = g + both(limb("chrome", [head + A((0.20, 0.20, 0.05)), head + A((0.50, 0.68, 0.10)), head + A((0.95, 0.72, 0.42))], 0.07, n=6, sq=0, mid=1, box=0.2) + limb("black", [head + A((0.90, 0.72, 0.38)), head + A((1.28, 0.68, 0.68))], 0.10, n=6, sq=0, box=0) + plate("paint", [(-0.24, -0.16), (0.24, -0.16), (0.18, 0.26), (-0.18, 0.26)], head + A((1.08, 0.78, 0.30)), (0.8, 0, 0.6), (0, 1, 0), 0.05, 0.03, box=0))
    g = g + hull("paint", [head + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.45, -0.10, -0.35), (0.52, 0.45, -0.25), (0.30, 0.95, 0.05), (0.25, 0.0, -0.75), (0.30, 0.40, -0.70))], box=0.6) + both(block("lamp", head + A((0.24, 0.20, -0.70)), (0.30, 0.17, 0.12), 0.03, euler(z=12), box=0)) + plate("glass", [(-0.35, 0), (0.35, 0), (0.25, 0.65), (-0.25, 0.65)], head + A((0, 0.60, -0.35)), (1, 0, 0), (0, 0.8, 0.6), 0.03, 0.02, box=0) + ring("paint", F_, 1.32, 0.07, n=14, axis=(1, 0, 0), w=0.62, arc=(140, 240)) + tuft("rag", head + A((-1.2, 0.68, 0.65)), (-0.3, -0.5, 1), 0.95, 0.16, 0.2, thick=0.1)
    m.add("Bars", g)
    wheel(m, "WheelF", "Bars", F_, 1.18, 0.56, 5, rim=0.58, knobs=12)
    wheel(m, "WheelB", "Body", B_, 1.18, 0.66, 5, rim=0.58, knobs=12)
    return m


# ── on four wheels ───────────────────────────────────────────────────────────
def car(m, L, W_, floor, hood, belt, roof, r, nose, tail_, wind, back_, top0, top1, paint="paint", cx=1.15, cz=0.4, ww=0.62, tumble=0.80, wz=(0.31, 0.33), pillars="paint", rooftop=True, spokes=5, sill="under"):
    """the box of it: L long, W_ wide; heights of the floor, bonnet, window line and roof; z (shares of
    L, the front negative) of the windscreen's foot, the rear window's foot, the roof's two ends"""
    m.joint("Body", None, (cx, belt, cz))
    h = W_ / 2
    z = lambda u: cz + u * L  # noqa: E731
    P = lambda pts: [(cx + s * x, y, q) for s in (1, -1) for x, y, q in pts]  # noqa: E731
    # the lower body, the bonnet falling to the nose, the tail; the shoulder over them
    m.add("Body", hull(paint, P([(h * 0.92, floor, z(-0.46)), (h * 0.92, floor, z(0.46)), (h, floor + 0.55, z(-0.49)), (h, floor + 0.55, z(0.49)), (h * 0.90, nose, z(-0.485)), (h * 0.97, hood, z(wind)), (h * 0.97, belt, z(back_)), (h * 0.90, tail_, z(0.485))]), box=2.0))
    m.add("Body", hull(paint, P([(h * 0.98, hood - 0.25, z(wind) - 0.3), (h * 0.98, belt - 0.3, z(back_)), (h * 0.90, hood, z(wind) - 0.1), (h * 0.90, belt, z(wind) + 0.45), (h * 0.90, belt, z(back_))]), box=0.8))
    m.add("Body", hull(sill, P([(h * 0.86, floor - 0.16, z(-0.44)), (h * 0.86, floor - 0.16, z(0.44)), (h * 0.95, floor + 0.16, z(-0.47)), (h * 0.95, floor + 0.16, z(0.47))]), box=0))
    t = h * tumble
    if rooftop:
        m.add("Body", hull("glass", P([(h * 0.88, belt - 0.02, z(wind) + 0.1), (h * 0.88, belt - 0.02, z(back_)), (t * 0.98, roof - 0.08, z(top0)), (t * 0.98, roof - 0.08, z(top1))]), box=1.0))
        m.add("Body", hull(pillars, P([(t, roof - 0.14, z(top0) - 0.05), (t, roof - 0.14, z(top1) + 0.05), (t * 0.88, roof, z(top0) + 0.15), (t * 0.88, roof, z(top1) - 0.12)]), box=0.9))
        for a, b in (((h * 0.90, belt, z(wind) + 0.05), (t, roof - 0.08, z(top0))), ((h * 0.90, belt, z(back_) + 0.05), (t, roof - 0.08, z(top1))), ((h * 0.92, belt, z((top0 + top1) / 2 + 0.02)), (t * 1.01, roof - 0.08, z((top0 + top1) / 2 + 0.02)))):
            for s in (1, -1):
                q = A((s, 1, 1))
                m.add("Body", limb(pillars, [A(a) * q + A((cx, 0, 0)), A(b) * q + A((cx, 0, 0))], (0.10, 0.13), n=4, sq=0.6, box=0))
    # wheels, dark wells behind them, arches over them
    for f, u in (("F", -wz[0]), ("B", wz[1])):
        for s, q in ((1, "R"), (-1, "L")):
            c = A((cx + s * (h - ww * 0.42), r, z(u)))
            m.add("Body", lathe("black", [(-0.05, r * 1.22), (0.02, r * 1.20)], n=14, R=rotm("z", 90), at=(cx + s * h * 0.985, r, z(u)), box=0) + ring(paint, (cx + s * h * 0.97, r, z(u)), r * 1.24, 0.09, n=14, axis=(1, 0, 0), w=0.28, arc=(86, 274)))
            wheel(m, "Wheel" + f + q, "Body", c, r, ww, spokes, turn=("Steer" + q) if f == "F" else None)
    return dict(h=h, z=z, cx=cx, P=P, t=t)


def face(m, C, y, nose=-0.49, lamps=(0.72, 0.42, 0.26), grille=(1.4, 0.34), bumper=True, chrome="chrome"):
    h, z, cx = C["h"], C["z"], C["cx"]
    f = z(nose)
    for s in (1, -1):
        m.add("Body", block(chrome, (cx + s * h * lamps[0], y, f - 0.02), (lamps[1] * 1.9 * 0.6 + 0.12, lamps[2] + 0.12, 0.14), 0.03, box=0) + block("lamp", (cx + s * h * lamps[0], y, f - 0.08), (lamps[1] * 1.9 * 0.6, lamps[2], 0.10), 0.03, box=0))
    if grille:
        m.add("Body", block("black", (cx, y - 0.05, f - 0.03), (grille[0], grille[1], 0.12), 0.03, box=0) + join([block(chrome, (cx, y - 0.05 + grille[1] * (i - 1) * 0.3, f - 0.10), (grille[0] * 0.94, 0.04, 0.04), 0, box=0) for i in range(3)]))
    if bumper:
        m.add("Body", hull(chrome if bumper is True else bumper, [(cx + s * h * x, y - 0.55 + dy, f + dz) for s in (1, -1) for x, dz in ((0.98, 0.25), (0.88, -0.18)) for dy in (-0.14, 0.14)], box=0.2) + block("plate_", (cx, y - 0.55, f - 0.21), (1.0, 0.26, 0.03), 0.01, box=0))


def rearend(m, C, y, tail_=0.49, lamps=(0.78, 0.5, 0.28), bumper=True):
    h, z, cx = C["h"], C["z"], C["cx"]
    f = z(tail_)
    for s in (1, -1):
        m.add("Body", block("tail", (cx + s * h * lamps[0], y, f + 0.03), (lamps[1], lamps[2], 0.12), 0.03, box=0))
    if bumper:
        m.add("Body", hull("chrome" if bumper is True else bumper, [(cx + s * h * x, y - 0.6 + dy, f + dz) for s in (1, -1) for x, dz in ((0.98, -0.25), (0.88, 0.18)) for dy in (-0.14, 0.14)], box=0.2) + block("plate_", (cx, y - 0.12, f + 0.05), (1.0, 0.26, 0.03), 0.01, box=0))


def inside(m, C, belt, seat=1.05, rows=((0.0, 1),), slot="seat", dashz=None):
    """seats, a dash and a wheel (the driver's seat is at x = 0, z = 0)"""
    cx = C["cx"]
    for z0, n in rows:
        for x in ((0, 2 * cx) if n else (cx,)):
            w = 1.35 if n else C["h"] * 1.5
            m.add("Body", block(slot, (x, seat - 0.12, z0 - 0.15), (w, 0.30, 1.5), 0.08, box=0) + block(slot, (x, seat + 0.85, z0 + 0.72), (w, 1.75, 0.30), 0.08, euler(x=10), box=0) + block(slot, (x, seat + 2.0, z0 + 0.95), (w * 0.5, 0.42, 0.24), 0.06, euler(x=10), box=0))
    d = C["z"](-0.2) if dashz is None else dashz
    m.add("Body", block("dash", (cx, belt - 0.15, d), (C["h"] * 1.66, 0.42, 0.55), 0.08, box=0))
    m.joint("Wheel", "Body", (0, belt - 0.05, d + 0.55))
    m.add("Wheel", ring("black", (0, belt - 0.05, d + 0.55), 0.46, 0.055, n=12, axis=(0, 0.45, 1)) + both(limb("black", [(0, belt - 0.05, d + 0.55), (0.44, belt - 0.05, d + 0.55)], 0.05, n=4, box=0)) + limb("black", [(0, belt - 0.05, d + 0.55), (0, belt - 0.25, d + 0.15)], 0.07, n=5, box=0))


def mirrors(m, C, y, u, slot="paint"):
    for s in (1, -1):
        p = A((C["cx"] + s * C["h"] * 0.96, y, C["z"](u)))
        m.add("Body", limb("black", [p, p + A((s * 0.22, 0.10, 0))], 0.05, n=4, box=0) + hull(slot, [p + A((s * (0.18 + 0.42 * a), 0.02 + 0.30 * b, -0.10 + 0.20 * c)) for a in (0, 1) for b in (0, 1) for c in (0, 1)], box=0))


def handles(m, C, y, us):
    for u in us:
        for s in (1, -1):
            x = C["cx"] + s * (C["h"] * 0.995)
            m.add("Body", block("chrome", (x, y, C["z"](u)), (0.08, 0.09, 0.42), 0.02, box=0) + block("black", (x, y - 0.55, C["z"](u + 0.045)), (0.02, 1.35, 0.03), 0, box=0))


@design("ride_hatchback")
def _(k):
    m = ride(k, (2, 2, 4), 2.0, paint=(142, 168, 186), rust=(150, 96, 66), door=(196, 186, 164), stick=(240, 200, 90), box1=(176, 132, 86), box2=(110, 132, 150))
    C = car(m, 11.4, 5.3, 0.75, 2.35, 2.55, 4.55, 0.95, 2.05, 2.5, -0.23, 0.43, -0.12, 0.34, spokes=0)
    face(m, C, 1.85, lamps=(0.72, 0.62, 0.42), grille=(1.7, 0.34))
    rearend(m, C, 1.95, lamps=(0.84, 0.42, 0.62))
    inside(m, C, 2.5, rows=((0, 1), (3.0, 0)))
    mirrors(m, C, 2.5, -0.17)
    handles(m, C, 2.15, (0.06, 0.26))
    h, z, cx = C["h"], C["z"], C["cx"]
    # nobody's first car: one door from another, rust, a roof rack piled with somebody's move
    m.add("Body", plate("door", [(-1.45, 0.95), (1.25, 0.95), (1.35, 2.42), (-1.20, 2.42)], (cx + h * 0.985, 0, z(-0.02)), (0, 0, 1), (0, 1, 0), 0.03, 0.03, box=0) + rock("rust", (cx - h * 0.95, 1.25, z(0.24)), (0.08, 0.24, 0.5), 3, 2.4, 0.2, box=0) + rock("rust", (cx + h * 0.94, 1.15, z(-0.42)), (0.08, 0.2, 0.4), 5, 2.4, 0.2, box=0))
    r_ = 4.55
    m.add("Body", both(tube("black", (1.55, r_ + 0.22, z(-0.10)), (1.55, r_ + 0.22, z(0.32)), r=0.05, box=0)).move(cx, 0, 0) + join([tube("black", (cx - 1.6, r_ + 0.20, z(u)), (cx + 1.6, r_ + 0.20, z(u)), r=0.05, box=0) for u in (-0.08, 0.10, 0.28)]) + block("box1", (cx - 0.55, r_ + 0.72, z(0.02)), (1.7, 0.95, 1.6), 0.06, euler(y=5), box=0.7) + block("box2", (cx + 0.85, r_ + 0.60, z(0.10)), (1.0, 0.72, 2.0), 0.10, euler(y=-4), box=0.4) + limb("stick", [(cx - 1.4, r_ + 0.42, z(0.22)), (cx + 1.3, r_ + 0.42, z(0.25))], 0.24, n=8, sq=0, box=0.3) + both(limb("black", [(1.65, r_ + 0.25, z(0.03)), (0.9, r_ + 1.22, z(0.03)), (0, r_ + 1.24, z(0.03))], 0.035, n=4, box=0)).move(cx, 0, 0))
    m.add("Body", limb("black", [(cx - h * 0.7, 2.4, z(-0.30)), (cx - h * 0.72, 4.2, z(-0.26))], 0.03, n=4, box=0) + gem("stick", (cx - h * 0.72, 4.3, z(-0.26)), 0.14, 0.24, n=6, box=0))
    return m


@design("ride_van")
def _(k):
    m = ride(k, (2, 2, 4), 2.0, paint=(96, 106, 92), armour=(70, 76, 72), trim=(224, 166, 62), glow=(160, 224, 255), steel=(150, 154, 160), canvas=(120, 112, 88))
    C = car(m, 14.6, 6.3, 1.05, 3.25, 3.45, 6.55, 1.25, 2.75, 3.4, -0.31, 0.475, -0.24, 0.47, ww=0.85, tumble=0.94, wz=(0.33, 0.30), spokes=6, cx=1.35, cz=1.6, sill="armour")
    h, z, cx, P = C["h"], C["z"], C["cx"], C["P"]
    # plate over the glass, slits to look through; a ram; a searchlight and a hatch on the roof
    m.add("Body", hull("paint", P([(h * 0.97, 3.3, z(-0.02)), (h * 0.97, 3.3, z(0.485)), (h * 0.93, 6.45, z(0.0)), (h * 0.93, 6.45, z(0.48))]), box=1.4))
    for s in (1, -1):
        x = cx + s * h * 0.975
        for i in range(3):
            m.add("Body", plate("armour", [(-1.0, -0.55), (1.0, -0.55), (1.0, 0.45), (0.75, 0.7), (-0.75, 0.7), (-1.0, 0.45)], (x, 4.9, z(0.09 + 0.15 * i)), (0, 0, 1), (-s * 0.06, 1, 0), 0.10, 0.06, box=0.1) + block("glow", (x + s * 0.07, 5.05, z(0.09 + 0.15 * i)), (0.06, 0.20, 1.2), 0.01, box=0) + join([blob("steel", (x + s * 0.10, 4.55 + 0.9 * a, z(0.09 + 0.15 * i) + b), 0.07, seg=(3, 5), box=0) for a in (0, 1) for b in (-0.78, 0.78)]))
        m.add("Body", plate("armour", [(-3.6, 1.15), (3.4, 1.15), (3.2, 2.85), (-3.3, 2.85)], (cx + s * h * 0.995, 0, z(0.02)), (0, 0, 1), (0, 1, 0), 0.10, 0.08, edge="trim", edge_w=0.10, box=0.2))
        m.add("Body", limb("steel", [(cx + s * h * 0.95, 1.0, z(-0.13)), (cx + s * h * 1.10, 0.95, z(-0.10)), (cx + s * h * 1.10, 0.95, z(0.14)), (cx + s * h * 0.95, 1.0, z(0.17))], 0.10, n=5, box=0))
    f = z(-0.49)
    m.add("Body", join([limb("steel", [(cx + x, 0.95, f - 0.55), (cx + x, 2.55, f - 0.62), (cx + x * 0.92, 3.1, f - 0.1)], 0.13, n=6, box=0.1) for x in (-1.9, -0.65, 0.65, 1.9)]) + join([limb("steel", [(cx - 2.6, y, f - q), (cx + 2.6, y, f - q)], 0.15, n=6, box=0.3) for y, q in ((1.0, 0.55), (2.4, 0.62))]) + join([spike("trim", (cx + x, 1.0, f - 0.6), (cx + x, 0.95, f - 1.25), 0.22, n=4, box=0) for x in (-2.2, -1.1, 0, 1.1, 2.2)]))
    face(m, C, 2.35, lamps=(0.76, 0.7, 0.45), grille=(2.4, 0.6), bumper="armour")
    rearend(m, C, 2.6, lamps=(0.86, 0.35, 0.7), bumper="armour")
    m.add("Body", both(plate("armour", [(0.08, 1.4), (2.6, 1.4), (2.5, 6.0), (0.08, 6.0)], (0, 0, z(0.492)), (1, 0, 0), (0, 1, -0.01), 0.08, 0.06, box=0) + block("steel", (0.35, 3.5, z(0.50) + 0.1), (0.12, 0.8, 0.12), 0.02, box=0)).move(cx, 0, 0))
    m.add("Body", block("armour", (cx, 6.72, z(0.24)), (4.6, 0.30, 5.6), 0.10, box=0.5) + join([limb("canvas", [(cx - 1.7, 7.15, z(0.10 + 0.11 * i)), (cx + 1.7, 7.15, z(0.10 + 0.11 * i))], 0.36, n=8, sq=0, box=0.4) for i in range(3)]))
    m.joint("Look", "Body", (cx, 6.9, z(-0.12)))
    m.add("Look", limb("steel", [(cx, 6.5, z(-0.12)), (cx, 7.0, z(-0.12))], 0.14, n=6, box=0) + lathe("armour", [(0, 0.35), (0.65, 0.52)], n=10, R=rotm("x", -90), at=(cx, 7.3, z(-0.12) + 0.3), box=0.3) + lathe("lamp", [(0.60, 0.46), (0.70, 0.40)], n=10, R=rotm("x", -90), at=(cx, 7.3, z(-0.12) + 0.3), box=0))
    inside(m, C, 3.4, seat=1.9, rows=((0, 1),), dashz=z(-0.24))
    mirrors(m, C, 3.7, -0.24, "armour")
    return m


@design("ride_sports")
def _(k):
    m = ride(k, (2, 2, 4), 2.0, paint=(212, 48, 44), paint2=(150, 28, 34), stripe=(246, 236, 220), seat=(236, 214, 180), trim=(246, 236, 220), hub=(226, 206, 140))
    C = car(m, 13.4, 6.0, 0.62, 1.95, 2.05, 3.6, 0.98, 1.45, 2.05, -0.10, 0.20, 0, 0, rooftop=False, ww=0.80, cx=1.25, cz=-0.2, wz=(0.315, 0.315), spokes=10, sill="black")
    h, z, cx, P = C["h"], C["z"], C["cx"], C["P"]
    # open to the sky: a raked screen, two humps behind the heads, a wing at the back
    m.add("Body", hull("glass", [(cx + s * x, y, q) for s in (1, -1) for x, y, q in ((h * 0.84, 2.0, z(-0.13)), (h * 0.84, 2.0, z(-0.12)), (h * 0.70, 3.05, z(-0.055)), (h * 0.70, 3.05, z(-0.048)))], box=0.2) + limb("paint", [(cx - h * 0.86, 1.95, z(-0.13)), (cx - h * 0.71, 3.08, z(-0.052)), (cx + h * 0.71, 3.08, z(-0.052)), (cx + h * 0.86, 1.95, z(-0.13))], 0.075, n=5, box=0))
    m.add("Body", block("black", (cx, 1.98, z(0.045)), (h * 1.66, 0.20, 2.7), 0.05, box=0))
    for x in (0, 2 * cx):
        m.add("Body", hull("paint", [(x + s * a, y, q) for s in (1, -1) for a, y, q in ((0.72, 2.0, z(0.155)), (0.55, 2.75, z(0.165)), (0.45, 2.70, z(0.21)), (0.5, 2.0, z(0.40)), (0.72, 1.95, z(0.30)))], box=0.4))
    for s in (1, -1):  # (haunches over the wheels, a scoop in each flank)
        m.add("Body", hull("paint", [(cx + s * (h * a), y, z(u)) for a, y, u in ((0.72, 1.75, -0.47), (1.0, 1.35, -0.44), (0.80, 2.22, -0.31), (1.02, 1.75, -0.31), (0.86, 1.95, -0.13), (1.0, 1.55, -0.14))], box=0.3) + hull("paint", [(cx + s * (h * a), y, z(u)) for a, y, u in ((0.72, 2.0, 0.10), (1.01, 1.55, 0.13), (0.78, 2.62, 0.30), (1.04, 1.95, 0.32), (0.80, 2.15, 0.47), (1.0, 1.45, 0.47))], box=0.4) + hull("black", [(cx + s * h * a, y, z(u)) for a, y, u in ((1.012, 1.05, 0.02), (1.012, 1.45, 0.06), (1.012, 1.70, 0.19), (1.012, 0.95, 0.16), (0.95, 1.2, 0.1))], box=0) + limb("paint", [(cx + s * h * 0.62, 2.1, z(0.44)), (cx + s * h * 0.66, 2.95, z(0.465))], (0.07, 0.16), n=4, box=0))
        m.add("Body", block("stripe", (cx + s * 0.42, 1.0, 0), (0.42, 0.04, 1), 0, box=0).scale(1, 1, 4.4).turn(rotm("x", 4.6)).move(0, 0.93, z(-0.31)))
        m.add("Body", hull("lamp", [(cx + s * h * a, y, z(u)) for a, y, u in ((0.52, 1.52, -0.487), (0.86, 1.62, -0.468), (0.84, 1.98, -0.405), (0.62, 1.86, -0.425))], box=0))
    m.add("Body", hull("paint", [(cx + s * h * 0.98, y, z(u)) for s in (1, -1) for y, u in ((2.92, 0.44), (3.0, 0.50), (3.06, 0.50), (3.02, 0.44))], box=0.4) + block("black", (cx, 1.05, z(-0.492)), (3.4, 0.42, 0.16), 0.05, box=0) + hull("black", [(cx + s * h * a, y, z(u)) for s in (1, -1) for a, y, u in ((0.98, 0.52, -0.47), (0.86, 0.52, -0.512), (0.86, 0.64, -0.512), (0.98, 0.64, -0.47))], box=0))
    rearend(m, C, 1.62, lamps=(0.62, 1.4, 0.17), bumper=None)
    m.add("Body", block("black", (cx, 0.95, z(0.49)), (4.2, 0.5, 0.2), 0.04, box=0) + both(join([lathe("chrome", [(0, 0.17), (0.35, 0.19), (0.36, 0.12)], n=9, R=rotm("x", 90), at=(x, 0.85, z(0.485)), box=0) for x in (0.45, 0.88)])).move(cx, 0, 0) + block("plate_", (cx, 1.25, z(0.50)), (1.0, 0.26, 0.05), 0.01, box=0))
    inside(m, C, 2.05, seat=1.0, rows=((0, 1),), dashz=z(-0.09))
    mirrors(m, C, 2.05, -0.085)
    return m


@design("ride_limo")
def _(k):
    m = ride(k, (2, 2, 4), 2.0, glass=0.35, paint=(40, 44, 58), trim=(224, 190, 118), chrome=(228, 200, 136), hub=(228, 200, 136), seat=(150, 60, 60), glass_=(70, 84, 100), flag=(196, 54, 60), flag2=(246, 226, 160))
    C = car(m, 20.5, 5.8, 0.75, 2.55, 2.75, 4.65, 1.08, 2.3, 2.7, -0.265, 0.36, -0.215, 0.325, ww=0.66, spokes=12, cz=3.3, cx=1.2, wz=(0.375, 0.335))
    h, z, cx = C["h"], C["z"], C["cx"]
    face(m, C, 1.95, lamps=(0.76, 0.6, 0.45), grille=None)
    f = z(-0.49)
    # a temple of a grille, wings on it, flags on the wings; gold all the way down both sides
    m.add("Body", hull("chrome", [(cx + s * x, y, f + q) for s in (1, -1) for x, y, q in ((0.85, 1.35, -0.12), (0.85, 2.55, -0.10), (0.75, 1.35, 0.2), (0.75, 2.6, 0.3))] + [(cx, 2.88, f - 0.06)], box=0.3) + block("black", (cx, 1.92, f - 0.10), (1.45, 1.05, 0.12), 0.02, box=0) + join([block("chrome", (cx + x, 1.92, f - 0.16), (0.07, 1.05, 0.06), 0, box=0) for x in (-0.6, -0.36, -0.12, 0.12, 0.36, 0.6)]) + both(tuft("chrome", (0, 2.95, f + 0.05), (1, 0.65, 0.5), 0.62, 0.2, 0.1, thick=0.2)).move(cx, 0, 0) + spike("chrome", (cx, 2.85, f), (cx, 3.35, f + 0.05), 0.09, n=5, box=0))
    for s in (1, -1):
        p = A((cx + s * h * 0.80, 2.45, z(-0.44)))
        m.joint("SwayR" if s > 0 else "SwayL", "Body", p + A((0, 0.9, 0)))
        m.add("Body", limb("chrome", [p, p + A((0, 1.15, 0))], 0.035, n=4, box=0))
        m.add("SwayR" if s > 0 else "SwayL", plate("flag", [(0, 0), (1.05, -0.05), (0.85, -0.28), (1.05, -0.55), (0, -0.55)], p + A((0, 1.1, 0)), (0, 0, 1), (0, 1, 0), 0.02, 0.01, edge="flag2", box=0))
        m.add("Body", block("chrome", (cx + s * h * 1.0, 1.75, z(0.03)), (0.07, 0.10, 14.6), 0.01, box=0) + block("chrome", (cx + s * h * 0.90, 2.80, z(0.05)), (0.08, 0.07, 12.2), 0.01, box=0))
    rearend(m, C, 2.15, lamps=(0.84, 0.32, 0.75))
    inside(m, C, 2.7, rows=((0, 1), (5.2, 0), (8.8, 0)), dashz=z(-0.235))
    m.add("Body", block("wood", (cx, 2.0, 3.4), (h * 1.5, 1.4, 0.35), 0.04, box=0) + block("wood", (cx + 1.6, 1.8, 7.0), (0.9, 1.2, 1.6), 0.06, box=0) + join([lathe("lamp" if i % 2 else "trim", [(0, 0.10), (0.35, 0.10), (0.45, 0.04), (0.62, 0.04)], n=6, at=(cx + 1.6, 2.4, 6.5 + 0.35 * i), box=0) for i in range(4)]))
    mirrors(m, C, 2.7, -0.225)
    handles(m, C, 2.35, (-0.10, 0.08, 0.26))
    return m


@design("ride_heli")
def _(k):
    m = ride(k, (2, 2, 4), 2.0, paint=(52, 62, 86), belly=(224, 224, 230), trim=(232, 200, 120), blade=(66, 70, 80), glass=(120, 170, 196), red=(230, 70, 60))
    m.glow |= {"red"}
    cx = 1.0
    m.joint("Body", None, (cx, 3.6, 1.2))
    c = lambda x, y, z: A((cx + x, y, z))  # noqa: E731
    # a drop of a cabin, all glass in front; a boom to a fin; skids
    m.add("Body", limb("paint", [c(0, 3.6, 5.6), c(0, 3.65, 4.0), c(0, 3.45, 1.5), c(0, 3.2, -1.2)], [(0.9, 0.95), (2.0, 1.9), (2.45, 2.25), (2.30, 2.00)], n=12, sq=0.18, cap=(0.5, 0.0), mid=1, box=2.0))
    m.add("Body", limb("glass", [c(0, 3.2, -1.1), c(0, 3.05, -2.3), c(0, 2.6, -3.6)], [(2.28, 1.98), (2.0, 1.75), (0.9, 0.80)], n=12, sq=0.18, cap=(0.0, 0.5), mid=1, box=1.0) + limb("paint", [c(0, 5.15, -1.1), c(0, 4.72, -2.35), c(0, 3.42, -3.75), c(0, 2.4, -4.0)], (0.09, 0.07), n=4, mid=1, box=0) + both(limb("paint", [A((2.2, 3.3, -1.1)), A((1.98, 3.1, -2.35)), A((0.85, 2.62, -3.7)), A((0, 2.55, -4.0))], (0.07, 0.09), n=4, mid=1, box=0)).move(cx, 0, 0) + limb("belly", [c(0, 1.65, 4.2), c(0, 1.35, 1.0), c(0, 1.55, -2.2)], [(0.9, 0.3), (1.6, 0.35), (1.0, 0.25)], n=8, sq=0.2, mid=1, box=0))
    m.add("Body", both(limb("trim", [A((2.05, 2.5, 4.4)), A((2.47, 2.6, 1.6)), A((2.28, 2.5, -1.0))], (0.03, 0.13), n=4, mid=1, box=0) + plate("glass", [(-1.0, -0.75), (0.9, -0.75), (0.75, 0.7), (-0.8, 0.7)], A((2.40, 3.85, 0.9)), (0, 0, 1), (-0.22, 1, 0), 0.03, 0.05, box=0) + block("trim", (2.46, 2.75, 0.2), (0.06, 0.08, 0.4), 0.01, box=0)).move(cx, 0, 0))
    m.add("Body", limb("paint", [c(0, 4.0, 5.2), c(0, 4.35, 8.2), c(0, 4.7, 11.6)], [(0.85, 0.85), (0.52, 0.52), (0.30, 0.32)], n=8, sq=0.1, box=1.2) + plate("paint", [(0, 0), (1.3, 0.1), (2.3, 2.6), (1.5, 2.7), (0.5, 1.0)], c(0, 4.7, 10.2), (0, 0, 1), (0, 1, 0), 0.12, 0.10, edge="trim", box=0.6) + plate("paint", [(-1.7, 0), (1.7, 0), (1.5, 0.8), (-1.5, 0.8)], c(0, 4.55, 9.4), (1, 0, 0), (0, 0, 1), 0.06, 0.05, edge="trim", box=0.3) + band("trim", c(0, 4.25, 7.3), 0.64, 0.64, 0.35, 0.04, n=9, sq=0, R=rotm("x", 90), box=0) + blob("red", c(0, 7.45, 12.0), 0.16, seg=(4, 6), box=0) + blob("red", c(0, 1.2, 1.2), 0.16, seg=(4, 6), box=0))
    m.add("Body", hull("paint", [c(s * x, y, z) for s in (1, -1) for x, y, z in ((1.0, 5.4, -0.1), (0.7, 6.15, 0.5), (0.7, 6.15, 2.6), (1.0, 5.3, 4.2), (0.6, 5.3, 4.6))], box=0.8) + both(lathe("blade", [(0, 0.36), (0.5, 0.42), (0.55, 0.28)], n=8, R=rotm("x", 90), at=(0.7, 5.75, 3.0), box=0)).move(cx, 0, 0) + limb("blade", [c(0, 6.0, 1.4), c(0, 7.0, 1.4)], 0.17, n=7, box=0.2))
    for s in (1, -1):
        m.add("Body", limb("blade", [c(s * 2.05, 1.15, -3.4), c(s * 2.05, 0.65, -2.7), c(s * 2.05, 0.60, 0.5), c(s * 2.05, 0.60, 4.0)], 0.12, n=6, box=0.4) + join([limb("blade", [c(s * 1.35, 1.75, z), c(s * 2.05, 0.65, z)], 0.10, n=5, box=0) for z in (-1.2, 2.7)]) + block("blade", c(s * 2.0, 1.0, 0.8), (0.55, 0.08, 1.9), 0.02, box=0))
    p = c(0, 7.0, 1.4)
    m.joint("Rotor", "Body", p)
    m.add("Rotor", blob("trim", p, (0.42, 0.24, 0.42), seg=(4, 8), box=0) + join([(limb("blade", [(0.2, 0, 0), (1.4, 0, 0)], (0.10, 0.12), n=5, box=0) + hull("blade", [(1.2, y, z) for y in (-0.04, 0.05) for z in (-0.26, 0.30)] + [(9.6, y, z) for y in (0.10, 0.16) for z in (-0.24, 0.24)], box=0.5) + hull("trim", [(9.0, y, z) for y in (0.06, 0.19) for z in (-0.27, 0.27)] + [(9.65, y, z) for y in (0.08, 0.19) for z in (-0.27, 0.27)], box=0)).turn(rotm("y", 90 * i)).move(p) for i in range(4)]))
    q = c(0.45, 6.6, 11.9)
    m.joint("RotorT", "Body", q)
    m.add("RotorT", limb("trim", [q - A((0.35, 0, 0)), q + A((0.12, 0, 0))], 0.12, n=6, box=0) + join([hull("blade", [q + A((x, cs(120 * i) * r + sn(120 * i) * w, sn(120 * i) * r - cs(120 * i) * w)) for x in (-0.03, 0.03) for r, w in ((0.1, 0.10), (0.1, -0.10), (1.45, 0.14), (1.45, -0.14))], box=0.1) for i in range(3)]))
    C = dict(cx=cx, h=2.0, z=lambda u: u)
    for x in (0, 2 * cx):
        m.add("Body", block("seat", (x, 1.95, 0.0), (1.35, 0.30, 1.5), 0.08, box=0) + block("seat", (x, 2.9, 0.85), (1.35, 1.75, 0.28), 0.08, euler(x=8), box=0))
    m.add("Body", block("dash", c(0, 2.75, -2.3), (2.4, 0.6, 0.6), 0.1, box=0))
    m.joint("Look", "Body", c(0, 1.3, -2.2))
    m.add("Look", lathe("blade", [(0, 0.28), (0.45, 0.40)], n=9, R=rotm("x", -115), at=c(0, 1.25, -2.0), box=0) + lathe("lamp", [(0.42, 0.36), (0.50, 0.28)], n=9, R=rotm("x", -115), at=c(0, 1.25, -2.0), box=0))
    return m


# ── the summoner's beasts ────────────────────────────────────────────────────
def saddle(m, slot="leather", trim="trim", cl="cloth", k=1.0, z=0.15):
    from mk_fam_beasts import over
    F = m.F
    for s in (1, -1):
        T = [over(m, q, s * 20, 0.05) for q in (z - 0.75 * k, z - 0.25 * k, z + 0.25 * k, z + 0.75 * k)]
        m.add("Body", cloth(cl, T, 1.35 * k, 0.12, 0.10, out=(s, 0, 0), trim=trim, trim_h=0.16, rows=2), gear=True)
        a = [over(m, z, s * q, 0.10) for q in (30, 75, 115)]
        m.add("Body", limb(slot, a, (0.10, 0.05), n=4, box=0, ref=(0, 0, 1)) + ring(trim, a[2] - A((0, 0.18, 0)), 0.17, 0.035, n=8, axis=(1, 0, 0)), gear=True)
    t = over(m, z, 0, 0.04)
    m.add("Body", hull(slot, [t + A((s * x, y, q)) for s in (1, -1) for x, y, q in ((0.52, -0.10, -0.60), (0.55, -0.12, 0.60), (0.22, 0.16, -0.62), (0.34, 0.14, 0.40), (0.30, 0.36, 0.72), (0.12, 0.42, -0.72))], box=0.4) + blob(trim, t + A((0, 0.46, -0.72)), (0.11, 0.13, 0.11), seg=(4, 7), box=0), gear=True)
    F["seat"] = t
    return m


def reins(m, slot="leather"):
    F = m.F
    c, r = F["headc"], F["headr"]
    t = F["seat"] + A((0, 0.75, -0.75))
    m.add("Head", band("trim", c + A((0, -0.22 * r, -1.1 * r)), 0.46 * r, 0.50 * r, 0.13, 0.05, n=8, sq=0, R=rotm("x", 70), box=0) + both(limb(slot, [c + A((0.44 * r, -0.15 * r, -1.0 * r)), c + A((0.72 * r, 0.25 * r, 0.0)), c + A((0.45 * r, 0.75 * r, 0.35 * r))], 0.045, n=4, box=0)), gear=True)
    m.add("Neck", both(limb(slot, [c + A((0.46 * r, -0.2 * r, -0.95 * r)), lerp(c, t, 0.5) + A((0.42, -0.25, 0)), t + A((0.14, 0, 0))], 0.035, n=4, mid=1, box=0)), gear=True)
    return m


@design("mount_stag")
def _(k):
    from mk_fam_kin1 import deer, rack
    m = deer(k, 1.30, 1.30, L=2.7, leg=2.05, hs=0.44, skin=(226, 222, 210), skin2=(250, 246, 236), horn=(170, 230, 255), glow=(159, 224, 255), rune=(159, 224, 255), hair=(200, 232, 250), cloth=(60, 96, 140), trim=(206, 180, 110), leather=(120, 84, 58), hoof=(90, 130, 160))
    m.glow |= {"horn", "rune"}
    rack(m, 4, 1.05, 1.35, r=0.11)
    F = m.F
    # a mane and fetlocks of mana
    for i in range(6):
        p = lerp(F["head"], F["headc"], 0.08 + 0.17 * i) + A((0, 0.05, 0.30 - 0.02 * i))
        m.add("Neck", tuft("hair", p, (0, 0.35, 1), 0.85 - 0.06 * i, 0.34, 0.5, thick=0.5))
    for i in range(3):
        m.add("Tail", tuft("hair", F["tail"], (0.22 * (i - 1), -0.1, 1), 1.5, 0.30, 0.5, thick=0.5))
    saddle(m)
    reins(m)
    from mk_fam_beasts import over
    for s in (1, -1):
        m.add("Body", limb("rune", [over(m, z, s * a, 0.02) for z, a in ((-1.15, 45), (-1.0, 85), (-0.80, 60), (-0.72, 95))], [0.03, 0.06, 0.06, 0.01], n=4, sq=0, box=0) + limb("rune", [over(m, z, s * a, 0.02) for z, a in ((0.95, 50), (1.05, 85), (1.2, 60))], [0.03, 0.06, 0.01], n=4, sq=0, box=0))
    m.scaled(1.18)
    m.root, m.rootY = (2, 2, 4), 2.6
    return m


@design("mount_royal_stag")
def _(k):
    from mk_fam_kin1 import deer, rack
    m = deer(k, 1.45, 1.55, L=2.9, leg=2.2, hs=0.46, skin=(246, 238, 218), skin2=(255, 252, 244), horn=(255, 214, 120), glow=(255, 233, 160), rune=(255, 226, 140), hair=(255, 236, 190), cloth=(150, 40, 62), trim=(244, 204, 110), leather=(110, 60, 50), hoof=(230, 190, 100), metal=(244, 204, 110), fire=(255, 226, 150))
    m.glow |= {"rune", "fire"}
    t, P = rack(m, 6, 1.35, 1.75, r=0.13)
    F = m.F
    c, r = F["headc"], F["headr"]
    # a crown of light between the antlers, gold plate on the breast and brow, a train of silk
    o = A((0, P[2][1] + 0.30, P[2][2]))
    m.joint("Whirl1", "Head", o)
    m.add("Whirl1", ring("trim", o, 0.62, 0.07, n=18, axis=(0, 0.2, 1), box=0.3) + join([gem("fire", o + A((sn(45 * i) * 0.86, cs(45 * i) * 0.86, 0)), 0.11, 0.55, 0.08, n=4, R=rotm("z", -45 * i), box=0) for i in range(8)]) + gem("fire", o, 0.22, 0.42, n=6, box=0.2), gear=True)
    m.add("Head", plate("trim", [(-0.42 * r, 0.6 * r), (0.42 * r, 0.6 * r), (0.26 * r, -0.6 * r), (0, -1.1 * r), (-0.26 * r, -0.6 * r)], c + A((0, 0.55 * r, -0.62 * r)), (-1, 0, 0), (0, 0.62, 0.78), 0.05, 0.05, box=0) + gem("fire", c + A((0, 0.72 * r, -0.72 * r)), 0.10, 0.22, n=5, box=0), gear=True)
    for i in range(7):
        p = lerp(F["head"], c, 0.05 + 0.15 * i) + A((0, 0.05, 0.34 - 0.02 * i))
        m.add("Neck", tuft("hair", p, (0, 0.4, 1), 1.1 - 0.06 * i, 0.40, 0.5, thick=0.5))
    for i in range(5):
        m.add("Tail", tuft("hair", F["tail"], (0.2 * (i - 2), -0.1 + 0.1 * (i % 2), 1), 2.0, 0.32, 0.5, thick=0.5))
    m.add("Neck", band("trim", F["head"] + A((0, 0.30, -0.05)), 0.52, 0.58, 0.30, 0.07, n=10, sq=0, R=rotm("x", 14), box=0) + gem("fire", F["head"] + A((0, 0.05, -0.72)), 0.20, 0.42, n=6, box=0.1), gear=True)
    saddle(m, k=1.12)
    reins(m)
    from mk_fam_beasts import over
    for s in (1, -1):
        T = [over(m, q, s * 32, 0.05) for q in (0.95, 1.2, 1.4)]
        m.add("Body", cloth("cloth", T, 1.5, 0.25, 0.1, out=(s, 0, 0.4), trim="trim", trim_h=0.16, rows=2), gear=True)
        g = join([tuft("fire", over(m, 0.95, s * 40, 0.1) + A((0, 0.1 * q, 0.15 * q)), (s * 0.9, 0.8 - 0.35 * q, 0.9), 1.9 - 0.3 * q, 0.36, 0.15, thick=0.1) for q in range(3)])
        m.add("Body", g, gear=True)
    m.scaled(1.20)
    m.root, m.rootY = (2, 2, 4), 2.7
    return m
