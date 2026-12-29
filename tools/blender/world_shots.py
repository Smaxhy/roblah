"""
PICTURES OF THE PLACES UNDER THE GAME'S OWN LIGHT (Blender, Cycles on the CPU, headless).

    lune run tools/blender/world_shots.luau -- <in.json> city|dungeons|<theme,...>
    <venv>/bin/python tools/blender/world_shots.py <in.json> <folder> [shot,...|all] [mood,...|all] [place,...|all]

One fast scene per place (its parts merged by kind of material, its colours on the vertices), then
a picture per camera and mood. A mood is what Hunter/WorldMoods hands the game's Lighting service:
Ambient, OutdoorAmbient, Brightness, the clock, the Atmosphere, the exposure and the colour
correction. The world kit's meshes are laid near the camera (what client/KitDresser does).

What this is for: brightness, palette, contrast, silhouettes, what stands where. It is NOT
Roblox's renderer: the lamps' falloff, the Atmosphere, the tone curve and the materials are close
readings of it, bloom and particles are left out. shots.csv beside the pictures has how bright the
bottom half of each comes out (the ground you walk on): median, darkest tenth, share under 9%.
    SHOT_W (640), SHOT_SAMPLES (10), SHOT_KIT (0: parts only; else studs round the camera, 200)
"""

import gzip
import json
import math
import os
import sys
import time

import bpy
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
sys.path.insert(0, HERE)
W = int(os.environ.get("SHOT_W", "640"))
SAMPLES = int(os.environ.get("SHOT_SAMPLES", "10"))
KIT = float(os.environ.get("SHOT_KIT", "200"))

# the light the build before Hunter/WorldMoods had (CityHud.applySky, DungeonMood.hold), for a "before"
OLD = os.environ.get("SHOT_OLD") == "1"


def lerp(a, b, k):
    return [a[i] + (b[i] - a[i]) * k for i in range(3)]


def c255(*c):
    return [x / 255 for x in c]


def old_city(hour, weather):
    sun = max(0, math.sin((hour - 6) * math.pi / 12))
    warm = max(0, 1 - min(abs(hour - 17.5), abs(hour - 6.5)) / 2)
    dens = {"clear": 0.28, "rain": 0.42, "fog": 0.6}[weather]
    return {
        "clock": hour, "brightness": 1.48 + sun * 1.06, "exposure": 0,
        "ambient": lerp(lerp(c255(55, 63, 96), c255(97, 108, 129), sun), c255(130, 94, 106), warm * .45),
        "outdoor": lerp(c255(86, 106, 152), c255(165, 180, 201), sun),
        "air": {"density": dens, "haze": .63 + .74 * warm, "color": lerp(c255(180, 209, 244), c255(255, 182, 127), warm)},
        "grade": {"tint": lerp(lerp(c255(218, 232, 255), c255(255, 251, 242), min(1, sun * 3)), c255(255, 225, 193), warm * .68), "brightness": .042 * (1 - sun), "contrast": .045, "saturation": .075},
    }


def old_dungeon(accent):
    a = accent or c255(120, 150, 255)
    black = [0, 0, 0]
    return {
        "clock": 14, "brightness": 0, "exposure": -.04, "ambient": lerp(lerp(a, black, .88), c255(37, 40, 58), .5), "outdoor": c255(14, 14, 22), "lamp": .64,
        "lampRange": 48, "inside": True,
        "air": {"density": .26, "haze": 2.2, "color": lerp(a, black, .6)},
        "grade": {"tint": lerp([1, 1, 1], a, .12), "brightness": 0, "contrast": .14, "saturation": .1},
    }


def lin(c):
    c = np.asarray(c, dtype=float)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


# ── shapes: unit meshes as triangles (Roblox axes) ────────────────────────────────────
def box_mesh():
    v = np.array([[x, y, z] for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)])
    q = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    return v, np.array([t for a, b, c, d in q for t in ((a, b, c), (a, c, d))])


def wedge_mesh():
    v = np.array([[-.5, -.5, -.5], [.5, -.5, -.5], [-.5, -.5, .5], [.5, -.5, .5], [-.5, .5, .5], [.5, .5, .5]])
    t = [(0, 1, 3), (0, 3, 2), (2, 3, 5), (2, 5, 4), (0, 4, 5), (0, 5, 1), (0, 2, 4), (1, 5, 3)]
    return v, np.array(t)


def corner_mesh():
    v = np.array([[-.5, -.5, -.5], [.5, -.5, -.5], [-.5, -.5, .5], [.5, -.5, .5], [.5, .5, -.5]])
    return v, np.array([(0, 1, 3), (0, 3, 2), (0, 2, 4), (2, 3, 4), (3, 1, 4), (1, 0, 4)])


