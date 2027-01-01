--[[
	THE FOUR GUARDIANS (docs/DUNGEON_BENEATH.md; part 1 of the fight with THE SYSTEM, server/HunterLive/Beneath/Fight).
	Each is fought another way:

		Sentinel    slow, and its armor turns nearly everything from the front. Its blade sticks in the slab it broke:
		            that is when it is hit. At half its Health the armor falls off it, and it is quicker
		Judicator   draws figures. What is inside one when it is judged is struck; its walls burn whoever goes through.
		            Every figure stands on corner stones: break one and it is gone, and the Judicator stands open
		Hollow      goes down into a long shadow and comes out behind somebody. Its blow is slow for as long as it
		            climbs out: turn round and strike first, and it never lands
		Architect   builds: walls, columns, bridges over what is gone. What it built hides you, from the Judicator's
		            beams too; then it puts its whole weight on everything, and only who stands behind something is safe

	They come two and two: Sentinel and Hollow, then Judicator and Architect. The more of you, the sooner the next one
	(Guardians.TUNE.join). One warning at a time for somebody alone (FightKit.slot).

		local G = Guardians.new(F, done)     done(): the fourth is down
		G.start()   G.step(now, dt)   G.line() -> string   G.left() -> 0..1 (what is left of all four)   G.clear()
]]
local Kit = require(script.Parent:WaitForChild("FightKit")) :: any
local Guardians = {}
local V3 = Vector3.new

