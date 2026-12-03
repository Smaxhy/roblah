#!/usr/bin/env python3
"""
RENDER QA (BitLeveling): catch a broken render before anyone posts it.

    python tools/blender/render_qa.py tools/blender/out/world/            # one folder
    python tools/blender/render_qa.py out/ shots/ -r                      # several, recursively
    python tools/blender/render_qa.py out/world --json qa.json --sheet qa.jpg

Reads every picture (PNG, JPEG, WebP...) and prints a table, one row per frame:

    mean      average brightness, 0-255
    range     the 1st to 99th percentile of brightness (how much contrast there is)
    subject   the share of the frame that is not background (alpha, or unlike the border colour)
    edges     the share of pixels on an edge (Canny): a frame with nothing drawn has almost none
    noise     the estimated noise level (Immerkaer's method), in grey levels
    flags     what is wrong

Failures (the exit status is 1 if any frame has one):
    BLACK       nothing lit: the 99th percentile is under 24 (a render with no light, a camera
                inside a wall, a world that never loaded)
    BLANK       nothing drawn: under 0.3% of the frame differs from the background, almost no
                edges, or one flat colour but for a label (an empty scene, a model off camera or
                hidden from the render, a fully transparent PNG)
    WASHED      blown out: average over 235, or over 60% of pixels clipped to white
    FLAT        low contrast: the 1st-99th percentile range is under 40 levels
    DUP         a near-duplicate of another frame in the same folder (perceptual hash and a
                pixel check agree): a camera that never moved, a screen capture that never
                navigated, a copy left behind (--dups-across compares across folders too)
Warnings (shown, do not fail):
    noisy       noise over 7 grey levels: too few Cycles samples, or no denoiser
    fireflies   isolated hot pixels in dark areas
    small       the subject covers under 3% of the frame
    clipped     over 8% of pixels pure white

--fail-on BLACK,BLANK only fails on those; --warn-dups makes DUP a warning. --sheet writes a
contact sheet of every flagged frame (tools/blender/contact_sheet.py). As a module:
analyse(path) -> dict, run(paths) -> rows (with "fail" and "warn" lists).
"""

import json, os, sys

import numpy as np

try:
    import cv2
except ImportError:  # pragma: no cover
    sys.exit("render_qa.py needs OpenCV: run tools/blender/setup_tools.sh, then use the venv's python")

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
IMAGE_EXT = (".png", ".jpg", ".jpeg", ".webp", ".bmp", ".tif", ".tiff")

# thresholds (8-bit luminance unless noted)
BLACK_P99 = 24
BLANK_SUBJECT = 0.003
BLANK_EDGES = 0.0008
BLANK_RANGE = 6
WASHED_MEAN = 235
WASHED_CLIP = 0.60
FLAT_RANGE = 40
DUP_HASH = 6          # of 64 bits
DUP_PIXEL = 3.0       # mean absolute difference at 64x64, grey levels
NOISY = 7.0
FIREFLY_SHARE = 0.0004
SMALL_SUBJECT = 0.03
CLIPPED = 0.08
FAILS = ("BLACK", "BLANK", "WASHED", "FLAT", "DUP")


def read(path):
    """(BGR uint8, alpha float 0..1 or None)"""
    img = cv2.imread(path, cv2.IMREAD_UNCHANGED)
    if img is None:
        raise ValueError("unreadable")
    if img.dtype != np.uint8:
        img = (img.astype(np.float64) / np.iinfo(img.dtype).max * 255).round().astype(np.uint8)
    if img.ndim == 2:
        img = cv2.cvtColor(img, cv2.COLOR_GRAY2BGR)
    alpha = None
    if img.shape[2] == 4:
        alpha = img[:, :, 3].astype(np.float32) / 255
        img = img[:, :, :3]
    return img, alpha


def border_colour(img, w=4):
    """the median colour of the frame's outer ring: the background, for most renders"""
    ring = np.concatenate([img[:w].reshape(-1, 3), img[-w:].reshape(-1, 3), img[:, :w].reshape(-1, 3), img[:, -w:].reshape(-1, 3)])
    return np.median(ring, axis=0)


