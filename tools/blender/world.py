"""
THE BITLEVELING WORLD KIT, MODELED IN BLENDER (bpy, headless): meshes for the city, its street
furniture, every dungeon place and the sparring hall.

    BLENDER_VENV=<venv> tools/blender/run.sh world.py      (or: <venv>/bin/python tools/blender/world.py)

The roles (world_city.py, world_dungeon.py; the shapes and the registry in world_geo.py) are the
WorldRole a builder sets on a part (server/HunterLive Map, DungeonBuilder, Arena). Each role is
one or more pieces, each a closed mesh with a look; a piece's place is a box in the part's own
size. Writes:

    tools/blender/out/world.fbx          every piece mesh, one object each named by its mesh name,
                                         fitted to the unit box (a MeshPart stretches it to its
                                         Size): Studio's 3D Importer or upload.py --kit world
    tools/blender/out/world_mesh.json    the same meshes as data, for building them in Studio with
                                         EditableMesh: per mesh "v" positions (unit box, Roblox
                                         axes: Y up, -Z forward), "n" normals, "uv", "t" triangles
                                         (0-based), as integers: v / 10000, n / 1000, uv / 1000;
                                         and "roles", the same piece table as WorldKitMeshes
    tools/blender/out/world.json         per role its pieces and triangles (the tests read it)
    src/shared/Hunter/WorldKitMeshes.luau the piece table the game dresses with (Hunter/WorldKit)

Normals are smooth within a surface and split where it turns sharper than the role's angle;
UVs are a box projection, 8 studs to a tile at the role's REF size.
"""

import gzip
import json
import math
import os
import re
import sys

import bpy  # (first: bmesh comes with it)
import bmesh
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(HERE, "out")
sys.path.insert(0, HERE)

import world_geo as G  # noqa: E402
import world_city  # noqa: E402,F401  (registers the city's, the street's and the hall's roles)
import world_dungeon  # noqa: E402,F401  (registers the dungeons')
import world_city2  # noqa: E402,F401  (the city remade: replaces world_city's meshes by name)
import world_dungeon2  # noqa: E402,F401  (and the dungeons' props)
import world_coast  # noqa: E402,F401  (Saltwind's and the islands' boats, tents, palms and port)

TO_BLENDER = G.kit.TO_BLENDER
LUAU = os.path.join(ROOT, "src", "shared", "Hunter", "WorldKitMeshes.luau")
WORLDKIT = os.path.join(ROOT, "src", "shared", "Hunter", "WorldKit.luau")
UV_TILE = 8.0


# ── one piece: a closed mesh in studs -> unit-box triangles with normals and UVs ──
def finish(vf, smooth_deg):
    verts, faces = vf
    bm = bmesh.new()
    for p in verts:
        bm.verts.new(p)
    bm.verts.ensure_lookup_table()
    for face in faces:
        idx = []
        for i in face:
            if not idx or idx[-1] != i:
                idx.append(i)
        if len(idx) > 1 and idx[0] == idx[-1]:
            idx.pop()
        if len(set(idx)) < 3:
            continue
        try:
            bm.faces.new([bm.verts[i] for i in idx])
        except ValueError:
            pass
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces, quad_method="BEAUTY", ngon_method="BEAUTY")
    lim = math.radians(smooth_deg)
    sharp = [e for e in bm.edges if len(e.link_faces) != 2 or e.calc_face_angle(math.pi) > lim]
    bmesh.ops.split_edges(bm, edges=sharp)
    bm.verts.ensure_lookup_table()
    bm.verts.index_update()
    pos = [list(v.co) for v in bm.verts]
    tris = [[l.vert.index for l in f.loops] for f in bm.faces if len(f.verts) == 3]
    fnorm = [list(f.normal) for f in bm.faces if len(f.verts) == 3]
    bm.free()
    if not tris:
        raise ValueError("a piece with no triangles")
    lo = [min(p[k] for p in pos) for k in range(3)]
    hi = [max(p[k] for p in pos) for k in range(3)]
    size = [max(hi[k] - lo[k], 1e-4) for k in range(3)]
    mid = [(hi[k] + lo[k]) / 2 for k in range(3)]
    unit = [[(p[k] - mid[k]) / size[k] for k in range(3)] for p in pos]
    # smooth normals in the unit box (area-weighted face normals there), per split vertex
    acc = [[0.0, 0.0, 0.0] for _ in unit]
    for t in tris:
        a, b, c = (Vector(unit[i]) for i in t)
        n = (b - a).cross(c - a)
        for i in t:
            acc[i][0] += n.x
            acc[i][1] += n.y
            acc[i][2] += n.z
    norms = []
    for n in acc:
        ln = math.sqrt(n[0] ** 2 + n[1] ** 2 + n[2] ** 2) or 1.0
        norms.append([n[0] / ln, n[1] / ln, n[2] / ln])
    # box-projected UVs (studs), one per triangle corner; vertices split where they differ
    out_v, out_n, out_uv, out_t, seen = [], [], [], [], {}
    for t, fn in zip(tris, fnorm):
        ax = max(range(3), key=lambda k: abs(fn[k]))
        u_ax, v_ax = [(2, 1), (0, 2), (0, 1)][ax]
        tri = []
        for i in t:
            p = pos[i]
            uv = (round(p[u_ax] / UV_TILE, 3), round(p[v_ax] / UV_TILE, 3))
            key = (i, uv)
            if key not in seen:
                seen[key] = len(out_v)
                out_v.append(unit[i])
                out_n.append(norms[i])
                out_uv.append(uv)
            tri.append(seen[key])
        out_t.append(tri)
    return {"v": out_v, "n": out_n, "uv": out_uv, "t": out_t, "mid": mid, "size": size}


