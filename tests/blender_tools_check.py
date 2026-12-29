#!/usr/bin/env python3
"""
THE MORE-BLENDER-TOOLS CHECK (BitLeveling): runs each tool on small inputs and checks the results.

    python3 tests/blender_tools_check.py            # re-runs itself in the bpy venv
    python3 tests/blender_tools_check.py --keep     # keep the temporary outputs, and print where

Needs the bpy venv (tools/blender/run.sh, or BLENDER_VENV) with OpenCV in it
(tools/blender/setup_tools.sh pip). Without the venv it says SKIP and passes (--strict: fails).
QuadWild and GarmentCode are optional: without them the remesh check runs Blender's QuadriFlow
path only and the garment check is skipped, and it says so.

  render_qa      synthetic frames: a good one, a copy of it, black, blank, washed-out and
                 low-contrast ones -> each gets exactly its flag, and the CLI exits 1
  contact_sheet  a labelled grid under a JPEG size budget; before/after pairs; pair matching
  make_textures  --cv: less banding on the glow, faded cell edges on fire, a seamless beam and a
                 normal map for a decal; the plain build is unchanged and repeatable
  remesh         a lumpy sphere to a triangle budget, with QuadWild (when built) and with Blender
  garments       a loose sleeve sewn and draped (GarmentCode + Blender cloth), in the kit's format
  setup / MCP    setup_tools.sh parses and its 'check' runs; .mcp.json registers blender-mcp
"""

import json, os, shutil, subprocess, sys, tempfile, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BL = os.path.join(ROOT, "tools", "blender")
VFX = os.path.join(ROOT, "tools", "vfx")
STRICT = "--strict" in sys.argv
KEEP = "--keep" in sys.argv

results = {"pass": 0, "fail": [], "skip": []}


def check(ok, what):
    if ok:
        results["pass"] += 1
    else:
        results["fail"].append(what)
        print("  FAIL:", what)


def skip(what):
    results["skip"].append(what)
    print("  SKIP:", what)


def venv_python():
    v = os.environ.get("BLENDER_VENV") or os.path.join(BL, ".venv")
    p = os.path.join(v, "bin", "python")
    return p if os.path.exists(p) else None


def ensure_venv():
    """re-run in the bpy venv unless this Python already has bpy and OpenCV"""
    try:
        import bpy  # noqa: F401
        import cv2  # noqa: F401
        return
    except Exception:
        pass
    py = venv_python()
    if py and not os.environ.get("_BTC_CHILD"):
        env = dict(os.environ, _BTC_CHILD="1")
        sys.exit(subprocess.call([py, os.path.abspath(__file__)] + sys.argv[1:], env=env))
    msg = "no bpy venv with OpenCV (tools/blender/run.sh, then tools/blender/setup_tools.sh pip)"
    print(("FAIL: " if STRICT else "SKIP: ") + msg)
    sys.exit(1 if STRICT else 0)


