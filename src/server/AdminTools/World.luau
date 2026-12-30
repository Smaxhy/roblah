--[[
	THE CITY AND THE LIFE (the mod menu, server): the clock and the sky, places, events ended, years
	added, people, work, and the tools for a live server (go to, bring).

		W = World.new(env)      W.ops.<op>(who, payload) -> error?, words?      W.catalog(cat)
	The islands' clock is HunterLive/IslandArcs' own; ending an arc goes through the event the
	menu always used (liveEvent islandEnd).
]]

local World = {}

-- a saga starts with its first card (Games/BitLeveling/Events/Saga_*)
World.SAGAS = {
	{ id = "sg_guild_01", name = "Your own guild" }, { id = "sg_assoc_01", name = "The Association" }, { id = "sg_heal_01", name = "The Healer's oath" },
	{ id = "sg_hol_01", name = "The hollow door" }, { id = "sg_leg_01", name = "The weapon passed on" }, { id = "sg_red_01", name = "Came out of the red" },
	{ id = "sg_rogue_01", name = "The rogue Hunter" }, { id = "sg_wall_01", name = "The wall" }, { id = "sg_rep_01", name = "The reporter" },
	{ id = "sg_nat_01", name = "National level" }, { id = "sg_rul_01", name = "A Ruler's vessel" },
}
World.WEATHER = { clear = true, rain = true, fog = true }
local SPOTS = { hq_entrance = "Hunter HQ's door", tv_tower = "The TV tower", lineNine = "The old Line 9 station", pond = "The pond", school = "The school" }

