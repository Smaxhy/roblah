--[[
	LOOK AROUND (a card you play: Engine/Scenes "look", mounted by UI/PlayedCard). The card's own 3D
	picture, bigger and holding still, with a ring on each thing that can be looked at. Press one and
	it tells you something; what you found can open another choice. There isn't time for everything.

	The things stand in the picture (UI/ClueProps); where a ring goes is worked out from the picture's
	camera, so it sits on the thing at any width. Each ring is a button of its own: mouse, touch, a
	controller's pad and, at a computer, a number key.

	If a card has no picture to look round in, nothing is drawn here and the spots are choices like
	the others (Engine/Scenes sends them as choices too).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Format = require(script.Parent.Format)
local Emblem = require(script.Parent.Emblem)
local Keys = require(script.Parent.Keys)
local Props = require(script.Parent.HunterProps)
local ClueProps = require(script.Parent.ClueProps)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local PlayedLook = {}

-- where a point of the picture's world is on the picture, 0..1 across and down (nil behind you)
function PlayedLook.project(cf: CFrame, fov: number, aspect: number, p: Vector3): (number?, number?)
	local v = cf:PointToObjectSpace(p)
	local depth = -v.Z
	if depth <= 0.1 then
		return nil, nil
	end
	local h = 2 * depth * math.tan(math.rad(fov) / 2)
	return 0.5 + v.X / (h * aspect), 0.5 - v.Y / h
end

-- A picture you look round in is what you see yourself: you aren't in it, and it's taken from as
-- near as it can be with everything that's to be found still in it (a phone's picture is less wide).
function PlayedLook.view(floor: number, fov: number, aspect: number, widest: number, z: number): CFrame
	local need = (widest + 0.9) / (math.tan(math.rad(fov) / 2) * aspect)
	local eye = Vector3.new(0.3, floor + 3.5, z + math.clamp(need, 8.4, 13))
	return CFrame.lookAt(eye, Vector3.new(0, floor + 1.75, z))
end

local RING = 48 -- (a thumb's width; the thing itself shows inside it)

function PlayedLook.mount(ctx: any, o: any, pending: any, out: any)
	local play = pending.play
	local z = 3
	local color = o.color or C.accent
	-- ── what it tells you ──
	local box = new("Frame", { Name = "LookBox", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o.order, ZIndex = 2, Parent = o.body }, {
		Kit.corner(10), Kit.stroke(color, 1, 0.65), Kit.padding(10, 12, 10, 12), Kit.list(5), new("UISizeConstraint", { MinSize = Vector2.new(0, 66) }),
	})
	local top = new("Frame", { Name = "Top", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 1, ZIndex = z, Parent = box })
	local title = Kit.caps({ Name = "LookTitle", Text = "", Size = UDim2.new(1, -90, 1, 0), FontFace = F.display, TextSize = 14, TextColor3 = C.accentHi, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z, Parent = top })
	local eyes = new("Frame", { Name = "Eyes", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(86, 16), ZIndex = z, Parent = top }, { Kit.list(5, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center) })
	local words = Kit.text({ Name = "Line", Text = "", FontFace = F.serif, TextSize = 17, LineHeight = 1.15, TextColor3 = C.text, LayoutOrder = 2, ZIndex = z, Parent = box })
	local writing: any = nil
	local shown: string? = nil -- (the spot whose words stand here)
	local function tell(p: any, id: string?, typed: boolean)
		local pl = p.play
		local spot = nil
		for _, s in pl.spots do
			if s.id == id and s.say then
				spot = s
			end
		end
		shown = if spot then spot.id else nil
		title.Text = if spot then string.upper(Format.escape(spot.name)) else "LOOK AROUND"
		local text = if spot then spot.say else (pl.line or (if pl.most >= #pl.spots then "Press what you want to see up close." else "You have time to look at " .. (({ "one thing", "two things", "three things" })[pl.most] or "some of it") .. "."))
		if writing then
			writing.finish()
		end
		if typed and o.write then
			writing = o.write(words, text)
		else
			words.Text = Format.escape(text)
		end
		for _, d in eyes:GetChildren() do
			if d:IsA("GuiObject") then
				d:Destroy()
			end
		end
		for i = 1, pl.most do
			local on = i <= pl.left
			new("Frame", { Name = "Look", BackgroundColor3 = if on then color else C.stroke, BorderSizePixel = 0, Size = UDim2.fromOffset(if on then 14 else 7, 7), LayoutOrder = i, ZIndex = z, Parent = eyes }, { Kit.round() })
		end
	end
	tell(pending, play.last, false)

	-- ── the picture ──
	local banner: any = o.banner
	local vf: any = banner and banner:FindFirstChild("SceneArt")
	local cam: any = vf and vf:IsA("ViewportFrame") and vf.CurrentCamera
	local world: any = vf and vf:FindFirstChildOfClass("WorldModel")
	local spots: { any } = {}
	local pressing = false
	if cam and world then
		banner.Size = UDim2.new(1, 0, 0, if o.narrow then 204 elseif banner.Size.Y.Offset >= 160 then 244 else 190)
		local floor = tonumber(vf:GetAttribute("FloorY")) or 0
		if play.dark then
			-- (the lights are out: shapes, and what moonlight there is)
			vf.Ambient = vf.Ambient:Lerp(C.panelLo, 0.62)
			vf.LightColor = vf.LightColor:Lerp(Theme.tint.stroke, 0.7)
			local sky: any = banner:FindFirstChild("SceneSky")
			if sky then
				sky.BackgroundColor3 = Theme.tint.faint
			end
		end
		local b = Props.new(world, 7, { time = vf:GetAttribute("Time"), season = vf:GetAttribute("Season") })
		local layer = new("Frame", { Name = "Spots", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 1, Parent = banner })
		for i, s in play.spots do
			local at = s.at or { 0, 1 }
			local y = floor + (at[3] or 0)
			local high = if ClueProps.has(s.prop) then ClueProps.build(b, s.prop, at[1], y, at[2]) else 0
			table.insert(spots, { id = s.id, name = s.name, index = s.index, point = Vector3.new(at[1], y + high, at[2] + 0.3), i = i })
		end
		pcall(Props.finish, b)
		for _, s in spots do
			local btn: any = new("TextButton", { Name = "Spot", AutoButtonColor = false, Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(RING, RING), Position = UDim2.fromScale(0.5, 0.5), ZIndex = z + 2, Parent = layer })
			btn:SetAttribute("Label", s.name)
			btn:SetAttribute("Spot", s.id)
			Motion.attach(btn, { press = 0.94 })
			local ring = new("Frame", { Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BackgroundTransparency = 0.86, BorderSizePixel = 0, ZIndex = z + 2, Parent = btn }, { Kit.round() })
			local edge = Kit.stroke(Theme.tint.white, 2, 0.1)
			edge.Parent = ring
			-- (a ring that goes out from it, slowly: press here)
			local call = new("Frame", { Name = "Call", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = z + 2, Parent = btn }, { Kit.round() })
			local wave = Kit.stroke(color, 2, 0.35)
			wave.Parent = call
			local done = new("Frame", { Name = "Done", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.86, 0.14), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = color, BorderSizePixel = 0, Visible = false, ZIndex = z + 4, Parent = ring }, { Kit.round() })
			local tick = Emblem.make("misc.check", 14, Theme.tint.white, Theme.tint.white)
			tick.AnchorPoint = Vector2.new(0.5, 0.5)
			tick.Position = UDim2.fromScale(0.5, 0.5)
			tick.Parent = done
			Kit.raise(tick, z + 5)
			if Keys.shown() then
				s.cap = Keys.cap("", { Name = "KeyCap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.86, 0.14), Visible = false, ZIndex = z + 5, Parent = ring })
			end
			-- its name, under the ring (or over it, when the one beside it is close)
			local tag = new("TextLabel", { Name = "Tag", BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.15, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 4), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, Text = Format.escape(s.name), RichText = true, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.text, ZIndex = z + 2, Parent = btn }, { Kit.corner(5), Kit.padding(0, 6, 0, 6) })
			s.btn, s.ring, s.edge, s.call, s.done, s.tag = btn, ring, edge, call, done, tag
			-- (till it's looked at)
			s.loop = Motion.loop(call, 1 + s.i * 0.08, { Size = UDim2.fromScale(1.24, 1.24) }, Enum.EasingStyle.Sine)
			btn.Activated:Connect(function()
				if s.seen then
					-- (looked at already: it says it again, and that costs nothing)
					tell(o.now(), s.id, false)
					Motion.pop(ring, 1.1)
				elseif not s.over and not pressing then
					pressing = true
					Motion.sound("found")
					o.press(btn, { index = s.index, label = s.name, step = true, enabled = true, spot = s.id })
				end
			end)
		end
		-- where they are: again whenever the picture changes size
		local function place()
			local size = vf.AbsoluteSize
			local w = if size.X > 0 then size.X else (if o.narrow then 366 else 670)
			local h = if size.Y > 0 then size.Y else banner.Size.Y.Offset
			local widest, mid = 2, 0
			for _, s in spots do
				widest = math.max(widest, math.abs(s.point.X))
				mid += s.point.Z / #spots
			end
			cam.CFrame = PlayedLook.view(floor, cam.FieldOfView, w / h, widest, mid)
			local list = table.clone(spots)
			for _, s in list do
				local px, py = PlayedLook.project(cam.CFrame, cam.FieldOfView, w / h, s.point)
				-- (never off the picture's edge: a thumb has to reach it)
				s.x = math.clamp(px or 0.5, (RING / 2 + 6) / w, 1 - (RING / 2 + 6) / w)
				s.y = math.clamp(py or 0.5, (RING / 2 + 6) / h, 1 - (RING / 2 + 26) / h)
				s.btn.Position = UDim2.fromScale(s.x, s.y)
			end
			table.sort(list, function(a, b2)
				return a.x < b2.x
			end)
			local last, lastOver = nil, false
			for _, s in list do
				local wide = #s.name * 6.6 + 14
				local over = false
				if last then
					local gap = (s.x - last.x) * w
					local need = (wide + #last.name * 6.6 + 14) / 2 + 4
					over = gap < need and math.abs(s.y - last.y) * h < 26 and not lastOver and s.y * h > RING / 2 + 28
				end
				-- (and never over the edge of the picture)
				local shift = 0
				if s.x * w - wide / 2 < 4 then
					shift = 4 - (s.x * w - wide / 2)
				elseif s.x * w + wide / 2 > w - 4 then
					shift = (w - 4) - (s.x * w + wide / 2)
				end
				s.tag.AnchorPoint = Vector2.new(0.5, if over then 1 else 0)
				s.tag.Position = UDim2.new(0.5, shift, if over then 0 else 1, if over then -4 else 4)
				last, lastOver = s, over
			end
		end
		place()
		vf:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	end

	-- ── how far it has come ──
	local function mark(p: any)
		local pl = p.play
		for _, s in spots do
			local seen = false
			for _, x in pl.spots do
				if x.id == s.id then
					seen = x.seen == true
				end
			end
			s.seen = seen
			s.over = not seen and pl.left <= 0
			if (seen or s.over) and s.loop then
				s.loop.stop()
				s.loop = nil
			end
			s.done.Visible = seen
			s.call.Visible = not seen and not s.over
			if s.cap and (seen or s.over) then
				s.cap.Visible = false
			end
			s.ring.BackgroundTransparency = if s.over then 1 else 0.86
			s.edge.Color = if seen then color else Theme.tint.white
			s.edge.Transparency = if s.over then 0.72 else 0.1
			s.tag.TextTransparency = if s.over then 0.45 else 0
			s.tag.BackgroundTransparency = if s.over then 0.5 else 0.15
			s.btn:SetAttribute("Seen", seen)
			s.btn:SetAttribute("Disabled", if s.over then true else nil)
		end
	end
	mark(pending)

	function out.update(p: any)
		pressing = false
		mark(p)
		tell(p, p.play.last, true)
		for _, s in spots do
			if s.id == p.play.last then
				Motion.pop(s.ring, 1.2)
			end
		end
	end
	function out.said(_choice: any)
		pressing = true
	end
	function out.again()
		pressing = false
	end
	-- a spot with a ring in the picture isn't in the list of choices as well
	function out.skips(choice: any): boolean
		return choice.spot ~= nil and #spots > 0
	end
	-- (a computer: the rings have number keys too, after the choices' own)
	function out.keys(): { any }
		local list = {}
		-- (from left to right, as they stand)
		local row = table.clone(spots)
		table.sort(row, function(a, b)
			return a.point.X < b.point.X
		end)
		for _, s in row do
			if not s.seen and not s.over then
				table.insert(list, { btn = s.btn, press = function()
					if s.btn.Parent and not s.seen and not s.over and not pressing then
						pressing = true
						Motion.sound("found")
						o.press(s.btn, { index = s.index, label = s.name, step = true, enabled = true, spot = s.id })
					end
				end })
			end
		end
		return list
	end
	function out.stop()
		for _, s in spots do
			if s.loop then
				s.loop.stop()
				s.loop = nil
			end
		end
		if writing then
			writing.finish()
		end
	end
	local _ = shown, ReplicatedStorage, ctx
end

return PlayedLook