def pieces_of(name):
    """An entry's pieces: [(mesh name, look, vf)], the main first."""
    e = G.ENTRIES[name]
    raw = e["build"]()
    out, tags = [], {}
    for i, item in enumerate(raw):
        look, vf = item[0], item[1]
        tag = item[2] if len(item) > 2 else look
        if i == 0:
            mesh = name
        else:
            n = tags.get(tag, 0)
            tags[tag] = n + 1
            mesh = f"{name}__{tag}" + (str(n + 1) if n else "")
        out.append((mesh, look, vf))
    return out


def build_all(only=None):
    """-> roles (the piece table), meshes {name: finished}"""
    roles, meshes = {}, {}
    for name in G.ORDER:
        if only and name not in only and not any(name.startswith(o) for o in only):
            continue
        e = G.ENTRIES[name]
        ref = e["ref"]
        table = []
        for mesh, look, vf in pieces_of(name):
            m = finish(vf, e["smooth"])
            meshes[mesh] = m
            c = [m["mid"][k] / ref[k] for k in range(3)]
            s = [m["size"][k] / ref[k] for k in range(3)]
            table.append([mesh, look, [round(x, 4) for x in c], [round(x, 4) for x in s]])
        roles[name] = {"p": table, "covers": e["covers"], "keep": e["keep"], "ref": list(ref)}
    for name, a in G.ALIASES.items():
        base = roles.get(a["base"])
        if not base:
            continue
        table = []
        for i, (mesh, look, c, s) in enumerate(base["p"]):
            table.append([mesh, a["looks"].get(i, look), c, s])
        roles[name] = {"p": table, "covers": base["covers"], "keep": base["keep"], "ref": base["ref"]}
    for name, v in G.VARIANTS.items():
        roles[name] = {"by": v["by"], "bay": v["bay"], "list": v["list"]}
    return roles, meshes


# ── outputs ───────────────────────────────────────────────────────────────────────
def blender_mesh(name, m):
    # (stored the way Blender holds it: Roblox (x, y, z) -> Blender (x, -z, y); the FBX export's
    # bake_space_transform turns it back, so the file holds Roblox coordinates, like kit.fbx)
    rot = TO_BLENDER.to_3x3()
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(rot @ Vector(p)) for p in m["v"]], [], [tuple(t) for t in m["t"]])
    uv = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        poly.use_smooth = True
        for li in poly.loop_indices:
            uv.data[li].uv = m["uv"][me.loops[li].vertex_index]
    try:
        me.normals_split_custom_set_from_vertices([tuple(rot @ Vector(n)) for n in m["n"]])
    except Exception:
        pass
    me.update()
    return me


def luau_num(x):
    s = f"{x:.4f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def write_luau(roles):
    lines = [
        "--[[",
        "\tTHE WORLD KIT'S PIECES (generated by tools/blender/world.py: don't edit by hand).",
        "\tPer role: p = { { mesh, look, cx, cy, cz, sx, sy, sz }, ... } (each piece's box in the part's",
        "\town size, the main first), covers (it draws the WorldCover parts around it), keep (the part",
        "\tstays seen); or a choice of variants: by = \"x\" | \"y\" | \"z\" (bays of `bay` studs) or \"hash\".",
        "\tHunter/WorldKit dresses with it.",
        "]]",
        "return {",
        "\troles = {",
    ]
    for name in sorted(roles):
        r = roles[name]
        if "list" in r:
            if r["by"] == "hash":
                items = ", ".join(f'"{x}"' for x in r["list"])
            else:
                items = ", ".join(f'{{ {luau_num(n)}, "{x}" }}' for (n, x) in r["list"])
            lines.append(f'\t\t{name} = {{ by = "{r["by"]}", bay = {luau_num(r["bay"])}, list = {{ {items} }} }},')
            continue
        ps = ", ".join("{ " + ", ".join([f'"{m}"', f'"{look}"'] + [luau_num(x) for x in c] + [luau_num(x) for x in s]) + " }" for (m, look, c, s) in r["p"])
        flags = (", covers = true" if r["covers"] else "") + (", keep = true" if r["keep"] else "")
        lines.append(f"\t\t{name} = {{ p = {{ {ps} }}{flags} }},")
    lines += ["\t},", "}", ""]
    open(LUAU, "w").write("\n".join(lines))


