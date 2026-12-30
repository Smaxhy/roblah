--[[
	MOUNTS: every beast and every ride in one window, bought with one press and under you at once (the
	owner: "a easier eay to buy them"). The rules are Hunter/Rides' and the server's (HunterLive/Stable).
		StableUI.open({ gui, call, toast, tab? })     tab: "beasts" | "rides"
		StableUI.close()
	It opens from MENU > Mounts, and by itself when you press the ride key (H) or the mount key (V) with
	nothing to ride yet. A card: the real model, its name, how fast it is, and one button: BUY, RIDE or
	GET OFF. What you can't have yet says why on the button. A Mage sees the rides only: Mages fly.
]]
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)

local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local StableUI = {}
StableUI.pics = 0 -- (how many models stand in it now: the checks)

local st: any = {}

local function rideModels(): any
	local ok, m = pcall(function()
		return require((script.Parent.Parent :: any):WaitForChild("RideModels", 5)) :: any
	end)
	if not ok then
		return nil
	end
	m.ready()
	return m
end

-- the model itself, three quarters on, filling its picture
local function stand(vp: ViewportFrame, design: string?): boolean
	local M = rideModels()
	local model = if M and design then M.build(design, CFrame.identity) else nil
	if not model then
		return false
	end
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
		end
	end
	local world = Instance.new("WorldModel")
	model.Parent = world
	world.Parent = vp
	M.wearIn(model)
	local lo, hi = Vector3.one * 1e4, Vector3.one * -1e4
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			local half = p.Size / 2
			local r = math.min(half.Magnitude, math.max(half.X, half.Y, half.Z))
			lo, hi = lo:Min(p.Position - Vector3.one * r * 0.8), hi:Max(p.Position + Vector3.one * r * 0.8)
		end
	end
	local mid, size = (lo + hi) / 2, hi - lo
	local cam = Instance.new("Camera")
	cam.FieldOfView = 26
	local far = math.max(size.Y * 1.12, (size.Z * 0.74 + size.X * 0.62) * 0.74) / 2 / math.tan(math.rad(13)) + size.X / 2
	cam.CFrame = CFrame.lookAt(mid + Vector3.new(-0.74, 0.26, -0.62).Unit * far, mid)
	cam.Parent = vp
	vp.CurrentCamera = cam
	StableUI.pics += 1
	return true
end

local function times(n: number): string
	return string.format("%.1fx", math.floor(n * 10 + 0.5) / 10)
end
local function says(row: any): string
	if row.kind == "beast" then
		return times(row.speed) .. " your speed" .. (if row.great then ", leaps onto roofs" else ", leaps far")
	end
	return times(row.speed) .. " your speed in the city"
end

local function act(row: any, op: string, loading: any)
	if st.busy then
		return
	end
	st.busy = true
	if loading then
		loading(true)
	end
	local ok, res = pcall(st.o.call, "hwStable", { op = op, id = row.id })
	st.busy = false
	if loading then
		pcall(loading, false)
	end
	res = if ok and type(res) == "table" then res else { ok = false, error = "No answer. Try again." }
	if res.toast or res.error then
		st.o.toast(res.toast or res.error, if res.ok then C.good else C.bad)
	end
	if not (st.w and st.w.frame.Parent) then
		return
	end
	if res.ok and res.riding then
		StableUI.close() -- (it stands under you: look at it)
	elseif res.stable then
		st.view = res.stable
		StableUI.paint()
	end
end

