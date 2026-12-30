#!/usr/bin/env node
/*
  Screenshots of the real Roblox GUI code, without Studio.
    node tools/gui_render/shoot.js                 snapshot (lune run tests/gui_snapshot) + render all
    node tools/gui_render/shoot.js --render-only   just re-render the dumps already in out/dumps
    node tools/gui_render/shoot.js --dump some.json [--png some.png]   draw one dump file
    node tools/gui_render/shoot.js --dump some/dir [--png some/dir]    draw every dump in a folder
                                                                       (one browser for all of them)
    node tools/gui_render/shoot.js --scene some.json|dir [--png out.png|dir]   a 3D backdrop on its own
    node tools/gui_render/shoot.js --dump gui.json --scene some.json --png out.png   the GUI over it
                          (a backdrop-scene/1 from tools/backdrop/scene.luau; drawn by backdrop3d.js)
    --textlint out.json   also lint the text of each picture (overflow, truncation, overlap,
                          crowding, tiny text, letter-by-letter wordmarks, spacing in the words);
                          see GuiRender.textlint in render.js. tools/ui/textlint.luau reads it.
    --no-png              with --textlint: lint only, no pictures
    options: --device pc|phone|tablet   --states menu,hud (prefixes work)   --scale 2 (hi-dpi PNGs)
             --bg plain|dark|none   --no-topbar   --folder-padding off   --outline
             --art some/manifest.json   the UI art list whose PNGs stand in for its pieces' images
                                        (default tools/ui/art/manifest.json; --art none: hatched)
  Writes tools/gui_render/out/<device>/<state>.png and tools/gui_render/out/index.html.
  Run from anywhere; the Lune step runs from the repo root.
*/
"use strict";
const fs = require("fs");
const path = require("path");
const { spawnSync } = require("child_process");
const { pathToFileURL } = require("url");

const HERE = __dirname;
const ROOT = path.resolve(HERE, "..", "..");
const OUT = path.join(HERE, "out");
const DUMPS = path.join(OUT, "dumps");

function parseArgs(argv) {
  const a = { scale: 1, bg: "plain", topbar: true, folderPadding: true, outline: false, renderOnly: false };
  for (let i = 0; i < argv.length; i++) {
    const k = argv[i];
    const next = () => argv[++i];
    if (k === "--render-only" || k === "--no-snapshot") a.renderOnly = true;
    else if (k === "--device") a.device = next();
    else if (k === "--states") a.states = next();
    else if (k === "--scale") a.scale = Number(next()) || 1;
    else if (k === "--hidpi" || k === "--2x") a.scale = 2;
    else if (k === "--bg") a.bg = next();
    else if (k === "--no-topbar") a.topbar = false;
    else if (k === "--alpha") a.alpha = true;
    else if (k === "--folder-padding") a.folderPadding = next() !== "off";
    else if (k === "--outline") a.outline = true;
    else if (k === "--dump") a.dump = next();
    else if (k === "--scene") a.scene = next();
    else if (k === "--png") a.png = next();
    else if (k === "--no-png") a.noPng = true;
    else if (k === "--textlint") a.textlint = next();
    else if (k === "--reach") a.reach = true; // (with --textlint: only the buttons something else lies on)
    else if (k === "--touch") a.touch = true; // (with --textlint: on a phone or a tablet, the buttons under 44 high or wide, too)
    else if (k === "--fill") a.fill = true; // (with --textlint: how full the window marked FillRoot is)
    else if (k === "--over") a.over = true; // (with --textlint: only where one screen lies over another)
    else if (k === "--tolerance") a.tolerance = Number(next());
    else if (k === "--art") a.art = next();
    else if (k === "--help" || k === "-h") a.help = true;
    else { console.error("unknown option " + k); process.exit(2); }
  }
  return a;
}

function wanted(states, name) {
  if (!states) return true;
  return states.split(",").map((s) => s.trim()).filter(Boolean).some((w) => name === w || name.startsWith(w));
}

