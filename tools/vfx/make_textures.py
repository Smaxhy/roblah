#!/usr/bin/env python3
"""
DRAW THE COMBAT EFFECT TEXTURES (BitLeveling).

    python3 tools/vfx/make_textures.py            # every texture into tools/vfx/out/*.png
    python3 tools/vfx/make_textures.py --sheet    # and a contact sheet of them (tools/vfx/shots/)
    python3 tools/vfx/make_textures.py ring smoke # only these
    <venv>/bin/python tools/vfx/make_textures.py --cv            # the OpenCV finishing pass (below)
    <venv>/bin/python tools/vfx/make_textures.py --cv --compare  # and a before/after sheet + table
    ... --out DIR                                  # write somewhere else than tools/vfx/out

THE --cv PASS (needs OpenCV: tools/blender/setup_tools.sh puts opencv-python-headless in the
Blender venv; run with that python). What it fixes, each measured before and after:
  - banding: the soft falloffs (glows, embers, smoke) are quantised to 8 bits with a per-pixel
    dither (interleaved-gradient noise) instead of rounding, so a glow scaled up 10x in game is a
    smooth ramp, not rings ("band" = how many pixels in a row the faint tail stays on one level)
  - hard edges: a sprite (or a flipbook cell) whose alpha still shows at its border is clipped
    to a square in game; such borders get a smooth fade over the last few pixels ("edge" = the
    largest alpha on any border, 0-255; beams and trails keep their ends, U runs end to end)
  - seams: a texture that tiles (beam_energy, played with TextureMode Wrap) is made seamless by
    blending it with its half-turned self across the wrap ("seam" = the jump across the wrap
    against the texture's ordinary neighbour-to-neighbour change)
  - normal maps from height: the decals (crack, scorch, magic_circle, glyph_ring, hex, web) also
    get <name>_normal.png in out/normals/ (OpenGL Y+, as SurfaceAppearance.NormalMap expects),
    from their alpha as a height field with Sobel gradients

Procedural, deterministic (fixed seeds), Pillow + numpy only. Every texture is white (or a
grey shade) on transparent: the game tints it with the ParticleEmitter's / Beam's / Decal's
Color, so one texture serves every element. Flipbooks are 4x4 grids of 256 px frames on a
1024 px sheet, played with ParticleEmitter.FlipbookLayout = Grid4x4.

The names here are the keys of src/shared/Hunter/VfxAssets.luau. Until a texture is uploaded
(tools/vfx/upload_textures.py) its id there is 0 and the game draws that effect with Roblox's
own built-in particle texture (or with parts and beams) instead: see client/CombatFx.luau TEX.

  glow         soft round glow                         flare      a four-point flare, hot core
  burst        an anime hit-spark: jagged spikes        ring       a crisp shock ring
  ring_soft    a wide dusty ring (ground shockwaves)    slash      a sword crescent (particles)
  slash_trail  a blade trail's cross-section (beams)    trail      a weapon swing trail (Trail)
  streak       a spark streak (velocity-aligned)        spark      a hot spark with a glint
  ember        a soft ember                             dot        a tiny mote
  smoke        smoke puff flipbook (4x4)                dust       a single dust puff
  fire         flame flipbook (4x4)                     explosion  fireball-to-smoke flipbook (4x4)
  lightning    a jagged bolt (beams)                    arc        a small electric arc
  shard        an ice / crystal shard                   flake      a snowflake
  magic_circle a runic circle (decals, particles)       glyph_ring a ring of runes
  crack        ground cracks (decals)                   scorch     a scorch mark (decals)
  swirl        wind swirl arcs                          vortex     a spiral with a dark eye
  rays         radial god rays                          bubble     a bubble
  drip         a falling drop of light                  leaf       a leaf
  plus         a soft plus (healing)                    hex        a hex-shield flash
  web          a spider's web                           star       a cartoon star (stunned)
  beam_energy  a flowing energy beam (tiles along U)
  the blow's own silhouettes (uneven, with a direction; run-time only, never uploaded):
  hitstar      a jagged struck star, long along x      crescent   a sword's crescent, thick one end
  cut          the line a cut leaves                   smear      a one-frame smear of motion
  shockring    a broken, one-sided ring of force       speedlines lines running in to a clear middle
  tongue       a drawn flame                           puff       a drawn puff of smoke
  fissure      the floor split open                    star4      a four-point star
  hexplate     one plate of a guard                    claws      three rakes
"""

import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
SHOTS = os.path.join(HERE, "shots")

# ── helpers ──────────────────────────────────────────────────────────────────

def grid(w, h=None):
    """x, y in [-1, 1] (y up), pixel centres"""
    h = h or w
    xs = (np.arange(w) + 0.5) / w * 2 - 1
    ys = 1 - (np.arange(h) + 0.5) / h * 2
    return np.meshgrid(xs, ys)


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def noise(n, scale, seed, octaves=4, persist=0.5, m=None):
    """fractal value noise in [0, 1], n x m"""
    m = m or n
    rng = np.random.default_rng(seed)
    out = np.zeros((m, n))
    amp, total = 1.0, 0.0
    for o in range(octaves):
        cells = max(2, int(scale * 2 ** o))
        cw = max(2, int(round(cells * n / max(n, m))))
        ch = max(2, int(round(cells * m / max(n, m))))
        small = rng.random((ch, cw)).astype(np.float32)
        img = Image.fromarray((small * 255).astype(np.uint8)).resize((n, m), Image.BICUBIC)
        out += np.asarray(img, dtype=np.float64) / 255 * amp
        total += amp
        amp *= persist
    out /= total
    lo, hi = out.min(), out.max()
    return (out - lo) / max(1e-6, hi - lo)


def periodic_noise(n, m, freqs, seed, axis_periodic=True):
    """noise that wraps along x (a sum of sines with whole periods), in [0, 1]"""
    rng = np.random.default_rng(seed)
    x = np.linspace(0, 1, n, endpoint=False)[None, :]
    y = np.linspace(0, 1, m)[:, None]
    out = np.zeros((m, n))
    for k in range(1, freqs + 1):
        for _ in range(3):
            ky = rng.uniform(0.5, 6)
            out += math.pow(k, -0.8) * np.sin(2 * math.pi * (k * x + rng.random()) + ky * y * 2 * math.pi * rng.uniform(-0.3, 0.3) + rng.random() * 6)
    lo, hi = out.min(), out.max()
    return (out - lo) / (hi - lo)


def blur(a, r):
    if r <= 0:
        return a
    img = Image.fromarray(np.clip(a * 255, 0, 255).astype(np.uint8))
    img = img.filter(ImageFilter.GaussianBlur(r))
    return np.asarray(img, dtype=np.float64) / 255


def blurf(a, r):
    """a blur that keeps the float range (16-bit precision)"""
    if r <= 0:
        return a
    # a separable Gaussian, in floats (edges clamp)
    k = int(math.ceil(r * 3))
    xs = np.arange(-k, k + 1)
    g = np.exp(-(xs ** 2) / (2 * r * r))
    g /= g.sum()
    pad = np.pad(a, k, mode="edge")
    tmp = sum(g[i] * pad[:, i:i + a.shape[1]] for i in range(2 * k + 1))
    out = sum(g[i] * tmp[i:i + a.shape[0], :] for i in range(2 * k + 1))
    return out[:, k:k + a.shape[1]] if out.shape[1] != a.shape[1] else out


CV = False  # --cv: dither instead of round (see the docstring)


def ign(h, w):
    """interleaved gradient noise (Jimenez 2014) in [0, 1): a cheap blue-ish dither pattern"""
    y, x = np.mgrid[0:h, 0:w].astype(np.float64)
    return np.modf(52.9829189 * np.modf(0.06711056 * x + 0.00583715 * y)[0])[0]


def quantise(out):
    """float 0..1 -> uint8: rounded, or (--cv) dithered so that soft ramps don't band"""
    if CV:
        d = ign(out.shape[0], out.shape[1])[:, :, None]
        return np.clip(np.floor(out * 255 + d), 0, 255).astype(np.uint8)
    return (out * 255 + 0.5).astype(np.uint8)


def rgba(alpha, rgb=None):
    """an RGBA image: rgb (grey 0..1, or (h, w, 3)) over alpha 0..1"""
    a = np.clip(alpha, 0, 1)
    h, w = a.shape
    if rgb is None:
        col = np.ones((h, w, 3))
    elif np.ndim(rgb) == 2:
        col = np.repeat(np.clip(rgb, 0, 1)[:, :, None], 3, axis=2)
    else:
        col = np.clip(rgb, 0, 1)
    out = np.dstack([col, a[:, :, None]])
    img = Image.fromarray(quantise(out), "RGBA")
    img.float_rgba = out  # (the unquantised picture, for the --cv measurements)
    return img


def lines_mask(size, segments, width, supersample=4):
    """draw polylines [(points, width)] white on black at `size` (w, h), anti-aliased"""
    w, h = size
    img = Image.new("L", (w * supersample, h * supersample), 0)
    d = ImageDraw.Draw(img)
    for pts, wd in segments:
        sp = [(x * supersample, y * supersample) for x, y in pts]
        ww = max(1, int(wd * supersample))
        d.line(sp, fill=255, width=ww, joint="curve")
        r = ww / 2
        for x, y in (sp[0], sp[-1]):
            d.ellipse((x - r, y - r, x + r, y + r), fill=255)
    img = img.resize((w, h), Image.LANCZOS)
    return np.asarray(img, dtype=np.float64) / 255


def poly_mask(size, polys, supersample=4):
    w, h = size
    img = Image.new("L", (w * supersample, h * supersample), 0)
    d = ImageDraw.Draw(img)
    for pts, val in polys:
        d.polygon([(x * supersample, y * supersample) for x, y in pts], fill=int(255 * val))
    img = img.resize((w, h), Image.LANCZOS)
    return np.asarray(img, dtype=np.float64) / 255


