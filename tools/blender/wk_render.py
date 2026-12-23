"""
WEAPON KIT, THE PICTURES (BitLeveling): Cycles on the CPU, headless. Draws Geo groups (wk_core) and
the game's own part layouts, with each face's painted tone, on the RaidKit sheets' lavender grey.
"""

import math
import os

import bpy
import numpy as np
from mathutils import Matrix, Vector

BG = (0.665, 0.685, 0.76)
_mats = {}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()


def lin(c):
    return tuple((x / 255 / 12.92) if x / 255 <= 0.04045 else ((x / 255 + 0.055) / 1.055) ** 2.4 for x in c)


def material(rgb, kind, refl=0.0, painted=True):
    key = (tuple(int(c) for c in rgb), kind, round(refl, 2), painted)
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new("m%d" % len(_mats))
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    col = lin(rgb) + (1,)
    b.inputs["Base Color"].default_value = col
    src = None
    if painted:
        at = nt.nodes.new("ShaderNodeVertexColor")
        at.layer_name = "tone"
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs[0].default_value = 1.0
        ins = [i for i in mix.inputs if i.type == "RGBA"]
        ins[0].default_value = col
        nt.links.new(at.outputs[0], ins[1])
        src = [o for o in mix.outputs if o.type == "RGBA"][0]
        nt.links.new(src, b.inputs["Base Color"])
    rough = {"Metal": 0.38, "Fabric": 0.85, "Leather": 0.75, "Wood": 0.8}.get(kind, 0.5)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = 0.55 if kind == "Metal" else min(0.4, refl * 2)
    if kind == "Neon":
        b.inputs["Emission Color"].default_value = col
        if src:
            nt.links.new(src, b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = 0.9
        b.inputs["Roughness"].default_value = 0.3
    if kind in ("Glass", "ForceField"):
        b.inputs["Alpha"].default_value = 0.4
    _mats[key] = m
    return m


def add_geo(g, rgb, kind, refl, M):
    """M: 4x4 to Blender's space"""
    me = bpy.data.meshes.new("g")
    v = np.array(g.v) @ np.array(M.to_3x3()).T + np.array(M.translation)
    f = g.f
    if M.to_3x3().determinant() < 0:
        f = [q[::-1] for q in f]
    me.from_pydata(v.tolist(), [], f)
    ca = me.color_attributes.new("tone", "BYTE_COLOR", "CORNER")
    data = []
    for q, t in zip(f, g.t):
        c = tuple(t) if isinstance(t, (tuple, list)) else (1.0 if t is None else t,) * 3
        c = lin([255 * x for x in c]) + (1.0,)
        for _ in q:
            data.extend(c)
    ca.data.foreach_set("color", data)
    me.update()
    o = bpy.data.objects.new("g", me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(material(rgb, kind, refl))
    return o


def add_part(size, M, rgb, kind="SmoothPlastic", shape="Block"):
    s = Vector(size) / 2
    if shape == "Ball":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=0.5)
    elif shape == "Cylinder":
        bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.5, depth=1.0)
        bpy.context.object.data.transform(Matrix.Rotation(math.pi / 2, 4, "Y"))
    elif shape == "Head":
        bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=0.5, depth=1.0)
        bpy.context.object.data.transform(Matrix.Rotation(math.pi / 2, 4, "X"))
        b = bpy.context.object.modifiers.new("b", "BEVEL")
        b.width, b.segments, b.limit_method, b.angle_limit = 0.22, 5, "ANGLE", 0.6
    elif shape == "Wedge":
        me = bpy.data.meshes.new("w")
        me.from_pydata([(-.5, -.5, -.5), (.5, -.5, -.5), (.5, -.5, .5), (-.5, -.5, .5), (.5, .5, .5), (-.5, .5, .5)], [], [(0, 1, 2, 3), (3, 2, 4, 5), (0, 5, 4, 1), (0, 3, 5), (1, 4, 2)])
        o = bpy.data.objects.new("w", me)
        bpy.context.scene.collection.objects.link(o)
        bpy.context.view_layer.objects.active = o
    else:
        bpy.ops.mesh.primitive_cube_add(size=1.0)
    o = bpy.context.object if shape != "Wedge" else o
    o.matrix_world = M @ Matrix.Diagonal((size[0], size[1], size[2], 1))
    if shape == "Block" and min(size) > 0.5:
        b = o.modifiers.new("b", "BEVEL")
        b.width, b.segments = 0.03, 2
        o.data.transform(Matrix.Diagonal((size[0], size[1], size[2], 1)))
        o.matrix_world = M
    o.data.materials.append(material(rgb, kind, 0, painted=False))
    return o


