"""
THE SCULPTED HAIRCUTS (the kit's 24 hair_* roles, Looks.HAIR's kit entries), built from code.

Each cut is modelled in the head's own space (the round R6 head: 1.25 a side, its centre at 0;
X right, Y up, -Z forward) the way stylised anime hair is: out of clumps. A clump is a lock swept
along a smooth path from the crown over the scalp and off it, its cross-section a lens (wide, the
flat side to the head) that swells and then tapers to a point. A cut is a few dozen of them laid
in layers over a thin cap that hugs the skull and tucks its edge into the skin, so no skin shows
between them:
  - a fringe of pointed locks breaking the forehead line (the tips stay above the brows, which
    R6Rig draws in the hair's colour; one may dip between them)
  - side locks framing the face, in front of where ears would be (the head has none)
  - the volume on top: locks from the crown's whorl, standing off the scalp
  - layered tufts at the back and the nape, their tips flicked out
  - and what the cut is: falls, tails, buns, a braid, spikes, curls, locs
Every clump keeps its own vertices, so the shading breaks between clumps (the grooves that let one
dye colour still read as strands), and nothing is decimated: the tips stay points.

`kit.py` asks for each one by role (hair_mesh), fits it to its box for the kit and gives R6Rig its
box (R6Rig.HAIR). The head's shape is R6Rig.headRadius's: round about Y, its profile the
superellipse the classic head has.
"""

import math

import numpy as np

R = 0.625  # (the round head's radius, R6Rig: HEAD / 2)
Q = 2.0 / 0.45  # (its profile: a superellipse, as R6Rig.headRadius)
DOWN = np.array([0.0, -1.0, 0.0])


def _n(v):
    v = np.asarray(v, float)
    m = float(np.linalg.norm(v))
    return v / m if m > 1e-12 else v


def lerp(a, b, t):
    return a + (b - a) * t


def alerp(a, b, t):
    """From angle a to angle b (degrees) the short way round."""
    return a + (((b - a + 180.0) % 360.0) - 180.0) * t


def smooth(a, b, t):
    t = min(1.0, max(0.0, (t - a) / (b - a)))
    return t * t * (3 - 2 * t)


# ── the head ──────────────────────────────────────────────────────────────────
def _F(p):
    rho = math.hypot(p[0], p[2])
    return (rho / R) ** Q + (abs(p[1]) / R) ** Q


def surf(d):
    """The head's surface along the direction d from its centre."""
    d = np.asarray(d, float)
    return d * _F(d) ** (-1.0 / Q)


def normal(p):
    """The head's outward normal at (or radially under) p."""
    p = np.asarray(p, float)
    rho = math.hypot(p[0], p[2])
    a = (rho / R) ** (Q - 1)
    b = (abs(p[1]) / R) ** (Q - 1) * (1 if p[1] >= 0 else -1)
    n = np.array([a * p[0] / rho if rho > 1e-9 else 0.0, b, a * p[2] / rho if rho > 1e-9 else 0.0])
    return _n(n)


def dirn(phi, th):
    """A direction from the head's centre: phi round it (0 = +X the right, 90 = +Z the back,
    180 = the left, 270 = -Z the face), th down from the crown (0 the top, 90 the middle)."""
    ph, t = math.radians(phi), math.radians(th)
    return np.array([math.sin(t) * math.cos(ph), math.cos(t), math.sin(t) * math.sin(ph)])


def scalp(phi, th, off=0.0):
    """A point `off` out from the head's surface at (phi, th)."""
    s = surf(dirn(phi, th))
    return s + off * normal(s)


def th_at(phi, y):
    """How far down from the crown (th) the head's surface is at height y, at phi."""
    lo, hi = 0.0, 179.0
    for _ in range(40):
        mid = (lo + hi) / 2
        if surf(dirn(phi, mid))[1] > y:
            lo = mid
        else:
            hi = mid
    return (lo + hi) / 2


def phi_at(x, front=True):
    """The phi over the face (front) or the back of the head where the head is x across."""
    a = math.degrees(math.asin(max(-0.99, min(0.99, x / R))))
    return (270 + a) if front else (90 - a)


def push(p, off=0.02, body=True):
    """p moved out of the head (to `off` off its surface) and, below the head, out of the torso's
    back (the torso is 2 x 2 x 1 under the head: its top at y -0.625)."""
    p = np.asarray(p, float).copy()
    if p[1] > -0.66:
        s = surf(p)
        rs, rp = float(np.linalg.norm(s)), float(np.linalg.norm(p))
        if rp < rs + off:
            p = s * (rs + off) / max(rs, 1e-9)
    if body and p[1] < -0.56 and abs(p[0]) < 1.04 and -0.62 < p[2] < 0.64:
        # (hair below the jaw lies on the back or the shoulders, not in them)
        if p[2] > -0.1:
            p[2] = 0.64 + 0.0 * p[2]
        else:
            p[2] = -0.62
    return p


# ── a lock: a lens swept along a path, swelling then tapering to a point ───────────────────
def spline(ctrl, n):
    """n points evenly along a Catmull-Rom curve through the control points; and its length."""
    P = np.array(ctrl, float)
    if len(P) == 2:
        P = np.array([P[0], (P[0] + P[1]) / 2, P[1]])
    ext = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    pts = []
    for i in range(len(P) - 1):
        p0, p1, p2, p3 = ext[i], ext[i + 1], ext[i + 2], ext[i + 3]
        for k in range(12):
            u = k / 12
            pts.append(0.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (-p0 + 3 * p1 - 3 * p2 + p3) * u ** 3))
    pts.append(P[-1])
    pts = np.array(pts)
    s = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    L = float(s[-1])
    ts = np.linspace(0.0, L, n)
    return np.stack([np.interp(ts, s, pts[:, k]) for k in range(3)], 1), L


def taper(t, root=0.7, peak=0.32, point=0.85):
    """A lock's width along it (0 the root, 1 the tip): from `root` up to its widest at `peak`,
    then down to a point (point < 1: a fuller, leaf-like lock; > 1 a needle)."""
    if t <= peak:
        return lerp(root, 1.0, smooth(0.0, 1.0, t / peak) if peak > 0 else 1.0)
    return max(0.0, (1.0 - t) / (1.0 - peak)) ** point


def sweep(path, w, h, sides=6, inner=0.45, out_of=None, twist=0.0):
    """A closed lock along `path` (N x 3): widths w and thicknesses h per point (the last 0: a
    point), its cross-section a lens whose outer half is fuller than the half against the head
    (inner). The flat of it faces away from `out_of` (a point: by default the head's axis at the
    lock's height, clamped to the head). Returns (verts, faces), faces wound outward."""
    path = np.asarray(path, float)
    n = len(path)
    T = np.gradient(path, axis=0)
    T = np.array([_n(t) for t in T])
    verts, faces = [], []
    prev = None
    rings = []
    for i in range(n):
        p, t = path[i], T[i]
        c = np.array([0.0, min(0.1, max(-3.0, p[1])), 0.0]) if out_of is None else np.asarray(out_of, float)
        o = p - c
        o = o - (o @ t) * t
        if np.linalg.norm(o) < 1e-3 * max(1e-3, np.linalg.norm(p - c)):
            o = prev - (prev @ t) * t if prev is not None else np.cross(t, [1.0, 0.0, 0.0])
        N = _n(o)
        if prev is not None and N @ prev < 0.2:
            # (never flip round from one ring to the next)
            N = _n(prev - (prev @ t) * t) if np.linalg.norm(prev - (prev @ t) * t) > 1e-3 else N
        prev = N
        B = np.cross(t, N)
        if twist:
            a = twist * i / max(1, n - 1)
            B, N = B * math.cos(a) + N * math.sin(a), N * math.cos(a) - B * math.sin(a)
        if i == n - 1 and w[i] < 1e-6:
            rings.append([len(verts)])
            verts.append(p.tolist())
            continue
        ring = []
        for k in range(sides):
            a = 2 * math.pi * k / sides
            ca, sa = math.cos(a), math.sin(a)
            x = ca * w[i] / 2
            y = sa * h[i] / 2 * (1.0 if sa > 0 else inner)
            ring.append(len(verts))
            verts.append((p + B * x + N * y).tolist())
        rings.append(ring)
    # (quads round the tube, the root capped with a fan, the tip a point)
    for j in range(n - 1):
        a, b = rings[j], rings[j + 1]
        for k in range(sides):
            k2 = (k + 1) % sides
            if len(b) == 1:
                faces.append([a[k], b[0], a[k2]])
            else:
                faces.append([a[k], b[k], b[k2], a[k2]])
    c0 = len(verts)
    verts.append(path[0].tolist())
    r0 = rings[0]
    for k in range(sides):
        faces.append([c0, r0[k], r0[(k + 1) % sides]])
    return verts, faces


