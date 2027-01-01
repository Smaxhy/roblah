# A trailer from scenes of the game

A scene is played once, at 48 pictures a second, and filmed afterwards with cameras of its own: low, close, in slow motion,
with a lens that is sharp at one distance only. First made for "a Monarch fights THE SYSTEM" (`monarch_shots.py`).

    export WORK=FOLDER THREE_DIR=.../node_modules/three NODE_PATH=$(npm root -g)
    play() { PART=$2 SECS=$3 FPS=48 RIG_REAL=1 lune run tools/ingame/play monarch_post $WORK/$1 > $WORK/$1.log; }
    play film film; play fight fight; play end2 end 13     # (side by side: about six minutes)
    python3 tools/ingame/trailer/go.py tools/ingame/trailer/monarch_shots.py $WORK/full 1920 804
    SYNTH_SRC=... SYNTH_REAL=... python3 tools/ingame/trailer/track.py     # docs/films/PREVIEW_SOUNDS.md says what these are
    python3 tools/ingame/trailer/finish.py OUT.mp4

- `monarch_shots.py`: the list of shots. `src` the recording, `t` from and to (a film's own seconds), `speed` (.5 = half),
  `at`/`to` where the camera stands and looks, counted from the Hunter's body (`on`/`aim`: body, still, world), `fov`, `soft`
  (how much the background melts away, 0 = all sharp), `shake`. Without `at`: the camera the game itself had.
- For a first look: `go.py SHOTS OUT 640 268 8` (small, every eighth picture).
- `$WORK/font/package/files` holds Titillium Web (npm `@fontsource/titillium-web`), the title's letters.
- Who posts it names the sounds: `docs/films/PREVIEW_SOUNDS.md` has the line.
