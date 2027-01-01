--[[
	FALLING IN A GATE NEVER ENDS ANYTHING (server/HunterLive/Dungeon, every step of every Gate).

	Whoever is under the floor with nothing beneath them is put back on the last ground they stood
	well inside of: Hunters, their allies, whoever walks with them, monsters and bosses. A Hunter
	loses COST of their Health for it, never the last of it, and is told once. It costs nothing in the
	first moments of a Gate or when the floor simply wasn't there yet (the client was still being sent
	it: HOLD keeps them still until it is, and a second fall straight after the first is held too).

		Fall.ground(inst)            every floor the Gate has (its floors, stairs, ramps, bridges)
		Fall.under(list, p) -> y?    the top of the highest one below p
		Fall.install(X) -> { step(inst, now), hold(player, character, seconds), back(inst, player, to, free, line) }
		  X = { standing(inst) -> { Player }, bodies(inst) -> { { model, hum, home, floorY, over?(to) } },
		        fx(inst, kind, data), say(inst, player, line), tell(inst), stream(player, at) }
	OPEN COUNTRY (RedForest) has no floors to list: it sets inst.groundAt(p) -> y? (the ground at p's own
	level: a cave's floor from inside it; nil past the edge) and inst.firmAt(p) (a place to be put back on).
	GROUND THAT GIVES WAY (Beneath) also sets inst.backAt(p, last?) -> where somebody who fell at p goes, instead of the last.
	The floors are asked for by their boxes, not by a ray, so it is the same in the tests as in Studio.
]]
local V3 = Vector3.new

local Fall = {}
Fall.COST = 0.08 -- (of all their Health)
Fall.DEEP = 9 -- (this far under the last ground, with none below: fallen)
Fall.FREE = 10 -- (seconds from the start of a Gate that a fall costs nothing)
Fall.HOLD = 1.5
Fall.EDGE = 3 -- (safe ground has ground this far round it)

-- (the first time a life meets a drop that is meant)
Fall.LINES = {
	pits = "The floor ends here. Knock them over the edge! If you fall, you're put back.",
	islands = "The floor is broken here. Jump the gaps or keep to the edges. If you fall, you're put back.",
	shaft = "This Gate goes straight down. Clear a hall and its hatch opens: drop through, the landing is soft.",
}

-- (kept on the Gate; looked over again when a hatch, a slab or a bridge has gone)
function Fall.ground(inst: any): { any }
	if inst.groundAt then
		return { open = inst.groundAt } :: any
	end
	local g = inst.ground
	if g and g.at and g.n <= 0 then
		inst.ground = nil
		g = nil
	end
	if not g then
		g = { list = {}, at = true, n = 200 }
		local model = inst.layout and inst.layout.model
		if model then
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") and d.CanCollide and (d:GetAttribute("Floor") == true) and not d:GetAttribute("Catch") then
					table.insert(g.list, { part = d, cf = d.CFrame, half = d.Size / 2, wedge = d.ClassName == "WedgePart" })
				end
			end
		end
		if #g.list == 0 then
			-- (a Gate somebody else built: its rooms are its floors)
			for _, room in inst.rooms or {} do
				local L = room.layout
				table.insert(g.list, { cf = CFrame.new(L.center.X, L.floorY - 2, L.center.Z), half = V3(L.size.X / 2 + 8, 2, L.size.Y / 2 + 8) })
			end
		end
		inst.ground = g
	end
	g.n -= 1
	return g.list
end
function Fall.under(list: { any }, p: Vector3): number?
	local open = (list :: any).open
	if open then
		local y = open(p)
		return if y and y <= p.Y + 1 then y else nil
	end
	local best = nil
	for _, f in list do
		if f.part and not f.part.Parent then
			continue
		end
		local o = f.cf:PointToObjectSpace(V3(p.X, f.cf.Position.Y, p.Z))
		local h = f.half
		if math.abs(o.X) <= h.X and math.abs(o.Z) <= h.Z then
			local top = f.cf.Position.Y + (if f.wedge then h.Y * o.Z / h.Z else h.Y)
			if top <= p.Y + 1 and (best == nil or top > best) then
				best = top
			end
		end
	end
	return best
end
-- ground all round it, near enough level: not the lip of a chasm, not the last tread of a stair
local ROUND = { V3(1, 0, 0), V3(-1, 0, 0), V3(0, 0, 1), V3(0, 0, -1) }
local function firm(list: { any }, p: Vector3, y: number): boolean
	for _, d in ROUND do
		local at = Fall.under(list, p + d * Fall.EDGE)
		if not at or math.abs(at - y) > 2.6 then
			return false
		end
	end
	return true
