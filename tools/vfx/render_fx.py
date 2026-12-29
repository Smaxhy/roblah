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

(v-boost) A dump from tools/vfx/flash_sheet.luau also carries:
  - the textured sprites and planes (client/FxSprites.live): drawn with the textures as the game
    builds them at run time (decoded from Hunter/FxTexturePack, tools/vfx/pack_textures.py, so
    with the pack's quantising), sprites camera-facing, planes as perspective quads seen only
    from their front, alpha-blended, their Brightness over 1 drawn as light that blooms
  - the PC tier's post-processing (client/PostFx.state), approximated: the bloom pass scaled by
    the bloom's intensity, the exposure as a gain before the tone curve, the ColorCorrection
    punch (contrast, saturation, brightness, tint) after it, the sun's rays as a radial streak
    from above the frame (Roblox draws them only toward the sun), the depth of field as a blur
    of what lies wholly beyond its focus (a piece reaching into the focus stays sharp; the near
    blur isn't drawn), the fringe as the red and cyan
    edge bands the game draws. Not drawn: the screen flash overlay, the camera's punch and shake.
"""

import json, math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
SHOTS = os.path.join(HERE, "shots")
W, H = 640, 400
# --true: light mixed as Roblox does it (a layer's colour times its Brightness; LightEmission 1 only adds,
# less than that covers what is behind it too), so what washes out in the game washes out here.
# --floor=bright: the pale floor and walls many halls and streets have, the hardest place to see an effect
TRUE = "--true" in __import__("sys").argv
BRIGHT = "--floor=bright" in __import__("sys").argv
FOV = math.radians(55)
BUILTIN = {
    "sparkles_main": "flare", "fire_main": "fire", "smoke_main": "smoke", "fire_sparks_main": "spark",
    "explosion01_implosion_main": "glow", "explosion01_shockwave_main": "ring", "explosion01_core_main": "explosion",
    "forcefield_vortex_main": "vortex",
}
FLIP = {"smoke", "fire", "explosion"}
_tex = {}
_pack = None


def pack_texture(name):
    """a texture as the game builds it at run time (Hunter/FxTexturePack), else the PNG"""
    global _pack
    if _pack is None:
        try:
            import sys
            sys.path.insert(0, HERE)
            import pack_textures as PT
            tex, data = PT.read_pack()
            _pack = (tex, data, PT.decode)
        except Exception as err:  # (an older checkout: the PNGs)
            print("pack not read:", err)
            _pack = ({}, {}, None)
    key = "pack:" + name
    if key not in _tex:
        tex, data, dec = _pack
        _tex[key] = dec(tex[name], data[name]) if dec and name in tex and name in data else texture(name)
    return _tex[key]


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
        self.post = None

    def lit(self, img, x0, y0, alpha, tint, bright):
        """an ImageLabel over the picture: alpha-blended, its colour times its Brightness (over 1
        is light the bloom catches)"""
        a = np.asarray(img, float) / 255
        h, w = a.shape[:2]
        x1, y1 = x0 + w, y0 + h
        cx0, cy0, cx1, cy1 = max(0, x0), max(0, y0), min(W, x1), min(H, y1)
        if cx0 >= cx1 or cy0 >= cy1:
            return
        sub = a[cy0 - y0:cy1 - y0, cx0 - x0:cx1 - x0]
        col = sub[..., :3] * np.array(tint) * bright
        al = np.clip(sub[..., 3:4] * alpha, 0, 1)
        reg = self.rgb[cy0:cy1, cx0:cx1]
        self.rgb[cy0:cy1, cx0:cx1] = reg * (1 - al) + col * al
        if bright > 1:
            self.glow[cy0:cy1, cx0:cx1] += col * al * min(1.0, (bright - 1) * 0.6)

    def blur(self, r):
        """a gaussian blur of the picture so far (float, separable)"""
        if r < 0.5:
            return
        k = np.arange(-int(r * 3), int(r * 3) + 1)
        g = np.exp(-(k / r) ** 2 / 2)
        g /= g.sum()
        for attr in ("rgb", "glow"):
            arr = getattr(self, attr)
            pad = len(k) // 2
            a = np.pad(arr, ((pad, pad), (0, 0), (0, 0)), mode="edge")
            a = sum(g[i] * a[i:i + arr.shape[0]] for i in range(len(k)))
            a = np.pad(a, ((0, 0), (pad, pad), (0, 0)), mode="edge")
            a = sum(g[i] * a[:, i:i + arr.shape[1]] for i in range(len(k)))
            setattr(self, attr, a)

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

    def add(self, img, x0, y0, scale=1.0, tint=(1, 1, 1), glow=0.6, emit=1.0, bright=None):
        a = np.asarray(img, float) / 255
        h, w = a.shape[:2]
        x1, y1 = x0 + w, y0 + h
        cx0, cy0, cx1, cy1 = max(0, x0), max(0, y0), min(W, x1), min(H, y1)
        if cx0 >= cx1 or cy0 >= cy1:
            return
        sub = a[cy0 - y0:cy1 - y0, cx0 - x0:cx1 - x0]
        if TRUE and bright is not None:
            al = np.clip(sub[..., 3:4] * bright[1], 0, 1)
            light = np.clip(sub[..., :3] * np.array(tint) * bright[0], 0, 8) * al
            self.rgb[cy0:cy1, cx0:cx1] *= 1 - al * (1 - emit)
            self.rgb[cy0:cy1, cx0:cx1] += light
            self.glow[cy0:cy1, cx0:cx1] += np.clip(light - 0.8, 0, 2) * glow * 0.35
            return
        light = sub[..., :3] * np.array(tint) * sub[..., 3:4] * scale
        self.rgb[cy0:cy1, cx0:cx1] += light
        self.glow[cy0:cy1, cx0:cx1] += light * glow

    def image(self):
        post = self.post if (self.post and self.post.get("enabled")) else None
        gain = 1.0
        if post and post.get("bloom") and post["bloom"].get("intensity") is not None:
            # (the bloom leaning in: the place's own pass, scaled by how far its intensity rose)
            gain = float(np.clip(1 + (post["bloom"]["intensity"] - 0.4) * 0.6, 1, 2.2))
        g = Image.fromarray((np.clip(self.glow / 2, 0, 1) * 255).astype(np.uint8))
        big = np.asarray(g.filter(ImageFilter.GaussianBlur(10)), float) / 255 * 2
        small = np.asarray(g.filter(ImageFilter.GaussianBlur(3)), float) / 255 * 2
        out = self.rgb + (big * 0.9 + small * 0.6) * gain
        if post:
            out = out * (2 ** float(post.get("exposure") or 0))
            rays = float(post.get("rays") or 0)
            if rays > 0.01:
                out = out + sun_rays(np.clip(out - 0.9, 0, None), rays)
        # a soft tone curve so bright stacks roll off instead of clipping
        out = 1 - np.exp(-out * 1.15)
        if post and post.get("punchOn"):
            # (ColorCorrection: brightness added, contrast round the middle, saturation, tint)
            con, sat = float(post.get("contrast") or 0), float(post.get("saturation") or 0)
            bri = 0.04 * float(post.get("punch") or 0)
            tint = np.array(post.get("tint") or [1, 1, 1])
            out = out + bri
            out = (out - 0.5) * (1 + con) + 0.5
            luma = out @ np.array([0.299, 0.587, 0.114])
            out = luma[..., None] + (out - luma[..., None]) * (1 + sat)
            out = out * tint
        # (client/PostFx.dim: the darks go down and the whites stay)
        dim = float((self.post or {}).get("dim") or 0)
        if dim > 0.01:
            out = (out - 0.5) * (1 + 0.3 * dim) + 0.5 - 0.1 * dim
            luma = out @ np.array([0.299, 0.587, 0.114])
            out = luma[..., None] + (out - luma[..., None]) * (1 + 0.12 * dim)
            hue = (self.post or {}).get("dimHue")
            if hue:
                hue = np.array([float(x) for x in (hue if isinstance(hue, list) else [hue[k] for k in 'RGB'])])
                out = out * (1 + (hue / max(hue.max(), 0.01) - 1) * float((self.post or {}).get("dimTint") or 0))
        out = np.clip(out, 0, 1)
        if post and float(post.get("fringe") or 0) > 0:
            out = fringe(out, float(post["fringe"]))
        return Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8))


def sun_rays(bright, k):
    """light streaming from a sun above the frame (a radial zoom blur of what's bright)"""
    sx, sy = W * 0.5, -H * 0.15
    acc = np.zeros_like(bright)
    src = Image.fromarray((np.clip(bright, 0, 1) * 255).astype(np.uint8))
    # (many small steps, so the streaks run smooth instead of stacking copies of the bright parts)
    steps = 40
    ws = [math.exp(-i / 9) for i in range(1, steps + 1)]
    norm = 3.6 / sum(ws)
    for i in range(1, steps + 1):
        sc = 1 + i * 0.008
        # (a zoom about the sun: output (x, y) samples input sun + (x - sun) / sc)
        im = src.transform((W, H), Image.AFFINE, (1 / sc, 0, sx - sx / sc, 0, 1 / sc, sy - sy / sc), resample=Image.BILINEAR)
        acc += np.asarray(im, float) / 255 * (ws[i - 1] * norm)
    return acc * k * 0.9


def fringe(out, f):
    """the impact frame's red and cyan edge bands (client/PostFx's FxFringe)"""
    a = min(0.55, f * 0.55)
    bw = int(W * 0.14)
    ramp = np.linspace(1, 0, bw)[None, :, None] * a
    red, cyan = np.array([1.0, 0.16, 0.24]), np.array([0.16, 0.86, 1.0])
    out = out.copy()
    off = int(-0.01 * f * W)
    l0 = max(0, off)
    out[:, l0:l0 + bw] = out[:, l0:l0 + bw] * (1 - ramp[:, :out[:, l0:l0 + bw].shape[1]]) + red * ramp[:, :out[:, l0:l0 + bw].shape[1]]
    out[:, W - bw:] = out[:, W - bw:] * (1 - ramp[:, ::-1]) + cyan * ramp[:, ::-1]
    return out


def pale(cv, cam):
    """a pale hall: cream paving with joints, walls a little darker"""
    ys, xs = np.mgrid[0:H, 0:W]
    dirs = cam.f[None, None, :] + ((xs - W / 2) / cam.focal)[..., None] * cam.r + ((H / 2 - ys) / cam.focal)[..., None] * cam.u
    dy = dirs[..., 1]
    t = np.where(dy < -1e-4, -cam.eye[1] / np.minimum(dy, -1e-4), 1e9)
    px, pz = cam.eye[0] + dirs[..., 0] * t, cam.eye[2] + dirs[..., 2] * t
    on = (dy < -1e-4) & (t < 90)
    joint = np.clip((np.maximum(np.abs((px / 5) % 1 - 0.5), np.abs((pz / 5) % 1 - 0.5)) - 0.485) * 90, 0, 1) * np.clip(1 - t / 90, 0, 1)
    col = (1.15 * (1 - 0.35 * joint))[..., None] * np.array([1.0, 0.92, 0.72])
    cv.rgb = np.where(on[..., None], col, np.array([0.86, 0.78, 0.6]))


def floor(cv, cam):
    if BRIGHT:
        return pale(cv, cam)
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


# a solid's corners (half sizes) and its faces: a block, a wedge (its tall side at the back, +Z), a
# corner wedge (its point over the +X, -Z corner)
_BOX = [(a, b, c) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
SOLID = {
    "Block": (_BOX, [(0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)]),
    "Wedge": ([(-1, -1, -1), (1, -1, -1), (-1, -1, 1), (1, -1, 1), (-1, 1, 1), (1, 1, 1)], [(0, 1, 3, 2), (2, 3, 5, 4), (0, 1, 5, 4), (0, 2, 4), (1, 3, 5)]),
    "CornerWedge": ([(-1, -1, -1), (1, -1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, -1)], [(0, 1, 3, 2), (0, 1, 4), (1, 3, 4), (3, 2, 4), (2, 0, 4)]),
}
LIGHT = np.array([0.35, 0.8, 0.45]) / np.linalg.norm([0.35, 0.8, 0.45])


GEMS = {}
AMBIENT = 1.0
WORLD = False
LIGHTS = []  # (the lit lights of the scene being drawn: they shade its solid pieces)


def lit_by(p, nrm):
    """what the scene's own lights add on a face, as a colour"""
    out = np.zeros(3)
    for l in LIGHTS:
        d = np.array(l["at"]) - p
        r = float(np.linalg.norm(d))
        if r >= l["r"] or r < 1e-6:
            continue
        n = max(0.12, float(nrm @ (d / r)))
        out += np.array(l["color"]) * l["k"] * 0.34 * n * (1 - r / l["r"]) ** 2
    return out


def city(cv, cam, scene):
    """a street at dusk to judge an effect against: paving with joints, lit by the scene's own lights,
    blocks of buildings and a sky (a stand-in, not the game's own city)"""
    ys, xs = np.mgrid[0:H, 0:W]
    dirs = cam.f[None, None, :] + ((xs - W / 2) / cam.focal)[..., None] * cam.r + ((H / 2 - ys) / cam.focal)[..., None] * cam.u
    dy = dirs[..., 1]
    up = np.clip(dy / np.linalg.norm(dirs, axis=2) * 2.2, 0, 1)[..., None]
    sky = np.array([0.52, 0.47, 0.52]) * (1 - up) + np.array([0.2, 0.26, 0.42]) * up
    cv.rgb = sky.copy()
    # the skyline
    rng = random.Random(4)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for i in range(46):
        a = i / 46 * 2 * math.pi
        far = rng.uniform(95, 150)
        w, h = rng.uniform(7, 13), rng.uniform(16, 52)
        c = np.array([math.cos(a) * far, 0, math.sin(a) * far])
        side = np.array([-math.sin(a), 0, math.cos(a)]) * w
        q = [cam.project(p) for p in (c - side, c - side + [0, h, 0], c + side + [0, h, 0], c + side)]
        if any(x is None for x in q):
            continue
        k = rng.uniform(0.8, 1.1)
        d.polygon([(x[0], x[1]) for x in q], fill=(int(76 * k), int(74 * k), int(90 * k), 255))
        for _ in range(int(h / 4)):
            u, v = rng.uniform(-0.8, 0.8), rng.uniform(0.15, 0.92)
            p = cam.project(c + side * u + [0, h * v, 0])
            if p:
                d.rectangle((p[0] - 1, p[1] - 1, p[0] + 1, p[1] + 1), fill=(236, 200, 140, 200))
    cv.over(img, 0, 0)
    # the street
    t = np.where(dy < -1e-4, -cam.eye[1] / np.minimum(dy, -1e-4), 1e9)
    px, pz = cam.eye[0] + dirs[..., 0] * t, cam.eye[2] + dirs[..., 2] * t
    on = (dy < -1e-4) & (t < 400)
    near = np.clip(1 - t / 90, 0, 1)
    fx_, fz = np.abs((px / 5) % 1 - 0.5), np.abs((pz / 5) % 1 - 0.5)
    joint = np.clip((np.maximum(fx_, fz) - 0.485) * 90, 0, 1) * near
    tile = (np.sin(np.floor(px / 5) * 12.9 + np.floor(pz / 5) * 78.2) * 43758.5) % 1
    base = (0.27 + 0.045 * tile) * (1 - 0.4 * joint)
    col = base[..., None] * np.array([1.0, 0.97, 1.0])
    for l in LIGHTS:
        lx, ly, lz = l["at"]
        r2 = (px - lx) ** 2 + (pz - lz) ** 2 + ly ** 2
        r = np.sqrt(r2)
        k = l["k"] * 0.34 * np.clip(1 - r / l["r"], 0, 1) ** 2 * np.clip(ly / np.maximum(r, 1e-3), 0.12, 1)
        col = col + k[..., None] * np.array(l["color"]) * 0.5
    fog = np.clip((t - 60) / 160, 0, 1)[..., None]
    col = col * (1 - fog) + np.array([0.5, 0.46, 0.51]) * fog
    cv.rgb = np.where(on[..., None], col, cv.rgb)


def black_frame(scene):
    """the one black frame (client/FxPieces.impactFrame): the bodies flat white, lines running in"""
    eye, at = scene["cam"]
    cam = Cam(eye, at)
    img = Image.new("RGB", (W, H), (0, 0, 0))
    q = cam.project(scene["frame"]["at"])
    x, y = (q[0], q[1]) if q else (W / 2, H / 2)
    for name, size in (("focus", int(max(W, H) * 2.1)), ("needles", int(H * 0.62))):
        t = pack_texture(name).resize((size, size), Image.BILINEAR)
        if name == "needles":
            for pt in scene["frame"]["parts"]:
                it = draw_part(None, cam, pt)
                if it and len(it[2][0]) > 2:
                    ImageDraw.Draw(img).polygon(it[2][0], fill=(255, 255, 255))
        img.paste(t, (int(x - size / 2), int(y - size / 2)), t)
    return img


# one of client/GemMesh's faceted shapes: its faces, each with its own shade, the far ones first
def above(w):
    """what of a face (its corners in the world) is over the street"""
    if not WORLD or all(p[1] >= 0 for p in w):
        return w
    out = []
    for a, b in zip(w, w[1:] + w[:1]):
        if a[1] >= 0:
            out.append(a)
        if (a[1] >= 0) != (b[1] >= 0):
            k = a[1] / (a[1] - b[1])
            out.append(a + (b - a) * k)
    return out


def draw_gem(cam, pt, faces):
    pos, rot = cf_parts(pt["cf"])
    size = np.array(pt["size"])
    out, near, allp = [], 1e9, []
    for f in faces:
        w = [pos + rot @ (np.array(c) * size) for c in f["c"]]
        nrm = np.cross(w[1] - w[0], w[2] - w[0])
        ln = np.linalg.norm(nrm)
        w = above(w)
        if len(w) < 3:
            continue
        q = [cam.project(p) for p in w]
        if ln < 1e-9 or any(p is None for p in q):
            continue
        fc = np.mean(w, axis=0)
        if (nrm / ln) @ (cam.eye - fc) <= 0:
            continue
        d = float(np.mean([p[2] for p in q]))
        near = min(near, min(p[2] for p in q))
        allp += [(p[0], p[1]) for p in q]
        out.append((d, [(p[0], p[1]) for p in q], f["s"] * (0.7 + 0.5 * max(0.0, float((nrm / ln) @ LIGHT))), lit_by(fc, nrm / ln), f.get("k")))
    if not out:
        return None
    out.sort(key=lambda t: -t[0])
    pt["_faces"] = [(p, s, l) for _, p, s, l, _k in out]
    pt["_tints"] = [k for _, _p, _s, _l, k in out] if out[0][4] else None  # (a mesh with a colour of its own on each face)
    return (float(np.mean([t[0] for t in out])), "part", (hull(allp), pt), near)


def draw_part(cv, cam, pt):
    # (a tween offline can land on a CFrame with no number in it: left out)
    if any(v is None for v in pt["cf"]) or any(v is None for v in pt["size"]):
        return None
    pos, rot = cf_parts(pt["cf"])
    sx, sy, sz = pt["size"]
    shape = pt["shape"]
    if shape.startswith("gem:"):
        return draw_gem(cam, pt, GEMS[shape[4:]])
    pts = []
    if shape == "Ball":
        r = max(sx, sy, sz) / 2
        c = cam.project(pos)
        if not c:
            return None
        rad = r / c[2] * cam.focal
        poly = [(c[0] + math.cos(a) * rad, c[1] + math.sin(a) * rad) for a in np.linspace(0, 2 * math.pi, 40)]
        depth = c[2]
        if pt["mat"] not in ("Neon", "ForceField", "Glass", "Ice"):
            # (lit from above and to the side: rounds one in another, the brightest up where the light comes from)
            lx, ly = float(LIGHT @ cam.r), float(LIGHT @ cam.u)
            more = lit_by(pos, np.array([0.0, 1.0, 0.0]))
            pt["_faces"] = [([(c[0] + (lx * (1 - k) * 0.7 + math.cos(a) * k) * rad, c[1] + (-ly * (1 - k) * 0.7 + math.sin(a) * k) * rad) for a in np.linspace(0, 2 * math.pi, 32)], 1.1 - 0.5 * k, more) for k in (1, 0.88, 0.75, 0.6, 0.45, 0.3, 0.16)]
    else:
        if shape == "Cylinder":
            local = [(sx / 2 * s, math.cos(a) * sy / 2, math.sin(a) * sz / 2) for s in (-1, 1) for a in np.linspace(0, 2 * math.pi, 40)]
        elif shape in SOLID:
            local = [(sx / 2 * a, sy / 2 * b, sz / 2 * c) for a, b, c in SOLID[shape][0]]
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
        if shape == "Cylinder" and len(pts) == len(local) and pt["mat"] not in ("Neon", "ForceField", "Glass", "Ice"):
            # (its wall, and the round end turned to us, lit from above as every other solid: a pale sheet on the
            # floor is as bright as the floor it lies on)
            n = len(pts) // 2
            # (a thin sheet is all top: which wall hides behind which, painting far to near can't tell)
            faces = [(poly, 0.62 if sx > 0.4 else 0.62 + 0.5 * abs(float((rot @ np.array([1.0, 0.0, 0.0])) @ LIGHT)), lit_by(pos, np.array([0.0, 1.0, 0.0])))]
            for k, s in ((0, -1), (1, 1)):
                nrm = rot @ np.array([s, 0.0, 0.0])
                end = pos + nrm * sx / 2
                if nrm @ (cam.eye - end) > 0:
                    faces.append(([(q[0], q[1]) for q in pts[k * n : (k + 1) * n]], 0.62 + 0.5 * max(0.0, float(nrm @ LIGHT)), lit_by(end, nrm)))
            pt["_faces"] = faces
        if shape in SOLID and len(pts) == len(SOLID[shape][0]) and pt["mat"] != "Neon":
            # (its faces one by one, each lit from above and to the side, so a body reads as a body)
            world = [pos + rot @ np.array(l) for l in local]
            mid = np.mean(world, axis=0)
            faces = []
            for f in SOLID[shape][1]:
                a, b, c = world[f[0]], world[f[1]], world[f[2]]
                nrm = np.cross(b - a, c - a)
                ln = np.linalg.norm(nrm)
                if ln < 1e-9:
                    continue
                nrm = nrm / ln
                fc = np.mean([world[i] for i in f], axis=0)
                if nrm @ (fc - mid) < 0:
                    nrm = -nrm
                if nrm @ (cam.eye - fc) <= 0:
                    continue
                fw = above([world[i] for i in f])
                fq = [cam.project(p) for p in fw]
                if len(fw) < 3 or any(x is None for x in fq):
                    continue
                faces.append(([(x[0], x[1]) for x in fq], 0.62 + 0.5 * max(0.0, float(nrm @ LIGHT)), lit_by(fc, nrm)))
            pt["_faces"] = faces
            if WORLD and not faces:
                return None
            if WORLD:
                poly = hull([p for f in faces for p in f[0]])
        # (how near its nearest corner comes: a long pillar reaching into the focus is drawn sharp)
        return (depth, "part", (poly, pt), float(min(p[2] for p in pts)))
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
    dr = ImageDraw.Draw(img)
    tints = pt.get("_tints")
    if not tints:
        dr.polygon(poly, fill=(int(col[0] * 255), int(col[1] * 255), int(col[2] * 255), 255))
    for i, (fpoly, lit, more) in enumerate(pt.get("_faces") or []):
        dr.polygon(fpoly, fill=tuple(int(min(1, c * (lit * AMBIENT + m)) * 255) for c, m in zip(tints[i] if tints else col[:3], more)) + (255,))
    if pt["mat"] == "Neon":
        cv.add(img, 0, 0, scale=alpha * 1.1, glow=0.8)
    elif pt["mat"] in ("Glass", "Ice") and pt.get("_faces"):
        cv.over(img, 0, 0, alpha_scale=alpha * 0.85)
    elif pt["mat"] in ("ForceField", "Glass", "Ice"):
        cv.add(img, 0, 0, scale=alpha * 0.45, glow=0.3)
    elif pt.get("_faces"):
        cv.over(img, 0, 0, alpha_scale=alpha)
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
            if "implosion" in (b.get("tex") or ""):
                tr = 1 - (1 - tr) * math.exp(-((t - 0.5) / 0.1) ** 2 / 2)  # (the round glow, stretched along it: its light is all in its middle)
            col = cseq_at(b["color"], t)
            out.append((prev, q, w, tr, col, b))
        prev = q
    # (one picture for the whole beam: a segment at a time adds up at every joint and reads as dots)
    if not out:
        return []
    mid = out[len(out) // 2]
    return [((mid[0][2] + mid[1][2]) / 2, "beam", out)]


def paint_beam(cv, cam, segs, texmap=None):
    segs = [g for g in segs if 1 - g[3] > 0.01 and g[2] > 0.001]
    if not segs:
        return
    # (a short one with a picture on it is a card facing the camera: the picture itself, stretched along it)
    b0 = segs[0][5]
    a, z = segs[0][0], segs[-1][1]
    wpx = segs[0][2] / a[2] * cam.focal
    long = math.hypot(z[0] - a[0], z[1] - a[1])
    if texmap is not None and b0.get("tex") and 1 < wpx and long < wpx * 2.2 and (TRUE or b0.get("light", 1) >= 0.5):
        img = texture(tex_name(b0["tex"], texmap)).resize((max(2, int(long)), max(2, int(wpx))), Image.BILINEAR)
        img = img.rotate(-math.degrees(math.atan2(z[1] - a[1], z[0] - a[0])), expand=True, resample=Image.BILINEAR)
        cv.add(img, int((a[0] + z[0]) / 2 - img.size[0] / 2), int((a[1] + z[1]) / 2 - img.size[1] / 2),
               scale=(1 - segs[0][3]) * min(1.6, 0.55 + b0["bright"] * 0.12), tint=segs[0][4], glow=0.7,
               emit=b0.get("light", 1), bright=(b0["bright"], 1 - segs[0][3]))
        return
    soft = "implosion" in (b0.get("tex") or "")
    narrow = 0.2 if soft else 1.0  # (and across it the same)
    def wide(g):
        return float(max(1.0, g[2] * narrow / ((g[0][2] + g[1][2]) / 2) * cam.focal))
    most = max(wide(g) for g in segs)
    pad = int(min(most, 200) * (1.6 if soft else 1) + 6)
    xs = [q[0] for g in segs for q in g[:2]]
    ys = [q[1] for g in segs for q in g[:2]]
    x0, y0 = max(int(min(xs)) - pad, -40), max(int(min(ys)) - pad, -40)
    x1, y1 = min(int(max(xs)) + pad, W + 40), min(int(max(ys)) + pad, H + 40)
    if x1 <= x0 or y1 <= y0:
        return
    img = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for a, b, w, tr, col, _ in segs:
        px = wide((a, b, w, tr, col, _))
        c = (int(col[0] * 255), int(col[1] * 255), int(col[2] * 255), int(255 * min(1, 1 - tr)))
        d.line([(a[0] - x0, a[1] - y0), (b[0] - x0, b[1] - y0)], fill=c, width=max(1, int(round(px))))
        r = px / 2 - 0.5
        if r > 0.8:
            d.ellipse((b[0] - x0 - r, b[1] - y0 - r, b[0] - x0 + r, b[1] - y0 + r), fill=c)
    b0 = segs[0][5]
    img = img.filter(ImageFilter.GaussianBlur(float(max(0.6, min(most, 160) * (0.4 if soft else 0.1)))))
    if b0.get("light", 1) < 0.5 and not TRUE:
        cv.over(img, x0, y0, alpha_scale=1.0)
        return
    cv.add(img, x0, y0, scale=min(1.4, 0.5 + segs[0][5]["bright"] * 0.12), glow=0.8, emit=b0.get("light", 1), bright=(b0["bright"], 1))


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
        if b["shape"] == "Box" and b.get("rot"):
            start = pos + rot @ np.array([rng.uniform(-0.5, 0.5) * s for s in b["box"]])
        elif b["shape"] in ("Sphere", "Box") and max(b["box"]) > 0.5:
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
        turn = rng.uniform(0, 360)
        if b.get("rot"):
            turn = -(rng.uniform(*b["rot"]) + rng.uniform(*b["spin"]) * age0)
        out.append((q[2] - b.get("zo", 0), "particle", (p, q, vel, k, name, b, turn)))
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
    elif name in FLIP:
        # (Roblox's own smoke and fire are one picture: a frame of ours stands in for it)
        fw = tex.size[0] // 4
        tex = tex.crop((fw, 0, 2 * fw, fw))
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
    if b["light"] >= 0.5 or TRUE:
        cv.add(img, x0, y0, scale=alpha * min(1.6, 0.55 + b["bright"] * 0.12), tint=col, glow=0.7, emit=b["light"], bright=(b["bright"], alpha))
    else:
        cv.over(img, x0, y0, alpha_scale=alpha, tint=col)


def sprite_items(cam, sp):
    """(v-boost) a textured sprite or plane (client/FxSprites.live) as a draw item"""
    if sp.get("alpha", 0) <= 0.01 or sp.get("size", 0) <= 0.01:
        return []
    if sp["kind"] == "sprite":
        if _holes(sp.get("pos")):
            return []
        q = cam.project(sp["pos"])
        if not q:
            return []
        return [(q[2], "sprite", (q, sp))]
    if _holes(sp.get("cf")):
        return []
    pos, rot = cf_parts(sp["cf"])
    look = -rot[:, 2]
    if (cam.eye - pos) @ look <= 0:
        return []  # (a SurfaceGui shows on its front only)
    X, Y = rot[:, 0], rot[:, 1]
    w, h = sp["size"] * sp.get("aspect", 1), sp["size"]
    corners = [pos + X * w / 2 + Y * h / 2, pos - X * w / 2 + Y * h / 2, pos - X * w / 2 - Y * h / 2, pos + X * w / 2 - Y * h / 2]
    qs = [cam.project(c) for c in corners]
    if any(q is None for q in qs):
        return []
    q = cam.project(pos)
    return [((q[2] if q else np.mean([c[2] for c in qs])), "plane", (qs, sp))]


def sprite_image(sp):
    tex = pack_texture(sp["tex"])
    g = int(sp.get("grid") or 1)
    if g > 1:
        f = int(sp.get("frame") or 0)
        fw, fh = tex.size[0] // g, tex.size[1] // g
        tex = tex.crop(((f % g) * fw, (f // g) * fh, (f % g + 1) * fw, (f // g + 1) * fh))
    return tex


def tint_of(sp):
    col = sp.get("color") or [1, 1, 1]
    if sp.get("dark"):
        # (lit by the world: a dim dungeon's light)
        return tuple(c * 0.7 for c in col), 1.0
    return tuple(col), max(1.0, float(sp.get("bright") or 1))


def paint_sprite(cv, cam, item):
    q, sp = item
    px = sp["size"] / q[2] * cam.focal
    if px < 1:
        return
    wpx, hpx = max(2, int(px * sp.get("aspect", 1))), max(2, int(px))
    img = sprite_image(sp).resize((wpx, hpx), Image.BILINEAR)
    if abs(sp.get("rot", 0)) > 0.5:
        img = img.rotate(-sp["rot"], expand=True, resample=Image.BILINEAR)
    tint, bright = tint_of(sp)
    cv.lit(img, int(q[0] - img.size[0] / 2), int(q[1] - img.size[1] / 2), sp["alpha"], tint, bright)


def perspective_coeffs(dst, src):
    """PIL's PERSPECTIVE: output (x, y) -> input (u, v), from four point pairs"""
    A, b = [], []
    for (x, y), (u, v) in zip(dst, src):
        A.append([x, y, 1, 0, 0, 0, -u * x, -u * y])
        A.append([0, 0, 0, x, y, 1, -v * x, -v * y])
        b += [u, v]
    return np.linalg.solve(np.array(A, float), np.array(b, float)).tolist()


def paint_plane(cv, cam, item):
    qs, sp = item
    tex = sprite_image(sp)
    side = 256
    tex = tex.resize((side, side), Image.BILINEAR)
    if sp.get("wipe"):
        # (a UIGradient's: drawn on from the left to `head`, gone from the left up to `tail`)
        head, tail = sp["wipe"][:2]
        u = (np.arange(side) + 0.5) / side
        on = np.clip((u - tail + 0.02) / 0.36, 0, 1) if tail > 0 else np.ones(side)
        if head < 1.05:
            on = on * np.clip((head - u) / 0.05, 0, 1)
        if len(sp["wipe"]) > 2 and sp["wipe"][2]:
            on = on[::-1]
        a = np.asarray(tex.getchannel("A"), float) * on[None, :]
        tex = tex.copy()
        tex.putalpha(Image.fromarray(a.astype(np.uint8)))
    if abs(sp.get("rot", 0)) > 0.5:
        tex = tex.rotate(-sp["rot"], expand=False, resample=Image.BILINEAR)
    xs, ys = [q[0] for q in qs], [q[1] for q in qs]
    x0, y0 = int(math.floor(min(xs))), int(math.floor(min(ys)))
    x1, y1 = int(math.ceil(max(xs))), int(math.ceil(max(ys)))
    if x1 < 0 or y1 < 0 or x0 > W or y0 > H or (x1 - x0) * (y1 - y0) > W * H * 4 or x1 - x0 < 2 or y1 - y0 < 2:
        return
    # (clip the patch to the panel, with the quad's own corners kept for the mapping)
    cx0, cy0, cx1, cy1 = max(x0, -2), max(y0, -2), min(x1, W + 2), min(y1, H + 2)
    dst = [(q[0] - cx0, q[1] - cy0) for q in qs]
    src = [(0, 0), (side, 0), (side, side), (0, side)]
    try:
        coeffs = perspective_coeffs(dst, src)
    except np.linalg.LinAlgError:
        return
    patch = tex.transform((cx1 - cx0, cy1 - cy0), Image.PERSPECTIVE, coeffs, resample=Image.BILINEAR)
    # (outside the quad stays clear)
    mask = Image.new("L", patch.size, 0)
    ImageDraw.Draw(mask).polygon(dst, fill=255)
    patch.putalpha(Image.fromarray((np.asarray(patch.getchannel("A"), float) * np.asarray(mask, float) / 255).astype(np.uint8)))
    tint, bright = tint_of(sp)
    cv.lit(patch, cx0, cy0, sp["alpha"], tint, bright)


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
    global AMBIENT, WORLD
    WORLD = bool(scene.get("world"))
    LIGHTS[:] = scene.get("lights") or []
    AMBIENT = 0.8 if scene.get("world") else 1.0
    if scene.get("frame"):
        img = black_frame(scene)
        ImageDraw.Draw(img).text((10, H - 16), scene["tag"], fill=(150, 150, 150))
        return img
    cv = Canvas()
    if scene.get("world"):
        city(cv, cam, scene)
    else:
        floor(cv, cam)
    items = []
    GEMS.update(scene.get("gems") or {})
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
    for sp in scene.get("sprites") or []:
        items += sprite_items(cam, sp)
    post = scene.get("post")
    cv.post = post
    # (the depth of field: what lies beyond its focus is blurred before the rest is drawn)
    far_at = None
    if post and post.get("enabled") and post.get("focusOn") and float(post.get("far") or 0) > 0.01:
        far_at = float(post.get("focusDistance") or 30) + float(post.get("focusRadius") or 10)
    items.sort(key=lambda x: -x[0])
    if far_at is not None:
        # (what lies wholly beyond the focus first, blurred; then the rest, each still far to near)
        far = [x for x in items if (x[3] if len(x) > 3 else x[0]) >= far_at]
        items = far + [None] + [x for x in items if (x[3] if len(x) > 3 else x[0]) < far_at]
    blurred = far_at is None
    for item in items:
        if item is None:
            cv.blur(2 + float(post["far"]) * 9)
            blurred = True
            continue
        depth, kind, data = item[0], item[1], item[2]
        if kind == "part":
            paint_part(cv, data)
        elif kind == "beam":
            paint_beam(cv, cam, data, texmap)
        elif kind == "sprite":
            paint_sprite(cv, cam, data)
        elif kind == "plane":
            paint_plane(cv, cam, data)
        else:
            paint_particle(cv, cam, data)
    if not blurred:
        cv.blur(2 + float(post["far"]) * 9)
    img = cv.image()
    d = ImageDraw.Draw(img)
    if scene.get("words") is not None:
        # (tools/vfx/play_sheet: the move's name over it, one line of plain words under it)
        d.rectangle((0, 0, W, 17), fill=(10, 10, 14))
        d.text((8, 2), scene["tag"], font=ImageFont.load_default(12), fill=(176, 184, 204))
        d.rectangle((0, H - 30, W, H), fill=(10, 10, 14))
        d.text((10, H - 25), scene["words"], font=ImageFont.load_default(16), fill=(244, 244, 250))
        return img
    if scene.get("world"):
        d.text((8, H - 15), f"{scene['tag']}   {(scene.get('counts') or {}).get('parts', 0)} parts, {len(scene.get('sprites') or [])} sprites", fill=(210, 210, 220))
        return img
    d.rectangle((0, H - 26, W, H), fill=(10, 10, 14))
    d.text((10, H - 20), f"{scene['tag']}  (t = {scene['t']:.2f} s)" + ("  - not drawn" if scene.get("missing") else ""), fill=(230, 230, 240))
    # (v-boost) what's out at this instant, and the picture's state
    c = scene.get("counts") or {}
    bits = []
    if c:
        bits.append(f"{c.get('parts', 0)} parts")
        if "sprites" in c:
            bits.append(f"{c.get('sprites', 0)} sprites, {c.get('planes', 0)} planes")
    if post and post.get("enabled"):
        bits.append(f"post: punch {post.get('punch', 0):.2f} rays {post.get('rays', 0):.2f} exp +{post.get('exposure', 0):.2f}" + (" focus" if post.get("focusOn") else "") + (f" fringe {post.get('fringe', 0):.2f}" if post.get("fringe") else ""))
    if bits:
        d.rectangle((0, 0, W, 16), fill=(10, 10, 14))
        d.text((6, 3), "  |  ".join(bits), fill=(190, 200, 220))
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
    gap = int(layout.get("pad", 8))
    sheet = Image.new("RGB", (cols * W + (cols + 1) * gap, rows * H + (rows + 1) * gap), (20, 20, 26))
    for i, p in enumerate(panels):
        sheet.paste(p, (gap + (i % cols) * (W + gap), gap + (i // cols) * (H + gap)))
    # (`--grey`: no colour, to see whether a shape alone says what it is)
    if "--grey" in sys.argv:
        sheet = sheet.convert("L").convert("RGB")
    path = os.path.join(SHOTS, which + "_sheet.png")
    out = [a for a in sys.argv[1:] if a.startswith("--out=")]
    if out:
        path = out[0][6:]
    sheet.save(path)
    print(path)


if __name__ == "__main__":
    main()
