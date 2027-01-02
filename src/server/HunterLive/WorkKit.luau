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
		Kit.fit(L, m, o)                 its Health by how many start the fight (Scaling.OPEN)
		Kit.schedule(first, every, rng)  the next time something recurring should start
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = {}

local Work: any = nil
function Kit.data(): any
	if not Work then
		Work = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("HunterWork"))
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

-- WHERE SIGNS STAND (the owner: "FIX THE signs too, this is not appealing nor properly made"):
-- every sign and board the game's code puts in the street asks here first, so no two stand in
-- each other (the Big Hunt board and the rankings board used to share one spot, and a world
-- boss's marker could land inside either). A spot that is taken is moved along the wall (the
-- X axis: boards face the street along Z), left and right in turn, until it is clear.
Kit.spots = {} :: { any }
Kit.GAP = 1.5 -- studs between two signs
local function prune()
	for i = #Kit.spots, 1, -1 do
		local sp = Kit.spots[i]
		if sp.part ~= nil and Kit.gone(sp.part) then
			table.remove(Kit.spots, i)
		end
	end
end
function Kit.free(at: Vector3, width: number?): Vector3
	local w = width or 6
	prune()
	local function clear(p: Vector3): boolean
		for _, sp in Kit.spots do
			if math.abs(sp.at.Y - p.Y) < 10 and math.abs(sp.at.Z - p.Z) < 4 and math.abs(sp.at.X - p.X) < (sp.width + w) / 2 + Kit.GAP then
				return false
			end
		end
		return true
	end
	if clear(at) then
		return at
	end
	for k = 1, 24 do
		local step = math.ceil(k / 2) * (w / 2 + Kit.GAP + 1)
		local p = at + Vector3.new(if k % 2 == 1 then step else -step, 0, 0)
		if clear(p) then
			return p
		end
	end
	return at
end
-- a sign stands here now (its part, so a sign that is taken down gives the spot back)
function Kit.claim(at: Vector3, width: number?, part: any?)
	prune()
	table.insert(Kit.spots, { at = at, width = width or 6, part = part })
end

-- the words of a sign: ONE clear title line, and a smaller line under it (the text's first
-- line is the title; whatever follows is the line under)
local function titleAndSub(text: string?): (string, string)
	local t = tostring(text or "")
	local title, sub = string.match(t, "^([^\n]*)\n(.*)$")
	if not title then
		return t, ""
	end
	return title, (string.gsub(sub, "\n", "  ·  "))
