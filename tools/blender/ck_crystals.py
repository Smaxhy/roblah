"""
THE CRYSTALS (BitLeveling): what monsters drop, what stands in dungeons and in the city, the veins, and the
splinters they break into. Cut stones: every facet has a light of its own, clear at the rim, darker at the heart.
ck_core.py says how they are written, ck_pack.py packs them (shared/Hunter/ChestLooks reads them).
"""
import math
import random

import numpy as np

from ck_core import Chest, Geo, gem, loft

ALL = {}


def crystal(fn):
    ALL[fn.__name__] = fn
    return fn


def facets(g, seed, lo=0.72, hi=1.34):
    """each facet its own light, as a cut stone has: some turn it back at you, some swallow it"""
    rng = random.Random(seed)
    v = np.array(g.v)

    def tone(p, n, t):
        up = 0.5 + 0.5 * float(n[1])
        k = 0.5 * up + 0.5 * rng.random()
        return lo + (hi - lo) * k

    return g.paint(tone)


@crystal
def shard1():
    """a splinter: six sides, one end broken off slanting"""
    c = Chest("shard1", most=3)
    c.ink("stone", (110, 180, 255), slot="gem")
    g = gem(0.34, 1.0, 0.28, 5, 0.4, 0.2)
    c.add("base", "stone", facets(g, 3))
    c.spike("base", "stone", (0, 0.0, 0), 0.34, 0.5, 0.24)
    c.spike("base", "stone", (0, 0.02, 0), 0.34, 0.5, 0.24, rot=[("z", 180)])
    return c
