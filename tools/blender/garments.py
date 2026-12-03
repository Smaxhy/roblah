#!/usr/bin/env python3
"""
REAL CLOTH FOR THE R6 CHARACTERS (BitLeveling): sewing patterns, sewn and draped.

    <venv>/bin/python tools/blender/garments.py                  # all five, renders and data
    <venv>/bin/python tools/blender/garments.py cape sleeve_loose  # only these
    <venv>/bin/python tools/blender/garments.py --frames 60 --no-render

Each garment is a GarmentCode sewing pattern (pygarment: panels cut from edges, lines, curves
and arcs, with stitches between them; the cloak's body is GarmentCode's own CircleArcPanel and
its hood GarmentCode's HoodPanel). The panels are cut into even triangles, set around an R6 body
proxy (boxes and a cylinder at R6Rig's sizes), sewn shut by Blender's cloth sewing springs and
draped by gravity with collisions, in our bpy (Blender's own cloth solver: see "The simulator"
below). The seams are welded, the cloth gets a thickness, and it is cut to its triangle budget.

    robe_long      a sleeveless robe from the shoulders to the ankles, flaring  (on the Torso)
    cloak_hooded   a cloak over the shoulders and arms, open at the front, a hood up (Torso)
    coat_skirt     a coat's skirt from the waist to the shins, open at the front    (Torso)
    cape           a cape from the back of the shoulders to the calves              (Torso)
    sleeve_loose   a wide bell sleeve, right and left (sleeve_loose_r / _l)   (each Arm)

Writes:
    tools/blender/out/garments.json    every garment as a kit role: "v", "n", "t" exactly as in
                                       kit_mesh.json (unit box, Roblox axes, ccw), plus "part"
                                       (the R6 part it hangs on) and "box" (its size and centre
                                       in that part's space, studs) - see the wiring note below
    tools/blender/out/garments/*.png   each garment on the proxy, front and back, and a sheet
                                       next to the kit's current robe_skirt, cape and sleeve

Wiring (for kit.py, after the merges): for each name in garments.json "roles", add a ROLES entry
that returns its v/t (the mesh is already in the unit box), and in R6Rig make a KitOnly part of
"box.size" at "box.centre" on "part" with that MeshRole.

The simulator: GarmentCode simulates with its own fork of NVIDIA Warp (NvidiaWarp-GarmentCode,
based on Warp 1.0.0-beta.6). That fork has no wheels and builds its CPU kernels with a Clang/LLVM
it downloads through NVIDIA's packman, which this pipeline can't count on, so the drape here is
Blender's cloth solver with sewing springs; GarmentCode supplies the patterns. Each panel starts
wrapped round the body (a plane, a cylinder row by row, or a cone for the circle-arc panels), so
it starts close to its cut size, and the sewing springs pull the seams shut before gravity comes
on.

Needs: GarmentCode (MIT) on the path: tools/blender/setup_tools.sh clones it into
tools/blender/.tools/GarmentCode (or set GARMENTCODE_DIR), with scipy, svgpathtools, svgwrite,
pyyaml, psutil and matplotlib in the venv.
"""

import json, math, os, sys, time, types

import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.environ.get("BL_TOOLS") or os.path.join(HERE, ".tools")
OUT = os.path.join(HERE, "out", "garments")
DATA = os.path.join(HERE, "out", "garments.json")
KIT_MESH = os.path.join(HERE, "out", "kit_mesh.json.gz")

CS = 100.0          # pattern units per stud (GarmentCode works in centimetres; ours are centistuds)
SIM = 0.35          # metres per stud while simulating: an R6 is then 1.84 m, so cloth behaves like cloth
HEAD = 1.25         # R6Rig HEAD
# R6Rig.build: each part's centre and size (studs, Roblox axes: X right, Y up, -Z forward)
R6 = {
    "Torso": ((0.0, 3.0, 0.0), (2.0, 2.0, 1.0)),
    "Head": ((0.0, 4.0 + HEAD / 2, 0.0), (HEAD, HEAD, HEAD)),
    "Left Arm": ((-1.5, 3.0, 0.0), (1.0, 2.0, 1.0)),
    "Right Arm": ((1.5, 3.0, 0.0), (1.0, 2.0, 1.0)),
    "Left Leg": ((-0.5, 1.0, 0.0), (1.0, 2.0, 1.0)),
    "Right Leg": ((0.5, 1.0, 0.0), (1.0, 2.0, 1.0)),
}
TO_BLENDER = Matrix.Rotation(math.radians(90), 4, "X")  # Roblox (x, y, z) -> Blender (x, -z, y)


# ── GarmentCode ────────────────────────────────────────────────────────────────────────────
def garmentcode_dir():
    for d in (os.environ.get("GARMENTCODE_DIR"), os.path.join(TOOLS, "GarmentCode")):
        if d and os.path.isdir(os.path.join(d, "pygarment")):
            return d
    return None


def load_pygarment():
    d = garmentcode_dir()
    if not d:
        raise RuntimeError(f"GarmentCode not found in {TOOLS} (run tools/blender/setup_tools.sh, or set GARMENTCODE_DIR)")
    if d not in sys.path:
        sys.path.insert(0, d)
    # pygarment imports cairosvg for its SVG/PNG pattern pictures, which we never draw: a stand-in
    # keeps a machine without the Cairo library working
    try:
        import cairosvg  # noqa: F401
    except Exception:
        sys.modules["cairosvg"] = types.ModuleType("cairosvg")
    import warnings
    warnings.filterwarnings("ignore", category=SyntaxWarning)
    # pygarment was written for numpy < 2, which allowed np.cross on 2D vectors (bpy needs numpy 2):
    # give 2D vectors their scalar cross product again, everything else goes to numpy's own
    if not getattr(np.cross, "_garments_2d", False):
        _cross = np.cross

        def cross(a, b, *args, **kw):
            a_, b_ = np.asarray(a), np.asarray(b)
            if not args and not kw and a_.shape[-1:] == (2,) and b_.shape[-1:] == (2,):
                return a_[..., 0] * b_[..., 1] - a_[..., 1] * b_[..., 0]
            return _cross(a, b, *args, **kw)
        cross._garments_2d = True
        np.cross = cross
    import pygarment as pyg  # noqa: E402  (MIT, GarmentCode)
    from assets.garment_programs.circle_skirt import CircleArcPanel  # noqa: E402
    from assets.garment_programs.collars import HoodPanel  # noqa: E402
    return pyg, CircleArcPanel, HoodPanel


