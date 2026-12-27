--[[
	YOUR PEOPLE IN THE STREET (BitLeveling, server). Somebody out of a Hunter's own life stands
	near them in the walked city: the shopkeeper whose shop they saved, their mother with a fish,
	their rival buying socks, the next person in their main story. Who, and what they say, is
	Games/BitLeveling/LifeStreet's business; this stands them up and takes the answer.

	  one at a time for each Hunter, MOST in the whole city, and none while there's a fight on or a
	  Gate breaking near by; after a word they stay a few seconds and go, and the next comes after GAP
	  the words over their head are for anybody; what they answer goes to their own Hunter only
	  somebody with a place (want.place: a mark of the map) waits there, and stays till they're met
	  everybody else comes up to you: they see you, wave, and walk over (LifePeople.COME); if you're off
	  again they stop where they are and wait

		P = LifePeople.install(L) -> { step(now), live = { [player] = person }, drop(player) }
]]

local Kit = require(script.Parent:WaitForChild("WorkKit"))

local LifePeople = {}
LifePeople.MOST = 10
LifePeople.NEAR, LifePeople.FAR, LifePeople.GONE = 26, 80, 260
LifePeople.COME = { seconds = 20, speed = 13, near = 8 }
LifePeople.FIRST, LifePeople.GAP, LifePeople.STAY, LifePeople.EVERY = 12, 75, 200, 3

-- where a story's person waits: open ground by the place it names (Map.sites, or its mark)
LifePeople.SITE = { school = "school_gates", harbor_cranes = "yard_quay", pond = "park_pond", tv_tower = "park_tower", plaza = "plaza" }
function LifePeople.placeAt(Map: any, id: string): Vector3?
	local mark = nil
	for _, s in Map.sites do
		if s.id == LifePeople.SITE[id] then
			mark = s.pos
		end
	end
	mark = mark or Map.marks[id] or Map.marks.plaza
	return if mark then Map.standSpot(Vector3.new(mark.X, 0.7, mark.Z), 7, 0.6, 2.5) else nil
end