# ── render_qa ────────────────────────────────────────────────────────────────────────────────
def synth_frames(d):
    import cv2
    import numpy as np
    rng = np.random.default_rng(3)
    H, W = 240, 320

    def scene(seed, hue):
        img = np.zeros((H, W, 3), np.uint8)
        for y in range(H):  # a backdrop gradient
            img[y] = (60 + y // 6, 70 + y // 5, 90 + y // 4)
        r = np.random.default_rng(seed)
        cv2.circle(img, (int(r.integers(90, 230)), 120), 60, hue, -1)
        cv2.rectangle(img, (20, 170), (120, 230), (40, 160, 220), -1)
        cv2.putText(img, "kit", (200, 220), cv2.FONT_HERSHEY_SIMPLEX, 1.0, (240, 240, 240), 2)
        return cv2.GaussianBlur(img, (3, 3), 0)

    frames = {
        "good": scene(1, (200, 90, 60)),
        "other": scene(9, (60, 200, 90)),
        "black": rng.integers(0, 9, (H, W, 3)).astype(np.uint8),
        "blank": np.full((H, W, 3), 120, np.uint8),
        "washed": np.full((H, W, 3), 246, np.uint8),
        "flat": np.full((H, W, 3), 110, np.uint8),
    }
    cv2.circle(frames["washed"], (160, 120), 50, (225, 225, 225), -1)
    cv2.circle(frames["flat"], (160, 120), 60, (145, 145, 145), -1)
    paths = {}
    for k, img in frames.items():
        paths[k] = os.path.join(d, k + ".png")
        cv2.imwrite(paths[k], img)
    paths["good_copy"] = os.path.join(d, "good_copy.png")
    shutil.copy(paths["good"], paths["good_copy"])
    return paths


def test_render_qa(d):
    print("render_qa")
    import render_qa
    paths = synth_frames(d)
    rows = {os.path.basename(r["path"])[:-4]: r for r in render_qa.run(sorted(paths.values()))}
    check(rows["black"]["fail"] == ["BLACK"], f"black frame flagged {rows['black']['fail']}")
    check("BLANK" in rows["blank"]["fail"], f"blank frame flagged {rows['blank']['fail']}")
    check("WASHED" in rows["washed"]["fail"], f"washed-out frame flagged {rows['washed']['fail']}")
    check(rows["flat"]["fail"] == ["FLAT"], f"low-contrast frame flagged {rows['flat']['fail']}")
    check(not rows["other"]["fail"], f"a good frame flagged {rows['other']['fail']}")
    # a duplicate pair: both frames carry DUP (and name each other), nothing else
    check(rows["good"]["fail"] == ["DUP"] and rows["good_copy"]["fail"] == ["DUP"] and
          rows["good"].get("dup_of") == ["good_copy.png"], f"the copied frame: good {rows['good']['fail']}, copy {rows['good_copy']['fail']}")
    check("DUP" not in rows["other"]["fail"], "a different frame taken for a duplicate")
    table = render_qa.table(list(rows.values()), d)
    check("7 frames: 1 pass, 6 FAIL" in table, "the table's summary line:\n" + table.splitlines()[-1])
    quiet = open(os.devnull, "w")
    old, sys.stdout = sys.stdout, quiet
    try:
        bad = render_qa.main([d])
        good = render_qa.main([paths["good"], paths["other"]])
    finally:
        sys.stdout = old
    check(bad == 1, f"CLI exit on a folder with bad frames: {bad}")
    check(good == 0, f"CLI exit on good frames: {good}")
    return paths


# ── contact_sheet ────────────────────────────────────────────────────────────────────────────
def test_contact_sheet(d, frames):
    print("contact_sheet")
    import contact_sheet as cs
    names = sorted(frames)
    imgs = [cs.load(frames[k]) for k in names]
    sheet = cs.sheet(imgs, names, cols=3, cell_w=200, title="check")
    check(sheet.shape[1] >= 3 * 200 and sheet.shape[0] > 3 * 150, f"sheet size {sheet.shape}")
    path = os.path.join(d, "sheet.jpg")
    budget = 30 * 1024
    got = cs.save(sheet, path, budget)
    check(os.path.getsize(path) <= budget, f"sheet {os.path.getsize(path)} bytes over the {budget} budget ({got})")
    pairs = cs.pairs_sheet([(imgs[0], imgs[1], "a"), (imgs[2], imgs[3], "b")], title="pairs", cols=2, cell_w=160)
    check(pairs.shape[1] >= 2 * (2 * 160), f"pairs sheet size {pairs.shape}")
    b, a = os.path.join(d, "before"), os.path.join(d, "after")
    os.makedirs(b)
    os.makedirs(a)
    shutil.copy(frames["good"], os.path.join(b, "hero_before.png"))
    shutil.copy(frames["other"], os.path.join(a, "hero_after.png"))
    shutil.copy(frames["flat"], os.path.join(a, "lonely.png"))
    pairs_found, unmatched = cs.match_pairs(b, a)
    check(len(pairs_found) == 1 and pairs_found[0][2] == "hero" and unmatched == ["lonely"],
          f"match_pairs found {pairs_found}, unmatched {unmatched}")


# ── make_textures --cv ───────────────────────────────────────────────────────────────────────
def test_textures():
    print("make_textures --cv")
    sys.path.insert(0, VFX)
    import numpy as np
    import make_textures as mt
    plain1 = np.array(mt.build("glow", False))
    plain2 = np.array(mt.build("glow", False))
    check(np.array_equal(plain1, plain2), "the plain glow is not repeatable")
    cv = mt.build("glow", True)
    b, a = mt.band_runs(mt.build("glow", False)), mt.band_runs(cv)
    check(a < b, f"glow banding {b} -> {a} px")
    fire, rep = mt.cv_pass("fire", mt.build("fire", True))
    check(rep["edge_after"] <= 6 and rep["edge_after"] <= rep["edge_before"],
          f"fire cell edges {rep['edge_before']} -> {rep['edge_after']}")
    beam, rep = mt.cv_pass("beam_energy", mt.build("beam_energy", True))
    check(rep.get("seam_after", 99) <= 1.5, f"beam seam {rep.get('seam_before')} -> {rep.get('seam_after')}")
    crack, rep = mt.cv_pass("crack", mt.build("crack", True))
    n = rep.get("normal")
    check(n is not None and n.size == crack.size, "no normal map for the crack decal")
    if n is not None:
        arr = np.asarray(n).astype(np.float64)
        check(arr[:, :, 2].mean() > 200 and abs(arr[:, :, 0].mean() - 128) < 12,
              f"normal map not mostly facing out: mean {arr.reshape(-1, arr.shape[2]).mean(0)}")
    mt.build("glow", False)  # leave the module in plain mode


# ── remesh ───────────────────────────────────────────────────────────────────────────────────
def lumpy_sphere():
    import bpy
    import numpy as np
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=1.0)
    ob = bpy.context.active_object
    V = np.array([v.co[:] for v in ob.data.vertices])
    V[:, 1] *= 0.7
    V += 0.08 * np.sin(V * 5.0)  # lumps, so it is not trivially a sphere
    F = [list(p.vertices) for p in ob.data.polygons]
    bpy.data.objects.remove(ob)
    return V.tolist(), F


