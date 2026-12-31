// The screen's own pictures: the game's GUI of every moment (hud.jsonl, from tools/ingame/play) drawn by
// tools/gui_render on nothing, to be laid over the 3D picture.
//   node tools/ingame/hud.js DIR [--from 0] [--to 99] [--only 3,9]   (pictures of the film) -> DIR/hud/0001.png ...
const fs = require('fs'), path = require('path');
const { pathToFileURL } = require('url');
const { chromium } = require('playwright');
const A = process.argv.slice(2), dir = path.resolve(A[0]), o = (k, d) => { const i = A.indexOf('--' + k); return i < 0 ? d : A[i + 1]; };
const GUI = path.join(__dirname, '..', 'gui_render');
// (the testers' own button isn't on a player's screen)
const bare = g => { if (Array.isArray(g.children)) { g.children = g.children.filter(c => c.name !== 'QuickMod'); g.children.forEach(bare); } };
// (--core 1: Roblox's own menu button, and on a touch screen its jump button and where a thumb walks from: nothing of ours may be under them)
const jump = () => {
  const s = document.querySelector('.gr-screen'), W = innerWidth, H = innerHeight, small = Math.min(W, H) <= 500, z = small ? 70 : 120, old = document.querySelector('.core-touch'); if (old) old.remove();
  const d = document.createElement('div'); d.className = 'core-touch'; d.style.cssText = 'position:absolute;inset:0;pointer-events:none';
  const ring = (x, y, r, t) => `<div style="position:absolute;left:${x - r}px;top:${y - r}px;width:${2 * r}px;height:${2 * r}px;border-radius:50%;border:2px solid rgba(255,255,255,.55);background:rgba(0,0,0,.25);box-sizing:border-box;color:#fff;font:600 11px sans-serif;display:flex;align-items:center;justify-content:center">${t}</div>`;
  d.innerHTML = ring(W - (z * 1.5 - 10) + z / 2, small ? H - z - 20 + z / 2 : H - z * 1.75 + z / 2, z / 2, 'JUMP') + ring(small ? 75 : 110, H - (small ? 75 : 130), small ? 32 : 50, '');
  s.appendChild(d);
};
(async () => {
  const head = JSON.parse(fs.readFileSync(path.join(dir, 'head.json'), 'utf8')), lines = fs.readFileSync(path.join(dir, 'hud.jsonl'), 'utf8').split('\n');
  const [w, h] = head.screen, dpr = +o('dpr', w < 900 ? 2 : 1), core = o('core', '0') !== '0', out = path.join(dir, 'hud'); fs.mkdirSync(out, { recursive: true });
  let want = head.hud.map((n, i) => [n, i]); if (o('only')) { const s = o('only').split(',').map(Number); want = want.filter(x => s.includes(x[1])); } want = want.filter(x => x[1] >= +o('from', 0) && x[1] < +o('to', 1e9));
  let ids = [...new Set(want.map(x => x[0]))]; if (o('keep')) ids = ids.filter(i => !fs.existsSync(path.join(out, String(i).padStart(4, '0') + '.png')));
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: dpr }); let bad = 0;
  p.on('pageerror', e => { if (bad++ < 5) console.log('ERR', String(e).slice(0, 400)); });
  await p.goto(pathToFileURL(path.join(GUI, 'render.html')).href + '?shot=1');
  await p.addStyleTag({ content: 'html, body, .gr-screen { background: transparent !important } .gr-backdrop { display: none !important }' });
  const lint = o('lint') ? new Map() : null; if (lint) ids = ids.filter((x, i) => i % +o('lint') === 0); // (--lint 3: no pictures, the text lint over every third screen of the film: words on words, words cut)
  const at = id => (head.hud.indexOf(id) / head.fps).toFixed(1);
  const t0 = Date.now(); let k = 0;
  for (const id of ids) {
    const d = JSON.parse(lines[id - 1]);
    // (the boards in the world go under the screens)
    const kids = (Array.isArray(d.boards) ? d.boards : []).map((q, i) => ({ class: 'Frame', name: 'Board' + i, props: { Position: [0, q.x, 0, q.y], AnchorPoint: [.5, .5], Size: [0, q.w, 0, q.h], BackgroundTransparency: 1, ZIndex: i + 1 }, children: q.kids }));
    const guis = (Array.isArray(d.guis) ? d.guis : []); guis.forEach(bare); if (kids.length) guis.unshift({ class: 'ScreenGui', name: 'Boards', props: { IgnoreGuiInset: true, DisplayOrder: -1000 }, children: kids });
    await p.evaluate(([dump, x]) => window.renderDump(dump, x), [{ format: 'gui-snapshot/1', screen: head.screen, inset: head.inset, defaults: head.hudDefaults, guis }, { backdrop: 'none', topbar: core, dpr, art: {} }]);
    if (lint) {
      const got = await p.evaluate(d => { const r = window.GuiRender.textlint({ device: d, tolerance: 2 }); return r.issues; }, w < 500 ? 'phone' : 'pc');
      for (const i of got) { if (i.kind === 'hygiene') continue; const key = [i.kind, i.path, i.other ? i.other.path : ''].join('|').replace(/#?\d+/g, 'n'), had = lint.get(key); if (had) { had.n++; had.last = at(id); } else lint.set(key, { n: 1, first: at(id), last: at(id), i }); }
      k++; continue;
    }
    if (core && head.touch) await (d.bodiless ? p.evaluate(() => { const t = document.querySelector('.core-touch'); if (t) t.remove(); }) : p.evaluate(jump));
    await p.screenshot({ path: path.join(out, String(id).padStart(4, '0') + '.png'), omitBackground: true, clip: { x: 0, y: 0, width: w, height: h } });
    if (++k % 48 === 0) console.log(`${k} of ${ids.length} screens, ${((Date.now() - t0) / 1000).toFixed(1)} s`);
  }
  for (const [, x] of [...(lint || [])].sort((a, b) => b[1].n - a[1].n)) console.log(`${x.i.kind.padEnd(9)} ${String(x.n).padStart(3)}x  ${x.first} to ${x.last} s  "${x.i.text.slice(0, 60)}" ${x.i.path} [${x.i.box}] ${x.i.sub}${x.i.other ? `  <>  "${x.i.other.text.slice(0, 60)}" ${x.i.other.path} [${x.i.other.box}]` : ''}`);
  console.log(`${ids.length} screens in ${((Date.now() - t0) / 1000).toFixed(1)} s`); await b.close();
})().catch(e => { console.error(e); process.exit(1); });
