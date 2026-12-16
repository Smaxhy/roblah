--[[
	THE FIRST SCREENS FIT THE SCREEN, ON A COMPUTER, A TABLET AND A PHONE.
	The real client on the UI rig (tools/ui/rig), walked through the start of the game the way
	tools/ui/screens walks it (tools/ui/states): the loading screen, the title and menu, the
	creator, the birth, the opening card over the NEXT GOAL strip, the tour, then a life some
	years in. At the screens a new player sees first it checks that nothing is too big:
	  - every line of text that shows is on the screen (not hanging off an edge), unless a
	    scrolling list is holding it
	  - the NEXT GOAL strip: the goal, the reward and the reason each fit their own space and
	    don't run into each other
	  - the year button's words fit inside the button
	  - the opening card sits inside the screen with a margin, and its choices are all in view
	  - the loading screen's title, bar and tip are inside the screen with a margin
		lune run tests/ui_size_check                    pc, tablet and phone
		lune run tests/ui_size_check -- --device phone  one device
]]
local process = require("@lune/process")
local args = {}
do
	local i = 1
	local list = process.args
	while i <= #list do
		local a = list[i]
		if string.sub(a, 1, 2) == "--" then
			local value = list[i + 1]
			if value == nil or string.sub(value, 1, 2) == "--" then
				args[string.sub(a, 3)] = true
			else
				args[string.sub(a, 3)] = value
				i += 1
			end
		end
		i += 1
	end
end
if not args.device then
	local failed = {}
	for _, device in { "pc", "tablet", "phone" } do
		local r = process.exec("lune", { "run", "tests/ui_size_check", "--", "--device", device }, { stdio = "inherit" })
		if not r.ok then
			table.insert(failed, device)
		end
	end
	if #failed > 0 then
		print("ui_size_check: FAILED on " .. table.concat(failed, ", "))
		process.exit(1)
	end
	print("ui_size_check: the first screens fit on a computer, a tablet and a phone.")
	process.exit(0)
end

local DEVICE = args.device
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"

local fails = 0
local function check(ok: any, what: string, detail: any?)
	if ok then
		print("  ok    " .. what)
	else
		fails += 1
		print("  FAIL  " .. what .. (if detail ~= nil then ": " .. tostring(detail) else ""))
	end
end

local h = Rig.boot(DEVICE, { pack = "BitLeveling" })
local W, H = h.device.width, h.device.height
local CHECK = { loading = true, title = true, menu = true, birth = true, opening = true, tutorial = true, hud = true }
local LAST = "hud"

local function plain(text: string): string
	return (string.gsub(text, "<[^>]+>", ""))
end
-- how wide a line of text is, near enough (a little generous: the fonts here are wide)
local function widthOf(text: string, size: number): number
	return #text * size * 0.6
end
local function shown(d: any): boolean
	local p = d
	while p do
		if p:IsA("GuiObject") and not p.Visible then
			return false
		end
		if p:IsA("ScreenGui") and not p.Enabled then
			return false
		end
		p = p.Parent
	end
	return true
end
-- inside a list that scrolls or a box that clips: what hangs out of it isn't drawn
local function held(d: any): boolean
	local p = d.Parent
	while p do
		if p:IsA("ScrollingFrame") or (p:IsA("GuiObject") and p.ClipsDescendants) then
			return true
		end
		p = p.Parent
	end
	return false
end
-- inside something parked off the screen on purpose (a drawer slid away)
local function parked(d: any): boolean
	local p = d.Parent
	while p do
		if p:IsA("GuiObject") then
			local w = h.wrap(p)
			local pos, size = w.AbsolutePosition, w.AbsoluteSize
			if size.X > 1 and size.Y > 1 and (pos.X + size.X <= 0 or pos.X >= W or pos.Y + size.Y <= 0 or pos.Y >= H) then
				return true
			end
		end
		p = p.Parent
	end
	return false
end
local function rect(d: any): (number, number, number, number)
	local pos, size = d.AbsolutePosition, d.AbsoluteSize
	return pos.X, pos.Y, pos.X + size.X, pos.Y + size.Y
end

