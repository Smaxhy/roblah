--[[
	A FIGHT TO LOOK AT: a pack in a big hall, a string to its end, and a dodge every way there is. Five seconds each:
		PART=string|perfect|left|right|back|through|skill|ult CLASS=fighter|tanker|assassin|ranger|mage|healer RANK=4 \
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
elseif part == "ult" then
	blows(0.05, 2)
	table.insert(tl, { t = 0.95, look = {} }) -- (the hand leaves the mouse alone while it goes off)
	if env.HELD then
		table.insert(tl, { t = 1, press = "G", long = tonumber(env.HELD) })
	else
		table.insert(tl, { t = 1, cast = "G", tries = 8 })
	end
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
-- ULTS=1: what an ultimate asks the picture for: its name, its way against the way you look, and the turn it gets
if env.ULTS then
	table.insert(tl, 1, { t = -1.55, call = function(K)
		local U, C = K.h.require(K.h.clientRoot.UltFx), K.h.require(K.h.clientRoot.FightCam)
		local function deg(v)
			return if v then math.floor(math.deg(math.atan2(-v.X, -v.Z)) + 0.5) else "none"
		end
		for name, f in U do
			if type(f) == "function" and (name == "call" or name == "land" or name == "play" or name == "left") then
				U[name] = function(I, ...)
					local got = f(I, ...)
					print(string.format("      ULT %s %s shape %s way %s R %s L %s -> %s", name, tostring(type(I) == "table" and I.def and I.def.id), tostring(type(I) == "table" and I.def and I.def.shape), tostring(type(I) == "table" and deg(I.dir)), tostring(type(I) == "table" and I.radius), tostring(type(I) == "table" and I.length), tostring(got)))
					return got
				end
			end
		end
		local real = C.ult
		C.ult = function(at, dir, kind, t)
			local P = K.h.require(K.h.clientRoot.PlayerCamera)
			local got = real(at, dir, kind, t)
			print(string.format("      ULT camera %s way %s look %s t %s -> side %s turn %s", tostring(kind), tostring(deg(dir)), tostring(deg(P.look().LookVector)), tostring(t), tostring(C.st.side), tostring(C.st.beat and C.st.beat.def.yaw)))
			return got
		end
	end })
end
-- BIG=1.2: at that moment, every piece over six studs long within 40 that was not there at the start, by name
if env.BIG then
	local was: any = {}
	table.insert(tl, 1, { t = -1.55, call = function(K)
		for _, p in K.h.service("Workspace"):GetDescendants() do
			was[p] = true
		end
	end })
	table.insert(tl, { t = tonumber(env.BIG), call = function(K)
		local at = K.body().Position
		for _, p in K.h.service("Workspace"):GetDescendants() do
			pcall(function()
				if not was[p] and p:IsA("BasePart") and p.Transparency < 0.9 and math.max(p.Size.X, p.Size.Y, p.Size.Z) > 6 and (p.Position - at).Magnitude < 40 then
					print(string.format("      BIG %s<%s<%s %s %s  %.1f %.1f %.1f", p.Name, p.Parent.Name, p.Parent.Parent.Name, p.Material.Name, p.ClassName, p.Size.X, p.Size.Y, p.Size.Z))
				end
			end)
		end
	end })
end
if env.LOCK then
	table.insert(tl, { t = -0.3, press = "Tab" })
end
-- EYES=1: every dodge, which clip it plays and how far off the nearest foe the body looks right after
if env.EYES then
	table.insert(tl, 1, { t = -1.55, call = function(K)
		local A = K.h.require(K.h.clientRoot.PlayerAnim)
		local real = A.dodge
		A.dodge = function(model, dir, kind, eyes)
			print(string.format("      EYES %s, goes %.1f %.1f, looks %s", tostring(kind), dir.X, dir.Z, if eyes then string.format("%.1f %.1f", eyes.X, eyes.Z) else "where it goes"))
			return real(model, dir, kind, eyes)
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
