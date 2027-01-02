// Pictures of an island tools/isle/dump wrote down: node tools/isle/shots.js IN.json FOLDER "name:x,y,z>x,y,z[:lens]" ...
// (THREE_DIR: node_modules/three. A close reading of the game's daylight, not Roblox's renderer: for shapes, seams and gaps.)
const http = require('http'), fs = require('fs'), path = require('path');
const { chromium } = require('playwright');
const [file, out, ...shots] = process.argv.slice(2), three = process.env.THREE_DIR, w = +(process.env.W || 900), h = +(process.env.H || 540);
const page = `<body style="margin:0"><script src="/tiles.js"></script><script type="importmap">{"imports":{"three":"/three/build/three.module.js"}}</script><script type="module">
import * as THREE from 'three';
const D = await (await fetch('/in.json')).json(), R = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true }); R.setSize(${w}, ${h}); document.body.append(R.domElement);
const S = new THREE.Scene(); S.background = new THREE.Color(0x8fb4cc); S.fog = new THREE.Fog(0x8fb4cc, 500, 3200);
S.add(new THREE.HemisphereLight(0xdfe8ff, 0x6a6470, 1.9)); const sun = new THREE.DirectionalLight(0xffe4c4, 2.6); sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -.002; sun.shadow.normalBias = .5; Object.assign(sun.shadow.camera, { left: -170, right: 170, top: 170, bottom: -170, near: 1, far: 900 }); S.add(sun, sun.target);
const B = {}, T = Tiles.make([...new Set([...D.parts.map(p => p[2]), ...D.shapes.map(s => s.mat)])]);
const tex = m => { const q = T.of[m], n = T.size * T.size * 4, d = new Uint8Array(n); for (let i = 0; i < n; i += 4) { const v = q.tone ? T.data[q.layer * n + i + 2] : 127; d[i] = d[i + 1] = d[i + 2] = v; d[i + 3] = 255; } const t = new THREE.DataTexture(d, T.size, T.size); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.magFilter = THREE.LinearFilter; t.minFilter = THREE.LinearMipmapLinearFilter; t.generateMipmaps = true; t.needsUpdate = true; return [t, q.tile]; };
const bag = (m, a) => B[m + a] || (B[m + a] = { m, a, pos: [], col: [], uv: [] });
const C = {}; const lin = v => C[v] ?? (C[v] = Math.pow(v / 255, 2.2));
function tri(b, p, c, tile) { const [x1, y1, z1, x2, y2, z2, x3, y3, z3] = p, ux = x2 - x1, uy = y2 - y1, uz = z2 - z1, vx = x3 - x1, vy = y3 - y1, vz = z3 - z1, nx = Math.abs(uy * vz - uz * vy), ny = Math.abs(uz * vx - ux * vz), nz = Math.abs(ux * vy - uy * vx);
  for (let i = 0; i < 9; i += 3) { b.pos.push(p[i], p[i + 1], p[i + 2]); b.uv.push((ny >= nx && ny >= nz ? p[i] : nx >= nz ? p[i + 2] : p[i]) / tile, (ny >= nx && ny >= nz ? p[i + 2] : p[i + 1]) / tile); } for (const v of c) b.col.push(lin(v)); }
const box = [[-1,-1,-1],[1,-1,-1],[1,1,-1],[-1,1,-1],[-1,-1,1],[1,-1,1],[1,1,1],[-1,1,1]], quad = [[0,3,2,1],[4,5,6,7],[0,4,7,3],[1,2,6,5],[3,7,6,2],[0,1,5,4]];
for (const p of D.parts) { const s = [p[7] / 2, p[8] / 2, p[9] / 2], at = v => [0, 1, 2].map(k => p[4 + k] + p[10 + k] * v[0] * s[0] + p[13 + k] * v[1] * s[1] + p[16 + k] * v[2] * s[2]), c = [p[19], p[20], p[21]], b = bag(p[2], p[3]), tl = T.of[p[2]].tile, f = (x, y, z) => tri(b, [...at(x), ...at(y), ...at(z)], [...c, ...c, ...c], tl);
  if (p[1] === 'Cylinder' || p[1] === 'Ball') { const n = 20, ring = (x, r) => [...Array(n)].map((_, i) => [x, Math.cos(i / n * 6.2832) * r, Math.sin(i / n * 6.2832) * r]), rows = p[1] === 'Cylinder' ? [[-1, 0], [-1, 1], [1, 1], [1, 0]] : [...Array(9)].map((_, i) => [-Math.cos(i / 8 * Math.PI), Math.sin(i / 8 * Math.PI)]); for (let k = 0; k + 1 < rows.length; k++) { const a = ring(...rows[k]), e = ring(...rows[k + 1]); for (let i = 0; i < n; i++) { const j = (i + 1) % n; f(a[i], a[j], e[j]); f(a[i], e[j], e[i]); } } }
  else if (p[1] === 'Wedge') { const [a, b2, , , e, g, i, j] = box; f(a, b2, g); f(a, g, e); f(e, g, i); f(e, i, j); f(a, j, i); f(a, i, b2); f(a, e, j); f(b2, i, g); }
  else if (p[1] === 'CornerWedge') { const v = [[-1,-1,-1],[1,-1,-1],[-1,-1,1],[1,-1,1],[1,1,-1]]; for (const t of [[0,1,3],[0,3,2],[0,2,4],[2,3,4],[3,1,4],[1,0,4]]) f(v[t[0]], v[t[1]], v[t[2]]); }
  else for (const q of quad) { f(box[q[0]], box[q[1]], box[q[2]]); f(box[q[0]], box[q[2]], box[q[3]]); } }
for (const s of D.shapes) { const b = bag(s.mat, s.mat === 'Glass' ? .18 : 0), tl = T.of[s.mat].tile, P = s.pos, K = s.col; for (let i = 0; i < s.tri.length; i += 3) { const p = [], c = []; for (let k = 0; k < 3; k++) { const v = s.tri[i + k] * 3; p.push(P[v - 3], P[v - 2], P[v - 1]); c.push(K[v - 3], K[v - 2], K[v - 1]); } tri(b, p, c, tl); } }
for (const b of Object.values(B)) { const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(b.pos, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(b.col, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(b.uv, 2)); g.computeVertexNormals(); const o = { vertexColors: true, transparent: b.a > 0, opacity: 1 - b.a, side: 2 }, t = tex(b.m)[0];
  const mat = b.m === 'Neon' ? new THREE.MeshBasicMaterial(o) : new THREE.MeshLambertMaterial({ ...o, map: t, color: new THREE.Color(1.9, 1.9, 1.9) }); if (b.m === 'CrackedLava') { mat.emissive = new THREE.Color(.5, .17, .04); mat.emissiveMap = t; } const m = new THREE.Mesh(g, mat); m.castShadow = m.receiveShadow = b.m !== 'Neon'; if (b.m === 'Neon') m.castShadow = false; S.add(m); b.pos = b.col = b.uv = 0; }
R.shadowMap.enabled = true; const cam = new THREE.PerspectiveCamera(70, ${w / h}, .5, 5000);
window.shot = (a, b, f) => { cam.fov = f; cam.updateProjectionMatrix(); cam.position.set(...a); cam.lookAt(...b); sun.target.position.set(a[0] * .5 + b[0] * .5, b[1], a[2] * .5 + b[2] * .5); sun.position.copy(sun.target.position).add(new THREE.Vector3(190, 330, 210)); sun.target.updateMatrixWorld(); R.render(S, cam); return R.domElement.toDataURL('image/jpeg', .86); };
window.ready = 1;</script>`;
(async () => {
  fs.mkdirSync(out, { recursive: true });
  const srv = http.createServer((q, r) => { const u = q.url.split('?')[0], f = u === '/in.json' ? file : u.startsWith('/three/') ? path.join(three, u.slice(7)) : u === '/tiles.js' ? path.join(__dirname, '../ingame/tiles.js') : null; if (!f) { r.writeHead(200, { 'content-type': 'text/html' }); return r.end(page); } fs.readFile(f, (e, b) => { r.writeHead(e ? 404 : 200, { 'content-type': f.endsWith('.json') ? 'application/json' : 'text/javascript' }); r.end(e ? '' : b); }); }).listen(0, '127.0.0.1');
  await new Promise(r => srv.on('listening', r));
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }), p = await b.newPage({ viewport: { width: w, height: h } });
  p.on('pageerror', e => console.log('ERR', e)); p.on('console', m => m.type() === 'error' && console.log(m.text().slice(0, 400)));
  await p.goto(`http://127.0.0.1:${srv.address().port}/`); await p.waitForFunction('window.ready', null, { timeout: 300000 });
  for (const s of shots) { const [name, way, lens] = s.split(':'), [a, c] = way.split('>').map(q => q.split(',').map(Number)); fs.writeFileSync(path.join(out, name + '.jpg'), Buffer.from((await p.evaluate(([a, c, f]) => window.shot(a, c, f), [a, c, +(lens || 70)])).split(',')[1], 'base64')); }
  await b.close(); srv.close(); console.log(shots.length + ' pictures in ' + out);
})().catch(e => { console.error(e); process.exit(1); });
