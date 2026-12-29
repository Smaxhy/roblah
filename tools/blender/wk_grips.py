"""WEAPON KIT, GRIPS OF THEIR OWN: what the best (S) weapons are held by. A dozen ways a handle can
be made, each in the weapon's own colours, and which weapon has which (OWN). wk_families.put_grip
and shaft ask here first; a weapon that isn't listed has the wrapped black grip with rings.

A way: fn(d, y0, y1, r): the handle from y0 to y1, about r thick (the fist closes on it)."""

import math

import numpy as np

from wk_core import *  # noqa: F401,F403


def _lathe(d, g, prof, n=8, **kw):
    d.add(g, lathe(prof, n, kw.pop("turn", 0.5)), **kw)


def _out(v, f):
    """an open skin round the handle: every face turned away from its middle"""
    a = np.array(v)
    return Geo(v, [q if normal(a[q])[0] * a[q].mean(0)[0] + normal(a[q])[2] * a[q].mean(0)[2] > 0 else q[::-1] for q in f])


def _ends(d, y0, y1, r, k=1.25, h=0.035, n=6, g="cap"):
    for y in (y0 + h, y1 - h):
        _lathe(d, g, [(y - h, r * 1.02), (y - h * 0.4, r * k), (y + h * 0.4, r * k), (y + h, r * 1.02)], n)


def scales(d, y0, y1, r):
    """rows of lapped scales, points down"""
    L = y1 - y0
    _lathe(d, "dark", [(y0, r * 0.86), (y1, r * 0.86)], 8)
    rows = max(4, round(L / 0.15))
    for k in range(rows):
        y = y1 - L * k / rows
        h = L / rows * 1.45
        n = 6
        for i in range(n):
            a = 2 * math.pi * (i + 0.5 * (k % 2)) / n
            w = 2 * math.pi / n * 0.52
            p = lambda q, rr, yy: [rr * math.cos(a + q), yy, rr * math.sin(a + q)]
            v = [p(-w, r * 0.9, y), p(w, r * 0.9, y), p(w * 0.8, r * 1.02, y - h * 0.55), p(0, r * 1.16, y - h), p(-w * 0.8, r * 1.02, y - h * 0.55), p(0, r * 1.12, y - h * 0.4)]
            d.add("grip" if k % 3 else "dark", _out(v, [[0, 5, 1], [1, 5, 2], [2, 5, 3], [3, 5, 4], [4, 5, 0]]), tone=1.0 + 0.5 * (k % 2))


def bone(d, y0, y1, r):
    """a length of spine: knuckle, waist, knuckle"""
    L = y1 - y0
    n = max(3, round(L / 0.2))
    h = L / n
    prof = []
    for k in range(n):
        y = y0 + h * k
        prof += [(y + h * 0.06, r * 0.74), (y + h * 0.3, r * 1.14), (y + h * 0.66, r * 1.08), (y + h * 0.94, r * 0.72)]
    _lathe(d, "edge", prof, 7, tone=0.9)
    for k in range(n):
        y = y0 + h * (k + 0.5)
        for s in (1, -1):
            d.add("edge", horn([(0, y, r * 0.8 * s), (0, y - 0.01, r * 1.35 * s), (0, y - h * 0.4, r * 1.7 * s)], [h * 0.42, h * 0.3, 0.004], 0.05), tone=0.95)
    for k in range(1, n):
        _lathe(d, "glow", [(y0 + h * k - 0.018, r * 0.86), (y0 + h * k + 0.018, r * 0.86)], 7)


def cord(d, y0, y1, r):
    """pale skin under a crossed, twisted cord"""
    L = y1 - y0
    _lathe(d, "edge", [(y0, r * 0.93), (y1, r * 0.93)], 8, tone=0.92)
    turns = L / 0.3
    m = int(turns * 7)
    for s in (1, -1):
        path = [(r * 1.0 * math.cos(s * 2 * math.pi * turns * i / m), y0 + 0.03 + (L - 0.06) * i / m, r * 1.0 * math.sin(s * 2 * math.pi * turns * i / m)) for i in range(m + 1)]
        d.add("grip", tube(path, 0.034, 4, sq=(0.6, 1.25)), tone=1.15 if s > 0 else 0.95)
    _ends(d, y0, y1, r, 1.2, 0.03, 8)


