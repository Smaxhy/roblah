--[[
	THE CLASS UPGRADE panel (the client side of server/HunterLive/Upgrades and Hunter/Ladder).

	One window: the three steps (S+, SS+, SSS+) and how many the life's rank allows (with the
	reason when it's fewer), the subclass (or the choice of three, charted in the SKILLS sky after
	the Hunter licence), what the next step still needs (stars, Hunter Level), the Monarch the
	subclass ends in, flight, and the UPGRADE button that brings up the trial's card.

		LadderPanel.open(gui, {
			call = function(action, payload) -> res,   the Request remote (hwLadder, hwUpTrial)
			view = ladder?,                            the server's view (else hwLadder is asked)
			toast = function(text, color?)?,
			onClose = function()?,
			onTrial = function()?,                     UPGRADE worked: the trial's card waits in your life
		})
		LadderPanel.close()
		LadderPanel.isOpen()

	The look is a plain placeholder in the party screens' kit (UI/NpcProfile.kit).
]]

local LadderPanel = {}

local Theme = require(script.Parent:WaitForChild("Theme"))
local Shared = require(script.Parent:WaitForChild("Kit")) :: any
local NpcProfile = require(script.Parent:WaitForChild("NpcProfile"))
local F = Theme.fonts
local Kit = NpcProfile.kit
local C = Kit.C
local make = Kit.make

local MARKS = { "S+", "SS+", "SSS+" }
local current: any = nil

function LadderPanel.isOpen(): boolean
	return current ~= nil
end

function LadderPanel.close()
	if current then
		local c = current
		current = nil
		pcall(function()
			c.root:Destroy()
		end)
		if c.onClose then
			task.spawn(c.onClose) -- (it may ask the server: closing, and the way to your life, never wait for that)
		end
	end
end

-- a line of words in the body
local function para(parent: Instance, text: string, order: number, color: Color3?, size: number?): TextLabel
	return Kit.label(parent, {
		Name = "Line",
		Text = text,
		RichText = true,
		TextWrapped = true,
		TextSize = size or 14,
		TextColor3 = color or C.sub,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
	})
end

