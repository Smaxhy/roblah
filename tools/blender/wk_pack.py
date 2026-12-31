"""
WEAPON KIT, THE PACKER (BitLeveling): the designs of weapons_kit.py (and wk_families.py) into
src/shared/Hunter/WeaponPack: Weapons01.luau.. (the meshes' text), Designs.luau (what each weapon is
made of) and init.luau (the index, the same rows as Hunter/KitPack's). Its own folder, so the
character kit's packer (pack_kit.py) and this one never touch each other's files.

A weapon mesh (Hunter/KitCodec reads it: version 2), before deflating, little-endian:
    u8 version (2), u8 0, u16 pairs, u16 vertices, u16 triangles, f32 x 3 its size in studs
    positions on a grid of 4096 in its box, each the step from the vertex before (mod 4096), as
    planes: the low bytes of every X, then Y, then Z, then their high bytes
    indices: 3 per triangle, each a varint: 0 = the next new vertex, k = (the next new one) - k
    u8 colours, r g b each (multipliers over the MeshPart's own Color), then one u8 a triangle
The first `pairs` triangles stand for two: themselves and their mirror across X (a blade's other
side), which the reader adds. Faces are flat: no normals are stored. Identical meshes (a pair's, a
guard two families share) are stored once. The meshes are named w1, w2... in the index's order.
"""

import gzip
import hashlib
import json
import os
import struct

import numpy as np

import pack_kit as pk

ROOT = pk.ROOT
DEST = os.path.join(ROOT, "src", "shared", "Hunter", "WeaponPack")
OUT = pk.OUT
MODULE_BYTES = 190_000
# THE SECOND PACK (weapons_kit.py pack more): the weapons of wk_each_g.py, in files of their own beside
# the first, so the two never touch each other's: More.luau, MoreDesigns.luau, WeaponsMore01.luau..
MORE_FROM = 5000  # (its meshes are named w5001 and on)
# AND THE CARNIVAL'S (carnival_items.py pack): six that came finished, w9001 and on.
# each pack: where its numbers start, its modules' name, its designs' and its index's, the out/ files' tail
PACKS = {
    "": (0, "Weapons", "Designs", "init", ""),
    "more": (MORE_FROM, "WeaponsMore", "MoreDesigns", "More", "_more"),
    "carnival": (9000, "WeaponsCarnival", "CarnivalDesigns", "Carnival", "_carnival"),
    "sky": (9500, "WeaponsSky", "SkyDesigns", "Sky", "_sky"),  # (the Shattered Sky's: sky_items.py)
}


def pack_of(f):
    """whose file that is"""
    return "sky" if "Sky" in f else "carnival" if "Carnival" in f else "more" if f.startswith(("More", "WeaponsMore")) else ""


