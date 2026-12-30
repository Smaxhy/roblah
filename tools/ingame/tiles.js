// The grain of Roblox's materials, made here (its own textures aren't to be had): for each material a
// tile of 256 x 256: red, green = the bumps' slope, blue = lighter or darker, alpha = duller or shinier.
//   Tiles.make() -> { data, count, of: { Slate: { layer, tile, rough, metal, bump, tone } } }
window.Tiles = (() => {
  const N = 256;
  const rnd = (i, j, s) => { const v = Math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
  // noise that joins at its edges: p cells across
  const noise = (x, y, p, s) => {
    const i = Math.floor(x), j = Math.floor(y); let f = x - i, k = y - j; f = f * f * (3 - 2 * f); k = k * k * (3 - 2 * k);
    const m = (a) => ((a % p) + p) % p;
    return (rnd(m(i), m(j), s) * (1 - f) + rnd(m(i + 1), m(j), s) * f) * (1 - k) + (rnd(m(i), m(j + 1), s) * (1 - f) + rnd(m(i + 1), m(j + 1), s) * f) * k;
  };
  const fbm = (u, v, p, s, n = 5) => { let a = 0, w = .5, t = 0; for (let o = 0; o < n; o++) { a += w * noise(u * p, v * p, p, s + o * 13); t += w; w *= .5; p *= 2; } return a / t; };
  // cells: nearest and next nearest point
  const cells = (u, v, p, s) => {
    const x = u * p, y = v * p, i = Math.floor(x), j = Math.floor(y); let a = 9, b = 9, id = 0;
    for (let dj = -1; dj <= 1; dj++) for (let di = -1; di <= 1; di++) {
      const m = (q) => ((q % p) + p) % p, ci = m(i + di), cj = m(j + dj);
      const px = i + di + .15 + .7 * rnd(ci, cj, s), py = j + dj + .15 + .7 * rnd(ci, cj, s + 5), d = Math.hypot(px - x, py - y);
      if (d < a) { b = a; a = d; id = rnd(ci, cj, s + 9); } else if (d < b) b = d;
    }
    return [a, b, id];
  };
  const sm = (a, b, x) => { x = Math.min(1, Math.max(0, (x - a) / (b - a))); return x * x * (3 - 2 * x); };
  // each: (u, v) -> [height 0..1, tone about 1, shine 0..1]
  const brick = (u, v, cols, rows, gap, s) => {
    const y = v * rows, r = Math.floor(y), x = u * cols + (r % 2) * .5, c = Math.floor(x), fx = x - c, fy = y - r;
    const e = Math.min(fx, 1 - fx) * (rows / cols), g = Math.min(e, Math.min(fy, 1 - fy)); const k = sm(gap * .4, gap, g);
    const id = rnd(((c % cols) + cols) % cols, r, s); return [k, id];
  };
  const F = {
    Plain: (u, v) => [.5, 1, .5],
    Plastic: (u, v) => { const n = fbm(u, v, 48, 3, 2); return [.5 + (n - .5) * .25, 1 + (n - .5) * .05, .5]; },
    Concrete: (u, v) => { const n = fbm(u, v, 6, 1), f = fbm(u, v, 60, 2, 2), h = noise(u * 40, v * 40, 40, 8); return [.6 + (f - .5) * .3 - sm(.86, .95, h) * .5, .9 + n * .22 + (f - .5) * .12 - sm(.86, .95, h) * .12, .35]; },
    Slate: (u, v) => { const w = fbm(u, v, 4, 21) * .5, n = fbm(u + w, v * 1 + w, 5, 11, 6), l = Math.abs(fbm(u, v + w, 7, 31) - .5) * 2; return [n * .8 + l * .35, .72 + n * .42 + l * .12, .4 + n * .2]; },
    Rock: (u, v) => { const c = cells(u, v, 5, 3), n = fbm(u, v, 6, 5, 6); return [sm(0, .5, c[1] - c[0]) * .55 + n * .6, .66 + n * .46 + c[2] * .14 - (1 - sm(0, .12, c[1] - c[0])) * .1, .3]; },
    Basalt: (u, v) => { const n = fbm(u, v, 9, 7, 5), h = noise(u * 34, v * 34, 34, 2); return [n * .7 - sm(.7, .9, h) * .45, .72 + n * .4 - sm(.7, .9, h) * .16, .35]; },
    Brick: (u, v) => { const [k, id] = brick(u, v, 4, 8, .1, 3), n = fbm(u, v, 24, 9, 3); return [k * .7 + n * .22, k > .5 ? .84 + id * .24 + (n - .5) * .2 : 1.12 + (n - .5) * .2, .25]; },
    Cobblestone: (u, v) => { const c = cells(u, v, 7, 13), k = sm(.02, .3, c[1] - c[0]), n = fbm(u, v, 20, 15, 3); return [k * .85 + n * .15, .62 + k * .3 + c[2] * .2 + (n - .5) * .16, .35]; },
    Pavement: (u, v) => { const n = fbm(u, v, 40, 17, 3), g = Math.min(Math.min(u, 1 - u), Math.min(v, 1 - v)); const k = sm(.004, .014, g); return [k * .6 + n * .25, .9 + (n - .5) * .22 - (1 - k) * .3 + fbm(u, v, 4, 6) * .1, .3]; },
    Asphalt: (u, v) => { const n = noise(u * 90, v * 90, 90, 3), m = fbm(u, v, 5, 19); return [n * .6, .82 + n * .28 + (m - .5) * .2, .3]; },
    Wood: (u, v) => { const w = fbm(u, v, 3, 23) * .25, g = Math.sin((v * 14 + w * 14 + noise(u * 3, v * 14, 14, 4) * 1.6) * Math.PI * 2) * .5 + .5, f = noise(u * 6, v * 110, 110, 5); return [g * .3 + f * .25, .82 + g * .16 + f * .14, .45]; },
    WoodPlanks: (u, v) => { const r = 6, y = v * r, i = Math.floor(y), f = y - i, k = sm(.0, .05, Math.min(f, 1 - f)), s = rnd(i, 3, 1), g = noise(u * 5 + s * 7, v * 96, 96, 5), w = Math.sin((f * 3 + noise(u * 4, i, 6, 7) * 2) * 6.28) * .5 + .5; const e = Math.abs(((u + s) % 1) - .5) < .004 ? 0 : 1; return [k * e * .7 + g * .2, (.78 + s * .22 + g * .14 + w * .07) * (.45 + .55 * k * e), .4]; },
    Marble: (u, v) => { const w = fbm(u, v, 3, 27, 5), k = 1 - Math.min(1, Math.abs(Math.sin((u * 2 + v * 2 + w * 3) * Math.PI)) * 5); return [.5, .98 - k * .2 + (w - .5) * .14, .92]; },
    Granite: (u, v) => { const n = noise(u * 70, v * 70, 70, 3), m = noise(u * 34, v * 34, 34, 6); return [.5, .84 + n * .2 + sm(.7, .8, m) * .16 - sm(.72, .8, n) * .2, .8]; },
    Sand: (u, v) => { const n = noise(u * 100, v * 100, 100, 1), w = Math.sin((v * 10 + fbm(u, v, 4, 5) * 3) * 6.28) * .5 + .5; return [w * .35 + n * .3, .9 + n * .12 + w * .05, .15]; },
    Limestone: (u, v) => { const n = fbm(u, v, 7, 29, 5), h = noise(u * 46, v * 46, 46, 3); return [n * .6 - sm(.76, .92, h) * .4, .84 + n * .24 - sm(.76, .92, h) * .14, .25]; },
    Sandstone: (u, v) => { const n = fbm(u, v, 5, 33, 5), b = noise(3, v * 18 + n * 3, 18, 5); return [n * .5 + b * .3, .82 + n * .16 + b * .16, .2]; },
    Mud: (u, v) => { const n = fbm(u, v, 5, 37, 5), f = noise(u * 60, v * 60, 60, 2); return [n * .8 + f * .15, .7 + n * .42 + (f - .5) * .1, .35 + sm(.45, .3, n) * .5]; },
    Ground: (u, v) => { const n = fbm(u, v, 8, 39, 5), c = cells(u, v, 18, 5); return [n * .5 + (1 - sm(.1, .4, c[0])) * .4, .7 + n * .4 + (1 - sm(.1, .35, c[0])) * .14 * c[2], .15]; },
    Grass: (u, v) => { const a = noise(u * 26, v * 74, 74, 1), b = noise(u * 74, v * 26, 74, 4), m = fbm(u, v, 5, 41); return [a * .5 + b * .5, .6 + a * .26 + b * .26 + (m - .5) * .3, .1]; },
    Fabric: (u, v) => { const a = Math.sin(u * 64 * 6.28) * .5 + .5, b = Math.sin(v * 64 * 6.28) * .5 + .5, n = fbm(u, v, 12, 43, 3); return [a * b * .7, .9 + a * b * .1 + (n - .5) * .16, .05]; },
    Metal: (u, v) => { const n = noise(u * 4, v * 150, 150, 3), m = fbm(u, v, 5, 47); return [.5 + (n - .5) * .16, .92 + n * .08 + (m - .5) * .14, .7 + n * .2]; },
    DiamondPlate: (u, v) => { const q = 8, x = u * q, y = v * q, i = Math.floor(x), j = Math.floor(y), f = x - i - .5, k = y - j - .5, t = (i + j) % 2 ? f + k : f - k, o = (i + j) % 2 ? f - k : f + k; const d = sm(.62, .4, Math.abs(t) * 1 + Math.abs(o) * 3.2); return [.3 + d * .6, .88 + d * .18 + fbm(u, v, 20, 2, 2) * .08, .75]; },
    CorrodedMetal: (u, v) => { const n = fbm(u, v, 7, 51, 6), k = sm(.44, .6, n); return [.6 - k * .35 + noise(u * 60, v * 60, 60, 2) * .2, 1.02 - k * .36 + (n - .5) * .2, .7 - k * .6]; },
    Ice: (u, v) => { const n = fbm(u, v, 4, 53, 5), c = cells(u, v, 5, 7); return [n * .4, .94 + n * .12 + (1 - sm(0, .03, c[1] - c[0])) * .16, .95]; },
    Snow: (u, v) => { const n = fbm(u, v, 8, 57, 5); return [n * .7, .93 + n * .1, .4]; },
    CrackedLava: (u, v) => { const c = cells(u, v, 5, 17), k = sm(.03, .16, c[1] - c[0]), n = fbm(u, v, 16, 5, 3); return [k * .8 + n * .2, k > .4 ? .42 + n * .3 : 2.0, .3]; },
    Foil: (u, v) => { const c = cells(u, v, 12, 21), n = fbm(u, v, 10, 3); return [c[0] * .6 + n * .4, .92 + c[2] * .14, .95]; },
    Pebble: (u, v) => { const c = cells(u, v, 16, 23), k = sm(.0, .35, c[1] - c[0]); return [k, .62 + k * .28 + c[2] * .24, .3]; },
  };
  // material -> [tile, studs across, bump, tone, shine, metal]
  const M = {
    SmoothPlastic: ['Plain', 8, 0, 0, .32, 0], Plastic: ['Plastic', 6, .5, 1, .3, 0], Concrete: ['Concrete', 10, .9, 1, .1, 0], Slate: ['Slate', 11, 1.5, 1, .22, 0], Rock: ['Rock', 16, 2, 1, .1, 0], Basalt: ['Basalt', 12, 1.5, 1, .14, 0],
    Brick: ['Brick', 8, 1.4, 1, .1, 0], Cobblestone: ['Cobblestone', 12, 1.8, 1, .14, 0], Pavement: ['Pavement', 8, 1, 1, .1, 0], Asphalt: ['Asphalt', 8, .8, 1, .1, 0], Wood: ['Wood', 8, .6, 1, .16, 0], WoodPlanks: ['WoodPlanks', 8, 1, 1, .16, 0],
    Marble: ['Marble', 12, 0, 1, .75, 0], Granite: ['Granite', 8, .2, 1, .5, 0], Sand: ['Sand', 10, .8, 1, .05, 0], Limestone: ['Limestone', 10, 1.1, 1, .08, 0], Sandstone: ['Sandstone', 10, 1.1, 1, .08, 0], Mud: ['Mud', 12, 1.2, 1, .3, 0], Ground: ['Ground', 12, 1.2, 1, .05, 0],
    Grass: ['Grass', 7, 1, 1, .05, 0], LeafyGrass: ['Grass', 9, 1.2, 1, .05, 0], Fabric: ['Fabric', 4, .5, 1, .04, 0], Metal: ['Metal', 8, .5, 1, .6, .75], DiamondPlate: ['DiamondPlate', 5, 1.4, 1, .6, .7], CorrodedMetal: ['CorrodedMetal', 9, 1.1, 1, .3, .4],
    Ice: ['Ice', 12, .5, 1, .8, 0], Glacier: ['Ice', 16, .8, 1, .6, 0], Snow: ['Snow', 14, .8, 1, .2, 0], CrackedLava: ['CrackedLava', 14, 1.6, 1, .1, 0], Foil: ['Foil', 6, 1, 1, .8, .7], Pebble: ['Pebble', 8, 1.6, 1, .12, 0], Glass: ['Plain', 8, 0, 0, .9, 0], Neon: ['Plain', 8, 0, 0, 0, 0], ForceField: ['Plain', 8, 0, 0, 0, 0],
    Cardboard: ['Fabric', 5, .3, 1, .05, 0], Carpet: ['Fabric', 3, 1, 1, .02, 0], CeramicTiles: ['Pavement', 4, .8, 1, .7, 0], ClayRoofTiles: ['Brick', 6, 1.4, 1, .15, 0], RoofShingles: ['Brick', 5, 1.4, 1, .08, 0], Leather: ['Rock', 3, .5, .6, .3, 0], Plaster: ['Concrete', 12, .5, .6, .05, 0], Rubber: ['Plastic', 4, .5, .6, .1, 0], Salt: ['Snow', 8, .8, 1, .2, 0],
  };
  function make(used) {
    const layers = [], of = {}, at = {};
    for (const m of used) {
      const d = M[m] || M.SmoothPlastic; if (at[d[0]] === undefined) { at[d[0]] = layers.length; layers.push(d[0]); }
      of[m] = { layer: at[d[0]], tile: d[1], bump: d[2], tone: d[3], shine: d[4], metal: d[5] };
    }
    const data = new Uint8Array(N * N * 4 * layers.length);
    layers.forEach((name, l) => {
      const f = F[name], H = new Float32Array(N * N), T = new Float32Array(N * N), S = new Float32Array(N * N);
      for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) { const r = f((x + .5) / N, (y + .5) / N), i = y * N + x; H[i] = r[0]; T[i] = r[1]; S[i] = r[2]; }
      for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
        const i = y * N + x, o = (l * N * N + i) * 4, dx = H[y * N + (x + 1) % N] - H[y * N + (x + N - 1) % N], dy = H[((y + 1) % N) * N + x] - H[((y + N - 1) % N) * N + x];
        data[o] = Math.max(0, Math.min(255, 127.5 - dx * 420)); data[o + 1] = Math.max(0, Math.min(255, 127.5 - dy * 420)); data[o + 2] = Math.max(0, Math.min(255, T[i] * 127.5)); data[o + 3] = Math.max(0, Math.min(255, S[i] * 255));
      }
    });
    return { data, size: N, count: layers.length, of };
  }
  return { make };
})();
