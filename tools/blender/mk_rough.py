"""
MONSTER KIT, WITHOUT ITS MESHES (BitLeveling): each design as Roblox's own shapes (fit_solids.py), joint by
joint, what counts most first.
"""
import numpy as np

import fit_solids as FS

# (a monster is met from the front, now and then from the side, seldom from behind)
LOOKS = (((0.45, 0.18, -1), 1.6), ((-0.45, 0.18, -1), 1.6), ((1, 0.1, -0.1), 1.0), ((-1, 0.1, -0.1), 1.0), ((0.3, 0.5, 1), 0.7))
LOOK = dict.fromkeys(("stone", "rock", "ice", "crystal", "brick", "gem", "slab", "bark"), "stone")
LOOK |= dict.fromkeys(("metal", "iron", "brass", "steel", "plate", "gold", "armor", "wood"), "metal")
LOOK |= dict.fromkeys(("cloth", "robe", "cape", "cloak", "rag", "leather", "banner", "wing", "sash", "scarf", "belt", "shirt", "coat", "dress"), "cloth")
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


def rough(m, most, on=lambda r, p: p in (0, 10)):
    V, T, paint, tone, group, slots, gs = mesh(m, on)
    pal = [FS.ink(m.slots[s], "glow" if s in m.glow else "clear" if s in m.clear else next((k for w, k in LOOK.items() if s.startswith(w)), ""), 0.45 if s in m.clear else 0.0) for s in slots]
    heads = np.array([m.order[gs[k][0]].startswith(("Head", "Neck", "Body")) for k in range(len(gs))])
    face = np.array([s.startswith(FACE) for s in slots])
    return FS.fit(V, T, paint, pal, group, tone, most=most, views=LOOKS, keep=heads[group] & face[paint]), slots, gs
