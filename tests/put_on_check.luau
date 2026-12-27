--[[
	EQUIP RIGHT WHERE YOU GET IT (client/UI/PutOn), on the real server and client: a thing is bought at the
	Auction House, at the Forge, at the Jeweller, made on the bench and found in a Gate, and each time the
	button on that very screen puts it on you.
		lune run tests/put_on_check [phone] [look DIR]     (look: a dump of each screen, for a picture)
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
		if s.after then
			pcall(s.after, h)
		end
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
	h.admin({ op = "rank", rank = 5 })
	h.clearPending()
	h.closeSheets()
	local S = h.S
	local me = nil
	for p in S.sessions do
		me = p
	end
	local pg = h.gui.Parent
	local Weapons = h.require(h.sharedRoot.Hunter.Weapons)
	local PutOn = h.ui("PutOn")
	local function life(): any
		return S.sessions[me].profile.Data.life
	end
	local function look(name: string)
		if LOOK then
			dumps[name .. "_" .. DEVICE .. ".json"] = (Rig.dump(h, name, "put_on_check"))
		end
	end
	local function under(root: any, name: string): any
		return root and root:FindFirstChild(name, true)
	end
	local function press(b: any)
		b.Activated:Fire()
		h.wait(0.6)
	end
	-- a button that says one of these, under a frame
	local function says(root: any, ...: string): any
		local want = { ... }
		for _, d in root and root:GetDescendants() or {} do
			if d:IsA("TextButton") and table.find(want, d.Text) and d.Visible then
				return d
			end
		end
		return nil
	end
	local function on(id: string): boolean
		for _, g in life().gear or {} do
			if g == id then
				return true
			end
		end
		return false
	end
	-- a plain E-rank weapon in hand and an empty bag, so that nearly everything is better
	local class = nil
	for c in h.require(h.sharedRoot.Hunter.ClassWays).HANDS do
		if life().flags["class_" .. c] then
			class = c
		end
	end
	class = class or life().flags.class or "fighter"
	local function plain(): string
		for id, w in Weapons.byId do
			if w.grade == 1 and (w.class == nil or w.class == class) then
				return Weapons.gearId(id, 1)
			end
		end
		return "w_iron_sword_1"
	end
	local function fresh()
		local l = life()
		l.stash, l.wardrobe = {}, {}
		l.gear = { weapon = plain() }
		l.money = 5000000
		h.pushLife()
		h.wait(0.3)
	end
	check(PutOn.go ~= nil, "the app says what EQUIP does")

	print("1. the Auction House")
	fresh()
	local Market = h.ui("MarketUI")
	local house = Market.open(States.overlay(h), function(action, payload)
		return h.call(action, payload)
	end, nil)
	h.wait(1.2)
	-- the first on the page a test wants, bought the way a player does it
	local function buy(want: (any) -> boolean): any
		for page = 1, 6 do
			local rows = house.market().browse.rows
			for i, v in rows do
				if not v.mine and v.buyout and v.buyout <= house.market().money and want(v) then
					house.buy(i)
					h.wait(0.3)
					local yes = nil
					for _, d in under(pg, "Confirm") and under(pg, "Confirm"):GetDescendants() or {} do
						if d:IsA("TextButton") and string.sub(d.Text, 1, 7) == "BUY FOR" then
							yes = d
						end
					end
					if yes then
						yes.Activated:Fire()
						h.wait(0.5)
						return v
					end
				end
			end
			local nextPage = under(pg, "Market") and under(pg, "Next")
			if not nextPage then
				break
			end
			nextPage.Activated:Fire()
			h.wait(2.2)
		end
		return nil
	end
	local v = buy(function(r)
		return r.kind == "weapon" and type(r.fit) == "table" and not r.fit.no and (r.fit.up or 0) > 0
	end)
	check(v ~= nil, "something better than an E-rank stick is for sale")
	if v then
		local b = under(under(pg, "Bought"), "Equip")
		check(b ~= nil and b.Text == PutOn.WORD, "the moment it's yours has EQUIP on it", under(pg, "Bought") and "no button" or "no moment")
		check(not on(v.gear), "it is still in the bag")
		h.wait(3)
		check(under(pg, "Bought") ~= nil and under(under(pg, "Bought"), "Equip") ~= nil, "and it waits for you")
		look("bought")
		if b then
			press(b)
			check(on(v.gear) and life().gear.weapon == v.gear, "one press, and it's in your hand", life().gear.weapon)
			check(b.Text == PutOn.DONE and b:GetAttribute("On") == true, "and it says so", b.Text)
			h.wait(1.2)
			check(under(pg, "Bought") == nil, "then you're back in the house")
			local inHand = nil
			for _, w in house.market().sellables.weapons do
				if w.gear == v.gear then
					inHand = w.equipped
				end
			end
			check(inHand == true, "which knows it's in your hand")
		end
	end
	h.wait(2.2)
	local w = buy(function(r)
		return r.kind == "accessory" and type(r.fit) == "table" and not r.fit.no
	end)
	check(w ~= nil, "and something to wear")
	if w then
		local b = under(under(pg, "Bought"), "Equip")
		check(b ~= nil, "a ring or a chain has it too")
		look("bought_wear")
		if b then
			press(b)
			check(on(w.gear), "one press, and you wear it")
		end
		h.wait(1.4)
	end
	h.wait(2.2)
	-- not for you: no button. Not pressed: it goes to the stash by itself, as ever
	life().gear.weapon = Weapons.gearId("warlord_blade", 5)
	h.pushLife()
	house.fresh()
	h.wait(2.2)
	local other = buy(function(r)
		return r.kind == "weapon" and type(r.fit) == "table" and (r.fit.no ~= nil or (r.fit.up or 0) < 0)
	end)
	if other then
		local b = under(under(pg, "Bought"), "Equip")
		if other.fit.no then
			check(b == nil, "a weapon that isn't for you has no EQUIP")
		else
			check(b ~= nil, "a weaker one still can be put on")
		end
		h.wait(9)
		check(under(pg, "Bought") == nil and not on(other.gear), "left alone, it goes into the stash by itself")
	end
	Market.close()
	h.wait(0.4)

	print("2. the Forge")
	fresh()
	life().estate = life().estate or {}
	life().estate.smithUntil = os.time() + 1e6 -- (the Forge works here)
	h.pushLife()
	local forge = h.ui("ForgeUI").open(States.overlay(h), function(action, payload)
		return h.call(action, payload)
	end, nil)
	h.wait(1)
	forge.tab("buy")
	-- (what hangs on its wall is real: the game's own models, whole)
	do
		local Ready = h.require(h.clientRoot.FigureReady)
		h.wait(1)
		local n, whole = 0, 0
		for _, d in under(pg, "Forge"):GetDescendants() do
			if d:IsA("Model") and d:GetAttribute("Shown") then
				n += 1
				whole += if Ready.whole(d) then 1 else 0
			end
		end
		check(n >= 3 and whole == n, "real weapons on its wall", whole .. " whole of " .. n)
	end
	local fv = h.call("fgOpen", {})
	local row = nil
	for _, r in fv and fv.forge and fv.forge.shop or {} do
		if (r.class == nil or r.class == fv.forge.class) and r.enabled and (not row or r.rank > row.rank) then
			row = r
		end
	end
	check(row ~= nil, "the shop has something for your class")
	if row then
		h.wait(1.2)
		forge.pick("buy", row.id)
		h.wait(0.5)
		local f = under(pg, "Forge")
		check(under(f, "Do") ~= nil and under(f, "Equip") == nil, "before you own it: buy it")
		press(under(f, "Do"))
		h.wait(1)
		f = under(pg, "Forge")
		local b = under(f, "Equip")
		check(b ~= nil and b.Text == PutOn.WORD and under(f, "Do") == nil, "bought: the same place says EQUIP", b and b.Text or "no button")
		look("forge")
		if b then
			press(b)
			h.wait(1)
			check(life().gear.weapon == row.id, "one press, and it's in your hand", life().gear.weapon)
			check(under(under(pg, "Forge"), "Equip") == nil, "then there's nothing to press")
		end
		-- at the anvil: another of yours
		local second = Weapons.gearId(string.gsub(plain(), "^w_", "") and (Weapons.parse(plain())), 2)
		table.insert(life().stash, second)
		h.pushLife()
		h.call("fgOpen", {})
		h.wait(1.2)
		h.ui("ForgeUI").close()
		h.wait(0.3)
		forge = h.ui("ForgeUI").open(States.overlay(h), function(action, payload)
			return h.call(action, payload)
		end, nil)
		h.wait(1.2)
		forge.select(second)
		h.wait(0.5)
		b = under(under(pg, "Forge"), "Equip")
		check(b ~= nil, "on the anvil, a weapon that isn't in your hand has it too")
		look("anvil")
		if b then
			press(b)
			h.wait(1)
			check(life().gear.weapon == second, "and goes there", life().gear.weapon)
		end
	end
	h.ui("ForgeUI").close()
	h.wait(0.4)

	print("3. the Jeweller and the shop")
	fresh()
	h.actions.openGear()
	h.wait(1)
	h.press("Part_shops")
	h.wait(0.6)
	check(h.press("OpenJeweller"), "the Jeweller's door is on the gear page")
	h.wait(1)
	local stock = under(pg, "Stock")
	local bought: string? = nil
	if stock then
		local tile = nil
		for _, d in stock:GetDescendants() do
			if d:IsA("TextButton") and d.Text == "BUY" and not tile then
				tile = d
			end
		end
		if not tile then
			local words = {}
			for _, d in stock:GetDescendants() do
				if (d:IsA("TextButton") or d:IsA("TextLabel")) and d.Text ~= "" then
					table.insert(words, d.Text)
				end
			end
			print("        " .. table.concat(words, " | "))
		end
		check(tile ~= nil and says(stock, "WEAR") == nil, "new pieces: Buy")
		if tile then
			press(tile)
			h.wait(1)
			-- (its place was free: it went on by itself. Taken off, the same tile puts it back on)
			local slot = nil
			for s2, id in life().gear do
				if s2 ~= "weapon" then
					slot, bought = s2, id
				end
			end
			check(bought ~= nil and says(under(pg, "Stock"), "WEAR") == nil, "bought for a free place: it's on you at once", #life().wardrobe)
			h.call("wearRemove", { slot = slot })
			h.pushLife()
			h.closeSheets()
			h.wait(0.6)
			h.actions.openGear()
			h.wait(1)
			h.press("Part_shops")
			h.wait(0.6)
			h.press("OpenJeweller")
			h.wait(1)
			local wear = says(under(pg, "Stock"), "WEAR")
			check(wear ~= nil, "and now the piece says Wear")
			look("jeweller")
			if wear and bought then
				press(wear)
				h.wait(1)
				check(on(bought), "one press, and you wear it")
				check(says(under(pg, "Stock"), "WEAR") == nil, "then it says no more of it")
			end
		end
	end
	h.closeSheets()
	h.wait(0.5)
	fresh()
	h.ui("Arsenal").shop(h.ctx, States.overlay(h))
	h.wait(1)
	local get = says(pg, "BUY")
	if get then
		press(get)
		h.wait(1)
		local put = says(pg, "EQUIP")
		if #life().stash > 0 then
			check(put ~= nil, "the shop: bought into the bag, and it says Equip")
			local id = life().stash[1]
			look("shop")
			if put then
				press(put)
				h.wait(1)
				check(on(id), "one press, and it's on you")
			end
		else
			check(put == nil, "the shop: it went on by itself, nothing to press")
		end
	else
		check(false, "the shop sells something")
	end
	h.closeSheets()
	h.wait(0.5)

	print("4. the bench")
	fresh()
	local C = S.sim.pack.estate.Crafting
	for _, k in C.KINDS do
		for grade = 1, 6 do
			C.gain(life(), k, grade, 60)
		end
	end
	for _, id in { "thread", "ingot", "focus" } do
		C.addPart(life(), id, 60)
	end
	life().estate.smithUntil = os.time() + 1e6
	life().gear.armor = nil
	life().year += 1
	h.pushLife()
	h.wait(1.2)
	local Pop = h.ui("ChestPop")
	Pop.close()
	local made = h.call("crCraft", { id = "c_charm" })
	h.wait(0.6)
	local pop = nil
	for _, g in pg:GetDescendants() do
		if g.Name == "ChestPop" then
			pop = g
		end
	end
	if made and made.ok then
		check(pop ~= nil, "what you make pops up")
		look("made")
		if not on("gw_crystal_charm") then
			local b = under(pop, "Equip")
			check(b ~= nil, "with EQUIP on it")
			if b then
				press(b)
				check(on("gw_crystal_charm"), "and one press puts it on")
			end
		else
			check(true, "(it went on by itself: the place was free)")
		end
	else
		check(false, "a charm can be made", made and made.error or "no answer")
	end
	Pop.close()
	finished = true
end

local ok, err = Rig.run(h, main)
if ok == false then
	check(false, "the walk ran to its end", err)
end
if not finished then
	check(false, "the walk ran to its end")
end
if LOOK then
	pcall(fs.writeDir, LOOK)
	for name, text in dumps do
		fs.writeFile(LOOK .. "/" .. name, text)
	end
end
print(string.format("put_on_check (%s): %s", DEVICE, if fails == 0 then "all good" else fails .. " FAILED"))
process.exit(if fails == 0 then 0 else 1)
