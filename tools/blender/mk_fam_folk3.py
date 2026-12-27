"""the humanoids, one by one: what each has that no other of its family does (its outline first)"""
import math
from mk_core import *  # noqa: F401,F403
from mk_core import A, G
import mk_bodies as B
import mk_gear as X
import mk_heads as H
import mk_wear as W
from mk_fam_folk2 import EXTRA, OVER, enlist, extra, folk, reptile  # noqa: F401
from mk_kinds import design
import mk_core as K

D = OVER


def o(id, p=None, b=None, **s):
    D[id] = dict(p=p or {}, b=b or {}, s=s)


# ── goblins ──────────────────────────────────────────────────────────────────
o("goblin_archer", dict(leg=1.62, tw=1.30, hunch=16, armw=0.38), cloth=(88, 92, 52), cloth2=(118, 120, 70))
o("goblin_shaman", dict(hunch=36, leg=1.20, arm=2.2, head=0.86, gut=0.45), dict(cloak=None), feather=(150, 60, 50))
o("hobgoblin", dict(hunch=6), dict(helm="crest"))
o("goblin_warboss", dict(build="stocky", gut=0.45, tw=2.5, armw=0.80, hunch=12, leg=1.5, head=0.92))


@extra("goblin_archer")
def _(m, k, b):
    W.onhead(m, tuft("plume", (0, 0, 0), (0.3, 0.8, 0.9), 1.5, 0.34, 0.2, thick=0.12), (0.35, 0.95, 0.4))
    W.bracers(m, "leather", None, k=0.6)


@extra("goblin_shaman")
def _(m, k, b):
    W.feathercloak(m, "feather", 3, 7)
    h, r = m.F["headc"], m.F["headr"]
    m.add("Head", X.skull("bone", h + A((0, 0.98 * r, -0.12 * r)), 0.52 * r), gear=True)
    q = horn("horn", [h + A((0.42 * r, 1.05 * r, 0)), h + A((0.95 * r, 1.45 * r, 0.05 * r)), h + A((1.05 * r, 2.05 * r, -0.1 * r))], 0.15 * r, n=5, mid=1)
    m.add("Head", q + q.mirror(), gear=True)
    W.beads(m, "bone", "glow")


@extra("hobgoblin")
def _(m, k, b):
    W.onback(m, X.javelins(2, 2.2), 0.72, 0.18, 0.1, euler(z=-24))


@extra("goblin_warboss")
def _(m, k, b):
    W.poles(m, ("skull", "flag", "skull"), 0.9)
    W.trophies(m, 3)


# ── kobolds ──────────────────────────────────────────────────────────────────
o("kobold_trapper", dict(hunch=32, leg=1.35), cloth=(110, 104, 60), cloth2=(140, 128, 80))
o("kobold_foreman", dict(build="stocky", gut=0.5, tw=1.85, armw=0.56, leg=1.4, hunch=14, head=0.80))
o("kobold_cartrusher", dict(tw=2.15, armw=0.80, th=1.75, hunch=26))


@extra("kobold_trapper")
def _(m, k, b):
    W.trap(m)
    W.poles(m, ("horn",), 0.8)


@extra("kobold_foreman")
def _(m, k, b):
    W.pads(m, "metal", 0.8, "trim", 1)
    W.poles(m, ("lamp",), 1.0)


@extra("kobold_glowtender")
def _(m, k, b):
    for i, (u, x) in enumerate(((0.9, 0.5), (0.7, -0.4), (0.5, 0.3))):
        m.add("Torso", W.mushrooms(W.rear(m, u, x, -0.05), 0.9, 3, cap="glow", seed=i, d=(0, 0.6, 1)), gear=True)


@extra("kobold_tunneler")
def _(m, k, b):
    # digging claws of iron on the left hand; a coil of rope and a lamp pack
    h, w = m.F["hand"] * A((-1, 1, 1)), m.F["armw"]
    for i in range(3):
        p = h + A(((i - 1) * w * 0.35, -w * 0.3, -w * 0.2))
        m.add("ForeL", spike("metal", p, p + A((0, -w * 1.1, -w * 0.9)), w * 0.17, n=4, flat=1.8), gear=True)
    W.keg(m, 1.0, "flame")


@extra("kobold_cartrusher")
def _(m, k, b):
    W.pads(m, "metal", 0.85, None, 1, spikes="metal")
    W.helm(m, "spiked")


# ── orcs ─────────────────────────────────────────────────────────────────────
o("orc_scout", dict(build="normal", tw=1.70, armw=0.54, legw=0.62, hunch=22, th=1.9, arm=2.5), leather=(96, 84, 58), cloth=(86, 92, 58), cloth2=(66, 70, 48))
o("orc", dict(), dict(hair="#241a16", hairStyle="topknot"))
o("orc_archer", dict(tw=2.0, armw=0.66, legw=0.72, leg=2.2, hunch=7), dict(headband="#a0281e"))
o("orc_shaman", dict(hunch=26, gut=0.4, leg=1.8))
o("orc_berserker", dict(tw=2.65, armw=0.98, hunch=14, waist=0.74, legw=0.80), dict(outfit="none"))
o("orc_warchief", dict(tw=2.6, armw=0.92, th=2.3))
o("orc_raider", dict(gut=0.35, tw=2.4, leg=1.75), dict(helm="spiked"))
o("orc_javelineer", dict(leg=2.35, tw=1.75, arm=2.6, hunch=10), dict(outfit="rags", hair="#241a16", hairStyle="mohawk"))
o("orc_drummer", dict(gut=0.85, tw=2.6, td=1.5, leg=1.55, waist=1.1, hunch=2), dict(drum=False))


@extra("orc_scout")
def _(m, k, b):
    W.wrap(m, "cloth", "cloth2")


@extra("orc")
def _(m, k, b):
    W.pads(m, "metal", 0.86, "trim", 1, spikes="bone", side="L")
    W.trophies(m, 1)


@extra("orc_archer")
def _(m, k, b):
    W.collar(m, "fur", 10, 0.42, 0.36)


@extra("orc_shaman")
def _(m, k, b):
    W.pelthood(m, "fur", "wolf")
    W.fangs_necklace(m)
    W.plumes(m, "plume", 5, 1.2)


@extra("orc_berserker")
def _(m, k, b):
    W.belt(m, "belt", "bone")
    W.furkilt(m, "fur")
    W.cuffs(m, "fur", True)
    W.strap(m, "belt", 1)
    W.strap(m, "belt", -1)
    W.pads(m, "bone", 0.72, None, 1, spikes="bone", side="R")
    W.bracers(m, "belt", None, k=0.7)


@extra("orc_warchief")
def _(m, k, b):
    W.tusks(m)
    W.poles(m, ("flag", "flag"), 1.0, 0.7)


@extra("orc_javelineer")
def _(m, k, b):
    W.fangs_necklace(m)
    W.pads(m, "leather", 0.7, None, 1, side="R")
    W.cuffs(m, "belt")


