--[[
	THE ASSETS SCREEN (BitLeveling): the very expensive things you own, what each one gives, what
	it costs to keep, and what to buy next. In-game won only (nothing here is sold for Robux).
		OWNED       everything you own with what it gives and its upkeep, all the effects added
		            up, last year's income and upkeep, WHAT TO BUY NEXT, and what your assets do
		            out in the city (open your Gate, call your guards, heal)
		BUILDINGS, BUSINESSES, MORE   every asset: its tiers, BUY / UPGRADE, SELL (half back)
		AUCTION     the Association's grand auction: one relic a year, at its hammer price
	Every button that can't be pressed says why. The server does every check
	(server/HunterEstate: asView, asBuy, asSell, asRelic, asHeal; server/HunterLive/Association:
	asGate, asGuards); this only asks.
		AssetsUI.open(gui, call, toast?, view?)   AssetsUI.close()
]]

local Theme = require(script.Parent:WaitForChild("Theme"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local EstateKit = require(script.Parent:WaitForChild("EstateKit"))
local C = Theme.colors

local AssetsUI = {}
local open: Frame? = nil
local GOLD, BLUE, GREEN = EstateKit.GOLD, EstateKit.BLUE, EstateKit.GREEN
local cash = EstateKit.cash
local TABS = { { "owned", "OWNED" }, { "building", "BUILDINGS" }, { "business", "BUSINESSES" }, { "more", "MORE" }, { "auction", "AUCTION" } }

function AssetsUI.close()
	if open then
		open:Destroy()
		open = nil
	end
end

function AssetsUI.open(gui: ScreenGui, call: (string, any?) -> any, toast: ((string, Color3?) -> ())?, first: any?)
	AssetsUI.close()
	local m = HunterUi.modal(gui, { name = "Assets", title = "Assets", color = GOLD, maxSize = Vector2.new(900, 720), zIndex = 25, onClose = AssetsUI.close })
	open = m.frame
	local narrow = false
	pcall(function()
		narrow = (gui :: any).AbsoluteSize.X > 1 and (gui :: any).AbsoluteSize.X < 700
	end)
	local k = EstateKit.on(m.body, narrow)
	local view: any = first
	local tab = "owned"
	local armed: string? = nil
	local message: { text: string, good: boolean }? = nil
	local render: () -> ()

	local function act(action: string, payload: any)
		local res = call(action, payload)
		if res and res.assets then
			view = res.assets
		end
		if res and (res.toast or res.error) then
			message = { text = res.toast or res.error, good = res.ok == true }
			if toast then
				toast(message.text, if res.ok then C.good else C.crimsonHi)
			end
		end
		render()
	end
	local function costLine(t: any): string
		local bits = { "Upkeep " .. (if (t.upkeep or 0) > 0 then cash(t.upkeep) .. " a year" else "none") }
		if (t.income or 0) > 0 then
			table.insert(bits, "earns about " .. cash(t.income) .. " a year")
		end
		return table.concat(bits, "   ·   ")
	end

	local function assetRow(row: any, shop: boolean)
		local lines: { any } = {
			{ text = string.format("<b>%s</b>%s", (row.now and row.now.name) or row.name, if row.tier > 0 then string.format("  ·  tier %d of %d", row.tier, row.tiers) else ""), color = C.text, size = 14 },
		}
		if row.tier == 0 or shop then
			table.insert(lines, { text = row.line, size = 12 })
		end
		if row.now then
			table.insert(lines, { text = "Gives: " .. row.now.gives, color = if row.shut or row.idle then C.faint else C.good, size = 13 })
			table.insert(lines, { text = costLine(row.now), size = 12 })
			if row.shut then
				table.insert(lines, { text = "SHUT this year: the upkeep wasn't paid. It opens again the year you can pay it.", color = C.crimsonHi, size = 12 })
			elseif row.idle then
				table.insert(lines, { text = row.idle, color = C.crimsonHi, size = 12 })
			end
			if row.inherit then
				table.insert(lines, { text = "Your heir keeps it.", size = 12, color = C.faint })
			end
		end
		local nxt = row.next
		if nxt and (shop or row.tier > 0) then
			table.insert(lines, { text = string.format("%s: <b>%s</b>   ·   %s", if row.tier > 0 then "Next" else "Buy", nxt.name, cash(nxt.price)), color = GOLD, size = 13 })
			table.insert(lines, { text = "Gives: " .. nxt.gives, size = 12 })
			table.insert(lines, { text = costLine(nxt), size = 12 })
			if not nxt.ok then
				table.insert(lines, k.why(nxt.why))
			end
		elseif not nxt and row.tier > 0 then
			table.insert(lines, { text = "Top tier.", color = C.faint, size = 12 })
		end
		if armed == row.id then
			table.insert(lines, { text = string.format("Press SURE? SELL to sell it for %s (half of what it cost).", cash(row.sellFor)), color = C.crimsonHi, size = 12 })
		end
		k.block(if row.tier > 0 then GOLD else BLUE, lines, function(side)
			if row.tier > 0 then
				k.button(side, if armed == row.id then "SURE? SELL" else "SELL", C.crimson, true, function()
					if armed ~= row.id then
						armed = row.id
						render()
						return
					end
					armed = nil
					act("asSell", { id = row.id })
				end, 1)
			end
			if nxt then
				k.button(side, if row.tier > 0 then "UPGRADE" else "BUY", GOLD, nxt.ok == true, function()
					armed = nil
					act("asBuy", { id = row.id })
				end, 2)
			end
		end)
	end

	local function owned()
		k.heading(string.format("YOU OWN %d   ·   UPKEEP %s A YEAR   ·   INCOME %s A YEAR", view.owned or 0, cash(view.upkeep), cash(view.income)))
		if type(view.last) == "table" then
			k.note(string.format("Last year: earned %s, cost %s to run, %s%s.", cash(view.last.income), cash(view.last.upkeep), if (view.last.net or 0) >= 0 then "+" else "", cash(view.last.net)), if (view.last.net or 0) >= 0 then C.good else C.crimsonHi)
		end
		if #(view.effects or {}) > 0 then
			k.block(GREEN, { { text = "WHAT IT ALL GIVES YOU", color = C.text, size = 14 }, { text = table.concat(view.effects, "   ·   "), color = C.good } }, nil)
		end
		-- (out in the city: what your assets do right now)
		k.block(BLUE, {
			{ text = "USE YOUR ASSETS", color = C.text, size = 14 },
			{ text = if view.walking then "You are in the city: your Gate opens near you, and your guards come to you." else "Walk the city to open your private Gate or call your guards. A heal works anywhere.", size = 12 },
		}, function(side)
			k.button(side, "HEAL (" .. (if (view.heal or 0) > 0 then cash(view.heal) else "free") .. ")", GREEN, true, function()
				act("asHeal", nil)
			end, 1)
			k.button(side, "PRACTICE GATE", BLUE, view.walking == true, function()
				act("asGate", { practice = true })
			end, 2)
			k.button(side, "OPEN MY GATE", GOLD, view.walking == true, function()
				act("asGate", {})
			end, 3)
			k.button(side, "CALL GUARDS", GOLD, view.walking == true, function()
				act("asGuards", nil)
			end, 4)
		end)
		if view.next then
			k.block(GOLD, {
				{ text = "WHAT TO BUY NEXT", color = C.text, size = 14 },
				{ text = string.format("<b>%s</b>   ·   %s", view.next.name, cash(view.next.price)), color = GOLD },
				{ text = "Gives: " .. view.next.gives, size = 12 },
				{ text = if view.next.ok then "You can afford it now." else string.format("You have %s. Gates, missions and businesses pay.", cash(view.money)), size = 12, color = if view.next.ok then C.good else C.sub },
			}, function(side)
				k.button(side, "BUY", GOLD, view.next.ok == true, function()
					act("asBuy", { id = view.next.id })
				end)
			end)
		end
		local any = false
		for _, g in view.groups or {} do
			for _, row in g.rows do
				if row.tier > 0 then
					any = true
					assetRow(row, false)
				end
			end
		end
		for _, r in view.relics or {} do
			any = true
			k.block(GOLD, { { text = "<b>" .. r.name .. "</b>  ·  relic", color = C.text, size = 14 }, { text = "Gives: " .. r.gives, color = C.good }, { text = "No upkeep. Your heir keeps it.", size = 12, color = C.faint } }, nil)
		end
		if not any then
			k.note("You own nothing yet. Look at BUILDINGS and BUSINESSES: the cheapest start at a few hundred million won.", C.faint)
		end
	end
	local function shop(groups: { string })
		k.note("An asset has tiers: buy the first, then upgrade. Upkeep is paid every year; if you can't pay, it is shut that year. Selling gives half back.")
		for _, g in view.groups or {} do
			if table.find(groups, g.id) then
				k.heading(g.name)
				for _, row in g.rows do
					assetRow(row, true)
				end
			end
		end
	end
	local function auction()
		local lot = view.auction
		k.heading("THE GRAND AUCTION")
		k.note("Once a year the Association sells one relic from before the Gates. No bidding wars and no luck: pay the hammer price and it is yours. A new lot comes next year.")
		if lot then
			local lines: { any } = {
				{ text = "THIS YEAR'S LOT: <b>" .. lot.name .. "</b>", color = C.text, size = 15 },
				{ text = "Gives: " .. lot.gives, color = C.good },
				{ text = "Hammer price: " .. cash(lot.price) .. "   ·   no upkeep   ·   your heir keeps it", size = 12 },
			}
			if lot.owned then
				table.insert(lines, { text = "You own it.", color = C.good, size = 12 })
			elseif not lot.ok then
				table.insert(lines, k.why(if (view.age or 0) < 18 then "You have to be 18 to bid." else string.format("You have %s.", cash(view.money))))
			end
			k.block(GOLD, lines, function(side)
				k.button(side, "PAY THE HAMMER PRICE", GOLD, lot.ok == true, function()
					act("asRelic", { id = lot.id })
				end)
			end)
		end
		local g = lot and lot.gear
		if g then
			local lines: { any } = {
				{ text = "THIS YEAR'S EQUIPMENT: <b>" .. g.name .. "</b>", color = C.text, size = 15 },
				{ text = tostring(g.gives), color = C.good },
				{ text = "Hammer price: " .. cash(g.price) .. "   ·   sold nowhere else", size = 12 },
			}
			if g.owned then
				table.insert(lines, { text = "You own it.", color = C.good, size = 12 })
			elseif not g.ok then
				table.insert(lines, k.why(if (view.age or 0) < 18 then "You have to be 18 to bid." else string.format("You have %s.", cash(view.money))))
			end
			k.block(GOLD, lines, function(side)
				k.button(side, "PAY THE HAMMER PRICE", GOLD, g.ok == true, function()
					act("asLot", nil)
				end)
			end)
		end
		k.heading("YOUR RELICS")
		if #(view.relics or {}) == 0 then
			k.note("None yet.", C.faint)
		end
		for _, r in view.relics or {} do
			k.note(r.name .. ": " .. r.gives, C.text)
		end
	end

	render = function()
		k.clear()
		if not view then
			k.note("Counting what you own...")
			return
		end
		m.sub.Text = string.format('Money <font color="#ffc85a"><b>%s</b></font>  ·  %d owned  ·  upkeep %s a year', cash(view.money), view.owned or 0, cash(view.upkeep))
		if message then
			k.note(message.text, if message.good then C.good else C.crimsonHi)
		end
		if tab == "owned" then
			owned()
		elseif tab == "building" then
			shop({ "building" })
		elseif tab == "business" then
			shop({ "business" })
		elseif tab == "more" then
			shop({ "transport", "people" })
		else
			auction()
		end
	end
	for _, t in TABS do
		m.tab(t[1], t[2], function()
			tab = t[1]
			armed = nil
			render()
		end)
	end
	m.setTab(tab)
	render()
	if not first then
		task.spawn(act, "asView", nil)
	end
	return {
		tab = function(id: string)
			tab = id
			m.setTab(id)
			render()
		end,
	}
end

return AssetsUI