class Cut:
    """A haircut being built: its vertices and faces (quads and triangles), and solids to skin."""

    def __init__(self):
        self.v, self.f = [], []
        self.solids = []  # ((sdf shape, resolution, triangles)): kit.py skins and merges them

    def add(self, vf):
        v, f = vf
        o = len(self.v)
        self.v.extend([list(map(float, p)) for p in v])
        self.f.extend([[i + o for i in face] for face in f])

    def lock(self, ctrl, w, flat=0.34, sides=6, n=None, root=0.65, peak=0.5, point=0.8, inner=0.4, hmax=0.085, out_of=None, wave=None, bulge=None):
        """A lock through the control points (root first), `w` wide at its widest."""
        L = sum(float(np.linalg.norm(np.subtract(ctrl[i + 1], ctrl[i]))) for i in range(len(ctrl) - 1))
        n = n or int(min(12, max(5, round(L / 0.1) + 3)))
        path, L = spline(ctrl, n)
        ts = np.linspace(0, 1, n)
        ws = np.array([w * taper(t, root, peak, point) for t in ts])
        if bulge is not None:
            ws = ws * np.array([bulge(t) for t in ts])
        hs = np.minimum(ws * flat, hmax)
        if wave is not None:
            path = path + np.array([wave(t) for t in ts])
        self.add(sweep(path, ws, hs, sides, inner, out_of))

    def cap(self, line, top=0.05, edge=0.024, nu=24, rows=6, ridges=0, ridge=0.0, tuck=4.0):
        """The cap under the locks: over the skull from the crown down to the hairline (`line`:
        keys (phi, th)), `top` off the head at the crown and `edge` at the hairline, then turned in
        under the skin `tuck` degrees below it (so the hairline is clean and nothing shows
        between the locks). ridges: grooves from the crown (a buzz cut's texture)."""
        if top < 0.04:
            # (a close cap: finer, so its flat faces stay off the head's)
            nu, rows = max(nu, 40), max(rows, 10)
        verts, faces = [], []
        for i in range(nu):
            phi = 360.0 * i / nu
            th_h = ring_at(line, phi)
            col = []
            for j in range(1, rows + 2):
                if j <= rows:
                    v = j / rows
                    th = th_h * v
                    off = lerp(top, edge, v ** 1.6)
                    if ridges:
                        off -= ridge * (0.5 + 0.5 * math.cos(math.radians(phi) * ridges + v * 2.0)) * smooth(0.0, 0.3, v)
                else:
                    th, off = th_h + tuck, -0.02
                col.append(scalp(phi, th, off))
            verts.append(col)
        V = [scalp(0, 0, top).tolist()]
        rows1 = rows + 1
        for j in range(rows1):
            for i in range(nu):
                V.append(verts[i][j].tolist())
        idx = lambda i, j: 1 + j * nu + (i % nu)
        F = []
        for i in range(nu):
            F.append([0, idx(i + 1, 0), idx(i, 0)])
        for j in range(rows1 - 1):
            for i in range(nu):
                F.append([idx(i, j), idx(i + 1, j), idx(i + 1, j + 1), idx(i, j + 1)])
        self.add((V, F))

    def mesh(self):
        """(verts, faces) as lists, every face a triangle or a quad, wound outward."""
        return self.v, self.f


def ring_at(keys, phi):
    """A value round the head from keys [(phi, value)], wrapping at 360 (smoothly)."""
    ks = sorted(keys)
    xs = [k for k, _ in ks]
    ys = [v for _, v in ks]
    xs = [xs[-2] - 360, xs[-1] - 360] + xs + [xs[0] + 360, xs[1] + 360]
    ys = [ys[-2], ys[-1]] + ys + [ys[0], ys[1]]
    phi = phi % 360.0
    for i in range(1, len(xs) - 2):
        if xs[i] <= phi <= xs[i + 1]:
            u = (phi - xs[i]) / max(1e-9, xs[i + 1] - xs[i])
            p0, p1, p2, p3 = ys[i - 1], ys[i], ys[i + 1], ys[i + 2]
            return 0.5 * (2 * p1 + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (-p0 + 3 * p1 - 3 * p2 + p3) * u ** 3)
    return ys[2]


# the hairlines (how far down from the crown the hair comes, round the head: the forehead at
# 270, the temples, over where the ears would be at 0 and 180, the nape at 90)
LINES = {
    "std": [(0, 97), (40, 104), (90, 108), (140, 104), (180, 97), (225, 80), (244, 65.5), (270, 63), (296, 65.5), (315, 80)],
    "high": [(0, 93), (40, 100), (90, 104), (140, 100), (180, 93), (230, 74), (250, 64), (270, 61), (290, 64), (310, 74)],
    "low": [(0, 100), (40, 108), (90, 113), (140, 108), (180, 100), (225, 82), (244, 66), (270, 64), (296, 66), (315, 82)],
    "fade": [(0, 99), (40, 106), (90, 110), (140, 106), (180, 99), (225, 80), (244, 65.5), (270, 63), (296, 65.5), (315, 80)],
    "top": [(0, 60), (40, 66), (90, 70), (140, 66), (180, 60), (230, 58), (270, 58), (310, 58)],
}


# ── the parts every cut is made of ───────────────────────────────────────────────────────
def over(phi0, th0, phi1, th1, off0, off1, bulge=0.0, k=5):
    """Control points over the scalp from (phi0, th0) to (phi1, th1), off it by off0 .. off1 and
    `bulge` more in the middle (the volume)."""
    return [scalp(alerp(phi0, phi1, i / k), lerp(th0, th1, i / k), lerp(off0, off1, i / k) + bulge * math.sin(math.pi * i / k)) for i in range(k + 1)]


def comb_at(x, line):
    """psi (for comb) where hair combed back from x across the forehead leaves the hairline."""
    phi = phi_at(x)
    y = float(scalp(phi, ring_at(LINES[line] if isinstance(line, str) else line, phi))[1])
    lo, hi = 0.0, 120.0
    for _ in range(40):
        mid = (lo + hi) / 2
        if comb(x, x, [mid], [0.0])[0][1] > y:
            lo = mid
        else:
            hi = mid
    return (lo + hi) / 2


def comb(x0, x1, psis, offs):
    """Points combed straight back over the head: at each psi (degrees from the top of the head,
    + toward the face, - toward the back) off the scalp by offs, from x0 across (the first) to x1
    (the last)."""
    pts = []
    n = len(psis)
    for i, (ps, off) in enumerate(zip(psis, offs)):
        t = i / max(1, n - 1)
        sx = max(-0.95, min(0.95, lerp(x0, x1, t) / R))
        cc = math.sqrt(1 - sx * sx)
        a = math.radians(ps)
        sp = surf(np.array([sx, cc * math.cos(a), -cc * math.sin(a)]))
        pts.append(sp + off * normal(sp))
    return pts


