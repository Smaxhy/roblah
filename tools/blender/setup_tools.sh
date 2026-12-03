#!/usr/bin/env bash
# MORE BLENDER TOOLS (BitLeveling): installs what the extra tools need, on top of run.sh's Blender.
# Idempotent: run it again and it only checks (each step is skipped when what it makes is there).
#
#   tools/blender/setup_tools.sh               # all of the steps below
#   tools/blender/setup_tools.sh pip           # OpenCV and GarmentCode's packages, in the bpy venv
#   tools/blender/setup_tools.sh quadwild      # QRemeshify + QuadWild built from source (remesh.py)
#   tools/blender/setup_tools.sh garmentcode   # GarmentCode (garments.py)
#   tools/blender/setup_tools.sh blenderproc   # BlenderProc + its own Python 3.11 venv, bpy 4.2
#   tools/blender/setup_tools.sh mcp           # uv/uvx, and the blender-mcp add-on into desktop Blender
#   tools/blender/setup_tools.sh check         # say what is installed; changes nothing
#
#   BLENDER_VENV   the bpy venv (default tools/blender/.venv: the one run.sh makes)
#   BL_TOOLS       where the third-party tools go (default tools/blender/.tools, git-ignored)
#   BPROC_PYTHON   a Python 3.11 for BlenderProc's venv (default python3.11)
#   JOBS           compile jobs for QuadWild (default: the number of CPUs)
#
# Nothing third-party is committed to this repo. Everything is fetched here, at the pinned
# commits and versions below, into BL_TOOLS. Python packages come as wheels only
# (--only-binary), so no downloaded setup.py runs. QRemeshify, QuadWild, CoMISo, BlenderProc and
# blender-mcp are GPL-3; GarmentCode is MIT; OpenMesh is BSD-3; OpenCV is Apache-2.0
# (docs/STUDIO_AND_BLENDER.md, "More tools").
#
# Needs: git, curl, tar, python3 (3.11+) with venv; for QuadWild also cmake (3.16+), make and a
# C++20 compiler (g++ 10+ or clang 12+); for BlenderProc a Python 3.11. On Debian/Ubuntu:
#   sudo apt-get install -y git curl cmake make g++ python3-venv python3.11 python3.11-venv
#   sudo apt-get install -y libxi6 libxrender1 libxkbcommon0 libsm6 libgl1    # bpy's X libraries
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
venv="${BLENDER_VENV:-$here/.venv}"
tools="${BL_TOOLS:-$here/.tools}"
bproc_python="${BPROC_PYTHON:-python3.11}"
jobs="${JOBS:-$(nproc 2>/dev/null || echo 4)}"