@extra("orc_drummer")
def _(m, k, b):
    # a war drum slung on each hip and a great one behind
    def drum(r, h):
        g = lathe("wood", [(-h / 2, r * 0.86), (0, r), (h / 2, r * 0.86)], n=10) + band("paint", (0, 0, 0), r, r, h * 0.2, 0.03, n=10, sq=0, box=0)
        for s in (1, -1):
            g = g + lathe("bone", [(s * h * 0.5, r * 0.88), (s * h * 0.58, r * 0.80)][::s], n=10, box=0)
        return g

    W.onback(m, drum(0.95, 0.8).turn(rotm("x", 90)), 0.85, 0.42)
    c, (w, d) = W.ribs_at(m, 0.05)
    for s in (1, -1):
        m.add("Torso", drum(0.46, 0.62).turn(euler(x=-16, z=-s * 14)).move(c + A((s * w * 0.62, -0.10, -d - 0.32))), gear=True)


# ── high orcs ────────────────────────────────────────────────────────────────
o("high_orc", dict(th=2.35, leg=2.2), dict(helm="none"))
o("high_orc_berserker", dict(tw=2.95, armw=1.08, waist=0.72, hunch=16, leg=2.1), dict(outfit="none"))
o("high_orc_shaman", dict(leg=2.5, tw=2.1, th=2.3, hunch=14))
o("warlord", dict(tw=3.1, th=2.6), dict(weapon="greataxe"))


@extra("high_orc")
def _(m, k, b):
    W.plumes(m, "plume", 5, 1.4, d=None)
    W.tusks(m)


@extra("high_orc_berserker")
def _(m, k, b):
    W.belt(m, "belt", "bone")
    W.furkilt(m, "fur")
    W.pelthood(m, "fur", "bear")
    W.bracers(m, "metal", "trim", k=0.75)
    W.cuffs(m, "fur", True)
    W.fangs_necklace(m)


@extra("high_orc_shaman")
def _(m, k, b):
    W.antlers(m, "horn", 1.0)
    W.collar(m, "fur", 12, 0.55, 0.42)
    W.poles(m, ("skull", "gem", "skull"), 0.95, 0.8)


@extra("warlord")
def _(m, k, b):
    W.tusks(m, k=1.3)
    W.collar(m, "fur", 14, 0.6, 0.5)
    W.pads(m, "metal", 0.95, "trim", 1, spikes="metal")


# ── ogres, trolls ────────────────────────────────────────────────────────────
o("ogre_mage", dict(tw=3.3, gut=0.5), headz=0)
o("ogre_warlord", dict(gut=0.75, tw=3.3, waist=1.1))
o("moss_troll", dict(hunch=40, arm=3.7, leg=1.6, gut=0.45), dict(hair="#4a6e32", hairStyle="wild"))
o("troll", dict(hunch=24, tw=2.8, armw=0.98, th=2.6))
o("frost_troll", dict(hunch=16, tw=3.0, armw=0.95, leg=2.0, arm=3.3))
o("troll_elder", dict(hunch=44, th=2.7, arm=3.6, tw=2.3, armw=0.70, leg=1.8))


@extra("ogre_mage")
def _(m, k, b):
    """two heads that never agree"""
    F = m.F
    # (the first head slides to the right, the second is its brother on the left)
    n = F["head"]
    x = F["tw"] * 0.30
    new_ = []
    for j, g, r, p, e in m.pieces:
        if j in ("Head", "Jaw"):
            g = g.move(x, 0, 0)
        new_.append((j, g, r, p, e))
    m.pieces = new_
    for q in ("Head", "Jaw"):
        m.joints[q]["at"] = m.joints[q]["at"] + A((x, 0, 0))
    m.joint("Head2", F["chestJ"], n + A((-x, 0.05, 0)))
    H.brute(m, c=F["headc"] + A((-x, 0.10, 0.05)), J="Head2", ears=0.45, tusks=0.8, jawk=1.05, brow=1.2, eyek=0.95, nose="long", r=F["headr"] * 0.94)
    W.collar(m, "fur", 12, 0.5, 0.45)
    F["headc"] = F["headc"] + A((0, 0, 0)) * 0
    for i in (-1, 1):
        pass
    W.backspikes(m, "ice", 4, 0.8, 0.2, 0.45)


@extra("ogre_warlord")
def _(m, k, b):
    W.pads(m, "metal", 0.95, "trim", 1, spikes="metal")
    W.poles(m, ("skull", "skull", "skull"), 0.8, 0.9)
    W.trophies(m, 3)


@extra("troll")
def _(m, k, b):
    W.backspikes(m, "stone", 5, 0.75, 0.24, 0.35)


@extra("troll_elder")
def _(m, k, b):
    F = m.F
    W.poles(m, ("skull", "lamp"), 0.8, 0.7)
    h, r = F["headc"], F["headr"]
    for i in range(6):  # (a beard of moss to the knees)
        a = (i - 2.5) / 2.5
        m.add("Jaw" if "Jaw" in m.joints else "Head", tuft("hair", h + A((a * 0.55 * r, -0.62 * r, -0.60 * r + 0.15 * abs(a))), (a * 0.25, -1, -0.12), r * (2.6 - 0.8 * abs(a)), r * 0.42, 0.05, up=(0, 0, -1), tone=1 - 0.1 * (i % 2)))
    W.fangs_necklace(m)


@extra("frost_troll")
def _(m, k, b):
    W.crown(m, "ice", None, 1.2, style="ice", y=0.62)
    W.backspikes(m, "ice", 5, 1.0, 0.24, 0.40)


# ── giants ───────────────────────────────────────────────────────────────────
o("giant_youngling", dict(leg=2.0, th=2.3, head=0.86, tw=2.4, gut=0.35, hunch=10))
o("hill_giant", dict(gut=0.7, tw=3.0, leg=2.3, waist=1.05, hunch=10))
o("stone_giant", dict(tw=3.2, armw=1.25, th=2.8, leg=2.3, hunch=14, head=0.66), dict(outfit="none"), belly=(188, 184, 172))
o("frost_giant", dict(leg=2.9, tw=2.8))
o("frost_giant_jarl", dict(leg=2.9, tw=3.0), dict(iceCrown=True, crown=False, iceWeapon=True))
o("cinder_giant", dict(tw=3.1, armw=1.15, leg=2.5))


def beard(m, slot="hair", L=1.6, k=1.0, flame=False):
    h, r = m.F["headc"], m.F["headr"]
    if flame:
        g = join([X.fire(h + A(((i - 1.5) * 0.36 * r, -0.70 * r, -0.72 * r)), r * 1.2, r * 0.3, 1).turn(rotm("x", 180), h + A(((i - 1.5) * 0.36 * r, -0.70 * r, -0.72 * r))) for i in range(4)])
        m.add("Head", g)
        return
    H.beard_(m, h, r, slot, L=L, braid=False)


@extra("giant_youngling")
def _(m, k, b):
    W.bigpack(m, 0.8, False)
    W.headband(m, "paint")


