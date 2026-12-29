"""
DRAWS THE RIGS (from tools/avatar/garb_scene.luau) with their own meshes, lit like a character sheet.

    python tools/blender/garb/shot.py scene.json out.png [--views front,q,side,back] [--px 260]
        [--samples 24] [--cols 4] [--ref sheet.png:x0,y0,x1,y1] [--zoom head|body]
Each rig is a row of its views (or, with one view, cells in columns). --ref puts a crop of a
reference sheet above the picture.
"""
import json
import math
import os
import pickle
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import hairpic

args = [a for a in sys.argv[1:]]


def opt(name, d):
    if name in args:
        i = args.index(name)
        v = args[i + 1]
        del args[i : i + 2]
        return v
    return d


VIEWS = opt("--views", "front,q,side,back").split(",")
PX = int(opt("--px", "260"))
SAMPLES = int(opt("--samples", "24"))
COLS = int(opt("--cols", "0"))
REF = opt("--ref", "")
ZOOM = opt("--zoom", "body")
LABEL = opt("--label", "1")
ANGLE = {"front": 180, "q": 142, "side": 90, "back": 0, "q2": 218, "backq": 35}
cells = json.load(open(args[0]))
garb = pickle.load(open(os.path.join(HERE, "..", "out", "garb.pkl"), "rb"))
kit = None

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
M = {}
FEM = [(-1.0, 0.98, 1.0), (-0.72, 0.86, 0.94), (-0.30, 0.68, 0.84), (0.1, 0.76, 0.88), (0.5, 0.89, 0.95), (1.0, 0.91, 0.97)]


def mesh_of(name, P, T, N=None, C=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(map(float, p)) for p in P], [], [tuple(map(int, t)) for t in T])
    if C is not None:
        a = me.color_attributes.new("paint", "FLOAT_COLOR", "POINT")
        lin = np.where(C <= 0.04045, C / 12.92, ((C + 0.055) / 1.055) ** 2.4)
        a.data.foreach_set("color", np.concatenate([lin, np.ones((len(C), 1))], 1).astype(np.float32).ravel())
    if N is not None:
        me.shade_smooth()
        me.normals_split_custom_set_from_vertices([tuple(map(float, n)) for n in N])
    me.update()
    return me


def norm_box(P):
    lo, hi = P.min(0), P.max(0)
    return (P - (lo + hi) / 2) / np.maximum(hi - lo, 0.004)


def geo(rec):
    global kit
    if rec.get("garb", "").startswith("hair_"):
        role, tint = rec["garb"].split(".")[0], rec.get("tint")
        key = rec["garb"] + str(tint) + (str(rec["c"]) if tint else "")
        P, N, C, own = hairpic.picture(role, tint, rec["c"])
        if own:
            rec["c"] = [1, 1, 1]
        if key not in M:
            M[key] = mesh_of(key, P.reshape(-1, 3), np.arange(P.size // 3).reshape(-1, 3), N.reshape(-1, 3), C.reshape(-1, 3))
        return M[key]
    key = rec.get("garb") or ("kit:" + rec["kit"] if "kit" in rec else "sh:" + rec["sh"])
    if key in M:
        return M[key]
    if "garb" in rec:
        base, *flags = key.split("~")
        name, slot = base.split(".")
        P, N, C, T = garb[name]["slots"][slot]
        if "f" in flags:
            ys = [k[0] for k in FEM]
            P = P.copy()
            P[:, 0] *= np.interp(P[:, 1], ys, [k[1] for k in FEM])
            P[:, 2] *= np.interp(P[:, 1], ys, [k[2] for k in FEM])
        P = norm_box(P)
        if "m" in flags:
            P = P * (-1, 1, 1)
            N = N * (-1, 1, 1)
            T = T[:, ::-1]
        me = mesh_of(key, P, T, N, C / 255.0)
    elif "kit" in rec:
        if kit is None:
            kit = json.load(open(os.path.join(HERE, "..", "out", "kit_mesh.json")))["roles"]
        e = kit[rec["kit"]]
        me = mesh_of(key, np.array(e["v"]).reshape(-1, 3), np.array(e["t"]).reshape(-1, 3), np.array(e["n"]).reshape(-1, 3), np.array(e["c"]).reshape(-1, 3) / 255.0 if "c" in e else None)
    else:
        sh = rec["sh"]
        if sh in ("Sphere", "Ball"):
            bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=14, radius=0.5)
        elif sh == "Head":
            # (the classic head: round about Y, its ends rounded off)
            rows = []
            for k in range(21):
                a = -math.pi / 2 + math.pi * k / 20
                rows.append((0.5 * abs(math.cos(a)) ** 0.45, 0.5 * math.copysign(abs(math.sin(a)) ** 0.45, math.sin(a))))
            P, T = [], []
            for r, y in rows:
                P += [(r * math.cos(2 * math.pi * i / 32), y, r * math.sin(2 * math.pi * i / 32)) for i in range(32)]
            for j in range(20):
                for i in range(32):
                    a, b = j * 32 + i, j * 32 + (i + 1) % 32
                    T += [(a, a + 32, b), (b, a + 32, b + 32)]
            me = mesh_of(key, np.array(P), np.array(T))
            me.shade_smooth()
            M[key] = me
            return me
        elif sh == "Cylinder":
            bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=0.5, depth=1, rotation=(0, math.pi / 2, 0))
            bpy.ops.object.transform_apply(rotation=True)
        else:
            bpy.ops.mesh.primitive_cube_add(size=1)
        ob = bpy.context.object
        me = ob.data
        if sh in ("Sphere", "Ball"):
            me.shade_smooth()
        bpy.data.objects.remove(ob)
    M[key] = me
    return me