def flat_mesh(g):
    """welded, triangulated, in the unit box -> v (unit), t, colours, index per triangle, mid, size"""
    v = np.array(g.v, float)
    q = np.round(v, 4)
    uniq, inv = np.unique(q, axis=0, return_inverse=True)
    inv = inv.reshape(-1)
    tris, cols = [], []
    pal, pi = [], {}
    for f, t in zip(g.f, g.t):
        c = t if isinstance(t, (tuple, list, np.ndarray)) else (t, t, t)
        c = tuple(int(round(max(0, min(1, x)) * 18)) * 255 // 18 for x in c)
        if c not in pi:
            if len(pal) >= 200:
                c = min(pal, key=lambda p: sum((a - b) ** 2 for a, b in zip(p, c)))
            else:
                pi[c] = len(pal)
                pal.append(c)
        for i in range(1, len(f) - 1):
            a, b, d = inv[f[0]], inv[f[i]], inv[f[i + 1]]
            if a == b or b == d or a == d:
                continue
            n = np.cross(uniq[b] - uniq[a], uniq[d] - uniq[a])
            if np.linalg.norm(n) < 1e-7:
                continue
            tris.append((int(a), int(b), int(d)))
            cols.append(pi[c])
    t = np.array(tris, dtype=np.int64)
    used = np.unique(t)
    v = uniq[used]
    remap = np.full(len(uniq), -1)
    remap[used] = np.arange(len(used))
    t = remap[t]
    lo, hi = v.min(0), v.max(0)
    size = np.maximum(hi - lo, 0.004)
    mid = (lo + hi) / 2
    return (v - mid) / size, t, pal, cols, mid, size


GRID = 4095
FAR_TRIS = 4000  # the most triangles a weapon on someone else has: past it its finest pieces get a second, lighter mesh


def lighter(v, t, cols, size, k):
    """a mesh with about k of its triangles (Blender's collapse), each face its colour still"""
    import bpy

    me = bpy.data.meshes.new("lite")
    me.from_pydata([tuple(p) for p in v * size], [], [tuple(int(i) for i in q) for q in t])
    for _ in range(max(cols) + 1):
        me.materials.append(bpy.data.materials.get("lite") or bpy.data.materials.new("lite"))
    me.polygons.foreach_set("material_index", cols)
    ob = bpy.data.objects.new("lite", me)
    bpy.context.scene.collection.objects.link(ob)
    m = ob.modifiers.new("d", "DECIMATE")
    m.ratio = k
    m.use_collapse_triangulate = True
    lo = np.abs(v[:, 0].min() + v[:, 0].max()) < 1e-6
    if lo:  # (a blade: its two sides alike, so they still pack as one)
        m.use_symmetry, m.symmetry_axis = True, "X"
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    q = ev.to_mesh()
    V = np.array([p.co[:] for p in q.vertices])
    T = np.array([p.vertices[:] for p in q.polygons], dtype=np.int64)
    C = [p.material_index for p in q.polygons]
    ev.to_mesh_clear()
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    # (none thinner than the grid it is stored on)
    a = np.linalg.norm(np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]), axis=1)
    ok = a > 1e-5
    T, C = T[ok], [c for c, o in zip(C, ok) if o]
    used = np.unique(T)
    at = np.full(len(V), -1)
    at[used] = np.arange(len(used))
    return np.clip(V[used] / size, -0.5, 0.5), at[T], C


def encode(v, t, pal, cols, size):
    """-> the bytes, and what a reader gets back (vertices in the unit box, triangles, colours)"""
    q = np.clip(np.round((v + 0.5) * GRID), 0, GRID).astype(np.int64)
    # the pairs: a triangle and its mirror image across X
    ids = {}
    for i, p in enumerate(q):
        ids.setdefault(tuple(p), i)
    near = {}
    for p, i in ids.items():
        for dx in (0, -1, 1):
            near.setdefault((p[0] + dx, p[1], p[2]), i)
    rep = [ids[tuple(p)] for p in q]
    mir = [near.get((GRID - p[0], p[1], p[2])) for p in q]
    faces = {}
    for k, tri in enumerate(t.tolist()):
        faces.setdefault(frozenset(rep[i] for i in tri), k)
    used, pairs, rest = set(), [], []
    for k, tri in enumerate(t.tolist()):
        if k in used:
            continue
        m = [mir[i] for i in tri]
        o = faces.get(frozenset(m)) if None not in m and len(set(m)) == 3 else None
        if o is not None and o != k and o not in used and frozenset(m) != frozenset(rep[i] for i in tri):
            used |= {k, o}
            pairs.append(k if q[tri].mean(0)[0] >= GRID / 2 else o)
        else:
            rest.append(k)
    keep = sorted(pairs) + rest
    t = t[keep]
    cols = [cols[k] for k in keep]
    order, seen = [], {}
    for i in t.reshape(-1).tolist():
        if i not in seen:
            seen[i] = len(order)
            order.append(i)
    remap = np.full(len(v), -1, dtype=np.int64)
    remap[order] = np.arange(len(order))
    q, t = q[order], remap[t]
    pu = sorted(set(cols))
    pal = [pal[c] for c in pu]
    cols = [pu.index(c) for c in cols]
    out = bytearray(struct.pack("<BBHHH3f", 2, 0, len(pairs), len(q), len(t), *size))
    d = np.diff(np.concatenate([np.zeros((1, 3), np.int64), q]), axis=0) % (GRID + 1)
    for k in range(3):
        out += (d[:, k] & 255).astype(np.uint8).tobytes()
    for k in range(3):
        out += (d[:, k] >> 8).astype(np.uint8).tobytes()
    nxt = 0
    for i in t.reshape(-1).tolist():
        if i == nxt:
            out.append(0)
            nxt += 1
        else:
            pk.varint(nxt - i, out)
    out.append(len(pal))
    for c in pal:
        out += bytes(c)
    out += bytes(cols)
    # as the reader has it: the mirrors after, their vertices new but for those on the middle
    V = [list(p) for p in q]
    T = t.tolist()
    C = list(cols)
    mp = {}
    for k in range(len(pairs)):
        m = []
        for i in t[k]:
            if abs(2 * q[i][0] - GRID) <= 1:
                m.append(int(i))
            else:
                if i not in mp:
                    mp[i] = len(V)
                    V.append([GRID - q[i][0], q[i][1], q[i][2]])
                m.append(mp[i])
        T.append([m[0], m[2], m[1]])
        C.append(cols[k])
    return bytes(out), np.array(V) / GRID - 0.5, np.array(T), pal, C


