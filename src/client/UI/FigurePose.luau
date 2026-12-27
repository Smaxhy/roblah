--[[
	FIGURE POSE (BitLeveling): a figure in a picture (a RigView copy: every part anchored, no physics)
	stands like somebody. It has the city's own joints, so it takes the city's own poses
	(client/PlayerAnim), worked out here and put on the parts one by one: the weight on one leg, the
	breath, the weapon in the hand, what hangs moving a little.

		local poser = FigurePose.new(model, { scale?, pose?, wind? })
		                            scale: RigView's info.scale; wind: degrees, what hangs blown to a side
		poser.step(t)               where every part is at time t (call it as often as it should move)
		poser.stop()                it stays as it stands
		poser.built()               back as it was built, with what was laid on it since (to be copied)
		FigurePose.calm(family, over?) -> function(t) -> pose     at ease with that weapon (nil: empty
		                            hands; over: a joint list of its own, { aim = ... }); the live
		                            place's Hunter stands the same (client/TitleStage)
	What is laid on the figure later (its clothes come a piece at a time) goes with the limb it is on.
]]

local FigurePose = {}

local rad, sin = math.rad, math.sin

local PlayerAnim: any = nil
local function anim(): any
	if PlayerAnim == nil then
		local ok, m = pcall(function()
			return require((script.Parent :: any).Parent:FindFirstChild("PlayerAnim"))
		end)
		PlayerAnim = if ok and type(m) == "table" then m else false
	end
	return PlayerAnim or nil
end

