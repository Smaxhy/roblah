#!/usr/bin/env node
/*
  The text lint's own check: draws a made-up screen with one of each problem (and two texts with
  none) through shoot.js --textlint, then checks each was found as what it is and nothing else.

    node tools/gui_render/textlint_selftest.js        exit 0 when the lint finds what it should

  Needs Node and Playwright's Chromium, like shoot.js. Set FONTCONFIG_FILE as you do for shoot.js
  if the fonts come from a local folder.
*/
const fs = require("fs");
const os = require("os");
const path = require("path");
const { spawnSync } = require("child_process");

const GOTHAM = { family: "rbxasset://fonts/families/GothamSSm.json", weight: "Bold", style: "Normal" };
const DEFAULTS = {
  ScreenGui: { DisplayOrder: 0, Enabled: true, IgnoreGuiInset: false, ZIndexBehavior: "Global" },
  Frame: { AnchorPoint: [0, 0], AutomaticSize: "None", BackgroundColor3: [163, 162, 165], BackgroundTransparency: 0, BorderSizePixel: 1, ClipsDescendants: false, LayoutOrder: 0, Position: [0, 0, 0, 0], Rotation: 0, Size: [0, 0, 0, 0], Visible: true, ZIndex: 1 },
  TextLabel: { AnchorPoint: [0, 0], AutomaticSize: "None", BackgroundColor3: [163, 162, 165], BackgroundTransparency: 0, BorderSizePixel: 1, ClipsDescendants: false, FontFace: GOTHAM, LayoutOrder: 0, LineHeight: 1, MaxVisibleGraphemes: -1, Position: [0, 0, 0, 0], RichText: false, Rotation: 0, Size: [0, 0, 0, 0], Text: "Label", TextColor3: [27, 42, 53], TextScaled: false, TextSize: 8, TextStrokeTransparency: 1, TextTransparency: 0, TextTruncate: "None", TextWrapped: false, TextXAlignment: "Center", TextYAlignment: "Center", Visible: true, ZIndex: 1 },
};

const label = (name, x, y, w, h, text, more) => ({
  class: "TextLabel",
  name,
  props: Object.assign({ Position: [0, x, 0, y], Size: [0, w, 0, h], Text: text, TextSize: 18, TextColor3: [235, 240, 255], BackgroundTransparency: 1, BorderSizePixel: 0 }, more || {}),
});
const frame = (name, x, y, w, h, more, children) => ({
  class: "Frame",
  name,
  props: Object.assign({ Position: [0, x, 0, y], Size: [0, w, 0, h], BackgroundTransparency: 1, BorderSizePixel: 0 }, more || {}),
  children: children || [],
});

// name -> the kind (and words in its sub-kind) the lint should give it; null: nothing at all
const EXPECT = {
  Clean: null,
  Fine: null,
  Wide: ["overflow", "wider than its box"],
  Cut: ["truncated", ""],
  Over1: ["overlap", ""],
  Above: ["crowding", "one over the other"],
  Tiny: ["tiny", ""],
  Mark: ["letters", "uneven spacing"],
  Even: null,
  Under: null,
  Double: ["hygiene", "double space"],
  Uneven: ["hygiene", "uneven room around a separator"],
  Squashed: ["lines", "lines overlap"],
  Inner: ["overflow", "cut off by a parent that clips"],
};

