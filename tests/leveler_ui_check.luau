--[[
	THE LEVELER'S OWN WINDOW (client/UI/LevelerPanel, AuthorityPage; docs/LEVELER.md), on the real server and client:
		lune run tests/leveler_ui_check [-- --device phone] [-- --shots some/dir]
	It opens from the Hunter record's tabs and from the goal strip, only for a Leveler; every page is full, nothing
	of it runs out of the window, buttons are as high as a thumb needs, a press on a task
	chooses it, and what was done is told once.
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"
local device, shots = "pc1366", nil
for i, a in process.args do
	if a == "--device" then
		device = process.args[i + 1]
	elseif a == "--shots" then
		shots = process.args[i + 1]
	end
end
local h = Rig.boot(device, { pack = "BitLeveling" })
local dev = Rig.DEVICES[device]
local fails, finished = 0, false
local function check(ok: any, what: string, detail: any?)
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end
local saved = {}
local function shot(name: string)
	if shots then
		h.tapMoment()
		table.insert(saved, { path = shots .. "/" .. device .. "_" .. name .. ".json", data = (Rig.dump(h, name, name)) })
	end
end
local phone = dev.width < 700 or dev.height < 480

Rig.run(h, function()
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
	h.wait(2)
	pcall(h.dismissDaily)
	h.clearPending()
	h.closeSheets()
	local S = h.S
	local me = nil
	for p in S.sessions do
		me = p
	end
	local session = S.sessions[me]
	h.admin({ op = "stat", stat = "age", value = 24 })
	h.admin({ op = "rank", rank = 6 })
	h.clearPending()
	local life = h.serverLife()
	life.flags.awakened = true
	local Lev = h.require(h.sharedRoot.Hunter.Leveler)
	local P = h.require(h.sharedRoot.Hunter.Progression)
	local Panel = h.ui("LevelerPanel")
	check(not S.handlers.hwLeveler(me, session).ok, "another Hunter has no such page")
	life.flags.leveler = true
	if life.gw then
		life.gw.class = life.gw.class or "fighter"
	end
	local st = S.HunterLive.progress.stateOf(session)
	st.xp = P.totalFor(312) + 4200
	local lev = S.HunterLive.leveler.day(me, session)
	lev.over, lev.won = 1310, { clean = 412, above = 288, alone = 120, early = 90, walls = 160, still = 44, tasks = 88 }
	for i, t in lev.tasks.list do
		t.have = if i == 1 then t.need // 2 else 0
	end
	S.HunterLive.power.sync(session)
	local gui = h.wrap(h.roblox.Instance.new("ScreenGui"))
	gui.Name, gui.DisplayOrder, gui.IgnoreGuiInset = "LevelerShots", 900, true
	gui.Parent = h.gui

	local R = h.roblox
	local function looks(what: string)
		local w = gui:FindFirstChild("LevelerPanel")
		local body = w and w:FindFirstChild("Body")
		check(body ~= nil, what .. ": it is open")
		if not body then
			return
		end
		local words, out, low, thin, over = 0, nil, nil, nil, nil
		local left, right = w.AbsolutePosition.X, w.AbsolutePosition.X + w.AbsoluteSize.X
		for _, d in body:GetDescendants() do
			if d:IsA("TextLabel") and d.Text ~= "" and d.Visible then
				words += 1
				if d.AbsolutePosition.X < left - 1 or d.AbsolutePosition.X + d.AbsoluteSize.X > right + 1 then
					out = d.Name .. ": " .. d.Text
				end
				if d.TextSize < 12 then
					low = d.Name .. ": " .. d.Text
				end
				if not d.TextWrapped and #d.Text * d.TextSize * 0.44 > d.AbsoluteSize.X + 4 then
					over = d.Name .. ": " .. d.Text .. " in " .. math.floor(d.AbsoluteSize.X)
				end
			elseif d:IsA("TextButton") and d.AbsoluteSize.Y < 44 then
				thin = d.Name .. " " .. d.AbsoluteSize.Y
			end
		end
		check(words > 12, what .. ": it isn't empty", words)
		check(out == nil, what .. ": nothing runs out of the window", out)
		check(low == nil, what .. ": no word is too small", low)
		check(over == nil, what .. ": no word is cut", over)
		check(thin == nil, what .. ": every button is as high as a thumb", thin)
	end
	local function down(y: number)
		local body = gui:FindFirstChild("LevelerPanel"):FindFirstChild("Body")
		body.CanvasPosition = R.Vector2.new(0, y)
		h.wait(0.2)
	end
	-- (what the page says, wherever it is scrolled to)
	local function says(pattern: string): boolean
		for _, d in gui:GetDescendants() do
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and string.find(d.Text, pattern) then
				return true
			end
		end
		return false
	end
	local told = {}
	local function open(tab: string?, view: any?)
		Panel.open(gui, { call = h.call, toast = function(text)
			table.insert(told, text)
		end, tab = tab, view = view, onSpend = function() end })
		h.wait(1)
	end
	print("today")
	open()
	looks("today")
	shot("today")
	down(420)
	shot("today2")
	down(900)
	shot("today3")
	local pick = gui:FindFirstChild("LevelerPanel"):FindFirstChild("Pick", true)
	check(pick ~= nil and h.press(pick), "a task can be chosen")
	h.wait(1)
	check(lev.tasks.pick ~= nil and #told == 1, "the server has it, and it is said once", tostring(lev.tasks.pick) .. " " .. #told)
	print("at the wall")
	st.xp = P.totalFor(451) - 1
	lev.held, lev.walls = 3120, 4
	open()
	looks("at the wall")
	check(says("[Yy][Oo][Uu] [Ss][Tt][Aa][Nn][Dd] [Aa][Tt]"), "it says so")
	shot("wall")
	print("stats")
	open("stats")
	looks("stats")
	shot("stats")
	down(520)
	shot("stats2")
	print("brand new")
	st.xp, session.profile.Data.hlProg.lev = P.totalFor(3), nil
	life.flags.class_fighter = nil
	S.HunterLive.leveler.day(me, session)
	open()
	looks("a new Leveler")
	open("stats")
	looks("a new Leveler's stats")
	shot("new")
	if S.HunterLive.authority then
		print("the Authority")
		local A = S.HunterLive.authority
		local Srv = h.require(h.serverRoot.HunterLive.Authority)
		open("authority")
		check(not says("SYSTEM NOW ANSWERS") and gui:FindFirstChild("LevelerPanel"):FindFirstChild("Hand", true) == nil, "nobody else has that page")
		Srv.grant(me, session, "test")
		st.xp = P.totalFor(140)
		open("authority")
		looks("the Authority before the first door")
		check(says("SYSTEM NOW ANSWERS"), "THE SYSTEM's own hand is at the top")
		shot("authority0")
		st.xp = P.totalFor(812)
		for _, n in { 1, 3, 5 } do
			A.testStep(me, session, n)
			local rec = Srv.record(session)
			rec.use.read, rec.use.lift, rec.done.read2, rec.form.read = 61, 22, 10, if n > 1 then 2 else 1
			open("authority")
			looks("the Authority at step " .. n)
			shot("authority" .. n)
			down(600)
			shot("authority" .. n .. "b")
		end
		-- a later life, before it says yes: what it would have back, and one button
		life.flags.sys_heir, life.flags.leveler, session.heirTest = nil, nil, nil
		st.xp = P.totalFor(150)
		open("authority")
		looks("the Authority in a later life")
		shot("authority_later")
		local take = gui:FindFirstChild("LevelerPanel"):FindFirstChild("Take", true)
		life.flags.licensed = true
		check(take ~= nil and h.press(take), "one button takes it up")
		h.wait(1)
		check(life.flags.sys_heir == true and life.flags.leveler == true, "this life walks it from now on")
		check(says("comes back to this life at Hunter Level"), "what isn't back yet says when it is")
		shot("authority_later2")
		Panel.close()
		h.wait(0.5)
		-- ITS SLOT on the fight screen: the thumb's button is clear of every other; held, it goes on to the next
		print("its slot")
		session.heirTest = true
		local CombatHud, Heir = h.ui("CombatHud"), h.require(h.clientRoot.Heir)
		local screen = R.Vector2.new(dev.width, dev.height - (dev.inset or 0))
		local field = h.wrap(R.Instance.new("Frame")) -- (a plain field behind it, for the picture)
		field.Size, field.BackgroundColor3, field.Parent = R.UDim2.fromScale(1, 1), R.Color3.fromRGB(62, 66, 84), gui
		local hud = CombatHud.new(gui, { screen = screen, input = if phone then "touch" else "keys", onAction = function(action, data)
			if action == "heir" then
				Heir.key(data.on)
			end
		end })
		hud:setVisible(true)
		hud:setIdentity({ rank = 7, class = "fighter", name = "Tester" })
		hud:setVitals({ hp = 80, maxHp = 100, mana = 90, manaMax = 111, potions = 3 })
		local slots = {}
		for _, ab in h.require(h.sharedRoot.Hunter.Abilities).list do
			if ab.class == "fighter" and ab.slot then
				slots[ab.slot] = slots[ab.slot] or ab.id
			end
		end
		hud:setBar({ slots = slots })
		hud:wake()
		local asked = {}
		Heir.wire({ hud = function()
			return hud
		end, toast = print, call = function(name, payload)
			table.insert(asked, payload)
			return if payload.op == "use" then { ok = true, n = payload.n, cool = 14, cools = { [tostring(payload.n)] = 14 } } else { ok = true }
		end })
		Heir.on({ ev = "view", view = Srv.view(session) })
		Heir.paint()
		local b = hud.bar:FindFirstChild(if phone then "HeirButton" else "SlotHeir")
		check(b ~= nil and b.Size.X.Offset >= 44, "an heir has one slot more", b and b.Size.X.Offset)
		if b and phone then
			local near = nil
			local function mid(x: any): any
				return R.Vector2.new(x.Position.X.Offset, x.Position.Y.Offset)
			end
			for _, o in { hud.touchLayer, hud.bar } do
				for _, x in o:GetChildren() do
					if x:IsA("TextButton") and x ~= b and x.Name ~= "Do_run" and (mid(x) - mid(b)).Magnitude < (x.Size.X.Offset + b.Size.X.Offset) / 2 then
						near = x.Name
					end
				end
			end
			check(near == nil, "the thumb's button touches no other", near)
		end
		shot("slot")
		hud:act("heir", { on = true })
		hud:act("heir", { on = false })
		h.wait(0.2)
		check(#asked == 1 and asked[1].op == "use" and Heir.state.cools[asked[1].n] ~= nil, "a tap uses what the key means", #asked)
		local was = Heir.current()
		hud:act("heir", { on = true })
		h.wait(0.5)
		Heir.paint()
		shot("slot_row")
		if phone then
			local row, lock = b:FindFirstChild("HeirRow"), hud.touchLayer:FindFirstChild("Do_lock")
			local ends = screen.X + b.Position.X.Offset + row.Position.X.Offset + row.Size.X.Offset / 2
			if row.AnchorPoint.X == 1 then -- (a phone held sideways: to the left of the button, where nothing is)
				ends = screen.X + b.Position.X.Offset - b.Size.X.Offset / 2 + row.Position.X.Offset
			end
			check(ends - row.Size.X.Offset >= 0 and ends <= screen.X + lock.Position.X.Offset - lock.Size.X.Offset / 2, "its row lies over no other button", ends)
		end
		check(Heir.current() ~= was and b.Parent and b:FindFirstChild("HeirRow") ~= nil, "held, it goes on to the next one, and all of them are shown")
		hud:act("heir", { on = false })
		h.wait(0.8)
		check(#asked == 2 and asked[2].op == "pick" and asked[2].n == Heir.current(), "letting go uses nothing, and the server knows the new one", #asked)
		Heir.on({ ev = "lent", n = 4 })
		Heir.paint()
		check(Heir.current() == 4, "a trial's own ability is on the key while it lasts")
		Heir.on({ ev = "lent" })
		Heir.on({ ev = "gone" })
		check(hud.bar:FindFirstChild("HeirButton") == nil and hud.bar:FindFirstChild("SlotHeir") == nil, "a life that isn't an heir's has no such slot")
		field:Destroy()
		hud.root:Destroy()
		if hud.touchLayer then
			hud.touchLayer:Destroy()
		end
	end
	print("the way in")
	Panel.close()
	h.wait(0.5)
	check(not Panel.isOpen() and gui:FindFirstChild("LevelerPanel") == nil, "and it closes")
	gui:Destroy()
	-- (the goal strip of the life screen: what a Leveler does now, and a press on it opens the page)
	st.xp, session.profile.Data.hlProg.lev = P.totalFor(50), nil
	S.HunterLive.leveler.day(me, session)
	local goal = S.HunterLive.leveler.goal(session)
	check(goal and string.find(goal.text, "Break the wall") ~= nil, "the goal strip's line: " .. tostring(goal and goal.text))
	local Next = h.ui("NextGoal")
	local asked = 0
	local hud = { goalStrip = nil, layout = function() end }
	local strip = Next.build(hud, { actions = { openLeveler = function()
		asked += 1
	end } }, h.gui)
	Next.set(hud, { id = "leveler", text = goal.text, why = goal.why, progress = goal.progress, action = "openLeveler" })
	h.press(strip)
	h.wait(0.3)
	check(asked == 1, "a press on it opens their page")
	strip:Destroy()
	finished = true
end, nil, 400)
check(finished, "it all ran", h.errors and h.errors[#h.errors])
for _, s in saved do
	fs.writeFile(s.path, s.data)
end
local _ = phone
print(if fails == 0 then "\nA Leveler's page, full and readable." else "\n" .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