function LadderPanel.open(gui: Instance, opts: any?): any
	LadderPanel.close()
	local o = opts or {}
	local call = o.call or function()
		return nil
	end
	local toast = o.toast or function() end
	local v: any = o.view
	if type(v) ~= "table" then
		-- (the window is up at once, and says so if the answer never comes: UI/Kit fetch)
		local wait: any
		wait = Shared.fetch({ parent = gui, name = "LadderPanel", title = "Class upgrade", size = Vector2.new(480, 620), zIndex = 60, onClose = function()
			LadderPanel.close()
		end }, function()
			local res = call("hwLadder")
			return res and res.ladder
		end, function(view)
			local with = table.clone(o)
			with.view = view
			current = nil
			LadderPanel.open(gui, with)
		end)
		if not wait.closed then
			current = { root = wait.frame, onClose = o.onClose }
		end
		return nil
	end
	local Z = 60
	local narrow = Kit.narrow(gui)
	local frame, scrim = Kit.modal(gui, "LadderPanel", 620, 620, Z, LadderPanel.close)
	current = { root = scrim, onClose = o.onClose }

	local M = if narrow then 10 else 18
	local header = make("Frame", { Name = "Header", BackgroundTransparency = 1, Position = UDim2.fromOffset(M, 12), Size = UDim2.new(1, -M * 2, 0, 56), ZIndex = Z + 2 }, frame)
	Kit.label(header, { Name = "Title", Text = "Class upgrade", FontFace = F.title, TextSize = 22, TextColor3 = C.text, Size = UDim2.new(1, -110, 0, 30), ZIndex = Z + 3 })
	Kit.label(header, { Name = "Class", Text = v.title or "No class yet", FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, -110, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = Z + 3 })
	Kit.close(header, LadderPanel.close, Z + 4)

	local body = make("ScrollingFrame", {
		Name = "Body",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(M, 76),
		Size = UDim2.new(1, -M * 2, 1, -76 - 64),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 4,
		ZIndex = Z + 2,
	}, frame)
	Kit.list(body, 8)
	Kit.padding(body, 2, 8, 8, 2)

	-- the three steps
	Kit.heading(body, "The three steps", 1, string.format("%d of 3 allowed", v.cap or 0))
	local steps = make("Frame", { Name = "Steps", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 2 }, body)
	Kit.list(steps, 8, true)
	for k = 1, 3 do
		local color = if (v.tier or 0) >= k then C.good elseif k <= (v.cap or 0) then C.mana else C.faint
		local state = if (v.tier or 0) >= k then "DONE" elseif k == v.next and k <= (v.cap or 0) then "NEXT" elseif k <= (v.cap or 0) then "LATER" else "LOCKED"
		Kit.chip(steps, string.format("%s  ·  %s", MARKS[k], state), color, k)
	end
	if v.capWhy and (v.cap or 0) < 3 then
		para(body, v.capWhy, 3, C.warn, 13)
	end

	-- the subclass
	Kit.heading(body, "Subclass", 10, v.subName and string.upper(v.subName) or nil)
	if v.subName then
		local blurb = ""
		for _, s in v.subs or {} do
			if s.id == v.sub then
				blurb = s.blurb or ""
			end
		end
		para(body, string.format("<b>%s</b>  ·  %s", v.subName, blurb), 11, C.text)
	else
		para(body, if v.licensed then "Chart one of these keystones in the SKILLS sky (J). Each has its own moves and branch." else "A subclass is chosen after your Hunter licence.", 11, C.sub)
		for i, s in v.subs or {} do
			para(body, string.format("<b>%s</b>  ·  %s", s.name or "?", s.blurb or ""), 11 + i, C.text, 13)
		end
	end

	-- what the next step needs
	Kit.heading(body, "Next step", 20, v.nextMark)
	if not v.next then
		para(body, "Every step is done. There is nothing above a Monarch.", 21, C.good)
	else
		local bits = {}
		if v.total and v.total > 0 then
			table.insert(bits, string.format("Stars charted: <b>%d / %d</b>", (v.total or 0) - (v.missing or 0), v.total))
		end
		if v.needLevel then
			table.insert(bits, string.format("Hunter Level: <b>%d / %d</b>", v.level or 0, v.needLevel))
		end
		if #bits > 0 then
			para(body, table.concat(bits, "\n"), 21, C.text)
		end
		para(body, if v.ready then "<b>Ready.</b> The sealed Gate is waiting. Clear it to upgrade. UPGRADE takes you to your life, where its card is." else (v.why or "Not ready yet."), 22, if v.ready then C.good else C.sub)
		-- (three tries a year, and what a win puts in your hands)
		if v.triesMax and v.triesMax > 0 then
			para(body, string.format("Tries left this year: <b>%d / %d</b>", v.tries or 0, v.triesMax), 23, C.text)
		end
		if v.gives then
			para(body, "<b>" .. (v.nextMark or "Next") .. " gives you</b>  ·  " .. v.gives, 24, C.text)
		end
	end
	-- the thing only this Monarch has (Hunter/Reign)
	if v.reign then
		para(body, string.format("<b>%s</b>%s\n%s", v.reign.name, if v.reign.now then "  ·  " .. v.reign.now else "", v.reign.cost or ""), 25, C.gold)
	end

	-- after the crown: the week's Gate, its board and the way in (server/HunterLive/AfterCrown)
	if v.after then
		local a = v.after
		local function clock(t: number): string
			return string.format("%d:%02d", t // 60, math.floor(t % 60))
		end
		Kit.heading(body, a.title or "The Crown Gate", 26, string.format("%d day%s left", a.days or 0, if a.days == 1 then "" else "s"))
		local lines = { string.format("One Gate a week, for Monarchs, against the clock. This week: <b>%s</b> %s", a.keeper or "", a.oath or "") }
		for i, r in a.top or {} do
			table.insert(lines, string.format("%d.  %s%s  ·  %s", i, if r.you then "<b>You</b>" else r.name, "", clock(r.time)))
		end
		if #(a.top or {}) == 0 then
			table.insert(lines, "Nobody has a time yet.")
		elseif a.best and (a.place or 0) > 5 then
			table.insert(lines, string.format("%d.  <b>You</b>  ·  %s", a.place, clock(a.best)))
		end
		para(body, table.concat(lines, "\n"), 27, C.text)
		local holder = make("Frame", { Name = "CrownGate", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 28 }, body)
		local going = false
		Kit.button(holder, "GO TO THE CROWN GATE", C.gold, function()
			if going then
				return
			end
			going = true
			local r = call("hwCrownGate")
			going = false
			if r and r.ok then
				toast(r.toast, C.gold)
				LadderPanel.close()
			else
				toast((r and r.error) or "Try again.", C.warn)
			end
		end, { name = "CrownGate", primary = true, enabled = true, anchor = Vector2.new(0.5, 0.5), position = UDim2.fromScale(0.5, 0.5), size = UDim2.fromOffset(240, 40), z = Z + 4 })
	end

	-- the Monarch at the top of the subclass
	if v.monarch then
		Kit.heading(body, "At the top", 30, nil)
		para(body, string.format("<b>%s</b>  ·  %s", v.monarch.title or "?", v.monarch.blurb or ""), 31, C.gold)
	end

	if v.paths then
        Kit.heading(body,"Switch Monarch",32,"SSS+")
        para(body,"Pick a crown to equip its moves. Your original class stays. Edit each bar in Moves. Switch outside combat every 15 seconds.",33,C.text,13)
        local switching=false
        local function choose(id)
            if switching then return end
            switching=true
            local r=call("hwMonarch",{path=id})
            switching=false
            if r and r.ok then
                LadderPanel.close()
                toast(r.toast,C.gold)
            else toast(r and r.error or "Try again.",C.warn) end
        end
        local function row(id,name,desc,i,selected)
            local b=make("TextButton",{Name="Crown_"..id,Text=(if selected then "Chosen: " else "")..name.."\n"..desc,TextSize=14,TextWrapped=true,FontFace = F.display,TextColor3=if selected then C.gold else C.text,BackgroundColor3=if selected then Theme.tint.panelHi else C.panelHi,Size=UDim2.new(1,-6,0,58),LayoutOrder=50+i,ZIndex=Z+4},body)
            make("UICorner",{CornerRadius=UDim.new(0, 8)},b)
            b.Activated:Connect(function() if not selected then choose(id) end end)
        end
        row("original","Original class bar","Restore your usual moves",0,not v.path)
        for i,path in v.paths do
            row(path.id,path.name,if path.id=="beastcaller" then "Q Knights  •  E Hawks  •  G Marching Host" else "Ultimate  •  "..path.ultimate,i,v.path==path.id)
        end
    end
    -- flight
	Kit.heading(body, "Flight", 80, nil)
	para(body, if v.canFly then "V flies or lands. Aim up or down as you move. Space climbs, Y dives, Run boosts, N brakes. On a pad use left to fly, right to climb and down to dive." else (v.flyWhy or "Not yet."), 81, if v.canFly then C.good else C.sub, 13)

	-- the button
	local foot = make("Frame", { Name = "Foot", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, M, 1, -12), Size = UDim2.new(1, -M * 2, 0, 44), ZIndex = Z + 2 }, frame)
	local busy = false
	Kit.button(foot, if v.ready then "UPGRADE  ·  " .. (v.nextMark or "") else "NOT READY", C.gold, function()
		if busy or not v.ready then
			return
		end
		busy = true
		local res = call("hwUpTrial")
		busy = false
		if res and res.ok then
			toast(res.toast or "The trial's card is waiting in your life.", C.gold)
			LadderPanel.close()
			if o.onTrial then
				o.onTrial()
			end
		else
			toast((res and res.error) or "Try again.", C.warn)
		end
	end, { name = "Upgrade", primary = v.ready == true, enabled = v.ready == true, anchor = Vector2.new(0.5, 0.5), position = UDim2.fromScale(0.5, 0.5), size = UDim2.fromOffset(if narrow then 220 else 260, 40), textSize = 17, zIndex = Z + 3 })

	return current
end

return LadderPanel
