--[[
	THE FORGE'S STAGE (BitLeveling): the picture the Forge screen is built round. A ViewportFrame with
	the smithy (Hunter/ForgePlace) and your own weapon on its anvil, or the enchanting circle with the
	weapon floating over it and its enchants as stones in the sockets. The same weapon the city shows:
	its stars, its marks, its colours (UI/ItemPreview.build).

		local st = ForgeStage.new(parent, { size, position, zIndex, tier, look, smith })
			tier 1..3 of the place; look: the R6 look of whoever strikes (Bex at the market, you at your own)
		st.scene("forge" | "circle")        which one is seen
		st.weapon(gearId?)                  what lies on the anvil / floats
		st.wall({ gearId }?)                what hangs on the wall behind: real weapons too, the ones she
		                                    sells or your own (none given: what fits the place's tier)
		st.sockets(enchants, slots, at?, onPick?)   the stones; a press on a socket gives its number
		st.strike({ to, short, done })      A STAR: heat, three strikes, quench, and the new weapon
		                                    done(n): how many of the three were pressed in time (0..3)
		st.bind({ to, enchants, slots, socket, color, short, done })   AN ENCHANT: the stone comes down
		                                    into its socket and its light runs up into the blade
		st.skip()    st.busy() -> boolean    st.press()    st.destroy()

	THE ACT IS A SHOW, NEVER A TEST: the server has already done the step before it starts, the hammer
	falls by itself, and nothing can be missed. A press while the ring closes on the spot makes that
	strike ring louder and is worth a little weapon XP. The ring can be read without sound, the window
	is wide (WINDOW, from a quarter second before to a third after), and it is judged here, on this
	screen, so a slow connection changes nothing. 4 to 5 seconds the first time, 2.5 after that.

	A ViewportFrame draws no lights and no particles: the glow, the sparks and the steam are plain
	frames over it, at most MAX_BITS at once (a third of that with reduced motion), all handed back.
]]

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local ItemPreview = require(script.Parent:WaitForChild("ItemPreview"))
local FigureReady = require(script.Parent.Parent:WaitForChild("FigureReady"))
local WeaponRacks = require(script.Parent.Parent:WaitForChild("WeaponRacks"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local ForgeStage = {}
ForgeStage.WINDOW = { before = 0.26, after = 0.34 }
ForgeStage.MAX_BITS = 56
-- the act's own times, first seen and after
ForgeStage.TIMES = {
	long = { heat = 0.8, over = 0.35, beat = 0.66, quench = 0.6, show = 0.9 },
	short = { heat = 0.32, over = 0.18, beat = 0.44, quench = 0.28, show = 0.45 },
}
function ForgeStage.length(short: boolean?): number
	local t = if short then ForgeStage.TIMES.short else ForgeStage.TIMES.long
	return t.heat + t.over * 2 + t.beat * 3 + t.quench + t.show
end

local EMBER, HOT = Color3.fromRGB(255, 112, 36), Color3.fromRGB(255, 214, 140) -- art: the light of the place
local WHITE = Color3.new(1, 1, 1)
local V = Vector3.new

local place: any = nil
local function ForgePlace(): any
	if place == nil then
		local ok, m = pcall(function()
			return require(ReplicatedStorage:WaitForChild("LifeSim", 5):WaitForChild("Hunter", 5):WaitForChild("ForgePlace", 5) :: any)
		end)
		place = if ok then m else false
	end
	return place or nil
end

local function ease(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- where a weapon's parts go so that its long axis lies along `long` and its flat side faces `face`
local function laid(parts: { BasePart }, long: Vector3, face: Vector3, at: Vector3): CFrame
	local c, a, r = ItemPreview.shapeOf(parts)
	-- (its thin way: the direction across the long axis the parts reach least along)
	local ref = if math.abs(a.Z) < 0.9 then V(0, 0, 1) else V(1, 0, 0)
	local p = (ref - a * ref:Dot(a)).Unit
	local q = a:Cross(p).Unit
	local best, thin = math.huge, p
	for i = 0, 11 do
		local ang = i * math.pi / 12
		local d = p * math.cos(ang) + q * math.sin(ang)
		local lo, hi = math.huge, -math.huge
		for _, b in parts do
			local s = b.Size / 2
			local cf = b.CFrame
			local reach = math.abs(cf.RightVector:Dot(d)) * s.X + math.abs(cf.UpVector:Dot(d)) * s.Y + math.abs(cf.LookVector:Dot(d)) * s.Z
			local m = (cf.Position - c):Dot(d)
			lo, hi = math.min(lo, m - reach), math.max(hi, m + reach)
		end
		if hi - lo < best then
			best, thin = hi - lo, d
		end
	end
	local _ = r
	local from = CFrame.fromMatrix(c, a, thin, a:Cross(thin))
	local to = CFrame.fromMatrix(at, long, face, long:Cross(face))
	return to * from:Inverse()
end

function ForgeStage.new(parent: Instance, o: any): any
	local z = o.zIndex or 2
	local FP = ForgePlace()
	local st: any = { tier = math.clamp(o.tier or 1, 1, 3) }
	local host = new("Frame", {
		Name = "ForgeStage", BackgroundColor3 = Color3.fromRGB(12, 9, 9), BorderSizePixel = 0, ClipsDescendants = true, -- art: the fire's and the circle's own light
		Size = o.size or UDim2.fromScale(1, 1), Position = o.position or UDim2.new(), ZIndex = z, Parent = parent,
	})
	st.frame = host
	local vp = new("ViewportFrame", {
		Name = "Stage", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 1,
		Ambient = Color3.fromRGB(120, 98, 88), LightColor = Color3.fromRGB(255, 214, 176), LightDirection = V(0.5, -1, -0.7), Parent = host, -- art: the light of the place
	})
	local cam = Instance.new("Camera")
	cam.FieldOfView = 40
	cam.Parent = vp
	vp.CurrentCamera = cam
	-- the screen's own light over the picture: the fire's glow, the bits, the ring, the words
	local over = new("Frame", { Name = "Light", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = z + 2, Parent = host })
	new("Frame", { Name = "Foot", BackgroundColor3 = Color3.fromRGB(8, 6, 7), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.26), ZIndex = z + 2, Parent = host }, { -- art: the fire's and the circle's own light
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.15) }) }),
	})
	local marks = new("Frame", { Name = "Marks", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 5, Parent = host })

	-- ── the camera, and a place in the picture as a place on the screen ──
	local VIEW = {
		forge = { V(1.1, 6.9, 7.6), V(0.1, 3.35, -0.4), 40 }, -- (its top: the rail of weapons on the wall)
		fire = { V(-1.6, 6.2, 5.6), V(-5.2, 3.1, -3.8), 44 },
		-- (her hands, the hammer at its highest and the anvil, all in it)
		blow = { V(1.7, 5.7, 7.7), V(0, 3.75, -0.9), 43 },
		tub = { V(3.6, 6.2, 5.4), V(4.7, 2.6, -1.6), 44 },
		show = { V(0.5, 5.1, 6.2), V(0.1, 4.3, -0.2), 42 },
		circle = { V(0, 10.2, 12.2), V(0, 2.15, 0.35), 41 },
		rise = { V(0, 8.2, 11), V(0, 3, 0.1), 41 },
	}
	local eye, aim, fov = VIEW.forge[1], VIEW.forge[2], 40
	local goEye, goAim, goFov, rate = eye, aim, fov, 6
	local jolt = 0
	local function aspect(): number
		local s = Kit.measure(host, "AbsoluteSize")
		return if s.Y > 1 then s.X / s.Y else 1.4
	end
	-- (a tall narrow stage stands further back, so the weapon still fits across it)
	local function look(name: string, speed: number?)
		local v = (VIEW :: any)[name]
		local back = math.clamp(1.25 / math.max(0.5, aspect()), 1, 1.9)
		goAim, goFov, rate = v[2], v[3], speed or 6
		goEye = v[2] + (v[1] - v[2]) * back
		if speed == 0 then
			eye, aim, fov = goEye, goAim, goFov
		end
	end
	local function aimCamera()
		local shake = if jolt > 0.002 and not Motion.reduced() then V((math.random() - 0.5) * jolt, (math.random() - 0.5) * jolt, 0) else Vector3.zero
		cam.CFrame = CFrame.lookAt(eye + shake, aim)
		cam.FieldOfView = fov
	end
	local function toScreen(p: Vector3): (Vector2, number)
		local l = cam.CFrame:PointToObjectSpace(p)
		local s = Kit.measure(host, "AbsoluteSize")
		local d = math.max(0.1, -l.Z)
		local k = s.Y / 2 / math.tan(math.rad(cam.FieldOfView) / 2)
		return Vector2.new(s.X / 2 + l.X / d * k, s.Y / 2 - l.Y / d * k), k / d
	end
	st.toScreen = toScreen

	-- ── bits of light: sparks, embers, steam ──
	local bits: { any } = {}
	local spare: { Frame } = {}
	local function bit(at: Vector2, vel: Vector2, life: number, size: Vector2, color: Color3, fall: number, soft: number?)
		local cap = if Motion.reduced() then ForgeStage.MAX_BITS / 3 else ForgeStage.MAX_BITS
		if #bits >= cap then
			return
		end
		local f = table.remove(spare)
		if not f then
			f = new("Frame", { Name = "Bit", BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = z + 4 }, { Kit.round() })
		end
		local b = f :: Frame
		b.BackgroundColor3 = color
		b.Parent = over
		table.insert(bits, { f = b, p = at, v = vel, t = 0, life = life, size = size, fall = fall, soft = soft or 0 })
	end
	local function sparks(at3: Vector3, n: number, power: number, color: Color3?)
		local at, k = toScreen(at3)
		for _ = 1, n do
			local a = math.rad(-90 + (math.random() - 0.5) * 210)
			local v = (0.4 + math.random()) * power * k * 3.4
			bit(at, Vector2.new(math.cos(a), math.sin(a)) * v, 0.28 + math.random() * 0.4, Vector2.new(math.max(2, k * 0.045), math.max(5, k * (0.12 + math.random() * 0.2))), if math.random() < 0.4 then HOT else color or EMBER, k * 13)
		end
	end
	local function steam(at3: Vector3, n: number)
		local at, k = toScreen(at3)
		for _ = 1, n do
			local s = k * (0.5 + math.random() * 0.7)
			bit(at + Vector2.new((math.random() - 0.5) * k * 1.6, 0), Vector2.new((math.random() - 0.5) * k * 0.7, -k * (1 + math.random() * 1.6)), 0.7 + math.random() * 0.5, Vector2.new(s, s), Color3.fromRGB(206, 214, 222), 0, 0.72) -- art: the light of the place
		end
	end
	-- a soft round light: four discs, one in another
	local function glow(name: string, color: Color3): (Vector3, number, number) -> ()
		local rings = {}
		for i = 1, 4 do
			rings[i] = new("Frame", { Name = name, BackgroundColor3 = color, BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = z + 2, Parent = over }, { Kit.round() })
		end
		return function(at3: Vector3, radius: number, strength: number)
			local at, k = toScreen(at3)
			for i, f in rings do
				local r = radius * k * 2 * (i / 4) ^ 1.3
				f.Position = UDim2.fromOffset(at.X, at.Y)
				f.Size = UDim2.fromOffset(r, r)
				f.BackgroundTransparency = 1 - math.clamp(strength, 0, 1) * (0.2 - i * 0.035)
				f.Visible = strength > 0.01
			end
		end
	end
	local fireGlow, blowGlow = glow("FireGlow", EMBER), glow("BlowGlow", HOT)
	local heatGlow = 0
	local heatAt = V(0, 3, 0)
	local heatColor = HOT
	local _ = heatColor

	local fading = false
	local act: any = nil
	local coal: { any } = {}
	-- a tongue of fire where the box of one stands: cut out of wedges that come to a point, a hot one in a
	-- cooler one, and a low one beside them
	local tongues: { any } = {}
	local function tongue(box: BasePart, n: number): any
		local w, h = box.Size.X * 2.6, box.Size.Y * 1.2
		local t = { foot = box.CFrame.Position - V(0, box.Size.Y / 2, 0), parts = {} :: { any } }
		local side = if n % 2 == 0 then 1 else -1
		for _, q in {
			{ box.Color, 1, 1, 0, 0.22 * side },
			{ box.Color:Lerp(HOT, 0.8), 0.55, 0.56, 0.07, 0.22 * side },
			{ box.Color:Lerp(EMBER, 0.6), 0.62, 0.5, 0.12, -0.3 * side, w * 0.52 * side },
			{ box.Color:Lerp(HOT, 0.6), 0.32, 0.27, 0.18, -0.3 * side, w * 0.52 * side },
		} do
			local W, H = w * q[2], h * q[3]
			local tip = q[5] * W
			for _, s in { -1, 1 } do
				local half = W / 2 - s * tip
				for _, e in { { 0.61, 0.78, 0 }, { 0.11, 0.22, math.pi } } do
					local p = Instance.new("WedgePart")
					p.Name = "Flame"
					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
					p.Material, p.Color = Enum.Material.Neon, q[1]
					p.Size = V(0.08, H * e[2], half)
					p.Parent = box.Parent
					table.insert(t.parts, { p, (q[6] or 0) + tip + s * half / 2, H * e[1], q[4], CFrame.Angles(0, -s * math.pi / 2, 0) * CFrame.Angles(0, 0, e[3]), p.Size })
				end
			end
		end
		box:Destroy()
		return t
	end
	local function lick(t: any, beat: number?)
		local tall = if beat then 0.94 + 0.2 * math.sin(beat) + 0.07 * math.sin(beat * 2.7) else 1
		local to = eye - t.foot
		local base = CFrame.new(t.foot) * CFrame.Angles(0, math.atan2(to.X, to.Z), if beat then 0.1 * math.sin(beat * 0.63) else 0)
		for _, q in t.parts do
			q[1].Size = V(q[6].X, q[6].Y * tall, q[6].Z)
			q[1].CFrame = base * CFrame.new(q[2], q[3] * tall, q[4]) * q[5]
		end
	end
	-- the hammer on the anvil (the city's own metal: client/WorldSfx)
	local function clang(good: boolean)
		local ok = pcall(function()
			local W = require((script.Parent :: any).Parent:FindFirstChild("WorldSfx")) :: any
			W.play("metal.clang", workspace.CurrentCamera.CFrame.Position, { volume = if good then 1 else 0.7, pitch = if good then 1.08 else 0.92 })
		end)
		if not ok then
			Motion.sound("slam", { volume = 0.5 })
		end
	end

	-- (the game's own meshes, a weapon's pieces and a body's clothes, are laid on their parts a moment
	-- after a model is shown (client/KitDresser), and nothing in a viewport moves with what it is welded
	-- to: each one that comes joins the rows its part is moved with)
	local function follow(m: Instance, onNew: (BasePart, BasePart?, CFrame) -> ())
		pcall(function()
			m.DescendantAdded:Connect(function(d: Instance)
				if not d:IsA("BasePart") then
					return
				end
				local host: BasePart? = nil
				for _, w in d:GetDescendants() do
					if w:IsA("WeldConstraint") or w:IsA("Weld") then
						host = if w.Part0 == d then w.Part1 else w.Part0
						if w:IsA("WeldConstraint") then
							w.Enabled = false
						end
					end
				end
				d.Anchored = true
				onNew(d, host, if host then host.CFrame:ToObjectSpace(d.CFrame) else CFrame.new())
			end)
		end)
	end

	-- ── the two places ──
	local forge, circle: any, any = nil, nil
	local smith: any = nil
	local sceneName = "forge"
	local drawn = false
	local FORGE_AT, CIRCLE_AT = CFrame.new(), CFrame.new(0, 0, 0)
	local stood: () -> () = function() end
	local function buildSmith()
		if not o.look or smith then
			return
		end
		pcall(function()
			local RigView = require(script.Parent:WaitForChild("RigView")) :: any
			local rig = RigView.model({ r6 = o.look, age = 30 }, { portrait = true })
			if not rig then
				return
			end
			FP.hammer(rig)
			local rows = {}
			for _, d in rig:GetDescendants() do
				if d:IsA("WeldConstraint") then
					d.Enabled = false
				end
			end
			for _, d in rig:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					local p = d.CFrame.Position
					local arm = (p.X > 1.02 and p.Y > 1.2) or string.sub(d.Name, 1, 6) == "Hammer"
					table.insert(rows, { d, d.CFrame, arm })
				end
			end
			local mine: any = { rig = rig, rows = rows, angle = nil }
			smith = mine
			follow(rig, function(d, host, rel)
				for _, row in rows do
					if row[1] == host then
						table.insert(rows, { d, row[2] * rel, row[3] })
						mine.angle = nil
						return
					end
				end
			end)
			mine.late = not FigureReady.ready(rig)
			rig.Parent = vp
			if mine.late then
				task.spawn(function()
					FigureReady.wait(rig, 4)
					mine.late, mine.angle = false, nil
					if smith == mine and rig.Parent then
						stood()
					end
				end)
			end
		end)
	end
	local SHOULDER = CFrame.new(1.5, 3.5, 0)
	local REST, UPPED, STRUCK = math.rad(28), math.rad(152), math.rad(60)
	local function swing(angle: number)
		if not smith or not forge or smith.angle == angle then
			return
		end
		local first = smith.angle == nil
		smith.angle = angle
		-- (not dressed yet: below the floor, nobody sees half a smith)
		local stands = if smith.late then forge.smith * CFrame.new(0, -400, 0) else forge.smith
		local arm = stands * SHOULDER * CFrame.Angles(angle, 0, 0) * SHOULDER:Inverse()
		for _, r in smith.rows do
			if r[3] then
				r[1].CFrame = arm * r[2]
			elseif first then
				r[1].CFrame = stands * r[2]
			end
		end
	end

	function stood()
		swing(REST)
	end

	-- ── the weapon ──
	local model: Model? = nil
	local parts: { BasePart } = {}
	local base: { any } = {}
	local gear: string? = nil
	local lay = CFrame.new()
	local float = CFrame.new()
	local where: CFrame = CFrame.new()
	local heat = 0
	local shown = 1
	local clock = 0
	local function heatTo(h: number)
		h = math.clamp(h, 0, 1)
		if h == heat then
			return
		end
		if h == 0 and heat == -1 then
			-- (a mesh came, on a cold weapon: it keeps its own colours)
			heat = 0
			return
		end
		heat = h
		for _, b in base do
			if b.grip then
				continue
			end
			local p = b.part
			p.Color = if h < 0.5 then b.color:Lerp(EMBER, h * 2) else EMBER:Lerp(HOT, (h - 0.5) * 1.6)
			p.Material = if h > 0.45 then Enum.Material.Neon else b.material
		end
	end
	-- (a weapon whose own meshes aren't laid yet waits below the floor: nobody sees plain blocks)
	local below = false
	local short: string? = nil
	local function put(cf: CFrame)
		where = if below then cf + V(0, -400, 0) else cf
		cf = where
		for _, b in base do
			b.part.CFrame = cf * b.cf
		end
	end
	local function restAt(): CFrame
		return if sceneName == "circle" then float else lay
	end
	local load: (string?) -> ()
	function load(id: string?)
		if model then
			model:Destroy()
			model = nil
		end
		parts, base, gear, heat = {}, {}, id, 0
		if not id then
			return
		end
		local m = Instance.new("Model")
		m.Name = "OnTheAnvil"
		local got = ItemPreview.build(m, id, short == id)
		parts = got
		-- (every part of it, seen or not: what its own meshes are laid on moves with it too)
		for _, p in m:GetDescendants() do
			if not p:IsA("BasePart") or p.Name == "Torso" or p.Name == "Right Arm" or p.Name == "Left Arm" then
				continue
			end
			local n = p.Name
			local grip = string.find(n, "Grip") ~= nil or string.find(n, "Wrap") ~= nil or string.find(n, "Handle") ~= nil or string.find(n, "Pommel") ~= nil or string.find(n, "Haft") ~= nil or string.find(n, "Shaft") ~= nil
			table.insert(base, { part = p, cf = p.CFrame, color = p.Color, material = p.Material, grip = grip })
		end
		if #parts == 0 then
			m:Destroy()
			return
		end
		local _, _, reach = ItemPreview.shapeOf(parts)
		-- on the anvil: point to the horn, its flat side turned a little to whoever stands in front
		local tilt = V(0, math.cos(math.rad(24)), math.sin(math.rad(24)))
		lay = laid(parts, V(-1, 0, 0), tilt, (forge and forge.anvil.Position or V(0, 3, 0)) + V(-0.1, 0.32 + math.min(0.3, reach * 0.05), 0.1))
		-- over the circle: upright, leaning
		local up = V(-0.5, 1, 0).Unit
		local face = V(0, 0.18, 1)
		face = (face - up * face:Dot(up)).Unit
		float = laid(parts, up, face, V(0, 2.5 + math.min(reach, 3.4) * 0.62, 0))
		model = m
		local rows = base
		follow(m, function(d, host, rel)
			for _, b in rows do
				if b.part == host then
					local row = { part = d, cf = b.cf * rel, color = b.color, material = b.material, grip = b.grip }
					table.insert(rows, row)
					if rows == base then
						d.CFrame = where * row.cf
						heat = -1
					end
					return
				end
			end
		end)
		m.Parent = vp
		below = not FigureReady.whole(m)
		put(restAt())
		if below then
			task.spawn(function()
				local by = os.clock() + ItemPreview.PATIENCE
				repeat
					task.wait(0.1)
				until model ~= m or m.Parent == nil or os.clock() > by or FigureReady.refused("arms") or FigureReady.whole(m)
				if model ~= m or m.Parent == nil then
					return
				end
				below = false
				if FigureReady.whole(m) then
					put(where + V(0, 400, 0))
				else
					short = id -- (its meshes won't come: built from its family's parts)
					load(id)
				end
			end)
		end
	end

	-- ── the stones ──
	local stones: { any } = {}
	local socketButtons: { GuiObject } = {}
	local socketArgs: any = nil
	local function clearSockets()
		for _, s in stones do
			for _, p in s.parts do
				local holder = p.Parent
				p:Destroy()
				if holder and holder.Name == "SocketStone" and #holder:GetChildren() == 0 then
					holder:Destroy()
				end
			end
		end
		stones = {}
		for _, b in socketButtons do
			b:Destroy()
		end
		socketButtons = {}
	end
	local function rgb(t: any): Color3
		return if typeof(t) == "Color3" then t else Color3.fromRGB(t[1], t[2], t[3])
	end
	local function placeButtons()
		if not circle then
			return
		end
		for i, b in socketButtons do
			local cf = circle.sockets[i]
			if cf then
				local p, k = toScreen(cf.Position + V(0, 0.3, 0))
				local w = math.max(46, k * 2)
				b.Position = UDim2.fromOffset(p.X, p.Y)
				b.Size = UDim2.fromOffset(w, w)
			end
		end
	end
	function st.sockets(enchants: { any }?, slots: number, at: number?, onPick: ((number) -> ())?)
		local n = math.clamp(slots or 1, 1, 6)
		socketArgs = { enchants, n, at, onPick }
		if not FP then
			return
		end
		if not circle or circle.n ~= n then
			if circle then
				circle.model:Destroy()
			end
			circle = FP.circle(nil, CIRCLE_AT, { slots = n, lights = false })
			circle.n = n
			circle.model.Parent = if sceneName == "circle" then vp else nil
		end
		clearSockets()
		for i = 1, n do
			local e = enchants and enchants[i]
			if e then
				local made = FP.crystal(circle.model, circle.sockets[i], rgb(e.color), e.lv, 1.15)
				local rows = {}
				for _, p in made do
					table.insert(rows, { p, p.CFrame })
				end
				stones[i] = { parts = made, rows = rows, color = rgb(e.color) }
			end
			if onPick and sceneName == "circle" then
				local b = new("TextButton", { Name = "Socket_" .. i, Text = if e then "" else "+", FontFace = F.title, TextSize = 22, TextColor3 = C.accentHi, AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(48, 48), ZIndex = z + 6, Parent = marks }, { Kit.round(), Kit.stroke(if e then rgb(e.color) else C.accentHi, if at == i then 2.4 else 1.2, if at == i then 0.05 else 0.62) })
				b.Activated:Connect(function()
					if not st.busy() then
						onPick(i)
					end
				end)
				socketButtons[i] = b
			end
		end
		placeButtons()
	end

	-- the circle takes a colour while an enchant is looked at: its cut lines, its stones and its floor
	-- (nil: its own blue)
	local tintNow: Color3? = nil
	local plain: { [BasePart]: Color3 } = {}
	local plainOf: any = nil
	local function wash()
		if not circle then
			return
		end
		if plainOf ~= circle then
			plainOf = circle
			plain = {}
			for _, d in circle.model:GetDescendants() do
				if d:IsA("BasePart") and d.Parent == circle.model then
					plain[d] = d.Color
				end
			end
		end
		local line: { [BasePart]: boolean } = {}
		for _, q in circle.ring do
			line[q] = true
		end
		for d, own in plain do
			if not tintNow then
				d.Color = own
			elseif line[d] or d.Name == "SocketLine" then
				d.Color = own:Lerp(tintNow, 0.85)
			elseif d.Name == "Stone" or d.Name == "StoneCap" or d.Name == "Shard" then
				d.Color = own:Lerp(tintNow, 0.3)
			elseif string.sub(d.Name, 1, 4) == "Dais" then
				d.Color = own:Lerp(tintNow, 0.2)
			end
		end
		if sceneName == "circle" then
			vp.Ambient = if tintNow then Color3.fromRGB(104, 112, 148):Lerp(tintNow, 0.3) else Color3.fromRGB(104, 112, 148) -- art: the light of the place
		end
	end
	function st.tint(color: Color3?)
		tintNow = color
		if act == nil then
			wash()
		end
	end

	function st.weapon(id: string?)
		if id ~= gear or (id and not model) then
			load(id)
		end
	end
	-- ── the wall behind ──
	local onWall: { string } = {}
	local hung: { any } = {}
	local function dressWall()
		if not forge or not forge.hooks then
			return
		end
		local W = WeaponRacks.stand()
		if not W then
			return
		end
		local ids = W.choose(onWall, #forge.hooks, { set = forge.kind or "wall", grade = st.tier + 2, seed = 7 + st.tier })
		-- (what hangs there keeps its hook: one you buy leaves the wall, the others stay where they are)
		for i = 1, #forge.hooks do
			local h = hung[i]
			local k = h and table.find(ids, h.id)
			if k then
				table.remove(ids, k)
			elseif h then
				h.model:Destroy()
				hung[i] = nil
			end
		end
		for i, at in forge.hooks do
			local id = if hung[i] then nil else table.remove(ids, 1)
			local m = if id then WeaponRacks.hang(forge.model, id, at, { hang = true, room = forge.drop }) else nil
			hung[i] = if hung[i] then hung[i] elseif m then { id = id, model = m } else nil
		end
	end
	function st.wall(ids: { string }?)
		onWall = ids or {}
		dressWall()
	end
	function st.scene(name: string)
		if not FP then
			return
		end
		local same = sceneName == name and forge ~= nil and drawn
		sceneName = name
		drawn = true
		if not forge then
			forge = FP.forge(nil, FORGE_AT, st.tier, { lights = false })
			-- (a picture draws no particles: each flame is cut to a point here, client/WorldGlow lights the ones outside)
			tongues = {}
			for i = #forge.coals, 1, -1 do
				local c = forge.coals[i]
				if c.Name == "Flame" then
					table.remove(forge.coals, i)
					table.insert(tongues, tongue(c, #tongues))
				end
			end
			for _, d in forge.model:GetDescendants() do
				-- (nothing between the camera and the anvil)
				if d:IsA("BasePart") and (d.Name == "WorkLight" or d.Name == "WorkLampHood") then
					d:Destroy()
				end
			end
			dressWall()
			buildSmith()
			swing(REST)
			if gear then
				load(gear)
			end
		end
		local on = name == "forge"
		forge.model.Parent = if on then vp else nil
		if smith then
			smith.rig.Parent = if on then vp else nil
		end
		if circle then
			circle.model.Parent = if on then nil else vp
		end
		vp.Ambient = if on then Color3.fromRGB(120, 98, 88) else Color3.fromRGB(104, 112, 148) -- art: the light of the place
		vp.LightColor = if on then Color3.fromRGB(255, 214, 176) else Color3.fromRGB(196, 208, 255) -- art: the light of the place
		host.BackgroundColor3 = if on then Color3.fromRGB(12, 9, 9) else Color3.fromRGB(10, 11, 19) -- art: the fire's and the circle's own light
		marks.Visible = true
		if on then
			clearSockets()
		elseif socketArgs then
			st.sockets(table.unpack(socketArgs, 1, 4))
		else
			st.sockets({}, 5)
		end
		if same then
			return
		end
		put(restAt())
		look(name, 0)
		aimCamera()
		placeButtons()
	end

	-- whose forge it is, once it is known: the tier of the place and who strikes there
	local placeKey = ""
	function st.setPlace(tier: number, who: any?)
		local key = tostring(tier) .. tostring(who)
		if key == placeKey or act ~= nil then
			return
		end
		placeKey = key
		st.tier = math.clamp(tier or 1, 1, 3)
		o.look = who
		if forge then
			forge.model:Destroy()
			forge, hung = nil, {}
			table.clear(coal)
			table.clear(tongues)
		end
		if smith then
			smith.rig:Destroy()
			smith = nil
		end
	end
	-- a flare over the anvil: something was made there
	function st.flash()
		heatAt, heatGlow = forge and forge.anvil.Position or V(0, 3, 0), 1.4
		fading = true
		sparks(heatAt + V(0, 0.4, 0), 22, 1.1)
		clang(false)
	end

	-- ── the ring that closes on the spot, and the words over it ──
	local ring = new("Frame", { Name = "Beat", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = z + 7, Parent = marks }, { Kit.round(), Kit.stroke(C.accentHi, 3, 0) })
	local spot = new("Frame", { Name = "Spot", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, Size = UDim2.fromOffset(46, 46), ZIndex = z + 7, Parent = marks }, { Kit.round(), Kit.stroke(WHITE, 2, 0.25) })
	local word = new("TextLabel", { Name = "Beat word", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(220, 26), Text = "", FontFace = F.title, TextSize = 17, TextColor3 = C.accentHi, TextStrokeTransparency = 0.5, Visible = false, ZIndex = z + 8, Parent = marks })
	local hint = new("TextLabel", { Name = "Hint", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -22), Size = UDim2.new(1, -124, 0, 22), Text = "", FontFace = F.uiMedium, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.text, TextStrokeTransparency = 0.6, Visible = false, ZIndex = z + 8, Parent = marks })
	local skipB = new("TextButton", { Name = "SkipAct", Text = "SKIP", FontFace = F.display, TextSize = 13, TextColor3 = C.text, AutoButtonColor = false, BackgroundColor3 = C.panel, BackgroundTransparency = 0.25, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14), Size = UDim2.fromOffset(84, 40), Visible = false, ZIndex = z + 10, Parent = marks }, { Kit.corner(8) })
	-- (a press anywhere on the picture counts while a ring is closing)
	local catch = new("TextButton", { Name = "StrikeHere", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = z + 9, Parent = marks })

	-- ── acts: a list of steps, each { seconds, step(k 0..1), begin?, finish? } ──
	local beats: any = nil
	function st.busy(): boolean
		return act ~= nil
	end
	local function endAct()
		local a = act
		act, beats = nil, nil
		ring.Visible, spot.Visible, word.Visible, hint.Visible, skipB.Visible, catch.Visible = false, false, false, false, false, false
		heatGlow = 0
		swing(REST)
		if a and a.finish then
			a.finish()
		end
		if a and a.done then
			a.done(a.good or 0)
		end
	end
	function st.skip()
		if act then
			endAct()
		end
	end
	function st.press()
		if not act or not beats then
			return
		end
		local now = act.t
		for _, b in beats do
			if not b.pressed and now >= b.at - ForgeStage.WINDOW.before and now <= b.at + ForgeStage.WINDOW.after then
				b.pressed = true
				act.good += 1
				Motion.haptic("land")
				word.Text = "IN TIME"
				word.TextColor3 = C.accentHi
				word.Visible = true
				b.wordUntil = now + 0.35
				if now >= b.at then
					sparks(b.spot, 10, 1.1)
				end
				return
			end
		end
	end
	skipB.Activated:Connect(st.skip)
	Kit.reach(skipB, 40, st.skip)
	catch.MouseButton1Down:Connect(st.press)
	local keyConn = nil
	pcall(function()
		keyConn = UserInputService.InputBegan:Connect(function(input: InputObject)
			if not act then
				return
			end
			local k = input.KeyCode
			if k == Enum.KeyCode.Space or k == Enum.KeyCode.ButtonA or k == Enum.KeyCode.Return then
				st.press()
			elseif k == Enum.KeyCode.ButtonB or k == Enum.KeyCode.X then
				st.skip()
			end
		end)
	end)

	local function begin(steps: { any }, a: any)
		a.t, a.good, a.steps = 0, 0, steps
		local t = 0
		for _, s in steps do
			s.from = t
			t += s[1]
		end
		a.length = t
		act = a
		skipB.Visible = true
	end

	function st.strike(p: any)
		if act then
			endAct()
		end
		if not forge or not model then
			st.weapon(p.to)
			if p.done then
				p.done(0)
			end
			return
		end
		local T = if p.short or Motion.reduced() then ForgeStage.TIMES.short else ForgeStage.TIMES.long
		local onAnvil = lay
		local inFire = CFrame.new(forge.fire - forge.anvil.Position + V(0, 0.2, 0.5)) * lay
		local inTub = CFrame.new(forge.trough - forge.anvil.Position + V(0.2, 0.2, 0.2)) * lay
		local a: any = { done = p.done }
		local hitAt = forge.anvil.Position + V(-0.4, 0.35, 0.15)
		local t0 = T.heat + T.over
		beats = {}
		for i = 1, 3 do
			beats[i] = { at = t0 + T.beat * i - 0.06, spot = hitAt + V((i - 2) * -0.55, 0, 0) }
		end
		function a.finish()
			load(p.to)
			put(restAt())
			look("forge", 5)
		end
		local swapped = false
		local steps: { any } = {
			{ T.heat, function(k: number, dt: number)
				put(onAnvil:Lerp(inFire, ease(k * 2.2)))
				heatTo(k * 1.05)
				heatGlow, heatAt = 0.4 + k * 0.6, forge.fire
				if math.random() < dt * 22 then
					sparks(forge.fire, 1, 0.5)
				end
			end, function()
				look("fire", 7)
				Motion.sound("whoosh")
			end },
			{ T.over, function(k: number)
				put(inFire:Lerp(onAnvil, ease(k)))
				heatGlow, heatAt = 0.8, where.Position + V(0, 3, 0)
			end, function()
				look("blow", 9)
			end },
		}
		for i = 1, 3 do
			table.insert(steps, { T.beat, function(k: number)
				-- up, hold, and down in the last fifth
				local lift = if k < 0.62 then ease(k / 0.62) else 1
				local fall = if k > 0.8 then ((k - 0.8) / 0.2) ^ 2 else 0
				swing(if fall > 0 then UPPED + (STRUCK - UPPED) * math.min(1, fall) else (if i == 1 then REST else STRUCK) + (UPPED - (if i == 1 then REST else STRUCK)) * lift)
				heatTo(1.02 - (i - 1 + k) * 0.13)
				heatGlow = math.max(0.32, heatGlow - 0.03)
				heatAt = beats[i].spot
			end, nil, function()
				local b = beats[i]
				local good = b.pressed
				jolt = if good then 0.34 else 0.2
				heatGlow = if good then 1.5 else 1
				sparks(b.spot, if good then 26 else 15, if good then 1.35 else 1)
				clang(good == true)
			end })
		end
		table.insert(steps, { T.over, function(k: number)
			put(onAnvil:Lerp(inTub * CFrame.new(0, 0, 0), ease(k)))
			swing(STRUCK + (REST - STRUCK) * k)
		end, function()
			look("tub", 8)
		end })
		table.insert(steps, { T.quench, function(k: number, dt: number)
			local dip = math.sin(math.min(1, k * 1.2) * math.pi)
			put(CFrame.new(0, -dip * 0.9, 0) * inTub)
			heatTo(0.62 * (1 - k * 1.6))
			heatGlow = 0.6 * (1 - k)
			heatAt = forge.trough
			if math.random() < dt * 34 then
				steam(forge.trough, 1)
			end
		end, function()
			steam(forge.trough, 5)
			Motion.sound("whoosh", { volume = 0.7 })
		end })
		table.insert(steps, { T.show, function(k: number)
			-- up in front of you, and it is the new one
			if not swapped then
				swapped = true
				load(p.to)
				Motion.sound("unlock")
				sparks(forge.anvil.Position + V(0, 1.4, 0.4), 16, 1, C.accentHi)
			end
			local up = CFrame.new(0, 1.15, 0.6)
			local held = up * lay
			local turn = CFrame.new(held.Position) * CFrame.Angles(math.rad(26), 0, 0) * CFrame.new(-held.Position)
			local s = if k < 0.7 then ease(k / 0.4) else 1 - ease((k - 0.7) / 0.3)
			put(lay:Lerp(turn * held, s))
			heatGlow = 0.8 * (1 - k)
			heatAt = forge.anvil.Position + V(0, 1.2, 0.4)
		end, function()
			look("show", 8)
		end })
		begin(steps, a)
		hint.Text = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "Tap as the ring closes" else "Press Space or click as the ring closes"
		hint.Visible = true
		catch.Visible = true
	end

	function st.bind(p: any)
		if act then
			endAct()
		end
		if not circle or not model then
			st.weapon(p.to)
			if p.done then
				p.done(0)
			end
			return
		end
		local short = p.short or Motion.reduced()
		local color = rgb(p.color)
		local n = math.clamp(p.socket or 1, 1, circle.n)
		local sock = circle.sockets[n]
		local a: any = { done = p.done }
		local flying: { any } = {}
		local swapped = false
		local over3 = V(0, 4.4, 0)
		function a.finish()
			for _, r in flying do
				r[1]:Destroy()
			end
			load(p.to)
			put(restAt())
			look("circle", 4)
			if p.enchants then
				st.sockets(p.enchants, p.slots or circle.n, p.socket, p.onPick)
			end
		end
		local function lit(i: number, k: number)
			-- (the ring's strokes take the colour one after another)
			for j, r in circle.ring do
				if j <= i then
					r.Color = Color3.fromRGB(150, 176, 255):Lerp(color, k) -- art: the light of the place
				end
			end
		end
		local steps: { any } = {
			{ if short then 0.45 else 0.95, function(k: number, dt: number)
				local e = ease(k)
				local ang = (1 - e) * 5.2
				local r = (1 - e) * 3.4
				local at = sock.Position + V(math.sin(ang) * r, (1 - e) * 4.6, math.cos(ang) * r)
				for _, row in flying do
					row[1].CFrame = CFrame.new(at) * CFrame.Angles(0, ang * 1.4, 0) * row[2]
				end
				heatGlow, heatAt = 0.25 + k * 0.4, at + V(0, 0.5, 0)
				if math.random() < dt * 26 then
					sparks(at + V(0, 0.6, 0), 1, 0.4, color)
				end
			end, function()
				for _, b in socketButtons do
					b.Visible = false
				end
				local old = stones[n]
				if old then
					for _, q in old.parts do
						q:Destroy()
					end
					stones[n] = nil
				end
				for _, q in FP.crystal(circle.model, CFrame.new(), color, p.lv or 1, 1.15) do
					table.insert(flying, { q, q.CFrame })
				end
				look("rise", 5)
				Motion.sound("shimmer")
			end, function()
				for _, row in flying do
					row[1].CFrame = sock * row[2]
				end
				jolt = 0.12
				heatGlow = 1
				sparks(sock.Position + V(0, 0.5, 0), 14, 0.8, color)
				Motion.sound("equip")
			end },
			{ if short then 0.4 else 0.75, function(k: number, dt: number)
				lit(math.ceil(k * #circle.ring), 1)
				local at = sock.Position:Lerp(over3, ease(k)) + V(0, math.sin(k * math.pi) * 1.1, 0)
				heatGlow, heatAt = 0.9, at
				if math.random() < dt * 60 then
					sparks(at, 1, 0.35, color)
				end
				put(CFrame.new(0, ease(k) * 0.5, 0) * float)
			end },
			{ if short then 0.45 else 0.8, function(k: number)
				if not swapped then
					swapped = true
					load(p.to)
					jolt = 0.16
					heatGlow, heatAt = 1.6, over3
					sparks(over3, 24, 1.1, color)
					Motion.sound("resonance")
				end
				heatGlow = math.max(0, heatGlow - 0.05)
				put(CFrame.new(0, 0.5 * (1 - ease(k)), 0) * float)
				lit(#circle.ring, 1 - k * 0.55)
			end },
		}
		begin(steps, a)
	end

	-- ── every frame ──
	local function step(dt: number)
		if not host.Parent then
			return
		end
		dt = math.min(dt, 0.1)
		clock += dt
		if act then
			act.t += dt
			local a = act
			local t = 0
			for i, s in a.steps do
				if a.t >= s.from then
					if not s.begun then
						s.begun = true
						if s[3] then
							s[3]()
						end
					end
					local k = math.clamp((a.t - s.from) / s[1], 0, 1)
					if k < 1 or not s.ended then
						s[2](k, dt)
					end
					if k >= 1 and not s.ended then
						s.ended = true
						if s[4] then
							s[4]()
						end
					end
				end
				if act ~= a then
					return
				end
				t = i
			end
			local _n = t
			-- the ring: it starts wide and closes on the spot exactly as the hammer lands
			local shownBeat = nil
			if beats then
				for _, b in beats do
					if a.t < b.at + 0.14 and a.t > b.at - (if #beats > 0 then 0.62 else 0) then
						shownBeat = b
						break
					end
				end
				local w = false
				for _, b in beats do
					w = w or (b.wordUntil ~= nil and a.t < b.wordUntil)
				end
				word.Visible = w
				if a.t > beats[3].at + 0.4 then
					hint.Visible, catch.Visible = false, false
				end
			end
			ring.Visible, spot.Visible = shownBeat ~= nil, shownBeat ~= nil
			if shownBeat then
				local at = toScreen(shownBeat.spot)
				local left = math.clamp((shownBeat.at - a.t) / 0.6, 0, 1)
				local d = 46 + left * 150
				ring.Position, spot.Position = UDim2.fromOffset(at.X, at.Y), UDim2.fromOffset(at.X, at.Y)
				word.Position = UDim2.fromOffset(at.X, at.Y - 54)
				ring.Size = UDim2.fromOffset(d, d)
			end
			if a.t >= a.length then
				endAct()
			end
		elseif model and sceneName == "circle" then
			-- (it hangs in the air and turns a little)
			local sway = CFrame.new(float.Position) * CFrame.Angles(0, math.sin(clock * 0.5) * 0.35, 0) * CFrame.new(-float.Position)
			put(CFrame.new(0, math.sin(clock * 1.1) * 0.12, 0) * sway * float)
		end
		local k = 1 - math.exp(-dt * (if rate == 0 then 60 else rate))
		eye, aim, fov = eye:Lerp(goEye, k), aim:Lerp(goAim, k), fov + (goFov - fov) * k
		jolt *= math.exp(-dt * 14)
		aimCamera()
		-- the fire breathes
		if sceneName == "forge" and forge then
			fireGlow(forge.fire, 3.4, 0.5 + 0.12 * math.sin(clock * 9) + 0.08 * math.sin(clock * 23))
			if #coal == 0 then
				for _, c in forge.coals do
					table.insert(coal, { c, c.Color })
				end
			end
			if not Motion.reduced() then
				for i, c in coal do
					local f = 0.5 + 0.5 * math.sin(clock * (5 + i % 4 * 2.3) + i * 1.9)
					c[1].Color = c[2]:Lerp(HOT, f * 0.32)
				end
			end
			for i, t in tongues do
				lick(t, if Motion.reduced() then nil else clock * (5.5 + i * 1.3) + i * 2.1)
			end
		else
			fireGlow(V(0, 4.2, 0), 3, 0)
		end
		if fading and not act then
			heatGlow = math.max(0, heatGlow - dt * 2)
			fading = heatGlow > 0
		end
		blowGlow(heatAt, 2.4, heatGlow * 0.8)
		placeButtons()
		for i = #bits, 1, -1 do
			local b = bits[i]
			b.t += dt
			if b.t >= b.life then
				b.f.Parent = nil
				table.insert(spare, b.f)
				table.remove(bits, i)
			else
				b.v += Vector2.new(0, b.fall * dt)
				b.p += b.v * dt
				local q = b.t / b.life
				b.f.Position = UDim2.fromOffset(b.p.X, b.p.Y)
				if b.soft > 0 then
					b.f.Size = UDim2.fromOffset(b.size.X * (1 + q), b.size.Y * (1 + q))
					b.f.BackgroundTransparency = b.soft + (1 - b.soft) * q
				else
					b.f.Size = UDim2.fromOffset(b.size.X, b.size.Y * (1 - q * 0.6))
					b.f.Rotation = math.deg(math.atan2(b.v.Y, b.v.X)) + 90
					b.f.BackgroundTransparency = q * q
				end
			end
		end
		local _s = shown
	end
	st.step = step
	local conn = nil
	pcall(function()
		conn = RunService.Heartbeat:Connect(step)
	end)
	function st.destroy()
		act = nil
		if conn then
			conn:Disconnect()
			conn = nil
		end
		if keyConn then
			keyConn:Disconnect()
			keyConn = nil
		end
		for _, f in spare do
			f:Destroy()
		end
		host:Destroy()
	end
	pcall(function()
		host.Destroying:Connect(function()
			if conn then
				conn:Disconnect()
				conn = nil
			end
			if keyConn then
				keyConn:Disconnect()
				keyConn = nil
			end
		end)
	end)
	return st
end

return ForgeStage
