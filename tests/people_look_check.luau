--[[
	EVERY NAMED PERSON LOOKS LIKE NOBODY ELSE (Hunter/Looks.forPerson, Hunter/PersonLooks,
	Engine/Party.lookOf, client/UI/NpcProfile Kit.lookFor, server/HunterLive/Npcs):
		lune run tests/people_look_check [lives]
	  1. a person's look comes from their id alone: the same every time, over their preset (its
	     outfit kept), and touching nothing else (the presets, the default look, a look passed in)
	  2. the hand-set people (Hunter/PersonLooks) are real people, with real options and pieces
	  3. THE RULE: no two named people share a signature (hair, hair colour, expression, top, top
	     colour, signature piece, as they show: a hat that hides the hair, a mask over the face):
	     the roster (Roster.luau and the saga's cast), every guild's master and officers
	     (GuildList.luau), and the rivals generated in many lives
	  4. a person is the same in every life and on every screen: Party.lookOf names them by who
	     they are, and NpcProfile's Kit.lookFor (the profile, the party sheet, an invitation's
	     answer) draws Looks.forPerson's look
	  5. the crowd: civilians, police, staff and Hunters about at once never look identical
	  6. their looks build (R6Rig), within the part budget; the player's own looks are untouched
	  7. side characters (Hunter/Wardrobe) wear the named people's clothes, mixed: 200 of them
	     never show a named person's signature or whole outfit, mostly differ from each other,
	     every piece comes from the pool, a civilian wears no armour and carries nothing, a
	     uniform stays whole, and who they are is Looks.forPerson's own; generated rivals are
	     dressed so too; the creator's Basic looks: a few per class and civilians, from the
	     pool, building, a shuffle deals new ones, and wearing one keeps who you are
	Exit code 1 on any failure.
]]

