--[[
	WHAT A CHILDHOOD'S STREET DOES BY ITSELF (BitLeveling; docs/EARLY_MID.md part 1, client/Childhood): the rain, the
	puddles that splash, and that whoever walks it is always whole in the picture.

		ChildhoodLook.start(X)     once the street is there (X: client/Childhood's toolkit); it runs until X is over
		ChildhoodLook.stop(X)
		ChildhoodLook.hurry(on)    while the screen is black the models are built three times as fast (Hunter/KitFromData)
		ChildhoodLook.dressed(X)   -> has the street round the start got its models? (true where there are none to wait for)

	The puddles are the server's (ChildhoodPlace: models named "Puddle" with their width in the attribute W).
]]
local Workspace = game:GetService("Workspace")
local ClearView = require(script.Parent:WaitForChild("ClearView")) :: any

local Look = {}
Look.RAIN = 800 -- (drops a second round the lens, twice: client/Graphics gives a phone four in ten of them)

local V = Vector3.new
local PALE = Color3.fromRGB(206, 224, 244) -- art: water thrown up
local RING = Color3.fromRGB(104, 128, 158) -- art: a ring on dark water, no brighter than the sky in it
local DROP = Color3.fromRGB(196, 212, 234) -- art: a drop of rain

local function make(className: string, props: any, parent: Instance?): any
	local inst = Instance.new(className) :: any
	for k, v in props do
		inst[k] = v
	end
	inst.Parent = parent
	return inst
end

-- A new player walks within ninety seconds of joining; on a slow device the city's models are still being built then
local KFD: any, was: number? = nil, nil
local function kits(): any
	if KFD == nil then
		local ok, m = pcall(function()
			return require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("KitFromData")) :: any
		end)
		KFD = if ok then m else false
	end
	return KFD
end
function Look.hurry(on: boolean)
	local K = kits()
	if not K then
		return
	end
	if on and not was then
		was = K.BUDGET
		K.BUDGET = math.max(K.BUDGET, 0.012)
	elseif not on and was then
		K.BUDGET, was = was :: number, nil
	end
end
function Look.dressed(X: any): boolean
	local K = kits()
	if not K or K.state("world") ~= "building" then
		return true
	end
	local all, done = 0, 0
	for _, d in X.place:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("WorldRole") and (d.Position - X.at.Position).Magnitude < 70 then
			all += 1
			done += if d:GetAttribute("WorldDressed") then 1 else 0
		end
	end
	return done >= all * 0.85
end

function Look.start(X: any)
	local L: any = { puddles = {}, wet = {}, t = 0, nextDrop = 0 }
	X.looks = L
	for _, d in X.place:GetDescendants() do
		if d.Name == "Puddle" and d:IsA("Model") and d.PrimaryPart then
			table.insert(L.puddles, { at = d.PrimaryPart.Position, r = (tonumber(d:GetAttribute("W")) or 9) * 0.42 })
		end
	end
	pcall(ClearView.own, X.place)
	L.eye = V(0, 0, 0)
	if X.play.sky == "rain" then
		pcall(function()
			local p = make("Part", { Name = "Rain", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = V(42, 1, 42) }, X.folder)
			-- (long thin lines, falling a little aslant: Squash above 0 is thin and tall)
			for k = 1, 2 do
				make("ParticleEmitter", {
					Name = "Drops" .. k, Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = Look.RAIN,
					Lifetime = NumberRange.new(0.42, 0.55), Speed = NumberRange.new(96, 118), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(3, 3),
					Acceleration = V(6, 0, 0), Size = NumberSequence.new(if k == 1 then 1 else 0.7), Squash = NumberSequence.new(5), Orientation = Enum.ParticleOrientation.VelocityParallel,
					Color = ColorSequence.new(DROP), Transparency = NumberSequence.new(0.4), LightEmission = 0.2, LightInfluence = 0.4,
				}, p)
			end
			L.rain = p
		end)
		L.bed = X.sound("bed", "amb.rain", { volume = 1, fadeIn = 0.8 })
	end
