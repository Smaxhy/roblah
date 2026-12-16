--[[
	SHARED TOOLS for the Hunter-work modules of the walked city (server): Hunts (Red Gates and
	the Big Hunt), WorldTravel, Missions and Arcs (Saltwind Island, the Old Crowns, world bosses).

		Kit.data()                       Games/BitLeveling/HunterWork (the numbers and words)
		Kit.cash(S, n)                   "12 million won"
		Kit.rootOf(player), Kit.flat(a, b), Kit.v3t(v), Kit.gone(inst)
		Kit.board(parent, spec)          a standing board with a prompt: { name, at, text, color,
		                                 action, object, hold, onUse(player) } -> part, prompt
		Kit.grant(L, player, result, toast)   a result on the life (money, loot, a log line), told
		Kit.topLoot(L, ranked, table, rank, what)   the best three: a weapon and a bonus each
		Kit.kindsOf(Monsters, family, rank)   the family's kinds at or under a rank (the nearest if none)
		Kit.leader(Monsters, family, rank)    its strongest kind at or under the rank
		Kit.boss(L, ev, kind, at, o)     a boss for an event: { hp, dmg, scale, name, title, take }
		                                 take(m, life) -> share of a blow that lands (a raid boss)
		Kit.schedule(first, every, rng)  the next time something recurring should start
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = {}

local Work: any = nil
function Kit.data(): any
	if not Work then
		Work = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("HunterWork"))
	end
	return Work
end

function Kit.cash(S: any, n: any): string
	local M = S and S.Engine and S.Engine.Money
	if M then
		return M.say(tonumber(n) or 0)
	end
	return tostring(n) .. " million won"
end

function Kit.rootOf(player: any): BasePart?
	local ch = player and player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function Kit.flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

function Kit.v3t(v: Vector3): { number }
	return { math.floor(v.X * 10 + 0.5) / 10, math.floor(v.Y * 10 + 0.5) / 10, math.floor(v.Z * 10 + 0.5) / 10 }
end

function Kit.gone(inst: any): boolean
	local ok, parent = pcall(function()
		return inst.Parent
	end)
	return not ok or parent == nil
end

-- a standing board with words on both faces and a prompt
function Kit.board(parent: Instance, spec: any): (BasePart, ProximityPrompt)
	local post = Instance.new("Part")
	post.Name = spec.name or "Board"
	post.Anchored = true
	post.CanCollide = false
	post.Size = spec.size or Vector3.new(6, 4, 0.5)
	post.Color = Color3.fromRGB(18, 22, 36)
	post.Material = Enum.Material.SmoothPlastic
	post.CFrame = if typeof(spec.at) == "CFrame" then spec.at else CFrame.new(spec.at)
	post.Parent = parent
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.CanvasSize = Vector2.new(300, 200)
		sg.LightInfluence = 0
		sg.Parent = post
		local t = Instance.new("TextLabel")
		t.Name = "Words"
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Font = Enum.Font.GothamBlack
		t.TextScaled = true
		t.TextColor3 = spec.color or Color3.fromRGB(255, 206, 110)
		t.Text = spec.text or ""
		t.Parent = sg
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BoardPrompt"
	prompt.ActionText = spec.action or "Read"
	prompt.ObjectText = spec.object or "The Association"
	prompt.HoldDuration = spec.hold or 0.2
	prompt.MaxActivationDistance = spec.reach or 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = post
	if spec.onUse then
		pcall(function()
			prompt.Triggered:Connect(function(player)
				pcall(spec.onUse, player)
			end)
		end)
	end
	return post, prompt
end

-- the words on a board (both faces)
function Kit.boardText(post: any, text: string)
	pcall(function()
		for _, d in post:GetDescendants() do
			if d:IsA("TextLabel") and d.Name == "Words" then
				d.Text = text
			end
		end
	end)
end

-- a result on the player's life (money, loot, a log line), and what they're told
function Kit.grant(L: any, player: any, result: any, toast: string?, extra: any?): boolean
	local S, sim = L.S, L.sim
	local session = S.sessions[player]
	local life = session and L.lifeOf(session)
	if not life then
		return false
	end
	local report = sim.newReport and sim.newReport() or { entries = {} }
	local ok = pcall(function()
		sim:applyResult(life, result, report)
	end)
	local res = if S.lifeResponse then S.lifeResponse(session, report) else {}
	if type(res) ~= "table" then
		res = {}
	end
	res.toast = toast
	for k, v in extra or {} do
		res[k] = v
	end
	pcall(S.pushTo, player, res)
	return ok
end

-- the best three of a ranking get a weapon and a bonus: ranked = { player, ... } best first;
-- table = W.*.topLoot; returns { [player] = line }
function Kit.topLoot(L: any, ranked: { any }, loot: { any }, rank: number, what: string): { [any]: string }
	local W = Kit.data()
	local out = {}
	for place, player in ranked do
		local t = loot[place]
		if not t then
			break
		end
		local own = 1
		local session = L.S.sessions[player]
		if session then
			own = math.clamp(math.max(1, L.rankOf(session)), 1, 6)
		end
		local money = math.max(1, math.floor(W.MISSION_PAY[own] * (t.money or 1) + 0.5))
		local lootRank = math.clamp(math.min(rank, own + 1) + (t.rankUp or 0), 1, 6)
		local line = string.format("#%d in %s: a %s-rank weapon (%d stars or more) and %s.", place, what, W.LETTERS[lootRank], t.minStars or 2, Kit.cash(L.S, money))
		local ok = Kit.grant(L, player, {
			money = money,
			loot = { rank = lootRank, chance = 1, minStars = t.minStars, shinyBoost = t.shinyBoost },
			log = string.format("You came #%d in %s. The Association gave you first pick of what was found: a weapon, and %s.", place, what, Kit.cash(L.S, money)),
		}, "TOP LOOT  •  " .. line)
		if ok then
			out[player] = line
			if t.title and session then
				pcall(function()
					local life = L.lifeOf(session)
					life.flags["title_" .. string.lower(t.title)] = true
				end)
				-- (and the real title, on the player's record: Hunter/Progression "queensbane",
				-- "crownbreaker")
				if L.progress and L.progress.count then
					pcall(L.progress.count, player, session, string.lower(t.title), 1)
				end
			end
		end
	end
	return out
end

function Kit.kindsOf(Monsters: any, family: string, rank: number): { string }
	local list, nearest, gap = {}, nil, math.huge
	for _, id in Monsters.FAMILIES[family] or {} do
		local d = Monsters.DEFS[id]
		if d then
			if d.rank <= rank and d.rank >= rank - 2 then
				table.insert(list, id)
			end
			if math.abs(d.rank - rank) < gap then
				nearest, gap = id, math.abs(d.rank - rank)
			end
		end
	end
	if #list == 0 and nearest then
		list = { nearest }
	end
	table.sort(list)
	return list
end

function Kit.leader(Monsters: any, family: string, rank: number): string?
	local best, score = nil, -math.huge
	for _, id in Monsters.FAMILIES[family] or {} do
		local d = Monsters.DEFS[id]
		if d then
			local s = -math.abs(d.rank - rank) * 10 + (if d.beh == "leader" then 5 else 0) + (d.size or 1)
			if s > score then
				best, score = id, s
			end
		end
	end
	return best
end

-- a boss for an event (an Events record: ev.monsters, ev.id). o: { hp, dmg, scale, name, title,
-- take = fn(m, life) -> share, rank }. Its Health is its kind's times o.hp.
function Kit.boss(L: any, E: any, ev: any, kind: string?, at: Vector3, o: any): any?
	local Npcs = L.Npcs
	local rank = math.clamp(o.rank or ev.rank or 1, 1, 6)
	local ok, m = pcall(Npcs.spawnMonster, rank, at, o.incident or E.ownIncident(), kind, true)
	if not ok or not m then
		return nil
	end
	E.trackMonster(ev, m)
	m.boss = true
	local hp = m.hum.MaxHealth * (o.hp or 8)
	m.hum.MaxHealth = hp
	m.hum.Health = hp
	m.def.dmg *= o.dmg or 1.4
	local scale = o.scale or 1.8
	local hip = m.hum.HipHeight
	local scaled = pcall(function()
		m.model:ScaleTo(scale)
	end)
	if scaled and math.abs(m.hum.HipHeight - hip) < 1e-3 then
		m.hum.HipHeight = hip * scale
	end
	m.baseHip = m.hum.HipHeight
	m.def.size = (m.def.size or 1) * scale
	m.def.reach = (m.def.reach or 6) * scale
	m.noCrystal = nil
	pcall(function()
		m.model:SetAttribute("Boss", true)
		m.model:SetAttribute("BossName", o.name or "The Boss")
		if o.title then
			m.model:SetAttribute("Title", o.title)
		end
		if o.take then
			m.model:SetAttribute("RaidBoss", true)
		end
		m.hum.DisplayName = o.name or "The Boss"
	end)
	if o.take then
		m.raidBoss = true
		m.guard = function(mm: any, amount: number, _crit: boolean?, life: any): (number, boolean?)
			local share = 1
			local okT, s = pcall(o.take, mm, life)
			if okT and type(s) == "number" then
				share = s
			end
			return amount * share, nil
		end
	end
	return m
end

-- when something recurring should next start
function Kit.schedule(now: number, every: { number }, rng: any): number
	return now + every[1] + rng:NextNumber() * (every[2] - every[1])
end

return Kit
