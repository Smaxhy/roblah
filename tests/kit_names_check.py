#!/usr/bin/env python3
"""python3 tests/kit_names_check.py : no file asks UI/Kit or UI/HunterUi for something they don't have.

"Defend the city" and the war desk's button read Kit.Kit.corner, which is nil: pressing them raised
an error and nothing opened. Nothing offline pressed them, so this reads the source instead."""
import glob, os, re, sys

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))


def read(f):
    s = open(f, encoding="utf8").read()
    s = re.sub(r"--\[\[.*?\]\]", lambda c: "\n" * c[0].count("\n"), s, flags=re.S)  # (a file's words at its top)
    return re.sub(r"--[^\n]*", "", s)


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
        if not mod or mod[1] not in have or f.startswith("src/client/Films/"):
            continue  # (the films' Kit is another one: client/Films/Kit)
        for x in re.finditer(r"(?<![\w.\"'])%s[.:](\w+)" % m[1], s):
            if x[1] not in have[mod[1]] and x[1] != "WaitForChild":
                bad.append("%s:%d  %s.%s" % (f, s.count("\n", 0, x.start()) + 1, m[1], x[1]))
# the Hunter windows' own small kit (UI/NpcProfile.kit) is not UI/Kit: the titles page asked it for
# Kit.sizeOf, and opened empty
own = every["src/client/UI/NpcProfile.luau"]
small = set(re.findall(r"function Kit[.:](\w+)", own)) | set(re.findall(r"(?<![\w.])Kit\.(\w+)\s*=(?!=)", own))
for f, s in sorted(every.items()):
    for m in re.finditer(r"local (\w+)(?::\s*any)?\s*=\s*NpcProfile\.kit\b(?!\.)", s):
        for x in re.finditer(r"(?<![\w.\"'])%s[.:](\w+)" % m[1], s):
            if x[1] not in small:
                bad.append("%s:%d  NpcProfile.kit.%s" % (f, s.count("\n", 0, x.start()) + 1, x[1]))
# a colour the Theme doesn't have is nil: YOU DIED mixed one in (C.bg) and the whole screen stayed away
theme = open("src/client/UI/Theme.luau", encoding="utf8").read()
tables = {}
for key in ("colors", "tint", "fonts"):
    block = re.search(r"(?ms)^Theme\.%s = \{\n(.*?)^\}" % key, theme)
    tables[key] = set(re.findall(r"(?m)^\s*(\w+) =", block[1])) | set(re.findall(r"Theme\.%s\.(\w+) =" % key, theme))
    assert len(tables[key]) > 3, key
for f, s in sorted(every.items()):
    names = {}
    for m in re.finditer(r"(?m)^local ([\w, ]+?) = ([^\n]*Theme\.(?:colors|tint|fonts)[^\n]*)$", s):
        for name, value in zip(re.split(r",\s*", m[1]), re.split(r",\s*", m[2])):
            key = re.fullmatch(r"Theme\.(colors|tint|fonts)\s*", value)
            if key:
                names[name] = key[1]
    for name, key in names.items():
        if re.search(r"(?m)^\s+local [\w, ]*\b%s\b[\w, ]*=" % name, s):
            continue  # (the same letter is something else further in)
        for x in re.finditer(r"(?<![\w.\"'])%s\.(\w+)" % name, s):
            if x[1] not in tables[key]:
                bad.append("%s:%d  Theme.%s.%s" % (f, s.count("\n", 0, x.start()) + 1, key, x[1]))
    for x in re.finditer(r"\bTheme\.(colors|tint|fonts)\.(\w+)", s):
        if x[2] not in tables[x[1]]:
            bad.append("%s:%d  Theme.%s.%s" % (f, s.count("\n", 0, x.start()) + 1, x[1], x[2]))
# a name given twice in one file: the second one silently takes the first one's place (Kit.face was
# a button's colours; a player's picture took the same name and every Auction House button lost its face)
twice = []
for f, s in sorted((f, read(f)) for f in glob.glob("src/**/*.luau", recursive=True)):
    seen = {}
    for m in re.finditer(r"(?m)^function (\w+[.:]\w+)\s*\(", s):
        line = s.count("\n", 0, m.start()) + 1
        if m[1] in seen:
            twice.append("%s:%d  %s is already at line %d" % (f, line, m[1], seen[m[1]]))
        seen.setdefault(m[1], line)
    # (and a name that is a function here and a plain value there: PlayerAnim.posed was a counter)
    for m in re.finditer(r"(?m)^(\w+)\.(\w+)\s*=(?!=)\s*(?!function|\(?\w+ :: |[a-z]\w*\s*$)", s):
        for name in (m[1] + "." + m[2], m[1] + ":" + m[2]):
            if name in seen:
                twice.append("%s:%d  %s is a function at line %d" % (f, s.count("\n", 0, m.start()) + 1, name, seen[name]))
# one spelling in what a player reads (it was "Armour" on one page and "Armor" on the next)
spelt = []
for f, s in sorted((f, read(f)) for f in glob.glob("src/**/*.luau", recursive=True)):
    for n, l in enumerate(s.split("\n"), 1):
        if "rmour" in l and not l.lstrip().startswith("--"):
            for m in re.finditer(r'"((?:[^"\\]|\\.)*)"', l):
                if "rmour" in m[1] and (m[1] == "Armour" and "/client/" in f or " " in m[1]) and not re.search(r"armour\s*=", m[1]):
                    spelt.append("%s:%d  %s" % (f, n, m[1][:70]))
for b in spelt:
    print("  armor, not armour  " + b)
for b in bad:
    print("  not there  " + b)
for b in twice:
    print("  twice      " + b)
bad += twice + spelt
print("kit_names_check: %s" % ("%d FAILED" % len(bad) if bad else "every name is there"))
sys.exit(1 if bad else 0)
