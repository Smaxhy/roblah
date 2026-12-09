#!/usr/bin/env python3
"""
UI ART (BitLeveling): ForgeGUI sheets, or any PNG art, cut into pieces the game places by name.

    python3 tools/ui/art/uiart.py split SHEET.png --into prompt --names panel_prompt,button_primary
    python3 tools/ui/art/uiart.py list                          # every piece, its id and nine-slice
    python3 tools/ui/art/uiart.py slice NAME 12,12,84,52        # set a nine-slice centre by hand
    python3 tools/ui/art/uiart.py slice NAME auto | none        # back to automatic | no slicing
    python3 tools/ui/art/uiart.py set NAME=ID [NAME=ID ...]     # image ids you got elsewhere
    python3 tools/ui/art/uiart.py sync                          # ids from UiArt.luau -> manifest
    python3 tools/ui/art/uiart.py check                         # manifest, PNGs and UiArt.luau agree
    python3 tools/ui/art/uiart.py upload --user ID [NAME ...]   # publish with Open Cloud (below)
    python3 tools/ui/art/uiart.py sample OUT.png [--background] # the synthetic sheet the test cuts

THE FILES. tools/ui/art/manifest.json is the list of pieces; src/shared/Hunter/UiArt.luau is the
same list for the game, written from the manifest by every command here (never edit it by hand,
except for ids the Studio plugin wrote: `sync` takes those back). Each piece:
    file        its PNG, relative to tools/ui/art (null: not drawn yet)
    id          its published IMAGE id; 0 = not published, the game keeps its drawn style
    size        the PNG's width and height
    slice       the nine-slice centre [x0, y0, x1, y1] in PNG pixels (null: keep the aspect ratio)
    sliceSet    "auto" (worked out from the pixels) or "hand" (kept when the sheet is cut again)
    sliceScale  how big the corners are on screen: 0.25 draws a 64 px corner at 16 px
    use         "panel", "button" or "icon": how code places it (client/UI/Art.luau)
    tint        a Theme color name ("accent") or [r, g, b]: the art is multiplied by it
    fallback    another piece to use while this one has no id
    hash        the pixels' fingerprint: a piece cut again with new pixels goes back to id 0

SPLIT. A sheet's pieces are found by transparency (or, on an opaque sheet, by the background
color around its edge, which is keyed out), grown together over small gaps (--gap) so a sparkle
stays with its icon, numbered in reading order, trimmed to their pixels, capped at 1024 px (the
largest picture Roblox keeps) and written to tools/ui/art/<into>/<name>.png. The nine-slice
centre is the longest stretch of columns (and of rows) that are the same as their neighbours:
the corners and the edges' ornaments are what's left around it. A piece with no such stretch
keeps its aspect ratio instead (an icon, a badge). Uses OpenCV when it's there (the Blender
venv), numpy + Pillow otherwise; both give the same pieces.

UPLOAD (Open Cloud, like tools/vfx/upload_textures.py): needs ROBLOX_API_KEY with the Assets
API's read and write permission (create.roblox.com > Open Cloud > API Keys). In a cloud session
whose network secrets add the key to requests for apis.roblox.com, any placeholder works. Each
piece goes up as a Decal; the IMAGE id inside it is what an ImageLabel needs, and is written
here. From Studio instead: `python3 tools/studio_bridge/bridge.py import ui`, or the plugin's
MESH KIT > "UI art" button, or Asset Manager > Bulk Import and `set NAME=ID`.
"""

import argparse, hashlib, json, os, re, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
ART_ROOT = HERE
LUAU = os.path.join(REPO, "src", "shared", "Hunter", "UiArt.luau")
FORMAT = "bitleveling-ui-art/1"
USES = ("panel", "button", "icon")
NAME = re.compile(r"^[a-z][a-z0-9_]{0,47}$")
MAX_SIDE = 1024  # Roblox keeps images up to 1024 px on a side
FIELDS = ("file", "id", "size", "slice", "sliceSet", "sliceScale", "use", "tint", "fallback", "note", "hash", "decal")


def shown(path):
    """a path for messages: from the repo root when it's inside the repo"""
    rel = os.path.relpath(os.path.abspath(path), REPO)
    return path if rel.startswith("..") else rel


# ── the manifest ─────────────────────────────────────────────────────────────
def manifest_path(root):
    return os.path.join(root, "manifest.json")


def load_manifest(root):
    path = manifest_path(root)
    if not os.path.isfile(path):
        return {"format": FORMAT, "pieces": {}}
    with open(path, encoding="utf-8") as f:
        man = json.load(f)
    man.setdefault("format", FORMAT)
    man.setdefault("pieces", {})
    return man


def piece_defaults(p):
    p.setdefault("file", None)
    p.setdefault("id", 0)
    p.setdefault("size", [0, 0])
    p.setdefault("slice", None)
    p.setdefault("sliceSet", "auto")
    p.setdefault("sliceScale", 1)
    p.setdefault("use", "icon" if not p.get("slice") else "panel")
    p.setdefault("tint", None)
    p.setdefault("fallback", None)
    return p


