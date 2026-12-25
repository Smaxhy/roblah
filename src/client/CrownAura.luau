--[[
	WHAT AN UPGRADED HUNTER CARRIES WITHOUT THE FORM (BitLeveling, client; everyone's, yours too):

	  S+     in a fight (the weapon out): lit eyes and a faint trail on the weapon
	  SS+    the same, and a low aura at the feet: a thin line climbs off the floor now and then
	  SSS+   a Monarch, any time: lit eyes, that aura, what their crown breathes (its own small thing:
	         frost, embers, a spark, chips of stone...), and their title over the head for the others

	Small on purpose: a few pieces at a time, none of it in front of the fight, nothing while the form
	itself is on (client/FormFx). The body's FormTier, Reign and CrownTitle attributes say who
	(server/HunterLive/Forms). Off with the "Auras" setting (Kit.auras, on every device): titles stay.
	On Low: the eyes and the weapon, and a third of the rest, yours only.

		CrownAura.start()      CrownAura.stepBody(ch, now)  (the checks)
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CrownAura = { NEAR = 110, TITLE = 85 }
local V = Vector3.new
local sin, cos, pi = math.sin, math.cos, math.pi
local Kit: any, Theme: any, FormFx: any, X: any = nil, nil, nil, nil
local function load()
	if not X then
		Kit = require(script.Parent:WaitForChild("UI"):WaitForChild("Kit"))
		Theme = require(script.Parent:WaitForChild("UI"):WaitForChild("Theme"))
		FormFx = require(script.Parent:WaitForChild("FormFx"))
		X = require(script.Parent:WaitForChild("FxPieces"))
	end
end
local function low(): boolean
	local ok, is = pcall(function()
		return (require(script.Parent:WaitForChild("Graphics")) :: any).applied == "low"
	end)
	return ok and is == true
end

-- what each crown breathes, one small thing at a time at their feet or their hands
local BREATH: { [string]: (any, Vector3, Vector3, number) -> () } = {}
function BREATH.fire(P, floor, _root, _a)
	X.embers(P, floor, 2.2, 1.2)
end
function BREATH.ice(P, floor, _root, a)
	X.sparks(P, floor + V(cos(a) * 1.8, 0.6, sin(a) * 1.8), 1.6, { n = 3 })
	X.ring(P, floor, 2.6)
end
function BREATH.bolt(P, floor, root, a)
	X.bolt(P, floor + V(cos(a) * 2, 0.1, sin(a) * 2), root + V(cos(a + 1.4) * 0.9, 0.4, sin(a + 1.4) * 0.9), { w = 0.2, life = 0.16 })
end
function BREATH.stone(P, floor, _root, _a)
	X.dust(P, floor, 2.4)
	X.ring(P, floor, 2.4)
end
function BREATH.wind(P, floor, _root, a)
	X.tail(P, function(t: number): Vector3
		local b = a + t * 7
		return floor + V(cos(b) * 2.1, 0.5 + t * 3.4, sin(b) * 2.1)
	end, 0.8, { w = 0.2, lag = 0.24, color = P.hot, color1 = P.hue })
end
function BREATH.blades(P, _floor, root, a)
	local from = root + V(cos(a) * 2, 2.6, sin(a) * 2)
	X.line(P, from, from - V(0, 2.6, 0), 0.14, 0.02, 0.3, { grow = true, color = P.hot, color1 = P.hue })
end
function BREATH.light(P, _floor, root, a)
	X.core(P, root + V(cos(a) * 1.5, 1.8, sin(a) * 1.5), 1.1, { soft = true })
end

local bodies: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
local function strip(ch: Model)
	local b = bodies[ch]
	if b and b.folder then
		b.folder:Destroy()
		b.folder = nil
	end
end
-- the eyes and the weapon's trail: there, or not
local function lit(ch: Model, b: any, look: any, eyes: boolean, blade: boolean)
	local key = (if eyes then 1 else 0) + (if blade then 2 else 0)
	if b.key == key and (key == 0 or (b.folder and b.folder.Parent)) then
		return
	end
	strip(ch)
	b.key = key
	if key == 0 then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "CrownLook"
	if eyes then
		FormFx.eyes(ch, folder, look, true)
	end
	if blade then
		FormFx.edge(ch, folder, look, 0.14, 0.55)
	end
	folder.Parent = ch
	b.folder = folder
end
-- their title, over the head: what the others see, never over your own
function CrownAura.title(ch: Model, words: any, color: Color3?)
	load()
	local head = ch:FindFirstChild("Head")
	local old = head and head:FindFirstChild("CrownTitle")
	if old then
		old:Destroy()
	end
	if not head or type(words) ~= "string" or words == "" then
		return
	end
	local g = Instance.new("BillboardGui")
	g.Name = "CrownTitle"
	g.Size = UDim2.fromOffset(240, 20)
	g.StudsOffset = V(0, 3.9, 0)
	g.SizeOffset = Vector2.new(0, 0.5)
	g.MaxDistance = CrownAura.TITLE
	g.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Text = words
	t.FontFace = Theme.fonts.title
	t.TextSize = 15
	t.TextColor3 = (color or Color3.new(1, 1, 1)):Lerp(Color3.new(1, 1, 1), 0.45)
	t.TextStrokeTransparency = 0.35
	t.Parent = g
	g.Parent = head
end

function CrownAura.stepBody(ch: Model, now: number)
	load()
	local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = ch:FindFirstChildOfClass("Humanoid")
	local tier = tonumber(ch:GetAttribute("FormTier")) or 0
	local b = bodies[ch]
	if not b then
		b = { key = 0, wispT = 0, breathT = 0, n = 0 }
		bodies[ch] = b
	end
	local mine = Players.LocalPlayer ~= nil and Players.LocalPlayer.Character == ch
	-- (the title: a Monarch's, for the others)
	local words = if tier >= 3 and not mine then ch:GetAttribute("CrownTitle") else nil
	if words ~= b.words then
		b.words = words
		CrownAura.title(ch, words, FormFx.colorOf(ch, tier))
	end
	if not root or not hum or hum.Health <= 0 or tier < 1 or Kit.auras == false or ch:GetAttribute("UpForm") or ch:GetAttribute("HunterLive") ~= true then
		if b.key ~= 0 then
			b.key = 0
			strip(ch)
		end
		return
	end
	local look = FormFx.lookOf(ch:GetAttribute("Reign"), ch)
	local out = ch:GetAttribute("Sheathed") ~= true
	lit(ch, b, look, out or tier >= 3, out)
	local poor = low()
	if tier < 2 or (poor and not mine) then
		return
	end
	local rare = if poor then 3 else 1
	if (out or tier >= 3) and now >= b.wispT then
		b.wispT = now + (if tier >= 3 then 0.7 else 1) * rare
		b.n += 1
		local P = FormFx.lookFor(ch, root, look, 2, false)
		-- (a Monarch's three stand higher than the shoulder: known from across a street)
		for i = 0, if tier >= 3 and not poor then 2 else 0 do
			local a = b.n * 2.4 + i * pi * 2 / 3
			local far = if tier >= 3 then 2.1 else 1.7
			local tall = if tier >= 3 then 3.4 + ((b.n + i) % 3) * 0.8 else 2.2
			local from = V(root.Position.X + cos(a) * far, P.floor + 0.1, root.Position.Z + sin(a) * far)
			X.line(P, from, from + V(-sin(a) * 1.1, tall, cos(a) * 1.1), if tier >= 3 then 0.3 else 0.2, 0.02, 0.85, { bend = V(cos(a), 0, sin(a)) * 0.9, color = look.accent:Lerp(look.hue, 0.45), color1 = look.hue, grow = true, tr = 0.2 })
		end
	end
	if tier >= 3 and now >= b.breathT then
		b.breathT = now + 1.5 * rare
		local P = FormFx.lookFor(ch, root, look, 2, false)
		local f = BREATH[look.rise] or BREATH.light
		f(P, V(root.Position.X, P.floor, root.Position.Z), root.Position, (b.n * 1.7) % (pi * 2))
	end
end

local started = false
function CrownAura.start()
	if started then
		return
	end
	started = true
	local nextT = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now < nextT then
			return
		end
		nextT = now + 0.2
		local cam = Workspace.CurrentCamera
		local eye = cam and cam.CFrame.Position
		for _, p in Players:GetPlayers() do
			local ch = p.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if ch and root and (ch:GetAttribute("FormTier") or bodies[ch]) then
				if eye and (root.Position - eye).Magnitude > CrownAura.NEAR then
					if bodies[ch] and bodies[ch].key ~= 0 then
						bodies[ch].key = 0
						strip(ch)
					end
					continue
				end
				local ok, err = pcall(CrownAura.stepBody, ch, now)
				if not ok then
					warn("[CrownAura] " .. tostring(err))
				end
			end
		end
	end)
end
return CrownAura
