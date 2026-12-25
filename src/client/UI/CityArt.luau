--[[
	THE CITY, DRAWN (BitLeveling): the sky at dusk, blocks of houses with their windows lit, haze and the
	river, from frames alone. The title stands before it (UI/TitleArt) and so does your life (the life
	page, UI/Hud: CityArt.page). Nothing to download, and nothing moves by itself.

		local city = CityArt.new(frame, { w, h, horizon, colors?, seed?, clear? = { x, radius }, windows? })
		    city.sky()  city.row(color, lo, hi, wLo, wHi, z, windows)  city.band(y, h, color, z, most)
		    city.rng: the same seed draws the same city; clear: where the blocks stay low
		CityArt.box(name, color, size, pos, z, parent, alpha?), CityArt.make(class, props, parent?), CityArt.seq(...)

		local page = CityArt.page(parent)     the whole picture behind a page, filling `parent`
		    page.set({ age, rank?, dead? })   the light of that time of life, and once you have a rank the
		                                      first Gate far off over the river, in your rank's colour
		    page.frame, page.shown            (drawn again only when the light, the rank or the size changes)
]]

local CityArt = {}

local rgb = Color3.fromRGB
CityArt.DUSK = {
	top = rgb(12, 15, 36), high = rgb(30, 35, 78), low = rgb(78, 74, 128), glow = rgb(150, 116, 142), -- art: the sky at dusk
	far = rgb(58, 60, 112), mid = rgb(36, 40, 82), near = rgb(17, 20, 42), -- art: the city, far to near
	water = rgb(24, 28, 62), window = rgb(255, 214, 150), star = rgb(214, 224, 255), -- art: the river and its lights
}
-- (the light behind a life: a child's morning, a schoolchild's late afternoon, the dusk of a working
-- life, the last of the sun for the old. All of them dark enough for the words over them)
local LIGHT = {
	{ upTo = 11, colors = {
		top = rgb(26, 44, 84), high = rgb(52, 82, 126), low = rgb(118, 134, 166), glow = rgb(206, 170, 148), -- art: morning
		far = rgb(84, 108, 146), mid = rgb(50, 70, 106), near = rgb(24, 34, 56), water = rgb(38, 58, 92), -- art: morning
		window = rgb(255, 226, 176), star = rgb(214, 224, 255), day = true, -- art: morning
	} },
	{ upTo = 17, colors = {
		top = rgb(30, 28, 58), high = rgb(68, 54, 92), low = rgb(146, 96, 104), glow = rgb(222, 146, 98), -- art: late afternoon
		far = rgb(104, 76, 104), mid = rgb(62, 48, 78), near = rgb(28, 24, 44), water = rgb(52, 40, 66), -- art: late afternoon
		window = rgb(255, 208, 140), star = rgb(214, 224, 255), day = true, -- art: late afternoon
	} },
	{ upTo = 59, colors = CityArt.DUSK },
	{ upTo = math.huge, colors = {
		top = rgb(24, 18, 40), high = rgb(60, 34, 62), low = rgb(132, 70, 74), glow = rgb(214, 128, 84), -- art: the last of the sun
		far = rgb(90, 54, 78), mid = rgb(56, 36, 60), near = rgb(24, 17, 32), water = rgb(46, 28, 50), -- art: the last of the sun
		window = rgb(255, 200, 132), star = rgb(230, 214, 220), -- art: the last of the sun
	} },
}
local GREY = {
	top = rgb(14, 15, 19), high = rgb(30, 32, 38), low = rgb(66, 68, 76), glow = rgb(92, 92, 98), -- art: a life that is over
	far = rgb(56, 58, 66), mid = rgb(36, 38, 44), near = rgb(17, 18, 22), water = rgb(28, 30, 36), -- art: a life that is over
	window = rgb(150, 150, 150), star = rgb(190, 192, 198), -- art: a life that is over
}

function CityArt.make(cls: string, props: any, parent: Instance?): any
	local i = Instance.new(cls)
	for k, v in props do
		(i :: any)[k] = v
	end
	i.Parent = parent
	return i
