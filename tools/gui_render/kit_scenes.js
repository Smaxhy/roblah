#!/usr/bin/env node
/*
  PICTURES OF THE BLENDER KITS AS THE CLIENT BUILDS THEM (BitLeveling), before and after.

  tests/kit_runtime_check, run with KIT_SCENES=<folder>, writes the scenes it built as JSON:
  every part that shows (its shape, size, place, colour, material, transparency on that client),
  every MeshPart by the EditableMesh it was made from (geo.json: the vertices, normals and
  triangles Hunter/KitFromData gave it, unpacked from Hunter/KitPack), and the camera. This draws
  each pair, <name>_before.json (parts only) and <name>_after.json (the kit laid over them), side
  by side through three.js, and each on its own:

    KIT_SCENES=out lune run tests/kit_runtime_check
    node tools/gui_render/kit_scenes.js out [--width 960] [--only opening,boss]

  -> out/<name>_pair.png, out/<name>_before.png, out/<name>_after.png. A plain renderer (a sky,
  a sun, no shadows): enough to see what wears a mesh and how it reads, not Roblox's lighting.
*/
const fs = require("fs");
const path = require("path");

const args = process.argv.slice(2);
const dir = args.find((a) => !a.startsWith("--")) || "out";
const opt = (name, dflt) => {
  const i = args.indexOf("--" + name);
  return i >= 0 ? args[i + 1] : dflt;
};
const WIDTH = Number(opt("width", 960));
const HEIGHT = Math.round((WIDTH * 9) / 16);
const ONLY = opt("only", "").split(",").filter(Boolean);

const LABELS = {
  before: "before: parts only (no kit, or EditableMesh not allowed)",
  after: "after: the Blender kit, built on this client from Hunter/KitPack",
};

