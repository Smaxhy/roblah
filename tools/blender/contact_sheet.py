#!/usr/bin/env python3
"""
CONTACT SHEETS (BitLeveling): many renders on one labelled page, small enough to post.

    python tools/blender/contact_sheet.py OUT.jpg a.png b.png ...            # a grid, labelled by file name
    python tools/blender/contact_sheet.py OUT.jpg --dir renders/ --cols 4    # every picture in a folder
    python tools/blender/contact_sheet.py OUT.jpg --pairs before/ after/     # before | after, matched by name
    python tools/blender/contact_sheet.py OUT.jpg ... --title "City" --max-kb 450 --cell 420

Options:
    --cols N        columns (default: about square)
    --cell PX       width of one picture in the sheet (default 360; a pair is two of them)
    --title TEXT    a title bar
    --labels a,b    labels instead of file names
    --max-kb KB     JPEG size budget: the quality is lowered (95 -> 50), then the sheet is scaled
                    down, until the file fits (default 900; 0 = no budget)
    --bg R,G,B      background (default 14,16,22)

Pairs: files in the two folders are matched by name, ignoring a trailing _before/_after/_old/_new
(city_street_before.png <-> city_street_after.png). Unmatched files are listed and skipped.

As a module (the venv's python: tools/blender/setup_tools.sh installs OpenCV):

    import contact_sheet as cs
    img = cs.sheet([cs.load(p) for p in paths], labels, cols=4, cell_w=360, title="...")
    cs.save(img, "out.jpg", max_bytes=450_000)
    img = cs.pairs_sheet([(before, after, "label"), ...], title="...")

Pictures with alpha are laid over a grey checkerboard, so a transparent render still shows.
OpenCV does the resizing (area filter) and the JPEG search; Pillow draws the text (DejaVu).
"""

import functools
import math, os, re, sys

import numpy as np

try:
    import cv2
except ImportError:  # pragma: no cover
    sys.exit("contact_sheet.py needs OpenCV: run tools/blender/setup_tools.sh, then use the venv's python")

from PIL import Image, ImageDraw, ImageFont

IMAGE_EXT = (".png", ".jpg", ".jpeg", ".webp", ".bmp", ".tif", ".tiff")
FONT_DIRS = ["/usr/share/fonts/truetype/dejavu", "/usr/share/fonts/dejavu", "/Library/Fonts", "C:/Windows/Fonts"]


