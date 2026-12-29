"""
MONSTER KIT, WHAT THEY CARRY AND WEAR: weapons (the grip at 0, +Y to the head, the edge toward -Z),
shields (the face toward -Z), helms, belts, packs. Chunky, few faces, big shapes. Each returns a G.
"""
import math
import random

import numpy as np

import wk_core as W

from mk_core import *  # noqa: F401,F403
from mk_core import A, G


def _yz(slot, pts, t=0.05, bevel=0.06, x=0, edge=None, edge_w=0.06, crown=0, holes=(), box=1.0):
    """an outline in the weapon's own flat (z the way the edge points is -): pts (y, forward)"""
    return plate(slot, [(p[1], p[0]) for p in pts], (x, 0, 0), (0, 0, -1), (0, 1, 0), t, bevel, edge=edge, edge_w=edge_w, crown=crown, holes=holes, box=box)


def shaft(y0, y1, r=0.07, slot="wood", n=6, wrap=None, knob=None):
    g = limb(slot, [(0, y0, 0), (0, (y0 + y1) / 2, 0), (0, y1, 0)], [r, r * 0.94, r], n=n, sq=0, cap=(0.2, 0.2))
    if wrap:
        for i in range(4):
            g = g + band(wrap, (0, -0.24 + i * 0.16, 0), r, r, 0.13, 0.022, n=6, sq=0, R=euler(z=10 * (-1) ** i), box=0)
    if knob:
        g = g + blob(knob, (0, y0, 0), r * 1.9, seg=(4, 6), box=0.2)
    return g


def club(L=1.7, r=0.3, slot="wood", spikes="metal", n=7, seed=1, bandslot="metal"):
    g = limb(slot, [(0, -0.4, 0), (0, 0.15, 0), (0.02, L * 0.55, 0), (0, L, -0.02)], [r * 0.3, r * 0.34, r * 0.78, r], n=7, sq=0.1, cap=(0.3, 0.5))
    g = g + shaft(-0.36, 0.3, r * 0.34, slot, wrap="leather")
    if bandslot:
        g = g + band(bandslot, (0, L * 0.62, 0), r * 0.84, r * 0.84, r * 0.4, 0.035, n=7, sq=0.1, box=0.3)
    rng = random.Random(seed)
    if spikes:
        for i in range(n):
            a = 2.4 * i + rng.uniform(-0.2, 0.2)
            y = L * (0.72 + 0.3 * (i / n))
            o = A((math.cos(a), 0.15, math.sin(a)))
            g = g + spike(spikes, A((0, y, 0)) + o * r * 0.7, A((0, y, 0)) + o * r * 1.75, r * 0.26, n=4, box=0)
    return g


def stone_club(L=2.0, r=0.42, slot="stone", seed=3):
    g = shaft(-0.5, L * 0.8, 0.13, "wood", wrap="leather")
    g = g + rock(slot, (0, L, 0), (r, r * 1.25, r), seed) + rock(slot, (0.12, L - r, 0.05), (r * 0.8, r * 0.6, r * 0.7), seed + 3, box=0.4)
    for s in (0.4, -0.35):
        g = g + band("leather", (0, L + s * r, 0), r * 0.98, r * 0.98, 0.12, 0.03, n=7, R=euler(z=24 * (1 if s > 0 else -1)), box=0)
    return g