def cyl_mesh(n=16):
    a = np.arange(n) * 2 * math.pi / n
    ring = np.stack([np.zeros(n), np.cos(a) * .5, np.sin(a) * .5], 1)
    v = np.concatenate([ring + [-.5, 0, 0], ring + [.5, 0, 0], [[-.5, 0, 0], [.5, 0, 0]]])
    t = []
    for i in range(n):
        j = (i + 1) % n
        t += [(i, j, n + j), (i, n + j, n + i), (2 * n, j, i), (2 * n + 1, n + i, n + j)]
    return v, np.array(t)


def ball_mesh(n=12, m=8):
    v, t = [], []
    for i in range(m + 1):
        for j in range(n):
            p, a = math.pi * i / m, 2 * math.pi * j / n
            v.append([math.sin(p) * math.cos(a) * .5, math.cos(p) * .5, math.sin(p) * math.sin(a) * .5])
    for i in range(m):
        for j in range(n):
            a, b = i * n + j, i * n + (j + 1) % n
            t += [(a, b, b + n), (a, b + n, a + n)]
    return np.array(v), np.array(t)


WILD = {"Foam", "WardStone", "Bloom", "Fruit", "RimTooth", "RimSnow", "Thatch", "ThatchTop", "RoofRope", "Pine", "Crown", "Bush", "Trunk", "Basalt", "Turf", "Boulder", "SeaStack", "ReefRock", "ArchFoot", "ArchTop", "FarRock"}  # Hunter/LandSkin.WILD
SKIN_HIGH = float(os.environ.get("SKIN_HIGH", "150"))
SKIN_NEAR = float(os.environ.get("SKIN_NEAR", "420"))
SHAPES = {"Block": box_mesh(), "Wedge": wedge_mesh(), "CornerWedge": corner_mesh(), "Cylinder": cyl_mesh(), "Ball": ball_mesh()}
KINDS = {"Neon": "neon", "Glass": "glass", "ForceField": "glass", "Metal": "metal", "DiamondPlate": "metal", "Foil": "metal", "CorrodedMetal": "rough", "SmoothPlastic": "smooth", "Plastic": "smooth", "Marble": "smooth", "Ice": "smooth", "Glacier": "smooth"}
WATER = {"Water", "Pond", "Bay", "Sea", "Ocean", "Lagoon"}


class Bucket:
    def __init__(self):
        self.v, self.t, self.c, self.n = [], [], [], 0

    def add(self, v, t, color, alpha):
        self.v.append(v)
        self.t.append(t + self.n)
        self.c.append(np.tile(np.array([*lin(np.array(color) / 255), alpha]), (len(v), 1)))
        self.n += len(v)


def matrix(cf):
    return np.array(cf[3:]).reshape(3, 3), np.array(cf[:3])


def to_blender(v):
    return np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1)


# a Beam as Roblox draws it: a flat card turned to the camera, wide at its foot, fading to nothing
def beam_card(sg, eye, i):
    a, z, e = (np.array(sg["from"], float), np.array(sg["to"], float), np.array(eye, float))
    side = np.cross(z - a, (a + z) / 2 - e)
    side /= max(1e-6, np.linalg.norm(side))
    n = 8
    vs, fs, al = [], [], []
    for k in range(n + 1):
        t = k / n
        p, w = a + (z - a) * t, sg["w0"] + (sg["w1"] - sg["w0"]) * t
        vs += [p - side * w / 2, p + side * w / 2]
        c0 = sg["clear"]
        c = c0 + (1 - c0) * .45 * t / .55 if t < .55 else c0 + (1 - c0) * (.45 + .55 * (t - .55) / .45)
        al += [1 - c] * 2
        if k < n:
            fs.append((2 * k, 2 * k + 1, 2 * k + 3, 2 * k + 2))
    me = bpy.data.meshes.new(f"beam{i}")
    me.from_pydata([tuple(v) for v in to_blender(np.array(vs))], [], fs)
    at = me.attributes.new("a", "FLOAT", "POINT")
    at.data.foreach_set("value", al)
    m = bpy.data.materials.new(f"beam{i}")
    m.use_nodes = True
    N, K = m.node_tree.nodes, m.node_tree.links
    N.clear()
    out, add, em, tr, mu, aa = (N.new("ShaderNode" + x) for x in ("OutputMaterial", "AddShader", "Emission", "BsdfTransparent", "Math", "Attribute"))
    aa.attribute_name = "a"
    mu.operation = "MULTIPLY"
    mu.inputs[1].default_value = .8
    em.inputs[0].default_value = (*lin(sg["color"]), 1)
    K.new(aa.outputs["Fac"], mu.inputs[0])
    K.new(mu.outputs[0], em.inputs[1])
    K.new(em.outputs[0], add.inputs[0])
    K.new(tr.outputs[0], add.inputs[1])
    K.new(add.outputs[0], out.inputs[0])
    me.materials.append(m)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new(f"beam{i}", me))


