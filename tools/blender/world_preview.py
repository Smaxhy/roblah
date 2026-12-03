"""
BEFORE AND AFTER: THE WORLD KIT ON THE GAME'S OWN PLACES (Blender, Cycles on the CPU, headless).

    <venv>/bin/python tools/blender/preview.py world [places,comma|all] [views,comma|all]
    (or this file directly, with the same arguments)

Reads tools/blender/out/world_layout.json (tools/blender/world_layout.luau: the city, every
dungeon place, the sparring hall, built by the game's builders, with cameras: the dungeons' are
dump_layout.luau's own) and renders each view twice from the same camera: as parts (what a place
without the kit shows) and with the world kit laid on exactly as Hunter/WorldKit.dress does
(the same variants, looks, boxes; WorldCover parts hidden by the meshes around them). Writes
tools/blender/out/world/<place>_<view>_before.png and _after.png, and a before | after sheet per
place (pairs_<place>.jpg). WORLD_SAMPLES (16), WORLD_SCALE (1.0: the views' own sizes),
WORLD_VIEW (Standard; AgX keeps the open-sky places' highlights), WORLD_EXPOSURE (0).
"""

import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import preview  # noqa: E402  (its materials, unit meshes and the raid renderer's ideas)
import world  # noqa: E402  (the kit: build_all)

OUT = os.path.join(HERE, "out")
TO_BLENDER = preview.TO_BLENDER
BLACK, WHITE = (0, 0, 0), (255, 255, 255)

# ── Hunter/WorldKit.LOOKS, the same in Python ────────────────────────────────────────
FIXED = {
    "glass": ((40, 52, 66), "Glass", 0.15), "window": ((30, 38, 50), "Glass", 0), "iron": ((42, 42, 46), "Metal", 0),
    "steel": ((118, 122, 130), "Metal", 0), "chrome": ((196, 198, 204), "Metal", 0), "rubber": ((24, 24, 26), "SmoothPlastic", 0),
    "concrete": ((164, 162, 156), "Concrete", 0), "stone": ((132, 128, 120), "Slate", 0), "wood": ((106, 76, 50), "Wood", 0),
    "gold": ((206, 166, 76), "Metal", 0), "bone": ((220, 212, 192), "SmoothPlastic", 0), "wax": ((236, 226, 200), "SmoothPlastic", 0),
    "paper": ((244, 240, 228), "SmoothPlastic", 0), "rope": ((196, 176, 128), "Fabric", 0), "leaf": ((58, 104, 52), "Grass", 0),
    "soil": ((72, 54, 40), "Ground", 0), "white": ((236, 236, 232), "SmoothPlastic", 0), "black": ((30, 30, 34), "SmoothPlastic", 0),
    "hazard": ((240, 180, 30), "SmoothPlastic", 0), "flame": ((255, 168, 72), "Neon", 0), "ember": ((255, 104, 36), "Neon", 0),
    "lamp": ((255, 236, 200), "Neon", 0), "screen": ((220, 240, 255), "Neon", 0), "red": ((255, 50, 40), "Neon", 0),
    "amber": ((255, 170, 40), "Neon", 0), "green": ((60, 255, 130), "Neon", 0), "blue": ((60, 110, 255), "Neon", 0),
    "unlit": ((46, 34, 34), "SmoothPlastic", 0), "police": ((28, 60, 150), "SmoothPlastic", 0), "street_sign": ((30, 110, 64), "SmoothPlastic", 0),
    "sign_blue": ((40, 120, 220), "SmoothPlastic", 0), "lacquer": ((132, 36, 30), "Wood", 0), "velvet": ((112, 22, 34), "Fabric", 0),
    "wax_rim": ((150, 100, 38), "Sandstone", 0),
}


def lerp(c, d, k):
    return [c[i] + (d[i] - c[i]) * k for i in range(3)]


def look_of(look, p, host):
    c, mat, t = p["color"], p["material"], p.get("transparency", 0)
    h = host or p
    glassy = h["material"] == "Glass"
    if look == "self":
        return c, mat, t
    if look == "solid":
        return c, mat, 0
    if look == "trim":
        return lerp(c, BLACK, 0.22), mat, 0
    if look == "dark":
        return lerp(c, BLACK, 0.5), mat, 0
    if look == "pale":
        return lerp(c, WHITE, 0.3), mat, 0
    if look == "glow":
        return c, "Neon", 0
    if look == "brick":
        return lerp(c, (150, 80, 60), 0.6), "Brick", 0
    if look == "host":
        return h["color"], h["material"], 0
    if look == "host_trim":
        return ((84, 90, 100), "Metal", 0) if glassy else (lerp(h["color"], BLACK, 0.22), h["material"], 0)
    if look == "host_pale":
        return ((176, 182, 190), "Metal", 0) if glassy else (lerp(h["color"], WHITE, 0.35), "Concrete", 0)
    if look in FIXED:
        return FIXED[look]
    return c, mat, t


