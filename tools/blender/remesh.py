#!/usr/bin/env python3
"""
QUAD REMESHING FOR THE KIT (BitLeveling): clean quad topology, then triangles to a budget.

    <venv>/bin/python tools/blender/remesh.py --roles body_head,head_biped,torso_biped
    <venv>/bin/python tools/blender/remesh.py --roles hood_open --budget 0.8 --method blender
    <venv>/bin/python tools/blender/remesh.py --roles head_biped --source kit --render

Reads each role from tools/blender/out/kit_mesh.json.gz (never writes it), rebuilds it with
QuadWild (the QuadWild Bi-MDF quad remesher, run through the QRemeshify add-on in our bpy) and
triangulates the quads to the role's triangle budget. Writes, under --out (default
tools/blender/out/remesh/):

    remeshed_roles.json   the new meshes, in kit_mesh.json's format (unit box, Roblox axes, ccw)
    report.json           per role: triangles, time, the method that ran, and quality numbers
    <role>.png            before | after, shaded with the wireframe on top (with --render)

Methods (--method):
    quadwild   QuadWild through QRemeshify. Needs the add-on and its two native libraries,
               which tools/blender/setup_tools.sh builds from source (QRemeshify ships none).
    blender    Blender's own QuadriFlow quad remesher, or a voxel remesh if QuadriFlow fails,
               then a collapse decimate: no downloads, always there.
    auto       quadwild if it is installed, otherwise blender (the default). The report and the
               output say which one ran.

Sources (--source):
    json       the role as the kit ships it (decimated already) - the default
    kit        the role made again by kit.py at full sculpt resolution, before decimation (kit.py
               is imported read-only; its skin() is wrapped so it skips the decimate). A better
               input for the remesher: it sees the real surface, not a decimated copy.

Quality numbers (always measured against the full-resolution sculpt when kit.py can make it,
else against the shipped mesh): mean and 95th-percentile surface distance (% of the box
diagonal), mean normal error in degrees (how true the shading is), the share of sliver
triangles (smallest angle under 20 degrees) and the mean smallest angle.

Creases (--sharp): with --source kit, edges creased more than 30 degrees become feature lines the
quads follow (the mouth, the brows). Creases fix patch corners, so on some roles they hold the quad
count over the budget, and the decimate that would follow undoes the quad flow. Then it tries again
at 50 degrees, then with none, and keeps the closest run under budget. The method column says which
ran: quadwild/30, quadwild/50 or quadwild/off. With --source json the default is off: every edge
of a decimated mesh reads as a crease.

As a module (inside bpy):

    import remesh
    v, f, info = remesh.retopo(verts, faces, tris=1200, symmetry="x")   # lists in, lists out
    obj, info = remesh.quad_remesh(obj, quads=600, symmetry="x")         # a Blender object
    entry, info = remesh.remesh_entry(kit_entry, tris=1200)              # kit_mesh.json format

`retopo` is the drop-in for kit.skin(): give it the surface-nets mesh and the role's budget.
"""

import gzip, json, math, os, sys, time, contextlib

import bpy, bmesh
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
KIT_MESH = os.path.join(HERE, "out", "kit_mesh.json.gz")
OUT = os.path.join(HERE, "out", "remesh")
# where setup_tools.sh puts QRemeshify (with the QuadWild libraries it built)
TOOLS = os.environ.get("BL_TOOLS") or os.path.join(HERE, ".tools")

ORGANIC = ["body_head", "head_biped", "torso_biped", "body_quad", "hood_open", "head_beast"]


# ── QuadWild through QRemeshify ─────────────────────────────────────────────────────────────
_qr = {"mod": None, "why": None}


def qremeshify_dir():
    for base in (os.environ.get("QREMESHIFY_DIR"), TOOLS, os.path.join(TOOLS, "QRemeshify")):
        if base and os.path.isfile(os.path.join(base, "QRemeshify", "lib", "liblib_quadwild.so")):
            return base
    return None