@extra("hill_giant")
def _(m, k, b):
    beard(m, L=2.0)
    W.onback(m, X.tree(1.0) if hasattr(X, "tree") else limb("wood", [(0, -2, 0.2), (0, 2.4, 0.2)], 0.22, n=7), 0.6, 0.15, 0.2, euler(z=-22))
    W.trophies(m, 3)


@extra("stone_giant")
def _(m, k, b):
    F = m.F
    W.belt(m, "stone", "glow", h=0.34)
    W.tassets(m, "stone", 5, F["leg"] * 0.3, F["tw"] * 0.24)
    for i, (y, z, w) in enumerate(((0.10, -0.75, 0.9), (0.72, 0.05, 1.5), (0.95, 0.4, 0.9))):  # (a brow and a crown of slabs)
        m.add("Head", rock("stone", F["headc"] + A((0, y + 0.18, z)) * F["headr"], (w * 0.62 * F["headr"], 0.24 * F["headr"], 0.42 * F["headr"]), i + 3))
    for s in (1, -1):
        W.shards(m, F["chestJ"], F["spine"](0.95) + A((s * F["tw"] * 0.40, 0, 0.1)), (s * 0.6, 1, 0.2), 4, 1.3, 0.55, "stone", seed=5 + s)
        m.add("Fore" + "RL"[s < 0], rock("stone", F["hand"] * A((s, 1, 1)) + A((0, -0.1, 0)), F["armw"] * 0.78, 4 + s), gear=True)


@extra("frost_giant")
def _(m, k, b):
    beard(m, L=2.2)
    W.helm(m, "horned", "metal", "ice")


@extra("frost_giant_jarl")
def _(m, k, b):
    beard(m, L=2.8)
    W.collar(m, "fur", 14, 0.7, 0.6, rows=2)
    W.backspikes(m, "ice", 4, 1.3, 0.3, 0.5, lean=1.0)


@extra("cinder_giant")
def _(m, k, b):
    beard(m, flame=True)
    m.add("Head", X.fire(m.F["crown"] - A((0, 0.25, -0.1)), 1.3, 0.55, 5))
    W.pads(m, "metal", 0.9, "trim", 1, spikes="metal")


# ── elves ────────────────────────────────────────────────────────────────────
o("ice_elf_scout", dict(leg=1.95, hunch=30, th=1.70), cloth=(150, 176, 206), cloth2=(206, 224, 240), fur=(240, 244, 250))
o("ice_elf_hunter", dict(tw=1.6, armw=0.48), dict(hairStyle="topknot"))
o("ice_elf_archer", dict(leg=2.65), cloth=(92, 128, 178), cloth2=(150, 190, 226))
o("ice_elf_warchief", dict(tw=1.95, armw=0.60, leg=2.6, th=2.15))
o("ice_elf_trapper", dict(hunch=20, leg=2.1), cloth=(120, 132, 150), cloth2=(170, 182, 200))
o("ice_elf_snowrunner", dict(leg=2.8, th=1.75, tw=1.30, hunch=16), dict(mask=None))
o("ice_elf_sentinel", dict(tw=1.9, armw=0.60, leg=2.4))
o("ice_elf_beastcaller", dict(tw=1.55), dict(hood=False))
o("forest_elf_scout", dict(leg=1.8, th=1.6, head=0.60, tw=1.35), dict(build="slender"))
o("forest_elf_warden", dict(tw=1.65, armw=0.50))
o("forest_elf_ranger", dict(leg=2.6), cloth=(66, 92, 54), cloth2=(98, 128, 74))
o("forest_elf_lookout", dict(leg=1.7, th=1.45, head=0.62, tw=1.30), dict(build="slender"), cloth=(120, 150, 70), cloth2=(160, 180, 90))
o("forest_elf_snarer", dict(hunch=18, leg=2.2), dict(hood=True), cloth=(96, 88, 58), cloth2=(136, 126, 84))
o("forest_elf_thornblade", dict(tw=1.60))
o("forest_elf_hawkcaller", dict(), feather=(132, 98, 62))
o("forest_elf_moonbow", dict(leg=2.75), leather=(120, 128, 168), cloth=(206, 212, 232))
o("forest_elf_glade_lord", dict(tw=1.75, armw=0.54, leg=2.6))
o("dark_elf_stalker", dict(hunch=18, leg=2.3), cloth=(44, 34, 56), cloth2=(96, 54, 128))
o("dark_elf_arbalest", dict(tw=1.55), dict(helm="visor"), metal=(60, 52, 78))
o("dark_elf_spellblade", dict(leg=2.6, tw=1.6))
o("dark_elf_sorceress", dict(), dict(circlet=False))
o("dark_elf_matriarch", dict(leg=2.9, th=2.05))
o("dark_elf_poisoner", dict(hunch=26, leg=2.0, th=1.8), cloth=(52, 62, 44), cloth2=(96, 122, 60), glass=(150, 230, 90))
o("dark_elf_broodkeeper", dict(hunch=12))
o("dark_elf_shadowdancer", dict(leg=2.85, tw=1.25, th=1.8), cloth=(74, 38, 98), cloth2=(140, 70, 180))
o("dark_elf_inquisitor", dict(tw=1.9, armw=0.58, leg=2.65), dict(helm="none"))
o("ashcaller", dict(leg=2.7), dict(circlet=False))


def sickle(k=1.0, slot="ice"):
    """a hook of ice on a short grip, its point ahead of the fist"""
    o_ = [(0.40, -0.02), (0.60, 0.10), (0.98, 0.46), (1.16, 0.92), (1.06, 1.42), (0.86, 0.98), (0.64, 0.60), (0.38, 0.28)]
    return X.shaft(-0.42, 0.55, 0.065, "wood", wrap="leather") + X._yz(slot, [(y * k, z * k) for y, z in o_], 0.05, 0.06)


@design("ice_elf_scout")
def _(k):
    """a white hare's skin for a cowl, its ears up over the drift, and two hooks of ice; low, ready to spring"""
    m = folk(k, b=dict(k["b"], hood=False, weapon="none", twin=False, goggles=True), weapon=False)
    if k.get("boss"):
        return m
    F = m.F
    W.wrap(m, "cloth", "cloth2")
    h, r = F["headc"], F["headr"]
    m.add("Head", blob("fur", h + A((0, 0.20 * r, 0.20 * r)), (1.08 * r, 1.04 * r, 1.00 * r), seg=(5, 9), k=2.5, flat=-0.25, box=0.6), gear=True)
    q = H.ear("fur", "skin2", h + A((0.36 * r, 0.95 * r, 0.20 * r)), h + A((0.95 * r, 3.35 * r, 0.95 * r)), 0.72 * r)
    m.add("Head", q + q.mirror(), gear=True)
    W.collar(m, "fur", 11, 0.50, 0.40)
    n = F["spine"](1.0)
    for i in (0, 1):  # (the ends of its scarf, always behind it)
        m.add(F["chestJ"], tuft("cloth", n + A((0.14 * (1 - 2 * i), -0.02, 0.22)), (0.30 * (1 - 2 * i), 0.10 - 0.25 * i, 1), 1.9 - 0.35 * i, 0.32, 0.30, thick=0.12), gear=True)
    a = F["arm"] / 2.2
    W.hold(m, sickle(1.05 * a), tilt=30)
    W.hold(m, sickle(1.05 * a), tilt=18, side="L")
    return m


