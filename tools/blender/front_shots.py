"""
DRAWS THE STAGE'S FRAMES (tests/stage_dump.luau: the opening, the title screen, the scenes) with the
game's own meshes: the world kit, the garments, the monsters' kit and the weapons, lit by the game's
own Lighting. The GUI is laid over by tools/front/strip.py.

    python tools/blender/front_shots.py out.png|outdir frame.json [frame.json ...] [--w 960] [--h 540] [--samples 24]
GARB_PKL=<garb.pkl> when tools/blender/out has none.
"""
import gzip
import json
import math
import os
import pickle
import random
import sys
import time

import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
argv, opts, i = [], {}, 1
while i < len(sys.argv):
    if sys.argv[i].startswith("--"):
        opts[sys.argv[i][2:]] = sys.argv[i + 1]
        i += 2
    else:
        argv.append(sys.argv[i])
        i += 1
sys.argv = [sys.argv[0]]
import world_shots as WS  # noqa: E402

OUT = os.path.join(HERE, "out")
W, H, SAMPLES = int(opts.get("w", 960)), int(opts.get("h", 540)), int(opts.get("samples", 24))
FEM = [(-1.0, 0.98, 1.0), (-0.72, 0.86, 0.94), (-0.30, 0.68, 0.84), (0.1, 0.76, 0.88), (0.5, 0.89, 0.95), (1.0, 0.91, 0.97)]
garb = kitm = arms = None
GEO = {}


def norm_box(P):
    lo, hi = P.min(0), P.max(0)
    return (P - (lo + hi) / 2) / np.maximum(hi - lo, .004)


def head_mesh():
    rows, P, T = [], [], []
    for k in range(21):
        a = -math.pi / 2 + math.pi * k / 20
        rows.append((.5 * abs(math.cos(a)) ** .45, .5 * math.copysign(abs(math.sin(a)) ** .45, math.sin(a))))
    for r, y in rows:
        P += [(r * math.cos(2 * math.pi * i / 32), y, r * math.sin(2 * math.pi * i / 32)) for i in range(32)]
    for j in range(20):
        for i in range(32):
            a, b = j * 32 + i, j * 32 + (i + 1) % 32
            T += [(a, a + 32, b), (b, a + 32, b + 32)]
    P = np.array(P)
    return P, np.array(T), P / np.maximum(np.linalg.norm(P, axis=1, keepdims=True), 1e-6), None


def geo(rec):
    """vertices (a unit box), triangles, normals, colours per vertex"""
    global garb, kitm, arms
    key = rec.get("garb") or rec.get("mesh") or ("kit:" + rec["kit"] if "kit" in rec else "sh:" + rec["sh"])
    if key in GEO:
        return GEO[key]
    g = None
    if "mesh" in rec:
        e = json.load(open(rec["mesh"]))
        v, t = np.array(e["v"], float).reshape(-1, 3), np.array(e["t"]).reshape(-1, 3)
        # (what glows, or is glass, takes the part's colour alone)
        g = (v[t.ravel()], np.arange(len(t) * 3).reshape(-1, 3), None, None if rec.get("own") else np.repeat(np.array(e["c"], float).reshape(-1, 3) / 255, 3, 0))
    elif "garb" in rec:
        if garb is None:
            garb = pickle.load(open(os.environ.get("GARB_PKL", os.path.join(OUT, "garb.pkl")), "rb"))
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
            P, N, T = P * (-1, 1, 1), N * (-1, 1, 1), T[:, ::-1]
        g = (P, np.array(T), N, C / 255.)
    elif "kit" in rec:
        if kitm is None:
            kitm = json.load(open(os.path.join(OUT, "kit_mesh.json")))["roles"]
            arms = json.load(gzip.open(os.path.join(OUT, "weapon_mesh.json.gz")))
            arms.update(json.load(gzip.open(os.path.join(OUT, "weapon_mesh_more.json.gz"))))
        if rec["kit"] in arms:
            e = arms[rec["kit"]]
            v, t = np.array(e["v"], float).reshape(-1, 3), np.array(e["t"]).reshape(-1, 3)
            c = np.array([e["pal"][k] for k in e["c"]], float) / 255
            g = (v[t.ravel()], np.arange(len(t) * 3).reshape(-1, 3), None, np.repeat(c, 3, 0))
        elif rec["kit"] in kitm:
            e = kitm[rec["kit"]]
            g = (np.array(e["v"], float).reshape(-1, 3), np.array(e["t"]).reshape(-1, 3), np.array(e["n"], float).reshape(-1, 3), np.array(e["c"], float).reshape(-1, 3) / 255. if "c" in e else None)
        else:
            print("no mesh", rec["kit"])
            g = (*WS.SHAPES["Block"], None, None)
    elif rec["sh"] == "Head":
        g = head_mesh()
    else:
        s = WS.SHAPES.get({"Sphere": "Ball"}.get(rec["sh"], rec["sh"])) or WS.SHAPES["Block"]
        P = np.array(s[0], float)
        g = (P, np.array(s[1]), P * 2 if rec["sh"] in ("Sphere", "Ball") else None, None)
    GEO[key] = g
    return g


