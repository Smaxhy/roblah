--[[
	THE SYSTEM's weapon and the six wings become one (client/ArchFx/Arms), for any class:
		CLASS=healer RIG_REAL=1 lune run tools/ingame/play arch_arms OUTDIR
	On open ground in the city, so that little else is in the picture (GATE=1: in a real Gate, before its boss).
	The weapon as it is; the coming, with the camera before them; once round them; a string of blows; fire, then ice; all
	six lit; a string again. VIEW=close: the camera right behind the shoulder.
]]
local env = require("@lune/process").env
local CLASS = env.CLASS or "fighter"
local CROWN = { fighter = "anvil", tanker = "mountain", assassin = "veil", ranger = "horizon", mage = "furnace", healer = "bloom" }
local ARM = { fighter = "bn_last_rule", tanker = "bn_shut_door", assassin = "bn_no_face", ranger = "bn_broken_orbit", mage = "bn_bare_core", healer = "bn_undo" }
-- (the testers' menu puts it in the bag, where another one is in the hand already)
local function inHand(K: any)
	local life = K.S.sessions[K.me].profile.Data.life
	for i, x in life.stash or {} do
		if string.find(x, ARM[CLASS], 1, true) then
			table.remove(life.stash, i)
			life.gear.weapon = x
			K.h.wait(1)
			return
		end
	end
end
local close, gate = env.VIEW == "close", env.GATE == "1"
local tl: { any } = {
	{ t = -1.6, look = { yaw = 200, pitch = -5, pace = 9 } },
	{ t = -5, call = inHand },
	{ t = 1, cast = "Z", tries = 1 },
	{ t = 4.4, look = { yaw = 285, pitch = -6, pace = 4 } },
	{ t = 5.6, look = { yaw = 20, pitch = if close then -6 else -12, pace = 4 } },
	-- (somebody to strike, who stands it all)
	{ t = 6.2, call = function(K: any)
		if not gate then
			local m = K.HL.npcs.spawnMonster(6, (K.body().CFrame * K.h.roblox.CFrame.new(0, 0, -9)).Position, nil, "grave_knight", true)
			if m then
				m.hum.MaxHealth, m.hum.Health, m.inertUntil = 1e9, 1e9, math.huge
			end
		end
	end },
	{ t = 6.8, blows = 5, every = 0.36 },
	{ t = 9.2, cast = "R", tries = 3 },
	{ t = 10.6, look = { yaw = 200, pitch = -5, pace = 5 } },
	{ t = 12.4, look = { yaw = 20, pitch = -12, pace = 5 } },
	{ t = 13.2, cast = "E", tries = 3 },
	{ t = 14.4, look = { yaw = 200, pitch = -5, pace = 5 } },
	{ t = 15.6, admin = { op = "archLit" } },
	{ t = 17.4, look = { yaw = 20, pitch = -12, pace = 5 } },
	{ t = 18, blows = 5, every = 0.36 },
}
return {
	seconds = tonumber(env.LONG) or 21, seed = 5, warm = if gate then 2 else 9,
	hunter = { first = "Rowan", class = CLASS, monarch = CROWN[CLASS], tier = 3, arch = true, met = true, admin = { { op = "weaponNamed", base = ARM[CLASS], stars = 5 } } },
	place = if gate
		then { gate = { rank = 6, dungeon = "celestial", layout = "climb", boss = true }, ordinary = true, moments = false, tough = 4 }
		else { setup = function(K: any)
			inHand(K)
			-- (the most open piece of ground near the city's start: nothing overhead, nothing within a shout)
			local C = K.h.roblox
			local V3, ray = C.Vector3, K.h.Loader.globals.TestRaycast
			local root = K.body().CFrame.Position
			local best: any, most = nil, 0
			for i = 0, 399 do
				local a, r = i * 2.4, 12 * math.sqrt(i) + 10
				local x, z = root.X + math.cos(a) * r, root.Z + math.sin(a) * r
				local down = ray(V3.new(x, 180, z), V3.new(0, -220, 0), nil)
				if down and math.abs(down.Position.Y) < 8 then
					local free = 60
					for k = 0, 11 do
						for _, y in { 2, 5, 10 } do
							local wall = ray(down.Position + V3.new(0, y, 0), V3.new(math.cos(k * 0.5236), 0, math.sin(k * 0.5236)) * 60, nil)
							free = if wall then math.min(free, (wall.Position - down.Position).Magnitude) else free
						end
					end
					if free > most then
						best, most = down.Position, free
					end
				end
			end
			print(string.format("  the open ground: %.0f studs free", most))
			if best then
				-- (hedges and lamps near it stand in the camera's way)
				for _, p in K.h.service("Workspace"):GetDescendants() do
					if p:IsA("BasePart") and p.Size.Y > 1.5 and p.Size.Magnitude < 70 then
						local off = p.CFrame.Position - best
						if off.Y > 0 and math.sqrt(off.X ^ 2 + off.Z ^ 2) < 34 then
							p:Destroy()
						end
					end
				end
				K.me.Character:PivotTo(C.CFrame.new(best + V3.new(0, 3, 0)))
				K.h.wait(0.6)
			end
		end },
	camera = { zoom = tonumber(env.ZOOM) or (if close then 5 else 8), pitch = -8 },
	timeline = tl,
	music = false,
}