def test_remesh():
    print("remesh")
    import remesh
    V, F = lumpy_sphere()
    budget = 400
    for method in ("auto", "blender"):
        t0 = time.time()
        v2, t2, info = remesh.retopo(V, F, budget, symmetry="", method=method)
        dt = time.time() - t0
        n = len(t2)
        print(f"  {method:8s} -> {info.get('method')}: {len(F)} faces -> {n} tris in {dt:.1f} s")
        check(budget * 0.5 <= n <= budget, f"{method}: {n} triangles for a budget of {budget}")
        check(all(len(t) == 3 for t in t2), f"{method}: not all triangles")
        lo = [min(p[i] for p in v2) for i in range(3)]
        hi = [max(p[i] for p in v2) for i in range(3)]
        check(abs(hi[0] - lo[0] - 2.0) < 0.35 and abs(hi[1] - lo[1] - 1.4) < 0.35,
              f"{method}: the shape moved: {lo} .. {hi}")
        if method == "blender":
            check(str(info.get("method", "")).startswith("blender"), f"blender method ran {info.get('method')}")
        elif remesh.quadwild() is not None:
            check(info.get("method") == "quadwild", f"QuadWild is built but {info.get('method')} ran")
        else:
            skip("QuadWild not built (tools/blender/setup_tools.sh quadwild): auto fell back to " + str(info.get("method")))


# ── garments ─────────────────────────────────────────────────────────────────────────────────
def test_garments(d):
    print("garments")
    import garments
    if not garments.garmentcode_dir():
        skip("GarmentCode not installed (tools/blender/setup_tools.sh garmentcode)")
        return
    data = os.path.join(d, "garments.json")
    t0 = time.time()
    garments.make(["sleeve_loose"], render=False, out_dir=os.path.join(d, "garments"), data_path=data)
    roles = json.load(open(data))["roles"]
    print(f"  sleeve_loose draped in {time.time() - t0:.1f} s")
    check({"sleeve_loose_r", "sleeve_loose_l"} <= set(roles), f"roles written: {sorted(roles)}")
    r, left = roles.get("sleeve_loose_r"), roles.get("sleeve_loose_l")
    if not (r and left):
        return
    v = r["v"]
    check(len(v) % 3 == 0 and len(r["t"]) % 3 == 0 and len(r["n"]) == len(v), "entry arrays malformed")
    check(max(abs(x) for x in v) <= 0.5001, f"not in the unit box: max |v| {max(abs(x) for x in v)}")
    tris = len(r["t"]) // 3
    check(200 <= tris <= garments.GARMENT["sleeve_loose"]["budget"], f"{tris} triangles")
    check(max(r["t"]) < len(v) // 3, "a triangle points past the vertices")
    check(r["part"] == "Right Arm" and left["part"] == "Left Arm", f"parts {r['part']}, {left['part']}")
    check(set(r["box"]) >= {"size", "centre"} and min(r["box"]["size"]) > 0.5, f"box {r['box']}")
    check(abs(r["box"]["centre"][0] + left["box"]["centre"][0]) < 1e-3 or
          abs(r["box"]["centre"][0] - left["box"]["centre"][0]) < 1e-3, "the left sleeve's box")


# ── setup and MCP config ─────────────────────────────────────────────────────────────────────
def test_setup():
    print("setup_tools.sh and .mcp.json")
    sh = os.path.join(BL, "setup_tools.sh")
    check(subprocess.call(["bash", "-n", sh]) == 0, "setup_tools.sh does not parse")
    out = subprocess.run(["bash", sh, "check"], capture_output=True, text=True, timeout=120)
    check(out.returncode == 0 and "QuadWild:" in out.stdout, "setup_tools.sh check: " + out.stdout + out.stderr)
    cfg = json.load(open(os.path.join(ROOT, ".mcp.json")))
    srv = cfg.get("mcpServers", {}).get("blender", {})
    check(srv.get("command") == "uvx" and any("mcp-for-blender" in a or "blender-mcp" in a for a in srv.get("args", [])),
          f".mcp.json blender server: {srv}")
    check(srv.get("env", {}).get("DISABLE_TELEMETRY") == "true", ".mcp.json: telemetry not off")


def main():
    ensure_venv()
    sys.path.insert(0, BL)
    d = tempfile.mkdtemp(prefix="blender_tools_check_")
    t0 = time.time()
    try:
        for sub in ("qa", "cs"):
            os.makedirs(os.path.join(d, sub))
        frames = test_render_qa(os.path.join(d, "qa"))
        test_contact_sheet(os.path.join(d, "cs"), frames)
        test_textures()
        test_remesh()
        test_garments(d)
        test_setup()
    finally:
        if KEEP:
            print("outputs kept in", d)
        else:
            shutil.rmtree(d, ignore_errors=True)
    print(f"blender_tools_check: {results['pass']} passed, {len(results['fail'])} failed, "
          f"{len(results['skip'])} skipped in {time.time() - t0:.0f} s")
    sys.exit(1 if results["fail"] else 0)


if __name__ == "__main__":
    main()