# ---- pinned sources ------------------------------------------------------------------------------
QREMESHIFY=(https://github.com/ksami/QRemeshify e5e567958b34cfaed373a102bb7aa56454d642aa)
# QuadWild Bi-MDF, the fork with the lib_quadwild / lib_quadpatches targets QRemeshify loads
QUADWILD=(https://github.com/ksami/quadwild-bimdf b2f985b2caa0d24e54c3e522bf8cef6ebfa631d1)
QUADWILD_SUBMODULES=(libs/vcglib libs/xfield_tracer libs/satsuma libs/lemon libs/json libs/libigl libs/timekeeper libs/eigen)
# CoMISo and OpenMesh are submodules on the RWTH GitLab, which is often unreachable: CoMISo comes
# from the original QuadWild repo, which vendors it, and OpenMesh from its PyPI source release
QUADWILD_ORIG=(https://github.com/nicopietroni/quadwild 9d1f27ad3c6e8b2800df27e2c14f70c5baf0250e)
OPENMESH_SDIST=https://files.pythonhosted.org/packages/source/o/openmesh/openmesh-1.2.1.tar.gz
OPENMESH_SHA256=6fd3fa41a68148e4a7523f562426aa9758bf65ccc6642abcf79c37bae9c6af3c
GARMENTCODE=(https://github.com/maria-korosteleva/GarmentCode d449629979028123a5c4dc9e732a2ec19b7fce31)
BLENDERPROC=(https://github.com/DLR-RM/BlenderProc 76bd8b82ee19489843578ff045298642197bf883)
MCP_PACKAGE="mcp-for-blender@2.4.1"   # blender-mcp, renamed on PyPI; .mcp.json pins the same

# the bpy venv: minimum versions (tested versions in the docs), wheels only
PIP_BPY=(
	"opencv-python-headless>=4.10"   # render_qa, contact_sheet, make_textures --cv
	"scipy>=1.13" "svgpathtools>=1.6" "svgwrite>=1.4" "PyYAML>=6.0" "psutil>=5.9" "matplotlib>=3.8"   # GarmentCode
)
# BlenderProc's venv: exact versions (bpy 4.2 is Python 3.11 only; imageio and opencv as pinned
# read the EXR depth BlenderProc writes)
PIP_BPROC=(
	bpy==4.2.0 "numpy==2.2.6" PyYAML==6.0.4 requests==2.34.2 matplotlib==3.11.2 pillow==13.0.0
	h5py==3.16.0 trimesh==5.2.2 imageio==2.34.1 scikit-image==0.26.0 pypng==0.20220715.0
	scipy==1.17.1 opencv-python-headless==4.10.0.84 scikit-learn==1.9.1 rich==15.0.0
	python-dateutil==4.0.0 pytz==2026.6 GitPython==3.2.1
)
UV_VERSION=0.11.32

say() { printf '%s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }
need() {  # need CMD... : stop with the apt line when one is missing
	local miss=()
	for c in "$@"; do have "$c" || miss+=("$c"); done
	if [ ${#miss[@]} -gt 0 ]; then
		say "missing: ${miss[*]} (see the 'Needs:' lines at the top of $0)"
		return 1
	fi
}

fetch() {  # fetch URL SHA DIR: a shallow checkout of exactly that commit; kept when already there
	local url=$1 sha=$2 dir=$3
	if [ -f "$dir/.git/HEAD" ] && [ "$(git -C "$dir" rev-parse HEAD 2>/dev/null)" = "$sha" ]; then
		return 0
	fi
	say "  fetching $url @ ${sha:0:10}"
	rm -rf "$dir"
	mkdir -p "$dir"
	git -C "$dir" init -q
	git -C "$dir" remote add origin "$url"
	git -C "$dir" fetch -q --depth 1 origin "$sha"
	git -C "$dir" -c advice.detachedHead=false checkout -q FETCH_HEAD
}

bpy_venv() {  # the same venv run.sh makes
	if [ ! -x "$venv/bin/python" ]; then
		say "setting up Blender (bpy) in $venv ..."
		python3 -m venv "$venv"
		"$venv/bin/pip" install --quiet --disable-pip-version-check --upgrade pip
		"$venv/bin/pip" install --quiet --disable-pip-version-check --only-binary :all: bpy pillow
	fi
}

step_pip() {
	say "== pip packages in $venv"
	bpy_venv
	"$venv/bin/pip" install --quiet --disable-pip-version-check --only-binary :all: "${PIP_BPY[@]}"
	"$venv/bin/python" -c "import cv2, scipy, svgpathtools, svgwrite, yaml, psutil, matplotlib; print('  ok: OpenCV', cv2.__version__)"
}

step_garmentcode() {
	say "== GarmentCode in $tools/GarmentCode"
	need git
	fetch "${GARMENTCODE[@]}" "$tools/GarmentCode"
	say "  ok: GarmentCode ${GARMENTCODE[1]:0:10}"
}

qw_libs_ok() {
	[ -f "$tools/QRemeshify/lib/liblib_quadwild.so" ] && [ -f "$tools/QRemeshify/lib/liblib_quadpatches.so" ] &&
		[ "$(cat "$tools/QRemeshify/.built" 2>/dev/null)" = "${QUADWILD[1]}" ]
}

step_quadwild() {
	say "== QRemeshify + QuadWild in $tools/QRemeshify"
	need git
	local qr_src="$tools/src/QRemeshify"
	fetch "${QREMESHIFY[@]}" "$qr_src"
	if [ "$(cat "$tools/QRemeshify/.from" 2>/dev/null)" != "${QREMESHIFY[1]}" ]; then
		# the add-on package itself (QRemeshify/QRemeshify), outside the clone
		rm -rf "$tools/QRemeshify"
		cp -r "$qr_src/QRemeshify" "$tools/QRemeshify"
		echo "${QREMESHIFY[1]}" > "$tools/QRemeshify/.from"
	fi
	if qw_libs_ok; then
		say "  ok: QuadWild libraries already built"
		return 0
	fi
	need cmake make c++ curl tar sha256sum
	local src="$tools/src/quadwild-bimdf" orig="$tools/src/quadwild" build="$tools/build/quadwild"
	if [ "$(cat "$src/.bitleveling_patched" 2>/dev/null)" != "${QUADWILD[1]}" ]; then
		fetch "${QUADWILD[@]}" "$src"
		say "  fetching submodules ..."
		git -C "$src" submodule update --init --depth 1 -- "${QUADWILD_SUBMODULES[@]}" >/dev/null 2>&1 ||
			git -C "$src" submodule update --init -- "${QUADWILD_SUBMODULES[@]}"
		fetch "${QUADWILD_ORIG[@]}" "$orig"
		mkdir -p "$tools/src/dl"
		local om="$tools/src/dl/openmesh-1.2.1.tar.gz"
		[ -f "$om" ] || curl -fsSL -o "$om" "$OPENMESH_SDIST"
		echo "$OPENMESH_SHA256  $om" | sha256sum -c --quiet -
		rm -rf "$tools/src/dl/openmesh-1.2.1"
		tar -xzf "$om" -C "$tools/src/dl"
		# CoMISo (GPL-3) from the original QuadWild, built as just the solvers libigl's nrosy uses,
		# with GMM and Eigen only (no BLAS, LAPACK or Qt)
		rm -rf "$src/libs/CoMISo" "$src/libs/OpenMesh" "$src/cmake-library"
		cp -r "$orig/libs/CoMISo" "$src/libs/CoMISo"
		cp -r "$tools/src/dl/openmesh-1.2.1/OpenMesh" "$src/libs/OpenMesh"
		cp -r "$tools/src/dl/openmesh-1.2.1/OpenMesh/cmake-library" "$src/cmake-library"
		mv "$src/libs/CoMISo/CMakeLists.txt" "$src/libs/CoMISo/CMakeLists.orig.txt"
		cat > "$src/libs/CoMISo/CMakeLists.txt" <<'EOF'
# BitLeveling build shim: only the CoMISo solvers libigl's comiso::nrosy needs (GMM + Eigen, no BLAS/Qt)
add_library(CoMISo STATIC
    Solver/ConstrainedSolver.cc
    Solver/MISolver.cc
    Solver/GMM_Tools.cc
    Solver/EigenLDLTSolver.cc
    Solver/IterativeSolverT.cc
)
target_include_directories(CoMISo PUBLIC "${CMAKE_CURRENT_SOURCE_DIR}/.." "${CMAKE_CURRENT_SOURCE_DIR}/gmm/include")
# the solvers are templates: users instantiate them from the headers
target_compile_definitions(CoMISo PUBLIC INCLUDE_TEMPLATES)
target_link_libraries(CoMISo PUBLIC Eigen3::Eigen)
target_compile_options(CoMISo PRIVATE -w)
set_target_properties(CoMISo PROPERTIES POSITION_INDEPENDENT_CODE ON)
add_library(CoMISo::CoMISo ALIAS CoMISo)
EOF
		cat > "$src/libs/CoMISo/Config/config.hh" <<'EOF'
// Build time dependencies for CoMISo (BitLeveling build: GMM and Eigen only)
#define COMISO_GMM_AVAILABLE 1
#define COMISO_Eigen3_AVAILABLE 1
EOF
		sed -i 's|^#define GMM_USES_LAPACK|// #define GMM_USES_LAPACK  (BitLeveling build: no BLAS/LAPACK)|' \
			"$src/libs/CoMISo/Solver/GMM_Tools.cc"
		echo "${QUADWILD[1]}" > "$src/.bitleveling_patched"
	fi
	say "  building QuadWild (lib_quadwild, lib_quadpatches) with $jobs jobs: several minutes ..."
	mkdir -p "$build"
	cmake -S "$src" -B "$build" -DCMAKE_BUILD_TYPE=Release -DSATSUMA_ENABLE_BLOSSOM5=OFF \
		-DCMAKE_POSITION_INDEPENDENT_CODE=ON -DGMM_INCLUDE_DIR="$src/libs/CoMISo/gmm/include" \
		-DFETCHCONTENT_FULLY_DISCONNECTED=ON -DCMAKE_SHARED_LINKER_FLAGS=-Wl,--no-undefined \
		> "$build/configure.log" 2>&1 || { tail -20 "$build/configure.log"; return 1; }
	cmake --build "$build" -j"$jobs" --target lib_quadwild lib_quadpatches > "$build/build.log" 2>&1 ||
		{ grep -E " error|undefined reference" "$build/build.log" | head -20; return 1; }
	cp "$build/Build/lib/liblib_quadwild.so" "$build/Build/lib/liblib_quadpatches.so" "$tools/QRemeshify/lib/"
	echo "${QUADWILD[1]}" > "$tools/QRemeshify/.built"
	say "  ok: QuadWild libraries in $tools/QRemeshify/lib"
}

step_blenderproc() {
	say "== BlenderProc in $tools/BlenderProc, its venv in $tools/bproc-venv"
	need git
	fetch "${BLENDERPROC[@]}" "$tools/BlenderProc"
	local bv="$tools/bproc-venv" want
	want="$(printf '%s\n' "${PIP_BPROC[@]}" | sha256sum | cut -c1-16)"
	if [ "$(cat "$bv/.bitleveling" 2>/dev/null)" = "$want" ]; then
		say "  ok: venv up to date"
		return 0
	fi
	if ! have "$bproc_python"; then
		say "  skipped: BlenderProc needs a Python 3.11 ($bproc_python not found; set BPROC_PYTHON)"
		return 1
	fi
	[ -x "$bv/bin/python" ] || "$bproc_python" -m venv "$bv"
	"$bv/bin/pip" install --quiet --disable-pip-version-check --upgrade pip
	say "  installing bpy 4.2 and BlenderProc's packages (about 1 GB) ..."
	"$bv/bin/pip" install --quiet --disable-pip-version-check --only-binary :all: "${PIP_BPROC[@]}"
	# BlenderProc itself runs from the checkout (its PyPI 2.8.0 predates the external-bpy mode)
	"$bv/bin/python" -c "import site; print(site.getsitepackages()[0])" |
		{ read -r sp; echo "$tools/BlenderProc" > "$sp/blenderproc_checkout.pth"; }
	# (os._exit: bpy 4.2 can crash while the interpreter shuts down, after the check has passed)
	USE_EXTERNAL_BPY_MODULE=1 "$bv/bin/python" -c \
		"import os, sys, blenderproc, bpy; print('  ok: BlenderProc with bpy', bpy.app.version_string); sys.stdout.flush(); os._exit(0)"
	echo "$want" > "$bv/.bitleveling"
}

desktop_blender() {  # the path of a desktop Blender's executable, if this machine has one
	have blender && { command -v blender; return 0; }
	for p in /Applications/Blender.app/Contents/MacOS/Blender "${PROGRAMFILES:-/nonexistent}"/Blender\ Foundation/*/blender.exe; do
		[ -x "$p" ] && { echo "$p"; return 0; }
	done
	return 1
}

step_mcp() {
	say "== blender-mcp ($MCP_PACKAGE): uvx and the Blender add-on"
	if ! have uvx; then
		# uv from its PyPI wheel into a venv of its own, linked into ~/.local/bin
		say "  installing uv $UV_VERSION into $tools/uv-venv (uvx linked into ~/.local/bin)"
		[ -x "$tools/uv-venv/bin/python" ] || python3 -m venv "$tools/uv-venv"
		"$tools/uv-venv/bin/pip" install --quiet --disable-pip-version-check --only-binary :all: "uv==$UV_VERSION"
		mkdir -p "$HOME/.local/bin"
		ln -sf "$tools/uv-venv/bin/uv" "$HOME/.local/bin/uv"
		ln -sf "$tools/uv-venv/bin/uvx" "$HOME/.local/bin/uvx"
		case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) say "  add ~/.local/bin to your PATH so your MCP client finds uvx" ;; esac
	fi
	say "  ok: $(PATH="$HOME/.local/bin:$PATH" uvx --version)"
	if desktop_blender >/dev/null; then
		# copies the add-on into the newest Blender's user add-ons (or updates the copy there)
		DISABLE_TELEMETRY=true PATH="$HOME/.local/bin:$PATH" uvx "$MCP_PACKAGE" install-addon
		say "  then in Blender: Edit > Preferences > Add-ons > enable 'MCP for Blender'"
	else
		say "  no desktop Blender found: install the add-on on the computer you run Blender's window on"
	fi
}

step_check() {
	say "bpy venv:     $([ -x "$venv/bin/python" ] && "$venv/bin/python" -c 'import bpy; print("bpy", bpy.app.version_string)' 2>/dev/null || echo missing)"
	say "OpenCV:       $([ -x "$venv/bin/python" ] && "$venv/bin/python" -c 'import cv2; print(cv2.__version__)' 2>/dev/null || echo missing)"
	say "QuadWild:     $(qw_libs_ok && echo "built (${QUADWILD[1]:0:10})" || echo 'missing (remesh.py falls back to Blender QuadriFlow)')"
	say "GarmentCode:  $([ -f "$tools/GarmentCode/pygarment/__init__.py" ] && echo present || echo missing)"
	say "BlenderProc:  $([ -f "$tools/bproc-venv/.bitleveling" ] && echo "venv ready" || echo missing)"
	say "uvx:          $(have uvx && uvx --version || echo missing)"
}

main() {
	mkdir -p "$tools"
	if [ "${1:-}" = "_step" ]; then  # one step, in a process of its own so set -e stops it at a failure
		"step_$2"
		return
	fi
	local steps=("$@") failed=()
	[ ${#steps[@]} -gt 0 ] || steps=(pip garmentcode quadwild blenderproc mcp)
	for s in "${steps[@]}"; do
		case "$s" in
		pip | garmentcode | quadwild | blenderproc | mcp | check) bash "${BASH_SOURCE[0]}" _step "$s" || failed+=("$s") ;;
		*) say "unknown step: $s (pip, garmentcode, quadwild, blenderproc, mcp, check)"; exit 2 ;;
		esac
	done
	if [ ${#failed[@]} -gt 0 ]; then
		say "not done: ${failed[*]}"
		exit 1
	fi
	say "done"
}
main "$@"