def flute(d, y0, y1, r):
    """a fluted column turned on itself, a fine wire in each groove"""
    L = y1 - y0
    n, m, tw = 6, max(5, round(L / 0.13)), 1.9 * L
    rings = []
    for k in range(m + 1):
        u = k / m
        rr = r * (0.98 + 0.12 * math.sin(math.pi * u))
        rings.append([[rr * q * math.cos(a), y0 + L * u, rr * q * math.sin(a)] for q, a in [((1.12 if i % 2 == 0 else 0.86), math.pi * i / n + tw * u) for i in range(2 * n)]])
    d.add("grip", loft(rings), tone=1.1)
    for i in range(0, n, 2):
        path = []
        for k in range(m + 1):
            u = k / m
            a = math.pi * (2 * i + 1) / n + tw * u
            rr = r * (0.98 + 0.12 * math.sin(math.pi * u)) * 0.93
            path.append((rr * math.cos(a), y0 + L * u, rr * math.sin(a)))
        d.add("cap", tube(path, 0.017, 3))
    _ends(d, y0, y1, r, 1.3, 0.04, 8)


def crystal(d, y0, y1, r):
    """one long dark crystal, cut on the slant, its seams lit"""
    L = y1 - y0
    n = 5
    rings = []
    for k, (u, q) in enumerate(((0, 0.9), (0.16, 1.16), (0.42, 0.96), (0.58, 1.12), (0.84, 0.98), (1, 0.9))):
        rings.append(ring_pts(r * q, r * q, y0 + L * u, n, 0.5 * k))
    d.add("dark", loft(rings), wear={"to": "edge", "w": 0.011, "least": 0.12, "most": 14})
    for i in range(0, n, 2):
        path = []
        for k, (u, q) in enumerate(((0.05, 1.0), (0.16, 1.18), (0.42, 0.98), (0.58, 1.14), (0.84, 1.0), (0.95, 0.95))):
            a = 2 * math.pi * (i + 0.5 * k * (k % 2)) / n
            path.append((r * q * math.cos(a), y0 + L * u, r * q * math.sin(a)))
        d.add("glow", tube(path, 0.013, 3))


def cage(d, y0, y1, r):
    """bars round a rod of light"""
    L = y1 - y0
    _lathe(d, "glow", [(y0 + 0.02, r * 0.45), (y0 + L * 0.5, r * 0.55), (y1 - 0.02, r * 0.45)], 5)
    n = 5
    for i in range(n):
        path = []
        for k in range(5):
            u = k / 4
            a = 2 * math.pi * i / n + 1.1 * u
            rr = r * (0.82 + 0.3 * math.sin(math.pi * u))
            path.append((rr * math.cos(a), y0 + 0.03 + (L - 0.06) * u, rr * math.sin(a)))
        d.add("cap" if i % 2 == 0 else "grip", tube(path, 0.031, 4))
    _lathe(d, "cap", [((y0 + y1) / 2 - 0.03, r * 1.12), ((y0 + y1) / 2 + 0.03, r * 1.12)], 6)
    _ends(d, y0, y1, r, 1.3, 0.045, 6)


def root(d, y0, y1, r):
    """living wood: three roots grown round each other"""
    L = y1 - y0
    m = max(6, round(L / 0.11))
    for s in range(3):
        path, rr = [], []
        for k in range(m + 1):
            u = k / m
            a = 2 * math.pi * s / 3 + 2.6 * L * u
            q = r * (0.5 + 0.06 * math.sin(7 * u + s))
            path.append((q * math.cos(a), y0 + L * u, q * math.sin(a)))
            rr.append(r * (0.58 + 0.09 * math.sin(9 * u + 2 * s)))
        d.add("wood", tube(path, rr, 5), tone=(1.0, 1.35, 0.8)[s])
    for u, a in ((0.12, 0.4), (0.9, 2.9)):
        y = y0 + L * u
        d.add("glow", gem(0.03, 0.17, 0.09, 4).rot("z", -55).move(r * 1.25, y, 0).rot("y", math.degrees(a)))


def plates(d, y0, y1, r):
    """a gauntlet's plates, lapped and riveted"""
    L = y1 - y0
    n = max(4, round(L / 0.17))
    h = L / n
    _lathe(d, "grip", [(y0, r * 0.8), (y1, r * 0.8)], 6)
    for k in range(n):
        y = y0 + h * k
        _lathe(d, "dark" if k % 2 else "grip", [(y + 0.004, r * 1.2), (y + h * 0.3, r * 1.12), (y + h * 1.04, r * 0.84)], 6, tone=1.35)
        for s in (1, -1):
            d.add("cap", box(0.024, 0.04, 0.04, 0.008).move(r * 1.02 * s, y + h * 0.36, 0))
    _ends(d, y0, y1, r, 1.28, 0.03, 6)


def ember(d, y0, y1, r):
    """burnt rock, broken into lumps, still hot between them"""
    L = y1 - y0
    n = max(4, round(L / 0.19))
    h = L / n
    _lathe(d, "glow", [(y0 + 0.02, r * 0.76), (y1 - 0.02, r * 0.76)], 6)
    for k in range(n):
        y = y0 + h * k
        rings = []
        for j, (u, q) in enumerate(((0.05, 0.84), (0.3, 1.14), (0.68, 1.06), (0.95, 0.8))):
            ps = ring_pts(r * q, r * q, y + h * u, 6, 0.37 * k + 0.2 * j)
            for i, p in enumerate(ps):
                e = 1 + 0.13 * math.sin(5.1 * i + 2.3 * k + j)
                p[0] *= e
                p[2] *= e
                p[1] += 0.022 * math.sin(3.7 * i + k * 1.9)
            rings.append(ps)
        d.add("grip", loft(rings), tone=1.5 if k % 2 else 1.1)


