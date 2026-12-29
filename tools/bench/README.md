# Small benches

Scripts for looking at one thing or measuring one thing, without Roblox and without Blender. None of them is part
of the game file. Run them from the repository's root with `lune run tools/bench/<name>`.

- `isle_film.luau -- OUTDIR crossing|tide|wings|home|away <seconds...>`: an island's films on the real island
  (`client/SaltwindFilm`). For the end's two WHO=ros,birk,min says who lived, MORE=n how many others. Draw the files with
  `tools/front/film.py` as below.
- `cine_view.luau OUTDIR <boss>@in:<way in> <seconds...>`: a boss's scene as pictures. Draw the files with
  `node tools/gui_render/shoot.js --dump OUTDIR --png OUTDIR/png --bg dark --scale 1`. The boss shows as its bare
  blocks here; its real model comes from Hunter/MonsterKit in the game.
- `exam_sheet.luau OUTDIR kind rank [t,t,...]`: Rank Day's hall at chosen moments; `exam_reach.luau`: where the palm lands.
- `hold_sheet`, `hold_show`, `actor_sheet`, `npc_sheet`: weapons in the hand, for players, actors and city people.
- `gear_view.luau -- OUTDIR street|<theme> <weapon,...> [wearable+wearable,...]`: Hunters side by side in the street or in a Gate's
  hall, holding and wearing what you name (POSE=ready, BACK=1, DIR, FAR, LOW=1; PLAIN=1: Roblox refuses meshes). Drawn by `tools/front/film.py`.
- `plain_moves.luau`: which moves still have no behaviour of their own.
- `who_gives_a_rank.luau`: every card that can give a rank, a licence or a fight, and the youngest age it comes at.
- `what_casts.luau CLASS RANK typical|best FORM [TIMES]`: every move of one class on the live server's rules: which it
  is, on which key, its hits and the biggest one. For a row of tests/scaling_check that is over its limit.
- `rack_sheet.luau OUTDIR forge1,forge2,forge3,stall,room,home,place,own,fire`: walls and racks with the weapons that
  hang there, drawn like `cine_view`. `stand_sizes.luau`: how long every weapon is when nobody holds it.
- `isle_film.luau -- OUTDIR crossing [seconds...]`: Saltwind's films at chosen moments (LOW=1: a weak device,
  FRIENDS=n: with n more players). Drawn like `cine_view`. ISLE=jeju: Jeju's (crossing|grey|stair|home|away; SIXTH=0 and
  CLOUD=0: without the giant, without the pony).
- `hits`, `rank_d`, `best_a`, `worth`, `ab`: what a move or a class does on the live server's rules, one line each.
