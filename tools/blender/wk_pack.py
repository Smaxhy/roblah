"""
WEAPON KIT, THE PACKER (BitLeveling): the designs of weapons_kit.py (and wk_families.py) into
src/shared/Hunter/WeaponPack: Weapons01.luau.. (the meshes' text), Designs.luau (what each weapon is
made of) and init.luau (the index, the same rows as Hunter/KitPack's). Its own folder, so the
character kit's packer (pack_kit.py) and this one never touch each other's files.

A weapon mesh is Hunter/KitCodec's format with two more flags:
    flags 8    flat: no normals are stored, each face's is worked out from its corners
    flags 16   painted: after the triangles, u8 colours (count), count x (r, g, b), then one u8 a
               triangle (which colour): multipliers over the MeshPart's own Color
    flags 32   f32 x 3 after the counts: its size in studs (it's built at that size, so its faces
               light right without the engine stretching their normals)
Identical meshes (a pair, a guard two families share) are stored once.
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
        c = tuple(int(round(max(0, min(1, x)) * 24)) * 255 // 24 for x in c)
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


def encode(v, t, pal, cols, size):
    order, seen = [], {}
    for i in t.reshape(-1).tolist():
        if i not in seen:
            seen[i] = len(order)
            order.append(i)
    remap = np.full(len(v), -1, dtype=np.int64)
    remap[order] = np.arange(len(order))
    v, t = v[order], remap[t]
    out = bytearray(struct.pack("<BBHII3f", 1, 8 | 16 | 32, 0, len(v), len(t), *size))
    q = np.clip(np.round((v + 0.5) * 65535), 0, 65535).astype("<u2")
    for k in range(3):
        out += q[:, k].tobytes()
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
    return bytes(out), v, t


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


def lua(x):
    if isinstance(x, bool):
        return "true" if x else "false"
    if isinstance(x, (int, float, np.floating, np.integer)):
        return num(float(x))
    if isinstance(x, str):
        return '"' + x + '"'
    if isinstance(x, dict):
        return "{ " + ", ".join("%s = %s" % (k, lua(v)) for k, v in x.items() if v is not None) + " }"
    return "{ " + ", ".join(lua(v) for v in x) + " }"


HEAD = """--[[
	%s (generated by tools/blender/weapons_kit.py pack: don't edit by hand).
%s]]
"""


def main(designs):
    """designs: {id: fn -> Design}"""
    os.makedirs(DEST, exist_ok=True)
    meshes, order, by_hash = {}, [], {}
    lines, stats, pics = [], {}, {}
    for id, fn in designs.items():
        d = fn().finish()
        rows, boxes = [], []
        ymin, ymax = 1e9, -1e9
        keys = sorted(d.groups, key=lambda k: (k[0], k[2] or "", k[1]))
        for key in keys:
            limb, grp, pv = key
            g = d.groups[key]
            v, t, pal, cols, mid, size = flat_mesh(g)
            raw, v2, t2 = encode(v, t, pal, cols, size)
            h = hashlib.md5(raw).hexdigest()
            if h not in by_hash:
                name = "wk_%s_%s" % (id, grp) + ("_" + pv.lower() if pv else "") + ("_l" if limb == "L" and not d.both else "")
                name = d.info.get("names", {}).get(key, name)
                while name in meshes:
                    name += "x"
                packed = pk.deflate(raw)
                meshes[name] = {"text": pk.text85(packed), "bytes": len(packed), "raw": len(raw), "nv": len(v2), "nt": len(t2), "tier": d.info.get("tier", 2)}
                pics[name] = {"v": np.round(v2, 5).reshape(-1).tolist(), "t": t2.reshape(-1).tolist(), "pal": pal, "c": cols}
                order.append(name)
                by_hash[h] = name
            col = d.colours[grp]
            row = [by_hash[h], limb, *mid, *size, col if isinstance(col, str) else [int(c) for c in col], d.mats[grp], d.refl[grp]]
            row += [pv or "", grp, 1 if grp == "edge" else 0]  # (fine: left out of the shadow and the parts-only look)
            rows.append(row)
            if grp not in ("edge",) and grp not in d.info.get("nobox", ()):
                small = pv or d.mats[grp] == "Neon"
                most = d.slices.get(grp, 2 if small else 5)
                for m, s in boxes_of(g, most, d.info.get("blocks", {}).get(grp, 2 if pv else 3 if small else 5)):
                    boxes.append([limb, *m, *s, col if isinstance(col, str) else [int(c) for c in col], d.mats[grp], pv or ""])
            if not pv:
                ymin, ymax = min(ymin, mid[1] - size[1] / 2), max(ymax, mid[1] + size[1] / 2)
        pts = {k: [lb, *p] for k, (lb, p) in d.points.items()}
        pvs = {k: {"limb": p["limb"], "at": list(p["at"]), "spin": list(p["spin"]) if p["spin"] else None, "sway": list(p["sway"]) if p["sway"] else None, "rest": list(p["rest"]) if p["rest"] else None, "bob": p["bob"] or None, "period": p["period"]} for k, p in d.pivots.items()}
        info = {"hold": d.hold, "both": d.both or None, "tip": ymax, "tail": -ymin}
        for k in ("oneEdge", "hand", "tilt", "carry"):
            if k in d.info:
                info[k] = d.info[k]
        lines.append("\t%s = {\n\t\t%s,\n\t\tmeshes = {\n%s\n\t\t},\n\t\tboxes = {\n%s\n\t\t},\n\t\tpoints = %s,\n\t\tpivots = %s,\n\t}," % (
            id, ", ".join("%s = %s" % (k, lua(v)) for k, v in info.items() if v is not None),
            "\n".join("\t\t\t%s," % lua(r) for r in rows), "\n".join("\t\t\t%s," % lua(b) for b in boxes), lua(pts) if pts else "{}", lua(pvs) if pvs else "{}"))
        stats[id] = {"tris": sum(meshes[r[0]]["nt"] for r in rows), "parts": len(rows), "boxes": len(boxes)}
    for f in os.listdir(DEST):
        if f.endswith(".luau"):
            os.remove(os.path.join(DEST, f))
    mods, chunk, size = [], [], 0

    def flush():
        nonlocal chunk, size
        if chunk:
            mod = "Weapons%02d" % (len(mods) + 1)
            body = [HEAD % ("THE WEAPONS' MESHES, PACKED", "\tHunter/KitCodec unpacks them; Hunter/KitFromData builds them into EditableMeshes on each client.\n"), "return {"]
            for n in chunk:
                body.append("\t%s = [[%s]]," % (n, meshes[n]["text"]))
                meshes[n]["module"] = mod
            open(os.path.join(DEST, mod + ".luau"), "w").write("\n".join(body) + "\n}\n")
            mods.append(mod)
            chunk, size = [], 0

    for n in order:
        if size + len(meshes[n]["text"]) > MODULE_BYTES:
            flush()
        chunk.append(n)
        size += len(meshes[n]["text"])
    flush()
    idx = [HEAD % ("THE WEAPONS INSIDE THE PLACE: the index", "\tEach row as Hunter/KitPack's: { name, module, packed bytes, unpacked bytes, vertices, triangles, tier }.\n\tDesigns.luau beside this is what each weapon is made of (Hunter/WeaponKit builds it).\n"),
           "return {", "\tformat = 1,", "\tmodules = %s," % lua(mods), "\tkit = {"]
    for n in order:
        m = meshes[n]
        idx.append('\t\t{ "%s", "%s", %d, %d, %d, %d, %d },' % (n, m["module"], m["bytes"], m["raw"], m["nv"], m["nt"], m["tier"]))
    idx += ["\t},", "}"]
    open(os.path.join(DEST, "init.luau"), "w").write("\n".join(idx) + "\n")
    top = HEAD % ("WHAT EACH WEAPON IS MADE OF", """	In design space (studs): the grip's middle is 0, +Y the tip, X the thin way, -Z the edge.
	meshes   { mesh, limb "R"/"L", middle x y z, size x y z, colour (r g b, or a slot of the weapon's
	         own colours: "blade", "grip", "trim", "glow"), material, reflectance, pivot, piece, fine 1/0 }
	boxes    { limb, middle x y z, size x y z, colour, material, pivot }: the plain parts that show
	         without the meshes, and what a holster rests on the body
	points   where the effects start: { limb, x, y, z }     pivots   what floats, and how it moves
""")
    open(os.path.join(DEST, "Designs.luau"), "w").write(top + "return {\n" + "\n".join(lines) + "\n}\n")
    with gzip.open(os.path.join(OUT, "weapon_mesh.json.gz"), "wt", compresslevel=9) as f:
        json.dump(pics, f, separators=(",", ":"))
    tot = sum(os.path.getsize(os.path.join(DEST, f)) for f in os.listdir(DEST))
    print("%d designs, %d meshes, %d triangles, %.0f KB of Luau in %s" % (len(stats), len(order), sum(m["nt"] for m in meshes.values()), tot / 1e3, os.path.relpath(DEST, ROOT)))
    for id, s in list(stats.items())[:12]:
        print("  %-16s %5d triangles, %2d MeshParts, %2d plain parts" % (id, s["tris"], s["parts"], s["boxes"]))
    json.dump(stats, open(os.path.join(OUT, "weapon_pack.json"), "w"), indent=0)
