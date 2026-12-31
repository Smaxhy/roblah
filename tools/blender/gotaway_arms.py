"""
THE TWELVE WEAPONS OF THE ONE THAT GOT AWAY (BitLeveling, Hunter/GotAwayItems): each put together out of pieces the
weapon packs have already, in the colors of the monster it came off, so nothing new is downloaded.

    python tools/blender/gotaway_arms.py pack      Hunter/WeaponPack/GotAwayDesigns

A line of ARMS: the design it starts from, its hold, how much bigger, what is left out, and what is put on it: pieces
of other designs, each moved (thousandths of a stud), scaled and colored (a slot of the weapon's own colors, or a hex).
"""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
PACK = os.path.join(HERE, "..", "..", "src", "shared", "Hunter", "WeaponPack")


def read():
    out = {}
    for f in ("Designs", "MoreDesigns", "CarnivalDesigns"):
        for m in re.finditer(r'(?m)^\s*([a-z_0-9]+) = "(.*)"', open(os.path.join(PACK, f + ".luau")).read()):
            parts = m[2].split("|") + ["", "", "", ""]
            out[m[1]] = dict(head=parts[0], mesh=[r.split(" ") for r in parts[1].split(";") if r], box=[r.split(" ") for r in parts[2].split(";") if r], pts=parts[3], piv=parts[4])
    return out