# ── the patterns (in centistuds; the panel's own 2D frame: x right, y up) ─────────────────────
def patterns(pyg, CircleArcPanel, HoodPanel):
    """name -> a function making (component, placement) where placement maps each panel to a
    function (design 2D in studs) -> initial 3D position (studs, Roblox axes)"""
    s = CS
    P = lambda *xy: [xy[0] * s, xy[1] * s]

    def curve(a, b, ctrl):
        """a quadratic Bezier edge, its control point relative to the edge (along, across)"""
        return pyg.CurveEdge(P(*a), P(*b), [ctrl])

    class RobePanel(pyg.Panel):
        """front or back of a long robe: shoulder seams either side of a neck opening, the side
        curving out over the chest and then flaring straight to a curved hem"""

        def __init__(self, name, neck_dip, length=4.35, shoulder=1.05, neck=0.42, chest=1.6, hem=2.0):
            super().__init__(name)
            e = self.edges
            e.append(pyg.Edge(P(-shoulder, 0), P(-neck, 0)))                        # 0 left shoulder
            e.append(curve((-neck, 0), (neck, 0), [0.5, -neck_dip / (2 * neck) * 2]))  # 1 neck
            e.append(pyg.Edge(P(neck, 0), P(shoulder, 0)))                          # 2 right shoulder
            e.append(curve((shoulder, 0), (chest, -0.75), [0.6, -0.25]))           # 3 right armhole side
            e.append(pyg.Edge(P(chest, -0.75), P(hem, -length)))                    # 4 right side
            e.append(curve((hem, -length), (-hem, -length), [0.5, 0.06]))          # 5 hem
            e.append(pyg.Edge(P(-hem, -length), P(-chest, -0.75)))                  # 6 left side
            e.append(curve((-chest, -0.75), (-shoulder, 0), [0.4, -0.25]))         # 7 left armhole side
            self.interfaces = {
                "shoulder_l": pyg.Interface(self, e[0]), "shoulder_r": pyg.Interface(self, e[2]),
                "side_r": pyg.Interface(self, e[3:5]), "side_l": pyg.Interface(self, e[6:8]),
            }

    def robe_long():
        c = pyg.Component("robe_long")
        c.front = RobePanel("robe_front", 0.32)
        c.back = RobePanel("robe_back", 0.08)
        c.stitching_rules = pyg.Stitches(
            (c.front.interfaces["shoulder_l"], c.back.interfaces["shoulder_l"]),
            (c.front.interfaces["shoulder_r"], c.back.interfaces["shoulder_r"]),
            (c.front.interfaces["side_r"], c.back.interfaces["side_r"]),
            (c.front.interfaces["side_l"], c.back.interfaces["side_l"]))
        top = 4.07
        place = {
            "robe_front": lambda x, y: (x, top + y, -0.66 - 0.03 * x * x),
            "robe_back": lambda x, y: (x, top + y, 0.66 + 0.03 * x * x),
        }
        return c, place

    class CapePanel(pyg.Panel):
        def __init__(self, name, top=2.7, bottom=3.7, length=3.75, sag=0.15):
            super().__init__(name)
            e = self.edges
            e.append(pyg.Edge(P(-top / 2, 0), P(top / 2, 0)))                            # 0 top
            e.append(pyg.Edge(P(top / 2, 0), P(bottom / 2, -length)))                     # 1 right
            e.append(curve((bottom / 2, -length), (-bottom / 2, -length), [0.5, sag / bottom * 2]))  # 2 hem
            e.append(pyg.Edge(P(-bottom / 2, -length), P(-top / 2, 0)))                   # 3 left
            self.interfaces = {"top": pyg.Interface(self, e[0])}

    class Band(pyg.Panel):
        """a narrow strip (a collar, a waistband) that a longer edge is gathered onto"""

        def __init__(self, name, length, width=0.1):
            super().__init__(name)
            self.edges = pyg.EdgeSeqFactory.from_verts(P(-length / 2, 0), P(length / 2, 0), P(length / 2, -width), P(-length / 2, -width), loop=True)
            self.interfaces = {"bottom": pyg.Interface(self, self.edges[2]).reverse()}

    def cape():
        c = pyg.Component("cape")
        c.panel = CapePanel("cape_panel")
        # gathered onto a band across the back of the shoulders (GarmentCode's ruffle: the longer
        # edge is sewn onto the shorter one, and the cloth falls in folds)
        c.band = Band("cape_band", 2.1)
        c.stitching_rules = pyg.Stitches((c.panel.interfaces["top"], c.band.interfaces["bottom"]))
        top = 4.03
        place = {"cape_panel": lambda x, y: (x, top - 0.1 + y, 0.66 + 0.05 * x * x),
                 "cape_band": lambda x, y: (x, top + 0.1 + y, 0.56 + 0.05 * x * x)}
        return c, place

    def coat_skirt():
        c = pyg.Component("coat_skirt")
        # GarmentCode's circle-arc panel: one piece, open at the front
        ring = ellipse_perimeter(1.14, 0.64)
        open_frac = 320 / 360
        c.panel = CircleArcPanel.from_all_length("coat_panel", 1.75 * s, ring * open_frac * s, 8.2 * s)
        c.stitching_rules = pyg.Stitches()
        return c, {"coat_panel": cone_wrap(c.panel, (1.14, 0.64), 2.16, open_frac, flare=0.32, drop=0.95)}

    class CloakBack(pyg.Panel):
        """the cloak's back: over both shoulders and arms, a neck dip in the middle of the top"""

        def __init__(self, name, half_top=2.25, half_hem=2.8, length=4.5, neck=0.55, dip=0.18):
            super().__init__(name)
            e = self.edges
            e.append(pyg.Edge(P(-half_top, 0), P(-neck, 0)))                               # 0 left shoulder
            e.append(curve((-neck, 0), (0, -dip), [0.5, -0.12]))                           # 1 neck, left half
            e.append(curve((0, -dip), (neck, 0), [0.5, -0.12]))                            # 2 neck, right half
            e.append(pyg.Edge(P(neck, 0), P(half_top, 0)))                                 # 3 right shoulder
            e.append(pyg.Edge(P(half_top, 0), P(half_hem, -length)))                        # 4 right side
            e.append(curve((half_hem, -length), (-half_hem, -length), [0.5, 0.03]))        # 5 hem
            e.append(pyg.Edge(P(-half_hem, -length), P(-half_top, 0)))                      # 6 left side

    class CloakFront(pyg.Panel):
        """one side of the open front (side -1 = the wearer's left, x < 0)"""

        def __init__(self, name, side, half_top=2.25, half_hem=2.8, length=4.5, neck=0.55, open_top=0.3, open_hem=0.5):
            super().__init__(name)
            k = side
            pts = [(k * half_top, 0), (k * neck, 0), (k * open_top, -0.3), (k * open_hem, -length), (k * half_hem, -length)]
            if side > 0:  # keep the loop the same way round on both sides
                pts = pts[::-1]
            e = self.edges
            for i in range(len(pts)):
                a, b = pts[i], pts[(i + 1) % len(pts)]
                if {a, b} == {(k * neck, 0), (k * open_top, -0.3)}:
                    e.append(curve(a, b, [0.5, 0.15 if side < 0 else -0.15]))
                else:
                    e.append(pyg.Edge(P(*a), P(*b)))

        def edge(self, a, b):
            want = {(round(a[0], 2), round(a[1], 2)), (round(b[0], 2), round(b[1], 2))}
            for ed in self.edges:
                ends = {(round(ed.start[0] / CS, 2), round(ed.start[1] / CS, 2)), (round(ed.end[0] / CS, 2), round(ed.end[1] / CS, 2))}
                if ends == want:
                    return ed
            raise KeyError((a, b))

    def cloak_hooded(with_hood=True):
        c = pyg.Component("cloak_hooded")
        c.back = CloakBack("cloak_back")
        c.front_l = CloakFront("cloak_front_l", -1)
        c.front_r = CloakFront("cloak_front_r", 1)
        top = 4.1
        place = {"cloak_back": lambda x, y: (x, top + y, 0.72 + 0.04 * x * x),
                 "cloak_front_l": lambda x, y: (x, top + y, -0.72 - 0.04 * x * x),
                 "cloak_front_r": lambda x, y: (x, top + y, -0.72 - 0.04 * x * x)}
        bk, fl, fr = c.back.edges, c.front_l, c.front_r
        I = pyg.Interface
        rules = [
            (I(c.back, bk[0]), I(fl, fl.edge((-2.25, 0), (-0.55, 0)))),        # shoulders
            (I(c.back, bk[3]), I(fr, fr.edge((0.55, 0), (2.25, 0)))),
            (I(c.back, bk[6]), I(fl, fl.edge((-2.8, -4.5), (-2.25, 0)))),      # sides
            (I(c.back, bk[4]), I(fr, fr.edge((2.25, 0), (2.8, -4.5)))),
        ]
        if with_hood:
            # GarmentCode's hood: two side panels sewn along the crown, their lower edges round the neck
            hood = lambda n: HoodPanel(n, 0.3 * s, 0.12 * s, 0.4 * s, 0.62 * s, 1.5 * s, 1.35 * s, 0.75 * s)
            c.hood_l, c.hood_r = hood("hood_l"), hood("hood_r")
            place["hood_l"], place["hood_r"] = hood_wrap(c.hood_l, -1), hood_wrap(c.hood_r, 1)
            rules += [
                (c.hood_l.interfaces["to_other_side"], c.hood_r.interfaces["to_other_side"]),
                (c.hood_l.interfaces["to_bodice"], I.from_multiple(I(fl, fl.edge((-0.55, 0), (-0.3, -0.3))), I(c.back, bk[1]))),
                (c.hood_r.interfaces["to_bodice"], I.from_multiple(I(fr, fr.edge((0.55, 0), (0.3, -0.3))), I(c.back, bk[2]))),
            ]
        c.stitching_rules = pyg.Stitches(*rules)
        return c, place

    class SleevePanel(pyg.Panel):
        def __init__(self, name, top=4.6, bottom=7.4, length=1.95):
            super().__init__(name)
            e = self.edges
            e.append(pyg.Edge(P(-top / 2, 0), P(top / 2, 0)))                            # 0 top
            e.append(pyg.Edge(P(top / 2, 0), P(bottom / 2, -length)))                     # 1 seam
            e.append(curve((bottom / 2, -length), (-bottom / 2, -length), [0.5, 0.02]))   # 2 hem
            e.append(pyg.Edge(P(-bottom / 2, -length), P(-top / 2, 0)))                   # 3 seam
            self.interfaces = {"a": pyg.Interface(self, e[1]), "b": pyg.Interface(self, e[3]).reverse()}

    def sleeve_loose():
        c = pyg.Component("sleeve_loose")
        c.panel = SleevePanel("sleeve_panel")
        c.stitching_rules = pyg.Stitches((c.panel.interfaces["a"], c.panel.interfaces["b"]))
        cx, top = R6["Right Arm"][0][0], 3.97

        def wrap(x, y):
            # round the arm, the seam on the inside (toward the torso), widening to the hem: each
            # row of the panel goes once round, so the cloth starts unstretched
            perim = 4.6 + (7.4 - 4.6) * min(1.0, -y / 1.95)
            r = perim / (2 * math.pi)
            a = x / perim * 2 * math.pi
            return (cx + r * math.cos(a), top + y * 0.97, r * math.sin(a))
        return c, {"sleeve_panel": wrap}

    def hood():
        """GarmentCode's hood on its own: the two HoodPanels sewn along the crown, their lower
        edges pinned round the base of the head (the cloak's neckline)"""
        c = pyg.Component("hood")
        mk = lambda n: HoodPanel(n, 0.3 * s, 0.12 * s, 0.42 * s, 0.6 * s, 1.5 * s, 1.35 * s, 0.75 * s)
        c.hood_l, c.hood_r = mk("hood_l"), mk("hood_r")
        place = {"hood_l": hood_wrap(c.hood_l, -1), "hood_r": hood_wrap(c.hood_r, 1)}
        c.stitching_rules = pyg.Stitches((c.hood_l.interfaces["to_other_side"], c.hood_r.interfaces["to_other_side"]))
        return c, place

    return {"robe_long": robe_long, "cloak_hooded": cloak_hooded, "cloak": lambda: cloak_hooded(False), "hood": hood, "coat_skirt": coat_skirt,
            "cape": cape, "sleeve_loose": sleeve_loose}


