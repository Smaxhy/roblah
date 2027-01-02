--[[
	NPC HUNTERS IN THE LIVE CITY, BOTH SIDES (BitLeveling, server).

	Every one is made from Hunter/NpcHunter (its class, subclass, upgrade, rank and the REAL
	moveset Hunter/NpcMoveset picks for it), so a rank means the same on both sides:

	  HOSTILE   NpcHunters.spawn(spec, at, opts) -> m
	            A Hunter who fights against you: a rival guild's member in a guild war, its guild
	            master, a Hunter-killer. It is a record in Npcs.monsters (so every blow, parry,
	            status, NPC ally and kill credit of the live city works on it unchanged) wearing a
	            Hunter's body (Npcs.responder's rig: a look, a real weapon). It fights through
	            server/HunterLive/MonsterAI with its role's behaviour (a tank bruises forward, a
	            rogue flanks and darts, a ranger and a mage keep their range, a healer mends its
	            side, a summoner calls up beasts, a master leads) and its moves as SPECIALS
	            (Hunter/NpcHunter.specialFor: each marked on the ground before it lands, so they
	            can be dodged, blocked and parried). opts:
	              incident  its side (squad-mates share one: they heal and ward each other)
	              only      fn(kind, victim) -> boolean: who it may fight (a war's members, a
	                        duel's Hunter). Nobody else is targeted, hit, or can hit it.
	              hurtBy    fn(life) -> boolean: whose blows count on it (the same people)
	              boss      true: a guild master or a Hunter-killer (much tougher, leads)
	              onDeath   fn(m): called once when it falls
	              title     the name over its head
	              who       somebody of a guild (server/HunterLive/GuildFolk): their face, their
	                        uniform, their weapon, the crest over their head
	  FRIENDLY  NpcHunters.friendly(rank, class?, at, opts) -> r
	            An NPC Hunter on your side (a responder: server/HunterLive/Allies fights it), with
	            its rank's body and the same real moveset. NpcHunters.squad(rank, n, at, opts)
	            sends several, one of each role first (tank, healer, then damage).

		NpcHunters.install(L)   L = { Npcs, MonsterAI, fx, ALLY_HP? }
		NpcHunters.step(now)    the fallen go (onDeath once, a kill burst, then the body)
		NpcHunters.remove(m)    take one away now (a war ending, a duel settled)
		NpcHunters.live         every hostile one standing, by incident: { [incident] = { m } }
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NpcHunters = {}
NpcHunters.live = {} :: { [any]: { any } }
NpcHunters.all = {} :: { any }

local NpcHunter: any = nil
pcall(function()
	NpcHunter = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("NpcHunter"))
end)
NpcHunters.NpcHunter = NpcHunter

