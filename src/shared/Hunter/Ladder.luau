--[[
	THE UPGRADE LADDER (BitLeveling, ORIGINAL game content): plain rules, no Roblox globals.
	The server applies them (server/HunterLive/Ladder), the client shows them (client/UI/
	LadderPanel), the tests walk them (tests/ladder_check).

	(Class advancement in other games: a level gate, then a quest or trial; each step a branch
	chosen early that narrows the later ones; new skills at every step; a few games let a
	reborn character climb further. This ladder keeps that shape, and everything in it is ours.)

	1. SUBCLASS   picked once you hold a Hunter licence and Hunter Level 12, on your class's
	              constellation (Hunter/Subclasses). Your subclass opens its own moves and a
	              branch of five stars.
	2. FILL THE SKY  chart every star of your class's own constellation, and ONE whole branch
	              of your subclass's tree (it has three: attack, defence, movement; any one will
	              do), and the crown of each upgrade you already hold. Then a hidden UPGRADE
	              prompt appears (the city's HUD, the sky panel, the life's DO tab).
	3. THE TRIAL  a super-hard walked Gate (Games/BitLeveling/TrialGates: the S+ trial, then
	              the SS+, then the SSS+). Clear it and your class upgrades:
	                tier 1  S+   a new class name, every move in its first upgraded form
	                tier 2  SS+  a second new name, every move's second form
	                tier 3  SSS+ an ORIGINAL MONARCH of your class and subclass
	              Each tier is a big jump: Health, mana, every blow and every move (POWER below),
	              a ring of four upgrade stars on your constellation, new moves of its own, and the
	              constellation's stars count for more (TREE).
	4. HOW FAR    by the life's rank: S (or re-awakened, or the Leveler) 3 upgrades, up to the
	              Monarch; A 2; B 1 (a buffed constellation and the first forms); C and below none,
	              and the prompt says why.

	Every move has an upgraded form at each tier (Ladder.transform: a new name, bigger, far
	stronger, costs more), and a move at the top of its mastery (rank X) TRANSFORMS past its
	awakened form once you hold an upgrade (Unbound).

	Kept in the player's record (Hunter/Progression's state.up = { [class] = tier }); a life's
	rank caps what it can use of it (Ladder.effective).
]]

local Ladder = {}

Ladder.TIERS = {
	{ tier = 1, mark = "S+", trial = "The S+ Trial", word = "Ascended" },
	{ tier = 2, mark = "SS+", trial = "The SS+ Trial", word = "Sovereign" },
	{ tier = 3, mark = "SSS+", trial = "The SSS+ Trial", word = "Monarch's" },
}
Ladder.MAX = 3
-- the Hunter Level each trial asks for on top of a full sky (the S+, the SS+, the SSS+)
Ladder.LEVEL = { 100, 250, 450 }
-- each tier's jump (index = tier): the move, the body, the blow, the constellation
Ladder.POWER = {
	move = { 1.3, 1.6, 2.0 }, -- a move's damage (and burns): added to its mastery's (Hunter/Scaling RISE)
	size = { 1.15, 1.3, 1.5 }, -- its reach and area
	dur = { 1.1, 1.2, 1.35 }, -- how long it lasts
	mana = { 1.25, 1.5, 1.8 }, -- it costs more
	cd = { 1.05, 1.1, 1.15 }, -- and comes back a little slower
	heal = { 1.15, 1.3, 1.45 }, -- heals
	guard = { 1.08, 1.16, 1.25 }, -- what a guard turns aside
	extra = { 1, 2, 3 }, -- more arrows, blows, jumps
	health = { 1.15, 1.3, 1.5 }, -- the body's Health
	pool = { 1.08, 1.25, 1.5 }, -- the mana pool, all of it felt (it was 1.3 to 2.3 inside a group that let 3% through)
	attack = { 1.3, 1.6, 2.0 }, -- a weapon blow
	speed = { 1.06, 1.12, 1.2 }, -- walking and sprinting in the city
	tree = { 1.15, 1.3, 1.5 }, -- the class constellation's stars count this much
}
-- a move at mastery X with an upgrade: its Unbound form, on top
Ladder.UNBOUND = { power = 1.12, size = 1.2, rank = 10 }
-- MOVEMENT: who can fly over the city (a high Hunter Level, or the SS+ upgrade), a summoner's mount
-- (the owner, Dec 29: only Mages fly; every other class calls a beast of its own, Hunter/Rides.CLASS)
Ladder.FLY_CLASS = "mage"
Ladder.FLY_LEVEL = 250
Ladder.FLY_TIER = 2
Ladder.FLY_SPEED = { 46, 58, 72, 90 } -- by tier (0..3)
Ladder.MOUNT_SPEED = { 1.45, 1.55, 1.7, 1.9 } -- a summoner's mount, by tier (0..3)
Ladder.DASH = { 1, 1.2, 1.4, 1.65 } -- a dodge, a dash and a blink reach this much further (0..3)
local RANK_LETTER = { "E", "D", "C", "B", "A", "S" }

