#!/usr/bin/env python3
"""EVERY REQUEST HAS ONE ANSWER (BitLeveling; docs/HANDOFF.md).

What a player's screen asks for is answered by S.handlers.<name>. Two parts of the server that take the same
name leave one of them dead without a word: the Monarch Invasion's GO THERE once took "hwMonarch" from the
class ladder, and "Switch Monarch" did nothing. The mod menu's rows have ids: the same there.

    python3 tests/handler_names_check.py

A name that is meant to be wrapped (the new one calls the old one) keeps the old one in a local first; those
are found by that and are fine.
"""
import collections
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent / "src" / "server"
MADE = re.compile(r"(?:function\s+[\w.]*\bhandlers\.(\w+)\s*\(|\bhandlers\.(\w+)\s*=\s*(?!=))")
wrong = 0

made = collections.defaultdict(list)
for path in sorted(ROOT.rglob("*.luau")):
    lines = path.read_text(encoding="utf-8").split("\n")
    for i, line in enumerate(lines, 1):
        code = line.split("--", 1)[0]
        for m in MADE.finditer(code):
            name = m.group(1) or m.group(2)
            # (kept first: "local was = S.handlers.x", in the lines before it)
            near = "\n".join(lines[max(0, i - 40): i - 1])
            wraps = re.search(r"=\s*[\w.]*\bhandlers\.%s\b(?!\s*=)" % re.escape(name), near) is not None
            # (one or the other in the same file: the first of the two leaves its function right after)
            for p, j, _ in made[name]:
                if p == path.relative_to(ROOT) and re.search(r"^\t+return$", "\n".join(lines[j: i - 1]), re.M):
                    wraps = True
            made[name].append((path.relative_to(ROOT), i, wraps))
for name, where in sorted(made.items()):
    first = [w for w in where if not w[2]]
    if len(first) > 1:
        wrong += 1
        print(f"  FAIL  {name} is answered in {len(first)} places: " + ", ".join(f"{p}:{i}" for p, i, _ in first))

rows = collections.defaultdict(list)
actions = ROOT / "AdminTools" / "Actions.luau"
for i, line in enumerate(actions.read_text(encoding="utf-8").split("\n"), 1):
    m = re.search(r"\badd\(\{\s*id = \"(\w+)\"", line)
    if m:
        rows[m.group(1)].append(i)
for name, at in sorted(rows.items()):
    if len(at) > 1:
        wrong += 1
        print(f"  FAIL  the mod menu has {len(at)} rows with the id {name}: lines " + ", ".join(map(str, at)))

print(f"handler_names_check: {len(made)} requests, {len(rows)} mod menu rows, {wrong} wrong")
sys.exit(1 if wrong else 0)
