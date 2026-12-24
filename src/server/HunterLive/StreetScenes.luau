--[[
	SMALL SCENES IN THE STREET (BitLeveling, server, ORIGINAL). Between the city's few big events
	(server/HunterLive/CityVoice) the streets still have people in them who want something: a stall
	with nobody to mind it, a rookie before a first Gate, a lost dog. You see them and walk up, or
	you walk past. Nothing is announced and nothing pops up: the words hang over the person who
	says them, and only close by.

	  talk   two answers (two prompts on the person), a line back, a small effect on the life
	  find   something is lying nearby; bring it back

	For each Hunter in the street there are about PER scenes between NEAR and FAR studs; a scene
	leaves after STAY seconds, when it has been answered, or when nobody is near. A Hunter answers
	each one once, and gets something for the first PAID in an hour (after that, only the words).

		X = StreetScenes.install(L) -> { step(now), live = { scene }, start(player, id?), LIST }
]]

local Players = game:GetService("Players")
local Kit = require(script.Parent:WaitForChild("WorkKit"))

local StreetScenes = {}
StreetScenes.PER, StreetScenes.MOST = 2, 8
StreetScenes.NEAR, StreetScenes.FAR, StreetScenes.GONE = 45, 150, 300
StreetScenes.STAY, StreetScenes.EVERY, StreetScenes.PAID = 330, 7, 8

-- who = "civilian" | "hunter" | "staff"; max/min = the ranks it is for; money: a part of COIN for the rank
StreetScenes.LIST = {
	{ id = "stall", who = "civilian", name = "Stall keeper", line = "Two minutes. Watch the fishcakes? My daughter's bus is here.",
		a = { "Mind the stall", "She came back with two bags and paid you in fishcakes.", { stats = { vitality = 2 }, money = 0.12 } },
		b = { "You can't stay", "\"Fair enough. Run, then, whatever it is.\"", {} } },
	{ id = "rookie", who = "hunter", min = 2, name = "Rookie, first licence", line = "My first Gate is tonight. What do I do when it goes dark?",
		a = { "Stay by the wall", "\"By the wall. By the wall.\" She wrote it on her glove.", { stats = { charisma = 1 } } },
		b = { "Go home and sleep", "He laughed, then thought about it, and rang his mother.", { stats = { intelligence = 1 } } } },
	{ id = "old_hunter", who = "hunter", max = 2, name = "Old Hunter", line = "New boots. I can hear them. Want to know what they don't teach at the desk?",
		a = { "Listen", "\"A monster that stops moving is about to hit you. That's all of it. That's the job.\"", { stats = { intelligence = 1 }, xp = true } },
		b = { "Ask about the scar", "\"I looked back for my hat.\" He was not wearing a hat.", {} } },
	{ id = "busker", who = "civilian", name = "Busker", line = "Any song you like. I know four.",
		a = { "Drop a coin", "He played the fourth one for you. It was the first one again, faster.", { stats = { vitality = 2 } } },
		b = { "Sing along", "You were flat. So was he. Three people stopped anyway.", { stats = { charisma = 1 } } } },
	{ id = "grandmother", who = "civilian", name = "Woman with a trolley", line = "They moved the crossing again. Which way is it to the market?",
		a = { "Carry the trolley", "It was full of tinned peaches. You have one now.", { stats = { strength = 1 } } },
		b = { "Point the way", "She went the other way, and waved.", {} } },
	{ id = "reporter", who = "civilian", min = 3, name = "Local reporter", line = "One question, Hunter. Do you ever get used to it?",
		a = { "\"No.\"", "She put the pen away. \"Thank you. Nobody says that.\"", { stats = { charisma = 2 } } },
		b = { "\"Ask the healers.\"", "It ran on page four, and the healers' ward got flowers.", { stats = { charisma = 1 } } } },
	{ id = "bench", who = "civilian", name = "Two men and a bench", line = "Settle it. Could you lift this bench with both of us on it?",
		a = { "Lift it", "One of them screamed. The other one won.", { stats = { strength = 1 }, money = 0.08 } },
		b = { "Take a seat", "You heard about both their knees. It was a good half hour.", { stats = { vitality = 2 } } } },
	{ id = "clerk", who = "staff", name = "Association clerk", line = "The form asks for \"reason for being late\". Forty Hunters wrote \"monster\". Can you do better?",
		a = { "\"Bigger monster.\"", "She stamped it. Approved.", {} },
		b = { "Fill it in properly", "Three pages. She looked at you as if you were the first.", { stats = { intelligence = 1 }, money = 0.08 } } },
	{ id = "bandage", who = "hunter", name = "Hunter on the kerb", line = "It's only the arm. Could you tie this off? I can't do it with my teeth.",
		a = { "Tie it properly", "\"Tighter than the ward does it.\" He gave you half his chocolate.", { stats = { intelligence = 1 } } },
		b = { "Walk him to the ward", "He told you the same joke twice on the way. You let him.", { stats = { charisma = 1 } } } },
	{ id = "kids", who = "civilian", name = "Boy with a stick", line = "I'm an S-rank. You're the monster. Go!",
		a = { "Be the monster", "You died very slowly and very loudly. He was satisfied.", { stats = { vitality = 2 } } },
		b = { "Show him a real stance", "He held it for a whole minute. It's his now.", { stats = { charisma = 1 } } } },
	{ id = "wall", who = "civilian", name = "Man at the memorial", line = "That one's my brother. Fourth from the top. They spelled it right this time.",
		a = { "Stand with him", "You stood there. After a while he said goodnight to both of you.", { stats = { willpower = 1 } } },
		b = { "Ask what he was like", "\"Terrible cook. Never once late.\" He was smiling when you left.", { stats = { charisma = 1 } } } },
	{ id = "scale", who = "staff", min = 2, name = "Mana scale, two minutes", line = "We're testing the new scale. Stand on it? It has only exploded once.",
		a = { "Stand on it", "It said you were a medium-sized bus. She wrote that down.", { xp = true } },
		b = { "Send the next one", "The next one was a cat. The cat was D-rank.", {} } },
	{ id = "dog", who = "civilian", name = "Girl with a lead", line = "Bori slipped his collar when the siren went. He's small and he's brown and he's stupid.",
		find = { "Bori", "Pick him up", "dog" }, done = "Bori bit you a little. She said that means he likes you.", gain = { stats = { vitality = 2 }, money = 0.1 } },
	{ id = "bag", who = "civilian", name = "Courier", line = "The strap broke and I heard it go. A red parcel, somewhere round here. I'm on my last warning.",
		find = { "Red parcel", "Take it back", "parcel" }, done = "He counted the corners. \"All four. You're a lifesaver, and I mean my life.\"", gain = { stats = { charisma = 1 }, money = 0.25 } },
	{ id = "medicine", who = "civilian", name = "Pharmacist's boy", line = "I dropped a case of heart pills running from nothing. It was a bin. It fell over.",
		find = { "Medicine case", "Take it back", "case" }, done = "He read you the names on every box, to be sure. Somebody's evening is saved.", gain = { stats = { willpower = 1 }, money = 0.14 } },
}

