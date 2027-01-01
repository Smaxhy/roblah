"""
MONSTER KIT, EVERY MONSTER AS ROBLOX'S OWN SHAPES (BitLeveling): what a monster, a boss, a summoned beast and a
ride are drawn with where a place may not build meshes, while their meshes are still coming, and far off
(src/shared/Hunter/MonsterSolidPack, read by Hunter/MonsterSolids). No upload and no permission: balls, rods,
wedges, corner wedges and blocks, fitted to the real mesh in its own colours, each on the joint it moves with.
    python mk_solids.py fit fitted.pkl [ids]        goes on where it was; what changed is done again
    python mk_solids.py write fitted.pkl            the pack: what is fitted in there; the rest stays as it is
    python mk_solids.py sheet out.png ids           mesh | near | its first shapes | from afar | the server's blocks
    ids: all | kinds | bosses | rank:E,D | a family | a,b,c          (left out: all, the most met first)
Needs numpy, Pillow and bpy (tools/blender/run.sh makes such a Python), and cc for fit_solids.c.

HOW MANY. NEAR shapes a kind (a boss: what it wears, and as many again of what its rank and its second half
add); the first of them (FIRST) are whole by themselves: every limb is there and reaches its joint. mk_rough
chooses both.

THE PACK. init.luau: format, page = { id = its page }. S01, S02...: the most met first, so whoever is new only
ever reads the first of them.  id = { packed bytes, unpacked bytes, text, how many shapes come first,
"its colours", "its joints" }:
    text      fit_solids.encode's list, painted by numbers; Solids.list reads it
    colours   by those numbers: rrggbb, a * after what glows, ~ after what is seen through
    joints    by group number: a joint's name, and :rank:phase where they aren't 0
"""
import json
import os
import pickle
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import numpy as np

import fit_solids as FS
import mk_kinds as mk
import mk_pack as P
import mk_rough as MR

NEAR = {"kind": 45, "mid": 60, "boss": 90}
FIRST = {"kind": 24, "mid": 36, "boss": 48}
PAGE = 185_000
DEST = os.path.join(P.ROOT, "src", "shared", "Hunter", "MonsterSolidPack")
RANKS = "EDCBAS"


def rank(i):
    """1 (E) to 6: how early it is met"""
    if i in mk.KINDS:
        return mk.KINDS[i]["rank"]
    ids = mk.bossids(i)
    return min((mk.BOSSES[b]["rank"] for b in ids), default=3)


def order(ids):
    """the most met first: kinds of E to C, bosses of those, then the rest"""
    def key(i):
        r, kind = rank(i), i in mk.KINDS
        ride = i.startswith(("ride_", "mount_"))
        return (0 if kind and r <= 3 else 1 if r <= 3 and not ride else 2 if kind else 3 if not ride else 4, r, i)

    return sorted(ids, key=key)


def expand(text):
    out = []
    for t in (text or "all").split(","):
        if t == "all":
            out += list(mk.DESIGNS)
        elif t == "kinds":
            out += [i for i in mk.DESIGNS if i in mk.KINDS]
        elif t == "bosses":
            out += [i for i in mk.DESIGNS if i not in mk.KINDS]
        elif t.startswith("rank:"):
            out += [i for i in mk.DESIGNS if RANKS[rank(i) - 1] in t[5:]]
        elif t in mk.FAMS:
            out += [i for i in mk.FAMS[t] if i in mk.DESIGNS]
        else:
            out.append(t)
    return order(dict.fromkeys(i for i in out if i in mk.DESIGNS))


def model(i):
    """a design as the packer has it: on its feet, with a wrist for what it holds"""
    import mk_stand
    import mk_wrist

    P.MAKE = mk.make
    _, m, e = P.one(i)
    if m is None or e:
        raise ValueError(e)
    mk_stand.stand(m, i not in mk.KINDS)
    if not getattr(m, "asis", False):
        mk_wrist.wrists(m, i not in mk.KINDS)
    return m


