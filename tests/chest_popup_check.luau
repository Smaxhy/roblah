--[[
	EVERYTHING YOU OPEN SAYS WHAT YOU GOT (server/Opened, client/UI/ChestPop), on the real server and client:
	each kind of chest, box and gift is opened, and the pop-up must name every single thing the life really
	has more of than before.
		lune run tests/chest_popup_check [phone] [look DIR]     (look: a dump of each screen, for a picture)
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
local Loader = require("./loader")
States.pack = "BitLeveling"
local DEVICE = process.args[1] or "pc"
local LOOK = if process.args[2] == "look" then process.args[3] else nil
local dumps: { [string]: string } = {} -- (written at the end: writing a file waits, and the rig's clock can't)
-- (what an evening's play pays out at its end: read before the clock starts, for the same reason)
local PRIZES = { IslandOps = '"OLD CHEST"', RogueHunt = '"THE CAPE IS CLEAR"', StreetWar = "string.upper(ev.title)", NightCrossing = '"THE FERRY IS HOME"', OffDuty = "string.upper(s.name)" }
local source: { [string]: string } = { Opening = fs.readFile("src/server/Opening.luau") }
for file in PRIZES do
	source[file] = fs.readFile("src/server/HunterLive/" .. file .. ".luau")
end
local h = Rig.boot(DEVICE, { pack = "BitLeveling" })
local fails, finished = 0, false
local function check(ok: any, what: string, detail: any?)
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end

local function main()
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
	h.admin({ op = "rank", rank = 3 })
	h.clearPending()
	h.closeSheets()
	local S = h.S
	local me = nil
	for p in S.sessions do
		me = p
	end
	local World = Loader.globals.game:GetService("Workspace")
	local V3, CF = h.roblox.Vector3, h.roblox.CFrame
	local Map = h.require(h.serverRoot.HunterLive.Map)
	local ground = nil
	Loader.globals.TestRaycast = function(from: any, dir: any)
		if ground and dir.Y < -5 then
			return { Position = V3.new(from.X, ground, from.Z), Normal = V3.new(0, 1, 0), Distance = from.Y - ground, Instance = nil }
		end
		return nil
	end
	h.roblox.implementMethod("RemoteEvent", "FireServer", function(_, action: any)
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
	h.wait(1.5)
	local Pop, Notices = h.ui("ChestPop"), h.require(h.clientRoot.Notices)
	local Layers, HudSlots = h.ui("Layers"), h.require(h.clientRoot.HudSlots)
	local Opened = h.require(h.sharedRoot.Hunter.Opened)
	local Forge = h.require(h.sharedRoot.Hunter.Forge)
	local Shared = h.sharedRoot
	local function life(): any
		return S.sessions[me].profile.Data.life
	end
	local pg = h.gui.Parent
	local function screen(): any
		local g = pg:FindFirstChild("ChestPop", true)
		return g and g:FindFirstChild("Chest")
	end
	local function words(): string
		local out = {}
		local f = screen()
		for _, d in f and f:GetDescendants() or {} do
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then
				table.insert(out, d.Text)
			end
		end
		return table.concat(out, " | ")
	end
	-- (every bag, counted by the test itself)
	local function count(): any
		local l = life()
		local out: any = { money = l.money }
		local function more(key: string, n: number)
			out[key] = (out[key] or 0) + n
		end
		for _, bag in { l.stash or {}, l.wardrobe or {}, l.gear or {} } do
			for _, id in bag do
				if type(id) == "string" then
					more("item:" .. id, 1)
				end
			end
		end
		local m = Forge.mats(l)
		more("crystals", m.crystals or 0)
		for r = 1, 6 do
			more("core:" .. r, m.cores[r] or 0)
		end
		return out
	end
	local toasts: { string } = {}
	local realSend = Notices.send
	Notices.send = function(n: any)
		table.insert(toasts, tostring(n.title or "") .. " " .. tostring(n.text or ""))
		return realSend(n)
	end
	local lines = 0 -- (the small lines at the side that named a thing)
	local Pickups = h.ui("Pickups")
	local realOne = Pickups.one
	Pickups.one = function(self: any, key: string, kind: string, word: string, n: number, ...)
		if n > 0 then
			lines += 1
		end
		return realOne(self, key, kind, word, n, ...)
	end
	local Format = h.ui("Format")
	local gearOf = S.sim.pack.gear
	-- open one, and read what the screen says
	local function open(what: string, fn: () -> any, o: any?): string
		o = o or {}
		if not o.join then
			Pop.close()
			h.wait(0.6) -- (the small lines of what came before)
		end
		table.clear(toasts)
		lines = 0
		local before = count()
		local ok, err = pcall(fn)
		for _ = 1, if o.rare then 400 else 0 do
			if not ok or screen() then
				break
			end
			h.wait(0.05)
			lines = 0
			before = count() -- (it doesn't come every time)
			ok, err = pcall(fn)
		end
		if not ok then
			check(false, what .. ": it opens", err)
			return ""
		end
		-- (a chest or a weapon box that stands there opens first, on your screen, and then it's said:
		-- client/ChestShow. It holds its breath longer for the better: up to 2.6 seconds)
		for _ = 1, if ok and not o.rare then 64 else 0 do
			if screen() then
				break
			end
			h.wait(0.05)
		end
		local at0 = words()
		h.wait(0.15)
		local soon = words()
		h.wait(0.95)
		local said = words()
		local now, missing, got = count(), {}, 0
		for k, n in now do
			local more = n - (before[k] or 0)
			if more <= 0 then
				continue
			end
			got += 1
			local name = if k == "money" then "+" .. Format.moneyShort(more)
				elseif k == "crystals" then string.format("+%d crystal", more)
				elseif string.sub(k, 1, 5) == "core:" then string.sub("EDCBAS", tonumber(string.sub(k, 6)) :: number, tonumber(string.sub(k, 6)) :: number) .. "-rank core"
				else (gearOf[string.sub(k, 6)] or {}).name or k
			-- (its stars are a line of their own)
			local bare = string.gsub(name, "^[★%s]+", "")
			if not o.join and not (string.find(said, bare, 1, true) and (bare == name or string.find(said, "★", 1, true))) then
				table.insert(missing, name)
			end
		end
		if o.gift then
			got += 1
		end
		check(screen() ~= nil and soon ~= "" and got > 0 and #missing == 0, what .. ": the pop-up names everything you got", (if #missing > 0 then "not named: " .. table.concat(missing, ", ") .. "; it says: " else "") .. (if got == 0 then "nothing came into the bag; " else "") .. said)
		for _, t in toasts do
			for _, it in (Pop.last and Pop.last.list) or {} do
				if string.find(t, it.name, 1, true) then
					check(false, what .. ": said once", t)
				end
			end
		end
		if lines > 0 and not o.lines then
			check(false, what .. ": nothing of it is a small line too", lines)
		end
		return if at0 ~= "" then at0 else said
	end
	local function look(name: string)
		if LOOK then
			dumps[name .. "_" .. DEVICE .. ".json"] = (Rig.dump(h, name, "chest_popup_check"))
		end
	end
	local function give(card: any)
		S.pushTo(me, { opened = card })
		h.wait(1.1)
	end

	print("1. in your life")
	open("a gift code", function()
		h.actions.redeemCode("WELCOME")
	end, { gift = true })
	check(string.find(words(), "GIFT", 1, true) and string.find(words(), "x60", 1, true), "a code's gift is named, with how many", words())
	Pop.close()
	open("the mod menu's chest", function()
		h.admin({ op = "chest", grade = 4 })
	end)
	open("the day's three goals", function()
		S.pushTo(me, { opened = S.opened.gift("ALL THREE GOALS DONE", { { name = "Mana", n = 2 }, { name = "Family name roll", n = 1 } }) })
	end, { gift = true })
	check(string.find(source.Opening, 'S.opened.gift("ALL THREE GOALS DONE", p.got)', 1, true) ~= nil, "and that is what the third goal of a day sends")

	print("2. in the city")
	h.actions.walkCity()
	h.waitFor(function()
		return HL.walking == true and me.Character ~= nil
	end, 20, "never got into the city")
	h.wait(1)
	h.call("hwGuildHome", { op = "return" })
	h.wait(0.5)
	local spawn = (Map.spawns[2] or Map.spawns[1]) + V3.new(14, 3, 6)
	me.Character:PivotTo(CF.new(spawn))
	ground = spawn.Y - 3
	local crystals = S.HunterLive.crystals
	local function floorThing(pred: (any) -> boolean): any
		for _, c in crystals.folder:GetChildren() do
			if pred(c) then
				return c
			end
		end
		return nil
	end
	local function clearFloor()
		for _, c in crystals.folder:GetChildren() do
			c:Destroy()
		end
	end
	local function box(rank: number, inGate: number?)
		clearFloor()
		local at = me.Character.PrimaryPart.Position
		crystals.drop(at, rank, at.Y - 3, inGate, nil, true)
		local c = floorThing(function(c)
			return c:GetAttribute("Weapon") == true
		end)
		assert(c, "no weapon box dropped")
		for _, other in crystals.folder:GetChildren() do
			if other ~= c then
				other:Destroy() -- (the crystal that fell with it: you'd walk into it)
			end
		end
		me.Character:PivotTo(CF.new(c.Position + V3.new(0, 3, 0)))
		crystals.pickUp(me, c)
	end
	open("a weapon box in the street", function()
		box(3)
	end)
	check(string.find(words(), "WEAPON BOX", 1, true), "it says what you opened", words())
	open("the test chest", function()
		h.admin({ op = "chestDrop", grade = 3 })
		h.wait(0.3)
		local chest = nil
		for _, d in World:GetDescendants() do
			if d.Name == "TestChest" then
				chest = d
			end
		end
		assert(chest, "no test chest stands there")
		me.Character:PivotTo(CF.new(chest:GetPivot().Position + V3.new(0, 3, 3)))
		chest:FindFirstChildWhichIsA("ProximityPrompt", true).Triggered:Fire(me)
	end)
	-- (what an island, the Big Hunt and the city's defence hand out goes through WorkKit)
	local Kit = h.require(h.serverRoot.HunterLive.WorkKit)
	local L: any = { S = S, sim = S.sim, Forge = Forge, lifeOf = function(s: any)
		return s.profile.Data.life
	end, rankOf = function()
		return 3
	end }
	local W = Kit.data()
	open("first pick after a hunt", function()
		Kit.topLoot(L, { me }, (W.HUNT or W.BIG_HUNT or {}).topLoot or { { minStars = 3, money = 2 } }, 4, "the Big Hunt")
	end)
	open("an island's old chest", function()
		local had = S.opened.have(life())
		Forge.gain(life(), 5, 3, 0)
		Kit.grant(L, me, { log = "You found a chest hidden on the island." }, nil, nil, { title = "OLD CHEST", rank = 3 }, had)
	end)
	-- (the rest pay at the end of an evening of play: each must count before it gives, and tell)
	for file, title in PRIZES do
		local src = source[file]
		local gives, told = 0, 0
		local at = 1
		while true do
			local a, b = string.find(src, "Forge%.gain%(", at)
			if not a then
				break
			end
			gives += 1
			local near = string.sub(src, math.max(1, a - 260), (b :: number) + 620)
			if string.find(near, "opened.have(", 1, true) and (string.find(near, "opened.tell(", 1, true) or string.find(near, "Kit.grant(", 1, true)) then
				told += 1
			end
			at = (b :: number) + 1
		end
		check(gives > 0 and gives == told and string.find(src, title, 1, true), file .. ": what it hands out goes on the pop-up", gives .. " / " .. told)
	end

	print("3. in a Gate")
	local D = S.HunterLive.dungeons
	h.admin({ op = "rank", rank = 1 })
	S.sessions[me].profile.Data.life.difficulty = "story"
	D.forceGoal = "clear"
	local inst: any = nil
	for _ = 1, 4 do
		local inc = S.HunterLive.spawn({ rank = 1 })
		h.wait(0.5)
		me.Character:PivotTo(CF.new(inc.pos + V3.new(6, 3, 6)))
		h.call("hwRespond", { id = inc.id })
		h.wait(0.6)
		h.call("raidChoice", { mode = "solo" })
		h.wait(1.5)
		inst = D.of(me)
		if inst and #inst.rooms >= 3 and not inst.maiden and inst.kind ~= "double" then
			break
		end
		if inst then
			D.leave(me)
			h.wait(1)
		end
	end
	if not inst then
		return check(false, "into a Gate")
	end
	local function still(): boolean
		local any = false
		me.Character:SetAttribute("CombatUntil", 0)
		for _, r in inst.rooms do
			for _, mm in r.monsters or {} do
				if D.hpOf(mm) > 0 and mm.model.PrimaryPart and me.Character.PrimaryPart and (mm.model.PrimaryPart.Position - me.Character.PrimaryPart.Position).Magnitude < 400 then
					mm.hum.Health = 0
					any = true
				end
			end
		end
		return any
	end
	local function quiet()
		-- (until the hall is won: once is one wave, and the next one walked in while the big card was up)
		local calm = 0
		for _ = 1, 50 do
			local any = still()
			h.wait(0.6)
			calm = if any or inst.rooms[1].state == "active" then 0 else calm + 1
			if calm >= 2 then
				break
			end
		end
	end
	local lay = inst.rooms[1].layout
	local function chest(big: boolean, rare: string?)
		local c = D.spawnChest(inst, lay.center, lay.floorY, big, rare)
		me.Character:PivotTo(CF.new(lay.center + V3.new(0, 3, 4)))
		assert(D.openChest(c, me), "it doesn't open")
	end
	me.Character:PivotTo(CF.new(lay.center + V3.new(0, 3, 4)))
	quiet()
	open("a hall's chest", function()
		chest(false)
	end)
	open("the boss's hoard", function()
		chest(true)
	end)
	for _, k in { "hollow", "red", "enchanted" } do
		local ok = pcall(function()
			assert(k)
		end)
		if ok then
			open("the rare one (" .. k .. ")", function()
				chest(true, k)
			end)
		end
	end
	open("a weapon box in a Gate", function()
		box(1, inst.id)
	end)
	open("a piece of armor in a crystal", function()
		clearFloor()
		local at = me.Character.PrimaryPart.Position
		crystals.drop(at, 2, at.Y - 3, inst.id)
		local c = floorThing(function(c)
			return c:GetAttribute("Weapon") ~= true
		end)
		me.Character:PivotTo(CF.new(c.Position + V3.new(0, 3, 0)))
		crystals.pickUp(me, c)
	end, { rare = true, lines = true })
	if inst.records then
		open("the third recording", function()
			local n = 0
			for _, d in inst.layout.model:GetDescendants() do
				if string.sub(d.Name, 1, 15) == "Field recording" then
					inst.at = 9
					me.Character:PivotTo(CF.new(d.Position + V3.new(0, 1, 2)))
					n += 1
					d:FindFirstChildOfClass("ProximityPrompt").Triggered:Fire(me)
				end
			end
			assert(n == 3, "three recordings: " .. n)
			inst.at = 1
		end)
	end

	print("4. how it behaves")
	me.Character:PivotTo(CF.new(lay.center + V3.new(0, 3, 4)))
	quiet()
	local function thing(name: string, id: string?, rank: number, x: any?): any
		local it: any = { kind = "item", id = id, name = name, rank = rank, n = 1 }
		for k, v in x or {} do
			it[k] = v
		end
		return it
	end
	local function card(o: any): any
		local c: any = { title = "CHEST OPENED", what = "chest", rank = 1, money = 0, crystals = 0, shards = 0, potions = 0, n = 1, list = {} }
		for k, v in o do
			c[k] = v
		end
		return c
	end
	local Weapons = h.require(Shared.Hunter.Weapons)
	local weapon: { [number]: string } = {}
	for _, w in Weapons.LIST or Weapons.list or {} do
		weapon[w.grade] = weapon[w.grade] or w.id
	end
	for id, w in Weapons.byId do
		weapon[w.grade] = weapon[w.grade] or id
	end
	local function wid(grade: number, stars: number): string
		return Weapons.gearId and Weapons.gearId(weapon[grade], stars) or (weapon[grade] .. "_" .. stars)
	end
	local function real(grade: number, stars: number, shiny: boolean?): any
		local id = wid(grade, stars)
		local had = S.opened.have(life())
		table.insert(life().stash, id)
		if D.of(me) then
			D.haulNews(D.of(me), me, true) -- (as openChest does: it's on the pop-up)
		end
		local c = S.opened.card(life(), had, { title = "CHEST OPENED", rank = grade })
		return c.list[1], id
	end
	Pop.close()
	local function bigWord(f: any): string
		local l = f:FindFirstChild("First") and f.First.Words:FindFirstChild("Name")
		return if l and l.TextSize >= 34 then l.Text else ""
	end
	-- (on a phone a line being spoken is reason enough for the small one: until nobody speaks)
	h.waitFor(function()
		still() -- (a first hall sends three lots, and the next one came up behind you)
		return not Pop.danger()
	end, 20, "it never gets quiet in the first hall")
	give(card({ money = 3 }))
	local f = screen()
	check(f and bigWord(f) == "+" .. Format.moneyShort(3), "only money: the money is the big thing", words())
	check(f and f:IsA("TextButton"), "where it's safe it's the big one")
	look("poor")
	h.wait(3)
	check(screen() ~= nil, "and stays longer than a fight's")
	h.wait(3)
	check(screen() == nil, "then goes by itself")
	h.waitFor(function()
		still() -- (a first hall sends three lots, and the next one came up behind you)
		return not Pop.danger()
	end, 20, "somebody goes on speaking")
	give(card({ crystals = 4, money = 12 }))
	screen().Activated:Fire()
	h.wait(0.1)
	check(screen() == nil, "a press closes it")

	life().gear.weapon = wid(1, 1)
	local good, goodId = real(3, 3)
	give(card({ rank = 3, money = 24, crystals = 6, potions = 1, list = { good, { kind = "core", name = "C-rank core", rank = 3, n = 1, line = "A monster's core, for the Forge." } } }))
	check(good.better == true and string.find(words(), "EQUIP", 1, true), "a thing that beats yours has EQUIP", words())
	look("good")
	local b = screen():FindFirstChild("Equip", true)
	if b then
		h.admin({ op = "rank", rank = 5 })
		b.Activated:Fire()
		h.wait(0.5)
		check(life().gear.weapon == goodId, "and EQUIP puts it on", life().gear.weapon)
	end
	-- several in a row
	Pop.close()
	local n0 = Notices.stats.cards
	for i = 1, 5 do
		S.pushTo(me, { opened = card({ money = 10, crystals = 2, list = { { kind = "core", name = "E-rank core", rank = 1, n = 1 } } }) })
		h.wait(0.3)
	end
	h.wait(1)
	local shown = 0
	for _, g in pg:GetDescendants() do
		if g.Name == "ChestPop" then
			shown += 1
		end
	end
	check(shown == 1 and string.find(words(), "+" .. Format.moneyShort(50), 1, true) and string.find(words(), "+10 crystals", 1, true) and string.find(words(), "E-rank core x5", 1, true), "five chests in a row are one pop-up that added up", words())
	check(Notices.stats.cards == n0, "and no other card came with them")
	look("five")
	Pop.close()
	local best = real(6, 5)
	give(card({ title = "THE BOSS'S HOARD", what = "hoard", rank = 6, money = 5200, crystals = 40, potions = 1, shards = 12, list = { best, { kind = "core", name = "S-rank core", rank = 6, n = 2 }, { kind = "core", name = "A-rank core", rank = 5, n = 1 }, thing("Vault Mantle", "vault_mantle6", 6) } }))
	look("srank")
	Pop.close()

	-- in a fight
	h.wait(3)
	me.Character:SetAttribute("CombatUntil", World:GetServerTimeNow() + 60)
	local small = real(3, 4)
	small.better = true
	give(card({ rank = 3, money = 24, crystals = 6, list = { small, { kind = "core", name = "C-rank core", rank = 3, n = 1 } } }))
	f = screen()
	local cam = World.CurrentCamera.ViewportSize
	check(f and f:IsA("Frame") and f.Active == false and f.AbsolutePosition.Y < cam.Y * 0.4, "in a fight: small, high, and it takes no press but EQUIP", f and f.ClassName)
	check(string.find(words(), small.name, 1, true) ~= nil and string.find(words(), "C-rank core", 1, true) and string.find(words(), "+6 crystals", 1, true), "and names it all the same", words())
	look("fight")
	Notices.fight({ rank = 3, title = "BREAK IT", sub = "It is winding up.", hold = 1.2 })
	h.wait(0.4)
	local moment = pg:FindFirstChild("Moment", true)
	local a, b2 = screen(), moment and moment:FindFirstChild("Line") and moment
	check(a and b2 and (a.AbsolutePosition.Y + a.AbsoluteSize.Y <= b2.AbsolutePosition.Y + 1 or a.AbsolutePosition.Y >= b2.AbsolutePosition.Y + b2.AbsoluteSize.Y - 1), "a warning comes up: it isn't under it", a and b2 and a.AbsolutePosition.Y .. " / " .. b2.AbsolutePosition.Y or "no line")
	check(Pop.danger(), "and with one up the next is small too")
	me.Character:SetAttribute("CombatUntil", 0)
	h.wait(0.1)
	check(DEVICE ~= "phone" or Pop.danger(), "on a phone the fight's line alone is reason enough")
	me.Character:SetAttribute("CombatUntil", World:GetServerTimeNow() + 60)
	look("warned")
	h.wait(1.6)
	check(screen() == nil, "gone after 2.5 seconds")
	local ok2 = true
	local phones = { { 320, 568 }, { 360, 640 }, { 375, 667 }, { 390, 844 }, { 430, 932 } }
	for _, size in phones do
		for _, gate in { true, false } do
			for _, line in { true, false } do
				for _, eq in { true, false } do
					local W2, H2 = size[1], size[2]
					local at = HudSlots.prize(W2, H2, { inGate = gate, city = true, touch = true, line = line, equip = eq })
					local over = nil
					for name, r in HudSlots.reserved(W2, H2, gate, true) do
						if HudSlots.overlap(at, r) then
							over = name
						end
					end
					if line and HudSlots.overlap(at, { x = 8, y = 58 + (H2 - 58) * 0.4 - 28, w = W2 - 16, h = 56 }) then
						over = "the warning"
					end
					if gate and H2 >= 640 then
						local solo = HudSlots.prize(W2, H2, { inGate = true, city = true, touch = true, line = line, equip = eq, party = false })
						for name, r in HudSlots.reserved(W2, H2, true, true) do
							if name ~= "party" and HudSlots.overlap(solo, r) then
								over = "(alone) " .. name
							end
						end
					end
					if at.x < 0 or at.x + at.w > W2 then
						over = "the edge"
					end
					if over and H2 >= 640 then
						ok2 = false
						print(string.format("        %dx%d %s%s: over %s", W2, H2, if gate then "Gate" else "street", if line then ", a warning up" else "", over))
					end
				end
			end
		end
	end
	for _, size in { { 844, 390 }, { 1024, 768 }, { 1280, 720 }, { 1920, 1080 } } do
		local at = HudSlots.prize(size[1], size[2], { inGate = true, city = true, line = true })
		for name, r in HudSlots.reserved(size[1], size[2], true, false) do
			if HudSlots.overlap(at, r) then
				ok2 = false
				print("        over " .. name .. " at " .. size[1])
			end
		end
		if at.y + at.h > size[2] * 0.25 - 28 then
			ok2 = false
			print("        over the warning at " .. size[1])
		end
	end
	check(ok2, "never over the fight's bars, buttons or warnings, on any screen")
	me.Character:SetAttribute("CombatUntil", 0)
	h.waitFor(function()
		still() -- (a first hall sends three lots, and the next one came up behind you)
		return not Pop.danger()
	end, 20, "it never gets quiet again")
	give(card({ money = 3 }))
	check(screen():IsA("TextButton"), "safe again: the big one")
	me.Character:SetAttribute("CombatUntil", World:GetServerTimeNow() + 60)
	h.wait(0.4)
	check(screen() and screen():IsA("Frame") and string.find(words(), Format.moneyShort(3), 1, true), "a fight that comes to you makes it small")
	Pop.close()
	me.Character:SetAttribute("CombatUntil", 0)
	-- a Gate's results are up: they are read first, and nothing lies on them
	do
		local function results(): any
			local sg = h.wrap(h.roblox.Instance.new("ScreenGui"))
			sg.Parent = pg
			local plate = h.wrap(h.roblox.Instance.new("Frame"))
			plate.Parent = sg
			Layers.open(plate, { kind = "results" })
			return function()
				plate:Destroy()
				sg:Destroy()
				h.wait(0.8)
			end
		end
		local close = results()
		give(card({ money = 3 }))
		local bare = screen()
		give(card({ money = 3, list = { thing("Old Knife", nil, 1) } }))
		local held = screen()
		close()
		check(bare == nil and held == nil and string.find(words(), "Old Knife", 1, true) ~= nil, "nothing lies on a Gate's results: a thing is shown once they are closed", words())
		Pop.close()
		give(card({ money = 3 }))
		local up = screen() ~= nil
		close = results()
		h.wait(0.4)
		check(up and screen() == nil, "and one that is up goes as they open")
		close()
		Pop.close()
	end
	-- it can't be drawn
	local draw = Notices.pop
	Notices.pop = function()
		error("(a test: no picture)")
	end
	local c1 = Notices.stats.cards
	S.pushTo(me, { opened = card({ money = 3, list = { thing("Old Knife", nil, 1) } }) })
	local cur = Notices.current()
	check(Notices.stats.cards == c1 + 1 and cur and string.find(cur.text, "Old Knife", 1, true), "if it can't be drawn, a plain card says it", cur and cur.text)
	Notices.pop = draw
	local _ = Layers
	finished = true
end

Rig.run(h, function()
	xpcall(main, function(e)
		check(false, "the test ran", debug.traceback(tostring(e), 2))
	end)
end)
for name, text in dumps do
	fs.writeFile(LOOK .. "/" .. name, text)
end
print(if fails == 0 and finished then "chest_popup_check (" .. DEVICE .. "): all good" elseif finished then string.format("chest_popup_check (%s): %d failed", DEVICE, fails) else "chest_popup_check (" .. DEVICE .. "): STOPPED before its end, " .. fails .. " failed")
process.exit(if fails == 0 and finished then 0 else 1)
