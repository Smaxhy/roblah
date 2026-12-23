"""
THE SHARED PATTERNS: the garment parts every outfit is cut from (sleeves, jackets, collars, hoods,
belts, buckles, trousers, boots, coat tails, pauldrons, pouches). Each gives Meshes in its limb's
space (see geo.py); a piece paints them with its own colour slots and lays its own details on.
"""
from geo import *

# how far each layer stands off the limb (the limb's half sizes are .5 arms and legs, 1 x .5 torso)
SKIN, SHIRT, COAT, OVER = 0.0, 0.035, 0.075, 0.12


def limb_rows(kind, off, rows=((1.0,), (-1.0,)), r=0.11):
    hx, hz = {"arm": (0.5, 0.5), "leg": (0.5, 0.5), "torso": (1.0, 0.5)}[kind]
    out = []
    for a in rows:
        y, dw, dd = a[0], a[1] if len(a) > 1 else 0.0, a[2] if len(a) > 2 else (a[1] if len(a) > 1 else 0.0)
        out.append((y, hx + off + dw, hz + off + dd, r + off * 0.5))
    return Limb(out)


# ── arms ──────────────────────────────────────────────────────────────────────
def sleeve(y0=-0.7, off=0.05, rows=(), r=0.11, b=0.05, hem=0.05, top=1.03):
    """A sleeve from the shoulder down to y0. rows: (y, extra) it swells or pinches to between."""
    hw = 0.5 + off
    R = [Row(top, hw - b, hw - b, r - 0.02), Row(top - b, hw, hw, r, kind="e")]
    for a in rows:
        R.append(Row(a[0], hw + a[1], hw + (a[2] if len(a) > 2 else a[1]), r, kind=a[3] if len(a) > 3 else "f"))
    end = rows[-1][1] if rows and len(rows[-1]) < 5 else 0.0
    R += [Row(y0 + 0.025, hw + end, hw + end, r), Row(y0, hw + end - 0.025, hw + end - 0.025, r, kind="e")]
    return loft(R, bottom=False, hem=(hem, 0.18))


def cuff(y1, y0, off=0.09, flare=0.0, r=0.12, b=0.022, hem=0.045):
    """A turned-back cuff or bracer: an open band round the arm (closed over at the top)"""
    w1, w0 = 0.5 + off, 0.5 + off + flare
    return loft([Row(y1, w1 - b - 0.03, w1 - b - 0.03, r), Row(y1, w1 - b, w1 - b, r, kind="e"), Row(y1 - b, w1, w1, r, kind="e"), Row(y0 + b, w0, w0, r), Row(y0, w0 - b, w0 - b, r, kind="e")], top=False, bottom=False, hem=(hem, 0.15))


def band(y1, y0, hw=0.5, hd=0.5, off=0.08, b=0.018, r=0.12, cz=0.0, tilt=0.0, inn=0.06):
    """A belt or strap right round a limb"""
    w, d = hw + off, hd + off
    return loft([Row(y1, w - inn, d - inn, r, 0, cz, tilt), Row(y1, w - b, d - b, r, 0, cz, tilt, "e"), Row(y1 - b, w, d, r, 0, cz, tilt, "e"), Row(y0 + b, w, d, r, 0, cz, tilt), Row(y0, w - b, d - b, r, 0, cz, tilt, "e"), Row(y0, w - inn, d - inn, r, 0, cz, tilt, "e")], top=False, bottom=False)


# ── legs ──────────────────────────────────────────────────────────────────────
def trousers(y0=-0.62, off=0.03, rows=(), r=0.1, b=0.03, top=0.99):
    hw = 0.5 + off
    R = [Row(top, hw - b, hw - b, r), Row(top - b, hw, hw, r, kind="e")]
    for a in rows:
        R.append(Row(a[0], hw + a[1], hw + (a[2] if len(a) > 2 else a[1]), r, kind=a[3] if len(a) > 3 else "f"))
    end = rows[-1][1] if rows else 0.0
    R += [Row(y0 + 0.025, hw + end, hw + end, r), Row(y0, hw + end - 0.03, hw + end - 0.03, r, kind="e")]
    return loft(R)


