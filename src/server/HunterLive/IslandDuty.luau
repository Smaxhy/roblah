--[[
	HARBOUR DUTY (BitLeveling, server; beside IslandArcs). An island takes S-ranks; everybody else
	(and whoever went down out there) can work the ferry harbour while the operation runs:

	  the wounded   come off the boats onto the landing: carry one to the ambulance at the gate
	  the stores    lie by the parcels: carry one to the transport at the deck's edge
	  strays        follow the boats in now and then: a few, of the rank of whoever is there

	Every `per` loads (Games/BitLeveling/IslandArcs.DUTY) the crew out there gets one more return,
	one for all of them. A hand is paid once for each arc on each record: money and XP by how much
	they carried, and a little of the island's own material.

		D = IslandDuty.install(L, tools, R, H)
			D.open(run)   D.step(now)   D.close(run, outcome?)   D.view(player, v) -> bool
			D.use(player, thing) -> bool      D.hands[userId] = { player, loads }
]]

local Duty = {}

local V = Vector3.new

function Duty.install(L: any, tools: any, R: any, H: any): any
	local Kit, E = tools.Kit, tools.E
	local S, Npcs = L.S, L.Npcs
	local Data = R.data
	local CFG = Data.DUTY
	local Events = require(script.Parent:WaitForChild("Events"))
	local D: any = { hands = {}, carry = {}, things = {}, strays = {}, total = 0, run = nil }

	local AT = { wounded = V(-14, 1.4, 50), ambulance = V(30, 1.6, 26), stores = V(-14, 1.6, 20), boat = V(17, 1.6, 51) }
	local TO = { wounded = "ambulance", stores = "boat" }

	local function setDown(player: any)
		local c = D.carry[player]
		D.carry[player] = nil
		if c then
			pcall(function()
				c.part:Destroy()
			end)
			pcall(function()
				player.Character:SetAttribute("Carrying", nil)
			end)
		end
	end
	local function lift(player: any, what: string)
		local c: any = { what = what, at = os.clock() }
		D.carry[player] = c
		pcall(function()
			local ch = player.Character
			local host = ch:FindFirstChild("Torso") or ch:FindFirstChild("HumanoidRootPart")
			local function piece(size: Vector3, at: CFrame, color: Color3, into: any): any
				local p = Instance.new("Part")
				p.Name = "Carried"
				p.Size, p.Color, p.Material = size, color, Enum.Material.SmoothPlastic
				p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
				p.CFrame = host.CFrame * at
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1, w.Parent = host, p, p
				p.Parent = into
				return p
			end
			if what == "wounded" then
				c.part = piece(V(6, 0.3, 2.4), CFrame.new(0, 0.2, -2.2), Color3.fromRGB(232, 236, 230), ch)
				piece(V(4.4, 0.8, 1.8), CFrame.new(0.6, 0.7, -2.2), Color3.fromRGB(232, 120, 70), c.part)
				piece(V(1.1, 1.1, 1.1), CFrame.new(-2.2, 0.8, -2.2), Color3.fromRGB(224, 178, 142), c.part)
			else
				c.part = piece(V(2.8, 2.2, 2.2), CFrame.new(0, 0.2, -1.9), Color3.fromRGB(150, 112, 72), ch)
				piece(V(2.9, 0.4, 2.3), CFrame.new(0, 0.4, -1.9), Color3.fromRGB(120, 210, 200), c.part)
			end
			ch:SetAttribute("Carrying", what)
		end)
	end
	local function hand(player: any): any
		local h = D.hands[player.UserId]
		if not h then
			h = { loads = 0 }
			D.hands[player.UserId] = h
		end
		h.player = player
		return h
	end
	local function load(player: any)
		local run = D.run
		local h = hand(player)
		h.loads += 1
		D.total += 1
		-- (more hands, more loads for each return: it is a day's work whoever comes)
		local n = 0
		for _ in D.hands do
			n += 1
		end
		D.since = (D.since or 0) + 1
		if D.since >= CFG.per + 2 * math.floor(n / 4) and (D.sent or 0) < CFG.most then
			D.since = 0
			D.sent = (D.sent or 0) + 1
			run.supplied += 1
			run.ops.say("The harbour sent more medics: the crew can lose one more of you and get them back.", "good")
			for _, other in D.hands do
				if other.player.Parent then
					Kit.notice(L, other.player, { key = "duty", level = "small", title = "IT GOT THERE", text = "Your loads gave the crew on " .. run.def.name .. " one more return.", tone = "good" })
				end
			end
		end
	end
	local function thing(name: string, at: Vector3, verb: string, object: string, on: (any) -> boolean): any
		local p = Instance.new("Part")
		p.Name = "Duty_" .. name
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.Size, p.Color, p.Material, p.Transparency = V(3, 0.3, 3), Color3.fromRGB(255, 206, 120), Enum.Material.Neon, 0.35
		p.CFrame = CFrame.new(H.world(at.X, 0.2, at.Z))
		p.Parent = H.root
		local pp = Instance.new("ProximityPrompt")
		pp.ActionText, pp.ObjectText, pp.HoldDuration, pp.MaxActivationDistance, pp.RequiresLineOfSight = verb, object, 1, 10, false
		pp.Parent = p
		local t = { part = p, prompt = pp, at = H.world(at.X, at.Y, at.Z), name = name, on = on }
		pcall(function()
			pp.Triggered:Connect(function(who)
				D.use(who, t)
			end)
		end)
		D.things[name] = t
		return t
	end
	function D.use(player: any, t: any): boolean
		local run = D.run
		local root = Kit.rootOf(player)
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not run or run.over or not L.walking[player] or not root or not h or h.Health <= 0 or (root.Position - t.at).Magnitude > 16 then
			return false
		end
		return t.on(player)
	end
	function D.open(run: any)
		D.close(D.run, nil)
		D.run, D.hands, D.total, D.since, D.sent = run, {}, 0, 0, 0
		D.nextStray = os.clock() + CFG.strays
		for _, what in { "wounded", "stores" } do
			local to = TO[what]
			thing(what, AT[what], if what == "wounded" then "Lift the stretcher" else "Lift a crate", if what == "wounded" then "Wounded Hunter" else "Stores for the crew", function(player)
				if D.carry[player] then
					return false
				end
				lift(player, what)
				return true
			end)
			thing(to, AT[to], if to == "boat" then "Load it" else "Hand them over", if to == "boat" then "Transport" else "Ambulance", function(player)
				local c = D.carry[player]
				if not c or c.what ~= what or os.clock() - c.at < 2.5 then
					return false
				end
				setDown(player)
				load(player)
				return true
			end)
		end
	end
	local function handsNear(): { any }
		local out = {}
		for _, p in E.cityPlayers() do
			local r = Kit.rootOf(p)
			if r and Kit.flat(r.Position, H.places.Ferry) < 70 then
				table.insert(out, p)
			end
		end
		return out
	end
	function D.step(now: number)
		if not D.run then
			return
		end
		for p in D.carry do
			local r = p.Parent and Kit.rootOf(p)
			if not r or Kit.flat(r.Position, H.places.Ferry) > 110 then
				setDown(p)
			end
		end
		for i = #D.strays, 1, -1 do
			local m = D.strays[i]
			if Kit.gone(m.model) or m.hum.Health <= 0 then
				table.remove(D.strays, i)
			end
		end
		if now >= D.nextStray then
			D.nextStray = now + CFG.strays
			local here = handsNear()
			if #here > 0 and #D.strays == 0 then
				local least = 6
				for _, p in here do
					least = math.min(least, math.max(1, E.rankOfPlayer(p)))
				end
				for k = 1, math.min(4, 1 + #here) do
					local kind = D.run.def.swarm[k % #D.run.def.swarm + 1]
					local ok, m = pcall(Npcs.spawnMonster, least, H.world((k - 2.5) * 12, 2.5, 48), E.ownIncident(), kind, true)
					if ok and m then
						tools.scaleTo(m, least)
						m.home = m.model.PrimaryPart and m.model.PrimaryPart.Position or H.places.Ferry
						m.only = function(what: string, who: any): boolean
							local r = what == "player" and Kit.rootOf(who)
							return r and Kit.flat(r.Position, H.places.Ferry) < 80 or false
						end
						table.insert(D.strays, m)
					end
				end
			end
		end
	end
	-- what a hand sees on the event's card, at the harbour
	function D.view(player: any, v: any): boolean
		local run = D.run
		local r = run and not run.over and Kit.rootOf(player)
		if not r or Kit.flat(r.Position, H.places.Ferry) > 110 then
			return false
		end
		local c = D.carry[player]
		local h = D.hands[player.UserId]
		v.canJoin = R.sails(player) and not run.out[player.UserId] and (R.can(run.arc)) or nil
		v.at = nil
		v.objective = if c then (if c.what == "wounded" then "Carry the stretcher to the ambulance." else "Carry the crate to the transport.") else "Carry the wounded to the ambulance and the stores to the boat."
		v.progress = { have = D.since or 0, need = CFG.per, label = string.format("Loads to the next return (yours: %d)", h and h.loads or 0) }
		local marks, names = {}, {}
		for name in if c then { [TO[c.what]] = true } else { wounded = true, stores = true } do
			table.insert(marks, Kit.v3t(D.things[name].at))
			table.insert(names, D.things[name].prompt.ObjectText)
		end
		v.marks, v.markNames = marks, names
		return true
	end
	function D.close(run: any, outcome: string?)
		if not run or D.run ~= run then
			return
		end
		D.run = nil
		for p in D.carry do
			setDown(p)
		end
		for _, t in D.things do
			pcall(function()
				t.part:Destroy()
			end)
		end
		D.things = {}
		for _, m in D.strays do
			pcall(Npcs.removeMonster, m)
		end
		D.strays = {}
		if not outcome or outcome == "over" then
			return
		end
		for _, h in D.hands do
			local p = h.player
			local session = p.Parent and S.sessions[p]
			local life = session and L.lifeOf(session)
			local data = session and session.profile and session.profile.Data
			if not life or not data or h.loads < CFG.least then
				continue
			end
			data.islandPaid = type(data.islandPaid) == "table" and data.islandPaid or {}
			local key = "duty_" .. run.arc
			if (tonumber(data.islandPaid[key]) or -1) >= run.t0 then
				continue
			end
			data.islandPaid[key] = run.t0
			local own = math.clamp(math.max(1, E.rankOfPlayer(p)), 1, 6)
			-- (in full once a day for each island: Hunter/Drops ISLAND)
			local full = run.ops.full(p, "duty", true)
			local share = math.min(1, h.loads / CFG.full) * (if full then 1 else Data.LOOT.again)
			local R2 = Data.REWARD[run.arc]
			if full then
				run.ops.material(life, CFG.material)
			end
			local money = math.max(1, math.floor(Events.REWARD.money[own] * R2.money * CFG.money * share + 0.5))
			E.give(p, session, {
				xp = math.floor(R2.xp[own] * CFG.xp * share + 0.5), money = money, shards = 0, why = "event", stats = {},
				log = string.format("You worked the harbour while the relief force was on %s: %d loads.", run.def.name, h.loads),
				toast = string.format("HARBOUR DUTY  •  %d loads: %s%s.", h.loads, Kit.cash(S, money), if full then " and " .. run.ops.materialWords(CFG.material) else ""),
			})
		end
	end
	pcall(function()
		game:GetService("Players").PlayerRemoving:Connect(function(p)
			setDown(p)
		end)
	end)
	return D
end

return Duty
