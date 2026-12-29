"""
THE FACE: drawn on the round head as cut shapes laid on its curve, a few hairs apart (no picture to
upload). Everything is placed as you look at it: u across (studs along the head, + to the right), y up
from the head's middle.

    fe_<shape>_<mood>   both eyes: white, iris (the one seen on the left), iris2 (the other), dark
                        (the pupils and the lashes), line (the fold over the lid, in the skin's shade)
                        moods: open, keen (the lids down at the nose), glad (the lower lids up), low (heavy)
    fe_shut, fe_wince   closed for a blink, squeezed shut in pain (Hunter/FaceMoves lays them over)
    fb_<style>          one brow (the game mirrors it, lifts and turns it with the mood)
    fn_<nose>           line (its shade), light
    fm_<mouth>          line (the lips' line), in (the mouth's inside, the tongue lighter), teeth
    fk_<mark>           scars, freckles, paint: main, light, glow
"""
from geo import _tess
from parts import *
from piece import piece

R = 0.625
GAP, STEP = 0.027, 0.005
EU, EY = 0.235, -0.052
LAY = {"white": 1, "iris": 2, "irisLo": 3, "dark": 4, "shine": 5, "line": 6, "lash": 7, "in": 2, "teeth": 3, "mark": 7, "over": 8, "tongue": 3}


def rim(y):
    t = min(1.0, abs(y) / R)
    return R * (1 - t ** (2 / 0.45)) ** (0.45 / 2)


def skin(u, y, layer):
    r = rim(y) + GAP + layer * STEP
    a = u / R
    return V(-r * math.sin(a), y, -r * math.cos(a))


def lay(p, poly, slot, layer, tint=None, flat=1.13):
    """a flat shape on the face. tint: a number, or a function of (u, y)"""
    poly = [q for k, q in enumerate(poly) if math.dist(q, poly[k - 1]) > 1e-4]
    if area(poly) < 0:
        poly = poly[::-1]
    us, ys = [q[0] for q in poly], [q[1] for q in poly]
    cu = [k * 0.075 for k in range(-12, 13)]
    cv = [min(ys) + (max(ys) - min(ys)) * k for k in (0.3, 0.6)] if callable(tint) and max(ys) - min(ys) > 0.06 else None
    P, T = _tess(poly, cu, cv)
    m = Mesh()
    L = LAY[layer] if isinstance(layer, str) else layer
    ids = [m.vert(skin(u, y, L)) for u, y in P]
    f = tint if callable(tint) else (lambda u, y: 1.0 if tint is None else tint)
    for t in T:
        m.face([ids[i] for i in t], "f", [f(*P[i]) for i in t])
    p.parts.append((m, slot, flat, 1.0))  # (already the right way out)