function snapshot(args) {
  const luneArgs = ["run", "tests/gui_snapshot"];
  if (args.device) luneArgs.push("--device", args.device);
  if (args.states) luneArgs.push("--states", args.states);
  console.log(`$ lune ${luneArgs.join(" ")}`);
  const r = spawnSync("lune", luneArgs, { cwd: ROOT, stdio: "inherit" });
  if (r.error) {
    console.error("couldn't run lune (" + r.error.message + "); rendering whatever dumps are already there");
    return false;
  }
  if (r.status !== 0) console.error("the snapshot step reported failures (exit " + r.status + "); rendering what it saved");
  return r.status === 0;
}

function collect(args) {
  const out = [];
  if (!fs.existsSync(DUMPS)) return out;
  for (const device of fs.readdirSync(DUMPS).sort()) {
    const dir = path.join(DUMPS, device);
    if (!fs.statSync(dir).isDirectory()) continue;
    if (args.device && device !== args.device && !device.startsWith(args.device + "-")) continue;
    let manifest = null;
    try { manifest = JSON.parse(fs.readFileSync(path.join(dir, "manifest.json"), "utf8")); } catch (e) { manifest = null; }
    const order = new Map();
    const skipped = new Set();
    for (const s of (manifest && manifest.states) || []) {
      order.set(s.name, s.index);
      if (!s.ok) skipped.add(s.name);
    }
    // a state that was skipped last time has no picture: drop an old one so it can't mislead
    for (const name of skipped) {
      const old = path.join(OUT, device, name + ".png");
      if (fs.existsSync(old)) fs.unlinkSync(old);
    }
    const files = fs.readdirSync(dir).filter((f) => f.endsWith(".json") && f !== "manifest.json");
    for (const f of files) {
      const state = f.replace(/\.json$/, "");
      if (!wanted(args.states, state) || skipped.has(state)) continue;
      out.push({ device, state, file: path.join(dir, f), index: order.has(state) ? order.get(state) : 999, manifest });
    }
  }
  out.sort((a, b) => a.device.localeCompare(b.device) || a.index - b.index || a.state.localeCompare(b.state));
  return out;
}

// The UI art pieces we have on disk (tools/ui/art/manifest.json): an ImageLabel showing one is
// drawn with its PNG instead of the hatched placeholder. A published piece by its id
// ("rbxassetid://<id>"), any piece by "uiart://<name>" (client/UI/Art.luau's offline preview).
function artMap(file) {
  const map = {};
  if (file === "none") return map;
  const manifest = path.resolve(file || path.join(ROOT, "tools", "ui", "art", "manifest.json"));
  let doc;
  try { doc = JSON.parse(fs.readFileSync(manifest, "utf8")); } catch (e) { return map; }
  for (const [name, p] of Object.entries(doc.pieces || {})) {
    if (!p || !p.file) continue;
    const png = path.resolve(path.dirname(manifest), p.file);
    if (!fs.existsSync(png)) continue;
    const url = pathToFileURL(png).href;
    map["uiart://" + name] = url;
    if (Number(p.id) > 0) map["rbxassetid://" + Number(p.id)] = url;
  }
  return map;
}
// a dump's own art map may name files by path: the page needs URLs
function artUrls(map, base) {
  const out = {};
  for (const [k, v] of Object.entries(map || {})) out[k] = /^[a-z]+:\/\//.test(v) ? v : pathToFileURL(path.resolve(base, v)).href;
  return out;
}