def ellipse_perimeter(a, b):
    return math.pi * (3 * (a + b) - math.sqrt((3 * a + b) * (a + 3 * b)))


def _sector_frame(panel):
    """a circle-arc panel's apex and spread, from its two straight sides (design studs)"""
    e = panel.edges
    a0, a1 = np.array(e[1].start) / CS, np.array(e[1].end) / CS
    b0, b1 = np.array(e[3].start) / CS, np.array(e[3].end) / CS
    d1, d2 = a1 - a0, b1 - b0
    m = np.array([d1, -d2]).T
    t = np.linalg.solve(m, b0 - a0)
    apex = a0 + t[0] * d1
    top = np.array(e[0].start) / CS
    r_top = float(np.linalg.norm(top - apex))
    theta = 2 * math.asin(min(1.0, np.linalg.norm(np.array(e[0].end) / CS - top) / (2 * r_top)))
    if np.linalg.norm(np.array(e[2].start) / CS - apex) > r_top and abs(theta) < 1e-6:
        theta = 1e-3
    return apex, r_top, theta


def _sector_polar(apex, x, y):
    v = np.array([x, y]) - apex
    s = float(np.linalg.norm(v))
    alpha = math.atan2(v[0], -v[1])  # 0 straight down the middle of the panel
    return s, alpha


def cone_wrap(panel, ring, top_y, open_frac, flare=0.3, drop=0.95):
    """a circle-arc panel round the body: its top arc on an elliptical ring at top_y (the opening
    at the front), the rest falling outward at `flare` per stud of slant"""
    apex, r_top, theta = _sector_frame(panel)

    def f(x, y):
        s, alpha = _sector_polar(apex, x, y)
        phi = alpha / max(1e-6, theta / 2) * math.pi * open_frac  # 0 = the back (+Z)
        d = max(0.0, s - r_top)
        rx, rz = ring[0] + flare * d, ring[1] + flare * d
        return (rx * math.sin(phi), top_y - drop * d, rz * math.cos(phi))
    return f


