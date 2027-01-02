--!nocheck
--[[
	FACES THAT MOVE (client/FaceMoves): lune run tests/face_moves_check
	a figure near enough to be drawn in full blinks, winces when it's hit, shouts when told to and
	shuts its eyes when it falls; always one pair of eyes and one mouth in sight; a figure further off,
	or gone, is left as it was
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")
Loader.globals = {
	Instance = roblox.Instance, Vector3 = roblox.Vector3, Vector2 = roblox.Vector2, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum,
	UDim = roblox.UDim, UDim2 = roblox.UDim2, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	task = { spawn = function(f, ...) f(...) end, delay = function() end },
	Random = { new = function() return { NextNumber = function(_, a, b) return if a then a + (b - a) * 0.5 else 0.5 end } end },
	game = { GetService = function()
		return {}
	end },
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local FaceMoves = Loader.require(client.FaceMoves)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local Garb = Loader.require(shared.Hunter.Garb)
local I = roblox.Instance
local fails = 0
local function check(ok: boolean, what: string, detail: any?)
	if not ok then fails += 1 end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
end

-- a figure as GarbClient keeps it: each unseen part and the mesh laid over it
local Client = { figs = {} }
function Client.template(key: string)
	return if Garb.row(key) then I.new("Part") else nil
end
FaceMoves.use(Garb, Client)
local function figure(look: any): any
	local model = R6Rig.build(look, { weapon = false })
	local fig = { model = model, parts = {}, laid = {}, shown = 0, fade = 0 }
	for _, p in model:GetChildren() do
		if p:GetAttribute("GarbMesh") then
			fig.parts[p] = true
			local m = I.new("Part")
			m.Parent = model
			fig.laid[p] = m
		end
	end
	Client.figs[model] = fig
	local h = model:FindFirstChildOfClass("Humanoid")
	h.MaxHealth, h.Health = 100, 100
	return fig
end
-- what of the face can be seen: { own eyes, own mouth, the shapes laid over }
local function seen(fig: any): (boolean, boolean, { [string]: boolean })
	local eyes, mouth = false, false
	for p, m in fig.laid do
		local k = string.sub(p:GetAttribute("GarbMesh"), 1, 3)
		if m.Transparency < 1 then
			eyes = eyes or k == "fe_"
			mouth = mouth or k == "fm_"
		end
	end
	local over = {}
	local f = FaceMoves.faces[fig]
	for key, m in (if f then f.extra else {}) do
		if m and m.Transparency < 1 then over[key] = true end
	end
	return eyes, mouth, over
end
local fig = figure({ eyeShape = "bright", mouth = "smile" })
local human = fig.model:FindFirstChildOfClass("Humanoid")
local blinks, both, none, shutFor, now = 0, 0, 0, 0, 100
local was = false
for _ = 1, 60 * 40 do
	now += 1 / 60
	FaceMoves.step(now)
	local eyes, mouth, over = seen(fig)
	local shut = over["fe_shut.dark"] == true
	if shut and not was then blinks += 1 end
	if shut then shutFor += 1 / 60 end
	if shut and eyes then both += 1 end
	if not shut and not eyes or not mouth then none += 1 end
	was = shut
end
check(blinks >= 5 and blinks <= 20 and shutFor / math.max(1, blinks) < 0.2, string.format("it blinks (%d times in 40 seconds, shut %.2f s each)", blinks, shutFor / math.max(1, blinks)))
check(both == 0 and none == 0, "always one pair of eyes and one mouth in sight", both .. " / " .. none)
do
	human.Health = 100
	now += 0.2; FaceMoves.step(now)
	human.Health = 70
	now += 0.2; FaceMoves.step(now); now += 0.02; FaceMoves.step(now)
	local eyes, mouth, over = seen(fig)
	check(over["fe_wince.dark"] and over["fm_grit.line"] and not eyes and not mouth, "a blow makes it wince")
	now += 0.6; FaceMoves.step(now); now += 0.02; FaceMoves.step(now)
	eyes, mouth, over = seen(fig)
	check(not over["fe_wince.dark"] and mouth, "and that passes")
	human.Health = 0
	now += 0.2; FaceMoves.step(now); now += 0.02; FaceMoves.step(now)
	eyes, mouth, over = seen(fig)
	check(over["fe_shut.dark"] and not eyes, "its eyes shut when it falls")
	fig.shown = 1
	now += 0.02; FaceMoves.step(now)
	eyes, mouth, over = seen(fig)
	check(eyes and mouth and next(over) == nil, "further off it has its own face, and nothing extra")
end
-- (near you the eyes are one mesh and the mouth another, woven by Hunter/GarbClient: they shut and open the same)
do
	local w = figure({ eyeShape = "bright", mouth = "smile" })
	for p, m in w.laid do m:Destroy() end
	w.laid, w.near, w.far = {}, {}, {}
	for _, k in { "eyes", "mouth" } do
		local m = I.new("Part")
		m:SetAttribute("FacePart", k)
		table.insert(w.far, m)
	end
	local h = w.model:FindFirstChildOfClass("Humanoid")
	FaceMoves.step(now)
	h.Health = 0
	for _ = 1, 3 do now += 0.2; FaceMoves.step(now) end
	check(w.far[1].Transparency == 1 and w.far[2].Transparency == 0, "woven eyes shut too, and its mouth stays")
	h.Health = 100
	for _ = 1, 3 do now += 0.2; FaceMoves.step(now) end
	local open = false
	for _ = 1, 30 do now += 0.02; FaceMoves.step(now); open = open or w.far[1].Transparency == 0 end
	check(open, "and open again")
	Client.figs[w.model] = nil
end
local calm = figure({ eyeShape = "happy" })
local n = 0
for _ = 1, 60 * 20 do
	now += 1 / 60
	FaceMoves.step(now)
	local _, _, over = seen(calm)
	if over["fe_shut.dark"] then n += 1 end
end
check(n == 0, "eyes that are always shut don't blink", n)
Client.figs[calm.model] = nil
FaceMoves.step(now + 1)
check(FaceMoves.faces[calm] == nil, "a figure that's gone is forgotten")
print(if fails == 0 then "\nFaces that move: all good." else string.format("\n%d check(s) failed.", fails))
process.exit(if fails == 0 then 0 else 1)