def boot_foot(y1=-0.62, off=0.06, toe=0.1, r=0.12, sole=0.14, b=0.035):
    """The shoe's upper: the foot of a chunky boot, its toe out to the front. -> upper, sole"""
    w = 0.5 + off
    d = 0.5 + off
    y0 = -1.0 + sole
    cz = -toe / 2
    up = loft([Row(y1, w - 0.03, d - 0.03, r, 0, 0.0), Row(y1 - 0.02, w, d, r, 0, 0.0, kind="e"), Row(lerp(y1, y0, 0.45), w, d + 0.01, r, 0, -0.01), Row(lerp(y1, y0, 0.72), w + 0.005, d + toe / 2, r, 0, cz, kind="e"), Row(y0, w + 0.01, d + toe / 2 + 0.01, r, 0, cz)], bottom=False)
    so = loft([Row(y0 + 0.005, w + 0.005, d + toe / 2 + 0.005, r, 0, cz), Row(y0, w + 0.035, d + toe / 2 + 0.035, r, 0, cz, kind="e"), Row(-0.97, w + 0.035, d + toe / 2 + 0.035, r, 0, cz), Row(-1.0, w + 0.01, d + toe / 2 + 0.01, r, 0, cz, kind="e")])
    return up, so


def shaft(y1, y0=-0.62, off=0.07, flare=0.02, r=0.12, b=0.025, rows=()):
    """The boot's shaft up the shin"""
    w1, w0 = 0.5 + off + flare, 0.5 + off
    R = [Row(y1, w1 - 0.08, w1 - 0.08, r), Row(y1, w1 - b, w1 - b, r, kind="e"), Row(y1 - b, w1, w1, r, kind="e")]
    R += [Row(a[0], w0 + a[1], w0 + a[1], r, kind=a[2] if len(a) > 2 else "f") for a in rows]
    R += [Row(y0, w0, w0, r)]
    return loft(R, top=False, bottom=False)


# ── the torso ─────────────────────────────────────────────────────────────────
def shirt(off=0.03, y1=1.0, y0=-1.0, rows=(), r=0.11, b=0.045):
    w, d = 1.0 + off, 0.5 + off
    R = [Row(y1, w - b, d - b, r), Row(y1 - b, w, d, r, kind="e")]
    R += [Row(a[0], w + a[1], d + (a[2] if len(a) > 2 else a[1]), r, kind=a[3] if len(a) > 3 else "f") for a in rows]
    end = rows[-1][1] if rows else 0.0
    R += [Row(y0 + 0.03, w + end, d + end, r), Row(y0, w + end - 0.03, d + end - 0.03, r, kind="e")]
    return loft(R)


def round_from_front(L, s, y):
    """studs from the front's middle toward +X -> u on L.at("b")"""
    a, d, q = L.around(y)
    return s - (2 * a + 2 * d + 2 * q)


def wrap_poly(L, edge, y1, y0):
    """An open jacket's outline on L.at("b"): right round the back, from the front edge on one side
    to the one on the other. edge: [(studs from the front's middle, y)...] from the top down."""
    right = [(round_from_front(L, s, y), y) for s, y in edge]
    left = [(-u, y) for u, y in right]
    return ccw(right + left[::-1])


def jacket(L, edge, t=0.06, b=0.02, off=0.0, **kw):
    y = edge[0][1]
    S = L.at("b")
    ym = (edge[0][1] + edge[-1][1]) / 2
    cu = [c for c in S.corners(ym)]
    kw.setdefault("cv", [r[0] for r in L.rows if edge[-1][1] + 0.02 < r[0] < edge[0][1] - 0.02])
    return sheet(wrap_poly(L, edge, 0, 0), S, t=t, b=b, off=off, cu=cu, **kw)