def quadwild():
    """the registered QRemeshify module, or None (and _qr['why'] says why)"""
    if _qr["mod"] is not None or _qr["why"]:
        return _qr["mod"]
    base = qremeshify_dir()
    if not base:
        _qr["why"] = f"QRemeshify with QuadWild's libraries not found in {TOOLS} (run tools/blender/setup_tools.sh)"
        return None
    try:
        if base not in sys.path:
            sys.path.insert(0, base)
        import QRemeshify  # noqa: E402  (GPL-3, installed by setup_tools.sh, not vendored)
        if not hasattr(bpy.types.Scene, "quadwild_props"):
            QRemeshify.register()
        _qr["mod"] = QRemeshify
    except Exception as e:  # a missing .so, a wrong platform
        _qr["why"] = f"QRemeshify did not load: {e}"
    return _qr["mod"]


@contextlib.contextmanager
def quiet(enabled=True):
    """QuadWild talks a lot on the C++ stdout: send it to /dev/null"""
    if not enabled:
        yield
        return
    sys.stdout.flush()
    sys.stderr.flush()
    saved = os.dup(1), os.dup(2)
    null = os.open(os.devnull, os.O_WRONLY)
    os.dup2(null, 1)
    os.dup2(null, 2)
    try:
        yield
    finally:
        sys.stdout.flush()
        sys.stderr.flush()
        os.dup2(saved[0], 1)
        os.dup2(saved[1], 2)
        os.close(null)
        os.close(saved[0])
        os.close(saved[1])


def _select_only(obj):
    for o in bpy.context.scene.objects:
        if o is not None and o != obj:
            o.select_set(False)
    obj.hide_set(False)
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def _apply_modifiers(obj):
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(obj.evaluated_get(dg))
    obj.modifiers.clear()
    old = obj.data
    obj.data = me
    if old.users == 0:
        bpy.data.meshes.remove(old)
    return obj


def _faces(obj):
    return len(obj.data.polygons)


def _qw_run(obj, scale, sharp_angle, symmetry, smoothing, preprocess, cache, time_limit, verbose):
    sc = bpy.context.scene
    p, q = sc.quadwild_props, sc.quadpatches_props
    p.useCache = cache
    p.enableRemesh = preprocess
    p.enableSmoothing = smoothing
    p.enableSharp = sharp_angle is not None
    p.sharpAngle = sharp_angle if sharp_angle is not None else 35
    p.symmetryX, p.symmetryY, p.symmetryZ = ("x" in symmetry, "y" in symmetry, "z" in symmetry)
    q.scaleFact = scale
    q.timeLimit = int(time_limit)
    before = set(bpy.data.objects)
    _select_only(obj)
    with quiet(not verbose):
        res = bpy.ops.qremeshify.remesh()
    new = [o for o in bpy.data.objects if o not in before]
    if "FINISHED" not in res or not new:
        raise RuntimeError("QuadWild produced nothing")
    out = new[0]
    _apply_modifiers(out)  # QRemeshify mirrors a symmetric result with a modifier
    return out


def quad_remesh(obj, quads=None, scale=1.0, sharp_angle=None, symmetry="", smoothing=True, preprocess=False,
                time_limit=60, tries=4, verbose=False):
    """QuadWild on a mesh object -> a new all-quad object. With `quads`, the quad size is searched
    (re-running only the quadrangulation from QuadWild's cache) until the count is 85-100% of it
    (a budget is a ceiling: under it needs no decimate, which would bring slivers back)."""
    if quadwild() is None:
        raise RuntimeError(_qr["why"])
    t0 = time.time()
    out = _qw_run(obj, scale, sharp_angle, symmetry, smoothing, preprocess, False, time_limit, verbose)
    runs = [(scale, _faces(out))]
    if quads:
        for _ in range(tries - 1):
            n = _faces(out)
            if 0.85 * quads <= n <= quads:
                break
            # quads ~ 1 / scale^2: aim straight for 93% of the target
            scale = max(0.05, min(20.0, scale * math.sqrt(n / (0.93 * quads))))
            bpy.data.objects.remove(out)
            out = _qw_run(obj, scale, sharp_angle, symmetry, smoothing, preprocess, True, time_limit, verbose)
            runs.append((scale, _faces(out)))
        # (the count is not monotonic in the scale: if the last run is over budget, go back to the
        # best run under it)
        under = [r for r in runs if r[1] <= quads]
        if _faces(out) > quads and under:
            best = max(under, key=lambda r: r[1])
            if best[1] >= 0.7 * quads:
                scale = best[0]
                bpy.data.objects.remove(out)
                out = _qw_run(obj, scale, sharp_angle, symmetry, smoothing, preprocess, True, time_limit, verbose)
                runs.append((scale, _faces(out)))
    obj.hide_set(False)
    info = {"method": "quadwild", "quads": _faces(out), "scale": round(scale, 3), "runs": runs, "seconds": round(time.time() - t0, 2),
            "all_quads": all(len(p.vertices) == 4 for p in out.data.polygons)}
    return out, info


