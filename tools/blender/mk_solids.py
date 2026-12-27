"""
MONSTER KIT, EVERY MONSTER AS ROBLOX'S OWN SHAPES (BitLeveling): what a monster, a boss, a summoned beast and a
ride are drawn with where a place may not build meshes, while their meshes are still coming, and far off
(src/shared/Hunter/MonsterSolidPack, read by Hunter/MonsterSolids). No upload and no permission: balls, rods,
wedges, corner wedges and blocks, fitted to the real mesh in its own colours, each on the joint it moves with.
    python mk_solids.py fit fitted.pkl [ids]        goes on where it was; what changed is done again
    python mk_solids.py write fitted.pkl            the pack, of all that is fitted so far
    python mk_solids.py sheet out.png ids           mesh | near | its first shapes | from afar | the server's blocks
    ids: all | kinds | bosses | rank:E,D | a family | a,b,c          (left out: all, the most met first)
Needs numpy, Pillow and bpy (tools/blender/run.sh makes such a Python), and cc for fit_solids.c.

HOW MANY. NEAR shapes a kind (a boss: what it wears, and as many again of what its rank and its second half
add); the first of them (FIRST) are whole by themselves: every limb is there and reaches its joint. mk_rough
chooses both.

THE PACK. init.luau: format, page = { id = its page }. S01, S02...: the most met first, so whoever is new only
ever reads the first of them.  id = { packed bytes, unpacked bytes, text, how many shapes come first,
"its colours", "its joints" }:
    text      fit_solids.encode's list, painted by numbers; Solids.list reads it
    colours   by those numbers: rrggbb, a * after what glows, ~ after what is seen through
    joints    by group number: a joint's name, and :rank:phase where they aren't 0
"""
import json
import os
import pickle
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import numpy as np

import fit_solids as FS
import mk_kinds as mk
import mk_pack as P
import mk_rough as MR

NEAR = {"kind": 45, "mid": 60, "boss": 90}
FIRST = {"kind": 24, "mid": 36, "boss": 48}
PAGE = 185_000
DEST = os.path.join(P.ROOT, "src", "shared", "Hunter", "MonsterSolidPack")
RANKS = "EDCBAS"


def rank(i):
    """1 (E) to 6: how early it is met"""
    if i in mk.KINDS:
        return mk.KINDS[i]["rank"]
    ids = mk.bossids(i)
    return min((mk.BOSSES[b]["rank"] for b in ids), default=3)


def order(ids):
    """the most met first: kinds of E to C, bosses of those, then the rest"""
    def key(i):
        r, kind = rank(i), i in mk.KINDS
        ride = i.startswith(("ride_", "mount_"))
        return (0 if kind and r <= 3 else 1 if r <= 3 and not ride else 2 if kind else 3 if not ride else 4, r, i)

    return sorted(ids, key=key)


def expand(text):
    out = []
    for t in (text or "all").split(","):
        if t == "all":
            out += list(mk.DESIGNS)
        elif t == "kinds":
            out += [i for i in mk.DESIGNS if i in mk.KINDS]
        elif t == "bosses":
            out += [i for i in mk.DESIGNS if i not in mk.KINDS]
        elif t.startswith("rank:"):
            out += [i for i in mk.DESIGNS if RANKS[rank(i) - 1] in t[5:]]
        elif t in mk.FAMS:
            out += [i for i in mk.FAMS[t] if i in mk.DESIGNS]
        else:
            out.append(t)
    return order(dict.fromkeys(i for i in out if i in mk.DESIGNS))


def model(i):
    """a design as the packer has it: on its feet, with a wrist for what it holds"""
    import mk_stand
    import mk_wrist

    P.MAKE = mk.make
    _, m, e = P.one(i)
    if m is None or e:
        raise ValueError(e)
    mk_stand.stand(m, i not in mk.KINDS)
    mk_wrist.wrists(m, i not in mk.KINDS)
    return m


def solids(i, m=None):
    """{ rows, first (how many rows come first), groups }"""
    m = m or model(i)
    MR.MOST, MR.LAID = NEAR, FIRST
    rows, first, gs = MR.standin(m, MR.size_of(i, mk.KINDS))
    rows = [dict(q, rgb=tuple(int(round(max(0, min(255, x)))) for x in m.slots[q["slot"]])) for q in rows]
    return {"rows": rows, "first": first, "groups": [(m.order[j], r, p) for j, r, p in gs]}


