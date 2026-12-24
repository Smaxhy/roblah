"""
THE BLENDER KITS, PACKED INSIDE THE PLACE (BitLeveling): no upload, no API key.

Reads the meshes the pipeline already writes (out/kit_mesh.json: the characters, monsters,
weapons and gear; out/world_mesh.json.gz: the city, dungeons and the sparring hall) and writes
them as Luau modules the place carries (src/shared/Hunter/KitPack). Each client builds the
meshes from them at start with EditableMesh (Hunter/KitFromData) and the game dresses every
model it shows (client/KitDresser). Nothing is published.

    tools/blender/run.sh pack_kit.py            decimate the heavy roles (needs bpy) and pack
    tools/blender/run.sh pack_kit.py --report   the same, and print every role's triangles

One mesh, before packing (little-endian):
    u8 version (1), u8 flags (1 world UVs by box projection, 2 UVs stored, 4 bone weights), u16 0
    u32 vertices, u32 triangles
    flags 1: f32 x 6   the mesh's size and middle in studs (its UVs are worked out from them, the
                       way tools/blender/world.py makes them: box-projected, 8 studs a tile)
    flags 2: f32 x 4   u0, u range, v0, v range
    u16 x nv, u16 x nv, u16 x nv     positions X, then Y, then Z: (p + 0.5) * 65535 in the unit box
    u8 x nv, u8 x nv                 normals, octahedral (x, y)
    flags 2: u16 x nv, u16 x nv      UVs
    flags 64: u8 x nv x 3             the paint: red, green, blue (after flags 4's)
    flags 4: u8 x nv x 4             bone 1, weight 1, bone 2, weight 2 (weights / 255)
    indices: 3 per triangle, each a varint: 0 = the next new vertex, k = (the next new one) - k
    (the vertices are in the order the triangles first use them)
Then deflated (raw, RFC 1951) and written with 85 characters (no quote, backslash or bracket:
safe inside a [[long string]]), five characters for each four bytes (a u32, little-endian).
"""

import gzip
import json
import math
import os
import re
import struct
import sys
import zlib

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(HERE, "out")
DEST = os.path.join(ROOT, "src", "shared", "Hunter", "KitPack")
HUNTER = os.path.join(ROOT, "src", "shared", "Hunter")

ALPHABET = "".join(chr(c) for c in range(35, 91)) + "".join(chr(c) for c in range(94, 123))
assert len(ALPHABET) == 85 and not any(ch in ALPHABET for ch in "\"\\[]")
MODULE_BYTES = 200_000  # text per module (a few hundred KB keeps Studio's editor and Rojo easy)
UV_TILE = 8.0  # world.py: box-projected UVs, 8 studs a tile

# triangles kept per role: the heavy roles are decimated to this (a part at Roblox scale never
# shows more); cloth with bones is kept whole (its weights would need carrying over)
KIT_CAP = 1000
KIT_CAPS = {}
KIT_CAP_FIRST = 1400  # (the body and the hair, seen closest and most: kept whole up to this)
KIT_CAP_HAIR = 3600  # (the sculpted haircuts: their pointed locks and the grooves between them are the cut)
# (the play-test: "a lot of the Blender meshes didn't get converted" around bosses: the device's
# editable-mesh budget ran out before the creatures and the world. Creatures, bosses and the world
# are seen smaller and in numbers, so they're lighter)
KIT_CAP_CREATURE = 640  # tier 3: creatures and bosses
WORLD_CAP = 640
# THE FAR VERSIONS (docs/DEVICES.md): every hard mesh a monster can wear gets a second, "<role>_lite", with
# about a quarter of its triangles. client/KitDresser swaps a monster to them by distance, and the Low
# level wears nothing else. Any role in the kit gets one by itself: a new monster needs to do nothing.
LITE_SHARE = 0.14
LITE_MIN = 90  # (a lighter mesh than this has no far version: it is one)
LITE_LEAST = 24
# (hard-surface world meshes aren't collapsed, which would round off their trims: their flat
# faces are merged instead (Blender's planar decimation), which keeps every edge and corner)
WORLD_KEEP = re.compile(r"facade|crane|chain|tracery|window|chandelier|container|gym_mat|door|rose_|scaffold|truss|mullion")
WORLD_PLANAR_MIN = 300  # (planar-merge a hard-surface mesh with more triangles than this)


