--[[
	WHO WALKS BEHIND YOU (BitLeveling, client). Some things you wear bring somebody small with them: put on the
	Pebble Ring from Jeju and a small stone grandfather gets up and waddles after you. Everybody sees him. Take the
	ring off (or press Hide it in the gear page) and he is gone. He is only there to look at: nothing touches him, nothing
	hits him, he gives nothing the ring doesn't. The Tern's Ring from Saltwind brings a small white tern: she flies along
	over your shoulder, sits down on it when you stand, and circles over you when you draw. The Lid Ring from Kettlehorn
	brings the kettle pup (client/SmallPup): it trots after you, and when you stand it taps.

	THE STONE GRANDFATHER
	  you walk      he comes along behind you, from one edge of his foot to the other; you run, he hops
	  you stop      he stops beside you, looks where you look, looks up at you, and round
	  you draw      he puts his hands up too
	  two of them   that meet bow to each other
	  a ride, a film, a fall: he waits out of sight

	Read from the body itself (attribute "Wearables", server/HunterLive: "ring=wr_...,ear=wr_..."; "~" behind a name:
	hidden), so it needs no message of its own. The nearest few only, and yours before all others.

		SmallFriend.start()
		SmallFriend.list() -> { [body] = friend }, and who comes with a second ring     (tests)
		SmallFriend.KIND                              what is worn -> who comes
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local SmallFriend = {}
SmallFriend.KIND = { wr_little_grandfather = "stone", wr_little_tern = "tern", wr_kettle_pup = "pup" }
SmallFriend.MOST, SmallFriend.MOST_LOW = 6, 2 -- (at once, on one screen)
SmallFriend.NEAR, SmallFriend.NEAR_LOW = 120, 70 -- (studs from the camera)
SmallFriend.TALL = 2.4

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, abs, pi = math.sin, math.abs, math.pi
local FAR = F(0, -900, 0)
local FLAT = V(1, 0, 1)

local friends: { [any]: any } = {}
local second: { [any]: any } = {} -- (two such rings on: who comes with the other one)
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
function SmallFriend.list(): (any, any)
	return friends, second
end

-- who comes with what this body wears: one, or two
local function kindsOf(ch: any): { string }
	local list = {}
	local worn = ch and ch:GetAttribute("Wearables")
	if type(worn) ~= "string" or worn == "" then
		return list
	end
	for one in string.gmatch(worn, "[^,]+") do
		local id, hidden = string.match(one, "=([%w_]+)(~?)")
		local kind = id and hidden == "" and SmallFriend.KIND[id]
		if kind and not table.find(list, kind) then
			table.insert(list, kind)
		end
	end
	return list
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

local function leave(ch: any, from: any)
	local f = from[ch]
	from[ch] = nil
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

-- THE TERN: white, a black cap, a red beak, a tail like a pair of scissors. place(cf, o): cf looks along -Z; o.fold 0..1
-- (wings on her back), o.beat -1..1 (where a wingbeat is), o.turn (her head), o.t
local function bird(K: any): any
	local rgb = Color3.fromRGB
	local WHITE_, GREY, CAP, RED = rgb(248, 249, 250), rgb(176, 188, 204), rgb(34, 36, 46), rgb(226, 74, 48) -- art: a tern
	local me: any = { parts = {} }
	local function add(size: Vector3, color: Color3, egg: boolean?): any
		local p = if egg then K.egg(size, FAR, color) else K.part(size, FAR, color)
		table.insert(me.parts, { p = p })
		return p
	end
	local body, breast = add(V(0.5, 0.46, 1.15), WHITE_, true), add(V(0.42, 0.42, 0.6), WHITE_, true)
	local head, cap, beak = add(V(0.4, 0.38, 0.44), WHITE_, true), add(V(0.38, 0.22, 0.44), CAP, true), add(V(0.07, 0.07, 0.3), RED)
	local eyes, tail, legs, wings = {}, {}, {}, {}
	for s = -1, 1, 2 do
		eyes[s] = add(V(0.06, 0.08, 0.08), rgb(255, 255, 255), true) -- art: a glint in her eye
		tail[s] = add(V(0.13, 0.05, 0.75), GREY)
		legs[s] = add(V(0.06, 0.26, 0.06), RED)
		wings[s] = { a = add(V(0.95, 0.07, 0.5), GREY, true), b = add(V(1, 0.06, 0.34), GREY:Lerp(CAP, 0.18), true) }
	end
	function me.place(cf: CFrame, o: any)
		local fold, beat, turn = o.fold or 0, o.beat or 0, o.turn or 0
		body.CFrame = cf * A(0.18 * fold, 0, 0)
		breast.CFrame = cf * F(0, 0.03, -0.3)
		local neck = cf * F(0, 0.2 + 0.1 * fold, -0.56) * A(0, turn, 0)
		head.CFrame = neck
		cap.CFrame = neck * F(0, 0.1, 0.03)
		beak.CFrame = neck * F(0, -0.02, -0.34)
		for s = -1, 1, 2 do
			eyes[s].CFrame = neck * F(s * 0.17, 0.04, -0.12)
			tail[s].CFrame = cf * F(s * 0.07, 0, 0.8) * A(0.05, s * 0.2 * (1 - 0.7 * fold), 0)
			legs[s].CFrame = if fold > 0.5 then cf * F(s * 0.12, -0.32, 0) else cf * F(s * 0.1, -0.16, 0.42) * A(1.4, 0, 0)
			local w = wings[s]
			-- (open: out to the side and beating; folded: back along her body, tips crossed over the tail)
			local up = 0.1 + 0.6 * beat
			local open_ = cf * F(s * 0.2, 0.1, -0.12) * A(0, 0, s * up)
			local shut = cf * F(s * 0.23, 0.08, -0.1) * A(0.1, s * -1.42, 0)
			local root = open_:Lerp(shut, fold)
			w.a.CFrame = root * F(s * 0.45, 0, 0)
			w.b.CFrame = root * F(s * 0.85, 0, 0.03) * A(0, -s * 0.3 * (1 - fold), s * (0.15 - 0.55 * beat) * (1 - fold)) * F(s * 0.42, 0, 0)
		end
	end
	return me
end

local function come(ch: any, root: any, kind: string, into: any): any
	if kind == "tern" then
		local f = { kind = kind, me = bird(kit()), at = (root.CFrame * F(9, 9, 9)).Position, face = root.CFrame.Rotation, still = 0, perch = 0, wing = 0, seed = (string.len(ch.Name) * 1.7) % 7, rose = clock }
		into[ch] = f
		return f
	end
	local Maker = client(if kind == "pup" then "SmallPup" else "JejuFilm")
	if not Maker then
		return nil
	end
	-- (the second one of two walks on your other side)
	local side = if into == second then -1 else 1
	local at = (root.CFrame * F(-2.8 * side, -3, 2.6)).Position
	local f = { kind = kind, side = side, me = if kind == "pup" then Maker.new(kit()) else Maker.sixth(kit(), SmallFriend.TALL, true), at = at, floor = at.Y, y = at.Y, face = root.CFrame.Rotation, step = 0, pace = 0, hold = 0, hop = 0, bow = 0, look = 0,
		rose = clock, still = 0, seed = (string.len(ch.Name) * 1.7 + (string.byte(ch.Name) or 0)) % 7 }
	into[ch] = f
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

local function move(ch: any, f: any, root: any, dt: number)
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
	local goal = here + side * 2.7 * (f.side or 1) + ahead * (if f.still > 0.35 then -0.4 else -3)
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
				if other ~= ch and o.kind == "stone" and o.still > 1.2 and clock > (o.bowedAt or -99) + 24 and (o.at - f.at).Magnitude < 15 then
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
	f.me.place(F(f.at.X, f.y + lift, f.at.Z) * f.face * A(-0.42 * f.bow + 0.24 * f.look, 0, 0), { t = clock, step = f.step, pace = f.pace, hold = f.hold, awake = 1, wake = 1, still = f.still })
	f.shown = true
end

local function fly(ch: any, f: any, root: any, dt: number)
	local body = root.CFrame
	local here = body.Position
	local was = f.was or here
	f.was = here
	f.fast = (f.fast or 0) + (((here - was) * FLAT).Magnitude / math.max(dt, 1 / 240) - (f.fast or 0)) * (1 - math.exp(-dt * 6))
	local drawn = ch:GetAttribute("WeaponFamily") ~= nil and ch:GetAttribute("Sheathed") ~= true
	f.still = if f.fast > 1.5 or drawn then 0 else f.still + dt
	local seat = body * F(1.42, 1.5, 0.05)
	local t = clock + f.seed
	local goal
	if f.still > 2.2 then
		goal = seat.Position -- (she comes down on your shoulder)
	elseif drawn then
		goal = here + V(math.cos(t * 1.7) * 3.6, 4.6 + 0.4 * sin(t * 2.3), math.sin(t * 1.7) * 3.6)
	else
		goal = (body * F(2 + 0.4 * sin(t * 0.9), 2.7 + 0.35 * sin(t * 1.6), 1 + 0.5 * sin(t * 0.7))).Position
	end
	if (goal - f.at).Magnitude > 60 then
		f.at = goal + V(0, 5, 0) -- (a lift, a Gate, a boat)
	end
	local before = f.at
	f.at = f.at:Lerp(goal, 1 - math.exp(-dt * (if f.still > 2.2 then 3.2 else 5)))
	local sits = f.still > 2.2 and (goal - f.at).Magnitude < 0.5
	f.perch += ((if sits then 1 else 0) - f.perch) * (1 - math.exp(-dt * 7))
	local v = (f.at - before) / math.max(dt, 1 / 240)
	local want: CFrame = body.Rotation
	if not sits and (v * FLAT).Magnitude > 2.5 then
		want = (yaw(before, f.at) or want) * A(math.clamp(v.Y * 0.05, -0.5, 0.5), 0, 0)
	elseif sits then
		want = want * A(0, 0.35 * sin(t * 0.5), 0)
	end
	f.face = f.face:Lerp(want, 1 - math.exp(-dt * 7))
	-- (beating when she climbs or hurries, gliding now and then)
	local works = v.Y > 1.5 or f.fast > 18 or (t * 0.35) % 1 < 0.6 or f.still > 2.2
	f.wing += ((if works then sin(t * 15) else 0.2) - f.wing) * (1 - math.exp(-dt * 26))
	local p = f.at:Lerp(seat.Position, if sits then f.perch else 0)
	local look = if sits then (if (t * 0.23) % 1 < 0.5 then 0.9 * sin(t * 1.3) else 0) else 0
	f.me.place(F(p) * f.face, { fold = f.perch, beat = f.wing, turn = look, t = clock })
	f.shown = true
end

local function away(f: any)
	if f.shown then
		f.shown = false
		f.me.place(FAR, { t = 0 }) -- (each kind of friend knows how to be nowhere)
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
			local kinds = if root and ch.Parent then kindsOf(ch) else {}
			local d = if #kinds > 0 then (root.CFrame.Position - eye).Magnitude else 0
			for i, kind in kinds do
				if i <= 2 and (p == Players.LocalPlayer or d < near) then
					table.insert(list, { ch = ch, root = root, kind = kind, d = (if p == Players.LocalPlayer then -2 else d) + (i - 1) * 0.5, into = if i == 1 then friends else second })
				end
			end
		end
		table.sort(list, function(a, b)
			return a.d < b.d
		end)
		local keep: { [any]: any } = { [friends] = {}, [second] = {} }
		for i = 1, math.min(#list, if few then SmallFriend.MOST_LOW else SmallFriend.MOST) do
			local q = list[i]
			local into = q.into
			keep[into][q.ch] = true
			if into[q.ch] and into[q.ch].kind ~= q.kind then
				leave(q.ch, into) -- (another ring)
			end
			if not into[q.ch] then
				come(q.ch, q.root, q.kind, into)
			end
		end
		for from, them in keep do
			for ch in from do
				if not them[ch] then
					leave(ch, from)
				end
			end
		end
	end
	if next(friends) == nil then
		return
	end
	local C = client("Cinematics")
	local film = C ~= nil and C.showing ~= nil and C.showing()
	for _, from in { friends, second } do
		for ch, f in from do
			local root = ch.Parent and ch:FindFirstChild("HumanoidRootPart")
			local hum = root and ch:FindFirstChildOfClass("Humanoid")
			if not root or not hum then
				leave(ch, from)
			elseif film or hum.SeatPart or hum.Health <= 0 or ch:GetAttribute("Riding") or ch:GetAttribute("Mounted") then
				away(f)
				f.was, f.rose = nil, clock
			else
				(if f.kind == "tern" then fly else move)(ch, f, root, dt)
			end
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
			for _, from in { friends, second } do
				for ch in from do
					pcall(leave, ch, from)
				end
			end
		end
	end)
end

return SmallFriend
