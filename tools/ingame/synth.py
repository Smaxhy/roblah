"""The sound of an in-game video, made from nothing: python3 tools/ingame/synth.py DIR OUT.wav

DIR/head.json holds every Sound the game's code played (tools/ingame/play): its name, when, where, how loud,
how fast. The recordings themselves are Roblox's and can't be had here, so each NAME gets a stand-in made
below, by what the name says ("fire.explode": fire and an explosion). Place and distance to the camera give
left/right, loudness and how much of the hall is heard. Under it lies music made here too (our own notes).

numpy only. 48 kHz, stereo, about -16 LUFS, never over -1 dB."""
import glob
import json
import os
import re
import sys
import wave
import zlib

import numpy as np

import filmsynth

SR = 48000
RNG = np.random.default_rng(11)


# ── the tools ────────────────────────────────────────────────────────────────
def n_of(s):
    return max(8, int(s * SR))


def t_of(s):
    return np.arange(n_of(s)) / SR


def noise(s, rng=None):
    return (rng or RNG).standard_normal(n_of(s))


def band(x, lo, hi, soft=.35):
    """only what lies between lo and hi (Hz), with soft edges"""
    f = np.fft.rfftfreq(len(x), 1 / SR)
    lf = np.log2(np.maximum(f, 1))
    m = np.ones_like(f)
    if lo > 20:
        m *= 1 / (1 + np.exp(-(lf - np.log2(lo)) / (soft * .35)))
    if hi < SR / 2 - 100:
        m *= 1 / (1 + np.exp((lf - np.log2(hi)) / (soft * .35)))
    return np.fft.irfft(np.fft.rfft(x) * m, len(x))


def env(s, a=.005, d=None, curve=4., hold=0.):
    """up in a seconds, down over the rest"""
    n, na, nh = n_of(s), max(1, int(a * SR)), int(hold * SR)
    e = np.ones(n)
    e[:min(na, n)] = np.linspace(0, 1, min(na, n)) ** 1.5
    k = np.arange(max(0, n - na - nh)) / max(1, (d or (s - a - hold)) * SR)
    e[na + nh:] = np.exp(-curve * k)[:max(0, n - na - nh)]
    f = min(n, int(.008 * SR))
    e[-f:] *= np.linspace(1, 0, f)
    return e


def bell(s, at=.45, up=2., down=2.5):
    x = np.linspace(0, 1, n_of(s))
    return np.where(x < at, (x / at) ** up, np.clip((1 - x) / (1 - at), 0, 1) ** down)


def glide(f0, f1, s, k=5., phase=0.):
    """a sine that falls (or climbs) from f0 to f1, fast at first"""
    t = np.linspace(0, 1, n_of(s))
    f = f1 + (f0 - f1) * np.exp(-k * t)
    return np.sin(2 * np.pi * np.cumsum(f) / SR + phase)


