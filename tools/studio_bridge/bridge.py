#!/usr/bin/env python3
"""
THE LOCAL STUDIO BRIDGE (BitLeveling): run Luau in Roblox Studio from a terminal, a script or an
AI agent on the same computer. Standard library only.

    python3 tools/studio_bridge/bridge.py serve [--port 28754]      # leave this running
    (in Studio: BitLeveling panel > BRIDGE > Connect)
    python3 tools/studio_bridge/bridge.py run "print(#workspace:GetChildren())"
    python3 tools/studio_bridge/bridge.py run --file tools/studio_bridge/smoke.luau
    python3 tools/studio_bridge/bridge.py status
    python3 tools/studio_bridge/bridge.py import kit|world|vfx|ui|all [--preview]
        build the Blender kits in Studio from tools/blender/out/kit_mesh.json / world_mesh.json,
        publish each mesh to your account from Studio, and write src/shared/Hunter/MeshIds.luau
        (the plugin's MeshImport does the work; it picks up where it left off if cut short);
        vfx publishes tools/vfx/out/*.png as Images and writes their ids into Hunter/VfxAssets.luau;
        ui publishes the UI art pieces (tools/ui/art, the ones with a PNG and no id yet) as Images
        and writes their ids into tools/ui/art/manifest.json and Hunter/UiArt.luau
    python3 tools/studio_bridge/bridge.py chunk kit|world|vfx|ui
        the same, as one chunk of Luau that needs no plugin (Studio's Command Bar, or an AI tool's
        "run code" in Studio), fetching the data from `serve`; run it until it says 0 left

How it works: `serve` keeps a queue on 127.0.0.1. The plugin (src/plugin/Lib/Bridge.luau) asks
for work every moment; `run` puts a chunk in the queue and waits for the plugin to send back what
it printed and returned. Exit code 1 if the chunk errored.

Safety: it listens on 127.0.0.1 only; it refuses any request that comes from a web page (an
Origin header) or that lacks the bridge's own headers (which a page can't add without a CORS
preflight this server never grants); and the plugin only polls while you have it connected.
"""

import argparse, json, os, sys, threading, time, uuid
from collections import deque
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import urllib.request, urllib.error

PORT = 28754
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
VFX_DIR = os.path.join(ROOT, "tools", "vfx", "out")
UI_ART = os.path.join(ROOT, "tools", "ui", "art")
# the only files the bridge hands to Studio: the kits as data (tools/blender), the effect
# textures (tools/vfx/out/*.png) and the UI art pieces (tools/ui/art, the PNGs its manifest
# names), the pictures as raw RGBA so Studio can put them in an EditableImage
DATA = {
    "kit": os.path.join(ROOT, "tools", "blender", "out", "kit_mesh.json"),
    "world": os.path.join(ROOT, "tools", "blender", "out", "world_mesh.json"),
}
# (in the game-files zip the meshes and textures sit in their own folders next to tools/)
if not os.path.isfile(DATA["kit"]) and os.path.isdir(os.path.join(ROOT, "3_BlenderMeshes")):
    DATA = {k: os.path.join(ROOT, "3_BlenderMeshes", k + "_mesh.json") for k in DATA}
    VFX_DIR = os.path.join(ROOT, "4_EffectTextures")


