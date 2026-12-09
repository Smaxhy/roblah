"""
PREVIEWS OF THE MESH KIT ON THE GAME'S OWN MODELS (Blender, Cycles on the CPU, headless).

    tools/blender/run.sh preview.py [monsters|weapons|outfits|kit|all]

Reads tools/blender/out/layout.json (tools/blender/dump_layout.luau: every monster, weapon and
outfit preset as the game builds it, with each part's role) and lays the kit's mesh over every
part that has a role, exactly as Hunter/MeshLibrary.dress does in the game; parts without one
stay boxes and balls. Renders a contact sheet per group into tools/blender/out/:
monsters.png, weapons.png, outfits.png, kit.png (every role mesh on its own).
"""

import bpy, json, math, os, sys
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
# (BL_KIT: another kit.py to model the meshes with, BL_LAYOUT: another layout.json, e.g. an older
# kit and rig for a before/after pair; the pictures still go to tools/blender/out)
if os.environ.get("BL_KIT"):
    import importlib.util
    _spec = importlib.util.spec_from_file_location("kit", os.environ["BL_KIT"])
    kit = importlib.util.module_from_spec(_spec)
    _spec.loader.exec_module(kit)
    kit.OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
else:
    import kit  # the role meshes

OUT = kit.OUT
LAYOUT = os.environ.get("BL_LAYOUT") or os.path.join(OUT, "layout.json")
TO_BLENDER = kit.TO_BLENDER

try:
    from PIL import Image, ImageDraw, ImageFont
except ImportError:  # labels are optional
    Image = None


# ── materials ──────────────────────────────────────────────────────────────────────
_mats = {}


def material(rgb, kind, transparency=0.0):
    key = (tuple(rgb), kind, round(transparency, 2))
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new(f"m{len(_mats)}")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    col = (rgb[0] / 255, rgb[1] / 255, rgb[2] / 255, 1)
    # sRGB -> linear, roughly
    lin = tuple(c ** 2.2 for c in col[:3]) + (1,)
    bsdf.inputs["Base Color"].default_value = lin
    rough, metal = 0.55, 0.0
    if kind in ("Metal", "DiamondPlate", "CorrodedMetal"):
        rough, metal = 0.32, 0.85
    elif kind in ("Glass", "Ice", "ForceField"):
        rough = 0.08
        bsdf.inputs["Transmission Weight"].default_value = 0.6
    elif kind in ("Fabric", "Wood", "Slate", "Cobblestone", "Concrete", "Leather"):
        rough = 0.8
    elif kind == "SmoothPlastic":
        rough = 0.45
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if kind == "Neon":
        bsdf.inputs["Emission Color"].default_value = lin
        bsdf.inputs["Emission Strength"].default_value = 4.0
    if transparency > 0.01:
        bsdf.inputs["Alpha"].default_value = max(0.05, 1 - transparency)
        try:
            m.surface_render_method = "BLENDED"
        except Exception:
            pass
    _mats[key] = m
    return m


# ── meshes in Roblox space (unit cube), made once ──────────────────────────────────
_meshes = {}
_drapes = None
# (BL_SHIPPED=1: each role's mesh as the game gets it, from out/kit_mesh.json, decimated, instead
# of modelling it again: quicker, and exactly what a place with the kit draws)
_shipped = None


def shipped_mesh(key):
    global _shipped
    if _shipped is None:
        _shipped = json.load(open(os.path.join(OUT, "kit_mesh.json")))["roles"]
    r = _shipped.get(key)
    if not r:
        return None
    v, t = r["v"], r["t"]
    me = bpy.data.meshes.new(key)
    me.from_pydata([(v[i], v[i + 1], v[i + 2]) for i in range(0, len(v), 3)], [], [(t[i], t[i + 1], t[i + 2]) for i in range(0, len(t), 3)])
    me.validate(clean_customdata=False)
    me.update()
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = key not in kit.FLAT
    return me


def unit_mesh(key):
    if key in _meshes:
        return _meshes[key]
    global _drapes
    if _drapes is None:
        _drapes = kit.garments()  # (the draped garments: kit.py's ninth set, out/garments.json)
    me = shipped_mesh(key) if os.environ.get("BL_SHIPPED") == "1" else None
    if me is not None:
        pass
    elif key in kit.ROLES:
        me = kit.build_mesh(key)
    elif key in _drapes:
        me = kit.garment_mesh(key, _drapes[key])
    else:
        me = bpy.data.meshes.new(key)
        if key == "Ball":
            v, f = kit.superq(1.0, 1.0, 20, 12)
        elif key == "Cylinder":
            v, f = kit.lathe([(-0.5, 0.5), (0.5, 0.5)], 16, "x")
        elif key == "Wedge":
            v = [[-0.5, -0.5, -0.5], [0.5, -0.5, -0.5], [0.5, -0.5, 0.5], [-0.5, -0.5, 0.5], [0.5, 0.5, 0.5], [-0.5, 0.5, 0.5]]
            f = [[0, 1, 2, 3], [3, 2, 4, 5], [0, 5, 4, 1], [0, 3, 5], [1, 4, 2]]
        elif key == "Head":
            # (the classic head: round about Y, its top and bottom rounded off)
            v, f = kit.superq(0.45, 1.0, 24, 14)
        else:
            v = [[x, y, z] for x in (-0.5, 0.5) for y in (-0.5, 0.5) for z in (-0.5, 0.5)]
            f = [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
        me.from_pydata([tuple(p) for p in v], [], [tuple(x) for x in f])
        me.update()
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me)
        bm.free()
        for p in me.polygons:
            p.use_smooth = key in ("Ball", "Head")
    _meshes[key] = me
    return me


def cf_matrix(c):
    x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = c
    return Matrix(((r00, r01, r02, x), (r10, r11, r12, y), (r20, r21, r22, z), (0, 0, 0, 1)))


def corners(part):
    m = cf_matrix(part["cf"])
    sx, sy, sz = part["size"]
    out = []
    for a in (-0.5, 0.5):
        for b in (-0.5, 0.5):
            for c in (-0.5, 0.5):
                out.append(m @ Vector((a * sx, b * sy, c * sz)))
    return out


def shown(model, use_kit=True, roles=None):
    """The parts the game shows: with the kit, a socket's mesh replaces the parts that drew it
    (MeshCover), a dressed piece hides its stand-in detail (CoveredBy), and a kit-only part
    (KitOnly: the hips, a glove's cap) is drawn by its mesh; without it, a socket is drawn by those
    parts and is itself shrunk to nothing, and kit-only parts stay unseen (Hunter/MeshLibrary.dress).
    `roles` is the kit's set of roles (default: every role kit.py makes, and the draped garments)."""
    global _drapes
    if _drapes is None:
        _drapes = kit.garments()
    roles = (set(kit.ROLES) | set(_drapes)) if roles is None else roles
    if not use_kit:
        return [p for p in model["parts"] if p.get("transparency", 0) < 0.99 and not p.get("meshId") and not p.get("kitOnly")]
    parts = [p for p in model["parts"] if p.get("transparency", 0) < 0.99 or (p.get("kitOnly") and p.get("role") in roles)]
    sockets = {p["meshId"] for p in parts if p.get("meshId") and p.get("role") in roles}
    dressed = {p["name"]: p for p in parts if p.get("role") in roles}
    out = []
    for p in parts:
        if p.get("meshCover") in sockets or (p.get("coveredBy") and p["coveredBy"] in dressed):
            continue
        host = dressed.get(p.get("rides") or "")
        if host is not None:
            # (it rides a kit-only part the kit draws: put it where the rig asked, on that part)
            at = p.get("rideAt") or [0, 0, 0]
            turn = p.get("rideTurn") or [0, 0, 0]
            m = (cf_matrix(host["cf"]) @ Matrix.Translation(at) @ Matrix.Rotation(math.radians(turn[0]), 4, "X")
                 @ Matrix.Rotation(math.radians(turn[1]), 4, "Y") @ Matrix.Rotation(math.radians(turn[2]), 4, "Z"))
            p = dict(p, cf=[m[0][3], m[1][3], m[2][3], m[0][0], m[0][1], m[0][2], m[1][0], m[1][1], m[1][2], m[2][0], m[2][1], m[2][2]],
                     follows=host.get("follows") or p.get("follows"))
        out.append(p)
    return out


# ── the face: the FacePlate's frames (dump_layout faceOf), painted into a texture ──────────────
_faces = {}


