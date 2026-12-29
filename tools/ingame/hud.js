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
(async () => {
  const head = JSON.parse(fs.readFileSync(path.join(dir, 'head.json'), 'utf8')), lines = fs.readFileSync(path.join(dir, 'hud.jsonl'), 'utf8').split('\n');
  const [w, h] = head.screen, out = path.join(dir, 'hud'); fs.mkdirSync(out, { recursive: true });
  let want = head.hud.map((n, i) => [n, i]); if (o('only')) { const s = o('only').split(',').map(Number); want = want.filter(x => s.includes(x[1])); } want = want.filter(x => x[1] >= +o('from', 0) && x[1] < +o('to', 1e9));
  let ids = [...new Set(want.map(x => x[0]))]; if (o('keep')) ids = ids.filter(i => !fs.existsSync(path.join(out, String(i).padStart(4, '0') + '.png')));
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const p = await b.newPage({ viewport: { width: w, height: h } }); let bad = 0;
  p.on('pageerror', e => { if (bad++ < 5) console.log('ERR', String(e).slice(0, 400)); });
  await p.goto(pathToFileURL(path.join(GUI, 'render.html')).href + '?shot=1');
  await p.addStyleTag({ content: 'html, body, .gr-screen { background: transparent !important } .gr-backdrop { display: none !important }' });
  const t0 = Date.now(); let k = 0;
  for (const id of ids) {
    const d = JSON.parse(lines[id - 1]);
    // (the boards in the world go under the screens)
    const kids = (Array.isArray(d.boards) ? d.boards : []).map((q, i) => ({ class: 'Frame', name: 'Board' + i, props: { Position: [0, q.x, 0, q.y], AnchorPoint: [.5, .5], Size: [0, q.w, 0, q.h], BackgroundTransparency: 1, ZIndex: i + 1 }, children: q.kids }));
    const guis = (Array.isArray(d.guis) ? d.guis : []); guis.forEach(bare); if (kids.length) guis.unshift({ class: 'ScreenGui', name: 'Boards', props: { IgnoreGuiInset: true, DisplayOrder: -1000 }, children: kids });
    await p.evaluate(([dump, x]) => window.renderDump(dump, x), [{ format: 'gui-snapshot/1', screen: head.screen, inset: head.inset, defaults: head.hudDefaults, guis }, { backdrop: 'none', topbar: false, dpr: 1, art: {} }]);
    await p.screenshot({ path: path.join(out, String(id).padStart(4, '0') + '.png'), omitBackground: true, clip: { x: 0, y: 0, width: w, height: h } });
    if (++k % 48 === 0) console.log(`${k} of ${ids.length} screens, ${((Date.now() - t0) / 1000).toFixed(1)} s`);
  }
  console.log(`${ids.length} screens in ${((Date.now() - t0) / 1000).toFixed(1)} s`); await b.close();
})().catch(e => { console.error(e); process.exit(1); });