ALL = (1, 1, 1)
ARMS = {
    # two teeth on a door chain: fangs, and a small padlock under each fist
    "ga_whiteeye": dict(of="fang_of_the_deep", head=dict(both="1"), k=(0.9, 0.96, 0.8), add=[
        ("padlock_flail", dict(names=("blade", "edge", "glow"), k=0.42, at=(0, -1180, 420), color={})),
    ]),
    # a bell's striker, with the end of a broken horn through it
    "ga_count": dict(of="corrow_the_striker", hold="maul", k=(1, 1, 1), color={"cast": "blade"}, add=[
        ("harvest_scythe", dict(names=("blade", "edge"), k=0.62, kx=3.4, at=(0, 420, 60), color={"blade": "efe6d0", "edge": "fbf6e6"})),
    ]),
    # a street sign with an edge on it, and the small one that was under it
    "ga_manners": dict(of="bent_street_sign", k=(1.1, 1.22, 1.16), add=[
        ("street_lid", dict(names=("blade", "edge", "trim"), k=0.42, at=(0, -330, 0), color={}, arm="R")),
    ]),
    # one half of her shears, on a curtain pole
    "ga_fitting": dict(of="harvest_scythe", k=(1, 1.02, 1.06), add=[
        ("wardrobe_shears", dict(names=("trim",), pick=0, k=1.05, at=(0, 2820, -180), color={})),
        ("wardrobe_shears", dict(names=("glow",), pick=0, k=1.3, at=(0, 1720, -60), color={})),
        ("wardrobe_shears", dict(names=("cloth",), pick=0, k=1.5, at=(0, 3560, -60), color={"cloth": "b8a0cc"})),
    ]),
    # a long feather, strung
    "ga_echo": dict(of="dawnwing_recurve", k=(1.25, 1.06, 1.12), add=[
        ("dawnwing_recurve", dict(names=("blade",), k=0.62, at=(0, 0, 260), color={"blade": "trim"})),
    ]),
    # a small front door on the back of each fist, and its brass ring
    "ga_doorknock": dict(of="titan_fists", k=(1.02, 1.04, 1.04), color={"dark": "5c4a34"}, add=[
        ("mob_b_door", dict(names=("wood", "blade", "dark"), k=(0.62, 0.64, 1.0), at=(930, -150, 452), color={"wood": "8a5a34", "blade": "a87446", "dark": "5c4a34"}, arm="R")),
        ("steel_ring_chakrams", dict(names=("blade",), k=(2.2, 0.8, 0.8), at=(1030, -690, 0), color={"blade": "e0b254"}, arm="R")),
        ("steel_ring_chakrams", dict(names=("cap",), k=(1.1, 1.0, 0.5), at=(1010, 60, 0), color={"cap": "e0b254"}, arm="R")),
        ("mob_b_door", dict(names=("wood", "blade", "dark"), k=(0.62, 0.64, 1.0), at=(-806, -150, 452), color={"wood": "8a5a34", "blade": "a87446", "dark": "5c4a34"}, arm="L")),
        ("steel_ring_chakrams", dict(names=("blade",), k=(2.2, 0.8, 0.8), at=(-1030, -690, 0), color={"blade": "e0b254"}, arm="L")),
        ("steel_ring_chakrams", dict(names=("cap",), k=(1.1, 1.0, 0.5), at=(-1010, 60, 0), color={"cap": "e0b254"}, arm="L")),
    ]),
    # a black antler with its flames still on it, on a long staff
    "ga_lastlight": dict(of="harvest_scythe", drop=("blade", "edge"), k=(1, 1, 1), color={"grip": "grip", "wood": "ece6d8"}, add=[
        ("nave_candlestick", dict(names=("blade", "edge", "wax", "glow", "trim"), k=1.12, at=(0, 1620, 0), color={"edge": "4a4668"})),
        ("antler_axe", dict(names=("trim",), k=1.15, at=(0, 640, -420), color={"trim": "blade"})),
    ], pts="OffGrip R 0 1400 0;Core R 0 3750 0;EdgeBase R 0 2600 0;EdgeTip R 0 3960 0;Tip R 0 3960 0;Focus R 0 3840 0", tip=3960),
    # its best umbrella, shut
    "ga_downpour": dict(of="oiled_paper_parasol", hold="pole", k=(1.45, 1.36, 1.45), shift=560, color={"wood": "8a5a34"}, add=[
        ("umbrella_broken", dict(names=("grip",), k=1.0, at=(0, -720, 0), color={"grip": "8a5a34"})),
        ("oiled_paper_parasol", dict(names=("trim",), k=1.25, at=(0, 1520, 0), color={})),
    ], pts="OffGrip R 0 1300 0;EdgeBase R 0 1700 0;EdgeTip R 0 4420 0;Tip R 0 4420 0", tip=4420),
    # a plain sword, very well kept: a light down the middle, and a blue tag
    "ga_again": dict(of="training_greatsword", k=(1, 1.04, 1.16), add=[
        ("training_greatsword", dict(names=("blade",), k=(1.1, 0.9, 0.2), at=(0, 160, 0), color={"blade": "glow"})),
        ("marrowen_scarecrows_arm", dict(names=("patch",), pick=0, k=(1.0, 2.6, 2.2), at=(0, -4080, 0), color={"patch": "3c62a8"})),
    ]),
    # cut strings, with a wooden hand on the end
    "ga_offbeat": dict(of="padlock_flail", drop=("blade", "edge", "glow"), k=(1, 1, 1), color={"trim": "trim"}, add=[
        ("grandfathers_hand", dict(names=("blade", "edge"), k=0.56, at=(0, 0, -1240), color={"edge": "f4e6cc"}, pivot="Ball")),
    ]),
    # a ladle that is a scepter
    "ga_ladle": dict(of="mob_b_ladle", hold="rod", k=(0.62, 0.62, 0.62), color={"dark": "trim", "gold": "glow"}, add=[
        ("mk_crown_shard", dict(names=("cap", "trim"), k=0.4, at=(0, 1980, -60), color={"cap": "f0c050", "trim": "f0c050"})),
    ], pts="EdgeBase R 0 900 0;EdgeTip R 0 2130 0;Tip R 0 2130 0;StrikeFace R 0 1680 -380", tip=2360, tail=480),
    # the clock off its back, on a bedpost
    "ga_wakeup": dict(of="waiting_noon", hold="maul", k=(2.6, 0.92, 0.92), shift=1580, drop=("grip", "glow"), color={"dark": "fbf6ea"}, add=[
        ("fair_mallet", dict(names=("wood",), k=(1, 0.86, 1), at=(0, 0, 0), color={"wood": "grip"})),
        ("mob_b_bell", dict(names=("blade", "trim", "gold"), k=0.24, at=(0, 2340, 0), color={"blade": "trim", "trim": "trim", "gold": "trim"})),
        ("waiting_noon", dict(names=("glow",), pick=0, k=(3.2, 1.6, 1.6), at=(0, 960, 60), color={"glow": "glow"})),
    ], pts="OffGrip R 0 -600 0;StrikeFace R 0 1760 -700;HammerCore R 0 1760 0;EdgeBase R 0 1300 -560;EdgeTip R 0 2300 -560;Tip R 0 2500 0", tip=2560, tail=1050),
}
SLOTS = ("blade", "blade+", "blade-", "grip", "trim", "glow")