end

-- one foot in a puddle: a ring that runs out over the water, drops, a splash
local function splash(X: any, at: Vector3, big: number)
	X.fx("shockRing", V(at.X, X.at.Position.Y + 0.12, at.Z), RING, 2.2 * big, { r0 = 0.5, dur = 0.55, width = 0.16, thick = 0.04 })
	X.fx("dust", V(at.X, X.at.Position.Y + 0.3, at.Z), 0.7 * big, 5, PALE)
	X.sound("play", "water.splash", at, { volume = 0.35 * big, pitch = 1.35 })
end

-- is there a roof over it?
local function roof(at: Vector3): boolean
	local ok, hit = pcall(function()
		return Workspace:Raycast(at, V(0, 26, 0))
	end)
	-- (a roof: wide both ways. Not an awning, a branch or a bus stop's)
	return ok and hit ~= nil and math.min(hit.Instance.Size.X, hit.Instance.Size.Z) >= 14
end

function Look.step(X: any, dt: number)
	local L = X.looks
	if not L then
		return
	end
	L.t += dt
	local cam = Workspace.CurrentCamera
	if L.rain and cam then
		-- (ahead of the lens as well as over it: what falls behind you nobody sees)
		local look = cam.CFrame.LookVector
		L.rain.CFrame = CFrame.new(cam.CFrame.Position + V(look.X, 0, look.Z) * 20 + V(0, 30, 0))
		-- (none under a roof: the shelter, a covered market)
		local eye = cam.CFrame.Position
		if L.t >= (L.roofAt or 0) or (eye - L.eye).Magnitude > 6 then
			L.roofAt = L.t + 0.2
			local over = roof(eye) or roof(eye + V(look.X, 0, look.Z) * 8)
			if over ~= L.dry then
				L.dry = over
				for _, e in L.rain:GetChildren() do
					e.Enabled = not over
					if over then
						e:Clear()
					end
				end
			end
		end
		L.eye = eye
	end
	local r = X.root()
	-- who is in the water?
	local function walker(key: any, at: Vector3)
		local was = L.wet[key]
		L.wet[key] = was or { at = at, t = 0 }
		was = L.wet[key]
		local went = (at - was.at) * V(1, 0, 1)
		if L.t >= was.t and went.Magnitude > 0.8 and at.Y - X.at.Position.Y < 3.4 then
			for _, p in L.puddles do
				if ((at - p.at) * V(1, 0, 1)).Magnitude < p.r then
					splash(X, at, 1)
					was.t = L.t + 0.26
					break
				end
			end
		end
		if went.Magnitude > 0.8 then
			was.at = at
		end
	end
	if #L.puddles > 0 then
		if r and not X.filming then
			walker("me", r.CFrame.Position)
		end
		for _, w in X.people do
			if not w.dead and (w.v or 0) > 1 then
				walker(w, X.world(w.x, w.s, 1))
			end
		end
		-- (and the rain itself makes small rings on them)
		if L.rain and L.t >= L.nextDrop and cam then
			L.nextDrop = L.t + (if X.touch then 0.2 else 0.1)
			local p = L.puddles[math.random(1, #L.puddles)]
			if (p.at - cam.CFrame.Position).Magnitude < 70 then
				local a, d = math.random() * math.pi * 2, math.random() * p.r * 0.8
				X.fx("shockRing", V(p.at.X + math.cos(a) * d, X.at.Position.Y + 0.1, p.at.Z + math.sin(a) * d), RING, 0.9, { r0 = 0.1, dur = 0.4, width = 0.07, thick = 0.03 })
			end
		end
	end
	-- nothing between the lens and the child
	pcall(ClearView.step, dt, { own = true, on = r ~= nil and not X.filming, to = if r then { r.CFrame.Position + V(0, 0.6, 0) } else {} })
end

function Look.stop(X: any)
	local L = X.looks
	X.looks = nil
	pcall(ClearView.own, nil)
	if L and L.bed then
		pcall(L.bed.stop, L.bed, 0.6)
	end
end

return Look
