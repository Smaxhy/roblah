"""The films' videos with REAL recordings: brass, strings, choirs, organ, bells and drums played by sampled players
(FluidSynth with two freely licensed sound fonts), rock, explosions, wind, water and fire out of free games' recordings.

    python3 tools/films/real.py SRC OUT [name ...]      makes OUT/NAME__TAKE.npz for every sound the films ask for
    SYNTH_REAL=OUT python3 tools/films/sound.py ...     the track then plays these instead of anything made by formula

SRC holds what was unpacked from the free packages (docs/films/PREVIEW_SOUNDS.md: what, where from, its licence). None
of it is in the game or in this repository: the game plays Roblox's own licensed library (client/WorldSfx, FilmBank)."""
import glob
import os
import struct
import subprocess
import sys
import tempfile
import zlib

import numpy as np

SR = 48000
SRC = OUT = ""
AGAIN = False
FONT = "x/musescore-general-soundfont/usr/share/sounds/sf3/MuseScore_General_Full.sf3"
SP = "x/sonic-pi-samples/usr/share/sonic-pi/samples/"


# ── recordings ──────────────────────────────────────────────────────────
def files(pattern):
    got = [f for p in pattern.split("|") for f in sorted(glob.glob(os.path.join(SRC, p)))]
    if not got:
        sys.exit("nothing called " + pattern)
    return got


_raw = {}


def raw(path):
    if path not in _raw:
        b = subprocess.run(["ffmpeg", "-v", "error", "-t", "40", "-i", path, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
        x = np.frombuffer(b, "<f4").astype(float)
        # (from where it really begins)
        top = np.abs(x).max() + 1e-9
        k = np.nonzero(np.abs(x) > top * .02)[0]
        _raw[path] = norm(x[max(0, k[0] - 200):k[-1] + 1]) if len(k) else x
    return _raw[path]


def norm(x, to=1.):
    return x * (to / (np.abs(x).max() + 1e-9))


def band(x, lo=0, hi=1e9, soft=.35):
    f = np.fft.rfftfreq(len(x), 1 / SR) + 1e-3
    o = np.log2(f)
    g = np.ones(len(f))
    if lo > 0:
        g *= 1 / (1 + np.exp(-(o - np.log2(lo)) / (soft * .5)))
    if hi < SR / 2:
        g *= 1 / (1 + np.exp((o - np.log2(hi)) / (soft * .5)))
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))


def speed(x, k):
    """slower is lower, and bigger"""
    return x if k == 1 else np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)


def rec(r, pattern, k=1., lo=0, hi=1e9, start=0., long=None, fade=.25, which=None, wide=.06):
    """one of the recordings of that name, at that speed (a little different each time)"""
    fs = files(pattern)
    x = raw(fs[which % len(fs)] if which is not None else fs[r.integers(len(fs))])
    x = speed(x[int(start * SR):], k * (1 + r.uniform(-wide, wide)))
    if long:
        x = x[:int(long * SR)].copy()
    x = x.copy()
    f = min(len(x), int(fade * SR))
    x[-f:] *= np.linspace(1, 0, f) ** 1.5
    return norm(band(x, lo, hi) if lo or hi < 1e9 else x)


def mix(*parts):
    """(sound, how loud, when)"""
    n = max(len(p[0]) + int((p[2] if len(p) > 2 else 0) * SR) for p in parts)
    x = np.zeros(n)
    for p in parts:
        i = int((p[2] if len(p) > 2 else 0) * SR)
        x[i:i + len(p[0])] += p[0] * p[1]
    return x


def dense(x, k=1.7):
    """harder: what a cinema's desk does to a blow"""
    return norm(np.tanh(norm(x) * k))


def back(x):
    return x[::-1].copy()


def swell(x, to=2.2):
    """(grows to its last moment)"""
    return x * np.linspace(0, 1, len(x)) ** to


def cut(x, s):
    x = x[:int(s * SR)].copy()
    f = min(len(x), int(.012 * SR))
    x[-f:] *= np.linspace(1, 0, f)
    return x


def last(x, s):
    return x[-int(s * SR):] if len(x) > s * SR else np.concatenate([np.zeros(int(s * SR) - len(x)), x])


# ── players ─────────────────────────────────────────────────────────────
TUBA, TROMB, HORN, TRUMP, BRASS = (0, 58), (0, 57), (0, 60), (0, 56), (0, 61)
VIOL, VIOLA, CELLO, STR, SLOW = (20, 48), (30, 48), (40, 48), (0, 48), (0, 49)
TREM, CTREM, BTREM, BASS = (0, 44), (40, 44), (50, 44), (0, 43)
AAH, OOH, ORGAN, BELL, TUBE = (0, 52), (0, 53), (0, 19), (8, 14), (0, 14)
TIMP, TAIKO, BD, KIT = (0, 47), (0, 116), (8, 116), (128, 48)


def var(n):
    b = [n & 127]
    while n > 127:
        n >>= 7
        b.insert(0, (n & 127) | 128)
    return bytes(b)