def comps(g):
    """a group's separate shapes (faces that share no corner)"""
    ids, first = [], {}
    for p in g.v:
        k = tuple(round(x, 4) for x in p)
        ids.append(first.setdefault(k, len(first)))
    par = list(range(len(first)))

    def root(a):
        while par[a] != a:
            par[a] = par[par[a]]
            a = par[a]
        return a

    for f in g.f:
        for a in f[1:]:
            par[root(ids[a])] = root(ids[f[0]])
    out = {}
    for f in g.f:
        out.setdefault(root(ids[f[0]]), []).append(f)
    return list(out.values())


def slices(v, faces, most):
    pts = [v[sorted({i for f in faces for i in f})]]
    for f in faces:
        for i in range(1, len(f) - 1):
            a, b, c = v[f[0]], v[f[i]], v[f[i + 1]]
            L = max(np.linalg.norm(a - b), np.linalg.norm(b - c), np.linalg.norm(c - a))
            n = int(min(30, L / 0.05))
            for k in range(1, n):
                u = k / n
                pts.append(np.array([a + (b - a) * u, b + (c - b) * u, c + (a - c) * u]))
    p = np.concatenate(pts)
    lo, hi = p.min(0), p.max(0)
    n = max(1, min(most, int(round((hi[1] - lo[1]) / 0.42))))
    sl = []
    for i in range(n):
        a, b = lo[1] + (hi[1] - lo[1]) * i / n, lo[1] + (hi[1] - lo[1]) * (i + 1) / n
        s = p[(p[:, 1] >= a - 1e-6) & (p[:, 1] <= b + 1e-6)]
        if len(s) == 0:
            continue
        l, h = s.min(0), s.max(0)
        sl.append([l[0], a, l[2], h[0], b, h[2]])
    out = [sl[0]]
    for s in sl[1:]:
        o = out[-1]
        if all(abs(s[k] - o[k]) < 0.06 for k in (0, 2, 3, 5)):
            out[-1] = [min(o[0], s[0]), o[1], min(o[2], s[2]), max(o[3], s[3]), s[4], max(o[5], s[5])]
        else:
            out.append(s)
    return out


