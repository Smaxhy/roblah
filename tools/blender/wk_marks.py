"""WHERE EACH WEAPON'S EFFECTS START: the marks of a finished design, measured against its own mesh and
put right before it is packed (tests/weapon_points_check.luau measures them again in the game's model).

    set_marks(design, family) -> [what was changed]

Every weapon gets Tip, EdgeBase, EdgeTip; what shoots a Muzzle, what casts a Focus; the left hand's
weapon and a shield their own ("EdgeTip@L": the same name, on the left arm)."""
import numpy as np

SHOOT = {"bow", "longbow", "recurve", "compound", "crossbow", "arbalest", "handbows", "blowgun"}
CAST = {"codex", "crystal", "hourglass", "orb", "prism", "quill", "runestones", "staff", "tablet", "tome", "twinorbs", "wand",
        "featherfan", "warfan", "beads", "bell", "censer", "crescent", "dewwand", "harp", "lotus", "mirror", "rod", "scepter", "sundisc", "thurible", "vessel"}
# (their point is not their far end)
HOOKED = {"scythe", "sickles", "warpick", "kusarigama", "karambit", "axes", "axe", "greataxe", "bardiche", "halberd", "throwingaxes", "chakram", "shuriken", "whip", "bolas"}
BLUNT = {"warhammer", "hammer", "mace", "warclub"}


def tris_of(d, limb, floats):
    out = []
    for (lb, g_, pv), g in d.groups.items():
        if lb != limb or (pv and not floats) or not g.f:
            continue
        v = np.array(g.v, float)
        for q in g.f:
            for k in range(1, len(q) - 1):
                out.append((v[q[0]], v[q[k]], v[q[k + 1]]))
    return np.array(out) if out else np.zeros((0, 3, 3))


def nearest(T, p):
    """the closest point of the triangles to p, and how far it is"""
    p = np.array(p, float)
    a, b, c = T[:, 0], T[:, 1], T[:, 2]
    ab, ac, n = b - a, c - a, np.cross(b - a, c - a)
    nn = np.maximum((n * n).sum(1), 1e-18)
    ap = p - a
    w = (np.cross(ab, ap) * n).sum(1) / nn
    v = (np.cross(ap, ac) * n).sum(1) / nn
    inside = (v >= 0) & (w >= 0) & (v + w <= 1)
    best = a + v[:, None] * ab + w[:, None] * ac
    dist = np.where(inside, ((best - p) ** 2).sum(1), np.inf)
    for s, e in ((a, b), (b, c), (c, a)):
        se = e - s
        t = np.clip(((p - s) * se).sum(1) / np.maximum((se * se).sum(1), 1e-18), 0, 1)
        q = s + t[:, None] * se
        dq = ((q - p) ** 2).sum(1)
        m = dq < dist
        best[m], dist[m] = q[m], dq[m]
    i = int(np.argmin(dist))
    return best[i], float(dist[i]) ** 0.5


def middle(g):
    v = np.array(g.v, float)
    c, w = np.zeros(3), 0.0
    for q in g.f:
        for k in range(1, len(q) - 1):
            a, b, e = v[q[0]], v[q[k]], v[q[k + 1]]
            s = np.linalg.norm(np.cross(b - a, e - a))
            c, w = c + (a + b + e) / 3 * s, w + s
    return c / w if w else v.mean(0)


