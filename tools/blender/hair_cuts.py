"""
THE REST OF THE HAIRCUTS (hair_locks.py has the locks, curls, twists and tails they're made of, and
the first two dozen). Every one is its own model: short, medium, long, tied, plaited, curly, coily,
locs, shaved sides, spikes, buns. Nothing hangs over both eyes, and what falls past the shoulders
falls behind them or in front of them, never through.
"""
import math

import numpy as np

from hair_locks import BACK, Hair, V, _pulled, around, head_n, lerp, scalp, style, surf, tube, unit

at = lambda a, r, y: (r * math.sin(math.radians(a)), y, -r * math.cos(math.radians(a)))  # (0: the face)
brow = lambda x, r=0.70: -math.sqrt(max(0.05, r * r - x * x))


# ── fringes ───────────────────────────────────────────────────────────────────
def blunt(h, y=0.24, n=7, w=0.24, ends=0.10):
    xs = np.linspace(-0.47, 0.47, n)
    h.fringe(list(xs), y=[y - ends if abs(x) > 0.42 else y + 0.008 * (i % 2) for i, x in enumerate(xs)], w=w, h=0.10, tip=0.55, point=2.0)


def jag(h, ys=(0.06, 0.17, 0.12, 0.21, 0.19, 0.07), w=0.28, t=0.11, rx=None, curl=0.0):
    h.fringe(list(np.linspace(-0.47, 0.47, len(ys))), y=list(ys), w=w, h=t, root_x=rx, curl=curl)


def wisps(h, xs=(-0.40, -0.22, -0.04, 0.17, 0.38), y=0.17, w=0.13):
    h.fringe(list(xs), y=[y - 0.08, y, y + 0.02, y - 0.01, y - 0.07], w=w, h=0.07)


def middle(h, w=0.17, y=0.0, side=0.24):
    """one lock between the eyes, the rest swept to the sides"""
    h.fringe([0.0], y=y, w=w, h=0.10, point=0.7)
    for s in (-1, 1):
        for x, yy in ((0.24, 0.24), (0.40, 0.14), (0.56, -0.02)):
            h.strand([(s * 0.05, 0.70, -0.16), (s * 0.10, 0.80, -0.48), (s * x * 0.72, 0.58, brow(x) * 1.08), (s * x, (0.46 + yy) / 2, brow(x) * 1.08), (s * (x + 0.04), yy, brow(x))], side, 0.11, peak=0.5)


def parted(h, x0=0.0, ends=((0.30, 0.22), (0.48, 0.08), (0.62, -0.10)), w=0.30, t=0.13, r=0.72, lift=0.0, sides=(-1, 1)):
    """falling away from a parting at x0 to each side"""
    for s in sides:
        for x1, y1 in ends:
            h.strand([(x0 + s * 0.03, 0.70, -0.12), (x0 + s * 0.06, 0.82 + lift, -0.47), (x0 + (s * x1 - x0) * 0.60, 0.64 + lift * 0.5, brow(x1 * 0.6, r)), (s * x1, (0.42 + y1) / 2, brow(x1, r) * 1.08), (s * (x1 + 0.05), y1, brow(x1, r) * 0.98)], w, t, peak=0.5)


def sweep(h, s=1, ends=((-0.62, 0.02), (-0.50, 0.10), (-0.34, 0.17), (-0.12, 0.24)), x0=0.30, w=0.31, t=0.13, lift=0.0, back=((0.42, 0.24), (0.58, 0.10))):
    """swept across the brow from a side parting; s: 1 to the head's left, -1 to its right"""
    for i, (x1, y1) in enumerate(ends):
        a = x0 - 0.05 * i
        h.strand([(s * a, 0.72, -0.10 - 0.05 * i), (s * (a * 0.7 + x1 * 0.05), 0.86 - 0.03 * i + lift, -0.46), (s * ((a + x1) / 2 - 0.02), 0.66 - 0.05 * i + lift * 0.6, -0.72), (s * x1 * 0.82, (0.50 + y1) / 2 + 0.02, brow(x1) * 1.10), (s * x1, y1, brow(x1))], w, t, peak=0.5)
    for x1, y1 in back:
        h.strand([(s * x0, 0.72, -0.10), (s * (x0 + 0.10), 0.74, -0.44), (s * x1 * 0.95, 0.50, brow(x1) * 1.08), (s * x1, y1, brow(x1))], 0.26, 0.11, peak=0.5)


def eye(h, s=-1, y=-0.22):
    """a heavy sweep that hides one eye"""
    sweep(h, s, ends=((-0.60, -0.30), (-0.44, y), (-0.27, y + 0.10), (-0.08, 0.16)), w=0.34)


def up(h, xs=(-0.40, -0.22, -0.03, 0.16, 0.36), ln=0.40, lean=0.10, w=0.26, back=0.10, t=0.12):
    """brushed up off the brow"""
    for i, x in enumerate(xs):
        z = brow(x, 0.60)
        l = ln * (1 + 0.18 * (i % 2)) * (1 - 0.35 * abs(x))
        h.strand([(x * 0.98, 0.36, z * 1.0), (x * 1.02, 0.60, z * 1.12), (x + lean * 0.4, 0.62 + l * 0.6, z * 1.02 + back * 0.4), (x + lean, 0.62 + l, z * 0.86 + back)], w, t, root=0.6, peak=0.35, out=lambda p: unit(V(0, 0.25, -1)))


# ── the rest of the head ──────────────────────────────────────────────────────
def short(h, tail=0.14, flick=0.25, side=-0.2, w=0.32, t=0.10, j=0.4, off=0.0, rows=3, th1=0):
    h.ring(BACK(8, -28, 208), 46, 92 + th1, w=w * 0.95, h=t * 0.9, off=(0.04, 0.06 + off), tail=tail, flick=flick, side=side, j=j)
    h.ring(BACK(8, -36, 216), 16, 66, w=w * 1.1, h=t * 1.1, off=(0.07 + off, 0.12 + off), tail=tail * 1.3, flick=flick * 1.4, side=side, j=j)
    if rows > 2:
        h.ring([330, 40, 110, 180, 255], 3, 46, w=w * 1.35, h=t * 1.2, off=(0.10 + off, 0.15 + off), tail=tail * 1.5, flick=flick, side=side, j=j)


def smooth(h, th=(98, 92), w=0.34, off=0.02, tail=0.06, side=0.0):
    """lying close and neat"""
    h.ring(BACK(11, -30, 210), 30, th[0], w=w, h=0.09, off=(0.05 + off, 0.05 + off), tail=tail, flick=0.05, side=side, j=0.15)
    h.ring(BACK(9, -36, 216), 5, 66, w=w * 1.15, h=0.10, off=(0.08 + off, 0.10 + off), tail=tail, flick=0.05, side=side, j=0.15)


def tufts(h, layers, w=0.44, t=0.14, j=0.7, side=(0.3, -0.3, 0.2)):
    for (n, a0, a1, th0, th1, tail, flick, lift) in layers:
        h.ring(around(a0, a1, n) if a1 - a0 < 340 else [a0 + (a1 - a0) * i / n for i in range(n)], th0, th1, w=w, h=t, off=(0.05 + 0.05 * (1 - th0 / 60), 0.10 + 0.06 * (1 - th0 / 60)), tail=tail, flick=flick, up=lift, side=list(side), j=j)


def mid(h, y=108, flick=0.15, w=0.42, t=0.12, tail=0.20, n=8, off=0.0, j=0.25, top=True):
    """chin length all round"""
    h.ring(BACK(n, -20, 200), 34, y + 4, w=w, h=t, off=(0.06, 0.12 + off), tail=tail, flick=flick, side=[0.08, -0.08], j=j)
    h.ring(BACK(n + 1, -34, 214), 10, y - 10, w=w, h=t, off=(0.08, 0.18 + off), tail=tail * 1.3, flick=flick, j=j)
    if top:
        h.ring([300, 350, 90, 190, 240], 2, 60, w=w * 1.1, h=t * 0.95, off=(0.11, 0.19 + off), tail=0.14, flick=0.08, j=0.2)


def long(h, y=-1.5, n=7, wave=0.0, flare=0.08, w=0.44, t=0.13, over=0.35, j=0.3, a=28, tip=0.0, back=0.0):
    """down the back, clear of the shoulders; a shorter layer over it"""
    ph = around(a, 180 - a, n)
    h.fall(ph, [y, y - 0.18, y - 0.08], w=w, h=t, off=0.10, flare=flare, wave=wave, j=j, tip=tip, back=back)
    h.fall(around(a - 14, 194 - a, n), [y + over, y + over - 0.2], w=w * 0.95, h=t, off=0.16, top=8, flare=flare + 0.04, wave=wave, j=j, tip=tip, back=back)
    # (over the ears to the shoulder, no further)
    h.ring([-26, -8, 8, 172, 188, 206], 20, 102, w=w * 0.85, h=t * 0.9, off=(0.08, 0.13), tail=0.24, flick=0.12, j=0.2)


def front(h, y=-0.9, x=0.60, w=0.24, t=0.11, wave=0.0, z=-0.60, n=2):
    """long locks that fall in front of the shoulders"""
    for s in (1, -1):
        for k in range(n):
            q = x + 0.10 * k
            N = 6
            pts = [(s * 0.34, 0.62, -0.40), (s * (q - 0.02), 0.36, -0.46), (s * (q + 0.06), 0.02, -0.46 - 0.04 * k)]
            for i in range(1, N):
                u = i / (N - 1)
                pts.append((s * (q + 0.05 + wave * math.sin(u * 8 + k)), -0.1 + (y + 0.12 * k + 0.1) * u, lerp(-0.52, z - 0.06 * k, min(1, u * 1.6))))
            h.strand(pts, w, t, peak=0.45, point=1.4)


def spike(h, x, y, z, d, ln, w, bend=(0, 0.10, 0.10), k0=0.62, thick=0.42):
    r, d, b = V(x, y, z), unit(V(*d)), V(*bend)
    h.strand([r - d * 0.12, r + d * ln * 0.3, r + d * ln * 0.68 + b * ln * 0.5, r + d * ln + b * ln], w, w * thick, root=0.95, peak=0.22, point=0.75, out=lambda p, r=r: unit(V(r[0] * 0.8, 0.5, r[2] * 1.2 + 0.25) + V(0, 0, 1e-3)), k0=k0)


def ahoge(h, x=0.04, ln=0.34, s=1):
    """the one lock that won't lie down"""
    h.strand([(x, 0.70, -0.04), (x + s * 0.03, 0.70 + ln * 0.7, -0.06), (x + s * 0.16, 0.70 + ln, -0.12), (x + s * 0.30, 0.66 + ln * 0.8, -0.18)], 0.13, 0.06, root=0.7, peak=0.3, streak=True)


def drawn(h, T, sides=94, n=15, front=70, w=0.36, k=0.84):
    h.cap("pulled", 0.05, 0.03, k=k)
    _pulled(h, T, sides, n, front, w)


def two(h, T, part=True):
    """parted down the middle and drawn to a tie each side; T: the right one"""
    h.cap("pulled", 0.05, 0.03, k=0.84)
    for s in (1, -1):
        B = V(s * T[0], T[1], T[2])
        for p in (274, 292, 312, 334, 356, 18, 42, 66, 88):
            q = p if s > 0 else 540 - p
            h.comb(q, 62 if p in (274, 292) else (80 if p == 312 else 97), B, 0.34)
        if part:
            h.parting(B, s)
        yield s, B


def fade(h, top=0.06, k=1.0, shave=0.014):
    """the sides shaved, hair on top only"""
    h.cap("fade", shave, 0.010, k=k)
    h.cap("top", top, 0.03, k=0.74)


def topmop(h, off=0.10, ln=0.24, w=0.32, flick=0.5, lift=0.05, n=9, side=(0.3, -0.3)):
    """a mop on the top of the head"""
    h.ring([360 * i / n for i in range(n)], 20, 50, w=w, h=0.12, off=(off, off + 0.06), tail=ln, flick=flick, up=lift, side=list(side), j=0.5)
    h.ring([40, 130, 220, 310], 3, 28, w=w * 1.2, h=0.13, off=(off + 0.05, off + 0.10), tail=ln, flick=flick, up=lift, side=list(side), j=0.5)


# ═══ short ════════════════════════════════════════════════════════════════════
@style("pal")
def _():
    """a neat block of hair, the fringe cut in three big steps"""
    h = Hair(101); h.cap("std", 0.08, 0.03)
    smooth(h, off=0.04, w=0.44)
    h.fringe([-0.42, -0.14, 0.16, 0.44], y=[0.10, 0.20, 0.24, 0.12], w=0.38, h=0.13, tip=0.35, point=1.6)
    h.sides(-0.14, 0.26, 0.10, phi=322)
    return h


@style("sleek")
def _():
    """short and sleek: combed forward and over, tight at the nape"""
    h = Hair(102); h.cap("std", 0.05, 0.025)
    smooth(h, (96, 80), 0.28, 0.0, 0.05, side=-0.25)
    sweep(h, 1, ends=((-0.56, 0.12), (-0.42, 0.19), (-0.24, 0.24), (-0.04, 0.28)), w=0.24, t=0.09, x0=0.34, back=((0.46, 0.26),))
    h.sides(-0.02, 0.16, 0.07, phi=324)
    return h


@style("side_part")
def _():
    """a gentleman's side part: a hard line, one side combed over with height"""
    h = Hair(103); h.cap("fade", 0.05, 0.022, k=0.60); h.cap("top", 0.09, 0.04, k=0.7)
    h.ring(BACK(10, -30, 210), 44, 88, w=0.26, h=0.07, off=(0.05, 0.045), tail=0.08, flick=0.05, j=0.15)
    for i, z in enumerate(np.linspace(-0.52, 0.42, 7)):
        k = 1 - abs(z + 0.1) * 0.5
        h.strand([(0.33, 0.60, z), (0.22, 0.78 + 0.05 * k, z * 1.05), (-0.10, 0.86 * k + 0.12, z * 1.10), (-0.42, 0.66, z * 1.02), (-0.62, 0.38, z * 0.85)], 0.25, 0.12, root=0.7, peak=0.35, point=1.5)
    h.strand([(0.30, 0.66, -0.46), (0.05, 0.84, -0.70), (-0.28, 0.66, -0.74), (-0.52, 0.38, -0.55)], 0.24, 0.12, peak=0.4)
    return h


@style("side_shave")
def _():
    """one side shaved close, all the rest thrown over the other"""
    h = Hair(104); h.cap("std", 0.02, 0.012, k=1.0); h.cap("top", 0.08, 0.05, k=0.76)
    for i, (z, y1) in enumerate(((-0.56, -0.02), (-0.42, -0.24), (-0.22, -0.34), (0.0, -0.36), (0.22, -0.30), (0.42, -0.16))):
        h.strand([(0.26, 0.66, z * 0.8), (0.0, 0.84, z * 1.0), (-0.42, 0.72, z * 1.12), (-0.70, 0.34, z * 1.0), (-0.76, (0.3 + y1) / 2 - 0.05, z * 0.9), (-0.72, y1, z * 0.8)], 0.30, 0.14, peak=0.5)
    sweep(h, 1, ends=((-0.54, 0.02), (-0.36, 0.14), (-0.14, 0.23)), x0=0.24, back=())
    h.ring([120, 150, 175], 14, 92, w=0.36, h=0.11, off=(0.08, 0.10), tail=0.16, flick=0.2, side=0.2, j=0.3)
    return h


@style("fringe_short")
def _():
    """cropped, a short straight fringe high on the brow"""
    h = Hair(105); h.cap("fade", 0.06, 0.025, k=0.60)
    short(h, 0.08, 0.12, 0.0, 0.28, 0.08, 0.3)
    blunt(h, 0.33, 8, 0.19, 0.03)
    h.sides(0.06, 0.16, 0.07, phi=324)
    return h


@style("classic_short")
def _():
    """parted at one side, short, a small lift at the front"""
    h = Hair(106); h.cap("fade", 0.06, 0.03, k=0.60)
    short(h, 0.10, 0.15, 0.25, 0.30, 0.09, 0.3)
    sweep(h, -1, ends=((-0.50, 0.24), (-0.32, 0.29), (-0.12, 0.33)), x0=0.32, w=0.27, t=0.13, lift=0.10, back=((0.48, 0.30),))
    h.sides(0.04, 0.16, 0.07, phi=326)
    return h


@style("neat")
def _():
    """combed flat from a middle line, office short"""
    h = Hair(107); h.cap("std", 0.05, 0.025, k=0.8)
    smooth(h, (92, 76), 0.26, 0.0, 0.03)
    parted(h, 0.0, ((0.30, 0.30), (0.50, 0.20)), 0.28, 0.09, 0.67)
    return h


@style("crew")
def _():
    """a crew cut: short sides, a brush on top"""
    h = Hair(108); h.cap("fade", 0.02, 0.012, k=0.60); h.cap("top", 0.07, 0.03, k=0.74)
    for r_, n, ln in ((0.10, 4, 0.18), (0.28, 8, 0.17), (0.44, 11, 0.14)):
        for i in range(n):
            a = 2 * math.pi * (i + 0.5 * (n % 3)) / n
            p = unit(V(math.sin(a) * r_, 0.60, math.cos(a) * r_ * 1.1))
            q = surf(p) + head_n(surf(p)) * 0.04
            h.strand([q, q + V(p[0] * 0.3, 1, p[2] * 0.2 - 0.25) * ln * 0.5, q + V(p[0] * 0.3, 1, p[2] * 0.2 - 0.35) * ln], 0.17, 0.10, root=0.9, peak=0.2, tip=0.45, n=3, k0=0.75, dye=(0.3, 0.8))
    h.fringe([-0.34, -0.17, 0.0, 0.17, 0.34], y=0.36, w=0.19, h=0.08, tip=0.4)
    return h


