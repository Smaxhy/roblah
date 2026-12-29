--[[
	WHAT THE NIGHT CARNIVAL'S WEAPONS DO (Hunter/CarnivalItems TRAITS): one small table of functions each, beside
	server/HunterLive/GateGearMore's and with its rules: a share of one plain blow of the wearer's, through H.hurt,
	and a drawing of its own (client/CarnivalGearFx).

		CarnivalGear.install(K, ARMS)      K: GateGear's own helpers; ARMS: GateGearMore's, which these join
]]
local CarnivalGear = {}

function CarnivalGear.install(K: any, ARMS: any)
	local H = K.H
	local draw, say, alive, strike, near, later = K.draw, K.say, K.alive, K.strike, K.near, K.later
	local V = Vector3.new

	local function flat(v: Vector3, other: Vector3): Vector3
		local f = V(v.X, 0, v.Z)
		return if f.Magnitude > 0.1 then f.Unit else other
	end
	-- the foes along a line
	local function along(from: Vector3, to: Vector3, wide: number, most: number): { any }
		local way = V(to.X - from.X, 0, to.Z - from.Z)
		local long = way.Magnitude
		if long < 0.1 then
			return near(from, wide, most)
		end
		way = way.Unit
		local out = {}
		for _, m in H.monstersIn(from + way * long / 2, long / 2 + wide) do
			local p = alive(m) and H.monsterPos(m)
			if p and #out < most then
				local off = V(p.X - from.X, 0, p.Z - from.Z)
				local d = off:Dot(way)
				if d > -1.5 and d < long + 1.5 and (off - way * d).Magnitude < wide then
					table.insert(out, m)
				end
			end
		end
		return out
	end
	local function cool(e: any, seconds: number): boolean
		if (e.st.cd or 0) > e.now then
			return false
		end
		e.st.cd = e.now + seconds
		return true
	end
	local function ender(o: any): boolean
		return o.last and o.first
	end

	-- E, Paperfang: the seam it tore shuts again
	ARMS.seam = {
		landed = function(e: any, _m: any, o: any, mp: Vector3)
			if not ender(o) or not e.root or not cool(e, e.t.cd) then
				return
			end
			local side = flat(mp - e.at, e.root.CFrame.LookVector):Cross(V(0, 1, 0))
			local a, b = mp - side * e.t.wide, mp + side * e.t.wide
			draw("seam", e.player, { from = a, to = b })
			say(e.player, e.t)
			later(e.player, 0.45, function()
				for _, x in along(a, b, 2.6, 5) do
					strike(e.life, x, e.v, "none")
				end
			end)
		end,
	}
	-- D, The Interval: the eye at the fork
	ARMS.eyeopen = {
		landed = function(e: any, _m: any, o: any, mp: Vector3)
			if not ender(o) or not e.root then
				return
			end
			local heavy = o.heavy == true
			local was = e.st.was
			e.st.was = heavy
			if was == nil or was == heavy then
				return
			end
			local way = flat(mp - e.at, e.root.CFrame.LookVector)
			local to = e.at + way * e.t.reach
			draw("eyeopen", e.player, { from = e.at, to = to })
			say(e.player, e.t)
			later(e.player, 0.28, function()
				for _, x in along(e.at, to, e.t.wide, 6) do
					strike(e.life, x, e.v, "void")
				end
			end)
		end,
	}
	-- C, Downbeat: both of its skins
	ARMS.twoskins = {
		landed = function(e: any, _m: any, o: any, mp: Vector3)
			if not ender(o) or not o.heavy or not cool(e, e.t.cd) then
				return
			end
			draw("twoskins", e.player, { at = mp, radius = e.t.radius })
			say(e.player, e.t)
			for i = 0, 1 do
				later(e.player, 0.16 + 0.36 * i, function()
					for _, x in near(mp, e.t.radius, 6) do
						strike(e.life, x, e.v, "earth")
						if i == 1 and not x.boss and not x.mid and alive(x) then
							H.push(x, mp, { knock = 18 })
						end
					end
				end)
			end
		end,
	}
	-- B, Trackthorn: one arrow, three ways
	ARMS.threepaths = {
		landed = function(e: any, m: any, o: any, mp: Vector3)
			if not o.first then
				return
			end
			e.st.n = (e.st.n or 0) + 1
			if e.st.n < e.t.count then
				return
			end
			local list = near(mp, e.t.range, 2, m)
			if #list == 0 then
				e.st.n = e.t.count - 1 -- (it waits for somebody to run to)
				return
			end
			e.st.n = 0
			local ends = {}
			for _, x in list do
				local p = H.monsterPos(x)
				if p then
					table.insert(ends, { x = p.X, y = p.Y, z = p.Z })
				end
			end
			draw("threepaths", e.player, { at = mp, from = e.at, ends = ends })
			say(e.player, e.t)
			later(e.player, 0.3, function()
				for _, x in list do
					strike(e.life, x, e.v, "wind")
				end
			end)
		end,
	}
	-- B, Pipeburst: its three pipes, in turn
	ARMS.threepipes = {
		landed = function(e: any, m: any, o: any, mp: Vector3)
			if not o.first then
				return
			end
			e.st.n = (e.st.n or 0) + 1
			if e.st.n < e.t.count then
				return
			end
			e.st.n = 0
			draw("threepipes", e.player, { from = e.at, at = mp })
			say(e.player, e.t)
			for i = 1, 3 do
				later(e.player, 0.14 * i, function()
					local at = alive(m) and H.monsterPos(m) or mp
					for _, x in near(at, e.t.radius, 3) do
						strike(e.life, x, e.v, "wind")
						if not x.boss and not x.mid and alive(x) then
							H.push(x, e.at, { knock = 10 })
						end
					end
				end)
			end
		end,
	}
	-- A, The Last Sweep: the two tags
	ARMS.twotags = {
		landed = function(e: any, _m: any, o: any, mp: Vector3)
			if not ender(o) or not e.root then
				return
			end
			local st = e.st
			if st.tags and e.now < st.tagsUntil then
				local tags = st.tags
				st.tags = nil
				draw("tagsBack", e.player, { ends = { { x = tags[1].X, y = tags[1].Y, z = tags[1].Z }, { x = tags[2].X, y = tags[2].Y, z = tags[2].Z } }, at = e.at })
				say(e.player, e.t)
				later(e.player, 0.3, function()
					for _, t in tags do
						for _, x in along(t, e.at, e.t.wide, 6) do
							strike(e.life, x, e.v, "fire")
						end
					end
				end)
				return
			end
			local way = flat(mp - e.at, e.root.CFrame.LookVector)
			local side = way:Cross(V(0, 1, 0))
			st.tags, st.tagsUntil = { mp + way * 3 - side * 5, mp + way * 3 + side * 5 }, e.now + e.t.last
			draw("tags", e.player, { from = st.tags[1], to = st.tags[2], at = mp, left = e.t.last })
		end,
	}
end

return CarnivalGear
