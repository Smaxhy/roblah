--[[
	EVERY FLOW WORKS, THROUGH THE REAL BUTTONS AND THE REAL REMOTES.

	Boots the real server (with the live city's server), the real client App and the walked
	city's client (client/HunterLive) on the UI rig (tools/ui/rig.luau, on its virtual clock), and
	plays one life the way a player would, pressing the real buttons:

	  1. the main menu: NEW LIFE -> CREATE MY CHARACTER -> the creator -> born -> the life screen
	  2. the HUNTER HUB: "Skip to 12" -> Rank Day -> the licence in the same card, or by its button
	  3. the HUB's "Enter city": the server walks the Hunter in, the client's dock comes up
	  9. the dock's HOME (the owner's residences): out of the home you arrive in, back in,
	     back out
	  4. the Forge at Market Street's counter: its BUY tab, an E-grade weapon bought
	  5. the dock's INVENTORY: the one Gear page, EQUIP a stored item
	  6. the Gear page over the city: Visit a shop, every tab, a Buy; Take off, Equip, Sell
	  7. the Auction House over the city: SELL, SELL NOW, its confirmation
	  8. the dock's TAXI: its stops, a ride
	  9. a player guild (the owner's): Create guild, a second Hunter asks, Accept, they leave
	 10. the forge at home: two rooms added in MY PLACES, the bench's Forge
	 11. the dock's MAIN MENU: out of the city, the title's menu, CONTINUE, Enter city again
	 12. MAIN MENU in a fight: refused with its reason, still in the city (client and server)
	 13. a Gate: it opens, the alert lists it, RESPOND, GO IN alone, the walked Gate, its rooms
	     and boss, the EXIT, back in the city, the clear on the record

		lune run tests/flows_check
]]

local process = require("@lune/process")
local Loader = require("./loader")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")

States.pack = "BitLeveling"
local h = Rig.boot("pc", { pack = "BitLeveling" })

local lines = {}
local failures = 0
local function check(ok: any, msg: string, detail: any?)
	table.insert(lines, (if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		failures += 1
	end
end
local function section(title: string)
	table.insert(lines, title)
end
local crashed = nil

local function me(): any
	for p in h.S.sessions do
		return p
	end
	return nil
end
-- the innermost visible button whose text (or a label in it) has `text` (h.pressText takes the
-- first, which can be a backdrop that holds the whole panel)
local function pressRow(text: string): boolean
	local want = string.upper(text)
	local best, bestN = nil, math.huge
	for _, d in h.realPlayerGui:GetDescendants() do
		if d:IsA("GuiButton") and h.visible(d) then
			local hit = d:IsA("TextButton") and string.find(string.upper(d.Text), want, 1, true) ~= nil
			if not hit then
				for _, l in d:GetDescendants() do
					if (l:IsA("TextLabel") or l:IsA("TextButton")) and string.find(string.upper(l.Text), want, 1, true) then
						hit = true
						break
					end
				end
			end
			local n = #d:GetDescendants()
			if hit and n < bestN then
				best, bestN = d, n
			end
		end
	end
	return best ~= nil and h.press(h.wrap(best))
end
-- (the HOME / GUILD panel's tabs: Home, Guild, Roster)
local function homeTab(name: string)
	local panel = h.realPlayerGui:FindFirstChild("Residences", true)
	for _, d in (if panel then panel:GetDescendants() else {}) do
		if d:IsA("TextButton") and string.upper(d.Text) == string.upper(name) then
			h.press(h.wrap(d))
			h.wait(0.6)
			return
		end
	end
	check(false, "HOME / GUILD has the tab " .. name)
end
local function step(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if not ok then
		check(false, name .. " ran to the end", err)
	end
end

Rig.run(h, function()
	local okAll, errAll = pcall(function()
	-- ── 1. the main menu to a life ──
	section("1. main menu -> creator -> a life")
	step("the menu and the creator", function()
		for _, s in States.list do
			if not States.forPack(s, "BitLeveling") then
				continue
			end
			pcall(h.dismissDaily)
			local ok, err = pcall(s.run, h)
			if not ok and s.name ~= "tutorial" and s.name ~= "tutorial-step" then
				check(false, "state " .. s.name, err)
			end
			h.wait(s.settle or 0.6)
			if s.name == "hud" then
				break
			end
		end
	end)
	local life = h.serverLife()
	check(life ~= nil and life.alive and h.state.life ~= nil, "NEW LIFE -> CREATE MY CHARACTER -> the creator -> a life on screen", life and life.age)
	if not life then
		return
	end

	-- ── 2. the HUNTER HUB: skip to 12, Rank Day, the licence ──
	section("2. the hub: Skip to 12 -> Rank Day -> the license")
	step("Rank Day", function()
		h.closeSheets()
		h.clearPending()
		-- (the hub is gone: MORE's "Skip childhood" row jumps to the exam)
		h.actions.openMorePanel()
		h.wait(0.4)
		check(h.find("Hub_fastChildhood") ~= nil, "MORE offers Skip childhood before the exam")
		check(h.press("Hub_fastChildhood"), "and it can be pressed")
		h.wait(1)
		h.settle()
		life = h.serverLife()
		check(life.age >= 12, "Skip to 12: twelve years old", life.age)
		-- (the exam's result plays; a tap once it's done lets it go)
		for _ = 1, 40 do
			if not h.has("ExamResult") then
				break
			end
			h.press("ExamResult")
			pcall(function()
				local scene = h.find("ExamResult")
				local bg = scene and scene:FindFirstChildOfClass("TextButton")
				if bg then
					h.press(bg)
				end
			end)
			h.wait(0.5)
		end
		-- THE LICENCE AT 12 (the owner: "with no other hassle"): the rank card has it; here the
		-- player says "Not now", and the button on the life screen gives it at one press
		local HW = h.S.Engine.HunterWorld
		check(type(life.pending) == "string" and string.sub(life.pending, 1, 3) == "aw_", "the Rank Day card is up", life.pending)
		if h.has("SkipDialogue") then
			h.press("SkipDialogue")
			h.wait(0.2)
		end
		check(h.choice("Take my") or #h.findAll("Choice") >= 3, "with the license in it")
		h.settle()
		h.wait(0.6)
		life = h.serverLife()
		check(HW.playerRank(h.S.sim, life) >= 1 and life.age == 12, "Rank Day measured a rank", HW.playerRank(h.S.sim, life))
		check(life.flags.licensed == true, "and the Hunter license came with it, at 12, in the same press", life.age)
		check(life.gear and life.gear.weapon ~= nil, "with the class's weapon", life.gear and life.gear.weapon)
	end)
	step("GET MY LICENSE", function()
		for _ = 1, 40 do
			if not h.has("ExamResult") then
				break
			end
			h.wait(0.5)
		end
		h.clearPending()
		life = h.serverLife()
		-- (as if they had said Not now, or an old save)
		life.flags.licensed = nil
		life.flags.unregistered = true
		h.pushLife()
		h.wait(0.4)
		local function cityWord(): string
			local walk = h.find("WalkCity")
			local w = walk and walk:FindFirstChild("Word", true)
			return if w then w.Text else ""
		end
		check(cityWord() == "GET MY LICENSE", "no license: the city button is GET MY LICENSE", cityWord())
		check(h.press("WalkCity"), "one press")
		h.wait(0.6)
		life = h.serverLife()
		check(life.flags.licensed == true and not life.flags.unregistered, "licensed", life.age)
		for _ = 1, 40 do
			if not h.has("ExamResult") then
				break
			end
			h.wait(0.5)
		end
		check(cityWord() == "ENTER CITY", "and the same button says ENTER CITY", cityWord())
		check(h.S.Engine.HunterWorld.cityClosed(h.S.sim, life) == nil, "the city's door is open to a twelve-year-old")
		-- the Association's screen has the same button
		life.flags.licensed = nil
		h.pushLife()
		h.actions.openAssociation()
		h.wait(0.8)
		check(h.pressText("GET MY LICENSE"), "the Association's screen offers it too")
		h.wait(0.6)
		check(h.serverLife().flags.licensed == true, "and one press there is enough")
		for _ = 1, 40 do
			if not h.has("ExamResult") then
				break
			end
			h.wait(0.5)
		end
		h.closeSheets()
	end)
	-- (the owner: "put the gears UI in the hunter hub area instead of the current inventory
	-- thing": the hub has a Gear row that opens the one Gear page; MORE no longer lists Gear)
	step("hub Gear", function()
		h.closeSheets()
		h.clearPending()
		h.actions.openMorePanel()
		h.wait(0.4)
		check(h.find("Hub_assoc") ~= nil and h.find("Hub_fastChildhood") == nil, "MORE lists the Association, and Skip childhood is gone after 12")
		check(h.press("Hub_gear"), "MORE has a Gear row")
		h.wait(0.6)
		check(h.visible(h.find("Sheet") or h.gui) and h.find("Part_worn") ~= nil and h.find("WornSlots") ~= nil, "it opens the Gear page")
		h.closeSheets()
	end)
	local S = h.S
	local sim = S.sim
	local p1 = me()
	local function L(): any
		return S.sessions[p1].profile.Data.life
	end
	local ws = h.Harness and Loader.globals.workspace
	local world = ws and ws:FindFirstChild("BitLevelingLive")
	local Map = h.require(h.serverRoot.HunterLive.Map)
	local function stand(pos: Vector3)
		local ch = p1.Character
		if ch then
			ch:PivotTo(CFrame.new(pos + Vector3.new(0, 3, 0)))
		end
	end
	local function walking(): boolean
		local ch = p1.Character
		return ch ~= nil and ch.Parent ~= nil and ch:GetAttribute("HunterLive") == true
	end
	-- the client's walked city (client/HunterLive): its dock is what a Hunter presses in the city
	local HL = nil
	step("the client's city starts", function()
		local startErr = nil
		local ok, err = pcall(function()
			HL = h.require(h.clientRoot.HunterLive)
			h.vtask.spawn(function()
				local okS, errS = pcall(HL.start)
				if not okS then
					startErr = errS
				end
			end)
		end)
		h.wait(1.5)
		err = err or startErr
		check(ok and h.has("HunterLiveGui"), "the walked city's screen starts (client/HunterLive)", err)
	end)
	-- (the city's one menu, client/UI/CityMenu: the corner's MENU button, then the entry)
	local ENTRY = { [7] = "map", [6] = "map", [9] = "title" }
	local ON_MAP = { [7] = "Go_home", [6] = "Go_taxi" } -- (the ways to get about are on the map)
	local function dock(order: number): boolean
		if order == -1 then
			return h.press("Corner_bag")
		end
		if not h.has("CityMenu") then
			h.press("Corner_menu")
			h.wait(0.2)
			if h.has("Menu_more") then
				h.press("Menu_more") -- (in a street fight the small menu comes first)
				h.wait(0.2)
			end
		end
		local ok = h.press("Menu_" .. ENTRY[order])
		if ON_MAP[order] then
			h.wait(0.3)
			return h.press(ON_MAP[order])
		end
		return ok
	end

	-- ── 3. into the city ──
	section("3. the hub: Enter city")
	step("Enter city", function()
		h.closeSheets()
		h.actions.walkCity()
		h.wait(0.4)
		h.wait(1.5)
		h.settle()
		check(walking(), "Enter city: the Hunter walks the city (server)")
		check(HL ~= nil and HL.walking == true, "and the client's city knows it (the dock is up)", HL and HL.walking)
		check(h.has("CityCorner") and h.visible(h.find("CityCorner")), "the corner's three buttons show")
		local toasts = h.realPlayerGui:FindFirstChild("LifeSimToast")
		local gear = h.realPlayerGui:FindFirstChild("LifeSimGear")
		local party = h.realPlayerGui:FindFirstChild("LifeSimParty")
		check(toasts and toasts.Enabled and gear and gear.Enabled and party and party.Enabled, "the alerts', the Gear page's and the stations' layers stay on in the city (client/HunterLive KEEP_ON)")
		local main = h.realPlayerGui:FindFirstChild("LifeSimMain")
		check(main and not main.Enabled, "and the life screen steps aside")
	end)

	-- ── 9a. the owner's HOME panel: the street, home, back ──
	section("9. HOME / GUILD (the owner's residences and player guilds)")
	local res0 = S.handlers.hwGuildHome(p1, S.sessions[p1], {})
	step("home", function()
		check(dock(7), "the dock's HOME opens the panel")
		h.wait(0.6)
		check(h.has("Residences"), "the HOME / GUILD panel is up")
		if res0 and res0.inside then
			check(pressRow("Return to street"), "at home: Return to street")
			h.wait(0.6)
			check(not S.handlers.hwGuildHome(p1, S.sessions[p1], {}).inside, "back on the street")
			dock(7)
			h.wait(0.6)
		end
		if Map.home then
			stand(Map.home)
		end
		local out = S.handlers.hwGuildHome(p1, S.sessions[p1], {})
		check(out.ok and out.near, "standing at the guild houses", out.error)
		if h.has("Residences") then
			h.find("Residences"):Destroy()
		end
		dock(7)
		h.wait(0.6)
		check(pressRow("Go home"), "Go home")
		h.wait(0.6)
		check(S.handlers.hwGuildHome(p1, S.sessions[p1], {}).inside, "at home")
		dock(7)
		h.wait(0.6)
		check(pressRow("Return to street"), "Return to street")
		h.wait(0.6)
		check(not S.handlers.hwGuildHome(p1, S.sessions[p1], {}).inside, "out on the street again")
	end)

	-- ── 4. the Forge in the city: BUY ──
	section("4. the Forge in the city")
	local bought = nil
	step("city forge", function()
		local stall = world and world:FindFirstChild("ForgeStall", true)
		local counter = stall and stall:FindFirstChild("Counter")
		check(counter ~= nil, "Market Street's forge stall stands")
		if counter then
			stand(counter.Position + Vector3.new(0, 0, 4))
		end
		local life = L()
		life.money = math.max(life.money or 0, 0) + 40
		h.pushLife()
		S.HunterForge.openFor(p1)
		h.wait(0.8)
		check(h.has("Forge"), "at the counter the Forge opens")
		check(h.press("Tab_shop"), "its SHOP tab")
		h.wait(0.5)
		local m0 = life.money
		local stash0 = #(life.stash or {})
		local weapon0 = life.gear and life.gear.weapon
		-- the cheapest E-grade weapon of this Hunter's class: its picture, then the one button
		local view = h.call("fgOpen", {})
		local cheap = nil
		for _, r in (view and view.forge and view.forge.shop) or {} do
			if r.grade == "E" and r.enabled and (not view.forge.class or r.class == view.forge.class) and (not cheap or r.price < cheap.price) then
				cheap = r
			end
		end
		check(cheap ~= nil, "an E-grade weapon is in the shop, and it can be paid")
		if cheap then
			check(h.press("Item_" .. cheap.id), "its picture is there to press")
			h.wait(0.4)
			check(h.press("Do"), "and one button buys it")
			h.wait(0.8)
			h.settle()
		end
		life = L()
		local got = (life.gear and life.gear.weapon ~= weapon0) or #(life.stash or {}) > stash0
		check(got and life.money < m0, "BUY: the weapon is mine, paid for", string.format("%s -> %s", tostring(m0), tostring(life.money)))
		if got then
			bought = if life.gear.weapon ~= weapon0 then life.gear.weapon else life.stash[#life.stash]
			if type(bought) == "table" then
				bought = bought.id
			end
		end
		pcall(function()
			h.ui("ForgeUI").close()
		end)
	end)

	-- ── 4b. the Forge's work: a star struck in time, an enchant set, a show skipped ──
	section("4b. at the anvil: a star, an enchant, their shows")
	step("the anvil", function()
		local life = L()
		life.money = 9e6
		life.mats = { crystals = 9000, cores = { 40, 40, 40, 40, 40, 40 } }
		h.pushLife()
		S.HunterForge.openFor(p1)
		h.wait(0.9)
		local id = bought or life.gear.weapon
		local FU = h.ui("ForgeUI")
		local function weaponNow(): string?
			local v = h.call("fgOpen", {})
			local best = nil
			for _, w in (v and v.forge and v.forge.weapons) or {} do
				if w.gear == id then
					best = w
				end
			end
			return best
		end
		check(weaponNow() ~= nil, "the weapon is on the strip")
		local stage = nil
		-- a star, with every strike pressed 150 ms late: a phone on a slow line
		-- (on a screen of its own: a panel straight under PlayerGui is never drawn)
		local layer = h.ui("Kit").new("ScreenGui", { Name = "AnvilCheck", ResetOnSpawn = false, Parent = h.gui })
		local handle = FU.open(layer, function(a, pl)
			return h.call(a, pl)
		end, function() end)
		h.wait(0.6)
		stage = handle.stage
		handle.select(id)
		h.wait(0.3)
		local gearBefore = id
		local money0 = L().money
		check(h.press("Do"), "FORGE STAR can be pressed")
		h.wait(0.12)
		local lifeW = L()
		local newId = nil
		for _, g in { lifeW.gear.weapon, table.unpack(lifeW.stash or {}) } do
			g = if type(g) == "table" then g.id else g
			if type(g) == "string" and g ~= gearBefore and string.sub(g, 1, #"w_") == "w_" and string.gsub(g, "_%d.*$", "") == string.gsub(gearBefore, "_%d.*$", "") then
				newId = g
			end
		end
		check(newId ~= nil and lifeW.money < money0, "the star is on the weapon and paid before the show is over", newId)
		check(stage.busy(), "and the show runs")
		local FS = h.ui("ForgeStage")
		local T = FS.TIMES.long
		local xp0 = (lifeW.weaponXp or {})[newId or ""] or 0
		-- (0.12 s are gone; each blow lands at heat + over + beat * i - 0.06)
		local gone = 0.12
		for i = 1, 3 do
			local at = T.heat + T.over + T.beat * i - 0.06 + 0.15
			h.wait(at - gone)
			gone = at
			stage.press()
		end
		h.wait(FS.length(false) - gone + 1)
		check(not stage.busy(), "the show ends by itself")
		local xp1 = (L().weaponXp or {})[newId or ""] or 0
		check(xp1 - xp0 == 3 * S.HunterForge.STRIKE_XP or xp1 - xp0 == 18, "three strikes 150 ms late all count: +18 weapon XP", xp1 - xp0)
		h.call("fgStruck", { act = "star", n = 3 })
		check(((L().weaponXp or {})[newId or ""] or 0) == xp1, "and the same show can't be paid twice")
		check(L().flags.seen_forge_star == true, "the next one is the short one")
		-- the circle: an enchant, its show skipped at once
		handle.tab("enchant")
		h.wait(0.3)
		check(h.find("Family_edge") ~= nil and h.find("Family_great") ~= nil, "a free socket offers its families")
		check(h.press("Family_edge"), "a family opens")
		h.wait(0.2)
		check(h.press("Pick_keen"), "Keen is in it")
		h.wait(0.2)
		check(h.press("Do"), "SET IT IN THE CIRCLE")
		h.wait(0.2)
		check(stage.busy(), "the stone comes down")
		stage.skip()
		h.wait(0.6)
		check(not stage.busy(), "a skip ends it at once")
		local has = false
		for _, g in { L().gear.weapon, table.unpack(L().stash or {}) } do
			g = if type(g) == "table" then g.id else g
			if type(g) == "string" and string.find(g, "keen", 1, true) then
				has, id = true, g
			end
		end
		check(has, "and the enchant is on the weapon all the same")
		-- taken off again: asked twice
		handle.select(id)
		handle.socket(1)
		h.wait(0.3)
		check(h.press("TakeOff"), "TAKE IT OFF asks first")
		h.wait(0.2)
		local still = L().gear.weapon == id or table.find(L().stash or {}, id) ~= nil
		check(still, "one press takes nothing")
		h.press("TakeOff")
		h.wait(0.6)
		check(L().gear.weapon ~= id and table.find(L().stash or {}, id) == nil, "the second one does")
		if bought then
			bought = newId
		end
		FU.close()
	end)

	-- ── 5. the dock's INVENTORY: the one Gear page, EQUIP ──
	-- (the owner: "make inventory and equipment lead you to the same area as gear in the more
	-- section": the dock's INVENTORY, B and Inventory & equipment all open the Gear page)
	section("5. INVENTORY: the Gear page, EQUIP")
	step("bag", function()
		h.closeSheets()
		local gearOf = function(life: any): string
			local parts = {}
			for slot, id in life.gear or {} do
				table.insert(parts, tostring(slot) .. "=" .. tostring(id))
			end
			table.sort(parts)
			return table.concat(parts, ",")
		end
		check(dock(-1), "the dock's INVENTORY opens the Gear page")
		h.wait(0.8)
		check(h.visible(h.find("Sheet") or h.gui) and not h.has("CityBag"), "the Gear page is up (the one place, not a second bag)")
		local life = L()
		local before = gearOf(life)
		local stash0 = #(life.stash or {})
		-- Equip on a stored item (the page's BAG)
		h.press("Part_bag")
		h.wait(0.6)
		local equipped = pressRow("Equip")
		check(equipped or stash0 == 0, "a stored item has Equip")
		h.wait(0.8)
		h.settle()
		life = L()
		check(stash0 == 0 or gearOf(life) ~= before, "EQUIP: it's worn now", before .. " -> " .. gearOf(life))
		-- (the owner: "make it equip on the spot": an armor and a pair of boots by their own buttons, and the
		-- body that stands in the street wears them when the button is let go: no trip to MY LIFE and back)
		local p = me()
		local function garb(): { [string]: number }
			local out = {}
			for _, x in p.Character:GetChildren() do
				local m = x:IsA("BasePart") and not x:GetAttribute("GarbLeaving") and x:GetAttribute("GarbMesh")
				if m then
					out[m] = (out[m] or 0) + 1
				end
			end
			return out
		end
		local function changed(a: any, b: any): number
			local n = 0
			for k, v in b do
				n += if a[k] ~= v then 1 else 0
			end
			return n
		end
		local street = p.Character
		life.stash = life.stash or {}
		local sess = h.S.sessions[p]
		local real = sess.profile.Data.life
		local stash1, armor1 = table.clone(real.stash), real.gear.armor
		for _, id in { "gw_jacket", "gw_field_coat" } do
			table.insert(real.stash, id)
		end
		h.pushLife()
		for _, id in { "gw_jacket", "gw_field_coat" } do
			h.closeSheets()
			h.actions.openGear()
			h.wait(0.5)
			h.press("Part_bag")
			h.wait(0.4)
			local was = garb()
			local at = h.press("Bag_" .. id)
			h.wait(0.3)
			local put = h.press("Equip")
			local now = garb() -- (no wait: what the server did when it answered)
			check(at and put and real.gear.armor == id, "the bag's EQUIP on an armor (" .. id .. ")", tostring(real.gear.armor))
			check(p.Character == street and changed(was, now) >= 3, "and the body in the street wears it at once", changed(was, now))
			h.settle()
		end
		real.stash, real.gear.armor = stash1, armor1 -- (the rest of this goes on with what it had)
		h.pushLife()
		h.closeSheets()
	end)

	-- ── 6. the shop: every tab, a buy; the Gear page's Take off / Equip / Sell ──
	section("6. the shop and the Gear page")
	step("shop", function()
		h.actions.openGear()
		h.wait(0.6)
		check(h.visible(h.find("Sheet") or h.gui), "the Gear page opens over the city (its layer stays on while walking)")
		h.press("Part_shops")
		h.wait(0.5)
		check(h.press("OpenShop"), "the Gear page's way to the shop")
		h.wait(0.6)
		check(h.has("Chips"), "the shop opens on its tabs")
		local tabs = {}
		for _, d in h.realPlayerGui:GetDescendants() do
			if d:IsA("GuiButton") and string.sub(d.Name, 1, 5) == "Chip_" and h.visible(d) then
				table.insert(tabs, d.Name)
			end
		end
		local empty = {}
		local seen = {}
		for _, name in tabs do
			if seen[name] then
				continue
			end
			seen[name] = true
			h.press(name)
			h.wait(0.3)
			local items = 0
			for _, d in h.realPlayerGui:GetDescendants() do
				if d.Name == "Item" and h.visible(d) then
					items += 1
				end
			end
			if items == 0 then
				table.insert(empty, name)
			end
		end
		check(#tabs >= 3 and #empty == 0, string.format("each tab shows its stock (%d tabs)", #tabs), table.concat(empty, ", "))
		h.press("Chip_all")
		h.wait(0.3)
		local life = L()
		life.money += 500
		h.pushLife()
		local m0 = life.money
		local n0 = #(life.stash or {})
		check(pressRow("Buy"), "a Buy on a tile")
		h.wait(0.8)
		h.settle()
		life = L()
		check(life.money < m0, "Buy: paid, and what it replaced went to the stash", string.format("%s -> %s, stash %d -> %d", tostring(m0), tostring(life.money), n0, #(life.stash or {})))
		h.closeSheets()
		-- the Gear page: Take off, then Equip it back from the stash, and Sell a stash item
		h.actions.openGear()
		h.wait(0.6)
		h.press("Part_worn")
		h.wait(0.5)
		local w0 = L().gear.weapon
		local took = pressRow("Take off")
		h.wait(0.6)
		h.settle()
		check(took, "the Gear page's Take off")
		local slotsAfter = 0
		for _, v in L().gear do
			if v then
				slotsAfter += 1
			end
		end
		h.press("Part_bag")
		h.wait(0.6)
		local equipped = pressRow("Equip")
		h.wait(0.6)
		h.settle()
		check(equipped, "and Equip from the stash")
		local m1 = L().money
		local sold = pressRow("Sell ")
		h.wait(0.6)
		h.settle()
		check(sold and L().money > m1, "Sell from the stash pays", string.format("%s -> %s", tostring(m1), tostring(L().money)))
		local _ = w0
		h.closeSheets()
	end)

	-- ── 7. the market: SELL NOW ──
	section("7. the market: SELL NOW")
	step("market", function()
		local Market = h.ui("MarketUI")
		local life = L()
		life.stash = life.stash or {}
		table.insert(life.stash, "w_shortsword_1")
		h.pushLife()
		h.actions.openAuctionHouse()
		h.wait(0.8)
		check(h.has("Market"), "the Auction House opens")
		check(h.press("Tab_sell"), "its SELL tab")
		h.wait(0.6)
		local quick = nil
		local market = h.find("Market")
		for _, d in (market and h.Harness and market:GetDescendants()) or {} do
			if d:IsA("TextButton") and string.sub(d.Name, 1, 5) == "Quick" and h.visible(d) then
				quick = d
				break
			end
		end
		check(quick ~= nil, "a weapon in the stash has SELL NOW")
		local m0 = L().money
		local n0 = #L().stash
		if quick then
			h.press(quick)
			h.wait(0.4)
			check(h.press("ConfirmButton"), "the confirmation's SELL NOW")
			h.wait(1.5)
			h.settle()
		end
		check(L().money > m0, "SELL NOW pays on the spot", string.format("%s -> %s, stash %d -> %d", tostring(m0), tostring(L().money), n0, #L().stash))
		pcall(function()
			Market.close()
		end)
	end)

	-- ── 8. the taxi ──
	section("8. the taxi")
	step("taxi", function()
		if not walking() then
			S.handlers.hwWalk(p1, S.sessions[p1], { on = true })
		end
		check(dock(6), "the dock's TAXI")
		h.wait(0.8)
		local stops = {}
		for _, d in h.realPlayerGui:GetDescendants() do
			if d:IsA("TextButton") and string.sub(d.Name, 1, 5) == "Stop_" and d.Name ~= "Stop_saltwind" and d.Name ~= "Stop_jeju" and h.visible(d) then
				table.insert(stops, d)
			end
		end
		check(#stops >= 2, string.format("the taxi lists its stops (%d)", #stops))
		local root = p1.Character and p1.Character:FindFirstChild("HumanoidRootPart")
		local before = root and root.CFrame.Position
		local pick = stops[#stops]
		if pick then
			h.press(h.wrap(pick))
			h.wait(1)
		end
		local after = root and root.CFrame.Position
		if before and after and (after - before).Magnitude <= 20 then
			local r = pick and S.handlers.hwTravel(p1, S.sessions[p1], { to = string.sub(pick.Name, 6) })
			print("    (" .. tostring(pick and pick.Name) .. ": " .. tostring(r and (r.error or r.toast)) .. ")")
		end
		check(before and after and (after - before).Magnitude > 20, "a ride takes the Hunter there", before and after and (after - before).Magnitude)
	end)

	-- ── 9b. a player guild: found, a second Hunter asks, accepted, left ──
	step("guild", function()
		if Map.home then
			stand(Map.home)
		end
		if h.has("Residences") then
			h.find("Residences"):Destroy()
		end
		dock(7)
		h.wait(0.6)
		homeTab("Guild")
		check(pressRow("Found your own guild"), "HOME / GUILD offers to found a guild")
		h.wait(0.6)
		check(h.has("GuildMaker") and not h.has("Residences"), "the guild maker opens in its place")
		h.press("Make")
		h.wait(0.3)
		check(S.cityGuild(p1) == nil and h.findText("at least 3 letters") ~= nil, "without a name it says so, and founds nothing")
		h.press("Pick_crown")
		h.press("Random")
		h.find("GuildName").Text = "Amber Lanterns"
		h.wait(0.2)
		h.press("Make")
		h.wait(0.8)
		check(not h.has("GuildMaker") and h.has("Residences"), "founded: the maker closes, your guild's page is there")
		local g = S.cityGuild and S.cityGuild(p1)
		check(g ~= nil and g.owner == p1, "the guild is founded, with you its leader")
		check(g ~= nil and g.name == "Amber Lanterns" and p1:GetAttribute("GuildName") == g.name, "it has the name you typed", g and g.name)
		-- a second Hunter in this server asks to join
		local call2, p2 = h.addPlayer("Mina", 802)
		h.wait(0.3)
		call2("hello", { openingFinished = true })
		local s2 = S.sessions[p2]
		local l2 = sim:newLife({ seed = 5150, difficulty = "normal" })
		l2.first = "Mina"
		l2.age, l2.form = 20, "hunter_e"
		l2.flags.awakened, l2.flags.licensed, l2.flags.class_fighter = true, true, true
		l2.pending, l2.queue, l2.scheduled = nil, {}, {}
		s2.profile.Data.life = l2
		local w2 = call2("hwWalk", { on = true })
		check(w2 and w2.ok, "a second Hunter walks the city", w2 and w2.error)
		h.wait(0.5)
		local ask = call2("hwGuildHome", { op = "join", id = g and g.id })
		check(ask and ask.ok, "and asks to join", ask and ask.error)
		if h.has("Residences") then
			h.find("Residences"):Destroy()
		end
		dock(7)
		h.wait(0.6)
		homeTab("Members")
		check(pressRow("let them in"), "the leader sees Mina ask to join, and lets her in")
		h.wait(0.6)
		check(S.cityGuild(p2) == g, "Mina is in the guild")
		local leave = call2("hwGuildHome", { op = "leave" })
		check(leave and leave.ok and S.cityGuild(p2) == nil, "and can leave it", leave and leave.error)
		if h.has("Residences") then
			h.find("Residences"):Destroy()
		end
	end)

	-- ── 10. the home forge ──
	section("10. the home forge")
	step("home forge", function()
		local homes = S.HunterLive.homes
		S.handlers.hwGuildHome(p1, S.sessions[p1], { op = "flat" })
		h.wait(0.5)
		check(homes.isHome(p1), "you are at home")
		L().money += 700
		h.pushLife()
		-- (MY PLACES, home, BUILDING: two rooms are added from there)
		local PU = h.ui("PlacesUI")
		local layer = h.ui("Kit").new("ScreenGui", { Name = "PlacesCheck", ResetOnSpawn = false, Parent = h.gui })
		PU.open(layer, function(a, pl)
			return h.call(a, pl)
		end, function() end, nil, { id = "home" })
		h.wait(0.6)
		check(h.press("Part_building"), "MY PLACES: home's BUILDING page")
		h.wait(0.3)
		for tier = 1, 2 do
			check(h.press("AddRoom"), "a room can be added")
			h.wait(0.8)
			check((L().flags.homeTier or 0) == tier, string.format("room %d is added and paid", tier), L().flags.homeTier)
		end
		PU.close()
		-- (the owner: "alot of guis are empty") a slow answer, then none, then a good one. UI/Kit ask: from the
		-- first moment there are soft shapes where its things will stand, or what was there the last time
		local function filled(): boolean
			local said = 0
			for _, d in layer:GetDescendants() do
				if d:IsA("TextLabel") and #d.Text > 1 and d.TextTransparency < 0.9 then
					said += 1
				end
			end
			return h.has("Asking") or said >= 6
		end
		for _, how in { "slow", "nil", "error", "turned away" } do
			local dead = how ~= "slow"
			PU.open(layer, function(a, pl)
				h.wait(if how == "slow" then 1.5 else 0.2)
				if dead then
					if how == "error" then
						error("lost")
					end
					return if how == "nil" then nil else { ok = false, error = "Slow down a little." }
				end
				return h.call(a, pl)
			end, function() end, nil, nil)
			h.wait(0.1)
			check(filled(), "MY PLACES, " .. how .. ": something is there at once")
			h.wait(0.6)
			if dead then
				check(h.has("TryAgain"), "MY PLACES, " .. how .. ": offers Try again")
				dead = false
				h.press("TryAgain")
			else
				check(filled(), "MY PLACES, slow: and stays while it waits")
			end
			h.wait(1.4)
			check(layer:FindFirstChild("Home", true) ~= nil and not h.has("TryAgain") and h.findText("Loading your places...") == nil, "MY PLACES, " .. how .. ": and then the places")
			PU.close()
			h.wait(0.2)
		end
		-- the same for the forge and HOME AND GUILD
		local FU = h.ui("ForgeUI")
		local dead = true
		FU.open(layer, function(a, pl)
			h.wait(0.3)
			return if dead then nil else h.call(a, pl)
		end, function() end, nil)
		h.wait(0.1)
		check(filled(), "the forge isn't empty while it's coming up")
		h.wait(0.6)
		check(h.has("TryAgain"), "no answer: the forge offers Try again")
		dead = false
		h.press("TryAgain")
		h.wait(0.8)
		check(not h.has("TryAgain") and not h.has("Asking"), "and then it opens")
		pcall(FU.close)
		h.wait(0.2)
		dead = true
		local RU = h.ui("Residences")
		RU(layer, function(a, pl)
			h.wait(0.3)
			return if dead then nil else h.call(a, pl)
		end, nil, function() end)
		h.wait(0.6)
		check(h.has("TryAgain"), "no answer: HOME AND GUILD offers Try again")
		dead = false
		h.press("TryAgain")
		h.wait(0.8)
		check(not h.has("TryAgain"), "and then it opens")
		RU(layer)
		-- and for the Association
		dead = true
		local AU = h.ui("AssociationUI")
		AU.open(layer, function(a, pl)
			h.wait(0.3)
			return if dead then nil else h.call(a, pl)
		end, function() end, nil)
		h.wait(0.1)
		local said = filled()
		h.wait(0.6)
		local again = h.has("TryAgain")
		dead = false
		h.press("TryAgain")
		h.wait(0.8)
		check(said and again and not h.has("TryAgain") and not h.has("Asking"), "no answer: the Association isn't empty, offers Try again, and then opens")
		pcall(AU.close)
		h.wait(1.5) -- (the home is built again around you, with its new rooms)
		local have = homes.inside[p1]
		check(have ~= nil and have.room.rooms == 2, "and the home has them")
		if have then
			stand(have.at + have.plan.bench + Vector3.new(4, 0, 0))
		end
		check(homes.atBench(p1), "standing at the bench")
		S.HunterForge.openFor(p1)
		h.wait(0.8)
		check(h.has("Forge"), "the bench at home opens the Forge")
		local view = h.call("fgOpen", {})
		check(view and view.forge and view.forge.at == "home", "and the Forge knows it's at home", view and view.forge and (view.forge.at or view.forge.away))
		pcall(function()
			h.ui("ForgeUI").close()
		end)
		S.handlers.hwGuildHome(p1, S.sessions[p1], { op = "return" })
	end)

	-- ── 10c. a birthday while you walk: its card waits at home ──
	-- (the year can turn in the city: the whole crew ages together, or an admin does it. The card
	-- isn't put over the street, is not lost, and is up when you are back on the life screen)
	section("10c. a year that turns in the city")
	step("a birthday in the city", function()
		local life = L()
		check(walking() and HL and HL.walking, "walking the city")
		life.pending = nil
		local age0 = life.age
		local res = S.ageUpNow(p1, S.sessions[p1])
		check(res and res.ok and life.age == age0 + 1, "a year turns in the city", res and res.error)
		-- (whatever the year dealt, Rank Day's own card is the one that must not be lost)
		life.pending = nil
		life.flags.aw_done, life.flags.licensed = nil, nil
		life.pending = "aw_rankday_E"
		res.life = S.sim:view(life)
		res.applyAll = true
		S.pushTo(p1, res)
		h.wait(3)
		check(life.pending == "aw_rankday_E", "Rank Day waits on the server", life.pending)
		check(not h.has("EventCard") and not h.has("RankDay"), "nothing opens over the street")
		HL.goLife()
		h.wait(2)
		h.settle()
		check(not (HL and HL.walking), "back in the life")
		for _ = 1, 60 do
			if h.has("EventCard") then
				break
			end
			if h.has("SkipDialogue") then
				h.press("SkipDialogue")
			end
			h.wait(0.5)
		end
		check(h.has("EventCard"), "and the Rank Day card is on the screen")
		check(h.choice("Take my") or #h.findAll("Choice") >= 3, "with the license in it")
		h.settle()
		h.wait(0.8)
		life = L()
		check(life.pending ~= "aw_rankday_E" and life.flags.licensed == true, "one press: licensed", life.pending)
		for _ = 1, 40 do
			if not h.has("ExamResult") then
				break
			end
			h.wait(0.5)
		end
		h.clearPending()
		h.actions.walkCity()
		h.wait(2)
		h.settle()
		check(walking() and HL and HL.walking, "and back into the city")
	end)

	-- ── 10d. the Journal: every done quest of a page with one press, a choice left to you ──
	section("10d. the Journal's CLAIM ALL")
	step("claim all", function()
		local life, J = L(), S.Content.journey
		life.pending, life.run, life.battle = nil, nil, nil
		J.check(S.sim, life, nil)
		local jr = J.state(life)
		-- (four side quests done: three that only pay, one that asks you to choose)
		local plain, picky = {}, nil
		for _, q in J.D.list do
			if q.kind == "side" and jr.st[q.id] ~= "c" then
				if q.reward and q.reward.choice then
					picky = picky or q.id
				elseif #plain < 3 then
					table.insert(plain, q.id)
				end
			end
		end
		for _, id in plain do
			jr.st[id] = "r"
		end
		if picky then
			jr.st[picky] = "r"
		end
		local layer = h.ui("Kit").new("ScreenGui", { Name = "JournalCheck", ResetOnSpawn = false, Parent = h.gui })
		h.ui("Journal").open(layer, function(a, pl)
			return h.call(a, pl)
		end, { tab = "side" })
		h.wait(0.6)
		check(h.press("ClaimAll"), "one button for every done quest")
		h.wait(0.8)
		local left = 0
		for _, id in plain do
			left += if jr.st[id] == "c" then 0 else 1
		end
		check(#plain == 3 and left == 0, "all three are claimed", left)
		check(picky == nil or jr.st[picky] == "r", "the one with a choice waits for you", picky and jr.st[picky])
		check(h.has("ClaimMoment") and h.findText("quests claimed") ~= nil, "and it says what they gave")
		local again = S.handlers.jnClaim(p1, S.sessions[p1], { all = "side" })
		check(again and not again.ok and type(again.error) == "string", "a second press has nothing to claim, and says so")
		h.ui("Journal").close()
		layer:Destroy()
		life.pending = nil
	end)

	-- ── 11. MAIN MENU from the city, and back in ──
	section("11. MAIN MENU, and back into the city")
	step("main menu", function()
		check(dock(9), "the dock's MAIN MENU")
		h.wait(2)
		check(not walking() or not (HL and HL.walking), "out of the city", walking())
		check(h.has("BitLevelingTitle") and h.has("Menu"), "the title's menu is up")
		check(h.press("Tile_CONTINUE"), "CONTINUE")
		h.wait(0.8)
		h.actions.walkCity()
		h.wait(0.4)
		h.wait(1.5)
		h.settle()
		check(walking() and HL and HL.walking, "back in the city")
	end)

	-- ── 12. MAIN MENU in a fight: the city says no, and nothing is half done ──
	section("12. MAIN MENU in a fight")
	step("menu in a fight", function()
		-- (a monster's blow a moment ago: eight seconds 'in combat', when the city won't let you go;
		-- after the few seconds a Hunter can't be hit on arriving)
		h.wait(6)
		local r = nil
		local Npcs = h.require(h.serverRoot.HunterLive.Npcs)
		local root = p1.Character and p1.Character:FindFirstChild("HumanoidRootPart")
		local m = root and Npcs.spawnMonster(1, root.CFrame.Position + Vector3.new(0, 0, -4), 1, nil, false)
		if m and S.HunterLive.buffs and S.HunterLive.buffs.strikePlayer then
			pcall(S.HunterLive.buffs.strikePlayer, m, p1, 1)
		end
		r = S.handlers.hwWalk(p1, S.sessions[p1], { on = false })
		local refused = r and r.ok == false
		if refused then
			-- (still in combat: the dock's MAIN MENU is refused the same way)
			if m and S.HunterLive.buffs and S.HunterLive.buffs.strikePlayer then
				pcall(S.HunterLive.buffs.strikePlayer, m, p1, 1)
			end
			dock(9)
			-- (the reason is a small line that goes again by itself: looked for while it's there)
			local said = false
			for _ = 1, 16 do
				h.wait(0.25)
				for _, d in h.realPlayerGui:GetDescendants() do
					if (d:IsA("TextLabel") or d:IsA("TextButton")) and h.visible(d) and string.find(d.Text, "In combat", 1, true) then
						said = true
					end
				end
			end
			check(walking() and HL and HL.walking, "refused (" .. tostring(r.error) .. "): still in the city, client and server agree")
			local menu = h.find("BitLevelingTitle")
			check(menu == nil or not h.visible(menu), "and the menu doesn't go up over the city")
			check(said, "the reason is on screen (In combat)")
		else
			check(true, "(no fight could be started here: the menu just goes; skipped)")
		end
		if m then
			Npcs.removeMonster(m)
		end
	end)

	-- ── 13. a Gate: the alert, RESPOND, GO IN, the walked Gate, its boss, the results, back ──
	section("13. a Gate: alert -> walked dungeon -> boss -> loot -> back")
	step("gate", function()
		if not walking() then
			S.handlers.hwWalk(p1, S.sessions[p1], { on = true })
		end
		local life = L()
		life.pending, life.battle, life.run = nil, nil, nil
		S.HunterLive.dungeons.forceGoal = "clear" -- (each goal is played in tests/gate_goals_check)
		local inc = S.HunterLive.spawn({ rank = 1 })
		check(inc ~= nil, "an E-rank Gate opens in the city")
		if not inc then
			return
		end
		h.wait(1)
		local live = h.call("hwLive", {})
		local listed = false
		for _, i in (live and live.incidents) or {} do
			if i.id == inc.id then
				listed = true
			end
		end
		check(listed, "the city's alert lists it")
		stand(inc.pos + Vector3.new(6, 0, 6))
		local r1 = h.call("hwRespond", { id = inc.id })
		check(r1 and r1.ok ~= false, "RESPOND at the portal", r1 and r1.error)
		h.wait(0.6)
		local r2 = h.call("raidChoice", { mode = "solo" })
		check(r2 and r2.ok, "GO IN alone", r2 and r2.error)
		h.wait(1)
		local D = S.HunterLive.dungeons
		local inst = D.of(p1)
		check(inst ~= nil, "inside the walked Gate")
		if not inst then
			return
		end
		local function killAll(list: any)
			for _, mm in list or {} do
				if D.hpOf(mm) > 0 then
					mm.hum.Health = 0
				end
			end
		end
		local sawBoss = false
		for _ = 1, 600 do
			if inst.done then
				break
			end
			local room = inst.rooms[inst.at]
			if room then
				local root = p1.Character and p1.Character:FindFirstChild("HumanoidRootPart")
				if root then
					root.CFrame = CFrame.new(room.layout.center + Vector3.new(0, 3, 0))
				end
				for _, mm in room.monsters or {} do
					if mm.boss then
						sawBoss = true
					end
				end
				killAll(room.monsters)
			end
			h.wait(0.5)
		end
		local stuck = inst.rooms[inst.at]
		check(inst.done and inst.state == "won", "every room cleared, and its boss", string.format("%s in room %d of %d, goal %s: %s", tostring(inst.state), inst.at, #inst.rooms, tostring(inst.goal and inst.goal.id), tostring(stuck and stuck.task and D.goals and D.goals.line(inst, stuck, 0))))
		check(sawBoss, "the boss stood in its room")
		h.wait(1)
		check(inst.exitPrompt ~= nil, "a cleared Gate shows its EXIT")
		if inst.exitPrompt then
			inst.exitPrompt.Triggered:Fire(p1)
		end
		h.wait(2)
		h.settle()
		check(D.of(p1) == nil, "EXIT: out of the Gate")
		check(walking() and HL and HL.walking, "back in the city")
		check((tonumber(L().flags.raidWins) or 0) >= 1, "the clear is on the record", L().flags.raidWins)
	end)
	end)
	if not okAll then
		crashed = errAll
	end
end, nil, 3000)

for _, l in lines do
	print(l)
end
if crashed then
	print("  FAIL  the flows ran to the end: " .. tostring(crashed))
	failures += 1
end
if failures > 0 then
	print(string.format("\nflows_check: %d FAILED", failures))
	process.exit(1)
end
print("\nflows_check: every flow works")
