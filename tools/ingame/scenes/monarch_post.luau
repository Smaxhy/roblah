--[[
	A MONARCH AGAINST THE SYSTEM, FOR A VIDEO: the player's own body in a crown's outfit and with a weapon that suits it,
	nothing else worn, a hard face. Played once, filmed from anywhere afterwards (draw.js --cams; where
	everybody is, picture by picture, is in the log: lines with @).
		PART=film    the opening film as the game plays it (30 s)
		PART=end     the last blow and the ending film (10 s)
		PART=fight   phase two in the arena: the form, blows, every move, the crown's own ultimate
		MONARCH=edges WEAPON=starfall_edge EYES=ice MOOD=stern SECS=.. TIER=high
]]
local env = require("@lune/process").env
local roblox = require("@lune/roblox")
local V3 = roblox.Vector3.new
local part = env.PART or "film"
local S_: any = {}

local function nums(...: any): string
	local out = {}
	for _, x in { ... } do
		table.insert(out, string.format("%.3f", x))
	end
	return table.concat(out, " ")
end
-- (where the body is: the game's own, or the film's copy of it)
local function bodyAt(K): any
	local kit = S_.kit
	if kit and kit.figure then
		for _, q in kit.figure do
			if q[2] == "torso" and q[1] and q[1].Parent then
				return q[1].CFrame * q[3]:Inverse()
			end
		end
	end
	return K.me.Character.PrimaryPart.CFrame
end

local function dress(K)
	local h, life = K.h, K.life
	for slot in table.clone(life.gear) do
		if slot ~= "weapon" then
			life.gear[slot] = nil
		end
	end
	life.gear.weapon = h.require(h.sharedRoot.Hunter.Weapons).gearId(env.WEAPON or "starfall_edge", 5, false)
	-- (another table: the server reads a look again only when it is another one)
	local look = table.clone(if type(life.r6) == "table" then life.r6 else K.session.profile.Data.r6)
	look.eyes, look.face = env.EYES or "glacier", env.MOOD or "stern"
	look.hair, look.hairDye = env.HAIR or look.hair, env.DYE or look.hairDye
	life.r6 = look
	h.wait(2)
	h.require(h.clientRoot.UI.Kit).auras = env.AURAS ~= nil
end

local DOES: { any } = { { at = 0.5, id = "execution" }, { at = 12.4, id = "sys_hand" } }
local seconds = { film = 31, ["end"] = 11, fight = 27 }
local timeline = {}
if part == "fight" then
	timeline = {
		{ t = 2.2, move = { side = 1 }, long = 0.5 },
		{ t = 6.2, move = { to = "boss", stop = 12 }, long = 1.6 },
		{ t = 7.8, blows = 5, every = 0.36 },
		{ t = 10.4, cast = "Q", tries = 2 },
		{ t = 15.2, cast = "R", tries = 2 },
		{ t = 17.6, cast = "E", tries = 2 },
		{ t = 20.2, cast = "G", tries = 2 },
	}
end
return {
	seconds = tonumber(env.SECS) or seconds[part], warm = 1, seed = 31, far = 1400, farFx = 900,
	hunter = { first = "Rowan", class = "fighter", age = 27, rank = 6, monarch = env.MONARCH or "edges", tier = 3, met = true, admin = { { op = "beneath", to = "ready" } } },
	place = { setup = function(K)
		local h = K.h
		dress(K)
		local C, Films = h.require(h.clientRoot.Cinematics), h.require(h.clientRoot.Films)
		Films.tier = env.TIER or "high"
		local FK = h.require(h.clientRoot.Films.Kit)
		local new = FK.new
		FK.new = function(...)
			local kit = new(...)
			if not kit.bare then
				S_.kit = kit
				print("  the film stands at " .. tostring(kit.O))
			end
			return kit
		end
		for _, name in { "System", "SystemEnd" } do -- (the film's own second, for the log)
			local M = h.require(h.clientRoot.Films[name])
			local made = M.new
			M.new = function(...)
				local film = made(...)
				local at = film.at
				film.at = function(t)
					S_.t = t
					return at(t)
				end
				return film
			end
		end
		if part == "film" then
			h.require(h.clientRoot.HunterLive).walking = true
			h.admin({ op = "beneath", to = "boss", film = true })
			K.HL.dungeons.of(K.me).noFilm = nil
			for _ = 1, 900 do -- (it is built first: the scene begins with its first picture)
				if Films.playing then
					break
				end
				h.wait(0.05)
			end
			return
		end
		if part == "end" then
			h.vtask.spawn(function()
				-- (through client/Cinematics, as in the game: Films.play alone has no sound)
				h.require(h.clientRoot.HunterLive).walking = true
				C.film("systemend", { first = true, long = 13.6 })
			end)
			for _ = 1, 900 do
				if Films.playing then
					break
				end
				h.wait(0.05)
			end
			return
		end
		C.film = function() end
		K.life.flags.bn_saw_system = true
		h.admin({ op = "beneath", to = "boss", film = false })
		local inst = K.HL.dungeons.of(K.me)
		for _ = 1, 300 do
			h.wait(0.1)
			if inst.boss and inst.boss.system and inst.boss.system.seated then
				break
			end
		end
		local g = inst.boss.system
		S_.g = g
		for _, q in g.G.list do
			q.nextAt = math.huge
		end
		g.fell = true
		for _ = 1, 200 do
			h.wait(0.1)
			if g.began and not inst.rooms[4].holdUntil then
				break
			end
		end
		g.P.plainLeft, g.P.nextAt = 99, math.huge
		print("  it stands there: part " .. g.part)
	end },
	camera = { zoom = 22, pitch = -8 },
	timeline = timeline,
	step = function(K, t, _dt)
		if S_.g then
			S_.g.P.nextAt = math.huge
			for _, s in DOES do
				if not s.done and t > s.at then
					s.done = true
					print(string.format("  %.1f  %s: %.2f s", t, s.id, S_.g.P.cast(s.id, S_.g.F.people()) or 0))
				end
			end
		end
		local hum = K.me.Character:FindFirstChildOfClass("Humanoid")
		hum.Health = hum.MaxHealth
		local b = S_.g and S_.g.b and S_.g.b.m and S_.g.b.m.root or nil
		pcall(function()
			print("@ " .. nums(t, S_.t or -1, bodyAt(K):GetComponents()) .. (if b then " | " .. nums(b.CFrame:GetComponents()) else ""))
		end)
		local sec = math.floor(t)
		if sec ~= S_.sec then
			S_.sec = sec
			print(string.format("  %d s: film %s, %s", sec, tostring(K.h.require(K.h.clientRoot.Films).playing), tostring(K.me.Character:GetAttribute("UpForm"))))
		end
	end,
	music = false,
}
