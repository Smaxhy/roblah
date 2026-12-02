#!/usr/bin/env python3
"""
DRAW THE CUTSCENES' CONTACT SHEET (tools/vfx/cine_sheet.luau): four keyframes of each.

    lune run tools/vfx/cine_sheet.luau && python3 tools/vfx/render_cine.py
    -> tools/vfx/shots/cine_sheet.png   (a row a cutscene, four moments across)

A small offline renderer, not Roblox's: every part is a lit, flat-shaded solid (boxes; balls;
cylinders as prisms round their X axis, as Roblox's are), clipped at the near plane and drawn
far to near from the cutscene's own camera (its CFrame and vertical field of view); Neon glows,
the city has its fog. Over it, the screen as the cutscene had it at that moment: the grade
(saturation, contrast, brightness, tint), a whip pan's blur, the vignette, a flash, the
letterbox, the title card in its style (slam, soft, banner, badge, versus) and the skip hint.
Good for judging framing, timing and the cards; particles and lights aren't drawn.

Fonts: Oswald (the game's display face) if CINE_FONTS names a folder holding Oswald-VF.ttf,
else DejaVu Sans Bold, else PIL's own.
"""

import json, math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
SHOTS = os.path.join(HERE, "shots")
W, H = 480, 270
K = W / 1280  # the GUI was laid out for a 1280 x 720 screen
NEAR = 0.15
LIGHT = np.array([-0.35, 0.85, 0.4])
LIGHT = LIGHT / np.linalg.norm(LIGHT)

_fonts = {}


def font(size, display=True):
    size = max(6, int(size))
    key = (size, display)
    if key in _fonts:
        return _fonts[key]
    f = None
    folder = os.environ.get("CINE_FONTS")
    if display and folder and os.path.exists(os.path.join(folder, "Oswald-VF.ttf")):
        try:
            f = ImageFont.truetype(os.path.join(folder, "Oswald-VF.ttf"), size)
            try:
                f.set_variation_by_name("Bold")
            except Exception:
                pass
        except Exception:
            f = None
    if f is None:
        for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if display else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
                  "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"):
            if os.path.exists(p):
                f = ImageFont.truetype(p, size)
                break
    if f is None:
        f = ImageFont.load_default()
    _fonts[key] = f
    return f


class Cam:
    def __init__(self, comps, fov):
        self.pos = np.array(comps[0:3], float)
        r = np.array(comps[3:12], float).reshape(3, 3)
        self.right, self.up, self.back = r[:, 0], r[:, 1], r[:, 2]
        self.focal = (H / 2) / math.tan(math.radians(fov) / 2)

    def to_cam(self, p):
        d = p - self.pos
        return np.array([d @ self.right, d @ self.up, -(d @ self.back)])

    def screen(self, c):
        return (W / 2 + c[0] / c[2] * self.focal, H / 2 - c[1] / c[2] * self.focal)


def clip_near(poly):
    out = []
    n = len(poly)
    for i in range(n):
        a, b = poly[i], poly[(i + 1) % n]
        ina, inb = a[2] >= NEAR, b[2] >= NEAR
        if ina:
            out.append(a)
        if ina != inb:
            t = (NEAR - a[2]) / (b[2] - a[2])
            out.append(a + (b - a) * t)
    return out