def sword(L=1.9, w=0.3, slot="metal", guard="trim", gripslot="leather", t=0.045, tip=0.35, style="straight", glow=None, wearslot="edge", notch=0):
    o = [(0.2, w * 0.5), (L - tip, w * 0.44), (L, 0.0), (L - tip * 0.8, -w * 0.44), (0.2, -w * 0.5)]
    if style == "curved":
        o = [(0.2, w * 0.42), (L * 0.55, w * 0.62), (L * 0.85, w * 0.40), (L * 1.04, -w * 0.35), (L * 0.7, -w * 0.35), (L * 0.4, -w * 0.3), (0.2, -w * 0.42)]
    elif style == "leaf":
        o = [(0.2, w * 0.3), (L * 0.55, w * 0.62), (L, 0), (L * 0.55, -w * 0.62), (0.2, -w * 0.3)]
    elif style == "cleaver":
        o = [(0.2, w * 0.35), (0.45, w * 0.8), (L * 0.9, w * 1.0), (L, w * 0.55), (L * 0.95, -w * 0.4), (0.2, -w * 0.4)]
    elif style == "flame":
        o = [(0.2, w * 0.45)] + [(0.2 + (L - 0.5) * k / 5, w * (0.62 if k % 2 else 0.36)) for k in range(1, 6)] + [(L, 0)] + [(0.2 + (L - 0.5) * k / 5, -w * (0.36 if k % 2 else 0.62)) for k in range(5, 0, -1)] + [(0.2, -w * 0.45)]
    if notch:
        k = L * 0.55
        o.insert(1, (k - 0.08, w * 0.47))
        o.insert(2, (k, w * 0.2))
        o.insert(3, (k + 0.08, w * 0.47))
    g = _yz(slot, o, t, w * 0.22)
    if wearslot:
        g = g + from_w(wearslot, W.worn(W.Geo(g.v, g.f), w=w * 0.10, lift=0.006, angle=25, least=0.2, most=16), False)
    if glow:
        g = g + _yz(glow, [(0.34, w * 0.09), (L * 0.78, w * 0.06), (L * 0.86, 0), (L * 0.78, -w * 0.06), (0.34, -w * 0.09)], t * 1.5, 0.01, box=0.2)
    if guard:
        g = g + block(guard, (0, 0.16, 0), (0.16, 0.14, w * 1.9), 0.05, top=(0.8, 0.86)) + gem(guard, (0, 0.16, -w * 1.02), 0.12, 0.2, box=0) + gem(guard, (0, 0.16, w * 1.02), 0.12, 0.2, box=0)
    g = g + shaft(-0.42, 0.14, 0.065, gripslot, wrap=None) + blob(guard or "metal", (0, -0.44, 0), 0.11, seg=(4, 6), box=0)
    return g


def axe(L=1.9, w=0.8, h=0.9, slot="metal", double=False, haft="wood", r=0.07, spike_top=False, edge="edge", trim=None, glow=None, down=0.5, big=1.0):
    g = shaft(-down, L + 0.1, r, haft, wrap="leather", knob=trim)

    def bit(k):
        o = [(L - h * 0.16, 0.05), (L - h * 0.24, w * 0.40), (L - h * 0.58, w * 0.80), (L - h * 0.28, w * 1.0), (L + h * 0.02, w * 1.06), (L + h * 0.30, w * 1.0), (L + h * 0.52, w * 0.74), (L + h * 0.20, w * 0.38), (L + h * 0.15, 0.05)]
        b = _yz(slot, [(y, z * k) for y, z in o], 0.06 * big, 0.10)
        rim = _yz(edge, [(y, z * k) for y, z in [(L - h * 0.60, w * 0.80), (L - h * 0.28, w * 1.02), (L + h * 0.02, w * 1.09), (L + h * 0.31, w * 1.02), (L + h * 0.54, w * 0.74), (L + h * 0.27, w * 0.90), (L + h * 0.01, w * 0.95), (L - h * 0.27, w * 0.90)]], 0.035 * big, 0.03, box=0)
        return b + rim

    g = g + bit(1)
    if double:
        g = g + bit(-1)
    else:
        g = g + spike(slot, (0, L, 0.05), (0, L - 0.05, w * 0.55), 0.12, n=4)
    g = g + block(trim or slot, (0, L, 0), (0.2 * big, h * 0.42, 0.26 * big), 0.05)
    if glow:
        g = g + _yz(glow, [(L - 0.05, w * 0.35), (L, w * 0.75), (L + 0.05, w * 0.35)], 0.075 * big, 0.01, box=0)
    if spike_top:
        g = g + spike(slot, (0, L + 0.1, 0), (0, L + 0.55, 0), 0.11, n=4)
    return g