def lines(m, rows, first, gs):
    """THE WEIGHER's pans hang on three lines each, too thin for the fit (it leaves crumbs of them): whole rods,
    among the first shapes there are"""
    J = {m.order[j]: k for k, (j, r, p) in enumerate(gs) if r == 0 and p == 0}
    pan = next(k for k, q in enumerate(rows) if q["group"] == J["PanR"] and q["z"][1] > 2)
    dish = rows[pan]
    crumb = lambda q: q["group"] in (J["PanR"], J["PanL"]) and max(q["z"]) < 1.2 and q["c"][1] > dish["c"][1] + 0.6  # noqa: E731
    top = np.array([dish["c"][0], 7.4, dish["c"][2]])
    rods = []
    for a in (0, 120, 240):
        p = dish["c"] + np.array([np.sin(np.radians(a)) * 1.4, 0.1, -np.cos(np.radians(a)) * 1.4])
        x = (top - p) / np.linalg.norm(top - p)
        z = np.cross(x, [0, 0, 1.0])
        z = z / np.linalg.norm(z)
        rods.append(dict(dish, shape="Cylinder", c=(top + p) / 2, R=np.stack([x, np.cross(z, x), z], 1), z=np.array([np.linalg.norm(top - p), 0.15, 0.15]), slot="brass2", tone=1.0, hoop=0, keep=True))
    first -= sum(crumb(q) for q in rows[:first])
    return [z for k, q in enumerate(rows) for z in ([q] + rods if k == pan else [] if crumb(q) else [q])], first + 3


def gaze(m, rows, first, gs):
    """THE MEASURE is an eye, and the fit leaves the blue and the black of it out (they are flat on the white): whole
    rounds, among the first shapes there are"""
    J = {m.order[j]: k for k, (j, r, p) in enumerate(gs) if r == 0 and p == 0}
    ball = max((k for k, q in enumerate(rows) if q["group"] == J["Head"] and q["slot"] == "paper"), key=lambda k: float(np.prod(rows[k]["z"])))
    white = rows[ball]
    R = np.stack([np.array([0, 0, -1.0]), np.array([0, 1.0, 0]), np.array([1.0, 0, 0])], 1)
    rounds = [dict(white, shape="Cylinder", c=np.array([0, 7.55, -0.02]) + np.array([0, 0, -z]), R=R, z=np.array([t, d, d]), slot=slot, tone=1.0, hoop=0, keep=True) for z, t, d, slot in ((0.78, 0.22, 1.02, "brass2"), (0.86, 0.22, 0.80, "eye"), (0.94, 0.20, 0.50, "ink"))]
    return rows[: ball + 1] + rounds + rows[ball + 1 :], first + 3 if ball < first else first


OWN = {"measure_weigher": lines, "measure_end": gaze}


def solids(i, m=None):
    """{ rows, first (how many rows come first), groups }"""
    m = m or model(i)
    MR.MOST, MR.LAID = NEAR, FIRST
    rows, first, gs = MR.standin(m, MR.size_of(i, mk.KINDS))
    if i in OWN:
        rows, first = OWN[i](m, rows, first, gs)
    rows = [dict(q, rgb=tuple(int(round(max(0, min(255, x)))) for x in m.slots[q["slot"]])) for q in rows]
    return {"rows": rows, "first": first, "groups": [(m.order[j], r, p) for j, r, p in gs]}


def within(q, p):
    """are points inside a solid, slopes and all?"""
    x = ((p - q["c"]) @ q["R"]) / (np.asarray(q["z"], float) / 2)
    if q["shape"] == "Ball":
        return (x * x).sum(-1) <= 1
    if q["shape"] == "Cylinder":
        return (np.abs(x[..., 0]) <= 1) & (x[..., 1] ** 2 + x[..., 2] ** 2 <= 1)
    on = (np.abs(x) <= 1).all(-1)
    if q["shape"] == "Wedge":
        return on & (x[..., 1] <= x[..., 2])
    if q["shape"] == "CornerWedge":
        return on & (x[..., 1] <= x[..., 0]) & (x[..., 1] <= -x[..., 2])
    return on