def faces_of(pt):
    """(world-space polygon, world normal) pairs for one part"""
    pos = np.array(pt["cf"][0:3], float)
    rot = np.array(pt["cf"][3:12], float).reshape(3, 3)
    sx, sy, sz = pt["size"]
    shape = pt["shape"]
    out = []
    if shape == "Cylinder":
        r = min(sy, sz) / 2
        n = 14
        ring = [(math.cos(a) * r, math.sin(a) * r) for a in np.linspace(0, 2 * math.pi, n, endpoint=False)]
        for s in (-1, 1):
            poly = [pos + rot @ np.array([s * sx / 2, y, z]) for y, z in ring]
            out.append((poly, rot @ np.array([s, 0, 0])))
        if sx > 0.15:
            for i in range(n):
                y0, z0 = ring[i]
                y1, z1 = ring[(i + 1) % n]
                poly = [pos + rot @ np.array([x, y, z]) for x, y, z in ((-sx / 2, y0, z0), (sx / 2, y0, z0), (sx / 2, y1, z1), (-sx / 2, y1, z1))]
                mid = np.array([0, (y0 + y1) / 2, (z0 + z1) / 2])
                out.append((poly, rot @ (mid / (np.linalg.norm(mid) + 1e-9))))
        return out
    hx, hy, hz = sx / 2, sy / 2, sz / 2
    corners = {}
    for a in (-1, 1):
        for b in (-1, 1):
            for c in (-1, 1):
                corners[(a, b, c)] = pos + rot @ np.array([a * hx, b * hy, c * hz])
    quads = [
        ((1, 0, 0), [(1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1)]),
        ((-1, 0, 0), [(-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)]),
        ((0, 1, 0), [(-1, 1, -1), (-1, 1, 1), (1, 1, 1), (1, 1, -1)]),
        ((0, -1, 0), [(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)]),
        ((0, 0, 1), [(-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]),
        ((0, 0, -1), [(-1, -1, -1), (-1, 1, -1), (1, 1, -1), (1, -1, -1)]),
    ]
    for n, keys in quads:
        out.append(([corners[k] for k in keys], rot @ np.array(n, float)))
    return out


def sky(place):
    y = np.linspace(0, 1, H)[:, None, None]
    if place == "room":
        top, bot = np.array([0.03, 0.035, 0.06]), np.array([0.07, 0.08, 0.12])
    else:
        top, bot = np.array([0.08, 0.10, 0.20]), np.array([0.55, 0.38, 0.32])
    img = top * (1 - y) + bot * y
    return np.repeat(img, W, axis=1)


def render3d(shot):
    cam = Cam(shot["cam"], shot["fov"])
    place = shot["place"]
    base = Image.fromarray((np.clip(sky(place), 0, 1) * 255).astype(np.uint8)).convert("RGBA")
    glow = Image.new("RGB", (W, H), (0, 0, 0))
    gdraw = ImageDraw.Draw(glow)
    items = []
    fog = np.array([0.42, 0.33, 0.33]) if place != "room" else np.array([0.04, 0.045, 0.07])
    ambient = 0.5 if place != "room" else 0.42
    for pt in shot["parts"]:
        col = np.array(pt["color"], float)
        alpha = 1 - pt["t"]
        neon = pt["mat"] == "Neon"
        if pt["shape"] == "Ball":
            c = cam.to_cam(np.array(pt["cf"][0:3], float))
            if c[2] < NEAR:
                continue
            rad = max(pt["size"]) / 2 / c[2] * cam.focal
            sx, sy = cam.screen(c)
            items.append((c[2], "ball", (sx, sy, rad), col, alpha, neon))
            continue
        for poly, normal in faces_of(pt):
            cpoly = [cam.to_cam(p) for p in poly]
            # (facing away: not drawn; thin discs face both ways)
            center = np.mean(poly, axis=0)
            if normal @ (cam.pos - center) < 0 and min(pt["size"]) > 0.12:
                continue
            cpoly = clip_near(cpoly)
            if len(cpoly) < 3:
                continue
            depth = float(np.mean([p[2] for p in cpoly]))
            shade = 1.0 if neon else ambient + (1 - ambient) * max(0.0, float(normal @ LIGHT))
            items.append((depth, "poly", [cam.screen(p) for p in cpoly], col * shade, alpha, neon))
    items.sort(key=lambda x: -x[0])
    for depth, kind, geo, col, alpha, neon in items:
        k = 0.0 if neon else min(0.85, max(0.0, (depth - (60 if place != "room" else 20)) / (500 if place != "room" else 160)))
        c = col * (1 - k) + fog * k
        rgb = tuple(int(max(0, min(1, v)) * 255) for v in c)
        a = int(max(0, min(1, alpha)) * 255)
        if a <= 2:
            continue
        if kind == "ball":
            sx, sy, rad = geo
            bbox = (sx - rad, sy - rad, sx + rad, sy + rad)
            if bbox[2] < 0 or bbox[3] < 0 or bbox[0] > W or bbox[1] > H or rad > 4 * W:
                continue
            shape_draw = lambda d: d.ellipse(bbox, fill=rgb + (a,))
            glow_draw = lambda: gdraw.ellipse(bbox, fill=tuple(int(v * alpha) for v in rgb))
            box = bbox
        else:
            pts = [(float(x), float(y)) for x, y in geo]
            xs, ys = [p[0] for p in pts], [p[1] for p in pts]
            box = (min(xs), min(ys), max(xs), max(ys))
            if box[2] < 0 or box[3] < 0 or box[0] > W or box[1] > H:
                continue
            shape_draw = lambda d: d.polygon(pts, fill=rgb + (a,))
            glow_draw = lambda: gdraw.polygon(pts, fill=tuple(int(v * alpha) for v in rgb))
        if a >= 250:
            shape_draw(ImageDraw.Draw(base))
        else:
            x0, y0 = max(0, int(box[0]) - 1), max(0, int(box[1]) - 1)
            x1, y1 = min(W, int(box[2]) + 2), min(H, int(box[3]) + 2)
            if x1 <= x0 or y1 <= y0:
                continue
            layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            shape_draw(ImageDraw.Draw(layer))
            region = (x0, y0, x1, y1)
            base.paste(Image.alpha_composite(base.crop(region), layer.crop(region)), region)
        if neon:
            glow_draw()
    img = np.asarray(base.convert("RGB"), float) / 255
    g = np.asarray(glow.filter(ImageFilter.GaussianBlur(5)), float) / 255
    g2 = np.asarray(glow.filter(ImageFilter.GaussianBlur(14)), float) / 255
    img = img + g * 0.55 + g2 * 0.45
    return img


def grade(img, ui):
    gr = ui.get("grade")
    if gr:
        img = img * np.array(gr.get("tint", [1, 1, 1]))
        lum = img @ np.array([0.299, 0.587, 0.114])
        img = lum[..., None] + (img - lum[..., None]) * (1 + gr.get("sat", 0))
        img = (img - 0.5) * (1 + gr.get("con", 0)) + 0.5 + gr.get("bri", 0)
    v = ui.get("vignette", 0) or 0
    y, x = np.mgrid[0:H, 0:W]
    r = np.sqrt(((x - W / 2) / (W / 2)) ** 2 + ((y - H / 2) / (H / 2)) ** 2)
    img = img * (1 - np.clip((r - 0.55) * 1.2, 0, 1)[..., None] * (0.25 + 0.75 * v))
    return img


def overlay(pil, shot):
    ui = shot["ui"]
    blur = ui.get("blur", 0) or 0
    if blur > 0.5:
        pil = pil.filter(ImageFilter.GaussianBlur(blur * 0.22))
    if ui.get("dof"):
        # (the depth of field: a soft blend of a blurred copy, strongest at the edges)
        soft = pil.filter(ImageFilter.GaussianBlur(2.2 * (ui["dof"].get("far", 0.3) or 0.3)))
        mask = Image.new("L", (W, H), 0)
        md = ImageDraw.Draw(mask)
        for i in range(12):
            md.rectangle((i * 6, i * 4, W - i * 6, H - i * 4), outline=int(120 - i * 10))
        mask = mask.filter(ImageFilter.GaussianBlur(10))
        pil = Image.composite(soft, pil, mask)
    d = ImageDraw.Draw(pil, "RGBA")
    fl = ui.get("flash")
    if fl and fl.get("alpha", 0) > 0.01:
        c = tuple(int(v * 255) for v in fl["color"])
        d.rectangle((0, 0, W, H), fill=c + (int(fl["alpha"] * 255),))
    bars = ui.get("bars", 0) or 0
    if bars > 0.002:
        b = int(bars * H)
        d.rectangle((0, 0, W, b), fill=(0, 0, 0, 255))
        d.rectangle((0, H - b, W, H), fill=(0, 0, 0, 255))
    card = ui.get("card")
    if card and (card.get("alpha") or 0) > 0.02:
        draw_card(pil, card, bars)
    if (ui.get("skip") or 0) > 0.1:
        f = font(14 * K * 2, True)
        d.text((W - 8, H - 4), "SKIP  >", font=f, fill=(220, 226, 240, int(255 * min(1, ui["skip"]))), anchor="rd")
    return pil


def rgb(c, a=1.0):
    return tuple(int(max(0, min(1, v)) * 255) for v in c) + (int(max(0, min(1, a)) * 255),)


def lerp_c(a, b, k):
    return [a[i] + (b[i] - a[i]) * k for i in range(3)]


LETTERS = "EDCBAS"


def badge(d, cx, cy, size, color, letter, gate=False, red=False, a=1.0):
    r = size / 2
    if gate:
        rim = color if red else [0.81, 0.64, 0.29]
        for k, w in ((1.0, 1), (0.86, 2), (0.62, 1)):
            d.ellipse((cx - r * k, cy - r * k, cx + r * k, cy + r * k), outline=rgb(rim if k != 0.86 else color, a), width=max(1, int(w * size / 30)))
        d.ellipse((cx - r * 0.46, cy - r * 0.46, cx + r * 0.46, cy + r * 0.46), fill=rgb([0.02, 0.03, 0.06], a))
    else:
        q = r * 0.72
        poly = [(cx, cy - q * 1.2), (cx + q * 1.2, cy), (cx, cy + q * 1.2), (cx - q * 1.2, cy)]
        d.polygon(poly, fill=rgb([v * 0.38 for v in color], a), outline=rgb(color, a))
    d.text((cx, cy), letter, font=font(size * (0.34 if gate else 0.5)), fill=rgb(lerp_c(color, [1, 1, 1], 0.35), a), anchor="mm")


def fit_font(text, max_w, size):
    while size > 6:
        f = font(size)
        if f.getlength(text) <= max_w:
            return f
        size -= 1
    return font(6)


def draw_card(pil, card, bars):
    d = ImageDraw.Draw(pil, "RGBA")
    style = card.get("style", "slam")
    a = card.get("alpha", 1) or 0
    color = card.get("color") or [0.36, 0.64, 1]
    rank = int(card.get("rank") or 3)
    letter = LETTERS[max(0, min(5, rank - 1))]
    s = 1.05 * K * (card.get("scale") or 1)
    if style in ("slam", "soft"):
        w, h = 820 * s, 128 * s
        top = card.get("top")
        y0 = 0.1 * H if top else (1 - max(bars, 0.06) - 0.035) * H - h
        x0 = W / 2 - w / 2
        badge(d, x0 + 46 * s, y0 + h / 2, 92 * s, color, letter, gate=True, red=card.get("red"), a=a)
        x = x0 + 110 * s
        d.text((x, y0 + 2 * s), (card.get("kicker") or "").upper(), font=font(20 * s), fill=rgb(lerp_c(color, [1, 1, 1], 0.25), a))
        title = (card.get("title") or "").upper()
        tf = fit_font(title, w - 110 * s, int(54 * s))
        tx, ty = x, y0 + 24 * s
        for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            d.text((tx + ox, ty + oy), title, font=tf, fill=rgb([v * 0.45 for v in color], a * 0.8))
        d.text((tx, ty), title, font=tf, fill=rgb([1, 1, 1], a))
        d.rectangle((x, y0 + 88 * s, x0 + w, y0 + 88 * s + max(1, 3 * s)), fill=rgb(color, a))
        d.text((x, y0 + 96 * s), card.get("sub") or "", font=font(18 * s, False), fill=rgb([0.77, 0.79, 0.85], a))
    elif style == "banner":
        h = 128 * K * 1.05
        y0 = (0.7 - bars * 0.5) * H - h / 2
        d.rectangle((0, y0, W, y0 + h), fill=rgb([0.03, 0.05, 0.09], a * 0.82))
        d.rectangle((0, y0, W, y0 + 3), fill=rgb(color, a))
        d.rectangle((0, y0 + h - 3, W, y0 + h), fill=rgb(color, a))
        if card.get("danger"):
            for i in range(0, W, 14):
                d.polygon([(i, y0 + h - 3), (i + 7, y0 + h - 3), (i + 3, y0 + h - 10), (i - 4, y0 + h - 10)], fill=rgb(color, a * 0.6))
        d.text((W / 2, y0 + 12 * K * 1.05), (card.get("kicker") or "").upper(), font=font(20 * K * 1.05), fill=rgb(lerp_c(color, [1, 1, 1], 0.2), a), anchor="mt")
        title = (card.get("title") or "").upper()
        d.text((W / 2, y0 + 34 * K * 1.05), title, font=fit_font(title, W * 0.8, int(52 * K * 1.05)), fill=rgb([1, 1, 1], a), anchor="mt")
        d.text((W / 2, y0 + 94 * K * 1.05), card.get("sub") or "", font=font(17 * K * 1.05, False), fill=rgb([0.77, 0.79, 0.85], a), anchor="mt")
    elif style == "badge":
        sc = card.get("scale") or 1
        cx = (0.68 if card.get("aside") else 0.5) * W
        my = (0.42 if card.get("aside") else 0.4) * H
        cy = my - 300 * K / 2 + 0.36 * 300 * K
        badge(d, cx, cy, 160 * K * sc, color, letter, a=a)
        base = my - 150 * K
        d.text((cx, base + 220 * K), (card.get("kicker") or "").upper(), font=font(22 * K), fill=rgb(lerp_c(color, [1, 1, 1], 0.3), a), anchor="mt")
        d.text((cx, base + 244 * K), (card.get("title") or "").upper(), font=font(46 * K), fill=rgb([1, 1, 1], a), anchor="mt")
        d.text((cx, base + 294 * K), card.get("sub") or "", font=font(17 * K, False), fill=rgb([0.78, 0.8, 0.87], a), anchor="mt")
    elif style == "versus":
        for side, y in (("right", 0.26), ("left", 0.72)):
            who = card.get(side)
            if not who:
                continue
            r = int(who.get("rank") or 3)
            c = [[0.66, 0.68, 0.75], [0.38, 0.84, 0.53], [0.36, 0.64, 1], [0.67, 0.45, 1], [1, 0.6, 0.25], [1, 0.28, 0.33]][max(0, min(5, r - 1))]
            pw, ph = 440 * K, 84 * K
            k = who.get("k", 1) or 0
            x0 = (-0.5 + 0.55 * k) * W if side == "left" else (1.5 - 0.55 * k) * W - pw
            y0 = y * H - ph / 2
            d.rectangle((x0, y0, x0 + pw, y0 + ph), fill=rgb([0.03, 0.05, 0.09], a * 0.8))
            d.rectangle((x0, y0, x0 + 3, y0 + ph) if side == "left" else (x0 + pw - 3, y0, x0 + pw, y0 + ph), fill=rgb(c, a))
            bx = x0 + 16 * K + 30 * K if side == "left" else x0 + pw - 16 * K - 30 * K
            badge(d, bx, y0 + ph / 2, 60 * K, c, LETTERS[max(0, min(5, r - 1))], a=a)
            anchor = "la" if side == "left" else "ra"
            tx = x0 + 88 * K if side == "left" else x0 + pw - 88 * K
            d.text((tx, y0 + 8 * K), str(who.get("name") or "").upper(), font=font(40 * K), fill=rgb([1, 1, 1], a), anchor=anchor)
            d.text((tx, y0 + 52 * K), LETTERS[max(0, min(5, r - 1))] + "-RANK HUNTER", font=font(18 * K), fill=rgb(lerp_c(c, [1, 1, 1], 0.25), a), anchor=anchor)
        vs = card.get("vs") or 0
        if vs > 0.02:
            d.text((W / 2, 0.6 * H), "VS", font=font(64 * K), fill=rgb([1, 1, 1], vs), anchor="mm", stroke_width=2, stroke_fill=rgb([1, 0.25, 0.27], vs))


def render(shot):
    img = render3d(shot)
    img = grade(img, shot["ui"])
    # (a soft shoulder, so a stack of glows rolls off rather than clipping)
    img = np.where(img > 0.8, 0.8 + (1 - np.exp(-(img - 0.8) * 5)) * 0.2, img)
    pil = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8))
    pil = overlay(pil.convert("RGB"), shot)
    return pil.convert("RGB")


