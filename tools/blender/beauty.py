#!/usr/bin/env python3
"""
BEAUTY RENDERS (BitLeveling): showcase shots of the kit, lit like a product photo.

    <venv>/bin/python tools/blender/beauty.py heroes            # four Hunters, close
    <venv>/bin/python tools/blender/beauty.py monsters bosses   # a pack, and a boss on its own
    <venv>/bin/python tools/blender/beauty.py city dungeon      # a street, and a dungeon hall
    <venv>/bin/python tools/blender/beauty.py heroes --orbit 8  # and a turntable (sheet + GIF)
    <venv>/bin/python tools/blender/beauty.py all --samples 64 --size 1600x900

The set-ups BlenderProc uses for its photoreal renders, done in our own bpy with Cycles:
  - world light like an HDRI: a sky gradient with a soft sun glow (or --hdri some.hdr/.exr)
  - three-point lighting: a big warm key, a cool fill, a hard rim from behind, sized to the subject
  - a cyclorama: a floor curving up into a backdrop, so the subject stands in space
  - a real lens: perspective, depth of field focused on the subject (--fstop), AgX colour
  - denoised (OpenImageDenoise), filmic exposure, and every frame checked by render_qa.py
  - camera orbits round the subject (--orbit N) into a contact sheet and a GIF

Subjects come from the pipeline's own data, nothing is edited:
  heroes, monsters, bosses   tools/blender/out/layout.json (dump_layout.luau) dressed with the
                             kit exactly as preview.py does it (preview.place, kit.py's meshes)
  city, dungeon              a world layout (world_layout.luau's world_layout.json, or --world
                             PATH) built with the world kit as world_preview.py does it, with
                             this file's sky, sun and lens instead of the preview lights

Writes tools/blender/out/beauty/<subject>.png (and <subject>_orbit.jpg/.gif), or --out DIR.
"""

import json, math, os, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

OUT = os.path.join(HERE, "out", "beauty")
LAYOUT = os.path.join(HERE, "out", "layout.json")
WORLD_LAYOUT = os.path.join(HERE, "out", "world_layout.json")


# ── the look: world, lights, backdrop, lens ─────────────────────────────────────────────────
def render_settings(sc, size, samples, exposure=0.0):
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.max_bounces = 6
    sc.cycles.use_denoising = True
    try:
        sc.cycles.denoiser = "OPENIMAGEDENOISE"
    except Exception:
        pass
    sc.render.resolution_x, sc.render.resolution_y = size
    sc.render.film_transparent = False
    sc.render.filter_size = 1.2
    try:
        sc.view_settings.view_transform = "AgX"
        sc.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        try:
            sc.view_settings.view_transform = "Filmic"
        except Exception:
            pass
    sc.view_settings.exposure = exposure


