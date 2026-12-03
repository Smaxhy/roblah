"""Strings a folder of frame PNGs (tools/ui/render_frames.js) into an animated GIF.

    python3 tools/ui/frames_gif.py <dir> <out.gif> [--fps 20] [--width 860] [--crop x,y,w,h]
                                   [--hold-last 1.2]

Needs Pillow. --crop is in the frames' own pixels, before scaling to --width.
"""
import argparse
import os
import sys

from PIL import Image


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("dir")
    ap.add_argument("out")
    ap.add_argument("--fps", type=float, default=20)
    ap.add_argument("--width", type=int, default=860)
    ap.add_argument("--crop", default=None)
    ap.add_argument("--hold-last", type=float, default=1.2)
    a = ap.parse_args()
    files = sorted(f for f in os.listdir(a.dir) if f.endswith(".png"))
    if not files:
        print("no frames in " + a.dir)
        return 1
    crop = tuple(int(v) for v in a.crop.split(",")) if a.crop else None
    frames = []
    for f in files:
        im = Image.open(os.path.join(a.dir, f)).convert("RGB")
        if crop:
            x, y, w, h = crop
            im = im.crop((x, y, x + w, y + h))
        if a.width and im.width != a.width:
            im = im.resize((a.width, round(im.height * a.width / im.width)), Image.LANCZOS)
        frames.append(im)
    # one palette for the whole film, so the colors don't flicker from frame to frame
    sheet = Image.new("RGB", (frames[0].width, frames[0].height * min(len(frames), 6)))
    step = max(1, len(frames) // 6)
    for i in range(min(len(frames), 6)):
        sheet.paste(frames[min(i * step, len(frames) - 1)], (0, i * frames[0].height))
    palette = sheet.quantize(colors=255, method=Image.MEDIANCUT)
    out = [f.quantize(palette=palette, dither=Image.FLOYDSTEINBERG) for f in frames]
    ms = round(1000 / a.fps)
    durations = [ms] * len(out)
    durations[-1] = int(a.hold_last * 1000)
    out[0].save(a.out, save_all=True, append_images=out[1:], duration=durations, loop=0, optimize=True, disposal=1)
    print(f"{a.out}: {len(out)} frames, {os.path.getsize(a.out) // 1024} KB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
