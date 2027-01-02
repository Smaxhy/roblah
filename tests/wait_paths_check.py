#!/usr/bin/env python3
"""NOTHING IN THE GAME WAITS FOR A FOLDER THAT NEVER COMES. WaitForChild with no time limit on a name
that isn't there waits for ever, and pcall doesn't end it: one wrong name in client/MonsterAnim kept
every monster stiff, and hung a thread every frame. The offline tests give an answer to any
WaitForChild, so only reading the source finds it.
  1. every name waited for is a script or a folder of the source, or something the code makes
  2. every path from ReplicatedStorage.LifeSim (src/shared, once installed) leads to a file that is there
     (what the server makes there as it runs is listed in MADE)
    python3 tests/wait_paths_check.py        exit code 1 on any failure
"""
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src")
MADE = {"Remotes", "ModelParts"}
ROBLOX = {"LifeSim", "PlayerGui", "PlayerScripts", "PlayerModule", "Humanoid", "HumanoidRootPart", "Animator", "Head", "Torso", "Client", "Server", "Shared"}
WAIT = re.compile(r'WaitForChild\("([^"]+)"\s*(,)?')
PATH = re.compile(r'WaitForChild\("LifeSim"[^)]*\)\)?((?:\s*:WaitForChild\("\w+"[^)]*\)|\.\w+(?![\w(]))*)')
STEP = re.compile(r'WaitForChild\("(\w+)"|\.(\w+)')
# (a line of notes isn't code)
NOTE = re.compile(r"^\s*--.*$", re.M)


def child(at, name):
    for c in (name, name + ".luau", name + ".json"):
        p = os.path.join(at, c)
        if os.path.exists(p):
            return p
    return None


def main():
    names, waits, bad, paths = set(ROBLOX) | MADE, [], [], 0
    for d, ds, fs in os.walk(ROOT):
        names.update(ds)
        for f in fs:
            names.add(re.sub(r"(\.server|\.client)?\.(luau|lua|json)$", "", f))
            if not f.endswith(".luau") or "MonsterPack" in d:
                continue
            path = os.path.join(d, f)
            s = NOTE.sub("", open(path, errors="replace").read())
            here = os.path.relpath(path, ROOT)
            names.update(m.group(1) for m in re.finditer(r'\bName\s*=\s*"([^"]+)"', s))
            for m in WAIT.finditer(s):
                if not m.group(2):
                    waits.append((m.group(1), here, s[: m.start()].count("\n") + 1))
            for m in PATH.finditer(s):
                paths += 1
                at = os.path.join(ROOT, "shared")
                for a, b in STEP.findall(m.group(1)):
                    if (a or b) in MADE:
                        break
                    to = child(at, a or b)
                    if to is None:
                        bad.append(f"{here}:{s[:m.start()].count(chr(10)) + 1}: there is no {a or b} in {os.path.relpath(at, ROOT)}")
                        break
                    at = to
                    if at.endswith(".luau"):
                        break
            for m in re.finditer(r'ReplicatedStorage"?\)?[:.](?:WaitForChild\(")?Shared\b', s):
                bad.append(f"{here}:{s[:m.start()].count(chr(10)) + 1}: ReplicatedStorage has no Shared; it is LifeSim once installed")
    bad += [f"{w}:{n}: waits for ever for {name}, which nothing is called and nothing makes" for name, w, n in waits if name not in names]
    for b in bad:
        print("  FAIL  " + b)
    print(f"wait_paths_check: {len(waits)} waits, {paths} paths, {len(bad)} wrong")
    sys.exit(1 if bad else 0)


main()