def flow(pts, length, out=0.3, down=0.5, steps=3, off=0.03, side=None, body=True):
    """The points continued from their end for `length`: the way they were going, bending out
    from the head (out) and down (down); side: a sideways pull (a vector)."""
    pts = [np.asarray(p, float) for p in pts]
    P = pts[-1].copy()
    D = _n(pts[-1] - pts[-2])
    nr = normal(surf(P)) if P[1] > -0.66 else _n([P[0], 0.0, P[2]])
    goal = D + out * nr + down * DOWN + (np.asarray(side, float) if side is not None else 0.0)
    goal = _n(goal)
    for j in range(1, steps + 1):
        a = j / steps
        d = _n(D * (1 - a) + goal * a)
        P = push(P + d * length / steps, off, body)
        pts.append(P)
    return pts


def hang(pts, bottom, flare=0.0, steps=4, z=None, wave=0.0, phase=0.0, off=0.03):
    """The points continued straight down to y = bottom (a fall of hair), easing from the way they
    were going, spreading out by `flare` and waving sideways by `wave`."""
    pts = [np.asarray(p, float) for p in pts]
    P0 = pts[-1].copy()
    D = _n(pts[-1] - pts[-2])
    out = _n([P0[0], 0.0, P0[2]]) if abs(P0[0]) + abs(P0[2]) > 1e-6 else np.array([0.0, 0.0, 1.0])
    side = np.array([-out[2], 0.0, out[0]])
    span = P0[1] - bottom
    for j in range(1, steps + 1):
        a = j / steps
        y = P0[1] - span * a
        p = P0 + D * 0.12 * math.sin(a * math.pi / 2) * (1 - a)
        p = np.array([p[0], y, p[2]]) + out * flare * a ** 1.3 + side * wave * math.sin(a * 2 * math.pi * 1.1 + phase) * a
        if z is not None:
            p[2] = max(p[2], z) if P0[2] > 0 else p[2]
        pts.append(push(p, off))
    return pts


def jit(i, seed, amp=1.0):
    """A repeatable wobble in -amp .. amp for the i-th lock."""
    x = math.sin(i * 12.9898 + seed * 78.233) * 43758.5453
    return (2 * (x - math.floor(x)) - 1) * amp


def fringe(cut, xs, tip_y=0.27, root_th=26.0, w=0.27, off=0.05, lift=0.06, sweep=0.0, curl=0.3, mid_y=None, flat=0.3, seed=1.0, point=0.8, sides=6, peak=0.55):
    """Bangs: a lock for each x across the forehead, from the top of the head over the brow, its tip
    at tip_y (above the brows, which R6Rig draws in the hair's colour); a lock in the middle (|x|
    under 0.08) may dip to mid_y, between the brows. sweep: how far (in x) the tips swing aside;
    curl: how much the tips turn in toward the face."""
    for i, x in enumerate(xs):
        y = mid_y if (mid_y is not None and abs(x + sweep * 0.6) < 0.08) else tip_y + abs(jit(i, seed, 0.02))
        phi = phi_at(x)
        phi_tip = phi_at(max(-0.58, min(0.58, x + sweep)))
        th_tip = th_at(phi_tip, y)
        th_line = th_at(phi, 0.44)
        pts = [scalp(phi, root_th, off * 0.6),
               scalp(phi, lerp(root_th, th_line, 0.55), off + lift),
               scalp(alerp(phi, phi_tip, 0.4), th_line, off + lift * 0.75),
               scalp(alerp(phi, phi_tip, 0.78), lerp(th_line, th_tip, 0.6), off + 0.02 + curl * 0.02),
               scalp(phi_tip, th_tip, off + 0.008)]
        cut.lock(pts, w * (1 + jit(i, seed + 3, 0.1)), flat=flat, root=0.5, peak=peak, point=point, sides=sides)


def vol(th, top=0.13, edge=0.05, side=0.02):
    """How far the hair stands off the scalp at th: most over the top of the head, least at its
    corners (the round head is boxy there), a little more again down the sides."""
    return edge + (top - edge) * (1 - smooth(4.0, 62.0, th)) + side * smooth(50.0, 85.0, th) * (1 - smooth(100.0, 120.0, th))


def crown(cut, phis, th_end, off=0.06, top=None, side=0.02, whorl=(90, 22), tail=0.14, out=0.45, down=0.3, w=0.42, flat=0.28, sweep=0.0, seed=2.0, point=0.75, k=5, sides=6, lengths=None, peak=0.55, bulge=0.0):
    """The top layer: a lock from near the crown's whorl down each phi to th_end (a number, or
    keys round the head), standing off the scalp by vol (the volume, `top` over the crown and
    `off` at its end), its tip flicking out past it by `tail` (a number or keys)."""
    top = off * 2.0 if top is None else top
    for i, phi in enumerate(phis):
        te = ring_at(th_end, phi) if isinstance(th_end, list) else th_end
        te += jit(i, seed, 2.5)
        tl = ring_at(tail, phi) if isinstance(tail, list) else tail
        if lengths:
            tl *= lengths[i % len(lengths)]
        wp, wt = whorl
        pts = [scalp(wp, wt, top * 0.8)]
        for j in range(1, k + 1):
            u = j / k
            th = lerp(wt + 8, te, u)
            pts.append(scalp(phi + sweep * u, th, vol(th, top, off, side) + bulge * math.sin(math.pi * u)))
        if tl > 0.01:
            pts = flow(pts, tl, out, down, 2)
        cut.lock(pts, w * (1 + jit(i, seed + 1, 0.08)), flat=flat, root=0.45, peak=peak, point=point, sides=sides)


def nape(cut, phis, th0, th1, off=0.05, tail=0.16, out=0.55, down=0.6, w=0.3, flat=0.3, seed=3.0, point=0.8, bulge=0.02, sides=6, peak=0.45):
    """Layered tufts at the back and the nape: from th0 down to th1 (numbers or keys), tips
    flicked out."""
    for i, phi in enumerate(phis):
        a = ring_at(th0, phi) if isinstance(th0, list) else th0
        b = ring_at(th1, phi) if isinstance(th1, list) else th1
        tl = ring_at(tail, phi) if isinstance(tail, list) else tail
        pts = over(phi, a, phi + jit(i, seed, 4), b + jit(i, seed + 2, 3), off, off * 0.8, bulge, 3)
        pts = flow(pts, tl * (1 + jit(i, seed + 4, 0.25)), out, down, 2)
        cut.lock(pts, w * (1 + jit(i, seed + 5, 0.1)), flat=flat, root=0.55, peak=peak, point=point, sides=sides)


def side_lock(cut, sx, y_end=-0.3, phi_off=52.0, th0=36.0, w=0.24, off=0.05, curl=0.06, out=0.0, flat=0.32, point=0.8, sides=6, fwd=0.0, peak=0.45):
    """A lock framing the face on side sx (+1 the right), down from the top of the head past the
    temple, in front of where an ear would be, to y_end."""
    phi = 270 + sx * phi_off
    th1 = th_at(phi, 0.2)
    pts = [scalp(phi - sx * 10, th0, off * 0.6), scalp(phi - sx * 4, lerp(th0, th1, 0.5), off + 0.04), scalp(phi, th1, off + 0.02)]
    p = pts[-1]
    nr = normal(surf(p))
    a = push(np.array([p[0] + sx * 0.02 + nr[0] * out, lerp(p[1], y_end, 0.5), p[2] - fwd * 0.5 + nr[2] * out]), off)
    b = push(np.array([p[0] + sx * 0.03 - sx * curl + nr[0] * out * 1.5, y_end, p[2] - fwd - curl * 0.5 + nr[2] * out * 1.5]), off * 0.7)
    cut.lock(pts + [a, b], w, flat=flat, root=0.55, peak=peak, point=point, sides=sides)