def smooth_object(name, b, mat):
    me = bpy.data.meshes.new(name)
    v = WS.to_blender(np.concatenate(b["v"])).astype(np.float32)
    t = np.concatenate(b["t"]).astype(np.int32)
    n = WS.to_blender(np.concatenate(b["n"])).astype(np.float32)
    c = np.concatenate(b["c"]).astype(np.float32)
    me.vertices.add(len(v))
    me.vertices.foreach_set("co", v.ravel())
    me.loops.add(len(t) * 3)
    me.loops.foreach_set("vertex_index", t.ravel())
    me.polygons.add(len(t))
    me.polygons.foreach_set("loop_start", np.arange(0, len(t) * 3, 3, dtype=np.int32))
    me.polygons.foreach_set("use_smooth", np.ones(len(t), dtype=bool))
    me.update(calc_edges=True)
    a = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    a.data.foreach_set("color", c.ravel())
    me.normals_split_custom_set_from_vertices(n)
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)


def rigs(frame, look):
    sets = {}
    for rec in frame["rigs"]:
        P, T, N, C = geo(rec)
        R, pos = WS.matrix(rec["cf"])
        s = np.array(rec["s"])
        if rec.get("sh") in ("Ball", "Sphere"):
            pass
        v = (P * s) @ R.T + pos
        if N is None:
            v, T0 = v[T.ravel()], T
            T = np.arange(len(v)).reshape(-1, 3)
            fn = np.cross(v[1::3] - v[0::3], v[2::3] - v[0::3])
            n = np.repeat(fn / np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-9), 3, 0)
            C = C[T0.ravel()] if C is not None and len(C) == len(P) else C
        else:
            n = (N / np.maximum(s, .01)) @ R.T
            n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        tint = np.array(rec["c"], float)
        col = (C * tint) if C is not None else np.tile(tint, (len(v), 1))
        col = np.where(col <= .04045, col / 12.92, ((col + .055) / 1.055) ** 2.4)
        kind = "neon" if rec["m"] == "Neon" else ("rigmetal" if rec["m"] in ("Metal", "DiamondPlate", "Foil") or rec["r"] > .05 else ("glass" if rec["m"] == "Glass" else "cloth"))
        b = sets.setdefault(kind, dict(v=[], t=[], n=[], c=[], k=0))
        b["v"].append(v)
        b["t"].append(T + b["k"])
        b["n"].append(n)
        b["c"].append(np.concatenate([col, np.full((len(v), 1), 1 - rec["t"])], 1))
        b["k"] += len(v)
    for k, b in sets.items():
        smooth_object("rig_" + k, b, look.mat({"rigmetal": "smooth"}.get(k, k)))


def glow_mat(tag, soft):
    m = bpy.data.materials.get(tag)
    if m:
        return m
    m = bpy.data.materials.new(tag)
    m.use_nodes = True
    N, L = m.node_tree.nodes, m.node_tree.links
    N.clear()
    at = N.new("ShaderNodeVertexColor")
    at.layer_name = "Col"
    em, tr, mix = N.new("ShaderNodeEmission"), N.new("ShaderNodeBsdfTransparent"), N.new("ShaderNodeMixShader")
    L.new(at.outputs[0], em.inputs[0])
    em.inputs[1].default_value = .7 if soft == "smoke" else 1.6
    uv = N.new("ShaderNodeUVMap")
    vm = N.new("ShaderNodeVectorMath")
    vm.operation = "DISTANCE"
    vm.inputs[1].default_value = (.5, .5, 0)
    L.new(uv.outputs[0], vm.inputs[0])
    mr = N.new("ShaderNodeMapRange")
    mr.interpolation_type = "SMOOTHSTEP"
    mr.inputs[1].default_value, mr.inputs[2].default_value, mr.inputs[3].default_value, mr.inputs[4].default_value = .02, .5, 1, 0
    L.new(vm.outputs["Value"], mr.inputs[0])
    mu = N.new("ShaderNodeMath")
    mu.operation = "MULTIPLY"
    L.new(mr.outputs[0], mu.inputs[0])
    L.new(at.outputs[1], mu.inputs[1])
    L.new(mu.outputs[0], mix.inputs[0])
    L.new(tr.outputs[0], mix.inputs[1])
    L.new(em.outputs[0], mix.inputs[2])
    L.new(mix.outputs[0], N.new("ShaderNodeOutputMaterial").inputs[0])
    return m