def flesh(m, n=6000):
    """points all over what shows of the real body: where, whose colour, on which joint"""
    V, T, paint, _, group, slots, gs = MR.mesh(m, lambda r, p: r == 0 and p in (0, 10, 11))
    A, B, C = V[T[:, 0]], V[T[:, 1]], V[T[:, 2]]
    ar = np.linalg.norm(np.cross(B - A, C - A), axis=1) / 2
    r = np.random.default_rng(11)
    k = r.choice(len(T), n, p=ar / ar.sum())
    u, v = r.random((2, n, 1))
    f = u + v > 1
    u, v = np.where(f, 1 - u, u), np.where(f, 1 - v, v)
    return {"at": A[k] + (B[k] - A[k]) * u + (C[k] - A[k]) * v, "paint": paint[k], "group": group[k], "slots": slots, "gs": gs, "area": ar, "T": T, "V": V, "own": group}


def dyed(m, f, on, q):
    """a solid in the colour, and on the joint, most of those points have"""
    slot = f["slots"][np.bincount(f["paint"][on]).argmax()]
    rgb = tuple(int(round(max(0, min(255, x)))) for x in m.slots[slot])
    look = "glow" if slot in m.glow else "clear" if slot in m.clear else ""
    return dict(q, slot=slot, rgb=rgb, look=look, clear=0.4 if look == "clear" else 0.0, tone=q["tone"] if q["slot"] == slot else 1.0, group=int(np.bincount(f["group"][on]).argmax()), keep=False, twin=None, worth=0.0, hoop=None)


def rod(q, a, b, w):
    """from one point to another, so wide"""
    d = b - a
    x = d / max(1e-9, float(np.linalg.norm(d)))
    y = np.cross((0, 1, 0) if abs(x[1]) < 0.9 else (1, 0, 0), x)
    y /= np.linalg.norm(y)
    return dict(q, shape="Cylinder", c=(a + b) / 2, R=np.stack([x, y, np.cross(x, y)], 1), z=np.array([float(np.linalg.norm(d)), w, w]))


def rim(q):
    """points on a solid"""
    z = np.asarray(q["z"], float) / 2
    return q["c"] + BALL[within(dict(q, c=np.zeros(3), R=np.eye(3)), BALL * z * 0.995)] * z @ q["R"].T


def touching(F, near):
    """which solids touch which (n, n)"""
    n = len(F)
    P = [rim(q) for q in F]
    fat = [dict(q, z=np.asarray(q["z"], float) + 2 * near) for q in F]
    c, r = np.array([q["c"] for q in F]), np.array([float(np.linalg.norm(q["z"])) / 2 for q in F])
    close = np.linalg.norm(c[:, None] - c[None], axis=2) < r[:, None] + r[None] + near
    D = np.eye(n, dtype=bool)
    for i in range(n):
        for j in range(i + 1, n):
            if close[i, j] and (within(fat[j], P[i]).any() or within(fat[i], P[j]).any()):
                D[i, j] = D[j, i] = True
    return D


def bridge(m, a, b, f, far):
    """a rod across the gap between two solids, where the real body has flesh all along it (else None)"""
    A, B = rim(a), rim(b)
    if not len(A) or not len(B):
        return None
    d = np.linalg.norm(A[:, None] - B[None], axis=2)
    i, j = np.unravel_index(int(np.argmin(d)), d.shape)
    g = float(d[i, j])
    if g > 0.3 * far:
        return None
    x = B[j] - A[i] if g > 0.02 * far else b["c"] - a["c"]
    x = x / max(1e-9, float(np.linalg.norm(x)))
    mid = (A[i] + B[j]) / 2
    t = (f["at"] - mid) @ x
    r = np.linalg.norm(f["at"] - mid - t[:, None] * x, axis=1)
    h = max(g / 2, 0.012 * far)
    on = (np.abs(t) < h) & (r < 0.075 * far)
    # (all along it: between two crystals that float side by side there is nothing)
    k = max(1, int(np.ceil(2 * h / (0.022 * far))))
    if on.sum() < 4 or len(set(np.floor((t[on] + h) / (2 * h) * (k - 1e-6)).astype(int))) < k:
        return None
    # (as thick as what is there, and where its middle is)
    lap = 0.35 * min(float(np.min(a["z"])), float(np.min(b["z"])))
    P = f["at"][on]
    c = P.mean(0)
    w = float(np.clip(1.9 * np.median(np.linalg.norm(P - c - ((P - c) @ x)[:, None] * x, axis=1)), 0.012 * far, 1.1 * min(np.sort(a["z"])[1], np.sort(b["z"])[1])))
    off = c - mid
    off = (off - (off @ x) * x) * 0.6
    q = dyed(m, f, on, a)
    return None if q["look"] == "clear" else rod(q, mid + off - x * (g / 2 + lap), mid + off + x * (g / 2 + lap), w)


