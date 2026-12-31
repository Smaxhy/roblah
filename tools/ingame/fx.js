// Roblox's ParticleEmitters, Beams and Trails, moved and drawn here (tools/ingame/view.html): what the
// game set on each is real; this is a stand-in for how the engine moves and paints them.
//   const fx = new Fx(THREE, textures); fx.step(line, dt, light) every picture in order; fx.quads(cam) -> pile
window.Fx = class {
  constructor() { this.P = []; this.defs = {}; this.em = {}; this.trails = {}; this.seed = 1; this.t = 0; }
  r() { this.seed = (this.seed * 16807) % 2147483647; return this.seed / 2147483647; }
  static num(seq, t, e) { // a NumberSequence at t; e: -1..1, this particle's own share of the envelope
    if (!seq || !seq.length) return 0; let a = seq[0]; if (t <= a[0]) return a[1] + a[2] * e;
    for (let i = 1; i < seq.length; i++) { const b = seq[i]; if (t <= b[0]) { const k = b[0] > a[0] ? (t - a[0]) / (b[0] - a[0]) : 1; return a[1] + (b[1] - a[1]) * k + (a[2] + (b[2] - a[2]) * k) * e; } a = b; }
    return a[1] + a[2] * e;
  }
  // our smoke, fire and explosion pictures are sheets of 16: one of them, close up (Roblox's own are one each)
  static cell(tex, n) {
    const k = /fire_main/.test(tex) ? [[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15], .04, 0] : /smoke_main/.test(tex) ? [[1, 2, 3, 4, 5, 6], .13, .13] : /explosion01_core/.test(tex) ? [[1, 2, 3, 4], .13, .13] : null; if (!k) return null;
    const c = k[0][Math.floor(n * k[0].length)], x = c % 4, y = 3 - (c >> 2), i = k[1], j = k[2], a = (x + i) / 4, b = (x + 1 - i) / 4, d = (y + j) / 4, e = (y + 1 - j) / 4; return [a, d, b, d, b, e, a, e];
  }
  static col(seq, t) {
    if (!seq || !seq.length) return [1, 1, 1]; let a = seq[0]; if (t <= a[0]) return [a[1], a[2], a[3]];
    for (let i = 1; i < seq.length; i++) { const b = seq[i]; if (t <= b[0]) { const k = b[0] > a[0] ? (t - a[0]) / (b[0] - a[0]) : 1; return [a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k]; } a = b; }
    return [a[1], a[2], a[3]];
  }
  spawn(key, def, cf, size, n, dt, vel) {
    const d = this.defs[def]; if (!d) return;
    const V = (x, y, z) => [cf[3] * x + cf[4] * y + cf[5] * z, cf[6] * x + cf[7] * y + cf[8] * z, cf[9] * x + cf[10] * y + cf[11] * z];
    for (let i = 0; i < n && this.P.length < 6000; i++) {
      const u = () => this.r() * 2 - 1;
      let q = [0, 0, 0], way;
      const face = { Top: [0, 1, 0], Bottom: [0, -1, 0], Front: [0, 0, -1], Back: [0, 0, 1], Left: [-1, 0, 0], Right: [1, 0, 0] }[d.dir] || [0, 1, 0];
      const box = size[0] + size[1] + size[2] > 0;
      if (box) {
        if (d.shape === 'Sphere') { let a; do a = [u(), u(), u()]; while (Math.hypot(...a) > 1 || Math.hypot(...a) < .01); const l = d.style === 'Surface' ? 1 / Math.hypot(...a) : 1; q = [a[0] * l * size[0] / 2, a[1] * l * size[1] / 2, a[2] * l * size[2] / 2]; way = a.map(x => x / Math.hypot(...a)); if (d.inout === 'Inward') way = way.map(x => -x); }
        else if (d.shape === 'Cylinder' || d.shape === 'Disc') { const a = this.r() * 6.283, l = d.style === 'Surface' ? 1 : Math.sqrt(this.r()); q = [Math.cos(a) * l * size[0] / 2, d.shape === 'Disc' ? 0 : u() * size[1] / 2, Math.sin(a) * l * size[2] / 2]; if (d.style === 'Surface') { way = [Math.cos(a), 0, Math.sin(a)]; if (d.inout === 'Inward') way = way.map(x => -x); } }
        else q = [u() * size[0] / 2, u() * size[1] / 2, u() * size[2] / 2];
      }
      way = way || face;
      // (within its spread: turned about the two axes across its way)
      const rad = Math.PI / 180, a = u() * d.spread[0] * rad, b = u() * d.spread[1] * rad;
      let [x, y, z] = way;
      if (Math.abs(way[1]) > .5) { [y, z] = [y * Math.cos(a) - z * Math.sin(a), y * Math.sin(a) + z * Math.cos(a)];[x, y] = [x * Math.cos(b) - y * Math.sin(b), x * Math.sin(b) + y * Math.cos(b)]; }
      else { [x, z] = [x * Math.cos(a) + z * Math.sin(a), -x * Math.sin(a) + z * Math.cos(a)];[y, z] = [y * Math.cos(b) - z * Math.sin(b), y * Math.sin(b) + z * Math.cos(b)]; }
      const sp = d.speed[0] + (d.speed[1] - d.speed[0]) * this.r(), v = V(x * sp, y * sp, z * sp), o = V(...q);
      if (d.inherit && vel) for (let k = 0; k < 3; k++) v[k] += vel[k] * d.inherit;
      const life = Math.max(.02, d.life[0] + (d.life[1] - d.life[0]) * this.r());
      // (it has been out for a part of this picture already, and has moved: at a few pictures a second rain is on the ground by now)
      const t = this.r() * dt; if (t >= life) continue;
      this.P.push({ key, def, d, p: [0, 1, 2].map(i => cf[i] + o[i] + v[i] * t), v, t, life, rot: (d.rot[0] + (d.rot[1] - d.rot[0]) * this.r()) * rad, spin: (d.rotSpeed[0] + (d.rotSpeed[1] - d.rotSpeed[0]) * this.r()) * rad, e: u(), uv: Fx.cell(d.tex, this.r()), at: d.locked ? cf.slice() : null });
    }
  }
  step(L, dt) {
    this.t += dt;
    for (const [id, d] of L.defs || []) this.defs[id] = d;
    // what is out moves
    const where = {}; for (const e of L.em) where[e[0]] = e[2];
    for (const b of L.bu) where[b[0]] = b[2];
    const keep = [];
    for (const p of this.P) {
      const h = dt * p.d.time; p.t += h; if (p.t >= p.life) continue;
      const k = p.d.drag ? Math.pow(2, -p.d.drag * h) : 1;
      for (let i = 0; i < 3; i++) { p.v[i] = (p.v[i] + p.d.acc[i] * h) * k; p.p[i] += p.v[i] * h; }
      if (p.at && where[p.key]) { const w = where[p.key]; for (let i = 0; i < 3; i++) p.p[i] += w[i] - p.at[i]; p.at = w; }
      p.rot += p.spin * h; keep.push(p);
    }
    this.P = keep;
    // what comes out now
    const seen = {};
    for (const [key, def, cf, size] of L.em) {
      seen[key] = 1; const d = this.defs[def]; if (!d) continue; const s = this.em[key] || (this.em[key] = { left: this.r(), was: cf });
      s.left += d.rate * dt; const n = Math.floor(s.left); s.left -= n;
      const vel = [0, 1, 2].map(i => (cf[i] - s.was[i]) / dt);
      for (let i = 0; i < n; i++) { const k = (i + this.r()) / Math.max(1, n), at = cf.slice(); for (let q = 0; q < 3; q++) at[q] = s.was[q] + (cf[q] - s.was[q]) * k; this.spawn(key, def, at, size, 1, dt, vel); }
      s.was = cf;
    }
    for (const k in this.em) if (!seen[k]) delete this.em[k];
    for (const [key, def, cf, size, n] of L.bu) this.spawn(key, def, cf, size, n, dt * .3);
    // trails: where they have been
    const alive = {};
    for (const [key, def, p, on] of L.tr) {
      alive[key] = 1; const d = this.defs[def]; const s = this.trails[key] || (this.trails[key] = { list: [], d });
      s.d = d; const last = s.list[s.list.length - 1];
      if (on) { if (!last || !last.on || Math.hypot(p[0] - last.p[0], p[1] - last.p[1], p[2] - last.p[2], p[3] - last.p[3], p[4] - last.p[4], p[5] - last.p[5]) >= d.min) s.list.push({ p, t: this.t, on: 1, cut: !last || !last.on }); }
      else if (last) last.on = 0;
    }
    for (const k in this.trails) { const s = this.trails[k]; while (s.list.length && this.t - s.list[0].t > (s.d ? s.d.life : 1)) s.list.shift(); if (!s.list.length && !alive[k]) delete this.trails[k]; }
    this.beams = L.be;
  }
  // every quad there is to draw: { tex, d (how far), v (4 corners), uv, c [r,g,b,a], e }
  quads(X, Y, Z, cp, lit) {
    const out = [], N = Fx.num, C = Fx.col, cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], len = a => Math.hypot(...a) || 1e-6;
    const shade = (d, c) => { const i = d.influence || 0, k = (1 - i) + i * lit, b = (d.brightness ?? 1) * k; return [c[0] * b, c[1] * b, c[2] * b]; };
    for (const p of this.P) {
      const d = p.d, k = p.t / p.life, a = 1 - N(d.clear, k, p.e); if (a <= .004) continue;
      const size = N(d.size, k, p.e); if (size <= .001) continue;
      const sq = d.squash.length ? N(d.squash, k, p.e) : 0, w = size / 2 * Math.pow(2, -sq * .5), h = size / 2 * Math.pow(2, sq * .5);
      let sx = X, sy = Y;
      if (d.orient === 'VelocityParallel' || d.orient === 'VelocityPerpendicular') {
        const l = len(p.v); const f = l > .01 ? p.v.map(x => x / l) : [0, 1, 0];
        if (d.orient === 'VelocityParallel') { sy = f; const to = [cp[0] - p.p[0], cp[1] - p.p[1], cp[2] - p.p[2]]; sx = cross(f, to); const m = len(sx); sx = sx.map(x => x / m); }
        else { const up = Math.abs(f[1]) > .95 ? [1, 0, 0] : [0, 1, 0]; sx = cross(up, f); const m = len(sx); sx = sx.map(x => x / m); sy = cross(f, sx); }
      } else if (d.orient === 'FacingCameraWorldUp') { sy = [0, 1, 0]; sx = cross(sy, Z); const m = len(sx); sx = sx.map(x => x / m); }
      const co = Math.cos(p.rot), si = Math.sin(p.rot), v = [], z = d.z || 0, to = [cp[0] - p.p[0], cp[1] - p.p[1], cp[2] - p.p[2]], far = len(to);
      if (far < .7) continue;
      const zk = z > 0 ? Math.max(0, Math.min(z, far - 1)) / far : z / far, g = 1 - zk; const o = [p.p[0] + to[0] * zk, p.p[1] + to[1] * zk, p.p[2] + to[2] * zk]; // (ZOffset: nearer or farther, and just as big on the screen)
      for (const [i, j] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) { const x = i * w * co - j * h * si, y = i * w * si + j * h * co; for (let q = 0; q < 3; q++) v.push(o[q] + (sx[q] * x + sy[q] * y) * g); }
      const near = Math.min(1, (far - .7) / 2.5);
      out.push({ tex: d.tex, uv: p.uv, d: far - z, v, c: [...shade(d, C(d.color, k)), Math.min(1, a) * near], e: d.emission, book: d.book, k, soft: size, who: p.def });
    }
    const ribbon = (tex, pts, e, who, one) => { // pts: { a, b (its two sides), u, c }
      for (let i = 0; i + 1 < pts.length; i++) { const p = pts[i], q = pts[i + 1]; if (q.cut) continue; const m = [0, 1, 2].map(k => (p.a[k] + p.b[k] + q.a[k] + q.b[k]) / 4 - cp[k]); out.push({ tex, d: len(m) - (p.z || 0), v: [...p.a, ...p.b, ...q.b, ...q.a], uv: one ? [p.u, 0, p.u, 1, q.u, 1, q.u, 0].map((x, k) => k % 2 ? one[1] + (one[5] - one[1]) * x : one[0] + (one[2] - one[0]) * x) : [p.u, 0, p.u, 1, q.u, 1, q.u, 0], c: p.c, c2: q.c, e, strip: 1, who }); }
    };
    for (const [key, def, A, B] of this.beams || []) {
      const d = this.defs[def]; if (!d) continue; const p0 = A.slice(0, 3), p3 = B.slice(0, 3);
      const p1 = [0, 1, 2].map(i => p0[i] + A[3 + i * 3] * d.c0), p2 = [0, 1, 2].map(i => p3[i] - B[3 + i * 3] * d.c1);
      const n = d.c0 || d.c1 ? Math.max(4, Math.min(40, d.segs)) : Math.min(8, Math.max(2, d.color.length + d.clear.length)), pts = []; let L = 0, last = null; const raw = [];
      for (let i = 0; i <= n; i++) { const t = i / n, s = 1 - t, p = [0, 1, 2].map(q => s * s * s * p0[q] + 3 * s * s * t * p1[q] + 3 * s * t * t * p2[q] + t * t * t * p3[q]); if (last) L += Math.hypot(p[0] - last[0], p[1] - last[1], p[2] - last[2]); raw.push([p, t, L]); last = p; }
      if (L < .01) continue; const roll = this.t * d.speed;
      for (let i = 0; i <= n; i++) {
        const [p, t, l] = raw[i], a = raw[Math.max(0, i - 1)][0], b = raw[Math.min(n, i + 1)][0]; const T = [b[0] - a[0], b[1] - a[1], b[2] - a[2]];
        const to = [cp[0] - p[0], cp[1] - p[1], cp[2] - p[2]]; let S;
        if (d.face) S = cross(T, to); else { const za = [A[5], A[8], A[11]], zb = [B[5], B[8], B[11]], up = za.map((x, q) => x * (1 - t) + zb[q] * t); S = up; } // (flat: as wide along the attachments' own Z)
        const m = len(S), w = (d.w0 + (d.w1 - d.w0) * t) / 2; S = S.map(x => x / m * w); const far = len(to), zk = d.z > 0 ? Math.max(0, Math.min(d.z, far - 1)) / far : (d.z || 0) / far; S = S.map(x => x * (1 - zk));
        const o = p.map((x, q) => x + to[q] * zk), u = d.mode === 'Stretch' ? t * d.len - roll : l / Math.max(.01, d.len) - roll;
        pts.push({ a: o.map((x, q) => x - S[q]), b: o.map((x, q) => x + S[q]), u, z: d.z, c: [...shade(d, C(d.color, t)), Math.max(0, 1 - N(d.clear, t, 0))] });
      }
      // (a puff of smoke or fire laid on a beam: one picture of the sheet, each beam its own)
      const still = d.mode === 'Stretch' && !d.speed && d.len === 1, h = [...String(key)].reduce((a, c) => (a * 31 + c.charCodeAt(0)) % 9973, 7) / 9973;
      ribbon(d.tex, pts, d.emission, def, still && this.constructor.cell(d.tex, h));
    }
    for (const k in this.trails) {
      const s = this.trails[k], d = s.d; if (!d) continue; const pts = [];
      for (let i = s.list.length - 1; i >= 0; i--) { const q = s.list[i], age = Math.min(1, (this.t - q.t) / d.life), w = d.width.length ? N(d.width, age, 0) : 1, m = [0, 1, 2].map(j => (q.p[j] + q.p[j + 3]) / 2); pts.push({ a: m.map((x, j) => x + (q.p[j] - x) * w), b: m.map((x, j) => x + (q.p[j + 3] - x) * w), u: age, cut: s.list[i + 1] && s.list[i + 1].cut, c: [...C(d.color, age).map(x => x * d.brightness), Math.max(0, 1 - N(d.clear, age, 0))] }); }
      ribbon(d.tex, pts, d.emission, 'trail ' + k + ' ' + JSON.stringify(d));
    }
    return out.sort((a, b) => b.d - a.d);
  }
};
