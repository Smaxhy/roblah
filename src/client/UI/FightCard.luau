--[[
	FIGHT CARD (BitLeveling): a boss fight or a duel that isn't walked (the fallback for when the
	live city can't put you in it) as one plain card, for a young player. Who you're up against,
	their Health and yours as two bars, one line of what just happened, and two buttons:

	  FIGHT     a boss fight plays itself on to its next pause (Engine/Battle's raid mode: every
	            fighter does the sensible thing), with a potion first when you're badly hurt; in a
	            duel it makes your move (a patch-up when you're badly hurt, else your strike)
	  PULL OUT  leave the fight (GIVE UP in a duel)

	No ways of fighting to pick, no odds and no numbers. With friends, it says who it's waiting on
	(and GO NOW once you can go ahead). The end is the same card: the word, who, CONTINUE.

		local card = FightCard.open(ctx, layer, { onAct = fn(action, approach?), onGo = fn(), onClose = fn() }, "battle" | "duel")
		card:set(view)    -- Battle.view or Pvp.view, as the server sends it
		card:done(done)   -- the end: a battle's { outcome = "won" | "lost" | "fled", boss }, a duel's view
		card:close()
]]

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Format = require(script.Parent.Format)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local FightCard = {}
FightCard.__index = FightCard

local Z = 80

-- a bar with a label over it: whose Health, and how much is left
local function healthBar(parent: Instance, order: number, label: string, color: Color3): any
	local box = new("Frame", { Name = "Bar_" .. label, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = order, ZIndex = Z + 2, Parent = parent })
	local name = Kit.caps({ Name = "Who", Text = label, FontFace = F.display, TextSize = 12, TextColor3 = C.sub, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, 0, 0, 14), ZIndex = Z + 2, Parent = box })
	local track = new("Frame", { Name = "Track", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 14), ZIndex = Z + 2, Parent = box }, { Kit.round(), Kit.stroke(color, 1, 0.55) })
	local fill = new("Frame", { Name = "Fill", BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Z + 3, Parent = track }, { Kit.round() })
	return { name = name, fill = fill }
end

local function share(hp: any, max: any): number
	local h, m = tonumber(hp) or 0, tonumber(max) or 0
	if m <= 0 then
		return 0
	end
	return math.clamp(h / m, 0, 1)
end

