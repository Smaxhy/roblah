"""HOW A MONSTER STANDS, AND WHERE IT IS HIT. Run by mk_pack.py on every finished design.
  1. its feet are on the floor: not the end of a club that hangs lower (that is swung up in its fist)
  2. its root, the box blows are measured to (Hunter/FoeBody) and that bumps into walls, is as big as
     the body drawn: trunk, head and arms, without thin wings, tails, tentacles, horns or weapons
  3. its hip carries that root at the height the body was made for (a flier's hover on top)
rootZ is how far the root's middle is behind the ground's middle; `was` the root's height before."""
import numpy as np

HOVER = {"float", "swim", "fly", "orbit", "flyer", "tentacled", "hop"}
LEGGED = {"orbit", "float", "blob", "swim", "tentacled"}  # (Hunter/MonsterKit.rebody: on legs, these walk)
THIN = ("Wing", "Tail", "Tent", "Orb", "Whirl", "Ant", "Tumble", "Sway", "Lure", "Look", "Pulse")
ARM = ("Arm", "Fore", "Hand")
LEG = ("Leg", "Shin", "Foot")
LIMB = ARM + LEG + ("Mand", "Jaw")


def rx(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]], float)


def low(g):
    return min(v[1] for v in g.v)


def feet(m):
    """the lowest of its feet; None if it has none"""
    L = [low(g) for j, g, r, p, e in m.pieces if j.startswith(LEG) and p in (0, 10, 11) and r == 0 and g.v]
    return min(L) if L else None


def fist(m, J):
    """the middle of the hand on an arm's last joint, and the joint itself"""
    at = np.asarray(m.joints[J]["at"], float)
    V = [np.asarray(g.v, float) for j, g, r, p, e in m.pieces if j == J and not e and p in (0, 10, 11) and g.v]
    if not V:
        return at, at
    V = np.concatenate(V)
    d = np.linalg.norm(V - at, axis=1)
    return V[d >= np.quantile(d, 0.75)].mean(0), at


def fists_up(m):
    """arms longer than the legs: bent at the elbow until the knuckles are on the floor, not under it"""
    for J in [j for j in m.order if j.startswith("Arm")]:
        kids = [J]
        for j in m.order:
            if m.joints[j]["parent"] in kids and j not in kids:
                kids.append(j)
        flesh = lambda: [low(g) for j, g, r, p, e in m.pieces if j in kids and not e and p in (0, 10, 11) and g.v]  # noqa: E731,B023
        if not flesh() or min(flesh()) > -0.03:
            continue
        for turnat in [j for j in kids if j.startswith("Fore")][:1] + [J]:
            part = [turnat] + [j for j in kids[kids.index(turnat) + 1:]] if turnat in kids else kids
            at = np.asarray(m.joints[turnat]["at"], float)
            V = np.concatenate([np.asarray(g.v, float) for j, g, r, p, e in m.pieces if j in part and not e and p in (0, 10, 11) and g.v]) - at
            a = next((a for a in np.radians(np.arange(2, 74, 2)) if (V @ rx(a).T)[:, 1].min() + at[1] > 0.02), None)
            if a is None:
                continue
            T = rx(a)
            m.pieces = [(j, g.move(*(-at)).turn(T).move(*at) if j in part else g, r, p, e) for j, g, r, p, e in m.pieces]
            for j in part:
                m.joints[j]["at"] = at + T @ (np.asarray(m.joints[j]["at"], float) - at)
            for n, (j, q) in list(m.points.items()):
                if j in part:
                    m.points[n] = (j, at + T @ (np.asarray(q, float) - at))
            m.swung = getattr(m, "swung", []) + [turnat]
            break


def arms_up(m):
    """what a hand holds, or wears, off the floor: swung up in the fist, or slid up if that is not enough"""
    for J in [j for j in m.order if j.startswith(ARM)]:
        ix = [i for i, (j, g, r, p, e) in enumerate(m.pieces) if j == J and e and g.v]
        if not ix or min(low(m.pieces[i][1]) for i in ix) > -0.03:
            continue
        hand, elbow = fist(m, J)
        reach = np.linalg.norm(hand - elbow)
        # (a bracer stays on its arm: what is nearer to the elbow than to the hand)
        held = [i for i in ix if np.linalg.norm(np.mean(m.pieces[i][1].v, 0) - elbow) > 0.8 * reach or low(m.pieces[i][1]) < -0.03]
        V = np.concatenate([np.asarray(m.pieces[i][1].v, float) for i in held]) - hand
        # (the way it already leans; forward if it hangs straight down)
        ways = [np.radians(a) for a in range(2, 66, 2)]
        best = next((s * a for a in ways for s in (1, -1) if (V @ rx(s * a).T)[:, 1].min() + hand[1] > 0.03), None)
        if best is not None and hand[1] > 0.1:
            T = rx(best)
            turn = lambda g: g.move(*(-hand)).turn(T).move(*hand)  # noqa: E731
            pt = lambda q: hand + T @ (np.asarray(q, float) - hand)  # noqa: E731
        else:
            up = np.array([0, 0.03 - min(low(m.pieces[i][1]) for i in held), 0])
            turn = lambda g: g.move(*up)  # noqa: E731
            pt = lambda q: np.asarray(q, float) + up  # noqa: E731
        boxes = [m.pieces[i][1].bounds() for i in held]
        for i in held:
            j, g, r, p, e = m.pieces[i]
            m.pieces[i] = (j, turn(g), r, p, e)
        for n, (j, q) in list(m.points.items()):
            if j == J and any((np.asarray(q) >= a - 0.05).all() and (np.asarray(q) <= b + 0.05).all() for a, b in boxes):
                m.points[n] = (j, pt(q))
        m.swung = getattr(m, "swung", []) + [J]


