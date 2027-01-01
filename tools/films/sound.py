"""A film's sound for its video: python3 tools/films/sound.py SixWings|Volcano|System|SystemEnd|Inherit|Bridge OUT.wav

The beats are the film's own (client/Films/NAME: Film.beats), what sounds on each is what the game plays there
(client/Films/Sound, and the cinema's: client/Films/Score, whose cues are spelled out in client/FilmBank). The recordings are Roblox's and can't be had here, so tools/ingame/synth makes a stand-in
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
    "Bridge": {"bpm": 144, "hit": 4.24, "end": 6.9, "parts": [{"t": 0, "level": 0}, {"t": 1.02, "level": 1}, {"t": 2.2, "level": 2}, {"t": 3.86, "level": 0}, {"t": 4.24, "level": 3}, {"t": 6.3, "level": 3}]},
}
# what lies under it all the way: name, from, to, how loud, how fast
BED = {
    "SixWings": [("wind.night", 0, 18.5, .35, 1)],
    "Volcano": [("water.flow", 0, 5, .45, .9), ("earth.rumble", 2.6, 7.4, .5, .8), ("wind.night", 5, 12.6, .5, .8), ("earth.rumble", 8.5, 12.6, .9, .7), ("water.flow", 13, 15.5, .5, .9)],
    "System": [("wind.night", 0, 14, .3, .7), ("earth.rumble", 8, 14, .35, .6), ("wind.big", 14, 16.2, .8, .9), ("wind.night", 16, 30, .4, .75), ("earth.rumble", 25, 30, .5, .7)],
    "SystemEnd": [("wind.night", 0, 10, .35, .7), ("earth.rumble", 2, 5, .6, .7)],
    "Inherit": [("wind.night", 0, 14, .3, .7), ("earth.rumble", 2.6, 6.3, .4, .6)],
    "Bridge": [("wind.night", 0, 5.6, .4, .9), ("water.flow", 0, 2, .25, .8), ("earth.rumble", 1, 4, .6, .8), ("wind.big", 5.4, 6.5, .9, 1)],
}


# (an ordinary sound the cinema now says better: a little lower, so that each blow has one voice)
UNDER_IT = .62
SIDE = 26 # (client/MovieSfx: how far left and right of the lens)
NUM = r"(-?[\d.]+)"


def score(name, beats, length):
    """client/Films/Score, as synth takes it"""
    text = read("Score.luau")
    bank = re.sub(r"--[^\n]*", "", open(os.path.join(FILMS, "..", "FilmBank.luau"), encoding="utf-8").read())
    cues = {c: [(s, float(v), float(p), float(d or 0)) for s, v, p, d in re.findall(r'\{ "([\w.]+)", ' + NUM + ", " + NUM + "(?:, " + NUM + r")? \}", body)]
            for c, body in re.findall(r'\nC\("([\w.]+)", \{(.*?)\}\)(?=\n)', bank, re.S)}
    vol = {s: float(v) for s, v in re.findall(r'\nS\("([\w.]+)", \{ vol = ([\d.]+)', bank)}

    def part(what):
        t = text[text.index("Score." + what + " = {"):]
        t = t[:t.index("\n}")]
        # (on one line, or over several)
        m = re.search(r"\n\t" + name.lower() + r" = \{([^\n]+)\},?(?=\n|$)", t) or re.search(r"\n\t" + name.lower() + r" = \{\n(.*?)\n\t\}", t, re.S)
        return m[1] if m else ""

    out = []

    def add(s, t, v, p, side=0.):
        for s2, v2, p2, d2 in cues.get(s, [(s, 1, 1, 0)]):
            if s2 not in vol:
                sys.exit(f"{s2} is in no bank")
            row = {"name": s2, "t": t + d2, "vol": [[t, v * v2 * vol[s2]]], "speed": p * p2, "looped": False}
            if side:
                row.update(at=[[t, side * SIDE, 4, -SIDE * .6]], min=50, max=900)
            out.append(row)

    at = {"start": 0., **{b: t for t, b in beats}}
    for b, row in re.findall(r"(\w+) = \{ (\{ \".*?\}) \}", part("OF")):
        if b not in at:
            sys.exit(f"the score has a beat {b} that the film hasn't")
        for t, bb in beats:
            if bb == b:
                for s, v, p, later, side in re.findall(r'\{ "([\w.]+)", ' + NUM + ", " + NUM + "(?:, " + NUM + ")?(?:, " + NUM + r")? \}", row):
                    add(s, t + float(later or 0), float(v), float(p), float(side or 0))
    for t, s, v, p, side in re.findall(r"\{ " + NUM + r', "([\w.]+)", ' + NUM + ", " + NUM + "(?:, " + NUM + r")? \}", part("AT")):
        if s == "breath":
            continue
        add(s, float(t), float(v), float(p), float(side or 0))
    for b, secs, s, v in re.findall(r"(\w+) = \{ " + NUM + r', "([\w.]+)", ' + NUM + r" \}", part("RISE")):
        out.append({"name": s, "t": at[b], "stop": at[b] + float(secs), "vol": [[at[b], float(v) * vol[s]]], "speed": 1, "looped": False, "from": max(.02, synth.LONG - float(secs))})
    beds = sorted((at[b], re.findall(r'\{ "([\w.]+)", ' + NUM + ", " + NUM + r" \}", row)) for b, row in re.findall(r"(\w+) = \{ (\{ \".*?\}) \}", part("UNDER")))
    for i, (t, rows) in enumerate(beds):
        end = beds[i + 1][0] + .5 if i + 1 < len(beds) else length
        for s, v, p in rows:
            v = float(v) * vol[s] * .8
            out.append({"name": s, "t": t, "stop": end, "vol": [[t, 0], [t + .5, v], [max(t + .6, end - .5), v], [end, 0]], "speed": float(p), "looped": True})
    # quiet, then the blow: what still rings of a kind sinks when the next of it speaks (client/MovieSfx: KIND)
    mix = open(os.path.join(FILMS, "..", "MovieSfx.luau"), encoding="utf-8").read()
    kinds = [(k, float(a), float(to), float(f)) for k, a, to, f in re.findall(r'\{ "(film\.\w+)", ' + ", ".join([NUM] * 4)[:-len(NUM) - 2] + r" \}", mix[mix.index("local KIND"):mix.index("local BRASS")])]
    brass, weight = ("film.braam", "film.horn", "film.hits"), ("film.boom", "film.slam", "film.hit", "film.sonic", "film.tear")

    def kind(s):
        return next((k for k in kinds if s.startswith(k[0])), None)

    out.sort(key=lambda s: s["t"])
    for i, e in enumerate(out):
        k = kind(e["name"])
        if e["looped"] or not k or e.get("stop"):
            continue
        for o in out[:i]:
            q = kind(o["name"])
            if o["looped"] or not q or o.get("stop"):
                continue
            age, now = e["t"] - o["t"], o["vol"][-1][1]
            full = o["vol"][0][1]
            same = q == k or (k[0] in brass and q[0] in brass) or (k[0] in weight and q[0] in weight)
            to, fade = (k[2], k[3]) if same and age >= k[1] else ((.25, .25) if k[0] in brass and age >= .5 else (1, 0))
            if full * to < now - 1e-6:
                o["vol"] += [[max(e["t"], o["vol"][-1][0] + 1e-3), now], [e["t"] + fade + 2e-3, full * to]]
    return out


def casting():
    """what a scene plays for a chime, a sparkle, a beep: { sound: (film sound, level, pitch, seconds) or None }"""
    bank = re.sub(r"--[^\n]*", "", open(os.path.join(FILMS, "..", "FilmBank.luau"), encoding="utf-8").read())
    table = bank[bank.index("local VOICES"):]
    row = r'\{ "([\w.]+)", ' + ", ".join([NUM] * 3) + r" \}"
    short = {}
    for names, body in re.findall(r"local ([\w, ]+?) = (.*)", table):
        for n, r in zip(names.split(","), re.findall(row, body)):
            short[n.strip()] = (r[0], float(r[1]), float(r[2]), float(r[3]))
    out = {s: None if b == "false" else short[b] for s, b in re.findall(r'\["([\w.]+)"\] = (\w+),', table[:table.index("loop = {")])}
    out.update({s: (a, float(b), float(c), float(d)) for s, a, b, c, d in re.findall(r'\["([\w.]+)"\] = ' + row, table[:table.index("loop = {")])})
    return out, {s: float(v) for s, v in re.findall(r'\nS\("([\w.]+)", \{ vol = ([\d.]+)', bank)}


def breaths(name):
    text = read("Score.luau")
    text = text[text.index("Score.AT = {"):]
    row = re.search(r"\n\t" + name.lower() + r" = \{(.*?)(?=\n\t\w+ = \{|\n\})", text, re.S)
    return [(float(t), float(t) + float(s)) for t, s in re.findall(r"\{ " + NUM + r', "breath", ' + NUM, row[1] if row else "")]


def read(path):
    return re.sub(r"--[^\n]*", "", open(os.path.join(FILMS, path), encoding="utf-8").read())


def clear(path):
    """only what no speaker plays is taken out, and a little of what a laptop can play put in"""
    with wave.open(path) as w:
        x = np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, 2).T / 32768
    f = np.maximum(np.fft.rfftfreq(x.shape[1], 1 / synth.SR), 10)
    db = np.interp(np.log2(f), np.log2([10, 30, 60, 110, 220, 450, 900, 2500, 6000, 12000, 24000]), [-24, -4, -1, -1, 0, .5, 1, 1, .5, 0, -3])
    x = np.array([np.fft.irfft(np.fft.rfft(c) * 10 ** (db / 20), x.shape[1]) for c in x])
    # (a film, not a wall: its blows stand out of it)
    for _ in range(2):
        x = synth.limit(x * 10 ** ((-18.5 - synth.lufs(x)) / 20))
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
    film = read(name + ("/Plan.luau" if name == "Bridge" else "/init.luau"))
    length = float(re.search(r"LENGTH\s*=\s*([\d.]+)", film)[1])
    if name == "Bridge": # (its beats are its plan's own times, by their names)
        at = film[film.index("Plan.T = {"):]
        beats = sorted((float(t), b) for b, t in re.findall(r"(\w+) = ([\d.]+)", at[:at.index("\n}")]))
    else:
        beats = [(float(t), b) for t, b in re.findall(r'\{ ([\d.]+), "(\w+)" \}', film[film.index("Film.beats"):film.index("\n}", film.index("Film.beats"))])]
    table = read("Sound.luau")
    table = table[table.index(name.lower() + " = {"):]
    table = table[:table.index("\n\t},")]
    of = {}
    for b, row in re.findall(r"\n\t\t(\w+) = \{ (.*) \},", table):
        of[b] = [(s, float(v), float(p), float(w or 0)) for s, v, p, w in re.findall(r'\{ "([\w.]+)", ([\d.]+), ([\d.]+)(?:, ([\d.]+))? \}', row)]
    sounds, said = [], {}
    cast, vol = casting()
    for t, b in beats:
        if b not in of and name == "Bridge":
            continue
        if b not in of:
            sys.exit(f"no sound for the beat {b}")
        for s, v, p, later in of[b]:
            # (a chime is never heard in a scene: client/FilmBank's last table says what is)
            if s in cast:
                if not cast[s] or t + later - said.get(cast[s][0], -99) < cast[s][3]:
                    continue
                said[cast[s][0]] = t + later
                s, v, p = cast[s][0], max(.25, v) ** .7 * cast[s][1] * vol[cast[s][0]] / UNDER_IT, cast[s][2]
            sounds.append({"name": s, "t": t + later, "vol": [[t, v * UNDER_IT]], "speed": p, "looped": False})
    sounds += score(name, beats, length)
    for s, a, z, v, p in BED[name]:
        sounds.append({"name": s, "t": a, "stop": z, "vol": [[a, 0], [a + .5, v], [z - .5, v], [z, 0]], "speed": p, "looped": True})
    with tempfile.TemporaryDirectory() as d:
        json.dump({"fps": 24, "seconds": length, "sounds": sounds, "music": SONG[name], "hall": 2.4, "voice": .25}, open(d + "/head.json", "w"))
        with open(d + "/fx.jsonl", "w") as f:
            f.write((json.dumps({"cam": [0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1]}) + "\n") * int(length * 24 + 1))
        players = None
        if os.environ.get("SYNTH_REAL"):
            sys.path.insert(0, HERE)
            import orchestra
            import real
            real.SRC = os.environ["SYNTH_SRC"]
            players = orchestra.score
        synth.main(d, out, players)
    if not os.environ.get("SYNTH_REAL"): # (the real ones have had their own desk)
        clear(out)
    holds = re.search(r"Sound.HOLD = \{(.*?)\n\}", read("Sound.luau"), re.S)
    row = holds and re.search(r"\b" + name.lower() + r" = \{(.*?)\}", holds[1])
    at = {b: t for t, b in beats}
    hold(out, [(at[b] + .1, at[b] + float(s)) for b, s in re.findall(r"(\w+) = ([\d.]+)", row[1] if row else "")] + breaths(name))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
