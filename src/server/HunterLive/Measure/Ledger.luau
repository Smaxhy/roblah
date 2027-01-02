--[[
	THE LEDGER HALLS' OWN RULES (server/HunterLive/Measure, act 2; the data is Games/BitLeveling/MeasureDebt):

		names      the Reading Room: four books stand open, one is lit. Stand by it until its name is back,
		           letter by letter, then the next. It counts while you fight, and what is read stays read.
		interest   the Interest: a debt over the hall. Everything felled pays some back, double when it went down
		           to something else than the last one. It grows a little by itself, for a while only.
		lines      the Fair Copy: the hall is written full, line after line, a gap in every line. Marked first.

	WHAT THE CLERK HOLDS. In each of the three one of your moves is in its book (the stage's `takes`): the slot is
	grey and says TAKEN. The hall done, it is back, and hits harder for the rest of the Gate. Whoever leaves, falls
	or is pulled out has it back that moment; nothing of it is ever saved.

		G.names, G.interest, G.lines    { fill, step, line }, as Measure/Halls'
		G.watch(inst, room)             every step of a hall of act 2: who has a move held, and who has walked out
		G.back(inst)                    the hall is done: everybody has theirs back, stronger
		G.read(life, slot)              the names on their bar, and which of them is taken (for the film)
		G.release(inst)                 the Gate is over: everybody has everything
	The caster (HunterLive castAbility) reads two things on whoever walks: w.measureHeld, w.measureStrong.
]]
local Ledger = {}

local V3 = Vector3.new
local WOOD, WINE, BRASS, OLD = Color3.fromRGB(86, 56, 40), Color3.fromRGB(104, 34, 42), Color3.fromRGB(196, 152, 78), Color3.fromRGB(120, 90, 50)
local PAPER, INK, LIT = Color3.fromRGB(238, 232, 214), Color3.fromRGB(40, 38, 50), Color3.fromRGB(255, 224, 150)
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

Ledger.NAMES = { books = 4, near = 12, read = 2.6, who = { "ADA LINWOOD", "TOMAS REVE", "JUNE HARKER", "OLD PELL", "INES QUILLON", "BRAM OTIS", "SISTER VEY", "KIT MARLOW" } }
Ledger.DEBT = { start = 56, more = 26, pays = 7, grows = 0.7, stops = 70 } -- (more: for each friend; stops: seconds until no more is added)
Ledger.LINES = { every = 6.2, step = 0.42, warn = 1.35, gap = 19, apart = 20, most = 0.15, first = 3 }

function Ledger.install(X: any): any
	local G: any = {}
	local okA, Abilities = pcall(function()
		return require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Abilities")) :: any
	end)
	Abilities = if okA then Abilities else nil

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
	-- words that stand in the air over a thing
	local function words(on: BasePart, size: Vector2, up: number, text: string, color: Color3): any
		local label = nil
		pcall(function()
			local g = Instance.new("BillboardGui")
			g.Name = "MeasureWords"
			g.Adornee = on
			g.Size = UDim2.fromScale(size.X, size.Y)
			g.StudsOffsetWorldSpace = V3(0, up, 0)
			g.MaxDistance = 220
			g.LightInfluence = 0
			local t = Instance.new("TextLabel")
			t.Name = "N"
			t.BackgroundTransparency = 1
			t.Size = UDim2.fromScale(1, 1)
			t.Font = Enum.Font.GothamBlack
			t.TextScaled = true
			t.Text, t.TextColor3 = text, color
			t.TextStrokeTransparency = 0.35
			t.Parent = g
			g.Parent = on
			label = t
		end)
		return label
	end
	local function set(label: any, text: string?, color: Color3?)
		if label then
			pcall(function()
				if text then
					label.Text = text
				end
				if color then
					label.TextColor3 = color
				end
			end)
		end
	end
	local function flat(a: Vector3, b: Vector3): number
		return V3(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	-- (another of them, as long as there are to be more)
	local function keepUp(inst: any, room: any, stage: any, T: any, now: number, left: number, more: boolean): any
		if more and left < stage.alive + (T.players - 1) and now >= (T.sentAt or 0) then
			T.sentAt = now + 0.8
			T.sent = (T.sent or 0) + 1
			local n = T.sent
			return X.send(inst, room, stage, n * 3 + 1, stage.hp, if n % 3 == 0 then "measure_rod" elseif n % 3 == 1 then stage.kind else "measure_clerk")
		end
		return nil
	end

	-- ── what the Clerk holds ──
	local function tell(player: Player, slot: string, on: boolean)
		pcall(function()
			X.L.event:FireClient(player, { cooldown = { slot = slot, left = if on then 600 else 0 } })
			X.L.event:FireClient(player, { fx = "again", slot = slot, left = if on then 600 else 0, word = "TAKEN" })
		end)
	end
	local function drop(inst: any, player: Player, w: any)
		if w then
			w.measureHeld = nil
		end
		-- (what their screen was told, whatever has become of the walk since)
		local slot = inst.measureTold and inst.measureTold[player]
		if slot then
			inst.measureTold[player] = nil
			tell(player, slot, false)
		end
	end
	local function slotFor(player: Player, session: any, want: string): (string?, any)
		local life = X.L.lifeOf(session)
		local class = X.L.classOf and X.L.classOf(life)
		local bar = life and X.L.barOf and X.L.barOf(session, life, class) or {}
		for _, slot in { want, "E", "R", "T" } do
			if bar[slot] then
				return slot, bar[slot]
			end
		end
		return nil, nil
	end
	function G.watch(inst: any, room: any)
		local def = inst.storyDef
		local stage = def and def.stages and def.stages[room.index]
		local open = room.kind ~= "boss" and stage and stage.takes ~= nil and room.state ~= "cleared"
		inst.measureHands = inst.measureHands or {}
		for player, st in inst.players do
			local w = X.L.walking[player]
			local session = X.H.sessions[player]
			if w and st == "in" and session then
				if open and room.trial and not w.measureHeld and not (inst.measureHands[player] and inst.measureHands[player][room.index]) then
					local slot, id = slotFor(player, session, stage.takes)
					inst.measureHands[player] = inst.measureHands[player] or {}
					inst.measureHands[player][room.index] = true
					if slot then
						local ab = Abilities and Abilities.byId[id]
						local name = ab and ab.name or "One of your moves"
						w.measureHeld = { slot = slot, id = id, name = name, inst = inst, room = room.index }
						inst.measureTold = inst.measureTold or {}
						inst.measureTold[player] = slot
						tell(player, slot, true)
						pcall(function()
							X.L.event:FireClient(player, { fx = "story", who = "", tone = "danger", line = string.format("The Clerk crosses out %s. Finish this hall and you get it back.", name) })
						end)
					end
				end
			elseif inst.measureTold and inst.measureTold[player] then
				drop(inst, player, w)
			end
		end
	end
	function G.back(inst: any)
		local Debt = X.Arc.debt
		for player, st in inst.players do
			local w = X.L.walking[player]
			local held = w and w.measureHeld
			if held and st == "in" then
				w.measureStrong = w.measureStrong or {}
				w.measureStrong[held.slot] = if inst.measureHelp == "td_copied" and player == inst.host then Debt.COPIED else Debt.BACK
				pcall(function()
					X.L.event:FireClient(player, { fx = "story", who = "", tone = "good", line = string.format("%s is yours again. It hits harder until you leave this Gate.", held.name) })
				end)
			end
			drop(inst, player, w)
		end
	end
	function G.read(life: any, want: string): ({ string }, string?)
		local out, taken = {}, nil
		for player in X.L.walking do
			local session = X.H.sessions[player]
			if session and X.L.lifeOf(session) == life then
				local bar = X.L.barOf and X.L.barOf(session, life, X.L.classOf and X.L.classOf(life)) or {}
				local slot = slotFor(player, session, want)
				for _, k in { "Q", "E", "R", "T", "G" } do
					local ab = bar[k] and Abilities and Abilities.byId[bar[k]]
					if ab then
						table.insert(out, ab.name)
						taken = if k == slot then ab.name else taken
					end
				end
			end
		end
		return out, taken
	end
	function G.release(inst: any)
		for player in inst.players or {} do
			local w = X.L.walking[player]
			drop(inst, player, w)
			if w then
				w.measureStrong = nil
			end
		end
	end

	-- ── names ──
	local N = Ledger.NAMES
	-- a reading stand: a round foot, a post, a sloped board, and the book open on it
	local function stand(room: any, at: Vector3, face: Vector3): any
		local cf = CFrame.lookAt(at, at + face)
		part(room, "StandFoot", V3(0.8, 5, 5), cf * CFrame.new(0, 0.4, 0) * UPRIGHT, OLD, { Material = Enum.Material.Metal, Shape = Enum.PartType.Cylinder })
		part(room, "StandPost", V3(4.4, 0.9, 0.9), cf * CFrame.new(0, 2.6, 0) * UPRIGHT, BRASS, { Material = Enum.Material.Metal, Shape = Enum.PartType.Cylinder })
		local top = cf * CFrame.new(0, 5, 0) * CFrame.Angles(math.rad(-24), 0, 0)
		local board = part(room, "StandBoard", V3(6.4, 0.4, 4.4), top, WINE, { Material = Enum.Material.Fabric, CastShadow = true })
		for s = -1, 1, 2 do
			part(room, "StandPage", V3(2.9, 0.34, 3.9), top * CFrame.new(s * 1.46, 0.4, 0) * CFrame.Angles(0, 0, s * 0.12), PAPER)
			for k = 0, 3 do
				part(room, "StandInk", V3(2 - (k % 2) * 0.6, 0.06, 0.16), top * CFrame.new(s * 1.46, 0.62, -1.2 + k * 0.8) * CFrame.Angles(0, 0, s * 0.12), INK)
			end
		end
		-- (the ring on the floor: this near)
		local ring = {}
		for k = 1, 16 do
			local a = k / 16 * math.pi * 2
			table.insert(ring, part(room, "StandRing", V3(0.4, 0.12, 2.9), CFrame.new(at + V3(math.cos(a), 0, math.sin(a)) * N.near + V3(0, 0.12, 0)) * CFrame.Angles(0, -a, 0), OLD))
		end
		local lamp = Instance.new("PointLight")
		lamp.Name, lamp.Color, lamp.Range, lamp.Brightness, lamp.Shadows = "ReadingLight", LIT, 26, 0, false
		lamp.Parent = board
		return { at = at, board = board, ring = ring, lamp = lamp, got = 0 }
	end
	local function spots(layout: any, n: number): { Vector3 }
		-- (as far from one another as the open floor lets them be)
		local all, out = {}, {}
		for _, p in layout.spawns or {} do
			if math.abs(p.X - layout.center.X) < layout.size.X / 2 - 14 and math.abs(p.Z - layout.center.Z) < layout.size.Y / 2 - 14 then
				table.insert(all, V3(p.X, layout.floorY, p.Z))
			end
		end
		if #all < n then
			for i = 1, n do
				table.insert(all, V3(layout.center.X + (if i % 2 == 0 then 1 else -1) * layout.size.X * 0.24, layout.floorY, layout.center.Z + (i - (n + 1) / 2) * layout.size.Y * 0.16))
			end
		end
		table.insert(out, all[1])
		while #out < n do
			local best, far = all[1], -1
			for _, p in all do
				local d = math.huge
				for _, q in out do
					d = math.min(d, flat(p, q))
				end
				if d > far then
					best, far = p, d
				end
			end
			table.insert(out, best)
		end
		return out
	end
	local function shown(name: string, k: number): string
		-- (letter by letter: what isn't back yet is a line)
		local n = math.floor(#name * k + 0.001)
		return string.sub(name, 1, n) .. string.gsub(string.sub(name, n + 1), "%a", "_")
	end
	G.names = {
		fill = function(inst: any, room: any, stage: any, T: any)
			folder(inst, room)
			local layout = room.layout
			T.books, T.at, T.sent, T.want = {}, 1, 0, stage.foes + (T.players - 1) * 2
			local seed = inst.id or 1
			for i, at in spots(layout, N.books) do
				local to = V3(layout.center.X - at.X, 0, layout.center.Z - at.Z)
				local b = stand(room, at, if to.Magnitude > 2 then to.Unit else V3(0, 0, 1))
				b.name = N.who[(i * 3 + seed) % #N.who + 1]
				b.label = words(b.board, Vector2.new(15, 2.6), 5, shown(b.name, 0), PAPER)
				table.insert(T.books, b)
			end
			-- (they were rung, and they are saying it already)
			if inst.measureHelp == "td_called" then
				for i = 1, 2 do
					local b = T.books[i]
					b.got = N.read
					set(b.label, b.name, LIT)
				end
				T.at = 3
			end
		end,
		step = function(inst: any, room: any, stage: any, T: any, now: number, dt: number, left: number): boolean
			local b = T.books[T.at]
			keepUp(inst, room, stage, T, now, left, T.sent < T.want or (b ~= nil and T.sent < T.want + 6))
			if b then
				if not b.on then
					b.on = true
					b.lamp.Brightness = 2.2
					for _, p in b.ring do
						p.Color, p.Material = LIT, Enum.Material.Neon
					end
				end
				local n = 0
				for _, p in X.playersAt(inst) do
					n += if flat(p.at, b.at) <= N.near then 1 else 0
				end
				if n > 0 then
					b.got = math.min(N.read, b.got + dt * math.min(n, 2))
				end
				set(b.label, shown(b.name, b.got / N.read), if n > 0 then LIT else PAPER)
				if b.got >= N.read then
					b.lamp.Brightness = 0.7
					for _, p in b.ring do
						p.Color, p.Material = OLD, Enum.Material.SmoothPlastic
					end
					T.at += 1
					T.read = (T.read or 0) + 1
					X.say(inst, if T.at > #T.books then "All four are back. Clear the room." else string.format("%s is back. The next book is lit.", string.gsub(string.lower(b.name), "(%a)(%a*)", function(a: string, r: string): string
						return string.upper(a) .. r
					end)), "good")
				end
			end
			return T.at > #T.books and left == 0
		end,
		line = function(_stage: any, T: any): string
			return if T.at > #T.books then "The names are back. Clear the room" else string.format("Stand by the lit book: name %d of %d", T.at, #T.books)
		end,
	}

	-- ── interest ──
	local C = Ledger.DEBT
	G.interest = {
		fill = function(inst: any, room: any, stage: any, T: any)
			folder(inst, room)
			T.debt, T.from, T.sent, T.last, T.paid = C.start + C.more * (T.players - 1) + (stage.foes - 5) * 7, os.clock(), 0, nil, 0
			local c = room.layout.center
			local high = math.min(26, (room.layout.H or room.layout.height or 34) - 9)
			-- (a till roll out of the dark: two brass ends, the paper between them, and the sum)
			local at = CFrame.new(c.X, room.layout.floorY + high, c.Z)
			for s = -1, 1, 2 do
				part(room, "DebtRoll", V3(17, 1.5, 1.5), at * CFrame.new(0, s * 4.2, 0), BRASS, { Material = Enum.Material.Metal, Shape = Enum.PartType.Cylinder })
			end
			local sheet = part(room, "DebtSheet", V3(15, 8, 0.2), at, PAPER, { Material = Enum.Material.Fabric })
			T.label = words(sheet, Vector2.new(15, 6.4), 0, tostring(T.debt), Color3.fromRGB(255, 120, 96))
			if T.label then
				T.label.Parent.AlwaysOnTop = false
				T.label.Parent.StudsOffset = V3(0, 0, 1.6)
			end
		end,
		step = function(inst: any, room: any, stage: any, T: any, now: number, dt: number, left: number): boolean
			if T.debt > 0 and now - T.from < C.stops then
				T.debt += C.grows * dt
			end
			local m = keepUp(inst, room, stage, T, now, left, T.debt > 0)
			if m then
				m.tmDebt = true
				local under = m.guard or X.H.guardHit
				m.guard = function(x: any, amount: number, crit: boolean?, life: any): (number, boolean?)
					m.tmBy = (m.byCast and m.byCast.id) or (m.byBlow and "blow") or m.tmBy
					return under(x, amount, crit, life)
				end
			end
			for _, x in room.monsters do
				if x.tmDebt and not x.tmCounted and X.hpOf(x) <= 0 then
					x.tmCounted = true
					local how = x.tmBy or "other"
					local double = T.last ~= nil and how ~= T.last
					T.debt = math.max(0, T.debt - C.pays * (if double then 2 else 1))
					T.last = how
					T.paid += 1
					if double and not T.toldDouble then
						T.toldDouble = true
						X.say(inst, "Something different: that one paid double.", "good")
					elseif not double and T.paid > 1 and not T.toldSame then
						T.toldSame = true
						X.say(inst, "The same thing twice only pays half. Finish the next one another way.", nil)
					end
					if T.debt <= 0 then
						X.say(inst, "Paid. Nothing more is coming.", "good")
					end
				end
			end
			local n = math.ceil(T.debt)
			if n ~= T.shownN then
				T.shownN = n
				set(T.label, if n > 0 then tostring(n) else "PAID", if n > 0 then nil else Color3.fromRGB(150, 220, 160))
			end
			return T.debt <= 0 and left == 0
		end,
		line = function(_stage: any, T: any): string
			return if T.debt > 0 then string.format("You owe %d. A different finish pays double", math.ceil(T.debt)) else "Paid. Clear the room"
		end,
	}

	-- ── lines ──
	local W = Ledger.LINES
	G.lines = {
		-- one page of it: rows down the hall, one after another, each with the same gap in it. `x` is its middle
		page = function(inst: any, layout: any, x: number, down: boolean)
			local D = X.D()
			local wide, deep = layout.size.X - 6, layout.size.Y - 8
			local n = math.max(3, math.floor(deep / W.apart))
			local x0 = layout.center.X - wide / 2
			for i = 1, n do
				task.delay((i - 1) * W.step, function()
					if inst.done or not D then
						return
					end
					local k = if down then i else n + 1 - i
					local z = layout.center.Z - deep / 2 + (k - 0.5) * deep / n
					local a, b = x - W.gap / 2 - x0, x0 + wide - (x + W.gap / 2)
					local o = { dir = V3(1, 0, 0), width = 7, source = "hazard", most = W.most, own = "auditor" }
					if a > 4 then
						local q = table.clone(o)
						q.length = a
						D.telegraph(inst, "line", V3(x0, layout.floorY, z), q, W.warn, D.floorDmg(inst) * 1.3, nil)
					end
					if b > 4 then
						local q = table.clone(o)
						q.length = b
						D.telegraph(inst, "line", V3(x + W.gap / 2, layout.floorY, z), q, W.warn, D.floorDmg(inst) * 1.3, nil)
					end
				end)
			end
			return n * W.step + W.warn
		end,
		fill = function(inst: any, room: any, stage: any, T: any)
			folder(inst, room)
			T.sent, T.fell, T.want, T.pages, T.nextPage = 0, 0, stage.foes + (T.players - 1) * 3, 0, os.clock() + W.first
			-- (the paper's own margin and its rules: where the lines will be)
			local layout = room.layout
			local wide, deep = layout.size.X - 6, layout.size.Y - 8
			local n = math.max(3, math.floor(deep / W.apart))
			for i = 1, n do
				part(room, "PaperRule", V3(wide, 0.1, 0.35), CFrame.new(layout.center.X, layout.floorY + 0.1, layout.center.Z - deep / 2 + (i - 0.5) * deep / n + 3.7), Color3.fromRGB(116, 132, 160), { Transparency = 0.35 })
			end
			part(room, "PaperMargin", V3(0.45, 0.1, deep), CFrame.new(layout.center.X - wide / 2 + 9, layout.floorY + 0.11, layout.center.Z), Color3.fromRGB(176, 74, 78), { Transparency = 0.25 })
		end,
		step = function(inst: any, room: any, stage: any, T: any, now: number, _dt: number, left: number): boolean
			for _, m in room.monsters do
				if m.fallen and not m.tmCounted then
					m.tmCounted = true
					T.fell += 1
				end
			end
			keepUp(inst, room, stage, T, now, left, T.sent < T.want)
			local here = X.playersAt(inst)
			if now >= T.nextPage and left > 0 and #here > 0 then
				T.pages += 1
				local layout = room.layout
				-- (the gap: never where you are already, never further than a dodge and a few steps)
				local p = here[T.pages % #here + 1].at
				local room2 = layout.size.X / 2 - W.gap / 2 - 5
				local way = if (T.pages * 7 + (inst.id or 0)) % 2 == 0 then 1 else -1
				local x = p.X + way * (15 + (T.pages * 5) % 10)
				if math.abs(x - layout.center.X) > room2 then
					x = p.X - way * 18
				end
				x = math.clamp(x, layout.center.X - room2, layout.center.X + room2)
				T.nextPage = now + G.lines.page(inst, layout, x, T.pages % 2 == 1) + (if T.fell > T.want * 0.6 then W.every * 0.5 else W.every) - 2
			end
			return T.sent >= T.want and left == 0
		end,
		line = function(_stage: any, T: any): string
			return string.format("%d of %d. Stand in the gap", T.fell or 0, T.want or 0)
		end,
	}
	return G
end

return Ledger