def share(v, w, q):
    """the weighted quantile"""
    o = np.argsort(v)
    c = np.cumsum(w[o])
    return float(v[o][min(len(o) - 1, int(np.searchsorted(c, q * c[-1])))])


def cross(a, b):
    """(np.cross, which takes five times as long over a handful)"""
    return np.stack([a[..., 1] * b[..., 2] - a[..., 2] * b[..., 1], a[..., 2] * b[..., 0] - a[..., 0] * b[..., 2], a[..., 0] * b[..., 1] - a[..., 1] * b[..., 0]], -1)


def corners(g):
    """a gear's faces, those with as many corners together: (faces, corners, 3)"""
    V, by = np.asarray(g.v, float), {}
    for f in g.f:
        by.setdefault(len(f), []).append(f)
    return [V[np.array(F)] for F in by.values()]


def skin(m, want, even=False):
    """(middles, areas) of the faces `want(joint, gear)` picks, whole and unhurt (even: strewn over
    each face to its corners, as tests/boss_stand strews them)"""
    P, A_ = [], []
    for j, g, r, p, e in m.pieces:
        if p not in (0, 10, 11) or r > 3 or not g.f or not want(j, e):
            continue
        for Q in corners(g):
            n = Q.shape[1]
            if n < 3:
                continue
            E = Q[:, 1:] - Q[:, :1]
            N = cross(E[:, :-1], E[:, 1:])
            if even:
                T = np.stack([np.repeat(Q[:, :1], n - 2, 1), Q[:, 1:-1], Q[:, 2:]], 2)
                c = T.mean(2, keepdims=True)
                w = np.repeat(np.linalg.norm(N, axis=-1).reshape(-1) / 24, 3)
                for t in (0.27, 0.42, 0.58, 0.73):
                    P.append((c + (T - c) * t).reshape(-1, 3))
                    A_.append(w)
                continue
            a = np.linalg.norm(N.sum(1), axis=-1) / 2
            c = Q.mean(1)
            # (a big face counts at its corners too)
            P += [c, ((Q + c[:, None]) / 2).reshape(-1, 3)]
            A_ += [a * 0.5, np.repeat(a * 0.5 / n, n)]
    if not P:
        return np.array([]), np.array([])
    return np.concatenate(P), np.concatenate(A_)


def rods(m, far=0.7):
    """a joint that turns clear of the piece it hangs on gets a rod to it: a face of a totem on the post
    through them all, an engine's arm on its axle"""
    from mk_core import limb

    for n in m.order:
        j = m.joints[n]
        pa = j["parent"]
        if pa is None or n.startswith(("Orb", "Whirl", "Tumble", "Look", "Pulse")):
            continue
        at = np.asarray(j["at"], float)
        V, S = [], {}
        for J, g, r, p, e in m.pieces:
            if J == pa and r == 0 and p in (0, 10, 11) and g.f:
                V.append(np.asarray(g.v, float))
                for q in corners(g):
                    V += [q.mean(1), ((q + np.roll(q, 1, 1)) / 2).reshape(-1, 3)]
                for s in g.s:
                    S[s] = S.get(s, 0) + 1
        if not V:
            continue
        V = np.concatenate(V)
        d = np.linalg.norm(V - at, axis=1)
        if d.min() <= far:
            continue
        to = V[d.argmin()]
        slot = max((s for s in S if s not in m.glow and s not in m.clear), key=S.get, default=None)
        if slot is None:
            continue
        way = (to - at) / d.min()
        m.add(pa, limb(slot, [at - way * 0.1, to + way * 0.25], 0.16, n=6, sq=0, box=1.0))
        m.rodded = getattr(m, "rodded", []) + ["%s %.1f" % (n, d.min())]


