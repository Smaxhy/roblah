#!/usr/bin/env python3
"""
PACK THE EFFECT TEXTURES INTO THE PLACE (BitLeveling): no upload, no Open Cloud key.

    python3 tools/vfx/pack_textures.py            # tools/vfx/out/*.png -> src/shared/Hunter/FxTexturePack/
    python3 tools/vfx/pack_textures.py --check    # decode what's there and compare (exit 1 if stale)
    python3 tools/vfx/pack_textures.py --preview DIR   # the decoded pictures, as the game will see them

The 57 textures tools/vfx/make_textures.py draws are white (or a grey shade) on transparent, so
each one is one or two planes of bytes: its alpha, and (smoke, dust, fire, explosion, scorch,
vortex, leaf, shard, ring_soft) a grey level. Each is

  1. resized for a sprite on screen (PLAN: 32 to 512 px; the 4x4 flipbooks keep 128 px frames),
     with a clear one-pixel border on every sprite and every flipbook frame (so a sprite never
     shows a square edge);
  2. quantised: alpha to 32 levels and grey to 16, with a 4x4 ordered dither so a soft glow
     scaled up stays a ramp (and an alpha of 0 stays exactly 0);
  3. deflated (raw DEFLATE, zlib level 9) and written as base64 in Luau long strings, split over
     a few modules of about 120 KB (Data1, Data2...), with an index (Index.luau): each texture's
     size, planes, where its data is, its length and an Adler-32 of the planes.

client/FxTextures builds them at start with AssetService:CreateEditableImage (FxTexturePack
decodes: base64, inflate, planes to RGBA), a few each frame, and the effects use them wherever
Roblox takes an EditableImage (client/FxSprites). Run this again after make_textures.py.
"""

import base64, math, os, sys, zlib
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
SRC = os.path.join(HERE, "out")
DEST = os.path.join(ROOT, "src", "shared", "Hunter", "FxTexturePack")

# name: size (px, or (w, h)); the build order is this order (the most used first, so a device
# whose memory budget runs out still has the core sprites)
PLAN = [
    ("glow", 64), ("spark", 64), ("hitstar", 256), ("crescent", 256), ("crescent_l", 256), ("cut", (256, 64)), ("flare", 256), ("burst", 256), ("ring", 256), ("streak", 128),
    ("needles", 512), ("ringdash", 512), ("dot", 32), ("ember", 32), ("star", 64), ("shard", 128), ("shockring", 256), ("puff", 128), ("tongue", 128), ("smear", (256, 64)), ("fissure", 256), ("shafts", 256), ("molten", 512), ("shardbed", (512, 256)), ("feather", (64, 128)), ("spray", 512), ("focus", 256), ("ringthin", 512), ("smoke", 512), ("dust", 128),
    ("slash", 256), ("scorch", 256), ("crack", 256), ("ring_soft", 128), ("magic_circle", 512),
    ("glyph_ring", 256), ("rays", 256), ("swirl", 256), ("vortex", 256), ("fire", 512),
    ("explosion", 512), ("flake", 64), ("bubble", 64), ("drip", 64), ("leaf", 64), ("plus", 64),
    ("arc", 128), ("hex", 256), ("lightning", (512, 64)), ("slash_trail", (256, 64)),
    ("trail", (128, 32)), ("beam_energy", (256, 64)), ("web", 128),
    ("speedlines", 256), ("star4", 128), ("hexplate", 128), ("claws", 128),
]
GRID = {"smoke": 4, "fire": 4, "explosion": 4, "shardbed": 2}  # 4x4 flipbooks
# (these run end to end along a beam or a trail: no border cleared across U)
TILE_U = {"lightning", "slash_trail", "trail", "beam_energy"}
ALPHA_LEVELS = 32
GREY_LEVELS = 16
CHUNK = 120_000  # base64 characters a data module, about
BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + 0.5) / 16 - 0.5


def adler32(data: bytes) -> int:
    return zlib.adler32(data) & 0xFFFFFFFF


def quantise(plane: np.ndarray, levels: int, keep_zero: bool) -> np.ndarray:
    """0..255 floats -> 0..255 bytes on `levels` steps, ordered-dithered"""
    h, w = plane.shape
    d = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
    step = 255 / (levels - 1)
    q = np.floor(plane / step + 0.5 + d * 0.9)
    q = np.clip(q, 0, levels - 1)
    out = np.round(q * step).astype(np.uint8)
    if keep_zero:
        out[plane < step * 0.35] = 0
    return out