def spikes(cut, specs, off=0.04, flat=0.5, sides=6, point=1.0):
    """Spikes: each (phi, th, length, w, out, back, lean) from the scalp at (phi, th), up and out
    by `out`, swept back by `back` (toward +Z), leaning sideways by `lean`."""
    for (phi, th, length, w, out, back, lean) in specs:
        p0 = scalp(phi, max(0.0, th - 16), off * 0.5)
        p1 = scalp(phi, th, off + 0.05)
        nr = normal(surf(p1))
        d = _n(nr * out + np.array([lean, 1.0 - out, back]))
        p2 = p1 + d * length * 0.5
        p3 = p1 + _n(d + np.array([0.0, -0.12, back * 0.4])) * length
        cut.lock([p0, p1, push(p2, 0.03), push(p3, 0.03)], w, flat=flat, root=0.8, peak=0.25, point=point, sides=sides)


def falls(cut, phis, bottom, top_th=28.0, th1=92.0, off=0.07, w=0.44, flat=0.24, flare=0.08, wave=0.0, seed=4.0, point=0.55, peak=0.72, steps=5, z=0.66, jag=0.07):
    """Long hair down the back: a lock for each phi (the back half of the head), over the crown
    and down the back of the head, then straight down past the shoulders to `bottom`, its tips at
    a few lengths (jag)."""
    for i, phi in enumerate(phis):
        pts = over(phi, top_th, phi, th1, off, off, 0.03, 3)
        pts = hang(pts, bottom - jag * ((i * 7) % 3) / 2, flare=flare, steps=steps, z=z, wave=wave, phase=i * 0.9)
        cut.lock(pts, w * (1 + jit(i, seed, 0.08)), flat=flat, root=0.7, peak=peak, point=point, hmax=0.08)


def side_falls(cut, bottom, w=0.42, flat=0.24, phis=(8, 26), wave=0.0, point=0.55, seed=7.0):
    """Long hair from the sides of the head, drawn back behind the shoulders as it falls."""
    for sx in (-1, 1):
        for k, po in enumerate(phis):
            phi = po if sx > 0 else 180 - po
            p = [scalp(phi, 30, 0.06), scalp(phi, 70, 0.075), scalp(phi, 96, 0.07)]
            q = p[-1]
            mid = np.array([sx * 0.66, -0.62, 0.42 + 0.08 * k])
            low = np.array([sx * (0.62 - 0.06 * k), lerp(-0.62, bottom, 0.55), 0.68])
            end = np.array([sx * (0.56 - 0.08 * k), bottom + 0.1 + 0.08 * k, 0.68])
            pts = p + [push(mid, 0.05), push(low, 0.05), push(end, 0.05)]
            if wave:
                pts = [pp + np.array([sx * wave * math.sin(j * 1.7 + k), 0, 0]) * (j > 3) for j, pp in enumerate(pts)]
            cut.lock(pts, w, flat=flat, root=0.7, peak=0.7, point=point, hmax=0.08)


def tail(cut, root, ctrl, w=0.3, strands=4, spread=0.09, flat=0.75, seed=5.0, sides=6, point=0.9, n=None, peak=0.22, wave=0.0):
    """A tail of hair (a ponytail, a twin tail): `strands` locks from the tie at `root` along the
    control points, fanned out across it by `spread` (each its own lock, so it reads as strands)."""
    ctrl = [np.asarray(c, float) for c in ctrl]
    for s in range(strands):
        f = (s - (strands - 1) / 2) / max(1, strands - 1)
        pts = [np.asarray(root, float)]
        for j, c in enumerate(ctrl):
            a = (j + 1) / len(ctrl)
            d = _n(c - pts[-1])
            side = _n(np.cross(d, [0.0, 0.0, 1.0] if abs(d[2]) < 0.9 else [1.0, 0.0, 0.0]))
            back = _n(np.cross(side, d))
            q = c + side * f * spread * (0.6 + a) + back * jit(s, seed + j, spread * 0.4) * a
            q = q + side * wave * math.sin(a * 5 + s) * a
            pts.append(push(q, 0.03))
        cut.lock(pts, w * (1.05 - 0.25 * abs(f)), flat=flat, root=0.8, peak=peak, point=point, sides=sides, n=n)


def bun(cut, c, r, turns=5, w=0.16, seed=6.0, up=(0.0, 1.0, 0.0)):
    """A bun: locks wound round a ball of hair at c (radius r), each from its base round it and
    tucked in at the top."""
    c = np.asarray(c, float)
    up = _n(up)
    side = _n(np.cross(up, [0.0, 0.0, 1.0] if abs(up[2]) < 0.9 else [1.0, 0.0, 0.0]))
    fwd = np.cross(side, up)
    for k in range(turns):
        a0 = 2 * math.pi * k / turns + jit(k, seed, 0.2)
        pts = []
        for j in range(7):
            t = j / 6
            a = a0 + t * 2.4
            lat = lerp(-0.55, 0.85, t)
            rr = r * (1.0 - 0.15 * t) * math.cos(lat)
            pts.append(c + side * math.cos(a) * rr + fwd * math.sin(a) * rr + up * r * math.sin(lat) * 0.95)
        cut.lock(pts, w, flat=0.55, root=0.9, peak=0.3, point=0.9, sides=6, out_of=c)


# ── the 24 cuts ──────────────────────────────────────────────────────────────────────────
STYLES = {}


def style(name):
    def reg(fn):
        STYLES["hair_" + name] = fn
        return fn
    return reg


def around(a, b, n, skip=None):
    """n angles from a to b (degrees), leaving out those within `skip` = (lo, hi)."""
    out = [lerp(a, b, i / max(1, n - 1)) % 360 for i in range(n)]
    if skip:
        lo, hi = skip
        out = [p for p in out if not (lo <= p <= hi)]
    return out


@style("wolf")
def _wolf():
    # shaggy volume on top, a choppy parted fringe, locks down the cheeks, a mullet of flicked
    # layers at the nape
    c = Cut()
    c.cap(LINES["std"], top=0.06, edge=0.025)
    crown(c, around(-40, 220, 10), [(0, 90), (90, 98), (180, 90), (270, 70)], off=0.08,
          tail=[(0, 0.16), (90, 0.2), (180, 0.16), (270, 0.05)], out=0.6, down=0.3, w=0.44)
    fringe(c, [-0.3, -0.12, 0.08, 0.26], tip_y=0.27, mid_y=0.15, sweep=0.06, w=0.3)
    for sx in (-1, 1):
        side_lock(c, sx, y_end=-0.34, w=0.24, curl=0.05)
    nape(c, around(40, 140, 5), 74, 106, tail=0.3, out=0.55, down=0.75, w=0.34)
    nape(c, around(30, 150, 3), 90, 112, off=0.04, tail=0.26, out=0.35, down=0.9, w=0.34, seed=8)
    return c

@style("undercut")
def _undercut():
    # the sides and back clipped close (fine grooves); a long top combed back and over to one side,
    # its ends flicked out over the clipped sides, and locks swept down over the brow
    c = Cut()
    c.cap(LINES["fade"], top=0.02, edge=0.014, nu=48, ridges=16, ridge=0.009)
    c.cap(LINES["top"], top=0.09, edge=0.06, rows=4)
    for i, x in enumerate([-0.42, -0.28, -0.14, 0.0, 0.14, 0.28, 0.4]):
        ps0 = comb_at(x, "top")
        pts = comb(x, x + 0.2, [ps0 + 2, ps0 - 8, 32, 6, -24, -50], [0.03, 0.15, 0.19, 0.16, 0.12, 0.09])
        pts = flow(pts, 0.18, out=0.8, down=0.35, steps=2)
        c.lock(pts, 0.32, flat=0.4, root=0.6, peak=0.35, point=0.9)
    for i, (x0, x1) in enumerate([(-0.2, 0.26), (-0.02, 0.4), (0.14, 0.52)]):
        p0, p1 = phi_at(x0), phi_at(x1)
        pm = alerp(p0, p1, 0.5)
        pts = [scalp(p0, 26, 0.12), scalp(p0, 48, 0.19), scalp(pm, th_at(pm, 0.4), 0.12), scalp(p1, th_at(p1, 0.3 - 0.02 * i), 0.06)]
        c.lock(pts, 0.28, flat=0.42, root=0.6, peak=0.4, point=0.85)
    for i, phi in enumerate(around(-30, 210, 7)):
        th = ring_at(LINES["top"], phi)
        pts = over(phi, 26, phi + 6, th + 6, 0.15, 0.08, 0.02, 3)
        pts = flow(pts, 0.14, out=0.8, down=0.3, steps=2)
        c.lock(pts, 0.32, flat=0.4, root=0.5, peak=0.4, point=0.9)
    return c


