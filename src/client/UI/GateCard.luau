--[[
	WHAT YOU GOT (BitLeveling, client): the one card you get outside a Gate, however you left it. The
	owner: "you still don't see what you get out of Gates". Money, crystals, every thing by its picture
	and name in its rank's colour, XP and your level; it stays until you press OK. The server counts it
	(server/HunterLive/ClearHaul.out, fx "gotOut"); client/Notices says when it may come up
	(Notices.hold) and brings it back if its screen goes away without an answer.

		GateCard.show(d)          d = { id, how, title, rank, seconds, kills, clear?, haul? }
		GateCard.read(id, haul)   the plate inside the Gate was read and closed with this on it: with
		                          nothing new since, there is nothing to say again outside
		GateCard.wasRead(id)      was it?
	If it can't be drawn, a plain card says the same in words.
]]
local Players = game:GetService("Players")

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Format = require(script.Parent.Format)
local Layers = require(script.Parent:WaitForChild("Layers")) :: any
local HaulCard = require(script.Parent.HaulCard)
local Notices = require(script.Parent.Parent:WaitForChild("Notices")) :: any
local Gains = require((game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim").Hunter.GateGains)
local C, F, T = Theme.colors, Theme.fonts, Theme.tint
local new = Kit.new

local GateCard = {}
local RANKS = { "E", "D", "C", "B", "A", "S" }
local HOW = {
	cleared = "Cleared", out = "You walked out", lost = "You fell, and lived", shut = "The Gate closed",
}
local readKey: { [any]: string } = {}
function GateCard.read(id: any, haul: any)
	if id ~= nil and haul then
		readKey[id] = Gains.key(haul)
	end
end
function GateCard.wasRead(id: any): boolean
	return id ~= nil and readKey[id] ~= nil
end

local function level(xp: number): number
	return (require((game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim").Hunter.Progression) :: any).levelOf(xp)
end
local function where(d: any): string
	local r = RANKS[tonumber(d.rank) or 0]
	local s = tonumber(d.seconds)
	return table.concat({
		HOW[d.how] or "Out of the Gate", (if r then r .. "-rank " else "") .. tostring(d.title or "Gate"),
		if s then string.format("%d:%02d", s // 60, s % 60) else "", if (tonumber(d.kills) or 0) > 0 then d.kills .. " kills" else nil,
	}, "  ·  ")
end
local function screen(): (any, number, number)
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local old = pg:FindFirstChild("GateCard")
	if old then
		old:Destroy()
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "GateCard"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 47 -- (over the walk and your life's own screens, under a scene)
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = pg
	local w, h = 0, 0
	pcall(function()
		w, h = gui.AbsoluteSize.X, gui.AbsoluteSize.Y
		if w < 50 then
			local cam = game:GetService("Workspace").CurrentCamera
			w, h = cam.ViewportSize.X, cam.ViewportSize.Y - 58
		end
	end)
	return gui, if w > 50 then w else 1280, if h > 50 then h else 662
end
local function handle(gui: any, frame: any): any
	return {
		frame = frame,
		alive = function(): boolean
			return frame.Parent ~= nil and gui.Parent ~= nil
		end,
		close = function()
			gui:Destroy()
		end,
	}
end

local function draw(d: any, done: () -> (), texts: { string }): any
	local gui, W, H = screen()
	local wide = W >= 700
	local scale = if wide then math.clamp(H / 760, 0.84, 1.2) else math.clamp(W / 390, 0.78, 1.08)
	local w, h = math.min(420, W / scale - 20), H / scale
	local short = h < 520
	local f = new("Frame", {
		Name = "Card", Active = true, BackgroundColor3 = C.panel, BackgroundTransparency = 0.04, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, if short then 0.5 else 0.46), Size = UDim2.fromOffset(w, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 20, Parent = gui,
	}, {
		Kit.corner(12), Kit.stroke(C.strokeHi, 1, 0.6), Kit.padding(if short then 10 else 14, 16, if short then 10 else 16, 16), Kit.list(if short then 6 else 9),
		new("UIScale", { Scale = scale }),
	})
	local function line(name: string, words: string, order: number, props: any?): any
		local p: any = {
			Name = name, Text = words, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = order, ZIndex = 21, Parent = f,
		}
		for k, v in props or {} do
			p[k] = v
		end
		return new("TextLabel", p)
	end
	line("Title", "WHAT YOU GOT", 1, { FontFace = F.title, TextSize = 22, TextColor3 = C.text })
	line("Where", where(d), 2)
	local haul = d.haul
	if not haul then
		line("None", "The Gate's list didn't come through. Everything you picked up is in your bag.", 3, { TextColor3 = C.text, TextSize = 14 })
	elseif Gains.none(haul) then
		line("None", Gains.nothing(haul), 3, { TextColor3 = C.text, TextSize = 14 })
	else
		-- (the grade was the plate's; here it's shown again only where there's room for it)
		local clear = if d.clear and not short then table.clone(d.clear) else { bonus = d.clear and d.clear.bonus, streak = d.clear and d.clear.streak }
		clear.haul = haul
		local card = HaulCard.make(f, clear, { wide = wide, z = 21, order = 3, most = 60, tall = if short then 82 else math.clamp(h - 420, 120, 270) })
		card:finish()
	end
	if texts and #texts > 0 then
		line("Words", table.concat(texts, "  ·  ", 1, math.min(3, #texts)), 4, { TextColor3 = T.gold, TextTruncate = Enum.TextTruncate.AtEnd })
	end
	local ok = new("TextButton", {
		Name = "Ok", Text = "OK", AutoButtonColor = true, BackgroundColor3 = C.accent, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, if short then 40 else 46), FontFace = F.title,
		TextSize = 17, TextColor3 = C.onAccent, LayoutOrder = 9, ZIndex = 21, Parent = f,
	}, { Kit.corner(8) })
	ok.Activated:Connect(done)
	Kit.reach(ok, if short then 40 else 46, done)
	Layers.open(f, { kind = "results", close = done, name = "GateCard" })
	return handle(gui, f)
end

-- the same in words: labels and a button, nothing that can fail
local function plain(d: any, done: () -> ()): any
	local gui = screen()
	local lines = Gains.lines(d.haul, Format.moneyShort, level)
	if Gains.none(d.haul) then
		lines = { Gains.nothing(d.haul) }
	end
	local box = Instance.new("TextButton")
	box.Name = "Card"
	box.AutoButtonColor = false
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.46)
	box.Size = UDim2.fromOffset(320, 96 + 20 * #lines)
	box.BackgroundColor3 = C.panel
	box.BorderSizePixel = 0
	box.TextColor3 = C.text
	box.TextSize = 14
	box.TextWrapped = true
	box.Text = "WHAT YOU GOT\n\n" .. table.concat(lines, "\n") .. "\n\nOK"
	box.Parent = gui
	box.Activated:Connect(done)
	pcall(Layers.open, box, { kind = "results", close = done, name = "GateCard" })
	return handle(gui, box)
end
GateCard.draw, GateCard.plain = draw, plain -- (a test breaks one to see the other)

function GateCard.show(d: any)
	if d.haul and d.id ~= nil and readKey[d.id] == Gains.key(d.haul) then
		readKey[d.id] = nil
		return
	end
	Notices.hold({
		key = "gate|" .. tostring(d.id), title = "WHAT YOU GOT", text = table.concat(Gains.lines(d.haul, Format.moneyShort), "  ·  "),
		-- (over the party's results, which are there again after it: yours first)
		window = function(): boolean
			local top = Layers.top()
			return top ~= nil and top.kind ~= "results"
		end,
		draw = function(done, texts)
			return GateCard.draw(d, done, texts)
		end,
		plain = function(done)
			return GateCard.plain(d, done)
		end,
	})
end

return GateCard
