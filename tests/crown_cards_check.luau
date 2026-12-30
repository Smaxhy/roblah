--[[
	THE THREE MONARCHS OF A CLASS, SIDE BY SIDE (Hunter/Crowns, client/UI/CrownCards), on the real
	server and client:
		lune run tests/crown_cards_check [-- --device phone] [-- --shots some/dir]
	Every class shows three before a choice: an emblem, one sentence on how it plays, its ultimate and
	what it needs, on the class page and on the "choose your subclass" step; no two of a class have the
	same thing of their own; Hard or Extreme said plainly to a life on Easy or Medium; and the two lines
	that tell you once (the choice, the first trial).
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
		local json = Rig.dump(h, name, name)
		table.insert(saved, { path = shots .. "/" .. device .. "_" .. name .. ".json", data = json })
	end
end
local S_SUBS: { string } = {}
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
	local Ladder, Progress = h.ui("LadderPanel"), h.ui("ProgressionPanel")
	local Crowns = h.require(h.sharedRoot.Hunter.Crowns)
	local Reign = h.require(h.sharedRoot.Hunter.Reign)
	local S = h.S
	local me = nil
	for p in S.sessions do
		me = p
	end
	local session = S.sessions[me]
	h.admin({ op = "stat", stat = "age", value = 24 })
	h.admin({ op = "rank", rank = 1 })
	h.clearPending()
	local life = h.serverLife()

	print("the words")
	local classes = { "fighter", "mage", "assassin", "ranger", "tanker", "healer" }
	for _, class in classes do
		local list = Crowns.of(class)
		local ways, kinds, short = {}, {}, true
		for _, c in list do
			ways[c.way or "?"] = true
			local r = Reign.byId[c.id]
			kinds[r and r.name or "?"] = true
			short = short and c.ultimate ~= nil and #c.plays <= 125 and select(2, string.gsub(c.plays, "%.", "")) == 1
		end
		local n, k = 0, 0
		for _ in ways do
			n += 1
		end
		for _ in kinds do
			k += 1
		end
		check(#list >= 3 and n == #list and k == #list and short, class .. ": " .. #list .. " Monarchs, each with a thing of its own, a way of playing, one sentence and an ultimate", string.format("%d, %d, %d", #list, n, k))
	end

	local gui = h.wrap(h.roblox.Instance.new("ScreenGui"))
	gui.Name, gui.DisplayOrder, gui.IgnoreGuiInset = "CrownShots", 60, true
	gui.Parent = h.gui
	local function cards(prefix: string): (number, string?)
		local n, wrong = 0, nil
		for _, sub in S_SUBS do
			local card = h.find(prefix .. sub)
			if card and h.visible(card) then
				n += 1
				for _, part in { "Title", "Plays", "Ultimate", "Needs", "Way" } do
					local t = card:FindFirstChild(part, true)
					if not t or t.Text == "" then
						wrong = sub .. ": no " .. part
					elseif not t.TextWrapped or (t.AutomaticSize == h.roblox.Enum.AutomaticSize.None and part ~= "Title") then
						wrong = string.format("%s: %s can't grow with its words", sub, part)
					end
				end
				if not card:FindFirstChild("Emblem", true) then
					wrong = sub .. ": no emblem"
				end
			end
		end
		-- (side by side on a wide screen, one under another on a phone)
		local list = n == #S_SUBS and h.find(prefix .. S_SUBS[1]).Parent:FindFirstChildOfClass("UIListLayout")
		if n == #S_SUBS and (list == nil or (list.FillDirection == h.roblox.Enum.FillDirection.Horizontal) == phone) then
			wrong = "not side by side"
		end
		return n, wrong
	end
	local Sub = h.require(h.sharedRoot.Hunter.Subclasses)
	local Prog = S.HunterLive.progress

	print("the class page")
	local want = { easy = false, normal = false, crisis = true, extreme = true }
	for i, class in classes do
		for _, c in classes do
			life.flags["class_" .. c] = c == class or nil
		end
		if life.gw then
			life.gw.class = class
		end
		S_SUBS = {}
		for _, s in Sub.byClass[class] do
			table.insert(S_SUBS, s.id)
		end
		life.difficulty = ({ "easy", "normal", "crisis", "extreme", "easy", "extreme" })[i]
		local res = h.call("hwLadder")
		local v = res and res.ladder
		check(v and v.class == class and v.crownOpen == want[life.difficulty], string.format("%s on %s: the server says whether a Monarch can be reached", class, life.difficulty), v and string.format("%s %s", tostring(v.class), tostring(v.crownOpen)))
		h.closeEvent()
		h.closeSheets()
		h.ui("Layers").clear()
		local gone = false
		v.licensed = true
		Ladder.open(gui, { call = h.call, view = v, onTree = function()
			gone = true
		end })
		h.wait(0.4)
		local n, wrong = cards("Crown_")
		check(n == #S_SUBS and wrong == nil, "  every one of them is there: emblem, sentence, ultimate, needs", tostring(n) .. " " .. tostring(wrong))
		local need = h.find("CrownNeed")
		local text = need and need.Text or ""
		check(string.find(text, "Hard or Extreme", 1, true) ~= nil and (want[life.difficulty] or string.find(text, "can't reach a Monarch", 1, true) ~= nil), "  Hard or Extreme, in plain words", text)
		local body = h.find("LadderPanel") and h.find("LadderPanel"):FindFirstChild("Body", true)
		if body and need then
			body.CanvasPosition = h.roblox.Vector2.new(0, math.max(0, need.AbsolutePosition.Y - body.AbsolutePosition.Y - 40))
			h.wait(0.1)
		end
		if body then
			body.CanvasPosition = h.roblox.Vector2.new(0, 0)
		end
		shot("class_" .. class)
		check(h.press("ChooseCrown") and gone, "  and a button that takes you to the choice")
		Ladder.close()
		h.wait(0.2)
	end

	print("choose your subclass")
	for _, class in { "healer", "fighter", "mage" } do -- (the mages have one more)
		S_SUBS = {}
		for _, s in Sub.byClass[class] do
			table.insert(S_SUBS, s.id)
		end
		session.profile.Data.hlProg = Progress.demoRecord(24, class)
		for _, c in classes do
			life.flags["class_" .. c] = c == class or nil
		end
		if life.gw then
			life.gw.class = class
		end
		life.difficulty = "normal"
		h.closeEvent()
		h.closeSheets()
		h.ui("Layers").clear()
		Progress.open(gui, { call = h.call, input = if dev.touch then "touch" else "keys", tab = "sky" })
		h.wait(0.4)
		if h.find("HintOk") then
			h.press("HintOk")
			h.wait(0.2)
		end
		check(h.press("Tree_sub"), class .. ": the SUBCLASS chip answers")
		h.wait(0.5)
		local n, wrong = cards("Sub_")
		check(n == #S_SUBS and wrong == nil, "  the same ones, before choosing", tostring(n) .. " " .. tostring(wrong))
		local need = h.find("CrownNeed")
		check(need and string.find(need.Text, "This life is on Medium", 1, true) ~= nil, "  and what this life can't reach", need and need.Text)
		local all = 0
		for _, s in S_SUBS do
			local b = h.find("Choose_" .. s)
			if b and b.AbsoluteSize.Y >= 40 then
				all += 1
			end
		end
		check(all == #S_SUBS, "  each with its own button", all)
		shot("choose_" .. class)
		Progress.close()
		h.wait(0.2)
	end
	gui:Destroy()

	print("said once")
	local list = h.ui("FirstTips").LIST
	for _, id in { "tipCrown", "tipTrial" } do
		local t = nil
		for _, x in list do
			if x.id == id then
				t = x
			end
		end
		local line = t and t.text(function()
			return " [K]"
		end)
		check(t and #line <= 82, id .. ": one short line", line and #line)
		check(t and t.when({ city = true, choose = true, trial = true }) and not t.when({ city = true, gate = true, choose = true, trial = true }) and not t.when({ city = true }), "  in the city, when it is so, never in a Gate")
		local r = h.call("setFlag", { key = id, value = true })
		check(r and r.ok, "  kept on the account, so it's said once", r and r.error)
	end
	local _ = Prog
	finished = true
end, nil, 1500)
for _, w in saved do
	fs.writeFile(w.path, w.data)
end
if not finished then
	print(table.concat(h.errors, "\n"))
	check(false, "the check ran to the end")
end
if fails > 0 then
	print(string.format("\ncrown_cards_check: %d FAILED", fails))
	process.exit(1)
end
print("\ncrown_cards_check: every check passed")
