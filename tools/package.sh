#!/usr/bin/env bash
# THE FILE A TESTER GETS: builds one commit in a clean copy of its own and zips it.
#   bash tools/package.sh <commit> <out folder>     -> <out folder>/BitLeveling_<commit>.zip (the game and how to test it)
#                                                      <out folder>/BitLeveling_<commit>_studio.zip (the plugin and the kit: two more copies of it)
#   GAME_ONLY=1 bash tools/package.sh ...           the first of the two alone (a third of the room on the disk)
# The working tree isn't touched: what isn't committed isn't in the file. Needs lune and rojo.
set -euo pipefail
cd "$(dirname "$0")/.."
H="$(git rev-parse --short=7 "${1:?usage: bash tools/package.sh <commit> <out folder>}")"
OUT="$(realpath -m "${2:?an out folder}")"
W="$OUT/build_$H"
mkdir -p "$OUT"
[ -d "$W" ] || git worktree add --detach "$W" "$H" >/dev/null
cd "$W"
bash tools/build_game.sh BitLeveling --no-test
[ -n "${GAME_ONLY:-}" ] || bash tools/build_plugin.sh
# (Studio has to be able to read it: every line of the place, as XML)
python3 -I - build/BitLeveling.rbxlx <<'PY'
import sys, xml.parsers.expat
p = xml.parsers.expat.ParserCreate()
p.Parse(open(sys.argv[1], "rb").read(), True)
print("the place file reads from its first line to its last")
PY
D="BitLeveling_$H"
python3 -I - "$OUT/$D" "$D" "${GAME_ONLY:-}" <<'PY'
import sys, zipfile, pathlib
out, top = sys.argv[1], sys.argv[2]
bridge = [(f, f"studio_bridge/{f.relative_to('tools/studio_bridge')}") for f in sorted(pathlib.Path("tools/studio_bridge").rglob("*"))
          if f.is_file() and "__pycache__" not in f.parts]
packs = {
    out + ".zip": (top, [("build/BitLeveling.rbxlx", "BitLeveling.rbxlx"), ("tools/package/HOW_TO.txt", "HOW_TO.txt"), ("tools/package/THE_SYSTEM.txt", "THE_SYSTEM.txt"), ("tools/package/THE_OPENING.txt", "THE_OPENING.txt")]),
    out + "_studio.zip": (top + "_studio", [("build/BitLevelingStudio.rbxmx", "BitLevelingStudio.rbxmx"), ("build/BitLevelingKit.rbxmx", "BitLevelingKit.rbxmx")] + bridge),
}
if sys.argv[3]:
    del packs[out + "_studio.zip"]
for path, (folder, files) in packs.items():
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for f, name in files:
            z.write(f, f"{folder}/{name}")
        bad = z.testzip()
    assert bad is None, bad
    print(path)
PY
ls -la "$OUT/$D"*.zip