def blender_remesh(obj, quads, symmetry=""):
    """Blender's own: QuadriFlow to about `quads` quads (symmetric if asked), or, when QuadriFlow
    fails (it needs a closed manifold), a voxel remesh at a size that gives about that many"""
    t0 = time.time()
    dup = obj.copy()
    dup.data = obj.data.copy()
    bpy.context.collection.objects.link(dup)
    _select_only(dup)
    method = "quadriflow"
    try:
        with quiet():
            r = bpy.ops.object.quadriflow_remesh(target_faces=int(quads), use_mesh_symmetry=bool(symmetry), use_preserve_sharp=False,
                                                 use_preserve_boundary=True, smooth_normals=False, mode="FACES", seed=1)
        if "FINISHED" not in r or _faces(dup) < 8:
            raise RuntimeError("quadriflow failed")
    except Exception:
        method = "voxel"
        dup.data = obj.data.copy()
        area = sum(p.area for p in dup.data.polygons)
        mod = dup.modifiers.new("remesh", "REMESH")
        mod.mode = "VOXEL"
        mod.voxel_size = max(1e-4, math.sqrt(area / max(1, quads)) * 0.9)
        mod.adaptivity = 0.0
        mod.use_smooth_shade = True
        _apply_modifiers(dup)
    return dup, {"method": "blender-" + method, "quads": _faces(dup), "seconds": round(time.time() - t0, 2)}


def triangulate(obj, tris=None):
    """quads -> triangles (the shorter diagonal), then a collapse decimate if over `tris`"""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.triangulate(bm, faces=bm.faces, quad_method="SHORT_EDGE", ngon_method="BEAUTY")
    bm.to_mesh(obj.data)
    bm.free()
    if tris and len(obj.data.polygons) > tris:  # (a budget is a ceiling)
        mod = obj.modifiers.new("dec", "DECIMATE")
        mod.ratio = tris / len(obj.data.polygons)
        mod.use_collapse_triangulate = True
        _apply_modifiers(obj)
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj


def remesh_object(obj, tris, method="auto", symmetry="", sharp_angle=None, verbose=False, keep_quads=False):
    """a mesh object -> (a new triangulated object at about `tris` triangles, info). keep_quads:
    info["_quads"] is a copy of the quad mesh before triangulating (for pictures)"""
    quads = max(16, tris // 2)
    info = None
    if method in ("auto", "quadwild") and quadwild() is not None:
        try:
            out, info = quad_remesh(obj, quads=quads, symmetry=symmetry, sharp_angle=sharp_angle, verbose=verbose)
            info["sharp"] = sharp_angle
            # sharp creases pin patch corners, which can hold the count over the budget (the
            # decimate that would follow undoes the quad flow and brings slivers back): let the
            # creases go a step at a time, and keep the run closest to the budget from under it
            for relaxed in ([50.0, None] if sharp_angle is not None and sharp_angle < 50 else [None] if sharp_angle else []):
                if info["quads"] <= quads * 1.02:
                    break
                out2, info2 = quad_remesh(obj, quads=quads, symmetry=symmetry, sharp_angle=relaxed, verbose=verbose)
                info2["sharp"] = relaxed
                info2["sharp_relaxed_from"] = sharp_angle
                if info2["quads"] < info["quads"]:
                    bpy.data.objects.remove(out)
                    out, info = out2, info2
                else:
                    bpy.data.objects.remove(out2)
        except Exception as e:
            if method == "quadwild":
                raise
            info = {"quadwild_error": str(e)}
            out = None
    elif method == "quadwild":
        raise RuntimeError(_qr["why"])
    else:
        out = None
    if out is None:
        out, binfo = blender_remesh(obj, quads, symmetry)
        if info:
            binfo.update(info)
        if method == "auto" and _qr["why"]:
            binfo["why_not_quadwild"] = _qr["why"]
        info = binfo
    if keep_quads:
        q = out.copy()
        q.data = out.data.copy()
        bpy.context.collection.objects.link(q)
        info["_quads"] = q
    triangulate(out, tris)
    info["tris"] = len(out.data.polygons)
    return out, info


# ── kit data in and out ────────────────────────────────────────────────────────────────────
def load_kit(path=KIT_MESH):
    op = gzip.open if path.endswith(".gz") else open
    with op(path, "rt") as fh:
        return json.load(fh)["roles"]


def object_from_vf(verts, faces, name="mesh"):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(map(float, v)) for v in verts], [], [tuple(map(int, f)) for f in faces])
    me.validate(clean_customdata=False)
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def object_from_entry(entry, name="role"):
    v = np.asarray(entry["v"], np.float64).reshape(-1, 3)
    t = np.asarray(entry["t"], np.int64).reshape(-1, 3)
    ob = object_from_vf(v.tolist(), t.tolist(), name)
    # a flat-shaded entry repeats each corner: weld them so the remesher sees one surface
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bm.to_mesh(ob.data)
    bm.free()
    return ob


