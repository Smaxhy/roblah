--[[
	WEAPON BUFFS (Hunter/WeaponBuffs, Hunter/Weapons.buffOf, Hunter/Forge, server/HunterLive,
	server/HunterLive/Arena):
		lune run tests/buffs_check
	  - the data: every buff has a kind, numbers inside its bands and one short line written from
	    them; every kind is on some weapon; every kind draws as one of the eight proc kinds
	  - who has one: every weapon at ★★★ and every Shiny one; a named weapon (the top ones of each
	    family, all twenty of the Journal's legendary arms) at any star; nothing else
	  - a scripted fight for every buff: each goes off as its own proc (or changes its numbers)
	  - caps and cooldowns: three procs a second at most, each kind's cooldown, a chain's arcs, a
	    heal's cap, an execute's line, a mark's sigil, pop and fade, the same fight from the same seed
	  - a buff is part of the weapon: ids encode and decode whole, the gear defs say it (plain and
	    enchanted), a save or a trade keeps it, an Auction House code brings it back, it adds to a
	    weapon's worth, and the Forge's ★★ to ★★★ gains the family's masterwork
	  - the live city (the server installed for real): every proc kind goes off in a real fight and
	    lands, in the event's exact shape; the cap holds; a plain weapon sets off nothing; a ward
	    on a perfect dodge; fury, haste and mana change the numbers; frozen + lightning shatters,
	    burning + wind spreads, a launcher sets up an aerial finisher; one cast at a time; a
	    Tanker's guard and an Assassin's backstab; a weapon art needs its weapon in hand; the
	    dmg event names the monster struck and the element, abilityCast its slot; a duel's
	    proc scaling
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Loader = require("./loader")
local I = roblox.Instance

local fails = 0
local function check(ok, msg, detail)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end

-- ── a live server on @lune/roblox instances (the same stubs tests/abilities_check uses) ──
local REAL = setmetatable({}, { __mode = "k" })
local function unwrap(v)
	return REAL[v] or v
end
local signal = { Connect = function()
	return { Disconnect = function() end, Connected = true }
end }
local EVENTS = { Activated = true, MouseButton1Click = true, MouseEnter = true, MouseLeave = true, Changed = true, FocusLost = true, Died = true, Running = true, StateChanged = true, Triggered = true, DescendantAdded = true, ChildAdded = true, ChildRemoved = true }
local serverLog = { all = {}, one = {}, onServer = nil }
local REMOTE = {
	FireAllClients = function(_, data)
		table.insert(serverLog.all, data)
	end,
	FireClient = function(_, _player, data)
		table.insert(serverLog.one, data)
	end,
	OnServerEvent = { Connect = function(_, fn)
		serverLog.onServer = fn
		return { Disconnect = function() end, Connected = true }
	end },
}
local METHODS = {
	PivotTo = function(model, cf)
		local pp = model.PrimaryPart
		if pp then
			local delta = cf * pp.CFrame:Inverse()
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.CFrame = delta * d.CFrame
				end
			end
		end
	end,
	GetPivot = function(model)
		return if model.PrimaryPart then model.PrimaryPart.CFrame else roblox.CFrame.new()
	end,
	MoveTo = function() end,
	SetNetworkOwner = function() end,
	TakeDamage = function(hum, n)
		hum.Health = math.max(0, hum.Health - n)
	end,
	LoadAnimation = function()
		return { Play = function() end, Stop = function() end, AdjustSpeed = function() end, Looped = false }
	end,
}
local wrap
local function wrapOut(v: any): any
	if typeof(v) == "Instance" then
		return wrap(v)
	elseif type(v) == "table" and getmetatable(v) == nil then
		local out = {}
		for k, x in v do
			out[k] = if typeof(x) == "Instance" then wrap(x) else x
		end
		return out
	end
	return v
end
local function wrapAll(...)
	local out = table.pack(...)
	for i = 1, out.n do
		out[i] = wrapOut(out[i])
	end
	return table.unpack(out, 1, out.n)
end
function wrap(real)
	local proxy = {}
	REAL[proxy] = real
	return setmetatable(proxy, {
		__eq = function(a, b)
			return unwrap(a) == unwrap(b)
		end,
		__index = function(_, k)
			if k == "Emit" then
				return function() end
			end
			if EVENTS[k] then
				return signal
			end
			if k == "GetPropertyChangedSignal" or k == "GetAttributeChangedSignal" then
				return function()
					return signal
				end
			end
			if REMOTE[k] then
				return REMOTE[k]
			end
			if k == "Position" and real:IsA("BasePart") then
				return real.CFrame.Position
			end
			if (k == "AssemblyLinearVelocity" or k == "AssemblyAngularVelocity") and real:IsA("BasePart") then
				local okV, was = pcall(function() -- (nothing moves by itself here)
					return real[k]
				end)
				return if okV and was ~= nil then was else roblox.Vector3.zero
			end
			local okGet, v = pcall(function()
				return real[k]
			end)
			if not okGet then
				local stub = METHODS[k]
				if stub then
					return function(_, ...)
						local args = table.pack(...)
						for i = 1, args.n do
							args[i] = unwrap(args[i])
						end
						return wrapAll(stub(real, table.unpack(args, 1, args.n)))
					end
				end
				error(v, 2)
			end
			if type(v) == "function" then
				return function(_, ...)
					local args = table.pack(...)
					for i = 1, args.n do
						args[i] = unwrap(args[i])
					end
					return wrapAll(v(real, table.unpack(args, 1, args.n)))
				end
			end
			return wrapOut(v)
		end,
		__newindex = function(_, k, v)
			if k == "Position" and real:IsA("BasePart") then
				local cf = real.CFrame
				real.CFrame = roblox.CFrame.new(v) * (cf - cf.Position)
				return
			end
			real[k] = unwrap(v)
		end,
	})
end
local ProxyInstance = { new = function(className, parent)
	local r = I.new(className)
	if parent then
		r.Parent = unwrap(parent)
	end
	return wrap(r)
end }
local queue = {}
local warnings = {}
local fakeNow = 1000
-- (the server's math.random: a test can take the luck of a crit out of a blow)
local noCrit = false
local realRandom = math.random
local testMath = setmetatable({ random = function(...)
	if noCrit and select("#", ...) == 0 then
		return 0.999
	end
	return realRandom(...)
end }, { __index = math })
Loader.globals = {
	Instance = ProxyInstance, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	TweenInfo = { new = function(...)
		return { ... }
	end },
	warn = function(...)
		table.insert(warnings, table.concat({ ... }, " "))
	end,
	math = testMath,
	os = setmetatable({ clock = function()
		return fakeNow
	end }, { __index = os }),
	task = {
		spawn = function(f, ...)
			local co = coroutine.create(f)
			coroutine.resume(co, ...)
			return co
		end,
		defer = function(f, ...)
			f(...)
		end,
		delay = function(t, f, ...)
			table.insert(queue, { t = t, f = f, args = table.pack(...) })
		end,
		wait = function()
			return 0
		end,
	},
	Random = { new = function(seed)
		local st = { s = (seed or 7) % 2147483647 + 1 }
		function st:NextNumber(a, b)
			self.s = (self.s * 48271) % 2147483647
			return (a or 0) + self.s / 2147483647 * ((b or 1) - (a or 0))
		end
		function st:NextInteger(a, b)
			return a + math.floor(self:NextNumber() * (b - a + 1))
		end
		return st
	end },
}
local function flush()
	local n = 0
	while #queue > 0 and n < 20000 do
		table.sort(queue, function(a, b)
			return a.t < b.t
		end)
		local job = table.remove(queue, 1)
		job.f(table.unpack(job.args, 1, job.args.n))
		n += 1
	end
end

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
process.env.LIFESIM_PACK = "BitLeveling"
local Config = Loader.require(shared.Config)
Config.pack = "BitLeveling"
Config.hunterLive = Config.hunterLive or {}
Config.hunterLive.civilians = 2
Config.hunterLive.firstDelay = 1e9
local Engine = Loader.require(shared.Engine)
local pack = Loader.pack(shared)
local sim = Engine.Sim.new(pack)
local Weapons = Loader.require(shared.Hunter.Weapons)
local Enchants = Loader.require(shared.Hunter.Enchants)
local Forge = Loader.require(shared.Hunter.Forge)
local WeaponModels = Loader.require(shared.Hunter.WeaponModels)
local Monsters = Loader.require(shared.Hunter.Monsters)

local function newLife(seed: number?): any
	local life = sim:newLife({ seed = seed or 4242, birthEra = "first_gen" })
	life.age = 26
	life.pending = nil
	return life
end

local WeaponBuffs = Loader.require(shared.Hunter.WeaponBuffs)
local Abilities = Loader.require(shared.Hunter.Abilities)
local KINDS = WeaponBuffs.KINDS
local PROC_SET = {}
for _, k in WeaponBuffs.PROCS do
	PROC_SET[k] = true
end

-- ── 1. the buffs as data ──
local named, masterworks, allBuffs = {}, {}, {}
for _, w in Weapons.list do
	if w.buff then
		table.insert(named, { w = w, buff = w.buff })
		table.insert(allBuffs, w.buff)
	end
end
for f, fam in Weapons.FAMILIES do
	if fam.buff then
		masterworks[f] = fam.buff
		table.insert(allBuffs, fam.buff)
	end
end
do
	local probs, ids, used = {}, {}, {}
	for _, b in allBuffs do
		for _, p in WeaponBuffs.problems(b) do
			table.insert(probs, p)
		end
		if ids[b.id] then
			table.insert(probs, "two buffs are " .. b.id)
		end
		ids[b.id] = true
		used[b.kind] = true
	end
	check(#probs == 0, string.format("all %d buffs (%d named, %d family masterworks) are sound: a kind, numbers in their bands, one short line", #allBuffs, #named, #allBuffs - #named), table.concat(probs, "; ", 1, math.min(#probs, 6)))
	local unused, badProc = {}, {}
	for k, def in KINDS do
		if not used[k] then
			table.insert(unused, k)
		end
		if def.proc and not PROC_SET[def.proc] then
			table.insert(badProc, k .. "->" .. def.proc)
		end
	end
	check(#unused == 0, "every kind of buff is on some weapon", table.concat(unused, ", "))
	check(#badProc == 0 and #WeaponBuffs.PROCS == 8, "every buff draws as one of the eight proc kinds (burst, chain, slash, mark, heal, shield, execute, echo)", table.concat(badProc, ", "))
	local seen, dup = {}, {}
	for _, n in named do
		if seen[n.buff.name] then
			table.insert(dup, n.buff.name)
		end
		seen[n.buff.name] = true
	end
	check(#dup == 0, "every named weapon's buff has a name of its own", table.concat(dup, ", "))
	-- a line that matches its numbers
	local nova = WeaponBuffs.make("t_nova3", "Test", "nova", { every = 3 }, "fire")
	check(nova.text == "Every 3rd hit sets off a blazing blast around the target.", "a buff's line is written from its numbers (" .. nova.text .. ")")
end

-- ── 2. who has one ──
do
	local missing, uniquesOwn, nUnique, perFamily = {}, 0, 0, {}
	for _, w in Weapons.list do
		for stars = 1, 3 do
			for _, shiny in { false, true } do
				local b = Weapons.buffOf(w.id, stars, shiny)
				local want = w.buff ~= nil or stars >= 3 or shiny
				if (b ~= nil) ~= want then
					table.insert(missing, string.format("%s %d%s", w.id, stars, if shiny then "s" else ""))
				end
			end
		end
		if w.unique then
			nUnique += 1
			if w.buff then
				uniquesOwn += 1
			end
		elseif w.buff then
			perFamily[w.family] = (perFamily[w.family] or 0) + 1
		end
	end
	check(#missing == 0, "every weapon at ★★★, and every Shiny one, carries a buff; a plain ★ or ★★ one only if it's named", table.concat(missing, ", ", 1, math.min(#missing, 8)))
	check(nUnique >= #Weapons.UNIQUES and nUnique >= 26 and uniquesOwn == nUnique, string.format("all %d of the Journal's legendary arms carry a buff of their own (%d)", nUnique, uniquesOwn))
	local bare = {}
	for f in Weapons.FAMILIES do
		if (perFamily[f] or 0) < 1 or not masterworks[f] then
			table.insert(bare, f)
		end
	end
	check(#bare == 0, "every family has named weapons with buffs of their own, and a masterwork buff", table.concat(bare, ", "))
	check(Weapons.buffFor("w_shortsword_1") == nil and Weapons.buffFor("w_shortsword_3") == masterworks.sword and Weapons.buffFor("w_starfall_edge_1") == Weapons.byId.starfall_edge.buff, "a ★ shortsword has none, a ★★★ one the sword masterwork, Starfall Edge its own at any star")
end

-- ── 3. a scripted fight for every buff: each sets off its own proc ──
local function fight(buff: any): { [string]: boolean }
	local d = WeaponBuffs.def(buff)
	local st = WeaponBuffs.state(7)
	local seen = {}
	local foe = {}
	for i = 1, 40 do
		local p = WeaponBuffs.onBlow(st, buff, { now = i * 0.7, target = foe, hp = if d.kind == "execute" then 0.1 else 0.8, finisher = i % 4 == 0 })
		if p then
			seen[p.kind] = true
			if p.sigil then
				seen.sigil = true
			end
			if p.pop then
				seen.pop = true
			end
		end
	end
	local p = WeaponBuffs.onDodge(st, buff, 100)
	if p then
		seen[p.kind] = true
	end
	return seen
end
do
	local silent = {}
	for _, b in allBuffs do
		local d = WeaponBuffs.def(b)
		local seen = fight(b)
		local ok
		if d.group == "passive" then
			local low, full = WeaponBuffs.passive(b, 0.1), WeaponBuffs.passive(b, 1)
			if d.kind == "fury" then
				ok = low.dmg > 1 and low.haste < 1 and full == WeaponBuffs.NONE
			elseif d.kind == "precision" then
				ok = full.crit > 0 and full.critMult > 0 and WeaponBuffs.passive(b, 0.5) == WeaponBuffs.NONE
			elseif d.kind == "haste" then
				ok = full.haste < 1
			elseif d.kind == "crit" then
				ok = full.crit > 0 and full.critMult > 0
			else
				ok = full.manaRegen > 1
			end
			ok = ok and next(seen) == nil
		elseif d.kind == "mark" then
			ok = seen.mark and seen.sigil and seen.burst and seen.pop
		else
			ok = seen[d.proc] == true
		end
		if not ok then
			table.insert(silent, b.id)
		end
	end
	check(#silent == 0, string.format("in a scripted fight, every one of the %d buffs goes off as its proc (or changes its numbers)", #allBuffs), table.concat(silent, ", ", 1, math.min(#silent, 8)))
end

-- ── 4. caps and cooldowns ──
do
	local foe = {}
	-- at most CAP.perWindow procs in any CAP.window seconds
	local nova = WeaponBuffs.make("t_nova", "Test Nova", "nova", { every = 3 })
	local st = WeaponBuffs.state(1)
	local fired = 0
	for i = 1, 12 do
		if WeaponBuffs.onBlow(st, nova, { now = i * 0.01, target = foe }) then
			fired += 1
		end
	end
	local later = 0
	for i = 13, 15 do
		if WeaponBuffs.onBlow(st, nova, { now = 2 + i * 0.01, target = foe }) then
			later += 1
		end
	end
	check(fired == WeaponBuffs.CAP.perWindow and later == 1, string.format("no more than %d procs in %g second (%d of 4 in a burst of blows; then again after)", WeaponBuffs.CAP.perWindow, WeaponBuffs.CAP.window, fired))
	-- each kind's own cooldown holds
	local bad = {}
	for k, def in KINDS do
		if def.cd and def.group ~= "dodge" then
			local b = WeaponBuffs.make("t_" .. k, "Test", k, { chance = if def.chance then 0.35 else nil })
			local s2 = WeaponBuffs.state(3)
			local lastT, n = nil, 0
			for i = 1, 400 do
				local now = i * 0.05
				local p = WeaponBuffs.onBlow(s2, b, { now = now, target = foe, hp = 0.05 })
				if p then
					n += 1
					if lastT and now - lastT < def.cd - 1e-6 then
						table.insert(bad, string.format("%s %.2fs apart", k, now - lastT))
					end
					lastT = now
				end
			end
			if n == 0 then
				table.insert(bad, k .. " never went off")
			end
		end
	end
	check(#bad == 0, "each kind's cooldown holds over twenty seconds of quick blows (chain, echo, execute, lifesteal)", table.concat(bad, ", "))
	-- a ward's cooldown
	local ward = WeaponBuffs.make("t_ward", "Test Ward", "ward")
	local s3 = WeaponBuffs.state(1)
	local a, b, c = WeaponBuffs.onDodge(s3, ward, 10), WeaponBuffs.onDodge(s3, ward, 11), WeaponBuffs.onDodge(s3, ward, 10 + KINDS.ward.cd)
	check(a and a.kind == "shield" and b == nil and c ~= nil, "a ward raises its shield once, then not again until its cooldown is done")
	-- a chain arcs at most CAP.arcs times; a heal never more than CAP.heal; an execute softer on a boss
	local chain = WeaponBuffs.make("t_chain", "Test", "chain", { chance = 0.35, arcs = 3 })
	local s4, maxArcs = WeaponBuffs.state(5), 0
	for i = 1, 60 do
		local p = WeaponBuffs.onBlow(s4, chain, { now = i, target = foe })
		if p then
			maxArcs = math.max(maxArcs, p.arcs)
		end
	end
	local exe = WeaponBuffs.make("t_exe", "Test", "execute")
	local pBoss = WeaponBuffs.onBlow(WeaponBuffs.state(1), exe, { now = 1, target = foe, hp = 0.1, boss = true })
	local pFoe = WeaponBuffs.onBlow(WeaponBuffs.state(1), exe, { now = 1, target = foe, hp = 0.1 })
	local pHigh = WeaponBuffs.onBlow(WeaponBuffs.state(1), exe, { now = 1, target = foe, hp = 0.5 })
	check(maxArcs > 0 and maxArcs <= WeaponBuffs.CAP.arcs and pBoss and pFoe and pBoss.share < pFoe.share and pHigh == nil, "a chain arcs at most three times; an execute only under its line, and softer on a boss")
	-- marks: a sigil first, the pop on the last stack, and an old mark fades
	local mark = WeaponBuffs.make("t_mark", "Test", "mark")
	local s5 = WeaponBuffs.state(1)
	local m1 = WeaponBuffs.onBlow(s5, mark, { now = 1, target = foe })
	local m2 = WeaponBuffs.onBlow(s5, mark, { now = 2, target = foe })
	local m3 = WeaponBuffs.onBlow(s5, mark, { now = 3, target = foe })
	local m4 = WeaponBuffs.onBlow(s5, mark, { now = 4, target = foe })
	local m5 = WeaponBuffs.onBlow(s5, mark, { now = 4 + KINDS.mark.last + 1, target = foe })
	check(m1 and m1.sigil and m2 == nil and m3 and m3.pop and m3.kind == "burst" and m4 and m4.sigil and m5 and m5.sigil, "a mark: a sigil, then the third bursts; one left too long fades and starts again")
	-- the same seed, the same fight
	local function trace(seed: number): string
		local s = WeaponBuffs.state(seed)
		local out = {}
		for i = 1, 50 do
			table.insert(out, if WeaponBuffs.onBlow(s, chain, { now = i, target = foe }) then "x" else ".")
		end
		return table.concat(out)
	end
	check(trace(9) == trace(9) and string.find(trace(9), "x", 1, true) ~= nil, "a fight replays the same way from the same seed")
	-- lifesteal's heal is capped
	local greedy = { id = "t_greedy", name = "Greedy", kind = "lifesteal", heal = 0.5, text = "x" }
	local s6, maxHeal = WeaponBuffs.state(1), 0
	for i = 1, 20 do
		local p = WeaponBuffs.onBlow(s6, greedy, { now = i * 3, target = foe })
		if p then
			maxHeal = math.max(maxHeal, p.heal)
		end
	end
	check(maxHeal > 0 and maxHeal <= WeaponBuffs.CAP.heal and #WeaponBuffs.problems(greedy) > 0, "a heal over its band is flagged, and the fight still caps it at 6%")
end

-- ── 5. a buff is part of the weapon: encoded in its id, through saves, the Forge, trades and the market ──
do
	local tails = { "+keen3", "+keen3+swift1", "+keen3+swift1+leech2", "+keen3+swift1+leech2+vigor1" }
	local bad, n = {}, 0
	for _, w in Weapons.list do
		for stars = 1, 3 do
			for _, shiny in { false, true } do
				local list = Enchants.parse(tails[Enchants.slots(stars, shiny)]) :: { any }
				local id = Weapons.encode(w.id, stars, shiny, list)
				local base, st, sh, back, buff = Weapons.decode(id)
				n += 1
				if base ~= w.id or st ~= stars or sh ~= shiny or Enchants.format(back) ~= Enchants.format(list) or buff ~= Weapons.buffOf(w.id, stars, shiny) then
					table.insert(bad, id)
				end
			end
		end
	end
	check(#bad == 0, string.format("every weapon at every rarity, enchanted, encodes and decodes whole, its buff with it (%d ids)", n), table.concat(bad, ", ", 1, math.min(#bad, 5)))
	-- the gear defs (what the Arsenal, a trade and the Auction House show) carry it
	local starfall = Weapons.byId.starfall_edge.buff
	local plain, ench, mw, none = pack.gear["w_starfall_edge_1"], pack.gear["w_starfall_edge_2+keen2"], pack.gear["w_shortsword_3"], pack.gear["w_shortsword_2"]
	check(
		plain and plain.buff and plain.buff.id == starfall.id and string.find(plain.effect, starfall.text, 1, true) ~= nil and plain.weapon.buff ~= nil,
		"a named weapon's gear says its buff (" .. tostring(plain and plain.effect) .. ")"
	)
	check(ench and ench.buff and ench.buff.id == starfall.id and string.find(ench.effect, starfall.name, 1, true) ~= nil, "an enchanted one still does")
	check(mw and mw.buff and mw.buff.id == masterworks.sword.id and none and none.buff == nil, "a ★★★ shortsword's gear has the sword masterwork; a ★★ one has none")
	-- a save (and so a trade or an heir: the id moves whole)
	local stash = { "w_starfall_edge_3_s+keen5", "w_shortsword_3+swift2", "w_jr_licence_blade_1" }
	local back = serde.decode("json", serde.encode("json", { stash = stash }))
	local same = true
	for i, id in stash do
		if Weapons.buffFor(back.stash[i]) ~= Weapons.buffFor(id) or Weapons.buffFor(id) == nil then
			same = false
		end
	end
	check(same, "a saved or traded weapon keeps its buff (it rides in the id)")
	-- the Auction House lists a weapon by its code "w:<id>": the buff comes back out of it
	local code = "w:" .. stash[1]
	local _, _, _, _, buff = Weapons.decode(string.sub(code, 3))
	check(buff == starfall, "an Auction House code brings the buff back")
	-- worth: a named weapon more, a masterwork's less
	local E = Forge.ECONOMY
	local wNamed = Forge.plainWorth("starfall_edge", 1, false)
	local g = Weapons.byId.shortsword.grade
	local wMaster, wPlain = Forge.plainWorth("shortsword", 3, false), Forge.plainWorth("shortsword", 2, false)
	check(
		math.abs(wNamed / (E.worth[6] * E.starWorth[1]) - E.buffWorth.named) < 0.01
			and math.abs(wMaster / (E.worth[g] * E.starWorth[3]) - E.buffWorth.masterwork) < 0.05
			and wPlain == math.floor(E.worth[g] * E.starWorth[2] + 0.5),
		string.format("a buff puts its worth on a weapon: named x%.2f, masterwork x%.2f, none x1", E.buffWorth.named, E.buffWorth.masterwork)
	)
	-- the Forge: a ★★ forged to ★★★ gains its family's masterwork, and the view says so first
	local life = newLife(55)
	life.money = 1e9
	sim:giveGear(life, "w_frostbite_saber_2+keen2", {})
	Forge.gain(life, 99999, 6, 99)
	local view = Forge.weaponView(life, life.gear.weapon, true)
	local up, why = Forge.upgrade(life, life.gear.weapon)
	local _, _, _, list2 = Weapons.parse(up)
	check(
		view and view.buff == nil and view.forgeBuff and view.forgeBuff.id == masterworks.sword.id and up and Weapons.buffFor(up) == masterworks.sword and list2 and #list2 == 1,
		"the Forge: forging a ★★ saber to ★★★ gains the sword masterwork (shown before), and keeps its enchant",
		why
	)
	local v3 = up and Forge.weaponView(life, up, true)
	check(v3 and v3.buff and v3.buff.name == masterworks.sword.name and v3.buff.text == masterworks.sword.text, "and the forged weapon's card data carries the buff's name and line")
end

-- ── 6. the live city: the server installed for real ──
local rsReal = I.new("Folder")
local remotes = I.new("Folder")
remotes.Name = "Remotes"
Loader.attach(shared, "Remotes", remotes)
local wsReal = I.new("Workspace")
local serverPlayer: any = { UserId = 7, Name = "Hunter", DisplayName = "Hunter", Parent = wsReal, Character = nil }
local buyerPlayer: any = { UserId = 8, Name = "Buyer", DisplayName = "Buyer", Parent = wsReal, Character = nil }
local heartbeat = nil
local function serviceProxy(real: any, extra: any): any
	local proxy = setmetatable({}, { __index = function(_, k)
		if extra[k] ~= nil then
			return extra[k]
		end
		local v = real[k]
		if type(v) == "function" then
			return function(_, ...)
				return v(real, ...)
			end
		end
		return v
	end })
	REAL[proxy] = real
	return proxy
end
local services = {
	Players = { GetPlayers = function()
		return { serverPlayer, buyerPlayer }
	end, GetPlayerByUserId = function(_, uid)
		return if uid == 7 then serverPlayer elseif uid == 8 then buyerPlayer else nil
	end, PlayerRemoving = signal, PlayerAdded = signal },
	ReplicatedStorage = serviceProxy(rsReal, { WaitForChild = function()
		return shared
	end, FindFirstChild = function(_, name)
		return if name == "LifeSim" then shared else nil
	end }),
	RunService = { Heartbeat = { Connect = function(_, fn)
		heartbeat = fn
		return { Disconnect = function() end }
	end }, RenderStepped = signal, IsStudio = function()
		return false
	end },
	InsertService = {},
	TextService = {},
	Workspace = serviceProxy(wsReal, { Raycast = function()
		return nil
	end, GetServerTimeNow = function()
		return os.clock()
	end, GetPartBoundsInRadius = function()
		return {}
	end, GetPartBoundsInBox = function()
		return {}
	end }),
}
Loader.globals.game = { GetService = function(_, name)
	return services[name] or {}
end }
Loader.globals.workspace = services.Workspace
Loader.globals.RaycastParams = { new = function()
	return {}
end }
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Live = Loader.require(server.HunterLive)
local life: any = newLife(77)
life.form, life.age, life.flags, life.traits, life.gear, life.money = "hunter_s", 30, { class_fighter = true }, {}, {}, 0
life.stats = { strength = 200, agility = 260, intelligence = 100, vitality = 300, willpower = 100, charisma = 60, luck = 12 }
local session = { openingFinished = true, profile = { Data = { life = life } }, player = serverPlayer }
local buyerLife: any = newLife(78)
buyerLife.gear, buyerLife.stash, buyerLife.money = {}, {}, 0
local buyerSession = { openingFinished = true, profile = { Data = { life = buyerLife } }, player = buyerPlayer }
local pushed = {}
local S = {
	Content = pack, sim = sim, Engine = Engine, Config = Config, handlers = {},
	sessions = { [serverPlayer] = session, [buyerPlayer] = buyerSession },
	pushTo = function(p, payload)
		table.insert(pushed, { player = p, payload = payload })
	end,
	lifeResponse = function()
		return { ok = true }
	end,
}
local okInstall, errInstall = pcall(Live.install, S)
check(okInstall and serverLog.onServer ~= nil and heartbeat ~= nil and S.HunterLive and S.HunterLive.buffs ~= nil, "the live server installs, with its weapon buffs", errInstall)
do
	local Arena = Loader.require(server.HunterLive.Arena)
	check(Arena.PROC == WeaponBuffs.PVP.share and Arena.PROC_CAP == WeaponBuffs.PVP.cap and Arena.PROC_CAP < Arena.CAP, "in a duel a proc lands at half its weight, never more than 6% of the other Hunter's Health (Arena.PROC, Arena.PROC_CAP)")
end
if okInstall and serverLog.onServer and S.HunterLive and S.HunterLive.buffs then
	local B = S.HunterLive.buffs
	local Npcs = Loader.require(server.HunterLive.Npcs)
	local ALLOWED = { fx = true, kind = true, element = true, at = true, from = true, to = true, rank = true, player = true, combo = true }
	local COMBOS = { aerial = true, shatter = true, spread = true }
	local function v3(t: any): boolean
		return type(t) == "table" and #t == 3 and type(t[1]) == "number" and type(t[2]) == "number" and type(t[3]) == "number"
	end
	-- a proc event, exactly: { fx = "proc", kind, element?, at | from + to, rank = 1..6, player? }
	local function shapeOf(d: any): string?
		if not PROC_SET[d.kind] then
			return "kind " .. tostring(d.kind)
		end
		if d.element ~= nil and (type(d.element) ~= "string" or d.element == "none") then
			return "element " .. tostring(d.element)
		end
		if type(d.rank) ~= "number" or d.rank < 1 or d.rank > 6 or d.rank % 1 ~= 0 then
			return "rank " .. tostring(d.rank)
		end
		if d.player ~= nil and type(d.player) ~= "number" then
			return "player"
		end
		local hasAt, hasLine = d.at ~= nil, d.from ~= nil or d.to ~= nil
		if hasAt == hasLine then
			return "needs at, or from and to"
		end
		if (hasAt and not v3(d.at)) or (hasLine and not (v3(d.from) and v3(d.to))) then
			return "a point isn't { x, y, z }"
		end
		for k in d do
			if not ALLOWED[k] then
				return "an extra field " .. tostring(k)
			end
		end
		if d.combo ~= nil and not COMBOS[d.combo] then
			return "combo " .. tostring(d.combo)
		end
		return nil
	end
	local allProcs = {}
	local function procsSince(n0: number): { any }
		local out = {}
		for k = n0 + 1, #serverLog.all do
			local d = serverLog.all[k]
			if d.fx == "proc" then
				table.insert(out, d)
				table.insert(allProcs, d)
			end
		end
		return out
	end
	local xpNow = 0
	local function walk(gear: string?)
		life.gear = { weapon = gear }
		life.flags = life.flags or {}
		life.flags.licensed = true -- (nobody walks out as a Hunter without one)
		for _, k in { "strength", "agility", "intelligence", "vitality", "charisma", "luck" } do
			life.stats[k] = math.max(life.stats[k] or 0, 400) -- (a weapon's effect sleeps in hands too weak for it)
		end
		session.profile.Data.hlProg = session.profile.Data.hlProg or {}
		session.profile.Data.hlProg.xp = xpNow
		local okWalk, res = pcall(S.handlers.hwWalk, serverPlayer, session, { on = true })
		local ch = serverPlayer.Character
		if not ch then
			print("  (rig) nobody walks: " .. tostring(okWalk) .. " " .. tostring(if type(res) == "table" then res.error or res.toast else res))
		end
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.HipHeight = 0
		end
		if ch then
			ch:PivotTo(roblox.CFrame.new(0, 3, 0))
		end
		return ch, hum
	end
	local function spawnAt(x: number, z: number, health: number?): any
		local m = Npcs.spawnMonster(4, roblox.Vector3.new(x, 0, z), 1, nil, false)
		m.boss, m.elite, m.armor = nil, nil, nil
		m.hum.MaxHealth = 1e6
		m.hum.Health = (health or 1) * 1e6
		m.model:PivotTo(roblox.CFrame.new(x, 4 * m.def.size + 1, z))
		return m
	end
	-- the target in front of the Hunter, and a bystander a blow can't reach (beside and behind)
	-- that only a proc can
	local function foes(health: number?): (any, any)
		for _, m in table.clone(Npcs.monsters) do
			Npcs.removeMonster(m)
		end
		return spawnAt(0, -5, health), spawnAt(3, 1)
	end
	-- the first buffed weapon of a kind: a named one at ★, or a masterwork at ★★★
	local function gearFor(kind: string): (string?, any)
		for _, w in Weapons.list do
			if w.buff and w.buff.kind == kind and not w.unique then
				return Weapons.gearId(w.id, 1), w.buff
			end
		end
		for f, b in masterworks do
			if b.kind == kind then
				for _, w in Weapons.list do
					if w.family == f and not w.buff then
						return Weapons.gearId(w.id, 3), b
					end
				end
			end
		end
		return nil, nil
	end
	local plainGear = "w_frostbite_saber_2"
	check(Weapons.buffFor(plainGear) == nil, "(the plain weapon these tests compare with has no buff)")

	-- every proc kind, from a weapon that has it, in a real fight
	local CASES = {
		{ kind = "nova", proc = "burst", reaches = true },
		{ kind = "chain", proc = "chain", reaches = true },
		{ kind = "mark", proc = "burst", also = "mark", reaches = true },
		{ kind = "lifesteal", proc = "heal" },
		{ kind = "echo", proc = "echo" },
		{ kind = "execute", proc = "execute", health = 0.1 },
		{ kind = "finisher", proc = "slash", reaches = true },
	}
	for _, case in CASES do
		local gear, buff = gearFor(case.kind)
		if not gear then
			check(false, "a weapon carries a " .. case.kind .. " buff")
			continue
		end
		local ch, hum = walk(gear)
		local m, by = foes(case.health)
		hum.Health = hum.MaxHealth * 0.5
		local hp0, by0, m0 = hum.Health, by.hum.Health, m.hum.Health
		local n0 = #serverLog.all
		fakeNow += 30
		for _ = 1, 24 do
			ch:PivotTo(roblox.CFrame.new(0, 3, 0))
			pcall(serverLog.onServer, serverPlayer, "attack")
			flush()
			fakeNow += 0.7
		end
		local ps = procsSince(n0)
		local kinds, badShape, mine = {}, nil, true
		for _, d in ps do
			kinds[d.kind] = (kinds[d.kind] or 0) + 1
			badShape = badShape or shapeOf(d)
			if d.player ~= serverPlayer.UserId then
				mine = false
			end
		end
		local effect = if case.kind == "lifesteal" then hum.Health > hp0 elseif case.reaches then by.hum.Health < by0 else m.hum.Health < m0
		local others = 0
		for k, n in kinds do
			if k ~= case.proc and k ~= case.also then
				others += n
			end
		end
		check(
			(kinds[case.proc] or 0) > 0 and (case.also == nil or (kinds[case.also] or 0) > 0) and others == 0 and badShape == nil and mine and effect,
			string.format("%s (%s, %s): in a live fight it goes off as \"%s\"%s, and it lands (%d procs in 24 blows)", buff.name, case.kind, gear, case.proc, if case.also then " and \"" .. case.also .. "\"" else "", #ps),
			badShape or (if not effect then "no effect" else nil)
		)
	end
	-- the cap holds in the live fight too: never more than three procs in any second
	do
		local times = {}
		local gear = gearFor("nova")
		local ch, _hum = walk(gear)
		foes()
		local n0 = #serverLog.all
		fakeNow += 30
		local stamps = {}
		for _ = 1, 40 do
			ch:PivotTo(roblox.CFrame.new(0, 3, 0))
			local before = #serverLog.all
			pcall(serverLog.onServer, serverPlayer, "attack")
			flush()
			for k = before + 1, #serverLog.all do
				if serverLog.all[k].fx == "proc" then
					table.insert(stamps, fakeNow)
				end
			end
			fakeNow += 0.37
		end
		local worst = 0
		for i, t in stamps do
			local n = 0
			for j = i, #stamps do
				if stamps[j] - t < WeaponBuffs.CAP.window then
					n += 1
				end
			end
			worst = math.max(worst, n)
		end
		local _ = times
		local _ = procsSince(n0)
		check(#stamps > 0 and worst <= WeaponBuffs.CAP.perWindow, string.format("forty quick blows: %d procs, never more than %d in a second", #stamps, worst))
	end
	-- a plain weapon sets off nothing
	do
		local ch = walk(plainGear)
		foes()
		local n0 = #serverLog.all
		fakeNow += 30
		for _ = 1, 12 do
			ch:PivotTo(roblox.CFrame.new(0, 3, 0))
			pcall(serverLog.onServer, serverPlayer, "attack")
			flush()
			fakeNow += 0.7
		end
		check(#procsSince(n0) == 0, "a weapon without a buff sets off no procs")
	end
	-- a blow's "dmg" event names the monster struck (its model carries the same MonsterId) and
	-- the blow's element, and a proc's damage carries the weapon's element too
	do
		local ch = walk("w_starfall_edge_1")
		local m = foes()
		local n0 = #serverLog.all
		fakeNow += 30
		for _ = 1, 3 do
			ch:PivotTo(roblox.CFrame.new(0, 3, 0))
			pcall(serverLog.onServer, serverPlayer, "attack")
			flush()
			fakeNow += 0.7
		end
		local onTarget, wrong = 0, 0
		for k = n0 + 1, #serverLog.all do
			local d = serverLog.all[k]
			if d.fx == "dmg" and d.kind == "monster" then
				if d.element == "holy" and type(d.targetId) == "number" then
					if d.targetId == m.model:GetAttribute("MonsterId") then
						onTarget += 1
					end
				else
					wrong += 1
				end
			end
		end
		check(onTarget >= 3 and wrong == 0, string.format("a blow's dmg event carries its element and the struck monster's id (%d on the target, %d without)", onTarget, wrong))
	end

	-- a ward: a perfect dodge raises a shield
	do
		local gear, buff = gearFor("ward")
		local d = WeaponBuffs.def(buff)
		local _ch, hum = walk(gear)
		local m = foes()
		fakeNow += 30
		hum.Health = hum.MaxHealth
		local d0 = B.strikePlayer(m, serverPlayer, 40)
		hum.Health = hum.MaxHealth
		fakeNow += 3
		pcall(serverLog.onServer, serverPlayer, "dodge", {})
		local n0 = #serverLog.all
		local dodged = B.strikePlayer(m, serverPlayer, 40)
		local ps = procsSince(n0)
		fakeNow += 0.6
		local d1 = B.strikePlayer(m, serverPlayer, 40)
		hum.Health = hum.MaxHealth
		-- again within the cooldown: no shield
		fakeNow += 4
		pcall(serverLog.onServer, serverPlayer, "dodge", {})
		local n1 = #serverLog.all
		B.strikePlayer(m, serverPlayer, 40)
		local again = procsSince(n1)
		check(
			d0 > 0 and dodged == 0 and #ps == 1 and ps[1].kind == "shield" and shapeOf(ps[1]) == nil and math.abs(d1 / d0 - (1 - d.guard)) < 0.03 and #again == 0,
			string.format("%s (ward): a blow slipped in a dodge raises a shield; the next blow lands at %d%% (%.1f of %.1f); not again until its cooldown", buff.name, math.floor((1 - d.guard) * 100 + 0.5), d1, d0)
		)
		-- (a respawn's grace isn't a dodge: nothing)
		local w = nil
		local _ = w
	end

	-- passives, against the same weapon without its buff (the buff taken off for a moment)
	local function without(gear: string, fn: () -> any): any
		local base = Weapons.parse(gear)
		local w = Weapons.byId[base]
		local fam = Weapons.FAMILIES[w.family]
		local own, mw = w.buff, fam.buff
		w.buff, fam.buff = nil, nil
		local ok, res = pcall(fn)
		w.buff, fam.buff = own, mw
		assert(ok, res)
		return res
	end
	-- (the plain blow: a crit is twice that or more, so the least of a few is one without)
	local function least(fn: () -> number): number
		local n = math.huge
		for _ = 1, 7 do
			n = math.min(n, fn())
		end
		return n
	end
	local function firstBlow(gear: string, selfShare: number): number
		local ch, hum = walk(gear)
		local m = foes()
		hum.Health = hum.MaxHealth * selfShare
		fakeNow += 30
		ch:PivotTo(roblox.CFrame.new(0, 3, 0))
		local h0 = m.hum.Health
		noCrit = true
		pcall(serverLog.onServer, serverPlayer, "attack")
		noCrit = false
		flush()
		return h0 - m.hum.Health
	end
	do
		local gear, buff = gearFor("fury")
		local d = WeaponBuffs.def(buff)
		local function blowAt(share: number): number
			return least(function()
				return firstBlow(gear :: string, share)
			end)
		end
		local low, full = blowAt(0.2), blowAt(1)
		local bare = without(gear :: string, function()
			return blowAt(0.2) / blowAt(1)
		end)
		check(math.abs(low / full - (1 + d.dmg)) < 0.03 and math.abs(bare - 1) < 0.03, string.format("%s (fury): under %d%% Health the blows land %d%% harder (%.0f against %.0f)", buff.name, math.floor(d.below * 100 + 0.5), math.floor(d.dmg * 100 + 0.5), low, full))
	end
	do
		local gear, buff = gearFor("haste")
		local d = WeaponBuffs.def(buff)
		-- (what a blow's wait is multiplied by, as the server writes it on the character with each blow)
		local function waits(): number
			local ch = walk(gear)
			foes()
			fakeNow += 30
			ch:PivotTo(roblox.CFrame.new(0, 3, 0))
			pcall(serverLog.onServer, serverPlayer, "attack")
			flush()
			return ch:GetAttribute("AttackHaste") or 9
		end
		local fast = waits()
		local slow = without(gear :: string, waits)
		check(math.abs(fast / slow - (1 - d.haste)) < 0.02, string.format("%s (haste): a blow follows %d%% sooner than the same weapon's without it (x%.2f against x%.2f)", buff.name, math.floor(d.haste * 100 + 0.5), fast, slow))
	end
	do
		local gear, buff = gearFor("mana")
		local d = WeaponBuffs.def(buff)
		local function regen(): number
			local ch = walk(gear)
			fakeNow += 30
			heartbeat(1.2) -- (the pool is told to the screen as it comes back)
			return ch and ch:GetAttribute("ManaRegen") or 0
		end
		local r1 = regen()
		local r0 = without(gear :: string, regen)
		check(r0 > 0 and r1 / r0 > 1.12 and r1 / r0 <= 1 + d.manaRegen + 0.01, string.format("%s (mana): MP comes back faster, by its %d%% added to whatever else brings it (%.1f against %.1f a second)", buff.name, math.floor(d.manaRegen * 100 + 0.5), r1, r0))
	end

	-- ── combos between moves, and class roles ──
	local allSkills = {}
	for id, def in pack.traits do
		if type(def) == "table" and def.category == "skill" then
			table.insert(allSkills, id)
		end
	end
	local traits0 = life.traits
	life.traits = allSkills
	-- (family: the weapon in their hand, when they hold one: an art's moves need its own weapon)
	local function find(class: string, pred: (any) -> boolean, notSlot: string?, family: string?): any
		for _, ab in Abilities.forClass(class) do
			if ab.family == nil and ab.slot ~= notSlot and pred(ab) then
				local set = {}
				for _, id in allSkills do
					set[id] = true
				end
				if Abilities.usable(ab, class, set, 6, family) then
					return ab
				end
			end
		end
		return nil
	end
	local function cast(ab: any, quick: boolean?): number
		session.profile.Data.hlBar = { [ab.slot] = ab.id }
		local n0 = #serverLog.all
		pcall(serverLog.onServer, serverPlayer, "skill", { slot = ab.slot, aim = { 0, 3, -9 } })
		flush()
		-- (a move is played out: its wind-up, then its blows one after another)
		for _ = 1, if quick then 1 else 8 + math.ceil((ab.cast or 0) * 10) do
			fakeNow += 0.1
			heartbeat(0.1)
			flush()
		end
		return n0
	end
	-- (combo: a combo between moves says which, for client/AbilitySfx)
	local function procFrom(n0: number, kind: string, element: string?, combo: string?): boolean
		for _, d in procsSince(n0) do
			if d.kind == kind and (element == nil or d.element == element) and d.combo == combo and shapeOf(d) == nil then
				return true
			end
		end
		return false
	end
	local DIRECT = { projectile = true, strike = true, chain = true, beam = true, aoe = true }
	-- (every slot open: they open by level, the last at 12)
	xpNow = Loader.require(shared.Hunter.Progression).totalFor(20)
	-- frozen, then lightning: the ice shatters
	do
		life.flags = { class_mage = true }
		fakeNow += 60
		walk(plainGear)
		local m = spawnAt(0, -9)
		for _, o in table.clone(Npcs.monsters) do
			if o ~= m then
				Npcs.removeMonster(o)
			end
		end
		local frost = find("mage", function(ab)
			return ab.element == "frost" and (ab.slow ~= nil or ab.stun ~= nil) and (ab.kind == "aoe" or ab.kind == "beam") and ab.mult > 0
		end)
		local bolt = frost and find("mage", function(ab)
			return ab.element == "lightning" and ab.mult > 0 and DIRECT[ab.kind] == true and ab.center ~= "aim"
		end, frost.slot)
		if frost and bolt then
			cast(frost)
			local frozen = (m.frozenUntil or 0) > fakeNow
			fakeNow += (frost.cast or 0) + 0.3
			local h0 = m.hum.Health
			local n0 = cast(bolt)
			check(frozen and procFrom(n0, "burst", "frost", "shatter") and m.hum.Health < h0 and (m.frozenUntil or 0) <= fakeNow, string.format("frozen + lightning: %s leaves it frozen, %s shatters the ice", frost.name, bolt.name))
		else
			check(false, "a Mage has a frost move that holds and a lightning move to shatter it", tostring(frost and frost.id))
		end
	end
	-- burning, then wind: the fire spreads
	do
		fakeNow += 60
		walk(plainGear)
		for _, o in table.clone(Npcs.monsters) do
			Npcs.removeMonster(o)
		end
		local m = spawnAt(0, -9)
		local other = spawnAt(9, -9)
		local fire = find("mage", function(ab)
			return ab.element == "fire" and ab.burn ~= nil and ab.kind == "beam"
		end)
		local gust = fire and find("mage", function(ab)
			return ab.element == "wind" and ab.mult > 0 and DIRECT[ab.kind] == true and not ab.burn and not ab.delay
		end, fire.slot)
		if fire and gust then
			cast(fire)
			local burning = m.burning ~= nil and m.burning.untilT > fakeNow and other.burning == nil
			fakeNow += (fire.cast or 0) + 0.3
			local n0 = cast(gust)
			check(burning and procFrom(n0, "chain", "fire", "spread") and other.burning ~= nil and other.burning.untilT > fakeNow, string.format("burning + wind: %s sets one alight, %s fans it to the one beside it", fire.name, gust.name))
		else
			check(false, "a Mage has a fire move that burns and a wind move to fan it", tostring(fire and fire.id))
		end
	end
	-- a launcher, then an aerial finisher
	do
		life.flags = { class_fighter = true }
		fakeNow += 60
		walk(plainGear)
		for _, o in table.clone(Npcs.monsters) do
			Npcs.removeMonster(o)
		end
		local m = spawnAt(0, -7)
		-- (moves belong to weapons: the first weapon a Fighter can both throw up and finish with)
		local launcher, aerial = nil, nil
		local ids = {}
		for id, w in Weapons.byId do
			if not w.unique and not w.buff and Weapons.buffFor("w_" .. id .. "_2") == nil then
				table.insert(ids, id)
			end
		end
		table.sort(ids)
		local tried = {}
		for _, id in ids do
			local family = Weapons.byId[id].family
			if not tried[family] then
				tried[family] = true
				local a = find("fighter", function(ab)
					return ab.launch == true and ab.mult > 0 and ab.kind == "aoe"
				end, nil, family)
				local b = a and find("fighter", function(ab)
					return ab.aerial == true and ab.mult > 0 and ab.kind ~= "buff"
				end, a.slot, family)
				if a and b then
					launcher, aerial = a, b
					walk("w_" .. id .. "_2")
					break
				end
			end
		end
		if launcher and aerial then
			cast(launcher, true) -- (up it goes, and after it at once)
			local up = (m.airUntil or 0) > fakeNow
			fakeNow += (launcher.cast or 0) + 0.2
			local n0 = cast(aerial)
			check(up and procFrom(n0, "slash", nil, "aerial"), string.format("a launcher, then an aerial finisher: %s throws it up, %s lands harder on it", launcher.name, aerial.name))
		else
			check(false, "a Fighter has a launcher and an aerial finisher", tostring(launcher and launcher.id))
		end
	end
	-- one cast at a time
	do
		life.flags = { class_mage = true }
		fakeNow += 60
		walk(plainGear)
		foes()
		local slow = find("mage", function(ab)
			return ab.cast > 0.5 and ab.mult > 0
		end)
		local quick = slow and find("mage", function(ab)
			return ab.cast == 0 and ab.mult > 0
		end, slow.slot)
		if slow and quick then
			session.profile.Data.hlBar = { [slow.slot] = slow.id, [quick.slot] = quick.id }
			local nCast = #serverLog.all
			pcall(serverLog.onServer, serverPlayer, "skill", { slot = slow.slot, aim = { 0, 3, -9 } })
			local gathering = nil
			for k = nCast + 1, #serverLog.all do
				local d = serverLog.all[k]
				if d.fx == "abilityCast" and d.ability == slow.id then
					gathering = d
				end
			end
			check(gathering ~= nil and gathering.slot == slow.slot, "a cast that gathers says which slot it's from (abilityCast.slot " .. tostring(gathering and gathering.slot) .. ")")
			fakeNow += 0.2
			local n0 = #serverLog.all
			pcall(serverLog.onServer, serverPlayer, "skill", { slot = quick.slot, aim = { 0, 3, -9 } })
			flush()
			local during = false
			for k = n0 + 1, #serverLog.all do
				local d = serverLog.all[k]
				if (d.fx == "ability" or d.fx == "abilityCast") and d.ability == quick.id then
					during = true
				end
			end
			fakeNow += slow.cast
			local n1 = #serverLog.all
			pcall(serverLog.onServer, serverPlayer, "skill", { slot = quick.slot, aim = { 0, 3, -9 } })
			flush()
			local after = false
			for k = n1 + 1, #serverLog.all do
				local d = serverLog.all[k]
				if d.fx == "ability" and d.ability == quick.id then
					after = true
				end
			end
			check(not during and after, string.format("one cast at a time: %s can't go off while %s is gathering, and can once it's cast", quick.name, slow.name))
		else
			check(false, "a Mage has a slow cast and a quick one")
		end
	end
	life.traits = traits0
	-- class roles: a Tanker turns a blow its guard was raised for a moment late; a Fighter only blocks it
	do
		local function guardAt(class: string, late: number): (number, boolean)
			life.flags = { ["class_" .. class] = true }
			fakeNow += 30
			local _ch, hum = walk(plainGear)
			local m = foes()
			hum.Health = hum.MaxHealth
			pcall(serverLog.onServer, serverPlayer, "block", { on = true })
			fakeNow += late
			local n0 = #serverLog.all
			local took = B.strikePlayer(m, serverPlayer, 40)
			local parried = false
			for k = n0 + 1, #serverLog.all do
				if serverLog.all[k].fx == "parry" then
					parried = true
				end
			end
			pcall(serverLog.onServer, serverPlayer, "block", { on = false })
			return took, parried
		end
		local late = (B.ROLE.tankerParry + 0.28) / 2
		local tTook, tParry = guardAt("tanker", late)
		local fTook, fParry = guardAt("fighter", late)
		local tBlock = guardAt("tanker", 1)
		local fBlock = guardAt("fighter", 1)
		check(tParry and tTook == 0 and not fParry and fTook > 0 and tBlock < fBlock, string.format("a Tanker's guard: turns a blow %.2fs after it's raised (a Fighter's only blocks it), and lets less through (%.1f against %.1f)", late, tBlock, fBlock))
	end
	-- an Assassin's blow from behind lands harder
	do
		life.flags = { class_assassin = true }
		local function blowFacing(faceHunter: boolean): number
			local ch = walk(plainGear)
			local m = foes()
			local mp = m.model.PrimaryPart.Position
			-- (it looks down -Z, away from the Hunter, unless it's turned round to face them)
			m.model:PivotTo(roblox.CFrame.new(mp) * (if faceHunter then roblox.CFrame.Angles(0, math.pi, 0) else roblox.CFrame.new()))
			fakeNow += 30
			ch:PivotTo(roblox.CFrame.new(0, 3, 0))
			local h0 = m.hum.Health
			noCrit = true
			pcall(serverLog.onServer, serverPlayer, "attack")
			noCrit = false
			flush()
			return h0 - m.hum.Health
		end
		local back = least(function()
			return blowFacing(false)
		end)
		local front = least(function()
			return blowFacing(true)
		end)
		check(front > 0 and math.abs(back / front - B.ROLE.backstab) < 0.02, string.format("an Assassin's blow from behind lands %d%% harder (%.0f against %.0f)", math.floor((B.ROLE.backstab - 1) * 100 + 0.5), back, front))
	end
	xpNow = 0
	life.flags = { class_fighter = true }
	-- the weapon arts need their weapon in hand, on the server
	do
		walk(plainGear)
		local art = nil
		for _, ab in Abilities.list do
			if ab.family == "axe" then
				art = ab
				break
			end
		end
		local res = art and S.handlers.hwSkillBar(serverPlayer, session, { slot = art.slot, id = art.id })
		check(B.familyOf(life) == "sword" and art and res and res.ok == false and string.find(tostring(res.error), "Equip", 1, true) ~= nil, "an axe's art can't go in the bar with a sword in hand: it says to equip one (" .. tostring(res and res.error) .. ")")
		-- SWAPPING WEAPONS MID-WALK: the bar follows the weapon in hand (the server checks each second)
		local axe = nil
		local okW, Wp = pcall(Loader.require, shared.Hunter.Weapons)
		for _, w in (okW and Wp.list) or {} do
			if w.family == "axe" and not w.unique then
				axe = "w_" .. w.id .. "_2"
				break
			end
		end
		local function barsSince(n0: number): { any }
			local out = {}
			for k = n0 + 1, #serverLog.one do
				local d = serverLog.one[k]
				if type(d) == "table" and type(d.bar) == "table" then
					table.insert(out, d.bar)
				end
			end
			return out
		end
		local ch = serverPlayer.Character
		for _ = 1, 3 do -- (just out of the door: what they carry is still being told)
			fakeNow += 1.2
			heartbeat(1.2)
		end
		local n0 = #serverLog.one
		fakeNow += 1.2
		heartbeat(1.2)
		check(#barsSince(n0) == 0, "while nothing changes, the bar isn't sent again")
		life.gear.weapon = axe
		local n1 = #serverLog.one
		fakeNow += 1.2
		heartbeat(1.2)
		local sent = barsSince(n1)
		local view = sent[#sent]
		local unlockedArt = false
		for _, id in (view and view.unlocked) or {} do
			if art and id == art.id then
				unlockedArt = true
			end
		end
		if #sent ~= 1 or not unlockedArt then
			print("  (rig) bars sent " .. #sent .. ", " .. tostring(art and art.id) .. ": " .. tostring(view and art and view.locked[art.id]))
		end
		check(axe ~= nil and #sent == 1 and view and not (view.locked and art and view.locked[art.id]) and unlockedArt, "an axe swapped in mid-walk: within a second the HUD is sent the bar again, the axe's art unlocked (" .. tostring(axe) .. ")")
		check(ch and ch.Parent and ch:GetAttribute("WeaponFamily") == "axe", "and the axe is in the Hunter's hands", ch and ch:GetAttribute("WeaponFamily"))
		local res2 = art and S.handlers.hwSkillBar(serverPlayer, session, { slot = art.slot, id = art.id })
		check(res2 and res2.ok == true and ch:GetAttribute("AbilityId" .. art.slot) == art.id, "its art goes in the bar now, and the character's slot says so")
		-- and back: the sword's bar again, the axe's art gone from it
		life.gear.weapon = plainGear
		local n2 = #serverLog.one
		fakeNow += 1.2
		heartbeat(1.2)
		local back = barsSince(n2)
		local bv = back[#back]
		check(#back == 1 and bv and bv.slots[art.slot] ~= art.id and ch:GetAttribute("AbilityId" .. art.slot) ~= art.id and ch:GetAttribute("WeaponFamily") == "sword", "swapped back to the sword: the bar drops the axe's art again, on the HUD and on the character")
	end
	-- WHERE A CLICK GOES: a blow goes toward the player's aim, and with nothing in front of
	-- them it turns to a foe within reach (a Roblox character faces the way it walks, not the
	-- way the mouse points, and blows went at nothing)
	do
		local function one(x: number, z: number): any
			for _, m in table.clone(Npcs.monsters) do
				Npcs.removeMonster(m)
			end
			return spawnAt(x, z)
		end
		local ch = walk(plainGear)
		-- (facing -Z: a monster beside, none in front)
		local side = one(6, 0)
		local h0 = side.hum.Health
		fakeNow += 30
		ch:PivotTo(roblox.CFrame.new(0, 3, 0))
		pcall(serverLog.onServer, serverPlayer, "attack")
		flush()
		check(side.hum.Health < h0, "a click with a monster beside you (none in front) lands on it", side.hum.Health)
		-- (one behind, the mouse on it)
		local back = one(0, 6)
		local b0 = back.hum.Health
		fakeNow += 2
		ch:PivotTo(roblox.CFrame.new(0, 3, 0))
		pcall(serverLog.onServer, serverPlayer, "attack", { aim = { 0, 3, 6 } })
		flush()
		check(back.hum.Health < b0, "a click on a monster behind you lands on it", back.hum.Health)
		-- (one out of reach is still out of reach)
		local far = one(0, 30)
		local f0 = far.hum.Health
		fakeNow += 2
		ch:PivotTo(roblox.CFrame.new(0, 3, 0))
		pcall(serverLog.onServer, serverPlayer, "attack", { aim = { 0, 3, 30 } })
		flush()
		check(far.hum.Health == f0, "one well out of reach isn't hit (a blow still has its reach)")
		for _, m in table.clone(Npcs.monsters) do
			Npcs.removeMonster(m)
		end
	end
	-- every proc the fights above sent had the event's exact shape
	local bad = nil
	for _, d in allProcs do
		bad = bad or shapeOf(d)
	end
	check(#allProcs > 0 and bad == nil, string.format("every proc event (%d) is { fx = \"proc\", kind, element?, at | from + to, rank, player, combo? }", #allProcs), bad)
	pcall(S.handlers.hwWalk, serverPlayer, session, { on = false })
end

if fails > 0 then
	print(string.format("\nbuffs_check: %d failed", fails))
	process.exit(1)
end
print("\nbuffs_check: all held")