def stroke(pts, w, ends=0.25):
    """a drawn line: its middle, its width (a number, or one for each point), pointed at the ends"""
    n = len(pts)
    ws = [float(x) for x in np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(w)), w)] if hasattr(w, "__len__") else [w] * n
    if ends is not None:
        ws = [x * (ends if k in (0, n - 1) else 1) for k, x in enumerate(ws)]
    A, B = [], []
    for k, q in enumerate(pts):
        a, b = pts[max(0, k - 1)], pts[min(n - 1, k + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        l = math.hypot(dx, dy) or 1
        nx, ny = -dy / l * ws[k] / 2, dx / l * ws[k] / 2
        A.append((q[0] + nx, q[1] + ny))
        B.append((q[0] - nx, q[1] - ny))
    return A + B[::-1]


def bez(pts, n=4):
    """through the points, smoothly (2D)"""
    return [(q[0], q[1]) for q in curve([(a, b, 0.0) for a, b in pts], n)]


def oval(u, y, a, b, n=14, turn=0.0):
    c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    out = []
    for k in range(n):
        t = 2 * math.pi * k / n
        x, z = a * math.cos(t), b * math.sin(t)
        out.append((u + x * c - z * s, y + x * s + z * c))
    return out


# ── the eyes ─────────────────────────────────────────────────────────────────
class Eye:
    def __init__(self, w=0.135, hu=0.165, hl=0.125, pu=-0.05, pl=0.1, eu=2.2, el=2.4, yi=-0.01, yo=0.01, lash=(0.014, 0.034, 0.052), wing=(0.045, 0.035), hairs=0, low=0.5, iris=(0.098, 0.128), iy=0.0, pupil=("round", 0.045, 0.062), shine="two", fold=0.03, inner=0.0, deco=None, under=0):
        self.__dict__.update({k: v for k, v in locals().items() if k != "self"})


SHAPES = {
    # the good first face: big, clear, a little lash
    "bright": Eye(),
    "round": Eye(w=0.135, hu=0.178, hl=0.150, eu=2.0, el=2.0, pu=0, pl=0, yi=0, yo=0, iris=(0.112, 0.142), pupil=("round", 0.058, 0.076), wing=(0.03, 0.01), lash=(0.016, 0.03, 0.038), shine="big"),
    "almond": Eye(w=0.148, hu=0.128, hl=0.098, pu=-0.15, eu=1.7, el=1.7, yi=-0.022, yo=0.026, wing=(0.05, 0.03), iris=(0.092, 0.118)),
    "narrow": Eye(w=0.150, hu=0.085, hl=0.066, pu=-0.1, eu=1.9, el=1.9, yi=-0.014, yo=0.018, wing=(0.05, 0.022), iris=(0.082, 0.100), pupil=("round", 0.034, 0.05), fold=0.022),
    "sharp": Eye(w=0.146, hu=0.128, hl=0.085, pu=0.25, eu=1.5, el=1.8, yi=-0.045, yo=0.058, lash=(0.012, 0.036, 0.060), wing=(0.06, 0.055), iris=(0.084, 0.112), pupil=("round", 0.034, 0.055)),
    "sleepy": Eye(w=0.142, hu=0.070, hl=0.122, pu=0, eu=3.2, el=2.1, yi=0.012, yo=-0.020, lash=(0.022, 0.034, 0.036), wing=(0.035, -0.02), iris=(0.096, 0.124), iy=-0.022, fold=0.045),
    "gentle": Eye(w=0.140, hu=0.150, hl=0.112, pu=-0.2, pl=0.25, eu=2.1, el=2.0, yi=0.016, yo=-0.034, lash=(0.018, 0.030, 0.034), wing=(0.036, -0.022), iris=(0.100, 0.126), shine="big"),
    "cat": Eye(w=0.152, hu=0.150, hl=0.088, pu=0.2, eu=1.7, el=1.6, yi=-0.052, yo=0.062, lash=(0.012, 0.034, 0.058), wing=(0.075, 0.062), hairs=1, iris=(0.092, 0.122), pupil=("slit", 0.020, 0.092), inner=0.02),
    "tired": Eye(w=0.140, hu=0.085, hl=0.105, pu=-0.1, eu=2.6, el=2.2, yi=0.010, yo=-0.024, lash=(0.020, 0.026, 0.026), wing=(0.026, -0.014), iris=(0.082, 0.108), pupil=("round", 0.030, 0.042), shine="one", iy=-0.012, fold=0.04, low=0.9),
    "fierce": Eye(w=0.146, hu=0.100, hl=0.092, pu=0.5, eu=1.5, el=1.9, yi=-0.052, yo=0.050, lash=(0.034, 0.044, 0.050), wing=(0.05, 0.05), iris=(0.068, 0.088), pupil=("round", 0.024, 0.036), shine="one", low=0.9),
    "lashes": Eye(w=0.138, hu=0.168, hl=0.128, eu=2.1, el=2.2, yi=-0.012, yo=0.020, lash=(0.014, 0.038, 0.054), wing=(0.060, 0.045), hairs=3, iris=(0.104, 0.134), shine="big"),
    "button": Eye(w=0.120, hu=0.160, hl=0.150, eu=2.0, el=2.0, pu=0, pl=0, yi=0, yo=0, iris=(0.114, 0.148), pupil=("round", 0.088, 0.116), wing=(0.02, 0.0), lash=(0.018, 0.026, 0.026), low=0.0, shine="big"),
    "slit": Eye(w=0.146, hu=0.140, hl=0.108, pu=0.05, eu=1.8, el=1.8, yi=-0.026, yo=0.034, wing=(0.055, 0.04), iris=(0.106, 0.128), pupil=("slit", 0.017, 0.104), shine="one"),
    "wide": Eye(w=0.142, hu=0.182, hl=0.142, eu=2.6, el=2.4, pu=0, yi=0, yo=0, iris=(0.080, 0.104), pupil=("round", 0.032, 0.046), lash=(0.016, 0.028, 0.034), wing=(0.03, 0.01), shine="one"),
    "bold": Eye(w=0.146, hu=0.152, hl=0.112, pu=0.1, eu=2.6, el=2.0, yi=-0.026, yo=0.024, lash=(0.026, 0.050, 0.066), wing=(0.05, 0.03), iris=(0.100, 0.126), pupil=("round", 0.040, 0.058), low=0.9),
    "starry": Eye(hu=0.170, hl=0.132, iris=(0.106, 0.138), pupil=("star", 0.070, 0.092), wing=(0.05, 0.04), shine="spark"),
    "rings": Eye(w=0.146, hu=0.138, hl=0.108, yi=-0.022, yo=0.032, iris=(0.106, 0.130), pupil=("rings", 0.026, 0.034), shine="none", wing=(0.055, 0.042)),
    # other outlines: what tells two people apart from across the street
    "doe": Eye(w=0.150, hu=0.188, hl=0.140, pu=-0.25, pl=0.2, eu=2.1, el=2.6, yi=-0.004, yo=-0.006, lash=(0.014, 0.036, 0.056), wing=(0.050, 0.020), hairs=2, under=3, iris=(0.116, 0.150), pupil=("round", 0.060, 0.080), shine="big", low=0.0),
    "fox": Eye(w=0.172, hu=0.088, hl=0.060, pu=0.25, eu=1.6, el=1.7, yi=-0.050, yo=0.062, lash=(0.010, 0.030, 0.050), wing=(0.095, 0.075), iris=(0.074, 0.092), pupil=("slit", 0.018, 0.066), inner=0.032, fold=0.022),
    "hooded": Eye(w=0.150, hu=0.052, hl=0.108, pu=0.0, eu=6.0, el=2.2, yi=0.006, yo=0.006, lash=(0.036, 0.040, 0.042), wing=(0.026, 0.004), iris=(0.092, 0.120), iy=-0.020, fold=0.052, shine="one", low=0.7),
    "puppy": Eye(w=0.146, hu=0.150, hl=0.140, pu=-0.45, pl=0.35, eu=2.0, el=2.2, yi=0.044, yo=-0.072, lash=(0.022, 0.030, 0.030), wing=(0.034, -0.045), iris=(0.112, 0.142), pupil=("round", 0.056, 0.074), shine="big", low=0.0),
    "square": Eye(w=0.128, hu=0.150, hl=0.118, pu=0.0, pl=0.0, eu=6.5, el=7.0, yi=0.0, yo=0.0, lash=(0.034, 0.036, 0.038), wing=(0.018, -0.004), iris=(0.074, 0.112), pupil=("round", 0.032, 0.056), low=1.0, shine="one", fold=0.0),
    "tall": Eye(w=0.100, hu=0.222, hl=0.158, pu=0.0, pl=0.0, eu=2.2, el=2.2, yi=0.0, yo=0.0, lash=(0.020, 0.032, 0.040), wing=(0.040, 0.020), hairs=1, iris=(0.084, 0.170), pupil=("round", 0.040, 0.092), low=0.4),
    "tiny": Eye(w=0.076, hu=0.084, hl=0.068, pu=0.0, pl=0.0, eu=2.0, el=2.0, yi=0.0, yo=0.0, lash=(0.018, 0.022, 0.024), wing=(0.016, 0.004), iris=(0.054, 0.066), pupil=("round", 0.026, 0.034), low=0.0, shine="one", fold=0.022),
    "wedge": Eye(w=0.152, hu=0.150, hl=0.060, pu=-0.75, pl=0.3, eu=1.15, el=1.5, yi=-0.030, yo=0.020, lash=(0.030, 0.036, 0.040), wing=(0.045, 0.010), iris=(0.078, 0.110), pupil=("round", 0.026, 0.048), shine="one", low=0.9, fold=0.0),
    "squint": Eye(w=0.150, hu=0.036, hl=0.034, pu=0.0, eu=2.2, el=2.0, yi=-0.012, yo=0.016, lash=(0.018, 0.026, 0.032), wing=(0.040, 0.018), iris=(0.062, 0.070), pupil=("round", 0.026, 0.034), shine="none", low=0.9, fold=0.030),
    # other irises
    "jewel": Eye(w=0.144, hu=0.160, hl=0.118, pu=-0.1, eu=2.0, el=2.2, yi=-0.018, yo=0.024, wing=(0.055, 0.040), hairs=1, iris=(0.112, 0.140), pupil=("round", 0.032, 0.042), deco="facets", shine="big"),
    "halo": Eye(w=0.142, hu=0.150, hl=0.126, eu=2.2, el=2.2, yi=0.0, yo=0.006, iris=(0.114, 0.140), pupil=("round", 0.036, 0.046), deco="halo", shine="one", wing=(0.040, 0.020)),
    "glassy": Eye(w=0.146, hu=0.172, hl=0.140, pu=-0.2, eu=2.1, el=2.1, yi=0.012, yo=-0.020, lash=(0.014, 0.028, 0.034), wing=(0.036, 0.0), iris=(0.114, 0.146), pupil=("round", 0.056, 0.074), shine="big", deco="tears", low=0.4),
    "flower": Eye(w=0.140, hu=0.168, hl=0.132, eu=2.1, el=2.2, yi=-0.006, yo=0.012, hairs=2, wing=(0.050, 0.030), iris=(0.114, 0.144), pupil=("flower", 0.066, 0.084), shine="spark"),
    "heart": Eye(w=0.144, hu=0.174, hl=0.138, eu=2.0, el=2.2, yi=0.0, yo=0.0, wing=(0.040, 0.020), iris=(0.118, 0.148), pupil=("heart", 0.074, 0.090), shine="big"),
    "flame": Eye(w=0.150, hu=0.136, hl=0.098, pu=0.3, eu=1.7, el=1.8, yi=-0.044, yo=0.052, lash=(0.018, 0.040, 0.062), wing=(0.070, 0.060), iris=(0.104, 0.128), pupil=("flame", 0.044, 0.104), shine="one"),
    "cross": Eye(w=0.148, hu=0.132, hl=0.104, pu=0.0, eu=2.4, el=2.0, yi=-0.026, yo=0.030, lash=(0.022, 0.044, 0.060), wing=(0.060, 0.040), iris=(0.106, 0.130), pupil=("cross", 0.086, 0.110), shine="none"),
    "hex": Eye(w=0.150, hu=0.128, hl=0.106, pu=0.1, eu=2.6, el=2.2, yi=-0.030, yo=0.036, lash=(0.026, 0.046, 0.062), wing=(0.065, 0.045), iris=(0.108, 0.128), pupil=("hex", 0.072, 0.084), shine="none", low=0.9),
    "void": Eye(w=0.146, hu=0.128, hl=0.096, pu=0.2, eu=1.7, yi=-0.036, yo=0.050, iris=(0.150, 0.170), pupil=("none", 0, 0), shine="none", lash=(0.024, 0.044, 0.060), wing=(0.07, 0.055), low=1.0),
}


def smin(a, b, k=0.018):
    h = max(k - abs(a - b), 0) / k
    return min(a, b) - h * h * k / 4


def lids(E, mood):
    def bump(t, p, e):
        d = (p - t) / (1 + p) if t < p else (t - p) / (1 - p)
        return 1 - min(1.0, d) ** e

    def base(t):
        return E.yi + (E.yo - E.yi) * (t + 1) / 2

    def up(t):
        y = base(t) + E.hu * bump(t, E.pu, E.eu)
        if mood == "keen":
            return smin(y, base(t) + E.hu * (0.50 + 0.36 * t))
        if mood == "low":
            return smin(y, base(t) + E.hu * (0.42 - 0.12 * t))
        if mood == "glad":
            return base(t) + E.hu * 0.94 * bump(t, E.pu, E.eu)
        return y

    def low(t):
        y = base(t) - E.hl * bump(t, E.pl, E.el)
        if mood == "glad":
            return -smin(-y, -(base(t) - E.hl * (0.42 - 0.30 * (1 - t * t))))
        return y

    return up, low


TS = [-1, -0.93, -0.8, -0.6, -0.35, -0.1, 0.15, 0.4, 0.62, 0.8, 0.93, 1]


def eye(p, E, mood, s, iris_slot):
    """one eye. s: -1 the one seen on the left"""
    up, low = lids(E, mood)
    at = lambda x, y: (s * (EU + x), EY + y)
    lift = lambda pts: [at(x, y) for x, y in pts]
    # (the lid's shadow on the white)
    lay(p, lift([(t * E.w, up(t) + 0.004) for t in TS] + [(t * E.w, low(t)) for t in TS[::-1][1:-1]]), "white", "white", lambda u, y: 0.80 if y > EY + up(0) - 0.045 else 1.0)

    def cut(cx, cy, a, b, n=15):
        """an oval, as much as the lids leave of it"""
        T, B = [], []
        for k in range(n):
            x = cx - a * math.cos(math.pi * k / (n - 1))
            h = b * math.sin(math.pi * k / (n - 1))
            t = x / E.w
            if abs(t) > 1:
                continue
            hi, lo = min(cy + h, up(t) + 0.002), max(cy - h, low(t) + 0.002)
            if hi > lo + 1e-4:
                T.append((x, hi))
                B.append((x, lo))
        return lift(T + B[::-1])

    mid = E.iy + (0.5 * (up(0) + low(0))) * (0.55 if mood in ("low", "glad") else 0.35)
    a, b = E.iris
    cx = -0.010
    top, bot = EY + mid + b * 0.8, EY + mid - b
    kind, pa, pb = E.pupil
    glow = kind == "none"
    lay(p, cut(cx, mid, a, b), iris_slot, "iris", 0.8 if glow else 0.40)
    lay(p, cut(cx, mid - b * 0.06, a * 0.86, b * 0.88), iris_slot, "irisLo", (lambda u, y: 1.0) if glow else (lambda u, y: 0.50 + 0.55 * max(0, min(1, (top - y) / (top - bot))) ** 1.2))
    inside = lambda q: lift([(x, max(low(max(-1, min(1, x / E.w))) + 0.003, min(up(max(-1, min(1, x / E.w))) - 0.002, y))) for x, y in q])
    if E.deco == "facets":  # (cut like a stone: bright wedges round the pupil)
        for k in range(8):
            g = 2 * math.pi * (k + 0.5) / 8
            q = [(cx + a * r * math.sin(g + d), mid + b * r * math.cos(g + d)) for r, d in ((0.40, 0.0), (0.80, -0.24), (0.88, 0.0), (0.80, 0.24))]
            lay(p, inside(q), iris_slot, 3.5, 1.0 if k in (2, 3, 4, 5) else 0.74)
    elif E.deco == "halo":  # (a bright ring in the dark)
        lay(p, cut(cx, mid, a * 0.80, b * 0.80, 15), iris_slot, 3.3, 1.0)
        lay(p, cut(cx, mid, a * 0.62, b * 0.62, 13), iris_slot, 3.6, 0.40)
    if kind == "round":
        lay(p, cut(cx, mid + b * 0.04, pa, pb, 11), "dark", "dark")
    elif kind == "slit":
        q = [(cx + pa * math.sin(math.pi * k / 6), mid + pb * math.cos(math.pi * k / 6)) for k in range(7)]
        q += [(cx - pa * math.sin(math.pi * k / 6), mid - pb * math.cos(math.pi * k / 6)) for k in range(1, 6)]
        lay(p, lift([(x, max(low(0) + 0.004, min(up(0) - 0.002, y))) for x, y in q]), "dark", "dark")
    elif kind == "star":
        q = []
        for k in range(10):
            r = 1.0 if k % 2 == 0 else 0.46
            q.append((cx + pa * r * math.sin(math.pi * k / 5), max(low(0), min(up(0), mid + pb * r * math.cos(math.pi * k / 5)))))
        lay(p, lift(q), "dark", "dark")
    elif kind in SIGNS:
        q = SIGNS[kind]
        lay(p, inside([(cx + pa * x, mid + pb * y) for x, y in q]), "dark", "dark")
        if kind == "hex":
            lay(p, inside([(cx + pa * 0.70 * x, mid + pb * 0.70 * y) for x, y in q]), iris_slot, 4.4, 1.0)
            lay(p, inside([(cx + pa * 0.36 * x, mid + pb * 0.36 * y) for x, y in q]), "dark", 4.8)
        elif kind == "flower":
            lay(p, inside(oval(cx, mid, pa * 0.26, pb * 0.26, 8)), iris_slot, 4.4, 1.0)
    elif kind == "rings":
        lay(p, cut(cx, mid, a * 0.62, b * 0.62, 13), "dark", 3.4)
        lay(p, cut(cx, mid, a * 0.50, b * 0.50, 13), iris_slot, 3.8, 0.95)
        lay(p, cut(cx, mid, pa, pb, 9), "dark", 4.2)
    # the lights: from the upper left in both eyes
    hi = min(mid + b * 0.42, up(0) - 0.034)
    if E.shine != "none":
        k = {"two": 1.0, "big": 1.28, "one": 0.72, "spark": 1.1}[E.shine]
        u0, y0 = s * (EU + cx) - a * 0.34, EY + hi
        if E.shine == "spark":
            q = [(u0 + (0.046 if i % 2 == 0 else 0.014) * math.sin(math.pi * i / 4), y0 - 0.006 + (0.056 if i % 2 == 0 else 0.016) * math.cos(math.pi * i / 4)) for i in range(8)]
        else:
            q = oval(u0, y0, 0.030 * k, 0.036 * k, 10, 20)
        lay(p, q, "white", "shine")
        if E.shine != "one":
            lay(p, oval(s * (EU + cx) + a * 0.40, EY + mid - b * 0.44, 0.015 * k, 0.018 * k, 8), "white", "shine")
    if E.deco == "tears":  # (wet: a second light along the bottom)
        lay(p, inside([(cx + a * 0.66 * math.cos(g), mid - b * r * math.sin(g)) for r, gs in ((0.84, np.linspace(0.45, math.pi - 0.45, 7)), (0.60, np.linspace(math.pi - 0.45, 0.45, 7))) for g in gs]), "white", "shine")
    # the upper lashes: a line that thickens toward the outer corner and ends in a flick
    li, lm, lo = E.lash
    th = lambda t: li + (lm - li) * (t + 1) if t < 0 else lm + (lo - lm) * t
    A = [(t * E.w, up(t) - 0.010) for t in TS]
    B = [(t * E.w, up(t) + th(t)) for t in TS]
    A[0], B[0] = (-E.w - 0.004 - E.inner, up(-1) - 0.012), (-E.w * 0.97, up(-0.93) + li * 0.6)
    fx, fy = E.wing
    lay(p, lift(A + [(E.w + 0.004, up(1) - 0.012), (E.w + fx, up(1) + fy)] + B[::-1][1:]), "dark", "lash")
    for k in range(E.hairs):
        t = (0.90, 0.62, 0.34)[k]
        x, y = t * E.w, up(t) + th(t) - 0.012
        l = 0.052 - 0.006 * k
        g = math.radians((28, 46, 62)[k])
        lay(p, lift([(x - 0.014, y), (x + 0.016, y - 0.008), (x + l * math.cos(g), y + l * math.sin(g) + 0.012)]), "dark", "lash")
    for k in range(E.under):  # (lower lashes)
        x = (0.86, 0.58, 0.30)[k] * E.w
        y = low(x / E.w)
        lay(p, lift([(x - 0.010, y + 0.004), (x + 0.012, y + 0.008), (x + 0.026 - 0.006 * k, y - 0.040)]), "dark", "lash")
    if E.low > 0:
        lay(p, stroke(lift([(t * E.w * 0.99, low(t) + 0.001) for t in np.linspace(1 - 1.5 * E.low, 0.99, 7)]), [0.006, 0.010, 0.012, 0.014, 0.016, 0.018, 0.016], None), "dark", "lash")
    if E.fold > 0:
        lay(p, stroke(lift([(t * E.w, up(t) + th(t) + E.fold * (0.8 - 0.25 * t)) for t in np.linspace(-0.62, 0.72, 6)]), 0.011), "line", "line")


def _heart(n=16):
    out = []
    for k in range(n):
        a = 2 * math.pi * k / n
        out.append((math.sin(a) ** 3, (13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a)) / 15))
    return out


# pupils with a sign in them, one across
SIGNS = {
    "heart": _heart(),
    "flower": [((0.62 + 0.38 * math.cos(5 * a)) * math.sin(a), (0.62 + 0.38 * math.cos(5 * a)) * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 31)[:-1]],
    "hex": [(math.sin(math.pi * k / 3), math.cos(math.pi * k / 3)) for k in range(6)],
    "cross": [((1.0 if k % 2 == 0 else 0.24) * math.sin(math.pi * k / 4) * (0.8 if k in (2, 6) else 1), (1.0 if k % 2 == 0 else 0.24) * math.cos(math.pi * k / 4)) for k in range(8)],
    "flame": [(0.0, 1.0), (0.22, 0.45), (0.62, 0.30), (0.70, -0.25), (0.40, -0.80), (0.0, -1.0), (-0.45, -0.78), (-0.72, -0.20), (-0.50, 0.42), (-0.30, 0.10), (-0.12, 0.52)],
}


def eyes(name, mood):
    @piece("fe_%s_%s" % (name, mood), "head", ao=False)
    def _(p):
        for s, slot in ((-1, "iris"), (1, "iris2")):
            eye(p, SHAPES[name], mood, s, slot)


MOODS = ("open", "keen", "glad", "low")
for _n in SHAPES:
    for _m in MOODS:
        eyes(_n, _m)


def arcs(p, s, kind, w=0.030):
    """a closed eye"""
    at = lambda x, y: (s * (EU + x), EY + y)
    if kind == "calm":
        q = [(-0.12, 0.012), (-0.06, -0.030), (0.02, -0.042), (0.09, -0.020), (0.135, 0.022)]
    else:
        q = [(-0.12, -0.030), (-0.07, 0.030), (0.0, 0.052), (0.07, 0.030), (0.125, -0.030)]
    lay(p, stroke([at(*x) for x in bez(q, 3)], [w * 0.5, w * 1.1]), "dark", "lash")
    if kind == "calm":
        for x, y, dx, dy in ((0.10, -0.012, 0.045, -0.030), (0.055, -0.034, 0.030, -0.042)):
            lay(p, [at(x - 0.012, y), at(x + 0.012, y + 0.006), at(x + dx, y + dy)], "dark", "lash")


@piece("fe_shut", "head", ao=False)
def _(p):
    for s in (-1, 1):
        arcs(p, s, "calm")


@piece("fe_happy", "head", ao=False)
def _(p):
    for s in (-1, 1):
        arcs(p, s, "happy", 0.036)


@piece("fe_wince", "head", ao=False)
def _(p):
    for s in (-1, 1):
        at = lambda x, y: (s * (EU + x), EY + y)
        lay(p, stroke([at(0.115, 0.082), at(0.02, 0.030), at(-0.095, 0.0), at(0.02, -0.034), at(0.110, -0.075)], [0.030, 0.034, 0.036, 0.034, 0.028]), "dark", "lash")


# (one eye shut for good, a scar down over it; the other open)
def one_scar(mood):
    @piece("fe_onescar_" + mood, "head", ao=False)
    def _(p):
        eye(p, SHAPES["bold"], mood, -1, "iris")
        arcs(p, 1, "calm", 0.034)
        lay(p, stroke(bez([(0.300, 0.190), (0.272, 0.08), (0.250, -0.05), (0.262, -0.20), (0.285, -0.27)], 3), [0.018, 0.030, 0.034, 0.028, 0.014]), "line", "over")
        for x, y in ((0.284, 0.12), (0.256, -0.12)):
            lay(p, stroke([(x - 0.045, y + 0.012), (x + 0.045, y - 0.008)], 0.018, 0.5), "line", "over")


for _m in MOODS:
    one_scar(_m)


# (the printed ones: two tall dots)
def dots(name, lash):
    @piece(name, "head", ao=False)
    def _(p):
        for s in (-1, 1):
            lay(p, oval(s * 0.165, 0.045, 0.043, 0.113, 16), "dark", "dark")
            for k in range(3 if lash else 0):
                x, y = 0.198 + k * 0.008, 0.135 - k * 0.042
                lay(p, [(s * x, y + 0.012), (s * (x + 0.075), y + 0.040 - k * 0.030), (s * (x + 0.004), y - 0.014)], "dark", "lash")


dots("fe_dot", False)
dots("fe_dotlash", True)

# ── the brows: the right one as you look at it ───────────────────────────────
BY = EY + 0.250


def _clip(poly, c, left):
    out = []
    for k, b in enumerate(poly):
        a = poly[k - 1]
        ia, ib = (a[0] <= c) == left, (b[0] <= c) == left
        if ia != ib:
            t = (c - a[0]) / (b[0] - a[0])
            out.append((c, a[1] + (b[1] - a[1]) * t))
        if ib:
            out.append(b)
    return out


def brow(name, pts, w, extra=None):
    """pts: from the nose out, from the brow's middle; w: how thick along it"""
    @piece("fb_" + name, "head", ao=False)
    def _(p):
        poly = [(EU + 0.012 + x, BY + y) for x, y in stroke(bez(pts, 3), w, None)]
        if extra == "split":
            c = EU + 0.075
            lay(p, _clip(poly, c - 0.013, True), "main", "lash")
            lay(p, _clip(poly, c + 0.013, False), "main", "lash")
        else:
            lay(p, poly, "main", "lash")
        if extra == "hairs":
            for k in range(4):
                x = -0.115 + k * 0.045
                lay(p, [(EU + x, BY + 0.012), (EU + x + 0.034, BY + 0.012), (EU + x + 0.050, BY + 0.052 - 0.004 * k)], "main", "lash")


brow("straight", [(-0.13, 0.0), (-0.02, 0.008), (0.08, 0.008), (0.145, -0.006)], [0.026, 0.034, 0.028, 0.006])
brow("arched", [(-0.13, -0.020), (-0.03, 0.018), (0.07, 0.030), (0.150, -0.012)], [0.022, 0.032, 0.026, 0.005])
brow("thick", [(-0.135, -0.002), (-0.02, 0.012), (0.08, 0.010), (0.150, -0.010)], [0.052, 0.062, 0.050, 0.016])
brow("thin", [(-0.12, -0.008), (-0.02, 0.012), (0.08, 0.014), (0.145, -0.010)], [0.012, 0.018, 0.014, 0.004])
brow("angled", [(-0.135, -0.034), (0.0, 0.004), (0.085, 0.030), (0.150, 0.010)], [0.030, 0.042, 0.032, 0.005])
brow("soft", [(-0.115, 0.004), (-0.03, 0.018), (0.06, 0.008), (0.130, -0.026)], [0.024, 0.036, 0.030, 0.012])
brow("worried", [(-0.125, 0.034), (-0.04, 0.022), (0.06, 0.0), (0.135, -0.030)], [0.030, 0.032, 0.024, 0.006])
brow("bushy", [(-0.14, 0.0), (-0.02, 0.010), (0.08, 0.008), (0.150, -0.012)], [0.056, 0.066, 0.056, 0.020], "hairs")
brow("short", [(-0.075, -0.004), (-0.02, 0.006), (0.04, 0.004), (0.080, -0.002)], [0.044, 0.060, 0.056, 0.036])
brow("slit", [(-0.135, -0.014), (0.0, 0.010), (0.085, 0.024), (0.150, 0.0)], [0.034, 0.044, 0.034, 0.006], "split")
brow("swept", [(-0.13, -0.022), (-0.01, 0.006), (0.09, 0.034), (0.185, 0.050)], [0.020, 0.040, 0.030, 0.003])
brow("flat", [(-0.14, 0.0), (0.0, 0.0), (0.08, 0.0), (0.145, 0.0)], [0.036, 0.038, 0.036, 0.026])
brow("forked", [(-0.13, -0.026), (0.0, 0.002), (0.08, 0.028), (0.165, 0.058)], [0.026, 0.044, 0.034, 0.004])


brow("heavy", [(-0.150, -0.040), (-0.01, 0.004), (0.150, 0.046)], [0.076, 0.082, 0.050])
brow("long", [(-0.13, 0.004), (-0.01, 0.030), (0.11, 0.004), (0.185, -0.085), (0.200, -0.170)], [0.030, 0.044, 0.040, 0.026, 0.004])
brow("wave", [(-0.140, 0.020), (-0.070, -0.012), (0.0, 0.014), (0.070, 0.038), (0.160, 0.004)], [0.012, 0.030, 0.036, 0.026, 0.004])
brow("joined", [(-0.247, -0.030), (-0.15, -0.004), (-0.02, 0.018), (0.08, 0.012), (0.150, -0.020)], [0.040, 0.046, 0.054, 0.044, 0.012])


@piece("fb_dots", "head", ao=False)
def _(p):  # (two soft ovals, high up)
    lay(p, oval(EU - 0.035, BY + 0.062, 0.050, 0.030, 12, -8), "main", "lash")


@piece("fb_double", "head", ao=False)
def _(p):  # (two thin lines, one over the other)
    for dy, w, x1 in ((0.0, 0.024, 0.145), (0.044, 0.016, 0.105)):
        lay(p, stroke([(EU + 0.012 + x, BY + y + dy) for x, y in bez([(-0.115, -0.014), (-0.01, 0.012), (x1, -0.004)], 3)], [w * 0.8, w, w * 0.3], None), "main", "lash")


@piece("fb_flame", "head", ao=False)
def _(p):  # (three tongues, longer toward the temple)
    q = [(-0.135, -0.030), (-0.060, 0.022), (-0.048, 0.004), (0.028, 0.062), (0.040, 0.026), (0.170, 0.110), (0.110, 0.006), (0.030, -0.020), (-0.060, -0.036)]
    lay(p, [(EU + 0.012 + x, BY + y) for x, y in q], "main", "lash")


@piece("fb_ink", "head", ao=False)
def _(p):
    lay(p, [(0.09, 0.185), (0.285, 0.192), (0.285, 0.232), (0.09, 0.228)], "main", "lash")


# ── the mouths ───────────────────────────────────────────────────────────────
MY = -0.318


def mouth(name, ink=(), open_=None, tongue=None, teeth=(), shapes=()):
    """ink: lines (points, width); open_: the outline of an open mouth; tongue: an outline inside;
    teeth: outlines; shapes: (outline, slot, layer, tint)"""
    @piece("fm_" + name, "head", ao=False)
    def _(p):
        k = 1.0 if name.startswith("p_") else 1.18
        y0 = -0.300 if k == 1.0 else MY
        go = lambda q: [(u * k, y0 + y * k) for u, y in q]
        if open_:
            lay(p, go(inset(ccw(open_), -0.013)), "line", 1)
            lay(p, go(open_), "in", "in", 0.42)
        if tongue:
            lay(p, go(tongue), "in", "tongue", 1.0)
        for t in teeth:
            lay(p, go(t), "teeth", 4)
        for q, slot, layer, tint in shapes:
            lay(p, go(q), slot, layer, tint)
        for pts, w in ink:
            lay(p, stroke(go(bez(pts, 4) if len(pts) > 2 else pts), w if hasattr(w, "__len__") else w * (0.5 + 0.5 * k)), "line", 5)


def bowl(w, top, deep, sag=0.0, n=9):
    """an open mouth: its upper lip (sag: how far it hangs in the middle), round below"""
    A = [(w * t, top - sag * (1 - t * t)) for t in np.linspace(-1, 1, n)]
    B = [(w * math.cos(a), top - deep * math.sin(a) ** 0.8) for a in np.linspace(0, math.pi, n)][1:-1]
    return A + B


def row(w, w2, top, low, sag=0.0):
    """the upper teeth: a band under the lip"""
    return [(w * t, top - sag * (1 - t * t)) for t in np.linspace(-1, 1, 7)] + [(w2 * t, low - sag * (1 - t * t)) for t in np.linspace(1, -1, 7)]


W = 0.026
mouth("soft", [([(-0.078, 0.014), (-0.032, -0.008), (0.032, -0.008), (0.078, 0.014)], W + 0.003)])
mouth("line", [([(-0.076, 0.0), (0.0, -0.002), (0.076, 0.0)], W + 0.003)])
mouth("small", [([(-0.040, -0.002), (0.0, 0.004), (0.040, -0.002)], W + 0.003)])
mouth("smile", [([(-0.108, 0.032), (-0.055, -0.010), (0.0, -0.022), (0.055, -0.010), (0.108, 0.032)], W + 0.002), ([(-0.122, 0.020), (-0.100, 0.046)], 0.014), ([(0.122, 0.020), (0.100, 0.046)], 0.014)])
mouth("frown", [([(-0.085, -0.028), (-0.04, 0.006), (0.0, 0.012), (0.04, 0.006), (0.085, -0.028)], W)])
mouth("smirk", [([(-0.080, -0.010), (-0.01, -0.014), (0.05, 0.002), (0.105, 0.042)], [0.018, 0.030, 0.024]), ([(0.100, 0.060), (0.124, 0.030)], 0.014)])
mouth("firm", [([(-0.075, -0.012), (-0.03, 0.002), (0.03, 0.002), (0.075, -0.012)], W + 0.004), ([(-0.022, -0.038), (0.022, -0.038)], 0.012)])
mouth("grin", (), bowl(0.120, 0.034, 0.088, 0.012), oval(0, -0.030, 0.062, 0.016, 12), [row(0.104, 0.094, 0.026, 0.002, 0.010)])
mouth("laugh", (), bowl(0.118, 0.052, 0.150, 0.010), oval(0, -0.062, 0.066, 0.034, 12), [row(0.100, 0.088, 0.044, 0.018, 0.008)])
mouth("shout", (), bowl(0.086, 0.062, 0.176, -0.010), oval(0, -0.082, 0.048, 0.026, 12), [[(-0.066, 0.062), (0.066, 0.062), (0.058, 0.038), (-0.058, 0.038)]])
_T = (-0.090, -0.054, -0.018, 0.018, 0.054)
mouth("grit", (), [(-0.105, 0.020), (-0.05, 0.036), (0.05, 0.036), (0.105, 0.020), (0.112, -0.026), (0.05, -0.040), (-0.05, -0.040), (-0.112, -0.026)], None,
      [[(x + 0.003, 0.028 - abs(x + 0.018) * 0.06), (x + 0.033, 0.028 - abs(x + 0.018) * 0.06), (x + 0.033, 0.002), (x + 0.003, 0.002)] for x in _T]
      + [[(x + 0.003, -0.006), (x + 0.033, -0.006), (x + 0.033, -0.032 + abs(x + 0.018) * 0.06), (x + 0.003, -0.032 + abs(x + 0.018) * 0.06)] for x in _T])
mouth("fang", [([(-0.084, 0.012), (-0.03, -0.008), (0.03, -0.008), (0.084, 0.012)], W)], teeth=[[(0.034, -0.012), (0.062, -0.002), (0.052, -0.048)]])
mouth("fangs", (), bowl(0.104, 0.030, 0.078, 0.008), oval(0, -0.026, 0.050, 0.014, 10), [[(s * 0.040, 0.024), (s * 0.078, 0.026), (s * 0.060, -0.022)] for s in (-1, 1)] + [[(-0.034, 0.022), (0.034, 0.022), (0.030, 0.006), (-0.030, 0.006)]])
mouth("cat", [([(-0.088, 0.018), (-0.046, -0.014), (0.0, 0.012), (0.046, -0.014), (0.088, 0.018)], W)])
mouth("pout", [([(-0.046, -0.016), (-0.020, 0.010), (0.020, 0.010), (0.046, -0.016)], W + 0.002), ([(-0.020, -0.030), (0.020, -0.030)], 0.012)])
mouth("gasp", (), oval(0, -0.012, 0.034, 0.044, 14), oval(0, -0.032, 0.020, 0.014, 10))
mouth("tongue", [([(-0.092, 0.020), (-0.04, -0.008), (0.04, -0.008), (0.092, 0.020)], W)], shapes=[
    ([(0.012, -0.014), (0.066, -0.004), (0.068, -0.040), (0.052, -0.060), (0.030, -0.060), (0.014, -0.044)], "line", 1, 1.0),
    ([(0.022, -0.014), (0.057, -0.006), (0.058, -0.038), (0.047, -0.050), (0.033, -0.050), (0.023, -0.040)], "in", 2, 1.0)])
_LIP = [(-0.070, 0.0), (-0.038, 0.022), (-0.012, 0.026), (0.0, 0.018), (0.012, 0.026), (0.038, 0.022), (0.070, 0.0), (0.034, -0.030), (0.0, -0.036), (-0.034, -0.030)]
mouth("lips", [([(-0.062, 0.0), (-0.02, -0.006), (0.02, -0.006), (0.062, 0.0)], 0.014)], shapes=[(_LIP, "in", 2, 0.80), ([(-0.030, -0.014), (0.030, -0.014), (0.022, -0.024), (-0.022, -0.024)], "in", 3, 1.0)])
mouth("stitched", [([(-0.115, 0.026), (-0.05, -0.006), (0.05, -0.006), (0.115, 0.026)], 0.020)] + [([(x, 0.030 - 0.02 * (1 - abs(x) / 0.1)), (x, -0.012 - 0.018 * (1 - abs(x) / 0.1))], 0.014) for x in (-0.09, -0.045, 0.0, 0.045, 0.09)])
mouth("straw", [([(-0.062, 0.0), (0.0, -0.004), (0.066, 0.004)], W)], shapes=[(stroke([(0.040, -0.002), (0.150, -0.052)], 0.018, 0.8), "teeth", 6, 0.86)])
mouth("open", (), bowl(0.074, 0.022, 0.078, 0.008), oval(0, -0.030, 0.040, 0.016, 10), [row(0.062, 0.054, 0.016, 0.000, 0.006)])
mouth("beam", [([(-0.142, 0.034), (-0.118, 0.056)], 0.014), ([(0.142, 0.034), (0.118, 0.056)], 0.014)], bowl(0.138, 0.040, 0.096, 0.022), None, [row(0.126, 0.104, 0.032, -0.030, 0.022)])
_SH = [-0.105, -0.070, -0.035, 0.0, 0.035, 0.070]
mouth("shark", (), [(-0.130, 0.046), (-0.06, 0.018), (0.06, 0.018), (0.130, 0.046), (0.108, -0.020), (0.05, -0.050), (-0.05, -0.050), (-0.108, -0.020)], None,
      [[(x + 0.002, 0.022 + abs(x + 0.0175) * 0.12), (x + 0.033, 0.022 + abs(x + 0.0175) * 0.12), (x + 0.0175, -0.012)] for x in _SH] + [[(x + 0.0195, -0.040 + abs(x + 0.035) * 0.16), (x + 0.0505, -0.040 + abs(x + 0.035) * 0.16), (x + 0.035, -0.006)] for x in _SH[:-1]])
mouth("bite", [([(-0.080, 0.006), (-0.03, -0.004), (0.03, -0.004), (0.080, 0.012)], W)], teeth=[[(-0.034, -0.012), (-0.002, -0.012), (-0.004, -0.034), (-0.030, -0.034)], [(0.002, -0.012), (0.034, -0.012), (0.030, -0.034), (0.004, -0.034)]], shapes=[([(-0.050, -0.030), (0.050, -0.030), (0.034, -0.052), (-0.034, -0.052)], "in", 2, 0.86)])
mouth("blep", [([(-0.088, 0.018), (-0.046, -0.014), (0.0, 0.012), (0.046, -0.014), (0.088, 0.018)], W)], shapes=[
    ([(-0.028, -0.004), (0.028, -0.004), (0.030, -0.034), (0.016, -0.054), (-0.016, -0.054), (-0.030, -0.034)], "line", 1, 1.0),
    ([(-0.018, -0.004), (0.018, -0.004), (0.020, -0.032), (0.010, -0.044), (-0.010, -0.044), (-0.020, -0.032)], "in", 2, 1.0)])
mouth("gum", (), None, shapes=[
    (oval(0.0, -0.012, 0.098, 0.094, 18), "in", 5, lambda u, y: 0.80 if (u * u + (y - MY + 0.014) ** 2) > 0.0098 else 1.0),
    (oval(-0.036, 0.030, 0.020, 0.014, 8, 35), "teeth", 6, 1.0)])
mouth("lolly", [([(-0.062, 0.004), (0.0, -0.004), (0.050, 0.004)], W)], shapes=[
    (stroke([(0.044, 0.000), (0.158, -0.040)], 0.016, 1), "teeth", 6, 0.92),
    (oval(0.186, -0.050, 0.046, 0.046, 14), "in", 7, 0.92), (oval(0.172, -0.034, 0.013, 0.010, 7), "teeth", 8, 1.0)])
mouth("whistle", (), oval(0.0, -0.004, 0.030, 0.026, 12), None, shapes=[(oval(0.0, -0.004, 0.056, 0.048, 14), "in", 0.6, 0.74)])
# (the printed ones, in ink)
mouth("p_smile", [([(-0.17, 0.085), (-0.09, 0.010), (0, -0.012), (0.09, 0.010), (0.17, 0.085)], 0.030)])
mouth("p_calm", [([(-0.10, 0.075), (0.10, 0.075)], 0.030)])
mouth("p_smirk", [([(-0.11, 0.075), (0.0, 0.080), (0.06, 0.100), (0.11, 0.140)], 0.030)])
mouth("p_lash", [([(-0.13, 0.085), (-0.06, 0.028), (0, 0.014), (0.06, 0.028), (0.13, 0.085)], 0.030)])
mouth("p_stern", [([(-0.13, 0.060), (-0.06, 0.100), (0, 0.110), (0.06, 0.100), (0.13, 0.060)], 0.030)])
mouth("p_grin", (), bowl(0.165, 0.090, 0.110, 0.0), None, [[(-0.150, 0.082), (0.150, 0.082), (0.138, 0.048), (-0.138, 0.048)]])


# ── the noses: a little shade, never an outline ──────────────────────────────
def nose(name, lines=(), light=(), fill=()):
    @piece("fn_" + name, "head", ao=False)
    def _(p):
        for q in fill:
            lay(p, q, "line", 5)
        for pts, w in lines:
            lay(p, stroke(bez(pts, 3) if len(pts) > 2 else pts, w), "line", "line")
        for q in light:
            lay(p, q, "light", "line")


nose("soft", [([(-0.030, -0.182), (0.0, -0.194), (0.030, -0.182)], 0.015)])
nose("button", [([(-0.036, -0.168), (-0.018, -0.196), (0.018, -0.196), (0.036, -0.168)], 0.015)], [oval(0.0, -0.158, 0.015, 0.011, 8)])
nose("straight", [([(0.030, -0.045), (0.034, -0.120), (0.044, -0.176)], [0.006, 0.013, 0.016]), ([(0.044, -0.180), (0.010, -0.194), (-0.016, -0.188)], [0.016, 0.014, 0.006])])
nose("long", [([(0.042, 0.070), (0.028, -0.010), (0.032, -0.130), (0.050, -0.200)], [0.006, 0.014, 0.015, 0.018]), ([(0.050, -0.204), (0.004, -0.222), (-0.034, -0.206)], [0.018, 0.016, 0.008])], [stroke([(-0.004, -0.030), (-0.002, -0.150)], [0.006, 0.013])])
nose("wide", [([(-0.062, -0.166), (-0.058, -0.192), (-0.026, -0.190)], 0.015), ([(0.062, -0.166), (0.058, -0.192), (0.026, -0.190)], 0.015), ([(-0.020, -0.200), (0.020, -0.200)], 0.011)])
nose("sharp", fill=[[(0.004, -0.040), (0.050, -0.186), (0.0, -0.196)]])
nose("snub", [([(-0.024, -0.176), (-0.016, -0.184)], 0.017), ([(0.024, -0.176), (0.016, -0.184)], 0.017)], [stroke([(-0.026, -0.150), (0.0, -0.143), (0.026, -0.150)], 0.010)])


# ── marks ────────────────────────────────────────────────────────────────────
def mark(name):
    def deco(fn):
        @piece("fk_" + name, "head", ao=False)
        def _(p):
            fn(lambda poly, slot="main", layer="mark", tint=None: lay(p, poly, slot, layer, tint))

        return fn

    return deco


def scar(put, pts, w, cross=()):
    """a healed cut: dark at the edges, paler along the middle, with its stitches"""
    q = bez(pts, 3) if len(pts) > 2 else pts
    n = len(q)
    w *= 1.25
    ws = [w * (0.35 + 0.65 * math.sin(math.pi * (k + 0.6) / (n + 0.2))) for k in range(n)]
    put(stroke(q, ws))
    put(stroke(q, [x * 0.28 for x in ws]), "light", "over")
    for u, y, a in cross:
        c, s = math.cos(math.radians(a)) * 0.034, math.sin(math.radians(a)) * 0.034
        put(stroke([(u - c, y - s), (u + c, y + s)], 0.013, 0.6))


mark("scar_eye")(lambda put: scar(put, [(0.295, 0.215), (0.265, 0.09), (0.245, -0.05), (0.265, -0.24)], 0.034, [(0.278, 0.150, 8), (0.254, -0.155, -6)]))
mark("scar_cheek")(lambda put: scar(put, [(-0.36, -0.115), (-0.29, -0.175), (-0.235, -0.245)], 0.034, [(-0.31, -0.155, 50), (-0.262, -0.212, 50)]))
mark("scar_nose")(lambda put: scar(put, [(-0.20, -0.115), (-0.06, -0.135), (0.08, -0.140), (0.20, -0.122)], 0.030, [(-0.08, -0.134, 90), (0.06, -0.140, 90)]))
mark("scar_lip")(lambda put: scar(put, [(0.095, -0.215), (0.070, -0.300), (0.062, -0.385)], 0.028))
mark("scar_jaw")(lambda put: scar(put, [(-0.34, -0.235), (-0.20, -0.330), (-0.06, -0.395)], 0.032, [(-0.26, -0.29, 60), (-0.15, -0.355, 60)]))


@mark("scar_cross")
def _(put):
    # (bent through its middle, so that it lies on the cheek's curve and doesn't cut under it)
    scar(put, [(0.200, -0.110), (0.275, -0.185), (0.345, -0.255)], 0.036)
    scar(put, [(0.350, -0.120), (0.280, -0.180), (0.205, -0.250)], 0.036)


@mark("claw")
def _(put):
    for k in range(3):
        x = -0.375 + k * 0.075
        scar(put, [(x + 0.055, 0.045 - k * 0.055), (x + 0.012, -0.11), (x - 0.010, -0.255 + k * 0.02)], 0.030)


@mark("burn")
def _(put):
    put([(-0.46, 0.14), (-0.40, 0.10), (-0.37, 0.02), (-0.385, -0.06), (-0.33, -0.125), (-0.29, -0.20), (-0.30, -0.28), (-0.37, -0.34), (-0.46, -0.32), (-0.52, -0.2), (-0.53, 0.0)])
    put(oval(-0.43, -0.03, 0.045, 0.075, 8, 15), "light", "over")
    put(oval(-0.385, -0.225, 0.050, 0.055, 8, 40), "light", "over")


@mark("freckles")
def _(put):
    for k, (u, y) in enumerate([(-0.30, -0.165), (-0.255, -0.185), (-0.21, -0.165), (-0.165, -0.190), (-0.235, -0.215), (-0.06, -0.150), (0.0, -0.165), (0.06, -0.150), (0.165, -0.190), (0.21, -0.165), (0.255, -0.185), (0.30, -0.165), (0.235, -0.215)]):
        put(oval(u, y, 0.0145 + 0.004 * (k % 3), 0.014 + 0.003 * (k % 2), 7))


mark("beauty")(lambda put: put(oval(0.165, -0.225, 0.016, 0.017, 9)))


@mark("mole_eye")
def _(put):
    put(oval(-0.295, -0.180, 0.014, 0.015, 9))
    put(oval(-0.262, -0.198, 0.009, 0.010, 8))


@mark("blush")
def _(put):
    for s in (-1, 1):
        put(oval(s * 0.315, -0.195, 0.085, 0.040, 12))
        for k in (-1, 0, 1):
            put(stroke([(s * 0.315 + k * 0.040 - 0.010, -0.215), (s * 0.315 + k * 0.040 + 0.010, -0.177)], 0.011), "light", "over")


@mark("dark_circles")
def _(put):
    for s in (-1, 1):
        put([(s * (EU + x), EY - 0.140 - 0.018 * (1 - (x / 0.12) ** 2)) for x in np.linspace(-0.115, 0.115, 7)] + [(s * (EU + x), EY - 0.140 - 0.062 * (1 - (x / 0.12) ** 2)) for x in np.linspace(0.105, -0.105, 7)])


@mark("war_paint")
def _(put):
    for s in (-1, 1):
        put([(s * 0.17, -0.180), (s * 0.40, -0.140), (s * 0.41, -0.185), (s * 0.18, -0.222)])
        put([(s * 0.19, -0.245), (s * 0.39, -0.212), (s * 0.385, -0.250), (s * 0.20, -0.280)])


@mark("war_hand")
def _(put):  # (a painted hand laid over the mouth and the cheek)
    put(oval(0.02, -0.275, 0.125, 0.085, 12))
    for a, l in ((158, 0.17), (176, 0.16), (196, 0.13), (38, 0.17)):
        r = math.radians(a)
        x, y = 0.02 + 0.10 * math.cos(r), -0.275 + 0.06 * math.sin(r)
        put(stroke([(x, y), (x + l * 0.6 * math.cos(r), y + l * 0.6 * math.sin(r)), (x + l * math.cos(r), y + l * math.sin(r))], [0.05, 0.048, 0.034], 0.7))


@mark("war_fangs")
def _(put):  # (two fangs painted under the eyes, a bar on the nose)
    for s in (-1, 1):
        put([(s * 0.165, -0.175), (s * 0.275, -0.175), (s * 0.232, -0.330)])
    put([(-0.055, -0.100), (0.055, -0.100), (0.055, -0.135), (-0.055, -0.135)])


@mark("war_mask")
def _(put):  # (a band of paint across the eyes, under them, ragged below)
    top = [(u, EY + 0.165 - 0.02 * abs(u)) for u in np.linspace(-0.50, 0.50, 13)]
    bot = [(u, EY - 0.170 - (0.050 if k % 2 else 0.0)) for k, u in enumerate(np.linspace(0.50, -0.50, 17))]
    put(top + bot, "main", 0.2)


@mark("tear")
def _(put):
    put([(-EU, -0.170), (-EU + 0.026, -0.225), (-EU + 0.018, -0.252), (-EU, -0.262), (-EU - 0.018, -0.252), (-EU - 0.026, -0.225)])
    put(oval(-EU - 0.008, -0.236, 0.007, 0.010, 7), "light", "over")


@mark("tear_lines")
def _(put):
    for s in (-1, 1):
        put(stroke([(s * EU, EY - 0.140), (s * (EU + 0.008), -0.26), (s * (EU - 0.004), -0.40)], [0.044, 0.034, 0.014]))


@mark("star")
def _(put):
    put([(-0.305 + (0.052 if k % 2 == 0 else 0.022) * math.sin(math.pi * k / 5), -0.215 + (0.052 if k % 2 == 0 else 0.022) * math.cos(math.pi * k / 5)) for k in range(10)])


@mark("heart")
def _(put):
    q = []
    for k in range(18):
        t = 2 * math.pi * k / 18
        q.append((0.305 + 0.0028 * 16 * math.sin(t) ** 3, -0.205 + 0.0028 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))))
    put(q)


