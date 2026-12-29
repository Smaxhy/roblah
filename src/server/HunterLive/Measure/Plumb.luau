--[[
	THE PLUMB LINE (server/HunterLive/Measure; the boss of the Measure's third act). A brass plumb bob as tall as
	a house, with somebody standing in it to the waist. It never walks: it goes up its own line and comes down
	again, point first, somewhere else. While its point is in the floor it can't do anything about you.

	ITS BLOWS, one at a time, every one marked 0.9 s or more:
		drop      straight down on somebody, then the ring round it. Then it is STUCK: hit it
		cut       the floor is cut by its lines: in halves first, from 60% in quarters, in the last tenth in
		          eighths. A line goes through a guard as if it weren't there. Stand between them
		lanes     lines side by side from wall to wall, and then the gaps between them
		bobs      small ones, where you are and where you're going
		needle    (plain) round its own point, at whoever stands too close
	THE PIN, from 60%: a line through your ally (Kings: whoever of the four you trusted, or made to pay), who can't
	move. Strike it at its foot, three times: they are loose, it lost its grip and stands open. Leave it, and they are
	out of the fight for a while. With nobody beside you it is you it goes for: step out of it, or cut yourself loose.
	THE LAST TENTH: nothing brings it down before it. It has never leaned; now it swings. Line after line over the
	whole floor and back: let each one fall and step over behind it. Then its line snaps, and it lies open.

	The same for everybody: its numbers are its Gate's (tests/scale_fixed_check). Its marks are drawn by
	client/KingsLook (own = "plumb"); what it does is on its model: PlumbDoes, PlumbN, PlumbUp.
]]
local Plumb = {}

local V3 = Vector3.new

Plumb.TUNE = {
	gap = { 2.4, 2.0, 1.7 },
	share = { drop = 2.2, ring = 1.7, cut = 2.0, lanes = 1.8, bobs = 1.4, needle = 1.25, swing = 2.0, pin = 1.3 },
	most = { blow = 0.32, pin = 0.24 }, -- (of anybody's Health: marked, and never the last of it)
	stuck = { 2.2, 1.9, 1.6 },
	up = 46, rise = 0.5,
	cut = { 1, 2, 4 }, width = 8, mark = 1.25, again = 1.05,
	pin = { first = 8, every = 24, mark = 1.35, radius = 8, near = 11, blows = 3, hold = 14, you = 4.5, open = 3 },
	swing = { n = 8, step = 0.62, mark = 1.3, passes = 2, open = 6.5 },
	keep = { 0.095, 0.03, 26 },
}
local BAG = { { "drop", "cut", "bobs", "drop", "lanes" }, { "cut", "drop", "lanes", "bobs", "drop" }, { "drop", "bobs", "cut", "lanes", "drop" } }

function Plumb.install(X: any): any
	local W: any = {}
	local T = Plumb.TUNE

	local function tele(...: any)
		local D = X.D()
		if D then
			D.telegraph(...)
		end
	end
	local function show(m: any, what: string, secs: number, motion: string?)
		pcall(function()
			m.model:SetAttribute("PlumbDoes", what)
			m.model:SetAttribute("PlumbFor", secs)
			m.model:SetAttribute("PlumbN", (m.model:GetAttribute("PlumbN") or 0) + 1)
			m.model:SetAttribute("BossMotion", motion or "slam")
			m.model:SetAttribute("BossWind", secs)
			m.model:SetAttribute("BossImpact", workspace:GetServerTimeNow() + secs)
		end)
	end
	local function once(inst: any, g: any, key: string, line: string, tone: string?)
		if not g.told[key] then
			g.told[key] = true
			X.say(inst, line, tone)
		end
	end
	local function flat(a: Vector3, b: Vector3): number
		return V3(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	local function alive(inst: any, g: any): boolean
		return not inst.done and X.hpOf(g.m) > 0
	end
	local function later(inst: any, g: any, after: number, fn: () -> ())
		task.delay(after, function()
			if alive(inst, g) and not (inst.intro and os.clock() < inst.intro.untilT - 0.2) then
				fn()
			end
		end)
	end
	local function blow(key: string, extra: any?): any
		local o = extra or {}
		o.share, o.most, o.motion, o.own = T.share[key], T.most[key] or T.most.blow, "slam", "plumb"
		return o
	end
	local function stageOf(boss: any): number
		return math.clamp(boss.phase or 1, 1, 3)
	end
	-- where it hangs; its point is on the floor at `up` 0
	local function put(g: any, up: number)
		g.high = up
		pcall(function()
			local p = V3(g.at.X, g.at.Y + g.up + up, g.at.Z)
			g.m.model:PivotTo(CFrame.lookAt(p, p + g.face) * CFrame.Angles(0, 0, g.lean or 0))
			g.m.model:SetAttribute("PlumbUp", math.floor(up))
		end)
	end
	local function glide(inst: any, g: any, from: number, to: number, secs: number)
		local n = math.max(2, math.floor(secs / 0.05))
		g.glide = (g.glide or 0) + 1
		local mine = g.glide
		for i = 1, n do
			task.delay(i * secs / n, function()
				if alive(inst, g) and g.glide == mine then
					local k = i / n
					put(g, from + (to - from) * (if to > from then 1 - (1 - k) * (1 - k) else k * k))
				end
			end)
		end
	end
	local function openUp(inst: any, boss: any, g: any, secs: number)
		g.openUntil = os.clock() + secs
		X.D().openBoss(inst, boss, secs, true)
	end
	-- a line that falls: whoever stands on it has no guard any more
	local function lineAt(inst: any, room: any, g: any, from: Vector3, dir: Vector3, long: number, wide: number, mark: number, key: string)
		local at = V3(from.X, room.layout.floorY, from.Z)
		tele(inst, "line", at, blow(key, { dir = dir, length = long, width = wide }), mark, g.m.def.dmg, g.m)
		later(inst, g, mark - 0.04, function()
			for _, p in X.playersAt(inst) do
				local off = V3(p.at.X - at.X, 0, p.at.Z - at.Z)
				local along = off:Dot(dir)
				local w = X.L.walking[p.player]
				if w and w.blocking and along >= 0 and along <= long and (off - dir * along).Magnitude <= wide / 2 then
					w.blocking = false
					g.broke = (g.broke or 0) + 1
					once(inst, g, "guard", "A line goes straight through a guard. Don't block it, step off it!", "danger")
				end
			end
		end)
	end

	function W.boss(inst: any, room: any, boss: any)
		local m = boss.m
		local root = m.model.PrimaryPart
		local layout = room.layout
		local at = if root then V3(root.Position.X, layout.floorY, root.Position.Z) else layout.center
		local near = layout.near or (layout.center + V3(0, 0, 10))
		local g: any = {
			m = m, at = at, face = V3(0, 0, if near.Z >= at.Z then 1 else -1), told = {}, bag = 0, high = 0,
			up = if root then root.Position.Y - layout.floorY else 8, reach = math.max(layout.size.X, layout.size.Y),
		}
		boss.plumb = g
		m.busyUntil = math.huge
		m.noTurn = true
		pcall(function()
			root.Anchored = true
			m.model:SetAttribute("Plumb", true)
			m.model:SetAttribute("PlumbKing", inst.storyDef and (inst.storyDef.world or inst.storyDef.king)) -- (whose crown: its fall, client/KingScenes)
			game:GetService("CollectionService"):AddTag(m.model, "Plumb") -- (client/KingsLook)
		end)
		put(g, 0)
		local under = m.guard or X.H.guardHit
		m.guard = function(x: any, amount: number, crit: boolean?, life: any): (number, boolean?)
			-- (up there nobody reaches it)
			if g.high > 12 then
				amount *= 0.1
			end
			local got, soaked = under(x, amount, crit, life)
			-- (it doesn't fall before it has swung; and never holds out longer than KEEP[3] seconds)
			local hp, now = X.hpOf(x), os.clock()
			local least = boss.maxHp * (if not g.swinging then T.keep[1] elseif not g.snapped then T.keep[2] else 0)
			if got > 0 and least > 0 and hp - got < least then
				g.keptAt = g.keptAt or now
				if now - g.keptAt < T.keep[3] then
					got = math.max(0, hp - least)
				end
			end
			return got, soaked
		end
	end

	-- (like every boss at the top it is on that list; what it has is its own, so nothing is added to it)
	local Rules = script.Parent.Parent:FindFirstChild("BossRules")
	if Rules then
		pcall(function()
			(require(Rules) :: any).add("measure_plumb", { always = true, learns = false, last = false, moves = {} })
		end)
	end

	-- ── its blows ──
	local DO: any = {}
	W.blows = DO
	local function within(room: any, p: Vector3, edge: number): Vector3
		local c, s = room.layout.center, room.layout.size
		return V3(math.clamp(p.X, c.X - s.X / 2 + edge, c.X + s.X / 2 - edge), room.layout.floorY, math.clamp(p.Z, c.Z - s.Y / 2 + edge, c.Z + s.Y / 2 - edge))
	end
	function DO.drop(inst: any, room: any, boss: any, g: any, here: { any }, stage: number): number
		-- (up; a mark where it will come down; down; the floor round it jumps; and there it sticks)
		local p = here[g.bag % #here + 1]
		local was = g.seen and g.seen[p.player]
		local go = if was and stage >= 2 then V3(p.at.X - was.X, 0, p.at.Z - was.Z) else V3(0, 0, 0)
		local to = within(room, p.at + (if go.Magnitude > 1 then go.Unit * math.min(9, go.Magnitude) else V3(0, 0, 0)), 14)
		local mark = 1.35
		show(g.m, "drop", T.rise + mark)
		glide(inst, g, 0, T.up, T.rise)
		later(inst, g, T.rise, function()
			g.at = to
			put(g, T.up)
			pcall(function()
				g.m.model:SetAttribute("PlumbTo", to)
			end)
			tele(inst, "circle", to, blow("drop", { radius = 13 }), mark, g.m.def.dmg, g.m)
			later(inst, g, mark - 0.22, function()
				glide(inst, g, T.up, 0, 0.2)
			end)
			later(inst, g, mark - 0.1, function()
				tele(inst, "ring", to, blow("ring", { radius = 30, inner = 14 }), 1.0, g.m.def.dmg, g.m)
			end)
			later(inst, g, mark + 0.05, function()
				g.glide += 1
				put(g, 0)
				g.fell = (g.fell or 0) + 1
				show(g.m, "stuck", T.stuck[stage], "cast")
				once(inst, g, "stuck", "Its point is stuck in the floor. Hit it now!", "good")
				openUp(inst, boss, g, T.stuck[stage])
			end)
		end)
		return T.rise + mark + T.stuck[stage]
	end
	-- halves, quarters, eighths: `n` lines through one place, from wall to wall
	local function star(inst: any, room: any, g: any, at: Vector3, n: number, turn: number, mark: number)
		local long = g.reach * 1.5
		for k = 0, n - 1 do
			local a = turn + k * math.pi / n
			local dir = V3(math.cos(a), 0, math.sin(a))
			lineAt(inst, room, g, at - dir * (long / 2), dir, long, T.width, mark, "cut")
		end
	end
	function DO.cut(inst: any, room: any, _boss: any, g: any, here: { any }, stage: number): number
		local n = T.cut[stage]
		local p = here[g.bag % #here + 1]
		local at = within(room, p.at:Lerp(room.layout.center, if stage == 1 then 0.1 else 0.35), 20)
		local turn = math.rad((g.bag * 37) % 90)
		show(g.m, "cut", T.mark)
		g.cuts = (g.cuts or 0) + 1
		star(inst, room, g, at, n, turn, T.mark)
		once(inst, g, "cut" .. stage, ({ "It cuts the floor in halves. Pick a side!", "Quarters. Stand in the middle of one!", "Eighths. Go to the wide end, near the wall!" })[stage], "danger")
		-- (and once more, turned: what was a line is safe now)
		local times = if stage == 1 then 2 else 1
		for k = 1, times do
			later(inst, g, k * (T.mark + 0.35), function()
				star(inst, room, g, at, n, turn + k * math.pi / (2 * n), T.again + 0.1)
			end)
		end
		return (times + 1) * (T.mark + 0.35) - 0.1
	end
	function DO.lanes(inst: any, room: any, _boss: any, g: any, _here: { any }, stage: number): number
		show(g.m, "lanes", 1.35)
		local c, s = room.layout.center, room.layout.size
		local step = if stage >= 2 then 15 else 18
		local across = g.bag % 2 == 0
		local dir = if across then V3(1, 0, 0) else V3(0, 0, 1)
		local side = if across then V3(0, 0, 1) else V3(1, 0, 0)
		local long, wide = (if across then s.X else s.Y) - 4, if across then s.Y else s.X
		local n = math.floor(wide / step / 2)
		for pass = 0, 1 do
			later(inst, g, pass * 1.55, function()
				for k = -n, n do
					if (k + pass) % 2 == 0 and math.abs(k * step) < wide / 2 - 2 then
						lineAt(inst, room, g, c + side * (k * step) - dir * (long / 2), dir, long, step * 0.86, 1.35, "lanes")
					end
				end
			end)
		end
		once(inst, g, "lanes", "Every other lane first, then the rest. Step over when they've fallen.", nil)
		return 3.1
	end
	function DO.bobs(inst: any, room: any, _boss: any, g: any, _here: { any }, stage: number): number
		show(g.m, "bobs", 1.15, "cast")
		local n = if stage >= 2 then 5 else 4
		for k = 0, n - 1 do
			later(inst, g, k * 0.5, function()
				for i, p in X.playersAt(inst) do
					local was = g.seen and g.seen[p.player]
					local go = if was then V3(p.at.X - was.X, 0, p.at.Z - was.Z) else V3(0, 0, 0)
					local to = if k % 2 == 1 and go.Magnitude > 1 then p.at + go.Unit * math.min(12, go.Magnitude * 2) else p.at
					tele(inst, "circle", V3(to.X, room.layout.floorY, to.Z), blow("bobs", { radius = 8 + (i + k) % 2 }), 1.15, g.m.def.dmg, g.m)
				end
			end)
		end
		return n * 0.5 + 0.9
	end
	function DO.needle(inst: any, _room: any, g: any, here: { any }): boolean
		for _, p in here do
			if flat(p.at, g.at) < 15 then
				show(g.m, "needle", 0.95, "cast")
				tele(inst, "circle", g.at, blow("needle", { radius = 17 }), 0.95, g.m.def.dmg, g.m)
				return true
			end
		end
		return false
	end

	-- ── the pin ──
	local function unpin(inst: any, g: any, how: string)
		local h = g.held
		g.held = nil
		if not h then
			return
		end
		g.pinEnd = how
		pcall(function()
			g.m.model:SetAttribute("PlumbPins", nil)
		end)
		if h.ally then
			X.kings.freed(inst, how == "cut")
		elseif h.player then
			local w = X.L.walking[h.player]
			local ch = h.player.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if w then
				w.invulnUntil = math.min(w.invulnUntil or 0, os.clock() + 0.6)
			end
			pcall(function()
				root.Anchored = false
				root:SetNetworkOwner(h.player)
			end)
			if how == "late" and root then
				pcall(function()
					if w then
						w.invulnUntil = 0
					end
					X.L.strikePlayer(g.m, h.player, X.D().atMost(h.player, g.m.def.dmg * T.share.pin, T.most.pin))
				end)
			end
		end
	end
	function DO.pin(inst: any, room: any, boss: any, g: any, here: { any }): number
		local P = T.pin
		local ally = X.kings.where(inst)
		show(g.m, "pin", P.mark)
		g.pins = (g.pins or 0) + 1
		if ally then
			-- (it never misses somebody who thinks they are the one to be careful of)
			tele(inst, "circle", ally, { radius = P.radius, share = 0, most = 0.01, motion = "slam", own = "plumb" }, P.mark, 0, nil)
			later(inst, g, P.mark + 0.03, function()
				local at = X.kings.pin(inst)
				if not at then
					return
				end
				g.held = { ally = true, at = at, hits = 0, untilT = os.clock() + P.hold }
				pcall(function()
					g.m.model:SetAttribute("PlumbPins", at)
				end)
				X.say(inst, "It has pinned your ally! Go to the line and strike it three times.", "danger")
			end)
			return P.mark + 0.5
		end
		local pick = here[g.pins % #here + 1]
		local at = V3(pick.at.X, room.layout.floorY, pick.at.Z)
		once(inst, g, "pin", "A line is coming down for you. Get out from under it!", "danger")
		tele(inst, "circle", at, { radius = P.radius, share = 0, most = 0.01, motion = "slam", own = "plumb" }, P.mark, 0, nil)
		later(inst, g, P.mark + 0.03, function()
			local caught = nil
			for _, p in X.playersAt(inst) do
				if not caught and not p.dashing and flat(p.at, at) <= P.radius - 1 then
					caught = p
				end
			end
			if not caught then
				g.missed = (g.missed or 0) + 1
				once(inst, g, "missed", "It pinned the floor. It has to pull itself loose: hit it!", "good")
				openUp(inst, boss, g, P.open)
				return
			end
			local ch = caught.player.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if not root then
				return
			end
			local w = X.L.walking[caught.player]
			g.held = { player = caught.player, at = V3(caught.at.X, room.layout.floorY, caught.at.Z), hits = 0, untilT = os.clock() + P.you }
			if w then
				w.invulnUntil = math.max(w.invulnUntil or 0, g.held.untilT + 0.2)
			end
			pcall(function()
				root.AssemblyLinearVelocity = V3(0, 0, 0)
				root.Anchored = true
				g.m.model:SetAttribute("PlumbPins", g.held.at)
			end)
			X.say(inst, "Pinned! Strike the line: three blows cut it.", "danger")
		end)
		return P.mark + 0.4
	end
	-- (every step while somebody is held: blows struck at the foot of the line)
	local function watchPin(inst: any, boss: any, g: any, now: number)
		local h = g.held
		if not h then
			return
		end
		h.hits += X.kings.blows(inst, h.at, T.pin.near, h)
		pcall(function()
			g.m.model:SetAttribute("PlumbCut", math.min(h.hits, T.pin.blows))
		end)
		if h.hits >= T.pin.blows then
			g.cutLoose = (g.cutLoose or 0) + 1
			unpin(inst, g, "cut")
			X.say(inst, "The line's cut! It lost its grip. Hit it!", "good")
			openUp(inst, boss, g, T.pin.open)
			g.nextAt = math.max(g.nextAt or 0, now + T.pin.open * 0.7)
		elseif now >= h.untilT then
			unpin(inst, g, "late")
			X.say(inst, if h.ally then "Your ally is down. They'll need a while." else "It let you go, hard. Three blows would have cut it.", "danger")
		end
	end

	-- ── the last tenth: it swings ──
	local function swing(inst: any, room: any, boss: any, g: any): number
		local S = T.swing
		g.swinging = true
		show(g.m, "swing", S.passes * S.n * S.step + S.mark, "cast")
		X.say(inst, "It's swinging! Line after line, over and back. Let one fall, then step over behind it.", "danger")
		local c, s = room.layout.center, room.layout.size
		local wide = s.X - 4
		local deep = s.Y - 6
		local start = 0.8
		for pass = 0, S.passes - 1 do
			for k = 1, S.n do
				later(inst, g, start + (pass * (S.n + 1) + k - 1) * S.step, function()
					local i = if pass % 2 == 0 then k else S.n + 1 - k
					local z = c.Z - deep / 2 + (i - 0.5) * deep / S.n
					lineAt(inst, room, g, V3(c.X - wide / 2, 0, z), V3(1, 0, 0), wide, deep / S.n * 0.92, S.mark, "swing")
				end)
			end
		end
		local all = start + (S.passes * (S.n + 1)) * S.step + S.mark
		later(inst, g, all, function()
			g.snapped, g.lean = true, 0.2
			put(g, 0)
			show(g.m, "snapped", S.open, "cast")
			X.say(inst, "Its line snapped. It leans! Now!", "good")
			X.kings.last(inst)
			openUp(inst, boss, g, S.open)
		end)
		return all + S.open
	end

	function W.step(inst: any, room: any, boss: any, now: number)
		local g = boss.plumb
		if not g then
			return
		end
		local m = g.m
		m.busyUntil = math.huge
		watchPin(inst, boss, g, now)
		if room.holdUntil or (m.inertUntil or 0) > now then
			g.nextAt = math.max(g.nextAt or 0, now + 1)
			if g.high > 0 then
				g.glide = (g.glide or 0) + 1
				put(g, 0)
			end
			return
		end
		local here = X.playersAt(inst)
		if #here == 0 then
			return
		end
		X.kings.fight(inst, room, boss, now)
		once(inst, g, "start", "It only knows one way: straight down. Watch the floor, and hit it while it's stuck.", nil)
		local stage = stageOf(boss)
		if stage >= 3 and not g.swinging then
			unpin(inst, g, "over")
			g.nextAt = now + swing(inst, room, boss, g)
			return
		end
		g.pinAt = if stage >= 2 then g.pinAt or now + T.pin.first else nil
		if now < (g.nextAt or 0) or now < (g.openUntil or 0) then
			return
		end
		g.bag += 1
		local took
		if g.pinAt and now >= g.pinAt and not g.held and stage == 2 then
			g.pinAt = now + T.pin.every
			took = DO.pin(inst, room, boss, g, here)
		elseif g.bag % 3 == 0 and DO.needle(inst, room, g, here) then
			took = 0.95
		else
			g.turnN = (g.turnN or 0) + 1
			local bag = BAG[(math.floor((g.turnN - 1) / 5) % #BAG) + 1]
			took = DO[bag[(g.turnN - 1) % 5 + 1]](inst, room, boss, g, here, stage)
		end
		g.seen = {}
		for _, p in here do
			g.seen[p.player] = p.at
		end
		g.nextAt = now + took + math.max(0.35, T.gap[stage] - 1.2)
	end

	function W.line(_inst: any, boss: any): string
		local g = boss.plumb
		if g and g.held then
			return string.format("Cut the line: %d of %d", math.min(g.held.hits, T.pin.blows), T.pin.blows)
		elseif g and g.swinging then
			return if g.snapped then "The Plumb Line: it leans" else "The Plumb Line: step over behind each line"
		end
		return "The Plumb Line: stand between its lines"
	end
	function W.free(inst: any, boss: any)
		local g = boss.plumb
		if g then
			unpin(inst, g, "over")
		end
	end
	return W
end

return Plumb
