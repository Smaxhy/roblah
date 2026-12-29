"""
WEAPON KIT, QUICK PICTURES: a small z-buffer painter in numpy (no Blender render), for looking while
modelling. Flat facets, the painted tones, a key light, a sky, a soft contact shade, and a bloom
round what glows. shapes: [(verts Nx3 in picture space (x right, y up, z to the eye), faces, tones,
(r, g, b), material)].
"""

import math

import numpy as np
from PIL import Image, ImageFilter

BG = np.array([211, 214, 228], float) / 255
KEY = np.array([-0.42, 0.62, 0.66])
KEY /= np.linalg.norm(KEY)


def srgb(x):
    return np.where(x <= 0.0031308, x * 12.92, 1.055 * np.maximum(x, 1e-9) ** (1 / 2.4) - 0.055)


def lin(x):
    x = np.asarray(x, float)
    return np.where(x <= 0.04045, x / 12.92, ((x + 0.055) / 1.055) ** 2.4)


def view(az=0, el=0):
    a, e = math.radians(az), math.radians(el)
    ry = np.array([[math.cos(a), 0, -math.sin(a)], [0, 1, 0], [math.sin(a), 0, math.cos(a)]])
    rx = np.array([[1, 0, 0], [0, math.cos(e), -math.sin(e)], [0, math.sin(e), math.cos(e)]])
    return rx @ ry


def paint(shapes, w, h, scale, centre, rot=None, ss=2, bg=None):
    """scale: studs across the picture's width"""
    W, H = w * ss, h * ss
    k = W / scale
    zb = np.full((H, W), -1e9)
    col = np.zeros((H, W, 3))
    glow = np.zeros((H, W, 3))
    nz = np.zeros((H, W, 3))
    hit = np.zeros((H, W), bool)
    R = np.eye(3) if rot is None else rot
    c = np.asarray(centre, float)
    for v, f, t, rgb, mat in shapes:
        p = (np.asarray(v, float) - c) @ R.T
        sx, sy = p[:, 0] * k + W / 2, H / 2 - p[:, 1] * k
        base = lin(np.array(rgb) / 255)
        neon = mat == "Neon"
        metal = 0.5 if mat == "Metal" else 0.22
        for i, q in enumerate(f):
            tone = t[i] if t is not None else 1.0
            tone = lin(np.array(tone if isinstance(tone, (tuple, list, np.ndarray)) else (1 if tone is None else tone,) * 3, float))
            for j in range(1, len(q) - 1):
                a, b, d = q[0], q[j], q[j + 1]
                e1, e2 = p[b] - p[a], p[d] - p[a]
                n = np.cross(e1, e2)
                l = np.linalg.norm(n)
                if l < 1e-12 or n[2] <= 0:
                    continue
                n = n / l
                x0, x1 = int(max(0, math.floor(min(sx[a], sx[b], sx[d])))), int(min(W - 1, math.ceil(max(sx[a], sx[b], sx[d]))))
                y0, y1 = int(max(0, math.floor(min(sy[a], sy[b], sy[d])))), int(min(H - 1, math.ceil(max(sy[a], sy[b], sy[d]))))
                if x1 < x0 or y1 < y0:
                    continue
                X, Y = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
                D = (sx[b] - sx[a]) * (sy[d] - sy[a]) - (sx[d] - sx[a]) * (sy[b] - sy[a])
                if abs(D) < 1e-9:
                    continue
                u = ((X - sx[a]) * (sy[d] - sy[a]) - (sx[d] - sx[a]) * (Y - sy[a])) / D
                w2 = ((sx[b] - sx[a]) * (Y - sy[a]) - (X - sx[a]) * (sy[b] - sy[a])) / D
                m = (u >= -1e-6) & (w2 >= -1e-6) & (u + w2 <= 1 + 1e-6)
                if not m.any():
                    continue
                Z = p[a][2] + u * e1[2] + w2 * e2[2]
                sub = zb[y0:y1 + 1, x0:x1 + 1]
                m &= Z > sub
                if not m.any():
                    continue
                sub[m] = Z[m]
                if neon:
                    cc = np.minimum(1.0, base * tone * 1.15 + 0.03)
                    g = base * tone
                else:
                    diff = max(0.0, float(n @ KEY))
                    sky = 0.5 + 0.5 * n[1]
                    hv = KEY + np.array([0, 0, 1.0])
                    hv /= np.linalg.norm(hv)
                    spec = max(0.0, float(n @ hv)) ** 14 * metal * 0.45
                    cc = base * tone * (0.36 + 0.24 * sky + 0.78 * diff) + spec
                    g = np.zeros(3)
                col[y0:y1 + 1, x0:x1 + 1][m] = cc
                glow[y0:y1 + 1, x0:x1 + 1][m] = g
                hit[y0:y1 + 1, x0:x1 + 1][m] = True
    # a contact shade: darker where the depth round it is nearer
    zi = np.where(hit, zb, -50.0)
    far = 50.0
    z8 = Image.fromarray(((np.clip(zi - zi[hit].min() if hit.any() else zi, -1, far) + 1) / (far + 1) * 65535).astype(np.uint16).astype(np.int32), "I").convert("F")
    bl = np.asarray(z8.filter(ImageFilter.BoxBlur(max(2, int(0.05 * k))))) if False else None
    img = np.where(hit[..., None], col, lin(BG if bg is None else np.array(bg) / 255))
    im = Image.fromarray((np.clip(srgb(np.clip(img, 0, 1)), 0, 1) * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS)
    if glow.max() > 0:
        gi = Image.fromarray((np.clip(srgb(np.clip(glow, 0, 1)), 0, 1) * 255).astype(np.uint8)).resize((w, h), Image.BILINEAR)
        b = np.asarray(gi.filter(ImageFilter.GaussianBlur(float(max(2, 0.07 * w / scale)))), float) / 255
        a = np.asarray(im, float) / 255
        im = Image.fromarray((np.clip(1 - (1 - a) * (1 - b * 0.45), 0, 1) * 255).astype(np.uint8))
    return im


def fit(shapes, rot):
    lo, hi = np.full(3, 1e9), np.full(3, -1e9)
    for s in shapes:
        p = np.asarray(s[0], float) @ rot.T
        lo, hi = np.minimum(lo, p.min(0)), np.maximum(hi, p.max(0))
    return lo, hi


def auto(shapes, w, h=None, az=0, el=0, pad=1.08, **kw):
    R = view(az, el)
    lo, hi = fit(shapes, R)
    sw, sh = (hi[0] - lo[0]) * pad, (hi[1] - lo[1]) * pad
    if h is None:
        h = int(max(w * 0.2, min(w * 1.6, w * sh / sw)))
    scale = max(sw, sh * w / h)
    return paint(shapes, w, h, scale, R.T @ ((lo + hi) / 2), R, **kw)
