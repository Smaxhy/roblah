#!/usr/bin/env node
/*
  Draws a folder of frame dumps (tools/ui/frames.luau) to PNGs beside them, with one browser for
  the lot (tools/gui_render/render.html does the drawing, as for tools/gui_render/shoot.js).
    node tools/ui/render_frames.js some/dir/pc/age-tap [more dirs...]   [--scale 1] [--bg dark]
*/
"use strict";
const fs = require("fs");
const path = require("path");
const { pathToFileURL } = require("url");

const RENDER = path.resolve(__dirname, "..", "gui_render");

async function main() {
  const argv = process.argv.slice(2);
  const dirs = [];
  let scale = 1, bg = "dark";
  for (let i = 0; i < argv.length; i++) {
    if (argv[i] === "--scale") scale = Number(argv[++i]) || 1;
    else if (argv[i] === "--bg") bg = argv[++i];
    else dirs.push(argv[i]);
  }
  if (!dirs.length) {
    console.error("usage: node tools/ui/render_frames.js <dir> [more dirs] [--scale 1] [--bg dark]");
    process.exit(2);
  }
  let chromium;
  try { ({ chromium } = require("playwright")); } catch (e) {
    console.error("playwright isn't installed (npm i -g playwright, then npx playwright install chromium)");
    process.exit(1);
  }
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1440, height: 900 }, deviceScaleFactor: scale });
  const three = fs.readFileSync(path.join(RENDER, "vendor", "three.min.js"), "utf8");
  await page.route("**/three.min.js", (route) => route.fulfill({ status: 200, contentType: "application/javascript", body: three }));
  await page.goto(pathToFileURL(path.join(RENDER, "render.html")).href + "?shot=1");
  let drawn = 0;
  for (const dir of dirs) {
    const files = fs.readdirSync(dir).filter((f) => f.endsWith(".json")).sort();
    for (const f of files) {
      const dump = JSON.parse(fs.readFileSync(path.join(dir, f), "utf8"));
      const [w, h] = dump.screen;
      await page.setViewportSize({ width: w, height: h });
      await page.evaluate(([d, o]) => window.renderDump(d, o), [dump, { backdrop: bg, topbar: true, folderPadding: true, outline: false, dpr: scale }]);
      await page.screenshot({ path: path.join(dir, f.replace(/\.json$/, ".png")), clip: { x: 0, y: 0, width: w, height: h } });
      drawn++;
    }
    console.log(`  ${dir}: ${files.length} frames`);
  }
  await browser.close();
  console.log(`drew ${drawn} frames`);
}

main().catch((e) => { console.error(e); process.exit(1); });