def scene(w, h, scale, samples=12, floor=None, sun=2.6):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 3
    sc.render.threads_mode = "FIXED"
    sc.render.threads = 2
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.view_settings.view_transform = "Standard"
    sc.render.film_transparent = False
    wd = bpy.data.worlds.new("w")
    sc.world = wd
    wd.use_nodes = True
    nt = wd.node_tree
    bg = next(n for n in nt.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.80, 0.83, 0.92, 1)
    bg.inputs[1].default_value = 0.62
    out = next(n for n in nt.nodes if n.type == "OUTPUT_WORLD")
    lp = nt.nodes.new("ShaderNodeLightPath")
    mx = nt.nodes.new("ShaderNodeMixShader")
    b2 = nt.nodes.new("ShaderNodeBackground")
    b2.inputs[0].default_value = BG + (1,)
    nt.links.new(lp.outputs["Is Camera Ray"], mx.inputs[0])
    nt.links.new(bg.outputs[0], mx.inputs[1])
    nt.links.new(b2.outputs[0], mx.inputs[2])
    nt.links.new(mx.outputs[0], out.inputs[0])
    for e, r, c in ((sun, (48, 0, -32), (1, 0.98, 0.95)), (0.9, (60, 0, 60), (0.85, 0.9, 1)), (0.7, (-120, 0, 10), (0.9, 0.92, 1))):
        l = bpy.data.lights.new("s", "SUN")
        l.energy, l.angle, l.color = e, 0.3, c
        o = bpy.data.objects.new("s", l)
        o.rotation_euler = [math.radians(a) for a in r]
        sc.collection.objects.link(o)
    cam = bpy.data.cameras.new("c")
    cam.type = "ORTHO"
    cam.ortho_scale = scale
    o = bpy.data.objects.new("c", cam)
    sc.collection.objects.link(o)
    sc.camera = o
    # glow: a soft bloom, as the game's
    return sc, o


def shoot(sc, cam, target, az=0, el=0, path="/tmp/x.png", scale=None, dist=60):
    """from the front (-Y), az degrees round to the right, el up"""
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    cam.location = Vector(target) + d * dist
    cam.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    if scale:
        cam.data.ortho_scale = scale
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return path


# design space (x thin, y to the tip, z the spine) to the sheets' view: the tip to the left, the edge down
SHEET = Matrix(((0, -1, 0, 0), (1, 0, 0, 0), (0, 0, 1, 0), (0, 0, 0, 1)))
UPRIGHT = Matrix(((0, 0, -1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # the tip up, the edge right... seen from -X
ROBLOX = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # the game's space: Y up, a rig faces the camera


def cf(c):
    return Matrix(((c[3], c[4], c[5], c[0]), (c[6], c[7], c[8], c[1]), (c[9], c[10], c[11], c[2]), (0, 0, 0, 1)))


def sheet(tiles, cols, w, h, out, title=None):
    """tiles: [(path or Image, label)]"""
    from PIL import Image, ImageDraw, ImageFont

    f = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
    font = ImageFont.truetype(f, 15) if os.path.exists(f) else ImageFont.load_default()
    rows = math.ceil(len(tiles) / cols)
    im = Image.new("RGB", (cols * w, rows * h + (30 if title else 0)), (214, 217, 230))
    d = ImageDraw.Draw(im)
    top = 30 if title else 0
    if title:
        d.text((8, 7), title, fill=(20, 20, 30), font=font)
    for i, (p, lab) in enumerate(tiles):
        t = Image.open(p).convert("RGB") if isinstance(p, str) else p
        t.thumbnail((w, h), Image.LANCZOS)
        x, y = (i % cols) * w, top + (i // cols) * h
        im.paste(t, (x + (w - t.width) // 2, y + (h - t.height) // 2))
        if lab:
            d.text((x + 6, y + 4), lab, fill=(20, 20, 40), font=font)
    im.save(out)
    return out