def sky_world(sc, hdri=None, strength=1.0, zenith=(0.30, 0.42, 0.62), horizon=(0.86, 0.80, 0.72), ground=(0.16, 0.15, 0.14),
              sun_dir=(0.45, -0.35, 0.55), sun_glow=6.0):
    """an HDRI file, or one made of nodes: ground, a warm horizon, a blue zenith and a glow round
    the sun's direction (lights the scene the way an outdoor HDRI does: soft, coloured, directional)"""
    w = bpy.data.worlds.new("beauty_world")
    w.use_nodes = True
    nt = w.node_tree
    bg = nt.nodes["Background"]
    bg.inputs[1].default_value = strength
    if hdri and os.path.exists(hdri):
        env = nt.nodes.new("ShaderNodeTexEnvironment")
        env.image = bpy.data.images.load(hdri)
        nt.links.new(env.outputs[0], bg.inputs[0])
        sc.world = w
        return w
    coord = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(coord.outputs["Generated"], sep.inputs[0])  # (the world's Generated = view direction)
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    cr = ramp.color_ramp
    cr.elements[0].position, cr.elements[0].color = 0.0, tuple(ground) + (1,)
    cr.elements[1].position, cr.elements[1].color = 1.0, tuple(zenith) + (1,)
    e = cr.elements.new(0.5)
    e.color = tuple(horizon) + (1,)
    e2 = cr.elements.new(0.47)
    e2.color = tuple(c * 0.7 for c in ground) + (1,)
    # map z from -1..1 to 0..1
    mul = nt.nodes.new("ShaderNodeMath")
    mul.operation = "MULTIPLY_ADD"
    mul.inputs[1].default_value = 0.5
    mul.inputs[2].default_value = 0.5
    nt.links.new(sep.outputs["Z"], mul.inputs[0])
    nt.links.new(mul.outputs[0], ramp.inputs[0])
    # the sun's glow: (dot(view, sun) ^ k) added on top
    dot = nt.nodes.new("ShaderNodeVectorMath")
    dot.operation = "DOT_PRODUCT"
    d = Vector(sun_dir).normalized()
    dot.inputs[1].default_value = d
    nt.links.new(coord.outputs["Generated"], dot.inputs[0])
    pw = nt.nodes.new("ShaderNodeMath")
    pw.operation = "POWER"
    pw.inputs[1].default_value = 24.0
    clamp = nt.nodes.new("ShaderNodeMath")
    clamp.operation = "MAXIMUM"
    clamp.inputs[1].default_value = 0.0
    nt.links.new(dot.outputs["Value"], clamp.inputs[0])
    nt.links.new(clamp.outputs[0], pw.inputs[0])
    glow = nt.nodes.new("ShaderNodeMath")
    glow.operation = "MULTIPLY"
    glow.inputs[1].default_value = sun_glow
    nt.links.new(pw.outputs[0], glow.inputs[0])
    add = nt.nodes.new("ShaderNodeMix")
    add.data_type = "RGBA"
    add.blend_type = "ADD"
    add.inputs["Factor"].default_value = 1.0
    nt.links.new(ramp.outputs[0], add.inputs["A"])
    sunc = nt.nodes.new("ShaderNodeCombineColor")
    for k in range(3):
        nt.links.new(glow.outputs[0], sunc.inputs[k])
    nt.links.new(sunc.outputs[0], add.inputs["B"])
    nt.links.new(add.outputs["Result"], bg.inputs[0])
    sc.world = w
    return w


def area_light(name, loc, target, power, size, color, spread=180):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = power
    data.size = size
    data.color = color
    try:
        data.spread = math.radians(spread)
    except Exception:
        pass
    ob = bpy.data.objects.new(name, data)
    ob.location = loc
    ob.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(ob)
    return ob


def three_point(target, radius, key_az=-40, strength=1.0):
    """key (big, warm, front-left high), fill (cool, front-right low, a third), rim (behind,
    narrow): placed round `target` at distances that scale with the subject's `radius`; power
    goes with the square of the distance, so a giant boss is lit like a Hunter"""
    t = Vector(target)
    r = max(radius, 0.5)

    def at(az, el, dist):
        a, e = math.radians(az), math.radians(el)
        # Blender: -Y is toward the camera side for a model facing +Y? our subjects face +Y
        return t + Vector((math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e))) * dist
    d = r * 3.2
    p = (d ** 2) * 12 * strength
    return [
        area_light("key", at(key_az, 38, d), t, p * 1.0, r * 1.6, (1.0, 0.93, 0.84)),
        area_light("fill", at(key_az + 95, 12, d), t, p * 0.32, r * 2.2, (0.78, 0.86, 1.0)),
        area_light("rim", at(key_az + 200, 30, d), t, p * 1.3, r * 0.6, (0.92, 0.95, 1.0), spread=60),
    ]


