--[[
	A BODY KEEPS ITS SHAPE AND ITS COLORS (BitLeveling, client), however many effects are on it at once.

	Every blow, curse, shield, elite, boss's moment and death lays a Highlight over a body, and every
	monster, boss, move and flash brings a light of its own. Each of them was fine alone; three Highlights
	and a dozen lights in one place made a white paper figure out of a monster (the owner: "a little too
	bright at times"). Nobody who makes an effect has to know about the others: what they write is held to
	these limits as they write it (client/LightGuard starts this).

	THE HIGHLIGHTS of a body
	  - a fill covers at most FILL of it: a pale one the least, a dark one (a shadow in the mist) all it likes
	  - a white fill is never pure white, and a bright outline is thin: OUTLINE
	  - only one bright fill at a time: the newest. Of the others the outline stays, fainter
	  - none is drawn through a wall

	THE LIGHTS. At every body near you, and at yourself, what reaches it is added up, Roblox's way: each
	light's brightness x (1 - how far of its range) squared.
	  - lights bodies carry (a monster's glow, a boss's, a weapon's): GLOW at most, all of them together
	  - flashes of moves and blows: FLASH at most
	What is over that is turned down in proportion, and up again when there is room. The lamps of a place
	are not touched: client/DungeonMood and Hunter/WorldMoods see to those.

		BodyLight.start()
		BodyLight.fill(color, transparency) -> transparency     what a fill of this color is held to
		BodyLight.share(points, lights, most) -> { number }     pure: how much of each light stays
		BodyLight.step()                                        one look (start does it by itself)
]]
local BodyLight = {}
BodyLight.said = false

BodyLight.FILL = { pale = 0.3, mid = 0.5 } -- (the most of a body a fill covers: a pale one, and one of a strong color)
BodyLight.OUTLINE = 0.3 -- (a bright outline is at least this see-through)
BodyLight.UNDER = 0.55 -- (the outline of a Highlight that isn't the newest)
BodyLight.WHITE = 0.86 -- (the brightest channel of a fill)
BodyLight.GLOW = 1.3
BodyLight.FLASH = 2.2
BodyLight.NEAR = 110 -- studs from the camera: who is looked at
BodyLight.POINTS = 14 -- bodies, the nearest first
BodyLight.LIGHTS = 90
BodyLight.EVERY = 1 / 20 -- seconds

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local BLACK = Color3.new(0, 0, 0)

local function luma(c: Color3): number
	return c.R * 0.2126 + c.G * 0.7152 + c.B * 0.0722
end

-- ── highlights ───────────────────────────────────────────────────────────────
function BodyLight.fill(color: Color3, clear: number): number
	local y = luma(color)
	if y < 0.14 then
		return clear -- (dark: it hides nothing that shines)
	end
	local k = math.clamp((y - 0.35) / 0.35, 0, 1)
	local most = BodyLight.FILL.mid + (BodyLight.FILL.pale - BodyLight.FILL.mid) * k
	return math.max(clear, 1 - most)
end

-- the body a Highlight is on (nil: a door, a chest, a picture on a screen)
local function bodyOf(h: Highlight): Model?
	local m = h.Adornee or h.Parent
	while m and m ~= Workspace do
		if m:IsA("Model") and (m:GetAttribute("Gait") ~= nil or m:GetAttribute("R6Look") ~= nil or m:GetAttribute("BossLook") ~= nil or m:FindFirstChildOfClass("Humanoid") ~= nil) then
			return m
		end
		m = m.Parent
	end
	return nil
end

local serial = 0
local on: { [Highlight]: any } = {} -- { n = the how-manieth, body, conns }
local busy = false

-- (e.fill, e.line: as whoever made it wants them; e.ownFill, e.ownLine: as they were set here. A value that
-- isn't ours was written since, and is the new wish: a fade goes on, and a curse's color comes back once the
-- flash over it is gone)
local function wish(h: Highlight, e: any)
	local f, l = h.FillTransparency, h.OutlineTransparency
	if e.ownFill == nil or math.abs(f - e.ownFill) > 1e-3 then
		e.fill, e.ownFill = f, nil
	end
	if e.ownLine == nil or math.abs(l - e.ownLine) > 1e-3 then
		e.line, e.ownLine = l, nil
	end
end
local function bright(h: Highlight, e: any): boolean
	return h.Enabled and e.fill < 0.985 and luma(h.FillColor) >= 0.14
end
local function hold(h: Highlight, e: any, newest: boolean)
	local c = h.FillColor
	local hi = math.max(c.R, c.G, c.B)
	if hi > BodyLight.WHITE + 0.01 and math.min(c.R, c.G, c.B) > 0.6 then
		c = c:Lerp(BLACK, 1 - BodyLight.WHITE / hi)
		h.FillColor = c
	end
	local clear, line = BodyLight.fill(c, e.fill), e.line
	if luma(h.OutlineColor) > 0.3 then
		line = math.max(line, BodyLight.OUTLINE)
	end
	if not newest then
		clear = if luma(c) < 0.14 then clear else 1
		line = math.max(line, BodyLight.UNDER)
	end
	if math.abs(clear - h.FillTransparency) > 1e-3 then
		h.FillTransparency = clear
		e.ownFill = h.FillTransparency
	end
	if math.abs(line - h.OutlineTransparency) > 1e-3 then
		h.OutlineTransparency = line
		e.ownLine = h.OutlineTransparency
	end
	if h.DepthMode ~= Enum.HighlightDepthMode.Occluded then
		h.DepthMode = Enum.HighlightDepthMode.Occluded
	end
end
-- the newest bright fill of a body, and the rest of its Highlights under it
local function settle(body: Model)
	local top, best = nil, -1
	local list = {}
	for h, e in on do
		if e.body == body and h.Parent then
			wish(h, e)
			table.insert(list, { h, e })
			if e.n > best and bright(h, e) then
				top, best = h, e.n
			end
		end
	end
	for _, x in list do
		hold(x[1], x[2], top == nil or x[1] == top)
	end
end
local function again(h: Highlight)
	if busy then
		return
	end
	busy = true
	local ok, why = pcall(function()
		local e = on[h]
		if not e then
			return
		end
		local was = e.body
		e.body = if h.Parent then bodyOf(h) else nil
		if was and was ~= e.body then
			settle(was) -- (gone: the one under it is seen again)
		end
		if e.body then
			settle(e.body)
		elseif not h:IsDescendantOf(Workspace) then
			on[h] = nil -- (if it is put back, it is met again)
			for _, c in e.conns do
				c:Disconnect()
			end
		end
	end)
	busy = false
	if not ok and not BodyLight.said then
		BodyLight.said = true
		warn("[BitLeveling] light: a body's glow isn't held: " .. tostring(why))
	end
end
function BodyLight.highlight(h: Highlight)
	if on[h] then
		return
	end
	serial += 1
	local conns = {}
	on[h] = { n = serial, conns = conns }
	pcall(function()
		for _, p in { "FillTransparency", "FillColor", "OutlineTransparency", "OutlineColor", "Adornee", "Enabled" } do
			table.insert(conns, h:GetPropertyChangedSignal(p):Connect(function()
				again(h)
			end))
		end
		table.insert(conns, h.AncestryChanged:Connect(function()
			again(h)
		end))
	end)
	again(h)
end

-- ── lights ───────────────────────────────────────────────────────────────────
-- points: { Vector3 }   lights: { { at, b = brightness, r = range } }   -> the share of each that stays
function BodyLight.share(points: { Vector3 }, lights: { any }, most: number): { number }
	local keep = table.create(#lights, 1)
	for _, p in points do
		local all = 0
		local felt = table.create(#lights, 0)
		for i, l in lights do
			local d = (l.at - p).Magnitude
			if d < l.r then
				local k = 1 - d / l.r
				felt[i] = l.b * k * k
				all += felt[i]
			end
		end
		if all > most then
			for i, f in felt do
				if f > 0.02 then
					keep[i] = math.min(keep[i], most / all)
				end
			end
		end
	end
	return keep
end

-- which lights are whose: "glow" (a body carries it), "flash" (an effect's), nil (the place's own)
local FX = { CombatFx = true, PlayerFx = true, WeaponFx = true, FxSprites = true, LifeSimFx = true, SkillFx = true, PlayFx = true, Shards = true, Echoes = true, FormLook = true }
local function kindOf(l: Instance): string?
	if l:GetAttribute("DungeonLamp") or l:GetAttribute("KeyLight") then
		return nil
	end
	local a = l.Parent
	while a and a ~= Workspace do
		if a:IsA("Model") and (a:GetAttribute("Gait") ~= nil or a:GetAttribute("R6Look") ~= nil or a:FindFirstChildOfClass("Humanoid") ~= nil) then
			return "glow"
		elseif a:IsA("Camera") or FX[a.Name] then
			return "flash"
		end
		a = a.Parent
	end
	return nil
end
local lamps: { [any]: any } = {} -- { kind, want = as its owner set it, own = as we set it }

local function spotOf(l: Instance): Vector3?
	local p = l.Parent
	if p and p:IsA("BasePart") then
		return p.Position
	elseif p and p:IsA("Attachment") then
		return p.WorldPosition
	end
	return nil
end
-- (called as its owner writes it, too: a flash is never a frame too bright)
local function write(l: any, e: any)
	local now = l.Brightness
	if e.own == nil or math.abs(now - e.own) > 1e-3 then
		e.want = now -- (its owner wrote since)
	end
	local to = e.want * e.keep
	if math.abs(to - now) > 0.01 then
		e.own = to
		l.Brightness = to
		e.own = l.Brightness
	end
end
local function lose(l: any, e: any)
	lamps[l] = nil
	if e.conn then
		e.conn:Disconnect()
	end
end

local bodies: { [Model]: boolean } = {}
local function add(d: Instance)
	if d:IsA("Highlight") then
		BodyLight.highlight(d :: Highlight)
	elseif d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") then
		lamps[d] = { fresh = true }
	elseif d:IsA("Humanoid") and d.Parent and d.Parent:IsA("Model") then
		bodies[d.Parent] = true
	end
end

function BodyLight.step()
	local cam = Workspace.CurrentCamera
	local eye = if cam then cam.CFrame.Position else nil
	if not eye then
		return
	end
	local near = {}
	for m in bodies do
		local root = m.Parent and m:IsDescendantOf(Workspace) and (m.PrimaryPart or m:FindFirstChild("HumanoidRootPart"))
		if root and root:IsA("BasePart") then
			local d = (root.Position - eye).Magnitude
			if d < BodyLight.NEAR then
				table.insert(near, { at = root.Position, d = d })
			end
		elseif not m:IsDescendantOf(Workspace) then
			bodies[m] = nil
		end
	end
	table.sort(near, function(a, b)
		return a.d < b.d
	end)
	local points = {}
	for i = 1, math.min(#near, BodyLight.POINTS) do
		points[i] = near[i].at
	end
	local lists = { glow = {}, flash = {} }
	local n = 0
	for l, e in lamps do
		if not l:IsDescendantOf(Workspace) then
			lose(l, e)
			continue
		end
		if e.fresh then
			e.fresh = nil
			e.kind, e.keep = kindOf(l), 1
			if e.kind then
				e.conn = l:GetPropertyChangedSignal("Brightness"):Connect(function()
					write(l, e)
				end)
			end
		end
		if e.kind == nil then
			lose(l, e) -- (the place's own: never looked at again)
			continue
		end
		if l.Enabled and n < BodyLight.LIGHTS then
			local at = spotOf(l)
			if at and (at - eye).Magnitude < BodyLight.NEAR + 30 then
				n += 1
				local b = l.Brightness
				if e.own ~= nil and math.abs(b - e.own) <= 1e-3 then
					b = e.want
				end
				table.insert(lists[e.kind], { at = at, b = b, r = l.Range, l = l, e = e })
			end
		end
	end
	for kind, list in lists do
		local keep = BodyLight.share(points, list, if kind == "glow" then BodyLight.GLOW else BodyLight.FLASH)
		for i, x in list do
			-- (down at once, up again slowly: nothing flickers)
			x.e.keep = if keep[i] < x.e.keep then keep[i] else math.min(keep[i], x.e.keep + 0.06)
			write(x.l, x.e)
		end
	end
end

local started = false
function BodyLight.start()
	if started then
		return
	end
	started = true
	for _, d in Workspace:GetDescendants() do
		add(d)
	end
	;(require(script.Parent:WaitForChild("Arrivals")) :: any).on({ "Highlight", "PointLight", "SpotLight", "SurfaceLight", "Humanoid" }, add)
	local last, failed = 0, false
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now - last < BodyLight.EVERY then
			return
		end
		last = now
		local ok, why = pcall(BodyLight.step)
		if not ok and not failed then
			failed = true
			warn("[BitLeveling] light: the bodies' light isn't held: " .. tostring(why))
		end
	end)
end
BodyLight.watch = add -- (tests)

return BodyLight
