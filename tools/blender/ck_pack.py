"""
CHESTS, CASES AND CRYSTALS, THE PACKER (BitLeveling): the designs of ck_chests.py, ck_cases.py and
ck_crystals.py into src/shared/Hunter/ChestPack, for shared/Hunter/ChestLooks: the meshes' text
(Hunter/KitCodec reads them, wk_pack's format), and the same models as Roblox's own shapes
(Hunter/Solids), which stand there first and stay where a place may build no meshes.

    python ck_pack.py look room1,boss out.png [open]     shut, half way, open, from behind
    python ck_pack.py row out.png [ids]                  side by side, as in a hall; and their outlines
    python ck_pack.py solids out.png [ids]               mesh | plain shapes, side by side
    python ck_pack.py plain out.png [ids]                the plain shapes by themselves, opening
    python ck_pack.py pack                               write the pack
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)


def designs():
    out = {}
    for m in ("ck_chests", "ck_cases", "ck_crystals"):
        if os.path.exists(os.path.join(HERE, m + ".py")):
            out.update(__import__(m).ALL)
    return out


def names(a, k):
    D = designs()
    ids = a[k].split(",") if len(a) > k else list(D)
    return {i: D[i]().finish() for i in ids}


def look(ds, out, ks=(0, 0.3, 0.6, 1.0)):
    from PIL import Image, ImageDraw
    from ck_core import picture

    px = (380, 340)
    im = Image.new("RGB", (px[0] * (len(ks) + 1), (px[1] + 16) * len(ds)), (24, 26, 32))
    pen = ImageDraw.Draw(im)
    for r, (id, c) in enumerate(ds.items()):
        lo, hi = c.bounds()
        big = max(hi[0] - lo[0], (hi[1] - lo[1]) * 1.15, 3.4)
        for i, k in enumerate(list(ks) + ["back"]):
            back = k == "back"
            s = c.shapes(0 if back else k)
            t = picture(s, px, big * 1.36, (0, (lo[1] + hi[1]) / 2 + big * 0.06, 0), az=150 if back else -30, el=14 if not back else 20)
            im.paste(t, (i * px[0], r * (px[1] + 16) + 16))
        pen.text((4, r * (px[1] + 16) + 2), "%s   %d triangles, %.1f x %.1f x %.1f" % (id, c.tris(), *(hi - lo)), fill=(235, 235, 240))
    im.save(out)
    print(out, im.size, {i: c.tris() for i, c in ds.items()})


def row(ds, out):
    from PIL import Image
    from ck_core import picture

    px = (300, 300)
    cols = min(5, len(ds))
    rows = (len(ds) + cols - 1) // cols
    im = Image.new("RGB", (px[0] * cols, px[1] * rows * 2), (24, 26, 32))
    for i, c in enumerate(ds.values()):
        s = c.shapes(0)
        for k in range(2):
            t = s if k == 0 else [(v, f, None, (14, 15, 18), "SmoothPlastic") for v, f, *_ in s]
            p = picture(t, px, 9.4, (0, 2.9, 0), az=-24 if k == 0 else 0, el=12 if k == 0 else 4, floor=k == 0, bg=(46, 50, 60) if k == 0 else (190, 196, 206))
            im.paste(p, (i % cols * px[0], (i // cols + rows * k) * px[1]))
    im.save(out)
    print(out, im.size)


# ── the pack ─────────────────────────────────────────────────────────────────
DEST = os.path.join(HERE, "..", "..", "src", "shared", "Hunter", "ChestPack")
MODULE_BYTES = 180_000
KINDS = ("", "metal", "glow", "glass")
STEPS = 45  # (brightness steps of a painted face)


def shade(rgb, t):
    """Hunter/Solids' rule: darker toward a cool shade, lighter toward a warm white"""
    r, g, b = (x / 255 for x in rgb)
    if t <= 1:
        k = 1 - t
        r, g, b = r * (1 - 1.08 * k), g * (1 - 1.04 * k), b * (1 - 0.90 * k)
    else:
        k = min(1, (t - 1) * 1.15)
        r, g, b = r + (1 - r) * k, g + (0.98 - g) * k, b + (0.92 - b) * k
    return tuple(min(1, max(0, x)) for x in (r, g, b))


def groups(c):
    """what becomes one mesh: a joint's faces of one kind; what the game recolours (a slot) by itself"""
    out = {}
    for (j, ink), g in c.g.items():
        i = c.inks[ink]
        out.setdefault((j, i["kind"], i["slot"] or "", ink if i["slot"] else ""), []).append((ink, g))
    return out


