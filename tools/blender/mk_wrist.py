"""THE WRIST. A weapon held nearly upright turned with the arm that struck, and pointed back over the
shoulder as the blow landed: the fist hit. Everything such a hand holds hangs on a joint of its own now,
HandR or HandL, at the place the fist holds it by; nothing stands otherwise at rest. client/MonsterMoves
turns it so that the blade points at whoever is struck. It reads two points of the design:
  TipR / TipL    where the blade points, from the joint
  EdgeR / EdgeL  which side of it cuts (EdgesR where either side does, HookR a scythe's; none for what thrusts)
mk_pack.main calls wrists() on every design, last of all (nothing is built again for it)."""
import math

import numpy as np

UNDER = 62  # degrees from upright, forward: held lower than that a weapon points well enough as it is
THRUSTS = {"spear", "trident", "lance", "javelin", "pike"}
THRUST = {"inv_isaura", "skeleton_pikeman"}
HOOKS = {"scythe", "sickle"}  # (the blade stands off the shaft: its own end is the tip)
HOOK = {"inv_marrowen"}
NOT = {"bow", "crossbow", "sling", "whip", "none"}
# looks like a weapon and isn't: a mask on a stick, half a gate, a sheet of glass, a door
LEAVE = {("tb_opera", "L"), ("mid_firstgate", "L"), ("mid_obsidian", "L"), ("hc_hrimgar", "L")}


def unit(v):
    v = np.asarray(v, float)
    return v / max(1e-9, float(np.linalg.norm(v)))


def fist(m, J):
    at = np.asarray(m.joints[J]["at"], float)
    V = [np.asarray(g.v, float) for j, g, r, p, e in m.pieces if j == J and not e and p in (0, 10) and g.v]
    if not V:
        return None
    V = np.concatenate(V)
    d = np.linalg.norm(V - at, axis=1)
    return V[d >= np.quantile(d, 0.75)].mean(0), at, float(d.max()), V


def weapon(m, J):
    """what the hand on J holds: { ix its pieces, at the place it is held by, tip, edge or None, both } or None"""
    f = fist(m, J)
    if f is None:
        return None
    hand, elbow, long, flesh = f
    way = unit(hand - elbow)
    off = lambda V: np.linalg.norm((V - elbow) - np.outer((V - elbow) @ way, way), axis=1).max()  # noqa: E731
    wide = off(flesh)
    ix = []
    for i, (j, g, r, p, e) in enumerate(m.pieces):
        if j == J and e and g.v:
            V = np.asarray(g.v, float)
            if float(np.linalg.norm(np.ptp(V, 0))) > 1.35 * long and off(V) > 1.5 * wide:
                ix.append(i)
    # (the first form's, if it has one there)
    main = [i for i in ix if m.pieces[i][3] in (0, 10)] or ix
    if not main:
        return None
    V = np.concatenate([np.asarray(m.pieces[i][1].v, float) for i in main])
    mid = V.mean(0)
    U, S, W = np.linalg.svd(V - mid, full_matrices=False)
    a = W[0]
    t = (V - hand) @ a
    if -t.min() > t.max():
        a, t = -a, -t
    size = np.sort(np.ptp((V - mid) @ W.T, 0))[::-1]
    L, down = float(t.max()), float(-t.min())
    if size[1] > 0.4 * size[0] and down > 0.55 * L or size[1] > 0.66 * size[0] and L < 1.6 * long:
        return None  # (a shield, a great glove: as much of it below the hand as above)
    # (where the fist is round it: its cut across there, every edge that goes through)
    cut = []
    for i in main:
        g = m.pieces[i][1]
        P = np.asarray(g.v, float)
        q = (P - hand) @ a
        for f in g.f:
            for x, y in zip(f, list(f[1:]) + [f[0]]):
                if q[x] * q[y] <= 0 and q[x] != q[y]:
                    cut.append(P[x] + (P[y] - P[x]) * q[x] / (q[x] - q[y]))
    if not cut:
        return None  # (it isn't in the hand)
    cut = np.array(cut)
    cut = cut[np.linalg.norm(cut - hand, axis=1) < max(0.6, 1.1 * wide)]
    if not len(cut):
        return None
    at = (cut.min(0) + cut.max(0)) / 2
    at = at + a * float((hand - at) @ a)
    return dict(ix=ix, main=main, V=V, a=a, at=at, L=L, long=long, wide=wide, size=size)