end
local make = CityArt.make
function CityArt.box(name: string, color: Color3, size: UDim2, pos: UDim2, z: number, parent: Instance, alpha: number?): any
	return make("Frame", { Name = name, BackgroundColor3 = color, BackgroundTransparency = alpha or 0, BorderSizePixel = 0, Size = size, Position = pos, ZIndex = z }, parent)
end
local box = CityArt.box
function CityArt.seq(...: any): NumberSequence
	local keys = {}
	for _, k in { ... } do
		table.insert(keys, NumberSequenceKeypoint.new(k[1], k[2]))
	end
	return NumberSequence.new(keys)
end
local seq = CityArt.seq
local px = math.floor

function CityArt.new(frame: Instance, o: any): any
	local W, H, horizon, P = o.w, o.h, o.horizon, o.colors or CityArt.DUSK
	local rng = Random.new(o.seed or 29)
	local city: any = { rng = rng }
	local clear = o.clear
	local lit, most = 0, o.windows or 78

	function city.sky()
		local sky = box("Sky", Color3.new(1, 1, 1), UDim2.new(1, 0, 0, horizon), UDim2.new(), 1, frame)
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, P.top), ColorSequenceKeypoint.new(0.5, P.high), ColorSequenceKeypoint.new(0.84, P.low), ColorSequenceKeypoint.new(1, P.glow) }) }, sky)
		if P.day then
			return
		end
		for _ = 1, 26 do
			local s = rng:NextInteger(1, 2)
			box("Star", P.star, UDim2.fromOffset(s, s), UDim2.fromOffset(rng:NextInteger(0, px(W)), rng:NextInteger(0, px(horizon * 0.62))), 1, frame, rng:NextNumber(0.35, 0.8))
		end
	end

	function city.row(color: Color3, lo: number, hi: number, wLo: number, wHi: number, z: number, windows: number)
		local x = -px(W * 0.01)
		while x < W do
			local w = rng:NextInteger(px(H * wLo), px(H * wHi))
			local h = px(H * rng:NextNumber(lo, hi))
			-- (a clear view of what stands behind: the blocks before it are low)
			if clear and math.abs(x + w / 2 - clear[1]) < clear[2] then
				h = px(h * 0.52)
			end
			local b = box("Block", color, UDim2.fromOffset(w, h + 2), UDim2.fromOffset(x, horizon - h), z, frame)
			-- (a smaller box on the roof, a mast on the tall ones: not one row of teeth)
			if rng:NextNumber() < 0.55 and h > H * lo * 0.7 then
				local cw, ch = px(w * rng:NextNumber(0.3, 0.6)), px(H * rng:NextNumber(0.012, 0.035))
				local cx = px((w - cw) * rng:NextNumber())
				box("Crown", color, UDim2.fromOffset(cw, ch), UDim2.fromOffset(cx, -ch), z, b)
				if h > H * (lo + hi) / 2 and rng:NextNumber() < 0.6 then
					box("Mast", color, UDim2.fromOffset(2, ch * 2), UDim2.fromOffset(cx + px(cw / 2), -ch * 3), z, b)
				end
			end
			if windows > 0 and w > 16 and h > 24 then
				local cols, rows = math.max(1, px(w / 13)), math.max(1, px(h / 15))
				for _ = 1, windows do
					if lit < most then
						lit += 1
						box("Window", P.window, UDim2.fromOffset(4, 5), UDim2.fromOffset(5 + 13 * rng:NextInteger(0, cols - 1), 7 + 15 * rng:NextInteger(0, rows - 1)), z, b, rng:NextNumber(0.2, 0.6))
					end
				end
			end
			x += w + rng:NextInteger(0, px(H * 0.008))
		end
	end

	-- (haze lying between the rows, and on the water)
	function city.band(y: number, h: number, color: Color3, z: number, least: number)
		local b = box("Haze", color, UDim2.new(1, 0, 0, px(h)), UDim2.fromOffset(0, px(y)), z, frame)
		make("UIGradient", { Rotation = 90, Transparency = seq({ 0, 1 }, { 0.6, least }, { 1, 1 }) }, b)
	end
	return city