local function textOnScreen(state: string)
	local off, n = {}, 0
	for _, d in h.realPlayerGui:GetDescendants() do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" and d.TextTransparency < 0.9 and shown(d) and not held(d) then
			local x0, y0, x1, y1 = rect(h.wrap(d))
			if x1 - x0 > 1 and y1 - y0 > 1 then
				n += 1
				-- (the middle of the label must be on the screen, and it may not start past an edge)
				local cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
				if (cx < 0 or cx > W or cy < 0 or cy > H) and not parked(d) then
					table.insert(off, string.format("%s %q at %d,%d", d.Name, string.sub(plain(d.Text), 1, 24), x0, y0))
				end
			end
		end
	end
	check(#off == 0, string.format("%s: all %d lines of text are on the screen", state, n), table.concat(off, "; ", 1, math.min(4, #off)))
end

local uiScale = 1
local function goalStrip(state: string)
	local strip = h.find("NextGoal")
	if not strip then
		return
	end
	local goal, why, reward = strip:FindFirstChild("Goal"), strip:FindFirstChild("Why"), strip:FindFirstChild("Reward")
	-- (the interface is scaled to the screen: text is as much smaller as its strip is)
	local k = if strip.Size.Y.Offset > 0 then strip.AbsoluteSize.Y / strip.Size.Y.Offset else 1
	uiScale = k
	local sx0, sy0, sx1, sy1 = rect(strip)
	check(sx0 >= 0 and sx1 <= W + 1 and sy1 <= H, state .. ": the NEXT GOAL strip is inside the screen")
	local gx0, gy0, gx1, gy1 = rect(goal)
	local rx0, ry0, rx1, ry1 = rect(reward)
	local rewardLeft = rx1 - widthOf(reward.Text, reward.TextSize * k)
	local sameLine = gy0 < ry1 and ry0 < gy1
	local goalRight = math.min(gx1, gx0 + widthOf(goal.Text, goal.TextSize * k))
	check(reward.Text == "" or rewardLeft >= rx0 - 1, state .. ": the reward's words fit their own space", string.format("%d wide in %d", widthOf(reward.Text, reward.TextSize * k), rx1 - rx0))
	check(reward.Text == "" or not sameLine or goalRight <= rewardLeft + 1, state .. ": the goal and the reward don't run into each other", string.format("goal to %d, reward from %d", goalRight, rewardLeft))
	local wx0, wy0, wx1, wy1 = rect(why)
	local lines = math.max(1, math.floor((wy1 - wy0) / (why.TextSize * k * 1.25) + 0.01))
	local room = (wx1 - wx0) * (if why.TextWrapped then lines else 1)
	check(widthOf(why.Text, why.TextSize * k) * 0.92 <= room, state .. ": the reason is all there to read", string.format("%d of text in %d", widthOf(why.Text, why.TextSize * k), room))
	check(wy1 <= sy1 + 1 and gy1 <= sy1 and wy0 >= gy1 - 2, state .. ": its lines sit one under the other inside the strip")
	local _ = sy0
end

local function yearButton(state: string)
	local label = h.find("AgeLabel")
	if not label then
		return
	end
	local x0, _, x1 = rect(label)
	local widest, which = 0, ""
	local first = true
	for line in string.gmatch(plain(string.gsub(label.Text, "\n", "\0")), "[^%z]+") do
		local w = widthOf(line, (if first then label.TextSize else 11) * uiScale)
		if w > widest then
			widest, which = w, line
		end
		first = false
	end
	check(widest <= (x1 - x0) + 2, state .. ": the year button's words fit inside it", string.format("%q is %d wide in %d", which, widest, x1 - x0))
end

local function openingCard(state: string)
	local choices = h.findAll("Choice")
	if #choices == 0 then
		check(false, state .. ": the opening card shows its choices")
		return
	end
	local ok, lowest = true, 0
	for _, c in choices do
		local x0, y0, x1, y1 = rect(c)
		lowest = math.max(lowest, y1)
		if x0 < 8 or x1 > W - 8 or y0 < 0 or y1 > H - 8 then
			ok = false
		end
	end
	check(ok, string.format("%s: all %d choices are in view, with a margin", state, #choices), string.format("the lowest ends at %d of %d", lowest, H))
	local card = choices[1].Parent
	while card and card.Parent and not (card.AbsoluteSize.X > W * 0.4 and card.Parent.AbsoluteSize.X >= W - 2) do
		card = card.Parent
	end
	if card then
		local x0, y0, x1, y1 = rect(card)
		check(x0 >= 4 and x1 <= W - 4 and y0 >= 0 and y1 <= H, state .. ": the card is inside the screen", string.format("%d,%d to %d,%d on %dx%d", x0, y0, x1, y1, W, H))
	end
end

local function loading(state: string)
	for _, name in { "Logo", "Bar", "Step", "Percent" } do
		local d = h.find(name)
		if d then
			local x0, y0, x1, y1 = rect(d)
			check(x0 >= 16 and x1 <= W - 16 and y0 >= 0 and y1 <= H - 8, string.format("%s: %s is inside the screen with a margin", state, name), string.format("%d,%d to %d,%d", x0, y0, x1, y1))
		end
	end
	local logo = h.find("Logo")
	if logo then
		check(logo.AbsoluteSize.Y <= H * 0.12 and logo.AbsoluteSize.X <= W * 0.9, state .. ": the title isn't oversized", string.format("%dx%d", logo.AbsoluteSize.X, logo.AbsoluteSize.Y))
	end
end

local finished = false
Rig.run(h, function()
	local first = true
	for _, s in States.list do
		if not States.forPack(s, "BitLeveling") then
			continue
		end
		if not first then
			pcall(h.dismissDaily)
		end
		first = false
		local ok, err = pcall(s.run, h)
		if CHECK[s.name] then
			print("\n" .. s.name .. " on " .. DEVICE)
			check(ok, s.name .. ": the screen opens", err)
			if ok then
				pcall(h.wait, 0.3)
				local okC, errC = pcall(function()
					textOnScreen(s.name)
					if s.name == "loading" then
						loading(s.name)
					end
					if s.name == "opening" then
						openingCard(s.name)
					end
					if s.name == "opening" or s.name == "hud" or s.name == "tutorial" then
						goalStrip(s.name)
						yearButton(s.name)
					end
				end)
				check(okC, s.name .. ": measured", errC)
			end
		end
		if s.name == LAST then
			break
		end
	end
	finished = true
end, function() end, 7200)
check(finished, "every screen was reached")

print(string.format("\nui_size_check on %s: %d failed", DEVICE, fails))
process.exit(if fails > 0 then 1 else 0)
