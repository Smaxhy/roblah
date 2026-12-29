--[[
	A GUILD'S PEOPLE: who they are, what they wear, and which of them walk into a Gate with you
	(BitLeveling; shared, no Instances).

	The owner: "make them better made and more proper ... when u go into gates that not a random
	npc comes with u unless its ur guild".

	Every guild has six to twelve named Hunters (GuildList: its master, its officers, its people),
	the same ones in every life and on every screen: a person's look comes from one id,
	"guild:<guild>:<name>" (Hunter/Looks.forPerson), the id Engine/Party gives a guild's person you
	have met. They wear their own hair, face and small things, and their guild's uniform: its class
	cut, in the guild's two colours. A master wears a long cape in them.

		P.members(def)            -> { { key, name, rank, class, role, part, person, line } }
		P.look(def, m)            -> { person, rank, class, overrides } for Looks.forPerson(look.person, nil, look)
		P.uniform(def, class, part) -> the uniform's fields alone (a look's overrides)
		P.hired(o)                -> the same, for a Hunter of a player's guild { name, class, rank, logo? }
		P.logo(def)               -> its crest (Hunter/GuildLogo): the same kit player guilds use
		P.turf(def)               -> the district of the walked city it looks after, or nil
		P.team(def, rank, n)      -> the n Hunters it sends to a Gate of that rank

	WHO COMES IN WITH YOU. Nobody, until you say so. If you are in a guild you can ask one or two
	of its people along on the Gate's card, and the game remembers (life.gd.bring). Your place in
	the guild says who will come: a Recruit one fellow member; a Member two; the Strike Team its
	strikers too; an Officer the officers; a Vice Master the master. The Hunters a guild of yours
	won in its wars (life.gw.roster) can always be asked.
	People you are close to can be asked too: the bonds' part sets P.bonded(life, prank) -> { { key =
	"bond:<relation>", name, rank, class, role, rel, look } }, and they come first on the list.
		P.bringable(life, prank)  -> { list = { { key, name, rank, class, role } }, max }
		P.setBring(life, prank, keys) -> the keys kept
		P.brought(life, prank)    -> the keys chosen that can come today
		P.allies(life, prank, hpByRank, room) -> them, as a raid's allies (Engine/Party.allies' shape)
]]

local P = {}

local LIST = require(script.Parent:WaitForChild("GuildList"))
P.byId = {}
for _, g in LIST do
	P.byId[g.id] = g
end

local function hashOf(text: string): number
	local h = 5381
	for i = 1, #text do
		h = (h * 33 + string.byte(text, i)) % 2147483647
	end
	return h
end

-- one small true thing about each of them, for the guild's page
local LINES = {
	"Never late. Never early either.",
	"Keeps the first crystal they ever cut in a jacket pocket.",
	"Knows every exit of every hall before anyone else sits down.",
	"Sings under their breath when it gets quiet in there.",
	"Has a scar from every rank, and a story for half of them.",
	"Writes letters home before each raid and tears them up after.",
	"The one who counts heads on the way out.",
	"Feeds the cat that lives behind the hall.",
	"Hates stairs. Goes first anyway.",
	"Sleeps in the van. Always wakes on time.",
	"Was turned down twice before the guild said yes.",
	"Sharpens their own weapon and everybody else's.",
	"Laughs at the wrong moment, and it helps.",
	"Carries two torches, in case somebody forgot theirs.",
	"Used to be afraid of the dark. Says so.",
	"Cooks for the whole team after a clear.",
	"Remembers the name of everyone they ever carried out.",
	"Races everyone to the door, always comes second, never complains.",
	"Reads the Gate reports nobody else reads.",
	"Won't take the last seat, the last bite or the last word.",
	"Trains at dawn, when the hall is empty.",
	"Learned to fight from an older sister. Still loses to her.",
	"Draws the monsters they meet. The drawings are good.",
	"Says little. Is usually right.",
}

