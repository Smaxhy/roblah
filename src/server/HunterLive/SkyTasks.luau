--[[
	THE UPPER ROAD'S WORK (BitLeveling, server; beside SkyDeeds, which hands over the steps it does not know itself):

	  gust   the wind over Split Needle comes in blows. It is told a moment before; while it blows, whoever is not in the
	         lee of a fir (or an ice wall) is carried back to the last marked fir. From mark to mark, over the island
	  pick   three slips, one stamp. The stamp shows two marks; one slip has both of them, the others one. A wrong one
	         falls back out, and they are dealt again

		Tasks.install(X, D)     D is SkyDeeds' own: D.more[go] = { begin, point, tick, use, onIsle }
		D.lee(isle, x, z, wind) -> bool     is this place behind something? (HunterLive/SkyGuard asks as well)
]]
local Tasks = {}
local V = Vector3.new

local LEE = { rimepine = { 4.6, 25 }, icewall = { 17, 30 }, dawnarch = { 9, 20 } } -- (half as wide as its shadow in the wind, and how long; for one of size 1)

function Tasks.install(X: any, D: any)
	local Land, Kit = X.land, X.Kit
	D.more = D.more or {}
	local function place(id: string, x: number, z: number, up: number?): Vector3
		local I = Land.BY[id]
		return Land.world(I.x + x, I.y + (up or 0), I.z + z)
	end
	function D.lee(id: string, x: number, z: number, wind: { number }): boolean
		for _, t in Land.things(id) do
			local q = LEE[t.k]
			if q then
				local dx, dz = x - t.x, z - t.z
				local along, side = dx * wind[1] + dz * wind[2], math.abs(dx * -wind[2] + dz * wind[1])
				if along > 0 and along < q[2] * math.max(1, t.s) and side < q[1] * t.s + 1.5 then
					return true
				end
			end
		end
		return false
	end

	-- ── gust ──
	local gust: any = {}
	D.more.gust = gust
	function gust.begin(_, s: any, a: any)
		a.k, a.phase = 1, nil
	end
	local function windTell(p: any, s: any, a: any, now: number)
		local marks = {}
		for i, m in s.at do
			marks[i] = Kit.v3t(place(s.isle, m[1], m[2]))
		end
		X.tell(p, { deed = "gust", isle = s.isle, marks = marks, k = a.k, wind = s.wind, phase = a.phase, left = math.max(0.1, a.till - now) })
	end
	function gust.point(_, s: any, a: any): (Vector3?, string?, string?)
		local m = s.at[math.min(a.k, #s.at)]
		return place(s.isle, m[1], m[2]), if a.phase == "tell" or a.phase == "blow" then "Behind a fir!" else s.name, s.isle
	end
	function gust.tick(p: any, root: any, s: any, a: any, now: number): boolean
		if not a.till then
			a.phase, a.till = "calm", now + s.calm
			windTell(p, s, a, now)
		elseif now >= a.till then
			-- (still, then it is told, then it blows)
			if a.phase == "calm" then
				a.phase, a.till = "tell", now + s.told
			elseif a.phase == "tell" then
				a.phase, a.till, a.took = "blow", now + s.blow, false
			else
				a.phase, a.till = "calm", now + s.calm
			end
			windTell(p, s, a, now)
			X.play.point(p)
		end
		local x, _, z = Land.of(root.Position)
		local I = Land.BY[s.isle]
		x, z = x - I.x, z - I.z
		if a.phase == "blow" and not a.took and a.till - now < s.blow - 0.5 and a.till - now > 0.4 and not D.lee(s.isle, x, z, s.wind) then
			a.took = true
			local back = s.at[a.k - 1] or s.from
			X.tell(p, { deed = "took", at = Kit.v3t(root.Position), to = Kit.v3t(place(s.isle, back[1], back[2])) })
			X.toast(p, s.late)
			task.spawn(X.put, p, s.isle, back[1], back[2], place(s.isle, s.at[a.k][1], s.at[a.k][2]))
			return false
		end
		local m = s.at[a.k]
		if m and (x - m[1]) ^ 2 + (z - m[2]) ^ 2 < s.r * s.r then
			a.k += 1
			X.tell(p, { deed = "read", at = Kit.v3t(place(s.isle, m[1], m[2])), n = a.k - 1, need = #s.at })
			if a.k > #s.at then
				return true
			end
			X.toast(p, string.format("The ice points away from the wind. (%d/%d)", a.k - 1, #s.at))
			windTell(p, s, a, now)
			X.play.point(p)
		end
		return false
	end

	-- ── pick ──
	local pick: any = {}
	D.more.pick = pick
	local rand = Random.new()
	local function deal(a: any)
		local m = { 1, 2, 3, 4 }
		for i = 4, 2, -1 do
			local k = rand:NextInteger(1, i)
			m[i], m[k] = m[k], m[i]
		end
		a.stamp = { m[1], m[2] }
		a.right = rand:NextInteger(1, 3)
		-- (the wrong ones look nearly right: each has one of the two)
		local wrong = { { m[1], m[3] }, { m[4], m[2] } }
		a.slips = {}
		for i = 1, 3 do
			a.slips[i] = if i == a.right then { m[1], m[2] } else table.remove(wrong, rand:NextInteger(1, #wrong))
		end
	end
	local function pickTell(p: any, s: any, a: any, extra: any?)
		local d: any = extra or {}
		d.deed, d.stamp, d.slips = "pick", { at = Kit.v3t(place(s.isle, s.stamp[1], s.stamp[2])), marks = a.stamp }, {}
		for i, q in s.at do
			d.slips[i] = { at = Kit.v3t(place(s.isle, q[1], q[2])), marks = a.slips[i] }
		end
		d.seen = a.seen == true
		X.tell(p, d)
	end
	function pick.begin(_, _, a: any)
		deal(a)
	end
	function pick.point(_, s: any, a: any): (Vector3?, string?, string?)
		if not a.seen then
			return place(s.isle, s.stamp[1], s.stamp[2]), "The dock stamp", s.isle
		end
		return place(s.isle, s.at[2][1], s.at[2][2]), "The slip with both marks", s.isle
	end
	function pick.tick(p: any, root: any, s: any, a: any, now: number): boolean
		if not a.told then
			a.told = true
			pickTell(p, s, a)
		end
		if not a.seen and Kit.flat(root.Position, place(s.isle, s.stamp[1], s.stamp[2])) < 17 then
			a.seen = true
			X.toast(p, "Two marks. One slip has both.")
			pickTell(p, s, a)
			X.play.point(p)
		end
		return a.doneAt ~= nil and now >= a.doneAt
	end
	function pick.use(p: any, root: any, s: any, a: any, what: string, n: number): boolean
		if what ~= "slip" or not s.at[n] or a.doneAt or Kit.flat(root.Position, place(s.isle, s.at[n][1], s.at[n][2])) > 20 then
			return false
		end
		if n == a.right then
			a.doneAt = os.clock() + 1.2
			pickTell(p, s, a, { open = n })
			return true
		end
		X.toast(p, s.late)
		deal(a)
		pickTell(p, s, a, { wrong = n })
		return true
	end
	function pick.onIsle(t: any, s: any, hand: any)
		for i, q in s.at do
			hand(t, "SkySlip" .. i, place(s.isle, q[1], q[2], 3.2), "Open", "Rusk's slips", function(p)
				D.use(p, "slip", i)
			end)
		end
	end
end

return Tasks
