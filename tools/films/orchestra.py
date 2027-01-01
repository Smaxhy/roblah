"""The music under a film's video, played by sampled players (tools/films/real.py): strings that drive, low brass, a choir
and drums. Ours, written for these films: in the game the licensed songs play (client/Music).

    score(seconds, plan) -> stereo     plan: { bpm, hit (a bar begins there), end, parts = { { t, level 0..3 } } }
    level 0  one low string and a far voice    1  the strings begin to run    2  drums, horns, low brass    3  everybody"""
import numpy as np

import real
from real import AAH, BASS, BD, BRASS, BTREM, CELLO, CTREM, HORN, KIT, OOH, ORGAN, SLOW, TAIKO, TIMP, TREM, TROMB, TRUMP, TUBA, VIOL, VIOLA

# D minor: i, VI, III, VII; then i, iv, VI, V (the low note, and the chord above it)
WAY = [(26, (50, 53, 57, 62)), (22, (46, 53, 58, 62)), (29, (53, 57, 60, 65)), (24, (48, 55, 60, 64)), (26, (50, 57, 62, 65)), (31, (50, 55, 58, 62)), (22, (50, 53, 58, 65)), (21, (49, 52, 57, 64))]
RUN = [0, 12, 7, 12, 3, 12, 7, 12, 0, 12, 7, 12, 3, 15, 7, 12] # (sixteenths, over the chord's low note)
TUNE = [(69, 2), (65, 1), (67, 1), (70, 3), (69, 1), (72, 2), (70, 1), (69, 1), (67, 4), (74, 3), (72, 1), (70, 2), (69, 2), (74, 2), (77, 2), (76, 4)] # (in beats)