Guardians.TUNE = {
	order = { "sentinel", "hollow", "judicator", "architect" },
	kinds = { sentinel = "sys_sentinel", judicator = "sys_judicator", hollow = "sys_hollow", architect = "sys_architect" },
	-- (of THE SYSTEM's own Health)
	hp = { sentinel = 0.062, judicator = 0.078, hollow = 0.07, architect = 0.08 },
	armor = { front = 0.3, back = 0.7, broken = 0.8, at = 0.5 },
	speed = { sentinel = 15, judicator = 17, hollow = 24, architect = 12 },
	rest = { 2.1, 1.5 }, -- (between two of its own attacks: at first, and under half its Health)
	-- how many of them at once, by how many of you; and how hurt those before must be till the next one comes
	join = { { two = true }, { most = 2 }, { most = 3, at = 0.55 }, { most = 3, at = 0.75 }, { most = 4, at = 0.7 } },
	down = 2.2,
	breath = 0.12, -- (of their Health, for everybody, when one of the four falls)
}

function Guardians.new(F: any, done: () -> ()): any
	local G: any = { list = {}, fell = 0, sent = 0, done = {} :: { [string]: number } }
	local T = Guardians.TUNE
	local X, A, Lay = F.X, F.A, F.Lay
	local flat, toward = F.flat, F.toward
	local hpOf = X.hpOf
	local DO: any = {}
	G.moves = DO

	local function share(q: any): number
		return if q.down then 0 else math.clamp((hpOf(q.m) - 1) / math.max(1, q.m.hum.MaxHealth - 1), 0, 1)
	end
	local function count(id: string)
		G.done[id] = (G.done[id] or 0) + 1
	end
	-- it is beaten: it comes apart where it stands, and then it isn't there any more
	local function fall(q: any)
		if q.down then
			return
		end
		q.down, q.downAt = true, os.clock()
		local m = q.m
		m.inertUntil = math.huge
		F.stand(q.b)
		F.act(m, "down", 0)
		F.cue("sysFell", { who = q.who, body = m.model, at = F.v(q.b.at), secs = T.down })
		if q.figure then
			q.figure.off(true)
		end
		if q.who == "architect" then
			for _, s in table.clone(F.stones) do
				F.smash(s, true)
			end
		end
		G.fell += 1
		F.breath(T.breath)
		F.once("breath", "Each guardian that falls gives you some of your Health back.", "good")
		F.after(T.down, function()
			F.drop(q.b)
			m.summoned = true -- (nothing to collect from it: what it was worth is THE SYSTEM's own)
			pcall(function()
				m.hum.Health = 0
			end)
			if G.fell >= 4 and not G.over then
				G.over = true
				done()
			end
		end)
	end

	local function guard(q: any)
		local m = q.m
		m.guard = function(x: any, amount: number, _crit: boolean?, life: any): (number, boolean?)
			local now = os.clock()
			if q.down or (m.inertUntil or 0) > now then
				return 0, false
			end
			amount = F.takes(amount)
			if q.who == "sentinel" and not q.stuck then
				local k = T.armor.broken
				if not q.bare then
					k = T.armor.back
					local w = life and F.whose(life)
					local r = w and w.Character and w.Character:FindFirstChild("HumanoidRootPart")
					if r and toward(q.b.at, r.Position, q.b.face):Dot(q.b.face) > -0.1 then
						k = T.armor.front
						q.turned = (q.turned or 0) + 1
						if q.turned == 6 then
							F.once("armor", "Its armor turns your blows. Wait till the blade is stuck, or get behind it.", nil)
						end
					end
				end
				amount *= k
			elseif q.who == "hollow" and q.out and now < q.out then
				-- (struck while it climbs out: a few of those, and it never gets its blow off)
				q.caught = (q.caught or 0) + 1
				if q.caught == 3 then
					q.caughtAt = now
				end
			end
			local hp = hpOf(x)
			if hp - amount < 1 then
				amount = math.max(0, hp - 1)
				task.defer(fall, q)
			end
			return amount, nil
		end
	end

	-- ── they come ──
	local function make(who: string, at: Vector3): any
		local kind = T.kinds[who]
		local real = X.H.Monsters.DEFS[kind] ~= nil
		local m = X.H.spawnInto(F.inst, F.room, at, if real then kind else "stone_golem", nil)
		if not m then
			return nil
		end
		pcall(function()
			if not real then
				-- (its own body isn't in the game yet: a plain one of its size)
				local _, size = m.model:GetBoundingBox()
				m.model:ScaleTo(m.model:GetScale() * Lay.TALL[who] / math.max(2, size.Y))
			end
			m.hum.DisplayName = F.B.Words.GUARDIANS[who][1]
		end)
		local hp = math.floor(F.boss.maxHp * T.hp[who])
		m.hum.MaxHealth, m.hum.Health, m.lastHp = hp, hp, hp
		m.elite = nil
		local b = F.body(who, m)
		local root = m.model.PrimaryPart
		pcall(function()
			-- (its root over its own feet: what its box says, else half its height)
			local cf, size = m.model:GetBoundingBox()
			b.up = math.clamp(root.Position.Y - (cf.Position.Y - size.Y / 2), 1, 40)
		end)
		local q: any = { who = who, m = m, b = b, nextAt = os.clock() + 2, turn = 0 }
		m.guardian = q
		guard(q)
		F.put(b, at, toward(at, F.place(0, 60)), true)
		F.act(m, "idle", 0)
		table.insert(G.list, q)
		G.sent += 1
		return q
	end
	-- from high up, with a mark where it lands
	local function land(who: string)
		local p = Lay.POSTS[who]
		local at = F.firm(F.place(p[1], p[2]))
		local q = make(who, at)
		if not q then
			return
		end
		q.nextAt = os.clock() + 3.2
		q.m.inertUntil = os.clock() + 1.5
		F.put(q.b, at + V3(0, 150, 0), nil, true)
		F.leap(q.b, at, 1.1, 0, function()
			F.cue("sysLand", { at = F.v(at), who = who })
			F.act(q.m, "land", 0)
		end)
		F.mark("sen_stamp", q.m, { at = at, r = 20, wind = 1.1, motion = "sys_land" })
		-- (its name is written by client/Beneath/Panel as it lands)
		return q
	end
	function G.start()
		for k = 1, 2 do
			local who = T.order[k]
			local p = Lay.POSTS[who]
			make(who, F.place(p[1], p[2]))
		end
	end
	function G.up(): { any }
		local out = {}
		for _, q in G.list do
			if not q.down then
				table.insert(out, q)
			end
		end
		return out
	end
	function G.left(): number
		local n = 4 - #G.list
		for _, q in G.list do
			n += share(q)
		end
		return n / 4
	end
	local function more(now: number)
		if G.sent >= 4 or now < (G.sentAt or 0) then
			return
		end
		local up = G.up()
		local J = T.join[math.min(F.count(), #T.join)]
		local yes
		if J.two then
			yes = #up == 0 or G.sent == 3
		else
			local worst = 0
			for _, q in up do
				worst = math.max(worst, share(q))
			end
			yes = #up < 2 or (#up < J.most and worst <= J.at)
		end
		if yes then
			land(T.order[G.sent + 1])
			G.sentAt = now + 4.5
		end
	end

	-- ── one of you ── (each of them prefers another)
	local function target(q: any, here: { any }): any
		q.turn += 1
		if #here == 1 then
			return here[1]
		end
		if q.turn % 2 == 0 then
			return (F.nearest(q.b.at, here))
		end
		return F.pick(here)
	end
	local function floor(at: Vector3): Vector3
		return V3(at.X, F.c.Y, at.Z)
	end
	-- how long the line from here is till the plate ends (something has to be there to run on)
	local function run(at: Vector3, dir: Vector3, most: number): number
		local good = 6
		for d = 6, most, 4 do
			if F.holds(at + dir * d) then
				good = d
			else
				break
			end
		end
		return good
	end

	-- ══ THE SENTINEL ══
	function DO.sen_cleave(q: any, p: any): number
		local b, row = q.b, A.sen_cleave
		F.turn(b, p.at)
		local wind = F.wind("sen_cleave")
		F.act(q.m, "sen_cleave", wind, p.at)
		F.mark("sen_cleave", q.m, { at = floor(b.at), dir = b.face })
		F.after(wind, function()
			if q.down then
				return
			end
			-- (it broke what it struck, and it is stuck in it)
			local tip = b.at + b.face * 30
			local i = Lay.tileAt(tip.X - F.c.X, tip.Z - F.c.Z)
			q.stuck = os.clock() + row.after
			F.act(q.m, "stuck", row.after, tip)
			F.open(q.m, row.after, 1.35)
			F.cue("sysStuck", { at = F.v(tip), body = q.m.model, secs = row.after })
			if i and F.holds(tip) then
				q.slab = i
				F.tiles.warn(i, row.after + 0.5, { drop = { back = 15 } })
			end
			F.once("stuck", "The blade is stuck. Hit it now!", "good")
			F.after(row.after, function()
				q.stuck = nil
			end)
		end)
		return wind + row.after + 0.3
	end
	function DO.sen_sweep(q: any, p: any): number
		local b, row = q.b, A.sen_sweep
		F.turn(b, p.at)
		local wind = F.wind("sen_sweep")
		F.act(q.m, "sen_sweep", wind, p.at)
		F.mark("sen_sweep", q.m, { at = floor(b.at), dir = b.face })
		return wind + row.after
	end
	function DO.sen_charge(q: any, p: any): number
		local b, row = q.b, A.sen_charge
		F.turn(b, p.at)
		local dir = b.face
		local long = run(b.at, dir, math.clamp(flat(b.at, p.at) + 22, 30, row.covers.long))
		local wind = F.wind("sen_charge")
		F.act(q.m, "sen_charge", wind, p.at)
		F.mark("sen_charge", q.m, { at = floor(b.at), dir = dir, long = long + 6 })
		local to = b.at + dir * math.max(0, long - 4)
		F.after(wind - 0.1, function()
			if not q.down then
				F.leap(b, to, 0.32, 0)
				-- (what the Architect built doesn't stop it)
				for _, s in table.clone(F.stones) do
					if F.off(s.at, b.at, to) < 9 then
						F.smash(s, true)
					end
				end
			end
		end)
		return wind + 0.3 + row.after
	end
	function DO.sen_stamp(q: any): number
		local row = A.sen_stamp
		local wind = F.wind("sen_stamp")
		F.act(q.m, "sen_stamp", wind)
		F.mark("sen_stamp", q.m, { at = floor(q.b.at) })
		return wind + row.after
	end
	-- over what isn't there any more: a jump, marked where it ends
	local function jump(q: any, to: Vector3): number
		to = F.firm(to)
		F.act(q.m, "sen_stamp", 1.05, to)
		F.mark("sen_stamp", q.m, { at = to, wind = 1.05 })
		F.after(0.35, function()
			if not q.down then
				F.leap(q.b, to, 0.7, 22, function()
					F.cue("sysLand", { at = F.v(to), who = q.who })
				end)
			end
		end)
		return 1.9
	end

	-- ══ THE JUDICATOR ══
	function DO.jud_figure(q: any, p: any): number
		local row = A.jud_figure
		local cov = row.covers
		G.figures = (G.figures or 0) + 1
		local n = 3 + (G.figures - 1) % 3
		local r = cov.r * (if n == 3 then 1.12 else 1)
		-- (round you, never over the edge)
		local mid = p.at - F.c
		local reach = math.max(0, Lay.REACH - r - 16)
		local flatMid = V3(mid.X, 0, mid.Z)
		mid = F.c + (if flatMid.Magnitude > reach then flatMid.Unit * reach else flatMid)
		local pts, turn = {}, F.random() * math.pi
		for k = 1, n do
			local a = turn + k / n * 2 * math.pi
			local at = V3(mid.X + math.cos(a) * r, F.c.Y, mid.Z + math.sin(a) * r)
			table.insert(pts, if F.holds(at) then at else F.firm(at))
		end
		local wind = F.wind("jud_figure")
		local fig: any = { pts = pts, upAt = os.clock() + wind, stones = {} }
		q.figure = fig
		G.figN = (G.figN or 0) + 1
		local id = G.figN
		F.turn(q.b, mid)
		F.act(q.m, "jud_figure", wind, mid)
		local list = {}
		for k, at in pts do
			list[k] = F.v(at)
		end
		F.cue("sysFigure", { n = id, pts = list, up = wind, judge = cov.judge, stays = cov.stays, body = q.m.model })
		function fig.off(cut: boolean?)
			if fig.gone then
				return
			end
			fig.gone = true
			if q.figure == fig then
				q.figure = nil
			end
			F.fine["figure" .. id] = nil
			F.cue("sysFigureEnd", { n = id, cut = cut or nil })
			for _, s in fig.stones do
				F.smash(s, true)
			end
		end
		for k, at in pts do
			local s = F.stone({ name = "Corner Stone", look = "corner", at = at, wide = 2.6, tall = 9, hits = 3, rise = math.min(0.8, wind * 0.6), yaw = k, done = function()
				if fig.gone then
					return
				end
				count("cut")
				fig.off(true)
				F.once("cut", "The figure falls apart. The Judicator stands open!", "good")
				if not q.down then
					q.nextAt = os.clock() + 3.6
					F.act(q.m, "stagger", 0)
					F.open(q.m, 3.4, 1.45)
				end
			end })
			if s then
				table.insert(fig.stones, s)
			end
		end
		local was: { [any]: Vector3 } = {}
		F.after(wind, function()
			if fig.gone or q.down then
				return
			end
			-- its walls: who goes through one is burned by it (once for each time)
			local burned: { [any]: number } = {}
			F.fine["figure" .. id] = function(now: number): boolean?
				if fig.gone then
					return true
				end
				if now > fig.upAt + cov.stays then
					fig.off()
					return true
				end
				for _, one in F.people() do
					local before = was[one.player]
					was[one.player] = one.at
					if before and now - (burned[one.player] or -9) > 0.9 and F.inside(before, pts) ~= F.inside(one.at, pts) and one.at.Y < F.c.Y + 16 then
						burned[one.player] = now
						F.strike("jud_figure", q.m, one.player, 0.3)
						F.cue("sysBurn", { player = one.player.UserId, at = F.v(one.at) })
					end
				end
				return nil
			end
			-- and it is judged: whoever is still inside
			F.zone("jud_figure", q.m, cov.judge, function(one: any): boolean
				return not fig.gone and F.inside(one.at, pts)
			end, function(hit: number)
				if not fig.gone then
					F.cue("sysJudged", { n = id, hit = hit > 0 })
				end
			end)
		end)
		return wind + row.after
	end
	function DO.jud_lances(q: any, p: any): number
		local row = A.jud_lances
		local wind = F.wind("jud_lances")
		F.turn(q.b, p.at)
		F.act(q.m, "jud_lances", wind, p.at)
		for k = 0, 2 do
			F.after(k * 0.62, function()
				if q.down then
					return
				end
				local one = p
				for _, now in F.people() do
					if now.player == p.player then
						one = now
					end
				end
				local dir = toward(q.b.at, one.at, q.b.face)
				-- (the second and the third to either side of you)
				local a = math.rad(({ 0, 13, -13 })[k + 1])
				dir = V3(dir.X * math.cos(a) - dir.Z * math.sin(a), 0, dir.X * math.sin(a) + dir.Z * math.cos(a))
				F.turn(q.b, one.at, 0.5)
				F.mark("jud_lances", q.m, { at = floor(q.b.at), dir = dir, cover = true, tall = 26 })
			end)
		end
		return wind + 1.3 + row.after
	end
	-- the whole plate ruled along one of the slabs' own three ways; then the stretches between
	function G.grid(id: string, m: any, angle: number, odd: number, wide: number, gap: number, wind: number?)
		local a = math.rad(angle)
		local dir = V3(math.cos(a), 0, math.sin(a))
		local across = V3(-dir.Z, 0, dir.X)
		local long = A[id].covers.long
		local step = wide + gap
		local n = math.ceil(Lay.REACH / step)
		local struck = {}
		for k = -n, n do
			local off = (k + odd * 0.5) * step
			if math.abs(off) < Lay.REACH then
				F.mark(id, m, { at = F.c + across * off - dir * (long / 2), dir = dir, wide = wide, wind = wind, struck = struck })
			end
		end
	end
	function DO.jud_grid(q: any): number
		local row = A.jud_grid
		local wind = F.wind("jud_grid")
		G.grids = (G.grids or 0) + 1
		local angle = ({ 0, 60, 120 })[G.grids % 3 + 1]
		local wide = row.covers.wide
		F.act(q.m, "jud_grid", wind)
		G.grid("jud_grid", q.m, angle, 0, wide, wide + 4, nil)
		F.after(wind + 0.25, function()
			if not q.down then
				F.act(q.m, "jud_grid", wind)
				G.grid("jud_grid", q.m, angle, 1, wide, wide + 4, nil)
			end
		end)
		return wind * 2 + 0.25 + row.after
	end

	-- ══ THE HOLLOW ══
	local function hide(q: any, yes: boolean)
		q.under = yes or nil
		q.m.inertUntil = if yes then math.huge else nil
	end
	-- down into the floor, and somewhere else out of it
	local function through(q: any, where: () -> (Vector3, Vector3), secs: number, out: () -> ())
		F.act(q.m, "sink", 0.5)
		F.cue("sysSink", { at = F.v(q.b.at), body = q.m.model })
		F.after(0.5, function()
			if q.down then
				return
			end
			hide(q, true)
			local from = q.b.at
			F.put(q.b, from - V3(0, 90, 0), nil, true)
			F.act(q.m, "under", 0)
			local aim = where()
			F.cue("sysShadow", { from = F.v(from), to = F.v(aim), secs = secs, body = q.m.model })
			F.after(secs, function()
				if q.down then
					return
				end
				local at, face = where()
				hide(q, false)
				F.put(q.b, at, face, true)
				out()
			end)
		end)
	end
	function DO.hol_behind(q: any, p: any): number
		local row = A.hol_behind
		local wind = F.wind("hol_behind")
		local function where(): (Vector3, Vector3)
			local r = p.player.Character and p.player.Character:FindFirstChild("HumanoidRootPart")
			local at = if r then floor(r.Position) else q.b.at
			local look = if r then V3(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z) else V3(0, 0, 1)
			look = if look.Magnitude > 0.1 then look.Unit else V3(0, 0, 1)
			local best = at - look * 10
			for _, turn in { 0, 60, -60, 120, -120, 180 } do
				local a = math.rad(turn)
				local d = V3(look.X * math.cos(a) - look.Z * math.sin(a), 0, look.X * math.sin(a) + look.Z * math.cos(a))
				if F.holds(at - d * 10) then
					best = at - d * 10
					break
				end
			end
			return best, toward(best, at)
		end
		through(q, where, 0.85, function()
			q.out, q.caught = os.clock() + wind, 0
			F.act(q.m, "hol_behind", wind, p.at)
			F.once("behind", "Behind you! Strike it while it climbs out.", "danger")
			F.mark("hol_behind", q.m, { at = floor(q.b.at), dir = q.b.face, cancel = function(): boolean
				return (q.caught or 0) >= 3
			end })
			F.after(wind, function()
				if (q.caught or 0) >= 3 then
					-- (you were quicker)
					count("caught")
					q.nextAt = os.clock() + 3.2
					F.act(q.m, "stagger", 0)
					F.open(q.m, 3, 1.5)
				else
					F.open(q.m, row.after, 1.2)
				end
				q.out = nil
			end)
		end)
		return 0.5 + 0.85 + wind + row.after
	end
	function DO.hol_run(q: any, p: any): number
		local row = A.hol_run
		local b = q.b
		local wind = F.wind("hol_run")
		local at = b.at
		local function once(k: number)
			local one = p
			for _, now in F.people() do
				if now.player == p.player then
					one = now
				end
			end
			local dir = toward(b.at, one.at, b.face)
			local long = run(b.at, dir, row.covers.long)
			if long < 20 then
				-- (the edge: toward the middle instead)
				dir = toward(b.at, F.c, b.face)
				long = run(b.at, dir, row.covers.long)
			end
			F.put(b, b.at, dir)
			F.act(q.m, "hol_run", wind, b.at + dir * long)
			F.mark("hol_run", q.m, { at = floor(b.at), dir = dir, long = long + 4 })
			F.after(wind - 0.06, function()
				if not q.down then
					F.leap(b, b.at + dir * long, 0.16, 0)
				end
			end)
			if k < 3 then
				F.after(wind + 0.28, function()
					if not q.down then
						once(k + 1)
					end
				end)
			end
		end
		once(1)
		local _ = at
		return (wind + 0.28) * 3 + row.after
	end
	function DO.hol_hands(q: any, _p: any, here: { any }): number
		local row = A.hol_hands
		local wind = F.wind("hol_hands")
		F.act(q.m, "hol_hands", wind)
		local n = 3 + math.min(3, #here)
		for k = 0, n - 1 do
			F.after(k * 0.42, function()
				if q.down then
					return
				end
				local all = F.people()
				local p = all[k % math.max(1, #all) + 1]
				if p then
					local at = floor(p.at)
					local a = F.random() * 2 * math.pi
					local edge = F.c + V3(math.cos(a), 0, math.sin(a)) * (Lay.REACH - 6)
					F.cue("sysHand", { from = F.v(edge), to = F.v(at), secs = wind, r = row.covers.r })
					F.mark("hol_hands", q.m, { at = at })
				end
			end)
		end
		return wind + (n - 1) * 0.42 + row.after
	end

	-- ══ THE ARCHITECT ══
	local function built(): number
		return #F.stonesOf("wall") + #F.stonesOf("pillar")
	end
	G.built = built
	function DO.arc_wall(q: any, p: any): number
		local row, cov = A.arc_wall, A.arc_wall.covers
		local wind = F.wind("arc_wall")
		F.turn(q.b, p.at)
		F.act(q.m, "arc_wall", wind, p.at)
		-- a wall across your way to it, near enough to you to be of use
		local dir = toward(q.b.at, p.at, q.b.face)
		local mid = F.firm(p.at - dir * math.min(13, flat(q.b.at, p.at) * 0.5))
		local across = V3(-dir.Z, 0, dir.X)
		if #F.stonesOf("wall") < 3 then
			F.mark("arc_wall", q.m, { at = mid - across * (cov.long / 2), dir = across })
			F.after(wind, function()
				if not q.down then
					F.stone({ name = "Wall", look = "wall", at = mid, wide = cov.wide, tall = cov.tall, long = cov.long, yaw = math.atan2(-across.Z, across.X), hits = 6, solid = true, rise = 0.35, stays = cov.stays })
				end
			end)
		end
		-- and where a slab is gone: a bridge over it
		local holes = {}
		for _, t in Lay.TILES do
			if F.tiles.state(t.i) == "off" and not (G.bridges and G.bridges[t.i]) then
				table.insert(holes, t)
			end
		end
		local hole = F.pick(holes)
		if hole then
			local a = math.rad(({ 0, 60, 120 })[F.random(1, 3)])
			local at = F.place(hole.x, hole.z)
			F.cue("sysBridge", { at = F.v(at), secs = wind })
			F.after(wind, function()
				if not q.down then
					count("bridge")
					G.bridge(hole.i, at, a)
				end
			end)
		end
		return wind + row.after
	end
	-- (a long flat row of stones over the hole: it goes as the slab comes back, or after a while)
	function G.bridge(i: number, at: Vector3, angle: number)
		G.bridges = G.bridges or {}
		if G.bridges[i] or F.tiles.state(i) ~= "off" then
			return
		end
		local model = Instance.new("Model")
		model.Name = "Bridge"
		local n = 7
		for k = 1, n do
			for h = 0, 2 do
				local p = Instance.new("Part")
				p.Name = "Span"
				p.Anchored, p.CanTouch = true, false
				p.Material, p.Color = Enum.Material.Slate, Color3.fromRGB(50, 48, 60)
				p.Size = V3(8 - h * 0.02, 2.4 - h * 0.03, 8 / math.sqrt(3))
				p.CFrame = CFrame.new(at) * CFrame.Angles(0, angle, 0) * CFrame.new(((k - 0.5) / n - 0.5) * (Lay.ACROSS + 6), -1.25 - (k % 2) * 0.12, 0) * CFrame.Angles(0, h * math.pi / 3, 0)
				p:SetAttribute("Floor", true)
				p.Parent = model
			end
		end
		model:AddTag("SysBridge")
		model.Parent = F.inst.layout.model
		G.bridges[i] = { model = model, untilT = os.clock() + 24 }
	end
	local function bridges(now: number, all: boolean?)
		for i, b in G.bridges or {} do
			if all or now > b.untilT or F.tiles.state(i) ~= "off" then
				G.bridges[i] = nil
				pcall(function()
					b.model:Destroy()
				end)
			end
		end
	end
	function DO.arc_pillars(q: any, _p: any, here: { any }): number
		local row, cov = A.arc_pillars, A.arc_pillars.covers
		local wind = F.wind("arc_pillars")
		F.act(q.m, "arc_pillars", wind)
		local spots: { Vector3 } = {}
		local function add(at: Vector3)
			if not F.holds(at) then
				return
			end
			for _, o in spots do
				if flat(o, at) < cov.r * 2 then
					return
				end
			end
			for _, s in F.stones do
				if flat(s.at, at) < cov.r + 4 then
					return
				end
			end
			if flat(q.b.at, at) > 14 then
				table.insert(spots, at)
			end
		end
		for _, p in here do
			add(floor(p.at))
			for _ = 1, 3 do
				local a = F.random() * 2 * math.pi
				local d = 15 + F.random() * 16
				add(floor(p.at) + V3(math.cos(a) * d, 0, math.sin(a) * d))
			end
		end
		local struck = {}
		for k, at in spots do
			if k > 9 then
				break
			end
			F.mark("arc_pillars", q.m, { at = at, struck = struck })
			if built() + k <= 9 then
				F.after(wind, function()
					if not q.down then
						F.stone({ name = "Column", look = "pillar", at = at, wide = 7, tall = cov.tall * (0.8 + F.random() * 0.4), hits = 4, solid = true, rise = 0.3, stays = cov.stays })
					end
				end)
			end
		end
		return wind + row.after
	end
	function DO.arc_press(q: any, p: any): number
		local row = A.arc_press
		local wind = F.wind("arc_press")
		local i = p.over
		if not i then
			return DO.arc_pillars(q, p, { p })
		end
		F.turn(q.b, p.at)
		F.act(q.m, "arc_press", wind, F.top(i))
		-- two that nobody stands on go up, and come down on this one
		local taken = {}
		for _, one in F.people() do
			if one.over then
				taken[one.over] = true
			end
		end
		local mine = Lay.tileAt(q.b.at.X - F.c.X, q.b.at.Z - F.c.Z)
		local n = 0
		local up = {}
		for _, j in F.shuffle(Lay.near(i)) do
			if n < 2 and not taken[j] and j ~= mine and F.tiles.state(j) == "on" and F.holds(F.top(j)) then
				if F.tiles.hang(j, 26, { secs = 0.6, tilt = 9 }) then
					n += 1
					table.insert(up, j)
				end
			end
		end
		F.cue("sysPress", { slab = i, up = up, secs = wind })
		F.mark("arc_press", q.m, { at = F.top(i) })
		F.after(wind, function()
			for _, j in up do
				F.tiles.mend(j)
			end
			for _, s in table.clone(F.stones) do
				if s.i == i then
					F.smash(s, true)
				end
			end
		end)
		G.pressed = up
		return wind + row.after
	end
	function DO.arc_sentence(q: any): number
		local row = A.arc_sentence
		local wind = F.wind("arc_sentence")
		F.act(q.m, "arc_sentence", wind)
		F.say("It is about to put its weight on all of this. Get behind something it built!", "danger")
		-- (and nothing you hide behind goes by itself before it is over)
		for _, s in F.stones do
			if s.dies and (s.look == "pillar" or s.look == "wall") then
				s.dies = math.max(s.dies, os.clock() + wind + 0.8)
			end
		end
		F.cue("sysLoad", { at = F.v(q.b.at), secs = wind, body = q.m.model })
		F.mark("arc_sentence", q.m, { at = floor(q.b.at), plain = true, cover = true, tall = 60 })
		F.after(wind, function()
			if q.down then
				return
			end
			F.open(q.m, row.after, 1.4)
			-- (and most of what stood there has done its work)
			F.after(0.3, function()
				for k, s in table.clone(F.stones) do
					if (s.look == "pillar" or s.look == "wall") and k % 3 ~= 0 then
						F.smash(s, true)
					end
				end
			end)
		end)
		return wind + row.after
	end

	-- ── whose turn it is, and with what ──
	local NEXT: any = {
		sentinel = function(q: any, p: any, d: number): string?
			q.feet = if d < 15 then (q.feet or 0) + 1 else 0
			if q.feet >= 3 then
				q.feet = 0
				return "sen_stamp"
			end
			if d > 46 then
				return "sen_charge"
			end
			if q.last == "sen_cleave" then
				return if d < 30 then "sen_sweep" else "sen_charge"
			end
			return if d < 36 then "sen_cleave" else nil
		end,
		judicator = function(q: any): string
			if q.figure then
				return if q.last == "jud_grid" then "jud_lances" else "jud_grid"
			end
			return if q.last == "jud_figure" then F.pick({ "jud_lances", "jud_grid" }) else "jud_figure"
		end,
		hollow = function(q: any): string
			return if q.last == "hol_behind" then F.pick({ "hol_run", "hol_hands" }) else "hol_behind"
		end,
		architect = function(q: any): string
			-- (only when each of you has something near enough to get behind: if not, it builds some where you are)
			if built() >= 3 and (q.since or 0) >= 3 then
				return if F.canHide(q.b.at, 40) then "arc_sentence" else "arc_pillars"
			end
			if built() < 2 then
				return "arc_pillars"
			end
			return F.pick(if q.last == "arc_press" then { "arc_wall", "arc_pillars" } else { "arc_press", "arc_wall" })
		end,
	}
	G.next, G.DO, G.land = NEXT, DO, land -- (checks and films choose for themselves)
	local function keep(q: any, p: any, d: number, now: number)
		-- where it wants to be while it waits
		local b = q.b
		if b.leap then
			return
		end
		if q.who == "sentinel" then
			if d > 20 then
				F.walk(b, p.at, T.speed.sentinel * (if q.bare then 1.35 else 1))
				if F.acting(q.m) ~= "walk" then
					F.act(q.m, "walk", 0, p.at)
				end
			else
				F.stand(b)
				F.turn(b, p.at, 0.35)
			end
		elseif q.who == "judicator" or q.who == "architect" then
			b.floats = q.who == "judicator"
			if d < 24 or d > 74 then
				if not b.goal then
					local i = F.slab(p.at, { least = 34, most = 66, any = true, free = true })
					if i then
						F.walk(b, F.top(i), T.speed[q.who])
						F.act(q.m, "walk", 0, F.top(i))
					end
				end
			elseif not b.goal then
				F.turn(b, p.at, 0.25)
			end
		elseif q.who == "hollow" then
			F.turn(b, p.at, 0.5)
			if d > 30 and not b.goal then
				F.walk(b, p.at + toward(p.at, b.at) * 24, T.speed.hollow)
				F.act(q.m, "walk", 0, p.at)
			end
		end
		local _ = now
	end

	function G.step(now: number, _dt: number)
		more(now)
		bridges(now)
		local here = F.people()
		if #here == 0 then
			return
		end
		for _, q in G.up() do
			local b = q.b
			-- (its slab has gone from under it: it is set down on the next one)
			if not q.under and not b.leap and not b.floats and not F.holds(b.at) then
				local to = F.firm(b.at)
				F.leap(b, to, 0.45, 9)
				q.nextAt = math.max(q.nextAt, now + 0.9)
				continue
			end
			if q.who == "sentinel" and not q.bare and share(q) <= T.armor.at then
				q.bare = true
				F.cue("sysPlates", { body = q.m.model, at = F.v(b.at) })
				pcall(function()
					q.m.model:SetAttribute("SysBare", true)
				end)
				F.say("Its armor breaks off. It is quicker now, and it can be hurt.", nil)
			end
			if q.under or b.leap then
				continue
			end
			if now < (q.busyUntil or 0) then
				continue
			end
			local p = q.p
			if p then
				-- (where they are now)
				local still = nil
				for _, one in here do
					still = if one.player == p.player then one else still
				end
				p = still
			end
			p = p or target(q, here)
			q.p = p
			local d = flat(b.at, p.at)
			if now < q.nextAt then
				keep(q, p, d, now)
				continue
			end
			if b.stuck and q.who == "sentinel" then
				b.stuck = nil
				if F.slot(1.4) then
					q.busyUntil = now + jump(q, p.at - toward(b.at, p.at) * 12)
					q.nextAt = q.busyUntil + 0.6
				end
				continue
			end
			local id = NEXT[q.who](q, p, d)
			if not id then
				keep(q, p, d, now)
				continue
			end
			if not F.slot(F.wind(id) + 0.45) then
				keep(q, p, d, now)
				continue
			end
			F.stand(b)
			q.last = id
			q.since = if id == "arc_sentence" then 0 else (q.since or 0) + 1
			count(id)
			local took = DO[id](q, p, here)
			q.busyUntil = now + took
			-- (alone: nothing of another one's between the steps of a move that has more than one)
			if F.most() == 1 and id ~= "jud_figure" and #F.slots > 0 then
				F.slots[#F.slots] = math.max(F.slots[#F.slots], now + took - (A[id].after or 0))
			end
			q.nextAt = math.max(if q.nextAt > now then q.nextAt else 0, q.busyUntil + (if share(q) < 0.5 then T.rest[2] else T.rest[1]) * (0.8 + F.random() * 0.4))
			q.p = nil
			F.after(took, function()
				if not q.down and not b.goal and not b.leap and F.acting(q.m) ~= "stagger" and os.clock() >= (q.busyUntil or 0) - 0.05 then
					F.act(q.m, "idle", 0)
				end
			end)
		end
	end
	function G.line(): string
		local names = {}
		for _, q in G.up() do
			table.insert(names, F.B.Words.GUARDIANS[q.who][1])
		end
		if #names == 0 then
			return "Something else is coming"
		end
		local last = table.remove(names)
		return "Bring down " .. string.gsub(if #names > 0 then table.concat(names, ", ") .. " and " .. last else last, "The ", "the ")
	end
	function G.clear()
		bridges(0, true)
		for _, q in G.list do
			if q.figure then
				q.figure.off()
			end
			if not q.down or hpOf(q.m) > 0 then
				q.down = true
				F.drop(q.b)
				q.m.summoned = true
				pcall(function()
					q.m.hum.Health = 0
				end)
				pcall(X.npcs.removeMonster, q.m)
			end
		end
	end
	return G
end

local _ = Kit
return Guardians