def soles(m):
    """where each leg touches the floor (its lowest point; a flat foot's toe and heel too): the animator
    keeps those on it"""
    has = lambda j: any(J == j for J, *_ in m.pieces)  # noqa: E731
    k = 0
    asis = getattr(m, "asis", False)  # (one that came finished walks on whatever of it stands on the floor)
    lowest = lambda j: min((float(np.asarray(g.v)[:, 1].min()) for J, g, *_ in m.pieces if J == j and g.v), default=9.0)  # noqa: E731
    for n in [n for n in m.order if (n.startswith("Leg") and n[3:4] in "RL") or (asis and n.startswith(("Arm", "Tendril", "Tail")) and lowest(n) < 0.12)]:
        line, more = [n], True
        while more:
            nxt = next((c for c in m.order if m.joints[c]["parent"] == line[-1] and c.startswith(("Shin", "Foot", "Leg")) and has(c)), None)
            more = nxt is not None
            if more:
                line.append(nxt)
        J = line[-1]
        V = [np.asarray(g.v, float) for j, g, r, p, e in m.pieces if j == J and p in (0, 10, 11) and r <= 3 and g.v]
        if not V:
            continue
        V = np.concatenate(V)
        lo = V[V[:, 1].argmin()]
        F = V[V[:, 1] < lo[1] + 0.12]
        P = [lo]
        for q in (F[F[:, 2].argmin()], F[F[:, 2].argmax()]):
            if min(np.linalg.norm(q - p) for p in P) > 0.25:
                P.append(q)
        for q in P:
            k += 1
            m.points["Sole%d" % k] = (J, np.array(q))


def stand(m, boss):
    k = m.kind
    m.was, m.rootZ = m.root[1], 0.0
    hip = k["hip"] / m.size + m.rootY - k["rootY"] / m.size
    hover = hip - (m.rootY - m.root[1] / 2)
    if m.id.startswith(("ride_", "mount_")):
        m.hip = hip
        return m
    gait = k.get("gait")
    legs = any(j.startswith("Leg") for j in m.order)
    if gait not in HOVER or m.id.startswith("wb_") or (boss and legs and gait in LEGGED):
        hover = 0.0
    m.hover = hover
    asis = getattr(m, "asis", False)  # (a model that came finished, glb_pack.py: only its box and its soles)
    if not asis:
        rods(m)
    f = feet(m)
    if f is not None and abs(f) > 0.01 and hover == 0 and not asis:
        m.shift(-f)
        fists_up(m)
        arms_up(m)
    thin = lambda j: j.startswith(THIN)  # noqa: E731
    P, W = skin(m, lambda j, e: not thin(j) and not j.startswith(LIMB))
    B, WB = skin(m, lambda j, e: not thin(j) and not j.startswith(LEG + ("Mand", "Jaw")) and not (e and j.startswith(ARM)))
    if not len(B):
        B, WB = skin(m, lambda j, e: True)
    if not len(P) or W.sum() < 0.2 * WB.sum():
        P, W = B, WB
    q = lambda ax, a, X=P, w=W: share(X[:, ax], w, a)  # noqa: E731
    bottom0 = m.rootY - m.root[1] / 2
    wide = sorted((abs(q(0, 0.04)), abs(q(0, 0.96))))
    half = max(0.2 * wide[0] + 0.8 * wide[1], min(abs(q(0, 0.06, B, WB)), abs(q(0, 0.94, B, WB))))
    z0, z1 = min(q(2, 0.04), q(2, 0.08, B, WB)), max(q(2, 0.96), q(2, 0.92, B, WB))
    top = q(1, 0.97)
    H, wh = skin(m, lambda j, e: j.startswith("Head"))
    if len(H):
        top = max(top, share(H[:, 1], wh, 0.86))
        z0 = min(z0, share(H[:, 2], wh, 0.25))
    # (what is mostly rings and stones round a small heart is hit where they are)
    lap = [ax for ax in range(3)] if any(j.startswith(("Orb", "Whirl", "Tumble")) for j in m.order) else []
    if lap:
        O, wo = skin(m, lambda j, e: j.startswith(("Orb", "Whirl", "Tumble")) or not (thin(j) or j.startswith(LIMB)))
        half = max(half, min(abs(share(O[:, 0], wo, 0.12)), abs(share(O[:, 0], wo, 0.88))))
        z0, z1 = min(z0, share(O[:, 2], wo, 0.12)), max(z1, share(O[:, 2], wo, 0.88))
        top = max(top, share(O[:, 1], wo, 0.9))
    # (four fifths of the trunk and head at the least, whatever its shape)
    E, WE = skin(m, lambda j, e: not thin(j) and not j.startswith(LIMB), True)
    for _ in range(12):
        if not len(E):
            break
        inn = (np.abs(E[:, 0]) <= half * 1.1) & (E[:, 1] <= top + 0.05 * top) & (E[:, 2] >= z0 - 0.06 * (z1 - z0)) & (E[:, 2] <= z1 + 0.06 * (z1 - z0))
        if WE[inn].sum() >= 0.84 * WE.sum():
            break
        half, top = half * 1.03, min(top * 1.03, m.bounds()[1][1])
        z0, z1 = z0 - 0.02 * (z1 - z0), z1 + 0.02 * (z1 - z0)
    tall = m.bounds()[1][1]
    bottom = max(q(1, 0.04), min(0.3, 0.1 * tall))
    if not boss:
        bottom = min(bottom0, bottom)
    if legs:  # (down over its thighs: a Hunter's blow comes in at the height of a giant's knee)
        bottom = min(bottom, max(0.6 * bottom, 0.35))
    bottom = max(0.08, bottom)
    m.root = (max(0.3, 2 * half), max(0.4, top - bottom), max(0.3, z1 - z0))
    m.rootY, m.rootZ = (top + bottom) / 2, (z0 + z1) / 2
    m.hip = bottom + hover
    soles(m)
    return m
