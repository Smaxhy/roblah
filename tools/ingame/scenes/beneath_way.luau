-- THE DUNGEON BENEATH, as somebody sees it who walks down it: three seconds at each of ten places, all four stretches, at eye
-- height. CLASS=..., STOPS=hall,well,... (some of them only), DEVICE=phone as ever. LEVEL=low|medium|high. OUT=leave: then out of it again. At every
-- place it says which sky this player has
local process = require("@lune/process")
local V = require("@lune/roblox").Vector3
local CF = require("@lune/roblox").CFrame
local class = process.env.CLASS or "fighter"
local EACH = tonumber(process.env.EACH) or 3 -- (the end, "over", takes 7)
-- { name, which step of the way (or a place from the plate), yaw, pitch, state of the plate }
local STOPS: { any } = {
	{ "hall", V.new(0, 0, -34), 0, -4 },
	{ "statues", V.new(20, 0, -128), -52, -2 },
	{ "well", V.new(0, 0, -398), 0, -24 },
	{ "stones", 13, -30, -12 },
	{ "gallery", V.new(0, -186, -742), 0, 8 },
	{ "high", V.new(-36, -74, -986), 0, 0 },
	{ "doors", V.new(8, -146, -1226), 3, 12 },
	{ "plate", "plate", 12, 2, "dark" },
	{ "above", "plate", 20, -48, "dark" },
	{ "white", "plate", 12, 2, "white" },
	{ "whiteabove", "plate", 20, -48, "white" },
	{ "broken", "plate", 12, -14, "dark", true },
	{ "over", "plate", 12, 2, "over" },
}
local only = process.env.STOPS
if only then
	local some = {}
	for _, s in STOPS do
		if string.find("," .. only .. ",", "," .. s[1] .. ",", 1, true) then
			table.insert(some, s)
		end
	end
	STOPS = some
end
local timeline = {}
for i, s in STOPS do
	table.insert(timeline, { t = (i - 1) * EACH, look = { yaw = s[3], pitch = s[4], pace = 2000 } })
end
local at, said, left = 0, -1, false
return {
	seconds = #STOPS * EACH + (if process.env.OUT then 6 else 0), warm = 1, seed = 91, far = 1100, farFx = 700, fps = 4,
	hunter = { first = "Rowan", class = class, age = 27, rank = 6, form = "hunter_s" },
	place = { setup = function(K)
		if process.env.LEVEL then
			-- (how good this player's device is: low, medium, high)
			local Graphics = K.h.require(K.h.clientRoot.Graphics)
			Graphics.set(process.env.LEVEL)
			print("  graphics: " .. tostring(Graphics.applied))
		end
		local r = K.h.admin({ op = "beneath", to = "down" })
		print("  down: " .. tostring(r and (r.error or r.note or r.ok)))
		K.h.wait(3)
	end },
	camera = { zoom = 15, pitch = -6, yaw = 0 },
	timeline = timeline,
	step = function(K, t)
		local function sky(what: string)
			pcall(function()
				local Lighting = K.h.service("Lighting")
				local k, c = Lighting:FindFirstChildOfClass("Sky"), K.h.service("Workspace").Terrain:FindFirstChildOfClass("Clouds")
				print(string.format("  %5.1f s  %-10s sun, moon and stars: %s, clouds: %s, hour %.1f", t, what, tostring(k and k.CelestialBodiesShown), tostring(c and c.Enabled), Lighting.ClockTime))
			end)
		end
		if math.floor(t) ~= said and t >= 0 then
			said = math.floor(t)
			sky(if t < #STOPS * EACH then STOPS[math.floor(t / EACH) + 1][1] else "(out)")
		end
		if process.env.OUT and t > #STOPS * EACH then
			if not left then
				left = true
				K.S.HunterLive.dungeons.leave(K.me)
				print(string.format("  %5.1f s  they leave", t))
			end
			return
		end
		local i = math.clamp(math.floor(t / EACH) + 1, 1, #STOPS)
		local inst = K.S.HunterLive.dungeons.of(K.me)
		if not inst or t < 0 then
			return
		end
		local s = STOPS[i]
		local L = inst.layout
		if s[5] then
			L.model:SetAttribute("SysPlace", s[5])
		end
		local w = K.S.HunterLive.L and K.S.HunterLive.L.walking and K.S.HunterLive.L.walking[K.me]
		if w then
			w.invulnUntil = os.clock() + 99
		end
		if i ~= at then
			at = i
			local p = if s[2] == "plate" then L.ways.plate + V.new(0, 0, 84) elseif type(s[2]) == "number" then L.ways.steps[s[2]].at else s[2]
			local to = L.at + p + V.new(0, 3.2, 0)
			if inst.safe then
				inst.safe[K.me] = to
			end
			if s[6] and L.tiles then
				-- (those before the Hunter: some crack, some are gone, some hang)
				local T = L.tiles
				local held = T.at(to)
				local k = 0
				for turn = -60, 60, 24 do
					for _, far in { 46, 92 } do
						local a = math.rad(turn + 12)
						local i2 = T.at(to + V.new(-math.sin(a) * far, 0, -math.cos(a) * far))
						if i2 and i2 ~= held and (T.state(i2)) == "on" then
							k += 1
							if k % 3 == 0 then
								T.hang(i2, 26, { secs = 2, tilt = 14 })
							elseif k % 3 == 1 then
								T.drop(i2, {})
							else
								T.warn(i2, 5)
							end
						end
					end
				end
				print("        slabs on the move: " .. k)
			end
			K.me.Character:PivotTo(CF.new(to) * CF.Angles(0, math.rad(s[3]), 0))
			print(string.format("  %5.1f s  %s", t, s[1]))
		end
	end,
	music = false,
}