def yoke(neck=0.42, w=1.07, d=0.575, y=0.99, t=0.07, front=0.34, b=0.025, nd=0.36):
    """The top of a jacket over the shoulders, cut out round the neck (open at the front)"""
    S = plane((0, y, 0), (1, 0, 0), (0, 0, -1))  # (u = x, v = -z: v up the page is the front)
    r = 0.1
    half = [(front, d), (w - r, d), (w, d - r), (w, -d + r), (w - r, -d), (0.0, -d)]
    inner = [(0.0, -nd), (neck * 0.75, -nd * 0.85), (neck, -nd * 0.3), (neck, nd * 0.4), (front, nd * 0.95)]
    right = half + inner
    left = [(-x, z) for x, z in right][::-1]
    m = sheet(right, S, t=t, b=b)
    m.add(sheet(left, S, t=t, b=b))
    return m


def buckle(w=0.17, h=0.15, t=0.035, k=0.034):
    """a square frame with its pin, on the plane z = 0 facing the front; its middle at 0"""
    m = Mesh()
    for x in (-w / 2 + k / 2, w / 2 - k / 2):
        m.add(box(x, 0, -t / 2, k, h, t, 0.009))
    for y in (-h / 2 + k / 2, h / 2 - k / 2):
        m.add(box(0, y, -t / 2, w - 2 * k + 0.01, k, t, 0.009))
    m.add(box(w * 0.12, 0, -t / 2 - 0.006, w * 0.7, k * 0.62, t * 0.8, 0.006))
    return m


def on(L, m, anchor, u, v, off=0.0, deg=0.0):
    """a small thing made on z = 0 facing the front, set on a limb's skin at (u, v)"""
    S = L.at(anchor)
    o = S(u, v, off)
    e = 0.02
    x = unit(S(u + e, v, off) - S(u - e, v, off))
    n = unit(S(u, v, off + 0.1) - o)
    y = np.cross(n, x)
    if y[1] < 0:
        y = -y
    a = math.radians(deg)
    x, y = x * math.cos(a) + y * math.sin(a), y * math.cos(a) - x * math.sin(a)
    return m.map(lambda p: o + x * p[0] + y * p[1] + n * -p[2])


def pouch(w=0.3, h=0.32, d=0.16, flap=0.5):
    """a belt pouch facing the front: -> body, flap, clasp"""
    b = box(0, 0, -d / 2, w, h, d, 0.03)
    f = sheet([(-w / 2 - 0.015, h / 2 + 0.02), (-w / 2 - 0.015, h / 2 - h * flap * 0.7), (-w * 0.2, h / 2 - h * flap), (w * 0.2, h / 2 - h * flap), (w / 2 + 0.015, h / 2 - h * flap * 0.7), (w / 2 + 0.015, h / 2 + 0.02)], FRONT(-d), t=0.035, b=0.012)
    f.add(box(0, h / 2 + 0.01, -d / 2 - 0.01, w + 0.03, 0.045, d + 0.05, 0.014))
    c = box(0, h / 2 - h * flap + 0.03, -d - 0.045, 0.06, 0.06, 0.03, 0.012)
    return b, f, c


def stand_collar(h=0.24, r0=0.5, r1=0.6, y=0.98, gap=30.0, t=0.05, dip=0.0, back=0.0, nu=14, nv=2, zc=0.0, dz=0.86, sq=3.0, lean=0.0):
    """A standing collar round the neck, open by `gap` degrees each side of the front. dip: its
    front corners lower; back: its back higher. -> the collar, its rim (a path)"""

    def fn(u, v):
        a = lerp(gap, 360 - gap, u)
        c = math.radians(a)
        k = abs(a - 180) / (180 - gap)  # 0 at the back, 1 at the front ends
        top = y + h + back * (1 - k) - dip * k ** 2
        yy = lerp(top, y - 0.02, v)
        r = lerp(r1, r0, v)
        s, cc = math.sin(c), math.cos(c)
        e = 2 / sq
        x = r * math.copysign(abs(s) ** e, s)
        z = -r * dz * math.copysign(abs(cc) ** e, cc) + zc + lean * (1 - v)
        return (x, yy, z)

    return grid(fn, nu, nv, t=t), [V(*fn(i / nu, 0)) for i in range(nu + 1)]


