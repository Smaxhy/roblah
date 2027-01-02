--[[
	A GUILD'S PERSON, STANDING IN THE WORLD (BitLeveling, server). The one way they are made.

	Who they are is Games/BitLeveling/GuildPeople's: six to twelve named Hunters a guild, the same
	ones on its page, in its hall, at its Gates, in its wars and in the city's big fights. Here each
	of them gets their own face, their guild's uniform, their own weapon, and their guild's crest over
	their head (client/GuildTags draws it, from the attributes set here).

		Folk.of(ref) -> def?                "skyforge", "SKYFORGE", "the Skyforge Guild",
		                                    "SKYFORGE strike team" (a squad's name on a board)
		Folk.who(def, m) -> who             { def, m, name, rank, class, look, logo, short }
		Folk.team(def, rank, n) -> { who }  its people for a job of that rank; those who are already
		                                    out somewhere in the city come last
		Folk.hired(o) -> who                a Hunter of a PLAYER's guild: { name, class, rank, seed,
		                                    logo, short }; the guild's colours, their own face
		Folk.sign(r, who, o?)               the body `r` is this person: its name, its crest, that
		                                    they are out. o.rank = false: no rank on the tag
		Folk.wake(r, rank, L)               somebody who stood guard fights
		Folk.wave(book, def, n, now) -> { who }    who comes out next in a war (never the master)
		Folk.down(book, who, now)           carried off: back after Folk.REST seconds
		Folk.master(def) -> who
		Folk.byKey(key) -> who?             "skyforge:4"
		Folk.helpers(war guild's name, rival, own, rank, n) -> { who }   a guild that comes to help
]]

local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local LifeSim = (_G.LifeSimTree or RS:WaitForChild("LifeSim"))
local Hunter = LifeSim:WaitForChild("Hunter")
local GuildLogo = require(Hunter:WaitForChild("GuildLogo")) :: any
local People = require(LifeSim:WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("GuildPeople")) :: any

local Folk = {}
Folk.TAG = "GuildFolk"
Folk.REST = 40 -- seconds before somebody carried off a war's field is back on it
Folk.AWAY = 90 -- seconds somebody who went into a Gate counts as out

-- ── which guild ──
local names: { [string]: any }? = nil
local function plain(text: any): string
	local s = string.lower(tostring(text))
	s = string.gsub(s, "%s+strike team$", "")
	s = string.gsub(s, "^the%s+", "")
	s = string.gsub(s, "%s+guild$", "")
	return s
end
function Folk.of(ref: any): any
	if type(ref) == "table" then
		return if ref.id then People.byId[ref.id] else nil
	elseif type(ref) ~= "string" then
		return nil
	end
	if People.byId[ref] then
		return People.byId[ref]
	end
	if names == nil then
		names = {}
		for _, def in People.byId do
			(names :: any)[plain(def.short)] = def;
			(names :: any)[plain(def.name)] = def
		end
	end
	return (names :: any)[plain(ref)]
end

-- ── one of them ──
local function dressed(o: any): any
	local ok, look = pcall(function()
		return (((require(Hunter:WaitForChild("Looks")) :: any).forPerson(o.person, nil, o)))
	end)
	return if ok then look else nil
end
local looks: { [string]: any } = {}
function Folk.who(def: any, m: any): any
	local look = looks[m.key]
	if look == nil then
		look = dressed(People.look(def, m))
		looks[m.key] = look
	end
	return { def = def, m = m, key = m.key, name = m.name, rank = m.rank, class = m.class, look = look and table.clone(look), logo = People.logo(def), short = def.short }
end

-- "skyforge:4": the fourth of Skyforge (GuildPeople.byKey), with their face and coat
function Folk.byKey(key: any): any
	local m = People.byKey(key)
	return m and Folk.who(People.byId[m.guild], m)
end

function Folk.master(def: any): any
	return Folk.who(def, People.members(def)[1])
end

function Folk.hired(o: any): any
	return {
		key = "hired:" .. tostring(o.seed or o.name), name = o.name, rank = o.rank, class = o.class, logo = o.logo, short = o.short,
		look = dressed(People.hired(o)),
	}
end

-- who is out in the city now: their body, or (inside a Gate) the clock until they are back; and who
-- only walks their own street (GuildStreet), and leaves it as soon as they are wanted somewhere
local out: { [string]: { model: any, till: number } } = {}
local street: { [string]: { model: any, called: () -> () } } = {}
local function busy(key: string): boolean
	local had = out[key]
	if had == nil then
		return false
	end
	if had.model.Parent ~= nil or os.clock() < had.till then
		return true
	end
	out[key] = nil
	return false
end
Folk.busy = busy
function Folk.strolls(key: string): boolean
	local had = street[key]
	return had ~= nil and had.model.Parent ~= nil
end

function Folk.team(def: any, rank: number, n: number): { any }
	local free, out_, taken = {}, {}, {}
	for _, m in People.team(def, rank, 99) do
		table.insert(if busy(m.key) then taken elseif Folk.strolls(m.key) then out_ else free, m)
	end
	table.move(out_, 1, #out_, #free + 1, free)
	table.move(taken, 1, #taken, #free + 1, free)
	local team = {}
	for i = 1, math.min(n, #free) do
		team[i] = Folk.who(def, free[i])
	end
	return team
end

local LETTERS = { "E", "D", "C", "B", "A", "S" }
function Folk.sign(r: any, who: any, o: any?)
	local model = r and r.model
	if not model or not who then
		return
	end
	r.folk = who.key
	if o and o.street then
		street[who.key] = { model = model, called = o.street }
	else
		local was = street[who.key]
		if was then
			-- (off their street: they are here now)
			street[who.key] = nil
			was.called()
		end
		out[who.key] = { model = model, till = os.clock() + Folk.AWAY }
	end
	model.Name = who.name
	if who.def then
		model:SetAttribute("Guild", who.def.id)
	end
	model:SetAttribute("Class", who.class)
	if not (o and o.rank == false) then
		model:SetAttribute("Rank", who.rank)
	end
	model:SetAttribute("GuildPerson", who.name)
	model:SetAttribute("GuildLine", if o and o.rank == false then who.short else string.format("%s · %s", tostring(who.short), LETTERS[math.clamp(who.rank or 1, 1, 6)]))
	model:SetAttribute("GuildLogo", GuildLogo.text(who.logo))
	pcall(function()
		CollectionService:AddTag(model, Folk.TAG)
	end)
end

-- somebody who stood still and guarded: on their feet, at the Gate's own rank, with their class's moves
function Folk.wake(r: any, rank: number, L: any)
	if not r or r.fighter or not r.model or not r.model.PrimaryPart then
		return
	end
	local root = r.model.PrimaryPart
	root.Anchored = false
	pcall(function()
		root:SetNetworkOwner(nil)
	end)
	r.planted, r.guard, r.fighter, r.rank = nil, nil, true, rank
	local cls = L.Npcs.dressAlly and L.Npcs.dressAlly(r, rank, r.model:GetAttribute("Class"))
	r.hum.MaxHealth = math.floor(((L.ALLY_HP or { 160, 260, 420, 700, 1100, 2000 })[math.clamp(rank, 1, 6)]) * ((cls and cls.hp) or 1))
	r.hum.Health = r.hum.MaxHealth
end

-- ── a war's field ──
-- (the newest first, its strike team and its officers as it goes on; nobody is made up: with everybody
-- on the field or carried off it, fewer come)
local ORDER = { recruit = 1, member = 2, strike = 3, officer = 4 }
function Folk.wave(book: any, def: any, n: number, now: number): { any }
	local free = {}
	for i, m in People.members(def) do
		local b = book[m.key]
		if m.part ~= "master" and (b == nil or (not b.on and now >= b.back)) then
			table.insert(free, { m = m, times = if b then b.times else 0, order = ORDER[m.part] or 2, i = i })
		end
	end
	table.sort(free, function(a, b)
		if a.times ~= b.times then
			return a.times < b.times
		elseif a.order ~= b.order then
			return a.order < b.order
		end
		return a.i > b.i
	end)
	local list = {}
	for i = 1, math.min(n, #free) do
		local m = free[i].m
		book[m.key] = { on = true, back = 0, times = free[i].times + 1 }
		list[i] = Folk.who(def, m)
	end
	return list
end
function Folk.down(book: any, who: any, now: number)
	local b = who and book[who.key]
	if b then
		b.on, b.back = false, now + Folk.REST
	end
end

-- a guild that sends people to your side of a war: the one you are in yourself, else one that can't
-- stand the guild you are fighting, else one from the same city; the same one every time
function Folk.helpers(seed: string, rival: any, own: any, rank: number, n: number): (any, { any })
	local def = Folk.of(own)
	if def and rival and def.id == rival.id then
		def = nil
	end
	if not def and rival then
		for _, id in rival.rivals or {} do
			local g = People.byId[id]
			if g and People.turf(g) then
				def = g
				break
			end
		end
	end
	if not def then
		local list = {}
		for _, g in People.byId do
			if People.turf(g) and not (rival and g.id == rival.id) and (g.tier == "small" or g.tier == "mid") then
				table.insert(list, g)
			end
		end
		table.sort(list, function(a, b)
			return a.id < b.id
		end)
		local h = 5381
		for i = 1, #seed do
			h = (h * 33 + string.byte(seed, i)) % 2147483647
		end
		def = list[h % math.max(1, #list) + 1]
	end
	return def, if def then Folk.team(def, rank, n) else {}
end

return Folk