def play(notes, seconds, stereo=False, gain=.5):
    """notes: (at, long, (bank, programme), key, how hard, from left -1..1, [swell from, to]) -> samples.
    A swell moves that player's level from one value to the other while the note lasts."""
    ch, ev = {}, []
    for n in notes:
        at, long, who, key, hard = n[:5]
        pan = n[5] if len(n) > 5 else 0.
        sw = n[6] if len(n) > 6 else None
        k = (who, round(pan, 1), sw)
        if k not in ch:
            if who[0] == 128:
                ch[k] = 9
            else:
                free = [c for c in range(64) if c % 16 != 9 and c not in ch.values()]
                ch[k] = free[0]
            c = ch[k]
            ev += [(0, 0, c, bytes([0xB0 | c % 16, 0, who[0] if who[0] != 128 else 0])), (0, 1, c, bytes([0xC0 | c % 16, who[1]])), (0, 2, c, bytes([0xB0 | c % 16, 10, int(64 + 63 * pan)]))]
        c = ch[k]
        if sw:
            for q in np.linspace(0, 1, 40):
                ev.append((at + q * long, 3, c, bytes([0xB0 | c % 16, 11, int(np.clip(sw[0] + (sw[1] - sw[0]) * q ** 1.6, 0, 127))])))
        ev += [(at, 5, c, bytes([0x90 | c % 16, int(key), int(hard)])), (at + long, 4, c, bytes([0x80 | c % 16, int(key), 0]))]
    parts = []
    for port in range(max(c for c in ch.values()) // 16 + 1):
        last_, body = 0, b""
        for t, _, c, b in sorted((e for e in ev if e[2] // 16 == port), key=lambda e: (e[0], e[1])):
            tick = int(round((t + .05) * 960))
            body += var(tick - last_) + b
            last_ = tick
        body += var(960) + b"\xff\x2f\x00"
        head = b"MThd" + struct.pack(">IHHH", 6, 0, 1, 480) + b"MTrk" + struct.pack(">I", len(body) + 7) + b"\x00\xff\x51\x03" + (500000).to_bytes(3, "big") + body
        with tempfile.TemporaryDirectory() as d:
            open(d + "/a.mid", "wb").write(head)
            subprocess.run(["fluidsynth", "-niq", "-R", "0", "-C", "0", "-g", str(gain), "-r", str(SR), "-o", "synth.polyphony=512", "-o", "synth.dynamic-sample-loading=1", "-O", "float", "-T", "raw", "-F", d + "/a.raw", os.path.join(SRC, FONT), d + "/a.mid"],
                           check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            x = np.fromfile(d + "/a.raw", "<f4").reshape(-1, 2).T.astype(float)
        n = int((seconds + .05) * SR)
        x = np.pad(x, ((0, 0), (0, max(0, n - x.shape[1]))))[:, int(.05 * SR):n]
        parts.append(x)
    x = sum(parts)
    f = int(.05 * SR)
    x[:, -f:] *= np.linspace(1, 0, f)
    return x if stereo else x.mean(0)


def chord(who, keys, at, long, hard, pan=0., sw=None):
    return [(at, long, who, k, hard, pan, sw) for k in keys]


def voices(keys, at, long, hard, sw=None, oo=True):
    return chord(AAH, keys, at, long, hard, -.3, sw) + (chord(OOH, keys, at, long, max(1, hard - 15), .3, sw) if oo else [])


# ── what the cinema plays (client/FilmBank) ─────────────────────────────
D, EB, C, BB, A = 26, 27, 24, 22, 21 # (the lowest D a tuba has; the keys are semitones)
CINE, LOWD = SP + "misc_cineboom.flac", SP + "bd_boom.flac"
COLL, SIEGE, STONE, CSTONE = "0ad/attack__destruction__building_collapse_large*", "0ad/attack__impact__siegeprojectilehit*", "0ad/resource__mining__mine_stone*", "0ad/resource__construction__con_stone*"
METAL, SHIELD, TREE = "0ad/resource__mining__mine_metal*", "0ad/attack__impact__shield_metal*", "0ad/resource__lumbering__lumber_treeexpire*"
OPEN, SHUT, BLAST = "0ad/actor__gate__stonegate_open*", "0ad/actor__gate__stonegate_close*", "wz/lrgexpl.ogg|wz/atnkexpl.ogg|wz/mpodexpl.ogg|oa/rocklx1a.wav"
THUNDER, GUST, STORM = "0ad/ambient__weather__thunder*", "0ad/ambient__weather__windgust*", "0ad/ambient__weather__windstorm*"
CYMB = SP + "drum_cymbal_open.flac|" + SP + "drum_cymbal_hard.flac"


def low(r, k=1.):
    return mix((rec(r, CINE, .82 * k, long=5), 1), (rec(r, LOWD, .6 * k), .8), (rec(r, CINE, .5 * k, hi=160, long=5), .5))


def blocks(r, n, s, size=1.):
    return mix(*[(rec(r, SIEGE if i % 2 else STONE, r.uniform(.45, .8) / size), r.uniform(.4, 1), (i + r.uniform(0, .8)) * s / n) for i in range(n)])


def grit(r, n, s, k=.9):
    return mix(*[(rec(r, CSTONE if i % 3 else STONE, r.uniform(.8, 1.5) * k, lo=400), r.uniform(.1, .6) ** 1.3, s * r.random() ** 1.5) for i in range(n)])


def braam(r, root, more=(), long=2.3, hot=3.2, drop=.5):
    lows = [(0, long, TUBA, root, 127), (0, long, TUBA, root + 12, 127, .2), (0, long, TROMB, root + 12, 127, -.4), (0, long, TROMB, root + 19, 120, .4), (0, long, BRASS, root + 12, 127), (0, long, BRASS, root + 24, 118, .2),
            (0, long, HORN, root + 24, 127, -.5), (0, long, HORN, root + 31, 110, .5), (0, long, BTREM, root + 12, 127), (0, long, BASS, root + 12, 127), (0, long, CELLO, root + 24, 120, .3)]
    for m in more:
        lows += [(0, long, TROMB, root + 12 + m, 125, .3), (0, long, BRASS, root + 24 + m, 118, -.2)]
    x = norm(play(lows, long + 1.6))
    t = np.arange(len(x)) / SR
    # (blown far too hard: it tears, it growls, and it sags at its end)
    x = x * (1 + .22 * np.sign(np.sin(2 * np.pi * (29 + r.uniform(-2, 2)) * t)))
    hard = norm(band(np.tanh(x * hot * 1.6), 30, 5200))
    x = norm(mix((x, .7), (hard, .8)))
    idx = np.cumsum(1 - (1 - 2 ** (-drop / 12)) * np.clip((t - long * .7) / (long * .6), 0, 1))
    x = np.interp(idx, np.arange(len(x)), x)
    e = np.minimum(1, t / .025) * np.where(t < long * .55, 1, np.exp(-(t - long * .55) / (long * .42)))
    return mix((x * e, 1), (low(r), .8), (rec(r, BLAST, .5, hi=900), .35), (norm(play([(0, 1, BD, 36, 127), (0, 1, TAIKO, 30, 127), (0, 1, TIMP, root + 12, 120)], 2.5)), .6))


def tutti(r, root, minor=True, long=.42, boom=True):
    third = 3 if minor else 4
    k = root + 24
    top = (k + 12, k + 12 + third, k + 19, k + 24)
    n = chord(BRASS, (k - 12, k, k + 7, k + 12), 0, long, 127) + chord(TROMB, (k - 12, k - 5), 0, long, 127, -.3) + chord(TUBA, (k - 24, k - 12), 0, long, 127) + chord(HORN, (k, k + third, k + 7), 0, long, 127, -.5)
    n += chord(TRUMP, (k + 12, k + 12 + third, k + 19), 0, long, 118, .4) + chord(VIOL, tuple(q + 12 for q in top), 0, long, 127, -.5) + chord(VIOLA, top, 0, long, 127, .2) + chord(CELLO, (k - 12, k), 0, long, 127, .5) + chord(BASS, (k - 24, k - 12), 0, long, 127, .6)
    n += [(0, 2, TIMP, k - 12, 127), (0, 2, BD, 36, 127), (0, 3, KIT, 49, 110), (0, 2, TAIKO, 36, 127)]
    x = norm(play(n, 3.6))
    return mix((x, 1), (low(r), .5)) if boom else x


def taiko(r, key, hard=127):
    return mix((norm(play([(0, 2, TAIKO, key, hard), (0, 2, TAIKO, key - 5, hard, .2), (0, 2, BD, 36, hard)], 2.6)), 1), (rec(r, LOWD, .8), .5), (rec(r, SP + "perc_impact1.flac", .6, hi=2500), .25))


def bell(r, key, k):
    """a tower's bell: a bell played far slower than it was struck"""
    return mix((speed(norm(play([(0, 9, BELL, key, 120), (0, 9, TUBE, key - 12, 90)], 9)), k), 1), (rec(r, SP + "perc_bell.flac", k * .5), .5), (rec(r, CINE, .7, hi=200, long=3), .35))


def choir(keys, long, hard=105, sw=None, organ=(), strings=(), tail=1.8, low_=()):
    n = voices(keys, 0, long, hard, sw) + chord(ORGAN, organ, 0, long, 70, 0, sw) + chord(SLOW, strings, 0, long, 85, .2, sw) + chord(CTREM, low_, 0, long, 80, -.2, sw)
    return norm(play(n, long + tail))


MINOR = [(0, 3, 7), (-4, 0, 3), (-2, 2, 5), (0, 3, 7)] # (i, VI, VII: where the chord goes, take by take)


def film(k, take, r):
    """-> samples, how loud its kind is, how much hall; None: no such sound"""
    roots = (D, C, BB, D)
    if k == "braam":
        return braam(r, roots[take], (7,) if take == 3 else ()), 1.5, .5
    if k == "braam.dark":
        return mix((braam(r, roots[take], (1, 6)), 1), (rec(r, METAL, .3), .3)), 1.5, .55
    if k == "braam.magma":
        return mix((braam(r, C - take % 2 * 2, (), 2.6, 5.), 1), (rec(r, "0ad/actor__fauna__animal__lion_attack*", .3, hi=900), .35), (rec(r, COLL, .5, hi=500), .3)), 1.5, .5
    if k in ("braam.horn", "horn"):
        root = roots[take] + 24
        loud = k != "horn"
        n = chord(HORN, (root, root + 7, root + 12), 0, 2.4, 127 if loud else 105, -.3) + chord(TROMB, (root - 12, root), 0, 2.4, 120 if loud else 85, .3) + chord(TUBA, (root - 24, root - 12), 0, 2.4, 110)
        x = norm(play(n, 4))
        return (mix((norm(np.tanh(x * 2.4)), 1), (low(r), .5)), 1.4, .7) if loud else (x, 1.1, .85)
    if k == "boom":
        return dense(mix((low(r), 1), (rec(r, BLAST, .6), .5), (rec(r, COLL, .7, hi=700, long=3), .35))), 1.5, .5
    if k == "boom.deep":
        return dense(mix((low(r, .9), 1), (rec(r, SIEGE, .5, hi=600), .4))), 1.5, .45
    if k == "boom.far":
        return dense(mix((rec(r, CINE, .7, hi=260), 1), (rec(r, THUNDER, .7, hi=300, long=5, fade=2), .8))), 1.2, .85
    if k == "slam":
        return dense(mix((low(r), .9), (rec(r, SIEGE, .6), .9), (rec(r, BLAST, .7), .6), (rec(r, COLL, .9, long=1.6, fade=1), .5, .03)), 2.2), 1.6, .45
    if k == "hit":
        return dense(mix((taiko(r, 36), 1), (rec(r, CINE, 1., long=2.5), .8), (rec(r, SIEGE, .8), .4))), 1.4, .5
    if k == "hit.door":
        return dense(mix((rec(r, SHUT, .7), .9), (low(r), 1), (rec(r, METAL, .28), .4))), 1.4, .6
    if k == "hit.metal":
        return dense(mix((rec(r, METAL, .3), 1), (rec(r, SHIELD, .35), .7), (rec(r, CYMB, .25), .35), (low(r), .7), (speed(norm(play([(0, 5, TUBE, 38, 127), (0, 5, TUBE, 39, 110)], 5)), .5), .4)), 1.5), 1.25, .65
    if k == "hit.ring":
        return mix((rec(r, SHIELD, .55), 1), (rec(r, METAL, .5), .7), (rec(r, "0ad/attack__weapon__swordhit*", .5), .4), (rec(r, CYMB, .4), .3), (rec(r, LOWD, .8), .5)), .95, .65
    if k == "hits.end":
        return mix((tutti(r, D), 1), (choir((62, 65, 69, 74), .6, 127), .5), (rec(r, CYMB, .6), .3)), 1.6, .6
    if k == "orch":
        return tutti(r, roots[take] + (0 if take < 3 else -5), True, .5, False), 1.2, .6
    if k == "perc":
        n = [(t * .31, 1.5, w, key, hard, pan) for t, w, key, hard, pan in ((0, TAIKO, 36, 127, 0), (0, BD, 36, 127, 0), (1.5, TAIKO, 41, 90, .4), (2, TAIKO, 41, 100, -.4), (3, TAIKO, 38, 115, 0), (4, TAIKO, 36, 127, 0), (4, TIMP, 38, 120, 0),
                                                                          (5.5, TAIKO, 43, 90, .4), (6, TAIKO, 41, 105, -.4), (6.5, TAIKO, 41, 110, .2), (7, TAIKO, 38, 120, 0), (8, TAIKO, 34, 127, 0), (8, BD, 36, 127, 0), (8, TIMP, 38, 127, 0))]
        return norm(play(n, 5.5)), 1.3, .55
    if k in ("drum", "drum.big"):
        return taiko(r, (38, 36, 40, 37)[take] - (6 if k == "drum.big" else 0)), 1.3, .5
    if k == "sonic":
        return dense(mix((rec(r, "wz/lrgexpl.ogg|oa/rocklx1a.wav", 1.1), .9), (rec(r, THUNDER, 1.3, long=2.2, fade=1.5), .6), (rec(r, SP + "ambi_swoosh.flac", 1.2), .5), (rec(r, LOWD, .8), .7))), 1.3, .5
    if k == "tear":
        return dense(mix((rec(r, THUNDER, .9, lo=150, long=3.4, fade=2), 1), (rec(r, SP + "ambi_dark_woosh.flac", .9), .7), (rec(r, TREE, .45), .6), (low(r), .5))), 1.3, .65
    if k == "groan":
        return mix((rec(r, "0ad/actor__ship__warship_death*", .38), 1), (rec(r, OPEN, .4, hi=700), .7), (rec(r, "0ad/actor__fauna__animal__elephant_death*", .28, hi=500), .5)), .95, .8
    if k == "fall":
        return mix((rec(r, SP + "ambi_dark_woosh.flac", .8), 1), (rec(r, GUST, .6), .6)), 1., .6
    if k in ("stop", "stop.metal", "stop.grit", "stop.holy", "stop.choir", "riser", "suck"):
        s = {"riser": 4.5, "suck": 1.6}.get(k, 3.2)
        cy = last(back(rec(r, CYMB, .35)), s)
        parts = [(swell(cy, 1.6), .7), (swell(last(back(rec(r, CINE, .8)), s), 1.4), .7), (swell(last(back(rec(r, SP + "ambi_dark_woosh.flac", .8)), s)), .6)]
        if k != "suck":
            keys = {"stop.holy": (62, 66, 69), "stop.choir": (62, 65, 69)}.get(k, (50, 51, 57))
            n = [n for i in range(3) for n in chord(TREM, [q + i * (2 if k == "riser" else 1) for q in keys], i * s / 3, s / 3 + .03, 120)] + chord(CTREM, (38, 39), 0, s, 120)
            parts.append((swell(norm(play(n, s)), 1.8), 1))
        if k in ("stop.holy", "stop.choir"):
            parts.append((swell(norm(play(voices((62, 65 + (k == "stop.holy"), 69, 74), 0, s, 120), s)), 1.5), 1.2))
        if k == "stop.metal":
            parts.append((swell(last(back(rec(r, METAL, .25)), s), 1.2), .9))
        if k == "stop.grit":
            parts.append((swell(last(rec(r, OPEN, .8, fade=.01), s), 1.4), .9))
        return cut(mix(*parts), s), 1.1, .35
    if k == "quake":
        return dense(mix((rec(r, COLL, .42, hi=700), 1), (rec(r, "oa/x_rumbledrone.wav", .8, long=6, fade=2), .7), (rec(r, THUNDER, .5, hi=250, long=6, fade=2), .8), (blocks(r, 8, 4.5, 1.2), .4)), 1.5), 1.4, .45
    if k.startswith("rock."):
        w = k[5:]
        if w == "crash":
            return dense(mix((rec(r, SIEGE, .6), 1), (rec(r, COLL, .85, long=3.2, fade=1.6), 1, .02), (rec(r, CINE, .9, long=2), .5), (blocks(r, 4, 1.2), .5, .1)), 1.9), 1.4, .4
        if w == "big":
            return dense(mix((rec(r, COLL, .62), 1), (rec(r, SIEGE, .45), .9), (blocks(r, 6, 2.6, 1.2), .6, .15))), 1.4, .45
        if w == "slide":
            return dense(mix((rec(r, COLL, .55, which=take), 1), (rec(r, COLL, .8, which=take + 1), .8, 1.1), (rec(r, "0ad/attack__destruction__explode_debris*", .6), .6), (blocks(r, 12, 5.), .5)), 1.5), 1.35, .45
        if w == "hit":
            return dense(mix((rec(r, SIEGE, .7), 1), (rec(r, STONE, .5), .6), (rec(r, LOWD, .9), .4), (grit(r, 7, .9), .5, .08))), 1.25, .4
        if w in ("drop", "tumble"):
            return dense(mix((blocks(r, 4 if w == "drop" else 8, .9 if w == "drop" else 2.2), 1), (grit(r, 9, 1.8), .4, .1))), 1.2, .4
        if w in ("crack", "split"):
            n = 3 if w == "crack" else 9
            snaps = [(rec(r, STONE, r.uniform(.4, .7)), r.uniform(.5, 1), q * r.uniform(.05, .16)) for q in range(n)]
            return dense(mix((rec(r, TREE, .5, long=2.5), .8), (rec(r, STONE, .38), 1), *snaps, (rec(r, LOWD, .7), .5), *([(rec(r, OPEN, .6), .6, .1)] if w == "split" else []))), 1.25, .45
        if w == "break":
            return dense(mix((rec(r, SIEGE, .8), 1), (rec(r, "0ad/attack__destruction__explode_debris*", .8, long=4, fade=2), .9), (rec(r, STONE, .45), .7), (grit(r, 12, 1.6), .5, .1))), 1.3, .4
        if w == "shower":
            return mix((rec(r, COLL, 1., lo=300, start=1.5, long=3.8, fade=2), 1), (grit(r, 34, 3.), .8)), .85, .4
        if w == "chips":
            return grit(r, 16, 1.2, 1.1), .7, .35
        if w == "slab":
            return dense(mix((rec(r, SHUT, .65, start=.5), 1), (rec(r, SIEGE, .55), .8, .1))), 1.1, .5
        if w in ("drag", "tomb"):
            return dense(mix((rec(r, OPEN if w == "drag" else SHUT, .62), 1), (rec(r, COLL, .4, hi=300, long=4, fade=2), .5), (rec(r, CINE, .8, hi=300, long=3), .4, 0 if w == "drag" else 2.2))), 1.3, .6
    if k.startswith("holy."):
        w = k[5:]
        up = (0, -2, 3, 5)[take]
        if w == "bell":
            return bell(r, (50, 48, 53, 50)[take], .42), 1.15, .75
        if w == "toll":
            return bell(r, (55, 57, 53, 55)[take], .55), .9, .75
        if w == "chorus":
            return choir([q + up for q in (62, 65, 69, 74, 77)], 3.6, 108, (45, 127), (), (62 + up, 69 + up, 81 + up)), 1.1, .9
        if w == "choir":
            return choir([q + up for q in (45, 50, 53, 57, 62)], 4.2, 112, (60, 127), (26 + up, 38 + up, 50 + up), (), 1.8, (26 + up, 38 + up)), 1.15, .9
        if w == "shout":
            return mix((choir([q + up for q in (57, 62, 65, 69, 74)], .9, 127, None, (38 + up, 50 + up), (), 2.2), 1), (norm(play([(0, 2, TIMP, 38, 127), (0, 2, BD, 36, 127)], 2.5)), .5), (low(r), .45)), 1.3, .9
        if w == "wrath":
            n = []
            for i, c in enumerate(((50, 57, 62, 65, 69), (46, 53, 58, 62, 70), (45, 52, 57, 61, 69), (50, 57, 62, 65, 74))):
                at, long = (0, .55, 1.1, 1.65)[i], (.5, .5, .5, 3.)[i]
                n += voices([q + 0 for q in c[1:]], at, long, 127) + chord(BRASS, c[:4], at, long, 120) + chord(ORGAN, (c[0] - 12, c[0], c[2]), at, long, 90) + chord(STR, [q + 12 for q in c[1:]], at, long, 120, -.3) + [(at, 1, TIMP, c[0] - 12, 127), (at, 1, BD, 36, 120)]
            return mix((norm(play(n, 6.5)), 1), (low(r), .4)), 1.3, .8
        if w == "chant":
            line = ((50, 1), (50, .6), (52, .6), (53, 1.2), (52, .6), (50, .6), (48, .6), (50, 2.))
            at, n = 0., []
            for q, long in line:
                n += chord(OOH, (q - 12, q), at, long + .12, 100, -.2) + chord(AAH, (q - 12, q), at, long + .12, 88, .2)
                at += long * .9
            return norm(play(n + [(0, at, ORGAN, 26, 45)], at + 2)), .95, 1.
        if w == "arrive":
            n = voices((57, 62, 66, 69, 74, 78), 0, 5., 118, (70, 127)) + chord(ORGAN, (26, 38, 50, 57, 62, 66), 0, 5., 85) + chord(TRUMP, (62, 66, 69), .0, .5, 120, .4) + chord(TRUMP, (69, 74, 78), .6, 4., 120, .4) + chord(HORN, (50, 57, 62), 0, 5., 115, -.4)
            n += chord(STR, (74, 78, 81, 86), 0, 5., 110, -.2, (60, 127)) + [(t, .12, TIMP, 38 if t > .5 else 45, int(70 + 9 * t)) for t in np.arange(0, 4.8, .11)] + [(.6, 4, KIT, 49, 110)]
            return norm(play(n, 7.)), 1.2, .85
        if w == "burst":
            return mix((choir([q + up for q in (62, 66, 69, 74)], 1.8, 124, None, (38 + up,), (74 + up, 78 + up, 81 + up), 2.4), 1), (rec(r, CYMB, .6), .3), (low(r), .5)), 1.15, .9
        if w == "power":
            n = chord(TREM, (50, 57, 62, 66, 69, 74), 0, 4.2, 120, 0, (10, 127)) + chord(HORN, (50, 57, 62), 0, 4.2, 115, -.3, (10, 127)) + chord(BRASS, (38, 45, 50), 0, 4.2, 110, .2, (5, 120)) + voices((62, 66, 69), 0, 4.2, 112, (20, 127)) + [(t, .1, TIMP, 38, int(30 + 22 * t)) for t in np.arange(0, 4.1, .08)]
            return norm(play(n, 5.6)), 1.15, .8
        if w == "glow":
            return choir([q + up for q in (62, 69, 74)], 1.9, 84, (25, 115), (), (62 + up, 69 + up), 2.), .8, 1.
        if w == "wail":
            x = norm(play(voices((69, 70, 75, 76), 0, 3.4, 120, (50, 127)), 4.6))
            t = np.linspace(0, 1, len(x))
            way = 2 ** (np.interp(t, [0, .2, .55, 1], [-2.5, 0, .3, -5]) / 12)
            return np.interp(np.cumsum(way), np.arange(len(x)), x), .8, 1.
    if k.startswith("bed."):
        w, s = k[4:], 9.
        def hold(n):
            return norm(play(n, s + 1.5)[int(1.2 * SR):int((s + 1.2) * SR)])
        long = s + 1.5
        if w == "dread":
            return mix((hold(chord(BTREM, (26, 38), 0, long, 75) + chord(SLOW, (38, 45), 0, long, 60)), 1), (rec(r, SP + "ambi_haunted_hum.flac", .6, long=s, fade=.01), .35), (rec(r, "oa/x_rumbledrone.wav", .7, long=s, fade=.01), .5))[:int(s * SR)], .6, .5
        if w == "machine":
            return mix((rec(r, "oa/tim_machine.wav|oa/machinerydrone01.wav", .5, long=s, fade=.01), .8), (hold(chord(BTREM, (26, 27), 0, long, 80)), .9), (rec(r, OPEN, .35, hi=500), .4, 1.), (rec(r, METAL, .25, hi=1500), .2, 4.), (rec(r, METAL, .22, hi=1500), .15, 6.5))[:int(s * SR)], .6, .6
        if w == "chorus":
            return hold(voices((62, 65, 69, 74), 0, long, 90) + chord(SLOW, (50, 62, 69), 0, long, 60)), .6, .9
        if w == "choir":
            return hold(voices((45, 50, 53, 57), 0, long, 95) + chord(ORGAN, (26, 38), 0, long, 55)), .65, .9
        if w == "dark":
            return hold(voices((38, 39, 45, 50), 0, long, 90) + chord(BTREM, (26,), 0, long, 70)), .6, .9
        if w == "quake":
            return mix((rec(r, "oa/lava_amb_01_quiet.wav", .6, long=s, fade=.01), .7), (rec(r, "oa/x_rumbledrone.wav", .8, long=s, fade=.01), 1), (rec(r, COLL, .5, hi=400), .5, .5), (rec(r, COLL, .45, hi=400), .5, 4.))[:int(s * SR)], .8, .4
    return None


# ── the game's ordinary sounds, as far as the films use them ─────────────
LIKE = { # a sound of the cinema, or a recording { pattern, speed, level, hall, and what else rec takes }
    "earth.crack": ("rock.crack", .9), "earth.burst": ("rock.break", 1.), "earth.quake": ("quake", 1.), "earth.scrape": ("rock.drag", .8), "earth.slam": ("rock.crash", 1.), "ab.debris": ("rock.shower", .9), "ab.slam": ("rock.hit", 1.), "ab.crack": ("rock.crack", .8),
    "ab.boom.big": ("slam", 1.), "ab.boom": ("boom.deep", .9), "cine.boom": ("boom", 1.), "cine.impact": ("slam", 1.), "ab.nova": ("sonic", .9), "ab.hit.heavy": ("hit", .8), "ab.hit": ("rock.hit", .7), "ab.launch": ("sonic", .8), "gate.down": ("boom.far", 1.),
    "boss.avalanche": ("rock.slide", 1.), "boss.crash": ("rock.crash", 1.), "boss.debris": ("rock.tumble", 1.), "boss.metal": ("hit.metal", .9), "golem.crack": ("rock.crack", .9), "golem.crumble": ("rock.big", .9), "golem.grind": ("rock.drag", .7), "golem.smash": ("rock.crash", .9),
    "holy.choir": ("holy.choir", .9), "holy.swell": ("holy.chorus", .8), "cine.gong": ("holy.bell", .9), "metal.clang": ("hit.ring", .8), "step.giant": ("boom.deep", .9), "void.blast": ("boom", .9), "ab.charge.big": ("stop", .7), "frost.cracks": ("rock.crack", .7), "wind.burst": ("sonic", .6),
    "void.suck": ("suck", .8), "void.reverse": ("suck", .9), "ab.drop.sweep": ("fall", .9), "ab.ult.stinger": ("hits.end", .9), "bell.ring": ("holy.toll", .8), "cine.tunnel": ("fall", .7),
}
PLAIN = {
    "ab.bassdrop": (SP + "bass_drop_c.flac", .8, 1.2, .3, {}), "ab.hit.light": (SIEGE, 1.1, .6, .4, {"long": .8}), "ab.whoosh.big": (SP + "ambi_dark_woosh.flac|" + SP + "ambi_swoosh.flac", .9, .9, .5, {}), "heavy.whoosh": (SP + "ambi_swoosh.flac|0ad/attack__weapon__pike_attack*", .6, .8, .4, {}),
    "fire.whoosh": ("wz/flmthrow.ogg|0ad/attack__fire__sz*", .7, .8, .4, {}), "fire.sizzle": ("0ad/attack__fire__sz*", .8, .6, .3, {}), "fire.explode": (BLAST, .7, 1.2, .5, {}), "bolt.hit": (THUNDER, 1.5, 1., .5, {"long": 2., "fade": 1.5}), "thunder": (THUNDER, 1., 1., .6, {"long": 7., "fade": 4.}),
    "volt.crack": (THUNDER, 1.8, .9, .5, {"long": 1.2, "fade": .9}), "volt.static": ("oa/electro.wav|oa/lg_hit*", .7, .35, .3, {"long": 1.}), "frost.crackle": (CSTONE, 1.7, .5, .4, {}), "frost.shatter": ("0ad/attack__destruction__explode_debris*", 1.3, .8, .5, {"lo": 500, "long": 2.5}), "glassbreak.wav": ("0ad/attack__destruction__explode_debris*", 1.5, .6, .5, {"lo": 800, "long": 1.6}),
    "armor.rattle": ("0ad/actor__mounted__movement__mstep*|0ad/attack__impact__shield_metal*", .7, .5, .4, {}), "chain.rattle": ("0ad/resource__mining__mine_metal*", .7, .45, .5, {"lo": 300}), "blade.draw": ("0ad/attack__weapon__swordhit*", .5, .6, .6, {}), "blade.hit": ("0ad/attack__weapon__swordhit*", .7, .8, .5, {}),
    "golem.roar": ("0ad/actor__fauna__animal__lion_attack*|0ad/actor__fauna__animal__elephant_attack*", .38, 1.1, .7, {}), "monster.vocal": ("0ad/actor__fauna__animal__elephant_attack*|0ad/actor__fauna__animal__lion_attack*", .42, .9, .7, {}), "void.whisper": ("oa/demonwind01.wav|oa/moan*", .6, .5, .9, {"long": 4., "fade": 1.5}),
    "water.boom": ("0ad/ambient__water__wavecrash*|0ad/ambient__water__waverocky*", .7, 1.2, .4, {"long": 5., "fade": 2.5}), "water.splash": ("0ad/ambient__water__wavecrash*", .9, 1., .3, {"long": 4., "fade": 2.}), "water.flow": ("0ad/ambient__water__wave_21*", 1., .7, .3, {"long": 9., "fade": .3}), "water.bubble": ("oa/x_drowning.wav|oa/lava_amb_01_quiet.wav", .7, .8, .3, {"long": 3.}),
    "wind.big": (STORM, .8, 1., .4, {"long": 6., "start": 6, "fade": 2.}), "wind.night": ("0ad/ambient__weather__wind_11*", .9, .6, .3, {"long": 9., "start": 8, "fade": .05}), "earth.rumble": (COLL, .45, 1., .4, {"hi": 500}), "heart": (LOWD, .55, 1., .5, {}),
}


def plain(name, take, looped, r):
    if name == "wind.suck":
        return cut(swell(back(rec(r, GUST, .9)), 1.2), 2.4), .8, .4
    if name == "earth.rumble" and looped:
        return film("bed.quake", take, r)
    if name in PLAIN:
        pattern, k, kind, room, more = PLAIN[name]
        x = rec(r, pattern, k, **more)
        if name == "heart":
            x = mix((x, 1), (rec(r, LOWD, .62), .7, .34))
        if name in ("monster.vocal", "golem.roar", "water.boom", "fire.explode"):
            x = dense(mix((x, 1), (rec(r, CINE, .8, hi=300, long=3), .4)))
        return x, kind, room
    return None


# ── the last desk ────────────────────────────────────────────────────────
BLOW = "boom boom.deep slam hit hit.metal hit.ring hit.door hits.end orch drum drum.big sonic braam braam.dark braam.magma braam.horn rock.crash rock.hit rock.break rock.crack rock.split rock.drop rock.slab holy.shout holy.burst holy.bell holy.toll".split()
# (how much of it may lie under 110 Hz, where a laptop is silent; how much brighter; the longest it lasts)
DESK = {"boom": (.5, 2, 5), "boom.deep": (.6, 1, 5), "boom.far": (.65, 0, 8), "slam": (.45, 4, 5), "hit": (.45, 4, 3), "hit.door": (.5, 3, 5), "hit.metal": (.35, 5, 7), "hit.ring": (.25, 2, 4), "drum": (.5, 6, 3), "drum.big": (.58, 5, 3), "perc": (.5, 6, 6),
        "braam": (.34, 7, 5), "braam.dark": (.34, 6, 5), "braam.magma": (.36, 7, 5.5), "hits.end": (.4, 4, 5), "sonic": (.4, 4, 3), "tear": (.4, 5, 6), "fall": (.35, 4, 6), "groan": (.35, 4, 8), "quake": (.5, 5, 9), "horn": (.3, 3, 4)}


def loud(x):
    """as loud as its loudest 0.4 s are heard (dB; the deep counts less, 1.5 to 6 kHz more)"""
    F = np.fft.rfft(x)
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1)
    y = np.fft.irfft(F * 10 ** (np.interp(np.log(f), np.log([20, 40, 80, 150, 400, 1500, 3000, 6000, 12000]), [-30, -18, -8, -3, 0, 1, 4, 3, -2]) / 20), len(x))
    w = min(len(x), int(.4 * SR))
    c = np.concatenate([[0], np.cumsum(y ** 2)])
    return 10 * np.log10(((c[w:] - c[:-w]) / w).max() + 1e-12)


def desk(x, k):
    """k: which sound of the cinema it is (or None) -> the sound, and how far to turn it up for all to be equally loud"""
    under, air, long = DESK.get(k, (.5 if k and k.startswith("rock.") else .45, 4 if k and k.startswith("rock.") else 2, 8))
    if k in BLOW:
        # (it is there at once: no run-up before a blow)
        w = int(.01 * SR)
        m = np.sqrt(np.convolve(band(x, 90) ** 2, np.ones(w) / w, "same"))
        first = np.nonzero(m[:int(.6 * SR)] > .4 * m.max())[0]
        if len(first):
            x = x[max(0, first[0] - int(.012 * SR)):].copy()
            x[:int(.004 * SR)] *= np.linspace(0, 1, int(.004 * SR))
    if len(x) > long * SR and not (k or "").startswith("bed."):
        x = x[:int(long * SR)].copy()
        f = int(min(2., long * .4) * SR)
        x[-f:] *= np.linspace(1, 0, f) ** 1.6
    if k in BLOW and not k.startswith(("holy.", "braam", "orch", "hits")):
        # (and it is over: what is left of it is the hall's)
        t = np.arange(len(x)) / SR
        keep, out = (.25, .55) if k.startswith("rock.") else (.18, .6)
        x = x * np.where(t < keep, 1, np.exp(-(t - keep) / out))
    low_ = band(x, 0, 110, .5)
    rest = x - low_
    # (what the deep does to a speaker that is too small for it: its overtones)
    over = band(np.tanh(norm(low_) * 5), 120, 900, .5)
    rest = rest + over * np.sqrt((rest ** 2).sum() / ((over ** 2).sum() + 1e-9)) * (.6 if under >= .4 else .25)
    if air:
        f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1)
        rest = np.fft.irfft(np.fft.rfft(rest) * 10 ** (air * np.clip((np.log2(f) - np.log2(700)) / 2, 0, 1) / 20), len(x))
    have = (low_ ** 2).sum() / ((low_ ** 2).sum() + (rest ** 2).sum() + 1e-12)
    if have > under:
        rest = rest * min(8., np.sqrt((low_ ** 2).sum() * (1 - under) / under / ((rest ** 2).sum() + 1e-12)))
    x = norm(np.tanh(norm(low_ + rest) * 1.35))
    return x, float(np.clip(10 ** ((-13 - loud(x)) / 20), .3, 3.2))


def finish(name):
    for p in glob.glob(os.path.join(OUT, "raw", glob.escape(name) + "__*.npz")):
        q = np.load(p)
        x, turn = desk(q["x"].astype(float), name[5:] if name.startswith("film.") else None)
        mine = [(name, 1.)] + [(n, level) for n, (like, level) in LIKE.items() if "film." + like == name]
        for n, level in mine:
            np.savez(os.path.join(OUT, n + os.path.basename(p)[len(name):]), x=x.astype(np.float32), kind=float(q["kind"]) * turn * level, room=q["room"])


FILM = ("braam braam.dark braam.horn braam.magma boom boom.deep boom.far slam hit hit.metal hit.ring hit.door hits.end orch perc drum drum.big sonic horn tear groan stop stop.metal stop.grit stop.holy stop.choir riser fall suck rock.crash rock.big rock.slide rock.hit rock.drop rock.crack "
        "rock.break rock.shower rock.chips rock.tomb rock.drag rock.slab rock.tumble quake rock.split holy.chorus holy.choir holy.shout holy.wrath holy.chant holy.arrive holy.burst holy.power holy.bell holy.toll holy.wail holy.glow bed.dread bed.machine bed.chorus bed.choir bed.dark bed.quake").split()


def make(name):
    if glob.glob(os.path.join(OUT, "raw", glob.escape(name) + "__*.npz")) and not AGAIN:
        return finish(name)
    takes = 1 if ".bed." in name or name in ("wind.night", "water.flow") else 3 if name.startswith("film.") else 2
    for take in range(takes):
        r = np.random.default_rng(zlib.crc32(f"{name}{take}".encode()))
        looped = ".bed." in name or name in ("wind.night", "water.flow")
        got = film(name[5:], take, r) if name.startswith("film.") else plain(name, take, looped, r)
        if got is None:
            return name + " ?"
        x, kind, room = got
        if np.isnan(x).any() or np.abs(x).max() < 1e-4:
            return name + " is silent"
        x = norm(x)
        x = x - band(x, 0, 18) # (nothing below what anybody hears)
        np.savez(os.path.join(OUT, "raw", f"{name}__{take}.npz"), x=norm(x).astype(np.float32), kind=kind, room=room)
    finish(name)
    return None


if __name__ == "__main__":
    from concurrent.futures import ProcessPoolExecutor
    SRC, OUT = sys.argv[1:3]
    os.makedirs(OUT + "/raw", exist_ok=True)
    AGAIN = len(sys.argv) > 3 # (named: made anew; else only what is missing)
    names = sys.argv[3:] or ["film." + k for k in FILM] + list(PLAIN) + ["wind.suck"]
    with ProcessPoolExecutor(3) as pool:
        bad = [b for b in pool.map(finish if SRC == "-" else make, names) if b] # (SRC "-": only the last desk again)
    print(len(names), "sounds,", len(glob.glob(OUT + "/*.npz")), "takes", bad)
