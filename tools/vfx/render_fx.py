#!/usr/bin/env python3
"""
DRAW THE COMBAT EFFECTS' DUMP (tools/vfx/fx_sheet.luau) AS A PICTURE.

    lune run tools/vfx/fx_sheet.luau && python3 tools/vfx/render_fx.py
    -> tools/vfx/shots/fx_sheet.png (one panel a moment, 3 x 2)
    python3 tools/vfx/render_fx.py flash_moves_a  -> flash_moves_a_sheet.png (tools/vfx/flash_sheet.luau)

A small offline renderer, not Roblox's: parts are flat-shaded hulls (Neon ones glow), beams
are their Bezier curves drawn camera-facing with their width, colour and transparency, and each
particle burst is re-simulated from its emitter's own numbers (speed, spread, drag, gravity,
lifetime, size/colour/transparency curves, orientation, flipbook) to the dumped instant and
drawn with the generated textures (tools/vfx/out): additive where LightEmission is high, over
the picture where it isn't, then a bloom pass. Good for judging layering, timing and colour.
"""

import json, math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
SHOTS = os.path.join(HERE, "shots")
W, H = 640, 400
FOV = math.radians(55)
BUILTIN = {
    "sparkles_main": "flare", "fire_main": "fire", "smoke_main": "smoke", "fire_sparks_main": "spark",
    "explosion01_implosion_main": "glow", "explosion01_shockwave_main": "ring", "explosion01_core_main": "explosion",
    "forcefield_vortex_main": "vortex",
}
FLIP = {"smoke", "fire", "explosion"}
_tex = {}


def texture(name):
    if name not in _tex:
        path = os.path.join(OUT, name + ".png")
        if not os.path.exists(path):
            path = os.path.join(OUT, "glow.png")
        _tex[name] = Image.open(path).convert("RGBA")
    return _tex[name]


def tex_name(tex, texmap):
    if tex in texmap:
        return texmap[tex]
    for k, v in BUILTIN.items():
        if k in (tex or ""):
            return v
    return "glow"


def seq_at(seq, t):
    if not seq:
        return 0
    if t <= seq[0][0]:
        return seq[0][1]
    for a, b in zip(seq, seq[1:]):
        if a[0] <= t <= b[0]:
            k = (t - a[0]) / max(1e-6, b[0] - a[0])
            return a[1] + (b[1] - a[1]) * k
    return seq[-1][1]


def cseq_at(seq, t):
    if not seq:
        return (1, 1, 1)
    if t <= seq[0][0]:
        return tuple(seq[0][1:4])
    for a, b in zip(seq, seq[1:]):
        if a[0] <= t <= b[0]:
            k = (t - a[0]) / max(1e-6, b[0] - a[0])
            return tuple(a[i] + (b[i] - a[i]) * k for i in (1, 2, 3))
    return tuple(seq[-1][1:4])


class Cam:
    def __init__(self, eye, at):
        self.eye = np.array(eye, float)
        f = np.array(at, float) - self.eye
        self.f = f / np.linalg.norm(f)
        r = np.cross(self.f, [0, 1, 0])
        self.r = r / np.linalg.norm(r)
        self.u = np.cross(self.r, self.f)
        self.focal = (H / 2) / math.tan(FOV / 2)

    def project(self, p):
        d = np.array(p, float) - self.eye
        z = d @ self.f
        if z < 0.3:
            return None
        return (W / 2 + (d @ self.r) / z * self.focal, H / 2 - (d @ self.u) / z * self.focal, z)


def cf_parts(c):
    pos = np.array(c[0:3])
    rot = np.array(c[3:12]).reshape(3, 3)  # rows: R00 R01 R02 / ...
    return pos, rot


