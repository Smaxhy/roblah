"""
MONSTER KIT, WITHOUT ITS MESHES (BitLeveling): each design as Roblox's own shapes (fit_solids.py), joint by
joint, what counts most first.
"""
import os

import numpy as np

import fit_solids as FS

# (a monster is met from the front, now and then from the side, seldom from behind)
LOOKS = (((0.45, 0.18, -1), 1.6), ((-0.45, 0.18, -1), 1.6), ((1, 0.1, -0.1), 1.0), ((-1, 0.1, -0.1), 1.0), ((0.3, 0.5, 1), 0.7))
# (what is soft is balls; bone, horn and rock are a little of both; all else, cloth and iron, is anything but)
LOOK = dict.fromkeys(("skin", "gel", "jelly", "shell", "fur", "wool", "hair", "mhair", "mskin", "bell", "sucker", "gum", "cap", "stem", "moss", "egg", "snow", "cloud", "mud", "cream", "belly", "eye", "body", "muscle", "tongue"), "")
LOOK |= dict.fromkeys(("bone", "horn", "claw", "stone", "rock", "ice", "crystal", "brick", "gem", "slab", "bark", "coral", "basalt", "obs", "ore", "coal", "lava", "jade", "leg", "foot", "sleeve"), "stone")
HEADS = ("Head", "Neck", "Body")
FACE = ("eye", "eyes", "glow", "tooth", "teeth", "tusk", "fang")


def groups(m):
    """[(joint, rank, phase)]: what a solid hangs on, by number"""
    return sorted({(m.order.index(j), r, p) for j, g, r, p, _ in m.pieces if g.f})


def mesh(m, on=lambda r, p: True):
    slots, gs = sorted({s for _, g, *_ in m.pieces for s in g.s}), groups(m)
    V, T, paint, tone, group = [], [], [], [], []
    for j, g, r, p, e in m.pieces:
        if not g.f or not on(r, p):
            continue
        n = len(V)
        V.extend(np.asarray(g.v, float))
        k = gs.index((m.order.index(j), r, p))
        for f, s, t in zip(g.f, g.s, g.t):
            for i in range(1, len(f) - 1):
                T.append((n + f[0], n + f[i], n + f[i + 1]))
                paint.append(slots.index(s))
                tone.append(t)
                group.append(k)
    return np.array(V), np.array(T), np.array(paint), np.array(tone), np.array(group), slots, gs


def rough(m, most, on=lambda r, p: p in (0, 10, 11)):
    """a design as solids. Kept on disk, by its shape and by how they are fitted"""
    import hashlib

    import mk_pack as P

    V, T, paint, tone, group, slots, gs = mesh(m, on)
    here = os.path.dirname(os.path.abspath(__file__))
    how = "".join(open(os.path.join(here, f)).read() for f in ("fit_solids.py", "fit_solids.c")) + repr((LOOK, FACE, LOOKS, HEADS))
    h = hashlib.sha1(how.encode() + repr((most, slots, gs, [(m.slots[s], s in m.glow, s in m.clear) for s in slots], m.order)).encode())
    for x in (np.round(V, 4), T, paint, np.round(tone, 3), group):
        h.update(np.ascontiguousarray(x).tobytes())
    return P.kept("s", h.hexdigest(), lambda: _rough(m, most, V, T, paint, tone, group, slots, gs)), slots, gs


def _rough(m, most, V, T, paint, tone, group, slots, gs):
    pal = [FS.ink(m.slots[s], "glow" if s in m.glow else "clear" if s in m.clear else next((k for w, k in LOOK.items() if s.startswith(w)), "cloth"), 0.45 if s in m.clear else 0.0) for s in slots]
    heads = np.array([m.order[gs[k][0]].startswith(HEADS) for k in range(len(gs))])
    # (its eyes; its teeth where it has none)
    for words in (FACE[:3], FACE[3:]):
        face = np.array([s.startswith(words) for s in slots])
        keep = heads[group] & face[paint]
        if keep.any():
            break
    return FS.fit(V, T, paint, pal, group, tone, most=most, views=LOOKS, keep=keep)