# ── the world kit, as KitDresser lays it (world_preview.py's rules, on arrays) ──────────
class Kit:
    def __init__(self):
        d = json.load(gzip.open(os.path.join(OUT, "world_mesh.json.gz")))
        self.meshes = {}
        for k, m in d["meshes"].items():
            self.meshes[k] = (np.array(m["v"]).reshape(-1, 3) / 10000, np.array(m["t"]).reshape(-1, 3))
        self.roles = d["roles"]
        import world_preview as P
        self.P = P

    def lay(self, parts, at, reach, put):
        P = self.P
        hidden, boxes, pieces, hosts = set(), {}, [], {}
        near = []
        for i, p in enumerate(parts):
            c = np.array(p[2][:3])
            if np.linalg.norm(c - at) < reach + max(p[1]) * .5:
                near.append((i, p))
                if p[11]:
                    hosts[p[7]] = p
        for i, p in near:
            role = p[8]
            if not role:
                continue
            q = {"turn": p[9] or None, "size": p[1], "cf": p[2]}
            turn, size = P.frame_of(q)
            e = P.resolve(self.roles, role, q, size)
            if not e or "p" not in e:
                continue
            R, pos = matrix(p[2])
            c, s = math.cos(turn), math.sin(turn)
            F = R @ np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
            for piece in e["p"]:
                pieces.append((p, piece, F, pos, size))
            if not e.get("keep"):
                hidden.add(i)
            if e.get("covers"):
                lo = np.min([np.array(pc[2]) - np.array(pc[3]) / 2 for pc in e["p"]], 0) * size
                hi = np.max([np.array(pc[2]) + np.array(pc[3]) / 2 for pc in e["p"]], 0) * size
                boxes.setdefault(p[7], []).append((F, pos + F @ ((lo + hi) / 2), (hi - lo) / 2 + .35))
        for i, p in near:
            if p[10] and i not in hidden:
                for F, mid, half in boxes.get(p[7], []):
                    if np.all(np.abs(F.T @ (np.array(p[2][:3]) - mid)) <= half):
                        hidden.add(i)
                        break
        for p, (mesh, look, c, s), F, pos, size in pieces:
            if mesh not in self.meshes:
                continue
            q = {"color": p[3], "material": p[4], "transparency": p[6]}
            h = hosts.get(p[7])
            rgb, mat, t = P.look_of(look, q, h and {"color": h[3], "material": h[4]})
            if t >= .97:
                continue
            v, tr = self.meshes[mesh]
            v = v * (np.maximum(np.array(s) * size, .01)) + np.array(c) * size
            put("", mat, v @ F.T + pos, tr, rgb, t)
        return hidden