@style("pompadour")
def _pompadour():
    # a tall quiff swept up off the forehead and back over the top; the sides combed back flat
    c = Cut()
    c.cap(LINES["high"], top=0.07, edge=0.022)
    for i, x in enumerate([-0.36, -0.22, -0.08, 0.06, 0.2, 0.34]):
        ps0 = comb_at(x, "high")
        rise = 0.32 - 0.6 * x * x
        pts = comb(x, x * 1.2, [ps0 + 1, ps0 - 9, 40, 16, -14, -42], [0.015, 0.12 + rise * 0.3, rise, rise * 0.8, 0.12, 0.07])
        pts = flow(pts, 0.12, out=0.5, down=0.5, steps=2)
        c.lock(pts, 0.3, flat=0.42, root=0.7, peak=0.4, point=0.85)
    for sx in (-1, 1):
        for k, th in enumerate((72, 90)):
            pts = over(270 + sx * 64, th - 4, 90 - sx * 40, th - 16, 0.03, 0.05, 0.015, 5)
            pts = flow(pts, 0.12, out=0.4, down=0.3, steps=2)
            c.lock(pts, 0.32, flat=0.3, root=0.5, peak=0.35, hmax=0.06)
    nape(c, around(40, 140, 5), 44, 100, off=0.05, tail=0.12, out=0.4, down=0.8, w=0.34)
    return c


@style("curtain")
def _curtain():
    # a middle part; two curtains swept down and away from it, framing the face; medium length
    c = Cut()
    c.cap(LINES["std"], top=0.05, edge=0.024)
    for sx in (-1, 1):
        for k, (x0, x1, y1) in enumerate([(0.03, 0.3, 0.22), (0.12, 0.42, 0.12), (0.22, 0.52, 0.0)]):
            p0, p1 = phi_at(sx * x0), phi_at(sx * x1)
            pts = [scalp(p0, 10, 0.05), scalp(p0, 40, 0.1), scalp(alerp(p0, p1, 0.4), th_at(p0, 0.42), 0.09),
                   scalp(alerp(p0, p1, 0.75), th_at(alerp(p0, p1, 0.75), (0.32 + y1) / 2), 0.06), scalp(p1, th_at(p1, y1 + 0.04), 0.05)]
            if k == 2:
                pts = flow(pts, 0.25, out=0.15, down=1.0, steps=2)
            c.lock(pts, 0.27, flat=0.45, root=0.55, peak=0.4)
    crown(c, around(-20, 200, 9), [(0, 96), (90, 104), (180, 96)], off=0.06, tail=[(0, 0.22), (90, 0.3), (180, 0.22)], out=0.25, down=0.8, w=0.3)
    for sx in (-1, 1):
        side_lock(c, sx, y_end=-0.42, w=0.18, phi_off=58, curl=0.04)
    nape(c, around(40, 140, 5), 80, 110, off=0.045, tail=0.22, out=0.3, down=0.9, w=0.24)
    return c


@style("long_straight")
def _long_straight():
    # a straight fringe of points, locks down the cheeks, and a long straight fall to mid-back
    c = Cut()
    c.cap(LINES["std"], top=0.05, edge=0.024)
    crown(c, around(-40, 220, 8), [(0, 90), (90, 96), (180, 90)], off=0.07, tail=0.0, w=0.44)
    falls(c, around(30, 150, 6), -1.5)
    side_falls(c, -1.35)
    fringe(c, [-0.32, -0.16, 0.0, 0.16, 0.32], tip_y=0.27, w=0.26, lift=0.04, seed=4)
    for sx in (-1, 1):
        side_lock(c, sx, y_end=-0.52, w=0.26, phi_off=56, curl=0.0)
    return c

@style("long_wavy")
def _long_wavy():
    # a side-swept fringe and a full fall in loose waves past the shoulders
    c = Cut()
    c.cap(LINES["std"], top=0.06, edge=0.024)
    fringe(c, [-0.36, -0.18, 0.0, 0.18], tip_y=0.27, w=0.28, sweep=-0.16, lift=0.05, seed=6)
    crown(c, around(-40, 220, 8), [(0, 90), (90, 96), (180, 90)], off=0.08, tail=0.0, w=0.44)
    falls(c, around(30, 150, 6), -1.4, wave=0.1, flare=0.2, w=0.46, seed=8)
    side_falls(c, -1.3, wave=0.08)
    for sx in (-1, 1):
        side_lock(c, sx, y_end=-0.5, w=0.26, phi_off=56, curl=0.06, out=0.04)
    return c


@style("bob")
def _bob():
    # chin length, angled sharp: longer at the front corners, turned in under the jaw; a straight
    # fringe
    c = Cut()
    c.cap(LINES["std"], top=0.07, edge=0.025)
    for i, phi in enumerate(around(-34, 214, 11)):
        p = phi % 360
        front = -math.sin(math.radians(p))  # (1 at the face, -1 at the back)
        y_end = lerp(-0.2, -0.46, (front + 1) / 2)
        pts = over(p, 22, p, 86, 0.09, 0.1, 0.06, 3)
        p1 = pts[-1]
        nr = _n([p1[0], 0, p1[2]])
        mid = push(np.array([p1[0] + nr[0] * 0.07, lerp(p1[1], y_end, 0.6), p1[2] + nr[2] * 0.07]), 0.09)
        end = push(np.array([p1[0] - nr[0] * 0.04, y_end, p1[2] - nr[2] * 0.04]), 0.05)
        c.lock(pts + [mid, end], 0.44 if front < 0.4 else 0.32, flat=0.28, root=0.5, peak=0.6, point=0.7)
    fringe(c, [-0.3, -0.15, 0.0, 0.15, 0.3], tip_y=0.275, w=0.26, lift=0.03, curl=0.6, seed=7, point=0.7)
    return c


@style("pixie")
def _pixie():
    # short and textured, close at the nape; a long side-swept fringe of points
    c = Cut()
    c.cap(LINES["std"], top=0.045, edge=0.02)
    crown(c, around(-30, 210, 10), [(0, 88), (90, 96), (180, 88)], off=0.055, tail=0.08, out=0.5, down=0.5, w=0.24, k=4)
    for i, (x0, x1) in enumerate([(-0.3, 0.1), (-0.16, 0.26), (-0.02, 0.4), (0.12, 0.52)]):
        p0, p1 = phi_at(x0), phi_at(x1)
        pts = [scalp(p0, 20, 0.05), scalp(p0, 45, 0.1), scalp(alerp(p0, p1, 0.5), th_at(alerp(p0, p1, 0.5), 0.4), 0.08), scalp(p1, th_at(p1, 0.28 if x1 < 0.4 else 0.18), 0.05)]
        c.lock(pts, 0.2, flat=0.45, root=0.6, peak=0.4)
    for sx in (-1, 1):
        side_lock(c, sx, y_end=-0.12, w=0.13, phi_off=58, curl=0.02)
    nape(c, around(50, 130, 4), 92, 110, off=0.035, tail=0.07, out=0.2, down=0.9, w=0.18)
    return c