def spear(L=3.0, slot="metal", haft="wood", tip="leaf", down=1.2, r=0.055, size=1.0, feathers=None, trim="trim", glow=None):
    g = shaft(-down, L - 0.35, r, haft, wrap="leather")
    y = L - 0.5
    k = size
    if tip == "leaf":
        g = g + _yz(slot, [(y, 0.06), (y + 0.2 * k, 0.17 * k), (y + 0.75 * k, 0), (y + 0.2 * k, -0.17 * k), (y, -0.06)], 0.045, 0.06)
    elif tip == "barb":
        g = g + _yz(slot, [(y, 0.05), (y - 0.08 * k, 0.26 * k), (y + 0.75 * k, 0), (y - 0.08 * k, -0.26 * k), (y, -0.05)], 0.045, 0.05)
    elif tip == "trident":
        for z in (-0.3, 0, 0.3):
            g = g + spike(slot, (0, y + (0.05 if z else 0.0), z * k), (0, y + (0.75 if z else 0.95) * k, z * k * 0.9), 0.07, n=4, box=0.3)
            g = g + _yz(slot, [(y + (0.6 if z else 0.8) * k, z * -k * 0.92 + 0.13), (y + (0.8 if z else 1.0) * k, z * -k * 0.9), (y + (0.6 if z else 0.8) * k, z * -k * 0.92 - 0.13)], 0.03, 0.03, box=0)
        g = g + ring(slot, (0, y + 0.3 * k, 0), 0.3 * k, 0.055, n=8, axis=(1, 0, 0), arc=(180, 360), box=0.2)
    elif tip == "glaive":
        g = g + _yz(slot, [(y, -0.06), (y + 0.05, 0.1), (y + 0.45 * k, 0.34 * k), (y + 1.1 * k, 0.05), (y + 0.75 * k, -0.06), (y + 0.5 * k, -0.1)], 0.05, 0.07) + spike(slot, (0, y + 0.2, 0.05), (0, y + 0.35, 0.38 * k), 0.08, n=4, box=0)
    elif tip == "lance":
        g = g + lathe(slot, [(y - 0.9, 0.05), (y - 0.75, 0.2 * k), (y + 0.9, 0.02)], n=6) + band(trim, (0, y - 0.7, 0), 0.2 * k, 0.2 * k, 0.12, 0.03, n=6, sq=0, box=0)
    elif tip == "ice":
        g = g + crystals(slot, (0, y - 0.1, 0), (0, 1, 0), 4, 0.95 * k, 0.24 * k, 0.6)
    elif tip == "scythe":
        pts = [(y + 0.1, 0.02), (y + 0.28, 0.4 * k), (y + 0.22, 0.95 * k), (y - 0.25, 1.5 * k), (y - 0.05, 0.95 * k), (y - 0.02, 0.45 * k), (y - 0.12, 0.02)]
        g = g + _yz(slot, pts, 0.045, 0.05) + _yz("edge", [(y - 0.12, 0.05), (y - 0.02, 0.45 * k), (y - 0.05, 0.95 * k), (y - 0.25, 1.5 * k), (y - 0.13, 0.92 * k), (y - 0.1, 0.45 * k)], 0.03, 0.015, box=0) + spike(slot, (0, y + 0.02, 0), (0, y + 0.05, 0.35), 0.1, n=4, box=0)
    g = g + band(trim, (0, y - 0.02, 0), r, r, 0.14, 0.03, n=6, sq=0, box=0)
    if glow:
        g = g + gem(glow, (0, y + 0.02, 0), 0.16, 0.26, box=0)
    if feathers:
        for i in range(3):
            g = g + tuft(feathers, (0, y - 0.1, 0.03), (0.5 * (i - 1), -1, 0.5), 0.5, 0.16, 0.0)
    return g


def dagger(L=0.95, slot="metal", w=0.2, guard="trim", curved=True):
    return sword(L, w, slot, guard, tip=0.2, style="curved" if curved else "leaf", wearslot=None)


def hammer(L=1.7, w=0.9, h=0.55, d=0.55, slot="metal", haft="wood", trim="trim", glow=None, spike_=False, down=0.5, r=0.08, stone=False):
    g = shaft(-down, L, r, haft, wrap="leather", knob=trim)
    if stone:
        g = g + block(slot, (0, L, 0), (d, h, w), 0.12) + rock(slot, (0, L, -w * 0.4), (d * 0.6, h * 0.6, w * 0.2), 4, box=0)
    else:
        g = g + block(slot, (0, L, 0), (d * 0.8, h * 0.8, w * 0.7), 0.05)
        for z in (-1, 1):
            if spike_ and z > 0:
                g = g + spike(slot, (0, L, w * 0.3), (0, L - 0.05, w * 0.95), h * 0.34, n=4)
            else:
                g = g + block(slot, (0, L, z * w * 0.42), (d, h, w * 0.24), 0.07) + block(trim, (0, L, z * w * 0.27), (d * 0.94, h * 0.94, 0.07), 0.02, box=0)
    if glow:
        for x in (-1, 1):
            g = g + gem(glow, (x * d * 0.4, L, 0), h * 0.42, h * 0.55, d * 0.2, n=4, box=0.1)
    g = g + block(trim, (0, L + h * 0.45, 0), (0.2, 0.12, 0.2), 0.04, box=0)
    return g