class Canvas:
    def __init__(self):
        y = np.linspace(0, 1, H)[:, None]
        base = np.array([0.05, 0.05, 0.08]) * (1 - y[..., None] * 0.4) + np.array([0.02, 0.02, 0.03]) * y[..., None]
        self.rgb = np.repeat(base, W, axis=1)
        self.glow = np.zeros((H, W, 3))

    def over(self, img, x0, y0, alpha_scale=1.0, tint=(1, 1, 1)):
        a = np.asarray(img, float) / 255
        h, w = a.shape[:2]
        x1, y1 = x0 + w, y0 + h
        cx0, cy0, cx1, cy1 = max(0, x0), max(0, y0), min(W, x1), min(H, y1)
        if cx0 >= cx1 or cy0 >= cy1:
            return
        sub = a[cy0 - y0:cy1 - y0, cx0 - x0:cx1 - x0]
        col = sub[..., :3] * np.array(tint)
        al = sub[..., 3:4] * alpha_scale
        reg = self.rgb[cy0:cy1, cx0:cx1]
        self.rgb[cy0:cy1, cx0:cx1] = reg * (1 - al) + col * al

    def add(self, img, x0, y0, scale=1.0, tint=(1, 1, 1), glow=0.6):
        a = np.asarray(img, float) / 255
        h, w = a.shape[:2]
        x1, y1 = x0 + w, y0 + h
        cx0, cy0, cx1, cy1 = max(0, x0), max(0, y0), min(W, x1), min(H, y1)
        if cx0 >= cx1 or cy0 >= cy1:
            return
        sub = a[cy0 - y0:cy1 - y0, cx0 - x0:cx1 - x0]
        light = sub[..., :3] * np.array(tint) * sub[..., 3:4] * scale
        self.rgb[cy0:cy1, cx0:cx1] += light
        self.glow[cy0:cy1, cx0:cx1] += light * glow

    def image(self):
        g = Image.fromarray((np.clip(self.glow / 2, 0, 1) * 255).astype(np.uint8))
        big = np.asarray(g.filter(ImageFilter.GaussianBlur(10)), float) / 255 * 2
        small = np.asarray(g.filter(ImageFilter.GaussianBlur(3)), float) / 255 * 2
        out = self.rgb + big * 0.9 + small * 0.6
        # a soft tone curve so bright stacks roll off instead of clipping
        out = 1 - np.exp(-out * 1.15)
        return Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8))


def floor(cv, cam):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for i in range(-30, 31, 3):
        for a, b in (((i, 0, -30), (i, 0, 30)), ((-30, 0, i), (30, 0, i))):
            pts = []
            for k in range(0, 41):
                p = np.array(a) + (np.array(b) - np.array(a)) * k / 40
                q = cam.project(p)
                if q:
                    pts.append((q[0], q[1]))
            if len(pts) > 1:
                d.line(pts, fill=(70, 74, 100, 90), width=1)
    cv.over(img, 0, 0)


