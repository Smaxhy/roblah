--[[
	A FIGHT TO LOOK AT: a pack in a big hall, a string to its end, and a dodge every way there is. Five seconds each:
		PART=reel|string|perfect|left|right|back|through|skill CLASS=fighter|tanker|assassin|ranger|mage|healer RANK=4 \
			lune run tools/ingame/play combat_show OUT
]]
local process = require("@lune/process")
local env = process.env
local class = env.CLASS or "fighter"
local rank = tonumber(env.RANK or "4") :: number
local near = ({ fighter = 5, tanker = 5, assassin = 4.5, ranger = 20, mage = 20, healer = 16 })[class] or 5
local part = env.PART or "string"
local roll, dash = "C", "LeftShift"
local tl: { any } = {
	{ t = -1.6, look = { at = "foes", pitch = -10, pace = 3 } },
	{ t = -1.5, move = { to = "foe", stop = near } },
}
local function away(t: number, go: any, key: string)
	table.insert(tl, { t = t, move = go, long = 0.5 })
	table.insert(tl, { t = t + 0.05, press = key })
	table.insert(tl, { t = t + 0.75, move = { to = "foe", stop = near } })
end
local function blows(t: number, n: number, heavy: boolean?)
	table.insert(tl, { t = t, blows = n, every = 0.36 })
	if heavy then
		table.insert(tl, { t = t + n * 0.36 + 0.06, blow = "heavy" })
	end
end
if part == "string" then
	blows(0.1, 4)
	blows(2, 3, true)
elseif part == "perfect" then
	-- (a dodge out of a blow that lands, as the server counts one, and the answer to it)
	blows(0.05, 2)
	table.insert(tl, { t = 0.95, move = { ahead = -0.4, side = env.WAY == "right" and 1 or -1 }, long = 0.5 })
	table.insert(tl, { t = 1, press = roll })
	table.insert(tl, { t = 1.12, call = function(K)
		local f = K.foes()[1]
		K.HL.buffs.strikePlayer(f.m, K.me, 20)
	end })
	table.insert(tl, { t = 1.9, move = { to = "foe", stop = near } })
	blows(2.1, 4)
elseif part == "reel" then
	-- (one fight from the first blow to the last foe, for a video: SECS=17 TOUGH=1)
	local function struck(t: number, side: number)
		table.insert(tl, { t = t, move = { ahead = -0.3, side = side }, long = 0.5 })
		table.insert(tl, { t = t + 0.05, press = roll })
		table.insert(tl, { t = t + 0.17, call = function(K)
			local f = K.foes()[1]
			if f then
				K.HL.buffs.strikePlayer(f.m, K.me, 20)
			end
		end })
		table.insert(tl, { t = t + 0.95, move = { to = "foe", stop = near } })
	end
	blows(0.1, 4, true)
	away(2.3, { side = -1 }, roll)
	blows(3.2, 3)
	struck(4.4, 1)
	blows(5.5, 4, true)
	table.insert(tl, { t = 7.7, cast = "Q", tries = 6 })
	away(9.2, { ahead = -1 }, dash)
	table.insert(tl, { t = 10.2, cast = "R", tries = 6 })
	away(11.7, { ahead = 1 }, roll)
	blows(12.6, 4, true)
	table.insert(tl, { t = 14.6, cast = "G", tries = 8 })
elseif part == "skill" then
	table.insert(tl, { t = 0.2, cast = "Q", tries = 6 })
	table.insert(tl, { t = 2.2, cast = "R", tries = 6 })
else
	local go = ({ left = { side = -1 }, right = { side = 1 }, back = { ahead = -1 }, through = { ahead = 1 } })[part]
	blows(0.05, 2)
	away(1, go, roll)
	blows(2.1, 2)
	away(3.1, go, dash)
