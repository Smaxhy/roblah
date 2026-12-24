--[[
	THE HUNTER ASSOCIATION SCREEN (BitLeveling): your standing and everything the Association
	does for a Hunter. Opened from MORE on the life screen, and by the Association's desk at the
	HQ in the walked city (the server pushes { assocDesk = view, open = true }).
		STANDING   your tier, what it gives (levy, permits, pension, legal cover), strikes,
		           fines, the branch and its rule, medals, and the next tier
		DESK       Gate permits, the licence, fines, bounty slips
		EXCHANGE   the crystal exchange (this year's prices, up or down) and core appraisal
		QUESTS     crystal quests from the Association and your guild
		JOBS       the missions board (server/HunterLive/Missions): jobs, exams, sponsors
	Every button that can't be pressed says why. The server does every check
	(server/HunterEstate: hqView, hqDo; server/HunterLive/Missions: hwWork); this only asks.
		AssociationUI.open(gui, call, toast?, view?, tab?, getLicence?)   AssociationUI.close()
]]

local Theme = require(script.Parent:WaitForChild("Theme"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local EstateKit = require(script.Parent:WaitForChild("EstateKit"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local C = Theme.colors

local AssociationUI = {}
local open: Frame? = nil
local GOLD, BLUE, GREEN = EstateKit.GOLD, EstateKit.BLUE, EstateKit.GREEN
local cash = EstateKit.cash
local ARROW = { up = "price is up", down = "price is down", flat = "steady" }

function AssociationUI.close()
	if open then
		open:Destroy()
		open = nil
	end
end

function AssociationUI.open(gui: ScreenGui, call: (string, any?) -> any, toast: ((string, Color3?) -> ())?, first: any?, firstTab: string?, getLicence: (() -> any)?)
	AssociationUI.close()
	local m = HunterUi.modal(gui, { name = "Association", title = "The Hunter Association", color = GOLD, maxSize = Vector2.new(900, 720), zIndex = 25, onClose = AssociationUI.close })
	open = m.frame
	local narrow = false
	pcall(function()
		narrow = (gui :: any).AbsoluteSize.X > 1 and (gui :: any).AbsoluteSize.X < 700
	end)
	local k = EstateKit.on(m.body, narrow)
	local view: any = first
	local board: any = nil
	local boardFailed = false
	local tab = firstTab or "standing"
	local message: { text: string, good: boolean }? = nil
	local render: () -> ()

	local function say(res: any)
		if res and (res.toast or res.error) then
			message = { text = res.toast or res.error, good = res.ok == true }
			if toast then
				toast(message.text, if res.ok then C.good else C.crimsonHi)
			end
		end
	end
	local function act(payload: any)
		local res = call("hqDo", payload)
		if res and res.assoc then
			view = res.assoc
		end
		say(res)
		render()
	end
	local function work(payload: any)
		local res = call("hwWork", payload)
		if res and res.workBoard then
			board = res.workBoard
		end
		boardFailed = board == nil
		say(res)
		render()
	end
	local function can(ok: any, why: string?): (boolean, string?)
		if view and view.away then
			return false, view.away
		end
		if not (view and view.licensed) then
			return false, "Get your licence first. It's free."
		end
		return ok == true, why
	end

	local function standing()
		k.heading(string.upper(view.tier) .. "   ·   " .. tostring(view.score) .. " standing")
		if view.nextName then
			k.note(string.format("Next: %s at %d standing. Standing comes from missions (reputation %d) and merit (%d): crystal quests, bounty slips, emergencies answered.", view.nextName, view.nextAt, view.rep, view.merit))
		else
			k.note("The top tier. The Association is built on Hunters like you.", C.good)
		end
		k.block(GOLD, {
			{ text = "WHAT YOUR STANDING GIVES", color = C.text, size = 14 },
			{ text = string.format("Levy on Gate income: %d%%   ·   earned so far this year: %s", view.tax, cash(view.earned)) },
			{ text = string.format("Gate permits: %d a year (%d left), up to %s-rank", view.slots, view.slotsLeft, ({ "E", "D", "C", "B", "A", "S" })[view.permitMax] or "?") },
			{ text = string.format("Legal cover: the Association pays %d%% of any fine", view.cover) },
			{ text = if view.pension > 0 then string.format("Pension: %s a year from age %d", cash(view.pension), view.pensionAge) else string.format("Pension: none yet (from Trusted Member, paid from age %d)", view.pensionAge) },
			{ text = string.format("Emergency calls pay you x%.2f", view.call) },
		}, nil)
		k.block(if view.blocked then C.crimson else BLUE, {
			{ text = "THE RULES", color = C.text, size = 14 },
			{ text = string.format("Strikes: %d of %d. Three suspend your licence for a year.", view.strikes, view.strikesMax), color = if view.strikes > 0 then C.crimsonHi else C.sub },
			{ text = if view.owed > 0 then "Fines owed: " .. cash(view.owed) .. ". Pay at the DESK tab." else "No fines owed.", color = if view.owed > 0 then C.crimsonHi else C.sub },
			{ text = view.blocked or string.format("Licence good until you are %d.", view.renewDue), color = if view.blocked then C.crimsonHi else C.sub },
		}, nil)
		k.block(BLUE, {
			{ text = string.upper(view.branch.name), color = C.text, size = 14 },
			{ text = "Branch head: " .. view.branch.head },
			{ text = "Branch rule: " .. view.branch.rule },
			{ text = view.chair.name .. " chairs the whole Association. " .. view.chair.line },
		}, nil)
		k.heading("MEDALS")
		for _, md in view.medals do
			k.note(string.format("%s   ·   %s", md.name, if md.have then "yours" else "at " .. md.at .. " standing"), if md.have then GOLD else C.faint)
		end
		k.heading("THE TIERS")
		for _, t in view.tiers do
			k.note(string.format("%s%s (%d): levy %d%%, %d permits, +%d rank, cover %d%%", if t.here then "YOU ARE HERE: " else "", t.name, t.at, t.tax, t.slots, t.over, t.cover), if t.here then GOLD else C.sub)
		end
	end

	local function desk()
		k.heading("GATE PERMITS")
		k.note(string.format("The Association assigns you a Gate. %d of %d left this year. Walking alone into a Gate over your rank with no permit is a fine and a strike.", view.slotsLeft, view.slots))
		if view.permit then
			k.note("You hold a permit for " .. ({ "E", "D", "C", "B", "A", "S" })[view.permit] .. "-rank Gates this year.", C.good)
		end
		for _, p in view.permits do
			local ok, why = can(view.slotsLeft > 0 and view.money >= p.fee and not view.blocked, view.blocked or (if view.slotsLeft <= 0 then "No permits left this year. AGE UP, or raise your standing." else "The permit costs " .. cash(p.fee) .. "."))
			local lines: { any } = { { text = p.letter .. "-rank Gate permit   ·   " .. cash(p.fee), color = C.text, size = 14 } }
			if not ok then
				table.insert(lines, k.why(why))
			end
			k.block(GOLD, lines, function(side)
				k.button(side, "GET PERMIT", GOLD, ok, function()
					act({ op = "permit", rank = p.rank })
				end)
			end)
		end
		k.heading("LICENCE")
		do
			local okR, whyR = can(view.canRenew == true and view.money >= view.renewFee, if view.canRenew then "Renewing costs " .. cash(view.renewFee) .. "." else string.format("Good until you are %d. It renews by itself if you can pay the fee.", view.renewDue))
			local lines: { any } = { { text = (if view.lapsed then "LAPSED. " else "") .. "Renewal fee: " .. cash(view.renewFee), color = if view.lapsed then C.crimsonHi else C.text, size = 14 } }
			if not okR then
				table.insert(lines, { text = whyR, size = 12 })
			end
			k.block(if view.lapsed then C.crimson else BLUE, lines, function(side)
				k.button(side, "RENEW", BLUE, okR, function()
					act({ op = "renew" })
				end)
			end)
		end
		k.heading("FINES")
		do
			local ok, why = can(view.owed > 0 and view.money >= view.owed, if view.owed <= 0 then "You owe nothing." else "You need " .. cash(view.owed) .. ".")
			local lines: { any } = { { text = if view.owed > 0 then "Owed: " .. cash(view.owed) else "Nothing owed.", color = C.text, size = 14 } }
			if view.lastFine then
				table.insert(lines, { text = string.format("Last fine: %s, %s%s.", view.lastFine.name, cash(view.lastFine.amount), if (view.lastFine.covered or 0) > 0 then " (the Association's lawyers paid " .. cash(view.lastFine.covered) .. ")" else ""), size = 12 })
			end
			if view.owed > 0 and not ok then
				table.insert(lines, k.why(why))
			end
			k.block(if view.owed > 0 then C.crimson else BLUE, lines, function(side)
				k.button(side, "PAY FINES", C.crimson, ok, function()
					act({ op = "payFine" })
				end)
			end)
		end
		k.heading("BOUNTY SLIPS")
		do
			local ok, why = can(view.slips > 0, string.format("No slips yet. Every %d monsters you put down is one slip.", view.slipEvery))
			local lines: { any } = { { text = string.format("%d slip%s ready   ·   %s and +%d merit", view.slips, if view.slips == 1 then "" else "s", cash(view.slipPay), view.slips), color = C.text, size = 14 } }
			if not ok then
				table.insert(lines, k.why(why))
			end
			k.block(GREEN, lines, function(side)
				k.button(side, "HAND IN", GREEN, ok, function()
					act({ op = "slips" })
				end)
			end)
		end
	end

	local function exchange()
		k.heading("THE CRYSTAL EXCHANGE")
		k.note(string.format("Prices move every year. Sell when a kind is up.%s The exchange also sells crystals up to your rank (%d left this year), dearer than it buys.", if view.exchangeBonus > 0 then " You get +" .. view.exchangeBonus .. "% here." else "", view.buyLeft))
		for _, row in view.exchange do
			local okS, whyS = can(row.n > 0 and not view.blocked, view.blocked or "You have none. They drop in Gates.")
			local okB, whyB = can(row.grade <= view.rank and view.buyLeft > 0 and view.money >= row.buy, if view.buyLeft <= 0 then "Sold out for you this year." else "Costs " .. cash(row.buy) .. ".")
			local lines: { any } = { {
				text = string.format("%s-grade %s   ·   you have %d   ·   sells for %s (%s)   ·   buy for %s", row.letter, row.name, row.n, cash(row.price), ARROW[row.trend] or "", cash(row.buy)),
				color = if row.trend == "up" then C.good else C.text, size = 13,
			} }
			if row.n > 0 and not okS then
				table.insert(lines, k.why(whyS))
			end
			k.block(BLUE, lines, function(side)
				k.button(side, "BUY 1", BLUE, okB, function()
					act({ op = "buy", kind = row.kind, grade = row.grade })
				end, 1)
				k.button(side, "SELL 1", GOLD, okS, function()
					act({ op = "sell", kind = row.kind, grade = row.grade, n = 1 })
				end, 2)
				k.button(side, "SELL ALL", GOLD, okS, function()
					act({ op = "sell", kind = row.kind, grade = row.grade, n = row.n })
				end, 3)
				local _ = whyB
			end)
		end
		k.heading("APPRAISAL: MONSTER CORES")
		k.note("The Association appraises monster cores and buys them. The Forge needs cores too, so keep what you'll use.")
		for _, c in view.cores do
			if c.n > 0 then
				local ok = can(true, nil)
				k.block(GOLD, { { text = string.format("%s-rank core   ·   you have %d   ·   appraised at %s each", c.letter, c.n, cash(c.pay)), color = C.text, size = 13 } }, function(side)
					k.button(side, "SELL 1", GOLD, ok, function()
						act({ op = "appraise", grade = c.grade, n = 1 })
					end)
				end)
			end
		end
	end

	local function quests()
		k.heading("CRYSTAL QUESTS")
		k.note("New quests every year. A quest pays more than the exchange, and gives merit.")
		for _, q in view.quests do
			local ok, why = can(not q.done and q.have >= q.n, if q.done then "Handed in." else string.format("You have %d of %d. Find %s crystals in Gates, or refine lower grades on the Forge's CRAFT tab.", q.have, q.n, q.kindName))
			local lines: { any } = {
				{ text = q.who .. (if q.done then "   ·   DONE" else ""), color = if q.done then C.good else C.text, size = 14 },
				{ text = q.line },
				{ text = string.format("Pays %s and +%d merit   ·   you have %d of %d", cash(q.pay), q.merit, math.min(q.have, q.n), q.n), size = 12 },
			}
			if not ok and not q.done then
				table.insert(lines, k.why(why))
			end
			k.block(if q.guild then BLUE else GOLD, lines, function(side)
				k.button(side, "HAND IN", GREEN, ok, function()
					act({ op = "handIn", id = q.id })
				end)
			end)
		end
	end

	local function jobs()
		if not board then
			if boardFailed then
				Kit.again(m.body, "The missions board didn't load.", 90, function()
					boardFailed = false
					render()
					task.spawn(work, { op = "view" })
				end)
			else
				k.note("Loading the missions board...")
			end
			return
		end
		if board.ok == false then
			k.note("The missions board is for a living, licensed Hunter.")
			return
		end
		k.heading(string.format("MISSIONS BOARD   ·   %s   ·   reputation %d (%s)", board.licence or "", board.rep or 0, board.tier or ""))
		k.note("Jobs are done live in the walked city. One at a time. New jobs come every ten minutes.")
		if board.active then
			k.block(GREEN, { { text = "YOUR JOB: " .. tostring(board.active.title), color = C.text, size = 14 }, { text = tostring(board.active.line) }, { text = string.format("%d of %d", board.active.progress or 0, board.active.of or 1), size = 12 } }, function(side)
				k.button(side, "DROP", C.crimson, not board.active.exam, function()
					work({ op = "drop" })
				end)
			end)
		end
		for _, ms in board.missions or {} do
			local ok = not ms.locked and not ms.done and not board.active
			local lines: { any } = {
				{ text = string.format("%s   ·   %s-rank   ·   %s   ·   +%d reputation", ms.name, ({ "E", "D", "C", "B", "A", "S" })[ms.rank] or "?", cash(ms.pay), ms.rep), color = C.text, size = 14 },
				{ text = ms.line },
			}
			if ms.locked then
				table.insert(lines, k.why(ms.why))
			elseif ms.done then
				table.insert(lines, { text = "Done.", color = C.good, size = 12 })
			end
			k.block(GREEN, lines, function(side)
				k.button(side, "TAKE", GREEN, ok, function()
					work({ op = "take", id = ms.id })
				end)
			end)
		end
		k.heading("LICENCE EXAMS")
		for _, e in board.exams or {} do
			local lines: { any } = { { text = string.format("%s   ·   fee %s   ·   needs %d reputation%s", e.name, cash(e.fee), e.rep, if e.held then "   ·   HELD" else ""), color = if e.held then C.good else C.text, size = 14 }, { text = e.line } }
			if not e.ok and not e.held then
				table.insert(lines, k.why(e.why))
			end
			k.block(BLUE, lines, function(side)
				k.button(side, "TAKE EXAM", BLUE, e.ok == true, function()
					work({ op = "exam", id = e.id })
				end)
			end)
		end
		k.heading("SPONSORS")
		for _, sp in board.sponsors or {} do
			local lines: { any } = { { text = string.format("%s   ·   +%d%% on every job%s", sp.name, sp.stipend, if sp.mine then "   ·   YOURS" else ""), color = if sp.mine then C.good else C.text, size = 14 }, { text = sp.line } }
			if not sp.ok then
				table.insert(lines, k.why(sp.why))
			end
			k.block(GOLD, lines, function(side)
				k.button(side, "SIGN", GOLD, sp.ok == true and not sp.mine, function()
					work({ op = "sponsor", id = sp.id })
				end)
			end)
		end
		if board.hire then
			k.heading("HIRE A HUNTER")
			local lines: { any } = { { text = "A Hunter of your rank fights beside you for a while: " .. cash(board.hire.cost), color = C.text, size = 14 } }
			if not board.hire.ok then
				table.insert(lines, k.why(board.hire.why))
			end
			k.block(GREEN, lines, function(side)
				k.button(side, "HIRE", GREEN, board.hire.ok == true and not board.hire.on, function()
					work({ op = "hire" })
				end)
			end)
		end
	end

	-- the first look: words at once, then the desk, or a button to ask once more
	local failed = false
	local function firstLook()
		failed = false
		render()
		task.spawn(function()
			local ok, res = pcall(call, "hqView", nil)
			res = if ok and type(res) == "table" then res else nil
			if res and res.assoc then
				view = res.assoc
			end
			failed = view == nil
			say(if res and not res.ok then res else nil)
			if m.body.Parent then
				render()
			end
		end)
	end
	render = function()
		k.clear()
		if not view then
			if failed then
				Kit.again(m.body, "The Association didn't answer.", 1, firstLook)
			else
				k.note("Asking the Association...")
			end
			return
		end
		m.sub.Text = string.format('%s  ·  <font color="#ffc85a"><b>%s</b></font>  ·  Money <font color="#ffc85a">%s</font>', view.branch and view.branch.name or "", view.tier or "", cash(view.money))
		if message then
			k.note(message.text, if message.good then C.good else C.crimsonHi)
		end
		if not view.licensed then
			-- GET MY LICENCE, here as on the life screen: one press (the App's action; server getLicence)
			k.block(C.crimson, { { text = if view.canLicence then "Your licence is in the drawer with your name on it. No exam, no fee." else "This desk is for licensed Hunters. Your licence comes with your rank, on Rank Day, at 12.", color = C.text } }, if view.canLicence and getLicence then function(side)
				k.button(side, "GET MY LICENCE", C.accent, true, function()
					local res = getLicence()
					if res and res.ok ~= false then
						local fresh = call("hqView", nil)
						view = fresh and fresh.assoc or view
						message = { text = "Licensed. The city and its Gates are open to you.", good = true }
						render()
					end
				end)
			end else nil)
		elseif view.away then
			k.block(C.crimson, { { text = view.away, color = C.text } }, nil)
		end
		if tab == "standing" then
			standing()
		elseif tab == "desk" then
			desk()
		elseif tab == "exchange" then
			exchange()
		elseif tab == "quests" then
			quests()
		else
			jobs()
		end
	end

	for _, t in { { "standing", "STANDING" }, { "desk", "DESK" }, { "exchange", "EXCHANGE" }, { "quests", "QUESTS" }, { "jobs", "JOBS" } } do
		m.tab(t[1], t[2], function()
			tab = t[1]
			if tab == "jobs" and not board then
				task.spawn(work, { op = "view" })
			end
			render()
		end)
	end
	m.setTab(tab)
	if first then
		render()
	else
		firstLook()
	end
	if tab == "jobs" then
		task.spawn(work, { op = "view" })
	end
	return {
		tab = function(id: string)
			tab = id
			m.setTab(id)
			render()
		end,
		setBoard = function(b: any)
			board = b
			render()
		end,
	}
end

return AssociationUI
