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
			onTree = function()?,                      to the skill tree, at the choice of a subclass
			onTrial = function()?,                     UPGRADE worked: the trial's card waits in your life
		})
		LadderPanel.close()
		LadderPanel.isOpen()

	The look: your class at the head of its own place (Kit.hero), the three steps as a ladder from the
	class you have to the Monarch, the subclasses as cards, what the next step needs as bars.
]]

local LadderPanel = {}

local Theme = require(script.Parent:WaitForChild("Theme"))
local Shared = require(script.Parent:WaitForChild("Kit")) :: any
local NpcProfile = require(script.Parent:WaitForChild("NpcProfile"))
local F = Theme.fonts
local Kit = NpcProfile.kit
local C = Kit.C
local T, TF = Theme.colors, Theme.fonts
local new = Shared.new
local HunterUi = require(script.Parent:WaitForChild("HunterUi")) :: any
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
		wait = Shared.fetch({ parent = gui, name = "LadderPanel", title = "Your class", max = Vector2.new(760, 700), sheet = true, zIndex = 60, onClose = function()
			LadderPanel.close()
		end }, function()
			local res, why = Shared.good(call("hwLadder"))
			return res and res.ladder, why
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
	local frame, scrim = Kit.modal(gui, "LadderPanel", 760, 700, Z, LadderPanel.close)
	current = { root = scrim, onClose = o.onClose }

	local class = if v.class and v.class ~= "none" then string.lower(tostring(v.class)) else nil
	local def = class and Theme.classes[class]
	local tint = if def then Theme.classColor(class) else T.accent
	local gold = Theme.tint.gold
	local tier, cap = v.tier or 0, v.cap or 0
	local M = if narrow then 12 else 20
	local function word(parent: Instance, name: string, text: string, pos: UDim2, size: UDim2, px: number, color: Color3, face: any?, extra: any?): TextLabel
		local props: any = { Name = name, BackgroundTransparency = 1, Text = text, Position = pos, Size = size, TextSize = px, TextColor3 = color, FontFace = face or TF.uiMedium, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = Z + 5, Parent = parent }
		for k, x in extra or {} do
			props[k] = x
		end
		return new("TextLabel", props)
	end

	-- ── the head: your class, in the hall it trains in ──
	local headH = if narrow then 104 else 132
	local header = make("Frame", { Name = "Header", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, headH), ZIndex = Z + 2 }, frame)
	Shared.hero({ parent = header, scene = "hunter_training", seed = 3, color = tint, height = headH, zIndex = Z + 2, clear = 0.55 })
	local plate = if narrow then 60 else 84
	local badge = HunterUi.classBadge(class, plate)
	badge.Position = UDim2.new(0, M, 0.5, -plate / 2)
	badge.Parent = header
	Shared.raise(badge, Z + 5)
	local x, y = M + plate + 16, if narrow then 18 else 24
	word(header, "Title", v.title or (def and def.name) or "No class yet", UDim2.fromOffset(x, y), UDim2.new(1, -x - 52, 0, if narrow then 28 else 36), if narrow then 22 else 34, T.text, TF.title)
	word(header, "Class", if def then def.line else "A class comes with your awakening.", UDim2.fromOffset(x, y + (if narrow then 28 else 38)), UDim2.new(1, -x - M, 0, 18), if narrow then 12 else 14, T.sub)
	word(header, "Leans", string.format("%sHunter Level %d", if def and not narrow then "Leans on " .. def.stats .. "      " else "", v.level or 0), UDim2.fromOffset(x, y + (if narrow then 46 else 60)), UDim2.new(1, -x - M, 0, 18), 13, tint:Lerp(T.text, 0.25), TF.uiBold)
	Kit.close(header, LadderPanel.close, Z + 6).Position = UDim2.new(1, -10, 0, 12)

	local body = make("ScrollingFrame", {
		Name = "Body",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(M, headH + 6),
		Size = UDim2.new(1, -M * 2, 1, -headH - 6 - 68),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = T.strokeHi,
		ZIndex = Z + 2,
	}, frame)
	Kit.list(body, 8)
	Kit.padding(body, 4, 8, 8, 2)
	Shared.foot(body)
	-- (a heading has air over it: it belongs to what comes after)
	local function heading(parent: Instance, text: string, order: number, right: string?)
		local h = Kit.heading(parent, text, order, right)
		h.Size = UDim2.new(1, 0, 0, if order == 1 then 20 else 28)
		for _, l in h:GetChildren() do
			if l:IsA("GuiObject") then
				l.AnchorPoint, l.Position = Vector2.new(0, 1), UDim2.new(0, 0, 1, -1)
			end
		end
	end
	-- (a surface one step up: what stands on the page)
	local function surface(parent: Instance, name: string, order: number, size: UDim2, edge: Color3?, on: boolean?): Frame
		return new("Frame", { Name = name, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = true, Size = size, LayoutOrder = order, ZIndex = Z + 3, Parent = parent }, {
			Shared.corner(8),
			Shared.stroke(edge or T.strokeHi, 1, if on then 0.35 else 0.86),
			new("UIGradient", { Rotation = 90, Color = ColorSequence.new(T.panelHi:Lerp(edge or T.panelHi, if on then 0.2 else 0.03), T.panelHi:Lerp(T.panel, 0.35)) }),
		})
	end

	-- ── the ladder: the three steps, each a rung with its mark ──
	heading(body, "The three steps", 1, string.format("Your rank allows %d", cap))
	local steps = make("Frame", { Name = "Steps", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if narrow then 110 else 104), LayoutOrder = 2, ZIndex = Z + 2 }, body)
	Kit.list(steps, 8, true)
	for k = 1, 3 do
		local done, nextUp, open = tier >= k, k == v.next and k <= cap, k <= cap
		local color = if done then tint elseif nextUp then gold else T.faint
		local rung = surface(steps, "Step" .. k, k, UDim2.new(1 / 3, -6, 1, 0), if done or nextUp then color else nil, done or nextUp)
		word(rung, "Mark", MARKS[k], UDim2.fromOffset(12, 8), UDim2.new(1, -20, 0, 34), if narrow then 22 else 28, if done or nextUp then color:Lerp(T.text, 0.2) else T.faint, TF.title)
		local name = v.titles and v.titles[k]
		word(rung, "Name", name or (if k == 3 then "Monarch" else "Stronger class"), UDim2.fromOffset(12, if narrow then 40 else 44), UDim2.new(1, -20, 0, if narrow then 32 else 18), 13, if open or done then T.text else T.faint, TF.uiBold, { TextWrapped = narrow, TextYAlignment = if narrow then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center })
		word(rung, "State", if done then "Yours" elseif nextUp then "Next" elseif open then "After that" elseif narrow then "Higher rank" else "Needs a higher rank", UDim2.fromOffset(12, if narrow then 76 else 63), UDim2.new(1, -20, 0, 16), 12, if done or nextUp then color:Lerp(T.text, 0.1) else T.faint)
		new("Frame", { Name = "Bar", BackgroundColor3 = if done then tint elseif nextUp then gold else T.strokeHi, BackgroundTransparency = if done then 0 elseif nextUp then 0.45 else 0.88, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -9), Size = UDim2.new(1, -24, 0, 3), ZIndex = Z + 5, Parent = rung }, { Shared.corner(3) })
	end
	if v.capWhy and cap < 3 then
		para(body, v.capWhy, 3, T.sub, 13)
	end

	-- ── what the next step needs, as bars ──
	if v.next then
		heading(body, "To reach " .. (v.nextMark or "the next step"), 5, if v.ready then "Ready" else nil)
		local need = surface(body, "Needs", 6, UDim2.new(1, 0, 0, 0), if v.ready then gold else nil, v.ready == true)
		need.AutomaticSize = Enum.AutomaticSize.Y
		Shared.padding(12, 14, 12, 14).Parent = need
		Shared.list(10).Parent = need
		local function bar(name: string, have: number, want: number, order: number)
			local f = new("Frame", { Name = "Need" .. order, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = order, ZIndex = Z + 4, Parent = need })
			word(f, "Word", name, UDim2.new(), UDim2.new(1, -90, 0, 18), 14, T.text)
			word(f, "Count", string.format("%d / %d", math.min(have, want), want), UDim2.new(1, -88, 0, 0), UDim2.fromOffset(88, 18), 14, if have >= want then T.good else T.text, TF.uiBold, { TextXAlignment = Enum.TextXAlignment.Right })
			Shared.bar({ parent = f, position = UDim2.fromOffset(0, 21), size = UDim2.new(1, 0, 0, 5), height = 5, value = math.clamp(have / math.max(1, want), 0, 1), color = if have >= want then T.good else tint, zIndex = Z + 4 })
		end
		if (v.total or 0) > 0 then
			bar("Skills learned in your subclass", v.total - (v.missing or 0), v.total, 1)
		end
		if v.needLevel then
			bar("Hunter Level", v.level or 0, v.needLevel, 2)
		end
		local say = if v.ready then "The sealed Gate is waiting. Clear it to upgrade. The button takes you to your life, where its card is." else (v.why or "Not ready yet.")
		if v.ready or say ~= v.capWhy then
			local t = para(need, say, 3, if v.ready then T.text else T.sub, 13)
			t.ZIndex = Z + 4
		end
		-- (three tries a year, and what a win puts in your hands)
		if v.triesMax and v.triesMax > 0 then
			para(need, string.format("Tries left this year: <b>%d / %d</b>", v.tries or 0, v.triesMax), 4, T.text, 13).ZIndex = Z + 4
		end
		if v.gives then
			para(need, "<b>" .. (v.nextMark or "Next") .. " gives you</b>  ·  " .. v.gives, 5, T.text, 13).ZIndex = Z + 4
		end
	elseif class then
		para(body, if v.arch and v.arch.open then "Every step is done, and the one above them." else "Every step is done.", 6, T.good)
	end

	-- ── the class's Monarchs, side by side: what each plays like and what one asks of this life ──
	if class then
		local Cards = require(script.Parent:WaitForChild("CrownCards")) :: any
		-- (nothing chosen yet: it is the first thing on the page; after that, under what comes next)
		local at = if v.subName then 10 else -10
		heading(body, if tier >= 3 then "The Monarchs of your class" else "Which Monarch will you be?", at, if v.subName then v.subName .. " is yours" elseif v.licensed then nil else "after your license")
		Cards.need(body, v, Z + 4, at + 1)
		if not v.subName then
			para(body, "Your subclass leads to one of these " .. select(2, Cards.count(class)) .. ". You choose it in the Skill tree, from Hunter Level 12.", at + 2, T.text, 13)
		end
		Cards.draw(body, { class = class, chosen = v.sub, crowned = tier >= 3, narrow = narrow, z = Z + 3, order = at + 3 })
	end
	-- (the thing only this one has: Hunter/Reign)
	if v.reign and v.reign.now then
		heading(body, v.reign.name, 20, if tier >= 1 then "yours at " .. MARKS[math.min(tier, 3)] else nil)
		para(body, v.reign.now .. "\n" .. (v.reign.cost or "") .. (if v.street then "\n" .. v.street else ""), 21, T.text, 13)
	end

	-- ── the Leveler's secret: what stands behind the crown (Hunter/ArchMonarch) ──
	if v.arch then
		local a = v.arch
		local Arch = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("ArchMonarch")) :: any
		heading(body, "The Arch Monarch", -20, if a.open then "yours" else string.format("%d of %d wings", a.lit, a.of))
		local row = make("Frame", { Name = "Wings", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = -19 }, body)
		for i, kind in Arch.KINDS do
			local on = i <= a.lit
			local cell = make("Frame", { Name = "Wing" .. i, BackgroundColor3 = if on then Arch.glow(kind):Lerp(C.panel, 0.35) else C.panel, BorderSizePixel = 0, Position = UDim2.new((i - 1) / 6, 2, 0, 0), Size = UDim2.new(1 / 6, -4, 1, 0) }, row)
			make("UICorner", { CornerRadius = Theme.round(6) }, cell)
			make("UIStroke", { Color = if on then Arch.glow(kind) else C.stroke, Thickness = 1.4 }, cell)
			word(cell, "Word", Arch.WORD[kind], UDim2.new(), UDim2.fromScale(1, 1), 14, if on then T.text else T.sub, TF.uiBold, { TextXAlignment = Enum.TextXAlignment.Center })
		end
		if a.open then
			para(body, "Your form (Z) has six wings now. Every key holds two elements and turns to the other when you use it. Each one you use lights its wing. With all six lit your ultimate becomes <b>Six Living Lands</b>.", -18, T.text)
			para(body, Arch.MERGE.page, -17, T.text)
		else
			local lines = {}
			for _, x in a.needs or {} do
				table.insert(lines, (if x.ok then "Done:  " else "Still to do:  ") .. x.say)
			end
			table.insert(lines, string.format("%s  Bring down %d bosses of A-rank or more while your Monarch form is on. Each lights a wing.", if a.all then "<b>Now:</b>" else "Then:", a.of))
			para(body, table.concat(lines, "\n"), -18, T.text)
		end
	end

	-- ── after the crown: the week's Gate, its board and the way in (server/HunterLive/AfterCrown) ──
	if v.after then
		local a = v.after
		local function clock(t: number): string
			return string.format("%d:%02d", t // 60, math.floor(t % 60))
		end
		heading(body, a.title or "The Crown Gate", 26, string.format("%d day%s left", a.days or 0, if a.days == 1 then "" else "s"))
		local lines = { string.format("One Gate a week, for Monarchs, against the clock. This week: <b>%s</b> %s", a.keeper or "", a.oath or "") }
		for i, r in a.top or {} do
			table.insert(lines, string.format("%d.  %s  ·  %s", i, if r.you then "<b>You</b>" else r.name, clock(r.time)))
		end
		if #(a.top or {}) == 0 then
			table.insert(lines, "The first time on this board can be yours.")
		elseif a.best and (a.place or 0) > 5 then
			table.insert(lines, string.format("%d.  <b>You</b>  ·  %s", a.place, clock(a.best)))
		end
		para(body, table.concat(lines, "\n"), 27, T.text)
		local holder = make("Frame", { Name = "CrownGate", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 48), LayoutOrder = 28 }, body)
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
		end, { name = "CrownGate", primary = true, enabled = true, anchor = Vector2.new(0.5, 0.5), position = UDim2.fromScale(0.5, 0.5), size = UDim2.fromOffset(240, 44), z = Z + 4 })
	end

	-- ── the Monarchs against the Measure: the way in, and the raid afterwards (Games/BitLeveling/MeasureArc) ──
	-- (act 1 or its raid, and act 2 under it once that one is won)
	for n, a in { v.measure or false, v.measure and v.measure.debt or false, v.measure and v.measure.kings or false, v.measure and v.measure.climb or false, v.measure and v.measure.last or false } do
		if not a then
			continue
		end
		local at = ({ 23, 17, 11, 5, 1 })[n] -- (the newer one stands above)
		heading(body, a.title, at, if (a.wins or 0) > 0 then string.format("%d won", a.wins) else nil)
		para(body, a.text or "", at + 1, T.text)
		local holder = make("Frame", { Name = ({ "Measure", "Debt", "Kings", "Climb", "Last" })[n], BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 48), LayoutOrder = at + 2 }, body)
		local going = false
		local function go(floor: number?)
			if going then
				return
			end
			going = true
			local r = call("hwMeasure", if n > 1 then { act = n, floor = floor } else nil)
			going = false
			if r and r.ok then
				toast(r.toast, C.gold)
				LadderPanel.close()
			else
				toast((r and r.error) or "Try again.", C.warn)
			end
		end
		Kit.button(holder, a.button or "GO IN", C.gold, function()
			go(nil)
		end, { name = ({ "Measure", "Debt", "Kings", "Climb", "Last" })[n], primary = true, enabled = true, anchor = Vector2.new(0.5, 0.5), position = UDim2.fromScale(0.5, 0.5), size = UDim2.fromOffset(300, 44), z = Z + 4 })
		if (a.floors or 0) > 0 then
			-- (the stair: every floor that is won, again, by itself)
			local row = make("Frame", { Name = "Floors", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = at + 3 }, body)
			for k = 1, a.floors do
				Kit.button(row, "FLOOR " .. k, C.accent, function()
					go(k)
				end, { name = "Floor" .. k, enabled = true, anchor = Vector2.new(0.5, 0.5), position = UDim2.fromScale((k - 0.5) / 5, 0.5), size = UDim2.new(0.2, -6, 0, 38), z = Z + 4 })
			end
		end
	end

	if v.paths then
        -- (the crown's outfit: on by itself since the crowning; this is the way out of it, and back)
        if v.crownOutfit then
            local on=v.crownOutfit.on
            heading(body,"Your outfit",29,nil)
            local changing=false
            Shared.row({ parent = body, name = "CrownWear", title = if on then "Wear my own clothes" else "Wear my crown", sub = if on then "You wear the "..v.crownOutfit.name.."'s outfit. Your own clothes are kept." else "Puts the "..v.crownOutfit.name.."'s outfit over your clothes.", order = 30,
                zIndex = Z + 3, open = true, onClick = function()
                if changing then return end
                changing=true
                local r=call("hwCrownWear",{on=not on})
                changing=false
                if r and r.ok then
                    LadderPanel.close()
                    toast(r.toast,C.gold)
                else toast(r and r.error or "Try again.",C.warn) end
            end })
        end
        heading(body,"Switch Monarch",32,"SSS+")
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
            Shared.row({ parent = body, name = "Crown_" .. id, title = name, sub = desc, value = if selected then "Chosen" else nil, valueColor = C.gold, selected = selected, order = 34 + i, zIndex = Z + 3, open = not selected, onClick = function()
                if not selected then
                    choose(id)
                end
            end })
        end
        row("original","Original class bar","Restore your usual moves",0,not v.path)
        for i,path in v.paths do
            row(path.id,path.name,if path.id=="beastcaller" then "Knights, hawks and a marching host" else "Ultimate: "..path.ultimate,i,v.path==path.id)
        end
    end
	-- how this class travels: a Mage flies, everybody else has a beast of their own (Hunter/Rides.CLASS)
	local bs = v.beast
	-- (on a phone or a tablet it's a button on the screen: client/Movement)
	local UIS = game:GetService("UserInputService")
	local touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
	local calls = if touch then "the MOUNT button" else "V"
	heading(body, if bs then "Your own beast" else "Flight", 80, nil)
	if bs then
		para(body, if not bs.name
			then string.format("%s After it, at Level %d or with the SS+ upgrade: %s.", bs.why or "", bs.level, bs.greatName)
			elseif bs.great then string.format("%s: %s calls it or lets it go. It leaps onto roofs, and every class upgrade makes it faster.", bs.name, calls)
			else string.format("%s: %s calls it or lets it go. It gets faster as you level. At Level %d, or with the SS+ upgrade, a greater one comes: %s.", bs.name, calls, bs.level, bs.greatName), 81, if bs.name then C.good else C.sub, 13)
	else
		para(body, if v.canFly and touch then "The FLY button flies or lands. Look up or down as you move, and the buttons beside it climb and dive." elseif v.canFly then "V flies or lands. Aim up or down as you move. Space climbs, Y dives, Run boosts, N brakes. On a pad use left to fly, right to climb and down to dive." else (v.flyWhy or "Not yet."), 81, if v.canFly then C.good else C.sub, 13)
	end

	-- the button
	local foot = make("Frame", { Name = "Foot", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, M, 1, -12), Size = UDim2.new(1, -M * 2, 0, 44), ZIndex = Z + 2 }, frame)
	local busy = false
	-- (always the next thing to do: the upgrade, the choice of a subclass, or the skills that are missing.
	-- A gray NOT READY YET led nowhere)
	local tree = if v.ready or not o.onTree or not v.licensed or not class then nil
		elseif not v.subName then { if (v.level or 0) < 12 then "SEE YOUR SKILL TREE" else "CHOOSE YOUR SUBCLASS", "ChooseCrown" }
		elseif v.next and v.next <= (v.cap or 0) and (v.missing or 0) > 0 then { "LEARN SKILLS", "ToSkills" }
		else nil
	if tree then
		Kit.button(foot, tree[1], C.gold, o.onTree, { name = tree[2], primary = true, enabled = true, anchor = Vector2.new(0.5, 0.5), position = UDim2.fromScale(0.5, 0.5), size = UDim2.fromScale(1, 1), textSize = 17, zIndex = Z + 3 })
	else
		Kit.button(foot, if v.ready then "UPGRADE TO " .. (v.nextMark or "") elseif not class then "NO CLASS YET" elseif not v.next then "ALL STEPS DONE" elseif v.next > (v.cap or 0) then "RANK UP FIRST" else "NOT READY YET", C.gold, function()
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
		end, { name = "Upgrade", primary = v.ready == true, enabled = v.ready == true, anchor = Vector2.new(0.5, 0.5), position = UDim2.fromScale(0.5, 0.5), size = UDim2.fromScale(1, 1), textSize = 17, zIndex = Z + 3 })
	end

	return current
end

return LadderPanel