def cyclorama(center_xy, floor_z, size, height, color=(0.11, 0.115, 0.13), rough=0.55):
    """a floor that curves up into a backdrop behind the subject (behind = -Y: our subjects face +Y)"""
    import bmesh
    me = bpy.data.meshes.new("cyc")
    bm = bmesh.new()
    n = 24
    prof = []
    rad = height * 0.35
    for i in range(n + 1):  # floor out to the curve, the curve, then the wall
        a = math.pi / 2 * i / n
        prof.append((-size * 0.15 - rad * math.sin(a), rad - rad * math.cos(a)))
    prof = [(size * 0.9, 0.0)] + prof + [(-size * 0.15 - rad, height)]
    cols = []
    for x in (-size, size):
        cols.append([bm.verts.new((center_xy[0] + x, center_xy[1] + py, floor_z + pz)) for py, pz in prof])
    for i in range(len(prof) - 1):
        bm.faces.new((cols[0][i], cols[1][i], cols[1][i + 1], cols[0][i + 1]))
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new("cyclorama", me)
    m = bpy.data.materials.new("cyc")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = tuple(color) + (1,)
    b.inputs["Roughness"].default_value = rough
    me.materials.append(m)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def lens_camera(target, dist, az=200, el=12, lens=70, fstop=None, focus=None, sensor=36):
    """a perspective camera looking at target from azimuth/elevation (degrees; az 180 = from the
    front, our subjects face +Y), with depth of field focused on `focus` (default the target)"""
    sc = bpy.context.scene
    cam = sc.camera
    if cam is None:
        cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
        sc.collection.objects.link(cam)
        sc.camera = cam
    a, e = math.radians(az), math.radians(el)
    t = Vector(target)
    cam.location = t + Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))) * dist
    cam.rotation_euler = (t - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = lens
    cam.data.sensor_width = sensor
    cam.data.clip_start, cam.data.clip_end = 0.05, 5000
    cam.data.dof.use_dof = fstop is not None
    if fstop is not None:
        cam.data.dof.aperture_fstop = fstop
        cam.data.dof.focus_distance = ((Vector(focus) if focus else t) - cam.location).length
    return cam


def fit_distance(radius, lens, sensor=36, aspect=16 / 9, margin=1.15):
    """how far a camera must be for a sphere of `radius` to fill the frame's height"""
    fov_v = 2 * math.atan(sensor / aspect / 2 / lens)
    return radius * margin / math.sin(fov_v / 2)


def bounds(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs if o.type == "MESH" for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi


def shoot(path):
    sc = bpy.context.scene
    sc.render.filepath = path
    t0 = time.time()
    bpy.ops.render.render(write_still=True)
    return time.time() - t0


# ── subjects ───────────────────────────────────────────────────────────────────────────────
def _preview():
    import preview  # noqa: E402  (read-only: its kit dressing, materials and faces)
    return preview


def lay_models(models, spacing=1.15, height=None, turns=None):
    """kit-dressed models side by side at true relative size (studs), standing on z = 0, facing +Y"""
    pv = _preview()
    pv.kit.reset()
    pv._mats.clear()
    pv._meshes.clear()
    try:
        pv._faces.clear()
    except Exception:
        pass
    # the same scale for all (1 stud = 1 unit), each centred on its own feet
    widths = []
    for m in models:
        xs = [c.x for p in m["parts"] for c in pv.corners(p)]
        widths.append(max(xs) - min(xs))
    x = -sum(w * spacing for w in widths) / 2
    for i, m in enumerate(models):
        pts = [c for p in m["parts"] for c in pv.corners(p)]
        lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        centre = Vector(((lo.x + hi.x) / 2, lo.y, (lo.z + hi.z) / 2))
        x += widths[i] * spacing / 2
        turn = (turns[i] if turns else 0)
        # (preview.place's fixed scale: s = 1 around `centre`, the feet on the floor)
        pv.place(m, Vector((x, 0, 0)), 1.0, turn, True, fixed=(1.0, centre), tilt=0)
        x += widths[i] * spacing / 2
    return [o for o in bpy.context.scene.objects if o.type == "MESH"]


def pick(layout, group, names):
    out = []
    for n in names:
        m = next((m for m in layout[group] if n in (m.get("name"), m.get("preset"), m.get("kind"), m.get("id"))), None)
        if m:
            out.append(m)
    return out


def subject_models(layout, which):
    if which == "heroes":
        ms = layout["closeups"][:4] if layout.get("closeups") else layout["rigs"][:4]
        return ms, [20, -8, 8, -20], 1.25
    if which == "monsters":
        ranked = sorted(layout["monsters"], key=lambda m: ("EDCBAS".find(str(m.get("rank", "E"))[:1]), m.get("name", "")))
        fams, ms = set(), []
        for m in reversed(ranked):  # the highest ranks, one per family
            f = m.get("family") or m.get("gait")
            if f in fams:
                continue
            fams.add(f)
            ms.append(m)
            if len(ms) == 5:
                break
        return ms, [25, 10, 0, -10, -25], 1.05
    if which == "bosses":
        b = sorted(layout["bosses"], key=lambda m: -float(m.get("tall") or 0))
        return b[:1], [18], 1.0
    raise KeyError(which)


def stage_models(which, layout, args):
    models, turns, spacing = subject_models(layout, which)
    objs = lay_models(models, spacing, turns=turns)
    lo, hi = bounds(objs)
    centre = (lo + hi) / 2
    radius = max((hi - lo).length / 2, 1.0)
    sc = bpy.context.scene
    render_settings(sc, args.size, args.samples, exposure=0.1)
    sky_world(sc, args.hdri, strength=0.55)
    three_point(centre, radius)
    cyclorama((centre.x, centre.y), lo.z, max(hi.x - lo.x, hi.z - lo.z) * 2.2 + 10, (hi.z - lo.z) * 2.2 + 6)
    lens = 85 if which == "heroes" else 60
    aspect = args.size[0] / args.size[1]
    dist = fit_distance(max((hi.z - lo.z) / 2 + 0.3, (hi.x - lo.x) / 2 / aspect + 0.3), lens, aspect=aspect, margin=1.12)
    # focus on the faces/heads: two thirds up the subject
    focus = Vector((centre.x, centre.y, lo.z + (hi.z - lo.z) * 0.72))
    return {"target": centre, "focus": focus, "dist": dist, "lens": lens, "radius": radius, "names": [m.get("name") or m.get("preset") for m in models]}


def stage_world(which, args):
    import world_preview as wp  # noqa: E402  (read-only: its scene builder)
    import world  # noqa: E402  (read-only: the world kit's meshes)
    path = args.world or WORLD_LAYOUT
    if not os.path.exists(path):
        raise FileNotFoundError(f"no world layout at {path} (lune run tools/blender/world_layout.luau, or --world PATH)")
    data = json.load(open(path))
    if which == "city":
        place = next(p for p in data["places"] if p["kind"] == "city")
        view = next((v for v in place["views"] if v["id"] == args.city_view), place["views"][0])
        mood = {"fog": [178, 196, 220], "density": 0.025}
    else:
        place = next((p for p in data["places"] if p["id"] == args.dungeon), None) or next(p for p in data["places"] if p["kind"] == "dungeon")
        view = next((v for v in place["views"] if v["id"] == "hall"), place["views"][0])
        mood = {"fog": [8, 8, 12], "density": 0.03}
    wp.preview.kit.reset()
    wp.preview._mats.clear()
    wp.preview._meshes.clear()
    wp._kit.clear()
    kit_data = world.build_all()
    n = wp.build_scene(place, view, True, kit_data, mood)
    sc = bpy.context.scene
    render_settings(sc, args.size, args.samples, exposure=0.0 if which == "city" else 0.6)
    if which == "city":
        sky_world(sc, args.hdri, strength=0.9)
        sun = bpy.data.lights.new("sun", "SUN")
        sun.energy = 4.0
        sun.angle = math.radians(1.5)
        sun.color = (1.0, 0.93, 0.82)
        ob = bpy.data.objects.new("sun", sun)
        ob.rotation_euler = (math.radians(55), math.radians(6), math.radians(-34))
        sc.collection.objects.link(ob)
    else:
        sky_world(sc, args.hdri, strength=0.08, zenith=(0.05, 0.06, 0.1), horizon=(0.1, 0.08, 0.07), ground=(0.02, 0.02, 0.02), sun_glow=0.0)
        # the place's own torches and braziers, warmer and with soft shadows
        for i, l in enumerate(place["lights"]):
            data = bpy.data.lights.new(f"pl{i}", "POINT")
            data.energy = l["brightness"] * (l["range"] ** 2) * 3.5
            data.color = tuple(l["color"])
            data.shadow_soft_size = 0.8
            o = bpy.data.objects.new(f"pl{i}", data)
            o.location = wp.TO_BLENDER @ Vector(l["pos"])
            sc.collection.objects.link(o)
    c = view["cam"]
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "PERSP"
    cam.data.sensor_fit = "VERTICAL"
    cam.data.angle_y = math.radians(c["fov"])
    cam.data.clip_start, cam.data.clip_end = 0.1, 4000
    cam.matrix_world = wp.TO_BLENDER @ wp.preview.cf_matrix(c["cf"])
    sc.collection.objects.link(cam)
    sc.camera = cam
    # depth of field: focus where the view's centre ray first hits something
    dg = bpy.context.evaluated_depsgraph_get()
    origin = cam.matrix_world.translation
    fwd = cam.matrix_world.to_quaternion() @ Vector((0, 0, -1))
    hit, loc, *_ = sc.ray_cast(dg, origin, fwd)
    focus_d = (loc - origin).length if hit else 60.0
    cam.data.dof.use_dof = args.fstop is not None
    if args.fstop is not None:
        cam.data.dof.aperture_fstop = args.fstop * (4 if which == "city" else 2)
        cam.data.dof.focus_distance = focus_d
    return {"pieces": n, "place": place["id"], "view": view["id"], "focus_distance": round(focus_d, 1)}


# ── run ────────────────────────────────────────────────────────────────────────────────────
def run(which, args):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    os.makedirs(args.out, exist_ok=True)
    path = os.path.join(args.out, f"{which}.png")
    t0 = time.time()
    if which in ("city", "dungeon"):
        info = stage_world(which, args)
        secs = shoot(path)
        info["render_s"] = round(secs, 1)
        return path, info, []
    layout = json.load(open(args.layout))
    st = stage_models(which, layout, args)
    lens_camera(st["target"], st["dist"], az=200, el=10, lens=st["lens"], fstop=args.fstop, focus=st["focus"])
    secs = shoot(path)
    info = {"models": st["names"], "render_s": round(secs, 1), "setup_s": round(time.time() - t0 - secs, 1)}
    frames = []
    if args.orbit:
        for k in range(args.orbit):
            az = 180 + 360 * k / args.orbit
            lens_camera(st["target"], st["dist"], az=az, el=10, lens=st["lens"], fstop=args.fstop, focus=st["focus"])
            p = os.path.join(args.out, f"{which}_orbit_{k:02d}.png")
            shoot(p)
            frames.append(p)
    return path, info, frames


def orbit_outputs(which, frames, out):
    import contact_sheet as cs
    imgs = [cs.load(p) for p in frames]
    sheet = cs.sheet(imgs, [f"{360 * k // len(frames)} deg" for k in range(len(frames))], cols=4, cell_w=420,
                     title=f"{which}: camera orbit")
    cs.save(sheet, os.path.join(out, f"{which}_orbit.jpg"), 900 * 1024)
    try:
        from PIL import Image
        ims = [Image.open(p).convert("RGB") for p in frames]
        w = 480
        ims = [im.resize((w, int(im.height * w / im.width))) for im in ims]
        ims[0].save(os.path.join(out, f"{which}_orbit.gif"), save_all=True, append_images=ims[1:], duration=250, loop=0)
    except Exception as e:
        print("no GIF:", e)
    for p in frames:
        os.remove(p)


def main(argv=None):
    import argparse
    ap = argparse.ArgumentParser(description="BlenderProc-style beauty renders of the kit, in our bpy")
    ap.add_argument("subjects", nargs="*", default=["heroes"], help="heroes, monsters, bosses, city, dungeon, all")
    ap.add_argument("--out", default=OUT)
    ap.add_argument("--layout", default=LAYOUT)
    ap.add_argument("--world", help="a world_layout.json (default tools/blender/out/world_layout.json)")
    ap.add_argument("--city-view", default="street")
    ap.add_argument("--dungeon", default="crypt")
    ap.add_argument("--samples", type=int, default=96)
    ap.add_argument("--size", default="1280x720")
    ap.add_argument("--fstop", type=float, default=2.0, help="aperture (smaller = shallower focus); 0 = no depth of field")
    ap.add_argument("--orbit", type=int, default=0, help="also N frames orbiting the subject")
    ap.add_argument("--hdri", help="an .hdr/.exr to light with instead of the node sky")
    ap.add_argument("--no-qa", action="store_true")
    a = ap.parse_args(argv)
    a.size = tuple(int(x) for x in a.size.lower().split("x"))
    a.fstop = a.fstop or None
    subjects = ["heroes", "monsters", "bosses", "city", "dungeon"] if "all" in a.subjects else a.subjects
    made = []
    for s in subjects:
        path, info, frames = run(s, a)
        print(f"{s:9s} -> {path}  {info}", flush=True)
        made.append(path)
        if frames:
            orbit_outputs(s, frames, a.out)
    if not a.no_qa:
        import render_qa
        rows = render_qa.run(made, dups=True)
        print(render_qa.table(rows))
        if any(r["failed"] for r in rows):
            sys.exit(1)


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else None)
