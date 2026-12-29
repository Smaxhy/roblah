#!/usr/bin/env node
/*
  LOOK GRID: draws a sheet of R6 characters from tools/avatar/look_scenes.luau's JSON (every
  part and mesh of each cell, and its views' cameras) through three.js, one tile per view, the
  cells in a grid with their labels.

    lune run tools/avatar/look_scenes.luau -- hair:beret out.json
    node tools/gui_render/look_grid.js out.json out.png [--tile 200] [--cols 4]

  A plain renderer (a sky light, a key light, no shadows): enough to see what clips, floats or
  goes missing, and how an outfit reads. Not Roblox's lighting.
*/
const fs = require("fs");
const path = require("path");

const args = process.argv.slice(2);
const inFile = args[0];
const outFile = args[1] || inFile.replace(/\.json$/, ".png");
const opt = (name, dflt) => {
  const i = args.indexOf("--" + name);
  return i >= 0 ? args[i + 1] : dflt;
};
const TILE = Number(opt("tile", 200));

function page() {
  const THREE = window.THREE;
  const renderer = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  renderer.setPixelRatio(1);
  if ("outputEncoding" in renderer) renderer.outputEncoding = THREE.sRGBEncoding;
  const geoCache = {};
  const unit = {
    Block: new THREE.BoxGeometry(1, 1, 1),
    Ball: new THREE.SphereGeometry(0.5, 24, 16),
    Sphere: new THREE.SphereGeometry(0.5, 24, 16),
    Head: (() => {
      // the classic head: a rounded cylinder
      const pts = [];
      const r = 0.5, cap = 0.22;
      for (let i = 0; i <= 12; i++) {
        const a = (i / 12) * Math.PI;
        const y = Math.cos(a);
        const x = Math.sin(a);
        pts.push(new THREE.Vector2(x * r * (1 - 0.0) , y * (0.5 - cap) + Math.sign(y) * cap * Math.abs(y)));
      }
      const g = new THREE.LatheGeometry(pts.map((p) => new THREE.Vector2(Math.max(0.001, p.x), p.y)), 28);
      return g;
    })(),
    Cylinder: (() => {
      const g = new THREE.CylinderGeometry(0.5, 0.5, 1, 24);
      g.rotateZ(Math.PI / 2);
      return g;
    })(),
    Wedge: (() => {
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
    const side = THREE.DoubleSide;
    if (m === "Neon") mat = new THREE.MeshBasicMaterial({ color, side });
    else if (m === "Glass" || m === "ForceField" || m === "Ice")
      mat = new THREE.MeshStandardMaterial({ color, roughness: 0.1, metalness: 0.3, transparent: true, opacity: Math.min(1 - t, 0.6), side });
    else if (/Metal|DiamondPlate|Foil/.test(m)) mat = new THREE.MeshStandardMaterial({ color, roughness: 0.38, metalness: 0.55, side });
    else if (m === "SmoothPlastic" || m === "Plastic") mat = new THREE.MeshStandardMaterial({ color, roughness: 0.55, metalness: 0.05, side });
    else mat = new THREE.MeshStandardMaterial({ color, roughness: 0.85, metalness: 0.0, side });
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
    const d = geo[g];
    if (!d) return null;
    const b = new THREE.BufferGeometry();
    b.setAttribute("position", new THREE.Float32BufferAttribute(d.v, 3));
    b.setIndex(d.t);
    b.computeVertexNormals();
    geoCache[g] = b;
    return b;
  }
  const mat4 = (cf) => new THREE.Matrix4().set(cf[3], cf[4], cf[5], cf[0], cf[6], cf[7], cf[8], cf[1], cf[9], cf[10], cf[11], cf[2], 0, 0, 0, 1);
  window.drawCell = function (cell, geo, w, h) {
    renderer.setSize(w, h, false);
    const s = new THREE.Scene();
    s.background = new THREE.Color(0x1c2030);
    s.add(new THREE.HemisphereLight(0xe8f0ff, 0x4a4650, 0.95));
    const sun = new THREE.DirectionalLight(0xfff2e0, 1.05);
    s.add(sun);
    s.add(sun.target);
    for (const p of cell.parts) {
      let g;
      const scale = new THREE.Vector3(p.s[0], p.s[1], p.s[2]);
      if (p.g !== undefined) {
        g = geoOf(geo, p.g);
      } else if (p.sh === "Ball") {
        g = unit.Ball;
        const d = Math.min(p.s[0], p.s[1], p.s[2]);
        scale.set(d, d, d);
      } else if (p.sh === "Head") {
        g = unit.Head;
        const d = Math.min(p.s[0], p.s[2]);
        scale.set(d, p.s[1], d);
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
    const urls = [];
    for (const v of cell.views) {
      const cam = new THREE.PerspectiveCamera(v.fov || 40, w / h, 0.05, 500);
      mat4(v.cf).decompose(cam.position, cam.quaternion, cam.scale);
      cam.updateMatrixWorld();
      // (the key light over the camera's shoulder)
      const back = new THREE.Vector3(0, 0, 1).applyQuaternion(cam.quaternion);
      const right = new THREE.Vector3(1, 0, 0).applyQuaternion(cam.quaternion);
      sun.position.copy(cam.position).addScaledVector(right, -6).add(new THREE.Vector3(0, 8, 0)).addScaledVector(back, 2);
      sun.target.position.copy(cam.position).addScaledVector(back, -10);
      renderer.render(s, cam);
      urls.push(renderer.domElement.toDataURL("image/png"));
    }
    renderer.renderLists.dispose();
    return urls;
  };
  window.compose = async function (title, cells, cols, w, h) {
    const load = (u) => new Promise((res) => {
      const im = new Image();
      im.onload = () => res(im);
      im.src = u;
    });
    const per = cells[0] ? cells[0].urls.length : 1;
    const cellW = w * per + 4;
    const lab = 20;
    const rows = Math.ceil(cells.length / cols);
    const c = document.createElement("canvas");
    c.width = cols * cellW + 8;
    c.height = rows * (h + lab) + 40;
    const g = c.getContext("2d");
    g.fillStyle = "#0b0c10";
    g.fillRect(0, 0, c.width, c.height);
    g.fillStyle = "#f0f0f4";
    g.font = "bold 18px sans-serif";
    g.fillText(title, 8, 26);
    for (let i = 0; i < cells.length; i++) {
      const x = 4 + (i % cols) * cellW;
      const y = 36 + Math.floor(i / cols) * (h + lab);
      g.fillStyle = "#cfd2dc";
      g.font = "13px sans-serif";
      g.fillText(cells[i].label.slice(0, Math.floor(cellW / 7)), x + 2, y + 14);
      for (let k = 0; k < cells[i].urls.length; k++) {
        const im = await load(cells[i].urls[k]);
        g.drawImage(im, x + k * w, y + lab);
      }
    }
    return c.toDataURL("image/png");
  };
}

(async () => {
  const { chromium } = require("playwright");
  const three = fs.readFileSync(path.join(__dirname, "vendor", "three.min.js"), "utf8");
  const data = JSON.parse(fs.readFileSync(inFile, "utf8"));
  const cols = Number(opt("cols", data.cols || 4));
  const browser = await chromium.launch({ args: ["--use-gl=swiftshader", "--enable-webgl", "--ignore-gpu-blocklist"] });
  const pg = await browser.newPage({ viewport: { width: 1200, height: 800 } });
  const errors = [];
  pg.on("pageerror", (e) => errors.push(e.message));
  await pg.setContent("<html><body style='margin:0;background:#000'></body></html>");
  await pg.addScriptTag({ content: three });
  await pg.evaluate(`(${page.toString()})()`);
  await pg.evaluate((g) => { window.GEO = g; }, data.geo);
  const h = Math.round(TILE * 1.1);
  const shots = [];
  for (const cell of data.cells) {
    const urls = await pg.evaluate(([c, w, hh]) => window.drawCell(c, window.GEO, w, hh), [cell, TILE, h]);
    shots.push({ label: cell.label, urls });
  }
  const url = await pg.evaluate(([t, s, c, w, hh]) => window.compose(t, s, c, w, hh), [data.title, shots, cols, TILE, h]);
  fs.writeFileSync(outFile, Buffer.from(url.split(",")[1], "base64"));
  await browser.close();
  console.log(`wrote ${outFile} (${shots.length} cells)`);
  if (errors.length) {
    console.error("page errors:\n  " + errors.join("\n  "));
    process.exit(1);
  }
})();