@style("spiky")
def _spiky():
    # big spikes up and back off the crown, a spiky fringe, spikes out at the sides
    c = Cut()
    c.cap(LINES["std"], top=0.07, edge=0.025)
    sp = [
        (270, 26, 0.58, 0.44, 0.25, -0.15, 0.0), (225, 30, 0.55, 0.42, 0.55, 0.05, -0.25), (315, 30, 0.55, 0.42, 0.55, 0.05, 0.25),
        (90, 8, 0.62, 0.46, 0.2, 0.55, 0.0), (180, 38, 0.5, 0.4, 0.75, 0.25, -0.3), (0, 38, 0.5, 0.4, 0.75, 0.25, 0.3),
        (135, 42, 0.52, 0.42, 0.7, 0.7, -0.25), (45, 42, 0.52, 0.42, 0.7, 0.7, 0.25), (90, 58, 0.42, 0.42, 0.45, 0.9, 0.0),
    ]
    spikes(c, sp)
    crown(c, around(-20, 200, 6), [(0, 88), (90, 96), (180, 88)], off=0.06, tail=0.16, out=0.8, down=0.3, w=0.44, point=1.0)
    fringe(c, [-0.3, -0.1, 0.1, 0.3], tip_y=0.27, mid_y=0.17, w=0.28, sweep=0.06, lift=0.07, point=1.0, seed=9)
    for sx in (-1, 1):
        side_lock(c, sx, y_end=-0.22, w=0.22, phi_off=55, curl=-0.05, out=0.05, point=1.0)
    nape(c, around(45, 135, 4), 78, 104, tail=0.2, out=0.8, down=0.5, w=0.32, point=1.0)
    return c

@style("messy")
def _messy():
    # short, tousled: locks every which way, a messy fringe
    c = Cut()
    c.cap(LINES["std"], top=0.06, edge=0.024)
    crown(c, around(-35, 215, 10), [(0, 86), (90, 96), (180, 86)], off=0.07,
          tail=[(0, 0.14), (90, 0.16), (180, 0.14)], out=0.9, down=0.1, w=0.26, lengths=[1.0, 0.6, 1.3, 0.8], sweep=6)
    spikes(c, [(110, 25, 0.3, 0.22, 0.6, 0.6, 0.2), (220, 22, 0.28, 0.22, 0.6, 0.2, -0.4), (330, 20, 0.26, 0.2, 0.6, 0.3, 0.5), (60, 30, 0.28, 0.2, 0.7, 0.5, 0.4)])
    fringe(c, [-0.34, -0.17, 0.0, 0.17, 0.34], tip_y=0.275, mid_y=0.2, w=0.2, sweep=-0.08, lift=0.06, seed=11)
    for sx in (-1, 1):
        side_lock(c, sx, y_end=-0.18, w=0.15, phi_off=55, curl=-0.05, out=0.04)
    nape(c, around(40, 140, 5), 80, 106, tail=0.14, out=0.8, down=0.4, w=0.2)
    return c


@style("buzz")
def _buzz():
    # clipped close all over: a cap with grooves from the crown, a crisp hairline with a row of
    # short points at the front
    c = Cut()
    c.cap(LINES["std"], top=0.04, edge=0.022, nu=72, rows=10, ridges=24, ridge=0.017)
    for i, x in enumerate([-0.36, -0.24, -0.12, 0.0, 0.12, 0.24, 0.36]):
        phi = phi_at(x)
        th = ring_at(LINES["std"], phi)
        pts = [scalp(phi, th - 14, 0.03), scalp(phi, th - 6, 0.038), scalp(phi, th + 1.5, 0.026)]
        c.lock(pts, 0.15, flat=0.25, root=0.8, peak=0.3, point=0.9, hmax=0.022)
    return c


@style("mohawk")
def _mohawk():
    # the sides clipped close (fine grooves); a strip of hair along the middle, and on it a crest of
    # tall points in two rows from the forehead over the top to the nape, swept back
    c = Cut()
    c.cap(LINES["fade"], top=0.02, edge=0.014, nu=48, ridges=16, ridge=0.009)
    for x in (-0.09, 0.09):
        ps0 = comb_at(x, "fade")
        pts = comb(x, x, [ps0, ps0 - 20, 20, -20, -60, -95], [0.0, 0.06, 0.07, 0.07, 0.06, 0.03])
        c.lock(pts, 0.3, flat=0.35, root=0.5, peak=0.3, point=0.7, hmax=0.06)
    rows = [(-1, [56, 30, 4, -22, -48, -74], [0.3, 0.46, 0.54, 0.5, 0.4, 0.28]),
            (1, [43, 17, -9, -35, -61], [0.4, 0.52, 0.54, 0.46, 0.34])]
    for side, psis, lens in rows:
        x = side * 0.08
        for psi, length in zip(psis, lens):
            back = lerp(-0.1, 1.0, (56 - psi) / 130)
            p0 = comb(x, x, [psi + 6], [-0.005])[0]
            p1 = comb(x, x, [psi], [0.07])[0]
            nr = normal(surf(p1))
            d = _n(nr + np.array([side * 0.3, 0.25, back * 0.6]))
            p2 = p1 + d * length * 0.55
            p3 = p1 + _n(d + np.array([0.0, -0.1, 0.4])) * length
            c.lock([p0, p1, p2, p3], 0.36, flat=0.5, root=0.9, peak=0.25, point=1.0, hmax=0.16, out_of=np.array([side * 10.0, p1[1], p1[2]]))
    return c


@style("ponytail_high")
def _ponytail_high():
    # combed up and back to a tie high on the back of the crown; a long tail; locks by the face
    c = Cut()
    c.cap(LINES["high"], top=0.05, edge=0.022)
    tie = scalp(90, 38, 0.1)
    for i, phi in enumerate(around(-60, 240, 14)):
        p = phi % 360
        if 70 < p < 110:
            continue
        th = ring_at(LINES["high"], p) - 4
        pts = [scalp(p, th, 0.03), scalp(alerp(p, 90, 0.2), lerp(th, 38, 0.35), 0.07), scalp(alerp(p, 90, 0.6), lerp(th, 38, 0.75), 0.07), tie]
        c.lock(pts, 0.28, flat=0.4, root=0.8, peak=0.4, point=0.6)
    c.add(torus(tie, _n(tie - np.array([0, 0.0, 0.0])), 0.11, 0.04))
    tail(c, tie, [tie + np.array([0, 0.12, 0.2]), tie + np.array([0, -0.15, 0.38]), np.array([0, -0.7, 0.86]), np.array([0, -1.0, 0.8])], w=0.36, strands=5, spread=0.14, peak=0.3)
    fringe(c, [-0.22, 0.0, 0.22], tip_y=0.28, w=0.25, sweep=0.04, lift=0.04, seed=13)
    for sx in (-1, 1):
        side_lock(c, sx, y_end=-0.35, w=0.2, phi_off=54, curl=0.02)
    return c


@style("ponytail_low")
def _ponytail_low():
    # a side-swept fringe, the rest gathered to a tie at the nape and a long tail down the back
    c = Cut()
    c.cap(LINES["std"], top=0.05, edge=0.022)
    tie = scalp(90, 104, 0.12)
    for i, phi in enumerate(around(-40, 220, 12)):
        p = phi % 360
        th = ring_at(LINES["std"], p)
        pts = [scalp(alerp(p, 90, 0.0), 15, 0.05), scalp(p, 45, 0.08), scalp(alerp(p, 90, 0.4), lerp(45, 104, 0.6), 0.08), tie]
        c.lock(pts, 0.3, flat=0.4, root=0.7, peak=0.35, point=0.6)
    c.add(torus(tie, np.array([0.0, -0.3, 1.0]), 0.1, 0.04))
    tail(c, tie, [tie + np.array([0, -0.15, 0.1]), np.array([0, -0.7, 0.8]), np.array([0, -1.3, 0.74])], w=0.34, strands=4, spread=0.1, peak=0.3)
    fringe(c, [-0.34, -0.17, 0.0, 0.17, 0.32], tip_y=0.27, w=0.2, sweep=0.14, lift=0.05, seed=15)
    for sx in (-1, 1):
        side_lock(c, sx, y_end=-0.4, w=0.15, phi_off=54)
    return c


