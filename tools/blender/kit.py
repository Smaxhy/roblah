"""
THE BITLEVELING MESH KIT, MODELED IN BLENDER (bpy, headless).

    tools/blender/run.sh kit.py            (or: <venv>/bin/python tools/blender/kit.py)

Builds one mesh per ROLE (Hunter/MeshLibrary.luau ROLES: a monster's head, a beast's leg, a
wing, a blade, a crossguard, a pauldron, a cape...). Every mesh is modeled in the local space of
the Roblox part that plays the role (X right, Y up, -Z forward) and fitted to the unit cube, so a
MeshPart the part's size shows it exactly where the part was. Writes:

    tools/blender/out/kit.fbx        every role mesh, one object each, named by role
                                     (import it with Studio's 3D Importer, or upload.py)
    tools/blender/out/kit.blend      the same, to open in Blender and edit by hand
    tools/blender/out/kit.json       per role: triangles, vertices (for the tests); and "r6": the
                                     boxes R6Rig places its kit-only fists and haircuts with
                                     (R6Rig.FIST, R6Rig.HAIR: printed as Luau, checked by tests)

The fourth set is the R6 characters (Hunter/R6Rig): the body on its six parts, closed fists,
the hips, sculpted haircuts, shoes, and a mesh for every kind of clothing (bands, sleeves,
collars, panels, pockets, plates, studs, hair locks...), see "the fourth set" below.

Everything is procedural: a superquadric (a rounded box to a sphere) bent, tapered, bulged and
roughened, a lathe for anything round along an axis, and outlines extruded for the flat things.
"""

import bpy, bmesh, json, math, os, sys
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
os.makedirs(OUT, exist_ok=True)

# Roblox (x, y, z) -> Blender (x, -z, y): a rotation of +90 degrees about X. FBX export with
# bake_space_transform and the default axes undoes it, so the file holds Roblox coordinates.
TO_BLENDER = Matrix.Rotation(math.radians(90), 4, "X")


def clamp(v, a, b):
    return max(a, min(b, v))