def limb(m, name, F, f, far):
    """one shape, or two, for a joint that has none and whose flesh shows: an ear, a jaw, an upper leg"""
    ks = [k for k, (j, r, p) in enumerate(f["gs"]) if m.order[j] == name]
    on = np.isin(f["group"], ks)
    if on.sum() < 6 or float(f["area"][np.isin(f["own"], ks)].sum()) < 0.0009 * far * far:
        return []
    P = f["at"][on]
    if F and np.any([within(dict(z, z=np.asarray(z["z"], float) * 1.06), P) for z in F], axis=0).mean() > 0.7:
        return []

    def one(P, on):
        c = P.mean(0)
        R = np.linalg.svd(P - c, full_matrices=False)[2].T
        R[:, 2] = np.cross(R[:, 0], R[:, 1])
        x = (P - c) @ R
        lo, hi = np.percentile(x, 4, 0), np.percentile(x, 96, 0)
        z = np.maximum((hi - lo) * 1.05, 0.008 * far)
        q = dyed(m, f, on, dict(F[0], c=c + R @ ((lo + hi) / 2), R=R, z=z))
        if z[2] < 0.4 * z[1]:
            return dict(q, shape="Block")
        if z[0] > 1.5 * z[1]:
            return dict(q, shape="Cylinder", z=np.array([z[0], np.sqrt(z[1] * z[2]) * 0.95, np.sqrt(z[1] * z[2]) * 0.95]))
        return dict(q, shape="Ball", z=z * 1.05)

    q = one(P, on)
    a, b, _ = np.sort(q["z"])[::-1]
    if a < 3.5 * b:
        return [q]
    # (a long one is seldom straight)
    t = (f["at"] - q["c"]) @ q["R"][:, 0]
    return [one(f["at"][on & half], on & half) for half in (t < 0.06 * a, t > -0.06 * a) if (on & half).sum() > 5]


BALL = np.array([v / np.linalg.norm(v) * k for v in np.random.default_rng(3).normal(size=(160, 3)) for k in (0.8, 1.0)] + [[x, y, z] for x in (-1, 0, 1) for y in (-1, 0, 1) for z in (-1, 0, 1) if x or y or z], float)