@mark("plasters")
def _(put):  # (two plasters crossed over the brow, one on the cheek)
    def strip(u, y, l, a):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        return [(u + x * c - z * s, y + x * s + z * c) for x, z in ((-l, -0.026), (l, -0.026), (l + 0.016, 0.0), (l, 0.026), (-l, 0.026), (-l - 0.016, 0.0))]
    for u, y, a in ((0.315, 0.215, 32), (0.315, 0.215, -32), (-0.32, -0.225, 24)):
        put(strip(u, y, 0.066, a), "main", "over" if a < 0 else "mark")
        put(strip(u, y, 0.016, a), "light", 9)


@mark("clan_lines")
def _(put):
    for s in (-1, 1):
        put(stroke([(s * 0.47, 0.03), (s * 0.40, -0.03), (s * 0.385, -0.15), (s * 0.33, -0.25)], [0.030, 0.034, 0.030, 0.012]))
        put(stroke([(s * 0.50, -0.09), (s * 0.45, -0.16), (s * 0.42, -0.26)], [0.026, 0.028, 0.010]))
    put([(0, 0.40), (0.026, 0.345), (0, 0.275), (-0.026, 0.345)])


@mark("mana_veins")
def _(put):
    for s in (-1, 1):
        for q, w in (([(0.30, -0.165), (0.325, -0.24), (0.300, -0.32), (0.325, -0.40)], 0.020), ([(0.322, -0.235), (0.380, -0.275), (0.390, -0.34)], 0.015), ([(0.355, -0.120), (0.430, -0.165), (0.470, -0.25)], 0.017), ([(0.375, 0.05), (0.445, 0.11), (0.450, 0.20)], 0.015)):
            put(stroke([(s * u, y) for u, y in q], w), "glow", "over")


