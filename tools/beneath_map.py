#!/usr/bin/env python3
"""WHERE EVERY SCRIPT OF THE SYSTEM SITS IN ROBLOX STUDIO, and how to start and test the arc.

    python3 tools/beneath_map.py            writes tools/package/THE_SYSTEM.txt (it goes into the tester's zip)
    python3 tools/beneath_map.py --check    fails if that file isn't what this would write, or a script of the arc has no words

The paths are read from the real files, the way Rojo maps them (model.project.json), so the list can't be wrong about a place.
"""
import pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "tools/package/THE_SYSTEM.txt"
TOP = "ServerScriptService > LifeSimKit"
SIDES = {"shared": "Shared", "server": "Server", "client": "Client"}

# (what it is called in the list, the files, what each does). "*": every script under that folder
GROUPS = [
    ("NUMBERS AND WORDS (change these first)", [
        ("src/shared/Beneath/Config.luau", "How often it is found, the 0.01% chance, and how much debris and light each kind of computer gets."),
        ("src/shared/Beneath/Words.luau", "Every line THE SYSTEM says."),
        ("src/shared/Beneath/Lay.luau", "Where everything stands, and the floor of 37 slabs."),
        ("src/shared/Beneath/Ways.luau", "The three stretches on the way down: every step, stair and gap."),
        ("src/shared/Beneath/Mood.luau", "The light of each stretch, and of the white space at the end."),
        ("src/shared/Beneath/Attacks.luau", "Every attack: its warning, its time, its reach, its damage."),
        ("src/shared/Games/BitLeveling/BeneathGate.luau", "What makes it a Gate of the game: its stages, its films, its prize."),
        ("src/shared/Games/BitLeveling/Bosses_System.luau", "THE SYSTEM in the list of bosses."),
    ]),
    ("THE SERVER (decides everything: Health, damage, who won, who inherits)", [
        ("src/server/HunterLive/Beneath/init.luau", "Puts the parts below together."),
        ("src/server/HunterLive/Beneath/Way.luau", "How it is found: no way out, the wall breaks, the ancient gate, going down together."),
        ("src/server/HunterLive/Beneath/Place.luau", "Builds the dungeon below, the cathedral's doors and the arena."),
        ("src/server/HunterLive/Beneath/Plain.luau", "A plain version of the place, used if the real one can't be built."),
        ("src/server/HunterLive/Beneath/Tiles.luau", "The slabs of the floor: crack, fall, hang, come back."),
        ("src/server/HunterLive/Beneath/Fight.luau", "The fight from its first second to its last. Its Health is at the top (TUNE.hp)."),
        ("src/server/HunterLive/Beneath/FightKit.luau", "What every attack is made of: marks on the floor, blows, pushes, things of stone."),
        ("src/server/HunterLive/Beneath/Guardians.luau", "Phase one: Sentinel, Judicator, Hollow, Architect."),
        ("src/server/HunterLive/Beneath/Powers.luau", "Phase two: the seven powers of the Administrator."),
        ("src/server/HunterLive/Beneath/Copies.luau", "The copies of Hunters who lost here, which it sends at you."),
        ("src/server/HunterLive/Beneath/Failure.luau", "Phase three: it breaks apart, and the last sphere."),
        ("src/server/HunterLive/Beneath/Adapt.luau", "What it learns from the attacks you repeat."),
        ("src/server/HunterLive/Beneath/Prize.luau", "The weapon, the ring, the shards, the title, and the one roll for the inheritance."),
        ("src/server/HunterLive/Authority.luau", "The Authority: who has it, its trials, missions and abilities."),
        ("src/server/HunterLive/Leveler.luau", "The Leveler's own XP, walls and tasks."),
    ]),
    ("THE PLAYER'S COMPUTER (only what is seen and heard)", [
        ("src/client/Beneath/init.luau", "Starts and stops everything below when you go in and come out."),
        ("src/client/Beneath/Stone.luau", "Shapes the black stone: pillars, doors, statues, chains."),
        ("src/client/Beneath/Place.luau", "The cathedral and the arena as you see them, light and dust included."),
        ("src/client/Beneath/Gravity.luau", "Falling slowly, or up."),
        ("src/client/Beneath/Anim.luau", "How THE SYSTEM, the guardians and the small ones move."),
        ("src/client/Beneath/FightFx.luau", "Runs the effects of the fight: stones, lines, marks on the floor."),
        ("src/client/Beneath/FightLooks.luau", "What every single attack looks and sounds like."),
        ("src/client/Beneath/FightCues.luau", "The big moments: its powers, its failure, the last sphere."),
        ("src/client/Beneath/FightShapes.luau", "The shapes those effects are made of."),
        ("src/client/Beneath/GateScene.luau", "The ancient gate coming out of the wall."),
        ("src/client/Beneath/Panel.luau", "THE SYSTEM's own words on the screen."),
        ("src/client/Films/System/*", "The opening film, 30 seconds."),
        ("src/client/Films/SystemEnd/*", "The ending film, 10 seconds."),
        ("src/client/Films/Inherit/*", "The film only an heir sees."),
        ("src/client/UI/LevelerPanel.luau", "The Leveler's window."),
        ("src/client/UI/AuthorityPage.luau", "The Authority's page in it."),
    ]),
    ("THE BODIES (shared by server and players)", [
        ("src/shared/Hunter/SystemKin.luau", "THE SYSTEM, its guardians and the two small ones: sizes, colors, kinds."),
        ("src/shared/Hunter/SystemPack/*", "Their models as data. Nothing to upload."),
        ("src/shared/Hunter/SystemSolids/*", "Simple shapes for a computer that can't build the models."),
        ("src/shared/Hunter/Authority.luau", "The Authority's steps, trials and abilities as data."),
        ("src/shared/Hunter/Leveler.luau", "The Leveler's rules as data."),
    ]),
]
# a script under one of these belongs to the arc, and has to be in the list above
OURS = ["src/shared/Beneath", "src/server/HunterLive/Beneath", "src/client/Beneath", "src/client/Films/System", "src/client/Films/SystemEnd", "src/client/Films/Inherit"]