end
-- TRACE=1: every tenth of a second, which way you face against where each near foe stands (degrees), and the picture's way
-- LIT=1.9: at that moment, every bright piece that lies or stands near you, by name
if env.LIT then
	table.insert(tl, { t = tonumber(env.LIT), call = function(K)
		local at, seen = K.body().Position, {}
		for _, p in K.h.service("Workspace"):GetDescendants() do
			pcall(function()
				if p:IsA("BasePart") and p.Transparency < 0.9 and (p.Position - at).Magnitude < 11 and (p.Color.R + p.Color.G + p.Color.B > 2.3 or p.Material.Name == "Neon" or p.Parent.Name == "CombatFxPool") then
					local key = string.format("%s<%s %s %s", p.Name, p.Parent.Name, p.Material.Name, p.ClassName)
					local e = seen[key] or { n = 0 }
					e.n += 1
					e.s = string.format("%.1f %.1f %.1f  rgb %d %d %d  clear %.2f", p.Size.X, p.Size.Y, p.Size.Z, p.Color.R * 255, p.Color.G * 255, p.Color.B * 255, p.Transparency)
					seen[key] = e
				end
			end)
		end
		for k, e in seen do
			print("      LIT " .. k .. " x" .. e.n .. "  " .. e.s)
		end
	end })
end
if env.TRACE then
	table.insert(tl, 1, { t = -1.55, call = function(K)
		local B = K.h.require(K.h.clientRoot.BlowSteer)
		local real = B.blow
		B.blow = function(model, move, aim, o)
			local ok, to = pcall(real, model, move, aim, o)
			local root = model and model:FindFirstChild("HumanoidRootPart")
			print(string.format("      BLOW move %s aim %s -> %s %s; anchored %s, flying %s, steering %s", tostring(move and (move.id or move.does or "a move")), if aim then string.format("%d %d %d", aim[1], aim[2], aim[3]) else "none", tostring(ok), tostring(if type(to) == "table" then "a point" else to), tostring(root and root.Anchored), tostring(root and root:FindFirstChild("FlightFacing") ~= nil), tostring(B._now() ~= nil)))
			return to
		end
	end })
	for i = 0, (tonumber(env.SECS or "4.6") :: number) * 10 - 2 do
		table.insert(tl, { t = i * 0.1 + 0.01, call = function(K)
			local cf = K.body().CFrame
			local line = {}
			local function off(to: any): number
				local p = cf:PointToObjectSpace(cf.Position + to)
				return math.floor(math.deg(math.atan2(p.X, -p.Z)) + 0.5)
			end
			for k, f in K.foes() do
				if k <= 3 then
					table.insert(line, string.format("%d at %.1f", off(f.at - cf.Position), f.far))
				end
			end
			local st = K.h.require(K.h.clientRoot.BlowSteer)._now()
			local steer = "-"
			if st then
				local r = st.foe and st.foe.PrimaryPart
				steer = string.format("to %d, t %.2f of %.2f, foe %s", off(st.dir), st.t, st.hold, if r then string.format("%d at %.1f", off(r.CFrame.Position - cf.Position), (r.CFrame.Position - cf.Position).Magnitude) else "nobody")
			end
			print(string.format("      TRACE %.1f foes %s | picture %d | steer %s | turns by itself %s", i * 0.1, table.concat(line, ", "), off(K.World.api.camera().CFrame.LookVector), steer, tostring(K.me.Character.Humanoid.AutoRotate)))
		end })
	end
end
return {
	seconds = tonumber(env.SECS or "4.6"), seed = tonumber(env.SEED or "31"), warm = 2.4,
	hunter = { first = "Kit", class = class, preset = env.PRESET or "typicalB", monarch = env.MONARCH, tier = if env.MONARCH then 3 else nil, age = 24 },
	place = { gate = { rank = rank, dungeon = env.PLACE or "citadel", layout = "linear" }, room = 2 },
	monsters = { only = true, { id = env.FOE or "grave_knight", rank = rank, at = { { -4, 16 }, { 1, 17 }, { 6, 16 } }, tough = tonumber(env.TOUGH or "2"), hard = 0.5 } },
	camera = { zoom = tonumber(env.ZOOM or "13"), pitch = -11 },
	timeline = tl,
	music = false,
}