local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil and detail ~= "" then "\n        " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end
local function first(list: { string }, n: number?): string
	local out = {}
	for i = 1, math.min(#list, n or 6) do
		out[i] = list[i]
	end
	return table.concat(out, "; ") .. (if #list > (n or 6) then string.format(" (+%d more)", #list - (n or 6)) else "")
end
local LIVES = tonumber(process.args[1]) or 24

local function signal()
	return { Connect = function()
		return { Disconnect = function() end }
	end }
end
process.env.LIFESIM_PACK = "BitLeveling"
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local services = {
	RunService = { RenderStepped = signal(), Heartbeat = signal(), IsServer = function()
		return false
	end, IsClient = function()
		return true
	end, IsStudio = function()
		return false
	end },
	TweenService = { Create = function()
		return { Play = function() end, Cancel = function() end, Completed = signal() }
	end },
	UserInputService = { InputBegan = signal() },
}
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = roblox.CFrame,
	Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence,
	NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	TweenInfo = { new = function(t)
		return { Time = t }
	end },
	task = { spawn = function(f, ...)
		f(...)
	end, defer = function(f, ...)
		f(...)
	end, delay = function(_, f, ...)
		f(...)
	end, wait = function() end },
	game = { GetService = function(_, name)
		return services[name] or { WaitForChild = function()
			return shared
		end }
	end },
}

local Looks = Loader.require(shared.Hunter.Looks)
local Wardrobe = Loader.require(shared.Hunter.Wardrobe)
local Accessories = Loader.require(shared.Hunter.Accessories)
local PersonLooks = Loader.require(shared.Hunter.PersonLooks)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local Engine = Loader.require(shared.Engine)
local pack = Loader.pack(shared)
local Party = Loader.require(shared.Engine.Party)
local Roster = Loader.require(shared.Games.BitLeveling.Roster)
local GuildList = Loader.require(shared.Games.BitLeveling.GuildList)
local Guilds = Loader.require(shared.Games.BitLeveling.Guilds)
assert(pack.id == "BitLeveling", "the BitLeveling pack didn't load")
local RANK_OF = { E = 1, D = 2, C = 3, B = 4, A = 5, S = 6 }

local function same(a: any, b: any): boolean
	for k, v in a do
		if type(v) == "table" then
			if type(b[k]) ~= "table" or #v ~= #b[k] then
				return false
			end
			for i, x in v do
				if b[k][i] ~= x then
					return false
				end
			end
		elseif b[k] ~= v then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end
local function deepCopy(t: any): any
	if type(t) ~= "table" then
		return t
	end
	local o = {}
	for k, v in t do
		o[k] = deepCopy(v)
	end
	return o
end

-- the named people: who they are and what forPerson is given for them
local people = {} -- { id, name, base, opts, from }
local cast = (pack.party and pack.party.cast) or {}
for _, list in { Roster, cast } do
	for _, d in list do
		if type(d) == "table" and type(d.id) == "string" and not d.canon then
			local rank = RANK_OF[d.rank or ""] or 0
			local civ = rank == 0
			table.insert(people, {
				id = d.id, name = (d.first or "") .. " " .. (d.last or ""), from = if list == Roster then "roster" else "cast",
				base = d.look and d.look.preset,
				opts = { rank = rank, class = if civ then nil else (d.class or "fighter"), civilian = civ, home = d.home, traits = d.personality, overrides = d.look and d.look.overrides },
			})
		end
	end
end
local rosterIds = {}
for _, p in people do
	rosterIds[p.id] = true
end
local guildPeople = 0
for _, g in GuildList do
	for _, who in { g.master, table.unpack(g.officers or {}) } do
		if who and not who.roster then
			guildPeople += 1
			table.insert(people, {
				id = "guild:" .. g.id .. ":" .. who.name, name = who.name .. " (" .. g.short .. ")", from = "guild",
				opts = { rank = who.rank or 0, class = who.class or "fighter", civilian = (who.rank or 0) == 0 },
			})
		end
	end
end

-- ══ 1. from the id alone ══════════════════════════════════════════════════════
print("== 1. a person's look comes from their id alone")
do
	local presetsBefore = deepCopy(Looks.PRESETS)
	local defaultBefore = deepCopy(Looks.DEFAULT)
	local passed = { top = "hoodie", topColor = "black", hair = 0 }
	local a1, s1 = Looks.forPerson("npc_dasol_yeo", "fighter_e", people[1].opts)
	local a2, s2 = Looks.forPerson("npc_dasol_yeo", "fighter_e", people[1].opts)
	check(same(a1, a2) and s1 == s2, "the same id gives the same look, every time")
	local _ = Looks.forPerson("crowd:test", passed, { civilian = true })
	local untouched = same(Looks.DEFAULT, defaultBefore) and passed.top == "hoodie" and passed.hair == 0
	for i, p in Looks.PRESETS do
		untouched = untouched and same(p.look, presetsBefore[i].look)
	end
	check(untouched, "and touches nothing else (the presets, the default look, a look passed in)")
	-- (Looks.harmony: no skirt on a figure that isn't feminine, trousers instead)
	local function swapped(bottom: any, look: any): boolean
		local b = Looks.find("BOTTOMS", bottom)
		return b ~= nil and b.skirt ~= nil and look.figure ~= "feminine" and (look.bottom == "slacks" or look.bottom == "tactical_pants")
	end
	local kept, total, varied, bad = 0, 0, 0, {}
	local seenFace, seenHair = {}, {}
	for _, p in people do
		if p.from ~= "guild" and p.base then
			total += 1
			local look = Looks.forPerson(p.id, p.base, p.opts)
			local preset = Looks.find("PRESETS", p.base)
			if preset and look.top == (preset.look.top or look.top) and (look.bottom == (preset.look.bottom or look.bottom) or swapped(preset.look.bottom, look)) then
				kept += 1
			else
				table.insert(bad, p.id .. " (" .. tostring(p.base) .. ": " .. tostring(look.top) .. ")")
			end
			if preset and look.topColor ~= preset.look.topColor then
				varied += 1
			end
			seenFace[look.face] = true
			seenHair[tostring(look.hair)] = true
		end
	end
	local nFace, nHair = 0, 0
	for _ in seenFace do
		nFace += 1
	end
	for _ in seenHair do
		nHair += 1
	end
	check(kept == total and total > 100, string.format("over their preset: the preset's top and bottoms are kept (%d of %d)", kept, total), first(bad))
	check(varied >= total * 0.3, string.format("their own colours: %d of %d wear their top in a colour of their own", varied, total))
	check(nFace >= 8 and nHair >= 50, string.format("faces and haircuts spread wide (%d expressions, %d haircuts)", nFace, nHair))
end

-- ══ 2. the hand-set people ══════════════════════════════════════════════════
print("== 2. the hand-set people (Hunter/PersonLooks)")
do
	local guildIds = {}
	for _, p in people do
		if p.from == "guild" then
			guildIds[p.id] = true
		end
	end
	local unknown, badField, badPiece, notShown, n = {}, {}, {}, {}, 0
	for id, hand in PersonLooks.PEOPLE do
		n += 1
		if not rosterIds[id] and not guildIds[id] then
			table.insert(unknown, id)
		end
		for field, v in hand.look or {} do
			local list = Looks.FIELDS[field]
			if not list or not Looks.find(list, v) then
				table.insert(badField, id .. "." .. field .. "=" .. tostring(v))
			end
		end
		for _, piece in { hand.piece, table.unpack(hand.also or {}) } do
			local kind, pid = string.match(piece, "^(%a+):(.+)$")
			local ok = if kind == "back" then Looks.find("BACK", pid) ~= nil
				elseif kind == "extra" then Looks.find("EXTRAS", pid) ~= nil
				elseif kind == "headwear" then Looks.find("HEADWEAR", pid) ~= nil
				else Accessories.find(piece) ~= nil
			if not ok then
				table.insert(badPiece, id .. ": " .. piece)
			end
		end
	end
	check(#unknown == 0 and n >= 20, string.format("%d hand-set people, each a real roster or guild person", n), first(unknown))
	check(#badField == 0, "every hand-set field is one of the options", first(badField))
	check(#badPiece == 0, "every hand-set piece exists", first(badPiece))
	for _, p in people do
		local hand = PersonLooks.PEOPLE[p.id]
		if hand then
			local look, sig = Looks.forPerson(p.id, p.base, p.opts)
			for field, v in hand.look or {} do
				if look[field] ~= v and not (p.opts.overrides and p.opts.overrides[field] ~= nil) then
					table.insert(notShown, p.id .. "." .. field)
				end
			end
			if hand.piece and not string.find(sig, hand.piece, 1, true) then
				table.insert(notShown, p.id .. " piece " .. hand.piece)
			end
			for _, a in hand.also or {} do
				if not table.find(look.accessories, a) then
					table.insert(notShown, p.id .. " also " .. a)
				end
			end
		end
	end
	check(#notShown == 0, "and every hand-set touch shows on them (fields and the signature piece)", first(notShown))
end

-- ══ 3. the rule ══════════════════════════════════════════════════════════════
print("== 3. no two named people share a signature")
local seen: { [string]: string } = {}
local function claim(sig: string, who: string, clashes: { string })
	if seen[sig] then
		table.insert(clashes, who .. " = " .. seen[sig] .. " (" .. sig .. ")")
	else
		seen[sig] = who
	end
end
local named = 0
do
	local clashes, core, coreClash, corePairs = {}, {}, 0, {}
	local byFrom = { roster = 0, cast = 0, guild = 0 }
	for _, p in people do
		local look, sig = Looks.forPerson(p.id, p.base, p.opts)
		claim(sig, p.name, clashes)
		byFrom[p.from] += 1
		named += 1
		local c = Looks.signature(look, nil)
		if core[c] then
			coreClash += 1
			table.insert(corePairs, p.name .. " (" .. tostring(p.id) .. ") ~ " .. core[c])
		else
			core[c] = p.name .. " (" .. tostring(p.id) .. ")"
		end
	end
	check(#clashes == 0, string.format("the roster (%d), the saga's cast (%d) and the guilds' masters and officers (%d): %d signatures, all different", byFrom.roster, byFrom.cast, byFrom.guild, named), first(clashes, 10))
	check(coreClash <= 2, string.format("and even without the piece, at most two pairs share hair, colour, expression, top and colour (%d)", coreClash), first(corePairs, 10))
end
-- the rivals (and anyone else) a life generates: real lives, real relations, Party.lookOf
local sim = Engine.new(pack)
local lifeA, lifeB
do
	local clashes, n, lives = {}, 0, 0
	local classes = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
	local named = seen
	for k = 1, LIVES do
		-- (everyone a life could meet at once: the named, and the people this life made)
		seen = table.clone(named)
		local life = sim:newLife({ seed = 5100 + k, birthEra = "under" })
		life.pending = nil
		life.queue = {}
		lives += 1
		if k == 1 then
			lifeA = life
		elseif k == 2 then
			lifeB = life
		end
		for j = 1, 8 do
			local rel = sim:addRelation(life, { kind = if sim.pack.relationKinds.rival then "rival" else "acquaintance", hunter = true, rank = ((j + k) % 6) + 1, class = classes[((j * 7 + k) % 6) + 1], age = 20 + j })
			if rel then
				rel.rank = rel.rank or ((j + k) % 6) + 1
				rel.class = rel.class or classes[((j * 7 + k) % 6) + 1]
				local desc = Party.lookOf(sim, life, rel)
				local _look, sig = Looks.forPerson(desc.person, desc.preset, desc)
				claim(sig, string.format("life %d's %s %s", k, tostring(rel.first), tostring(rel.last)), clashes)
				n += 1
			end
		end
		for j = 1, 3 do
			local rel = sim:addRelation(life, { kind = "acquaintance", age = 30 + j * 9 })
			if rel then
				local desc = Party.lookOf(sim, life, rel)
				local _look, sig = Looks.forPerson(desc.person, desc.preset, desc)
				claim(sig, string.format("life %d's %s %s (civilian)", k, tostring(rel.first), tostring(rel.last)), clashes)
				n += 1
			end
		end
	end
	seen = named
	check(n >= LIVES * 10 and #clashes == 0, string.format("and the %d rivals and acquaintances %d lives generated: each different from everyone else in their life and from everyone named", n, lives), first(clashes, 10))
end

-- ══ 4. the same person everywhere ═══════════════════════════════════════════
print("== 4. the same person in every life and on every screen")
local NpcProfile
do
	local client = Loader.preload(Loader.node("src/client", "Client", nil))
	local ok, m = pcall(Loader.require, client.UI.NpcProfile)
	NpcProfile = if ok then m else nil
	check(NpcProfile ~= nil and NpcProfile.kit and NpcProfile.kit.lookFor, "NpcProfile's Kit.lookFor loads", if ok then nil else m)
	local relA = sim:addRelation(lifeA, { kind = "friend", roster = "npc_jaehyuk_nam", bond = 40 })
	local relB = sim:addRelation(lifeB, { kind = "friend", roster = "npc_jaehyuk_nam", bond = 40 })
	local dA, dB = Party.lookOf(sim, lifeA, relA), Party.lookOf(sim, lifeB, relB)
	local lA, sA = Looks.forPerson(dA.person, dA.preset, dA)
	local lB, sB = Looks.forPerson(dB.person, dB.preset, dB)
	check(dA.person == "npc_jaehyuk_nam" and dB.person == dA.person and same(lA, lB) and sA == sB, "a roster person is named by their roster id and looks the same in two lives (" .. tostring(dA.person) .. ")")
	-- (met the way a guild introduces them: Guilds.meet)
	local g = GuildList[1]
	local mA, mB = Guilds.meet(sim, lifeA, g, g.master, nil, 30), Guilds.meet(sim, lifeB, g, g.master, nil, 30)
	local gA, gB = Party.lookOf(sim, lifeA, mA), Party.lookOf(sim, lifeB, mB)
	check(gA.person == "guild:" .. g.id .. ":" .. g.master.name and gA.person == gB.person and same((Looks.forPerson(gA.person, gA.preset, gA)), (Looks.forPerson(gB.person, gB.preset, gB))), "a guild's master is named by guild and name, the same in two lives (" .. tostring(gA.person) .. ")")
	local rel = lifeA.relations[1]
	local dR = Party.lookOf(sim, lifeA, rel)
	check(dR.person == tostring(lifeA.id) .. ":" .. tostring(rel.id), "anyone else by the life and the relation (" .. tostring(dR.person) .. ")")
	if NpcProfile then
		local allSame = true
		for _, d in { dA, gA, dR } do
			allSame = allSame and same(NpcProfile.kit.lookFor(d), (Looks.forPerson(d.person, d.preset, d)))
		end
		check(allSame, "the profile, the party sheet and an invitation's answer (Kit.lookFor, Kit.portrait) draw Looks.forPerson's look")
		local holder = I.new("Frame")
		pcall(NpcProfile.kit.portrait, holder, dA, { full = true })
		local found = false
		for _, d in holder:GetDescendants() do
			found = found or d:IsA("Model")
		end
		check(found, "and a portrait builds their rig")
	end
end

-- ══ 5. the crowd ═════════════════════════════════════════════════════════════
print("== 5. the crowd: nobody about looks like anybody else")
do
	local taken = {}
	local sigs, clashes, n = {}, {}, 0
	local POLICE = { skin = "light", face = "stern", top = "uniform", topColor = "navy", trim = "white", bottom = "slacks", bottomColor = "navy", shoes = "boots", extra = "cap", hair = 0, hairDye = "jet", armor = "vest", armorColor = "navy", weapon = "none" }
	local kinds = {}
	for i = 1, 160 do
		local kind, base, opts
		if i % 8 == 0 then
			kind, base, opts = "police", POLICE, { civilian = true, uniform = true, taken = taken }
		elseif i % 5 == 0 then
			kind, base, opts = "hunter", nil, { class = Looks.CLASSES[(i % 6) + 1].id, crowd = true, taken = taken }
		else
			kind, base, opts = "civ", nil, { civilian = true, crowd = true, taken = taken }
		end
		local look, sig = Looks.forPerson(string.format("%s:4242:%d", kind, i), base, opts)
		kinds[kind] = (kinds[kind] or 0) + 1
		if sigs[sig] then
			table.insert(clashes, sig)
		end
		sigs[sig] = true
		n += 1
		if kind == "police" and (look.top ~= "uniform" or look.topColor ~= "navy") then
			table.insert(clashes, "police out of uniform: " .. sig)
		end
	end
	check(#clashes == 0, string.format("%d people about at once (%d civilians, %d Hunters, %d police in uniform): all different", n, kinds.civ or 0, kinds.hunter or 0, kinds.police or 0), first(clashes))
	-- (and without the shared set, neighbours in the queue still differ)
	local same2 = 0
	local prev = nil
	for i = 1, 200 do
		local _l, sig = Looks.forPerson("civ:77:" .. i, nil, { civilian = true, crowd = true })
		if sig == prev then
			same2 += 1
		end
		prev = sig
	end
	check(same2 == 0, "seeded: one after another, no two civilians come out the same")
end

-- ══ 6. they build; the player's looks are untouched ══════════════════════════
print("== 6. their looks build, and the player's own looks are as they were")
do
	local worst, worstWho, errs = 0, "", {}
	for i, p in people do
		if i % 9 == 1 or PersonLooks.PEOPLE[p.id] then
			local look = Looks.forPerson(p.id, p.base, p.opts)
			local ok, m = pcall(R6Rig.build, look, { name = "NPC", npc = true, civilian = p.opts.civilian, rank = if p.opts.rank > 0 then p.opts.rank else nil, class = p.opts.class })
			if ok and m then
				local n = 0
				for _, d in m:GetDescendants() do
					if d:IsA("BasePart") then
						n += 1
					end
				end
				if n > worst then
					worst, worstWho = n, p.name
				end
			else
				table.insert(errs, p.id .. ": " .. tostring(m))
			end
		end
	end
	check(#errs == 0 and worst > 0 and worst <= 260, string.format("every hand-set person and a sample of the rest build (the most parts: %d, %s)", worst, worstWho), first(errs))
	local keeps, named = true, Looks.find("PRESETS", "office").look
	local office = Looks.applyPreset(Looks.DEFAULT, "office")
	for _, f in { "skin", "face", "eyes", "brows", "hair", "hairDye", "build", "marks" } do
		keeps = keeps and (office[f] == (if named[f] ~= nil then named[f] else Looks.DEFAULT[f]))
	end
	check(keeps, "a preset on the player keeps who they are (Looks.applyPreset is as it was)")
	local old = Looks.clean({ skin = "tan", hair = 9243992729, top = "hoodie", gloves = true, accessories = { "acc_silver_hoops" } })
	check(old.skin == "tan" and old.gloves == "gloves" and old.accessories[1] == "acc_silver_hoops", "an old save loads as it was")
end

-- ══ 7. side characters: the named people's clothes, mixed ═══════════════════
print("== 7. side characters wear the named people's clothes, mixed (Hunter/Wardrobe)")
do
	local pool = Wardrobe.pool()
	local named = Wardrobe.named()
	check(#named == #people and pool.people == #people and #pool.slots.top > 0 and #pool.uniforms > 0,
		string.format("the pool is every named person's look (%d people: %d tops, %d accessories, %d uniforms kept whole)", pool.people, #pool.slots.top, #pool.accessories, #pool.uniforms))
	-- every piece tagged: civilian or a Hunter's class, and a rank band
	local untagged = {}
	for slot, list in pool.slots do
		for _, e in list do
			if not (e.civ or Looks.find("CLASSES", e.class)) or type(e.band) ~= "number" or (e.civ and e.band ~= 0) then
				table.insert(untagged, slot .. " " .. e.key .. " (" .. tostring(e.from) .. ")")
			end
			if e.civ and (slot == "armor" or slot == "weapon") then
				table.insert(untagged, "a civilian's " .. slot .. " in the pool (" .. tostring(e.from) .. ")")
			end
		end
	end
	check(#untagged == 0, "every piece in the pool is tagged: a civilian's or a Hunter's class, and a rank band", first(untagged))

	-- 200 side characters about at once
	local STAFF = { skin = "fair", face = "focused", top = "suit", topColor = "white", trim = "royal", bottom = "slacks", bottomColor = "charcoal", shoes = "dress", extra = "earpiece", hair = 0, hairDye = "dark_brown", armor = "none", weapon = "none" }
	local classes = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
	local taken = {}
	local namedHit, armed, broken, outside, sigs, outfits = {}, {}, {}, {}, {}, {}
	local kinds = { civ = 0, hunter = 0, student = 0, staff = 0 }
	local distinct, mixedN = 0, 0
	for i = 1, 200 do
		local kind, base, opts
		if i % 10 == 0 then
			kind, opts = "student", { civilian = true, crowd = true, mixed = true, student = true, taken = taken }
		elseif i % 10 == 5 then
			kind, base, opts = "staff", STAFF, { civilian = true, uniform = true, mixed = true, staff = true, taken = taken }
		elseif i % 3 == 0 then
			kind, opts = "hunter", { class = classes[(i % 6) + 1], crowd = true, mixed = true, taken = taken }
		else
			kind, opts = "civ", { civilian = true, crowd = true, mixed = true, taken = taken }
		end
		kinds[kind] += 1
		local look, sig = Looks.forPerson(string.format("%s:9191:%d", kind, i), base, opts)
		local who = string.format("%s %d", kind, i)
		if sigs[sig] then
			table.insert(namedHit, who .. " looks like another side character")
		end
		sigs[sig] = true
		local okey = Wardrobe.outfitKey(look)
		-- (a uniform is the same on everyone who wears it: only a mix is held to "not a named
		-- person's whole outfit")
		local uniformed = kind == "student" or kind == "staff"
		if pool.signatures[sig] or pool.signatures[Looks.signature(look, "")] or (not uniformed and pool.outfits[okey]) then
			table.insert(namedHit, who .. " shows a named person: " .. sig)
		end
		if kind ~= "hunter" and (look.armor ~= "none" or look.weapon ~= "none") then
			table.insert(armed, who .. ": " .. tostring(look.armor) .. ", " .. tostring(look.weapon))
		end
		if kind == "student" or kind == "staff" then
			-- (a uniform, whole: one of the named people's, or the staff look given)
			local given = kind == "staff" and look.top == STAFF.top and look.topColor == STAFF.topColor and look.bottom == STAFF.bottom and look.extra == STAFF.extra
			if not pool.keys.uniform[okey] and not given then
				table.insert(broken, who .. ": " .. okey)
			end
		else
			mixedN += 1
			if not outfits[okey] then
				distinct += 1
			end
			outfits[okey] = true
			for _, s in Wardrobe.SLOTS do
				if not (s.hunter and kind ~= "hunter") then
					local vals = {}
					for _, f in s.fields do
						table.insert(vals, tostring(look[f]))
					end
					local key = table.concat(vals, "/")
					-- (its colour may be another, to go with the top: Looks.harmony)
					local garment = false
					for k in pool.keys[s.id] do
						garment = garment or (s.id == "bottom" and string.split(k, "/")[1] == vals[1]) or (s.id == "bottom" and (vals[1] == "slacks" or vals[1] == "tactical_pants"))
					end
					if not pool.keys[s.id][key] and not garment then
						table.insert(outside, who .. "'s " .. s.id .. " " .. key)
					end
				end
			end
			for _, a in look.accessories or {} do
				if not pool.keys.accessory[a] then
					table.insert(outside, who .. "'s " .. a)
				end
			end
		end
	end
	check(#namedHit == 0, string.format("200 side characters (%d civilians, %d Hunters, %d students, %d staff): none shows a named person's signature or whole outfit, nor another's", kinds.civ, kinds.hunter, kinds.student, kinds.staff), first(namedHit))
	check(distinct >= mixedN * 0.85, string.format("they mostly differ: %d different outfits among %d mixed", distinct, mixedN))
	check(#outside == 0, "every piece they wear comes from the pool", first(outside))
	check(#armed == 0, "a civilian (a student, the staff) wears no armour and carries no weapon", first(armed))
	check(#broken == 0, "a uniform stays whole (a student's, the Association's)", first(broken))

	-- a civilian draws only what civilians wear; a Hunter what Hunters wear
	local wrongSide = {}
	local civTops, hunterTops = {}, {}
	for _, e in pool.slots.top do
		if e.civ then
			civTops[e.key] = true
		else
			hunterTops[e.key] = true
		end
	end
	for i = 1, 60 do
		local c = Looks.forPerson("civ:5151:" .. i, nil, { civilian = true, crowd = true, mixed = true })
		local h = Looks.forPerson("hunter:5151:" .. i, nil, { class = classes[(i % 6) + 1], crowd = true, mixed = true })
		local ck = c.top .. "/" .. c.topColor .. "/" .. c.trim
		local hk = h.top .. "/" .. h.topColor .. "/" .. h.trim
		if not civTops[ck] then
			table.insert(wrongSide, "civilian " .. i .. " in a Hunter's " .. ck)
		end
		if not hunterTops[hk] then
			table.insert(wrongSide, "Hunter " .. i .. " in a civilian's " .. hk)
		end
	end
	check(#wrongSide == 0, "civilians wear civilians' pieces, Hunters Hunters'", first(wrongSide))

	-- who they are: Looks.forPerson's own derivation from their id
	local notOwn = 0
	for i = 1, 40 do
		local id = "civ:6262:" .. i
		local mixedLook = Looks.forPerson(id, nil, { civilian = true, crowd = true, mixed = true })
		local own = Looks.forPerson(id, nil, { civilian = true, rank = 0, crowd = true })
		for _, f in { "skin", "face", "eyes", "brows", "hair", "hairDye", "build", "marks" } do
			if mixedLook[f] ~= own[f] then
				notOwn += 1
				break
			end
		end
	end
	check(notOwn <= 2, string.format("who they are (skin, face, eyes, brows, hair, build, marks) is Looks.forPerson's own (%d of 40 re-picked to stay clear of the named)", notOwn))

	-- a generated rival is a side character too (Party.lookOf: mixed); a named one isn't
	local life = sim:newLife({ seed = 7373, birthEra = "under" })
	life.pending = nil
	life.queue = {}
	local rel = sim:addRelation(life, { kind = "acquaintance", hunter = true, rank = 2, class = "ranger", age = 24 })
	local desc = rel and Party.lookOf(sim, life, rel)
	local friend = sim:addRelation(life, { kind = "friend", roster = "npc_jaehyuk_nam", bond = 40 })
	local fdesc = friend and Party.lookOf(sim, life, friend)
	check(desc ~= nil and desc.mixed == true and fdesc ~= nil and not fdesc.mixed, "a generated rival or acquaintance is dressed from the pool (Party.lookOf: mixed); a roster person is themselves")

	-- the creator's Basic looks
	local b1, b2 = Wardrobe.basics(1), Wardrobe.basics(2)
	local perCat, badB, same = {}, {}, 0
	local base = Looks.clean({ skin = "deep", face = "smirk", hair = 9243992729, hairDye = "silver", build = "broad" })
	for i, b in b1 do
		perCat[b.cat] = (perCat[b.cat] or 0) + 1
		local worn = Wardrobe.applyBasic(base, b)
		if worn.skin ~= "deep" or worn.face ~= "smirk" or worn.hairDye ~= "silver" or worn.build ~= "broad" then
			table.insert(badB, b.id .. " changes who you are")
		end
		if b.cat == "civilian" and (worn.armor ~= "none" or worn.weapon ~= "none") then
			table.insert(badB, b.id .. ": a civilian in armour")
		end
		for _, s in Wardrobe.SLOTS do
			if not (s.hunter and b.cat == "civilian") then
				local vals = {}
				for _, f in s.fields do
					table.insert(vals, tostring(worn[f]))
				end
				if not pool.keys[s.id][table.concat(vals, "/")] then
					table.insert(badB, b.id .. "'s " .. s.id .. " isn't from the pool")
				end
			end
		end
		local ok, m = pcall(R6Rig.build, worn, { name = "Basic" })
		if not ok or not m then
			table.insert(badB, b.id .. " doesn't build: " .. tostring(m))
		end
		if b2[i] and Wardrobe.outfitKey(b2[i].look) == Wardrobe.outfitKey(b.look) then
			same += 1
		end
		if not (type(b.name) == "string" and #b.name > 0 and type(b.desc) == "string" and #b.desc > 1) then
			table.insert(badB, b.id .. " has no name or description")
		end
	end
	local allCats = perCat.civilian ~= nil and perCat.civilian >= 3
	for _, c in Looks.CLASSES do
		allCats = allCats and (perCat[c.id] or 0) >= 2
	end
	check(allCats and #badB == 0, string.format("the creator's Basic looks: %d (a few per class and civilians), from the pool, each building, and wearing one keeps who you are", #b1), first(badB))
	check(same <= 2, string.format("the shelf's shuffle deals new ones (%d of %d the same)", same, #b1))
	local old = Looks.clean({ topColor = "wine", backColor = "wine" })
	check(old.topColor == "garnet" and old.backColor == "garnet", "an old save's colour by its old id still loads (the burgundy, now \"garnet\")")
end

print(if failures == 0 then "\nEvery named person looks like themselves, and nobody else." else string.format("\n%d failure(s)", failures))
process.exit(if failures == 0 then 0 else 1)