def within(q, p):
    """are points inside a solid, slopes and all?"""
    x = ((p - q["c"]) @ q["R"]) / (np.asarray(q["z"], float) / 2)
    if q["shape"] == "Ball":
        return (x * x).sum(-1) <= 1
    if q["shape"] == "Cylinder":
        return (np.abs(x[..., 0]) <= 1) & (x[..., 1] ** 2 + x[..., 2] ** 2 <= 1)
    on = (np.abs(x) <= 1).all(-1)
    if q["shape"] == "Wedge":
        return on & (x[..., 1] <= x[..., 2])
    if q["shape"] == "CornerWedge":
        return on & (x[..., 1] <= x[..., 0]) & (x[..., 1] <= -x[..., 2])
    return on


def settle(e):
    """nothing hangs in the air: an eye, a tooth or a buckle whose head or belt came out slimmer goes back to its skin"""
    L = [dict(q) for q in e["rows"]]
    F = FS.flat(L)
    far = float(np.linalg.norm(np.ptp(np.array([q["c"] for q in F]), 0))) or 1.0
    size = lambda q: float(np.prod(q["z"]))  # noqa: E731
    t = np.linspace(0, 1, 60)[:, None]
    for q in L:
        small = float(np.min(q["z"]))
        if float(np.max(q["z"])) > 0.16 * far or e["groups"][q["group"]][0].startswith(MR.LOOSE) or (q["look"] in ("glow", "clear") and not q["keep"]):
            continue
        best = None
        for z in F:
            if z["group"] != q["group"] or size(z) < 3 * size(q) or np.allclose(z["c"], q["c"]):
                continue
            way = z["c"] - q["c"]
            on = within(z, q["c"] + way * t)
            if on.any():
                d = float(t[int(np.argmax(on)), 0]) * float(np.linalg.norm(way))
                if best is None or d < best[0]:
                    best = (d, way / max(1e-9, float(np.linalg.norm(way))))
        if best and 0.3 * small < best[0] < 0.17 * far:
            q["c"] = q["c"] + best[1] * (best[0] - 0.2 * small)
    return dict(e, rows=L)


def fit(dst, ids):
    import time

    out = pickle.load(open(dst, "rb")) if os.path.exists(dst) else {}
    ids = expand(ids)
    t0, bad = time.time(), []
    for n, i in enumerate(ids):
        try:
            out[i] = solids(i)
        except Exception as e:  # noqa: BLE001 (one that can't be fitted keeps its blocks: told at the end)
            bad.append("%s: %r" % (i, e))
        if n % 20 == 19 or n == len(ids) - 1:
            pickle.dump(out, open(dst + ".t", "wb"))
            os.replace(dst + ".t", dst)
            print("  %d of %d, %.0f s" % (n + 1, len(ids), time.time() - t0), flush=True)
    for b in bad:
        print("NOT FITTED " + b)


def ink(q):
    return "%02x%02x%02x%s" % (*q["rgb"], "*" if q["look"] == "glow" else "~" if q["look"] == "clear" or q["clear"] > 0.05 else "")


def write(src):
    import pack_kit as pk

    have = pickle.load(open(src, "rb"))
    pages, rows, size, index = [], [], 0, []
    count = total = 0
    for i in order(have):
        e = settle(have[i])
        if not e["rows"]:
            continue
        inks = sorted({ink(q) for q in e["rows"]})
        L = [dict(q, paint=inks.index(ink(q))) for q in e["rows"]]
        raw = FS.encode(L, inks)
        z = pk.deflate(raw)
        js = " ".join(j + (":%d:%d" % (r, p) if r or p else "") for j, r, p in e["groups"])
        row = "\t%s = { %d, %d, %s, %d, \"%s\", \"%s\" }," % (i, len(z), len(raw), pk.lua_str(pk.text85(z)), len(FS.flat(L[: e["first"]])), " ".join(inks), js)
        if size + len(row) > PAGE:
            pages.append(rows)
            rows, size = [], 0
        rows.append(row)
        size += len(row) + 1
        index.append("%s = %d" % (i, len(pages) + 1))
        count += len(FS.flat(L))
    pages.append(rows)
    os.makedirs(DEST, exist_ok=True)
    head = "-- MADE BY tools/blender/mk_solids.py, never by hand: monsters as Roblox's own shapes (Hunter/MonsterSolids).\n"
    for n, r in enumerate(pages):
        s = head + "return {\n" + "\n".join(r) + "\n}\n"
        open(os.path.join(DEST, "S%02d.luau" % (n + 1)), "w").write(s)
        total += len(s)
    s = head + "return {\n\tformat = 1,\n\tpage = {\n" + "\n".join("\t\t" + ", ".join(index[k:k + 8]) + "," for k in range(0, len(index), 8)) + "\n\t},\n}\n"
    open(os.path.join(DEST, "init.luau"), "w").write(s)
    total += len(s)
    print("%d designs, %d shapes (%.0f each), %d pages, %.0f KB" % (len(index), count, count / max(1, len(index)), len(pages), total / 1e3))


