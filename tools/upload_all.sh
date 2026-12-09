#!/usr/bin/env bash
# UPLOAD EVERYTHING THE GAME LOADS BY ASSET ID (Open Cloud), then rebuild the place.
#
#   ROBLOX_API_KEY=<key> bash tools/upload_all.sh --user <your Roblox user id>
#   ROBLOX_API_KEY=<key> bash tools/upload_all.sh --group <group id>     # a group-owned game
#
# The key needs the Assets API's read and write permission (create.roblox.com > Open Cloud >
# API Keys), for the account or group that owns the game: the server loads the kits with
# InsertService, which only works for assets the game's owner owns. (In a cloud session whose
# network proxy adds the key to requests for apis.roblox.com, any placeholder works.)
#
# It uploads tools/blender/out/kit.fbx (characters, monsters, weapons, gear), out/world.fbx
# (the city, street props, dungeons, the sparring hall), the effect textures (tools/vfx/out,
# when tools/vfx/upload_textures.py is there) and the UI art pieces that have a PNG and no id
# yet (tools/ui/art), writes their ids into src/shared/Hunter/MeshAssets.luau, VfxAssets.luau
# and UiArt.luau (and tools/ui/art/manifest.json), and rebuilds build/BitLeveling.rbxlx.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/.." && pwd)"
cd "$root"
if [ "$#" -lt 2 ]; then
	echo "usage: ROBLOX_API_KEY=<key> bash tools/upload_all.sh --user <id> | --group <id>" >&2
	exit 2
fi
for kit in kit world; do
	if [ -f "tools/blender/out/$kit.fbx" ]; then
		python3 tools/blender/upload.py "$@" --kit "$kit"
	else
		echo "skipping $kit: tools/blender/out/$kit.fbx isn't built (BLENDER_VENV=... tools/blender/run.sh)"
	fi
done
if [ -f tools/vfx/upload_textures.py ]; then
	python3 tools/vfx/upload_textures.py "$@"
fi
if [ -f tools/ui/art/uiart.py ]; then
	python3 tools/ui/art/uiart.py upload "$@"
fi
bash tools/build_game.sh BitLeveling --no-test