function contactSheet(results) {
  const byDevice = new Map();
  for (const r of results) {
    if (!byDevice.has(r.device)) byDevice.set(r.device, []);
    byDevice.get(r.device).push(r);
  }
  const esc = (s) => String(s || "").replace(/&/g, "&amp;").replace(/</g, "&lt;");
  let html = `<!doctype html><meta charset="utf-8"><title>GUI Snapshots</title>
<style>body{margin:0;padding:20px 24px;background:#0b0c10;color:#ece8e1;font:14px/1.45 system-ui,sans-serif}
h1{font-size:20px;margin:0 0 4px}h2{font-size:16px;margin:28px 0 10px;color:#edc472;text-transform:uppercase;letter-spacing:.05em}
.grid{display:flex;flex-wrap:wrap;gap:18px}.card{background:#14161b;border:1px solid #2e323a;border-radius:3px;padding:10px;max-width:100%}
.card img{display:block;max-width:100%;height:auto;border:1px solid #2e323a}.card b{font-size:15px}.card p{margin:4px 0 8px;color:#a8aab0;max-width:720px}
.skip{color:#e2564c}</style><h1>GUI snapshots</h1><p>The real client UI (src/client) driven by tests/gui_snapshot.luau and drawn by tools/gui_render. Generated ${new Date().toISOString()}.</p>`;
  for (const [device, list] of byDevice) {
    html += `<h2>${esc(device)}</h2><div class="grid">`;
    for (const r of list) {
      const width = device.startsWith("phone") ? 390 : 720;
      html += `<div class="card"><b>${esc(r.state)}</b><p>${esc(r.note)}</p>` +
        (r.png ? `<a href="${esc(path.relative(OUT, r.png))}"><img src="${esc(path.relative(OUT, r.png))}" width="${width}"></a>` : `<p class="skip">not drawn: ${esc(r.error)}</p>`) + `</div>`;
    }
    const manifest = list[0] && list[0].manifest;
    for (const s of (manifest && manifest.states) || []) {
      if (!s.ok) html += `<div class="card"><b>${esc(s.name)}</b><p class="skip">skipped: ${esc(s.error)}</p></div>`;
    }
    html += `</div>`;
  }
  fs.writeFileSync(path.join(OUT, "index.html"), html);
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  if (args.help) {
    console.log(fs.readFileSync(__filename, "utf8").split("*/")[0].replace(/^[\s\S]*?\/\*/, ""));
    return;
  }
  if (args.scene && !args.dump) return shootScenes(args);
  const sceneDoc = args.scene ? JSON.parse(fs.readFileSync(path.resolve(args.scene), "utf8")) : null;
  let dumps;
  if (args.dump && fs.existsSync(args.dump) && fs.statSync(args.dump).isDirectory()) {
    // every dump in a folder (PNGs beside them, or in --png's folder)
    const dir = path.resolve(args.dump);
    const pngDir = args.png ? path.resolve(args.png) : dir;
    dumps = fs.readdirSync(dir).filter((f) => f.endsWith(".json") && f !== "manifest.json" && !f.startsWith("textlint") && wanted(args.states, f.replace(/\.json$/, ""))).sort().map((f, i) => {
      const file = path.join(dir, f);
      const head = JSON.parse(fs.readFileSync(file, "utf8"));
      if (head.format !== "gui-snapshot/1") return null;
      return { device: head.device || path.basename(dir), state: head.state || path.basename(f, ".json"), file, index: i, manifest: null, png: path.join(pngDir, path.basename(f, ".json") + ".png") };
    }).filter(Boolean);
  } else if (args.dump) {
    // one file, wherever it is
    const file = path.resolve(args.dump);
    const dump = JSON.parse(fs.readFileSync(file, "utf8"));
    dumps = [{ device: dump.device || "dump", state: dump.state || path.basename(file, ".json"), file, index: 0, manifest: null, png: args.png && path.resolve(args.png) }];
  } else {
    if (!args.renderOnly) snapshot(args);
    dumps = collect(args);
  }
  if (!dumps.length) {
    console.error("no dumps in " + DUMPS + " (run without --render-only, or lune run tests/gui_snapshot)");
    process.exit(1);
  }

  let chromium;
  try { ({ chromium } = require("playwright")); } catch (e) {
    console.error("playwright isn't installed (npm i -g playwright, then npx playwright install chromium)");
    process.exit(1);
  }
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1440, height: 900 }, deviceScaleFactor: args.scale });
  page.setDefaultTimeout(180000); // (a full machine draws slowly: that is no fault of the screen)
  const pageErrors = [];
  page.on("pageerror", (e) => pageErrors.push(e.message));
  page.on("console", (m) => { if (m.type() === "error" && !/fonts\.g/.test(m.text())) pageErrors.push(m.text()); });
  // three.js is vendored; if the page ever asks the CDN for it (blocked in headless runs), serve ours
  const three = fs.readFileSync(path.join(HERE, "vendor", "three.min.js"), "utf8");
  await page.route("**/three.min.js", (route) => route.fulfill({ status: 200, contentType: "application/javascript", body: three }));
  await page.goto(pathToFileURL(path.join(HERE, "render.html")).href + "?shot=1");

  // (how full a window is, without a picture: only the window itself is laid out, not the page
  // behind it. A dump with no window marked is left as it is)
  const onlyWindow = (dump) => {
    const has = (n) => !!((n.props && n.props.FillRoot) || (n.children || []).some(has));
    const cut = (n) => {
      if (n.props && n.props.FillRoot) return;
      n.children = (n.children || []).filter((c) => /^UI/.test(c.class) || has(c));
      n.children.forEach(cut);
    };
    if (!(dump.guis || []).some(has)) return;
    dump.guis = dump.guis.filter(has);
    dump.guis.forEach(cut);
    delete dump.meshes; // (a picture counts by its frame: its shapes aren't drawn)
    delete dump.backdropCalls;
  };
  const art = artMap(args.art);
  const results = [];
  const lintResults = [];
  for (const d of dumps) {
    const t0 = Date.now();
    const dump = JSON.parse(fs.readFileSync(d.file, "utf8"));
    if (args.fill && args.noPng) onlyWindow(dump);
    const [w, h] = dump.screen;
    await page.setViewportSize({ width: w, height: h });
    pageErrors.length = 0;
    const res = { device: d.device, state: d.state, note: dump.note, png: null, manifest: d.manifest };
    try {
      const pics = Object.assign({}, art, artUrls(dump.art, path.dirname(d.file)));
      const out = await page.evaluate(([dumpArg, o]) => window.renderDump(dumpArg, o), [dump, { flat: !!(args.fill && args.noPng), scene: sceneDoc, backdrop: args.bg, topbar: args.topbar, folderPadding: args.folderPadding, outline: args.outline, dpr: args.scale, art: pics }]);
      let lintNote = "";
      if (args.textlint) {
        const lint = await page.evaluate((o) => window.GuiRender.textlint(o), { device: dump.device || d.device, tolerance: Number.isFinite(args.tolerance) ? args.tolerance : 2 });
        if (args.over) lint.issues = await page.evaluate(() => window.GuiRender.screensOver());
        if (args.fill) { lint.issues = (lint.issues || []).filter((x) => x.kind === "truncated"); lint.fill = await page.evaluate(() => window.GuiRender.windowFill()); }
        if (args.reach) lint.issues = await page.evaluate(() => window.GuiRender.buttonsCovered());
        if (args.touch && /phone|tablet/.test(String(dump.device))) lint.issues = (lint.issues || []).concat(await page.evaluate(() => window.GuiRender.smallButtons(44)));
        lintResults.push({ device: dump.device || d.device, state: dump.state || d.state, file: d.file, screen: dump.screen, texts: lint.texts, issues: lint.issues, fill: lint.fill });
        lintNote = `  ${lint.issues.length} text issue${lint.issues.length === 1 ? "" : "s"} in ${lint.texts} texts`;
      }
      let png = null;
      if (!(args.noPng && args.textlint)) {
        png = d.png || path.join(OUT, d.device, d.state + ".png");
        fs.mkdirSync(path.dirname(png), { recursive: true });
        // --alpha: the words alone on nothing, to lay over a picture drawn elsewhere (tools/front)
        if (args.alpha) await page.addStyleTag({ content: "html, body, .gr-screen { background: transparent !important } .gr-backdrop { display: none !important }" });
        await page.screenshot({ path: png, omitBackground: !!args.alpha, clip: { x: 0, y: 0, width: w, height: h } });
        res.png = png;
      } else res.png = "(none)";
      const notes = (out && out.warnings || []).concat(pageErrors);
      console.log(`  ${png ? path.relative(process.cwd(), png) : d.device + "/" + d.state}  ${w}x${h}${args.scale !== 1 ? " @" + args.scale + "x" : ""}  ${Date.now() - t0} ms${lintNote}${notes.length ? "  (" + notes.slice(0, 3).join("; ") + ")" : ""}`);
    } catch (e) {
      res.error = e.message.split("\n")[0];
      console.log(`  ${d.device}/${d.state}: couldn't draw it: ${res.error}`);
    }
    results.push(res);
  }
  await browser.close();
  if (args.textlint) {
    const file = path.resolve(args.textlint);
    fs.mkdirSync(path.dirname(file), { recursive: true });
    fs.writeFileSync(file, JSON.stringify({ format: "gui-textlint/1", tolerance: Number.isFinite(args.tolerance) ? args.tolerance : 2, results: lintResults }, null, 1));
    const total = lintResults.reduce((s, r) => s + r.issues.length, 0);
    console.log(`text lint: ${total} issue${total === 1 ? "" : "s"} in ${lintResults.length} picture${lintResults.length === 1 ? "" : "s"} -> ${path.relative(process.cwd(), file)}`);
  }
  if (!args.dump) contactSheet(results);
  const drawn = results.filter((r) => r.png).length;
  if (!args.dump) console.log(`${drawn} of ${results.length} drawn -> ${path.relative(process.cwd(), OUT) || "."}/  (contact sheet: ${path.relative(process.cwd(), path.join(OUT, "index.html"))})`);
  if (drawn === 0) process.exit(1);
}