def face_image(face, px=4):
    """An RGBA picture of the face as the game's SurfaceGui draws it (px pixels per canvas unit)."""
    cw, ch = face["canvas"]
    W, H = int(cw * px), int(ch * px)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for r in face["rects"]:
        w, h = max(1, int(round(r["w"] * W))), max(1, int(round(r["h"] * H)))
        layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        a = int(255 * max(0.0, min(1.0, r["alpha"])))
        d.rounded_rectangle((0, 0, w - 1, h - 1), radius=r["radius"] * px, fill=tuple(r["color"]) + (a,))
        if r.get("rot"):
            layer = layer.rotate(-r["rot"], resample=Image.BICUBIC, expand=True)
        cx, cy = (r["x"] + r["w"] / 2) * W, (r["y"] + r["h"] / 2) * H
        at = (int(round(cx - layer.width / 2)), int(round(cy - layer.height / 2)))
        if r.get("clip"):
            # (inside a frame that clips its children: only what falls within it)
            x0, y0, x1, y1 = r["clip"]
            tmp = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            tmp.paste(layer, at, layer)
            mask = Image.new("L", (W, H), 0)
            ImageDraw.Draw(mask).rectangle((int(x0 * W), int(y0 * H), int(x1 * W), int(y1 * H)), fill=255)
            clipped = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            clipped.paste(tmp, (0, 0), mask)
            img.alpha_composite(clipped)
            continue
        img.alpha_composite(layer, at)
    return img


def face_material(face):
    key = json.dumps(face["rects"], sort_keys=True)
    if key in _faces:
        return _faces[key]
    path = os.path.join(OUT, f"_face{len(_faces)}.png")
    face_image(face).save(path)
    img = bpy.data.images.load(path)
    img.pack()
    os.remove(path)
    m = bpy.data.materials.new(f"face{len(_faces)}")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Cubic"
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
    bsdf.inputs["Roughness"].default_value = 0.5
    try:
        m.surface_render_method = "BLENDED"
    except Exception:
        pass
    _faces[key] = m
    return m


def face_object(face, matrix):
    """A plane on the FacePlate's front (-Z), the canvas's left at the plate's +X (the Front face
    read from in front of the character), carrying the face texture."""
    W, H, D = face["size"]
    me = bpy.data.meshes.new("face")
    z = -D / 2 - 0.002
    verts = [((0.5 - u) * W, (0.5 - v) * H, z) for (u, v) in ((0, 0), (1, 0), (1, 1), (0, 1))]
    me.from_pydata(verts, [], [(0, 3, 2, 1)])
    me.update()
    uv = me.uv_layers.new()
    for loop in me.loops:
        u, v = ((0, 0), (1, 0), (1, 1), (0, 1))[loop.vertex_index]
        uv.data[loop.index].uv = (u, 1 - v)
    ob = bpy.data.objects.new("Face", me)
    ob.matrix_world = matrix @ cf_matrix(face["cf"])
    ob.data.materials.append(face_material(face))
    bpy.context.scene.collection.objects.link(ob)
    return ob


def place(model, cell_center, cell_size, turn_deg, use_kit=True, extra_scale=1.0, fixed=None, tilt=14, roles=None, pose=None):
    """Lay a model's parts (with the kit's meshes) in a cell. `fixed` = (scale, centre) puts every
    model at the same scale around the same point (close-ups); otherwise it fills the cell.
    `pose` maps a limb's name to a turn about its joint (the animated previews)."""
    parts = shown(model, use_kit, roles)
    if fixed:
        s, center = fixed[0] * extra_scale, Vector(fixed[1])
    else:
        pts = [c for p in parts for c in corners(p)]
        lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        center = (lo + hi) / 2
        ext = max(hi.x - lo.x, hi.y - lo.y, hi.z - lo.z, 1e-3)
        s = cell_size / ext * extra_scale
    base = (Matrix.Translation(cell_center) @ Matrix.Rotation(math.radians(tilt), 4, "X") @ Matrix.Rotation(math.radians(turn_deg), 4, "Z")
            @ Matrix.Scale(s, 4) @ TO_BLENDER @ Matrix.Translation(-center))
    coll = bpy.context.scene.collection
    joints = {p["name"]: Vector(p["joint"]) for p in model["parts"] if p.get("joint")}

    def limb_turn(p):
        limb = p["name"] if p.get("joint") else p.get("follows")
        if pose and limb in pose and limb in joints:
            j = joints[limb]
            return Matrix.Translation(j) @ pose[limb] @ Matrix.Translation(-j)
        return Matrix.Identity(4)

    if model.get("face") and Image:
        # (R6Rig draws the face on three plates on the round head's curve: each painted where it is)
        head_turn = limb_turn({"name": "FacePlate", "follows": "Head"})
        for face in model["face"].get("plates") or [model["face"]]:
            face_object(face, base @ head_turn)
    if model.get("glow"):
        glow_motes(model["glow"], base, coll)
    for p in parts:
        role = p.get("role") if use_kit else None
        key = role or ("Head" if p["name"] == "Head" and "gait" not in model else p.get("shape", "Block"))
        me = unit_mesh(key)
        ob = bpy.data.objects.new(p["name"], me)
        sx, sy, sz = p["size"]
        sm = p.get("mesh") if not role else None
        if sm and sm["type"] in ("Sphere", "Head", "Wedge", "Brick"):
            # (a SpecialMesh: the shape it gives the part, stretched to the part and its scale)
            key = {"Sphere": "Ball", "Head": "Head", "Wedge": "Wedge", "Brick": "Block"}[sm["type"]]
            me = unit_mesh(key)
            sx, sy, sz = sx * sm["scale"][0], sy * sm["scale"][1], sz * sm["scale"][2]
        ob.matrix_world = base @ limb_turn(p) @ cf_matrix(p["cf"]) @ Matrix.Diagonal((sx, sy, sz, 1))
        ob.data = me
        ob.material_slots and None
        # (a kit-only part's mesh shows whole, as MeshLibrary.dress does)
        mat = material(p["color"], p["material"], 0 if (use_kit and p.get("kitOnly")) else p.get("transparency", 0))
        ob.active_material = mat
        if not ob.material_slots:
            ob.data.materials.append(mat)
        ob.material_slots[0].link = "OBJECT"
        ob.material_slots[0].material = mat
        coll.objects.link(ob)


def glow_motes(glow, base, coll):
    """A rig's aura as the game emits it (dump_layout glowOf: its particle emitters and lights):
    glowing motes scattered round the body where the emitters are, as many as their rate, and the
    lights themselves. Deterministic (the same picture every run)."""
    import random
    rnd = random.Random(7)
    for g in glow:
        col = [c / 255 for c in g["color"]]
        at = Vector(g["at"])
        if g["kind"] == "PointLight":
            l = bpy.data.objects.new("glowlight", bpy.data.lights.new("glowlight", "POINT"))
            l.data.color = col
            l.data.energy = 18 * g.get("brightness", 1) * max(1.0, g.get("range", 8) / 8)
            l.data.shadow_soft_size = 1.5
            l.matrix_world = base @ Matrix.Translation(at)
            coll.objects.link(l)
            continue
        n = int(max(3, min(70, g.get("rate", 10) * 0.7)))
        m = bpy.data.materials.new("mote")
        m.use_nodes = True
        nt = m.node_tree
        bsdf = nt.nodes.get("Principled BSDF")
        lin = tuple(c ** 2.2 for c in col) + (1,)
        bsdf.inputs["Base Color"].default_value = lin
        bsdf.inputs["Emission Color"].default_value = lin
        bsdf.inputs["Emission Strength"].default_value = 9.0
        me = unit_mesh("Ball")
        sz = max(0.08, min(0.5, g.get("size", 0.4) * 0.32))
        wisp = g.get("name") == "RankWisps"
        if wisp:
            # (wisps: thin flames of light hugging the body, a little see-through)
            bsdf.inputs["Emission Strength"].default_value = 3.0
            bsdf.inputs["Alpha"].default_value = 0.45
            try:
                m.surface_render_method = "BLENDED"
            except Exception:
                pass
        for _ in range(n):
            a = rnd.uniform(0, math.tau)
            r = rnd.uniform(1.05, 1.5) if wisp else rnd.uniform(0.6, 2.0)
            off = Vector((math.cos(a) * r, rnd.uniform(-1.6, 1.8) if wisp else rnd.uniform(-2.6, 2.4), math.sin(a) * r * 0.7))
            s = sz * rnd.uniform(0.5, 1.2)
            ob = bpy.data.objects.new("mote", me)
            ob.matrix_world = base @ Matrix.Translation(at + off) @ Matrix.Diagonal((s * (0.5 if wisp else 1), s * (2.6 if wisp else 1), s * (0.5 if wisp else 1), 1))
            ob.active_material = m
            if not ob.material_slots:
                ob.data.materials.append(m)
            ob.material_slots[0].link = "OBJECT"
            ob.material_slots[0].material = m
            coll.objects.link(ob)