@mark("crack")
def _(put):  # (the skin split, light under it)
    for q, w in (([(-0.42, 0.24), (-0.36, 0.13), (-0.40, 0.02), (-0.33, -0.10), (-0.37, -0.22), (-0.30, -0.36)], 0.026), ([(-0.33, -0.10), (-0.24, -0.185)], 0.018), ([(-0.40, 0.02), (-0.47, -0.05)], 0.016), ([(-0.36, 0.13), (-0.28, 0.20)], 0.014)):
        put(stroke(q, w * 1.5))
        put(stroke(q, w * 0.7), "glow", "over")


@mark("nose_plaster")
def _(put):  # (a plaster over the bridge of the nose)
    put([(-0.105, -0.142), (-0.092, -0.108), (0.092, -0.108), (0.105, -0.142), (0.092, -0.172), (-0.092, -0.172)])
    put([(-0.034, -0.112), (0.034, -0.112), (0.034, -0.168), (-0.034, -0.168)], "light", 9)


@mark("whiskers")
def _(put):
    for s in (-1, 1):
        for y, dy in ((-0.150, 0.018), (-0.205, -0.004), (-0.258, -0.028)):
            put(stroke([(s * 0.265, y), (s * 0.425, y + dy)], [0.020, 0.012], 0.4))


