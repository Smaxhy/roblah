--[[
	THE WEIGHER (server/HunterLive/Measure; the boss of the Measure's first act). A pair of brass scales with a
	body between them. He stands in the middle of his room and doesn't turn: a white line runs through him from
	wall to wall, and the two halves of the floor are his two pans.

	THE PANS. A blow lands in the pan of the side you struck from. The beam leans to the heavier one (the
	model's Tilt, -1 left to 1 right as he looks at it: the floor's own left and right are `L` and `R` here), and
	every RECKON seconds he reckons:
		level      he can't strike. He stands open.
		not level  the heavier half of the floor is struck, with the difference: the further off, the harder.
	He never heals from it, and it never takes more than its share of anybody (MOST).

	HIS OWN BLOWS, one at a time in an order of his (`BAG`), every one marked:
		weights   three falls of weights, where you stand and where you were going
		tare      he wipes the pan: the floor round him, then the ring outside it
		rule      ruled lines down the whole room, and then the gaps between them
		short     two wedges swung round the room, a quarter turn at a time
		cast      one weight thrown the length of the room at whoever is furthest off
		sweep     (plain) a pan swung at whoever stands close

	FROM 60%: he puts somebody IN a pan. Marked, and you can step out of it: then the pan comes down empty and he
	is open. Caught, you hang there HANG seconds at the most; three good blows on him by anybody (you as well)
	break the chain. Nothing else hits you up there, and at the end you are always back on the floor.
	He learns: the same move for the third time running glances off (server/HunterLive/BossRules).
	THE LAST TENTH: nothing brings him down before it. He pulls his own pans off. Five, four, three, two, one: the halves of the floor are struck in
	turn, on the count, and after the last he is open for as long as it takes to say it.

	The same for everybody: his numbers are his Gate's (tests/scale_fixed_check).
]]
local Weigher = {}

local V3 = Vector3.new

Weigher.TUNE = {
	first = 9, reckon = 11, reckonLater = 10, -- (seconds from one reckoning to the next)
	level = 0.24, -- (this close, of all that landed, is level)
	least = 0.012, -- (of his Health: less than this in both pans is nothing to weigh)
	open = 3.2, openPan = 2.4, openLast = 6,
	mark = 1.5, wrote = 0.6, -- (the reckoning's mark; and that much longer with Warden Seo's list)
	gap = { 2.5, 2.05, 1.75 }, -- (between his blows, by stage)
	-- (an S-rank with a good build stands five or six of these with nothing drunk, a well-geared one seven)
	share = { weights = 1.4, tare = 1.9, rule = 1.8, short = 1.95, cast = 2.3, sweep = 1.25, pan = 1.3 },
	strike = { 1.6, 3 }, -- (the reckoning: barely off, and all in one pan)
	most = { blow = 0.32, strike = { 0.3, 0.62 }, drop = 0.26, count = 0.4 }, -- (of anybody's Health)
	pan = { first = 7, every = 21, mark = 1.35, radius = 8.5, hang = 4.5, blows = 3 },
	count = { mark = 1.25, step = 1.35, n = 5 },
	keep = { 0.095, 0.03, 25 },
	mend = 0.4, low = 0.3, -- (the family's one call)
}
local BAG = { { "weights", "tare", "cast", "short", "rule" }, { "short", "weights", "rule", "tare", "cast" }, { "rule", "short", "tare", "weights", "cast" } }

function Weigher.install(X: any): any
	local W: any = {}
	local T = Weigher.TUNE

	local function tele(...: any)
		local D = X.D()
		if D then
			D.telegraph(...)
		end
	end
	-- (what he is doing, for whoever draws it: the model's own attributes)
	local function show(m: any, what: string, secs: number)
		pcall(function()
			m.model:SetAttribute("WeigherDoes", what)
			m.model:SetAttribute("WeigherFor", secs)
			m.model:SetAttribute("WeigherN", (m.model:GetAttribute("WeigherN") or 0) + 1)
			m.model:SetAttribute("BossMotion", "slam")
			m.model:SetAttribute("BossWind", secs)
			m.model:SetAttribute("BossImpact", workspace:GetServerTimeNow() + secs)
		end)
	end
	-- a thing said once a fight, the first time it matters
	local function once(inst: any, g: any, key: string, line: string, tone: string?)
		if not g.told[key] then
			g.told[key] = true
			X.say(inst, line, tone)
		end
	end
	-- which half a place is in: "L" or "R"
	local function sideOf(g: any, p: Vector3): string
		return if (p - g.at):Dot(g.right) >= 0 then "R" else "L"
	end
	local function flat(a: Vector3, b: Vector3): number
		return V3(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	local function placeOf(life: any): Vector3?
		for player in X.L.walking do
			local s = X.H.sessions[player]
			if s and X.L.lifeOf(s) == life then
				local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				return r and r.Position
			end
		end
		return nil
	end

	-- the beam: the body's own joint (Hunter/MonsterPack's "Beam", or nothing on a stand-in) and the attribute
	local function tilt(g: any, to: number)
		to = math.clamp(to, -1, 1)
		if math.abs(to - (g.tilt or 9)) < 0.02 then
			return
		end
		g.tilt = to
		pcall(function()
			g.m.model:SetAttribute("Tilt", math.floor(to * 100 + 0.5) / 100)
			for _, j in g.joints do
				j[1].C0 = j[2] * CFrame.Angles(0, 0, j[3] * math.rad(to * 19))
			end
		end)
	end
	function W.lean(g: any): number
		local all = g.L + g.R
		return if all <= 0 then 0 else (g.R - g.L) / all
	end

	function W.boss(inst: any, room: any, boss: any)
		local m = boss.m
		local root = m.model.PrimaryPart
		local layout = room.layout
		local at = if root then V3(root.Position.X, layout.floorY, root.Position.Z) else layout.center
		-- (he looks at the way in, down the length of the room)
		local near = layout.near or (layout.center + V3(0, 0, 10))
		local face = V3(0, 0, if near.Z >= at.Z then 1 else -1)
		local g: any = {
			m = m, at = at, face = face, right = V3(-face.Z, 0, face.X), L = 0, R = 0, told = {}, bag = 0, joints = {},
			hands = {}, fromT = os.clock(), hits = 0,
		}
		boss.weigh = g
		m.busyUntil = math.huge -- (he doesn't walk and he doesn't turn: MonsterAI leaves him to this)
		m.noTurn = true
		for _, j in m.model:GetDescendants() do
			if j:IsA("Motor6D") and (j.Name == "BeamJoint" or j.Name == "PanLJoint" or j.Name == "PanRJoint") then
				table.insert(g.joints, { j, j.C0, if j.Name == "BeamJoint" then -1 else 1 })
			end
		end
		pcall(function()
			m.model:PivotTo(CFrame.lookAt(root.Position, root.Position + face))
			root.Anchored = true
			m.model:SetAttribute("Weigher", true)
			m.model:SetAttribute("WeigherAt", at)
			m.model:SetAttribute("WeigherFace", face)
			game:GetService("CollectionService"):AddTag(m.model, "Weigher") -- (client/MeasureLook)
			m.model:SetAttribute("WeigherReach", math.floor(math.min(layout.size.X, layout.size.Y) / 2))
		end)
		tilt(g, 0)
		-- what lands on him lands in a pan
		local under = m.guard or X.H.guardHit
		m.guard = function(x: any, amount: number, crit: boolean?, life: any): (number, boolean?)
			local got, soaked = under(x, amount, crit, life)
			-- (he doesn't fall before his count has been seen; and never holds out longer than KEEP[3] seconds)
			local hp, now = X.hpOf(x), os.clock()
			local least = boss.maxHp * (if not g.counted then T.keep[1] elseif not g.nought then T.keep[2] else 0)
			if got > 0 and least > 0 and hp - got < least then
				g.keptAt = g.keptAt or now
				if now - g.keptAt < T.keep[3] then
					got = math.max(0, hp - least)
				end
			end
			if got > 0 then
				local where = life and placeOf(life)
				if where then
					g[sideOf(g, where)] += got
				else
					g.L += got / 2
					g.R += got / 2
				end
				if g.held and life then
					g.heldHits += 1
				end
			end
			return got, soaked
		end
	end

	-- ── his blows ──
	local function alive(inst: any, g: any): boolean
		return not inst.done and X.hpOf(g.m) > 0
	end
	local function blow(inst: any, g: any, key: string, extra: any?): any
		local o = extra or {}
		o.share, o.most, o.motion, o.own = T.share[key], T.most.blow, "slam", "weigher"
		return o
	end
	local function later(inst: any, g: any, after: number, fn: () -> ())
		task.delay(after, function()
			if alive(inst, g) and not (inst.intro and os.clock() < inst.intro.untilT - 0.2) then
				fn()
			end
		end)
	end
	local DO: any = {}
	function DO.weights(inst: any, room: any, g: any, here: { any }, stage: number): number
		local n = if stage >= 2 then 4 else 3
		show(g.m, "weights", 1.15)
		for k = 0, n - 1 do
			later(inst, g, k * 0.6, function()
				for i, p in X.playersAt(inst) do
					local was = g.seen and g.seen[p.player]
					local go = if was then V3(p.at.X - was.X, 0, p.at.Z - was.Z) else V3(0, 0, 0)
					-- (where they are, and then where they are going)
					local to = if k % 2 == 1 and go.Magnitude > 1 then p.at + go.Unit * math.min(12, go.Magnitude * 2) else p.at
					tele(inst, "circle", V3(to.X, room.layout.floorY, to.Z), blow(inst, g, "weights", { radius = 9 + (i - 1) % 2 }), 1.15, g.m.def.dmg, g.m)
				end
			end)
		end
		return n * 0.6 + 0.9
	end
	function DO.tare(inst: any, _room: any, g: any, _here: { any }, stage: number): number
		show(g.m, "tare", 1.2)
		tele(inst, "circle", g.at, blow(inst, g, "tare", { radius = 24 }), 1.2, g.m.def.dmg, g.m)
		later(inst, g, 0.85, function()
			tele(inst, "ring", g.at, blow(inst, g, "tare", { radius = 50, inner = 24 }), 1.2, g.m.def.dmg, g.m)
		end)
		if stage >= 2 then
			later(inst, g, 1.7, function()
				tele(inst, "circle", g.at, blow(inst, g, "tare", { radius = 24 }), 1.1, g.m.def.dmg, g.m)
			end)
			return 2.9
		end
		return 2.1
	end
	function DO.rule(inst: any, room: any, g: any, _here: { any }, stage: number): number
		-- (ruled down the room, away from him and past him; nobody is ever more than half a strip from a gap)
		show(g.m, "rule", 1.35)
		local wide = 13
		local long = room.layout.size.Y - 8
		local from = g.at + g.face * ((room.layout.center - g.at):Dot(g.face) - long / 2)
		local function strips(off: number, after: number)
			later(inst, g, after, function()
				for k = -3, 3 do
					tele(inst, "line", from + g.right * ((k * 2 + off) * wide), blow(inst, g, "rule", { dir = g.face, length = long, width = wide - 1 }), 1.35, g.m.def.dmg, g.m)
				end
			end)
		end
		strips(0.5, 0)
		strips(1.5, 1.15)
		if stage >= 3 then
			strips(0.5, 2.3)
			return 3.7
		end
		return 2.6
	end
	function DO.short(inst: any, _room: any, g: any, here: { any }, stage: number): number
		show(g.m, "short", 1.25)
		local p = here[g.bag % #here + 1]
		local to = V3(p.at.X - g.at.X, 0, p.at.Z - g.at.Z)
		local dir = if to.Magnitude > 1 then to.Unit else g.face
		local a0 = math.atan2(dir.Z, dir.X)
		local way = if g.bag % 2 == 0 then 1 else -1
		local n = if stage >= 2 then 4 else 3
		for k = 0, n - 1 do
			later(inst, g, k * 0.95, function()
				local a = a0 + way * k * math.rad(62)
				for s = 0, 1 do
					local d = V3(math.cos(a + s * math.pi), 0, math.sin(a + s * math.pi))
					tele(inst, "cone", g.at, blow(inst, g, "short", { radius = 78, angle = 66, dir = d }), 1.25, g.m.def.dmg, g.m)
				end
			end)
		end
		return n * 0.95 + 0.7
	end
	function DO.cast(inst: any, room: any, g: any, here: { any }, stage: number): number
		show(g.m, "cast", 1.05)
		local n = if stage >= 2 then 2 else 1
		for k = 0, n - 1 do
			later(inst, g, k * 0.8, function()
				local best, far = nil, -1
				for i, p in X.playersAt(inst) do
					local d = flat(p.at, g.at) + (if k == 1 and i == 1 and #here > 1 then -60 else 0)
					if d > far then
						best, far = p, d
					end
				end
				if not best then
					return
				end
				local to = V3(best.at.X - g.at.X, 0, best.at.Z - g.at.Z)
				local dir = if to.Magnitude > 1 then to.Unit else g.face
				tele(inst, "line", g.at + dir * 4, blow(inst, g, "cast", { dir = dir, length = math.max(40, to.Magnitude + 22), width = 12 }), 1.05, g.m.def.dmg, g.m)
				later(inst, g, 0.35, function()
					tele(inst, "circle", V3(best.at.X, room.layout.floorY, best.at.Z), blow(inst, g, "cast", { radius = 13 }), 1.15, g.m.def.dmg * 0.7, g.m)
				end)
			end)
		end
		return n * 0.8 + 1
	end
	function DO.sweep(inst: any, _room: any, g: any, here: { any }): boolean
		for _, p in here do
			local to = V3(p.at.X - g.at.X, 0, p.at.Z - g.at.Z)
			if to.Magnitude < 22 then
				show(g.m, "sweep", 0.8)
				tele(inst, "cone", g.at, blow(inst, g, "sweep", { radius = 26, angle = 110, dir = if to.Magnitude > 0.5 then to.Unit else g.face }), 0.8, g.m.def.dmg, g.m)
				return true
			end
		end
		return false
	end
	W.blows = DO
	-- (and he learns, as every boss at the top does: the same move three times running glances off. What else
	-- they have, a rule, attacks and a last tenth, he has of his own: server/HunterLive/BossRules)
	local Rules = script.Parent.Parent:FindFirstChild("BossRules")
	if Rules then
		pcall(function()
			(require(Rules) :: any).add("measure_weigher", { always = true, learns = true, last = false, moves = {} })
		end)
	end

	-- one half of the floor, struck
	local function half(inst: any, room: any, g: any, side: string, after: number, share: number, most: number)
		local size = room.layout.size
		local off = (room.layout.center - g.at):Dot(g.right)
		-- (from the line to the wall on that side)
		local edge = if side == "R" then size.X / 2 + off else size.X / 2 - off
		local wide = math.max(30, edge - 3)
		local mid = g.right * ((if side == "R" then 1 else -1) * (wide / 2 + 1))
		local long = size.Y - 6
		local from = g.at + g.face * ((room.layout.center - g.at):Dot(g.face) - long / 2) + mid
		tele(inst, "line", from, { dir = g.face, length = long, width = wide, share = share, most = most, motion = "slam", own = "weigher" }, after, g.m.def.dmg, g.m)
	end

	local function reckon(inst: any, room: any, boss: any, g: any, now: number): number
		local all = g.L + g.R
		local lean = W.lean(g)
		local D = X.D()
		local light = all < boss.maxHp * T.least
		g.count = (g.count or 0) + 1
		if not light and math.abs(lean) <= T.level then
			g.L, g.R = 0, 0
			g.level = (g.level or 0) + 1
			tilt(g, 0)
			show(g.m, "level", T.open)
			once(inst, g, "level", "Level! It has nothing to strike with. Hit it now!", "good")
			g.openUntil = now + T.open
			D.openBoss(inst, boss, T.open, true)
			return T.open
		end
		local side = if lean >= 0 then "R" else "L"
		local off = math.clamp((math.abs(lean) - T.level) / (1 - T.level), 0, 1)
		if light then
			-- (nobody has touched him: he takes the half with the most of you in it)
			local n = 0
			for _, p in X.playersAt(inst) do
				n += if sideOf(g, p.at) == "R" then 1 else -1
			end
			side, off = if n >= 0 then "R" else "L", 0.5
		end
		local mark = T.mark + (if inst.measureHelp == "tm_wrote" then T.wrote else 0)
		g.L, g.R = 0, 0
		g.struck = (g.struck or 0) + 1
		tilt(g, if side == "R" then 1 else -1)
		show(g.m, "strike", mark)
		pcall(function()
			g.m.model:SetAttribute("WeigherSide", side)
			g.m.model:SetAttribute("WeigherOff", math.floor(off * 100))
		end)
		once(inst, g, "strike", "One pan was heavier. It strikes that half with the difference. Cross the line!", "danger")
		half(inst, room, g, side, mark, T.strike[1] + (T.strike[2] - T.strike[1]) * off, T.most.strike[1] + (T.most.strike[2] - T.most.strike[1]) * off)
		later(inst, g, mark + 0.3, function()
			tilt(g, 0)
		end)
		return mark + 0.5
	end

	-- ── somebody in a pan ──
	local function letGo(inst: any, room: any, g: any, how: string)
		local h = g.held
		g.held = nil
		if not h then
			return
		end
		pcall(function()
			g.m.model:SetAttribute("WeigherHolds", nil)
		end)
		local w = X.L.walking[h.player]
		if w then
			w.invulnUntil = math.min(w.invulnUntil or 0, os.clock() + 0.6)
		end
		local ch = h.player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		pcall(function()
			root.Anchored = false
			local to = V3(h.back.X, room.layout.floorY + 3.5, h.back.Z)
			ch:PivotTo(CFrame.lookAt(to, V3(g.at.X, to.Y, g.at.Z)))
			root.AssemblyLinearVelocity = V3(0, 0, 0)
			root:SetNetworkOwner(h.player)
		end)
		if how == "dropped" then
			local D = X.D()
			pcall(function()
				if w then
					w.invulnUntil = 0
				end
				X.L.strikePlayer(g.m, h.player, D.atMost(h.player, g.m.def.dmg * T.share.pan, T.most.drop))
			end)
			X.say(inst, "Weighed, and put down hard. Three good blows break the chain.", "danger")
		end
		g.lastHeld = h.player
		g.freed = how
	end
	local function panOf(g: any, side: number): Vector3
		-- (the pan itself, where the body has one: Hunter/MonsterPack)
		for _, j in g.joints do
			if j[1].Name == (if side > 0 then "PanRJoint" else "PanLJoint") and j[1].Part1 then
				local p = j[1].Part1.CFrame.Position
				return V3(p.X, g.at.Y, p.Z)
			end
		end
		local r = g.m.model.PrimaryPart
		local reach = if r then math.max(11, r.Size.X * 0.5 + 9) else 12
		return g.at + g.right * (side * reach) + g.face * 3
	end
	function DO.pan(inst: any, room: any, boss: any, g: any, here: { any }): number
		-- (never the same one twice running, when there is somebody else)
		local pick = nil
		for i = 1, #here do
			local p = here[(g.bag + i) % #here + 1]
			if p.player ~= g.lastHeld or #here == 1 then
				pick = p
				break
			end
		end
		pick = pick or here[1]
		local at = V3(pick.at.X, room.layout.floorY, pick.at.Z)
		show(g.m, "pan", T.pan.mark)
		once(inst, g, "pan", "A pan is coming down on you. Get out from under it!", "danger")
		tele(inst, "circle", at, { radius = T.pan.radius, share = 0, most = 0.01, motion = "slam", own = "weigher" }, T.pan.mark, 0, nil)
		later(inst, g, T.pan.mark + 0.03, function()
			local caught = nil
			for _, p in X.playersAt(inst) do
				if not caught and flat(p.at, at) <= T.pan.radius - 1 and not p.dashing and (p.player == pick.player or flat(p.at, at) < 5) then
					caught = p
				end
			end
			local D = X.D()
			if not caught then
				g.empty = (g.empty or 0) + 1
				once(inst, g, "empty", "The pan came down empty. It's open!", "good")
				g.openUntil = os.clock() + T.openPan
				D.openBoss(inst, boss, T.openPan, true)
				return
			end
			local ch = caught.player.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if not root then
				return
			end
			local side = if sideOf(g, caught.at) == "R" then 1 else -1
			local up = panOf(g, side)
			g.held = { player = caught.player, untilT = os.clock() + T.pan.hang, side = side, back = panOf(g, side) + g.face * 8 }
			g.heldHits = 0
			g.weighed = (g.weighed or 0) + 1
			local w = X.L.walking[caught.player]
			if w then
				w.invulnUntil = math.max(w.invulnUntil or 0, g.held.untilT + 0.2)
			end
			pcall(function()
				ch:PivotTo(CFrame.lookAt(up + V3(0, 8, 0), V3(g.at.X, up.Y + 8, g.at.Z)))
				root.AssemblyLinearVelocity = V3(0, 0, 0)
				root.Anchored = true
				g.m.model:SetAttribute("WeigherHolds", caught.player.UserId)
				g.m.model:SetAttribute("WeigherHand", side)
			end)
			tilt(g, side)
			X.say(inst, "You're in the pan! Strike it: three good blows break the chain.", "danger")
		end)
		return T.pan.mark + 0.4
	end

	-- the last tenth
	local function countdown(inst: any, room: any, boss: any, g: any): number
		local C = T.count
		show(g.m, "count", C.n * C.step)
		g.counted = true
		X.say(inst, "Its pans are off. Watch the beam: left, right, left. Step over the line on the count!", "danger")
		pcall(function()
			g.m.model:SetAttribute("PansOff", true)
		end)
		local first = "R"
		local here = X.playersAt(inst)
		if here[1] then
			first = sideOf(g, here[1].at)
		end
		for k = 0, C.n - 1 do
			later(inst, g, k * C.step, function()
				local side = if k % 2 == 0 then first else (if first == "R" then "L" else "R")
				tilt(g, if side == "R" then 1 else -1)
				pcall(function()
					g.m.model:SetAttribute("WeigherCount", C.n - k)
				end)
				half(inst, room, g, side, C.mark, 2.4, T.most.count)
			end)
		end
		local all = C.n * C.step + 0.3
		later(inst, g, all, function()
			tilt(g, 0)
			g.openUntil = os.clock() + T.openLast
			g.nought = true
			X.say(inst, "Nought. It has nothing left. Now!", "good")
			X.D().openBoss(inst, boss, T.openLast, true)
		end)
		return all + T.openLast
	end

	function W.step(inst: any, room: any, boss: any, now: number)
		local g = boss.weigh
		if not g then
			return
		end
		local m = g.m
		m.busyUntil = math.huge
		-- (whoever is up there comes down, whatever happens to them or to him)
		local h = g.held
		if h then
			local hum = h.player.Character and h.player.Character:FindFirstChildOfClass("Humanoid")
			if inst.players[h.player] ~= "in" or not hum or hum.Health <= 0 then
				letGo(inst, room, g, "gone")
			elseif g.heldHits >= T.pan.blows then
				letGo(inst, room, g, "broke")
				g.broke = (g.broke or 0) + 1
				X.say(inst, "The chain's broken! It's off balance.", "good")
				g.openUntil = now + T.openPan
				X.D().openBoss(inst, boss, T.openPan, true)
				g.nextAt = math.max(g.nextAt or 0, now + T.openPan)
			elseif now >= h.untilT then
				letGo(inst, room, g, "dropped")
			end
		end
		if room.holdUntil or (m.inertUntil or 0) > now then
			g.nextAt = math.max(g.nextAt or 0, now + 1)
			return
		end
		local here = X.playersAt(inst)
		if #here == 0 then
			return
		end
		-- the beam says how it stands, all the time
		if not g.busyTilt or now >= g.busyTilt then
			if not g.held then
				tilt(g, W.lean(g) * 0.8)
			end
		end
		once(inst, g, "start", "Hit it from both sides of the white line. It weighs what lands on each.", nil)
		-- the family's call
		if inst.measureHelp == "tm_told" and not g.called then
			local player = inst.host
			local hum = player and inst.players[player] == "in" and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 and hum.Health < hum.MaxHealth * T.low then
				g.called = true
				hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * T.mend)
				X.say(inst, "Somebody is counting, a long way off, out loud. It's your family. They've got to a hundred, and they aren't stopping.", "good")
			end
		end
		local stage = boss.phase or 1
		if stage >= 3 and not g.counted then
			g.nextAt = now + countdown(inst, room, boss, g)
			g.busyTilt = g.nextAt
			g.reckonAt = g.nextAt + 6
			return
		end
		if now < (g.nextAt or 0) or now < (g.openUntil or 0) then
			return
		end
		g.reckonAt = g.reckonAt or now + T.first
		g.panAt = if stage >= 2 then g.panAt or now + T.pan.first else nil
		local took
		if now >= g.reckonAt and not g.held then
			took = reckon(inst, room, boss, g, now)
			g.busyTilt = now + took
			g.reckonAt = now + took + (if stage >= 2 then T.reckonLater else T.reckon)
		elseif stage == 2 and g.panAt and now >= g.panAt and not g.held then
			g.panAt = now + T.pan.every
			took = DO.pan(inst, room, boss, g, here)
			g.busyTilt = now + took
		elseif g.held then
			-- (while one hangs there, the rest of them have weights to dodge)
			took = if #here > 1 then DO.weights(inst, room, g, here, 1) else 0.6
		else
			g.bag += 1
			if g.bag % 2 == 1 and DO.sweep(inst, room, g, here) then
				took = 0.8
			else
				g.turn = (g.turn or 0) + 1
				local bag = BAG[(math.floor((g.turn - 1) / 5) % #BAG) + 1]
				local id = bag[(g.turn - 1) % 5 + 1]
				took = DO[id](inst, room, g, here, stage)
			end
		end
		g.seen = {}
		for _, p in here do
			g.seen[p.player] = p.at
		end
		g.nextAt = now + took + math.max(0.35, T.gap[math.clamp(stage, 1, 3)] - 1.2)
	end

	function W.line(inst: any, boss: any): string
		local g = boss.weigh
		if not g then
			return "The Weigher"
		elseif g.held then
			return string.format("Break the chain: %d of %d", math.min(g.heldHits or 0, T.pan.blows), T.pan.blows)
		end
		local lean = W.lean(g)
		return if math.abs(lean) <= T.level then "The Weigher: the pans are level" elseif lean > 0 then "The Weigher: hit it from its other side" else "The Weigher: hit it from its other side"
	end
	function W.free(inst: any, boss: any)
		local g = boss.weigh
		if g and g.held then
			letGo(inst, inst.rooms[boss.room] or inst.rooms[inst.at], g, "gone")
		end
	end
	return W
end

return Weigher
