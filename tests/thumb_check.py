#!/usr/bin/env python3
"""A phone's buttons are a thumb high (44): finds the ones made by hand (a "TextButton", not Kit.button)
with a fixed height under 44 that neither ask Kit.reach for a thumb's height of presses nor have a
height of their own for a phone (Kit.thumb, narrow, small, touch).   python3 tests/thumb_check.py"""
import glob, os, re, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
# made low on purpose, and why
FINE = {
    ("ClashView.luau", None): "the fight",
    ("StringsHud.luau", None): "the fight",
    ("CombatHud.luau", None): "the fight",
    ("Settings.luau", "Track"): "a slider: - and + stand beside it",
    ("Settings.luau", "Key"): "only with a keyboard",
    ("Screens.luau", "LookOption"): "the old creator's layout stays",
    ("R6Creator.luau", None): "the creator's layout stays (its low rows ask for a thumb's height where nothing is under them)",
}

def props(text, at):
    """the button's own properties: the first { } after its class name, without what stands in brackets inside"""
    i = text.find("{", at)
    if i < 0 or i - at > 40:
        return None
    depth, out = 0, []
    for c in text[i:i + 4000]:
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                break
        if depth == 1:
            out.append(c)
    return "".join(out)

def blocks(path):
    text = open(path, encoding="utf-8").read()
    for m in re.finditer(r'\b(?:new|make)\("(?:TextButton|ImageButton)"', text):
        own = props(text, m.end())
        if own is not None:
            # (a button with a name of its own may ask for its thumb further down the file)
            var = re.search(r'(\w{4,}) = $', text[max(0, m.start() - 40):m.start()])
            asks = bool(var) and re.search(r'reach\(' + var.group(1) + r'\b', text) is not None
            yield text.count("\n", 0, m.start()) + 1, own, "reach(" if asks else text[m.start():m.start() + 4500]

bad, seen = [], 0
files = glob.glob(ROOT + "/src/client/UI/*.luau") + glob.glob(ROOT + "/src/client/*.luau")
for path in sorted(files):
    name = os.path.basename(path)
    if name.startswith("Admin") or name == "Kit.luau":
        continue
    for at, head, after in blocks(path):
        if (name, None) in FINE:
            continue
        m = re.search(r'(?<![A-Za-z])Size = UDim2\.(?:fromOffset\(([^,()]+), (\d+)\)|new\(([^()]*), 0, (\d+)\))', head)
        if not m:
            continue
        seen += 1
        height = int(m.group(2) or m.group(4))
        if not (0 < height < 44):
            continue
        nm = re.search(r'Name = "?([\w]+)', head)
        nm = nm.group(1) if nm else "?"
        if (name, nm) in FINE or re.search(r'Reach|reach\(|MoreArea', after):
            continue
        bad.append(f"{name}:{at} {nm}: {height} high")
for b in bad:
    print("  FAIL  " + b)
print(f"thumb_check: {seen} buttons made by hand with a fixed height, {len(bad)} too low for a thumb on a phone")
sys.exit(1 if bad else 0)
