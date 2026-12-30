--[[
	AN NPC HUNTER: WHO THEY ARE AND HOW HARD THEY HIT (shared, pure: no Roblox services).

	The owner: "improve NPCs overall, their skills", "NPCs are extremely weak and useless when
	they team up with you", "strong hunters who are actually able to kill S ranks". Every NPC
	Hunter the live city puts down (a raid's party, the Association's relief, the squad sent at
	a world boss, a rival guild's Hunters in a guild war, its master, a Hunter-killer) is made
	here from one spec, so a rank means the same everywhere and an S-rank is frightening.

		NpcHunter.make(spec) -> profile
			spec = { class?, sub?, rank, tier?, seed?, name?, boss?, strength?, family? }
			profile = { class, sub, tier, rank, role, beh, title, moves = { Q, E, R, T, G },
			            hp, dmg, speed, reach, cd, range, strength, boss }
		NpcHunter.roleOf(class, sub?, moves?) -> "tank" | "healer" | "mage" | "rogue" | "ranger"
		                                        | "fighter" | "summoner"
		NpcHunter.subFor(class, rank, seed) -> sub?     (C and up always, D half the time)
		NpcHunter.specialFor(ab, rank) -> special        a MonsterAI special built from a move:
		                                                  its own shape, reach, numbers and colour
		NpcHunter.specials(profile) -> { id = special }   every move of a hostile one's set
		NpcHunter.strength(ab, slot?) -> number           a move's blow, against a plain quick move
		NpcHunter.ultNow(ctx) -> boolean                 when an NPC's ultimate is worth it
		NpcHunter.FOE, NpcHunter.ROLES, NpcHunter.BEH    the numbers

	Moves come from Hunter/NpcMoveset.pick (the abilities job's one picker): the class's own
	moves up to the rank, the subclass's, the upgrades' and, at the top, a Monarch's. A hostile
	NPC Hunter fights through server/HunterLive/MonsterAI (its behaviour by role, its specials
	from these moves: telegraphed, dodgeable, parryable); a friendly one through
	server/HunterLive/Allies, which reads the same moves.
]]

local NpcHunter = {}

local Abilities: any, Moveset: any, Ladder: any, Sub: any = nil, nil, nil, nil
local function mods()
	if Abilities == nil then
		Abilities = require(script.Parent:WaitForChild("Abilities"))
		Moveset = require(script.Parent:WaitForChild("NpcMoveset"))
		Ladder = require(script.Parent:WaitForChild("Ladder"))
		Sub = require(script.Parent:WaitForChild("Subclasses"))
	end
	return Abilities, Moveset, Ladder, Sub
end

NpcHunter.CLASSES = { "fighter", "tanker", "assassin", "ranger", "mage", "healer" }
local LETTER = { "E", "D", "C", "B", "A", "S" }
NpcHunter.LETTER = LETTER

-- A HOSTILE NPC Hunter's numbers by rank (E..S): Health, a plain blow, pace. A Gate's monster of
-- the same rank has a fraction of this (Hunter/Monsters.RANK_HP, RANK_DMG): a
-- Hunter is a Hunter. Its Health asks a player of its own rank for about twelve seconds of steady
-- hitting (a boss three and a half times that); its plain blow takes a twelfth of that player's
-- Health, its ultimate over a third (server/HunterLive strikePlayer caps any blow: Hunter/Scaling.ONE_BLOW). An
-- S-rank NPC two ranks above you is a wall that hits like a Gate's boss.
NpcHunter.FOE = {
	hp = { 400, 850, 2100, 5800, 15000, 43000 },
	dmg = { 13, 21, 34, 56, 88, 160 },
	speed = { 18, 19, 20, 22, 24, 27 },
}
-- what a role does to those numbers, and how it fights (MonsterAI behaviour)
NpcHunter.ROLES = {
	tank = { hp = 1.55, dmg = 0.8, spd = -2, cd = 1.25, beh = "brute", reach = 7 },
	fighter = { hp = 1.15, dmg = 1.1, spd = 0, cd = 0.9, beh = "melee", reach = 7 },
	rogue = { hp = 0.85, dmg = 1.15, spd = 4, cd = 0.7, beh = "swarm", reach = 6 },
	ranger = { hp = 0.85, dmg = 0.95, spd = 1, cd = 1.1, beh = "ranged", reach = 6, range = 36 },
	mage = { hp = 0.8, dmg = 1.05, spd = -1, cd = 1.3, beh = "caster", reach = 6, range = 30 },
	healer = { hp = 0.9, dmg = 0.6, spd = 0, cd = 1.3, beh = "healer", reach = 6, range = 24 },
	summoner = { hp = 0.95, dmg = 0.85, spd = -1, cd = 1.25, beh = "summoner", reach = 6, range = 26 },
}
-- a guild master or a Hunter-killer: a boss among Hunters (leads its pack, much tougher)
NpcHunter.BOSS = { hp = 3.4, dmg = 1.3, beh = "leader" }
NpcHunter.BEH = {}
for role, r in NpcHunter.ROLES do
	NpcHunter.BEH[role] = r.beh
end

-- the subclasses that fight through what they call up
local SUMMONERS = { beastcaller = true, gravecaller = true }

-- (a hash of a string or a number: the same every time)
local function hashOf(x: any): number
	local s = tostring(x)
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483647
	end
	return h
end
NpcHunter.hashOf = hashOf

-- a subclass for an NPC Hunter: from C up every one has picked theirs, at D half have
function NpcHunter.subFor(class: string, rank: number, seed: any?): string?
	local _, _, _, S = mods()
	local list = S.byClass[class]
	if not list or #list == 0 then
		return nil
	end
	local h = hashOf(tostring(seed or 0) .. ":" .. class)
	local r = math.clamp(math.floor(tonumber(rank) or 1), 1, 6)
	if r < 2 or (r == 2 and h % 2 == 0) then
		return nil
	end
	return list[h % #list + 1].id
end

function NpcHunter.roleOf(class: string?, sub: string?, moves: any?): string
	if sub and SUMMONERS[sub] then
		return "summoner"
	end
	-- (a set built round what it calls up: two or more of its moves are constructs)
	if type(moves) == "table" then
		local n = 0
		for _, ab in moves do
			if type(ab) == "table" and ab.kind == "construct" then
				n += 1
			end
		end
		if n >= 2 then
			return "summoner"
		end
	end
	if class == "tanker" then
		return "tank"
	elseif class == "healer" then
		return "healer"
	elseif class == "mage" then
		return "mage"
	elseif class == "assassin" then
		return "rogue"
	elseif class == "ranger" then
		return "ranger"
	end
	return "fighter"
end

-- a move's blow, against a plain quick move of its own tier (1 = a Q; an ultimate ~2.5-3.5)
local SLOT_K = { Q = 1, E = 1.05, R = 1.15, T = 1, G = 1.6 }
function NpcHunter.strength(ab: any, slot: string?): number
	if type(ab) ~= "table" then
		return 1
	end
	local A = mods()
	local t = math.clamp(math.floor(tonumber(ab.tier) or 1), 1, 6)
	local ref = (A.SLOT_BASE.Q.mult or 1.6) * A.TIER.power[t]
	local m = (tonumber(ab.mult) or ref) / math.max(0.01, ref)
	if ab.slot == "G" and A.ULT then
		m /= A.ULT.mult -- (the players' ultimates were raised; what is cast AT you wasn't)
	end
	local s = slot or ab.slot or "Q"
	return math.clamp(m * (SLOT_K[s] or 1), 0.6, if s == "G" then 3.6 else 2.4)
end

-- the moves an NPC Hunter fights with, as cast at its tier (Hunter/NpcMoveset)
local function movesOf(class: string, sub: string?, rank: number, tier: number, family: string?): any
	local _, M = mods()
	local ok, set = pcall(M.pick, class, sub, rank, tier, family)
	if not ok or type(set) ~= "table" then
		return {}
	end
	local out = {}
	for slot, ab in set do
		local ok2, t = pcall(M.transform, ab, tier, sub)
		out[slot] = if ok2 and t then t else ab
	end
	return out
end

function NpcHunter.make(spec: any): any
	local A, M, L, S = mods()
	spec = spec or {}
	local rank = math.clamp(math.floor(tonumber(spec.rank) or 1), 1, 6)
	local seed = spec.seed or spec.name or rank
	local class = spec.class
	if type(class) ~= "string" or not table.find(NpcHunter.CLASSES, class) then
		class = NpcHunter.CLASSES[hashOf(tostring(seed) .. ":class") % #NpcHunter.CLASSES + 1]
	end
	local sub = spec.sub
	if sub ~= nil and not (S.byId[sub] and S.byId[sub].class == class) then
		sub = nil
	end
	if sub == nil and spec.sub ~= false then
		sub = NpcHunter.subFor(class, rank, seed)
	end
	-- the class upgrade: what the spec says (a guild master, a killer), else rolled by rank
	local cap = L.allowed(rank, nil)
	local tier = tonumber(spec.tier)
	if tier == nil then
		local i = 0
		local t2, s2 = M.roll(class, rank, function()
			i += 1
			return (hashOf(tostring(seed) .. ":up" .. i) % 10000) / 10000
		end)
		tier = t2 or 0
		if tier > 0 and sub == nil then
			sub = s2
		end
	end
	tier = math.clamp(math.floor(tier or 0), 0, cap)
	if sub == nil then
		tier = 0
	end
	local moves = movesOf(class, sub, rank, tier, spec.family)
	local role = NpcHunter.roleOf(class, sub, moves)
	local R = NpcHunter.ROLES[role]
	local F = NpcHunter.FOE
	-- (an upgrade's body counts half here: a Sovereign is tougher, not a different game)
	local raw = L.body(tier)
	local body = {
		health = 1 + ((raw.health or 1) - 1) * 0.5,
		attack = 1 + ((raw.attack or 1) - 1) * 0.4,
		speed = 1 + ((raw.speed or 1) - 1) * 0.5,
	}
	local strength = math.clamp(tonumber(spec.strength) or 1, 0.3, 4)
	local boss = spec.boss == true
	local hp = F.hp[rank] * R.hp * (body.health or 1) * strength * (if boss then NpcHunter.BOSS.hp else 1)
	local dmg = F.dmg[rank] * R.dmg * (body.attack or 1) * strength * (if boss then NpcHunter.BOSS.dmg else 1)
	local title = nil
	pcall(function()
		title = L.classTitle(S, class, sub, tier)
	end)
	local _ = A
	return {
		name = spec.name,
		class = class,
		sub = sub,
		tier = tier,
		rank = rank,
		letter = LETTER[rank],
		role = role,
		beh = if boss then NpcHunter.BOSS.beh else R.beh,
		title = title or (string.upper(string.sub(class, 1, 1)) .. string.sub(class, 2)),
		moves = moves,
		hp = math.floor(hp / 10 + 0.5) * 10,
		dmg = math.floor(dmg * 2 + 0.5) / 2,
		speed = math.clamp(F.speed[rank] + R.spd, 12, 32) * (body.speed or 1),
		reach = R.reach,
		range = R.range or 0,
		cd = R.cd,
		strength = strength,
		boss = boss,
	}
end

-- ── a move as a MonsterAI special (for the Hunters who fight against you) ──────────────────
-- Every special winds up where you can see it (a ring, a line, a cone on the ground), so what a
-- hostile Hunter casts can be dodged, blocked or parried like a monster's. The windup grows with
-- the move's weight: an ultimate's ring takes over a second to fill.
local function colorOf(ab: any): { number }
	local A = mods()
	local el = A.ELEMENTS[ab.element or "physical"] or A.ELEMENTS.physical
	return { el.core[1], el.core[2], el.core[3] }
end
local AIM_DRAW = { meteor = "meteor", cataclysm = "meteor", smite = "bolt", pillar = "bolt", chain = "bolt" }
local SELF_SHAPES = { nova = true, shockwave = true, taunt = true }
local CONE_SHAPES = { cone = true, slash = true }
local VOLLEY_SHAPES = { volley = true, barrage = true }
function NpcHunter.specialFor(ab: any, rank: number?): any?
	if type(ab) ~= "table" or type(ab.kind) ~= "string" then
		return nil
	end
	local r = math.clamp(math.floor(tonumber(rank) or tonumber(ab.tier) or 1), 1, 6)
	local slot = ab.slot or "Q"
	local mult = NpcHunter.strength(ab, slot)
	local ult = slot == "G"
	local windup = math.clamp(0.45 + (tonumber(ab.cast) or 0) * 0.6 + (if ult then 0.75 else 0), 0.4, 1.6)
	local cd = math.clamp((tonumber(ab.cd) or 6) * 0.8, 3, if ult then 28 else 18)
	local c = colorOf(ab)
	local sp: any = { name = ab.name or ab.id, windup = windup, cd = cd, mult = mult, c = c, move = ab.id, slot = slot, element = ab.element }
	local kind, shape = ab.kind, ab.shape
	local range = math.clamp(tonumber(ab.range) or 40, 8, 80)
	local radius = math.clamp(tonumber(ab.radius) or 8, 4, if ult then 22 else 14)
	if kind == "projectile" and not VOLLEY_SHAPES[shape] then
		sp.mech, sp.range, sp.min, sp.speed, sp.radius = "shot", range, 4, math.clamp(tonumber(ab.speed) or 110, 60, 160), 4.2
		sp.tele, sp.kind, sp.size = "Casting", if ab.element == "physical" then "arrow" else "ball", 1.2
	elseif kind == "projectile" or kind == "zone" then
		sp.mech, sp.range, sp.radius, sp.delay = "mark", range, radius, 0.5
		sp.tele, sp.draw = "Casting", if kind == "zone" then "cloud" else "rain"
		if kind == "zone" then
			sp.ticks = 3
			sp.mult = mult * 0.45
		end
	elseif kind == "beam" then
		sp.mech, sp.len, sp.width, sp.range = "line", math.clamp(tonumber(ab.range) or 40, 14, 70), math.clamp(tonumber(ab.width) or 4, 3.5, 8), range
		sp.tele = "Casting"
	elseif kind == "chain" then
		sp.mech, sp.range, sp.radius, sp.delay = "mark", range, 5, 0
		sp.tele, sp.draw = "Casting", "bolt"
	elseif kind == "aoe" and SELF_SHAPES[shape] or kind == "taunt" then
		sp.mech, sp.radius = "aoe", math.clamp(radius, 6, if ult then 20 else 13)
		sp.tele, sp.draw = "Charging", "burst"
	elseif kind == "aoe" and CONE_SHAPES[shape] then
		sp.mech, sp.len, sp.angle = "cone", math.clamp(tonumber(ab.range) or 12, 8, 22), if shape == "slash" then 45 else 70
		sp.tele, sp.draw = "Charging", "burst"
	elseif kind == "aoe" then
		sp.mech, sp.range, sp.radius, sp.delay = "mark", range, radius, math.clamp(tonumber(ab.delay) or 0.4, 0, 1.2)
		sp.tele, sp.draw = "Casting", AIM_DRAW[shape] or "burst"
	elseif kind == "strike" then
		sp.mech, sp.len, sp.angle = "cone", math.clamp(tonumber(ab.range) or 10, 7, 14), 50
		sp.tele, sp.draw = "Charging", "burst"
	elseif kind == "dash" then
		if shape == "leap" then
			sp.mech, sp.range, sp.min, sp.radius, sp.air = "jump", math.clamp(range, 10, 34), 6, math.clamp(radius, 5, 10), 0.5
		else
			sp.mech, sp.range, sp.min, sp.speedMult = "dash", math.clamp(range, 12, 40), 8, 2.6
		end
		sp.tele = "Charging"
	elseif kind == "blink" then
		sp.mech, sp.range, sp.min = "blink", math.clamp(range, 10, 36), 5
		sp.tele = "Casting"
	elseif kind == "heal" then
		sp.mech, sp.radius, sp.amount = "heal", 35, math.clamp((tonumber(ab.heal) or 0.15) * 1.2, 0.08, 0.3)
		sp.tele, sp.mult = "Casting", 0
		sp.cd = math.max(sp.cd, 6)
	elseif kind == "shield" then
		if ab.allies then
			sp.mech, sp.radius, sp.dur = "ward", 25, math.clamp(tonumber(ab.duration) or 4, 2, 5)
		else
			sp.mech, sp.dur = "shield", math.clamp(tonumber(ab.duration) or 3, 2, 4)
		end
		sp.tele, sp.mult = "Casting", 0
	elseif kind == "buff" then
		sp.mech, sp.radius, sp.dur = "buff", 35, math.clamp(tonumber(ab.duration) or 6, 4, 10)
		sp.tele, sp.mult = "Casting", 0
	elseif kind == "construct" then
		sp.mech, sp.n, sp.cap = "summon", math.clamp(tonumber(ab.army) or 1, 1, 3), if r >= 5 then 3 else 2
		sp.tele, sp.mult = "Casting", 0
		sp.cd = math.max(sp.cd, 14)
	else
		return nil
	end
	return sp
end

-- every move of a hostile Hunter's set, as specials keyed by an id MonsterAI can hold
function NpcHunter.specials(profile: any): { [string]: any }
	local out = {}
	for slot, ab in profile.moves or {} do
		local sp = NpcHunter.specialFor(ab, profile.rank)
		if sp then
			out["npc:" .. tostring(ab.id) .. ":" .. tostring(profile.tier or 0) .. ":" .. tostring(slot)] = sp
		end
	end
	return out
end

-- WHEN AN ULTIMATE IS WORTH IT. ctx = { crowd (monsters near the target), boss (fighting one),
-- bossShare (its Health left, 0..1), phase (it just changed phase), friendLow (a friend under a
-- third), downed (friends down), role, ready }. A healer saves it for a friend in trouble; the rest
-- for a crowd, a boss on its last legs or the moment its phase turns, an elite, or a rescue.
function NpcHunter.ultNow(ctx: any): boolean
	if not ctx or ctx.ready == false then
		return false
	end
	local role = ctx.role or "fighter"
	if role == "healer" then
		return (ctx.friendLow or 0) >= 1 or (ctx.downed or 0) >= 1
	end
	if role == "tank" and (ctx.friendLow or 0) >= 1 and (ctx.crowd or 0) >= 1 then
		return true
	end
	if ctx.phase then
		return true
	end
	if ctx.boss then
		local s = tonumber(ctx.bossShare) or 1
		return s <= 0.5 or (ctx.crowd or 0) >= 3
	end
	return (ctx.crowd or 0) >= 3 or ctx.elite == true
end

return NpcHunter
