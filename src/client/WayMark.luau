--[[
	THE WAY ON, inside a Gate (what it is: server/HunterLive/WayMark; when no foe is near and some are left: the nearest
	one). Two things, both in the world, so nothing on the screen is covered:
		on the floor     three thin arrowheads of light before your feet, running the way to go
		at the place     a small blue mark with its name and how far it is, seen through walls
	Neither is there in a fight, in a scene, or once you are nearly there.

		WayMark.step(dt, { root, way, foe, on })        every frame (client/HunterLive)
			root   your HumanoidRootPart
			way    { at = { x, y, z }, word }?          from the Gate's view
			foe    Vector3?                             the nearest foe, when none is close
			on     boolean                              nothing else has the screen
]]
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local UI = script.Parent:WaitForChild("UI")
local Theme = require(UI:WaitForChild("Theme")) :: any
local Kit = require(UI:WaitForChild("Kit")) :: any
local HudSlots = require(script.Parent:WaitForChild("HudSlots")) :: any

local WayMark = {}
WayMark.NEAR = 17 -- (this near you see it yourself)
WayMark.WAIT = 1.2 -- (a moment to look round first)
WayMark.HEADS = 3

local C, F, new = Theme.colors, Theme.fonts, Kit.new
local V3 = Vector3.new
local BOARD = Vector2.new(150, 46)
local st: any = { since = 0, a = 0, clock = 0 }
WayMark.st = st

local function build()
	local folder = Instance.new("Folder")
	folder.Name = "WayMark"
	st.heads = {}
	for i = 1, WayMark.HEADS do
		local pair = {}
		for side = -1, 1, 2 do
			local bar = Instance.new("Part")
			bar.Name = "WayBar"
			bar.Anchored, bar.CanCollide, bar.CanQuery, bar.CanTouch, bar.CastShadow = true, false, false, false, false
			bar.Size = V3(0.2, 0.06, 1.25)
			bar.Material = Enum.Material.Neon
			bar.Color = C.accentHi
			bar.Transparency = 1
			bar.Parent = folder
			-- (light on the floor, never a lit block: a Beam along it, which goes and fades with it)
			pcall(function()
				(require(script.Parent:WaitForChild("FxShipped")) :: any).wear(bar, false, "Z", true)
			end)
			pair[side] = bar
		end
		st.heads[i] = pair
	end
	local pin = Instance.new("Part")
	pin.Name = "WayPin"
	pin.Anchored, pin.CanCollide, pin.CanQuery, pin.CanTouch, pin.CastShadow = true, false, false, false, false
	pin.Size, pin.Transparency = V3(0.2, 0.2, 0.2), 1
	pin.Parent = folder
	local board = new("BillboardGui", { Name = "WayBoard", AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 400, Size = UDim2.fromOffset(BOARD.X, BOARD.Y), Adornee = pin, Enabled = false })
	new("Frame", { Name = "Gem", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(75, 9), Size = UDim2.fromOffset(11, 11), Rotation = 45, BackgroundColor3 = C.accent, BorderSizePixel = 0, Parent = board }, { Kit.stroke(Theme.tint.white, 1.5, 0) })
	st.word = new("TextLabel", { Name = "Word", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, 0, 0, 16), Text = "", FontFace = F.title, TextSize = 14, TextColor3 = Theme.tint.white, TextStrokeTransparency = 0.45, Parent = board })
	board.Parent = pin
	st.pin, st.board, st.folder = pin, board, folder
	folder.Parent = Workspace.CurrentCamera or Workspace
end

local function clear()
	if st.folder then
		st.folder:Destroy()
	end
	st.folder, st.heads, st.board, st.pin = nil, nil, nil, nil
	st.a, st.since, st.key, st.dx, st.dy = 0, 0, nil, nil, nil
end
WayMark.clear = clear

-- the boards over a cleared Gate's doors and its EXIT (server/HunterLive/DungeonWays): from afar they say what is what.
-- This near they would slide under the bars at the top of the screen, and the prompt says it by then
WayMark.CLOSE = 14
local function boards(here: Vector3?)
	for _, g in CollectionService:GetTagged("NearBoard") do
		local at = g.Parent
		if here and g:IsA("BillboardGui") and at and at:IsA("BasePart") then
			local p = at.Position
			local d = V3(p.X - here.X, 0, p.Z - here.Z).Magnitude
			g.Enabled = d > WayMark.CLOSE + (if g.Enabled then 0 else 1.5)
		end
	end
end