def mace(L=1.4, r=0.26, slot="metal", n=6, trim="trim"):
    g = shaft(-0.4, L, 0.06, "wood", wrap="leather") + blob(slot, (0, L, 0), r * 0.72, seg=(4, 6))
    for i in range(n):
        g = g + plate(slot, [(0, -r * 0.7), (r * 0.62, -r * 0.3), (r * 0.62, r * 0.4), (0, r * 0.8)], (0, L, 0), (math.cos(i * 2 * math.pi / n), 0, math.sin(i * 2 * math.pi / n)), (0, 1, 0), 0.03, 0.02, box=0).move(r * 0.45 * math.cos(i * 2 * math.pi / n), 0, r * 0.45 * math.sin(i * 2 * math.pi / n))
    return g


def pick(L=1.5, w=0.75, slot="metal", haft="wood"):
    g = shaft(-0.45, L + 0.08, 0.065, haft, wrap="leather")
    for z in (-1, 1):
        g = g + horn(slot, [(0, L, 0), (0, L + 0.02, z * w * 0.5), (0, L - 0.2, z * w)], 0.1, 0.012, n=4, mid=1)
    return g + block(slot, (0, L, 0), (0.18, 0.2, 0.24), 0.04)


def wrench(L=1.35, slot="metal"):
    g = shaft(-0.4, L - 0.2, 0.075, slot, wrap="leather")
    o = [(L - 0.32, 0.1), (L - 0.12, 0.27), (L + 0.2, 0.25), (L + 0.24, 0.1), (L + 0.04, 0.08), (L + 0.02, -0.08), (L + 0.2, -0.1), (L + 0.14, -0.27), (L - 0.14, -0.27), (L - 0.32, -0.1)]
    return g + _yz(slot, o, 0.08, 0.04)


def staff(L=2.6, top="skull", down=1.1, haft="wood", trim="trim", glow="glow", r=0.06, feathers=None, seed=1):
    g = limb(haft, [(0, -down, 0), (0.03, -0.1, 0.02), (-0.02, L * 0.45, -0.02), (0, L * 0.8, 0)], [r * 0.8, r, r * 0.9, r * 1.2], n=6, sq=0, mid=1) + band("leather", (0, 0, 0), r, r, 0.5, 0.02, n=6, sq=0, box=0)
    y = L * 0.8
    if top == "skull":
        g = g + skull("bone", (0, y + 0.22, -0.04), 0.27)
        for x in (-1, 1):
            g = g + spike(haft, (x * 0.04, y - 0.05, 0), (x * 0.36, y + 0.42, 0.06), 0.06, bend=(x * 0.16, -0.02, 0), n=5)
    elif top == "crystal":
        g = g + crystals(glow, (0, y, 0), (0, 1, 0), 4, 0.8, 0.24, 0.5, seed)
        for a in range(3):
            c, s = math.cos(a * 2.1), math.sin(a * 2.1)
            g = g + spike(haft, (c * 0.05, y - 0.1, s * 0.05), (c * 0.2, y + 0.4, s * 0.2), 0.06, bend=(c * 0.16, 0, s * 0.16), n=4, box=0)
    elif top == "orb":
        g = g + blob(glow, (0, y + 0.3, 0), 0.22, seg=(5, 7), box=0.6)
        for a in range(4):
            c, s = math.cos(a * math.pi / 2 + 0.4), math.sin(a * math.pi / 2 + 0.4)
            g = g + spike(trim, (c * 0.06, y - 0.05, s * 0.06), (c * 0.12, y + 0.62, s * 0.12), 0.06, bend=(c * 0.42, 0, s * 0.42), n=4, box=0.15)
    elif top == "crescent":
        o = []
        for i in range(9):
            a = math.radians(-50 + 280 * i / 8)
            o.append((y + 0.4 + 0.42 * math.sin(a), 0.42 * math.cos(a)))
        for i in range(8, -1, -1):
            a = math.radians(-46 + 272 * i / 8)
            o.append((y + 0.46 + 0.29 * math.sin(a), 0.29 * math.cos(a)))
        g = g + _yz(trim, [(p[0], p[1]) for p in o], 0.05, 0.03).turn(rotm("y", 90)) + gem(glow, (0, y + 0.45, 0), 0.18, 0.34)
    elif top == "leaf":
        for a in range(5):
            c, s = math.cos(a * 1.26), math.sin(a * 1.26)
            g = g + tuft("leaf", (c * 0.04, y + 0.02, s * 0.04), (c * 0.8, 1, s * 0.8), 0.5, 0.26, 0.1)
        g = g + blob(glow, (0, y + 0.25, 0), 0.13, seg=(4, 6), box=0.3)
    elif top == "lantern":
        g = g + spike(haft, (0, y, 0), (0, y + 0.3, -0.42), 0.06, bend=(0, 0.3, 0.05), n=5) + lantern((0, y - 0.12, -0.42), 0.8)
    elif top == "bell":
        g = g + lathe(trim, [(y - 0.02, 0.3), (y + 0.06, 0.27), (y + 0.3, 0.2), (y + 0.42, 0.08)], n=8) + blob("dark", (0, y - 0.02, 0), 0.09, seg=(4, 5), box=0) + ring(trim, (0, y + 0.48, 0), 0.09, 0.03, n=6, axis=(1, 0, 0))
    if feathers:
        for i in range(4):
            g = g + tuft(feathers, (0, y - 0.12, 0), (math.cos(i * 1.6), -0.9, math.sin(i * 1.6)), 0.55, 0.17, 0.05)
    return g