@mark("tiger")
def _(put):  # (stripes from the jaw and the temple, pointed)
    for s in (-1, 1):
        for q in ([(0.520, -0.100), (0.505, -0.150), (0.330, -0.140)], [(0.500, -0.190), (0.480, -0.240), (0.290, -0.205)], [(0.455, -0.280), (0.425, -0.325), (0.265, -0.272)], [(0.500, 0.235), (0.450, 0.290), (0.350, 0.205)]):
            put([(s * u, y) for u, y in q])


@mark("moon")
def _(put):  # (a crescent on the brow)
    c = (0.0, 0.300)
    out = [(c[0] + 0.056 * math.cos(a), c[1] + 0.056 * math.sin(a)) for a in np.linspace(math.radians(-55), math.radians(-305), 11)]
    inn = [(c[0] + 0.022 + 0.044 * math.cos(a), c[1] + 0.044 * math.sin(a)) for a in np.linspace(math.radians(-292), math.radians(-68), 9)]
    put(out + inn)


@mark("gem")
def _(put):  # (a cut stone on the brow, two little ones beside it)
    put([(0.0, 0.352), (0.032, 0.296), (0.0, 0.236), (-0.032, 0.296)])
    put([(0.0, 0.340), (0.0, 0.250), (-0.022, 0.296)], "light", "over")
    for s in (-1, 1):
        put(oval(s * 0.064, 0.306, 0.013, 0.013, 8), "main", "mark", 0.85)