-- a friendly NPC Hunter's Health by rank (as the raid party's: server/HunterLive/Dungeon ALLY_HP)
NpcHunters.ALLY_HP = { 160, 260, 420, 700, 1100, 2000 }
-- what a summoner calls up, by its rank (a beast of the wolves' family at or under it)
local SUMMON = { "grey_wolf", "grey_wolf", "dire_wolf", "frost_wolf", "wolf_alpha", "wolf_alpha" }

local L: any = {}
local serial = 0
-- (a guild's own people: server/HunterLive/GuildFolk)
local function folk(): any
	return require(script.Parent:WaitForChild("GuildFolk"))
end

function NpcHunters.install(l: any)
	L = l
	return NpcHunters
end

local function v3t(v: Vector3): { number }
	return { v.X, v.Y, v.Z }
end

-- its specials into MonsterAI's table (each id once), and the list for its def
local function register(profile: any): ({ string }, string?)
	local S = L.MonsterAI and L.MonsterAI.SPECIALS
	if not (S and NpcHunter) then
		return {}, nil
	end
	local ids = {}
	for id, sp in NpcHunter.specials(profile) do
		if S[id] == nil then
			S[id] = sp
		end
		table.insert(ids, id)
	end
	table.sort(ids)
	-- (a ranger, a mage, a healer and a summoner keep their range with a plain shot of their element)
	local basic = nil
	if profile.range and profile.range > 0 then
		local el = "physical"
		local q = profile.moves and (profile.moves.Q or profile.moves.R)
		if q and q.element then
			el = q.element
		end
		basic = "npc:basic:" .. el
		if S[basic] == nil then
			local c = { 220, 220, 230 }
			pcall(function()
				local A = require((_G.LifeSimTree or ReplicatedStorage.LifeSim).Hunter.Abilities)
				local e = A.ELEMENTS[el]
				if e then
					c = { e.core[1], e.core[2], e.core[3] }
				end
			end)
			S[basic] = { name = "Shot", mech = "shot", windup = 0.5, cd = 2, range = 40, min = 0, speed = 120, radius = 3.5, mult = 0.8, kind = if el == "physical" then "arrow" else "ball", size = 1, c = c, tele = "Casting" }
		end
	end
	return ids, basic
end

-- a hostile NPC Hunter
function NpcHunters.spawn(spec: any, at: Vector3, opts: any?): any?
	local o = opts or {}
	local Npcs = L.Npcs
	if not (Npcs and NpcHunter) then
		return nil
	end
	local profile = NpcHunter.make(spec)
	local ok, r = pcall(Npcs.responder, "hunter", at, o.face or (at + Vector3.new(0, 0, -10)), o.look or (o.who and o.who.look), profile.class)
	if not ok or not r then
		return nil
	end
	-- (its body only: it is not one of the city's helpers)
	local i = table.find(Npcs.responders, r)
	if i then
		table.remove(Npcs.responders, i)
	end
	local model, hum = r.model, r.hum
	serial += 1
	local ids, basic = register(profile)
	local def = {
		id = "npc_hunter",
		name = spec.name or profile.title,
		rank = profile.rank,
		family = "hunters",
		role = profile.role,
		beh = profile.beh,
		hp = profile.hp,
		dmg = profile.dmg,
		speed = profile.speed,
		size = 1,
		sp = ids,
		basic = basic,
		sum = SUMMON[profile.rank],
		reach = profile.reach,
		aggro = o.aggro or 140,
		cd = profile.cd,
		range = math.max(profile.range or 0, 14),
	}
	hum.MaxHealth = profile.hp
	hum.Health = profile.hp
	hum.WalkSpeed = profile.speed
	local name = tostring(spec.name or profile.title)
	model.Name = name
	model:SetAttribute("NpcHunter", true)
	model:SetAttribute("Hostile", true)
	model:SetAttribute("Rank", profile.rank)
	model:SetAttribute("Class", profile.class)
	model:SetAttribute("ClassTitle", profile.title)
	model:SetAttribute("Incident", o.incident)
	if o.title then
		model:SetAttribute("Title", o.title)
	end
	if o.boss or spec.boss then
		model:SetAttribute("Boss", true)
		model:SetAttribute("BossName", name)
	end
	if o.who then
		folk().sign(r, o.who, { rank = false }) -- (somebody of a guild: its crest over them)
	end
	local m = {
		model = model,
		hum = hum,
		who = o.who,
		rank = profile.rank,
		kind = "npc_hunter",
		def = def,
		incident = o.incident or ("npch" .. serial),
		cool = 0,
		home = at,
		hunter = profile,
		name = name,
		npcHunter = true,
		boss = (o.boss or spec.boss) and true or nil,
		only = o.only,
		hurtBy = o.hurtBy,
		onDeath = o.onDeath,
		noCrystal = true,
	}
	-- (only those it is fighting can hurt it)
	m.guard = function(_m: any, amount: number, _crit: boolean?, life: any): (number, boolean?)
		if m.hurtBy and not m.hurtBy(life) then
			return 0, true
		end
		return amount, nil
	end
	L.MonsterAI.prepare(m, os.clock())
	table.insert(Npcs.monsters, m)
	NpcHunters.live[m.incident] = NpcHunters.live[m.incident] or {}
	table.insert(NpcHunters.live[m.incident], m)
	table.insert(NpcHunters.all, m)
	return m
end

function NpcHunters.remove(m: any)
	local i = table.find(NpcHunters.all, m)
	if i then
		table.remove(NpcHunters.all, i)
	end
	local list = NpcHunters.live[m.incident]
	if list then
		local j = table.find(list, m)
		if j then
			table.remove(list, j)
		end
		if #list == 0 then
			NpcHunters.live[m.incident] = nil
		end
	end
	if L.Npcs then
		pcall(L.Npcs.removeMonster, m)
	end
end

-- the fallen: onDeath once, then the body goes
function NpcHunters.step(now: number)
	for _, m in table.clone(NpcHunters.all) do
		local gone = not m.model or not m.model.Parent
		if not gone and m.hum.Health <= 0 and not m.fellAt then
			m.fellAt = now
			m.fallen = true
			local root = m.model.PrimaryPart
			if root and L.fx then
				pcall(L.fx, "kill", { at = v3t(root.Position), rank = m.rank, kind = "npc_hunter" })
			end
			if m.onDeath then
				task.spawn(pcall, m.onDeath, m)
			end
		end
		if gone or (m.fellAt and now - m.fellAt > 1.5) then
			NpcHunters.remove(m)
		end
	end
end

-- the classes a squad is made of: a tank and a healer first, then damage
NpcHunters.ROTATION = { "tanker", "healer", "fighter", "mage", "assassin", "ranger" }

-- a friendly NPC Hunter (a responder that server/HunterLive/Allies fights)
function NpcHunters.friendly(rank: number, class: string?, at: Vector3, opts: any?): any?
	local o = opts or {}
	local Npcs = L.Npcs
	local who = o.who
	class = if who then who.class else class
	local ok, r = pcall(Npcs.responder, "hunter", at, o.face or (at + Vector3.new(0, 0, -10)), o.look or (who and who.look), class)
	if not ok or not r then
		return nil
	end
	local rk = math.clamp(math.floor(rank or 1), 1, 6)
	r.fighter = true
	r.rank = rk
	r.hostLife = o.hostLife
	r.follow = o.follow
	local cls = Npcs.dressAlly and Npcs.dressAlly(r, rk, class)
	local hp = math.floor((NpcHunters.ALLY_HP[rk] or 600) * ((cls and cls.hp) or 1) * (o.hp or 1))
	r.hum.MaxHealth = hp
	r.hum.Health = hp
	r.model.Name = tostring(o.name or "Hunter")
	if who then
		folk().sign(r, who, { rank = false })
	end
	r.model:SetAttribute("Rank", rk)
	r.model:SetAttribute("Class", r.class or class)
	r.model:SetAttribute("NpcHunter", true)
	if o.tag then
		r.model:SetAttribute("Squad", o.tag)
	end
	if o.ally then
		r.ally = o.ally
	end
	return r
end

-- (a squad with a guild's name on it is that guild's own people: "SKYFORGE strike team")
function NpcHunters.squad(rank: number, n: number, at: Vector3, opts: any?): { any }
	local out = {}
	local team = opts and opts.team
	if not team and opts and opts.tag then
		local def = folk().of(opts.tag)
		team = def and folk().team(def, rank, n)
	end
	for k = 1, n do
		local a = k / math.max(1, n) * math.pi * 2
		local spot = at + Vector3.new(math.cos(a) * 8, 0, math.sin(a) * 8)
		-- (on the ground that is there: on a slope some of them began inside it, and some fell)
		pcall(function()
			local hit = workspace:Raycast(spot + Vector3.new(0, 7, 0), Vector3.new(0, -26, 0))
			if hit then
				spot = Vector3.new(spot.X, hit.Position.Y + 3, spot.Z)
			end
		end)
		local o = opts
		if team and team[k] then
			o = table.clone(opts)
			o.who = team[k]
		end
		local r = NpcHunters.friendly(rank, NpcHunters.ROTATION[(k - 1) % #NpcHunters.ROTATION + 1], spot, o)
		if r then
			table.insert(out, r)
		end
	end
	return out
end

return NpcHunters