end

function CityArt.page(parent: any): any
	local page: any = { shown = nil }
	local frame = make("Frame", { Name = "City", BackgroundColor3 = CityArt.DUSK.top, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 2 }, parent)
	page.frame = frame
	local was = { age = 0 } :: any
	local function draw()
		local size = frame.AbsoluteSize
		local W, H = size.X, size.Y
		if W < 40 or H < 40 or not frame.Visible then
			return
		end
		local stage = 1
		while (was.age or 0) > LIGHT[stage].upTo do
			stage += 1
		end
		local key = table.concat({ px(W), px(H), if was.dead then "over" else stage, tostring(was.rank or 0) }, "/")
		if page.shown == key then
			return
		end
		page.shown = key
		frame:ClearAllChildren()
		local P = if was.dead then GREY else LIGHT[stage].colors
		frame.BackgroundColor3 = P.top
		local low = false
		pcall(function()
			low = (require((script.Parent :: any).Parent:FindFirstChild("Graphics")) :: any).applied == "low"
		end)
		-- (behind the person on the left of a wide page; behind the head of a tall one)
		local tall = H > W
		local horizon = px(H * (if tall then 0.3 else 0.56))
		local gx, gr = px(W * (if tall then 0.8 else 0.215)), px(math.min(W, H) * 0.11)
		local city = CityArt.new(frame, { w = W, h = H, horizon = horizon, colors = P, seed = 41, windows = if low then 0 else 54, clear = if was.rank then { gx, gr * 1.1 } else nil })
		city.sky()
		if was.rank and was.color then
			-- (the Gate, far off: one ring of light and the air lit round it)
			for i = 3, 1, -1 do
				local r = px(gr * (1 + i * 0.32))
				make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, box("Air", was.color, UDim2.fromOffset(r * 2, r * 2), UDim2.fromOffset(gx - r, horizon - gr - r), 2, frame, 0.93))
			end
			local gate = box("Gate", was.color:Lerp(P.near, 0.5), UDim2.fromOffset(gr * 2, gr * 2), UDim2.fromOffset(gx - gr, horizon - gr * 2), 2, frame, 0.25)
			make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, gate)
			make("UIStroke", { Color = was.color:Lerp(Color3.new(1, 1, 1), 0.45), Thickness = 2, Transparency = 0.15 }, gate)
			for i = 1, 3 do
				local s = 0.8 - i * 0.2
				local ring = make("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(s, s), BackgroundTransparency = 1, ZIndex = 2 }, gate)
				make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ring)
				make("UIStroke", { Color = was.color:Lerp(Color3.new(1, 1, 1), 0.3 + i * 0.2), Thickness = 1.5, Transparency = 0.35 }, ring)
			end
		end
		city.row(P.far, 0.1, 0.27, 0.05, 0.09, 3, 0)
		city.row(P.mid, 0.06, 0.18, 0.05, 0.1, 4, 2)
		city.band(horizon - H * 0.17, H * 0.22, P.glow, 4, 0.62)
		local river = box("River", Color3.new(1, 1, 1), UDim2.new(1, 0, 1, -horizon), UDim2.fromOffset(0, horizon), 5, frame)
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, P.low:Lerp(P.water, 0.55)), ColorSequenceKeypoint.new(0.5, P.water:Lerp(P.near, 0.5)), ColorSequenceKeypoint.new(1, P.near) }) }, river)
		if not low then
			city.row(P.near, 0.02, 0.07, 0.06, 0.13, 6, 1)
		end
		-- (the corners darker: the page's words are over it)
		local shade = box("Shade", P.near, UDim2.fromScale(1, 1), UDim2.new(), 7, frame)
		make("UIGradient", { Rotation = 90, Transparency = seq({ 0, 0.35 }, { 0.3, 0.85 }, { 0.7, 0.7 }, { 1, 0.2 }) }, shade)
	end
	function page.set(o: any)
		was = o
		draw()
	end
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(draw)
	frame:GetPropertyChangedSignal("Visible"):Connect(draw)
	return page
end

return CityArt