@mark("lightning")
def _(put):  # (a forked scar from the brow to the cheek)
    scar(put, [(-0.330, 0.330), (-0.255, 0.215)], 0.030)
    scar(put, [(-0.262, 0.222), (-0.330, 0.150)], 0.026)
    scar(put, [(-0.322, 0.156), (-0.270, 0.040), (-0.300, -0.130), (-0.262, -0.250)], 0.030)
    scar(put, [(-0.296, -0.120), (-0.372, -0.205)], 0.022)


@mark("half_paint")
def _(put):  # (one side of the face painted, its edge drawn down the nose)
    edge = [(0.0, 0.300), (0.018, 0.120), (0.0, -0.060), (0.022, -0.215), (0.0, -0.262)]
    e = bez(edge, 3)
    put(e + [(0.18, -0.285), (0.36, -0.255), (0.50, -0.150), (0.53, 0.050), (0.49, 0.220), (0.36, 0.310), (0.18, 0.325)], "main", 0.4)
    put(stroke([(0.10, -0.225), (0.24, -0.215), (0.36, -0.170)], [0.008, 0.016, 0.006]), "light", 0.8)


@mark("glitter")
def _(put):  # (little sparks under the eyes)
    for s in (-1, 1):
        for u, y, r in ((0.175, -0.212, 0.022), (0.245, -0.232, 0.030), (0.318, -0.208, 0.024), (0.375, -0.160, 0.016)):
            put([(s * u + (r if k % 2 == 0 else r * 0.32) * math.sin(math.pi * k / 4), y + (r if k % 2 == 0 else r * 0.32) * math.cos(math.pi * k / 4)) for k in range(8)], "light")