@extra("ice_elf_hunter")
def _(m, k, b):
    W.onback(m, X.javelins(2, 2.4), 0.72, 0.16, 0.1, euler(z=-22))
    W.trophies(m, 2)


@extra("ice_elf_archer")
def _(m, k, b):
    W.cape(m, "cloth2", L=2.6, rag=0.25)


@extra("ice_elf_frostmage")
def _(m, k, b):
    # panes of ice that hang behind like a broken window
    for i in range(5):
        a = math.radians(-64 + 32 * i)
        p = m.F["spine"](0.75) + m.F["back"] * 0.75 + A((math.sin(a) * 1.35, math.cos(a) * 1.15, 0))
        m.add(m.F["chestJ"], gem("ice", p, 0.42, 1.25 - 0.12 * abs(i - 2), 0.12, n=4, R=rotm("z", -math.degrees(a))), gear=True)


@extra("ice_elf_priestess")
def _(m, k, b):
    W.hat(m, "mitre", "cloth", "trim", 0.95)
    c, (w, d) = W.ribs_at(m, 0.9)
    T = [c + A((x * w * 1.1, 0.35, 0)) + m.F["back"] * (d + 0.1) for x in (-1, -0.4, 0.4, 1)]
    m.joint("Cape", m.F["chestJ"], c)
    m.add("Cape", cloth("cloth", T, 3.4, 0.28, 0.08, out=(0, 0, 1), trim="trim", rows=3), gear=True)


@extra("ice_elf_warchief")
def _(m, k, b):
    W.backspikes(m, "ice", 3, 0.9, 0.16, 0.6, lean=1.2)
    W.pads(m, "metal", 1.0, "trim", 1, crest="ice")


@extra("ice_elf_trapper")
def _(m, k, b):
    W.trap(m)
    W.bigpack(m, 0.75, False)


@extra("ice_elf_snowrunner")
def _(m, k, b):
    W.facemask(m, "bone", "beak")
    W.wrap(m, "cloth2", "cloth2")
    a = m.F["ankle"]
    m.pair(m.F["shinJ"], plate("wood", [(-0.30, 0.5), (0, 0.95), (0.30, 0.5), (0.26, -0.55), (0, -0.85), (-0.26, -0.55)], (a[0], 0.05, a[2] - 0.12), (1, 0, 0), (0, 0, -1), 0.035, 0.03, edge="belt", edge_w=0.08), gear=True)


@extra("ice_elf_sentinel")
def _(m, k, b):
    W.pads(m, "metal", 1.05, "trim", 2)
    W.cape(m, "cloth2", rag=0.05, trim="trim")


@extra("ice_elf_beastcaller")
def _(m, k, b):
    W.fangs_necklace(m)
    W.poles(m, ("horn",), 0.9)
    W.feathercloak(m, "fur", 3, 7)


@extra("ice_elf_rimesinger")
def _(m, k, b):
    # a tall fan collar of ice and wide icicle sleeves
    c, (w, d) = W.ribs_at(m, 0.98)
    for i in range(7):
        a = math.radians(-84 + 28 * i)
        m.add(m.F["chestJ"], gem("ice", c + m.F["back"] * d * 0.9 + A((math.sin(a) * w * 1.05, 0.30 + math.cos(a) * 0.62, 0.1)), 0.32, 1.35 - 0.12 * abs(i - 3), 0.10, n=4, R=rotm("z", -math.degrees(a) * 0.6) @ rotm("x", 14)), gear=True)


@extra("forest_elf_scout")
def _(m, k, b):
    W.plumes(m, "plume", 3, 1.2)
    W.wrap(m, "cloth2", "cloth2")


@extra("forest_elf_warden")
def _(m, k, b):
    W.pads(m, "wood", 1.05, "leaf", 2)
    W.circlet(m, "wood", "leaf")


@extra("forest_elf_ranger")
def _(m, k, b):
    W.feathercloak(m, "leaf", 2, 7)


@extra("forest_elf_druid")
def _(m, k, b):
    W.antlers(m, "wood", 0.95, tips=4)
    W.collar(m, "leaf", 13, 0.55, 0.36, rows=2)
    W.vines(m)


@extra("forest_elf_lookout")
def _(m, k, b):
    W.bigpack(m, 0.7)


@extra("forest_elf_snarer")
def _(m, k, b):
    W.trap(m)
    # a rolled net on the back
    W.onback(m, limb("rope", [(-1.0, 0, 0.2), (1.0, 0, 0.2)], 0.26, n=8, sq=0) + join([band("belt", (0, 0, 0), 0.27, 0.27, 0.10, 0.03, n=8, sq=0, box=0).turn(rotm("z", 90)).move(x, 0, 0.2) for x in (-0.6, 0.6)]), 0.78, 0.08, 0, euler(z=24))


@extra("forest_elf_thornblade")
def _(m, k, b):
    F = m.F
    W.crown(m, "wood", None, 1.3, style="thorn", y=0.40)
    m.pair("Arm", horn("wood", [F["sh"] + A((0, 0.10, 0.1)), F["sh"] + A((0.35, 0.55, 0.05)), F["sh"] + A((0.45, 1.05, -0.2))], 0.13, n=5, mid=1) + spike("wood", F["sh"] + A((0.2, 0.2, 0)), F["sh"] + A((0.75, 0.45, 0)), 0.1), gear=True)


@extra("forest_elf_hawkcaller")
def _(m, k, b):
    W.pal(m, "hawk", 1.25)
    W.feathercloak(m, "feather", 3, 7, k=0.9)


@extra("forest_elf_moonbow")
def _(m, k, b):
    pass


@extra("forest_elf_glade_lord")
def _(m, k, b):
    W.pads(m, "wood", 1.1, "leaf", 2)
    beard(m, L=1.6)


@extra("dark_elf_stalker")
def _(m, k, b):
    W.wrap(m, "cloth2", "cloth2")
    m.pair("Arm", spike("metal", m.F["sh"] + A((0, 0.1, 0)), m.F["sh"] + A((0.55, 0.55, 0.15)), 0.10, n=4), gear=True)


@extra("dark_elf_arbalest")
def _(m, k, b):
    W.quiver(m, 1.0)
    W.pads(m, "metal", 1.0, "trim", 1, side="L")
    W.cape(m, "cloth2", L=2.2, rag=0.3)