# ── reading ──────────────────────────────────────────────────────────────────
def load_kit():
    data = json.load(open(os.path.join(OUT, "kit_mesh.json")))
    out = {}
    for name, e in data["roles"].items():
        out[name] = {
            "v": np.array(e["v"], dtype=np.float64).reshape(-1, 3),
            "n": np.array(e["n"], dtype=np.float64).reshape(-1, 3),
            "t": np.array(e["t"], dtype=np.int64).reshape(-1, 3),
            "bones": e.get("bones"),
            "w": e.get("w"),
            "c": np.array(e["c"], dtype=np.uint8).reshape(-1, 3) if "c" in e else None,
        }
    return out


def load_world():
    data = json.load(gzip.open(os.path.join(OUT, "world_mesh.json.gz")))
    out = {}
    for name, e in data["meshes"].items():
        out[name] = {
            "v": np.array(e["v"], dtype=np.float64).reshape(-1, 3) / 10000.0,
            "n": np.array(e["n"], dtype=np.float64).reshape(-1, 3) / 1000.0,
            "uv": np.array(e["uv"], dtype=np.float64).reshape(-1, 2) / 1000.0,
            "t": np.array(e["t"], dtype=np.int64).reshape(-1, 3),
        }
    return out, data["roles"]


def luau_list(path, start_marker):
    """the string list after `start_marker` in a Luau file, with the section comment each is under"""
    text = open(path).read()
    at = text.index(start_marker)
    end = text.index("\n}", at)
    section = ""
    out = []
    for line in text[at:end].splitlines()[1:]:
        s = line.strip()
        if s.startswith("--"):
            section = s[2:].strip()
            continue
        for name in re.findall(r'"([a-z0-9_]+)"', s):
            out.append((name, section))
    return out


# what nobody wears any more: the R6 body, its builds and the loose gear are Hunter/Garb's own pieces
RETIRED = {"body_torso", "body_arm_r", "body_arm_l", "body_leg_r", "body_leg_l", "body_torso_slim", "body_torso_athletic",
           "body_torso_broad", "body_torso_heavy", "hair_shell", "hair_tied", "cuirass_muscle", "crystal_pendant", "guild_badge"}


# ── the order the client builds them in: what shows first, first ──────────────
def kit_order(names):
    roles = luau_list(os.path.join(HUNTER, "MeshLibrary.luau"), "MeshLibrary.ROLES = {")
    lib = open(os.path.join(HUNTER, "MeshLibrary.luau")).read()
    rig_named = set(re.findall(r'names\("([a-z0-9_]+)"', lib)) | set(re.findall(r'RIG_NAMES\.\w+ = "([a-z0-9_]+)"', lib))
    character = ("weapons", "gear on the R6 rig", "the second set", "cloth with bones", "the fourth set", "the clothes",
                 "the seventh set", "the eighth set", "the ninth set")

    def rank(name, section):
        # 1 the body, the hair; 2 the clothes, gear, accessories, weapons; 3 creatures and bosses
        body = name.startswith("body_") and name not in ("body_quad", "body_flyer")
        if body or name.startswith("hair_") or name in ("shoe", "sole", "toe_cap"):
            return 1
        if any(section.startswith(c) for c in character) or name in rig_named:
            return 2
        return 3

    listed = [(rank(n, s), i, n) for i, (n, s) in enumerate(roles) if n in names]
    listed.sort()
    order = [n for _, _, n in listed]
    tiers = {n: r for r, _, n in listed}
    for n in sorted(names):
        if n not in tiers:
            order.append(n)
            tiers[n] = 3
    return order, tiers