def flat(parts, c, slot):
    """welded, in the unit box; the colours painted on its faces (a slot's: only light and dark)"""
    from ck_core import Geo

    V, F, C = [], [], []
    for ink, g in parts:
        o = len(V)
        V += [list(map(float, p)) for p in g.v]
        for f, t in zip(g.f, g.t):
            t = t if isinstance(t, (int, float)) else float(np.mean(t))
            F.append([i + o for i in f])
            C.append((t, t, t) if slot else shade(c.inks[ink]["rgb"], t))
    top = max(1.0, max(max(x) for x in C)) if slot else 1.0
    pal, at, cols, tris = [], {}, [], []
    q = np.round(np.array(V), 4)
    uniq, inv = np.unique(q, axis=0, return_inverse=True)
    inv = inv.reshape(-1)
    for f, x in zip(F, C):
        x = tuple(int(round(min(1, y / top) * STEPS)) * 255 // STEPS for y in x)
        if x not in at:
            if len(pal) >= 230:
                x = min(pal, key=lambda p: sum((a - b) ** 2 for a, b in zip(p, x)))
            else:
                at[x] = len(pal)
                pal.append(x)
        for i in range(1, len(f) - 1):
            a, b, d = inv[f[0]], inv[f[i]], inv[f[i + 1]]
            if len({a, b, d}) < 3 or np.linalg.norm(np.cross(uniq[b] - uniq[a], uniq[d] - uniq[a])) < 1e-7:
                continue
            tris.append((int(a), int(b), int(d)))
            cols.append(at[x])
    t = np.array(tris, dtype=np.int64)
    used = np.unique(t)
    m = np.full(len(uniq), -1)
    m[used] = np.arange(len(used))
    v = uniq[used]
    lo, hi = v.min(0), v.max(0)
    size = np.maximum(hi - lo, 0.004)
    return (v - (lo + hi) / 2) / size, m[t], pal, cols, (lo + hi) / 2, size, top


def fitted(c):
    """the same model as Roblox's own shapes: paint = the ink's number, group = the joint's (kept beside the
    temporary files under what it was made from, so only what changed is fitted again)"""
    import hashlib
    import pickle
    import tempfile

    import fit_solids as FS

    js, inks = list(c.joints), list(c.inks)
    if getattr(c, "plain", None):  # (placed by hand; what lies in it is the same mound in each)
        L = [dict(q) for q in c.plain]
        if "loot" in js and not any(q["group"] == js.index("loot") for q in L):
            v = np.array(c.g[("loot", "gold")].v)
            lo, hi = v.min(0), v.max(0)
            n = len(L)
            w, d = hi[0] - lo[0], hi[2] - lo[2]
            y = c.marks["mouth"][1] - 0.06  # (the box is solid here: what lies in it swells over its rim)
            w, d = w * 0.94, d * 0.94
            c.put("loot", "gold", "Ball", (w, 0.76, d), (0, y, 0), tone=0.85)
            for x, z, rot in ((w * 0.2, d * 0.16, [("x", 24)]), (-w * 0.12, d * 0.26, [("x", 30), ("y", -20)]), (-w * 0.3, -d * 0.05, [("z", 24)])):
                c.pc("loot", "gold", 0.08, 0.48, x, y + 0.36 - 0.5 * abs(x) / w, z, "y", rot=rot, tone=1.3)
            for x, z, a in ((-w * 0.22, d * 0.1, 20), (w * 0.05, d * 0.05, -14), (w * 0.32, -d * 0.02, -30)):
                c.pb("loot", "jewel", 0.28, 0.44, 0.28, x, y + 0.42 - 0.6 * abs(x) / w, z, rot=[("y", 45), ("z", a)])
            L += c.plain[n:]
            del c.plain[n:]
        pal = [FS.ink(i["rgb"], {"": "", "metal": "metal", "glow": "glow", "glass": "clear"}[i["kind"]], i["clear"], i["kind"] == "glow") for i in c.inks.values()]
        # (what counts most first)
        L.sort(key=lambda q: -float(np.sort(q["z"])[1:].prod()) * (3 if q["keep"] else 1))
        return L, pal
    V, T, P, G_, N = [], [], [], [], []
    for (j, ink), g in c.g.items():
        o = len(V)
        V += [list(map(float, p)) for p in g.v]
        for f, t in zip(g.f, g.t):
            t = t if isinstance(t, (int, float)) else float(np.mean(t))
            for i in range(1, len(f) - 1):
                T.append((f[0] + o, f[i] + o, f[i + 1] + o))
                P.append(inks.index(ink))
                G_.append(js.index(j))
                N.append(t)
    look = {"": "", "metal": "metal", "glow": "glow", "glass": "clear"}
    pal = [FS.ink(i["rgb"], look[i["kind"]], i["clear"], i["kind"] == "glow") for i in c.inks.values()]
    loot = js.index("loot") if "loot" in js else -1
    key = hashlib.sha1(repr((np.round(V, 4).tolist(), T, P, G_, np.round(N, 3).tolist(), pal, c.most, open(FS.__file__).read())).encode()).hexdigest()
    at = os.path.join(tempfile.gettempdir(), "ck_solids")
    os.makedirs(at, exist_ok=True)
    f = os.path.join(at, "%s-%s.pickle" % (c.id, key[:16]))
    if os.path.exists(f):
        return pickle.load(open(f, "rb")), pal
    T, P, G_, N = np.array(T), np.array(P), np.array(G_), np.array(N)
    out = []
    # (what lies in it is fitted by itself: it is not seen until it stands open)
    for on, most in ((G_ != loot, c.most), (G_ == loot, 9)):
        if on.any():
            out += FS.fit(V, T[on], P[on], pal, G_[on], N[on], most=most, hard=0.3)
    pickle.dump(out, open(f, "wb"))
    return out, pal


def solids(ds, out):
    """the model and its plain shapes, side by side"""
    from PIL import Image, ImageDraw
    from ck_core import picture

    import fit_solids as FS

    px = (330, 300)
    cols = 3
    rows = (len(ds) + cols - 1) // cols
    im = Image.new("RGB", (px[0] * 2 * cols, px[1] * rows), (24, 26, 32))
    pen = ImageDraw.Draw(im)
    for i, c in enumerate(ds.values()):
        L, pal = fitted(c)
        lo, hi = c.bounds()
        big = max(hi[0] - lo[0], (hi[1] - lo[1]) * 1.15, 3.4)
        gone = list(c.joints).index("loot") if "loot" in c.joints else -1
        n = 0
        for k, s in enumerate((c.shapes(0), FS.draw([q for q in L if q["group"] != gone], pal))):
            n = len(s)
            im.paste(picture(s, px, big * 1.36, (0, (lo[1] + hi[1]) / 2 + big * 0.06, 0), az=-30, el=14), ((i % cols * 2 + k) * px[0], i // cols * px[1]))
        pen.text((i % cols * 2 * px[0] + 4, i // cols * px[1] + 2), "%s: %d triangles | %d shapes" % (c.id, c.tris(), n), fill=(235, 235, 240))
    im.save(out)
    print(out, im.size)


def plain(ds, out):
    """the plain version by itself: shut, opening, open, from behind"""
    from PIL import Image, ImageDraw
    from ck_core import picture

    import fit_solids as FS

    px = (330, 300)
    im = Image.new("RGB", (px[0] * 5, px[1] * len(ds)), (24, 26, 32))
    pen = ImageDraw.Draw(im)
    for r, c in enumerate(ds.values()):
        L, pal = fitted(c)
        js = list(c.joints)
        L = FS.flat(L)
        lo, hi = c.bounds()
        big = max(hi[0] - lo[0], (hi[1] - lo[1]) * 1.15, 3.4)
        for i, k in enumerate((0, 0.3, 0.6, 1.0, "back")):
            P = c.pose(0 if k == "back" else k)
            now = []
            for q in L:
                M = P[js[q["group"]]]
                if M is not None:
                    now.append(dict(q, c=M[:3, :3] @ q["c"] + M[:3, 3], R=M[:3, :3] @ q["R"], twin=None))
            t = picture(FS.draw(now, pal), px, big * 1.36, (0, (lo[1] + hi[1]) / 2 + big * 0.06, 0), az=150 if k == "back" else -30, el=20 if k == "back" else 14)
            im.paste(t, (i * px[0], r * px[1]))
        pen.text((4, r * px[1] + 2), "%s: %d shapes" % (c.id, sum(js[q["group"]] != "loot" for q in L)), fill=(235, 235, 240))
    im.save(out)
    print(out, im.size)


def n3(x):
    return ("%.3f" % x).rstrip("0").rstrip(".") if abs(x) >= 5e-4 else "0"


def pack(ds):
    import fit_solids as FS
    import pack_kit as pk
    import wk_pack as WP

    texts, order, lines = {}, [], []
    seen = {}
    for id, c in ds.items():
        js, inks = list(c.joints), list(c.inks)
        rows = []
        for (j, kind, slot, ink), parts in groups(c).items():
            v, t, pal, cols, mid, size, top = flat(parts, c, slot)
            raw, V, T, _, _ = WP.encode(v, t, pal, cols, size)
            if raw not in seen:
                seen[raw] = "k%d" % (len(order) + 1)
                z = pk.deflate(raw)
                texts[seen[raw]] = '{ %d, %d, %d, %d, %s }' % (len(z), len(raw), len(V), len(T), pk.lua_str(pk.text85(z)))
                order.append(seen[raw])
            rgb = shade(c.inks[ink]["rgb"], top) if slot else (1, 1, 1)
            clear = max(c.inks[i]["clear"] for i, _ in parts)
            rows.append('{ "%s", %d, "%s", "%s", {%s}, {%s}, 0x%02x%02x%02x, %s }' % (seen[raw], js.index(j) + 1, kind, slot, ", ".join(map(n3, mid)), ", ".join(map(n3, size)), *(round(x * 255) for x in rgb), n3(clear)))
        L, pal = fitted(c)
        raw = FS.encode(L, pal)
        z = pk.deflate(raw)
        lo, hi = c.bounds()
        o = ["\t%s = {" % id]
        o.append("\t\tlo = {%s}, hi = {%s}, open = %s, spin = %s," % (", ".join(map(n3, lo)), ", ".join(map(n3, hi)), n3(c.info["open"]), '"%s"' % c.info.get("spin", "")))
        for k in sorted(k for k in c.info if k not in ("open", "spin", "float")):
            o.append("\t\t%s = %s," % (k, '"%s"' % c.info[k] if isinstance(c.info[k], str) else n3(c.info[k])))
        o.append("\t\tjoints = { %s }," % ", ".join('{ "%s", %s }' % (j, ", ".join(map(n3, at))) for j, at in c.joints.items()))
        o.append("\t\tmarks = { %s }," % ", ".join("%s = {%s}" % (k, ", ".join(map(n3, at))) for k, at in c.marks.items()))
        o.append("\t\tinks = { %s }," % ", ".join('{ "%s", 0x%02x%02x%02x, "%s", "%s", %s }' % (k, *i["rgb"], i["kind"], i["slot"] or "", n3(i["clear"])) for k, i in c.inks.items()))
        mv = lambda m: "{ %d, %s, %s, {%s}, {%s}, %s }" % (js.index(m["joint"]) + 1, n3(m["t0"]), n3(m["t1"]), ", ".join(map(n3, m["turn"] or (0, 1, 0, 0))), ", ".join(map(n3, m["shift"] or (0, 0, 0))), "true" if m["gone"] else "false")
        o.append("\t\tmoves = { %s }," % ", ".join(map(mv, c.moves)))
        o.append("\t\tmeshes = {\n%s\n\t\t}," % "\n".join("\t\t\t%s," % r for r in rows))
        o.append("\t\tsolids = { %d, %d, %s }," % (len(z), len(raw), pk.lua_str(pk.text85(z))))
        o.append("\t},")
        lines.append("\n".join(o))
        print("%-10s %5d triangles in %2d meshes, %2d plain shapes" % (id, c.tris(), len(rows), sum(1 if q["twin"] is None else 2 for q in L)))
    os.makedirs(DEST, exist_ok=True)
    head = "-- MADE BY tools/blender/ck_pack.py, never by hand: %s\n"
    pages, now, big = [], [], 0
    for k in order:
        if now and big + len(texts[k]) > MODULE_BYTES:
            pages.append(now)
            now, big = [], 0
        now.append(k)
        big += len(texts[k])
    pages.append(now)
    for i, page in enumerate(pages):
        write("Meshes%d" % (i + 1), head % "chests', cases' and crystals' meshes (Hunter/KitCodec)" + "return {\n" + "\n".join("\t%s = %s," % (k, texts[k]) for k in page) + "\n}\n")
    left = [f for f in os.listdir(DEST) if f.startswith("Meshes") and int(f[6:-5]) > len(pages)]
    if left:
        print("no longer of use, take them away by hand:", left)
    note = "chests, weapon cases and crystals (shared/Hunter/ChestLooks reads this). joints { name, the point it turns about };\n-- inks { name, colour, kind, slot, clear }; moves { joint, from, to, turn, shift, gone }; meshes { mesh, joint, kind, slot, middle, size, colour, clear }; starts: the first mesh of each Meshes module"
    write("init", head % note + "return { format = 1, starts = { %s }, designs = {\n" % ", ".join(page[0][1:] for page in pages) + "\n".join(lines) + "\n} }\n")
    print(len(order), "meshes in", len(pages), "modules,", sum(os.path.getsize(os.path.join(DEST, f)) for f in os.listdir(DEST)) // 1024, "KB")


def write(name, s):
    open(os.path.join(DEST, name + ".luau"), "w").write(s)


if __name__ == "__main__":
    a = sys.argv
    if a[1] == "look":
        look(names(a, 2), a[3])
    elif a[1] == "row":
        row(names(a, 3), a[2])
    elif a[1] == "solids":
        solids(names(a, 3), a[2])
    elif a[1] == "plain":
        plain(names(a, 3), a[2])
    elif a[1] == "pack":
        pack(names(a, 2))