def save_manifest(root, man):
    pieces = {}
    for name in sorted(man["pieces"]):
        p = piece_defaults(man["pieces"][name])
        pieces[name] = {k: p[k] for k in FIELDS if k in p and not (k in ("note", "hash", "decal") and p[k] in (None, ""))}
    out = {"format": FORMAT, "note": man.get("note") or NOTE, "pieces": pieces}
    text = json.dumps(out, indent=2, ensure_ascii=False)
    # short lists on one line ("size": [96, 64]) so a piece reads at a glance
    text = re.sub(r"\[\s*([-\d.,\s]+?)\s*\]", lambda m: "[" + ", ".join(x.strip() for x in m.group(1).split(",")) + "]", text)
    with open(manifest_path(root), "w", encoding="utf-8") as f:
        f.write(text + "\n")


NOTE = ("UI art pieces (tools/ui/art/README.md). Written by tools/ui/art/uiart.py; "
        "src/shared/Hunter/UiArt.luau is the same list for the game.")


# ── UiArt.luau ───────────────────────────────────────────────────────────────
def num(x):
    s = f"{float(x):.4f}".rstrip("0").rstrip(".")
    return s if s not in ("", "-0") else "0"


def lua_str(s):
    return '"' + str(s).replace("\\", "\\\\").replace('"', '\\"') + '"'


HEADER = """--[[
	UI ART IDS (BitLeveling): the art pieces the screens can wear, by name (client/UI/Art.luau
	places them). WRITTEN BY tools/ui/art/uiart.py FROM tools/ui/art/manifest.json: change the
	manifest (or run the tool) and this follows; don't edit it by hand.

	id = 0 means not published: the screen keeps its drawn style (Kit), so the game looks right
	either way. Nothing is drawn with art at all until Config.uiArt is true.
	  id          the IMAGE asset id (not a Decal's id)
	  size        the PNG's pixels; aspect = width / height
	  slice       the nine-slice centre { x0, y0, x1, y1 } in the PNG's pixels (none: keep the
	              aspect ratio); sliceScale sizes the corners on screen
	  use         "panel" | "button" | "icon"
	  tint        a Theme color name or { r, g, b } the art is multiplied by
	  fallback    another piece to use while this one has no id
	Publish: python3 tools/studio_bridge/bridge.py import ui (Studio), the plugin's MESH KIT >
	"UI art", python3 tools/ui/art/uiart.py upload (Open Cloud) or uiart.py set NAME=ID.
]]
"""


def luau_source(man):
    lines = [HEADER.rstrip("\n"), "return {", "\tpieces = {"]
    for name in sorted(man["pieces"]):
        p = piece_defaults(man["pieces"][name])
        w, h = (p["size"] or [0, 0])[:2]
        lines.append(f"\t\t{name} = {{")
        lines.append(f"\t\t\tid = {int(p['id'] or 0)},")
        if p["file"]:
            lines.append(f"\t\t\tfile = {lua_str(p['file'])},")
        lines.append(f"\t\t\tsize = {{ {int(w)}, {int(h)} }},")
        lines.append(f"\t\t\taspect = {num(w / h) if w and h else '0'},")
        if p["slice"]:
            x0, y0, x1, y1 = (int(v) for v in p["slice"])
            lines.append(f"\t\t\tslice = {{ {x0}, {y0}, {x1}, {y1} }},")
        lines.append(f"\t\t\tsliceScale = {num(p['sliceScale'] or 1)},")
        lines.append(f"\t\t\tuse = {lua_str(p['use'])},")
        if isinstance(p["tint"], str):
            lines.append(f"\t\t\ttint = {lua_str(p['tint'])},")
        elif isinstance(p["tint"], list):
            lines.append("\t\t\ttint = { " + ", ".join(str(int(v)) for v in p["tint"]) + " },")
        if p["fallback"]:
            lines.append(f"\t\t\tfallback = {lua_str(p['fallback'])},")
        lines.append("\t\t},")
    lines += ["\t},", "}"]
    return "\n".join(lines) + "\n"


def write_luau(man, path):
    src = luau_source(man)
    with open(path, "w", encoding="utf-8") as f:
        f.write(src)
    return src


LUAU_ID = re.compile(r"\n\t\t([a-z][a-z0-9_]*) = \{\n\t\t\tid = (\d+),")


def luau_ids(path):
    if not os.path.isfile(path):
        return {}
    with open(path, encoding="utf-8") as f:
        return {k: int(v) for k, v in LUAU_ID.findall(f.read())}


# ── PNG in and out ───────────────────────────────────────────────────────────
def _np():
    try:
        import numpy as np
        return np
    except ImportError:
        sys.exit("uiart.py needs numpy (and Pillow or OpenCV): pip install numpy pillow, or use the Blender venv's python")


def _cv2(allow=True):
    if not allow:
        return None
    try:
        import cv2
        return cv2
    except ImportError:
        return None


def _pil():
    try:
        from PIL import Image
        return Image
    except ImportError:
        return None


def load_rgba(path):
    """(H, W, 4) uint8 RGBA. Pillow when it's there (palette, grey and 16-bit PNGs too), else OpenCV."""
    np = _np()
    Image = _pil()
    if Image is not None:
        with Image.open(path) as im:
            return np.array(im.convert("RGBA"), dtype=np.uint8)
    cv2 = _cv2()
    if cv2 is None:
        sys.exit("reading PNGs needs Pillow or OpenCV: pip install pillow")
    img = cv2.imread(path, cv2.IMREAD_UNCHANGED)
    if img is None:
        sys.exit(f"couldn't read {path}")
    if img.dtype != np.uint8:
        img = (img >> 8).astype(np.uint8)
    if img.ndim == 2:
        img = cv2.cvtColor(img, cv2.COLOR_GRAY2BGRA)
    elif img.shape[2] == 3:
        img = cv2.cvtColor(img, cv2.COLOR_BGR2BGRA)
    return cv2.cvtColor(img, cv2.COLOR_BGRA2RGBA)