MATS = {}


def mat(rec):
    glow = rec["m"] == "Neon"
    painted = "garb" in rec or "kit" in rec
    metal = rec["m"] in ("Metal", "DiamondPlate", "CorrodedMetal", "Foil") or rec.get("r", 0) > 0.05
    k = (tuple(rec["c"]), glow, painted, metal, round(rec["t"], 2))
    if k in MATS:
        return MATS[k]
    m = bpy.data.materials.new("m")
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    lin = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in rec["c"]]
    if painted and (M.get(rec.get("garb") or "kit:" + rec.get("kit", "")) and M[rec.get("garb") or "kit:" + rec["kit"]].color_attributes):
        a = nt.nodes.new("ShaderNodeVertexColor")
        a.layer_name = "paint"
        mx = nt.nodes.new("ShaderNodeVectorMath")
        mx.operation = "MULTIPLY"
        mx.inputs[1].default_value = lin
        nt.links.new(a.outputs["Color"], mx.inputs[0])
        src = mx.outputs[0]
        nt.links.new(src, b.inputs["Base Color"])
    else:
        src = None
        b.inputs["Base Color"].default_value = (*lin, 1)
    b.inputs["Roughness"].default_value = 0.42 if metal else 0.62
    b.inputs["Metallic"].default_value = 0.25 if rec["m"] == "Metal" else 0
    if glow:
        if src:
            nt.links.new(src, b.inputs["Emission Color"])
        else:
            b.inputs["Emission Color"].default_value = (*lin, 1)
        b.inputs["Emission Strength"].default_value = 0.9
    if rec["t"] > 0.02:
        b.inputs["Alpha"].default_value = 1 - rec["t"]
    MATS[k] = m
    return m


from mathutils import Matrix, Vector  # noqa: E402

# Roblox (x, y, z) -> Blender (x, -z, y)
B = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
W, H = {"body": (4.7, 6.3), "wide": (6.4, 8.0)}.get(ZOOM, (2.4, 3.4))  # (wide: room for wings, horns and back pieces)
if len(VIEWS) > 1:
    ncols, nrows = len(VIEWS), len(cells)
else:
    ncols = COLS or min(8, len(cells))
    nrows = math.ceil(len(cells) / ncols)