# ── what stands there without its meshes ─────────────────────────────────────
LAID = {"kind": 30, "mid": 36, "boss": 48}  # (of them the server lays this many: what one sees far off, and on Low)
MOST = {"kind": 90, "mid": 200, "boss": 400}  # (and a client no more than this near by: MonsterKit.SHAPES)
LIMB = ("Arm", "Fore", "Hand", "Leg", "Shin", "Foot", "Wing", "Tail", "Neck", "Seg", "Tent", "Ab", "Pulse", "Coil")
LOOSE = ("Orb", "Whirl", "Tumble", "Sway", "Look", "Pulse")  # (joints that hang in the air)


def size_of(id_, kinds):
    return "kind" if id_ in kinds or id_.startswith(("ride_", "mount_")) else "mid" if id_.startswith("mid_") else "boss"


def gap(q, at):
    """how far a point is from a solid"""
    h = np.asarray(q["z"], float) / 2
    p = (np.asarray(at, float) - q["c"]) @ q["R"]
    if q["shape"] == "Ball":
        k = float(np.linalg.norm(p / h))
        return 0.0 if k <= 1 else float(np.linalg.norm(p)) * (1 - 1 / k)
    return float(np.linalg.norm(np.maximum(np.abs(p) - h, 0)))


def skin(m, on, n=1500, joint=None):
    """points all over what shows (of one joint, or of all of it)"""
    V, T, _, _, group, _, gs = mesh(m, on)
    if joint is not None:
        T = T[[gs[g][0] == joint for g in group]]
    if not len(T):
        return np.zeros((0, 3))
    A, B, C = V[T[:, 0]], V[T[:, 1]], V[T[:, 2]]
    ar = np.linalg.norm(np.cross(B - A, C - A), axis=1)
    r = np.random.default_rng(7)
    k = r.choice(len(T), n, p=ar / ar.sum())
    u, v = r.random((2, n, 1))
    f = u + v > 1
    u, v = np.where(f, 1 - u, u), np.where(f, 1 - v, v)
    return A[k] + (B[k] - A[k]) * u + (C[k] - A[k]) * v


def spine(P, at):
    """the middle of a limb, a slice at a time from the joint it hangs on"""
    d = P - at
    w = d[np.argmax((d * d).sum(1))]
    t = d @ w / max(1e-9, w @ w)
    k = np.clip((t * 10).astype(int), 0, 9)
    return [P[k == i].mean(0) for i in range(10) if (k == i).sum() > 3]


def covers(q, P, pad):
    h = np.asarray(q["z"], float) / 2 + pad
    p = np.abs((P - q["c"]) @ q["R"]) / h
    return (p * p).sum(1) <= 1 if q["shape"] == "Ball" else (p <= 1).all(1)


def apart(L):
    """how far each solid is from every other, nearly (n, n)"""
    c, h = np.array([q["c"] for q in L], float), np.array([q["z"] for q in L], float) / 2
    R = np.array([q["R"] for q in L], float)
    P = np.concatenate([c[:, None], c[:, None] + np.einsum("nij,nj->nji", R, h), c[:, None] - np.einsum("nij,nj->nji", R, h)], 1)
    D = np.empty((len(L), len(L)))
    for i, q in enumerate(L):
        p = (P - c[i]) @ R[i]
        if q["shape"] == "Ball":
            k = np.linalg.norm(p / h[i], axis=2)
            d = np.where(k <= 1, 0.0, np.linalg.norm(p, axis=2) * (1 - 1 / np.maximum(k, 1)))
        else:
            d = np.linalg.norm(np.maximum(np.abs(p) - h[i], 0), axis=2)
        D[i] = d.min(1)
    return np.minimum(D, D.T)


def strut(q, at):
    """a rod from a solid to a point it doesn't reach"""
    h = np.asarray(q["z"], float) / 2 * 0.8
    near = q["c"] + q["R"] @ np.clip((at - q["c"]) @ q["R"], -h, h)
    d = at - near
    n = float(np.linalg.norm(d))
    w = float(np.clip(np.median(q["z"]) * 0.55, 0.12, 0.8))
    x = d / n
    y = np.cross((0, 1, 0) if abs(x[1]) < 0.9 else (1, 0, 0), x)
    y /= np.linalg.norm(y)
    return dict(q, shape="Cylinder", c=near + d / 2, R=np.stack([x, y, np.cross(x, y)], 1), z=np.array([n + w * 0.5, w, w]), keep=False, twin=None, worth=0.0)