def save_rgba(path, rgba):
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    Image = _pil()
    if Image is not None:
        Image.fromarray(rgba, "RGBA").save(path, optimize=True)
        return
    cv2 = _cv2()
    cv2.imwrite(path, cv2.cvtColor(rgba, cv2.COLOR_RGBA2BGRA))


def png_size(path):
    """(w, h) from a PNG's header, standard library only."""
    with open(path, "rb") as f:
        head = f.read(24)
    if head[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError(f"{path} isn't a PNG")
    return int.from_bytes(head[16:20], "big"), int.from_bytes(head[20:24], "big")


def pixel_hash(rgba):
    h = hashlib.sha256()
    h.update(f"{rgba.shape[1]}x{rgba.shape[0]}".encode())
    h.update(rgba.tobytes())
    return h.hexdigest()[:16]


def resize(rgba, w, h):
    Image = _pil()
    np = _np()
    if Image is not None:
        # premultiply so the transparent edge doesn't bleed its (invisible) color in
        im = Image.fromarray(rgba, "RGBA").convert("RGBa").resize((w, h), Image.LANCZOS).convert("RGBA")
        return np.array(im, dtype=np.uint8)
    cv2 = _cv2()
    return cv2.resize(rgba, (w, h), interpolation=cv2.INTER_AREA)


# ── finding the pieces ───────────────────────────────────────────────────────
def foreground(rgba, mode="auto", alpha_min=16, tol=32):
    """(mask of the art, rgba with the background keyed out, the mode used, a warning or None)"""
    np = _np()
    a = rgba[..., 3]
    border = np.concatenate([rgba[0], rgba[-1], rgba[:, 0], rgba[:, -1]])
    if mode == "auto":
        mode = "alpha" if (border[:, 3] < alpha_min).mean() > 0.5 else "background"
    if mode == "alpha":
        return a >= alpha_min, rgba, mode, None
    warn = None
    # a drawn checkerboard ("fake transparency") has two colors taking turns round the edge
    q = (border[:, :3] // 24).astype(np.int32)
    keys, counts = np.unique(q[:, 0] * 10000 + q[:, 1] * 100 + q[:, 2], return_counts=True)
    if len(counts) >= 2:
        top = np.sort(counts)[::-1]
        if top[1] >= 0.25 * len(border):
            warn = ("the background looks like a drawn checkerboard, not real transparency: "
                    "download a transparent PNG from ForgeGUI, or the checks get cut as art")
    bg = np.median(border[:, :3], axis=0)
    dist = np.abs(rgba[..., :3].astype(np.int16) - bg.astype(np.int16)).max(axis=2)
    mask = (dist > tol) & (a >= alpha_min)
    keyed = rgba.copy()
    soft = np.clip((dist.astype(np.float32) - tol / 2) / (tol / 2), 0, 1)
    keyed[..., 3] = (a.astype(np.float32) * soft + 0.5).astype(np.uint8)
    return mask, keyed, mode, warn


def dilate(mask, gap, cv2=None):
    np = _np()
    if gap <= 0:
        return mask.copy()
    if cv2 is not None:
        k = np.ones((2 * gap + 1, 2 * gap + 1), np.uint8)
        return cv2.dilate(mask.astype(np.uint8), k) > 0
    out = mask.copy()
    for axis in (0, 1):  # a square: along rows, then along columns
        grown = out.copy()
        for s in range(1, gap + 1):
            if axis == 0:
                grown[s:] |= out[:-s]
                grown[:-s] |= out[s:]
            else:
                grown[:, s:] |= out[:, :-s]
                grown[:, :-s] |= out[:, s:]
        out = grown
    return out


def label(mask, cv2=None):
    """(labels: int32 image, 0 = none, 1..n), 8-connected."""
    np = _np()
    if cv2 is not None:
        n, lab = cv2.connectedComponents(mask.astype(np.uint8), connectivity=8)
        return lab.astype(np.int32), n - 1
    # runs of each row, joined to the overlapping (or diagonally touching) runs of the row above
    h, w = mask.shape
    d = np.diff(np.pad(mask, ((0, 0), (1, 1))).astype(np.int8), axis=1)
    starts = np.argwhere(d == 1)
    ends = np.argwhere(d == -1)
    parent = list(range(len(starts)))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    rows = {}
    for i, (y, x) in enumerate(starts):
        rows.setdefault(int(y), []).append(i)
    for y, cur in rows.items():
        prev = rows.get(y - 1)
        if not prev:
            continue
        j = 0
        for i in cur:
            s2, e2 = starts[i][1], ends[i][1]
            while j < len(prev) and ends[prev[j]][1] < s2:
                j += 1
            k = j
            while k < len(prev) and starts[prev[k]][1] <= e2:
                ra, rb = find(i), find(prev[k])
                if ra != rb:
                    parent[max(ra, rb)] = min(ra, rb)
                k += 1
    lab = np.zeros((h, w), np.int32)
    ids = {}
    for i, (y, x) in enumerate(starts):
        r = find(i)
        if r not in ids:
            ids[r] = len(ids) + 1
        lab[y, x:ends[i][1]] = ids[r]
    return lab, len(ids)


def reading_order(boxes):
    """indices of boxes (x0, y0, x1, y1) in reading order: rows top to bottom, left to right"""
    order = sorted(range(len(boxes)), key=lambda i: (boxes[i][1], boxes[i][0]))
    rows = []
    for i in order:
        x0, y0, x1, y1 = boxes[i]
        cy = (y0 + y1) / 2
        for row in rows:
            if row["y0"] <= cy <= row["y1"]:
                row["items"].append(i)
                row["y1"] = max(row["y1"], y1)
                break
        else:
            rows.append({"y0": y0, "y1": y1, "items": [i]})
    out = []
    for row in rows:
        out += sorted(row["items"], key=lambda i: boxes[i][0])
    return out


def find_pieces(rgba, mode="auto", alpha_min=16, tol=32, gap=4, min_area=64, use_cv=True):
    """[{ box: (x0, y0, x1, y1) in the sheet, rgba: the trimmed piece }], the mode, a warning"""
    np = _np()
    cv2 = _cv2(use_cv)
    mask, keyed, mode, warn = foreground(rgba, mode, alpha_min, tol)
    grown = dilate(mask, gap, cv2)
    lab, n = label(grown, cv2)
    pieces, boxes = [], []
    for k in range(1, n + 1):
        own = (lab == k) & mask
        area = int(own.sum())
        if area < min_area:
            continue
        piece = keyed.copy()
        piece[..., 3] = np.where(lab == k, piece[..., 3], 0)  # the neighbours' pixels go
        ys, xs = np.nonzero(piece[..., 3])
        if len(xs) == 0:
            continue
        x0, x1, y0, y1 = int(xs.min()), int(xs.max()) + 1, int(ys.min()), int(ys.max()) + 1
        cut = piece[y0:y1, x0:x1].copy()
        cut[cut[..., 3] == 0] = 0  # fully transparent pixels carry no color (smaller, steadier files)
        pieces.append({"box": (x0, y0, x1, y1), "rgba": cut, "area": area})
        boxes.append((x0, y0, x1, y1))
    return [pieces[i] for i in reading_order(boxes)], mode, warn


# ── the nine-slice centre ────────────────────────────────────────────────────
def _band(scores, tol, n):
    """(start, end) of the columns (rows) that stretch: the longest run of neighbour differences
    under tol (ties: the one nearest the middle), as [start, end) in pixels; None if too short"""
    runs, start = [], None
    for i, s in enumerate(list(scores) + [tol + 1]):
        if s <= tol and start is None:
            start = i
        elif s > tol and start is not None:
            runs.append((start, i - 1))
            start = None
    if not runs:
        return None
    mid = (n - 1) / 2
    best = max(runs, key=lambda r: (r[1] - r[0], -abs((r[0] + r[1] + 1) / 2 - mid)))
    a, b = best[0], best[1] + 2  # diffs a..b-2 join columns a..b-1
    # (a round icon's middle columns are nearly alike too, but only for a few pixels: a panel's or
    # a button's stretch is a good part of it)
    if b - a < max(3, 0.25 * n):
        return None
    return a, b


def auto_slice(rgba, tol=12.0, blur=2):
    """[x0, y0, x1, y1] (the nine-slice centre, Roblox's SliceCenter) or None (keep the aspect)"""
    np = _np()
    h, w = rgba.shape[:2]
    if w < 6 or h < 6:
        return None
    a = rgba.astype(np.float32)
    a[..., :3] *= a[..., 3:4] / 255.0  # premultiplied: an invisible pixel's color doesn't count

    def smooth(arr, axis):
        # a box blur along `axis` (noise and grain don't break a stretch; shapes still do)
        k = 2 * blur + 1
        pad = [(0, 0)] * arr.ndim
        pad[axis] = (blur, blur)
        c = np.cumsum(np.pad(arr, pad, mode="edge"), axis=axis, dtype=np.float64)
        c = np.concatenate([np.zeros_like(np.take(c, [0], axis=axis)), c], axis=axis)
        hi = np.take(c, range(k, c.shape[axis]), axis=axis)
        lo = np.take(c, range(0, c.shape[axis] - k), axis=axis)
        return ((hi - lo) / k).astype(np.float32)

    def scores(arr, along):
        # how different each column (along=1) or row (along=0) is from the next one
        s = smooth(arr, 1 - along)
        d = np.abs(np.diff(s, axis=along)).max(axis=2)
        return np.percentile(d, 98, axis=1 - along)

    bx = _band(scores(a, 1), tol, w)
    by = _band(scores(a, 0), tol, h)
    if not bx or not by:
        return None
    return [bx[0], by[0], bx[1], by[1]]


def slice_ok(s, w, h):
    if s is None:
        return True
    if not (isinstance(s, (list, tuple)) and len(s) == 4 and all(isinstance(v, (int, float)) for v in s)):
        return False
    x0, y0, x1, y1 = s
    return 0 <= x0 < x1 <= w and 0 <= y0 < y1 <= h and not (x0 == 0 and x1 == w and y0 == 0 and y1 == h)


def auto_scale(s, w, h, use):
    if not s:
        return 1
    inset = max(s[0], s[1], w - s[2], h - s[3])
    target = 12 if use == "button" else 16
    return 1 if inset <= target else round(target / inset, 3)


def guess_use(s, w, h):
    if not s:
        return "icon"
    return "button" if w / h >= 2.2 and h <= 200 else "panel"


# ── commands ─────────────────────────────────────────────────────────────────
def cmd_split(args):
    np = _np()
    root = os.path.abspath(args.root)
    man = load_manifest(root)
    rgba = load_rgba(args.sheet)
    pieces, mode, warn = find_pieces(rgba, args.mode, args.alpha, args.tol, args.gap, args.min_area, not args.no_cv)
    if warn:
        print("  ! " + warn)
    into = args.into or re.sub(r"[^a-z0-9_]+", "_", os.path.splitext(os.path.basename(args.sheet))[0].lower()).strip("_") or "sheet"
    if os.path.isabs(into) or ".." in into.replace("\\", "/").split("/"):
        sys.exit("--into is a folder inside the art folder (by screen or piece), e.g. prompt")
    names = [n.strip() for n in (args.names or "").split(",") if n.strip()]
    prefix = args.prefix or re.sub(r"[^a-z0-9_]", "_", into.replace("/", "_"))
    if len(names) > len(pieces):
        print(f"  ! {len(names)} names for {len(pieces)} pieces: the last {len(names) - len(pieces)} aren't used")
    report = []
    for i, pc in enumerate(pieces):
        name = names[i] if i < len(names) else f"{prefix}_{i + 1}"
        if not NAME.match(name):
            sys.exit(f"'{name}' can't be a piece name: lower case letters, digits and _, starting with a letter")
        cut = pc["rgba"]
        h, w = cut.shape[:2]
        if max(w, h) > args.max:
            k = args.max / max(w, h)
            w, h = max(1, round(w * k)), max(1, round(h * k))
            cut = resize(cut, w, h)
        old = dict(man["pieces"].get(name) or {})  # as it was (a slot, an earlier cut, or nothing)
        use = args.use if args.use != "auto" else old.get("use")
        s = None if use == "icon" else auto_slice(cut, args.slice_tol)
        slice_set = old.get("sliceSet") or "auto"
        if slice_set == "hand":
            if slice_ok(old.get("slice"), w, h):
                s = old.get("slice")
            else:
                print(f"  ! {name}: its hand-set slice {old.get('slice')} doesn't fit {w}x{h} any more; worked out again")
                slice_set = "auto"
        use = use or guess_use(s, w, h)
        rel = f"{into}/{name}.png"
        digest = pixel_hash(cut)
        p = piece_defaults(dict(old))
        if p.get("hash") and p["hash"] != digest and int(p.get("id") or 0) > 0:
            print(f"  ! {name}: new pixels, so its id {p['id']} is dropped: publish it again")
            p["id"] = 0
            p.pop("decal", None)
        p.update({"file": rel, "size": [w, h], "slice": s, "sliceSet": slice_set, "use": use, "hash": digest})
        # (a piece's first PNG gets corners sized for the screen; a re-cut keeps what was chosen)
        if not old.get("file") or not old.get("sliceScale"):
            p["sliceScale"] = auto_scale(s, w, h, use)
        man["pieces"][name] = p
        if not args.dry_run:
            save_rgba(os.path.join(root, rel), cut)
        report.append({"name": name, "file": rel, "box": list(pc["box"]), "size": [w, h], "slice": s, "use": use, "sliceScale": p["sliceScale"], "hash": digest})
        print(f"  {name:<22} {w}x{h:<6} {use:<7} slice {s if s else '-'}  <- sheet {list(pc['box'])}")
    print(f"{len(pieces)} piece(s) from {args.sheet} ({mode} mode)" + ("  [dry run: nothing written]" if args.dry_run else ""))
    if not args.dry_run:
        save_manifest(root, man)
        write_luau(man, args.luau)
    if args.json:
        print("JSON " + json.dumps({"mode": mode, "warning": warn, "pieces": report}))


def need_piece(man, name):
    if name not in man["pieces"]:
        sys.exit(f"no piece '{name}' in the manifest (uiart.py list)")
    return piece_defaults(man["pieces"][name])


def cmd_slice(args):
    root = os.path.abspath(args.root)
    man = load_manifest(root)
    p = need_piece(man, args.name)
    w, h = p["size"]
    if args.value == "auto":
        if not p["file"]:
            sys.exit(f"{args.name} has no PNG yet")
        p["slice"] = None if p["use"] == "icon" else auto_slice(load_rgba(os.path.join(root, p["file"])))
        p["sliceSet"] = "auto"
    elif args.value == "none":
        p["slice"], p["sliceSet"] = None, "hand"
    else:
        try:
            s = [int(v) for v in args.value.split(",")]
        except ValueError:
            s = None
        if not s or not slice_ok(s, w, h):
            sys.exit(f"a slice is x0,y0,x1,y1 with 0 <= x0 < x1 <= {w} and 0 <= y0 < y1 <= {h}")
        p["slice"], p["sliceSet"] = s, "hand"
    if args.scale is not None:
        p["sliceScale"] = args.scale
    save_manifest(root, man)
    write_luau(man, args.luau)
    print(f"  {args.name}: slice {p['slice']} ({p['sliceSet']}), sliceScale {p['sliceScale']}")


def set_ids(root, luau, pairs, decals=None):
    man = load_manifest(root)
    for name, image_id in pairs.items():
        p = need_piece(man, name)
        p["id"] = int(image_id)
        if decals and decals.get(name):
            p["decal"] = int(decals[name])
    save_manifest(root, man)
    write_luau(man, luau)
    return man


def cmd_set(args):
    pairs = {}
    for item in args.pairs:
        name, _, value = item.partition("=")
        if not value.isdigit():
            sys.exit(f"set takes NAME=ID: {item}")
        pairs[name] = int(value)
    set_ids(os.path.abspath(args.root), args.luau, pairs)
    for name, v in pairs.items():
        print(f"  {name} = {v}")


def cmd_sync(args):
    root = os.path.abspath(args.root)
    man = load_manifest(root)
    took = 0
    for name, image_id in luau_ids(args.luau).items():
        p = man["pieces"].get(name)
        if p is not None and image_id > 0 and int(p.get("id") or 0) != image_id:
            print(f"  {name}: {p.get('id') or 0} -> {image_id} (from {shown(args.luau)})")
            p["id"] = image_id
            took += 1
    save_manifest(root, man)
    write_luau(man, args.luau)
    print(f"took {took} id(s) from UiArt.luau; wrote the manifest and UiArt.luau")


def problems(root, luau_path):
    out = []
    man = load_manifest(root)
    if man.get("format") != FORMAT:
        out.append(f"manifest format is {man.get('format')!r}, expected {FORMAT!r}")
    pieces = man["pieces"]
    for name, raw in sorted(pieces.items()):
        p = piece_defaults(dict(raw))
        if not NAME.match(name):
            out.append(f"{name}: not a usable name")
        if p["use"] not in USES:
            out.append(f"{name}: use {p['use']!r} isn't one of {USES}")
        w, h = p["size"]
        if p["file"]:
            path = os.path.join(root, p["file"])
            if not os.path.isfile(path):
                out.append(f"{name}: {p['file']} is missing")
            else:
                try:
                    if list(png_size(path)) != [w, h]:
                        out.append(f"{name}: {p['file']} is {png_size(path)}, the manifest says {w}x{h}")
                except ValueError as e:
                    out.append(f"{name}: {e}")
            if max(w, h) > MAX_SIDE:
                out.append(f"{name}: {w}x{h} is over {MAX_SIDE} px (Roblox shrinks it): cut it again")
        elif int(p["id"] or 0) > 0 and not (w and h):
            out.append(f"{name}: published but has no size (add its PNG)")
        if p["slice"] is not None and not slice_ok(p["slice"], w, h):
            out.append(f"{name}: slice {p['slice']} doesn't fit {w}x{h}")
        if not (isinstance(p["sliceScale"], (int, float)) and 0 < p["sliceScale"] <= 4):
            out.append(f"{name}: sliceScale {p['sliceScale']} is out of range (0, 4]")
        seen, f = {name}, p["fallback"]
        while f:
            if f not in pieces:
                out.append(f"{name}: falls back to '{f}', which isn't a piece")
                break
            if f in seen:
                out.append(f"{name}: its fallbacks go round in a loop")
                break
            seen.add(f)
            f = pieces[f].get("fallback")
        t = p["tint"]
        if t is not None and not (isinstance(t, str) and re.match(r"^[a-zA-Z]+$", t) or isinstance(t, list) and len(t) == 3 and all(isinstance(v, int) and 0 <= v <= 255 for v in t)):
            out.append(f"{name}: tint {t!r} is neither a Theme color name nor [r, g, b]")
    if not os.path.isfile(luau_path):
        out.append(f"{shown(luau_path)} is missing: run uiart.py sync")
    else:
        with open(luau_path, encoding="utf-8") as f:
            if f.read() != luau_source(man):
                out.append(f"{shown(luau_path)} doesn't match the manifest: run uiart.py sync")
    return out


def cmd_check(args):
    found = problems(os.path.abspath(args.root), args.luau)
    for line in found:
        print("  FAIL  " + line)
    if found:
        sys.exit(1)
    n = len(load_manifest(os.path.abspath(args.root))["pieces"])
    print(f"  ok    {n} piece(s): the manifest, the PNGs and UiArt.luau agree")


def cmd_list(args):
    man = load_manifest(os.path.abspath(args.root))
    for name, raw in sorted(man["pieces"].items()):
        p = piece_defaults(dict(raw))
        print(f"  {name:<22} id {p['id']:<12} {p['use']:<7} {'x'.join(str(v) for v in p['size']):<10} "
              f"slice {p['slice'] or '-'} ({p['sliceSet']}, x{p['sliceScale']})  {p['file'] or '(no PNG yet)'}")


def cmd_upload(args):
    sys.path.insert(0, os.path.join(REPO, "tools", "vfx"))
    import upload_textures as up  # the Open Cloud helpers the effect textures use
    root = os.path.abspath(args.root)
    man = load_manifest(root)
    key = os.environ.get("ROBLOX_API_KEY") or ""

    def need_key():
        if not key and not args.dry_run:
            sys.exit("set ROBLOX_API_KEY to an Open Cloud API key with Assets read/write permission")

    if args.resolve:
        need_key()
        for name, p in sorted(man["pieces"].items()):
            if p.get("decal") and (not args.names or name in args.names):
                image_id, why = up.image_of_decal(p["decal"], key)
                if image_id:
                    set_ids(root, args.luau, {name: image_id})
                    print(f"  {name}: decal {p['decal']} -> image {image_id}")
                else:
                    print(f"  ! {name}: decal {p['decal']}: {why}")
        return
    if not (args.user or args.group):
        sys.exit("say who owns the art: --user <id> or --group <id>")
    creator = {"userId": str(args.user)} if args.user else {"groupId": str(args.group)}
    todo = [n for n, p in sorted(man["pieces"].items()) if p.get("file") and (not args.names or n in args.names)]
    if not todo:
        print("nothing to upload: no piece has a PNG yet (uiart.py split)")
        return
    if not args.force and all(int(man["pieces"][n].get("id") or 0) > 0 for n in todo):
        print("nothing to upload: every piece with a PNG has its id (--force to upload again)")
        return
    need_key()
    for name in todo:
        p = man["pieces"][name]
        if int(p.get("id") or 0) > 0 and not args.force:
            print(f"  {name}: already {p['id']} (--force to upload again)")
            continue
        path = os.path.join(root, p["file"])
        req = {"assetType": "Decal", "displayName": f"BitLeveling UI {name}",
               "description": f"BitLeveling UI art piece '{name}' (tools/ui/art).", "creationContext": {"creator": creator}}
        content = open(path, "rb").read()
        print(f"POST {up.API}/assets  {p['file']} ({len(content) // 1024} KB)")
        if args.dry_run:
            print("  request:", json.dumps(req))
            continue
        body, ctype = up.multipart({"request": json.dumps(req)}, {"fileContent": (name + ".png", content, "image/png")})
        status, res = up.request("POST", f"{up.API}/assets", key, body, ctype)
        if status >= 300:
            print(f"  ! refused ({status}): {res}")
            continue
        op = res.get("path") or res.get("operationId")
        decal = (res.get("response") or {}).get("assetId")
        for _ in range(60):
            if decal or res.get("done"):
                decal = decal or (res.get("response") or {}).get("assetId")
                break
            time.sleep(2)
            status, res = up.request("GET", f"{up.API}/{op if str(op).startswith('operations/') else 'operations/' + str(op)}", key)
            if status >= 300:
                break
        if not decal:
            print(f"  ! {name}: not processed in time; last answer: {res}")
            continue
        image_id = None
        for attempt in range(5):
            image_id, why = up.image_of_decal(decal, key)
            if image_id:
                break
            time.sleep(3 + attempt * 3)
        man = set_ids(root, args.luau, {name: image_id or 0}, {name: decal})
        print(f"  {name}: decal {decal} -> image {image_id}" if image_id else
              f"  ! {name}: decal {decal}, image id not found yet; run `uiart.py upload --resolve` later")


# ── the synthetic sample sheet (tests/fixtures/ui_art) ───────────────────────
def _rounded(w, h, r, ss=4):
    """coverage (h, w) of a rounded rectangle, supersampled"""
    np = _np()
    ys = (np.arange(h * ss) + 0.5) / ss
    xs = (np.arange(w * ss) + 0.5) / ss
    X, Y = np.meshgrid(xs, ys)
    cx = np.clip(X, r, w - r)
    cy = np.clip(Y, r, h - r)
    inside = ((X - cx) ** 2 + (Y - cy) ** 2) <= r * r
    return inside.reshape(h, ss, w, ss).mean(axis=(1, 3))


def _put(sheet, x, y, rgb, cover):
    """paint color `rgb` (h, w, 3 or 3) at coverage `cover` (h, w) over sheet[y:, x:], alpha over"""
    np = _np()
    h, w = cover.shape
    dst = sheet[y:y + h, x:x + w].astype(np.float32)
    src_a = cover[..., None]
    rgb = np.broadcast_to(np.asarray(rgb, np.float32), (h, w, 3))
    da = dst[..., 3:4] / 255
    out_a = src_a + da * (1 - src_a)
    col = (rgb * src_a + dst[..., :3] * da * (1 - src_a)) / np.maximum(out_a, 1e-6)
    sheet[y:y + h, x:x + w, :3] = np.clip(col + 0.5, 0, 255).astype(np.uint8)
    sheet[y:y + h, x:x + w, 3] = np.clip(out_a[..., 0] * 255 + 0.5, 0, 255).astype(np.uint8)


def sample_sheet(background=False):
    """240x150: a panel (96x64), a button (112x36), an icon (40x40), a gem (24x24) and a 2x2
    speck that is too small to be a piece; on transparency, or on a flat background"""
    np = _np()
    rng = np.random.default_rng(7)
    W, H = 240, 150
    sheet = np.zeros((H, W, 4), np.uint8)
    # the panel: navy glass lit from above, a mana-blue rim, gold corner brackets
    pw, ph = 96, 64
    grad = np.linspace(0, 1, ph)[:, None, None]
    fill = np.array([25, 32, 56], np.float32) * (1 - grad) + np.array([14, 18, 32], np.float32) * grad
    fill = np.broadcast_to(fill, (ph, pw, 3)) + rng.integers(-3, 4, (ph, pw, 3))
    _put(sheet, 8, 8, [110, 170, 255], _rounded(pw, ph, 8))
    _put(sheet, 10, 10, fill[2:-2, 2:-2], _rounded(pw - 4, ph - 4, 6))
    arm, t, ins = 14, 3, 3
    for bx, by in ((0, 0), (1, 0), (0, 1), (1, 1)):
        x = 8 + (ins if bx == 0 else pw - ins - arm)
        y = 8 + (ins if by == 0 else ph - ins - arm)
        hx = 8 + (ins if bx == 0 else pw - ins - t)
        hy = 8 + (ins if by == 0 else ph - ins - t)
        _put(sheet, x, hy, [255, 206, 110], np.ones((t, arm)))
        _put(sheet, hx, y, [255, 206, 110], np.ones((arm, t)))
    # the button: accent, its top half lighter, a darker rim
    bw, bh = 112, 36
    _put(sheet, 120, 14, [34, 64, 128], _rounded(bw, bh, 6))
    face = np.zeros((bh - 4, bw - 4, 3), np.float32)
    face[: (bh - 4) // 2] = [172, 210, 255]
    face[(bh - 4) // 2:] = [110, 170, 255]
    _put(sheet, 122, 16, face, _rounded(bw - 4, bh - 4, 4))
    # the icon: a white diamond with a dark rim (it doesn't stretch)
    s = 40
    ys, xs = np.mgrid[0:s * 4, 0:s * 4] + 0.5
    d = (np.abs(xs / 4 - s / 2) + np.abs(ys / 4 - s / 2))
    outer = (d <= s / 2).reshape(s, 4, s, 4).mean(axis=(1, 3))
    inner = (d <= s / 2 - 4).reshape(s, 4, s, 4).mean(axis=(1, 3))
    _put(sheet, 20, 94, [40, 44, 60], outer)
    _put(sheet, 20, 94, [240, 244, 255], inner)
    # the gem: a disc
    g = 24
    ys, xs = np.mgrid[0:g * 4, 0:g * 4] + 0.5
    disc = (((xs / 4 - g / 2) ** 2 + (ys / 4 - g / 2) ** 2) <= (g / 2) ** 2).reshape(g, 4, g, 4).mean(axis=(1, 3))
    _put(sheet, 92, 102, [214, 60, 80], disc)
    # a speck (2x2): too small to be a piece
    _put(sheet, 210, 130, [255, 255, 255], np.ones((2, 2)))
    if background:
        bg = np.zeros_like(sheet)
        bg[..., :3] = [236, 236, 230]
        bg[..., 3] = 255
        a = sheet[..., 3:4].astype(np.float32) / 255
        bg[..., :3] = np.clip(sheet[..., :3] * a + bg[..., :3] * (1 - a) + 0.5, 0, 255).astype(np.uint8)
        sheet = bg
    return sheet


def cmd_sample(args):
    save_rgba(args.out, sample_sheet(args.background))
    print(f"wrote {args.out}")


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--root", default=ART_ROOT, help="the art folder (default tools/ui/art)")
    ap.add_argument("--luau", default=LUAU, help="the image list to write (default src/shared/Hunter/UiArt.luau)")
    sub = ap.add_subparsers(dest="cmd", required=True)
    sp = sub.add_parser("split", help="cut a sheet into pieces")
    sp.add_argument("sheet")
    sp.add_argument("--into", help="the sub-folder of the art folder (default: the sheet's name)")
    sp.add_argument("--names", help="the pieces' names, comma-separated, in reading order")
    sp.add_argument("--prefix", help="names for pieces past --names: <prefix>_<n>")
    sp.add_argument("--use", default="auto", choices=("auto",) + USES)
    sp.add_argument("--mode", default="auto", choices=("auto", "alpha", "background"))
    sp.add_argument("--alpha", type=int, default=16, help="alpha that counts as art (0-255)")
    sp.add_argument("--tol", type=int, default=32, help="background mode: how far from the background color is art")
    sp.add_argument("--gap", type=int, default=4, help="bits closer than this many px are one piece")
    sp.add_argument("--min-area", type=int, default=64, help="smaller bits (px) are specks, dropped")
    sp.add_argument("--max", type=int, default=MAX_SIDE, help="the longest side a piece may have")
    sp.add_argument("--slice-tol", type=float, default=12.0, help="how alike neighbouring columns must be to stretch")
    sp.add_argument("--no-cv", action="store_true", help="don't use OpenCV even if it's there")
    sp.add_argument("--dry-run", action="store_true")
    sp.add_argument("--json", action="store_true", help="also print what was cut as one JSON line")
    sl = sub.add_parser("slice", help="set a piece's nine-slice centre by hand")
    sl.add_argument("name")
    sl.add_argument("value", help="x0,y0,x1,y1 | auto | none")
    sl.add_argument("--scale", type=float, help="and its sliceScale")
    st = sub.add_parser("set", help="write image ids by hand")
    st.add_argument("pairs", nargs="+", metavar="NAME=ID")
    sub.add_parser("sync", help="take ids the plugin wrote into UiArt.luau, then rewrite it from the manifest")
    sub.add_parser("check", help="the manifest, the PNGs and UiArt.luau agree")
    sub.add_parser("list")
    up = sub.add_parser("upload", help="publish with Open Cloud (ROBLOX_API_KEY)")
    who = up.add_mutually_exclusive_group()
    who.add_argument("--user", type=int)
    who.add_argument("--group", type=int)
    up.add_argument("--dry-run", action="store_true")
    up.add_argument("--force", action="store_true")
    up.add_argument("--resolve", action="store_true", help="work out the image ids of decals already uploaded")
    up.add_argument("names", nargs="*")
    sa = sub.add_parser("sample", help="draw the synthetic sample sheet")
    sa.add_argument("out")
    sa.add_argument("--background", action="store_true", help="on a flat background instead of transparency")
    args = ap.parse_args(argv)
    args.luau = os.path.abspath(args.luau)
    {"split": cmd_split, "slice": cmd_slice, "set": cmd_set, "sync": cmd_sync, "check": cmd_check,
     "list": cmd_list, "upload": cmd_upload, "sample": cmd_sample}[args.cmd](args)


if __name__ == "__main__":
    main()
