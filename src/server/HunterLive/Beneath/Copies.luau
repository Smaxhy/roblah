--[[
	THE ONES WHO LOST HERE (docs/DUNGEON_BENEATH.md: Replication). THE SYSTEM makes them again, and not well: a body
	with their look, their weapon and their first name, that fights with two moves of their class, and every third one
	comes apart in its hands (the act `misses`): that is when it is hit for twice as much.

	WHOSE: whoever went down in front of THE SYSTEM on this server, in this fight or an earlier one, and is still on the
	server. Never somebody who lies on the floor right now and would have to look at it. Nobody like that: you yourselves.
	What is kept of them: their look, class and first name, as long as they are here. Nothing else, and nothing is saved.

		Copies.fell(player, life, look)                somebody went down before it
		Copies.whose(F) -> { { first, class, look } }  who may come back, in this fight
		local C = Copies.new(F)     C.call(n)   C.step(now)   C.up() -> number   C.clear()
]]
local Copies = {}
local V3 = Vector3.new

Copies.TUNE = { hp = 0.0105, speed = 17, lasts = 24, misses = 3, near = { cut = 10, bolt = 30, burst = 26 } }
Copies.book = {} :: { any } -- { player, first, class, look, at }

function Copies.fell(player: any, life: any, look: any)
	for i = #Copies.book, 1, -1 do
		local e = Copies.book[i]
		if e.player == player or not e.player.Parent then
			table.remove(Copies.book, i)
		end
	end
	table.insert(Copies.book, { player = player, first = tostring(life and life.first or "A Hunter"), class = nil, life = nil, look = look, at = os.clock() })
	if #Copies.book > 12 then
		table.remove(Copies.book, 1)
	end
end
local function page(F: any, player: any): any
	local session = F.X.H.sessions[player]
	local life = session and F.X.L.lifeOf(session)
	if not life then
		return nil
	end
	local class = F.X.L.classOf and F.X.L.classOf(life) or "fighter"
	local look = if type(life.r6) == "table" then life.r6 else session.profile.Data.r6
	return { player = player, first = tostring(life.first or "A Hunter"), class = class, look = look }
end
Copies.page = page
function Copies.whose(F: any): { any }
	local out = {}
	for i = #Copies.book, 1, -1 do
		local e = Copies.book[i]
		local state = F.inst.players[e.player]
		if not e.player.Parent then
			table.remove(Copies.book, i)
		elseif state == nil or state == "in" then
			table.insert(out, e)
		end
	end
	for _, p in F.people() do
		local known = false
		for _, e in out do
			known = known or e.player == p.player
		end
		local e = not known and page(F, p.player)
		if e then
			table.insert(out, e)
		end
	end
	return out
end

local MOVES = { fighter = "copy_cut", assassin = "copy_cut", tanker = "copy_cut", ranger = "copy_bolt", mage = "copy_burst", healer = "copy_burst" }

function Copies.new(F: any): any
	local C: any = { list = {}, made = {}, missed = 0, fell = 0 }
	local T = Copies.TUNE
	local X, A = F.X, F.A
	local function gone(q: any)
		if q.gone then
			return
		end
		q.gone = true
		C.fell += 1
		local root = q.m.model.PrimaryPart
		if root then
			F.cue("sysCopyEnd", { at = F.v(root.Position), body = q.m.model })
		end
	end
	local function make(e: any, at: Vector3): any
		local NH = X.npcs.hunters
		local m = X.H.spawnInto(F.inst, F.room, at, if NH then nil else "stone_golem", if NH then { summoned = true, make = function(): any
			local one = NH.spawn({ rank = 6, class = e.class or "fighter", name = e.first, seed = e.first }, at, { look = e.look, incident = F.inst.incident })
			for _, list in one and { NH.all, NH.live[one.incident] or {} } or {} do
				local i = table.find(list, one)
				if i then
					table.remove(list, i)
				end
			end
			return one
		end } else { summoned = true })
		if not m then
			return nil
		end
		m.byHand, m.endless, m.formation, m.leash, m.hurtBy, m.only = true, true, nil, nil, nil, nil
		local hp = math.floor(F.boss.maxHp * T.hp)
		m.hum.MaxHealth, m.hum.Health, m.lastHp = hp, hp, hp
		m.hum.WalkSpeed = T.speed
		m.guard = X.H.guardHit
		pcall(function()
			m.model:AddTag("SysCopy")
			m.model:SetAttribute("SysWho", "copy")
			m.model:SetAttribute("Boss", nil)
		end)
		local q: any = { m = m, who = e, id = MOVES[e.class or ""] or "copy_cut", n = F.random(0, 1), nextAt = os.clock() + 1.6 + F.random() * 1.2, until_ = os.clock() + T.lasts }
		table.insert(C.list, q)
		table.insert(C.made, e.first)
		return q
	end
	function C.call(n: number)
		local who = Copies.whose(F)
		if #who == 0 then
			return
		end
		for k = 1, n do
			local a = k / n * 2 * math.pi + 0.4
			local at = F.firm(F.c + V3(math.cos(a) * 52, 0, math.sin(a) * 52))
			make(who[(k - 1) % #who + 1], at)
		end
	end
	function C.up(): number
		local n = 0
		for _, q in C.list do
			n += if not q.gone then 1 else 0
		end
		return n
	end
	function C.step(now: number)
		local here = F.people()
		for i = #C.list, 1, -1 do
			local q = C.list[i]
			local root = q.m.model and q.m.model.PrimaryPart
			if X.hpOf(q.m) <= 0 or not root then
				gone(q)
				table.remove(C.list, i)
				continue
			end
			if now > q.until_ then
				gone(q)
				table.remove(C.list, i)
				pcall(function()
					q.m.hum.Health = 0
				end)
				pcall(X.npcs.removeMonster, q.m)
				continue
			end
			if #here == 0 or now < (q.busy or 0) then
				continue
			end
			local p, d = F.nearest(root.Position, here)
			local near = T.near[string.sub(q.id, 6)]
			if d > near * 0.85 then
				q.m.hum:MoveTo(if d > near then p.at else root.Position)
			else
				q.m.hum:MoveTo(root.Position)
			end
			if now < q.nextAt or d > near + 4 or not F.slot(F.wind(q.id) + 0.2) then
				continue
			end
			q.n += 1
			local wind = F.wind(q.id)
			local dir = F.toward(root.Position, p.at)
			pcall(function()
				q.m.hum:MoveTo(root.Position)
				q.m.model:PivotTo(CFrame.lookAt(root.Position, root.Position + dir))
			end)
			if q.n % T.misses == 0 then
				-- (it isn't quite them)
				C.missed += 1
				F.act(q.m, "misses", 0, p.at)
				F.cue("sysMiss", { body = q.m.model, at = F.v(root.Position) })
				F.open(q.m, 1.8, 2)
				q.busy = now + 1.8
				q.nextAt = now + 2.6
				continue
			end
			F.act(q.m, q.id, wind, p.at)
			local floor = V3(root.Position.X, F.c.Y, root.Position.Z)
			if q.id == "copy_burst" then
				F.mark(q.id, q.m, { at = V3(p.at.X, F.c.Y, p.at.Z) })
			else
				F.mark(q.id, q.m, { at = floor, dir = dir })
			end
			q.busy = now + wind + A[q.id].after
			q.nextAt = q.busy + 0.7 + F.random() * 0.8
		end
	end
	function C.clear()
		for _, q in C.list do
			gone(q)
			pcall(function()
				q.m.hum.Health = 0
			end)
			pcall(X.npcs.removeMonster, q.m)
		end
		C.list = {}
	end
	return C
end

return Copies