def hood_down(front=34.0, rim_y=1.34, rim_r=(0.74, 0.60), sag=0.42, tip=0.30, full=0.95, chest=0.62, t=0.05, nu=20, wide=1.0):
    """A hood lying on the shoulders: it stands round the neck, opens at the front and its bag
    hangs to a point down the back. -> the cloth, the rim (a path), the back's fall fn(k) (0 at the
    point, for lines laid on it)"""

    def sec(a):
        # a: degrees round from the front
        k = 1 - abs(a - 180) / (180 - front)  # 0 at the front ends, 1 at the back
        s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
        e = 0.8
        dx = math.copysign(abs(s) ** e, s)
        dz = -math.copysign(abs(c) ** e, c)
        q = min(1.0, k * 2.4)
        rise = q * q * (3 - 2 * q)
        bk = max(0.0, (k - 0.45) / 0.55)
        bk = bk * bk * (3 - 2 * bk)
        rx, rz = rim_r
        ry = lerp(chest + 0.18, rim_y, rise)
        P = []
        P.append((dx * 0.46, 0.94, dz * 0.40))  # at the neck
        P.append((dx * lerp(0.5, rx - 0.08, rise), ry - 0.12, dz * lerp(0.62, rz - 0.07, rise)))
        P.append((dx * lerp(0.62, rx, rise), ry, dz * lerp(0.66, rz, rise)))  # the rim
        P.append((dx * lerp(0.74, rx + 0.12, rise) * wide, ry - lerp(0.10, 0.13, rise), dz * lerp(0.72, lerp(rz + 0.1, full * 0.94, bk), rise)))
        P.append((dx * lerp(0.80, rx + 0.17, rise) * wide, lerp(chest - 0.02, lerp(1.03, 0.92, bk), rise), dz * lerp(0.70, lerp(0.66, full, bk), rise)))
        P.append((dx * lerp(0.78, lerp(0.86, 0.52, bk), rise) * wide, lerp(chest - 0.10, lerp(0.98, tip + sag * 0.55, bk), rise), dz * lerp(0.64, lerp(0.60, full * 0.88, bk), rise)))
        P.append((dx * lerp(0.7, lerp(0.8, 0.12, bk), rise) * wide, lerp(chest - 0.12, lerp(0.95, tip, bk), rise), dz * lerp(0.56, lerp(0.5, 0.62, bk), rise)))
        return P

    def fn(u, v):
        P = sec(lerp(front, 360 - front, u))
        x = v * (len(P) - 1)
        i = min(int(x), len(P) - 2)
        f = x - i
        return V(*P[i]) * (1 - f) + V(*P[i + 1]) * f

    n = 6
    m = grid(fn, nu, n, t=t)
    return m, [fn(i / nu, 2 / 6) for i in range(nu + 1)], fn


def tail_surf(x0, x1, z0, z1, y1=1.02, flare=0.2, out=0.0, bow=0.0, side="b"):
    """A coat tail's cloth behind (or before) one leg: S(u in studs, v in studs down from y1).
    z0 -> z1 how far off the leg's middle it hangs at the top and at 1.6 below; out: how far its
    outer edge swings to the side; bow: its middle standing off"""

    def fn(u, v):
        k = max(0.0, v / 1.6)
        w = lerp(1.0, 1.0 + flare, k)
        x = lerp(x0, x1, u) * w + out * k * u
        z = lerp(z0, z1, k ** 1.2) + bow * math.sin(math.pi * u) * k
        if side == "f":
            z = -z
        return (x, y1 - v, z)

    return free(fn)


def crest_line(P, r=0.03, n=5, **kw):
    return tube(P, r=r, n=n, **kw)