function World.new(env: any): any
	local S, sim, Content = env.S, env.sim, env.Content
	local W: any = { ops = {}, tests = {} }
	local ops = W.ops

	local function cityLife(): any
		local ok, m = pcall(function()
			return require(script.Parent.Parent:FindFirstChild("HunterLive"):FindFirstChild("CityLife"))
		end)
		return if ok then m else nil
	end
	local function map(): any
		local _, Map = env.cityMods()
		return Map
	end

	-- ── the sky ──
	function ops.clock(_who: any, a: any): (string?, string?)
		local C = cityLife()
		if not (S.HunterLive and C and C.setClock) then
			return "The city isn't running."
		end
		local hour = tonumber(a.hour)
		if not hour then
			return "Type an hour, 0 to 24."
		end
		hour = math.clamp(hour, 0, 24) % 24
		C.setClock(hour)
		return nil, string.format("It is %d:%02d in the city, for everyone.", math.floor(hour), math.floor(hour % 1 * 60))
	end
	function ops.weather(_who: any, a: any): (string?, string?)
		local C = cityLife()
		if not (S.HunterLive and C and C.setWeather) then
			return "The city isn't running."
		end
		if not World.WEATHER[a.kind] then
			return "Pick clear, rain or fog."
		end
		C.setWeather(a.kind)
		return nil, "Weather: " .. a.kind .. ", for everyone."
	end

	-- ── events, ended ──
	function ops.eventsEnd(_who: any): (string?, string?)
		local HL = S.HunterLive
		local E = HL and HL.events
		if not (E and E.list and E.finish) then
			return "The city isn't running."
		end
		local n = 0
		for _, ev in table.clone(E.list) do
			if ev.kind ~= "island" and ev.kind ~= "saltwind" and ev.kind ~= "jeju" and ev.kind ~= "kettlehorn" then
				local ok = pcall(E.finish, ev, "over", "Called off.")
				n += if ok then 1 else 0
			end
		end
		return if n == 0 then "No city event is running." else nil, n .. (if n == 1 then " event" else " events") .. " ended."
	end
	function ops.gatesClose(_who: any): (string?, string?)
		local HL = S.HunterLive
		local E = HL and HL.events
		if not (E and E.endIncident) then
			return "The city isn't running."
		end
		local n = 0
		for _, inc in table.clone(HL.incidents) do
			local ok = pcall(E.endIncident, inc)
			n += if ok then 1 else 0
		end
		return if n == 0 then "No Gate is open in the city." else nil, n .. (if n == 1 then " Gate" else " Gates") .. " closed."
	end

	-- ── places ──
	local function moveTo(player: any, at: Vector3): string?
		local ch, root = env.rootOf(player)
		if not (ch and root) then
			return "They aren't walking the city."
		end
		if ch:GetAttribute("Dungeon") ~= nil then
			return "They're inside a Gate. Leave it first (Gates, End it)."
		end
		pcall(function()
			player:RequestStreamAroundAsync(at, 2)
		end)
		ch:PivotTo(CFrame.new(at))
		root.AssemblyLinearVelocity = Vector3.zero
		return nil
	end
	function ops.spot(who: any, a: any): (string?, string?)
		local Map = map()
		local at = Map and type(a.id) == "string" and SPOTS[a.id] and (Map.marks[a.id] or Map.landmarks[a.id])
		if not at then
			return "That place isn't here."
		end
		-- (a landmark's mark can be inside its walls or up on its roof: beside it, on the ground)
		local err = moveTo(who.target, Vector3.new(at.X + 4, 5, at.Z + 14))
		return err, if err then nil else "Sent to " .. SPOTS[a.id] .. "."
	end
	function ops.harbour(who: any): (string?, string?)
		local A = S.HunterLive and S.HunterLive.arcs
		local isles = A and (A.islands or A)
		if isles and isles.toHarbour then
			local r = isles.toHarbour(who.target)
			if r and r.ok then
				return nil, r.toast
			end
		end
		local err, words = env.Admin.cityOps.teleport(who.admin, who.target, who.session, { to = "ferry" })
		return err, words
	end
	-- to them, or them to you
	local function together(mover: any, to: any): (string?, string?)
		if mover == to then
			return "Pick somebody else first (Players)."
		end
		local _, root = env.rootOf(to)
		if not root then
			return "One of you isn't walking the city."
		end
		if to.Character:GetAttribute("Dungeon") ~= nil then
			return "They're inside a Gate."
		end
		return moveTo(mover, root.Position + Vector3.new(4, 1, 0))
	end
	function ops.goTo(who: any): (string?, string?)
		local err = together(who.admin, who.target)
		return err, if err then nil else "You're with " .. who.target.DisplayName .. "."
	end
	function ops.bring(who: any): (string?, string?)
		local err = together(who.target, who.admin)
		return err, if err then nil else who.target.DisplayName .. " is with you."
	end

	-- ── the life ──
	-- years go by at once: what waits to be decided is answered with its last (quietest) choice
	W.tests.years = true
	function ops.years(who: any, a: any): (string?, string?)
		local life = who.data.life
		local D = S.HunterLive and S.HunterLive.dungeons
		if D and D.of(who.target) then
			return "Not inside a Gate."
		end
		local n = math.clamp(math.floor(tonumber(a.n) or 1), 1, 50)
		local from = life.age
		for _ = 1, n do
			env.clearBusy(life)
			life.run, life.queue = nil, {}
			local ok, report, why = pcall(function()
				local r, w = sim:ageUp(life, true)
				return r, w
			end)
			if not ok or not report then
				return "It stopped at " .. life.age .. ": " .. tostring(if ok then why else report)
			end
			if not life.alive then
				break
			end
		end
		if life.alive then
			env.clearBusy(life)
			life.queue = {}
			life.stats[sim.vital] = sim:maxHealthOf(life)
		end
		env.pushLife(who.target, who.session, nil, nil)
		return nil, string.format("%d years on: %d now%s.", life.age - from, life.age, if life.alive then "" else ", and this life is over")
	end
	W.tests.bonds = true
	function ops.bonds(who: any, a: any): (string?, string?)
		local v = math.clamp(math.floor(tonumber(a.value) or 100), 0, 100)
		local n = 0
		for _, rel in who.data.life.relations do
			if rel.alive then
				rel.bond = v
				n += 1
			end
		end
		env.pushLife(who.target, who.session, nil, nil)
		return nil, string.format("%d people: %d with each of them.", n, v)
	end
	W.tests.person = true
	function ops.person(who: any, a: any): (string?, string?)
		local life = who.data.life
		if type(a.kind) ~= "string" or not Content.relationKinds[a.kind] then
			return "Pick who."
		end
		if #life.relations >= 60 then
			return "They know sixty people already."
		end
		local rel = sim:addRelation(life, { kind = a.kind, bond = 70 })
		env.pushLife(who.target, who.session, nil, nil)
		return if rel == nil then "Nobody came." else nil, tostring(rel and rel.first or "Somebody") .. " is in their life now."
	end
	W.tests.job = true
	function ops.job(who: any, a: any): (string?, string?)
		local def = type(a.id) == "string" and Content.careers and Content.careers[a.id]
		if type(def) ~= "table" or not def.name then
			return "No job like that."
		end
		local extra = {}
		sim:setCareer(who.data.life, a.id, extra)
		env.pushLife(who.target, who.session, nil, nil)
		return nil, "Job: " .. def.name .. "."
	end

	function W.catalog(cat: any)
		cat.spots = {}
		local Map = map()
		for id, name in SPOTS do
			if Map and (Map.marks[id] or Map.landmarks[id]) then
				table.insert(cat.spots, { id = id, name = name })
			end
		end
		table.sort(cat.spots, function(x, y)
			return x.name < y.name
		end)
		cat.sagas = {}
		for _, s in World.SAGAS do
			if sim.eventsById[s.id] then
				table.insert(cat.sagas, s)
			end
		end
		cat.jobs = {}
		for _, id in (Content.careers and Content.careers.order) or {} do
			local def = Content.careers[id]
			if type(def) == "table" and def.name then
				table.insert(cat.jobs, { id = id, name = def.name })
			end
		end
		cat.kin = {}
		for _, id in { "friend", "rival", "mentor", "child", "sibling" } do
			local def = Content.relationKinds and Content.relationKinds[id]
			if type(def) == "table" then
				table.insert(cat.kin, { id = id, name = def.name or id })
			end
		end
	end
	return W
end

return World