@functools.lru_cache(maxsize=64)
def font(size, bold=False):
    names = ["DejaVuSans-Bold.ttf", "Arial Bold.ttf", "arialbd.ttf"] if bold else ["DejaVuSans.ttf", "Arial.ttf", "arial.ttf"]
    for d in FONT_DIRS:
        for n in names:
            p = os.path.join(d, n)
            if os.path.exists(p):
                return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def checker(h, w, sq=12):
    """a light/dark grey checkerboard (BGR), the usual 'this is transparent' backdrop"""
    yy, xx = np.mgrid[0:h, 0:w]
    c = (((yy // sq) + (xx // sq)) % 2).astype(np.uint8)
    g = np.where(c == 0, 86, 62).astype(np.uint8)
    return np.dstack([g, g, g])


def load(path):
    """a picture as 8-bit BGR; alpha is composited over a checkerboard; 16-bit is scaled down"""
    img = cv2.imread(path, cv2.IMREAD_UNCHANGED)
    if img is None:
        raise ValueError(f"cannot read {path}")
    if img.dtype != np.uint8:
        img = (img.astype(np.float64) / np.iinfo(img.dtype).max * 255).round().astype(np.uint8)
    if img.ndim == 2:
        img = cv2.cvtColor(img, cv2.COLOR_GRAY2BGR)
    if img.shape[2] == 4:
        a = img[:, :, 3:4].astype(np.float32) / 255
        bg = checker(img.shape[0], img.shape[1]).astype(np.float32)
        img = (img[:, :, :3].astype(np.float32) * a + bg * (1 - a)).round().astype(np.uint8)
    return img


def fit(img, w, h=None):
    """scale to width w (and at most height h), area filter when shrinking"""
    ih, iw = img.shape[:2]
    s = w / iw
    if h:
        s = min(s, h / ih)
    nw, nh = max(1, round(iw * s)), max(1, round(ih * s))
    return cv2.resize(img, (nw, nh), interpolation=cv2.INTER_AREA if s < 1 else cv2.INTER_CUBIC)


def _text(canvas, items):
    """draw [(x, y, text, size, bold, rgb)] onto a BGR array with Pillow (nicer than Hershey)"""
    pil = Image.fromarray(cv2.cvtColor(canvas, cv2.COLOR_BGR2RGB))
    d = ImageDraw.Draw(pil)
    for x, y, text, size, bold, rgb in items:
        f = font(size, bold)
        # a soft shadow so labels read on light pictures too
        d.text((x + 1, y + 1), text, font=f, fill=(0, 0, 0))
        d.text((x, y), text, font=f, fill=tuple(rgb))
    return cv2.cvtColor(np.asarray(pil), cv2.COLOR_RGB2BGR)


def fit_text(text, size, bold, width, smallest=11):
    """(text, size) that fits in width pixels: a smaller font first, then cut with an ellipsis"""
    text = str(text)
    while size > smallest and font(size, bold).getlength(text) > width:
        size -= 1
    if font(size, bold).getlength(text) > width:
        while len(text) > 1 and font(size, bold).getlength(text + "...") > width:
            text = text[:-1]
        text += "..."
    return text, size


def sheet(images, labels=None, cols=None, cell_w=360, title=None, bg=(14, 16, 22), pad=10, label_h=22,
          badges=None, outlines=None):
    """images (BGR arrays) on a grid. labels: one per image (or None). badges: one short text per
    image drawn top-right (e.g. a QA flag), outlines: one BGR colour (or None) per image for a frame.
    Each cell is cell_w wide and as tall as the tallest picture after scaling."""
    n = len(images)
    if n == 0:
        raise ValueError("no images")
    cols = cols or max(1, math.ceil(math.sqrt(n * 1.2)))
    rows = math.ceil(n / cols)
    scaled = [fit(im, cell_w) for im in images]
    cell_h = max(im.shape[0] for im in scaled)
    title_h = 40 if title else 0
    W = pad + cols * (cell_w + pad)
    H = title_h + pad + rows * (cell_h + label_h + pad)
    canvas = np.zeros((H, W, 3), np.uint8)
    canvas[:] = bg[::-1]
    texts = []
    if title:
        t, size = fit_text(title, 20, True, W - 2 * pad)
        texts.append((pad, 9 + (20 - size) // 2, t, size, True, (255, 160, 110)))
    for i, im in enumerate(scaled):
        c, r = i % cols, i // cols
        x = pad + c * (cell_w + pad)
        y = title_h + pad + r * (cell_h + label_h + pad)
        ox = x + (cell_w - im.shape[1]) // 2
        oy = y + label_h + (cell_h - im.shape[0]) // 2
        canvas[oy:oy + im.shape[0], ox:ox + im.shape[1]] = im
        if outlines and outlines[i] is not None:
            cv2.rectangle(canvas, (ox - 2, oy - 2), (ox + im.shape[1] + 1, oy + im.shape[0] + 1), outlines[i], 3)
        if labels and labels[i]:
            t, size = fit_text(labels[i], 14, False, cell_w - 4)
            texts.append((x + 2, y + 3, t, size, False, (225, 228, 236)))
        if badges and badges[i]:
            b = str(badges[i])
            texts.append((x + cell_w - 8 - 8 * len(b), oy + 6, b, 13, True, (255, 90, 80)))
    return _text(canvas, texts)


def pair_image(before, after, cell_w=360, tags=("BEFORE", "AFTER"), gap=6, bg=(14, 16, 22)):
    """two pictures side by side at the same height, each tagged"""
    h = min(fit(before, cell_w).shape[0], fit(after, cell_w).shape[0])
    a = fit(before, cell_w, h)
    b = fit(after, cell_w, h)
    h = max(a.shape[0], b.shape[0])
    out = np.zeros((h, cell_w * 2 + gap, 3), np.uint8)
    out[:] = bg[::-1]
    out[(h - a.shape[0]) // 2:(h - a.shape[0]) // 2 + a.shape[0], (cell_w - a.shape[1]) // 2:(cell_w - a.shape[1]) // 2 + a.shape[1]] = a
    x0 = cell_w + gap
    out[(h - b.shape[0]) // 2:(h - b.shape[0]) // 2 + b.shape[0], x0 + (cell_w - b.shape[1]) // 2:x0 + (cell_w - b.shape[1]) // 2 + b.shape[1]] = b
    if tags:
        out = _text(out, [(6, 4, tags[0], 12, True, (190, 200, 215)), (x0 + 6, 4, tags[1], 12, True, (120, 230, 150))])
    return out


def pairs_sheet(pairs, title=None, cols=1, cell_w=360, tags=("BEFORE", "AFTER"), **kw):
    """pairs: [(before BGR, after BGR, label)] -> one sheet, a pair per cell"""
    imgs = [pair_image(b, a, cell_w, tags) for b, a, _ in pairs]
    return sheet(imgs, [lab for _, _, lab in pairs], cols=cols, cell_w=cell_w * 2 + 6, title=title, **kw)


def encode(img, path, quality):
    ext = os.path.splitext(path)[1].lower()
    if ext in (".jpg", ".jpeg"):
        ok, buf = cv2.imencode(".jpg", img, [cv2.IMWRITE_JPEG_QUALITY, int(quality), cv2.IMWRITE_JPEG_OPTIMIZE, 1,
                                             cv2.IMWRITE_JPEG_PROGRESSIVE, 1])
    elif ext == ".webp":
        ok, buf = cv2.imencode(".webp", img, [cv2.IMWRITE_WEBP_QUALITY, int(quality)])
    else:
        ok, buf = cv2.imencode(".png", img, [cv2.IMWRITE_PNG_COMPRESSION, 9])
    if not ok:
        raise ValueError(f"cannot encode {path}")
    return buf.tobytes()


def save(img, path, max_bytes=None, min_quality=50):
    """write a sheet; with max_bytes, the JPEG quality steps down (95 -> min_quality), then the sheet
    shrinks by 15% at a time, until it fits. Returns (bytes, quality, scale)."""
    os.makedirs(os.path.dirname(os.path.abspath(path)) or ".", exist_ok=True)
    lossy = os.path.splitext(path)[1].lower() in (".jpg", ".jpeg", ".webp")
    scale, cur = 1.0, img
    while True:
        if not lossy or not max_bytes:
            data, q = encode(cur, path, 92), 92
            if not max_bytes or len(data) <= max_bytes or cur.shape[1] < 200:
                break
        else:
            # binary search on quality for the best one that fits
            lo, hi, best = min_quality, 95, None
            while lo <= hi:
                mid = (lo + hi) // 2
                d = encode(cur, path, mid)
                if len(d) <= max_bytes:
                    best = (d, mid)
                    lo = mid + 1
                else:
                    hi = mid - 1
            if best:
                data, q = best
                break
            if cur.shape[1] < 200:
                data, q = encode(cur, path, min_quality), min_quality
                break
        scale *= 0.85
        cur = cv2.resize(img, (max(1, round(img.shape[1] * scale)), max(1, round(img.shape[0] * scale))), interpolation=cv2.INTER_AREA)
    with open(path, "wb") as fh:
        fh.write(data)
    return len(data), q, scale


def list_images(folder):
    return sorted(os.path.join(folder, f) for f in os.listdir(folder) if f.lower().endswith(IMAGE_EXT))


_SUFFIX = re.compile(r"[_\-. ]?(before|after|old|new|orig|fixed|cv)$", re.I)


def stem_key(path):
    s = os.path.splitext(os.path.basename(path))[0]
    return _SUFFIX.sub("", s).lower()


def match_pairs(before_dir, after_dir):
    """[(before path, after path, key)] matched by file name without a before/after suffix,
    and the names that had no partner"""
    b = {stem_key(p): p for p in list_images(before_dir)}
    a = {stem_key(p): p for p in list_images(after_dir)}
    keys = sorted(set(b) & set(a))
    lone = sorted(set(b) ^ set(a))
    return [(b[k], a[k], k) for k in keys], lone


def main(argv=None):
    import argparse
    ap = argparse.ArgumentParser(description="labelled contact sheets and before/after pairs")
    ap.add_argument("out")
    ap.add_argument("images", nargs="*")
    ap.add_argument("--dir")
    ap.add_argument("--pairs", nargs=2, metavar=("BEFORE_DIR", "AFTER_DIR"))
    ap.add_argument("--cols", type=int)
    ap.add_argument("--cell", type=int, default=360)
    ap.add_argument("--title")
    ap.add_argument("--labels")
    ap.add_argument("--max-kb", type=float, default=900)
    ap.add_argument("--bg", default="14,16,22")
    a = ap.parse_args(argv)
    bg = tuple(int(x) for x in a.bg.split(","))
    budget = int(a.max_kb * 1024) if a.max_kb else None
    if a.pairs:
        pairs, lone = match_pairs(*a.pairs)
        if lone:
            print("no partner for:", ", ".join(lone))
        if not pairs:
            sys.exit("no matching pairs")
        img = pairs_sheet([(load(b), load(f), k) for b, f, k in pairs], title=a.title, cols=a.cols or 1, cell_w=a.cell, bg=bg)
    else:
        paths = list(a.images)
        if a.dir:
            paths += list_images(a.dir)
        if not paths:
            sys.exit("no images given")
        labels = a.labels.split(",") if a.labels else [os.path.splitext(os.path.basename(p))[0] for p in paths]
        img = sheet([load(p) for p in paths], labels, cols=a.cols, cell_w=a.cell, title=a.title, bg=bg)
    n, q, s = save(img, a.out, budget)
    print(f"wrote {a.out}: {img.shape[1]}x{img.shape[0]}" + (f" -> scaled {s:.2f}" if s < 1 else "") + f", {n // 1024} KB (quality {q})")


if __name__ == "__main__":
    main()
