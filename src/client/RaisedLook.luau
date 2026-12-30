--[[
	A FALLEN MONSTER, STANDING STILL (BitLeveling, client): its own model as Roblox's own shapes, dark as wet
	slate with lit eyes, or as an echo of cold light. Nothing in it moves: it is one picture of it
	(client/Raised's echoes, client/UI/Barrow's cards).

		RaisedLook.id(kind, look?) -> design?       look: a boss's own (the attribute BossLook)
		RaisedLook.still(kind, look, o) -> model?, height
		    o { at = its feet (CFrame), size = the monster's size x scale, tall = or: this many studs high,
		        way = "near" | "far" | "few" | "least", ghost = true: cold light you see through }
]]
local Hunter = (game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim"):WaitForChild("Hunter")
local Kit = require(Hunter:WaitForChild("MonsterKit")) :: any
local Solids = require(Hunter:WaitForChild("MonsterSolids")) :: any
local Bone = require(script.Parent:WaitForChild("BoneKit")) :: any

local RaisedLook = {}
RaisedLook.MOST = 70 -- (shapes of one echo)

function RaisedLook.id(kind: string?, look: string?): string?
	local own = if look then Kit.forBoss(look) else nil
	if own and Solids.has(own) then
		return own
	end
	return if kind and Kit.has(kind) and Solids.has(kind) then kind else nil
end

function RaisedLook.still(kind: string, look: string?, o: any): (Model?, number)
	local id = RaisedLook.id(kind, look)
	if not id then
		return nil, 0
	end
	local d = Kit.design(id .. "#risen")
	local base = Kit.design(id)
	if not (d and base) then
		return nil, 0
	end
	-- (how high it stands at size 1)
	local top = 1
	for _, m in base.meshes or {} do
		if m.phase ~= 2 then
			top = math.max(top, m.at.Y + m.size.Y / 2)
		end
	end
	local s = if o.tall then o.tall / top else (o.size or 1)
	local model = Instance.new("Model")
	model.Name = "Echo"
	local ok, why = pcall(function()
		Kit.body(model, id, s, o.at or CFrame.identity, true)
		local ink = nil
		if o.ghost then
			ink = function(c: Color3, lookOf: string, tone: number): (Color3, Enum.Material, number)
				if lookOf == "glow" then
					return Bone.JADE:Lerp(Color3.new(1, 1, 1), 0.4), Enum.Material.Neon, 0.1
				end
				local l = math.clamp((c.R * 0.3 + c.G * 0.55 + c.B * 0.15) * tone, 0, 1)
				return Bone.JADE:Lerp(Color3.fromRGB(8, 40, 38), 0.72 - 0.6 * l), Enum.Material.SmoothPlastic, 0.5 -- art: cold light with a shape
			end
		end
		local parts = Solids.lay(model, d, o.way or "few", { base = base, ink = ink, to = if o.ghost then RaisedLook.MOST else nil })
		-- (one picture: each shape where it is, tied to nothing)
		for _, p in parts do
			for _, w in p.part:GetChildren() do
				if w:IsA("Weld") then
					w:Destroy()
				end
			end
			p.part.Anchored, p.part.CanCollide, p.part.CanTouch, p.part.CanQuery, p.part.CastShadow = true, false, false, false, false
			if p.phase == 2 then
				p.part:Destroy() -- (what it has only when it is badly hurt)
			end
		end
		for _, c in model:GetChildren() do
			if c:GetAttribute("KitRole") ~= "monster" then
				c:Destroy() -- (its joints: they held the shapes until each had its place)
			end
		end
	end)
	if not ok or #model:GetChildren() == 0 then
		if not ok then
			warn("[Raised] no picture of " .. id .. ": " .. tostring(why))
		end
		model:Destroy()
		return nil, 0
	end
	return model, top * s
end

-- a camera that sees all of it, three quarters on
function RaisedLook.frame(model: Model, vp: ViewportFrame): Camera
	local lo, hi = Vector3.one * 1e4, Vector3.one * -1e4
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			local half = p.Size / 2
			local r = math.min(half.Magnitude, math.max(half.X, half.Y, half.Z)) * 0.85
			lo, hi = lo:Min(p.Position - Vector3.one * r), hi:Max(p.Position + Vector3.one * r)
		end
	end
	local mid, size = (lo + hi) / 2, hi - lo
	local cam = Instance.new("Camera")
	cam.FieldOfView = 26
	local far = math.max(size.Y * 1.08, (size.Z * 0.6 + size.X * 0.75) * 0.8) / 2 / math.tan(math.rad(13)) + math.max(size.X, size.Z) / 2
	cam.CFrame = CFrame.lookAt(mid + Vector3.new(-0.5, 0.18, -0.86).Unit * far, mid)
	cam.Parent = vp
	vp.CurrentCamera = cam
	return cam
end
return RaisedLook
