--[[
	THE HOLLOW STEPPE (BitLeveling, server): the first land too big to walk. It stands in the same server as the city,
	far out where nothing else is; its ground is there only round whoever rides on it (SteppeTiles).

	It is one of the far places behind the same doors as the arc islands: the travel desk, the taxi, a friend's side.
	Steppe.install wraps the doors HunterLive/Arcs gives out (islandAt, islandOpen, islandLine, board, fell), so every
	place that asks about an island asks about this land too and no file that asks had to change.

		Steppe.install(L, { Kit, E, A, homeSpot }) -> X
		X.on(pos) -> bool            is this the steppe?
		X.players() -> { player }    who is there now
		X.board(player) -> result    from the city to the Gate Camp
		X.home(player, why?)         back to the city
		X.fell(player, hum?)         a killing blow, or a fall through a hole: set back, never the end of anything
		X.put(player, x, z, look?)   there, with ground under them first (the mod menu, the jobs, tests)
		X.lend(session) -> beast?    the camp's beast for whoever has none of their own
		X.step(now)                  ten times a second (HunterLive's own clock)
		X.tiles, X.play, X.rider     SteppeTiles; SteppePlay (jobs, race, packs); SteppeRider (the lake)

	Nobody dies out here: whoever goes down or falls off is set back a little way, with most of their Health.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Steppe = {}
Steppe.EVERY = 0.1
Steppe.SAFE_EVERY = 0.4 -- seconds between two looks for the last good ground under somebody

local V = Vector3.new

function Steppe.install(L: any, tools: any): any
	local Hunter = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter")
	local Land = require(Hunter:WaitForChild("SteppeLand")) :: any
	local Rules = require(Hunter:WaitForChild("SteppeRules")) :: any
	local Rides = require(Hunter:WaitForChild("Rides")) :: any
	local Tiles = require(script.Parent:WaitForChild("SteppeTiles")) :: any
	local Kit, E, A = tools.Kit, tools.E, tools.A
	local S, Map = L.S, L.Map
	local walking = L.walking
	local ID = Land.ID
	local X: any = { land = Land, rules = Rules, L = L, S = S, E = E, Kit = Kit, tools = tools, safe = {}, came = {}, here = {} }

	-- ── the place, for the map, the light and the edge of the sky ──
	pcall(function()
		(require(Hunter:WaitForChild("SteppeMood")) :: any).tell(require(Hunter:WaitForChild("WorldMoods")))
	end)
	local entry = Land.at(Rules.CAMP.entry[1], Rules.CAMP.entry[2], 4)
	do
		Map.routes = Map.routes or {}
		for i = #Map.routes, 1, -1 do
			if Map.routes[i].id == ID then
				table.remove(Map.routes, i)
			end
		end
		local route = {
			id = ID, name = Land.NAME, arc = ID, center = Land.ORIGIN, size = V(Land.HALF.x * 2, 900, Land.HALF.z * 2), order = 34,
			tagline = "Grass without end, sky under the ground", color = Color3.fromRGB(96, 170, 255), course = {}, places = { Station = entry },
		}
		table.insert(Map.routes, route)
		pcall(function()
			require(script.Parent:WaitForChild("CityLife")).addPlaces({ route })
		end)
	end
	-- (the light over it: "steppe" on an ordinary day, Hunter/SteppeMood)
	function X.light(stage: string?)
		pcall(function()
			ReplicatedStorage.BitLevelingCity:SetAttribute("LightStage_" .. ID, stage or "steppe")
		end)
	end
	X.light(nil)

	-- ── the ground ──
	local tiles = Tiles.new(Workspace, {
		onTile = function(t: any)
			for _, k in { "play", "canyon", "drover", "herd" } do
				if X[k] then
					X[k].onTile(t)
				end
			end
		end,
		offTile = function(t: any)
			for _, k in { "play", "canyon", "drover", "herd" } do
				if X[k] then
					X[k].offTile(t)
				end
			end
		end,
	})
	X.tiles = tiles

	-- ── who is there ──
	function X.on(pos: Vector3): boolean
		return Land.over(pos)
	end
	function X.players(): { any }
		local out = {}
		for _, p in E.cityPlayers() do
			local r = Kit.rootOf(p)
			if r and Land.over(r.Position) then
				table.insert(out, p)
			end
		end
		return out
	end
	function X.near(at: Vector3, reach: number): { any }
		local out = {}
		for p, r in X.here do
			if p.Parent and r.Parent and Kit.flat(r.Position, at) <= reach then
				table.insert(out, p)
			end
		end
		return out
	end
	function X.tell(p: any, d: any)
		d.fx = "steppe"
		L.event:FireClient(p, d)
	end
	function X.toast(p: any, text: string)
		pcall(S.pushTo, p, { toast = text })
	end
	-- what to do in the fight they're in: its own line there (client/Notices "how"), a plain word out of one
	function X.how(p: any, text: string)
		pcall(S.pushTo, p, { toast = text, toastHow = true })
	end
	function X.rank(p: any): number
		return math.clamp(math.max(1, E.rankOfPlayer(p)), 1, 6)
	end
	function X.safeFor(p: any, seconds: number)
		local w = walking[p]
		if w then
			w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + seconds)
		end
	end
	local function sessionOf(p: any): (any, any, any)
		local session = S.sessions[p]
		return session, session and L.lifeOf(session), session and session.profile and session.profile.Data
	end
	X.sessionOf = sessionOf
	-- what somebody has had today (the player's own record, the islands' day book)
	function X.book(p: any): any
		local _, _, data = sessionOf(p)
		if not data then
			return {}
		end
		data.islandDay = type(data.islandDay) == "table" and data.islandDay or {}
		return data.islandDay
	end
	function X.today(): number
		return math.floor(os.time() / 86400)
	end
	-- the first time today in full, after that a share of it. -> what it is worth now
	function X.worth(p: any, what: string): number
		local b, day = X.book(p), X.today()
		local key = ID .. "_" .. what
		local full = b[key] ~= day
		b[key] = day
		return if full then 1 else Rules.AGAIN
	end
	-- money and XP for something done out here. share: of a mission's money, of an island's XP
	function X.pay(p: any, o: any): number
		local session = S.sessions[p]
		if not session then
			return 0
		end
		-- (the first work done out here: Games/BitLeveling/RoadOut)
		local life = L.lifeOf(session)
		if life and life.flags and (o.key == "job" or o.key == "race" or o.key == "pack" or o.key == "caravan") then
			life.flags.steppe_job = true
		end
		local own = X.rank(p)
		local money = math.floor(Kit.data().MISSION_PAY[own] * (o.money or 0) + 0.5)
		if (o.money or 0) > 0 then
			money = math.max(1, money)
		end
		local text = o.text
		if o.title then
			local bits = { o.text }
			if money > 0 then
				table.insert(bits, Kit.cash(S, money))
			end
			text = table.concat(bits, "  ·  ")
		end
		E.give(p, session, {
			xp = math.floor(Rules.XP[own] * (o.xp or 0) + 0.5), money = money, shards = o.shards or 0, why = "event", stats = o.stats or {}, log = if money > 0 then o.log else nil,
			notice = if o.title then { key = "steppe:" .. (o.key or "done"), level = o.level or "important", title = o.title, text = text, tone = "good" } else nil,
		})
		return money
	end

	-- money, XP and a chance of loot for something big. o: { pay, xp, chance, stars, shards } of a mission's money, an island's XP
	function X.prize(p: any, key: string, o: any, log: string, line: string, title: string): number
		local session, life = sessionOf(p)
		if not session or not life then
			return 0
		end
		local own, worth = X.rank(p), X.worth(p, key)
		local cash = math.max(1, math.floor(Kit.data().MISSION_PAY[own] * o.pay * worth + 0.5))
		local had = S.opened and S.opened.have(life)
		E.give(p, session, { xp = math.floor(Rules.XP[own] * o.xp * worth + 0.5), money = 0, shards = math.floor((o.shards or 0) * worth), why = "event", stats = {} })
		Kit.grant(L, p, { money = cash, loot = { rank = own, chance = o.chance * worth, minStars = o.stars }, log = log }, line .. ": " .. Kit.cash(S, cash), nil, { title = title, what = "hoard", rank = own }, had)
		return cash
	end

	-- ── to it and from it ──
	-- their beast stands under them again after a jump across the map
	function X.put(p: any, x: number, z: number, look: Vector3?, up: number?): boolean
		local ch, root = p.Character, Kit.rootOf(p)
		if not ch or not root then
			return false
		end
		local ax, az = Land.ashore(x, z)
		tiles.need(ax, az, os.clock())
		local at = Land.at(ax, az, up or 4.5)
		pcall(function()
			p:RequestStreamAroundAsync(at, 3)
		end)
		if p.Character ~= ch or not walking[p] then
			return false
		end
		local to = look or at + V(60, 0, 0)
		ch:PivotTo(CFrame.lookAt(at, V(to.X, at.Y, to.Z)))
		pcall(function()
			root.AssemblyLinearVelocity = Vector3.zero
		end)
		X.safe[p] = { x = ax, z = az, t = os.clock() }
		if X.canyon then
			X.canyon.moved(p)
		end
		return true
	end
	function X.open(): (boolean, string?)
		return true, nil
	end
	function X.line(): string
		return "Always open. 6,000 studs of wild grass: go by beast."
	end
	function X.board(p: any): any
		if not walking[p] then
			return { ok = false, error = "Walk out into the city first." }
		end
		local root = Kit.rootOf(p)
		if root and Land.over(root.Position) then
			return { ok = false, error = "You're already there." }
		end
		local busy = L.busy and L.busy(p)
		if busy then
			return { ok = false, error = busy }
		end
		if L.leaveHome then
			pcall(L.leaveHome, p)
		end
		-- (their screen starts on the land while the way there is still covered)
		X.tell(p, { come = true })
		local e = Rules.CAMP.entry
		local look = Rules.CAMP.look
		for _, d in { { 0, 0 }, { 700, 0 } } do
			tiles.need(e[1] + d[1], e[2] + d[2], os.clock())
		end
		if not X.put(p, e[1] + (p.UserId % 3) * 3, e[2] + (p.UserId % 5 - 2) * 5, Land.at(look[1], look[2])) then
			return { ok = false, error = "The gate didn't open. Try again." }
		end
		X.safeFor(p, 6)
		X.came[p] = os.clock()
		local session, life = sessionOf(p)
		local first = life and life.flags and not life.flags.steppe_seen
		if life and life.flags then
			life.flags.steppe_seen = true
		end
		local own = session and X.beastWas and X.beastWas(session)
		return {
			ok = true, moved = true, city = Land.NAME,
			toast = if own then "Call your beast (V) and ride east. The jobs are on the board." elseif first then "Odrun lends you a beast: call it with V. The jobs are on the board." else "Your borrowed beast waits: call it with V.",
		}
	end
	function X.home(p: any, why: string?): boolean
		local ch, root = p.Character, Kit.rootOf(p)
		if not ch or not root or not Land.over(root.Position) then
			return false
		end
		local at = tools.homeSpot() + V((p.UserId % 5 - 2) * 2.4, 1.5, 0)
		pcall(function()
			p:RequestStreamAroundAsync(at, 4)
		end)
		if p.Character ~= ch or not walking[p] then
			return false
		end
		ch:PivotTo(CFrame.new(at))
		pcall(function()
			root.AssemblyLinearVelocity = Vector3.zero
		end)
		X.safeFor(p, 5)
		X.left(p)
		X.toast(p, why or "Back in the city.")
		return true
	end
	-- the mod menu: there at once, at the place picked. -> what is wrong?, what to say?
	function X.menu(p: any, to: any): (string?, string?)
		local root = Kit.rootOf(p)
		if not root or not Land.over(root.Position) then
			local r = X.board(p)
			if not r.ok then
				return r.error
			end
		end
		X.here[p] = Kit.rootOf(p)
		local function go(x: number, z: number, lx: number, lz: number)
			X.put(p, x, z, Land.at(lx, lz))
			X.safeFor(p, 5)
			if X.play then
				X.play.beast(p)
			end
		end
		if to == "hunt" then
			go(-1500, -560, -900, -700)
			X.play.hunt(2, p)
			return nil, "Something moves in the grass. Ride east."
		elseif to == "race" then
			go(Rules.CAMP.race[1] + 30, Rules.CAMP.race[2] - 20, -2180, 110)
			local r = X.play.join(p)
			return r.error, r.toast
		elseif to == "wagons" then
			local x, z = X.play.along(Rules.WAGONS.trail, Rules.WAGONS.from)
			go(x - 30, z + 16, x + 60, z)
			local r = X.play.take(p, "caravan")
			return r.error, r.toast
		elseif to == "bones" then
			local x, z = Land.boneRoad(20)
			go(x, z, Land.SKULL.x, Land.SKULL.z)
			return nil, "The Rib Road. It runs through a dead giant."
		elseif to == "canyon" then
			go(-330, 1330, -330, 1560)
			return nil, "Lantern Canyon. Light the four great lanterns."
		elseif to == "herd" then
			local H = Land.HERD
			go(H.x - 330, H.z - 60, H.x, H.z)
			return nil, "The Standing Herd. One of them still breathes. Find it."
		elseif to == "edge" or to == "drover" then
			local N = Land.EDGE
			go(N.come.x, N.come.z, N.x, N.z)
			if to == "drover" and X.drover then
				X.drover.ready = 0
				X.drover.set(p, Land.ORIGIN + V(N.x - 24, N.y + 4.5, N.z), Land.ORIGIN + V(N.x, N.y, N.z))
				local why = X.drover.wake(p)
				return why, if why then nil else "He heard the bell."
			end
			return nil, "The Edge. A bell hangs on the broken rock."
		elseif to == "storm" then
			go(-1960, -230, -2700, -230)
			if X.storm and X.storm.t0 then
				return nil, "One is on its way already."
			end
			X.storm.start(5)
			return nil, "The storm wall comes out of the west."
		elseif to == "mirror" or to == "rider" then
			go(Land.LAKE.x - Land.LAKE.rx - 30, Land.LAKE.z + 60, Land.LAKE.x, Land.LAKE.z)
			if to == "rider" and X.rider then
				local why = X.rider.wake(p)
				return why, if why then nil else "He is coming."
			end
			return nil, "The Salt Mirror. Ride out to its middle."
		end
		go(Rules.CAMP.entry[1], Rules.CAMP.entry[2], Rules.CAMP.look[1], Rules.CAMP.look[2])
		return nil, "The Gate Camp. The jobs are on the board."
	end
	-- (they are gone from here, whichever way)
	function X.left(p: any)
		X.here[p], X.safe[p], X.came[p] = nil, nil, nil
		local w = walking[p]
		if w and w.wade then
			w.wade = nil
			pcall(L.refreshSpeed, p)
		end
		if X.play then
			X.play.left(p)
		end
		if X.rider then
			X.rider.left(p)
		end
		if X.storm then
			X.storm.left(p)
		end
		if X.canyon then
			X.canyon.moved(p)
			X.canyon.best[p] = nil
		end
		if X.drover then
			X.drover.gone(p)
		end
		if X.herd then
			X.herd.gone(p)
		end
		X.tell(p, { gone = true })
	end
	-- a killing blow, or a fall off the land. hurt: how much of their Health they keep
	function X.fell(p: any, hum: any?): boolean
		local root = Kit.rootOf(p)
		if not root or not Land.over(root.Position) then
			return false
		end
		if X.drover and X.drover.fell(p, hum) then
			return true -- (on the broken rock at the Edge: set back onto it, or off it)
		end
		if hum then
			hum.Health = math.max(1, hum.MaxHealth * 0.6)
		end
		if X.rider then
			X.rider.left(p)
		end
		local s = X.safe[p]
		local e = Rules.CAMP.entry
		local x, z = if s then s.x else e[1], if s then s.z else e[2]
		X.put(p, x, z)
		X.safeFor(p, 5)
		return true
	end

	-- ── the doors of the islands know this land too (HunterLive/Arcs) ──
	do
		local onIsland, islandAt, islandOpen, islandWhy, islandLine, board, fell = A.onIsland, A.islandAt, A.islandOpen, A.islandWhy, A.islandLine, A.board, A.fell
		A.onIsland = function(pos: Vector3): boolean
			return Land.over(pos) or onIsland(pos)
		end
		A.islandAt = function(pos: Vector3): string?
			return if Land.over(pos) then ID else islandAt(pos)
		end
		A.islandOpen = function(id: string?): boolean
			if id == ID then
				return (X.open())
			end
			return islandOpen(id)
		end
		A.islandWhy = function(id: string): string?
			if id == ID then
				return select(2, X.open())
			end
			return islandWhy(id)
		end
		A.islandLine = function(id: string, player: any?): string
			return if id == ID then X.line() else islandLine(id, player)
		end
		A.board = function(p: any, id: string): any
			return if id == ID then X.board(p) else board(p, id)
		end
		A.fell = function(p: any, hum: any?): boolean
			return X.fell(p, hum) or fell(p, hum)
		end
		pcall(function()
			local Travel = require(script.Parent:WaitForChild("Travel")) :: any
			local has = false
			for _, s in Travel.ISLANDS do
				has = has or s.id == ID
			end
			if not has then
				table.insert(Travel.ISLANDS, 1, { id = ID, name = "Wind gate   /   The Hollow Steppe" })
			end
		end)
		-- (on the travel desk's list it isn't "at sea")
		local c = L.travel and L.travel.byId and L.travel.byId[ID]
		if c then
			c.countryName = "Over the sky"
		end
	end

	-- ── a beast for everybody ──
	do
		local U = S.HunterLive and S.HunterLive.upgrades
		if U and U.beastOf then
			local was = U.beastOf
			X.beastWas = was
			function X.lend(session: any): any
				local p = session and session.player
				local r = p and Kit.rootOf(p)
				if not r or not Land.over(r.Position) then
					return nil
				end
				return Rides.going(Rules.LENT.beast, math.max(Rules.LENT.level, (tonumber(U.levelOf(session)) or 0)), 0)
			end
			U.beastOf = function(session: any): (any, string?)
				local b, why = was(session)
				if b then
					return b, why
				end
				return X.lend(session) or nil, why
			end
		end
	end

	-- ── what they see of it on the right of the screen (Events' cards) ──
	do
		local was = E.extra
		E.extra = function(p: any): any?
			local r = X.here[p]
			if r then
				local ok, card = pcall(X.view, p, r)
				return if ok then card else nil
			end
			return was and was(p) or nil
		end
	end
	function X.view(p: any, root: any): any
		local x, z = Land.of(root.Position)
		local where = Land.region(x, z)
		local out: any = { id = 99002, kind = "steppe", title = if Rules.OPEN[where] then Land.PLACES[where].name else Land.NAME, sub = Land.NAME, at = Kit.v3t(entry), mine = {} }
		if X.canyon and X.canyon.eater and X.canyon.view(p, out, root) then
			return out -- (first what is at your throat)
		end
		if X.drover and X.drover.view(p, out, root) then
			return out
		end
		if not (X.rider and X.rider.view(p, out)) and not (X.play and X.play.view(p, out, root)) and not (X.canyon and X.canyon.view(p, out, root)) and not (X.herd and X.herd.view(p, out, root)) and X.storm then
			X.storm.view(p, out)
		end
		return out
	end

	-- ── ten times a second ──
	local nextAt, second, safeAt = 0, 0, 0
	function X.step(now: number)
		if now < nextAt then
			return
		end
		local dt = math.min(0.5, now - nextAt + Steppe.EVERY)
		nextAt = now + Steppe.EVERY
		-- (who is here is looked up once a second; somebody who comes by any other way is found here)
		if now >= second then
			second = now + 1
			local seen = {}
			for _, p in X.players() do
				seen[p] = true
				if not X.here[p] then
					X.here[p] = Kit.rootOf(p)
					X.came[p] = X.came[p] or now
					X.tell(p, { come = true, storm = X.storm and X.storm.word(now) or nil })
				else
					X.here[p] = Kit.rootOf(p)
				end
			end
			for p in X.here do
				if not seen[p] then
					X.left(p)
				end
			end
			local who = {}
			for _, r in X.here do
				table.insert(who, { pos = r.Position, vel = r.AssemblyLinearVelocity })
			end
			if #who > 0 or next(tiles.by) ~= nil then
				tiles.look(now, who)
			end
		end
		if next(X.here) == nil then
			if X.play then
				X.play.idle(now)
			end
			if X.rider then
				X.rider.idle(now)
			end
			if X.storm then
				X.storm.idle(now)
			end
			for _, k in { "bones", "canyon", "drover", "herd" } do
				if X[k] then
					X[k].idle(now)
				end
			end
			return
		end
		local look = now >= safeAt
		if look then
			safeAt = now + Steppe.SAFE_EVERY
		end
		for p, root in X.here do
			if not root.Parent then
				continue
			end
			local x, z, y = Land.of(root.Position)
			if y < Land.FALL then
				-- (through a hole, or over the edge)
				X.fell(p, nil)
				X.tell(p, { caught = true })
				X.toast(p, "The wind caught you and set you back.")
				continue
			end
			if look then
				local high = y - (Land.y(x, z))
				if high < 14 and high > -3 and Land.solid(x, z) and Land.inside(x, z) > 24 then
					X.safe[p] = { x = x, z = z, t = now }
				end
				-- (deep grass: half your pace on foot, nothing to a beast, nothing to whoever is over it)
				local w = walking[p]
				local ch = p.Character
				if w and ch then
					local wade = ch:GetAttribute("Mounted") == nil and high < 8 and Land.deep(x, z)
					local want = if wade then Rules.WADE else nil
					if w.wade ~= want then
						w.wade = want
						pcall(L.refreshSpeed, p)
					end
				end
			end
		end
		if X.play then
			X.play.step(now, dt)
		end
		if X.rider then
			X.rider.step(now, dt)
		end
		if X.storm then
			X.storm.step(now, dt)
		end
		for _, k in { "bones", "canyon", "drover", "herd" } do
			if X[k] then
				X[k].step(now, dt)
			end
		end
	end

	for _, q in { { "play", "SteppePlay" }, { "rider", "SteppeRider" }, { "storm", "SteppeStorm" }, { "bones", "SteppeBones" }, { "canyon", "SteppeCanyon" }, { "drover", "SteppeDrover" }, { "herd", "SteppeHerd" } } do
		local mod = script.Parent:FindFirstChild(q[2])
		if mod then
			local ok, res = pcall(function()
				return (require(mod) :: any).install(X)
			end)
			if ok then
				X[q[1]] = res
			else
				warn("[Steppe] " .. q[2] .. ": " .. tostring(res))
			end
		end
	end
	pcall(function()
		game:GetService("Players").PlayerRemoving:Connect(function(p)
			if X.here[p] then
				X.left(p)
			end
		end)
	end)
	-- (its own clock; a check can call X.step itself)
	pcall(function()
		game:GetService("RunService").Heartbeat:Connect(function()
			local ok, err = pcall(X.step, os.clock())
			if not ok and os.clock() - (X.told or -99) > 20 then
				X.told = os.clock()
				warn("[Steppe] " .. tostring(err))
			end
		end)
	end)
	return X
end

return Steppe
