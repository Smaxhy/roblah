--[[
	THE LINE AT THE TOP ON THE HOLLOW STEPPE (BitLeveling, client): which way you look, where the places lie, and where
	your job is. A thin line in the free strip over everything else at the top of the screen, nothing to press.

		Hud.show() Hud.hide()
		Hud.goal(at?, name?)                      the blue mark; nil takes it away
		Hud.step(eye, look, now, more?)           each picture; more: { { at, name, kind = "storm" } }
		Hud.use(o?)                               another land's line: o = { of = its Land.of, places = { { x, z, r, name } } };
		                                          nil: the steppe's own
		Hud.marks(eye, look, wide, goal, more?) -> list  pure: { { x, text, kind = "way" | "place" | "storm" | "goal", far, name? } }
		Hud.place(W) -> x, y, w                   where it lies on a screen this wide
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Land = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("SteppeLand")) :: any
local Theme = require(script.Parent:WaitForChild("UI"):WaitForChild("Theme")) :: any
local T = Theme.tint

local Hud = {}
Hud.SEES = 150 -- degrees across the whole line
Hud.TALL = 44
local V = Vector3.new

local other: any = nil
function Hud.use(o: any?)
	other = o
end
local function places(): { any }
	if other then
		return other.places
	end
	local out = {}
	for _, id in Land.ORDER do
		table.insert(out, Land.PLACES[id])
	end
	return out
end
local function of(at: Vector3): (number, number)
	local x, a, b = (if other then other.of else Land.of)(at)
	-- (the steppe says x, z, y; another land x, y, z)
	return x, if other then b else a
end

function Hud.place(W: number): (number, number, number)
	-- (Roblox's own buttons have the top left corner, the game's the right one)
	local w = math.clamp(W - 2 * (if W < 700 then 112 else 300), 150, 440)
	return math.floor((W - w) / 2), 6, w
end
local WAYS = { { "N", 0, 0, -1 }, { "E", 1, 1, 0 }, { "S", 0, 0, 1 }, { "W", 1, -1, 0 } }
function Hud.marks(eye: Vector3, look: Vector3, wide: number, goal: any?, more: { any }?): { any }
	local out = {}
	local a0 = math.atan2(look.X, -look.Z)
	local function off(dx: number, dz: number): number
		local a = math.atan2(dx, -dz) - a0
		a = (a + math.pi) % (2 * math.pi) - math.pi
		return math.deg(a) / Hud.SEES * wide
	end
	for _, w in WAYS do
		local x = off(w[3], w[4])
		if math.abs(x) < wide / 2 then
			table.insert(out, { x = x, text = w[1], kind = "way" })
		end
	end
	local ex, ez = of(eye)
	local best, bx = nil, 1e9
	for _, p in places() do
		local dx, dz = p.x - ex, p.z - ez
		local far = math.sqrt(dx * dx + dz * dz)
		if far > (p.r or 300) then
			local x = off(dx, dz)
			if math.abs(x) < wide / 2 - 6 then
				local m = { x = x, text = "", kind = "place", far = far, name = p.name }
				table.insert(out, m)
				-- (one name at a time: what you look at)
				if math.abs(x) < bx and math.abs(x) < wide * 0.17 then
					best, bx = m, math.abs(x)
				end
			end
		end
	end
	-- (what moves over the land stays on the line, wherever you look)
	for _, q in more or {} do
		local qx, qz = of(q.at)
		local dx, dz = qx - ex, qz - ez
		local x = math.clamp(off(dx, dz), -wide / 2 + 8, wide / 2 - 8)
		local m = { x = x, text = "", kind = q.kind or "storm", far = math.sqrt(dx * dx + dz * dz), name = q.name }
		table.insert(out, m)
		if not goal then
			best = m
		end
	end
	if goal then
		local gx, gz = of(goal.at)
		local dx, dz = gx - ex, gz - ez
		local far = math.sqrt(dx * dx + dz * dz)
		local x = math.clamp(off(dx, dz), -wide / 2 + 8, wide / 2 - 8)
		table.insert(out, { x = x, text = "", kind = "goal", far = far, name = goal.name, show = true })
	elseif best then
		best.show = true
	end
	return out
end

local g: any = nil
local goal: any = nil
local function new(class: string, props: any): any
	local i = Instance.new(class)
	for k, v in props do
		(i :: any)[k] = v
	end
	return i
end
local function words(name: string, font: any, size: number, color: Color3, parent: any): any
	return new("TextLabel", {
		Name = name, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(180, size + 4), FontFace = font, TextSize = size, Text = "", TextColor3 = color,
		TextStrokeColor3 = T.shade, TextStrokeTransparency = 0.45, Visible = false, Parent = parent,
	})
end
function Hud.show()
	if g then
		return
	end
	local ok = pcall(function()
		local gui = new("ScreenGui", { Name = "SteppeLine", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 4, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
		local f = new("Frame", { Name = "Line", BackgroundTransparency = 1, Size = UDim2.fromOffset(300, Hud.TALL), Parent = gui })
		local bar = new("Frame", { Name = "Bar", BorderSizePixel = 0, BackgroundColor3 = T.text, BackgroundTransparency = 0.25, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 21), Size = UDim2.new(1, 0, 0, 2), Parent = f })
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.22, 0.1), NumberSequenceKeypoint.new(0.78, 0.1), NumberSequenceKeypoint.new(1, 1) }), Parent = bar })
		new("Frame", { Name = "Here", BorderSizePixel = 0, BackgroundColor3 = T.text, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 17), Size = UDim2.fromOffset(2, 9), Parent = f })
		g = { gui = gui, f = f, ways = {}, dots = {}, name = words("Name", Theme.fonts.uiBold, 12, T.text, f), at = 0 }
		for _ = 1, 4 do
			table.insert(g.ways, words("Way", Theme.fonts.display, 14, T.sub, f))
		end
		for _ = 1, math.max(#Land.ORDER, 8) + 3 do
			local d = new("Frame", { Name = "Dot", BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 45, Size = UDim2.fromOffset(7, 7), BackgroundColor3 = T.silver, Visible = false, Parent = f })
			new("UIStroke", { Color = T.shade, Thickness = 1, Transparency = 0.4, Parent = d })
			table.insert(g.dots, d)
		end
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	end)
	if not ok and g then
		pcall(function()
			g.gui:Destroy()
		end)
		g = nil
	end