def lantern(c, k=1.0, frame="metal", glow="glow"):
    g = lathe(glow, [(-0.2, 0.11), (-0.02, 0.15), (0.14, 0.1)], n=6)
    g = g + lathe(frame, [(-0.27, 0.13), (-0.19, 0.17), (-0.17, 0.12)], n=6, box=0) + lathe(frame, [(0.12, 0.16), (0.2, 0.13), (0.3, 0.03)], n=6, box=0) + ring(frame, (0, 0.34, 0), 0.06, 0.018, n=6, axis=(0, 0, 1))
    for i in range(3):
        a = i * 2.09
        g = g + limb(frame, [(0.14 * math.cos(a), -0.2, 0.14 * math.sin(a)), (0.17 * math.cos(a), 0, 0.17 * math.sin(a)), (0.13 * math.cos(a), 0.15, 0.13 * math.sin(a))], 0.02, n=4, sq=0, cap=(0, 0), box=0)
    return g.scale(k).move(A(c))


def bow(H=2.2, slot="wood", trim="trim", tips="bone", depth=0.5, t=0.07, w=0.12, string="edge"):
    """held in the left hand at 0; its limbs up and down, the arrow's way -Z"""
    g = G()
    for s in (1, -1):
        g = g + limb(slot, [(0, s * 0.05, 0), (0, s * H * 0.2, -depth * 0.32), (0, s * H * 0.38, -depth * 0.05), (0, s * H * 0.5, depth * 0.55)], [(t, w), (t * 0.95, w * 1.05), (t * 0.75, w * 0.8), (t * 0.4, w * 0.3)], n=6, sq=0.2, cap=(0, 0.3), mid=1)
        g = g + spike(tips, (0, s * H * 0.47, depth * 0.45), (0, s * H * 0.56, depth * 0.3), 0.05, n=4, box=0)
        g = g + band(trim, (0, s * H * 0.17, -depth * 0.27), t, w, 0.12, 0.02, n=6, R=euler(x=s * 24), box=0)
    g = g + limb(string, [(0, H * 0.5, depth * 0.52), (0, 0, depth * 0.56), (0, -H * 0.5, depth * 0.52)], 0.012, n=3, sq=0, cap=(0, 0), box=0)
    return g + band("leather", (0, 0, 0), t, w, 0.34, 0.02, n=6, box=0)


def crossbow(k=1.0, slot="wood", trim="metal"):
    g = block(slot, (0, 0.35, 0.02), (0.17, 1.5, 0.2), 0.04) + block(slot, (0, -0.35, 0.1), (0.13, 0.5, 0.3), 0.04)
    for s in (1, -1):
        g = g + limb(trim, [(0, 1.0, -0.05), (s * 0.4, 0.98, -0.05), (s * 0.78, 0.66, -0.05)], [(0.07, 0.07), (0.06, 0.05), (0.03, 0.03)], n=5, sq=0.2, cap=(0, 0.2), ref=(0, 1, 0))
        g = g + limb("edge", [(s * 0.76, 0.66, -0.05), (0, 0.4, -0.05)], 0.012, n=3, sq=0, cap=(0, 0), box=0)
    g = g + limb("bone", [(0, 0.4, -0.13), (0, 1.25, -0.13)], 0.02, n=4, sq=0, box=0) + spike(trim, (0, 1.22, -0.13), (0, 1.42, -0.13), 0.06, n=4, box=0)
    return g.scale(k)


