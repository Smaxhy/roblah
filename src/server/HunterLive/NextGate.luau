--[[
	STRAIGHT ON TO THE NEXT GATE (the walked city and server/HunterLive/Dungeon). A cleared Gate has
	two lights in its boss room: EXIT, and NEXT GATE. The second is a real Gate standing open in the
	city, of about your own rank, that the roster lets you into; when none is, the Association posts
	one near where you will come out. Never a Red Gate or a Double Dungeon: those are met, not picked.
	Walk into it and you are in that Gate, whole and ready. In a raid of several the leader's press
	takes everyone who has said yes (their own press on the light); nobody else is moved.
	The taxi has it too: "The nearest Gate", so nobody has to run across the city for a fight.

		local Next = NextGate.install(X)     from GateAccess.live, once the city stands
			X = { S, G, sim, Map, incidents, walking, lifeOf, access(life, inc) -> acc, danger(inc) -> string, enter(player, inc, mode?) }
		Next.find(player, from?, post?) -> the Gate, or nil     (post: open one when there is none)
		Next.mouth(inc, from?)  -> CFrame     a few steps from it, facing it
		Next.go(player, inc?)   -> (ok, why?) out of the cleared Gate and into the next
		Next.ride(player)       -> { ok, toast | error }     the taxi's
		Next.road(player)       out of a cleared Gate: how far the next rank is
		Next.here(player)       -> what is in front of them, once they are put down by one
		Next.pull(player)       -> "LEVEL 5: YOUR POWER SLOT (R) OPENS", or the streak's pay
		Next.streak(life)       -> "3 IN A ROW: +10% CRYSTALS", what the next one pays on top
		Next.word(inc)          -> "D-RANK  ·  Low danger"
]]
local NextGate = {}

