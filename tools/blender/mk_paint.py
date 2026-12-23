"""MONSTER KIT, QUICK PICTURES: wk_quick's painter with its loop in C (mk_paint.c, built on first use
beside the temporary files), so a sheet of thirty monsters takes seconds."""
import ctypes
import os
import subprocess
import tempfile

import numpy as np
from PIL import Image, ImageFilter

import wk_quick as Q
from wk_quick import KEY, lin, srgb, view

HERE = os.path.dirname(os.path.abspath(__file__))
_L = None


def lib():
    global _L
    if _L is None:
        src = os.path.join(HERE, "mk_paint.c")
        so = os.path.join(tempfile.gettempdir(), "mk_paint_%d.so" % int(os.path.getmtime(src)))
        if not os.path.exists(so):
            subprocess.check_call(["cc", "-O2", "-shared", "-fPIC", "-o", so + ".t", src, "-lm"])
            os.replace(so + ".t", so)
        _L = ctypes.CDLL(so)
    return _L


KIND = {"Neon": 1, "Metal": 2}


def tri(shapes):
    """[(3x3xn points, n colours, kinds)] flattened"""
    P, C, K = [], [], []
    for v, f, t, rgb, mat in shapes:
        v = np.asarray(v, float)
        base = np.array(rgb, float) / 255
        for i, q in enumerate(f):
            x = 1.0 if t is None or t[i] is None else t[i]
            x = np.array(x if isinstance(x, (tuple, list, np.ndarray)) else (x,) * 3, float)
            for j in range(1, len(q) - 1):
                P.append((v[q[0]], v[q[j]], v[q[j + 1]]))
                C.append(base * x)
                K.append(KIND.get(mat, 0))
    return np.array(P).reshape(-1, 3, 3), lin(np.array(C).reshape(-1, 3)), np.array(K, np.int32)


def paint(shapes, w, h, scale, centre, rot=None, ss=2, bg=None, ground=None):
    W, H = w * ss, h * ss
    k = W / scale
    P, C, K = shapes if isinstance(shapes, tuple) else tri(shapes)
    R = np.eye(3) if rot is None else rot
    p = (P - np.asarray(centre, float)) @ R.T
    n = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
    l = np.linalg.norm(n, axis=1)
    ok = l > 1e-12
    p, n, C, K = p[ok], n[ok] / l[ok][:, None], C[ok], K[ok]
    q = np.stack([p[..., 0] * k + W / 2, H / 2 - p[..., 1] * k, p[..., 2] * k], -1).reshape(-1, 9).copy()
    zb, col, glow = np.full(W * H, -1e9), np.zeros(W * H * 3), np.zeros(W * H * 3)
    d = lambda a: np.ascontiguousarray(a, np.float64).ctypes.data_as(ctypes.POINTER(ctypes.c_double))  # noqa: E731
    keep = [q, np.ascontiguousarray(n), np.ascontiguousarray(C), np.ascontiguousarray(K), np.ascontiguousarray(KEY, np.float64)]
    D = ctypes.POINTER(ctypes.c_double)
    L = lib()
    L.paint(len(q), keep[0].ctypes.data_as(D), keep[1].ctypes.data_as(D), keep[2].ctypes.data_as(D), keep[3].ctypes.data_as(ctypes.POINTER(ctypes.c_int)), W, H, zb.ctypes.data_as(D), col.ctypes.data_as(D), glow.ctypes.data_as(D), keep[4].ctypes.data_as(D))
    L.shade(W, H, zb.ctypes.data_as(D), col.ctypes.data_as(D), glow.ctypes.data_as(D), ctypes.c_double(0.16 * k))
    hit = (zb > -1e8).reshape(H, W)
    col, glow = col.reshape(H, W, 3), glow.reshape(H, W, 3)
    img = np.where(hit[..., None], col, lin(Q.BG if bg is None else np.array(bg) / 255))
    im = Image.fromarray((np.clip(srgb(np.clip(img, 0, 1)), 0, 1) * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS)
    if glow.max() > 0:
        gi = Image.fromarray((np.clip(srgb(np.clip(glow, 0, 1)), 0, 1) * 255).astype(np.uint8)).resize((w, h), Image.BILINEAR)
        b = np.asarray(gi.filter(ImageFilter.GaussianBlur(float(max(2, 0.07 * w / scale)))), float) / 255
        a = np.asarray(im, float) / 255
        im = Image.fromarray((np.clip(1 - (1 - a) * (1 - b * 0.45), 0, 1) * 255).astype(np.uint8))
    return im


def auto(shapes, w, h=None, az=0, el=0, pad=1.08, **kw):
    R = view(az, el)
    T = tri(shapes)
    p = T[0].reshape(-1, 3) @ R.T
    lo, hi = p.min(0), p.max(0)
    sw, sh = (hi[0] - lo[0]) * pad, (hi[1] - lo[1]) * pad
    if h is None:
        h = int(max(w * 0.2, min(w * 1.6, w * sh / sw)))
    return paint(T, w, h, max(sw, sh * w / h), R.T @ ((lo + hi) / 2), R, **kw)


def _dirs():
    """64 directions, the same on both sides (a mirrored piece loses the same faces)"""
    out = []
    for i in range(32):
        y = 1 - 2 * (i + 0.5) / 32
        a = i * 2.39996323
        r = (1 - y * y) ** 0.5
        x, z = abs(np.cos(a)) * r + 0.013, np.sin(a) * r
        out += [(x, y, z), (-x, y, z)]
    return np.array(out)


DIRS = _dirs()


def seen(g, occ):
    """for each face of g: can it be seen from anywhere, with occ (G's, g among them) in the way?"""
    I, D = ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_double)

    def tris(q):
        V = np.array(q.v, float)
        k = [0]
        T = []
        for f in q.f:
            T += [(f[0], f[j], f[j + 1]) for j in range(1, len(f) - 1)]
            k.append(len(T))
        return V[np.array(T, int)].reshape(-1, 9), np.array(k, np.int32)

    P, tf = tris(g)
    N = np.cross(P[:, 3:6] - P[:, :3], P[:, 6:9] - P[:, :3])
    N = np.ascontiguousarray(N / np.maximum(np.linalg.norm(N, axis=1), 1e-12)[:, None])
    O = np.ascontiguousarray(np.concatenate([tris(o)[0] for o in occ]))
    P = np.ascontiguousarray(P)
    out = np.zeros(len(g.f), np.int32)
    lib().seen(len(g.f), tf.ctypes.data_as(I), P.ctypes.data_as(D), N.ctypes.data_as(D), len(O), O.ctypes.data_as(D), len(DIRS), DIRS.ctypes.data_as(D), out.ctypes.data_as(I))
    return out