def cloak_wrap(panel, ring, top_y, open_frac, out=(2.3, 1.0), shelf=0.12):
    """the cloak's body: from the neck ring out over the shoulders (a shelf just above them), then
    straight down outside the arms"""
    apex, r_top, theta = _sector_frame(panel)
    reach = out[0] - ring[0]

    def f(x, y):
        s, alpha = _sector_polar(apex, x, y)
        phi = alpha / max(1e-6, theta / 2) * math.pi * open_frac
        d = max(0.0, s - r_top)
        if d <= reach:
            k = d / reach
            rx, rz = ring[0] + (out[0] - ring[0]) * k, ring[1] + (out[1] - ring[1]) * k
            yy = top_y - shelf * k
        else:
            rx, rz = out
            yy = top_y - shelf - (d - reach)
        return (rx * math.sin(phi), yy, rz * math.cos(phi))
    return f


def hood_wrap(panel, side):
    """a hood half round the head: its crown seam over the top and back, its lower edge at the
    neck; side -1 = left (x < 0), 1 = right"""
    xs = [p for e in panel.edges for p in (e.start[0], e.end[0])]
    ys = [p for e in panel.edges for p in (e.start[1], e.end[1])]
    x0, x1 = min(xs) / CS, max(xs) / CS
    y0, y1 = min(ys) / CS, max(ys) / CS
    def f(x, y):
        u = (x - x0) / max(1e-6, x1 - x0)          # 0 at the back of the hood, 1 at the face
        v = (y - y0) / max(1e-6, y1 - y0)          # 0 at the neck, 1 at the crown
        phi = 0.82 * math.pi * u                   # from the back (+Z) round to beside the face
        r = 0.97
        return (side * r * math.sin(phi), 4.1 + v * 1.5, r * math.cos(phi))
    f.side = side
    f.mirror = lambda: hood_wrap(panel, -side)
    return f


# ── pattern -> triangles ───────────────────────────────────────────────────────────────────
def edge_curve(V, e):
    """an assembled edge as an svgpathtools curve in the panel's own frame (y up).
    (BasicPattern._edge_as_curve draws for SVG, y down, so its arcs and Bezier bulges come out
    mirrored across the edge for us: this keeps the design's side)"""
    import svgpathtools as svgpath
    from pygarment.pattern.utils import rel_to_abs_2d
    start, end = V[e["endpoints"][0]], V[e["endpoints"][1]]
    c = lambda p: complex(p[0], p[1])
    cv = e.get("curvature")
    if not cv:
        return svgpath.Line(c(start), c(end))
    if isinstance(cv, list) or cv["type"] == "quadratic":
        cp = rel_to_abs_2d(start, end, cv if isinstance(cv, list) else cv["params"][0])
        return svgpath.QuadraticBezier(c(start), c(cp), c(end))
    if cv["type"] == "cubic":
        cps = [rel_to_abs_2d(start, end, p) for p in cv["params"]]
        return svgpath.CubicBezier(c(start), c(cps[0]), c(cps[1]), c(end))
    if cv["type"] == "circle":
        radius, large_arc, right = cv["params"]
        return svgpath.Arc(c(start), complex(radius, radius), 0, bool(large_arc), bool(right), c(end))
    raise NotImplementedError(cv["type"])


def _resample(curve, n):
    """n+1 points along an svgpathtools curve, evenly by arc length"""
    t = np.linspace(0, 1, 200)
    pts = np.array([[curve.point(x).real, curve.point(x).imag] for x in t])
    seg = np.linalg.norm(np.diff(pts, axis=0), axis=1)
    cum = np.concatenate([[0], np.cumsum(seg)])
    target = np.linspace(0, cum[-1], n + 1)
    return np.column_stack([np.interp(target, cum, pts[:, 0]), np.interp(target, cum, pts[:, 1])]), float(cum[-1])


def _inside(poly, pts):
    from matplotlib.path import Path
    return Path(poly).contains_points(pts)


def _seg_dist(pts, poly):
    a = poly
    b = np.roll(poly, -1, axis=0)
    d = np.full(len(pts), np.inf)
    for i in range(len(a)):
        ab = b[i] - a[i]
        t = np.clip(((pts - a[i]) @ ab) / max(1e-12, ab @ ab), 0, 1)
        d = np.minimum(d, np.linalg.norm(pts - (a[i] + t[:, None] * ab), axis=1))
    return d


def triangulate_panel(boundary, h):
    """a closed boundary polygon (studs) -> (points, triangles): the boundary points first, then a
    triangular lattice inside, Delaunay-joined, triangles outside the outline dropped"""
    from scipy.spatial import Delaunay
    lo, hi = boundary.min(0), boundary.max(0)
    ys = np.arange(lo[1] + h * 0.5, hi[1], h * math.sqrt(3) / 2)
    pts = []
    for j, y in enumerate(ys):
        xs = np.arange(lo[0] + (h / 2 if j % 2 else 0), hi[0], h)
        pts += [(x, y) for x in xs]
    pts = np.array(pts) if pts else np.zeros((0, 2))
    if len(pts):
        keep = _inside(boundary, pts) & (_seg_dist(pts, boundary) > 0.55 * h)
        pts = pts[keep]
    allp = np.vstack([boundary, pts])
    tri = Delaunay(allp).simplices
    cen = allp[tri].mean(1)
    ok = _inside(boundary, cen)
    # drop slivers along the outline whose corners are all boundary points spanning a concavity
    nb = len(boundary)
    allb = (tri < nb).all(1)
    if allb.any():
        ok &= ~(allb & ~_inside(boundary, cen))
    tri = tri[ok]
    # wind every triangle counter-clockwise in the panel plane
    a, b, c = allp[tri[:, 0]], allp[tri[:, 1]], allp[tri[:, 2]]
    cross = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0])
    tri[cross < 0] = tri[cross < 0][:, [0, 2, 1]]
    return allp, tri


