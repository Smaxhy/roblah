--!nocheck
--[[
	BODY GEAR (Hunter/BodyGear: shoulders, arms, chest, legs, aura):
		lune run tests/body_gear_check
	  1. twenty sets, ninety pieces, every rank and every kind of build; each a model that is packed,
	     shown on the body when it's equipped, and never picked in the creator
	  2. THE LIMITS: every mix of pieces a rank can wear, set bonuses included, tried one by one: none
	     passes a line of BodyGear.LIMITS (what the rules job allows all of it together)
	  3. a whole set is worth wearing: about two lines filled, and better than any four loose pieces
	     of its rank at what it's for
	  4. a life: equip, hide (off the model, still counted), show, everything worn is drawn
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")
Loader.globals = {
	Instance = roblox.Instance, Vector3 = roblox.Vector3, Vector2 = roblox.Vector2, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum,
	UDim = roblox.UDim, UDim2 = roblox.UDim2, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function()
		return {}
	end },
}
process.env.LIFESIM_GAME = "BitLeveling"
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local pack = Loader.pack(shared)
local Engine = Loader.require(shared.Engine)
local sim = Engine.Sim.new(pack)
local BG = Loader.require(shared.Hunter.BodyGear)
local Garb = Loader.require(shared.Hunter.Garb)
local GarbSets = Loader.require(shared.Hunter.GarbSets)
local Accessories = Loader.require(shared.Hunter.Accessories)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local OneLook = Loader.require(shared.Hunter.OneLook)
local hooks = pack.wearables
local W = hooks.Wearables

local fails = 0
local function check(ok: boolean, what: string, detail: any?)
	if not ok then fails += 1 end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
end

print("\n1. the pieces")
do
	local bad, grades, stats, models = {}, {}, {}, {}
	for _, p in BG.list do
		grades[p.grade], stats[p.two[1]] = true, true
		-- (what the Gates give of it, Hunter/WearablesGate BODY, has a model of its own in the second pack)
		local own = string.sub(p.model, 1, 2) == "x_"
		local d = Garb.info(if own then p.model else "b_" .. p.model)
		if not d then table.insert(bad, p.model .. " isn't packed") end
		local key = p.model .. table.concat(p.color, ",") .. table.concat(p.glow, ",")
		if models[key] then table.insert(bad, p.name .. " looks like " .. models[key]) end
		models[key] = p.name
		if p.slot == "aura" and p.grade < 5 then table.insert(bad, p.name .. " is an aura below A") end
		local acc = Accessories.find(W.visualOf(W.find(p.id)))
		if not acc or acc.spot ~= p.spot or not (if own then acc.pieces and acc.paint else acc.body and GarbSets.jewel(acc.spot, acc.kind)) then table.insert(bad, p.name .. " has no look of its own") end
		for _, a in Accessories.list do
			if a == acc then table.insert(bad, p.name .. " is in the creator's list") end
		end
	end
	local g, s = 0, 0
	for _ in grades do g += 1 end
	for _ in stats do s += 1 end
	check(#BG.list >= 60 and g == 6 and s == 6 and #bad == 0, string.format("%d pieces in %d sets, over every rank, for six kinds of build, each its own look", #BG.list, #BG.SETS), table.concat(bad, "; "))
end

print("\n2. the limits")
-- what a list of pieces adds up to, line by line
local STATS = { "strength", "agility", "intelligence", "vitality", "willpower", "luck", "charisma" }
local function take(sum: any, b: any)
	for k, v in b.wear or {} do sum[k] = (sum[k] or 0) + v end
	for k, v in b.live or {} do sum["." .. k] = (sum["." .. k] or 0) + v end
	sum.mana = (sum.mana or 0) + (b.mana or 0)
	sum.regen = (sum.regen or 0) + (b.manaRegen or 0)
	sum.guard = 1 - (1 - (sum.guard or 0)) * (b.toughness or 1)
	for _, v in b.resistLive or {} do sum.resist = math.max(sum.resist or 0, v) end
end
local setOf = {}
for _, s in BG.SETS do setOf[s[1]] = BG.tiers(s[4], s[7], s[8], s[13]) end
local function total(list: { any }): any
	local sum, n = {}, {}
	for _, p in list do
		take(sum, BG.give(p.slot, p.grade, p.two, p.line))
		n[p.set] = (n[p.set] or 0) + 1
	end
	for id, k in n do
		if k >= 2 then take(sum, setOf[id][2]) end
		if k >= 4 then take(sum, setOf[id][4]) end
	end
	return sum
end
local LINES = { ".dmg", ".skill", ".crit", ".critMult", ".hp", ".heal", ".haste", ".cool", ".speed", ".fortune", ".reflect", ".execute", "guard", "regen", "mana" }
local function over(sum: any, g: number): string?
	local L = BG.LIMITS
	local points = 0
	for _, s in STATS do
		local v = sum[s] or 0
		points += v
		if v > L.stats[g] * BG.ONE_STAT + 1e-6 then return string.format("%s %d of %.1f", s, v, L.stats[g] * BG.ONE_STAT) end
	end
	if points > L.stats[g] then return string.format("%d stat points of %d", points, L.stats[g]) end
	for _, k in LINES do
		local v, m = sum[k] or 0, L[string.gsub(k, "%.", "")][g]
		if v > m + 1e-6 then return string.format("%s %.4f of %.4f", k, v, m) end
	end
	if (sum[".dodge"] or 0) > (if g >= 5 then 1 else 0) then return "dodge" end
	if (sum.resist or 0) > 0.1 then return "resist" end
	return nil
end
do
	local tried, bad = 0, {}
	for g = 1, 6 do
		-- (a rank's own pieces and the one below: anything lower gives less of everything)
		local by = {}
		for _, s in BG.SLOTS do
			by[s.id] = {}
			for _, p in BG.list do
				-- (a fallen Monarch's pieces have another set's numbers, see below: a mix of the two is a mix
				-- of that one, only with less of its set, so trying each of them again would show nothing)
				if p.slot == s.id and not p.twin and (p.grade == g or p.grade == g - 1) then table.insert(by[s.id], p) end
			end
		end
		local function go(i: number, list: { any })
			if #bad > 4 then return end
			if i > #BG.SLOTS then
				tried += 1
				local why = over(total(list), g)
				if why then
					local names = {}
					for _, p in list do table.insert(names, p.name) end
					table.insert(bad, W.GRADES[g] .. ": " .. why .. " (" .. table.concat(names, ", ") .. ")")
				end
				return
			end
			local opts = by[BG.SLOTS[i].id]
			if #opts == 0 then return go(i + 1, list) end
			for _, p in opts do
				list[#list + 1] = p
				go(i + 1, list)
				list[#list] = nil
			end
		end
		go(1, {})
	end
	check(#bad == 0, string.format("no mix of pieces passes a limit (%d tried, sets counted)", tried), table.concat(bad, "\n        "))
	-- the sets that take their numbers from another one (Hunter/Invasion/Regalia): the same, piece by piece and
	-- as a set, so nothing above can change with them
	local function flat(b: any): string
		local out = {}
		for k, v in b do
			table.insert(out, k .. "=" .. (if type(v) == "table" then flat(v) else string.format("%.5f", v)))
		end
		table.sort(out)
		return "{" .. table.concat(out, ",") .. "}"
	end
	local twins, other = 0, {}
	for _, s in BG.SETS do
		if s.twin then
			twins += 1
			if flat(setOf[s[1]]) ~= flat(setOf[s.twin]) then table.insert(other, s[2]) end
			for _, p in BG.list do
				if p.set == s[1] then
					local as = nil
					for _, q in BG.list do
						if q.set == s.twin and q.slot == p.slot then as = q end
					end
					if not as or as.grade ~= p.grade or flat(BG.give(p.slot, p.grade, p.two, p.line)) ~= flat(BG.give(as.slot, as.grade, as.two, as.line)) then table.insert(other, p.name) end
				end
			end
		end
	end
	check(twins == 24 and #other == 0, twins .. " sets of fallen Monarchs, each with the numbers of the best set of its class", table.concat(other, ", "))
	local allowed = { wear = true, live = true, mana = true, manaRegen = true, toughness = true, resistLive = true }
	local LIVE = { dmg = true, skill = true, crit = true, critMult = true, hp = true, heal = true, haste = true, cool = true, speed = true, fortune = true, reflect = true, execute = true, dodge = true }
	local odd = {}
	local function keys(b: any, who: string)
		for k in b do if not allowed[k] then table.insert(odd, who .. "." .. k) end end
		for k in b.live or {} do if not LIVE[k] or W.LIVE_CAP[k] == nil then table.insert(odd, who .. ".live." .. k) end end
	end
	for _, p in BG.list do keys(BG.give(p.slot, p.grade, p.two, p.line), p.name) end
	for id, t in setOf do keys(t[2], id) keys(t[4], id) end
	check(#odd == 0, "every number is in a key the game already reads, and caps", table.concat(odd, ", "))
end

print("\n3. a whole set")
do
	local weak = {}
	for _, s in BG.SETS do
		local list = {}
		for _, p in BG.list do if p.set == s[1] then table.insert(list, p) end end
		local sum, g = total(list), s[4]
		local L = BG.LIMITS
		local points = 0
		for _, k in STATS do points += sum[k] or 0 end
		local lines = points / L.stats[g]
		for _, k in LINES do
			local m = L[string.gsub(k, "%.", "")][g]
			if m > 0 and k ~= ".execute" and k ~= ".reflect" then lines += (sum[k] or 0) / m end
		end
		local text = W.bonusText(W.norm(W.setById[s[1]].tiers[2])) .. W.bonusText(W.norm(W.setById[s[1]].tiers[4]))
		if lines < 1.5 or lines > 2.7 then table.insert(weak, string.format("%s fills %.1f lines", s[2], lines)) end
		if #list ~= (if g >= 5 then 5 else 4) then table.insert(weak, s[2] .. " has " .. #list .. " pieces") end
		if string.find(text, "+0%", 1, true) or string.find(text, " 0%%") then table.insert(weak, s[2] .. " says a bonus of nothing: " .. text) end
	end
	check(#weak == 0, "every set fills about two lines, with bonuses at 2 and 4 pieces that say something", table.concat(weak, "; "))
	local nothing = {}
	for _, p in BG.list do
		local t = W.effect(W.find(p.id))
		if #t < 8 or string.find(t, "%f[%d]0%%") then table.insert(nothing, p.name .. ": " .. t) end
	end
	check(#nothing == 0, "every piece says what it does: " .. W.effect(W.find("wr_sunforge_band")), table.concat(nothing, "; "))
end

print("\n3b. an armband and a suit's plates")
do
	-- (heavy armor's low shoulder plates lay over the armband: what goes round the arm sits just under them now)
	local bands, over, n = {}, {}, 0
	for _, p in BG.list do
		if p.slot == "arms" then table.insert(bands, W.visualOf(W.find(p.id))) end
	end
	for suit, flags in GarbSets.ARMOR_FLAGS do
		if not flags.shoulders then continue end
		for i, band in bands do
			if (i + n) % 5 ~= 0 then n += 1 continue end -- (every band on some suit, every suit with some bands)
			n += 1
			local m = R6Rig.build({ armor = suit }, { weapon = false, accessories = { band } })
			local arm = m:FindFirstChild("Left Arm")
			local low, top = math.huge, -math.huge
			for _, d in m:GetChildren() do
				local mesh = d:GetAttribute("GarbMesh")
				if type(mesh) ~= "string" or not d:FindFirstChildWhichIsA("Weld") and not d:FindFirstChildWhichIsA("WeldConstraint") then continue end
				local at = arm.CFrame:ToObjectSpace(d.CFrame).Position
				if math.abs(at.X) > 0.8 or math.abs(at.Y) > 1.6 then continue end
				if string.sub(mesh, 1, 5) == "a_sh_" then low = math.min(low, at.Y - d.Size.Y / 2) end
				if string.find(mesh, "band", 1, true) and (string.sub(mesh, 1, 7) == "b_band_" or string.sub(mesh, 1, 2) == "x_") and d.Size.X > 1 and d.Size.Z > 1 then top = math.max(top, at.Y + d.Size.Y / 2) end
			end
			if low < math.huge and top > low + 0.16 then table.insert(over, string.format("%s under %s by %.2f", tostring(band), suit, top - low)) end
			m:Destroy()
		end
	end
	check(#over == 0, #bands .. " armbands sit under the shoulder plates of every suit of armor", table.concat(over, "; ", 1, math.min(#over, 8)))
end

print("\n4. a life")
do
	local life = sim:newLife({ seed = 501, difficulty = "normal" })
	life.age, life.alive = 24, true
	life.pending = nil
	life.form = "hunter_s"
	life.gear = {}
	for _, p in BG.list do
		if p.set == "sunforge" then
			life.wardrobe = life.wardrobe or {}
			table.insert(life.wardrobe, p.id)
			local ok, why = hooks.equip(sim, life, p.id)
			if not ok then check(false, p.name .. " goes on", why) end
		end
	end
	-- (and one of everything else)
	for _, kind in W.KINDS do
		for _, slot in W.KIND_SLOTS[kind] do
			if not life.gear[slot] then
				for _, w in W.list do
					if w.slot == kind and w.grade == 6 and w.source ~= "quest" and life.gear[slot] == nil then
						local twin = false
						for _, id in life.gear do twin = twin or id == w.id end
						if not twin then life.gear[slot] = w.id end
					end
				end
			end
		end
	end
	local worn = 0
	for _ in life.gear do worn += 1 end
	local ids, attr = hooks.visuals(sim, life)
	local boots = GarbSets.WORN_BOOTS[life.gear.feet or ""]
	check(#ids + (if boots then 1 else 0) >= worn - (if life.gear.feet and not boots then 1 else 0), string.format("everything worn is drawn (%d worn: %d pieces and the boots)", worn, #ids), table.concat(ids, ", ") .. " / " .. attr)
	local model = R6Rig.build({}, OneLook.opts({ rank = 6, class = "fighter", gear = life.gear, worn = ids }))
	local seen, limbs = {}, {}
	for _, d in model:GetDescendants() do
		local g = d:GetAttribute("GarbMesh")
		if type(g) == "string" and string.sub(g, 1, 2) == "b_" then
			seen[string.match(g, "^(b_[%w_]+)")] = true
			limbs[d.Name] = true
		end
	end
	local n = 0
	for _ in seen do n += 1 end
	check(n == 5, "the five body pieces are on the model, each on one limb of six", n)
	local full = hooks.liveOf(sim, life)
	local res, why = hooks.act(sim, life, "hide", { slot = "aura", on = true })
	check(res ~= nil and life.wearHidden.aura == true, "Hide it works", why)
	hooks.act(sim, life, "hide", { slot = "feet", on = true })
	local less = hooks.visuals(sim, life)
	local still = hooks.liveOf(sim, life)
	local same = true
	for k, v in full do if type(v) == "number" and still[k] ~= v then same = false end end
	check(#less == #ids - 1 and same and sim:appearance(life).gear.feet == nil and life.gear.feet ~= nil, "a hidden piece leaves the model and keeps its numbers")
	local row
	for _, s in hooks.view(sim, life).slots do if s.id == "aura" then row = s end end
	check(row and row.canHide == true and row.hidden == true, "the gear page is told it's hidden")
	hooks.act(sim, life, "hide", { slot = "aura", on = false })
	check(#hooks.visuals(sim, life) == #ids and life.wearHidden.aura == nil, "Show it brings it back")
	check(hooks.act(sim, life, "hide", { slot = "weapon", on = true }) == nil and hooks.act(sim, life, "hide", { slot = "nonsense", on = true }) == nil, "only a wearable's slot can be hidden")
	local cheat = R6Rig.build({ accessories = { "acc_sunforge_halo" } }, { weapon = false })
	local got = false
	for _, d in cheat:GetDescendants() do if string.sub(d:GetAttribute("GarbMesh") or "", 1, 2) == "b_" then got = true end end
	check(not got, "a look can't put body gear on by itself")
end

print(if fails == 0 then "\nBody gear: all good." else string.format("\n%d check(s) failed.", fails))
process.exit(if fails == 0 then 0 else 1)