floor = []
for i, cell in enumerate(cells):
    for j, v in enumerate(VIEWS):
        cx, cy = (j, i) if len(VIEWS) > 1 else (i % ncols, i // ncols)
        ox, oz = cx * W, -cy * H
        # (turned about Y: the front is -Z, toward the camera)
        rot = Matrix.Rotation(math.radians(ANGLE[v]), 4, "Y")
        for rec in cell["parts"]:
            c = rec["cf"]
            if ZOOM == "head" and (c[1] < 3.0 or rec["n"].startswith("Garb_body") or ("garb" in rec and garb[rec["garb"].split(".")[0]]["limb"] != "head")):
                continue
            cf = Matrix(((c[3], c[4], c[5], c[0]), (c[6], c[7], c[8], c[1]), (c[9], c[10], c[11], c[2]), (0, 0, 0, 1)))
            me = geo(rec)
            ob = bpy.data.objects.new("p", me)
            ob.matrix_world = Matrix.Translation((ox, 0, oz)) @ B @ rot @ cf @ Matrix.Diagonal((*rec["s"], 1))
            mt = mat(rec)
            if not me.materials:
                me.materials.append(mt)
            ob.material_slots[0].link = "OBJECT"
            ob.material_slots[0].material = mt
            sc.collection.objects.link(ob)
    # a step under each row, to catch the contact shadow
for r in range(nrows):
    if ZOOM != "head":
        bpy.ops.mesh.primitive_plane_add(size=1, location=((ncols - 1) * W / 2, 0, -r * H - 0.005))
        f = bpy.context.object
        f.scale = (ncols * W * 3, 6, 1)
        f.is_shadow_catcher = True
cam = bpy.data.cameras.new("c")
co = bpy.data.objects.new("c", cam)
sc.collection.objects.link(co)
sc.camera = co
cam.type = "ORTHO"
yc = {"body": 2.95, "wide": 3.4}.get(ZOOM, 4.2)
cam.ortho_scale = max(ncols * W, nrows * H)
tilt = math.radians(4)
mid = Vector(((ncols - 1) * W / 2, 0, -(nrows - 1) * H / 2 + yc))
co.location = mid + Vector((0, -40 * math.cos(tilt), 40 * math.sin(tilt)))
co.rotation_euler = (math.pi / 2 - tilt, 0, 0)
w = bpy.data.worlds.new("w")
sc.world = w
w.use_nodes = True
bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs[0].default_value = (0.78, 0.80, 0.90, 1)
bg.inputs[1].default_value = 0.62


def sun(e, rx, rz, col, ang):
    l = bpy.data.lights.new("s", "SUN")
    l.energy = e
    l.angle = ang
    l.color = col
    o = bpy.data.objects.new("s", l)
    o.rotation_euler = (math.radians(rx), 0, math.radians(rz))
    sc.collection.objects.link(o)


sun(2.3, 48, -34, (1, 0.98, 0.95), 0.25)
sun(0.7, 62, 60, (0.85, 0.9, 1), 0.5)
sc.render.engine = "CYCLES"
sc.cycles.samples = SAMPLES
sc.cycles.use_denoising = True
sc.cycles.max_bounces = 3
sc.render.film_transparent = True
sc.view_settings.view_transform = "Standard"
sc.render.threads_mode = "FIXED"
sc.render.threads = 4
sc.render.resolution_x = ncols * PX
sc.render.resolution_y = int(nrows * PX * H / W)
out = os.path.abspath(args[1])
tmp = out.rsplit(".", 1)[0] + ".raw.png"
sc.render.filepath = tmp
bpy.ops.render.render(write_still=True)

from PIL import Image, ImageDraw  # noqa: E402

im = Image.open(tmp).convert("RGBA")
os.remove(tmp)
bgim = Image.new("RGBA", im.size, (206, 210, 226, 255))
bgim.alpha_composite(im)
im = bgim.convert("RGB")
d = ImageDraw.Draw(im)
if LABEL == "1":
    ph = PX * H / W
    for i, cell in enumerate(cells):
        cx, cy = (0, i) if len(VIEWS) > 1 else (i % ncols, i // ncols)
        d.text((cx * PX + 6, cy * ph + 4), cell["label"], fill=(20, 20, 30))
if REF:
    path, box = REF.split(":")
    r = Image.open(path).convert("RGB").crop(tuple(int(x) for x in box.split(",")))
    r = r.resize((im.width, int(r.height * im.width / r.width)))
    s = Image.new("RGB", (im.width, im.height + r.height))
    s.paste(r, (0, 0))
    s.paste(im, (0, r.height))
    im = s
im.save(out, quality=90)
print("wrote", out, im.size)