function page() {
  /* runs in the browser */
  const THREE = window.THREE;
  const renderer = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  renderer.setPixelRatio(1);
  if ("outputEncoding" in renderer) renderer.outputEncoding = THREE.sRGBEncoding;
  const geoCache = {};
  const unit = {
    Block: new THREE.BoxGeometry(1, 1, 1),
    Ball: new THREE.SphereGeometry(0.5, 20, 14),
    Head: new THREE.SphereGeometry(0.5, 20, 14),
    Cylinder: (() => {
      const g = new THREE.CylinderGeometry(0.5, 0.5, 1, 20);
      g.rotateZ(Math.PI / 2); // Roblox's cylinders run along X
      return g;
    })(),
    Wedge: (() => {
      // the slope from the top of the back (+Z) down to the bottom of the front (-Z)
      const p = [
        [-0.5, -0.5, -0.5], [0.5, -0.5, -0.5], [0.5, -0.5, 0.5], [-0.5, -0.5, 0.5],
        [-0.5, 0.5, 0.5], [0.5, 0.5, 0.5],
      ];
      const f = [[0, 2, 1], [0, 3, 2], [3, 5, 2], [3, 4, 5], [0, 1, 5], [0, 5, 4], [0, 4, 3], [1, 2, 5]];
      const pos = [];
      for (const t of f) for (const i of t) pos.push(...p[i]);
      const g = new THREE.BufferGeometry();
      g.setAttribute("position", new THREE.Float32BufferAttribute(pos, 3));
      g.computeVertexNormals();
      return g;
    })(),
  };
  unit.CornerWedge = unit.Wedge;
  const mats = {};
  function material(c, m, t) {
    const key = c.join(",") + m + Math.round(t * 20);
    if (mats[key]) return mats[key];
    const color = new THREE.Color(c[0] / 255, c[1] / 255, c[2] / 255);
    if ("convertSRGBToLinear" in color) color.convertSRGBToLinear();
    let mat;
    if (m === "Neon") mat = new THREE.MeshBasicMaterial({ color });
    else if (m === "Glass" || m === "ForceField" || m === "Ice")
      mat = new THREE.MeshStandardMaterial({ color, roughness: 0.1, metalness: 0.3, transparent: true, opacity: Math.min(1 - t, 0.6) });
    else if (/Metal|DiamondPlate|Foil/.test(m)) mat = new THREE.MeshStandardMaterial({ color, roughness: 0.35, metalness: 0.65 });
    else if (m === "SmoothPlastic" || m === "Plastic") mat = new THREE.MeshStandardMaterial({ color, roughness: 0.55, metalness: 0.05 });
    else mat = new THREE.MeshStandardMaterial({ color, roughness: 0.85, metalness: 0.0 });
    if (t > 0.01 && !mat.transparent) {
      mat.transparent = true;
      mat.opacity = 1 - t;
      mat.depthWrite = t < 0.5;
    }
    mats[key] = mat;
    return mat;
  }
  function geoOf(geo, g) {
    if (geoCache[g]) return geoCache[g];
    const d = geo[String(g)];
    if (!d) return null;
    const b = new THREE.BufferGeometry();
    b.setAttribute("position", new THREE.Float32BufferAttribute(d.v, 3));
    if (d.n && d.n.length === d.v.length) b.setAttribute("normal", new THREE.Float32BufferAttribute(d.n, 3));
    b.setIndex(d.t);
    if (!(d.n && d.n.length === d.v.length)) b.computeVertexNormals();
    geoCache[g] = b;
    return b;
  }
  const mat4 = (cf) => new THREE.Matrix4().set(cf[3], cf[4], cf[5], cf[0], cf[6], cf[7], cf[8], cf[1], cf[9], cf[10], cf[11], cf[2], 0, 0, 0, 1);
  window.drawScene = function (scene, geo, w, h) {
    renderer.setSize(w, h, false);
    const s = new THREE.Scene();
    const clock = scene.clock ?? 14;
    const night = scene.inside || clock < 6 || clock > 18.5;
    s.background = new THREE.Color(scene.inside ? 0x0d0b12 : night ? 0x101628 : scene.viewport ? 0x1a1d2a : 0x9fc4e8);
    s.add(new THREE.HemisphereLight(night ? 0x9aa8d8 : 0xe8f0ff, night ? 0x2a2630 : 0x6a6458, night ? 1.05 : 0.85));
    const sun = new THREE.DirectionalLight(night ? 0xb8c4ff : 0xfff2e0, night ? 0.75 : 1.1);
    const camCf = scene.camera.cf;
    // (the key light over the camera's shoulder, so what it looks at is lit)
    sun.position.set(camCf[0] - 30, camCf[1] + 80, camCf[2] + 40);
    s.add(sun);
    s.add(sun.target);
    sun.target.position.set(camCf[0] - camCf[5] * 50, camCf[1] - camCf[8] * 50, camCf[2] - camCf[11] * 50);
    let meshes = 0;
    for (const p of scene.parts) {
      let g;
      const scale = new THREE.Vector3(p.s[0], p.s[1], p.s[2]);
      if (p.g !== undefined) {
        g = geoOf(geo, p.g);
        meshes++;
      } else if (p.sh === "Ball") {
        g = unit.Ball;
        const d = Math.min(p.s[0], p.s[1], p.s[2]);
        scale.set(d, d, d);
      } else if (p.sh === "Head") {
        g = unit.Head;
        const d = Math.min(p.s[0], p.s[2]) * 1.2;
        scale.set(d, p.s[1] * 1.2, d);
      } else if (p.sh === "Cylinder") {
        g = unit.Cylinder;
        const d = Math.min(p.s[1], p.s[2]);
        scale.set(p.s[0], d, d);
      } else g = unit[p.sh] || unit.Block;
      if (!g) continue;
      const m = new THREE.Mesh(g, material(p.c, p.m, p.t || 0));
      m.matrixAutoUpdate = false;
      m.matrix.copy(mat4(p.cf)).multiply(new THREE.Matrix4().makeScale(scale.x, scale.y, scale.z));
      s.add(m);
    }
    const cam = new THREE.PerspectiveCamera(scene.camera.fov || 70, w / h, 0.1, 6000);
    mat4(camCf).decompose(cam.position, cam.quaternion, cam.scale);
    cam.updateMatrixWorld();
    renderer.render(s, cam);
    const url = renderer.domElement.toDataURL("image/png");
    renderer.renderLists.dispose();
    return { url, meshes, parts: scene.parts.length - meshes };
  };
  window.pair = async function (a, b, labelA, labelB, w, h) {
    const load = (u) => new Promise((res) => {
      const im = new Image();
      im.onload = () => res(im);
      im.src = u;
    });
    const [ia, ib] = await Promise.all([load(a), load(b)]);
    const c = document.createElement("canvas");
    const bar = 34;
    c.width = w * 2 + 8;
    c.height = h + bar;
    const g = c.getContext("2d");
    g.fillStyle = "#0b0c10";
    g.fillRect(0, 0, c.width, c.height);
    g.drawImage(ia, 0, bar);
    g.drawImage(ib, w + 8, bar);
    g.fillStyle = "#e8e8ee";
    g.font = "16px sans-serif";
    g.fillText(labelA, 10, 23);
    g.fillText(labelB, w + 18, 23);
    return c.toDataURL("image/png");
  };
}

