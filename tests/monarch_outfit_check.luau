--[[
	A MONARCH'S OUTFIT GOES ON BY ITSELF (Hunter/CrownSets, server/HunterLive/CrownWear), on the live
	server. For each of the eighteen crowns:
	  1. the outfit is whole and its own: a crown, an armour and a mantle, every piece modelled, no two
	     Monarchs (and no S rank) wearing the same
	  2. crowned: the body in the street wears every piece, with its weapon still in hand
	  3. and still does after a new body, and in a Gate
	  4. WEAR MY OWN CLOTHES gives back exactly what they wore; WEAR MY CROWN puts it on again; the
	     choice and the outfit are in the save, and the life's screens draw the same
	  5. another crown: the other outfit, nothing left of the first
	  6. the wardrobe: locked until the crown is held, owned after, and a save never takes it off
	  7. a rank from the mod menu or the Leveler: its set is owned at once
	Run: lune run tests/monarch_outfit_check          (all)     -- blade_master  (one)
]]
local process = require("@lune/process")
local serde = require("@lune/serde")
local Rig = require("./scaling_rig")
local rig = Rig.new({ cframe = true })
local env = rig.env
local player, session = rig.player, rig.session
local req = env.Loader.require
local Looks, CrownSets, GarbSets = req(env.shared.Hunter.Looks), req(env.shared.Hunter.CrownSets), req(env.shared.Hunter.GarbSets)
local Unlocks, Garb, Subs = req(env.shared.Hunter.Unlocks), req(env.shared.Hunter.Garb), req(env.shared.Hunter.Subclasses)
local Crowns = req(env.shared.Hunter.Crowns)
local ONE = nil
for _, a in process.args do
	if CrownSets.rows[a] then
		ONE = a
	end
end
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then " (" .. string.sub(tostring(extra), 1, 500) .. ")" else ""))
	if not ok then
		failed += 1
	end
end