def aim(w, thrusts, hooks):
    """its tip and its edge, from where it is held"""
    V, a = w["V"] - w["at"], w["a"]
    t = V @ a
    side = V - np.outer(t, a)
    if hooks:
        k = int(np.argmax(np.linalg.norm(side, axis=1) * (t > 0.3 * t.max())))
        b = unit(V[k])
        e = unit(side[k])
        return V[k], unit(e - b * float(e @ b)), False
    top = V[t > 0.8 * t.max()]
    c = (top.min(0) + top.max(0)) / 2
    b = unit(c)
    tip = b * float((V @ b).max())
    if thrusts:
        return tip, None, True
    q = V[t > 0.5 * t.max()]
    q = q - np.outer(q @ b, b)
    x = unit(np.cross(b, (0, 0, 1) if abs(b[2]) < 0.9 else (1, 0, 0)))
    y = np.cross(b, x)
    best = max(np.radians(range(0, 180, 6)), key=lambda r: float(np.ptp(q @ (x * math.cos(r) + y * math.sin(r)))))
    e = x * math.cos(best) + y * math.sin(best)
    d = q @ e
    lo, hi = float(-d.min()), float(d.max())
    if hi < lo:
        e, lo, hi = -e, hi, lo
    both = lo > 0.7 * hi
    return tip, e, both


def pitch(tip):
    b = unit(tip)
    return math.degrees(math.atan2(-b[2], b[1]))


def wrists(m, boss):
    """gives m its wrists; what was done, for the packer's report"""
    done = []
    b = m.kind.get("b") or {} if isinstance(getattr(m, "kind", None), dict) else {}
    far = m.kind.get("atk") in ("shoot", "cast")
    if far and not boss:
        return done
    for S in "RL":
        J = next((j + S for j in ("Hand", "Fore", "Arm") if j + S in m.joints), None)
        if not J or (m.id, S) in LEAVE:
            continue
        name = b.get("weapon") if S == "R" or b.get("twin") else None
        if name in NOT or far and S == "L":
            continue  # (a bow is held up as it is)
        w = weapon(m, J)
        if not w or any(x.startswith(("shield", "door")) for i in w["ix"] for x in m.pieces[i][1].s):
            continue  # (nor is a shield)
        tip, edge, both = aim(w, m.id in THRUST or name in THRUSTS, m.id in HOOK or name in HOOKS)
        up = pitch(w["a"] if m.id in HOOK or name in HOOKS else tip)
        if not -80 < up < UNDER:
            continue
        H = "Hand" + S
        if J != H:
            V = w["V"]
            for i, (j, g, r, p, e) in enumerate(m.pieces):
                on = i in w["ix"]
                if j == J and e and g.v and not on:
                    # (a flame on the blade, a tassel, a ring of the shaft's: with it. A bracer stays)
                    q = np.asarray(g.v, float)
                    way = float((q.mean(0) - w["at"]) @ w["a"])
                    gap = float(np.linalg.norm(V[None, :, :] - q[:: max(1, len(q) // 40), None, :], axis=2).min(1).max())
                    line = q.mean(0) - w["at"] - w["a"] * way
                    on = abs(way) > 0.75 * w["wide"] and gap < 0.5 * w["wide"] + 0.25 and float(np.linalg.norm(line)) < max(w["wide"], 0.25 * w["L"])
                if on:
                    m.pieces[i] = (H, g, r, p, e)
            m.joint(H, J, w["at"])
            m.order.remove(H)
            m.order.insert(m.order.index(J) + 1, H)
            for c in m.order:
                if m.joints[c]["parent"] == J and c != H:
                    q = np.asarray(m.joints[c]["at"], float)
                    if np.linalg.norm(V - q, axis=1).min() < 0.35 and abs(float((q - w["at"]) @ w["a"])) > 0.8 * w["wide"]:
                        m.joints[c]["parent"] = H
            for n, (j, q) in list(m.points.items()):
                if j == J and np.linalg.norm(V - np.asarray(q, float), axis=1).min() < 0.3:
                    m.points[n] = (H, q)
        at = np.asarray(m.joints[H]["at"], float)
        m.points["Tip" + S] = (H, at + tip)
        if edge is not None:
            kind = "Hook" if m.id in HOOK or name in HOOKS else "Edges" if both else "Edge"
            m.points[kind + S] = (H, at + edge)
        done.append((m.id, S, name, round(up), round(float(np.linalg.norm(tip)), 1), "thrusts" if edge is None else kind))
    return done
