--[[
	THE MEASURE'S HALLS (server/HunterLive/Measure; run by HunterLive/ClassTrial, the data is MeasureArc):

		order    the Waiting Hall: everybody in it has a number. Bring them down from the smallest up. The wrong
		         one calls another (four at the most), and that is all it does.
		scales   the Balance: the floor ends, and the ways over are scales. A deck leans with whoever stands on
		         it, a side at a time. Down the middle it hangs level; two people balance it. Too long on one side
		         and it tips: you fall, it costs a little, you are put back (DungeonFall), and it is level again.
		ruler    the Ruled Floor: eight stretches. It crosses one out, marked first, then the next. A stretch
		         comes back. More than half of the floor is always there.

	Nothing here can end anybody: a stretch never takes the last of anyone's Health, a fall is a fall.
]]
local Halls = {}

local V3 = Vector3.new
local BRASS, OLD, PAPER, INK = Color3.fromRGB(196, 152, 78), Color3.fromRGB(120, 90, 50), Color3.fromRGB(238, 234, 222), Color3.fromRGB(52, 50, 56)
local LIT = Color3.fromRGB(255, 214, 120)
local CALLED = 4 -- (how many a mistake can call, in all)

Halls.SCALE = {
	wide = 20, -- (a deck, across)
	middle = 0.24, -- (this much of each half is the line down the middle: it doesn't lean)
	tip = 2.6, -- (seconds at the very edge until it goes over)
	back = 1.6, -- (seconds for a full lean to come level again)
	over = 2.2, -- (and how long it hangs before it is level)
	lean = 12, turned = 78, -- (degrees: leaning, and over)
}
Halls.RULER = { n = 8, warn = 1.7, out = 3.4, every = 3.6, most = 0.18, tick = 0.05, gone = 3 } -- (gone: never more at once)

function Halls.install(X: any): any
	local G: any = {}

	local function part(room: any, name: string, size: Vector3, cf: CFrame, color: Color3, o: any?): BasePart
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.CFrame, p.Color = size, cf, color
		p.Material = Enum.Material.SmoothPlastic
		for k, v in o or {} do
			(p :: any)[k] = v
		end
		p.Parent = room.trial.folder
		return p
	end
	local function folder(inst: any, room: any)
		if not room.trial.folder then
			local f = Instance.new("Folder")
			f.Name = "MeasureHall"
			f.Parent = inst.layout.model
			room.trial.folder = f
		end
	end
	local function rootOf(m: any): BasePart?
		if m.gone then
			return nil
		end
		local ok, r = pcall(function()
			return m.model.PrimaryPart
		end)
		return if ok then r else nil
	end
	-- the number over a head: whose turn it is is lit
	local function number(m: any, n: number)
		m.tmNumber = n
		local r = rootOf(m)
		if not r then
			return
		end
		m.model:SetAttribute("MeasureNumber", n)
		pcall(function()
			local g = Instance.new("BillboardGui")
			g.Name = "MeasureNumber"
			g.Adornee = r
			g.Size = UDim2.fromOffset(90, 40)
			g.StudsOffsetWorldSpace = V3(0, (m.def.size or 1) * 3.4 + 2.2, 0)
			g.MaxDistance = 170
			g.LightInfluence = 0
			local t = Instance.new("TextLabel")
			t.Name = "N"
			t.BackgroundTransparency = 1
			t.Size = UDim2.fromScale(1, 1)
			t.Font = Enum.Font.GothamBlack
			t.TextScaled = true
			t.Text = tostring(n)
			t.TextColor3 = PAPER
			t.TextStrokeTransparency = 0.35
			t.Parent = g
			g.Parent = r
			m.tmLabel = t
		end)
	end
	local function lowest(room: any): any
		local best = nil
		for _, m in room.monsters do
			if m.tmNumber and not m.tmCounted and X.hpOf(m) > 0 and (best == nil or m.tmNumber < best.tmNumber) then
				best = m
			end
		end
		return best
	end
	local function light(room: any)
		local low = lowest(room)
		room.trial.low = low
		for _, m in room.monsters do
			if m.tmLabel then
				pcall(function()
					m.tmLabel.TextColor3 = if m == low then LIT else PAPER
					m.tmLabel.TextTransparency = if m == low then 0 else 0.35
				end)
			end
		end
	end
	local function many(inst: any, stage: any): number
		return if inst.measureHelp == "tm_quiet" and stage.goal == "order" then math.ceil(stage.foes / 2) else stage.foes
	end

	-- ── order ──
	G.order = {
		fill = function(inst: any, room: any, stage: any, T: any)
			folder(inst, room)
			T.next, T.began = 0, os.clock()
			local n = many(inst, stage) + (T.players - 1)
			-- (the numbers go up by uneven steps, and where they stand says nothing)
			local seed = (inst.id or 1) * 7
			for i = 1, n do
				local m = X.send(inst, room, stage, (i * 3 + seed) % 11 + i, stage.hp, if i % 3 == 0 then "measure_rod" else stage.kind)
				if m then
					T.next += 1 + (i * 5 + seed) % 7
					number(m, T.next)
				end
			end
			T.all, T.right, T.wrong = n, 0, 0
			light(room)
		end,
		step = function(inst: any, room: any, stage: any, T: any, now: number, _dt: number, left: number): boolean
			-- (several at once by one blow: from the smallest up, so one good blow is never a mistake)
			local down = {}
			for _, m in room.monsters do
				if m.tmNumber and not m.tmCounted and X.hpOf(m) <= 0 then
					table.insert(down, m)
				end
			end
			table.sort(down, function(a: any, b: any): boolean
				return a.tmNumber < b.tmNumber
			end)
			for _, m in down do
				local low = lowest(room)
				m.tmCounted = true
				if low and low.tmNumber < m.tmNumber then
					T.wrong += 1
					if T.wrong <= CALLED then
						local x = X.send(inst, room, stage, T.wrong * 4 + 1, stage.hp, stage.kind)
						if x then
							x.summoned = true
							T.next += 3
							number(x, T.next)
							T.all += 1
						end
						X.say(inst, if T.wrong == 1 then "Out of order. It has called another. The one that's lit is next." else "Out of order. Another one.", "danger")
					end
				else
					T.right += 1
				end
			end
			if #down > 0 or now >= (T.litAt or 0) then
				T.litAt = now + 1
				light(room)
			end
			return left == 0 and now - T.began > 0.5
		end,
		line = function(_stage: any, T: any): string
			local low = T.low
			return if low and low.tmNumber then string.format("In order: %d is next", low.tmNumber) else "In order, the smallest first"
		end,
	}

	-- ── scales ──
	local S = Halls.SCALE
	-- a deck: one floor you walk on, and what is built on it, all of it turned about the middle
	local function deck(room: any, layout: any, x: number, pit: any): any
		local long = pit.z1 - pit.z0 + 4
		local mid = V3(layout.center.X + x, layout.floorY, (pit.z0 + pit.z1) / 2)
		local at = CFrame.new(mid)
		local b: any = { at = at, x = x, long = long, lean = 0, parts = {} }
		local function on(name: string, size: Vector3, cf: CFrame, color: Color3, o: any?): BasePart
			local p = part(room, name, size, at * cf, color, o)
			table.insert(b.parts, { p, cf })
			return p
		end
		b.floor = on("ScaleDeck", V3(S.wide, 1.2, long), CFrame.new(0, -0.6, 0), PAPER, { CanCollide = true, CanQuery = true, Material = Enum.Material.Marble, CastShadow = true })
		b.floor:SetAttribute("ScaleBridge", true)
		-- (the line you walk down, and the ruler's ticks out to each side: how far out you are)
		on("DeckLine", V3(S.wide * S.middle, 0.12, long - 1), CFrame.new(0, 0.05, 0), BRASS, { Material = Enum.Material.Metal })
		for k = 1, math.floor(long / 6) do
			local z = -long / 2 + k * 6 - 1
			for s = -1, 1, 2 do
				local w = if k % 3 == 0 then 5.4 else 3
				on("DeckTick", V3(w, 0.1, 0.4), CFrame.new(s * (S.wide / 2 - w / 2 - 0.4), 0.05, z), INK)
			end
		end
		for s = -1, 1, 2 do
			on("DeckRim", V3(0.9, 1.5, long), CFrame.new(s * (S.wide / 2 + 0.2), -0.6, 0), BRASS, { Material = Enum.Material.Metal })
			for e = -1, 1, 2 do
				on("DeckWeight", V3(2.6, 3.4, 3.4), CFrame.new(s * (S.wide / 2 - 0.6), -3, e * long * 0.3) * CFrame.Angles(0, 0, math.rad(90)), OLD, { Material = Enum.Material.Metal, Shape = Enum.PartType.Cylinder })
			end
		end
		-- (what it turns on: it stays where it is)
		for e = -1, 1, 2 do
			local z = e * (long / 2 - 3)
			part(room, "ScalePivot", V3(3, 4, 4), at * CFrame.new(0, -2.4, z) * CFrame.Angles(0, math.rad(90), 0), OLD, { Material = Enum.Material.Metal, Shape = Enum.PartType.Cylinder })
			for s = -1, 1, 2 do
				local foot = at * CFrame.new(s * (S.wide / 2 + 3), 0, e * (long / 2 + 1))
				part(room, "ScalePost", V3(15, 1.4, 1.4), foot * CFrame.new(0, 7, 0) * CFrame.Angles(0, 0, math.rad(90)), BRASS, { Material = Enum.Material.Metal, Shape = Enum.PartType.Cylinder })
				part(room, "ScaleBall", V3(2.6, 2.6, 2.6), foot * CFrame.new(0, 15, 0), BRASS, { Material = Enum.Material.Metal, Shape = Enum.PartType.Ball })
			end
			local arch = at * CFrame.new(0, 15, e * (long / 2 + 1))
			part(room, "ScaleBar", V3(S.wide + 6, 0.9, 0.9), arch * CFrame.Angles(0, 0, 0), BRASS, { Material = Enum.Material.Metal })
			-- (the hand on the bar: it leans the way the deck does)
			local hand = part(room, "ScaleHand", V3(0.6, 5.4, 0.6), arch * CFrame.new(0, -3, 0), LIT, { Material = Enum.Material.Metal })
			table.insert(b.parts, { hand, nil, arch })
		end
		return b
	end
	local function turn(b: any, deg: number)
		if b.deg and math.abs(b.deg - deg) < 0.15 then
			return
		end
		b.deg = deg
		local r = CFrame.Angles(0, 0, -math.rad(deg))
		for _, e in b.parts do
			if e[3] then
				e[1].CFrame = e[3] * CFrame.Angles(0, 0, -math.rad(math.clamp(deg * 2.4, -40, 40))) * CFrame.new(0, -3, 0)
			else
				e[1].CFrame = b.at * r * e[2]
			end
		end
	end
	-- (where somebody is on a deck: -1 its left edge, 1 its right one; nil when they aren't on it)
	local function onDeck(b: any, p: Vector3): number?
		local o = b.at:PointToObjectSpace(p)
		if math.abs(o.X) > S.wide / 2 + 0.6 or math.abs(o.Z) > b.long / 2 or o.Y < -4 or o.Y > 9 then
			return nil
		end
		return math.clamp(o.X / (S.wide / 2), -1, 1)
	end
	-- (which way a deck is pulled, and how many are on it: two people, one each side, pull it nowhere)
	local function loadOn(b: any, here: { any }): (number, number)
		local load, on = 0, 0
		for _, p in here do
			local side = onDeck(b, p.at)
			if side then
				on += 1
				if math.abs(side) > S.middle then
					load += side
				end
			end
		end
		return math.clamp(load, -1.6, 1.6), on
	end
	G.scales = {
		load = loadOn,
		fill = function(inst: any, room: any, stage: any, T: any)
			folder(inst, room)
			local layout = room.layout
			T.bridges = {}
			local pit = layout.pits and layout.pits[1]
			if pit and pit.whole then
				T.pit = pit
				-- (whoever is over it goes back to firm ground, never onto a deck: those are never "Floor")
				for _, x in { 0, -1, 1 } do
					table.insert(T.bridges, deck(room, layout, x * math.min(layout.size.X * 0.3, 74), pit))
				end
			end
			local n = many(inst, stage) + (T.players - 1)
			local far = {}
			for _, p in layout.spawns or {} do
				if not pit or p.Z < pit.z0 - 14 then
					table.insert(far, p)
				end
			end
			for i = 1, n do
				local at = if #far > 0 then far[(i * 5 - 1) % #far + 1] else V3(layout.center.X + (i - n / 2) * 9, layout.floorY, layout.center.Z - layout.size.Y * 0.3)
				local m = X.H.spawnInto(inst, room, at, if i % 3 == 0 then "measure_rod" else stage.kind)
				if m and stage.hp then
					m.hum.MaxHealth *= stage.hp
					m.hum.Health = m.hum.MaxHealth
				end
			end
		end,
		step = function(inst: any, room: any, _stage: any, T: any, now: number, dt: number, left: number): boolean
			local here = X.playersAt(inst)
			for _, b in T.bridges do
				if b.overUntil then
					local k = (b.overUntil - now) / S.over
					if k <= 0 then
						b.overUntil, b.lean = nil, 0
						b.floor.CanCollide = true
						turn(b, 0)
					else
						-- (over at once, back slowly)
						turn(b, b.way * S.turned * math.clamp(math.min((1 - k) * 6, k * 2.4), 0, 1))
					end
					continue
				end
				local load, on = loadOn(b, here)
				if math.abs(load) > S.middle then
					b.lean = math.clamp(b.lean + load * dt / S.tip, -1, 1)
				else
					b.lean -= math.sign(b.lean) * math.min(math.abs(b.lean), dt / S.back)
				end
				if on > 0 and math.abs(b.lean) > 0.55 and not b.said then
					b.said = true
					if not T.toldLean then
						T.toldLean = true
						X.say(inst, "It's tipping! Get back to the brass line.", "danger")
					end
				elseif math.abs(b.lean) < 0.2 then
					b.said = nil
				end
				if math.abs(b.lean) >= 1 then
					b.way = math.sign(b.lean)
					b.overUntil = now + S.over
					b.floor.CanCollide = false
					T.tipped = (T.tipped or 0) + 1
				else
					turn(b, b.lean * S.lean)
				end
			end
			-- (their own party doesn't stand about on the wrong side of it)
			if T.pit and now >= (T.fetchAt or 0) then
				T.fetchAt = now + 2
				local over = nil
				for _, p in here do
					if p.at.Z < T.pit.z0 - 4 then
						over = p.at
					end
				end
				if over then
					for _, r in inst.allies or {} do
						local rr = rootOf(r)
						if rr and rr.Position.Z > T.pit.z0 then
							pcall(function()
								r.model:PivotTo(CFrame.new(over + V3(4, 1, 3)))
							end)
						end
					end
				end
			end
			return left == 0
		end,
		line = function(_stage: any, _T: any): string
			return "Over the scales. Keep to the brass line, and bring down what's on the other side"
		end,
	}

	-- ── ruler ──
	local R = Halls.RULER
	G.ruler = {
		fill = function(inst: any, room: any, stage: any, T: any)
			folder(inst, room)
			local layout = room.layout
			local W, D = layout.size.X, layout.size.Y
			T.zNear = layout.center.Z + D / 2
			T.deep = D / R.n
			T.bands = {}
			for i = 1, R.n do
				local z = T.zNear - (i - 0.5) * T.deep
				T.bands[i] = { z = z, outUntil = 0 }
				-- (the long line between two stretches, and its ticks)
				if i < R.n then
					part(room, "RulerLine", V3(W - 8, 0.12, 0.8), CFrame.new(layout.center.X, layout.floorY + 0.1, z - T.deep / 2), INK)
				end
				for k = -9, 9 do
					local s = if k % 3 == 0 then 6 else 3
					part(room, "RulerTick", V3(0.4, 0.12, s), CFrame.new(layout.center.X + k * W / 20, layout.floorY + 0.1, z + T.deep / 2 - s / 2), INK)
				end
			end
			T.sent, T.fell, T.nextOut, T.turnOut = 0, 0, os.clock() + 4, 0
			T.want = many(inst, stage) + (T.players - 1) * 3
		end,
		step = function(inst: any, room: any, stage: any, T: any, now: number, dt: number, left: number): boolean
			local layout = room.layout
			for _, m in room.monsters do
				if m.fallen and not m.tmCounted then
					m.tmCounted = true
					T.fell += 1
				end
			end
			if T.sent < T.want and left < stage.alive + (T.players - 1) and now >= T.sentAt then
				T.sentAt = now + 0.7
				T.sent += 1
				X.send(inst, room, stage, T.sent, stage.hp, if T.sent % 3 == 0 then "measure_weight" elseif T.sent % 3 == 1 then stage.kind else "measure_clerk")
			end
			local here = X.playersAt(inst)
			local gone = 0
			for _, b in T.bands do
				if b.outUntil > now then
					gone += 1
				elseif b.cross then
					for _, p in b.cross do
						p:Destroy()
					end
					b.cross = nil
				end
			end
			-- (standing where there is no floor: it takes a little, over and over, and says so by the cross you are on)
			if now >= (T.tickAt or 0) then
				T.tickAt = now + 0.5
				for _, b in T.bands do
					if b.hot and b.hot <= now and b.outUntil > now then
						for _, p in here do
							if math.abs(p.at.Z - b.z) < T.deep / 2 - 0.5 then
								local h = p.player.Character and p.player.Character:FindFirstChildOfClass("Humanoid")
								if h and h.Health > 0 then
									h.Health = math.max(math.min(h.Health, h.MaxHealth * 0.1), h.Health - h.MaxHealth * R.tick)
								end
							end
						end
					end
				end
			end
			-- the next one: one after another down the ruler, and every third time the one somebody stands on
			if now >= T.nextOut and gone < R.gone and left > 0 and #here > 0 then
				T.turnOut += 1
				local pace = if T.fell > T.want * 0.6 then 0.72 else 1
				T.nextOut = now + R.every * pace
				local i = (T.turnOut * 3) % R.n + 1
				if T.turnOut % 3 == 0 then
					local p = here[T.turnOut % #here + 1]
					i = math.clamp(math.floor((T.zNear - p.at.Z) / T.deep) + 1, 1, R.n)
				end
				local b = T.bands[i]
				if b.outUntil <= now then
					b.outUntil, b.hot = now + R.warn + R.out, now + R.warn
					local W = layout.size.X
					local D = X.D()
					if D then
						D.telegraph(inst, "line", V3(layout.center.X - W / 2 + 3, layout.floorY, b.z), { dir = V3(1, 0, 0), length = W - 6, width = T.deep - 1, source = "hazard", most = R.most }, R.warn, D.floorDmg(inst) * 1.4, nil)
					end
					-- the crosses: thin at first, thick when it is gone
					b.cross = {}
					local n = math.max(3, math.floor(W / 46))
					for k = 1, n do
						local at = CFrame.new(layout.center.X - W / 2 + (k - 0.5) * W / n, layout.floorY + 0.16, b.z)
						for s = -1, 1, 2 do
							table.insert(b.cross, part(room, "RulerCross", V3(1.1, 0.12, T.deep * 1.15), at * CFrame.Angles(0, s * math.rad(45), 0), PAPER, { Transparency = 0.45 }))
						end
					end
					local cross = b.cross
					task.delay(R.warn, function()
						for _, p in cross do
							if p.Parent then
								p.Transparency, p.Color = 0, Color3.fromRGB(196, 74, 78)
								p.Size = V3(2.2, 0.14, T.deep * 1.15)
							end
						end
					end)
				end
			end
			return T.sent >= T.want and left == 0
		end,
		line = function(_stage: any, T: any): string
			return string.format("%d of %d. Off the crosses!", T.fell or 0, T.want or 0)
		end,
	}
	return G
end

return Halls