-- the one button of a card, for what it is now
local function button(slot: GuiObject, row: any, h: number)
	slot:ClearAllChildren()
	local z = slot.ZIndex + 1
	local o: any = { parent = slot, size = UDim2.new(1, 0, 0, h), zIndex = z, textSize = Theme.type.body }
	local b: any, _set: any, loading: any
	if row.mine then
		o.text, o.style = if row.on then "GET OFF" else "RIDE", if row.on then "secondary" else "primary"
		o.onClick = function()
			act(row, "call", loading)
		end
	elseif row.why then
		o.text, o.locked = if row.won then "NOT FOR SALE" else "BUY", row.why
	elseif not row.afford then
		o.text, o.locked = "BUY", "Needs " .. row.cost
	else
		-- (a phone's narrow card: "BUY, 24M")
		o.text, o.style = "BUY, " .. (if st.narrow and row.short then row.short else row.cost), "primary"
		o.onClick = function()
			act(row, "buy", loading)
		end
	end
	b, _set, loading = Kit.button(o)
	b.Name = "Go"
	b.Parent = slot
end

local function card(parent: Instance, row: any, i: number, size: Vector2, z: number): any
	local h = if (require(script.Parent:WaitForChild("Motion") :: any) :: any).touchOnly() then 44 else 36
	local f = new("Frame", { Name = "Mount_" .. row.id, BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.fromOffset(size.X, size.Y), LayoutOrder = i, ZIndex = z, Parent = parent }, { Kit.corner(8) })
	local line = Kit.stroke(C.stroke, 1, 0.2)
	line.Parent = f
	local tall = size.Y - h - 12 - 66
	local pic = new("Frame", { Name = "Picture", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, tall), ClipsDescendants = true, ZIndex = z, Parent = f }, { -- art: white under the gradient
		Kit.corner(8), new("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.panelLo, C.panel) }),
	})
	local vp = new("ViewportFrame", {
		Name = "View", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 1, Parent = pic,
		Ambient = Color3.fromRGB(168, 174, 194), LightColor = Color3.fromRGB(255, 250, 240), LightDirection = Vector3.new(0.5, -1, 0.7), -- art: daylight on the model
	})
	local tag = new("TextLabel", {
		Name = "Tag", BackgroundColor3 = C.shade, BackgroundTransparency = 0.25, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X,
		FontFace = F.title, TextSize = Theme.type.small, ZIndex = z + 3, Parent = pic,
	}, { Kit.corner(Theme.radius.tag), Kit.padding(0, 8, 0, 8) })
	new("TextLabel", { Name = "Title", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, tall + 6), Size = UDim2.new(1, -24, 0, 22), Text = row.name, FontFace = F.title, TextSize = Theme.type.head, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = f })
	local sub = new("TextLabel", { Name = "Says", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, tall + 28), Size = UDim2.new(1, -24, 0, 32), FontFace = F.uiMedium, TextSize = Theme.type.small, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, ZIndex = z + 1, Parent = f })
	local slot = new("Frame", { Name = "Act", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -10), Size = UDim2.new(1, -20, 0, h), ZIndex = z + 1, Parent = f })
	local me: any = { frame = f, view = vp }
	function me.set(r: any)
		sub.Text = says(r)
		tag.Visible = r.mine or r.gift ~= nil
		tag.Text = if r.on then "RIDING" elseif r.mine then "YOURS" elseif r.gift then "FREE AT LEVEL " .. r.gift else ""
		tag.TextColor3 = if r.mine then C.good else C.accentHi or C.accent
		line.Color = if r.on then C.accent else C.stroke
		button(slot, r, h)
	end
	me.set(row)
	return me
end