def settle(e, m=None):
    """nothing hangs in the air: an eye, a tooth or a buckle whose head or belt came out slimmer goes back to its
    skin, and what holds a foot to its leg is among the shapes that come first if both of them are"""
    L = [dict(q) for q in e["rows"]]
    F = FS.flat(L)
    far = float(np.linalg.norm(np.ptp(np.array([q["c"] for q in F]), 0))) or 1.0
    size = lambda q: float(np.prod(q["z"]))  # noqa: E731
    t = np.linspace(0, 1, 60)[:, None]
    for q in L:
        small = float(np.min(q["z"]))
        # (only on a face: a hoof that hangs under its leg gets the leg it lacks, further down)
        if q.get("laid") or float(np.max(q["z"])) > 0.16 * far or not (q["keep"] or e["groups"][q["group"]][0].startswith("Head")) or (q["look"] in ("glow", "clear") and not q["keep"]):
            continue
        best = None
        for z in F:
            if z["group"] != q["group"] or size(z) < 1.2 * size(q) or np.allclose(z["c"], q["c"]):
                continue
            way = z["c"] - q["c"]
            on = within(z, q["c"] + way * t)
            if on.any():
                d = float(t[int(np.argmax(on)), 0]) * float(np.linalg.norm(way))
                if best is None or d < best[0]:
                    best = (d, way / max(1e-9, float(np.linalg.norm(way))))
        if best and 0.3 * small < best[0] < 0.17 * far:
            q["c"] = q["c"] + best[1] * (best[0] - 0.2 * small)
    # (ears, horns, a crest: what stands out of a head is what one knows it by from afar)
    n = e["first"]
    stand = lambda q: q["c"] + BALL * (np.asarray(q["z"], float) / 2) @ q["R"].T  # noqa: E731
    front, more = FS.flat(L[:n]), []
    for i in range(n, len(L)):
        q = L[i]
        if len(more) == 2 or not e["groups"][q["group"]][0].startswith("Head") or q["look"] == "clear" or e["groups"][q["group"]][1] or e["groups"][q["group"]][2]:
            continue
        p = stand(q)
        out = ~np.any([within(z, p) for z in front], axis=0)
        ends = np.array([q["c"] + q["R"][:, k] * q["z"][k] / 2 * w for k in range(3) for w in (-1, 1)])
        reach = max(min(MR.gap(z, x) for z in front) for x in ends)
        if out.mean() > 0.6 and reach > 0.035 * far and float(np.sort(q["z"])[1]) > 0.012 * far:
            more.append(i)
            front += FS.flat([q])
    if more:
        L = L[:n] + [L[i] for i in more] + [q for i, q in enumerate(L) if i >= n and i not in more]
        n += len(more)
    # (what of the first shapes doesn't hold together, and which of the others would hold it)
    own = [i for i, q in enumerate(L) for _ in range(1 if q["twin"] is None else 2)]
    D = touching(FS.flat(L), 0.004 * far)
    bones = [e["groups"][q["group"]] for q in L]
    front, extra = set(range(n)), []

    def isles(on):
        left, out = {k for k, i in enumerate(own) if i in on}, 0
        while left:
            todo = [left.pop()]
            while todo:
                k = todo.pop()
                new = {x for x in left if D[k, x]}
                left -= new
                todo += new
            out += 1
        return out

    for _ in range(4):
        now = isles(front)
        if now < 2:
            break
        gain = []
        for i in range(len(L)):
            if i in front or bones[i][1] or bones[i][2] or L[i]["look"] == "clear":
                continue
            left = isles(front | {i})
            if left < now:
                gain.append((left, -L[i]["worth"], i))
        if not gain:
            break
        i = min(gain)[2]
        front.add(i)
        extra.append(i)
    if extra:
        L = L[:n] + [L[i] for i in extra] + [q for i, q in enumerate(L) if i >= n and i not in extra]
        n += len(extra)
    # (and where the body itself goes on between two that don't meet: a rod from one to the other)
    if m is not None:
        real = flesh(m)
        # (a strut the fitter put through thin air: a knight of floating crystals has no shoulder there)
        def air(q):
            if q.get("laid") or q["worth"] != 0.0 or q["keep"] or q["shape"] != "Cylinder":
                return False
            x, h = q["R"][:, 0], float(q["z"][0]) / 2
            t = (real["at"] - q["c"]) @ x
            r = np.linalg.norm(real["at"] - q["c"] - t[:, None] * x, axis=1)
            on = (np.abs(t) < h) & (r < max(0.6 * float(q["z"][1]), 0.03 * far))
            k = max(1, int(np.ceil(1.6 * h / (0.022 * far))))
            on_ = np.abs(t) < 0.8 * h
            if len(set(np.floor((t[on & on_] + 0.8 * h) / (1.6 * h) * (k - 1e-6)).astype(int))) < k:
                return True
            w = float(np.clip(2.1 * np.median(r[on]), 0.012 * far, q["z"][1]))
            q["z"] = np.array([q["z"][0], w, w])
            return False

        bad = [air(q) for q in L]
        n -= sum(bad[:n])
        L = [q for q, no in zip(L, bad) if not no]
        for name in m.order:
            F = FS.flat(L)
            if not any(e["groups"][q["group"]][0] == name for q in F):
                new = [q for q in limb(m, name, F, real, far) if q["look"] != "clear"]
                L[n:n] = new
                n += len(new)
        for front in (True, False):
            for _ in range(8):
                F = FS.flat(L[:n] if front else L)
                D, near_ = touching(F, 0.004 * far), MR.apart(F)
                left, all_ = set(range(len(F))), []
                while left:
                    todo = [left.pop()]
                    isle = set(todo)
                    while todo:
                        new = {x for x in left if D[todo[-1], x]}
                        todo.pop()
                        left -= new
                        isle |= new
                        todo += new
                    all_.append(sorted(isle))
                all_.sort(key=lambda s: sum(size(F[k]) for k in s))
                span = None
                for isle in all_[:-1]:
                    rest = [k for k in range(len(F)) if k not in isle]
                    near = near_[np.ix_(isle, rest)]
                    for f in np.argsort(near, axis=None)[:4]:
                        i, j = np.unravel_index(int(f), near.shape)
                        a, b = F[isle[i]], F[rest[j]]
                        if near[i, j] < 0.3 * far and "clear" not in (a["look"], b["look"]):
                            span = bridge(m, a, b, real, far)
                        if span:
                            break
                    if span:
                        break
                if not span:
                    break
                if front:
                    L.insert(n, span)
                    n += 1
                else:
                    L.append(span)
    return dict(e, rows=L, first=n)


