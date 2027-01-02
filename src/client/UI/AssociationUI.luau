--[[
	THE HUNTER ASSOCIATION SCREEN (BitLeveling): your standing and everything the Association
	does for a Hunter. Opened from MORE on the life screen, and by the Association's desk at the
	HQ in the walked city (the server pushes { assocDesk = view, open = true }).
		STANDING   your tier and the way to the next, what it gives, your record, medals; behind
		           "more" the tiers, how standing grows, your branch and its rule
		DESK       Gate permits, the licence, fines, bounty slips
		EXCHANGE   the crystal exchange, a card for each crystal (this year's prices, up or down),
		           and monster cores
		QUESTS     crystal quests from the Association and your guild
		JOBS       the missions board (server/HunterLive/Missions): jobs, licences, sponsors
	Everything is a card (UI/Kit.deals). What stops you is said once, on top, and then nothing on
	the page pretends to be a button. The server does every check (server/HunterEstate: hqView,
	hqDo; server/HunterLive/Missions: hwWork); this only asks.
		AssociationUI.open(gui, call, toast?, view?, tab?, getLicence?)   AssociationUI.close()
]]

local Theme = require(script.Parent:WaitForChild("Theme"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local EstateKit = require(script.Parent:WaitForChild("EstateKit"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local C = Theme.colors
local T = Theme.tint

local AssociationUI = {}
local open: Frame? = nil
local cash = EstateKit.cash
local LETTERS = Theme.rankLetters
local okMoney, Money = pcall(function()
	return require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim", 5):WaitForChild("Engine", 5):WaitForChild("Money", 5)) :: any
end)
-- (a price on a card: "32M won")
local function won(n: number?): string
	return if okMoney and Money then Money.short(math.floor(n or 0)) .. " won" else cash(n)
end
local function plural(n: number, one: string): string
	return tostring(n) .. " " .. one .. (if n == 1 then "" else "s")
end
-- a job's sign and its light
local JOB: { [string]: any } = {
	bounty = { "misc.skull", T.red }, inspection = { "act.gate", T.violet }, collection = { "crystal", T.blue },
	escort = { "act.shield", T.green }, mining = { "crystal", T.orange }, contract = { "act.flag", C.money },
}

function AssociationUI.close()
	if open then
		open:Destroy()
		open = nil
	end
end

function AssociationUI.open(gui: ScreenGui, call: (string, any?) -> any, toast: ((string, Color3?) -> ())?, first: any?, firstTab: string?, getLicence: (() -> any)?)
	AssociationUI.close()
	local m = HunterUi.modal(gui, { name = "Association", title = "The Hunter Association", zIndex = 25, onClose = AssociationUI.close })
	open = m.frame
	local body = m.body
	local wide = Kit.sizeOf(body).X >= 640
	local orderN = 0
	local function nextOrder(): number
		orderN += 1
		return orderN
	end
	local function section(text: string, note: string?)
		Kit.section(body, text, nextOrder(), note)
	end
	local function note(text: string, color: Color3?): TextLabel
		return Kit.note(body, text, nextOrder(), color)
	end
	local function deals(items: { any }, o: any?): any
		local _, cards = Kit.deals(body, nextOrder(), items, o)
		return cards
	end
	local view: any = first
	local board: any = nil
	local tab = firstTab or "standing"
	local part = "jobs" -- (the JOBS tab: jobs, exams, sponsors)
	local grade: any = nil -- (the EXCHANGE: one grade at a time, or "mine")
	local more = false
	local message: { text: string, good: boolean }? = nil
	local render: () -> ()
	local refresh: (() -> boolean)? = nil -- (a page that can show new numbers without being built again)

	local function say(res: any)
		if res and (res.toast or res.error) then
			if toast then
				toast(res.toast or res.error, if res.ok then C.good else C.crimsonHi)
			else
				message = { text = res.toast or res.error, good = res.ok == true }
			end
		end
	end
	local function act(payload: any)
		local res = call("hqDo", payload)
		if res and res.assoc then
			view = res.assoc
			Kit.keep("association", view)
		end
		say(res)
		if not (refresh and refresh()) then
			render()
		end
	end
	local function work(payload: any)
		local res = call("hwWork", payload)
		if res and res.workBoard then
			board = res.workBoard
		end
		say(res)
		render()
	end
	-- can anything be pressed at all? (a licence, and standing at the desk in the walked city)
	local function live(): boolean
		return view.licensed and not view.away and true or false
	end
	-- the buttons of a card, or none while nothing can be pressed
	local function press(list: { any }): { any }?
		return if live() then list else nil
	end

	-- WHAT STOPS YOU, once, on top of the page
	local function stops()
		if not view.licensed then
			local can = view.canLicence and getLicence
			deals({ {
				id = "Licence", icon = "misc.lock", tint = C.accent, ring = if can then C.accent else nil,
				title = "You need a license", line = if can then "It has your name on it. No exam, no fee." else "Yours comes on Rank Day, at 12. Until then you can look around.",
				buttons = if can then { { "Get my license", function()
					local res = (getLicence :: any)()
					if res and res.ok ~= false then
						local fresh = call("hqView", nil)
						view = fresh and fresh.assoc or view
						message = { text = "Licensed. The city and its Gates are open to you.", good = true }
						render()
					end
				end, "primary", name = "GetLicence" } } else nil,
			} }, { cols = 1 })
		elseif view.away and (tab == "desk" or tab == "exchange" or tab == "quests") then
			deals({ { id = "Away", icon = "act.map", tint = C.accent, title = "Come to the desk", line = "It is in the Association's hall. Your city map has a mark on it." } }, { cols = 1 })
		elseif view.blocked then
			deals({ { id = "Blocked", icon = "misc.lock", tint = C.crimson, title = if view.lapsed then "Your license has run out" else "Your license is on hold", line = view.blocked } }, { cols = 1 })
		end
	end

	local function standing()
		-- where you are, and how far the next tier is
		local from = 0
		for _, t in view.tiers do
			if t.here then
				from = t.at
			end
		end
		local value = if view.nextAt then math.clamp((view.score - from) / math.max(1, view.nextAt - from), 0, 1) else 1
		deals({ {
			id = "Tier", icon = "act.medal", tint = C.money, title = view.tier,
			line = if view.nextName then string.format("Next: %s. Jobs, crystal quests and bounty slips get you there.", view.nextName) else "The highest there is.",
			bar = { value, if view.nextAt then string.format("%d of %d", view.score, view.nextAt) else tostring(view.score), C.money },
		} }, { cols = 1, pic = 64 })
		section("What your standing gives")
		Kit.tiles(body, nextOrder(), {
			{ "act.gate", plural(view.slotsLeft, "permit"), string.format("left this year, up to %s-rank Gates", LETTERS[view.permitMax] or "?") },
			{ "act.shop", string.format("%d%%", view.tax), "of what your Gates pay goes to the Association" },
			{ "act.shield", string.format("%d%%", view.cover), if view.cover > 0 then "of every fine is paid for you" else "of a fine is paid for you. More from Trusted Member" },
			{ "tab.city", string.format("x%.2f", view.call), "pay when you answer an emergency call" },
			{ "act.coffee", if view.pension > 0 then won(view.pension) else "Pension", if view.pension > 0 then string.format("pension every year from %d", view.pensionAge) else string.format("every year from %d, for a Trusted Member", view.pensionAge) },
			{ "misc.fight", won(view.earned), "earned in Gates this year" },
		}, if wide then 3 else 2)
		section("Your record")
		deals({
			{ id = "Strikes", icon = "misc.cross", tint = if view.strikes > 0 then C.crimson else nil, title = plural(view.strikes, "strike"), line = string.format("At %d your license is on hold for a year.", view.strikesMax) },
			{ id = "Owed", icon = "act.pen", tint = if view.owed > 0 then C.crimson else nil, title = if view.owed > 0 then "You owe " .. won(view.owed) else "No fines", line = if view.owed > 0 then "Pay at the Desk." else "Keep to your permit in a Gate." },
			{ id = "Good", icon = "misc.year", title = if not view.licensed then "No license yet" elseif view.blocked then "License on hold" else string.format("Licensed until %d", view.renewDue), line = if view.licensed then "It renews by itself if you can pay." else "Rank Day, at 12." },
		}, { cols = if wide then 3 else 1 })
		section("Medals")
		local medals = {}
		for _, md in view.medals do
			table.insert(medals, { id = md.id, icon = "act.medal", tint = if md.have then C.money else nil, dim = not md.have, title = md.name, line = if md.have then "Yours" else string.format("At %d", md.at) })
		end
		deals(medals, { cols = if wide then 4 else 2, pic = 40 })
		if more then
			section("The tiers")
			local tiers = {}
			for _, t in view.tiers do
				table.insert(tiers, {
					id = t.name, icon = "act.medal", tint = if t.here then C.money else nil, ring = if t.here then C.money else nil, title = t.name,
					line = string.format("%s a year. %d%% of your Gates' pay goes to them%s.", plural(t.slots, "permit"), t.tax, if t.cover > 0 then string.format(", and they pay %d%% of your fines", t.cover) else ""),
					tag = { if t.here then "You" else tostring(t.at), if t.here then C.money else C.sub },
				})
			end
			deals(tiers, { cols = if wide then 2 else 1 })
			section("Your branch")
			deals({
				{ id = "Branch", icon = "act.flag", title = view.branch.name, line = view.branch.rule, tint = T.blue },
				{ id = "Head", icon = "tab.people", title = view.branch.head, line = "Runs your branch." },
				{ id = "Chair", icon = "tab.people", title = view.chair.name, line = view.chair.line },
			}, { cols = if wide then 2 else 1 })
		end
		Kit.button({ name = "More", text = if more then "Show less" else "The tiers and your branch", plain = true, style = "ghost", textSize = 13, size = UDim2.new(1, 0, 0, 40), parent = body, order = nextOrder(), onClick = function()
			more = not more
			render()
		end })
	end

	local function desk()
		section("Gate permits", string.format("%d of %d left this year", view.slotsLeft, view.slots))
		note("A permit lets you go alone into a Gate over your rank. Without one it is a fine and a strike.")
		local permits = {}
		for _, p in view.permits do
			local mine, poor = view.permit == p.rank, view.money < p.fee
			table.insert(permits, {
				id = p.letter, title = p.letter .. "-rank permit", line = if mine then "Yours this year" elseif poor then won(p.fee) .. ", more than you have" else won(p.fee), lineColor = if mine then C.good elseif poor then C.crimsonHi else C.money, ring = if mine then C.good else nil,
				mark = function(slot: Frame, z: number)
					local badge = HunterUi.rankBadge(p.rank, 36)
					badge.AnchorPoint, badge.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
					badge.Parent = slot
					Kit.raise(badge, z)
				end,
				buttons = if mine or poor or view.slotsLeft <= 0 or view.blocked then nil else press({ { "Get", function()
					act({ op = "permit", rank = p.rank })
				end, nil, name = "Get" } }),
			})
		end
		deals(permits, { least = 250 })
		section("License, fines and slips")
		local renews = view.canRenew == true and view.licensed
		local list = { {
			id = "Renew", icon = "act.key", tint = if view.lapsed then C.crimson else T.blue,
			title = if view.lapsed then "Your license has run out" else "Your license", line = if not view.licensed then "Rank Day, at 12." elseif view.lapsed then "Renew it to go into Gates again." else string.format("Good until you are %d. It renews by itself if you can pay.", view.renewDue),
			facts = if view.licensed then { { won(view.renewFee), if renews and view.money < view.renewFee then C.crimsonHi else C.money } } else nil,
			state = if live() and renews and view.money < view.renewFee then "Not enough money" else nil,
			buttons = if renews and view.money >= view.renewFee then press({ { "Renew", function()
				act({ op = "renew" })
			end, if view.lapsed then "primary" else nil, name = "Renew" } }) else nil,
		}, {
			id = "Fines", icon = "act.pen", tint = if view.owed > 0 then C.crimson else T.blue,
			title = if view.owed > 0 then "Fines to pay" else "No fines", line = if view.lastFine then "The last one: " .. view.lastFine.name .. "." else "Keep to your permit in a Gate.",
			facts = if view.owed > 0 then { { won(view.owed), C.crimsonHi } } else nil,
			state = if live() and view.owed > 0 and view.money < view.owed then "Not enough money" else nil,
			buttons = if view.owed > 0 and view.money >= view.owed then press({ { "Pay", function()
				act({ op = "payFine" })
			end, "primary", name = "Pay" } }) else nil,
		}, {
			id = "Slips", icon = "misc.skull", tint = T.blue,
			title = if view.slips > 0 then plural(view.slips, "bounty slip") else "Bounty slips", line = string.format("Every %d monsters you beat make one.", view.slipEvery),
			facts = if view.slips > 0 then { { won(view.slipPay), C.money }, { string.format("+%d standing", view.slips), C.good } } else nil,
			buttons = if view.slips > 0 then press({ { "Hand in", function()
				act({ op = "slips" })
			end, "primary", name = "Slips" } }) else nil,
		} }
		deals(list, { cols = if wide then 3 else 1 })
		-- (the form for a guild of your own is asked for at this desk: UI/GuildFound says what it takes)
		local G = require(script.Parent:WaitForChild("GuildUi")) :: any
		if view.licensed and G.openGuild then
			section("A guild of your own")
			Kit.row({ parent = body, order = nextOrder(), height = 56, icon = "act.flag", title = "Make your own guild", sub = "What it costs, what it takes, and how far you are", open = true, onClick = function()
				AssociationUI.close()
				G.openGuild("own")
			end }).Name = "OwnGuild"
		end
	end

	local function exchange()
		section("The crystal exchange", if view.exchangeBonus > 0 then string.format("+%d%% for what you sell here", view.exchangeBonus) else nil)
		local function prices(): string
			return if view.licensed then string.format("Prices change every year. You can buy %d more this year.", view.buyLeft) else "Prices change every year. Every Gate you clear gives you crystals."
		end
		local words = note(prices())
		-- one grade at a time, or everything you hold
		local grades, have = {}, false
		for _, row in view.exchange do
			if not table.find(grades, row.grade) then
				table.insert(grades, row.grade)
			end
			have = have or row.n > 0
		end
		table.sort(grades)
		if grade == nil or (grade ~= "mine" and not table.find(grades, grade)) then
			grade = if have and #grades > 1 then "mine" else grades[#grades]
		end
		if #grades > 1 then
			local items = { { "mine", "Yours" } }
			for _, g in grades do
				table.insert(items, { tostring(g), LETTERS[g] })
			end
			Kit.segments({ parent = body, name = "Grades", order = nextOrder(), zIndex = body.ZIndex + 1, items = items, at = tostring(grade), onPick = function(id)
				grade = tonumber(id) or id
				render()
			end })
		end
		local function rowOf(id: string): any
			for _, row in view.exchange do
				if row.kind .. row.grade == id then
					return row
				end
			end
			return nil
		end
		local function lineOf(row: any): string
			return (if row.n > 0 then string.format("You have %d.", row.n) else "You have none.") .. (if row.trend == "up" then " The price is up." elseif row.trend == "down" then " The price is down." else "")
		end
		local function canBuy(row: any): boolean
			return row.grade <= view.rank and view.buyLeft > 0 and view.money >= row.buy
		end
		local list = {}
		for _, row in view.exchange do
			if row.grade == grade or (grade == "mine" and row.n > 0) then
				local id = row.kind .. row.grade
				local function sell(all: boolean)
					return function()
						local now = rowOf(id)
						if now and now.n > 0 then
							act({ op = "sell", kind = row.kind, grade = row.grade, n = if all then now.n else 1 })
						end
					end
				end
				local color = row.color or { 160, 190, 230 }
				table.insert(list, {
					id = id, thing = { kind = "crystal", grade = row.grade }, tint = Color3.fromRGB(color[1], color[2], color[3]), title = row.name .. " crystal", line = lineOf(row), tag = { row.letter, Theme.rankColor(row.grade) },
					facts = { { "Sells " .. won(row.price), if row.trend == "up" then C.good elseif row.trend == "down" then C.sub else C.money }, { "Costs " .. won(row.buy), C.sub } },
					buttons = press({
						{ "Buy", function()
							act({ op = "buy", kind = row.kind, grade = row.grade })
						end, nil, name = "Buy", ok = canBuy(row) },
						{ "Sell", sell(false), nil, name = "Sell", ok = row.n > 0 and not view.blocked },
						{ "Sell all", sell(true), nil, name = "SellAll", ok = row.n > 0 and not view.blocked },
					}),
				})
			end
		end
		local cards = deals(list, { cols = if wide then (if #list < 3 then 2 else 3) else 1, even = true, pic = 56 })
		-- (a sale changes the numbers on the cards that stand there; nothing blinks)
		refresh = function(): boolean
			if tab ~= "exchange" or not live() or message then
				return false
			end
			for id, card in cards do
				local row = rowOf(id)
				if not row or not card.frame.Parent then
					return false
				end
				card.line.Text = lineOf(row)
				card.enable.Buy(canBuy(row))
				card.enable.Sell(row.n > 0 and not view.blocked)
				card.enable.SellAll(row.n > 0 and not view.blocked)
			end
			words.Text = prices()
			m.say()
			return true
		end
		section("Monster cores")
		local cores = {}
		for _, c in view.cores do
			if c.n > 0 then
				table.insert(cores, {
					id = "Core" .. c.letter, thing = { kind = "core", grade = c.grade }, title = c.letter .. "-rank core", line = string.format("You have %d. The Forge needs them too.", c.n), facts = { { "Sells " .. won(c.pay), C.money } },
					buttons = press({ { "Sell", function()
						refresh = nil
						act({ op = "appraise", grade = c.grade, n = 1 })
					end, nil, name = "Sell" } }),
				})
			end
		end
		if #cores > 0 then
			deals(cores, { least = 270 })
		else
			deals({ { id = "Cores", thing = { kind = "core", grade = 2 }, title = "Every boss carries one", line = "Sell the ones the Forge doesn't need." } }, { cols = 1, quiet = true })
		end
	end

	local function quests()
		section("Crystal quests", "New ones every year")
		local list = {}
		for _, q in view.quests do
			local ready = q.have >= q.n and not q.done
			local color = q.color or { 160, 190, 230 }
			local who = string.match(q.line or "", "^(.-) needs? ") or q.who
			table.insert(list, {
				id = q.id, thing = { kind = "crystal", grade = q.grade }, tint = Color3.fromRGB(color[1], color[2], color[3]), dim = q.done,
				title = string.format("%d %s crystals", q.n, q.kindName),
				line = string.format("For %s. Grade %s or better.%s", string.lower(string.sub(who, 1, 1)) .. string.sub(who, 2), LETTERS[q.grade] or "E", if q.from then " From " .. q.from .. "." else ""),
				tag = if q.done then { "Done", C.good } elseif q.guild then { "Guild", T.blue } else nil,
				bar = if q.done then nil else { math.clamp(q.have / math.max(1, q.n), 0, 1), string.format("%d of %d", math.min(q.have, q.n), q.n), if ready then C.good else C.accent },
				facts = { { won(q.pay), C.money }, { string.format("+%d standing", q.merit), C.good } },
				buttons = if ready then press({ { "Hand in", function()
					act({ op = "handIn", id = q.id })
				end, "primary", name = "HandIn" } }) else nil,
			})
		end
		deals(list, { cols = if wide then 2 else 1, pic = 56 })
	end

	local JOBS_SOON = {
		{ title = "Bounties", line = "Beat a number of monsters.", icon = "misc.skull", facts = { { "3M won", C.money } } },
		{ title = "Crystal runs", line = "Pick crystals, mine them, or guard the crew.", thing = { kind = "crystal", grade = 1 }, facts = { { "2M won", C.money } } },
		{ title = "Guard contracts", line = "Hold a place until help comes.", icon = "act.flag", facts = { { "5M won", C.money } } },
	}
	local function jobs()
		if not board then
			Kit.ask({ parent = body, order = nextOrder(), key = "association/jobs", shape = "cards", count = 4, closed = function()
				return tab ~= "jobs" or board ~= nil
			end, ask = function(): (any, any)
				local res, why = Kit.good(call("hwWork", { op = "view" }))
				return res and res.workBoard, why
			end, show = function(b, old)
				board = b
				render()
				if old then
					board = nil -- (from before: the newest is on its way)
				end
			end })
			return
		end
		if board.ok == false or not view.licensed then
			section("What Hunters get paid for")
			Kit.later(body, nextOrder(), JOBS_SOON)
			return
		end
		Kit.segments({ parent = body, name = "JobParts", order = nextOrder(), zIndex = body.ZIndex + 1, items = { { "jobs", "Jobs" }, { "exams", "Licenses" }, { "sponsors", "Sponsors" } }, at = part, onPick = function(id)
			part = id
			render()
		end })
		local function needs(why: string?, what: string): string?
			return why and string.match(why, "Needs the (.-) " .. what) or nil
		end
		if part == "jobs" then
			if board.active then
				local a = board.active
				section("Your job")
				deals({ {
					id = "Active", icon = "act.flag", tint = C.good, ring = C.good, title = tostring(a.title), line = tostring(a.line), bar = { (a.progress or 0) / math.max(1, a.of or 1), string.format("%d of %d", a.progress or 0, a.of or 1), C.good },
					buttons = if a.exam then nil else { { "Drop it", function()
						work({ op = "drop" })
					end, "danger", name = "Drop" } },
				} }, { cols = 1 })
			end
			local ready, locked, lockNames = {}, {}, {}
			for _, ms in board.missions or {} do
				local look = JOB[ms.kind] or { "act.flag", T.blue }
				local shut = if ms.locked then needs(ms.why, "License") or "next" else nil
				local item = {
					id = ms.id, title = ms.name, line = ms.line, tint = look[2], tag = { (LETTERS[ms.rank] or "E") .. "-rank", Theme.rankColor(ms.rank) }, dim = ms.done or shut ~= nil,
					icon = look[1], thing = if look[1] == "crystal" then { kind = "crystal", grade = ms.rank } else nil,
					facts = { { won(ms.pay), C.money }, { string.format("+%d reputation", ms.rep), C.good } },
					state = if ms.done then "Done" else nil, stateColor = C.good,
					buttons = if ms.done or shut or board.active then nil else { { "Take", function()
						work({ op = "take", id = ms.id })
					end, nil, name = "Take" } },
				}
				if shut then
					if not locked[shut] then
						locked[shut] = {}
						table.insert(lockNames, shut)
					end
					table.insert(locked[shut], item)
				else
					table.insert(ready, item)
				end
			end
			local cols = { cols = if wide then 2 else 1 }
			if #ready > 0 then
				section(if board.active then "After this one" else "Open jobs", "New ones every ten minutes")
				deals(ready, cols)
			end
			for _, name in lockNames do
				section(string.format("With a %s License", name))
				deals(locked[name], cols)
			end
		elseif part == "exams" then
			section("Licenses", string.format("Your reputation: %d, %s", board.rep or 0, string.lower(board.tier or "")))
			local list = {}
			for _, e in board.exams or {} do
				local short = (board.rep or 0) < e.rep
				table.insert(list, {
					id = e.id, icon = "act.key", tint = if e.held then C.good else T.blue, title = e.name, line = e.line, tag = if e.held then { "Yours", C.good } else nil,
					bar = if e.held then nil else { math.clamp((board.rep or 0) / math.max(1, e.rep), 0, 1), string.format("%d of %d", math.min(board.rep or 0, e.rep), e.rep), T.blue },
					facts = if e.held then nil else { { won(e.fee), if view.money < e.fee then C.crimsonHi else C.money } },
					state = if e.ok or e.held then nil elseif short then "More reputation first" elseif view.money < e.fee then "Not enough money" else "The one before it first",
					buttons = if e.ok then { { "Take exam", function()
						work({ op = "exam", id = e.id })
					end, nil, name = "Exam" } } else nil,
				})
			end
			deals(list, { cols = if wide then 2 else 1 })
		else
			section("Sponsors", "They pay you for wearing their name")
			-- (each brand by what it sells: five stars in a row were one thing said five times)
			local SPONSOR = { brightcup = "act.coffee", ironlace = "act.run", skyline = "act.map", beacon = "act.tv", auric = "act.tool" }
			local list = {}
			for _, sp in board.sponsors or {} do
				local at = needs(sp.why, "reputation")
				table.insert(list, {
					id = sp.id, icon = SPONSOR[sp.id] or "act.star", tint = if sp.mine then C.good elseif sp.ok then C.money else T.blue, dim = not (sp.ok or sp.mine), ring = if sp.mine then C.good else nil, title = sp.name, line = sp.line,
					tag = if sp.mine then { "Yours", C.good } else nil, facts = { { string.format("+%d%% pay on jobs", sp.stipend), C.money } },
					state = if sp.ok or sp.mine then nil else "When you are " .. string.lower(at or "better known"),
					buttons = if sp.ok and not sp.mine then { { "Sign", function()
						work({ op = "sponsor", id = sp.id })
					end, nil, name = "Sign" } } else nil,
				})
			end
			deals(list, { cols = if wide then 2 else 1 })
			if board.hire then
				section("Hire a Hunter")
				deals({ {
					id = "Hire", icon = "tab.crew", tint = T.blue, dim = not board.hire.ok, title = "A Hunter of your rank", line = "Fights beside you for eight minutes.", facts = { { won(board.hire.cost), if view.money < board.hire.cost then C.crimsonHi else C.money } },
					state = if board.hire.on then "With you now" elseif not board.hire.ok then "With a Senior License" else nil, stateColor = if board.hire.on then C.good else nil,
					buttons = if board.hire.ok and not board.hire.on then { { "Hire", function()
						work({ op = "hire" })
					end, nil, name = "Hire" } } else nil,
				} }, { cols = 1 })
			end
		end
	end

	-- (the line under the title: your branch, your tier, your money)
	function m.say()
		m.sub.Text = string.format('%s  ·  %s%s<font color="#%s"><b>%s</b></font>', view.branch and view.branch.name or "", view.tier or "", if wide then "  ·  " else "\n", C.money:ToHex(), cash(view.money))
	end

	-- (UI/Kit ask: soft shapes while it comes, a line when it is slow, TRY AGAIN when it doesn't)
	local asking = Kit.ask({ parent = body, key = "association", shape = "cards", count = 6, go = false, closed = function()
		return not body.Parent
	end, ask = function(): (any, any)
		local res, why = Kit.good(call("hqView", nil))
		return res and res.assoc, why
	end, show = function(v)
		view = v
		render()
	end })
	render = function()
		refresh = nil
		if not view then
			return -- (what is coming stands there)
		end
		for _, ch in body:GetChildren() do
			if ch:IsA("GuiObject") then
				ch:Destroy()
			end
		end
		orderN = 0
		m.say()
		if message then
			note(message.text, if message.good then C.good else C.crimsonHi)
			message = nil
		end
		stops()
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
			render()
		end)
	end
	m.setTab(tab)
	if first then
		asking.set(first)
	else
		asking.go()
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
