/*
  THE 3D BACKDROP, DRAWN: a backdrop-scene/1 JSON (tools/backdrop/scene.luau: what a backdrop
  module such as src/client/BackdropSkyline.luau built, where its camera is, and how the light
  stands) rendered with three.js the way Roblox roughly would draw it:
    the sky      per pixel from the sun and moon, the Atmosphere's colour, decay, glare and haze,
                 the Terrain's Clouds (cover, density, colour) and the stars at night
    the parts    lit by OutdoorAmbient, the sun (or the moon), fogged by the Atmosphere's density;
                 Neon unlit and glowing, Glass shiny with the sky in it, ForceField additive
    the effects  particles (rain as streaks, snow, smoke, sparks, a Gate's swirl), lights as
                 glows, SurfaceGui text on its face
    the post     Bloom on what's bright, the ColorCorrection grade, ExposureCompensation, and the
                 DepthOfField blur
  An approximation, to judge a composition, its colours and how text over it reads; Studio is
  the real thing.
    GuiScene.draw(canvas, W, H, dpr, scene) -> { warnings }
*/
(function () {
  "use strict";
  const clamp = (x, a, b) => Math.max(a, Math.min(b, x));
  const mix = (a, b, t) => a + (b - a) * t;
  const mix3 = (a, b, t) => [mix(a[0], b[0], t), mix(a[1], b[1], t), mix(a[2], b[2], t)];
  const add3 = (a, b, k) => [a[0] + b[0] * k, a[1] + b[1] * k, a[2] + b[2] * k];
  const mul3 = (a, k) => [a[0] * k, a[1] * k, a[2] * k];
  const smooth = (a, b, x) => { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };
  const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
  const arr = (x) => (Array.isArray(x) ? x : []);
  const norm = (a) => { const l = Math.hypot(a[0], a[1], a[2]) || 1; return [a[0] / l, a[1] / l, a[2] / l]; };
  function rand(seed) {
    let s = seed % 2147483647;
    if (s <= 0) s += 2147483646;
    return () => (s = (s * 48271) % 2147483647) / 2147483647;
  }
  // value noise for the clouds
  function hash2(x, y) {
    let h = (x * 374761393 + y * 668265263) | 0;
    h = (h ^ (h >>> 13)) * 1274126177;
    return ((h ^ (h >>> 16)) >>> 0) / 4294967295;
  }
  function vnoise(x, y) {
    const xi = Math.floor(x), yi = Math.floor(y), xf = x - xi, yf = y - yi;
    const u = xf * xf * (3 - 2 * xf), v = yf * yf * (3 - 2 * yf);
    const a = hash2(xi, yi), b = hash2(xi + 1, yi), c = hash2(xi, yi + 1), d = hash2(xi + 1, yi + 1);
    return mix(mix(a, b, u), mix(c, d, u), v);
  }
  function fbm(x, y) {
    let s = 0, a = 0.5, f = 1;
    for (let i = 0; i < 5; i++) { s += a * vnoise(x * f, y * f); f *= 2.03; a *= 0.5; }
    return s;
  }

  // ── the camera ──
  function cameraOf(scene, W, H) {
    const c = scene.camera.cframe;
    const right = [c[3], c[6], c[9]], up = [c[4], c[7], c[10]], back = [c[5], c[8], c[11]];
    const look = [-back[0], -back[1], -back[2]];
    const tanY = Math.tan(((scene.camera.fov || 70) * Math.PI) / 360);
    return { pos: [c[0], c[1], c[2]], right, up, look, tanY, tanX: tanY * (W / H) };
  }
  function rayOf(cam, u, v) {
    // u, v in -1..1 (v up)
    return norm(add3(add3(cam.look, cam.right, u * cam.tanX), cam.up, v * cam.tanY));
  }

  // ── the sky ──
  function skyModel(L) {
    const sun = norm(L.sun || [0.3, 0.6, 0.3]);
    const moon = norm(L.moon || [-sun[0], -sun[1], -sun[2]]);
    const atmo = L.atmosphere || { density: 0.3, offset: 0.2, color: [199, 199, 199], decay: [106, 112, 125], glare: 0, haze: 0 };
    const day = smooth(-0.14, 0.3, sun[1]);
    const twilight = clamp(1 - Math.abs(sun[1] + 0.02) / 0.3, 0, 1);
    const night = 1 - smooth(-0.2, 0.02, sun[1]);
    const sunH = norm([sun[0], 0, sun[2]]);
    const zenith = mix3(mix3([5, 7, 18], [34, 46, 92], twilight), [64, 116, 200], day);
    return { sun, moon, atmo, day, twilight, night, sunH, zenith, clouds: L.clouds, brightness: L.brightness ?? 2 };
  }
  function skyColor(m, d) {
    const e = d[1];
    const a = m.atmo;
    const dh = norm([d[0], 0, d[2]]);
    const side = (1 + dot(dh, m.sunH)) / 2; // 1 toward the sun
    // the horizon: day haze, twilight's glow on the sun's side and decay away from it, a dark night
    const dayH = mix3(a.color, [232, 238, 246], 0.35);
    const twH = mix3(mul3(a.decay, 1.05), mix3(a.color, [255, 168, 96], 0.25), Math.pow(side, 1.6));
    const nightH = add3(mul3(a.color, 0.2), [10, 10, 16], 1);
    let hor = mix3(nightH, twH, smooth(0.02, 0.6, m.twilight * (1 - m.night * 0.6)));
    hor = mix3(hor, dayH, m.day * (1 - m.twilight * 0.55));
    const hazeK = 2.2 + 3.2 / (1 + (a.haze || 0)); // more haze: a wider band
    const t = Math.pow(1 - clamp(e, 0, 1), hazeK);
    let c = mix3(m.zenith, hor, t);
    if (e < 0) c = mix3(hor, mul3(hor, 0.72), clamp(-e * 6, 0, 1));
    // the sun: its glare, its disk
    const cs = dot(d, m.sun);
    if (m.sun[1] > -0.12) {
      const vis = smooth(-0.12, 0.02, m.sun[1]);
      const glow = ((a.glare || 0) * 0.55 + m.twilight * 0.6 + 0.12) * Math.pow(Math.max(cs, 0), 10) * vis;
      c = add3(c, mix3([255, 236, 200], [255, 150, 70], m.twilight), glow);
      c = add3(c, [255, 220, 170], 0.25 * Math.pow(Math.max(cs, 0), 160) * vis);
      if (cs > 0.99965 && e > -0.01) c = mix3(c, [255, 250, 236], 0.95);
    }
    // the moon
    const cm = dot(d, m.moon);
    if (m.night > 0.3 && m.moon[1] > 0) {
      c = add3(c, [150, 170, 220], 0.08 * Math.pow(Math.max(cm, 0), 60) * m.night);
      if (cm > 0.99985) c = mix3(c, [230, 236, 248], 0.9 * m.night);
    }
    // the clouds: a layer overhead, seen in perspective, lit by the sun's side
    const cl = m.clouds;
    if (cl && e > 0.012) {
      const k = 1 / e;
      const px = d[0] * k * 0.9 + 13.1, pz = d[2] * k * 0.9 + 7.7;
      const n = fbm(px, pz);
      const cover = cl.cover ?? 0.5;
      const th = 1 - cover * 0.95;
      const alpha = smooth(th - 0.05, th + 0.22, n) * (0.35 + 0.65 * (cl.density ?? 0.5)) * smooth(0.012, 0.09, e);
      if (alpha > 0.002) {
        const lit = mix(0.16, 1, m.day) + m.twilight * 0.25;
        let cc = mul3(cl.color || [255, 255, 255], lit);
        cc = mix3(cc, [255, 150, 90], m.twilight * Math.pow(side, 2) * 0.55 * (1 - m.night));
        cc = mix3(cc, mul3(hor, 0.9), 0.25 + 0.4 * m.night);
        c = mix3(c, cc, clamp(alpha, 0, 0.95));
      }
    }
    return c;
  }
  function drawSky(ctx, W, H, cam, m) {
    // at a quarter of the size, smoothed up
    const sw = Math.max(2, Math.ceil(W / 4)), sh = Math.max(2, Math.ceil(H / 4));
    const off = document.createElement("canvas");
    off.width = sw; off.height = sh;
    const g = off.getContext("2d");
    const img = g.createImageData(sw, sh);
    for (let y = 0; y < sh; y++) {
      for (let x = 0; x < sw; x++) {
        const d = rayOf(cam, ((x + 0.5) / sw) * 2 - 1, 1 - ((y + 0.5) / sh) * 2);
        const c = skyColor(m, d);
        const i = (y * sw + x) * 4;
        img.data[i] = clamp(c[0], 0, 255); img.data[i + 1] = clamp(c[1], 0, 255); img.data[i + 2] = clamp(c[2], 0, 255); img.data[i + 3] = 255;
      }
    }
    g.putImageData(img, 0, 0);
    ctx.imageSmoothingEnabled = true;
    ctx.imageSmoothingQuality = "high";
    ctx.drawImage(off, 0, 0, W, H);
    // the stars
    if (m.night > 0.2) {
      const r = rand(777);
      const proj = projector(cam, W, H);
      for (let i = 0; i < 1400; i++) {
        const z = r() * 2 - 1, t = r() * Math.PI * 2, rr = Math.sqrt(1 - z * z);
        const d = [rr * Math.cos(t), Math.abs(z), rr * Math.sin(t)];
        if (d[1] < 0.06) continue;
        const p = proj([cam.pos[0] + d[0] * 1e5, cam.pos[1] + d[1] * 1e5, cam.pos[2] + d[2] * 1e5]);
        if (!p) continue;
        const b = r();
        ctx.fillStyle = `rgba(235,240,255,${(0.25 + 0.75 * b * b) * m.night * smooth(0.06, 0.3, d[1]) * (m.clouds ? 1 - 0.6 * (m.clouds.cover || 0) : 1)})`;
        const s = b > 0.93 ? 2 : 1.2;
        ctx.fillRect(p[0], p[1], s, s);
      }
    }
  }
  function projector(cam, W, H) {
    return (p) => {
      const v = [p[0] - cam.pos[0], p[1] - cam.pos[1], p[2] - cam.pos[2]];
      const z = dot(v, cam.look);
      if (z <= 0.1) return null;
      const x = dot(v, cam.right) / (z * cam.tanX), y = dot(v, cam.up) / (z * cam.tanY);
      if (Math.abs(x) > 1.2 || Math.abs(y) > 1.2) return null;
      return [((x + 1) / 2) * W, ((1 - y) / 2) * H, z];
    };
  }

  // ── the parts ──
  function wedgeGeometry(THREE, x, y, z) {
    const hx = x / 2, hy = y / 2, hz = z / 2;
    const v = [[-hx, -hy, -hz], [hx, -hy, -hz], [hx, -hy, hz], [-hx, -hy, hz], [-hx, hy, hz], [hx, hy, hz]];
    const tris = [[0, 2, 1], [0, 3, 2], [3, 5, 2], [3, 4, 5], [0, 1, 5], [0, 5, 4], [0, 4, 3], [1, 2, 5]];
    const pos = [];
    for (const t of tris) for (const i of [t[0], t[2], t[1]]) pos.push(...v[i]);
    const geo = new THREE.BufferGeometry();
    geo.setAttribute("position", new THREE.Float32BufferAttribute(pos, 3));
    geo.computeVertexNormals();
    return geo;
  }
  function cornerWedgeGeometry(THREE, x, y, z) {
    // Roblox's CornerWedge: the apex over the (+X, -Z) corner... drawn as a pyramid to that corner
    const hx = x / 2, hy = y / 2, hz = z / 2;
    const v = [[-hx, -hy, -hz], [hx, -hy, -hz], [hx, -hy, hz], [-hx, -hy, hz], [hx, hy, -hz]];
    const tris = [[0, 2, 1], [0, 3, 2], [0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]];
    const pos = [];
    for (const t of tris) for (const i of [t[0], t[2], t[1]]) pos.push(...v[i]);
    const geo = new THREE.BufferGeometry();
    geo.setAttribute("position", new THREE.Float32BufferAttribute(pos, 3));
    geo.computeVertexNormals();
    return geo;
  }
  const geoCache = new Map();
  function partGeometry(THREE, part) {
    const s = part.size;
    const key = part.class + part.shape + s.join(",");
    if (geoCache.has(key)) return geoCache.get(key);
    let geo;
    if (part.class === "WedgePart") geo = wedgeGeometry(THREE, s[0], s[1], s[2]);
    else if (part.class === "CornerWedgePart") geo = cornerWedgeGeometry(THREE, s[0], s[1], s[2]);
    else if (part.shape === "Ball") geo = new THREE.SphereGeometry(Math.min(s[0], s[1], s[2]) / 2, 20, 14);
    else if (part.shape === "Cylinder") {
      const r = Math.min(s[1], s[2]) / 2;
      geo = new THREE.CylinderGeometry(r, r, s[0], 24);
      geo.rotateZ(Math.PI / 2);
    } else geo = new THREE.BoxGeometry(s[0], s[1], s[2]);
    geoCache.set(key, geo);
    return geo;
  }
  const mat4 = (THREE, cf) => new THREE.Matrix4().set(cf[3], cf[4], cf[5], cf[0], cf[6], cf[7], cf[8], cf[1], cf[9], cf[10], cf[11], cf[2], 0, 0, 0, 1);

  // the Atmosphere's fog: exponential with distance (Roblox's haze, roughly), not three's exp2
  function useExpFog(THREE) {
    if (THREE.ShaderChunk.__expFog) return;
    THREE.ShaderChunk.fog_fragment = THREE.ShaderChunk.fog_fragment.replace(
      "float fogFactor = 1.0 - exp( - fogDensity * fogDensity * fogDepth * fogDepth );",
      "float fogFactor = 1.0 - exp( - fogDensity * fogDepth );");
    THREE.ShaderChunk.__expFog = true;
  }

  // ── sprites ──
  const spriteTex = {};
  function spriteTexture(THREE, kind) {
    if (spriteTex[kind]) return spriteTex[kind];
    const c = document.createElement("canvas");
    c.width = c.height = 64;
    const g = c.getContext("2d");
    const radial = (stops) => {
      const r = g.createRadialGradient(32, 32, 0, 32, 32, 32);
      stops.forEach(([o, a]) => r.addColorStop(o, `rgba(255,255,255,${a})`));
      return r;
    };
    if (kind === "ring") {
      g.strokeStyle = "rgba(255,255,255,0.28)"; g.lineWidth = 12; g.beginPath(); g.arc(32, 32, 22, 0, Math.PI * 2); g.stroke();
      g.strokeStyle = "rgba(255,255,255,0.8)"; g.lineWidth = 3; g.beginPath(); g.arc(32, 32, 22, 0, Math.PI * 2); g.stroke();
    } else if (kind === "smoke") {
      g.fillStyle = radial([[0, 0.7], [0.5, 0.38], [1, 0]]); g.fillRect(0, 0, 64, 64);
    } else if (kind === "flake") {
      g.fillStyle = radial([[0, 1], [0.35, 0.8], [1, 0]]); g.fillRect(0, 0, 64, 64);
    } else {
      g.fillStyle = radial([[0, 1], [0.25, 0.55], [1, 0]]); g.fillRect(0, 0, 64, 64);
    }
    const t = new THREE.CanvasTexture(c);
    spriteTex[kind] = t;
    return t;
  }

  // ── text on a face ──
  const FACE = {
    Front: { n: [0, 0, -1], u: [-1, 0, 0], v: [0, 1, 0], w: 0, h: 1 },
    Back: { n: [0, 0, 1], u: [1, 0, 0], v: [0, 1, 0], w: 0, h: 1 },
    Right: { n: [1, 0, 0], u: [0, 0, -1], v: [0, 1, 0], w: 2, h: 1 },
    Left: { n: [-1, 0, 0], u: [0, 0, 1], v: [0, 1, 0], w: 2, h: 1 },
    Top: { n: [0, 1, 0], u: [1, 0, 0], v: [0, 0, -1], w: 0, h: 2 },
    Bottom: { n: [0, -1, 0], u: [1, 0, 0], v: [0, 0, 1], w: 0, h: 2 },
  };
  function textMesh(THREE, t) {
    const f = FACE[t.face] || FACE.Front;
    const fw = t.size[f.w], fh = t.size[f.h];
    const box = t.box || [0, 0, 1, 1];
    const pw = Math.max(0.1, fw * box[2]), ph = Math.max(0.1, fh * box[3]);
    const cw = 512, ch = Math.max(16, Math.min(1024, Math.round((cw * ph) / pw)));
    const c = document.createElement("canvas");
    c.width = cw; c.height = ch;
    const g = c.getContext("2d");
    if (t.bg) { g.fillStyle = `rgb(${t.bg.join(",")})`; g.fillRect(0, 0, cw, ch); }
    let size = ch * 0.72;
    const font = (s) => `700 ${s}px "Montserrat", "WenQuanYi Zen Hei", system-ui, sans-serif`;
    g.font = font(size);
    const lines = String(t.text).split("\n");
    const widest = Math.max(...lines.map((l) => g.measureText(l).width));
    size = Math.min(size / lines.length, (size * cw * 0.92) / Math.max(1, widest));
    g.font = font(size);
    g.fillStyle = `rgba(${t.color.join(",")},${1 - (t.transparency || 0)})`;
    g.textAlign = "center"; g.textBaseline = "middle";
    lines.forEach((l, i) => g.fillText(l, cw / 2, ch / 2 + (i - (lines.length - 1) / 2) * size * 1.05));
    const tex = new THREE.CanvasTexture(c);
    const mesh = new THREE.Mesh(new THREE.PlaneGeometry(pw, ph), new THREE.MeshBasicMaterial({ map: tex, transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2 }));
    // place it: the face's centre, out a hair, then the box's offset within the face
    const half = [t.size[0] / 2, t.size[1] / 2, t.size[2] / 2];
    const out = f.n.map((n, i) => n * (half[i] + 0.06));
    const cu = (box[0] + box[2] / 2 - 0.5) * fw, cv = (0.5 - box[1] - box[3] / 2) * fh;
    const local = [out[0] + f.u[0] * cu + f.v[0] * cv, out[1] + f.u[1] * cu + f.v[1] * cv, out[2] + f.u[2] * cu + f.v[2] * cv];
    const basis = new THREE.Matrix4().makeBasis(new THREE.Vector3(...f.u), new THREE.Vector3(...f.v), new THREE.Vector3(...f.n));
    basis.setPosition(local[0], local[1], local[2]);
    const m = mat4(THREE, t.cframe).multiply(basis);
    m.decompose(mesh.position, mesh.quaternion, mesh.scale);
    return mesh;
  }

  let renderer = null;
  function draw(canvas, W, H, dpr, scene) {
    const warnings = [];
    const THREE = window.THREE;
    const w = Math.max(1, Math.round(W * dpr)), h = Math.max(1, Math.round(H * dpr));
    canvas.width = w; canvas.height = h;
    canvas.style.width = W + "px"; canvas.style.height = H + "px";
    const ctx = canvas.getContext("2d");
    const L = scene.lighting || {};
    const cam = cameraOf(scene, w, h);
    const m = skyModel(L);
    drawSky(ctx, w, h, cam, m);
    if (!THREE) { warnings.push("no three.js"); return { warnings }; }
    useExpFog(THREE);
    try {
      if (!renderer) {
        renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true, logarithmicDepthBuffer: true });
        renderer.setPixelRatio(1);
        renderer.setClearColor(0x000000, 0);
      }
      renderer.setSize(w, h, false);
      const sc = new THREE.Scene();
      const col = (c, k = 1) => new THREE.Color(clamp((c[0] * k) / 255, 0, 4), clamp((c[1] * k) / 255, 0, 4), clamp((c[2] * k) / 255, 0, 4));
      // the light: OutdoorAmbient from the sky, Ambient from below, the sun or the moon
      const bright = L.brightness ?? 2;
      const outdoor = L.outdoor || [128, 128, 128], amb = L.ambient || [70, 70, 70];
      const ambK = 0.55 + 0.25 * Math.min(bright, 3) / 3;
      sc.add(new THREE.HemisphereLight(col(outdoor, ambK * 1.15), col(amb, ambK * 0.9), 1));
      const sun = m.sun;
      if (sun[1] > -0.06) {
        const k = smooth(-0.06, 0.2, sun[1]);
        const sunCol = mix3([255, 150, 80], [255, 246, 232], smooth(0.02, 0.4, sun[1]));
        const dl = new THREE.DirectionalLight(col(sunCol), Math.min(bright, 4) * 0.42 * k);
        dl.position.set(sun[0], sun[1] + 0.02, sun[2]);
        sc.add(dl);
      }
      if (m.moon[1] > 0 && m.night > 0.2) {
        const ml = new THREE.DirectionalLight(col([150, 170, 230]), 0.22 * m.night * Math.min(bright, 3) / 2);
        ml.position.set(m.moon[0], m.moon[1], m.moon[2]);
        sc.add(ml);
      }
      // the haze the parts sink into: the sky's horizon colour where the camera looks
      const a = m.atmo;
      const lookH = norm([cam.look[0], 0.015, cam.look[2]]);
      const fogC = skyColor(Object.assign({}, m, { clouds: null }), lookH);
      const density = (a.density ?? 0.3) * 0.0016 * (1 - (a.offset ?? 0) * 0.55);
      sc.fog = new THREE.FogExp2(col(fogC), density);
      const skyAvg = skyColor(Object.assign({}, m, { clouds: null }), norm([cam.look[0], 0.35, cam.look[2]]));

      const neonMeshes = [], otherMeshes = [];
      const matCache = new Map();
      for (const part of arr(scene.parts)) {
        const color = part.color;
        const tr = part.transparency || 0;
        const key = part.material + color.join(",") + "|" + tr + "|" + (part.reflectance || 0);
        let mat = matCache.get(key);
        if (!mat) {
          if (part.material === "Neon") mat = new THREE.MeshBasicMaterial({ color: col(color, 1.08) });
          else if (part.material === "ForceField") mat = new THREE.MeshBasicMaterial({ color: col(color), transparent: true, opacity: 0.3, blending: THREE.AdditiveBlending, depthWrite: false });
          else if (part.material === "Glass") {
            const r = Math.max(part.reflectance || 0, 0.12);
            mat = new THREE.MeshPhongMaterial({ color: col(mix3(color, [0, 0, 0], 0.15)), specular: col([150, 160, 180]), shininess: 90, emissive: col(skyAvg, r * 0.45) });
          } else if (["Metal", "DiamondPlate", "Foil", "CorrodedMetal"].includes(part.material)) mat = new THREE.MeshPhongMaterial({ color: col(color), specular: col([70, 70, 74]), shininess: 40, emissive: col(skyAvg, (part.reflectance || 0) * 0.4) });
          else if ((part.reflectance || 0) > 0.05) mat = new THREE.MeshPhongMaterial({ color: col(color), specular: col([90, 96, 110]), shininess: 70, emissive: col(skyAvg, part.reflectance * 0.5) });
          else mat = new THREE.MeshLambertMaterial({ color: col(color) });
          if (tr > 0 && part.material !== "ForceField") { mat.transparent = true; mat.opacity = 1 - tr; mat.depthWrite = tr < 0.5; }
          matCache.set(key, mat);
        }
        const mesh = new THREE.Mesh(partGeometry(THREE, part), mat);
        mat4(THREE, part.cframe).decompose(mesh.position, mesh.quaternion, mesh.scale);
        mesh.matrixAutoUpdate = false;
        mesh.updateMatrix();
        sc.add(mesh);
        (part.material === "Neon" || part.material === "ForceField" ? neonMeshes : otherMeshes).push(mesh);
      }
      for (const t of arr(scene.texts)) {
        try { const tm = textMesh(THREE, t); sc.add(tm); neonMeshes.push(tm); } catch (e) { warnings.push("text: " + e.message); }
      }
      // effects, the same every time
      let seed = 4242;
      const rnd = () => (seed = (seed * 48271) % 2147483647) / 2147483647;
      const glows = [];
      const sprite = (kind, pos, size, color, opacity, additive) => {
        const mt = new THREE.SpriteMaterial({ map: spriteTexture(THREE, kind), color, transparent: true, opacity: clamp(opacity, 0, 1), depthWrite: false, blending: additive ? THREE.AdditiveBlending : THREE.NormalBlending, fog: true });
        const sp = new THREE.Sprite(mt);
        sp.position.set(pos[0], pos[1], pos[2]);
        sp.scale.set(size, size, 1);
        sc.add(sp);
        if (additive) glows.push(sp);
        return sp;
      };
      for (const l of arr(scene.lights)) {
        if (l.brightness <= 0.05) continue;
        sprite("glow", l.pos, Math.max(3, l.range * 0.6), col(l.color), Math.min(0.5, l.brightness / 10), true);
      }
      const rainPos = [], rainCols = [];
      for (const e of arr(scene.emitters)) {
        const tex = e.texture || "";
        const cs = arr(e.colors); const c0 = cs[0] || [255, 255, 255], c1 = cs[cs.length - 1] || c0;
        const up = e.up || [0, 1, 0];
        const dir = e.dir === "Bottom" ? up.map((x) => -x) : e.dir === "Top" ? up : up;
        const life = (e.life[0] + e.life[1]) / 2, speed = (e.speed[0] + e.speed[1]) / 2;
        const alpha = 1 - (e.transparency || 0);
        const box = e.box || [0, 0, 0];
        const inBox = () => [e.pos[0] + (rnd() - 0.5) * box[0], e.pos[1] + (rnd() - 0.5) * box[1], e.pos[2] + (rnd() - 0.5) * box[2]];
        if ((e.squash || 0) < -1 && speed > 30) {
          // rain: streaks falling through the emitter's box and the fall below it
          const n = Math.min(2600, Math.round(e.rate * life));
          const len = speed * 0.035;
          for (let i = 0; i < n; i++) {
            const p = inBox();
            const fall = rnd() * speed * life;
            const q = [p[0] + dir[0] * fall, p[1] + dir[1] * fall, p[2] + dir[2] * fall];
            rainPos.push(q[0], q[1], q[2], q[0] - dir[0] * len, q[1] - dir[1] * len, q[2] - dir[2] * len);
            const cc = mix3(c0, [255, 255, 255], 0.1);
            rainCols.push(cc[0] / 255, cc[1] / 255, cc[2] / 255, cc[0] / 255, cc[1] / 255, cc[2] / 255);
          }
          continue;
        }
        const smoke = /smoke/.test(tex);
        const n = Math.min(smoke ? 30 : 160, Math.max(1, Math.round(e.rate * life)));
        const big = e.size0 > 8 || e.size > 8;
        for (let i = 0; i < n; i++) {
          const age = rnd() * life;
          const k = age / Math.max(0.01, life);
          let p = box[0] + box[1] + box[2] > 1 ? inBox() : e.pos.slice();
          const sp = (e.spread[0] || 0) / 90;
          const dd = norm([dir[0] + (rnd() - 0.5) * sp * 2, dir[1] + (rnd() - 0.5) * sp * 2, dir[2] + (rnd() - 0.5) * sp * 2]);
          const v = speed * age;
          p = [p[0] + dd[0] * v + 0.5 * e.accel[0] * age * age, p[1] + dd[1] * v + 0.5 * e.accel[1] * age * age, p[2] + dd[2] * v + 0.5 * e.accel[2] * age * age];
          const c = col(mix3(c0, c1, k));
          if (smoke) sprite("smoke", p, Math.max(1, mix(e.size0 || e.size, e.size * 1.4, k)), c, alpha * (1 - k) * 0.85, false);
          else if (big) sprite("ring", e.pos, Math.max(2, e.size0 || e.size), c, alpha * 0.5, true);
          else if (/sparkle/.test(tex) && speed < 12 && (e.light || 0) < 0.5) sprite("flake", p, Math.max(0.25, e.size), c, alpha * 0.9, false);
          else sprite("glow", p, Math.max(0.3, e.size * 1.6), c, alpha * 0.85, (e.light || 0) >= 0.4);
          if (big) break;
        }
      }
      if (rainPos.length) {
        const geo = new THREE.BufferGeometry();
        geo.setAttribute("position", new THREE.Float32BufferAttribute(rainPos, 3));
        geo.setAttribute("color", new THREE.Float32BufferAttribute(rainCols, 3));
        sc.add(new THREE.LineSegments(geo, new THREE.LineBasicMaterial({ vertexColors: true, transparent: true, opacity: 0.32, depthWrite: false })));
      }
      const camera = new THREE.PerspectiveCamera(scene.camera.fov || 70, w / h, 0.5, 60000);
      mat4(THREE, scene.camera.cframe).decompose(camera.position, camera.quaternion, camera.scale);
      renderer.render(sc, camera);
      ctx.drawImage(renderer.domElement, 0, 0, w, h);

      // bloom: what's bright (Neon, glows), blurred and added
      const bloom = L.bloom;
      if (bloom && bloom.intensity > 0) {
        const black = new THREE.MeshBasicMaterial({ color: 0x000000 });
        const saved = otherMeshes.map((x) => x.material);
        otherMeshes.forEach((x) => { x.material = black; });
        const bg = sc.background;
        sc.fog.color = new THREE.Color(0, 0, 0);
        renderer.render(sc, camera);
        otherMeshes.forEach((x, i) => { x.material = saved[i]; });
        sc.background = bg;
        const mask = document.createElement("canvas");
        const q = 0.5;
        mask.width = Math.ceil(w * q); mask.height = Math.ceil(h * q);
        const mg = mask.getContext("2d");
        mg.drawImage(renderer.domElement, 0, 0, mask.width, mask.height);
        const radius = Math.max(2, (bloom.size || 24) * 0.42 * (h / 900) * q);
        const blur = document.createElement("canvas");
        blur.width = mask.width; blur.height = mask.height;
        const bgx = blur.getContext("2d");
        ctx.save();
        ctx.globalCompositeOperation = "lighter";
        for (const [rk, ak] of [[0.35, 0.55], [1, 0.5], [2.4, 0.35]]) {
          bgx.clearRect(0, 0, blur.width, blur.height);
          bgx.filter = `blur(${radius * rk}px)`;
          bgx.drawImage(mask, 0, 0);
          ctx.globalAlpha = clamp(bloom.intensity * ak * (1.15 - (bloom.threshold ?? 0.9) * 0.3), 0, 1);
          ctx.drawImage(blur, 0, 0, w, h);
        }
        ctx.restore();
      }
      sc.traverse((o) => { if (o.material && o.material.map && o.material.map !== spriteTex.glow) { /* textures are small */ } });
      matCache.forEach((x) => x.dispose());
    } catch (e) {
      warnings.push("scene: " + e.message);
    }

    // sun rays: a soft bloom round the sun when it's in front
    const rays = L.sunrays;
    if (rays && rays.intensity > 0 && m.sun[1] > -0.05) {
      const p = projector(cam, w, h)([cam.pos[0] + m.sun[0] * 1e5, cam.pos[1] + m.sun[1] * 1e5, cam.pos[2] + m.sun[2] * 1e5]);
      if (p) {
        const r = Math.max(w, h) * (0.25 + rays.spread * 0.5);
        const gr = ctx.createRadialGradient(p[0], p[1], 0, p[0], p[1], r);
        gr.addColorStop(0, `rgba(255,236,200,${clamp(rays.intensity * 2.2, 0, 0.8)})`);
        gr.addColorStop(1, "rgba(255,220,180,0)");
        ctx.save(); ctx.globalCompositeOperation = "lighter"; ctx.fillStyle = gr; ctx.fillRect(0, 0, w, h); ctx.restore();
      }
    }
    // the grade: exposure, then ColorCorrection (tint, brightness, contrast, saturation)
    const gr = L.grade || {};
    const tint = gr.tint || [255, 255, 255];
    const ex = Math.pow(2, L.exposure || 0);
    const img = ctx.getImageData(0, 0, w, h);
    const d = img.data;
    const tr = tint[0] / 255, tg = tint[1] / 255, tb = tint[2] / 255;
    const br = gr.brightness || 0, con = 1 + (gr.contrast || 0), sat = 1 + (gr.saturation || 0);
    for (let i = 0; i < d.length; i += 4) {
      let r = (d[i] / 255) * ex * tr, g = (d[i + 1] / 255) * ex * tg, b = (d[i + 2] / 255) * ex * tb;
      r += br; g += br; b += br;
      r = (r - 0.5) * con + 0.5; g = (g - 0.5) * con + 0.5; b = (b - 0.5) * con + 0.5;
      const lum = 0.299 * r + 0.587 * g + 0.114 * b;
      r = lum + (r - lum) * sat; g = lum + (g - lum) * sat; b = lum + (b - lum) * sat;
      d[i] = clamp(r * 255, 0, 255); d[i + 1] = clamp(g * 255, 0, 255); d[i + 2] = clamp(b * 255, 0, 255);
    }
    ctx.putImageData(img, 0, 0);
    // depth of field: what's past the focus goes soft (the whole backdrop is far)
    const dof = L.dof;
    if (dof && dof.far > 0.02) {
      const tmp = document.createElement("canvas");
      tmp.width = w; tmp.height = h;
      const tg2 = tmp.getContext("2d");
      tg2.filter = `blur(${Math.max(1, dof.far * 7 * (h / 900))}px)`;
      tg2.drawImage(canvas, 0, 0);
      ctx.drawImage(tmp, 0, 0);
    }
    return { warnings };
  }

  window.GuiScene = { draw, version: 1 };
})();