# (here a leg or a chain holds a bell, not the barrel that thin legs far apart come out as: so much of its width)
SLIM = {"ws_breaker": 0.3}
# (a robe hides its legs, but its feet show under the hem)
TOES = {"dragonkin_flamecaller": ("ShinR", "ShinL")}


def toes(i, e, m=None):
    """a flat ball for each foot of such a one, and another for the claws on it: what no shape covers yet"""
    m = m or model(i)
    f, L, n = flesh(m), [dict(q) for q in e["rows"]], e["first"]
    free = ~np.any([within(z, f["at"]) for z in FS.flat(L)], axis=0)
    for name in TOES[i]:
        foot = free & np.isin(f["group"], [k for k, (j, _, _) in enumerate(f["gs"]) if m.order[j] == name])
        for k, paint in enumerate(np.argsort(-np.bincount(f["paint"][foot]))[:2]):
            on = foot & (f["paint"] == paint)
            if on.sum() < 6:
                continue
            lo, hi = np.percentile(f["at"][on], 4, 0), np.percentile(f["at"][on], 96, 0)
            q = dyed(m, f, on, dict(L[0], shape="Ball", c=(lo + hi) / 2, R=np.eye(3), z=(hi - lo) * (1.12, 1.25, 1.1)))
            L.insert(n if k == 0 else len(L), q)
            n += 1 if k == 0 else 0
    return dict(e, rows=L, first=n)


def settled(i, e, m=None):
    """the same, from the cache if it was done before"""
    import hashlib
    import inspect

    h = hashlib.sha1(pickle.dumps([[(q["shape"], np.round(q["c"], 4).tolist(), np.round(q["z"], 4).tolist(), q["group"], q["slot"], q["keep"]) for q in e["rows"]], e["first"], e["groups"]]))
    h.update("".join(inspect.getsource(x) for x in (settle, bridge, within, flesh, dyed, rod, limb, rim, touching)).encode())
    out = P.kept("t", h.hexdigest(), lambda: settle(e, m or model(i)))
    if i in SLIM:
        # (the rods settle put between: they are of no worth of their own)
        rods = lambda q: q["shape"] == "Cylinder" and q["worth"] == 0.0 and not q["keep"] and q["z"][0] > 1.2 * q["z"][1]  # noqa: E731
        out = dict(out, rows=[dict(q, z=np.asarray(q["z"], float) * (1, SLIM[i], SLIM[i])) if rods(q) else q for q in out["rows"]])
    return toes(i, out, m) if i in TOES else out


