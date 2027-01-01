"""A film's sound for its video: python3 tools/films/sound.py SixWings|Volcano|System|SystemEnd|Inherit OUT.wav

The beats are the film's own (client/Films/NAME: Film.beats), what sounds on each is what the game plays there
(client/Films/Sound). The recordings are Roblox's and can't be had here, so tools/ingame/synth makes a stand-in
for every name, and the music. For the video alone: in the game the film has the game's sounds."""
import json
import os
import re
import sys
import tempfile
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get("SYNTH", os.path.join(HERE, "..", "ingame")))
import synth  # noqa: E402

FILMS = os.path.join(HERE, "..", "..", "src", "client", "Films")
SONG = {
    "SixWings": {"bpm": 150, "hit": 12.6, "end": 16.75, "parts": [{"t": 0, "level": 0}, {"t": 1.4, "level": 1}, {"t": 4.15, "level": 2}, {"t": 11.4, "level": 1}, {"t": 12.6, "level": 3}]},
    "Volcano": {"bpm": 132, "hit": 8.5, "end": 12.5, "parts": [{"t": 0, "level": 0}, {"t": 2, "level": 1}, {"t": 5, "level": 2}, {"t": 7.5, "level": 0}, {"t": 8.5, "level": 3}]},
    "System": {"bpm": 120, "hit": 25.6, "end": 30, "parts": [{"t": 0, "level": 0}, {"t": 8.5, "level": 1}, {"t": 13.5, "level": 2}, {"t": 15, "level": 1}, {"t": 19, "level": 2}, {"t": 22, "level": 0}, {"t": 25.6, "level": 3}]},
    "SystemEnd": {"bpm": 80, "hit": 7, "end": 9, "parts": [{"t": 0, "level": 0}, {"t": 7, "level": 1}, {"t": 8.5, "level": 0}]},
    "Inherit": {"bpm": 96, "hit": 6.3, "end": 13, "parts": [{"t": 0, "level": 0}, {"t": 2.6, "level": 1}, {"t": 6.3, "level": 2}, {"t": 12.1, "level": 3}]},
}
# what lies under it all the way: name, from, to, how loud, how fast
BED = {
    "SixWings": [("wind.night", 0, 18.5, .35, 1)],
    "Volcano": [("water.flow", 0, 5, .45, .9), ("earth.rumble", 2.6, 7.4, .5, .8), ("wind.night", 5, 12.6, .5, .8), ("earth.rumble", 8.5, 12.6, .9, .7), ("water.flow", 13, 15.5, .5, .9)],
    "System": [("wind.night", 0, 14, .3, .7), ("earth.rumble", 8, 14, .35, .6), ("wind.big", 14, 16.2, .8, .9), ("wind.night", 16, 30, .4, .75), ("earth.rumble", 25, 30, .5, .7)],
    "SystemEnd": [("wind.night", 0, 10, .35, .7), ("earth.rumble", 2, 5, .6, .7)],
    "Inherit": [("wind.night", 0, 14, .3, .7), ("earth.rumble", 2.6, 6.3, .4, .6)],
}


def read(path):
    return re.sub(r"--[^\n]*", "", open(os.path.join(FILMS, path), encoding="utf-8").read())


def clear(path):
    """most of these beats are booms: less of the deepest, more of what a phone or a laptop can play"""
    with wave.open(path) as w:
        x = np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, 2).T / 32768
    f = np.maximum(np.fft.rfftfreq(x.shape[1], 1 / synth.SR), 10)
    db = np.interp(np.log2(f), np.log2([10, 30, 60, 110, 220, 450, 900, 2500, 6000, 12000, 24000]), [-24, -11, -8.5, -6, -1, 2, 4.5, 5.5, 4, 1, -4])
    x = np.array([np.fft.irfft(np.fft.rfft(c) * 10 ** (db / 20), x.shape[1]) for c in x])
    for _ in range(4):
        x = synth.limit(x * 10 ** ((-16 - synth.lufs(x)) / 20))
    with wave.open(path, "wb") as w:
        w.setnchannels(2), w.setsampwidth(2), w.setframerate(synth.SR)
        w.writeframes((np.clip(x.T, -1, 1) * 32767).astype("<i2").tobytes())
    print(f"and clearer: {synth.lufs(x):.1f} LUFS")


def hold(path, gaps):
    """where everything stops (Sound.HOLD): for so long nothing is heard at all"""
    with wave.open(path) as w:
        x = np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, 2).astype(float)
    t = np.arange(len(x)) / synth.SR
    for a, b in gaps:
        x *= np.interp(t, [a, a + .05, b - .02, b], [1, 0, 0, 1])[:, None]
    with wave.open(path, "wb") as w:
        w.setnchannels(2), w.setsampwidth(2), w.setframerate(synth.SR)
        w.writeframes(x.astype("<i2").tobytes())


def main(name, out):
    film = read(name + "/init.luau")
    length = float(re.search(r"LENGTH\s*=\s*([\d.]+)", film)[1])
    beats = [(float(t), b) for t, b in re.findall(r'\{ ([\d.]+), "(\w+)" \}', film[film.index("Film.beats"):film.index("\n}", film.index("Film.beats"))])]
    table = read("Sound.luau")
    table = table[table.index(name.lower() + " = {"):]
    table = table[:table.index("\n\t},")]
    of = {}
    for b, row in re.findall(r"\n\t\t(\w+) = \{ (.*) \},", table):
        of[b] = [(s, float(v), float(p), float(w or 0)) for s, v, p, w in re.findall(r'\{ "([\w.]+)", ([\d.]+), ([\d.]+)(?:, ([\d.]+))? \}', row)]
    sounds = []
    for t, b in beats:
        if b not in of:
            sys.exit(f"no sound for the beat {b}")
        for s, v, p, later in of[b]:
            sounds.append({"name": s, "t": t + later, "vol": [[t, v]], "speed": p, "looped": False})
    for s, a, z, v, p in BED[name]:
        sounds.append({"name": s, "t": a, "stop": z, "vol": [[a, 0], [a + .5, v], [z - .5, v], [z, 0]], "speed": p, "looped": True})
    with tempfile.TemporaryDirectory() as d:
        json.dump({"fps": 24, "seconds": length, "sounds": sounds, "music": SONG[name], "hall": 2.8}, open(d + "/head.json", "w"))
        with open(d + "/fx.jsonl", "w") as f:
            f.write((json.dumps({"cam": [0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1]}) + "\n") * int(length * 24 + 1))
        synth.main(d, out)
    clear(out)
    holds = re.search(r"Sound.HOLD = \{(.*?)\n\}", read("Sound.luau"), re.S)
    row = holds and re.search(r"\b" + name.lower() + r" = \{(.*?)\}", holds[1])
    if row:
        at = {b: t for t, b in beats}
        hold(out, [(at[b] + .1, at[b] + float(s)) for b, s in re.findall(r"(\w+) = ([\d.]+)", row[1])])


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