# ── materials: one per kind; the mood drives the nodes they share ────────────────────────
class Look:
    def __init__(self):
        g = bpy.data.node_groups.new("Mood", "ShaderNodeTree")
        g.interface.new_socket("Shader", in_out="INPUT", socket_type="NodeSocketShader")
        g.interface.new_socket("Base", in_out="INPUT", socket_type="NodeSocketColor")
        g.interface.new_socket("Lit", in_out="INPUT", socket_type="NodeSocketFloat")
        g.interface.new_socket("Shader", in_out="OUTPUT", socket_type="NodeSocketShader")
        N, L = g.nodes, g.links
        gi, go = N.new("NodeGroupInput"), N.new("NodeGroupOutput")
        self.amb = N.new("ShaderNodeRGB")
        mul = N.new("ShaderNodeMix")
        mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"
        mul.inputs[0].default_value = 1
        L.new(gi.outputs[1], mul.inputs[6])
        L.new(self.amb.outputs[0], mul.inputs[7])
        em = N.new("ShaderNodeEmission")
        L.new(mul.outputs[2], em.inputs[0])
        L.new(gi.outputs[2], em.inputs[1])
        add = N.new("ShaderNodeAddShader")
        L.new(gi.outputs[0], add.inputs[0])
        L.new(em.outputs[0], add.inputs[1])
        # the air: how much of it is between here and the eye
        cam = N.new("ShaderNodeCameraData")
        self.k = N.new("ShaderNodeValue")
        m1 = N.new("ShaderNodeMath")
        m1.operation = "MULTIPLY"
        L.new(cam.outputs["View Distance"], m1.inputs[0])
        L.new(self.k.outputs[0], m1.inputs[1])
        ex = N.new("ShaderNodeMath")
        ex.operation = "EXPONENT"
        L.new(m1.outputs[0], ex.inputs[0])
        self.air = N.new("ShaderNodeEmission")
        mix = N.new("ShaderNodeMixShader")
        L.new(ex.outputs[0], mix.inputs[0])
        L.new(self.air.outputs[0], mix.inputs[1])
        L.new(add.outputs[0], mix.inputs[2])
        lp = N.new("ShaderNodeLightPath")
        only = N.new("ShaderNodeMixShader")
        L.new(lp.outputs["Is Camera Ray"], only.inputs[0])
        L.new(add.outputs[0], only.inputs[1])
        L.new(mix.outputs[0], only.inputs[2])
        L.new(only.outputs[0], go.inputs[0])
        self.group = g
        self.mats = {}

    def mat(self, kind):
        if kind in self.mats:
            return self.mats[kind]
        m = bpy.data.materials.new(kind)
        m.use_nodes = True
        nt = m.node_tree
        N, L = nt.nodes, nt.links
        N.clear()
        out = N.new("ShaderNodeOutputMaterial")
        at = N.new("ShaderNodeVertexColor")
        at.layer_name = "Col"
        base = at.outputs[0]
        if kind in ("matte", "rough", "grass", "brick"):
            # (Roblox's materials are never one flat tone)
            geo = N.new("ShaderNodeNewGeometry")
            no = N.new("ShaderNodeTexNoise")
            no.inputs["Scale"].default_value = .55 if kind != "grass" else 1.2
            no.inputs["Detail"].default_value = 3
            L.new(geo.outputs["Position"], no.inputs["Vector"])
            mr = N.new("ShaderNodeMapRange")
            mr.inputs[1].default_value, mr.inputs[2].default_value = .3, .7
            mr.inputs[3].default_value, mr.inputs[4].default_value = .74, 1.16
            L.new(no.outputs[0], mr.inputs[0])
            mm = N.new("ShaderNodeVectorMath")
            mm.operation = "SCALE"
            L.new(base, mm.inputs[0])
            L.new(mr.outputs[0], mm.inputs[3])
            base = mm.outputs[0]
        if kind == "lava":
            # (Roblox's CrackedLava: dark rock, and light in the cracks of it)
            geo = N.new("ShaderNodeNewGeometry")
            vo = N.new("ShaderNodeTexVoronoi")
            vo.feature = "DISTANCE_TO_EDGE"
            vo.inputs["Scale"].default_value = .3
            L.new(geo.outputs["Position"], vo.inputs["Vector"])
            mr = N.new("ShaderNodeMapRange")
            mr.inputs[1].default_value, mr.inputs[2].default_value = .02, .3
            mr.inputs[3].default_value, mr.inputs[4].default_value = 1.5, .3
            L.new(vo.outputs["Distance"], mr.inputs[0])
            sh = N.new("ShaderNodeEmission")
            L.new(base, sh.inputs[0])
            L.new(mr.outputs[0], sh.inputs[1])
        elif kind == "neon":
            sh = N.new("ShaderNodeEmission")
            L.new(base, sh.inputs[0])
            sh.inputs[1].default_value = 1.35
        else:
            sh = N.new("ShaderNodeBsdfPrincipled")
            L.new(base, sh.inputs["Base Color"])
            sh.inputs["Roughness"].default_value = {"metal": .42, "smooth": .5, "glass": .12, "water": .08}.get(kind, .95)
            sh.inputs["Metallic"].default_value = {"metal": .35}.get(kind, 0)
            sh.inputs["Specular IOR Level"].default_value = {"glass": .5, "water": .5, "metal": .4, "smooth": .3}.get(kind, .1)
        g = N.new("ShaderNodeGroup")
        g.node_tree = self.group
        L.new(sh.outputs[0], g.inputs[0])
        L.new(base, g.inputs[1])
        g.inputs[2].default_value = 0 if kind in ("neon", "lava") else 1
        tr = N.new("ShaderNodeBsdfTransparent")
        mix = N.new("ShaderNodeMixShader")
        L.new(at.outputs[1], mix.inputs[0])
        L.new(tr.outputs[0], mix.inputs[1])
        L.new(g.outputs[0], mix.inputs[2])
        L.new(mix.outputs[0], out.inputs[0])
        self.mats[kind] = m
        return m


