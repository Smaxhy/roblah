--[[
	A PLAYER'S OWN GUILD (BitLeveling): its logo, its name, who may be called what.
		lune run tests/guild_logo_check

	  1. the logo (shared/Hunter/GuildLogo): five allowed preset ids and nothing else; every preset
	     draws; the emblem stays on its shield; one drawing at every size
	  2. the name (server/HunterLive/GuildBook): length, characters, the game's own guilds, taken
	     ones, Roblox's filter saying no, Roblox's filter not answering
	  3. live (server/HunterLive/Residences): founding, a forged logo, a new name and its wait,
	     leaving and coming back, a member who comes back, a saved name the filter refuses now, a
	     save from before any of this, closing a guild
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local LiveRig = require("./live_rig")
local env = LiveRig.boot({ players = 3 })
local check, Loader, S = env.check, env.Loader, env.S
local shared, server = env.shared, env.server
local Logo = Loader.require(shared.Hunter.GuildLogo)

local good = { shape = "shield", pattern = "bend", emblem = "crown", c1 = "gold", c2 = "wine" }
local function with(k: string, v: any): any
	local t = table.clone(good) :: any
	t[k] = v
	return t
end

print("1. the logo")
do
	check(Logo.ok(good) and #Logo.EMBLEMS >= 24 and #Logo.SHAPES >= 5 and #Logo.COLORS >= 12, "a logo of presets, from 24 emblems and more", #Logo.EMBLEMS)
	local wrong = { with("emblem", "rbxassetid://1"), with("emblem", 3), with("shape", nil), with("c2", "gold"), with("picture", "x"), with("c1", { "gold" }), with(1 :: any, "x"), "shield.bend.crown.gold.wine", 7, {} }
	local let = 0
	for _, x in wrong do
		if Logo.ok(x) then
			let += 1
		end
	end
	check(not Logo.ok(nil) and let == 0, "anything else isn't one: an asset, a number, a missing part, one colour twice, something extra", let)
	check(Logo.same(Logo.read(Logo.text(good)), good) and Logo.read("shield.bend.crown.gold") == nil and Logo.read("a.b.c.d.e") == nil, "written as text and read back it is the same")
	local n, bad = 0, {}
	for _, s in Logo.SHAPES do
		for _, e in Logo.EMBLEMS do
			local pattern = Logo.PATTERNS[n % #Logo.PATTERNS + 1].id
			n += 1
			local f = Logo.draw(nil, { shape = s.id, pattern = pattern, emblem = e.id, c1 = "bone", c2 = "night" }, { size = 100 })
			local x0, x1, y0, y1, parts = 1, 0, 1, 0, 0
			for _, p in f:GetChildren() do
				if p.Name == "Emblem" then
					parts += 1
					local a = math.rad(p.Rotation)
					local w, h = p.Size.X.Scale / 2, p.Size.Y.Scale / 2
					local ex, ey = math.abs(math.cos(a)) * w + math.abs(math.sin(a)) * h, math.abs(math.sin(a)) * w + math.abs(math.cos(a)) * h
					x0, x1 = math.min(x0, p.Position.X.Scale - ex), math.max(x1, p.Position.X.Scale + ex)
					y0, y1 = math.min(y0, p.Position.Y.Scale - ey), math.max(y1, p.Position.Y.Scale + ey)
				end
			end
			if parts == 0 or x0 < 0.1 or x1 > 0.9 or y0 < 0.1 or y1 > 0.9 or #f:GetChildren() > 40 then
				table.insert(bad, s.id .. "/" .. e.id)
			end
		end
	end
	check(#bad == 0, "every emblem draws on every shield and stays on it", table.concat(bad, " "))
	local first = Logo.default(99)
	check(Logo.ok(first) and Logo.same(first, Logo.default(99)) and Logo.ok(Logo.random()) and #Logo.name(99) <= 20, "a guild without one is given one, always the same")
	local fine = true
	for i = 1, 400 do
		fine = fine and Logo.ok(Logo.default(i * 7919)) and Logo.ok(Logo.random())
	end
	check(fine, "RANDOM and the given ones are always allowed ones")
	check(Logo.draw(nil, { shape = "evil" }):FindFirstChild("Shield") ~= nil, "something that isn't a logo draws a plain shield, never an error")
end

print("2. and 3. the name, live")
local okLive, errLive = env.install()
check(okLive, "the live server installs", errLive)
if not okLive then
	process.exit(1)
end
env.flush()
local P = env.players
local function data(i: number): any
	return env.sessions[i].profile.Data
end
for i = 1, 3 do
	local l = data(i).life
	l.age, l.form = 20, "hunter_e"
	l.flags.awakened, l.flags.licensed = true, true
	l.pending, l.battle, l.run = nil, nil, nil
	local w = S.handlers.hwWalk(P[i], env.sessions[i], { on = true })
	check(w and w.ok, "Hunter " .. i .. " walks the city", w and w.error)
	env.advance(0.5)
end
local function guild(i: number, op: string?, a: any?): any
	env.advance(0.6)
	local payload = a or {}
	payload.op = op
	return S.handlers.hwGuildHome(P[i], env.sessions[i], payload)
end
local function found(i: number, name: any, logo: any?): any
	return guild(i, "create", { name = name, logo = logo or good })
end

local function no(name: any, what: string)
	local r = found(1, name)
	check(r.ok and type(r.refused) == "string" and S.cityGuild(P[1]) == nil and data(1).guild == nil, what, r.refused or r.error)
end
no(nil, "no name: refused")
no("ab", "too short: refused")
no(string.rep("a", 21), "too long: refused")
no("Fal<b>cons", "other characters: refused")
no("...  '", "nothing but signs: refused")
no("The Skyforge Guild", "one of the game's own guilds: refused")
no("skyforge", "and by its short name")
S.filterText = function(_, text)
	return (string.gsub(text, "Nasty", "#####"))
end
no("Nasty Falcons", "Roblox's filter changes it: refused, and the name isn't kept")
S.filterText = function()
	error("filter down")
end
no("Amber Falcons", "Roblox's filter can't be reached: refused, and the name isn't kept")
S.filterText = function()
	return nil
end
no("Amber Falcons", "it answers nothing: refused too")
S.filterText = function(_, text)
	return text
end
check(next(env.guildNames) == nil, "no refused name was put on the list")
for what, logo in { ["a made up emblem"] = with("emblem", "rbxassetid://123"), ["an extra field"] = with("image", "x"), ["text"] = "shield.bend.crown.gold.wine" } do
	local r = found(1, "Amber Falcons", logo)
	check(r.refused ~= nil and S.cityGuild(P[1]) == nil, "a forged logo (" .. what .. "): refused", r.refused)
end

local r1 = found(1, "  Amber   Falcons ")
local g1 = S.cityGuild(P[1])
check(r1.ok and not r1.refused and g1 ~= nil and g1.name == "Amber Falcons" and r1.name == "Amber Falcons", "a good one: the guild is founded", r1.refused or r1.error)
check(Logo.same(g1.logo, good) and P[1]:GetAttribute("GuildName") == "Amber Falcons" and Logo.ok(Logo.read(P[1]:GetAttribute("GuildLogo"))), "its name and its logo are on its leader")
check(S.cityGuildName(g1) == "Amber Falcons" and Logo.ok(g1.logo), "g.logo is a table of presets for whoever sends it on")
check(data(1).guild and data(1).guild.name == "Amber Falcons" and Logo.ok(data(1).guild.logo), "and it is in the save")
local r2 = found(2, "the amber-falcons guild")
check(r2.refused ~= nil and S.cityGuild(P[2]) == nil, "a taken name, written another way: refused", r2.refused)
local keep = S.guildStore
r2 = found(2, "Winter Bells")
check(r2.ok and not r2.refused and S.cityGuild(P[2]) ~= nil, "another name: founded", r2.refused or r2.error)
guild(2, "leave")
check(data(2).guild == nil and S.cityGuild(P[2]) == nil and P[2]:GetAttribute("GuildName") == nil, "its leader closes it")
r2 = found(2, "Winter Bells")
check(not r2.refused, "and the name is free again", r2.refused)
guild(2, "leave")

-- the look and the name later
local e1 = guild(1, "edit", { logo = with("emblem", "nope") })
check(e1.refused ~= nil and g1.logo.emblem == "crown", "a forged logo later: refused", e1.refused)
e1 = guild(1, "edit", { name = "Iron Falcons" })
check(e1.refused ~= nil and g1.name == "Amber Falcons", "a new name the same day: refused, and says when", e1.refused)
data(1).guild.named -= 2 * 24 * 3600
data(1).guild.drawn -= 120
S.filterText = function()
	return "####"
end
e1 = guild(1, "edit", { name = "Iron Falcons" })
check(e1.refused ~= nil and g1.name == "Amber Falcons" and data(1).guild.name == "Amber Falcons", "a day later one the filter refuses: the old name stays", e1.refused)
S.filterText = function(_, text)
	return text
end
e1 = guild(1, "edit", { name = "Iron Falcons", logo = with("emblem", "wolf") })
check(not e1.refused and g1.name == "Iron Falcons" and g1.logo.emblem == "wolf" and data(1).guild.logo.emblem == "wolf" and P[1]:GetAttribute("GuildName") == "Iron Falcons", "and a good one with a new logo: both change everywhere", e1.refused)
check(env.guildNames.amberfalcons == nil and env.guildNames.ironfalcons ~= nil, "the old name is free, the new one taken")

-- a member, and coming back
guild(2, "join", { id = g1.id })
guild(1, "accept", { uid = P[2].UserId })
check(S.cityGuild(P[2]) == g1 and P[2]:GetAttribute("GuildName") == "Iron Falcons" and data(1).guild.members[tostring(P[2].UserId)] ~= nil, "a member carries the guild's name, and is in its save")
local notHis = guild(2, "edit", { name = "Mine Now", logo = good })
check(notHis.refused ~= nil and g1.name == "Iron Falcons", "a member can't change it", notHis.refused)
local function away(i: number)
	-- (gone from the city and from the server. A new join starts with no walk)
	local off = S.handlers.hwWalk(P[i], env.sessions[i], { on = false })
	check(off and off.ok, "Hunter " .. i .. " is out of the city", off and off.error)
	S.guildLeave(P[i])
	env.advance(0.5)
end
local function back(i: number)
	-- (a card of their life waits: answered first, as before every walk. server/HunterLive hwWalk)
	local l = data(i).life
	for _, k in { "pending", "battle", "battleWith", "run", "duel" } do
		if l[k] ~= nil then
			print("  --    Hunter " .. i .. " had to finish first: " .. k .. " " .. tostring(type(l[k]) == "table" and (l[k].id or l[k].event or l[k].kind) or l[k]))
			l[k] = nil
		end
	end
	-- (a life card that came up meanwhile is answered first: the city waits for that, hwWalk)
	local life = env.sessions[i].profile.Data.life
	if life and life.pending then
		life.pending, life.queue = nil, {}
	end
	local w = S.handlers.hwWalk(P[i], env.sessions[i], { on = true })
	env.advance(0.5)
	check(w and w.ok, "Hunter " .. i .. " walks in again", w and w.error)
	return w
end
do
	away(1)
	check(S.cityGuild(P[2]) == nil and data(1).guild ~= nil, "the leader leaves the server: closed here, kept in the save")
	back(1)
	local again = S.cityGuild(P[1])
	check(again ~= nil and again.name == "Iron Falcons" and again.logo.emblem == "wolf" and S.cityGuild(P[2]) == again, "the leader walks in again: the same guild, and its member with it")
	-- (dropped while still walking: the next press of ENTER CITY brings it back too)
	S.guildLeave(P[1])
	back(1)
	check(S.cityGuild(P[1]) ~= nil and S.cityGuild(P[1]).name == "Iron Falcons", "and without leaving the city first")
	away(1)
	S.filterText = function()
		error("down")
	end
	back(1)
	local plain = S.cityGuild(P[1])
	check(plain ~= nil and plain.name == Logo.name(P[1].UserId) and data(1).guild.name == "Iron Falcons", "the filter is down when it comes back: a plain name is shown, the save keeps its own", plain and plain.name)
	away(1)
	S.filterText = function(_, text)
		return if text == "Iron Falcons" then "#### #######" else text
	end
	back(1)
	local given = S.cityGuild(P[1])
	check(given ~= nil and given.name == Logo.name(P[1].UserId) and data(1).guild.given == true and guild(1).nameWait == 0, "Roblox no longer allows it: a plain name, and a new one is free at once", given and given.name)
	S.filterText = function(_, text)
		return text
	end
	-- a save from before names and logos: only the lodge says there was a guild
	data(3).life.flags.ownsGuildLodge = true
	away(3)
	back(3)
	local old = S.cityGuild(P[3])
	local mine = guild(3)
	check(old ~= nil and Logo.ok(old.logo) and old.name == Logo.name(P[3].UserId) and mine.leader and mine.lodge and mine.nameWait == 0, "an old save's guild lodge has its guild again, with a name and a logo, free to change", old and old.name)
	local named = guild(3, "edit", { name = "Jade Harbor", logo = good })
	check(not named.refused and old.name == "Jade Harbor" and data(3).guild.given == nil, "and they change them at once", named.refused)
	guild(3, "leave")
	away(3)
	back(3)
	check(S.cityGuild(P[3]) == nil, "closed for good, it doesn't open by itself")
	-- damaged saves
	for _, junk in { 5, { name = 3 }, { name = "Ok", logo = "x", members = 9 }, { name = "Ok Then", logo = { shape = "x" }, members = { a = 1 } } } :: { any } do
		away(3)
		data(3).guild = junk
		local w = back(3)
		check(w and w.ok and (S.cityGuild(P[3]) == nil or Logo.ok(S.cityGuild(P[3]).logo)), "a damaged record: you still walk in", w and w.error)
	end
end
-- the list of names can't be reached
check(keep ~= nil, "the rig has a list of names")
env.guildNames.quietoaks = { u = 1 }
guild(2, "leave")
local r3 = found(2, "Quiet Oaks")
check(r3.refused ~= nil and S.cityGuild(P[2]) == nil and env.guildNames.quietoaks.u == 1, "a name taken on another server: refused", r3.refused)

local fails = env.fails()
print(if fails == 0 then "guild_logo_check: a guild has its own name and logo, and nothing forged or refused gets in." else string.format("guild_logo_check: %d failed", fails))
process.exit(if fails == 0 then 0 else 1)
