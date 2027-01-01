--[[
	WHAT YOU SEE BEFORE YOU HAVE IT (server/HunterLive/Dungeon calls it; what it looks and sounds like in the
	moment is client/DungeonOwnFx: cues "prize", "knock" and "way").

	THE CHEST OVER THE HALL. A hall that will leave a chest has it hanging up there from the first moment, lit,
	on its chain (out of doors it just floats). The hall's last monster down, and it comes down with a bang, yours
	to open. About as many of them as there always were, and the last hall before a boss always has one.

	THE LAST HALL. Something hits the boss's door from the other side: every few seconds, and faster as the hall
	empties. Each time everything in there but you looks round at the door for a moment. They're scared of it too.
	When the hall is quiet a row of old fires lights itself, pair after pair, all the way up to that door.

		Last.fires(b, x, z0, z1, y0, y1, wide) -> { Vector3 }     the bowls on the way to a boss's door (unlit)
		Last.install(X) -> { wake, step, cleared, stop, isLast }
]]
local TweenService = game:GetService("TweenService")
local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder

local Last = {}
-- high: how far over the floor the chest hangs; fall: seconds it takes to come down.
-- lesson: in a hall made for a new move (DungeonLesson) it waits for that move, this long at the most.
-- first, every, least: when the first blow on the door comes, how long between two, and at the end; look: how long they look round
Last.TUNE = { high = 13, fall = 0.42, first = 2.4, every = 6, least = 2.4, lesson = 16, look = 1, fire = 0.24 }
Last.LINE = "Something hits that door from the other side. They're scared of it too."
Last.FIRE = rgb(255, 158, 72)
Last.NOT = { rest = true, quiet = true, rules = true, vault = true, collapse = true, ride = true }

function Last.fires(b: any, x: number, z0: number, z1: number, y0: number, y1: number, wide: number): { Vector3 }
	local out = {}
	local n = math.clamp(math.floor((z0 - z1) / 15), 2, 4)
	for k = 1, n do
		local f = (k - 0.35) / n
		for s = -1, 1, 2 do
			local foot = V3(x + s * (wide / 2 - 2.6), y0 + (y1 - y0) * f, z0 - (z0 - z1) * f)
			b:deco(V3(0.9, 4, 0.9), CFrame.new(foot + V3(0, 1.8, 0)), rgb(34, 32, 34), M.Metal, { name = "LastBowl", role = "brazier" })
			b:deco(V3(1.2, 3, 3), CFrame.new(foot + V3(0, 4, 0)) * CFrame.Angles(0, 0, math.pi / 2), rgb(40, 36, 36), M.Metal, { shape = CYL, name = "LastBowl", cover = true })
			table.insert(out, foot + V3(0, 5.5, 0))
		end
	end
	return out
end