def clear_border(a: np.ndarray, name: str) -> None:
    h, w = a.shape
    g = GRID.get(name, 1)
    ch, cw = h // g, w // g
    for gy in range(g):
        for gx in range(g):
            y0, x0 = gy * ch, gx * cw
            if name not in TILE_U:
                a[y0:y0 + ch, x0] = 0
                a[y0:y0 + ch, x0 + cw - 1] = 0
            a[y0, x0:x0 + cw] = 0
            a[y0 + ch - 1, x0:x0 + cw] = 0


def planes_of(name: str, size):
    im = Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")
    w, h = size if isinstance(size, tuple) else (size, size)
    g = GRID.get(name, 1)
    if g > 1:
        # (each frame resized on its own, so frames don't bleed into each other)
        fw, fh = im.size[0] // g, im.size[1] // g
        out = Image.new("RGBA", (w, h))
        for gy in range(g):
            for gx in range(g):
                cell = im.crop((gx * fw, gy * fh, (gx + 1) * fw, (gy + 1) * fh)).resize((w // g, h // g), Image.LANCZOS)
                out.paste(cell, (gx * w // g, gy * h // g))
        im = out
    else:
        im = im.resize((w, h), Image.LANCZOS)
    a = np.asarray(im).astype(np.float64)
    alpha = a[..., 3]
    grey = a[..., 0]
    vis = alpha > 8
    mode = "A"
    planes = []
    qa = quantise(alpha, ALPHA_LEVELS, True)
    clear_border(qa, name)
    planes.append(qa)
    if vis.any() and grey[vis].min() < 250:
        mode = "LA"
        fill = float(np.median(grey[vis]))
        gg = np.where(alpha > 2, grey, fill)
        planes.append(quantise(gg, GREY_LEVELS, False))
    return w, h, mode, planes


def lua_long(s: str) -> str:
    lines = [s[i:i + 120] for i in range(0, len(s), 120)]
    return "[[\n" + "\n".join(lines) + "\n]]"


def build():
    entries = []
    total_raw = total_z = total_b64 = 0
    for name, size in PLAN:
        w, h, mode, planes = planes_of(name, size)
        raw = b"".join(p.tobytes() for p in planes)
        co = zlib.compressobj(9, zlib.DEFLATED, -15, 9)
        z = co.compress(raw) + co.flush()
        b64 = base64.b64encode(z).decode("ascii")
        entries.append({"name": name, "w": w, "h": h, "mode": mode, "raw": len(raw), "z": len(z), "b64": b64, "sum": adler32(raw), "grid": GRID.get(name, 1)})
        total_raw += len(raw)
        total_z += len(z)
        total_b64 += len(b64)
    # into modules of about CHUNK characters, in build order
    chunks, cur, size = [], [], 0
    for e in entries:
        if cur and size + len(e["b64"]) > CHUNK:
            chunks.append(cur)
            cur, size = [], 0
        cur.append(e)
        size += len(e["b64"])
    if cur:
        chunks.append(cur)
    os.makedirs(DEST, exist_ok=True)
    for f in os.listdir(DEST):
        if f.startswith("Data") and f.endswith(".luau"):
            os.remove(os.path.join(DEST, f))
    for i, chunk in enumerate(chunks, 1):
        e_names = ", ".join(e["name"] for e in chunk)
        body = [f"-- (generated by tools/vfx/pack_textures.py: {e_names}; deflated planes in base64. Don't edit.)", "return {"]
        for e in chunk:
            e["chunk"] = f"Data{i}"
            body.append(f"\t{e['name']} = {lua_long(e['b64'])},")
        body.append("}")
        with open(os.path.join(DEST, f"Data{i}.luau"), "w", newline="\n") as fh:
            fh.write("\n".join(body) + "\n")
    lines = [
        "--[[",
        "\tTHE EFFECT TEXTURES' INDEX (generated by tools/vfx/pack_textures.py; don't edit). Each:",
        "\t\tw, h     its size in pixels",
        "\t\tmode     \"A\" (white, one plane: alpha) or \"LA\" (two planes: alpha, then grey)",
        "\t\tchunk    the Data module its base64 is in        raw   the planes' length, bytes",
        "\t\tsum      Adler-32 of the planes                  grid  4 = a 4x4 flipbook",
        f"\tTotals: {len(entries)} textures, {total_raw} bytes of planes, {total_z} deflated, {total_b64} base64",
        f"\tcharacters in {len(chunks)} modules; {sum(e['w'] * e['h'] * 4 for e in entries)} bytes as RGBA at run time.",
        "]]",
        "return {",
        "\tformat = 1,",
        f"\talphaLevels = {ALPHA_LEVELS},",
        f"\tgreyLevels = {GREY_LEVELS},",
        "\torder = { " + ", ".join(f'"{e["name"]}"' for e in entries) + " },",
        "\tchunks = { " + ", ".join(f'"Data{i}"' for i in range(1, len(chunks) + 1)) + " },",
        f"\ttotals = {{ raw = {total_raw}, deflated = {total_z}, base64 = {total_b64}, rgba = {sum(e['w'] * e['h'] * 4 for e in entries)} }},",
        "\ttextures = {",
    ]
    for e in entries:
        lines.append(f"\t\t{e['name']} = {{ w = {e['w']}, h = {e['h']}, mode = \"{e['mode']}\", chunk = \"{e['chunk']}\", raw = {e['raw']}, sum = {e['sum']}, grid = {e['grid']} }},")
    lines += ["\t},", "}"]
    with open(os.path.join(DEST, "Index.luau"), "w", newline="\n") as fh:
        fh.write("\n".join(lines) + "\n")
    src_bytes = sum(os.path.getsize(os.path.join(DEST, f)) for f in os.listdir(DEST) if f.startswith("Data") or f == "Index.luau")
    print(f"{len(entries)} textures: {total_raw} bytes of planes -> {total_z} deflated -> {total_b64} base64 in {len(chunks)} modules ({src_bytes} bytes of source)")
    print(f"at run time: {sum(e['w'] * e['h'] * 4 for e in entries)} bytes of RGBA")
    return entries


# ── reading the pack back (the renderer and --check use it) ──
def read_pack(dest=DEST):
    import re
    idx = open(os.path.join(dest, "Index.luau")).read()
    tex = {}
    for m in re.finditer(r"\t\t(\w+) = \{ w = (\d+), h = (\d+), mode = \"(\w+)\", chunk = \"(\w+)\", raw = (\d+), sum = (\d+), grid = (\d+) \}", idx):
        tex[m.group(1)] = {"w": int(m.group(2)), "h": int(m.group(3)), "mode": m.group(4), "chunk": m.group(5), "raw": int(m.group(6)), "sum": int(m.group(7)), "grid": int(m.group(8))}
    data = {}
    for f in os.listdir(dest):
        if f.startswith("Data") and f.endswith(".luau"):
            for m in re.finditer(r"\t(\w+) = \[\[\n(.*?)\n\]\],", open(os.path.join(dest, f)).read(), re.S):
                data[m.group(1)] = m.group(2).replace("\n", "")
    return tex, data


def decode(entry, b64):
    raw = zlib.decompress(base64.b64decode(b64), -15)
    assert len(raw) == entry["raw"], "length"
    assert adler32(raw) == entry["sum"], "checksum"
    w, h = entry["w"], entry["h"]
    a = np.frombuffer(raw[:w * h], np.uint8).reshape(h, w)
    grey = np.frombuffer(raw[w * h:2 * w * h], np.uint8).reshape(h, w) if entry["mode"] == "LA" else np.full((h, w), 255, np.uint8)
    return Image.fromarray(np.dstack([grey, grey, grey, a]), "RGBA")


def main():
    args = sys.argv[1:]
    if "--check" in args:
        tex, data = read_pack()
        bad = 0
        for name, size in PLAN:
            e = tex.get(name)
            if not e or name not in data:
                print("missing", name)
                bad += 1
                continue
            try:
                decode(e, data[name])
            except AssertionError as err:
                print("bad", name, err)
                bad += 1
        print(f"{len(tex)} textures in the pack, {bad} bad")
        sys.exit(1 if bad else 0)
    if "--preview" in args:
        out = args[args.index("--preview") + 1]
        os.makedirs(out, exist_ok=True)
        tex, data = read_pack()
        for name, e in tex.items():
            decode(e, data[name]).save(os.path.join(out, name + ".png"))
        print(out)
        return
    build()


if __name__ == "__main__":
    main()
