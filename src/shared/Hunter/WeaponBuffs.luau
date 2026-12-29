--[[
	WEAPON BUFFS (BitLeveling): a weapon's own signature effect, on top of its numbers. ORIGINAL
	to this game.

	WHO HAS ONE (Hunter/Weapons.buffOf):
		a named weapon      its own buff (Weapons.list `buff`), at every star: the top weapons of
		                    each family and all twenty of the Journal's legendary arms
		★★★ and Shiny       any other weapon at ★★★, or Shiny, carries its FAMILY's masterwork
		                    buff (Weapons.FAMILIES[f].buff)
	A buff is part of the weapon's identity: it comes from the base, the stars and the shine,
	which are all in the gear id, so it goes wherever the weapon goes (the Forge, a trade, the
	Auction House, an heir). Each is { id, name, text, kind } plus the numbers it overrides.

	KINDS (the numbers are each kind's default; a buff may set its own within the bands below):
		on a blow that lands (a weapon blow: the chain, a heavy blow, a plunge; never a move)
		  nova       every Nth blow sets off a blast around the target          proc "burst"
		  chain      a chance a blow arcs to more foes nearby                   proc "chain"
		  mark       blows leave a mark on the target; the Nth mark bursts      proc "mark", then "burst"
		  lifesteal  every Nth blow heals the wielder a share of their Health   proc "heal"
		  echo       a chance a blow strikes again a beat later, softer         proc "echo"
		  execute    a blow on a foe under 15% Health lands twice as hard       proc "execute"
		on an event
		  finisher   a chain's last blow (or a heavy one) sends a cutting wave  proc "slash"
		  ward       a perfect dodge (a blow slipped) raises a shield that      proc "shield"
		             takes `guard` of every blow for `dur` seconds
		passives and conditionals (no proc: they change the numbers)
		  haste      blows come quicker            crit       more and harder crits
		  mana       MP comes back faster          fury       at low Health: harder and quicker
		  precision  at full Health: more and harder crits

	CAPS, so nothing chains forever: a proc's own blow never sets off another proc; each kind
	has its own cooldown; a wielder sets off at most CAP.perWindow procs in any CAP.window
	seconds; a nova hits at most CAP.targets foes, a chain arcs at most CAP.arcs times; damage
	is a share of the blow that set it off (never the crit's), a heal at most CAP.heal of max
	Health. Between Hunters (a duel) a proc lands at PVP.share of its weight, never more than
	PVP.cap of the other Hunter's max Health (server/HunterLive/Arena).

	The server (server/HunterLive/init.luau) keeps a state per player and asks this module; it
	then deals the damage and tells clients
		{ fx = "proc", kind, element?, at | from + to, rank, player? }
	with kind one of PROCS. This module needs no Roblox globals.
]]

local WeaponBuffs = {}

-- the only proc kinds the client draws
WeaponBuffs.PROCS = { "burst", "chain", "slash", "mark", "heal", "shield", "execute", "echo" }
WeaponBuffs.CAP = { perWindow = 3, window = 1.0, targets = 6, arcs = 3, heal = 0.06 }
WeaponBuffs.PVP = { share = 0.5, cap = 0.06 }

-- group: what sets it off ("hit", "finisher", "dodge", "passive"); proc: what clients draw
WeaponBuffs.KINDS = {
	nova = { group = "hit", proc = "burst", every = 4, share = 0.6, radius = 10 },
	chain = { group = "hit", proc = "chain", chance = 0.25, share = 0.5, arcs = 2, jump = 16, cd = 0.8 },
	mark = { group = "hit", proc = "mark", stacks = 3, share = 1.2, splash = 0.5, radius = 7, last = 6 },
	lifesteal = { group = "hit", proc = "heal", every = 5, heal = 0.04, cd = 2 },
	echo = { group = "hit", proc = "echo", chance = 0.2, share = 0.5, delay = 0.25, cd = 0.6 },
	execute = { group = "hit", proc = "execute", below = 0.15, share = 1.0, boss = 0.35, cd = 3 },
	finisher = { group = "finisher", proc = "slash", share = 0.8, range = 18, width = 5 },
	ward = { group = "dodge", proc = "shield", guard = 0.6, dur = 3, cd = 8 },
	haste = { group = "passive", haste = 0.12 },
	crit = { group = "passive", crit = 0.08, critMult = 0.15 },
	mana = { group = "passive", manaRegen = 0.3 },
	fury = { group = "passive", below = 0.35, dmg = 0.25, haste = 0.1 },
	precision = { group = "passive", above = 0.95, crit = 0.15, critMult = 0.25 },
}
-- what a buff may set for itself, and the band it must stay in (tests/buffs_check)
WeaponBuffs.BANDS = {
	every = { 3, 6 }, chance = { 0.1, 0.35 }, share = { 0.3, 1.2 }, stacks = { 2, 5 }, heal = { 0.02, 0.06 },
	below = { 0.1, 0.4 }, above = { 0.8, 1 }, haste = { 0.05, 0.2 }, crit = { 0.03, 0.2 }, critMult = { 0.05, 0.4 },
	manaRegen = { 0.1, 0.5 }, dmg = { 0.1, 0.35 }, guard = { 0.4, 0.8 }, dur = { 2, 5 }, arcs = { 1, 3 },
}

local ORDINAL = { "1st", "2nd", "3rd", "4th", "5th", "6th" }
-- an element as a word that describes (a "blazing" blast) and as a thing (it arcs "flame")
local ELEMENT_ADJ = {
	fire = "blazing", frost = "freezing", lightning = "crackling", venom = "venomous", void = "void", holy = "shining",
	wind = "howling", earth = "quaking", water = "rushing", sound = "ringing", mana = "mana", life = "living",
}
local ELEMENT_NOUN = {
	fire = "flame", frost = "frost", lightning = "lightning", venom = "venom", void = "void", holy = "light",
	wind = "wind", earth = "stone", water = "water", sound = "sound", mana = "mana", life = "life",
}
local function pct(x: number): number
	return math.floor(x * 100 + 0.5)
end
local function word(element: string?): string
	local w = element and ELEMENT_ADJ[element]
	return if w then w .. " " else ""
end

-- the numbers of a buff: its kind's defaults with its own on top
local defCache: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
function WeaponBuffs.def(buff: any): any?
	if type(buff) ~= "table" then
		return nil
	end
	local have = defCache[buff]
	if have then
		return have
	end
	local k = WeaponBuffs.KINDS[buff.kind]
	if not k then
		return nil
	end
	local d: any = { kind = buff.kind, id = buff.id }
	for key, v in k do
		d[key] = v
	end
	for key in WeaponBuffs.BANDS do
		if type(buff[key]) == "number" then
			d[key] = buff[key]
		end
	end
	defCache[buff] = d
	return d
end

-- the one line a card shows, written from the numbers (so the words never disagree with them)
function WeaponBuffs.describe(buff: any, element: string?): string
	local d = WeaponBuffs.def(buff)
	if not d then
		return ""
	end
	local k = d.kind
	if k == "nova" then
		return string.format("Every %s hit sets off a %sblast around the target.", ORDINAL[d.every] or (d.every .. "th"), word(element))
	elseif k == "chain" then
		return string.format("%d%% chance a hit arcs %s to %d more foes.", pct(d.chance), ELEMENT_NOUN[element or ""] or "mana", d.arcs)
	elseif k == "mark" then
		return string.format("Hits leave a %smark; the %s mark bursts.", word(element), ORDINAL[d.stacks] or tostring(d.stacks))
	elseif k == "lifesteal" then
		return string.format("Every %s hit heals you for %d%% of your Health.", ORDINAL[d.every] or tostring(d.every), pct(d.heal))
	elseif k == "echo" then
		return string.format("%d%% chance a hit strikes again a beat later.", pct(d.chance))
	elseif k == "execute" then
		return string.format("Hits on foes under %d%% Health land %s.", pct(d.below), if d.share >= 1 then "twice as hard" else pct(d.share) .. "% harder")
	elseif k == "finisher" then
		return string.format("A combo's last hit sends out a %swave.", if element and ELEMENT_ADJ[element] then word(element) else "cutting ")
	elseif k == "ward" then
		return string.format("A perfect dodge raises a shield for %d seconds.", math.floor(d.dur + 0.5))
	elseif k == "haste" then
		return string.format("Attacks %d%% faster.", pct(d.haste))
	elseif k == "crit" then
		return string.format("+%d%% crit chance, and crits hit %d%% harder.", pct(d.crit), pct(d.critMult))
	elseif k == "mana" then
		return string.format("MP comes back %d%% faster.", pct(d.manaRegen))
	elseif k == "fury" then
		return string.format("Below %d%% Health: hit %d%% harder, and faster.", pct(d.below), pct(d.dmg))
	elseif k == "precision" then
		return string.format("At full Health: +%d%% crit chance, crits hit harder.", pct(d.crit))
	end
	return ""
end

-- a buff as a weapon carries it: { id, name, text, kind, ...its own numbers }
function WeaponBuffs.make(id: string, name: string, kind: string, opts: any?, element: string?): any
	local b: any = { id = id, name = name, kind = kind }
	for k, v in opts or {} do
		b[k] = v
	end
	b.text = WeaponBuffs.describe(b, element)
	return b
end

-- ── the fight ────────────────────────────────────────────────────────────────
-- a wielder's running state (the server keeps one per player). seed: any number; the chances
-- come from the state's own sequence, so a fight replays the same way from the same seed
function WeaponBuffs.state(seed: number?): any
	return { hits = 0, cd = {}, recent = {}, marks = setmetatable({}, { __mode = "k" }), seed = math.floor(math.abs(seed or 1)) % 2147483646 + 1, fired = 0 }
end
local function rand(st: any): number
	st.seed = (st.seed * 48271) % 2147483647
	return st.seed / 2147483647
end
-- room under the cap: at most CAP.perWindow procs in the last CAP.window seconds
local function room(st: any, now: number): boolean
	local keep = {}
	for _, t in st.recent do
		if now - t < WeaponBuffs.CAP.window then
			table.insert(keep, t)
		end
	end
	st.recent = keep
	return #keep < WeaponBuffs.CAP.perWindow
end
local function spend(st: any, now: number, key: string, cd: number?)
	table.insert(st.recent, now)
	st.cd[key] = now + (cd or 0)
	st.fired += 1
end
local function ready(st: any, now: number, key: string): boolean
	return (st.cd[key] or 0) <= now
end

--[[ A weapon blow that landed. ctx = { now, target (any key: the foe it landed on first),
	hp (that foe's share of Health before the blow), boss (a boss or an elite), finisher (the
	chain's last blow, or a heavy one) }. Returns the proc to carry out, or nil:
		{ kind (a PROCS kind), buff, share?, radius?, arcs?, jump?, heal?, delay?, pop?, sigil? }
	A mark's first stack is a sigil only ({ kind = "mark", sigil = true }: drawn, no damage,
	not counted against the cap); its last is the pop ({ kind = "burst", pop = true }). ]]
function WeaponBuffs.onBlow(st: any, buff: any, ctx: any): any?
	local d = WeaponBuffs.def(buff)
	if not d or not st or type(ctx) ~= "table" or ctx.target == nil then
		return nil
	end
	local now = ctx.now or 0
	st.hits += 1
	local k = d.kind
	if d.group == "finisher" then
		if not ctx.finisher then
			return nil
		end
	elseif d.group ~= "hit" then
		return nil
	end
	if k == "mark" then
		local m = st.marks[ctx.target]
		if not m or m.untilT < now then
			m = { n = 0, untilT = 0 }
			st.marks[ctx.target] = m
		end
		m.n = math.min(d.stacks, m.n + 1)
		m.untilT = now + d.last
		if m.n < d.stacks then
			return if m.n == 1 then { kind = "mark", buff = d.id, sigil = true } else nil
		end
		-- (a full mark waits for room under the cap: the next blow pops it)
		if not room(st, now) then
			return nil
		end
		st.marks[ctx.target] = nil
		spend(st, now, k, d.cd)
		return { kind = "burst", buff = d.id, pop = true, share = d.share, splash = d.splash, radius = d.radius }
	end
	-- (the count runs whether or not the cap lets this one through)
	local nth = (d.every ~= nil) and (st.hits % d.every == 0)
	if not ready(st, now, k) or not room(st, now) then
		return nil
	end
	if k == "nova" or k == "lifesteal" then
		if not nth then
			return nil
		end
	elseif k == "chain" or k == "echo" then
		if rand(st) >= d.chance then
			return nil
		end
	elseif k == "execute" then
		if (ctx.hp or 1) >= d.below then
			return nil
		end
	end
	spend(st, now, k, d.cd)
	local p: any = { kind = d.proc, buff = d.id }
	if k == "nova" then
		p.share, p.radius = d.share, d.radius
	elseif k == "chain" then
		p.share, p.arcs, p.jump = d.share, math.min(d.arcs, WeaponBuffs.CAP.arcs), d.jump
	elseif k == "lifesteal" then
		p.heal = math.min(d.heal, WeaponBuffs.CAP.heal)
	elseif k == "echo" then
		p.share, p.delay = d.share, d.delay
	elseif k == "execute" then
		p.share = if ctx.boss then d.boss else d.share
	elseif k == "finisher" then
		p.share, p.range, p.width = d.share, d.range, d.width
	end
	return p
end

-- a perfect dodge (a blow slipped): the shield, or nil
function WeaponBuffs.onDodge(st: any, buff: any, now: number): any?
	local d = WeaponBuffs.def(buff)
	if not d or not st or d.group ~= "dodge" then
		return nil
	end
	if not ready(st, now, d.kind) or not room(st, now) then
		return nil
	end
	spend(st, now, d.kind, d.cd)
	return { kind = d.proc, buff = d.id, guard = d.guard, dur = d.dur }
end

-- what a buff does to the numbers right now (hp: the wielder's share of Health):
-- { haste = x (blow waits), crit = +, critMult = +, dmg = x, manaRegen = x }
local NONE = table.freeze({ haste = 1, crit = 0, critMult = 0, dmg = 1, manaRegen = 1 })
WeaponBuffs.NONE = NONE
function WeaponBuffs.passive(buff: any, hp: number?): any
	local d = WeaponBuffs.def(buff)
	if not d or d.group ~= "passive" then
		return NONE
	end
	local share = hp or 1
	local k = d.kind
	if k == "haste" then
		return { haste = 1 - d.haste, crit = 0, critMult = 0, dmg = 1, manaRegen = 1 }
	elseif k == "crit" then
		return { haste = 1, crit = d.crit, critMult = d.critMult, dmg = 1, manaRegen = 1 }
	elseif k == "mana" then
		return { haste = 1, crit = 0, critMult = 0, dmg = 1, manaRegen = 1 + d.manaRegen }
	elseif k == "fury" then
		if share <= d.below then
			return { haste = 1 - d.haste, crit = 0, critMult = 0, dmg = 1 + d.dmg, manaRegen = 1 }
		end
	elseif k == "precision" then
		if share >= d.above then
			return { haste = 1, crit = d.crit, critMult = d.critMult, dmg = 1, manaRegen = 1 }
		end
	end
	return NONE
end

-- the problems with a buff (tests/buffs_check; an empty list means it's sound)
function WeaponBuffs.problems(buff: any): { string }
	local out = {}
	local where = "buff " .. tostring(type(buff) == "table" and buff.id)
	if type(buff) ~= "table" or type(buff.id) ~= "string" or type(buff.name) ~= "string" or type(buff.text) ~= "string" then
		table.insert(out, where .. ": needs an id, a name and a line of text")
		return out
	end
	if not WeaponBuffs.KINDS[buff.kind] then
		table.insert(out, where .. ": unknown kind " .. tostring(buff.kind))
	end
	for key, band in WeaponBuffs.BANDS do
		local v = buff[key]
		if v ~= nil and (type(v) ~= "number" or v < band[1] or v > band[2]) then
			table.insert(out, string.format("%s: %s %s is outside %g..%g", where, key, tostring(v), band[1], band[2]))
		end
	end
	local words = 0
	for _ in string.gmatch(buff.text, "%S+") do
		words += 1
	end
	if words > 13 or #buff.text < 10 then
		table.insert(out, where .. ": its line should be one short sentence (" .. words .. " words)")
	end
	if #buff.name > 26 then
		table.insert(out, where .. ": name too long")
	end
	return out
end

return WeaponBuffs