function WayMark.step(dt: number, o: any)
	st.clock += dt
	if st.clock - (st.boards or 0) > 0.1 then
		st.boards = st.clock
		pcall(boards, o.root and o.root.Position)
	end
	local at, word, key = nil, nil, nil
	if o.on and o.root then
		if o.way then
			local p = o.way.at
			at, word = V3(p[1], p[2], p[3]), o.way.word
			key = string.format("%d %d %s", p[1], p[3], tostring(word))
		elseif o.foe then
			at, key = o.foe, "foe"
		end
	end
	local here = o.root and o.root.CFrame.Position
	local far = 0
	if at then
		far = V3(at.X - here.X, 0, at.Z - here.Z).Magnitude
	end
	-- (a new place: a moment to look round before it speaks)
	if key ~= st.key then
		st.key, st.since = key, 0
	end
	st.since += dt
	local want = if at and far > WayMark.NEAR and st.since > WayMark.WAIT then 1 else 0
	st.a += math.clamp(want - st.a, -dt * 5, dt * 3)
	if st.a <= 0.01 then
		if st.folder and want == 0 then
			clear()
		end
		return
	end
	if not st.folder or not st.folder.Parent then
		build()
	end
	st.at = at or st.at
	at = st.at
	local dir = V3(at.X - here.X, 0, at.Z - here.Z)
	dir = if dir.Magnitude > 0.1 then dir.Unit else V3(0, 0, -1)
	local foot = here - V3(0, 2.88, 0)
	local turn = math.atan2(-dir.X, -dir.Z)
	for i, pair in st.heads do
		-- (light runs along them, from your feet out)
		local beat = (st.clock * 1.5 - i * 0.22) % 1
		local glow = math.max(0, 1 - beat * 1.6)
		local base = CFrame.new(foot + dir * (3.6 + i * 1.5)) * CFrame.Angles(0, turn, 0)
		for side, bar in pair do
			bar.CFrame = base * CFrame.new(side * 0.42, 0, 0) * CFrame.Angles(0, side * math.rad(42), 0)
			bar.Transparency = 1 - st.a * (0.28 + 0.6 * glow)
		end
	end
	st.pin.CFrame = CFrame.new(at + V3(0, 3, 0))
	st.board.Enabled = word ~= nil and st.a > 0.5
	if word then
		local text = string.format("%s  %d m", word, math.floor(far + 0.5))
		if st.word.Text ~= text then
			st.word.Text = text
		end
		-- (at the edge of the picture, or behind the plates in its corners, it steps aside: "NEXT HALL  39" was all
		-- there was, and "THE BOSS  191 m" ran through your MP)
		local ok, p, size = pcall(function()
			local cam = Workspace.CurrentCamera :: any
			return cam:WorldToViewportPoint(at + V3(0, 3, 0)), cam.ViewportSize
		end)
		if ok then
			local dx, dy = WayMark.push(p.X, p.Y, p.Z, size.X, size.Y)
			local k = if st.dx then math.min(1, dt * 12) else 1
			st.dx = (st.dx or 0) + (dx - (st.dx or 0)) * k
			st.dy = (st.dy or 0) + (dy - (st.dy or 0)) * k
			st.board.SizeOffset = Vector2.new(st.dx / BOARD.X, -st.dy / BOARD.Y)
		end
	end
end
-- (x, y: where the mark is, z: how far before the lens, W, H: the picture) -> how far it steps aside, right and down
WayMark.HALF, WayMark.TALL = 72, 24 -- (half of "NEXT HALL  120 m" and of the mark's height, and a bit)
WayMark.PLATES = { "self", "tracker", "party", "moves", "movesTop" } -- (client/HudSlots: the fight HUD's own places)
function WayMark.push(x: number, y: number, z: number, W: number, H: number): (number, number)
	if z <= 0 or x < 0 or x > W or y < 0 or y > H then
		return 0, 0 -- (not in the picture)
	end
	local half, tall = WayMark.HALF, WayMark.TALL
	local nx, ny = math.clamp(x, half, W - half), math.clamp(y, tall, H - tall)
	local places = HudSlots.reserved(W, H, true, UserInputService.TouchEnabled)
	for _, name in WayMark.PLATES do
		local r = places[name]
		if r and nx + half > r.x and nx - half < r.x + r.w and ny + tall > r.y and ny - tall < r.y + r.h then
			-- (to the side that is nearest and has room for it, or under it; what is at the bottom: over it)
			local left, right = r.x - half, r.x + r.w + half
			local down = if r.y > H / 2 then r.y - tall else r.y + r.h + tall
			local a = if left >= half then nx - left else math.huge
			local b = if right <= W - half then right - nx else math.huge
			-- (a phone upright: the plates share the whole top, so only under them)
			if W >= HudSlots.COMPACT_UNDER and math.min(a, b) < math.abs(down - ny) * 2 then
				nx = if a < b then left else right
			else
				ny = down
			end
		end
	end
	return math.floor(nx - x + 0.5), math.floor(ny - y + 0.5)
end

return WayMark