# ── pictures ─────────────────────────────────────────────────────────────────
TRIS = {"Block": 12, "Wedge": 8, "CornerWedge": 6, "Cylinder": 96, "Ball": 320}


def afar(L):
    """as Hunter/MonsterSolids.cheap lays them: what is longer than it is wide is a rod, not a ball"""
    out = []
    big = max((float(np.sort(q["z"])[1:].prod()) for q in L), default=1)
    for q in L:
        a, b, c = np.sort(q["z"])
        if q["shape"] == "Ball" and (c > 1.35 * b or b * c < 0.16 * big):
            k = int(np.argmax(q["z"]))
            i, j = (k + 1) % 3, (k + 2) % 3
            q = dict(q)
            if min(q["z"][i], q["z"][j]) > 0.55 * max(q["z"][i], q["z"][j]):
                d = float(np.sqrt(q["z"][i] * q["z"][j])) * 0.92
                q.update(shape="Cylinder", R=np.stack([q["R"][:, k], q["R"][:, i], q["R"][:, j]], 1), z=np.array([q["z"][k] * 0.94, d, d]))
            else:
                q.update(shape="Block", z=np.asarray(q["z"]) * 0.84)
        out.append(q)
    return out


def shown(e, L, rank_=9, phase=10):
    return [q for q in L if e["groups"][q["group"]][1] <= rank_ and e["groups"][q["group"]][2] in (0, phase)]


def blocks(row, phase=10):
    """the server's own plain blocks (tools: MonsterKit.design as JSON)"""
    out = []
    for b in row["blocks"]:
        if b["phase"] not in (0, phase) or not b["colour"]:
            continue
        c = b["cf"]
        out.append(dict(shape=b["shape"], c=np.array(c[:3]), R=np.array(c[3:12]).reshape(3, 3), z=np.array(b["size"]), rgb=b["colour"], tone=b["tone"], look="glow" if b["what"] == 1 else "", clear=0, twin=None, keep=False, group=0))
    return out


def sheet(out, ids, px=230, pack=None, view=(-35, 9), have=None):
    from PIL import Image, ImageDraw

    import mk_paint as Q
    import mk_sheet as S

    FLIP = (-1, 1, -1.0)
    pack = json.load(open(pack)) if pack else {}
    rows = []
    for i in ids:
        m = model(i)
        e = settle((have or {}).get(i) or solids(i, m))
        R = Q.view(*view)
        T = Q.tri(S.shapes(m, None, 9, 0))
        p = T[0].reshape(-1, 3) @ R.T
        lo, hi = p.min(0), p.max(0)
        far = max(hi[0] - lo[0], hi[1] - lo[1]) * 1.1
        c = R.T @ ((lo + hi) / 2)
        ims, names = [Q.paint(T, px, px, far, c, R)], ["%s: mesh, %d" % (i, len(T[0]))]
        near, first = shown(e, e["rows"]), shown(e, e["rows"][: e["first"]])
        lists = [("near", near), ("first", first), ("from afar", afar(FS.flat(first)))]
        if i in pack:
            lists.append(("the server's", blocks(pack[i])))
        for what, L in lists:
            flat = FS.flat(L)
            ims.append(Q.paint(FS.draw(L, None, FLIP), px, px, far, c, R))
            names.append("%s: %d, %d" % (what, len(flat), sum(TRIS[q["shape"]] for q in flat)))
        row = Image.new("RGB", (px * len(ims), px))
        pen = ImageDraw.Draw(row)
        for k, im in enumerate(ims):
            row.paste(im, (k * px, 0))
            pen.text((k * px + 4, 3), names[k], fill=(20, 20, 40))
        rows.append(row)
    big = Image.new("RGB", (max(r.width for r in rows), px * len(rows)), (214, 217, 230))
    for k, r in enumerate(rows):
        big.paste(r, (0, k * px))
    big.save(out)
    print(out, big.size)


if __name__ == "__main__":
    a = sys.argv
    opt = dict(x.split("=", 1) for x in a if "=" in x)
    a = [x for x in a if "=" not in x]
    if a[1] == "fit":
        fit(a[2], a[3] if len(a) > 3 else None)
    elif a[1] == "sheet":
        sheet(a[2], expand(a[3]), int(opt.get("px", 230)), opt.get("pack"), tuple(float(x) for x in opt.get("view", "-35:9").split(":")), pickle.load(open(opt["have"], "rb")) if "have" in opt else None)
    else:
        write(a[2])