def scene_setup(width, height, ortho_scale, cam_target):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 24
    try:
        sc.cycles.use_denoising = True
        sc.cycles.denoiser = "OPENIMAGEDENOISE"
    except Exception:
        pass
    sc.render.resolution_x = width
    sc.render.resolution_y = height
    sc.render.film_transparent = False
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.035, 0.04, 0.06, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    sc.world = world
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = ortho_scale
    # (the scale is the view's WIDTH even when a tall sheet makes the picture portrait: Blender
    # otherwise fits it to the longer side)
    cam.data.sensor_fit = "HORIZONTAL"
    # straight in front (the models face Blender +Y; each is tipped a little to show its top)
    cam.location = cam_target + Vector((0, 60, 0))
    direction = cam_target - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(cam)
    sc.camera = cam
    for i, (rot, energy) in enumerate((((50, 10, 150), 3.2), ((60, 0, -40), 1.2))):
        l = bpy.data.objects.new(f"sun{i}", bpy.data.lights.new(f"sun{i}", "SUN"))
        l.data.energy = energy
        l.rotation_euler = [math.radians(a) for a in rot]
        sc.collection.objects.link(l)
    return sc


def sheet(name, items, cols, cell, turn, title, label_of, use_kit=True, width=None):
    kit.reset()
    _mats.clear()
    _meshes.clear()
    rows = math.ceil(len(items) / cols)
    W = width or cols * 220
    H = int(W * rows / cols)
    world_w = cols * cell
    for i, it in enumerate(items):
        c, r = i % cols, i // cols
        # (the camera looks back along -Y, so screen-left is +X: columns run from +X to -X)
        center = Vector((world_w / 2 - (c + 0.5) * cell, 0, -(r + 0.5) * cell + rows * cell / 2 - cell * 0.06))
        place(it, center, cell * 0.78, turn, use_kit)
    sc = scene_setup(W, H, world_w, Vector((0, 0, 0)))
    # (orthographic: the camera's view is world_w wide; its height follows the aspect)
    path = os.path.join(OUT, name + ".png")
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    if Image:
        img = Image.open(path).convert("RGB")
        top = 34
        canvas = Image.new("RGB", (img.width, img.height + top), (8, 10, 16))
        canvas.paste(img, (0, top))
        d = ImageDraw.Draw(canvas)
        try:
            font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 15)
            small = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 12)
        except Exception:
            font = small = ImageFont.load_default()
        d.text((10, 8), title, fill=(255, 150, 110), font=font)
        cw, ch = img.width / cols, img.height / rows
        for i, it in enumerate(items):
            c, r = i % cols, i // cols
            d.text((c * cw + 6, top + r * ch + 4), label_of(it), fill=(220, 220, 230), font=small)
        canvas.save(path)
    print("wrote", path)


# ── animated: the monsters walk, fly, crawl and coil (the same gaits as client/MonsterAnim) ──
def gait_turn(gait, name, phase):
    """The joint's turn (a Matrix, in the root's axes) for a limb at this phase (0..2pi)."""
    import re
    rx = lambda a: Matrix.Rotation(a, 4, "X")
    ry = lambda a: Matrix.Rotation(a, 4, "Y")
    rz = lambda a: Matrix.Rotation(a, 4, "Z")
    legs = math.sin(phase)
    m = re.match(r"^(Leg|Arm|Wing|Seg|Tail)([LR]?)(\d*)$", name)
    if not m:
        return Matrix.Identity(4)
    kind, side, num = m.group(1), m.group(2), m.group(3)
    k = int(num) if num else 0
    if gait in ("biped", "golem"):
        amp = 0.35 if gait == "golem" else 0.7
        if kind == "Leg":
            return rx(legs * amp * (1 if side == "R" else -1))
        if kind == "Arm":
            return rx(-legs * amp * 0.8 * (1 if side == "R" else -1))
        if kind == "Tail":
            return ry(math.sin(phase * 2) * 0.35)
    elif gait == "quad":
        if kind == "Leg":
            diag = 0 if k % 2 == 0 else math.pi
            off = diag + (math.pi if side == "L" else 0)
            return rx(math.sin(phase + off) * 0.75)
        if kind == "Tail":
            return ry(math.sin(phase * 2) * 0.45)
        if kind == "Wing":
            return rz(math.sin(phase * 2) * 0.6 * (1 if side == "R" else -1))
    elif gait in ("crawler", "spider"):
        if kind == "Leg":
            amp = 0.5 if gait == "spider" else 0.4
            off = k * 1.3 + (math.pi if side == "L" else 0)
            sgn = 1 if side == "R" else -1
            return rz(sgn * math.sin(phase * 2 + off) * amp) @ ry(math.cos(phase * 2 + off) * amp * 0.6)
    elif gait == "flyer":
        if kind == "Wing":
            return rz(math.sin(phase * 2) * 0.75 * (1 if side == "R" else -1))
        if kind == "Tail":
            return ry(math.sin(phase) * 0.3)
        if kind == "Leg":
            return rx(0.5)
    elif gait == "float":
        if kind == "Arm":
            return rx(-0.35 + math.sin(phase) * 0.18 * (1 if side == "R" else -1))
    elif gait == "serpent":
        if kind == "Seg":
            return ry(math.sin(phase - k * 0.75) * (0.18 + k * 0.03))
        if kind == "Arm":
            return rx(math.sin(phase) * 0.4 * (1 if side == "R" else -1))
    return Matrix.Identity(4)


def anim(name, kinds, frames=12, cols=3, width=1080):
    kit.reset()
    _mats.clear()
    _meshes.clear()
    layout = json.load(open(LAYOUT))
    models = [m for m in layout["monsters"] if m["kind"] in kinds]
    models.sort(key=lambda m: kinds.index(m["kind"]))
    cell = 10.0
    rows = math.ceil(len(models) / cols)
    world_w = cols * cell
    H = int(width * rows / cols)
    records = []
    for i, model in enumerate(models):
        c, r = i % cols, i // cols
        center = Vector((world_w / 2 - (c + 0.5) * cell, 0, -(r + 0.5) * cell + rows * cell / 2 - cell * 0.06))
        parts = shown(model)
        pts = [q for p in parts for q in corners(p)]
        lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        mid = (lo + hi) / 2
        sc = cell * 0.7 / max(hi.x - lo.x, hi.y - lo.y, hi.z - lo.z, 1e-3)
        base = (Matrix.Translation(center) @ Matrix.Rotation(math.radians(14), 4, "X") @ Matrix.Rotation(math.radians(40), 4, "Z")
                @ Matrix.Scale(sc, 4) @ TO_BLENDER @ Matrix.Translation(-mid))
        joints = {p["name"]: Vector(p["joint"]) for p in parts if p.get("joint")}
        for p in parts:
            key = p.get("role") or p.get("shape", "Block")
            ob = bpy.data.objects.new(p["name"], unit_mesh(key))
            mat = material(p["color"], p["material"], p.get("transparency", 0))
            ob.data.materials.clear() if False else None
            ob.active_material = mat
            if ob.material_slots:
                ob.material_slots[0].link = "OBJECT"
                ob.material_slots[0].material = mat
            bpy.context.scene.collection.objects.link(ob)
            local = cf_matrix(p["cf"]) @ Matrix.Diagonal((p["size"][0], p["size"][1], p["size"][2], 1))
            limb = p["name"] if p.get("joint") else p.get("follows")
            records.append((ob, base, local, model["gait"], limb, joints.get(limb) if limb else None))
    sc = scene_setup(width, H, world_w, Vector((0, 0, 0)))
    sc.cycles.samples = 10
    paths = []
    for f in range(frames):
        phase = 2 * math.pi * f / frames
        for (ob, base, local, gait, limb, j) in records:
            if limb and j is not None:
                turn = gait_turn(gait, limb, phase)
                ob.matrix_world = base @ Matrix.Translation(j) @ turn @ Matrix.Translation(-j) @ local
            else:
                ob.matrix_world = base @ local
        path = os.path.join(OUT, f"_{name}_{f:02d}.png")
        sc.render.filepath = path
        bpy.ops.render.render(write_still=True)
        paths.append(path)
    if Image:
        imgs = [Image.open(p).convert("RGB") for p in paths]
        gif = os.path.join(OUT, name + ".gif")
        imgs[0].save(gif, save_all=True, append_images=imgs[1:], duration=90, loop=0, optimize=True)
        for p in paths:
            os.remove(p)
        print("wrote", gif)