def feather(d, y0, y1, r):
    """lapped vanes, tips down, three rows deep"""
    L = y1 - y0
    _lathe(d, "grip", [(y0, r * 0.8), (y1, r * 0.8)], 6)
    rows = max(3, round(L / 0.24))
    h = L / rows
    for k in range(rows):
        y = y1 - 0.02 - h * k
        for i in range(5):
            a = 360 * (i + 0.5 * (k % 2)) / 5
            t = r * 0.62
            v = [[r * 0.84, 0, -t * 0.7], [r * 0.84, 0, t * 0.7], [r * 1.06, -h * 0.7, t], [r * 1.14, -h * 1.3, 0], [r * 1.06, -h * 0.7, -t], [r * 1.12, -h * 0.35, 0]]
            d.add("edge" if k % 2 else "trim", _out(v, [[0, 5, 1], [1, 5, 2], [2, 5, 3], [3, 5, 4], [4, 5, 0]]).move(y=y).rot("y", a), tone=0.95)
    _ends(d, y0, y1, r, 1.24, 0.03, 6)


def coil(d, y0, y1, r):
    """bright wire wound close on a dark rod, the ends left loose"""
    L = y1 - y0
    _lathe(d, "grip", [(y0, r * 0.88), (y1, r * 0.88)], 8, tone=0.8)
    for a, b, g in ((0.06, 0.3, "cap"), (0.36, 0.64, "glow"), (0.7, 0.94, "cap")):
        turns = max(2, round((b - a) * L / 0.075))
        m = turns * 6
        path = [(r * 0.98 * math.cos(2 * math.pi * turns * i / m), y0 + L * (a + (b - a) * i / m), r * 0.98 * math.sin(2 * math.pi * turns * i / m)) for i in range(m + 1)]
        d.add(g, tube(path, 0.025, 3))
    _ends(d, y0, y1, r, 1.22, 0.028, 8)


def reed(d, y0, y1, r):
    """a jointed cane, bound twice"""
    L = y1 - y0
    n = max(3, round(L / 0.3))
    h = L / n
    prof = []
    for k in range(n):
        y = y0 + h * k
        prof += [(y, r * 1.06), (y + h * 0.1, r * 0.9), (y + h * 0.88, r * 0.94), (y + h * 0.97, r * 1.12)]
    _lathe(d, "wood", prof, 7, tone=1.5)
    for u in (0.14, 0.86):
        y = y0 + L * u
        for q in (-0.034, 0, 0.034):
            _lathe(d, "cap" if q else "glow", [(y + q - 0.014, r * 1.02), (y + q, r * 1.12), (y + q + 0.014, r * 1.02)], 7)


OWN = {
    "starfall_edge": cage, "astral_spellblade": crystal, "tempest_falchion": coil, "starneedle": flute, "ashen_oath_katana": cord,
    "heavenrend": feather, "dragonkin_fang": scales, "twin_comets": ember, "fang_of_the_deep": bone, "coil_fangs": coil,
    "flicker_tanto": cord, "nightclaw_karambits": bone, "galeforce_kunai": reed, "stormprong_sai": flute, "eclipse_sickles": crystal,
    "thunderhook_swords": plates, "starchain_blade": cage, "jr_eventide_scythe": bone, "abyssal_trident": scales, "voidmoon_glaive": crystal,
    "titanmoon_bardiche": plates, "dawnbreaker": flute, "deep_gate_staff": crystal, "sunbreak_staff": ember, "last_light": flute,
    "thousand_petal_staff": root, "moonshade_parasol": reed, "world_splitter": ember, "eclipse_twin_axes": crystal, "magma_hatchets": ember,
    "ruinmaker": plates, "earthshaker": plates, "sealbreaker_maul": cord, "skyfallen_pick": scales, "mountain_root_club": root,
    "meteor_flail": ember, "voidcoil": scales, "thunderchain_kusarigama": coil, "stormwall_round": plates, "sunwall_set": flute,
    "solar_arc_boomerang": feather, "vesper_wand": crystal, "dawn_scepter": feather, "jr_daybreak_scepter": flute, "rainmaker_wand": reed,
    "first_word_quill": reed, "ninth_wind_fan": reed, "storm_roc_fan": feather, "silent_star_blowgun": reed, "cinder_drake_fang": scales,
    "grandfathers_hand": root,
}