-- what is known now, onto the cards that are there (or all of them anew: another tab, another width)
function StableUI.paint(anew: boolean?)
	local w, view = st.w, st.view
	if not (w and view) then
		return
	end
	local rows = if st.tab == "rides" then view.rides else view.beasts
	if w.sub then
		st.narrow = Kit.sizeOf(w.body).X < 480
		w.sub.Text = "You have " .. tostring(view.purse or "") .. (if st.narrow then "." else ". What you buy is yours for this life.")
	end
	if st.cards and not anew then
		for _, r in rows do
			local c = st.cards[r.id]
			if c then
				c.set(r)
			end
		end
		return
	end
	w.clear()
	StableUI.pics = 0
	st.cards = {}
	local z = w.body.ZIndex + 1
	local gap = 10
	local function cell(wide: number): (number, Vector2)
		local n = math.max(1, math.floor((wide + gap) / (212 + gap)))
		if n == 1 and wide >= 300 then
			n = 2
		end
		return n, Vector2.new(math.floor((wide - gap * (n - 1)) / n), if wide < 480 then 226 else 246)
	end
	local n, size = cell(math.max(240, Kit.sizeOf(w.body).X - 34))
	local grid = new("Frame", { Name = "Mounts", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, math.ceil(#rows / n) * (size.Y + gap)), LayoutOrder = 1, ZIndex = z, Parent = w.body }, {
		new("UIGridLayout", { CellSize = UDim2.fromOffset(size.X, size.Y), CellPadding = UDim2.fromOffset(gap, gap), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	-- (the width it really gets: always filled from edge to edge)
	local function fill()
		local wide = grid.AbsoluteSize.X
		if wide < 200 then
			return
		end
		local k, s = cell(wide)
		local lay = grid:FindFirstChildOfClass("UIGridLayout")
		local want = UDim2.fromOffset(s.X, s.Y)
		if lay and lay.CellSize ~= want then
			lay.CellSize = want
			grid.Size = UDim2.new(1, 0, 0, math.ceil(#rows / k) * (s.Y + gap))
		end
	end
	grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(fill)
	task.defer(fill)
	for i, r in rows do
		st.cards[r.id] = card(grid, r, i, size, z)
	end
	-- (the models come after the words, two at a time: the window is up at once)
	local mine = st.cards
	task.spawn(function()
		for i, r in rows do
			local c = mine[r.id]
			if st.cards ~= mine or not (c and c.frame.Parent) then
				return
			end
			local ok, there = pcall(stand, c.view, r.design)
			if not (ok and there) then
				-- (no model: its sign, never an empty picture)
				local mark = (require(script.Parent:WaitForChild("Emblem") :: any) :: any).make("act.bike", 44, C.sub)
				mark.AnchorPoint, mark.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
				mark.Parent = c.view.Parent
				Kit.raise(mark, c.view.ZIndex + 1)
			end
			if i % 2 == 0 then
				task.wait()
			end
		end
	end)
end

function StableUI.close()
	if st.w then
		st.w.close()
	end
end

function StableUI.open(o: any)
	if st.w and st.w.frame.Parent then
		return
	end
	st = { o = o, tab = o.tab or "beasts" }
	local mine = st
	st.h = Kit.fetch({ parent = o.gui, name = "Stable", title = "Mounts", page = true, zIndex = 88 }, function(h: any)
		local ok, res = pcall(o.call, "hwStable", { op = "list" })
		if ok and type(res) == "table" and res.ok and res.stable then
			return res.stable
		end
		h.words = if ok and type(res) == "table" then res.error else nil
		return nil
	end, function(view: any)
		if st ~= mine then
			return
		end
		local w: any
		w = Kit.window({ parent = o.gui, name = "Stable", title = "Mounts", sub = " ", page = true, zIndex = 88, onClose = function()
			if st == mine then
				st = {}
			end
		end })
		if w.sub then
			w.sub.Visible = true
		end
		st.w, st.view = w, view
		if view.mage then
			st.tab = "rides" -- (Mages fly)
		else
			w.tabs({ { "beasts", "BEASTS" }, { "rides", "RIDES" } }, function(id)
				if st.tab ~= id then
					st.tab = id
					w.body.CanvasPosition = Vector2.zero
					StableUI.paint(true)
				end
			end, st.tab)
		end
		StableUI.paint(true)
		local was = Kit.sizeOf(w.body).X
		Kit.resized(o.gui, function()
			if st == mine and w.frame.Parent and math.abs(Kit.sizeOf(w.body).X - was) > 20 then
				was = Kit.sizeOf(w.body).X
				StableUI.paint(true)
			end
		end)
	end)
end

return StableUI