def game_roles():
    """The roles Hunter/WorldKit.ROLES lists (every one a builder may set)."""
    src = open(WORLDKIT).read()
    block = src[src.index("WorldKit.ROLES = {"):]
    block = block[: block.index("\n}")]
    block = re.sub(r"--[^\n]*", "", block)
    return re.findall(r'"([a-z0-9_]+)"', block)


def main():
    only = None
    if "--" in sys.argv:
        only = sys.argv[sys.argv.index("--") + 1:] or None
    os.makedirs(OUT, exist_ok=True)
    roles, meshes = build_all(only)
    if not only:
        missing = [r for r in game_roles() if r not in roles]
        if missing:
            print("ERROR: roles Hunter/WorldKit lists with no mesh:", missing)
            sys.exit(1)
        layout = os.path.join(OUT, "world_layout.json")
        if os.path.exists(layout):
            seen = json.load(open(layout)).get("roles", {})
            missing = [r for r in seen if r not in roles]
            if missing:
                print("ERROR: roles the builders set with no mesh:", missing)
                sys.exit(1)
    # Blender: one object per mesh, in Roblox space stored as Blender's
    G.kit.reset()
    coll = bpy.context.scene.collection
    for name, m in meshes.items():
        ob = bpy.data.objects.new(name, blender_mesh(name, m))
        coll.objects.link(ob)
    tris = {name: len(m["t"]) for name, m in meshes.items()}
    total = sum(tris.values())
    big = sorted(tris.items(), key=lambda kv: -kv[1])[:6]
    if only:
        print(f"built {len(meshes)} meshes, {total} triangles; largest {big}")
        return
    bpy.ops.export_scene.fbx(
        filepath=os.path.join(OUT, "world.fbx"), use_selection=False, object_types={"MESH"},
        apply_scale_options="FBX_SCALE_UNITS", bake_space_transform=True, mesh_smooth_type="OFF",
        path_mode="AUTO", bake_anim=False,
    )
    write_luau(roles)
    # the meshes as data (for EditableMesh in Studio)
    data = {}
    for name, m in meshes.items():
        data[name] = {
            "v": [int(round(x * 10000)) for p in m["v"] for x in p],
            "n": [int(round(x * 1000)) for p in m["n"] for x in p],
            "uv": [int(round(x * 1000)) for p in m["uv"] for x in p],
            "t": [i for t in m["t"] for i in t],
        }
    table = {k: ({kk: vv for kk, vv in r.items() if kk != "ref"}) for k, r in roles.items()}
    json.dump({
        "format": "positions in each mesh's unit box (Roblox axes: X right, Y up, -Z forward) as v/10000; normals n/1000; uv/1000; t: triangles, 0-based, counter-clockwise from outside",
        "meshes": data, "roles": table,
    }, open(os.path.join(OUT, "world_mesh.json"), "w"), separators=(",", ":"))
    # (the copy the repository keeps, which pack_kit.py, world_shots.py and the tests read; no time in
    # it, so the same meshes give the same file)
    with open(os.path.join(OUT, "world_mesh.json"), "rb") as src, open(os.path.join(OUT, "world_mesh.json.gz"), "wb") as raw:
        with gzip.GzipFile(filename="", mode="wb", fileobj=raw, mtime=0) as z:
            z.write(src.read())
    stats = {}
    for name, r in roles.items():
        if "p" in r:
            stats[name] = {"pieces": r["p"], "covers": r["covers"], "keep": r["keep"], "ref": r["ref"], "tris": sum(tris[m] for (m, _, _, _) in r["p"])}
        else:
            stats[name] = {"by": r["by"], "bay": r["bay"], "list": r["list"]}
    json.dump({"roles": stats, "meshes": {k: {"tris": tris[k], "verts": len(meshes[k]["v"])} for k in meshes}, "total_tris": total, "largest": big},
              open(os.path.join(OUT, "world.json"), "w"), indent=1)
    sizes = {f: os.path.getsize(os.path.join(OUT, f)) for f in ("world.fbx", "world_mesh.json")}
    print(f"world kit: {len(roles)} roles ({len(G.VARIANTS)} with variants), {len(meshes)} meshes, {total} triangles (largest {big[0]}); "
          f"world.fbx {sizes['world.fbx'] / 1e6:.1f} MB, world_mesh.json {sizes['world_mesh.json'] / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