def png_rgba(path):
    """(width, height, RGBA bytes) of an 8-bit, non-interlaced PNG (standard library only)."""
    import struct, zlib
    data = open(path, "rb").read()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("not a PNG")
    pos, idat, w = 8, b"", None
    while pos < len(data):
        n, kind = struct.unpack(">I4s", data[pos:pos + 8])
        body = data[pos + 8:pos + 8 + n]
        if kind == b"IHDR":
            w, h, depth, ctype, _, _, interlace = struct.unpack(">IIBBBBB", body)
            if depth != 8 or interlace or ctype not in (0, 2, 4, 6):
                raise ValueError("only 8-bit, non-interlaced grey/RGB/RGBA PNGs")
        elif kind == b"IDAT":
            idat += body
        pos += 12 + n
    chans = {0: 1, 2: 3, 4: 2, 6: 4}[ctype]
    raw = zlib.decompress(idat)
    stride = w * chans
    out = bytearray(w * h * 4)
    prev = bytearray(stride)
    i = 0
    for y in range(h):
        f = raw[i]
        line = bytearray(raw[i + 1:i + 1 + stride])
        i += 1 + stride
        for x in range(stride):
            a = line[x - chans] if x >= chans else 0
            b = prev[x]
            c = prev[x - chans] if x >= chans else 0
            if f == 1:
                line[x] = (line[x] + a) & 255
            elif f == 2:
                line[x] = (line[x] + b) & 255
            elif f == 3:
                line[x] = (line[x] + ((a + b) >> 1)) & 255
            elif f == 4:
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                line[x] = (line[x] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        for x in range(w):
            px = line[x * chans:(x + 1) * chans]
            if chans == 1:
                rgba = (px[0], px[0], px[0], 255)
            elif chans == 2:
                rgba = (px[0], px[0], px[0], px[1])
            elif chans == 3:
                rgba = (px[0], px[1], px[2], 255)
            else:
                rgba = tuple(px)
            o = (y * w + x) * 4
            out[o:o + 4] = bytes(rgba)
        prev = line
    return w, h, bytes(out)


def kit_data(kit):
    """The kit's data as JSON bytes: out/<kit>_mesh.json, or the copy kept in git (.json.gz)."""
    import gzip
    path = DATA.get(kit)
    if not path:
        return None
    if os.path.isfile(path):
        with open(path, "rb") as f:
            return f.read()
    if os.path.isfile(path + ".gz"):
        with gzip.open(path + ".gz", "rb") as f:
            return f.read()
    return None


def vfx_names():
    return sorted(f[:-4] for f in os.listdir(VFX_DIR) if f.endswith(".png")) if os.path.isdir(VFX_DIR) else []


def uiart():
    if UI_ART not in sys.path:
        sys.path.insert(0, UI_ART)
    import uiart as mod  # tools/ui/art/uiart.py (standard library only for what the bridge uses)
    return mod


def ui_files():
    """{ piece name: its PNG } for the UI art pieces that have one (tools/ui/art/manifest.json)"""
    out = {}
    for name, p in uiart().load_manifest(UI_ART)["pieces"].items():
        f = p.get("file")
        path = os.path.abspath(os.path.join(UI_ART, f)) if f else None
        if path and path.startswith(UI_ART + os.sep) and os.path.isfile(path):
            out[name] = path
    return out


def picture(path):
    """(w, h, RGBA bytes): the standard-library reader, or Pillow for PNGs it can't read"""
    try:
        return png_rgba(path)
    except ValueError:
        try:
            from PIL import Image
        except ImportError:
            raise ValueError(f"{os.path.basename(path)} isn't an 8-bit PNG: cut it with tools/ui/art/uiart.py (it writes plain RGBA)")
        with Image.open(path) as im:
            im = im.convert("RGBA")
            return im.width, im.height, im.tobytes()


class State:
    def __init__(self):
        self.jobs = deque()
        self.results = {}
        self.cond = threading.Condition()
        self.plugin_seen = 0.0


STATE = State()


class Handler(BaseHTTPRequestHandler):
    server_version = "BitLevelingBridge/1"

    def log_message(self, fmt, *args):  # quiet
        pass

    def _json(self, code, obj=None):
        body = json.dumps(obj).encode() if obj is not None else b""
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        if body:
            self.wfile.write(body)

    def _allowed(self, header):
        if self.headers.get("Origin"):
            return False  # a browser
        return self.headers.get(header) == "1"

    def _body(self):
        n = int(self.headers.get("Content-Length") or 0)
        raw = self.rfile.read(n) if n else b"{}"
        try:
            return json.loads(raw.decode() or "{}")
        except ValueError:
            return {}

    def do_OPTIONS(self):
        self._json(403, {"error": "no"})

    def do_GET(self):
        if self.path == "/poll" and self._allowed("X-Bridge-Plugin"):
            STATE.plugin_seen = time.time()
            with STATE.cond:
                deadline = time.time() + 20
                while not STATE.jobs and time.time() < deadline:
                    STATE.cond.wait(timeout=0.5)
                    STATE.plugin_seen = time.time()
                job = STATE.jobs.popleft() if STATE.jobs else None
            if job:
                self._json(200, job)
            else:
                self._json(204)
        elif self.path.startswith("/data/") and self._allowed("X-Bridge-Plugin"):
            body = kit_data(self.path[len("/data/"):])
            if body is None:
                self._json(404, {"error": "no such kit data (run tools/blender first)"})
                return
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        elif self.path == "/vfx" and self._allowed("X-Bridge-Plugin"):
            self._json(200, {"names": vfx_names()})
        elif self.path.startswith("/vfx/") and self._allowed("X-Bridge-Plugin"):
            name = self.path[len("/vfx/"):]
            if name not in vfx_names():
                self._json(404, {"error": "no such texture"})
                return
            w, h, body = png_rgba(os.path.join(VFX_DIR, name + ".png"))
            self.send_response(200)
            self.send_header("Content-Type", "application/octet-stream")
            self.send_header("X-Width", str(w))
            self.send_header("X-Height", str(h))
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        elif self.path == "/ui" and self._allowed("X-Bridge-Plugin"):
            self._json(200, {"names": sorted(ui_files())})
        elif self.path.startswith("/ui/") and self._allowed("X-Bridge-Plugin"):
            path = ui_files().get(self.path[len("/ui/"):])
            if not path:
                self._json(404, {"error": "no such UI art piece"})
                return
            try:
                w, h, body = picture(path)
            except ValueError as e:
                self._json(415, {"error": str(e)})
                return
            self.send_response(200)
            self.send_header("Content-Type", "application/octet-stream")
            self.send_header("X-Width", str(w))
            self.send_header("X-Height", str(h))
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        elif self.path == "/status" and self._allowed("X-Bridge-Client"):
            ago = time.time() - STATE.plugin_seen if STATE.plugin_seen else None
            self._json(200, {"pluginConnected": ago is not None and ago < 25, "pluginSeenSecondsAgo": ago, "queued": len(STATE.jobs)})
        else:
            self._json(403, {"error": "not allowed"})

    def do_POST(self):
        if self.path == "/result" and self._allowed("X-Bridge-Plugin"):
            res = self._body()
            with STATE.cond:
                STATE.results[res.get("id")] = res
                STATE.cond.notify_all()
            self._json(200, {"ok": True})
        elif self.path == "/run" and self._allowed("X-Bridge-Client"):
            req = self._body()
            code = req.get("code")
            if not isinstance(code, str) or not code.strip():
                self._json(400, {"error": "no code"})
                return
            jid = uuid.uuid4().hex[:12]
            timeout = float(req.get("timeout") or 60)
            with STATE.cond:
                STATE.jobs.append({"id": jid, "code": code})
                STATE.cond.notify_all()
                deadline = time.time() + timeout
                while jid not in STATE.results and time.time() < deadline:
                    STATE.cond.wait(timeout=0.5)
                res = STATE.results.pop(jid, None)
                if res is None:
                    # never picked up or never finished: drop it from the queue if it's still there
                    STATE.jobs = deque(j for j in STATE.jobs if j["id"] != jid)
            if res is None:
                self._json(504, {"error": "Studio didn't answer in time. Is the plugin connected (BitLeveling panel > BRIDGE)?"})
            else:
                self._json(200, res)
        else:
            self._json(403, {"error": "not allowed"})


def serve(port):
    httpd = ThreadingHTTPServer(("127.0.0.1", port), Handler)
    print(f"BitLeveling bridge on 127.0.0.1:{port}. In Studio: BitLeveling panel > BRIDGE > Connect. Ctrl+C to stop.")
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        pass


def client(port, method, path, body=None, timeout=90):
    req = urllib.request.Request(f"http://127.0.0.1:{port}{path}", method=method, data=json.dumps(body).encode() if body is not None else None)
    req.add_header("X-Bridge-Client", "1")
    req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            return r.status, json.loads(r.read().decode() or "{}")
    except urllib.error.HTTPError as e:
        try:
            return e.code, json.loads(e.read().decode() or "{}")
        except ValueError:
            return e.code, {}
    except urllib.error.URLError as e:
        sys.exit(f"no bridge on port {port} ({e.reason}): start it with  python3 tools/studio_bridge/bridge.py serve")


IMPORT_CHUNK = """
local M = _G.BitLevelingImport
assert(M, "update the BitLeveling plugin: it has no MeshImport")
_G.BitLevelingImportData = _G.BitLevelingImportData or {}
local cache = _G.BitLevelingImportData["%(kit)s"]
if not cache then
	local res = game:GetService("HttpService"):RequestAsync({ Url = "http://127.0.0.1:%(port)d/data/%(kit)s", Method = "GET", Headers = { ["X-Bridge-Plugin"] = "1" } })
	assert(res.Success, "the bridge didn't send the kit: " .. tostring(res.StatusCode))
	local kitName, entries, order = M.decode(res.Body)
	cache = { kitName = kitName, entries = entries, order = order }
	_G.BitLevelingImportData["%(kit)s"] = cache
end
local r = M.build(game, cache.kitName, cache.entries, { order = cache.order, limit = %(limit)d, upload = %(upload)s, log = print })
local failed = 0
for name, why in r.failed do
	failed += 1
	if failed <= 5 then print("  failed: " .. name .. ": " .. why) end
end
if r.left == 0 then _G.BitLevelingImportData["%(kit)s"] = nil end
return game:GetService("HttpService"):JSONEncode({ made = r.made, skipped = r.skipped, left = r.left, failed = failed })
"""


IMAGES_CHUNK = """
local M = _G.BitLevelingImport
assert(M and M.publishImages, "update the BitLeveling plugin: it can't publish %(what)s")
local H = game:GetService("HttpService")
local function get(path)
	local res = H:RequestAsync({ Url = "http://127.0.0.1:%(port)d" .. path, Method = "GET", Headers = { ["X-Bridge-Plugin"] = "1" } })
	assert(res.Success, "the bridge didn't send " .. path .. ": " .. tostring(res.StatusCode))
	return res
end
local done = H:JSONDecode(%(done)s)
local list = {}
for _, name in H:JSONDecode(get("/%(kind)s").Body).names do
	if not (type(done[name]) == "number" and done[name] > 0) then
		local r = get("/%(kind)s/" .. name)
		table.insert(list, { name = name, src = { w = tonumber(r.Headers["x-width"] or r.Headers["X-Width"]), h = tonumber(r.Headers["x-height"] or r.Headers["X-Height"]), raw = r.Body } })
	end
end
local out = M.publishImages(game, list, { log = print%(extra)s })
for name, why in out.failed do print("  failed: " .. name .. ": " .. why) end
return H:JSONEncode(out.ids)
"""
# the effect textures (tools/vfx/out) and the UI art (tools/ui/art), through one chunk
IMAGE_KINDS = {
    "vfx": {"kind": "vfx", "what": "textures", "extra": ""},
    "ui": {"kind": "ui", "what": "UI art", "extra": ', prefix = "BitLeveling UI ", description = "BitLeveling UI art piece (tools/ui/art)", what = "UI art"'},
}


def images_chunk(which, port, done):
    return IMAGES_CHUNK % dict(IMAGE_KINDS[which], port=port, done=json.dumps(json.dumps(done)))


def run_vfx(port):
    sys.path.insert(0, os.path.join(ROOT, "tools", "vfx"))
    import upload_textures as up
    src = up.read_assets()
    done = {}
    for name in up.table_names(src):
        m = __import__("re").search(rf"\n\t\t{name} = (\d+),", src)
        if m and int(m.group(1)) > 0:
            done[name] = int(m.group(1))
    print("== the effect textures")
    code = images_chunk("vfx", port, done)
    status, res = client(port, "POST", "/run", {"code": code, "timeout": 900}, timeout=910)
    for line in res.get("output") or []:
        print(line)
    if status != 200 or not res.get("ok"):
        sys.exit("ERROR: " + str(res.get("error")))
    ids = json.loads((res.get("returns") or ["{}"])[0])
    for name, image_id in sorted(ids.items()):
        up.write_texture(name, image_id)
    print(f"wrote {len(ids)} texture ids into {up.ASSETS_LUAU}: commit it")


def run_ui(port):
    art = uiart()
    man = art.load_manifest(UI_ART)
    files = ui_files()
    done = {n: int(p.get("id") or 0) for n, p in man["pieces"].items() if int(p.get("id") or 0) > 0}
    todo = sorted(n for n in files if n not in done)
    print(f"== the UI art: {len(todo)} piece(s) to publish" + (f" ({', '.join(todo)})" if todo else ""))
    if not todo:
        print("nothing to do: every piece with a PNG has an id (cut new ones with tools/ui/art/uiart.py split)")
        return
    status, res = client(port, "POST", "/run", {"code": images_chunk("ui", port, done), "timeout": 900}, timeout=910)
    for line in res.get("output") or []:
        print(line)
    if status != 200 or not res.get("ok"):
        sys.exit("ERROR: " + str(res.get("error")))
    ids = {n: int(v) for n, v in json.loads((res.get("returns") or ["{}"])[0]).items() if n in man["pieces"] and int(v) > 0}
    art.set_ids(UI_ART, art.LUAU, ids)
    print(f"wrote {len(ids)} UI art id(s) into tools/ui/art/manifest.json and {os.path.relpath(art.LUAU, ROOT)}: commit both")


def standalone(port, what, limit, upload):
    """One chunk of Luau that needs no plugin: MeshImport itself, then one round of the import.
    For Studio's Command Bar, or an AI tool's "run code" in Studio (with `serve` running here)."""
    lib = open(os.path.join(ROOT, "src", "plugin", "Lib", "MeshImport.luau")).read()
    lib = lib.rstrip()
    assert lib.endswith("return MeshImport")
    head = "_G.BitLevelingImport = _G.BitLevelingImport or (function()\n" + lib + "\nend)()\n"
    if what in IMAGE_KINDS:
        # (the UI art: pieces that already have an id aren't published again)
        done = {}
        if what == "ui":
            done = {n: int(p.get("id") or 0) for n, p in uiart().load_manifest(UI_ART)["pieces"].items() if int(p.get("id") or 0) > 0}
        body = images_chunk(what, port, done)
    else:
        body = IMPORT_CHUNK % {"kit": what, "port": port, "limit": limit, "upload": "true" if upload else "false"}
    return head + body


def run_import(port, kits, upload, limit):
    for kit in kits:
        if not (os.path.isfile(DATA[kit]) or os.path.isfile(DATA[kit] + ".gz")):
            sys.exit(f"{DATA[kit]} isn't there: make it with tools/blender first")
        print(f"== the {kit} kit")
        while True:
            code = IMPORT_CHUNK % {"kit": kit, "port": port, "limit": limit, "upload": "true" if upload else "false"}
            status, res = client(port, "POST", "/run", {"code": code, "timeout": 900}, timeout=910)
            for line in res.get("output") or []:
                print(line)
            if status != 200 or not res.get("ok"):
                sys.exit("ERROR: " + str(res.get("error")))
            got = json.loads((res.get("returns") or ["{}"])[0])
            if got.get("left", 0) == 0:
                break
    if upload:
        status, res = client(port, "POST", "/run", {"code": "return _G.BitLevelingImport.idsSource(game)", "timeout": 60})
        src = (res.get("returns") or [None])[0]
        if status == 200 and res.get("ok") and src:
            out = os.path.join(ROOT, "src", "shared", "Hunter", "MeshIds.luau")
            with open(out, "w") as f:
                f.write(src)
            print(f"wrote {out}: commit it, and a place built from the repo loads these meshes at start")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--port", type=int, default=int(os.environ.get("BITLEVELING_BRIDGE_PORT", PORT)))
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("serve")
    sub.add_parser("status")
    r = sub.add_parser("run")
    r.add_argument("code", nargs="?")
    r.add_argument("--file")
    r.add_argument("--timeout", type=float, default=60)
    r.add_argument("--json", action="store_true", help="print the raw result")
    im = sub.add_parser("import")
    im.add_argument("kit", choices=["kit", "world", "vfx", "ui", "all"])
    im.add_argument("--preview", action="store_true", help="build for this Studio session only, don't publish")
    im.add_argument("--batch", type=int, default=40, help="meshes per round trip")
    ch = sub.add_parser("chunk", help="print a self-contained import chunk (Command Bar, an AI tool's run code)")
    ch.add_argument("kit", choices=["kit", "world", "vfx", "ui"])
    ch.add_argument("--preview", action="store_true")
    ch.add_argument("--batch", type=int, default=40)
    args = ap.parse_args()
    if args.cmd == "chunk":
        print(standalone(args.port, args.kit, args.batch, not args.preview))
        return
    if args.cmd == "serve":
        serve(args.port)
    elif args.cmd == "import":
        if args.kit not in ("vfx", "ui"):
            run_import(args.port, ["kit", "world"] if args.kit == "all" else [args.kit], not args.preview, args.batch)
        if args.kit in ("vfx", "all") and not args.preview:
            run_vfx(args.port)
        if args.kit in ("ui", "all") and not args.preview:
            run_ui(args.port)
    elif args.cmd == "status":
        print(json.dumps(client(args.port, "GET", "/status")[1], indent=1))
    else:
        code = open(args.file).read() if args.file else args.code
        if not code:
            sys.exit("give some Luau, or --file")
        status, res = client(args.port, "POST", "/run", {"code": code, "timeout": args.timeout}, timeout=args.timeout + 10)
        if args.json:
            print(json.dumps(res, indent=1))
        else:
            for line in res.get("output") or []:
                print(line)
            if res.get("returns"):
                print("=> " + ", ".join(res["returns"]))
            if res.get("error"):
                print("ERROR: " + str(res["error"]), file=sys.stderr)
        sys.exit(0 if status == 200 and res.get("ok") else 1)


if __name__ == "__main__":
    main()
