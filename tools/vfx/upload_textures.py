#!/usr/bin/env python3
"""
UPLOAD THE COMBAT EFFECT TEXTURES TO ROBLOX (Open Cloud Assets API), then point the game at them.

    python3 tools/vfx/make_textures.py                                 # draw them first
    python3 tools/vfx/upload_textures.py --user <your Roblox user id>  # or --group <group id>
    python3 tools/vfx/upload_textures.py --user 123 ring smoke          # only these
    python3 tools/vfx/upload_textures.py --user 123 --dry-run           # show the requests only
    python3 tools/vfx/upload_textures.py --resolve                      # retry image ids of decals
    python3 tools/vfx/upload_textures.py --set ring=123456 smoke=789    # write ids you got elsewhere
                                                                        # (Studio's Asset Manager)

Needs an Open Cloud API key with the Assets API's read and write permissions (create.roblox.com
> Open Cloud > API Keys, for your account or the group that owns the game) in ROBLOX_API_KEY.
(In a cloud session whose network proxy adds the key to requests for apis.roblox.com, any
placeholder works.) Only the standard library is used.

DECAL OR IMAGE. Open Cloud takes an image as assetType "Decal" and answers with the id of the
DECAL it made. A ParticleEmitter's, Beam's or Decal's Texture set from a script must be the id of
the IMAGE inside that decal (Studio converts a decal id when you paste it into a property; a
running game doesn't). So for each upload this script:
  1. waits for the operation and takes the decal's asset id from its response;
  2. downloads the decal itself with the Asset Delivery API
     (GET apis.roblox.com/asset-delivery-api/v1/assetId/<decal id> -> { location } -> the file,
     which is a small XML/binary model of a Decal whose Texture is ".../asset/?id=<IMAGE id>")
     and reads the image id out of it;
  3. writes the image id into src/shared/Hunter/VfxAssets.luau `textures`, and the decal id into
     `decals` (for the record). If the image id can't be worked out (the key lacks the
     legacy-asset read scope, or Roblox is still moderating the image), the texture's id stays 0
     (the game keeps its built-in fallback), the decal id is kept, and `--resolve` tries again later.
It never guesses (an image id is often, but not always, the decal id minus one).
"""

import argparse, gzip, json, os, re, sys, time, uuid
import urllib.request, urllib.error

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(HERE, "out")
ASSETS_LUAU = os.path.join(ROOT, "src", "shared", "Hunter", "VfxAssets.luau")
API = "https://apis.roblox.com/assets/v1"
DELIVERY = "https://apis.roblox.com/asset-delivery-api/v1/assetId"


def multipart(fields, files):
    boundary = "----bitleveling" + uuid.uuid4().hex
    body = bytearray()
    for name, value in fields.items():
        body += f"--{boundary}\r\nContent-Disposition: form-data; name=\"{name}\"\r\n\r\n".encode()
        body += value.encode() + b"\r\n"
    for name, (filename, content, ctype) in files.items():
        body += f"--{boundary}\r\nContent-Disposition: form-data; name=\"{name}\"; filename=\"{filename}\"\r\nContent-Type: {ctype}\r\n\r\n".encode()
        body += content + b"\r\n"
    body += f"--{boundary}--\r\n".encode()
    return bytes(body), f"multipart/form-data; boundary={boundary}"


def request(method, url, key=None, body=None, ctype=None, raw=False):
    req = urllib.request.Request(url, data=body, method=method)
    if key:
        req.add_header("x-api-key", key)
    if ctype:
        req.add_header("Content-Type", ctype)
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            data = r.read()
            if raw:
                return r.status, data
            return r.status, json.loads(data.decode() or "{}")
    except urllib.error.HTTPError as e:
        text = e.read()
        if raw:
            return e.code, text
        try:
            return e.code, json.loads(text.decode(errors="replace"))
        except ValueError:
            return e.code, {"message": text[:400].decode(errors="replace")}


# ── VfxAssets.luau ──
def read_assets():
    return open(ASSETS_LUAU).read()


def table_names(src):
    block = re.search(r"textures = \{(.*?)\n\t\}", src, re.S)
    return re.findall(r"\n\t\t([a-z_0-9]+) = \d+,", block.group(1)) if block else []


def write_texture(name, image_id):
    src = read_assets()
    new, n = re.subn(rf"(\n\t\t{name} = )\d+,", rf"\g<1>{int(image_id)},", src, count=1)
    if n == 0:
        print(f"  ! {name} isn't in VfxAssets.textures; add it there first")
        return
    open(ASSETS_LUAU, "w").write(new)


def read_decals(src):
    block = re.search(r"decals = \{(.*?)\}", src, re.S)
    return dict((k, int(v)) for k, v in re.findall(r"([a-z_0-9]+) = (\d+)", block.group(1))) if block else {}


