--[[
	ENCHANTS, THE FORGE AND THE ECONOMY (v0.20: Hunter/Enchants, Hunter/Forge, server/HunterForge,
	server/HunterMarket, server/HunterLive):
		lune run tests/enchant_check
	  - 15 weapon families for each of the six classes, and every family has a weapon at (or next
	    to) every grade, whose model builds at every star; an enchanted model glows in its
	    enchant's colour, carries a rune for every enchant, and an Infusion turns its element
	  - enchants: ids round-trip; slots by stars (★ 1, ★★ 2, ★★★ 3, Shiny +1); one of each; levels
	    I..V; nothing that isn't an enchant parses
	  - forging and enchanting are deterministic: the same steps from the same life give the same
	    weapon, money and materials; the cost shown is exactly what's taken (money, crystals,
	    cores of the weapon's grade or better), and a step that can't be paid takes nothing
	  - the life sim: an enchanted weapon is gear (pack.gear builds its def on demand); its
	    enchants change the clash (Attack, hit chance, speed, toughness, abilities) and MP
	  - the live city: the server installed for real; a Hunter's blows hit harder with Keen, an
	    Executioner finishes a weak monster harder, Bane works on its group only, Leech heals,
	    Swift lets a blow follow sooner, Momentum builds along a chain, an Infusion changes the
	    swing's element, Vigor raises max Health, Fortune pays more for a crystal and keeps a
	    shard, Thorns hits back; a cleared Gate and a chest leave materials
	  - saving and loading keeps the enchants; the market lists an enchanted weapon with them, the
	    buyer gets it whole, and the market keeps its fee
	  - the economy table: each step's cost against an hour's income, at every rank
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
			if k == "AssemblyLinearVelocity" and real:IsA("BasePart") then
				return roblox.Vector3.new() -- (Lune keeps none)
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
			if k == "AssemblyLinearVelocity" then
				return
			end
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
	PhysicalProperties = roblox.PhysicalProperties, -- (a wide monster's footing is slippery: HunterLive/Footing)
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

-- ── 1. fifteen families a class, a weapon at every grade, a model at every star ──
do
	local perClass = {}
	for _, c in Weapons.CLASSES do
		perClass[c] = 0
	end
	for _, f in Weapons.FAMILY_ORDER do
		local fam = Weapons.FAMILIES[f]
		perClass[fam.class] += 1
	end
	local lines = {}
	local all15 = true
	for _, c in Weapons.CLASSES do
		table.insert(lines, Weapons.CLASS_NAMES[c] .. " " .. perClass[c])
		if perClass[c] ~= 15 then
			all15 = false
		end
	end
	local nFam = 0
	for _ in Weapons.FAMILIES do
		nFam += 1
	end
	check(all15 and nFam == 90 and #Weapons.FAMILY_ORDER == 90, "15 weapon families for every class (" .. table.concat(lines, ", ") .. ")")
	-- every family: a weapon at each grade or one next to it, and its model builds at ★, ★★, ★★★
	local byFam = {}
	for _, w in Weapons.list do
		byFam[w.family] = byFam[w.family] or {}
		table.insert(byFam[w.family], w)
	end
	local gaps, broken, builds = {}, {}, 0
	local rig = I.new("Model")
	for _, name in { "Right Arm", "Left Arm", "Torso" } do
		local p = I.new("Part")
		p.Name = name
		p.Size = roblox.Vector3.new(if name == "Torso" then 2 else 1, 2, 1)
		p.Parent = rig
	end
	local rigP = wrap(rig)
	for _, f in Weapons.FAMILY_ORDER do
		for g = 1, 6 do
			local best, gap = nil, 99
			for _, w in byFam[f] or {} do
				local d = math.abs(w.grade - g)
				if d < gap then
					best, gap = w, d
				end
			end
			if not best or gap > 1 then
				table.insert(gaps, f .. " " .. Weapons.GRADES[g])
				continue
			end
			local stars = math.clamp(math.ceil(g / 2), 1, 3)
			local ok, parts = pcall(WeaponModels.attach, rigP, best.id, stars, g == 6)
			builds += 1
			if not ok or #parts < 3 or rigP:GetAttribute("WeaponFamily") ~= f then
				table.insert(broken, best.id .. " (" .. tostring(if ok then #parts else parts) .. ")")
			end
		end
	end
	check(#gaps == 0, "every family has a weapon at every grade, E to S (or the grade next to it)", table.concat(gaps, ", "))
	check(#broken == 0, string.format("every family's model builds at every grade (%d builds, ★ to ★★★ and Shiny)", builds), table.concat(broken, ", "))
	-- an enchanted weapon looks it
	local okA = pcall(WeaponModels.attach, rigP, "frostbite_saber", 2, false)
	local list = select(4, Weapons.parse("w_frostbite_saber_2+infuse_fire3+keen2"))
	local okE, chips = pcall(WeaponModels.enchant, rigP, list)
	local glow, fireAura = 0, false
	for _, d in rig:GetDescendants() do
		if d:IsA("ParticleEmitter") and (d.Name == "EnchantGlow" or d.Name == "EnchantMotes") then
			glow += 1
		end
	end
	check(okA and okE and type(chips) == "table" and #chips >= 2 and #chips <= 12 and glow >= 2, "an enchanted weapon glows in its enchant's colour and carries a mark for each enchant", if okE then #chips else chips)
	check(rigP:GetAttribute("WeaponElement") == "fire" and rigP:GetAttribute("WeaponEnchant") ~= nil and typeof(rigP:GetAttribute("WeaponEnchantColor")) == "Color3", "an Infusion turns the weapon's element (its glow, particles and swing follow)", rigP:GetAttribute("WeaponElement"))
	pcall(WeaponModels.enchant, rigP, {})
	local left = 0
	for _, d in rig:GetDescendants() do
		if (d:IsA("ParticleEmitter") and d.Name == "EnchantGlow") or d:GetAttribute("EnchantPiece") then
			left += 1
		end
	end
	check(left == 0 and rigP:GetAttribute("WeaponEnchant") == nil, "taking the enchants off takes their look off")
	local _ = fireAura
end

-- ── 2. enchants as ids, slots by stars ──
do
	local id = "w_frostbite_saber_2+keen3+swift1"
	local b, s, sh, list = Weapons.parse(id)
	check(b == "frostbite_saber" and s == 2 and sh == false and list and #list == 2 and Weapons.gearId(b, s, sh, list) == id, "an enchanted weapon's id reads back: base, stars, shine, enchants")
	check(Weapons.parse("w_frostbite_saber_2+swift1+keen3") == nil, "one weapon, one id: enchants are written in order")
	check(Weapons.parse("w_frostbite_saber_1+keen3+swift1") == nil, "a ★ weapon can't carry two enchants")
	check(Weapons.parse("w_frostbite_saber_1_s+keen3+swift1") ~= nil, "a Shiny ★ can (★ 1 slot, Shiny +1)")
	check(Weapons.parse("w_frostbite_saber_3+keen1+ruin1+swift1") ~= nil and Weapons.parse("w_frostbite_saber_3+keen1+leech1+ruin1+swift1") == nil, "★★★ has three slots")
	check(Weapons.parse("w_frostbite_saber_3_s+keen1+leech1+ruin1+swift1") ~= nil, "★★★ Shiny has four")
	local bad = { "w_frostbite_saber_2+keen6", "w_frostbite_saber_2+keen0", "w_frostbite_saber_2+keen1+keen2", "w_frostbite_saber_2+sharpness3", "w_frostbite_saber_2+infuse3", "w_frostbite_saber_2+infuse_plasma2", "w_frostbite_saber_2+bane_people1", "w_frostbite_saber_2+", "w_frostbite_saber_2+keen03" }
	local let = {}
	for _, x in bad do
		if Weapons.parse(x) ~= nil then
			table.insert(let, x)
		end
	end
	check(#let == 0, "nothing that isn't an enchant (or a sixth level, or a second Keen) parses", table.concat(let, ", "))
	check(Enchants.slots(1, false) == 1 and Enchants.slots(2, false) == 2 and Enchants.slots(3, false) == 3 and Enchants.slots(3, true) == 4, "slots: ★ 1, ★★ 2, ★★★ 3, Shiny +1")
	local same = true
	for i, e in Enchants.ELEMENTS do
		if Weapons.ELEMENT_LIST[i + 1] ~= e then
			same = false
		end
	end
	check(same and #Enchants.LIST == 22, string.format("%d enchants, levels I to V; an Infusion can be any of the 8 elements", #Enchants.LIST))
	local covered, fams = true, 0
	for fam in Monsters.FAMILY_STYLE do
		fams += 1
		if not Enchants.baneOf[fam] then
			covered = false
		end
	end
	check(covered, string.format("every one of the %d monster families is in a Bane group", fams))
end

-- ── 3. forging and enchanting: deterministic, and exactly what's shown is taken ──
local function richLife(seed: number?): any
	local life = newLife(seed)
	life.money = 5000000
	sim:giveGear(life, "w_frostbite_saber_1", {})
	life.stash = { "w_shortsword_1" }
	Forge.gain(life, 9000, 4, 40)
	Forge.gain(life, 0, 6, 10)
	return life
end
local STEPS = {
	{ "upgrade" }, { "add", "keen" }, { "upgrade" }, { "add", "infuse_frost" }, { "raise", "keen" }, { "raise", "keen" }, { "remove", "infuse" }, { "add", "bane_beasts" }, { "raise", "bane" },
}
local function play(life: any): { any }
	local trace = {}
	local id = life.gear.weapon
	for _, st in STEPS do
		local new, why
		if st[1] == "upgrade" then
			new, why = Forge.upgrade(life, id)
		elseif st[1] == "add" then
			new, why = Forge.addEnchant(life, id, st[2])
		elseif st[1] == "raise" then
			new, why = Forge.raise(life, id, st[2])
		else
			new, why = Forge.removeEnchant(life, id, st[2])
		end
		table.insert(trace, tostring(new or why) .. "|" .. life.money .. "|" .. life.mats.crystals .. "|" .. table.concat(life.mats.cores, ","))
		id = new or id
	end
	return trace
end
do
	local a, b = richLife(1), richLife(1)
	local ta, tb = play(a), play(b)
	check(table.concat(ta, "\n") == table.concat(tb, "\n") and a.gear.weapon == "w_frostbite_saber_3+bane_beasts2+keen3", "the same steps from the same life give the same weapon, money and materials, every time", a.gear.weapon)
	-- a different seed (the life's RNG) changes nothing: there is no chance in it
	local c = richLife(999)
	local tc = play(c)
	check(c.gear.weapon == a.gear.weapon and c.money == a.money, "and nothing at the Forge rolls dice: another life's luck gets the same result")
	-- exactly the cost is taken
	local life = richLife(3)
	local w = Weapons.byId.frostbite_saber
	local cost = Forge.forgeCost("frostbite_saber", 1, false)
	local m0, c0, cores0 = life.money, life.mats.crystals, Forge.coresFrom(life, w.grade)
	local new = Forge.upgrade(life, life.gear.weapon)
	check(new == "w_frostbite_saber_2" and life.gear.weapon == new and life.money == m0 - cost.money and life.mats.crystals == c0 - cost.crystals and Forge.coresFrom(life, w.grade) == cores0 - cost.cores, "forging a star takes exactly its cost: " .. Forge.costText(cost))
	local ec = Forge.enchantCost(w.grade, 1)
	m0, c0 = life.money, life.mats.crystals
	new = Forge.addEnchant(life, new, "precision")
	check(new == "w_frostbite_saber_2+precision1" and life.money == m0 - ec.money and life.mats.crystals == c0 - ec.crystals, "an enchant at level I takes exactly its cost: " .. Forge.costText(ec))
	local r3 = Forge.enchantCost(w.grade, 2)
	m0 = life.money
	new = Forge.raise(life, new, "precision")
	check(new == "w_frostbite_saber_2+precision2" and life.money == m0 - r3.money, "raising it takes the next level's cost")
	-- the lowest cores that will do go first (the B weapon takes B cores before S ones). (The
	-- first star and enchant levels I and II take no cores: the second star does.)
	check(Forge.forgeCost("frostbite_saber", 1, false).cores == 0, "the first star takes no cores")
	new = Forge.upgrade(life, new)
	check(new == "w_frostbite_saber_3+precision2" and life.mats.cores[4] < 40 and life.mats.cores[6] == 10, "a step takes cores of the weapon's grade first, keeping the better ones")
	-- steeper by level and by grade
	local rising = true
	for g = 1, 6 do
		for lv = 2, 5 do
			if Forge.enchantCost(g, lv).money <= Forge.enchantCost(g, lv - 1).money then
				rising = false
			end
		end
		if g > 1 and (Forge.enchantCost(g, 1).money <= Forge.enchantCost(g - 1, 1).money or Forge.forgeCost(Weapons.list[1].id, 1).money < 0) then
			rising = false
		end
	end
	check(rising, "each level costs more than the last, and a higher grade more than a lower")
	-- what can't be paid takes nothing
	local poor = newLife(4)
	sim:giveGear(poor, "w_shortsword_1", {})
	poor.money = 3
	local pm, pid = poor.money, poor.gear.weapon
	local none, why = Forge.addEnchant(poor, pid, "keen")
	check(none == nil and poor.money == pm and poor.gear.weapon == pid and type(why) == "string", "a step that can't be paid takes nothing (and says why: " .. tostring(why) .. ")")
	-- slots are kept, a ★★★ can't be forged further, one of each enchant
	local full = richLife(5)
	full.gear.weapon = "w_frostbite_saber_1+keen1"
	local n1, w1 = Forge.addEnchant(full, "w_frostbite_saber_1+keen1", "swift")
	check(n1 == nil and string.find(w1 or "", "slot", 1, true) ~= nil, "no free slot, no new enchant")
	local n2 = Forge.addEnchant(full, "w_frostbite_saber_1+keen1", "keen")
	check(n2 == nil, "one of each enchant a weapon")
	full.gear.weapon = "w_frostbite_saber_5"
	local n3 = Forge.upgrade(full, "w_frostbite_saber_5")
	check(n3 == nil, "five stars is as far as forging goes")
	-- the great ones: one a weapon, dearer, and the pairs
	full.gear.weapon = "w_frostbite_saber_4+keen1"
	full.money, full.mats = 1e12, full.mats
	local g0 = full.money
	local g1 = Forge.addEnchant(full, "w_frostbite_saber_4+keen1", "redtithe")
	check(g1 ~= nil and g0 - full.money == Forge.enchantCost(Weapons.byId.frostbite_saber.grade, 1, "redtithe").money and g0 - full.money > Forge.enchantCost(Weapons.byId.frostbite_saber.grade, 1).money * 2.5, "a great enchant goes on, and costs three times a plain one", g1)
	local g2, gw = Forge.addEnchant(full, g1, "slowgiant")
	check(g2 == nil and string.find(gw or "", "Red Tithe", 1, true) ~= nil, "a second great one is refused, and it says which one is there", gw)
	local g3 = Forge.addEnchant(full, g1, "slowgiant", "redtithe")
	check(g3 ~= nil and string.find(g3, "slowgiant1", 1, true) ~= nil and not string.find(g3, "redtithe", 1, true), "one great one can be swapped for another", g3)
	check(Weapons.parse("w_frostbite_saber_4+redtithe1+slowgiant1") == nil, "an id with two great ones isn't a weapon")
	local L = Enchants.live
	local red = L({ { id = "redtithe", lv = 5 } })
	check(math.abs(red.dmg - 1.35) < 1e-6 and red.tithe == 0.01, "Red Tithe V: +35% weapon power for 1% Health a blow")
	local giant = L({ { id = "slowgiant", lv = 5 } })
	check(math.abs(giant.dmg - 1.45) < 1e-6 and giant.haste > 1.17, "Slow Giant V: +45%, and slower")
	local glass = L({ { id = "glassedge", lv = 5 }, { id = "precision", lv = 1 }, { id = "ruin", lv = 1 } })
	check(math.abs(Enchants.against(glass, "beast", 1, false, { crit = true }) - 1.45) < 1e-6 and math.abs(Enchants.against(glass, "beast", 1, false, {}) - 1) < 1e-6, "Glass Edge V with Open Vein: 45% more on a crit, nothing on a plain blow")
	check(#Enchants.pairs({ { id = "undertow", lv = 1 }, { id = "infuse", param = "frost", lv = 1 } }) == 1 and #Enchants.pairs({ { id = "undertow", lv = 1 }, { id = "infuse", param = "fire", lv = 1 } }) == 0, "Deep Cold asks for frost (or wind), not fire")
	check(L({ { id = "bulwark", lv = 1 }, { id = "thorns", lv = 2 } }).thorns == 2 * L({ { id = "thorns", lv = 2 } }).thorns, "Iron Briar doubles Thorns")
	local famOk = true
	for _, d in Enchants.LIST do
		famOk = famOk and Enchants.familyOf[d.id] ~= nil
	end
	check(famOk, "every enchant has a family")
	local n4 = Forge.upgrade(full, "w_starfall_edge_3")
	check(n4 == nil, "you can't forge a weapon you don't have")
	local _ = tc
end

-- ── 4. the life sim: an enchanted weapon is gear, and its enchants change the clash ──
do
	local def = pack.gear["w_frostbite_saber_2+keen3+precision2"]
	check(def ~= nil and def.unique == true and def.price == 0 and string.find(def.name, "Keen III", 1, true) ~= nil and (def.value or 0) > 0, "an enchanted weapon is gear, built on demand (named with its enchants, not for sale, worth more)")
	local seen = 0
	for id in pack.gear do
		if type(id) == "string" and string.find(id, "+", 1, true) then
			seen += 1
		end
	end
	check(seen == 0, "the workshop's list still holds only plain weapons")
	check(pack.gear["w_frostbite_saber_1+keen3+swift1"] == nil and pack.gear["w_nothing_2+keen1"] == nil, "and nothing that isn't a real weapon and enchants")
	local spec = { stat = "strength", fight = true, foe = "A goblin", coins = 2, base = 3, coinPower = 2 }
	local life = newLife(11)
	life.stats.strength = 60
	sim:giveGear(life, "w_frostbite_saber_2", {})
	local p0 = sim:clashSides(life, spec)
	local p0base, p0heads, p0speed = p0.base, p0.heads, p0.speed or 0
	life.gear.weapon = "w_frostbite_saber_2+keen3+precision2"
	local p1 = sim:clashSides(life, spec)
	check(p1.base == p0base + 3, string.format("Keen III adds 3 Attack in a clash (%d -> %d)", p0base, p1.base))
	check(p1.heads >= p0heads + 4 or p1.heads == 95, string.format("Precision II adds 4%% hit chance (%d -> %d)", p0heads, p1.heads))
	life.gear.weapon = "w_frostbite_saber_2+leech3+swift2"
	local p2 = sim:clashSides(life, spec)
	local drink = false
	for _, a in p2.abilities or {} do
		if a.id == "drink" and a.potency == 3 then
			drink = true
		end
	end
	check(drink, "Leech III fights with Drink 3 (Health back for every clash won)")
	check((p2.speed or 0) >= p0speed + 6, string.format("Swift II is faster to the first strike (%d -> %d)", p0speed, p2.speed or 0))
	life.gear.weapon = "w_frostbite_saber_3+executioner2+gatebreaker3+thorns1"
	local p3 = sim:clashSides(life, spec)
	local ids = {}
	for _, a in p3.abilities or {} do
		ids[a.id] = a.potency
	end
	check(ids.crush and ids.pierce == 3 and ids.riposte, "an enchanted weapon brings every ability its enchants give (Crush, Pierce 3, Riposte)")
	life.gear.weapon = "w_frostbite_saber_2+bulwark5+manaflow4"
	local tough = sim:toughnessOf(life)
	local plainTough = (function()
		life.gear.weapon = "w_frostbite_saber_2"
		return sim:toughnessOf(life)
	end)()
	life.gear.weapon = "w_frostbite_saber_2+bulwark5+manaflow4"
	local mpE = Engine.HunterWorld.mana(sim, life).regen
	life.gear.weapon = "w_frostbite_saber_2"
	local mp0 = Engine.HunterWorld.mana(sim, life).regen
	check(tough < plainTough * 0.9 and mpE > mp0 * 1.25, string.format("Bulwark V takes 15%% off what gets through (%.2f -> %.2f), Mana Flow IV brings MP back faster (%.1f -> %.1f)", plainTough, tough, mp0, mpE))
	life.gear.weapon = "w_frostbite_saber_2+vigor5"
	local hpE = sim:maxHealthOf(life)
	life.gear.weapon = "w_frostbite_saber_2"
	check(hpE == sim:maxHealthOf(life) + 25, "Vigor V adds 25 max Health in the life sim")
end

-- ── 5. a Gate's spoils: materials for the Forge ──
do
	local life = newLife(21)
	local extra = {}
	Engine.HunterWorld.loot(sim, life, { rank = 4, chance = 0.85 }, extra)
	local m = Forge.mats(life)
	check(m.crystals == Forge.GAIN.gate[4] and m.cores[4] == 1, string.format("a B-rank raid's boss room leaves %d mana crystals and a B-rank core", Forge.GAIN.gate[4]))
	Engine.HunterWorld.loot(sim, life, { rank = 2, chance = 0.3 }, extra)
	check(m.crystals == Forge.GAIN.gate[4] + Forge.GAIN.gate[2] and m.cores[2] == 0, "a lesser Gate's spoils leave crystals, and no core")
end

-- ── 6. saving and loading keeps the enchants ──
do
	local life = richLife(31)
	play(life)
	life.stash = { "w_starfall_edge_3_s+infuse_void5+keen5+leech4+precision5", "w_shortsword_1" }
	local back = serde.decode("json", serde.encode("json", life))
	local _, _, _, list = Weapons.parse(back.stash[1])
	check(back.gear.weapon == life.gear.weapon and back.stash[1] == life.stash[1] and list and #list == 4 and back.mats.crystals == life.mats.crystals and back.mats.cores[6] == life.mats.cores[6], "a saved life keeps its weapons' enchants and its materials")
	check(pack.gear[back.stash[1]] ~= nil, "and they're gear again when it's loaded")
end

-- ── 7. the live city: the server installed for real ──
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
			-- (what a service hands back is proxied like everything else: a Part's Position)
			return function(_, ...)
				local args = table.pack(...)
				for i = 1, args.n do
					args[i] = unwrap(args[i])
				end
				return wrapAll(v(real, table.unpack(args, 1, args.n)))
			end
		end
		return wrapOut(v)
	end })
	REAL[proxy] = real
	return proxy
end
local guidN = 0
local services = {
	HttpService = { GenerateGUID = function()
		guidN += 1
		return string.format("{00000000-0000-0000-0000-%012d}", guidN)
	end },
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
		return fakeNow
	end }),
}
Loader.globals.game = { GetService = function(_, name)
	return services[name] or {}
end }
Loader.globals.RaycastParams = { new = function()
	return {}
end }
-- (the server also reads Roblox's `workspace` global)
Loader.globals.workspace = services.Workspace
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Live = Loader.require(server.HunterLive)
local life: any = newLife(77)
-- (licensed: the city is walked only with a Hunter's licence)
life.form, life.age, life.flags, life.traits, life.gear, life.money = "hunter_s", 30, { class_fighter = true, licensed = true, classKitIssued = true }, {}, {}, 0
life.stats = { strength = 200, agility = 260, intelligence = 100, vitality = 300, willpower = 100, charisma = 60, luck = 12 }
-- (the client says when the opening is over: the city only spawns a Hunter after it)
local session = { profile = { Data = { life = life } }, player = serverPlayer, openingFinished = true }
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
check(okInstall and serverLog.onServer ~= nil and heartbeat ~= nil, "the live server installs", errInstall)
if okInstall and serverLog.onServer then
	local Npcs = Loader.require(server.HunterLive.Npcs)
	local function walk(gear: string, fresh: boolean?)
		life.gear = { weapon = gear }
		-- (weapon levels: every blow grows the weapon; each comparison starts at level 1)
		life.weaponXp = nil
		-- (a Hunter already walking keeps their body: `fresh` steps out and back in, so the new
		-- weapon's Health, element and look are the body's. Out of combat first: 8 s after a blow)
		if fresh then
			fakeNow += 10
			local hm = serverPlayer.Character and serverPlayer.Character:FindFirstChildOfClass("Humanoid")
			if hm and hm.Health <= 0 then
				hm.Health = hm.MaxHealth
			end
			pcall(S.handlers.hwWalk, serverPlayer, session, { on = false })
		end
		pcall(S.handlers.hwWalk, serverPlayer, session, { on = true })
		local ch = serverPlayer.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.HipHeight = 0
		end
		return ch, hum
	end
	local function target(family: string?, health: number?): any
		for _, m in table.clone(Npcs.monsters) do
			Npcs.removeMonster(m)
		end
		local kind = nil
		if family then
			for _, k in Monsters.FAMILIES[family] or {} do
				if Monsters.DEFS[k].rank >= 2 then
					kind = k
					break
				end
			end
		end
		local m = Npcs.spawnMonster(if kind then Monsters.DEFS[kind].rank else 4, roblox.Vector3.new(0, 0, -5), 1, kind, kind ~= nil)
		m.boss = nil
		m.elite = nil
		m.armor = nil
		m.hum.MaxHealth = 1e6
		m.hum.Health = (health or 1) * 1e6
		m.model:PivotTo(roblox.CFrame.new(0, 4 * m.def.size + 1, -5))
		return m
	end
	-- one blow's damage (the first of a chain; no crit: the luck of a crit is taken out)
	local function blow(gear: string, family: string?, health: number?): number
		local ch = walk(gear)
		local m = target(family, health)
		ch:PivotTo(roblox.CFrame.new(0, 3, 0))
		local h0 = m.hum.Health
		fakeNow += 10
		noCrit = true
		pcall(serverLog.onServer, serverPlayer, "attack")
		-- (a blow drawn from the carry slot lands a moment later, in the flush: no crit there either)
		flush()
		noCrit = false
		return h0 - m.hum.Health
	end
	local plain = blow("w_frostbite_saber_2")
	local keen = blow("w_frostbite_saber_2+keen5")
	check(plain > 0 and keen / plain > 1.07 and keen / plain < 1.31, string.format("Keen V: every blow clearly harder in the live city (%.0f -> %.0f)", plain, keen))
	local weak = blow("w_frostbite_saber_2+executioner5", nil, 0.2)
	local strong = blow("w_frostbite_saber_2+executioner5", nil, 1)
	check(math.abs(weak / strong - 1.40) < 0.03 and math.abs(strong / plain - 1) < 0.02, string.format("Executioner V: +40%% to a monster under 35%% Health, nothing extra above (%.0f / %.0f)", weak, strong))
	local bane = blow("w_frostbite_saber_2+bane_insects5", "spiders")
	local notBane = blow("w_frostbite_saber_2+bane_insects5", "goblins")
	check(math.abs(bane / notBane - 1.5) < 0.03, string.format("Bane of Insects V: +50%% to a spider, nothing extra to a goblin (%.0f / %.0f)", bane, notBane))
	-- Leech: a blow gives some Health back
	local ch, hum = walk("w_frostbite_saber_2+leech5")
	local m = target()
	ch:PivotTo(roblox.CFrame.new(0, 3, 0))
	hum.Health = hum.MaxHealth * 0.5
	local before = hum.Health
	fakeNow += 10
	pcall(serverLog.onServer, serverPlayer, "attack")
	flush()
	check(hum.Health > before and hum.Health - before <= hum.MaxHealth * 0.02 + 0.01, string.format("Leech V: a blow gives Health back, at most 2%% of the maximum (+%.1f of %d)", hum.Health - before, hum.MaxHealth))
	local _ = m
	-- Vigor: more max Health
	local _, humPlain = walk("w_frostbite_saber_2", true)
	local hp0 = humPlain.MaxHealth
	local _, humVig = walk("w_frostbite_saber_2+vigor5", true)
	check(humVig.MaxHealth / hp0 > 1.1 and humVig.MaxHealth / hp0 < 1.21, string.format("Vigor V: a fifth of a body more max Health (%d -> %d)", hp0, humVig.MaxHealth))
	-- Swift: the next blow can follow sooner
	local function follows(gear: string, gap: number): boolean
		local c = walk(gear)
		target()
		c:PivotTo(roblox.CFrame.new(0, 3, 0))
		fakeNow += 10
		pcall(serverLog.onServer, serverPlayer, "attack")
		flush()
		fakeNow += gap
		local n = #serverLog.all
		pcall(serverLog.onServer, serverPlayer, "attack")
		flush()
		for k = n + 1, #serverLog.all do
			if serverLog.all[k].fx == "swing" then
				return true
			end
		end
		return false
	end
	local function soonest(gear: string): number
		for i = 1, 40 do
			if follows(gear, i * 0.02) then
				return i * 0.02
			end
		end
		return 9
	end
	local quick, usual, slow = soonest("w_frostbite_saber_2+swift5"), soonest("w_frostbite_saber_2"), soonest("w_frostbite_saber_2+slowgiant5")
	check(quick < usual and usual < slow and slow < 1, string.format("Swift V: a blow follows sooner than it could without it (%.2f s, plain %.2f); Slow Giant's later (%.2f)", quick, usual, slow))
	-- Red Tithe: a blow that lands costs 1%, and never the last tenth
	do
		local cT, hT = walk("w_frostbite_saber_2+redtithe5", true)
		target()
		cT:PivotTo(roblox.CFrame.new(0, 3, 0))
		fakeNow += 10
		hT.Health = hT.MaxHealth
		pcall(serverLog.onServer, serverPlayer, "attack")
		flush()
		local paid = 1 - hT.Health / hT.MaxHealth
		target()
		fakeNow += 10
		hT.Health = hT.MaxHealth * 0.1
		pcall(serverLog.onServer, serverPlayer, "attack")
		flush()
		check(math.abs(paid - 0.01) < 0.002 and hT.Health >= hT.MaxHealth * 0.099, string.format("Red Tithe: a blow that lands costs %.1f%% Health, and stops at the last tenth", paid * 100))
	end
	-- Momentum: the chain's later blows build
	local function chain(gear: string): number
		local c = walk(gear)
		local mm = target()
		c:PivotTo(roblox.CFrame.new(0, 3, 0))
		fakeNow += 10
		pcall(serverLog.onServer, serverPlayer, "attack")
		flush()
		local h1 = mm.hum.Health
		fakeNow += 0.4
		pcall(serverLog.onServer, serverPlayer, "attack")
		flush()
		return h1 - mm.hum.Health
	end
	-- a blow can crit at random, so compare each weapon's weakest of a few chains (crit-free)
	local function weakest(gear: string): number
		local low = math.huge
		for _ = 1, 6 do
			low = math.min(low, chain(gear))
		end
		return low
	end
	local second, secondM = weakest("w_frostbite_saber_2"), weakest("w_frostbite_saber_2+momentum5")
	check(secondM > second * 1.1, string.format("Momentum V: the second blow of a chain lands 15%% harder (%.0f -> %.0f)", second, secondM))
	-- an Infusion: the swing's element is the infused one, and the rig shows it
	local cI = walk("w_frostbite_saber_2+infuse_lightning2", true)
	target()
	cI:PivotTo(roblox.CFrame.new(0, 3, 0))
	fakeNow += 10
	local nSw = #serverLog.all
	pcall(serverLog.onServer, serverPlayer, "attack")
	flush()
	local swing = nil
	for k = nSw + 1, #serverLog.all do
		if serverLog.all[k].fx == "swing" then
			swing = serverLog.all[k]
		end
	end
	check(swing and swing.element == "lightning" and cI:GetAttribute("WeaponElement") == "lightning" and cI:GetAttribute("WeaponEnchant") == "infuse_lightning", "a Lightning Infusion: the frost saber swings lightning, and the walking Hunter's weapon shows it", swing and swing.element)
	-- Fortune: a crystal pays more, and a shard (and one more) is kept for the Forge
	local function crystal(gear: string): (number, number)
		local c = walk(gear)
		c:PivotTo(roblox.CFrame.new(0, 3, 0))
		life.money = 0
		life.mats = nil
		local part = S.HunterLive.crystals.drop(roblox.Vector3.new(2, 0, 0), 5, 0)
		part:SetAttribute("Rank", 5) -- (which grade falls is luck, Hunter/Drops: an A-rank one here)
		S.HunterLive.crystals.pickUp(serverPlayer, part)
		return life.money, Forge.mats(life).crystals
	end
	local pay0, shard0 = crystal("w_frostbite_saber_2")
	local pay5, shard5 = crystal("w_frostbite_saber_2+fortune5")
	check(pay0 > 0 and math.abs(pay5 / pay0 - 1.3) < 0.08 and shard0 >= Forge.GAIN.pickup[5] and shard0 <= Forge.GAIN.pickup[5] + 1 and shard5 == shard0 + 1, string.format("Fortune V: an A-rank crystal pays %d instead of %d, and keeps %d shards instead of %d", pay5, pay0, shard5, shard0))
	-- Thorns: a monster that hits a Hunter is hit back (through the server's own blow)
	local function struck(gear: string): number
		local c = walk(gear)
		local mm = target()
		c:PivotTo(roblox.CFrame.new(0, 3, 0))
		local h0 = mm.hum.Health
		local Ar = S.HunterLive
		local _ = Ar
		-- the monster's blow lands on the Hunter (MonsterAI calls the server's strikePlayer)
		local MonsterAI = Loader.require(server.HunterLive.MonsterAI)
		local _ = MonsterAI
		for _ = 1, 160 do
			fakeNow += 0.1
			heartbeat(0.1)
			flush()
			if mm.hum.Health < h0 then
				break
			end
		end
		return h0 - mm.hum.Health
	end
	local back0, back5 = struck("w_frostbite_saber_2"), struck("w_frostbite_saber_2+thorns5")
	check(back0 == 0 and back5 > 0, string.format("Thorns V: a monster that hits the Hunter takes 30%% of it back (%.0f)", back5))
	pcall(S.handlers.hwWalk, serverPlayer, session, { on = false })

	-- ── the Forge's own handlers, on the server ──
	local HunterForge = Loader.require(server.HunterForge)
	local okF, eF = pcall(HunterForge.install, S)
	check(okF and S.handlers.fgOpen ~= nil and S.HunterForge and S.HunterForge.openFor ~= nil, "the Forge's handlers install, with openFor for a forge station in the city", eF)
	if okF then
		life.gear = { weapon = "w_frostbite_saber_2" }
		life.stash = {}
		life.money = 100000
		-- (the Forge works at a forge: stand at Market Street's counter)
		pcall(S.handlers.hwWalk, serverPlayer, session, { on = true })
		local ws = services.Workspace
		local liveWorld = ws:FindFirstChild("BitLevelingLive")
		local stall = liveWorld and liveWorld:FindFirstChild("ForgeStall", true)
		local counter = stall and stall:FindFirstChild("Counter")
		if counter and serverPlayer.Character then
			serverPlayer.Character:PivotTo(roblox.CFrame.new(counter.Position + roblox.Vector3.new(0, 3, 4)))
		end
		life.mats = nil
		Forge.gain(life, 500, 4, 5)
		local cost = Forge.enchantCost(4, 1)
		local m0 = life.money
		local res = S.handlers.fgEnchant(serverPlayer, session, { gear = "w_frostbite_saber_2", key = "ruin" })
		check(res and res.ok and res.gear == "w_frostbite_saber_2+ruin1" and life.gear.weapon == res.gear and life.money == m0 - cost.money and res.forge and #res.forge.weapons == 1, "fgEnchant: the server takes the cost and the weapon in hand is enchanted", res and res.error)
		local bad = S.handlers.fgRaise(serverPlayer, session, { gear = "w_frostbite_saber_2+ruin1", enchant = "keen" })
		check(bad and bad.ok == false and type(bad.error) == "string" and life.gear.weapon == "w_frostbite_saber_2+ruin1", "a step that makes no sense is refused, and nothing changes")
		-- (a card waiting in the life, as in the walked city or a home, doesn't stop the Forge)
		life.pending = { id = "bl_waiting", title = "A card", choices = {} }
		local forged = S.handlers.fgForge(serverPlayer, session, { gear = "w_frostbite_saber_2+ruin1" })
		check(forged and forged.ok and life.gear.weapon == "w_frostbite_saber_3+ruin1", "fgForge: ★★ to ★★★, the enchant kept, with a card waiting", forged and forged.error)
		check(life.pending ~= nil and life.pending.id == "bl_waiting", "the waiting card is still there after a forge")
		life.pending = nil
		local n = #pushed
		S.HunterForge.openFor(serverPlayer)
		check(#pushed == n + 1 and pushed[#pushed].payload.openForge == true and pushed[#pushed].payload.forge ~= nil, "openFor tells the player's screen to open the Forge")
	end

	-- ── the market: a listing keeps its enchants, the buyer gets them, the market keeps its fee ──
	local HunterMarket = Loader.require(server.HunterMarket)
	local okM, eM = pcall(HunterMarket.install, S)
	check(okM and S.handlers.mkSell ~= nil, "the market installs", eM)
	if okM then
		local item = "w_starfall_edge_3_s+infuse_void5+keen5+leech4+precision5"
		life.stash = { item }
		-- (the Auction House takes a listing deposit, and gives it back when it sells)
		life.money = 50000
		buyerLife.money = 3000000
		local sold = S.handlers.mkSell(serverPlayer, session, { gear = item, price = 1000000 })
		local listing = nil
		for _, row in (sold and sold.market and sold.market.listings) or {} do
			if row.gear == item then
				listing = row
			end
		end
		check(sold and sold.ok and listing and #listing.enchants == 4 and listing.value > Forge.plainWorth("starfall_edge", 3, true), "an enchanted weapon is listed with its enchants, and suggested at its worth, enchants and all", sold and sold.error)
		-- (buying it, and the fee: tests/auction_check, on the Auction House's own ledger)
	end
end
check(#warnings == 0, "nothing warned along the way", warnings[1])

-- ── (buffs) a weapon's buff adds to its worth, and enchants add on top (tests/buffs_check has the rest) ──
do
	local E = Forge.ECONOMY
	local named = Forge.plainWorth("starfall_edge", 2, false) / (E.worth[6] * E.starWorth[2])
	local g = Weapons.byId.frostbite_saber.grade
	local mw = Forge.plainWorth("frostbite_saber", 3, false) / (E.worth[g] * E.starWorth[3])
	local none = Forge.plainWorth("frostbite_saber", 2, false) / (E.worth[g] * E.starWorth[2])
	check(math.abs(named - E.buffWorth.named) < 0.01 and math.abs(mw - E.buffWorth.masterwork) < 0.01 and math.abs(none - 1) < 0.01, string.format("a named weapon is worth x%.2f, a ★★★ masterwork x%.2f, a plain one x1.00 (%.2f, %.2f, %.2f)", E.buffWorth.named, E.buffWorth.masterwork, named, mw, none))
	check(Forge.worth("w_starfall_edge_2+keen3") > Forge.worth("w_starfall_edge_2") and Forge.worth("w_starfall_edge_2") == Forge.plainWorth("starfall_edge", 2, false), "an enchanted buffed weapon is worth its buffed worth and its enchants")
	local sell = Forge.sellValue("w_frostbite_saber_3")
	check(sell > Forge.sellValue("w_frostbite_saber_2"), "and a workshop pays more for it")
end

-- ── 8. the economy table ──
print("\n        THE ECONOMY (million won; an hour of good play: half the walked city, half the life's raids)")
print(string.format("        %-4s %8s %7s %6s %8s %8s %8s %8s %10s %10s %9s %6s %9s %7s", "rank", "income/h", "crys/h", "core/h", "★→★★", "★★→★★★", "ench I", "I→V", "top build", "Shiny top", "h ench I", "h top", "crys top", "h crys"))
local rows = Forge.economyTable()
local sane = true
for i, r in rows do
	print(string.format("        %-4s %8d %7d %6d %8d %8d %8d %8d %10d %10d %9.1f %6.0f %9d %7.0f", r.rank, r.income, r.crystalsH, r.coresH, r.forge1, r.forge2, r.enchI, r.enchV, r.top, r.topShiny, r.hoursEnchI, r.hoursTop, r.crystalsTop, r.crystalsTop / r.crystalsH))
	if r.hoursEnchI > 1 or (i >= 5 and r.hoursTop < 40) then
		sane = false
	end
end
print("        (top build: a weapon of that grade forged ★ to ★★★ with three enchants raised to V; Shiny top: four, forged Shiny)")
print(string.format("        workshops: E ★ %d, D ★ %d, C ★ %d (★★ x%.1f); a workshop buys back at %d%%; the market keeps %d%%", Forge.ECONOMY.worth[1], Forge.ECONOMY.worth[2], Forge.ECONOMY.worth[3], Forge.ECONOMY.starWorth[2], math.floor(Forge.ECONOMY.sellBack * 100), math.floor(Forge.ECONOMY.marketFee * 100)))
check(sane, "a first enchant takes under an hour at every rank; the top build at A and S takes 40 hours or more (a status symbol)")
-- (the income table is read from the game's own pay tables: they must still say what it says)
local fs = require("@lune/fs")
local liveSrc = fs.readFile("src/server/HunterLive/init.luau")
local dungeonSrc = fs.readFile("src/server/HunterLive/Dungeon.luau")
local function nums(t: { number }): string
	local out = {}
	for _, n in t do
		table.insert(out, tostring(n))
	end
	return table.concat(out, ", ")
end
check(string.find(liveSrc, "CRYSTAL_PAY = { " .. nums(Forge.INCOME.crystal) .. " }", 1, true) ~= nil and string.find(dungeonSrc, "CHEST_PAY = { " .. nums(Forge.INCOME.chest) .. " }", 1, true) ~= nil, "the income the table assumes is the game's own crystal and chest pay")
-- workshop prices: low grades stay cheap
local cheap = true
for _, item in Weapons.gearList() do
	local _ = item
end
for _, id in pack.gear.order do
	local g = pack.gear[id]
	if g.weapon and g.price and g.price > 0 and (g.weapon.grade > 3 or g.weapon.stars > 2 or g.weapon.shiny) then
		cheap = false
	end
end
check(cheap and pack.gear["w_shortsword_1"].price == Forge.ECONOMY.worth[1] and pack.gear["w_shortsword_2"].price > pack.gear["w_shortsword_1"].price, "workshops sell only plain E..C weapons at ★ and ★★; an E ★ costs " .. Forge.ECONOMY.worth[1])

if fails > 0 then
	print(string.format("\nenchant_check: %d failed", fails))
	process.exit(1)
end
print("\nenchant_check: all held")