def tassel(p, L=0.4, r=0.07, knot=0.06, n=6):
    """a cord knot with a tassel under it at p -> cord, tassel"""
    x, y, z = p
    k = Mesh()
    k.add(tube([(x, y - 0.01, z), (x, y - knot * 1.6, z)], r=knot, n=n, radii=[0.7, 1, 0.7]))
    k.add(tube([(x, y - knot * 1.6, z), (x, y - knot * 2.4, z)], r=knot * 0.75, n=n))
    t = tube([(x, y - knot * 2.3, z), (x, y - knot * 3.4, z), (x, y - L, z)], r=r, n=n, radii=[0.55, 0.95, 1.05])
    return k, t


def flower_knot(r=0.085, w=0.026):
    """a cord knotted into petals, facing the front at 0"""
    m = Mesh()
    for k in range(5):
        a = 90 + 72 * k
        c = V(math.cos(math.radians(a)), math.sin(math.radians(a)), 0) * r
        m.add(tube([c + V(math.cos(t), math.sin(t), 0) * r * 0.55 + V(0, 0, -w) for t in np.linspace(0, 2 * math.pi, 8, endpoint=False)], r=w, n=4, closed=True))
    m.add(gem((0, 0, -w * 1.6), w * 1.8, w * 1.8, w * 1.4, n=6))
    return m


def frog(w=0.34, r=0.028):
    """a cord fastening across the front: a loop each side and a knot in the middle"""
    m = Mesh()
    for s in (-1, 1):
        P = [(0, 0.0, -r), (s * w * 0.35, r * 0.9, -r), (s * w * 0.8, r * 1.9, -r), (s * w, 0, -r), (s * w * 0.8, -r * 1.9, -r), (s * w * 0.35, -r * 0.9, -r)]
        m.add(tube(P, r=r, n=5, closed=True))
        m.add(tube([(s * w * 0.62, 0.045, -r * 1.6), (s * w * 0.62, -0.045, -r * 1.6)], r=r * 1.15, n=5))
    m.add(gem((0, 0, -r * 1.5), r * 2.2, r * 2.0, r * 1.6, n=6))
    return m


# ── skirts and coat tails: half of one rides each leg ─────────────────────────
class Skirt:
    """The skirt of a coat, robe or tunic, from the waist down, open or not; each leg carries its
    half (this is the right one). rows: (y on the leg, half width of the whole skirt, half depth).
    Points on it: f(s, y) s studs from the front's middle; b(s, y) from the back's; k(t, y) t from
    0 (front middle) to 1 (back middle)."""

    def __init__(self, rows, r=0.2):
        self.L = Limb([(y, w, d, rr[0] if rr else r, 0.0, -0.5) for y, w, d, *rr in rows])
        self.S = self.L.at("r")

    def half(self, y):
        a, d, q = self.L.around(y)
        return a + q + d

    def f(self, s, y):
        return (s - self.half(y), y)

    def b(self, s, y):
        return (self.half(y) - s, y)

    def k(self, t, y):
        h = self.half(y)
        return (-h + 2 * h * t, y)

    def poly(self, front, hem, back):
        """front: [(s, y)] down the front edge; hem: [(t, y)] along the bottom; back: [(s, y)] up
        the back edge (given from the top down)"""
        return ccw([self.f(*p) for p in front] + [self.k(*p) for p in hem] + [self.b(*p) for p in reversed(back)])

    def cut(self, y, n=3):
        """where to cut it so it bends: its corners"""
        a, d, q = self.L.around(y)
        out = []
        for s in (-1, 1):
            out += [s * (d + q * k / n) for k in range(n + 1)]
        return sorted(out + [0.0])


def quilt(S, u0, u1, y0, y1, step=0.24, w=0.010, t=0.010, off=0.0, skew=1.0):
    """crossed seams over a rectangle of a surface"""
    m = Mesh()
    H = y1 - y0
    for sgn in (1, -1):
        k = -int((u1 - u0 + H) / step) - 2
        while k * step < (u1 - u0) + H:
            a = u0 + k * step
            # the line u = a + sgn * skew * (y - y0), kept inside
            pts = []
            for y in (y0, y1):
                pts.append((a + (skew * (y - y0) if sgn > 0 else skew * (y1 - y)), y))
            q = _clip(pts[0], pts[1], u0, u1)
            if q:
                m.add(line(q, S, w=w, t=t, off=off, b=0.004, step=None))
            k += 1
    return m