@mark("scales")
def _(put):  # (scales over the temples and the cheekbones)
    for s in (-1, 1):
        for i, (u, y) in enumerate(((0.440, 0.140), (0.475, 0.070), (0.440, 0.000), (0.478, -0.070), (0.440, -0.140), (0.400, -0.205), (0.400, 0.205), (0.475, 0.205))):
            q = [(u - 0.036, y + 0.004), (u - 0.018, y + 0.034), (u + 0.018, y + 0.034), (u + 0.036, y + 0.004), (u, y - 0.040)]
            put([(s * a, b) for a, b in q], "main", "mark", 1.0 if i % 2 else 0.8)


@mark("runes")
def _(put):  # (written light: a mark on the brow, a column on each cheek)
    for q in ([(-0.044, 0.252), (0.0, 0.338), (0.044, 0.252)], [(-0.030, 0.280), (0.030, 0.280)]):
        put(stroke(q, 0.015, 0.8), "glow", "over")
    for s in (-1, 1):
        for q in ([(0.350, -0.140), (0.350, -0.300)], [(0.350, -0.165), (0.395, -0.195)], [(0.350, -0.215), (0.305, -0.245)], [(0.350, -0.265), (0.395, -0.290)]):
            put(stroke([(s * u, y) for u, y in q], 0.014, 0.8), "glow", "over")


@mark("third_eye")
def _(put):  # (a third eye, upright, on the brow)
    q = [(0.050 * math.sin(a) * abs(math.sin(a)) ** 0.2, 0.290 + 0.074 * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 17)[:-1]]
    put(q, "light", "mark")
    put(oval(0.0, 0.290, 0.027, 0.034, 12), "glow", "over")
    put(oval(0.0, 0.290, 0.010, 0.022, 8), "main", 9)
    put(stroke(q[-6:] + q[:1] + q[1:6], [0.004, 0.012, 0.012, 0.012, 0.004], None), "main", 9)