def sling(k=1.0):
    g = limb("leather", [(0, 0, 0), (0.03, -0.35, 0), (0.0, -0.72, 0.02)], 0.03, n=4, sq=0, box=0.4) + limb("leather", [(0, 0, 0), (-0.05, -0.35, 0.04), (0.0, -0.72, 0.02)], 0.03, n=4, sq=0, box=0)
    return (g + rock("stone", (0, -0.78, 0), 0.17, 5)).scale(k)


def whip(k=1.0, slot="leather", glow=None):
    P = [(0, 0.1, 0), (0, 0.5, -0.12), (0.04, 0.72, -0.55), (0.02, 0.4, -1.0), (-0.04, -0.1, -1.05), (0, -0.4, -1.35), (0.02, -0.42, -1.75)]
    g = shaft(-0.35, 0.2, 0.07, "wood", wrap="leather") + limb(slot, P, [0.06, 0.055, 0.05, 0.045, 0.035, 0.03, 0.015], n=5, sq=0, mid=1, box=0.3)
    return (g + spike(glow or "metal", P[-1], (0, -0.36, -2.0), 0.05, n=4, box=0)).scale(k)


def javelins(n=3, L=2.2, slot="metal"):
    g = G()
    for i in range(n):
        g = g + spear(L * 0.62, slot, "wood", "barb", L * 0.38, 0.035, 0.6).rot("z", (i - (n - 1) / 2) * 9).move((i - (n - 1) / 2) * 0.13, 0, 0)
    return g


def quiver(k=1.0, slot="leather", fl="cloth", n=4):
    g = lathe(slot, [(-0.6, 0.14), (-0.55, 0.17), (0.4, 0.21), (0.46, 0.2)], n=6) + band("trim", (0, 0.36, 0), 0.2, 0.2, 0.12, 0.02, n=6, sq=0, box=0) + band("trim", (0, -0.4, 0), 0.17, 0.17, 0.1, 0.02, n=6, sq=0, box=0)
    for i in range(n):
        x, z = 0.09 * math.cos(i * 1.7), 0.09 * math.sin(i * 1.7)
        g = g + limb("wood", [(x, 0.3, z), (x * 1.4, 0.78, z * 1.4)], 0.018, n=3, sq=0, box=0)
        for a in (0, 90):
            g = g + plate(fl, [(-0.07, 0), (0.07, 0), (0.07, 0.2), (0, 0.27), (-0.07, 0.2)], (x * 1.35, 0.62, z * 1.35), (math.cos(math.radians(a)), 0, math.sin(math.radians(a))), (0, 1, 0), 0.012, 0.01, box=0.05)
    return g.scale(k)