function FightCard.open(ctx, layer: Instance, handlers: any, kind: string?)
	local self = setmetatable({}, FightCard)
	self.ctx = ctx
	self.handlers = handlers or {}
	self.kind = kind or "battle"
	local root = new("Frame", { Name = "FightCard", BackgroundColor3 = Color3.fromRGB(4, 6, 12), BackgroundTransparency = 0.2, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Z, Active = true, Parent = layer })
	self.root = root
	local card = new("Frame", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -32, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.panel,
		BorderSizePixel = 0,
		ZIndex = Z + 1,
		Parent = root,
	}, {
		new("UISizeConstraint", { MaxSize = Vector2.new(440, math.huge) }),
		Kit.corner(14),
		Kit.padding(18, 20, 18, 20),
		Kit.list(10),
		new("UIStroke", { Color = C.crimsonHi, Thickness = 2, Transparency = 0.25 }),
	})
	self.card = card
	self.stroke = card:FindFirstChildOfClass("UIStroke")
	self.kicker = Kit.caps({ Name = "Kicker", Text = if self.kind == "duel" then "Duel" else "Boss fight", FontFace = F.display, TextSize = 12, TextColor3 = C.crimsonHi, LayoutOrder = 1, ZIndex = Z + 2, Parent = card })
	self.title = Kit.text({ Name = "Title", Text = "", FontFace = F.title, TextSize = 24, TextColor3 = C.text, LayoutOrder = 2, ZIndex = Z + 2, Parent = card })
	self.sub = Kit.caps({ Name = "Sub", Text = "", FontFace = F.displayMed, TextSize = 12, TextColor3 = C.faint, LayoutOrder = 3, ZIndex = Z + 2, Parent = card })
	self.them = healthBar(card, 4, "Them", C.crimsonHi)
	self.you = healthBar(card, 5, "You", C.accent)
	self.line = Kit.text({ Name = "Line", Text = "", FontFace = F.uiMedium, TextSize = 15, TextColor3 = C.text:Lerp(C.sub, 0.3), LayoutOrder = 6, ZIndex = Z + 2, Parent = card })
	self.buttons = new("Frame", { Name = "Buttons", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 48), LayoutOrder = 7, ZIndex = Z + 2, Parent = card })
	local sc = new("UIScale", { Scale = 0.9, Parent = card })
	Kit.tween(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	return self
end

-- the two buttons (or one, or the wait)
function FightCard:setButtons(list: { any })
	for _, c in self.buttons:GetChildren() do
		c:Destroy()
	end
	local n = #list
	for i, b in list do
		local btn = Kit.button({
			name = b.name,
			text = b.text,
			style = b.style,
			size = UDim2.new(1 / n, if n > 1 then -5 else 0, 1, 0),
			position = UDim2.new((i - 1) / n, if i > 1 then 5 else 0, 0, 0),
			textSize = 18,
			enabled = b.enabled,
			zIndex = Z + 3,
			onClick = b.onClick,
		})
		btn.Parent = self.buttons
	end
end

function FightCard:act(action: string, approach: string?)
	if self.busy or self.ended then
		return
	end
	self.busy = true
	if self.handlers.onAct then
		self.handlers.onAct(action, approach)
	end
	self.busy = false
end

local function lastLine(log: any): string?
	if type(log) ~= "table" then
		return nil
	end
	for i = #log, math.max(1, #log - 4), -1 do
		local e = log[i]
		local text = if type(e) == "table" then e.text else e
		if type(text) == "string" and text ~= "" and not string.find(text, "^%*") then
			return text
		end
	end
	return nil
end

function FightCard:set(view)
	if not view or self.ended then
		return
	end
	self.view = view
	if self.kind == "duel" then
		self:setDuel(view)
	else
		self:setBattle(view)
	end
end

function FightCard:setBattle(view)
	local boss = view.boss or {}
	local me = nil
	for _, f in view.fighters or {} do
		if f.me then
			me = f
		end
	end
	self.kicker.Text = string.upper(if view.allies then "Boss fight  ·  with your party" else "Boss fight")
	self.title.Text = Format.escape(tostring(boss.name or "The boss"))
	local stage = view.stage
	local sub = tostring(boss.title or "")
	if stage and (stage.count or 1) > 1 then
		sub = string.format("Part %d of %d", stage.index or 1, stage.count) .. (if sub ~= "" then "  ·  " .. sub else "")
	end
	self.sub.Text = string.upper(sub)
	self.sub.Visible = sub ~= ""
	self.them.name.Text = string.upper(tostring(boss.name or "Them"))
	Kit.tween(self.them.fill, 0.35, { Size = UDim2.fromScale(share(boss.hp, boss.maxHp), 1) })
	self.you.name.Text = "YOU"
	if me then
		Kit.tween(self.you.fill, 0.35, { Size = UDim2.fromScale(share(me.hp, me.maxHp), 1) })
	end
	-- one line: where the fight has got to (a pause's own words), or the last thing that happened
	local cp = view.checkpoint
	local threat = view.threat
	local line = (cp and cp.text) or lastLine(view.log) or ""
	if cp and cp.reason == "start" and threat and threat.line then
		line = threat.line
	end
	self.line.Text = Format.escape(line)
	self.line.Visible = line ~= ""
	-- a potion first when you're badly hurt (it costs no time at a pause), then on
	if self.pushAfterPotion and view.options then
		self.pushAfterPotion = false
		self:act("push")
		return
	end
	local options = view.options
	if options then
		local has: { [string]: any } = {}
		for _, o in options do
			has[o.action] = o
		end
		local potion = has.recover
		local hurt = me and share(me.hp, me.maxHp) < 0.4
		self:setButtons({
			{ name = "Fight", text = if cp and cp.reason == "start" then "Fight" else "Fight on", style = "primary", onClick = function()
				if hurt and potion and potion.enabled ~= false and has.push then
					self.pushAfterPotion = true
					self:act("recover")
				elseif has.push then
					self:act("push")
				elseif has.strike then
					self:act("strike", has.strike.approach)
				end
			end },
			{ name = "PullOut", text = "Pull out", style = "danger", enabled = has.flee ~= nil, onClick = function()
				self:act("flee")
			end },
		})
	else
		local waitingOn = view.waitingOn or {}
		if #waitingOn > 0 then
			self.line.Text = Format.escape("Waiting for " .. table.concat(waitingOn, ", ") .. ".")
			self.line.Visible = true
		end
		if view.canGo then
			self:setButtons({ { name = "GoNow", text = "Go now", style = "secondary", onClick = function()
				if self.handlers.onGo then
					self.handlers.onGo()
				end
			end } })
		else
			self:setButtons({})
		end
	end
end

function FightCard:setDuel(view)
	local me, them = view.me or {}, view.them or {}
	self.kicker.Text = "DUEL"
	self.title.Text = Format.escape("You vs " .. tostring(them.name or "them"))
	self.sub.Text = if view.blood then "TO THE FIRST REAL HIT" else "A FRIENDLY DUEL"
	self.them.name.Text = string.upper(tostring(them.name or "Them"))
	self.you.name.Text = "YOU"
	Kit.tween(self.them.fill, 0.35, { Size = UDim2.fromScale(share(them.hp, them.start), 1) })
	Kit.tween(self.you.fill, 0.35, { Size = UDim2.fromScale(share(me.hp, me.start), 1) })
	local line = lastLine(view.log) or "Face off. Make your move."
	self.line.Text = Format.escape(line)
	if view.options and not view.done then
		local strike, heal = nil, nil
		for _, o in view.options do
			if o.action == "strike" and (strike == nil or (tonumber(o.odds) or 0) > (tonumber(strike.odds) or 0)) then
				strike = o
			elseif o.action == "recover" and o.enabled ~= false then
				heal = o
			end
		end
		local hurt = share(me.hp, me.start) < 0.35
		self:setButtons({
			{ name = "Fight", text = "Fight", style = "primary", onClick = function()
				if hurt and heal then
					self:act("recover")
				elseif strike then
					self:act("strike", strike.approach)
				else
					self:act("guard")
				end
			end },
			{ name = "GiveUp", text = "Give up", style = "danger", onClick = function()
				self:act("yield")
			end },
		})
	elseif not view.done then
		self.line.Text = Format.escape(if view.canGo then tostring(them.name or "They") .. " hasn't moved yet. You can go ahead." else "Waiting for " .. tostring(them.name or "them") .. ".")
		if view.canGo then
			self:setButtons({ { name = "GoNow", text = "Go now", style = "secondary", onClick = function()
				if self.handlers.onGo then
					self.handlers.onGo()
				end
			end } })
		else
			self:setButtons({})
		end
	end
end

-- the end, on the same card: the word, who, CONTINUE (it closes by itself after a while)
function FightCard:done(done)
	if not self.root then
		return
	end
	local won, word, sub
	if self.kind == "duel" then
		if done and done.me then
			self:setDuel(done)
		end
		won = done and done.won == true
		word = if done and done.abandoned then "DUEL OVER" elseif won then "YOU WON" else "YOU LOST"
		sub = if done and done.abandoned then "They left." elseif done and done.outcome == "yield" then "Someone gave up." else "Good fight."
	else
		local outcome = done and done.outcome or "lost"
		won = outcome == "won"
		word = if won then "BOSS DEFEATED" elseif outcome == "fled" then "YOU GOT OUT" else "DEFEATED"
		sub = tostring(done and done.boss or "")
		if won then
			Kit.tween(self.them.fill, 0.3, { Size = UDim2.fromScale(0, 1) })
		end
	end
	self.ended = true
	local color = if won then C.good elseif word == "YOU GOT OUT" or word == "DUEL OVER" then C.accentHi else C.crimsonHi
	if self.stroke then
		self.stroke.Color = color
	end
	self.kicker.Text = word
	self.kicker.TextColor3 = color
	self.kicker.TextSize = 22
	self.kicker.Size = UDim2.new(1, 0, 0, 26)
	self.line.Text = Format.escape(sub)
	self.line.Visible = sub ~= ""
	local closed = false
	self:setButtons({ { name = "Continue", text = "Continue", style = "primary", onClick = function()
		closed = true
	end } })
	local t = 0
	while not closed and t < 8 do
		local dt = task.wait(0.1)
		t += math.max(if type(dt) == "number" then dt else 0, 0.1)
	end
	self:close()
end

function FightCard:close()
	if self.root then
		self.root:Destroy()
		self.root = nil
		if self.handlers.onClose then
			self.handlers.onClose()
		end
	end
end

return FightCard