(async () => {
  const { chromium } = require("playwright");
  const three = fs.readFileSync(path.join(__dirname, "vendor", "three.min.js"), "utf8");
  const geo = JSON.parse(fs.readFileSync(path.join(dir, "geo.json"), "utf8"));
  const names = [...new Set(fs.readdirSync(dir).filter((f) => /_(before|after)\.json$/.test(f)).map((f) => f.replace(/_(before|after)\.json$/, "")))]
    .filter((n) => !ONLY.length || ONLY.some((o) => n.startsWith(o)))
    .sort();
  const browser = await chromium.launch({ args: ["--use-gl=swiftshader", "--enable-webgl", "--ignore-gpu-blocklist"] });
  const pg = await browser.newPage({ viewport: { width: WIDTH * 2 + 8, height: HEIGHT + 40 } });
  const errors = [];
  pg.on("pageerror", (e) => errors.push(e.message));
  await pg.setContent("<html><body style='margin:0;background:#000'></body></html>");
  await pg.addScriptTag({ content: three });
  await pg.evaluate(`(${page.toString()})()`);
  await pg.evaluate((g) => { window.GEO = g; }, geo);
  const save = (file, url) => fs.writeFileSync(file, Buffer.from(url.split(",")[1], "base64"));
  for (const name of names) {
    const shots = {};
    for (const tag of ["before", "after"]) {
      const file = path.join(dir, `${name}_${tag}.json`);
      if (!fs.existsSync(file)) continue;
      const scene = JSON.parse(fs.readFileSync(file, "utf8"));
      const t0 = Date.now();
      const r = await pg.evaluate(([sc, w, h]) => window.drawScene(sc, window.GEO, w, h), [scene, WIDTH, HEIGHT]);
      save(path.join(dir, `${name}_${tag}.png`), r.url);
      shots[tag] = r.url;
      console.log(`${name}_${tag}.png  ${r.meshes} meshes, ${r.parts} parts  (${Date.now() - t0} ms)`);
    }
    if (shots.before && shots.after) {
      const url = await pg.evaluate(([a, b, la, lb, w, h]) => window.pair(a, b, la, lb, w, h), [shots.before, shots.after, LABELS.before, LABELS.after, WIDTH, HEIGHT]);
      save(path.join(dir, `${name}_pair.png`), url);
    }
  }
  await browser.close();
  if (errors.length) {
    console.error("page errors:\n  " + errors.join("\n  "));
    process.exit(1);
  }
})();