def _clip(a, b, u0, u1):
    a, b = V(*a), V(*b)
    d = b - a
    t0, t1 = 0.0, 1.0
    if abs(d[0]) < 1e-9:
        return [tuple(a), tuple(b)] if u0 <= a[0] <= u1 else None
    for lim, s in ((u0, 1), (u1, -1)):
        t = (lim - a[0]) / d[0]
        if d[0] * s > 0:
            t0 = max(t0, t)
        else:
            t1 = min(t1, t)
    if t1 - t0 < 0.03:
        return None
    return [tuple(a + d * t0), tuple(a + d * t1)]


def torn(pts, seed=1, depth=0.10, n=3):
    """a line of points made ragged: teeth cut into it"""
    rng = np.random.RandomState(seed)
    out = []
    for i in range(len(pts) - 1):
        a, b = V(*pts[i]), V(*pts[i + 1])
        d = unit(b - a)
        nn = V(-d[1], d[0])
        out.append(tuple(a))
        for k in range(1, n):
            t = (k + rng.uniform(-0.25, 0.25)) / n
            out.append(tuple(a + (b - a) * t + nn * depth * (rng.uniform(0.35, 1.0) if k % 2 else -rng.uniform(0.0, 0.35))))
    out.append(tuple(map(float, pts[-1])))
    return out


def shoulder_shell(rows, r=0.2):
    """the skin a pauldron lies on: rows (y, half width, half depth[, r[, cz[, cx]]]) over the arm's
    top. at("r"): u = 0 the outside's middle, - toward the front, + toward the back."""
    return Limb([tuple(a) + ((r,) if len(a) == 3 else ()) for a in rows])


def dome_cap(SH, y, rise=0.10, over=0.02, t=0.05):
    """closes a pauldron's top: a low dome over the skin's row at y"""
    hw, hd, r, cz, cx = SH.dims(y)
    return loft([Row(y + rise, hw * 0.40, hd * 0.40, r * 0.5, cx, cz), Row(y + rise * 0.8, hw * 0.75, hd * 0.75, r * 0.7, cx, cz), Row(y + t * 0.4, hw + over, hd + over, r, cx, cz, kind="e"), Row(y - 0.05, hw + over, hd + over, r, cx, cz)], bottom=False)


def scroll(kind="flame"):
    """painted curls, as outlines about 1 tall"""
    if kind == "flame":
        A = ribbon2(curve([(0.0, 0.0), (0.18, 0.10), (0.26, 0.30), (0.14, 0.46), (0.02, 0.38), (0.08, 0.28)], 3), [0.02, 0.07, 0.085, 0.065, 0.04, 0.008])
        B = ribbon2(curve([(0.02, 0.02), (0.36, 0.06), (0.52, 0.26), (0.46, 0.55), (0.30, 0.78), (0.34, 1.0)], 3), [0.02, 0.07, 0.10, 0.09, 0.055, 0.006])
        C = ribbon2(curve([(0.46, 0.20), (0.66, 0.22), (0.76, 0.38), (0.68, 0.52), (0.60, 0.44)], 3), [0.02, 0.06, 0.06, 0.035, 0.008])
        D = ribbon2(curve([(0.40, 0.62), (0.56, 0.62), (0.66, 0.76), (0.62, 0.92)], 3), [0.015, 0.05, 0.045, 0.006])
        return [A, B, C, D]
    if kind == "cloud":
        A = ribbon2(curve([(-0.5, 0.02), (-0.36, 0.12), (-0.22, 0.04), (-0.28, -0.06), (-0.36, 0.0)], 3), [0.03, 0.05, 0.05, 0.035, 0.012])
        B = ribbon2(curve([(-0.24, -0.06), (-0.05, -0.10), (0.05, 0.02), (0.18, 0.14), (0.32, 0.06), (0.26, -0.06), (0.17, 0.0)], 3), [0.02, 0.05, 0.05, 0.05, 0.045, 0.03, 0.01])
        C = ribbon2(curve([(0.24, -0.08), (0.42, -0.10), (0.55, 0.0)], 3), [0.02, 0.05, 0.01])
        return [A, B, C]
    raise KeyError(kind)