# ── which pieces a part gets (Hunter/WorldKit's pick and frame) ───────────────────────
def frame_of(p):
    turn = p.get("turn") or 0
    sx, sy, sz = p["size"]
    if not turn:
        return 0.0, (sx, sy, sz)
    quarter = int(math.floor(turn / 90 + 0.5)) % 2 == 1
    return math.radians(turn), ((sz, sy, sx) if quarter else (sx, sy, sz))


def resolve(roles, role, p, size):
    e = roles.get(role)
    if e and "list" in e:
        lst = e["list"]
        if e["by"] == "hash":
            x, y, z = p["cf"][0], p["cf"][1], p["cf"][2]
            h = abs(math.floor(x + 0.5) * 31 + math.floor(y + 0.5) * 17 + math.floor(z + 0.5) * 7)
            name = lst[h % len(lst)]
        else:
            along = size[0] if e["by"] == "x" else (size[1] if e["by"] == "y" else size[2])
            want = along / (e["bay"] or 1)
            name, gap = None, 1e9
            for (n, entry_) in lst:
                if abs(n - want) < gap - 1e-6:
                    name, gap = entry_, abs(n - want)
        return roles.get(name)
    return e


# ── the scene ────────────────────────────────────────────────────────────────────────
_kit = {}


def kit_mesh(name, meshes):
    if name in _kit:
        return _kit[name]
    m = meshes[name]
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in m["v"]], [], [tuple(t) for t in m["t"]])
    for poly in me.polygons:
        poly.use_smooth = True
    try:
        me.normals_split_custom_set_from_vertices([tuple(n) for n in m["n"]])
    except Exception:
        pass
    me.update()
    _kit[name] = me
    return me


def place_object(name, me, matrix, mat, coll):
    ob = bpy.data.objects.new(name, me)
    ob.matrix_world = matrix
    if not ob.material_slots:
        ob.data.materials.append(mat)
    ob.material_slots[0].link = "OBJECT"
    ob.material_slots[0].material = mat
    coll.objects.link(ob)
    return ob


def part_mesh(p):
    shape = p.get("shape", "Block")
    if p.get("mesh") == "Head":
        return preview.unit_mesh("Head")
    if shape == "Cylinder":
        return preview.raid_cylinder()
    return preview.unit_mesh(shape if shape in ("Ball", "Wedge") else "Block")


def build_scene(place, view, use_kit, kit_data, mood):
    roles, meshes = kit_data
    fog, density = mood["fog"], mood["density"]
    coll = bpy.context.scene.collection
    parts = place["parts"]
    top = view.get("top")
    shown = []
    for p in parts:
        if top:
            low = p["cf"][1] - p["size"][1] / 2
            if p.get("sky") or p.get("roof") or (low > 19 and p["name"] != "Wall" and p["size"][1] < 30):
                continue
        shown.append(p)
    hosts = {}
    for p in shown:
        if p.get("host"):
            hosts[p["parent"]] = p
    hidden = set()
    pieces = []  # (part, piece, frame matrix, size)
    if use_kit:
        boxes = {}
        for i, p in enumerate(shown):
            role = p.get("role")
            if not role:
                continue
            turn, size = frame_of(p)
            e = resolve(roles, role, p, size)
            if not e or "p" not in e:
                continue
            frame = preview.cf_matrix(p["cf"]) @ Matrix.Rotation(turn, 4, "Y")
            for piece in e["p"]:
                pieces.append((p, piece, frame, size))
            if not e.get("keep"):
                hidden.add(i)
            if e.get("covers"):
                lo = [min(pc[2][k] - pc[3][k] / 2 for pc in e["p"]) for k in range(3)]
                hi = [max(pc[2][k] + pc[3][k] / 2 for pc in e["p"]) for k in range(3)]
                mid = Vector([(lo[k] + hi[k]) / 2 * size[k] for k in range(3)])
                half = [(hi[k] - lo[k]) / 2 * size[k] + 0.35 for k in range(3)]
                boxes.setdefault(p["parent"], []).append(((frame @ Matrix.Translation(mid)).inverted(), half))
        for i, p in enumerate(shown):
            if p.get("cover") and i not in hidden:
                at = Vector(p["cf"][:3])
                for inv, half in boxes.get(p["parent"], []):
                    l = inv @ at
                    if abs(l.x) <= half[0] and abs(l.y) <= half[1] and abs(l.z) <= half[2]:
                        hidden.add(i)
                        break
    for i, p in enumerate(shown):
        if i in hidden or p.get("transparency", 0) >= 0.97:
            continue
        sx, sy, sz = p["size"]
        mat = preview.raid_material(p["color"], p["material"], p.get("transparency", 0), fog, density)
        place_object(p["name"], part_mesh(p), TO_BLENDER @ preview.cf_matrix(p["cf"]) @ Matrix.Diagonal((sx, sy, sz, 1)), mat, coll)
    for (p, piece, frame, size) in pieces:
        mesh, look, c, s = piece
        if mesh not in meshes:
            continue
        rgb, kind, t = look_of(look, p, hosts.get(p["parent"]))
        if t >= 0.97:
            continue
        mat = preview.raid_material([int(x) for x in rgb], kind, t, fog, density)
        m = frame @ Matrix.Translation(Vector([c[k] * size[k] for k in range(3)])) @ Matrix.Diagonal((max(0.01, s[0] * size[0]), max(0.01, s[1] * size[1]), max(0.01, s[2] * size[2]), 1))
        place_object(mesh, kit_mesh(mesh, meshes), TO_BLENDER @ m, mat, coll)
    return len(pieces)


