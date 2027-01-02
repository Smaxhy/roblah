--[[
	A PICTURE FOR EVERY CHOICE (BitLeveling): the creator's and the wardrobe's options show the thing
	itself, a haircut on your head in your colour, a pair of eyes, a coat, a pair of boots, not only
	its name.

		LookPics.has(field) -> boolean                  this field's options have pictures
		LookPics.mount(slot, field, id, look)           its picture, in `slot`; look: () -> your look
		LookPics.changed()                              your colours changed: the pictures that show them
		                                                are taken again
		LookPics.hold()                                 the list is about to be made again: its pictures
		                                                are kept a moment, and go back into it
		LookPics.stats() -> { slots, pictures, waiting }

	HOW. Hunter/R6Rig builds the person with that one option, on a plain look with your skin, your hair
	or your colours (SHOT says which matter), only the limbs in the picture are kept, and a small
	ViewportFrame looks at them. It shows once every piece is there (client/FigureReady).

	WHAT IT COSTS. Only what is on the screen is made, one a frame, a few at a time (AT_ONCE); one well
	off the screen is let go. The figure on the stage comes first (attribute SmallPicture:
	Hunter/GarbClient). A still picture is drawn once, not every frame.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(script.Parent:WaitForChild("Theme"))
local FigureReady = require(script.Parent.Parent:WaitForChild("FigureReady")) :: any
local Kit = require(script.Parent:WaitForChild("Kit")) :: any
local Emblem = require(script.Parent:WaitForChild("Emblem")) :: any

local LookPics = {}
LookPics.AT_ONCE = 4 -- pictures being dressed at once
LookPics.FAR = 420 -- (pixels off the screen before one is let go)
LookPics.PATIENCE = 6 -- seconds before one shows with what it has
LookPics.broke = nil :: string? -- (why the pictures stopped, if they did)

local PERSON = { "skin", "figure", "eyes", "eyes2", "eyeShape", "brows", "hairDye" }
local HAIRED = { "skin", "figure", "eyes", "eyes2", "eyeShape", "brows", "hair", "hairDye", "hairTint", "hairDye2" }
local WEAR = { "skin", "figure", "eyes", "eyes2", "hair", "hairDye", "hairTint", "hairDye2" }
local TOP = { "skin", "figure", "topColor", "trim" }
local LEGS = { "skin", "figure", "bottomColor", "trim" }
local V3 = Vector3.new
-- keep: the limbs in the picture. at, dist, yaw (0: from the front; 180: from behind), pitch: the
-- camera; lite: the mid shape is enough, a mesh a limb; "low": only on the lowest graphics step (the feet stand at 0, the shoulders at 4, the head from 4 to 5.2). fit: as wide as the piece
local SHOT: { [string]: any } = {
	hair = { lite = "low", keep = { "Head" }, uses = { "skin", "figure", "eyes", "eyes2", "eyeShape", "brows", "hairDye", "hairTint", "hairDye2" }, yaw = 32, pitch = 6, fit = true },
	headwear = { lite = "low", keep = { "Head" }, uses = HAIRED, yaw = 28, pitch = 6, fit = true },
	extra = { lite = "low", keep = { "Head", "Torso" }, uses = WEAR, at = V3(0, 4.45, 0), dist = 4.2, yaw = 22, pitch = 2 },
	face = { keep = { "Head" }, uses = { "skin", "eyes", "eyes2", "hairDye", "eyeShape" }, at = V3(0, 4.55, 0), dist = 2.3, yaw = 0, pitch = 0, with = { hair = 0 } },
	readyFace = { keep = { "Head" }, uses = WEAR, at = V3(0, 4.55, 0), dist = 2.6, yaw = 0, pitch = 0 },
	nose = { keep = { "Head" }, uses = { "skin", "eyes", "eyes2", "hairDye", "eyeShape" }, at = V3(0, 4.52, 0), dist = 1.75, yaw = 14, pitch = 0, with = { hair = 0 } },
	beard = { keep = { "Head" }, uses = PERSON, at = V3(0, 4.4, 0), dist = 3.1, yaw = 16, pitch = 0 },
	marks = { keep = { "Head" }, uses = { "skin", "eyes", "eyes2", "hairDye", "eyeShape", "trim" }, at = V3(0, 4.52, 0), dist = 2.3, yaw = 0, pitch = 0, with = { hair = 0 } },
	eyeShape = { keep = { "Head" }, uses = { "skin", "eyes", "eyes2", "hairDye" }, at = V3(0, 4.62, 0), dist = 1.95, yaw = 0, pitch = 0, with = { hair = 0 } },
	brows = { keep = { "Head" }, uses = { "skin", "eyes", "eyes2", "hairDye", "eyeShape" }, at = V3(0, 4.74, 0), dist = 1.95, yaw = 0, pitch = 0, with = { hair = 0 } },
	mouth = { keep = { "Head" }, uses = { "skin", "eyes", "eyes2", "hairDye", "eyeShape" }, at = V3(0, 4.42, 0), dist = 2.05, yaw = 0, pitch = 0, with = { hair = 0 } },
	top = { lite = true, keep = { "Torso", "Left Arm", "Right Arm" }, uses = TOP, at = V3(0, 3.0, 0), dist = 7.2, yaw = 24, pitch = 6, with = { bottom = "slacks" } },
	bottom = { lite = true, keep = { "Torso", "Left Leg", "Right Leg" }, uses = LEGS, at = V3(0, 1.45, 0), dist = 7.4, yaw = 24, pitch = 4, with = { top = "tank" } },
	shoes = { keep = { "Left Leg", "Right Leg" }, uses = { "skin", "figure", "trim" }, at = V3(0, 0.62, -0.1), dist = 4.7, yaw = 36, pitch = 16, with = { bottom = "slacks", bottomColor = "steel" } },
	gloves = { keep = { "Right Arm" }, uses = { "skin", "figure", "trim" }, at = V3(1.6, 2.45, 0), dist = 3.7, yaw = 40, pitch = 8, with = { top = "tee", topColor = "steel" } },
	armor = { lite = true, keep = { "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }, uses = { "skin", "figure", "armorColor", "trim" }, at = V3(0, 2.35, 0), dist = 10, yaw = 24, pitch = 6, with = { top = "turtleneck", topColor = "charcoal", bottom = "slacks", shoes = "boots" } },
	back = { lite = true, keep = { "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }, uses = { "skin", "figure", "backColor", "trim" }, at = V3(0, 2.4, 0), dist = 10.5, yaw = 206, pitch = 6, with = { top = "turtleneck", topColor = "steel", bottom = "slacks" } },
	build = { lite = true, keep = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }, uses = HAIRED, at = V3(0, 2.75, 0), dist = 11.4, yaw = 0, pitch = 2, with = { top = "tee", topColor = "steel", bottom = "slacks" } },
	figure = { lite = true, keep = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }, uses = { "skin", "eyes", "eyes2", "hair", "hairDye", "hairTint", "hairDye2", "build" }, at = V3(0, 2.75, 0), dist = 11.4, yaw = 0, pitch = 2, with = { top = "tee", topColor = "steel", bottom = "slacks" } },
}
-- (a whole outfit, a rank's set "fighter:3:1" or a Monarch's "crown:<id>", as clothes are shown: the
-- chest and the arms. With the head and the legs a page of twelve was too much for a slow phone)
SHOT.set = {
	lite = true, keep = { "Torso", "Left Arm", "Right Arm" }, uses = TOP, at = V3(0, 3.0, 0), dist = 7.6, yaw = 24, pitch = 6, with = { bottom = "slacks" },
	apply = function(Looks: any, look: any, id: string): any
		local parts = string.split(id, ":")
		if parts[1] == "crown" then
			return Looks.crowned(look, parts[2])
		end
		local set = Looks.gearSet(parts[1], tonumber(parts[2]), tonumber(parts[3]))
		return if set then Looks.wearSet(look, set) else look
	end,
}
LookPics.SHOT = SHOT
function LookPics.has(field: string): boolean
	return SHOT[field] ~= nil
end

local mods: any = nil
local function hunter(): any
	if not mods then
		pcall(function()
			local h = (ReplicatedStorage:FindFirstChild("LifeSim") :: any).Hunter
			mods = { Looks = require(h:WaitForChild("Looks")), R6Rig = require(h:WaitForChild("R6Rig")), Garb = require(h:WaitForChild("Garb")) }
			mods.GarbClient = require(h:WaitForChild("GarbClient"))
		end)
	end
	return mods
end

-- (the lowest graphics step, client/Graphics: nobody is drawn in full there)
local function small(): boolean
	local G = hunter() and mods.Garb
	return G ~= nil and G.most ~= nil and G.most[1] <= 0
end

-- ── one picture ─────────────────────────────────────────────────────────────
-- the person with this one option on, cut down to the limbs in the picture
function LookPics.figure(field: string, id: any, look: any): Model?
	local M, shot = hunter(), SHOT[field]
	if not (M and shot) then
		return nil
	end
	local l: any = { top = "tee", topColor = "charcoal", bottom = "slacks", shoes = "sneakers" }
	for _, f in shot.uses do
		l[f] = look[f]
	end
	for f, v in shot.with or {} do
		l[f] = v
	end
	l = if shot.apply then shot.apply(M.Looks, l, id) else M.Looks.with(l, field, id)
	-- (a piece made for one haircut is shown on it)
	local o = if shot.apply then nil else M.Looks.find(M.Looks.listOf(field), id)
	if o and o.onHair then
		l.hair = o.onHair
	end
	local ok, model = pcall(M.R6Rig.build, l, { name = "Picture", npc = true, weapon = false, accessories = {}, headOnly = #shot.keep == 1 and shot.keep[1] == "Head" })
	if not ok or not model then
		return nil
	end
	-- (what hangs on a limb goes with it; the joints between limbs aren't followed)
	local want: { [string]: boolean } = {}
	for _, name in shot.keep do
		want[name] = true
	end
	local function limbOf(p: Instance): string?
		local at: Instance = p
		for _ = 1, 4 do
			if table.find(FigureReady.LIMBS, at.Name) then
				return at.Name
			end
			local nextOne: Instance? = nil
			for _, w in at:GetChildren() do
				if w:IsA("WeldConstraint") or w.ClassName == "Weld" then
					local a = (w :: any).Part0
					if a and a ~= at then
						nextOne = a
					end
				end
			end
			if not nextOne then
				return nil
			end
			at = nextOne
		end
		return nil
	end
	local out = {}
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") then
			if want[limbOf(d) or ""] then
				d.Anchored = true
			else
				table.insert(out, d)
			end
		elseif d:IsA("Humanoid") or d:IsA("LuaSourceContainer") then
			table.insert(out, d)
		end
	end
	for _, d in out do
		d:Destroy()
	end
	model:SetAttribute("SmallPicture", if shot.lite == true or (shot.lite and small()) then "lite" else "full")
	return model
end

local function camera(shot: any, model: Model): (CFrame, number)
	local fov = 28
	local at, dist = shot.at, shot.dist
	if shot.fit then
		-- (as near as the cut allows: a crop fills the picture, a mane to the knees is cut off below)
		local lo, hi, wide = 3.9, 5.2, 0.75
		for _, p in model:GetChildren() do
			if p:IsA("BasePart") then
				local c, s = p.CFrame.Position, p.Size / 2
				lo, hi = math.min(lo, c.Y - s.Y), math.max(hi, c.Y + s.Y)
				wide = math.max(wide, math.abs(c.X) + s.X, math.abs(c.Z) + s.Z)
			end
		end
		lo = math.max(lo, 2.5)
		local r = math.max((hi - lo) / 2, math.min(wide, 1.7))
		at = V3(0, (hi + lo) / 2, 0)
		dist = r / math.tan(math.rad(fov / 2)) + 0.75
	end
	local dir = (CFrame.Angles(0, math.rad(shot.yaw), 0) * CFrame.Angles(math.rad(-shot.pitch), 0, 0) * CFrame.new(0, 0, -1)).Position
	dir = V3(dir.X, math.sin(math.rad(shot.pitch)), dir.Z).Unit
	-- (written out: the tests' CFrame has no lookAt that turns)
	local right = V3(0, 1, 0):Cross(dir).Unit
	return CFrame.fromMatrix(at + dir * dist, right, dir:Cross(right), dir), fov
end

function LookPics.take(field: string, id: any, look: any): any
	local model = LookPics.figure(field, id, look)
	if not model then
		return nil
	end
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Picture"
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromScale(1, 1)
	vp.Active = false
	vp.ImageTransparency = 1
	vp.Ambient = Color3.fromRGB(150, 150, 164) -- art: soft daylight on the piece
	vp.LightColor = Color3.fromRGB(255, 246, 236) -- art: daylight on a picture
	vp.LightDirection = V3(0.45, -0.8, 0.75)
	local cf, fov = camera(SHOT[field], model)
	if SHOT[field].yaw > 90 then
		vp.LightDirection = V3(-0.45, -0.8, -0.75)
	end
	local cam = Instance.new("Camera")
	cam.CFrame, cam.FieldOfView = cf, fov
	cam.Parent = vp
	vp.CurrentCamera = cam
	model.Parent = vp
	return { frame = vp, model = model, born = os.clock(), shown = false }
end

-- ── the slots, and what is in them ──────────────────────────────────────────
type Slot = { slot: GuiObject, field: string, id: any, look: () -> any, key: string, pic: any, failed: boolean? }
local slots: { Slot } = {}
local spare: { [string]: any } = {}
local spareAt = 0
local running = false

local function keyOf(field: string, id: any, look: any): string
	local t = { field, tostring(id) }
	for _, f in SHOT[field].uses do
		if f ~= field then
			table.insert(t, tostring(look[f]))
		end
	end
	return table.concat(t, "|")
end
local function drop(pic: any)
	if pic then
		pcall(function()
			pic.frame:Destroy()
		end)
	end
end
function LookPics.onScreen(f: GuiObject, margin: number): boolean
	local a, s = Kit.measure(f, "AbsolutePosition"), Kit.measure(f, "AbsoluteSize", Vector2.new(60, 60))
	if s.X <= 2 then
		return false
	end
	local at = f:FindFirstAncestorWhichIsA("ScrollingFrame")
	while at do
		local p, z = Kit.measure(at, "AbsolutePosition"), Kit.measure(at, "AbsoluteSize", Vector2.new(60, 600))
		if a.Y > p.Y + z.Y + margin or a.Y + s.Y < p.Y - margin then
			return false
		end
		at = at:FindFirstAncestorWhichIsA("ScrollingFrame")
	end
	return true
end
local function put(e: Slot, pic: any)
	e.pic = pic
	pic.frame.ZIndex = e.slot.ZIndex + 1
	pic.frame.Parent = e.slot
end

-- (said once: a list with no pictures must have a reason in the Output)
function LookPics.say(why: any)
	if not LookPics.broke then
		LookPics.broke = tostring(why)
		warn("[BitLeveling] an option picture failed: " .. LookPics.broke)
	end
end

-- one look over the slots -> is anything left to do soon?
function LookPics.step(): boolean
	local coming, built = 0, false
	for i = #slots, 1, -1 do
		local e = slots[i]
		if e.slot.Parent == nil then
			drop(e.pic)
			table.remove(slots, i)
		elseif e.pic then
			if not e.pic.shown then
				if FigureReady.ready(e.pic.model) or os.clock() - e.pic.born > LookPics.PATIENCE then
					e.pic.shown = true
					e.pic.frame.ImageTransparency = 0
				else
					coming += 1
				end
			end
			if not LookPics.onScreen(e.slot, LookPics.FAR) then
				drop(e.pic)
				e.pic = nil
			end
		end
	end
	if spareAt > 0 and os.clock() - spareAt > 1 then
		spareAt = 0
		for _, pic in spare do
			drop(pic)
		end
		table.clear(spare)
	end
	-- (the figure on the stage first: each of these costs a frame, and it waits for its new piece)
	local G = hunter() and mods.GarbClient
	local stage = G ~= nil and G.rushing ~= nil and G.rushing()
	if coming < LookPics.AT_ONCE and not stage then
		for _, e in slots do
			if not e.pic and not e.failed and LookPics.onScreen(e.slot, 40) then
				-- (one that errors is given up like one that can't be drawn: it's never tried again and
				-- again, and never keeps the ones after it waiting)
				local fine, pic = pcall(function()
					return LookPics.take(e.field, e.id, e.look())
				end)
				if not fine then
					LookPics.say(pic)
					pic = nil
				end
				if pic then
					put(e, pic)
				else
					-- (can't be drawn here: a plain mark; the name under it and the press are the tile's own)
					e.failed = true
					pcall(function()
						local mark = Emblem.make("tab.you", 30, Theme.colors.panelLo)
						mark.Name = "NoPicture"
						mark.AnchorPoint, mark.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
						mark.Parent = e.slot
						Kit.raise(mark, e.slot.ZIndex + 1)
					end)
				end
				built = true
				break
			end
		end
	end
	return built or coming > 0 or stage
end

local function run()
	if running then
		return
	end
	running = true
	task.spawn(function()
		while #slots > 0 or next(spare) do
			local ok, soon = pcall(LookPics.step)
			if not ok then
				LookPics.say(soon)
			end
			if ok and soon then
				-- (a small device: a breath between two, so the list still scrolls smoothly)
				task.wait(if small() then 0.06 else nil)
			else
				task.wait(0.15)
			end
		end
		running = false
	end)
end

function LookPics.mount(slot: GuiObject, field: string, id: any, look: () -> any)
	if not SHOT[field] then
		return
	end
	local key = keyOf(field, id, look())
	local e: Slot = { slot = slot, field = field, id = id, look = look, key = key, pic = nil }
	table.insert(slots, e)
	if spare[key] then
		put(e, spare[key])
		spare[key] = nil
	end
	run()
end

function LookPics.changed()
	for _, e in slots do
		local key = keyOf(e.field, e.id, e.look())
		if key ~= e.key then
			drop(e.pic)
			local mark = e.slot:FindFirstChild("NoPicture")
			if mark then
				mark:Destroy()
			end
			e.key, e.pic, e.failed = key, nil, nil
		end
	end
end

function LookPics.hold()
	for _, e in slots do
		if e.pic then
			-- (a picture that went with its window, closed since, is gone: put up again it would only
			-- give an error, and the option would stay without one)
			local kept = false
			pcall(function()
				if e.pic.frame.Parent ~= nil then
					e.pic.frame.Parent = nil
					kept = true
				end
			end)
			if kept then
				drop(spare[e.key])
				spare[e.key] = e.pic
			end
			e.pic = nil
		end
	end
	table.clear(slots)
	spareAt = os.clock()
end

function LookPics.stats(): any
	local n, w = 0, 0
	for _, e in slots do
		if e.pic then
			n += 1
			if not e.pic.shown then
				w += 1
			end
		end
	end
	return { slots = #slots, pictures = n, waiting = w }
end

-- THE TILE both creators use: the picture, and the name under it with two lines of its own, so a long
-- name is never cut; the short way to get a locked one lies over the picture's foot. b: the button
-- (a cell about 100 by 122); say: { name, why: string? (locked), on: boolean? (the one you wear) }
LookPics.NAME_H = 30
function LookPics.tile(b: GuiObject, field: string, id: any, look: () -> any, say: any): Frame
	local C, F = Theme.colors, Theme.fonts
	say = say or { name = tostring(id) }
	local f = Instance.new("Frame")
	f.Name = "PictureBox"
	-- (a lighter ground than the panel's: black hair and black boots are seen on it)
	f.BackgroundColor3 = C.panelHi:Lerp(Color3.new(1, 1, 1), 0.3)
	f.BorderSizePixel = 0
	f.ClipsDescendants = true
	f.Active = false
	f.Position = UDim2.fromOffset(4, 4)
	f.Size = UDim2.new(1, -8, 1, -(LookPics.NAME_H + 6))
	f.ZIndex = b.ZIndex
	Kit.corner(Theme.radius.tag).Parent = f
	f.Parent = b
	Kit.new("TextLabel", {
		Name = "OptionName",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, -2), -- (clear of the class's stripe down its left side)
		Size = UDim2.new(1, -13, 0, LookPics.NAME_H - 1),
		BackgroundTransparency = 1,
		Text = say.name,
		TextWrapped = true,
		FontFace = if say.on then F.uiBold else F.ui,
		TextSize = 12,
		LineHeight = 1,
		TextColor3 = if say.on then Color3.new(1, 1, 1) elseif say.why then C.sub else C.text,
		ZIndex = b.ZIndex + 1,
		Parent = b,
	})
	if say.why then
		local foot = Kit.new("Frame", { Name = "Foot", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 17), BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = f.ZIndex + 2, Parent = f })
		local lock = Kit.new("Frame", { Name = "Lock", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 5, 1, -4), Size = UDim2.fromOffset(8, 6), BackgroundColor3 = Theme.rankTrim, BorderSizePixel = 0, ZIndex = f.ZIndex + 3, Parent = foot }, { Kit.corner(Theme.radius.hair) })
		Kit.new("Frame", { Name = "Bow", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 1), Size = UDim2.fromOffset(4, 5), BackgroundTransparency = 1, ZIndex = f.ZIndex + 3, Parent = lock }, { Kit.round(), Kit.stroke(Theme.rankTrim, 1, 0) })
		Kit.new("TextLabel", {
			Name = "Why",
			Position = UDim2.fromOffset(17, 0),
			Size = UDim2.new(1, -19, 1, 0),
			BackgroundTransparency = 1,
			Text = say.why,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Left,
			FontFace = F.uiMedium,
			TextSize = 12,
			TextColor3 = Theme.rankTrim,
			ZIndex = f.ZIndex + 3,
			Parent = foot,
		})
	end
	LookPics.mount(f, field, id, look)
	return f
end

return LookPics