# ── shields: the face toward -Z, its middle at 0 ─────────────────────────────
def shield(kind="round", r=0.62, slot="wood", rim="metal", boss="metal", mark=None, spikes=0):
    if kind == "round":
        o = [(r * math.cos(i * math.pi / 5), r * math.sin(i * math.pi / 5)) for i in range(10)]
    elif kind == "kite":
        o = [(-r * 0.75, r * 0.75), (0, r * 0.95), (r * 0.75, r * 0.75), (r * 0.7, -r * 0.1), (0, -r * 1.35), (-r * 0.7, -r * 0.1)]
    elif kind == "tower":
        o = [(-r * 0.72, r * 1.15), (0, r * 1.38), (r * 0.72, r * 1.15), (r * 0.78, 0), (r * 0.7, -r * 1.2), (0, -r * 1.34), (-r * 0.7, -r * 1.2), (-r * 0.78, 0)]
    elif kind == "shell":
        o = [(r * (1 if i % 2 else 0.88) * math.sin(math.radians(-150 + 300 * i / 10)), r * (1 if i % 2 else 0.9) * math.cos(math.radians(-150 + 300 * i / 10))) for i in range(11)]
    else:
        o = [(-r * 0.8, r * 0.6), (-r * 0.2, r * 0.9), (r * 0.5, r * 0.75), (r * 0.85, 0), (r * 0.5, -r * 0.85), (-r * 0.4, -r * 0.8)]
    g = plate(slot, o, (0, 0, 0), (-1, 0, 0), (0, 1, 0), 0.05, 0.05, edge=rim, edge_w=r * 0.16, crown=r * 0.18)
    z = -r * 0.24
    if boss:
        g = g + blob(boss, (0, 0, z + 0.04), (r * 0.26, r * 0.26, 0.16), seg=(4, 8), box=0)
    if kind == "round" and slot == "wood":
        for i in (-1, 1):
            g = g + plate(rim, [(-0.05, -r * 0.8), (0.05, -r * 0.8), (0.05, r * 0.8), (-0.05, r * 0.8)], (i * r * 0.42, 0, -r * 0.17), (-1, 0, 0), (0, 1, 0), 0.03, 0.02, box=0)
    if mark:
        g = g + mark_(mark, (0, r * 0.02, z - 0.03), r * 0.4)
    for i in range(spikes):
        a = 2 * math.pi * (i + 0.5) / spikes
        g = g + spike(rim, (r * 0.86 * math.cos(a), r * 0.86 * math.sin(a), -0.05), (r * 1.3 * math.cos(a), r * 1.3 * math.sin(a), -0.16), r * 0.1, n=4, box=0)
    return g


def mark_(slot, c, r):
    o = [(r * (1 if i % 2 == 0 else 0.34) * math.sin(i * math.pi / 4), r * (1 if i % 2 == 0 else 0.34) * math.cos(i * math.pi / 4)) for i in range(8)]
    return plate(slot, o, c, (-1, 0, 0), (0, 1, 0), 0.03, 0.03, box=0)


def skull(slot, c, r, jaw=True, eyeslot="dark", horns=None):
    if r < 0.27 and not horns:  # (a trinket: the same skull with a fifth of the faces)
        c = A(c)
        g = blob(slot, c + A((0, 0.16 * r, 0.12 * r)), (0.80 * r, 0.78 * r, 0.90 * r), seg=(4, 6), k=2.6, box=0.6) + block(slot, c + A((0, -0.48 * r, -0.36 * r)), (0.86 * r, 0.62 * r, 0.66 * r), 0.10 * r, box=0)
        for s in (1, -1):
            g = g + gem(eyeslot, c + A((s * 0.34 * r, 0.02 * r, -0.70 * r)), 0.42 * r, 0.46 * r, 0.24 * r, n=4, low=0.5, box=0)
        for i in (-1, 0, 1):
            g = g + block("dark", c + A((i * 0.22 * r, -0.52 * r, -0.68 * r)), (0.05 * r, 0.30 * r, 0.06 * r), 0.0, box=0)
        return g
    g = blob(slot, (0, r * 0.2, r * 0.1), (r * 0.8, r * 0.75, r * 0.9), seg=(5, 8), k=2.6)
    g = g + block(slot, (0, -r * 0.42, -r * 0.5), (r * 0.95, r * 0.5, r * 0.6), r * 0.12, box=0.3)
    for x in (-1, 1):
        g = g + blob(eyeslot, (x * r * 0.36, r * 0.02, -r * 0.7), (r * 0.24, r * 0.22, r * 0.2), seg=(4, 6), box=0.02)
        if horns:
            g = g + horn(horns, [(x * r * 0.6, r * 0.6, 0), (x * r * 1.3, r * 0.9, 0), (x * r * 1.5, r * 1.6, -r * 0.2)], r * 0.22, n=5)
    g = g + spike(eyeslot, (0, -r * 0.3, -r * 0.84), (0, -r * 0.02, -r * 0.82), r * 0.12, n=3, box=0)
    for i in range(4):
        g = g + block(slot, ((i - 1.5) * r * 0.22, -r * 0.74, -r * 0.66), (r * 0.17, r * 0.24, r * 0.16), 0.01, box=0, tone=1.1)
    return g.move(A(c))


def pouch(c, k=1.0, slot="leather", R=None):
    g = block(slot, (0, 0, 0), (0.34, 0.32, 0.2), 0.07) + block(slot, (0, 0.1, -0.03), (0.36, 0.16, 0.2), 0.05, tone=0.8, box=0) + block("trim", (0, 0.02, -0.14), (0.08, 0.1, 0.04), 0.015, box=0)
    g = g.scale(k)
    return (g if R is None else g.turn(R)).move(A(c))