def set_marks(d, family):
    note = []
    hold = d.hold
    way = np.array([0, 0, -1.0] if hold == "bow" else [0, -1.0, 0] if hold in ("worn", "shieldfist") else [0, 1.0, 0])

    def put(name, p, limb="R", why=None):
        d.points[name] = (limb, tuple(float(x) for x in p))
        if why:
            note.append("%s %s" % (name, why))

    def side(limb, at, own):
        """the marks of one arm's weapon; at(name) -> its key"""
        ahead = np.array([0, -1.0, 0]) if limb == "L" and hold == "chain" else way  # (a chain hangs)
        still, full = tris_of(d, limb, False), tris_of(d, limb, True)
        T = still if len(still) else full
        if not len(full):
            return
        V = T.reshape(-1, 3)
        reach = V @ ahead
        far, near_ = float(reach.max()), float(reach.min())
        long = float((V.max(0) - V.min(0)).max())
        get = lambda n: np.array(d.points[at(n)][1]) if at(n) in d.points else None
        end = V[reach > far - 0.04].mean(0)
        tip = get("Tip")
        if hold != "bow":
            if tip is None:
                put(at("Tip"), end, limb, "missing" if own else None)
            elif family not in HOOKED and tip @ ahead < far - max(0.3, long * 0.1):
                put(at("Tip"), end, limb, "%.2f short of the end" % (far - tip @ ahead))
            elif nearest(full, tip)[1] > 0.2:
                q, off = nearest(full, tip)
                put(at("Tip"), q, limb, "%.2f off the model" % off)
            tip = get("Tip")
        # the edge: what the swing's ribbon is as wide as
        eb, et = get("EdgeBase"), get("EdgeTip")
        if eb is None or et is None:
            if own:
                note.append("no edge marks (its trail ran from a guess)")
            low = max(near_, far - 1.5) if hold in ("pole", "rod", "wand") else near_ + 0.05 * (far - near_)
            mid = V[(reach > low - 0.12) & (reach < low + 0.12)]
            base = mid.mean(0) if len(mid) else ahead * low
            put(at("EdgeBase"), nearest(T, base)[0], limb)
            put(at("EdgeTip"), tip if hold != "bow" else end, limb)
        elif family in BLUNT and np.linalg.norm(et - eb) < 0.7:
            # (a hammer's face, top to bottom, and on down to its neck)
            was = np.linalg.norm(et - eb)
            z = (eb[2] + et[2]) / 2
            face = V[V[:, 2] < z + 0.12]
            top, foot = face[:, 1].max(), face[:, 1].min()
            foot = min(foot, top - 0.8)
            put(at("EdgeTip"), nearest(T, (0, top, z))[0], limb)
            put(at("EdgeBase"), nearest(T, (0, foot, z * 0.6))[0], limb, "and EdgeTip %.2f apart (a thread of a trail)" % was)
        else:
            for n in ("EdgeBase", "EdgeTip"):
                q, off = nearest(full, get(n))
                if off > 0.12:
                    put(at(n), q, limb, ("%.2f off the model" % off) if off > 0.2 else None)

    shield = hold.startswith("shield")
    side("R", lambda n: n, True)
    left = [k for k in d.groups if k[0] == "L"]
    if left and not d.both:
        if shield:
            T = tris_of(d, "L", False)
            V = T.reshape(-1, 3)
            top, foot = float(V[:, 1].max()), float(V[:, 1].min())
            x = float(V[:, 0].max()) * 0.5
            put("EdgeTip@L", nearest(T, (x, top, 0))[0], "L")
            put("EdgeBase@L", nearest(T, (x, foot, 0))[0], "L")
            note.append("the shield's trail started off it")
            q, off = nearest(T, d.points["ShieldFace"][1])
            put("ShieldFace", (q[0] + 0.12, q[1], q[2]), "L", ("%.2f off the model" % off) if off > 0.35 else None)
        elif d.info.get("mirror") or hold in ("tonfa", "worn"):
            for n in ("Tip", "EdgeBase", "EdgeTip"):
                p = d.points[n][1]
                put(n + "@L", (-p[0], p[1], p[2]), "L")
            note.append("the left hand had no marks of its own")
        else:
            side("L", lambda n: n + "@L", False)
            note.append("the left hand had no marks of its own")
    # every other mark: on the model
    full = tris_of(d, "R", True)
    for n, (lb, p) in list(d.points.items()):
        if n in ("Gem", "Star", "Core", "HammerCore", "Furnace", "StrikeFace", "OffGrip", "Spine") and lb == "R":
            q, off = nearest(full, p)
            most = {"OffGrip": 0.16, "Spine": 0.25, "StrikeFace": 0.2, "Gem": 0.25}.get(n, 0.55)
            if off > most:
                put(n, q, lb, "%.2f off the model" % off)
    if family in SHOOT:
        # (the arrow's or the dart's point, with the bow drawn: what flies starts here)
        put("Muzzle", d.points["Tip"][1])
    elif family in CAST:
        p = None
        for n in ("Star", "Core"):
            if n in d.points and d.points[n][0] == "R":
                p = d.points[n][1]
                break
        if p is None:
            lit = [g for (lb, g_, pv), g in d.groups.items() if lb == "R" and d.mats.get(g_) == "Neon" and g.f]
            p = middle(max(lit, key=lambda g: len(g.f))) if lit else d.points["Tip"][1]
            q, off = nearest(full, p)
            p = p if off < 0.5 else q
        put("Focus", p)
    return note
