#!/usr/bin/env python3
"""
HOW MUCH OF EACH MOVE CAN BE SEEN (tools/vfx/see_moves.luau writes the lines this reads).

Every moment is drawn small as light over a background (what it lets through, what it adds), so one
drawing gives both a dark floor and a pale one. For each move and each floor: the share of the screen
that changes clearly (over DE in Lab from the same picture without the effect), at each moment; how long
more than SHOWN of it stays; the share of it that the caster's own body covers; what lies under the floor.

    ... | python3 tools/vfx/see_moves.py OUT.json
"""
import json, math, os, sys
sys.argv.append("--true")
import numpy as np
import render_fx as R

R.W, R.H, R.FOV, R.TRUE = 128, 72, math.radians(70), True
W, H = R.W, R.H
EYE, LOOK = (0, 10, 20), (0, 4.5, 6)
DE, SHOWN = 18, 0.01
FLOORS = {"dark": np.array([0.10, 0.10, 0.14]), "pale": np.array([0.90, 0.83, 0.68])}
SKY = {"dark": np.array([0.05, 0.05, 0.08]), "pale": np.array([0.80, 0.74, 0.60])}

_big = R.texture
_small = {}


def small(name):
    """the textures at the size they are drawn here (a flipbook keeps its sixteen frames)"""
    if name not in _small:
        t = _big(name)
        side = 256 if name in R.FLIP else 64
        _small[name] = t.resize((side, side)) if t.size[0] > side else t
    return _small[name]


R.texture = small


class Layers:
    """light over a background: what is let through (M) and what is added (A)"""

    def __init__(self):
        self.M = np.ones((H, W, 1))
        self.A = np.zeros((H, W, 3))
        self.eff = np.zeros((H, W))
        self.hidden = np.zeros((H, W), bool)
        self.body = None
        self.glow = None

    def _cut(self, img, x0, y0):
        a = np.asarray(img, float) / 255
        h, w = a.shape[:2]
        cx0, cy0, cx1, cy1 = max(0, x0), max(0, y0), min(W, x0 + w), min(H, y0 + h)
        if cx0 >= cx1 or cy0 >= cy1:
            return None
        return a[cy0 - y0:cy1 - y0, cx0 - x0:cx1 - x0], (slice(cy0, cy1), slice(cx0, cx1))

    def _put(self, sl, al, light, through):
        self.M[sl] *= through
        self.A[sl] = self.A[sl] * through + light
        if self.body:
            hide = al[..., 0] > 0.5
            if self.body == "caster":
                self.hidden[sl] |= hide & (self.eff[sl] > 0.12)
            self.eff[sl] = np.where(hide, 0, self.eff[sl])
        else:
            self.eff[sl] = np.maximum(self.eff[sl], np.maximum(al[..., 0], light.max(axis=2)))

    def over(self, img, x0, y0, alpha_scale=1.0, tint=(1, 1, 1)):
        c = self._cut(img, x0, y0)
        if c:
            sub, sl = c
            al = np.clip(sub[..., 3:4] * alpha_scale, 0, 1)
            self._put(sl, al, sub[..., :3] * np.array(tint) * al, 1 - al)

    def lit(self, img, x0, y0, alpha, tint, bright):
        c = self._cut(img, x0, y0)
        if c:
            sub, sl = c
            al = np.clip(sub[..., 3:4] * alpha, 0, 1)
            self._put(sl, al, sub[..., :3] * np.array(tint) * bright * al, 1 - al)

    def add(self, img, x0, y0, scale=1.0, tint=(1, 1, 1), glow=0.6, emit=1.0, bright=None):
        c = self._cut(img, x0, y0)
        if not c:
            return
        sub, sl = c
        if bright is None:  # (a Neon solid: its colour, over what is behind it)
            al = np.clip(sub[..., 3:4] * min(1.0, scale), 0, 1)
            self._put(sl, al, sub[..., :3] * np.array(tint) * al, 1 - al)
            return
        al = np.clip(sub[..., 3:4] * bright[1], 0, 1)
        self._put(sl, al, np.clip(sub[..., :3] * np.array(tint) * bright[0], 0, 8) * al, 1 - al * (1 - emit))

    def blur(self, r):
        pass


