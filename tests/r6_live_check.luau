--[[
	THE WALKED CITY'S PEOPLE ARE PLAIN R6 (tests/r6_contract), on the live server: players in their
	life's gear, townspeople, Association and guild responders, before and while they move about.
		lune run tests/r6_live_check
]]
local process = require("@lune/process")
local LiveRig = require("./live_rig")
local env = LiveRig.boot({ players = 3 })
local V3 = env.roblox.Vector3
local R6Rig = env.Loader.require(env.shared.Hunter.R6Rig)
local Npcs = env.Loader.require(env.server.HunterLive.Npcs)
env.install()
local watch = require("./r6_watch")(R6Rig)
local wear = {
	{ weapon = "iron_mace", armor = "gw_plate", feet = "wr_ironshod_boots" },
	{ armor = "gw_wyrmbone", feet = "wr_courier_runners" },
	{ armor = "gw_captain_harness" },
}
for i, p in env.players do
	local life = env.lives[i]
	if life then
		life.gear = life.gear or {}
		for k, v in wear[i] do life.gear[k] = v end
		life.flags = life.flags or {}
		life.flags.ws_isle_end = true
	end
	local ok, err = pcall(env.S.handlers.hwWalk, p, env.sessions[i], { on = true })
	if not ok then print("  (walk: " .. tostring(err) .. ")") end
end
env.flush()
local points = {}
for i = 1, 24 do points[i] = V3.new((i % 6) * 14, 0, math.floor(i / 6) * 14) end
pcall(Npcs.spawnCivilians, 16, points)
for i, kind in { "hunter", "guard", "medic", "officer", "guild" } do
	pcall(Npcs.responder, kind, V3.new(i * 5, 3, 40), V3.new(i * 5, 3, 50))
end
watch.look()
for _ = 1, 40 do
	pcall(env.tick, 0.1)
	pcall(Npcs.stepCivilians, points)
end
watch.look()
watch.done(env.check, "the city's players, townspeople and responders", 15)
if env.fails() > 0 then process.exit(1) end
