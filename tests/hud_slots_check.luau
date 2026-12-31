--[[
	THE WALKING HUD'S FIXED SLOTS AND THE NOTICE QUEUE (client/HudSlots, client/UI/Alerts,
	client/LiveEvents).
		lune run tests/hud_slots_check
	The play-test: "a lot of events also happen at once, it fills the screen", "overall gui spam",
	an UPGRADE pill over the target's bar.
	  1. at a computer (1440x900), a small laptop (1366x768), a tablet (1024x768), a phone
	     (390x844) and a small phone (360x640): with every small piece showing at once (UPGRADE,
	     CRYSTALS, and the guild war's score, the job tracker or the city's event) no two overlap
	     each other, none covers the fight HUD's own places (your bars, the party, the target's
	     and boss's bar, the Gate tracker, the hit count, the moves), every one is on the screen,
	     and alerts start under them; the left side holds nothing but your own bars and the party,
	     and a job, a guild war and an event share ONE LINE at the top right, under the Gate's card
	  2. inside a Gate none of them has a slot (only the fight's HUD shows)
	  3. the live part: the real pieces in a PlayerGui are moved to their slots; walking into a
	     Gate puts them away, walking out brings them back
	  4. alerts: two at a time, the rest wait (danger first), the same one merges with a count,
	     old plain news is let go, a card that waits for a tap gives way when others wait
	  5. the city's events: one line, its card on a press, one card at a time and "+N more"
	  6. nothing of a fight is left on the screen: Focus, the string of blows, a combo's name, the
	     count, a bonus line, a move's title and the hints, a while after the last blow, after a
	     fall, a Gate left and with a menu open ("focus gets stuck on my screen")
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Harness = require("./harness")

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		failures += 1
	end
end

local h = Harness.boot({ name = "pc1366", width = 1366, height = 768, inset = 58, touch = false, keyboard = true, mouse = true, gamepad = false }, { seed = 5 })
local wait = Harness.task.wait
local lp = h.service("Players").LocalPlayer
local function findText(needle: string): any
	for _, d in h.realPlayerGui:GetDescendants() do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible and string.find(d.Text, needle, 1, true) then
			return d
		end
	end
	return nil
end
local function body()
	local client = h.clientRoot
	local HudSlots = h.require(client.HudSlots)
	local SIZES = { { "computer", 1440, 900 }, { "laptop", 1366, 768 }, { "tablet", 1024, 768, true }, { "phone", 390, 844, true }, { "small phone", 360, 640, true } }
	local ALL = { upgrade = true, crystals = true, war = true, job = true, events = true }

	print("1. every piece at once, at every size")
	for _, sz in SIZES do
		local name, W, H = sz[1], sz[2], sz[3]
		local R = HudSlots.reserved(W, H, false, sz[4] == true)
		-- (a phone: the Gate's card as it is on the street, a line and a distance)
		local street = if W >= HudSlots.COMPACT_UNDER then nil else { x = R.tracker.x, y = R.tracker.y, w = R.tracker.w, h = 52 }
		if street then
			R.tracker = street
		end
		local L = HudSlots.layout(W, H, { has = ALL, touch = sz[4] == true, card = street })
		local bad = {}
		local names = {}
		for k, r in L do
			if type(r) == "table" then
				table.insert(names, k)
				if r.x < 0 or r.y < 0 or r.x + r.w > W + 0.5 or r.y + r.h > H + 0.5 then
					table.insert(bad, k .. " is off the screen")
				end
				for rk, rr in R do
					if HudSlots.overlap(r, rr) then
						table.insert(bad, k .. " covers the fight HUD's " .. rk)
					end
				end
			end
		end
		table.sort(names)
		for i = 1, #names do
			for j = i + 1, #names do
				if HudSlots.overlap(L[names[i]], L[names[j]]) then
					table.insert(bad, names[i] .. " overlaps " .. names[j])
				end
			end
		end
		local low = 0
		for _, k in { "upgrade", "crystals" } do
			if L[k] and W >= HudSlots.COMPACT_UNDER then
				low = math.max(low, L[k].y + L[k].h)
			end
		end
		if L.alertsTop < R.bar.y + R.bar.h or L.alertsTop < low then
			table.insert(bad, "alerts start over the pieces at the top")
		end
		-- (a phone: a message is as wide as the screen, 76 high)
		if W < HudSlots.COMPACT_UNDER and H >= 800 then
			local note = { x = 8, y = L.alertsTop, w = W - 16, h = 76 }
			for _, k in names do
				if HudSlots.overlap(note, L[k]) then
					table.insert(bad, "a message covers " .. k)
				end
			end
			if HudSlots.overlap(note, R.tracker) or HudSlots.overlap(note, R.movesTop) then
				table.insert(bad, "a message covers the Gate's card or a button")
			end
		end
		-- (a small phone keeps the line; its pills have no room)
		local want = if W >= HudSlots.COMPACT_UNDER or H >= 800 then 3 else 1
		check(#bad == 0 and #names >= want, string.format("%s (%dx%d): %d pieces, each in its own slot, clear of the fight HUD", name, W, H, #names), table.concat(bad, "; "))
		-- a message that is up lies over none of them, however tall the Gate's card is and however long the message
		local under = {}
		for _, tall in (if street then { 0, 52, 100, 210 } else { 0, 52, 124 }) do
			for _, note in { { w = math.min(420, W - 32), h = 76 }, { w = math.min(420, W - 32), h = 130 } } do
				local S = HudSlots.layout(W, H, { has = ALL, touch = sz[4] == true, card = { x = R.tracker.x, y = R.tracker.y, w = R.tracker.w, h = tall }, notice = note })
				local at = { x = (W - note.w) / 2, y = S.alertsTop, w = note.w, h = note.h }
				for k, r in S do
					if type(r) == "table" and HudSlots.overlap(r, at) then
						table.insert(under, string.format("%s (card %d, message %d)", k, tall, note.h))
					end
				end
			end
		end
		check(#under == 0, name .. ": a message that is up lies over no small piece", table.concat(under, "; "))
		-- the one line, whichever has it, however tall the Gate's card is
		local wrong = {}
		for _, t in {
			{ { job = true }, "job" }, { { events = true }, "events" }, { { job = true, events = true }, "job" },
			{ { job = true, events = true }, "events", true }, { { war = true, job = true, events = true }, "war", true },
			{ { rally = true, war = true, job = true }, "rally" }, { { defend = true, events = true }, "defend", true },
		} do
			for _, tall in (if street then { 0, 52, 100, 210 } else { 0, 52, 124 }) do
				local card = { x = R.tracker.x, y = R.tracker.y, w = R.tracker.w, h = tall }
				local got = {}
				for k, r in HudSlots.layout(W, H, { has = t[1], fresh = t[3], card = card, touch = sz[4] == true }) do
					if type(r) == "table" then
						table.insert(got, k)
						if r.x < W / 2 - 20 or (tall > 0 and r.y < card.y + tall) or r.h > 46 then
							table.insert(wrong, k .. " isn't one line at the top right under the card")
						end
						if HudSlots.overlap(r, R.self) or HudSlots.overlap(r, R.party or R.self) or HudSlots.overlap(r, R.hits) then
							table.insert(wrong, k .. " covers the fight HUD")
						end
					end
				end
				if #got == 0 and street and tall == 210 then
					continue -- (a phone beside a Gate: the card has the room, the line waits)
				end
				if #got ~= 1 or got[1] ~= t[2] then
					table.insert(wrong, string.format("%s has the line, not %s", table.concat(got, "+"), t[2]))
				end
			end
		end
		check(#wrong == 0, name .. ": a battle, a job or an event has the one line at the top right; nothing goes to the left", wrong[1])
	end

	print("2. inside a Gate")
	for _, sz in SIZES do
		-- (a fight in the open, and a scene: no pill over a boss, nothing at all over a film)
		local F = HudSlots.layout(sz[2], sz[3], { has = ALL, fight = true, touch = sz[4] == true })
		local calm = HudSlots.layout(sz[2], sz[3], { has = ALL, touch = sz[4] == true })
		local same = true
		for _, name in HudSlots.LINES do
			same = same and (F[name] ~= nil) == (calm[name] ~= nil)
		end
		local C = HudSlots.layout(sz[2], sz[3], { has = ALL, film = true, touch = sz[4] == true })
		local shown = 0
		for name in HudSlots.PIECES do
			shown += if C[name] then 1 else 0
		end
		check(F.upgrade == nil and F.crystals == nil and same, sz[1] .. ": in a fight the pills wait, the one line is what it was")
		check(shown == 0, sz[1] .. ": nothing of it over a scene", shown)
		local L = HudSlots.layout(sz[2], sz[3], { has = ALL, inGate = true })
		local n = 0
		for _, r in L do
			if type(r) == "table" then
				n += 1
			end
		end
		check(n == 0, sz[1] .. ": only the fight's own HUD shows (no pill, no war score, no job tracker, no city event card)")
		local F = HudSlots.layout(sz[2], sz[3], { has = ALL, fight = true })
		check(F.upgrade == nil and F.crystals == nil, sz[1] .. ": and in a fight anywhere else no pill lies over the boss")
	end

	print("3. the live part")
	do
		local I = h.roblox.Instance
		local pg = h.gui
		local function gui(name: string, ignore: boolean)
			local g = h.wrap(I.new("ScreenGui"))
			g.Name = name
			g.IgnoreGuiInset = ignore
			g.Parent = pg
			return g
		end
		local function piece(parent: any, class: string, name: string, w: number, hh: number)
			local p = h.wrap(I.new(class))
			p.Name = name
			p.AnchorPoint = h.roblox.Vector2.new(0.5, 0)
			p.Position = h.roblox.UDim2.new(0.5, 0, 0, 62)
			p.Size = h.roblox.UDim2.fromOffset(w, hh)
			p.Visible = true
			p.Parent = parent
			return p
		end
		local mg, wg = gui("MovementGui", true), gui("WorkBoardsGui", true)
		local up = piece(mg, "TextButton", "UpgradePrompt", 150, 30)
		local cr = piece(wg, "TextButton", "CrystalChip", 132, 26)
		local job = piece(wg, "Frame", "JobTracker", 268, 36)
		local war = piece(gui("HunterLiveGuiTest", true), "Frame", "GuildWarHud", 268, 36)
		local ch = h.wrap(I.new("Model"))
		ch.Name = "Me"
		ch:SetAttribute("HunterLive", true)
		lp.Character = ch
		HudSlots.step()
		wait(0.1)
		local function box(p: any)
			local x, y, w, tall = Harness.pixels(p) -- (from the very top: where the slots count from)
			return { x = x, y = y, w = w, h = tall }
		end
		local list = { up = box(up), crystals = box(cr), job = box(job), war = box(war) }
		local bad = {}
		local R = HudSlots.reserved(1366, 768, false)
		local keys = { "up", "crystals", "job", "war" }
		check(list.war.x > 700 and list.war.x < 1366 and list.job.x < 0, "a guild war and a job at once: the war has the line, the job waits")
		for i, a in keys do
			for j = i + 1, #keys do
				if HudSlots.overlap(list[a], list[keys[j]]) then
					table.insert(bad, a .. " overlaps " .. keys[j])
				end
			end
			if HudSlots.overlap(list[a], R.bar) then
				table.insert(bad, a .. " covers the target's bar")
			end
		end
		check(#bad == 0, "at 1366x768 the real pieces sit in their slots: none overlaps another or the target's bar", table.concat(bad, "; "))
		ch:SetAttribute("Dungeon", 7)
		HudSlots.step()
		wait(0.1)
		local gone = true
		for _, p in { up, cr, job, war } do
			local b = box(p)
			if b.x + b.w > 0 and b.y + b.h > 0 and b.x < 1366 and b.y < 768 then
				gone = false
			end
		end
		check(gone, "walking into a Gate puts every one of them away")
		ch:SetAttribute("Dungeon", nil)
		HudSlots.step()
		wait(0.1)
		local b = box(up)
		check(b.x >= 0 and b.y >= 100 and b.x + b.w <= 1366, "walking out brings them back to their slots")
		lp.Character = nil
		for _, g in { mg, wg, war.Parent } do
			g:Destroy()
		end
	end

	print("4. alerts")
	do
		local Alerts = h.require(client.UI.Alerts)
		Alerts.clear()
		wait(0.5)
		-- (what may show, and when, is tests/notices_check: this is the card itself)
		for i = 1, 3 do
			Alerts.push("Thing " .. i, { level = "info", notice = "important" })
		end
		wait(0.3)
		check(Alerts.count() == 1 and Alerts.waiting() == 2, string.format("three at once: one shows, two wait (%d showing, %d waiting)", Alerts.count(), Alerts.waiting()))
		Alerts.push("Thing 1", { level = "info", notice = "important" })
		wait(0.2)
		check(findText("x2") ~= nil, "the same one again is the same card with a count")
		Alerts.push("Not enough MP.", { level = "warning" })
		wait(0.3)
		check(findText("Not enough MP.") ~= nil and Alerts.count() == 1, "the answer to a press comes at once, in its place")
		wait(4.5)
		check(findText("Thing 1") ~= nil, "and the card it covered comes back")
		Alerts.clear()
		wait(0.4)
		check(Alerts.count() == 0 and Alerts.waiting() == 0 and findText("Thing 1") == nil, "clear empties the screen and the queue")
	end

	print("5. the city's events")
	do
		local LiveEvents = h.require(client.LiveEvents)
		local I = h.roblox.Instance
		local ch = h.wrap(I.new("Model"))
		ch:SetAttribute("HunterLive", true)
		local world = h.wrap(I.new("Folder"))
		world.Parent = h.dm:GetService("Workspace")
		LiveEvents.reset()
		LiveEvents.init({ gui = h.gui, world = world, character = function()
			return ch
		end, me = 1, screen = h.roblox.Vector2.new(1366, 768) })
		local views = {}
		for i = 1, 4 do
			table.insert(views, { id = i, kind = if i == 1 then "worldBoss" else "break", title = "Event " .. i, sub = "Somewhere", objective = "Do it", left = 100, at = { i * 100, 0, 0 } })
		end
		LiveEvents.on({ liveEvents = views })
		LiveEvents.frame()
		check(LiveEvents.visible() == 0 and findText("+3</font>") ~= nil, "four events running: one line that says how many more")
		LiveEvents.toggle()
		LiveEvents.frame()
		check(LiveEvents.visible() == 1 and findText("+3 more") ~= nil, string.format("four events running: one card and \"+3 more\" (%d cards showing)", LiveEvents.visible()))
		LiveEvents.nextCard()
		LiveEvents.frame()
		check(LiveEvents.visible() == 1, "tapping it shows the next one, still one card")
		LiveEvents.on({ liveEventEnd = { id = 2, kind = "break", title = "Event 2", outcome = "won", text = "Done." } })
		LiveEvents.on({ liveEventEnd = { id = 3, kind = "break", title = "Event 3", outcome = "won", text = "Done." } })
		LiveEvents.frame()
		check(LiveEvents.visible() == 1, "two ending at once: one result card at a time", LiveEvents.visible())
		ch:SetAttribute("Dungeon", 3)
		LiveEvents.frame()
		local panel = h.gui:FindFirstChild("LiveEvents") and h.gui.LiveEvents:FindFirstChild("Panel")
		check(panel and panel.Visible == false, "inside a Gate the city's event card is put away")
		ch:SetAttribute("Dungeon", nil)
		LiveEvents.reset()
		LiveEvents.init({ gui = h.gui, world = world, character = function()
			return ch
		end, me = 1, screen = h.roblox.Vector2.new(1366, 768) })
		LiveEvents.on({ liveEvents = { { id = 9, kind = "break", title = "SALTWIND: THE GLASS SWARM", sub = "Somewhere", objective = "Do it", left = 100, at = { 900, 0, 0 } } } })
		LiveEvents.frame()
		local line = h.gui.LiveEvents.Panel:FindFirstChild("Line")
		check(line and line.Title.Text == "SALTWIND", "a long name with a clock beside it: the place, not half a word", line and line.Title.Text)
		-- (in the Shattered Sky what to do was said twice on one card, and on a phone not at all)
		LiveEvents.reset()
		LiveEvents.init({ gui = h.gui, world = world, character = function()
			return ch
		end, me = 1, screen = h.roblox.Vector2.new(1366, 768) })
		local STEP = "Bring it back before it gets warm"
		LiveEvents.on({ liveEvents = { { id = 7, kind = "shattered", title = "The heat ladder", sub = STEP, objective = STEP, line = "To Tovan", at = { 40, 0, -120 }, mine = {} } } })
		LiveEvents.frame()
		if LiveEvents.visible() == 0 then
			LiveEvents.toggle()
			LiveEvents.frame()
		end
		local said = 0
		for _, d in (h.gui.LiveEvents :: any):GetDescendants() do
			if d:IsA("TextLabel") and d.Text == STEP then
				local up, seen = d, true
				while up and up ~= h.gui do
					if up:IsA("GuiObject") and not up.Visible then
						seen = false
					end
					up = up.Parent
				end
				said += if seen then 1 else 0
			end
		end
		check(said == 1, "a quest's card says what to do, once", said)
		LiveEvents.reset()
	end

	print("6. nothing of a fight stays on the screen")
	for _, kind in { "keys", "touch" } do
		local CombatHud = h.require(client.UI.CombatHud)
		local sg = h.wrap(h.roblox.Instance.new("ScreenGui"))
		sg.Name = "MarksTest"
		sg.Parent = h.gui
		local hud = CombatHud.new(sg, { screen = h.roblox.Vector2.new(if kind == "keys" then 1366 else 390, if kind == "keys" then 710 else 786), input = kind })
		hud:setVisible(true)
		hud:setIdentity({ rank = 3, class = "mage", name = "Tester" })
		local function run(seconds: number)
			for _ = 1, math.ceil(seconds / 0.1) do
				hud:step(0.1)
			end
		end
		local function left(): string
			local out = {}
			local function see(name: string, o: any)
				if o and o.Visible then
					table.insert(out, name)
				end
			end
			see("Focus", hud.focus)
			see("the string", hud.string)
			see("a combo's name", hud.comboName)
			see("the count", hud.combo)
			see("the bonus line", hud.note)
			see("the hints", hud.strip)
			see("the target", hud.target)
			if hud.live then
				table.insert(out, "a move's title")
			end
			return table.concat(out, ", ")
		end
		local function fight()
			hud:setTarget({ name = "Stone Beast", rank = 2, hp = 50, maxHp = 100 })
			hud:hit(3)
			hud:setFocus(3, 4, "Shatter")
			hud:setString({ steps = { "1", "1", "2" }, at = 2, left = 5 })
			hud:setNote("Bonus: Rending Tide", 12)
			hud:moment({ title = "Meteor", hold = 30 })
			run(0.3)
		end
		fight()
		local up = left()
		check(string.find(up, "Focus", 1, true) and string.find(up, "the string", 1, true) and string.find(up, "bonus", 1, true) and string.find(up, "name", 1, true), kind .. ": in a fight Focus, the string, a combo's name and the bonus show", up)
		-- the server keeps saying the same Focus for ever, ten times a second
		hud:setTarget(nil)
		if hud.live then
			hud.live.hold = 1.8
		end
		for _ = 1, 90 do
			hud:setFocus(3, 4, nil)
			run(0.1)
		end
		check(left() == "", kind .. ": nine seconds after the last blow nothing is left, though Focus still says 3", left())
		fight()
		hud:setFocus(0, 4, nil)
		check(not hud.focus.Visible, kind .. ": no Focus, no pips")
		fight()
		hud:setMenu(true)
		run(0.1)
		local open = left()
		open = string.gsub(open, "the target", "")
		check(open == "", kind .. ": with a menu open only the target's bar stays", open)
		if hud.touchLayer then
			local acts = {}
			hud.act = function(_, what: string, d: any?)
				table.insert(acts, what .. (if d and d.on == false then " off" else ""))
			end
			check(not hud.touchLayer.Visible, kind .. ": a window is open, the thumb buttons are gone")
			hud:setMenu(true, true)
			check(hud.touchLayer.Visible, kind .. ": the small fight menu leaves them in hand")
			hud:holdBlock(true)
			hud:setMenu(true)
			check(not hud.touchLayer.Visible and acts[#acts] == "block off", kind .. ": a window over a held BLOCK lets go of it", table.concat(acts, ", "))
			hud:setMenu(false)
			check(hud.touchLayer.Visible, kind .. ": closed, they are back")
			hud.act = nil
			hud:setMenu(true)
		end
		hud:setMenu(false)
		hud:settle()
		check(left() == "", kind .. ": closed again, nothing old comes back", left())
		hud:setDungeon({ name = "Test Gate", rank = 3, state = "fighting", room = { index = 1, total = 3 } }, true)
		fight()
		hud:setTarget(nil)
		hud:setDungeon(false, true)
		hud:settle()
		run(0.2)
		check(left() == "", kind .. ": out of the Gate, the fight stays behind", left())
		fight()
		hud:settle()
		check(left() == "", kind .. ": a fall or a new body clears it at once", left())
		sg:Destroy()
	end
end
Harness.run(body, h, nil, 400)
for _, e in h.errors do
	print("  (harness) " .. tostring(e))
	failures += 1
end
if failures > 0 then
	print(string.format("\nhud_slots_check: %d failed", failures))
	process.exit(1)
end
print("\nThe walking HUD's pieces keep to their slots, alerts queue two at a time, one event card shows.")