def lotus(s=1.0):
    """a lotus in outline: its petals' lines -> outlines"""
    out = []
    for x, tilt, h, w in ((0, 0, 0.34, 0.10), (0.12, 22, 0.27, 0.085), (-0.12, -22, 0.27, 0.085), (0.22, 48, 0.24, 0.07), (-0.22, -48, 0.24, 0.07)):
        P = curve([(0, 0), (w, h * 0.42), (0, h), (-w, h * 0.42)], 2, closed=True)
        ring = ribbon2(P[:16] + [P[0]], 0.017)
        out.append((P, x, tilt))
    q = []
    for P, x, tilt in out:
        q.append(at(P, x * 0.35, 0, s, -tilt))
    return q


def outline(P, S, w=0.014, t=0.012, off=0.0, **kw):
    return line(P, S, w=w, t=t, off=off, closed=True, step=None, **kw)


# ── cloth that hangs in long folds ────────────────────────────────────────────
def drape(p, SK, y1, hem, front, back, folds=5, depth=0.07, slot="main", trim="trim", tw=0.10, seed=1, wave=0.05, edge=None, tear=0.0, t=0.045, rows=4, tight=0.0):
    """One leg's half of a skirt as hanging cloth: a few long folds that start at the waist and
    deepen to an uneven hem. front(y), back(y): studs from the front's (back's) middle to its edge.
    tear: how ragged the hem is; edge: a trim down the front edge this wide; tight: how far down
    the folds stay pressed flat (0..1)."""
    rng = np.random.RandomState(seed)
    # the folds across: valley, slope, crest, slope... (a, height 0..1)
    C = [(0.0, 0.35)]
    x = np.sort((np.arange(folds) + 0.5 + rng.uniform(-0.18, 0.18, folds)) / folds)
    w = 0.5 / folds
    for k, a in enumerate(x):
        h = rng.uniform(0.75, 1.0)
        lean = rng.choice([-1, 1]) * w * 0.35
        C += [(a - w * 0.80, 0.0 if k else 0.2), (a + lean - w * 0.22, h), (a + lean + w * 0.30, h * 0.92)]
    C += [(1.0 - w * 0.12, 0.05), (1.0, 0.25)]
    C = [(min(1.0, max(0.0, a)), h) for a, h in C]
    hems = [hem + wave * (0.5 - h) + rng.uniform(-0.3, 0.3) * wave + (tear * rng.uniform(-0.1, 1.0) * (1.6 if i % 2 else 0.1) if tear and 0 < i < len(C) - 1 else 0) for i, (a, h) in enumerate(C)]

    def place(i, y, off):
        a, h = C[i]
        g = max(0.0, (y1 - y) / (y1 - hem) - tight) / (1 - tight)
        half = SK.half(y)
        u = lerp(front(y) - half, half - back(y), a)
        return SK.S(u, y, off + depth * h * g ** 0.8)

    n = len(C)

    def strip(ylist, off, th, sl, flat, cols=range(n), shade=True):
        """ylist(i) -> the heights of a column, from the top down"""
        cols = list(cols)
        Y = [ylist(i) for i in cols]
        m = Mesh()
        R = len(Y[0])
        O = [[m.vert(place(i, y, off + th)) for y in ys] for i, ys in zip(cols, Y)]
        I = [[m.vert(place(i, y, off)) for y in ys] for i, ys in zip(cols, Y)]

        def tone(k, j):
            if not shade:
                return 1.0
            h = C[cols[k]][1]
            g = j / (R - 1)
            return lerp(1.0, 0.60 + 0.46 * h, 0.25 + 0.75 * g)

        for k in range(len(cols) - 1):
            if C[cols[k + 1]][0] - C[cols[k]][0] < 1e-6:
                continue
            for j in range(R - 1):
                T = [tone(k, j), tone(k + 1, j), tone(k + 1, j + 1), tone(k, j + 1)]
                m.face((O[k][j], O[k + 1][j], O[k + 1][j + 1], O[k][j + 1]), "f", [(x, x, x) for x in T])
                m.face((I[k][j], I[k][j + 1], I[k + 1][j + 1], I[k + 1][j]), "f", (0.5, 0.5, 0.55))
            m.face((O[k][-1], O[k + 1][-1], I[k + 1][-1], I[k][-1]), "e")
        for k in (0, len(cols) - 1):
            for j in range(R - 1):
                m.face((O[k][j], O[k][j + 1], I[k][j + 1], I[k][j]), "e")
        p.add(m, sl, flat=flat)

    f = [0.0, 0.30, 0.62, 1.0] if rows == 4 else list(np.linspace(0, 1, rows))
    strip(lambda i: [lerp(y1, hems[i], q) for q in f], 0.0, t, slot, 0.94)
    if trim:
        strip(lambda i: [hems[i] + tw + 0.02, hems[i] + 0.02 - 0.03], t * 0.4, t * 0.6 + 0.02, trim, 0.96, shade=True)
    if edge:
        k = next(i for i in range(n) if C[i][0] > 0.001)
        E = [front(y) for y in (y1, lerp(y1, hem, 0.5), hem)]
        ys = np.linspace(y1, hems[0], 5)
        L = [(front(y) + edge * 0.5 - SK.half(y), y) for y in ys]
        S = lambda u, v, off=0.0: SK.S(u, v, off + depth * C[0][1] * max(0.0, ((y1 - v) / (y1 - hem) - tight) / (1 - tight)) ** 0.8)
        p.add(line(L, S, w=edge * 0.5, t=0.022, off=t - 0.004, step=None), trim, flat=0.96)