@style("french_crop")
def _():
    """shaved sides, choppy top combed forward to a short fringe"""
    h = Hair(109); fade(h, 0.07)
    h.ring([200, 235, 270, 305, 340], 2, 44, w=0.32, h=0.12, off=(0.09, 0.13), tail=0.14, flick=0.15, j=0.4)
    h.ring([30, 70, 110, 150], 3, 46, w=0.36, h=0.11, off=(0.09, 0.11), tail=0.10, flick=0.2, j=0.4)
    h.fringe([-0.40, -0.25, -0.10, 0.06, 0.22, 0.38], y=[0.27, 0.31, 0.26, 0.32, 0.27, 0.30], w=0.22, h=0.11, tip=0.35, point=1.5)
    return h


@style("flat_top")
def _():
    """cut level as a table"""
    h = Hair(110); h.cap("fade", 0.02, 0.012, k=0.60)
    for i in range(5):
        for k in range(5):
            x, z = -0.44 + 0.22 * i, -0.46 + 0.22 * k
            y0 = 0.42 if abs(x) > 0.4 or abs(z) > 0.4 else 0.56
            top = 0.96 - 0.02 * ((i + k) % 2)
            h.strand([(x * 0.92, y0, z * 0.92), (x, (y0 + top) / 2, z), (x * 1.04, top, z * 1.04)], 0.25, 0.13, root=1.0, peak=0.3, tip=0.85, point=3, n=3, k0=0.72, out=lambda p, x=x, z=z: unit(V(x, 0, z - 0.02) + V(1e-3, 0, 0)), dye=(0.4, 0.6))
    return h


@style("ivy")
def _():
    """short back and sides, the front swept up and over"""
    h = Hair(111); h.cap("fade", 0.045, 0.02, k=0.60); h.cap("top", 0.08, 0.03, k=0.76)
    h.ring(BACK(9, -30, 210), 46, 86, w=0.24, h=0.07, off=(0.04, 0.045), tail=0.07, flick=0.1, j=0.2)
    h.ring([30, 80, 130, 180, 230], 4, 46, w=0.36, h=0.11, off=(0.09, 0.11), tail=0.12, flick=0.2, side=-0.3, j=0.3)
    up(h, (-0.36, -0.18, 0.0, 0.18, 0.36), 0.26, -0.20, 0.25, 0.14)
    return h


@style("faux_hawk")
def _():
    """short sides rising to a soft ridge down the middle"""
    h = Hair(112); h.cap("fade", 0.05, 0.02, k=0.60)
    h.ring(BACK(10, -34, 214), 40, 88, w=0.27, h=0.08, off=(0.05, 0.05), tail=0.08, flick=0.12, j=0.25)
    for s in (1, -1):
        for z in (-0.50, -0.28, -0.05, 0.18, 0.38):
            spike(h, s * 0.26, 0.52, z, (-s * 0.55, 1.0, -0.15 if z < 0 else 0.25), 0.44, 0.30)
    for z, ln in ((-0.46, 0.46), (-0.22, 0.50), (0.04, 0.46), (0.28, 0.40)):
        spike(h, 0, 0.60, z, (0, 1, -0.25 if z < -0.1 else 0.3), ln, 0.32)
    return h


@style("quiff")
def _():
    """a tall quiff rolling back from the brow"""
    h = Hair(113); h.cap("fade", 0.03, 0.02, k=0.60); h.cap("top", 0.09, 0.04, k=0.74)
    h.ring(BACK(9, -30, 210), 44, 86, w=0.27, h=0.08, off=(0.05, 0.05), tail=0.10, flick=0.12, j=0.2)
    for i, x in enumerate((-0.38, -0.20, -0.01, 0.18, 0.37)):
        k = 1 - abs(x) * 0.8
        h.strand([(x * 0.9, 0.40, -0.56), (x, 0.70, -0.78), (x * 1.05 + 0.03, 0.80 + 0.30 * k, -0.66), (x + 0.06, 0.92 + 0.26 * k, -0.34), (x * 0.95 + 0.10, 0.86 + 0.10 * k, 0.02)], 0.28, 0.16, root=0.7, peak=0.45, point=1.2)
    h.ring([30, 80, 130, 180], 4, 50, w=0.36, h=0.12, off=(0.10, 0.12), tail=0.16, flick=0.25, side=-0.2, j=0.3)
    return h


@style("comb_over")
def _():
    """a sharp shaved line, all of the top laid to one side in a wave"""
    h = Hair(114); h.cap("fade", 0.012, 0.010, k=0.60); h.cap("top", 0.08, 0.03, k=0.72)
    for i, z in enumerate((-0.54, -0.36, -0.16, 0.06, 0.28, 0.46)):
        h.strand([(-0.34, 0.54, z * 0.9), (-0.20, 0.82, z), (0.10, 0.92, z * 1.05), (0.42, 0.78, z * 1.05), (0.62, 0.50, z * 0.95), (0.66, 0.30, z * 0.88)], 0.27, 0.14, root=0.6, peak=0.45, point=1.4)
    return h


@style("two_block")
def _():
    """shaved under, a full round layer dropping over it"""
    h = Hair(115); h.cap("std", 0.02, 0.012, k=1.0); h.cap("top", 0.09, 0.05, k=0.74)
    h.ring([360 * i / 11 for i in range(11)], 6, 62, w=0.40, h=0.12, off=(0.10, 0.13), tail=0.12, flick=0.05, j=0.2)
    parted(h, 0.10, ((0.26, 0.24), (0.44, 0.15), (0.58, 0.06)), 0.27, 0.11)
    return h