def render(place, view, use_kit, kit_data, path, samples):
    preview.kit.reset()
    preview._mats.clear()
    preview._meshes.clear()
    _kit.clear()
    kind = place["kind"]
    if kind == "city":
        mood = {"ambient": [150, 172, 205], "fog": [178, 196, 220], "density": 0.06, "lightScale": 2.0, "outdoor": True, "sun": True}
    elif kind == "hall":
        mood = {"ambient": [70, 74, 84], "fog": [20, 22, 28], "density": 0.05, "lightScale": 3.0}
    else:
        mood = {"ambient": [10, 10, 12], "fog": [2, 2, 3], "density": 0.05, "lightScale": float(os.environ.get("DUNGEON_LIGHT", "2"))}
    # (a view across a whole city thins the haze: world_layout.luau's `density`)
    if view.get("density") is not None:
        mood["density"] = view["density"]
    scale = float(os.environ.get("WORLD_SCALE", "1.0"))
    W, H = view.get("size") or (960, 540)
    W, H = int(W * scale), int(H * scale)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.max_bounces = 3
    try:
        sc.cycles.use_denoising = True
        sc.cycles.denoiser = "OPENIMAGEDENOISE"
    except Exception:
        pass
    sc.render.resolution_x, sc.render.resolution_y = W, H
    try:
        sc.view_settings.view_transform = os.environ.get("WORLD_VIEW", "Standard")
        sc.view_settings.exposure = float(os.environ.get("WORLD_EXPOSURE", "0"))
    except Exception:
        pass
    wd = bpy.data.worlds.new("w")
    wd.use_nodes = True
    nt = wd.node_tree
    bg = nt.nodes["Background"]
    bg.inputs[0].default_value = tuple((c / 255) ** 2.2 for c in mood["ambient"]) + (1,)
    bg.inputs[1].default_value = 1.0 if mood.get("outdoor") else 0.75
    lp = nt.nodes.new("ShaderNodeLightPath")
    mixw = nt.nodes.new("ShaderNodeMixShader")
    sky = nt.nodes.new("ShaderNodeBackground")
    sky.inputs[0].default_value = tuple((c / 255) ** 2.2 for c in mood["fog"]) + (1,)
    nt.links.new(lp.outputs["Is Camera Ray"], mixw.inputs[0])
    nt.links.new(bg.outputs[0], mixw.inputs[1])
    nt.links.new(sky.outputs[0], mixw.inputs[2])
    nt.links.new(mixw.outputs[0], nt.nodes["World Output"].inputs["Surface"])
    sc.world = wd
    count = build_scene(place, view, use_kit, kit_data, mood)
    coll = sc.collection
    if mood.get("sun"):
        sun = bpy.data.lights.new("sun", "SUN")
        sun.energy = 3.2
        sun.angle = math.radians(3)
        sun.color = (1.0, 0.95, 0.86)
        ob = bpy.data.objects.new("sun", sun)
        ob.rotation_euler = (math.radians(52), math.radians(8), math.radians(-38))
        coll.objects.link(ob)
    for i, l in enumerate(place["lights"]):
        data = bpy.data.lights.new(f"l{i}", "POINT")
        data.energy = l["brightness"] * (l["range"] ** 2) * mood["lightScale"] * (0.25 if mood.get("sun") else 1.0)
        data.color = tuple(l["color"])
        data.shadow_soft_size = 1.2
        # (the game's lights are shadowless: Builder:light, the lamps' SpotLights, Shadows = false)
        try:
            data.use_shadow = False
        except Exception:
            pass
        ob = bpy.data.objects.new(f"l{i}", data)
        ob.location = TO_BLENDER @ Vector(l["pos"])
        coll.objects.link(ob)
    c = view["cam"]
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "PERSP"
    cam.data.sensor_fit = "VERTICAL"
    cam.data.angle_y = math.radians(c["fov"])
    cam.data.clip_start, cam.data.clip_end = 0.1, 4000
    cam.matrix_world = TO_BLENDER @ preview.cf_matrix(c["cf"])
    coll.objects.link(cam)
    sc.camera = cam
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return count