def fur_ring(p, C, slot="fur", L=0.34, w=None, h=0.07, rows=2, sweep=0.35, seed=1, closed=True, base=0.10, flat=0.86, down=1.0, step=0.42):
    """A roll of fur: rows of flat pointed tufts laid over each other like thatch, all lying the
    same way (down, and a little round). C: (place, outward) along it."""
    rng = np.random.RandomState(seed)
    P = [V(*c) for c, _ in C]
    O = [unit(V(*o)) for _, o in C]
    n = len(P)
    gap = float(np.mean([np.linalg.norm(P[(i + 1) % n] - P[i]) for i in range(n if closed else n - 1)]))
    w = w or gap * 1.75
    if base:
        p.add(tube(P, base, 6, closed=closed), slot, flat=flat * 0.72)
    for r in range(rows)[::-1]:  # (the lowest row first, tucked under)
        for i in range(n if closed else n - (r % 2)):
            j = (i + 1) % n
            k = 0.5 if r % 2 else 0.0
            c, o = P[i] * (1 - k) + P[j] * k, unit(O[i] * (1 - k) + O[j] * k)
            tan = P[j] - P[i - 1] if closed or 0 < i < n - 1 else (P[j] - P[i] if i < n - 1 else P[i] - P[i - 1])
            tan = unit(tan)
            d = V(0, -down, 0) + tan * sweep * rng.uniform(0.6, 1.3)
            d = unit(d - o * float(d @ o) * 0.75)
            l = L * rng.uniform(0.86, 1.14)
            c = c + d * L * step * (r - (rows - 1) / 2) + o * (base * 0.75 + 0.03 * (rows - 1 - r))
            q = [c - d * l * 0.42 - o * base * 0.55, c + o * h * 0.55, c + d * l * 0.42 + o * h * 0.6, c + d * l * 0.78 + o * h * 0.15]
            p.add(lock(q, w, h, out=tuple(o), root=0.75, peak=0.35, point=0.85, ridge=0.5, thin=True), slot, flat=flat * (0.92 + 0.12 * (rows - 1 - r)) * rng.uniform(0.97, 1.03))