-- somebody the orb read a SECOND time (one life in very many). An ordinary rank-up is not that: lives
-- from before the two were told apart carry both flags
function Ladder.reawakened(f: any): boolean
	return type(f) == "table" and ((f.reawakened_public or (f.reawakened and not f.reassessed)) and true or false)
end

-- how many upgrades a life can take: S (or re-awakened, or the Leveler) 3, A 2, B 1, C and
-- below 0; and why not, when it's 0. WHO CLIMBED has no lid: each rank earned past the one the orb
-- read gives one back (D 1, C 2, B 3), and a born B has all three after the Gates a B is earned with
-- (flags.reassessed, flags.proved: Engine/HunterWorld.reassess)
function Ladder.allowed(rank: number?, flags: any?): (number, string?)
	local r = math.floor(tonumber(rank) or 0)
	local f = if type(flags) == "table" then flags else {}
	if r <= 0 then
		return 0, "Only awakened Hunters can take a class upgrade."
	end
	if r >= 6 or Ladder.reawakened(f) or f.leveler or f.leveler_quiet or f.leveler_told then
		return 3, nil
	end
	if f.reassessed or (f.proved and r >= 4) then
		return math.clamp(r - 1, 1, 3), nil
	end
	if r == 5 then
		return 2, nil
	elseif r == 4 then
		return 1, nil
	end
	return 0, string.format("A %s-rank Hunter's mana can't take a trial Gate's pressure. Upgrades start at B-rank (B: 1, A: 2, S: all 3, up to a Monarch). A re-awakening would change that.", RANK_LETTER[math.clamp(r, 1, 6)])
end

-- how many upgrades a life can still TAKE: its rank's (above) and its difficulty's (the SS+ and the
-- Monarch are for Hard and Extreme: pack.difficulties[id].upgrades). What was earned stays.
function Ladder.canTake(rank: number?, flags: any?, most: number?): (number, string?)
	local n, why = Ladder.allowed(rank, flags)
	if most and n > most then
		return most, "The SS+ upgrade and Monarch need a life on Hard or Extreme."
	end
	return n, why
end

-- the tier a life can USE of what its record holds
function Ladder.effective(stored: number?, rank: number?, flags: any?): number
	local cap = Ladder.allowed(rank, flags)
	return math.clamp(math.min(math.floor(tonumber(stored) or 0), cap), 0, Ladder.MAX)
end

-- the record's tier for a class
function Ladder.stored(state: any, classKey: string?): number
	local up = type(state) == "table" and state.up
	local t = type(up) == "table" and classKey and up[classKey]
	return math.clamp(math.floor(tonumber(t) or 0), 0, Ladder.MAX)
end

-- the subclass charted on a class's constellation (its id), or nil
function Ladder.subclassOf(state: any, classKey: string?, P: any, Sub: any): string?
	local list = type(state) == "table" and state.alloc and classKey and state.alloc[classKey]
	for _, id in list or {} do
		local s = Sub.byNode[id]
		if s and s.class == classKey and P.nodes[id] then
			return s.id
		end
	end
	return nil
end