def pair_sheet(rows, path, cell_w=720):
    from PIL import Image, ImageDraw, ImageFont
    imgs = [(Image.open(a).convert("RGB"), Image.open(b).convert("RGB"), label) for (a, b, label) in rows]
    heights = [int(a.size[1] * cell_w / a.size[0]) for (a, _, _) in imgs]
    canvas = Image.new("RGB", (cell_w * 2 + 6, sum(h + 22 for h in heights)), (8, 10, 16))
    d = ImageDraw.Draw(canvas)
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 13)
    except Exception:
        font = ImageFont.load_default()
    y = 0
    for (a, b, label), h in zip(imgs, heights):
        canvas.paste(a.resize((cell_w, h)), (0, y + 22))
        canvas.paste(b.resize((cell_w, h)), (cell_w + 6, y + 22))
        d.text((6, y + 4), label + "  ·  parts", fill=(225, 225, 235), font=font)
        d.text((cell_w + 12, y + 4), label + "  ·  with the world kit", fill=(255, 226, 160), font=font)
        y += h + 22
    canvas.save(path, quality=88)
    print("wrote", path, flush=True)


def sheet(args):
    """preview.py world sheet [prefix,...]: every mesh entry of the kit at its REF size, each in
    its own cell (seen from the front, a little above), coloured like a part that plays it
    -> out/world/sheet_<n>.png"""
    data = json.load(open(os.path.join(OUT, "world_layout.json")))
    roles, meshes = world.build_all()
    sample = {}
    for place in data["places"]:
        for p in place["parts"]:
            r = p.get("role")
            if r and r not in sample:
                sample[r] = p
    roots = {}
    for name, e in roles.items():
        if "list" in e:
            for item in e["list"]:
                roots[item if isinstance(item, str) else item[1]] = name
    for name, a in world.G.ALIASES.items():
        roots.setdefault(a["base"], name)
    names = [n for n in world.G.ORDER if n in roles and "p" in roles[n]]
    if args:
        names = [n for n in names if any(n.startswith(a) for a in args[0].split(","))]
    out = os.path.join(OUT, "world")
    os.makedirs(out, exist_ok=True)
    per, cols = 24, 6
    for chunk in range(0, len(names), per):
        group = names[chunk:chunk + per]
        preview.kit.reset()
        preview._mats.clear()
        preview._meshes.clear()
        _kit.clear()
        sc = bpy.context.scene
        coll = sc.collection
        mood = {"fog": [30, 32, 40], "density": 0.0}
        rows = math.ceil(len(group) / cols)
        for i, name in enumerate(group):
            e = roles[name]
            ref = e["ref"]
            p = dict(sample.get(name) or sample.get(roots.get(name, "")) or {"color": [170, 176, 190], "material": "SmoothPlastic", "transparency": 0})
            p.setdefault("parent", -1)
            lo = [min(pc[2][k] - pc[3][k] / 2 for pc in e["p"]) * ref[k] for k in range(3)]
            hi = [max(pc[2][k] + pc[3][k] / 2 for pc in e["p"]) * ref[k] for k in range(3)]
            big = max(hi[k] - lo[k] for k in range(3))
            k = 0.82 / big
            mid = Vector([(lo[j] + hi[j]) / 2 for j in range(3)])
            cx, cy = -(i % cols) * 1.1, -(i // cols) * 1.1
            base = Matrix.Translation(Vector((cx, cy, 0))) @ Matrix.Rotation(math.radians(-28), 4, "Y") @ Matrix.Diagonal((k, k, k, 1)) @ Matrix.Translation(-mid)
            for (mesh, look, c, s) in e["p"]:
                rgb, kind, t = look_of(look, p, None)
                mat = preview.raid_material([int(x) for x in rgb], kind, min(t, 0.5), mood["fog"], 0.0)
                m = base @ Matrix.Translation(Vector([c[j] * ref[j] for j in range(3)])) @ Matrix.Diagonal((s[0] * ref[0], s[1] * ref[1], s[2] * ref[2], 1))
                place_object(mesh, kit_mesh(mesh, meshes), m, mat, coll)
        # (Roblox space laid out flat; the camera looks at it down -Z with Y up, from the front)
        root = bpy.data.objects.new("root", None)
        coll.objects.link(root)
        for ob in list(coll.objects):
            if ob is not root:
                ob.parent = root
        root.matrix_world = Matrix.Rotation(math.radians(-14), 4, "X") @ Matrix.Rotation(math.radians(90), 4, "X")
        sc.render.engine = "CYCLES"
        sc.cycles.device = "CPU"
        sc.cycles.samples = int(os.environ.get("WORLD_SAMPLES", "12"))
        try:
            sc.cycles.use_denoising = True
            sc.view_settings.view_transform = "Standard"
        except Exception:
            pass
        W = 1500
        sc.render.resolution_x, sc.render.resolution_y = W, int(W * rows / cols)
        wd = bpy.data.worlds.new("w")
        wd.use_nodes = True
        wd.node_tree.nodes["Background"].inputs[0].default_value = (0.16, 0.17, 0.2, 1)
        sc.world = wd
        sun = bpy.data.lights.new("sun", "SUN")
        sun.energy = 3.0
        so = bpy.data.objects.new("sun", sun)
        so.rotation_euler = (math.radians(-40), math.radians(20), math.radians(150))
        coll.objects.link(so)
        cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
        cam.data.type = "ORTHO"
        cam.data.ortho_scale = cols * 1.1
        cam.location = (-(cols - 1) * 1.1 / 2, 50, -(rows - 1) * 1.1 / 2 * 0.97)
        cam.rotation_euler = (math.radians(90), 0, math.radians(180))
        coll.objects.link(cam)
        sc.camera = cam
        path = os.path.join(out, f"sheet_{chunk // per + 1}.png")
        sc.render.filepath = path
        bpy.ops.render.render(write_still=True)
        try:
            from PIL import Image, ImageDraw, ImageFont
            im = Image.open(path)
            d = ImageDraw.Draw(im)
            font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 13)
            cw = W / cols
            for i, name in enumerate(group):
                d.text(((i % cols) * cw + 6, (i // cols) * cw + 4), name, fill=(255, 230, 170), font=font)
            im.save(path)
        except Exception as err:
            print("no labels:", err)
        print("wrote", path, flush=True)


def main(args):
    if args and args[0] == "sheet":
        sheet(args[1:])
        return
    data = json.load(open(os.path.join(OUT, "world_layout.json")))
    places = None if not args or args[0] == "all" else set(args[0].split(","))
    views = None if len(args) < 2 or args[1] == "all" else set(args[1].split(","))
    modes = ("before", "after") if len(args) < 3 else tuple(args[2].split(","))
    out = os.path.join(OUT, "world")
    os.makedirs(out, exist_ok=True)
    samples = int(os.environ.get("WORLD_SAMPLES", "16"))
    roles, meshes = world.build_all()
    kit_data = (roles, meshes)
    for place in data["places"]:
        if places and place["id"] not in places:
            continue
        rows = []
        for view in place["views"]:
            if views and view["id"] not in views:
                continue
            paths = {}
            for mode in modes:
                path = os.path.join(out, f"{place['id']}_{view['id']}_{mode}.png")
                n = render(place, view, mode == "after", kit_data, path, samples)
                paths[mode] = path
                print(f"wrote {path} ({n} kit pieces)", flush=True)
            if "before" in paths and "after" in paths:
                rows.append((paths["before"], paths["after"], f"{place['id']}: {view['id']}"))
        if rows:
            pair_sheet(rows, os.path.join(out, f"pairs_{place['id']}.jpg"))


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    if argv and argv[0] == "world":
        argv = argv[1:]
    main(argv)
