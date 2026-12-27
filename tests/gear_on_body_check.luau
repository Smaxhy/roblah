--[[
	WHAT YOU PUT ON SHOWS AT ONCE, on the live server (the owner: "make it equip on the spot, not that you
	gotta go to life and back"). The body that walks the city or a Gate is compared, piece by piece, with a
	body built from nothing for the same life (what a trip to MY LIFE and back would give):
	  1. every armor there is, one after the other, in the street: the same body, dressed the moment the
	     answer comes, nothing left of the one before, the weapon still in hand
	  2. every place of the Gear page: a piece put on, hidden, shown, taken off
	  3. it counts at once: Health, pace, dodges
	  4. every other way gear changes hands: PUT ON THE BEST, a loadout, a sale, a rank
	  5. quick swaps, one on the heels of the other: no hole in the clothes, nothing piling up
	  6. in a real Gate
	  7. a Monarch's outfit over it, and off again
	Run: lune run tests/gear_on_body_check          (all)     -- street | gate  (half of it)
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new({ cframe = true })
local env = rig.env
local player, session = rig.player, rig.session
local req = env.Loader.require
local shared = env.shared
local GarbSets, Looks = req(shared.Hunter.GarbSets), req(shared.Hunter.Looks)
local OneLook, R6Rig = req(shared.Hunter.OneLook), req(shared.Hunter.R6Rig)
local Wear = req(shared.Hunter.Wearables)
local S, sim = env.S, env.sim
local HALF = process.args[1]
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil and extra ~= "" then " (" .. string.sub(tostring(extra), 1, 700) .. ")" else ""))
	if not ok then
		failed += 1
	end
end
local function tick(n: number)
	for _ = 1, math.max(1, math.floor(n * 10 + 0.5)) do
		env.tick(0.1)
	end
	env.flush()
end

-- what a body wears, a line a piece: its limb, its make, its colour, where it sits
local function list(model: any): { any }
	local out = {}
	for _, p in env.unwrap(model):GetChildren() do
		if p:IsA("BasePart") and p:GetAttribute("GarbMesh") and not p:GetAttribute("GarbLeaving") then
			local fit = p:FindFirstChild("Fit")
			local limb = fit and fit.Part0
			local on = limb and limb.Parent == p.Parent
			table.insert(out, { name = string.format("%s %s %s", if on then limb.Name else "LOOSE", p:GetAttribute("GarbMesh"), p.Color:ToHex()), at = if on then limb.CFrame:ToObjectSpace(p.CFrame).Position else nil })
		end
	end
	return out
end
local function sheet(model: any): { [string]: number }
	local out = {}
	for _, p in env.unwrap(model):GetChildren() do
		if p:IsA("BasePart") and p:GetAttribute("GarbMesh") and not p:GetAttribute("GarbLeaving") then
			local fit = p:FindFirstChild("Fit")
			local limb = fit and fit.Part0
			local line
			if limb and limb.Parent == p.Parent then
				local at = limb.CFrame:ToObjectSpace(p.CFrame).Position
				line = string.format("%s %s %s %.1f %.1f %.1f", limb.Name, p:GetAttribute("GarbMesh"), p.Color:ToHex(), at.X + 40, at.Y + 40, at.Z + 40)
			else
				line = "LOOSE " .. tostring(p:GetAttribute("GarbMesh"))
			end
			out[line] = (out[line] or 0) + 1
		end
	end
	return out
end
-- the same life's body, built from nothing
local function fresh(): any
	local life = rig.life
	local o = OneLook.opts(sim:appearance(life))
	o.weapon, o.name = false, "Fresh"
	return R6Rig.build(life.r6, o)
end
-- what the walking body has too much or too little of (nil: they are the same)
local function unlike(): string?
	local new = fresh()
	local a, b = list(player.Character), list(new)
	new:Destroy()
	local out = {}
	for _, x in b do
		local hit = nil
		for i, y in a do
			if y.name == x.name and y.at and x.at and (y.at - x.at).Magnitude < 0.03 then
				hit = i
				break
			end
		end
		if hit then
			table.remove(a, hit)
		else
			table.insert(out, "missing " .. x.name)
		end
	end
	for _, y in a do
		table.insert(out, "left over " .. y.name)
	end
	table.sort(out)
	return if #out > 0 then #out .. " pieces: " .. table.concat(out, "; ") else nil
end
local function weapon(): number
	local n = 0
	for _, d in env.unwrap(player.Character):GetDescendants() do
		if d:GetAttribute("WeaponWrist") or d:GetAttribute("WeaponPart") or d.Name == "Weapon" then
			n += 1
		end
	end
	return n
end
local function pieces(): number
	local n = 0
	for _, p in env.unwrap(player.Character):GetChildren() do
		n += if p:IsA("BasePart") then 1 else 0
	end
	return n
end
local bad: { [string]: { string } } = {}
local function note(part: string, id: string, why: any)
	if why then
		bad[part] = bad[part] or {}
		table.insert(bad[part], id .. ": " .. string.sub(tostring(why), 1, 260))
	end
end
local function say(part: string, text: string)
	check(bad[part] == nil, text, bad[part] and (#bad[part] .. " of them. " .. table.concat(bad[part], " | ")))
	bad[part] = nil
end
-- a Hunter in their own clothes: nothing on but what they carry
local OWN = { skin = "tan", hair = "k_ponytail", hairDye = "red", top = "hoodie", topColor = "teal", bottom = "jeans", bottomColor = "denim", shoes = "sneakers", gloves = "none", headwear = "none", extra = "none", back = "none", armor = "none" }
local function begin(class: string, rank: number)
	rig.onDress = nil
	rig.dress({ class = class, rank = rank, kind = "typical" })
	local life = rig.life
	life.age = math.max(30, life.age)
	S.handlers.r6Save(player, session, { look = Looks.clean(OWN) })
	for slot in life.gear do
		if slot ~= "weapon" then
			life.gear[slot] = nil
		end
	end
	life.stash, life.wardrobe, life.wearHidden = {}, {}, nil
	tick(2.5)
end
local function body(): (any, any)
	return player.Character, player.Character:FindFirstChildOfClass("Humanoid")
end
-- (what server/init.luau's handlers do, in the same order: the life's own action, then the body. The
-- buttons themselves are pressed in `game`, at the end)
local function act(fn: (any) -> (any, string?)): any
	local report, err = fn(rig.life)
	if report then
		S.HunterLive.refreshGear(player, session)
	end
	return { ok = report ~= nil, error = err }
end
local function equip(id: string): any
	local life = rig.life
	if not table.find(life.stash, id) and life.gear.armor ~= id then
		table.insert(life.stash, id)
	end
	return act(function()
		return sim:equipGear(life, id)
	end)
end
local function wear(what: string, payload: any): any
	return act(function(life)
		return env.pack.wearables.act(sim, life, what, payload)
	end)
end
local SUITS = {}
for id in GarbSets.WORN_ARMOR do
	if env.pack.gear[id] then
		table.insert(SUITS, id)
	end
end
table.sort(SUITS)
-- one piece for every place of the Gear page, the best this Hunter may wear
local function pieceFor(slot: any, class: string, rank: number, n: number): any
	local list = {}
	for _, w in Wear.list do
		if w.slot == slot.kind and w.grade <= rank and (w.class == "any" or w.class == class) and env.pack.gear[w.id] then
			table.insert(list, w)
		end
	end
	table.sort(list, function(a, b)
		return if a.grade ~= b.grade then a.grade > b.grade else a.id < b.id
	end)
	return list[math.min(n, #list)]
end

if HALF ~= "gate" then
	print("1. every armor there is, put on in the street")
	begin("fighter", 5)
	do
		local was, hum = body()
		local arms = weapon()
		check(#SUITS >= 20 and unlike() == nil and arms > 0, #SUITS .. " armors to try on, by somebody in their own clothes with a weapon", unlike())
		local bare = sheet(player.Character)
		for _, id in SUITS do
			local r = equip(id)
			note("ok", id, if not r or r.ok == false then r and r.error or "no answer" else nil)
			note("dressed", id, unlike())
			local ch, h = body()
			note("body", id, if ch ~= was or h ~= hum then "another body" elseif weapon() < arms then "the weapon is gone" else nil)
			local shows = false
			local has = sheet(player.Character)
			for line in has do
				shows = shows or bare[line] == nil
			end
			note("seen", id, if not shows then "nobody can see it" else nil)
			tick(0.6)
			note("later", id, unlike())
		end
		say("ok", "each one goes on")
		say("dressed", "and is on the body before the answer is back: exactly what a new body would wear")
		say("seen", "and it can be seen: something is worn that wasn't before")
		say("body", "on the same body, the weapon still in hand")
		say("later", "and nothing changes about it after that")
		act(function(life)
			return sim:dropGear(life, "armor")
		end)
		check(rig.life.gear.armor == nil and unlike() == nil, "taken off: their own clothes, at once", unlike())
	end

	print("2. every place of the Gear page")
	do
		local was = body()
		local n = 0
		for _, slot in Wear.SLOTS do
			local w = pieceFor(slot, "fighter", 5, 1)
			if not w then
				note("wear", slot.id, "nothing to put on there")
				continue
			end
			n += 1
			local before = sheet(player.Character)
			rig.life.wardrobe = { w.id }
			local r = wear("equip", { id = w.id, slot = slot.id })
			note("wear", slot.id, if not r or r.ok == false then w.id .. ": " .. tostring(r and r.error) else unlike())
			note("attr", slot.id, if not string.find(env.unwrap(player.Character):GetAttribute("Wearables") or "", w.id, 1, true) then w.id .. " isn't said of the body" else nil)
			local worn = sheet(player.Character)
			local same = true
			for line in worn do
				same = same and before[line] ~= nil
			end
			note("shows", slot.id, if same then w.id .. " can't be seen" else nil)
			wear("hide", { slot = slot.id, on = true })
			note("hide", slot.id, unlike())
			wear("hide", { slot = slot.id, on = false })
			note("hide", slot.id, unlike())
			wear("remove", { slot = slot.id })
			note("off", slot.id, unlike())
			tick(0.6)
			local now = sheet(player.Character)
			for line, k in before do
				note("off", slot.id, if now[line] ~= k then "not as it was: " .. line else nil)
			end
		end
		say("wear", "a piece in each of the " .. n .. " places, on the body at once")
		say("shows", "and every one of them can be seen")
		say("attr", "and named on it")
		say("hide", "hidden and shown again, at once")
		say("off", "taken off, and the body is as it was")
		check(body() == was, "the same body all along")
	end

	print("3. it counts at once")
	do
		local PW = S.HunterLive.power
		local _, hum = body()
		local life = rig.life
		local more, less = nil, nil
		for _, w in Wear.list do
			local v = w.wear and tonumber(w.wear.vit) or w.stats and tonumber(w.stats.vitality) or 0
			if env.pack.gear[w.id] and w.grade <= 5 and (w.class == "any" or w.class == "fighter") then
				life.gear[w.slot] = nil
				if v and v > 0 and (not more or v > more.v) then
					more = { w = w, v = v }
				end
			end
		end
		tick(1.5)
		local h0 = hum.MaxHealth
		check(math.abs(h0 - PW.health(session)) < 1, "Health as it should be to begin with", h0 .. " / " .. PW.health(session))
		-- (anything that gives Health: tried on one after the other until the number moves)
		local moved = nil
		for _, w in Wear.list do
			if env.pack.gear[w.id] and w.grade <= 5 and w.grade >= 4 and (w.class == "any" or w.class == "tanker" or w.class == "fighter") and w.slot ~= "ear" and w.slot ~= "ring" then
				life.wardrobe = { w.id }
				local at = hum.MaxHealth
				local share = hum.Health / hum.MaxHealth
				local r = wear("equip", { id = w.id })
				if r and r.ok ~= false then
					local is = PW.health(session)
					note("health", w.id, if math.abs(hum.MaxHealth - is) >= 1 then string.format("%.0f on the body, %.0f by the numbers", hum.MaxHealth, is) else nil)
					note("health", w.id, if math.abs(hum.Health / hum.MaxHealth - share) > 0.02 then "the share of it changed" else nil)
					if math.abs(hum.MaxHealth - at) >= 1 then
						moved = (moved or 0) + 1
					end
				end
			end
		end
		say("health", "the body's Health is the numbers' the moment a piece goes on")
		check((moved or 0) >= 3, "and pieces do change it", moved or 0)
		-- (how fast they go: the one rule, with their Agility in it, whatever goes on or comes off)
		life.stats.agility = 260
		PW.clear(life)
		local slow, fast = math.huge, 0
		local wrong = {}
		for _, id in { "vault_mantle4", "gw_raid_vest", false, "vault_mantle4", false } do
			if id then
				life.stash = life.stash or {}
				if not table.find(life.stash, id) then
					table.insert(life.stash, id)
				end
				S.sim:equipGear(life, id)
			else
				life.gear.armor = nil
			end
			S.HunterLive.refreshGear(player, session)
			tick(1.2)
			local due = PW.pace(session, life)
			slow, fast = math.min(slow, hum.WalkSpeed), math.max(fast, hum.WalkSpeed)
			if math.abs(hum.WalkSpeed - due) > 0.05 then
				table.insert(wrong, string.format("%s: walks at %.1f, not %.1f", tostring(id), hum.WalkSpeed, due))
			end
		end
		check(#wrong == 0 and PW.run(life) > 0.1, string.format("their Agility counts for how fast they walk in every armor (%.1f to %.1f)", slow, fast), table.concat(wrong, "; "))
	end

	print("4. every other way")
	begin("mage", 4)
	do
		local life = rig.life
		local was = body()
		for _, slot in Wear.SLOTS do
			local w = pieceFor(slot, "mage", 4, 1)
			if w and not table.find(life.wardrobe, w.id) then
				table.insert(life.wardrobe, w.id)
			end
		end
		local r = wear("best", { id = "all" })
		check(r and r.ok ~= false and unlike() == nil, "PUT ON THE BEST: every place at once", (r and r.error or "") .. " " .. tostring(unlike()))
		equip("vault_mantle4")
		act(function()
			return sim:saveLoadout(life, 1)
		end)
		equip("vault_shell3")
		check(unlike() == nil, "another suit over it", unlike())
		local u = act(function()
			return sim:useLoadout(life, 1)
		end)
		check(u and u.ok ~= false and life.gear.armor == "vault_mantle4" and unlike() == nil, "a loadout, in one tap", tostring(u and u.error) .. " " .. tostring(life.gear.armor) .. " " .. tostring(unlike()))
		-- (a worn piece sold at the auction house, a gift, the mod menu: gear changed with nobody asking)
		life.gear.armor, life.gear.cape = nil, nil
		tick(1.2)
		check(unlike() == nil, "gone some other way (sold, taken): off the body within a second", unlike())
		life.gear.armor = "gw_wyvern_mail"
		tick(1.2)
		check(unlike() == nil and body() == was, "come some other way (a gift, the mod menu): on it within a second", unlike())
	end

	print("5. quick swaps")
	do
		local n0
		for i = 1, 30 do
			equip(if i % 2 == 0 then "vault_shell6" else "gw_plate")
			env.tick(0.1)
			if i == 10 then
				tick(1)
				n0 = pieces()
			end
		end
		tick(1)
		check(unlike() == nil, "thirty swaps in three seconds: no hole in the clothes", unlike())
		check(pieces() == n0, "and nothing piles up on the body", n0 .. " parts, then " .. pieces())
	end
end

if HALF ~= "street" then
	print("6. in a real Gate")
	begin("tanker", 4)
	do
		local HW = req(shared.Engine.HunterWorld)
		local D = S.HunterLive.dungeons
		local life = rig.life
		equip("vault_shell2")
		local street = player.Character
		life.flags.awakened = true
		HW.state(life).mode = "normal"
		HW.state(life).counts = HW.state(life).counts or {}
		HW.state(life).counts.raids = 5
		local card = "hw_raid_B"
		local inc = HW.spawn(life, { cfg = HW.config(env.pack), mode = select(2, HW.modeOf(sim, life)), year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = 4 })
		inc.n = (HW.state(life).serial or 0) + 1
		inc.rank, inc.readRank, inc.kind = 4, 4, "gate"
		life.pending, life.queue, life.scheduled = nil, {}, {}
		HW.queueCard(sim, life, card, inc, "raider")
		sim:advance(life, sim.newReport(), true)
		local go = nil
		for i, c in sim.eventsById[card].choices do
			go = if c.go then i else go
		end
		sim:choose(life, go, nil)
		local went = D.enter(player, session)
		tick(1)
		local inside = player.Character
		check(went and D.of(player) ~= nil and inside ~= street, "they walk into a real Gate", went)
		check(unlike() == nil, "in what they put on outside", unlike())
		local _, hum = body()
		hum.Health = math.floor(hum.MaxHealth * 0.5)
		for _, id in { "vault_shell5", "gw_bear_coat", "vault_mantle6", "gw_captain_harness" } do
			local r = equip(id)
			note("gate", id, if not r or r.ok == false then tostring(r and r.error) else unlike())
			note("place", id, if player.Character ~= inside or D.of(player) == nil then "put somewhere else" else nil)
			note("place", id, if hum.Health > hum.MaxHealth * 0.62 then string.format("it healed them: %.0f of %.0f", hum.Health, hum.MaxHealth) else nil)
			tick(0.3)
		end
		local cape = pieceFor({ kind = "cape" }, "tanker", 4, 1)
		life.wardrobe = { cape and cape.id }
		local r = cape and wear("equip", { id = cape.id })
		note("gate", "a cape", if not r or r.ok == false then tostring(r and r.error) else unlike())
		say("gate", "armor and a cape put on in there: on the body at once")
		say("place", "and they stand where they stood, no better and no worse")
		local inst = D.of(player)
		if inst then
			pcall(D.abandon, inst)
			life.battle = nil
		end
	end

	print("7. under a Monarch's outfit")
	do
		local Subs, Crowns = req(shared.Hunter.Subclasses), req(shared.Hunter.Crowns)
		local sub = "bulwark"
		local class = Subs.byId[sub].class
		rig.onDress = function(_life, st, _o)
			local P = rig.P
			local goal = Subs.byId[sub].node
			st.alloc[class] = {}
			local from: { [string]: any }, queue = {}, {}
			for _, id in P.trees[class].nodes do
				if P.nodes[id].root then
					from[id] = true
					table.insert(queue, id)
				end
			end
			while #queue > 0 and not from[goal] do
				local at = table.remove(queue, 1) :: string
				for _, id in P.nodes[at].links do
					if not from[id] and (id == goal or not Subs.byNode[id]) and P.nodes[id].tree == class then
						from[id] = at
						table.insert(queue, id)
					end
				end
			end
			local way, at = {}, goal
			while type(at) == "string" do
				table.insert(way, 1, at)
				at = from[at]
			end
			for _, id in way do
				P.allocate(st, class, id)
			end
		end
		rig.dress({ class = class, rank = 6, kind = "typical", up = 3, sub = sub })
		local life = rig.life
		life.age = 30
		S.handlers.r6Save(player, session, { look = Looks.clean(OWN) })
		life.flags.crownPath, life.flags.ownClothes = sub, nil
		life.stash = {}
		S.handlers.hwLadder(player, session, {})
		tick(2.5)
		local ch = env.unwrap(player.Character)
		check(Crowns.rows[sub] ~= nil and ch:GetAttribute("CrownSet") == sub and unlike() == nil, "a Monarch in the crown's outfit", tostring(ch:GetAttribute("CrownSet")) .. " " .. tostring(unlike()))
		equip("vault_shell6")
		check(ch:GetAttribute("CrownSet") == sub and unlike() == nil, "armor under it changes nothing to see", unlike())
		S.handlers.hwCrownWear(player, session, { on = false })
		check(ch:GetAttribute("CrownSet") == nil and unlike() == nil, "WEAR MY OWN CLOTHES: the armor is there at once", unlike())
		equip("gw_wyrmbone")
		check(unlike() == nil, "and another one over their clothes", unlike())
		S.handlers.hwCrownWear(player, session, { on = true })
		check(ch:GetAttribute("CrownSet") == sub and unlike() == nil, "and the outfit goes on again", unlike())
	end
end
print(if failed == 0 then "ALL OK" else failed .. " FAILED")
process.exit(if failed == 0 then 0 else 1)
