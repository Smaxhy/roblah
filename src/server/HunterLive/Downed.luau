--!nocheck
--[[
	DOWN, AND HELPED UP (BitLeveling, server). One place for everybody who goes down: players and NPC Hunters, in
	a Gate and out of it. It says where a body lies and until when it can be helped, and who is helping. What it
	costs when nobody comes stays with whoever sent them here (Dungeon, Allies, the city).

		Downed.struck(model, from?, share?)     a blow lands: remembered, for the way they are thrown
		Downed.lay(model)                       they go limp where they are, thrown by the last blow (client/Ragdoll)
		Downed.raise(model)                     an NPC gets up again
		Downed.again(player)                    a player's next body gets up from where this one lies (before it is made)
		Downed.born(player, model)              ...and that is it (HunterLive spawnCharacter, before it is in the world)
		Downed.whereOf(player) -> CFrame?       where their body lies
		Downed.rising(model) -> bool            still getting up: nobody strikes them
		Downed.offer(o) -> Part                 the mark over them: the ring, the seconds, the button to hold
			o: { key, model?, at, parent, name, who? (a player's UserId), total, hold, dungeon?, can?(helper) -> bool, done(helper) }
		Downed.drop(key)                        no more help for this one (up, gone, over)
		Downed.helps(key, name, seconds)        an NPC Hunter kneels beside them: its ring fills too
		Downed.step(now)                        a blow on whoever helps breaks it off
		Downed.clear(model)                     up at once, without getting up (carried off by paramedics)

	OUT OF A GATE (the street, an island, an event) a player lies down first too, and what happened before happens
	when nobody comes in time:
		Downed.outside(o)     o: { noGive? (no button to skip it: an event's own clock has them), player, name, model, parent, cost, total?, hope() -> bool (is anybody near who could
		                      come), up(where: CFrame, share) -> bool, rest() (nobody came), gone() (they left: only
		                      the books) }
		Downed.helped(player, byName, helper?, share?) -> bool     somebody did
		Downed.settle(player, how)                "time", "giveUp" (the button on their plate) or "gone"
		Downed.near(pos, radius) -> { { player, at } }     for the NPC Hunters

	A body that lies is anchored, touches nothing and has no Health to lose: it can't be hit, pushed or dropped off
	a ledge. Nobody's Humanoid is ever put in a Ragdoll or FallingDown state (Hunter/Steady).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Limp: any = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Limp"))

local Downed = {}
Downed.THROW = { 1.6, 6 } -- studs, by how much of their Health the blow took
Downed.REACH = 13 -- studs: how near whoever helps has to be
Downed.TAG = "DownMark"
Downed.OUT = 30 -- seconds out of a Gate
Downed.ALONE = 3 -- and when nobody is near who could come
Downed.HOLD = 3
Downed.SHARE = 0.35 -- of their Health
Downed.event = nil :: any -- (the RemoteEvent to the clients: HunterLive sets it)

local V3 = Vector3.new
local hits: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
local marks: { [any]: any } = {} -- [a player, or an NPC's record] = its mark
local due: { [any]: any } = {} -- [player] = their next body gets up from where this one lies
local out: { [any]: any } = {} -- [player] = who lies somewhere that is no Gate
Downed.out = out
Downed.marks = marks

local function clock(): number
	return Workspace:GetServerTimeNow()
end
local function flat(v: Vector3): Vector3
	return V3(v.X, 0, v.Z)
end
local function rootOf(model: any): BasePart?
	return model and (model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart) or nil
end
local function send(player: any, d: any)
	if Downed.event and player then
		pcall(function()
			Downed.event:FireClient(player, d)
		end)
	end
end

function Downed.struck(model: any, from: Vector3?, share: number?)
	if model then
		hits[model] = { at = os.clock(), from = from, share = share or 0.2 }
	end
end

-- the ground under a place: its height, nil where there is none
local function ground(at: Vector3, deep: number): number?
	local ok, hit = pcall(Limp.ray, at, V3(0, -deep, 0))
	return if ok and hit then hit.Y else nil
end
-- where a body that is thrown that way comes to lie: never through a wall, never over an edge
function Downed.landing(from: Vector3, push: Vector3, far: number): Vector3
	local here = ground(from + V3(0, 0.5, 0), 200)
	local floor = here or (from.Y - Limp.HIGH)
	local way = flat(push)
	if way.Magnitude > 0.05 and here then
		way = way.Unit
		local ok, wall = pcall(Limp.ray, V3(from.X, floor + 1.4, from.Z), way * (far + 1.8))
		if ok and wall then
			far = math.min(far, flat(wall - from).Magnitude - 1.8)
		end
		while far > 0.4 do
			local to = from + way * far
			local y = ground(V3(to.X, floor + 2.6, to.Z), 4.2)
			-- (and there is floor past them too: nobody lies half over the edge)
			local past = ground(V3(to.X, floor + 2.6, to.Z) + way * 1.4, 4.2)
			if y and past and math.abs(y - floor) < 1.6 then
				return V3(to.X, y + Limp.HIGH, to.Z)
			end
			far -= 1
		end
	end
	return V3(from.X, floor + Limp.HIGH, from.Z)
end

-- (what they bump into and what bumps into them: off while they lie, back as it was after)
local function solid(model: any, on: boolean)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			if on then
				if p:GetAttribute("WasSolid") then
					p.CanCollide = true
					p:SetAttribute("WasSolid", nil)
				end
			elseif p.CanCollide then
				p:SetAttribute("WasSolid", true)
				p.CanCollide = false
			end
		end
	end
end

function Downed.ready(hum: any)
	pcall(function()
		hum.BreakJointsOnDeath = false -- (it goes limp, it doesn't come apart)
	end)
end

function Downed.lay(model: any, who: number?): CFrame?
	local root = rootOf(model)
	if not root then
		return nil
	end
	if model:GetAttribute("Down") then
		return root.CFrame
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		Downed.ready(hum)
	end
	local from = root.CFrame.Position
	local hit = hits[model]
	hits[model] = nil
	local push, far = Vector3.zero, Downed.THROW[1]
	if hit and os.clock() - hit.at < 3 and typeof(hit.from) == "Vector3" then
		local way = flat(from - hit.from)
		if way.Magnitude > 0.1 then
			local hard = math.clamp((hit.share - 0.08) / 0.4, 0, 1)
			push = way.Unit * (9 + 15 * hard) + V3(0, 3 + 6 * hard, 0)
			far = Downed.THROW[1] + (Downed.THROW[2] - Downed.THROW[1]) * hard
		end
	end
	local to = Downed.landing(from, push, far)
	local right = flat(root.CFrame.RightVector)
	right = if right.Magnitude > 0.05 then right.Unit else V3(1, 0, 0)
	root.Anchored = true
	pcall(function()
		root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	end)
	root.CFrame = CFrame.fromMatrix(to, right, V3(0, 1, 0))
	solid(model, false)
	-- (out of the sky: they come down from no higher than a fall takes)
	model:SetAttribute("DownFrom", V3(from.X, math.min(from.Y, to.Y + 45), from.Z))
	model:SetAttribute("DownPush", push)
	model:SetAttribute("DownAt", clock())
	model:SetAttribute("DownWho", who)
	model:SetAttribute("RiseAt", nil)
	model:SetAttribute("Doing", nil)
	model:SetAttribute("Down", true)
	return root.CFrame
end

local function stand(model: any, after: (() -> ())?)
	local at = clock()
	model:SetAttribute("RiseAt", at)
	model:SetAttribute("Down", nil)
	task.delay(Limp.RISE, function()
		local ok, up = pcall(function()
			return model:GetAttribute("RiseAt") == at and not model:GetAttribute("Down")
		end)
		if not ok or not up then
			return -- (down again already, or gone with the place)
		end
		model:SetAttribute("RiseAt", nil)
		local root = rootOf(model)
		if root and model.Parent then
			root.Anchored = false
			if after then
				after()
			end
		end
	end)
end
function Downed.raise(model: any): boolean
	if not model or not model:GetAttribute("Down") then
		return false
	end
	solid(model, true)
	stand(model)
	return true
end
function Downed.clear(model: any)
	if model:GetAttribute("Down") == nil and model:GetAttribute("RiseAt") == nil then
		return
	end
	solid(model, true)
	model:SetAttribute("RiseAt", nil)
	model:SetAttribute("Down", nil)
	local root = rootOf(model)
	if root then
		root.Anchored = false
	end
end
function Downed.rising(model: any): boolean
	return model ~= nil and model:GetAttribute("RiseAt") ~= nil
end

function Downed.whereOf(player: any): CFrame?
	local ch = player.Character
	local root = ch and ch:GetAttribute("Down") and rootOf(ch)
	return if root then root.CFrame else nil
end
function Downed.again(player: any)
	due[player] = true
end
function Downed.born(player: any, model: any)
	if not due[player] then
		return
	end
	due[player] = nil
	local root = rootOf(model)
	if not root then
		return
	end
	root.Anchored = true
	model:SetAttribute("DownWho", player.UserId)
	stand(model, function()
		pcall(function()
			root:SetNetworkOwner(player)
		end)
	end)
end

-- ── the mark over them ──
local function humOf(player: any): any
	local ch = player and player.Character
	return ch and ch:FindFirstChildOfClass("Humanoid"), ch
end
-- the first of them that is at it is the one the ring shows
local function show(m: any)
	local best, who = nil, nil
	for h, rec in m.helpers do
		if not best or rec.at < best.at then
			best, who = rec, h
		end
	end
	local npc = m.npc
	if not best and npc and os.clock() < npc.untilT then
		best, who = npc, nil
	end
	local p = m.part
	p:SetAttribute("Helper", if best then best.name else nil)
	p:SetAttribute("HelperId", if who then who.UserId else nil)
	p:SetAttribute("HelpFor", if best then best.hold or m.hold else nil)
	p:SetAttribute("HelpAt", if best then best.stamp else nil)
end
local function leave(m: any, helper: any, broke: boolean?)
	local rec = m.helpers[helper]
	if not rec then
		return
	end
	m.helpers[helper] = nil
	local _, ch = humOf(helper)
	if ch and ch:GetAttribute("Doing") == "help" then
		ch:SetAttribute("Doing", nil)
	end
	if m.part.Parent then
		show(m)
	end
	if m.player then
		send(m.player, { fx = "helping" })
	end
	if broke then
		send(helper, { fx = "helpBroken", name = m.name })
	end
end

function Downed.offer(o: any): any
	Downed.drop(o.key)
	local p = Instance.new("Part")
	p.Name = "HelpUp"
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Size = V3(1, 1, 1)
	p.Transparency = 1 -- (what is seen of it is drawn by each client: client/DownRings)
	p.CFrame = CFrame.new(o.at)
	p:SetAttribute("Downed", o.who)
	p:SetAttribute("Dungeon", o.dungeon)
	p:SetAttribute("Who", o.name)
	p:SetAttribute("Total", o.total)
	p:SetAttribute("Folk", o.folk) -- (one of many in the street: its ring is seen from nearer by)
	p:SetAttribute("Until", clock() + (o.left or o.total))
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Help up"
	pp.ObjectText = o.name
	pp.HoldDuration = o.hold
	pp.MaxActivationDistance = 10
	pp.RequiresLineOfSight = false
	pp.Parent = p
	pcall(function()
		p:AddTag(Downed.TAG)
	end)
	local m = { key = o.key, part = p, prompt = pp, name = o.name, player = o.player, model = o.model, hold = o.hold, helpers = {}, can = o.can, done = o.done, late = o.late, untilT = os.clock() + (o.left or o.total) }
	marks[o.key] = m
	p.Parent = o.parent
	local function may(helper: any): boolean
		local hum, ch = humOf(helper)
		local root = rootOf(ch)
		return marks[o.key] == m and helper ~= o.player and hum ~= nil and hum.Health > 0 and root ~= nil and not ch:GetAttribute("Down")
			and (root.CFrame.Position - o.at).Magnitude <= Downed.REACH and (o.can == nil or o.can(helper) == true)
	end
	pp.PromptButtonHoldBegan:Connect(function(helper: any)
		if not may(helper) then
			return
		end
		local hum, ch = humOf(helper)
		local name = helper.DisplayName
		m.helpers[helper] = { at = os.clock(), stamp = clock(), hp = hum.Health, name = name }
		ch:SetAttribute("DoingAt", clock())
		ch:SetAttribute("Doing", "help")
		show(m)
		-- (whoever is down sees that somebody is at it: "Kai is helping you up")
		if m.player then
			send(m.player, { fx = "helping", by = name, hold = m.hold })
		end
	end)
	pp.PromptButtonHoldEnded:Connect(function(helper: any)
		-- (the engine says this just before it says that the button was held long enough)
		local rec = m.helpers[helper]
		if rec and os.clock() - rec.at >= m.hold * 0.85 then
			rec.full = true
			task.delay(0.5, leave, m, helper)
		else
			leave(m, helper)
		end
	end)
	pp.Triggered:Connect(function(helper: any)
		local rec = m.helpers[helper]
		-- (held for as long as it takes, by this clock, and not broken off)
		if not rec or os.clock() - rec.at < m.hold * 0.85 or not may(helper) then
			return
		end
		leave(m, helper)
		o.done(helper)
	end)
	return p
end

function Downed.drop(key: any)
	local m = marks[key]
	if not m then
		return
	end
	marks[key] = nil
	for h in table.clone(m.helpers) do
		leave(m, h)
	end
	pcall(function()
		m.part:Destroy()
	end)
end

function Downed.helps(key: any, name: string?, seconds: number?)
	local m = marks[key]
	if not m then
		return
	end
	m.npc = if name then { at = os.clock(), stamp = clock(), name = name, hold = seconds, untilT = os.clock() + (seconds or 3) + 0.3 } else nil
	show(m)
	if m.player then
		send(m.player, { fx = "helping", by = name, hold = seconds })
	end
end

function Downed.step(now: number)
	for key, m in marks do
		-- (their body is gone, or up by some other way)
		if m.model and (not m.model.Parent or not m.model:GetAttribute("Down")) then
			Downed.drop(key)
			continue
		end
		if m.late and now >= m.untilT then
			Downed.drop(key)
			m.late()
			continue
		end
		for helper, rec in m.helpers do
			local hum, ch = humOf(helper)
			local root = rootOf(ch)
			if not hum or hum.Health <= 0 or not root or (root.CFrame.Position - m.part.CFrame.Position).Magnitude > Downed.REACH then
				leave(m, helper)
			elseif hum.Health < rec.hp - math.max(0.5, hum.MaxHealth * 0.004) then
				leave(m, helper, true) -- (a blow breaks it off)
			else
				rec.hp = hum.Health
			end
		end
		if m.npc and now > m.npc.untilT then
			m.npc = nil
			show(m)
		end
	end
	for player, o in out do
		if player.Character ~= o.model or not player.Parent then
			-- (something else put them on their feet, or took them away)
			out[player] = nil
			Downed.drop(player)
			send(player, { fx = "lying" })
		elseif now >= o.untilT then
			Downed.settle(player, "time")
		elseif marks[player] and now >= o.lookAt then
			o.lookAt = now + 1
			-- (whoever could have come is gone: no waiting around for nobody)
			if not marks[player].npc and next(marks[player].helpers) == nil and not o.hope() then
				o.untilT = math.min(o.untilT, now + Downed.ALONE)
				Downed.drop(player)
				send(player, { fx = "lying", left = o.untilT - now, total = Downed.ALONE, cost = o.cost })
			end
		end
	end
end

-- ── out of a Gate ──
function Downed.outside(o: any): boolean
	local player = o.player
	local where = Downed.whereOf(player)
	if not where or out[player] then
		return false
	end
	local now = os.clock()
	local hope = o.hope() == true
	local total = if hope then o.total or Downed.OUT else (if o.total then math.min(o.total, Downed.ALONE) else Downed.ALONE)
	o.untilT, o.lookAt = now + total, now + 1
	out[player] = o
	if hope then
		Downed.offer({
			key = player, player = player, who = player.UserId, name = o.name, parent = o.parent,
			at = where.Position - V3(0, 2.8, 0), total = total, hold = Downed.HOLD,
			can = function(helper: any): boolean
				return out[player] == o and (o.can == nil or o.can(helper) == true)
			end,
			done = function(helper: any)
				Downed.helped(player, helper.DisplayName, helper)
			end,
		})
	end
	send(player, { fx = "lying", left = total, total = total, hope = hope or nil, cost = o.cost, noGive = o.noGive or nil })
	return true
end
function Downed.helped(player: any, byName: string?, helper: any?, share: number?): boolean
	local o = out[player]
	local where = Downed.whereOf(player)
	if not o or not where then
		return false
	end
	out[player] = nil
	Downed.again(player)
	local ok, up = pcall(o.up, where, math.max(Downed.SHARE, share or 0))
	if not ok or not up then
		due[player] = nil
		if not ok then
			warn("[Downed] getting up: " .. tostring(up))
		end
		if player.Character == o.model then
			out[player] = o -- (as it was: still time)
		end
		return false
	end
	Downed.drop(player)
	send(player, { fx = "lying" })
	send(player, { fx = "revived", player = player.UserId, byName = byName })
	if helper then
		send(helper, { fx = "revived", by = helper.UserId, name = o.name })
	end
	if o.thanks then
		pcall(o.thanks, helper, byName)
	end
	return true
end
function Downed.settle(player: any, how: string): boolean
	local o = out[player]
	if not o then
		return false
	end
	out[player] = nil
	Downed.drop(player)
	send(player, { fx = "lying" })
	local ok, err = pcall(if how == "gone" then o.gone else o.rest)
	if not ok then
		warn("[Downed] nobody came: " .. tostring(err))
	end
	return true
end
function Downed.near(pos: Vector3, radius: number): { any }
	local list = {}
	for player in out do
		local m = marks[player]
		if m and (m.part.CFrame.Position - pos).Magnitude <= radius then
			table.insert(list, { player = player, at = m.part.CFrame.Position })
		end
	end
	return list
end

return Downed