NextGate.TUNE = {
	over = 0, under = 1, -- (how far from your own rank it may be)
	soon = 40, -- (seconds: a Gate the raid team is about to enter is nobody's next)
	out = 17, -- studs from its middle: clear of the light that takes you in (7)
	near = 14, far = 45, -- (ground to stand on: a sidewalk point no nearer and no further than this)
	levels = 12, -- (up to here every level brings something: Hunter/Milestones)
	per = 240, -- studs further off is worth one rank nearer your own
}
local LETTERS = { "E", "D", "C", "B", "A", "S" }

function NextGate.install(X: any): any
	local S, Map = X.S, X.Map
	local T = NextGate.TUNE
	local Next: any = {}
	local Pacing = require(script.Parent:WaitForChild("Pacing")) :: any
	local pacer = Pacing.new()
	local Hunter = game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter")
	local Grade = require(Hunter:WaitForChild("ClearGrade")) :: any
	local Progression = require(Hunter:WaitForChild("Progression")) :: any
	local Miles = require(Hunter:WaitForChild("Milestones")) :: any

	local function lifeOf(player: any): any
		local session = S.sessions[player]
		return session and X.lifeOf(session)
	end
	local function flat(a: Vector3, b: Vector3): number
		return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	-- may this one be walked into, now, by them?
	function Next.fits(life: any, inc: any, rank: number): boolean
		if not inc or not table.find(X.incidents, inc) or inc.closing or inc.broken or inc.sealed or inc.auction or inc.unseen or inc.raidSent or (inc.kind or "gate") ~= "gate" then
			return false
		end
		local r = inc.readRank or 1
		if r > rank + T.over or r < rank - T.under then
			return false
		end
		if inc.at and inc.at.raid and inc.at.raid - (os.clock() - inc.t0) < T.soon then
			return false
		end
		local ok, acc = pcall(X.access, life, inc)
		return ok and type(acc) == "table" and acc.ok == true and acc.route ~= "emergency"
	end
	function Next.find(player: any, from: Vector3?, post: boolean?): any
		local life = lifeOf(player)
		if not life or not life.alive then
			return nil
		end
		local rank = S.Engine.HunterWorld.playerRank(X.sim, life)
		if not rank or rank < 1 or not life.flags.licensed then
			return nil
		end
		local at = from or Map.home or Map.spawns[1]
		-- (never cleared one: an E and nothing else, theirs is the short first Gate)
		local best, score = nil, math.huge
		local session = S.sessions[player]
		local done = session and session.gatesDone or {}
		for _, inc in X.incidents do
			-- (never one they've already cleared, or already answered)
			if Next.fits(life, inc, rank) and not done[inc.key or ""] and not (inc.responded and inc.responded[player.UserId]) then
				local s = flat(inc.pos, at) / T.per + (rank - (inc.readRank or 1))
				if s < score then
					best, score = inc, s
				end
			end
		end
		if best or not post then
			return best
		end
		local avoid = {}
		for _, inc in X.incidents do
			table.insert(avoid, inc.pos)
		end
		local site = Pacing.pickSite(pacer, Map, { by = at, hour = 12, avoid = avoid })
		if not site then
			return nil
		end
		return S.HunterLive.spawn({ site = site, rank = math.min(rank, Pacing.postedRank(pacer, rank)), kind = "gate", posted = true })
	end
	-- (on ground somebody stands on: where they stood to go in, else the pavement nearest it, on its
	-- own level; a rooftop's or a park's has none near, and it's a few steps off, on the Gate's ground)
	function Next.mouth(inc: any, from: Vector3?): CFrame
		local at: Vector3? = nil
		if from and flat(from, inc.pos) >= T.near and flat(from, inc.pos) <= T.far then
			at = from
		else
			local best = T.far
			for _, p in Map.waypoints or {} do
				local d = flat(p, inc.pos)
				if d >= T.near and d < best and math.abs(p.Y - inc.pos.Y) < 6 then
					at, best = p + Vector3.new(0, 3, 0), d
				end
			end
		end
		if not at then
			local d = if from then Vector3.new(from.X - inc.pos.X, 0, from.Z - inc.pos.Z) else Vector3.zero
			at = inc.pos + (if d.Magnitude > 1 then d.Unit else Vector3.new(0.6, 0, 0.8)) * T.out + Vector3.new(0, 3, 0)
		end
		local spot = at :: Vector3
		return CFrame.new(spot) * CFrame.Angles(0, math.atan2(spot.X - inc.pos.X, spot.Z - inc.pos.Z), 0)
	end
	function Next.word(inc: any): string
		return string.format("%s-RANK  ·  %s danger", LETTERS[math.clamp(inc.readRank or 1, 1, 6)], X.danger(inc)) .. (if inc.ownerShort then "  ·  held by " .. inc.ownerShort else "")
	end

	-- what going straight on is worth: Gates in a row without a fall pay more (Hunter/ClearGrade)
	function Next.streak(life: any): string?
		local n = (tonumber(type(life) == "table" and type(life.clears) == "table" and life.clears.streak) or 0) + 1
		local more = Grade.streak(n)
		return if more > 0 then string.format("%d IN A ROW: +%d%% CRYSTALS", n, math.floor(more * 100 + 0.5)) else nil
	end

	-- the last line on the light: while every level gives something new, the next one's gift; then the streak
	function Next.pull(player: any): string?
		local session = S.sessions[player]
		local Prog = S.HunterLive and S.HunterLive.progress
		local up = session and Prog and Miles.next((Progression.levelOf(Prog.xpOf(session))))
		if up and up.level <= T.levels then
			return string.format("LEVEL %d: %s", up.level, string.upper(string.match(up.text, "^[^:.]+") or up.text))
		end
		return Next.streak(lifeOf(player))
	end

	-- out of a cleared Gate, whole, to the mouth of the next
	local function out(player: any, inc: any): boolean
		local session = S.sessions[player]
		session.gateSpot = Next.mouth(inc)
		S.HunterLive.dungeons.leave(player)
		local ch = player.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		if h then
			-- (out in the city their Health would come back on its own: nobody has to stand and wait)
			h.Health = h.MaxHealth
		end
		return h ~= nil
	end
	-- a press on the light -> did it take them, or why not. The leader's takes whoever said yes.
	function Next.go(player: any, inc: any?): (boolean, string?)
		local D = S.HunterLive.dungeons
		local inst = D and D.of(player)
		local life = lifeOf(player)
		if not inst or not inst.done or not S.sessions[player] or not life or not life.alive then
			return false, "Not from here."
		end
		local lead = if inst.host and inst.host.Parent and D.of(inst.host) == inst then inst.host else player
		inst.onward = inst.onward or {}
		if lead ~= player then
			inst.onward[player] = true
			return false, string.format("You're in. %s leads: you go when they press it.", lead.DisplayName or lead.Name)
		end
		local rank = S.Engine.HunterWorld.playerRank(X.sim, life) or 1
		if not Next.fits(life, inc, rank) then
			local session = S.sessions[player]
			inc = Next.find(player, session.gateSpot and session.gateSpot.Position, true)
		end
		if not inc then
			return false, "No Gate is open for you right now. One will be soon."
		end
		local with = {}
		for other in inst.onward do
			if other ~= player and other.Parent and D.of(other) == inst then
				table.insert(with, other)
			end
		end
		if not out(player, inc) then
			return false, "Not from here."
		end
		-- (a guild holds it and takes a fee: alone, its card says so first)
		X.enter(player, inc, if #with == 0 and X.access(life, inc).route == "paid" then nil else "solo")
		local battle = life.battle
		for _, other in with do
			local s = S.sessions[other]
			if s and out(other, inc) and battle and S.raidOffers and S.handlers.battleJoin then
				S.raidOffers[other] = { host = player.UserId, battle = battle, untilTime = os.clock() + 40 }
				local ok, res = pcall(S.handlers.battleJoin, other, s, { host = player.UserId, carried = true })
				local why = if not ok then "They have gone in without you." elseif type(res) == "table" and res.ok == false then res.error else nil
				if why and S.pushTo then
					S.pushTo(other, { toast = why })
				end
			end
		end
		return true, nil
	end

	-- out of a cleared Gate: one line on the next rank, or that its letter has come (said once)
	function Next.road(player: any)
		local session, life = S.sessions[player], lifeOf(player)
		local api = S.Content and S.Content.opening
		if not life or not life.alive or not S.pushTo then
			return
		end
		if life.flags.hw_reassess_waiting then
			if session.letterSaid ~= life then
				session.letterSaid = life
				S.pushTo(player, { notice = { key = "rankroad", level = "important", tone = "good", title = "A LETTER FOR YOU", text = "The Association wants to measure you again: a higher rank. It's at home. Press MY LIFE." } })
			end
			return
		end
		session.letterSaid = nil
		local up = api and api.rankUp and api.rankUp(X.sim, life)
		if up then
			S.pushTo(player, { notice = { key = "rankroad", level = "say", tone = "info", text = up.text .. "." } })
		end
	end

	-- (put down by one: what it is, and how to go in)
	function Next.here(player: any): string
		local ch = player.Character
		local root = ch and ch.PrimaryPart
		local inc = root and Next.find(player, root.Position)
		if inc and flat(inc.pos, root.Position) <= T.far + 5 then
			return string.format("%s. Walk up to the Gate and go in.", Next.word(inc))
		end
		return "No Gate is open for you right now. One will be soon."
	end

	-- the taxi to a Gate: near its mouth
	function Next.ride(player: any): any
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local inc = root and Next.find(player, root.Position, true)
		if not inc then
			return { ok = false, error = "No Gate is open for you right now. One will be soon." }
		end
		local cf = Next.mouth(inc)
		pcall(function()
			player:RequestStreamAroundAsync(cf.Position, 3)
		end)
		if player.Character ~= ch or not X.walking[player] or X.walking[player].dungeon then
			return { ok = false, error = "Trip cancelled." }
		end
		ch:PivotTo(cf)
		root.AssemblyLinearVelocity = Vector3.zero
		return { ok = true, toast = "The taxi drops you at the Gate. " .. Next.word(inc) .. "." }
	end
	return Next
end

return NextGate