@style("twin_buns")
def _twin_buns():
    # two buns high on the head, a soft fringe, short locks by the face
    c = Cut()
    c.cap(LINES["high"], top=0.05, edge=0.022)
    centres = []
    for sx in (-1, 1):
        phi = 90 - sx * 62
        b = scalp(phi, 34, 0.2)
        centres.append(b)
        for i, p in enumerate(around(phi - 66, phi + 66, 4)):
            th = 70 if (sx > 0 and (p % 360) > 300) or (sx < 0 and 200 < (p % 360) < 240) else 80
            pts = [scalp(p, th, 0.03), scalp(alerp(p, phi, 0.4), lerp(th, 34, 0.5), 0.07), b]
            c.lock(pts, 0.28, flat=0.42, root=0.8, peak=0.35, point=0.6)
        bun(c, b, 0.21, turns=5, w=0.2, seed=17 + sx, up=_n(b * np.array([1.0, 1.4, 1.0])))
    crown(c, around(60, 120, 3), 100, off=0.05, tail=0.1, out=0.3, down=0.7, w=0.3)
    fringe(c, [-0.3, -0.1, 0.1, 0.3], tip_y=0.275, w=0.24, lift=0.04, seed=19)
    for sx in (-1, 1):
        side_lock(c, sx, y_end=-0.3, w=0.14, phi_off=55, curl=0.06)
    return c


@style("braid")
def _braid():
    # pulled back to one long braid down the back; a parted fringe
    c = Cut()
    c.cap(LINES["high"], top=0.05, edge=0.022)
    top = scalp(90, 104, 0.1)
    for i, phi in enumerate(around(-50, 230, 11)):
        p = phi % 360
        th = ring_at(LINES["high"], p)
        pts = [scalp(p, 12, 0.05), scalp(p, 50, 0.08), scalp(alerp(p, 90, 0.45), lerp(50, 104, 0.6), 0.08), top]
        c.lock(pts, 0.28, flat=0.4, root=0.7, peak=0.35, point=0.6)
    # (the braid: plaits crossing left and right, each a short fat lock, getting smaller)
    y, z = -0.42, 0.72
    for k in range(8):
        s = 1 - k * 0.06
        sx = 1 if k % 2 == 0 else -1
        a = np.array([sx * 0.09 * s, y + 0.07, z])
        b = np.array([-sx * 0.07 * s, y - 0.17, z + 0.03])
        mid = (a + b) / 2 + np.array([0, 0, 0.05])
        c.lock([a, mid, b], 0.24 * s, flat=0.75, root=0.7, peak=0.45, point=0.55, n=6, out_of=np.array([0.0, y, 0.0]))
        y -= 0.15 * s
    c.add(torus(np.array([0, y + 0.02, z]), np.array([0, 1.0, 0]), 0.06, 0.03))
    tail(c, np.array([0, y, z]), [np.array([0, y - 0.12, z + 0.02]), np.array([0, y - 0.26, z + 0.03])], w=0.17, strands=3, spread=0.06, flat=0.7)
    fringe(c, [-0.3, -0.12, 0.12, 0.3], tip_y=0.275, w=0.2, sweep=0.03, lift=0.04, seed=21)
    for sx in (-1, 1):
        side_lock(c, sx, y_end=-0.34, w=0.14, phi_off=55, curl=0.02)
    return c


@style("hime")
def _hime():
    # a blunt fringe cut straight across, blunt cheek locks to the jaw, and a long straight fall
    c = Cut()
    c.cap(LINES["std"], top=0.05, edge=0.024)
    fringe(c, [-0.36, -0.22, -0.08, 0.08, 0.22, 0.36], tip_y=0.285, w=0.22, lift=0.02, curl=0.4, seed=23, point=0.35, flat=0.45)
    for sx in (-1, 1):
        for k, po in enumerate((50, 62)):
            side_lock(c, sx, y_end=-0.4 - 0.02 * k, w=0.24, phi_off=po, curl=0.0, point=0.3, flat=0.45)
    crown(c, around(-40, 220, 7), [(0, 90), (90, 96), (180, 90)], off=0.07, tail=0.0, w=0.46)
    falls(c, around(30, 150, 5), -1.55, jag=0.0, point=0.35, flare=0.04, w=0.5)
    side_falls(c, -1.45, point=0.35)
    return c


@style("afro")
def _afro():
    # a full round afro: a cloud of curls round the head, the face left clear (a solid of curls
    # skinned by kit.py), and a hairline of small curls
    import sdf
    c = Cut()
    c.cap(LINES["std"], top=0.06, edge=0.03)
    balls = []
    for j in range(7):
        th = 8 + j * 17
        n = max(1, int(round(16 * math.sin(math.radians(th)) + 1)))
        for i in range(n):
            phi = 360.0 * (i + 0.5 * (j % 2)) / n
            p = phi % 360
            # (not over the face: its window is from the brow down)
            if 225 < p < 315 and th > 62:
                continue
            if th > 112:
                continue
            d = dirn(phi, th)
            rad = np.array([0.86, 0.8, 0.84]) * (1.0 + 0.04 * jit(i + j * 31, 29))
            cen = d * rad + np.array([0, 0.16, 0.06])
            r = 0.19 + 0.03 * jit(i * 3 + j, 31)
            balls.append(sdf.Sphere(cen, r))
    body = sdf.Ellipsoid((0, 0.16, 0.06), (0.8, 0.74, 0.78))
    face = sdf.Ellipsoid((0, -0.2, -0.7), (0.48, 0.62, 0.42))
    s = sdf.Union([body] + balls, k=0.05)
    s = sdf.Carve(s, face, k=0.08)
    s = sdf.Intersect(s, sdf.HalfSpace((0, -0.42, 0), (0, -1, 0)), k=0.08)
    c.solids.append((s, 96, 2600))
    return c


@style("locs")
def _locs():
    # locs from the crown to the shoulders, round like ropes; over the face they're drawn back
    c = Cut()
    c.cap(LINES["std"], top=0.06, edge=0.028)
    for i, phi in enumerate(around(-45, 225, 15)):
        p = phi % 360
        th = ring_at(LINES["std"], p)
        # (behind, down the back past the shoulders; at the sides and in front, to the jaw)
        back = math.sin(math.radians(p)) > 0.45
        bottom = -0.85 - 0.07 * ((i * 7) % 3) if back else -0.48 - 0.03 * ((i * 7) % 3)
        pts = over(alerp(p, 90, 0.1), 10, p, th - 6, 0.08, 0.08, 0.04, 3)
        pts = hang(pts, bottom, flare=0.1, steps=4, z=0.66 if back else None, off=0.05)
        c.lock(pts, 0.15, flat=1.0, root=1.0, peak=0.1, point=0.25, sides=6, bulge=lambda t, i=i: 1.0 + 0.12 * math.sin(t * 22 + i))
    for k, x in enumerate((-0.24, 0.0, 0.24)):
        ps0 = comb_at(x, "std")
        pts = comb(x, x * 1.4, [ps0, ps0 - 14, 20, -20, -55], [0.02, 0.1, 0.12, 0.11, 0.1])
        pts = hang(pts, -0.9, flare=0.05, steps=3, z=0.66, off=0.06)
        c.lock(pts, 0.15, flat=1.0, root=1.0, peak=0.1, point=0.25, bulge=lambda t, k=k: 1.0 + 0.12 * math.sin(t * 20 + k))
    return c


