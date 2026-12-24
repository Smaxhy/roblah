"""The haircuts as Hunter/Garb.shape builds them (their creased normals, their paint, a second
colour), for the pictures drawn offline (quick.py, shot.py)."""
import os
import pickle

import numpy as np

CACHE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "hair.pickle")
CREASE = 0.62
_all, _made = None, {}


def tint_at(mode, P, y0, y1, tip, streak):  # (Garb.tintAt)
    x, y, z = P.T
    return {
        "tips": lambda: tip,
        "streaks": lambda: streak,
        "fade": lambda: np.clip((y0 + (y1 - y0) * 0.62 - y) / max(0.1, (y1 - y0) * 0.42), 0, 1),
        "front": lambda: ((z < -0.30) & (abs(x) > 0.24) & (y < 0.5)) * 1.0,
        "half": lambda: (x > 0) * 1.0,
        "crown": lambda: np.clip((y - 0.42) / 0.16, 0, 1),
    }.get(mode, lambda: x * 0)()


def corners(role):
    """-> the corners' places in the unit box, their normals, the cut's paint (shade, tip, streak), itself"""
    global _all
    if role not in _made:
        if _all is None:
            _all = pickle.load(open(CACHE, "rb"))
        e = _all[role]
        T = e["tri"]
        U = e["g"] / 4095.0 - 0.5
        W = U * e["size"]
        A = W[T]
        F = np.cross(A[:, 1] - A[:, 0], A[:, 2] - A[:, 0])
        n = F / (np.linalg.norm(F, axis=1, keepdims=True) + 1e-12)
        _, at = np.unique(e["g"], axis=0, return_inverse=True)
        at = at.reshape(-1)
        round_ = [[] for _ in range(at.max() + 1)]
        for f, t in enumerate(T):
            for i in t:
                round_[at[i]].append(f)
        N = np.zeros((len(T), 3, 3))
        for f, t in enumerate(T):
            for k, i in enumerate(t):
                fs = np.array(round_[at[i]])
                fs = fs[n[fs] @ n[f] > CREASE]
                N[f, k] = F[fs].sum(0) if len(fs) else n[f]
        N /= np.linalg.norm(N, axis=2, keepdims=True) + 1e-12
        _made[role] = (U[T], N, e["paint"][T] / 255.0, e)
    return _made[role]


def picture(role, tint, base):
    """-> places, normals, colours (0..1, as Roblox has them) and whether they hold the hair's own colour"""
    U, N, paint, e = corners(role)
    k = paint[..., :1]
    if not tint:
        return U, N, np.repeat(k, 3, 2), False
    mode, c = tint.split(";")
    second = np.array([int(c[i : i + 2], 16) / 255 for i in (0, 2, 4)])
    P = (U * e["size"] + e["mid"]).reshape(-1, 3)
    y0, y1 = e["mid"][1] - e["size"][1] / 2, e["mid"][1] + e["size"][1] / 2
    w = tint_at(mode, P, y0, y1, paint[..., 1].reshape(-1), paint[..., 2].reshape(-1)).reshape(*U.shape[:2], 1)
    return U, N, (np.array(base) * (1 - w) + second * w) * k, True