def smoothstep(a, b, t):
    t = clamp((t - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def hash_noise(x, y, z, freq=7.0, seed=0.0):
    """Cheap smooth-ish value noise from sines (deterministic: the same mesh every run)."""
    return (
        math.sin(x * freq * 1.7 + seed) * math.cos(y * freq * 1.3 + seed * 0.7)
        + math.sin(z * freq * 1.9 + x * 2.1 + seed * 1.3) * 0.6
        + math.sin((x + y + z) * freq * 2.7 + seed * 2.1) * 0.35
    ) / 1.95


# ── shapes ────────────────────────────────────────────────────────────────────────
def superq(e1=0.6, e2=0.6, nu=28, nv=18):
    """A superquadric in [-0.5, 0.5]^3: e near 0.1 is a rounded box, 1.0 a sphere."""
    def spow(c, e):
        return math.copysign(abs(c) ** e, c)

    verts, faces = [], []
    for j in range(1, nv):
        v = -math.pi / 2 + math.pi * j / nv
        for i in range(nu):
            u = -math.pi + 2 * math.pi * i / nu
            x = 0.5 * spow(math.cos(v), e1) * spow(math.cos(u), e2)
            z = 0.5 * spow(math.cos(v), e1) * spow(math.sin(u), e2)
            y = 0.5 * spow(math.sin(v), e1)
            verts.append([x, y, z])
    bottom = len(verts)
    verts.append([0, -0.5, 0])
    top = len(verts)
    verts.append([0, 0.5, 0])
    rows = nv - 1
    for j in range(rows - 1):
        for i in range(nu):
            a = j * nu + i
            b = j * nu + (i + 1) % nu
            c = (j + 1) * nu + (i + 1) % nu
            d = (j + 1) * nu + i
            faces.append([a, b, c, d])
    for i in range(nu):
        faces.append([bottom, (i + 1) % nu, i])
        faces.append([top, (rows - 1) * nu + i, (rows - 1) * nu + (i + 1) % nu])
    return verts, faces


def lathe(profile, segments=16, axis="y", caps=True):
    """Revolve [(t, r)] (t along the axis from -0.5 to 0.5, r a radius up to 0.5)."""
    verts, faces = [], []
    n = len(profile)
    for (t, r) in profile:
        for i in range(segments):
            a = 2 * math.pi * i / segments
            c, s = math.cos(a) * r, math.sin(a) * r
            if axis == "y":
                verts.append([c, t, s])
            elif axis == "x":
                verts.append([t, c, s])
            else:
                verts.append([c, s, t])
    for j in range(n - 1):
        for i in range(segments):
            a = j * segments + i
            b = j * segments + (i + 1) % segments
            c = (j + 1) * segments + (i + 1) % segments
            d = (j + 1) * segments + i
            faces.append([a, b, c, d] if axis != "z" else [a, d, c, b])
    if caps:
        for end, ring in ((0, 0), (1, n - 1)):
            t = profile[ring][0]
            ci = len(verts)
            verts.append([0, t, 0] if axis == "y" else ([t, 0, 0] if axis == "x" else [0, 0, t]))
            for i in range(segments):
                a = ring * segments + i
                b = ring * segments + (i + 1) % segments
                faces.append([ci, b, a] if end == 0 else [ci, a, b])
    return verts, faces


def slab(outline_fn, nu=40, nv=8, thick_fn=None):
    """A flat thing in the X-Y plane (thin along Z): outline_fn(u) gives (x, y_low, y_high) for
    u in 0..1 across X; thick_fn(x, y, v) the half-thickness. Top and bottom skins and a rim."""
    verts, faces = [], []
    grid = []
    for side in (1, -1):
        rows = []
        for i in range(nu + 1):
            u = i / nu
            x, y0, y1 = outline_fn(u)
            row = []
            for j in range(nv + 1):
                v = j / nv
                y = y0 + (y1 - y0) * v
                h = thick_fn(x, y, v) if thick_fn else 0.5
                row.append(len(verts))
                verts.append([x, y, side * h])
            rows.append(row)
        grid.append(rows)
    for s, rows in enumerate(grid):
        for i in range(nu):
            for j in range(nv):
                a, b, c, d = rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1]
                faces.append([a, b, c, d] if s == 0 else [a, d, c, b])
    top, bot = grid[0], grid[1]
    for i in range(nu):  # the rim along both long edges
        for j in (0, nv):
            a, b = top[i][j], top[i + 1][j]
            c, d = bot[i + 1][j], bot[i][j]
            faces.append([a, d, c, b] if j == 0 else [a, b, c, d])
    for i in (0, nu):  # the ends
        for j in range(nv):
            a, b = top[i][j], top[i][j + 1]
            c, d = bot[i][j + 1], bot[i][j]
            faces.append([a, b, c, d] if i == 0 else [a, d, c, b])
    return verts, faces


def remap(verts, fn):
    return [list(fn(*v)) for v in verts]


def swap_axes(verts, order):
    """order like 'zyx': where each output axis is read from."""
    idx = {"x": 0, "y": 1, "z": 2}
    return [[v[idx[order[0]]], v[idx[order[1]]], v[idx[order[2]]]] for v in verts]


def fit_unit(verts):
    """Scale and centre into exactly [-0.5, 0.5] on every axis (a MeshPart fills its Size)."""
    lo = [min(v[k] for v in verts) for k in range(3)]
    hi = [max(v[k] for v in verts) for k in range(3)]
    out = []
    for v in verts:
        out.append([(v[k] - (lo[k] + hi[k]) / 2) / max(1e-6, hi[k] - lo[k]) for k in range(3)])
    return out


# ── sculpted shapes: signed distance solids (tools/blender/sdf.py), skinned and decimated ─────
sys.path.insert(0, HERE)
import sdf  # noqa: E402
from sdf import Sphere, Ellipsoid, Cone, Capsule, Box, Cylinder, Torus, Union, Carve, Warp, Displace, Mirror, Intersect, HalfSpace  # noqa: E402,F401
import numpy as np  # noqa: E402

_skins = {}


def skin(shape, res=64, tris=1200, key=None):
    """A signed-distance solid as (verts, faces): its surface drawn on a grid of `res` cells along
    its longest side, then decimated to about `tris` triangles (Blender's collapse decimate keeps
    the shape and the silhouette, and drops the flat parts' triangles first)."""
    if key is not None and key in _skins:
        return _skins[key]
    v, q = sdf.mesh(shape, res)
    me = bpy.data.meshes.new("_skin")
    me.from_pydata(v.tolist(), [], q.tolist())
    me.validate(clean_customdata=False)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    have = sum(len(p.vertices) - 2 for p in me.polygons)
    ob = bpy.data.objects.new("_skin", me)
    bpy.context.scene.collection.objects.link(ob)
    if have > tris:
        mod = ob.modifiers.new("decimate", "DECIMATE")
        mod.ratio = tris / have
        mod.use_collapse_triangulate = True
    dg = bpy.context.evaluated_depsgraph_get()
    out = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    verts = [list(p.co) for p in out.vertices]
    faces = [list(p.vertices) for p in out.polygons]
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    bpy.data.meshes.remove(out)
    if key is not None:
        _skins[key] = (verts, faces)
    return verts, faces


# ── the roles ──────────────────────────────────────────────────────────────────────
def head_serpent():
    v, f = superq(0.5, 0.75)

    def d(x, y, z):
        k = smoothstep(0.3, -0.5, z)
        x *= 1.0 - 0.45 * k
        y *= 1.0 - 0.45 * k
        if y > 0.25 and abs(x) > 0.18:
            y += 0.06 * smoothstep(-0.1, 0.2, -z)  # brow plates over the eyes
        return x, y, z

    return remap(v, d), f


def rocky(v, amp=0.05, freq=6.0, seed=0.0):
    out = []
    for (x, y, z) in v:
        n = hash_noise(x, y, z, freq, seed)
        r = math.sqrt(x * x + y * y + z * z) + 1e-6
        k = 1.0 + amp * n / max(0.25, r)
        out.append([x * k, y * k, z * k])
    return out


def ear():
    v, f = superq(0.9, 0.9)

    def d(x, y, z):
        px = 1.0 - 0.85 * smoothstep(0.15, 0.5, abs(x))  # pointed at both ends across X
        py = 1.0 - 0.7 * smoothstep(0.1, 0.5, y)  # and up at the top
        return x, y, z * px * py

    return remap(v, d), f


def horn(axis):
    prof = []
    for i in range(13):
        t = -0.5 + i / 12
        r = 0.5 * (1 - (t + 0.5)) ** 0.9 + 0.02
        r *= 1.0 + 0.06 * math.sin(i * 1.9)  # growth rings
        prof.append((t, r))
    v, f = lathe(prof, 12, "y")

    def bend(x, y, z):
        k = (y + 0.5) ** 2
        return x, y, z - 0.35 * k  # curves forward to the tip

    v = remap(v, bend)
    if axis == "x":
        v = swap_axes(v, "yxz")
    elif axis == "z":
        v = swap_axes(v, "xzy")
    return v, f


def body_flyer():
    v, f = superq(0.7, 0.7)
    return remap(v, lambda x, y, z: (x * (1 - 0.5 * smoothstep(-0.2, 0.5, z)), y * (1 - 0.4 * smoothstep(-0.2, 0.5, z)), z)), f


def carapace():
    v, f = superq(0.55, 0.45, 30, 18)

    def d(x, y, z):
        if y < -0.2:
            y = -0.2 + (y + 0.2) * 0.35  # flat underneath
        k = 1.0 - 0.05 * (0.5 + 0.5 * math.cos(z * math.pi * 7))  # plate grooves
        return x * k, y * k, z

    return remap(v, d), f


def cephalothorax():
    v, f = superq(0.75, 0.6)
    return remap(v, lambda x, y, z: (x * (1 - 0.2 * smoothstep(0.2, -0.5, z)), y, z)), f


def abdomen():
    v, f = superq(0.95, 0.95, 28, 18)
    return remap(v, lambda x, y, z: (x * (0.85 + 0.15 * smoothstep(-0.5, 0.3, z)), y * (0.9 + 0.1 * smoothstep(-0.5, 0.3, z)), z)), f


def slime():
    v, f = superq(0.95, 0.95, 28, 18)

    def d(x, y, z):
        w = 1.0 + 0.18 * smoothstep(0.3, -0.4, y)  # it sags
        if y < -0.38:
            y = -0.38 - (-0.38 - y) * 0.3
        if y > 0.35 and abs(x) < 0.12 and abs(z) < 0.12:
            y += 0.06  # a little peak
        return x * w, y, z * w

    return remap(v, d), f


def limb_profile(points, segs=14):
    v, f = lathe(points, segs, "y")
    return v, f


def leg_insect():
    prof = [(0.5, 0.42), (0.36, 0.5), (0.2, 0.34), (0.06, 0.32), (-0.02, 0.42), (-0.12, 0.3), (-0.3, 0.24), (-0.42, 0.14), (-0.5, 0.02)]
    return lathe(prof, 10, "y")


def tail():
    prof = []
    for i in range(14):
        t = -0.5 + i / 13
        prof.append((t, 0.5 * (1 - (t + 0.5)) ** 0.8 + 0.03))
    v, f = lathe(prof, 12, "z")
    return remap(v, lambda x, y, z: (x, y + 0.25 * (z + 0.5) ** 2, z)), f


def wing(right=True):
    # in the X-Z plane (thin along Y): the root at -X, the tip at +X, the leading edge at -Z
    def outline(u):
        x = -0.5 + u
        front = -0.5 + 0.08 * u
        span = 1.0 - 0.75 * u ** 1.4
        scallop = 0.22 * abs(math.sin(u * math.pi * 3.0)) * (1 - u)
        back = front + span - scallop
        return x, front, back

    def thick(x, z, v):
        bone = 1.0 - smoothstep(0.0, 0.18, v)  # the arm bone along the leading edge
        finger = max(0.0, 1.0 - abs(math.sin(((x + 0.5) * math.pi * 3.0))) * 6) * 0.5
        return 0.18 + 0.32 * max(bone, finger)

    v, f = slab(outline, 48, 10, thick)
    v = swap_axes(v, "xzy")  # slab is X-Y with Z thin; a wing is X-Z with Y thin
    if not right:
        v = [[-p[0], p[1], p[2]] for p in v]
        f = [list(reversed(face)) for face in f]
    return v, f


def segment():
    v, f = superq(0.75, 0.8)
    return remap(v, lambda x, y, z: (x * (1 - 0.06 * math.cos(z * math.pi * 4)), y * (1 - 0.06 * math.cos(z * math.pi * 4)), z)), f


def neck():
    prof = [(-0.5, 0.5), (-0.2, 0.44), (0.2, 0.4), (0.5, 0.36)]
    v, f = lathe(prof, 14, "y")
    return remap(v, lambda x, y, z: (x, y, z - 0.18 * math.sin((y + 0.5) * math.pi))), f


def crystal(axis):
    prof = [(-0.5, 0.0), (-0.42, 0.36), (-0.3, 0.5), (0.22, 0.5), (0.5, 0.0)]
    v, f = lathe(prof, 6, "y", caps=False)
    if axis == "x":
        v = swap_axes(v, "yxz")
    elif axis == "z":
        v = swap_axes(v, "xzy")
    return v, f


def core_gem():
    prof = [(-0.5, 0.0), (-0.15, 0.5), (0.15, 0.5), (0.5, 0.0)]
    return lathe(prof, 8, "z", caps=False)


def club_head():
    v, f = superq(0.8, 0.8, 26, 18)
    out = []
    for (x, y, z) in v:
        bump = 1.0 + 0.12 * max(0.0, math.sin(x * 19) * math.sin(y * 17) * math.sin(z * 23))
        out.append([x * bump, y * bump, z * bump])
    return out, f


def axe_head():
    # thin along X; the haft at the back (+Z), the cutting edge a convex curve at the front (-Z)
    def outline(u):
        z = 0.5 - u  # u 0 at the haft, 1 at the edge
        h = 0.2 + 0.3 * u ** 1.6
        bulge = 0.06 * math.sin(u * math.pi)
        return z, -h - bulge, h + bulge

    def thick(z, y, v):
        edge = smoothstep(0.55, 1.0, 0.5 - z)  # thins to an edge
        return 0.5 * (1 - 0.85 * edge)

    v, f = slab(outline, 30, 10, thick)
    v = swap_axes(v, "zyx")  # slab X-Y (thin Z) -> Z-Y (thin X)
    return v, f


def scythe_blade():
    def outline(u):
        z = 0.5 - u  # from the shaft (+Z) out to the point (-Z)
        w = 0.5 * (1 - u) ** 0.8 + 0.02
        c = 0.35 * u * u  # it curves down to the point
        return z, 0.5 - 2 * w - c, 0.5 - c

    def thick(z, y, v):
        return 0.5 * (1 - 0.8 * smoothstep(0.4, 0.0, v))  # the edge is the lower side

    v, f = slab(outline, 32, 8, thick)
    v = swap_axes(v, "zyx")
    return v, f


def spear_point():
    prof = []
    for i in range(12):
        t = -0.5 + i / 11  # back (-) to point (+); flipped to -Z below
        r = 0.5 * math.sin(math.pi * clamp((t + 0.5) * 1.15, 0, 1)) ** 0.7
        if t > 0.35:
            r *= 1 - smoothstep(0.35, 0.5, t)
        prof.append((t, max(0.01, r)))
    v, f = lathe(prof, 4, "z")
    return remap(v, lambda x, y, z: (x, y, -z)), f


def blade():
    """A blade's length (thin along X, its width along Y, its length along Z): bevelled edges
    ground to a thin line on both sides, a flat between them with a fuller (a groove) down the
    middle, a touch of taper."""
    def outline(u):
        z = 0.5 - u
        w = 0.5 * (1 - 0.1 * u)
        return z, -w, w

    def thick(z, y, v):
        c = abs(v - 0.5) * 2  # 0 on the spine, 1 at an edge
        flat = 1.0 - 0.55 * smoothstep(0.55, 1.0, c) - 0.4 * smoothstep(0.85, 1.0, c)  # the bevel to the edge
        fuller = 1.0 - 0.38 * math.exp(-(c / 0.16) ** 2) * smoothstep(0.48, 0.38, abs(z))
        return 0.5 * flat * fuller * (1 - 0.15 * c) + 0.025

    v, f = slab(outline, 7, 12, thick)
    v = swap_axes(v, "zyx")
    return v, f


def blade_tip():
    # like a WedgePart: full at the back (+Z), running out to a point at the front-bottom
    def outline(u):
        z = 0.5 - u
        top = 0.5 - 1.0 * (u ** 0.75)
        return z, -0.5, max(-0.49, top)

    def thick(z, y, v):
        return 0.5 * (1 - abs(v - 0.5) * 2) ** 0.85 + 0.03

    v, f = slab(outline, 16, 10, thick)
    v = swap_axes(v, "zyx")
    return v, f


def guard():
    prof = []
    for i in range(17):
        t = -0.5 + i / 16
        r = 0.5 * (0.55 + 0.45 * (1 - abs(t) * 2) ** 0.5)
        if abs(t) > 0.42:
            r = 0.5  # round ends
        prof.append((t, r))
    v, f = lathe(prof, 10, "x")
    return remap(v, lambda x, y, z: (x, y, z + 0.25 * (abs(x) * 2) ** 2)), f  # quillons bend toward the hand


def rod(axis):
    prof = [(-0.5, 0.36), (-0.47, 0.48), (0.47, 0.48), (0.5, 0.36)]
    v, f = lathe(prof, 12, axis)
    return v, f


def grip(axis):
    """A wrapped grip (a sword's, an axe's, a bow's): a cord or leather strip wound round it in
    a crossing spiral, a collar at each end."""
    prof = [(-0.5, 0.4), (-0.48, 0.5), (-0.42, 0.5), (-0.4, 0.44)] + [(-0.38 + 0.76 * i / 15, 0.44) for i in range(16)] + [
        (0.4, 0.44), (0.42, 0.5), (0.48, 0.5), (0.5, 0.4)]
    v, f = lathe(prof, 12, "y")

    def wrap(x, y, z):
        if abs(y) > 0.39:
            return x, y, z
        a = math.atan2(z, x)
        k = 1.0 + 0.09 * max(math.cos(a - y * 2 * math.pi * 5), math.cos(a + y * 2 * math.pi * 5)) ** 3
        return x * k, y, z * k

    v = remap(v, wrap)
    if axis == "x":
        v = swap_axes(v, "yxz")
    elif axis == "z":
        v = swap_axes(v, "xzy")
    return v, f


def hammer_head():
    v, f = superq(0.3, 0.3)

    def d(x, y, z):
        flare = 1.0 + 0.12 * smoothstep(0.25, 0.5, abs(z))  # faces flare at both ends
        band = 1.0 + 0.05 * (1 - smoothstep(0.0, 0.08, abs(z)))
        return x * flare * band, y * flare * band, z

    return remap(v, d), f


def shield(thin):
    # a heater shield in its broad plane, bulging out a little
    def outline(u):
        a = -0.5 + u
        k = abs(a) * 2
        bottom = -0.5 + 0.5 * k ** 1.6  # comes to a point at the bottom
        top = 0.5 - 0.06 * k ** 3
        return a, bottom, top

    def thick(a, y, v):
        return 0.5 * (0.35 + 0.65 * (1 - (abs(a) * 2) ** 2) * (1 - ((y) * 1.5) ** 2 * 0.3))

    v, f = slab(outline, 24, 16, thick)  # broad X-Y, thin Z
    if thin == "x":
        v = swap_axes(v, "zyx")
    return v, f


def cloth(thin):
    def outline(u):
        x = -0.5 + u
        hem = -0.5 + 0.05 * math.sin(u * math.pi * 6) + 0.03 * math.sin(u * math.pi * 13)
        return x, hem, 0.5

    def thick(x, y, v):
        return 0.25

    v, f = slab(outline, 40, 14, thick)

    def folds(x, y, z):
        fold = 0.35 * math.sin((x + 0.5) * math.pi * 5) * (0.3 + 0.7 * (0.5 - y))
        return x, y, z + fold

    v = remap(v, folds)
    if thin == "x":
        v = swap_axes(v, "zyx")
    return v, f


def pauldron():
    v, f = superq(0.55, 0.55, 22, 14)

    def d(x, y, z):
        if y < -0.1:
            y = -0.1 + (y + 0.1) * 0.25  # an open shell, not a ball
        band = 1.0 + 0.05 * (1 if math.sin((y + 0.5) * math.pi * 3) > 0 else 0)  # two lames
        return x * band, y, z * band

    return remap(v, d), f


def cuirass():
    v, f = superq(0.35, 0.45)

    def d(x, y, z):
        if z < -0.1:
            for px in (-0.22, 0.22):
                k = math.exp(-((x - px) ** 2 + (y - 0.22) ** 2) / 0.02)
                z -= 0.07 * k  # the breastplate's two plates
            z -= 0.03 * (1 - smoothstep(0.0, 0.05, abs(x))) * smoothstep(-0.4, 0.3, y)  # the centre ridge
        x *= 1.0 + 0.06 * smoothstep(-0.3, -0.5, y)  # flared at the waist
        return x, y, z

    return remap(v, d), f


def helm():
    v, f = superq(0.4, 0.35)

    def d(x, y, z):
        if y > 0.15:
            k = smoothstep(0.15, 0.5, y)
            x *= 1 - 0.18 * k
            z *= 1 - 0.18 * k  # a domed top
        if z < -0.3 and abs(x) < 0.06:
            z -= 0.04  # the ridge down the face
        return x, y, z

    return remap(v, d), f


# ── shapes made of several pieces, and the second set of roles (MeshRole attribute) ─────────
def merge(*parts):
    verts, faces = [], []
    for (v, f) in parts:
        base = len(verts)
        verts.extend([list(p) for p in v])
        faces.extend([[i + base for i in face] for face in f])
    return verts, faces


def moved(vf, dx=0.0, dy=0.0, dz=0.0, sx=1.0, sy=1.0, sz=1.0):
    v, f = vf
    return [[p[0] * sx + dx, p[1] * sy + dy, p[2] * sz + dz] for p in v], f


def turned(vf, axis, deg):
    v, f = vf
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    out = []
    for (x, y, z) in v:
        if axis == "x":
            out.append([x, y * c - z * s, y * s + z * c])
        elif axis == "y":
            out.append([x * c + z * s, y, -x * s + z * c])
        else:
            out.append([x * c - y * s, x * s + y * c, z])
    return out, f


def torus(R=0.42, r=0.08, seg=28, ring=8, axis="y"):
    verts, faces = [], []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        for j in range(ring):
            b = 2 * math.pi * j / ring
            x = (R + r * math.cos(b)) * math.cos(a)
            z = (R + r * math.cos(b)) * math.sin(a)
            y = r * math.sin(b)
            verts.append([x, y, z] if axis == "y" else ([y, x, z] if axis == "x" else [x, z, y]))
    for i in range(seg):
        for j in range(ring):
            a = i * ring + j
            b = ((i + 1) % seg) * ring + j
            c = ((i + 1) % seg) * ring + (j + 1) % ring
            d = i * ring + (j + 1) % ring
            faces.append([a, b, c, d])
    return verts, faces


def cone(base=0.5, length=1.0, seg=8, axis="y"):
    return lathe([(-0.5 * length, base), (0.5 * length, 0.0)], seg, axis)


def shield_round():
    # a domed disc, face in the Y-Z plane, thin along X (the face bulges toward -X... both sides read fine)
    prof = [(-0.5, 0.46), (-0.38, 0.5), (0.0, 0.48), (0.22, 0.36), (0.36, 0.2), (0.44, 0.1), (0.5, 0.0)]
    rim = torus(0.48, 0.03, 32, 6, "x")
    return merge(lathe(prof, 28, "x"), moved(rim, dx=-0.3))


def shield_buckler():
    prof = [(-0.5, 0.42), (-0.4, 0.5), (-0.1, 0.46), (0.05, 0.25), (0.2, 0.16), (0.42, 0.05), (0.5, 0.0)]
    return lathe(prof, 24, "x")


def shield_kite():
    def outline(u):
        z = -0.5 + u
        k = abs(z) * 2
        top = 0.5 - 0.12 * k ** 2
        bottom = -0.5 + 0.95 * k ** 1.25  # a long point at the bottom
        return z, bottom, top

    def thick(z, y, v):
        return 0.5 * (0.4 + 0.6 * (1 - (abs(z) * 2) ** 2))

    v, f = slab(outline, 26, 18, thick)  # slab: X across (here Z), Y up, thin along slab Z
    v = swap_axes(v, "zyx")
    return v, f


def shield_tower():
    def outline(u):
        z = -0.5 + u
        k = abs(z) * 2
        return z, -0.5 + 0.04 * k ** 4, 0.5 - 0.06 * k ** 4

    v, f = slab(outline, 22, 20, lambda z, y, v: 0.3)
    v = swap_axes(v, "zyx")
    return remap(v, lambda x, y, z: (x - 0.35 * (z * 2) ** 2, y, z)), f  # curved round the bearer


def blade_curved():
    def outline(u):
        z = 0.5 - u
        w = 0.5 * (1 - 0.15 * u)
        bend = 0.3 * u ** 2
        return z, -w + bend, w + bend

    def thick(z, y, v):
        # a thick spine at the top (+Y), the edge at the bottom
        return 0.5 * (0.15 + 0.85 * smoothstep(0.0, 0.85, v)) * (1 - smoothstep(0.85, 1.0, v) * 0.6)

    v, f = slab(outline, 18, 10, thick)
    return swap_axes(v, "zyx"), f


def blade_wide():
    def outline(u):
        z = 0.5 - u
        return z, -0.5, 0.5

    def thick(z, y, v):
        edge = (1 - abs(v - 0.5) * 2) ** 0.8
        fuller = 1 - 0.55 * math.exp(-((v - 0.5) ** 2) / 0.006)
        return 0.5 * edge * fuller + 0.03

    v, f = slab(outline, 6, 24, thick)
    return swap_axes(v, "zyx"), f


def axe_double():
    def outline(u):
        z = -0.5 + u
        k = abs(z) * 2
        h = 0.22 + 0.28 * k ** 1.6 + 0.05 * math.sin(k * math.pi)
        return z, -h, h

    def thick(z, y, v):
        k = abs(z) * 2
        return 0.5 * (1 - 0.85 * smoothstep(0.65, 1.0, k))

    v, f = slab(outline, 40, 12, thick)
    return swap_axes(v, "zyx"), f


def spear_leaf():
    def outline(u):
        y = -0.5 + u
        w = 0.5 * math.sin(math.pi * clamp(u * 1.1, 0, 1)) ** 0.8
        if u > 0.85:
            w *= 1 - smoothstep(0.85, 1.0, u)
        return y, -max(0.01, w), max(0.01, w)

    def thick(y, z, v):
        return 0.5 * (1 - abs(v - 0.5) * 2) ** 0.7 + 0.02

    v, f = slab(outline, 24, 10, thick)  # slab X = length (here Y), Y = width (here Z), Z thin (here X)
    return swap_axes(v, "zxy"), f


def trident_head():
    prong = lambda: lathe([(-0.5, 0.5), (0.3, 0.45), (0.5, 0.0)], 6, "y")
    centre = moved(prong(), dy=0.15, sx=0.12, sy=0.7, sz=0.12)
    left = turned(moved(prong(), dy=0.1, sx=0.1, sy=0.55, sz=0.1), "x", 0)
    left = moved(left, dz=-0.32)
    right = moved(prong(), dy=0.1, dz=0.32, sx=0.1, sy=0.55, sz=0.1)
    bar = moved(superq(0.3, 0.3, 12, 8), dy=-0.22, sx=0.14, sy=0.12, sz=0.78)
    socket = moved(lathe([(-0.5, 0.3), (0.5, 0.45)], 10, "y"), dy=-0.38, sx=0.18, sy=0.24, sz=0.18)
    return merge(centre, left, right, bar, socket)


def mace_flanged():
    core = moved(lathe([(-0.5, 0.25), (-0.3, 0.32), (0.3, 0.32), (0.5, 0.2)], 12, "y"), sx=1, sy=0.9, sz=1)
    parts = [core]
    for k in range(6):
        fl = superq(0.4, 0.4, 10, 8)
        fl = moved(fl, dx=0.3, sx=0.42, sy=0.8, sz=0.08)
        parts.append(turned(fl, "y", k * 60))
    return merge(*parts)


def orb_cage():
    return merge(torus(0.44, 0.05, 28, 6, "y"), torus(0.44, 0.05, 28, 6, "x"), torus(0.44, 0.05, 28, 6, "z"),
                 moved(superq(1.0, 1.0, 16, 10), sx=0.4, sy=0.4, sz=0.4))


def staff_crescent():
    verts, faces = [], []
    seg = 24
    for i in range(seg + 1):
        a = math.pi * (0.1 + 0.8 * i / seg)  # a crescent opening upward (+Y)
        for (r, w) in ((0.32, 0.5), (0.5, 0.5), (0.5, -0.5), (0.32, -0.5)):
            taper = 1 - 0.75 * abs(i / seg - 0.5) * 2
            rr = 0.32 + (r - 0.32) * taper if r > 0.32 else r
            verts.append([w * 0.25, -math.sin(a) * rr + 0.2, math.cos(a) * rr])
    for i in range(seg):
        for k in range(4):
            a = i * 4 + k
            b = i * 4 + (k + 1) % 4
            c = (i + 1) * 4 + (k + 1) % 4
            d = (i + 1) * 4 + k
            faces.append([a, b, c, d])
    faces.append([0, 1, 2, 3])
    n = seg * 4
    faces.append([n + 3, n + 2, n + 1, n])
    return verts, faces


def fan_blade():
    # a folding war fan, opened: ribs radiating from the rivet, a scalloped outer edge
    def outline(u):
        return u - 0.5, 0.12, 0.5  # (angle slot, inner radius, outer radius)

    def thick(a, r, v):
        rib = 0.5 + 0.5 * math.cos((a + 0.5) * math.pi * 14)  # pleats
        return 0.18 + 0.32 * rib * (1 - 0.5 * v)

    v, f = slab(outline, 42, 6, thick)

    def polar(x, y, z):
        ang = math.radians(-80 + 160 * (x + 0.5))
        r = y - 0.02 * abs(math.sin((x + 0.5) * math.pi * 14)) * (y > 0.45)
        return z, math.cos(ang) * r, math.sin(ang) * r  # thin along X, the fan in Y-Z, opening up (+Y)

    return remap(v, polar), f


def robe_skirt():
    prof = [(0.5, 0.36), (0.3, 0.4), (0.0, 0.44), (-0.3, 0.48), (-0.5, 0.5)]
    v, f = lathe(prof, 36, "y")

    def folds(x, y, z):
        a = math.atan2(z, x)
        k = 1 + 0.07 * math.sin(a * 9) * (0.5 - y)
        return x * k, y, z * k

    return remap(v, folds), f


def robe_sleeve():
    prof = [(0.5, 0.3), (0.2, 0.34), (-0.2, 0.42), (-0.5, 0.5)]
    v, f = lathe(prof, 20, "y")
    return remap(v, lambda x, y, z: (x * (1 + 0.05 * math.sin(math.atan2(z, x) * 5) * (0.5 - y)), y - (0.08 * (z + 0.5) if y < -0.3 else 0), z)), f


def pauldron_spiked():
    base = pauldron()
    spikes = [moved(cone(0.5, 1.0, 8, "y"), dx=dx, dy=0.35, sx=0.14, sy=0.45, sz=0.14) for dx in (-0.25, 0.0, 0.25)]
    return merge(base, *spikes)


def helm_winged():
    h = helm()
    wing = lambda side: moved(turned(moved(superq(0.6, 0.9, 12, 8), sx=0.06, sy=0.5, sz=0.3), "z", side * -30), dx=side * 0.62, dy=0.2, dz=0.05)
    return merge(h, wing(1), wing(-1))


def helm_horned():
    h = helm()
    horn_l = moved(turned(horn("y"), "z", 35), dx=-0.62, dy=0.35, sx=0.3, sy=0.7, sz=0.3)
    horn_r = moved(turned(horn("y"), "z", -35), dx=0.62, dy=0.35, sx=0.3, sy=0.7, sz=0.3)
    return merge(h, horn_l, horn_r)


def crown():
    band = lathe([(-0.5, 0.5), (0.0, 0.5)], 24, "y", caps=False)
    inner = lathe([(0.0, 0.44), (-0.5, 0.44)], 24, "y", caps=False)
    pts = []
    for k in range(5):
        a = 2 * math.pi * k / 5
        pts.append(moved(cone(0.5, 1.0, 4, "y"), dx=math.cos(a) * 0.46, dz=math.sin(a) * 0.46, dy=0.25, sx=0.16, sy=0.5, sz=0.16))
    return merge(band, inner, *pts)


def gauntlet():
    prof = [(-0.5, 0.3), (-0.42, 0.4), (-0.25, 0.38), (0.0, 0.36), (0.25, 0.4), (0.38, 0.5), (0.5, 0.5)]
    v, f = lathe(prof, 14, "y")
    return remap(v, lambda x, y, z: (x, y, z * (1.15 if y < -0.25 else 1.0))), f


def belt_pouch():
    body = superq(0.3, 0.35)
    flap = moved(superq(0.3, 0.3, 14, 8), dy=0.32, dz=-0.04, sx=1.02, sy=0.36, sz=1.04)
    return merge(body, flap)


def cloth_skinned():
    # a hanging cloth: thin along Z, top edge at +Y, folds across X (bones added in main)
    def outline(u):
        x = -0.5 + u
        hem = -0.5 + 0.04 * math.sin(u * math.pi * 6)
        return x, hem, 0.5

    v, f = slab(outline, 15, 12, lambda x, y, v: 0.25)
    return remap(v, lambda x, y, z: (x, y, z + 0.3 * math.sin((x + 0.5) * math.pi * 4) * (0.3 + 0.7 * (0.5 - y)))), f


def scarf_skinned():
    def outline(u):
        x = -0.5 + u
        return x, -0.5, 0.5

    v, f = slab(outline, 6, 20, lambda x, y, v: 0.3)
    return v, f


# ── the third set: monster families (elves, dwarves, insects, undead, demons, plants...) ─────
def head_elf():
    head = moved(superq(0.6, 0.62), sx=0.46, sy=0.9, sz=0.82)
    head = remap(head[0], lambda x, y, z: (x * (1 - 0.18 * smoothstep(-0.1, -0.5, y)), y, z - 0.04 * smoothstep(-0.1, -0.45, y))), head[1]

    def ear(side):
        e = lathe([(-0.5, 0.5), (0.1, 0.35), (0.5, 0.0)], 8, "x")
        e = moved(e, sx=0.62, sy=0.2, sz=0.07)
        e = turned(e, "z", 24)
        e = turned(e, "y", -20)
        if side < 0:
            e = ([[-p[0], p[1], p[2]] for p in e[0]], [list(reversed(f)) for f in e[1]])
        return moved(e, dx=side * 0.42, dy=0.12, dz=0.08)

    return merge(head, ear(1), ear(-1))


def head_dwarf():
    head = moved(superq(0.5, 0.55), dy=0.22, sx=0.92, sy=0.56, sz=0.86)
    beard_body = superq(0.85, 0.8)
    beard_body = remap(beard_body[0], lambda x, y, z: (x * (0.4 + 0.6 * (y + 0.5)), y, z)), beard_body[1]
    beard_body = moved(beard_body, dy=-0.18, dz=-0.2, sx=0.8, sy=0.62, sz=0.38)
    braids = [moved(cone(0.5, 1.0, 6, "y"), dx=dx, dy=-0.4, dz=-0.28, sx=0.1, sy=-0.22, sz=0.1) for dx in (-0.16, 0.16)]
    brow = moved(superq(0.5, 0.5, 14, 8), dy=0.16, dz=-0.36, sx=0.8, sy=0.12, sz=0.14)
    return merge(head, beard_body, brow, *braids)


def beard():
    v, f = superq(0.85, 0.8, 20, 16)

    def d(x, y, z):
        x *= 0.35 + 0.65 * (y + 0.5)
        x += 0.03 * math.sin(y * 18)
        return x, y, z

    return remap(v, d), f


def mandible():
    v, f = lathe([(-0.5, 0.5), (-0.1, 0.4), (0.3, 0.2), (0.5, 0.0)], 8, "z")
    v = remap(v, lambda x, y, z: (x + 0.35 * (0.5 - z) ** 2 * 0.0 + 0.3 * (-z + 0.5) ** 2 - 0.3, y, -z))
    return v, f


def head_insect():
    head = moved(superq(0.75, 0.7), sx=0.8, sy=0.7, sz=0.7, dz=0.08)
    eyes = [moved(superq(1.0, 1.0, 12, 8), dx=dx, dy=0.12, dz=-0.18, sx=0.28, sy=0.3, sz=0.26) for dx in (-0.3, 0.3)]
    m_r = moved(mandible(), dx=0.16, dy=-0.18, dz=-0.32, sx=0.32, sy=0.14, sz=0.36)
    m_l = moved(([[-p[0], p[1], p[2]] for p in mandible()[0]], [list(reversed(fc)) for fc in mandible()[1]]), dx=-0.16, dy=-0.18, dz=-0.32, sx=0.32, sy=0.14, sz=0.36)
    return merge(head, m_r, m_l, *eyes)


def antenna():
    stalk = lathe([(-0.5, 0.5), (0.3, 0.3), (0.42, 0.25)], 6, "y")
    stalk = remap(stalk[0], lambda x, y, z: (x * 0.3, y * 0.9, z * 0.3 + 0.35 * (y + 0.5) ** 2)), stalk[1]
    knob = moved(superq(1.0, 1.0, 10, 6), dy=0.42, dz=0.33, sx=0.22, sy=0.16, sz=0.22)
    return merge(stalk, knob)


def thorax_insect():
    v, f = superq(0.7, 0.7, 24, 16)
    return remap(v, lambda x, y, z: (x * (1 - 0.08 * (0.5 + 0.5 * math.cos(z * math.pi * 6))), y * (1 - 0.08 * (0.5 + 0.5 * math.cos(z * math.pi * 6))), z)), f


def abdomen_insect():
    prof = []
    for i in range(17):
        t = -0.5 + i / 16
        r = 0.5 * math.sin(math.pi * clamp((t + 0.5) * 1.05, 0, 1)) ** 0.6
        r *= 1 - 0.06 * (0.5 + 0.5 * math.cos(i * math.pi))  # segment bands
        prof.append((t, max(0.02, r)))
    return lathe(prof, 16, "z")


def pincer():
    palm = moved(superq(0.6, 0.6), dz=0.25, sx=0.62, sy=0.72, sz=0.5)

    def jaw(upper):
        prof = [(-0.5, 0.5), (-0.1, 0.42), (0.25, 0.25), (0.5, 0.0)]
        v, f = lathe(prof, 8, "z")
        sgn = 1 if upper else -1

        def curl(x, y, z):
            k = (0.5 - z)  # 0 at the root (+Z) .. 1 at the tip (-Z)
            return x, y + sgn * (0.35 * math.sin(k * math.pi * 0.9)) - sgn * 0.25 * k, -z
        v = remap(v, curl)
        return moved((v, f), dy=sgn * 0.14, dz=-0.18, sx=0.42 if upper else 0.34, sy=0.36 if upper else 0.28, sz=0.75 if upper else 0.6)

    return merge(palm, jaw(True), jaw(False))


def stinger():
    bulb = moved(superq(0.9, 0.9), dy=-0.2, dz=0.15, sx=0.6, sy=0.55, sz=0.6)
    barb = moved(horn("y"), dy=0.15, dz=-0.05, sx=0.4, sy=0.7, sz=0.4)
    return merge(bulb, barb)


def skull():
    cranium = moved(superq(0.75, 0.8), dy=0.12, sx=0.86, sy=0.76, sz=0.9)

    def sockets(x, y, z):
        for ex in (-0.2, 0.2):
            d2 = (x - ex) ** 2 + (y - 0.02) ** 2
            if z < -0.2 and d2 < 0.03:
                z += 0.16 * (1 - d2 / 0.03)
        if z < -0.25 and abs(x) < 0.06 and -0.18 < y < -0.06:
            z += 0.08  # the nose
        return x, y, z

    cranium = remap(cranium[0], sockets), cranium[1]
    jaw = moved(superq(0.5, 0.6, 16, 10), dy=-0.33, dz=-0.06, sx=0.62, sy=0.28, sz=0.68)
    teeth = [moved(superq(0.4, 0.4, 6, 4), dx=-0.2 + k * 0.08, dy=-0.2, dz=-0.38, sx=0.05, sy=0.08, sz=0.05) for k in range(6)]
    return merge(cranium, jaw, *teeth)


def ribcage():
    spine = moved(lathe([(-0.5, 0.5), (0.5, 0.5)], 8, "y"), dz=0.38, sx=0.12, sy=1.0, sz=0.12)
    parts = [spine]
    for k in range(5):
        y = 0.35 - k * 0.16
        rib = torus(0.42 - abs(k - 1.5) * 0.03, 0.035, 24, 5, "y")
        rib = remap(rib[0], lambda x, yy, z: (x, yy, z * 0.9)), rib[1]
        parts.append(moved(rib, dy=y))
    sternum = moved(superq(0.4, 0.4, 8, 6), dy=0.05, dz=-0.38, sx=0.12, sy=0.6, sz=0.08)
    parts.append(sternum)
    return merge(*parts)


def bone_limb():
    prof = [(-0.5, 0.3), (-0.46, 0.5), (-0.38, 0.48), (-0.28, 0.22), (0.28, 0.2), (0.38, 0.46), (0.46, 0.5), (0.5, 0.3)]
    v, f = lathe(prof, 10, "y")
    return remap(v, lambda x, y, z: (x * (1.15 if abs(y) > 0.38 else 1.0), y, z)), f


def tentacle():
    prof = []
    for i in range(16):
        t = 0.5 - i / 15
        prof.append((t, 0.5 * (0.15 + 0.85 * (t + 0.5) ** 0.8)))
    v, f = lathe(prof, 10, "y")
    return remap(v, lambda x, y, z: (x + 0.25 * (0.5 - y) ** 2, y, z + 0.08 * math.sin((0.5 - y) * 7))), f


def shell_dome():
    v, f = superq(0.55, 0.6, 26, 18)

    def d(x, y, z):
        if y < -0.15:
            y = -0.15 + (y + 0.15) * 0.25
        k = 1 + 0.04 * (abs(math.sin(x * 9)) + abs(math.sin(z * 9))) * smoothstep(-0.15, 0.4, y)  # plates
        return x * k, y, z * k

    return remap(v, d), f


def wing_feather(right=True):
    def outline(u):
        x = -0.5 + u
        front = -0.5 + 0.12 * u
        span = 1.0 - 0.55 * u ** 1.2
        feathers = 0.12 * abs(math.sin(u * math.pi * 9))  # feather tips along the trailing edge
        return x, front, front + span - feathers

    def thick(x, z, v):
        return 0.2 + 0.3 * (1 - smoothstep(0.0, 0.3, v))

    v, f = slab(outline, 54, 8, thick)
    v = swap_axes(v, "xzy")
    if not right:
        v = [[-p[0], p[1], p[2]] for p in v]
        f = [list(reversed(fc)) for fc in f]
    return v, f


def wing_insect(right=True):
    def outline(u):
        x = -0.5 + u
        w = 0.5 * math.sin(math.pi * clamp(u * 1.02, 0, 1)) ** 0.7
        return x, -w, w

    def thick(x, z, v):
        vein = max(0.0, 1 - abs(math.sin((v - 0.5) * math.pi * 5)) * 8) + max(0.0, 1 - abs(math.sin((x + 0.5) * math.pi * 6)) * 10)
        return 0.12 + 0.25 * min(1.0, vein)

    v, f = slab(outline, 40, 12, thick)
    v = swap_axes(v, "xzy")
    if not right:
        v = [[-p[0], p[1], p[2]] for p in v]
        f = [list(reversed(fc)) for fc in f]
    return v, f


def fin():
    def outline(u):
        z = -0.5 + u
        top = -0.5 + 1.0 * math.sin(math.pi * u * 0.9) ** 0.6 * (1 - 0.3 * u)
        return z, -0.5, max(-0.45, top)

    def thick(z, y, v):
        return 0.5 * (1 - v * 0.8) * (0.6 + 0.4 * abs(math.sin((z + 0.5) * math.pi * 5)))

    v, f = slab(outline, 26, 10, thick)
    return swap_axes(v, "zyx"), f


def maw():
    v, f = superq(0.65, 0.7, 28, 18)

    def d(x, y, z):
        if z < -0.15 and abs(y) < 0.12 * (1 + (-z - 0.15) * 3):
            # the mouth: a deep slot at the front
            z += 0.35 * smoothstep(-0.15, -0.5, z) * (1 - abs(y) / 0.3)
        return x, y, z

    v = remap(v, d)
    teeth = []
    for k in range(7):
        x = -0.3 + k * 0.1
        teeth.append(moved(cone(0.5, 1.0, 4, "y"), dx=x, dy=0.06, dz=-0.38, sx=0.06, sy=-0.14, sz=0.06))
        teeth.append(moved(cone(0.5, 1.0, 4, "y"), dx=x + 0.05, dy=-0.06, dz=-0.38, sx=0.06, sy=0.14, sz=0.06))
    return merge((v, f), *teeth)


def mane():
    v, f = torus(0.36, 0.16, 36, 10, "y")

    def fluff(x, y, z):
        a = math.atan2(z, x)
        k = 1 + 0.18 * max(0.0, math.sin(a * 11)) + 0.08 * math.sin(a * 5 + y * 20)
        return x * k, y * (1 + 0.6 * max(0, -z)), z * k

    return remap(v, fluff), f


def hoof_leg():
    leg = lathe([(0.5, 0.4), (0.3, 0.46), (0.0, 0.32), (-0.25, 0.24), (-0.32, 0.28)], 12, "y")
    hoof = moved(lathe([(-0.5, 0.45), (-0.32, 0.4)], 12, "y"), dz=-0.02)
    return merge(leg, hoof)


def trunk_bark():
    prof = [(-0.5, 0.5), (-0.38, 0.4), (0.0, 0.36), (0.3, 0.38), (0.5, 0.32)]
    v, f = lathe(prof, 28, "y")

    def bark(x, y, z):
        a = math.atan2(z, x)
        k = 1 + 0.07 * math.cos(a * 12 + y * 3) + 0.05 * math.sin(y * 17 + a * 3)
        return x * k, y, z * k

    return remap(v, bark), f


def leaf_crown():
    rng = [(0.0, 0.1, 0.0, 0.62), (-0.28, -0.05, 0.1, 0.45), (0.3, -0.02, -0.08, 0.48), (0.05, -0.1, -0.3, 0.42), (-0.05, 0.0, 0.3, 0.45), (0.0, 0.3, 0.05, 0.4)]
    blobs = []
    for i, (x, y, z, r) in enumerate(rng):
        b = superq(0.95, 0.95, 16, 10)
        b = rocky(b[0], 0.08, 8, i * 1.7), b[1]
        blobs.append(moved(b, dx=x, dy=y, dz=z, sx=r, sy=r * 0.8, sz=r))
    return merge(*blobs)


def root_leg():
    main = lathe([(0.5, 0.45), (0.0, 0.36), (-0.3, 0.3), (-0.4, 0.2)], 10, "y")
    main = remap(main[0], lambda x, y, z: (x + 0.05 * math.sin(y * 9), y, z + 0.05 * math.cos(y * 7))), main[1]
    roots = []
    for k in range(3):
        a = math.radians(k * 120 + 20)
        r = moved(cone(0.5, 1.0, 6, "y"), dx=math.cos(a) * 0.22, dy=-0.38, dz=math.sin(a) * 0.22, sx=0.14, sy=-0.24, sz=0.14)
        r = remap(r[0], lambda x, y, z, a=a: (x + math.cos(a) * 0.25 * max(0, -y - 0.3), y, z + math.sin(a) * 0.25 * max(0, -y - 0.3))), r[1]
        roots.append(r)
    return merge(main, *roots)


def flame_core():
    prof = []
    for i in range(20):
        t = -0.5 + i / 19
        u = t + 0.5  # 0 at the bottom .. 1 at the tip
        r = 0.5 * math.sin(math.pi * min(1.0, u * 2.4)) ** 0.5 if u < 0.21 else 0.5 * (1 - (u - 0.21) / 0.79) ** 1.15
        prof.append((t, max(0.01, r)))
    v, f = lathe(prof, 18, "y")

    def lick(x, y, z):
        a = math.atan2(z, x)
        k = 1 + 0.22 * math.sin(a * 5 + y * 8) * smoothstep(-0.2, 0.5, y)
        tw = y * 2.2  # it twists as it rises
        c, s = math.cos(tw), math.sin(tw)
        x, z = x * k, z * k
        return x * c - z * s, y, x * s + z * c

    return remap(v, lick), f


def crystal_cluster():
    parts = []
    for i, (dx, dz, h, tilt, yaw) in enumerate(((0, 0, 1.0, 0, 0), (-0.28, 0.1, 0.65, -22, 30), (0.3, -0.05, 0.7, 20, -20), (0.05, 0.3, 0.55, 18, 80), (-0.12, -0.3, 0.5, -15, -60))):
        c = moved(crystal("y"), sx=0.28, sy=h, sz=0.28, dy=-0.5 + h / 2)
        c = turned(c, "z", tilt)
        c = turned(c, "y", yaw)
        parts.append(moved(c, dx=dx, dz=dz))
    return merge(*parts)


def head_demon():
    h = head_biped()
    horns = []
    for side in (-1, 1):
        hv, hf = horn("y")
        hv = [[p[0] * side, p[1], p[2]] for p in hv]
        if side < 0:
            hf = [list(reversed(fc)) for fc in hf]
        hv, hf = turned((hv, hf), "z", -35 * side)
        horns.append(moved((hv, hf), dx=side * 0.42, dy=0.5, dz=0.05, sx=0.32, sy=0.7, sz=0.32))
    fangs = [moved(cone(0.5, 1.0, 5, "y"), dx=dx, dy=-0.28, dz=-0.42, sx=0.07, sy=-0.16, sz=0.07) for dx in (-0.12, 0.12)]
    return merge(h, *horns, *fangs)


def head_beast_maned():
    h = moved(head_beast(), dz=-0.1, sx=0.8, sy=0.8, sz=0.8)
    m = moved(mane(), dz=0.18, sx=1.0, sy=1.2, sz=0.7)
    m = turned(m, "x", 80)
    return merge(h, m)


# ── the fourth set: R6 characters (Hunter/R6Rig): bodies, fists, shoes, clothes, hair ─────────
# Modelled at the part's real size (studs) and fitted to its box. The six body parts keep their
# Motor6Ds: each mesh is welded to its part, so a body animates as R6 always has. The joints:
#   shoulder: the arm turns about X through (0, 0.5, 0) of the arm. Its top is a surface of
#     revolution about that axis, so a swinging arm turns into itself: no gap, nothing pokes.
#   hip: the leg turns about X through its top centre; the hips piece (a kit-only part on the
#     torso) wraps the tops of both legs, so a stride never opens a gap at the hip.
def spow(c, e):
    return math.copysign(abs(c) ** e, c)


def cubic(keys, t):
    """Catmull-Rom through keys [(t, (v...)), ...] (sorted by t): a smooth profile."""
    if t <= keys[0][0]:
        return keys[0][1]
    if t >= keys[-1][0]:
        return keys[-1][1]
    for i in range(len(keys) - 1):
        t0, t1 = keys[i][0], keys[i + 1][0]
        if t0 <= t <= t1:
            p1, p2 = keys[i][1], keys[i + 1][1]
            p0 = keys[i - 1][1] if i > 0 else p1
            p3 = keys[i + 2][1] if i + 2 < len(keys) else p2
            u = (t - t0) / max(1e-9, t1 - t0)
            u2, u3 = u * u, u * u * u
            return tuple(0.5 * (2 * b + (-a + c) * u + (2 * a - 5 * b + 4 * c - d) * u2 + (-a + 3 * b - 3 * c + d) * u3)
                         for a, b, c, d in zip(p0, p1, p2, p3))
    return keys[-1][1]


def se_ring(y, xl, xr, zf, zb, nf=3.0, nb=3.0, seg=24, cx=0.0, cz=0.0, ny=None):
    """A superellipse ring at height y: extents to -X (xl), +X (xr), forward -Z (zf), back +Z (zb);
    the front half squared by nf, the back by nb (2 is an ellipse, 4+ a rounded square)."""
    pts = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        c, s = math.cos(a), math.sin(a)
        e = 2.0 / (nb if s > 0 else nf)
        x = cx + (xr if c >= 0 else xl) * spow(c, e)
        z = cz + (zb if s > 0 else zf) * spow(s, e)
        pts.append([x, y, z])
    return pts


def loft(rings, cap0=True, cap1=True, closed=True):
    """Rings of equal size, bottom to top, joined by quads; the ends capped with a fan."""
    verts, faces = [], []
    n = len(rings[0])
    for r in rings:
        verts.extend([list(p) for p in r])
    span = n if closed else n - 1
    for j in range(len(rings) - 1):
        for i in range(span):
            a, b = j * n + i, j * n + (i + 1) % n
            c, d = (j + 1) * n + (i + 1) % n, (j + 1) * n + i
            faces.append([a, b, c, d])
    for cap, j in ((cap0, 0), (cap1, len(rings) - 1)):
        if cap:
            ring = rings[j]
            cx = sum(p[0] for p in ring) / n
            cy = sum(p[1] for p in ring) / n
            cz = sum(p[2] for p in ring) / n
            ci = len(verts)
            verts.append([cx, cy, cz])
            for i in range(span):
                faces.append([ci, j * n + i, j * n + (i + 1) % n])
    return verts, faces


def rbox(hx, hy, hz, r, k=2, support=True):
    # (support: True, False, or the axes that get a support row, e.g. "xy")
    """A rounded box (half extents hx, hy, hz): flat faces, edges rounded with radii
    r = (rx-, rx+, ry-, ry+, rz-, rz+) (or one number), k segments per half bevel, and a support
    row where each flat face starts so its shading stays flat."""
    if not isinstance(r, (tuple, list)):
        r = (r,) * 6
    rads = [(min(r[0], hx * 0.98), min(r[1], hx * 0.98)), (min(r[2], hy * 0.98), min(r[3], hy * 0.98)), (min(r[4], hz * 0.98), min(r[5], hz * 0.98))]
    half = (hx, hy, hz)

    def coords(ax):
        h = half[ax]
        rn, rp = rads[ax]
        out = []
        for i in range(k + 1):  # the bevel's half on this face: angle 0..45 degrees
            t = math.tan(math.radians(45.0 * (k - i) / k))
            out.append(-h + rn - rn * t)
        lo, hi = -h + rn, h - rp
        if (support is True or (isinstance(support, str) and "xyz"[ax] in support)) and hi - lo > 0.02:
            s = min(0.18 * (hi - lo), 0.12 * max(rn, rp) + 0.01)
            out += [lo + s, hi - s]
        for i in range(k + 1):
            t = math.tan(math.radians(45.0 * i / k))
            out.append(h - rp + rp * t)
        # (no repeats)
        dedup = [out[0]]
        for v in out[1:]:
            if v > dedup[-1] + 1e-7:
                dedup.append(v)
        return dedup

    cs = [coords(0), coords(1), coords(2)]
    verts, faces = [], []

    def mapped(p):
        q = [0, 0, 0]
        d = [0, 0, 0]
        for a in range(3):
            lo = -half[a] + rads[a][0]
            hi = half[a] - rads[a][1]
            q[a] = clamp(p[a], lo, hi)
            rr = rads[a][1] if p[a] > hi else rads[a][0]
            d[a] = (p[a] - q[a]) / max(rr, 1e-6)
        ln = math.sqrt(d[0] ** 2 + d[1] ** 2 + d[2] ** 2) or 1.0
        out = []
        for a in range(3):
            rr = rads[a][1] if d[a] > 0 else rads[a][0]
            out.append(q[a] + d[a] / ln * rr)
        return out

    for ax in range(3):
        u, v = [a for a in range(3) if a != ax]
        for sgn in (-1, 1):
            base = len(verts)
            cu, cv = cs[u], cs[v]
            for i, pu in enumerate(cu):
                for j, pv in enumerate(cv):
                    p = [0, 0, 0]
                    p[ax] = sgn * half[ax]
                    p[u] = pu
                    p[v] = pv
                    verts.append(mapped(p))
            nv = len(cv)
            for i in range(len(cu) - 1):
                for j in range(nv - 1):
                    a = base + i * nv + j
                    faces.append([a, a + nv, a + nv + 1, a + 1] if sgn > 0 else [a, a + 1, a + nv + 1, a + nv])
    return verts, faces


def sweep_tube(path, radius, seg=6, cap0=True, cap1=True, up=(0, 0, 1)):
    """A round tube along a polyline `path` [(x, y, z)], radius a number or a function of the
    path fraction; frames by parallel transport from `up`."""
    pts = [Vector(p) for p in path]
    n = len(pts)
    rings = []
    prev_side = None
    for i, p in enumerate(pts):
        t = (pts[min(n - 1, i + 1)] - pts[max(0, i - 1)]).normalized()
        if prev_side is None:
            side = t.cross(Vector(up))
            if side.length < 1e-4:
                side = t.cross(Vector((1, 0, 0)))
        else:
            side = prev_side - t * prev_side.dot(t)
        side.normalize()
        prev_side = side
        other = t.cross(side).normalized()
        rr = radius(i / (n - 1)) if callable(radius) else radius
        ring = []
        for k in range(seg):
            a = 2 * math.pi * k / seg
            q = p + (side * math.cos(a) + other * math.sin(a)) * rr
            ring.append([q.x, q.y, q.z])
        rings.append(ring)
    return loft(rings, cap0, cap1)


def mirror_x(vf):
    v, f = vf
    return [[-p[0], p[1], p[2]] for p in v], [list(reversed(face)) for face in f]


# ── the body ──
def body_arm(right=True):
    """An R6 arm (1 x 2 x 1): a shoulder that is a surface of revolution about the shoulder joint
    (X through y 0.5), a deltoid, an upper arm, an elbow at the back, a forearm and a wrist that
    goes into the fist. Modelled as the right arm (+X outside); the left is its mirror."""
    seg = 20
    keys = [  # y: (half width, front, back, squareness inside, outside, x centre)
        (-1.0, (0.23, 0.24, 0.24, 2.3, 2.3, 0.0)),
        (-0.88, (0.27, 0.28, 0.28, 2.4, 2.4, 0.0)),
        (-0.74, (0.32, 0.33, 0.33, 2.5, 2.5, 0.0)),
        (-0.6, (0.36, 0.36, 0.365, 2.6, 2.6, 0.0)),
        (-0.42, (0.4, 0.395, 0.4, 2.8, 2.7, 0.0)),
        (-0.24, (0.385, 0.375, 0.42, 2.8, 2.7, 0.0)),
        (-0.08, (0.39, 0.385, 0.41, 2.9, 2.7, 0.0)),
        (0.12, (0.43, 0.45, 0.42, 3.1, 2.6, 0.0)),
        (0.32, (0.48, 0.485, 0.47, 3.5, 2.5, 0.0)),
        (0.5, (0.5, 0.5, 0.5, 3.9, 2.5, 0.0)),
    ]

    def ring_at(y):
        w, zf, zb, n_in, n_out, cx = cubic(keys, y)
        pts = []
        for i in range(seg):
            a = 2 * math.pi * i / seg
            c, s = math.cos(a), math.sin(a)
            e = 2.0 / (n_out if c >= 0 else n_in)
            x = cx + w * spow(c, e)
            z = (zb if s > 0 else zf) * spow(s, e)
            pts.append([x, y, z])
        return pts

    rings = [ring_at(y) for y in (-1.0, -0.92, -0.8, -0.66, -0.52, -0.38, -0.24, -0.1, 0.04, 0.2, 0.36, 0.5)]
    top = rings[-1]
    # the shoulder: every point of the top ring turned about the joint axis up over the top
    for k in range(1, 6):
        th = math.radians(90.0 * k / 6)
        ring = []
        for (x, y, z) in top:
            r = abs(z)
            ring.append([x, 0.5 + r * math.sin(th), math.copysign(r * math.cos(th), z) if abs(z) > 1e-9 else 0.0])
        rings.append(ring)
    ridge = []
    for (x, y, z) in top:
        ridge.append([x, 0.5 + abs(z), 0.0])
    rings.append(ridge)
    v, f = loft(rings, True, False)
    if not right:
        v, f = mirror_x((v, f))
    return v, f


def body_leg(right=True):
    """An R6 leg (1 x 2 x 1): a hip that goes under the hips piece, a thigh, a knee cap, a calf, an
    ankle and a trouser hem over the shoe. The right leg (+X outside); the left is its mirror."""
    seg = 20
    keys = [  # y: (half width, front, back, squareness inside, outside)
        (-1.0, (0.36, 0.35, 0.35, 2.8, 2.8)),
        (-0.97, (0.42, 0.42, 0.41, 3.0, 2.9)),
        (-0.88, (0.43, 0.43, 0.42, 3.0, 2.9)),
        (-0.76, (0.41, 0.4, 0.39, 3.0, 2.8)),
        (-0.55, (0.43, 0.41, 0.44, 3.1, 2.8)),
        (-0.32, (0.455, 0.43, 0.5, 3.2, 2.8)),
        (-0.12, (0.45, 0.47, 0.44, 3.3, 2.9)),
        (-0.02, (0.455, 0.495, 0.43, 3.4, 2.9)),
        (0.12, (0.46, 0.465, 0.445, 3.6, 3.0)),
        (0.45, (0.49, 0.5, 0.48, 4.0, 3.1)),
        (0.75, (0.5, 0.5, 0.5, 4.3, 3.3)),
        (0.9, (0.5, 0.47, 0.47, 4.4, 3.3)),
        (0.97, (0.48, 0.38, 0.38, 4.2, 3.0)),
        (1.0, (0.44, 0.24, 0.24, 3.6, 2.8)),
    ]
    rings = []
    for y in (-1.0, -0.98, -0.92, -0.8, -0.62, -0.44, -0.28, -0.14, -0.02, 0.12, 0.3, 0.5, 0.75, 0.92, 1.0):
        w, zf, zb, n_in, n_out = cubic(keys, y)
        pts = []
        for i in range(seg):
            a = 2 * math.pi * i / seg
            c, s = math.cos(a), math.sin(a)
            e = 2.0 / (n_out if c >= 0 else n_in)
            pts.append([w * spow(c, e), y, (zb if s > 0 else zf) * spow(s, e)])
        rings.append(pts)
    v, f = loft(rings, True, True)
    if not right:
        v, f = mirror_x((v, f))
    return v, f


def body_hips():
    """The hips (a kit-only part on the torso, 2.06 x 0.5 x 1.06 at the torso's bottom): the seat
    of the trousers over the tops of both legs, so a stride never shows the hip joints."""
    keys = [(-0.25, (0.97, 0.485, 0.49, 4.0)), (-0.22, (1.02, 0.52, 0.525, 4.2)), (-0.1, (1.03, 0.53, 0.53, 4.4)),
            (0.1, (1.025, 0.52, 0.52, 4.4)), (0.25, (1.0, 0.5, 0.5, 4.4))]
    rings = []
    for y in (-0.25, -0.23, -0.17, -0.06, 0.08, 0.25):
        w, zf, zb, n = cubic(keys, y)
        rings.append(se_ring(y, w, w, zf, zb, n, n, seg=24))
    v, f = loft(rings, True, True)

    def d(x, y, z):
        # (between the legs the seat rises a little: the crotch)
        if y < -0.1:
            lift = 0.09 * math.exp(-(x / 0.16) ** 2) * smoothstep(-0.1, -0.25, y)
            y += lift
        return x, y, z

    return remap(v, d), f


# the fist: its grip hole runs along Z (front to back) through FIST_HOLE (a fraction of its box
# from the box's centre, R6Rig puts a weapon's grip there) and the wrist is at the top
FIST_HOLE = None


def hand(right=True):
    """A closed fist (fingers together, a thumb over them), made around a grip hole along Z at the
    origin (radius 0.1, a weapon's grip). The back of the hand is +X (outside), the palm -X,
    the thumb at the front (-Z), the wrist at the top. Modelled as the right hand."""
    parts = []
    # the back of the hand and the palm (metacarpals), from the knuckles up to the wrist
    blk = rbox(0.19, 0.17, 0.34, (0.12, 0.13, 0.1, 0.12, 0.14, 0.14), k=1, support=False)
    blk = remap(blk[0], lambda x, y, z: (x * (1 - 0.18 * smoothstep(-0.1, 0.17, y)), y, z * (1 - 0.16 * smoothstep(-0.05, 0.17, y)))), blk[1]
    parts.append(moved(blk, dx=0.19, dy=0.17))
    # the wrist: up into the forearm
    parts.append(moved(lathe([(-0.5, 0.42), (0.0, 0.46), (0.5, 0.48)], 10, "y"), dx=0.12, dy=0.38, sx=0.4, sy=0.2, sz=0.52))
    # the palm closed round the grip (a weapon's grip fills it; with none the fist is shut)
    parts.append(moved(lathe([(-0.5, 0.75), (-0.42, 1.0), (0.42, 1.0), (0.5, 0.75)], 8, "z"), dx=0.0, sx=0.25, sy=0.25, sz=0.6))
    # four fingers curled round the grip: knuckle (outside, +X), under, up the palm side
    for k, (z, scale) in enumerate(((-0.255, 1.05), (-0.085, 1.03), (0.085, 0.99), (0.245, 0.92))):
        R = 0.205 * scale
        path = []
        for i in range(6):
            a = math.radians(-12 + 214 * i / 5)
            path.append((R * math.cos(a) + 0.03, -R * math.sin(a) - 0.01, z * (1 + 0.03 * math.sin(a))))
        rad = lambda t, s=scale: (0.1 - 0.01 * t) * s
        parts.append(sweep_tube(path, rad, seg=6, up=(0, 0, 1)))
    # the thumb: from the heel of the palm at the front, down across the front of the fingers
    tpath = [(0.08, 0.27, -0.3), (-0.04, 0.2, -0.37), (-0.12, 0.09, -0.4), (-0.15, -0.02, -0.39), (-0.12, -0.11, -0.36)]
    parts.append(sweep_tube(tpath, lambda t: 0.105 - 0.02 * t, seg=6, up=(0, 0, 1)))
    v, f = merge(*parts)
    if not right:
        v, f = mirror_x((v, f))
    return v, f


def fist_hole():
    """Where the grip hole and the wrist are in the fist's box, as fractions of its size from its
    centre (R6Rig places the kit-only fist with these)."""
    v, _ = hand(True)
    lo = [min(p[k] for p in v) for k in range(3)]
    hi = [max(p[k] for p in v) for k in range(3)]
    size = [hi[k] - lo[k] for k in range(3)]
    centre = [(hi[k] + lo[k]) / 2 for k in range(3)]
    return {"size": size, "hole": [(0 - centre[k]) / size[k] for k in range(3)]}


def shoe_profile(low=False, toe=0.0):
    """A shoe along Z (toe at -Z): (z, half width, top height) keys; heights for a 0.36-tall box
    (a low shoe is squashed into its own)."""
    keys = [
        (-0.58, (0.2, -0.105)), (-0.53, (0.37, -0.04)), (-0.42, (0.47, 0.01)), (-0.26, (0.5, 0.045)),
        (-0.1, (0.49, 0.1)), (0.04, (0.475, 0.165)), (0.18, (0.5, 0.18)), (0.36, (0.515, 0.18)),
        (0.5, (0.48, 0.16)), (0.565, (0.36, 0.1)), (0.58, (0.2, 0.04)),
    ]
    return keys


def shoe_mesh(keys, bottom=-0.18, seg=16, zs=None, top_n=2.4, bot_n=7.0, flat_top=None):
    zs = zs or [-0.58, -0.555, -0.51, -0.44, -0.34, -0.2, -0.04, 0.12, 0.28, 0.42, 0.51, 0.56, 0.58]
    rings = []
    for z in zs:
        w, top = cubic(keys, z)
        yc = (top + bottom) / 2
        hh = max(0.01, (top - bottom) / 2)
        pts = []
        for i in range(seg):
            a = 2 * math.pi * i / seg
            c, s = math.cos(a), math.sin(a)
            e = 2.0 / (top_n if s > 0 else bot_n)
            pts.append([w * spow(c, e), yc + hh * spow(s, e), z])
        rings.append(pts)
    return loft(rings, True, True)


def shoe():
    """A shoe (sneaker, dress shoe: the Shoe part, about 1.04 x 0.36 x 1.16): a sole, a toe box, a
    vamp rising to the laces, a collar round the ankle and a heel."""
    v, f = shoe_mesh(shoe_profile())

    def d(x, y, z):
        # the sole's edge: a small lip all round, and the toe spring
        if y < -0.12:
            x *= 1.0 + 0.025 * smoothstep(-0.12, -0.15, y)
        if z < -0.35 and y < -0.1:
            y += 0.03 * smoothstep(-0.35, -0.58, z)
        # the collar dips a little at the ankle's sides
        if y > 0.15 and z > 0.0:
            y -= 0.025 * smoothstep(0.3, 0.5, abs(x)) * smoothstep(0.0, 0.2, z)
        return x, y, z

    return remap(v, d), f


def shoe_low():
    """A low shoe (loafer, sandal, clog: a Shoe part 0.16 tall): the sole and a low vamp."""
    keys = [(-0.58, (0.2, -0.13)), (-0.52, (0.38, -0.08)), (-0.4, (0.47, -0.05)), (-0.2, (0.5, -0.03)), (0.0, (0.48, -0.02)),
            (0.25, (0.5, -0.02)), (0.45, (0.49, -0.03)), (0.55, (0.4, -0.06)), (0.58, (0.22, -0.1))]
    return shoe_mesh(keys, bottom=-0.18, top_n=2.2, bot_n=6.0)


def boot_mesh(shaft_top, foot_h=0.36, total=0.7, flare=0.04):
    """A boot: the shoe below and a shaft round the leg up to the top (the box: 1.04 x total x
    1.16, the leg's centre at z +0.06 of it)."""
    half = total / 2
    sole = -half
    # the foot (a shoe whose collar is hidden in the shaft)
    keys = [(z, (w, sole + (t + 0.18) * (foot_h / 0.36))) for (z, (w, t)) in shoe_profile()]
    foot = shoe_mesh(keys, bottom=sole)
    # the shaft
    rings = []
    ys = [sole + foot_h * 0.4, sole + foot_h * 0.8, sole + foot_h + 0.05]
    span = half - ys[-1]
    ys += [ys[-1] + span * f for f in (0.3, 0.6, 0.85, 0.93, 1.0)]
    for y in ys:
        t = (y - ys[0]) / (half - ys[0])
        w = 0.46 + 0.02 * t + flare * smoothstep(0.8, 1.0, t)
        d = 0.47 + 0.02 * t + flare * smoothstep(0.8, 1.0, t)
        rings.append(se_ring(y, w, w, d, d, 3.4, 3.2, seg=16, cz=0.06))
    # (the rim turns over at the top)
    top = rings[-1]
    rings.append([[p[0] * 0.92, half, (p[2] - 0.06) * 0.92 + 0.06] for p in top])
    shaft = loft(rings, False, True)
    return merge(foot, shaft)


def boot():
    """A boot to mid-calf (the Boot part: 1.04 x 0.7 x 1.16): a stitched shaft, a toe and a heel."""
    return boot_mesh(0.35, foot_h=0.36, total=0.7)


def boot_tall():
    """A riding boot to the knee (1.08 x 1.08 x 1.2), its top flared."""
    return boot_mesh(0.54, foot_h=0.34, total=1.08, flare=0.05)


# ── clothes on the R6 body ──
# Most clothing wraps a limb or the torso, whose cross-sections are rounded squares: a band, a
# cuff, a sleeve, a collar or a mantle is a cross-section profile swept round a superellipse, so
# it hugs the body at any size its part has.
def sweep_ring(prof, n=3.3, seg=28, axis="y", wobble=None):
    """Sweep a closed cross-section `prof` [(k, y)] (k scales the outline: 1 is the box's edge)
    round a superellipse of squareness n in the X-Z plane (axis "x": round the Y-Z plane, the
    ring's hole along X). wobble(a, k, y) -> extra k (folds, pleats)."""
    verts, faces = [], []
    m = len(prof)
    for i in range(seg):
        a = 2 * math.pi * i / seg
        c, s = math.cos(a), math.sin(a)
        e = 2.0 / n
        px, pz = 0.5 * spow(c, e), 0.5 * spow(s, e)
        for (k, y) in prof:
            kk = k + (wobble(a, k, y) if wobble else 0.0)
            verts.append([px * kk, y, pz * kk])
    for i in range(seg):
        for j in range(m):
            a = i * m + j
            b = i * m + (j + 1) % m
            c2 = ((i + 1) % seg) * m + (j + 1) % m
            d = ((i + 1) % seg) * m + j
            faces.append([a, b, c2, d])
    if axis == "x":
        verts = swap_axes(verts, "yxz")
    return verts, faces


def band():
    """A cuff, a wrap, a strap round a limb, a belt, a bracelet, a headband: a soft flat band."""
    # (light: a character can wear twenty of them, wraps and straps and cuffs)
    prof = [(0.92, 0.5), (0.985, 0.36), (1.0, 0.0), (0.985, -0.36), (0.92, -0.5), (0.7, -0.5), (0.7, 0.5)]
    return sweep_ring(prof, 3.3, 16)


def band_cord():
    """A cord, a lace or a chain round the body, a quilting line: a round tube in a ring."""
    prof = []
    for i in range(6):
        t = 2 * math.pi * i / 6
        prof.append((0.92 + 0.08 * math.cos(t), 0.5 * math.sin(t)))
    return sweep_ring(prof, 3.3, 20)


def band_wide():
    """A broad band (lamellae, faulds, a sash, a colour block): a flat face that leans out a little
    to its lower edge, which is rolled, like a lame of armour or a wrapped sash."""
    prof = [(0.88, 0.5), (0.95, 0.4), (0.97, 0.0), (1.0, -0.42), (0.93, -0.5), (0.76, -0.5), (0.74, 0.5)]
    return sweep_ring(prof, 3.4, 18)


def band_flare():
    """A hem or a cuff that flares at its lower edge (a robe's hem, a sleeve's trim, a boot's top)."""
    prof = [(0.86, 0.5), (0.92, 0.2), (0.97, -0.2), (1.0, -0.4), (0.95, -0.5), (0.8, -0.5), (0.74, 0.5)]
    return sweep_ring(prof, 3.3, 18)


def band_roll():
    """A rolled cuff, a fur trim, a beanie's fold: a thick round roll."""
    prof = []
    for i in range(8):
        t = 2 * math.pi * i / 8
        prof.append((0.84 + 0.16 * math.cos(t), 0.5 * math.sin(t)))
    return sweep_ring(prof, 3.0, 22, wobble=lambda a, k, y: 0.012 * math.sin(a * 9) * (k > 0.9))


def tube():
    """A sleeve or a trouser leg over a limb, a sock, a glove's cuff up the arm: soft cloth with a
    rim at each end and a few folds."""
    prof = [(0.93, 0.5), (0.98, 0.46), (1.0, 0.38)] + [(0.985 + 0.01 * math.cos(i * 1.7), 0.3 - i * 0.06) for i in range(12)] + [
        (0.98, -0.46), (0.93, -0.5), (0.8, -0.5), (0.8, 0.5)]

    def folds(a, k, y):
        if k < 0.95 or abs(y) > 0.42:
            return 0.0
        # long folds down it, and the cloth bunching in rings toward its lower end
        return 0.016 * math.sin(a * 5 + y * 6) + 0.012 * math.sin(y * 34 + math.sin(a * 3) * 1.5) * smoothstep(0.1, -0.35, y)

    return sweep_ring(prof + [], 3.0, 24, wobble=folds)


def tube_plate():
    """Armour round a limb (a vambrace, a cuisse): a rolled rim at each end and a ridge down the
    front."""
    # (rounder than the limb's box, wider at the top, two lames stepping in toward the bottom)
    prof = [(0.88, 0.5), (0.975, 0.485), (1.0, 0.44), (0.985, 0.38), (0.955, 0.34), (0.955, 0.12), (0.97, 0.1),
            (0.94, 0.06), (0.935, -0.14), (0.95, -0.16), (0.915, -0.2), (0.9, -0.34), (0.93, -0.38), (0.935, -0.45),
            (0.9, -0.5), (0.74, -0.5), (0.76, 0.5)]

    def ridge(a, k, y):
        # the front is at a = 270 degrees (-Z)
        d = abs(((a - 1.5 * math.pi) + math.pi) % (2 * math.pi) - math.pi)
        return 0.05 * math.exp(-(d / 0.2) ** 2) * (k > 0.9) * (abs(y) < 0.36)

    return sweep_ring(prof, 2.5, 20, wobble=ridge)


def bracer():
    """A leather bracer: wider at the elbow, laced, a stitched rim."""
    prof = [(0.9, 0.5), (0.99, 0.45), (1.0, 0.36), (0.97, 0.0), (0.93, -0.36), (0.925, -0.45), (0.86, -0.5),
            (0.76, -0.5), (0.78, 0.5)]

    def lace(a, k, y):
        d = abs(((a - 0.0) + math.pi) % (2 * math.pi) - math.pi)  # the outer side (+X)
        return -0.03 * math.exp(-(d / 0.12) ** 2) * (k > 0.9) + 0.008 * math.sin(y * 40) * math.exp(-(d / 0.2) ** 2) * (k > 0.9)

    return sweep_ring(prof, 3.0, 24, wobble=lace)


def tube_flare():
    """Wide trousers or a hakama's leg: cloth that widens to the hem, with long folds."""
    prof = [(0.82, 0.5), (0.86, 0.45), (0.9, 0.2), (0.95, -0.15), (0.995, -0.42), (0.98, -0.49), (0.94, -0.5),
            (0.78, -0.5), (0.74, 0.5)]
    return sweep_ring(prof, 3.0, 24, wobble=lambda a, k, y: 0.03 * math.sin(a * 6) * (0.5 - y) * (k > 0.85))


def sleeve_shape(dome_frac):
    """A sleeve from the shoulder: its top a dome over the shoulder (like the arm's: round about
    the shoulder joint), its hem at the bottom. dome_frac: the share of the box the dome takes."""
    seg = 20
    yd = 0.5 - dome_frac  # where the dome starts
    rings = []
    hem = [(-0.5, 0.94), (-0.47, 0.99), (-0.42, 1.0), (yd, 1.0)]
    for (y, k) in hem:
        rings.append(se_ring(y, 0.5 * k, 0.5 * k, 0.5 * k, 0.5 * k, 3.6, 3.6, seg))
    top = rings[-1]
    for i in range(1, 6):
        th = math.radians(90.0 * i / 6)
        rings.append([[p[0] * (1 - 0.1 * (1 - math.cos(th)) * (abs(p[0]) > 0.3)), yd + dome_frac * math.sin(th) * (abs(p[2]) / 0.5), p[2] * math.cos(th)] for p in top])
    rings.append([[p[0] * 0.9, yd + dome_frac * (abs(p[2]) / 0.5), 0.0] for p in top])
    # (the inside: a short wall up from the hem, so the open end has a lip)
    inner = se_ring(-0.42, 0.42, 0.42, 0.42, 0.42, 3.6, 3.6, seg)
    v, f = loft([inner] + rings, True, False)
    return v, f


def sleeve_cap():
    """A short sleeve over the shoulder (a tee's, a uniform's)."""
    return sleeve_shape(0.72)


def sleeve_long():
    """A sleeve to the elbow (rolled, mail)."""
    return sleeve_shape(0.53)


def torso_shell():
    """Cloth or mail over the whole torso (a jacket's body, a vest, a mail shirt, a brigandine):
    the torso's own shape, with a placket down the front, seams over the shoulders, folds from
    under the arms to the waist, front and back, and a rolled hem at the bottom."""
    def detail(P):
        x, y, z = P[:, 0], P[:, 1], P[:, 2]
        out = np.zeros(len(P))
        front = (z < 0).astype(float)
        # the placket: a raised strip down the front, a seam beside it
        out += 0.014 * np.exp(-(x / 0.05) ** 2) * front * (y < 0.82) - 0.01 * np.exp(-((np.abs(x) - 0.08) / 0.018) ** 2) * front * (y < 0.82)
        # the hem: rolled at the bottom
        out += 0.02 * np.exp(-((y + 0.9) / 0.05) ** 2)
        out -= 0.012 * np.exp(-((y + 0.8) / 0.02) ** 2)
        # the shoulder seams
        out -= 0.01 * np.exp(-(z / 0.03) ** 2) * (y > 0.7)
        # folds from under each arm down to the waist, front and back
        ax = np.abs(x)
        for k0 in (0.0, 0.16):
            t = np.clip((0.35 - y) / 0.95, 0, 1)
            line = 0.88 - k0 - 0.3 * t
            out -= 0.012 * np.exp(-((ax - line) / 0.03) ** 2) * (y < 0.3) * (y > -0.7)
        return out

    v, f = skin(Displace(torso_shape(), detail, 0.03), 120, 1150)
    v = fit_torso(v)

    def d(x, y, z):
        if y < -0.88:
            k = 1.0 + 0.02 * smoothstep(-0.88, -0.98, y)
            x *= k
            z *= k
        return x, y, z

    return remap(v, d), f


def mantle():
    """A capelet over the shoulders (a mantle, a stole, a cowl's drape): it falls from round the
    neck over the shoulders to a rounded edge."""
    prof = [(0.5, 0.5), (0.66, 0.46), (0.82, 0.3), (0.93, 0.05), (0.99, -0.3), (1.0, -0.44), (0.97, -0.5),
            (0.9, -0.48), (0.84, -0.3), (0.7, 0.1), (0.52, 0.38), (0.46, 0.46)]
    return sweep_ring(prof, 4.0, 28, wobble=lambda a, k, y: 0.018 * math.sin(a * 8) * (k > 0.9) * smoothstep(0.1, -0.5, y))


def collar():
    """A collar round the neck: a standing band turned down at its edge, open a little at the
    throat (a coif, a gorget, a high neck, a scarf wrapped round)."""
    prof = [(0.66, 0.5), (0.78, 0.48), (0.9, 0.3), (1.0, -0.2), (0.99, -0.42), (0.93, -0.5), (0.8, -0.44), (0.7, -0.1),
            (0.62, 0.3)]

    def notch(a, k, y):
        d = abs(((a - 1.5 * math.pi) + math.pi) % (2 * math.pi) - math.pi)
        return -0.06 * math.exp(-(d / 0.25) ** 2) * smoothstep(-0.4, 0.5, y)

    return sweep_ring(prof, 3.0, 24, wobble=notch)


def hood_down():
    """A hood down on the back (1.4 x 0.74 x 0.44 behind the neck): a thick roll of cloth round the
    back of the neck, its point hanging down the back between the shoulders, folds in it."""
    arc = []
    for i in range(9):
        a = math.radians(195 + 150 * i / 8)
        arc.append(((0.5 * math.cos(a), 0.32 + 0.45 * math.sin(a), 0.0), 0.12 + 0.05 * math.sin(math.pi * i / 8)))
    roll = Union([Cone(arc[i][0], arc[i + 1][0], arc[i][1], arc[i + 1][1]) for i in range(8)], k=0.02)
    s = Union([
        roll,
        Ellipsoid((0, -0.08, 0.03), (0.34, 0.24, 0.15)),
        Cone((0, -0.12, 0.05), (0, -0.36, 0.09), 0.13, 0.02),
    ], k=0.08)
    s = Displace(s, lambda P: 0.012 * np.sin(np.arctan2(P[:, 1] - 0.3, P[:, 0]) * 9) * (P[:, 1] < 0.25), 0.015)
    return skin(s, 96, 1100)


def skirt_pleat():
    """A pleated skirt (or mail skirt, a kusazuri's row): sharp pleats round, flaring a little."""
    prof = [(0.88, 0.5), (0.9, 0.44), (0.95, 0.0), (1.0, -0.44), (0.98, -0.5), (0.84, -0.5), (0.8, 0.5)]

    def pleats(a, k, y):
        saw = (a * 16 / (2 * math.pi)) % 1.0
        return 0.04 * (abs(saw - 0.5) * 2 - 0.5) * (k > 0.86) * (0.6 - y)

    return sweep_ring(prof, 3.2, 48, wobble=pleats)


def panel(thin="z"):
    """A cloth panel (a shirt's front, a tabard, an apron, a vest's front, a coat's tails):
    rounded corners, soft edges and a heavier hem."""
    v, f = rbox(0.5, 0.5, 0.5, (0.07, 0.07, 0.05, 0.05, 0.45, 0.45), k=1, support="xy")

    def d(x, y, z):
        # the hem: a little thicker; the cloth: a soft fold or two
        z *= 1.0 + 0.25 * smoothstep(-0.4, -0.5, y) - 0.15 * smoothstep(-0.3, 0.4, y) * (0.5 + 0.5 * math.cos(x * 9))
        return x, y, z

    v = remap(v, d)
    if thin == "x":
        v = swap_axes(v, "zyx")
    return v, f


def plate(thin="z"):
    """A stiff plate (a greave, a knee's cop, a guard): a rolled rim and a domed face."""
    v, f = rbox(0.5, 0.5, 0.5, (0.18, 0.18, 0.16, 0.16, 0.4, 0.4), k=1, support="xy")

    def d(x, y, z):
        rim = max(abs(x), abs(y))
        if z < 0:
            z *= 0.7 + 0.3 * (1 - smoothstep(0.3, 0.42, rim)) + 0.25 * smoothstep(0.4, 0.47, rim)
        return x, y, z

    v = remap(v, d)
    if thin == "x":
        v = swap_axes(v, "zyx")
    return v, f


def pocket(thin="z"):
    """A pocket with a flap: the flap over the top third, a stitched edge, the pocket below."""
    v, f = rbox(0.5, 0.5, 0.5, (0.12, 0.12, 0.1, 0.1, 0.42, 0.42), k=1, support="xy")

    def d(x, y, z):
        if y < 0.12:
            z *= 0.72  # the pocket, under the flap
        if 0.04 < y < 0.2:
            z *= 1.0 + 0.2 * smoothstep(0.04, 0.12, y)
        return x, y, z

    v = remap(v, d)
    if thin == "x":
        v = swap_axes(v, "zyx")
    return v, f


def strip():
    """A lapel, a tie, a ribbon's tail, a strap: a long soft strip, rounded at its ends."""
    v, f = rbox(0.5, 0.5, 0.5, (0.25, 0.25, 0.16, 0.16, 0.45, 0.45), k=1, support=False)
    return remap(v, lambda x, y, z: (x, y, z * (1 - 0.25 * math.exp(-(x / 0.12) ** 2) * (1 - abs(y) * 1.6)))), f


def plaque():
    """A badge, a patch, an emblem: a bevelled plate with a raised rim."""
    v, f = rbox(0.5, 0.5, 0.5, (0.16, 0.16, 0.16, 0.16, 0.4, 0.4), k=1, support="xy")

    def d(x, y, z):
        rim = max(abs(x), abs(y))
        if z < 0 and rim < 0.32:
            z *= 0.82
        return x, y, z

    return remap(v, d), f


def stud():
    """A button, a rivet: a little domed stud (the same from any side)."""
    return superq(0.55, 0.6, 10, 6)


def gem():
    """A gem or a glowing rune: a cut stone, faceted, the same from front and back."""
    prof = [(-0.5, 0.0), (-0.36, 0.3), (-0.12, 0.5), (0.12, 0.5), (0.36, 0.3), (0.5, 0.0)]
    v, f = lathe(prof, 8, "z", caps=False)
    return v, f


def buckle():
    """A buckle, a clasp: a frame with a bar across and a prong."""
    frame = []
    outer = rbox(0.5, 0.5, 0.36, (0.18, 0.18, 0.18, 0.18, 0.3, 0.3), k=1, support=False)
    bar = moved(rbox(0.5, 0.5, 0.5, 0.35, k=1, support=False), dz=-0.1, sx=0.16, sy=0.7, sz=0.4)
    prong = moved(rbox(0.5, 0.5, 0.5, 0.3, k=1, support=False), dx=0.18, dz=-0.18, sx=0.3, sy=0.12, sz=0.3)
    return merge(outer, bar, prong)


def knot():
    """A cloth knot (a sash's, a tie's, a ribbon's): a bunched lump with folds."""
    v, f = superq(0.75, 0.7, 14, 10)

    def d(x, y, z):
        k = 1.0 + 0.1 * math.sin(math.atan2(y, x) * 4) * (abs(z) < 0.3)
        return x * k, y * k, z
    return remap(v, d), f


def seam():
    """A crease, a seam, a zip, a string, a chain, a ridge: a soft rounded line."""
    return superq(0.4, 0.45, 8, 8)


def loop_x():
    """A strap round the torso across the chest (a bandolier, a harness's straps, a kesa): a flat
    band in a loop whose hole runs along X."""
    prof = [(0.92, 0.5), (0.985, 0.4), (1.0, 0.0), (0.985, -0.4), (0.92, -0.5), (0.8, -0.5), (0.8, 0.5)]
    return sweep_ring(prof, 3.4, 22, axis="x")


def soft_box():
    """Anything else on a character: a soft-bevelled box."""
    return rbox(0.5, 0.5, 0.5, 0.16, k=1)


def soft_disc():
    """A cylinder part (a hat's brim, a medal, a lens): round along X with soft edges."""
    prof = [(-0.5, 0.42), (-0.47, 0.48), (-0.4, 0.5), (0.4, 0.5), (0.47, 0.48), (0.5, 0.42)]
    return lathe(prof, 24, "x")


def sole():
    """A sole under a shoe: the shoe's outline, flat, its edge rounded."""
    keys = shoe_profile()
    rings = []
    zs = [-0.58, -0.55, -0.5, -0.4, -0.25, -0.1, 0.05, 0.2, 0.35, 0.48, 0.55, 0.58]
    for z in zs:
        w, _ = cubic(keys, z)
        rings.append([[w * spow(math.cos(a), 0.4), 0.5 * spow(math.sin(a), 0.4), z] for a in (2 * math.pi * i / 12 for i in range(12))])
    return loft(rings, True, True)


def toe_cap():
    """A toe cap (a sabaton's, a curled shoe's tip): a rounded shell."""
    v, f = superq(0.55, 0.6, 16, 10)
    return remap(v, lambda x, y, z: (x, y if y > -0.2 else -0.2 + (y + 0.2) * 0.4, z)), f


def dome():
    """A hat's crown over the head (a cap, a beanie, a hard hat, a helmet's top): a dome with a
    band line round its base."""
    v, f = superq(0.55, 0.62, 24, 12)

    def d(x, y, z):
        if y < -0.1:
            y = -0.1 + (y + 0.1) * 0.25
        if -0.15 < y < -0.05:
            k = 1.0 + 0.02
            x, z = x * k, z * k
        return x, y, z

    return remap(v, d), f


def brim():
    """A brim or a visor: a flat rounded plate that dips a little at its edges."""
    v, f = rbox(0.5, 0.5, 0.5, (0.3, 0.3, 0.45, 0.45, 0.3, 0.3), k=1, support="xz")
    return remap(v, lambda x, y, z: (x, y - 0.25 * (x * x + z * z), z)), f


# ── hair (block hair: R6Rig's blockHair, for looks with no hair accessory and every NPC) ──
def strands(v, count=14, depth=0.03, axis="x"):
    """Grooves between locks of hair, along Y (axis: the coordinate the locks are spread along)."""
    out = []
    for (x, y, z) in v:
        u = x if axis == "x" else z
        k = 1.0 - depth * (0.5 + 0.5 * math.cos(u * count * math.pi))
        out.append([x * k if axis == "z" else x, y, z * k if axis == "x" else z])
    return out


def jag(u, n, depth):
    """A row of pointed locks along u (0..1): how far each point is up from the tips."""
    t = (u * n) % 1.0
    return depth * (abs(t - 0.5) * 2) ** 1.4


def hair_cap():
    """The hair over the crown: a cap with volume, locks grooved from the crown, a ragged edge."""
    v, f = superq(0.62, 0.68, 24, 11)

    def d(x, y, z):
        a = math.atan2(z, x)
        if y < 0.0:
            y = y * 0.55 - jag((a + math.pi) / (2 * math.pi), 16, 0.18) * smoothstep(-0.05, -0.5, y) * 0.6
        k = 1.0 - 0.035 * (0.5 + 0.5 * math.cos(a * 16)) * smoothstep(0.45, 0.0, y)
        return x * k, y, z * k

    return remap(v, d), f


def hair_back():
    """The hair down the back of the head: locks, their ends in points."""
    v, f = rbox(0.5, 0.5, 0.5, (0.2, 0.2, 0.05, 0.3, 0.4, 0.4), k=1, support=False)

    def d(x, y, z):
        if y < -0.2:
            y += jag(x + 0.5, 7, 0.32) * smoothstep(-0.2, -0.5, y)
        z *= 1.0 - 0.3 * (0.5 + 0.5 * math.cos(x * 14 * math.pi / 2))
        z += 0.18 * (1 - (2 * x) ** 2) * (1 if z > 0 else 0.2)  # rounded out round the head
        return x, y, z

    return remap(v, d), f


def hair_fringe():
    """The fringe: locks falling over the brow, cut in points."""
    v, f = rbox(0.5, 0.5, 0.5, (0.15, 0.15, 0.05, 0.3, 0.42, 0.42), k=1, support=False)

    def d(x, y, z):
        if y < 0.1:
            y += jag(x + 0.5, 9, 0.55) * smoothstep(0.1, -0.5, y)
        return x, y, z

    return remap(v, d), f


def hair_side():
    """Hair down the side of the head (thin along X): locks, pointed ends."""
    v, f = rbox(0.5, 0.5, 0.5, (0.42, 0.42, 0.05, 0.3, 0.2, 0.2), k=1, support=False)

    def d(x, y, z):
        if y < -0.15:
            y += jag(z + 0.5, 4, 0.3) * smoothstep(-0.15, -0.5, y)
        x *= 1.0 - 0.3 * (0.5 + 0.5 * math.cos(z * 8 * math.pi / 2))
        return x, y, z

    return remap(v, d), f


def hair_fall():
    """Long hair falling down the back (thin along Z): locks to pointed ends."""
    v, f = rbox(0.5, 0.5, 0.5, (0.22, 0.22, 0.05, 0.25, 0.42, 0.42), k=1, support=False)

    def d(x, y, z):
        if y < -0.1:
            y += jag(x + 0.5, 6, 0.22) * smoothstep(-0.1, -0.5, y)
        z *= 1.0 - 0.35 * (0.5 + 0.5 * math.cos(x * 12 * math.pi / 2))
        x *= 1.0 - 0.12 * smoothstep(0.0, -0.5, y)
        return x, y, z

    return remap(v, d), f


def hair_spike():
    """A spiky lock: a curved point."""
    prof = [(-0.5, 0.46), (-0.3, 0.5), (0.0, 0.36), (0.3, 0.17), (0.5, 0.0)]
    v, f = lathe(prof, 8, "y")
    return remap(v, lambda x, y, z: (x, y, z + 0.18 * (y + 0.5) ** 2)), f


def hair_lock():
    """A long lock (a ponytail, a twin tail): it tapers and twists to a point."""
    prof = [(0.5, 0.36), (0.42, 0.48), (0.2, 0.5), (-0.1, 0.42), (-0.35, 0.26), (-0.5, 0.0)]
    v, f = lathe(prof, 10, "y")

    def d(x, y, z):
        a = math.atan2(z, x) + y * 3
        k = 1.0 - 0.12 * (0.5 + 0.5 * math.cos(a * 5))
        return x * k, y, z * k

    return remap(v, d), f


def head_radius(dx, dy, dz):
    """How far the head's surface is from its centre along a direction (an analytic stand-in for
    body_head: a superellipsoid a little rounder at the back)."""
    a, b = 0.62, 0.625
    c = 0.625 if dz < 0 else 0.62
    n, m = (3.4 if dz < 0 else 2.6), 2.5
    h = (abs(dx / a) ** n + abs(dz / c) ** n) ** (1.0 / n)
    r = (h ** m + abs(dy / b) ** m) ** (-1.0 / m)
    return r


def hair_shell_mesh(tied=False):
    """A whole short haircut over the head (the kit-only HairShell, in the head's own space):
    volume over the crown, chunky locks with grooves between them, the hairline over the ears and
    down to the nape, and over the brow a side-swept fringe (tied: combed back from a higher
    hairline). R6Rig stands the block hair's cap, back and fringe in for it."""
    seg, rows = 44, 10
    # the hairline (its height round the head; u: 0 = +X, 90 = back, 270 = front)
    if tied:
        line = [(0, -0.06), (45, -0.17), (90, -0.26), (135, -0.17), (180, -0.06), (215, 0.12), (245, 0.3), (270, 0.4),
                (295, 0.3), (325, 0.12), (360, -0.06)]
    else:
        line = [(0, -0.08), (45, -0.2), (90, -0.31), (135, -0.2), (180, -0.08), (210, 0.08), (240, 0.25), (270, 0.33),
                (300, 0.26), (330, 0.08), (360, -0.08)]
    def hairline(u):
        return cubic([(k, (v,)) for k, v in line], u)[0]

    def lock(u, v):
        """The locks: pointed ends along the hairline, longer and swept over the brow."""
        front = math.exp(-(((u - 270 + 180) % 360 - 180) / 40) ** 2)
        n = 22
        t = ((u + (14 * front if not tied else 0)) / 360 * n) % 1.0
        tri = (abs(t - 0.5) * 2) ** 1.5
        depth = (0.05 + 0.06 * front) if not tied else 0.035
        return depth * tri * smoothstep(0.75, 1.0, v)

    def thick(u, v):
        top = 0.11 if not tied else 0.06
        base = top - (top - 0.04) * smoothstep(0.3, 1.0, v)
        groove = (0.022 if not tied else 0.012) * (0.5 + 0.5 * math.cos(math.radians(u) * (26 if not tied else 34))) * smoothstep(0.15, 0.5, v)
        return base - groove

    rings = []
    for j in range(rows + 1):
        v = j / rows
        ring = []
        for i in range(seg):
            u = 360.0 * i / seg
            ur = math.radians(u)
            y_end = hairline(u) - lock(u, 1.0)
            # the latitude: from the crown down to the hairline (found along this meridian)
            lo, hi = 0.0, math.pi * 0.95
            for _ in range(24):
                mid = (lo + hi) / 2
                d = (math.sin(mid) * math.cos(ur), math.cos(mid), math.sin(mid) * math.sin(ur))
                y = d[1] * head_radius(*d) * 1.0
                if y > y_end:
                    lo = mid
                else:
                    hi = mid
            phi = v * lo
            d = (math.sin(phi) * math.cos(ur), math.cos(phi), math.sin(phi) * math.sin(ur))
            r = head_radius(*d) + thick(u, v) - lock(u, v) * 0.3
            p = [d[0] * r, d[1] * r, d[2] * r]
            if not tied:
                # (the fringe swept to one side, the locks over the brow leaning with it)
                front = math.exp(-(((u - 270 + 180) % 360 - 180) / 45) ** 2)
                p[0] += 0.06 * front * smoothstep(0.55, 1.0, v)
            ring.append(p)
        rings.append(ring)
    # the edge turns in to the head: the hair has a thickness, not a paper edge
    last = rings[-1]
    rings.append([[p[0] * 0.93, p[1] + 0.025, p[2] * 0.93] for p in last])
    v, f = loft(rings, True, True)
    # (the crown: a little whorl of volume)
    return v, f


def hair_shell():
    return hair_shell_mesh(False)


def hair_tied():
    return hair_shell_mesh(True)


def shell_box(tied=False):
    """The hair shell's box in the head's space (its size and centre), for R6Rig."""
    v, _ = hair_shell_mesh(tied)
    lo = [min(p[k] for p in v) for k in range(3)]
    hi = [max(p[k] for p in v) for k in range(3)]
    return {"size": [hi[k] - lo[k] for k in range(3)], "centre": [(hi[k] + lo[k]) / 2 for k in range(3)]}


def hair_puff():
    """A bun, a curl, a braid's knot: a ball of hair, swirled."""
    v, f = superq(1.0, 1.0, 18, 12)

    def d(x, y, z):
        a = math.atan2(z, x) + y * 4
        k = 1.0 - 0.07 * (0.5 + 0.5 * math.cos(a * 6))
        return x * k, y, z * k

    return remap(v, d), f


# ── the fifth set: sculpted creatures (signed distance solids, tools/blender/sdf.py) ───────────
# Every monster's parts, sculpted as blends of simple solids and fitted to the part's box. Each is
# modelled at the size of a typical part that plays it (Hunter/Monsters), so the stretch to any
# one part is small. Front is -Z, up +Y; a limb's joint is at its top.
def M(shape):
    return Mirror(shape)


def unitf(vf):
    return fit_unit(vf[0]), vf[1]


def head_biped():
    """A humanoid monster's head (goblin, orc, ogre, troll, human, ghoul...): a skull rounder at
    the back, a brow over sunken eyes (Monsters puts its eyes at about (+-0.45, +0.26) of the
    box's front), cheekbones, a heavy jaw and chin."""
    s = Union([
        Ellipsoid((0, 0.09, 0.07), (0.57, 0.46, 0.46)),           # the cranium
        Ellipsoid((0, -0.05, -0.12), (0.47, 0.4, 0.38)),          # the face
        Box((0, -0.3, -0.13), (0.36, 0.17, 0.33), r=0.15),        # the jaw
        M(Ellipsoid((0.28, -0.05, -0.27), (0.17, 0.14, 0.16))),   # cheekbones
        M(Cone((0.05, 0.22, -0.43), (0.38, 0.19, -0.33), 0.085, 0.07)),  # the brow
        Ellipsoid((0, -0.25, -0.36), (0.25, 0.13, 0.14)),         # the mouth's mound
        Cone((0, 0.14, -0.45), (0, -0.07, -0.5), 0.06, 0.07),     # the bridge of the nose
        Ellipsoid((0, -0.43, -0.36), (0.15, 0.07, 0.09)),         # the chin
    ], k=0.11)
    s = Carve(s, M(Ellipsoid((0.27, 0.11, -0.48), (0.13, 0.085, 0.12))), k=0.05)  # eye sockets
    s = Carve(s, Box((0, -0.3, -0.5), (0.17, 0.012, 0.07), r=0.01), k=0.025)       # the mouth
    return unitf(skin(s, 60, 1400))


def torso_biped():
    """A humanoid monster's chest and belly (normal build 2.0 x 2.2 x 1.1): a chest, pectorals,
    shoulders for the arms at its top corners, a trapezius up to the neck, shoulder blades and a
    groove down the back, a belly over a waist a little narrower than the chest."""
    s = Union([
        Ellipsoid((0, 0.28, 0.0), (0.86, 0.72, 0.5)),            # the ribcage
        M(Ellipsoid((0.66, 0.72, 0.02), (0.36, 0.33, 0.44))),    # shoulders
        M(Cone((0.12, 0.98, 0.1), (0.62, 0.8, 0.06), 0.2, 0.16)),  # the trapezius
        M(Ellipsoid((0.38, 0.45, -0.3), (0.38, 0.28, 0.22))),    # pectorals
        Ellipsoid((0, -0.42, -0.04), (0.74, 0.58, 0.45)),        # the belly
        Ellipsoid((0, -0.82, 0.0), (0.86, 0.32, 0.47)),          # the waist
        M(Ellipsoid((0.42, 0.3, 0.2), (0.4, 0.58, 0.3))),        # the back's broad muscles
    ], k=0.28)
    s = Carve(s, Capsule((0, 0.75, 0.56), (0, -0.7, 0.53), 0.06), k=0.08)    # the spine
    s = Carve(s, Capsule((0, 0.2, -0.56), (0, -0.85, -0.52), 0.035), k=0.06)  # down the belly
    return unitf(skin(s, 64, 1500))


def arm():
    """A monster's arm (normal build 0.72 x 2.2 x 0.72), hanging from the shoulder at its top: a
    deltoid, biceps and triceps, an elbow, a forearm thick below the elbow, a narrow wrist (the
    hand is its own part below)."""
    s = Union([
        Ellipsoid((0, 0.76, 0), (0.36, 0.38, 0.36)),
        Cone((0, 0.7, 0), (0, 0.0, 0.03), 0.3, 0.235),
        Ellipsoid((0, 0.36, -0.04), (0.27, 0.42, 0.26)),
        Sphere((0, -0.02, 0.06), 0.215),
        Cone((0, -0.02, 0.02), (0, -0.98, -0.02), 0.255, 0.165),
        Ellipsoid((0, -0.32, -0.01), (0.285, 0.46, 0.265)),
    ], k=0.22)
    return unitf(skin(s, 72, 1100))


def leg():
    """A monster's leg (normal build 0.8 x 2.0 x 0.84), hanging from the hip: a thigh, a knee
    with its cap, a calf, the ankle above the foot (its own part)."""
    s = Union([
        Ellipsoid((0, 0.58, 0), (0.4, 0.48, 0.42)),
        Cone((0, 0.7, 0), (0, -0.02, -0.03), 0.37, 0.26),
        Ellipsoid((0, -0.04, -0.2), (0.17, 0.17, 0.12)),
        Cone((0, -0.04, -0.02), (0, -0.96, 0.0), 0.25, 0.18),
        Ellipsoid((0, -0.3, 0.09), (0.26, 0.4, 0.27)),
    ], k=0.2)
    return unitf(skin(s, 72, 1100))


def body_quad():
    """A four-legged beast's body (a wolf's 1.4 x 1.3 x 3.4; front -Z): a deep ribcage, the
    shoulder blades and withers, a tucked belly behind the ribs, the haunches, a ridge down the
    spine."""
    s = Union([
        Ellipsoid((0, 0.02, -0.5), (0.68, 0.62, 1.0)),          # ribs
        Ellipsoid((0, -0.12, -1.18), (0.54, 0.56, 0.48)),       # the chest
        M(Ellipsoid((0.38, 0.22, -1.05), (0.3, 0.44, 0.46))),   # shoulder blades
        Ellipsoid((0, 0.45, -0.95), (0.34, 0.2, 0.46)),         # the withers
        Ellipsoid((0, 0.16, 0.42), (0.5, 0.42, 0.72)),          # the loins, the belly tucked
        Ellipsoid((0, 0.1, 1.1), (0.6, 0.54, 0.58)),            # the rump
        M(Ellipsoid((0.3, 0.02, 1.12), (0.36, 0.52, 0.5))),     # haunches
        Capsule((0, 0.5, -1.0), (0, 0.48, 1.2), 0.15),          # the spine
    ], k=0.36)
    return unitf(skin(s, 80, 1500))


def leg_quad():
    """A beast's leg (a wolf's 0.42 x 2.15 x 0.46), hanging from its hip or shoulder: a muscled
    top, a slim lower leg, the hock (or the wrist) behind it, down to the paw (its own part)."""
    s = Union([
        Ellipsoid((0, 0.56, 0.0), (0.21, 0.5, 0.23)),
        Cone((0, 0.45, 0.0), (0, -0.38, 0.03), 0.18, 0.14),
        Sphere((0, -0.42, 0.06), 0.135),
        Cone((0, -0.45, 0.04), (0, -1.0, -0.01), 0.135, 0.125),
    ], k=0.12)
    return unitf(skin(s, 96, 800))


def head_beast():
    """A beast's skull (a wolf's 1.0 x 0.95 x 1.15; its snout, jaw and nose are their own parts in
    front): the cranium, a crest down its top, cheekbones, a brow over each eye, the jaw's muscle
    behind the cheek."""
    s = Union([
        Ellipsoid((0, 0.08, 0.1), (0.44, 0.4, 0.48)),
        M(Ellipsoid((0.3, -0.08, -0.05), (0.2, 0.22, 0.3))),
        M(Ellipsoid((0.2, 0.15, -0.3), (0.18, 0.12, 0.2))),
        Ellipsoid((0, -0.13, -0.33), (0.3, 0.28, 0.26)),
        Ellipsoid((0, -0.24, 0.12), (0.38, 0.22, 0.36)),
        Capsule((0, 0.4, -0.12), (0, 0.38, 0.36), 0.09),
    ], k=0.13)
    s = Carve(s, M(Ellipsoid((0.3, 0.14, -0.44), (0.12, 0.08, 0.1))), k=0.05)
    return unitf(skin(s, 60, 1100))


def snout():
    """A beast's muzzle (a wolf's 0.55 x 0.45 x 0.85; front -Z): the bridge sloping to the nose,
    the upper lips hanging over the jaw, a rounded tip (the nose is its own dark part)."""
    s = Union([
        Ellipsoid((0, 0.03, 0.17), (0.27, 0.22, 0.3)),
        Cone((0, 0.06, 0.2), (0, -0.0, -0.3), 0.2, 0.14),
        M(Ellipsoid((0.12, -0.1, -0.12), (0.13, 0.11, 0.3))),
        Sphere((0, -0.02, -0.3), 0.13),
    ], k=0.08)
    return unitf(skin(s, 64, 800))


def hand_beast():
    """A monster's hand (a goblin's 0.38 x 0.32 x 0.38, a giant's 2.5 x 2.1 x 2.5) below its arm:
    a fist, the knuckles along its front, the fingers curled under it, the thumb across them."""
    s = Union([
        Box((0, -0.01, 0.0), (0.17, 0.14, 0.16), r=0.085),
        Cone((0, 0.1, 0.02), (0, 0.19, 0.03), 0.12, 0.12),
    ] + [Sphere((x, 0.03 - abs(x) * 0.1, -0.13), 0.058) for x in (-0.12, -0.04, 0.04, 0.12)], k=0.03)
    s = Carve(s, Union([Box((x, -0.09, -0.08), (0.006, 0.09, 0.12), r=0.004) for x in (-0.08, 0.0, 0.08)]), k=0.012)
    s = Union([s, Capsule((0.165, -0.0, -0.07), (0.05, -0.11, -0.165), 0.05)], k=0.02)
    return unitf(skin(s, 72, 900))


def foot_beast():
    """A monster's foot or boot (a goblin's 0.44 x 0.2 x 0.62; toes at -Z): a heel, an arch, a
    round top where the leg comes in, three toes, a flat sole."""
    s = Union([
        Ellipsoid((0, 0.0, 0.02), (0.2, 0.09, 0.3)),
        Sphere((0, -0.01, 0.2), 0.1),
        Ellipsoid((0, 0.05, 0.1), (0.16, 0.07, 0.16)),
        Sphere((-0.11, -0.04, -0.24), 0.06),
        Sphere((0.0, -0.035, -0.27), 0.065),
        Sphere((0.11, -0.04, -0.24), 0.06),
    ], k=0.05)
    s = Intersect(s, HalfSpace((0, -0.085, 0), (0, -1, 0)))
    return unitf(skin(s, 64, 700))


def paw():
    """A beast's paw (a rat's 0.26 x 0.15 x 0.31; toes at -Z): a pad, four toes, a flat sole."""
    s = Union([
        Ellipsoid((0, -0.005, 0.03), (0.12, 0.065, 0.12)),
        Sphere((-0.085, -0.03, -0.085), 0.042),
        Sphere((-0.03, -0.025, -0.115), 0.045),
        Sphere((0.03, -0.025, -0.115), 0.045),
        Sphere((0.085, -0.03, -0.085), 0.042),
    ], k=0.035)
    s = Intersect(s, HalfSpace((0, -0.07, 0), (0, -1, 0)))
    return unitf(skin(s, 64, 600))


def hoof():
    """A hoof (0.65 x 0.4 x 0.72): a cloven horn shell, a tuft of hair round its top."""
    s = Union([
        Cone((0, -0.17, 0.01), (0, 0.12, 0.03), 0.33, 0.25),
        Torus((0, 0.13, 0.03), 0.22, 0.07),
    ], k=0.06)
    s = Intersect(s, HalfSpace((0, -0.19, 0), (0, -1, 0)))
    return unitf(skin(s, 64, 700))


def curved_point(length=1.0, base=0.12, bend=0.25, flat=1.0, down=True, steps=10):
    """A tapered, bent point (a claw, a fang, a spike) along Y: from its root to its tip, bending
    toward -Z by `bend`; `down` puts the root at the top. Blended tapered capsules."""
    pts = []
    for i in range(steps + 1):
        t = i / steps
        y = 0.5 - t if down else -0.5 + t
        pts.append(((0.0, y * length, -bend * t * t), base * (1 - 0.92 * t) + 0.004))
    parts = [Cone(pts[i][0], pts[i + 1][0], pts[i][1], pts[i + 1][1]) for i in range(steps)]
    s = Union(parts, k=0.01)
    if flat != 1.0:
        s = Warp(s, lambda P, f=flat: P * np.array([1.0 / f, 1.0, 1.0]), pad=0.05, scale=min(1.0, flat))
    return s


def claw():
    """A claw or a talon (0.11 x 0.46 x 0.11): a hooked point, root at the top, hooking forward."""
    return unitf(skin(curved_point(1.0, 0.16, 0.42, flat=0.75), 64, 400))


def fang():
    """A fang or a tooth (0.15 x 0.38 x 0.15): root at the top, a slight curve back."""
    return unitf(skin(curved_point(1.0, 0.2, -0.12), 64, 300))


def spike():
    """A spike, a thorn, a crown's point (0.13 x 0.38 x 0.19): root at the bottom, straight up."""
    return unitf(skin(curved_point(1.0, 0.24, 0.04, down=False), 64, 300))


def feather_mesh():
    """A feather in the X-Y plane (long along Y, thin along Z): a quill, a vane that widens and
    rounds off at the tip, notched barbs along its edge."""
    def outline(u):
        y = -0.5 + u
        w = 0.5 * math.sin(math.pi * clamp(0.08 + u * 0.95, 0, 1)) ** 0.7 * (0.4 + 0.6 * smoothstep(0.0, 0.35, u))
        w *= 1 - 0.12 * abs(math.sin(u * math.pi * 7)) * smoothstep(0.2, 0.9, u)
        return y, -max(0.02, w * 0.95), max(0.02, w)

    def thick(y, x, v):
        quill = math.exp(-((v - 0.5) / 0.07) ** 2)
        return 0.12 + 0.38 * quill

    v, f = slab(outline, 18, 6, thick)  # slab X = length (here Y), Y = width (here X), thin Z
    return [[p[1], p[0], p[2]] for p in v], f


def feather_y():
    """A feather standing up (0.05 x 0.49 x 0.15: long along Y, thin along X)."""
    v, f = feather_mesh()
    v = [[p[2], p[1], p[0] + 0.12 * (p[1] + 0.5) ** 2] for p in v]
    return v, f


def feather_x():
    """A feather lying out (1.45 x 0.09 x 0.48: long along X, thin along Y; a crow's wing)."""
    v, f = feather_mesh()
    v = [[p[1], p[2] - 0.1 * (p[1] + 0.5) ** 2, p[0]] for p in v]
    return v, f


def jaw_beast():
    """A lower jaw (a wolf's 0.47 x 0.14 x 0.8, an orc's 1.05 x 0.42 x 0.55; front -Z): a bony
    U, a chin, a row of teeth up its rim."""
    s = Union([
        Box((0, -0.02, 0.0), (0.22, 0.05, 0.4), r=0.045),
        Ellipsoid((0, -0.03, -0.3), (0.17, 0.055, 0.12)),
    ], k=0.04)
    s = Carve(s, Box((0, 0.04, 0.08), (0.12, 0.05, 0.36), r=0.04), k=0.02)  # the tongue's hollow
    teeth = []
    for i in range(6):
        t = i / 5
        z = -0.34 + t * 0.6
        x = 0.07 + 0.13 * smoothstep(0.0, 0.6, t)
        for sd in (-1, 1):
            teeth.append(Cone((sd * x, 0.02, z), (sd * x, 0.1 - 0.02 * t, z), 0.024, 0.004))
    return unitf(skin(Union([s] + teeth, k=0.008), 80, 900))


def nose():
    """A nose (a goblin's long 0.15 x 0.17 x 0.38; a rat's tip; front -Z): a bridge, a round
    tip, the nostrils' flare."""
    s = Union([
        Cone((0, 0.05, 0.16), (0, -0.01, -0.1), 0.06, 0.07),
        Sphere((0, -0.03, -0.12), 0.075),
        M(Sphere((0.05, -0.06, -0.07), 0.045)),
    ], k=0.04)
    s = Carve(s, M(Sphere((0.035, -0.1, -0.12), 0.022)), k=0.01)
    return unitf(skin(s, 64, 500))


def brow():
    """A heavy brow ridge (1.31 x 0.23 x 0.32): two arches over the eyes, a dip between."""
    s = Union([
        M(Cone((0.06, -0.02, -0.04), (0.55, 0.02, 0.06), 0.1, 0.08)),
        M(Ellipsoid((0.28, 0.0, -0.02), (0.22, 0.09, 0.12))),
    ], k=0.06)
    return unitf(skin(s, 80, 600))


def loincloth():
    """A loincloth or a tattered flap hanging from the belt (0.56 x 0.7 x 0.08, thin along Z):
    gathered at the top, folds, a ragged hem."""
    def outline(u):
        x = -0.5 + u
        hem = -0.5 + 0.09 * abs(math.sin(u * math.pi * 5.0)) + 0.05 * math.sin(u * math.pi * 13.0 + 1.0)
        return x, hem, 0.5

    v, f = slab(outline, 22, 8, lambda x, y, v: 0.22)

    def shape(x, y, z):
        narrow = 1.0 - 0.12 * smoothstep(0.1, 0.5, y)
        z += 0.35 * math.sin((x + 0.5) * math.pi * 4) * (0.25 + 0.75 * (0.5 - y)) * 0.5
        z -= 0.3 * (0.5 - y) * 0.4
        return x * narrow, y, z

    return remap(v, shape), f


def boulder():
    """A boulder grown into a giant's shoulder, a rock an elemental is made of: a rough lump."""
    s = Union([Ellipsoid((0, 0, 0), (0.5, 0.46, 0.48)), Ellipsoid((0.15, 0.12, -0.1), (0.34, 0.3, 0.34)), Ellipsoid((-0.18, -0.12, 0.1), (0.3, 0.3, 0.3))], k=0.12)
    s = Displace(s, lambda P: 0.04 * sdf.noise3(P, 5.0, 1.3) + 0.015 * sdf.noise3(P, 13.0, 4.1), 0.06)
    return unitf(skin(s, 56, 900))


def moss():
    """A mat of moss, leaves or rubble over a shoulder or a back (6 x 0.75 x 3.5): low lumps."""
    lumps = []
    for i, (x, z, r) in enumerate(((0, 0, 0.5), (-0.55, 0.15, 0.35), (0.55, -0.1, 0.38), (0.25, 0.3, 0.3), (-0.3, -0.3, 0.32), (0.75, 0.25, 0.22), (-0.8, -0.1, 0.24))):
        lumps.append(Ellipsoid((x, 0, z), (r * 1.3, 0.16 + 0.05 * (i % 2), r)))
    s = Displace(Union(lumps, k=0.18), lambda P: 0.02 * sdf.noise3(P, 9.0, 2.0), 0.03)
    s = Intersect(s, HalfSpace((0, -0.04, 0), (0, -1, 0)))
    return unitf(skin(s, 80, 900))


def fist_golem():
    """A golem's or an elemental's fist (1.33 x 1.04 x 1.33): a block of stone, knuckles."""
    parts = [Box((0, 0.08, 0.04), (0.6, 0.4, 0.56), r=0.18)]
    for x in (-0.36, -0.12, 0.12, 0.36):
        parts.append(Box((x, -0.25, -0.38), (0.11, 0.17, 0.16), r=0.08))
    parts.append(Box((0.55, -0.05, -0.25), (0.11, 0.22, 0.2), r=0.08))
    s = Union(parts, k=0.07)
    s = Displace(s, lambda P: 0.025 * sdf.noise3(P, 6.0, 0.7), 0.03)
    return unitf(skin(s, 56, 900))


def hood_flare():
    """A cobra's hood behind a naga's head (2.28 x 2.04 x 0.19, thin along Z): a broad fan, cupped
    forward, ribbed."""
    def outline(u):
        x = -0.5 + u
        k = abs(x) * 2
        top = 0.5 - 0.35 * k ** 2.2
        bottom = -0.5 + 0.6 * k ** 1.5
        return x, bottom, top

    def thick(x, y, v):
        rib = 0.5 + 0.5 * math.cos((x + 0.5) * math.pi * 9)
        return 0.18 + 0.12 * rib

    v, f = slab(outline, 28, 8, thick)
    return remap(v, lambda x, y, z: (x, y, z - 0.4 * (2 * x) ** 2 + 0.2)), f


def beak():
    """A bird's beak (0.3 x 0.26 x 0.6; front -Z): a hooked upper bill over the lower."""
    s = Union([
        Cone((0, 0.03, 0.25), (0, -0.0, -0.22), 0.12, 0.035),
        Cone((0, -0.0, -0.22), (0, -0.07, -0.3), 0.035, 0.012),
        Cone((0, -0.06, 0.22), (0, -0.07, -0.12), 0.09, 0.02),
    ], k=0.03)
    s = Carve(s, Box((0, -0.035, 0.0), (0.2, 0.006, 0.2), r=0.0), k=0.005)
    return unitf(skin(s, 72, 600))


def bone_axis(axis):
    v, f = bone_limb()
    if axis == "x":
        v = swap_axes(v, "yxz")
    elif axis == "z":
        v = swap_axes(v, "xzy")
    return v, f


def hair_crest():
    """A mohawk or a crest of hair (0.22 x 0.5 x 1.2: thin along X): spiky locks in a row."""
    parts = []
    for i in range(7):
        t = i / 6
        z = -0.5 + t
        h = 0.32 + 0.18 * math.sin(math.pi * t)
        parts.append(Cone((0, -0.25, z * 0.9), (0, -0.25 + h + 0.1, z * 0.9 + 0.18), 0.09, 0.01))
    parts.append(Box((0, -0.3, 0), (0.08, 0.06, 0.5), r=0.05))
    return unitf(skin(Union(parts, k=0.05), 72, 700))


def moustache():
    """A moustache (2.6 x 0.6 x 0.66 on a giant): two drooping lobes from under the nose."""
    s = Union([
        M(Cone((0.04, 0.12, 0.0), (0.42, -0.2, 0.06), 0.14, 0.05)),
        Ellipsoid((0, 0.12, 0.0), (0.16, 0.1, 0.12)),
    ], k=0.06)
    s = Displace(s, lambda P: 0.008 * np.sin(P[:, 1] * 80), 0.01)
    return unitf(skin(s, 64, 600))


def pick_head():
    """A pick's head (0.09 x 0.87 x 0.13: along Y): two points curving the same way from a socket."""
    s = curved_point(0.5, 0.06, -0.1, down=False, steps=6)
    a = Warp(s, lambda P: (P - np.array([0, 0.25, 0])), pad=0.1)
    b = Warp(s, lambda P: (P * np.array([1, -1, 1]) - np.array([0, 0.25, 0])), pad=0.1)
    s = Union([a, b, Box((0, 0, 0), (0.06, 0.08, 0.07), r=0.02)], k=0.02)
    return unitf(skin(s, 64, 500))


def bow_limb():
    """A bow's limb (0.12 x 0.14 x 1.45: along Z): flat, tapering to both ends, a nock at each."""
    s = Union([
        Cone((0, 0, 0.0), (0, 0.0, 0.66), 0.06, 0.03),
        Cone((0, 0, 0.0), (0, 0.0, -0.66), 0.06, 0.03),
        Sphere((0, 0.0, 0.68), 0.035),
        Sphere((0, 0.0, -0.68), 0.035),
    ], k=0.02)
    return unitf(skin(s, 96, 400))


def branch():
    """A branch, a twig, a root (0.55 x 2.42 x 0.55: along Y, its tip up): gnarled, tapering,
    a knot and a side twig."""
    pts = [(0, -1.2, 0), (0.06, -0.6, 0.04), (-0.04, 0.0, -0.03), (0.07, 0.6, 0.05), (0.0, 1.2, 0.0)]
    rad = [0.27, 0.22, 0.17, 0.11, 0.03]
    parts = [Cone(pts[i], pts[i + 1], rad[i], rad[i + 1]) for i in range(4)]
    parts.append(Cone((0.0, 0.1, 0.0), (0.3, 0.55, -0.05), 0.08, 0.02))
    parts.append(Sphere((0.12, -0.4, 0.05), 0.12))
    s = Union(parts, k=0.06)
    s = Displace(s, lambda P: 0.012 * np.sin(np.arctan2(P[:, 2], P[:, 0]) * 7 + P[:, 1] * 9), 0.015)
    return unitf(skin(s, 80, 700))


def root_z():
    """A root along the ground (0.77 x 0.66 x 2.64: along Z, tip at -Z)."""
    v, f = branch()
    return swap_axes([[p[0], p[1], p[2]] for p in v], "xzy"), f


def petal():
    """A petal or a leaf (0.6 x 0.12 x 1.1: thin along Y, tip at -Z): cupped, a midrib."""
    def outline(u):
        z = 0.5 - u
        w = 0.5 * math.sin(math.pi * clamp(u * 1.05, 0, 1)) ** 0.8
        return z, -max(0.01, w), max(0.01, w)

    def thick(z, x, v):
        return 0.15 + 0.3 * math.exp(-((v - 0.5) / 0.08) ** 2)

    v, f = slab(outline, 16, 6, thick)  # slab X = along (here Z), Y = across (here X), thin (here Y)
    return [[p[1], p[2] + 0.35 * (2 * p[1]) ** 2, p[0]] for p in v], f


def bloom():
    """A flower's head (1.2 x 0.9 x 1.2): petals round a deep throat, open upward."""
    parts = [Sphere((0, -0.2, 0), 0.25)]
    for k in range(6):
        a = 2 * math.pi * k / 6
        parts.append(Ellipsoid((math.cos(a) * 0.3, 0.05, math.sin(a) * 0.3), (0.26, 0.1, 0.16), R=sdf.rot(0, -math.degrees(a), 35)))
    s = Union(parts, k=0.08)
    s = Carve(s, Sphere((0, 0.25, 0), 0.22), k=0.06)
    return unitf(skin(s, 64, 900))


def chest_box():
    """A treasure chest's body (a mimic's 2.2 x 1.21 x 1.54): planks, iron bands, a lip."""
    s = Box((0, 0, 0), (1.1, 0.6, 0.77), r=0.06)
    bands = [Box((x, 0, 0), (0.08, 0.62, 0.79), r=0.03) for x in (-0.8, 0.8)]
    s = Union([s] + bands, k=0.0)
    s = Carve(s, Union([Box((0, y, -0.78), (1.05, 0.006, 0.02)) for y in (-0.3, 0.0, 0.3)]), k=0.0)
    return unitf(skin(s, 72, 700))


def chest_lid():
    """A chest's lid (2.26 x 0.6 x 1.6): a barrel vault, iron bands over it."""
    vault = Intersect(Capsule((-1.08, -0.2, 0), (1.08, -0.2, 0), 0.78), HalfSpace((0, -0.22, 0), (0, -1, 0)))
    bands = [Intersect(Capsule((x - 0.08, -0.2, 0), (x + 0.08, -0.2, 0), 0.81), HalfSpace((0, -0.22, 0), (0, -1, 0))) for x in (-0.8, 0.8)]
    return unitf(skin(Union([vault] + bands), 72, 700))


def tongue():
    """A long tongue (0.55 x 0.16 x 1.43: along Z, tip at -Z): flat, a groove, a rounded tip."""
    s = Union([Ellipsoid((0, 0, 0.1), (0.27, 0.07, 0.6)), Sphere((0, 0, -0.5), 0.2)], k=0.15)
    s = Carve(s, Capsule((0, 0.08, 0.6), (0, 0.08, -0.5), 0.03), k=0.02)
    return unitf(skin(s, 72, 500))


def spine_z():
    """A backbone (0.81 x 0.81 x 8.1: along Z): vertebrae with their spines up."""
    parts = []
    n = 12
    for i in range(n):
        z = -0.5 + (i + 0.5) / n
        parts.append(Ellipsoid((0, 0, z), (0.3, 0.26, 0.032)))
        parts.append(Cone((0, 0.1, z), (0, 0.48, z + 0.02), 0.05, 0.015))
        parts.append(M(Cone((0.1, 0, z), (0.42, 0.05, z), 0.035, 0.015)))
    parts.append(Capsule((0, 0, -0.5), (0, 0, 0.5), 0.14))
    s = Union(parts, k=0.02)
    return unitf(skin(s, 96, 900))


def spine_y():
    v, f = spine_z()
    return swap_axes(v, "xzy"), f


def pelvis():
    """A skeleton's pelvis (0.89 x 0.3 x 0.43): two wings of bone round the base of the spine."""
    s = Union([
        M(Ellipsoid((0.25, 0.02, 0.02), (0.2, 0.14, 0.17), R=sdf.rot(0, 0, 25))),
        Torus((0, -0.05, -0.02), 0.13, 0.04, "y"),
        Capsule((0, 0.12, 0.1), (0, -0.1, 0.12), 0.06),
    ], k=0.06)
    s = Carve(s, M(Sphere((0.25, 0.02, -0.12), 0.07)), k=0.03)
    return unitf(skin(s, 72, 600))


# ── a boss's extra detail (Hunter/Monsters.bossDetail asks for these with MeshRole) ──────────
def crown_spiked():
    """A boss's crown (about 1.0 x 0.55 x 1.0): a heavy open band with a rolled rim at its foot and
    a bead along its top, tall jagged points of three heights all round, a gem set in front."""
    band = Carve(Cylinder((0, -0.3, 0), 0.5, 0.1, e=0.02), Cylinder((0, -0.3, 0), 0.43, 0.2))
    parts = [band, Torus((0, -0.39, 0), 0.47, 0.04, "y"), Torus((0, -0.2, 0), 0.47, 0.025, "y")]
    n = 9
    for k in range(n):
        a = 2 * math.pi * k / n - math.pi / 2
        h = (0.6, 0.38, 0.48)[k % 3] + (0.1 if k == 0 else 0.0)
        c, sn = math.cos(a), math.sin(a)
        parts.append(Cone((c * 0.465, -0.24, sn * 0.465), (c * 0.5, -0.24 + h, sn * 0.5), 0.07, 0.006))
        parts.append(Sphere((c * 0.5, -0.17, sn * 0.5), 0.045))
    parts.append(Ellipsoid((0, -0.29, -0.5), (0.065, 0.075, 0.045)))
    return unitf(skin(Union(parts, k=0.015), 96, 1600))


def pauldron_boss():
    """A boss's pauldron (about 1.4 x 0.75 x 1.4, on the arm's top): three layered lames over the
    shoulder, a rolled rim, a row of spikes along its crest; hollow underneath."""
    shell = Union([
        Ellipsoid((0, 0.0, 0), (0.66, 0.42, 0.66)),
        Ellipsoid((0, -0.12, 0), (0.7, 0.3, 0.7)),
        Ellipsoid((0, -0.24, 0), (0.72, 0.22, 0.72)),
    ], k=0.015)
    shell = Intersect(shell, HalfSpace((0, -0.3, 0), (0, -1, 0)))
    shell = Carve(shell, Ellipsoid((0, -0.32, 0), (0.58, 0.48, 0.58)), k=0.02)
    rim = Torus((0, -0.29, 0), 0.68, 0.045, "y")
    spikes = [Cone((x, 0.18 - abs(x) * 0.3, 0.02), (x * 1.25, 0.78 - abs(x) * 0.5, 0.08), 0.11, 0.006) for x in (-0.32, 0.0, 0.32)]
    return unitf(skin(Union([shell, rim] + spikes, k=0.02), 84, 1500))


def core_rune():
    """A glowing rune-core set in a boss's chest (about 0.7 x 0.7 x 0.3, thin along Z): a cut
    stone in a ring, four points round it."""
    parts = [
        Torus((0, 0, 0), 0.36, 0.07, "z"),
        Ellipsoid((0, 0, -0.04), (0.24, 0.24, 0.16)),
    ]
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        parts.append(Cone((math.cos(a) * 0.4, math.sin(a) * 0.4, 0), (math.cos(a) * 0.6, math.sin(a) * 0.6, 0), 0.07, 0.008))
    s = Union(parts, k=0.02)
    s = Intersect(s, Box((0, 0, 0), (0.7, 0.7, 0.12), r=0.04))
    return unitf(skin(s, 84, 900))


def spine_ridge():
    """A ridge of spines down a boss beast's back (about 0.6 x 0.7 x 3.0, along Z, the front at
    -Z): back-swept blades on a ridge, tallest over the shoulders."""
    parts = [Ellipsoid((0, -0.3, 0), (0.22, 0.1, 1.5))]
    n = 8
    for i in range(n):
        t = i / (n - 1)
        z = -1.35 + 2.7 * t
        h = 0.55 * (0.45 + 0.55 * math.sin(math.pi * (0.15 + 0.7 * t)))
        parts.append(Cone((0, -0.28, z), (0, -0.28 + h, z + 0.22), 0.13, 0.008))
    s = Warp(Union(parts, k=0.04), lambda P: P * np.array([1.0 / 0.55, 1.0, 1.0]), pad=0.05, scale=0.55)
    return unitf(skin(s, 110, 900))


def wing_ragged(right=True):
    """A boss's torn wing (as wing_r/wing_l: in the X-Z plane, the root at -X, the leading edge at
    -Z): finger bones to claws, the membrane between them torn into ragged tongues."""
    def outline(u):
        x = -0.5 + u
        front = -0.5 + 0.06 * u
        span = 1.0 - 0.72 * u ** 1.3
        lobes = 0.3 * abs(math.sin(u * math.pi * 4.0)) * (1 - 0.6 * u)
        tears = 0.1 * max(0.0, math.sin(u * 41.0)) + 0.06 * max(0.0, math.sin(u * 23.0 + 1.3))
        back = front + span - lobes - tears * (1 - u * 0.5)
        return x, front, max(front + 0.04, back)

    def thick(x, z, v):
        bone = 1.0 - smoothstep(0.0, 0.14, v)
        finger = max(0.0, 1.0 - abs(math.sin(((x + 0.5) * math.pi * 4.0))) * 7) * 0.6
        return 0.14 + 0.36 * max(bone, finger)

    v, f = slab(outline, 52, 8, thick)
    v = swap_axes(v, "xzy")
    if not right:
        v = [[-p[0], p[1], p[2]] for p in v]
        f = [list(reversed(face)) for face in f]
    return v, f


def horn_ram():
    """A great horn (about 0.6 x 1.2 x 0.6): from its root at the bottom it sweeps up and out (+X)
    and curls over and down, ridged with growth rings (the left one is the right turned round)."""
    path = []
    n = 30
    for i in range(n + 1):
        t = i / n
        a = math.radians(220 - 330 * t)
        r = 0.5 * (1 - 0.62 * t)
        path.append((0.08 + r * math.cos(a), 0.02 + r * math.sin(a), 0.0))  # (flat: the left horn is the right turned round)
    rad = lambda t: (0.19 * (1 - t) ** 0.85 + 0.012) * (1 + 0.07 * math.sin(t * 70))
    return sweep_tube(path, rad, seg=12, up=(0, 0, 1))


# ── the fifth set, continued: hoods, armour, clawed arms, golems ───────────────────────────
def hood_cowl():
    """A hood up over the head (a monster's 1.3 x 1.4 x 1.3 head-box; a Hunter's hood 1.55 x 1.5 x
    1.0 over the back of the head): a cloth shell with thickness, the face's opening at the front
    with a soft rolled edge, a peak at the crown, the fall of cloth to the shoulders at the back."""
    outer = Union([
        Ellipsoid((0, 0.02, 0.04), (0.5, 0.5, 0.47)),
        Cone((0, 0.36, -0.12), (0, 0.5, 0.08), 0.1, 0.03),
        Ellipsoid((0, -0.3, 0.2), (0.46, 0.22, 0.3)),
    ], k=0.08)
    s = Carve(outer, Ellipsoid((0, -0.1, -0.02), (0.4, 0.46, 0.39)), k=0.03)
    s = Carve(s, Ellipsoid((0, -0.04, -0.52), (0.33, 0.36, 0.3)), k=0.06)
    s = Intersect(s, HalfSpace((0, -0.47, 0), (0, -1, 0)), k=0.03)
    s = Displace(s, lambda P: 0.008 * np.sin(np.arctan2(P[:, 0], P[:, 2] + 0.2) * 9) * np.clip(0.2 - P[:, 1], 0, 1), 0.01)
    return unitf(skin(s, 104, 1100))


def groove(s, axis, at, depth=0.03, width=0.025):
    """A seam cut round a solid where `axis` (0, 1, 2) is `at`: shallow, it never cuts through."""
    return Displace(s, lambda P: -depth * np.exp(-((P[:, axis] - at) / width) ** 2), depth)


def armor_plate():
    """Plate armour round a chest or a beast's back (an orc chief's 2.2 x 1.4 x 1.3): a shell with
    rolled rims at top and bottom following its curve, a ridge down its front over the chest's two
    plates, lames below, rivets along the top."""
    shell = Box((0, 0, 0), (1.0, 0.6, 0.6), r=0.42)
    lip = Box((0, 0, 0), (1.035, 0.64, 0.635), r=0.44)
    rims = Union([Intersect(lip, Box((0, y, 0), (2, 0.05, 2))) for y in (0.55, -0.56)])
    s = Union([
        shell, rims,
        M(Ellipsoid((0.4, 0.12, -0.44), (0.44, 0.36, 0.2))),
        Capsule((0, 0.46, -0.61), (0, -0.48, -0.62), 0.045),
    ] + [Sphere((x, 0.5, -0.6 + abs(x) * 0.12), 0.04) for x in (-0.6, -0.3, 0.3, 0.6)], k=0.03)
    for y in (-0.2, -0.37):
        s = groove(s, 1, y, 0.02, 0.012)
    return unitf(skin(s, 96, 1500))


def claw_hand():
    """A clawed arm (a lycan's, a troll's, a ghoul's: 0.55 x 2.2 x 0.55): the arm down to a big
    knuckled hand and three long hooked claws."""
    parts = [
        Ellipsoid((0, 0.82, 0), (0.27, 0.28, 0.27)),
        Cone((0, 0.78, 0), (0, 0.12, 0.02), 0.22, 0.17),
        Ellipsoid((0, 0.45, -0.03), (0.2, 0.32, 0.19)),
        Cone((0, 0.1, 0.02), (0, -0.55, -0.02), 0.19, 0.13),
        Ellipsoid((0, -0.15, 0.0), (0.21, 0.35, 0.2)),
        Box((0, -0.7, -0.02), (0.2, 0.15, 0.16), r=0.1),
    ]
    body = Union(parts, k=0.16)
    claws = []
    for x in (-0.12, 0.0, 0.12):
        pts = [(x, -0.78, -0.08), (x * 1.15, -0.95, -0.14), (x * 1.25, -1.07, -0.24), (x * 1.3, -1.1, -0.33)]
        rad = [0.06, 0.045, 0.025, 0.004]
        claws += [Cone(pts[i], pts[i + 1], rad[i], rad[i + 1]) for i in range(3)]
    return unitf(skin(Union([body] + claws, k=0.02), 96, 1300))


def rough(s, amp=0.035, freq=5.0, seed=0.0):
    return Displace(s, lambda P: amp * sdf.noise3(P, freq, seed) + amp * 0.4 * sdf.noise3(P, freq * 2.7, seed + 3.1), amp * 1.5)


def head_golem():
    """A golem's head (1.14 x 0.95 x 1.04): a block of rough stone, a heavy brow, a jaw slab."""
    s = Union([
        Box((0, 0.05, 0.02), (0.5, 0.38, 0.46), r=0.16),
        Box((0, 0.2, -0.36), (0.52, 0.09, 0.12), r=0.06),
        Box((0, -0.3, -0.08), (0.4, 0.13, 0.38), r=0.08),
    ], k=0.04)
    s = Carve(s, M(Box((0.22, 0.06, -0.5), (0.13, 0.06, 0.1), r=0.04)), k=0.02)
    return unitf(skin(rough(s, 0.03, 6.0, 1.0), 64, 1000))


def torso_golem():
    """A golem's body (2.85 x 2.47 x 1.71): a great chest of stone, shoulder boulders at its top
    corners, a narrower block below, cracks across it."""
    s = Union([
        Box((0, 0.25, 0), (1.25, 0.85, 0.8), r=0.35),
        M(Ellipsoid((1.0, 0.78, 0.05), (0.45, 0.45, 0.62))),
        Box((0, -0.75, 0.0), (0.95, 0.45, 0.7), r=0.3),
        Ellipsoid((0, 0.35, -0.55), (0.85, 0.55, 0.3)),
    ], k=0.12)
    s = Carve(s, Union([Box((0.3, 0.1, -0.8), (0.02, 0.5, 0.2), R=sdf.rot(0, 0, 20)), Box((-0.5, -0.5, -0.75), (0.4, 0.02, 0.2), R=sdf.rot(0, 0, -10))]), k=0.02)
    return unitf(skin(rough(s, 0.06, 2.4, 2.0), 72, 1500))


def arm_golem():
    """A golem's arm (1.14 x 2.85 x 1.14): a shoulder boulder, a stone upper arm, a forearm that
    swells toward the fist (its own part), seams between the stones."""
    s = Union([
        Ellipsoid((0, 1.05, 0), (0.55, 0.42, 0.55)),
        Box((0, 0.45, 0), (0.4, 0.5, 0.4), r=0.15),
        Box((0, -0.65, 0), (0.52, 0.72, 0.52), r=0.2),
    ], k=0.06)
    s = groove(s, 1, -0.02, 0.05, 0.03)
    return unitf(skin(rough(s, 0.04, 3.5, 3.0), 72, 1100))


def leg_golem():
    """A golem's leg (1.14 x 1.9 x 1.14): a pillar of stone, a knee stone, a broad foot."""
    s = Union([
        Box((0, 0.45, 0), (0.48, 0.5, 0.48), r=0.18),
        Ellipsoid((0, 0.0, -0.1), (0.42, 0.3, 0.42)),
        Box((0, -0.55, -0.06), (0.56, 0.4, 0.6), r=0.18),
    ], k=0.06)
    s = groove(s, 1, 0.12, 0.05, 0.03)
    return unitf(skin(rough(s, 0.04, 3.5, 4.0), 72, 1000))


# ── the R6 body, sculpted (the fourth set's body_head and body_torso, remade) ───────────────────
def body_head():
    """A Hunter's head (the R6 head part, 1.25 a side): still the R6 head's rounded block, now a
    skull rounder at the back, a jaw, a chin and cheeks, ears, and a neck down into the torso. The
    front is flat where the face is drawn (R6Rig's FacePlate: the eyes at about y 0, the mouth at
    -0.29; MeshLibrary settles the plate onto it), and the crown stays inside the haircuts' shell
    (kit.head_radius)."""
    skull = Union([
        Box((0, 0.1, 0.02), (0.56, 0.49, 0.57), r=0.4),          # the cranium: R6's rounded block
        Ellipsoid((0, 0.12, 0.1), (0.56, 0.49, 0.51)),           # the back of the skull, rounder
        Box((0, -0.05, -0.2), (0.53, 0.41, 0.42), r=0.3),        # the face (its front flat)
        Box((0, -0.3, -0.17), (0.43, 0.17, 0.41), r=0.17),       # the jaw
        Ellipsoid((0, -0.43, -0.44), (0.2, 0.09, 0.15)),         # the chin
        M(Ellipsoid((0.37, -0.15, -0.37), (0.2, 0.18, 0.22))),   # cheeks
        Cone((0, -0.32, 0.1), (0, -0.72, 0.06), 0.27, 0.3),      # the neck
    ], k=0.13)
    ears = M(Ellipsoid((0.555, -0.03, 0.08), (0.08, 0.17, 0.12), R=sdf.rot(0, -12, 0)))
    s = Union([skull, ears], k=0.035)
    s = Carve(s, M(Ellipsoid((0.625, -0.03, 0.07), (0.035, 0.1, 0.06))), k=0.02)  # the bowl of the ear
    s = Intersect(s, HalfSpace((0, -0.625, 0), (0, -1, 0)))  # the neck's foot on the torso
    return skin(s, 96, 1150)


def torso_shape():
    """The torso's solid (body_torso; torso_shell is cut from the same)."""
    s = Union([
        Box((0, 0.2, 0.0), (0.93, 0.7, 0.45), r=0.3),            # the ribcage
        Box((0, -0.3, 0.0), (0.84, 0.5, 0.44), r=0.3),           # the flanks, narrowing to the waist
        M(Ellipsoid((0.7, 0.66, 0.0), (0.32, 0.3, 0.45))),       # the shoulders
        M(Cone((0.12, 0.93, 0.04), (0.72, 0.8, 0.02), 0.16, 0.12)),  # the trapezius
        M(Ellipsoid((0.42, 0.42, -0.27), (0.44, 0.31, 0.22))),   # pectorals
        Ellipsoid((0, -0.42, -0.04), (0.74, 0.55, 0.44)),        # the belly
        Box((0, -0.82, 0.0), (0.87, 0.2, 0.46), r=0.18),         # the waist, under the hips
        M(Ellipsoid((0.47, 0.42, 0.25), (0.34, 0.36, 0.2))),     # shoulder blades
        Cone((0, 0.8, 0.04), (0, 1.1, 0.04), 0.31, 0.29),        # the base of the neck
    ], k=0.18)
    s = Carve(s, Capsule((0, 0.72, 0.53), (0, -0.65, 0.5), 0.04), k=0.06)   # the spine
    s = Carve(s, Capsule((0, 0.62, -0.5), (0, 0.2, -0.5), 0.025), k=0.05)   # the sternum
    return Intersect(s, Box((0, 0, 0), (1.2, 1.0, 0.8)))


def fit_torso(v):
    v = fit_unit(v)
    return [[p[0] * 2.0, p[1] * 2.0, p[2] * 1.0] for p in v]


def body_torso():
    """The R6 torso (2 x 2 x 1): a chest with pectorals and a groove down the sternum, collar
    muscles rising from the shoulders to the base of the neck, shoulder blades and a groove down
    the spine, a belly over a waist a little narrower than the chest (its foot under the hips
    piece). Its sides are where the arms turn: they stay full."""
    v, f = skin(torso_shape(), 110, 1100)
    return fit_torso(v), f


# ── the fifth set, continued: the floating dead (wraiths, liches, the Hollow King) ───────────
def robe():
    """A floating robe (a wraith's 2 x 3.2 x 1.6): narrow at the shoulders, falling to a wide
    hem in deep folds, the hem torn into ragged tongues."""
    def fn(P):
        x, y, z = P[:, 0], P[:, 1], P[:, 2]
        a = np.arctan2(z, x)
        t = np.clip((0.5 - y), 0, 1)  # 0 at the shoulders, 1 at the hem
        return 0.05 * np.sin(a * 9 + y * 1.5) * (0.2 + 0.8 * t) + 0.02 * np.sin(a * 17) * t

    body = Union([
        Cone((0, 0.38, 0.02), (0, -0.44, 0.0), 0.31, 0.5),
        M(Ellipsoid((0.26, 0.36, 0.0), (0.22, 0.14, 0.28))),
    ], k=0.08)
    body = Displace(body, fn, 0.08)
    body = Intersect(body, HalfSpace((0, 0.48, 0), (0, 1, 0)), k=0.04)

    def hem(P):
        a = np.arctan2(P[:, 2], P[:, 0])
        return 0.07 * np.abs(np.sin(a * 5.5)) + 0.03 * np.sin(a * 13 + 1.0)

    cut = Displace(HalfSpace((0, -0.47, 0), (0, -1, 0)), lambda P: -hem(P), 0.1)
    return unitf(skin(Intersect(body, cut, k=0.01), 96, 1600))


def sleeve():
    """A robe's hanging sleeve (a wraith's 0.6 x 2.2 x 0.6): narrow at the shoulder, widening to
    a deep open cuff, folds down it."""
    s = Union([
        Cone((0, 0.42, 0), (0, -0.38, -0.02), 0.2, 0.29),
        Ellipsoid((0, -0.4, -0.02), (0.3, 0.1, 0.3)),
    ], k=0.08)
    s = Displace(s, lambda P: 0.018 * np.sin(np.arctan2(P[:, 2], P[:, 0]) * 6 + P[:, 1] * 3) * (0.5 - P[:, 1]), 0.03)
    s = Carve(s, Cone((0, -0.25, -0.02), (0, -0.6, -0.04), 0.15, 0.25), k=0.03)
    return unitf(skin(s, 96, 900))


def hood_open():
    """A wraith's deep hood (1.5 x 1.4 x 1.5): a peaked cowl over a dark hollow (the Void part and
    the eyes sit in it), its edge drawn forward round the face, falling onto the shoulders."""
    outer = Union([
        Ellipsoid((0, 0.02, 0.06), (0.47, 0.47, 0.46)),
        Cone((0, 0.3, 0.12), (0, 0.5, 0.32), 0.18, 0.03),
        Ellipsoid((0, -0.3, 0.12), (0.48, 0.22, 0.34)),
    ], k=0.1)
    s = Carve(outer, Ellipsoid((0, -0.12, -0.06), (0.37, 0.42, 0.4)), k=0.03)
    s = Carve(s, Ellipsoid((0, -0.04, -0.5), (0.3, 0.36, 0.3)), k=0.06)
    s = Intersect(s, HalfSpace((0, -0.47, 0), (0, -1, 0)), k=0.03)
    return unitf(skin(s, 96, 1300))


def belly_scales():
    """A lizard's or a kobold's belly (0.47 x 0.79 x 0.05, thin along Z): an oval plate of broad
    scales in rows, each row's lower edge standing proud."""
    def outline(u):
        x = -0.5 + u
        h = 0.5 * math.sqrt(max(0.0, 1 - (2 * x) ** 2)) ** 0.6
        return x, -max(0.02, h * 0.95), max(0.02, h)

    def thick(x, y, v):
        rows = (v * 7) % 1.0
        return 0.3 + 0.2 * rows ** 2

    v, f = slab(outline, 14, 28, thick)
    return v, f


def wisp():
    """The ghostly trail under a wraith (1.6 x 0.8 x 1.4): a twisting tail of mist narrowing
    to a point, the tongues of it trailing back."""
    v, f = flame_core()
    return [[p[0], -p[1], p[2]] for p in v], [list(reversed(face)) for face in f]


# ── the seventh set: the player's model (Hunter/R6Rig asks for these with a part's MeshStyle) ──
# The gear tiers' plate (a sculpted and an ornate cuirass, round, layered and winged pauldrons, a
# gorget, tassets, greaves, an ornate belt), helms with a crest and great helms, a peaked hood, a
# half mask, an ornate circlet, a mitre, a pointed hat, a long coat's skirt; the accessories' mana
# crystal pendant, guild badge and licence card; a body for each build, open hands, a nose; and
# the sculpted haircuts (hair_*, further down). Each is modelled in the space of the part that
# wears it (X right, Y up, -Z forward) at about its size, so the stretch to the part is small.
def squeeze(vf, tris):
    """Decimate a mesh again until it's near `tris` triangles (thin shells resist one pass)."""
    v, f = vf
    for _ in range(4):
        have = sum(len(p) - 2 for p in f)
        if have <= tris * 1.15:
            break
        me = bpy.data.meshes.new("_sq")
        me.from_pydata([tuple(p) for p in v], [], [tuple(x) for x in f])
        me.validate(clean_customdata=False)
        ob = bpy.data.objects.new("_sq", me)
        bpy.context.scene.collection.objects.link(ob)
        mod = ob.modifiers.new("decimate", "DECIMATE")
        mod.ratio = tris / have
        mod.use_collapse_triangulate = True
        dg = bpy.context.evaluated_depsgraph_get()
        out = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
        v = [list(p.co) for p in out.vertices]
        f = [list(p.vertices) for p in out.polygons]
        bpy.data.objects.remove(ob)
        bpy.data.meshes.remove(me)
        bpy.data.meshes.remove(out)
    return v, f


def skin_to(shape, res, tris):
    return squeeze(skin(shape, res, tris), tris)


class Fn(sdf.Shape):
    """A solid given by a function of the points (its distance, roughly) inside a box."""

    def __init__(self, fn, lo, hi):
        self.fn, self.lo, self.hi = fn, np.asarray(lo, dtype=np.float64), np.asarray(hi, dtype=np.float64)

    def d(self, P):
        return self.fn(P)

    def bounds(self):
        return self.lo, self.hi


def torso_build(kind):
    """The torso's solid for a build (body_torso_<kind>): slim narrows the chest and the waist;
    athletic squares the chest, cuts the abdomen and tapers to the waist; broad widens the
    shoulders and the chest; heavy rounds out a barrel chest and a belly."""
    P = {
        "slim": dict(rib=(0.86, 0.68, 0.42), flank=(0.74, 0.5, 0.41), sh=(0.26, 0.26, 0.4), pec=(0.38, 0.27, 0.18), belly=(0.64, 0.5, 0.4), waist=0.8),
        "athletic": dict(rib=(0.93, 0.7, 0.46), flank=(0.76, 0.5, 0.42), sh=(0.33, 0.31, 0.45), pec=(0.46, 0.32, 0.25), belly=(0.66, 0.5, 0.4), waist=0.82, abs=True),
        "broad": dict(rib=(0.96, 0.72, 0.47), flank=(0.84, 0.5, 0.45), sh=(0.38, 0.36, 0.47), pec=(0.48, 0.34, 0.26), belly=(0.76, 0.55, 0.44), waist=0.87),
        "heavy": dict(rib=(0.95, 0.7, 0.48), flank=(0.92, 0.5, 0.48), sh=(0.34, 0.32, 0.46), pec=(0.46, 0.32, 0.24), belly=(0.9, 0.62, 0.52), waist=0.92),
    }[kind]
    rib, flank, sh, pec, belly = P["rib"], P["flank"], P["sh"], P["pec"], P["belly"]
    s = Union([
        Box((0, 0.2, 0.0), rib, r=0.3),
        Box((0, -0.3, 0.0), flank, r=0.3),
        M(Ellipsoid((0.98 - sh[0], 0.66, 0.0), sh)),
        M(Cone((0.12, 0.93, 0.04), (0.72, 0.8, 0.02), 0.16 if kind != "broad" else 0.19, 0.12)),
        M(Ellipsoid((0.42, 0.42, -0.27), pec)),
        Ellipsoid((0, -0.42, -0.04 - (0.05 if kind == "heavy" else 0.0)), belly),
        Box((0, -0.82, 0.0), (P["waist"], 0.2, 0.46), r=0.18),
        M(Ellipsoid((0.47, 0.42, 0.25), (0.34, 0.36, 0.2))),
        Cone((0, 0.8, 0.04), (0, 1.1, 0.04), 0.31, 0.29),
    ], k=0.18)
    s = Carve(s, Capsule((0, 0.72, 0.53), (0, -0.65, 0.5), 0.04), k=0.06)
    s = Carve(s, Capsule((0, 0.62, -0.5), (0, 0.2, -0.5), 0.025), k=0.05)
    if P.get("abs"):
        for y in (0.0, -0.22, -0.44):
            s = Carve(s, Capsule((-0.3, y, -0.5), (0.3, y, -0.5), 0.022), k=0.04)
        s = Carve(s, Capsule((0, 0.08, -0.52), (0, -0.6, -0.48), 0.02), k=0.04)
    return Intersect(s, Box((0, 0, 0), (1.2, 1.0, 0.8)))


def body_torso_build(kind):
    v, f = skin_to(torso_build(kind), 110, 1100)
    return fit_torso(v), f


def body_arm_thick(right=True):
    """A thick arm (broad and heavy builds): a rounder deltoid, a full biceps and forearm, a
    heavier wrist; the same shoulder turned about the joint as body_arm."""
    seg = 20
    keys = [
        (-1.0, (0.27, 0.27, 0.27, 2.3, 2.3)),
        (-0.88, (0.31, 0.31, 0.31, 2.4, 2.4)),
        (-0.74, (0.36, 0.36, 0.36, 2.5, 2.5)),
        (-0.56, (0.41, 0.4, 0.4, 2.6, 2.6)),
        (-0.4, (0.44, 0.43, 0.43, 2.8, 2.7)),
        (-0.24, (0.42, 0.41, 0.45, 2.8, 2.7)),
        (-0.06, (0.44, 0.44, 0.43, 2.9, 2.7)),
        (0.14, (0.47, 0.49, 0.45, 3.1, 2.6)),
        (0.32, (0.495, 0.5, 0.48, 3.5, 2.5)),
        (0.5, (0.5, 0.5, 0.5, 3.9, 2.5)),
    ]

    def ring_at(y):
        w, zf, zb, n_in, n_out = cubic(keys, y)
        pts = []
        for i in range(seg):
            a = 2 * math.pi * i / seg
            c, s = math.cos(a), math.sin(a)
            e = 2.0 / (n_out if c >= 0 else n_in)
            pts.append([w * spow(c, e), y, (zb if s > 0 else zf) * spow(s, e)])
        return pts

    rings = [ring_at(y) for y in (-1.0, -0.92, -0.8, -0.66, -0.52, -0.38, -0.24, -0.1, 0.04, 0.2, 0.36, 0.5)]
    top = rings[-1]
    for k in range(1, 6):
        th = math.radians(90.0 * k / 6)
        rings.append([[x, 0.5 + abs(z) * math.sin(th), math.copysign(abs(z) * math.cos(th), z) if abs(z) > 1e-9 else 0.0] for (x, y, z) in top])
    rings.append([[x, 0.5 + abs(z), 0.0] for (x, y, z) in top])
    v, f = loft(rings, True, False)
    if not right:
        v, f = mirror_x((v, f))
    return v, f


def hand_rest(right=True):
    """A hand at rest (the fist's box: the back of the hand +X, the palm -X, the thumb at the front,
    the wrist at the top): the fingers together and loosely curled toward the palm, the thumb along
    the index finger. Modelled as the right hand."""
    parts = []
    # the back of the hand and the palm, cupped a little, softly rounded at the knuckles
    blk = rbox(0.15, 0.19, 0.31, (0.11, 0.12, 0.14, 0.1, 0.14, 0.14), k=2, support=False)
    blk = remap(blk[0], lambda x, y, z: (x - 0.06 * (z / 0.31) ** 2 + 0.03 * smoothstep(0.0, -0.19, y), y, z)), blk[1]
    parts.append(moved(blk, dx=0.1, dy=0.14))
    parts.append(moved(lathe([(-0.5, 0.42), (0.0, 0.46), (0.5, 0.48)], 10, "y"), dx=0.08, dy=0.38, sx=0.36, sy=0.2, sz=0.5))
    # four fingers: down from the knuckles, then curling in toward the palm (the index least)
    for k, (z, length, curl) in enumerate(((-0.225, 0.92, 0.8), (-0.075, 1.0, 0.9), (0.075, 0.96, 1.0), (0.215, 0.8, 1.1))):
        L = 0.36 * length
        a = (0.12, -0.02, z)
        b = (0.13, -0.02 - L * 0.55, z * 1.02)
        c = (0.12 - 0.3 * L * curl, -0.02 - L * 0.95, z * 1.04)
        path = []
        for i in range(7):
            t = i / 6
            path.append(tuple((1 - t) ** 2 * a[j] + 2 * (1 - t) * t * b[j] + t * t * c[j] for j in range(3)))
        parts.append(sweep_tube(path, lambda t: 0.09 - 0.022 * t, seg=7, up=(0, 0, 1)))
    # the thumb along the front of the index finger, its tip turned in
    tpath = [(0.06, 0.24, -0.28), (-0.04, 0.14, -0.36), (-0.1, 0.03, -0.37), (-0.12, -0.08, -0.32)]
    parts.append(sweep_tube(tpath, lambda t: 0.1 - 0.025 * t, seg=7, up=(0, 0, 1)))
    v, f = merge(*parts)
    # (into the fist's own box, so the same part places either)
    hv, _ = hand(True)
    lo = [min(p[k] for p in hv) for k in range(3)]
    hi = [max(p[k] for p in hv) for k in range(3)]
    vlo = [min(p[k] for p in v) for k in range(3)]
    vhi = [max(p[k] for p in v) for k in range(3)]
    v = [[lo[k] + (p[k] - vlo[k]) / max(1e-6, vhi[k] - vlo[k]) * (hi[k] - lo[k]) for k in range(3)] for p in v]
    if not right:
        v, f = mirror_x((v, f))
    return v, f


def face_nose():
    """A nose on the flat of the face (its back flat against it, the tip forward at -Z): a bridge
    from between the eyes, a rounded tip and the wings of the nostrils."""
    s = Union([
        Cone((0, 0.42, 0.3), (0, -0.12, -0.22), 0.1, 0.16),
        Sphere((0, -0.2, -0.24), 0.2),
        M(Ellipsoid((0.2, -0.28, -0.04), (0.14, 0.13, 0.18))),
    ], k=0.08)
    s = Carve(s, M(Ellipsoid((0.11, -0.44, -0.12), (0.06, 0.05, 0.07))), k=0.03)
    s = Intersect(s, HalfSpace((0, 0, 0.36), (0, 0, 1)))
    return unitf(skin_to(s, 56, 320))


def shell_of(outer, inner, k=0.02):
    return Carve(outer, inner, k=k)


def cuirass_muscle():
    """A sculpted cuirass (the torso's whole shell, 2.14 x 1.84 x 1.2): the breast raised over the
    pectorals, a ridge down the sternum, the abdomen in three bands, the hem flaring over the hips,
    the neck and the arms open."""
    outer = Union([
        Box((0, 0.05, 0.0), (1.0, 0.86, 0.5), r=0.36),
        M(Ellipsoid((0.4, 0.38, -0.34), (0.46, 0.34, 0.26))),
        Ellipsoid((0, -0.35, -0.2), (0.78, 0.5, 0.36)),
        Box((0, -0.82, 0.0), (1.06, 0.12, 0.56), r=0.1),
    ], k=0.14)
    outer = Carve(outer, Capsule((0, 0.62, -0.62), (0, -0.1, -0.58), 0.03), k=0.04)
    for y in (-0.18, -0.42):
        outer = Carve(outer, Capsule((-0.36, y, -0.6), (0.36, y, -0.6), 0.025), k=0.05)
    s = Carve(outer, Box((0, 0.0, 0.0), (0.9, 1.2, 0.4), r=0.3), k=0.03)
    s = Carve(s, Cylinder((0, 0.9, 0.0), 0.36, 0.3), k=0.05)
    s = Carve(s, M(Ellipsoid((1.05, 0.45, 0.0), (0.18, 0.42, 0.42))), k=0.05)
    return unitf(skin_to(Intersect(s, Box((0, 0, 0), (1.1, 0.92, 0.62))), 110, 950))


def cuirass_ornate():
    """A legendary cuirass (2.18 x 1.88 x 1.24): the sculpted breast with a raised keel down the
    front, a socket for a glowing core, three layered plates over the belly, a rolled rim at the
    neck, wing-shaped flares over the chest and channels cut for runes."""
    outer = Union([
        Box((0, 0.05, 0.0), (1.0, 0.86, 0.5), r=0.36),
        M(Ellipsoid((0.4, 0.38, -0.34), (0.47, 0.35, 0.27))),
        Capsule((0, 0.7, -0.6), (0, -0.2, -0.58), 0.07),
        Torus((0, 0.82, 0.0), 0.42, 0.07, "y"),
        M(Cone((0.25, 0.62, -0.55), (0.9, 0.82, -0.3), 0.06, 0.02)),
    ], k=0.12)
    for i, y in enumerate((-0.18, -0.42, -0.66)):
        outer = Union([outer, Box((0, y, -0.02), (0.86 + i * 0.06, 0.1, 0.52 + i * 0.03), r=0.08)], k=0.03)
    outer = Carve(outer, Torus((0, 0.42, -0.66), 0.2, 0.03, "z"), k=0.02)
    for sx in (-1, 1):
        outer = Carve(outer, Capsule((sx * 0.2, 0.25, -0.68), (sx * 0.55, -0.05, -0.6), 0.022), k=0.03)
    s = Carve(outer, Box((0, 0.0, 0.0), (0.9, 1.2, 0.4), r=0.3), k=0.03)
    s = Carve(s, Cylinder((0, 0.95, 0.0), 0.34, 0.3), k=0.05)
    s = Carve(s, M(Ellipsoid((1.05, 0.45, 0.0), (0.18, 0.42, 0.42))), k=0.05)
    return unitf(skin_to(Intersect(s, Box((0, 0, 0), (1.12, 0.94, 0.66))), 120, 1150))


def pauldron_round():
    """A round pauldron (a dome over the shoulder with a rolled rim; leather or plate)."""
    shell = Ellipsoid((0, 0.0, 0), (0.62, 0.42, 0.62))
    shell = Intersect(shell, HalfSpace((0, -0.22, 0), (0, -1, 0)))
    shell = Carve(shell, Ellipsoid((0, -0.2, 0), (0.55, 0.42, 0.55)), k=0.02)
    rim = Torus((0, -0.21, 0), 0.6, 0.05, "y")
    return unitf(skin_to(Union([shell, rim], k=0.02), 60, 420))


def pauldron_layered():
    """Layered plate over the shoulder (the right arm's: the lames step down and out to +X; R6Rig
    turns the left one round): a domed cap, three lames below it, each with a rolled edge."""
    parts = [Intersect(Ellipsoid((0, 0.18, 0), (0.6, 0.36, 0.6)), HalfSpace((0, 0.02, 0), (0, -1, 0)))]
    for i in range(3):
        y = -0.02 - i * 0.17
        cx = 0.08 + i * 0.07
        lame = Intersect(Ellipsoid((cx, y, 0), (0.62 + i * 0.03, 0.26, 0.64 + i * 0.02)), HalfSpace((0, y - 0.07, 0), (0, -1, 0)))
        parts.append(lame)
        parts.append(Torus((cx, y - 0.07, 0), 0.6 + i * 0.03, 0.028, "y", Rm=sdf.rot(0, 0, -6)))
    s = Union(parts, k=0.015)
    s = Carve(s, Ellipsoid((0.05, -0.35, 0), (0.5, 0.6, 0.52)), k=0.02)
    s = Intersect(s, Box((0.1, 0, 0), (0.8, 0.6, 0.8)))
    return unitf(skin_to(s, 90, 760))


def pauldron_winged():
    """A legendary pauldron (the right arm's; R6Rig turns the left round): layered plate with a
    great flange sweeping up and out like a wing at its outer edge, ribbed, and a boss on top."""
    parts = [Intersect(Ellipsoid((0, 0.08, 0), (0.62, 0.36, 0.62)), HalfSpace((0, -0.08, 0), (0, -1, 0)))]
    for i in range(2):
        y = -0.12 - i * 0.16
        parts.append(Intersect(Ellipsoid((0.06 + i * 0.06, y, 0), (0.64 + i * 0.03, 0.24, 0.65)), HalfSpace((0, y - 0.07, 0), (0, -1, 0))))
    # the flange: a curved blade rising from the outer edge, its tips pointing up and back
    for j, z in enumerate((-0.32, 0.0, 0.32)):
        h = 0.62 - abs(z) * 0.55
        parts.append(Cone((0.42, 0.06, z), (0.68, 0.1 + h, z * 1.25 + 0.06), 0.11, 0.015))
    parts.append(Sphere((0.0, 0.36, 0), 0.12))
    s = Union(parts, k=0.04)
    s = Carve(s, Ellipsoid((0.02, -0.4, 0), (0.5, 0.56, 0.52)), k=0.02)
    return unitf(skin_to(s, 100, 900))


def gorget():
    """A gorget (plate round the throat and the top of the chest, 1.6 x 0.4 x 1.3): two lames
    flaring down from a rolled collar, the neck open."""
    parts = [
        Cylinder((0, 0.12, 0), 0.4, 0.09, e=0.03),
        Torus((0, 0.2, 0), 0.4, 0.035, "y"),
        Intersect(Ellipsoid((0, 0.0, 0), (0.66, 0.2, 0.56)), HalfSpace((0, -0.04, 0), (0, -1, 0))),
        Intersect(Ellipsoid((0, -0.12, 0), (0.78, 0.18, 0.64)), HalfSpace((0, -0.16, 0), (0, -1, 0))),
    ]
    s = Union(parts, k=0.02)
    s = Carve(s, Cylinder((0, 0.0, 0), 0.32, 0.5), k=0.02)
    s = Carve(s, Ellipsoid((0, -0.3, 0), (0.66, 0.24, 0.52)), k=0.02)
    return unitf(skin_to(s, 90, 520))


def tassets():
    """Tassets (plates hung from the belt over the hips, 2.34 x 0.86 x 1.34): a band at the waist,
    two front plates, a side plate each side and one behind, each of two lames, flaring out."""
    parts = [Carve(Box((0, 0.36, 0), (1.12, 0.07, 0.64), r=0.06), Box((0, 0.36, 0), (1.0, 0.2, 0.54), r=0.4))]
    plates = [(-0.48, -0.66, 0), (0.48, -0.66, 0), (-1.02, 0.0, 90), (1.02, 0.0, 90), (0, 0.62, 0)]
    for (x, z, turn) in plates:
        w = 0.42 if turn else (0.62 if z > 0 else 0.44)
        for i in range(2):
            y = 0.12 - i * 0.36
            R = sdf.rot(-8 - i * 4 if z < 0 else (8 + i * 4 if z > 0 else 0), turn, (8 + i * 4) * (1 if x > 0 else -1) if turn else 0)
            parts.append(Box((x * (1 + i * 0.04), y, z * (1 + i * 0.05)), (w, 0.2, 0.05), r=0.04, R=R))
    return unitf(skin_to(Union(parts, k=0.01), 110, 820))


def greave():
    """A greave (the shin's plate and the knee's cop, on a leg, 1.1 x 1.06 x 1.14): a half tube
    round the front of the shin, a rolled edge, and over the knee a domed cop with a fan."""
    tube = Carve(Cylinder((0, -0.08, 0), 0.5, 0.44, e=0.06), Cylinder((0, -0.08, 0), 0.43, 0.6))
    tube = Intersect(tube, HalfSpace((0, 0, 0.16), (0, 0, 1)))
    parts = [tube, Torus((0, -0.5, 0), 0.47, 0.03, "y"), Capsule((0, 0.3, -0.5), (0, -0.48, -0.52), 0.035)]
    parts.append(Intersect(Ellipsoid((0, 0.4, -0.38), (0.36, 0.16, 0.2)), HalfSpace((0, 0, -0.2), (0, 0, 1))))
    for x in (-0.24, 0.24):
        parts.append(Ellipsoid((x, 0.38, -0.32), (0.16, 0.14, 0.12)))
    return unitf(skin_to(Union(parts, k=0.03), 96, 620))


def belt_ornate():
    """A wide belt (2.2 x 0.32 x 1.2) with a great buckle plate at the front and studs along it."""
    band = Carve(Box((0, 0, 0), (1.1, 0.13, 0.6), r=0.4), Box((0, 0, 0), (1.03, 0.3, 0.53), r=0.36))
    parts = [band, Box((0, 0.0, -0.6), (0.24, 0.16, 0.05), r=0.04), Torus((0, 0.0, -0.64), 0.13, 0.025, "z")]
    for x in (-0.7, -0.45, 0.45, 0.7):
        parts.append(Sphere((x, 0.0, -0.56), 0.04))
    return unitf(skin_to(Union(parts, k=0.01), 110, 600))


def helm_crested():
    """An open helm with a crest (the back three quarters of the head and the top, the face open at
    the front): a skull with a ridge from brow to nape, a brow rim, flared cheek and neck guards."""
    outer = Union([
        Ellipsoid((0, 0.08, 0.06), (0.5, 0.48, 0.46)),
        Capsule((0, 0.48, -0.32), (0, 0.48, 0.42), 0.06),
        Intersect(Ellipsoid((0, -0.3, 0.2), (0.52, 0.2, 0.34)), HalfSpace((0, -0.46, 0), (0, -1, 0))),
        M(Ellipsoid((0.44, -0.2, -0.12), (0.08, 0.28, 0.2))),
    ], k=0.06)
    s = Carve(outer, Ellipsoid((0, 0.02, 0.04), (0.44, 0.44, 0.41)), k=0.02)
    s = Carve(s, Ellipsoid((0, -0.06, -0.52), (0.34, 0.36, 0.3)), k=0.05)
    s = Union([s, Intersect(Torus((0, 0.1, 0.04), 0.47, 0.03, "y", Rm=sdf.rot(-8, 0, 0)), HalfSpace((0, 0, 0.3), (0, 0, 1)))], k=0.02)
    s = Intersect(s, HalfSpace((0, -0.5, 0), (0, -1, 0)))
    return unitf(skin_to(s, 100, 950))


def helm_great():
    """A great helm (the whole head, closed): a flat-topped barrel, a visor plate with a ridge
    down the face, a rolled brow band and the neck flaring out at the foot."""
    outer = Union([
        Box((0, 0.02, 0.0), (0.5, 0.48, 0.5), r=0.3),
        Ellipsoid((0, 0.22, 0.0), (0.49, 0.32, 0.49)),
        Capsule((0, 0.3, -0.51), (0, -0.4, -0.51), 0.045),
        Torus((0, 0.14, 0.0), 0.5, 0.035, "y"),
        Intersect(Cylinder((0, -0.44, 0), 0.54, 0.06, e=0.03), HalfSpace((0, -0.5, 0), (0, -1, 0))),
    ], k=0.04)
    s = Carve(outer, Box((0, -0.05, 0.0), (0.42, 0.46, 0.42), r=0.26), k=0.02)
    for x in (-0.16, 0.0, 0.16):
        s = Carve(s, Capsule((x, -0.2, -0.56), (x, -0.34, -0.56), 0.02), k=0.01)
    return unitf(skin_to(s, 100, 900))


def hood_peaked():
    """A hood up with a long pointed peak (an assassin's, a ranger's): the cloth shell over the
    head, a deep opening at the front with a rolled edge, the peak falling back from the crown, the
    cloth spread over the shoulders behind."""
    outer = Union([
        Ellipsoid((0, 0.02, 0.06), (0.5, 0.5, 0.46)),
        Cone((0, 0.34, 0.1), (0, 0.42, 0.5), 0.2, 0.02),
        Ellipsoid((0, -0.34, 0.22), (0.5, 0.2, 0.3)),
        Ellipsoid((0, 0.36, -0.2), (0.32, 0.14, 0.26)),
    ], k=0.1)
    s = Carve(outer, Ellipsoid((0, -0.1, 0.02), (0.41, 0.46, 0.39)), k=0.03)
    s = Carve(s, Ellipsoid((0, -0.08, -0.52), (0.31, 0.38, 0.32)), k=0.06)
    s = Intersect(s, HalfSpace((0, -0.48, 0), (0, -1, 0)), k=0.03)
    s = Displace(s, lambda P: 0.01 * np.sin(np.arctan2(P[:, 0], P[:, 2] + 0.2) * 7) * np.clip(0.25 - P[:, 1], 0, 1), 0.012)
    return unitf(skin_to(s, 104, 1000))


def mask_half():
    """A half mask over the nose and the mouth (thin, curved round the face from ear to ear): a
    notch over the bridge of the nose, a ridge down the middle, vents at the mouth."""
    outer = Intersect(Ellipsoid((0, -0.05, 0.42), (0.52, 0.5, 0.64)), HalfSpace((0, 0, 0.2), (0, 0, 1)))
    s = Carve(outer, Ellipsoid((0, -0.05, 0.42), (0.42, 0.6, 0.5)), k=0.01)
    s = Carve(s, Cone((0, 0.5, -0.3), (0, 0.2, -0.2), 0.12, 0.04), k=0.04)
    s = Union([s, Capsule((0, 0.25, -0.2), (0, -0.4, -0.2), 0.03)], k=0.03)
    for x in (-0.16, 0.16):
        s = Carve(s, Capsule((x, -0.18, -0.25), (x * 1.3, -0.3, -0.24), 0.025), k=0.01)
    return unitf(skin_to(Intersect(s, Box((0, -0.02, 0), (0.6, 0.46, 0.7))), 56, 480))


def circlet_ornate():
    """An ornate circlet (a band round the brow, 1.37 x 0.34 x 1.37): a peaked mount at the front
    with a socket for a gem, filigree wings at the temples, a beaded edge."""
    band = Carve(Cylinder((0, -0.06, 0), 0.5, 0.05, e=0.02), Cylinder((0, -0.06, 0), 0.46, 0.2))
    parts = [band, Torus((0, -0.11, 0), 0.49, 0.018, "y")]
    parts.append(Cone((0, -0.06, -0.5), (0, 0.16, -0.5), 0.1, 0.01))
    parts.append(Torus((0, -0.02, -0.52), 0.07, 0.02, "z"))
    for sx in (-1, 1):
        parts.append(Cone((sx * 0.48, -0.04, -0.18), (sx * 0.52, 0.12, 0.05), 0.05, 0.008))
        parts.append(Cone((sx * 0.3, -0.04, -0.4), (sx * 0.38, 0.06, -0.32), 0.04, 0.006))
    return unitf(skin_to(Union(parts, k=0.012), 100, 620))


def mitre():
    """A high priest's mitre: two tall panels peaked at the top, front and back, joined at the
    sides, a split between the peaks, the band at its foot."""
    def panel(z):
        return Intersect(Box((0, 0.0, z), (0.4, 0.5, 0.05), r=0.04), Fn(lambda P: np.abs(P[:, 0]) * 1.25 + P[:, 1] - 0.48, (-0.5, -0.6, -0.6), (0.5, 0.6, 0.6)))
    body = Union([panel(-0.2), panel(0.2), Box((0, -0.36, 0), (0.42, 0.14, 0.26), r=0.12)], k=0.12)
    body = Carve(body, Box((0, -0.2, 0), (0.34, 0.4, 0.14), r=0.1), k=0.02)
    body = Carve(body, Box((0, 0.42, 0), (0.6, 0.2, 0.06)), k=0.02)
    return unitf(skin_to(body, 90, 520))


def hat_pointed():
    """A wizard's pointed hat (2.6 x 1.9 x 2.6): a wide brim drooping a little at its edge, a band,
    and a tall cone that bends back and over at its tip."""
    brim = Intersect(Cylinder((0, -0.88, 0), 1.25, 0.04, e=0.03), Fn(lambda P: P[:, 1] + 0.9 + 0.05 * (np.sqrt(P[:, 0] ** 2 + P[:, 2] ** 2) / 1.25) ** 2 - 0.08, (-1.3, -1.0, -1.3), (1.3, -0.7, 1.3)))
    parts = [brim, Cylinder((0, -0.74, 0), 0.56, 0.12, e=0.05)]
    n = 9
    pts = []
    for i in range(n + 1):
        t = i / n
        pts.append((0.0, -0.7 + 1.45 * t - 0.25 * t ** 3, 0.55 * t ** 2.2))
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n
        parts.append(Cone(pts[i], pts[i + 1], 0.55 * (1 - t0) ** 1.05 + 0.02, 0.55 * (1 - t1) ** 1.05 + 0.02))
    return unitf(skin_to(Union(parts, k=0.06), 110, 700))


def coat_skirt():
    """A long coat's skirt from the waist (2.36 x len x 1.42; modelled at the shin's length): a
    flared tube of cloth open at the front between its two edges, split at the back, its folds
    deepening toward the hem."""
    def fn(P):
        y = P[:, 1]
        t = np.clip((0.9 - y) / 1.8, 0, 1)
        rx, rz = 1.02 + 0.2 * t, 0.6 + 0.12 * t
        a = np.arctan2(P[:, 2], P[:, 0])
        r = np.sqrt((P[:, 0] / rx) ** 2 + (P[:, 2] / rz) ** 2)
        fold = 0.04 * np.sin(a * 9) * t
        shellD = np.abs(r - 1.0 - fold) * 0.55 - 0.035
        top = y - 0.9
        bottom = -0.9 - y
        # (the opening at the front: about 50 degrees, wider at the hem; the slit at the back)
        front = np.abs(np.arctan2(P[:, 0], -P[:, 2])) - (0.32 + 0.3 * t)
        back = np.abs(np.arctan2(P[:, 0], P[:, 2])) - 0.04 * np.clip((-0.1 - y) / 0.8, 0, 1)
        return np.maximum.reduce([shellD, top, bottom, -front, -back * 4])
    s = Fn(fn, (-1.35, -1.0, -0.85), (1.35, 1.0, 0.85))
    return unitf(skin_to(s, 110, 760))


def crystal_pendant():
    """A mana crystal (in Y): a six-sided prism with a long point below and a short one above."""
    seg = 6
    rings = []
    for (y, r) in ((-0.5, 0.0), (-0.12, 0.3), (0.28, 0.3), (0.5, 0.0)):
        rings.append([[r * math.cos(2 * math.pi * i / seg), y, r * math.sin(2 * math.pi * i / seg)] for i in range(seg)])
    return loft(rings, False, False)


def guild_badge():
    """A guild's badge (thin along Z): a shield with a raised rim and a boss at its heart."""
    def outline(u):
        x = -0.5 + u
        top = 0.5 - 0.06 * abs(x) * 2
        bottom = -0.5 + 0.9 * abs(x) ** 1.4 * 1.0
        return x, bottom, top

    def thick(x, y, v):
        rim = 1 - min(1.0, min(v, 1 - v) * 9)
        boss = math.exp(-((x * 2.4) ** 2 + ((y - 0.05) * 2.4) ** 2) * 3)
        return 0.2 + 0.18 * rim + 0.3 * boss

    return slab(outline, 14, 6, thick)


def licence_card():
    """A licence card (thin along Z): rounded corners, a raised photo panel, a chip and a stripe."""
    card = rbox(0.5, 0.34, 0.05, 0.06, k=1, support=False)
    photo = moved(rbox(0.13, 0.17, 0.03, 0.02, k=1, support=False), dx=-0.28, dy=0.03, dz=-0.05)
    chip = moved(rbox(0.08, 0.06, 0.02, 0.015, k=1, support=False), dx=0.25, dy=0.12, dz=-0.04)
    return merge(card, photo, chip)


def halo_ring():
    """A ring of light (a halo, a crown of it): a round torus, its hole along Y."""
    return torus(0.44, 0.06, 40, 8, "y")


# ── the eighth set: wearable accessories (Hunter/Accessories: rings, earrings, pendants, lockets,
# brooches, chains, torcs, goggles, eye masks, visors). Small, so few triangles each. ──
def cord(path, r=0.05, ring=6, closed=False):
    """A round cord along a path of points (a chain, a torc): a ring of `ring` verts at each point,
    square to the path."""
    verts, faces = [], []
    n = len(path)
    for i, p in enumerate(path):
        a = path[(i - 1) % n] if (closed or i > 0) else p
        b = path[(i + 1) % n] if (closed or i < n - 1) else p
        t = [b[k] - a[k] for k in range(3)]
        tl = math.sqrt(sum(c * c for c in t)) or 1.0
        t = [c / tl for c in t]
        up = [0.0, 1.0, 0.0] if abs(t[1]) < 0.9 else [1.0, 0.0, 0.0]
        u = [t[1] * up[2] - t[2] * up[1], t[2] * up[0] - t[0] * up[2], t[0] * up[1] - t[1] * up[0]]
        ul = math.sqrt(sum(c * c for c in u)) or 1.0
        u = [c / ul for c in u]
        w = [t[1] * u[2] - t[2] * u[1], t[2] * u[0] - t[0] * u[2], t[0] * u[1] - t[1] * u[0]]
        for j in range(ring):
            g = 2 * math.pi * j / ring
            verts.append([p[k] + r * (math.cos(g) * u[k] + math.sin(g) * w[k]) for k in range(3)])
    for i in range(n if closed else n - 1):
        for j in range(ring):
            a = i * ring + j
            b = ((i + 1) % n) * ring + j
            c = ((i + 1) % n) * ring + (j + 1) % ring
            d = i * ring + (j + 1) % ring
            faces.append([a, b, c, d])
    if not closed:
        for end in (0, n - 1):
            ci = len(verts)
            verts.append(list(path[end]))
            for j in range(ring):
                a = end * ring + j
                b = end * ring + (j + 1) % ring
                faces.append([ci, b, a] if end == 0 else [ci, a, b])
    return verts, faces


def ring_band():
    """A finger ring (its hole along X, as it sits across the fist): a band, and a raised bezel at
    the front (-Z) for the stone."""
    band = torus(0.4, 0.1, 18, 6, "x")
    bezel = lathe([(-0.5, 0.0), (-0.5, 0.16), (-0.42, 0.2), (-0.3, 0.2)], 10, "z")
    return merge(band, moved(bezel, dz=-0.05))


def pendant_drop():
    """A drop of crystal or metal (in Y): a teardrop, pointed at the top, round below, faceted."""
    prof = [(0.5, 0.0), (0.32, 0.12), (0.1, 0.3), (-0.12, 0.42), (-0.32, 0.38), (-0.46, 0.2), (-0.5, 0.0)]
    return lathe(prof, 8, "y", caps=False)


def medallion():
    """A round piece facing forward (thin along Z): a locket, a holy sun, a coin, a medal, a
    brooch. A raised rim, a groove, a domed boss in the middle."""
    prof = [(-0.5, 0.0), (-0.47, 0.18), (-0.36, 0.3), (-0.3, 0.36), (-0.38, 0.42), (-0.4, 0.48), (-0.2, 0.5), (0.5, 0.5), (0.5, 0.0)]
    return lathe(prof, 20, "z", caps=False)


def chain_v():
    """A necklace's chain round the neck (the box round the neck and down the chest): a loop that
    sits high at the back and dips to a point at the front (-Z), where a pendant hangs."""
    pts = []
    for i in range(28):
        th = 2 * math.pi * i / 28
        w = (th + math.pi) % (2 * math.pi) - math.pi  # 0 at the front
        y = 0.5 - 1.0 * (1 - abs(w) / math.pi) ** 1.6
        pts.append([0.5 * math.sin(th), y, -0.5 * math.cos(th)])
    return cord(pts, 0.045, 6, closed=True)


def torc():
    """A torc (a rigid neck ring, open at the front): a twisted bar round the neck, its ends
    knobbed, facing each other at the front (-Z)."""
    pts = []
    for i in range(23):
        th = math.radians(24 + 312 * i / 22)
        pts.append([0.44 * math.sin(th), 0.0, -0.44 * math.cos(th)])
    bar = cord(pts, 0.06, 6)
    ends = []
    for s in (-1, 1):
        th = math.radians(24) * s
        ends.append(moved(superq(0.7, 0.7, 10, 6), dx=0.44 * math.sin(th), dz=-0.44 * math.cos(th), sx=0.13, sy=0.13, sz=0.13))
    return merge(bar, *ends)


def goggles():
    """Goggles over the eyes (facing -Z): two round lens cups joined by a bridge."""
    cup = lathe([(-0.5, 0.0), (-0.5, 0.17), (-0.45, 0.2), (0.3, 0.21), (0.5, 0.18), (0.5, 0.0)], 14, "z", caps=False)
    bridge = moved(cylinder_x(0.05, 0.22, 6), dz=-0.05, dy=0.04)
    return merge(moved(cup, dx=-0.26), moved(cup, dx=0.26), bridge)


def cylinder_x(r, length, seg=8):
    return lathe([(-length / 2, 0.0), (-length / 2, r), (length / 2, r), (length / 2, 0.0)], seg, "x", caps=False)


def mask_domino():
    """An eye mask (a domino: thin, curved round the face at the eyes): two eye holes, the edge
    swept up to points at the temples."""
    outer = Intersect(Ellipsoid((0, 0, 0.4), (0.56, 0.6, 0.62)), HalfSpace((0, 0, 0.12), (0, 0, 1)))
    s = Carve(outer, Ellipsoid((0, 0, 0.4), (0.48, 0.7, 0.54)), k=0.01)
    band = Union([Box((0, -0.02, -0.1), (0.62, 0.16, 0.5)), Ellipsoid((0.4, 0.14, -0.05), (0.18, 0.12, 0.4)), Ellipsoid((-0.4, 0.14, -0.05), (0.18, 0.12, 0.4))], k=0.06)
    s = Intersect(s, band, k=0.02)
    for x in (-0.2, 0.2):
        s = Carve(s, Ellipsoid((x, -0.01, -0.2), (0.11, 0.07, 0.3)), k=0.02)
    return unitf(skin_to(s, 56, 380))


def visor_band():
    """A visor across the eyes (thin, wrapped round the face from temple to temple): a band that
    narrows at the sides, with a ridge along its top."""
    outer = Intersect(Ellipsoid((0, 0, 0.42), (0.58, 0.6, 0.64)), HalfSpace((0, 0, 0.18), (0, 0, 1)))
    s = Carve(outer, Ellipsoid((0, 0, 0.42), (0.5, 0.7, 0.56)), k=0.01)
    s = Intersect(s, Box((0, 0, 0), (0.7, 0.13, 0.7)), k=0.03)
    s = Union([s, Intersect(Carve(Ellipsoid((0, 0.12, 0.42), (0.6, 0.6, 0.66)), Ellipsoid((0, 0.12, 0.42), (0.54, 0.7, 0.6))), Box((0, 0.13, -0.1), (0.5, 0.025, 0.5)))], k=0.02)
    return unitf(skin_to(s, 52, 300))


# ── the sculpted haircuts (Looks.HAIR's kit entries; R6Rig places the kit-only HairShell with each
# one's box, R6Rig.HAIR[role]) ──────────────────────────────────────────────────────────────
# Every cut is sculpted in the head's own space (the R6 head: 1.25 a side, its centre at 0) as a
# blend of solids: a cap of hair over the skull that stands off it by a thickness that changes
# round the head (thick over the crown, close at the sides of an undercut), cut along a hairline
# (its height all round the head: u 0 = the right side, 90 = the back, 180 = the left, 270 = the
# front), with locks (tapered capsules that end in points), falls of hair, tails, buns and
# braids blended into it, grooves between the locks, and the head itself carved out of it.
def _head_d(P, grow):
    """The head's surface (kit.head_radius as a solid) grown by `grow` (an array or a number)."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    a = 0.62 + grow
    b = 0.625 + grow
    c = np.where(z < 0, 0.625, 0.62) + grow
    n = np.where(z < 0, 3.4, 2.6)
    h = (np.abs(x / a) ** n + np.abs(z / c) ** n) ** (1.0 / n)
    r = (h ** 2.5 + np.abs(y / b) ** 2.5) ** (1.0 / 2.5)
    return (r - 1.0) * np.minimum(a, b) * 0.9


def _angle(P):
    """u in degrees round the head (0 = +X, 90 = +Z the back, 270 = -Z the front)."""
    return np.degrees(np.arctan2(P[:, 2], P[:, 0])) % 360.0


def _ring(keys, u):
    """A value round the head from keys [(u, value)] (wrapping at 360)."""
    ks = sorted(keys)
    xs = [k for k, _ in ks]
    ys = [v for _, v in ks]
    xs = [xs[-1] - 360] + xs + [xs[0] + 360]
    ys = [ys[-1]] + ys + [ys[0]]
    return np.interp(u, xs, ys)


HAIRLINE = {
    # (the hairline's height all round: the forehead, the temples, over the ears, the nape)
    "short": [(0, -0.06), (45, -0.2), (90, -0.3), (135, -0.2), (180, -0.06), (215, 0.12), (245, 0.3), (270, 0.36), (295, 0.3), (325, 0.12)],
    "high": [(0, 0.02), (45, -0.14), (90, -0.26), (135, -0.14), (180, 0.02), (215, 0.2), (245, 0.36), (270, 0.42), (295, 0.36), (325, 0.2)],
    "low": [(0, -0.22), (45, -0.34), (90, -0.42), (135, -0.34), (180, -0.22), (215, 0.0), (245, 0.22), (270, 0.28), (295, 0.22), (325, 0.0)],
    "shaved": [(0, 0.12), (45, 0.06), (90, -0.04), (135, 0.06), (180, 0.12), (215, 0.24), (245, 0.36), (270, 0.4), (295, 0.36), (325, 0.24)],
}


def scalp_cap(line="short", top=0.1, side=0.05, back=0.07, front=None, lift=0.0, groove=(22, 0.018), soft=0.03):
    """The cap of hair over the skull: a thickness round the head (top over the crown, side over
    the ears, back at the back, front over the brow; lift: volume up at the front), cut at the
    hairline (HAIRLINE[line] or keys), the locks' grooves running from the crown."""
    keys = HAIRLINE[line] if isinstance(line, str) else line
    fr = side if front is None else front

    def fn(P):
        u = _angle(P)
        y = P[:, 1]
        up = np.clip((y + 0.1) / 0.6, 0, 1)
        backness = np.clip(P[:, 2] / 0.6, 0, 1)
        frontness = np.clip(-P[:, 2] / 0.6, 0, 1)
        t = side + (top - side) * up ** 1.4 + (back - side) * backness * (1 - up) + (fr - side) * frontness * (1 - up * 0.5)
        t = t + lift * frontness * up
        if groove:
            n, depth = groove
            t = t - depth * (0.5 + 0.5 * np.cos(np.radians(u) * n)) * np.clip(0.55 - y, 0, 0.5) * 2
        d = _head_d(P, t)
        cut = _ring(keys, u) - y
        return sdf.smax(d, cut, soft)
    return Fn(fn, (-0.9, -0.7, -0.9), (0.9, 1.0, 0.9))


def locks(roots, k=0.0):
    """Tapered locks: [(root, tip, r_root, r_tip)] ending in points."""
    return [Cone(a, b, ra, rb) for (a, b, ra, rb) in roots]


def fringe(xs, top=0.52, tip=0.24, z0=-0.5, z1=-0.69, r=0.1, sweep=0.0, jag=0.05):
    """Bangs over the brow: a lock per x, from under the hair's front edge down toward the brows
    (the tips stop above them), swept sideways by `sweep`, their lengths jagged."""
    out = []
    for i, x in enumerate(xs):
        t = tip + jag * ((i * 7) % 3 - 1)
        out.append(Cone((x, top, z0), (x + sweep, t, z1), r, 0.016))
    return out


def fall(width=0.5, top=0.25, bottom=-1.1, z=0.46, n=6, r=0.16, flare=0.12, wave=0.0, sides=True):
    """A fall of hair down the back (and round the sides to the front of the shoulders): locks
    from the back of the head down to `bottom`, fanned a little, waved if asked."""
    out = []
    for i in range(n):
        f = i / max(1, n - 1)
        x = (f - 0.5) * 2 * width
        zz = z + 0.06 * math.cos((f - 0.5) * math.pi)
        mid = (x * 1.08, (top + bottom) / 2, zz + 0.1 + wave * (0.1 if i % 2 else -0.1))
        out.append(Cone((x, top, zz), mid, r, r * 0.9))
        out.append(Cone(mid, (x * (1 + flare), bottom + 0.06 * ((i * 5) % 3), zz + 0.12), r * 0.9, 0.03))
    if sides:
        for sx in (-1, 1):
            out.append(Cone((sx * 0.58, 0.2, 0.05), (sx * 0.64, -0.5, 0.12), 0.14, 0.11))
            out.append(Cone((sx * 0.64, -0.5, 0.12), (sx * 0.62, bottom * 0.8, 0.22), 0.11, 0.03))
    return out


def hair_solid(cap, extra=(), k=0.05, carve=True):
    s = Union([cap] + list(extra), k=k)
    if carve:
        s = Carve(s, Fn(lambda P: _head_d(P, -0.02), (-0.7, -0.7, -0.7), (0.7, 0.7, 0.7)), k=0.01)
    return s


def _spikes(n, y0=0.42, h=0.5, r=0.14, lean=0.25, spread=0.42, seed=0.0):
    out = []
    for i in range(n):
        a = 2 * math.pi * i / n + seed
        c, s = math.cos(a), math.sin(a)
        base = (c * spread * 0.8, y0 + 0.08 * math.cos(i * 1.7), s * spread * 0.8 + 0.06)
        tip = (c * (spread + lean), y0 + h * (0.75 + 0.25 * math.sin(i * 2.3)), s * (spread + lean) + 0.18)
        out.append(Cone(base, tip, r, 0.012))
    return out


HAIR_STYLES = {}


def style(name):
    def reg(fn):
        HAIR_STYLES["hair_" + name] = fn
        return fn
    return reg


@style("wolf")
def _wolf():
    cap = scalp_cap("short", top=0.13, side=0.08, back=0.1)
    ex = fringe([-0.36, -0.18, 0.0, 0.18, 0.36], tip=0.24, r=0.1, sweep=0.04)
    ex += _spikes(9, y0=0.3, h=0.3, r=0.12, lean=0.2, spread=0.5, seed=0.3)
    ex += [Cone((x, -0.1, 0.5), (x * 1.3, -0.62, 0.62), 0.12, 0.02) for x in (-0.36, -0.12, 0.12, 0.36)]
    ex += [Cone((sx * 0.6, 0.12, -0.1), (sx * 0.7, -0.34, -0.06), 0.1, 0.02) for sx in (-1, 1)]
    return hair_solid(cap, ex)


@style("undercut")
def _undercut():
    cap = scalp_cap("shaved", top=0.16, side=0.02, back=0.02, lift=0.08, groove=(18, 0.02))
    ex = [Cone((x, 0.62, -0.3), (x + 0.32, 0.5, 0.2), 0.12, 0.03) for x in (-0.3, -0.1, 0.1, 0.3)]
    shave = scalp_cap("low", top=0.02, side=0.018, back=0.02, groove=None)
    return hair_solid(Union([cap, shave], k=0.03), ex)


@style("pompadour")
def _pompadour():
    cap = scalp_cap("high", top=0.14, side=0.04, back=0.06, lift=0.16, groove=(16, 0.025))
    ex = [Ellipsoid((0, 0.62, -0.32), (0.44, 0.2, 0.3)), Cone((0, 0.7, -0.42), (0, 0.6, 0.3), 0.16, 0.06)]
    return hair_solid(cap, ex, k=0.08)


@style("curtain")
def _curtain():
    cap = scalp_cap("short", top=0.1, side=0.07, back=0.08)
    ex = []
    for sx in (-1, 1):
        ex += [Cone((sx * 0.06, 0.6, -0.48), (sx * 0.42, 0.18, -0.66), 0.1, 0.03),
               Cone((sx * 0.3, 0.5, -0.5), (sx * 0.6, 0.0, -0.5), 0.12, 0.03),
               Cone((sx * 0.6, 0.2, -0.1), (sx * 0.66, -0.36, -0.2), 0.12, 0.03)]
    ex += fall(width=0.4, top=0.1, bottom=-0.55, n=4, r=0.14, sides=False)
    cap2 = Carve(cap, Box((0, 0.6, -0.6), (0.02, 0.3, 0.2)), k=0.02)
    return hair_solid(cap2, ex)


@style("long_straight")
def _long_straight():
    cap = scalp_cap("short", top=0.1, side=0.07, back=0.09, groove=(30, 0.012))
    ex = fringe([-0.3, -0.12, 0.06, 0.24], tip=0.26, r=0.11, sweep=0.06, jag=0.02)
    ex += fall(width=0.5, top=0.3, bottom=-1.55, n=7, r=0.15, flare=0.06)
    return hair_solid(cap, ex)


@style("long_wavy")
def _long_wavy():
    cap = scalp_cap("short", top=0.12, side=0.08, back=0.1, groove=(20, 0.02))
    ex = fringe([-0.34, -0.06, 0.22], tip=0.26, r=0.12, sweep=-0.1)
    ex += fall(width=0.56, top=0.3, bottom=-1.4, n=7, r=0.17, flare=0.2, wave=1.0)
    s = hair_solid(cap, ex)
    return Displace(s, lambda P: 0.025 * np.sin(P[:, 1] * 11 + P[:, 0] * 4) * np.clip(-P[:, 1], 0, 1), 0.03)


@style("bob")
def _bob():
    cap = scalp_cap("low", top=0.11, side=0.1, back=0.1, front=0.08)
    ex = fringe([-0.34, -0.17, 0.0, 0.17, 0.34], tip=0.27, r=0.12, jag=0.0)
    ex += [Ellipsoid((sx * 0.5, -0.32, 0.02), (0.2, 0.22, 0.5)) for sx in (-1, 1)]
    ex.append(Ellipsoid((0, -0.3, 0.42), (0.6, 0.24, 0.24)))
    s = hair_solid(cap, ex, k=0.1)
    return Intersect(s, HalfSpace((0, -0.56, 0), (0, -1, 0)), k=0.03)


@style("pixie")
def _pixie():
    cap = scalp_cap("short", top=0.08, side=0.04, back=0.04, groove=(26, 0.014))
    ex = fringe([-0.3, -0.12, 0.06], tip=0.3, r=0.09, sweep=0.18, jag=0.04)
    ex += [Cone((sx * 0.56, 0.24, -0.26), (sx * 0.62, 0.02, -0.38), 0.07, 0.015) for sx in (-1, 1)]
    return hair_solid(cap, ex)


@style("spiky")
def _spiky():
    cap = scalp_cap("short", top=0.12, side=0.07, back=0.08)
    ex = _spikes(11, y0=0.45, h=0.62, r=0.16, lean=0.36, spread=0.44, seed=0.1)
    ex += fringe([-0.32, -0.08, 0.16, 0.36], tip=0.22, r=0.11, sweep=0.08, jag=0.06)
    ex += [Cone((0, 0.6, 0.0), (0.05, 1.08, 0.16), 0.18, 0.012)]
    return hair_solid(cap, ex, k=0.04)


@style("messy")
def _messy():
    cap = scalp_cap("short", top=0.13, side=0.07, back=0.08, groove=(14, 0.03))
    ex = _spikes(8, y0=0.4, h=0.26, r=0.13, lean=0.24, spread=0.46, seed=0.7)
    ex += fringe([-0.36, -0.16, 0.06, 0.28], tip=0.25, r=0.11, sweep=-0.1, jag=0.06)
    return hair_solid(cap, ex)


@style("buzz")
def _buzz():
    cap = scalp_cap("short", top=0.035, side=0.025, back=0.03, groove=None, soft=0.015)
    return hair_solid(cap, [], k=0.0)


@style("mohawk")
def _mohawk():
    shave = scalp_cap("short", top=0.022, side=0.02, back=0.02, groove=None, soft=0.015)
    ex = [Cone((0, 0.5, z), (0, 0.5 + 0.38 * (1 - abs(z + 0.05)), z + 0.12), 0.11, 0.012) for z in (-0.4, -0.2, 0.0, 0.2, 0.4)]
    ex.append(Ellipsoid((0, 0.55, 0.0), (0.12, 0.12, 0.52)))
    return hair_solid(shave, ex, k=0.05)


@style("ponytail_high")
def _ponytail_high():
    cap = scalp_cap("high", top=0.07, side=0.05, back=0.06, groove=(28, 0.014))
    ex = [Sphere((0, 0.52, 0.46), 0.13)]
    ex += [Cone((0, 0.56, 0.52), (0, 0.3, 0.82), 0.15, 0.16), Cone((0, 0.3, 0.82), (0.02, -0.5, 0.9), 0.16, 0.05)]
    ex += fringe([-0.32, 0.3], tip=0.0, top=0.36, z0=-0.46, z1=-0.6, r=0.06, jag=0.0)
    return hair_solid(cap, ex)


@style("ponytail_low")
def _ponytail_low():
    cap = scalp_cap("short", top=0.08, side=0.06, back=0.07, groove=(26, 0.016))
    ex = fringe([-0.3, -0.1, 0.12], tip=0.28, r=0.1, sweep=0.12)
    ex += [Sphere((0, -0.22, 0.56), 0.12), Cone((0, -0.24, 0.62), (0, -0.7, 0.78), 0.14, 0.15), Cone((0, -0.7, 0.78), (0, -1.3, 0.74), 0.15, 0.04)]
    return hair_solid(cap, ex)


@style("twin_buns")
def _twin_buns():
    cap = scalp_cap("high", top=0.07, side=0.05, back=0.06, groove=(30, 0.014))
    ex = [Sphere((sx * 0.4, 0.62, 0.12), 0.22) for sx in (-1, 1)]
    ex += fringe([-0.24, -0.08, 0.08, 0.24], tip=0.3, r=0.09, jag=0.03)
    s = hair_solid(cap, ex)
    return Displace(s, lambda P: 0.012 * np.sin(np.arctan2(P[:, 2] - 0.12, np.abs(P[:, 0]) - 0.4) * 8) * (P[:, 1] > 0.5), 0.015)


@style("braid")
def _braid():
    cap = scalp_cap("high", top=0.08, side=0.05, back=0.06, groove=(24, 0.016))
    ex = []
    for i in range(7):
        y = 0.1 - i * 0.2
        ex.append(Ellipsoid(((-1) ** i * 0.035, y, 0.58 + 0.04 * min(i, 3)), (0.15 - i * 0.008, 0.13, 0.12)))
    ex.append(Cone((0, -1.26, 0.68), (0, -1.46, 0.68), 0.06, 0.02))
    return hair_solid(cap, ex, k=0.03)


@style("hime")
def _hime():
    cap = scalp_cap("short", top=0.1, side=0.08, back=0.09, groove=(30, 0.01))
    ex = [Box((0, 0.34, -0.6), (0.5, 0.1, 0.07), r=0.04)]
    for sx in (-1, 1):
        ex.append(Box((sx * 0.6, -0.2, -0.24), (0.08, 0.38, 0.12), r=0.05))
    ex += fall(width=0.52, top=0.3, bottom=-1.6, n=7, r=0.15, flare=0.02, sides=False)
    return hair_solid(cap, ex, k=0.04)


@style("afro")
def _afro():
    s = Union([Ellipsoid((0, 0.32, 0.08), (0.92, 0.82, 0.86))], k=0.0)
    s = Intersect(s, Fn(lambda P: _ring(HAIRLINE["short"], _angle(P)) - P[:, 1] - 0.04, (-1, -1, -1), (1, 1.2, 1)), k=0.06)
    s = Displace(s, lambda P: 0.04 * sdf.noise3(P, 9.0, 1.3), 0.05)
    return hair_solid(s, [], k=0.0)


@style("locs")
def _locs():
    cap = scalp_cap("short", top=0.1, side=0.07, back=0.08, groove=(18, 0.03))
    ex = []
    n = 12
    for i in range(n):
        a = math.radians(-30 + 240 * i / (n - 1))
        c, s = math.cos(a), math.sin(a)
        root = (c * 0.5, 0.25, s * 0.48 + 0.08)
        tip = (c * 0.68, -0.75 - 0.1 * (i % 3), s * 0.62 + 0.14)
        ex.append(Cone(root, tip, 0.075, 0.05))
    return hair_solid(cap, ex, k=0.03)


@style("topknot")
def _topknot():
    shave = scalp_cap("shaved", top=0.06, side=0.02, back=0.025, groove=(30, 0.012))
    ex = [Sphere((0, 0.74, 0.12), 0.18), Torus((0, 0.62, 0.12), 0.11, 0.035, "y"), Cone((0, 0.8, 0.12), (0, 0.98, 0.2), 0.12, 0.04)]
    return hair_solid(shave, ex, k=0.04)


@style("slick")
def _slick():
    cap = scalp_cap("high", top=0.09, side=0.04, back=0.07, lift=0.04, groove=(34, 0.012), soft=0.02)
    ex = [Cone((0, 0.55, -0.4), (0, 0.42, 0.55), 0.1, 0.06)]
    return hair_solid(cap, ex, k=0.08)


@style("twintails")
def _twintails():
    cap = scalp_cap("short", top=0.08, side=0.06, back=0.07)
    ex = fringe([-0.32, -0.14, 0.04, 0.22, 0.36], tip=0.27, r=0.1, jag=0.03)
    for sx in (-1, 1):
        ex += [Sphere((sx * 0.6, 0.38, 0.18), 0.11), Cone((sx * 0.66, 0.38, 0.2), (sx * 0.95, -0.2, 0.3), 0.15, 0.16), Cone((sx * 0.95, -0.2, 0.3), (sx * 0.9, -1.1, 0.32), 0.16, 0.04)]
    return hair_solid(cap, ex)


@style("side_swept")
def _side_swept():
    cap = scalp_cap("short", top=0.11, side=0.06, back=0.08, groove=(20, 0.018))
    ex = [Cone((-0.4 + i * 0.2, 0.56, -0.46), (0.3 + i * 0.12, 0.12 - i * 0.05, -0.68), 0.11, 0.02) for i in range(4)]
    ex += [Cone((0.6, 0.2, -0.16), (0.64, -0.42, -0.18), 0.1, 0.02)]
    ex += fall(width=0.38, top=0.1, bottom=-0.5, n=3, r=0.13, sides=False)
    return hair_solid(cap, ex)


@style("shaggy")
def _shaggy():
    cap = scalp_cap("low", top=0.12, side=0.09, back=0.1, groove=(16, 0.03))
    ex = fringe([-0.38, -0.2, -0.02, 0.16, 0.34], tip=0.24, r=0.11, sweep=0.03, jag=0.07)
    ex += _spikes(10, y0=0.1, h=-0.6, r=0.13, lean=0.14, spread=0.56, seed=0.2)
    ex += [Cone((x, -0.1, 0.5), (x * 1.2, -0.82, 0.58), 0.13, 0.02) for x in (-0.4, -0.14, 0.14, 0.4)]
    return hair_solid(cap, ex)


_hair_meshes = {}


def hair_mesh(role):
    """The haircut in the head's space (before it's fitted to its box)."""
    if role not in _hair_meshes:
        _hair_meshes[role] = skin_to(HAIR_STYLES[role](), 104, 1250 if role != "hair_buzz" else 700)
    return _hair_meshes[role]


def hair_kit(role):
    v, f = hair_mesh(role)
    return fit_unit(v), f


def hair_box(role):
    """A haircut's box in the head's space (its size and centre), for R6Rig.HAIR."""
    v, _ = hair_mesh(role)
    lo = [min(p[k] for p in v) for k in range(3)]
    hi = [max(p[k] for p in v) for k in range(3)]
    return {"size": [hi[k] - lo[k] for k in range(3)], "centre": [(hi[k] + lo[k]) / 2 for k in range(3)]}


PLAYER_ROLES = {
    "cuirass_muscle": cuirass_muscle, "cuirass_ornate": cuirass_ornate, "pauldron_round": pauldron_round,
    "pauldron_layered": pauldron_layered, "pauldron_winged": pauldron_winged, "gorget": gorget, "tassets": tassets,
    "greave": greave, "belt_ornate": belt_ornate, "helm_crested": helm_crested, "helm_great": helm_great,
    "hood_peaked": hood_peaked, "mask_half": mask_half, "circlet_ornate": circlet_ornate, "mitre": mitre,
    "hat_pointed": hat_pointed, "coat_skirt": coat_skirt, "crystal_pendant": crystal_pendant, "guild_badge": guild_badge,
    "licence_card": licence_card, "halo_ring": halo_ring,
    # the eighth set: wearable accessories (Hunter/Accessories)
    "ring_band": ring_band, "pendant_drop": pendant_drop, "medallion": medallion, "chain_v": chain_v, "torc": torc,
    "goggles": goggles, "mask_domino": mask_domino, "visor_band": visor_band,
    "body_torso_slim": lambda: body_torso_build("slim"), "body_torso_athletic": lambda: body_torso_build("athletic"),
    "body_torso_broad": lambda: body_torso_build("broad"), "body_torso_heavy": lambda: body_torso_build("heavy"),
    "body_arm_r_thick": lambda: body_arm_thick(True), "body_arm_l_thick": lambda: body_arm_thick(False),
    "hand_rest_r": lambda: hand_rest(True), "hand_rest_l": lambda: hand_rest(False), "face_nose": face_nose,
}
for _role in HAIR_STYLES:
    PLAYER_ROLES[_role] = (lambda r: (lambda: hair_kit(r)))(_role)


SKINNED = {"cape_skinned": (3, 4), "scarf_skinned": (1, 4)}  # columns of bones, bones per column

ROLES = {
    "head_biped": head_biped, "head_beast": head_beast, "head_serpent": head_serpent, "head_golem": head_golem,
    "snout": snout, "ear": ear, "horn_x": lambda: horn("x"), "horn_y": lambda: horn("y"), "horn_z": lambda: horn("z"),
    "torso_biped": torso_biped, "torso_golem": torso_golem, "body_quad": body_quad, "body_flyer": body_flyer,
    "carapace": carapace, "cephalothorax": cephalothorax, "abdomen": abdomen, "slime": slime,
    "arm": arm, "leg": leg, "arm_golem": arm_golem, "leg_golem": leg_golem, "leg_quad": leg_quad, "leg_insect": leg_insect, "sleeve": sleeve,
    "tail": tail, "wing_r": lambda: wing(True), "wing_l": lambda: wing(False), "segment": segment, "neck": neck,
    "robe": robe, "hood_open": hood_open, "crystal_x": lambda: crystal("x"), "crystal_y": lambda: crystal("y"), "crystal_z": lambda: crystal("z"),
    "core_gem": core_gem, "armor_plate": armor_plate, "club_head": club_head, "axe_head": axe_head, "scythe_blade": scythe_blade, "spear_point": spear_point,
    "blade": blade, "blade_tip": blade_tip, "guard": guard, "rod_x": lambda: rod("x"), "rod_y": lambda: rod("y"), "rod_z": lambda: rod("z"),
    "grip_x": lambda: grip("x"), "grip_y": lambda: grip("y"), "grip_z": lambda: grip("z"),
    "hammer_head": hammer_head, "shield_x": lambda: shield("x"), "shield_z": lambda: shield("z"),
    "cloth_x": lambda: cloth("x"), "cloth_z": lambda: cloth("z"), "pauldron": pauldron, "cuirass": cuirass, "helm": helm,
    # the second set: asked for by a part's MeshRole attribute (weapons and outfits)
    "shield_round": shield_round, "shield_kite": shield_kite, "shield_tower": shield_tower, "shield_buckler": shield_buckler,
    "blade_curved": blade_curved, "blade_wide": blade_wide, "axe_double": axe_double, "spear_leaf": spear_leaf,
    "trident_head": trident_head, "mace_flanged": mace_flanged, "orb_cage": orb_cage, "staff_crescent": staff_crescent,
    "fan_blade": fan_blade, "robe_skirt": robe_skirt, "robe_sleeve": robe_sleeve, "hood_cowl": hood_cowl,
    "pauldron_spiked": pauldron_spiked, "helm_winged": helm_winged, "helm_horned": helm_horned, "crown": crown,
    "gauntlet": gauntlet, "boot": boot, "belt_pouch": belt_pouch,
    "cape_skinned": cloth_skinned, "scarf_skinned": scarf_skinned,
    # the third set: monster families (Hunter/Monsters asks for them with MeshRole)
    "head_elf": head_elf, "head_dwarf": head_dwarf, "beard": beard, "head_insect": head_insect, "mandible": mandible,
    "antenna": antenna, "thorax_insect": thorax_insect, "abdomen_insect": abdomen_insect, "pincer": pincer, "stinger": stinger,
    "skull": skull, "ribcage": ribcage, "bone_limb": bone_limb, "tentacle": tentacle, "shell_dome": shell_dome,
    "wing_feather_r": lambda: wing_feather(True), "wing_feather_l": lambda: wing_feather(False),
    "wing_insect_r": lambda: wing_insect(True), "wing_insect_l": lambda: wing_insect(False),
    "fin": fin, "maw": maw, "mane": mane, "hoof_leg": hoof_leg, "claw_hand": claw_hand, "trunk_bark": trunk_bark,
    "leaf_crown": leaf_crown, "root_leg": root_leg, "flame_core": flame_core, "crystal_cluster": crystal_cluster,
    "head_demon": head_demon, "head_beast_maned": head_beast_maned,
    # the fourth set: R6 characters (Hunter/R6Rig and MeshLibrary.roleOf)
    "body_head": body_head, "body_torso": body_torso, "body_arm_r": lambda: body_arm(True), "body_arm_l": lambda: body_arm(False),
    "body_leg_r": lambda: body_leg(True), "body_leg_l": lambda: body_leg(False), "body_hips": body_hips,
    "hand_r": lambda: hand(True), "hand_l": lambda: hand(False),
    "shoe": shoe, "shoe_low": shoe_low, "boot": boot, "boot_tall": boot_tall, "sole": sole, "toe_cap": toe_cap,
    "band": band, "band_cord": band_cord, "band_wide": band_wide, "band_flare": band_flare, "band_roll": band_roll,
    "tube": tube, "tube_plate": tube_plate, "bracer": bracer, "tube_flare": tube_flare, "sleeve_cap": sleeve_cap, "sleeve_long": sleeve_long,
    "torso_shell": torso_shell, "mantle": mantle, "collar": collar, "hood_down": hood_down, "skirt_pleat": skirt_pleat,
    "panel": panel, "panel_x": lambda: panel("x"), "plate": plate, "plate_x": lambda: plate("x"), "pocket": pocket, "pocket_x": lambda: pocket("x"),
    "strip": strip, "plaque": plaque, "stud": stud, "gem": gem, "buckle": buckle, "knot": knot, "seam": seam, "loop_x": loop_x,
    "hair_cap": hair_cap, "hair_back": hair_back, "hair_fringe": hair_fringe, "hair_side": hair_side, "hair_fall": hair_fall,
    "hair_spike": hair_spike, "hair_lock": hair_lock, "hair_puff": hair_puff, "hair_shell": hair_shell, "hair_tied": hair_tied,
    "dome": dome, "brim": brim, "soft_box": soft_box, "soft_disc": soft_disc,
    # the fifth set: sculpted creature parts (Hunter/MeshLibrary gives monsters' parts these by name)
    "hand_beast": hand_beast, "foot_beast": foot_beast, "paw": paw, "hoof": hoof, "claw": claw, "fang": fang, "spike": spike,
    "feather_y": feather_y, "feather_x": feather_x, "jaw_beast": jaw_beast, "nose": nose, "brow": brow, "loincloth": loincloth,
    "boulder": boulder, "moss": moss, "fist_golem": fist_golem, "hood_flare": hood_flare, "beak": beak,
    "bone_x": lambda: bone_axis("x"), "bone_z": lambda: bone_axis("z"), "hair_crest": hair_crest, "moustache": moustache,
    "pick_head": pick_head, "bow_limb": bow_limb, "branch": branch, "root_z": root_z, "petal": petal, "bloom": bloom,
    "chest_box": chest_box, "chest_lid": chest_lid, "tongue": tongue, "spine_z": spine_z, "spine_y": spine_y, "pelvis": pelvis,
    # a boss's extra detail (Hunter/Monsters.bossDetail)
    "crown_spiked": crown_spiked, "pauldron_boss": pauldron_boss, "core_rune": core_rune, "spine_ridge": spine_ridge,
    "wing_ragged_r": lambda: wing_ragged(True), "wing_ragged_l": lambda: wing_ragged(False), "horn_ram": horn_ram,
    "wisp": wisp, "belly_scales": belly_scales,
}
ROLES.update(PLAYER_ROLES)  # the seventh set: the player's model
FLAT = {"crystal_x", "crystal_y", "crystal_z", "core_gem", "torso_golem", "head_golem", "arm_golem", "leg_golem", "crown", "crystal_cluster", "gem", "crystal_pendant"}


def build_mesh(role):
    verts, faces = ROLES[role]()
    verts = fit_unit(verts)
    me = bpy.data.meshes.new(role)
    me.from_pydata([tuple(v) for v in verts], [], [tuple(f) for f in faces])
    me.validate(clean_customdata=False)
    me.update()
    # consistent outward normals (some generators wind their faces by hand)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = role not in FLAT
    return me


# ── bones for the cloth that swings (SmartBone-style physics in the game: client/ClothPhysics) ──
def skin_weights(role, me):
    cols, per = SKINNED[role]
    xs = [0.0] if cols == 1 else [-0.36 + 0.72 * c / (cols - 1) for c in range(cols)]
    bones = []
    for c, x in enumerate(xs):
        for k in range(per):
            y0 = 0.5 - k / per
            y1 = 0.5 - (k + 1) / per
            bones.append({"name": f"{role}_c{c}_b{k}", "col": c, "k": k, "head": (x, y0, 0.0), "tail": (x, y1, 0.0), "parent": f"{role}_c{c}_b{k - 1}" if k > 0 else None})
    per_vertex = []
    for vert in me.vertices:
        x, y, z = vert.co
        # across: nearest columns; down: the bone the vertex hangs from, blended with the next
        cw = [math.exp(-((x - cx) ** 2) / 0.04) for cx in xs]
        tot = sum(cw) or 1.0
        t = clamp((0.5 - y) * per - 0.5, 0, per - 1)
        k0 = int(math.floor(t))
        k1 = min(per - 1, k0 + 1)
        f = t - k0
        w = {}
        for c in range(cols):
            for kk, ww in ((k0, 1 - f), (k1, f)):
                name = f"{role}_c{c}_b{kk}"
                w[name] = w.get(name, 0) + ww * cw[c] / tot
        per_vertex.append(w)
    return {"bones": bones, "verts": per_vertex}


def add_armature(role, ob, weights, coll):
    arm = bpy.data.armatures.new(role + "_rig")
    rig = bpy.data.objects.new(role + "_rig", arm)
    coll.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    made = {}
    for b in weights["bones"]:
        eb = arm.edit_bones.new(b["name"])
        eb.head = (TO_BLENDER @ Vector(b["head"]))
        eb.tail = (TO_BLENDER @ Vector(b["tail"]))
        if b["parent"]:
            eb.parent = made[b["parent"]]
            eb.use_connect = True
        made[b["name"]] = eb
    bpy.ops.object.mode_set(mode="OBJECT")
    for b in weights["bones"]:
        ob.vertex_groups.new(name=b["name"])
    for i, w in enumerate(weights["verts"]):
        for name, value in w.items():
            if value > 0.01:
                ob.vertex_groups[name].add([i], value, "REPLACE")
    ob.parent = rig
    mod = ob.modifiers.new("Armature", "ARMATURE")
    mod.object = rig


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def r6_constants():
    """The boxes R6Rig places its kit-only parts with (R6Rig.FIST, R6Rig.HAIR, R6Rig.GARMENT): they
    must match these meshes (tests/live_build_check compares them with out/kit.json)."""
    fist = fist_hole()
    hair = {"shell": shell_box(False), "tied": shell_box(True)}
    for role in HAIR_STYLES:
        hair[role] = hair_box(role)
    return {"fist": fist, "hair": hair, "garment": garment_boxes(garments())}


# ── the draped garments (tools/blender/garments.py: GarmentCode sewing patterns, sewn and draped
# on the R6 body; out/garments.json holds each as a kit role in its unit box, with the R6 part it
# hangs on and its box there). Two are renamed: the kit has its own coat_skirt (the long coats'
# skirt) and "cape" names no role. They are static drapes on their part (no bones). ──────────────
GARMENTS = {
    "robe_long": "robe_long", "cloak_hooded": "cloak_hooded", "coat_skirt": "coat_skirt_draped",
    "cape": "cape_draped", "sleeve_loose_r": "sleeve_loose_r", "sleeve_loose_l": "sleeve_loose_l",
}


# (fitted to the kit's body as they're taken in: the long robe's collar rose round the proxy's
# neck to the height of the mouth; on the kit's head it covered the face, so what's above the
# shoulders is pressed down to a low collar)
GARMENT_FIT = {"robe_long": {"above": 1.0, "squash": 0.3}}


def fit_garment(role, e):
    """A garment's entry fitted to the kit (GARMENT_FIT): moved in studs, then put back in its unit
    box with its new box and normals (area-weighted, in the unit box, as garments.py makes them)."""
    f = GARMENT_FIT.get(role)
    if not f:
        return e
    size, centre = np.array(e["box"]["size"], float), np.array(e["box"]["centre"], float)
    V = np.array(e["v"], float).reshape(-1, 3) * size + centre
    up = V[:, 1] > f["above"]
    V[up, 1] = f["above"] + (V[up, 1] - f["above"]) * f["squash"]
    lo, hi = V.min(0), V.max(0)
    size, centre = hi - lo, (hi + lo) / 2
    U = (V - centre) / np.maximum(1e-6, size)
    T = np.array(e["t"], int).reshape(-1, 3)
    fn = np.cross(U[T[:, 1]] - U[T[:, 0]], U[T[:, 2]] - U[T[:, 0]])
    N = np.zeros_like(U)
    for k in range(3):
        np.add.at(N, T[:, k], fn)
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    r4 = lambda x: round(float(x), 4) + 0.0
    r3 = lambda x: round(float(x), 3) + 0.0
    return dict(e, v=[r4(x) for x in U.reshape(-1)], n=[r3(x) for x in N.reshape(-1)],
                box={"size": [r4(x) for x in size], "centre": [r4(x) for x in centre]})


def garments():
    """{role: {"v", "n", "t", "part", "box"}} from out/garments.json under the kit's role names
    (fitted: GARMENT_FIT), or {} when garments.py hasn't written it."""
    path = os.path.join(OUT, "garments.json")
    if not os.path.exists(path):
        return {}
    src = json.load(open(path)).get("roles", {})
    return {GARMENTS[k]: fit_garment(GARMENTS[k], e) for k, e in src.items() if k in GARMENTS}


def garment_boxes(drapes):
    """R6Rig.GARMENT: each garment's part and its box on it (for the R6 proxy: a 2 x 2 x 1 torso and
    1 x 2 x 1 arms; R6Rig widens a torso garment's X and Z for the build's pad)."""
    return {role: {"part": e["part"], "size": e["box"]["size"], "centre": e["box"]["centre"]} for role, e in drapes.items()}


def garment_mesh(role, e):
    """A garment's kit entry as a Blender mesh (in Roblox axes, its unit box), for kit.fbx."""
    me = bpy.data.meshes.new(role)
    v, t = e["v"], e["t"]
    me.from_pydata([tuple(v[i:i + 3]) for i in range(0, len(v), 3)], [], [tuple(t[i:i + 3]) for i in range(0, len(t), 3)])
    me.update()
    for p in me.polygons:
        p.use_smooth = True
    return me


def write_mesh_data(data):
    """kit_mesh.json and its gzipped copy (what the Studio bridge reads; mtime 0, so the same
    meshes make the same bytes)."""
    import gzip
    mesh_path = os.path.join(OUT, "kit_mesh.json")
    text = json.dumps({"format": 1, "axes": "roblox: X right, Y up, -Z forward; each role in its unit box", "winding": "ccw",
                       "roles": data}, separators=(",", ":"))
    with open(mesh_path, "w") as fh:
        fh.write(text)
    with open(mesh_path + ".gz", "wb") as raw:
        with gzip.GzipFile(filename="kit_mesh.json", mode="wb", fileobj=raw, mtime=0, compresslevel=9) as gz:
            gz.write(text.encode("utf-8"))
    print(f"kit_mesh.json: {len(data)} roles, {os.path.getsize(mesh_path) / 1e6:.1f} MB ({os.path.getsize(mesh_path + '.gz') / 1e6:.1f} MB gzipped)")


def merge_garments():
    """`kit.py garments`: put out/garments.json into the kit's data as it stands, without modelling
    the kit again: kit_mesh.json (and .gz) and kit.json's stats and R6 boxes. (kit.fbx and kit.blend
    get them on the next full run.)"""
    drapes = garments()
    if not drapes:
        print("no tools/blender/out/garments.json: run tools/blender/garments.py first")
        sys.exit(1)
    data = json.load(open(os.path.join(OUT, "kit_mesh.json")))["roles"]
    kj = json.load(open(os.path.join(OUT, "kit.json")))
    for role, e in drapes.items():
        data[role] = {"v": e["v"], "n": e["n"], "t": e["t"]}
        kj["roles"][role] = {"verts": len(e["v"]) // 3, "tris": len(e["t"]) // 3, "bones": 0}
    kj["r6"]["garment"] = garment_boxes(drapes)
    json.dump(kj, open(os.path.join(OUT, "kit.json"), "w"), indent=1)
    write_mesh_data(data)
    print("R6Rig.GARMENT:\n" + garment_luau(kj["r6"]["garment"]))


def garment_luau(g):
    return "\n".join('%s = { part = "%s", size = Vector3.new(%.4f, %.4f, %.4f), centre = Vector3.new(%.4f, %.4f, %.4f) },'
                     % (k, b["part"], *b["size"], *b["centre"]) for k, b in g.items())


def r6_luau(c):
    f, h = c["fist"], c["hair"]
    lines = ["-- R6Rig.FIST", "size = Vector3.new(%.4f, %.4f, %.4f)," % tuple(f["size"]), "hole = Vector3.new(%.4f, %.4f, %.4f)," % tuple(f["hole"]), "-- R6Rig.HAIR"]
    for k in h:
        b = h[k]
        key = k if k in ("shell", "tied") else '["%s"]' % k
        lines.append("%s = { size = Vector3.new(%.4f, %.4f, %.4f), centre = Vector3.new(%.4f, %.4f, %.4f) }," % (key, *b["size"], b["centre"][0], b["centre"][1], b["centre"][2]))
    if c.get("garment"):
        lines += ["-- R6Rig.GARMENT", garment_luau(c["garment"])]
    return "\n".join(lines)


def mesh_data(role, me, weights=None):
    """One role's mesh as data a Studio EditableMesh can be built from (tools/blender/out/
    kit_mesh.json, read by Hunter/MeshData.luau): in the role's unit box in Roblox axes (X right,
    Y up, -Z forward), flat arrays: "v" positions (x, y, z...), "n" a normal per vertex, "t"
    triangles as 0-based vertex indices, wound counter-clockwise seen from outside. A flat-shaded
    role's vertices are split per triangle, so each corner carries its face's normal. A cloth role
    also has its "bones" (name, parent, head, tail) and per-vertex "w" (bone index, weight pairs)."""
    me.calc_loop_triangles()
    flat = role in FLAT
    v, n, t = [], [], []
    r4 = lambda x: round(x, 4) + 0.0
    r3 = lambda x: round(x, 3) + 0.0
    if flat:
        for tri in me.loop_triangles:
            no = tri.normal
            for vi in tri.vertices:
                co = me.vertices[vi].co
                v += [r4(co.x), r4(co.y), r4(co.z)]
                n += [r3(no.x), r3(no.y), r3(no.z)]
            k = len(v) // 3
            t += [k - 3, k - 2, k - 1]
    else:
        for vert in me.vertices:
            co, no = vert.co, vert.normal
            v += [r4(co.x), r4(co.y), r4(co.z)]
            n += [r3(no.x), r3(no.y), r3(no.z)]
        for tri in me.loop_triangles:
            t += list(tri.vertices)
    entry = {"v": v, "n": n, "t": t}
    if weights and not flat:
        names = [b["name"] for b in weights["bones"]]
        entry["bones"] = [{"name": b["name"], "parent": b["parent"], "head": [r4(x) for x in b["head"]], "tail": [r4(x) for x in b["tail"]]} for b in weights["bones"]]
        w = []
        for per in weights["verts"]:
            best = sorted(per.items(), key=lambda kv: -kv[1])[:2]
            tot = sum(x for _, x in best) or 1.0
            w.append([[names.index(name), r3(x / tot)] for name, x in best if x > 0.01])
        entry["w"] = w
    return entry


def main():
    reset()
    known = None
    layout_path = os.path.join(OUT, "layout.json")
    if os.path.exists(layout_path):
        known = json.load(open(layout_path)).get("roles")
    drapes = garments()
    missing = [r for r in (known or []) if r not in ROLES and r not in drapes]
    if missing:
        print("ERROR: roles with no Blender model:", missing)
        sys.exit(1)
    stats = {}
    data = {}
    coll = bpy.context.scene.collection
    for i, role in enumerate(ROLES):
        me = build_mesh(role)
        weights = skin_weights(role, me) if role in SKINNED else None
        data[role] = mesh_data(role, me, weights)
        me.transform(TO_BLENDER)  # model in Roblox space, store in Blender's
        ob = bpy.data.objects.new(role, me)
        coll.objects.link(ob)
        if weights:
            add_armature(role, ob, weights, coll)
        tris = sum(len(p.vertices) - 2 for p in me.polygons)
        stats[role] = {"verts": len(me.vertices), "tris": tris, "bones": len(weights["bones"]) if weights else 0}
    # the draped garments (garments.py), as they are: already in their unit boxes
    for role, e in drapes.items():
        data[role] = {"v": e["v"], "n": e["n"], "t": e["t"]}
        me = garment_mesh(role, e)
        me.transform(TO_BLENDER)
        ob = bpy.data.objects.new(role, me)
        coll.objects.link(ob)
        stats[role] = {"verts": len(me.vertices), "tris": len(e["t"]) // 3, "bones": 0}
    # the kit as one file: Studio's 3D Importer makes a MeshPart per object, named by role
    # (the cloth meshes keep their armatures: the importer gives them Bones)
    bpy.ops.export_scene.fbx(
        filepath=os.path.join(OUT, "kit.fbx"), use_selection=False, object_types={"MESH", "ARMATURE"},
        apply_scale_options="FBX_SCALE_UNITS", bake_space_transform=True, mesh_smooth_type="FACE",
        add_leaf_bones=False, path_mode="AUTO", use_armature_deform_only=True, bake_anim=False,
        primary_bone_axis="Y", secondary_bone_axis="X",
    )
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "kit.blend"))
    r6 = r6_constants()
    json.dump({"roles": stats, "r6": r6}, open(os.path.join(OUT, "kit.json"), "w"), indent=1)
    # the same meshes as data, for Studio to build each with an EditableMesh (Hunter/MeshData)
    write_mesh_data(data)
    print("the boxes R6Rig must use (R6Rig.FIST, R6Rig.HAIR, R6Rig.GARMENT):\n" + r6_luau(r6))
    total = sum(s["tris"] for s in stats.values())
    bones = sum(s["bones"] for s in stats.values())
    print(f"kit: {len(stats)} role meshes ({sum(1 for s in stats.values() if s['bones'])} with bones, {bones} bones), {total} triangles (largest {max(s['tris'] for s in stats.values())}) -> tools/blender/out/kit.fbx")


if __name__ == "__main__":
    if "garments" in sys.argv[1:]:
        merge_garments()
    else:
        main()