def kind_of(name, material):
    if name in WATER:
        return "water"
    if material in ("Grass", "LeafyGrass"):
        return "grass"
    if material == "Brick":
        return "brick"
    if material == "CrackedLava":
        return "lava"
    return KINDS.get(material, "matte")


def make_object(name, b, mat):
    if not b.v:
        return None
    v = to_blender(np.concatenate(b.v)).astype(np.float32)
    t = np.concatenate(b.t).astype(np.int32)
    c = np.concatenate(b.c).astype(np.float32)
    me = bpy.data.meshes.new(name)
    me.vertices.add(len(v))
    me.vertices.foreach_set("co", v.ravel())
    me.loops.add(len(t) * 3)
    me.loops.foreach_set("vertex_index", t.ravel())
    me.polygons.add(len(t))
    me.polygons.foreach_set("loop_start", np.arange(0, len(t) * 3, 3, dtype=np.int32))
    me.polygons.foreach_set("use_smooth", np.zeros(len(t), dtype=bool))  # (blocks have flat faces: big sheets of water showed false seams)
    me.update(calc_edges=True)
    a = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    a.data.foreach_set("color", c.ravel())
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def crest_image(im, pieces):
    """a guild's crest (Hunter/GuildLogo): its coloured pieces, square in the middle of the sign"""
    q = 3
    w, h = im.size[0] * q, im.size[1] * q
    big, side = im.resize((w, h)).convert("RGBA"), min(w, h)
    for p in sorted(pieces, key=lambda p: p["z"]):
        x, y, pw, ph, turn = p["at"]
        a, b = max(1, pw * side), max(1, ph * side)
        one = Image.new("RGBA", (int(a), int(b)), (0, 0, 0, 0))
        fill = tuple(int(255 * v) for v in p["c"]) + (255,)
        ImageDraw.Draw(one).rounded_rectangle((0, 0, one.size[0] - 1, one.size[1] - 1), min(a, b) * min(.5, p["round"]), fill=fill)
        one = one.rotate(-turn, expand=True, resample=Image.BICUBIC)
        big.alpha_composite(one, (max(0, int(w / 2 + (x - .5) * side - one.size[0] / 2)), max(0, int(h / 2 + (y - .5) * side - one.size[1] / 2))))
    return big.convert("RGB").resize(im.size, Image.LANCZOS)


