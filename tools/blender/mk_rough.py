"""
MONSTER KIT, WITHOUT ANY MESH (BitLeveling). Where a place may not build meshes, and while they are still
coming down, a monster is made of Roblox's own blocks and wedges, out of its own mesh: each joint's mesh
goes through src/shared/Hunter/MeshWedges here, once, and only what comes out of it is shipped.
"""
import json
import os
import subprocess
import tempfile

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def groups(m):
    """its geometry as one mesh for each joint, rank and phase: {(joint, rank, phase): (v, tri, slot of each, tone of each vertex, area)}"""
    slots = sorted(m.slots)
    G = {}
    for j, g, r, p, _ in m.pieces:
        if not g.f:
            continue
        V, T, F, S = G.setdefault((j, r, p), ([], [], [], []))
        for f, s, t in zip(g.f, g.s, g.t):
            n = len(V)
            V.extend(np.asarray(g.v[i], float) for i in f)
            S.extend([float(t)] * len(f))
            for i in range(1, len(f) - 1):
                T.append((n, n + i, n + i + 1))
                F.append(slots.index(s))
    out = {}
    for k, (V, T, F, S) in G.items():
        V, T = np.array(V), np.array(T)
        c = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
        out[k] = (V, T, F, S, float(np.linalg.norm(c, axis=1).sum() / 2))
    return out, slots


def share(G, most):
    """how many parts each group gets: by how much of it there is to see"""
    keys = list(G)
    w = np.array([max(G[k][4], 1e-3) ** 0.62 * (1.35 if k[0].startswith("Head") else 1) for k in keys])
    n = np.maximum(2, np.floor(w / w.sum() * most))
    for i in np.argsort(-w):
        if n.sum() <= most:
            break
    while n.sum() > most and (n > 2).any():
        n[np.argmax(n)] -= 1
    return {k: int(x) for k, x in zip(keys, n)}


def run(jobs, n=3):
    """[(v, tri, faces, shade, most)] -> the parts of each"""
    d = tempfile.mkdtemp()
    parts = [jobs[i::n] for i in range(n)]
    ps = []
    for i, L in enumerate(parts):
        a, b = os.path.join(d, "%d.json" % i), os.path.join(d, "%d.out" % i)
        json.dump([dict(p=[round(float(x), 4) for x in np.asarray(v).ravel()], t=[int(x) + 1 for x in np.asarray(t).ravel()], f=list(f), s=list(s), most=int(q)) for v, t, f, s, q in L], open(a, "w"))
        ps.append((subprocess.Popen(["lune", "run", "tools/blender/mk_rough.luau", "--", a, b], cwd=ROOT), b))
    res = [None] * len(jobs)
    for i, (p, b) in enumerate(ps):
        if p.wait():
            raise SystemExit("mk_rough.luau failed")
        for k, r in enumerate(json.load(open(b))):
            if isinstance(r, dict) and "err" in r:
                raise SystemExit("mk_rough: " + r["err"])
            res[i + k * n] = r
    return res


def shapes(m, rows, FLIP=(1, 1, -1), k=1.0):
    """[(joint, slot, tone, wedge?, size, cf)] for mk_paint"""
    import mk_core as K

    slots = sorted(m.slots)
    out = []
    for w, c, t, z, cf in rows:
        s = np.array(z, float) / 2
        R, at = np.array(cf[3:12], float).reshape(3, 3), np.array(cf[:3], float)
        x, y, q = s
        g = K.hull("x", [(-x, -y, -q), (x, -y, -q), (-x, -y, q), (x, -y, q), (-x, y, q), (x, y, q)]) if w else K.block("x", (0, 0, 0), 2 * s, 0.0)
        col = K.shade(m.slots.get(slots[c], (255, 0, 255)), t)
        out.append(((np.array(g.v) @ R.T + at) * np.array(FLIP) * k, g.f, [col] * len(g.f), (255, 255, 255), "Neon" if slots[c] in m.glow else "SmoothPlastic"))
    return out