# ── close-ups: a few characters front and back, larger, weapon in hand; the weapon fit; R6 walking ──
def r6_pose(phase, amp=0.75):
    """The R6 walk (Roblox's own animation swings arms and legs about their joints' X axis):
    the right arm with the left leg. Turns about the rig's X in Roblox space."""
    s = math.sin(phase)
    rx = lambda a: Matrix.Rotation(a, 4, "X")
    return {"Right Arm": rx(s * amp * 0.85), "Left Arm": rx(-s * amp * 0.85), "Right Leg": rx(-s * amp), "Left Leg": rx(s * amp)}


def studio_light(sc, bg=(0.045, 0.05, 0.07)):
    """A key, a fill and a rim, and a soft blue-grey sky: shapes read by their shading."""
    for o in [o for o in sc.collection.objects if o.type == "LIGHT"]:
        bpy.data.objects.remove(o)
    sc.world.node_tree.nodes["Background"].inputs[0].default_value = (0.32, 0.35, 0.42, 1)
    sc.world.node_tree.nodes["Background"].inputs[1].default_value = 0.55
    # (the background seen by the camera stays dark: a light path trick)
    try:
        nt = sc.world.node_tree
        lp = nt.nodes.new("ShaderNodeLightPath")
        mix = nt.nodes.new("ShaderNodeMixShader")
        dark = nt.nodes.new("ShaderNodeBackground")
        dark.inputs[0].default_value = bg + (1,)
        out = nt.nodes["World Output"]
        nt.links.new(lp.outputs["Is Camera Ray"], mix.inputs[0])
        nt.links.new(nt.nodes["Background"].outputs[0], mix.inputs[1])
        nt.links.new(dark.outputs[0], mix.inputs[2])
        nt.links.new(mix.outputs[0], out.inputs["Surface"])
    except Exception:
        pass
    for i, (rot, energy, color) in enumerate((((55, 0, 210), 3.4, (1.0, 0.96, 0.9)), ((70, 0, 120), 1.1, (0.8, 0.88, 1.0)),
                                              ((-60, 0, 10), 2.6, (0.85, 0.9, 1.0)))):
        l = bpy.data.objects.new(f"light{i}", bpy.data.lights.new(f"light{i}", "SUN"))
        l.data.energy = energy
        l.data.color = color
        l.data.angle = math.radians(8)
        l.rotation_euler = [math.radians(a) for a in rot]
        sc.collection.objects.link(l)


def grid(name, cells, cols, cell_w, aspect, title, width, use_kit=True, samples=32, roles=None):
    """cells: [(model, turn, fixed, label, pose, tilt)] laid out left to right, top to bottom, in
    portrait cells (height = aspect x width)."""
    kit.reset()
    _mats.clear()
    _meshes.clear()
    _faces.clear()
    rows = math.ceil(len(cells) / cols)
    cell_h = cell_w * aspect
    world_w = cols * cell_w
    for i, (model, turn, fixed, label, pose, tilt) in enumerate(cells):
        c, r = i % cols, i // cols
        center = Vector((world_w / 2 - (c + 0.5) * cell_w, 0, -(r + 0.5) * cell_h + rows * cell_h / 2))
        place(model, center, cell_w * 0.8, turn, use_kit, fixed=fixed, tilt=tilt, roles=roles, pose=pose)
    H = int(width * rows * cell_h / world_w)
    sc = scene_setup(width, H, world_w, Vector((0, 0, 0)))
    sc.cycles.samples = samples
    studio_light(sc)
    path = os.path.join(OUT, name + ".png")
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    if Image:
        img = Image.open(path).convert("RGB")
        top = 34
        canvas = Image.new("RGB", (img.width, img.height + top), (8, 10, 16))
        canvas.paste(img, (0, top))
        d = ImageDraw.Draw(canvas)
        try:
            font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 15)
            small = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 13)
        except Exception:
            font = small = ImageFont.load_default()
        d.text((10, 8), title, fill=(255, 150, 110), font=font)
        cw, ch = img.width / cols, img.height / rows
        for i, cell in enumerate(cells):
            c, r = i % cols, i // cols
            d.text((c * cw + 8, top + r * ch + 6), cell[3], fill=(225, 225, 235), font=small)
        canvas.save(path)
    print("wrote", path)
    return path


CLOSEUP = ["fighter_a", "mage_a", "tank_a", "ranger_a"]
CLOSEUP2 = ["assassin_a", "healer_a", "streetwear", "office"]


def closeup(layout, ids, name, use_kit=True, title=None):
    """Front and back of each character, at one scale, weapon in hand."""
    models = {m["preset"]: m for m in layout["closeups"]}
    front, back = [], []
    fixed = (1.42, (0.0, -0.32, 0.0))
    for pid in ids:
        m = models[pid]
        front.append((m, 28, fixed, m["name"] + " · front", None, 6))
        back.append((m, 208, fixed, m["name"] + " · back", None, 6))
    return grid(name, front + back, len(ids), 9.0, 1.12, title or "BITLEVELING · CHARACTERS (Cycles)", 1800, use_kit)


def crops(name, shots, cols, px, title, samples=12, use_kit=True, tilt=None):
    """Each shot rendered alone (a close crop: the camera on `target`, `width` studs across),
    then laid out as a sheet. shots: [(model, turn, target (root space), width, label)]. `tilt`:
    how far each model is tipped toward the camera (seen a little from above)."""
    kit.reset()
    _mats.clear()
    _meshes.clear()
    _faces.clear()
    spacing = 40.0
    centres = []
    for i, shot in enumerate(shots):
        model, turn, target, width, label = shot[:5]
        pose = shot[5] if len(shot) > 5 else None
        c = Vector((i * spacing, 0, 0))
        place(model, c, 1.0, turn, use_kit, fixed=(1.0, target), tilt=tilt if tilt is not None else (0 if not pose else 4), pose=pose)
        centres.append((c, width))
    sc = scene_setup(px, px, 4.0, Vector((0, 0, 0)))
    sc.cycles.samples = samples
    studio_light(sc)
    cam = sc.camera
    tiles = []
    for i, (c, width) in enumerate(centres):
        cam.data.ortho_scale = width
        cam.location = c + Vector((0, 60, 0))
        path = os.path.join(OUT, f"_crop{i:03d}.png")
        sc.render.filepath = path
        bpy.ops.render.render(write_still=True)
        tiles.append(path)
    rows = math.ceil(len(shots) / cols)
    top = 34
    sheet_img = Image.new("RGB", (cols * px, rows * px + top), (8, 10, 16))
    d = ImageDraw.Draw(sheet_img)
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 15)
        small = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 12)
    except Exception:
        font = small = ImageFont.load_default()
    d.text((10, 8), title, fill=(255, 150, 110), font=font)
    for i, path in enumerate(tiles):
        c, r = i % cols, i // cols
        sheet_img.paste(Image.open(path).convert("RGB"), (c * px, top + r * px))
        d.text((c * px + 6, top + r * px + 4), shots[i][4], fill=(225, 225, 235), font=small)
        os.remove(path)
    out = os.path.join(OUT, name + ".png")
    sheet_img.save(out)
    print("wrote", out)
    return out


def fit_sheet(layout, name="fit", families=None):
    """Every weapon family in the hand: the right hand, front and side, close (the left too for
    the families held in both hands)."""
    models = layout["fit"]
    if families:
        models = [m for m in models if m["family"] in families]
    shots = []
    for m in models:
        for side, turn in (("Right", -90), ("Left", 90)):
            held = any(p["name"].startswith("Weapon") and p.get("follows") == side + " Arm" for p in m["parts"])
            if side == "Left" and not held:
                continue
            arm = next(p for p in m["parts"] if p["name"] == side + " Arm")
            hand = (arm["cf"][0], arm["cf"][1] - 0.85, arm["cf"][2] - 0.2)
            tag = "" if side == "Right" else " (left)"
            shots.append((m, 0, hand, 3.4, m["family"] + tag + " · front"))
            shots.append((m, turn, hand, 3.4, m["family"] + tag + " · side"))
    return crops(name, shots, 8, 225, "BITLEVELING · EVERY WEAPON FAMILY IN THE HAND (front, side; the left hand too where it holds)")


