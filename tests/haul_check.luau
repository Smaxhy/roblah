--[[
	WHAT A CLEARED GATE PAYS AND SHOWS (server/HunterLive/ClearHaul, client/UI/HaulCard), on the real
	server and client.
		lune run tests/haul_check [phone] [look DIR]     (look: a dump of each screen, for a picture)
]]
local process = require("@lune/process")
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
local Loader = require("./loader")
States.pack = "BitLeveling"
-- (lune run tests/haul_check phone: the same walk at a phone's size)
local DEVICE = require("@lune/process").args[1] or "pc"
local dumps: { [string]: string } = {} -- (written at the end: writing a file waits, and the rig's clock can't)
local LOOK = if process.args[2] == "look" then process.args[3] else nil
local h = Rig.boot(DEVICE, { pack = "BitLeveling" })
local fails, finished = 0, false
local function check(ok: any, what: string, detail: any?)
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end

Rig.run(h, function()
	for _, s in States.list do
		if not States.forPack(s, "BitLeveling") then
			continue
		end
		pcall(h.dismissDaily)
		pcall(s.run, h)
		h.wait(s.settle or 0.6)
		if s.name == "hud" then
			break
		end
	end
	h.waitFor(function()
		return h.state.life ~= nil and h.state.life.alive
	end, 30, "no life after the birth")
	h.wait(2)
	pcall(h.dismissDaily)
	h.admin({ op = "stat", stat = "age", value = 24 })
	h.admin({ op = "rank", rank = 1 })
	h.clearPending()
	h.closeSheets()
	local S = h.S
	local me = nil
	for p in S.sessions do
		me = p
	end
	local V3, CF = h.roblox.Vector3, h.roblox.CFrame
	local Map = h.require(h.serverRoot.HunterLive.Map)
	-- (the rig has no ground to hit and no remote back to the server: both, here)
	local ground = nil
	Loader.globals.TestRaycast = function(from: any, dir: any)
		if ground and dir.Y < -100 then
			return { Position = V3.new(from.X, ground, from.Z), Normal = V3.new(0, 1, 0), Distance = from.Y - ground, Instance = nil }
		end
		return nil
	end
	local sent = {}
	h.roblox.implementMethod("RemoteEvent", "FireServer", function(_, action: any)
		table.insert(sent, action)
		if action == "leaveDungeon" then
			S.HunterLive.dungeons.leave(me)
		end
	end)
	local HL = h.require(h.clientRoot.HunterLive)
	h.vtask.spawn(function()
		local ok, err = pcall(HL.start)
		if not ok then
			check(false, "client/HunterLive starts", err)
		end
	end)
	h.vtask.spawn(function()
		local ok, err = pcall(h.require(h.clientRoot.Movement).start)
		if not ok then
			check(false, "client/Movement starts", err)
		end
	end)
	h.wait(1.5)
	local Sim = h.require(h.sharedRoot.Engine.Sim)
	local function lifeNow()
		return S.sessions[me].profile.Data.life
	end
	local function human()
		local ch = me.Character
		return ch and ch:FindFirstChildOfClass("Humanoid"), ch
	end
	local function fall()
		local hum = human()
		if not hum then
			return check(false, "a body to fall with")
		end
		hum.Health = 0
		hum.Died:Fire()
		h.wait(1)
	end
	local function city()
		h.actions.walkCity()
		h.waitFor(function()
			return HL.walking == true and me.Character ~= nil
		end, 20, "never got into the city")
		h.wait(1)
		h.call("hwGuildHome", { op = "return" }) -- (out of the flat's door)
		h.wait(0.5)
		me.Character:PivotTo(CF.new((Map.spawns[2] or Map.spawns[1]) + V3.new(14, 3, 6)))
		ground = me.Character.PrimaryPart.Position.Y - 3
	end
	local function fresh(diff: string)
		local l = lifeNow()
		l.alive, l.livesUsed, l.difficulty, l.savedOnce, l.battle, l.pending, l.death = true, nil, diff, true, nil, nil, nil
		l.stats.health = 90
	end

	print("1. the grade")
	local G = h.require(h.sharedRoot.Hunter.ClearGrade)
	local function g(seconds, taken, falls)
		return (G.of({ rooms = 3, seconds = seconds, taken = taken, health = 500, falls = falls }))
	end
	local par = G.par(3)
	check(g(par * 0.8, 200, 0) == "S", "fast, clean and standing: S")
	check(g(par * 2.5, 200, 0) == "B" and g(par * 0.8, 200, 1) == "A", "slow and clean is B, a fall costs an S", g(par * 2.5, 200, 0) .. g(par * 0.8, 200, 1))
	check(g(par * 3, 5000, 2) == "D", "slow, battered and fell: D")
	local last = 1
	for _, k in G.LETTERS do
		check(G.BONUS[k] < last, k .. " pays less than the one over it")
		last = G.BONUS[k]
	end
	check(G.streak(1) == 0 and G.streak(3) == 0.1 and G.streak(99) == 0.5, "a streak pays from the second Gate, up to half again")
	print("2. a Gate played to its end")
	fresh("crisis")
	city()
	local D = S.HunterLive.dungeons
	D.forceGoal = "clear"
	local Clears = {}
	local function look(name: string)
		if LOOK then
			dumps[name .. "_" .. DEVICE .. ".json"] = (Rig.dump(h, name, "haul_check"))
		end
	end
	local function enter(rank: number): any
		local inc = S.HunterLive.spawn({ rank = rank })
		h.wait(0.5)
		me.Character:PivotTo(CF.new(inc.pos + V3.new(6, 3, 6)))
		h.call("hwRespond", { id = inc.id })
		h.wait(0.6)
		h.call("raidChoice", { mode = "solo" })
		h.wait(1.5)
		return D.of(me)
	end
	local function play(rank: number, inside: (() -> ())?): any
		local inst = enter(rank)
		if not inst then
			return nil
		end
		if inside then
			inside()
		end
		for _ = 1, 600 do
			if inst.done then
				break
			end
			local room = inst.rooms[inst.at]
			if room then
				me.Character:PivotTo(CF.new(room.layout.center + V3.new(0, 3, 0)))
				for _, mm in room.monsters or {} do
					if D.hpOf(mm) > 0 then
						mm.hum.Health = 0
					end
				end
			end
			h.wait(0.5)
		end
		return inst
	end
	local function plate(): any
		for _, d in (h.gui.Parent):GetDescendants() do
			if d.Name == "Haul" then
				return d
			end
		end
		return nil
	end
	-- THE BOSS'S CHEST FIRST: nothing lies over it, and the plate comes once it's open and read
	local function hoard(inst: any): number?
		h.wait(5)
		if h.gui.Parent:FindFirstChild("Summary", true) then
			return nil
		end
		for _, c in table.clone(inst.chests or {}) do
			if c.big and not c.opened[me] then
				D.openChest(c, me)
			end
		end
		local t = 0
		while t < 30 and not plate() do
			h.wait(0.1)
			t += 0.1
			local pop = h.gui.Parent:FindFirstChild("ChestPop", true)
			local ok = t > 3 and pop and pop:FindFirstChild("Ok", true)
			if ok then
				ok.Activated:Fire() -- (read)
			end
		end
		return if plate() then t else nil
	end
	local Forge = h.require(h.sharedRoot.Hunter.Forge)
	local l = lifeNow()
	local c0, m0 = Forge.mats(l).crystals or 0, l.money
	local inst = play(1)
	check(inst and inst.done and inst.state == "won", "the Gate is cleared", inst and inst.state)
	h.wait(1)
	-- (one of its own; an enchanted boss, which this Gate can roll, leaves a rarer one beside it)
	local shut, own, more = 0, 0, ""
	for _, c in inst and inst.chests or {} do
		if c.big and not c.opened[me] then
			shut += 1
			own += if c.rare then 0 else 1
			more ..= " " .. tostring(c.rare)
		end
	end
	check(own == 1 and D.hoardsLeft(inst, me) == shut, "the boss leaves its chest", more)
	local after = inst and hoard(inst)
	check(after ~= nil and after >= 1, "nothing lies over the boss's chest; the plate comes once it's open", after)
	check(D.hoardsLeft(inst, me) == 0, "and it's yours")
	local clear = inst and inst.clears and inst.clears[me]
	check(clear and clear.haul, "the server graded it and wrote down the haul")
	if clear and clear.haul then
		check(clear.haul.crystals == (Forge.mats(l).crystals or 0) - c0 and clear.haul.crystals > 0, "the crystals it says are the crystals you got", clear.haul.crystals)
		check(clear.haul.money == l.money - m0, "and the money too", clear.haul.money .. " / " .. (l.money - m0))
		check(clear.haul.xpTo > clear.haul.xpFrom, "and it's worth XP")
		check(clear.first and clear.bonus.first and clear.streak == 1, "the first E-rank Gate of a life pays extra")
		local p = plate()
		check(p ~= nil, "the plate shows it")
		h.wait(6)
		p = plate()
		local pay = p and p:FindFirstChild("Pay")
		local n = pay and pay:FindFirstChild("CRYSTALS")
		check(n and n.Value.Text == "+" .. clear.haul.crystals, "counted up to the true number", n and n.Value.Text)
		check(p and p.Grade.Letter.Text == clear.grade and p.Grade.Letter.TextTransparency == 0, "with its grade stamped")
		local bar = p and p:FindFirstChild("Level")
		check(bar ~= nil, "and the level bar")
		local Miles, Prog = h.require(h.sharedRoot.Hunter.Milestones), h.require(h.sharedRoot.Hunter.Progression)
		local want = Miles.want((Prog.levelOf(clear.haul.xpTo)))
		check(want and bar and bar.Next.Text == string.format("Level %d: %s", want.level, want.text), "with the next big thing on the road, and at which level", bar and bar.Next.Text)
	end
	-- ── WHAT YOU GOT ──
	local pg = h.gui.Parent
	local function screen(name: string): any
		return pg:FindFirstChild(name, true)
	end
	local function card(): any
		local g = screen("GateCard")
		return g and g:FindFirstChild("Card")
	end
	local function words(root: any): string
		local out = {}
		for _, d in root and root:GetDescendants() or {} do
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then
				table.insert(out, d.Text)
			end
		end
		if root and root:IsA("TextButton") then
			table.insert(out, root.Text)
		end
		return table.concat(out, " | ")
	end
	local function crystals(root: any): string?
		local t = root and root:FindFirstChild("CRYSTALS", true)
		return t and t.Value.Text
	end
	local function up(want: boolean, seconds: number): any
		local t = 0
		while t < seconds and (card() ~= nil) ~= want do
			h.wait(0.1)
			t += 0.1
		end
		return card()
	end
	local function press(root: any, name: string): boolean
		local b = root and (if root.Name == name then root else root:FindFirstChild(name, true))
		if b then
			b.Activated:Fire()
			h.wait(0.3)
		end
		return b ~= nil
	end
	local Money = h.require(h.clientRoot.UI.Format)
	local GateCard, HaulCard = h.require(h.clientRoot.UI.GateCard), h.require(h.clientRoot.UI.HaulCard)
	local Scenes = h.require(h.clientRoot.Cinematics)

	print("3. the plate, a chest after the boss, and the card outside")
	look("plate")
	local chest = nil
	for _, c in inst.chests or {} do
		if not c.opened[me] then
			chest = c
		end
	end
	local lay = inst.rooms[#inst.rooms].layout
	chest = chest or D.spawnChest(inst, lay.center, lay.floorY, true)
	local m1 = l.money
	check(chest ~= nil and D.openChest(chest, me), "a chest opened with the plate already up")
	h.wait(1.5)
	local late = l.money - m1
	clear = inst.clears[me]
	check(late > 0 and clear.haul.money == l.money - m0, "is in the plate's count", late .. ", " .. clear.haul.money .. " / " .. (l.money - m0))
	h.wait(5)
	local p2 = plate()
	check(p2 and p2.Pay.EARNED.Value.Text == "+" .. Money.moneyShort(l.money - m0), "and on the plate you're looking at", p2 and p2.Pay.EARNED.Value.Text)
	D.leave(me)
	local c = up(true, 10)
	check(c ~= nil and string.find(words(c), "WHAT YOU GOT", 1, true) ~= nil, "out by the exit with the plate still up: the card comes", words(c))
	check(plate() ~= nil and #pg:GetDescendants() > 0 and c ~= nil and crystals(c) == "+" .. clear.haul.crystals, "with the same numbers, at once", c and words(c))
	local named = 0
	for _, d in c and c:GetDescendants() or {} do
		if d.Name == "Item" and d:FindFirstChild("Name", true) then
			named += 1
		end
	end
	check(c ~= nil and named >= 1 and string.find(words(c), "E-rank core", 1, true) ~= nil, "every thing by its name", named)
	look("card")
	h.wait(12)
	check(card() ~= nil, "it stays until it's answered")
	press(card(), "Ok")
	check(up(false, 2) == nil, "OK, and it's gone")
	h.wait(3)
	check(card() == nil, "for good")

	-- a good weapon and a poor one come out of the second Gate: the good one has EQUIP on the plate
	local Weapons = h.require(h.sharedRoot.Hunter.Weapons)
	local ids: { [number]: string } = {}
	for id, w in Weapons.byId do
		if l.flags["class_" .. tostring(w.class)] then
			ids[w.grade] = ids[w.grade] or id
		end
	end
	l.gear = l.gear or {}
	l.gear.weapon = Weapons.gearId(ids[1], 2)
	l.stash = {}
	h.admin({ op = "rank", rank = 3 })
	local good, better, poor = Weapons.gearId(ids[2], 3), Weapons.gearId(ids[3], 3), Weapons.gearId(ids[1], 1)
	inst = play(1, function()
		for _, id in { good, better, poor } do
			table.insert(l.stash, id)
		end
	end)
	clear = inst and inst.clears and inst.clears[me]
	check(clear and clear.streak == 2 and not clear.first, "a second one is two in a row, and no first-time pay twice", clear and clear.streak)
	hoard(inst)
	h.wait(7)
	local puts = {}
	for _, d in plate() and plate():GetDescendants() or {} do
		if d.Name == "Equip" and d:IsA("TextButton") then
			-- (a ring that came out of it, better than what you wear, has one of its own: only a weapon says its Power)
			local weapon = false
			for _, w in d.Parent:GetDescendants() do
				weapon = weapon or w:IsA("TextLabel") and string.find(w.Text, "Power ", 1, true) ~= nil
			end
			if weapon then
				table.insert(puts, d)
			end
		end
	end
	check(#puts == 1, "of three weapons only the best one, better than yours, has EQUIP on the plate", #puts)
	look("equip")
	if puts[1] then
		puts[1].Activated:Fire()
		h.wait(0.8)
		check(l.gear.weapon == better, "one press, and it's in your hand", l.gear.weapon)
		check(puts[1].Text == "ON YOU", "and the plate says so", puts[1].Text)
	end
	h.admin({ op = "rank", rank = 1 })
	h.clearPending()
	-- (the boss's hoard too, with the plate up. Left shut it comes along on the way out, and the card has more to say)
	D.takeHoard(me)
	h.wait(1.5)
	local sum = pg:FindFirstChild("Summary", true)
	-- (the X closes it and nothing else: you're still in there; the button is the way out)
	check(sum ~= nil and sum:FindFirstChild("Continue", true).Text == "LEAVE THE GATE" and press(sum, "Close"), "the plate read, and closed by its X")
	check(pg:FindFirstChild("Summary", true) == nil and D.of(me) == inst, "still in the Gate, with nothing in the way")
	D.leave(me)
	h.wait(5)
	check(card() == nil, "with nothing more since, nothing is said twice", words(card()))

	print("4. what you pick up, at once")
	local function lines(): { any }
		local out = {}
		for _, d in pg:GetDescendants() do
			if d.Name == "Pickup" and d:GetAttribute("Key") then
				table.insert(out, d)
			end
		end
		return out
	end
	inst = enter(1)
	h.wait(3)
	m0, c0 = l.money, Forge.mats(l).crystals
	Forge.gain(l, 3)
	l.money += 5
	h.wait(0.8)
	local got: { [string]: string } = {}
	for _, d in lines() do
		got[d:GetAttribute("Key")] = d.Count.Text
	end
	check(got.crystals == "+3" and got.money == "+" .. Money.moneyShort(5), "one small line each", (got.crystals or "none") .. ", " .. (got.money or "none"))
	Forge.gain(l, 2)
	h.wait(0.8)
	local n5 = 0
	for _, d in lines() do
		if d:GetAttribute("Key") == "crystals" then
			n5 += 1
			got.crystals = d.Count.Text
		end
	end
	check(n5 == 1 and got.crystals == "+5", "the same thing adds to its line", n5 .. ", " .. tostring(got.crystals))
	local total = pg:FindFirstChild("Got", true)
	check(total ~= nil and total.Visible and total.crystals.N.Text == "5", "the sum so far is in the Gate's corner plate", total and total.crystals.N.Text)
	look("pickup")
	h.wait(5)
	check(#lines() == 0, "and the lines are gone by themselves", #lines())

	print("5. however you leave")
	D.leave(me)
	c = up(true, 10)
	check(c ~= nil and string.find(words(c), "You walked out", 1, true) ~= nil and crystals(c) == "+5", "walking out early", words(c))
	check(pg:FindFirstChild("Summary", true) == nil, "one card, not two")
	look("out")
	press(card(), "Ok")
	h.wait(1)

	enter(1)
	h.wait(2)
	D.leave(me)
	c = up(true, 10)
	check(c ~= nil and string.find(words(c), "Nothing to carry out of this one.", 1, true) ~= nil, "with nothing: it says so in one line", words(c))
	press(card(), "Ok")
	h.wait(1)

	inst = enter(1)
	h.wait(2)
	Forge.gain(l, 4)
	D.finish(inst, "lost")
	c = up(true, 25)
	check(l.alive and c ~= nil and string.find(words(c), "You fell, and lived", 1, true) ~= nil and crystals(c) == "+4", "a Gate lost and lived through", words(c))
	press(card(), "Ok")
	h.wait(1)

	-- (the weapon of a whole story, among better finds: the first thing named, not "and 4 more, in your bag")
	do
		local gui = h.wrap(h.roblox.Instance.new("ScreenGui"))
		gui.Parent = pg
		local list = { { id = Weapons.gearId(ids[3], 3), kind = "item", name = "Better One", rank = 3, n = 1, better = true } }
		for i = 1, 3 do
			table.insert(list, { kind = "mat", name = "Thing " .. i, rank = 1, n = 1 })
		end
		table.insert(list, { id = Weapons.gearId("ga_manners", 2), kind = "item", name = "Good Manners", rank = 3, n = 1 })
		local made = HaulCard.new(gui, { grade = "S", parts = {}, haul = { money = 0, crystals = 0, items = {}, xpFrom = 0, xpTo = 0, list = list } }, { wide = true, z = 2, order = 1, most = 4, roomy = true })
		local items = gui:FindFirstChild("Items", true)
		local names = {}
		for _, slot in items and items:GetChildren() or {} do
			local n = slot:FindFirstChild("Name", true)
			table.insert(names, { y = slot.Position.Y.Offset, text = n and n.Text or "?" })
		end
		table.sort(names, function(a, b)
			return a.y < b.y
		end)
		check(made and names[1] and string.find(names[1].text, "Good Manners", 1, true) ~= nil and names[2] and string.find(names[2].text, "Better One", 1, true) ~= nil and #names == 4, "a weapon only one place has comes first, then what beats yours", (function()
			local said = {}
			for _, q in names do
				table.insert(said, q.text .. " " .. q.y)
			end
			return table.concat(said, ", ")
		end)())
		gui:Destroy()
	end

	print("6. never nothing")
	inst = enter(1)
	h.wait(2)
	Forge.gain(l, 7)
	local drawn = HaulCard.new
	HaulCard.new = function()
		error("broken on purpose")
	end
	D.leave(me)
	c = up(true, 10)
	check(c ~= nil and string.find(words(c), "Crystals: +7", 1, true) ~= nil, "the drawing broken: the same facts in words", words(c))
	HaulCard.new = drawn
	press(card(), "Ok")
	h.wait(1)
	inst = enter(1)
	h.wait(2)
	Forge.gain(l, 8)
	local whole = GateCard.draw
	GateCard.draw = function()
		error("broken on purpose")
	end
	D.leave(me)
	c = up(true, 10)
	check(c ~= nil and string.find(words(c), "Crystals: +8", 1, true) ~= nil, "the whole card broken: a plain one", words(c))
	GateCard.draw = whole
	press(card(), "Card")
	h.wait(1)

	print("7. the plate and the scene")
	m0 = l.money
	inst = enter(1)
	h.wait(2)
	-- (the rig has no camera to film with: the scene is said to be on, for as long as one lasts)
	local showing = Scenes.showing
	Scenes.showing = function()
		return true
	end
	D.finish(inst, "won")
	h.wait(2)
	check(pg:FindFirstChild("Summary", true) == nil, "GATE CLEARED plays first, with no plate behind it")
	Scenes.showing = showing
	h.wait(0.3)
	local g = pg:FindFirstChild("Summary", true)
	local host = g and g:FindFirstAncestorOfClass("ScreenGui")
	local pay = g and g:FindFirstChild("Pay", true)
	check(host ~= nil and host.Enabled and g.Visible and pay ~= nil and pay.CRYSTALS.Value.Text == "+0", "then the plate, on a screen that is on, from its first number", pay and pay.CRYSTALS.Value.Text)
	h.wait(5)
	-- walking into the light that leads out, no key: the same card, with the hoard they walked past
	press(g, "Close")
	Forge.gain(l, 9)
	local end7 = inst.rooms[#inst.rooms].layout
	D.spawnChest(inst, end7.center, end7.floorY, true)
	m1 = l.money
	h.wait(1)
	local light = inst.lights and inst.lights[1]
	if light then
		me.Character:PivotTo(CF.new(light.at + V3.new(14, 3, 0)))
		h.wait(0.8)
		me.Character:PivotTo(CF.new(light.at + V3.new(0, 3, 0)))
	end
	c = up(true, 12)
	check(light ~= nil and D.of(me) == nil and c ~= nil and string.find(words(c), "Cleared", 1, true) ~= nil and crystals(c) == "+" .. inst.clears[me].haul.crystals, "out by walking into the light, with more since the plate was read", (light and "" or "no light ") .. words(c))
	local earned = c and c:FindFirstChild("EARNED", true)
	check(l.money > m1 and earned ~= nil and earned.Value.Text == "+" .. Money.moneyShort(l.money - m0), "and what was in the boss's hoard, though they left it shut", (l.money - m1) .. ", " .. tostring(earned and earned.Value.Text))
	press(card(), "Ok")
	h.wait(1)

	print("8. from one Gate straight into the next")
	inst = enter(1)
	h.wait(2)
	Forge.gain(l, 11)
	S.HunterLive.spawn({ rank = 1 })
	D.finish(inst, "won")
	h.wait(2)
	-- (the second answer at the way out: "Go straight in")
	light = inst.nextPrompt
	if light then
		light.Triggered:Fire(me)
	end
	local first = inst
	for _ = 1, 40 do
		h.wait(0.25)
		inst = D.of(me)
		if inst and inst ~= first then
			break
		end
	end
	check(light ~= nil and inst ~= nil and inst ~= first and card() == nil, "in the next Gate, with nothing over the fight", light and tostring(inst and inst.id) .. " " .. words(card()) or "no light")
	h.wait(1)
	D.leave(me)
	c = up(true, 10)
	check(string.find(words(c), "Cleared", 1, true) ~= nil, "outside: the first one's card", words(c))
	press(card(), "Ok")
	h.wait(2)
	c = up(true, 5)
	check(string.find(words(c), "You walked out", 1, true) ~= nil, "and then the second's", words(c))
	press(card(), "Ok")
	h.wait(1)

	print("9. leaving a group that fights on")
	-- (another Hunter still fighting in there: somebody with a body, and no screen of their own)
	inst = enter(1)
	h.wait(2)
	Forge.gain(l, 6)
	local other: any = { Parent = true, UserId = 77, Name = "Bora", DisplayName = "Bora" }
	other.Character = { FindFirstChildOfClass = function() return { Health = 100, MaxHealth = 100 } end, FindFirstChild = function() return nil end, GetAttribute = function() return nil end, PrimaryPart = nil }
	inst.players[other], inst.host, inst.everN = "in", other, 2
	inst.hostLife, l.battle = { id = "bora", alive = true, battle = inst.battle }, nil -- (the fight is on their life)
	local okG, errG = pcall(D.leave, me)
	inst.players[other] = nil
	c = up(true, 10)
	check(c ~= nil and crystals(c) == "+6", "pulled out of a group that fights on", (if okG then "" else tostring(errG)) .. words(c))
	press(card(), "Ok")
	local mates = pg:FindFirstChild("Summary", true)
	check(mates ~= nil and mates.Visible and press(mates, "Continue"), "and after it everybody's own numbers")
	h.wait(1)
	l.clears.streak = 4
	S.HunterLive.spawn({ rank = 1 })
	local ok, H = pcall(h.require, h.serverRoot.HunterLive.ClearHaul)
	check(ok, "server/HunterLive/ClearHaul loads")
	if ok then
		H({ S = S, lifeOf = lifeNow, Forge = Forge, xpOf = function() return 0 end }).lost(l)
		check(l.clears.streak == 0, "a fall ends the streak")
	end
	finished = true
end, nil, 3000)
for name, json in dumps do
	require("@lune/fs").writeFile(LOOK .. "/" .. name, json)
end

if not finished then
	check(false, "the check ran to the end")
	print("  " .. string.sub(tostring(h.errors and h.errors[#h.errors]), 1, 900)) -- (what stopped it)
end
if fails > 0 then
	print(string.format("\nhaul_check: %d FAILED", fails))
	process.exit(1)
end
print("\nhaul_check: every check passed")
