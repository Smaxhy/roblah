# What the films' videos play

The game plays Roblox's licensed library (`docs/SFX.md`). Those recordings only play inside Roblox, so the videos made here
(`tools/films/sound.py`) play other **real** recordings in the same places: same seconds, same kind of sound, same loudness.
None of them is in the game, in the game file or in this repository.

| What | From | Licence |
|---|---|---|
| Brass, strings, choirs, organ, bells, drums (played by FluidSynth) | MuseScore_General_Full sound font: Frank Wen and others, S. Christian Collins | MIT, parts CC0 |
| Falling rock, collapsing buildings, stone gates, storms, thunder, water, animals | 0 A.D. (Wildfire Games) | CC BY-SA 3.0 |
| Deep booms, whooshes, cymbals | Sonic Pi's samples | CC0 |
| Explosions | Warzone 2100 | GPL-2+ / CC0 |
| Rocket blasts, lava, drones, ghost winds | OpenArena | GPL-2+ |

Whoever shows these videos to others names them: "Sounds: 0 A.D. by Wildfire Games (CC BY-SA 3.0), OpenArena, Warzone 2100,
Sonic Pi, MuseScore General". The music under them is ours (`tools/films/orchestra.py`).

To make them again: the packages `0ad-data`, `musescore-general-soundfont`, `sonic-pi-samples`, `openarena-data` and
`warzone2100-data` (Ubuntu), unpacked into one folder as `0ad/`, `x/<package>/`, `oa/`, `wz/`; then

    python3 tools/films/real.py FOLDER BANK
    SYNTH_SRC=FOLDER SYNTH_REAL=BANK python3 tools/films/sound.py System out.wav