def build_cloth(comp, place, h=0.1):
    """assemble the pattern (pygarment), cut each panel into triangles of about h studs, place it
    in 3D and return arrays for the cloth mesh, with the sewing pairs"""
    from pygarment.garmentcode.panel import Panel
    panels = {}

    def walk(c):
        for sub in c._get_subcomponents():
            if isinstance(sub, Panel):
                panels[sub.name] = sub
            else:
                walk(sub)
    walk(comp)
    # the design-frame origin of each panel before assembly re-pivots it (Panel.set_pivot moves
    # the vertices by the whole-unit part of the first vertex)
    shift = {n: np.array([int(p.edges[0].start[0]), int(p.edges[0].start[1])], dtype=np.float64) / CS for n, p in panels.items()}
    spec_obj = comp.assembly()
    spec = spec_obj.pattern
    # how many segments each edge gets: stitched edges share the larger count
    curves, lengths = {}, {}
    for pname, pd in spec["panels"].items():
        V = np.array(pd["vertices"], np.float64)
        for ei, e in enumerate(pd["edges"]):
            cv = edge_curve(V, e)
            curves[(pname, ei)] = cv
            lengths[(pname, ei)] = cv.length() / CS
    nseg = {k: max(1, int(round(L / h))) for k, L in lengths.items()}
    for a, b in spec["stitches"]:
        ka, kb = (a["panel"], a["edge"]), (b["panel"], b["edge"])
        n = max(nseg[ka], nseg[kb])
        nseg[ka] = nseg[kb] = n
    verts3, flat, faces, designs = [], [], [], {}
    edge_idx = {}
    panel_of = []
    ox = 0.0
    for pname, pd in spec["panels"].items():
        base = len(verts3)
        bpts, eidx = [], {}
        for ei in range(len(pd["edges"])):
            pts, _ = _resample(curves[(pname, ei)], nseg[(pname, ei)])
            pts = pts / CS
            start = len(bpts)
            bpts += pts[:-1].tolist()
            eidx[ei] = list(range(start, start + len(pts)))
        nb = len(bpts)
        for ei in eidx:  # the last point of each edge is the first of the next
            eidx[ei] = [i % nb for i in eidx[ei]]
        boundary = np.array(bpts)
        pts, tri = triangulate_panel(boundary, h)
        f = place[pname]
        sh = shift[pname]
        # the assembled panel is in its own frame (first vertex at 0): back to the design frame
        design = pts + sh
        designs[pname] = (base, design)
        for p in design:
            verts3.append(f(float(p[0]), float(p[1])))
        lo = pts.min(0)
        for p in pts:
            flat.append((ox + p[0] - lo[0], p[1] - lo[1], 0.0))
        ox += float(np.ptp(pts[:, 0])) + 1.0
        faces += (tri + base).tolist()
        for ei, idx in eidx.items():
            edge_idx[(pname, ei)] = [base + i for i in idx]
        panel_of += [pname] * len(pts)
    # sewing: pair the points of stitched edges, in whichever direction lies closer in 3D
    V3 = np.array(verts3)

    def pairing():
        out = []
        for a, b in spec["stitches"]:
            ia, ib = edge_idx[(a["panel"], a["edge"])], edge_idx[(b["panel"], b["edge"])]
            fwd = np.linalg.norm(V3[ia] - V3[ib], axis=1).sum()
            rev = np.linalg.norm(V3[ia] - V3[ib[::-1]], axis=1).sum()
            ib = ib if fwd <= rev else ib[::-1]
            out += [(i, j) for i, j in zip(ia, ib) if i != j]
        return out
    pairs = pairing()
    # a panel placed on one side (a hood half) whose seams lead to the other side's neckline is
    # put on that side instead
    owner = np.array([0] * len(V3))
    names = list(designs)
    for k, (pn, (base, design)) in enumerate(designs.items()):
        owner[base:base + len(design)] = k
    moved = False
    for k, pn in enumerate(names):
        f = place[pn]
        if not hasattr(f, "side"):
            continue
        partners = [j if owner[i] == k else i for i, j in pairs if (owner[i] == k) != (owner[j] == k)]
        partners = [q for q in partners if not hasattr(place[names[owner[q]]], "side")]
        if partners and np.mean(V3[partners, 0]) * f.side < 0:
            g = f.mirror()
            base, design = designs[pn]
            for q, p in enumerate(design):
                V3[base + q] = g(float(p[0]), float(p[1]))
            moved = True
    if moved:
        pairs = pairing()
    return {"verts": V3, "flat": np.array(flat), "faces": np.array(faces), "pairs": pairs, "edge_idx": edge_idx,
            "spec": spec, "panel_of": panel_of}


# ── the body proxy ──────────────────────────────────────────────────────────────────────────
def proxy_objects(parts, scale=1.0, bevel=0.06, name="proxy"):
    """R6 parts as bevelled boxes (the head a cylinder), in Blender space, `scale` metres/stud"""
    objs = []
    for part in parts:
        (cx, cy, cz), (sx, sy, sz) = R6[part]
        me = bpy.data.meshes.new(f"{name}_{part}")
        bm = bmesh.new()
        if part == "Head":
            bmesh.ops.create_cone(bm, cap_ends=True, segments=24, radius1=sx * 0.5, radius2=sx * 0.5, depth=sy)
            # (create_cone runs along Blender Z = Roblox Y already)
        else:
            bmesh.ops.create_cube(bm, size=1.0)
            bmesh.ops.scale(bm, vec=(sx, sz, sy), verts=bm.verts)  # Blender (x, y, z) = Roblox (x, -z, y)
            if bevel:
                bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect="EDGES", profile=0.5)
        bmesh.ops.translate(bm, vec=(cx, -cz, cy), verts=bm.verts)
        bmesh.ops.scale(bm, vec=(scale, scale, scale), verts=bm.verts)
        bm.to_mesh(me)
        bm.free()
        for p in me.polygons:
            p.use_smooth = part == "Head"
        ob = bpy.data.objects.new(f"{name}_{part}", me)
        bpy.context.scene.collection.objects.link(ob)
        objs.append(ob)
    return objs


# ── the drape ───────────────────────────────────────────────────────────────────────────────
GARMENT = {
    # colliders, pinned (a rule on the design frame), self-collision, frames, budget (triangles,
    # both sides), the part it hangs on
    "robe_long": dict(parts=["Torso", "Head", "Left Leg", "Right Leg"], pin=None, self_coll=True, frames=110, budget=2600, part="Torso"),
    "cloak_hooded": dict(parts=["Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg"], pin=None, self_coll=True, frames=120,
                         budget=3400, part="Torso"),
    "coat_skirt": dict(parts=["Torso", "Left Leg", "Right Leg"], pin=[("coat_panel", 0)], self_coll=False, frames=90, budget=1800, part="Torso"),
    "cape": dict(parts=["Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg"], pin=[("cape_band", None)], self_coll=False, frames=100,
                 budget=1800, part="Torso"),
    "sleeve_loose": dict(parts=["Right Arm"], pin=[("sleeve_panel", 0)], self_coll=False, frames=80, budget=900, part="Right Arm"),
}


# (the cloak without its hood: a check that the body drapes on its own)
GARMENT["cloak"] = dict(GARMENT["cloak_hooded"], budget=3000)
GARMENT["hood"] = dict(parts=["Head", "Torso", "Left Arm", "Right Arm"], pin=[("hood_l", 0), ("hood_l", 1), ("hood_r", 0), ("hood_r", 1)],
                       self_coll=False, frames=90, budget=1200, part="Torso")
# the hooded cloak is draped in two passes (the cloak, then the hood pinned at its neckline) and
# joined: sewing the hood into the cloak in one pass tangles the neck seam
GARMENT["cloak_hooded"]["compose"] = ["cloak", "hood"]
FIVE = ["robe_long", "cloak_hooded", "coat_skirt", "cape", "sleeve_loose"]


