--[[
	A MONARCH IN THE STREET (BitLeveling, server; Games/BitLeveling/CrownCity says what): people near
	an SS+ Hunter or a Monarch stop and look, step out of the way, now and then film them, and one of
	them says something. A Monarch's crown also has its small perk here: Health for those near
	(mend), free journeys and quick feet (road), or people's thanks in their hands (hands).
	Never in a Gate or a fight, one line at a time, and no pop-up of any kind.

		X = CrownStreet.install(L)     X.step(now)     X.woke(player)   (they just reached S-rank)
		X.perkOf(player) -> kind?, def?     X.say(model, line, seconds?)
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CrownStreet = { NEAR = 24, LINE_EVERY = 16, LOOK_EVERY = 45, AT_ONCE = 4, CALM = 9 }

function CrownStreet.install(L: any): any
	local S, Npcs, walking = L.S, L.Npcs, L.walking
	local City = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("CrownCity")) :: any
	local X: any = { said = 0 }
	local rng = Random.new()
	local seen: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any -- [civilian] = when they may look again
	local mine: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any -- [player]

	local function up(): any
		return S.HunterLive.upgrades
	end
	local function crownOf(player: any): string?
		local U, session = up(), S.sessions[player]
		if not U or not session or U.tierOf(session) < 3 then
			return nil
		end
		return U.crownId(session)
	end
	function X.perkOf(player: any): (string?, any)
		local c = City.byId[crownOf(player) or ""]
		if not c then
			return nil, nil
		end
		return c.perk, City.PERKS[c.perk]
	end
	-- (a line over somebody's head, small, and gone by itself)
	function X.say(model: Model, line: string, seconds: number?)
		local head = model:FindFirstChild("Head")
		if not head or head:FindFirstChild("Saying") then
			return
		end
		local g = Instance.new("BillboardGui")
		g.Name = "Saying"
		g.Size, g.StudsOffset, g.SizeOffset = UDim2.fromOffset(210, 40), Vector3.new(0, 1.7, 0), Vector2.new(0, 0.5)
		g.MaxDistance, g.LightInfluence, g.AlwaysOnTop = 46, 0, false
		local t = Instance.new("TextLabel")
		t.Name, t.Text, t.Font, t.TextSize = "Line", line, Enum.Font.GothamMedium, 15
		t.BackgroundTransparency, t.TextWrapped, t.TextYAlignment = 1, true, Enum.TextYAlignment.Bottom
		t.TextColor3, t.TextStrokeTransparency, t.Size = Color3.fromRGB(238, 242, 250), 0.35, UDim2.fromScale(1, 1)
		t.Parent = g
		g.Parent = head
		X.said += 1
		task.delay(seconds or 3.4, function()
			g:Destroy()
		end)
	end
	local function calm(player: any, w: any, now: number): boolean
		local V = S.HunterLive.voice
		return not w.dungeon and now - (w.lastAttack or -1e9) > CrownStreet.CALM and not (V and V.fighting and V.fighting(player, now))
	end
	-- who is near and free to look
	local function near(at: Vector3, reach: number, now: number): { any }
		local out = {}
		for _, c in Npcs.civilians do
			local r = c.model.PrimaryPart
			if r and c.state == "walk" and (seen[c] or 0) < now and c.hum.Health > 0 then
				local d = r.Position - at
				if Vector3.new(d.X, 0, d.Z).Magnitude < reach and math.abs(d.Y) < 12 then
					table.insert(out, { c = c, d = Vector3.new(d.X, 0, d.Z) })
				end
			end
		end
		table.sort(out, function(a, b)
			return a.d.Magnitude < b.d.Magnitude
		end)
		return out
	end
	local function pick(list: { string }): string
		return list[rng:NextInteger(1, #list)]
	end
	-- (they look; those right in the way step aside first)
	local function regard(player: any, root: BasePart, crown: string?, words: { string }?, now: number, all: boolean?)
		local m = mine[player]
		local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		look = if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
		local side = Vector3.new(-look.Z, 0, look.X)
		local n = 0
		for _, o in near(root.Position, if all then 60 else CrownStreet.NEAR, now) do
			if n >= (if all then 10 else CrownStreet.AT_ONCE) then
				break
			end
			n += 1
			seen[o.c] = now + CrownStreet.LOOK_EVERY + rng:NextNumber(0, 20)
			local ahead, off = o.d:Dot(look), o.d:Dot(side)
			local aside = nil
			if ahead > 0 and ahead < 14 and math.abs(off) < 4 then
				aside = side * ((if off < 0 then -5 else 5) - off)
			end
			Npcs.regard(o.c, root.Position, aside, rng:NextNumber(2.6, 4.2), (crown ~= nil or all == true) and rng:NextNumber() < 0.4)
			if words and n == 1 and now - (m.lineT or -1e9) >= CrownStreet.LINE_EVERY then
				m.lineT = now
				X.say(o.c.model, pick(words))
			end
		end
		return n
	end
	-- (they reached S-rank out here: the street noticed)
	function X.woke(player: any)
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if root and walking[player] and not walking[player].dungeon then
			mine[player] = mine[player] or {}
			mine[player].lineT = nil
			regard(player, root, nil, City.awake, os.clock(), true)
		end
	end
	-- the perks
	local PERK: { [string]: (any, any, any, BasePart, number, any) -> () } = {}
	function PERK.mend(_player, _w, _m, root, _now, def)
		for _, p in Players:GetPlayers() do
			local ch = p.Character
			local h = ch and ch:FindFirstChildOfClass("Humanoid")
			local r = ch and ch:FindFirstChild("HumanoidRootPart")
			local pw = walking[p]
			if h and r and pw and not pw.dungeon and h.Health > 0 and h.Health < h.MaxHealth and (r.Position - root.Position).Magnitude < def.reach then
				h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * def.share)
			end
		end
	end
	function PERK.road(player, w, _m, _root, now, def)
		-- (Movement's own boost, renewed while they are out of a fight: server/HunterLive reads it)
		if (w.boostEnd or 0) < now or w.crownRoad then
			w.boost, w.boostEnd, w.crownRoad = def.speed, now + 1.6, true
			L.refreshSpeed(player)
		end
	end
	function PERK.hands(player, _w, m, root, now, def)
		m.giftT = m.giftT or now + def.first
		if now < m.giftT then
			return
		end
		local who = near(root.Position, 14, math.huge)[1]
		if not who then
			return
		end
		m.giftT = now + def.every
		seen[who.c] = now + CrownStreet.LOOK_EVERY
		Npcs.regard(who.c, root.Position, nil, 4, false)
		X.say(who.c.model, pick(City.gift))
		local session = S.sessions[player]
		local life = session and L.lifeOf(session)
		if life then
			local Kit = require(script.Parent:WaitForChild("WorkKit")) :: any
			pcall(Kit.grant, L, player, { money = X.GIFT, log = "Somebody in the street pressed money into your hand and wouldn't take it back." })
		end
	end
	X.GIFT = 2

	local nextT = 0
	function X.step(now: number)
		if now < nextT then
			return
		end
		nextT = now + 1
		for player, w in walking do
			local ch = player.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			local tier = ch and tonumber(ch:GetAttribute("FormTier"))
			if not root or not tier or tier < 2 then
				continue
			end
			local quiet = calm(player, w, now)
			if not quiet then
				if w.crownRoad then
					w.crownRoad, w.boostEnd = nil, 0
					L.refreshSpeed(player)
				end
				continue
			end
			local m = mine[player]
			if not m then
				m = { nextLook = now + 3 }
				mine[player] = m
			end
			local crown = crownOf(player)
			local def = City.byId[crown or ""]
			if now >= (m.nextLook or 0) then
				local words = if def and rng:NextNumber() < 0.45 then def.say elseif def then City.anyone else City.upgraded
				if regard(player, root, crown, words, now) > 0 then
					m.nextLook = now + 5
				end
			end
			if def then
				PERK[def.perk](player, w, m, root, now, City.PERKS[def.perk])
			end
		end
	end

	-- (free journeys: the same place the Association's own discounts sit, server/HunterLive/Association)
	if L.travel and type(L.travel.fareFor) == "function" then
		local inner = L.travel.fareFor
		L.travel.fareFor = function(player: any, city: any): number
			return if X.perkOf(player) == "road" then 0 else inner(player, city)
		end
	end
	return X
end

return CrownStreet
