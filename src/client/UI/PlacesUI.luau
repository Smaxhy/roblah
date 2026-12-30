--[[
	MY PLACES (BitLeveling): everything you own that has a door, and what you could own. One screen.
		the streets   the three lanes players build on, every lot a picture: yours lit with its tier, the
		              others with their price. What waits for you is listed first and has a dot
		one place     its picture and address, GO THERE, trouble, who is waiting, and four parts:
		              THIS YEAR (the one decision), PEOPLE, ON SHOW (set spots), BUILDING
		              (upgrade, rooms, another home, sell)
		AUCTION       the Association's grand auction: one relic a year, at its price
	In-game won only. The server does every check (server/HunterEstate: as..., pl...); this only asks.
		PlacesUI.open(gui, call, toast?, view?, at?)   at = { id, call? } | { buy = id, home = tier? }
		PlacesUI.close()      (the dot on HOME: life.estate.waiting)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local EstateKit = require(script.Parent:WaitForChild("EstateKit"))
local Emblem = require(script.Parent:WaitForChild("Emblem"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new
local cash = EstateKit.cash

local PlacesUI = {}
local open: Frame? = nil

local PlaceLook: any, HomeLook: any, Property: any = nil, nil, nil
local HomeThings: any, HomeTouches: any = nil, nil
pcall(function()
	local LS = ReplicatedStorage:WaitForChild("LifeSim", 5)
	PlaceLook = require(LS:WaitForChild("Hunter", 5):WaitForChild("PlaceLook", 5) :: any)
	HomeLook = require(LS:WaitForChild("Hunter", 5):WaitForChild("HomeLook", 5) :: any)
	HomeThings = require(LS:WaitForChild("Hunter", 5):WaitForChild("HomeThings", 5) :: any)
	HomeTouches = require(LS:WaitForChild("Hunter", 5):WaitForChild("HomeTouches", 5) :: any)
	Property = require(LS:WaitForChild("Games", 5):WaitForChild("BitLeveling", 5):WaitForChild("Property", 5) :: any)
end)

function PlacesUI.close()
	if open then
		open:Destroy()
		open = nil
	end
end
-- a building's picture: the one that stands in the street, seen from across it, as large as its frame
-- lets it be. `like` = the step it is drawn to the size of, so the steps of one place stand side by
-- side and each is bigger than the last. `wide` = its frame's width over its height
local DIR = Vector3.new(0.5, 0.24, 0.92).Unit
local FOV = 28
local function corners(model: Instance, into: { Vector3 }): (Vector3, Vector3)
	local lo, hi = Vector3.new(1, 1, 1) * 1e6, Vector3.new(1, 1, 1) * -1e6
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local cf, h = p.CFrame, p.Size / 2
			for _, x in { -h.X, h.X } do
				for _, y in { -h.Y, h.Y } do
					for _, z in { -h.Z, h.Z } do
						local v = cf:PointToWorldSpace(Vector3.new(x, y, z))
						lo, hi = lo:Min(v), hi:Max(v)
						table.insert(into, v)
					end
				end
			end
		end
	end
	return lo, hi
end
-- the camera that has all of these points in its frame, as near as it can stand
local function frame(points: { Vector3 }, mid: Vector3, wide: number): CFrame
	local right = Vector3.new(0, 1, 0):Cross(DIR).Unit
	local up = DIR:Cross(right)
	local tall = math.tan(math.rad(FOV / 2)) * 0.92
	local far = 1
	for turn = 1, 3 do
		far = 1
		for _, p in points do
			local v = p - mid
			far = math.max(far, v:Dot(DIR) + math.max(math.abs(v:Dot(right)) / (tall * wide), math.abs(v:Dot(up)) / tall))
		end
		if turn < 3 then
			-- (what is seen, not what is there, goes in the middle)
			local x0, x1, y0, y1 = 9, -9, 9, -9
			for _, p in points do
				local v = p - mid
				local deep = math.max(1, far - v:Dot(DIR))
				local x, y = v:Dot(right) / deep, v:Dot(up) / deep
				x0, x1, y0, y1 = math.min(x0, x), math.max(x1, x), math.min(y0, y), math.max(y1, y)
			end
			mid += right * ((x0 + x1) / 2 * far) + up * ((y0 + y1) / 2 * far)
		end
	end
	return CFrame.lookAt(mid + DIR * far, mid)
end
local function picture(parent: Instance, id: string, tier: number, detail: string, z: number, wide: number?, like: number?, more: any?): ViewportFrame?
	local house = HomeLook and HomeLook.SIZE[id]
	if not house and (not PlaceLook or not PlaceLook.HEIGHT[id]) then
		return nil
	end
	local vp = new("ViewportFrame", { Name = "Picture", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = Color3.fromRGB(128, 134, 150), LightColor = Color3.fromRGB(238, 230, 216), LightDirection = Vector3.new(-0.5, -1, -0.7), ZIndex = z, Parent = parent }) -- art: daylight on the model
	pcall(function()
		local from = if house then HomeLook else PlaceLook
		local set = from.outside(vp, CFrame.new(), id, tier, { detail = detail, name = "", works = false, finish = more and more.finish, look = more and more.look })
		local points: { Vector3 } = {}
		local lo, hi = corners(set.model, points)
		-- (it stands on a plinth of pavement, with a kerb)
		local wideX, wideZ = hi.X - lo.X + 7, hi.Z - lo.Z + 6
		for k, o in { { 0, Color3.fromRGB(150, 150, 146), "Pavement" }, { 1.6, Color3.fromRGB(96, 100, 108), "Kerb" } } do -- art: pavement, and its kerb
			local slab = Instance.new("Part")
			slab.Name = o[3] :: any
			slab.Anchored = true
			slab.Size = Vector3.new(wideX + (o[1] :: any), 0.8, wideZ + (o[1] :: any))
			slab.CFrame = CFrame.new((lo.X + hi.X) / 2, -0.4 - (k - 1) * 0.5, (lo.Z + hi.Z) / 2)
			slab.Color = o[2] :: any
			slab.Parent = vp
			corners(slab, points)
		end
		if like and like ~= tier then
			local top = from.outside(nil, CFrame.new(), id, like, { detail = "far", name = "", works = false }).model
			local a, b = corners(top, points)
			lo, hi = lo:Min(a), hi:Max(b)
			top:Destroy()
		end
		local cam = Instance.new("Camera")
		cam.FieldOfView = FOV
		cam.CFrame = frame(points, (lo + hi) / 2, wide or 2)
		cam.Parent = vp
		vp.CurrentCamera = cam
	end)
	return vp
end
PlacesUI.picture = picture
-- (a morning sky behind it)
local function sky(parent: any)
	parent.BackgroundColor3 = Color3.fromRGB(255, 255, 255) -- art: the gradient's own colours show
	parent.BackgroundTransparency = 0
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(70, 96, 138), Color3.fromRGB(176, 190, 204)), Parent = parent }) -- art: sky
end
PlacesUI.sky = sky

function PlacesUI.open(gui: ScreenGui, call: (string, any?) -> any, toast: ((string, Color3?) -> ())?, first: any?, at: any?)
	PlacesUI.close()
	local m = HunterUi.modal(gui, { name = "Places", title = "My places", maxSize = Vector2.new(980, 720), zIndex = 25, onClose = PlacesUI.close })
	open = m.frame
	local body = m.body
	local Z = 28
	local size = Kit.measure(gui, "AbsoluteSize", Vector2.new(1200, 800))
	local narrow = size.X > 1 and size.X < 700
	local low = false
	pcall(function()
		low = game:GetService("Players").LocalPlayer:GetAttribute("Graphics") == "low"
	end)

	local view: any = first
	local tab = "places"
	local chosen: string? = nil
	local part = "year" -- year | people | show | building
	local spot: number? = nil -- the set spot being filled
	local armed: string? = nil -- (selling asks twice)
	local peek: number? = nil -- (the step whose words are read)
	local working = false
	local render: () -> ()

	-- (pictures that were drawn once wait here: a page you come back to has them at once)
	local shelf: { [string]: ViewportFrame } = {}
	local queue: { any } = {}
	local drawing = false
	local function show(frame: Instance, id: string, tier: number, detail: string, z: number, wide: number, like: number?, more: any?)
		local key = table.concat({ id, tier, detail, like or 0, math.floor(wide * 10), more and more.finish or 0, more and more.look or "" } :: { any }, ":")
		if shelf[key] then
			(shelf[key] :: any).Parent = frame
			return
		end
		table.insert(queue, function()
			if frame.Parent and not shelf[key] then
				shelf[key] = picture(frame, id, tier, detail, z, wide, like, more) :: any
			end
		end)
		if drawing then
			return
		end
		drawing = true
		-- (one or two a frame: the page is there at once and never waits for its pictures)
		task.spawn(function()
			while #queue > 0 and open == m.frame do
				for _ = 1, math.min(if low then 1 else 2, #queue) do
					table.remove(queue, 1)()
				end
				task.wait()
			end
			table.clear(queue)
			drawing = false
		end)
	end
	local n = 0
	local function order(): number
		n += 1
		return n
	end
	local function clear()
		for _, vp in shelf do
			vp.Parent = nil
		end
		for _, ch in body:GetChildren() do
			if ch:IsA("GuiObject") then
				ch:Destroy()
			end
		end
		n = 0
	end
	local function act(action: string, payload: any): boolean
		if working then
			return false
		end
		working = true
		local ok, res = pcall(call, action, payload)
		working = false
		if not ok or type(res) ~= "table" then
			res = { ok = false, error = "That didn't go through. Try again." }
		end
		if res.assets then
			view = res.assets
		end
		if view and view.my then
			Kit.keep("places", view)
		end
		if (res.toast or res.error) and toast then
			toast(res.toast or res.error, if res.ok then C.good else C.crimsonHi)
		end
		if res.went then
			PlacesUI.close()
			return true
		end
		if open == m.frame then
			render()
		end
		return res.ok == true
	end
	local function note(text: string, color: Color3?)
		Kit.note(body, text, order(), color)
	end
	local function section(text: string, right: string?)
		Kit.section(body, text, order(), right)
	end
	local function row(o: any): GuiObject
		o.parent, o.order, o.zIndex = body, order(), Z
		return Kit.row(o)
	end
	-- a line of buttons that share the width
	local function buttons(items: { any })
		local f = new("Frame", { Name = "Buttons", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = order(), ZIndex = Z, Parent = body })
		for i, it in items do
			Kit.button({ name = it.name, text = it.text, style = it.style or "secondary", enabled = it.ok ~= false, plain = true, textSize = 14, sound = it.sound, zIndex = Z + 1, position = UDim2.new((i - 1) / #items, if i > 1 then 4 else 0, 0, 0), size = UDim2.new(1 / #items, if #items > 1 then -4 else 0, 1, 0), parent = f, onClick = it.onClick })
		end
	end
	local function assetRow(id: string): any
		for _, g in (view and view.groups) or {} do
			for _, r in g.rows do
				if r.id == id then
					return r
				end
			end
		end
		return nil
	end
	local function choose(id: string?, which: string?)
		chosen, part, spot, armed, peek = id, which or "year", nil, nil, nil
		render()
		pcall(function()
			body.CanvasPosition = Vector2.new()
		end)
	end
	local function wants(id: string): number
		local p = view and view.my and view.my.places[id]
		return if p then #p.calls + (if p.trouble then 1 else 0) else 0
	end

	-- ── the streets ──
	local TILE = if narrow then 156 else 186
	local across = math.min(size.X, 980) - 40
	local tileWide = (across / (if narrow then 2 else 3) - 8) / (TILE - 46)
	local function tile(host: Instance, id: string, i: number, columns: number)
		local r = assetRow(id)
		local home = view.my.places.home
		local house = HomeLook and HomeLook.TIER[id]
		local mine = if house then home.home == id else r ~= nil and r.tier > 0
		local tier = if house then (if mine then 1 + (home.rooms or 0) else 1) else math.max(1, r and r.tier or 1)
		local name, price = nil, 0
		if house then
			local h = view.my.homes[house]
			name, price = h and h.name or "A home", h and h.price or 0
		else
			local own = mine and view.my.places[id]
			name, price = own and own.name or r and r.name or id, r and r.next and r.next.price or 0
		end
		local real = if house then "home" else id
		local b = new("TextButton", { Name = "Lot_" .. id, Text = "", AutoButtonColor = false, BackgroundColor3 = if mine then C.panelHi else C.panelLo, BorderSizePixel = 0, Position = UDim2.new(((i - 1) % columns) / columns, 0, 0, math.floor((i - 1) / columns) * (TILE + 8)), Size = UDim2.new(1 / columns, -8, 0, TILE), ZIndex = Z, Parent = host }, { Kit.corner(8) })
		if mine then
			Kit.stroke(C.good, 1.5, 0.2).Parent = b
		end
		Motion.attach(b, { sound = "tick" })
		local pic = new("Frame", { Name = "Ground", BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, TILE - 46), ClipsDescendants = true, ZIndex = Z, Parent = b }, { Kit.corner(8) })
		sky(pic)
		show(pic, id, tier, if low then "far" else "lite", Z + 1, if columns == 1 then (across - 8) / (TILE - 46) else tileWide)
		new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, TILE - 42), Size = UDim2.new(1, -20, 0, 18), Text = name, FontFace = F.uiBold, TextSize = 13, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = Z + 2, Parent = b })
		local state = if mine then (if r and r.shut then "Shut this year" elseif r and r.tiers > 1 then string.format("Yours, step %d of %d", r.tier, r.tiers) else "Yours") else cash(price)
		new("TextLabel", { Name = "State", BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, TILE - 24), Size = UDim2.new(1, -20, 0, 16), Text = state, FontFace = F.uiMedium, TextSize = 12, TextColor3 = if mine then (if r and r.shut then C.crimsonHi else C.good) elseif (view.money or 0) >= price then C.money else C.faint, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = Z + 2, Parent = b })
		if mine and wants(real) > 0 then
			new("Frame", { Name = "Dot", BackgroundColor3 = C.accent, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(10, 10), ZIndex = Z + 3, Parent = b }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		end
		b.Activated:Connect(function()
			choose(real, if mine then "year" else "building")
			if house and not mine then
				armed = id
				render()
			end
		end)
	end
	local function streets()
		local my = view.my
		local waiting = {}
		for id in my.places do
			if wants(id) > 0 then
				table.insert(waiting, id)
			end
		end
		table.sort(waiting)
		if #waiting > 0 then
			section("Waiting for you")
			for _, id in waiting do
				local p = my.places[id]
				local bits = {}
				if p.trouble then
					table.insert(bits, p.trouble.what)
				end
				if #p.calls > 0 then
					table.insert(bits, if #p.calls == 1 then p.calls[1].who else #p.calls .. " people are waiting")
				end
				row({ name = "Wait_" .. id, icon = "misc.bell", title = p.name, sub = table.concat(bits, ". "), open = true, onClick = function()
					choose(id)
				end })
			end
		end
		if #(my.party or {}) > 0 then
			section("Your party")
			for _, p in my.party do
				row({ name = "Visit_" .. p.user, title = "Visit " .. p.name, sub = p.at, open = true, onClick = function()
					act("plVisit", { user = p.user })
				end })
			end
		end
		local home = my.places.home
		section("Home")
		local icon = Emblem.make("act.house", 24)
		row({ name = "Home", icon = icon, title = home.name, sub = home.address, value = if (home.rooms or 0) > 0 then home.rooms .. (if home.rooms == 1 then " room added" else " rooms added") else nil, open = true, onClick = function()
			choose("home")
		end })
		local columns = if narrow then 2 else 3
		-- (the court where you started first: its shop is the first thing anybody can own)
		local streets = {}
		for b, block in (Property and Property.BLOCKS) or {} do
			table.insert(streets, if (block :: any).court then 1 else #streets + 1, { b, block })
		end
		for _, q in streets do
			local b, block = q[1], q[2]
			local ids = {}
			for id, lot in Property.LOTS do
				if lot[1] == b then
					table.insert(ids, id)
				end
			end
			table.sort(ids, function(x, y)
				return Property.LOTS[x][2] < Property.LOTS[y][2]
			end)
			section(block.street, block.district)
			-- (one alone takes the whole row: beside it there was a hole)
			local n = if #ids == 1 then 1 else columns
			local host = new("Frame", { Name = "Lane_" .. b, BackgroundTransparency = 1, Size = UDim2.new(1, 8, 0, math.ceil(#ids / n) * (TILE + 8) - 8), LayoutOrder = order(), ZIndex = Z, Parent = body })
			for i, id in ids do
				tile(host, id, i, n)
			end
		end
		section("All together")
		if type(view.last) == "table" then
			note(string.format("Last year your places earned %s and cost %s to run.", cash(view.last.income), cash(view.last.upkeep)))
		end
		note(if #(view.effects or {}) > 0 then "They give you: " .. table.concat(view.effects, ", ") .. "." else "What you own works for you every year, and goes to your heir.")
		buttons({ { name = "Heal", text = "Heal now, " .. (if (view.heal or 0) > 0 then cash(view.heal) else "free"), onClick = function()
			act("asHeal", nil)
		end } })
	end

	-- ── one place ──
	-- the colours of the whole house: a wall, a floor, the wood and the cloth of each
	local function looks(at: string, home: string?)
		local columns = if narrow then 2 else 4
		local high = 66
		local grid = new("Frame", { Name = "Looks", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, math.ceil(#HomeTouches.LOOKS / columns) * (high + 8) - 8), LayoutOrder = order(), ZIndex = Z, Parent = body })
		for i, l in HomeTouches.LOOKS do
			local style = l.style or HomeThings.STYLE[HomeLook and home and HomeLook.TIER[home] or 0]
			local on = at == l.id
			local tile = new("TextButton", { Name = "Look_" .. l.id, Text = "", AutoButtonColor = false, BackgroundColor3 = if on then C.panelHi:Lerp(C.accent, 0.18) else C.panelHi, BorderSizePixel = 0, Position = UDim2.new((i - 1) % columns / columns, if (i - 1) % columns > 0 then 4 else 0, 0, math.floor((i - 1) / columns) * (high + 8)), Size = UDim2.new(1 / columns, -6, 0, high), ZIndex = Z, Parent = grid }, { Kit.corner(8) })
			if on then
				Kit.stroke(C.accent, 1.5, 0.1).Parent = tile
			end
			for k, key in { "wall", "floor", "wood", "cloth", "accent" } do
				new("Frame", { Name = "Swatch", BackgroundColor3 = style[key], BorderSizePixel = 0, Position = UDim2.new((k - 1) / 5, if k == 1 then 8 else 4, 0, 8), Size = UDim2.new(1 / 5, if k == 1 or k == 5 then -10 else -4, 0, 26), ZIndex = Z + 1, Parent = tile }, { Kit.corner(5) })
			end
			Kit.text({ Name = "LookName", Text = l.name, FontFace = F.uiMedium, TextSize = 13, TextColor3 = if on then C.accentHi else C.text, Position = UDim2.fromOffset(9, 41), ZIndex = Z + 1, Parent = tile })
			Motion.attach(tile, { sound = "tick" })
			tile.Activated:Connect(function()
				if not on then
					act("plLook", { look = l.id })
				end
			end)
		end
	end
	-- what every step of it looks like, side by side, yours marked. Press one to read what it gives
	local function steps(id: string, r: any)
		local list = r.steps
		local high = if size.Y < 520 or narrow then 118 else 168
		local at = peek or (if r.tier > 0 then r.tier else 1)
		local side = if narrow then 6 else 10
		local f = new("Frame", { Name = "Steps", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, high + 46), LayoutOrder = order(), ZIndex = Z, Parent = body })
		for i, x in list do
			local mine = i == r.tier
			local card = new("TextButton", { Name = "Step_" .. i, Text = "", AutoButtonColor = false, BackgroundColor3 = if i == at then C.panelHi else C.panelLo, BorderSizePixel = 0, Position = UDim2.new((i - 1) / #list, if i > 1 then 4 else 0, 0, 0), Size = UDim2.new(1 / #list, if i == 1 or i == #list then -4 else -8, 1, 0), ZIndex = Z, Parent = f }, { Kit.corner(8) })
			if mine or i == at then
				Kit.stroke(if mine then C.good else C.accent, if mine then 2 else 1.5, 0.1).Parent = card
			end
			local pic = new("Frame", { Name = "Ground", BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, high), ClipsDescendants = true, ZIndex = Z, Parent = card }, { Kit.corner(8) })
			sky(pic)
			show(pic, id, i, if low then "far" else "lite", Z + 1, (across / #list - 8) / high, #list)
			new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Position = UDim2.new(0, side, 0, high + 4), Size = UDim2.new(1, -side - 4, 0, 18), Text = if narrow then x.name else i .. ". " .. x.name, FontFace = F.uiBold, TextSize = 13, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = Z + 2, Parent = card })
			local state = if mine then "Yours now" elseif i < r.tier then "Built" else cash(x.price)
			new("TextLabel", { Name = "State", BackgroundTransparency = 1, Position = UDim2.new(0, side, 0, high + 22), Size = UDim2.new(1, -side - 4, 0, 16), Text = state, FontFace = F.uiMedium, TextSize = 12, TextColor3 = if i <= r.tier then C.good elseif (view.money or 0) >= x.price then C.money else C.faint, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = Z + 2, Parent = card })
			Motion.attach(card, { sound = "tick" })
			card.Activated:Connect(function()
				peek = i
				render()
			end)
		end
		if peek then
			note(list[at].name .. ": " .. list[at].gives, C.text)
		end
	end
	-- what a home does for your life, a line each. `other`: the same lines of another home, said under
	-- it after `word`, where the two differ
	local function living(list: { any }?, other: { any }?, word: string?)
		local there: { [string]: any } = {}
		for _, x in other or {} do
			there[x.id] = x
		end
		local columns = if narrow then 2 else 3
		local rows = math.ceil(#(list or {}) / columns)
		local f = new("Frame", { Name = "Gives", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, rows * 78 - 8), LayoutOrder = order(), ZIndex = Z, Parent = body })
		for i, x in list or {} do
			local y = there[x.id]
			local col = (i - 1) % columns
			local card = new("Frame", { Name = "Gives_" .. x.id, BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Position = UDim2.new(col / columns, if col > 0 then 4 else 0, 0, math.floor((i - 1) / columns) * 78), Size = UDim2.new(1 / columns, if col == 0 or col == columns - 1 then -4 else -8, 0, 70), ZIndex = Z, Parent = f }, { Kit.corner(8) })
			for k, line in { { x.what, F.uiMedium, 12, C.faint }, { x.now, F.uiBold, if narrow then 13 else 14, if x.none then C.faint else C.good }, { if y and y.now ~= x.now then (word or "") .. (if narrow then (string.gsub(y.now, " damage", "")) else y.now) else x.sub, F.ui, 12, C.sub } } do
				new("TextLabel", { Name = "Line_" .. k, BackgroundTransparency = 1, Position = UDim2.fromOffset(if narrow then 8 else 12, 6 + (k - 1) * 20), Size = UDim2.new(1, if narrow then -10 else -20, 0, 18), Text = line[1], FontFace = line[2], TextSize = line[3], TextColor3 = line[4], TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = Z + 1, Parent = card })
			end
		end
	end
	local function buildingPart(id: string, p: any, r: any)
		if id == "home" then
			section("What living here gives you")
			local up = p.next and p.next.home
			living(p.living, up and view.my.homes[up.tier] and view.my.homes[up.tier].living, if narrow then "Next: " else "Next home: ")
			section("Rooms you can add")
			-- (what your home can still get: a sign, what it gives, its price; the next one has the button)
			local function steps(kind: string, list: any, have: number, signs: { string }, gives: any, press: any)
				local cards = {}
				for i, x in list do
					local extra = gives and gives[i]
					local mine, next_ = i <= have, i == have + 1
					local can = (view.money or 0) >= x.price
					table.insert(cards, {
						id = i, icon = signs[i] or "act.house", tint = if mine then C.good elseif next_ then C.accent else nil, title = x.name, line = x.gives .. (if extra then " " .. extra else ""), dim = not mine and not next_,
						tag = if mine then { "Yours", C.good } else nil, facts = if mine then nil else { { cash(x.price), if can or not next_ then C.money else C.crimsonHi } },
						buttons = if next_ then { { press[1], press[2], "secondary", can, press[3] } } else nil,
					})
				end
				Kit.deals(body, order(), cards, { name = kind .. "s", prefix = kind .. "_" })
			end
			steps("Room", p.roomList, p.rooms or 0, { "act.book", "act.tool", "tab.light" }, nil, { "Add it", function()
				act("plRoom", nil)
			end, "AddRoom" })
			note("Your rooms move house with you.")
			section("How it is done up")
			steps("Finish", p.finishList or {}, p.finish or 0, { "act.pen", "act.leaf", "act.trophy", "act.star" }, p.finishGives, { "Do it up", function()
				act("plFinish", nil)
			end, "AddFinish" })
			if HomeTouches then
				section("Its colors", "free")
				looks(p.look or "own", p.home)
			end
			if p.next and p.next.home then
				section("The next home up", "you pay " .. cash(p.next.home.pay))
				note(p.next.home.name .. ". " .. p.next.home.adds, C.text)
			end
			section("Another home")
			for _, h in view.my.homes do
				if h.owned then
					Kit.status(row({ name = "House_" .. h.id, title = h.name, sub = h.address }), "You live here", "good")
				else
					local pay = h.price - (p.sellFor or 0)
					row({ name = "House_" .. h.id, title = h.name, sub = h.address .. ". " .. (h.adds or h.desc) .. " Room for " .. h.storage .. " more things, " .. cash(h.upkeep) .. " a year.", value = cash(h.price), valueColor = if (view.money or 0) >= pay then C.money else C.faint, open = true, onClick = function()
						armed = h.id
						render()
						pcall(function()
							body.CanvasPosition = Vector2.new()
						end)
					end })
				end
			end
			if p.sellFor then
				buttons({ { name = "Sell", text = if armed == "sell" then "Sure? Sell for " .. cash(p.sellFor) else "Sell my home", style = if armed == "sell" then "danger" else "ghost", onClick = function()
					if armed ~= "sell" then
						armed = "sell"
						render()
						return
					end
					armed = nil
					act("plSellHome", nil)
				end } })
			end
			return
		end
		if not r then
			return
		end
		if r.now then
			section("What it gives you", string.format("Tier %d of %d", r.tier, r.tiers))
			note(r.now.gives, if r.shut or r.idle then C.faint else C.good)
			note(string.format("It costs %s a year%s.", if (r.now.upkeep or 0) > 0 then cash(r.now.upkeep) else "nothing", if (r.now.income or 0) > 0 then " and earns about " .. cash(r.now.income) else ""))
		end
		local x = r.next
		if x then
			section(if r.tier > 0 then "The next step: " .. x.name else x.name, cash(x.price))
			note(x.gives, C.text)
			note(string.format("It costs %s a year%s.", if (x.upkeep or 0) > 0 then cash(x.upkeep) else "nothing", if (x.income or 0) > 0 then " and earns about " .. cash(x.income) else ""))
			if not x.ok then
				Kit.note(body, x.why or "Not now.", order(), C.crimsonHi).Name = "Why"
			end
			buttons({ { name = "Buy", text = (if r.tier > 0 then "Build it for " else "Buy it for ") .. cash(x.price), style = if r.tier > 0 then "secondary" else "primary", ok = x.ok == true, sound = "confirm", onClick = function()
				act("asBuy", { id = id })
			end } })
		elseif r.tier > 0 then
			note("It can't get any finer.")
		end
		if r.tier > 0 then
			if r.inherit then
				note("Your heir keeps it.")
			end
			buttons({ { name = "Sell", text = if armed == id then "Sure? Sell for " .. cash(r.sellFor) else "Sell it", style = if armed == id then "danger" else "ghost", onClick = function()
				if armed ~= id then
					armed = id
					render()
					return
				end
				armed = nil
				act("asSell", { id = id })
			end } })
		end
	end
	local function itemName(item: string): string
		for _, list in { view.my.decor, view.my.trophies, view.my.weapons } do
			for _, d in list do
				if d.id == item then
					return d.name
				end
			end
		end
		return "Something old"
	end
	local function showPart(id: string, p: any)
		if spot then
			local k = spot
			section("Spot " .. k)
			row({ name = "Item_none", title = "Leave it empty", selected = p.spots[k] == "", onClick = function()
				spot = nil
				act("plDecor", { id = id, spot = k, item = nil })
			end })
			local function put(item: any, sub: string?, value: string?, can: boolean)
				row({ name = "Item_" .. item.id, title = item.name, sub = sub, value = value, enabled = can, selected = p.spots[k] == item.id, onClick = function()
					spot = nil
					act("plDecor", { id = id, spot = k, item = item.id })
				end })
			end
			if #view.my.weapons > 0 then
				section("Your weapons, on a rack")
				for _, w in view.my.weapons do
					put(w, nil, nil, true)
				end
			end
			if #view.my.trophies > 0 then
				section("Your trophies")
				for _, t in view.my.trophies do
					put(t, nil, nil, true)
				end
			else
				note("Beat a Gate's boss and a trophy of it can stand here.")
			end
			section("Furniture")
			for _, d in view.my.decor do
				put(d, nil, if d.have then "Yours" else cash(d.price), d.have == true or (view.money or 0) >= d.price)
			end
			return
		end
		note("What stands here, for everyone who walks in. Pick a spot.")
		for k, item in p.spots do
			row({ name = "Spot_" .. k, title = if item ~= "" then itemName(item) else "Empty", sub = "Spot " .. k, open = true, onClick = function()
				spot = k
				render()
			end })
		end
	end
	local function peoplePart(id: string, p: any)
		if #p.staff > 0 then
			section("Who works here")
		end
		for _, s in p.staff do
			row({ name = "Staff", title = s.name, sub = if s.kin then "Family" .. (if s.since then ", since you were " .. s.since else "") else nil })
			if s.kin then
				buttons({ { name = "LetGo", text = "Let them do something else", style = "ghost", onClick = function()
					act("plHire", { id = id })
				end } })
			end
		end
		if id == "home" then
			note(if view.inside == "home" then "Your family lives its own life. Walk up to them: an hour together once a year brings you closer." else "Your family lives its own life. Come home and they are glad to see you.")
			local feast = p.party
			if feast then
				section("A party", cash(feast.cost))
				note("Once a year. Everybody who likes you comes, and likes you a little more.")
				if feast.why then
					note(feast.why, C.faint)
				end
				buttons({ { name = "Party", text = if view.inside == "home" then "Throw a party" else "Go home to throw it", ok = view.inside == "home" and feast.why == nil, onClick = function()
					act("plParty", nil)
				end } })
			end
			return
		end
		section("Your family")
		if #view.my.kin == 0 then
			note("Nobody in your family is old enough to work here. Everyone over 16 can.")
		end
		for _, k in view.my.kin do
			row({ name = "Kin_" .. k.kin, title = k.name, sub = k.at and k.at ~= id and "Works at " .. ((view.my.places[k.at] or {}).name or "another place") or "Less goes wrong with family here, and you grow closer.", onClick = function()
				act("plHire", { id = id, kin = k.kin })
			end })
		end
	end
	-- a house you could buy, on a page of its own: its street side, what it has, what you pay
	local function forSale(id: string)
		local h = view.my.homes[HomeLook.TIER[id]]
		local p = view.my.places.home
		buttons({ { name = "Back", text = "All places", style = "ghost", onClick = function()
			choose(nil)
		end }, { name = "Never", text = "My home", style = "ghost", onClick = function()
			choose("home", "building")
		end } })
		local pic = new("Frame", { Name = "Hero", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, if size.Y < 520 or narrow then 140 else 210), ClipsDescendants = true, LayoutOrder = order(), ZIndex = Z, Parent = body }, { Kit.corner(10) })
		sky(pic)
		show(pic, id, 1 + (p.rooms or 0), if low then "lite" else "full", Z + 1, across / (if size.Y < 520 or narrow then 140 else 210), nil, { finish = p.finish, look = p.look })
		Kit.text({ Name = "PlaceName", Text = h.name, FontFace = F.title, TextSize = 22, TextColor3 = C.text, LayoutOrder = order(), ZIndex = Z, Parent = body })
		note(h.address)
		note(h.adds or h.desc or "", C.text)
		note(string.format("It costs %s a year.", cash(h.upkeep)))
		local pay = h.price - (p.sellFor or 0)
		section("For sale", cash(h.price))
		note(if p.sellFor then string.format("%s is sold for %s, half of what it cost. You pay %s.", p.name, cash(p.sellFor), cash(pay)) else "You leave the rented room. The rooms you added come with you.")
		if (view.money or 0) < pay then
			note(string.format("You have %s.", cash(view.money or 0)), C.crimsonHi)
		end
		buttons({ { name = "MoveIn", text = "Buy it and move in", style = "primary", ok = (view.money or 0) >= pay, sound = "confirm", onClick = function()
			armed = nil
			act("plHome", { id = id })
		end } })
		section("What living there gives you")
		living(h.living, p.living, "Now: ")
	end
	local function one(id: string)
		if id == "home" and part == "building" and armed ~= nil and HomeLook and HomeLook.TIER[armed] and view.my.homes[HomeLook.TIER[armed]] then
			forSale(armed)
			return
		end
		local p = view.my.places[id]
		local r = assetRow(id)
		buttons({ { name = "Back", text = "All places", style = "ghost", onClick = function()
			if spot then
				spot = nil
				render()
			else
				choose(nil)
			end
		end } })
		local look = if id == "home" then p.home or "home_rooftop" else id
		if id ~= "home" and r and r.steps and #r.steps > 1 then
			steps(id, r)
		elseif look then
			local pic = new("Frame", { Name = "Hero", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, if size.Y < 520 or narrow then 140 else 210), ClipsDescendants = true, LayoutOrder = order(), ZIndex = Z, Parent = body }, { Kit.corner(10) })
			sky(pic)
			show(pic, look, if id == "home" then (if not p.home then 1 else 1 + (p.rooms or 0)) else math.max(1, r and r.tier or 1), if low then "lite" else "full", Z + 1, across / (if size.Y < 520 or narrow then 140 else 210), nil, if id == "home" and p then { finish = p.finish, look = p.look } else nil)
		end
		Kit.text({ Name = "PlaceName", Text = if p then p.name else r and (r.next and r.next.name or r.name) or "", FontFace = F.title, TextSize = 22, TextColor3 = C.text, LayoutOrder = order(), ZIndex = Z, Parent = body })
		note(if p then p.address else Property and Property.address(id) or "")
		note(if p then p.doing else r and r.line or "", C.text)
		if not p then
			buildingPart(id, nil, r)
			return
		end
		if r and r.shut then
			note("It is shut this year: the upkeep wasn't paid. It opens again the year you can pay it.", C.crimsonHi)
		elseif r and r.idle then
			note(r.idle, C.crimsonHi)
		end
		local here = view.inside == id
		if here and id == "home" then
			note(if p.slept then "You are home, and well rested: " .. (p.restWords or "your next Gate starts better") .. "." else "You are home. Sleep in your bed and your next Gate starts better.", C.good)
		elseif here then
			note("You are here.", C.good)
		else
			buttons({ { name = "GoThere", text = "Go there", style = "primary", onClick = function()
				act("plGo", { id = id })
			end } })
		end
		-- (what only this place does)
		if id == "private_gate" then
			buttons({ { name = "OpenGate", text = "Open my Gate", ok = view.walking == true, onClick = function()
				act("asGate", {})
			end }, { name = "Practice", text = "Open it to practice", ok = view.walking == true, onClick = function()
				act("asGate", { practice = true })
			end } })
		elseif id == "guards" then
			buttons({ { name = "CallGuards", text = if view.walking then "Call them to me" else "Walk the city to call them", ok = view.walking == true, onClick = function()
				act("asGuards", nil)
			end } })
		end
		if p.trouble then
			section("Something is wrong")
			row({ name = "Trouble", title = p.trouble.what, sub = "It earns a quarter less until it is put right." })
			buttons({ { name = "Fix", text = if here then p.fixes .. " yourself, free" else "Send someone, " .. cash(p.trouble.cost), onClick = function()
				act("plFix", { id = id })
			end } })
			if not here then
				note("Go there and you can do it yourself for free.")
			end
		end
		if #p.calls > 0 then
			section("Waiting for you")
			for _, c in p.calls do
				row({ name = "Call_" .. c.i, title = c.who, sub = c.ask })
				local function answer(key: string): any
					local x = c[key]
					return { name = "Answer_" .. c.i .. key, text = x.text .. "\n" .. (if here then x.here else x.away), onClick = function()
						if act("plAnswer", { id = id, call = c.i, pick = key }) and here and open == m.frame then
							PlacesUI.close() -- (now do it: the mark is over the first bit of work)
						end
					end }
				end
				buttons({ answer("a"), answer("b") })
			end
			note(if here then "Pick one, then do it: two bits of work, for the whole reward." else "You can send word from anywhere for half. Go there and do it yourself for all of it.")
		end
		Kit.segments({ parent = body, order = order(), zIndex = Z, at = part, items = { { "year", "This year" }, { "people", "People" }, { "show", "On show" }, { "building", "Building" } }, onPick = function(which: string)
			part, spot, armed = which, nil, nil
			render()
		end })
		if part == "year" then
			note("One decision, until you change it.")
			for _, x in p.plans do
				row({ name = "Plan_" .. x.key, title = x.name, sub = x.line, selected = x.key == p.plan, onClick = function()
					act("plPlan", { id = id, key = x.key })
				end })
			end
			if (p.good or 0) > 0 then
				note(string.format("Its good name: %d of %d. People you treat well talk about it.", p.good, p.goodMax), C.good)
			end
		elseif part == "people" then
			peoplePart(id, p)
		elseif part == "show" then
			showPart(id, p)
		else
			buildingPart(id, p, r)
		end
	end

	-- ── the auction ──
	-- (a relic's sign: what it helps with, UI/Emblem)
	local RELIC_ICON: { [string]: string } = { first_gate_crown = "act.trophy", kingmaker_seal = "act.medal", deep_heart = "act.heal", last_lantern = "act.star", skyglass_compass = "act.map", founders_ledger = "act.book", smith_king_hammer = "act.tool", sovereign_banner = "act.flag" }
	local function auction()
		note("One relic a year, and one piece of gear. No bidding: pay the price and it's yours.")
		local kid = (view.age or 0) < 18
		-- a lot as a card: its picture, what it does, its price, and why not when you can't
		local function lot(x: any, heading: string, relic: boolean, action: string, payload: any)
			section(heading, if relic then "Your family keeps it" else "Sold nowhere else")
			local gap = (tonumber(x.price) or 0) - (tonumber(view.money) or 0)
			local why = if x.owned or x.ok then nil elseif kid then "From age 18" elseif gap > 0 then "You need " .. cash(gap) .. " more" else nil
			Kit.deals(body, order(), { {
				id = x.id, title = x.name, line = x.gives, pic = 64, tint = C.money,
				gear = if relic then nil else x.id, icon = if relic then RELIC_ICON[x.id] or "act.star" else nil,
				facts = { if x.owned then { "YOURS", C.good } else { cash(x.price), C.money } }, state = why, stateColor = C.crimsonHi, ring = if x.owned then C.good else nil,
				buttons = if x.owned or why then nil else { { "Buy", function()
					act(action, payload)
				end, "primary", x.ok == true, "Hammer" } },
			} }, { name = "Lot", prefix = "Lot_", pic = 64, cols = 1 })
		end
		local a = view.auction
		if a then
			lot(a, "This year's relic", true, "asRelic", { id = a.id })
			if a.gear then
				lot(a.gear, "This year's gear", false, "asLot", nil)
			end
		end
		section("Your relics")
		if #(view.relics or {}) == 0 then
			Kit.empty(body, "The relics you buy go here. They stay in the family.", order(), if a and a.ok then { see = "Hammer" } else "gate", "record")
			return
		end
		local mine = {}
		for _, r in view.relics or {} do
			table.insert(mine, { id = r.id, title = r.name, line = r.gives, icon = RELIC_ICON[r.id] or "act.star", tint = C.money })
		end
		Kit.deals(body, order(), mine, { name = "Relics", prefix = "Relic_", pic = 44 })
	end

	render = function()
		if not view or not view.my then
			return -- (what is coming stands there)
		end
		clear()
		-- (nothing of your own yet: "0 million won in, 0 million won out" said nothing)
		m.sub.Text = if (view.income or 0) == 0 and (view.upkeep or 0) == 0 then string.format("You have %s. A place of your own pays you every year.", cash(view.money)) else string.format("You have %s. Each year: %s in, %s out.", cash(view.money), cash(view.income), cash(view.upkeep))
		if tab == "auction" then
			auction()
		elseif chosen then
			one(chosen)
		else
			streets()
		end
	end
	m.tab("places", "PLACES", function()
		tab = "places"
		choose(nil)
	end)
	m.tab("auction", "AUCTION", function()
		tab = "auction"
		render()
	end)
	m.setTab(tab)
	local function go(where: any)
		if type(where) ~= "table" then
			return
		end
		local id = where.buy or where.id
		if type(id) == "string" then
			local house = HomeLook and HomeLook.TIER[id]
			chosen = if house then "home" else id
			part = if where.buy then "building" else where.part or "year"
			armed = if where.buy and house then id else nil
		end
	end
	go(at)
	-- (UI/Kit ask: soft shapes while it comes, a line when it is slow, TRY AGAIN when it doesn't)
	local asking = Kit.ask({ parent = body, key = "places", shape = "cards", count = 6, go = false, closed = function()
		return open ~= m.frame
	end, ask = function(): (any, any)
		local res, why = Kit.good(call("asView", nil))
		local v = res and res.assets
		return if v and v.my then v else nil, why
	end, show = function(v)
		view = v
		render()
	end })
	if first and first.my then
		asking.set(first)
	else
		view = nil
		asking.go()
	end
	return {
		tab = function(id: string)
			tab = id
			m.setTab(id)
			render()
		end,
		choose = choose,
	}
end

return PlacesUI
