"""Stand-ins for client/FilmBank's recordings (Roblox's own can't be had here): what a cinema would play, made from
nothing. film(name, looped, r) -> (samples, how loud its kind is, how much hall), or None. tools/ingame/synth asks."""
import numpy as np


def film(name, looped, r, S):
    n = name.lower()
    if not n.startswith("film."):
        return None
    k = n[5:]
    u, N, SR = r.uniform, S.n_of, S.SR
    noise, band, mix, norm, env, back = S.noise, S.band, S.mix, S.norm, S.env, S.back

    def shape(s, a, hold, tail):
        """in, held, and a long way out"""
        t = np.arange(N(s)) / SR
        return np.minimum(1, t / max(a, 1e-3)) * np.where(t < a + hold, 1, np.exp(-(t - a - hold) / tail))

    def brass(s, roots, a=.03, hold=1.1, tail=1.1, bright=1., growl=.25, bend=0.):
        """low brass, many players: saws that open as they are blown, and growl"""
        t = np.arange(N(s)) / SR
        low, high = np.zeros(len(t)), np.zeros(len(t))
        for f0, amp in roots:
            for _ in range(3):
                f = f0 * 2 ** (u(-9, 9) / 1200)
                way = 2 ** (-bend * np.exp(-t / .09) / 12 + .05 * np.sin(6.283 * u(3.5, 5) * t + u(0, 6)) / 12)
                ph = 2 * np.pi * np.cumsum(f * way) / SR + u(0, 6.28)
                for h in range(1, int(min(36, 4200 / f0))):
                    x = np.sin(h * ph) / h ** .82
                    if h * f0 < 420:
                        low += amp * x
                    else:
                        high += amp * x * (1 if h * f0 < 2200 else .55)
        e = shape(s, a, hold, tail)
        x = low * .8 + high * bright * np.clip(e, 0, 1) ** 1.7
        x *= 1 + growl * np.sign(np.sin(2 * np.pi * u(27, 33) * t)) * .5
        return norm(S.drive(norm(x), 2.6) * e)

    def deep(s=3.2, f=88, to=27, punch=1.):
        return mix((S.sub(s, f, to, 4.), 1), (norm(band(noise(s, r), 24, 120)) * shape(s, .004, .06, s * .22), .7), (S.thud(r, .5, 120, 40, .6), .8 * punch), (S.crack(r, .05, 400, 5000), .25 * punch))

    def block(size=1.):
        """one block of stone landing: the knock, its body, and what breaks off it"""
        s = .5 + .5 * size
        body = S.modes(s, [u(60, 95) / size ** .5, u(130, 190) / size ** .4, u(260, 380), u(520, 800)], [1, .7, .4, .25], [.16 * size, .1, .06, .04], r)
        grit = norm(band(noise(s, r), 180, 3200)) * np.exp(-np.arange(N(s)) / SR / (.06 + .06 * size))
        return mix((norm(body), 1), (grit, .8), (S.crack(r, .03, 900, 7000), .5), (S.sub(.6 * size + .2, 80, 30), .6 * size))

    def pebbles(s, count, lo=500, hi=5200, first=.0, dense=1.):
        x = np.zeros(N(s + .3))
        for _ in range(count):
            at = first + (s - first) * r.random() ** dense
            d = u(.012, .07)
            g = norm(band(noise(d + .02, r), lo * u(.6, 1.4), min(hi, lo * u(3, 8)))) * np.exp(-np.arange(N(d + .02)) / SR / d * 3)
            i = N(at)
            g = g[:len(x) - i] * u(.15, 1) ** 2
            x[i:i + len(g)] += g
        return norm(x)

    def fall(s, blocks, size, first=0.):
        """many blocks, one after another, each where it lands"""
        parts = [(block(size * u(.5, 1.15)), u(.45, 1), first + (s - first) * (i + u(0, .8)) / blocks) for i in range(blocks)]
        return mix(*parts, (pebbles(s, int(50 * s), 400, 4200), .4), (norm(band(noise(s, r), 28, 240)) * shape(s, .1, s * .5, s * .2), .5))

    def grind(s, f=90):
        t = np.arange(N(s)) / SR
        jerk = np.clip(np.interp(t, np.arange(0, s + .2, .045), r.random(len(np.arange(0, s + .2, .045))) ** 2), .05, 1)
        return mix((norm(band(noise(s, r), 120, 1500) * jerk), 1), (norm(band(noise(s, r), 30, 130) * (.4 + .6 * jerk)), .9), (norm(np.sin(2 * np.pi * np.cumsum(f * (1 + .15 * jerk)) / SR) * jerk), .3)) * shape(s, .15, s * .7, s * .1)[:N(s)]

    def ring(s, f, bright=1.):
        """iron, struck hard: a long way from in tune"""
        return S.modes(s, [f, f * 1.48, f * 2.09, f * 2.76, f * 3.9, f * 5.3, f * 7.1], [1, .8, .7, .6, .5 * bright, .4 * bright, .3 * bright], [s * .5, s * .42, s * .33, s * .26, s * .18, s * .12, s * .08], r)

    def church(f, s=7.):
        return S.modes(s, [f * .5, f, f * 1.19, f * 1.5, f * 2, f * 2.52, f * 3.01, f * 4.1, f * 5.4], [.7, 1, .8, .5, .9, .4, .35, .25, .15], [s * .6, s * .45, s * .35, s * .3, s * .28, s * .18, s * .14, s * .09, s * .05], r)

    LOW = (73.4, 110, 146.8, 174.6, 220)
    HIGH = (146.8, 220, 293.7, 349.2, 440, 587.3)
    if k.startswith("bed."):
        s, b = S.LOOP, k[4:]
        if b == "quake":
            return mix((norm(band(noise(s, r), 24, 130) * S.slow(s, 2.5, r, .5, 1)), 1), (pebbles(s, 90, 300, 3200)[:N(s)], .3), (norm(band(noise(s, r), 120, 600) * S.slow(s, 4, r, .1, .6)), .25)), .8, .4
        if b in ("choir", "chorus"):
            c = HIGH if b == "chorus" else LOW
            return S.fold(mix((S.choir(r, s, c, "oh" if b == "choir" else "ah", 1.8), 1), (S.choir(r, s, c, "oo" if b == "choir" else "ah", 1.8), 1, s / 2)), s), .55, .85
        if b == "machine":
            return mix((S.drone(r, s, 49, 420), .9), *[(ring(1.2, u(90, 130), .4), .22, q * 1.0) for q in range(int(s) - 1)], (norm(grind(s, 60)), .25)), .5, .6
        return mix((S.drone(r, s, 36.7 if b == "dread" else 41.2, 260), 1), (norm(band(noise(s, r), 60, 320) * S.slow(s, .8, r, .1, 1)), .4), (S.fold(S.choir(r, s + 2, (73.4, 77.8, 110), "oo", 2.), s), .22)), .6, .7
    if k.startswith("stop") or k in ("riser", "suck"):
        # everything climbs to one point, and is gone
        s = {"suck": 1.5, "riser": 4.}.get(k, 2.6)
        t = np.linspace(0, 1, N(s))
        up = t ** (2.6 if k != "suck" else 2)
        air = norm(S.moving(s, lambda x: 240 + 5600 * x ** 2.4, .8, r)) * up
        parts = [(air, 1), (norm(back(S.cymbal(r, s))[-N(s):]), .7)]
        if k == "stop.metal":
            parts.append((norm(back(ring(s, 92))), .8))
        elif k == "stop.grit":
            parts.append((norm(grind(s, 55)) * up, .9))
        elif k in ("stop.holy", "stop.choir"):
            parts.append((norm(back(S.choir(r, s, HIGH, "ah", .05))), 1.))
        elif k != "suck":
            parts.append((norm(back(brass(s, ((36.7, 1), (55, .7)), .01, .2, s * .3, .7))), .6))
        parts.append((S.glide(38, 120, s, -1.5) * up, .6))
        x = mix(*parts)[:N(s)]
        x[-N(.012):] *= np.linspace(1, 0, N(.012))
        return x, 1.05, .35
    if k.startswith("braam") or k == "horn":
        v = {"braam": ((36.7, 1), (55, .8), (73.4, .9), (110, .5)), "braam.dark": ((34.6, 1), (51.9, .8), (69.3, .8), (73.4, .5)), "braam.magma": ((32.7, 1.1), (49, .8), (65.4, .9), (98, .3)),
             "braam.horn": ((55, 1), (73.4, .9), (110, .8), (146.8, .5)), "horn": ((58.3, 1), (87.3, .6), (116.5, .5))}[k]
        b = brass(4.6, v, .14 if k == "horn" else .03, 1.5 if k != "horn" else 1.9, .95, {"braam.dark": .75, "horn": .55}.get(k, 1.1), {"braam.magma": .5, "horn": .06}.get(k, .25), 1.5 if k == "horn" else .6)
        return mix((b, 1), (deep(3.), .0 if k == "horn" else .75), (ring(3., 74), .0 if k != "braam.dark" else .35)), 1.5 if k != "horn" else 1.15, .5
    if k in ("boom", "boom.deep", "boom.far", "slam"):
        if k == "boom.far":
            return band(mix((deep(4., 70, 25, .2), 1), (S.rumble(r, 4., 26, 150, 2.), .8)), 20, 400), 1.3, .8
        x = deep(3.8 if k == "boom" else 3., 96 if k == "slam" else 84, 26)
        return mix((x, 1), (S.cymbal(r, 2.4), .0 if k == "boom.deep" else .18), (norm(band(noise(.5, r), 90, 1800)) * np.exp(-np.arange(N(.5)) / SR / .07), .8 if k == "slam" else .35)), 1.6, .5
    if k in ("hit", "hit.door", "hits.end"):
        d = {"hit": 2.2, "hit.door": 3., "hits.end": 4.5}[k]
        x = mix((deep(d), 1), (S.taiko(r, 70, 1.2), .8), (norm(band(noise(.3, r), 200, 4200)) * np.exp(-np.arange(N(.3)) / SR / .04), .7))
        if k == "hit.door":
            x = mix((x, 1), (ring(2.6, 58, .5), .5), (block(1.5), .9))
        if k == "hits.end":
            x = mix((x, 1), (brass(4.2, ((36.7, 1), (73.4, 1), (110, .8), (146.8, .8), (220, .5)), .012, .5, .9, 1.2, .05), .9), (S.choir(r, 4., HIGH, "ah", .03) * shape(4., .01, .5, .9)[:N(4.)], .6), (S.cymbal(r, 3.4), .45))
        return x, 1.5, .5
    if k in ("hit.metal", "hit.ring"):
        f = u(70, 88) if k == "hit.metal" else u(190, 260)
        return mix((ring(4., f), 1), (S.thud(r, .4, 120, 44), .9 if k == "hit.metal" else .4), (S.crack(r, .04, 1500, 11000), .5)), 1.15 if k == "hit.metal" else .85, .6
    if k in ("drum", "drum.big"):
        return mix((S.taiko(r, 62 if k == "drum.big" else 84, 1.5, 1.2), 1), (S.sub(1.2, 78, 34), .7)), 1.35, .5
    if k == "sonic":
        return mix((S.crack(r, .08, 900, 12000), .9), (S.whoosh(r, .9, 3400, 220, 1.), 1), (deep(2.2), .8, .02)), 1.3, .5
    if k == "tear":
        s = 2.4
        t = np.arange(N(s)) / SR
        return mix((norm(S.moving(s, lambda x: 3800 * (1 - x) ** 1.6 + 160, .9, r) * (.5 + .5 * np.sign(np.sin(2 * np.pi * np.cumsum(70 - 40 * t / s) / SR)))) * shape(s, .01, .5, .6), 1), (S.thunder(r, 3.), .8), (deep(2.6), .7)), 1.4, .55
    if k == "groan":
        s = 3.2
        t = np.linspace(0, 1, N(s))
        bendy = 1 + .22 * np.interp(t, np.linspace(0, 1, 9), r.standard_normal(9))
        x = sum(a * np.sin(2 * np.pi * np.cumsum(f * bendy) / SR) for f, a in ((62, 1), (91, .8), (137, .6), (205, .5), (333, .3)))
        rough = np.interp(t, np.linspace(0, 1, 90), r.random(90) ** 2)
        return mix((norm(S.drive(norm(x) * (.3 + rough), 3.)), 1), (norm(band(noise(s, r), 90, 900) * rough), .5)) * np.sin(np.pi * t ** .8)[:N(s)], .85, .7
    if k == "fall":
        s = 2.2
        return mix((S.glide(520, 46, s, 1.4) * shape(s, .2, 1.1, .4), .5), (norm(S.moving(s, lambda x: 3000 * (1 - x) ** 1.4 + 140, .7, r)) * np.sin(np.linspace(0, np.pi, N(s))) ** .6, 1)), .95, .4
    if k == "quake":
        return mix((fall(5., 12, 1.1), .6), (norm(band(noise(5., r), 22, 120) * S.slow(5., 7, r, .3, 1)) * shape(5., .15, 3., .8), 1.1)), 1.35, .4
    if k.startswith("rock."):
        w = k[5:]
        if w == "crash":
            return mix((block(1.8), 1.1), (fall(1.7, 9, 1., .05), .9), (deep(1.8, 90, 32, .6), .7)), 1.45, .35
        if w == "big":
            return fall(3.4, 13, 1.4), 1.4, .4
        if w == "slide":
            return mix((fall(5., 26, 1.2), 1), (pebbles(5., 420, 300, 3800), .6), (norm(band(noise(5., r), 60, 900)) * np.sin(np.linspace(0, np.pi, N(5.))) ** .7, .5)), 1.35, .4
        if w in ("hit", "drop", "tumble"):
            m = {"hit": 2, "drop": 3, "tumble": 7}[w]
            return mix((block(1.5), 1), *[(block(u(.4, .9)), u(.3, .7), .12 + q * u(.13, .24)) for q in range(m)], (pebbles(1.2, 40, 600, 4800, .05, 1.6), .35)), 1.25, .35
        if w in ("crack", "split"):
            long_ = w == "split"
            snaps = [(S.crack(r, .05, 500, 9000), u(.5, 1), q * u(.05, .13)) for q in range(9 if long_ else 4)]
            return mix((S.crack(r, .09, 300, 9000), 1.1), *snaps, (block(.9), .8), (deep(1.6, 100, 36, .3), .6), (norm(grind(1.8 if long_ else .7, 80)), .5, .05)), 1.3, .4
        if w == "break":
            return mix((S.crack(r, .08, 300, 8000), 1), (block(1.6), 1, .01), (fall(1.5, 8, .8, .1), .8)), 1.35, .35
        if w == "shower":
            return mix((pebbles(3., 300, 700, 6000, 0, 1.2), 1), *[(block(.35), .35, u(.2, 2.6)) for _ in range(6)]), .8, .35
        if w == "chips":
            return pebbles(1.3, 70, 900, 7000, 0, 1.8), .7, .3
        if w == "slab":
            return mix((block(1.6), 1), (norm(grind(.6, 70)), .6)), 1.1, .45
        return mix((norm(grind(3.4 if w == "drag" else 2.8, 62)), 1), (block(1.7), .9, 2.5 if w == "tomb" else 3.), (S.rumble(r, 3., 26, 120, 1.5), .6)), 1.3, .55
    if k.startswith("holy."):
        w = k[5:]
        if w in ("bell", "toll"):
            return mix((church(u(104, 112) if w == "bell" else u(140, 160)), 1), (S.sub(2., 74, 40), .3)), 1.1 if w == "bell" else .8, .7
        if w == "glow":
            return mix((S.chimes(r, 2.4, 11, 1174.7), .5), (norm(S.choir(r, 3., (587.3, 880, 1174.7), "oo", .6)), .8), (norm(S.moving(2.6, lambda x: 5000 + 3000 * x, .5, r)) * np.sin(np.linspace(0, np.pi, N(2.6))), .3)), .6, .9
        if w == "wail":
            s = 3.4
            t = np.linspace(0, 1, N(s))
            f = 440 * 2 ** (np.interp(t, [0, .12, .5, .75, 1], [-.17, 0, 0, .25, -.08]) + .006 * np.sin(6.283 * 5.4 * t * s) * np.minimum(1, t * 4))
            x = sum(np.sin(2 * np.pi * h * np.cumsum(f) / SR) * a for h, a in ((1, 1), (2, .5), (3, .35), (4, .12), (6, .05)))
            return mix((norm(x * np.sin(np.pi * t ** .7)), 1), (norm(S.choir(r, s, (110, 116.5, 146.8), "oo", 1.)), .5)), .7, 1.
        chord, a, s, vow = {"chorus": (HIGH, .25, 5., "ah"), "choir": (LOW, .5, 5.5, "oh"), "shout": (HIGH, .015, 2.4, "ah"), "arrive": (HIGH + LOW[:2], .06, 6., "ah"), "burst": (HIGH, .02, 3.2, "ah"), "power": (LOW, 1.6, 4.5, "oh")}[w]
        c = norm(S.choir(r, s, chord, vow, a)) * shape(s, a, {"shout": .35, "burst": .5}.get(w, s * .5), {"shout": .45, "burst": .8}.get(w, s * .18))[:N(s)]
        parts = [(c, 1)]
        if w in ("shout", "burst", "arrive"):
            parts += [(deep(2.6, 80, 30, .5), .6), (S.cymbal(r, 3.), .3)]
        if w == "arrive":
            parts += [(brass(4., ((73.4, 1), (110, .8), (146.8, .8), (220, .6)), .05, 1.2, 1., .8, .02), .5), (church(220, 5.), .3)]
        if w == "power":
            parts += [(S.rise(r, s, 73, 147, .3), .4)]
        return mix(*parts), 1.05, .85
    return None
