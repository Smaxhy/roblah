--[[
	THE GUILDS' BOOK (BitLeveling, server): what a player's own guild is called and looks like,
	who is in it, and which names are taken.

	A guild belongs to the player who founded it. It is kept in their save, one small table:

		profile.Data.guild = {
			v = 1,
			name = "Amber Falcons",       as Roblox's filter let it through
			logo = { shape, pattern, emblem, c1, c2 },   five preset ids (shared/Hunter/GuildLogo)
			made = os.time(),
			named = os.time(),            when the name last changed (0: a change is free)
			drawn = os.time(),            when the logo last changed
			members = { ["12345"] = "Mina" },   by user id (the leader isn't in it)
			given = true?,                name and logo were given, not picked
			deeds = 34,                   Gates cleared and wars won: its level (Hunter/GuildPlace)
		}

	Its id everywhere (wars, boards, other servers): "g" .. the leader's user id.
	The names taken: the DataStore BL_GuildNames, one entry a name ({ u = user id, at }), the same
	for every server. In Studio, where there is no DataStore, this server's memory.

		B = GuildBook.new({ filter, taken, studio?, store? })
			filter(player, text) -> what Roblox's filter makes of it | nil when it can't be reached
			taken(plain) -> whose | nil     the game's own guilds
			B.check(player, raw) -> name | nil, why          (waits on the filter and the names)
			B.keep(player, name, before?) -> ok, why         the name is this player's now
			B.free(player, name)                             and nobody's again
			B.read(data) -> guild | nil                      a sound record out of a save
			B.words(player, name) -> name | nil, down        a saved name, asked again
]]

local GuildLogo = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("GuildLogo")) :: any

local GuildBook = {}
GuildBook.MIN, GuildBook.MAX = 3, 20
GuildBook.NAME_WAIT = 24 * 3600 -- a new name once a day
GuildBook.LOGO_WAIT = 60 -- a new logo once a minute
GuildBook.PEOPLE = 40

-- "The Amber-Falcons Guild" and "amber falcons" are one name
function GuildBook.plain(name: string): string
	local s = string.lower(name)
	s = string.gsub(s, "&", " and ")
	s = string.gsub(s, "[^%w ]", "")
	s = " " .. s .. " "
	s = string.gsub(s, " the ", " ")
	s = string.gsub(s, " guild ", " ")
	return (string.gsub(s, "%s+", ""))
end

function GuildBook.read(data: any): any?
	local g = type(data) == "table" and data.guild
	if type(g) ~= "table" or type(g.name) ~= "string" or #g.name < 1 or #g.name > 40 then
		return nil
	end
	local out: any = { v = 1, name = g.name, made = tonumber(g.made) or 0, named = tonumber(g.named) or 0, drawn = tonumber(g.drawn) or 0, given = g.given == true or nil, members = {} }
	out.logo = GuildLogo.read(g.logo)
	local deeds = tonumber(g.deeds)
	out.deeds = if deeds and deeds == deeds then math.clamp(math.floor(deeds), 0, 99999) else nil
	local n = 0
	if type(g.members) == "table" then
		for uid, name in g.members do
			if tonumber(uid) and n < GuildBook.PEOPLE then
				n += 1
				out.members[tostring(uid)] = if type(name) == "string" then string.sub(name, 1, 40) else "Hunter"
			end
		end
	end
	return out
end

function GuildBook.new(o: any): any
	local B: any = {}
	local memory: { [string]: any } = {}
	local function store(): any
		if o.store then
			return o.store()
		end
		local ok, s = pcall(function()
			return game:GetService("DataStoreService"):GetDataStore("BL_GuildNames")
		end)
		return if ok then s else nil
	end

	-- the name as it would be kept, or why not. Nothing that didn't come back whole from Roblox's
	-- filter is ever returned.
	function B.check(player: any, raw: any): (string?, string?)
		if type(raw) ~= "string" then
			return nil, "Give your guild a name."
		end
		if #raw > 200 then
			return nil, string.format("Too long. Up to %d characters.", GuildBook.MAX)
		end
		local text = string.gsub(raw, "%s+", " ")
		text = string.gsub(text, "^ ", "")
		text = string.gsub(text, " $", "")
		if #text < GuildBook.MIN then
			return nil, string.format("Too short. At least %d characters.", GuildBook.MIN)
		end
		if string.find(text, "[^%w '&%-]") then
			return nil, "Only letters, numbers, spaces, and ' & - can be in it."
		end
		if #text > GuildBook.MAX then
			return nil, string.format("Too long. Up to %d characters.", GuildBook.MAX)
		end
		if not string.find(text, "%a") or not string.find(text, "^%w") or #GuildBook.plain(text) < 2 then
			return nil, "Start it with a letter or a number, and put a word in it."
		end
		local whose = o.taken and o.taken(GuildBook.plain(text))
		if whose then
			return nil, whose .. " already has that name. Try another."
		end
		local said, down = B.words(player, text)
		if down then
			return nil, "Roblox can't check names right now, so it can't be used yet. Try again in a minute."
		end
		if not said then
			return nil, "Roblox's chat filter doesn't allow that name. Try another."
		end
		return said, nil
	end
	-- a name through the filter: itself, or nil when any of it changed; down: it can't be reached
	function B.words(player: any, text: string): (string?, boolean?)
		local ok, said = pcall(o.filter, player, text)
		if not ok or type(said) ~= "string" then
			return nil, true
		end
		if said ~= text then
			return nil, false
		end
		return said, false
	end

	function B.keep(player: any, name: string, before: string?): (boolean, string?)
		local key, uid = GuildBook.plain(name), player.UserId
		if before and GuildBook.plain(before) == key then
			return true
		end
		local function claim(old: any): any
			if type(old) == "table" and old.u ~= nil and old.u ~= uid then
				return nil
			end
			return { u = uid, at = os.time() }
		end
		local mine = false
		if o.studio then
			local new = claim(memory[key])
			memory[key] = new or memory[key]
			mine = new ~= nil
		else
			local s = store()
			local ok, kept = pcall(function()
				return s:UpdateAsync(key, claim)
			end)
			if not ok then
				return false, "The list of guild names can't be reached right now. Try again in a minute."
			end
			mine = type(kept) == "table" and kept.u == uid
		end
		if not mine then
			return false, "Another guild already has that name. Try another."
		end
		if before then
			B.free(player, before)
		end
		return true
	end
	function B.free(player: any, name: string)
		local key, uid = GuildBook.plain(name), player.UserId
		if o.studio then
			if memory[key] and memory[key].u == uid then
				memory[key] = nil
			end
			return
		end
		task.spawn(function()
			pcall(function()
				local s = store()
				local old = s:GetAsync(key)
				if type(old) == "table" and old.u == uid then
					s:RemoveAsync(key)
				end
			end)
		end)
	end
	return B
end

return GuildBook
