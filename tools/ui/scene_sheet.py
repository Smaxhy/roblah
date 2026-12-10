#!/usr/bin/env python3
"""
A CONTACT SHEET OF THE CARD BANNERS (tools/ui/card_scenes.luau): every <id>.png in a folder,
two across, each with its scene id and the note its dump carries (how many cards, the card).

    python3 tools/ui/scene_sheet.py DIR [out.png] [--cols 2] [--only a,b,c]
"""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont


def font(size, bold=False):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",):
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def main():
    args = [a for a in sys.argv[1:]]
    cols = 2
    only = None
    if "--cols" in args:
        i = args.index("--cols")
        cols = int(args[i + 1])
        del args[i:i + 2]
    if "--only" in args:
        i = args.index("--only")
        only = args[i + 1].split(",")
        del args[i:i + 2]
    folder = args[0]
    out = args[1] if len(args) > 1 else os.path.join(folder, "sheet.png")
    names = []
    for f in os.listdir(folder):
        if f.endswith(".png") and f != os.path.basename(out) and not f.startswith("sheet"):
            names.append(f[:-4])
    order = {}
    notes = {}
    for n in names:
        j = os.path.join(folder, n + ".json")
        note, cards = "", 0
        if os.path.exists(j):
            try:
                doc = json.load(open(j))
                note = doc.get("note") or ""
                cards = int(note.split("(")[1].split(" ")[0]) if "(" in note else 0
            except Exception:
                pass
        notes[n] = note
        order[n] = cards
    if only:
        names = [n for n in only if n in names]
    else:
        names.sort(key=lambda n: (-order[n], n))
    if not names:
        print("no pictures in", folder)
        return
    first = Image.open(os.path.join(folder, names[0] + ".png"))
    w, h = first.size
    label = 22
    pad = 8
    rows = (len(names) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * (w + pad) + pad, rows * (h + label + pad) + pad), (18, 20, 26))
    d = ImageDraw.Draw(sheet)
    f1, f2 = font(13, True), font(11)
    for i, n in enumerate(names):
        x = pad + (i % cols) * (w + pad)
        y = pad + (i // cols) * (h + label + pad)
        img = Image.open(os.path.join(folder, n + ".png")).convert("RGB")
        if img.size != (w, h):
            img = img.resize((w, h))
        sheet.paste(img, (x, y + label))
        d.text((x + 2, y + 3), n, font=f1, fill=(240, 220, 160))
        note = notes[n]
        if note:
            tw = d.textlength(n, font=f1)
            d.text((x + 12 + tw, y + 5), note[:90], font=f2, fill=(170, 176, 190))
    sheet.save(out)
    print(out, sheet.size)


if __name__ == "__main__":
    main()