def quads(name, qs, mat):
    if not qs:
        return
    me = bpy.data.meshes.new(name)
    v = np.concatenate([q[0] for q in qs])
    me.from_pydata([tuple(p) for p in WS.to_blender(v)], [], [tuple(range(k * 4, k * 4 + 4)) for k in range(len(qs))])
    uv = me.uv_layers.new()
    uv.data.foreach_set("uv", np.tile([0, 0, 1, 0, 1, 1, 0, 1], len(qs)).astype(np.float32))
    a = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    a.data.foreach_set("color", np.concatenate([np.tile([*WS.lin(q[1]), q[2]], (4, 1)) for q in qs]).astype(np.float32).ravel())
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    ob.visible_shadow = False
    bpy.context.scene.collection.objects.link(ob)


def effects(frame, eye, right, up):
    rnd = random.Random(7)
    glow, smoke = [], []
    for e in frame["emitters"]:
        R, pos = WS.matrix(e["cf"])
        d = np.array(e["dir"])
        n = int(min(160, e["rate"] * e["life"]))
        for _ in range(n):
            age = rnd.random() * e["life"]
            box = np.array([(rnd.random() - .5) * s for s in e["box"]])
            sp = math.tan(math.radians(min(80, e["spread"])))
            v = d + np.array([rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1)]) * sp
            v = v / max(1e-6, np.linalg.norm(v)) * e["speed"]
            c = pos + R @ box + v * age + .5 * np.array(e["accel"]) * age * age
            s = max(.05, e["size"]) / 2
            q = np.array([c - right * s - up * s, c + right * s - up * s, c + right * s + up * s, c - right * s + up * s])
            (smoke if e["smoke"] else glow).append((q, np.array(e["color"]) / 255, max(0, min(1, e["alpha"] * (.55 if e["smoke"] else 1)))))
    for b in frame["beams"]:
        Ra, pa = WS.matrix(b["a"])
        Rb, pb = WS.matrix(b["b"])
        p = [pa, pa + Ra[:, 0] * b["c0"], pb - Rb[:, 0] * b["c1"], pb]
        pts = [(1 - t) ** 3 * p[0] + 3 * (1 - t) ** 2 * t * p[1] + 3 * (1 - t) * t * t * p[2] + t ** 3 * p[3] for t in np.linspace(0, 1, 9)]
        for k in range(8):
            a, c = pts[k], pts[k + 1]
            side = np.cross(c - a, eye - a)
            side = side / max(1e-6, np.linalg.norm(side))
            w0, w1 = [(b["w0"] + (b["w1"] - b["w0"]) * x / 8) / 2 for x in (k, k + 1)]
            glow.append((np.array([a - side * w0, a + side * w0, c + side * w1, c - side * w1]), np.array(b["color"]) / 255, b["alpha"]))
    quads("glow", glow, glow_mat("glow", "glow"))
    quads("smoke", smoke, glow_mat("smoke", "smoke"))


KIT = None