def main():
    path = os.path.join(SHOTS, "cine_dump.json")
    data = json.load(open(path))
    shots = data["shots"]
    rows = []
    for s in shots:
        if not rows or rows[-1][0] != s["label"]:
            rows.append((s["label"], []))
        rows[-1][1].append(s)
    cols = max(len(r[1]) for r in rows)
    pad, label_w, cap = 6, 150, 16
    sheet = Image.new("RGB", (label_w + cols * (W + pad) + pad, len(rows) * (H + cap + pad) + pad), (14, 15, 20))
    sd = ImageDraw.Draw(sheet)
    for ri, (label, row) in enumerate(rows):
        y = pad + ri * (H + cap + pad)
        sd.text((10, y + H / 2 - 18), label, font=font(17), fill=(236, 230, 214))
        sd.text((10, y + H / 2 + 6), "%.2f s" % row[0]["length"], font=font(13, False), fill=(150, 156, 170))
        for ci, s in enumerate(row):
            x = label_w + ci * (W + pad)
            sheet.paste(render(s), (x, y))
            sd.text((x + 4, y + H + 1), "t = %.2f s" % s["t"], font=font(11, False), fill=(170, 176, 190))
        print("%-24s %d frames" % (label, len(row)))
    out = os.path.join(SHOTS, "cine_sheet.png")
    sheet.save(out)
    print(out)


if __name__ == "__main__":
    main()