CAM = R.Cam(EYE, LOOK)
_ys, _xs = np.mgrid[0:H, 0:W]
_dirs = CAM.f[None, None, :] + ((_xs - W / 2) / CAM.focal)[..., None] * CAM.r + ((H / 2 - _ys) / CAM.focal)[..., None] * CAM.u
GROUND = (_dirs[..., 1] < -1e-3) & (-CAM.eye[1] / np.minimum(_dirs[..., 1], -1e-4) < 120)


def lab(rgb):
    c = np.clip(rgb, 0, 1)
    c = np.where(c > 0.04045, ((c + 0.055) / 1.055) ** 2.4, c / 12.92)
    xyz = c @ np.array([[0.4124, 0.2126, 0.0193], [0.3576, 0.7152, 0.1192], [0.1805, 0.0722, 0.9505]])
    xyz = xyz / np.array([0.9505, 1.0, 1.089])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], axis=-1)


def ground(k):
    return np.where(GROUND[..., None], FLOORS[k], SKY[k])


BASE = {}


def paint(scene, bursts, rng, effects):
    cv = Layers()
    items, under, all_ = [], 0, 0
    for pt in scene["parts"]:
        if not effects and not pt.get("who"):
            continue
        if effects and not pt.get("who"):
            all_ += 1
            if None not in pt["cf"] and pt["cf"][1] + max(pt["size"]) / 2 < -0.05:
                under += 1
                continue
        it = R.draw_part(cv, CAM, pt)
        if it:
            items.append(it)
    if effects:
        for b in scene["beams"]:
            if all(v >= 0.99 for _, v in b["transp"]) or (b["w0"] <= 0.001 and b["w1"] <= 0.001):
                continue
            all_ += 1
            if None not in b["p0"] and None not in b["p1"] and b["p0"][1] < -0.02 and b["p1"][1] < -0.02:
                under += 1
                continue
            items += R.beam_items(CAM, b)
        for b in bursts:
            if b["emitted"] <= scene["t"] and scene["t"] - b["emitted"] <= b["life"][1]:
                for it in R.particles(CAM, b, scene["t"], {}, rng):
                    all_ += 1
                    if it[2][0][1] < -0.35 * R.seq_at(b["size"], it[2][3]) and it[2][0][1] < -0.1:
                        under += 1
                    else:
                        items.append(it)
        for sp in scene.get("sprites") or []:
            items += R.sprite_items(CAM, sp)
    items.sort(key=lambda x: -x[0])
    for it in items:
        kind, data = it[1], it[2]
        cv.body = data[1].get("who") if kind == "part" else None
        try:
            if kind == "part":
                R.paint_part(cv, data)
            elif kind == "beam":
                R.paint_beam(cv, CAM, data, {})
            elif kind == "sprite":
                R.paint_sprite(cv, CAM, data)
            elif kind == "plane":
                R.paint_plane(cv, CAM, data)
            else:
                R.paint_particle(cv, CAM, data)
        except Exception as e:  # (one bad piece doesn't end the count)
            paint.bad = str(e)[:80]
    return cv, under, all_


def measure(row):
    rng = R.random.Random(7)
    out = {k: v for k, v in row.items() if k not in ("scenes", "bursts")}
    first = row["scenes"][0]
    base, _, _ = paint(first, [], rng, False)
    seen = {k: [] for k in FLOORS}
    hid, unders, pieces, at = [], [], [], []
    for sc in row["scenes"]:
        sc["parts"] = [p for p in sc["parts"] if p]
        cv, under, all_ = paint(sc, row["bursts"], rng, True)
        for k in FLOORS:
            g = ground(k)
            f = lab(g * cv.M + cv.A)
            b = lab(g * base.M + base.A)
            d = np.sqrt(((f - b) ** 2).sum(axis=2))
            seen[k].append(round(float((d > DE).mean()), 4))
        shown = float((cv.eff > 0.12).mean())
        covered = float((cv.hidden & (cv.eff <= 0.12)).mean())
        hid.append(round(covered / max(1e-6, shown + covered), 3))
        unders.append(under)
        pieces.append(all_)
        at.append(sc["at"])
    out.update(at=at, seen=seen, hidden=hid, under=unders, pieces=pieces)
    return out


def main():
    rows = []
    path = [a for a in sys.argv[1:] if not a.startswith("-")][0]
    with open(path, "w") as f:
        for line in sys.stdin:
            if not line.startswith("{"):
                print("  " + line.rstrip()[:200], flush=True)
                continue
            f.write(json.dumps(measure(json.loads(line))) + "\n")
            f.flush()


if __name__ == "__main__":
    main()
