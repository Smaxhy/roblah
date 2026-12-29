--[[
	A PICTURE OF THE EFFECTS ON A HUNTER'S BODY (client/PlayerFx), drawn the way fx_sheet draws
	the combat effects:
		lune run tools/vfx/player_fx_sheet.luau            -> tools/vfx/shots/player_fx_dump.json
		python3 tools/vfx/render_fx.py player              -> tools/vfx/shots/player_fx_sheet.png
	Each scene builds a Hunter (Hunter/R6Rig, as parts), plays one effect through the real client
	code on @lune/roblox instances, runs it to a chosen instant and dumps every part on screen. A
	Highlight (a flinch, a level's glow, the low-Health pulse, an awakening) is drawn as the tint it
	puts on the body.
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Loader = require("../../tests/loader")
local I = roblox.Instance

local workspace = I.new("Folder")
workspace.Name = "Workspace"
local byUser = {}
Loader.globals = {
	Instance = I, Vector3 = roblox.Vector3, Vector2 = roblox.Vector2, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum,
	UDim = roblox.UDim, UDim2 = roblox.UDim2, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	workspace = workspace,
	game = { GetService = function(_, name)
		if name == "Players" then
			return { GetPlayerByUserId = function(_, id)
				return byUser[id]
			end }
		end
		return {}
	end },
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Looks = Loader.require(shared.Hunter.Looks)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local PlayerFx = Loader.require(client.PlayerFx)
local PlayerAnim = Loader.require(client.PlayerAnim)
PlayerFx.forceQuality = "full"
local fxRoot = I.new("Folder")
fxRoot.Parent = workspace
PlayerFx.root = fxRoot

local V = roblox.Vector3.new
local Color3 = roblox.Color3
local function hunter(preset: string, rank: number, cls: string): Model
	local look = Looks.applyPreset(Looks.DEFAULT, preset)
	look.hair = "k_wolf"
	local m = R6Rig.build(look, { rank = rank, class = cls })
	m.Parent = workspace
	return m
end
local function run(seconds: number)
	for _ = 1, math.ceil(seconds * 60) do
		PlayerFx.step(1 / 60)
		PlayerAnim.step(1 / 60)
	end
end

local function dump(tag: string, t: number, cam: any)
	local tints = {}
	for _, h in fxRoot:GetDescendants() do
		if h:IsA("Highlight") and h.Adornee then
			tints[h.Adornee] = { h.FillColor, 1 - h.FillTransparency }
		end
	end
	local parts = {}
	for _, d in workspace:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.99 and d.Name ~= "HumanoidRootPart" then
			local c = d.Color
			local model = d:FindFirstAncestorOfClass("Model")
			local tint = model and tints[model]
			if tint then
				c = c:Lerp(tint[1], math.clamp(tint[2], 0, 1))
			end
			local shape = if d:IsA("Part") then d.Shape.Name else "Block"
			table.insert(parts, { cf = { d.CFrame:GetComponents() }, size = { d.Size.X, d.Size.Y, d.Size.Z }, color = { c.R, c.G, c.B }, t = d.Transparency, mat = d.Material.Name, shape = shape, name = d.Name })
		end
	end
	return { tag = tag, parts = parts, beams = {}, t = t, cam = cam }
end

local scenes = {}
local function scene(tag: string, preset: string, rank: number, cls: string, t: number, cam: any, play: (Model) -> ())
	for _, c in workspace:GetChildren() do
		if c ~= fxRoot then
			c:Destroy()
		end
	end
	run(4)
	local m = hunter(preset, rank, cls)
	byUser[1] = { Character = m }
	PlayerFx.setLocal(m)
	PlayerAnim.setLocal(m)
	play(m)
	run(t)
	table.insert(scenes, dump(tag, t, cam))
	PlayerFx.forget(m)
	PlayerAnim.release(m)
	print(string.format("%-40s %3d parts", tag, #scenes[#scenes].parts))
end

local FRONT = { { 5, 5, -10 }, { 0, 3, 0 } }
scene("A charge-up gathering in the hands", "tier_mage_a", 5, "mage", 0.35, FRONT, function(m)
	PlayerAnim.windup(m, 0.6)
	PlayerFx.charge(m, nil, 0.6)
end)
scene("Runes circling a cast", "tier_mage_s", 6, "mage", 0.35, { { 6, 7, -11 }, { 0, 2.5, 0 } }, function(m)
	PlayerAnim.swing(m, { style = "spell" })
	PlayerFx.runes(m, Color3.fromRGB(150, 200, 255))
end)
scene("A dodge's afterimages", "tier_assassin_s", 6, "assassin", 0.1, { { 12, 6, -8 }, { -2, 2.5, 0 } }, function(m)
	PlayerFx.afterimage(m, Color3.fromRGB(190, 140, 255), V(1, 0, 0))
	-- (the body already further on, mid-roll)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CFrame = p.CFrame + V(4, 0, 0)
		end
	end
	PlayerAnim.dodge(m, V(1, 0, 0))
end)
scene("Dust at each step of a run", "tier_ranger_c", 3, "ranger", 0.12, { { 7, 4, -9 }, { 0, 1.5, 0 } }, function(m)
	PlayerFx.footstep(m, "Left", false)
	PlayerFx.footstep(m, "Right", false)
end)
scene("A splash on a wet street", "tier_healer_b", 4, "healer", 0.14, { { 7, 4, -9 }, { 0, 1.5, 0 } }, function(m)
	PlayerFx.footstep(m, "Right", true)
	PlayerFx.footstep(m, "Left", true)
end)
scene("A blow lands: the flinch", "tier_fighter_b", 4, "fighter", 0.04, FRONT, function(m)
	PlayerAnim.recoil(m, 1.2)
	PlayerFx.flinch(m)
end)
scene("A level gained", "tier_tanker_a", 5, "tanker", 0.4, { { 9, 9, -16 }, { 0, 5, 0 } }, function(m)
	PlayerAnim.victory(m)
	PlayerFx.levelUp(m)
end)
scene("Blocking: the guard's shimmer", "tier_tanker_c", 3, "tanker", 0.2, FRONT, function(m)
	m:SetAttribute("Blocking", true)
	PlayerFx.watch(m)
end)
scene("The rank rises: an awakening", "tier_fighter_s", 6, "fighter", 0.5, { { 10, 10, -20 }, { 0, 7, 0 } }, function(m)
	PlayerFx.awaken(m)
end)
fs.writeDir("tools/vfx/shots")
fs.writeFile("tools/vfx/shots/player_fx_dump.json", serde.encode("json", { scenes = scenes, bursts = {}, texmap = {} }))
print("tools/vfx/shots/player_fx_dump.json")