def fit(dst, ids):
    import time

    out = pickle.load(open(dst, "rb")) if os.path.exists(dst) else {}
    ids = expand(ids)
    t0, bad = time.time(), []
    for n, i in enumerate(ids):
        try:
            out[i] = solids(i)
        except Exception as e:  # noqa: BLE001 (one that can't be fitted keeps its blocks: told at the end)
            bad.append("%s: %r" % (i, e))
        if n % 20 == 19 or n == len(ids) - 1:
            pickle.dump(out, open(dst + ".t", "wb"))
            os.replace(dst + ".t", dst)
            print("  %d of %d, %.0f s" % (n + 1, len(ids), time.time() - t0), flush=True)
    for b in bad:
        print("NOT FITTED " + b)


def ink(q):
    return "%02x%02x%02x%s" % (*q["rgb"], "*" if q["look"] == "glow" else "~" if q["look"] == "clear" or q["clear"] > 0.05 else "")


def write(src):
    import pack_kit as pk

    have = pickle.load(open(src, "rb"))
    # (what isn't fitted in here stays as the pack has it)
    kept = {}
    for f in sorted(os.listdir(DEST)) if os.path.isdir(DEST) else ():
        if f.startswith("S"):
            for row in open(os.path.join(DEST, f)).read().split("\n"):
                i = row.split(" = {")[0].strip()
                if row.startswith("\t") and i in mk.DESIGNS and i not in have:
                    kept[i] = row
    pages, rows, size, index = [], [], 0, []
    count = total = 0
    for i in order({**kept, **have}):
        if i in kept:
            row = kept[i]
        else:
            e = settled(i, have[i])
            if not e["rows"]:
                continue
            inks = sorted({ink(q) for q in e["rows"]})
            L = [dict(q, paint=inks.index(ink(q))) for q in e["rows"]]
            raw = FS.encode(L, inks)
            z = pk.deflate(raw)
            js = " ".join(j + (":%d:%d" % (r, p) if r or p else "") for j, r, p in e["groups"])
            row = "\t%s = { %d, %d, %s, %d, \"%s\", \"%s\" }," % (i, len(z), len(raw), pk.lua_str(pk.text85(z)), len(FS.flat(L[: e["first"]])), " ".join(inks), js)
            count += len(FS.flat(L))
        if size + len(row) > PAGE:
            pages.append(rows)
            rows, size = [], 0
        rows.append(row)
        size += len(row) + 1
        index.append("%s = %d" % (i, len(pages) + 1))
    pages.append(rows)
    os.makedirs(DEST, exist_ok=True)
    head = "-- MADE BY tools/blender/mk_solids.py, never by hand: monsters as Roblox's own shapes (Hunter/MonsterSolids).\n"
    for n, r in enumerate(pages):
        s = head + "return {\n" + "\n".join(r) + "\n}\n"
        open(os.path.join(DEST, "S%02d.luau" % (n + 1)), "w").write(s)
        total += len(s)
    s = head + "return {\n\tformat = 1,\n\tpage = {\n" + "\n".join("\t\t" + ", ".join(index[k:k + 8]) + "," for k in range(0, len(index), 8)) + "\n\t},\n}\n"
    open(os.path.join(DEST, "init.luau"), "w").write(s)
    total += len(s)
    print("%d designs (%d kept as they were), %d shapes (%.0f each new one), %d pages, %.0f KB" % (len(index), len(kept), count, count / max(1, len(index) - len(kept)), len(pages), total / 1e3))


# ── pictures ─────────────────────────────────────────────────────────────────
TRIS = {"Block": 12, "Wedge": 8, "CornerWedge": 6, "Cylinder": 96, "Ball": 320}


