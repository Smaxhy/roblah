// Draws what tools/ingame/play wrote down with three.js in a headless browser: a stand-in for Roblox's
// own renderer.
//   node tools/ingame/draw.js DIR [--w 1280] [--h 720] [--from 0] [--to 99] [--only 12,40] [--step n] [--out DIR/pic]
//        [--cams cams.json]  other cameras than the one it was played with: { picture: [x, y, z, 9 of the turn, lens] }
//        [--blame 30,90 [--box 600,640,120,80]]  what covers most of those pictures, or of that part of them (--flat 1: only particles, beams and trails)
//        [--pick 46 --at 640,360;700,380]  what stands at those points of the picture
//        [--who 46 --box 600,640,120,80]  which parts stand in that piece of the picture
// (THREE_DIR: where three is, its node_modules/three)
const http = require('http'), fs = require('fs'), path = require('path');
const { chromium } = require('playwright');
const A = process.argv.slice(2), dir = path.resolve(A[0]), o = (k, d) => { const i = A.indexOf('--' + k); return i < 0 ? d : A[i + 1]; };
const three = o('three', process.env.THREE_DIR), out = path.resolve(o('out', path.join(dir, 'pic')));
// (as big as the screen it was played on: a phone's pictures are drawn twice as fine)
const scr = JSON.parse(fs.readFileSync(path.join(dir, 'head.json'), 'utf8')).screen || [1280, 720], w = +o('w', scr[0]), h = +o('h', scr[1]), dpr = +o('dpr', w < 900 && scr[0] < 900 ? 2 : 1);
const vfx = path.join(__dirname, '..', 'vfx', 'out');
const type = { '.js': 'text/javascript', '.html': 'text/html', '.json': 'application/json', '.png': 'image/png' };
(async () => {
  fs.mkdirSync(out, { recursive: true });
  const srv = http.createServer((q, r) => {
    const u = decodeURIComponent(q.url.split('?')[0]);
    const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : u.startsWith('/d/') ? path.join(dir, u.slice(3)) : u.startsWith('/vfx/') ? path.join(vfx, u.slice(5)) : path.join(__dirname, u);
    fs.readFile(f, (e, b) => { r.writeHead(e ? 404 : 200, { 'content-type': type[path.extname(f)] || 'application/octet-stream' }); r.end(e ? '' : b); });
  }).listen(0, '127.0.0.1');
  await new Promise(r => srv.on('listening', r));
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const p = await b.newPage({ viewport: { width: w * dpr, height: h * dpr } });
  let bad = 0;
  p.on('console', m => { if (m.type() === 'error' || m.text().includes('THREE')) { if (bad++ < 6) console.log(m.text().slice(0, 1500)); } });
  p.on('pageerror', e => { if (bad++ < 6) console.log('ERR', String(e && e.stack || e).slice(0, 900)); });
  await p.goto(`http://127.0.0.1:${srv.address().port}/view.html?w=${w * dpr}&h=${h * dpr}&aa=${o('aa', 4)}&shadow=${o('shadow', 2048)}`);
  await p.waitForFunction('window.ready');
  const n = await p.evaluate(() => window.setup());
  if (o('cams')) await p.evaluate(c => { window.CAMS = c; }, JSON.parse(fs.readFileSync(o('cams'), 'utf8')));
  let list = []; for (let i = +o('from', 0); i < Math.min(n, +o('to', n)); i += +o('step', 1)) list.push(i);
  if (o('only')) list = o('only').split(',').map(Number);
  if (o('keep')) list = list.filter(i => !fs.existsSync(path.join(out, String(i).padStart(4, '0') + '.jpg')));
  const t0 = Date.now(); let k = 0;
  if (o('pick')) { for (const q of o('at').split(';')) console.log(q + '\n  ' + (await p.evaluate(({ i, at }) => window.pick(i, at), { i: +o('pick'), at: q.split(',').map(Number) })).join('\n  ')); list = []; } // (what stands at --at)
  if (o('who')) { console.log((await p.evaluate(({ i, box }) => window.who(i, box), { i: +o('who'), box: o('box').split(',').map(Number) })).join('\n')); list = []; } // (which parts stand in --box)
  if (o('blame')) { for (const i of o('blame').split(',').map(Number)) console.log(i + '\n  ' + (await p.evaluate(({ i, box, flat }) => window.blame(i, box, flat), { i, flat: !!o('flat'), box: o('box') && o('box').split(',').map(Number) })).join('\n  ')); list = []; } // (what covers the picture)
  for (const i of list) {
    const r = await p.evaluate(i => { const r = window.draw(i); r.jpg = window.shot(.95); return r; }, i);
    fs.writeFileSync(path.join(out, String(i).padStart(4, '0') + '.jpg'), Buffer.from(r.jpg, 'base64'));
    if (++k % 24 === 0 || o('talk')) console.log(`${i}: ${r.tris} triangles, ${r.calls} calls, ${r.parts} parts, ${r.quads} particles, ${((Date.now() - t0) / 1000).toFixed(1)} s`);
  }
  console.log(`${list.length} pictures in ${((Date.now() - t0) / 1000).toFixed(1)} s`);
  await b.close(); srv.close();
})().catch(e => { console.error(e); process.exit(1); });