@extra("dark_elf_spellblade")
def _(m, k, b):
    F = m.F
    h = F["hand"] * A((-1, 1, 1)) + A((-0.05, -0.55, -0.15))
    m.add("ForeL", gem("glow", h, 0.34, 0.46, n=6) + ring("glow", h, 0.42, 0.03, n=9, axis=(0.3, 1, 0.2), m=4), gear=True)
    for i in range(3):  # (blades that hang in the air behind)
        a = math.radians(-34 + 34 * i)
        p = W.rear(m, 0.8, 0, 0.55) + A((math.sin(a) * 1.0, math.cos(a) * 0.9, 0))
        m.add(F["chestJ"], X.sword(1.2, 0.22, "glow").turn(rotm("z", 180 - math.degrees(a) * 0.7)).move(p + A((0, 0.55, 0))), gear=True)


@extra("dark_elf_sorceress")
def _(m, k, b):
    W.hat(m, "witch", "cloth", "trim", 1.05)


@extra("dark_elf_matriarch")
def _(m, k, b):
    # a throne-high collar and the legs of a spider at her back
    F = m.F
    for i in range(3):
        a = math.radians(24 + 34 * i)
        p = W.rear(m, 0.75 - 0.12 * i, 0.3, 0.0)
        q = p + A((math.cos(a) * 1.3, math.sin(a) * 1.25 + 0.2, 0.8))
        g = limb("dark", [p, q, q + A((0.75, -1.0 - 0.3 * i, -0.75))], [0.12, 0.10, 0.02], n=5, sq=0) + blob("glow", q, 0.12, seg=(3, 5), box=0)
        m.add(F["chestJ"], g + g.mirror(), gear=True)
    W.collar(m, "cloth2", 9, 0.6, 0.4)


@extra("dark_elf_poisoner")
def _(m, k, b):
    F = m.F
    W.onback(m, lathe("glass", [(-0.5, 0.34), (0.1, 0.42), (0.35, 0.16), (0.55, 0.16)], n=9) + band("metal", (0, 0.42, 0), 0.18, 0.18, 0.12, 0.03, n=8, sq=0, box=0) + band("belt", (0, -0.15, 0), 0.41, 0.41, 0.12, 0.03, n=9, sq=0, box=0), 0.62, 0.36)
    W.facemask(m, "belt", "beak")


@extra("dark_elf_broodkeeper")
def _(m, k, b):
    W.pal(m, "spider", 1.6)
    W.pal(m, "spider", 1.1, 1)
    c = W.rear(m, 0.4, 0, 0.35)
    m.add(m.F["chestJ"], join([blob("bone", c + A(p), 0.24, seg=(4, 7), box=0.5) for p in ((0, 0, 0), (0.3, 0.2, 0), (-0.28, 0.25, 0.02), (0.05, 0.48, 0.02), (0.02, -0.4, 0))]), gear=True)


@extra("dark_elf_shadowdancer")
def _(m, k, b):
    F = m.F
    for s in (1, -1):  # (ribbons from the arms)
        e = F["wr"] * A((s, 1, 1))
        m.add("Fore" + "RL"[s < 0], tuft("cloth2", e, (s * 0.35, -0.55, 1), 2.0, 0.34, 0.45, thick=0.08) + tuft("cloth", e, (s * 0.6, -0.9, 0.7), 1.5, 0.26, 0.3, thick=0.08), gear=True)
    W.wrap(m, "cloth", "cloth2")


@extra("dark_elf_inquisitor")
def _(m, k, b):
    W.hat(m, "wide", "cloth", "trim", 1.0)
    W.poles(m, ("flame",), 0.95)


@extra("ashcaller")
def _(m, k, b):
    F = m.F
    m.add("Head", X.fire(F["crown"] - A((0, 0.2, -0.1)), 1.0, 0.36, 5))
    for s in (1, -1):
        m.add(F["chestJ"], X.fire(F["sh"] * A((s, 1, 1)) + A((0, 0.25, 0.05)), 0.8, 0.28, 4), gear=True)
    W.collar(m, "dark", 11, 0.6, 0.4)


# ── dwarves ──────────────────────────────────────────────────────────────────
o("dwarf_miner", dict(hunch=16, gut=0.35))
o("dwarf_thunderer", dict(gut=0.55))
o("dwarf_runesmith", dict(leg=1.05))
o("dwarf_berserker", dict(tw=2.6, armw=0.98, hunch=14), dict(outfit="none", paint="#3c78c8"))
o("dwarf_forgelord", dict(tw=2.7, armw=0.98, th=1.95))
o("dwarf_shieldbearer", dict(tw=2.2, leg=1.0))
o("dwarf_boltcaster", dict(tw=2.0, armw=0.66, gut=0.1, leg=1.3))
o("dwarf_lanternkeeper", dict(tw=2.0, armw=0.62, hunch=14))
o("dwarf_stonebreaker", dict(tw=2.75, armw=1.05, th=1.9))
o("dwarf_rockcaller", dict(hunch=10))
o("dwarf_thane", dict(tw=2.5, th=1.95, leg=1.3))
o("dwarf_stonebinder", dict(tw=2.1, leg=1.2))
o("dwarf_deepking", dict(tw=2.8, th=2.0, armw=0.95, gut=0.45))


@extra("dwarf_miner")
def _(m, k, b):
    W.bigpack(m, 0.85)


@extra("dwarf_axeguard")
def _(m, k, b):
    W.cape(m, "plume", rag=0.05)


@extra("dwarf_thunderer")
def _(m, k, b):
    # a barrel launcher over the shoulder
    F = m.F
    g = lathe("metal", [(-1.1, 0.30), (0.9, 0.27), (1.0, 0.36), (1.25, 0.36)], n=9, R=rotm("x", -90), box=1.2) + lathe("dark", [(1.24, 0.25), (1.27, 0.24)], n=9, R=rotm("x", -90), box=0) + band("trim", (0, 0, 0), 0.31, 0.31, 0.14, 0.03, n=9, sq=0, box=0).turn(rotm("x", 90)) + X.fire((0, 0.30, 0.95), 0.4, 0.12, 1)
    m.add(F["chestJ"], g.turn(rotm("x", 8)).move(F["sh"] + A((0.05, F["armw"] * 0.72, 0))), gear=True)
    W.keg(m, 0.9)


@extra("dwarf_runesmith")
def _(m, k, b):
    W.slate(m, "stone", "glow", 1.1)


@extra("dwarf_berserker")
def _(m, k, b):
    W.belt(m, "belt", "trim", h=0.32)
    W.furkilt(m, "fur")
    W.cuffs(m, "fur", True)
    W.strap(m, "belt", 1)
    W.bracers(m, "metal", "trim", k=0.75)
    W.backspikes(m, "hair", 4, 0.7, 0.2)


@extra("dwarf_forgelord")
def _(m, k, b):
    W.pads(m, "metal", 1.0, "trim", 1, spikes="flame")


@extra("dwarf_shieldbearer")
def _(m, k, b):
    W.onback(m, X.shield("round", 0.85, "wood", "metal", "trim").turn(rotm("y", 180)), 0.6, 0.12)


