"""
THE WORLD KIT'S SHAPES AND REGISTRY (tools/blender/world.py builds it; world_city.py and
world_dungeon.py fill it; preview.py world renders with it).

Every role is modelled in studs, in the local space of the Roblox part that plays it (X right,
Y up, -Z forward: out of a facade, into a room, toward the street), centred on the part, at
REF: the size the game's builders make that part at most (tools/blender/world_layout.luau prints
them). A role is one or more PIECES: a closed mesh each, with a LOOK (Hunter/WorldKit.LOOKS:
"self" is the part's own colour and material, "glass", "iron", "lamp"... a fixed one, "trim" a
shade of the part's). A piece may reach outside the part's box (a lamp's arm, a car's cabin
over its body, an arch down to the floor): the game places each piece by its box in the part's
size, so at any size the role stretches the way the part does.

	@role("lamp_street", ref=(0.5, 16, 0.5), covers=True)
	def lamp_street():
		return [("self", pole), ("lamp", lens)]

A cylinder part's own axis is its X (Roblox draws cylinders that way): a role laid on one is
modelled Y-up and turned with xup(). covers=True: the role's mesh draws the parts around it
that carry WorldCover (they're hidden once it's on). keep=True: the part stays seen (a sign's
plate with its text). variants(): a role drawn by one of several meshes, chosen by the part's
width (window rows: as many bays as fit) or by where it stands (rocks).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit  # noqa: E402  (the character kit's shapes: lathe, rbox, torus, sweep_tube, superq...)

merge, moved, turned, lathe, torus, loft = kit.merge, kit.moved, kit.turned, kit.lathe, kit.torus, kit.loft

# ── the registry ─────────────────────────────────────────────────────────────────
ENTRIES = {}  # name -> {ref, build, covers, keep, smooth}
VARIANTS = {}  # role -> {by: "x"|"y"|"z"|"hash", bay: studs, list: [(n, entry)] or [entry]}
ALIASES = {}  # role -> {base: entry, looks: {piece index: look}}
ORDER = []


def role(name, ref, covers=False, keep=False, smooth=38):
    """Register a mesh entry: fn() -> [(look, (verts, faces)) or (look, vf, tag)], main first."""
    def deco(fn):
        ENTRIES[name] = dict(ref=tuple(float(x) for x in ref), build=fn, covers=covers, keep=keep, smooth=smooth)
        ORDER.append(name)
        return fn
    return deco


def entry(name, ref, fn, covers=False, keep=False, smooth=38):
    ENTRIES[name] = dict(ref=tuple(float(x) for x in ref), build=fn, covers=covers, keep=keep, smooth=smooth)
    ORDER.append(name)


def variants(role_name, by, items, bay=1.0):
    VARIANTS[role_name] = dict(by=by, bay=bay, list=items)


def alias(role_name, base, looks):
    ALIASES[role_name] = dict(base=base, looks=looks)


# ── shapes (studs) ───────────────────────────────────────────────────────────────
def at(vf, x=0.0, y=0.0, z=0.0):
    return moved(vf, x, y, z)


def scaled(vf, sx=1.0, sy=1.0, sz=1.0):
    return moved(vf, 0, 0, 0, sx, sy, sz)


def rot(vf, axis, deg):
    return turned(vf, axis, deg)


def box(sx, sy, sz, x=0.0, y=0.0, z=0.0, r=0.0, k=1):
    """A box (a bevelled one with r > 0) centred at (x, y, z)."""
    if r > 0:
        v, f = kit.rbox(sx / 2, sy / 2, sz / 2, min(r, sx / 2 * 0.98, sy / 2 * 0.98, sz / 2 * 0.98), k=k, support=False)
    else:
        hx, hy, hz = sx / 2, sy / 2, sz / 2
        v = [[-hx, -hy, -hz], [hx, -hy, -hz], [hx, hy, -hz], [-hx, hy, -hz], [-hx, -hy, hz], [hx, -hy, hz], [hx, hy, hz], [-hx, hy, hz]]
        f = [[0, 3, 2, 1], [4, 5, 6, 7], [0, 1, 5, 4], [2, 3, 7, 6], [1, 2, 6, 5], [0, 4, 7, 3]]
    return at((v, f), x, y, z)


def span(a, b, w, h=None, r=0.0):
    """A square bar (w by h) from point a to point b."""
    a, b = list(a), list(b)
    d = [b[i] - a[i] for i in range(3)]
    ln = math.sqrt(sum(c * c for c in d)) or 1e-6
    vf = box(w, ln, h or w, r=r)
    # turn Y onto d
    y = [c / ln for c in d]
    up = [0.0, 1.0, 0.0]
    ax = [up[1] * y[2] - up[2] * y[1], up[2] * y[0] - up[0] * y[2], up[0] * y[1] - up[1] * y[0]]
    s = math.sqrt(sum(c * c for c in ax))
    c = y[1]
    v, f = vf
    if s > 1e-6:
        ax = [q / s for q in ax]
        ang = math.atan2(s, c)
        v = [rotate_axis(p, ax, ang) for p in v]
    elif c < 0:
        v = [[p[0], -p[1], -p[2]] for p in v]
    mid = [(a[i] + b[i]) / 2 for i in range(3)]
    return [[p[0] + mid[0], p[1] + mid[1], p[2] + mid[2]] for p in v], f


def rotate_axis(p, axis, ang):
    x, y, z = p
    ux, uy, uz = axis
    c, s = math.cos(ang), math.sin(ang)
    dot = ux * x + uy * y + uz * z
    cx, cy, cz = uy * z - uz * y, uz * x - ux * z, ux * y - uy * x
    return [x * c + cx * s + ux * dot * (1 - c), y * c + cy * s + uy * dot * (1 - c), z * c + cz * s + uz * dot * (1 - c)]


def cyl(r, h, x=0.0, y=0.0, z=0.0, axis="y", seg=12, r2=None, caps=True):
    """A cylinder (a cone frustum with r2) along an axis, centred at (x, y, z)."""
    return at(lathe([(-h / 2, r), (h / 2, r if r2 is None else r2)], seg, axis, caps), x, y, z)


def lathe_at(profile, seg=16, x=0.0, y=0.0, z=0.0, axis="y"):
    """Revolve [(t, r)] (t along the axis, absolute) about an axis through (x, y, z)."""
    clean = [(t, max(r, 1e-4)) for (t, r) in profile]
    return at(lathe(clean, seg, axis, True), x, y, z)


def ring(R, r, x=0.0, y=0.0, z=0.0, axis="y", seg=24, sides=6):
    return at(torus(R, r, seg, sides, axis), x, y, z)


def tube(path, r, seg=6, caps=True):
    return kit.sweep_tube(path, r, seg, caps, caps)


def prism(poly, z0, z1):
    """A 2D outline in the X-Y plane (counter-clockwise), extruded from z0 to z1 (ngon caps)."""
    n = len(poly)
    v = [[p[0], p[1], z0] for p in poly] + [[p[0], p[1], z1] for p in poly]
    f = [list(range(n))[::-1], [n + i for i in range(n)]]
    for i in range(n):
        j = (i + 1) % n
        f.append([i, j, n + j, n + i])
    return v, f


def slab_xy(poly, depth, z=0.0):
    return prism(poly, z - depth / 2, z + depth / 2)


def xup(vf):
    """A Y-up model onto a cylinder part's frame (the part's X is up): (x, y, z) -> (y, -x, z)."""
    v, f = vf
    return [[p[1], -p[0], p[2]] for p in v], f


def xaxis(vf):
    """A model round the Y axis onto a part whose own X is that axis (a wheel, a gear, a drum
    lying down): (x, y, z) -> (y, x, z) with the winding kept."""
    v, f = vf
    return [[p[1], p[0], p[2]] for p in v], [list(reversed(face)) for face in f]


def mirror_x(vf):
    v, f = vf
    return [[-p[0], p[1], p[2]] for p in v], [list(reversed(face)) for face in f]


def remap(vf, fn):
    v, f = vf
    return [list(fn(*p)) for p in v], f


def noise(x, y, z, freq=1.0, seed=0.0):
    return kit.hash_noise(x * freq, y * freq, z * freq, 1.0, seed)


def blob(sx, sy, sz, e1=0.7, e2=0.7, nu=20, nv=12, amp=0.0, freq=1.0, seed=0.0, flat_back=None):
    """A superquadric (rounded box to ellipsoid) sx by sy by sz, its surface pushed out and in by
    noise (amp: a fraction of the size). flat_back: squash the +Z side flat (against a wall)."""
    v, f = kit.superq(e1, e2, nu, nv)
    out = []
    for (x, y, z) in v:
        d = 1.0 + amp * noise(x * 2.3, y * 2.3, z * 2.3, freq, seed)
        px, py, pz = x * sx * d, y * sy * d, z * sz * d
        if flat_back is not None and pz > flat_back * sz:
            pz = flat_back * sz + (pz - flat_back * sz) * 0.15
        out.append([px, py, pz])
    return out, f


def rock(sx, sy, sz, seed=0.0, amp=0.16, chunks=3, flat_back=0.38, nu=14, nv=9):
    """A rock: a lumpy block with flat-ish facets, sometimes a second lump grown into it."""
    parts = [blob(sx, sy, sz, 0.55, 0.5, nu, nv, amp, 1.6, seed, flat_back)]
    for k in range(1, chunks):
        a = seed * 1.7 + k * 2.1
        w = 0.42 + 0.12 * math.sin(a * 1.3)
        cx = math.sin(a) * sx * 0.25
        cy = (math.cos(a * 0.7) * 0.3 - 0.12) * sy
        lump = blob(sx * w, sy * (w + 0.1), sz * 0.7, 0.6, 0.55, 10, 7, amp * 1.2, 2.0, seed + k * 3.3, 0.3)
        parts.append(at(lump, cx, cy, -sz * 0.12))
    return merge(*parts)


def crystal(r, h, sides=6, tip=0.32, seed=0.0, lean=0.0):
    """A crystal: a faceted prism with a pointed tip, its base at y = -h/2."""
    body = h * (1 - tip)
    v, f = [], []
    rings = []
    for (y, k) in ((-h / 2, 0.82), (-h / 2 + body * 0.18, 1.0), (-h / 2 + body, 0.94)):
        ring_ = []
        for i in range(sides):
            a = 2 * math.pi * (i + 0.5 * (seed % 1)) / sides
            w = 1.0 + 0.12 * math.sin(i * 2.3 + seed)
            ring_.append([math.cos(a) * r * k * w + lean * (y + h / 2), y, math.sin(a) * r * k * w])
        rings.append(ring_)
    vf = loft(rings, cap0=True, cap1=False)
    v, f = vf
    top = len(v)
    v.append([lean * h * 0.9 + r * 0.08 * math.sin(seed), h / 2, r * 0.08 * math.cos(seed)])
    last = (len(rings) - 1) * sides
    for i in range(sides):
        f.append([top, last + (i + 1) % sides, last + i])
    return v, f


def arch_points(w, rise, n=12, y0=0.0):
    """Points along a segmental arch from x=-w/2 to w/2, its crown rise above y0."""
    if rise <= 0:
        return [(-w / 2 + w * i / n, y0) for i in range(n + 1)]
    R = (w * w / 4 + rise * rise) / (2 * rise)
    cy = y0 + rise - R
    a0 = math.asin(min(1.0, (w / 2) / R))
    return [(R * math.sin(-a0 + 2 * a0 * i / n), cy + R * math.cos(-a0 + 2 * a0 * i / n)) for i in range(n + 1)]


def arch_slab(w_out, w_in, y_spring, rise, top, depth, n=12, z=0.0):
    """The stone over an opening: flat on top at `top`, its underside a segmental arch from the
    springing line y_spring (rising `rise`), from x=-w_out/2 to w_out/2."""
    under = arch_points(w_in, rise, n, y_spring)
    poly = [(-w_out / 2, y_spring), (-w_in / 2, y_spring)] + under[1:-1] + [(w_in / 2, y_spring), (w_out / 2, y_spring), (w_out / 2, top), (-w_out / 2, top)]
    # (counter-clockwise: along the bottom left to right, back along the top)
    return slab_xy(poly, depth, z)


def gable(w, h, d, x=0.0, y=0.0, z=0.0, overhang=0.0):
    """A pitched roof: a triangular prism along X, eaves at y, ridge at y + h."""
    poly = [(-d / 2 - overhang, 0.0), (d / 2 + overhang, 0.0), (0.0, h)]
    v, f = prism(poly, -w / 2, w / 2)
    # prism runs along Z in the X-Y plane: turn it so its length is X and its width Z
    v = [[p[2], p[1], p[0]] for p in v]
    f = [list(reversed(face)) for face in f]
    return at((v, f), x, y, z)


def row(fn, n, step, axis="x", start=None):
    """n copies of fn(i) along an axis, centred (or from `start`)."""
    parts = []
    s0 = -(n - 1) * step / 2 if start is None else start
    for i in range(n):
        vf = fn(i)
        o = s0 + i * step
        parts.append(at(vf, o, 0, 0) if axis == "x" else (at(vf, 0, o, 0) if axis == "y" else at(vf, 0, 0, o)))
    return merge(*parts)


def bbox(vf):
    v = vf[0]
    lo = [min(p[k] for p in v) for k in range(3)]
    hi = [max(p[k] for p in v) for k in range(3)]
    return lo, hi