def sheet(frames):
    """16 square frames into a 4x4 flipbook (left to right, top to bottom)"""
    s = frames[0].size[0]
    out = Image.new("RGBA", (s * 4, s * 4), (255, 255, 255, 0))
    fl = np.zeros((s * 4, s * 4, 4))
    fl[:, :, :3] = 1.0
    for i, f in enumerate(frames):
        out.paste(f, ((i % 4) * s, (i // 4) * s))
        if hasattr(f, "float_rgba"):
            fl[(i // 4) * s:(i // 4 + 1) * s, (i % 4) * s:(i % 4 + 1) * s] = f.float_rgba
    out.float_rgba = fl
    out.flipbook = True
    return out


# ── the textures ─────────────────────────────────────────────────────────────
T = {}


def tex(fn):
    T[fn.__name__] = fn
    return fn


@tex
def glow():
    x, y = grid(256)
    r = np.hypot(x, y)
    a = np.exp(-(r / 0.42) ** 2 * 2.2) * 0.85 + np.clip(1 - r, 0, 1) ** 3 * 0.35
    a *= smooth(1.0, 0.86, r)
    return rgba(a / a.max())


@tex
def dot():
    x, y = grid(64)
    r = np.hypot(x, y)
    a = np.exp(-(r / 0.35) ** 2 * 2) + smooth(0.5, 0.2, r) * 0.4
    return rgba(np.clip(a, 0, 1) * smooth(1, 0.8, r))


@tex
def flare():
    n = 512
    x, y = grid(n)
    r = np.hypot(x, y)
    core = np.exp(-(r / 0.09) ** 2) + 0.55 * np.exp(-(r / 0.22) ** 2) + 0.18 * np.exp(-(r / 0.55) ** 2)

    def spike(u, v, length, width):
        # a spike along u, thin across v, tapering to its tip
        along = np.clip(1 - np.abs(u) / length, 0, 1)
        return np.exp(-(v / (width * (0.25 + along))) ** 2) * along ** 2.2

    s = spike(x, y, 1.0, 0.018) + spike(y, x, 0.95, 0.018)
    d1, d2 = (x + y) / math.sqrt(2), (x - y) / math.sqrt(2)
    s += 0.45 * (spike(d1, d2, 0.5, 0.012) + spike(d2, d1, 0.5, 0.012))
    a = core + s * 0.95
    a *= smooth(1.0, 0.9, r)
    return rgba(np.clip(a, 0, 1))


@tex
def burst():
    n = 512
    x, y = grid(n)
    r = np.hypot(x, y)
    th = np.arctan2(y, x)
    rng = np.random.default_rng(7)
    k = 18
    # spikes spread evenly round the circle (a little jitter), long and short in turn
    angles = (np.arange(k) / k + rng.uniform(-0.15, 0.15, k) / k) * 2 * math.pi
    lengths = np.where(np.arange(k) % 2 == 0, rng.uniform(0.82, 0.97, k), rng.uniform(0.5, 0.7, k))
    widths = rng.uniform(0.13, 0.19, k)
    reach = np.full_like(r, 0.22)
    for a0, L, w in zip(angles, lengths, widths):
        d = np.angle(np.exp(1j * (th - a0)))
        tri = np.clip(1 - np.abs(d) / w, 0, 1)
        reach = np.maximum(reach, 0.22 + (L - 0.22) * tri ** 1.35)
    inside = smooth(reach + 0.012, reach - 0.012, r)
    # the hot inner star, a ring of lighter body, a bright rim along the spikes' edges
    body = 0.78 + 0.22 * smooth(0.45, 0.0, r / np.maximum(reach, 1e-3))
    rim = smooth(reach - 0.06, reach - 0.012, r) * inside
    a = np.clip(inside * body + rim * 0.2, 0, 1)
    # a soft glow outside
    a = np.maximum(a, 0.35 * np.exp(-(r / 0.5) ** 2) * smooth(1, 0.8, r))
    return rgba(a)


@tex
def ring():
    x, y = grid(512)
    r = np.hypot(x, y)
    a = np.exp(-((r - 0.82) / 0.028) ** 2) + 0.45 * np.exp(-((r - 0.76) / 0.08) ** 2) + 0.12 * smooth(0.2, 0.78, r) * smooth(0.86, 0.8, r)
    a *= smooth(0.99, 0.9, r)
    return rgba(np.clip(a, 0, 1))


@tex
def ring_soft():
    n = 512
    x, y = grid(n)
    r = np.hypot(x, y)
    th = np.arctan2(y, x)
    nz = noise(n, 6, 11)
    band = smooth(0.38, 0.8, r) * smooth(0.97, 0.82, r)
    a = band * (0.55 + 0.45 * nz) ** 1.4
    shade = 0.75 + 0.25 * nz
    return rgba(np.clip(a * 1.2, 0, 1), shade)


@tex
def slash():
    n = 512
    x, y = grid(n)
    # a crescent: inside a circle, outside another one dropped below it; the arc sweeps over the top
    ro = np.hypot(x, y + 0.25)
    ri = np.hypot(x * 1.04, y + 0.5)
    outer = smooth(0.92, 0.9, ro)
    inner = smooth(0.95, 0.99, ri)
    # thickness tapers to a point at both ends (by angle along the arc)
    ang = np.arctan2(y + 0.25, x)
    along = np.clip(1 - np.abs(ang - math.pi / 2) / 1.35, 0, 1)
    shape = outer * inner * smooth(0, 0.25, along)
    # bright leading edge, streaks running along the arc, a soft trailing body
    edge = np.exp(-((ro - 0.9) / 0.03) ** 2)
    rr = (ro - 0.55) / 0.4
    streaks = periodic_noise(n, n, 6, 3)
    st = 0.55 + 0.45 * np.interp(np.clip(rr, 0, 1), np.linspace(0, 1, n), streaks[n // 2])
    a = shape * (0.35 + 0.65 * smooth(0.0, 1.0, rr) * st) + edge * outer * smooth(0, 0.35, along) * 0.9
    return rgba(np.clip(a, 0, 1))


@tex
def slash_trail():
    w, h = 512, 128
    x, y = grid(w, h)
    v = (1 - y) / 2  # 0 at the top edge, 1 at the bottom
    edge = np.exp(-((v - 0.1) / 0.035) ** 2)
    body = np.exp(-np.clip(v - 0.1, 0, None) * 3.2) * smooth(0.0, 0.1, v)
    # streaks: noise along v, stretched along u (they run the length of the trail)
    st = noise(w, 3, 21, octaves=3, m=h)
    st = np.repeat(st.mean(axis=1, keepdims=True), w, axis=1)
    st2 = periodic_noise(w, h, 4, 5)
    a = edge * 1.0 + body * (0.45 + 0.4 * st) * (0.75 + 0.25 * st2)
    return rgba(np.clip(a, 0, 1))


@tex
def trail():
    w, h = 256, 64
    x, y = grid(w, h)
    v = (1 - y) / 2
    edge = np.exp(-((v - 0.08) / 0.05) ** 2)
    body = np.exp(-np.clip(v - 0.08, 0, None) * 2.6) * smooth(0.0, 0.08, v)
    st = periodic_noise(w, h, 5, 9)
    a = edge + body * (0.5 + 0.5 * st)
    return rgba(np.clip(a, 0, 1))


@tex
def streak():
    x, y = grid(256)
    along = np.clip(1 - np.abs(y), 0, 1)
    a = np.exp(-(x / 0.035) ** 2) * along ** 1.2 + 0.35 * np.exp(-(x / 0.14) ** 2) * along ** 2.5
    return rgba(np.clip(a, 0, 1))


@tex
def spark():
    x, y = grid(128)
    r = np.hypot(x, y)
    a = np.exp(-(r / 0.16) ** 2) + 0.3 * np.exp(-(r / 0.45) ** 2)
    a += 0.6 * np.exp(-(y / 0.03) ** 2) * np.clip(1 - np.abs(x), 0, 1) ** 3
    a += 0.6 * np.exp(-(x / 0.03) ** 2) * np.clip(1 - np.abs(y), 0, 1) ** 3
    return rgba(np.clip(a, 0, 1) * smooth(1, 0.85, r))


@tex
def ember():
    x, y = grid(128)
    rng = np.random.default_rng(3)
    r = np.hypot(x * 1.15, y)
    nz = noise(128, 4, 31)
    a = np.exp(-(r / (0.3 + 0.08 * nz)) ** 2 * 1.6) + 0.25 * np.exp(-(r / 0.7) ** 2)
    _ = rng
    return rgba(np.clip(a, 0, 1) * smooth(1, 0.8, np.hypot(x, y)))


def puff_frame(n, t, seed, grow=(0.45, 0.98), fade=1.0, churn=0.0, dark=False):
    x, y = grid(n)
    rad = grow[0] + (grow[1] - grow[0]) * (1 - (1 - t) ** 2)
    nz = noise(n, 3, seed, octaves=5, persist=0.55)
    nz2 = noise(n, 6, seed + 100, octaves=4)
    # lumpy edge: the radius wobbles with the noise
    r = np.hypot(x, y) / rad
    lump = 0.75 + 0.35 * nz
    dens = smooth(1.0, 0.45, r / lump)
    # holes open up as it thins out
    thin = np.clip(nz2 - (t * 0.75) + 0.25, 0, 1)
    dens = dens * (0.35 + 0.65 * thin) * (1 - t) ** fade
    # lit from above-left: lighter on that side, darker below
    shade = 0.62 + 0.28 * np.clip(0.5 + 0.6 * (y * 0.6 - x * 0.3), 0, 1) + 0.15 * (nz - 0.5)
    if dark:
        shade = shade * 0.75
    return rgba(np.clip(dens * 1.25, 0, 1), np.clip(shade, 0, 1))


@tex
def smoke():
    frames = [puff_frame(256, i / 15, 40 + i * 0 + (i // 3), fade=0.9) for i in range(16)]
    return sheet(frames)


@tex
def dust():
    return puff_frame(256, 0.25, 77, grow=(0.7, 0.9), fade=0.4)


@tex
def fire():
    n = 256
    frames = []
    base = noise(n, 4, 501, octaves=5, m=n * 4)
    for i in range(16):
        x, y = grid(n)
        t = i / 16
        # noise scrolling upward, so the tongues climb
        off = int(t * n * 3)
        nz = base[off:off + n, :]
        h = (y + 1) / 2  # 0 bottom, 1 top
        width = 0.62 * (1 - h) ** 0.9 + 0.05
        wob = (nz - 0.5) * 0.55 * h
        d = np.abs(x + wob) / np.maximum(width, 1e-3)
        flame = smooth(1.0, 0.35, d) * smooth(1.0, 0.25, h + (nz - 0.5) * 0.45)
        flame *= smooth(-0.02, 0.12, h)
        core = smooth(0.55, 0.0, d) * smooth(0.65, 0.1, h)
        a = np.clip(flame * (0.65 + 0.5 * nz) + core * 0.4, 0, 1)
        shade = np.clip(0.82 + 0.18 * core, 0, 1)
        frames.append(rgba(a, shade))
    return sheet(frames)


@tex
def explosion():
    n = 256
    frames = []
    for i in range(16):
        t = i / 15
        x, y = grid(n)
        nz = noise(n, 3, 900 + i // 2, octaves=5, persist=0.55)
        rad = 0.35 + 0.6 * (1 - (1 - min(1, t * 1.6)) ** 2)
        r = np.hypot(x, y - t * 0.12) / rad
        lump = 0.78 + 0.32 * nz
        body = smooth(1.0, 0.5, r / lump)
        heat = max(0.0, 1 - t * 2.2)  # white-hot early, smoke late
        thin = np.clip(nz - t * 0.65 + 0.3, 0, 1)
        a = body * (0.45 + 0.55 * thin) * (1 - t) ** 0.7
        core = smooth(0.7, 0.0, r) * heat
        a = np.clip(a + core * 0.6, 0, 1)
        shade = 0.42 + 0.58 * heat + 0.2 * (nz - 0.5) + 0.15 * np.clip(y, -1, 1)
        frames.append(rgba(a, np.clip(shade, 0, 1)))
    return sheet(frames)


def bolt_path(rng, a, b, depth, rough):
    pts = [a, b]
    for _ in range(depth):
        nxt = [pts[0]]
        for p, q in zip(pts[:-1], pts[1:]):
            mx, my = (p[0] + q[0]) / 2, (p[1] + q[1]) / 2
            L = math.hypot(q[0] - p[0], q[1] - p[1])
            nx, ny = -(q[1] - p[1]) / max(L, 1e-6), (q[0] - p[0]) / max(L, 1e-6)
            o = rng.normal(0, rough) * L
            nxt += [(mx + nx * o, my + ny * o), q]
        pts = nxt
    return pts


@tex
def lightning():
    w, h = 1024, 128
    rng = np.random.default_rng(12)
    main = bolt_path(rng, (0, h / 2), (w, h / 2), 7, 0.22)
    main = [(px, min(h - 14, max(14, py))) for px, py in main]
    segs = [(main, 5.0)]
    for _ in range(4):
        i = int(rng.integers(len(main) // 6, len(main) * 5 // 6))
        sx, sy = main[i]
        ex = sx + rng.uniform(80, 200)
        ey = sy + rng.choice([-1, 1]) * rng.uniform(20, 45)
        br = bolt_path(rng, (sx, sy), (ex, max(6, min(h - 6, ey))), 5, 0.25)
        segs.append((br, 2.2))
    core = lines_mask((w, h), segs, 1.0)
    glow1 = blurf(core, 3) * 2.2
    glow2 = blurf(core, 10) * 2.5
    a = np.clip(core + glow1 * 0.7 + glow2 * 0.5, 0, 1)
    x, _ = grid(w, h)
    a *= smooth(1.0, 0.96, np.abs(x))
    return rgba(a)


@tex
def arc():
    n = 256
    rng = np.random.default_rng(5)
    segs = []
    for k in range(3):
        a0 = rng.uniform(0, 2 * math.pi)
        p = (n / 2 + math.cos(a0) * 30, n / 2 + math.sin(a0) * 30)
        q = (n / 2 + math.cos(a0 + 2.4) * 110, n / 2 + math.sin(a0 + 2.4) * 110)
        segs.append((bolt_path(rng, p, q, 5, 0.3), 2.2 if k == 0 else 1.4))
    core = lines_mask((n, n), segs, 1.0)
    a = np.clip(core + blurf(core, 3) * 1.6 + blurf(core, 9) * 1.2, 0, 1)
    x, y = grid(n)
    a *= smooth(1, 0.85, np.hypot(x, y))
    return rgba(a)


@tex
def shard():
    n = 256
    s = n
    # a long crystal: point at the top, a short point at the bottom, two facets
    top, bot, left, right, mid = (s * 0.5, s * 0.03), (s * 0.5, s * 0.97), (s * 0.36, s * 0.62), (s * 0.64, s * 0.6), (s * 0.52, s * 0.58)
    lit = poly_mask((s, s), [([top, left, bot, mid], 1.0)])
    dark = poly_mask((s, s), [([top, mid, bot, right], 1.0)])
    shape = np.clip(lit + dark, 0, 1)
    edges = lines_mask((s, s), [([top, left, bot, right, top], 2.0), ([top, mid, bot], 1.2)], 1.0)
    shade = 0.95 * lit + 0.6 * dark + 0.3 * edges
    a = np.clip(shape * 0.92 + blurf(shape, 6) * 0.25 + edges * 0.3, 0, 1)
    return rgba(a, np.clip(shade + (1 - shape), 0, 1))


@tex
def flake():
    n = 128
    c = n / 2
    segs = []
    for k in range(6):
        a = k / 6 * 2 * math.pi
        e = (c + math.cos(a) * 56, c + math.sin(a) * 56)
        segs.append(([(c, c), e], 4))
        for t, L in ((0.45, 16), (0.7, 11)):
            p = (c + math.cos(a) * 56 * t, c + math.sin(a) * 56 * t)
            for s in (-1, 1):
                b = a + s * 0.75
                segs.append(([p, (p[0] + math.cos(b) * L, p[1] + math.sin(b) * L)], 3))
    m = lines_mask((n, n), segs, 1.0)
    return rgba(np.clip(m + blurf(m, 3) * 0.8, 0, 1))


def circle_pts(c, r, n=180, a0=0.0, a1=2 * math.pi):
    return [(c[0] + math.cos(a0 + (a1 - a0) * i / n) * r, c[1] + math.sin(a0 + (a1 - a0) * i / n) * r) for i in range(n + 1)]


def rune_glyphs(rng, c, r, count, size, wd):
    segs = []
    for k in range(count):
        a = k / count * 2 * math.pi
        cx, cy = c[0] + math.cos(a) * r, c[1] + math.sin(a) * r
        # a glyph: 2-4 strokes on a little 3x3 lattice, turned to face out
        ux, uy = math.cos(a), math.sin(a)
        vx, vy = -uy, ux
        lat = [(i - 1, j - 1) for i in range(3) for j in range(3)]
        for _ in range(int(rng.integers(2, 5))):
            p, q = rng.choice(len(lat), 2, replace=False)
            P = lat[p]
            Q = lat[q]
            segs.append(([(cx + (P[0] * vx + P[1] * ux) * size, cy + (P[0] * vy + P[1] * uy) * size), (cx + (Q[0] * vx + Q[1] * ux) * size, cy + (Q[0] * vy + Q[1] * uy) * size)], wd))
    return segs


@tex
def magic_circle():
    n = 1024
    c = (n / 2, n / 2)
    rng = np.random.default_rng(42)
    segs = []
    for r, wd in ((496, 7), (470, 3), (380, 5), (360, 2), (250, 4), (120, 3), (96, 2)):
        segs.append((circle_pts(c, r, 360), wd))
    segs += rune_glyphs(rng, c, 425, 28, 14, 4)
    # a hexagram between the inner rings, small circles at its points
    for off in (0, math.pi / 3):
        tri = [(c[0] + math.cos(off + k * 2 * math.pi / 3 - math.pi / 2) * 360, c[1] + math.sin(off + k * 2 * math.pi / 3 - math.pi / 2) * 360) for k in range(4)]
        segs.append((tri, 4))
    for k in range(6):
        a = k * math.pi / 3 - math.pi / 2
        p = (c[0] + math.cos(a) * 360, c[1] + math.sin(a) * 360)
        segs.append((circle_pts(p, 26, 60), 3))
    # ticks on the inner ring, spokes in the core
    for k in range(48):
        a = k / 48 * 2 * math.pi
        r0, r1 = (250, 270) if k % 4 else (240, 290)
        segs.append(([(c[0] + math.cos(a) * r0, c[1] + math.sin(a) * r0), (c[0] + math.cos(a) * r1, c[1] + math.sin(a) * r1)], 3))
    for k in range(8):
        a = k / 8 * 2 * math.pi
        segs.append(([(c[0] + math.cos(a) * 120, c[1] + math.sin(a) * 120), (c[0] + math.cos(a) * 250, c[1] + math.sin(a) * 250)], 2))
    m = lines_mask((n, n), segs, 1.0, supersample=2)
    a = np.clip(m + blurf(m, 6) * 0.9 + blurf(m, 18) * 0.5, 0, 1)
    return rgba(a)


@tex
def glyph_ring():
    n = 512
    c = (n / 2, n / 2)
    rng = np.random.default_rng(8)
    segs = [(circle_pts(c, 240, 240), 4), (circle_pts(c, 186, 240), 3)]
    segs += rune_glyphs(rng, c, 213, 16, 10, 3.5)
    m = lines_mask((n, n), segs, 1.0, supersample=3)
    return rgba(np.clip(m + blurf(m, 5) * 0.9, 0, 1))


@tex
def crack():
    n = 512
    rng = np.random.default_rng(19)
    c = (n / 2, n / 2)
    segs = []

    def walk(p, ang, length, wd, depth):
        pts = [p]
        steps = int(length / 14)
        for i in range(steps):
            ang += rng.normal(0, 0.35)
            p = (p[0] + math.cos(ang) * 14, p[1] + math.sin(ang) * 14)
            pts.append(p)
            if depth > 0 and rng.random() < 0.12:
                walk(p, ang + rng.choice([-1, 1]) * rng.uniform(0.5, 1.1), length * 0.45, wd * 0.6, depth - 1)
        segs.append((pts, wd))

    for k in range(8):
        walk(c, k / 8 * 2 * math.pi + rng.normal(0, 0.2), rng.uniform(150, 235), 7, 2)
    m = lines_mask((n, n), segs, 1.0, supersample=2)
    x, y = grid(n)
    a = np.clip(m, 0, 1) * smooth(1.0, 0.6, np.hypot(x, y))
    return rgba(a)


@tex
def scorch():
    n = 512
    x, y = grid(n)
    nz = noise(n, 5, 61, octaves=5)
    r = np.hypot(x, y) / (0.8 + 0.25 * nz)
    a = smooth(1.0, 0.2, r) * (0.7 + 0.3 * nz)
    return rgba(np.clip(a, 0, 1), np.zeros_like(a) + 0.08)


@tex
def swirl():
    n = 512
    c = (n / 2, n / 2)
    segs = []
    for k in range(3):
        a0 = k * 2 * math.pi / 3
        pts = []
        for i in range(120):
            t = i / 119
            ang = a0 + t * 3.4
            rr = 40 + t * 200
            pts.append((c[0] + math.cos(ang) * rr, c[1] + math.sin(ang) * rr))
        # taper: draw in pieces, thicker in the middle
        for j in range(0, 118, 6):
            t = j / 118
            segs.append((pts[j:j + 8], 3 + 12 * math.sin(t * math.pi)))
    m = lines_mask((n, n), segs, 1.0, supersample=2)
    a = np.clip(m * 0.9 + blurf(m, 6) * 0.6, 0, 1)
    return rgba(a)


@tex
def vortex():
    n = 512
    x, y = grid(n)
    r = np.hypot(x, y)
    th = np.arctan2(y, x)
    arms = 0.5 + 0.5 * np.cos(5 * (th + np.log(np.maximum(r, 1e-3)) * 2.6))
    nz = noise(n, 5, 23)
    bright = arms ** 3 * smooth(0.08, 0.45, r) * smooth(1.0, 0.6, r) * (0.6 + 0.4 * nz)
    eye = smooth(0.26, 0.12, r)
    halo = np.exp(-((r - 0.2) / 0.05) ** 2)
    a = np.clip(bright + eye * 0.95 + halo * 0.8, 0, 1)
    shade = np.clip(bright * 1.4 + halo, 0, 1) * (1 - eye) + eye * 0.0
    return rgba(a, shade)


@tex
def rays():
    n = 512
    x, y = grid(n)
    r = np.hypot(x, y)
    th = np.arctan2(y, x)
    rng = np.random.default_rng(4)
    k = np.zeros_like(r)
    for _ in range(26):
        a0 = rng.uniform(0, 2 * math.pi)
        w = rng.uniform(0.015, 0.06)
        L = rng.uniform(0.5, 1.0)
        d = np.angle(np.exp(1j * (th - a0)))
        k = np.maximum(k, np.exp(-(d / w) ** 2) * smooth(L, L * 0.3, r))
    a = k * 0.85 + np.exp(-(r / 0.18) ** 2) + 0.2 * np.exp(-(r / 0.5) ** 2)
    return rgba(np.clip(a, 0, 1) * smooth(1, 0.9, r))


@tex
def bubble():
    x, y = grid(256)
    r = np.hypot(x, y)
    rim = np.exp(-((r - 0.86) / 0.05) ** 2)
    fill = 0.12 * smooth(0.9, 0.3, r)
    spec = np.exp(-(np.hypot(x + 0.38, y - 0.4) / 0.13) ** 2)
    a = np.clip(rim + fill + spec * 0.9, 0, 1) * smooth(1, 0.94, r)
    return rgba(a)


@tex
def drip():
    n = 256
    x, y = grid(n)
    # a teardrop: (sin t * sin(t/2)^1.4, cos t), the point at the top
    pts = []
    for i in range(121):
        t = i / 120 * 2 * math.pi
        px = 0.62 * math.sin(t) * abs(math.sin(t / 2)) ** 1.4
        py = 0.92 * math.cos(t)
        pts.append(((px + 1) / 2 * n, (1 - (py - 0.02)) / 2 * n))
    shape = poly_mask((n, n), [(pts, 1.0)])
    a = np.clip(shape * 0.85 + blurf(shape, 5) * 0.3, 0, 1)
    spec = np.exp(-(np.hypot(x + 0.12, y + 0.25) / 0.07) ** 2)
    return rgba(np.clip(a + spec * 0.3, 0, 1))


@tex
def leaf():
    n = 128
    x, y = grid(n)
    w = 0.42 * np.clip(1 - y ** 2, 0, 1) ** 0.8
    shape = smooth(1.0, 0.85, np.abs(x + 0.08 * y ** 2) / np.maximum(w, 1e-3)) * (np.abs(y) < 0.98)
    rib = np.exp(-((x + 0.08 * y ** 2) / 0.03) ** 2) * (np.abs(y) < 0.9)
    shade = 0.72 + 0.25 * rib + 0.1 * np.sign(x)
    return rgba(np.clip(shape, 0, 1), np.clip(shade, 0, 1))


@tex
def plus():
    x, y = grid(128)
    bar1 = smooth(0.24, 0.18, np.abs(x)) * smooth(0.82, 0.7, np.abs(y))
    bar2 = smooth(0.24, 0.18, np.abs(y)) * smooth(0.82, 0.7, np.abs(x))
    m = np.clip(bar1 + bar2, 0, 1)
    return rgba(np.clip(m + blurf(m, 6) * 0.6, 0, 1))


@tex
def hex():
    n = 512
    x, y = grid(n)
    r = np.hypot(x, y)
    # a hex lattice's edges
    s = 0.16
    q = (x * math.sqrt(3) / 3 - y / 3) / s
    rr = (2 * y / 3) / s
    cx, cz = q, rr
    cy = -cx - cz
    rx, ry, rz = np.round(cx), np.round(cy), np.round(cz)
    dx, dy, dz = np.abs(rx - cx), np.abs(ry - cy), np.abs(rz - cz)
    edge = np.maximum(np.maximum(dx, dy), dz)
    lines = smooth(0.34, 0.45, edge)
    a = lines * (0.35 + 0.65 * smooth(0.2, 0.95, r)) * smooth(1.0, 0.94, r)
    a += np.exp(-((r - 0.95) / 0.03) ** 2) * 0.9
    return rgba(np.clip(a, 0, 1))


@tex
def web():
    n = 512
    c = (n / 2, n / 2)
    rng = np.random.default_rng(14)
    segs = []
    spokes = 12
    angs = [k / spokes * 2 * math.pi + rng.normal(0, 0.05) for k in range(spokes)]
    for a in angs:
        segs.append(([c, (c[0] + math.cos(a) * 250, c[1] + math.sin(a) * 250)], 2.2))
    for ring_i in range(1, 9):
        rr = ring_i * 28
        pts = []
        for k in range(spokes + 1):
            a = angs[k % spokes]
            # threads sag a little between spokes
            pts.append((c[0] + math.cos(a) * rr, c[1] + math.sin(a) * rr))
            if k < spokes:
                a2 = (angs[k] + angs[(k + 1) % spokes] + (2 * math.pi if k == spokes - 1 else 0)) / 2
                pts.append((c[0] + math.cos(a2) * rr * 0.93, c[1] + math.sin(a2) * rr * 0.93))
        segs.append((pts, 1.6))
    m = lines_mask((n, n), segs, 1.0, supersample=2)
    return rgba(np.clip(m + blurf(m, 2) * 0.5, 0, 1))


@tex
def star():
    n = 128
    c = n / 2
    pts = []
    for k in range(10):
        a = -math.pi / 2 + k * math.pi / 5
        rr = 58 if k % 2 == 0 else 24
        pts.append((c + math.cos(a) * rr, c + math.sin(a) * rr))
    m = poly_mask((n, n), [(pts, 1.0)])
    return rgba(np.clip(m + blurf(m, 5) * 0.6, 0, 1))


@tex
def beam_energy():
    w, h = 512, 128
    x, y = grid(w, h)
    core = np.exp(-(y / 0.18) ** 2)
    body = np.exp(-(y / 0.55) ** 2)
    flow = periodic_noise(w, h, 7, 31)
    flow2 = periodic_noise(w, h, 3, 32)
    a = core * 0.9 + body * (0.25 + 0.55 * flow * flow2)
    a *= smooth(1.0, 0.85, np.abs(y))
    return rgba(np.clip(a, 0, 1))


# ── run ──────────────────────────────────────────────────────────────────────

# ── shapes with a side to them (the blow's own silhouettes) ─────────────────────
# Drawn, not generated evenly: spikes of unequal length, a thick end and a thin one, torn trailing
# edges, gaps. Laid along +x where they have a direction (a sprite's rot turns them onto the blow).

def _spike(cx, cy, ang, length, width, back=0.0):
    """a long thin triangle from (cx, cy) out along ang, pixels"""
    c, s = math.cos(ang), math.sin(ang)
    return [(cx - s * width - c * back, cy + c * width - s * back), (cx + c * length, cy + s * length), (cx + s * width - c * back, cy - c * width - s * back)]


@tex
def hitstar():
    """a struck blow: a jagged star, long along the blow (x), short and uneven across it"""
    n = 512
    rng = np.random.default_rng(23)
    cx, cy = n * 0.47, n * 0.5
    polys = []
    for a, L, w in [(0.03, 0.51, 0.052), (math.pi + 0.06, 0.40, 0.045), (0.62, 0.30, 0.05), (-0.5, 0.36, 0.05), (1.32, 0.40, 0.042), (-1.22, 0.30, 0.046),
                    (2.2, 0.24, 0.05), (2.72, 0.32, 0.036), (-2.3, 0.33, 0.044), (-2.85, 0.2, 0.05), (1.75, 0.2, 0.05), (-1.75, 0.22, 0.045)]:
        polys.append((_spike(cx, cy, a, L * n, w * n), 1.0))
    body = poly_mask((n, n), polys)
    # splinters loose of the star, further out
    chips = []
    for a, r0, L in [(0.3, 0.3, 0.12), (-0.24, 0.36, 0.1), (2.45, 0.3, 0.09), (-2.6, 0.32, 0.1), (1.05, 0.33, 0.07), (-0.86, 0.36, 0.08)]:
        chips.append((_spike(cx + math.cos(a) * r0 * n, cy + math.sin(a) * r0 * n, a, L * n, 0.009 * n, back=0.03 * n), 1.0))
    loose = poly_mask((n, n), chips)
    x, y = grid(n)
    r = np.hypot(x - (cx / n * 2 - 1), y)
    shade = 0.72 + 0.28 * smooth(0.55, 0.05, r)
    glowy = 0.22 * np.exp(-(r / 0.42) ** 2)
    a = np.maximum(np.clip(body + loose * 0.95, 0, 1), glowy) * smooth(1.0, 0.94, np.hypot(x, y))
    return rgba(a, np.where(body > 0.02, shade, 1.0))


@tex
def crescent():
    """a sword's crescent: a hairline at the start, thickest two thirds along, torn behind"""
    n = 512
    x, y = grid(n)
    cy, edge = -0.30, 0.95
    ang = np.arctan2(y - cy, x)
    ang = np.where(ang < -math.pi / 2, ang + 2 * math.pi, ang)
    r = np.hypot(x, y - cy)
    # along: 0 at the left end (where the blow began), 1 at the right (the edge now)
    u = np.clip((math.pi * 1.02 - ang) / (math.pi * 1.04), 0, 1)
    thick = 0.40 * np.clip(u / 0.7, 0, 1) ** 1.8 * np.clip((1 - u) / 0.3, 0, 1) ** 0.7 + 0.006
    # the inner side is torn: streaks trailing along the arc, the deeper ones shorter
    rng = np.random.default_rng(9)
    depth = (edge - r) / thick
    body = smooth(edge, edge - 0.01, r) * smooth(1.0, 0.97, depth)
    tear = np.zeros_like(r)
    for _ in range(20):
        c, wd, a0 = rng.uniform(0.0, 0.95), rng.uniform(0.03, 0.1), rng.uniform(0.1, 0.62)
        tear = np.maximum(tear, np.exp(-((depth - c) / wd) ** 2) * smooth(a0, a0 + 0.22, u) * rng.uniform(0.55, 1.0))
    tear = np.maximum(tear, smooth(0.42, 0.18, depth))
    hot = np.exp(-((edge - r - 0.012) / 0.016) ** 2) * (r < edge)
    a = np.clip(body * (0.10 + 0.9 * tear) * (1 - 0.35 * np.clip(depth, 0, 1)) + hot, 0, 1)
    a *= smooth(0.0, 0.10, u) * smooth(1.0, 0.985, u)
    return rgba(a)


@tex
def crescent_l():
    """the crescent the other way: a blow from the right to the left"""
    c = crescent()
    out = Image.fromarray(np.asarray(c)[:, ::-1].copy(), "RGBA")
    out.float_rgba = c.float_rgba[:, ::-1]
    return out


@tex
def cut():
    """the line a cut leaves: a long thin lens, its far end splintered"""
    w, h = 512, 128
    main = [((6, 66), 1.0)]
    m = poly_mask((w, h), [([(4, 66), (150, 55), (330, 53), (506, 60), (340, 70), (150, 72)], 1.0),
                           ([(250, 62), (420, 34), (470, 26), (400, 48)], 1.0), ([(300, 66), (430, 86), (482, 96), (390, 78)], 1.0), ([(96, 64), (30, 84), (150, 69)], 1.0)])
    x, y = grid(w, h)
    core = np.exp(-((y + 0.0) / 0.10) ** 2) * smooth(1.0, 0.6, np.abs(x))
    a = np.maximum(m, np.clip(core * 0.8, 0, 1))
    a = np.maximum(a, 0.28 * np.exp(-(y / 0.42) ** 2) * smooth(0.98, 0.3, np.abs(x)))
    return rgba(a)


@tex
def smear():
    """a one-frame smear of motion: brush streaks, dense at the head (right), gone at the tail"""
    w, h = 512, 128
    x, y = grid(w, h)
    rng = np.random.default_rng(5)
    a = np.zeros((h, w))
    for _ in range(26):
        c, wd = rng.uniform(-0.62, 0.62), rng.uniform(0.02, 0.09)
        tail, head = rng.uniform(-0.98, 0.1), rng.uniform(0.7, 0.96) - abs(c) * 0.3
        line = np.exp(-((y - c * (1 - 0.12 * (x + 1))) / wd) ** 2) * smooth(tail, tail + 0.7, x) * smooth(head, head - 0.06, x)
        a = np.maximum(a, line * rng.uniform(0.5, 1))
    return rgba(np.clip(a, 0, 1))


@tex
def shockring():
    """a ring of force that isn't even: thick on one side, broken in places, flecks thrown off"""
    n = 512
    x, y = grid(n)
    r, th = np.hypot(x, y), np.arctan2(y, x)
    k = np.linspace(0, 1, n, endpoint=False)
    nz = periodic_noise(n, 1, 9, 31)[0]
    v = np.interp((th / (2 * math.pi)) % 1.0, k, nz)
    side = 0.5 + 0.5 * np.cos(th - 0.6)
    thick = 0.02 + 0.11 * side ** 1.6 * (0.45 + 0.55 * v)
    rim = 0.86 + 0.03 * (v - 0.5)
    band = smooth(rim, rim - 0.012, r) * smooth(rim - thick - 0.012, rim - thick, r)
    gap = smooth(0.2, 0.3, v)
    inner = 0.3 * smooth(rim - 0.32, rim - 0.02, r) * (r < rim) * (0.4 + 0.6 * side)
    a = np.clip(band * gap + inner * gap, 0, 1)
    rng = np.random.default_rng(12)
    flecks = []
    for _ in range(22):
        t = rng.uniform(0, 2 * math.pi)
        rr = rng.uniform(0.88, 0.93)
        flecks.append((_spike(n / 2 + math.cos(t) * rr * n / 2, n / 2 - math.sin(t) * rr * n / 2, -t, rng.uniform(4, 14), 1.6), 0.9))
    a = np.maximum(a, poly_mask((n, n), flecks))
    return rgba(a * smooth(1.0, 0.97, r))


@tex
def speedlines():
    """lines of force running in to a clear middle, unequal, none of them quite meeting it"""
    n = 512
    rng = np.random.default_rng(3)
    polys = []
    for i in range(34):
        t = (i + rng.uniform(-0.35, 0.35)) / 34 * 2 * math.pi
        r0, r1 = rng.uniform(0.2, 0.33), rng.uniform(0.4, 0.49)
        c, s = math.cos(t), math.sin(t)
        w = rng.uniform(0.004, 0.013) * n
        ox, oy = n / 2 + c * r1 * n, n / 2 + s * r1 * n
        polys.append(([(ox - s * w, oy + c * w), (n / 2 + c * r0 * n, n / 2 + s * r0 * n), (ox + s * w, oy - c * w), (n / 2 + c * min(0.5, r1 + 0.02) * n, n / 2 + s * min(0.5, r1 + 0.02) * n)], rng.uniform(0.6, 1)))
    x, y = grid(n)
    return rgba(poly_mask((n, n), polys) * smooth(1.0, 0.9, np.hypot(x, y)))


@tex
def tongue():
    """a drawn flame: one leaning tongue with two licks, hot inside, hollow at the root"""
    n = 256
    x, y = grid(n)
    def lick(cx, base, top, w, lean):
        v = np.clip((y - base) / (top - base), 0, 1)
        c = cx + lean * v ** 1.6 + 0.06 * np.sin(v * 7 + cx * 5)
        half = w * np.sin(np.clip(v * 0.9 + 0.12, 0, 1) * math.pi) ** 0.8 * (1 - v ** 3)
        return smooth(half + 0.015, half - 0.015, np.abs(x - c)) * ((y > base) & (y < top))
    a = np.maximum.reduce([lick(-0.05, -0.92, 0.95, 0.36, 0.28), lick(-0.38, -0.8, 0.3, 0.2, -0.16), lick(0.36, -0.84, 0.46, 0.2, 0.2)])
    hot = np.maximum(lick(-0.03, -0.88, 0.42, 0.19, 0.12), lick(0.3, -0.8, 0.02, 0.09, 0.08))
    a, hot = a * smooth(-0.92, -0.5, y), hot * smooth(-0.9, -0.55, y)
    return rgba(np.clip(a * 0.92 + hot * 0.08, 0, 1), np.clip(0.66 * a + 0.34 * hot + (1 - a), 0, 1))


@tex
def puff():
    """a drawn puff of smoke: a lumpy cloud, lit from above in two tones, wisps breaking off it"""
    n = 256
    x, y = grid(n)
    lobes = [(-0.30, -0.16, 0.40), (0.28, -0.18, 0.42), (0.0, 0.16, 0.50), (-0.46, 0.14, 0.27), (0.46, 0.20, 0.30), (0.02, -0.42, 0.32)]
    wob = (noise(n, 5, 44) - 0.5) * 0.22
    field = np.min([np.hypot(x - cx, y - cy) - rr for cx, cy, rr in lobes], axis=0) + wob
    a = smooth(0.03, -0.03, field)
    # two tones: the light one the same cloud moved up and to the left
    up = np.min([np.hypot(x - cx + 0.10, y - cy - 0.15) - rr * 0.92 for cx, cy, rr in lobes], axis=0) + np.roll(wob, 12, axis=0)
    lit = smooth(0.02, -0.04, up)
    low = smooth(-0.15, -0.55, y + wob)
    hole = smooth(0.12, 0.2, noise(n, 6, 91) + 0.62 * smooth(0.95, 0.35, np.hypot(x, y)))
    return rgba(a * hole, np.clip(0.52 + 0.48 * lit - 0.16 * low + (1 - a), 0, 1))


@tex
def fissure():
    """the floor split open: wedges of black that narrow as they run out, uneven, forked"""
    n = 512
    rng = np.random.default_rng(77)
    polys = []
    def run(x0, y0, ang, length, w, depth):
        steps = max(3, int(length / 26))
        px, py, a = x0, y0, ang
        left, right = [], []
        for i in range(steps + 1):
            k = 1 - i / steps
            ww = w * k ** 0.8 * rng.uniform(0.7, 1.15)
            left.append((px - math.sin(a) * ww, py + math.cos(a) * ww))
            right.append((px + math.sin(a) * ww, py - math.cos(a) * ww))
            if depth > 0 and i in (steps // 2, steps * 3 // 4) and rng.random() < 0.85:
                run(px, py, a + rng.choice([-1, 1]) * rng.uniform(0.5, 1.0), length * rng.uniform(0.28, 0.45), w * 0.5 * k, depth - 1)
            st = length / steps
            a += rng.uniform(-0.42, 0.42)
            a += (ang - a) * 0.35
            px, py = px + math.cos(a) * st, py + math.sin(a) * st
        polys.append((left + right[::-1], 1.0))
    for i, L in enumerate([0.45, 0.3, 0.42, 0.26, 0.46, 0.33, 0.24]):
        run(n / 2, n / 2, i / 7 * 2 * math.pi + rng.uniform(-0.25, 0.25), L * n, rng.uniform(7, 12), 2)
    m = poly_mask((n, n), polys)
    x, y = grid(n)
    return rgba(np.clip(m, 0, 1) * smooth(1.0, 0.93, np.hypot(x, y)))


@tex
def star4():
    """a four-point star with hollow sides: Orbit's own"""
    n = 256
    x, y = grid(n)
    ax, ay = np.abs(x), np.abs(y)
    d = (ax / 0.72) ** 0.56 + (ay / 0.96) ** 0.56
    body = smooth(1.03, 0.97, d)
    facet = 0.7 + 0.3 * ((x > 0) ^ (y > 0))
    hot = smooth(0.62, 0.3, d)
    a = np.maximum(body, 0.3 * np.exp(-(np.hypot(x, y) / 0.42) ** 2))
    return rgba(a * smooth(1.0, 0.97, np.maximum(ax, ay)), np.where(body > 0.02, np.clip(facet + hot, 0, 1), 1.0))


@tex
def hexplate():
    """one plate of a guard: a hexagon, a bright rim, two chipped corners"""
    n = 256
    x, y = grid(n)
    d = np.maximum(np.abs(y), np.maximum(np.abs(0.866 * x + 0.5 * y), np.abs(0.866 * x - 0.5 * y)))
    shape = smooth(0.86, 0.84, d)
    rim = smooth(0.74, 0.77, d) * shape
    inner = np.exp(-((d - 0.56) / 0.018) ** 2) * 0.6 * shape
    chip = smooth(0.0, 0.02, 1.27 - (x + y * 1.1)) * smooth(0.0, 0.02, 1.22 + (x * 0.9 + y * 0.75))
    a = np.clip(rim + inner + shape * (0.12 + 0.18 * smooth(-0.8, 0.8, y + x)), 0, 1)
    return rgba(a * chip)


@tex
def claws():
    """three rakes side by side, each a thin blade of light, the middle one longest"""
    n = 256
    polys = []
    for off, L, w in [(-0.24, 0.36, 0.026), (0.0, 0.46, 0.034), (0.23, 0.33, 0.024)]:
        pts = []
        for side in (1, -1):
            row = []
            for i in range(13):
                t = i / 12
                bend = 0.10 * math.sin(t * math.pi)
                wd = w * math.sin(min(1, t * 1.25) * math.pi * 0.5) * (1 - t ** 4) * side
                row.append((n * (0.5 + (t - 0.5) * 2 * L), n * (0.5 + off - bend + wd + (t - 0.5) * 0.08)))
            pts += row if side == 1 else row[::-1]
        polys.append((pts, 1.0))
    m = poly_mask((n, n), polys)
    return rgba(np.clip(m + blurf(m, 5) * 0.3, 0, 1))


# ── the pieces of a big blow (client/FxPieces) ───────────────────────────────


@tex
def ringdash():
    """a ring that is many short strokes: thin dashes on uneven tracks, sweeping round, each a lens"""
    n = 512
    rng = np.random.default_rng(41)
    polys = []
    tracks = [(0.60, 0.7, 0.4), (0.69, 0.9, 0.55), (0.76, 1.1, 0.75), (0.81, 1.5, 0.9), (0.85, 1.1, 1.0), (0.882, 2.3, 1.0), (0.912, 1.3, 1.0), (0.938, 2.0, 1.0), (0.962, 1.1, 0.9)]
    for r, w, lvl in tracks:
        a = rng.uniform(0, 1)
        end = a + 2 * math.pi
        while a < end - 0.1:
            arc = rng.uniform(0.16, 0.85) * (0.7 + 0.5 * r)
            arc = min(arc, end - a)
            drift = rng.uniform(-0.004, 0.022)  # (each runs a little outward as it goes round)
            r0 = r + rng.uniform(-0.012, 0.012)
            wd = w * rng.uniform(0.55, 1.35)
            left, right = [], []
            m = 14
            for i in range(m + 1):
                t = i / m
                an = a + arc * t
                rr = (r0 + drift * t) * n / 2
                half = wd * (math.sin(math.pi * min(1, t ** 0.7)) ** 0.8) * 0.5 + 0.12
                left.append((n / 2 + math.cos(an) * (rr + half), n / 2 + math.sin(an) * (rr + half)))
                right.append((n / 2 + math.cos(an) * (rr - half), n / 2 + math.sin(an) * (rr - half)))
            if rng.random() < 0.86:
                polys.append((left + right[::-1], lvl))
            a += arc + rng.uniform(0.06, 0.6) * (1.9 - 1.5 * r)
    m = poly_mask((n, n), polys, 4)
    return rgba(np.clip(m * 1.25, 0, 1))


@tex
def ringthin():
    """the same ring standing up behind a body: three broken strokes near its edge and no more"""
    n = 512
    rng = np.random.default_rng(17)
    polys = []
    for r, w in [(0.80, 1.5), (0.885, 2.6), (0.945, 1.7)]:
        a = rng.uniform(0, 6)
        end = a + 2 * math.pi
        while a < end - 0.15:
            arc = min(rng.uniform(0.3, 1.5), end - a)
            left, right = [], []
            for i in range(25):
                t = i / 24
                an = a + arc * t
                rr = (r + 0.012 * t) * n / 2
                half = w * math.sin(math.pi * t) ** 0.7 * 0.5 + 0.1
                left.append((n / 2 + math.cos(an) * (rr + half), n / 2 + math.sin(an) * (rr + half)))
                right.append((n / 2 + math.cos(an) * (rr - half), n / 2 + math.sin(an) * (rr - half)))
            polys.append((left + right[::-1], rng.uniform(0.6, 1.0)))
            a += arc + rng.uniform(0.08, 0.7)
    return rgba(np.clip(poly_mask((n, n), polys, 4) * 1.2, 0, 1))


@tex
def needles():
    """the light of a blow: a small core and long thin rays of uneven length, none two alike"""
    n = 512
    rng = np.random.default_rng(12)
    c = n / 2
    polys = []
    count = 30
    lens = [1.0, 0.42, 0.7, 0.33, 0.86, 0.5, 0.95, 0.36, 0.6]
    for i in range(count):
        a = (i + rng.uniform(-0.36, 0.36)) / count * 2 * math.pi
        L = lens[i % len(lens)] * rng.uniform(0.82, 1.0) * (n / 2 - 6)
        w = (0.45 + 0.55 * (L / (n / 2))) * rng.uniform(0.7, 1.25)
        dx, dy = math.cos(a), math.sin(a)
        b, t = L * rng.uniform(0.03, 0.09), L * 0.42
        polys.append(([(c + dx * b, c + dy * b), (c + dx * t - dy * w, c + dy * t + dx * w), (c + dx * L, c + dy * L), (c + dx * t + dy * w, c + dy * t - dx * w)], 1.0))
        polys.append(([(c - dy * w * 1.4, c + dx * w * 1.4), (c + dx * t, c + dy * t), (c + dy * w * 1.4, c - dx * w * 1.4)], 1.0))
    x, y = grid(n)
    r = np.hypot(x, y)
    m = poly_mask((n, n), polys, 4) * (1 - 0.35 * r)
    halo = 0.95 * np.exp(-(r / 0.075) ** 2) + 0.25 * np.exp(-(r / 0.17) ** 2)
    return rgba(np.clip(m + halo + blurf(m, 4) * 0.2, 0, 1) * smooth(1.0, 0.97, r))


@tex
def shafts():
    """dim beams of light standing out of a blow: wide apart, soft at the edges, gone at the top"""
    n = 256
    rng = np.random.default_rng(8)
    x, y = grid(n)
    r = np.hypot(x, y)
    an = np.arctan2(x, y)  # (0: straight up)
    a = np.zeros((n, n))
    for i, k in enumerate([-1.42, -1.17, -0.93, -0.66, -0.42, -0.2, 0.05, 0.27, 0.5, 0.79, 1.02, 1.3]):
        w = rng.uniform(0.014, 0.034)
        L = rng.uniform(0.62, 1.0)
        d = an - k - rng.uniform(-0.05, 0.05)
        a += np.exp(-(d / w) ** 2) * np.clip(1 - r / L, 0, 1) ** 0.8 * rng.uniform(0.55, 1.0)
    return rgba(np.clip(a * smooth(0.07, 0.24, r), 0, 1) * smooth(1.0, 0.95, r))


@tex
def molten():
    """the floor where a blow went in: broken into cells with heat between them, white to the middle"""
    n = 512
    rng = np.random.default_rng(5)
    pts = []
    for ring, cnt in [(0.14, 5), (0.32, 9), (0.52, 13), (0.74, 17), (0.97, 22)]:
        for i in range(cnt):
            a = (i + rng.uniform(-0.38, 0.38)) / cnt * 2 * math.pi
            rr = ring + rng.uniform(-0.06, 0.06)
            pts.append((math.cos(a) * rr, math.sin(a) * rr))
    pts = np.array(pts)
    x, y = grid(n)
    wob = (noise(n, 14, 3) - 0.5) * 0.05
    d = np.sqrt((x[..., None] + wob[..., None] - pts[:, 0]) ** 2 + (y[..., None] - wob[..., None] - pts[:, 1]) ** 2)
    d.sort(axis=2)
    gap = d[..., 1] - d[..., 0]
    r = np.hypot(x, y) + (noise(n, 5, 9) - 0.5) * 0.22
    width = 0.012 + 0.10 * np.clip(1 - r / 0.75, 0, 1) ** 1.6
    line = smooth(1.25, 0.55, gap / width)
    soft = np.exp(-gap / (width * 3.2)) * 0.45
    pool = np.exp(-(np.clip(r, 0, 9) / 0.24) ** 2)
    fall = smooth(0.98, 0.45, r)
    a = np.clip(line * fall + soft * fall * smooth(0.9, 0.2, r) + pool * 0.9, 0, 1) * smooth(1.0, 0.94, np.hypot(x, y))
    heat = np.clip(0.35 + 0.65 * smooth(0.75, 0.1, r) * (0.55 + 0.45 * line), 0, 1)
    return rgba(a, heat)


@tex
def spray():
    """a fan of sparks caught in one frame: hundreds of short needles thrown up and out"""
    n = 512
    rng = np.random.default_rng(31)
    polys = []
    for i in range(230):
        a = rng.normal(0, 0.62)
        a = max(-1.45, min(1.45, a))
        r0 = 0.1 + 0.82 * rng.random() ** 0.75 * (1 - 0.18 * abs(a))
        L = (0.035 + 0.1 * rng.random()) * (0.6 + r0)
        top = 0.97 if abs(a) < 0.5 else 0.49 / max(0.2, math.sin(abs(a))) / 0.95 * 0.97
        if r0 + L > top:
            r0 = rng.uniform(0.15, 0.7) * top
        w = rng.uniform(0.7, 1.7)
        dx, dy = math.sin(a), -math.cos(a)
        ax, ay = n / 2 + dx * r0 * n * 0.95, n - 8 + dy * r0 * n * 0.95
        bx, by = ax + dx * L * n, ay + dy * L * n
        mx, my = ax + (bx - ax) * 0.68, ay + (by - ay) * 0.68
        polys.append(([(ax, ay), (mx - dy * w, my + dx * w), (bx, by), (mx + dy * w, my - dx * w)], rng.uniform(0.6, 1.0)))
    m = poly_mask((n, n), polys, 4)
    x, y = grid(n)
    edge = smooth(1.0, 0.95, np.abs(x)) * smooth(1.0, 0.95, np.abs(y))
    return rgba(np.clip(m * 1.2, 0, 1) * edge)



@tex
def shardbed():
    """what lies all over the floor round a big blow: four heaps of broken pieces seen from the side,
    no two alike, chunky and at all angles, each piece with a lit face, a dark one and a hot edge"""
    from PIL import ImageDraw
    W, H, k = 256, 128, 6
    al, gr = np.zeros((H * 2, W * 2)), np.zeros((H * 2, W * 2))
    for f in range(4):
        rng = np.random.default_rng(300 + f * 7)
        A, G = Image.new("L", (W * k, H * k), 0), Image.new("L", (W * k, H * k), 0)
        da, dg = ImageDraw.Draw(A), ImageDraw.Draw(G)
        peak = rng.uniform(-0.35, 0.35)
        pieces = []
        for i in range(25):
            u = float(np.clip(rng.normal(peak * 0.5, 0.42), -0.93, 0.93))
            heap = max(0.12, 1 - (abs(u - peak) / 1.15) ** 1.2)
            depth = rng.random()  # (0 far, 1 near)
            tall = heap * rng.uniform(0.28, 0.8) * (1.05 - depth * 0.55)
            pieces.append((depth, u, tall, rng.uniform(0.32, 0.85), (u - peak) * 0.95 + rng.uniform(-0.45, 0.45), rng.random(), rng.uniform(0.15, 0.6)))
        for _ in range(11):  # (crumbs that lie clear of the heap)
            pieces.append((1.0, rng.uniform(-0.97, 0.97), rng.uniform(0.06, 0.14), rng.uniform(0.7, 1.3), rng.uniform(-1.2, 1.2), rng.random(), 0.5))
        pieces.sort()
        for depth, u, tall, wide, lean, r, blunt in pieces:
            bx, by = (0.5 + u * 0.46) * W * k, (0.70 + depth * 0.24) * H * k
            L = tall * H * k
            w = L * wide * 0.42
            ux, uy, px, py = math.sin(lean), -math.cos(lean), math.cos(lean), math.sin(lean)
            def P(a, b):
                return (bx + ux * L * a + px * w * b, by + uy * L * a + py * w * b)
            # (a broken block: a slanting top, never a blade of grass)
            tl, tr = P(1.0, -0.12 - blunt * 0.35), P(1.0 - 0.42 * blunt, 0.25 + blunt * 0.5)
            l, rr, foot = P(0.32, -1.0), P(0.26, 1.0), P(-0.12, 0.05)
            ridge, crest = P(0.3, (r - 0.5) * 0.8), P(0.8, 0.02)
            lit = 235 if r < 0.45 else 185 if r < 0.8 else 140
            for poly, c in (([foot, l, tl, crest, ridge], lit), ([foot, ridge, crest, tr, rr], 58 + int(50 * r)), ([tl, crest, tr], min(255, lit + 20))):
                da.polygon(poly, fill=255)
                dg.polygon(poly, fill=int(c))
            dg.line([ridge, crest, tl], fill=255, width=2 * k // 2)
        a = np.asarray(A.resize((W, H), Image.LANCZOS), dtype=np.float64) / 255
        g = np.asarray(G.resize((W, H), Image.LANCZOS), dtype=np.float64) / 255
        x, y = grid(W, H)
        g = np.clip(g * (0.85 + 0.4 * smooth(0.0, -0.8, y)), 0, 1)  # (the heat comes from below)
        a = np.clip(a, 0, 1) * smooth(0.99, 0.95, np.abs(x)) * smooth(0.99, 0.94, np.abs(y))
        r0, c0 = (f // 2) * H, (f % 2) * W
        al[r0:r0 + H, c0:c0 + W], gr[r0:r0 + H, c0:c0 + W] = a, g
    return rgba(al, gr)


@tex
def feather():
    """one feather of light: a bright quill, barbs that part here and there, a soft edge"""
    W, H = 128, 256
    x, y = grid(W, H)
    t = (y + 0.92) / 1.86  # (0 at the quill's foot, 1 at the tip)
    mid = 0.16 * np.sin(np.clip(t, 0, 1) * 2.4) - 0.06
    wide = np.where((t > 0.14) & (t < 1), 0.62 * np.clip((t - 0.14) / 0.3, 0, 1) ** 0.6 * np.clip((1 - t) / 0.5, 0, 1) ** 0.7, 0)
    d = x - mid
    side = np.where(d < 0, 1.0, 0.82)
    inside = smooth(1.0, 0.86, np.abs(d) / np.maximum(1e-4, wide * side))
    inside = np.where(wide > 0.01, inside, 0)
    run = t * 1.0 - np.abs(d) * 0.62  # (the barbs climb outward from the quill)
    barbs = 0.72 + 0.28 * np.sin(run * 128)
    part = np.ones_like(x)
    for at, s, w in ((0.30, -1, 0.016), (0.46, 1, 0.02), (0.61, -1, 0.02), (0.72, 1, 0.014)):
        part *= 1 - smooth(w, w * 0.3, np.abs(run - at)) * (np.sign(d) == s) * smooth(0.05, 0.3, np.abs(d))
    quill = smooth(0.045, 0.012, np.abs(d)) * smooth(0.0, 0.05, t) * smooth(1.0, 0.86, t)
    a = np.clip(inside * barbs * part, 0, 1)
    halo = blurf(a, 7) * 0.45
    a = np.clip(np.maximum(np.maximum(a, halo), quill), 0, 1) * smooth(1, 0.94, np.abs(y)) * smooth(1, 0.94, np.abs(x))
    g = np.clip(0.62 + 0.38 * np.exp(-(np.abs(d) / 0.16) ** 2) + quill, 0, 1)
    return rgba(a, g)


@tex
def focus():
    """the lines of an impact frame: thick at the edge, running in to where the blow lands"""
    n = 512
    rng = np.random.default_rng(63)
    c = n / 2
    polys = []
    a = 0.0
    while a < 2 * math.pi:
        w = rng.choice([0.004, 0.007, 0.012, 0.02, 0.03], p=[0.3, 0.27, 0.22, 0.14, 0.07])
        r0 = rng.uniform(0.2, 0.62)
        cs, sn = math.cos(a), math.sin(a)
        far = n * 0.75
        half = w * far
        polys.append(([(c + cs * r0 * c, c + sn * r0 * c), (c + cs * far - sn * half, c + sn * far + cs * half), (c + cs * far + sn * half, c + sn * far - cs * half)], 1.0))
        a += w * 2 + rng.uniform(0.012, 0.1)
    return rgba(np.clip(poly_mask((n, n), polys, 4), 0, 1))


def contact_sheet(names):
    cell, pad = 200, 14
    cols = 6
    rows = (len(names) + cols - 1) // cols
    W, H = cols * (cell + pad) + pad, rows * (cell + pad + 18) + pad
    out = Image.new("RGB", (W, H), (18, 18, 24))
    d = ImageDraw.Draw(out)
    tints = [(255, 170, 80), (120, 200, 255), (255, 240, 200), (180, 120, 255), (140, 255, 160), (255, 110, 110)]
    for i, name in enumerate(names):
        img = Image.open(os.path.join(OUT, name + ".png")).convert("RGBA")
        img.thumbnail((cell, cell))
        tint = tints[i % len(tints)]
        arr = np.asarray(img, dtype=np.float64) / 255
        rgb = arr[:, :, :3] * np.array(tint) / 255
        a = arr[:, :, 3:]
        bg = np.full_like(rgb, 18 / 255)
        comp = Image.fromarray((np.clip(bg * (1 - a) + rgb * a + rgb * a * 0.35, 0, 1) * 255).astype(np.uint8), "RGB")
        x = pad + (i % cols) * (cell + pad)
        y = pad + (i // cols) * (cell + pad + 18)
        out.paste(comp, (x + (cell - comp.size[0]) // 2, y + (cell - comp.size[1]) // 2))
        d.text((x, y + cell + 2), name, fill=(220, 220, 230))
    os.makedirs(SHOTS, exist_ok=True)
    path = os.path.join(SHOTS, "textures_sheet.png")
    out.save(path)
    print("contact sheet:", path)


# ── the OpenCV finishing pass (--cv) ─────────────────────────────────────────────────────
TILES_U = {"beam_energy"}                       # played with TextureMode.Wrap along U
ALONG_U = {"beam_energy", "trail", "slash_trail", "lightning"}  # Beams/Trails: U runs end to end, keep it
DECALS = ["crack", "scorch", "magic_circle", "glyph_ring", "hex", "web"]
EDGE_FADE = 6                                   # px


def _cv2():
    try:
        import cv2
        return cv2
    except ImportError:
        sys.exit("--cv needs OpenCV: run tools/blender/setup_tools.sh and use the Blender venv's python")


def band_runs(img):
    """banding, as the run of one grey level along a row in the faint tail (alpha 1-48), in
    pixels (95th percentile): rounded tails sit on one level for many pixels and show as rings
    once scaled up and brightened, dithered ones change every pixel or two"""
    a = np.asarray(img)[:, :, 3].astype(np.int16)
    runs = []
    for row in a:
        tail = (row >= 1) & (row <= 48)
        if tail.sum() < 8:
            continue
        same = np.concatenate([[False], (row[1:] == row[:-1]) & tail[1:] & tail[:-1]])
        n = 0
        for flag, t in zip(same, tail):
            if flag:
                n += 1
            elif n:
                runs.append(n + 1)
                n = 0
            if not t:
                n = 0
        if n:
            runs.append(n + 1)
    return float(np.percentile(runs, 95)) if runs else 0.0


def cells(img):
    w, h = img.size
    if getattr(img, "flipbook", False):
        s = w // 4
        return [(x * s, y * s, s, s) for y in range(4) for x in range(4)]
    return [(0, 0, w, h)]


def edge_alpha(arr, boxes, skip_x=False):
    m = 0
    for x, y, w, h in boxes:
        a = arr[y:y + h, x:x + w, 3]
        sides = [a[0, :], a[-1, :]] + ([] if skip_x else [a[:, 0], a[:, -1]])
        m = max(m, max(int(s.max()) for s in sides))
    return m


def seam_score(arr):
    """the jump across the U wrap against the usual neighbour-to-neighbour change (1 = invisible)"""
    a = arr.astype(np.float64)
    wrap = np.abs(a[:, 0] - a[:, -1]).mean()
    inner = np.abs(np.diff(a, axis=1)).mean()
    return float(wrap / max(1e-6, inner))


def fade_edges(arr, boxes, px=EDGE_FADE, skip_x=False):
    """multiply alpha by a smooth ramp over the last px pixels of each cell"""
    out = arr.copy()
    for x, y, w, h in boxes:
        yy = np.minimum(np.arange(h), np.arange(h)[::-1])[:, None]
        xx = np.minimum(np.arange(w), np.arange(w)[::-1])[None, :]
        ry = np.clip((yy + 0.5) / px, 0, 1)
        rx = np.ones_like(xx, dtype=np.float64) if skip_x else np.clip((xx + 0.5) / px, 0, 1)
        r = np.minimum(ry, rx)
        r = r * r * (3 - 2 * r)
        sub = out[y:y + h, x:x + w, 3].astype(np.float64) * r
        out[y:y + h, x:x + w, 3] = np.round(sub).astype(np.uint8)
    return out


def make_seamless_u(arr):
    """blend with the picture turned half a width, across the wrap: the wrap then joins two
    neighbouring columns of the original"""
    a = arr.astype(np.float64)
    w = a.shape[1]
    rolled = np.roll(a, w // 2, axis=1)
    x = np.arange(w)
    m = np.clip(1 - np.minimum(x, w - 1 - x) / (w * 0.22), 0, 1)  # 1 at the wrap, 0 inside
    m = (m * m * (3 - 2 * m))[None, :, None]
    return np.clip(a * (1 - m) + rolled * m + 0.5, 0, 255).astype(np.uint8)


def normal_from_height(arr, strength=6.0, blur=1.2):
    """a tangent-space normal map (OpenGL, Y+) from the alpha as height"""
    cv2 = _cv2()
    hgt = cv2.GaussianBlur(arr[:, :, 3].astype(np.float32) / 255, (0, 0), blur)
    gx = cv2.Sobel(hgt, cv2.CV_32F, 1, 0, ksize=3)
    gy = cv2.Sobel(hgt, cv2.CV_32F, 0, 1, ksize=3)
    n = np.dstack([-gx * strength, gy * strength, np.ones_like(hgt)])  # image y runs down: flip for Y+
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    rgb = ((n * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8)
    return Image.fromarray(rgb, "RGB")


def cv_pass(name, img):
    """the finishing pass on one texture: (image, report)"""
    arr = np.array(img)
    boxes = cells(img)
    tiles = name in TILES_U
    along = name in ALONG_U
    rep = {"edge_before": edge_alpha(arr, boxes, skip_x=along)}
    if rep["edge_before"] > 2:
        arr = fade_edges(arr, boxes, skip_x=along)
    rep["edge_after"] = edge_alpha(arr, boxes, skip_x=along)
    if tiles:
        rep["seam_before"] = round(seam_score(arr), 2)
        if rep["seam_before"] > 1.5:
            arr = make_seamless_u(arr)
        rep["seam_after"] = round(seam_score(arr), 2)
    out = Image.fromarray(arr, "RGBA")
    if name in DECALS:
        rep["normal"] = normal_from_height(arr)
    return out, rep


def build(name, cv):
    global CV
    CV = cv
    return T[name]()


def compare(names, out_dir):
    """before (rounded, as shipped) and after (--cv) for every texture: a table and a sheet"""
    cv2 = _cv2()
    rows, pics = [], []
    for name in names:
        before = build(name, False)
        b_band = band_runs(before)
        after = build(name, True)
        a_band = band_runs(after)
        after, rep = cv_pass(name, after)
        b_arr = np.array(before)
        rows.append((name, b_band, a_band, rep))
        if name in ("glow", "ember", "fire", "magic_circle", "crack"):
            pics.append((name, b_arr, np.array(after), rep))
    print(f"{'texture':13s} {'band px before':>14s} {'after':>6s}  {'edge before':>11s} {'after':>6s}  {'seam before':>11s} {'after':>6s}  normal")
    for name, bb, ab, rep in rows:
        sb = f"{rep['seam_before']:11.2f} {rep['seam_after']:6.2f}" if "seam_before" in rep else f"{'-':>11s} {'-':>6s}"
        print(f"{name:13s} {bb:14.1f} {ab:6.1f}  {rep['edge_before']:11d} {rep['edge_after']:6d}  {sb}  {'yes' if 'normal' in rep else ''}")
    # the sheet: each picture before | after, shown the way the faults show in game
    tiles = []
    for name, b, a, rep in pics:
        for tag, arr in (("before", b), ("after", a)):
            if name == "beam_energy":  # tiled three times: the seam shows at the joins
                view = np.tile(arr, (1, 3, 1))
                shown = view[:, :, 3]
            elif name in ("glow", "ember"):  # the faint tail, levels stretched 6x (what bloom does)
                shown = np.clip(arr[:, :, 3].astype(np.float64) * 6, 0, 255).astype(np.uint8)
                shown = cv2.resize(shown, (512, 512), interpolation=cv2.INTER_NEAREST)
            elif name in ("smoke", "explosion"):  # alpha, cell borders visible
                shown = arr[:, :, 3]
            else:
                shown = arr[:, :, 3]
            g = cv2.cvtColor(shown, cv2.COLOR_GRAY2BGR)
            tiles.append((g, f"{name} {tag}"))
            if tag == "after" and "normal" in rep:
                tiles.append((cv2.cvtColor(np.array(rep["normal"]), cv2.COLOR_RGB2BGR), f"{name} normal map (new)"))
    sys.path.insert(0, os.path.join(os.path.dirname(HERE), "blender"))
    import contact_sheet as cs
    sheet_img = cs.sheet([t[0] for t in tiles], [t[1] for t in tiles], cols=4, cell_w=300,
                         title="tools/vfx --cv: before | after (glow tails x6, beam tiled 3x, alpha shown)")
    os.makedirs(out_dir, exist_ok=True)
    path = os.path.join(out_dir, "cv_before_after.jpg")
    cs.save(sheet_img, path, 900 * 1024)
    print("before/after sheet:", path)
    return rows


def main():
    global OUT
    argv = sys.argv[1:]
    if "--out" in argv:
        i = argv.index("--out")
        OUT = argv[i + 1]
        argv = argv[:i] + argv[i + 2:]
    args = [a for a in argv if not a.startswith("--")]
    names = args or list(T.keys())
    cv = "--cv" in argv
    os.makedirs(OUT, exist_ok=True)
    for name in names:
        if name not in T:
            sys.exit(f"no texture called {name}: {', '.join(T)}")
        if cv:
            _cv2()
        img = build(name, cv)
        note = ""
        if cv:
            img, rep = cv_pass(name, img)
            if "normal" in rep:
                os.makedirs(os.path.join(OUT, "normals"), exist_ok=True)
                rep["normal"].save(os.path.join(OUT, "normals", name + "_normal.png"), optimize=True)
                note += "  + normals/" + name + "_normal.png"
            if rep["edge_before"] != rep["edge_after"]:
                note += f"  edge {rep['edge_before']}->{rep['edge_after']}"
            if "seam_before" in rep and rep["seam_before"] != rep["seam_after"]:
                note += f"  seam {rep['seam_before']}->{rep['seam_after']}"
        path = os.path.join(OUT, name + ".png")
        img.save(path, optimize=True)
        print(f"{name:13s} {img.size[0]}x{img.size[1]}  {os.path.getsize(path) // 1024} KB{note}")
    if "--sheet" in argv:
        contact_sheet(list(T.keys()))
    if "--compare" in argv:
        compare(names, SHOTS)


if __name__ == "__main__":
    main()