end
Kit.titleAndSub = titleAndSub
local function setWords(post: any, text: string?)
	local title, sub = titleAndSub(text)
	for _, d in post:GetDescendants() do
		if d:IsA("TextLabel") then
			if d.Name == "Words" then
				-- (one line: the spaces in it don't break, so a title never stacks)
				d.Text = (string.gsub(title, " ", "\u{00A0}"))
				d.Size = if sub == "" then UDim2.fromScale(1, 1) else UDim2.fromScale(1, 0.56)
			elseif d.Name == "Sub" then
				d.Text = sub
				d.Visible = sub ~= ""
			end
		end
	end
end

-- a standing board with words on both faces and a prompt: a dark face with a bright edge, a
-- big title in the board's colour with a dark outline, a white line under it. spec.fixed keeps
-- it exactly where asked (a sign on an island's own pier); otherwise it is stood clear of the
-- signs already there (Kit.free)
function Kit.board(parent: Instance, spec: any): (BasePart, ProximityPrompt)
	local post = Instance.new("Part")
	post.Name = spec.name or "Board"
	post.Anchored = true
	post.CanCollide = false
	post.Size = spec.size or Vector3.new(6, 4, 0.5)
	post.Color = Color3.fromRGB(18, 22, 36)
	post.Material = Enum.Material.SmoothPlastic
	local cf = if typeof(spec.at) == "CFrame" then spec.at else CFrame.new(spec.at)
	if not spec.fixed then
		local p = Kit.free(cf.Position, post.Size.X)
		cf = cf.Rotation + p
	end
	post.CFrame = cf
	Kit.claim(cf.Position, post.Size.X, post)
	post.Parent = parent
	local accent = spec.color or Color3.fromRGB(255, 206, 110)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		-- (the same sharpness on a small sign and a big board: 50 pixels a stud)
		sg.CanvasSize = Vector2.new(math.floor(post.Size.X * 50), math.floor(post.Size.Y * 50))
		sg.LightInfluence = 0
		sg.Parent = post
		local back = Instance.new("Frame")
		back.Name = "Face"
		back.Size = UDim2.fromScale(1, 1)
		back.BackgroundColor3 = Color3.fromRGB(12, 15, 26)
		back.BorderSizePixel = 0
		back.Parent = sg
		local edge = Instance.new("UIStroke")
		edge.Color = accent
		edge.Thickness = 4
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Parent = back
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0.06, 0), UDim.new(0.06, 0)
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0.08, 0), UDim.new(0.08, 0)
		pad.Parent = back
		local t = Instance.new("TextLabel")
		t.Name = "Words"
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 0.56)
		t.Font = Enum.Font.GothamBlack
		t.TextScaled = true
		t.TextWrapped = true -- (Roblox only scales words that may wrap: without it a title came out tiny)
		t.TextColor3 = accent
		t.Parent = back
		local line = Instance.new("UIStroke")
		line.Color = Color3.fromRGB(0, 0, 0)
		line.Thickness = 2
		line.Parent = t
		local sub = Instance.new("TextLabel")
		sub.Name = "Sub"
		sub.BackgroundTransparency = 1
		sub.Position = UDim2.fromScale(0, 0.6)
		sub.Size = UDim2.fromScale(1, 0.4)
		sub.Font = Enum.Font.GothamBold
		sub.TextScaled = true
		sub.TextWrapped = true
		sub.TextColor3 = Color3.fromRGB(236, 240, 250)
		sub.Parent = back
	end
	setWords(post, spec.text)
	-- (legs: on two posts down into what it stands on, not hung in the air)
	if spec.legs then
		for _, s in { -1, 1 } do
			local leg = Instance.new("Part")
			leg.Name, leg.Anchored, leg.CanCollide = "BoardLeg", true, false
			leg.Size = Vector3.new(0.4, spec.legs + post.Size.Y, 0.4)
			leg.CFrame = cf * CFrame.new(s * (post.Size.X / 2 + 0.2), -spec.legs / 2, 0)
			leg.Color, leg.Material = Color3.fromRGB(104, 78, 54), Enum.Material.Wood
			leg.Parent = post
		end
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
	pcall(setWords, post, text)
end

-- ONE NOTICE FOR ONE HAPPENING (the client's queue: src/client/Notices). n = { key, level, title,
-- text, tone, ends }. level: "fight" (only about the fight they are in), "important", "small",
-- "news" (never on the screen). The same key replaces, it never stacks.
function Kit.notice(L: any, players: any, n: any)
	for _, p in if type(players) == "table" then players else { players } do
		pcall(L.S.pushTo, p, { notice = n })
	end
end

-- a result on the player's life (money, loot, a log line), and what they're told
-- opened = { title, what, rank }: it comes out of something, so one pop-up says what it was
-- (server/Opened) and `toast` stays unsaid. had: what they had, if some of it was given before this
function Kit.grant(L: any, player: any, result: any, toast: string?, extra: any?, opened: any?, had: any?): boolean
	local S, sim = L.S, L.sim
	local session = S.sessions[player]
	local life = session and L.lifeOf(session)
	if not life then
		return false
	end
	local report = sim.newReport and sim.newReport() or { entries = {} }
	local before = opened and S.opened and (had or S.opened.have(life))
	local ok = pcall(function()
		sim:applyResult(life, result, report)
	end)
	if before then
		opened.report = report
		S.opened.tell(player, life, before, opened)
		toast = nil
	end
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
		}, "TOP LOOT  •  " .. line, nil, { title = string.format("FIRST PICK  ·  #%d", place), what = "hoard", rank = lootRank })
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
	pcall(function()
		require(script.Parent:WaitForChild("Footing")).arm(m)
	end)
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