function StreetScenes.install(L: any): any
	local S, Npcs, Map = L.S, L.Npcs, L.Map
	local rng = Random.new()
	local X: any = { live = {}, LIST = StreetScenes.LIST, seen = setmetatable({}, { __mode = "k" }) }
	local folder = Instance.new("Folder")
	folder.Name = "StreetScenes"
	folder.Parent = L.world
	-- (in millions of won, as everywhere; under one, it is the chance of one)
	local COIN = { 4, 4, 6, 10, 20, 40 }

	local function near(at: Vector3, r: number): boolean
		for p in L.walking do
			local root = Kit.rootOf(p)
			if root and Kit.flat(root.Position, at) <= r then
				return true
			end
		end
		return false
	end
	local function words(host: any, title: string, line: string): any
		local bb = Instance.new("BillboardGui")
		bb.Name = "Says"
		bb.Size, bb.StudsOffset = UDim2.fromScale(11, 3.4), Vector3.new(0, 4.6, 0)
		bb.MaxDistance, bb.AlwaysOnTop, bb.LightInfluence = 42, false, 0
		local bg = Instance.new("Frame")
		bg.Size, bg.BackgroundColor3, bg.BackgroundTransparency, bg.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(14, 18, 28), 0.18, 0
		bg.Parent = bb
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.12, 0)
		corner.Parent = bg
		local function text(name: string, y: number, h: number, value: string, font: any, color: Color3)
			local t = Instance.new("TextLabel")
			t.Name, t.Text, t.Font, t.TextColor3 = name, value, font, color
			t.BackgroundTransparency, t.TextScaled, t.TextWrapped = 1, true, true
			t.Position, t.Size = UDim2.fromScale(0.05, y), UDim2.fromScale(0.9, h)
			t.Parent = bg
			return t
		end
		text("Name", 0.07, 0.22, title, Enum.Font.GothamBold, Color3.fromRGB(150, 206, 255))
		local says = text("Line", 0.32, 0.6, line, Enum.Font.GothamMedium, Color3.fromRGB(238, 242, 250))
		bb.Parent = host
		return says
	end
	local function prompt(host: any, what: string, who: string, key: Enum.KeyCode, pad: Enum.KeyCode, y: number, fn: (Player) -> ()): any
		local pp = Instance.new("ProximityPrompt")
		pp.ActionText, pp.ObjectText = what, who
		pp.KeyboardKeyCode, pp.GamepadKeyCode, pp.UIOffset = key, pad, Vector2.new(0, y)
		pp.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
		pp.MaxActivationDistance, pp.RequiresLineOfSight, pp.HoldDuration = 9, false, 0.25
		pp.Parent = host
		pp.Triggered:Connect(fn)
		return pp
	end
	local function gain(p: Player, sc: any, g: any)
		local session = S.sessions[p]
		local life = session and L.lifeOf(session)
		if not life then
			return
		end
		local now = os.clock()
		local mine = X.seen[p]
		if not mine or now - mine.t0 > 3600 then
			mine = { t0 = now, n = 0, ids = {} }
			X.seen[p] = mine
		end
		mine.ids[sc.def.id] = true
		mine.n += 1
		if mine.n > StreetScenes.PAID then
			return
		end
		local coin = COIN[math.clamp(math.max(1, L.rankOf(session)), 1, 6)]
		local exact = coin * (g.money or 0)
		local money = math.floor(exact) + (if rng:NextNumber() < exact % 1 then 1 else 0)
		local res: any = if g.stats then table.clone(g.stats) else {}
		res.money = if money > 0 then money else nil
		res.log = sc.def.name .. ": " .. sc.reply
		Kit.grant(L, p, res)
		if g.xp and L.progress and L.progress.grant then
			pcall(L.progress.grant, p, session, 25, "street")
		end
	end
	local function clear(sc: any)
		local i = table.find(X.live, sc)
		if i then
			table.remove(X.live, i)
		end
		pcall(Npcs.removeResponder, sc.r)
		if sc.thing then
			pcall(function()
				sc.thing:Destroy()
			end)
		end
	end
	local function say(sc: any, line: string)
		sc.reply = line
		if sc.says then
			sc.says.Text = line
		end
		sc.untilT = math.min(sc.untilT, os.clock() + 14)
		for _, pp in sc.prompts do
			pcall(function()
				pp.Enabled = false
			end)
		end
	end
	-- what was lost: a few blocks on the ground, with its own prompt
	local function lost(kind: string, at: Vector3): Model
		local m = Instance.new("Model")
		m.Name = "Lost_" .. kind
		local function b(size: Vector3, off: Vector3, color: Color3): BasePart
			local p = Instance.new("Part")
			p.Size, p.CFrame, p.Color, p.Material = size, CFrame.new(at + off), color, Enum.Material.SmoothPlastic
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			p.Parent = m
			m.PrimaryPart = m.PrimaryPart or p
			return p
		end
		if kind == "dog" then
			local brown, dark = Color3.fromRGB(140, 92, 54), Color3.fromRGB(52, 36, 28)
			b(Vector3.new(0.9, 0.8, 1.7), Vector3.new(0, 1, 0), brown)
			b(Vector3.new(0.8, 0.8, 0.8), Vector3.new(0, 1.6, -1), brown)
			b(Vector3.new(0.4, 0.35, 0.4), Vector3.new(0, 1.45, -1.55), dark)
			b(Vector3.new(0.2, 0.4, 0.3), Vector3.new(-0.35, 2.1, -0.9), dark)
			b(Vector3.new(0.2, 0.4, 0.3), Vector3.new(0.35, 2.1, -0.9), dark)
			b(Vector3.new(0.2, 0.7, 0.2), Vector3.new(0, 1.6, 0.85), brown)
			for _, x in { -0.3, 0.3 } do
				for _, z in { -0.6, 0.6 } do
					b(Vector3.new(0.25, 0.65, 0.25), Vector3.new(x, 0.35, z), brown)
				end
			end
		else
			local red = kind == "parcel"
			b(Vector3.new(1.7, 1, 1.2), Vector3.new(0, 0.52, 0), if red then Color3.fromRGB(196, 44, 48) else Color3.fromRGB(236, 240, 244))
			b(Vector3.new(1.76, 1.04, 0.22), Vector3.new(0, 0.52, 0), if red then Color3.fromRGB(240, 214, 160) else Color3.fromRGB(196, 44, 48))
			b(Vector3.new(0.22, 1.06, 1.26), Vector3.new(0, 0.52, 0), if red then Color3.fromRGB(240, 214, 160) else Color3.fromRGB(196, 44, 48))
		end
		m.Parent = folder
		return m
	end

	function X.start(p: Player, id: string?): any?
		local root = Kit.rootOf(p)
		local session = S.sessions[p]
		if not root or not session or #X.live >= StreetScenes.MOST then
			return nil
		end
		local rank = math.max(1, L.rankOf(session))
		local mine = X.seen[p]
		local pool = {}
		for _, d in StreetScenes.LIST do
			local up = false
			for _, sc in X.live do
				up = up or sc.def == d
			end
			if id == d.id or (not id and not up and rank >= (d.min or 0) and rank <= (d.max or 9) and not (mine and mine.ids[d.id])) then
				table.insert(pool, d)
			end
		end
		if #pool == 0 then
			return nil
		end
		local def = pool[rng:NextInteger(1, #pool)]
		-- (clear of a Gate and of the other scenes)
		local at = nil
		-- (where the city's people walk: the pavement and the squares, never a wall or the fountain)
		local spots = {}
		for _, w in Map.waypoints do
			local d = Kit.flat(w, root.Position)
			if d >= StreetScenes.NEAR and d <= StreetScenes.FAR then
				table.insert(spots, w)
			end
		end
		for _ = 1, math.min(8, #spots) do
			local w = spots[rng:NextInteger(1, #spots)]
			local q = Map.standSpot(Vector3.new(w.X, 0.7, w.Z), 5, rng:NextNumber() * math.pi * 2, 2.5)
			local clear2 = true
			for _, inc in L.incidents do
				clear2 = clear2 and Kit.flat(inc.pos, q) > 110
			end
			for _, sc in X.live do
				clear2 = clear2 and Kit.flat(sc.at, q) > 40
			end
			if clear2 then
				at = q
				break
			end
		end
		if not at then
			return nil
		end
		local ok, r = pcall(Npcs.responder, def.who, at, root.Position)
		if not ok or not r or not r.model.PrimaryPart then
			return nil
		end
		-- (they wait where they are: nobody shoves them about)
		local body = r.model.PrimaryPart :: BasePart
		body.Anchored = true
		r.scene = true
		local sc: any = { def = def, r = r, at = at, done = {}, prompts = {}, reply = def.line, untilT = os.clock() + StreetScenes.STAY }
		local host = r.model:FindFirstChild("Head") or body
		sc.says = words(host, def.name, def.line)
		local function answer(choice: any): (Player) -> ()
			return function(p2: Player)
				local pr = Kit.rootOf(p2)
				if sc.done[p2] or not L.walking[p2] or not pr or Kit.flat(pr.Position, at) > 16 then
					return
				end
				sc.done[p2] = true
				say(sc, choice[2])
				gain(p2, sc, choice[3] or {})
			end
		end
		if def.find then
			local where = nil
			for _ = 1, 8 do
				local q = Map.standSpot(at, rng:NextInteger(26, 46), rng:NextNumber() * math.pi * 2, 2)
				if Kit.flat(q, at) >= 18 then
					where = q
					break
				end
			end
			if not where then
				clear(sc)
				pcall(Npcs.removeResponder, r)
				return nil
			end
			sc.thing = lost(def.find[3], Vector3.new(where.X, where.Y, where.Z))
			prompt(sc.thing.PrimaryPart, def.find[2], def.find[1], Enum.KeyCode.E, Enum.KeyCode.ButtonX, 0, function(p2: Player)
				local pr = Kit.rootOf(p2)
				if sc.holder or not L.walking[p2] or not pr or Kit.flat(pr.Position, where) > 16 then
					return
				end
				sc.holder = p2
				sc.thing:Destroy()
				sc.thing = nil
				sc.untilT = os.clock() + 180
				if sc.says then
					sc.says.Text = "You found it! Over here!"
				end
				local give = prompt(body, "Give it back", def.name, Enum.KeyCode.E, Enum.KeyCode.ButtonX, 0, function(p3: Player)
					if p3 ~= sc.holder or sc.done[p3] then
						return
					end
					sc.done[p3] = true
					say(sc, def.done)
					gain(p3, sc, def.gain)
				end)
				table.insert(sc.prompts, give)
			end)
		else
			table.insert(sc.prompts, prompt(body, def.a[1], def.name, Enum.KeyCode.E, Enum.KeyCode.ButtonX, 0, answer(def.a)))
			table.insert(sc.prompts, prompt(body, def.b[1], def.name, Enum.KeyCode.F, Enum.KeyCode.ButtonY, 74, answer(def.b)))
		end
		table.insert(X.live, sc)
		return sc
	end

	local nextAt = 0
	function X.step(now: number)
		if now < nextAt then
			return
		end
		nextAt = now + StreetScenes.EVERY
		for _, sc in table.clone(X.live) do
			local danger = false
			for _, inc in L.incidents do
				danger = danger or (inc.broken and Kit.flat(inc.pos, sc.at) < 200)
			end
			if now > sc.untilT or danger or not near(sc.at, StreetScenes.GONE) or Kit.gone(sc.r.model) then
				clear(sc)
			end
		end
		for p in L.walking do
			local root = Kit.rootOf(p)
			if root and p.Parent and Players and not (L.busy and L.busy(p)) then
				local n = 0
				for _, sc in X.live do
					n += if Kit.flat(sc.at, root.Position) < 220 then 1 else 0
				end
				if n < StreetScenes.PER then
					X.start(p)
				end
			end
		end
	end
	return X
end

return StreetScenes