def moved(r, k, at, n):
    """one row's middle and size, scaled about the grip and moved"""
    r = list(r)
    for i in range(3):
        r[n + i] = str(round(float(r[n + i]) * k[i] + at[i]))
        r[n + 3 + i] = str(max(8, round(float(r[n + 3 + i]) * k[i])))
    return r


def tint(r, col, piece, colors):
    c = colors.get(piece)
    if c is None:
        return r
    r[col] = c
    return r


def three(k, kx=None):
    k = k if isinstance(k, tuple) else (k, k, k)
    return (k[0] * (kx or 1), k[1], k[2])


def build(id, o, D):
    base = D[o["of"]]
    k, at = three(o.get("k", 1)), (0, o.get("shift", 0), 0)
    drop, colors = o.get("drop", ()), o.get("color", {})
    head = dict(x.split("=", 1) for x in base["head"].split(" "))
    head["tip"], head["tail"] = str(o.get("tip") or round(float(head["tip"]) * k[1] + at[1])), str(o.get("tail") or round(float(head["tail"]) * k[1] - at[1]))
    if o.get("hold"):
        head["hold"] = o["hold"]
        head.pop("view", None)
    head.update(o.get("head", {}))
    mesh = [tint(moved(r, k, at, 2), 8, r[12], colors) for r in base["mesh"] if r[12] not in drop]
    gone = {r[8] for r in base["mesh"] if r[12] in drop} - {r[8] for r in base["mesh"] if r[12] not in drop}
    box = [moved(r, k, at, 1) for r in base["box"] if r[7] not in gone]
    pivots = {p.split(" ")[0] for p in base["piv"].split(";") if p}
    for name, a in o.get("add", ()):
        rows = [r for r in D[name]["mesh"] if r[12] in a["names"] and (a.get("arm") is None or True)]
        if "pick" in a:
            rows = [rows[a["pick"]]]
        mk, mat = three(a["k"], a.get("kx")), a["at"]
        for r in rows:
            q = tint(moved(r, mk, mat, 2), 8, r[12], a["color"])
            q[1] = a.get("arm") or q[1]
            q[11] = a.get("pivot") or "-"
            q[12] = "x" + q[12]
            mesh.append(q)
            # (its plain block, for whoever has no meshes)
            if len(box) < 16:
                box.append([q[1]] + q[2:8] + [q[8], "1" if q[8] == "glow" else "0", q[11]])
    pts = o.get("pts")
    if pts is None:
        pts = ";".join(" ".join(moved(p.split(" ") + ["1", "1", "1"], k, at, 2)[:5]) for p in base["pts"].split(";") if p)
    piv = []
    for p in base["piv"].split(";"):
        if p:
            q = p.split(" ")
            if any(r[11] == q[0] for r in mesh):
                piv.append(" ".join(moved(q[:5] + ["1", "1", "1"], k, at, 2)[:5] + q[5:]))
    left = {p.split(" ")[0] for p in piv}
    for r in mesh:
        if r[11] not in left:
            r[11] = "-"
    for r in box:
        if r[9] not in left:
            r[9] = "-"
    return " ".join(f"{a}={b}" for a, b in head.items()) + "|" + ";".join(" ".join(r) for r in mesh) + "|" + ";".join(" ".join(r) for r in box) + "|" + pts + "|" + ";".join(piv)


def main():
    D = read()
    out = ["--[[", "\tTHE TWELVE WEAPONS OF THE ONE THAT GOT AWAY (generated by tools/blender/gotaway_arms.py pack: don't edit by hand).",
           "\tEach is put together from pieces the packs beside this have already. How to read a line: Designs.", "]]", "return {"]
    for id, o in ARMS.items():
        line = build(id, o, D)
        out.append(f'\t{id} = "{line}",')
        print(id, line.count(";"), len(line))
    open(os.path.join(PACK, "GotAwayDesigns.luau"), "w").write("\n".join(out) + "\n}\n")


if __name__ == "__main__" and sys.argv[1:2] == ["pack"]:
    main()