print("1. eighteen outfits, each its own")
do
	local holes, twice, seen = {}, {}, {}
	local n = 0
	for id in Crowns.rows do
		n += 1
		local m = CrownSets.rows[id]
		if not m or m.cls ~= Subs.byId[id].class or m.title ~= Subs.byId[id].monarch.title then
			table.insert(holes, id .. ": no outfit, or not this Monarch's")
			continue
		end
		for _, f in { "top", "bottom", "shoes", "gloves", "armor", "headwear", "back" } do
			if m.look[f] == nil or m.look[f] == "none" or not Looks.find(Looks.FIELDS[f], m.look[f]) then
				table.insert(holes, id .. " " .. f .. " " .. tostring(m.look[f]))
			end
		end
		for _, f in { "topColor", "trim", "bottomColor", "armorColor", "backColor" } do
			if not Looks.color("PALETTE", m.look[f]) then
				table.insert(holes, id .. " " .. f .. " " .. tostring(m.look[f]))
			end
		end
		for kind, list in { head = m.head, armor = m.armor, back = m.back } do
			local names = {}
			for _, r in list do
				table.insert(names, r[1])
				if not Garb.info(r[1]) then
					table.insert(holes, id .. " " .. r[1] .. " isn't modelled")
				end
			end
			table.sort(names)
			local key = kind .. " " .. table.concat(names, " ")
			if seen[key] and kind ~= "armor" then
				table.insert(twice, id .. " and " .. seen[key] .. ": " .. key)
			end
			seen[key] = id
		end
	end
	check(n == 18 and #CrownSets.order == 18, "eighteen crowns, eighteen outfits", n .. "/" .. #CrownSets.order)
	check(#holes == 0, "every outfit is whole", table.concat(holes, "; "))
	check(#twice == 0, "no two share a crown or a mantle", table.concat(twice, "; "))
end

-- ── the live Hunter ─────────────────────────────────────────────────────────
local function tick(n: number)
	for _ = 1, math.max(1, math.floor(n * 10 + 0.5)) do
		env.tick(0.1)
	end
	env.flush()
end
local function be(sub: string, up: number)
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
	rig.dress({ class = class, rank = 6, kind = "typical", up = up, sub = sub })
end
-- what a body wears: { [piece] = count }, the ones on their way off left out
local function worn(): { [string]: number }
	local out = {}
	for _, p in env.unwrap(player.Character):GetChildren() do
		if p:IsA("BasePart") and p:GetAttribute("GarbMesh") and not p:GetAttribute("GarbLeaving") then
			local name = string.match(p:GetAttribute("GarbMesh"), "^[%w_]+")
			local fit = p:FindFirstChild("Fit")
			-- (on this body's own limb, where it belongs)
			if fit and fit.Part0 and fit.Part0.Parent == p.Parent then
				out[name] = (out[name] or 0) + 1
			else
				out["LOOSE " .. name] = 1
			end
		end
	end
	return out
end
local function sheet(): string
	local list = {}
	for _, p in env.unwrap(player.Character):GetChildren() do
		if p:IsA("BasePart") and p:GetAttribute("GarbMesh") and not p:GetAttribute("GarbLeaving") then
			local limb = p:FindFirstChild("Fit").Part0
			local at = limb.CFrame:ToObjectSpace(p.CFrame).Position
			table.insert(list, string.format("%s %s %s %.1f %.1f %.1f", limb.Name, p:GetAttribute("GarbMesh"), p.Color:ToHex(), at.X + 40, at.Y + 40, at.Z + 40))
		end
	end
	table.sort(list)
	return table.concat(list, "\n")
end
local function missing(id: string): string?
	local has = worn()
	local m = CrownSets.rows[id]
	local out = {}
	for _, list in { m.head, m.armor, m.back, GarbSets.shoes(m.look.shoes), GarbSets.gloves(m.look.gloves) } do
		for _, r in list do
			if not has[r[1]] then
				table.insert(out, r[1])
			end
		end
	end
	for name in has do
		if string.sub(name, 1, 6) == "LOOSE " then
			table.insert(out, name)
		end
	end
	if env.unwrap(player.Character):GetAttribute("CrownSet") ~= id then
		table.insert(out, "CrownSet is " .. tostring(env.unwrap(player.Character):GetAttribute("CrownSet")))
	end
	return if #out > 0 then table.concat(out, " ") else nil
end
local function leftOf(id: string, now: string?): string?
	local has, out = worn(), {}
	local keep = {}
	for _, r in if now then CrownSets.rows[now].armor else {} do
		keep[r[1]] = true
	end
	for _, r in if now then CrownSets.rows[now].back else {} do
		keep[r[1]] = true
	end
	for _, r in if now then CrownSets.rows[now].head else {} do
		keep[r[1]] = true
	end
	for _, r in CrownSets.rows[id].head do
		if has[r[1]] and not keep[r[1]] then
			table.insert(out, r[1])
		end
	end
	return if #out > 0 then table.concat(out, " ") else nil
end
-- the joints that move a body: the same six (and each where it was) after any change of clothes
local JOINTS = { "RootJoint", "Neck", "Left Shoulder", "Right Shoulder", "Left Hip", "Right Hip" }
local function joints(): { [string]: any }
	local out = {}
	for _, d in env.unwrap(player.Character):GetDescendants() do
		if d:IsA("Motor6D") and table.find(JOINTS, d.Name) then
			out[d.Name] = d
			out.n = (out.n or 0) + 1
		end
	end
	return out
end
local function jointsKept(before: { [string]: any }): string?
	local now = joints()
	if before.n ~= 6 or now.n ~= 6 then
		return tostring(before.n) .. " joints before, " .. tostring(now.n) .. " after"
	end
	for _, name in JOINTS do
		local j = now[name]
		if j ~= before[name] then
			return name .. " was replaced"
		elseif not (j.Part0 and j.Part1 and j.Part0.Parent and j.Part1.Parent) or j.Enabled == false then
			return name .. " doesn't hold its limb"
		end
	end
	return nil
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
local S = env.S
local U = S.HunterLive.upgrades or S.HunterLive.power.upgrades
local bad: { [string]: { string } } = {}
local function note(part: string, id: string, why: any)
	if why then
		bad[part] = bad[part] or {}
		table.insert(bad[part], id .. ": " .. string.sub(tostring(why), 1, 160))
	end
end
-- home and out again: a new body
local function newBody()
	S.handlers.hwWalk(player, session, { on = false })
	tick(0.5)
	rig.life.pending, rig.life.battle, rig.life.run, rig.life.duel = nil, nil, nil, nil
	local r = S.handlers.hwWalk(player, session, { on = true })
	assert(r.ok and player.Character, "no body to look at: " .. tostring(r.error))
	tick(0.5)
end
local ORDER = if ONE then { ONE } else CrownSets.order
local OWN = { skin = "tan", hair = "k_ponytail", hairDye = "red", top = "hoodie", topColor = "teal", bottom = "jeans", bottomColor = "denim", shoes = "sneakers", gloves = "fingerless", headwear = "headphones", back = "pack", backColor = "brown", armor = "none" }
for _, id in ORDER do
	-- before the crown: their own clothes, everything of the crown locked
	be(id, 2)
	local life = rig.life
	life.flags.crownPath, life.flags.ownClothes = nil, nil
	local mine = Looks.clean(OWN)
	local res = S.handlers.r6Save(player, session, { look = mine })
	session.profile.Data.cosmetics = {}
	tick(0.3)
	S.handlers.hwWalk(player, session, { on = true })
	S.handlers.r6Save(player, session, { look = mine })
	tick(2.5)
	local own = sheet()
	note("before", id, if player.Character:GetAttribute("CrownSet") then "wears a crown at SS+" else nil)
	local trying = S.handlers.r6Save(player, session, { look = Looks.wearSet(mine, CrownSets.rows[id]) })
	note("locked", id, if trying.look.headwear == "mon_" .. id then "the crown was kept before it was won" else nil)
	S.handlers.r6Save(player, session, { look = mine })
	tick(0.3)
	local kept = serde.encode("json", life.r6)
	local hp = player.Character:FindFirstChildOfClass("Humanoid")
	local body, arms = player.Character, weapon()
	local moves = joints()
	-- crowned: the record says SSS+, and the attributes follow (as Upgrades.upgrade does it)
	local st = session.profile.Data.hlProg
	st.up[Subs.byId[id].class] = 3
	life.flags.crownPath = id
	S.handlers.hwLadder(player, session, {}) -- (the upgrade's own sync: what a crowning, a spawn and the two-second look all call)
	tick(1)
	note("crowned", id, missing(id))
	note("body", id, if player.Character ~= body or player.Character:FindFirstChildOfClass("Humanoid") ~= hp then "the body was changed for another" elseif weapon() < arms then "the weapon was lost" else nil)
	note("joints", id, jointsKept(moves))
	note("own look", id, if serde.encode("json", life.r6) ~= kept then "the life's own look was changed" else nil)
	local get = S.handlers.r6Get(player, session, {})
	note("owned", id, if not (get.crown and get.crown.id == id and get.crown.on) then "r6Get doesn't say so" elseif not get.owned[Unlocks.crownKey(id)] or not Unlocks.owns(get.owned, "back", "mon_" .. id) then "not owned" else nil)
	local held = S.handlers.r6Save(player, session, { look = Looks.wearSet(mine, CrownSets.rows[id]) })
	note("kept", id, if held.look.headwear ~= "mon_" .. id or held.look.armor ~= "mon_" .. id or held.look.top ~= CrownSets.rows[id].look.top then "a save took the outfit off" else nil)
	S.handlers.r6Save(player, session, { look = mine })
	-- a new body
	newBody()
	note("respawn", id, missing(id))
	-- off, exactly as they were; and on again
	moves = joints()
	S.handlers.hwCrownWear(player, session, { on = false })
	tick(1)
	note("joints", id, jointsKept(moves))
	note("off", id, if sheet() ~= own then "their own clothes came back different" else nil)
	note("saved off", id, if not life.flags.ownClothes or env.sim:appearance(life).crown ~= nil then "the choice isn't in the save" else nil)
	S.handlers.hwCrownWear(player, session, { on = true })
	tick(1)
	note("joints", id, jointsKept(moves))
	note("on", id, missing(id))
	-- saved and loaded: the flags alone say it, and the life's screens draw it
	local copy = serde.decode("json", serde.encode("json", { flags = life.flags, r6 = life.r6 }))
	life.flags, life.r6 = copy.flags, copy.r6
	for _, hook in S.helloHooks or {} do
		pcall(hook, player, session)
	end
	note("loaded", id, if env.sim:appearance(life).crown ~= id then "the life's screens don't draw it" else nil)
	newBody()
	note("loaded", id, missing(id))
end
local function say(part: string, text: string)
	check(bad[part] == nil, text, bad[part] and table.concat(bad[part], "; "))
end
print("2. crowned, in the street")
say("before", "no crown, no outfit")
say("crowned", "every piece goes on by itself")
say("body", "on the same body: its health and its weapon stay")
say("joints", "and the same six joints: walking, running and swings go on as they were")
say("own look", "the life's own look isn't touched")
print("3. it stays on")
say("respawn", "on a new body")
do
	-- in a Gate, and with another crown
	local id = ONE or "bulwark"
	local other = if id == "venom_dancer" then "arcanist" else "venom_dancer"
	be(id, 3)
	rig.life.flags.crownPath, rig.life.flags.ownClothes = id, nil
	S.handlers.hwWalk(player, session, { on = true })
	tick(2.5)
	-- (a real Gate, taken from its card and walked into: Dungeon builds a new body at its door)
	local life = rig.life
	local HW, sim = req(env.shared.Engine.HunterWorld), env.sim
	local D = S.HunterLive.dungeons
	local street = player.Character
	life.flags.awakened = true
	HW.state(life).mode = "normal"
	HW.state(life).counts = HW.state(life).counts or {}
	HW.state(life).counts.raids = 5 -- (not their first)
	local card = "hw_raid_S"
	local inc = HW.spawn(life, { cfg = HW.config(env.pack), mode = select(2, HW.modeOf(sim, life)), year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = 6 })
	inc.n = (HW.state(life).serial or 0) + 1
	inc.rank, inc.readRank, inc.kind = 6, 6, "gate"
	life.pending, life.queue, life.scheduled = nil, {}, {}
	HW.queueCard(sim, life, card, inc, "raider")
	sim:advance(life, sim.newReport(), true)
	local go = nil
	for i, c in sim.eventsById[card].choices do
		go = if c.go then i else go
	end
	local _, why = sim:choose(life, go, nil)
	check(life.battle ~= nil, "a raid is taken", tostring(life.pending) .. " " .. tostring(why))
	local went = D.enter(player, session)
	tick(1)
	check(went and D.of(player) ~= nil and player.Character ~= street, "they walk into a real Gate, in a new body", went)
	check(missing(id) == nil, "and the outfit is on in there", missing(id))
	tick(3)
	check(missing(id) == nil, "and stays on", missing(id))
	local inst = D.of(player)
	if inst then
		pcall(D.abandon, inst)
		life.battle = nil
	end
	newBody()
	check(missing(id) == nil, "and back in the street after it", missing(id))
	print("5. another crown")
	env.advance(20)
	local r = S.handlers.hwMonarch(player, session, { path = other })
	tick(1)
	check(r.ok, "the crown is changed", r.error)
	check(missing(other) == nil and leftOf(id, other) == nil, "the other outfit, and nothing of the first", tostring(missing(other)) .. " / " .. tostring(leftOf(id, other)))
end
print("4. off and on")
say("off", "their own clothes come back exactly")
say("saved off", "the choice is saved")
say("on", "and the crown goes on again")
say("loaded", "a life loaded wears it, on its screens and in the street")
print("6. the wardrobe")
say("locked", "locked before the crown")
say("owned", "owned with it")
say("kept", "a save never takes it off again")
print("7. a rank from anywhere")
do
	local lost = {}
	for _, cls in Looks.CLASSES do
		if not Looks.gearSet(cls.id, 1) then
			continue
		end
		for rank = 1, 6 do
			rig.onDress = nil
			rig.dress({ class = cls.id, rank = rank, kind = "typical" })
			session.profile.Data.cosmetics = {}
			for _, set in Looks.gearSets(cls.id, rank) do
				local r = S.handlers.r6Save(player, session, { look = Looks.wearSet(Looks.clean(OWN), set) })
				for _, f in { "top", "bottom", "shoes", "gloves", "headwear", "extra", "back", "armor" } do
					if (set.look[f] or "none") ~= "none" and r.look[f] ~= set.look[f] then
						table.insert(lost, set.name .. " " .. f)
					end
				end
			end
		end
	end
	check(#lost == 0, "whoever has the rank keeps its set, all three lines, E to S", table.concat(lost, "; "))
end
print(if failed == 0 then "ALL OK" else failed .. " FAILED")
process.exit(if failed == 0 then 0 else 1)