-- A CROWD'S BOSS: its Health by how many start the fight (Hunter/Scaling.OPEN): everyone who stands
-- there when it comes, and everyone who strikes it in its first Kit.GATHER seconds; each NPC squad is
-- half a Hunter, and one under its rank counts for what the rank is worth. After that it is fixed:
-- whoever comes, falls or leaves, nothing about it changes. What they wear and how strong they are is
-- never looked at. A quarter less of it, and of its blows, unless somebody who plays on Extreme started
-- it too (Scaling.EASE_CROWD). Call it last, once the boss stands at its rank.
-- o: { rank, near = { player }, extra = fn() -> number?, part, floor, times }
-- m.open: { rank, n, ease (Health and blows), untilAt }
Kit.GATHER = 40
function Kit.fit(L: any, m: any, o: any): any
	local Scaling = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Scaling")) :: any
	local rank = math.clamp(math.floor(o.rank or m.rank or 1), 1, 6)
	local most = Scaling.typicalUnit(rank)
	local HW = L.HW or (L.S and L.S.Engine and L.S.Engine.HunterWorld)
	local sim = L.sim or (L.S and L.S.sim)
	-- (friends on a server of their own, server/FriendServers: nobody else can come and help, so it
	-- is set for the two who are there, and grows with them)
	local own = L.S and L.S.FriendServers and L.S.FriendServers.own
	local least = o.floor or (if own then 2 else nil)
	local open: any = { rank = rank, n = 0, ease = Scaling.EASE_CROWD, untilAt = nil, nextAt = 0 }
	local there: { [any]: number } = {}
	local function came(life: any)
		if there[life] then
			return
		end
		local ok, r = pcall(HW.playerRank, sim, life)
		there[life] = math.min(1, Scaling.typicalUnit(math.clamp(if ok and type(r) == "number" then r else 1, 1, 6)) / most)
		local okD, d = pcall(function()
			return sim:difficultyDef(life)
		end)
		if okD and d and d.foe and d.foe.cunning then
			open.ease = 1
		end
	end
	for _, p in o.near or {} do
		local session = L.S and L.S.sessions[p]
		local life = session and L.lifeOf(session)
		if life then
			came(life)
		end
	end
	m.def = table.clone(m.def)
	local dmg = (m.def.dmg or 0) * Scaling.OPEN.dmg
	local function set()
		local ok, n = pcall(o.extra or function()
			return 0
		end)
		n = if ok and type(n) == "number" then n else 0
		for _, share in there do
			n += share
		end
		open.n = math.max(open.n, n)
		local left = m.hum.Health / math.max(1, m.hum.MaxHealth)
		m.hum.MaxHealth = math.floor(Scaling.openBoss(rank, open.n, o.part, least) * open.ease * (o.times or 1))
		m.hum.Health = m.hum.MaxHealth * left
		m.def.dmg = dmg * open.ease
	end
	set()
	m.open = open
	local before = m.guard
	m.guard = function(mm: any, amount: number, crit: boolean?, life: any): (number, boolean?)
		local now = os.clock()
		open.untilAt = open.untilAt or now + Kit.GATHER
		if life and now < open.untilAt and not there[life] and m.hum.Health > 0 then
			came(life)
			set()
		end
		if before then
			return before(mm, amount, crit, life)
		end
		return amount, nil
	end
	return open
end

-- when something recurring should next start
function Kit.schedule(now: number, every: { number }, rng: any): number
	return now + every[1] + rng:NextNumber() * (every[2] - every[1])
end

return Kit
