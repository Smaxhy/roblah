--[[
	WHO WALKS BEHIND YOU (BitLeveling, client). Some things you wear bring somebody small with them: put on the
	Pebble Ring from Jeju and a small stone grandfather gets up and waddles after you. Everybody sees him. Take the
	ring off (or press Hide it in the gear page) and he is gone. He is only there to look at: nothing touches him, nothing
	hits him, he gives nothing the ring doesn't.

	  you walk      he comes along behind you, from one edge of his foot to the other; you run, he hops
	  you stop      he stops beside you, looks where you look, looks up at you, and round
	  you draw      he puts his hands up too
	  two of them   that meet bow to each other
	  a ride, a film, a fall: he waits out of sight

	Read from the body itself (attribute "Wearables", server/HunterLive: "ring=wr_...,ear=wr_..."; "~" behind a name:
	hidden), so it needs no message of its own. The nearest few only, and yours before all others.

		SmallFriend.start()
		SmallFriend.list() -> { [body] = friend }     (tests)
		SmallFriend.KIND                              what is worn -> who comes
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local SmallFriend = {}
SmallFriend.KIND = { wr_little_grandfather = "stone" }
SmallFriend.MOST, SmallFriend.MOST_LOW = 6, 2 -- (at once, on one screen)
SmallFriend.NEAR, SmallFriend.NEAR_LOW = 120, 70 -- (studs from the camera)
SmallFriend.TALL = 2.4

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, abs, pi = math.sin, math.abs, math.pi
local FAR = F(0, -900, 0)
local FLAT = V(1, 0, 1)

local friends: { [any]: any } = {}
local folder: any = nil
local started = false
local lookAt_, clock = 0, 0

local function client(name: string): any
	local ok, m = pcall(function()
		return require(script.Parent:FindFirstChild(name) :: any)
	end)
	return if ok then m else nil
end
local function low(): boolean
	local G = client("Graphics")
	return G ~= nil and G.applied == "low"
end
function SmallFriend.list(): any
	return friends
end

-- who comes with what this body wears
local function kindOf(ch: any): string?
	local worn = ch and ch:GetAttribute("Wearables")
	if type(worn) ~= "string" or worn == "" then
		return nil
	end
	for one in string.gmatch(worn, "[^,]+") do
		local id, hidden = string.match(one, "=([%w_]+)(~?)")
		if id and hidden == "" and SmallFriend.KIND[id] then
			return SmallFriend.KIND[id]
		end
	end
	return nil
end

local function kit(): any
	local function piece(size: Vector3, cf: CFrame, color: Color3, material: any?, clear: number?): any
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = "SmallFriend", true, false, false, false, false
		p.Size, p.CFrame, p.Color, p.Material, p.Transparency = size, cf, color, material or Enum.Material.SmoothPlastic, clear or 0
		p.Parent = folder
		return p
	end
	return { low = low(), part = piece, egg = function(...): any
		local p = piece(...)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		return p
	end }
end

local function leave(ch: any)
	local f = friends[ch]
	friends[ch] = nil
	for _, q in f and f.me.parts or {} do
		q.p:Destroy()
	end
end

-- the ground under a point (steps, kerbs, a dungeon's floor): asked for a few times a second only
local function ground(f: any, ch: any, root: any, at: Vector3): number
	if clock < (f.rayAt or 0) then
		return f.floor
	end
	f.rayAt = clock + 0.12
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { ch, folder }
	local y = root.CFrame.Position.Y
	local ok, hit = pcall(function()
		return Workspace:Raycast(V(at.X, y + 2, at.Z), V(0, -12, 0), params)
	end)
	f.floor = if ok and hit then hit.Position.Y else y - 3
	return f.floor
end

local function dust(at: Vector3)
	pcall(function()
		local Pieces = client("FxPieces")
		local P = Pieces.look({ at = at, dir = V(0, 0, -1), hue = Color3.fromRGB(170, 172, 180), tier = 1, floor = at.Y }) -- art: stone dust
		Pieces.dust(P, at, 2.4, { n = 5 })
	end)
end

local function come(ch: any, root: any): any
	local JF = client("JejuFilm")
	if not JF then
		return nil
	end
	local at = (root.CFrame * F(-2.8, -3, 2.6)).Position
	local f = { me = JF.sixth(kit(), SmallFriend.TALL, true), at = at, floor = at.Y, y = at.Y, face = root.CFrame.Rotation, step = 0, pace = 0, hold = 0, hop = 0, bow = 0, look = 0,
		rose = clock, still = 0, seed = (string.len(ch.Name) * 1.7 + (string.byte(ch.Name) or 0)) % 7 }
	friends[ch] = f
	f.y = ground(f, ch, root, at)
	dust(V(at.X, f.y, at.Z))
	return f
end

local function yaw(from: Vector3, to: Vector3): CFrame?
	local flat = (to - from) * FLAT
	if flat.Magnitude < 0.05 then
		return nil
	end
	return F(0, 0, 0) * A(0, math.atan2(-flat.X, -flat.Z), 0)
end

local function move(ch: any, f: any, root: any, hum: any, dt: number)
	local body = root.CFrame
	local here = body.Position
	local side = body:VectorToWorldSpace(V(-1, 0, 0)) * FLAT
	local ahead = body.LookVector * FLAT
	side = if side.Magnitude > 0.1 then side.Unit else V(-1, 0, 0)
	ahead = if ahead.Magnitude > 0.1 then ahead.Unit else V(0, 0, -1)
	-- where you are going: he doesn't watch your feet, he watches how far you got
	local was = f.was or here
	f.was = here
	local speed = ((here - was) * FLAT).Magnitude / math.max(dt, 1 / 240)
	f.fast = (f.fast or 0) + (speed - (f.fast or 0)) * (1 - math.exp(-dt * 6))
	f.still = if f.fast > 1.5 then 0 else f.still + dt
	local goal = here + side * 2.7 + ahead * (if f.still > 0.35 then -0.4 else -3)
	local way = (goal - f.at) * FLAT
	local d = way.Magnitude
	if d > 42 or abs(f.y - (here.Y - 3)) > 26 then
		-- (a lift, a Gate, a boat: he is simply there again)
		f.at, f.rayAt, f.rose = goal, 0, clock
		f.y = ground(f, ch, root, goal)
		way, d = Vector3.zero, 0
	end
	local go = 0
	-- (standing about: he stays where he is as long as he is near enough and not under your feet)
	local off = ((here - f.at) * FLAT).Magnitude
	local fine = f.still > 0.35 and off > 1.9 and off < 5.2
	if d > 0.5 and not fine then
		go = math.clamp(f.fast * 0.9 + d * 2.4, 3, 90)
		f.at += way.Unit * math.min(d, go * dt)
	end
	local walks = go > 0
	f.pace += ((if walks then 1 else 0) - f.pace) * (1 - math.exp(-dt * 8))
	f.step += dt * (6 + go * 0.42) * f.pace
	f.hop += ((if go > 17 then 1 else 0) - f.hop) * (1 - math.exp(-dt * 6))
	f.y += (ground(f, ch, root, f.at) - f.y) * (1 - math.exp(-dt * 14))
	-- what he looks at
	local want: CFrame? = nil
	local bow, look = 0, 0
	if walks then
		want = yaw(f.at, f.at + way)
	else
		-- (another one like him, close by, both standing: a bow, once)
		if f.still > 1.2 and clock > (f.bowedAt or -99) + 24 then
			for other, o in friends do
				if other ~= ch and o.still > 1.2 and clock > (o.bowedAt or -99) + 24 and (o.at - f.at).Magnitude < 15 then
					f.bowedAt, o.bowedAt, f.to, o.to = clock, clock, o, f
					break
				end
			end
		end
		local since = clock - (f.bowedAt or -99)
		if since < 3.2 and f.to then
			want = yaw(f.at, f.to.at)
			bow = if since > 0.7 then math.clamp(sin(math.clamp((since - 0.7) / 1.9, 0, 1) * pi) * 1.5, 0, 1) else 0
		else
			local beat = (clock * 0.21 + f.seed) % 4
			if beat < 1.7 then
				want = yaw(f.at, f.at + ahead) -- (the way you look)
			elseif beat < 2.9 then
				want = yaw(f.at, here)
				look = math.clamp(sin((beat - 1.7) / 1.2 * pi) * 1.6, 0, 1) -- (up at you)
			else
				want = yaw(f.at, f.at + ahead + side * sin((beat - 2.9) * 5.7) * 1.2)
			end
		end
	end
	if want then
		f.face = f.face:Lerp(want, 1 - math.exp(-dt * (if walks then 9 else 4)))
	end
	f.bow += (bow - f.bow) * (1 - math.exp(-dt * 9))
	f.look += (look - f.look) * (1 - math.exp(-dt * 5))
	local drawn = ch:GetAttribute("WeaponFamily") ~= nil and ch:GetAttribute("Sheathed") ~= true and f.still > 0.3 and f.bow < 0.1
	f.hold += ((if drawn then 0.8 else 0) - f.hold) * (1 - math.exp(-dt * 6))
	-- (he gets up out of the ground the first second)
	local up = math.clamp((clock - f.rose) / 0.55, 0, 1)
	up = 1 - (1 - up) * (1 - up)
	local lift = (up - 1) * SmallFriend.TALL * 1.05 + abs(sin(f.step)) * 0.7 * f.hop
	f.me.place(F(f.at.X, f.y + lift, f.at.Z) * f.face * A(-0.42 * f.bow + 0.24 * f.look, 0, 0), { t = clock, step = f.step, pace = f.pace, hold = f.hold, awake = 1, wake = 1 })
	f.shown = true
end

local function away(f: any)
	if f.shown then
		f.shown = false
		f.me.place(FAR, { t = 0 })
	end
end

function SmallFriend.step(dt: number)
	clock += dt
	local eye = Workspace.CurrentCamera and Workspace.CurrentCamera.CFrame.Position
	if not eye then
		return
	end
	-- who has one: twice a second
	if clock >= lookAt_ then
		lookAt_ = clock + 0.5
		local few = low()
		local near = if few then SmallFriend.NEAR_LOW else SmallFriend.NEAR
		local list = {}
		for _, p in Players:GetPlayers() do
			local ch = p.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if root and ch.Parent and kindOf(ch) then
				local d = (root.CFrame.Position - eye).Magnitude
				if p == Players.LocalPlayer or d < near then
					table.insert(list, { ch = ch, root = root, d = if p == Players.LocalPlayer then -1 else d })
				end
			end
		end
		table.sort(list, function(a, b)
			return a.d < b.d
		end)
		local keep = {}
		for i = 1, math.min(#list, if few then SmallFriend.MOST_LOW else SmallFriend.MOST) do
			local q = list[i]
			keep[q.ch] = true
			if not friends[q.ch] then
				come(q.ch, q.root)
			end
		end
		for ch in friends do
			if not keep[ch] then
				leave(ch)
			end
		end
	end
	if next(friends) == nil then
		return
	end
	local C = client("Cinematics")
	local film = C ~= nil and C.showing ~= nil and C.showing()
	for ch, f in friends do
		local root = ch.Parent and ch:FindFirstChild("HumanoidRootPart")
		local hum = root and ch:FindFirstChildOfClass("Humanoid")
		if not root or not hum then
			leave(ch)
		elseif film or hum.SeatPart or hum.Health <= 0 or ch:GetAttribute("Riding") or ch:GetAttribute("Mounted") then
			away(f)
			f.was, f.rose = nil, clock
		else
			move(ch, f, root, hum, dt)
		end
	end
end

function SmallFriend.start()
	if started then
		return
	end
	started = true
	folder = Instance.new("Folder")
	folder.Name = "SmallFriends"
	folder.Parent = Workspace
	local broke = 0
	RunService.RenderStepped:Connect(function(dt)
		if broke > 5 then
			return -- (never an error every frame)
		end
		local ok, why = pcall(SmallFriend.step, math.min(dt, 0.1))
		if not ok then
			broke += 1
			warn("[SmallFriend] " .. tostring(why))
			for ch in friends do
				pcall(leave, ch)
			end
		end
	end)
end

return SmallFriend