def moving(s, centre, wide=.5, rng=None, tilt=0.):
    """noise whose pitch moves: centre(x 0..1) -> Hz; wide in octaves"""
    n, w, hop = n_of(s), 2048, 512
    out, win = np.zeros(n + w * 2), np.hanning(w)
    f = np.maximum(np.fft.rfftfreq(w, 1 / SR), 1)
    r = rng or RNG
    for i in range(0, n + w, hop):
        c = centre(min(1, max(0, (i - w / 2) / max(1, n))))
        m = np.exp(-.5 * ((np.log2(f) - np.log2(c)) / wide) ** 2) * (f / 1000) ** tilt
        m /= np.sqrt((m ** 2).mean()) + 1e-9
        out[i:i + w] += np.fft.irfft(np.fft.rfft(r.standard_normal(w)) * m, w) * win
    return out[w // 2:w // 2 + n] * .5


def modes(s, freqs, amps, decays, rng=None):
    """a struck thing: its own tones, each dying at its own speed"""
    t, out = t_of(s), np.zeros(n_of(s))
    r = rng or RNG
    for f, a, d in zip(freqs, amps, decays):
        if f < SR * .45:
            out += a * np.sin(2 * np.pi * f * t + r.uniform(0, 6.28)) * np.exp(-t / d)
    return out


def drive(x, k=2.):
    return np.tanh(x * k) / np.tanh(k)


def mix(*parts):
    """(sound, level, when) ... laid over each other"""
    n = max(len(p[0]) + int((p[2] if len(p) > 2 else 0) * SR) for p in parts)
    out = np.zeros(n)
    for p in parts:
        at = int((p[2] if len(p) > 2 else 0) * SR)
        out[at:at + len(p[0])] += p[0] * p[1]
    return out


def norm(x, to=1.):
    m = np.abs(x).max()
    return x * (to / m) if m > 1e-9 else x


def slow(s, rate, rng, lo=0., hi=1.):
    """a slow wander between lo and hi"""
    k = max(3, int(s * rate) + 3)
    p = rng.uniform(lo, hi, k)
    x = np.linspace(0, k - 2, n_of(s))
    i = x.astype(int)
    f = x - i
    f = f * f * (3 - 2 * f)
    return p[i] * (1 - f) + p[i + 1] * f


# ── what things sound like ───────────────────────────────────────────────────
def whoosh(r, s=.35, top=1800, low=350, weight=.4, edge=0.):
    peak = r.uniform(.38, .5)
    air = moving(s, lambda x: low + (top - low) * np.exp(-((x - peak) / .22) ** 2), .55, r) * bell(s, peak, 2.2, 2.4)
    out = mix((norm(air), 1), (norm(moving(s, lambda x: 160 + 260 * np.exp(-((x - peak) / .3) ** 2), .6, r) * bell(s, peak)), weight))
    if edge:
        ring = modes(s, r.uniform(.97, 1.03) * np.array([3150, 4720, 6900, 8800]), [1, .8, .6, .4], [.09, .07, .05, .04], r)
        hiss = moving(s, lambda x: 4200 + 3800 * np.exp(-((x - peak) / .16) ** 2), .4, r) * bell(s, peak, 3, 4)
        out = mix((out, 1), (norm(hiss), edge * .55), (norm(ring), edge * .12, s * peak * .8))
    return out


def crack(r, s=.09, lo=700, hi=9000):
    return norm(drive(band(noise(s, r), lo, hi) * env(s, .0006, curve=7), 3))


def thud(r, s=.28, f=130, to=48, skin=.4):
    return mix((glide(f, to, s, 7) * env(s, .002, curve=5), 1), (norm(band(noise(.07, r), 180, 1400) * env(.07, .001, curve=6)), skin))


def sub(s=1.8, f=95, to=27, k=5):
    x = glide(f, to, s, k) * env(s, .004, curve=3.4)
    return norm(drive(x, 1.7))


def rumble(r, s=2.5, lo=28, hi=190, curve=3.):
    return norm(band(noise(s, r), lo, hi) * env(s, .03, curve=curve) * slow(s, 9, r, .55, 1))


def debris(r, s=1.6, count=38, lo=180, hi=2600, start=.05):
    out = np.zeros(n_of(s + .2))
    for _ in range(count):
        at = start + (s - start) * r.beta(1.1, 2.6)
        d = r.uniform(.015, .07)
        f = np.exp(r.uniform(np.log(lo), np.log(hi)))
        g = band(noise(d, r), f * .6, f * 1.7) * env(d, .001, curve=6) + modes(d, [f, f * 1.7], [.5, .3], [.012, .008], r)
        i = int(at * SR)
        out[i:i + len(g)] += norm(g) * r.uniform(.2, 1) ** 2 * (1 - at / s * .75)
    return norm(out)


def boom(r, size=1.):
    s = 1.5 + size * 1.3
    return mix(
        (sub(s, 88 + 30 / size, 30 - 4 * min(1.6, size), 4.5), 1), (crack(r, .14, 300, 7000), .75), (norm(drive(band(noise(.6, r), 60, 900) * env(.6, .002, curve=4.5), 2.4)), .8),
        (rumble(r, s, 30, 240, 2.6), .6), (debris(r, s * .8, int(26 * size) + 10), .26, .06), (norm(moving(s * .7, lambda x: 900 * (1 - x) + 160, .8, r) * env(s * .7, .02, curve=3)), .3, .03))


def roar_fire(r, s=1., low=240, high=1500):
    b = moving(s, lambda x: high * np.exp(-1.8 * x) + low, .8, r, -.25) * slow(s, 17, r, .45, 1)
    b = norm(b) + .55 * norm(band(noise(s, r), 60, 320) * slow(s, 13, r, .4, 1))
    c = np.zeros(n_of(s))
    for _ in range(int(46 * s)):
        i = r.integers(0, max(1, n_of(s) - 700))
        g = noise(.004, r) * env(.004, .0003, curve=6)
        c[i:i + len(g)] += g * r.uniform(.2, 1) ** 3
    return norm(b * bell(s, .22, 1.2, 1.5)) * .9 + norm(band(c, 1500, 12000)) * .28 * bell(s, .3, .8, 1.)


def glass(r, s=1.1, count=26, lo=1700, hi=9500, first=.5):
    out = np.zeros(n_of(s + .4))
    for i in range(count):
        at = 0 if i < 4 else r.beta(1.0, 3.) * s
        f = np.exp(r.uniform(np.log(lo), np.log(hi)))
        d = r.uniform(.05, .3)
        g = modes(d, [f, f * 1.51, f * 2.31], [1, .5, .3], [d * .3, d * .2, d * .12], r)
        k = int(at * SR)
        out[k:k + len(g)] += g * r.uniform(.15, 1) ** 1.6
    return mix((norm(out), 1), (crack(r, .06, 2500, 12000), first))


def spark(r, s=.5, low=1500, high=9000):
    n = n_of(s)
    gate = np.zeros(n)
    i = 0
    while i < n:
        k = int(r.uniform(.0015, .012) * SR)
        gate[i:i + k] = r.uniform(.1, 1) ** 2
        i += k + int(r.exponential(.007) * SR)
    x = norm(band(noise(s, r), low, high) * gate)
    t = t_of(s)
    buzz = drive(np.sign(np.sin(2 * np.pi * 118 * t + 3 * np.sin(2 * np.pi * 31 * t))) * gate, 1)
    return norm(x + .45 * norm(band(buzz, 200, 3800)))


def thunder(r, s=4.):
    out = mix((crack(r, .22, 500, 9000), 1), (norm(spark(r, .3)), .6), (sub(2.2, 80, 26), .8, .02))
    roll = band(noise(s, r), 30, 420) * env(s, .05, curve=2.6) * slow(s, 5, r, .15, 1) ** 1.6
    return mix((out, 1), (norm(roll), .95, .05))


def bell_(r, f=880, s=1.8, bright=1.):
    return norm(modes(s, f * np.array([1, 2, 2.76, 4.07, 5.4, 6.8]), [1, .55 * bright, .5 * bright, .3 * bright, .2 * bright, .12 * bright], np.array([1, .7, .5, .35, .22, .16]) * s * .33, r) * env(s, .002, curve=1.2))


def chimes(r, s=1.6, count=9, base=1174.7, up=True):
    scale = [1, 9 / 8, 5 / 4, 3 / 2, 5 / 3, 2, 9 / 4, 5 / 2, 3, 10 / 3, 4]
    ks = sorted(r.choice(len(scale), min(count, len(scale)), replace=False))
    if not up:
        ks = ks[::-1]
    return norm(mix(*[(bell_(r, base * scale[k], .9, .5), r.uniform(.4, 1) * (1 - .4 * i / len(ks)), i * s * .5 / len(ks)) for i, k in enumerate(ks)]))


FORM = {"ah": [(730, 1, 90), (1090, .5, 110), (2440, .25, 160), (3300, .15, 220)], "oh": [(520, 1, 80), (880, .45, 100), (2400, .12, 160), (3200, .07, 220)], "oo": [(310, 1., 90), (760, .35, 120), (2300, .03, 300)], "ee": [(320, 1, 70), (2200, .4, 150), (2900, .3, 200), (3500, .12, 240)]}


def voice(f0, s, vowel="ah", r=None, breath=.05, people=5):
    """people singing one note"""
    r = r or RNG
    t, out = t_of(s), np.zeros(n_of(s))
    for _ in range(people):
        vib = 1 + .006 * np.sin(2 * np.pi * r.uniform(4.6, 5.8) * t + r.uniform(0, 6)) * np.clip(t / .5, 0, 1) + r.normal(0, .003)
        ph = 2 * np.pi * np.cumsum(f0 * vib) / SR + r.uniform(0, 6)
        for k in range(1, int(min(28, 5200 / f0)) + 1):
            f = f0 * k
            a = sum(g * np.exp(-.5 * ((f - c) / (w * 1.6)) ** 2) for c, g, w in FORM[vowel]) + .015
            out += a / k ** .35 * np.sin(k * ph + r.uniform(0, 6))
    out = norm(out) + breath * norm(band(noise(s, r), 900, 6000))
    return out


def choir(r, s=2.4, chord=(146.83, 220., 293.66, 349.23, 440.), vowel="ah", a=.35):
    e = np.clip(t_of(s) / a, 0, 1) ** 1.3 * np.clip((s - t_of(s)) / (s * .45), 0, 1) ** 1.4
    return norm(sum(voice(f, s, vowel, r, people=3) / (1 + i * .15) for i, f in enumerate(chord))) * e


def growl(r, s=.9, f0=72, size=1., noise_=.5, fall=.25, formants=((420, 1, 160), (980, .6, 220), (2100, .3, 400))):
    """a beast's throat"""
    t = t_of(s)
    f = f0 * (1 + .12 * np.sin(np.pi * np.linspace(0, 1, len(t))) - fall * np.linspace(0, 1, len(t)) ** 2) * (1 + .05 * slow(s, 24, r, -1, 1))
    ph = np.cumsum(f) / SR
    pulse = (1 - 2 * (ph % 1)) + .7 * (1 - 2 * ((ph * .5) % 1))
    pulse *= .55 + .45 * slow(s, 34, r, 0, 1)
    x = norm(pulse) + noise_ * norm(noise(s, r)) * (.4 + .6 * (ph % 1))
    X, fr = np.fft.rfft(x), np.fft.rfftfreq(len(x), 1 / SR)
    m = sum(g * np.exp(-.5 * ((fr - c / size) / (w / size * 1.5)) ** 2) for c, g, w in formants) + .25 * np.exp(-fr / (180 / size)) + .01
    return norm(drive(norm(np.fft.irfft(X * m, len(x))), 2.2) * bell(s, .25, .7, 1.4))


def breath(r, s=.6, lo=2500, hi=8000):
    return norm(moving(s, lambda x: lo + (hi - lo) * np.sin(np.pi * x), .6, r) * bell(s, .3, 1, 2) * slow(s, 26, r, .5, 1))


def metal(r, s=.7, f=900, bright=1., count=9):
    fs = f * np.sort(r.uniform(1, 9, count))
    return norm(modes(s, fs, r.uniform(.4, 1, count) * bright, r.uniform(.05, .3, count) * s, r))


def clang(r, s=.8, f=1100):
    return mix((metal(r, s, f), .8), (crack(r, .03, 2500, 12000), .7), (thud(r, .12, 260, 120, .3), .5))


def rise(r, s=1.2, f0=110, f1=440, air=.6):
    t = np.linspace(0, 1, n_of(s))
    f = f0 * (f1 / f0) ** (t ** 1.6)
    ph = np.cumsum(f) / SR
    x = sum((1 - 2 * ((ph * d) % 1)) for d in (1, 1.005, .995, 1.5, 2.01))
    x = moving_filter(norm(x), lambda k: 400 + 5200 * k ** 2)
    return norm(norm(x) * t ** 1.5 + air * norm(moving(s, lambda k: 500 + 6500 * k ** 1.7, .5, r)) * t ** 2) * np.concatenate([np.ones(n_of(s) - n_of(.02)), np.linspace(1, 0, n_of(.02))])


def moving_filter(x, cut):
    n, w, hop = len(x), 2048, 512
    out, win = np.zeros(n + 2 * w), np.hanning(w)
    f = np.fft.rfftfreq(w, 1 / SR)
    p = np.concatenate([np.zeros(w // 2), x, np.zeros(w * 2)])
    for i in range(0, n + w // 2, hop):
        c = cut(min(1, i / max(1, n)))
        out[i:i + w] += np.fft.irfft(np.fft.rfft(p[i:i + w] * win) / (1 + (f / c) ** 4), w)
    return out[w // 2:w // 2 + n] * .5


def bubbles(r, s=.8, count=22, lo=260, hi=1400):
    out = np.zeros(n_of(s + .1))
    for _ in range(count):
        d = r.uniform(.02, .09)
        f = np.exp(r.uniform(np.log(lo), np.log(hi)))
        g = glide(f, f * r.uniform(1.4, 2.2), d, -1.2) * env(d, .004, curve=4)
        i = int(r.uniform(0, s - d) * SR)
        out[i:i + len(g)] += g * r.uniform(.2, 1)
    return norm(out)


def splash(r, s=.9, big=1.):
    return mix((norm(moving(s, lambda x: 2600 * np.exp(-1.6 * x) + 500, .9, r) * env(s, .01, curve=4)), 1), (bubbles(r, s), .35, .08), (thud(r, .3, 120, 50), .5 * big))


def step(r, kind="hard"):
    lo, hi, s = {"metal": (900, 5000, .12), "wood": (200, 1600, .11), "grass": (1200, 6500, .15), "sand": (900, 5000, .16), "snow": (700, 3500, .18), "water": (500, 4000, .2), "dirt": (250, 2400, .13)}.get(kind, (350, 3200, .1))
    return mix((norm(band(noise(s, r), lo, hi) * env(s, .003, curve=5)), .6), (thud(r, .1, 150, 70, .2), .8), (norm(band(noise(s, r), lo, hi) * env(s, .004, curve=6)), .25, .05))


def tick(r, f=2100, s=.05):
    return norm(modes(s, [f, f * 2.02], [1, .35], [.009, .005], r) + .5 * band(noise(s, r), 2500, 9000) * env(s, .0005, curve=12))


def note(f, s=.5, r=None):
    t = t_of(s)
    return (np.sin(2 * np.pi * f * t) + .35 * np.sin(4 * np.pi * f * t) + .12 * np.sin(6 * np.pi * f * t)) * env(s, .004, curve=5)


def drone(r, s, f=55, cut=500):
    t = t_of(s)
    x = sum((1 - 2 * ((f * d * t + r.uniform()) % 1)) for d in (1, 1.006, .994, 1.5, 2.003, .5))
    return norm(band(norm(x) * slow(s, .8, r, .6, 1), 20, cut))


def back(x):
    return x[::-1].copy()


# ── the names ────────────────────────────────────────────────────────────────
LOOP = 6. # (seconds a looped one lasts before it goes round)


def fold(x, s):
    """a bed without a beginning: what is longer than s goes on over its start"""
    n = n_of(s)
    out = x[:n].copy()
    rest = x[n:2 * n]
    out[:len(rest)] += rest
    return out


def make(name, looped, r):
    """a sound for this name -> (samples, how loud its kind is, how much hall)"""
    n = name.lower().split(":")[-1] if ":" in name else name.lower()
    cinema = filmsynth.film(n, looped, r, sys.modules[__name__])
    if cinema:
        return cinema
    p = re.split(r"[._ \-]", n)
    has = lambda *w: any(x in p for x in w)
    inn = lambda *w: any(x in n for x in w)
    big = has("big", "heavy", "giant", "boss", "ult") or inn("deepboom", "bigboom")
    u = r.uniform
    # what builds up to its own last moment
    if has("whiteout"):
        k = 2.8
        up = np.linspace(0, 1, n_of(k)) ** 2.2
        return mix((norm(moving(k, lambda x: 260 + 5200 * x ** 2.5, .7, r)) * up, .8), (rise(r, k, 73, 294, .8), .8), (norm(back(choir(r, k, (293.7, 440, 587.3), "ah", 1.6))), .5), (norm(back(cymbal(r, k))) * up, .4)), .8, .5
    if inn("suck", "reverse"):
        k = 1.3
        up = np.linspace(0, 1, n_of(k)) ** 1.8
        return mix((norm(moving(k, lambda x: 180 + 2400 * x ** 2, .8, r)) * up, 1), (norm(back(rumble(r, k))), .4), (glide(48, 118, k, -1) * up, .4)), 1., .45
    if has("march"):
        return mix(*[(step(r, "stone"), .5 + .5 * (i % 2), i * .3 + u(0, .02)) for i in range(int((LOOP if looped else 3) / .3) - 1) for _ in range(3)]), .6, .3
    # places: a bed that goes on
    if has("amb") or (looped and not has("ab", "gate", "beam")):
        s = LOOP
        wind = norm(moving(s, lambda x: 300 + 160 * np.sin(6.283 * x), .7, r) * slow(s, .7, r, .5, 1))
        if has("lava", "fire"):
            return mix((norm(band(noise(s, r), 30, 160) * slow(s, 3, r, .5, 1)), .7), (norm(roar_fire(r, s)[:n_of(s)]), .3), (bubbles(r, s, 26, 90, 380), .3)), .5, .25
        if has("cave", "drips", "eerie", "evil", "space", "underwater"):
            return mix((wind, .5), (drone(r, s, 49, 260), .4), *[(bell_(r, u(1300, 2600), .5, .2), .1, u(0, s - .6)) for _ in range(4)]), .45, .6
        if has("choir"):
            return fold(mix((choir(r, s, a=1.5), 1), (choir(r, s, a=1.5), 1, s / 2)), s), .45, .7
        if has("thunder"):
            return mix((wind, .4), (norm(band(noise(s, r), 25, 140) * slow(s, 1.2, r, .15, 1)), .8), *[(rumble(r, 1.8, 40, 420), u(.3, .6), u(0, s - 1.9)) for _ in range(3)]), .6, .6
        if has("forest"):
            return mix((norm(band(noise(s, r), 1800, 7000) * slow(s, 1.5, r, .15, 1)), .5), (wind, .4), *[(glide(u(2400, 3400), u(2600, 4200), .09) * env(.09, .01), .06, u(0, s - .3)) for _ in range(9)]), .4, .35
        if has("lap"):
            # (waves coming in, one over the other)
            return fold(mix((wind, .15), *[(norm(band(noise(2.2, r), 220, 3200 + 900 * k)) * np.sin(np.linspace(0, np.pi, n_of(2.2))) ** 2, u(.4, .7), k * 1.05 + u(0, .3)) for k in range(6)]), s), .5, .3
        if has("rain", "water", "harbor"):
            return norm(band(noise(s, r), 700, 9000) * slow(s, 2, r, .7, 1)), .35, .2
        if has("ice", "cold"):
            return mix((norm(moving(s, lambda x: 900 + 500 * np.sin(6.283 * x), .5, r)), .5), (wind, .5), (chimes(r, s, 5, 1567), .08)), .45, .5
        if has("crowd", "arena"):
            return norm(sum(growl(r, s, u(110, 240), .8, .9) for _ in range(5))) * .7, .4, .5
        if has("machine", "gears", "hum"):
            return mix((drone(r, s, 58, 700), .8), *[(clang(r, .3, u(500, 900)), .12, k * .5) for k in range(int(s * 2) - 1)]), .4, .4
        return wind, .4, .3
    if has("warp"):
        return mix((norm(back(rumble(r, 1., 60, 900))), .7), (norm(glide(90, 620, 1.1, 1.6) * bell(1.1, .7)), .35), (boom(r, 1.1), .7, .95)), 1.2, .6
    if inn("crabroar"):
        return mix((growl(r, 1.3, 64, 1.7, 1.1, .3), 1), (debris(r, 1.1, 40, 700, 4000), .45), (sub(1.3, 70, 32), .4)), 1.2, .45
    if n == "gt_open":
        return mix((norm(back(rumble(r, 1.2))), .5), (boom(r, 1.5), .9, .5), (choir(r, 2.6, (73.4, 110, 146.8), "oh", .2), .35, .5)), 1.4, .6
    if has("sonic"):
        return mix((crack(r, .08, 900, 12000), .8), (whoosh(r, .8, 3200, 240, 1.), 1), (boom(r, 1.3), .8, .03)), 1.3, .5
    if has("beam") and has("start"):
        return mix((crack(r, .06, 1200, 11000), .6), (rise(r, .7, 130, 520, .5), .8), (thud(r, .4, 150, 42), .7)), 1.1, .4
    if has("gate"):
        if has("hum"):
            return drone(r, LOOP, 52, 600), .7, .4
        if has("open", "surge", "break", "quake", "down", "whomp", "red"):
            return mix((boom(r, 1.5), 1), (choir(r, 2.6, (73.4, 110, 146.8, 174.6), "oh", .2), .4, .1), (norm(back(rumble(r, 1.2))), .3)), 1.5, .6
        return mix((whoosh(r, 1.1, 1500, 180, .8), 1), (sub(1.4, 90, 32), .5, .3)), 1., .5
    # monsters
    beast = {"goblin": (150, 1.0, .5), "orc": (82, 1.3, .5), "humanoid": (120, 1.05, .6), "giant": (46, 1.9, .5), "beast": (88, 1.2, .55), "undead": (98, 1.15, 1.), "demon": (56, 1.6, .7), "golem": (40, 1.9, .8), "dragon": (48, 1.8, .7), "reptile": (76, 1.3, .9), "monster": (70, 1.4, .6), "boss": (42, 2., .7), "elemental": (60, 1.5, 1.)}
    for k, (f, size, air) in beast.items():
        if has(k):
            if has("step", "smash", "quake", "crash", "slam"):
                return mix((thud(r, .5, 95, 34, .5), 1), (debris(r, .7, 16), .3)), 1.2, .35
            if has("crack", "crumble", "grind", "debris", "avalanche"):
                return mix((debris(r, 1.4, 50, 120, 2200), 1), (rumble(r, 1.4), .6), (crack(r), .5)), 1.1, .35
            if has("boom", "blast"):
                return boom(r, 1.4), 1.5, .45
            if has("metal"):
                return clang(r, 1.1, 500), 1., .4
            if has("hiss", "whisper"):
                return mix((breath(r, u(.5, .8)), 1), (growl(r, .5, f, size, 1.4), .3)), .8, .3
            if has("hurt", "grunt", "stutter", "groan"):
                return growl(r, u(.28, .42), f * 1.25, size * .95, air, .45), .95, .25
            if has("die", "death", "wail"):
                return growl(r, 1.3, f * 1.15, size, air, .6), 1., .45
            if has("roar", "attack", "voice"):
                s = 1.7 if k in ("dragon", "boss", "giant", "golem") else .8
                return mix((growl(r, s, f * 1.1, size, air, .3), 1), (growl(r, s, f * 1.63, size * .8, air, .35), .5), (sub(s, 70, 34) if s > 1 else thud(r), .35)), 1.25 if s > 1 else 1., .4
            return growl(r, u(.8, 1.2), f, size, air), .9, .3
    if has("ghost"):
        return mix((breath(r, 1.1, 500, 1500), 1), (choir(r, 1.1, (196, 233), "oh", .3), .3)), .8, .6
    if has("insect", "spider"):
        t = t_of(.6)
        return norm(band(np.sign(np.sin(2 * np.pi * (170 + 30 * np.sin(40 * t)) * t)) * slow(.6, 40, r), 700, 6000) + .5 * breath(r, .6)[:n_of(.6)]), .7, .2
    if has("slime"):
        return mix((bubbles(r, .4, 12, 150, 700), 1), (norm(moving(.35, lambda x: 900 - 500 * x, .5, r) * env(.35, .01)), .6)), .8, .2
    if has("flier"):
        return mix((growl(r, .6, 420, .55, .6), 1), (whoosh(r, .3, 700, 150), .5)), .9, .35
    if has("plant", "aquatic"):
        return mix((debris(r, .7, 24, 500, 5000), 1), (whoosh(r, .6, 2500, 700), .4)), .7, .25
    if has("step", "steps"):
        return step(r, p[-1]), .55, .1
    # moves and the elements
    wind_up = has("windup", "charge") or inn("rise", "powerup", "synthup")
    el = next((e for e in ("fire", "frost", "volt", "wind", "earth", "water", "holy", "void", "arcane", "venom", "life", "sonic", "steel", "energy") if e in p), None)
    if looped or (has("beam") and not has("start")):
        s = 2.5
        core = {"fire": lambda: roar_fire(r, s), "volt": lambda: spark(r, s), "water": lambda: splash(r, s), "holy": lambda: choir(r, s, a=.1), "wind": lambda: whoosh(r, s, 1400, 500)}.get(el, lambda: rise(r, s, 180, 200))()
        return mix((norm(core[:n_of(s)]), .8), (drone(r, s, 73, 1600), .5), (norm(band(noise(s, r), 2000, 9000) * slow(s, 20, r)), .2)), .9, .35
    if wind_up:
        s = 1.5 if big else 1.
        add = {"fire": lambda: back(roar_fire(r, s)), "volt": lambda: spark(r, s) * np.linspace(.1, 1, n_of(s)), "holy": lambda: choir(r, s, a=s * .7), "earth": lambda: back(rumble(r, s)), "frost": lambda: chimes(r, s, 8, 1396), "void": lambda: back(drone(r, s, 44, 900) * env(s, .01, curve=3)), "water": lambda: bubbles(r, s)}.get(el, lambda: back(whoosh(r, s, 2400, 300)))()
        return mix((rise(r, s, 82, 330), .55), (norm(add), .8), (norm(back(sub(s, 70, 30))), .4)), .95, .4
    if has("thunder") or inn("thunder", "lightning"):
        return thunder(r), 1.5, .5
    if el == "fire":
        if has("explode", "burst"):
            return mix((boom(r, 1.3), 1), (roar_fire(r, 1.6), .75, .03)), 1.45, .4
        if has("sizzle"):
            return norm(band(noise(.9, r), 3000, 12000) * env(.9, .02) * slow(.9, 40, r, .3, 1)), .5, .15
        return mix((roar_fire(r, .8), 1), (whoosh(r, .5, 900, 180, .8), .5), (thud(r, .3), .4)), 1.05, .3
    if el == "frost":
        return mix((glass(r, .9), 1), (thud(r, .25, 150, 60), .4), (norm(moving(.8, lambda x: 5000 - 2500 * x, .7, r) * env(.8, .02)), .25)), .95, .4
    if el == "volt":
        return mix((spark(r, .5) * env(.5, .001, curve=3), 1), (crack(r, .07, 1500, 12000), .8), (thud(r, .3, 160, 45), .6)), 1.1, .35
    if el == "wind":
        return mix((whoosh(r, .9 if big else .6, 1500, 260, .9), 1), (sub(.8, 80, 36), .4 if big else .15, .15)), .95, .3
    if el == "earth":
        if has("scrape", "crack"):
            return mix((debris(r, .8, 34, 150, 2600), 1), (crack(r, .1, 300, 5000), .8), (thud(r, .3, 110, 45), .7)), 1., .3
        return mix((boom(r, 1.), .8), (debris(r, 1.5, 60, 110, 2200), .8, .04)), 1.3, .35
    if el == "water":
        return splash(r, 1.), .95, .3
    if el == "holy":
        if has("ding", "chime"):
            return bell_(r, u(1040, 1180), 1.8), .7, .5
        return mix((choir(r, 2.2, a=.15), 1), (chimes(r, 1.5), .4)), .95, .6
    if el == "void":
        if has("boom", "blast"):
            return mix((boom(r, 1.3), 1), (norm(back(drone(r, .7, 41, 1200))), .5)), 1.4, .5
        if has("whisper"):
            return mix((breath(r, .8, 1200, 5000), 1), (breath(r, .7, 900, 3500), .7, .2)), .6, .6
        s = 1.1
        return mix((norm(back(rumble(r, s, 40, 500))), .8), (norm(drone(r, s, 46, 900) * np.linspace(0, 1, n_of(s)) ** 2), .7), (sub(.9, 70, 28), .6, s * .9)), 1.1, .5
    if el == "arcane" or has("magic", "spell"):
        t = t_of(.8)
        fm = np.sin(2 * np.pi * 520 * t + 6 * np.exp(-4 * t) * np.sin(2 * np.pi * 730 * t)) * env(.8, .003, curve=4)
        return mix((norm(fm), .5), (chimes(r, .9, 7, 1318, u() > .5), .5), (whoosh(r, .5, 3000, 500, .5), .6), (thud(r, .35, 140, 45), .8 if has("burst", "blast", "hit") else .2), (crack(r), .5 if has("burst", "blast", "hit") else 0)), 1., .45
    if el == "venom":
        return mix((bubbles(r, .7, 20, 140, 800), 1), (breath(r, .6, 2500, 7000), .5)), .8, .25
    if has("heal", "buff") or el == "life" or inn("shimmer", "sparkle", "aura", "flourish.magic"):
        return mix((chimes(r, 1.4, 9, 1046.5), .8), (choir(r, 1.5, (293.7, 440, 587.3), "oh", .2), .4), (rise(r, .5, 220, 660, .5), .25)), .8, .5
    # hits and swings
    if has("hit", "clang", "clink") or inn("collide", "sledge", "punch", "body", "boxing"):
        if has("blade", "knife", "thrust", "sword", "metal"):
            return mix((crack(r, .06, 1800, 12000), .9), (metal(r, .5, u(1500, 2100), 1, 8), .38), (thud(r, .22, 170, 58, .6), 1), (norm(band(noise(.13, r), 400, 3500) * env(.13, .001, curve=6)), .6)), 1.1, .25
        if has("heavy", "blunt", "shield", "fist") or big or inn("sledge"):
            return mix((thud(r, .4, 150, 40, .8), 1), (crack(r, .08, 500, 6000), .8), (sub(.7, 90, 34), .5), (debris(r, .4, 10), .2, .03), (metal(r, .4, 700), .16)), 1.25, .3
        if has("arrow", "bolt"):
            return mix((thud(r, .15, 240, 90, 1), 1), (crack(r, .04, 1500, 9000), .8)), .9, .2
        return mix((thud(r, .26, 170, 55, .7), 1), (crack(r, .06, 900, 9000), .7), (norm(band(noise(.12, r), 300, 3000) * env(.12, .001, curve=6)), .5)), 1.05, .25
    if has("boom", "nova", "slam", "launch", "impact", "meteor", "explode", "quake", "bassdrop", "cannon", "mortar") or inn("boom", "impact", "meteor"):
        return boom(r, 1.7 if big or has("cine", "nova", "impact") else 1.15), 1.55, .45
    if has("drop"):
        return mix((norm(glide(520, 34, 1.4, 3.2) * env(1.4, .01, curve=1.6)), .7), (sub(1.6, 70, 26), 1, .55)), 1.2, .4
    if has("crack", "debris", "smack", "snap"):
        return mix((debris(r, .9, 36), .9), (crack(r, .1, 400, 7000), .9), (thud(r), .6)), 1., .3
    if has("stinger", "gong", "horn", "alarm", "siren"):
        if has("gong"):
            return norm(modes(3.5, 98 * np.array([1, 1.52, 2.07, 2.61, 3.4, 4.3, 5.9]), [1, .8, .7, .5, .4, .3, .2], [1.3, 1.1, .9, .7, .5, .4, .3], r)), 1., .6
        return mix((choir(r, 2.2, (110, 146.8, 220, 293.7), "ah", .05), .7), (boom(r, 1.2), .8), (norm(rise(r, .9, 98, 147, .3)), .3)), 1.3, .6
    if has("blade", "knife", "thrust", "whip", "thrown", "sword", "slash", "lunge") or inn("slash", "lunge"):
        if has("draw", "unsheath"):
            return mix((norm(moving(.5, lambda x: 2500 + 5000 * x, .3, r) * bell(.5, .7)), .7), (metal(r, .7, 2300, 1, 6), .4, .3)), .7, .3
        return whoosh(r, u(.24, .34), u(2300, 3000), 500, .35, 1.), .95, .2
    if has("heavy", "blunt") or has("whoosh") and big:
        return whoosh(r, u(.4, .52), u(1100, 1500), 170, 1.1, .25), 1.1, .25
    if has("bow", "crossbow", "sling"):
        return mix((note(180, .18), .6), (whoosh(r, .2, 3500, 900), 1), (tick(r, 700), .4)), .8, .2
    if has("chain", "armor", "equip", "gear", "rattle"):
        return mix(*[(metal(r, .16, u(1800, 3600), 1, 5), u(.3, 1), u(0, .25)) for _ in range(7)]), .55, .2
    if has("dash", "teleport", "aerial", "flick", "swoosh", "whoosh", "air", "move", "zoom", "sweep", "swipe", "flourish") or inn("whoosh", "swoosh", "swipe", "gust"):
        if n.startswith("ui"):
            return whoosh(r, .25, 2600, 700, .2), .35, .1
        return whoosh(r, u(.3, .42), u(1600, 2300), 300, .7, .2), .9, .25
    if has("bell", "ring", "chimes", "bells", "tree", "crystal", "jingle") or inn("chime", "bell"):
        return bell_(r, u(900, 1300), 1.6), .6, .5
    if has("choir"):
        return choir(r), 1., .6
    if has("glass"):
        return glass(r), .9, .3
    if has("heart"):
        return mix((thud(r, .2, 85, 45, .1), 1), (thud(r, .2, 75, 40, .1), .75, .19)), .9, .05
    if has("magic", "poof", "shield", "ward", "proc", "combo", "release", "parry"):
        return mix((whoosh(r, .35, 2400, 400, .6), .7), (metal(r, .9, 1250, .8, 6), .4), (thud(r, .3), .8), (chimes(r, .7, 5, 1568), .25)), 1., .35
    # the screens' own
    if has("tick", "hover1", "hover2", "hover3", "indicator", "slider"):
        return tick(r, u(1800, 2400)), .3, 0
    if has("negative", "delete", "nomana", "fizzle", "low", "notifylow"):
        return mix((note(233, .2), 1), (note(196, .3), 1, .09)), .4, .05
    if has("toast", "notify", "bubble", "select", "checkpoint", "ready", "pickup", "coins", "purchase", "ping", "victory", "aura", "ui") and not has("click", "click2", "back", "tab", "pop", "paper"):
        return mix((note(659.3, .35), .8), (note(987.8, .5), .7, .08)), .4, .12
    if has("click", "click2", "back", "back2", "tab", "pop", "paper", "switch"):
        return tick(r, u(1100, 1500), .06), .35, 0
    UNKNOWN.add(name)
    return mix((whoosh(r, .35, 1500, 300, .6), .8), (thud(r, .25), .5)), .7, .3


UNKNOWN = set()


# ── the music: our own ───────────────────────────────────────────────────────
# D minor. A string figure under drums; horns in long chords; at the top choir and high strings.
def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def strings(f, s, r, bright=1., short=False):
    t, x = t_of(s), np.zeros(n_of(s))
    for _ in range(6):
        ph = f * (1 + r.normal(0, .0035)) * t + .0009 * np.sin(2 * np.pi * r.uniform(4.8, 6) * t) * f / 5 + r.uniform()
        x += 1 - 2 * (ph % 1)
    x = norm(band(x, f * .8, 1300 + 2200 * bright)) + .1 * norm(band(noise(s, r), 1800, 6000))
    return norm(x) * (env(s, .008, curve=5.5) if short else np.clip(t / .12, 0, 1) * np.clip((s - t) / .18, 0, 1))


def horns(f, s, r, bright=1.):
    t, x = t_of(s), np.zeros(n_of(s))
    for _ in range(4):
        x += 1 - 2 * ((f * (1 + r.normal(0, .003)) * t + r.uniform()) % 1)
    x = moving_filter(norm(x), lambda k: 260 + 1900 * bright * min(1, k * 5) * (1 - .45 * k) + f)
    return norm(x) * np.clip(t / .07, 0, 1) * np.clip((s - t) / .2, 0, 1)


def taiko(r, f=92, s=.9, hard=1.):
    return mix((glide(f * 1.7, f * .62, s, 9) * env(s, .001, curve=5), 1), (norm(band(noise(.09, r), 150, 2400) * env(.09, .0008, curve=6)), .5 * hard), (norm(band(noise(.4, r), 50, 300) * env(.4, .002)), .35))


def cymbal(r, s=2.2):
    return norm(band(noise(s, r), 3500, 15000) * env(s, .003, curve=4.5) + .4 * metal(r, s, 2600, 1, 14))


LONG = 3. # (World.LONG: how long every recording is by the game's clock here)
# the game's cues that have a music of their own here (shared/Hunter/Score: which track is whose)
CUES = {"unlimited": "wings", "skybreaker": "wings", "wayForward": "won", "toPurpose": "won", "toThePeople": "won", "infinite": "won"}
# chords (a low note, a root, three above), the strings' figure, the tune over it
MUSIC = {
    "fight": ([(38, 50, 57, 62, 65), (34, 46, 53, 58, 62), (31, 43, 55, 58, 62), (33, 45, 52, 57, 61)], # Dm, Bb, Gm, A
              [0, 0, 7, 0, 3, 0, 7, 5, 0, 0, 7, 0, 8, 7, 3, 2], [74, 77, 76, 72, 74, 70, 69, 73]),
    # (open and high: fifths, a wall of horns, voices all the way through)
    "wings": ([(35, 47, 59, 62, 66), (43, 55, 59, 62, 67), (38, 50, 57, 62, 66), (33, 45, 57, 61, 64)], # Bm, G, D, A
              [0, 7, 12, 7, 0, 7, 12, 14, 0, 7, 12, 7, 15, 14, 12, 7], [78, 74, 79, 78, 81, 78, 76, 73]),
}


def to_its_top(x):
    """a build-up without what rings on after it"""
    w = n_of(.02)
    e = np.sqrt((x[:len(x) // w * w].reshape(-1, w) ** 2).mean(1))
    k = np.nonzero(e > e.max() * .7)[0][-1] + 1
    return x[:k * w]


def cues(songs, n):
    """which of ours plays when and how loud, out of what the game did with its own songs: { cue: a curve }"""
    t = np.arange(0, n, 441) / SR
    got = {}
    for s in songs:
        v = s["vol"]
        top = max(1e-6, np.percentile([q[1] for q in v], 90))
        c = np.interp(t, [q[0] for q in v], [min(1.15, q[1] / top) for q in v])
        c[t < s["t"]] = 0
        if s.get("stop") is not None:
            c[t > s["stop"]] = 0
        cue = CUES.get(s["name"].replace("Track_", ""), "fight")
        got[cue] = np.maximum(got.get(cue, 0), c)
    if not got:
        got = {"fight": np.ones(len(t))}
    k = np.ones(5) / 5
    # (one of its own goes over the fight's)
    return {c: np.interp(np.arange(n), t * SR, np.convolve(np.pad(v, 2, "edge"), k, "valid")) for c, v in got.items()}


def won(seconds, at):
    """the fight is won: three broad chords, each longer than the last, voices in the third"""
    r = np.random.default_rng(6)
    out = np.zeros((2, n_of(seconds + 6)))
    for t, s, c in ((0, 1.1, (43, 55, 59, 62, 67)), (1., 1.1, (45, 57, 61, 64, 69)), (2., 4.5, (38, 50, 57, 62, 66, 69, 74))):
        x = mix(*[(horns(hz(q), s, r, 1.1) * env(s, .03, curve=1.2), .2) for q in c[:5]], *[(strings(hz(q + 12), s, r, 1.2) * env(s, .06, curve=1.), .09) for q in c[2:]],
                (taiko(r, 62, 1.6, .9), .5), (cymbal(r), .1), *([(voice(hz(q), s, "ah", r, people=3) * env(s, .15, curve=1.), .1) for q in c[3:]] if s > 2 else []))
        i = n_of(max(0, at + t))
        k = min(len(x), out.shape[1] - i)
        if k > 0:
            out[:, i:i + k] += x[:k]
    return out


def music(seconds, plan, cue="fight"):
    """plan: { bpm, hit (a bar begins there), parts = { { t, level 0..3 } } } -> stereo"""
    r = np.random.default_rng(5)
    wings = cue == "wings"
    bpm, hit = plan.get("bpm", 148), plan.get("hit", 0)
    parts = plan.get("parts") or [{"t": 0, "level": 2}]
    beat, bar = 60 / bpm, 240 / bpm
    n = n_of(seconds + 4)
    out = np.zeros((2, n))

    def put(x, at, level, pan=0.):
        i = int(at * SR)
        if i < 0:
            x, i = x[-i:], 0
        if i >= n or not len(x):
            return
        k = min(len(x), n - i)
        a = (pan + 1) * np.pi / 4
        out[0, i:i + k] += x[:k] * level * np.cos(a) * 1.3
        out[1, i:i + k] += x[:k] * level * np.sin(a) * 1.3

    def level(t):
        v = 0
        for p in parts:
            if t >= p["t"] - .01:
                v = p["level"]
        return v

    first = hit - np.ceil((hit + .01) / bar) * bar
    chords, figure, top = MUSIC[cue]
    drums = {k: taiko(r, f, s, h) for k, f, s, h in (("low", 68, 1.2, .8), ("mid", 105, .7, 1), ("hi", 165, .4, 1.2))}
    k = int(round((first - hit) / bar))
    t = first
    while t < seconds:
        l, c = max(level(max(0, t + .02)), 3 if wings else 0), chords[k % 4]
        root = c[1]
        if l >= 1:
            for i in range(16):
                q = figure[i] + root
                if l == 1 and i % 2:
                    continue
                a = .16 if i % 4 else .24
                put(strings(hz(q), .2, r, .5 + .25 * l, True), t + i * beat / 4, a * (.8 + .1 * l), -.35)
                put(strings(hz(q - 12), .22, r, .3, True), t + i * beat / 4, a * .9, .3)
            put(drums["low"], t, .55), put(drums["low"], t + beat * 2.5, .34)
        if l >= 2:
            pat = "x..xx.x.x..xx.xx" if k % 2 else "x..x..x.x.x.x.xx"
            for i, ch in enumerate(pat):
                if ch == "x":
                    put(drums["mid" if i % 4 else "low"], t + i * beat / 4, .3 if i % 4 else .46, .25 if i % 3 else -.25)
            for q in c[1:4]:
                put(horns(hz(q), bar * .96, r, .7 + .2 * l), t, .15, .2)
            put(horns(hz(c[0]), bar * .96, r, .6), t, .24, -.1)
            if wings:
                # (the horns' wall: two calls a bar, an octave up)
                for q in c[2:]:
                    put(horns(hz(q), beat * 1.4, r, 1.5) * env(beat * 1.4, .015, curve=1.6), t, .16, -.25)
                    put(horns(hz(q + (0 if k % 2 else 5 if q == c[2] else 0)), beat * 1.4, r, 1.4) * env(beat * 1.4, .015, curve=1.6), t + beat * 2.5, .13, .25)
            put(drums["hi"], t + beat * 3.5, .22, .5), put(drums["hi"], t + beat * 3.75, .28, -.5)
        if l >= 3:
            for j, q in enumerate(c[2:]):
                put(voice(hz(q), bar, "ah", r, people=3) * np.clip(t_of(bar) / .1, 0, 1) * np.clip((bar - t_of(bar)) / .2, 0, 1), t, .12, (-.5, .5, 0)[j])
            for j in range(2):
                q = top[(k * 2 + j) % 8]
                put(strings(hz(q), bar / 2, r, 1.3), t + j * bar / 2, .12, .1), put(strings(hz(q + 12), bar / 2, r, 1.3), t + j * bar / 2, .06, -.3)
            if k % 2 == 0:
                put(cymbal(r), t, .12, .2)
        t += bar
        k += 1
    for a, b in zip([{"t": -9, "level": 0}] + parts, parts):
        if b["level"] > a["level"] and b["t"] > .6:
            # (a swell into what is bigger, and a stroke where it begins)
            s = min(1.4, b["t"])
            put(norm(back(cymbal(r, s))), b["t"] - s, .16), put(rise(r, s, 73, 147, .7), b["t"] - s, .12)
            put(mix((taiko(r, 60, 1.8, 1), 1), (sub(2., 80, 29), .8), (cymbal(r), .35)), b["t"], .62)
    end = plan.get("end")
    if end:
        i = int(end * SR)
        out[:, i:] *= np.exp(-np.arange(n - i) / SR * 3.2)
        put(mix((taiko(r, 58, 2.4, 1), 1), (sub(2.6, 78, 28), .8)), end, .6)
        for q in (38, 50, 57, 62, 69):
            put(horns(hz(q), 2.6, r, .8) * env(2.6, .02, curve=2.4), end, .16)
    return out


# ── the hall, the loudness ───────────────────────────────────────────────────
def hall(x, s=2.1, r=None):
    """x (stereo) as the room gives it back"""
    r = r or np.random.default_rng(3)
    n = n_of(s)
    t = np.arange(n) / SR
    out = []
    size = 1 << int(np.ceil(np.log2(x.shape[1] + n)))
    for ch in range(2):
        ir = r.standard_normal(n) * np.exp(-t * 5.2 / s)
        ir = band(ir, 120, 3800, 1.4)
        ir[:n_of(.012)] *= np.linspace(0, 1, n_of(.012))
        for d, g in ((.013, .7), (.021, .55), (.034, .5), (.047, .35), (.071, .3)):
            ir[int((d + ch * .0037) * SR)] += g * 6
        ir /= np.sqrt((ir ** 2).sum())
        out.append(np.fft.irfft(np.fft.rfft(x[ch], size) * np.fft.rfft(ir, size), size)[:x.shape[1]])
    return np.array(out)


def lufs(x):
    """loudness as ITU-R BS.1770 has it (its two filters by their response, and its gates)"""
    f = np.maximum(np.fft.rfftfreq(x.shape[1], 1 / SR), 1)
    hp = f ** 2 / np.sqrt((f ** 2 - 38.1 ** 2) ** 2 + (f * 38.1 / .5) ** 2)
    sh = 10 ** (4 / 20 * (1 / (1 + (1500 / f) ** 3)))
    y = np.array([np.fft.irfft(np.fft.rfft(c) * hp * sh, x.shape[1]) for c in x])
    w, h = int(.4 * SR), int(.1 * SR)
    c = np.cumsum(np.concatenate([[0], (y ** 2).sum(0)]))
    p = np.array([(c[i + w] - c[i]) / w for i in range(0, max(1, y.shape[1] - w), h)]) + 1e-12
    db = -.691 + 10 * np.log10(p)
    k = db > -70
    if not k.any():
        return -70.
    k &= db > -.691 + 10 * np.log10(p[k].mean()) - 10
    return -.691 + 10 * np.log10(p[k].mean())


def voiced(x, k=1.):
    """for a laptop or a phone too: less mud below, more bite above, and the deep strokes' overtones where small
    speakers can still play them"""
    size = x.shape[1]
    f = np.maximum(np.fft.rfftfreq(size, 1 / SR), 1)
    pts = [(20, -26), (30, -14), (45, -9), (80, -8), (130, -6), (220, -3), (400, 0), (1000, 2), (2200, 5), (5000, 8), (9000, 8), (16000, 6)]
    g = 10 ** (np.interp(np.log(f), [np.log(p[0]) for p in pts], [p[1] * k for p in pts]) / 20)
    out = []
    for c in x:
        low = band(c, 28, 120)
        top = np.percentile(np.abs(low), 99.5) + 1e-6
        over = band(np.tanh(low / top * 2.2) ** 2 * np.sign(low), 130, 900, .6) * top * .5
        out.append(np.fft.irfft(np.fft.rfft(c) * g, size) + over * k)
    return np.array(out)


def limit(x, top=.89):
    """nothing over top: turned down a moment before, let go slowly"""
    peak = np.abs(x).max(0)
    w = int(.004 * SR)
    pad = np.concatenate([peak, np.zeros(w)])
    m = np.lib.stride_tricks.sliding_window_view(pad, w + 1).max(1)
    need = np.minimum(1, top / np.maximum(m, 1e-9))
    g, v, up = np.empty_like(need), 1., 1 - np.exp(-1 / (.12 * SR))
    for i in range(len(need)):
        v = need[i] if need[i] < v else v + (need[i] - v) * up
        g[i] = v
    k = np.hanning(w // 2 + 2)[1:-1]
    g = np.minimum(g, np.convolve(np.concatenate([np.ones(w // 4), g, np.ones(w // 4)]), k / k.sum(), "same")[w // 4:w // 4 + len(g)] + 0)
    return x * g


def kept(name, take, looped):
    """made once: the slow ones are kept in SYNTH_KEEP (a folder), as long as what makes them stays the same"""
    bank = os.environ.get("SYNTH_REAL") # (real recordings: tools/films/real.py)
    if bank:
        got = sorted(glob.glob(os.path.join(bank, glob.escape(name) + "__*.npz")))
        if got:
            q = np.load(got[take % len(got)])
            return q["x"].astype(float), float(q["kind"]), float(q["room"])
        FORMULA.add(name)

    def new():
        return make(name, looped, np.random.default_rng(zlib.crc32(f"{name}{take}".encode())))
    folder = os.environ.get("SYNTH_KEEP")
    if not folder:
        return new()
    code = "".join(open(m.__file__, encoding="utf-8").read() for m in (filmsynth,)) if name.lower().startswith("film.") else open(__file__, encoding="utf-8").read()
    path = os.path.join(folder, f"{name}_{take}_{int(looped)}_{zlib.crc32(code.encode()):08x}.npz".replace("/", "_").replace(":", "_"))
    if os.path.exists(path):
        q = np.load(path)
        return q["x"].astype(float), float(q["kind"]), float(q["room"])
    x, kind, room = new()
    np.savez(path, x=x.astype(np.float32), kind=kind, room=room)
    return x, kind, room


FORMULA = set() # (what no recording was found for)


BLOWS = {"film." + k for k in "braam braam.dark braam.horn braam.magma boom boom.deep slam hit hit.metal hit.door hits.end orch drum.big sonic rock.crash rock.hit rock.break holy.shout holy.arrive holy.wrath holy.burst holy.bell quake".split()} | {
    "earth.slam", "earth.burst", "ab.slam", "ab.boom.big", "ab.boom", "cine.boom", "cine.impact", "ab.nova", "boss.crash", "boss.metal", "golem.smash", "void.blast", "ab.ult.stinger", "ab.bassdrop", "fire.explode", "water.boom", "thunder", "bolt.hit"}


def quick_limit(x, top=.89):
    """limit(), a thousandth of a second at a time"""
    w = 48
    m = x.shape[1] // w + 1
    p = np.pad(np.abs(x).max(0), (0, m * w - x.shape[1])).reshape(m, w).max(1)
    p = np.maximum(np.maximum(p, np.append(p[1:], 0)), np.append(0, p[:-1]))
    need = np.minimum(1, top / np.maximum(p, 1e-9))
    g, v = np.empty(m), 1.
    for i in range(m):
        v = need[i] if need[i] < v else v + (need[i] - v) * .012
        g[i] = v
    return np.clip(x * np.interp(np.arange(x.shape[1]), np.arange(m) * w + w / 2, g), -top, top)


def desk(rest, hard, song, blows, n):
    """a cinema's: quiet, then the blow. What lies under and around steps back for it, and comes again"""
    t = np.arange(0, n, 48) / SR
    # the blows that fall together are one
    hits = []
    for at, big in sorted(blows):
        if hits and at - hits[-1][0] < .16:
            hits[-1][1] += big
        else:
            hits.append([at, big])
    top = np.percentile([h[1] for h in hits], 90) if hits else 1
    gain, last = np.zeros(len(t)), -9
    lift = np.zeros(len(t))
    for at, big in hits:
        s = min(1., big / top)
        if s < .25:
            continue
        down = 13 * s
        after = np.where(t >= at, down * .8 * np.exp(-(t - at) / (.28 + .5 * s)), 0)
        before = np.where((t < at) & (t > at - .3), down * np.clip((t - at + .3) / .12, 0, 1), 0) if at - last > .7 and s > .45 else 0
        gain = np.maximum(gain, np.maximum(after, before))
        # (the small ones a little lower than the big ones: not every stroke is THE stroke)
        last = at if s > .45 else last
    g = np.interp(np.arange(n), np.arange(len(t)) * 48, 10 ** (-gain / 20))
    a, b = lufs(rest), lufs(song)
    rest = rest * 10 ** ((-27.5 - a) / 20) * g
    song = song * 10 ** ((-20 - b) / 20) * g ** .7 if b > -69 else song
    # the blows: thick, and as loud as a blow is
    w = n_of(.1)
    c = np.concatenate([[0], np.cumsum((hard ** 2).mean(0))])
    m = np.sqrt(np.percentile((c[w:] - c[:-w])[::480] / w, 99.3) + 1e-12)
    hard = hard * (.34 / m)
    hard = np.tanh(hard * .9) / .9
    x = rest + song + hard
    print(f"{len(hits)} blows; around them {lufs(rest):.1f} LUFS, music {lufs(song):.1f}, blows {lufs(hard):.1f}")
    # (a little less below, where only a cinema plays it; more bite above)
    f = np.maximum(np.fft.rfftfreq(x.shape[1], 1 / SR), 1)
    db = np.interp(np.log(f), np.log([20, 35, 60, 110, 250, 1000, 2800, 7000, 14000]), [-14, -6, -3.5, -2, 0, 2, 5, 6, 3])
    x = np.array([np.fft.irfft(np.fft.rfft(c) * 10 ** (db / 20), x.shape[1]) for c in x])
    return quick_limit(x * 10 ** ((-15.5 - lufs(x)) / 20))


def write(x, seconds, out):
    f = n_of(.05)
    x[:, :f] *= np.linspace(0, 1, f)
    if seconds > 2:
        f = n_of(.5)
        x[:, -f:] *= np.linspace(1, 0, f)
    print(f"all together {lufs(x):.1f} LUFS, peak {20 * np.log10(np.abs(x).max() + 1e-9):.1f} dB")
    print("made by formula all the same:", ", ".join(sorted(FORMULA)) or "nothing")
    with wave.open(out, "wb") as w:
        w.setnchannels(2), w.setsampwidth(2), w.setframerate(SR)
        w.writeframes((np.clip(x.T, -1, 1) * 32767).astype("<i2").tobytes())


def main(folder, out, players=None):
    head = json.load(open(folder + "/head.json"))
    head["players"] = players
    fps, seconds = head["fps"], head["seconds"]
    cams = [json.loads(l)["cam"] for l in open(folder + "/fx.jsonl")]
    n = n_of(seconds + 1)
    dry, wet = np.zeros((2, n)), np.zeros((2, n))
    made, count, songs = {}, {}, []
    cinema, hard, blows = players is not None, np.zeros((2, n)), [] # (the blows on a track of their own)
    for s in head["sounds"] if isinstance(head["sounds"], list) else []:
        name = s["name"]
        if s.get("group") == "LifeSimMusic" or name.startswith("Track_"):
            songs.append(s) # (the game's own songs: the music below plays instead, where and as loud as they did)
            continue
        take = count.get(name, 0) % (1 if s["looped"] else 4)
        count[name] = count.get(name, 0) + 1
        key = (name, take, s["looped"])
        if key not in made:
            x, kind, room = kept(name, take, s["looped"])
            made[key] = (norm(x), kind, room)
        x, kind, room = made[key]
        t0 = s["t"]
        end = min(seconds + 1, s["stop"] + .03 if s.get("stop") is not None else 1e9)
        # its speed, also one that changes while it plays; one entered at a place of its own (a build-up that has
        # to end on the blow: `from`, by a clock on which every recording is LONG) keeps its own last moment
        speeds = s.get("speeds") or [[t0, s["speed"]]]
        if s["looped"]:
            f, x = n_of(.3), x.copy()
            x[:f] = x[:f] * np.linspace(0, 1, f) + x[-f:] * np.linspace(1, 0, f)
            x = x[:-f]
        life = n_of(max(.1, min(end, seconds + 1) - t0)) if s["looped"] else int(len(x) / .15)
        if len(speeds) > 1:
            sp = np.interp(t0 + np.arange(min(life, n_of(seconds + 1 - min(t0, 0)))) / SR, [q[0] for q in speeds], [max(.15, q[1]) for q in speeds])
            idx = np.concatenate([[0], np.cumsum(sp)[:-1]])
        else:
            idx = np.arange(0, life if s["looped"] else len(x), 1.) * max(.15, speeds[0][1])
        if (s.get("from") or 0) > .01 and not s["looped"]:
            x = to_its_top(x)
            idx += len(x) - 1 - max(.05, LONG - s["from"]) * SR
            quiet = idx < 0
            idx = np.maximum(idx, 0)
        else:
            quiet = None
        if s["looped"]:
            idx %= len(x) - 1
        else:
            idx = idx[idx <= len(x) - 1]
        y = np.interp(idx, np.arange(len(x)), x)
        if quiet is not None:
            y[quiet[:len(y)]] = 0
        x = y
        i0 = int(t0 * SR)
        if i0 < 0:
            x, i0 = x[-i0:], 0
        k = min(len(x), n - i0, max(0, int((end - i0 / SR) * SR)))
        if k <= 0:
            continue
        x = x[:k].copy()
        f = min(k, n_of(.02))
        if s.get("stop") is not None:
            x[-f:] *= np.linspace(1, 0, f)
        t = i0 / SR + np.arange(k) / SR
        v = s["vol"]
        x *= np.interp(t, [q[0] for q in v], [q[1] for q in v]) * kind
        # where it is, from where you look
        left = right = 1.
        far = 0.
        if s.get("at"):
            a = s["at"]
            tt = np.linspace(t[0], t[-1], max(2, k // 2000))
            P = np.array([np.interp(tt, [q[0] for q in a], [q[1 + j] for q in a]) for j in range(3)]).T
            C = np.array([cams[min(len(cams) - 1, max(0, int(q * fps)))] for q in tt])
            d = P - C[:, :3]
            r = np.sqrt((d ** 2).sum(1)) + 1e-6
            side = (d * C[:, [3, 6, 9]]).sum(1) / r
            lo, hi = max(1, s["min"]) * 1.6, max(20, s["max"] * 1.4)
            g = np.minimum(1, lo / np.maximum(r, lo)) * np.clip(1.15 - (r / hi) ** 2, 0, 1)
            pan = (np.clip(side * np.minimum(1, r / 14), -1, 1) * .75 + 1) * np.pi / 4
            left, right = np.interp(t, tt, g * np.cos(pan) * 1.41), np.interp(t, tt, g * np.sin(pan) * 1.41)
            far = float(np.clip(r.mean() / 90, 0, 1))
            if far > .3:
                x = band(x, 20, 15000 * (1 - far) + 1800, 1.)
        if cinema and name in BLOWS:
            big = np.abs(x * left).max() + np.abs(x * right).max()
            blows.append((t0, big))
            hard[0, i0:i0 + k] += x * left
            hard[1, i0:i0 + k] += x * right
        else:
            dry[0, i0:i0 + k] += x * left
            dry[1, i0:i0 + k] += x * right
        w = room * (.6 + far)
        wet[0, i0:i0 + k] += x * left * w
        wet[1, i0:i0 + k] += x * right * w
    sfx = dry + hall(wet, head.get("hall", 2.2)) * (.5 if cinema else .8)
    plan = head.get("music")
    song = np.zeros_like(sfx)
    if plan is not False:
        plan = plan or {"parts": [{"t": 0, "level": 1}, {"t": seconds * .4, "level": 2}]}
        for cue, curve in cues(songs, n).items():
            if head.get("players"):
                m = head["players"](seconds, plan)[:, :n] # (tools/films/orchestra.py)
            else:
                m = (won(seconds, float(np.argmax(curve > 0)) / SR) if cue == "won" else music(seconds, plan, cue))[:, :n]
            song[:, :m.shape[1]] += (m + hall(m, 2.6)[:, :m.shape[1]] * .3) * curve[:m.shape[1]]
    if cinema:
        x = desk(sfx, hard, song, blows, n)[:, :n_of(seconds)]
        write(x, seconds, out)
        return
    # (a film keeps its depth and its quiet: "voice" < 1)
    sfx, song = voiced(sfx, head.get("voice", 1.)), voiced(song, head.get("voice", 1.))
    # each at its own loudness; the music makes way for what is big
    a, b = lufs(sfx), lufs(song)
    print(f"effects {a:.1f} LUFS, music {b:.1f} LUFS, {len(made)} kinds of sound, {sum(count.values())} played")
    if a > -69:
        sfx *= 10 ** ((-16.5 - a) / 20)
    if b > -69:
        song *= 10 ** ((-21.5 - b) / 20)
        e = np.abs(sfx).max(0)
        w = n_of(.05)
        e = np.convolve(e[:len(e) // w * w].reshape(-1, w).max(1), np.array([.15, .35, .5, .35, .25, .15]), "same")
        duck = 1 / (1 + .55 * np.clip(e - .25, 0, 2))
        song *= np.interp(np.arange(n), np.arange(len(duck)) * w, duck)
    x = (sfx + song)[:, :n_of(seconds)]
    f = n_of(.05)
    x[:, :f] *= np.linspace(0, 1, f)
    if seconds > 2:
        f = n_of(.5)
        x[:, -f:] *= np.linspace(1, 0, f)
    for _ in range(4):
        l = lufs(x)
        if abs(l + 16) < .15 and np.abs(x).max() <= .9:
            break
        x = limit(x * 10 ** ((-16 - l) / 20))
    print(f"all together {lufs(x):.1f} LUFS, peak {20 * np.log10(np.abs(x).max() + 1e-9):.1f} dB")
    if os.environ.get("SYNTH_REAL"):
        print("made by formula all the same:", ", ".join(sorted(FORMULA)) or "nothing")
    if UNKNOWN:
        print("no recipe of their own:", ", ".join(sorted(UNKNOWN)))
    with wave.open(out, "wb") as w:
        w.setnchannels(2), w.setsampwidth(2), w.setframerate(SR)
        w.writeframes((np.clip(x.T, -1, 1) * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