def fit_unit_np(v):
    lo, hi = v.min(0), v.max(0)
    return (v - (lo + hi) / 2) / np.maximum(1e-6, hi - lo)


def entry_from_object(obj, fit=True):
    """kit_mesh.json format: unit box, Roblox axes (the object holds Roblox coordinates), smooth
    per-vertex normals, triangles counter-clockwise from outside"""
    me = obj.data
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    v = np.array([x.co[:] for x in me.vertices], np.float64)
    if fit:
        v = fit_unit_np(v)
        for i, x in enumerate(me.vertices):
            x.co = v[i]
    me.update()
    me.calc_loop_triangles()
    r4 = lambda x: round(float(x), 4) + 0.0
    r3 = lambda x: round(float(x), 3) + 0.0
    out_v, out_n, out_t = [], [], []
    for x in me.vertices:
        out_v += [r4(c) for c in x.co]
        out_n += [r3(c) for c in x.normal]
    for tri in me.loop_triangles:
        out_t += list(tri.vertices)
    return {"v": out_v, "n": out_n, "t": out_t}


# ── the full-resolution sculpt, from kit.py (read-only) ────────────────────────────────────
_kit = {"mod": None}


def hires_role(role):
    """the role's (verts, faces, aspect) from kit.py with skin()'s decimate skipped, verts in the
    unit box, aspect = the sculpt's own proportions (largest side 1); None if kit.py can't make it
    (no such role, or the role isn't sculpted)"""
    try:
        if _kit["mod"] is None:
            sys.path.insert(0, HERE)
            import kit  # noqa: E402
            _kit["mod"] = kit
        kit = _kit["mod"]
        if role not in kit.ROLES:
            return None
        orig = kit.skin
        used = []

        def full(shape, res=64, tris=1200, key=None):
            used.append(1)
            return orig(shape, res, 10 ** 9, None)

        kit.skin = full
        try:
            v, f = kit.ROLES[role]()
        finally:
            kit.skin = orig
        if not used:
            return None
        ext = np.ptp(np.asarray(v, np.float64), axis=0)
        return kit.fit_unit(v), f, (ext / ext.max()).tolist()
    except Exception as e:
        print(f"  (no full-resolution sculpt for {role}: {e})")
        return None


# ── quality ────────────────────────────────────────────────────────────────────────────────
def _tri_arrays(obj):
    me = obj.data
    me.calc_loop_triangles()
    V = np.array([v.co[:] for v in me.vertices], np.float64)
    T = np.array([t.vertices[:] for t in me.loop_triangles], np.int64)
    return V, T


def _sample(V, T, n, rng):
    a, b, c = V[T[:, 0]], V[T[:, 1]], V[T[:, 2]]
    area = 0.5 * np.linalg.norm(np.cross(b - a, c - a), axis=1)
    idx = rng.choice(len(T), n, p=area / area.sum())
    r1, r2 = rng.random(n), rng.random(n)
    s = np.sqrt(r1)
    return (1 - s)[:, None] * a[idx] + (s * (1 - r2))[:, None] * b[idx] + (s * r2)[:, None] * c[idx]


