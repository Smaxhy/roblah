--[[
	THE WALKING HUD'S FIXED SLOTS AND THE NOTICE QUEUE (client/HudSlots, client/UI/Alerts,
	client/LiveEvents).
		lune run tests/hud_slots_check
	The play-test: "a lot of events also happen at once, it fills the screen", "overall gui spam",
	an UPGRADE pill over the target's bar.
	  1. at a computer (1440x900), a small laptop (1366x768), a tablet (1024x768), a phone
	     (390x844) and a small phone (360x640): with every small piece showing at once (UPGRADE,
	     CRYSTALS, the guild war's score, the job tracker, the city's event card) no two overlap
	     each other, none covers the fight HUD's own places (your bars, the party, the target's
	     and boss's bar, the Gate tracker, the hit count, the moves), every one is on the screen,
	     and alerts start under them
	  2. inside a Gate none of them has a slot (only the fight's HUD shows)
	  3. the live part: the real pieces in a PlayerGui are moved to their slots; walking into a
	     Gate puts them away, walking out brings them back
	  4. alerts: two at a time, the rest wait (danger first), the same one merges with a count,
	     old plain news is let go, a card that waits for a tap gives way when others wait
	  5. the city's events: one card at a time and "+N more", however many run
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
		local L = HudSlots.layout(W, H, { has = ALL, touch = sz[4] == true })
		local R = HudSlots.reserved(W, H, false, sz[4] == true)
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
		for _, k in { "upgrade", "crystals", "war" } do
			if L[k] and W >= HudSlots.COMPACT_UNDER then
				low = math.max(low, L[k].y + L[k].h)
			end
		end
		if L.alertsTop < R.bar.y + R.bar.h or L.alertsTop < low then
			table.insert(bad, "alerts start over the pieces at the top")
		end
		-- (a phone keeps what fits: a small one has room for the pills and one more)
		local want = if W >= HudSlots.COMPACT_UNDER then 5 elseif H >= 800 then 5 else 3
		check(#bad == 0 and #names >= want, string.format("%s (%dx%d): %d pieces, each in its own slot, clear of the fight HUD", name, W, H, #names), table.concat(bad, "; "))
	end

	print("2. inside a Gate")
	for _, sz in SIZES do
		local L = HudSlots.layout(sz[2], sz[3], { has = ALL, inGate = true })
		local n = 0
		for _, r in L do
			if type(r) == "table" then
				n += 1
			end
		end
		check(n == 0, sz[1] .. ": only the fight's own HUD shows (no pill, no war score, no job tracker, no city event card)")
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
		local job = piece(wg, "Frame", "JobTracker", 210, 74)
		local war = piece(gui("HunterLiveGuiTest", true), "Frame", "GuildWarHud", 320, 58)
		local ch = h.wrap(I.new("Model"))
		ch.Name = "Me"
		ch:SetAttribute("HunterLive", true)
		lp.Character = ch
		HudSlots.step()
		wait(0.1)
		local function box(p: any)
			return { x = p.AbsolutePosition.X, y = p.AbsolutePosition.Y, w = p.AbsoluteSize.X, h = p.AbsoluteSize.Y }
		end
		local list = { up = box(up), crystals = box(cr), job = box(job), war = box(war) }
		local bad = {}
		local R = HudSlots.reserved(1366, 768, false)
		local keys = { "up", "crystals", "job", "war" }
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
		for i = 1, 6 do
			Alerts.push("News " .. i, { level = "info" })
		end
		wait(0.3)
		check(Alerts.count() == 2 and Alerts.waiting() == 4, string.format("six at once: two show, four wait (%d showing, %d waiting)", Alerts.count(), Alerts.waiting()))
		local merged0 = Alerts.merged
		Alerts.push("News 1", { level = "info" })
		Alerts.push("News 5", { level = "info" })
		check(Alerts.count() == 2 and Alerts.waiting() == 4 and Alerts.merged == merged0 + 2, "the same one again, showing or waiting, is merged with a count: no new card")
		Alerts.push("A red Gate opened.", { level = "danger", title = "Gate alert" })
		Alerts.clear(false)
		wait(0.4)
		check(Alerts.count() == 0 and Alerts.waiting() == 0, "clear empties the stack and the queue")
		-- the order: danger first
		for i = 1, 2 do
			Alerts.push("Filler " .. i, { level = "info", hold = 1 })
		end
		Alerts.push("Plain news", { level = "info" })
		Alerts.push("Careful", { level = "warning" })
		Alerts.push("DANGER", { level = "danger" })
		wait(1.6)
		local seenDanger = findText("DANGER") ~= nil
		check(Alerts.count() <= 2 and seenDanger, "when room opens, the danger one that was waiting shows first")
		Alerts.clear()
		wait(0.4)
		-- a queue never holds more than Alerts.QUEUE
		for i = 1, 30 do
			Alerts.push("Burst " .. i, { level = "info" })
		end
		check(Alerts.count() == 2 and Alerts.waiting() <= Alerts.QUEUE, string.format("a burst of thirty: two show, %d wait at most (%d)", Alerts.QUEUE, Alerts.waiting()))
		-- old plain news is let go
		wait(Alerts.STALE + 12)
		check(Alerts.count() <= 2 and Alerts.waiting() == 0, "news that waited too long is let go, not shown late", Alerts.waiting())
		Alerts.clear()
		wait(0.4)
		-- tap-to-close cards give way when others wait
		Alerts.push("Stay 1", { level = "danger" })
		Alerts.push("Stay 2", { level = "danger" })
		Alerts.push("Stay 3", { level = "danger" })
		wait(Alerts.STICKY_YIELD + 1)
		check(findText("Stay 3") ~= nil, "two cards waiting for a tap give way to a third after a few seconds")
		Alerts.clear()
		wait(0.4)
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