@extra("dwarf_boltcaster")
def _(m, k, b):
    W.quiver(m, 1.2)
    W.hat(m, "wide", "leather", "trim", 0.86)


@extra("dwarf_lanternkeeper")
def _(m, k, b):
    W.poles(m, ("lamp", "lamp"), 1.1, 0.9)


@extra("dwarf_stonebreaker")
def _(m, k, b):
    # a block of the quarry's own stone, strapped to the end of his club
    y = 1.98
    W.hold(m, block("stone", (0, y, 0), (0.92, 0.86, 1.86), 0.12, box=0.9) + join([block("metal", (0, y, z), (1.00, 0.94, 0.17), 0.04, box=0) for z in (-0.52, 0.52)]) + block("stone", (0.05, y + 0.47, 0.18), (0.44, 0.24, 0.52), 0.07, box=0), tilt=50)


@extra("dwarf_rockcaller")
def _(m, k, b):
    # stones that hang in the air round the shoulders
    for i in range(5):
        a = math.radians(200 - 55 * i)
        p = m.F["spine"](1.05) + A((math.cos(a) * 1.9, math.sin(a) * 0.9 + 0.3, 0.5))
        m.add(m.F["chestJ"], rock("stone", p, 0.26 + 0.05 * (i % 2), i + 2) + gem("glow", p + A((0, 0, -0.22)), 0.12, 0.2, n=4, box=0), gear=True)


@extra("dwarf_thane")
def _(m, k, b):
    W.collar(m, "fur", 13, 0.55, 0.45)


@extra("dwarf_stonebinder")
def _(m, k, b):
    W.hat(m, "mitre", "cloth", "trim", 0.92)


@extra("dwarf_deepking")
def _(m, k, b):
    W.collar(m, "fur", 14, 0.6, 0.5)
    W.pads(m, "metal", 1.0, "trim", 1, crest="glow")


# ── lizardfolk, lycans, dragonkin ────────────────────────────────────────────
o("lizardman_skirmisher", dict(tw=1.60, armw=0.50, legw=0.74, leg=2.3, hunch=22))
o("lizardman_shaman", dict(hunch=34, tw=1.75, leg=1.85), feather=(196, 120, 60))
o("lizardman_crocguard", dict())
o("ashen_lycan", dict(tw=2.3))
o("lycan_packmaster", dict(tw=2.95, armw=0.98, th=2.55, arm=3.2))
o("lycan_howler", dict(tw=2.0, armw=0.62, leg=2.45, hunch=12, th=2.2))
o("dragonkin_knight", dict(tw=2.75, armw=0.98, th=2.4))
o("dragonkin_flamecaller", dict(tw=2.0, armw=0.62, leg=2.4))


@extra("lizardman")
def _(m, k, b):
    W.backspikes(m, "accent", 6, 0.6, 0.18)


@extra("lizardman_skirmisher")
def _(m, k, b):
    W.plumes(m, "plume", 5, 1.3, back=1.0)
    W.headband(m, "paint")


@extra("lizardman_shaman")
def _(m, k, b):
    # a frill that stands open, feathers behind
    h, r = m.F["headc"], m.F["headr"]
    for i in range(9):
        a = math.radians(-20 + 27.5 * i)
        d = A((math.cos(a), math.sin(a), 0.35))
        m.add("Head", tuft("accent" if i % 2 else "plume", h + A((0, 0.05, 0.35 * r)) + d * r * 0.4, d, r * 1.6, r * 0.5, 0.02, up=(0, 0, -1), thick=0.10), gear=True)
    W.beads(m, "bone", "glow")


@extra("lizardman_crocguard")
def _(m, k, b):
    W.pads(m, "bone", 0.95, None, 1, spikes="bone")
    for i in range(5):
        for x in (0.35, -0.35):
            m.add("Torso", rock("skin", W.rear(m, 0.98 - 0.17 * i, x, -0.02), (0.26, 0.17, 0.22), i, 2.6, tone=0.85), gear=True)


@extra("ashen_lycan")
def _(m, k, b):
    W.collar(m, "hair", 14, 0.75, 0.55, rows=3)
    W.furkilt(m, "hair", 1)
    W.backspikes(m, "hair", 5, 0.7, 0.26)
    m.pair(m.F["armJ"], join([tuft("hair", W.lerp(m.F["el"], m.F["wr"], 0.2 + 0.25 * i) + A((0.10, 0, 0.18)), (0.3, -0.6, 1), 0.6, 0.3, 0.1) for i in range(3)]))


@extra("lycan_packmaster")
def _(m, k, b):
    W.furkilt(m, "hair", 2)
    W.backspikes(m, "hair", 6, 1.0, 0.34)
    W.pads(m, "metal", 0.95, "trim", 1, spikes="bone", side="L")
    W.poles(m, ("skull", "skull"), 0.85, 0.7)
    W.collar(m, "hair", 15, 0.9, 0.6, rows=2)


@extra("lycan_howler")
def _(m, k, b):
    W.furkilt(m, "fur", 1)
    W.feathercloak(m, "plume", 2, 7)
    W.collar(m, "hair", 13, 0.6, 0.5, rows=2)
    # a great horn on a strap
    W.strap(m, "belt", 1)
    c, (w, d) = W.ribs_at(m, 0.2)
    m.add("Torso", horn("horn", [c + A((-w - 0.1, -0.5, -0.4)), c + A((-w - 0.35, 0.0, -0.2)), c + A((-w - 0.3, 0.55, 0.3)), c + A((-w, 0.9, 0.7))], 0.36, 0.10, n=8, mid=1, rings=0.08) + band("trim", c + A((-w - 0.1, -0.5, -0.4)), 0.36, 0.36, 0.10, 0.03, n=8, sq=0, box=0), gear=True)


@extra("dragonkin_knight")
def _(m, k, b):
    W.backspikes(m, "horn2", 5, 0.7, 0.2)


@extra("dragonkin_flamecaller")
def _(m, k, b):
    for s in (1, -1):
        m.add(m.F["chestJ"], X.fire(m.F["sh"] * A((s, 1, 1)) + A((0, 0.35, 0.05)), 1.0, 0.36, 4), gear=True)
    W.collar(m, "plume", 11, 0.6, 0.45)


# ── the undead with bodies ───────────────────────────────────────────────────
o("skeleton", dict(), dict())
o("skeleton_archer", dict(leg=2.4, hunch=4), dict(helm="none", hood=True), cloth=(92, 78, 62), cloth2=(124, 104, 82))
o("skeleton_mage", dict(leg=2.2, hunch=16), dict(hood=False))
o("skeleton_pikeman", dict(tw=1.8, leg=2.3))
o("crypt_bellringer", dict(hunch=34, leg=1.8))
o("barrow_wight", dict(hunch=6, leg=2.3, tw=1.7, th=2.1, arm=2.5, feet="boot", claws=None), hair=(206, 214, 210))
o("ghoul", dict(hunch=40, arm=3.0, leg=1.6))
o("grave_knight", dict(tw=2.5, leg=2.3), dict(outfit="plate", helm="none"))