def walk_sheet(layout, ids, name="walk", frames=(0.0, 1.5708, 3.1416, 4.7124), use_kit=True):
    """Characters mid-stride (the R6 walk), side and three-quarter: the shoulders and hips."""
    models = {m["preset"]: m for m in layout["closeups"] + [dict(r, preset=r["preset"]) for r in layout["rigs"]]}
    shots = []
    for pid in ids:
        m = models[pid]
        for ph in frames:
            shots.append((m, -90, (0.0, -0.4, 0.0), 7.0, f"{m['name']} · stride {int(math.degrees(ph))}", r6_pose(ph)))
        shots.append((m, -35, (0.0, -0.4, 0.0), 7.0, f"{m['name']} · stride, 3/4", r6_pose(frames[1])))
    return crops(name, shots, len(frames) + 1, 360, "BITLEVELING · THE R6 WALK WITH THE KIT: SHOULDERS AND HIPS (side, three-quarter)", samples=20, use_kit=use_kit)


BODY_PARTS = {"Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "Hips", "Shoe", "Boot", "Sole"}


def body_sheet(layout, name="body", use_kit=True, colors=True):
    """The body alone (the six parts, the hips, the shoes), from every side and in
    stride: for modelling the body meshes."""
    m = layout["fit"][0]
    m = dict(m, parts=[p for p in m["parts"] if p["name"] in BODY_PARTS])
    if colors:
        tint = {"Torso": [70, 110, 160], "Left Arm": [214, 170, 140], "Right Arm": [214, 170, 140], "Left Leg": [60, 64, 80], "Right Leg": [60, 64, 80], "Hips": [60, 64, 80]}
        m["parts"] = [dict(p, color=tint.get(p["name"], p["color"])) for p in m["parts"]]
    fixed = (1.25, (0.0, -0.35, 0.0))
    cells = [(m, 0, fixed, "front", None, 2), (m, 35, fixed, "three-quarter", None, 8), (m, 90, fixed, "side", None, 2),
             (m, 180, fixed, "back", None, 2)]
    for ph in (1.5708, 4.7124):
        cells.append((m, 90, fixed, f"stride {int(math.degrees(ph))}", r6_pose(ph, 0.8), 2))
    cells.append((m, 30, fixed, "stride, 3/4", r6_pose(1.5708, 0.8), 8))
    cells.append((m, -60, fixed, "stride, back 3/4", r6_pose(4.7124, 0.8), 8))
    return grid(name, cells, 4, 8.0, 1.05, "BITLEVELING · THE R6 BODY MESHES (and in stride)", 1800, use_kit, samples=24)


RANK_LETTERS = "EDCBAS"


def lineup_sheets(looks, prefix="lineup", classes=None, use_kit=True):
    """Every class from E-rank to S-rank in the gear "wear my class" gives at that rank, weapon
    in hand, three-quarter front, at one scale (dump_layout -- looks: out/looks.json), and each
    rank's aura as motes and light: one picture per class."""
    out = []
    for row in looks["lineups"]:
        if classes and row["class"] not in classes:
            continue
        fixed = (1.45, (0.0, -0.45, 0.0))
        cells = []
        garb = row["class"] == "garments"  # (dump_layout's row of the draped garments)
        for m in row["rigs"]:
            cells.append((m, 24, fixed, m["name"] if garb else f"{RANK_LETTERS[m['rank'] - 1]} · {m['name']}", None, 4))
        what = "DRAPED GARMENTS (GarmentCode, the kit's ninth set)" if garb else f"{row['name'].upper()}, E-RANK TO S-RANK"
        out.append(grid(f"{prefix}_{row['class']}", cells, 6, 7.0, 1.6, f"BITLEVELING · {what} (Cycles, " + ("with the mesh kit" if use_kit else "as parts, no kit") + ")", 1800, use_kit, samples=20))
    return out


def people_sheets(people, prefix="people", use_kit=True, which=None):
    """Every named person as the game draws them (dump_layout -- people: out/people.json): the
    roster's 128 sixteen to a row, and the guilds' masters; each named under their feet."""
    out = []
    fixed = (1.45, (0.0, -0.45, 0.0))
    how = "with the mesh kit" if use_kit else "as parts, no kit"
    for sh in people["sheets"]:
        if which and sh["name"] not in which:
            continue
        # (a long label, "name · guild", on two lines)
        cells = [(m, 20, fixed, m["name"].replace(" · ", "\n"), None, 4) for m in sh["rigs"]]
        cols = 16 if len(cells) > 40 else 11
        out.append(grid(f"{prefix}_{sh['name']}", cells, cols, 7.0, 1.6, f"BITLEVELING · {sh['title']} (Cycles, {how})", 150 * cols, use_kit, samples=20))
    return out


def lineup_close(looks, cls, name, use_kit=True):
    """One class's six ranks close, front and back (for checking the pieces)."""
    row = next(r for r in looks["lineups"] if r["class"] == cls)
    shots = []
    for m in row["rigs"]:
        for turn, side in ((20, "front"), (200, "back")):
            shots.append((m, turn, (0.0, 0.3, 0.0), 7.5, f"{RANK_LETTERS[m['rank'] - 1]} · {m['name']} · {side}"))
    return crops(name, shots, 6, 330, f"BITLEVELING · {row['name'].upper()} GEAR, CLOSE (front, back)", samples=14, use_kit=use_kit)


def faces_sheet(looks, name="faces", use_kit=True, per=None, which=None):
    """Heads close: every expression, and the haircuts (front and three-quarter)."""
    shots = []
    for m in looks["faces"][: per or len(looks["faces"])]:
        if which and not any(w.lower() in m["name"].lower() for w in which):
            continue
        head = next(p for p in m["parts"] if p["name"] == "Head")
        # (BL_FACEW: how wide the crop is, in studs; under 2 it's the face alone)
        w = float(os.environ.get("BL_FACEW", "2.9"))
        target = (head["cf"][0], head["cf"][1] - (0.25 if w > 2 else -0.02), head["cf"][2])
        shots.append((m, 0, target, w, m["name"] + " · front"))
        shots.append((m, 40, target, w, m["name"] + " · 3/4"))
        shots.append((m, 160, target, w, m["name"] + " · back"))
    return crops(name, shots, 9, 240, "BITLEVELING · FACES AND HAIR, CLOSE (front, three-quarter, back)", samples=16, use_kit=use_kit)


# where each accessory is worn, in the rig's root space (the torso's centre at 0): (target, studs
# across, turn)
ACC_VIEW = {
    "head": ((0.0, 1.75, 0.0), 2.6, 25), "face": ((0.0, 1.6, 0.0), 2.0, 18), "ear": ((0.0, 1.75, 0.0), 2.3, 300),
    "neck": ((0.0, 0.6, 0.0), 2.8, 12), "chest": ((0.0, 0.5, 0.0), 2.8, 12), "wrist": ((1.5, -0.5, 0.0), 2.3, 35),
    "hand": ((1.5, -0.85, -0.2), 1.7, 30), "gloves": ((0.0, -0.6, 0.0), 4.4, 15), "waist": ((0.0, -0.85, 0.0), 3.0, 15),
    "hip": ((1.0, -1.1, -0.1), 2.6, 55), "shoulder": ((0.6, 0.6, 0.0), 3.4, 150), "float": ((0.6, 1.0, 0.3), 5.0, 160),
    "back": ((0.0, -0.1, 0.0), 6.2, 160),
}


def accessories_sheets(acc, prefix="acc", use_kit=True):
    """Every piece worn alone, close on where it's worn (dump_layout -- accessories), and each class
    in six at once."""
    # (BL_BY_SLOT=5: the pieces as dump_layout listed them, five to a row, each labelled with its
    # slot: ACC_IDS in slot order gives a row per slot)
    by_slot = int(os.environ.get("BL_BY_SLOT") or 0)
    shots = []
    for m in acc["shots"]:
        target, width, turn = ACC_VIEW.get(m.get("spot") or m.get("slot"), ((0.0, 3.0, 0.0), 5.0, 20))
        label = f"{m['grade']} · {m['name']}"
        shots.append((m, turn, target, width, f"{(m.get('slot') or '').upper()} · {label}" if by_slot else label))
    how = "with the mesh kit" if use_kit else "as parts, no kit"
    title = "ACCESSORIES BY SLOT (head, face, neck, ears, wrists, hands, waist, back)" if by_slot else "ACCESSORIES, EACH WHERE IT'S WORN"
    out = [crops(prefix + "_pieces", shots, by_slot or 8, 300 if by_slot else 230, f"BITLEVELING · {title} ({how})", samples=14, use_kit=use_kit)]
    for row in acc.get("sets", []):
        cells = [(m, 24, (1.45, (0.0, -0.45, 0.0)), m["name"], None, 4) for m in row["rigs"]]
        out.append(grid(prefix + "_sets", cells, 6, 7.0, 1.6, f"BITLEVELING · EACH CLASS IN SIX ACCESSORIES AT ONCE (head, face, neck, ears, wrists, hands, waist, back; {how})", 1800, use_kit, samples=20))
    return out


def hatfit_sheets(data, prefix="hatfit", use_kit=True, cuts=None, hats=None, views=(0, 40), rows=8, px=150, samples=10, width=3.0, lift=0.3, cols=None):
    """What's worn on the head over the haircuts (dump_layout -- hatfit): a row per piece, each
    haircut asked front and three-quarter, a little from above; pages of `rows` pieces.
    cuts / hats: the ids to show (default every one in the data); width: studs across a tile,
    lift: how far above the head's centre it looks; cols: tiles a row (default a piece a row)."""
    by = {(str(r["hat"]), str(r["cut"])): r for r in data["rigs"]}
    cut_list = [c for c in data["cuts"] if not cuts or str(c["id"]) in cuts]
    if cuts:
        cut_list.sort(key=lambda c: cuts.index(str(c["id"])))
    hat_list = [h for h in data["hats"] if not hats or h["id"] in hats]
    if hats:
        hat_list.sort(key=lambda h: hats.index(h["id"]))
    how = "with the mesh kit" if use_kit else "as parts, no kit"
    out = []
    pages = [hat_list[i:i + rows] for i in range(0, len(hat_list), rows)]
    for n, page in enumerate(pages):
        shots = []
        for h in page:
            for k, c in enumerate(cut_list):
                m = by.get((h["id"], str(c["id"])))
                if m is None:
                    continue
                head = next(p for p in m["parts"] if p["name"] == "Head")
                target = (head["cf"][0], head["cf"][1] + lift, head["cf"][2])
                short = c["name"].split(",")[0]
                for v, turn in enumerate(views):
                    label = (h["name"][:22] + "\n" if k == 0 and v == 0 else "") + (short if v == 0 else "")
                    shots.append((m, turn, target, width, label if cols is None else (h["name"][:16] + " · " if v == 0 and len(hat_list) > 1 else "") + (short if v == 0 else "")))
        title = f"BITLEVELING · WHAT'S WORN ON THE HEAD OVER THE HAIRCUTS, page {n + 1}/{len(pages)} (each cut front and 3/4; {how})"
        out.append(crops(f"{prefix}_p{n + 1:02d}", shots, cols or len(cut_list) * len(views), px, title, samples=samples, use_kit=use_kit, tilt=0 if width < 2 else 8))
    return out


def bosses_sheet(layout, name="bosses", use_kit=True):
    """The bosses (BossScenes) as they stand in their rooms, each with a boss's extra detail
    (Monsters.bossDetail), three-quarter from the front, larger."""
    rank = "EDCBAS"
    cells = []
    plain = os.environ.get("BL_NO_BOSS_DETAIL")  # (the kind as an ordinary monster: a before picture)
    back = {"crown_spiked": "crown", "pauldron_boss": "pauldron", "wing_ragged_r": "wing_r", "wing_ragged_l": "wing_l"}
    for b in layout.get("bosses", []):
        if plain:
            b = dict(b, parts=[dict(p, role=back.get(p.get("role"), p.get("role"))) for p in b["parts"] if not p["name"].startswith("Boss")])
        cells.append((b, 32, None, f"{rank[b['rank'] - 1]} · {b['id']} ({b['name']}, {b['tall']} studs)", None, 8))
    return grid(name, cells, 6, 9.0, 1.0, "BITLEVELING · THE BOSSES WITH THE MESH KIT AND A BOSS'S EXTRA DETAIL (crowns, horns, pauldrons, cores, spines, torn wings)", 1800, use_kit, samples=28)


def monster_grid(layout, kinds, name, title=None, cols=6, use_kit=True, width=1800):
    """Some monsters, larger (kinds: their ids, in the order given)."""
    by = {m["kind"]: m for m in layout["monsters"]}
    rank = "EDCBAS"
    cells = [(by[k], 32, None, f"{rank[by[k]['rank'] - 1]} · {by[k]['name']}", None, 8) for k in kinds if k in by]
    return grid(name, cells, cols, 9.0, 1.0, title or "BITLEVELING · MONSTERS WITH THE MESH KIT", width, use_kit, samples=24)


def monsters_pages(layout, per=30, prefix="monsters_p", use_kit=True):
    """Every monster, family by family, larger than the one-sheet bestiary: pages of `per`."""
    fam = {}
    for m in layout["monsters"]:
        fam.setdefault(m.get("family") or m["gait"], []).append(m)
    order = sorted(layout["monsters"], key=lambda m: (m.get("family") or "", m["rank"], m["kind"]))
    kinds = [m["kind"] for m in order]
    paths = []
    for i in range(0, len(kinds), per):
        page = i // per + 1
        paths.append(monster_grid(layout, kinds[i:i + per], f"{prefix}{page}", f"BITLEVELING · THE BESTIARY WITH THE MESH KIT, FAMILY BY FAMILY ({page}/{math.ceil(len(kinds) / per)})", use_kit=use_kit))
    return paths


def kit_items(layout):
    # each role at the proportions of a part that really plays it (a wing is long and thin)
    sizes = {}
    for group in ("monsters", "weapons", "rigs", "bosses"):
        for m in layout.get(group, []):
            for p in m["parts"]:
                r = p.get("role")
                if r and r not in sizes:
                    sizes[r] = p["size"]
    # the second set's roles, at the proportions their parts will have (outfits and weapons ask for them)
    typical = {
        "shield_round": [0.22, 2.0, 2.0], "shield_kite": [0.22, 2.6, 1.6], "shield_tower": [0.3, 3.2, 1.8], "shield_buckler": [0.2, 1.1, 1.1],
        "blade_curved": [0.1, 0.32, 3.0], "blade_wide": [0.14, 0.7, 3.0], "axe_double": [0.12, 1.2, 1.7], "spear_leaf": [0.08, 1.0, 0.4],
        "trident_head": [0.12, 1.1, 0.9], "mace_flanged": [0.8, 0.9, 0.8], "orb_cage": [0.9, 0.9, 0.9], "staff_crescent": [0.15, 0.9, 1.1],
        "fan_blade": [0.1, 1.1, 1.8], "robe_skirt": [2.3, 2.2, 1.4], "robe_sleeve": [1.3, 1.8, 1.3], "hood_cowl": [1.6, 1.6, 1.7],
        "pauldron_spiked": [1.3, 0.8, 1.3], "helm_winged": [2.4, 1.5, 1.5], "helm_horned": [2.4, 1.9, 1.5], "crown": [1.35, 0.7, 1.35],
        "gauntlet": [1.1, 1.0, 1.1], "boot": [1.05, 0.9, 1.35], "belt_pouch": [0.55, 0.45, 0.32], "cape_skinned": [2.0, 3.0, 0.14],
        "scarf_skinned": [0.32, 1.5, 0.1],
        "head_elf": [2.2, 1.2, 1.1], "beard": [0.9, 1.1, 0.3], "head_insect": [1.3, 1.0, 1.4],
        "mandible": [0.35, 0.2, 0.7], "antenna": [0.12, 1.2, 0.5], "thorax_insect": [1.4, 1.1, 1.8], "abdomen_insect": [1.6, 1.3, 2.6],
        "pincer": [0.7, 0.9, 1.2], "stinger": [0.5, 0.9, 0.6], "skull": [1.1, 1.2, 1.2], "ribcage": [1.8, 1.9, 1.1],
        "bone_limb": [0.45, 2.0, 0.45], "tentacle": [0.5, 2.6, 0.5], "shell_dome": [2.6, 1.6, 2.6],
        "wing_feather_r": [4.5, 0.2, 2.6], "wing_feather_l": [4.5, 0.2, 2.6], "wing_insect_r": [3.2, 0.06, 1.2], "wing_insect_l": [3.2, 0.06, 1.2],
        "fin": [0.12, 1.2, 1.6], "maw": [1.6, 1.2, 2.2], "mane": [2.2, 1.4, 2.2], "hoof_leg": [0.6, 2.4, 0.6], "claw_hand": [0.8, 2.2, 0.8],
        "trunk_bark": [2.2, 3.4, 2.2], "leaf_crown": [4, 2.8, 4], "root_leg": [0.9, 2.2, 0.9], "flame_core": [1.6, 2.6, 1.6],
        "crystal_cluster": [1.6, 1.8, 1.6], "head_demon": [1.8, 1.8, 1.3], "head_beast_maned": [2.0, 1.8, 2.0],
        "cap_fungal": [2.3, 0.8, 2.3], "gills_fungal": [1.9, 0.18, 1.9], "wing_wasp_r": [3.0, 0.06, 1.1], "wing_wasp_l": [3.0, 0.06, 1.1],
        "sting_wasp": [0.14, 0.14, 0.75], "abdomen_wasp": [1.6, 1.6, 1.6], "shell_tortoise": [2.7, 0.9, 2.9], "ear_gremlin_r": [1.25, 0.16, 0.6],
        "ear_gremlin_l": [1.25, 0.16, 0.6], "teeth_gremlin": [0.66, 0.2, 0.08], "braid_dwarf": [0.2, 0.55, 0.2], "ring_x": [0.15, 1.8, 1.8],
    }
    items = []
    for role in kit.ROLES:
        size = sizes.get(role) or typical.get(role, [1, 1, 1])
        items.append({"role": role, "parts": [{"name": role, "role": role, "size": size, "cf": [0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1], "color": [170, 176, 190], "material": "SmoothPlastic", "shape": "Block"}]})
    return items


# ── whole places (dump_layout.luau -- dungeon): every part and light in the world, a camera in it ──
RAID_SIZES = {"pc": (960, 600), "phone": (390, 844)}


def raid_material(rgb, kind, transparency, fog, density):
    """A part's material with the place's own haze: further from the camera, more of the fog's colour."""
    key = ("raid", tuple(rgb), kind, round(transparency, 2))
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new(f"r{len(_mats)}")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    lin = tuple((c / 255) ** 2.2 for c in rgb[:3]) + (1,)
    bsdf.inputs["Base Color"].default_value = lin
    rough, metal = 0.62, 0.0
    if kind in ("Metal", "DiamondPlate", "CorrodedMetal", "Foil"):
        rough, metal = 0.36, 0.8
    elif kind in ("Glass", "Ice", "ForceField"):
        rough = 0.12
    elif kind in ("Fabric", "Wood", "WoodPlanks", "Slate", "Cobblestone", "Concrete", "Leather", "Basalt", "Rock", "Sand", "Snow", "Ground", "Grass", "Brick", "Pebble", "Limestone", "Sandstone", "CrackedLava", "Asphalt", "Pavement", "Mud", "LeafyGrass", "Granite", "Marble", "Salt", "Glacier"):
        rough = 0.85
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if kind == "Neon":
        # (a faint neon, a shaft of light or a mist, glows faintly: Roblox's does)
        bsdf.inputs["Emission Color"].default_value = lin
        bsdf.inputs["Emission Strength"].default_value = 5.0 * max(0.08, 1 - transparency)
    if transparency > 0.01:
        bsdf.inputs["Alpha"].default_value = max(0.04, 1 - transparency)
    out = nt.nodes["Material Output"]
    cam = nt.nodes.new("ShaderNodeCameraData")
    mul = nt.nodes.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = -density * 0.016
    ex = nt.nodes.new("ShaderNodeMath")
    ex.operation = "EXPONENT"
    inv = nt.nodes.new("ShaderNodeMath")
    inv.operation = "SUBTRACT"
    inv.inputs[0].default_value = 1.0
    cap = nt.nodes.new("ShaderNodeMath")
    cap.operation = "MINIMUM"
    cap.inputs[1].default_value = 0.9
    haze = nt.nodes.new("ShaderNodeEmission")
    haze.inputs[0].default_value = tuple((c / 255) ** 2.2 for c in fog) + (1,)
    haze.inputs[1].default_value = 1.0
    mix = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(cam.outputs["View Distance"], mul.inputs[0])
    nt.links.new(mul.outputs[0], ex.inputs[0])
    nt.links.new(ex.outputs[0], inv.inputs[1])
    nt.links.new(inv.outputs[0], cap.inputs[0])
    nt.links.new(cap.outputs[0], mix.inputs[0])
    nt.links.new(bsdf.outputs[0], mix.inputs[1])
    nt.links.new(haze.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs["Surface"])
    _mats[key] = m
    return m


def raid_cylinder():
    if "RaidCyl" in _meshes:
        return _meshes["RaidCyl"]
    import bmesh
    me = bpy.data.meshes.new("RaidCyl")
    bm = bmesh.new()
    # (a Roblox cylinder lies along its X)
    bmesh.ops.create_cone(bm, cap_ends=True, segments=20, radius1=0.5, radius2=0.5, depth=1.0, matrix=Matrix.Rotation(math.radians(90), 4, "Y"))
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = len(p.vertices) == 4
    _meshes["RaidCyl"] = me
    return me


def raid_render(scene, device, path, samples=16):
    kit.reset()
    _mats.clear()
    _meshes.clear()
    W, H = scene.get("size") or RAID_SIZES[device]
    mood = scene.get("mood") or {}
    fog = mood.get("fog") or [14, 14, 20]
    amb = mood.get("ambient") or [74, 70, 80]
    density = mood.get("density") or 0.32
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
    sc.render.film_transparent = False
    try:
        sc.view_settings.view_transform = "Standard"
    except Exception:
        pass
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    nt = world.node_tree
    bg = nt.nodes["Background"]
    bg.inputs[0].default_value = tuple((c / 255) ** 2.2 for c in amb) + (1,)
    bg.inputs[1].default_value = 1.0 if mood.get("outdoor") else 0.75
    lp = nt.nodes.new("ShaderNodeLightPath")
    mixw = nt.nodes.new("ShaderNodeMixShader")
    sky = nt.nodes.new("ShaderNodeBackground")
    sky.inputs[0].default_value = tuple((c / 255) ** 2.2 for c in fog) + (1,)
    nt.links.new(lp.outputs["Is Camera Ray"], mixw.inputs[0])
    nt.links.new(bg.outputs[0], mixw.inputs[1])
    nt.links.new(sky.outputs[0], mixw.inputs[2])
    nt.links.new(mixw.outputs[0], nt.nodes["World Output"].inputs["Surface"])
    sc.world = world
    coll = sc.collection
    for p in scene["parts"]:
        shape = p.get("shape", "Block")
        if p.get("mesh") == "Head":
            me = unit_mesh("Head")
        elif shape == "Cylinder":
            me = raid_cylinder()
        else:
            me = unit_mesh(shape if shape in ("Ball", "Wedge") else "Block")
        ob = bpy.data.objects.new(p["name"], me)
        sx, sy, sz = p["size"]
        ob.matrix_world = TO_BLENDER @ cf_matrix(p["cf"]) @ Matrix.Diagonal((sx, sy, sz, 1))
        mat = raid_material(p["color"], p["material"], p.get("transparency", 0), fog, density)
        if not ob.material_slots:
            ob.data.materials.append(mat)
        ob.material_slots[0].link = "OBJECT"
        ob.material_slots[0].material = mat
        coll.objects.link(ob)
    for i, l in enumerate(scene["lights"]):
        data = bpy.data.lights.new(f"l{i}", "POINT")
        data.energy = l["brightness"] * (l["range"] ** 2) * (mood.get("lightScale") or 2.4)
        data.color = tuple(l["color"])
        data.shadow_soft_size = 1.2
        ob = bpy.data.objects.new(f"l{i}", data)
        x, y, z = l["pos"]
        ob.location = TO_BLENDER @ Vector((x, y, z))
        coll.objects.link(ob)
    c = scene.get("cam") or scene[device]
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "PERSP"
    cam.data.sensor_fit = "VERTICAL"
    cam.data.angle_y = math.radians(c["fov"])
    cam.data.clip_start, cam.data.clip_end = 0.1, 3000
    cam.matrix_world = TO_BLENDER @ cf_matrix(c["cf"])
    coll.objects.link(cam)
    sc.camera = cam
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def raid_sheet(paths, labels, cols, path, cell_w):
    if not Image:
        return
    imgs = [Image.open(p).convert("RGB") for p in paths]
    w, h = imgs[0].size
    k = cell_w / w
    cw, ch = int(w * k), int(h * k)
    rows = math.ceil(len(imgs) / cols)
    canvas = Image.new("RGB", (cols * cw, rows * (ch + 18)), (8, 10, 16))
    d = ImageDraw.Draw(canvas)
    try:
        small = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 11)
    except Exception:
        small = ImageFont.load_default()
    for i, im in enumerate(imgs):
        x, y = (i % cols) * cw, (i // cols) * (ch + 18)
        canvas.paste(im.resize((cw, ch)), (x, y + 18))
        d.text((x + 4, y + 3), labels[i][: int(cw / 6.2)], fill=(225, 225, 235), font=small)
    canvas.save(path, quality=88)
    print("wrote", path)


def dungeon(args):
    """preview.py dungeon [themes,comma|all] [views,comma|all]: the server's dungeons (dump_layout.luau --
    dungeon) from above with the roofs off and from a character's eye, lit only by their own lights
    (a dungeon gets none of the server's sun), and contact sheets of them (out/dungeon/)."""
    data = json.load(open(os.path.join(OUT, "dungeon.json")))
    themes = None if not args or args[0] == "all" else set(args[0].split(","))
    views = None if len(args) < 2 or args[1] == "all" else set(args[1].split(","))
    out = os.path.join(OUT, "dungeon")
    os.makedirs(out, exist_ok=True)
    samples = int(os.environ.get("RAID_SAMPLES", "16"))
    by_view = {}
    for scene in data["scenes"]:
        if (themes and scene["theme"] not in themes) or (views and scene["view"] not in views):
            continue
        # nothing but its own lights and glow: a little grey so the unlit isn't a hole in the picture
        scene["mood"] = {"ambient": [10, 10, 12], "fog": [2, 2, 3], "density": 0.05, "lightScale": float(os.environ.get("DUNGEON_LIGHT", "4"))}
        path = os.path.join(out, scene["id"] + ".png")
        raid_render(scene, "pc", path, samples)
        by_view.setdefault(scene["view"], []).append((path, scene["title"]))
        print("wrote", path, flush=True)
    for view, items in by_view.items():
        if len(items) > 1:
            cols = 2 if view == "top" else 3
            per = cols * (5 if view == "top" else 3)
            for n in range(0, len(items), per):
                chunk = items[n:n + per]
                raid_sheet([p for p, _ in chunk], [t for _, t in chunk], cols, os.path.join(out, f"sheet_{view}_{n // per + 1}.jpg"), 720 if view == "top" else 480)


def main():
    what = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else (sys.argv[1] if len(sys.argv) > 1 else "all")
    if what == "dungeon":
        dungeon(sys.argv[sys.argv.index("dungeon") + 1:])
        return
    if what == "world":
        # the world kit on the city, the dungeons and the sparring hall, before and after (world_preview.py)
        import world_preview
        world_preview.main(sys.argv[sys.argv.index("world") + 1:])
        return
    if what == "accessories":
        # (dump_layout -- accessories writes out/accessories.json; BL_NOKIT=1 as parts)
        acc = json.load(open(os.environ.get("BL_ACC") or os.path.join(OUT, "accessories.json")))
        use_kit = os.environ.get("BL_NOKIT") != "1"
        accessories_sheets(acc, os.environ.get("BL_PREFIX", "") + ("" if use_kit else "nokit_") + "acc", use_kit=use_kit)
        return
    if what == "hatfit":
        # (dump_layout -- hatfit writes out/hatfit.json; BL_NOKIT=1 as parts; BL_CUTS=a,b and
        # BL_HATS=a,b the haircuts and pieces to show, BL_ROWS pieces a page, BL_PX a tile)
        data = json.load(open(os.environ.get("BL_HATFIT") or os.path.join(OUT, "hatfit.json")))
        use_kit = os.environ.get("BL_NOKIT") != "1" and data.get("kit", True)
        split = lambda k: [x for x in os.environ.get(k, "").split(",") if x] or None
        hatfit_sheets(data, os.environ.get("BL_PREFIX", "") + ("hatfit" if use_kit else "nokit_hatfit"), use_kit=use_kit,
                      cuts=split("BL_CUTS"), hats=split("BL_HATS"), rows=int(os.environ.get("BL_ROWS") or 8),
                      px=int(os.environ.get("BL_PX") or 170), samples=int(os.environ.get("BL_SAMPLES") or 10),
                      views=tuple(float(v) for v in os.environ.get("BL_VIEWS", "0,40").split(",")),
                      width=float(os.environ.get("BL_WIDTH") or 3.0), lift=float(os.environ.get("BL_LIFT") or 0.3),
                      cols=int(os.environ["BL_COLS"]) if os.environ.get("BL_COLS") else None)
        return
    if what.startswith("people"):
        # (every named person: dump_layout -- people writes out/people.json; BL_NOKIT=1 as parts;
        # people:roster or people:guilds for one sheet)
        people = json.load(open(os.environ.get("BL_PEOPLE") or os.path.join(OUT, "people.json")))
        use_kit = os.environ.get("BL_NOKIT") != "1"
        which = what.split(":")[1].split(",") if ":" in what else None
        people_sheets(people, os.environ.get("BL_PREFIX", "") + ("" if use_kit else "nokit_") + "people", use_kit=use_kit, which=which)
        return
    if what.startswith("lineups") or what.startswith("faces") or what.startswith("close:"):
        # (the class lineups and the heads: dump_layout -- looks writes out/looks.json)
        looks = json.load(open(os.environ.get("BL_LOOKS") or os.path.join(OUT, "looks.json")))
        prefix = os.environ.get("BL_PREFIX", "")
        arg = what.split(":")[1].split(",") if ":" in what else None
        # (BL_NOKIT=1: as the game draws them with no kit in the place, from parts)
        use_kit = os.environ.get("BL_NOKIT") != "1"
        if not use_kit:
            prefix += "nokit_"
        if what.startswith("close:"):
            lineup_close(looks, arg[0], prefix + "close_" + arg[0], use_kit=use_kit)
        elif what.startswith("lineups"):
            lineup_sheets(looks, prefix + "lineup", arg, use_kit=use_kit)
        else:
            faces_sheet(looks, prefix + "faces" + ("_some" if arg else ""), which=arg, use_kit=use_kit)
        return
    layout = json.load(open(LAYOUT))
    rank = "EDCBAS"
    if what in ("monsters", "all"):
        sheet("monsters", layout["monsters"], 8, 10.0, 35, "BITLEVELING · THE BESTIARY WITH THE BLENDER MESH KIT (Cycles), E TO S",
              lambda m: f"{rank[m['rank'] - 1]} · {m['name']}", width=1500)
    if what in ("weapons", "all"):
        sheet("weapons", layout["weapons"], 10, 10.0, 80, "BITLEVELING · EVERY WEAPON WITH THE MESH KIT (side view)",
              lambda w: w["name"][:24], width=1800)
    if what in ("outfits", "all"):
        sheet("outfits", layout["rigs"], 8, 10.0, 25, "BITLEVELING · OUTFIT PRESETS WITH THE MESH KIT (capes, pauldrons, cuirass, helms...)",
              lambda r: r["name"], width=1600)
    if what in ("anim", "all"):
        anim("monsters_walk", ["goblin", "dire_wolf", "wyvern", "spider", "naga", "stone_golem"], frames=12)
    if what in ("families", "all"):
        third = [r for r in kit.ROLES if list(kit.ROLES).index(r) >= list(kit.ROLES).index("head_elf")]
        items = [it for it in kit_items(layout) if it["role"] in third]
        sheet("kit_families", items, 8, 10.0, 35, "BITLEVELING · MONSTER-FAMILY MESHES (elves, dwarves, insects, undead, demons, plants, elementals)", lambda it: it["role"], width=1600)
    if what in ("kit", "all"):
        sheet("kit", kit_items(layout), 10, 10.0, 35, "BITLEVELING · THE MESH KIT: ONE MESH PER ROLE (each one stretches to the part that plays it)",
              lambda it: it["role"], width=1800)
    if what in ("closeup", "characters", "all"):
        closeup(layout, CLOSEUP, "characters", title="BITLEVELING · CHARACTERS WITH THE MESH KIT, WEAPON IN HAND (front, back)")
        closeup(layout, CLOSEUP2, "characters2", title="BITLEVELING · CHARACTERS WITH THE MESH KIT, WEAPON IN HAND (front, back)")
    if what == "closeup-parts":
        closeup(layout, CLOSEUP, "characters_parts", use_kit=False, title="BITLEVELING · CHARACTERS AS PARTS (no kit)")
    if what in ("fit", "all"):
        fit_sheet(layout)
    if what.startswith("fit:"):
        fit_sheet(layout, "fit_some", what[4:].split(","))
    if what in ("walk", "all"):
        walk_sheet(layout, ["fighter_a", "streetwear", "ranger_a"])
    if what in ("body", "all"):
        body_sheet(layout)
    if what in ("bosses", "all"):
        bosses_sheet(layout)
    if what == "bosses-parts":
        bosses_sheet(layout, "bosses_parts", use_kit=False)
    if what in ("pages", "all"):
        monsters_pages(layout)
    if what.startswith("mon:"):
        monster_grid(layout, what[4:].split(","), "mon_some")


if __name__ == "__main__":
    main()
