--[[
	A POWER FOR THIS GATE (BitLeveling, ORIGINAL). As they walk into a Gate, and again as its halls
	are cleared, every Hunter is shown three powers and picks one. It lasts until they leave. Each
	changes how a blow, a move, a dash or a kill plays, so no two runs are the same run.

	server/HunterLive/GatePowers carries them out, client/UI/PowerPick asks, client/PowerFx draws.

		P.LIST             { id, kind, name, mark, text (%s: its number), v = { I, II, III }, how the number
		                   reads: pct | blows | secs, lean = { [class] = more likely }, deal? }
		P.KINDS            the six kinds. Two powers of one kind are a PAIR: both are a step stronger
		P.level(have, id)  1 to 3: a step for taking it twice, a step for its pair (have = { id, ... })
		P.v(p, level), P.words(p, level)
		P.roll(o)          -> three ids. o = { class, have, rng, nth (which pick of the run), none = { [id] = true } }
		P.most(rank)       how many picks a Gate of that rank gives (the first on the way in)
		P.due(rank, cleared, taken) -> boolean   is one due now, with so many halls behind them?

	A DEAL is a strong one with a price, said on its card. At most one of the three is one, never on the
	first pick. No Roblox globals here.

	KEPT FOR LIFE (server/HunterLive/KeepPower). At four levels a Hunter picks one power that is theirs
	in every Gate from then on, for the class they fight as. On its own it is worth half of level I; it
	counts for pairs, and taking it again in a Gate makes it a whole step stronger: a run starts with a
	direction, and still has to be built.
		P.KEEP_AT          the levels; P.keeps(level) -> how many they may have kept by now
		P.canKeep(id)      a deal, or one that only works whole, can't be kept
		P.level(have, id, kept?), P.after(have, id, kept?)      0.5: kept, and nothing else to it
		P.rollKeep(o)      -> three ids. o = { class, kept, rng }
]]
local P = {}

P.KINDS = {
	storm = { name = "STORM", element = "lightning" },
	fire = { name = "FIRE", element = "fire" },
	frost = { name = "FROST", element = "frost" },
	shade = { name = "SHADE", element = "void" },
	light = { name = "LIGHT", element = "holy" },
	stone = { name = "STONE", element = "earth" },
	deal = { name = "DEAL", element = "blood" },
}
P.ORDER = { "storm", "fire", "frost", "shade", "light", "stone" }