def draw(path, out):
    global KIT
    t0 = time.time()
    f = json.load(open(path))
    w, h = f.get("w", W), f.get("h", H)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    look = WS.Look()
    c = f["cam"]
    eye = np.array(c[:3])
    R, _ = WS.matrix(c)
    buckets = {}

    def put(name, material, v, t, color, clear):
        k = WS.kind_of(name, material)
        buckets.setdefault(k, WS.Bucket()).add(v, t, color, 1 - clear * (.8 if k == "glass" else 1))

    KIT = KIT or WS.Kit()
    parts = f["parts"]
    hidden = KIT.lay(parts, eye, float(opts.get("kit", 420)), put)
    for i, p in enumerate(parts):
        if i in hidden:
            continue
        Rp, pos = WS.matrix(p[2])
        sv, st = WS.SHAPES.get({"Sphere": "Ball"}.get(p[5], p[5])) or WS.SHAPES["Block"]
        size = np.full(3, min(p[1])) if p[5] == "Ball" else np.array([p[1][0], min(p[1][1:]), min(p[1][1:])]) if p[5] == "Cylinder" else np.array(p[1])
        put(p[0], p[4], (sv * size) @ Rp.T + pos, st, p[3], p[6])
    for k, b in buckets.items():
        WS.make_object(k, b, look.mat(k))
    rigs(f, look)
    for i, sg in enumerate(f["signs"]):
        if np.linalg.norm(np.array(sg["cf"][:3]) - eye) < 230 and sg["text"].strip() and min(sg["canvas"]) > 8:
            WS.sign_object(sg, look, i)
    effects(f, eye, R[:, 0], R[:, 1])
    mood = f["mood"]
    WS.lights = None
    lights = sorted(f["lights"], key=lambda l: np.linalg.norm(np.array(l["at"]) - eye))[:60]
    for i, l in enumerate(lights):
        d = bpy.data.lights.new(f"l{i}", "SPOT" if l["spot"] else "POINT")
        if l["spot"]:
            d.spot_size, d.spot_blend = math.radians(min(170, l["angle"])), .5
        d.color = tuple(WS.lin(l["color"]))
        d.shadow_soft_size = 1.2
        d.use_shadow = False
        d.specular_factor = .3
        rg = min(l["range"], 60)
        d.energy = 1.7 * min(l["brightness"], 6) * rg ** 2
        ob = bpy.data.objects.new(f"l{i}", d)
        ob.location = WS.to_blender(np.array([l["at"]]))[0]
        if l["spot"]:
            ob.rotation_euler = Vector(WS.to_blender(np.array([l["dir"]]))[0]).to_track_quat("-Z", "Y").to_euler()
        sc.collection.objects.link(ob)
    horizon = WS.set_world(sc, mood)
    look.amb.outputs[0].default_value = (*WS.lin(mood["ambient"]), 1)
    look.k.outputs[0].default_value = -.0078 * mood["air"]["density"] ** 2 * (1 + .12 * mood["air"].get("haze", 0))
    look.air.inputs[0].default_value = (*WS.lin(horizon), 1)
    night = mood["clock"] < 6 or mood["clock"] > 18
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy = math.pi * (.13 if night else .4) * mood["brightness"]
    sun.angle = math.radians(1)
    warm = max(0, 1 - abs(mood["clock"] - 17.6) / 2) if not night else 0
    sun.color = (.72, .82, 1) if night else (1, .96 - .22 * warm, .9 - .45 * warm)
    so = bpy.data.objects.new("sun", sun)
    d = np.array(mood["sun"]) * (-1 if night else 1)
    d[1] = max(.16, abs(d[1]))
    so.rotation_euler = Vector(WS.to_blender(np.array([d]))[0]).to_track_quat("Z", "Y").to_euler()
    sc.collection.objects.link(so)
    cd = bpy.data.cameras.new("cam")
    cam = bpy.data.objects.new("cam", cd)
    cd.sensor_fit = "VERTICAL"
    cd.angle_y = math.radians(f["fov"])
    cd.clip_start, cd.clip_end = .2, 14000
    B = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]])
    M = np.eye(4)
    M[:3, :3] = B @ R
    M[:3, 3] = WS.to_blender(eye[None])[0]
    cam.matrix_world = Matrix(M.tolist())
    dof = f.get("dof")
    if dof and dof["far"] + dof["near"] > .05:
        cd.dof.use_dof = True
        cd.dof.focus_distance = max(1, dof["focus"])
        cd.dof.aperture_fstop = max(.6, 2.6 - 2 * max(dof["far"], dof["near"]))
        cd.lens_unit = "MILLIMETERS"
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = SAMPLES
    sc.cycles.max_bounces = 3
    sc.cycles.diffuse_bounces = 1
    sc.cycles.transparent_max_bounces = 24
    sc.cycles.use_denoising = True
    sc.render.threads_mode, sc.render.threads = "FIXED", 4
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.exposure = mood.get("exposure", 0)
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.render.filepath = os.path.abspath(out)
    bpy.ops.render.render(write_still=True)
    # (Roblox's bloom: what's bright spreads a little; then the grade)
    from PIL import Image, ImageFilter
    im = Image.open(out).convert("RGB")
    bl = f.get("bloom")
    if bl:
        a = np.asarray(im).astype(float) / 255
        hot = Image.fromarray((np.clip((a - .62) / .38, 0, 1) * a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(h * .02))
        a = 1 - (1 - a) * (1 - np.asarray(hot).astype(float) / 255 * min(1, bl[0] * 1.6))
        im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
        im.save(out)
    WS.grade(out, mood)
    print(f"FRAME {out} ({time.time() - t0:.0f}s) rigs {len(f['rigs'])} parts {len(parts)}", flush=True)


if __name__ == "__main__":
    dest = argv[0]
    frames = argv[1:]
    if len(frames) == 1 and dest.endswith(".png"):
        draw(frames[0], dest)
    else:
        os.makedirs(dest, exist_ok=True)
        for p in frames:
            draw(p, os.path.join(dest, os.path.basename(p).rsplit(".", 1)[0] + ".png"))