def standin(m, size):
    """a design's shapes, what the server lays first: (rows, how many shapes that is, [(joint, rank, phase)]).
    What comes off or appears at a phase, and what only a higher rank wears, is fitted by itself: what is under
    it has to be there without it"""
    most = MOST[size]
    slots, gs = sorted({s for _, g, *_ in m.pieces for s in g.s}), groups(m)
    parts = [(lambda r, p: r == 0 and p == 0, most), (lambda r, p: p != 2 and (r > 0 or p != 0), most // 3), (lambda r, p: p == 2, most // 4)]
    have = [any(on(r, p) for _, r, p in gs) for on, _ in parts]
    kinds = size == "kind"
    if kinds and have[1] and not have[2]:
        parts, have = [(lambda r, p: p != 2, most)], [True]
    X = []
    for (on, n), h in zip(parts, have):
        if h:
            X.append(rough(m, n, on)[0])
    base = X[0]
    J = lambda q, k="group": gs[q[k]][0]  # (its joint)  # noqa: E731
    flat = lambda L: [z for q in L for z in ([q] if q["twin"] is None else [q, FS.mirrored(q)])]  # noqa: E731
    front, rest = [], list(base)

    def take(q):
        front.append(q)
        for i, x in enumerate(rest):
            if x is q:
                rest.pop(i)
                break
        # (a hoop comes whole)
        while q.get("hoop") and any(x.get("hoop") == q["hoop"] and x["group"] == q["group"] for x in rest):
            i = next(i for i, x in enumerate(rest) if x.get("hoop") == q["hoop"] and x["group"] == q["group"])
            front.append(rest.pop(i))

    # the best of every joint, then what is never left out
    for j in range(len(m.order)):
        if any(J(z) == j for z in flat(front)):
            continue
        q = next((q for q in rest if (J(q) == j or q["twin"] is not None and J(q, "twin") == j) and q["worth"] > 0.0006), None)
        if q is not None:
            take(q)
    for q in [q for q in rest if q["keep"]][:4]:
        take(q)
    # every limb reaches what it turns on, on both sides of the joint
    P = skin(m, parts[0][0])
    far = float(np.linalg.norm(np.ptp(P, 0)))
    legs = 0.035 * far
    # (what hangs off the root itself, a leg, belongs to the body beside it)
    body = next((n for n in ("Torso", "Body", "Abdomen") if n in m.order), m.order[0])
    for n in m.order:
        j = m.joints[n]
        if n.startswith(LOOSE) or n == body:
            continue
        at = np.asarray(j["at"], float)
        for side in (n, j["parent"] or body):
            k = m.order.index(side)
            mine = [z for z in flat(front) if J(z) == k]
            d = min((gap(z, at) for z in mine), default=99.0)
            if d <= legs or not mine:
                continue
            near = sorted(((min(gap(z, at) for z in flat([q]) if J(z) == k), i) for i, q in enumerate(rest) if any(J(z) == k for z in flat([q]))), key=lambda x: x[0])
            if near and near[0][0] < d - 0.06:
                d = near[0][0]
                take(rest[near[0][1]])
            if d > max(0.45, 2 * legs):
                V = [np.asarray(g.v, float) for J_, g, r, p, _ in m.pieces if J_ == side and p == 0 and r == 0 and g.v]
                if V and float(np.linalg.norm(np.concatenate(V) - at, axis=1).min()) < 0.9:
                    front.append(strut(min([z for z in flat(front) if J(z) == k], key=lambda z: gap(z, at)), at))
    # and hangs together: no shin a hand's breadth under its knee
    for k, name in enumerate(m.order):
        if not name.startswith(LIMB):
            continue
        S = skin(m, parts[0][0], 500, k)
        if not len(S) or not any(J(z) == k for z in flat(front)):
            continue
        S = spine(S, np.asarray(m.joints[m.order[k]]["at"], float))
        for _ in range(4):
            mine = [z for z in flat(front) if J(z) == k]
            off = [min((gap(z, x) for z in mine), default=99.0) for x in S]
            last = max((i for i, d in enumerate(off) if d < 0.006 * far), default=0)
            # (between two of its shapes no gap at all; past the last of them a foot or a hand is missed, a finger isn't)
            end = 0.012 if name.startswith(("Leg", "Shin", "Foot")) else 0.03
            bare = [x for i, (x, d) in enumerate(zip(S, off)) if d > (0.006 if i < last else end) * far]
            best = max(((sum(min(gap(z, x) for z in flat([q]) if J(z) == k) < 0.02 * far for x in bare), i) for i, q in enumerate(rest) if any(J(z) == k for z in flat([q]))), key=lambda x: (x[0], -x[1]), default=(0, 0))
            if not bare or not best[0]:
                break
            take(rest[best[1]])
    # the lowest of what it stands on
    low = min(rest, key=lambda q: q["c"][1] - float(np.abs(q["R"][1]) @ q["z"]) / 2, default=None)
    under = lambda q: q["c"][1] - float(np.abs(q["R"][1]) @ q["z"]) / 2  # noqa: E731
    if low is not None and front and under(low) < min(map(under, front)) - 0.12:
        take(low)
    # then what covers most of what is still bare, and what shows most
    n = max(LAID[size], len(flat(front)) + 6)
    pad = 0.012 * far
    over = np.zeros(len(P), bool)
    for q in flat(front):
        over |= covers(q, P, pad)
    left = [(q, np.any([covers(z, P, pad) for z in flat([q])], 0), len(flat([q]))) for q in rest]
    F = [(i, z) for i, q in enumerate(rest + front) for z in flat([q])]
    D, row = apart([z for _, z in F]), np.array([i for i, _ in F])
    held = {i for i in range(len(rest), len(rest) + len(front))}
    N = len(rest) + len(front)
    M = np.minimum.reduceat(D, np.unique(row, return_index=True)[1], 1)  # (each solid to each row of the list)
    on = lambda i: M[row == i]  # noqa: E731
    size_ = len(flat(front))
    todo = set(range(len(left)))
    gain = lambda c, w: (c & ~over).mean() * 0.6 + w  # noqa: E731
    while todo and size_ < n:
        got = sorted(held)
        firm = {i for i in todo if (on(i)[:, got].min(1) < 0.045 * far).all()}
        best = (-1.0, ())
        for i in todo:
            q, c, count = left[i]
            # (one knows it by its head: ears and horns before a belt)
            face = 1.8 if m.order[J(q)].startswith(HEADS) else 1.0
            v = gain(c, q["worth"]) * face
            if i in firm:
                best = max(best, (v / count**0.7, (i,)))
                continue
            # (the tip of a horn never without its foot: the two of them, or not yet)
            best = max(best, (0.15 * v / count**0.7, (i,)))
            if v > 0.004:
                for j in firm:
                    if (on(i)[:, j] < 0.045 * far).all():
                        o, d, more = left[j]
                        best = max(best, (gain(c | d, q["worth"] + o["worth"]) * face / (count + more) ** 0.7, (j, i)))
        for i in best[1]:
            q, c, count = left[i]
            todo.discard(i)
            held.add(i)
            over |= c
            size_ += count
            take(q)
    more = [q for L in X[1:] for q in L]
    # (of the rest of it: a few now, so that a rank and a phase show from afar too)
    late = [q for q in more if q["worth"] > 0.002][: 14 if size == "boss" else 6]
    laid = front + late
    rows = laid + sorted([q for q in rest] + [q for q in more if not any(q is x for x in late)], key=lambda q: -q["worth"])
    for q in rows:
        q["slot"] = slots[q["paint"]]
    return rows, len(laid), gs


def alike(q, m, gs):
    """a solid as mk_pack.cells reads a plain block"""
    long = q["shape"] == "Ball" and q["z"].max() > q["z"].min() * 1.06
    return (0, q["c"], q["R"], q["z"], q["slot"], "Block" if long else q["shape"], gs[q["group"]][1], gs[q["group"]][2])