// the 3D backdrops on their own (backdrop-scene/1 files): one browser for all of them
async function shootScenes(args) {
  const src = path.resolve(args.scene);
  let files;
  if (fs.statSync(src).isDirectory()) files = fs.readdirSync(src).filter((f) => f.endsWith(".json")).sort().map((f) => path.join(src, f));
  else files = [src];
  files = files.filter((f) => wanted(args.states, path.basename(f, ".json")));
  const { chromium } = require("playwright");
  const browser = await chromium.launch({ args: ["--use-gl=angle", "--use-angle=swiftshader", "--ignore-gpu-blocklist"] });
  const page = await browser.newPage({ viewport: { width: 1440, height: 900 }, deviceScaleFactor: args.scale });
  const errors = [];
  page.on("pageerror", (e) => errors.push(e.message));
  page.on("console", (m) => { if (m.type() === "error" && !/fonts\.g/.test(m.text())) errors.push(m.text()); });
  const three = fs.readFileSync(path.join(HERE, "vendor", "three.min.js"), "utf8");
  await page.route("**/three.min.js", (route) => route.fulfill({ status: 200, contentType: "application/javascript", body: three }));
  await page.goto(pathToFileURL(path.join(HERE, "render.html")).href + "?shot=1");
  let drawn = 0;
  for (const file of files) {
    const scene = JSON.parse(fs.readFileSync(file, "utf8"));
    if (scene.format !== "backdrop-scene/1") continue;
    const [w, h] = scene.screen;
    await page.setViewportSize({ width: w, height: h });
    errors.length = 0;
    const t0 = Date.now();
    const out = await page.evaluate(([sc, o]) => window.renderScene(sc, o), [scene, { dpr: args.scale }]);
    let png = args.png ? path.resolve(args.png) : file.replace(/\.json$/, ".png");
    if (files.length > 1 && args.png) png = path.join(path.resolve(args.png), path.basename(file, ".json") + ".png");
    fs.mkdirSync(path.dirname(png), { recursive: true });
    await page.screenshot({ path: png, clip: { x: 0, y: 0, width: w, height: h } });
    drawn++;
    const notes = ((out && out.warnings) || []).concat(errors);
    console.log(`  ${path.relative(process.cwd(), png)}  ${w}x${h}  ${scene.parts.length} parts  ${Date.now() - t0} ms${notes.length ? "  (" + notes.slice(0, 3).join("; ") + ")" : ""}`);
  }
  await browser.close();
  if (!drawn) process.exit(1);
}

main().catch((e) => { console.error(e); process.exit(1); });