-- is a star of a class constellation one this Hunter can count toward the next trial?
-- (not another subclass's stars, not an upgrade tier past the one held, not the Monarch's tier.
-- Of the subclass's own tree only one branch and each crown held are asked for: Ladder.progress)
function Ladder.counts(node: any, sub: string?, tier: number): boolean
	if node.sub ~= nil and node.sub ~= sub then
		return false
	end
	if node.subclass and node.sub == nil then
		return false
	end
	if node.upTier ~= nil and node.upTier > tier then
		return false
	end
	if node.upTier ~= nil and node.upTier >= 3 then
		return false
	end
	return true
end
-- what's left before the next trial: { ready, missing (stars), total (stars), sub, tier, next }
function Ladder.progress(state: any, classKey: string?, P: any, Sub: any): any
	local out = { ready = false, missing = 0, total = 0, tier = 0, next = 1 }
	if not classKey or classKey == "none" or not P.trees[classKey] then
		out.why = "Awaken and get a class first."
		return out
	end
	local tier = Ladder.stored(state, classKey)
	out.tier = tier
	out.next = tier + 1
	local sub = Ladder.subclassOf(state, classKey, P, Sub)
	out.sub = sub
	if tier >= Ladder.MAX then
		out.why = "You are a Monarch. There is no higher class."
		return out
	end
	if not sub then
		out.why = "Choose a subclass first (beside your constellation's first star)."
		return out
	end
	local have = {}
	for _, id in (state.alloc and state.alloc[classKey]) or {} do
		have[id] = true
	end
	-- the class's own sky (every star), the subclass's keystone, ONE whole branch of the
	-- subclass's tree (any of the three: the one nearest done counts), and the crown of each
	-- upgrade tier already held (with the two stars that lead to it)
	local branchTotal, branchMissing = { 0, 0, 0 }, { 0, 0, 0 }
	local ringMissing: { [number]: { number } } = {}
	local crownHeld: { [number]: boolean } = {}
	local branchName: { [number]: string } = {}
	for _, id in P.trees[classKey].nodes do
		local node = P.nodes[id]
		if node and Ladder.counts(node, sub, tier) then
			if node.sub == nil or node.subclass then
				out.total += 1
				if not have[id] then
					out.missing += 1
				end
			elseif node.crown then
				crownHeld[node.upTier] = have[id] == true
			elseif node.upTier ~= nil then
				local b = node.branch or 1
				ringMissing[node.upTier] = ringMissing[node.upTier] or { 0, 0, 0 }
				if not have[id] then
					ringMissing[node.upTier][b] += 1
				end
			else
				local b = node.branch or 1
				branchTotal[b] += 1
				branchName[b] = node.branchName or branchName[b]
				if not have[id] then
					branchMissing[b] += 1
				end
			end
		end
	end
	local best = 1
	for b = 2, 3 do
		if branchTotal[b] > 0 and (branchTotal[best] == 0 or branchMissing[b] < branchMissing[best]) then
			best = b
		end
	end
	out.total += branchTotal[best]
	out.missing += branchMissing[best]
	out.branch = branchName[best]
	out.branchLeft = branchMissing[best]
	for u = 1, tier do
		if crownHeld[u] ~= nil then
			out.total += 3
			if not crownHeld[u] then
				local col = ringMissing[u] or { 0, 0, 0 }
				out.missing += 1 + math.min(col[1], col[2], col[3])
				out.crownLeft = (out.crownLeft or 0) + 1
			end
		end
	end
	if out.missing > 0 then
		out.why = string.format("Chart your class's stars, one whole branch of your subclass tree%s first (%d left).", if tier > 0 then " and each upgrade's crown" else "", out.missing)
		return out
	end
	local need = Ladder.LEVEL[tier + 1]
	if P.levelOf and need and P.levelOf(state.xp or 0) < need then
		out.why = string.format("The %s trial needs Hunter Level %d.", Ladder.TIERS[tier + 1].mark, need)
		out.needLevel = need
		return out
	end
	out.ready = true
	return out
end

-- ── the upgraded form of a move ──
local GEOM = { "range", "radius", "width", "splash", "jump" }
local function round(x: number, places: number): number
	local m = 10 ^ places
	return math.floor(x * m + 0.5) / m
end
-- the name of a move at a tier (and the Unbound form of a mastered one)
function Ladder.nameAt(name: string, tier: number, unbound: boolean?, monarchWord: string?): string
	local t = math.clamp(math.floor(tier), 0, Ladder.MAX)
	local out = name
	if t >= 1 then
		local word = if t >= 3 and monarchWord then monarchWord else Ladder.TIERS[t].word
		out = word .. " " .. name
	end
	if unbound then
		out = "Unbound " .. out
	end
	return out
end
-- the move as an upgraded Hunter casts it (ab: Progression.effective's; tier: Ladder.effective's;
-- mastery: its mastery rank; monarchWord: "Edge Monarch's"...). Never changes `ab`.
function Ladder.transform(ab: any, tier: number, mastery: number?, monarchWord: string?): any
	local t = math.clamp(math.floor(tonumber(tier) or 0), 0, Ladder.MAX)
	if t <= 0 or type(ab) ~= "table" then
		return ab
	end
	local P = Ladder.POWER
	local v = table.clone(ab)
	local unbound = (mastery or 0) >= Ladder.UNBOUND.rank
	local power = P.move[t] * (if unbound then Ladder.UNBOUND.power else 1)
	local size = P.size[t] * (if unbound then Ladder.UNBOUND.size else 1)
	v.up = t
	v.unbound = if unbound then true else nil
	v.baseName = ab.baseName or ab.name
	v.name = Ladder.nameAt(ab.name, t, unbound, monarchWord)
	-- (for Hunter/Scaling: the upgrade as a share, to add to the mastery's)
	v.raw, v.rawBurn = ab.raw or ab.mult, ab.rawBurn or ab.burn
	v.tierUp = P.move[t] - 1 + (if unbound then Ladder.UNBOUND.power - 1 else 0)
	if type(v.mult) == "number" then
		v.mult = round(v.mult * power, 4)
	end
	if type(v.burn) == "number" then
		v.burn = round(v.burn * power, 4)
	end
	for _, key in GEOM do
		if type(v[key]) == "number" then
			v[key] = round(v[key] * size, 1)
		end
	end
	if type(v.duration) == "number" then
		v.duration = round(v.duration * P.dur[t], 2)
	end
	if type(v.mana) == "number" then
		v.mana = math.max(1, math.floor(v.mana * P.mana[t] + 0.5))
	end
	if type(v.cd) == "number" then
		v.cd = round(v.cd * P.cd[t], 2)
	end
	if type(v.heal) == "number" then
		v.heal = math.min(1, round(v.heal * P.heal[t], 3))
	end
	if type(v.guard) == "number" then
		v.guard = round(1 - math.min(0.85, (1 - v.guard) * P.guard[t]), 3)
	end
	if type(v.buff) == "table" and type(v.buff.dmg) == "number" then
		v.buff = { dmg = round(1 + (v.buff.dmg - 1) * P.guard[t], 3), speed = v.buff.speed }
	end
	local extra = P.extra[t]
	if v.shape == "volley" or v.shape == "barrage" then
		if type(v.count) == "number" then
			v.count += extra * 2
		end
	elseif v.kind == "chain" and type(v.chains) == "number" then
		v.chains += extra
	elseif v.kind == "strike" and type(v.hits) == "number" then
		v.hits += extra
	end
	if type(v.army) == "number" then
		v.army += extra
	end
	if type(v.stun) == "number" then
		v.stun = round(v.stun * (1 + 0.15 * t), 2)
	end
	if type(v.construct) == "table" then
		v.construct = table.clone(v.construct)
		v.construct.reach = round((v.construct.reach or 7) * size, 1)
		v.construct.speed = round((v.construct.speed or 16) * (1 + 0.1 * t), 1)
	end
	return v
end

-- the body at a tier: Health, mana pool, weapon blows, pace (x)
function Ladder.body(tier: number): any
	local t = math.clamp(math.floor(tonumber(tier) or 0), 0, Ladder.MAX)
	if t <= 0 then
		return { health = 1, pool = 1, attack = 1, speed = 1, tree = 1 }
	end
	local P = Ladder.POWER
	return { health = P.health[t], pool = P.pool[t], attack = P.attack[t], speed = P.speed[t], tree = P.tree[t] }
end

-- may this Hunter fly over the city? (level: Hunter Level; tier: effective)
function Ladder.canFly(level: number?, tier: number?, class: string?): (boolean, string?)
	if class ~= Ladder.FLY_CLASS then
		return false, "Only Mages fly."
	end
	if (tonumber(tier) or 0) >= Ladder.FLY_TIER or (tonumber(level) or 0) >= Ladder.FLY_LEVEL then
		return true, nil
	end
	return false, string.format("Flight comes at Hunter Level %d, or with the SS+ upgrade.", Ladder.FLY_LEVEL)
end

-- the class the Hunter goes by now (for the HUD, the boards)
function Ladder.classTitle(Sub: any, class: string?, sub: string?, tier: number?): string
	return Sub.titleAt(sub, tier, class)
end

-- (tests/ladder_check) the rules' own sense
function Ladder.problems(): { string }
	local out = {}
	for k = 1, Ladder.MAX do
		for key, list in Ladder.POWER do
			if type(list[k]) ~= "number" or list[k] < 1 then
				table.insert(out, key .. ": tier " .. k .. " must be at least 1")
			end
			if k > 1 and list[k] < list[k - 1] then
				table.insert(out, key .. ": each tier is at least the one before")
			end
		end
	end
	if select(1, Ladder.allowed(6)) ~= 3 or select(1, Ladder.allowed(5)) ~= 2 or select(1, Ladder.allowed(4)) ~= 1 or select(1, Ladder.allowed(3)) ~= 0 then
		table.insert(out, "allowed: S 3, A 2, B 1, C 0")
	end
	if select(1, Ladder.allowed(2, { reawakened = true })) ~= 3 then
		table.insert(out, "allowed: a re-awakened Hunter can reach the Monarch")
	end
	if select(1, Ladder.allowed(2, { reassessed = true, reawakened = true })) ~= 1 or select(1, Ladder.allowed(4, { reassessed = true })) ~= 3 or select(1, Ladder.allowed(4, { proved = true })) ~= 3 then
		table.insert(out, "allowed: who climbed gets one back with each rank, all three at B")
	end
	return out
end

return Ladder