function Last.install(X: any): any
	local H = {}
	local T = Last.TUNE
	local function v3t(p: Vector3): { number }
		return { p.X, p.Y, p.Z }
	end
	local function outdoors(inst: any, room: any): boolean
		local ok, out = pcall(X.outdoors, inst, room)
		return ok and out == true
	end
	-- the hall before the boss's
	function H.isLast(inst: any, room: any): boolean
		local nxt = inst.rooms[room.index + 1]
		return nxt ~= nil and nxt.kind == "boss" and not nxt.arena and room.kind == "halls"
	end
	-- (an ordinary raid's halls: a story's, a trial's, a practice Gate's, a Red Gate's and the first Gate's are as they are written)
	local function plain(inst: any, room: any): boolean
		return inst.raid and not inst.storyDef and not inst.trial and not inst.practice and not inst.maiden and not room.layout.grove and not room.arena
			and inst.kind ~= "red" and inst.kind ~= "double" and inst.kind ~= "break"
	end
	-- would this hall leave a chest? (the same dice as before)
	function H.leaves(inst: any, room: any): boolean
		if room.mid or Last.NOT[room.event or ""] then
			return false
		end
		return H.isLast(inst, room) or ((inst.id * 11 + room.index * 17) % 100) < (inst.chestOdds or 40)
	end

	local function deco(model: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, clear: number?, shape: Enum.PartType?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if shape then
			p.Shape = shape
		end
		p.Size, p.CFrame, p.Color, p.Material, p.Transparency = size, cf, color, mat, clear or 0
		p.Parent = model
		return p
	end

	local function hang(inst: any, room: any)
		local L = room.layout
		local at = L.center + V3(0, 0, 6)
		-- (what swings or turns in the middle of the hall doesn't go through it)
		local turn = room.turn
		-- (`at` is a place for some of them and a moment for others: the drums keep time in it)
		if turn and turn.own and turn.at and type(turn.at) ~= "number" and math.abs(turn.at.Z - at.Z) < 15 then
			at = V3(at.X, at.Y, turn.at.Z + 17)
		end
		local chest = X.chest(inst, at, L.floorY, false)
		-- (it isn't theirs yet: nothing counts it, nothing opens it)
		local i = table.find(inst.chests or {}, chest)
		if i then
			table.remove(inst.chests, i)
		end
		chest.locked = true
		local ask = chest.body:FindFirstChildWhichIsA("ProximityPrompt")
		if ask then
			ask.Enabled = false
		end
		local up = V3(0, math.min(T.high, math.max(8, (L.height or 36) - 9)), 0)
		local set = {}
		for _, p in chest.model:GetDescendants() do
			if p:IsA("BasePart") then
				table.insert(set, { p = p, home = p.CFrame, solid = p.CanCollide })
				p.CFrame += up
				p.CanCollide = false
			end
		end
		local foot = V3(at.X, L.floorY, at.Z)
		local holds = {}
		-- (the light round it, and where it will land)
		local gold = rgb(255, 206, 110)
		local halo = deco(chest.model, "PrizeHalo", V3(0.3, 8.5, 8.5), CFrame.new(foot + up + V3(0, -0.6, 0)) * CFrame.Angles(0, 0, math.pi / 2), gold, M.Neon, 0.45, CYL)
		table.insert(holds, halo)
		table.insert(holds, deco(chest.model, "PrizeSpot", V3(0.12, 7, 7), CFrame.new(foot + V3(0, 0.14, 0)) * CFrame.Angles(0, 0, math.pi / 2), gold, M.Neon, 0.62, CYL))
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = gold, 26, 1.6
		light:SetAttribute("DungeonLamp", true)
		light.Parent = halo
		if not outdoors(inst, room) then
			local top = (L.height or 36) - (up.Y + 3.2)
			local n = math.clamp(math.floor(top / 5), 1, 6)
			for k = 1, n do
				local c = deco(chest.model, "PrizeChain", V3(if k % 2 == 0 then 1.1 else 0.4, top / n + 0.3, if k % 2 == 0 then 0.4 else 1.1), CFrame.new(foot + up + V3(0, 3.2 + (k - 0.5) / n * top, 0)), rgb(150, 142, 130), M.Metal)
				c:SetAttribute("WorldRole", "chain")
				table.insert(holds, c)
			end
		else
			for k = 1, 3 do
				local a = k / 3 * math.pi * 2
				table.insert(holds, deco(chest.model, "PrizeStar", V3(1, 1, 1), CFrame.new(foot + up + V3(math.cos(a) * 4.4, 1.6, math.sin(a) * 4.4)), gold, M.Neon, 0.1, BALL))
			end
		end
		room.prize = { chest = chest, set = set, holds = holds, ask = ask, foot = foot, up = up }
	end

	local function land(inst: any, room: any)
		local z = room.prize
		if not z or z.down then
			return
		end
		z.down = true
		inst.chests = inst.chests or {}
		table.insert(inst.chests, z.chest)
		for _, p in z.holds do
			p:Destroy()
		end
		for _, s in z.set do
			local ok = pcall(function()
				TweenService:Create(s.p, TweenInfo.new(T.fall, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = s.home }):Play()
			end)
			if not ok then
				s.p.CFrame = s.home
			end
		end
		X.send(inst, "own", { what = "prize", at = v3t(z.foot), up = z.up.Y, fall = T.fall })
		task.delay(T.fall, function()
			if not z.chest.model.Parent then
				return
			end
			for _, s in z.set do
				s.p.CFrame, s.p.CanCollide = s.home, s.solid
			end
			z.chest.locked = nil
			if z.ask then
				z.ask.Enabled = true
			end
		end)
	end

	function H.wake(inst: any, room: any, now: number)
		if not plain(inst, room) or room.isSide then
			return -- (the other half of a split party has its own way of being paid: Dungeon's sideDone)
		end
		if room.kind == "halls" then
			room.prized = H.leaves(inst, room)
			if room.prized then
				hang(inst, room)
			end
		end
		if H.isLast(inst, room) and room.layout.exitCF then
			room.last = { next = now + T.first, n = 0, most = 0, till = if room.turn and room.turn.slot then now + T.lesson else nil }
		end
	end
	function H.step(inst: any, room: any, now: number)
		local z = room.last
		if not z or now < z.next then
			return
		end
		-- ("Walk up to it and press R." was gone after two seconds, for the door's own line, and those that sleep looked round)
		if z.till and now < z.till and not room.turn.over then
			z.next = now + 1.2
			return
		end
		z.till = nil
		local left = {}
		for _, m in room.monsters or {} do
			if X.hp(m) > 0 then
				table.insert(left, m)
			end
		end
		z.most = math.max(z.most, #left)
		z.n += 1
		z.next = now + T.least + (T.every - T.least) * (#left / math.max(1, z.most))
		if z.n == 1 then
			X.say(inst, Last.LINE, "danger")
		end
		local door = room.layout.exitCF.Position
		X.send(inst, "own", { what = "knock", at = v3t(door), n = z.n, look = v3t(room.layout.exitCF.LookVector) })
		-- (they look round at it, the great ones too; a boss of its own and whoever holds one of yours doesn't)
		for _, m in left do
			if not (m.boss or m.mid or m.leaveBe) then
				m.busyUntil = math.max(m.busyUntil or 0, now + T.look)
				local root = m.model and m.model.PrimaryPart
				if root then
					pcall(function()
						local p = root.CFrame.Position
						m.model:PivotTo(CFrame.lookAt(p, V3(door.X, p.Y, door.Z)))
					end)
				end
			end
		end
	end
	-- the hall is quiet: its chest comes down; the fires light, one pair after another, up to the boss's door
	function H.cleared(inst: any, room: any)
		if room.prize then
			land(inst, room)
		end
		local fires = room.layout.fires
		if fires and not room.lit then
			room.lit = true
			local model = inst.layout.model
			local list = {}
			for k, at in fires do
				list[k] = v3t(at)
				task.delay(0.5 + math.floor((k - 1) / 2) * T.fire, function()
					if not model.Parent then
						return
					end
					local f = deco(model, "LastFlame", V3(2.2, 2.2, 2.2), CFrame.new(at), Last.FIRE, M.Neon, 0, BALL)
					f:SetAttribute("WorldRole", "flame")
					local light = Instance.new("PointLight")
					light.Color, light.Range, light.Brightness = Last.FIRE, 30, 1.7
					light:SetAttribute("DungeonLamp", true)
					light.Parent = f
				end)
			end
			X.send(inst, "own", { what = "way", at = list[1], list = list, wait = 0.5, gap = T.fire })
		end
	end
	-- (the Gate ends with a chest still up there: it goes with it)
	function H.stop(inst: any)
		for _, room in inst.rooms or {} do
			local z = room.prize
			if z and not z.down then
				z.down = true
				pcall(function()
					z.chest.model:Destroy()
				end)
			end
		end
	end
	return H
end

return Last
