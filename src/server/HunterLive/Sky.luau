--[[
	THE SHATTERED SKY (BitLeveling, server): sixty islands, a region for each rank from E to S. It stands in the same
	server as the city, far out where nothing else is; its ground is there only round whoever walks on it (SkyGround).

	It is one of the far places behind the same doors as the arc islands: the travel desk, the taxi, a friend's side.
	Sky.install wraps the doors HunterLive/Arcs gives out (islandAt, islandOpen, islandLine, board, fell), so every place
	that asks about an island asks about this land too and no file that asks had to change (the way of HunterLive/Steppe).

		Sky.install(L, { Kit, E, A, homeSpot }) -> X
		X.on(pos) -> bool            is this the sky?
		X.board(player) -> result    from the city to the first quay
		X.home(player, why?)         back to the city
		X.fell(player, hum?)         a killing blow, or a fall: the wind sets you down, never the end of anything
		X.put(player, id, dx?, dz?, look?)   onto an island, with ground under them first (the mod menu, jobs, tests)
		X.menu(player, to)           the mod menu
		X.step(now)                  ten times a second

	Nobody dies out here: whoever goes down or falls is on the region's lowest island a moment later.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Sky = {}
Sky.EVERY = 0.1

local V = Vector3.new

function Sky.install(L: any, tools: any): any
	local Hunter = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter")
	local Land = require(Hunter:WaitForChild("SkyLand")) :: any
	local Rules = require(Hunter:WaitForChild("SkyRules")) :: any
	local Rides = require(Hunter:WaitForChild("Rides")) :: any
	local Ladder = require(Hunter:WaitForChild("Ladder")) :: any
	local Ground = require(script.Parent:WaitForChild("SkyGround")) :: any
	local Kit, E, A = tools.Kit, tools.E, tools.A
	local S, Map = L.S, L.Map
	local walking = L.walking
	local ID = Land.ID
	local X: any = { land = Land, rules = Rules, L = L, S = S, E = E, Kit = Kit, tools = tools, came = {}, here = {}, isle = {}, shown = {}, stood = {} }
	local PARTS = { "deeds", "guard", "play", "whale" } -- (what is built on it: server/HunterLive/SkyDeeds, SkyGuard, SkyPlay, SkyWhale)

	-- ── the place, for the map, the light and the edge of the sky ──
	pcall(function()
		(require(Hunter:WaitForChild("SkyMood")) :: any).tell(require(Hunter:WaitForChild("WorldMoods")))
	end)
	local quay = Land.BY.I01
	local entry = Land.world(quay.x + Land.QUAY.entry[1], quay.y + 4, quay.z + Land.QUAY.entry[2])
	do
		Map.routes = Map.routes or {}
		for i = #Map.routes, 1, -1 do
			if Map.routes[i].id == ID then
				table.remove(Map.routes, i)
			end
		end
		local route = {
			id = ID, name = Land.NAME, arc = ID, center = Land.ORIGIN + V(0, 700, 0), size = V(Land.HALF.x * 2, 2600, Land.HALF.z * 2), order = 33,
			tagline = "Sixty islands, and a beast that leaps between them", color = Color3.fromRGB(96, 170, 255), course = {}, places = { Station = entry },
		}
		table.insert(Map.routes, route)
		pcall(function()
			require(script.Parent:WaitForChild("CityLife")).addPlaces({ route })
		end)
	end
	pcall(function()
		ReplicatedStorage.BitLevelingCity:SetAttribute("LightStage_" .. ID, "low")
	end)

	-- ── the ground ──
	local ground = Ground.new(Workspace, {
		onIsle = function(t: any)
			for _, k in PARTS do
				if X[k] and X[k].onIsle then
					X[k].onIsle(t)
				end
			end
		end,
		offIsle = function(t: any)
			for _, k in PARTS do
				if X[k] and X[k].offIsle then
					X[k].offIsle(t)
				end
			end
		end,
	})
	X.ground = ground

	-- ── who is there ──
	function X.on(pos: Vector3): boolean
		return Land.over(pos)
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
		d.fx = "shattered"
		L.event:FireClient(p, d)
	end
	-- something worth knowing in the middle of a fight. A toast is let go there (client/Notices), so this is the fight's own
	-- line: a few big letters and what to do. Out of a fight the same words come as a toast. hot: act now
	function X.say(p: any, head: string, line: string, hot: boolean?)
		X.tell(p, { say = line, head = head, hot = hot })
	end
	function X.toast(p: any, text: string)
		pcall(S.pushTo, p, { toast = text })
	end
	-- (what to do about what is in front of you. In a fight it is the fight's own line. With a head it is a card
	-- that waits for its turn: for what somebody new has to know)
	function X.how(p: any, text: string, head: string?)
		if head then
			Kit.notice(L, { p }, { key = "sky:how:" .. head, level = "important", tone = "info", hold = 6, title = head, text = text })
		else
			pcall(S.pushTo, p, { toast = text, toastHow = true })
		end
	end
	-- (own: their true one. Somebody the mod menu brought may see every region till they leave)
	function X.rank(p: any, own: boolean?): number
		return math.clamp(math.max(1, if own then 0 else X.shown[p] or 0, E.rankOfPlayer(p)), 1, 6)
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
	-- may they come here at all, and how far? -> why not
	function X.whyNot(p: any): string?
		local session, life = sessionOf(p)
		if not session or not life or E.rankOfPlayer(p) < 1 then
			return "It opens with your Hunter badge."
		elseif (tonumber(life.age) or 0) < Rules.AGE then
			return string.format("It opens at %d, with your Hunter badge.", Rules.AGE)
		end
		return nil
	end
	-- a region that is still shut to them: one short line
	function X.shut(p: any, region: string): string?
		local R = Land.REGIONS[region]
		if X.rank(p) < R.rank then
			return R.name .. " opens at rank " .. Land.LETTER[R.rank] .. "."
		elseif not Land.OPEN[region] then
			return R.name .. " is still too windy. Soon."
		end
		return nil
	end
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
	function X.worth(p: any, what: string): number
		local b, day = X.book(p), X.today()
		local key = ID .. "_" .. what
		local full = b[key] ~= day
		b[key] = day
		return if full then 1 else Rules.AGAIN
	end

	-- ── to it and from it ──
	-- onto an island: dx, dz from its middle; look: a place in the world
	function X.put(p: any, id: string, dx: number?, dz: number?, look: Vector3?): boolean
		local ch, root = p.Character, Kit.rootOf(p)
		local I = Land.BY[id]
		if not ch or not root or not I then
			return false
		end
		local x, z = I.x + (dx or 0), I.z + (dz or 0)
		ground.need(x, z, os.clock())
		local at = Land.world(x, I.y + 4.5, z)
		pcall(function()
			p:RequestStreamAroundAsync(at, 3)
		end)
		if p.Character ~= ch or not walking[p] then
			return false
		end
		local to = look or at + V(-60, 0, 0)
		ch:PivotTo(CFrame.lookAt(at, V(to.X, at.Y, to.Z)))
		pcall(function()
			root.AssemblyLinearVelocity = Vector3.zero
		end)
		X.isle[p] = id
		return true
	end
	function X.open(): (boolean, string?)
		return true, nil
	end
	function X.line(p: any?): string
		local no = p and X.whyNot(p)
		return no or "Always open. A beast is lent on the quay."
	end
	local function arrive(p: any, spread: boolean?): boolean
		local Q = Land.QUAY
		local n = if spread == false then 0 else p.UserId % 5 - 2
		return X.put(p, "I01", Q.entry[1], Q.entry[2] + n * 6, Land.world(quay.x + Q.look[1], quay.y, quay.z + Q.look[2]))
	end
	X.arrive = arrive
	function X.board(p: any): any
		if not walking[p] then
			return { ok = false, error = "Walk out into the city first." }
		end
		local root = Kit.rootOf(p)
		if root and Land.over(root.Position) then
			return { ok = false, error = "You're already there." }
		end
		local no = X.whyNot(p)
		if no then
			return { ok = false, error = no }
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
		if not arrive(p) then
			return { ok = false, error = "The wind turned. Try again." }
		end
		X.safeFor(p, 6)
		X.came[p] = os.clock()
		local session, life = sessionOf(p)
		local first = life and life.flags and not life.flags.sky_seen
		if life and life.flags then
			life.flags.sky_seen = true
		end
		if first then
			-- (the first look at it: client/SkyFilm. Nothing touches you while it runs)
			X.safeFor(p, 18)
			task.delay(0.8, X.tell, p, { film = "arrival" })
			-- (once it is over: where to go first. It was said under the film, where nobody could read it)
			task.delay(14, function()
				local q, k = nil, nil
				if X.here[p] and X.play then
					q, k = X.play.quest(p)
				end
				if q and k == 0 and q.ride then
					Kit.notice(L, { p }, { key = "sky:first", level = "important", tone = "info", hold = 7, title = "TALK TO KESSA", text = "She waits under the blue light, and she lends you a beast that leaps from island to island." })
				end
			end)
		end
		return {
			ok = true, moved = true, city = Land.NAME,
			toast = if X.flies(session) then "Fly: V, or the FLY button. The islands get higher with every rank." elseif first then nil else "Call your beast: V, or the MOUNT button. Jump on a stone to leap to the next.",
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
	-- (they are gone from here, whichever way)
	function X.left(p: any)
		X.here[p], X.came[p], X.isle[p], X.shown[p], X.stood[p] = nil, nil, nil, nil, nil
		for _, k in PARTS do
			if X[k] and X[k].left then
				X[k].left(p)
			end
		end
		X.tell(p, { gone = true })
	end
	-- the lowest island of the region somebody is in: where the wind sets them down
	function X.lowest(p: any): string
		local I = Land.BY[X.isle[p] or ""] or quay
		return Land.REGIONS[I.region].hub
	end
	-- (far: not back to where they stood, but to the region's first island. A fall used to do that, and cost half a minute)
	function X.fell(p: any, hum: any?, far: boolean?): boolean
		local root = Kit.rootOf(p)
		if not root or not Land.over(root.Position) then
			return false
		end
		if hum then
			hum.Health = math.max(1, hum.MaxHealth * Rules.FALL.keep)
		end
		local s = X.stood[p]
		if not far and not hum and s and p.Character and os.clock() - s.t < 60 then
			-- (facing on, the way they were going)
			local at = Land.ORIGIN + s.at + V(0, 4.5, 0)
			local g = X.play and X.play.goal[p]
			local to = g and g.at or at + V(-60, 0, 0)
			local way = V(to.X - at.X, 0, to.Z - at.Z)
			ground.need(s.at.X, s.at.Z, os.clock())
			p.Character:PivotTo(CFrame.lookAt(at, at + (if way.Magnitude > 1 then way.Unit else V(-1, 0, 0))))
			pcall(function()
				root.AssemblyLinearVelocity = Vector3.zero
			end)
			X.safeFor(p, Rules.FALL.safe)
			return true
		end
		local id = X.lowest(p)
		if id == "I01" then
			arrive(p)
		else
			X.put(p, id, 0, 0)
		end
		X.safeFor(p, Rules.FALL.safe)
		return true
	end

	-- beaten by what lives there: up again on the same island, near the edge a road goes from, a few steps from the fight
	function X.beaten(p: any, hum: any, id: string?, from: Vector3?, name: string?): boolean
		local I, root = Land.BY[id or X.isle[p] or ""], Kit.rootOf(p)
		if not I or not root or not Land.over(root.Position) then
			return X.fell(p, hum, true)
		end
		local mx, _, mz = Land.of(from or root.Position)
		local far, best = nil, -1
		for _, e in Land.lanes(I) do
			local d = math.max(1, math.sqrt(e.x * e.x + e.z * e.z))
			local k = math.max(0, d - 16) / d
			local x, z = e.x * k, e.z * k
			local off = math.sqrt((I.x + x - mx) ^ 2 + (I.z + z - mz) ^ 2)
			if off > best and Land.within(I, x, z) > 6 then
				far, best = { x, z }, off
			end
		end
		if not far or not X.put(p, I.id, far[1], far[2], Land.world(mx, I.y, mz)) then
			return X.fell(p, hum, true)
		end
		hum.Health = math.max(1, hum.MaxHealth * Rules.FALL.keep)
		X.safeFor(p, Rules.FALL.safe)
		X.say(p, "GET UP!", if name then name .. " knocked you down. You can do it!" else "They're still there. You can do it!")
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
		X.here[p], X.shown[p] = Kit.rootOf(p), 6
		X.safeFor(p, 5)
		if to == "film" then
			arrive(p, false)
			X.safeFor(p, 18)
			task.delay(1, X.tell, p, { film = "arrival" })
			return nil, "The first look at it."
		end
		for _, k in PARTS do
			if X[k] and X[k].menu then
				local did, err, words = X[k].menu(p, to)
				if did then
					return err, words
				end
			end
		end
		local R = Land.REGIONS[to]
		if R and to ~= "low" then
			X.put(p, R.hub)
			return nil, R.name .. ". " .. R.line .. "."
		end
		arrive(p, false)
		return nil, "Soft Quay. Call your beast: V, or the MOUNT button."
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
			return if id == ID then X.line(player) else islandLine(id, player)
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
				table.insert(Travel.ISLANDS, 1, { id = ID, name = "Sky whale   /   The Shattered Sky" })
			end
		end)
		-- (on the travel desk's list it isn't "at sea")
		local c = L.travel and L.travel.byId and L.travel.byId[ID]
		if c then
			c.countryName = "Over the clouds"
		end
	end

	-- ── a beast for everybody who cannot fly ──
	do
		local U = S.HunterLive and S.HunterLive.upgrades
		function X.flies(session: any): boolean
			return U ~= nil and session ~= nil and (Ladder.canFly(U.levelOf(session), U.tierOf(session), U.classKeyOf(session)))
		end
		if U and U.beastOf then
			local was = U.beastOf
			X.beastWas = was
			function X.lend(session: any): any
				local p = session and session.player
				local r = p and Kit.rootOf(p)
				if not r or not Land.over(r.Position) or X.flies(session) then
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
		local I = Land.BY[X.isle[p] or ""] or quay
		local out: any = { id = 99003, kind = "shattered", title = I.name, sub = Land.REGIONS[I.region].name, at = Kit.v3t(entry), mine = {} }
		for _, k in PARTS do
			if X[k] and X[k].view and X[k].view(p, out, root) then
				break
			end
		end
		return out
	end

	-- ── ten times a second ──
	local nextAt, second = 0, 0
	function X.step(now: number)
		if now < nextAt then
			return
		end
		local dt = math.min(0.5, now - nextAt + Sky.EVERY)
		nextAt = now + Sky.EVERY
		-- (who is here is looked up once a second; somebody who comes by any other way is found here)
		if now >= second then
			second = now + 1
			local seen = {}
			for _, p in E.cityPlayers() do
				local r = Kit.rootOf(p)
				if r and Land.over(r.Position) then
					seen[p] = true
					if not X.here[p] then
						X.came[p] = X.came[p] or now
						X.tell(p, { come = true })
					end
					X.here[p] = r
				end
			end
			for p in X.here do
				if not seen[p] then
					X.left(p)
				end
			end
			local who = {}
			for _, r in X.here do
				table.insert(who, { pos = r.Position })
			end
			-- (and where the whale comes in, the ground is there before it)
			if #who > 0 or next(ground.by) ~= nil then
				ground.look(now, who)
			end
		end
		for p, root in X.here do
			-- (whoever rides on the whale is over every region, and nowhere)
			if root.Parent and not (X.whale and X.whale.rides(p)) then
				local x, y, z = Land.of(root.Position)
				local I, d = Land.near(x, y, z)
				if I and d < 60 and y > I.y - 6 and y < I.y + 60 and X.isle[p] ~= I.id then
					-- (a region that is still shut: the wind turns them round where they came from)
					local no = X.shut(p, I.region)
					if no then
						X.toast(p, no)
						X.fell(p, nil, true)
						X.tell(p, { caught = true })
						continue
					end
					X.isle[p] = I.id
				end
				-- (where they last stood on something: an island well inside its rim, or a stone)
				if I and math.abs(y - I.y) < 10 and Land.within(I, x - I.x, z - I.z) > 9 then
					X.stood[p] = { at = V(x, I.y, z), t = now }
				elseif not I or d > 4 then
					local s = Land.stone and Land.stone(x, y, z)
					if s and X.rank(p) >= s.rank then
						X.stood[p] = { at = s.p, t = now }
					end
				end
				local from = Land.BY[X.isle[p] or ""] or quay
				if y < math.min(from.y, if I then I.y else 1e9) - Land.FALL then
					X.fell(p, nil)
					X.tell(p, { caught = true })
					X.toast(p, "The wind caught you.")
				end
			end
		end
		for _, k in PARTS do
			if X[k] and X[k].step then
				X[k].step(now, dt)
			end
		end
	end

	for _, q in { { "deeds", "SkyDeeds" }, { "guard", "SkyGuard" }, { "play", "SkyPlay" }, { "whale", "SkyWhale" } } do
		local mod = script.Parent:FindFirstChild(q[2])
		if mod then
			local ok, res = pcall(function()
				return (require(mod) :: any).install(X)
			end)
			if ok then
				X[q[1]] = res
			else
				warn("[Sky] " .. q[2] .. ": " .. tostring(res))
			end
		end
	end
	if X.play and X.whale then
		X.play.whale(X.whale)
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
				warn("[Sky] " .. tostring(err))
			end
		end)
	end)
	return X
end

return Sky
