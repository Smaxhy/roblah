"""
A BLENDERPROC SHOWCASE (BitLeveling): kit meshes dropped at random, dataset-style.

Runs inside BlenderProc (GPL-3, DLR-RM/BlenderProc) with an external bpy, not our Blender 5 venv:
BlenderProc 2.8 wants Blender 4.2 and normally downloads it from download.blender.org; with
USE_EXTERNAL_BPY_MODULE=1 it uses the pip `bpy==4.2.0` module instead (Python 3.11).
`tools/blender/setup_tools.sh blenderproc` makes that venv (tools/blender/.tools/bproc-venv), with
the BlenderProc checkout on its path; run this file in it:

    USE_EXTERNAL_BPY_MODULE=1 tools/blender/.tools/bproc-venv/bin/python tools/blender/bproc_dataset.py \
        --out tools/blender/out/beauty/dataset --roles head_beast,body_quad,claw,horn --count 14 --views 4

What it does, all with BlenderProc's own API: makes each role from kit_mesh.json(.gz) a mesh
object with a random colour, samples non-overlapping random poses above a floor
(bproc.object.sample_poses with uniformSO3 rotations), lets them fall and settle with rigid-body
physics (simulate_physics_and_fix_final_poses), lights the scene, samples camera poses on a shell
round the pile looking at its centre, and renders colour, depth and instance segmentation for
every view - the kind of frames BlenderProc makes for training data. Writes view_<n>_rgb.png,
_depth.png, _seg.png and a summary.json.
"""

import blenderproc as bproc  # noqa: E402  (must be the first import)

import argparse, colorsys, gzip, json, os, sys  # noqa: E402

import numpy as np  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))


def load_roles(path):
    op = gzip.open if path.endswith(".gz") else open
    with op(path, "rt") as fh:
        return json.load(fh)["roles"]


