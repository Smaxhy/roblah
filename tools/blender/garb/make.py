"""
MAKES THE GARMENTS: models every piece (p_*.py), shades it and packs it into the place.

    tools/blender/run.sh garb/make.py              every piece -> out/garb.pkl and Hunter/GarbPack
    tools/blender/run.sh garb/make.py tor vesper   only the pieces whose name starts so (the rest
                                                   are kept from the last run)
    tools/blender/run.sh garb/make.py --more       the second pack: the pieces of p_more*.py alone, into files of
                                                   their own (GarbPack/More.luau, MoreGarb01.., MoreFar01..)
    tools/blender/run.sh garb/make.py --late       the late book, p_late*.py alone: GarbPack/Late, LateGarb01, LateFar01
Hunter/GarbPack is an index and data modules in the same form as Hunter/KitPack (Hunter/KitCodec
reads both), with a colour for each vertex. Generated: never edited or merged by hand.
"""
import glob
import hashlib
import importlib
import os
import pickle
import re
import sys
import time

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
import bpy  # noqa: F401,E402  (brings mathutils)
import piece as pc  # noqa: E402

OUT = os.path.join(HERE, "..", "out", "garb.pkl")
DEST = os.path.join(HERE, "..", "..", "..", "src", "shared", "Hunter", "GarbPack")
MODULE_BYTES = 190_000
MORE = "--more" in sys.argv
LATE = "--late" in sys.argv
if MORE or LATE:
    OUT = OUT.replace("garb.pkl", "garb_late.pkl" if LATE else "garb_more.pkl")

# the feminine figure: how the torso's width (and depth) narrows, by height. Hunter/Garb.luau has
# the same numbers (FIGURE) and bends the same meshes with them on the client.
FEM = [(-1.0, 0.98, 1.0), (-0.72, 0.86, 0.94), (-0.30, 0.68, 0.84), (0.1, 0.76, 0.88), (0.5, 0.89, 0.95), (1.0, 0.91, 0.97)]


def fem(P):
    ys = [k[0] for k in FEM]
    x = np.interp(P[:, 1], ys, [k[1] for k in FEM])
    z = np.interp(P[:, 1], ys, [k[2] for k in FEM])
    Q = P.copy()
    Q[:, 0] *= x
    Q[:, 2] *= z
    return Q


def box_of(P):
    lo, hi = P.min(0), P.max(0)
    size = np.maximum(hi - lo, 0.004)
    return (lo + hi) / 2, size


def encode(P, N, C, T):
    import pack_kit as pk

    mid, size = box_of(P)
    # (vertices in the order the triangles first use them)
    order, new = [], {}
    for i in T.reshape(-1).tolist():
        if i not in new:
            new[i] = len(order)
            order.append(i)
    P, N, C = P[order], N[order], C[order]
    T = np.array([[new[i] for i in t] for t in T.tolist()])
    q = np.clip(np.round(((P - mid) / size + 0.5) * 65535), 0, 65535).astype("<u2")
    import struct

    import pack_kit as pk

    out = bytearray(struct.pack("<BBHII", 1, 64, 0, len(P), len(T)))
    for k in range(3):
        out += q[:, k].tobytes()
    ox, oy = pk.octa(N)
    out += ox.tobytes() + oy.tobytes()
    for k in range(3):
        out += C[:, k].tobytes()
    nxt = 0
    for i in T.reshape(-1).tolist():
        if i == nxt:
            out.append(0)
            nxt += 1
        else:
            pk.varint(nxt - i, out)
    raw = bytes(out)
    packed = pk.deflate(raw)
    return {"text": pk.text85(packed), "bytes": len(packed), "raw": len(raw), "nv": len(P), "nt": len(T), "mid": mid, "size": size}


HAIR = os.path.join(HERE, "..", "out", "hair.pickle")


# (a top that hangs out over shaved sides: the crown goes round the top)
OVERHANG = {"hair_curly_fade": 0.96, "hair_high_top": 0.94}