end
function Hud.hide()
	if g then
		g.gui:Destroy()
		g = nil
	end
end
function Hud.goal(at: Vector3?, name: string?)
	goal = if at then { at = at, name = name or "" } else nil
end
function Hud.now(): any
	return goal
end
-- is something else in that strip, or over the whole screen?
local function taken(): boolean
	local ok, yes = pcall(function()
		local UI = script.Parent:FindFirstChild("UI") :: any
		if (require(UI.Layers) :: any).up() then
			return true
		end
		local pop = g.gui.Parent and g.gui.Parent:FindFirstChild("ChestPop")
		for _, c in if pop then pop:GetChildren() else {} do
			if c:IsA("GuiObject") and c.Visible then
				return true
			end
		end
		local cam = Workspace.CurrentCamera
		return cam ~= nil and cam.CameraType == Enum.CameraType.Scriptable
	end)
	return ok and yes == true
end
function Hud.step(eye: Vector3, look: Vector3, now: number, more: { any }?)
	if not g then
		return
	end
	if now >= g.at then
		g.at = now + 0.25
		g.gui.Enabled = not taken()
		local W = (Workspace.CurrentCamera :: any).ViewportSize.X
		if W ~= g.W then
			g.W = W
			local x, y, w = Hud.place(W)
			g.w = w
			g.f.Position, g.f.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, Hud.TALL)
		end
	end
	if not g.gui.Enabled then
		return
	end
	local ways, dots = 0, 0
	local said = false
	for _, m in Hud.marks(eye, look, g.w, goal, more) do
		local x = g.w / 2 + m.x
		-- (what comes near the ends fades)
		local fade = math.clamp((math.abs(m.x) / (g.w / 2) - 0.72) / 0.28, 0, 1)
		if m.kind == "way" then
			ways += 1
			local l = g.ways[ways]
			l.Visible, l.Text, l.Position, l.TextTransparency, l.TextStrokeTransparency = true, m.text, UDim2.fromOffset(x, 1), fade, 0.45 + 0.55 * fade
		else
			dots += 1
			local d = g.dots[dots]
			local storm = m.kind == "storm"
			local big = m.kind == "goal" or storm
			d.Visible, d.Position = true, UDim2.fromOffset(x, 22)
			d.Size = UDim2.fromOffset(if big then 12 else 7, if big then 12 else 7)
			d.BackgroundColor3 = if storm then T.violet else if big then T.blue else T.silver
			d.BackgroundTransparency = if big then 0 else fade
			d.ZIndex = if big then 3 else 2
			if m.show then
				said = true
				local n = g.name
				n.Visible = true
				n.Text = string.format("%s  %d", m.name, math.floor(m.far / 10 + 0.5) * 10)
				n.TextColor3 = if big and not storm then T.blue else T.text
				n.Position = UDim2.fromOffset(math.clamp(x, 40, g.w - 40), 29)
			end
		end
	end
	for i = ways + 1, #g.ways do
		g.ways[i].Visible = false
	end
	for i = dots + 1, #g.dots do
		g.dots[i].Visible = false
	end
	if not said then
		g.name.Visible = false
	end
end
local _ = V
return Hud
