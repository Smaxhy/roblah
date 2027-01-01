// Draws a film's frames (tools/films/shoot.luau) with three.js in a headless browser: a stand-in for
// Roblox's own renderer, good for judging shape, place, timing, color and what covers what.
//   node tools/films/draw.js DIR [--three PATH/node_modules/three] [--w 960] [--h 540] [--only a,b] [--shadow 0] [--bloom 1] [--part 0/2]
const http = require('http'), fs = require('fs'), path = require('path');
const { chromium } = require('playwright');
const A = process.argv.slice(2), dir = path.resolve(A[0]), o = (k, d) => { const i = A.indexOf('--' + k); return i < 0 ? d : A[i + 1]; };
const three = o('three', process.env.THREE_DIR), w = +o('w', 960), h = +o('h', 540);
const type = { '.js': 'text/javascript', '.html': 'text/html', '.json': 'application/json' };
(async () => {
  const srv = http.createServer((q, r) => {
    const u = decodeURIComponent(q.url.split('?')[0]);
    const f = u === '/font' ? process.env.FILM_FONT || '' : u.startsWith('/three/') ? path.join(three, u.slice(7)) : u.startsWith('/d/') ? path.join(dir, u.slice(3)) : path.join(__dirname, u);
    fs.readFile(f, (e, b) => { r.writeHead(e ? 404 : 200, { 'content-type': type[path.extname(f)] || 'application/octet-stream' }); r.end(e ? '' : b); });
  }).listen(0, '127.0.0.1');
  await new Promise(r => srv.on('listening', r));
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const p = await b.newPage({ viewport: { width: w, height: h } });
  p.on('console', m => { if (m.type() === 'error' || m.text().includes('THREE')) console.log(m.text().slice(0, 700)); });
  p.on('pageerror', e => console.log('ERR', String(e).slice(0, 500)));
  await p.goto(`http://127.0.0.1:${srv.address().port}/view.html?w=${w}&h=${h}&shadow=${o('shadow', '1')}&bloom=${o('bloom', '')}`);
  await p.waitForFunction('window.ready');
  // (the letters of the game's interface, if they are here: FILM_FONT = a .woff2 of Jura Bold; else the browser's own)
  if (process.env.FILM_FONT) await p.evaluate(() => window.font('/font')).catch(e => console.log('no font', String(e).slice(0, 200)));
  await p.evaluate(() => window.setup('/d'));
  let list = fs.readdirSync(dir).filter(f => f.endsWith('.bin')).map(f => f.slice(0, -4)).sort();
  if (o('only')) list = list.filter(f => o('only').split(',').includes(f));
  const [k, n] = o('part', '0/1').split('/').map(Number);
  list = list.filter((_, i) => i % n === k);
  const t0 = Date.now();
  for (const f of list) {
    const tris = await p.evaluate(f => window.draw('/d', f), f);
    await p.screenshot({ path: path.join(dir, f + '.' + (o('jpg') ? 'jpg' : 'png')), ...(o('jpg') ? { type: 'jpeg', quality: 92 } : {}) });
    if (!o('quiet')) console.log(f, tris, 'triangles');
  }
  console.log(list.length + ' frames, ' + ((Date.now() - t0) / 1000).toFixed(1) + ' s');
  await b.close(); srv.close();
})();