end

function Fall.install(X: any): any
	local F: any = {}
	-- kept still while the floor under them is sent
	function F.hold(player: Player, ch: any, seconds: number?)
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		pcall(function()
			root.Anchored = true
		end)
		task.delay(seconds or Fall.HOLD, function()
			pcall(function()
				root.Anchored = false
				if player.Parent and player.Character == ch then
					root:SetNetworkOwner(player)
				end
			end)
		end)
	end
	local function put(model: any, root: any, to: Vector3)
		local cf = CFrame.new(to + V3(0, 3.5, 0))
		pcall(function()
			model:PivotTo(cf)
		end)
		pcall(function()
			root.CFrame = cf
			root.AssemblyLinearVelocity = Vector3.zero
		end)
	end
	-- where someone goes back to: their last firm ground, else the way in of the room they are at
	local function backFor(inst: any, who: any, p: Vector3?): Vector3
		local at = inst.safe and inst.safe[who]
		if inst.backAt and (p or at) then
			return inst.backAt(p or at, at)
		end
		if at then
			return at
		end
		local room = inst.rooms[math.clamp(inst.at or 1, 1, #inst.rooms)]
		local L = room.layout
		if (inst.at or 1) == 1 and inst.layout.entry then
			local e = inst.layout.entry.Position
			return V3(e.X, L.floorY, e.Z)
		end
		local near = L.near or L.center
		local to = V3(L.center.X - near.X, 0, L.center.Z - near.Z)
		return V3(near.X, L.floorY, near.Z) + (if to.Magnitude > 1 then to.Unit * 10 else V3(0, 0, 0))
	end
	-- is this body in the ground's care? true: it fell, and `to` is where it goes
	local function look(inst: any, who: any, p: Vector3, list: { any }): (boolean, Vector3?)
		local y = Fall.under(list, p)
		if y then
			if p.Y - y <= 6 and firm(list, p, y) and (not inst.firmAt or inst.firmAt(p)) then
				inst.safe[who] = V3(p.X, y, p.Z)
			end
			return false
		end
		local back = backFor(inst, who, p)
		-- (in open country the last safe place may be far up or down the hill: the ground right here counts)
		local here = (list :: any).open and (list :: any).open(p)
		if p.Y > (here or back.Y) - Fall.DEEP then
			return false -- (in the air over a gap: still a jump)
		end
		return true, back
	end

	-- one fall: put on `to`, a little Health gone (never the last of it), and told
	function F.back(inst: any, player: Player, to: Vector3, free: boolean?, line: string?)
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		put(ch, root, to)
		local h = ch:FindFirstChildOfClass("Humanoid")
		if h and not free and h.Health > 0 then
			h.Health = math.max(math.min(h.Health, 1), h.Health - h.MaxHealth * Fall.COST)
		end
		inst.falls = (inst.falls or 0) + 1
		-- (never "fell": that is the end of a life, and everybody here got its black screen for a slip)
		X.fx(inst, "drop", { what = "back", player = player.UserId, at = { to.X, to.Y, to.Z } })
		if line then
			X.say(player, line)
		end
		X.tell(inst)
	end

	function F.step(inst: any, now: number)
		inst.safe = inst.safe or {}
		local list = Fall.ground(inst)
		if #list == 0 and not (list :: any).open then
			return
		end
		for _, player in X.standing(inst) do
			local ch = player.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if not root then
				continue
			end
			local fell, back = look(inst, player, root.Position, list)
			if fell and back then
				inst.fellAt = inst.fellAt or {}
				local again = inst.fellAt[player] and now - inst.fellAt[player] < 6
				local free = again or now - (inst.startedAt or now) < Fall.FREE
				inst.fellAt[player] = now
				if again or free then
					X.stream(player, back)
					F.hold(player, ch, if again then 3 else nil)
				end
				F.back(inst, player, back, free, if again then nil elseif free then "The Gate was still opening under you. You're back on solid ground." else "You fell. You're back where you last stood, a little bruised.")
			end
		end
		for _, m in X.bodies(inst) do
			local root = m.model and m.model.PrimaryPart
			if root and root.Parent then
				local fell, back = look(inst, m.model, root.Position, list)
				if fell and back then
					local to = if inst.safe[m.model] then back else (m.home or back)
					put(m.model, root, to)
					if m.over then
						m.over(to) -- (knocked over the edge of a drop: DungeonDrops)
					end
				end
			elseif m.gone and m.model then
				m.gone() -- (its body is lost to the void: it doesn't hold the hall)
			end
		end
	end
	return F
end
return Fall