def quality(obj, ref_obj=None, samples=4000, seed=7):
    """triangle shape, and (against ref_obj) surface distance and normal error"""
    V, T = _tri_arrays(obj)
    out = {"tris": int(len(T)), "verts": int(len(V))}
    a, b, c = V[T[:, 0]], V[T[:, 1]], V[T[:, 2]]

    def ang(p, q, r):
        u, w = q - p, r - p
        cosv = (u * w).sum(1) / np.maximum(1e-12, np.linalg.norm(u, axis=1) * np.linalg.norm(w, axis=1))
        return np.degrees(np.arccos(np.clip(cosv, -1, 1)))

    mins = np.minimum(np.minimum(ang(a, b, c), ang(b, c, a)), ang(c, a, b))
    out["min_angle_mean"] = round(float(mins.mean()), 1)
    out["slivers_pct"] = round(float((mins < 20).mean() * 100), 1)
    # vertex valence spread (6 is ideal for triangles)
    val = np.bincount(np.concatenate([T[:, 0], T[:, 1], T[:, 2]]), minlength=len(V))
    out["valence6_pct"] = round(float((val == 6).mean() * 100), 1)
    if ref_obj is not None:
        rV, rT = _tri_arrays(ref_obj)
        diag = float(np.linalg.norm(rV.max(0) - rV.min(0)))
        rng = np.random.default_rng(seed)
        ref_bvh = BVHTree.FromPolygons([tuple(x) for x in rV], [tuple(x) for x in rT])
        my_bvh = BVHTree.FromPolygons([tuple(x) for x in V], [tuple(x) for x in T])
        d, nerr = [], []
        vn = np.array([v.normal[:] for v in obj.data.vertices])
        rvn = np.array([v.normal[:] for v in ref_obj.data.vertices])
        for P in _sample(V, T, samples, rng):
            loc, nrm, fi, dist = ref_bvh.find_nearest(Vector(P))
            if loc is None:
                continue
            d.append(dist)
            # the shading normal: interpolate vertex normals at both points
            _, _, mfi, _ = my_bvh.find_nearest(Vector(P))
            n_me = vn[T[mfi]].mean(0) if mfi is not None else None
            n_ref = rvn[rT[fi]].mean(0)
            if n_me is not None:
                cosv = np.dot(n_me, n_ref) / max(1e-9, np.linalg.norm(n_me) * np.linalg.norm(n_ref))
                nerr.append(math.degrees(math.acos(max(-1.0, min(1.0, cosv)))))
        for P in _sample(rV, rT, samples, rng):  # and the other way: nothing of the ref missing
            loc, _, _, dist = my_bvh.find_nearest(Vector(P))
            if loc is not None:
                d.append(dist)
        d = np.array(d) / max(1e-9, diag) * 100
        out["dist_mean_pct"] = round(float(d.mean()), 3)
        out["dist_p95_pct"] = round(float(np.percentile(d, 95)), 3)
        out["normal_err_deg"] = round(float(np.mean(nerr)), 2) if nerr else None
    return out


# ── the drop-in API ────────────────────────────────────────────────────────────────────────
def retopo(verts, faces, tris, symmetry="", method="auto", sharp_angle=30.0):
    """(verts, faces) -> (verts, triangles, info) at about `tris` triangles, clean quad flow"""
    ob = object_from_vf(verts, faces, "retopo_in")
    out, info = remesh_object(ob, tris, method, symmetry, sharp_angle)
    V, T = _tri_arrays(out)
    for o in (ob, out):
        me = o.data
        bpy.data.objects.remove(o)
        if me.users == 0:
            bpy.data.meshes.remove(me)
    return V.tolist(), T.tolist(), info


def scale_object(obj, aspect):
    if aspect:
        for v in obj.data.vertices:
            v.co = (v.co.x * aspect[0], v.co.y * aspect[1], v.co.z * aspect[2])
        obj.data.update()
    return obj


def remesh_entry(entry, tris=None, method="auto", symmetry="x", sharp_angle=30.0, source_vf=None, aspect=None,
                 keep_quads=False):
    """a kit_mesh.json entry -> (a new entry, info). source_vf: a better input (the hi-res
    sculpt's verts and faces). aspect: the role's own proportions: the quads are made square in
    them (the unit box squashes a head), and the result goes back into the unit box"""
    tris = tris or len(entry["t"]) // 3
    src = object_from_vf(*source_vf[:2], "src") if source_vf else object_from_entry(entry, "src")
    scale_object(src, aspect)
    out, info = remesh_object(src, tris, method, symmetry, sharp_angle, keep_quads=keep_quads)
    e = entry_from_object(out)
    for o in (src, out):
        bpy.data.objects.remove(o)
    return e, info


