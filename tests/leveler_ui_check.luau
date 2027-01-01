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
	check(h.findPattern("[Yy][Oo][Uu] [Ss][Tt][Aa][Nn][Dd] [Aa][Tt]") ~= nil, "it says so")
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
		for _, n in { 1, 3, 5 } do
			A.testStep(me, session, n)
			open("authority")
			looks("the Authority at step " .. n)
			shot("authority" .. n)
			down(600)
			shot("authority" .. n .. "b")
		end
	end
	print("the way in")
	Panel.close()
	h.wait(0.5)
	check(not Panel.isOpen() and gui:FindFirstChild("LevelerPanel") == nil, "and it closes")
	gui:Destroy()
	-- (the goal strip of the life screen: what a Leveler does now, and a press on it opens the page)
	st.xp = P.totalFor(50)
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
check(finished, "it all ran")
for _, s in saved do
	fs.writeFile(s.path, s.data)
end
local _ = phone
print(if fails == 0 then "\nA Leveler's page, full and readable." else "\n" .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