def buckle(c, k=1.0, slot="trim"):
    return plate(slot, [(-0.14, -0.12), (0.14, -0.12), (0.14, 0.12), (-0.14, 0.12)], (0, 0, 0), (-1, 0, 0), (0, 1, 0), 0.035, 0.03, holes=[[(-0.06, -0.05), (0.06, -0.05), (0.06, 0.05), (-0.06, 0.05)]], box=0).scale(k).move(A(c))


def firepot(c, r=0.16, slot="stone", glow="flame"):
    return blob(slot, (0, 0, 0), r, seg=(4, 7)).move(A(c)) + lathe(slot, [(r * 0.7, r * 0.42), (r * 1.1, r * 0.5)], n=6, at=c, box=0) + gem(glow, A(c) + A((0, r * 1.5, 0)), r * 0.6, r * 1.3, box=0)


def banner(H=3.4, w=1.0, L=1.7, slot="cloth", pole="wood", top="bone", mark="bone", trim="trim"):
    """a pole from 0 up, its flag hanging behind (+Z side), read from the front and back"""
    g = limb(pole, [(0, 0, 0), (0, H, 0)], 0.065, n=5, sq=0) + limb(pole, [(-w * 0.58, H * 0.9, -0.02), (w * 0.58, H * 0.9, -0.02)], 0.05, n=5, sq=0)
    g = g + cloth(slot, [(-w / 2, H * 0.89, -0.05), (-w / 6, H * 0.89, -0.08), (w / 6, H * 0.89, -0.08), (w / 2, H * 0.89, -0.05)], L, 0.02, 0.32, n=5, trim=trim, trim_h=0.14, seed=4)
    if mark == "bone":
        g = g + skull("bone", (0, H * 0.89 - L * 0.42, -0.14), 0.2 * w) + limb("bone", [(-0.3 * w, H * 0.89 - L * 0.62, -0.13), (0.3 * w, H * 0.89 - L * 0.5, -0.13)], 0.035, n=4, box=0) + limb("bone", [(0.3 * w, H * 0.89 - L * 0.62, -0.13), (-0.3 * w, H * 0.89 - L * 0.5, -0.13)], 0.035, n=4, box=0)
    elif mark:
        g = g + mark_(mark, (0, H * 0.89 - L * 0.42, -0.13), 0.28 * w)
    if top == "bone":
        g = g + skull("bone", (0, H + 0.12, -0.05), 0.2, horns="bone")
    else:
        g = g + gem(trim, (0, H + 0.16, 0), 0.16, 0.4)
    return g


# ── what a boss shows once it is badly hurt (or a burning thing all along) ───
def fire(c, h=0.8, w=0.35, n=3, lean=(0, 0, 0.2), slot="flame", core="flame2", seed=1):
    """tongues of flame from c, a paler heart in each"""
    rng = random.Random(seed)
    g = G()
    c = A(c)
    for i in range(n):
        a = i * 2.4 + 0.5
        o = A((math.cos(a), 0, math.sin(a))) * w * (0.0 if i == 0 else 0.62)
        k = 1.0 if i == 0 else rng.uniform(0.5, 0.75)
        t = c + o * 1.2 + A((0, h * k, 0)) + A(lean) * h * k
        b = o * 0.4 + A((rng.uniform(-0.1, 0.1), 0, 0)) * h
        g = g + spike(slot, c + o - A((0, h * 0.08, 0)), t, w * (0.62 if i == 0 else 0.42), n=5, bend=b, box=0.5 if i == 0 else 0)
        if core and i == 0:
            g = g + spike(core, c + o - A((0, 0, w * 0.34)), lerp(c + o, t, 0.62) - A((0, 0, w * 0.2)), w * 0.36, n=4, bend=b, box=0)
    return g


def cracks(paths, w=0.06, slot="flame"):
    """glowing splits along the skin: each path a list of points lying on it, thinning to its ends"""
    g = G()
    for P in paths:
        n = len(P)
        r = [(w * (0.25 + 0.75 * math.sin(math.pi * (i + 0.6) / (n + 0.2))), w * 0.6) for i in range(n)]
        g = g + limb(slot, P, r, n=4, sq=0, cap=(0, 0), box=0)
    return g