def write_decal(name, decal_id):
    src = read_assets()
    decals = read_decals(src)
    decals[name] = int(decal_id)
    body = "".join(f"\n\t\t{k} = {v}," for k, v in sorted(decals.items()))
    new = re.sub(r"decals = \{.*?\}", "decals = {" + body + ("\n\t}" if body else "}"), src, count=1, flags=re.S)
    open(ASSETS_LUAU, "w").write(new)


# ── the image inside a decal ──
def image_of_decal(decal_id, key):
    status, res = request("GET", f"{DELIVERY}/{decal_id}", key)
    if status >= 300 or not isinstance(res, dict) or not res.get("location"):
        return None, f"asset delivery said {status}: {res}"
    status, data = request("GET", res["location"], raw=True)
    if status >= 300:
        return None, f"downloading the decal failed ({status})"
    if data[:2] == b"\x1f\x8b":
        data = gzip.decompress(data)
    text = data.decode("latin-1")
    ids = re.findall(r"(?:asset/?\?id=|rbxassetid://)(\d+)", text)
    ids = [i for i in ids if int(i) != int(decal_id)]
    if not ids:
        return None, "the decal's file names no image"
    return int(ids[0]), None


def upload(name, path, creator, key, dry):
    req = {
        "assetType": "Decal",
        "displayName": f"BitLeveling VFX {name}",
        "description": f"Combat effect texture '{name}' (tools/vfx/make_textures.py).",
        "creationContext": {"creator": creator},
    }
    content = open(path, "rb").read()
    print(f"POST {API}/assets  {name}.png ({len(content) // 1024} KB)")
    if dry:
        print("  request:", json.dumps(req))
        return None
    body, ctype = multipart({"request": json.dumps(req)}, {"fileContent": (name + ".png", content, "image/png")})
    status, res = request("POST", f"{API}/assets", key, body, ctype)
    if status >= 300:
        print(f"  ! refused ({status}): {res}")
        return None
    op = res.get("path") or res.get("operationId")
    asset_id = (res.get("response") or {}).get("assetId")
    for _ in range(60):
        if asset_id or res.get("done"):
            asset_id = asset_id or (res.get("response") or {}).get("assetId")
            break
        time.sleep(2)
        p = op if op and op.startswith("operations/") else f"operations/{op}"
        status, res = request("GET", f"{API}/{p}", key)
        if status >= 300:
            print(f"  ! checking the upload failed ({status}): {res}")
            return None
    if not asset_id:
        print(f"  ! not processed in time; last answer: {res}")
    return asset_id


def resolve(name, decal_id, key):
    for attempt in range(5):
        image_id, why = image_of_decal(decal_id, key)
        if image_id:
            write_texture(name, image_id)
            print(f"  {name}: decal {decal_id} -> image {image_id}")
            return True
        time.sleep(3 + attempt * 3)
    print(f"  ! {name}: decal {decal_id}, image id not found yet ({why}); run --resolve later, or paste")
    print(f"    rbxassetid://{decal_id} into an ImageLabel's Image in Studio and --set {name}=<the id it becomes>")
    return False


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    who = ap.add_mutually_exclusive_group()
    who.add_argument("--user", type=int, help="your Roblox user id (the owner)")
    who.add_argument("--group", type=int, help="a group id (the owner)")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--resolve", action="store_true", help="work out the image ids of decals already uploaded")
    ap.add_argument("--set", nargs="+", metavar="NAME=ID", help="write image ids by hand")
    ap.add_argument("--force", action="store_true", help="upload again even if an id is filled in")
    ap.add_argument("names", nargs="*")
    args = ap.parse_args()

    src = read_assets()
    known = table_names(src)
    if args.set:
        for item in args.set:
            name, _, value = item.partition("=")
            if name not in known or not value.isdigit():
                sys.exit(f"--set takes NAME=ID with a name from VfxAssets.textures: {item}")
            write_texture(name, int(value))
            print(f"  {name} = {value}")
        return
    key = os.environ.get("ROBLOX_API_KEY") or ""
    if not key and not args.dry_run:
        sys.exit("set ROBLOX_API_KEY to an Open Cloud API key with Assets read/write permission")
    if args.resolve:
        for name, decal in read_decals(src).items():
            if not args.names or name in args.names:
                resolve(name, decal, key)
        return
    if not (args.user or args.group):
        sys.exit("say who owns the textures: --user <id> or --group <id>")
    creator = {"userId": str(args.user)} if args.user else {"groupId": str(args.group)}
    names = args.names or known
    filled = dict(re.findall(r"\n\t\t([a-z_0-9]+) = (\d+),", src))
    for name in names:
        path = os.path.join(OUT, name + ".png")
        if not os.path.exists(path):
            print(f"  ! {path} is missing: run tools/vfx/make_textures.py")
            continue
        if not args.force and int(filled.get(name, "0")) != 0:
            print(f"  {name}: already {filled[name]} (--force to upload again)")
            continue
        decal = upload(name, path, creator, key, args.dry_run)
        if decal:
            write_decal(name, decal)
            resolve(name, decal, key)


if __name__ == "__main__":
    main()
