#!/usr/bin/env python3
"""python3 tests/kit_names_check.py : no file asks UI/Kit or UI/HunterUi for something they don't have.

"Defend the city" and the war desk's button read Kit.Kit.corner, which is nil: pressing them raised
an error and nothing opened. Nothing offline pressed them, so this reads the source instead."""
import glob, os, re, sys

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))


def read(f):
    return re.sub(r"--[^\n]*", "", open(f, encoding="utf8").read())


# (a name set from another file counts too: App sets Kit.shakeScale)
every = {f: read(f) for f in glob.glob("src/client/**/*.luau", recursive=True)}
have = {}
for name in ("Kit", "HunterUi"):
    s = every["src/client/UI/%s.luau" % name]
    have[name] = set(re.findall(r"function %s[.:](\w+)" % name, s))
    for t in every.values():
        have[name] |= set(re.findall(r"(?<![\w.])(?:Kit|GuiKit|HunterUi|Ui)\.(\w+)\s*=(?!=)", t))
bad = []
for f, s in sorted(every.items()):
    for m in re.finditer(r"local (\w+)(?::\s*any)?\s*=\s*\(?require\(([^\n]*?)\)(?:\s*::\s*any\))?[ \t]*(?=\n|local|$)", s):
        mod = re.search(r"(\w+)\W*$", m[2])
        if not mod or mod[1] not in have:
            continue
        for x in re.finditer(r"(?<![\w.\"'])%s[.:](\w+)" % m[1], s):
            if x[1] not in have[mod[1]] and x[1] != "WaitForChild":
                bad.append("%s:%d  %s.%s" % (f, s.count("\n", 0, x.start()) + 1, m[1], x[1]))
for b in bad:
    print("  not there  " + b)
print("kit_names_check: %s" % ("%d FAILED" % len(bad) if bad else "every name is there"))
sys.exit(1 if bad else 0)