@extra("skeleton")
def _(m, k, b):
    W.belt(m, "belt", "trim")
    W.tassets(m, "leather", 3, 0.7, 0.36, back=False)
    W.pads(m, "metal", 1.5, None, 1, side="R")
    W.helm(m, "cap", "metal", "trim", 1.0)


@extra("skeleton_archer")
def _(m, k, b):
    W.belt(m, "belt", "trim")
    W.tassets(m, "cloth", 4, 0.8, 0.36)


@extra("skeleton_mage")
def _(m, k, b):
    W.hat(m, "witch", "cloth", "trim", 1.1)
    W.beads(m, "bone", "glow")


@extra("skeleton_pikeman")
def _(m, k, b):
    W.belt(m, "belt", "trim")
    W.tassets(m, "metal", 5, 0.7, 0.36, edge="trim")
    W.pads(m, "metal", 1.9, "trim", 2)
    W.gorget(m, "metal", "trim", 1.6)


@extra("crypt_bellringer")
def _(m, k, b):
    # the bell on its back
    g = lathe("trim", [(-0.75, 0.66), (-0.62, 0.60), (0.0, 0.40), (0.32, 0.32), (0.42, 0.06)], n=11) + band("metal", (0, -0.58, 0), 0.61, 0.61, 0.12, 0.03, n=11, sq=0, box=0) + ring("metal", (0, 0.5, 0), 0.13, 0.04, n=7, axis=(0, 0, 1), m=4) + blob("dark", (0, -0.78, 0), 0.17, seg=(4, 6), box=0)
    W.onback(m, g, 0.72, 0.55)


@extra("ghoul")
def _(m, k, b):
    W.backspikes(m, "bone", 6, 0.34, 0.10)
    h, r = m.F["headc"], m.F["headr"]
    m.add("Head", tuft("dark", h + A((0, -0.35 * r, -0.95 * r)), (0.1, -1, -0.5), 0.75 * r, 0.24 * r, 0.3, thick=0.4))
    for i in range(4):
        m.add("Head", tuft("hair", h + A(((i - 1.5) * 0.3 * r, 0.75 * r, 0.3 * r)), ((i - 1.5) * 0.3, -0.4, 1), r * 1.3, r * 0.2, 0.3))


@extra("grave_knight")
def _(m, k, b):
    W.helm(m, "greathorned", "metal", "trim", 0.98)
    W.pads(m, "metal", 1.0, "trim", 1, spikes="metal")
    W.shards(m, "Torso", W.rear(m, 0.9, 0, 0), (0, 1, 0.8), 3, 0.7, 0.2, "glow")


@extra("barrow_wight")
def _(m, k, b):
    H.hairdo(m, m.F["headc"], m.F["headr"], "hair", "long")
    W.pads(m, "metal", 1.5, "trim", 2)
    W.crown(m, "metal", "glow", 1.4)
    W.off(m, X.shield("round", 0.75, "wood", "metal", "trim"), at=(0.45, -0.10, -0.12), turn=(0, -34, 0))


# ── demons ───────────────────────────────────────────────────────────────────
o("demon_soldier", dict(tw=2.2), dict(hunch=4))
o("demon_knight", dict(tw=2.6, armw=0.9))
o("demon_warlock", dict(tw=1.8, armw=0.56, leg=2.5, hunch=14))
o("demon_noble", dict(tw=2.7, armw=0.95, th=2.5, leg=2.7))


@extra("demon_soldier")
def _(m, k, b):
    W.pads(m, "metal", 0.9, None, 1, spikes="horn", side="R")


@extra("demon_knight")
def _(m, k, b):
    W.pads(m, "metal", 1.0, "trim", 1, spikes="metal")


@extra("demon_warlock")
def _(m, k, b):
    W.halo(m, "flame", 1.1)
    W.beads(m, "bone", "glow")
    W.trophies(m, 3)


@extra("demon_noble")
def _(m, k, b):
    F = m.F
    h, r = F["headc"], F["headr"]
    q = horn("horn", [h + A((0.50 * r, 0.55 * r, 0)), h + A((1.25 * r, 0.95 * r, 0.25 * r)), h + A((1.75 * r, 1.75 * r, 0.10 * r)), h + A((1.35 * r, 2.70 * r, -0.3 * r))], 0.30 * r, n=6, rings=0.12, mid=1)
    m.add("Head", q + q.mirror())
    W.collar(m, "plume", 13, 0.7, 0.5)


# ── mushrooms, armour, gremlins ──────────────────────────────────────────────
o("spore_shambler", dict(gut=0.5, tw=1.8, armw=0.7), cap=(150, 80, 170), stem=(214, 200, 190))
o("fungal_sporeling", dict(leg=0.55, th=0.95, tw=1.15, armw=0.34, arm=1.0, head=0.60), torso=(226, 214, 190))
o("fungal_capguard", dict(tw=1.75, leg=1.0, th=1.6, armw=0.62), dict(outfit="leather"))
o("fungal_sporesage", dict(hunch=20, th=1.7, leg=0.9))
o("fungal_bloatcap", dict(tw=2.6, th=1.9, td=2.1, gut=0.8, armw=0.95, arm=2.3, leg=0.95, legw=0.95, waist=1.2, hunch=16, claws="claw"))
o("fungal_glowcap", dict(build="slender", tw=1.05, th=1.9, leg=1.6, armw=0.30, legw=0.36, arm=2.0, td=0.7, stance=0.26, gut=0))
o("fungal_elder", dict(tw=2.0, th=2.1, leg=1.4, hunch=12, armw=0.62, arm=2.3))
o("living_armor", dict(tw=2.3), dict(outfit="plate"), skin=(44, 46, 60), belly=(44, 46, 60), legs=(52, 54, 66), sleeve=(52, 54, 66), torso=(44, 46, 60))
o("tin_soldier", dict(build="slender", tw=1.5, leg=1.9, th=1.6, armw=0.44, legw=0.50, head=0.60, feet="boot", hunch=0, claws=None), dict(outfit="none"), torso=(190, 46, 42), sleeve=(190, 46, 42), legs=(44, 60, 110), foot=(36, 34, 40), metal=(200, 172, 108), trim=(222, 192, 112))
o("gremlin_tinker", dict(), dict())
o("gremlin_saboteur", dict(leg=1.7, tw=1.3, armw=0.36, hunch=34), dict(hood=True), cloth=(70, 66, 96), cloth2=(104, 96, 140))
o("gremlin_wrecker", dict(tw=2.4, armw=0.98, arm=2.5, hunch=26))
o("gremlin_ringleader", dict(leg=1.9, tw=1.4, th=1.6, hunch=10), dict(hood=False))
o("fuse_runner", dict(leg=2.0, th=1.35, tw=1.25, armw=0.36, legw=0.44, hunch=30))
o("ruin_smith", dict(tw=2.3, armw=0.88, leg=1.6, gut=0.4, hunch=12))


