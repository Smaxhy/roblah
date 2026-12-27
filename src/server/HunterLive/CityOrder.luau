--[[
	HOW THE STREETS ARE (BitLeveling, server). Each part of the walked city is calm, uneasy or in chaos,
	and looks it. Two things do that to a street: a Gate that broke in it while you were all here, and a
	Gate that somebody who walks here let go in their own life (life.fo, Games/BitLeveling/Fallout: its
	place in this city is CityOrder.home).

	  calm     as always
	  uneasy   fewer people out, crowd barriers along the pavement, the nearest shops shut, two of a
	           guild's people walking the street
	  chaos    hardly anybody out, a street full of wreckage that cars go round (Events.wreck), more
	           barriers, burnt ground that still smokes, shops shut all round, four of them; and after dark
	           the street is nearly empty. When it's quieter the repair crew comes and clears it piece by piece

	  given up (Fallout.given: Gate after Gate that somebody here let break in one district of their life)
	           whatever else it is: fenced off along the kerbs, every shop round it shut, hardly anybody out,
	           a patrol; it doesn't get better by itself. So many Gates cleared, here or in their life, open it

	It gets better by itself, slowly, and at once with every Gate that's cleared there, by anybody. One
	you cleared yourself calms your own life's city too, and the people there are alive because of you
	(Fallout.live). Nobody is blamed for a street that broke while they were asleep or somewhere else.

		CityOrder.install(L) -> O    one of HunterLive's city modules (L.S, sim, Npcs, Map, walking, lifeOf, incidents, events)
		O.level(id) -> 0 | 1 | 2     how that part of the city is; O.area(id) the rest of it
		O.people(id) -> number       the share of its people who are out (StreetLife)
		O.shake(id, n, why?, at?)    worse (n over 0) or better
		O.broke(inc), O.over(inc, outcome, who), O.hold(at)    Events: a break began, how it ended, and
		                             whether the repair crew has to wait
		O.gateEnd(inst, outcome)     a walked Gate ended (init's hooks)
		O.stake(life, inc)           a live Gate's card: who lives there, and whether somebody else would go
		O.leave(player, inc)         they left it to others: by the odds the card told them somebody goes, or
		                             nobody does and it breaks. Whoever left it hears how it ended (O.gone,
		                             from init's endIncident), and it stays in their life like one they let go there
		O.step(now)                  once a second
		CityOrder.home(place) -> id  where in this city a life's Gate was
	Clients read it from ReplicatedStorage.BitLevelingCity.Districts.<id>: Streets (0, 1, 2), StreetsLine,
	the words under its name when you walk in (client/CityHud), and StreetsAt, the place: in chaos there
	is smoke in the air round it (client/WorldLight). No window, nothing to press.
]]
local CityOrder = {
	BREAK = { 36, 40, 46, 52, 68, 84 }, -- how much a break shakes its street, by rank (uneasy from 25, chaos from 60)
	CLEAR = { 9, 11, 14, 18, 24, 32 }, -- and how much a cleared Gate calms it
	HELD = 0.6, -- a break the Hunters here ended themselves takes this share of it back at once
	SHARED = 0.5, -- somebody else cleared one where a Gate of your life broke: this share helps your city too
	HEAL = 1 / 14, -- what goes by itself in a second (from chaos to calm in about twelve minutes)
	PEOPLE = { [0] = 1, 0.6, 0.28 },
	DARK = 0.4, -- (in chaos nobody stays out after nine)
	LOOK = { [0] = { posts = 0, burnt = 0, shops = 0, patrol = 0 }, { posts = 4, burnt = 0, shops = 110, patrol = 2 }, { posts = 8, burnt = 2, shops = 220, patrol = 4, wreck = true } },
	-- streets that are given up: at least this much of it (no more pieces than in chaos: a phone draws them
	-- too), and this few people at the most
	GIVEN = { posts = 8, shops = 300, patrol = 2, people = 0.22 },
	-- a Gate you leave to others: how full each part of the city is (how many live there, and how many it
	-- costs), how long one nobody goes to still holds, how often a big one spreads, and how long before the
	-- end the one you know near it rings
	POP = { downtown = 0.95, market = 0.85, southbank = 0.7, newtown = 0.65, hillside = 0.6, harbor = 0.42, river = 0.4, park = 0.35 },
	HOLDS = { 42, 70 },
	SPREAD = 0.35,
	RINGS = 26,
	WRECKS = 2, -- streets with wreckage at once, a break's own among them
	RING = 30, -- studs round the wreckage that nobody walks into
	SHUT = 42, -- a road this near it is shut to cars (its pieces lie that far out, and a car is wide)
	NEAR = 460, -- studs: somebody this near, and the street is dressed for them
	FAR = 700, -- nobody this near, and it's put away again
	UNSEEN = 240, -- somebody of a patrol, or a citizen who makes room for them, only comes and goes this far from everybody
	REACH = 95, -- how far from the place a patrol walks
	CROWD = 8, -- with this many players round it already, two of a guild are enough (and a phone draws less)
	LINES = {
		"Uneasy since {gate} broke. Every Gate cleared here helps.",
		"In chaos since {gate} broke. Every Gate cleared here helps.",
		plain = { "Uneasy. Every Gate cleared here helps.", "In chaos. Every Gate cleared here helps." },
		given = { "Given up. One more Gate cleared here opens it again.", "Given up. {n} more Gates cleared here open it again." },
	},
}
-- which part of the city a place in a life is like
local LIKE = {
	{ "market", { "market", "fish", "arcade", "shop", "stall", "food", "passage", "bakery" } },
	{ "harbor", { "harbor", "harbour", "dock", "port", "warehouse", "yard", "container", "factory", "crane", "ship" } },
	{ "river", { "river", "bridge", "bank", "canal", "ferry", "pier", "beach", "quay" } },
	{ "park", { "park", "garden", "zoo", "field", "stadium", "forest", "hill" } },
	{ "southbank", { "school", "campus", "university", "library", "playground", "nursery" } },
	{ "newtown", { "site", "tower block", "estate", "new town", "suburb", "housing" } },
	{ "downtown", { "office", "station", "plaza", "square", "hotel", "mall", "bank", "city hall", "tower" } },
	{ "hillside", { "apartment", "alley", "lane", "temple", "stairs", "roof" } },
}
local AREAS = { "market", "hillside", "harbor", "southbank", "newtown", "downtown", "river", "park" }

local function djb(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 4294967296
	end
	return h
end
function CityOrder.home(place: any): string
	local s = string.lower(tostring(place))
	for _, row in LIKE do
		for _, word in row[2] :: { string } do
			if string.find(s, word, 1, true) then
				return row[1] :: string
			end
		end
	end
	return AREAS[djb(s) % #AREAS + 1]
end

local function flat(a: Vector3, b: Vector3): number
	local x, z = a.X - b.X, a.Z - b.Z
	return math.sqrt(x * x + z * z)
end

function CityOrder.install(L: any): any
	local S, sim, Npcs, Map, walking = L.S, L.sim, L.Npcs, L.Map, L.walking
	local Fallout = sim.pack.fallout
	local City = require(script.Parent:WaitForChild("CityLife")) :: any
	local Folk = require(script.Parent:WaitForChild("GuildFolk")) :: any
	local rng = Random.new()
	local O: any = { areas = {}, count = { dressed = 0, patrols = 0 } }
	local lent = 0 -- (citizens who made room for a patrol)

	local function area(id: string): any
		local a = O.areas[id]
		if not a then
			a = { id = id, u = 0, life = 0, level = 0, parts = {}, patrol = {} }
			O.areas[id] = a
		end
		return a
	end
	O.area = area
	function O.level(id: any): (number, any)
		local a = O.areas[id]
		return if a then a.level else 0, a
	end
	function O.people(id: any): number
		local n = O.level(id)
		local clock = City.clock or 12
		local a = O.areas[id]
		return math.min(CityOrder.PEOPLE[n], if a and a.given then CityOrder.GIVEN.people else 1) * (if n == 2 and (clock >= 21 or clock < 5) then CityOrder.DARK else 1)
	end
	local function levelOf(u: number): number
		return if Fallout then Fallout.level(u) else (if u >= 60 then 2 elseif u >= 25 then 1 else 0)
	end

	-- ── who is about ──
	local function people(): { Vector3 }
		local out = {}
		for player, w in walking do
			local root = not w.dungeon and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and not player.Character:GetAttribute("AtHome") then
				table.insert(out, root.CFrame.Position)
			end
		end
		return out
	end
	local function gap(at: Vector3, list: { Vector3 }): number
		local best = math.huge
		for _, p in list do
			best = math.min(best, flat(p, at))
		end
		return best
	end

	-- ── what the street looks like ──
	local folder: Instance? = nil
	local function home(): Instance
		if folder and folder.Parent then
			return folder
		end
		local f = Instance.new("Folder")
		f.Name = "Streets"
		f.Parent = (Npcs.folder and Npcs.folder.Parent) or workspace
		folder = f
		return f
	end
	local function piece(a: any, role: string, props: any): BasePart
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		for k, v in props do
			(p :: any)[k] = v
		end
		p:SetAttribute("WorldRole", role) -- (Hunter/WorldKit draws it)
		p:SetAttribute("Streets", a.id)
		p.Parent = home()
		table.insert(a.parts, p)
		return p
	end
	-- the gutter beside a pavement's walking line: { at, along, road } at four places along a block's
	-- side (none at a corner, where people cross, nor half way, where they do on a paved street, nor on the
	-- side where cars are parked). Between the cars' lane and the kerb.
	local function kerbs(w: Vector3): { any }
		local p = w - Map.ORIGIN
		local function off(v: number): number
			local k = math.floor((v - Map.line(0)) / Map.PITCH + 0.5)
			return v - Map.line(math.clamp(k, 0, Map.N))
		end
		local dx, dz = off(p.X), off(p.Z)
		local half = Map.ROAD / 2
		local out = {}
		for _, aside in { -30, -14, 14, 30 } do
			if dx > half and dx < half + 8 and math.abs(dz) > half + 30 then
				table.insert(out, { at = Vector3.new(w.X - dx + half - 2, w.Y - 0.7, w.Z + aside), along = Vector3.zAxis, road = -Vector3.xAxis })
			elseif math.abs(dz) > half and math.abs(dz) < half + 8 and math.abs(dx) > half + 30 then
				local s = if dz > 0 then 1 else -1
				table.insert(out, { at = Vector3.new(w.X + aside, w.Y - 0.7, w.Z - dz + s * (half - 2)), along = Vector3.xAxis, road = Vector3.new(0, 0, -s) })
			end
		end
		return out
	end
	local WHITE, ORANGE = Color3.fromRGB(238, 236, 228), Color3.fromRGB(236, 128, 44)
	local function post(a: any, k: any)
		local face = CFrame.lookAt(k.at, k.at + Vector3.new(-k.along.Z, 0, k.along.X))
		for i = -1, 1, 2 do
			piece(a, "barrier_panel", { Name = "Barrier", Size = Vector3.new(5.4, 2.8, 0.45), CFrame = face * CFrame.new(i * 2.9, 1.4, 0), Color = if i < 0 then ORANGE else WHITE, Material = Enum.Material.SmoothPlastic, CastShadow = true })
			piece(a, "traffic_cone", { Name = "Cone", Size = Vector3.new(1.1, 1.7, 1.1), CFrame = face * CFrame.new(i * 6.7, 0.85, 0), Color = ORANGE, Material = Enum.Material.SmoothPlastic })
		end
	end
	-- smoke off burnt ground: a thin column beside the kerb, a big one off the wreckage that's seen over the
	-- roofs from streets away; slow and grey, gone at the top
	local function column(mark: BasePart, big: boolean)
		pcall(function()
			local e = Instance.new("ParticleEmitter")
			e.Name = "Column"
			e.Texture = "rbxasset://textures/particles/smoke_main.dds"
			e.Rate, e.Lifetime, e.Speed = if big then 5 else 4, if big then NumberRange.new(10, 14) else NumberRange.new(7, 10), if big then NumberRange.new(8, 11) else NumberRange.new(6, 9)
			e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Right, Vector2.new(7, 7) -- (the mark lies on its side: right is up)
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, if big then 5 else 2.5), NumberSequenceKeypoint.new(1, if big then 27 else 15) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(0.12, if big then 0.5 else 0.62), NumberSequenceKeypoint.new(1, 1) })
			e.Color = ColorSequence.new(Color3.fromRGB(74, 74, 80))
			e.RotSpeed, e.Rotation = NumberRange.new(-12, 12), NumberRange.new(0, 360)
			e.Parent = mark
		end)
	end
	local function burnt(a: any, k: any)
		local d = rng:NextNumber(6.5, 8.5)
		local mark = piece(a, "scorch_mark", { Name = "Scorch", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, d, d * 0.85), CFrame = CFrame.new(k.at + k.road * 2.4 + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), math.rad(90)), Color = Color3.fromRGB(28, 24, 22), Material = Enum.Material.Slate, Transparency = 0.1 })
		for i = 1, 3 do
			local s = Vector3.new(rng:NextNumber(1.2, 2.2), rng:NextNumber(0.7, 1.3), rng:NextNumber(1.1, 2))
			piece(a, "rubble_chunk", { Name = "Rubble", Size = s, CFrame = CFrame.new(k.at + k.along * ((i - 2) * 2.4) + k.road * rng:NextNumber(0, 1.6) + Vector3.new(0, s.Y * 0.35, 0)) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, math.pi), rng:NextNumber(-0.4, 0.4)), Color = Color3.fromRGB(96, 94, 90), Material = Enum.Material.Slate, CastShadow = true })
		end
		column(mark, false)
	end

	-- ── the patrol: two or four of one guild's own people ──
	local function send(a: any)
		for i = #a.patrol, 1, -1 do
			local c = a.patrol[i]
			table.remove(a.patrol, i)
			if c.model.Parent then
				Npcs.dismiss(c)
			end
		end
	end
	local function guild(a: any): any
		local g = Map.GUILDS[djb(a.id .. tostring(a.why)) % #Map.GUILDS + 1]
		return g and Folk.of(g.id)
	end
	local function patrol(a: any, list: { Vector3 }): boolean
		local def = guild(a)
		if not def or not Npcs.resident then
			return false
		end
		-- (they come from round a corner, never out of the air)
		local spots = {}
		for _, w in Map.waypointsIn(a.id) do
			local d = flat(w, a.at)
			if d < CityOrder.REACH + 60 and gap(w, list) > 90 and Npcs.spotClear(w, 8) then
				table.insert(spots, w)
			end
		end
		if #spots == 0 then
			return false
		end
		if #Npcs.civilians >= Npcs.MAX_CIVILIANS then
			for _, c in Npcs.civilians do
				local root = c.model.PrimaryPart
				if root and not c.near and not c.evac and c.state == "walk" and gap(root.CFrame.Position, list) > CityOrder.UNSEEN then
					Npcs.dismiss(c)
					lent += 1
					break
				end
			end
		end
		local at = spots[rng:NextInteger(1, #spots)]
		local members = Folk.team(def, 3, 8)
		for _, who in members do
			local taken = false
			for _, b in O.areas do
				for _, c in b.patrol do
					taken = taken or c.who == who.key
				end
			end
			if not taken and not Folk.busy(who.key) and not Folk.strolls(who.key) then
				local c = Npcs.resident(who.look, at, who.name, a.at, CityOrder.REACH)
				if c then
					c.who, c.patrol = who.key, a.id
					c.model:SetAttribute("Patrol", a.id)
					pcall(Folk.sign, { model = c.model }, who, { rank = false, street = function()
						c.called = true
					end })
					table.insert(a.patrol, c)
					O.count.patrols += 1
					return true
				end
				return false
			end
		end
		return false
	end

	-- ── dressed, and put away ──
	-- (quiet: somebody is here and it's better now: the wreckage goes by the repair crew's hands)
	local function strip(a: any, quiet: boolean?)
		for _, p in a.parts do
			p:Destroy()
		end
		a.parts, a.made = {}, nil
		pcall(Map.openShops, "streets:" .. a.id)
		local w = a.wreck
		if w then
			a.wreck = nil
			Npcs.removeDanger("streets:" .. a.id)
			if not (quiet and L.events.repair(w.incident)) then
				L.events.clearWreck(w)
			end
		end
	end
	local function wreck(a: any)
		local E = L.events
		if not E or not E.wreck or #E.wrecks >= CityOrder.WRECKS then
			return
		end
		for _, w in E.wrecks do
			if flat(w.at, a.at) < 90 then
				return -- (the break left its own)
			end
		end
		a.wreck = E.wreck({ id = "streets:" .. a.id, ground = a.at, pos = a.at })
		if a.wreck then
			Npcs.addDanger("streets:" .. a.id, a.at, CityOrder.RING)
			for _, g in a.wreck.groups do
				if g.kind == "scorch" and g.parts[1] then
					column(g.parts[1], true)
					break
				end
			end
		end
	end
	-- what it should look like now, and the name for that (another name, and it's dressed again)
	function O.look(a: any): any
		local look, g = CityOrder.LOOK[a.level], CityOrder.GIVEN
		if not a.given then
			return look
		end
		return { posts = math.max(look.posts, g.posts), burnt = look.burnt, shops = math.max(look.shops, g.shops), patrol = math.max(look.patrol, g.patrol), wreck = look.wreck }
	end
	local function looks(a: any): string
		return a.level .. tostring(a.why) .. (if a.given then ":given" else "")
	end
	local function dress(a: any)
		strip(a, a.level < 2)
		local look = O.look(a)
		a.made = looks(a)
		if look.posts == 0 then
			return
		end
		O.count.dressed += 1
		if look.wreck then
			wreck(a)
		end
		local taken: { Vector3 } = {}
		local list = {}
		for _, w in Map.waypointsIn(a.id) do
			if flat(w, a.at) < 240 then
				for _, k in kerbs(w) do
					local d = flat(k.at, a.at)
					if d > 9 then
						table.insert(list, { k = k, d = d })
					end
				end
			end
		end
		table.sort(list, function(x: any, y: any)
			return x.d < y.d
		end)
		local out = people()
		local function each(n: number, from: number, apart: number, put: (any, any) -> ())
			for _, x in list do
				if n <= 0 then
					break
				end
				-- (never where somebody stands, nor on the road out of another Gate's ring)
				local open = x.d > from and gap(x.k.at, out) > 9
				for id, ring in Npcs.dangers or {} do
					open = open and (id == "streets:" .. a.id or flat(ring.pos, x.k.at) > ring.r + 4)
				end
				for _, t in taken do
					open = open and flat(t, x.k.at) > apart
				end
				if open then
					table.insert(taken, x.k.at)
					put(a, x.k)
					n -= 1
				end
			end
		end
		each(look.burnt, 40, 40, burnt)
		each(look.posts, 0, 15.5, post)
		pcall(Map.closeShops, "streets:" .. a.id, a.at, look.shops)
	end

	-- ── how it is ──
	local function publish(a: any)
		pcall(function()
			local f = (S.opts and S.opts.replicated or game:GetService("ReplicatedStorage")):FindFirstChild("BitLevelingCity")
			local d = f and f:FindFirstChild("Districts") and f.Districts:FindFirstChild(a.id)
			if d then
				local lines = CityOrder.LINES
				d:SetAttribute("StreetsLine", if a.level == 0 then nil elseif a.given then (string.gsub(lines.given[math.min(a.given, 2)], "{n}", tostring(a.given))) elseif a.why then (string.gsub(lines[a.level], "{gate}", a.why)) else lines.plain[a.level])
				d:SetAttribute("StreetsAt", if a.level == 0 then nil else a.at)
				d:SetAttribute("Streets", a.level)
			end
		end)
	end
	local function spotOf(a: any): Vector3
		-- (the same Gate is always at the same corner)
		local sites = Map.sitesIn(a.id)
		local s = sites[djb(tostring(a.why)) % math.max(1, #sites) + 1]
		local d = Map.district(a.id)
		return if s then s.pos else (d and d.center or Vector3.zero)
	end
	local function settle(a: any)
		local n = levelOf(math.max(a.u, a.life))
		if a.u >= a.life then
			a.why, a.at = a.liveWhy, a.liveAt
		else
			a.why, a.at = a.lifeWhy, nil
		end
		a.at = a.at or spotOf(a)
		if n ~= a.level or a.why ~= a.told or a.given ~= a.toldGiven then
			a.level, a.told, a.toldGiven = n, a.why, a.given
			publish(a)
		end
	end
	function O.shake(id: any, n: number, why: string?, at: Vector3?)
		if not Map.district(id) then
			return
		end
		local a = area(id)
		a.u = math.clamp(a.u + n, 0, 100)
		if n > 0 then
			a.liveWhy, a.liveAt = why or a.liveWhy, at or a.liveAt
		end
		settle(a)
	end
	local function areaAt(pos: Vector3?): string?
		local d = pos and Map.districtAt(pos)
		return d and d.id
	end
	local function gateOf(label: any): string
		return if Fallout then Fallout.gateName(Fallout.short(label)) else "a Gate"
	end
	-- (Events) a Gate broke in the street; and how that ended: held by the Hunters who were there, or not
	-- ── left to others ──
	local W = Fallout and Fallout.D and Fallout.D.LIVE
	local function words(line: string, t: any): string
		return (string.gsub(line, "{(%w+)}", function(k: string): string
			return if t[k] ~= nil then tostring(t[k]) else "{" .. k .. "}"
		end))
	end
	local function about(inc: any, near: any): any
		local id = areaAt(inc.ground or inc.pos)
		return { n = inc.id and -inc.id, place = inc.label, rank = math.clamp(inc.readRank or inc.rank or 1, 1, 6), pop = CityOrder.POP[id or ""] or 0.45, owner = inc.owner, near = near }
	end
	-- somebody is on the way in, or in there already
	local function going(inc: any): boolean
		if inc.raidSent or inc.inside then
			return true
		end
		for _, inst in (S.HunterLive and S.HunterLive.dungeons and S.HunterLive.dungeons.instances) or {} do
			if inst.gateKey ~= nil and inst.gateKey == inc.key and not inst.done then
				return true
			end
		end
		return false
	end
	local function hear(player: any, inc: any, n: any)
		pcall(S.pushTo, player, { notice = { key = "left:" .. tostring(inc.id), level = "important", title = n.title, text = n.text, tone = n.tone } })
	end
	local function whoLeft(inc: any, fn: (any, any, any) -> ())
		for uid, x in inc.left or {} do
			for player, session in S.sessions do
				local life = player.UserId == uid and L.lifeOf(session)
				if life and life.alive and life.id == x.life then
					fn(player, life, x)
				end
			end
		end
	end
	function O.stake(life: any, inc: any): any
		if not W or inc.closing or inc.broken then
			return nil
		end
		local s = Fallout.liveStake(sim, life, (function()
			local o = about(inc)
			o.inside = going(inc)
			return o
		end)())
		return { line = s.line, near = s.nearLine, skip = s.skip, leave = s.fair and not inc.posted or nil }
	end
	function O.leave(player: any, inc: any): (boolean, string?)
		local life = S.sessions[player] and L.lifeOf(S.sessions[player])
		if not W or not life or not life.alive or not inc or inc.closing or inc.broken or inc.posted then
			return false, nil
		end
		local o = about(inc)
		local s = Fallout.liveStake(sim, life, o)
		if not s.fair then
			return false, nil
		end
		inc.left = inc.left or {}
		if inc.left[player.UserId] == nil then
			inc.left[player.UserId] = { life = life.id, near = s.near or false }
			-- (nobody else goes: it holds for a while, and then it's in the street. A team that's on its way,
			-- somebody who is in there, a Gate with a story of its own: nothing changes)
			if inc.at and inc.at.raid and not inc.broke and (inc.kind == nil or inc.kind == "gate") and not going(inc) and (inc.nobody or rng:NextNumber() > s.odds) then
				local dead = Fallout.D.DEAD[o.rank]
				inc.broke = true
				inc.outcome = if o.rank >= 3 and rng:NextNumber() < CityOrder.SPREAD then "break_spread" else "break_contained"
				inc.casualties = math.floor(rng:NextNumber(dead[1], dead[2]) * o.pop + rng:NextNumber())
				inc.at.raid = nil
				inc.at.breakAt = os.clock() - inc.t0 + rng:NextNumber(CityOrder.HOLDS[1], CityOrder.HOLDS[2])
			end
			return true, Fallout.liveLeave(life)
		end
		return true, W.press[1]
	end
	-- they went in after all
	function O.went(player: any, inc: any)
		if inc and inc.left then
			inc.left[player.UserId] = nil
		end
	end
	-- (init's endIncident) it's over: whoever left it hears how
	function O.gone(inc: any)
		if not W or not inc.left then
			return
		end
		whoLeft(inc, function(player, life, x)
			local o = about(inc, x.near)
			o.broke, o.held = inc.breakOut == true, inc.heldBy ~= nil
			o.dead = if inc.breakOut then tonumber(inc.casualties) else nil
			o.lost = inc.outcome == "red_lost" or inc.outcome == "double_lost"
			o.by = inc.ownerName or inc.ownerShort
			local n = Fallout.liveLeft(sim, life, o)
			if n then
				hear(player, inc, n)
			end
		end)
		inc.left = nil
	end
	-- (once a second) the one you know near it rings, while there's still time
	local function ring()
		for _, inc in L.incidents or {} do
			if inc.left and inc.at and inc.at.breakAt and not inc.broken and inc.at.breakAt - (os.clock() - inc.t0) < CityOrder.RINGS then
				whoLeft(inc, function(player, _life, x)
					if x.near and not x.rang then
						x.rang = true
						local t = { W = string.upper(x.near.who), f = x.near.name }
						hear(player, inc, { title = words(W.titles.call, t), text = words(W.call, t), tone = "warning" })
					end
				end)
			end
		end
	end

	function O.broke(inc: any)
		if inc.left then
			whoLeft(inc, function(player)
				hear(player, inc, { title = W.titles.now, text = W.now, tone = "danger" })
			end)
		end
		local id = areaAt(inc.ground or inc.pos)
		if id then
			O.shake(id, CityOrder.BREAK[math.clamp(inc.rank or 1, 1, 6)], gateOf(inc.label), inc.ground or inc.pos)
		end
	end
	function O.over(inc: any, outcome: string, who: { any }?)
		local id = areaAt(inc.ground or inc.pos)
		if not id or outcome ~= "won" then
			return
		end
		O.shake(id, -CityOrder.BREAK[math.clamp(inc.rank or 1, 1, 6)] * CityOrder.HELD)
		inc.heldBy = who
		for _, p in who or {} do
			local life = S.sessions[p] and L.lifeOf(S.sessions[p])
			if life and Fallout then
				local n = Fallout.live(sim, life, { place = inc.label, rank = inc.rank, broke = true })
				if inc.left and inc.left[p.UserId] then
					-- (they left it, and stood in the street all the same)
					inc.left[p.UserId] = nil
					hear(p, inc, { title = W.titles.back, text = words(W.back, { n = if n == 1 then "One person is" else tostring(n) .. " people are" }), tone = "good" })
				end
			end
		end
	end
	-- (Events) the repair crew doesn't come before it's quiet there
	function O.hold(at: Vector3): boolean
		return O.level(areaAt(at)) == 2
	end
	-- (init) a walked Gate ended
	function O.gateEnd(inst: any, outcome: string)
		if outcome ~= "won" or inst.gateKey == nil then
			return
		end
		local inc = nil
		for _, x in L.incidents or {} do
			if x.key == inst.gateKey then
				inc = x
			end
		end
		local pos = inc and (inc.ground or inc.pos)
		local r = math.clamp(tonumber(inst.rank) or (inc and inc.rank) or 1, 1, 6)
		local id = areaAt(pos)
		if id then
			O.shake(id, -CityOrder.CLEAR[r])
		end
		if not inc or not Fallout then
			return
		end
		for p in walking do
			local life = S.sessions[p] and L.lifeOf(S.sessions[p])
			local st = inst.players and inst.players[p]
			if life and st and st ~= "fled" then
				Fallout.live(sim, life, { place = inc.label, rank = r, n = inc.id and -inc.id })
			elseif life then
				local n, s = Fallout.order(life)
				if n > 0 and s.why and CityOrder.home(s.why) == id then
					Fallout.shake(sim, life, life.district, -CityOrder.CLEAR[r] * CityOrder.SHARED)
				end
			end
		end
	end

	-- the Gates the people here let go in their lives, each at its own place in this city
	local function lives()
		local worst: { [string]: any } = {}
		if Fallout then
			for player in walking do
				local life = S.sessions[player] and L.lifeOf(S.sessions[player])
				if life and life.alive then
					local n, s = Fallout.order(life)
					if n > 0 and s and s.why then
						local id = CityOrder.home(s.why)
						if not worst[id] or s.u > worst[id].u then
							worst[id] = { u = s.u, why = Fallout.gateName(s.why), given = worst[id] and worst[id].given }
						end
					end
					-- (streets that are given up: how many Gates it still takes)
					local g = Fallout.given(life)
					if g then
						local id = CityOrder.home(g.place)
						local w = worst[id] or { u = Fallout.D.UNEASY, why = Fallout.gateName(g.place) }
						w.given = math.max(w.given or 0, g.left)
						worst[id] = w
					end
				end
			end
		end
		for id, w in worst do
			local a = area(id)
			a.life, a.lifeWhy, a.given = w.u, w.why, w.given
		end
		for id, a in O.areas do
			if not worst[id] then
				a.life, a.given = 0, nil
			end
		end
	end

	local function wanted(a: any, list: { Vector3 }): number
		local here = 0
		for _, at in list do
			here += if flat(at, a.at) < 150 then 1 else 0
		end
		return math.min(O.look(a).patrol, if here >= CityOrder.CROWD then 2 else 99)
	end

	local last, nextLives = nil, 0
	local shut: { [any]: boolean } = {}
	function O.step(now: number)
		if last and now - last < 1 then
			return
		end
		local dt = math.clamp(now - (last or now), 0, 5)
		last = now
		if now >= nextLives then
			nextLives = now + 3
			lives()
		end
		if W then
			ring()
		end
		local list = people()
		local came = false
		for _, a in O.areas do
			a.u = math.max(0, a.u - CityOrder.HEAL * dt)
			settle(a)
			local d = gap(a.at, list)
			if a.level > 0 and d < CityOrder.NEAR then
				if a.made ~= looks(a) then
					dress(a)
				end
				-- (one a second, and somebody who was called to a Gate has left the street for it)
				for i = #a.patrol, 1, -1 do
					local c = a.patrol[i]
					if c.called or not c.model.Parent then
						table.remove(a.patrol, i)
					end
				end
				if not came and #a.patrol < wanted(a, list) then
					came = patrol(a, list)
				end
			elseif a.made and (a.level == 0 or d > CityOrder.FAR) then
				strip(a, a.level == 0 and d < CityOrder.FAR)
			end
			if a.wreck then
				if a.wreck.state == "clear" then
					a.wreck = nil -- (a break elsewhere needed the room)
					Npcs.removeDanger("streets:" .. a.id)
				else
					a.wreck.made = os.clock() -- (it lies there as long as it's chaos)
				end
			end
			local most = O.look(a).patrol
			if #a.patrol > most or (d > CityOrder.FAR and #a.patrol > 0) then
				-- (they walk on when nobody looks)
				for i = #a.patrol, 1, -1 do
					local c = a.patrol[i]
					local root = c.model.PrimaryPart
					if #a.patrol > most or d > CityOrder.FAR then
						if not root or gap(root.CFrame.Position, list) > CityOrder.UNSEEN then
							table.remove(a.patrol, i)
							if c.model.Parent then
								Npcs.dismiss(c)
							end
						end
					end
				end
			end
		end
		-- (cars go round a street with wreckage on it, a break's own too)
		if L.events then
			for _, w in L.events.wrecks or {} do
				if not shut[w] then
					shut[w] = true
					City.closeRoad(w, w.at, CityOrder.SHUT)
				end
			end
			for w in shut do
				if w.state == "clear" then
					shut[w] = nil
					City.openRoad(w)
				end
			end
		end
		-- (the citizens who made room are back once there is some)
		if lent > 0 and not came and #Npcs.civilians < Npcs.MAX_CIVILIANS - 4 and Map.waypoints and #list > 0 then
			lent -= 1
			Npcs.spawnCivilians(1, Map.waypoints)
		end
	end
	function O.clear()
		for _, a in O.areas do
			strip(a)
			send(a)
		end
	end
	if L.events then
		L.events.order = O -- (Events tells it when a street breaks, and how that ended)
	end
	return O
end

return CityOrder