def sign_object(s, look, i):
    cw, ch = [max(8, int(x)) for x in s["canvas"]]
    k = min(1, 420 / cw)
    im = Image.new("RGB", (int(cw * k), max(4, int(ch * k))), tuple(int(255 * x) for x in s["bg"]))
    d = ImageDraw.Draw(im)
    size = int(im.size[1] * .74)
    f = ImageFont.truetype(FONT, max(6, size))
    while size > 6 and d.textlength(s["text"].split("\n")[0], font=f) > im.size[0] * .87:
        size -= 2
        f = ImageFont.truetype(FONT, size)
    if s.get("pieces"):
        im = crest_image(im, s["pieces"])
    else:
        d.text((im.size[0] / 2, im.size[1] / 2), s["text"], font=f, fill=tuple(int(255 * x) for x in s["color"]), anchor="mm")
    img = bpy.data.images.new(f"sign{i}", im.size[0], im.size[1])
    a = np.asarray(im.transpose(Image.FLIP_TOP_BOTTOM)).astype(np.float32) / 255
    img.pixels.foreach_set(np.concatenate([a, np.ones((*a.shape[:2], 1), np.float32)], 2).ravel())
    sx, sy, sz = s["size"]
    R, pos = matrix(s["cf"])
    # (each face: its outward axis, and which way the text runs seen from in front)
    F = {"Front": ([0, 0, -1], [-1, 0, 0], sz, sx), "Back": ([0, 0, 1], [1, 0, 0], sz, sx), "Right": ([1, 0, 0], [0, 0, -1], sx, sz), "Left": ([-1, 0, 0], [0, 0, 1], sx, sz)}.get(s["face"])
    if not F:
        return None
    n, r, th, w = np.array(F[0]), np.array(F[1]), F[2], F[3]
    c = n * (th / 2 + .06)
    up = np.array([0, 1, 0])
    v = np.array([c - r * w / 2 - up * sy / 2, c + r * w / 2 - up * sy / 2, c + r * w / 2 + up * sy / 2, c - r * w / 2 + up * sy / 2]) @ R.T + pos
    me = bpy.data.meshes.new(f"sign{i}")
    me.from_pydata([tuple(p) for p in to_blender(v)], [], [(0, 1, 2, 3)])
    uv = me.uv_layers.new()
    for j, p in enumerate([(0, 0), (1, 0), (1, 1), (0, 1)]):
        uv.data[j].uv = p
    m = bpy.data.materials.new(f"sign{i}")
    m.use_nodes = True
    N, L = m.node_tree.nodes, m.node_tree.links
    N.clear()
    tx = N.new("ShaderNodeTexImage")
    tx.image = img
    em = N.new("ShaderNodeEmission")
    em.inputs[1].default_value = .62
    df = N.new("ShaderNodeBsdfDiffuse")
    L.new(tx.outputs[0], em.inputs[0])
    L.new(tx.outputs[0], df.inputs[0])
    mx = N.new("ShaderNodeMixShader")
    mx.inputs[0].default_value = .3
    L.new(em.outputs[0], mx.inputs[1])
    L.new(df.outputs[0], mx.inputs[2])
    L.new(mx.outputs[0], N.new("ShaderNodeOutputMaterial").inputs[0])
    me.materials.append(m)
    ob = bpy.data.objects.new(f"sign{i}", me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def sun_dir(clock):
    # (Roblox: sunrise at 6 in the east, noon overhead, a little to the south)
    a = (clock - 6) / 12 * math.pi
    night = clock < 6 or clock > 18
    if night:
        a = ((clock + 6) % 24) / 12 * math.pi
    d = np.array([math.cos(a), max(.16, math.sin(a)), .38])
    return d / np.linalg.norm(d), night


def set_world(sc, mood):
    wd = bpy.data.worlds.new("w")
    wd.use_nodes = True
    N, L = wd.node_tree.nodes, wd.node_tree.links
    N.clear()
    amb, od = lin(mood["ambient"]), lin(mood["outdoor"])
    light = N.new("ShaderNodeBackground")
    light.inputs[0].default_value = (*np.maximum(0, od - amb), 1)
    inside = mood.get("inside")
    if inside:
        light.inputs[1].default_value = 0
    hour = mood["clock"]
    # (Roblox's sky holds its light till well after the sun is low)
    day = min(1, max(0, min(hour - 5.2, 19.2 - hour) / 1.7))
    zen = lerp(c255(22, 28, 62), c255(86, 142, 214), day)
    hor = np.array(mood["air"]["color"]) * (.34 + .66 * day)
    geo, sep, ramp = N.new("ShaderNodeNewGeometry"), N.new("ShaderNodeSeparateXYZ"), N.new("ShaderNodeValToRGB")
    L.new(geo.outputs["Incoming"], sep.inputs[0])
    mp = N.new("ShaderNodeMath")
    mp.operation = "MULTIPLY"
    mp.inputs[1].default_value = -1
    L.new(sep.outputs[2], mp.inputs[0])
    L.new(mp.outputs[0], ramp.inputs[0])
    ramp.color_ramp.elements[0].color = (*lin(hor), 1)
    ramp.color_ramp.elements[1].position = .55
    ramp.color_ramp.elements[1].color = (*lin(zen), 1)
    sky = N.new("ShaderNodeBackground")
    L.new(ramp.outputs[0], sky.inputs[0])
    lp, mix = N.new("ShaderNodeLightPath"), N.new("ShaderNodeMixShader")
    L.new(lp.outputs["Is Camera Ray"], mix.inputs[0])
    L.new(light.outputs[0], mix.inputs[1])
    L.new(sky.outputs[0], mix.inputs[2])
    L.new(mix.outputs[0], N.new("ShaderNodeOutputWorld").inputs[0])
    sc.world = wd
    return hor


def grade(path, mood):
    im = np.asarray(Image.open(path).convert("RGB")).astype(float) / 255
    g = mood.get("grade") or {}
    im = im + g.get("brightness", 0)
    im = (im - .5) * (1 + g.get("contrast", 0)) + .5
    y = (im * [.299, .587, .114]).sum(2, keepdims=True)
    im = y + (im - y) * (1 + g.get("saturation", 0))
    im = np.clip(im * np.array(g.get("tint", [1, 1, 1])), 0, 1)
    Image.fromarray((im * 255 + .5).astype(np.uint8)).save(path)
    h = im.shape[0]
    low = (im[h // 2:] * [.2126, .7152, .0722]).sum(2).ravel()
    return float(np.median(low)), float(np.percentile(low, 10)), float((low < .09).mean())


def main():
    src, out = sys.argv[1], sys.argv[2]
    want = [None if len(sys.argv) <= i or sys.argv[i] == "all" else sys.argv[i].split(",") for i in (3, 4, 5)]
    os.makedirs(out, exist_ok=True)
    data = json.load(open(src))
    kit = Kit() if KIT > 0 else None
    rows = []
    for place in data["places"]:
        if want[2] and place["id"] not in want[2]:
            continue
        # SHOT_EXTRA=<file>: more cameras for this place, [{ id, place, from, to, fov }]
        extra = [e for e in json.load(open(os.environ["SHOT_EXTRA"])) if e["place"] == place["id"]] if os.environ.get("SHOT_EXTRA") else []
        shots = [s for s in place["shots"] + extra if not want[0] or s["id"] in want[0]]
        if place["kind"] == "city":
            moods = place["moods"]
            if OLD or not moods:
                moods = {"day": old_city(13, "clear"), "evening": old_city(17.6, "clear"), "night": old_city(22.5, "clear"), "rain": old_city(14, "rain"), "fog": old_city(9, "fog")}
            names = want[1] or ["day", "evening", "night"]
        else:
            moods = place["moods"]
            if OLD or not moods:
                moods = {"inside": old_dungeon(place.get("tint"))}
            names = ["inside"]
        parts = place["parts"]
        for s in shots:
            t0 = time.time()
            bpy.ops.wm.read_factory_settings(use_empty=True)
            sc = bpy.context.scene
            look = Look()
            at = np.array(s["from"], dtype=float)
            far = s.get("far")
            buckets = {}

            def put(name, material, v, t, color, clear):
                k = kind_of(name, material)
                buckets.setdefault(k, Bucket()).add(v, t, color, 1 - clear * (.8 if k == "glass" else 1))

            hidden = kit.lay(parts, at, KIT, put) if kit and not far else set()
            # (an island's ground has a skin over its blocks: client/IslandSkin, the near tiles in full)
            skins = place.get("skins") or []
            for sk in skins:
                near = max(abs(sk["at"][0] - at[0]), abs(sk["at"][1] - at[2])) < sk["half"] + (SKIN_HIGH if sk.get("high") else SKIN_NEAR)
                for m in sk["fine" if near else "far"]:
                    b = buckets.setdefault(kind_of("", m["mat"]), Bucket())
                    v = np.array(m["pos"], dtype=float).reshape(-1, 3)
                    b.v.append(v)
                    b.t.append(np.array(m["tri"], dtype=int).reshape(-1, 3) - 1 + b.n)
                    b.c.append(np.concatenate([lin(np.array(m["col"], dtype=float).reshape(-1, 3) / 255), np.ones((len(v), 1))], axis=1))
                    b.n += len(v)
            if skins:
                hidden = set(hidden) | {i for i, p in enumerate(parts) if p[0] in ("Crag", "CragTurf", "CragCap") or (p[0] in WILD and not p[8])}
                hidden |= {i for i, p in enumerate(parts) if p[0] in WILD and max(abs(p[2][0] - at[0]), abs(p[2][2] - at[2])) > SKIN_NEAR + 230}
            # (streamed out: what the client doesn't have at all; the great landmarks stay)
            reach = 1e9 if far or place["kind"] != "city" else 900
            for i, p in enumerate(parts):
                if i in hidden:
                    continue
                c = np.array(p[2][:3])
                d = np.linalg.norm(c - at) - max(p[1]) * .5
                if d > (1e9 if max(p[1]) > 55 else reach) or (d > 420 and max(p[1]) < 3 and not far):
                    continue
                R, pos = matrix(p[2])
                sv, st = SHAPES.get(p[5]) or SHAPES["Block"]
                if p[5] == "Ball":
                    size = np.full(3, min(p[1]))
                elif p[5] == "Cylinder":
                    size = np.array([p[1][0], min(p[1][1:]), min(p[1][1:])])
                else:
                    size = np.array(p[1])
                put(p[0], p[4], (sv * size) @ R.T + pos, st, p[3], p[6])
            for k, b in buckets.items():
                make_object(k, b, look.mat(k))
            for i, sg in enumerate(place["signs"]):
                if sg.get("beam"):
                    beam_card(sg, s["from"], i)
                    continue
                if np.linalg.norm(np.array(sg["cf"][:3]) - at) < 230 and sg["text"].strip():
                    sign_object(sg, look, i)
            lights = [l for l in place["lights"] if np.linalg.norm(np.array(l["at"]) - at) < (430 if not far else 0)]
            lights.sort(key=lambda l: np.linalg.norm(np.array(l["at"]) - at))
            lamps = []
            for i, l in enumerate(lights[:90]):
                data_ = bpy.data.lights.new(f"l{i}", "SPOT" if l["spot"] else "POINT")
                if l["spot"]:
                    data_.spot_size = math.radians(min(170, l["angle"]))
                    data_.spot_blend = .6
                data_.color = tuple(lin(l["color"]))
                data_.shadow_soft_size = 1.4
                data_.use_shadow = False
                data_.specular_factor = .3
                ob = bpy.data.objects.new(f"l{i}", data_)
                ob.location = to_blender(np.array([l["at"]]))[0]
                if l["spot"] and l.get("dir"):
                    ob.rotation_euler = Vector(to_blender(np.array([l["dir"]]))[0]).to_track_quat("-Z", "Y").to_euler()
                sc.collection.objects.link(ob)
                lamps.append((data_, l))
            sun = bpy.data.lights.new("sun", "SUN")
            so = bpy.data.objects.new("sun", sun)
            sc.collection.objects.link(so)
            cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
            cam.data.sensor_fit = "VERTICAL"
            cam.data.angle_y = math.radians(s["fov"])
            cam.data.clip_start, cam.data.clip_end = .3, 12000
            a, b = Vector(to_blender(np.array([s["from"]]))[0]), Vector(to_blender(np.array([s["to"]]))[0])
            cam.location = a
            cam.rotation_euler = (b - a).to_track_quat("-Z", "Y").to_euler()
            sc.collection.objects.link(cam)
            sc.camera = cam
            sc.render.engine = "CYCLES"
            sc.cycles.device = "CPU"
            sc.cycles.samples = SAMPLES
            sc.cycles.max_bounces = 3
            sc.cycles.diffuse_bounces = 1
            sc.cycles.transparent_max_bounces = 12
            sc.cycles.use_denoising = True
            sc.render.threads_mode, sc.render.threads = "FIXED", 2
            sc.render.use_persistent_data = True
            sc.view_settings.view_transform = "Standard"
            sc.render.resolution_x, sc.render.resolution_y = W, W * 9 // 16
            for name in names:
                key = (s.get("mood") + "_" + name) if s.get("mood") else name
                mood = moods.get(key) or moods.get(name)
                if not mood:
                    continue
                horizon = set_world(sc, mood)
                look.amb.outputs[0].default_value = (*lin(mood["ambient"]), 1)
                look.k.outputs[0].default_value = -.0078 * mood["air"]["density"] ** 2 * (1 + .12 * mood["air"].get("haze", 0)) * (.3 if far else 1)
                look.air.inputs[0].default_value = (*lin(horizon), 1)
                d, night = sun_dir(mood["clock"])
                sun.energy = 0 if mood.get("inside") else math.pi * (.1 if night else .4) * mood["brightness"]
                sun.angle = math.radians(1)
                warm = max(0, 1 - abs(mood["clock"] - 17.6) / 2) if not night else 0
                sun.color = (.72, .82, 1) if night else (1, .96 - .22 * warm, .9 - .45 * warm)
                so.rotation_euler = Vector(to_blender(np.array([d]))[0]).to_track_quat("Z", "Y").to_euler()
                lit = mood.get("lampsOn", True if mood.get("inside") else night or mood["clock"] > 17.4)
                for data_, l in lamps:
                    k = mood.get("lamp", 1)
                    rg = min(l["range"], mood.get("lampRange", 60))
                    if l.get("key"):
                        data_.energy = 1.7 * l["brightness"] * l["range"] ** 2
                        continue
                    data_.energy = 1.7 * min(l["brightness"] * k, mood.get("lampMost", 100)) * rg ** 2 if (lit or place["kind"] == "dungeon") else 0
                sc.view_settings.exposure = mood.get("exposure", 0)
                path = os.path.join(out, f"{place['id']}_{s['id']}_{name}.png" if place["kind"] == "city" else f"{place['id']}_{s['id']}.png")
                sc.render.filepath = path
                bpy.ops.render.render(write_still=True)
                med, dark, share = grade(path, mood)
                rows.append((os.path.basename(path), med, dark, share))
                print(f"SHOT {os.path.basename(path)} median {med:.3f} dark10 {dark:.3f} under.09 {share:.2f} ({time.time() - t0:.0f}s)", flush=True)
                t0 = time.time()
    with open(os.path.join(out, "shots.csv"), "a") as f:
        for r in rows:
            f.write("%s,%.3f,%.3f,%.3f\n" % r)


if __name__ == "__main__":
    main()