def afar(L):
    """as Hunter/MonsterSolids.cheap lays them: what is longer than it is wide is a rod, not a ball"""
    out = []
    big = max((float(np.sort(q["z"])[1:].prod()) for q in L), default=1)
    for q in L:
        a, b, c = np.sort(q["z"])
        if q["shape"] == "Ball" and (c > 1.35 * b or b * c < 0.16 * big):
            k = int(np.argmax(q["z"]))
            i, j = (k + 1) % 3, (k + 2) % 3
            q = dict(q)
            if min(q["z"][i], q["z"][j]) > 0.55 * max(q["z"][i], q["z"][j]):
                d = float(np.sqrt(q["z"][i] * q["z"][j])) * 0.92
                q.update(shape="Cylinder", R=np.stack([q["R"][:, k], q["R"][:, i], q["R"][:, j]], 1), z=np.array([q["z"][k] * 0.94, d, d]))
            else:
                q.update(shape="Block", z=np.asarray(q["z"]) * 0.84)
        out.append(q)
    return out


def shown(e, L, rank_=9, phase=10):
    return [q for q in L if e["groups"][q["group"]][1] <= rank_ and e["groups"][q["group"]][2] in (0, phase, phase + 1 if phase == 10 else phase)]


def blocks(row, phase=10):
    """the server's own plain blocks (tools: MonsterKit.design as JSON)"""
    out = []
    for b in row["blocks"]:
        if b["phase"] not in (0, phase, phase + 1 if phase == 10 else phase) or not b["colour"]:
            continue
        c = b["cf"]
        out.append(dict(shape=b["shape"], c=np.array(c[:3]), R=np.array(c[3:12]).reshape(3, 3), z=np.array(b["size"]), rgb=b["colour"], tone=b["tone"], look="glow" if b["what"] == 1 else "", clear=0, twin=None, keep=False, group=0))
    return out


def sheet(out, ids, px=230, pack=None, view=(-35, 9), have=None):
    from PIL import Image, ImageDraw

    import mk_paint as Q
    import mk_sheet as S

    FLIP = (-1, 1, -1.0)
    pack = json.load(open(pack)) if pack else {}
    rows = []
    for i in ids:
        m = model(i)
        e = settled(i, (have or {}).get(i) or solids(i, m), m)
        R = Q.view(*view)
        T = Q.tri(S.shapes(m, None, 9, 0))
        p = T[0].reshape(-1, 3) @ R.T
        lo, hi = p.min(0), p.max(0)
        far = max(hi[0] - lo[0], hi[1] - lo[1]) * 1.1
        c = R.T @ ((lo + hi) / 2)
        ims, names = [Q.paint(T, px, px, far, c, R)], ["%s: mesh, %d" % (i, len(T[0]))]
        near, first = shown(e, e["rows"]), shown(e, e["rows"][: e["first"]])
        lists = [("near", near), ("first", first), ("from afar", afar(FS.flat(first)))]
        if i in pack:
            lists.append(("the server's", blocks(pack[i])))
        for what, L in lists:
            flat = FS.flat(L)
            ims.append(Q.paint(FS.draw(L, None, FLIP), px, px, far, c, R))
            names.append("%s: %d, %d" % (what, len(flat), sum(TRIS[q["shape"]] for q in flat)))
        row = Image.new("RGB", (px * len(ims), px))
        pen = ImageDraw.Draw(row)
        for k, im in enumerate(ims):
            row.paste(im, (k * px, 0))
            pen.text((k * px + 4, 3), names[k], fill=(20, 20, 40))
        rows.append(row)
    big = Image.new("RGB", (max(r.width for r in rows), px * len(rows)), (214, 217, 230))
    for k, r in enumerate(rows):
        big.paste(r, (0, k * px))
    big.save(out)
    print(out, big.size)


if __name__ == "__main__":
    a = sys.argv
    opt = dict(x.split("=", 1) for x in a if "=" in x)
    a = [x for x in a if "=" not in x]
    if a[1] == "fit":
        fit(a[2], a[3] if len(a) > 3 else None)
    elif a[1] == "sheet":
        sheet(a[2], expand(a[3]), int(opt.get("px", 230)), opt.get("pack"), tuple(float(x) for x in opt.get("view", "-35:9").split(":")), pickle.load(open(opt["have"], "rb")) if "have" in opt else None)
    else:
        write(a[2])
