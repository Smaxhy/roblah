--[[
	THE WIND OF A SPRINT (BitLeveling, client). Anime running: hand-drawn white wind, flat like a
	drawing, never a glowing blob.

	  start     a sprint begins (client/PlayerAnim's sprint, at full speed) or a dash / dodge:
	            crescent swirls round the legs (WINDS of them, stacked), sweeping round and out
	            and gone in a third of a second
	  footfall  each step at full speed: a short streak flicked back off the foot

	HOW IT'S DRAWN. Beams: a Beam is a flat ribbon between two attachments that bends with
	CurveSize0/1 and faces the camera (FaceCamera), so a white one that's thin at both ends and
	fades at its tips (Width0/Width1, a Transparency curve) reads as one brush stroke. No texture
	is needed, so it shows in every place (nothing to upload, no Mesh / Image APIs). Where this
	client could build the effect textures (client/FxTextures), the "swirl" texture is laid flat
	under the feet as well (client/FxSprites: a ring of drawn wind on the ground).

	LIGHT. Only Hunters within NEAR studs of the camera; at most CAP strokes alive at once (a phone,
	or a low graphics level: PHONE_CAP, and no footfall streaks but your own); each stroke is a part
	of its own, anchored, no collision, gone when it ends.

		RunFx.start(opts?)           -- client: listens to PlayerAnim.events (client/HunterLive)
		RunFx.burst(model, dir?)     -- the swirls (a sprint's start, a dash)
		RunFx.footfall(model, side)  -- one streak off a foot ("Right" / "Left")
		RunFx.alive() -> number      -- strokes on screen
]]

local Workspace = game:GetService("Workspace")

local RunFx = {}

RunFx.NEAR = 90
RunFx.CAP = 40
RunFx.PHONE_CAP = 12
RunFx.WINDS = 3

local WHITE = Color3.fromRGB(246, 249, 255)
-- (tests drive the clock and the frames)
RunFx._clock = os.clock
RunFx._velocity = function(hrp: BasePart): Vector3
	return hrp.AssemblyLinearVelocity
end
RunFx._heartbeat = function(): any
	return game:GetService("RunService").Heartbeat
end
local alive = 0
local root: Instance? = nil
local phone = false

local function camPos(): Vector3?
	local cam = Workspace.CurrentCamera
	return if cam then cam.CFrame.Position else nil
end
local function near(model: Instance): BasePart?
	local hrp = model:FindFirstChild("HumanoidRootPart")
	if not (hrp and hrp:IsA("BasePart")) then
		return nil
	end
	local eye = camPos()
	if eye and (hrp.CFrame.Position - eye).Magnitude > RunFx.NEAR then
		return nil
	end
	return hrp
end
local function cap(): number
	return if phone then RunFx.PHONE_CAP else RunFx.CAP
end

local function ns(points: { { number } }): NumberSequence
	local kps = {}
	for _, k in points do
		table.insert(kps, NumberSequenceKeypoint.new(k[1], k[2]))
	end
	return NumberSequence.new(kps)
end

-- one stroke: a beam from a to b (in the world), bulging by curve0/curve1, alive `life` seconds;
-- `move(frac) -> (a, b, width, fade)` re-lays it as it plays
local function stroke(a: Vector3, b: Vector3, o: any): boolean
	if alive >= cap() then
		return false
	end
	local ok = pcall(function()
		local holder = Instance.new("Part")
		holder.Name = "RunWind"
		holder.Anchored = true
		holder.CanCollide = false
		holder.CanTouch = false
		holder.CanQuery = false
		holder.CastShadow = false
		holder.Transparency = 1
		holder.Size = Vector3.new(0.2, 0.2, 0.2)
		holder.CFrame = CFrame.new(a)
		local a0 = Instance.new("Attachment")
		a0.Parent = holder
		local a1 = Instance.new("Attachment")
		a1.Parent = holder
		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.Color = ColorSequence.new(o.color or WHITE)
		beam.LightEmission = 0.15
		beam.LightInfluence = 0.35
		beam.FaceCamera = true
		beam.Segments = o.segments or 14
		beam.Width0 = o.w0 or 0.05
		beam.Width1 = o.w1 or 0.05
		beam.CurveSize0 = o.curve0 or 0
		beam.CurveSize1 = o.curve1 or 0
		-- (a brush stroke: faint at its tips, solid through its middle)
		beam.Transparency = ns({ { 0, 1 }, { 0.18, o.alpha or 0.15 }, { 0.7, o.alpha or 0.15 }, { 1, 1 } })
		beam.Parent = holder
		holder.Parent = root or Workspace
		alive += 1
		local function lay(f: number)
			local pa, pb, wid, fade, c0, c1 = o.move(f)
			holder.CFrame = CFrame.new(pa)
			a0.Position = Vector3.zero
			a1.Position = pb - pa
			beam.Width0 = wid * (o.taper0 or 0.25)
			beam.Width1 = wid
			if c0 then
				beam.CurveSize0 = c0
				beam.CurveSize1 = c1 or c0
			end
			local tA = 1 - (1 - (o.alpha or 0.15)) * (1 - fade)
			beam.Transparency = ns({ { 0, 1 }, { 0.18, tA }, { 0.7, tA }, { 1, 1 } })
		end
		lay(0)
		local t0 = RunFx._clock()
		local conn: RBXScriptConnection? = nil
		conn = RunFx._heartbeat():Connect(function()
			local f = (RunFx._clock() - t0) / o.life
			if f >= 1 or not holder.Parent then
				if conn then
					conn:Disconnect()
				end
				alive -= 1
				holder:Destroy()
				return
			end
			pcall(lay, f)
		end)
	end)
	return ok
end

local function ease(k: number): number
	return 1 - (1 - k) ^ 3
end

-- crescent swirls round the legs: each a half-ring of wind sweeping round the body and out
function RunFx.burst(model: Instance, dir: Vector3?)
	local hrp = near(model)
	if not hrp then
		return
	end
	local base = hrp.CFrame
	local look = if dir and dir.Magnitude > 0.1 then Vector3.new(dir.X, 0, dir.Z).Unit else Vector3.new(base.LookVector.X, 0, base.LookVector.Z).Unit
	local right = look:Cross(Vector3.yAxis).Unit
	local feet = hrp.CFrame.Position - Vector3.new(0, 3, 0)
	local n = if phone then 2 else RunFx.WINDS
	for i = 1, n do
		local h = 0.35 + (i - 1) * 0.75 -- (from the ankles up to the hips)
		local r0 = 1.3 + (i - 1) * 0.25
		local spin = (if i % 2 == 0 then -1 else 1) * math.rad(70)
		local life = 0.32 + i * 0.03
		stroke(feet, feet, {
			life = life, alpha = 0.1, w0 = 0.05, taper0 = 0.15, segments = 16,
			move = function(f: number)
				local k = ease(f)
				local r = r0 * (1 + 0.9 * k)
				-- (the half-ring behind the legs, turned round the body as it goes)
				local turn = CFrame.fromAxisAngle(Vector3.yAxis, spin * k)
				local side = turn:VectorToWorldSpace(right)
				local back = turn:VectorToWorldSpace(-look)
				local y = Vector3.new(0, h + 0.35 * k, 0)
				local a = feet + y + side * r + back * (r * 0.15)
				local b = feet + y - side * r + back * (r * 0.15)
				local width = 0.42 * (1 - k * 0.5)
				return a, b, width, f ^ 1.6, r * 1.15, -r * 1.15
			end,
		})
	end
	-- (where the effect textures are built: the drawn wind flat under the feet too)
	pcall(function()
		local FxTextures = require(script.Parent:WaitForChild("FxTextures"))
		local FxSprites = require(script.Parent:WaitForChild("FxSprites"))
		if FxTextures.has and FxTextures.has("swirl") then
			FxSprites.plane("swirl", { at = feet + Vector3.new(0, 0.08, 0), normal = Vector3.yAxis, up = look, size = { { 0, 3 }, { 1, 7 } }, life = 0.34, color = WHITE, alpha = { { 0, 0.85 }, { 1, 0 } }, spin = 260 })
		end
	end)
end

-- a short streak flicked back off a foot
-- A small local pool. One burst at contact, no permanent emitter per player.
local pads={}
local nextPad=0
local lastStep=0
local function scatter(model,foot,back)
	if model~=game:GetService("Players").LocalPlayer.Character or os.clock()-lastStep<.15 then return end
	lastStep=os.clock()
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances={model}
	params.RespectCanCollide=true
	local hit=Workspace:Raycast(foot+Vector3.new(0,1.1,0),Vector3.new(0,-2.7,0),params)
	if not hit then return end
	nextPad=nextPad%4+1
	local item=pads[nextPad]
	if not item or not item[1].Parent then
		local p=Instance.new("Part")
		p.Name="Foot contact"
		p.Anchored=true
		p.Size=Vector3.new(.2,.05,.2)
		p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=false,false,false,false
		p.Transparency=1
		local e=Instance.new("ParticleEmitter")
		e.Enabled=false
		e.Texture="rbxasset://textures/particles/smoke_main.dds"
		e.Lifetime=NumberRange.new(.22,.46)
		e.Speed=NumberRange.new(1.4,3)
		e.SpreadAngle=Vector2.new(32,40)
		e.RotSpeed=NumberRange.new(-70,70)
		e.Size=NumberSequence.new(.28,1.4)
		e.Transparency=NumberSequence.new(.57,1)
		e.Parent=p
		p.Parent=Workspace
		item={p,e}
		pads[nextPad]=item
	end
	local p,e=item[1],item[2]
	p.Position=hit.Position+hit.Normal*.12
	local col=if hit.Instance:IsA("BasePart") then hit.Instance.Color else Color3.fromRGB(174,165,142)
	e.Color=ColorSequence.new(col:Lerp(Color3.new(1,1,1),.32))
	e.Acceleration=back*11+Vector3.new(0,-5,0)
	e:Emit(if phone then 1 else 3)
end

function RunFx.footfall(model: Instance, side: string)
	if phone and model ~= (game:GetService("Players").LocalPlayer :: any).Character then
		return
	end
	local hrp = near(model)
	local leg = model:FindFirstChild(side .. " Leg")
	if not (hrp and leg and leg:IsA("BasePart")) then
		return
	end
	local okV, v = pcall(RunFx._velocity, hrp)
	if not okV or typeof(v) ~= "Vector3" then
		return
	end
	local flat = Vector3.new(v.X, 0, v.Z)
	if flat.Magnitude < 8 then
		return
	end
	local back = -flat.Unit
	local foot = (leg.CFrame * CFrame.new(0, -0.9, 0)).Position
	pcall(scatter,model,foot,back)
	local lift = Vector3.new(0, 0.25, 0)
	local len = math.clamp(flat.Magnitude / 10, 1.4, 3)
	local sway = (if side == "Left" then 1 else -1) * 0.35
	stroke(foot, foot, {
		life = 0.23, alpha = 0.32, w0 = 0.09, w1 = 0.014, color=Color3.fromRGB(188,229,244), taper0 = 0.2, segments = 6,
		move = function(f: number)
			local k = ease(f)
			-- (it's left where the foot fell, and drawn out behind it as the body runs on)
			local a = foot + lift + back * (0.3 + len * 0.25 * k)
			local b = foot + lift + back * (0.6 + len * (0.6 + 0.4 * k)) + Vector3.new(0, 0.3 * k, 0)
			return a, b, 0.32 * (1 - 0.6 * k), f ^ 1.4, sway, sway
		end,
	})
end

function RunFx.alive(): number
	return alive
end

local started = false
function RunFx.start(opts: any?)
	if started then
		return
	end
	started = true
	root = opts and opts.root or nil
	pcall(function()
		local UIS = game:GetService("UserInputService")
		local lowGfx = false
		pcall(function()
			lowGfx = UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value <= 3
				and UserSettings():GetService("UserGameSettings").SavedQualityLevel ~= Enum.SavedQualitySetting.Automatic
		end)
		phone = (UIS.TouchEnabled and not UIS.KeyboardEnabled) or lowGfx
	end)
	local PlayerAnim = require(script.Parent:WaitForChild("PlayerAnim"))
	PlayerAnim.events.start = function(model: Model)
		RunFx.burst(model)
	end
	PlayerAnim.events.dodge = function(model: Model, dir: Vector3?)
		RunFx.burst(model, dir)
	end
	PlayerAnim.events.footfall = function(model: Model, side: string)
		RunFx.footfall(model, side)
	end
end

return RunFx
