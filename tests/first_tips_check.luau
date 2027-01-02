--[[
	THE FIRST TIME YOU DO SOMETHING (client/UI/FirstTips, UI/HowTo; docs/GUI.md): one short line that
	points at what to press, on the real server and client.
		lune run tests/first_tips_check [-- --device phone]
	One at a time; gone when what it asks is done, when a window opens and with its X; seen once per
	account; none at all with the setting off; every line short enough for two rows on a phone, on the
	screen, never over the thing it points at. HOW TO PLAY has six short cards.
]]
local process = require("@lune/process")
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"
local device = "pc1366"
for i, a in process.args do
	if a == "--device" then
		device = process.args[i + 1]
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
	local Tips = h.ui("FirstTips")
	local S = h.S
	local me = nil
	for p in S.sessions do
		me = p
	end
	local flags = function()
		return S.sessions[me].profile.Data.flags or {}
	end
	local function until_(id: string?, s: number): boolean
		local t = 0
		while Tips.current ~= id and t < s do
			h.wait(0.25)
			t += 0.25
		end
		return Tips.current == id
	end
	local function plate(): any
		return h.find("Tip")
	end
	local function good(id: string)
		check(until_(id, 12), id .. ": it comes up", Tips.current)
		local p = plate()
		if not p then
			return
		end
		h.wait(0.3)
		local n = #h.findAll("Tip")
		check(n == 1, "  one line, one at a time", n)
		check(#p.Line.Text <= 82, "  short", #p.Line.Text .. ": " .. p.Line.Text)
		local ring = h.find("Ring")
		local a, z = p.AbsolutePosition, p.AbsoluteSize
		check(a.X >= 8 and a.X + z.X <= dev.width - 8 and a.Y > -60 and a.Y + 10 < dev.height, "  on the screen", string.format("%d %d %d", a.X, a.Y, z.X))
		local r, rz = ring.AbsolutePosition, ring.AbsoluteSize
		local top = p.AnchorPoint.Y == 0
		check(rz.X > 8 and (if top then a.Y >= r.Y + rz.Y else a.Y + z.Y <= r.Y + 60), "  beside what it points at, not over it", string.format("%d %d / %d %d", a.Y, z.Y, r.Y, rz.Y))
		local you = h.find("Vitals")
		if you and h.visible(you) then
			local v, vz = you.AbsolutePosition, you.AbsoluteSize
			check(a.X >= v.X + vz.X or v.X >= a.X + z.X or a.Y >= v.Y + vz.Y or v.Y >= a.Y + z.Y, "  and your health stays in sight", string.format("%d %d %d %d / %d %d %d %d", a.X, a.Y, z.X, z.Y, v.X, v.Y, vz.X, vz.Y))
		end
	end

	print("your life")
	h.admin({ op = "stat", stat = "age", value = 5 })
	h.clearPending()
	h.closeSheets()
	check(h.find("TutorialCard") == nil, "no tour that holds the screen")
	Tips.forget("tipYear") -- (it was already read while the life was being made)
	good("tipYear")
	-- (on a wide screen DO opens beside the story and covers nothing: a window that does)
	h.actions.openLifePage()
	check(until_(nil, 2), "a window opens: it steps aside")
	h.closeSheets()
	h.admin({ op = "stat", stat = "age", value = 9 })
	h.wait(8)
	h.actions.ageUp()
	h.wait(3)
	h.clearPending()
	h.closeSheets()
	h.admin({ op = "stat", stat = "age", value = 24 })
	h.admin({ op = "rank", rank = 1 })
	h.clearPending()
	good("tipLicence")
	check(flags().tipLicence ~= true, "not saved before it was read")

	print("the city")
	h.roblox.implementMethod("RemoteEvent", "FireServer", function(_, action: any)
		-- (the way out of a Gate goes through the server)
		if action == "leaveDungeon" then
			S.HunterLive.dungeons.leave(me)
		end
	end)
	local HL = h.require(h.clientRoot.HunterLive)
	h.vtask.spawn(function()
		pcall(HL.start)
	end)
	h.wait(1.5)
	h.actions.walkCity()
	h.wait(2)
	check(flags().tipLicence == true, "done: saved on the account")
	h.call("hwGuildHome", { op = "return" })
	good("tipCity")
	check(h.press("TipClose") and until_(nil, 1), "its X takes it away")
	h.wait(0.5)
	check(flags().tipCity == true, "and it won't come again")
	local V3, CF = h.roblox.Vector3, h.roblox.CFrame
	local inc = S.HunterLive.spawn({ rank = 1 })
	h.wait(0.5)
	me.Character:PivotTo(CF.new(inc.pos + V3.new(60, 3, 20)))
	good("tipGate")
	h.wait(3)
	me.Character:PivotTo(CF.new(inc.pos + V3.new(6, 3, 6)))
	h.call("hwRespond", { id = inc.id })
	h.wait(0.6)
	h.call("raidChoice", { mode = "solo" })
	h.wait(2)
	if me.Character:GetAttribute("Dungeon") ~= nil then
		check(flags().tipGate == true, "inside: done")
	end

	print("off, and how to play")
	Tips.away()
	h.actions.setSetting("tips", false)
	h.wait(8)
	check(Tips.current == nil, "with the setting off there are none", Tips.current)
	-- (from inside a Gate it asks first: this test left the question open and went on as if it had
	-- been answered, so the page was asked for while the player still stood in the Gate)
	h.press("Corner_life")
	h.wait(1)
	if h.has("ExitGate") then
		h.pressText("LEAVE, AND BACK")
	end
	local gone = 0
	while HL.walking and gone < 20 do
		h.wait(0.5)
		gone += 0.5
	end
	check(not HL.walking, "BACK TO MY LIFE, out of the Gate and home", gone)
	h.wait(1)
	local HowTo = h.ui("HowTo")
	local long = {}
	for _, c in HowTo.CARDS do
		if #c.text > 110 then
			table.insert(long, c.title)
		end
	end
	check(#HowTo.CARDS == 6 and #long == 0, "HOW TO PLAY: six short cards", table.concat(long, ", "))
	h.clearPending()
	-- (home out of a Gate: WHAT YOU GOT lies over your life till it is read)
	local Layers = h.ui("Layers")
	local top = Layers.top()
	check(top and top.name == "GateCard", "what the Gate gave is on the screen first", top and top.name)
	Layers.back()
	h.wait(0.5)
	h.actions.openHowTo()
	h.wait(0.6)
	check(h.has("Card6") and h.has("FullGuide"), "it opens, with the way to the full guide")

	print("each key, the first time it is useful")
	h.closeSheets()
	h.wait(0.5)
	local Keys = h.ui("AllKeys")
	local PRESS = { tipSkill = "skillQ", tipRoll = "dodge", tipBlock = "block", tipPotion = "potion", tipLock = "lock", tipGear = "bag", tipLevel = "progress", tipMoves = "loadout", tipKeys = "help" }
	local FIGHT = { life = { age = 20, licensed = true }, city = true, gate = true, fight = true, red = true, skill = true, hp = 0.3, potions = 2, boss = true }
	local CITY = { life = { age = 20, licensed = true }, city = true, gate = false, newGear = true, points = 1, moves = 5, been = true }
	local function with(base: any, more: any): any
		local f = table.clone(base)
		for k, v in more do
			f[k] = v
		end
		return f
	end
	local calm, gap = Tips.CALM, Tips.GAP
	for _, kind in { "keys", "pad", "touch" } do
		local saved, said = {}, {}
		local now: any = with(FIGHT, { did = {} })
		Tips.stop()
		Tips.CALM, Tips.GAP = 1, 0.5
		Tips.start({
			seen = { tipYear = true, tipLicence = true, tipCity = true, tipGate = true, tipFight = true },
			facts = function()
				return table.clone(now)
			end,
			find = function()
				return h.find("FullGuide") or h.find("Shade") or h.gui:FindFirstChildWhichIsA("Frame", true)
			end,
			seenAt = function()
				return true
			end,
			on = function()
				return true
			end,
			key = function(action: string)
				return Keys.label(action, kind)
			end,
			kind = function()
				return kind
			end,
			save = function(id: string)
				saved[id] = true
			end,
		})
		local DID = { tipSkill = "skill", tipRoll = "dodge", tipBlock = "block", tipPotion = "potion", tipLock = "lock", tipGear = "bag", tipMoves = "loadout" }
		local bad, twice = {}, {}
		for _, base in { FIGHT, CITY } do
			now = with(base, { did = now.did })
			local quiet = 0
			while quiet < 24 do
				h.wait(0.25)
				local id = Tips.current
				if id then
					quiet = 0
					if said[id] then
						table.insert(twice, id)
					end
					said[id] = true
					local text = plate().Line.Text
					local want = PRESS[id] and Keys.label(PRESS[id], kind)
					if #text > 82 or string.find(text, "Press and", 1, true) or string.find(text, "Press,", 1, true) or (want and not string.find(text, "[" .. want .. "]", 1, true)) or (kind == "touch" and string.find(text, "[", 1, true)) then
						table.insert(bad, id .. ": " .. text)
					end
					-- (they do as it says)
					local did = table.clone(now.did)
					if DID[id] then
						did[DID[id]] = 1
					end
					now = with(now, { did = did, points = if id == "tipLevel" then 0 else now.points })
					if id == "tipLevel" then
						now.window = "ProgressionPanel"
					elseif id == "tipKeys" then
						now.window = "AllKeys"
					end
					h.wait(0.6)
					now.window = nil
					if Tips.current == id then
						table.insert(bad, id .. " stays when it was done")
					end
				else
					quiet += 1
				end
			end
		end
		local missing = {}
		for id in PRESS do
			if not said[id] and not (kind == "touch" and (id == "tipRoll" or id == "tipKeys")) then
				table.insert(missing, id)
			elseif said[id] and not saved[id] then
				table.insert(missing, id .. " not saved")
			end
		end
		check(#missing == 0, kind .. ": every one of them is said", table.concat(missing, ", "))
		check(#bad == 0, "  with the button in their hands, and gone when it is pressed", table.concat(bad, " | "))
		check(#twice == 0, "  and none comes back", table.concat(twice, ", "))
	end
	-- (pressed before anybody said it: it is never said)
	Tips.stop()
	local shut = {}
	Tips.start({ seen = { tipYear = true, tipLicence = true, tipCity = true, tipGate = true, tipFight = true }, facts = function()
		return with(FIGHT, { red = false, hp = 1, boss = false, did = { skill = 1 } })
	end, find = function()
		return h.gui:FindFirstChildWhichIsA("Frame", true)
	end, seenAt = function()
		return true
	end, on = function()
		return true
	end, key = function()
		return "Q"
	end, save = function(id: string)
		shut[id] = true
	end })
	h.wait(3)
	check(Tips.current == nil and shut.tipSkill == true, "what your hands know already is never taught", Tips.current)
	Tips.stop()
	Tips.CALM, Tips.GAP = calm, gap

	print("all the keys, on one page")
	for _, kind in { "keys", "pad", "touch" } do
		Keys.open(h.gui:FindFirstChildWhichIsA("ScreenGui"), { kind = kind })
		h.wait(0.5)
		local n = 0
		for _, g in Keys.GROUPS do
			for _, e in g.rows do
				if h.has("Row_" .. e[1]) then
					n += 1
				end
			end
		end
		check(n >= 20, kind .. ": " .. n .. " rows")
		Keys.close()
		h.wait(0.2)
	end
	finished = true
end, nil, 2400)
if not finished then
	check(false, "the check ran to the end")
end
if fails > 0 then
	print(string.format("\nfirst_tips_check: %d FAILED", fails))
	process.exit(1)
end
print("\nfirst_tips_check: every check passed")