def boxes_of(g, most, count=4, floor=0.0):
    """a few plain blocks for a group: its biggest shapes, the long ones sliced along Y (the
    parts-only look, and what the holsters rest on the body)"""
    v = np.array(g.v, float)
    cs = []
    for faces in comps(g):
        p = v[sorted({i for f in faces for i in f})]
        d = np.sort(p.max(0) - p.min(0))
        cs.append((d[1] * d[2] + 0.02 * d[2], faces))
    cs.sort(key=lambda c: -c[0])
    top = cs[0][0]
    out = []
    for a, faces in cs:
        if len(out) >= count or a < top * 0.12 or a < floor:
            break
        bs = slices(v, faces, max(1, min(most, count - len(out))))
        if len(bs) == 1:
            # (a star or a hoop hardly fills its box: a smaller block for one, none for the other)
            b = bs[0]
            ar = np.zeros(3)
            for f in faces:
                for i in range(1, len(f) - 1):
                    ar += np.abs(np.cross(v[f[i]] - v[f[0]], v[f[i + 1]] - v[f[0]])) / 4
            d = [b[k + 3] - b[k] for k in range(3)]
            thin = int(np.argmin(d))
            o = [k for k in range(3) if k != thin]
            fill = ar[thin] / max(1e-6, d[o[0]] * d[o[1]])
            if fill < 0.24:
                continue
            if fill < 0.62:
                for k in o:
                    c, w = (b[k] + b[k + 3]) / 2, d[k] / 2 * fill ** 0.5
                    b[k], b[k + 3] = c - w, c + w
        for b in bs:
            # (one inside another says nothing more)
            if any(all(b[k] >= o[k] - 0.03 for k in range(3)) and all(b[k] <= o[k] + 0.03 for k in range(3, 6)) for o in out):
                continue
            out.append(b)
    return [([(b[k] + b[k + 3]) / 2 for k in range(3)], [max(0.03, b[k + 3] - b[k]) for k in range(3)]) for b in out]


def num(x):
    s = ("%.3f" % x).rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


HEAD = """--[[
	%s (generated by tools/blender/MAKER pack: don't edit by hand).
%s]]
"""
MATS = ["SmoothPlastic", "Neon", "Metal", "Fabric"]


def n3(x):
    """a length in thousandths of a stud"""
    return str(int(round(float(x) * 1000)))


def col_text(c):
    return c if isinstance(c, str) else "%02x%02x%02x" % tuple(int(x) for x in c)