def kit_object(name, entry, scale):
    import bpy
    v = np.asarray(entry["v"], np.float64).reshape(-1, 3) * scale
    t = np.asarray(entry["t"], np.int64).reshape(-1, 3)
    v = v[:, [0, 2, 1]] * np.array([1, -1, 1])  # Roblox (x, y, z) -> Blender (x, -z, y)
    me = bpy.data.meshes.new(name)
    me.from_pydata(v.tolist(), [], t.tolist())
    me.update()
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return bproc.types.MeshObject(ob)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--kit", default=os.path.join(HERE, "out", "kit_mesh.json.gz"))
    ap.add_argument("--roles", default="head_beast,body_quad,head_biped,claw,horn,fang,shield_round,crystal_cluster,gem,skull")
    ap.add_argument("--count", type=int, default=14)
    ap.add_argument("--views", type=int, default=4)
    ap.add_argument("--samples", type=int, default=48)
    ap.add_argument("--size", default="640x480")
    ap.add_argument("--seed", type=int, default=7)
    ap.add_argument("--out", default=os.path.join(HERE, "out", "beauty", "dataset"))
    a = ap.parse_args()
    np.random.seed(a.seed)
    bproc.init()
    roles = load_roles(a.kit)
    names = [r for r in a.roles.split(",") if r in roles]
    objs = []
    for i in range(a.count):
        role = names[i % len(names)]
        o = kit_object(f"{role}_{i}", roles[role], np.random.uniform(0.7, 1.3))
        mat = bproc.material.create(f"m{i}")
        rgb = colorsys.hsv_to_rgb(np.random.rand(), np.random.uniform(0.35, 0.75), np.random.uniform(0.45, 0.9))
        mat.set_principled_shader_value("Base Color", list(rgb) + [1.0])
        mat.set_principled_shader_value("Roughness", float(np.random.uniform(0.25, 0.8)))
        o.replace_materials(mat)
        o.set_cp("category_id", names.index(role) + 1)
        objs.append(o)

    def sample_pose(obj):
        obj.set_location(np.random.uniform([-1.6, -1.6, 0.8], [1.6, 1.6, 4.0]))
        obj.set_rotation_euler(bproc.sampler.uniformSO3())

    bproc.object.sample_poses(objs, sample_pose_func=sample_pose, objects_to_check_collisions=objs)
    floor = bproc.object.create_primitive("PLANE", scale=[6, 6, 1])
    fmat = bproc.material.create("floor")
    fmat.set_principled_shader_value("Base Color", [0.12, 0.13, 0.15, 1.0])
    fmat.set_principled_shader_value("Roughness", 0.6)
    floor.replace_materials(fmat)
    floor.set_cp("category_id", 0)
    for o in objs:
        o.enable_rigidbody(active=True, collision_shape="CONVEX_HULL", friction=0.8)
    floor.enable_rigidbody(active=False, collision_shape="BOX")
    bproc.object.simulate_physics_and_fix_final_poses(min_simulation_time=2, max_simulation_time=8, check_object_interval=1)

    key = bproc.types.Light()
    key.set_type("AREA")
    key.set_location([3, -3, 5])
    key.set_rotation_euler([0.6, 0.0, 0.8])
    key.set_energy(900)
    fill = bproc.types.Light()
    fill.set_type("POINT")
    fill.set_location([-4, 2, 3])
    fill.set_energy(300)
    fill.set_color([0.75, 0.85, 1.0])
    bproc.renderer.set_world_background([0.25, 0.28, 0.34], strength=0.6)

    w, h = (int(x) for x in a.size.split("x"))
    bproc.camera.set_resolution(w, h)
    poi = bproc.object.compute_poi(objs)
    for _ in range(a.views):
        loc = bproc.sampler.shell(center=poi, radius_min=5.5, radius_max=7.5, elevation_min=22, elevation_max=55)
        rot = bproc.camera.rotation_from_forward_vec(poi - loc, inplane_rot=np.random.uniform(-0.15, 0.15))
        bproc.camera.add_camera_pose(bproc.math.build_transformation_mat(loc, rot))
    bproc.renderer.set_max_amount_of_samples(a.samples)
    bproc.renderer.enable_depth_output(activate_antialiasing=False)
    bproc.renderer.enable_segmentation_output(map_by=["instance", "category_id"])
    data = bproc.renderer.render()

    from PIL import Image
    os.makedirs(a.out, exist_ok=True)
    rng = np.random.default_rng(3)
    lut = (rng.random((256, 3)) * 200 + 40).astype(np.uint8)
    lut[0] = (20, 22, 26)
    made = []
    for i, rgb in enumerate(data["colors"]):
        p = os.path.join(a.out, f"view_{i}_rgb.png")
        Image.fromarray(np.asarray(rgb)[:, :, :3].astype(np.uint8)).save(p)
        d = np.asarray(data["depth"][i], np.float64)
        finite = d[np.isfinite(d) & (d < 1e3)]
        lo, hi = (np.percentile(finite, 1), np.percentile(finite, 99)) if finite.size else (0, 1)
        dn = 1 - np.clip((d - lo) / max(1e-6, hi - lo), 0, 1)
        Image.fromarray((dn * 255).astype(np.uint8)).save(os.path.join(a.out, f"view_{i}_depth.png"))
        seg = np.asarray(data["instance_segmaps"][i]).astype(np.int64) % 256
        Image.fromarray(lut[seg]).save(os.path.join(a.out, f"view_{i}_seg.png"))
        made.append(p)
    json.dump({"objects": len(objs), "roles": names, "views": len(made), "renderer": "BlenderProc " + bproc.__version__,
               "instances": [o.get_name() for o in objs]}, open(os.path.join(a.out, "summary.json"), "w"), indent=1)
    print(f"bproc_dataset: {len(objs)} objects settled, {len(made)} views -> {a.out}")


if __name__ == "__main__":
    main()