const dump = {
  format: "gui-snapshot/1",
  device: "pc",
  state: "selftest",
  screen: [800, 600],
  inset: 0,
  defaults: DEFAULTS,
  guis: [
    {
      class: "ScreenGui",
      name: "LintSelfTest",
      props: { IgnoreGuiInset: true, ZIndexBehavior: "Sibling" },
      children: [
        frame("Back", 0, 0, 800, 600, { BackgroundColor3: [10, 12, 20], BackgroundTransparency: 0 }),
        label("Clean", 20, 20, 220, 30, "Hello there"),
        label("Fine", 20, 330, 260, 24, "RANK  ·  LEVEL 3", { TextXAlignment: "Left" }),
        label("Wide", 20, 70, 60, 30, "This is far too long"),
        label("Cut", 20, 120, 90, 30, "A long sentence here", { TextTruncate: "AtEnd" }),
        label("Over1", 300, 20, 160, 30, "OVERLAP ONE"),
        label("Over2", 320, 26, 160, 30, "SECOND TEXT"),
        // caps 18 px tall boxes 13 px apart: the letters of one end where the other's start
        label("Above", 300, 100, 120, 18, "ABOVE"),
        label("Below", 300, 113, 120, 18, "BELOW"),
        label("Tiny", 20, 170, 120, 12, "small print", { TextSize: 8 }),
        frame("Mark", 20, 220, 300, 40, {}, ["W", "O", "R", "D", "S"].map((ch, i) =>
          label("Letter" + i, [0, 36, 80, 112, 150][i], 0, 34, 40, ch, { TextSize: 30 }))),
        frame("Even", 400, 480, 200, 40, {}, ["E", "E", "E", "E"].map((ch, i) =>
          label("Letter" + i, i * 30, 0, 26, 40, ch, { TextSize: 30 }))),
        label("Double", 20, 280, 220, 24, "Hello  world", { TextXAlignment: "Left" }),
        label("Uneven", 20, 360, 220, 24, "RANK  · LEVEL 3", { TextXAlignment: "Left" }),
        label("Squashed", 520, 200, 120, 120, "one two three four five six", { TextWrapped: true, LineHeight: 0.6 }),
        // a row's end fading into the panel with an arrow on it (Kit.rowHint): the words under
        // the fade's opaque end can't be seen there, so the arrow isn't on top of them
        label("Under", 20, 520, 300, 30, "Words that run under the fade", { TextXAlignment: "Left" }),
        frame("Fade", 230, 520, 90, 30, { BackgroundColor3: [10, 12, 20], BackgroundTransparency: 0, ZIndex: 2 }, [
          { class: "UIGradient", name: "UIGradient", props: { Transparency: [[0, 1, 0], [0.55, 0.1, 0], [1, 0, 0]] } },
          label("Arrow", 0, 0, 90, 30, "›", { TextSize: 22, TextXAlignment: "Right", ZIndex: 3 }),
        ]),
        frame("Clipper", 450, 420, 100, 30, { ClipsDescendants: true }, [
          label("Inner", 0, 0, 260, 30, "Clipped away text here", { TextXAlignment: "Left" }),
        ]),
      ],
    },
  ],
};

const dir = fs.mkdtempSync(path.join(os.tmpdir(), "textlint-selftest-"));
fs.writeFileSync(path.join(dir, "selftest.json"), JSON.stringify(dump));
const out = path.join(dir, "textlint.json");
const run = spawnSync(process.execPath, [path.join(__dirname, "shoot.js"), "--dump", dir, "--textlint", out, "--no-png", "--scale", "1", "--bg", "none", "--no-topbar"], { stdio: ["ignore", "pipe", "inherit"], encoding: "utf8" });
if (run.status !== 0 || !fs.existsSync(out)) {
  console.error(run.stdout || "");
  console.error("textlint selftest: shoot.js failed");
  process.exit(1);
}
const issues = JSON.parse(fs.readFileSync(out, "utf8")).results[0].issues;
const nameOf = (p) => p.split(".").pop().replace(/#\d+$/, "");
const byName = {};
for (const x of issues) {
  // (a letter group goes by its parent's name; a pair, by its first text's)
  const n = nameOf(x.path);
  (byName[n] = byName[n] || []).push(x);
}
let bad = 0;
const say = (ok, line) => {
  if (!ok) bad++;
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${line}`);
};
for (const [name, want] of Object.entries(EXPECT)) {
  const got = byName[name] || [];
  const desc = got.map((x) => `${x.kind}${x.sub ? " (" + x.sub + ")" : ""}`).join("; ") || "nothing";
  if (!want) say(got.length === 0, `${name}: nothing to say (got ${desc})`);
  else say(got.some((x) => x.kind === want[0] && x.sub.includes(want[1])), `${name}: ${want[0]}${want[1] ? " (" + want[1] + ")" : ""} (got ${desc})`);
}
// nothing else, on texts the test didn't plan a problem for
const planned = new Set([...Object.keys(EXPECT), "Over2", "Below", "Arrow"]);
const stray = issues.filter((x) => !planned.has(nameOf(x.path)));
say(stray.length === 0, `no other issues (got ${stray.map((x) => nameOf(x.path) + ": " + x.kind).join(", ") || "none"})`);
fs.rmSync(dir, { recursive: true, force: true });
console.log(bad ? `textlint selftest: ${bad} failed` : "textlint selftest: all good");
process.exit(bad ? 1 : 0);