P.LIST = {
	-- ── storm: quick hands, quick feet ──
	{ id = "bolt", kind = "storm", name = "Fifth Blow", mark = "fall", v = { 0.9, 1.3, 1.8 }, blows = true, text = "Every fifth blow calls lightning on the foe and two beside it, %s each." },
	{ id = "orbs", kind = "storm", name = "Circling Sparks", mark = "field", v = { 0.5, 0.7, 0.95 }, blows = true, text = "Each move leaves two sparks circling you. They leap at near foes, %s each.", lean = { mage = 2, ranger = 1.5 } },
	{ id = "charge", kind = "storm", name = "Charged Step", mark = "dash", v = { 0.7, 0.95, 1.3 }, pct = true, text = "Run a while and your next blow lands %s harder and leaps to two more.", lean = { assassin = 1.5, fighter = 1.5 } },
	{ id = "spring", kind = "storm", name = "Quick Return", mark = "up", v = { 0.12, 0.17, 0.23 }, pct = true, text = "All your moves are ready again %s sooner.", lean = { mage = 1.5, healer = 1.5 } },
	{ id = "fork", kind = "storm", name = "Forked Aim", mark = "chain", v = { 0.35, 0.5, 0.65 }, pct = true, text = "The first foe your E hits passes %s of it on to three more.", lean = { ranger = 1.5 } },

	-- ── fire: more of it, everywhere ──
	{ id = "pyre", kind = "fire", name = "They Burst", mark = "burst", v = { 0.8, 1.1, 1.5 }, blows = true, text = "Foes you finish blow up. %s to all near them." },
	{ id = "ember", kind = "fire", name = "Lit Edge", mark = "slash", v = { 1, 1.4, 1.9 }, blows = true, text = "The last blow of a string sets them on fire, %s over three seconds.", lean = { fighter = 1.5, assassin = 1.5 } },
	{ id = "trail", kind = "fire", name = "Burning Step", mark = "spikes", v = { 0.3, 0.42, 0.56 }, blows = true, text = "Your dash leaves fire behind you, %s twice a second.", lean = { assassin = 2 } },
	{ id = "stars", kind = "fire", name = "Falling Stars", mark = "fall", v = { 1.3, 1.8, 2.4 }, blows = true, text = "After your ultimate, five stars fall on your foes. %s each.", lean = { mage = 2 }, ult = true },
	{ id = "fever", kind = "fire", name = "Fever", mark = "up", v = { 0.012, 0.017, 0.023 }, pct = true, text = "Each blow you land makes you %s stronger, twenty times. Being hit halves it.", lean = { fighter = 1.5 } },

	-- ── frost: hold them ──
	{ id = "freeze", kind = "frost", name = "Cold Edge", mark = "spikes", v = { 0.18, 0.25, 0.34 }, pct = true, text = "A crit freezes a foe for a second. You hit frozen and slowed foes %s harder.", lean = { assassin = 1.5, ranger = 1.5 } },
	{ id = "ice", kind = "frost", name = "Ice Step", mark = "dash", v = { 0.25, 0.35, 0.47 }, blows = true, text = "Your dash leaves ice. Foes on it crawl, and take %s twice a second.", lean = { ranger = 1.5, mage = 1.5 } },
	{ id = "shards", kind = "frost", name = "Shatter", mark = "fan", v = { 0.6, 0.85, 1.15 }, blows = true, text = "Every third string throws ice shards all around you, %s each.", lean = { fighter = 1.5, tanker = 1.5 } },
	{ id = "calm", kind = "frost", name = "Cold Blood", mark = "beam", v = { 0.35, 0.5, 0.65 }, pct = true, text = "Not hit for five seconds: your next move is free and %s harder.", lean = { mage = 1.5, ranger = 2 } },

	-- ── shade: twice, and from behind ──
	{ id = "twice", kind = "shade", name = "Second Voice", mark = "blink", v = { 0.45, 0.6, 0.8 }, pct = true, text = "Whatever your Q hits is hit again a moment later, for %s of it." },
	{ id = "mirror", kind = "shade", name = "Left Behind", mark = "figure", v = { 1.5, 2, 2.7 }, blows = true, text = "Dodge just in time and your shadow stays. It strikes all around it, %s.", lean = { assassin = 2 } },
	{ id = "cut", kind = "shade", name = "Cut Through", mark = "slash", v = { 0.8, 1.1, 1.45 }, blows = true, text = "Dash through foes to cut them, %s each.", lean = { assassin = 2, fighter = 1.5 } },
	{ id = "hunger", kind = "shade", name = "Hunger", mark = "up", v = { 0.03, 0.042, 0.056 }, pct = true, text = "Each foe you finish makes you %s stronger till the hall is clear, ten times." },

	-- ── light: stay up ──
	{ id = "mote", kind = "light", name = "Small Lights", mark = "heal", v = { 0.035, 0.048, 0.064 }, pct = true, text = "Every foe you finish leaves a light. It flies to you: %s of your Health and MP." },
	{ id = "mend", kind = "light", name = "Kind Blade", mark = "heal", v = { 0.018, 0.025, 0.034 }, pct = true, text = "The last blow of a string gives you %s of your Health back.", lean = { fighter = 1.5, tanker = 1.5 } },
	{ id = "answer", kind = "light", name = "Answering Light", mark = "chain", v = { 0.8, 1.1, 1.5 }, blows = true, text = "When you heal anyone, the foe nearest them takes %s.", lean = { healer = 4 }, only = { healer = true } },
	{ id = "notyet", kind = "light", name = "Not Yet", mark = "shield", v = { 0.35, 0.5, 0.7 }, pct = true, text = "Once in this Gate, the blow that would end you leaves you standing with %s of your Health." },
	{ id = "over", kind = "light", name = "Overflow", mark = "shield", v = { 0.14, 0.19, 0.26 }, pct = true, text = "Healing past full becomes a shield, up to %s of Health.", lean = { healer = 3 }, only = { healer = true } },

	-- ── stone: let them come ──
	{ id = "shell", kind = "stone", name = "Stone Skin", mark = "shield", v = { 0.08, 0.11, 0.15 }, pct = true, text = "Every ten seconds a shield grows on you, %s of your Health. It bursts when it breaks.", lean = { tanker = 2 } },
	{ id = "thorn", kind = "stone", name = "Thorns", mark = "spikes", v = { 1, 1.4, 1.9 }, blows = true, text = "Whoever hits you is hit back, %s.", lean = { tanker = 2.5 } },
	{ id = "quake", kind = "stone", name = "Heavy Landing", mark = "burst", v = { 0.7, 0.95, 1.3 }, blows = true, text = "Your R shakes the ground where it lands. All near it stumble and take %s.", lean = { tanker = 1.5, fighter = 1.5 } },
	{ id = "wide", kind = "stone", name = "Long Arm", mark = "wave", v = { 0.4, 0.55, 0.74 }, pct = true, text = "The last blow of a string reaches everyone near the foe, for %s of it.", lean = { fighter = 2, tanker = 1.5 } },
	{ id = "wall", kind = "stone", name = "Stand By Me", mark = "wall", v = { 0.11, 0.15, 0.2 }, pct = true, text = "Your T also puts a shield on you and everyone near, %s of Health.", lean = { tanker = 2, healer = 2 } },

	-- ── deals: strong, and they cost something ──
	{ id = "glass", kind = "deal", deal = true, name = "Thin Skin", mark = "strike", v = { 0.4, 0.4, 0.4 }, pct = true, text = "You hit %s harder. You take 25%% more." },
	{ id = "fast", kind = "deal", deal = true, name = "No Bottles", mark = "down", v = { 0.25, 0.25, 0.25 }, pct = true, text = "You hit %s harder. No potions in this Gate." },
	{ id = "game", kind = "deal", deal = true, name = "Bigger Game", mark = "taunt", v = { 0.25, 0.25, 0.25 }, pct = true, text = "The boss has %s more Health. It leaves a second chest." },
	{ id = "crowd", kind = "deal", deal = true, name = "Full House", mark = "figure", v = { 1, 1, 1 }, text = "More foes in every hall from here. Each hall leaves a crystal more." },
}
P.byId = {}
for _, p in P.LIST do
	P.byId[p.id] = p