def draw_part(cv, cam, pt):
    # (a tween offline can land on a CFrame with no number in it: left out)
    if any(v is None for v in pt["cf"]) or any(v is None for v in pt["size"]):
        return None
    pos, rot = cf_parts(pt["cf"])
    sx, sy, sz = pt["size"]
    shape = pt["shape"]
    pts = []
    if shape == "Ball":
        r = max(sx, sy, sz) / 2
        c = cam.project(pos)
        if not c:
            return None
        rad = r / c[2] * cam.focal
        poly = [(c[0] + math.cos(a) * rad, c[1] + math.sin(a) * rad) for a in np.linspace(0, 2 * math.pi, 24)]
        depth = c[2]
    else:
        if shape == "Cylinder":
            local = [(sx / 2 * s, math.cos(a) * sy / 2, math.sin(a) * sz / 2) for s in (-1, 1) for a in np.linspace(0, 2 * math.pi, 16)]
        else:
            local = [(sx / 2 * a, sy / 2 * b, sz / 2 * c) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
        for l in local:
            w = pos + rot @ np.array(l)
            q = cam.project(w)
            if q:
                pts.append(q)
        if len(pts) < 3:
            return None
        depth = float(np.mean([p[2] for p in pts]))
        poly = hull([(p[0], p[1]) for p in pts])
    return (depth, "part", (poly, pt))


def hull(points):
    pts = sorted(set(points))
    if len(pts) <= 2:
        return pts
    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lower, upper = [], []
    for p in pts:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    for p in reversed(pts):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    return lower[:-1] + upper[:-1]


def paint_part(cv, item):
    poly, pt = item
    col = pt["color"]
    alpha = 1 - pt["t"]
    if alpha <= 0.01:
        return
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(img).polygon(poly, fill=(int(col[0] * 255), int(col[1] * 255), int(col[2] * 255), 255))
    if pt["mat"] == "Neon":
        cv.add(img, 0, 0, scale=alpha * 1.1, glow=0.8)
    elif pt["mat"] in ("ForceField", "Glass", "Ice"):
        cv.add(img, 0, 0, scale=alpha * 0.45, glow=0.3)
    else:
        shade = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(shade).polygon(poly, fill=(int(col[0] * 150), int(col[1] * 150), int(col[2] * 150), 255))
        cv.over(shade, 0, 0, alpha_scale=alpha)


def _holes(*vals):
    """True when a dumped value carries a NaN (written as null): the frame is not drawn."""
    for v in vals:
        if v is None:
            return True
        if isinstance(v, (list, tuple)) and any(x is None for x in v):
            return True
    return False


def beam_items(cam, b):
    if _holes(b.get("p0"), b.get("p1"), b.get("x0"), b.get("x1"), b.get("c0"), b.get("c1"), b.get("w0"), b.get("w1")):
        return []
    p0, p1 = np.array(b["p0"]), np.array(b["p1"])
    c0 = p0 + np.array(b["x0"]) * b["c0"]
    c1 = p1 - np.array(b["x1"]) * b["c1"]
    out = []
    n = 24
    prev = None
    for i in range(n + 1):
        t = i / n
        p = (1 - t) ** 3 * p0 + 3 * (1 - t) ** 2 * t * c0 + 3 * (1 - t) * t ** 2 * c1 + t ** 3 * p1
        q = cam.project(p)
        if q and prev:
            w = b["w0"] + (b["w1"] - b["w0"]) * t
            tr = seq_at(b["transp"], t)
            col = cseq_at(b["color"], t)
            out.append(((prev[2] + q[2]) / 2, "beam", (prev, q, w, tr, col, b)))
        prev = q
    return out


def paint_beam(cv, cam, item):
    a, b, w, tr, col, bm = item
    alpha = 1 - tr
    if alpha <= 0.01 or w <= 0.001:
        return
    px = float(max(1.0, w / ((a[2] + b[2]) / 2) * cam.focal))
    # (drawn on a patch the size of the segment, blurred a little, added in)
    pad = int(px + 6)
    x0, y0 = int(min(a[0], b[0])) - pad, int(min(a[1], b[1])) - pad
    x1, y1 = int(max(a[0], b[0])) + pad, int(max(a[1], b[1])) + pad
    if x1 < 0 or y1 < 0 or x0 > W or y0 > H or (x1 - x0) * (y1 - y0) > W * H:
        return
    img = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = (int(col[0] * 255), int(col[1] * 255), int(col[2] * 255), 255)
    d.line([(a[0] - x0, a[1] - y0), (b[0] - x0, b[1] - y0)], fill=c, width=int(px))
    r = px / 2
    for q in (a, b):
        d.ellipse((q[0] - x0 - r, q[1] - y0 - r, q[0] - x0 + r, q[1] - y0 + r), fill=c)
    img = img.filter(ImageFilter.GaussianBlur(float(max(0.6, px * 0.18))))
    cv.add(img, x0, y0, scale=alpha * min(1.4, 0.5 + bm["bright"] * 0.12), glow=0.8)


DIRS = {"Top": (0, 1, 0), "Bottom": (0, -1, 0), "Front": (0, 0, -1), "Back": (0, 0, 1), "Right": (1, 0, 0), "Left": (-1, 0, 0)}


def particles(cam, b, t, texmap, rng):
    if _holes(b.get("cf")):
        return []
    pos, rot = cf_parts(b["cf"])
    age0 = t - b["emitted"]
    if age0 < 0:
        return []
    out = []
    name = tex_name(b["tex"], texmap)
    base_dir = rot @ np.array(DIRS.get(b["dir"], (0, 1, 0)), float)
    for _ in range(int(b["n"])):
        life = rng.uniform(*b["life"])
        if age0 > life:
            continue
        k = age0 / max(1e-3, life)
        speed = rng.uniform(*b["speed"])
        spread = math.radians(max(b["spread"]))
        # a direction inside the spread cone round the emission direction
        if spread > 0:
            ca = math.cos(min(math.pi, spread))
            z = rng.uniform(ca, 1)
            phi = rng.uniform(0, 2 * math.pi)
            rr = math.sqrt(max(0, 1 - z * z))
            local = np.array([rr * math.cos(phi), rr * math.sin(phi), z])
            ax = base_dir / np.linalg.norm(base_dir)
            tmp = np.array([1, 0, 0]) if abs(ax[0]) < 0.9 else np.array([0, 1, 0])
            u = np.cross(ax, tmp)
            u /= np.linalg.norm(u)
            v = np.cross(ax, u)
            d = local[0] * u + local[1] * v + local[2] * ax
        else:
            d = base_dir
        start = pos.copy()
        if b["shape"] in ("Sphere", "Box") and max(b["box"]) > 0.5:
            rad = max(b["box"]) / 2
            rv = np.array([rng.gauss(0, 1) for _ in range(3)])
            rv /= np.linalg.norm(rv)
            start = pos + rv * rad
            if b["inout"] == "Inward":
                d = -rv
            elif b["shape"] == "Sphere":
                d = rv
        drag = b["drag"]
        move = (1 - math.exp(-drag * age0)) / drag if drag > 0 else age0
        p = start + d * speed * move + 0.5 * np.array(b["accel"]) * age0 * age0
        q = cam.project(p)
        if not q:
            continue
        vel = d * speed * math.exp(-drag * age0) + np.array(b["accel"]) * age0
        out.append((q[2], "particle", (p, q, vel, k, name, b, rng.uniform(0, 360))))
    return out


def paint_particle(cv, cam, item):
    p, q, vel, k, name, b, rotdeg = item
    size = seq_at(b["size"], k)
    tr = seq_at(b["transp"], k)
    col = cseq_at(b["color"], k)
    alpha = 1 - tr
    if alpha <= 0.01 or size <= 0.01:
        return
    tex = texture(name)
    if name in FLIP and b.get("flip") == "Grid4x4":
        frame = min(15, int(k * 16))
        fw = tex.size[0] // 4
        tex = tex.crop(((frame % 4) * fw, (frame // 4) * fw, (frame % 4 + 1) * fw, (frame // 4 + 1) * fw))
    px = size / q[2] * cam.focal
    if px < 1:
        return
    orient = b["orient"]
    squash = seq_at(b["squash"], k) if b.get("squash") else 0
    wpx, hpx = px, px
    if orient == "VelocityParallel" or squash != 0:
        hpx = px * (1 + max(0, squash))
        wpx = px / (1 + max(0, squash) * 0.6)
    if orient == "VelocityPerpendicular":
        # lying flat across its velocity (a ring on the floor): squashed by the view's angle
        n = vel / (np.linalg.norm(vel) + 1e-6)
        view = (cam.eye - p)
        view /= np.linalg.norm(view)
        hpx = px * max(0.12, abs(float(n @ view)))
        rotdeg = 0
    img = tex.resize((max(2, int(wpx)), max(2, int(hpx))), Image.BILINEAR)
    if orient == "VelocityParallel":
        sv = cam.project(p + vel * 0.05)
        if sv:
            rotdeg = math.degrees(math.atan2(sv[0] - q[0], -(sv[1] - q[1])))
            img = img.rotate(-rotdeg, expand=True, resample=Image.BILINEAR)
    elif orient != "VelocityPerpendicular":
        img = img.rotate(rotdeg, expand=True, resample=Image.BILINEAR)
    x0, y0 = int(q[0] - img.size[0] / 2), int(q[1] - img.size[1] / 2)
    if b["light"] >= 0.5:
        cv.add(img, x0, y0, scale=alpha * min(1.6, 0.55 + b["bright"] * 0.12), tint=col, glow=0.7)
    else:
        cv.over(img, x0, y0, alpha_scale=alpha, tint=col)


CAMS = [
    ((7, 6, 12), (0, 2.5, 0)),
    ((6, 7, 10), (0, 3, -2.5)),
    ((6, 5, 10), (0, 3, 0)),
    ((0, 16, 20), (0, 0, -1)),
    ((0, 10, 20), (1, 3, -1)),
    ((6, 7, 11), (0, 1.5, 0)),
]


def render(scene, i, bursts, texmap):
    # (a scene may bring its own camera: tools/vfx/player_fx_sheet.luau)
    eye, at = scene["cam"] if scene.get("cam") else CAMS[i % len(CAMS)]
    cam = Cam(eye, at)
    cv = Canvas()
    floor(cv, cam)
    items = []
    for pt in scene["parts"]:
        it = draw_part(cv, cam, pt)
        if it:
            items.append(it)
    for b in scene["beams"]:
        if all(v >= 0.99 for _, v in b["transp"]) or (b["w0"] <= 0.001 and b["w1"] <= 0.001):
            continue
        items += beam_items(cam, b)
    rng = random.Random(7 + i)
    for b in bursts:
        if b["scene"] == i + 1:
            items += particles(cam, b, scene["t"], texmap, rng)
    items.sort(key=lambda x: -x[0])
    for depth, kind, data in items:
        if kind == "part":
            paint_part(cv, data)
        elif kind == "beam":
            paint_beam(cv, cam, data)
        else:
            paint_particle(cv, cam, data)
    img = cv.image()
    d = ImageDraw.Draw(img)
    d.rectangle((0, H - 26, W, H), fill=(10, 10, 14))
    d.text((10, H - 20), f"{scene['tag']}  (t = {scene['t']:.2f} s)" + ("  - not drawn" if scene.get("missing") else ""), fill=(230, 230, 240))
    return img


def main():
    import sys
    global W, H
    # (`player`: the effects on a Hunter's body, tools/vfx/player_fx_sheet.luau; any other name:
    # that dump, e.g. `flash_moves_a` from tools/vfx/flash_sheet.luau, laid out as it says)
    args = [a for a in sys.argv[1:] if not a.startswith("-")]
    which = "player_fx" if "player" in args else (args[0] if args else "fx")
    data = json.load(open(os.path.join(SHOTS, which + "_dump.json")))
    layout = data.get("layout") or {}
    W, H = int(layout.get("w", W)), int(layout.get("h", H))
    texmap = data.get("texmap", {})
    panels = [render(s, i, data["bursts"], texmap) for i, s in enumerate(data["scenes"])]
    cols = int(layout.get("cols", 3))
    rows = (len(panels) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * W + (cols + 1) * 8, rows * H + (rows + 1) * 8), (20, 20, 26))
    for i, p in enumerate(panels):
        sheet.paste(p, (8 + (i % cols) * (W + 8), 8 + (i // cols) * (H + 8)))
    path = os.path.join(SHOTS, which + "_sheet.png")
    sheet.save(path)
    print(path)


if __name__ == "__main__":
    main()