-- ── at ease: the body, and where each kind of weapon is held (PlayerAnim's own terms, degrees) ──
-- (aim = up from level ahead, how sure, out to its own side; legs = in the world, soles on the floor)
local BODY = { root = { -1, 13, 3, 0, 0 }, neck = { 1, -11, -3 }, la = { -7, 7, 0 }, legs = { 1, 3, 10, 9 } }
local HOLD: { [string]: any } = {
	-- low at the side, its point to the ground ahead
	blade = { ra = { 10, 13, 0 }, aim = { -52, 1, 30 } },
	dagger = { ra = { 8, 14, 0 }, la = { 4, 14, 0 }, aim = { -40, 1, 26 } },
	dual = { ra = { 6, 18, 0 }, la = { 4, 18, 0 }, aim = { -54, 1, 34 } },
	-- on the shoulder
	twohand = { ra = { 58, 6, 0 }, aim = { 146, 1, 16 } },
	heavy = { ra = { 58, 6, 0 }, aim = { 146, 1, 16 } },
	-- upright at the side, like a guard's
	spear = { ra = { 46, 14, 0 }, aim = { 88, 1, 3 } },
	lance = { ra = { 44, 14, 0 }, aim = { 86, 1, 3 } },
	staff = { ra = { 46, 14, 0 }, aim = { 88, 1, 3 } },
	bow = { ra = { 16, 18, 0 }, aim = { 78, 1, 0 } },
	shield = { ra = { 8, 14, 0 }, la = { 34, 8, 0 }, aim = { -52, 1, 28 } },
	wand = { ra = { 20, 14, 0 }, aim = { -24, 1, 14 } },
	focus = { ra = { 56, 16, 0 } },
	thrown = { ra = { 18, 12, 0 }, aim = { 30, 1, 0 } },
	fists = { ra = { 5, 10, 0 } },
}

function FigurePose.calm(family: string?, over: any?): (number) -> any
	local PA = anim()
	local kind = "fists"
	if PA and family then
		pcall(function()
			kind = PA.kindOf(family)
		end)
	end
	local hold = table.clone(HOLD[kind] or HOLD.fists)
	for k, v in over or {} do
		hold[k] = v
	end
	return function(t: number): any
		local p = PA.blank()
		-- (the breath; the weight goes slowly from one leg to the other; the head drifts)
		local breath = sin(t * 1.7)
		local shift = sin(t * 0.45)
		for _, k in { "root", "neck", "la", "ra", "aim", "legs" } do
			local from = hold[k] or BODY[k]
			if from then
				for i = 1, #p[k] do
					p[k][i] = from[i] or 0
				end
			end
		end
		p.root[1] += breath * 1.1
		p.root[2] += shift * 2.2
		p.root[3] += shift * 1.3
		p.neck[1] -= breath * 0.8
		p.neck[2] += sin(t * 0.31 + 1) * 5 - shift * 1.6
		p.neck[3] -= shift
		p.ra[2] += breath * 1.3
		p.la[2] += breath * 1.5
		p.ra[1] += shift * 1.4
		p.la[1] -= shift * 2.4
		if p.aim[2] > 0 then
			p.aim[1] += breath * 1.2
		end
		if (kind == "dual" or kind == "dagger") and hold.aim then
			p.aimL = { hold.aim[1] + 10, 1, hold.aim[3] }
		end
		p.twoHand = 0 -- (the other hand is its own)
		p.plant = 1
		-- (v-hold, client/WeaponHold: an orb stands on the fist, a spear on the floor, a greatsword on the shoulder)
		p.level = if kind == "focus" then 1 else 0
		p.easy = 1
		if not (over and over.aim) then
			p.prop = if kind == "spear" or kind == "staff" then 1 else 0
			p.rest = if kind == "twohand" or kind == "heavy" then 1 else 0
		end
		return p
	end
end

-- what hangs: a piece turns on its top edge
local HANGS = { Cape = 1, CloakDrape = 1, RobeTail = 0.7, Scarf = 0.9, Sash = 0.8, RibbonTail = 1.2 }
-- (how far it swings, and what it is a piece of: a cape's cloth and its hem turn as one)
local function hangs(p: any): (number?, string)
	local name = p.Name
	local sway, mesh = p:GetAttribute("GarbSway"), p:GetAttribute("GarbMesh")
	if sway and type(mesh) == "string" then
		return if sway == "cape" then 1 else 0.6, string.match(mesh, "^([^%.]+)") or mesh
	end
	return HANGS[name] or (if string.sub(name, 1, 8) == "HairTail" then 0.7 else nil), ""
end

local function scaled(cf: CFrame, s: number): CFrame
	return if s == 1 then cf else CFrame.new(cf.Position * s) * cf.Rotation
end
local function joined(j: any): boolean
	return j:IsA("WeldConstraint") or (j:IsA("JointInstance") and not j:IsA("Motor6D"))
end

function FigurePose.new(model: Model, opts: any?): any
	local o = opts or {}
	local s = tonumber(o.scale) or 1
	local wind = tonumber(o.wind) or 0
	local PA = anim()
	local self: any = { model = model }
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local bones: { any } = {} -- (what turns: 1 = the root; { part, from, rel, name?, c0?, hang? })
	local of: { [any]: number } = {} -- a part -> the bone it goes with
	local parts: { any } = {}
	local at: { CFrame } = {}
	local late: { any } = {}
	local T = { model = model, motors = {}, base = {} }
	local conn: any = nil

	if not (PA and root) then
		-- (no joints to go by: it stands as it was built)
		function self.step() end
		function self.built() end
		function self.stop() end
		return self
	end
	local links: { [any]: { any } } = {}
	local motors: { any } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			if d.Part0 and d.Part1 then
				table.insert(motors, d)
				if table.find(PA.JOINTS, d.Name) or table.find(PA.WRISTS, d.Name) then
					T.motors[d.Name], T.base[d.Name] = d, d.C0
				end
			end
		elseif joined(d) then
			local a, b = (d :: any).Part0, (d :: any).Part1
			if a and b then
				links[a], links[b] = links[a] or {}, links[b] or {}
				table.insert(links[a], b)
				table.insert(links[b], a)
			end
		end
	end
	local function bone(part: any, from: number, more: any?): number
		local b: any = more or {}
		b.part, b.from = part, from
		b.rel = if from > 0 then bones[from].part.CFrame:Inverse() * part.CFrame else CFrame.identity
		table.insert(bones, b)
		of[part] = #bones
		at[#bones] = part.CFrame
		return #bones
	end
	bone(root, 0)
	local more = true
	while more do
		more = false
		for _, m in motors do
			if of[m.Part0] and not of[m.Part1] then
				local c0 = scaled(m.C0, s)
				bone(m.Part1, of[m.Part0], { name = m.Name, c0 = c0, inv = c0:Inverse() })
				more = true
			end
		end
	end
	-- (everything welded on goes with what it is on; a piece that hangs turns by itself, and takes its
	-- hem along)
	local hung: { any } = {}
	local whole: { [string]: number } = {}
	local function spread(from: { any })
		while #from > 0 do
			local p = table.remove(from) :: any
			for _, q in links[p] or {} do
				if not of[q] then
					local k: number?, group = nil, ""
					if q:IsA("BasePart") then
						k, group = hangs(q)
					end
					if k and whole[group] then
						of[q] = whole[group]
						table.insert(hung, q)
					elseif k then
						local i = bone(q, of[p], { hang = k, top = CFrame.new(0, q.Size.Y / 2, 0), phase = #hung * 1.3 })
						table.insert(hung, q)
						if group ~= "" then
							whole[group] = i
						end
					else
						of[q] = of[p]
						table.insert(from, q)
					end
				end
			end
		end
	end
	local start = {}
	for _, b in bones do
		table.insert(start, b.part)
	end
	spread(start)
	spread(table.clone(hung))
	local function nearest(pos: Vector3, where: { CFrame }): number
		local best, d = 1, math.huge
		for i, b in bones do
			if b.name then
				local far = (where[i].Position - pos).Magnitude
				if far < d then
					best, d = i, far
				end
			end
		end
		return best
	end
	local function add(p: any, where: { CFrame })
		local g = of[p]
		if not g then
			-- (laid on later: on what?)
			for _, d in p:GetDescendants() do
				if joined(d) then
					local other = if (d :: any).Part0 == p then (d :: any).Part1 else (d :: any).Part0
					g = g or (other and of[other])
				end
			end
			g = g or (if p.Parent and of[p.Parent] then of[p.Parent] else nearest(p.Position, where))
			of[p] = g :: number
		end
		table.insert(parts, { p = p, g = g, rel = where[g :: number]:Inverse() * p.CFrame })
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			add(d, at)
		end
	end
	conn = model.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			table.insert(late, { d, table.clone(at) })
		end
	end)

	local posed = o.pose or FigurePose.calm(nil)
	local function came()
		for _, x in late do
			if x[1].Parent then
				add(x[1], x[2])
			end
		end
		table.clear(late)
	end
	function self.built()
		came()
		for i = 2, #bones do
			at[i] = at[bones[i].from] * bones[i].rel
		end
		for _, q in parts do
			if q.p.Parent then
				q.p.CFrame = at[q.g] * q.rel
			end
		end
	end
	function self.step(t: number)
		if #late > 0 then
			came()
		end
		local off = PA.offsets(T, posed(t))
		for i = 2, #bones do
			local b = bones[i]
			local from = at[b.from]
			local turn = b.name and off[b.name]
			if turn then
				at[i] = from * (b.c0 * scaled(turn, s) * b.inv) * b.rel
			elseif b.hang then
				local a = sin(t * 1.25 + b.phase) * 3.4 + sin(t * 0.7 + b.phase * 2) * 2.2 + 3
				local side = sin(t * 0.9 + b.phase) * (2.6 + wind * 0.12) + wind
				at[i] = from * b.rel * b.top * CFrame.Angles(rad(a * b.hang), 0, rad(side * b.hang)) * b.top:Inverse()
			else
				at[i] = from * b.rel
			end
		end
		local n = 0
		for i, q in parts do
			if q.p.Parent then
				q.p.CFrame = at[q.g] * q.rel
			else
				n += 1
			end
		end
		-- (what the kit took off again)
		if n > 24 then
			local keep = {}
			for _, q in parts do
				if q.p.Parent then
					table.insert(keep, q)
				end
			end
			parts = keep
		end
	end
	function self.stop()
		if conn then
			conn:Disconnect()
			conn = nil
		end
	end
	return self
end

return FigurePose