def score(seconds, plan):
    bpm, hit, parts = plan["bpm"], plan.get("hit", 0), plan["parts"]
    beat = 60 / bpm
    bar = beat * 4
    notes = []

    def level(t):
        v = 0
        for p in parts:
            if t >= p["t"] - .02:
                v = p["level"]
        return v

    end = plan.get("end") or seconds
    first = hit - np.ceil((hit + .01) / bar) * bar
    k, t = int(round((first - hit) / bar)), first
    while t < end:
        low, c = WAY[k % 8]
        a = max(t, .02)
        long = min(t + bar, end) - a
        # (what is going on in each quarter of the bar decides: a part may begin inside it)
        for q in range(4):
            at = t + q * beat
            if at < 0 or at >= end - .05:
                continue
            l = level(at + .02)
            if l >= 1:
                for i in range(4):
                    g, s = at + i * beat / 4, q * 4 + i
                    hard = (112 if i == 0 else 82) + 5 * l
                    key = low + 24 + RUN[s]
                    notes.append((g, beat / 4 * .8, CELLO, key, hard, -.3))
                    notes.append((g, beat / 4 * .8, VIOLA if i % 2 else CELLO, key + 12, hard - 12, .3))
                    if l >= 2:
                        notes.append((g, beat / 4 * .8, VIOL, key + 24, hard - 8, -.5))
                if q in (0, 2):
                    notes.append((at, beat * .9, BASS, low + 12, 115))
            if l == 1 and q == 0:
                notes += [(at, 1.5, TAIKO, 36, 95), (at, 1.5, BD, 36, 90)]
            if l >= 2:
                hits = {0: ((0, 127), (.75, 95)), 1: ((.5, 105),), 2: ((0, 118), (.5, 90), (.75, 100)), 3: ((0, 105), (.25, 90), (.5, 112), (.75, 120))}[q]
                for d, v in hits:
                    notes.append((at + d * beat, 1.2, TAIKO, 36 if d == 0 else 41 + (q % 2) * 2, v, -.3 if q % 2 else .3))
                if q == 0:
                    notes += [(at, 1.5, BD, 36, 124), (at, 1.5, TIMP, low + 12, 118)]
                if q == 2:
                    notes.append((at, 1.5, BD, 36, 100))
        l = level(a + .02)
        if long < beat * .5:
            pass
        elif l == 0:
            notes += [(a, long + .1, BTREM, low + 12, 62), (a, long + .1, SLOW, low + 24, 50, .2), (a, long + .1, OOH, c[1], 52, -.3)]
        else:
            notes += real.chord(SLOW, c[:3], a, long, 72 + 10 * l, .2) + [(a, long, BTREM, low + 12, 80 + 10 * l)]
            if l >= 2:
                notes += real.chord(HORN, c[1:], a, long * .97, 104 + 6 * l, -.45) + real.chord(TROMB, (low + 12, low + 24), a, long * .9, 104 + 6 * l, .4) + [(a, long * .9, TUBA, low + 12, 118)]
            if l >= 3:
                notes += real.voices([q + 12 for q in c], a, long, 120) + real.chord(ORGAN, (low, low + 12, c[0]), a, long, 72) + real.chord(BRASS, c[:3], a, beat * 1.3, 120) + real.chord(BRASS, c[:3], a + beat * 2.5, beat * 1.2, 112)
                notes += [(a, 4, KIT, 49, 96)] if k % 2 == 0 else []
        t += bar
        k += 1
    # the tune, once everybody plays: first violins and trumpets
    for p, nx in zip(parts, parts[1:] + [{"t": end}]):
        if p["level"] >= 3:
            at, i = p["t"], 0
            while at < min(nx["t"], end) - .1:
                key, n = TUNE[i % len(TUNE)]
                long = min(n * beat, end - at)
                notes += [(at, long * .97, VIOL, key + 12, 122, -.4), (at, long * .97, VIOL, key, 112, -.2), (at, long * .97, TRUMP, key, 104, .35), (at, long * .97, HORN, key - 12, 116, -.5)]
                at, i = at + n * beat, i + 1
    # a swell into each bigger part, and everybody's stroke on it
    for a_, b in zip([{"t": -9, "level": 0}] + parts, parts):
        if b["level"] > a_["level"] and b["t"] > .8:
            s = min(1.8, b["t"])
            low, c = WAY[int(round((b["t"] - hit) / bar)) % 8]
            notes += real.chord(TREM, [q + 12 for q in c], b["t"] - s, s, 118, .2, (5, 127)) + real.voices(c[1:], b["t"] - s, s, 110, (5, 120)) + [(g, .1, TIMP, low + 12, int(40 + 80 * (g - b["t"] + s) / s)) for g in np.arange(b["t"] - s, b["t"] - .02, .075)]
            notes += real.chord(BRASS, c, b["t"], .4, 124) + real.chord(TROMB, (low + 12, low + 24), b["t"], .6, 126, .3) + [(b["t"], 3, KIT, 49, 104), (b["t"], 2, BD, 36, 127), (b["t"], 2, TAIKO, 33, 127)]
    if plan.get("end"):
        # the last chord, left to ring
        big = max(p["level"] for p in parts)
        notes += real.chord(SLOW, (38, 50, 57, 62, 65), end, 2.2, 90) + [(end, 3, BTREM, 38, 90), (end, 2, BD, 36, 120), (end, 2, TAIKO, 33, 124), (end, 2, TIMP, 38, 118)]
        if big >= 2:
            notes += real.chord(BRASS, (38, 50, 57, 62), end, .5, 124) + real.chord(TROMB, (38, 45), end, .9, 122, .3) + real.voices((57, 62, 65, 69), end, 2., 115)
    notes = [n for n in notes if n[0] >= 0 and n[1] > .02]
    x = real.play(notes, seconds + 4, True, .35)
    # (low and close together: a little less mud, a little more bow)
    f = np.maximum(np.fft.rfftfreq(x.shape[1], 1 / real.SR), 1)
    db = np.interp(np.log(f), np.log([20, 45, 120, 300, 900, 2500, 6000, 16000]), [-12, -2, 0, -1.5, 0, 2, 3, 1])
    return real.norm(np.array([np.fft.irfft(np.fft.rfft(c) * 10 ** (db / 20), x.shape[1]) for c in x]))
