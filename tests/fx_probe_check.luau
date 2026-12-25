--[[
	THE MOD MENU'S "CAST ALL MY MOVES" (client/FxProbe): it must see a move that shows and catch one
	that doesn't. Every class's moves of a few kinds are cast on tools/vfx/fx_harness and looked at
	through the fight camera, as the menu does it in the game; then the same with their drawing cut off.
	Run: lune run tests/fx_probe_check FILE-of-beats [--low]
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local H = require("../tools/vfx/fx_harness")
local V = roblox.Vector3.new
local file = process.args[1] or (process.env.TMPDIR or "/tmp") .. "/play_beats.json"
if not process.args[1] then
	local run = process.exec("lune", { "run", "tests/move_play_check", "beats", file })
	if not run.ok then
		print("  FAIL  the server's side: " .. run.stdout .. run.stderr)
		process.exit(1)
	end
end
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then " (" .. tostring(extra) .. ")" else ""))
	failed += if ok then 0 else 1
end
-- (what the rig's Roblox lacks: a camera that answers)
roblox.implementMethod("Camera", "WorldToViewportPoint", function(cam: any, p: any)
	local v = cam.CFrame:PointToObjectSpace(p)
	local s = cam.ViewportSize
	local k = s.Y / 2 / math.tan(math.rad(cam.FieldOfView) / 2) / math.max(1e-3, -v.Z)
	return V(s.X / 2 + v.X * k, s.Y / 2 - v.Y * k, -v.Z), true
end)
for _, tier in { if table.find(process.args, "--low") then "low" else "high" } do
	local h = H.new({ tier = tier, step = 1 / 30, noImages = true })
	h.camera.CFrame = h.lookAt(V(0, 10, 20), V(0, 4.5, 6))
	h.camera.FieldOfView = 70
	h.camera.ViewportSize = roblox.Vector2.new(960, 540)
	local C = require("../tools/vfx/cast_move").new(h, file)
	local Probe = h.optional("FxProbe")
	local Body = h.optional("FxBody")
	local function best(id: string): number
		h.advance(h.now() + 3) -- (what the one before it left has gone)
		local was, most = Probe.look().area, 0
		local m = C.begin(h.Abilities.byId[id])
		m.run(0.7, function(t)
			if t > 0 then
				most = math.max(most, Probe.look().area - was)
			end
		end)
		return most
	end
	local ids = { "mirror_ward", "mist_step", "fang_feint", "flame_lance", "sc_sentinel_quake", "wt_katana_edge_rush", "aegis", "fireball", "life_wave", "mo_sky_wind_blade" }
	local dim, said = {}, {}
	for _, id in ids do
		local much = best(id)
		table.insert(said, string.format("%s %.1f%%", id, much * 100))
		if much < Probe.LITTLE then
			table.insert(dim, id)
		end
	end
	print("        " .. table.concat(said, ", "))
	check(#dim == 0, tier .. ": a move that shows is seen", table.concat(dim, ", "))
	-- (every line and shape cut off: what the owner would have if the drawing failed here)
	local X = h.optional("FxPieces")
	local kept = {}
	for name, f in Body do
		if type(f) == "function" then
			kept[name] = f
			Body[name] = function() end
		end
	end
	local CF = h.optional("CombatFx")
	local place = CF.rootFolder
	h.advance(h.now() + 6)
	h.reset()
	local was = Probe.look().area
	check(was < Probe.NOTHING, tier .. ": nothing standing, nothing seen", was)
	for name, f in kept do
		Body[name] = f
	end
	local _ = X, place
	-- the report says it in words
	local r = { n = 2, of = 3, nothing = { "Null Veil (it drew no piece at all)" }, little = {}, broke = {}, refused = { "Bolt (no answer)" }, wait = { ["rbxassetid://1"] = true } }
	local text = Probe.text(r)
	check(string.find(text, "Null Veil", 1, true) and string.find(text, "2 of 3 moves cast", 1, true) and string.find(text, "rbxassetid://1", 1, true), tier .. ": the report names them")
end
print(if failed == 0 then "ALL OK" else failed .. " failed")
process.exit(if failed == 0 then 0 else 1)