@style("topknot")
def _topknot():
    # the sides clipped close (fine grooves); the top and the crown drawn up and back, flat to the
    # head, into a knot of hair high on the back of the crown, tied
    c = Cut()
    c.cap(LINES["fade"], top=0.02, edge=0.014, nu=48, ridges=16, ridge=0.009)
    knot = scalp(90, 34, 0.08)
    line = [(0, 64), (40, 74), (90, 82), (140, 74), (180, 64), (230, 60), (270, 62), (310, 60)]
    c.cap(line, top=0.04, edge=0.02, rows=5, tuck=3.0)
    for i, phi in enumerate(around(0, 330, 12)):
        th = ring_at(line, phi) + (3 if i % 2 else -2)
        a = scalp(phi, th - 6, 0.03)
        mid = push((a + knot) / 2, 0.05)
        pts = [scalp(phi, th + 2, 0.0), a, mid, knot]
        c.lock(pts, 0.3, flat=0.3, root=0.55, peak=0.35, point=0.6, hmax=0.04)
    up = _n(np.array([0.0, 1.0, 0.75]))
    c.add(torus(knot + up * 0.03, up, 0.12, 0.035))
    bun(c, knot + up * 0.2, 0.2, turns=5, w=0.2, seed=33, up=up)
    return c


@style("slick")
def _slick():
    # combed straight back flat from a high hairline, the ends turned down at the nape
    c = Cut()
    c.cap(LINES["high"], top=0.045, edge=0.02)
    for i, x in enumerate([-0.42, -0.28, -0.14, 0.0, 0.14, 0.28, 0.42]):
        ps0 = comb_at(x, "high")
        pts = comb(x, x * 1.15, [ps0 + 1, ps0 - 10, 30, 0, -36, -70], [0.012, 0.055, 0.075, 0.07, 0.06, 0.05])
        pts = flow(pts, 0.16, out=0.3, down=1.0, steps=2)
        c.lock(pts, 0.3, flat=0.32, root=0.6, peak=0.4, point=0.85)
    for sx in (-1, 1):
        for th in (80, 94):
            pts = over(270 + sx * 70, th - 10, 90 - sx * 30, th + 8, 0.03, 0.045, 0.015, 5)
            pts = flow(pts, 0.1, out=0.3, down=0.7, steps=2)
            c.lock(pts, 0.26, flat=0.34, root=0.6, peak=0.35)
    nape(c, around(50, 130, 4), 78, 104, off=0.04, tail=0.1, out=0.3, down=0.9, w=0.3)
    return c


@style("twintails")
def _twintails():
    # a full fringe and two long tails from high ties at the back of the sides (clear of where a pin
    # or a headset's band sits), out past the head and down behind the shoulders
    c = Cut()
    c.cap(LINES["std"], top=0.05, edge=0.024)
    fringe(c, [-0.32, -0.16, 0.0, 0.16, 0.32], tip_y=0.275, w=0.24, lift=0.04, seed=37)
    crown(c, around(-30, 210, 9), [(0, 90), (90, 102), (180, 90)], off=0.06, tail=[(0, 0.06), (90, 0.12), (180, 0.06)], out=0.4, down=0.6, w=0.4)
    for sx in (-1, 1):
        side_lock(c, sx, y_end=-0.3, w=0.2, phi_off=56, curl=0.04)
        tie = scalp(90 - sx * 48, 56, 0.1)
        out = _n([tie[0], 0.0, tie[2]])
        c.add(torus(tie, out, 0.09, 0.035))
        tail(c, tie, [tie + out * 0.18 + np.array([0, 0.04, 0.06]), tie + out * 0.34 + np.array([sx * 0.1, -0.38, 0.1]),
                      np.array([sx * 0.84, -0.85, 0.74]), np.array([sx * 0.8, -1.3, 0.72])], w=0.34, strands=3, spread=0.12)
    return c


@style("side_swept")
def _side_swept():
    # a long fringe swept across the forehead to one side, a long lock down that cheek
    c = Cut()
    c.cap(LINES["std"], top=0.055, edge=0.024)
    for i, (x0, x1, y1) in enumerate([(-0.4, -0.02, 0.33), (-0.28, 0.16, 0.3), (-0.14, 0.32, 0.27), (0.0, 0.46, 0.22), (0.14, 0.56, 0.05)]):
        p0, p1 = phi_at(x0), phi_at(x1)
        pts = [scalp(p0, 18, 0.05), scalp(p0, 48, 0.11), scalp(alerp(p0, p1, 0.45), th_at(alerp(p0, p1, 0.45), 0.42), 0.09),
               scalp(alerp(p0, p1, 0.8), th_at(alerp(p0, p1, 0.8), (0.4 + y1) / 2), 0.065), scalp(p1, th_at(p1, y1), 0.05)]
        if i == 4:
            pts = flow(pts, 0.3, out=0.05, down=1.0, steps=2)
        c.lock(pts, 0.22, flat=0.45, root=0.55, peak=0.4)
    crown(c, around(-30, 200, 10), [(0, 92), (90, 102), (180, 92)], off=0.06, tail=[(0, 0.12), (90, 0.16), (180, 0.12)], out=0.5, down=0.6, w=0.28)
    side_lock(c, -1, y_end=-0.22, w=0.15, phi_off=56, curl=0.03)
    nape(c, around(45, 135, 5), 80, 108, off=0.045, tail=0.14, out=0.5, down=0.8, w=0.22)
    return c


@style("shaggy")
def _shaggy():
    # layer on layer of choppy locks to the neck, a choppy fringe, flicks everywhere
    c = Cut()
    c.cap(LINES["low"], top=0.06, edge=0.026)
    crown(c, around(-35, 215, 8), [(0, 84), (90, 92), (180, 84), (270, 70)], off=0.075,
          tail=[(0, 0.14), (90, 0.18), (180, 0.14)], out=0.75, down=0.35, w=0.4, lengths=[1.0, 0.7, 1.2])
    crown(c, around(-20, 200, 7), [(0, 100), (90, 108), (180, 100)], off=0.055,
          tail=[(0, 0.24), (90, 0.3), (180, 0.24)], out=0.45, down=0.7, w=0.36, seed=41, lengths=[1.0, 1.25, 0.8])
    fringe(c, [-0.34, -0.17, 0.0, 0.17, 0.34], tip_y=0.27, mid_y=0.18, w=0.24, sweep=0.04, lift=0.05, seed=43)
    for sx in (-1, 1):
        side_lock(c, sx, y_end=-0.42, w=0.17, phi_off=55, curl=0.06, out=0.03)
    nape(c, around(30, 150, 4), 92, 114, off=0.04, tail=0.32, out=0.45, down=0.85, w=0.34)
    return c


def torus(c, axis, R_, r, seg=14, ring=6):
    """A band (a hair tie) round `axis` at c."""
    c = np.asarray(c, float)
    ax = _n(axis)
    u = _n(np.cross(ax, [0.0, 1.0, 0.0] if abs(ax[1]) < 0.9 else [1.0, 0.0, 0.0]))
    v = np.cross(ax, u)
    verts, faces = [], []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        d = u * math.cos(a) + v * math.sin(a)
        for j in range(ring):
            b = 2 * math.pi * j / ring
            verts.append((c + d * (R_ + r * math.cos(b)) + ax * r * math.sin(b)).tolist())
    for i in range(seg):
        for j in range(ring):
            a = i * ring + j
            b = ((i + 1) % seg) * ring + j
            cc = ((i + 1) % seg) * ring + (j + 1) % ring
            d = i * ring + (j + 1) % ring
            faces.append([a, b, cc, d])
    return verts, faces


def build(role):
    """The cut's Cut (its locks as faces, and any solids for kit.py to skin)."""
    return STYLES[role]()