# ── renders: before | after with the wireframe ────────────────────────────────────────────
def _material(name, rgb, rough=0.55):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = tuple(rgb) + (1,)
    bsdf.inputs["Roughness"].default_value = rough
    return m


def _wire_overlay(obj, thickness):
    """a copy of obj drawn as its true polygon edges (Cycles' wireframe shader would show the
    render triangles, hiding the quads)"""
    w = obj.copy()
    w.data = obj.data.copy()
    mod = w.modifiers.new("wire", "WIREFRAME")
    mod.thickness = thickness
    mod.use_even_offset = True
    mod.use_relative_offset = False
    mod.use_replace = True
    w.data.materials.clear()
    w.data.materials.append(_material("wire", (0.03, 0.035, 0.05), 0.8))
    return w


def render_pair(objs, labels, path, size=(900, 460), samples=24):
    """render objects side by side (Roblox-axis meshes: Y up, -Z forward), 3/4 front view"""
    import contact_sheet as cs  # noqa: E402
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = size
    sc.render.film_transparent = False
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.05, 0.055, 0.07, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    sc.world = world
    from mathutils import Matrix
    to_bl = Matrix.Rotation(math.radians(90), 4, "X")
    gap = 1.35
    hidden = [o for o in sc.objects if not o.hide_render]
    for o in hidden:
        o.hide_render = True
    shown = []
    for i, ob in enumerate(objs):
        dup = ob.copy()
        dup.data = ob.data.copy()
        dup.hide_render = False
        dup.data.transform(to_bl)
        for p in dup.data.polygons:
            p.use_smooth = True
        dup.location = (((len(objs) - 1) / 2 - i) * gap, 0, 0)  # (seen from +Y, screen-left is +X)
        dup.rotation_euler = (0, 0, math.radians(28))
        dup.data.materials.clear()
        dup.data.materials.append(_material(f"m{i}", (0.62, 0.64, 0.7)))
        sc.collection.objects.link(dup)
        wire = _wire_overlay(dup, 0.0035)
        sc.collection.objects.link(wire)
        shown += [dup, wire]
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = gap * len(objs) + 0.1
    cam.location = (0, 6, 1.2)  # the kit's front (Roblox -Z) is Blender +Y
    cam.rotation_euler = (Vector((0, 0, 0)) - Vector(cam.location)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(cam)
    sc.camera = cam
    for i, (rot, e) in enumerate((((50, 10, -30), 3.0), ((70, 0, 140), 1.0), ((-40, 0, 200), 1.6))):
        l = bpy.data.objects.new(f"l{i}", bpy.data.lights.new(f"l{i}", "SUN"))
        l.data.energy = e
        l.rotation_euler = [math.radians(a) for a in rot]
        sc.collection.objects.link(l)
    sc.render.filepath = path
    with quiet():
        bpy.ops.render.render(write_still=True)
    for o in shown + [cam] + [o for o in sc.collection.objects if o.type == "LIGHT"]:
        bpy.data.objects.remove(o)
    for o in hidden:
        o.hide_render = False
    img = cs.load(path)
    w = img.shape[1] // len(objs)
    img = cs._text(img, [(i * w + 10, 8, lab, 15, True, (235, 235, 240)) for i, lab in enumerate(labels)])
    import cv2
    cv2.imwrite(path, img)
    return path


# ── CLI ────────────────────────────────────────────────────────────────────────────────────
def main(argv=None):
    import argparse
    ap = argparse.ArgumentParser(description="quad-remesh kit roles to a triangle budget")
    ap.add_argument("--roles", default=",".join(ORGANIC))
    ap.add_argument("--kit", default=KIT_MESH)
    ap.add_argument("--budget", default="1.0", help="triangles: a number, or a fraction of the role's own count (default 1.0)")
    ap.add_argument("--method", default="auto", choices=["auto", "quadwild", "blender"])
    ap.add_argument("--source", default="json", choices=["json", "kit"])
    ap.add_argument("--symmetry", default="x", help="axes to keep symmetric (Roblox axes), '' for none")
    ap.add_argument("--sharp", type=float, default=None,
                    help="creases sharper than this many degrees become feature lines the quads follow (a mouth, a brow); "
                         "0 = off. Default: 30 with --source kit; off with json, whose decimated edges would all read as creases")
    ap.add_argument("--out", default=OUT)
    ap.add_argument("--render", action="store_true")
    ap.add_argument("--no-reference", action="store_true", help="skip making the full-resolution sculpt to measure against")
    ap.add_argument("--verbose", action="store_true")
    a = ap.parse_args(argv)
    if a.sharp is None:
        a.sharp = 30.0 if a.source == "kit" else 0.0
    sharp = a.sharp if a.sharp > 0 else None
    bpy.ops.wm.read_factory_settings(use_empty=True)
    os.makedirs(a.out, exist_ok=True)
    roles = load_kit(a.kit)
    names = [r.strip() for r in a.roles.split(",") if r.strip()]
    missing = [r for r in names if r not in roles]
    if missing:
        sys.exit(f"not in {a.kit}: {', '.join(missing)}")
    qw = quadwild()
    print(f"QuadWild: {'ready (' + qremeshify_dir() + ')' if qw else 'NOT available - ' + str(_qr['why'])}")
    results, report = {}, {}
    print(f"{'role':14s} {'tris in':>7s} {'tris out':>8s} {'method':>18s} {'secs':>6s}   {'dist% in/out':>13s} {'p95% in/out':>13s} {'normal° in/out':>15s} {'slivers% in/out':>16s}")
    for role in names:
        entry = roles[role]
        n_in = len(entry["t"]) // 3
        tris = int(float(a.budget) * n_in) if float(a.budget) <= 4 else int(float(a.budget))
        hi = None if a.no_reference else hires_role(role)
        src_vf = hi if (a.source == "kit" and hi) else None
        aspect = hi[2] if hi else None
        t0 = time.time()
        new_entry, info = remesh_entry(entry, tris, a.method, a.symmetry, sharp, src_vf, aspect, keep_quads=a.render)
        quads_obj = info.pop("_quads", None)
        info["source"] = "kit (full resolution)" if src_vf else "kit_mesh.json"
        info["aspect"] = aspect
        info["seconds_total"] = round(time.time() - t0, 2)
        results[role] = new_entry
        # judge all three in the role's own proportions
        before = scale_object(object_from_entry(entry, role + "_before"), aspect)
        after = scale_object(object_from_entry(new_entry, role + "_after"), aspect)
        ref = scale_object(object_from_vf(hi[0], hi[1], role + "_ref"), aspect) if hi else None
        qa, qb = quality(before, ref), quality(after, ref)
        info["before"], info["after"] = qa, qb
        report[role] = info
        f = lambda q, k: "-" if q.get(k) is None else f"{q[k]:.2f}" if isinstance(q[k], float) else str(q[k])
        shown = info["method"]
        if shown == "quadwild":  # with the crease angle that ran (off: none)
            shown += "/" + ("off" if info.get("sharp") is None else f"{info['sharp']:g}")
        print(f"{role:14s} {n_in:7d} {qb['tris']:8d} {shown:>18s} {info['seconds_total']:6.1f}   "
              f"{f(qa, 'dist_mean_pct'):>6s}/{f(qb, 'dist_mean_pct'):<6s} {f(qa, 'dist_p95_pct'):>6s}/{f(qb, 'dist_p95_pct'):<6s} "
              f"{f(qa, 'normal_err_deg'):>7s}/{f(qb, 'normal_err_deg'):<7s} {f(qa, 'slivers_pct'):>7s}/{f(qb, 'slivers_pct'):<8s}")
        if a.render:
            objs, labels = [before], [f"kit: {qa['tris']} tris"]
            if quads_obj is not None:
                objs.append(quads_obj)
                labels.append(f"{info['method']}: {len(quads_obj.data.polygons)} quads")
            objs.append(after)
            labels.append(f"triangulated: {qb['tris']} tris")
            render_pair(objs, labels, os.path.join(a.out, role + ".png"), size=(450 * len(objs), 460))
        for o in (before, after, ref, quads_obj):
            if o is not None:
                bpy.data.objects.remove(o)
    with open(os.path.join(a.out, "remeshed_roles.json"), "w") as fh:
        json.dump({"format": 1, "axes": "roblox: X right, Y up, -Z forward; each role in its unit box", "winding": "ccw",
                   "roles": results}, fh, separators=(",", ":"))
    with open(os.path.join(a.out, "report.json"), "w") as fh:
        json.dump(report, fh, indent=1)
    print(f"wrote {os.path.join(a.out, 'remeshed_roles.json')} and report.json")


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else None)