def drape(name, cloth, cfg, frames=None, verbose=False):
    """simulate the cloth; returns (welded verts in studs, faces, seconds)"""
    scale = SIM
    t0 = time.time()
    V = cloth["verts"] * scale
    # Roblox -> Blender axes
    Vb = np.column_stack([V[:, 0], -V[:, 2], V[:, 1]])
    me = bpy.data.meshes.new(name)
    edges = [tuple(p) for p in cloth["pairs"]]
    me.from_pydata(Vb.tolist(), edges, cloth["faces"].tolist())
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    # pins
    pin = cfg["pin"]
    if pin:
        vg = ob.vertex_groups.new(name="pin")
        idx = []
        for pname, ei in pin:
            if ei is None:  # the whole panel
                idx += [i for i, pn in enumerate(cloth["panel_of"]) if pn == pname]
            else:
                idx += cloth["edge_idx"][(pname, ei)]
        vg.add(sorted(set(idx)), 1.0, "REPLACE")
    colliders = proxy_objects(cfg["parts"], scale)
    for c in colliders:
        mod = c.modifiers.new("collision", "COLLISION")
        c.collision.thickness_outer = 0.012
        c.collision.thickness_inner = 0.05
        c.collision.cloth_friction = 8.0
    mod = ob.modifiers.new("cloth", "CLOTH")
    st = mod.settings
    st.quality = 8
    st.mass = 0.25
    st.air_damping = 2.0
    st.tension_stiffness = st.compression_stiffness = 18.0
    st.shear_stiffness = 6.0
    st.bending_stiffness = 0.6
    st.tension_damping = st.compression_damping = 6.0
    st.use_sewing_springs = True
    st.sewing_force_max = 6.0
    st.shrink_min = 0.0
    if pin:
        st.vertex_group_mass = "pin"
        st.pin_stiffness = 1.0
    cs = mod.collision_settings
    cs.collision_quality = 4
    cs.distance_min = 0.006
    cs.use_self_collision = cfg["self_coll"]
    cs.self_distance_min = 0.004
    cs.self_friction = 5.0
    # no gravity while the seams close, then let it fall
    w = st.effector_weights
    w.gravity = 0.0
    w.keyframe_insert("gravity", frame=1)
    w.keyframe_insert("gravity", frame=22)
    w.gravity = 1.0
    w.keyframe_insert("gravity", frame=40)
    sc = bpy.context.scene
    n = frames or cfg["frames"]
    sc.frame_start, sc.frame_end = 1, n
    mod.point_cache.frame_start, mod.point_cache.frame_end = 1, n
    for f in range(1, n + 1):
        sc.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    P = np.array([v.co[:] for v in ev.data.vertices], np.float64) / scale
    for c in colliders:
        bpy.data.objects.remove(c)
    bpy.data.objects.remove(ob)
    # back to Roblox axes
    P = np.column_stack([P[:, 0], P[:, 2], -P[:, 1]])
    # weld the seams: union the sewing pairs
    parent = list(range(len(P)))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i
    gap = []
    for i, j in cloth["pairs"]:
        gap.append(float(np.linalg.norm(P[i] - P[j])))
        ri, rj = find(i), find(j)
        if ri != rj:
            parent[rj] = ri
    roots = [find(i) for i in range(len(P))]
    uniq = {r: k for k, r in enumerate(sorted(set(roots)))}
    acc = np.zeros((len(uniq), 3))
    cnt = np.zeros(len(uniq))
    for i, r in enumerate(roots):
        acc[uniq[r]] += P[i]
        cnt[uniq[r]] += 1
    W = acc / cnt[:, None]
    Fw = [[uniq[roots[i]] for i in f] for f in cloth["faces"]]
    Fw = [f for f in Fw if len(set(f)) == 3]
    info = {"seconds": round(time.time() - t0, 1), "frames": n, "sim_verts": len(P), "seam_gap_max": round(max(gap) if gap else 0.0, 4),
            "seam_gap_mean": round(float(np.mean(gap)) if gap else 0.0, 4)}
    return W, Fw, info


