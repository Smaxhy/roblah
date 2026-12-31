--[[
	THE PLACES PLAYERS OWN, AS THIS CLIENT SEES THEM ON THEIR LOTS. The server puts down one block and one
	door on each lot, the same for everybody (Hunter/PlaceLook.solid), and says who owns what
	(ReplicatedStorage.HunterPlaces, server/HunterLive/PlaceRooms). Each client draws a lot by one rule,
	and the server uses the same one for whose inside the door leads to:

		your own building if you have one there
		else the finest on this server (the highest tier, then the lowest UserId), its owner's name on it
		else boards, with what it costs

	Near: the whole building. Farther: fewer parts, then the far version (under 200 triangles), then
	nothing, by the player's own graphics level. Nothing here can be bumped into, except the walls that
	stand where the server's block does: they stop your camera, which looks through what is unseen.

	Coming out of a door, the camera looks along the street (PlaceSets.lookOut).

	Inside, it hides the prompts of the work that isn't next and puts a mark over the one that is
	(attributes PlaceStep, PlaceInside: the server's).

		PlaceSets.start()      PlaceSets.whose(lot id, rows, me) -> row?, tier
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Tags = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildLogo = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("GuildLogo")) :: any

local PlaceSets = {}

-- { whole building within, fewer parts within, far version within }
PlaceSets.RANGE = { low = { 0, 80, 320 }, medium = { 0, 150, 520 }, high = { 150, 150, 900 } }

local PlaceLook: any, HomeLook: any, Assets: any, Money: any, HomeDefs: any = nil, nil, nil, nil, nil
local lots: { [string]: any } = {}
local prompts: { [string]: ProximityPrompt } = {}
local steps: { [ProximityPrompt]: boolean } = {}

-- "cafe=2,0;studio=1,1766500000" -> { cafe = { tier, works }, ... }
function PlaceSets.read(text: any): { [string]: any }
	local out = {}
	for id, tier, works in string.gmatch(if type(text) == "string" then text else "", "([%w_]+)=(%d+),(%d+)") do
		out[id] = { tier = tonumber(tier), works = tonumber(works) }
	end
	return out
end
-- rows: { { user = number, owner = string, crest = Color3, owns = read(...) } }
function PlaceSets.whose(id: string, rows: { any }, me: number): (any?, any?)
	local best, own = nil, nil
	for _, r in rows do
		local o = r.owns[id]
		if o then
			if r.user == me then
				return r, o
			end
			if not own or o.tier > own.tier or (o.tier == own.tier and r.user < best.user) then
				best, own = r, o
			end
		end
	end
	return best, own
end

local function nameOf(id: string): string
	local d = Assets and Assets.BY_ID and Assets.BY_ID[id]
	return if d then d.name elseif HomeDefs and HomeDefs[id] then HomeDefs[id].name else "A place"
end
local function priceOf(id: string): string
	local d = Assets and Assets.BY_ID and Assets.BY_ID[id]
	local n = if d then d.tiers and d.tiers[1] and d.tiers[1].price else HomeDefs and HomeDefs[id] and HomeDefs[id].price
	return if n and Money then Money.say(n) else ""
end
local function now(): number
	local ok, t = pcall(function()
		return workspace:GetServerTimeNow()
	end)
	return if ok then t else os.time()
end

local function clear(s: any)
	if s.set then
		s.set.model:Destroy()
	end
	s.set, s.key = nil, nil
end

local function draw(id: string, s: any, kind: string?, row: any?, own: any?)
	local works = own ~= nil and own.works > now()
	local key = if kind then table.concat({ kind, row and row.user or 0, own and own.tier or 0, tostring(works), tostring(own ~= nil and own.rent == true), tostring(row and row.logo), row and row.finish or 0 }, "|") else nil
	if s.key == key then
		return false
	end
	clear(s)
	s.key = key
	if kind then
		if string.sub(id, 1, 5) == "home_" then
			-- (a home always stands: somebody's, or for sale. One with only a room of it rented
			-- keeps its sign, and says it is your door too)
			local whose_ = row and own and not own.rent
			s.set = HomeLook.outside(workspace, s.at, id, if whose_ then own.tier else 1, {
				detail = kind, works = works, name = nameOf(id), owner = if row and own then row.owner else nil, crest = row and row.crest, rent = own ~= nil and own.rent == true or nil, finish = if whose_ then row.finish else 0,
				sale = if whose_ then nil elseif own then nil else "FOR SALE\n" .. priceOf(id),
			})
		elseif row and own then
			s.set = PlaceLook.outside(workspace, s.at, id, own.tier, { detail = kind, works = works, name = nameOf(id), owner = row.owner, crest = row.crest })
		else
			s.set = { model = PlaceLook.fence(workspace, s.at, { id = id, detail = kind, text = "FOR SALE\n" .. nameOf(id) .. "\n" .. priceOf(id) }), moving = {} }
		end
		-- (the banners at a guild member's own door carry their guild's logo)
		if row and own and not own.rent and row.logo and kind ~= "far" then
			for _, p in s.set.model:GetDescendants() do
				if p:IsA("BasePart") and p.Name == "Banner" then
					p.Color = GuildLogo.cloth(row.logo):Lerp(Color3.new(0, 0, 0), 0.35) -- art: cloth in shade under its own logo
					GuildLogo.on(p, Enum.NormalId.Back, row.logo, 110)
				end
			end
		end
		-- (what this client built itself is dressed as such: client/KitDresser)
		s.set.model:SetAttribute("ClientScene", true)
	end
	return true
end

local function rowsNow(pub: Instance): { any }
	local rows = {}
	for _, f in pub:GetChildren() do
		local user = tonumber(f.Name)
		if user then
			local text = f:GetAttribute("Owns")
			local owns = PlaceSets.read(text)
			-- (your rented room is in the first house: that is your door, nobody else's)
			local me = Players.LocalPlayer
			if me and me.UserId == user and type(text) == "string" and string.find(text, ";rent", 1, true) then
				owns.home_rooftop = { tier = 1, works = 0, rent = true }
			end
			table.insert(rows, { user = user, owner = f:GetAttribute("Owner") or "a Hunter", crest = f:GetAttribute("Crest"), logo = f:GetAttribute("Logo"), finish = tonumber(f:GetAttribute("Finish")) or 0, owns = owns })
		end
	end
	return rows
end

-- (one building drawn a look: a phone never builds a street in one frame)
local function look(pub: Instance, eye: Vector3)
	local me = Players.LocalPlayer
	local range = PlaceSets.RANGE[me and me:GetAttribute("Graphics")] or PlaceSets.RANGE.medium
	local rows = rowsNow(pub)
	local near = {}
	for id, s in lots do
		s.d = (s.at.Position - eye).Magnitude
		table.insert(near, id)
	end
	table.sort(near, function(a, b)
		return lots[a].d < lots[b].d
	end)
	for _, id in near do
		local s = lots[id]
		local row, own = PlaceSets.whose(id, rows, if me then me.UserId else 0)
		s.row, s.own = row, own
		-- (it lets go a little farther out than it takes hold: no flicker at the line)
		local at = string.match(s.key or "", "^(%a+)")
		local kind = if s.d <= range[1] + (if at == "full" then 14 else 0) then "full" elseif s.d <= range[2] + (if at == "full" or at == "lite" then 14 else 0) then "lite" elseif s.d <= range[3] + (if at then 20 else 0) then "far" else nil
		local p = prompts[id]
		if p and p.Parent then
			local mine = row ~= nil and me ~= nil and row.user == me.UserId
			p.ActionText = if row then "Go in" else "Look at the price"
			p.ObjectText = if mine and own and own.rent then "Your rented room" elseif mine then nameOf(id) elseif row then row.owner .. "'s " .. nameOf(id) else nameOf(id)
		end
		if draw(id, s, kind, row, own) and kind then
			return
		end
	end
end

-- ── the work inside ──
local mark: any = nil
local function work()
	local me = Players.LocalPlayer
	local turn = me and me:GetAttribute("PlaceStep")
	local at: BasePart? = nil
	for p in steps do
		if not p.Parent then
			steps[p] = nil
			continue
		end
		local on = turn ~= nil and p:GetAttribute("Step") == turn
		if p.Enabled ~= on then
			p.Enabled = on
		end
		-- (two rooms can stand at once: the nearer one is yours)
		if on and p.Parent:IsA("BasePart") then
			local host = p.Parent :: BasePart
			local ch = me.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and (root.Position - host.Position).Magnitude < 120 then
				at = host
			end
		end
	end
	if not at then
		if mark then
			mark:Destroy()
			mark = nil
		end
		return
	end
	if not mark then
		local m = Instance.new("Part")
		m.Name = "StepMark"
		m.Anchored, m.CanCollide, m.CanTouch, m.CanQuery, m.CastShadow = true, false, false, false, false
		m.Size = Vector3.new(0.7, 0.7, 0.7)
		m.Color = Color3.fromRGB(236, 206, 140) -- art: the light over the next bit of work
		m.Material = Enum.Material.Neon
		m.Parent = workspace
		mark = m
	end
	local host = at :: BasePart
	mark.CFrame = CFrame.new(host.Position + Vector3.new(0, host.Size.Y / 2 + 1.8 + math.sin(os.clock() * 3) * 0.25, 0)) * CFrame.Angles(math.rad(45), os.clock() * 1.4, math.rad(35))
end

-- ── out of the door ──
-- your camera keeps the way it looked indoors: that could be straight out of the house, with your own wall at its back.
-- So it is turned once, more than half away from straight out, to the side with more street before you and room behind
-- cast(from, way) -> how far it is free, or nil: all the way
function PlaceSets.lookOut(cf: CFrame, cast: (Vector3, Vector3) -> number?): Vector3
	local head = cf.Position + Vector3.new(0, 1.5, 0)
	local best, most = cf.LookVector, -1
	for _, side in { 1, -1 } do
		local way = (cf * CFrame.Angles(0, side * math.rad(62), 0)).LookVector
		local room = math.min(60, cast(head, way * 60) or 60) + 6 * math.min(14, cast(head, way * -14) or 14)
		if room > most then
			best, most = way, room
		end
	end
	return best
end
-- where you stand before the door you just came out of, or nil
function PlaceSets.doorstep(pos: Vector3): CFrame?
	for id, s in lots do
		if (s.at.Position - pos).Magnitude < 60 then
			local cf = (if HomeLook.SIZE[id] then HomeLook else PlaceLook).street(s.at, id)
			if (cf.Position - pos).Magnitude < 6 then
				return cf
			end
		end
	end
	return nil
end
local indoors, since = false, 0
local function comeOut(dt: number)
	local me = Players.LocalPlayer
	local ch = me and me.Character
	if ch and ch:GetAttribute("AtHome") == true then
		indoors, since = true, 0
		return
	elseif not indoors then
		return
	end
	since += dt
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local cf = if root and root:IsA("BasePart") then PlaceSets.doorstep(root.CFrame.Position) else nil
	-- (off to somewhere else, or it takes too long: it is left as it is)
	-- (a film that is on has the camera: after it)
	local cam = workspace.CurrentCamera
	local free = cam ~= nil and cam.CameraType == Enum.CameraType.Custom
	indoors = since < 6 and not (cf and free)
	if cf and free then
		local not_ = RaycastParams.new()
		not_.FilterType = Enum.RaycastFilterType.Exclude
		not_.FilterDescendantsInstances = { ch :: any }
		not_.RespectCanCollide = true
		local way = PlaceSets.lookOut(cf, function(from: Vector3, go: Vector3): number?
			local hit = workspace:Raycast(from, go, not_)
			return if hit then (hit.Position - from).Magnitude else nil
		end)
		local head = cf.Position + Vector3.new(0, 1.5, 0)
		cam.CFrame = CFrame.lookAt(head - way * 12 + Vector3.new(0, 2.4, 0), head)
	end
end

function PlaceSets.start()
	local ok = pcall(function()
		local LS = ReplicatedStorage:WaitForChild("LifeSim")
		PlaceLook = require(LS:WaitForChild("Hunter"):WaitForChild("PlaceLook")) :: any
		local G = LS:WaitForChild("Games"):WaitForChild("BitLeveling")
		HomeLook = require(LS:WaitForChild("Hunter"):WaitForChild("HomeLook")) :: any
		HomeDefs = require(G:WaitForChild("Homes")) :: any
		Assets = require(G:WaitForChild("Assets")) :: any
		Money = require(LS:WaitForChild("Engine"):WaitForChild("Money")) :: any
	end)
	if not ok then
		return
	end
	local function tagged(tag: string, add: (any) -> ())
		for _, p in Tags:GetTagged(tag) do
			add(p)
		end
		Tags:GetInstanceAddedSignal(tag):Connect(add)
	end
	tagged("PlaceDoor", function(p)
		prompts[p:GetAttribute("Place") or ""] = p
	end)
	tagged("PlaceStep", function(p)
		steps[p] = true
	end)
	local pub: Instance? = nil
	task.spawn(function()
		pub = ReplicatedStorage:WaitForChild("HunterPlaces")
		for name, at in (pub :: Instance):GetAttributes() do
			if string.sub(name, 1, 3) == "at_" and typeof(at) == "CFrame" then
				lots[string.sub(name, 4)] = { at = at }
			end
		end
	end)
	local slow = 0
	RunService.Heartbeat:Connect(function(dt: number)
		slow += dt
		if slow >= 0.3 then
			slow = 0
			local cam = workspace.CurrentCamera
			if cam and pub then
				look(pub, cam.CFrame.Position)
			end
		end
		if next(steps) then
			work()
		end
		comeOut(dt)
	end)
end

PlaceSets.lots, PlaceSets.look, PlaceSets.work = lots, look, work
return PlaceSets