-- ── who they are ─────────────────────────────────────────────────────────────
local cache: { [string]: { any } } = {}
function P.members(def: any): { any }
	if not def then
		return {}
	end
	local had = cache[def.id]
	if had then
		return had
	end
	local out = {}
	local function add(who: any, part: string)
		local base = hashOf(def.id .. ":line")
		table.insert(out, {
			key = def.id .. ":" .. (#out + 1),
			guild = def.id,
			name = who.name,
			born = who.born,
			rank = who.rank or 1,
			class = who.class or "fighter",
			role = who.role,
			part = part,
			roster = who.roster,
			person = who.roster or ("guild:" .. def.id .. ":" .. who.name),
			line = LINES[(base + #out * 7) % #LINES + 1],
		})
	end
	add(def.master, "master")
	for _, o in def.officers or {} do
		add(o, "officer")
	end
	for _, m in def.people or {} do
		add(m, m.part or "member")
	end
	cache[def.id] = out
	return out
end

function P.byKey(key: any): any
	if type(key) ~= "string" then
		return nil
	end
	local id, i = string.match(key, "^(.-):(%d+)$")
	local def = id and P.byId[id]
	return if def then P.members(def)[tonumber(i) or 0] else nil
end

-- ── what they wear ───────────────────────────────────────────────────────────
local CUT = { fighter = "guild_fighter", mage = "guild_mage", assassin = "guild_assassin", tanker = "guild_tank", ranger = "guild_ranger", healer = "guild_healer" }

-- the nearest cloth colour to a guild's own (Hunter/Looks.PALETTE)
local palette: { any }? = nil
local function cloth(c: { number }?, dark: boolean?): string?
	if palette == nil then
		local ok, Looks = pcall(function()
			return require(script.Parent.Parent.Parent:WaitForChild("Hunter"):WaitForChild("Looks")) :: any
		end)
		palette = if ok and type(Looks) == "table" and Looks.PALETTE then Looks.PALETTE else {}
	end
	if not c then
		return nil
	end
	local best, bestD = nil, math.huge
	for _, p in palette :: { any } do
		local lum = p.color[1] * 0.3 + p.color[2] * 0.59 + p.color[3] * 0.11
		if not dark or lum < 110 then
			local dr, dg, db = p.color[1] - c[1], p.color[2] - c[2], p.color[3] - c[3]
			local d = dr * dr * 0.3 + dg * dg * 0.5 + db * db * 0.2
			if d < bestD then
				best, bestD = p.id, d
			end
		end
	end
	return best
end

-- (the coat in the guild's field colour, everything on it in its own: read at a glance on the
-- street; the master and the officers carry it on a cape too)
local uniforms: { [string]: any } = {}
function P.uniform(def: any, class: string?, part: string?): { [string]: any }
	local top = CUT[class or "fighter"] or CUT.fighter
	local cape = if part == "master" then "long_cape" elseif part == "officer" then "half_cape" else nil
	-- (light plate at most: a full suit would cover the coat)
	local plate = if part == "member" or part == "recruit" then "none" else "single_pauldron"
	local k = def.id .. "|" .. top .. "|" .. tostring(cape) .. "|" .. plate
	local had = uniforms[k]
	if not had then
		local field, mark = cloth(def.color2, true) or "charcoal", cloth(def.color) or "silver"
		had = { top = top, topColor = field, trim = mark, bottomColor = field, armor = plate, armorColor = "gunmetal", back = cape, backColor = if cape then mark else nil }
		uniforms[k] = had
	end
	return table.clone(had)
end

-- (what they fight with: their own look's weapon if it is one of their class's, else one of the
-- workshop's for it, the better ones from C-rank up; by who they are, so the same one everywhere)
local arms: { [string]: string } = {}
local function weaponOf(person: string, rank: number?, class: string?): string?
	local key = person .. "|" .. tostring(class)
	if arms[key] == nil then
		local ok, got = pcall(function(): string?
			local kit = script.Parent.Parent.Parent:WaitForChild("Hunter")
			local Looks = require(kit:WaitForChild("Looks")) :: any
			local Weapons = require(kit:WaitForChild("Weapons")) :: any
			local own = Looks.forPerson(person, nil, { rank = rank, class = class }).weapon
			if own and Weapons.classOf(own) == class then
				return own
			end
			local good, any = {}, {}
			for _, w in Weapons.list do
				if w.price and w.class == class then
					table.insert(any, w.id)
					if (w.grade >= 2) == ((rank or 1) >= 3) then
						table.insert(good, w.id)
					end
				end
			end
			local list = if #good > 0 then good else any
			return list[hashOf(person .. ":arm") % math.max(1, #list) + 1]
		end)
		arms[key] = if ok and got then got else ""
	end
	return if arms[key] ~= "" then arms[key] else nil
end

function P.look(def: any, m: any): any
	-- (someone on the city's own roster keeps the clothes they are known in: the colours only)
	local wear = if m.roster then { trim = P.uniform(def, m.class, m.part).trim } else P.uniform(def, m.class, m.part)
	wear.weapon = weaponOf(m.person, m.rank, m.class)
	return { person = m.person, rank = m.rank, class = m.class, overrides = wear }
end

-- a Hunter of a PLAYER's guild (won in a war, or one of its guards): a face of their own from their id;
-- with the guild's logo, its colours too. o = { id | seed | name, class, rank, logo? }
function P.hired(o: any): any
	local wear: any = nil
	local ok, Logo = pcall(function()
		return require(script.Parent.Parent.Parent:WaitForChild("Hunter"):WaitForChild("GuildLogo")) :: any
	end)
	local logo = ok and type(Logo) == "table" and o.logo and Logo.read(o.logo)
	if logo then
		local c: { [string]: any } = {}
		for _, x in Logo.COLORS do
			c[x.id] = { x.c.R * 255, x.c.G * 255, x.c.B * 255 }
		end
		wear = P.uniform({ id = "logo:" .. logo.c1 .. ":" .. logo.c2, color = c[logo.c2], color2 = c[logo.c1] }, o.class, "member")
	end
	local person = "hired:" .. tostring(o.id or o.seed or o.name)
	wear = wear or {}
	wear.weapon = weaponOf(person, o.rank, o.class)
	return { person = person, rank = o.rank, class = o.class, overrides = wear }
end

-- ── its crest, from the players' own logo kit (Hunter/GuildLogo): what it is good at in the
-- middle, its two colours, a shape and a pattern of its own; six with towers are set by hand
local EMBLEMS = {
	strange = { "eye", "gate" }, demons = { "moon", "trident" }, undead = { "skull", "sun" }, frost = { "frost", "crystal" }, fire = { "flame", "bolt" },
	fliers = { "wings", "feather" }, water = { "drop", "trident" }, insects = { "bow", "blades" }, mines = { "axe", "crystal" }, vermin = { "sword", "paw" },
	orcs = { "blades", "axe" }, beasts = { "wolf", "paw" }, elves = { "flower", "bow" },
}
local HAND = { skyforge = "flame", azure_tide = "trident", ironvale = "keep", silver_lynx = "paw", morning_star = "star", crimson_kite = "wings" }
local SHAPE_OF = { shield = "shield", round = "round", diamond = "diamond", hex = "hex", banner = "banner", tower = "tower", star = "diamond", ring = "round", leaf = "shield", cross = "hex" }
local logos: { [string]: any } = {}
function P.logo(def: any): any
	local had = logos[def.id]
	if had then
		return had
	end
	local ok, Logo = pcall(function()
		return require(script.Parent.Parent.Parent:WaitForChild("Hunter"):WaitForChild("GuildLogo")) :: any
	end)
	if not ok or type(Logo) ~= "table" then
		return nil
	end
	local h = hashOf(def.id .. ":logo")
	local function near(c: { number }, but: string?): string
		local best, bestD = "silver", math.huge
		for _, x in Logo.COLORS do
			local r, g, b = x.c.R * 255 - c[1], x.c.G * 255 - c[2], x.c.B * 255 - c[3]
			local d = r * r * 0.3 + g * g * 0.5 + b * b * 0.2
			if x.id ~= but and d < bestD then
				best, bestD = x.id, d
			end
		end
		return best
	end
	local pool = EMBLEMS[def.specialty and def.specialty[1] or ""] or EMBLEMS.vermin
	-- (the field first: the emblem and the pattern are drawn in the guild's own colour on it)
	local field = near(def.color2)
	local logo = {
		shape = SHAPE_OF[def.crest and def.crest.shape or ""] or "shield",
		pattern = Logo.PATTERNS[h % #Logo.PATTERNS + 1].id,
		emblem = HAND[def.id] or pool[h // 7 % #pool + 1],
		c1 = field,
		c2 = near(def.color, field),
	}
	logos[def.id] = Logo.read(logo) or Logo.default(h)
	return logos[def.id]
end

-- ── the streets it holds ─────────────────────────────────────────────────────
-- the district of the walked city each Seoul guild looks after (server/HunterLive/Map.DISTRICTS):
-- the six with towers have the Guild Quarter; the rest are spread by where they live. nil: a
-- guild of another city.
local TOWERS = { skyforge = true, azure_tide = true, ironvale = true, silver_lynx = true, morning_star = true, crimson_kite = true }
local STREETS = { seoul_gangnam = { "downtown", "hillside", "park" }, seoul_mapo = { "market", "river", "southbank" }, seoul_guro = { "harbor", "newtown", "river" } }
function P.turf(def: any): string?
	if TOWERS[def.id] then
		return "guild"
	end
	local list = STREETS[def.home]
	return if list then list[hashOf(def.id .. ":turf") % #list + 1] else nil
end

-- (the names on the city's own signs: server/HunterLive/Map.DISTRICTS)
P.STREET_NAMES = {
	guild = "the Guild Quarter", downtown = "Downtown", hillside = "Hillside", market = "Market Street", harbor = "Harbor Yards",
	river = "Riverside", southbank = "South Bank", park = "Grand Park", newtown = "New Town",
}

-- ── friends and rivals ───────────────────────────────────────────────────────
-- rivals are written down (GuildList); friends are guilds of the same country that are nobody's
-- rival there, near it in size, two or three each, and it goes both ways. In a guild, its friends
-- take a smaller fee for a Gate they hold, and its rivals a bigger one (Guilds.gateFee).
local friends: { [string]: { string } }? = nil
local STEP = { small = 1, mid = 2, major = 3, top = 4 }
local function rivalsOf(a: any, b: any): boolean
	return table.find(a.rivals or {}, b.id) ~= nil or table.find(b.rivals or {}, a.id) ~= nil
end
local function friendsMade(): { [string]: { string } }
	local out: { [string]: { string } } = {}
	local pairs_, far = {}, {}
	for i, a in LIST do
		out[a.id] = {}
		for j = i + 1, #LIST do
			local b = LIST[j]
			if not rivalsOf(a, b) and math.abs(STEP[a.tier] - STEP[b.tier]) <= 1 then
				table.insert(if a.country == b.country then pairs_ else far, { a = a.id, b = b.id, n = hashOf(a.id .. "&" .. b.id) - (if a.home == b.home then 4e8 else 0) })
			end
		end
	end
	local function order(x: any, y: any): boolean
		if x.n ~= y.n then
			return x.n < y.n
		end
		return x.a .. x.b < y.a .. y.b
	end
	table.sort(pairs_, order)
	table.sort(far, order)
	for most = 1, 2 do
		for _, p in pairs_ do
			if #out[p.a] < most and #out[p.b] < most then
				table.insert(out[p.a], p.b)
				table.insert(out[p.b], p.a)
			end
		end
	end
	-- (the only one of its size at home: a friend from abroad)
	for _, p in far do
		if (#out[p.a] == 0 and #out[p.b] < 3) or (#out[p.b] == 0 and #out[p.a] < 3) then
			table.insert(out[p.a], p.b)
			table.insert(out[p.b], p.a)
		end
	end
	return out
end
function P.friends(def: any): { string }
	friends = friends or friendsMade()
	return (friends :: any)[def.id] or {}
end
-- "friend" | "rival" | nil: how two guilds stand to each other
function P.tie(a: any, b: any): string?
	if not a or not b or a.id == b.id then
		return nil
	elseif rivalsOf(a, b) then
		return "rival"
	end
	return if table.find(P.friends(a), b.id) then "friend" else nil
end

-- ── the team it sends to a Gate ──────────────────────────────────────────────
-- the ones whose rank fits it best: never the newest recruit into a high one, the master only
-- into the highest the guild takes
function P.team(def: any, rank: number, n: number): { any }
	local list = table.clone(P.members(def))
	local top = 0
	for _, m in list do
		top = math.max(top, m.rank)
	end
	local function off(m: any): number
		local gap = m.rank - rank
		local d = if gap >= 0 then gap else -gap * 1.5
		if m.part == "master" and rank < top then
			d += 3
		elseif m.part == "recruit" then
			d += 0.5
		end
		return d
	end
	table.sort(list, function(a, b)
		local x, y = off(a), off(b)
		if x ~= y then
			return x < y
		end
		return a.key < b.key
	end)
	local out = {}
	for i = 1, math.min(n, #list) do
		out[i] = list[i]
	end
	return out
end

-- ── who comes in with you ────────────────────────────────────────────────────
-- (your place in the guild: Guilds.rankOf, set by Guilds when it loads)
P.rankOf = function(_life: any): number
	return 1
end
local PARTS = {
	{ recruit = true, member = true },
	{ recruit = true, member = true },
	{ recruit = true, member = true, strike = true },
	{ recruit = true, member = true, strike = true, officer = true },
	{ recruit = true, member = true, strike = true, officer = true, master = true },
}
P.MAX = 2

P.bonded = nil :: any -- ((life, prank) -> { ... }: set by whoever keeps the bonds)

local function recruitsOf(life: any): { any }
	local gw = life and life.gw
	return if type(gw) == "table" and type(gw.roster) == "table" then gw.roster else {}
end

function P.bringable(life: any, prank: number?): any
	local out = {}
	if type(life) ~= "table" then
		return { list = out, max = 0 }
	end
	local mine = math.clamp(math.floor(tonumber(prank) or 1), 1, 6)
	local def = life.gd and life.gd.guild and P.byId[life.gd.guild]
	local place = if def then math.clamp(P.rankOf(life), 1, 5) else 0
	-- (nobody is more than a rank over you in there: a Gate is yours to clear)
	local function put(m: any)
		table.insert(out, { key = m.key, name = m.name, rank = math.clamp(math.min(tonumber(m.rank) or 1, mine + 1), 1, 6), class = m.class or "fighter", role = m.role, part = m.part, src = m.src, at = #out })
	end
	if P.bonded then
		local ok, close = pcall(P.bonded, life, mine)
		for _, m in (ok and type(close) == "table" and close) or {} do
			if type(m) == "table" and type(m.key) == "string" and type(m.name) == "string" then
				put({ key = m.key, name = m.name, rank = m.rank, class = m.class, role = m.role, part = "bond", src = m })
			end
		end
	end
	local bonds = #out > 0
	for _, r in recruitsOf(life) do
		put({ key = "won:" .. tostring(r.id), name = r.name, rank = r.rank, class = r.class, role = "won in a guild war", part = "won", src = r })
	end
	if def then
		for _, m in P.members(def) do
			if PARTS[place][m.part] then
				put(m)
			end
		end
	end
	-- the ones close to you, then the strongest, the highest in the guild before the rest
	local order = { master = 1, officer = 2, won = 3, strike = 4, member = 5, recruit = 6 }
	table.sort(out, function(a, b)
		if (a.part == "bond") ~= (b.part == "bond") then
			return a.part == "bond"
		elseif a.part == "bond" then
			return a.at < b.at -- (the closest first, as they came)
		end
		if a.rank ~= b.rank then
			return a.rank > b.rank
		end
		local x, y = order[a.part] or 9, order[b.part] or 9
		if x ~= y then
			return x < y
		end
		return a.key < b.key
	end)
	local recruits = #recruitsOf(life) > 0
	return { list = out, max = if #out == 0 then 0 elseif place >= 2 or recruits or bonds then P.MAX else 1, guild = def and def.short or nil }
end

-- the ones chosen who can come today, in the order they were chosen
function P.brought(life: any, prank: number?): { any }
	local gd = type(life) == "table" and life.gd
	local want = gd and gd.bring
	if type(want) ~= "table" or #want == 0 then
		return {}
	end
	local b = P.bringable(life, prank)
	local out = {}
	for _, key in want do
		for _, m in b.list do
			if m.key == key and #out < b.max then
				table.insert(out, m)
				break
			end
		end
	end
	return out
end

-- (keys come from a client: only names on the list are kept, each once, no more than may come)
function P.setBring(life: any, prank: number?, keys: any): { string }
	local gd = type(life) == "table" and life.gd
	if type(gd) ~= "table" then
		return {}
	end
	local b = P.bringable(life, prank)
	local out, seen = {}, {}
	if type(keys) == "table" then
		for i = 1, math.min(#keys, 8) do
			local key = keys[i]
			if type(key) == "string" and not seen[key] and #out < b.max then
				for _, m in b.list do
					if m.key == key then
						seen[key] = true
						table.insert(out, key)
						break
					end
				end
			end
		end
	end
	gd.bring = if #out > 0 then out else nil
	return out
end

function P.allies(life: any, prank: number?, hpByRank: { number }?, room: number?): { any }
	local out = {}
	for _, m in P.brought(life, prank) do
		if #out >= (room or P.MAX) then
			break
		end
		local hp = (hpByRank and hpByRank[m.rank]) or 100 * m.rank
		local who = if m.part == "won" or m.part == "bond" then nil else P.byKey(m.key)
		local look = if m.part == "bond" then m.src.look elseif m.part == "won" then P.hired({ id = m.src.id, class = m.class, rank = m.rank }) else nil
		if who then
			look = P.look(P.byId[who.guild], who)
		end
		table.insert(out, {
			key = "ally:" .. (if m.part == "won" then tostring(m.src.id) else m.key), rel = if m.part == "bond" then m.src.rel else nil, name = m.name, class = m.class, rank = m.rank, power = 0,
			hp = hp, maxHp = hp, down = false, dealt = 0, healed = 0, blocked = 0, guildmate = who ~= nil or m.part == "won",
			recruit = if m.part == "won" then true else nil, from = m.src and m.src.from or nil, look = look,
		})
	end
	return out
end

return P