@style("hedgehog")
def _():
    """short spikes all over"""
    h = Hair(116); h.cap("std", 0.06, 0.03)
    for th, n, ln, w in ((8, 5, 0.32, 0.28), (32, 10, 0.32, 0.27), (56, 13, 0.28, 0.25), (80, 13, 0.22, 0.23)):
        for i in range(n):
            phi = 360 * (i + 0.5 * (th // 24 % 2)) / n
            if th > 50 and 226 < phi < 314 or th > 70 and 205 < phi < 335:
                continue
            q = scalp(phi, th, 0.02)
            d = head_n(surf(unit(q)))
            spike(h, *q, d + V(0, 0.25, 0.10), ln, w, (0, 0.05, 0.05), thick=0.5)
    h.fringe([-0.42, -0.21, 0.0, 0.21, 0.42], y=[0.24, 0.30, 0.25, 0.30, 0.24], w=0.24, h=0.10)
    return h


@style("windswept")
def _():
    """blown hard to one side"""
    h = Hair(117); h.cap("std", 0.08, 0.03)
    for th0, th1, n, ln, w in ((6, 34, 6, 0.40, 0.42), (26, 62, 9, 0.38, 0.38), (52, 90, 9, 0.28, 0.32)):
        for i in range(n):
            phi = 360 * i / n + th0
            if th0 > 40 and 222 < phi % 360 < 318:
                continue
            a = scalp(phi, th0, 0.08)
            b = scalp(phi, th1, 0.10)
            m = (a + b) / 2 * 1.05
            h.strand([a, m, b + V(-0.05, 0.05, 0.02), b + V(-0.55 * ln, 0.12, 0.10), b + V(-ln, 0.18, 0.16)], w, 0.13, peak=0.4)
    sweep(h, 1, ends=((-0.72, 0.14), (-0.58, 0.20), (-0.36, 0.26)), w=0.30, lift=0.05)
    return h


@style("cowlick")
def _():
    """a round soft mop with one lock standing up"""
    h = Hair(118); h.cap("std", 0.08, 0.03)
    short(h, 0.18, 0.10, 0.0, 0.38, 0.12, 0.3, 0.02, th1=6)
    jag(h, (0.10, 0.19, 0.15, 0.22, 0.20, 0.10), 0.28, 0.11)
    h.sides(-0.24, 0.24, 0.10, phi=320)
    ahoge(h)
    return h


@style("feathered")
def _():
    """light feathers laid back over the ears"""
    h = Hair(119); h.cap("std", 0.07, 0.03)
    for s in (1, -1):
        for th, n in ((22, 6), (44, 7), (66, 7)):
            for i in range(n):
                p0 = -40 + 130 * i / (n - 1)
                p = p0 if s > 0 else 180 - p0
                q = p0 + 34
                e = q if s > 0 else 180 - q
                a, b, c = scalp(p, th, 0.06), scalp((p + e) / 2, th + 12, 0.12), scalp(e, th + 22, 0.12)
                h.strand([a, b, c, c + unit(c - b) * 0.16 + V(0, 0.02, 0)], 0.26, 0.09, peak=0.4)
    parted(h, 0.0, ((0.22, 0.30), (0.42, 0.20), (0.60, 0.06)), 0.24, 0.10, lift=0.03)
    return h


@style("tousled")
def _():
    """thick, thrown forward, one long lock past the brow"""
    h = Hair(120); h.cap("std", 0.08, 0.03)
    tufts(h, ((9, -30, 210, 44, 92, 0.22, 0.35, 0), (9, -40, 220, 18, 68, 0.30, 0.55, 0.10), (6, 0, 360, 3, 40, 0.34, 0.6, 0.2)), 0.42)
    jag(h, (0.10, 0.20, -0.02, 0.20, 0.13), 0.34, 0.13, 0.05)
    h.sides(-0.16, 0.24, 0.10, phi=322, flick=0.1)
    return h


@style("swept_up")
def _():
    """all of it swept up and back like a flame"""
    h = Hair(121); h.cap("std", 0.07, 0.03)
    for th, n, ln, w in ((76, 11, 0.40, 0.32), (52, 10, 0.50, 0.36), (28, 7, 0.52, 0.38)):
        for i in range(n):
            phi = -90 + 360 * (i + 0.5) / n
            q = scalp(phi, min(th, 60) if 225 < phi % 360 < 315 else th, 0.03)
            n_ = head_n(surf(unit(q)))
            d = unit(n_ * 0.55 + V(0, 0.9, 0.55))
            h.strand([q, q + (n_ * 0.7 + V(0, 0.5, 0.2)) * ln * 0.4, q + d * ln * 0.8, q + d * ln + V(0, 0.10, 0.08)], w, 0.14, root=0.85, peak=0.3)
    return h


@style("liberty")
def _():
    """shaved sides, seven tall fans"""
    h = Hair(122); h.cap("fade", 0.014, 0.010, k=0.60)
    for z, y, a, ln in ((-0.46, 0.50, -34, 0.70), (-0.24, 0.62, -16, 0.84), (0.0, 0.66, 0, 0.90), (0.24, 0.60, 20, 0.84), (0.44, 0.44, 42, 0.72), (0.57, 0.20, 66, 0.58)):
        d = (0, math.cos(math.radians(a)), math.sin(math.radians(a)))
        h.strand([V(0, y - 0.06, z), V(0, y, z) + V(*d) * ln * 0.5, V(0, y, z) + V(*d) * ln], 0.34, 0.20, root=1.0, peak=0.05, point=0.4, out=lambda p: V(1, 0, 0), k0=0.6)
    return h


@style("bed")
def _():
    """slept on: flat on one side, up on the other"""
    h = Hair(123); h.cap("std", 0.08, 0.03)
    h.ring([100, 128, 156, 184, 212], 20, 94, w=0.40, h=0.11, off=(0.08, 0.10), tail=0.14, flick=0.15, side=0.3, j=0.4)
    for phi, th, ln, d in ((-36, 40, 0.42, (0.5, 0.8, -0.4)), (-8, 46, 0.46, (1, 0.7, 0)), (22, 44, 0.48, (0.9, 0.8, 0.5)), (54, 50, 0.42, (0.5, 0.5, 0.9)), (10, 74, 0.34, (1, 0.1, 0.1)), (48, 82, 0.32, (0.7, -0.1, 0.7)), (-30, 74, 0.30, (0.9, 0.1, -0.4)), (60, 16, 0.44, (0.3, 1, 0.4)), (330, 14, 0.40, (0.4, 1, -0.3)), (210, 16, 0.32, (-0.6, 0.7, -0.2)), (130, 14, 0.36, (-0.4, 0.7, 0.6))):
        spike(h, *scalp(phi, th, 0.04), d, ln, 0.40, (0.02, 0.05, 0.05))
    jag(h, (0.12, 0.22, 0.16, 0.24, 0.10), 0.32, 0.12, 0.12)
    return h


@style("charmer")
def _():
    """swept back with volume, two loose locks at the front"""
    h = Hair(124); h.cap("std", 0.07, 0.03, k=0.76)
    for i, x in enumerate(np.linspace(-0.50, 0.50, 7)):
        k = 1 - abs(x) * 0.8
        h.strand([(x * 0.92, 0.36, brow(x, 0.62)), (x, 0.62, brow(x, 0.70)), (x * 1.08, 0.80 + 0.14 * k, -0.30), (x * 1.12, 0.76 + 0.10 * k, 0.14), (x * 1.05, 0.44, 0.62), (x * 0.95, 0.02, 0.76), (x * 1.0, -0.22, 0.86)], 0.31, 0.14, root=0.55, peak=0.4, point=1.4, n=8)
    for s in (1, -1):
        for th in (58, 76, 92):
            pts = [scalp(q if s > 0 else 180 - q, th + 4 * i, 0.08) for i, q in enumerate((-32, 5, 45, 72))]
            h.strand(pts + [pts[-1] + V(0, -0.10, 0.10)], 0.29, 0.11, root=0.4, peak=0.4, point=1.2)
        h.strand([(s * 0.10, 0.62, -0.60), (s * 0.20, 0.62, -0.80), (s * 0.34, 0.36, -0.76), (s * 0.40, 0.10, -0.66)], 0.13, 0.07, peak=0.4, streak=True)
    return h


@style("trecky")
def _():
    """flat and shining, sharp points before the ears"""
    h = Hair(125); h.cap("std", 0.055, 0.03, k=0.72)
    smooth(h, (90, 70), 0.40, 0.0, 0.02)
    h.fringe([-0.44, -0.26, -0.08, 0.10, 0.28, 0.45], y=[0.24, 0.29, 0.31, 0.31, 0.29, 0.24], w=0.22, h=0.07, tip=0.7, point=2.5)
    for s in (1, -1):
        h.strand([(s * 0.60, 0.34, -0.30), (s * 0.68, 0.10, -0.24), (s * 0.66, -0.16, -0.34)], 0.18, 0.07, root=1, peak=0.2, point=0.8)
    return h


@style("widow_peak")
def _():
    """a count's: combed back from a deep point on the brow"""
    h = Hair(126); h.cap("std", 0.06, 0.03, k=0.7)
    for x in np.linspace(-0.56, 0.56, 11):
        y0 = 0.22 + 0.30 * min(1, abs(x) / 0.34) if abs(x) < 0.34 else 0.44 - (abs(x) - 0.34) * 0.8
        h.strand([(x * 0.96, y0, brow(x, 0.64)), (x, max(0.58, y0 + 0.1), brow(x, 0.64) * 0.94), (x * 1.02, 0.76, -0.16), (x * 1.0, 0.70, 0.24), (x * 0.95, 0.32, 0.68), (x * 0.9, -0.20, 0.72), (x * 0.9, -0.36, 0.76)], 0.21, 0.09, root=0.35, peak=0.4, point=1.6, n=8)
    for s in (1, -1):
        for th in (66, 82, 96):
            pts = [scalp(q if s > 0 else 180 - q, th + 3 * i, 0.06) for i, q in enumerate((-30, 5, 45, 75))]
            h.strand(pts, 0.26, 0.08, root=0.4, peak=0.4, point=1.4)
    return h


@style("bowl")
def _():
    """a perfect bowl"""
    h = Hair(127); h.cap("std", 0.02, 0.012, k=1.0); h.cap("top", 0.10, 0.05, k=0.8)
    for i in range(16):
        phi = 360 * i / 16 + 5
        f = math.cos(math.radians(phi - 270))
        y = 0.20 if f > 0.3 else 0.02
        a, b = scalp(phi, 4, 0.12), scalp(phi, 40, 0.15)
        c = V(math.cos(math.radians(phi)) * 0.76, 0.30, math.sin(math.radians(phi)) * 0.76)
        h.strand([a, b, c, (c[0] * 0.99, y + 0.02, c[2] * 0.99)], 0.33, 0.10, root=0.45, peak=0.6, tip=0.92, point=4, k0=0.8)
    return h


@style("chestnut_curl")
def _():
    """a soft short cut whose ends all curl under"""
    h = Hair(128); h.cap("std", 0.08, 0.03)
    for th0, th1, n in ((4, 58, 7), (24, 82, 9), (44, 104, 9)):
        for p in (around(-34, 214, n) if th0 > 10 else [360 * i / n for i in range(n)]):
            a, b, c = scalp(p, th0, 0.10), scalp(p, (th0 + th1) / 2, 0.17), scalp(p, th1, 0.15)
            n_ = head_n(surf(unit(c)))
            h.strand([a, b, c, c + V(0, -0.12, 0) - n_ * 0.02, c + V(0, -0.14, 0) - n_ * 0.12], 0.40, 0.14, peak=0.55, point=1.6, tip=0.3)
    sweep(h, 1, w=0.30, t=0.12)
    h.sides(-0.24, 0.26, 0.11, phi=322)
    return h


# ═══ spikes ═══════════════════════════════════════════════════════════════════
@style("spiked")
def _():
    """short stiff spikes combed straight up"""
    h = Hair(130); h.cap("fade", 0.05, 0.025, k=0.60)
    h.ring(BACK(10, -32, 212), 46, 90, w=0.27, h=0.09, off=(0.04, 0.06), tail=0.12, flick=0.2, j=0.3)
    for x in (-0.36, -0.12, 0.12, 0.36):
        for z in (-0.48, -0.24, 0.0, 0.24, 0.44):
            spike(h, x, 0.60 - 0.3 * x * x - 0.35 * max(0, abs(z) - 0.3), z, (x * 0.9, 1, z * 0.45 - 0.05), 0.40 - 0.1 * abs(z), 0.27, (0, 0.05, 0), thick=0.6)
    return h


@style("manga")
def _():
    """the hero's: huge swept points to one side, three across the brow"""
    h = Hair(131); h.cap("std", 0.08, 0.03)
    for p in ((0.10, 0.60, -0.36, (0.50, 1.0, -0.35), 0.86, 0.44), (-0.25, 0.60, -0.26, (-0.35, 1, -0.2), 0.80, 0.44), (0.42, 0.50, -0.12, (1, 0.72, -0.05), 0.80, 0.44), (-0.50, 0.44, -0.10, (-1, 0.72, 0.0), 0.66, 0.42), (0.10, 0.62, 0.06, (0.2, 1, 0.4), 0.88, 0.46), (0.48, 0.40, 0.26, (1, 0.42, 0.5), 0.70, 0.42), (-0.40, 0.48, 0.28, (-0.8, 0.6, 0.65), 0.74, 0.42), (0.05, 0.44, 0.46, (0.1, 0.45, 1), 0.72, 0.44), (0.60, 0.10, 0.10, (1, 0.02, 0.2), 0.46, 0.34), (-0.60, 0.08, 0.14, (-1, 0, 0.3), 0.46, 0.34), (0.34, 0.06, 0.52, (0.6, -0.05, 1), 0.46, 0.36), (-0.30, 0.04, 0.54, (-0.5, -0.1, 1), 0.46, 0.36)):
        spike(h, *p)
    h.nape()
    h.fringe([-0.46, -0.18, 0.12, 0.42], y=[0.02, 0.15, 0.05, 0.14], w=0.36, h=0.13, curl=[-0.06, -0.05, 0.05])
    h.sides(-0.26, 0.26, 0.12, phi=320, flick=0.12)
    return h


@style("atomic")
def _():
    """a burst: spikes thrown out from the back of the crown every way"""
    h = Hair(132); h.cap("std", 0.08, 0.03)
    c = V(0, 0.30, 0.06)
    g = math.pi * (3 - math.sqrt(5))
    for i in range(30):
        y = 1 - 1.35 * (i + 0.5) / 30
        q = math.sqrt(max(0, 1 - y * y))
        d = V(q * math.cos(g * i), y, q * math.sin(g * i))
        if d[2] < -0.45 and d[1] < 0.45 or y < -0.1 and d[2] < 0:
            continue
        s = surf(unit(d))
        spike(h, *(s * 0.98), d + V(0, 0.15, 0.1), 0.66 - 0.16 * (i % 2), 0.36, (0, 0.03, 0.03), thick=0.55)
    jag(h, (0.10, 0.22, 0.14, 0.23, 0.11), 0.30, 0.12)
    h.sides(-0.14, 0.24, 0.10, phi=322, flick=0.14)
    return h


@style("master")
def _():
    """a fighter's: a great crown of points standing straight up, bare temples"""
    h = Hair(133); h.cap("high", 0.07, 0.03)
    for i in range(9):
        a = 360 * i / 9 - 90
        x, z = math.cos(math.radians(a)) * 0.40, math.sin(math.radians(a)) * 0.38
        spike(h, x, 0.52, z, (x * 0.75, 1, z * 0.75), 0.92 - 0.18 * (i % 2), 0.42, (-x * 0.25, 0.1, -z * 0.2), thick=0.6)
    for x, z in ((0.14, -0.10), (-0.14, 0.02), (0.05, 0.20)):
        spike(h, x, 0.64, z, (x * 0.5, 1, z * 0.5), 1.02, 0.42, (0, 0.05, 0), thick=0.6)
    h.ring(BACK(9, -26, 206), 50, 92, w=0.32, h=0.10, off=(0.04, 0.07), tail=0.18, flick=0.3, j=0.3)
    for s in (1, -1):
        h.strand([(s * 0.30, 0.52, -0.52), (s * 0.40, 0.42, -0.62), (s * 0.44, 0.22, -0.60)], 0.18, 0.09, peak=0.3)
    return h


@style("tall_spikes")
def _():
    """four rows of long thin spikes leaning back"""
    h = Hair(134); h.cap("std", 0.07, 0.03)
    for z, a, ln in ((-0.50, -10, 0.62), (-0.26, 8, 0.80), (0.02, 26, 0.84), (0.28, 48, 0.78), (0.46, 74, 0.62)):
        for x in (-0.42, -0.21, 0.0, 0.21, 0.42):
            y = 0.62 - 0.4 * x * x - 0.5 * max(0, z - 0.2)
            spike(h, x, y, z, (x * 0.8, math.cos(math.radians(a)), math.sin(math.radians(a))), ln * (1 - 0.35 * abs(x)), 0.23, (0, 0, 0.08), thick=0.7)
    h.ring(BACK(9, -30, 210), 54, 94, w=0.28, h=0.09, off=(0.04, 0.05), tail=0.12, flick=0.2, j=0.3)
    return h


@style("wild_mane")
def _():
    """a wild man's: spikes down to the middle of the back"""
    h = Hair(135); h.cap("low", 0.08, 0.03)
    for y, n, ln, out, w in ((0.40, 7, 0.60, 0.75, 0.42), (0.10, 7, 0.70, 0.55, 0.42), (-0.20, 6, 0.90, 0.30, 0.40), (-0.42, 5, 1.05, 0.18, 0.38)):
        for i in range(n):
            a = lerp(108, 252, (i + 0.5 * (n % 2)) / n + 0.02) if y < 0 else lerp(80, 280, i / (n - 1))
            p = V(*at(a, 0.62, y))
            o = unit(V(p[0], 0, p[2]))
            h.strand([p, p + o * out * 0.4 + V(0, -0.10 * ln, 0), p + o * out * 0.62 + V(0, -0.55 * ln, 0), p + o * out * (0.85 + 0.2 * (i % 2)) + V(0, -ln, 0)], w, 0.17, root=0.9, peak=0.3, point=0.9)
    for p in ((0.2, 0.6, -0.2, (0.45, 1, 0.1), 0.6, 0.42), (-0.22, 0.6, -0.1, (-0.5, 1, 0.2), 0.62, 0.42), (0, 0.6, 0.24, (0, 0.9, 0.7), 0.66, 0.44), (0.52, 0.36, 0.0, (1, 0.6, 0.3), 0.5, 0.38), (-0.52, 0.36, 0.0, (-1, 0.6, 0.3), 0.5, 0.38)):
        spike(h, *p)
    jag(h, (0.02, 0.18, 0.08, 0.20, 0.04), 0.32, 0.13)
    h.sides(-0.50, 0.26, 0.12, phi=320, flick=0.14)
    return h


@style("scene")
def _():
    """flat razored layers, a long fringe over one eye, spikes at the crown"""
    h = Hair(136); h.cap("low", 0.07, 0.03)
    h.fall([28, 55, 82, 109, 136, 158], [-0.66, -0.84, -0.74], w=0.26, h=0.08, off=0.08, flare=0.05, j=0.4)
    h.ring(BACK(11, -30, 210), 16, 84, w=0.30, h=0.10, off=(0.09, 0.16), tail=0.32, flick=[0.5, 0.8], side=[0.2, -0.2], j=0.5)
    h.ring([20, 70, 120, 170, 220], 3, 34, w=0.30, h=0.11, off=(0.12, 0.20), tail=0.30, flick=0.8, up=0.35, j=0.4)
    eye(h, -1, -0.18)
    h.sides(-0.70, 0.18, 0.08, phi=318, layers=2)
    return h


# ═══ medium ═══════════════════════════════════════════════════════════════════
@style("medium_part")
def _():
    """to the jaw, parted in the middle, tucked smooth"""
    h = Hair(140); h.cap("std", 0.08, 0.03)
    mid(h, 104, 0.05, 0.40, 0.11, 0.16)
    parted(h, 0.0, ((0.34, 0.16), (0.54, -0.04), (0.68, -0.26)), 0.30, 0.12)
    return h


@style("surfer")
def _():
    """sun-dried waves to the jaw, thrown back off the face"""
    h = Hair(141); h.cap("low", 0.08, 0.03)
    h.fall([-6, 22, 50, 78, 104, 130, 158, 186], [-0.52, -0.66, -0.58], w=0.34, h=0.13, off=0.12, top=8, flare=0.10, wave=0.09, j=0.4)
    for s in (1, -1):
        for k, (x, y) in enumerate(((0.42, 0.26), (0.62, 0.02), (0.74, -0.28))):
            h.strand([(s * 0.06, 0.66, -0.30), (s * 0.18, 0.88 - 0.03 * k, -0.52), (s * (x * 0.8 + 0.1), 0.66 - 0.1 * k, -0.54 + 0.08 * k), (s * (x + 0.12), (0.4 + y) / 2, -0.44 + 0.12 * k), (s * x, y, -0.36 + 0.10 * k), (s * (x + 0.10), y - 0.16, -0.26 + 0.1 * k)], 0.30, 0.12, peak=0.45)
    h.ring([60, 110, 0, 180], 3, 50, w=0.42, h=0.12, off=(0.11, 0.17), tail=0.20, flick=0.4, side=[0.4, -0.4], j=0.5)
    return h


@style("mullet")
def _():
    """short on top and at the sides, a proud tail at the back"""
    h = Hair(142); h.cap("fade", 0.06, 0.03, k=0.60)
    short(h, 0.14, 0.4, 0.0, 0.30, 0.10, 0.5)
    h.fall([46, 68, 90, 112, 134], [-0.86, -1.02, -0.94], w=0.32, h=0.12, off=0.08, top=40, flare=0.16, j=0.4)
    up(h, (-0.32, -0.12, 0.10, 0.32), 0.22, 0.05, 0.28, 0.05)
    return h


@style("layered_bob")
def _():
    """a bob in three steps, each turned in"""
    h = Hair(143); h.cap("std", 0.08, 0.03)
    for th0, th1, n, o in ((50, 118, 10, 0.10), (28, 96, 9, 0.15), (6, 70, 8, 0.19)):
        for p in around(-34, 214, n):
            a, b, c = scalp(p, th0, 0.08), scalp(p, (th0 + th1) / 2, o + 0.03), scalp(p, th1, o)
            h.strand([a, b, c, c * V(0.94, 1, 0.94) + V(0, -0.10, 0)], 0.42, 0.12, peak=0.6, tip=0.45, point=2.2)
    blunt(h, 0.22, 6, 0.27, 0.10)
    h.sides(-0.34, 0.28, 0.12, phi=320)
    return h


@style("inverted_bob")
def _():
    """short and stacked behind, long points before the jaw"""
    h = Hair(144); h.cap("std", 0.07, 0.03)
    h.ring(around(20, 160, 7), 40, 92, w=0.36, h=0.11, off=(0.08, 0.10), tail=0.10, flick=0.0, j=0.15)
    h.ring(around(10, 170, 7), 10, 70, w=0.40, h=0.13, off=(0.10, 0.20), tail=0.16, flick=0.0, j=0.15)
    for s in (1, -1):
        for a, y, w in ((104, -0.16, 0.32), (86, -0.34, 0.34), (68, -0.54, 0.34), (50, -0.70, 0.30)):
            h.strand([(s * 0.06, 0.74, -0.05), at(s * a * 0.8, 0.50, 0.68), at(s * a, 0.76, 0.30), at(s * a, 0.80, -0.05), at(s * (a - 6), 0.74, y)], w, 0.12, peak=0.6, point=1.1)
    parted(h, 0.12, ((0.30, 0.20), (0.46, 0.10)), 0.28, 0.11)
    return h


@style("lob")
def _():
    """a long bob brushing the shoulders, dead straight, no fringe"""
    h = Hair(145); h.cap("low", 0.07, 0.03)
    h.fall(around(-22, 202, 11), [-0.56, -0.58], w=0.36, h=0.11, off=0.11, top=10, flare=0.02, tip=0.6)
    parted(h, 0.0, ((0.40, 0.10), (0.60, -0.16), (0.70, -0.46)), 0.30, 0.12)
    h.ring([60, 120, 90], 3, 50, w=0.44, h=0.10, off=(0.11, 0.14), tail=0.1, flick=0.0, j=0.1)
    return h


@style("french_bob")
def _():
    """cut at the cheekbone, thick, with a short full fringe"""
    h = Hair(146); h.cap("std", 0.08, 0.03)
    for p in around(-36, 216, 12):
        a, b, c = scalp(p, 6, 0.10), scalp(p, 46, 0.20), scalp(p, 82, 0.19)
        h.strand([a, b, c, (c[0] * 0.96, -0.16, c[2] * 0.96)], 0.38, 0.14, peak=0.65, tip=0.7, point=3, k0=0.78)
    h.nape(7, th1=108, flick=0.05)
    blunt(h, 0.27, 6, 0.28, 0.06)
    return h


@style("wavy_bob")
def _():
    """a bob in loose waves, parted at the side"""
    h = Hair(147); h.cap("std", 0.08, 0.03)
    h.fall(around(-16, 196, 9), [-0.34, -0.44, -0.38], w=0.38, h=0.14, off=0.14, top=8, flare=0.08, wave=0.11, j=0.3)
    sweep(h, 1, ends=((-0.70, -0.20), (-0.56, 0.04), (-0.36, 0.16)), w=0.32, t=0.14, lift=0.03, back=((0.46, 0.18), (0.64, -0.10)))
    h.ring([40, 90, 140], 3, 50, w=0.44, h=0.12, off=(0.11, 0.18), tail=0.16, flick=0.2, side=[0.4, -0.4], j=0.3)
    h.sides(-0.40, 0.26, 0.12, phi=322, curl=0.05, flick=0.10)
    return h


@style("flip_bob")
def _():
    """to the jaw, every end flicked out"""
    h = Hair(148); h.cap("std", 0.08, 0.03)
    for th0, th1, n in ((8, 92, 9), (34, 108, 9)):
        for p in around(-30, 210, n):
            a, b, c = scalp(p, th0, 0.09), scalp(p, (th0 + th1) / 2, 0.15), scalp(p, th1, 0.09)
            n_ = unit(V(c[0], 0, c[2]))
            h.strand([a, b, c, c + n_ * 0.14 + V(0, -0.14, 0), c + n_ * 0.34 + V(0, -0.10, 0)], 0.40, 0.12, peak=0.5, point=1.0)
    blunt(h, 0.24, 6, 0.27, 0.08)
    h.sides(-0.28, 0.22, 0.10, phi=318, flick=0.16)
    return h


@style("jellyfish")
def _():
    """a round cap cut at the ears over long thin strands"""
    h = Hair(149); h.cap("low", 0.07, 0.03)
    for p in around(-36, 216, 12):
        a, b, c = scalp(p, 6, 0.12), scalp(p, 46, 0.22), scalp(p, 80, 0.23)
        h.strand([a, b, c, (c[0] * 0.95, -0.06, c[2] * 0.95)], 0.40, 0.13, peak=0.65, tip=0.8, point=4, k0=0.8, dye=(5, 6))
    h.fall(around(34, 146, 7), [-1.40, -1.52], w=0.20, h=0.08, off=0.04, top=70, flare=0.04, dye=(0.35, 0.36))
    blunt(h, 0.24, 7, 0.24, 0.06)
    front(h, -0.95, 0.58, 0.17, 0.08, n=1)
    return h


@style("mash")
def _():
    """a round mushroom of soft hair to the brows"""
    h = Hair(150); h.cap("std", 0.02, 0.012, k=1.0); h.cap("top", 0.10, 0.05, k=0.78)
    for th0, th1, n in ((3, 52, 8), (18, 68, 14)):
        for i in range(n):
            p = 360 * (i + 0.5) / n
            a, b, c = scalp(p, th0, 0.12), scalp(p, (th0 + th1) / 2, 0.20), scalp(p, th1, 0.17)
            h.strand([a, b, c, (c[0] * 0.97, min(c[1] - 0.10, 0.20) if math.sin(math.radians(p)) < -0.5 else c[1] - 0.14, c[2] * 0.97)], 0.34, 0.12, peak=0.6, tip=0.35, point=1.8)
    return h


@style("curtains_long")
def _():
    """curtains to the chin, thick waves behind them"""
    h = Hair(151); h.cap("low", 0.08, 0.03)
    h.ring(BACK(9, -20, 200), 12, 104, w=0.40, h=0.13, off=(0.09, 0.15), tail=0.30, flick=0.25, side=[0.3, -0.3], j=0.4)
    h.nape(7, tail=0.24, flick=0.4)
    parted(h, 0.0, ((0.28, 0.26), (0.48, 0.10), (0.64, -0.14), (0.66, -0.44)), 0.30, 0.13, 0.74, 0.05)
    return h


@style("wolf_long")
def _():
    """a wolf cut grown out: shaggy crown, thin long ends"""
    h = Hair(152); h.cap("low", 0.08, 0.03)
    h.fall([34, 56, 78, 100, 122, 146], [-1.10, -1.34, -1.20], w=0.28, h=0.10, off=0.08, top=40, flare=0.14, wave=0.03, j=0.4)
    tufts(h, ((9, -30, 210, 26, 92, 0.34, 0.65, 0), (7, 0, 360, 3, 50, 0.34, 0.6, 0.10)), 0.38, 0.13)
    jag(h, (-0.02, 0.14, 0.08, 0.20, 0.16, 0.02), 0.27, 0.11, 0.0)
    h.sides(-0.62, 0.22, 0.10, phi=320, flick=0.12, layers=2)
    return h


@style("shoulder_layers")
def _():
    """to the shoulders in feathered layers that curve round the face"""
    h = Hair(153); h.cap("low", 0.08, 0.03)
    h.fall(around(8, 172, 8), [-0.58, -0.66], w=0.40, h=0.12, off=0.12, flare=0.10, j=0.3)
    h.ring(BACK(9, -30, 210), 8, 86, w=0.42, h=0.13, off=(0.10, 0.18), tail=0.30, flick=0.35, j=0.3)
    for s in (1, -1):
        for x, y, c in ((0.44, 0.10, 0.02), (0.62, -0.16, 0.0), (0.72, -0.44, -0.10)):
            h.strand([(s * 0.04, 0.70, -0.14), (s * 0.12, 0.84, -0.46), (s * (x * 0.9), 0.56, brow(x * 0.8) * 1.05), (s * (x + 0.06), (0.4 + y) / 2, brow(x) * 1.0), (s * (x + c), y, brow(x) * 1.0), (s * (x - 0.10), y - 0.14, brow(x) * 1.05)], 0.28, 0.12, peak=0.5)
    return h


@style("half_up")
def _():
    """the top tied back in a tuft, the rest loose to the shoulder"""
    h = Hair(154); h.cap("low", 0.07, 0.03)
    h.fall(around(6, 174, 8), [-0.56, -0.68], w=0.38, h=0.12, off=0.10, top=50, flare=0.10, j=0.3)
    T = V(0, 0.52, 0.56)
    for p in (250, 270, 290, 310, 330, 230, 210, 350, 190, 10, 170):
        h.comb(p, 62 if 226 < p < 314 else 70, T, 0.34)
    h.band((0, 0.54, 0.62), 0.13, (0, 0.6, 0.8), 0.05)
    h.tail((0, 0.55, 0.62), [(0, 0.72, 0.82), (0, 0.40, 1.02), (0, 0.05, 1.0)], 0.24, 0.12, 6, 0.12)
    h.sides(-0.50, 0.22, 0.10, phi=318)
    wisps(h, y=0.18)
    return h


@style("messy_bob")
def _():
    """a bob that was slept in"""
    h = Hair(155); h.cap("std", 0.08, 0.03)
    tufts(h, ((9, -20, 200, 40, 116, 0.26, 0.30, 0), (9, -34, 214, 12, 96, 0.32, 0.45, 0), (6, 0, 360, 2, 54, 0.30, 0.5, 0.1)), 0.42, 0.13, 0.9, (0.5, -0.5, 0.2, -0.3))
    jag(h, (0.02, 0.16, 0.20, 0.10, 0.22, 0.06), 0.28, 0.12, curl=[0.05, -0.06, 0.02])
    h.sides(-0.36, 0.26, 0.12, phi=320, flick=0.14, curl=-0.06)
    return h


@style("asym_bob")
def _():
    """cropped at one ear, to the collar at the other"""
    h = Hair(156); h.cap("std", 0.07, 0.03)
    for i, a in enumerate(np.linspace(-96, 262, 14)):
        y = lerp(0.02, -0.62, min(1, max(0, (math.sin(math.radians(-a)) + 1) / 2)))
        if abs(a) < 40 or a > 322:
            continue
        h.strand([(0.10, 0.74, 0.0), at(a, 0.52, 0.66), at(a, 0.77, 0.28), at(a, 0.79, (0.1 + y) / 2), at(a + 4, 0.74, y)], 0.38, 0.12, peak=0.6, tip=0.25, point=1.6)
    sweep(h, 1, ends=((-0.64, -0.40), (-0.54, -0.12), (-0.38, 0.12), (-0.16, 0.22)), x0=0.34, w=0.32)
    return h


# ═══ long ═════════════════════════════════════════════════════════════════════
@style("true_blue")
def _():
    """long and full with a winged fringe and flicked ends"""
    h = Hair(160); h.cap("low", 0.08, 0.03)
    long(h, -1.30, 7, flare=0.24, over=0.42)
    h.fringe([-0.50, -0.30, -0.10, 0.12, 0.34, 0.52], y=[0.04, 0.16, 0.22, 0.20, 0.14, 0.03], w=0.30, h=0.12, curl=[-0.10, -0.06, -0.02, 0.03, 0.07, 0.10])
    h.sides(-0.66, 0.24, 0.11, phi=318, flick=0.12)
    return h


@style("straight_part")
def _():
    """long and straight from a middle parting, brow bare"""
    h = Hair(161); h.cap("low", 0.07, 0.03)
    long(h, -1.42, 8, flare=0.02, w=0.40, t=0.11, tip=0.3, j=0.1)
    parted(h, 0.0, ((0.44, 0.10), (0.62, -0.10), (0.70, -0.42)), 0.30, 0.11)
    front(h, -1.05, 0.58, 0.22, 0.09, n=1)
    return h


@style("glossy")
def _():
    """a heavy curtain of hair to the waist, swept from one side"""
    h = Hair(162); h.cap("low", 0.08, 0.03)
    long(h, -1.95, 7, flare=0.05, w=0.50, t=0.14, over=0.28, tip=0.35)
    sweep(h, -1, ends=((-0.68, -0.34), (-0.56, -0.02), (-0.38, 0.14), (-0.14, 0.23)), w=0.34, t=0.14)
    front(h, -0.80, 0.60, 0.24, 0.10, n=1)
    return h


@style("very_long")
def _():
    """to the knees, a straight fringe"""
    h = Hair(163); h.cap("low", 0.08, 0.03)
    h.fall(around(34, 146, 6), [-2.50, -2.75, -2.62], w=0.46, h=0.13, off=0.11, flare=0.10, j=0.3)
    h.fall(around(22, 158, 6), [-1.7, -2.0], w=0.44, h=0.13, off=0.17, top=8, flare=0.16, j=0.3)
    h.ring([-26, -8, 8, 172, 188, 206], 20, 104, w=0.38, h=0.12, off=(0.08, 0.13), tail=0.26, flick=0.1, j=0.2)
    blunt(h, 0.22, 7, 0.25)
    h.sides(-0.56, 0.24, 0.11, phi=318)
    return h


@style("long_and_straight")
def _():
    """long with a jagged fringe and locks before each shoulder"""
    h = Hair(164); h.cap("low", 0.08, 0.03)
    long(h, -1.60, 7, flare=0.08)
    jag(h, (0.02, 0.14, 0.05, 0.21, 0.10, 0.18, 0.03), 0.23, 0.11)
    front(h, -1.10, 0.58, 0.22, 0.10, n=2)
    return h


@style("side_part_long")
def _():
    """long from a deep side parting, a wave over the brow"""
    h = Hair(165); h.cap("low", 0.08, 0.03)
    long(h, -1.30, 7, wave=0.03, flare=0.12)
    sweep(h, 1, ends=((-0.74, -0.52), (-0.68, -0.18), (-0.54, 0.06), (-0.30, 0.20)), w=0.34, t=0.15, lift=0.08, x0=0.38, back=((0.52, 0.18), (0.66, -0.16)))
    return h


@style("flowing")
def _():
    """long hair caught by the wind, streaming to one side"""
    h = Hair(166); h.cap("low", 0.08, 0.03)
    for i, a in enumerate(around(100, 262, 9)):
        y = -0.95 - 0.12 * (i % 3)
        h.strand([at(a, 0.58, 0.46), at(a, 0.72, 0.16), V(*at(a, 0.78, -0.24)) + V(-0.06, 0, 0.04), V(*at(a, 0.80, -0.62)) + V(-0.26, 0, 0.12), V(*at(a, 0.82, y)) + V(-0.62, 0.05, 0.26), V(*at(a, 0.84, y)) + V(-0.95, -0.10, 0.34)], 0.40, 0.14, peak=0.5, point=1.3)
    h.ring(BACK(8, -34, 214), 6, 84, w=0.44, h=0.13, off=(0.10, 0.17), tail=0.30, flick=0.35, side=0.35, j=0.3)
    sweep(h, 1, ends=((-0.78, 0.06), (-0.62, 0.12), (-0.40, 0.20)), w=0.30, lift=0.06)
    h.sides(-0.30, 0.22, 0.10, phi=320)
    return h


@style("loose")
def _():
    """long and loose, each lock on its own"""
    h = Hair(167); h.cap("low", 0.08, 0.03)
    h.fall(around(26, 154, 9), [-1.0, -1.45, -1.2, -1.6], w=0.25, h=0.12, off=0.10, flare=0.16, wave=0.05, j=0.6, top=14)
    h.ring(BACK(9, -32, 212), 5, 96, w=0.34, h=0.12, off=(0.09, 0.17), tail=0.34, flick=0.3, side=[0.3, -0.3], j=0.5)
    parted(h, -0.10, ((0.30, 0.18), (0.50, 0.0), (0.66, -0.30)), 0.24, 0.11)
    front(h, -0.86, 0.60, 0.16, 0.08, 0.05, n=2)
    return h


@style("dreamy")
def _():
    """a cloud of big soft waves"""
    h = Hair(168); h.cap("low", 0.09, 0.03)
    h.fall(around(18, 162, 6), [-1.05, -1.25], w=0.52, h=0.20, off=0.16, flare=0.26, wave=0.13, j=0.3)
    h.fall(around(0, 180, 7), [-0.50, -0.62], w=0.48, h=0.19, off=0.22, top=6, flare=0.16, wave=0.12, j=0.3)
    h.ring([20, 90, 160], 2, 50, w=0.50, h=0.14, off=(0.13, 0.22), tail=0.16, flick=0.2, j=0.3)
    for s in (1, -1):
        for x, y in ((0.34, 0.16), (0.56, -0.08), (0.74, -0.40)):
            h.strand([(s * 0.0, 0.72, -0.14), (s * 0.08, 0.90, -0.48), (s * x * 0.75, 0.66, brow(x * 0.7) * 1.1), (s * (x + 0.10), (0.4 + y) / 2, brow(x) * 1.12), (s * (x - 0.02), y, brow(x) * 1.0), (s * (x + 0.10), y - 0.14, brow(x) * 1.05)], 0.34, 0.16, peak=0.5)
    return h


@style("wavy_part")
def _():
    """waves to the shoulder blades from a middle parting"""
    h = Hair(169); h.cap("low", 0.08, 0.03)
    h.fall(around(24, 156, 7), [-0.95, -1.15], w=0.42, h=0.15, off=0.12, top=8, flare=0.12, wave=0.10, j=0.3)
    h.ring([-26, -6, 14, 166, 186, 206], 14, 104, w=0.38, h=0.13, off=(0.09, 0.15), tail=0.30, flick=0.3, side=[0.4, -0.4], j=0.3)
    parted(h, 0.0, ((0.36, 0.20), (0.56, 0.02)), 0.32, 0.13)
    front(h, -0.80, 0.58, 0.24, 0.11, 0.07, n=1)
    return h


@style("mermaid")
def _():
    """crimped waves to the waist, a plait across the crown"""
    h = Hair(170); h.cap("low", 0.08, 0.03)
    h.fall(around(26, 154, 8), [-1.75, -2.0, -1.85], w=0.36, h=0.15, off=0.12, top=20, flare=0.16, wave=0.08, j=0.2)
    h.ring([-26, -6, 14, 166, 186, 206], 14, 104, w=0.38, h=0.13, off=(0.09, 0.15), tail=0.28, flick=0.2, side=[0.4, -0.4], j=0.3)
    h.loc([scalp(p, t, 0.10) for p, t in ((-14, 74), (-40, 48), (-75, 30), (-110, 34), (-140, 52), (-168, 76))], 0.115, 9, 1.0, 6, dye=(5, 6))
    parted(h, 0.0, ((0.42, 0.14), (0.62, -0.10)), 0.28, 0.11)
    front(h, -1.10, 0.58, 0.22, 0.10, 0.08, n=1)
    return h


@style("one_shoulder")
def _():
    """all of it brought forward over one shoulder"""
    h = Hair(171); h.cap("low", 0.07, 0.03)
    for i, a in enumerate((-150, -170, 170, 150, 130, 112)):  # (round the back to the head's left)
        h.strand([(0.10, 0.72, 0.05), at(a, 0.56, 0.60), at(a, 0.75, 0.20), at(lerp(a % 360, 262, 0.45), 0.80, -0.14), at(lerp(a % 360, 262, 0.85), 0.84, -0.42)], 0.42, 0.13, peak=0.55, tip=0.5, point=1.6)
    for k, (x, z, y) in enumerate(((-0.50, -0.62, -1.40), (-0.66, -0.64, -1.25), (-0.80, -0.62, -1.05), (-0.58, -0.70, -1.20))):
        h.strand([at(-78 - 8 * k, 0.72, 0.34), at(-74 - 6 * k, 0.80, -0.05), (x - 0.04, -0.42, z * 0.92), (x + 0.02, -0.80, z), (x, y, z)], 0.36, 0.14, peak=0.5, point=1.4)
    sweep(h, 1, ends=((-0.66, -0.10), (-0.50, 0.08), (-0.30, 0.18)), w=0.32, back=((0.46, 0.22), (0.62, 0.06)))
    return h


@style("princess")
def _():
    """long curls, the top drawn back under a bow of its own hair"""
    h = Hair(172); h.cap("low", 0.08, 0.03)
    for a in around(116, 244, 6):
        h.ringlet([at(a, 0.72, 0.10), at(a, 0.80, -0.3), at(a, 0.86, -0.8), at(a, 0.86, -1.45)], 0.17, 4.5, 0.62, 0.8)
    T = V(0, 0.34, 0.68)
    for p in around(-60, 240, 11):
        h.comb(p, 64 if 226 < p % 360 < 314 else 80, T, 0.36)
    for s in (1, -1):
        h.strand([(0, 0.40, 0.74), (s * 0.22, 0.58, 0.80), (s * 0.44, 0.46, 0.76), (s * 0.30, 0.32, 0.80), (0, 0.38, 0.80)], 0.20, 0.10, root=0.6, tip=0.6, point=3)
        h.strand([(0, 0.38, 0.78), (s * 0.14, 0.18, 0.86), (s * 0.22, -0.06, 0.88)], 0.18, 0.08)
        h.ringlet([(s * 0.60, 0.20, -0.42), (s * 0.68, -0.1, -0.46), (s * 0.64, -0.62, -0.58)], 0.11, 3.5, 0.6, 0.8)
    wisps(h, y=0.20, w=0.17)
    return h


@style("warrior")
def _():
    """long and rough, half of it tied high, two thin plaits at the front"""
    h = Hair(173); h.cap("low", 0.08, 0.03)
    h.fall(around(24, 156, 7), [-1.0, -1.3, -1.15], w=0.36, h=0.13, off=0.10, top=50, flare=0.16, j=0.5)
    h.ring([-26, -6, 14, 166, 186, 206], 40, 104, w=0.36, h=0.12, off=(0.08, 0.13), tail=0.30, flick=0.3, j=0.4)
    T = V(0, 0.66, 0.34)
    for p in around(-80, 236, 13):
        h.comb(p, 62 if 226 < p % 360 < 314 else 66, T, 0.32)
    h.band((0, 0.76, 0.40), 0.13, (0, 0.8, 0.6), 0.05)
    h.tail((0, 0.76, 0.40), [(0, 0.98, 0.60), (0, 0.80, 0.90), (0, 0.40, 1.0)], 0.24, 0.12, 6, 0.13)
    for s in (1, -1):
        h.loc([(s * 0.52, 0.40, -0.44), (s * 0.66, 0.05, -0.42), (s * 0.62, -0.45, -0.56), (s * 0.60, -0.95, -0.60)], 0.055, 8, 0.7)
    return h


@style("eye_cover")
def _():
    """thick and dark, one eye lost behind the fringe"""
    h = Hair(174); h.cap("low", 0.08, 0.03)
    mid(h, 106, 0.25, 0.42, 0.13, 0.26, j=0.5)
    eye(h, 1, -0.26)
    h.sides(-0.40, 0.24, 0.11, phi=320)
    return h


# ═══ tied ═════════════════════════════════════════════════════════════════════
@style("pony_simple")
def _():
    """a straight ponytail at the back of the head, blunt fringe"""
    h = Hair(180); drawn(h, (0, 0.16, 0.70), 90, 17)
    h.band((0, 0.16, 0.76), 0.13, (0, 0, 1), 0.05)
    h.tail((0, 0.16, 0.74), [(0, 0.18, 0.96), (0, -0.25, 1.06), (0, -0.90, 0.98), (0, -1.25, 0.94)], 0.26, 0.13, 7, 0.13)
    blunt(h, 0.23, 7, 0.24, 0.12)
    h.sides(-0.30, 0.18, 0.09, phi=318)
    return h


@style("pony_action")
def _():
    """high and bouncy, the tail kicked out in points"""
    h = Hair(181); drawn(h, (0, 0.64, 0.42))
    h.band((0, 0.74, 0.54), 0.15, (0, 0.7, 0.7), 0.055)
    for i in range(9):
        a = 2 * math.pi * i / 9
        x, y = math.cos(a), math.sin(a)
        h.strand([(0, 0.74, 0.56), (x * 0.16, 0.86 + y * 0.14, 0.82), (x * 0.24, 0.60 + y * 0.18, 1.12 - 0.05 * y), (x * 0.38, 0.10 + y * 0.24, 1.22), (x * 0.60, -0.22 + y * 0.22, 1.42)], 0.28, 0.15, root=0.5, peak=0.45, out=lambda p: unit(V(p[0], p[1] - 0.5, 0.2)), k0=0.72, dye=(0.5, 0.85))
    jag(h, (0.03, 0.17, 0.12, 0.21, 0.04), 0.28, 0.11, 0.0)
    h.sides(-0.36, 0.18, 0.09, phi=316, flick=0.10)
    return h


@style("pony_side")
def _():
    """swept to a ponytail over one shoulder"""
    h = Hair(182); T = V(-0.56, -0.12, 0.38); drawn(h, tuple(T), 90, 17)
    h.band(T + V(-0.06, -0.03, 0.03), 0.12, (1, 0.5, -0.4), 0.05)
    h.tail(tuple(T + V(-0.06, -0.03, 0.03)), [(-0.86, -0.20, 0.30), (-0.94, -0.44, -0.20), (-0.74, -0.66, -0.66), (-0.66, -1.25, -0.72)], 0.26, 0.13, 7, 0.12)
    sweep(h, -1, w=0.30)
    h.sides(-0.26, 0.17, 0.08, phi=318)
    return h


@style("pony_short")
def _():
    """a stub of a tail, loose bits escaping"""
    h = Hair(183); drawn(h, (0, 0.10, 0.70), 88, 17)
    h.band((0, 0.10, 0.74), 0.11, (0, 0, 1), 0.045)
    for i in range(7):
        a = 2 * math.pi * i / 7
        h.strand([(0, 0.10, 0.74), (math.cos(a) * 0.14, 0.12 + math.sin(a) * 0.14, 0.92), (math.cos(a) * 0.24, 0.04 + math.sin(a) * 0.22, 1.10)], 0.20, 0.10, root=0.5, peak=0.4)
    parted(h, 0.08, ((0.26, 0.20), (0.44, 0.02)), 0.22, 0.10)
    h.ring([40, 70, 110, 140], 96, 112, w=0.12, h=0.06, off=(0.05, 0.08), tail=0.18, flick=0.5, j=0.5)
    return h


@style("pony_bubble")
def _():
    """a ponytail tied again and again into bubbles"""
    h = Hair(184); drawn(h, (0, 0.62, 0.44))
    P = [(0, 0.72, 0.58), (0, 0.62, 0.92), (0, 0.22, 1.08), (0, -0.24, 1.08), (0, -0.68, 1.02), (0, -1.08, 0.96)]
    h.band(P[0], 0.14, (0, 0.6, 0.8), 0.05)
    for i in range(5):
        a, b = V(*P[i]), V(*P[i + 1])
        c = (a + b) / 2
        ax = unit(b - a)
        for k in range(6):
            t = 2 * math.pi * k / 6
            e1 = V(1, 0, 0)
            e2 = np.cross(ax, e1)
            o = e1 * math.cos(t) + e2 * math.sin(t)
            h.strand([a + o * 0.05, lerp(a, b, 0.28) + o * 0.19, lerp(a, b, 0.72) + o * 0.19, b + o * 0.05], 0.23, 0.09, root=0.5, tip=0.5, peak=0.5, point=2, out=lambda p, o=o: o, n=5, k0=0.85, dye=(0, 1e-3) if i > 2 else (5, 6), streak=i % 2 == 1)
        h.band(P[i + 1], 0.09, tuple(ax), 0.04)
    h.tail(P[5], [(0, -1.25, 0.96), (0, -1.45, 0.94)], 0.13, 0.07, 5, 0.06)
    wisps(h, y=0.18, w=0.16)
    h.sides(-0.34, 0.16, 0.08, phi=316)
    return h


@style("pony_wrapped")
def _():
    """a long low tail wrapped in cloth to its end"""
    h = Hair(185); drawn(h, (0, -0.16, 0.66), 84, 19, 64)
    P = [(0, -0.22, 0.74), (0, -0.50, 0.88), (0, -1.0, 0.86), (0, -1.55, 0.82)]
    h.tail(P[0], P[1:], 0.17, 0.10, 6, 0.09)
    for i in range(9):
        t = 0.08 + 0.09 * i
        y = lerp(-0.30, -1.36, t / 0.8)
        z = float(np.interp(-y, [0.22, 0.50, 1.0, 1.55], [0.74, 0.88, 0.86, 0.82]))
        h.band((0, y, z), 0.115, (0, 1, 0.18 * (-1) ** i), 0.045, k=0.36)
    middle(h, 0.16, 0.06)
    return h


@style("samurai")
def _():
    """the shaved crown is grown out now: a high tail bound upright, a few locks loose"""
    h = Hair(186); drawn(h, (0, 0.70, 0.30), 96, 16, 68)
    for y in (0.80, 0.88, 0.96):
        h.band((0, y, 0.32 + (y - 0.8) * 0.3), 0.105, (0, 1, 0.3), 0.045, k=0.4)
    for i in range(8):
        a = 2 * math.pi * i / 8
        x, z = math.cos(a), math.sin(a)
        h.strand([(0, 0.98, 0.36), (x * 0.16, 1.24, 0.42 + z * 0.14), (x * 0.36, 1.22, 0.62 + z * 0.24), (x * 0.52, 0.86, 0.86 + z * 0.26), (x * 0.50, 0.50, 0.98 + z * 0.22)], 0.24, 0.12, root=0.4, peak=0.5, out=lambda p: unit(p - V(0, 0.8, 0.5)))
    for s, x, y in ((1, 0.34, 0.06), (-1, 0.42, -0.10)):
        h.strand([(s * 0.14, 0.56, -0.60), (s * 0.24, 0.50, -0.74), (s * x, 0.26, -0.68), (s * (x + 0.02), y, -0.62)], 0.13, 0.07, peak=0.4)
    return h


@style("pigtails")
def _():
    """two low tails before the shoulders"""
    h = Hair(187)
    for s, B in two(h, (0.52, -0.20, 0.30)):
        h.band(B + V(s * 0.05, -0.05, 0), 0.11, (s * 0.5, 1, 0), 0.05)
        h.tail(tuple(B + V(s * 0.05, -0.04, 0)), [(s * 0.78, -0.36, 0.05), (s * 0.80, -0.56, -0.48), (s * 0.64, -0.90, -0.72), (s * 0.60, -1.15, -0.70)], 0.23, 0.12, 6, 0.11)
    jag(h, (0.06, 0.18, 0.22, 0.22, 0.18, 0.06), 0.26, 0.10)
    return h


@style("pigtails_short")
def _():
    """two short tufts sticking out at the sides"""
    h = Hair(188)
    for s, B in two(h, (0.56, 0.34, 0.16)):
        h.band(B + V(s * 0.06, 0.02, 0), 0.10, (s, 0.2, 0), 0.05)
        for i in range(6):
            a = 2 * math.pi * i / 6
            o = V(0, math.cos(a), math.sin(a))
            h.strand([B + V(s * 0.06, 0.02, 0), B + V(s * 0.26, 0.02, 0) + o * 0.13, B + V(s * 0.46, -0.08, 0) + o * 0.18, B + V(s * 0.56, -0.24, 0.02) + o * 0.16], 0.22, 0.11, root=0.5, peak=0.45, out=lambda p, o=o: o)
    blunt(h, 0.24, 7, 0.24)
    h.sides(-0.24, 0.18, 0.09, phi=316)
    return h


@style("twintails_long")
def _():
    """twin tails to the knees, a centre lock and long front locks"""
    h = Hair(189)
    for s, B in two(h, (0.56, 0.50, 0.12)):
        h.band(B + V(s * 0.10, 0.05, 0.02), 0.15, (s, 0.4, 0), 0.07, k=0.3)
        h.tail(tuple(B + V(s * 0.08, 0.05, 0.02)), [(s * 0.98, 0.62, 0.20), (s * 1.24, 0.10, 0.34), (s * 1.28, -0.9, 0.40), (s * 1.16, -1.9, 0.38), (s * 1.06, -2.4, 0.34)], 0.32, 0.15, 7, 0.17)
    middle(h, 0.18, 0.02)
    front(h, -0.75, 0.56, 0.16, 0.08, n=1)
    return h


@style("drills")
def _():
    """twin tails in great corkscrews"""
    h = Hair(190)
    for s, B in two(h, (0.56, 0.42, 0.14)):
        h.band(B + V(s * 0.08, 0.02, 0), 0.14, (s, 0.3, 0), 0.055)
        h.ringlet([B + V(s * 0.14, 0.02, 0), (s * 0.92, 0.30, 0.18), (s * 1.02, -0.2, 0.20), (s * 1.02, -1.05, 0.18)], 0.27, 5, 0.66, 0.45, 6)
    blunt(h, 0.24, 7, 0.24)
    for s in (1, -1):
        h.ringlet([(s * 0.60, 0.22, -0.42), (s * 0.66, -0.05, -0.44), (s * 0.64, -0.46, -0.48)], 0.10, 3, 0.6, 0.7)
    return h


@style("moon_buns")
def _():
    """two round buns, each with a long thin tail"""
    h = Hair(191)
    for s, B in two(h, (0.44, 0.68, 0.10)):
        h.bun(B + V(s * 0.10, 0.12, 0.0), 0.25, 7)
        h.tail(tuple(B + V(s * 0.20, 0.04, 0.10)), [(s * 0.88, 0.62, 0.26), (s * 1.02, 0.0, 0.40), (s * 1.0, -1.0, 0.48), (s * 0.92, -1.9, 0.46)], 0.17, 0.09, 5, 0.08)
    h.fringe([-0.50, -0.34, -0.17, 0.0, 0.17, 0.34, 0.50], y=[0.02, 0.15, 0.21, 0.24, 0.21, 0.15, 0.02], w=0.24, h=0.10, root_x=0.0)
    h.sides(-0.28, 0.18, 0.09, phi=316)
    return h


@style("half_buns")
def _():
    """two little buns, the rest worn down"""
    h = Hair(192); h.cap("low", 0.07, 0.03)
    h.fall(around(4, 176, 9), [-0.56, -0.66], w=0.36, h=0.12, off=0.10, top=40, flare=0.08, j=0.3)
    for s in (1, -1):
        B = V(s * 0.40, 0.68, 0.06)
        for p in (274, 294, 316, 338, 0, 24, 50, 76):
            h.comb(p if s > 0 else 540 - p, 62 if p in (274, 294) else 62, B, 0.32)
        h.bun(B + V(s * 0.06, 0.12, 0), 0.20, 6)
    jag(h, (0.06, 0.19, 0.14, 0.21, 0.19, 0.06), 0.26, 0.10)
    h.sides(-0.52, 0.24, 0.11, phi=318)
    return h


@style("bun_low")
def _():
    """a smooth knot at the nape, a parting"""
    h = Hair(193); h.cap("pulled", 0.05, 0.03, k=0.84)
    _pulled(h, (0, -0.16, 0.66), 86, 19, 60, 0.38)
    h.bun((0, -0.20, 0.80), 0.27, 8, 0.8)
    parted(h, 0.10, ((0.34, 0.26), (0.54, 0.06)), 0.30, 0.10, 0.68)
    return h


@style("bun_high")
def _():
    """a round bun on the crown, a full fringe"""
    h = Hair(194); drawn(h, (0, 0.70, 0.24), 97, 16)
    h.band((0, 0.74, 0.26), 0.18, (0, 1, 0.3), 0.05)
    h.bun((0, 0.96, 0.32), 0.31, 8)
    jag(h, (0.06, 0.18, 0.23, 0.17, 0.22, 0.18, 0.06), 0.23, 0.10)
    h.sides(-0.40, 0.16, 0.08, phi=316)
    return h


@style("bun_messy")
def _():
    """pinned up in a hurry, ends sticking out"""
    h = Hair(195); drawn(h, (0, 0.60, 0.44), 92, 15)
    h.bun((0, 0.76, 0.52), 0.27, 6)
    for i, d in enumerate(((0.6, 0.7, 0.2), (-0.7, 0.5, 0.3), (0.2, 1, -0.1), (-0.25, 0.9, 0.6), (0.7, 0.1, 0.7), (-0.4, 0.1, 1), (0.3, 0.4, 1))):
        d = unit(V(*d))
        c = V(0, 0.76, 0.52) + d * 0.18
        h.strand([c, c + d * 0.18 + V(0, 0.04, 0), c + d * 0.34 + V(0.04 * (-1) ** i, -0.02, 0.02)], 0.17, 0.08, root=0.8, peak=0.3)
    wisps(h, (-0.44, -0.25, 0.02, 0.24, 0.46), 0.15, 0.16)
    h.sides(-0.34, 0.14, 0.07, phi=318, curl=0.06, flick=0.10)
    h.ring([50, 88, 128], 98, 112, w=0.11, h=0.05, off=(0.05, 0.07), tail=0.16, flick=0.5, j=0.6)
    return h


@style("updo")
def _():
    """rolled and pinned high in a crown of coils"""
    h = Hair(196); drawn(h, (0, 0.68, 0.22), 96, 16, 64)
    for i in range(6):
        a = 2 * math.pi * i / 6
        h.bun((math.cos(a) * 0.27, 0.76, 0.18 + math.sin(a) * 0.27), 0.18, 5, 0.9, i)
    h.bun((0, 0.94, 0.18), 0.21, 6, 0.9)
    for s in (1, -1):
        h.ringlet([(s * 0.58, 0.24, -0.40), (s * 0.66, -0.05, -0.40), (s * 0.63, -0.55, -0.46)], 0.075, 4, 0.6, 0.8)
    sweep(h, 1, ends=((-0.58, 0.14), (-0.40, 0.24)), w=0.26, t=0.10, back=((0.48, 0.24),))
    return h


@style("top_knot_full")
def _():
    """long hair wound into a knot, soft and full at the sides"""
    h = Hair(197); h.cap("std", 0.08, 0.03)
    T = V(0, 0.74, 0.24)
    for p in around(-88, 268, 15):
        h.comb(p, 64 if 226 < p % 360 < 314 else 90, T, 0.38, 0.13, off=0.12)
    h.bun((0, 0.92, 0.28), 0.24, 6)
    h.strand([(0.06, 1.08, 0.30), (0.20, 1.18, 0.38), (0.34, 1.08, 0.48)], 0.13, 0.07, peak=0.3)
    h.strand([(0.10, 0.60, -0.58), (0.20, 0.56, -0.76), (0.32, 0.30, -0.70), (0.36, 0.08, -0.64)], 0.14, 0.07, peak=0.4)
    return h


@style("hime_tail")
def _():
    """a straight fringe and cheek locks, a high tail tied with a cord"""
    h = Hair(198); drawn(h, (0, 0.60, 0.46))
    h.band((0, 0.70, 0.58), 0.14, (0, 0.7, 0.7), 0.05, k=0.3)
    h.band((0, 0.74, 0.63), 0.14, (0, 0.7, 0.7), 0.05, k=0.3)
    h.tail((0, 0.72, 0.60), [(0, 0.86, 0.84), (0, 0.50, 1.06), (0, -0.4, 1.02), (0, -1.55, 0.94)], 0.27, 0.12, 7, 0.13)
    blunt(h, 0.25, 7, 0.24, 0.02)
    h.sides(-0.46, 0.27, 0.12, phi=317, tip=0.65, point=2.4)
    return h


# ═══ plaited ══════════════════════════════════════════════════════════════════
@style("long_braids")
def _():
    """two long plaits down the back"""
    h = Hair(200)
    for s, B in two(h, (0.40, -0.12, 0.52)):
        h.braid([B, (s * 0.46, -0.45, 0.78), (s * 0.48, -1.0, 0.80), (s * 0.46, -1.75, 0.78)], 0.32, 0.18, 8)
        h.band((s * 0.46, -1.76, 0.78), 0.08, (0, 1, 0), 0.045)
        h.tail((s * 0.46, -1.76, 0.78), [(s * 0.46, -1.92, 0.78), (s * 0.45, -2.10, 0.77)], 0.12, 0.07, 5, 0.05)
    parted(h, 0.0, ((0.32, 0.24), (0.52, 0.08)), 0.28, 0.10)
    return h


@style("front_braids")
def _():
    """two plaits brought before the shoulders, a full fringe"""
    h = Hair(201)
    for s, B in two(h, (0.56, -0.18, 0.12)):
        h.braid([B, (s * 0.76, -0.38, -0.18), (s * 0.72, -0.62, -0.62), (s * 0.62, -1.30, -0.68)], 0.28, 0.16, 7)
        h.band((s * 0.62, -1.31, -0.68), 0.075, (0, 1, 0), 0.045)
        h.tail((s * 0.62, -1.31, -0.68), [(s * 0.62, -1.42, -0.68), (s * 0.62, -1.58, -0.67)], 0.11, 0.06, 5, 0.05)
    blunt(h, 0.24, 6, 0.27)
    return h


@style("side_braid")
def _():
    """one thick plait over the shoulder"""
    h = Hair(202); T = V(-0.52, -0.22, 0.30); drawn(h, tuple(T), 92, 17)
    h.braid([T, (-0.80, -0.40, 0.0), (-0.78, -0.62, -0.58), (-0.60, -0.95, -0.72), (-0.54, -1.50, -0.70)], 0.38, 0.20, 8)
    h.band((-0.54, -1.51, -0.70), 0.09, (0, 1, 0), 0.05)
    h.tail((-0.54, -1.51, -0.70), [(-0.54, -1.66, -0.70), (-0.54, -1.86, -0.68)], 0.14, 0.07, 5, 0.06)
    sweep(h, 1, w=0.30)
    h.sides(-0.30, 0.16, 0.08, phi=318)
    return h


@style("crown_braid")
def _():
    """a plait laid round the head like a crown"""
    h = Hair(203); h.cap("pulled", 0.05, 0.03, k=0.84)
    for p in around(0, 345, 18):
        h.comb(p, 62 if 226 < p < 314 else 92, (0, 0.72, 0.02), 0.34)
    for i in range(22):
        a = 360 * i / 22
        c = scalp(a, 46, 0.10)
        n = head_n(surf(unit(c)))
        nx = scalp(a + 24, 46 + (8 if i % 2 else -8), 0.10)
        h.strand([c + V(0, 0.06 if i % 2 else -0.06, 0), (c + nx) / 2 + n * 0.07, nx], 0.21, 0.11, root=0.6, peak=0.5, tip=0.4, out=lambda p, n=n: n, n=4, k0=0.8, dye=(5, 6), streak=i % 6 < 2)
    wisps(h, y=0.20, w=0.15)
    h.sides(-0.26, 0.13, 0.07, phi=318, curl=0.04)
    return h


@style("rope_braid")
def _():
    """a high tail twisted like a rope"""
    h = Hair(204); drawn(h, (0, 0.64, 0.40))
    P = [(0, 0.74, 0.54), (0, 0.82, 0.84), (0, 0.40, 1.08), (0, -0.4, 1.06), (0, -1.35, 0.96)]
    h.band(P[0], 0.15, (0, 0.7, 0.7), 0.055)
    for s in (0, math.pi):
        from geo import curve
        Q = [V(*p) for p in curve(P, 8)]
        pts = []
        for i, q in enumerate(Q):
            t = i / (len(Q) - 1)
            a = t * 15 + s
            r = 0.10 * (1 - 0.5 * t)
            pts.append(q + V(math.cos(a) * r, 0, math.sin(a) * r))
        h.loc(pts, 0.125, 18, 0.45, 6, dye=(0.75, 0.76))
    jag(h, (0.04, 0.16, 0.21, 0.16, 0.04), 0.28, 0.10, 0.0)
    h.sides(-0.36, 0.16, 0.08, phi=316)
    return h


@style("braid_loops")
def _():
    """plaits looped up at each side in rings"""
    h = Hair(205)
    for s, B in two(h, (0.56, 0.18, 0.14)):
        pts = []
        for k in range(9):
            a = math.radians(100 + 340 * k / 8)
            pts.append((s * (0.74 + 0.06 * math.sin(a)), -0.12 + math.sin(a) * 0.34, 0.14 + math.cos(a) * 0.26))
        h.loc(pts, 0.105, 11, 0.95, 6)
        h.band(B + V(s * 0.10, 0.04, 0), 0.12, (s, 0.2, 0), 0.05)
    blunt(h, 0.25, 7, 0.24)
    return h


@style("braided_bun")
def _():
    """a plait wound into a bun, two thin ones falling from it"""
    h = Hair(206); drawn(h, (0, 0.40, 0.60), 92, 17)
    for r, y, k in ((0.26, 0.0, 9), (0.14, 0.12, 6)):
        pts = []
        for i in range(11):
            a = 2 * math.pi * i / 10
            c = V(0, 0.44, 0.78) + unit(V(0, 0.35, 1)) * y
            pts.append(c + V(math.cos(a) * r, math.sin(a) * r * 0.94, -math.sin(a) * r * 0.33))
        h.loc(pts, 0.105 if r > 0.2 else 0.12, k, 1.0, 6, dye=(5, 6))
    for s in (1, -1):
        h.loc([(s * 0.14, 0.24, 0.80), (s * 0.24, -0.1, 0.88), (s * 0.26, -0.7, 0.86), (s * 0.24, -1.1, 0.84)], 0.055, 9, 0.6)
    sweep(h, -1, ends=((-0.58, 0.04), (-0.42, 0.15), (-0.20, 0.24)), w=0.28)
    return h


@style("cornrows")
def _():
    """eight rows straight back, tied off at the nape"""
    h = Hair(207); h.cap("std", 0.004, 0.006, k=0.8)
    for x in np.linspace(-0.50, 0.50, 8):
        pts = []
        z0 = brow(x, 0.60)
        for t in np.linspace(0, 1, 9):
            a = lerp(-58, 92, t)
            d = unit(V(x * (1.0 if t < 0.8 else 0.8), math.cos(math.radians(a)) * 0.62, math.sin(math.radians(a)) * 0.62))
            s = surf(d)
            pts.append(s + head_n(s) * 0.035)
        end = pts[-1]
        h.loc(pts + [end + V(-x * 0.1, -0.22, 0.05), end + V(-x * 0.16, -0.46, 0.08)], 0.078, 12, 0.55, 6, dye=(0.8, 0.82))
    for s in (1, -1):
        for th in (74, 90):
            h.row((-40, -5, 30, 60) if s > 0 else (220, 185, 150, 120), (th, th + 2, th + 6, th + 10), 0.066, end=None)
    return h


@style("cornrow_tail")
def _():
    """rows curving up into a high tail of plaits"""
    h = Hair(208); h.cap("std", 0.004, 0.006, k=0.8)
    T = V(0, 0.70, 0.36)
    for p in around(-80, 268, 14):
        th = 60 if 226 < p % 360 < 314 else 92
        d0, d1 = unit(scalp(p, th)), unit(T)
        a = math.acos(max(-1, min(1, float(d0 @ d1))))
        pts = [surf(unit((d0 * math.sin((1 - t) * a) + d1 * math.sin(t * a)) / math.sin(a))) for t in np.linspace(0, 0.9, 6)]
        h.loc([q + head_n(q) * 0.04 for q in pts], 0.072, 7, 0.9, 5, dye=(5, 6))
    h.band((0, 0.74, 0.42), 0.13, (0, 0.8, 0.6), 0.05)
    for i in range(9):
        a = 2 * math.pi * i / 9
        x, y = math.cos(a), math.sin(a)
        h.loc([(x * 0.05, 0.76, 0.46), (x * 0.14, 0.94 + y * 0.10, 0.70), (x * 0.24, 0.60 + y * 0.12, 1.02 + y * 0.05), (x * 0.26, -0.1, 1.06 + y * 0.12), (x * 0.24, -0.70 - 0.08 * (i % 3), 1.0 + y * 0.12)], 0.062, 11, 0.6)
    return h


@style("box_braids")
def _():
    """long box plaits, parted, to the waist"""
    h = Hair(209); h.cap("low", 0.03, 0.02, k=0.7)
    for i, a in enumerate(around(112, 248, 11)):
        h.loc([at(a, 0.30, 0.70), at(a, 0.64, 0.46), at(a, 0.76, 0.05), at(a, 0.80 + 0.04 * (i % 2), -0.55), at(a, 0.82 + 0.04 * (i % 2), -1.55 - 0.14 * (i % 3))], 0.066, 15, 0.7)
    for s in (1, -1):
        for a, y, r in ((44, -0.95, 0.62), (62, -0.80, 0.66), (80, -0.46, 0.76), (98, -0.42, 0.80)):
            h.loc([(s * 0.04, 0.70, -0.10), at(s * a * 0.7, 0.60, 0.60), at(s * a, 0.74, 0.20), at(s * a, 0.78, -0.2), (at(s * a, r, y)[0] * (1.05 if a < 70 else 1), y, -0.62 if a < 70 else at(s * a, r, y)[2])], 0.066, 12 if a < 70 else 8, 0.7)
    for a in around(122, 238, 7):
        h.loc([at(a, 0.10, 0.74), at(a, 0.50, 0.66), at(a, 0.76, 0.24), at(a, 0.86, -0.4), at(a, 0.90, -1.2)], 0.066, 14, 0.7)
    return h


@style("box_bob")
def _():
    """box plaits cut to the jaw"""
    h = Hair(210); h.cap("low", 0.03, 0.02, k=0.7)
    for ring_, r0, y1 in ((0, 0.0, -0.44), (1, 0.05, -0.34)):
        for i, a in enumerate(around(48, 312, 13)):
            aa = a + 9 * ring_
            if aa > 314: continue
            h.loc([at(aa, 0.16, 0.72), at(aa, 0.56, 0.62), at(aa, 0.73 + r0, 0.26), at(aa, 0.78 + r0, y1 - 0.04 * (i % 2))], 0.068, 8, 0.75)
    for s in (1, -1):
        h.loc([(s * 0.04, 0.70, -0.20), at(s * 14, 0.60, 0.62), at(s * 30, 0.72, 0.40), at(s * 40, 0.74, 0.12)], 0.062, 6, 0.75)
    return h


@style("box_bun")
def _():
    """plaits piled into a bun, a few left hanging"""
    h = Hair(211); h.cap("pulled", 0.02, 0.015, k=0.72)
    T = V(0, 0.74, 0.26)
    for p in around(-88, 268, 16):
        th = 62 if 226 < p % 360 < 314 else 94
        d0, d1 = unit(scalp(p, th)), unit(T)
        a = math.acos(max(-1, min(1, float(d0 @ d1))))
        q = [surf(unit((d0 * math.sin((1 - t) * a) + d1 * math.sin(t * a)) / math.sin(a))) for t in np.linspace(0, 0.92, 5)]
        h.loc([v + head_n(v) * 0.05 for v in q], 0.064, 7, 1.0, 5, dye=(5, 6))
    for k, (r, y) in enumerate(((0.24, 0.82), (0.20, 0.94), (0.11, 1.04))):
        h.loc([(math.cos(a) * r, y + 0.03 * math.sin(3 * a), 0.28 + math.sin(a) * r) for a in np.linspace(k, k + 6.4, 10)], 0.085, 9, 1.0, 5, dye=(5, 6))
    for s in (1, -1):
        h.loc([(s * 0.50, 0.42, -0.46), (s * 0.66, 0.1, -0.42), (s * 0.66, -0.45, -0.46)], 0.055, 8, 0.7)
    return h


# ═══ curly and coily ══════════════════════════════════════════════════════════
FRONT = lambda lo, hi=None: (lambda p, th: 222 < p < 318 and th > lo)


@style("curly_short")
def _():
    """short loose curls all over, some on the brow"""
    h = Hair(220); h.cap("std", 0.08, 0.03)
    h.curls(4, 92, 0.185, 0.10, 6, 1.45, FRONT(56))
    for x, y in ((-0.40, 0.24), (-0.20, 0.31), (0.02, 0.27), (0.22, 0.32), (0.42, 0.23)):
        h.curl((x, y, brow(x, 0.72)), 0.135, 0.8, (x, 0.1, -0.7))
    return h


@style("curly_fade")
def _():
    """shaved sides, a crown of curls"""
    h = Hair(221); h.cap("fade", 0.014, 0.010, k=0.60); h.cap("top", 0.10, 0.04, k=0.7)
    h.curls(4, 48, 0.165, 0.16, 4, 1.35, jr=0.25)
    for x in (-0.32, -0.11, 0.11, 0.32):
        h.curl((x, 0.40, brow(x, 0.74)), 0.14, 0.85, (x, 0.3, -0.7))
    return h


@style("coily_short")
def _():
    """close natural coils, a sharp hairline"""
    h = Hair(222); h.cap("std", 0.05, 0.03, k=0.74)
    h.curls(5, 94, 0.115, 0.045, 8, 1.7, FRONT(56), 0.1, 0.7)
    return h


@style("curly_afro")
def _():
    """an afro of loose spirals, tall on top"""
    h = Hair(223); h.cap("std", 0.16, 0.05, k=0.66)
    h.curls(4, 100, 0.235, 0.26, 6, 1.42, FRONT(50), 0.2, 0.85)
    for x in (-0.36, -0.12, 0.13, 0.37):
        h.curl((x, 0.40, brow(x, 0.80)), 0.17, 0.85, (x, 0.3, -0.7))
    return h


@style("afro_big")
def _():
    """a great round afro"""
    h = Hair(224); h.cap("low", 0.20, 0.05, k=0.62)
    c = V(0, 0.36, 0.10)
    g = math.pi * (3 - math.sqrt(5))
    for i in range(104):
        y = 1 - 1.72 * (i + 0.5) / 104
        q = math.sqrt(max(0, 1 - y * y))
        d = V(q * math.cos(g * i), y, q * math.sin(g * i))
        p = c + d * V(0.94, 0.90, 0.92)
        if p[2] < -0.42 and p[1] < 0.42 or p[1] < -0.28 and p[2] < -0.1:
            continue
        h.curl(p, 0.20, 0.75, d)
    core = [c + unit(V(math.cos(a) * math.sin(b), math.cos(b), math.sin(a) * math.sin(b))) for a in (0,) for b in (0,)]
    for a in around(0, 324, 10):
        for th in (20, 55, 88):
            if FRONT(50)(a, th):
                continue
            p = scalp(a, th, 0.16)
            h.curl(p, 0.26, 0.9)
    return h


@style("high_top")
def _():
    """a tall squared top of tight curls, faded sides"""
    h = Hair(225); h.cap("fade", 0.014, 0.010, k=0.60)
    for y, r in ((0.60, 0.50), (0.76, 0.54), (0.92, 0.55), (1.08, 0.53)):
        for i in range(11):
            a = 2 * math.pi * (i + 0.5 * (y > 0.7) + 0.5 * (y > 1)) / 11
            x, z = math.cos(a), math.sin(a)
            k = 1 / max(abs(x), abs(z)) ** 0.55
            h.curl((x * r * k, y, z * r * k), 0.155, 0.7, (x, 0.05, z))
    for x in (-0.36, -0.12, 0.12, 0.36):
        for z in (-0.36, -0.12, 0.12, 0.36):
            h.curl((x, 1.12, z), 0.155, 0.7, (0, 1, 0))
    return h


@style("frohawk")
def _():
    """a mohawk of curls between rows of cornrows"""
    h = Hair(226); h.cap("std", 0.010, 0.008, k=0.9)
    for i, a in enumerate(np.linspace(-60, 100, 10)):
        d = V(0, math.cos(math.radians(a)), math.sin(math.radians(a)))
        for x in (-0.13, 0.13):
            h.curl(surf(unit(d + V(x * 0.8, 0, 0))) + d * 0.16, 0.19, 0.85, d + V(x * 2.4, 0, 0))
        h.curl(d * (0.92 if i % 2 else 0.98), 0.17, 0.85, d)
    for s in (1, -1):
        for x in (0.34, 0.48):
            pts = []
            for t in np.linspace(0, 1, 7):
                a = lerp(-52, 95, t)
                q = surf(unit(V(s * x * 1.25, math.cos(math.radians(a)) * 0.6, math.sin(math.radians(a)) * 0.6)))
                pts.append(q + head_n(q) * 0.03)
            h.loc(pts, 0.062, 11, 0.8, 5, dye=(5, 6))
    return h


@style("afro_puffs")
def _():
    """two round puffs, parted"""
    h = Hair(227)
    h.cap("pulled", 0.04, 0.03, k=0.78)
    for s, B in two(h, (0.50, 0.58, 0.08)):
        h.band(B + V(s * 0.05, 0.05, 0), 0.17, (s * 0.8, 0.7, 0), 0.05)
        h.puff(B + V(s * 0.24, 0.24, 0.02), 0.36, 0.42)
    for x in (-0.44, -0.30, 0.30, 0.44):
        h.curl((x, 0.32, brow(x, 0.67)), 0.07, 0.7, (x, 0.1, -0.7))
    return h


@style("afro_puff")
def _():
    """one high puff"""
    h = Hair(228); drawn(h, (0, 0.68, 0.20), 97, 16, 62)
    h.band((0, 0.74, 0.22), 0.22, (0, 1, 0.2), 0.055, k=0.35)
    h.puff((0, 1.08, 0.26), 0.44, 0.38)
    return h


@style("curly_bob")
def _():
    """springy curls to the jaw"""
    h = Hair(229); h.cap("std", 0.10, 0.03, k=0.7)
    h.curls(4, 78, 0.21, 0.15, 5, 1.45, FRONT(50))
    for i, a in enumerate(around(46, 314, 13)):
        h.ringlet([at(a, 0.70, 0.34), at(a, 0.80, 0.08), at(a, 0.82, -0.36 - 0.06 * (i % 2))], 0.13, 2.4, 0.66, 0.85)
    for x, y in ((-0.38, 0.27), (-0.16, 0.33), (0.08, 0.30), (0.32, 0.29)):
        h.curl((x, y, brow(x, 0.75)), 0.14, 0.8, (x, 0.1, -0.7))
    return h


@style("curly_long")
def _():
    """long ringlets down the back, a middle parting"""
    h = Hair(230); h.cap("low", 0.09, 0.03, k=0.72)
    h.curls(12, 60, 0.21, 0.13, 3, 1.45, FRONT(44))
    for i, a in enumerate(around(112, 248, 8)):
        h.ringlet([at(a, 0.68, 0.34), at(a, 0.80, 0.0), at(a, 0.88, -0.6), at(a, 0.90, -1.15 - 0.14 * (i % 2))], 0.155, 4.5, 0.64, 0.8)
    for s in (1, -1):
        for a, y in ((56, -0.80), (76, -0.46), (94, -0.50)):
            z = -0.62 if a < 60 else None
            e = at(s * a, 0.80, y)
            h.ringlet([at(s * a, 0.68, 0.36), at(s * a, 0.80, 0.05), (e[0], (y - 0.1) / 2, z or e[2]), (e[0], y, z or e[2])], 0.135, 3.6 if a < 60 else 2.6, 0.64, 0.8)
        h.curl((s * 0.22, 0.44, -0.62), 0.16, 0.8, (s * 0.2, 0.3, -0.7))
        h.curl((s * 0.44, 0.30, -0.60), 0.15, 0.8, (s * 0.4, 0.2, -0.6))
    return h


@style("curly_pony")
def _():
    """curls bursting out of a high tie"""
    h = Hair(231); drawn(h, (0, 0.66, 0.36))
    h.band((0, 0.76, 0.46), 0.17, (0, 0.8, 0.6), 0.055)
    for i in range(8):
        a = 2 * math.pi * i / 8
        x, y = math.cos(a), math.sin(a)
        h.ringlet([(x * 0.06, 0.80, 0.52), (x * 0.24, 0.92 + y * 0.12, 0.84), (x * 0.36, 0.45 + y * 0.10, 1.10), (x * 0.34, -0.15 - 0.12 * (i % 3), 1.10 + y * 0.10)], 0.14, 3.4, 0.64, 0.8)
    for x, y in ((-0.42, 0.24), (-0.24, 0.31), (0.26, 0.31), (0.44, 0.24)):
        h.curl((x, y, brow(x, 0.69)), 0.10, 0.8, (x, 0.1, -0.7))
    for s in (1, -1):
        h.ringlet([(s * 0.60, 0.20, -0.36), (s * 0.67, -0.05, -0.36), (s * 0.65, -0.42, -0.40)], 0.07, 3, 0.6, 0.8)
    return h


@style("curly_undercut")
def _():
    """one side shaved, curls thrown over the other"""
    h = Hair(232); h.cap("std", 0.014, 0.010, k=1.0); h.cap("top", 0.10, 0.04, k=0.7)
    for th, n in ((10, 5), (34, 9), (58, 11), (80, 11)):
        for i in range(n):
            p = 360 * (i + 0.5 * (th % 4 // 2)) / n
            q = scalp(p, th, 0.15)
            if q[0] > 0.30 - 0.15 * (th > 50) or 222 < p < 318 and th > 50:
                continue
            h.curl(q, 0.20, 0.85)
    for x, y in ((-0.50, 0.10), (-0.36, 0.22), (-0.16, 0.32), (0.06, 0.36)):
        h.curl((x, y, brow(x, 0.76)), 0.155, 0.85, (x, 0.1, -0.7))
    return h


@style("bantu")
def _():
    """parted into little knots"""
    h = Hair(233); h.cap("std", 0.02, 0.015, k=0.72)
    for th, n in ((4, 1), (38, 5), (68, 9)):
        for i in range(n):
            p = 90 + 360 * i / n
            if 235 < p % 360 < 305 and th > 60:
                p, t = p, 54
            else:
                t = th
            q = h.off(V(*scalp(p, t, 0.02)))
            d = head_n(surf(unit(q)))
            from geo import tube
            for r, u in ((0.155, 0.02), (0.115, 0.10), (0.070, 0.17)):
                e1 = unit(np.cross(d, V(0.3, 0.2, 1)))
                e2 = np.cross(d, e1)
                h.m.add(__import__("hair_locks")._paint(tube([q + d * u + (e1 * math.cos(a) + e2 * math.sin(a)) * r for a in np.linspace(0, 2 * math.pi, 9, endpoint=False)], 0.058, 5, closed=True), 0.7, 1.03, lambda v, q=q, d=d: 0.2 + float((v - q) @ d) / 0.2, dye=lambda v, q=q, d=d: float((v - q) @ d) > 0.12, streak=float(i % 3 == 1)))
            h.curl(q + d * 0.20, 0.06, 0.9, d, nu=5)
    return h


@style("twists_short")
def _():
    """short two-strand twists standing every way"""
    h = Hair(234); h.cap("std", 0.04, 0.02, k=0.7)
    for th, n, ln in ((6, 4, 0.30), (28, 9, 0.30), (52, 13, 0.27), (76, 13, 0.24)):
        for i in range(n):
            p = 360 * (i + 0.5 * (th // 24 % 2)) / n
            if FRONT(56)(p, th):
                continue
            q = scalp(p, th, 0.02)
            d = head_n(surf(unit(q)))
            e = V(h.rng.uniform(-0.3, 0.3), h.rng.uniform(-0.2, 0.2) - 0.1, h.rng.uniform(-0.3, 0.3))
            h.loc([q, q + d * ln * 0.55, q + unit(d + e) * ln], 0.062, 4, 0.7)
    return h


# ═══ locs ═════════════════════════════════════════════════════════════════════
@style("locs_side")
def _():
    """locs thrown over to one side, the other shaved"""
    h = Hair(240); h.cap("std", 0.012, 0.010, k=0.95); h.cap("top", 0.06, 0.03, k=0.7)
    for i, z in enumerate(np.linspace(-0.54, 0.50, 8)):
        for k in (0, 1):
            y = -0.30 - 0.16 * k - 0.05 * (i % 2)
            zz = z * (0.9 + 0.05 * k)
            h.loc([(0.24 - 0.12 * k, 0.62, zz * 0.9), (0.02 - 0.1 * k, 0.80 - 0.02 * k, zz), (-0.40, 0.72 - 0.08 * k, zz * 1.06), (-0.70 - 0.05 * k, 0.30, zz), (-0.74 - 0.05 * k, y, zz * 0.92)], 0.075, 9, 0.75)
    return h


@style("locs_short")
def _():
    """short thick locs falling to the brows and ears"""
    h = Hair(241); h.cap("std", 0.05, 0.03, k=0.7)
    for th0, r, n, dy in ((4, 0.72, 13, 0.0), (24, 0.69, 15, -0.10)):
        for i in range(n):
            a = 360 * (i + 0.5 * (th0 > 10)) / n
            f = math.cos(math.radians(a))
            y = (0.20 if f > 0.45 else -0.16) + dy * (f < 0.3) + 0.04 * (i % 2)
            h.loc([(at(a, 0.10 + th0 * 0.008, 0)[0], 0.72, at(a, 0.10 + th0 * 0.008, 0)[2]), at(a, 0.50, 0.68), at(a, r + 0.03, 0.40), at(a, r + 0.04, y)], 0.088, 6, 0.8, 6)
    return h


@style("locs_long")
def _():
    """thick locs to the waist, a few rings on them"""
    h = Hair(242); h.cap("low", 0.05, 0.03, k=0.7)
    for i, a in enumerate(around(114, 246, 9)):
        h.loc([at(a, 0.20, 0.72), at(a, 0.62, 0.50), at(a, 0.77, 0.05), at(a, 0.84, -0.6), at(a, 0.84, -1.60 - 0.16 * (i % 3))], 0.095, 14, 0.7, 6)
    for i, a in enumerate(around(122, 238, 6)):
        h.loc([at(a, 0.06, 0.76), at(a, 0.50, 0.68), at(a, 0.82, 0.20), at(a, 0.94, -0.5), at(a, 0.96, -1.2 - 0.1 * (i % 2))], 0.090, 12, 0.7, 6)
        if i % 2:
            h.band(at(a, 0.95, -0.95), 0.10, (0, 1, 0), 0.035, k=1.0)
    for s in (1, -1):
        for a, y in ((50, -0.90), (70, -0.62), (92, -0.46)):
            e = at(s * a, 0.78, y)
            h.loc([(s * 0.04, 0.74, -0.08), at(s * a * 0.75, 0.62, 0.58), at(s * a, 0.77, 0.15), (e[0], (y + 0.1) / 2, e[2] if a > 60 else -0.56), (e[0], y, e[2] if a > 80 else -0.62)], 0.085, 10, 0.7, 6)
    return h


@style("locs_up")
def _():
    """locs gathered high, falling like a fountain"""
    h = Hair(243); h.cap("pulled", 0.05, 0.03, k=0.74)
    _pulled(h, (0, 0.70, 0.22), 96, 15, 64)
    h.band((0, 0.80, 0.26), 0.19, (0, 1, 0.3), 0.06, k=0.4)
    for i in range(14):
        a = 2 * math.pi * i / 14
        x, z = math.cos(a), math.sin(a)
        if z < -0.75:
            continue
        r = 0.62 + 0.12 * (i % 2)
        h.loc([(x * 0.08, 0.80, 0.26 + z * 0.08), (x * 0.24, 1.10, 0.30 + z * 0.22), (x * r * 0.9, 1.02, 0.30 + z * r * 0.8), (x * r * 1.28, 0.52, 0.26 + z * r * 1.08), (x * r * 1.32, 0.08 - 0.12 * (i % 3), 0.26 + z * r * 1.12)], 0.082, 9, 0.75)
    return h


@style("locs_hawk")
def _():
    """locs down the middle, the sides shaved"""
    h = Hair(244); h.cap("fade", 0.014, 0.010, k=0.60)
    for i, a in enumerate(np.linspace(-46, 96, 9)):
        d = V(0, math.cos(math.radians(a)), math.sin(math.radians(a)))
        q = surf(unit(d))
        for s in (1, -1):
            x = s * (0.10 + 0.05 * (i % 2))
            if a < -30:
                e = [(x * 1.6, 0.86, -0.72), (x * 2.6, 0.50, -0.82), (x * 3.0, 0.24, -0.74)]
            else:
                e = [q + d * 0.22 + V(x * 1.6, 0.06, 0.02), q + d * 0.30 + V(x * 3.4, -0.10, 0.14), q + d * 0.24 + V(x * 4.4, -0.44, 0.22)]
            h.loc([q + V(x * 0.7, 0, 0) - d * 0.02] + e, 0.078, 7, 0.75)
    return h


# ═══ shaved sides ═════════════════════════════════════════════════════════════
@style("buzz_lines")
def _():
    """a buzz cut with lines cut through one side"""
    h = Hair(250); h.cap("std", 0.018, 0.012, k=0.92)
    for th, k in ((62, 5.0), (72, 5.0), (82, 5.0)):
        pts = [scalp(p, th + (p + 40) * 0.05, 0.022) for p in around(-34, 60, 8)]
        h.loc(pts, 0.030, 4, 1.0, 5, dye=(-1, -1))
    h.curls(4, 50, 0.10, 0.012, 5, 1.8, None, 0.05, 0.45)
    return h


@style("undercut_long")
def _():
    """long on top, falling to one cheek; shaved under"""
    h = Hair(251); h.cap("fade", 0.014, 0.010, k=0.60); h.cap("top", 0.09, 0.04, k=0.74)
    for i, z in enumerate((-0.50, -0.30, -0.08, 0.14, 0.36)):
        h.strand([(0.28, 0.62, z * 0.85), (0.08, 0.86, z), (-0.34, 0.80, z * 1.1), (-0.66, 0.42, z * 1.05), (-0.76, 0.0, z * 0.95), (-0.70, -0.42 + 0.06 * i, z * 0.85)], 0.32, 0.14, peak=0.5, point=1.2)
        h.strand([(0.24, 0.66, z * 0.85), (0.46, 0.66, z), (0.62, 0.44, z), (0.67, 0.24, z * 0.95)], 0.30, 0.11, peak=0.5)
    sweep(h, 1, ends=((-0.62, -0.24), (-0.52, 0.0), (-0.34, 0.16)), x0=0.26, back=())
    return h


@style("undercut_tail")
def _():
    """shaved under, the top drawn back to a short tail"""
    h = Hair(252); h.cap("fade", 0.014, 0.010, k=0.60); h.cap("top", 0.05, 0.02, k=0.72)
    T = V(0, 0.40, 0.62)
    for p in around(-100, 256, 15):
        h.comb(p, 58 if 226 < p % 360 < 314 else 52, T, 0.27, 0.09, off=0.09, root=0.4, start=0.2)
    h.band((0, 0.41, 0.68), 0.11, (0, 0.4, 1), 0.045)
    h.tail((0, 0.41, 0.68), [(0, 0.48, 0.86), (0, 0.20, 1.02), (0, -0.16, 1.0)], 0.20, 0.10, 6, 0.09)
    h.strand([(0.08, 0.58, -0.58), (0.20, 0.58, -0.76), (0.36, 0.34, -0.70), (0.42, 0.06, -0.60)], 0.13, 0.07, peak=0.4)
    return h


@style("viking")
def _():
    """shaved sides, a thick plait along the crown and down the back"""
    h = Hair(253); h.cap("fade", 0.014, 0.010, k=0.60)
    P = [surf(unit(V(0, math.cos(math.radians(a)), math.sin(math.radians(a))))) * 1.09 for a in (-46, -20, 8, 36, 64)]
    for i, a in enumerate(np.linspace(-46, 60, 8)):
        d = V(0, math.cos(math.radians(a)), math.sin(math.radians(a)))
        t = V(0, -math.sin(math.radians(a)), math.cos(math.radians(a)))
        for s in (1, -1):
            r = surf(unit(d + V(s * 0.55, 0, 0)))
            c = surf(unit(d))
            h.strand([r, (r + c) / 2 + d * 0.12 + t * 0.10, c + d * 0.16 + t * 0.22 - V(s * 0.05, 0, 0)], 0.26, 0.12, root=0.4, peak=0.55, tip=0.4, out=lambda p, d=d, s=s: unit(d + V(s * 0.5, 0, 0)), k0=0.75, dye=(5, 6), streak=i % 4 == 1)
    h.braid([(0, 0.36, 0.72), (0, 0.0, 0.88), (0, -0.6, 0.90), (0, -1.15, 0.86)], 0.30, 0.17, 7)
    h.band((0, -1.16, 0.86), 0.08, (0, 1, 0), 0.045)
    h.tail((0, -1.16, 0.86), [(0, -1.30, 0.86), (0, -1.50, 0.85)], 0.12, 0.07, 5, 0.05)
    return h


@style("swept_undercut")
def _():
    """shaved sides, the top raked back in long points"""
    h = Hair(254); h.cap("fade", 0.014, 0.010, k=0.60); h.cap("top", 0.08, 0.04, k=0.72)
    for x in (-0.38, -0.19, 0.0, 0.19, 0.38):
        k = 1 - abs(x)
        h.strand([(x * 0.92, 0.38, brow(x, 0.60)), (x, 0.66, brow(x, 0.72)), (x * 1.05, 0.80 + 0.10 * k, -0.20), (x * 1.1, 0.74 + 0.10 * k, 0.28), (x * 1.2, 0.62, 0.70), (x * 1.35, 0.60, 1.0 - 0.15 * abs(x))], 0.27, 0.14, root=0.6, peak=0.4, point=1.0, n=8)
    for x in (-0.28, -0.09, 0.10, 0.28):
        h.strand([(x, 0.62, 0.10), (x * 1.05, 0.62, 0.46), (x * 1.1, 0.34, 0.76), (x * 1.3, 0.20, 0.98)], 0.26, 0.13, peak=0.4)
    return h


# ═══ longer, layered ══════════════════════════════════════════════════════════
def flicked(h, phis, th1, tail, flick=0.9, w=0.36, up=0.25, off=(0.08, 0.17), th0=26, j=0.3):
    """a layer whose ends turn out and up"""
    h.ring(phis, th0, th1, w=w, h=0.13, off=off, tail=tail, flick=flick, up=up, side=[0.2, -0.2], j=j)


@style("butterfly")
def _():
    """long, with two shorter layers whose ends curl out: at the chin and at the shoulder"""
    h = Hair(301); h.cap("low", 0.08, 0.03)
    h.fall(around(22, 158, 7), [-1.45, -1.70, -1.55], w=0.42, h=0.13, off=0.09, flare=0.10, j=0.25)
    flicked(h, BACK(7, -24, 204), 112, 0.52, 0.75)
    flicked(h, BACK(8, -34, 214), 78, 0.44, 0.85, off=(0.10, 0.20), th0=10)
    parted(h, 0.0, ((0.34, 0.18), (0.54, 0.0)), 0.30, 0.13, lift=0.04)
    for s in (1, -1):  # (the wings beside the face)
        h.strand([(s * 0.04, 0.72, -0.14), (s * 0.12, 0.88, -0.48), (s * 0.56, 0.60, -0.58), (s * 0.70, 0.16, -0.40), (s * 0.68, -0.18, -0.44), (s * 0.94, -0.30, -0.52)], 0.32, 0.13, peak=0.5, point=1.1)
    return h


@style("long_layers")
def _():
    """past the shoulders in rough steps, parted in the middle, one lock between the eyes"""
    h = Hair(302); h.cap("low", 0.08, 0.03)
    h.fall(around(26, 154, 6), [-1.05, -1.32, -1.15], w=0.38, h=0.12, off=0.08, flare=0.12, j=0.5)
    h.ring(BACK(8, -22, 202), 30, 112, w=0.36, h=0.13, off=(0.07, 0.13), tail=0.40, flick=0.30, side=[0.3, -0.2], j=0.6)
    h.ring(BACK(7, -34, 214), 8, 74, w=0.40, h=0.13, off=(0.10, 0.17), tail=0.38, flick=0.45, side=[-0.3, 0.3], j=0.6)
    middle(h, 0.15, 0.02, 0.26)
    h.sides(-0.50, 0.24, 0.11, phi=320, flick=0.10)
    return h


@style("swept_mane")
def _():
    """long and thick, all of it swept back off the brow"""
    h = Hair(303); h.cap("low", 0.08, 0.04)
    for i, x in enumerate((-0.42, -0.25, -0.08, 0.10, 0.27, 0.43)):
        k = 1 - abs(x)
        h.strand([(x * 0.95, 0.36, brow(x, 0.61)), (x * 1.04, 0.64, brow(x, 0.74)), (x * 1.10, 0.82 + 0.12 * k, -0.24), (x * 1.25, 0.74 + 0.08 * k, 0.24), (x * 1.55, 0.40, 0.62 - 0.15 * abs(x)), (x * 1.75, 0.0, 0.76 - 0.2 * abs(x))], 0.30, 0.15, root=0.6, peak=0.4, n=9)
    h.fall(around(20, 160, 8), [-1.00, -1.25, -1.10], w=0.42, h=0.15, off=0.13, top=40, flare=0.20, j=0.5)
    h.ring([-30, -10, 8, 172, 190, 210], 50, 110, w=0.38, h=0.13, off=(0.08, 0.16), tail=0.46, flick=0.35, side=[-0.5, 0.5], j=0.4)
    return h


@style("two_curtains")
def _():
    """parted straight down the middle, most of it lying in front of both shoulders"""
    h = Hair(304); h.cap("low", 0.07, 0.03)
    h.ring(BACK(9, -14, 194), 24, 104, w=0.36, h=0.11, off=(0.05, 0.08), tail=0.16, flick=0.1, j=0.2)
    parted(h, 0.0, ((0.46, 0.12), (0.63, -0.08)), 0.30, 0.11)
    front(h, -1.45, 0.58, 0.28, 0.12, 0.02, z=-0.62, n=3)
    for s in (1, -1):
        h.strand([scalp(90 - s * 90 + s * 16, 40, 0.08), at(-s * 112, 0.76, 0.10), at(-s * 100, 0.80, -0.20), at(-s * 92, 0.86, -0.46)], 0.36, 0.12, peak=0.5, tip=0.3)
    return h


@style("page")
def _():
    """to the shoulder, heavy and even, its ends rolled under; no fringe"""
    h = Hair(305); h.cap("low", 0.08, 0.03)
    for i, a in enumerate(around(66, 294, 12)):
        h.strand([at(a, 0.30, 0.70), at(a, 0.70, 0.46), at(a, 0.82, 0.05), at(a, 0.86, -0.34), at(a, 0.80, -0.60), at(a, 0.62, -0.62)], 0.42, 0.15, peak=0.6, tip=0.6, point=2.2)
    h.ring([20, 90, 160, 235, 305], 3, 52, w=0.46, h=0.12, off=(0.09, 0.14), tail=0.12, flick=0.05, j=0.2)
    parted(h, 0.06, ((0.46, 0.14), (0.64, -0.16)), 0.32, 0.13)
    return h


@style("steps")
def _():
    """straight, cut in three even steps down the back; a blunt fringe"""
    h = Hair(306); h.cap("low", 0.08, 0.03)
    for y, a, off, top in ((-1.80, 28, 0.08, 40), (-1.10, 14, 0.13, 24), (-0.42, 0, 0.19, 6)):
        h.fall(around(a, 180 - a, 8), [y, y - 0.03], w=0.44, h=0.12, off=off, top=top, flare=0.05, tip=0.7)
    blunt(h, 0.23, 7, 0.24)
    h.sides(-0.62, 0.24, 0.11, phi=318, flick=0.03, tip=0.6, point=2.2)
    return h


@style("long_wild")
def _():
    """a storm of long points to the waist, two of them standing up at the brow"""
    h = Hair(307); h.cap("low", 0.09, 0.03)
    for y, n, ln, out, w in ((0.34, 8, 0.70, 0.60, 0.38), (0.04, 7, 1.00, 0.40, 0.40), (-0.24, 6, 1.35, 0.24, 0.38), (-0.44, 5, 1.55, 0.10, 0.34)):
        for i in range(n):
            a = lerp(112, 248, (i + 0.5) / n) if y < 0 else lerp(84, 276, i / (n - 1))
            p = V(*at(a, 0.62, y))
            o = unit(V(p[0], 0, p[2]))
            s = 0.10 * (-1) ** i
            q = V(-o[2], 0, o[0]) * s
            h.strand([p, p + o * out * 0.45 + V(0, -0.12 * ln, 0) + q, p + o * out * 0.62 + V(0, -0.5 * ln, 0) - q, p + o * out * 0.85 + V(0, -0.82 * ln, 0) + q, p + o * (out + 0.10) + V(0, -ln, 0)], w, 0.15, root=0.9, peak=0.3, point=0.8)
    h.ring([350, 60, 130, 200], 3, 40, w=0.42, h=0.14, off=(0.12, 0.17), tail=0.42, flick=0.7, up=0.5, side=[0.5, -0.4], j=0.5)
    up(h, (-0.13, 0.08), 0.48, 0.12, 0.27, 0.06)
    jag(h, (-0.02, 0.12, 0.22, 0.20, 0.08, -0.04), 0.27, 0.12)
    h.sides(-0.62, 0.26, 0.12, phi=320, flick=0.12)
    return h


@style("long_one_eye")
def _():
    """long and smooth, one side falling over the eye and down in front"""
    h = Hair(308); h.cap("low", 0.08, 0.03)
    long(h, -1.45, 7, 0.03, 0.08)
    sweep(h, -1, ends=((-0.60, -0.38), (-0.44, -0.30), (-0.27, -0.06), (-0.08, 0.16)), w=0.34)
    h.strand([at(20, 0.72, 0.55), at(44, 0.80, 0.22), at(50, 0.80, -0.20), (0.62, -0.62, -0.62), (0.60, -1.10, -0.64)], 0.32, 0.13, peak=0.5, point=1.5)
    h.sides(-0.46, 0.22, 0.10, phi=326, flick=0.05)
    return h


@style("half_shaved_long")
def _():
    """one side shaved close, the rest long and thrown over to the other"""
    h = Hair(309); h.cap("fade", 0.014, 0.010, k=0.60); h.cap("top", 0.07, 0.03, k=0.74)
    for i, (z, y1, y2) in enumerate(((-0.46, 0.06, -0.80), (-0.26, 0.10, -1.05), (-0.04, 0.10, -1.20), (0.18, 0.06, -1.28), (0.38, 0.0, -1.35))):
        zf = -0.60 if z < -0.1 else lerp(z, 0.86, 0.75)  # (before the shoulder, or behind it)
        h.strand([(0.40, 0.54, z * 0.9), (0.12, 0.84, z), (-0.42, 0.74, z), (-0.76, y1 + 0.16, z * 0.9 if z < 0 else z), (-0.80, -0.30, lerp(z, zf, 0.7)), (-0.74, y2 * 0.75, zf), (-0.68, y2, zf)], 0.34, 0.14, peak=0.5, point=1.4, n=9)
    h.strand([(0.36, 0.56, -0.44), (0.10, 0.82, -0.58), (-0.28, 0.52, -0.70), (-0.52, 0.10, -0.52)], 0.30, 0.12, peak=0.5)
    return h


# ═══ tied up ══════════════════════════════════════════════════════════════════
@style("half_pony_long")
def _():
    """the top drawn to a high tail, the rest long and loose"""
    h = Hair(320); h.cap("low", 0.07, 0.03)
    h.fall(around(24, 156, 7), [-1.35, -1.55, -1.45], w=0.42, h=0.12, off=0.08, top=50, flare=0.08, j=0.3)
    T = V(0, 0.68, 0.30)
    for p in around(-88, 250, 14):
        h.comb(p, 60 if 226 < p % 360 < 314 else 72, T, 0.33)
    h.band((0, 0.80, 0.36), 0.14, (0, 0.85, 0.5), 0.05)
    h.tail((0, 0.80, 0.36), [(0, 1.06, 0.58), (0, 0.86, 0.96), (0, 0.20, 1.12), (0, -0.50, 1.08)], 0.30, 0.14, 7, 0.15)
    jag(h, (0.06, 0.17, 0.21, 0.17, 0.06), 0.26, 0.10, 0.0)
    h.sides(-0.62, 0.20, 0.10, phi=318, flick=0.06)
    return h


@style("half_knot_long")
def _():
    """a small rough knot on the crown, the rest down past the shoulders"""
    h = Hair(321); h.cap("low", 0.07, 0.03)
    h.fall(around(24, 156, 7), [-0.86, -1.10, -0.95], w=0.36, h=0.12, off=0.08, top=52, flare=0.14, j=0.5)
    T = V(0, 0.70, 0.22)
    for p in around(-88, 250, 13):
        h.comb(p, 56 if 226 < p % 360 < 314 else 70, T, 0.33)
    h.band((0, 0.78, 0.26), 0.12, (0, 1, 0.4), 0.05)
    h.bun((0, 0.95, 0.32), 0.21, 6)
    for a, b in (((0.08, 1.08, 0.34), (0.26, 1.26, 0.46)), ((-0.06, 1.08, 0.40), (-0.18, 1.18, 0.62))):
        m = (V(*a) + V(*b)) / 2 + V(0, 0.05, 0)
        h.strand([a, m, b], 0.13, 0.07, peak=0.3)
    h.sides(-0.52, 0.18, 0.09, phi=316, flick=0.08)
    return h


@style("tied_back")
def _():
    """long, the two sides drawn back in thin plaits that meet behind"""
    h = Hair(322); h.cap("low", 0.07, 0.03)
    long(h, -1.60, 7, 0.0, 0.05, 0.42, 0.12, 0.30, 0.25)
    parted(h, 0.0, ((0.40, 0.24), (0.58, 0.06)), 0.27, 0.10)
    for s in (1, -1):
        h.loc([(s * 0.10, 0.74, -0.40), at(-s * 62, 0.74, 0.40), at(-s * 96, 0.79, 0.24), at(-s * 134, 0.86, 0.14), at(-s * 168, 0.90, 0.06)], 0.075, 10, 0.9, 6, dye=(5, 6))
    h.band((0, 0.04, 0.92), 0.085, (0, 1, 0.1), 0.05)
    h.tail((0, 0.03, 0.93), [(0, -0.30, 1.00), (0, -0.85, 1.00)], 0.15, 0.08, 5, 0.06)
    h.sides(-0.80, 0.16, 0.08, phi=316, flick=0.02)
    return h


@style("halo_long")
def _():
    """a plait laid round the crown, the hair long under it"""
    h = Hair(323); h.cap("low", 0.07, 0.03)
    h.fall(around(18, 162, 8), [-1.30, -1.55, -1.40], w=0.40, h=0.13, off=0.09, top=44, flare=0.12, wave=0.05, j=0.25)
    for i in range(22):
        a = 360 * i / 22
        c = scalp(a, 42, 0.11)
        n = head_n(surf(unit(c)))
        nx = scalp(a + 24, 42 + (8 if i % 2 else -8), 0.11)
        h.strand([c + V(0, 0.06 if i % 2 else -0.06, 0), (c + nx) / 2 + n * 0.07, nx], 0.22, 0.12, root=0.6, peak=0.5, tip=0.4, out=lambda p, n=n: n, n=4, k0=0.8, dye=(5, 6), streak=i % 6 < 2)
    h.ring([330, 30, 90, 150, 210, 270], 2, 38, w=0.40, h=0.10, off=(0.06, 0.07), tail=0.04, flick=0.0)
    wisps(h, y=0.17, w=0.17)
    h.sides(-0.80, 0.20, 0.09, phi=318, curl=0.04)
    return h


@style("side_bun")
def _():
    """a loose bun low behind one ear, a long lock left out on the other side"""
    h = Hair(324); drawn(h, (0.50, -0.14, 0.40), 88, 17, 62, 0.38)
    h.band((0.54, -0.17, 0.44), 0.14, (0.7, -0.3, 0.6), 0.05)
    h.bun((0.70, -0.24, 0.56), 0.25, 7)
    sweep(h, 1, ends=((-0.62, 0.0), (-0.48, 0.12), (-0.28, 0.20)), w=0.30, back=((0.46, 0.18), (0.60, 0.0)))
    h.strand([at(-60, 0.70, 0.40), at(-66, 0.80, 0.0), (-0.70, -0.45, -0.58), (-0.64, -0.85, -0.62)], 0.20, 0.10, peak=0.45)
    h.strand([(0.72, -0.40, 0.56), (0.78, -0.62, 0.60), (0.70, -0.88, 0.70)], 0.13, 0.07, peak=0.3)
    return h


@style("stacked_tails")
def _():
    """three short tails one under the other down the back of the head, the sides drawn flat"""
    h = Hair(325); h.cap("pulled", 0.05, 0.03, k=0.84)
    ties = ((V(0, 0.76, 0.06), V(0, 0.9, 0.35), 62), (V(0, 0.54, 0.48), V(0, 0.45, 0.9), 82), (V(0, 0.04, 0.68), V(0, -0.05, 1), 96))
    for k, (T, ax, th) in enumerate(ties):
        for p in ((262, 278, 246, 296, 312, 228) if k == 0 else (322, 338, 202, 218, 350, 190) if k == 1 else (6, 30, 56, 84, 108, 134, 160, 176)):
            h.comb(p, th if k else 60, T, 0.32)
        ax = unit(ax)
        c = T + ax * 0.10
        h.band(tuple(c), 0.12, tuple(ax), 0.05)
        h.tail(tuple(c), [tuple(c + ax * 0.24 + V(0, 0.10, 0.02)), tuple(c + ax * 0.44 + V(0, -0.02, 0.10)), tuple(c + ax * 0.50 + V(0, -0.32, 0.14))], 0.23, 0.12, 6, 0.12)
    h.strand([(0.10, 0.60, -0.56), (0.20, 0.52, -0.74), (0.34, 0.26, -0.66)], 0.15, 0.08, peak=0.4)
    h.strand([(-0.12, 0.60, -0.56), (-0.28, 0.48, -0.72), (-0.44, 0.12, -0.58)], 0.17, 0.08, peak=0.4)
    return h


@style("low_twins_front")
def _():
    """two long tails tied low and laid over the shoulders in front"""
    h = Hair(326)
    for s, B in two(h, (0.54, -0.22, 0.10)):
        h.band(B + V(s * 0.05, -0.04, -0.03), 0.12, (s * 0.6, -0.6, -0.5), 0.05)
        h.tail(tuple(B), [(s * 0.76, -0.40, -0.20), (s * 0.72, -0.66, -0.62), (s * 0.64, -1.15, -0.68), (s * 0.58, -1.62, -0.66)], 0.26, 0.13, 7, 0.11)
    jag(h, (0.07, 0.18, 0.14, 0.21, 0.18, 0.08), 0.26, 0.10)
    h.sides(-0.24, 0.14, 0.07, phi=316)
    return h


@style("folded_tail")
def _():
    """a tail folded up on itself, its ends standing out over the tie like a fan"""
    h = Hair(327); drawn(h, (0, 0.34, 0.62), 94, 17)
    h.band((0, 0.36, 0.70), 0.17, (0, 0.3, 1), 0.06)
    for i in range(7):  # (the loop)
        x = lerp(-0.17, 0.17, i / 6)
        h.strand([(x * 0.7, 0.32, 0.70), (x * 1.1, 0.02, 0.90), (x * 1.3, -0.22, 0.88), (x * 1.2, -0.12, 0.76), (x * 0.8, 0.26, 0.74)], 0.17, 0.10, root=0.7, peak=0.5, tip=0.5, out=lambda p, x=x: unit(V(x, -0.1, 1)))
    for i in range(7):  # (the ends)
        a = math.radians(lerp(-68, 68, i / 6))
        d = V(math.sin(a), math.cos(a) * 0.95, 0.42)
        b = V(0, 0.42, 0.72)
        h.strand([b, b + d * 0.26, b + d * (0.52 + 0.10 * (i % 2)) + V(0, -0.04, 0.10)], 0.21, 0.10, root=0.6, peak=0.4, point=0.9, out=lambda p: V(0, 0.2, 1))
    jag(h, (0.05, 0.18, 0.13, 0.20, 0.06), 0.28, 0.11)
    h.sides(-0.32, 0.17, 0.08, phi=316)
    return h


@style("high_plait")
def _():
    """drawn hard up to the crown and plaited in one thick rope to the waist"""
    h = Hair(328); drawn(h, (0, 0.70, 0.22), 96, 17)
    h.band((0, 0.82, 0.27), 0.17, (0, 0.95, 0.4), 0.06)
    h.band((0, 0.90, 0.31), 0.15, (0, 0.95, 0.45), 0.05, 0.55)
    h.braid([(0, 0.90, 0.32), (0, 1.12, 0.56), (0, 0.92, 0.94), (0, 0.30, 1.10), (0, -0.60, 1.05), (0, -1.40, 0.96)], 0.32, 0.18, 11)
    h.band((0, -1.41, 0.96), 0.085, (0, 1, 0), 0.05)
    h.tail((0, -1.41, 0.96), [(0, -1.56, 0.95), (0, -1.78, 0.93)], 0.13, 0.07, 5, 0.06)
    h.strand([(0.10, 0.58, -0.58), (0.24, 0.52, -0.74), (0.44, 0.20, -0.64), (0.50, -0.16, -0.54)], 0.15, 0.08, peak=0.4)
    h.strand([(-0.10, 0.58, -0.58), (-0.24, 0.52, -0.74), (-0.44, 0.20, -0.64), (-0.50, -0.16, -0.54)], 0.15, 0.08, peak=0.4)
    return h


@style("spiked_tail")
def _():
    """tied at the back of the crown, the short tail bursting up in points; a rough fringe"""
    h = Hair(329); drawn(h, (0, 0.62, 0.42), 92, 15)
    c = V(0, 0.68, 0.54)
    h.band(tuple(c), 0.15, (0, 0.7, 0.7), 0.055)
    for i in range(9):
        a = math.radians(lerp(-115, 115, i / 8))
        d = unit(V(math.sin(a) * 0.95, math.cos(a) * 0.95 + 0.10, 0.60))
        ln = 0.66 - 0.18 * abs(i - 4) / 4 + 0.08 * (i % 2)
        h.strand([c, c + d * ln * 0.45, c + d * ln + V(0, 0.02, 0.10)], 0.27, 0.13, root=0.6, peak=0.35, point=0.8, out=lambda p: unit(V(0, 0.5, 1)))
    for x, ln in ((-0.10, 0.50), (0.10, 0.44)):
        h.strand([c, c + V(x, 0.10, ln * 0.6), c + V(x * 1.6, 0.0, ln)], 0.24, 0.12, root=0.6, peak=0.35, point=0.8)
    jag(h, (-0.02, 0.14, 0.08, 0.20, 0.17, 0.0), 0.29, 0.12)
    h.sides(-0.40, 0.22, 0.10, phi=318, flick=0.10)
    return h


@style("sword_knot")
def _():
    """drawn back to a low knot, two long locks left hanging before the ears"""
    h = Hair(330); drawn(h, (0, 0.02, 0.66), 88, 19, 64, 0.38)
    h.band((0, 0.02, 0.73), 0.13, (0, 0, 1), 0.05)
    h.bun((0, 0.03, 0.88), 0.22, 7)
    h.strand([(0.10, 0.05, 0.92), (0.26, 0.22, 1.02), (0.36, 0.18, 1.12)], 0.11, 0.06, peak=0.3)
    for s in (1, -1):
        h.strand([(s * 0.06, 0.70, -0.30), (s * 0.20, 0.74, -0.58), (s * 0.50, 0.38, -0.60), (s * 0.60, -0.05, -0.50), (s * 0.60, -0.55, -0.58), (s * 0.56, -0.98, -0.62)], 0.20, 0.10, peak=0.45, point=1.3)
    return h


@style("pinned_bun")
def _():
    """a full bun high at the back, two long pins through it, the ends of the hair falling from it"""
    h = Hair(331); drawn(h, (0, 0.56, 0.48), 95, 17)
    c = V(0, 0.70, 0.66)
    h.band((0, 0.62, 0.54), 0.18, (0, 0.6, 0.8), 0.05)
    h.bun(tuple(c), 0.30, 8)
    for s in (1, -1):  # (the pins)
        a, b = c + V(s * 0.50, 0.40, 0.02), c + V(-s * 0.42, -0.30, 0.06)
        h.m.add(tube([a, (a + b) / 2, b], 0.028, 6).tint((0.36, 0.36, 0.36)))
        h.m.add(tube([a, a + (a - b) * 0.05, a + (a - b) * 0.10], 0.055, 6, radii=[0.8, 1.0, 0.5]).tint((0.50, 0.50, 0.50)))
    h.tail((0, 0.52, 0.80), [(0, 0.34, 1.00), (0, -0.10, 1.04), (0, -0.62, 1.00)], 0.20, 0.10, 6, 0.10)
    parted(h, 0.0, ((0.42, 0.20), (0.58, -0.02)), 0.24, 0.10)
    h.sides(-0.44, 0.15, 0.08, phi=316, curl=0.03)
    return h