def subject_share(img, alpha):
    """the share of the frame that is not background"""
    if alpha is not None and alpha.min() < 0.99:
        return float((alpha > 0.05).mean())
    lab = cv2.cvtColor(img, cv2.COLOR_BGR2LAB).astype(np.float32)
    bg = border_colour(lab)
    d = np.linalg.norm(lab - bg, axis=2)
    # a sky gradient or a vignette is not a subject: the background may drift slowly, so also
    # compare each pixel with a heavily blurred copy (local contrast), and need both
    blur = cv2.GaussianBlur(lab, (0, 0), max(3, img.shape[1] / 60))
    local = np.linalg.norm(lab - blur, axis=2)
    mask = (d > 18) & (local > 4)
    mask = cv2.morphologyEx(mask.astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    return float(mask.mean())


def noise_sigma(grey):
    """Immerkaer (1996): fast noise variance estimation, robust to edges (edge pixels are dropped)"""
    g = grey.astype(np.float64)
    k = np.array([[1, -2, 1], [-2, 4, -2], [1, -2, 1]], np.float64)
    r = cv2.filter2D(g, -1, k, borderType=cv2.BORDER_REFLECT)[1:-1, 1:-1]
    edges = cv2.Canny(grey, 60, 160)[1:-1, 1:-1] > 0
    edges = cv2.dilate(edges.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    r = r[~edges]
    if r.size < 100:
        return 0.0
    return float(np.sqrt(np.pi / 2) / 6 * np.mean(np.abs(r)))


def fireflies(grey):
    """the share of isolated hot pixels: far brighter than every one of their 8 neighbours, in
    dark surroundings (a stroke of text or a lit edge has bright neighbours along it)"""
    ring = np.ones((3, 3), np.uint8)
    ring[1, 1] = 0
    nb_max = cv2.dilate(grey, ring).astype(np.int16)
    med = cv2.medianBlur(grey, 5).astype(np.int16)
    hot = (grey.astype(np.int16) - nb_max > 45) & (med < 90)
    return float(hot.mean())


def phash(grey):
    """64-bit perceptual hash: the sign of the low DCT frequencies against their median"""
    small = cv2.resize(grey, (32, 32), interpolation=cv2.INTER_AREA).astype(np.float32)
    d = cv2.dct(small)[:8, :8].flatten()
    bits = d[1:] > np.median(d[1:])
    return int("".join("1" if b else "0" for b in bits), 2)


def analyse(path):
    img, alpha = read(path)
    if alpha is not None:
        # judge what a viewer sees: the picture over a mid-grey page
        a = alpha[:, :, None]
        shown = (img.astype(np.float32) * a + 128 * (1 - a)).round().astype(np.uint8)
    else:
        shown = img
    grey = cv2.cvtColor(shown, cv2.COLOR_BGR2GRAY)
    p1, p99 = np.percentile(grey, [1, 99])
    mean = float(grey.mean())
    edges = cv2.Canny(grey, 40, 120)
    edge_share = float((edges > 0).mean())
    subject = subject_share(img, alpha)
    clip = float((grey >= 250).mean())
    sigma = noise_sigma(grey)
    ff = fireflies(grey)
    fail, warn = [], []
    lum_p99 = float(np.percentile(cv2.cvtColor(img, cv2.COLOR_BGR2GRAY), 99)) if alpha is None else float(p99)
    if alpha is not None and alpha.max() < 0.02:
        fail.append("BLANK")
    elif lum_p99 < BLACK_P99:
        fail.append("BLACK")
    else:
        # (a frame that is one flat colour apart from a label or two: the 1st-99th percentile
        # range ignores the few label pixels)
        if subject < BLANK_SUBJECT or edge_share < BLANK_EDGES or p99 - p1 < BLANK_RANGE:
            fail.append("BLANK")
        if mean > WASHED_MEAN or clip > WASHED_CLIP:
            fail.append("WASHED")
        elif p99 - p1 < FLAT_RANGE and "BLANK" not in fail:
            fail.append("FLAT")
        if sigma > NOISY:
            warn.append("noisy")
        if ff > FIREFLY_SHARE:
            warn.append("fireflies")
        if BLANK_SUBJECT <= subject < SMALL_SUBJECT:
            warn.append("small")
        if CLIPPED < clip <= WASHED_CLIP:
            warn.append("clipped")
    small = cv2.resize(grey, (64, 64), interpolation=cv2.INTER_AREA)
    return {
        "path": path, "w": img.shape[1], "h": img.shape[0], "alpha": alpha is not None,
        "mean": round(mean, 1), "p1": float(p1), "p99": float(p99), "range": float(p99 - p1),
        "subject": round(subject, 4), "edges": round(edge_share, 4), "noise": round(sigma, 2),
        "fireflies": round(ff, 5), "clipped": round(clip, 4),
        "fail": fail, "warn": warn, "_hash": phash(grey), "_small": small,
    }


def find_dups(rows, across=False):
    """mark near-duplicates: the hash and a pixel comparison must both agree. Only frames in the
    same folder are compared unless across=True (a before/after pair in two folders is meant to
    look alike)."""
    for i in range(len(rows)):
        for j in range(i + 1, len(rows)):
            a, b = rows[i], rows[j]
            if "_hash" not in a or "_hash" not in b:
                continue
            if not across and os.path.dirname(a["path"]) != os.path.dirname(b["path"]):
                continue
            if bin(a["_hash"] ^ b["_hash"]).count("1") > DUP_HASH:
                continue
            if float(np.abs(a["_small"].astype(np.int16) - b["_small"].astype(np.int16)).mean()) > DUP_PIXEL:
                continue
            for x, y in ((a, b), (b, a)):
                x.setdefault("dup_of", []).append(os.path.basename(y["path"]))
                if "DUP" not in x["fail"]:
                    x["fail"].append("DUP")


def collect(targets, recursive=False):
    out = []
    for t in targets:
        if os.path.isfile(t):
            out.append(t)
        elif os.path.isdir(t):
            if recursive:
                for root, _, files in os.walk(t):
                    out += [os.path.join(root, f) for f in sorted(files) if f.lower().endswith(IMAGE_EXT)]
            else:
                out += [os.path.join(t, f) for f in sorted(os.listdir(t)) if f.lower().endswith(IMAGE_EXT)]
        else:
            print(f"not found: {t}", file=sys.stderr)
    return out


def run(paths, dups=True, fail_on=FAILS, dup_is_warning=False, dups_across=False):
    rows = []
    for p in paths:
        try:
            rows.append(analyse(p))
        except Exception as e:  # an unreadable file is a failure too
            rows.append({"path": p, "fail": ["UNREADABLE"], "warn": [], "error": str(e)})
    if dups:
        find_dups(rows, dups_across)
    for r in rows:
        if dup_is_warning and "DUP" in r["fail"]:
            r["fail"].remove("DUP")
            r["warn"].append("dup")
        r["failed"] = any(f in fail_on or f == "UNREADABLE" for f in r["fail"])
    return rows


def table(rows, base=None):
    lines = []
    head = f"{'frame':42s} {'size':>9s} {'mean':>6s} {'range':>6s} {'subject':>8s} {'edges':>7s} {'noise':>6s}  flags"
    lines.append(head)
    lines.append("-" * len(head))
    for r in rows:
        name = os.path.relpath(r["path"], base) if base else os.path.basename(r["path"])
        if len(name) > 42:
            name = "..." + name[-39:]
        if "error" in r:
            lines.append(f"{name:42s} {'':>9s} {'':>6s} {'':>6s} {'':>8s} {'':>7s} {'':>6s}  UNREADABLE ({r['error']})")
            continue
        flags = " ".join(r["fail"] + r["warn"])
        if r.get("dup_of"):
            flags += " (= " + ", ".join(r["dup_of"][:3]) + ")"
        lines.append(f"{name:42s} {str(r['w']) + 'x' + str(r['h']):>9s} {r['mean']:6.1f} {r['range']:6.0f} {r['subject'] * 100:7.1f}% {r['edges'] * 100:6.2f}% {r['noise']:6.2f}  {flags or 'ok'}")
    nf = sum(1 for r in rows if r["failed"])
    nw = sum(1 for r in rows if not r["failed"] and r["warn"])
    lines.append("-" * len(head))
    lines.append(f"{len(rows)} frames: {len(rows) - nf} pass, {nf} FAIL, {nw} with warnings")
    return "\n".join(lines)


def flagged_sheet(rows, path, max_kb=600):
    import contact_sheet as cs
    bad = [r for r in rows if r["fail"] and "error" not in r] or [r for r in rows if r["warn"] and "error" not in r]
    if not bad:
        return None
    imgs = [cs.load(r["path"]) for r in bad]
    labels = [os.path.basename(r["path"]) for r in bad]
    badges = [" ".join(r["fail"] + r["warn"]) for r in bad]
    outl = [(60, 60, 235) if r["fail"] else (40, 170, 230) for r in bad]
    img = cs.sheet(imgs, labels, cell_w=320, title=f"render QA: {len(bad)} flagged", badges=badges, outlines=outl)
    cs.save(img, path, int(max_kb * 1024))
    return path


def main(argv=None):
    import argparse
    ap = argparse.ArgumentParser(description="flag black, blank, washed-out, flat or duplicate renders")
    ap.add_argument("targets", nargs="+", help="folders or files")
    ap.add_argument("-r", "--recursive", action="store_true")
    ap.add_argument("--json", help="write the rows as JSON")
    ap.add_argument("--sheet", help="a contact sheet of the flagged frames (.jpg)")
    ap.add_argument("--fail-on", default=",".join(FAILS), help="which flags fail (default: all of %s)" % ",".join(FAILS))
    ap.add_argument("--warn-dups", action="store_true", help="near-duplicates warn instead of failing")
    ap.add_argument("--no-dups", action="store_true", help="skip the duplicate search")
    ap.add_argument("--dups-across", action="store_true", help="also compare frames in different folders")
    a = ap.parse_args(argv)
    paths = collect(a.targets, a.recursive)
    if not paths:
        print("no pictures found")
        return 2
    fail_on = tuple(x.strip().upper() for x in a.fail_on.split(",") if x.strip())
    rows = run(paths, dups=not a.no_dups, fail_on=fail_on, dup_is_warning=a.warn_dups, dups_across=a.dups_across)
    # names relative to what the targets share, so frames of the same name in two folders differ
    dirs = [os.path.abspath(t if os.path.isdir(t) else os.path.dirname(t) or ".") for t in a.targets]
    base = os.path.commonpath(dirs) if dirs else None
    print(table(rows, base))
    if a.json:
        with open(a.json, "w") as fh:
            json.dump([{k: v for k, v in r.items() if not k.startswith("_")} for r in rows], fh, indent=1)
    if a.sheet:
        p = flagged_sheet(rows, a.sheet)
        print("flagged sheet:", p or "(nothing flagged)")
    return 1 if any(r["failed"] for r in rows) else 0


if __name__ == "__main__":
    sys.exit(main())