end

-- (the first four of a Hunter's levels that bring nothing else as big: Hunter/Milestones says so too)
P.KEEP_AT = { 15, 25, 35, 45 }
P.HALF = 0.5
-- these do one thing once, or hold a foe still: half of that is nothing, or no less than all of it
local WHOLE = { notyet = true, freeze = true }
function P.keeps(level: number?): number
	local n = 0
	for _, at in P.KEEP_AT do
		n += if (tonumber(level) or 0) >= at then 1 else 0
	end
	return n
end
function P.canKeep(id: any): boolean
	local p = type(id) == "string" and P.byId[id] or nil
	return p ~= nil and not p.deal and not WHOLE[p.id]
end

function P.level(have: { string }, id: string, kept: { string }?): number
	local p = P.byId[id]
	if not p then
		return 0
	end
	local mine, kin, own = 0, 0, false
	for _, h in have do
		if h == id then
			mine += 1
		elseif P.byId[h] and P.byId[h].kind == p.kind then
			kin += 1
		end
	end
	for _, h in kept or {} do
		if h == id then
			own = true
		elseif P.byId[h] and P.byId[h].kind == p.kind then
			kin += 1
		end
	end
	if p.deal then
		return if mine > 0 then 1 else 0
	end
	if mine == 0 then
		-- (kept: half of a first step alone, a whole one beside another of its kind)
		return if not own then 0 elseif kin > 0 then 1 else P.HALF
	end
	return math.min(3, mine + (if own then 1 else 0) + (if kin > 0 then 1 else 0))
end
-- the level it would have if it were picked now, and whether that makes a pair
function P.after(have: { string }, id: string, kept: { string }?): (number, boolean)
	local list = table.clone(have)
	table.insert(list, id)
	local p, pair = P.byId[id], false
	for _, all in { have, kept or {} } do
		for _, h in all do
			pair = pair or (h ~= id and P.byId[h] ~= nil and P.byId[h].kind == p.kind and not p.deal)
		end
	end
	return P.level(list, id, kept), pair
end
function P.v(p: any, level: number): number
	return if level < 1 then p.v[1] * P.HALF else p.v[math.clamp(level, 1, 3)]
end
function P.words(p: any, level: number): string
	local v = P.v(p, level)
	local s = if p.pct then string.format((if v < 0.1 and v * 100 % 1 > 0.05 then "%.1f%%" else "%.0f%%"), v * 100) elseif p.blows then (if v == 1 then "one blow" else string.format((if v % 1 < 0.05 then "%.0f blows" else "%.1f blows"), v)) else tostring(v)
	return (string.format(p.text, s))
end

-- how many a Gate gives. E and D: short ones, two or three; the great ones five
P.MOST = { 2, 3, 3, 4, 4, 5 }
function P.most(rank: number): number
	return P.MOST[math.clamp(math.floor(rank), 1, 6)]
end
-- the first on the way in, then one for every second hall (E: after the first, it has so few)
function P.due(rank: number, cleared: number, taken: number): boolean
	if taken >= P.most(rank) then
		return false
	end
	if taken == 0 then
		return true
	end
	return cleared >= (if rank <= 1 then taken else taken * 2 - 1)
end

function P.roll(o: any): { string }
	local rng = o.rng
	local have = o.have or {}
	local kept = o.kept or {}
	local none = o.none or {}
	local kinds: { [string]: number } = {}
	local roots: { [string]: boolean } = {}
	for _, h in have do
		local p = P.byId[h]
		if p and not p.deal then
			kinds[p.kind] = (kinds[p.kind] or 0) + 1
		end
	end
	for _, h in kept do
		local p = P.byId[h]
		if p then
			roots[p.kind] = true
		end
	end
	local pool = {}
	local total = 0
	for _, p in P.LIST do
		local lv = P.level(have, p.id, kept)
		local fits = not none[p.id] and (p.only == nil or p.only[o.class or ""] == true)
		if fits and not (p.deal and ((o.nth or 1) < 2 or lv > 0)) and lv < 3 then
			local w = (if p.deal then 0.45 else 1) * (p.lean and p.lean[o.class or ""] or 1)
			-- (one that makes a pair comes a little more often: that's what a run builds up to)
			if not p.deal and lv == 0 and kinds[p.kind] then
				w *= 1.7
			elseif not p.deal and roots[p.kind] then
				-- (what they keep for life pulls its own kind, itself among it)
				w *= 1.35
			elseif lv > 0 then
				w *= 0.8
			end
			total += w
			table.insert(pool, { p = p, w = w })
		end
	end
	local out, had, deals = {}, {}, 0
	while #out < 3 and #pool > 0 do
		local r = rng:NextNumber() * total
		local at = #pool
		for i, e in pool do
			r -= e.w
			if r <= 0 then
				at = i
				break
			end
		end
		local e = table.remove(pool, at)
		total -= e.w
		local p = e.p
		-- (three of different kinds; one deal at most)
		if (p.deal and deals > 0) or (not p.deal and had[p.kind]) then
			continue
		end
		had[p.kind] = true
		deals += if p.deal then 1 else 0
		table.insert(out, p.id)
	end
	return out
end
-- the three to keep one of: none that can't be, none they have
function P.rollKeep(o: any): { string }
	local none = {}
	local kept = o.kept or {}
	for _, p in P.LIST do
		none[p.id] = not P.canKeep(p.id) or table.find(kept, p.id) ~= nil
	end
	return P.roll({ class = o.class, rng = o.rng, nth = 1, none = none, kept = kept })
end

return P