function LifePeople.install(L: any): any
	local S, Npcs, Map = L.S, L.Npcs, L.Map
	local rng = Random.new()
	local X: any = { live = {}, nextFor = setmetatable({}, { __mode = "k" }), skip = setmetatable({}, { __mode = "k" }) }
	local pack = L.sim.pack

	local function lifeOf(p: any): (any, any)
		local session = S.sessions[p]
		return session and L.lifeOf(session) or nil, session
	end
	local function words(host: any, name: string, line: string): any
		local bb = Instance.new("BillboardGui")
		bb.Name = "Says"
		bb.Size, bb.StudsOffset = UDim2.fromScale(9, 2.4), Vector3.new(0, 4.2, 0)
		bb.MaxDistance, bb.AlwaysOnTop, bb.LightInfluence = 60, false, 0
		local bg = Instance.new("Frame")
		bg.Size, bg.BackgroundColor3, bg.BackgroundTransparency, bg.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(28, 22, 16), 0.16, 0
		bg.Parent = bb
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.16, 0)
		corner.Parent = bg
		for _, t in { { "Name", 0.08, 0.34, name, Enum.Font.GothamBold, Color3.fromRGB(255, 206, 140) }, { "Line", 0.46, 0.46, line, Enum.Font.GothamMedium, Color3.fromRGB(246, 240, 230) } } do
			local l = Instance.new("TextLabel")
			l.Name, l.Text, l.Font, l.TextColor3 = t[1], t[4], t[5], t[6]
			l.BackgroundTransparency, l.TextScaled, l.TextWrapped = 1, true, true
			l.Position, l.Size = UDim2.fromScale(0.05, t[2]), UDim2.fromScale(0.9, t[3])
			l.Parent = bg
		end
		bb.Parent = host
		return bb
	end
	local function clear(p: any)
		local one = X.live[p]
		X.live[p] = nil
		if one then
			pcall(Npcs.removeResponder, one.r)
		end
	end
	X.drop = clear

	-- the next person of a main story: their words and the answers open as a panel (UI/TalkBox)
	local function talk(p: any, one: any)
		local w = one.want
		local root = Kit.rootOf(p)
		if X.live[p] ~= one or one.done or not root or Kit.flat(root.Position, one.at) > 18 then
			return
		end
		one.asked = true
		L.event:FireClient(p, { lifeTalk = { key = w.key, name = w.name, title = w.main and w.main.title, text = w.text, choices = w.choices } })
	end
	-- into the story's own Gate, from where they stand: the raid card first in line, and its GO IN
	local function goIn(p: any, session: any, life: any, go: any): boolean
		local Guilds = pack.guilds
		if life.battle or life.battleWith or life.run or life.duel then
			return false
		end
		local held = if Guilds and Guilds.setAside then Guilds.setAside(L.sim, life, go.go) else nil
		life.pending = go.go
		local ok, res = pcall(S.handlers.choose, p, session, { index = go.index })
		if not ok or type(res) ~= "table" or res.ok == false or life.pending == go.go then
			if life.pending == go.go then
				life.pending = nil
			end
			if held and Guilds then
				Guilds.putBack(life, held)
			end
			return false
		end
		res.applyAll = true
		if not res.dungeon and S.handlers.hwWalk then
			-- (its inside couldn't be built here: the raid is fought on the life screen)
			pcall(S.handlers.hwWalk, p, session, { on = false })
		end
		pcall(S.pushTo, p, res)
		return true
	end
	S.handlers.lifeTalk = function(p: any, session: any, d: any): any
		local one = X.live[p]
		local root = Kit.rootOf(p)
		local n = type(d) == "table" and tonumber(d.n)
		if not one or one.done or not one.asked or type(d) ~= "table" or d.key ~= one.want.key or not n or not root or Kit.flat(root.Position, one.at) > 24 then
			return { ok = false, error = "They've gone." }
		end
		local allowed = false
		for _, c in one.want.choices or {} do
			allowed = allowed or c.i == n
		end
		local life = L.lifeOf(session)
		if not allowed or not life or life ~= one.life then
			return { ok = false, error = "They've gone." }
		end
		local report = { entries = {} }
		local ok, text, go = pcall(pack.lifeStreet.answer, L.sim, life, one.want.key, n, report)
		if not ok then
			warn("[LifePeople] " .. tostring(text))
			return { ok = false, error = "Try again in a moment." }
		end
		if go then
			if not goIn(p, session, life, go) then
				return { ok = false, error = "You can't go in just now. Finish what's in front of you first." }
			end
			X.finish(p, one)
			return { ok = true, went = true }
		end
		if type(text) ~= "string" then
			return { ok = false, error = "They've gone." }
		end
		X.finish(p, one)
		local okR, res = pcall(S.lifeResponse, session, if #report.entries > 0 then report else nil)
		if okR and type(res) == "table" then
			pcall(S.pushTo, p, res)
		end
		return { ok = true, text = text }
	end

	-- said and done: no more prompts, a few seconds more, and they go
	function X.finish(p: any, one: any)
		one.done = true
		for _, pp in one.prompts do
			pcall(function()
				pp.Enabled = false
			end)
		end
		if one.says then
			one.says:Destroy()
		end
		one.untilT = os.clock() + 12
		X.nextFor[p] = os.clock() + LifePeople.GAP
	end
	local function answer(p: any, one: any, n: number)
		if one.want.choices then
			talk(p, one)
			return
		end
		local root = Kit.rootOf(p)
		if X.live[p] ~= one or one.done or not root or Kit.flat(root.Position, one.at) > 18 then
			return
		end
		local life, session = lifeOf(p)
		if not life or life ~= one.life then
			return
		end
		local report = { entries = {} }
		local ok, text = pcall(pack.lifeStreet.answer, L.sim, life, one.want.key, n, report)
		if not ok then
			warn("[LifePeople] " .. tostring(text))
			return
		end
		X.finish(p, one)
		-- (the life changed: its screens hear of it with the words)
		local okR, res = pcall(S.lifeResponse, session, if #report.entries > 0 then report else nil)
		res = if okR and type(res) == "table" then res else {}
		res.toast = text
		res.toastWho = one.want.name
		pcall(S.pushTo, p, res)
	end

	-- a clear place to stand on the pavement, a short walk off
	local function spotNear(at: Vector3): Vector3?
		local spots = {}
		for _, w in Map.waypoints do
			local d = Kit.flat(w, at)
			if d >= LifePeople.NEAR and d <= LifePeople.FAR then
				table.insert(spots, w)
			end
		end
		for _ = 1, math.min(8, #spots) do
			local w = spots[rng:NextInteger(1, #spots)]
			local q = Map.standSpot(Vector3.new(w.X, 0.7, w.Z), 4, rng:NextNumber() * math.pi * 2, 2.5)
			local ok = true
			for _, inc in L.incidents do
				ok = ok and Kit.flat(inc.pos, q) > 90
			end
			for _, o in X.live do
				ok = ok and Kit.flat(o.at, q) > 14
			end
			if ok then
				return q
			end
		end
		return nil
	end

	function X.start(p: any): any?
		local root = Kit.rootOf(p)
		local life = lifeOf(p)
		if not root or not life or not life.alive or not pack.lifeStreet or X.live[p] then
			return nil
		end
		local n = 0
		for _ in X.live do
			n += 1
		end
		local skip = X.skip[p]
		if not skip or skip.life ~= life then
			skip = { life = life, keys = {} }
			X.skip[p] = skip
		end
		local want = pack.lifeStreet.next(L.sim, life, skip.keys)
		if not want or (n >= LifePeople.MOST and not want.place) then
			return nil
		end
		local at = if want.place then LifePeople.placeAt(Map, want.place) else spotNear(root.Position)
		if not at then
			return nil
		end
		local look = nil
		pcall(function()
			-- (one of your guild's own: the face and the coat they have on its page)
			local Folk = want.member and require(script.Parent:WaitForChild("GuildFolk")) :: any
			local m = Folk and Folk.byKey(want.member)
			if m then
				look = m.look
				return
			end
			local Looks = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim").Hunter.Looks) :: any
			look = Looks.forPerson(string.format("street:%s:%s", tostring(life.id), tostring(want.seed)), nil, if want.kind == "hunter" then { mixed = true } else { civilian = true, mixed = true })
		end)
		local ok, r = pcall(Npcs.responder, want.kind, at, root.Position, look)
		if not ok or not r or not r.model.PrimaryPart then
			return nil
		end
		local body = r.model.PrimaryPart :: BasePart
		body.Anchored = true
		r.scene = true
		local one: any = { want = want, r = r, at = at, life = life, prompts = {}, untilT = if want.place then math.huge else os.clock() + LifePeople.STAY }
		if not want.place then
			one.comes = os.clock() + 1.6 -- (they have seen you: a wave first)
			one.comeTill = one.comes + LifePeople.COME.seconds
			r.model:SetAttribute("LookAt", p.UserId)
			r.model:SetAttribute("ActionPose", "wave")
			r.model:SetAttribute("ActionAt", workspace:GetServerTimeNow())
		end
		one.says = words(r.model:FindFirstChild("Head") or body, want.name, want.open)
		for i, row in { { want.a, Enum.KeyCode.E, Enum.KeyCode.ButtonX }, { want.b, Enum.KeyCode.F, Enum.KeyCode.ButtonY } } do
			if row[1] then
				local pp = Instance.new("ProximityPrompt")
				pp.Name = "LifePrompt" .. i
				pp.ActionText, pp.ObjectText = row[1], want.name
				pp.KeyboardKeyCode, pp.GamepadKeyCode, pp.UIOffset = row[2], row[3], Vector2.new(0, (i - 1) * 74)
				pp.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
				pp.MaxActivationDistance, pp.RequiresLineOfSight, pp.HoldDuration = 10, false, 0.25
				pp.Parent = body
				pp.Triggered:Connect(function(who: any)
					if who == p then
						answer(p, one, i)
					end
				end)
				table.insert(one.prompts, pp)
			end
		end
		X.live[p] = one
		return one
	end

	-- they come over: straight across open ground, no nearer than a word needs
	local function comes(p: any, one: any, now: number)
		local body = one.r.model.PrimaryPart
		local root = Kit.rootOf(p)
		if not body or not root then
			one.comes = nil
			return
		end
		local at, to = body.CFrame.Position, root.CFrame.Position
		local C = LifePeople.COME
		local d = Kit.flat(at, to)
		local open = d < C.near + 1 or Map.lineOpen(at, to, 0.6)
		if d < C.near or now > one.comeTill or one.done then
			one.comes, one.at = nil, at
			pcall(function()
				one.r.hum:MoveTo(at)
			end)
			body.Anchored = true
			if d > 0.5 then
				body.CFrame = CFrame.lookAt(at, Vector3.new(to.X, at.Y, to.Z))
			end
			Npcs.animate(one.r.model, "idle")
			return
		end
		if not open then
			if one.walks then
				one.walks = nil
				one.r.hum:MoveTo(at)
				Npcs.animate(one.r.model, "idle")
			end
			return
		end
		if not one.walks then
			one.walks = true
			body.Anchored = false
			pcall(function()
				body:SetNetworkOwner(nil)
			end)
			one.r.hum.WalkSpeed = C.speed
			Npcs.animate(one.r.model, "walk")
		end
		if not one.toldTo or Kit.flat(one.toldTo, to) > 2.5 or now - one.toldAt > 3 then
			local off = Vector3.new(at.X - to.X, 0, at.Z - to.Z)
			one.toldTo, one.toldAt = to, now
			one.r.hum:MoveTo(to + off.Unit * (C.near - 1.5))
		end
		one.at = at
	end

	local nextAt = 0
	function X.step(now: number)
		for p, one in X.live do
			if one.comes and now >= one.comes then
				comes(p, one, now)
			end
		end
		if now < nextAt then
			return
		end
		nextAt = now + LifePeople.EVERY
		for p, one in table.clone(X.live) do
			local root = Kit.rootOf(p)
			local danger = false
			for _, inc in L.incidents do
				danger = danger or (inc.broken and Kit.flat(inc.pos, one.at) < 160)
			end
			local life = lifeOf(p)
			local away = not L.walking[p] or not root or (one.want.place == nil and Kit.flat(root.Position, one.at) > LifePeople.GONE)
			if now > one.untilT or danger or away or life ~= one.life or Kit.gone(one.r.model) then
				-- (somebody you walked past doesn't run after you: they've gone home for today)
				if now > one.untilT and not one.done and X.skip[p] then
					X.skip[p].keys[one.want.key] = true
				end
				clear(p)
				X.nextFor[p] = math.max(X.nextFor[p] or 0, now + 20)
			end
		end
		for p in L.walking do
			if not X.nextFor[p] then
				X.nextFor[p] = now + LifePeople.FIRST
			end
			if not X.live[p] and now >= X.nextFor[p] and p.Parent and not (L.busy and L.busy(p)) then
				if not X.start(p) then
					X.nextFor[p] = now + 25
				end
			end
		end
	end
	return X
end

return LifePeople