HEAD = """THE SYSTEM, THE DUNGEON BENEATH
================================

HOW TO START IT
  1. Unzip the folder. Open BitLeveling.rbxlx in Roblox Studio (File > Open from File).
  2. Once only: Home > Game Settings > Security > switch on "Allow Mesh / Image APIs". Without it
     everything still works, but with simpler shapes.
  3. Press Play (F5). Make a Hunter, or go on with one you have.
  4. Press the ` key (under Esc) or the MOD button, page "New", row "THE SYSTEM, the dungeon beneath":
        Ready            Level 700 and everything of your class, until you leave. The next four do it too.
        Find it          puts you in a Gate you just won. Stay in the boss room and wait about 15 seconds.
        Go down          straight to the first stretch of the dungeon below.
        The doors        in front of the great doors: the whole opening film, then the fight.
        The fight        the fight at once, without the film.
        Its powers       the second part: THE SYSTEM itself fights.
        It breaks        the third part, from 20% Health.
        The last sphere  nearly beaten: break the core, win, and see how it ends.
        Watch the ending only the ending film.
        Its weapon       the weapon it leaves for your class, finished, straight into your hand.
     The row below it, "THE SYSTEM's heir", has "Watch the film": what only 1 in 10,000 winners see.
     Nobody else in the game can press these, only whoever is in the admin list.

HOW PLAYERS FIND IT
  Nobody is told. An S-rank Hunter of Level 600 or more wins a Gate above S (1 time in 8, for sure by the
  25th) or an S Gate (1 in 30). The light of the way out doesn't come. Whoever doesn't want to go down
  waits 75 seconds, and the way out is back.

WHAT TO TEST, IN THIS ORDER
  1. Find it: does the gate come out of the wall behind the boss, and can you walk through it?
  2. Go down: can you reach the end of each of the three stretches? Fall once on purpose: you are put back.
  3. The doors: does the film run from start to end, and do you stand in the fight right after it?
  4. The fight: the four guardians, then the seven powers, then the end below 20% Health.
  5. Use the same move ten times in a row: it learns it. Change moves and that wears off.
  6. Win, and look in your bag, at the Forge and in your titles. Lose once too: you can go again.
  7. With a friend: both go down together, both see the film, the fight waits for both.

ITS SIX WEAPONS, THE STRONGEST IN THE GAME
  One for each class. Each does about 1.2 to 1.4 times what the next best weapon of that class does. They come
  finished (last level, every slot filled), a second win adds a star, and nobody can sell, trade or lose them.
  The Arch Monarch is stronger too, and stronger still with one of these in the hand: every fourth blow
  then calls down a giant one. To try it: "Its weapon", then the row "The Arch Monarch": "Awake", then Z
  in a fight. (It needs a life that is the Leveler; "Awake" takes care of that.)

NUMBERS YOU MAY WANT TO CHANGE
  How often it is found:  Shared > Beneath > Config, FIND.
  The 0.01% chance:       Shared > Beneath > Config, INHERIT.chance = 0.0001. For a test set it to 1, win
                          once, and put it back.
  Debris and light:       Shared > Beneath > Config, DRAW (low, medium and high computers).
  The boss's Health:      Server > HunterLive > Beneath > Fight, TUNE.hp = 1.8. Bigger is a longer fight.
  Damage and warnings:    Shared > Beneath > Attacks.
  How forgiving it is:    Server > HunterLive > Beneath > FightKit, PRESS = 2.2. Lower is easier. (EYES and PACE there
                          are how long a player gets to walk out of a mark.) Fight, TUNE.breath is the Health
                          everybody gets back after each part.

WHERE EVERY SCRIPT SITS
  They are all in the file already: you don't have to paste anything. In Studio's Explorer they start at
  {top}. Every one of them is a ModuleScript. When you press Play, the game copies "Shared" to
  ReplicatedStorage and "Client" to each player by itself.
"""