def main(designs, more=False, families=None):
    """designs: {id: fn -> Design}; more: into the second pack (or a pack's name); families: {id: family}, for what
    weapon_list.json does not have yet"""
    from wk_marks import set_marks

    listed = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "out", "weapon_list.json")))
    family = {x.get("kit") or x["id"]: x["family"] for x in listed}
    family.update(families or {})
    which = more if isinstance(more, str) else "more" if more else ""
    marks = {}
    os.makedirs(DEST, exist_ok=True)
    meshes, order, by_hash = {}, [], {}
    base, tag, top_name, idx, tail = PACKS[which]
    head = HEAD.replace("MAKER", "sky_items.py" if which == "sky" else "carnival_items.py" if which == "carnival" else "weapons_kit.py")
    ours = lambda f: f.endswith(".luau") and pack_of(f) == which
    lines, stats, pics = [], {}, {}
    for id, fn in designs.items():
        d = fn().finish()
        note = set_marks(d, family.get(id) or id.rsplit("_", 1)[0])
        if note:
            marks[id] = note
        rows, boxes = [], []
        whole = sum(len(q) - 2 for g in d.groups.values() for q in g.f) * (2 if d.both else 1)
        far = FAR_TRIS / whole if whole > FAR_TRIS * 1.1 else None
        ymin, ymax = 1e9, -1e9
        for key in sorted(d.groups, key=lambda k: (k[0], k[2] or "", k[1])):
            limb, grp, pv = key
            g = d.groups[key]
            if not g.f:
                continue
            v, t, pal, cols, mid, size = flat_mesh(g)

            def keep(v, t, cols):
                raw, V, T, pal2, C = encode(v, t, pal, cols, size)
                h = hashlib.md5(raw).hexdigest()
                if h not in by_hash:
                    name = "w%d" % (base + len(order) + 1)
                    packed = pk.deflate(raw)
                    meshes[name] = {"text": pk.text85(packed), "bytes": len(packed), "raw": len(raw), "nv": len(V), "nt": len(T), "group": grp}
                    pics[name] = {"v": np.round(V, 5).reshape(-1).tolist(), "t": T.reshape(-1).tolist(), "pal": pal2, "c": C}
                    order.append(name)
                    by_hash[h] = name
                return by_hash[h]

            mesh = keep(v, t, cols)
            lite = None
            if far and len(t) > 150:
                lite = keep(*lighter(v, t, cols, size, far * 0.93))
            col = d.colours[grp]
            rows.append(" ".join([mesh, limb, *map(n3, mid), *map(n3, size), col_text(col), str(MATS.index(d.mats[grp])), str(int(round(d.refl[grp] * 100))), pv or "-", grp, "1" if grp == "edge" else "0"] + ([lite] if lite else [])))
            if grp != "edge" and grp not in d.info.get("nobox", ()):
                small = pv or d.mats[grp] == "Neon"
                most = d.slices.get(grp, 2 if small else 5)
                for m, s in boxes_of(g, most, d.info.get("blocks", {}).get(grp, 2 if pv else 3 if small else 5)):
                    boxes.append((s[0] * s[1] * s[2] * (50 if grp == "grip" else 1), " ".join([limb, *map(n3, m), *map(n3, s), col_text(col), str(MATS.index(d.mats[grp])), pv or "-"])))
            if not pv:
                ymin, ymax = min(ymin, mid[1] - size[1] / 2), max(ymax, mid[1] + size[1] / 2)
        if ymin > ymax:
            ymin, ymax = -0.4, 0.4
        # (at most fourteen plain blocks: the biggest)
        boxes.sort(key=lambda b: -b[0])
        boxes = [b[1] for b in boxes[: d.info.get("maxblocks", 14)]]
        # (and what must be there however small it is: what the hand holds it by. arm, group, middle, size, pivot)
        for limb, grp, m, z, pv in d.info.get("also", ()):
            boxes.append(" ".join([limb, *map(n3, m), *map(n3, z), col_text(d.colours[grp]), str(MATS.index(d.mats[grp])), pv or "-"]))
        pts = [" ".join([k, lb, *map(n3, p)]) for k, (lb, p) in d.points.items()]
        v3 = lambda q: ",".join(num(x) for x in q) if q else "-"
        pvs = [" ".join([k, p["limb"], *map(n3, p["at"]), v3(p["spin"]), v3(p["sway"]), v3(p["rest"]), v3(p.get("level")), num(p["bob"] or 0), num(p["period"])]) for k, p in d.pivots.items()]
        info = ["hold=" + d.hold, "tip=" + n3(ymax), "tail=" + n3(-ymin)] + (["both=1"] if d.both else []) + ["%s=%s" % (k, "1" if d.info[k] is True else d.info[k]) for k in ("oneEdge", "hand", "tilt", "carry", "flat", "view") if d.info.get(k)]
        lines.append('\t%s = "%s",' % (id, "|".join([" ".join(info), ";".join(rows), ";".join(boxes), ";".join(pts), ";".join(pvs)])))
        stats[id] = {"tris": sum(meshes[r.split(" ")[0]]["nt"] for r in rows), "parts": len(rows), "boxes": len(boxes)}
    for f in os.listdir(DEST):
        if ours(f):
            os.remove(os.path.join(DEST, f))
    mods, chunk, size, first = [], [], 0, []

    def flush():
        nonlocal chunk, size
        if chunk:
            mod = "%s%02d" % (tag, len(mods) + 1)
            body = [head % ("THE WEAPONS' MESHES, PACKED", "\tHunter/KitCodec unpacks them; Hunter/KitFromData builds a weapon's when it is seen.\n"), "return {"]
            for n in chunk:
                body.append("\t%s = [[%s]]," % (n, meshes[n]["text"]))
            open(os.path.join(DEST, mod + ".luau"), "w").write("\n".join(body) + "\n}\n")
            mods.append(mod)
            first.append(int(chunk[0][1:]) - base)
            chunk, size = [], 0

    for n in order:
        if size + len(meshes[n]["text"]) > MODULE_BYTES:
            flush()
        chunk.append(n)
        size += len(meshes[n]["text"])
    flush()
    rows = ["%d,%d,%d,%d" % (meshes[n]["bytes"], meshes[n]["raw"], meshes[n]["nv"], meshes[n]["nt"]) for n in order]
    text = "\n".join("\t\t.. " * (i > 0) + '"%s;"' % ";".join(rows[i:i + 60]) for i in range(0, len(rows), 60)) if rows else '""'
    open(os.path.join(DEST, idx + ".luau"), "w").write(head % ("THE WEAPONS INSIDE THE PLACE: the index" + (" of the %s pack (its meshes are named w%d and on)" % ("second" if which == "more" else which, base + 1) if more else ""), "\tMesh w1, w2...: its packed bytes, unpacked bytes, vertices, triangles (Hunter/KitCodec.arms reads\n\tthem); modules: { name, the first mesh in it }. Designs.luau beside this is what each weapon is\n\tmade of (Hunter/WeaponKit builds it).\n")
           + "return {\n\tformat = 2,\n%s\tmodules = { %s },\n\tmeshes = %s,\n}\n" % ("\tfrom = %d,\n" % base if more else "", ", ".join('{ "%s", %d }' % m for m in zip(mods, first)), text))
    top = head % ("WHAT EACH WEAPON IS MADE OF", """	Hunter/WeaponKit reads a line when its weapon is first built. In design space (thousandths of a
	stud): the grip's middle is 0, +Y the tip, X the thin way, -Z the edge. Its parts, between bars:
	what it is (hold, tip, tail...); its pieces (mesh, arm, middle, size, colour or colour slot,
	material, reflectance, pivot, piece, fine, its lighter mesh if it has one); its plain blocks (arm, middle, size, colour, material,
	pivot), which show without the meshes and are what a holster lays on the body; the points effects
	start from (name, arm, place); the pivots of what floats (name, arm, place, spin, sway, rest,
	level, bob, period).
""")
    open(os.path.join(DEST, top_name + ".luau"), "w").write(top + "return {\n" + "\n".join(lines) + "\n}\n")
    with gzip.open(os.path.join(OUT, "weapon_mesh%s.json.gz" % tail), "wt", compresslevel=9) as f:
        json.dump(pics, f, separators=(",", ":"))
    tot = sum(os.path.getsize(os.path.join(DEST, f)) for f in os.listdir(DEST) if ours(f))
    print("%d designs, %d meshes, %d triangles, %.0f KB of Luau in %s" % (len(stats), len(order), sum(m["nt"] for m in meshes.values()), tot / 1e3, os.path.relpath(DEST, ROOT)))
    by = {}
    for m in meshes.values():
        by.setdefault(m["group"], [0, 0, 0])
        by[m["group"]][0] += 1
        by[m["group"]][1] += m["nt"]
        by[m["group"]][2] += len(m["text"])
    print("  " + ", ".join("%s %d/%dk/%dKB" % (k, a, b // 1000, c // 1000) for k, (a, b, c) in sorted(by.items(), key=lambda e: -e[1][2])))
    for id, s in list(stats.items())[:12]:
        print("  %-16s %5d triangles, %2d MeshParts, %2d plain parts" % (id, s["tris"], s["parts"], s["boxes"]))
    json.dump(stats, open(os.path.join(OUT, "weapon_pack%s.json" % tail), "w"), indent=0)
    print("  marks put right on %d designs%s" % (len(marks), "" if os.environ.get("WK_MARKS") else " (WK_MARKS=<file.json> lists them)"))
    if os.environ.get("WK_MARKS"):
        json.dump(marks, open(os.environ["WK_MARKS"], "w"), indent=0)