def world_order(names, roles):
    listed = luau_list(os.path.join(HUNTER, "WorldKit.luau"), "WorldKit.ROLES = {")
    order, seen = [], set()

    def add_role(role, depth=0):
        entry = roles.get(role)
        if not entry or depth > 3:
            return
        if "list" in entry:
            # (by width: [bays, name] pairs; by "hash": names)
            for item in entry["list"]:
                add_role(item[1] if isinstance(item, list) else item, depth + 1)
            return
        for piece in entry.get("p", []):
            m = piece[0]
            if m in names and m not in seen:
                seen.add(m)
                order.append(m)

    for role, _ in listed:
        add_role(role)
    for m in sorted(names):
        if m not in seen:
            order.append(m)
    return order


# ── decimation (Blender's collapse; the normals carried over from the full mesh) ──────────
def decimate(name, e, target, planar=False):
    import bpy
    import bmesh  # (after bpy: it's one of bpy's own modules)

    v, n, t = e["v"], e["n"], e["t"]
    # (a faceted role: every vertex its own triangle's)
    flat = len(v) == 3 * len(t) and bool(np.all(t.reshape(-1) == np.arange(len(v))))
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob)
    for me in list(bpy.data.meshes):
        bpy.data.meshes.remove(me)
    scene = bpy.context.scene
    src_me = bpy.data.meshes.new(name + "_src")
    src_me.from_pydata(v.tolist(), [], t.tolist())
    src_me.update()
    src_me.normals_split_custom_set_from_vertices([tuple(x) for x in n.tolist()])
    src = bpy.data.objects.new(name + "_src", src_me)
    scene.collection.objects.link(src)

    low_me = bpy.data.meshes.new(name + "_low")
    low_me.from_pydata(v.tolist(), [], t.tolist())
    low_me.update()
    bm = bmesh.new()
    bm.from_mesh(low_me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bm.to_mesh(low_me)
    bm.free()
    welded = len(low_me.polygons)
    low = bpy.data.objects.new(name + "_low", low_me)
    scene.collection.objects.link(low)
    dec = low.modifiers.new("dec", "DECIMATE")
    if planar:
        # (coplanar faces merged: the silhouette, every edge and corner kept)
        dec.decimate_type = "DISSOLVE"
        dec.angle_limit = math.radians(1.0)
        low.modifiers.new("tri", "TRIANGULATE")
    else:
        dec.decimate_type = "COLLAPSE"
        dec.ratio = max(0.02, min(1.0, target / max(1, welded)))
        dec.use_collapse_triangulate = True
    dt = low.modifiers.new("normals", "DATA_TRANSFER")
    dt.object = src
    dt.use_loop_data = True
    dt.data_types_loops = {"CUSTOM_NORMAL"}
    # (each corner takes the normal of the full mesh's corner nearest it whose face faces the same
    # way: smooth stays smooth, a crease stays a crease)
    dt.loop_mapping = "NEAREST_POLYNOR"
    dg = bpy.context.evaluated_depsgraph_get()
    ev = low.evaluated_get(dg)
    me = bpy.data.meshes.new_from_object(ev, preserve_all_data_layers=True, depsgraph=dg)
    me.calc_loop_triangles()
    pos = np.array([vv.co[:] for vv in me.vertices], dtype=np.float64)
    cn = np.array([c.vector[:] for c in me.corner_normals], dtype=np.float64)
    if flat:
        # (a faceted role stays faceted: each corner takes its face's own normal)
        for tri in me.loop_triangles:
            for li in tri.loops:
                cn[li] = tri.normal[:]
    out_v, out_n, out_t, key = [], [], [], {}
    for tri in me.loop_triangles:
        corners = []
        for li in tri.loops:
            vi = me.loops[li].vertex_index
            nn = cn[li]
            k = (vi, tuple(np.round(nn * 64).astype(int)))
            if k not in key:
                key[k] = len(out_v)
                out_v.append(pos[vi])
                out_n.append(nn)
            corners.append(key[k])
        if len(set(corners)) == 3:
            out_t.append(corners)
    out_v = np.array(out_v)
    lo, hi = out_v.min(0), out_v.max(0)
    span = np.maximum(hi - lo, 1e-9)
    # (back in the unit box: a MeshPart stretches its mesh's bounds to its size)
    out_v = (out_v - lo) / span - 0.5
    out_n = np.array(out_n)
    out_n /= np.maximum(np.linalg.norm(out_n, axis=1, keepdims=True), 1e-12)
    return {"v": out_v, "n": out_n, "t": np.array(out_t, dtype=np.int64), "bones": None, "w": None}


# ── world UVs: the projection world.py used, found again from the stored UVs ───────────
def fit_line(xs, ys):
    """slope, intercept that most (x, y) pairs fit (a robust fit: most corners agree)"""
    if len(xs) < 2:
        return None
    best, best_n = None, -1
    rng = np.random.default_rng(7)
    idx = np.arange(len(xs))
    for _ in range(200):
        i, j = rng.choice(idx, 2, replace=False)
        if abs(xs[i] - xs[j]) < 1e-3:
            continue
        s = (ys[i] - ys[j]) / (xs[i] - xs[j])
        m = ys[i] - s * xs[i]
        ok = np.abs(ys - (xs * s + m)) < 0.02
        c = int(ok.sum())
        if c > best_n:
            best_n, best = c, (s, m, ok)
    if best is None:
        return None
    s, m, ok = best
    A = np.stack([xs[ok], np.ones(ok.sum())], 1)
    s, m = np.linalg.lstsq(A, ys[ok], rcond=None)[0]
    return float(s), float(m)


def project_uv(v, t, size, mid):
    """per triangle corner: the UV world.py gives it (box projection by the face's main axis)"""
    p = v * size + mid
    a, b, c = p[t[:, 0]], p[t[:, 1]], p[t[:, 2]]
    fn = np.cross(b - a, c - a)
    ax = np.argmax(np.abs(fn), axis=1)
    pairs = np.array([(2, 1), (0, 2), (0, 1)])
    ua, va = pairs[ax, 0], pairs[ax, 1]
    uv = np.zeros((len(t), 3, 2))
    for k in range(3):
        q = p[t[:, k]]
        uv[:, k, 0] = q[np.arange(len(t)), ua] / UV_TILE
        uv[:, k, 1] = q[np.arange(len(t)), va] / UV_TILE
    return uv


def fit_projection(e):
    v, uv, t = e["v"], e["uv"], e["t"]
    w8 = uv * UV_TILE
    # X is u (faces seen from Y or Z); Y is v (from X or Z); Z is u (from X) or v (from Y)
    fx = fit_line(v[:, 0], w8[:, 0])
    fy = fit_line(v[:, 1], w8[:, 1])
    fz = fit_line(np.concatenate([v[:, 2], v[:, 2]]), np.concatenate([w8[:, 0], w8[:, 1]]))
    want = uv[t]  # (nt, 3, 2)
    best = None
    guesses = []
    for fit in (fx, fy, fz):
        guesses.append([fit] if fit and fit[0] > 1e-4 else [(g, 0.0) for g in (0.01, 1.0, 10.0, 100.0)])
    for gx in guesses[0]:
        for gy in guesses[1]:
            for gz in guesses[2]:
                size = np.array([gx[0], gy[0], gz[0]])
                mid = np.array([gx[1], gy[1], gz[1]])
                got = project_uv(v, t, size, mid)
                match = float((np.abs(got - want).max(axis=2) < 0.004).mean())
                if best is None or match > best[0]:
                    best = (match, size, mid)
    return best


# ── encoding ─────────────────────────────────────────────────────────────────
def octa(n):
    n = n / np.maximum(np.abs(n).sum(1, keepdims=True), 1e-12)
    x, y, z = n[:, 0].copy(), n[:, 1].copy(), n[:, 2]
    sx = np.where(x >= 0, 1.0, -1.0)
    sy = np.where(y >= 0, 1.0, -1.0)
    neg = z < 0
    ox = np.where(neg, (1 - np.abs(y)) * sx, x)
    oy = np.where(neg, (1 - np.abs(x)) * sy, y)
    q = lambda a: np.clip(np.round((a * 0.5 + 0.5) * 255), 0, 255).astype(np.uint8)
    return q(ox), q(oy)


def octa_decode(ox, oy):
    x = ox.astype(np.float64) / 255 * 2 - 1
    y = oy.astype(np.float64) / 255 * 2 - 1
    z = 1 - np.abs(x) - np.abs(y)
    neg = z < 0
    sx = np.where(x >= 0, 1.0, -1.0)
    sy = np.where(y >= 0, 1.0, -1.0)
    nx = np.where(neg, (1 - np.abs(y)) * sx, x)
    ny = np.where(neg, (1 - np.abs(x)) * sy, y)
    n = np.stack([nx, ny, z], 1)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def varint(x, out):
    while x >= 128:
        out.append((x & 127) | 128)
        x >>= 7
    out.append(x)


def encode(e, proj=None, store_uv=False):
    v, n, t = e["v"], e["n"], e["t"]
    if proj is not None:
        # (its UVs are worked out again on the client, so the corners world.py split only for
        # their UVs are one vertex again: same place, same normal)
        key, remap = {}, np.zeros(len(v), dtype=np.int64)
        qv = np.round((v + 0.5) * 65535).astype(np.int64)
        qn = np.round(n * 127).astype(np.int64)
        for i in range(len(v)):
            k = (qv[i, 0], qv[i, 1], qv[i, 2], qn[i, 0], qn[i, 1], qn[i, 2])
            if k not in key:
                key[k] = i
            remap[i] = key[k]
        t = remap[t]
    # (the vertices in the order the triangles first use them; unused ones dropped)
    order, seen = [], {}
    for i in t.reshape(-1).tolist():
        if i not in seen:
            seen[i] = len(order)
            order.append(i)
    order = np.array(order, dtype=np.int64)
    remap = np.full(len(v), -1, dtype=np.int64)
    remap[order] = np.arange(len(order))
    v, n = v[order], n[order]
    t = remap[t]
    nv, nt = len(v), len(t)
    flags = 0
    if proj is not None:
        flags |= 1
    if store_uv:
        flags |= 2
    weights = None
    if e.get("w"):
        flags |= 4
        w = [e["w"][i] for i in order.tolist()]
        weights = np.zeros((nv, 4), dtype=np.uint8)
        for i, inf in enumerate(w):
            inf = sorted(inf, key=lambda bw: -bw[1])[:2]
            tot = sum(bw[1] for bw in inf) or 1.0
            for k, (bi, wt) in enumerate(inf):
                weights[i, k * 2] = bi
                weights[i, k * 2 + 1] = int(round(wt / tot * 255))
    paint = e.get("c")
    if paint is not None:
        flags |= 64
        paint = paint[order]
    out = bytearray(struct.pack("<BBHII", 1, flags, 0, nv, nt))
    if proj is not None:
        out += struct.pack("<6f", *proj[0], *proj[1])
    uvq = None
    if store_uv:
        uv = e["uv"][order]
        lo = uv.min(0)
        span = np.maximum(uv.max(0) - lo, 1e-6)
        out += struct.pack("<4f", lo[0], span[0], lo[1], span[1])
        uvq = np.clip(np.round((uv - lo) / span * 65535), 0, 65535).astype("<u2")
    q = np.clip(np.round((v + 0.5) * 65535), 0, 65535).astype("<u2")
    for k in range(3):
        out += q[:, k].tobytes()
    ox, oy = octa(n)
    out += ox.tobytes() + oy.tobytes()
    if uvq is not None:
        out += uvq[:, 0].tobytes() + uvq[:, 1].tobytes()
    if weights is not None:
        for k in range(4):
            out += weights[:, k].tobytes()
    if paint is not None:
        for k in range(3):
            out += paint[:, k].tobytes()
    nxt = 0
    for i in t.reshape(-1).tolist():
        if i == nxt:
            out.append(0)
            nxt += 1
        else:
            varint(nxt - i, out)
    # what the client gets back (for the checks): positions and normals as decoded
    back = {"v": q.astype(np.float64) / 65535 - 0.5, "n": octa_decode(ox, oy), "t": t}
    return bytes(out), back


def deflate(raw):
    c = zlib.compressobj(9, zlib.DEFLATED, -15, 9)
    return c.compress(raw) + c.flush()


def text85(data):
    pad = (-len(data)) % 4
    data = data + b"\0" * pad
    out = []
    for (u,) in struct.iter_unpack("<I", data):
        d = []
        for _ in range(5):
            d.append(ALPHABET[u % 85])
            u //= 85
        out.append("".join(reversed(d)))
    return "".join(out)


# ── the modules ──────────────────────────────────────────────────────────────
HEADER = """--[[
	THE BLENDER KITS' MESHES, PACKED (generated by tools/blender/pack_kit.py: don't edit by hand).
	%s
	Hunter/KitCodec unpacks them; Hunter/KitFromData builds them into EditableMeshes on each client.
]]
"""


def lua_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def lua_num(x):
    return ("%.4f" % x).rstrip("0").rstrip(".") if x != int(x) else str(int(x))


def write_modules(packs):
    """packs: [(kitName, order, {name: info})] -> the index module and the data modules"""
    os.makedirs(DEST, exist_ok=True)
    # (a data module this script didn't write, like Tailor.luau, made in Studio over the kit's own
    # clothes: it stays, with its lines of the index, in place of the kit's meshes of those names)
    own, keep = re.compile(r"^(Kit|World)\d+$"), {}
    try:
        for line in open(os.path.join(DEST, "init.luau")):
            m = re.match(r'^\t\t\{ "([^"]+)", "([^"]+)",.*\},\s*$', line)
            if m and not own.match(m.group(2)):
                keep[m.group(1)] = (m.group(2), line.rstrip("\n"))
    except FileNotFoundError:
        pass
    kept = sorted({mod for (mod, _) in keep.values() if os.path.exists(os.path.join(DEST, mod + ".luau"))})
    # (a name the kit no longer lists goes)
    listed = {n for n, _ in luau_list(os.path.join(HUNTER, "MeshLibrary.luau"), "MeshLibrary.ROLES = {")}
    keep = {name: v for name, v in keep.items() if v[0] in kept and name in listed}
    for f in os.listdir(DEST):
        if own.match(f[:-5]) or f == "init.luau":
            os.remove(os.path.join(DEST, f))
    modules = list(kept)
    index_lines = []
    total_text = 0
    for kit, order, infos in packs:
        prefix = "Kit" if kit == "kit" else "World"
        chunk, size, k = [], 0, 0

        def flush():
            nonlocal chunk, size, k
            if not chunk:
                return
            k += 1
            mod = "%s%02d" % (prefix, k)
            body = [HEADER % ("The %s kit, part %d." % ("character" if kit == "kit" else kit, k)), "return {"]
            for name in chunk:
                body.append("\t%s = [[%s]]," % (name if re.match(r"^[a-z_][a-z0-9_]*$", name) else "[" + lua_str(name) + "]", infos[name]["text"]))
                infos[name]["module"] = mod
            body.append("}")
            open(os.path.join(DEST, mod + ".luau"), "w").write("\n".join(body) + "\n")
            modules.append(mod)
            chunk, size = [], 0

        for name in order:
            if kit == "kit" and name in keep:
                continue
            if size + len(infos[name]["text"]) > MODULE_BYTES and chunk:
                flush()
            chunk.append(name)
            size += len(infos[name]["text"])
            total_text += len(infos[name]["text"])
        flush()
        index_lines.append("\t%s = {" % kit)
        if kit == "kit":
            index_lines += [line for name, (_, line) in keep.items() if name not in infos]
        for name in order:
            if kit == "kit" and name in keep:
                index_lines.append(keep[name][1])
                continue
            i = infos[name]
            extra = ""
            if i.get("bones"):
                b = i["bones"]
                names = {bb["name"]: n + 1 for n, bb in enumerate(b)}
                bl = []
                for bb in b:
                    h = bb["head"]
                    tl = bb.get("tail") or h
                    bl.append("{ %s, %d, %s, %s, %s, %s, %s, %s }" % (lua_str(bb["name"]), names.get(bb.get("parent"), 0),
                                                                     lua_num(h[0]), lua_num(h[1]), lua_num(h[2]), lua_num(tl[0]), lua_num(tl[1]), lua_num(tl[2])))
                extra = ", bones = { " + ", ".join(bl) + " }"
            index_lines.append("\t\t{ %s, %s, %d, %d, %d, %d, %d%s }," % (lua_str(name), lua_str(i["module"]), i["bytes"], i["raw"], i["nv"], i["nt"], i["tier"], extra))
        index_lines.append("\t},")
    idx = [
        "--[[",
        "\tTHE BLENDER KITS INSIDE THE PLACE: the index (generated by tools/blender/pack_kit.py: don't edit",
        "\tby hand). For each kit, its meshes in the order a client builds them (what shows first, first):",
        "\t\t{ name, module, packed bytes, unpacked bytes, vertices, triangles, tier, bones? }",
        "\ttier 1 the body and hair, 2 clothes, gear and weapons, 3 creatures and bosses, 4 the world.",
        "\tbones (cloth that swings): { name, parent (its index, 0 for a root), head x, y, z, tail x, y, z }",
        "\tin the mesh's unit box. Hunter/KitCodec reads the data modules beside this; Hunter/KitFromData",
        "\tbuilds them.",
        "]]",
        "return {",
        "\tformat = 1,",
        "\tmodules = { " + ", ".join(lua_str(m) for m in modules) + " },",
    ] + index_lines + ["}"]
    open(os.path.join(DEST, "init.luau"), "w").write("\n".join(idx) + "\n")
    return modules, total_text


def main():
    report = "--report" in sys.argv
    no_dec = "--no-decimate" in sys.argv
    kit = load_kit()
    world, world_roles = load_world()
    kit_names, tiers = kit_order(set(kit) - RETIRED)
    world_names = world_order(set(world), world_roles)
    packs = []
    rows = []
    errs = {"pos": 0.0, "n": 0.0}

    # (a role whose mesh hasn't changed keeps what it packed to last time: decimating them all is slow)
    import hashlib
    import pickle
    cache_path = os.path.join(OUT, "pack_cache.pkl")
    cache = pickle.load(open(cache_path, "rb")) if os.path.exists(cache_path) else {}

    def pack_one(kitName, name, e, cap, keep, tier):
        h = hashlib.sha1(repr((cap, keep, no_dec)).encode())
        for k in ("v", "n", "t", "uv", "c"):
            if e.get(k) is not None:
                h.update(np.ascontiguousarray(e[k]).tobytes())
        h.update(repr((e.get("bones"), e.get("w"))).encode())
        h = h.hexdigest()
        had = cache.get((kitName, name))
        if had and had[0] == h:
            rows.append(had[1])
            return dict(had[2], tier=tier)
        info = pack_new(kitName, name, e, cap, keep, tier)
        cache[(kitName, name)] = (h, rows[-1], info)
        return info

    def pack_new(kitName, name, e, cap, keep, tier):
        nt0 = len(e["t"])
        src = e
        if not no_dec and not keep and nt0 > cap and not e.get("w"):
            try:
                src = decimate(name, e, cap)
                if "uv" in e:
                    src["uv"] = None
            except Exception as ex:  # (a role Blender can't decimate is kept whole)
                print("  %s: kept whole (%s)" % (name, ex))
                src = e
        elif not no_dec and keep and nt0 > WORLD_PLANAR_MIN and not e.get("w"):
            try:
                low = decimate(name, e, cap, planar=True)
                if len(low["t"]) < nt0 * 0.9:
                    src = low
                    if "uv" in e:
                        src["uv"] = None
            except Exception as ex:
                print("  %s: kept whole (%s)" % (name, ex))
                src = e
        proj, store = None, False
        if kitName == "world":
            fit = fit_projection(e)
            if fit and fit[0] >= 0.97:
                proj = (fit[1], fit[2])
            elif src is e:
                store = True
            else:
                src = e  # (no projection to rebuild its UVs: keep the mesh and its own UVs)
                store = True
        raw, back = encode(src, proj, store)
        packed = deflate(raw)
        text = text85(packed)
        # how far the packed positions are from the ones it was made from (quantisation only)
        if src is e:
            # (the order changed: compare as sets of bounds and per-vertex after mapping)
            pass
        rows.append((kitName, name, nt0, len(back["t"]), len(back["v"]), len(raw), len(packed), len(text)))
        return {"text": text, "bytes": len(packed), "raw": len(raw), "nv": len(back["v"]), "nt": len(back["t"]), "tier": tier,
                "bones": src.get("bones"), "uvfit": proj is not None}

    infos = {}
    for name in kit_names:
        cap = KIT_CAPS.get(name, KIT_CAP_HAIR if name.startswith("hair_") else KIT_CAP_FIRST if tiers[name] == 1 else KIT_CAP_CREATURE if tiers[name] == 3 else KIT_CAP)
        infos[name] = pack_one("kit", name, kit[name], cap, False, tiers[name])
    if not no_dec:
        for name in list(kit_names):
            e, i = kit[name], infos[name]
            # (the bodies, the hair and the clothes are the R6 rig's: Hunter/Garb has far versions of its own)
            if tiers[name] == 1 or e.get("w") or e.get("bones") or name.startswith("hair_") or i["nt"] < LITE_MIN:
                continue
            low = pack_one("kit", name + "_lite", e, max(LITE_LEAST, int(i["nt"] * LITE_SHARE)), False, 3)
            if low["nt"] > i["nt"] * 0.6:
                rows.pop()  # (it wouldn't go lower: no use carrying it twice)
                continue
            kit_names.append(name + "_lite")
            infos[name + "_lite"] = low
    packs.append(("kit", kit_names, infos))
    winfos = {}
    for name in world_names:
        winfos[name] = pack_one("world", name, world[name], WORLD_CAP, bool(WORLD_KEEP.search(name)), 4)
    packs.append(("world", world_names, winfos))
    pickle.dump(cache, open(cache_path, "wb"))
    modules, total_text = write_modules(packs)

    def summary(kitName):
        r = [x for x in rows if x[0] == kitName]
        return (len(r), sum(x[2] for x in r), sum(x[3] for x in r), sum(x[4] for x in r), sum(x[7] for x in r))

    for kitName in ("kit", "world"):
        n, t0, t1, nv, txt = summary(kitName)
        print("%s: %d meshes, %d triangles (from %d), %d vertices, %.2f MB packed" % (kitName, n, t1, t0, nv, txt / 1e6))
    uvfit = sum(1 for i in winfos.values() if i["uvfit"])
    print("world UVs worked out from the projection for %d of %d meshes (the rest carry theirs)" % (uvfit, len(winfos)))
    print("modules: %d in %s, %.2f MB of Luau in all" % (len(modules), os.path.relpath(DEST, ROOT), sum(os.path.getsize(os.path.join(DEST, f)) for f in os.listdir(DEST)) / 1e6))
    stats = {"rows": [{"kit": r[0], "name": r[1], "tris_source": r[2], "tris": r[3], "verts": r[4], "raw": r[5], "packed": r[6], "text": r[7]} for r in rows]}
    json.dump(stats, open(os.path.join(OUT, "kit_pack.json"), "w"), indent=0)
    if report:
        for r in sorted(rows, key=lambda x: (x[0], -x[3])):
            print("  %-6s %-34s %5d -> %5d tris  %5d verts  %6d bytes" % (r[0], r[1], r[2], r[3], r[4], r[7]))


if __name__ == "__main__":
    main()