def brow_of(e):
    """how far out a cut stands round the head where a circlet or a crown sits (y 0.2 to 0.6)"""
    g = (np.asarray(e["g"]) / 4095 - 0.5) * np.asarray(e["size"]) + np.asarray(e["mid"])
    m = (g[:, 1] > 0.2) & (g[:, 1] < 0.6)
    g = g[m]
    if len(g) < 12:
        return 0.65
    a, r = np.degrees(np.arctan2(g[:, 0], -g[:, 2])), np.hypot(g[:, 0], g[:, 2])
    out = [np.sort(r[abs(a - c) < 15])[-4:].mean() for c in range(-75, 76, 15) if (abs(a - c) < 15).any()]
    return float(np.percentile(out, 50))


def sides_of(e):
    """where the hair ends beside the face (what hangs from an ear), at the temple (a feather there)
    and at the back (a ribbon)"""
    g = (np.asarray(e["g"]) / 4095 - 0.5) * np.asarray(e["size"]) + np.asarray(e["mid"])
    t = g[np.asarray(e["tri"])]
    w = np.random.default_rng(5).dirichlet((1, 1, 1), 12)  # (points on its faces, not its corners alone)
    p = np.concatenate([g, np.einsum("ij,tjk->tik", w, t).reshape(-1, 3)])
    j = p[(p[:, 1] > -0.15) & (p[:, 1] < 0.2) & (p[:, 2] > -0.68) & (p[:, 2] < -0.42)]
    s = p[(p[:, 1] > 0.08) & (p[:, 1] < 0.6) & (p[:, 2] > -0.57) & (p[:, 2] < -0.2)]
    k = p[(abs(p[:, 0]) < 0.4) & (p[:, 1] > 0.05) & (p[:, 1] < 0.6) & (p[:, 2] > 0)]
    return (float(np.percentile(abs(j[:, 0]), 96)) if len(j) > 20 else 0.62), (float(np.percentile(abs(s[:, 0]), 92)) if len(s) > 20 else 0.62), (float(np.percentile(k[:, 2], 96)) if len(k) > 20 else 0.62)