def finish(W, F, budget, thickness=0.035, body_axis=(0.0, 0.0)):
    """welded cloth -> a closed-ish shell: normals out from the body, decimated to half the
    budget, then given a thickness (both sides drawn, like the kit's cloth slabs)"""
    me = bpy.data.meshes.new("garment")
    me.from_pydata(W.tolist(), [], F)
    me.validate()
    me.update()
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    # drop triangles the solver stretched into long splinters (a seam point caught on the wrong
    # side of a collider): any edge over 6x the cloth's median edge
    lens = sorted(e.calc_length() for e in bm.edges)
    if lens:
        cap = lens[len(lens) // 2] * 6
        bad = [f for f in bm.faces if any(e.calc_length() > cap for e in f.edges)]
        if bad:
            bmesh.ops.delete(bm, geom=bad, context="FACES")
            loose = [v for v in bm.verts if not v.link_faces]
            bmesh.ops.delete(bm, geom=loose, context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    # outward: away from the body's vertical axis
    score = 0.0
    for f in bm.faces:
        c = f.calc_center_median()
        out = Vector((c.x - body_axis[0], 0, c.z - body_axis[1]))
        score += out.dot(f.normal) * f.calc_area()
    if score < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    # a light relax of the simulation's jitter, keeping the folds
    for _ in range(2):
        bmesh.ops.smooth_vert(bm, verts=[v for v in bm.verts if not v.is_boundary], factor=0.35, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("garment", me)
    bpy.context.scene.collection.objects.link(ob)
    single = budget // 2
    have = len(me.polygons)
    d = ob.modifiers.new("dec", "DECIMATE")
    d.ratio = min(1.0, single / have)
    d.use_collapse_triangulate = True
    so = ob.modifiers.new("thick", "SOLIDIFY")
    so.thickness = thickness
    so.offset = 1.0
    so.use_rim = True
    # (no even-thickness: at a sharp fold it pushes a vertex out into a long spike)
    so.use_even_offset = False
    so.thickness_clamp = 1.0
    ob.modifiers.new("tri", "TRIANGULATE")
    # two sides plus the rim round the open edges: cut further until the whole shell fits
    for _ in range(8):
        dg = bpy.context.evaluated_depsgraph_get()
        out = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
        n = len(out.polygons)
        if n <= budget:
            break
        bpy.data.meshes.remove(out)
        d.ratio *= budget / n * 0.98
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    for p in out.polygons:
        p.use_smooth = True
    return out


def to_entry(me, part, extra=None):
    """a mesh in studs (Roblox axes, world) -> a kit entry in its unit box, plus its box in the
    part's space"""
    V = np.array([v.co[:] for v in me.vertices], np.float64)
    lo, hi = V.min(0), V.max(0)
    size, centre = hi - lo, (hi + lo) / 2
    U = (V - centre) / np.maximum(1e-6, size)
    for i, v in enumerate(me.vertices):
        v.co = U[i]
    me.update()
    me.calc_loop_triangles()
    r4 = lambda x: round(float(x), 4) + 0.0
    r3 = lambda x: round(float(x), 3) + 0.0
    v, n, t = [], [], []
    for x in me.vertices:
        v += [r4(c) for c in x.co]
        n += [r3(c) for c in x.normal]
    for tri in me.loop_triangles:
        t += list(tri.vertices)
    pc = np.array(R6[part][0])
    e = {"v": v, "n": n, "t": t, "part": part,
         "box": {"size": [r4(c) for c in size], "centre": [r4(c) for c in centre - pc]}}
    if extra:
        e.update(extra)
    # put the studs back for whoever renders it next
    for i, x in enumerate(me.vertices):
        x.co = V[i]
    me.update()
    return e


def arrays(me):
    me.calc_loop_triangles()
    return (np.array([v.co[:] for v in me.vertices]), np.array([t.vertices[:] for t in me.loop_triangles]))


def mesh_from(V, T, name="mesh"):
    me = bpy.data.meshes.new(name)
    me.from_pydata(np.asarray(V).tolist(), [], np.asarray(T).tolist())
    me.update()
    for p in me.polygons:
        p.use_smooth = True
    return me


def mirror_x(me, name):
    m = me.copy()
    m.name = name
    m.transform(Matrix.Scale(-1, 4, Vector((1, 0, 0))))
    m.flip_normals()
    m.update()
    return m


# ── renders ─────────────────────────────────────────────────────────────────────────────────
def _mat(name, rgb, rough=0.6, sheen=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = tuple(c ** 2.2 for c in rgb) + (1,)
    b.inputs["Roughness"].default_value = rough
    if sheen and "Sheen Weight" in b.inputs:
        b.inputs["Sheen Weight"].default_value = sheen
    return m


def _place_mesh(me, mat, name, loc=(0, 0, 0), rot_deg=0.0):
    """a studs/Roblox-axes mesh shown in Blender space"""
    m = me.copy()
    m.transform(TO_BLENDER)
    m.materials.clear()
    m.materials.append(mat)
    ob = bpy.data.objects.new(name, m)
    ob.location = loc
    ob.rotation_euler = (0, 0, math.radians(rot_deg))
    bpy.context.scene.collection.objects.link(ob)
    return ob


def kit_role_mesh(role, size, centre, rot_x_deg=0.0):
    """a kit role (kit_mesh.json.gz) stretched to a part box, in studs/Roblox axes"""
    import gzip
    with gzip.open(KIT_MESH, "rt") as fh:
        e = json.load(fh)["roles"][role]
    V = np.array(e["v"]).reshape(-1, 3) * np.array(size)
    if rot_x_deg:
        a = math.radians(rot_x_deg)
        R = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
        V = V @ R.T
    V = V + np.array(centre)
    T = np.array(e["t"]).reshape(-1, 3)
    me = bpy.data.meshes.new(role)
    me.from_pydata(V.tolist(), [], T.tolist())
    me.update()
    for p in me.polygons:
        p.use_smooth = True
    return me


def render_scene(path, meshes, views=(("front", 200), ("back", 20)), size=(460, 640), samples=32):
    """meshes: [(studs mesh, rgb)] on the full R6 proxy, one shot per view (camera azimuth in
    degrees, 180 = straight at the front)"""
    import contact_sheet as cs
    import cv2
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = size
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.2, 0.22, 0.27, 1)  # soft ambient: the back view is lit too
    sc.world = world
    skin = _mat("skin", (0.86, 0.7, 0.58), 0.5)
    objs = proxy_objects(list(R6), 1.0, bevel=0.05, name="show")
    for o in objs:
        o.data.materials.append(skin)
    for i, (me, rgb) in enumerate(meshes):
        objs.append(_place_mesh(me, _mat(f"cloth{i}", rgb, 0.75, 0.4), f"g{i}"))
    floor = bpy.data.objects.new("floor", bpy.data.meshes.new("floor"))
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=12)
    bm.to_mesh(floor.data)
    bm.free()
    floor.data.materials.append(_mat("floor", (0.16, 0.17, 0.2), 0.9))
    sc.collection.objects.link(floor)
    objs.append(floor)
    lights = []
    for j, (rot, e, col) in enumerate((((55, 0, 150), 3.2, (1, 0.96, 0.9)), ((65, 0, 250), 1.2, (0.8, 0.88, 1.0)), ((-55, 0, -20), 2.0, (0.85, 0.9, 1.0)))):
        l = bpy.data.objects.new(f"l{j}", bpy.data.lights.new(f"l{j}", "SUN"))
        l.data.energy, l.data.color = e, col
        l.data.angle = math.radians(6)
        l.rotation_euler = [math.radians(a) for a in rot]
        sc.collection.objects.link(l)
        lights.append(l)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens = 60
    sc.collection.objects.link(cam)
    sc.camera = cam
    shots = []
    target = Vector((0, 0, 2.6))
    for label, az in views:
        a = math.radians(az)
        # Roblox front (-Z) is Blender +Y: azimuth 180 looks at the front
        cam.location = target + Vector((math.sin(a) * 11.5, -math.cos(a) * 11.5, 1.6))
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        p = path.replace(".png", f"_{label}.png")
        sc.render.filepath = p
        bpy.ops.render.render(write_still=True)
        shots.append(cs.load(p))
        os.remove(p)
    img = np.hstack(shots)
    cv2.imwrite(path, img)
    for o in objs + lights + [cam]:
        bpy.data.objects.remove(o)
    return path


# ── CLI ────────────────────────────────────────────────────────────────────────────────────
COLOURS = {"robe_long": (0.32, 0.36, 0.62), "cloak_hooded": (0.25, 0.3, 0.26), "coat_skirt": (0.46, 0.3, 0.2), "cape": (0.62, 0.14, 0.16),
           "sleeve_loose": (0.55, 0.5, 0.72), "cloak": (0.25, 0.3, 0.26)}


def make(names, frames=None, h=0.1, render=True, out_dir=OUT, data_path=DATA, verbose=False):
    pyg, CircleArcPanel, HoodPanel = load_pygarment()
    pats = patterns(pyg, CircleArcPanel, HoodPanel)
    os.makedirs(out_dir, exist_ok=True)
    roles, report, shown = {}, {}, {}
    for name in names:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        cfg = GARMENT[name]
        parts_ = cfg.get("compose") or [name]
        Ws, Fs, infos, panels, seams = [], [], [], 0, 0
        for sub in parts_:
            bpy.ops.wm.read_factory_settings(use_empty=True)
            comp, place = pats[sub]()
            cloth = build_cloth(comp, place, h)
            Wi, Fi, ii = drape(sub, cloth, GARMENT[sub], frames, verbose)
            Fs += [[k + sum(len(w) for w in Ws) for k in f] for f in Fi]
            Ws.append(Wi)
            infos.append(ii)
            panels += len(cloth["spec"]["panels"])
            seams += len(cloth["spec"]["stitches"])
        W, F = np.vstack(Ws), Fs
        info = {"seconds": round(sum(i["seconds"] for i in infos), 1), "frames": max(i["frames"] for i in infos),
                "sim_verts": sum(i["sim_verts"] for i in infos), "seam_gap_max": max(i["seam_gap_max"] for i in infos),
                "passes": parts_}
        axis = (R6[cfg["part"]][0][0], R6[cfg["part"]][0][2]) if cfg["part"] != "Torso" else (0.0, 0.0)
        me = finish(W, F, cfg["budget"], body_axis=axis)
        info.update({"panels": panels, "stitches": seams, "tris": len(me.polygons),
                     "simulator": "blender-cloth (sewing springs)"})
        if name == "sleeve_loose":
            roles["sleeve_loose_r"] = to_entry(me, "Right Arm")
            ml = mirror_x(me, "sleeve_loose_l")
            roles["sleeve_loose_l"] = to_entry(ml, "Left Arm")
            shown[name] = [arrays(me), arrays(ml)]
        else:
            roles[name] = to_entry(me, cfg["part"])
            shown[name] = [arrays(me)]
        report[name] = info
        print(f"{name:14s} {info['panels']} panels, {info['stitches']} seams, {info['sim_verts']} cloth verts, {info['frames']} frames "
              f"in {info['seconds']} s -> {info['tris']} tris (seam gap max {info['seam_gap_max']} studs)")
        if render:
            bpy.ops.wm.read_factory_settings(use_empty=True)
            keep = [mesh_from(V, T, name) for V, T in shown[name]]
            p = render_scene(os.path.join(out_dir, f"{name}.png"), [(m, COLOURS[name]) for m in keep])
            report[name]["render"] = p
    old = {}
    if os.path.exists(data_path):
        try:
            old = json.load(open(data_path)).get("roles", {})
        except Exception:
            old = {}
    old.update(roles)
    with open(data_path, "w") as fh:
        json.dump({"format": 1, "axes": "roblox: X right, Y up, -Z forward; each role in its unit box", "winding": "ccw",
                   "note": "R6 garments draped by tools/blender/garments.py; box = the part's size and centre in its R6 part's space (studs)",
                   "roles": old}, fh, separators=(",", ":"))
    with open(os.path.join(out_dir, "report.json"), "w") as fh:
        json.dump(report, fh, indent=1)
    return roles, report


def compare_sheet(out_dir=OUT, data_path=DATA):
    """the new garments next to the kit's current robe_skirt, cape and bell sleeve, on the proxy"""
    import contact_sheet as cs
    bpy.ops.wm.read_factory_settings(use_empty=True)
    data = json.load(open(data_path))["roles"]

    def garment(name):
        e = data[name]
        V = np.array(e["v"]).reshape(-1, 3) * np.array(e["box"]["size"]) + np.array(e["box"]["centre"]) + np.array(R6[e["part"]][0])
        me = bpy.data.meshes.new(name)
        me.from_pydata(V.tolist(), [], np.array(e["t"]).reshape(-1, 3).tolist())
        me.update()
        for p in me.polygons:
            p.use_smooth = True
        return me
    # the kit's boxes exactly as R6Rig sets them for a regular build (pad 0.08): a long robe's
    # skirt (robeSkirt: w 2.12+2pad+grow, len 1.98 from 0.9 below the torso's centre), the bell
    # sleeve, and a robe's cloak (cape_skinned 2.16+2pad x 3.5, tilted 4 degrees, at the back)
    pad, grow = 0.08, 0.04
    w, d, ln = 2.12 + 2 * pad + grow, 1.14 + 2 * pad + grow, 1.98
    bz = 0.5 + pad
    robe_kit = [
        (kit_role_mesh("robe_skirt", (w, ln, d), (0, 3 - 0.9 - ln / 2, 0)), COLOURS["robe_long"]),
        (kit_role_mesh("robe_sleeve", (1.4, 1.0, 1.4), (1.5, 3 - 0.46, 0)), COLOURS["sleeve_loose"]),
        (kit_role_mesh("robe_sleeve", (1.4, 1.0, 1.4), (-1.5, 3 - 0.46, 0)), COLOURS["sleeve_loose"]),
    ]
    cape_kit = [(kit_role_mesh("cape_skinned", (2.16 + 2 * pad, 3.5, 0.1), (0, 3 - 0.72, bz + 0.12), -4), COLOURS["cape"])]
    rows = [
        ("kit now: robe_skirt + robe_sleeve (R6Rig's boxes)", robe_kit),
        ("new: robe_long + sleeve_loose", [(garment("robe_long"), COLOURS["robe_long"]),
                                          (garment("sleeve_loose_r"), COLOURS["sleeve_loose"]),
                                          (garment("sleeve_loose_l"), COLOURS["sleeve_loose"])]),
        ("kit now: cape_skinned (a robe's cloak)", cape_kit),
        ("new: cape (gathered into a shoulder band)", [(garment("cape"), COLOURS["cape"])]),
        ("new: coat_skirt + sleeve_loose", [(garment("coat_skirt"), COLOURS["coat_skirt"]),
                                           (garment("sleeve_loose_r"), COLOURS["sleeve_loose"]),
                                           (garment("sleeve_loose_l"), COLOURS["sleeve_loose"])]),
        ("new: cloak_hooded", [(garment("cloak_hooded"), COLOURS["cloak_hooded"])]),
    ]
    imgs, labels = [], []
    for label, meshes in rows:
        if any(m is None for m, _ in meshes):
            continue
        p = render_scene(os.path.join(out_dir, "_cmp.png"), meshes, size=(420, 600), samples=32)
        imgs.append(cs.load(p))
        labels.append(label)
    os.remove(os.path.join(out_dir, "_cmp.png"))
    img = cs.sheet(imgs, labels, cols=2, cell_w=640,
                   title="R6 garments, front | back: the kit now (left) vs GarmentCode patterns sewn and draped (right). "
                         "The proxy is boxes; the kit's round robe bell sits closer to the kit's own rounded legs")
    path = os.path.join(out_dir, "compare.jpg")
    cs.save(img, path, 900 * 1024)
    return path


def main(argv=None):
    import argparse
    ap = argparse.ArgumentParser(description="sew and drape GarmentCode patterns on an R6 proxy")
    ap.add_argument("names", nargs="*", help=", ".join(GARMENT))
    ap.add_argument("--frames", type=int)
    ap.add_argument("--h", type=float, default=0.1, help="cloth triangle size before decimating (studs)")
    ap.add_argument("--no-render", action="store_true")
    ap.add_argument("--out", default=OUT)
    ap.add_argument("--data", default=DATA)
    ap.add_argument("--verbose", action="store_true")
    ap.add_argument("--compare", action="store_true", help="only render the comparison sheet from the data already written")
    a = ap.parse_args(argv)
    sys.path.insert(0, HERE)
    if a.compare:
        print("comparison:", compare_sheet(a.out, a.data))
        return
    names = a.names or FIVE
    bad = [n for n in names if n not in GARMENT]
    if bad:
        sys.exit(f"unknown garment {bad}: {', '.join(GARMENT)}")
    make(names, a.frames, a.h, not a.no_render, a.out, a.data, a.verbose)
    have = set(json.load(open(a.data))["roles"])
    if not a.no_render and {"robe_long", "cloak_hooded", "coat_skirt", "cape", "sleeve_loose_r", "sleeve_loose_l"} <= have:
        print("comparison:", compare_sheet(a.out, a.data))
    print("wrote", a.data)


if __name__ == "__main__":
    main()