@extra("spore_shambler")
def _(m, k, b):
    for i, (u, x) in enumerate(((0.95, 0.8), (0.75, -0.7), (0.5, 0.5), (0.35, -0.3))):
        m.add("Torso", W.mushrooms(W.rear(m, u, x, -0.05), 1.0, 2, seed=i, d=A((x, 0.6, 0.8))), gear=True)


@extra("fungal_capguard")
def _(m, k, b):
    pass


@extra("fungal_sporesage")
def _(m, k, b):
    beard(m, "moss", 1.7)


@extra("fungal_bloatcap")
def _(m, k, b):
    F = m.F
    for i, (u, x) in enumerate(((0.85, 0.75), (0.85, -0.75), (0.45, 0.85), (0.45, -0.85), (0.6, 0))):
        m.add("Torso", blob("glow", W.front(m, u, x * 0.9, -0.05), (0.24, 0.27, 0.16), seg=(4, 7), box=0.3) + band("stem", W.front(m, u, x * 0.9, -0.05), 0.28, 0.2, 0.12, 0.04, n=7, box=0).turn(rotm("x", 90), W.front(m, u, x * 0.9, -0.05)))


@extra("fungal_glowcap")
def _(m, k, b):
    h, R = m.F["crown"], m.F["capr"]
    for i in range(9):  # (threads of light under the cap)
        a = 2 * math.pi * i / 9
        p = m.F["headc"] + A((math.cos(a) * R * 0.85, 0.25 * m.F["headr"], math.sin(a) * R * 0.85))
        m.add("Head", limb("glow", [p, p + A((0, -0.55 - 0.25 * (i % 3), 0))], [0.025, 0.045], n=4, sq=0, box=0))


@extra("fungal_elder")
def _(m, k, b):
    beard(m, "moss", 2.6)
    W.crown(m, "wood", "glow", 1.3, k=1.7, y=0.62)
    for i, (u, x) in enumerate(((0.95, 0.8), (0.95, -0.8))):
        m.add("Torso", W.mushrooms(W.rear(m, u, x, -0.05), 1.7, 3, seed=i, d=A((x * 0.7, 1, 0.3))), gear=True)


@extra("living_armor")
def _(m, k, b):
    # it burns inside: light at the neck, the elbows, the belt
    F = m.F
    m.add("Torso", X.fire(F["neck"] - A((0, 0.1, 0)), 0.6, 0.3, 4))
    m.pair("Arm", blob("glow", F["el"], F["armw"] * 0.44, seg=(4, 6), box=0))
    W.plumes(m, "plume", 5, 1.5)


@extra("tin_soldier")
def _(m, k, b):
    # a parade hat, crossed belts, brass buttons
    h, r = m.F["headc"], m.F["headr"]
    m.add("Head", lathe("legs", [(0.55 * r, 0.98 * r), (2.2 * r, 1.12 * r), (2.3 * r, 0.9 * r)], n=9, at=h, box=1.0) + band("trim", h + A((0, 0.72 * r, 0)), 1.02 * r, 1.02 * r, 0.2 * r, 0.03, n=9, sq=0, box=0) + gem("trim", h + A((0, 1.4 * r, -1.08 * r)), 0.6 * r, 0.8 * r, 0.15 * r, n=6, box=0) + tuft("plume", h + A((0, 2.2 * r, -0.4 * r)), (0, 1, 0.1), 1.4 * r, 0.6 * r, 0.1, thick=0.5), gear=True)
    W.strap(m, "bone", 1)
    W.strap(m, "bone", -1)
    W.belt(m, "bone", "trim")
    W.pads(m, "trim", 1.1, None, 1)
    W.bracers(m, "bone", "trim", k=0.45)


@extra("gremlin_wrecker")
def _(m, k, b):
    W.pads(m, "metal", 0.95, None, 1, spikes="metal")
    W.keg(m, 0.9, "flame")


@extra("gremlin_ringleader")
def _(m, k, b):
    W.wrap(m, "paint", "paint")


@extra("gremlin_saboteur")
def _(m, k, b):
    W.keg(m, 1.25, "flame")


@extra("fuse_runner")
def _(m, k, b):
    # rockets strapped to its back
    for x in (-0.42, 0.42):
        g = lathe("paint", [(-0.8, 0.20), (0.6, 0.20), (1.05, 0.02)], n=8) + band("trim", (0, 0.5, 0), 0.20, 0.20, 0.12, 0.03, n=8, sq=0, box=0) + X.fire((0, -0.85, 0), 0.5, 0.16, 2).turn(rotm("x", 180), (0, -0.85, 0))
        for i in range(3):
            g = g + plate("trim", [(0, -0.75), (0.36, -0.95), (0.05, -0.2)], (0, 0, 0), (math.cos(i * 2.1), 0, math.sin(i * 2.1)), (0, 1, 0), 0.02, 0.01, box=0)
        W.onback(m, g, 0.75, 0.24, x, euler(z=-x * 20))


@extra("ruin_smith")
def _(m, k, b):
    F = m.F
    W.pads(m, "metal", 0.95, "trim", 1)
    W.helm(m, "spiked", "metal", "trim", 0.98)
    m.add("Torso", plate("leather", [(-0.7, 0.2), (0.7, 0.2), (0.62, -1.2), (-0.62, -1.2)], W.front(m, 0.12, 0, 0.12), (-1, 0, 0), UP, 0.04, 0.04, edge="belt", edge_w=0.08), gear=True)
    W.bracers(m, "metal", "trim", k=0.85)


@design("minotaur_champion")
def _(k):
    """the one who holds the ring: horns that come at you, a maul for a gatepost, its colours on a pole"""
    if k.get("boss"):  # (the bosses that are made on its body dress it themselves)
        return folk(k)
    m = folk(k, over=dict(hunch=15, th=2.75), headfn=lambda m, b, k: H.bull(m, horns=1.45, style="fore", mane="hair"), weapon=False)
    F = m.F
    q = F["arm"] / 2.2
    g = X.hammer(2.75 * q, 1.25 * q, 0.86 * q, 0.86 * q, "metal", down=1.35 * q, r=0.10, spike_=True)
    W.hold(m, g, tilt=36)
    # spiked like the ring's own fence
    for s in (1, -1):
        for i in range(3):
            b = F["sh"] * A((s, 1, 1)) + A((s * (0.05 + 0.34 * i), 0.62 - 0.12 * i, 0.05))
            m.add("ArmR" if s > 0 else "ArmL", horn("horn", [b, b + A((s * (0.16 + 0.10 * i), 0.55, 0)), b + A((s * (0.20 + 0.28 * i), 1.15 - 0.18 * i, -0.10))], 0.19, n=6, mid=1), gear=True)
    g = X.banner(F["th"] * 2.15, F["tw"] * 0.50, F["th"] * 1.05, "plume", "wood", top="skull")
    W.onback(m, g, 0.45, 0.16, -0.75)
    W.trophies(m, 3)
    return m


enlist()