def encode_hair(e):
    """a haircut: places on a grid of 4096 (no normals: Garb.shape works them out), a shade each, how
    much of a dyed tip (0..15) and whether of a dyed streak; its triangles as the clothes' are"""
    import struct

    import pack_kit as pk

    new, order = {}, []
    for i in e["tri"].reshape(-1).tolist():
        if i not in new:
            new[i] = len(order)
            order.append(i)
    g, c = e["g"][order], e["paint"][order]
    out = bytearray(struct.pack("<BBHII", 3, 0, 0, len(g), len(e["tri"])))
    for k in range(3):
        out += (g[:, k] >> 4).astype(np.uint8).tobytes()
    out += ((g[:, 0] & 15) | ((g[:, 1] & 15) << 4)).astype(np.uint8).tobytes()
    out += (g[:, 2] & 15).astype(np.uint8).tobytes()
    out += c[:, 0].tobytes()
    out += ((c[:, 1] // 17 << 4) | (c[:, 2] > 127)).astype(np.uint8).tobytes()
    nxt = 0
    for i in e["tri"].reshape(-1).tolist():
        i = new[i]
        if i == nxt:
            out.append(0)
            nxt += 1
        else:
            pk.varint(nxt - i, out)
    raw = bytes(out)
    packed = pk.deflate(raw)
    return {"text": pk.text85(packed), "bytes": len(packed), "raw": len(raw), "nv": len(g), "nt": len(e["tri"])}


_GROUPS = {}


def _shade(key):
    ps = _GROUPS[key]
    bvh = pc.bvh_of(ps, key[1])
    return [(p.name, pc.finish(p, bvh)) for p in ps]


def main(want):
    t0 = time.time()
    if "--pack" in sys.argv:  # (only pack what was last modelled)
        return pack(pickle.load(open(OUT, "rb")))
    mine = lambda f: os.path.basename(f).startswith("p_late" if LATE else "p_more")
    fs = sorted(glob.glob(os.path.join(HERE, "p_*.py")))
    if not LATE:
        fs = [f for f in fs if not os.path.basename(f).startswith("p_late")]
    for f in [f for f in fs if not mine(f)]:
        importlib.import_module(os.path.basename(f)[:-3])
    if MORE or LATE:  # (their pieces only: what they borrow from the others stays the others')
        n = len(pc.ORDER)
        for f in [f for f in fs if mine(f)]:
            importlib.import_module(os.path.basename(f)[:-3])
        del pc.ORDER[:n]
    old = {}
    if want and os.path.exists(OUT):
        old = pickle.load(open(OUT, "rb"))
    done = {}
    groups = {}
    for name in pc.ORDER:
        p, _ = pc.PIECES[name]
        if want and name in old and not any(name.startswith(w) or p.group.startswith(w) for w in want):
            continue
        groups.setdefault((p.group, p.limb), [])
    for name in pc.ORDER:
        p, _ = pc.PIECES[name]
        if (p.group, p.limb) in groups:
            groups[(p.group, p.limb)].append(pc.make(name))
    global _GROUPS
    _GROUPS = groups
    import multiprocessing as mp

    with mp.get_context("fork").Pool(3) as pool:
        baked = dict(kv for part in pool.imap_unordered(_shade, list(groups), chunksize=2) for kv in part)
    for (g, limb), ps in groups.items():
        for p in ps:
            fit = p.fit
            if p.limb == "leg" and (p.sway or re.search(r"skirt|robe|tasset|pleat|tail|tabard|apron|flap|_side|_hip", p.name)):
                fit = "skirt"  # (its half of something that goes round both legs)
            done[p.name] = {"limb": p.limb, "fit": fit, "sway": p.sway, "slots": baked[p.name]}
    data = {n: done.get(n) or old[n] for n in pc.ORDER}
    pickle.dump(data, open(OUT, "wb"))
    pack(data)
    print("%d pieces (%d made) in %.1f s" % (len(data), len(done), time.time() - t0))
    for n in done:
        print("  %-24s %s" % (n, "  ".join("%s %d" % (s, len(m[3])) for s, m in done[n]["slots"].items())))


TAGS = ("More", "Late", "Carnival", "Sky")  # (the packs beside the first, by how their files' names begin: carnival_items.py has the last)


def pack(data, tag=None):
    os.makedirs(DEST, exist_ok=True)
    tag = ("More" if MORE else "Late" if LATE else "") if tag is None else tag
    chunks, size = [[]], 0
    index = []
    f = lambda x: ("%.4f" % x).rstrip("0").rstrip(".") if abs(x) > 5e-5 else "0"
    tris = 0
    for name, d in data.items():
        rows = []
        for slot, (P, N, C, T) in d["slots"].items():
            e = encode(P, N, C, T)
            tris += e["nt"]
            if size + len(e["text"]) > MODULE_BYTES and chunks[-1]:
                chunks.append([])
                size = 0
            chunks[-1].append((name + "." + slot, e["text"]))
            size += len(e["text"])
            row = [('"%s"' % slot), '"%sGarb%02d"' % (tag, len(chunks)), str(e["bytes"]), str(e["raw"]), str(e["nv"]), str(e["nt"])] + [f(x) for x in (*e["mid"], *e["size"])]
            if d["limb"] == "torso" and d["fit"] != "stiff":
                m, s = box_of(fem(P))
                row += [f(x) for x in (*m, *s)]
            rows.append("{ " + ", ".join(row) + " }")
        extra = ""
        if d["fit"]:
            extra += ', fit = "%s"' % d["fit"]
        if d["sway"]:
            extra += ', sway = "%s"' % d["sway"]
        index.append('\t\t%s = { limb = "%s"%s, %s },' % (name, d["limb"], extra, ", ".join(rows)))
    # the haircuts (hair_locks.py), a mesh each
    hair = {} if tag else pickle.load(open(HAIR, "rb"))
    hchunks, size, hbytes = [[]], 0, 0
    for role, e in hair.items():
        x = encode_hair(e)
        tris += x["nt"]
        if size + len(x["text"]) > MODULE_BYTES and hchunks[-1]:
            hchunks.append([])
            size = 0
        hchunks[-1].append((role + ".main", x["text"]))
        size += len(x["text"])
        hbytes += len(x["text"])
        row = ['"main"', '"Hair%02d"' % len(hchunks), str(x["bytes"]), str(x["raw"]), str(x["nv"]), str(x["nt"])] + [f(v) for v in (*e["mid"], *e["size"])]
        index.append('\t\t%s = { limb = "head", ear = %.2f, jaw = %.2f, side = %.2f, back = %.2f, brow = %.2f%s, { %s } },' % (role, e["ear"], *sides_of(e), OVERHANG.get(role) or brow_of(e), ", long = true" if e["long"] else "", ", ".join(row)))
    print("%d haircuts, %.2f MB, %d triangles" % (len(hair), hbytes / 1e6, sum(len(e["tri"]) for e in hair.values())))
    # the far shapes (lod.py): what a figure is drawn with from across the street
    import lod

    far, ftris, fchunks, size = [], [0, 0, 0], [[]], 0
    for name, levels in lod.add(data, box_of, tag).items():
        if size > MODULE_BYTES:
            fchunks.append([])
            size = 0
        row = []
        for i, e in enumerate(levels):
            if e is None:
                row.append("false")
                continue
            fchunks[-1].append(("%s@%d" % (name, i + 1), e[0]))
            size += len(e[0])
            ftris[i] += e[4]
            row.append("{ %d, %d, %d, %d }" % e[1:])
        far.append('\t\t["%s"] = { "%sFar%02d", %s },' % (name, tag, len(fchunks), ", ".join(row)))
    for old in glob.glob(os.path.join(DEST, "*.luau")):
        if next((t for t in TAGS if os.path.basename(old).startswith(t)), "") == tag:
            os.remove(old)
    for k, ch in enumerate(fchunks):
        body = ["-- THE FIGURES' FAR SHAPES, PACKED (generated by tools/blender/garb/make.py: don't edit by hand).", "return {"]
        body += ['\t["%s"] = [[%s]],' % c for c in ch] + ["}"]
        open(os.path.join(DEST, "%sFar%02d.luau" % (tag, k + 1)), "w").write("\n".join(body) + "\n")
    for k, ch in enumerate(hchunks if hair else []):
        body = ["-- THE HAIRCUTS, PACKED (generated by tools/blender/garb/make.py: don't edit by hand).", "return {"]
        body += ['\t["%s"] = [[%s]],' % c for c in ch] + ["}"]
        open(os.path.join(DEST, "Hair%02d.luau" % (k + 1)), "w").write("\n".join(body) + "\n")
    for k, ch in enumerate(chunks):
        body = ["-- THE MODELLED GARMENTS, PACKED (generated by tools/blender/garb/make.py: don't edit by hand).", "return {"]
        body += ['\t["%s"] = [[%s]],' % c for c in ch] + ["}"]
        open(os.path.join(DEST, "%sGarb%02d.luau" % (tag, k + 1)), "w").write("\n".join(body) + "\n")
    head = """--[[
	THE MODELLED GARMENTS: the index (generated by tools/blender/garb/make.py: don't edit by hand).
	Each piece rides one limb and is a mesh for each colour slot:
		{ slot, module, packed bytes, unpacked bytes, vertices, triangles, middle x, y, z, size x, y, z
		  [, the same six on the feminine figure (torso)] }
	in the limb's space (a right arm's or leg's; Hunter/Garb mirrors it for the left).
]]
return {
	format = 1,
	pieces = {
"""
    open(os.path.join(DEST, (tag or "init") + ".luau"), "w").write(head + "\n".join(index) + "\n\t},\n\t-- seen from far off (Hunter/GarbFar): { module, mid range, far[, the hair in a crowd] }, each { packed bytes, unpacked bytes, vertices, triangles }\n\tfar = {\n" + "\n".join(far) + "\n\t},\n}\n")
    total = sum(os.path.getsize(p) for p in glob.glob(os.path.join(DEST, tag + "*.luau")))
    print("GarbPack: %d modules, %.2f MB, %d triangles in all (%d at mid range, %d far, %d the hair of a crowd)" % (len(chunks) + len(fchunks), total / 1e6, tris, *ftris))


if __name__ == "__main__":
    main([a for a in sys.argv[1:] if not a.startswith("-")])