def studio(path: pathlib.Path) -> str:
    parts = list(path.relative_to(ROOT / "src").parts)
    parts[0] = SIDES[parts[0]]
    parts[-1] = re.sub(r"\.(server|client)?\.?luau$", "", parts[-1])
    if parts[-1] == "init":
        parts.pop()
    return " > ".join(parts)


def text() -> tuple[str, list[str]]:
    out, wrong, seen = [HEAD.replace("{top}", TOP)], [], set()
    for name, rows in GROUPS:
        out.append("  " + name)
        for pattern, words in rows:
            if pattern.endswith("/*"):
                folder = ROOT / pattern[:-2]
                files = sorted(folder.rglob("*.luau"))
                seen |= set(files)
                if not files:
                    wrong.append("isn't there: " + pattern)
                    continue
                n = len(files) - 1
                out.append(f"    {studio(folder / 'init.luau')}" + (f"  (and {n} more inside it)" if n else ""))
            else:
                f = ROOT / pattern
                seen.add(f)
                if not f.exists():
                    wrong.append("isn't there: " + pattern)
                    continue
                out.append("    " + studio(f))
            out.append("        " + words)
        out.append("")
    for folder in OURS:
        for f in sorted((ROOT / folder).rglob("*.luau")):
            if f not in seen:
                wrong.append("not in the list: " + str(f.relative_to(ROOT)))
    return "\n".join(out).rstrip() + "\n", wrong


if __name__ == "__main__":
    body, wrong = text()
    for w in wrong:
        print("  " + w)
    if "--check" in sys.argv:
        if not OUT.exists() or OUT.read_text() != body:
            wrong.append("tools/package/THE_SYSTEM.txt is old: run python3 tools/beneath_map.py")
            print("  " + wrong[-1])
        print(f"beneath_map: {len(wrong)} wrong")
        sys.exit(1 if wrong else 0)
    OUT.write_text(body)
    print(f"wrote {OUT.relative_to(ROOT)}, {len(wrong)} wrong")
