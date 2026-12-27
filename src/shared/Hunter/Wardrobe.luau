--[[
	THE WARDROBE: the side characters (the street crowd, passing Hunters, the Association's people,
	students, generated rivals and acquaintances, the people in a cutscene) dressed from what the
	named people wear, mixed. Pure data, no Instances.

	The pool is every named person's look as Looks.forPerson resolves it (Roster.luau, the saga's
	cast, every guild's master and officers), cut into pieces, each tagged with who wore it:
		slots     top (with its colour and trim), bottoms (with colour), shoes, gloves, armour (with
		          its colour: a Hunter's only), headwear, back (with colour), face and neck, weapon
		          (a Hunter's only); and each accessory a piece of its own
		tags      civ (a civilian wore it) or a Hunter's class, and the rank band (0 civilian,
		          1 E-D, 2 C-B, 3 A-S)
		uniforms  a person in a uniform (the Association's, a school's, a kitchen's) is kept whole:
		          their pieces never go into the mix; the uniform goes in as one, as its preset
		          has it (not the person's own signature piece over it)
	A side character draws compatible pieces: a civilian only what civilians wear (never a
	Hunter's armour or weapon), a Hunter what Hunters of their class wear at their band or below.
	Who they are (face, eyes, brows, hair and its colour, skin, build, marks) is Looks.forPerson's
	own derivation from their id. They never wear a named person's whole outfit, nor show a named
	person's signature (Looks.signature), and a set of signatures already about (opts.taken) keeps
	the crowd different from itself.

		Wardrobe.named() -> { { id, base, opts, from } }   the named people the pool is made from
		Wardrobe.pool() -> pool                             built once
		Wardrobe.dress(id, opts, base?) -> (look, sig)      opts: civilian, class, rank, home,
		                                                    traits, student (a whole school uniform),
		                                                    staff (a whole Association uniform),
		                                                    taken (signatures about); base: the
		                                                    uniform worn whole when the pool has
		                                                    none of the kind asked for
		(Looks.forPerson(id, base, { mixed = true, ... }) comes here)
		Wardrobe.basics(seed) -> { basic }                  basic looks: simple mixes, a few per
		                                                    class and some civilians
		Wardrobe.basicFor(cat, seed) -> basic               one for a class (or "civilian"): a new
		                                                    character's first outfit, the creator's
		                                                    RANDOM
		Wardrobe.applyBasic(look, basic) -> look            wear one (who you are stays)
]]

local Looks = require(script.Parent:WaitForChild("Looks"))

local Wardrobe = {}

local RANK_OF = { E = 1, D = 2, C = 3, B = 4, A = 5, S = 6 }
local function bandOf(rank: number): number
	return if rank <= 0 then 0 elseif rank <= 2 then 1 elseif rank <= 4 then 2 else 3
end
Wardrobe.bandOf = bandOf

-- the slots a look is cut into (each a set of fields that go together)
Wardrobe.SLOTS = {
	{ id = "top", fields = { "top", "topColor", "trim" } },
	{ id = "bottom", fields = { "bottom", "bottomColor" } },
	{ id = "shoes", fields = { "shoes" } },
	{ id = "gloves", fields = { "gloves" } },
	{ id = "armor", fields = { "armor", "armorColor" }, hunter = true },
	{ id = "headwear", fields = { "headwear" } },
	{ id = "back", fields = { "back", "backColor" } },
	{ id = "extra", fields = { "extra" } },
	{ id = "weapon", fields = { "weapon" }, hunter = true },
}
-- every clothing field (a uniform is all of them, and its accessories)
Wardrobe.OUTFIT_FIELDS = { "top", "topColor", "trim", "bottom", "bottomColor", "shoes", "gloves", "armor", "armorColor", "headwear", "back", "backColor", "extra", "weapon" }
-- the school uniforms (a student in the crowd wears one whole)
local SCHOOL = { student = true, sailor_student = true }

local function valueKey(vals: any, fields: { string }): string
	local out = {}
	for i, f in fields do
		out[i] = tostring(vals[f])
	end
	return table.concat(out, "/")
end
local function outfitKey(look: any): string
	local acc = table.clone(look.accessories or {})
	table.sort(acc)
	return valueKey(look, Wardrobe.OUTFIT_FIELDS) .. "+" .. table.concat(acc, ",")
end
Wardrobe.outfitKey = outfitKey

-- a little stream of dice for one key (Park-Miller, as Looks.forPerson's)
local function diceOf(key: string): (number, number) -> number
	local s = Looks.hashOf(key) % 2147483646 + 1
	return function(a: number, b: number): number
		s = (s * 48271) % 2147483647
		return a + math.floor(s / 2147483647 * (b - a + 1))
	end
end

-- ── the named people ──
local namedCache: { any }? = nil
function Wardrobe.named(): { any }
	if namedCache then
		return namedCache
	end
	local out = {}
	local games = script.Parent.Parent:FindFirstChild("Games")
	local pack = games and games:FindFirstChild("BitLeveling")
	local function load(name: string): any
		local m = pack and pack:FindFirstChild(name)
		if not m then
			return nil
		end
		local ok, v = pcall(require, m :: any)
		return if ok then v else nil
	end
	local roster = load("Roster") or {}
	local inter = load("Interactions")
	local cast = (inter and inter.party and inter.party.cast) or {}
	for _, list in { roster, cast } do
		for _, d in list do
			if type(d) == "table" and type(d.id) == "string" and not d.canon then
				local rank = RANK_OF[d.rank or ""] or 0
				local civ = rank == 0
				table.insert(out, {
					id = d.id,
					from = if list == roster then "roster" else "cast",
					base = d.look and d.look.preset,
					opts = { rank = rank, class = if civ then nil else (d.class or "fighter"), civilian = civ, home = d.home, traits = d.personality, overrides = d.look and d.look.overrides },
				})
			end
		end
	end
	for _, g in load("GuildList") or {} do
		for _, who in { g.master, table.unpack(g.officers or {}) } do
			if type(who) == "table" and not who.roster and type(who.name) == "string" then
				table.insert(out, {
					id = "guild:" .. tostring(g.id) .. ":" .. who.name,
					from = "guild",
					opts = { rank = who.rank or 0, class = who.class or "fighter", civilian = (who.rank or 0) == 0 },
				})
			end
		end
	end
	namedCache = out
	return out
end

-- ── the pool ──
local poolCache: any = nil
function Wardrobe.pool(): any
	if poolCache then
		return poolCache
	end
	local pool = {
		slots = {}, -- slot id -> { { vals, key, civ, class, band, from } }
		keys = {}, -- slot id -> { [key] = true }
		accessories = {}, -- { { id, civ, class, band, from } }
		uniforms = {}, -- { { vals, accessories, preset, civ, class, band, from } }
		signatures = {}, -- the named people's signatures (with their piece, and without)
		outfits = {}, -- the named people's whole outfits (outfitKey)
		people = 0,
	}
	for _, s in Wardrobe.SLOTS do
		pool.slots[s.id] = {}
		pool.keys[s.id] = {}
	end
	pool.keys.accessory = {}
	pool.keys.uniform = {}
	for _, p in Wardrobe.named() do
		local ok, look, sig = pcall(Looks.forPerson, p.id, p.base, p.opts)
		if ok and type(look) == "table" then
			pool.people += 1
			pool.signatures[sig] = true
			pool.signatures[Looks.signature(look, "")] = true
			pool.outfits[outfitKey(look)] = true
			local civ = p.opts.civilian == true
			local tag = { civ = civ, class = if civ then nil else p.opts.class, band = bandOf(tonumber(p.opts.rank) or 0), from = p.id }
			if type(p.base) == "string" and Looks.isUniform(p.base) then
				-- (the uniform as its preset has it, once for each preset worn)
				local u = Looks.applyPreset(Looks.DEFAULT, p.base)
				local key = outfitKey(u)
				if not pool.keys.uniform[key] then
					local vals = {}
					for _, f in Wardrobe.OUTFIT_FIELDS do
						vals[f] = u[f]
					end
					table.insert(pool.uniforms, { vals = vals, accessories = table.clone(u.accessories or {}), preset = p.base, key = key, civ = tag.civ, class = tag.class, band = tag.band, from = tag.from })
					pool.keys.uniform[key] = true
				end
			else
				for _, s in Wardrobe.SLOTS do
					if not (s.hunter and civ) then
						local vals = {}
						for _, f in s.fields do
							vals[f] = look[f]
						end
						local key = valueKey(vals, s.fields)
						table.insert(pool.slots[s.id], { vals = vals, key = key, civ = tag.civ, class = tag.class, band = tag.band, from = tag.from })
						pool.keys[s.id][key] = true
					end
				end
				for _, a in look.accessories or {} do
					table.insert(pool.accessories, { id = a, civ = tag.civ, class = tag.class, band = tag.band, from = tag.from })
					pool.keys.accessory[a] = true
				end
			end
		end
	end
	poolCache = pool
	return pool
end

-- what a side character may draw from a list: a civilian what civilians wore; a Hunter what
-- Hunters of their class wore at their band or below (or, when that's empty, any Hunter's at
-- their band or below, then any Hunter's)
local function fitting(list: { any }, civilian: boolean, class: string?, band: number): { any }
	local out = {}
	if civilian then
		for _, e in list do
			if e.civ then
				table.insert(out, e)
			end
		end
		return out
	end
	for pass = 1, 3 do
		for _, e in list do
			if not e.civ and (pass == 3 or e.band <= band) and (pass >= 2 or e.class == class) then
				table.insert(out, e)
			end
		end
		if #out > 0 then
			return out
		end
	end
	return out
end

-- a crowd Hunter with no rank given: E most often, S rarely (as Looks.random's)
local function rankFor(key: string): number
	local roll = Looks.hashOf(key .. "|rank") % 100 + 1
	return if roll <= 30 then 1 elseif roll <= 55 then 2 elseif roll <= 75 then 3 elseif roll <= 88 then 4 elseif roll <= 96 then 5 else 6
end

local function dressOnce(key: string, opts: any, pool: any, simple: boolean?, base: any?): (any, string)
	local rank = math.clamp(math.floor(tonumber(opts.rank) or 0), 0, 6)
	local class = if type(opts.class) == "string" and Looks.find("CLASSES", opts.class) then opts.class else nil
	local civilian = opts.civilian == true or (class == nil and rank == 0)
	if civilian then
		class = nil
		rank = 0
	elseif rank == 0 then
		rank = rankFor(key)
	end
	local band = if simple then math.min(bandOf(rank), 1) else bandOf(rank)
	-- who they are: their own face, hair, skin and build (Looks.forPerson, as a crowd person)
	local own = { civilian = civilian, class = class, rank = rank, crowd = true, home = opts.home, traits = opts.traits }
	local who = Looks.forPerson(key, nil, own)
	local look = table.clone(who)
	local roll = diceOf(key .. "|wardrobe")
	local piece = ""
	-- a uniform, whole: a student's or the Association's
	local uniform = nil
	if opts.student or opts.staff then
		local list = {}
		for _, u in pool.uniforms do
			local p = Looks.find("PRESETS", u.preset)
			-- (a civilian's uniform carries no armour and no weapon)
			local fits = not civilian or (u.vals.armor == "none" and u.vals.weapon == "none")
			if fits and ((opts.student and SCHOOL[u.preset]) or (opts.staff and p and p.cat == "association")) then
				table.insert(list, u)
			end
		end
		if #list > 0 then
			uniform = list[roll(1, #list)]
		end
	end
	if uniform then
		for f, v in uniform.vals do
			look[f] = v
		end
		look.accessories = table.clone(uniform.accessories)
		piece = "uniform:" .. tostring(uniform.preset)
	elseif (opts.student or opts.staff) and type(base) == "table" then
		-- (none of that uniform among the named: the one given, whole)
		for _, f in Wardrobe.OUTFIT_FIELDS do
			if base[f] ~= nil then
				look[f] = base[f]
			end
		end
		look.accessories = table.clone(base.accessories or {})
		piece = "uniform"
	else
		for _, s in Wardrobe.SLOTS do
			if s.hunter and civilian then
				for _, f in s.fields do
					look[f] = if f == "armorColor" then look[f] else "none"
				end
			else
				local list = fitting(pool.slots[s.id], civilian, class, band)
				if #list > 0 then
					local e = list[roll(1, #list)]
					for f, v in e.vals do
						look[f] = v
					end
				end
			end
		end
		-- one accessory now and then (a ring, a chain, a badge: someone's)
		look.accessories = {}
		local accs = fitting(pool.accessories, civilian, class, band)
		if #accs > 0 and roll(1, 100) <= (if simple then 30 else 45) then
			local a = accs[roll(1, #accs)]
			look.accessories = { a.id }
			piece = a.id
		end
	end
	if civilian then
		look.armor = "none"
		look.weapon = "none"
		look.aura = "none"
		look.eyeGlow = "none"
	end
	-- (what was chosen for them by hand is laid over it last, as in Looks.forPerson: it was lost here. A
	-- haircut says whose figure it is, unless that was chosen too)
	local chosen = if type(opts.overrides) == "table" then opts.overrides else {}
	if chosen.hair ~= nil and chosen.figure == nil then
		look.figure, look.beard = Looks.figureOf(key, chosen.hair)
	end
	for f, v in chosen do
		look[f] = v
	end
	look.gear = "none"
	if not uniform and not (opts.student or opts.staff) then
		look = Looks.harmony(look, key)
	end
	look = Looks.clean(look)
	return look, Looks.signature(look, piece)
end

-- a side character: who they are from their id, their clothes from the pool
function Wardrobe.dress(id: any, opts: any?, base: any?): (any, string)
	opts = opts or {}
	local pool = Wardrobe.pool()
	local key = tostring(id)
	local taken = type(opts.taken) == "table" and opts.taken or nil
	local look, sig
	for attempt = 0, 23 do
		look, sig = dressOnce(if attempt > 0 then key .. "#" .. attempt else key, opts, pool, false, base)
		-- (a uniform is everyone's who wears it: only a mix can't be a named person's whole outfit)
		local uniformed = string.sub(sig, -8) == "|uniform" or string.find(sig, "|uniform:", 1, true) ~= nil
		local named = pool.signatures[sig] or pool.signatures[Looks.signature(look, "")] or (not uniformed and pool.outfits[outfitKey(look)])
		if not named and not (taken and taken[sig]) then
			break
		end
	end
	if taken then
		taken[sig] = true
	end
	-- (laid over the rest, as in Looks.forPerson: the grey hair of somebody at home who is old)
	for k, v in (type(opts.overrides) == "table" and opts.overrides) or {} do
		look[k] = v
	end
	return look, sig
end

-- ── basic looks ──
-- simple mixes of what the game's people wear (their E- and D-rank pieces, or a civilian's): a
-- new character starts in one (server/HunterLive), and the creator's RANDOM deals one with a new
-- face. Wardrobe.basics(seed) is a whole set of them: three for each class and four civilians;
-- `seed` deals new ones.
Wardrobe.BASIC_PER_CLASS = 3
Wardrobe.BASIC_CIVILIANS = 4
local function optionName(list: string, id: any): string?
	local o = Looks.find(list, id)
	return if o and id ~= "none" then o.name else nil
end
-- one basic look: `cat` a class id or "civilian", `i` which of the set (a class's first is
-- E-rank pieces, the rest D-rank); `topsOn` (a set's tops so far) keeps a set's tops apart
local function makeBasic(pool: any, s: number, cat: string, i: number, topsOn: { [string]: boolean }?): any
	local civilian = cat == "civilian" or not Looks.find("CLASSES", cat)
	local opts = if civilian then { civilian = true } else { class = cat, rank = if i == 1 then 1 else 2 }
	local key = string.format("basic:%d:%s:%d", s, if civilian then "civilian" else cat, i)
	local look
	for attempt = 0, 15 do
		look = (dressOnce(if attempt > 0 then key .. "#" .. attempt else key, opts, pool, true))
		if not pool.outfits[outfitKey(look)] and (not (topsOn and topsOn[tostring(look.top)]) or attempt >= 12) then
			break
		end
	end
	if topsOn then
		topsOn[tostring(look.top)] = true
	end
	local outfit = { accessories = table.clone(look.accessories or {}) }
	for _, f in Wardrobe.OUTFIT_FIELDS do
		outfit[f] = look[f]
	end
	-- (what it is, in a few words)
	local words = {}
	for _, w in { optionName("TOPS", look.top), optionName("BOTTOMS", look.bottom), optionName("SHOES", look.shoes), optionName("ARMOR", look.armor), optionName("BACK", look.back) } do
		if w and #words < 3 then
			table.insert(words, w)
		end
	end
	local id = if civilian then "civilian" else cat
	local catDef = Looks.find("CATEGORIES", id)
	return {
		id = key,
		cat = id,
		name = string.format("%s Basic %d", if catDef then catDef.name else id, i),
		desc = table.concat(words, ", ") .. ".",
		look = outfit,
	}
end
function Wardrobe.basics(seed: number?): { any }
	local pool = Wardrobe.pool()
	local s = math.floor(tonumber(seed) or 1)
	local out = {}
	-- (a set's looks each in a top of their own, where the pool has enough)
	for _, cls in Looks.CLASSES do
		local topsOn = {}
		for i = 1, Wardrobe.BASIC_PER_CLASS do
			table.insert(out, makeBasic(pool, s, cls.id, i, topsOn))
		end
	end
	local civTops = {}
	for i = 1, Wardrobe.BASIC_CIVILIANS do
		table.insert(out, makeBasic(pool, s, "civilian", i, civTops))
	end
	return out
end
-- one basic look for a class (or "civilian", or nil: a civilian), dealt by `seed`: the same seed
-- deals the same look
function Wardrobe.basicFor(cat: string?, seed: number?): any
	local pool = Wardrobe.pool()
	local s = math.floor(tonumber(seed) or 1)
	local civilian = cat == nil or cat == "civilian" or not Looks.find("CLASSES", cat)
	local n = if civilian then Wardrobe.BASIC_CIVILIANS else Wardrobe.BASIC_PER_CLASS
	return makeBasic(pool, s, if civilian then "civilian" else cat :: string, s % n + 1)
end

-- wear a basic look: its whole outfit (anything it doesn't name comes off), who you are stays
function Wardrobe.applyBasic(look: any, basic: any): any
	local out = table.clone(look)
	for k, v in Looks.OUTFIT_BLANK do
		out[k] = v
	end
	for k, v in basic.look do
		out[k] = v
	end
	out.accessories = table.clone(basic.look.accessories or {})
	out.gear = "none"
	return Looks.clean(out)
end

return Wardrobe
