--[[
	WHAT THERE IS TO DO IN THE SHATTERED SKY (BitLeveling, server; beside Sky). The numbers and the words are
	Hunter/SkyRules'.

	  the people    Kessa and Varo on the first quay, Tovan at the market: they say a line, and give the story
	  the story     one quest after another (Rules.QUESTS). Which one somebody is at stays with their life: a fall, a
	                break or tomorrow changes nothing. A light stands over where it goes on
	  the notes     a board at each hub: a letter to carry, a hunt
	  what lives there    a few on every island; what somebody hits is theirs
	  chests        one on every island, once a day
	  the book      the first time on an island pays, and all ten of a region pay well

		Play.install(X) -> P      X: HunterLive/Sky's
		P.talk(player, name)      P.fetch(player)      P.take(player, job, hub)      P.open(player, isle)
		P.quest(player) -> def?, step?      P.view / P.left / P.menu / P.onIsle / P.offIsle / P.step
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Play = {}
local V = Vector3.new

function Play.install(X: any): any
	local L, S, Land, Rules, Kit, E = X.L, X.S, X.land, X.rules, X.Kit, X.E
	local Npcs = L.Npcs
	local Talk = require(script.Parent:WaitForChild("NpcTalk")) :: any
	local Rides = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Rides")) :: any
	local BLUE = Color3.fromRGB(96, 170, 255)
	local P: any = { goal = {}, jobs = {}, since = {}, folk = {}, nests = {}, said = {}, items = {}, asked = {}, called = {}, thanks = {}, on10 = {} }

	local function place(id: string, x: number, z: number, up: number?): Vector3
		local I = Land.BY[id]
		return Land.world(I.x + x, I.y + (up or 0), I.z + z)
	end
	local function flagsOf(p: any): any
		local _, life = X.sessionOf(p)
		return life and life.flags
	end

	-- ── money and XP, at the region's rank ──
	local function rankFor(p: any, region: string): number
		return math.min(X.rank(p, true), Land.REGIONS[region].rank)
	end
	function P.pay(p: any, o: any): number
		local session = S.sessions[p]
		if not session then
			return 0
		end
		local r = rankFor(p, o.region or "low")
		local money = if (o.money or 0) > 0 then math.max(1, math.floor(Kit.data().MISSION_PAY[r] * o.money + 0.5)) else 0
		local text = o.text
		if o.title and money > 0 then
			text = (if o.text then o.text .. "  ·  " else "") .. Kit.cash(S, money)
		end
		E.give(p, session, {
			xp = math.floor(Rules.XP[r] * (o.xp or 0) + 0.5), money = money, shards = o.shards or 0, why = "event", stats = {}, log = if money > 0 then o.log else nil,
			notice = if o.title then { key = "sky:" .. (o.key or "done"), level = o.level or "important", title = o.title, text = text, tone = "good" } else nil,
		})
		return money
	end
	-- something big: money, XP and loot in one pop-up
	function P.prize(p: any, o: any)
		local session, life = X.sessionOf(p)
		if not session or not life then
			return
		end
		local r = rankFor(p, o.region)
		local cash = math.max(1, math.floor(Kit.data().MISSION_PAY[r] * o.pay + 0.5))
		local had = S.opened and S.opened.have(life)
		E.give(p, session, { xp = math.floor(Rules.XP[r] * o.xp + 0.5), money = 0, shards = o.shards or 0, why = "event", stats = {} })
		if o.item then
			pcall(P.item, p, life, o.item)
		end
		Kit.grant(L, p, { money = cash, loot = if o.chance then { rank = r, chance = o.chance, minStars = o.stars } else nil, log = o.log }, o.line .. ": " .. Kit.cash(S, cash), nil, { title = o.title, what = "hoard", rank = r }, had)
	end
	-- (a thing of this land, for sure: the way a beast drops it, HunterLive/CarnivalLoot)
	function P.item(p: any, life: any, id: string)
		local loot = S.HunterLive and S.HunterLive.carnivalLoot
		local line = loot and loot.give(life, id)
		if line then
			X.toast(p, line)
		end
	end

	-- ── where somebody is sent ──
	local function send(p: any, at: Vector3?, name: string?, isle: string?)
		local key = if at then string.format("%s%d/%d", name or "", at.X, at.Z) else ""
		if P.goal[p] and P.goal[p].key == key then
			return
		end
		P.goal[p] = { key = key, at = at, name = name, isle = isle }
		X.tell(p, { goal = if at then { at = Kit.v3t(at), name = name, isle = isle } else false })
	end
	local function item(p: any, what: string?, at: Vector3?)
		local key = (what or "") .. (if at then tostring(at) else "")
		if P.items[p] ~= key then
			P.items[p] = key
			X.tell(p, { item = if what then { what = what, at = at and Kit.v3t(at) } else false })
		end
	end

	-- ── the story ──
	local function manOf(name: string): any
		for _, f in Rules.FOLK do
			if f.name == name then
				return f
			end
		end
		return nil
	end
	-- which quest somebody is at, and how far. (step 0: not taken yet)
	function P.quest(p: any): (any, number)
		local f = flagsOf(p)
		if not f then
			return nil, 0
		end
		local q = Rules.QUESTS[(tonumber(f.sky_quest) or 0) + 1]
		-- (Kessa's round: after the first quest, while the next one waits for a higher rank. It goes on by itself)
		if (tonumber(f.sky_quest) or 0) >= 1 and (f.sky_round or X.rank(p, true) < 2) then
			local e = Rules.EARLY[(tonumber(f.sky_early) or 0) + 1]
			if e then
				return e, math.clamp(tonumber(f.sky_estep) or 1, 1, #e.steps)
			end
		end
		return q, math.clamp(tonumber(f.sky_step) or 0, 0, if q then #q.steps else 0)
	end
	local function put(p: any, step: number)
		local f = flagsOf(p)
		local q = P.quest(p)
		if f and q and q.early then
			f.sky_estep = if step > 1 then step else nil
			P.since[p] = os.clock()
			if X.deeds then
				X.deeds.clear(p)
			end
		elseif f then
			f.sky_step = if step > 0 then step else nil
			P.since[p] = os.clock()
			if X.deeds then
				X.deeds.clear(p)
			end
		end
	end
	local function say(name: string, line: string)
		local r = P.folk[name]
		if r then
			local head = r.model:FindFirstChild("Head")
			local old = head and head:FindFirstChild("Saying")
			if old then
				old:Destroy()
			end
			pcall(Talk.bubble, r.model, line, math.clamp(#line * 0.07, 4, 8))
		end
	end
	-- the light goes where it goes on
	local function point(p: any)
		local q, k = P.quest(p)
		-- (whoever did a quest before it gave a beast gets the beast now)
		local f = flagsOf(p)
		for i = 1, math.min(tonumber(f and f.sky_quest) or 0, #Rules.QUESTS) do
			local b = Rules.QUESTS[i].beast
			if b then
				f["sky_" .. b] = true
			end
		end
		local job = P.jobs[p]
		if job then
			if job.at then
				send(p, job.at, job.name, job.isle)
			else
				send(p, nil)
			end
			item(p, nil)
			return
		end
		if not q or not Land.OPEN[Land.ORDER[q.rank]] or X.rank(p) < q.rank then
			-- (nobody has work for them: the nearest island of this region they have not been to)
			local I = P.newIsle(p)
			if I then
				send(p, place(I.id, 0, 0, 0), I.name, I.id)
			else
				send(p, nil)
			end
			item(p, nil)
			return
		end
		if k == 0 then
			local f = manOf(q.giver)
			send(p, place(f.isle, f.at[1], f.at[2], 0), f.name, f.isle)
			item(p, nil)
			return
		end
		local s = q.steps[k]
		if s.go == "fetch" then
			local at = place(s.isle, s.at[1], s.at[2], 0)
			send(p, at, s.name, s.isle)
			item(p, s.what, if s.carry then nil else at + V(0, 2.2, 0))
			return
		end
		item(p, s.what or if q.steps[1].what and s.what ~= false then q.steps[1].what else nil)
		if X.deeds and X.deeds.GO[s.go] then
			send(p, X.deeds.point(p, s))
		elseif s.go == "talk" then
			local f = manOf(s.who)
			send(p, place(f.isle, f.at[1], f.at[2], 0), f.name, f.isle)
		elseif s.go == "board" then
			local w = Land.wharf(s.isle)
			send(p, place(s.isle, w.x + w.out.X * 9, w.z + w.out.Z * 9, 0.4), s.name, s.isle)
		else
			send(p, nil)
		end
	end
	P.point = point
	local function on(p: any)
		local q, k = P.quest(p)
		if not q then
			return
		end
		local s = q.steps[k]
		if s and s.got then
			X.how(p, s.got)
		end
		if k < #q.steps then
			put(p, k + 1)
		elseif q.early then
			P.finish(p, q)
			return
		end
		point(p)
	end
	P.on = on
	-- one of Kessa's is done: paid where you stand, and she calls the next one after you
	local function early(p: any, q: any)
		local f = flagsOf(p)
		if not f then
			return
		end
		local a = X.deeds and X.deeds.at[p]
		local more = a and a.pay or 1
		f.sky_early = (tonumber(f.sky_early) or 0) + 1
		f.sky_estep = nil
		P.since[p] = os.clock()
		if X.deeds then
			X.deeds.clear(p)
		end
		local root = X.here[p]
		if root then
			X.tell(p, { stamp = true, at = Kit.v3t(root.Position - V(0, 2.4, 0)) })
		end
		P.prize(p, { region = "low", pay = q.pay * more, xp = q.xp, shards = q.shards, chance = q.chance, stars = q.stars, title = string.upper(q.name), line = q.name, log = string.format("%s: done, in the Shattered Sky.", q.name) })
		-- (what she says about it stands before what she asks next, on one card that waits till the prize has been seen: said on
		-- its own it was a plain word, and those are let go while the prize lies on the screen)
		P.thanks[p] = q.done
		P.asked[p] = os.clock() + 1.6
		if not P.quest(p).early then
			f.sky_round = nil
			P.thanks[p] = nil
			Kit.notice(L, { p }, { key = "sky:done:" .. q.id, level = "important", title = "KESSA", text = q.done, tone = "good", hold = 5 })
			local n, all = P.stamps(p, "low")
			if n == all then
				P.allDone(p, "low")
			end
		end
		point(p)
	end
	local function finish(p: any, q: any)
		if q.early then
			return early(p, q)
		end
		local f = flagsOf(p)
		if not f then
			return
		end
		f.sky_quest = (tonumber(f.sky_quest) or 0) + 1
		f.sky_step = nil
		local region = Land.ORDER[q.rank]
		if q.beast then
			f["sky_" .. q.beast] = true -- (Hunter/Rides.STABLE `won`)
		end
		local root = X.here[p]
		if root then
			X.tell(p, { stamp = true, at = Kit.v3t(root.Position - V(0, 2.4, 0)) })
		end
		P.prize(p, { region = region, pay = q.pay, xp = q.xp, item = q.item, title = string.upper(q.name), line = q.name, log = string.format("%s: done, in the Shattered Sky.", q.name) })
		if q.beast then
			local b = Rides.beast(q.beast)
			X.toast(p, string.format("The %s is yours. V calls it, in the city too.", b and b.name or "beast"))
		end
		P.asked[p] = os.clock() + 5
		point(p)
		local nextOne = P.quest(p)
		if nextOne and X.rank(p) < nextOne.rank then
			X.toast(p, string.format("%s has work for you at rank %s.", nextOne.giver, Land.LETTER[nextOne.rank]))
		end
	end
	P.finish = finish
	P.flags = flagsOf
	function P.talk(p: any, name: string): string?
		local man = manOf(name)
		local q, k = P.quest(p)
		if not man then
			return nil
		end
		if q and X.rank(p) >= q.rank and Land.OPEN[Land.ORDER[q.rank]] then
			if k == 0 and q.giver == name then
				put(p, 1)
				P.jobs[p] = nil
				say(name, q.ask)
				if q.ride then
					-- (she brings the beast)
					local session = S.sessions[p]
					local U = S.HunterLive and S.HunterLive.upgrades
					if session and U and U.callBeast and p.Character and p.Character:GetAttribute("Mounted") == nil then
						pcall(U.callBeast, p, session)
					end
				end
				point(p)
				X.how(p, q.steps[1].line .. ". Follow the blue light.")
				return "took"
			end
			local s = q.steps[k]
			if s and s.go == "talk" and s.who == name then
				say(name, q.done)
				finish(p, q)
				return "done"
			end
		end
		local n = (P.said[name] or 0) % #man.say + 1
		P.said[name] = n
		say(name, man.say[n])
		return "said"
	end

	-- ── the people stand there while their island does ──
	local Looks = nil :: any
	pcall(function()
		Looks = require((_G.LifeSimTree or ReplicatedStorage.LifeSim).Hunter.Looks)
	end)
	local function stand(f: any)
		if P.folk[f.name] then
			return
		end
		local at, look = place(f.isle, f.at[1], f.at[2], 3), place(f.isle, f.look[1], f.look[2], 3)
		local wears = nil
		pcall(function()
			wears = (Looks.forPerson(f.seed, nil, { civilian = true, gender = if f.female then "Female" else "Male" }))
		end)
		local ok, r = pcall(Npcs.responder, "civilian", at, look, wears)
		if not ok or not r then
			return
		end
		P.folk[f.name] = r
		pcall(function()
			r.model.Name, r.hum.DisplayName = f.name, f.name
			local pp = Instance.new("ProximityPrompt")
			pp.Name, pp.ActionText, pp.ObjectText = "SkyTalk", "Talk", f.name
			pp.HoldDuration, pp.MaxActivationDistance, pp.RequiresLineOfSight = 0.1, 15, false
			pp.Parent = r.model.PrimaryPart
			pp.Triggered:Connect(function(p)
				P.talk(p, f.name)
			end)
		end)
	end

	-- ── the notes ──
	local function boards(t: any, I: any)
		local b = Rules.BOARD[I.id]
		if not b then
			return
		end
		for n, j in Rules.JOBS do
			local cf = CFrame.new(place(I.id, b[1], b[2], 5.2)) * CFrame.Angles(0, b[3], 0) * CFrame.new((n - 1.5) * 7.4, 0, 0)
			local post = Kit.board(t.model, {
				name = "SkyNote_" .. j.id, at = cf, size = V(6.6, 4.6, 0.4), fixed = true, color = BLUE, text = string.upper(j.name) .. "\n" .. j.line, action = j.verb, object = j.name, hold = 0.2, reach = 12,
				onUse = function(p)
					local res = P.take(p, j.id, I.id)
					if res.toast or res.error then
						X.toast(p, res.toast or res.error)
					end
				end,
			})
			local _ = post
		end
	end
	local rng = Random.new()
	function P.take(p: any, id: string, hub: string): any
		local def = nil :: any
		for _, j in Rules.JOBS do
			def = if j.id == id then j else def
		end
		local region = Land.BY[hub].region
		if not def then
			return { ok = false }
		end
		if P.jobs[p] and P.jobs[p].id == id then
			return { ok = false, error = "You have this one already." }
		end
		local job: any = { id = id, def = def, region = region, n = 0, need = def.need or 1 }
		if id == "post" then
			local list = {}
			for _, I in Land.ISLANDS do
				if I.region == region and I.id ~= hub then
					table.insert(list, I)
				end
			end
			local I = list[rng:NextInteger(1, #list)]
			local x, z = Land.spot(I.id, 80, 14)
			job.isle, job.name, job.at = I.id, I.name, place(I.id, x, z, 0)
			job.words = "Letter for " .. I.name
		else
			job.words = "End what lives on these islands"
		end
		P.jobs[p] = job
		point(p)
		return { ok = true, toast = job.words .. "." }
	end
	function P.count(p: any, id: string): boolean
		local j = P.jobs[p]
		if not j or j.id ~= id then
			return false
		end
		j.n += 1
		if j.n < j.need then
			return false
		end
		P.jobs[p] = nil
		local worth = X.worth(p, "job_" .. id .. "_" .. j.region)
		P.pay(p, { region = j.region, money = j.def.pay * worth, xp = j.def.xp * worth, title = string.upper(j.def.name) .. ": DONE", text = if worth == 1 then nil else "Paid less: you had this one today", key = "job", log = j.def.name .. ": done, in the Shattered Sky." })
		point(p)
		return true
	end

	-- ── chests ──
	local function tellChests(p: any)
		local b, day = X.book(p), X.today()
		local list = {}
		for _, I in Land.ISLANDS do
			if b[Land.ID .. "_chest" .. I.id] == day then
				table.insert(list, I.id)
			end
		end
		X.tell(p, { chests = list, light = X.deeds ~= nil and X.deeds.light(p) })
	end
	local function chest(t: any, I: any)
		local q = Land.chest(I.id)
		if not q or not Land.OPEN[I.region] then
			return
		end
		local box = Instance.new("Part")
		box.Name = "ChestSpot"
		box.Anchored, box.CanCollide, box.CanTouch, box.CanQuery, box.Transparency = true, false, false, false, 1
		box.Size = V(1, 1, 1)
		box.CFrame = CFrame.new(place(I.id, q.x, q.z, 3))
		box.Parent = t.model
		local pp = Instance.new("ProximityPrompt")
		pp.Name, pp.ActionText, pp.ObjectText = "ChestPrompt", "Open", "Sky chest"
		pp.HoldDuration, pp.MaxActivationDistance, pp.RequiresLineOfSight = 0.35, 14, false
		pp.Parent = box
		pcall(function()
			pp.Triggered:Connect(function(p)
				P.open(p, I.id)
			end)
		end)
	end
	function P.open(p: any, id: string): boolean
		local root, q = Kit.rootOf(p), Land.chest(id)
		local I = Land.BY[id]
		if not root or not q or (root.Position - place(id, q.x, q.z, 3)).Magnitude > 26 then
			return false
		end
		local b, key = X.book(p), Land.ID .. "_chest" .. id
		if b[key] == X.today() then
			X.toast(p, "Empty. You had this one today.")
			return false
		end
		b[key] = X.today()
		tellChests(p)
		local C = Rules.CHEST
		P.prize(p, { region = I.region, pay = C.pay, xp = C.xp, chance = C.chance, stars = C.stars, title = "SKY CHEST", line = "Sky chest", log = "You found a chest on " .. I.name .. "." })
		return true
	end

	-- ── the island book ──
	-- (nothing new is left here for this rank: say what comes next, and what there is till then)
	function P.allDone(p: any, region: string)
		local q = P.quest(p)
		if q and not q.early and X.rank(p) < q.rank then
			task.delay(6, Kit.notice, L, { p }, {
				key = "sky:all:" .. region, level = "important", tone = "good", hold = 8, title = "ALL OF " .. string.upper(Land.REGIONS[region].name),
				text = string.format("%s waits for you at rank %s. Till then: notes on the board, and a chest on every island each day.", q.giver, Land.LETTER[q.rank]),
			})
		end
	end
	-- the nearest island of the region they are in that they have not set foot on (a region still shut to them has none)
	function P.newIsle(p: any): any
		local from = Land.BY[X.isle[p] or "I01"]
		local root = X.here[p]
		if X.rank(p) < Land.REGIONS[from.region].rank or not Land.OPEN[from.region] then
			return nil
		end
		local best, far = nil, 1e9
		for _, I in Land.ISLANDS do
			if I.region == from.region and not P.knows(p, I) then
				local at = place(I.id, 0, 0, 0)
				local d = if root then Kit.flat(root.Position, at) else I.n
				if d < far then
					best, far = I, d
				end
			end
		end
		return best
	end
	local function bit(I: any): (string, number)
		return if I.n <= 30 then "sky_book" else "sky_book2", 2 ^ ((I.n - 1) % 30)
	end
	function P.knows(p: any, I: any): boolean
		local f = flagsOf(p)
		local key, b = bit(I)
		return f ~= nil and math.floor((tonumber(f[key]) or 0) / b) % 2 == 1
	end
	function P.stamps(p: any, region: string): (number, number)
		local n, all = 0, 0
		for _, I in Land.ISLANDS do
			if I.region == region then
				all += 1
				n += if P.knows(p, I) then 1 else 0
			end
		end
		return n, all
	end
	local function stamp(p: any, I: any)
		local f = flagsOf(p)
		if not f or P.knows(p, I) then
			return
		end
		local key, b = bit(I)
		f[key] = (tonumber(f[key]) or 0) + b
		local n, all = P.stamps(p, I.region)
		if n == all then
			local A = Rules.BOOK.all
			P.prize(p, { region = I.region, pay = A.pay, xp = A.xp, shards = A.shards, chance = A.chance, stars = A.stars, title = string.upper(Land.REGIONS[I.region].name) .. ": ALL TEN ISLANDS", line = "All ten islands", log = "You have been on every island of " .. Land.REGIONS[I.region].name .. "." })
		elseif Land.REGIONS[I.region].hub ~= I.id then
			local root = X.here[p]
			if root then
				X.tell(p, { stamp = true, at = Kit.v3t(root.Position - V(0, 2.4, 0)) })
			end
			P.pay(p, { region = I.region, money = Rules.BOOK.pay, xp = Rules.BOOK.xp, title = string.upper(I.name), text = string.format("New island %d of %d", n, all), key = "book", level = "small" })
		end
		if n == all then
			P.allDone(p, I.region)
		end
		point(p)
	end

	-- ── what lives there ──
	local function near(I: any): (number, any)
		local best, who = 1e9, nil
		for p, root in X.here do
			if root.Parent and not (X.whale and X.whale.rides(p)) then
				local x, y, z = Land.of(root.Position)
				local d = math.sqrt((x - I.x) ^ 2 + (z - I.z) ^ 2) - I.r
				if math.abs(y - I.y) < 160 and d < best then
					best, who = d, p
				end
			end
		end
		return best, who
	end
	-- (a killing blow out here sets you down at the edge of the same island, and never ends anything)
	local function spare(m: any, p: any, hum: any): boolean
		local nest, root = m and m.sky, m and m.model and m.model.PrimaryPart
		return X.beaten(p, hum, nest and nest.isle and nest.isle.id, root and root.Position)
	end
	local function clear(nest: any)
		for _, m in nest.list do
			pcall(Npcs.removeMonster, m)
		end
		nest.list = {}
	end
	-- where the k-th of them stands: three to a group, so that you meet a few at once and not one far off
	local function lair(I: any, k: number): (number, number)
		local x, z = Land.spot(I.id, math.ceil(k / 3), 24)
		local a = (I.n * 1.7 + k * 2.4) % 6.28
		local ox, oz = x + math.cos(a) * 12, z + math.sin(a) * 12
		if Land.within(I, ox, oz) > 9 then
			return ox, oz
		end
		return x + (if k % 2 == 0 then 3 else -3), z
	end
	local function hatch(nest: any)
		local I = nest.isle
		local N = Rules.NEST
		local kinds = N.kinds[I.region]
		nest.by = {}
		nest.incident = nest.incident or E.ownIncident()
		local rank = Land.REGIONS[I.region].rank
		for k = 1, N.n[I.top] do
			local x, z = lair(I, k)
			local at = place(I.id, x, z, 3)
			local ok, m = pcall(Npcs.spawnMonster, rank, at, nest.incident, kinds[(I.n + k) % #kinds + 1], true)
			if ok and m then
				m.sky = nest
				m.onLethal = spare
				m.home = at
				-- (it stays on its island: nobody it can only reach by falling off is worth it)
				m.leash = { center = place(I.id, 0, 0, 0), size = Vector2.new(I.r * 1.5, I.r * 1.5) }
				m.only = function(kind: string, who: any): boolean
					local root = kind == "player" and X.here[who]
					if not root or not root.Parent or (X.whale and X.whale.rides(who)) then
						return false
					end
					local px, py, pz = Land.of(root.Position)
					return math.abs(py - I.y) < 26 and Land.within(I, px - I.x, pz - I.z) > -2
				end
				table.insert(nest.list, m)
			end
		end
		nest.up = #nest.list > 0
	end
	local function pay(nest: any)
		local N = Rules.NEST
		for p in nest.by do
			if X.here[p] then
				local worth = X.worth(p, "nest" .. nest.isle.id)
				P.pay(p, { region = nest.isle.region, money = N.pay * worth, xp = N.xp * worth, title = string.upper(nest.isle.name) .. " IS QUIET", key = "nest", level = "small" })
			end
		end
	end
	-- (somebody has both hands full there: a cart, mirrors, a trail, the wind. What lives there keeps away)
	local function busy(id: string): boolean
		for p in X.here do
			local q, k = P.quest(p)
			local s = q and k > 0 and q.steps[k]
			if s and s.isle == id and s.go ~= "guard" and X.deeds and X.deeds.GO[s.go] and s.go ~= "hunt" then
				return true
			end
		end
		return false
	end
	local function stepNest(nest: any, now: number)
		local I = nest.isle
		local d = near(I)
		if not nest.up then
			if d < Rules.NEST.near and now >= (nest.back or 0) and X.ground.stands(I.id) and not busy(I.id) then
				hatch(nest)
			end
			return
		end
		if d > Rules.NEST.far then
			clear(nest)
			nest.up, nest.back = false, 0
			return
		end
		for i = #nest.list, 1, -1 do
			local m = nest.list[i]
			local root = m.model and m.model.PrimaryPart
			if m.removed or m.hum.Health <= 0 or not root or not root.Parent then
				table.remove(nest.list, i)
				if root and root.Parent and not m.removed then
					local at = root.Position
					L.fx("kill", { at = { at.X, at.Y, at.Z }, rank = m.rank, kind = m.kind })
					if rng:NextNumber() < 0.16 then
						pcall(L.dropCrystal, at, m.rank, Land.ORIGIN.Y + I.y)
					end
					task.delay(0.6, function()
						pcall(Npcs.removeMonster, m)
					end)
				end
			else
				local x, y, z = Land.of(root.Position)
				if y < I.y - 12 or Land.within(I, x - I.x, z - I.z) < -1 then
					pcall(function()
						m.model:PivotTo(CFrame.new(m.home + V(0, 1, 0)))
						root.AssemblyLinearVelocity = Vector3.zero
					end)
				end
			end
		end
		if #nest.list == 0 then
			nest.up, nest.back = false, now + Rules.NEST.again
			pay(nest)
		end
	end
	do
		local hooks = S.HunterLive and S.HunterLive.killHooks
		if hooks then
			table.insert(hooks, function(m: any, life: any)
				local nest = m.sky
				if nest and nest.by then
					for p in X.here do
						local session = S.sessions[p]
						if session and L.lifeOf(session) == life then
							nest.by[p] = true
							P.count(p, "hunt")
						end
					end
				end
			end)
		end
	end

	-- (a guardian's island is its own)
	local function guarded(id: string): boolean
		for _, D in Rules.GUARDS or {} do
			if D.isle == id then
				return true
			end
		end
		return false
	end
	-- ── with the ground ──
	function P.onIsle(t: any)
		local I = t.isle
		for _, f in Rules.FOLK do
			if f.isle == I.id then
				stand(f)
			end
		end
		boards(t, I)
		chest(t, I)
		if Rules.NEST.kinds[I.region] and Land.REGIONS[I.region].hub ~= I.id and not guarded(I.id) then
			P.nests[I.id] = P.nests[I.id] or { isle = I, list = {}, by = {}, back = 0 }
		end
		if Land.REGIONS[I.region].hub == I.id and Land.OPEN[I.region] then
			-- the way home
			local w = Land.wharf(I.id)
			local side = V(-w.out.Z, 0, w.out.X)
			local at = place(I.id, w.x - w.out.X * 15 + side.X * -21, w.z - w.out.Z * 15 + side.Z * -21, 4.4)
			Kit.board(t.model, { name = "SkyHome", at = CFrame.new(at) * CFrame.Angles(0, w.turn, 0), size = V(6.4, 4, 0.4), fixed = true, color = BLUE, text = "WIND GATE\nBack to the city", action = "Go back", object = "The city", hold = 0.25, reach = 11, onUse = function(p)
				X.home(p, "The wind brings you back to the city.")
			end })
		end
	end
	function P.offIsle(t: any)
		local I = t.isle
		for _, f in Rules.FOLK do
			if f.isle == I.id and P.folk[f.name] then
				pcall(Npcs.removeResponder, P.folk[f.name])
				P.folk[f.name] = nil
			end
		end
		if P.nests[I.id] then
			clear(P.nests[I.id])
			P.nests[I.id] = nil
		end
	end
	function P.left(p: any)
		P.goal[p], P.jobs[p], P.since[p], P.items[p] = nil, nil, nil, nil
		P.asked[p], P.called[p], P.on10[p], P.thanks[p] = nil, nil, nil, nil
	end

	-- ── the whale says who stepped on and who got off ──
	function P.whale(W: any)
		table.insert(W.boarded, function(p: any)
			local q, k = P.quest(p)
			if q and q.steps[k] and q.steps[k].go == "board" then
				on(p)
			end
		end)
		table.insert(W.landed, function(p: any, hub: string)
			local q, k = P.quest(p)
			local s = q and q.steps[k]
			if s and (s.go == "wake" or s.go == "land") then
				if s.go == "land" and s.isle == hub then
					on(p)
				elseif s.go == "wake" and q.steps[k + 1] and q.steps[k + 1].isle == hub then
					put(p, k + 2)
					point(p)
				else
					put(p, 1) -- (the case waits for the next round)
					point(p)
				end
			end
		end)
	end

	-- ── ten times a second ──
	local secondAt = 0
	function P.step(now: number, _dt: number)
		local second = now >= secondAt
		if second then
			secondAt = now + 0.5
			for _, nest in P.nests do
				stepNest(nest, now)
			end
		end
		for p, root in X.here do
			if not root.Parent then
				continue
			end
			if not P.goal[p] then
				P.asked[p] = P.asked[p] or now + 3
				point(p)
				tellChests(p)
			elseif second and P.on10[p] ~= X.isle[p] then
				P.on10[p] = X.isle[p]
				point(p)
			end
			local q, k = P.quest(p)
			local s = q and k > 0 and q.steps[k] or nil
			local rides = X.whale and X.whale.rides(p)
			-- (what she calls after you, once the last thing on the screen has been read)
			if q and q.early and P.asked[p] and now >= P.asked[p] and P.called[p] ~= q.id then
				P.called[p] = q.id
				-- (a card that waits its turn: a plain word was let go while what the last job gave still lay on the screen)
				Kit.notice(L, { p }, { key = "sky:ask:" .. q.id, level = "important", title = "KESSA", text = (if P.thanks[p] then P.thanks[p] .. " " else "") .. q.ask, tone = "info", hold = if P.thanks[p] then 8 else 6 })
				P.thanks[p] = nil
			end
			if s and s.go == "fetch" and s.secs and now - (P.since[p] or now) > s.secs then
				put(p, s.back or 1)
				X.how(p, s.late)
				point(p)
			elseif s and s.go == "fetch" and not P.jobs[p] then
				local at = place(s.isle, s.at[1], s.at[2], 2)
				if (root.Position - at).Magnitude < 13 then
					X.tell(p, { got = true, at = Kit.v3t(at) })
					on(p)
				end
			elseif s and X.deeds and X.deeds.GO[s.go] then
				if not P.jobs[p] and X.deeds.tick(p, root, s, now) then
					X.tell(p, { got = true, at = Kit.v3t(root.Position) })
					on(p)
				end
			elseif s and s.secs and now - (P.since[p] or now) > s.secs then
				put(p, s.back or 1)
				X.how(p, s.late)
				point(p)
			elseif s and (s.go == "wake" or s.go == "land") then
				if rides then
					local _, ph = X.whale.place()
					if s.go == "wake" and not ph.dock and ph.s > 0.5 then
						on(p)
					end
				elseif s.go == "wake" or s.go == "land" then
					-- (they let go of it: the case is back with Varo)
					put(p, 1)
					point(p)
				end
			end
			local j = P.jobs[p]
			if j and j.id == "post" and (root.Position - j.at).Magnitude < 15 then
				X.tell(p, { got = true, at = Kit.v3t(j.at) })
				P.count(p, "post")
			end
			if second and not rides then
				local I = Land.BY[X.isle[p] or ""]
				if I then
					local x, y, z = Land.of(root.Position)
					if math.abs(y - I.y) < 20 and Land.within(I, x - I.x, z - I.z) > 0 then
						stamp(p, I)
					end
				end
			end
		end
	end

	-- ── the card on the right ──
	-- (its line on the screen: "To Tovan", "To the whale")
	local function to(name: any): string
		return "To " .. (string.gsub(tostring(name), "^The ", "the "))
	end
	function P.view(p: any, card: any, root: any): boolean
		local j = P.jobs[p]
		if j then
			card.title, card.sub = j.def.name, j.words
			card.objective = j.words
			card.progress = if j.need > 1 then { have = j.n, need = j.need, label = "Ended" } else nil
			card.at = if j.at then Kit.v3t(j.at) else card.at
			return true
		end
		local q, k = P.quest(p)
		if q and k > 0 then
			local s = q.steps[k]
			card.title, card.sub = q.name, s.line
			card.objective = s.line
			local g = P.goal[p]
			card.line = to(if g and g.name then g.name else s.name) -- (the line on the screen: who or what the light stands over)
			card.at = if g and g.at then Kit.v3t(g.at) else card.at
			local a = X.deeds and X.deeds.at[p]
			if a and a.s == s and a.need and s.unit then
				card.progress = { have = a.n, need = a.need, label = s.unit }
			end
			-- (you are there: what to do and how much is left of it, not where to go. The line has room for 20 letters)
			if s.there and X.isle[p] == s.isle or (s.go == "race" and a and a.t0) then
				local n, need = a and a.n or 0, a and a.need or 0
				if s.go == "race" and a then
					n, need = a.k - 1, #s.at
				end
				card.line = if string.find(s.there, "%%d") then string.format(s.there, n, need) else s.there
			end
			if s.secs and not (X.deeds and X.deeds.GO[s.go]) then
				card.left = math.max(0, math.ceil(s.secs - (os.clock() - (P.since[p] or os.clock()))))
			end
			return true
		end
		local I = Land.BY[X.isle[p] or "I01"]
		local n, all = P.stamps(p, I.region)
		card.objective = string.format("Step on all %d islands of %s for a prize.", all, Land.REGIONS[I.region].name)
		card.progress = { have = n, need = all, label = "Islands" }
		-- (somebody has work for you: who, how far, and the light stands over them already. Nobody has: where you are, with no
		-- way to go beside it; it said how far the first quay was, after the name of the island you stood on)
		local g = P.goal[p]
		if q and g and g.at and g.name then
			local yours = X.rank(p) >= q.rank
			card.title, card.at = (if yours then "Talk to " else "Next island: ") .. g.name, Kit.v3t(g.at)
			card.line = to(g.name)
			if yours then
				card.objective = "Follow the light. A new quest starts there."
			end
		elseif root then
			card.at = Kit.v3t(root.Position)
		end
		return true
	end

	-- ── the mod menu ──
	function P.menu(p: any, to: any): (boolean, string?, string?)
		if to == "round" then
			-- (Kessa's round from its start, whatever the rank)
			local f = flagsOf(p)
			if not f then
				return true, "Nobody is there."
			end
			f.sky_quest, f.sky_step, f.sky_early, f.sky_estep, f.sky_round = math.max(1, tonumber(f.sky_quest) or 0), nil, nil, nil, true
			P.jobs[p], P.goal[p], P.called[p], P.asked[p] = nil, nil, nil, os.clock() + 2
			if X.deeds then
				X.deeds.clear(p)
			end
			local m = manOf("Kessa")
			X.put(p, m.isle, m.look[1], m.look[2], place(m.isle, m.at[1], m.at[2], 0))
			point(p)
			return true, nil, "Kessa's round: six small jobs on the first ten islands."
		end
		local n = type(to) == "string" and tonumber(string.match(to, "^q(%d+)$"))
		if n and Rules.QUESTS[n] then
			local f = flagsOf(p)
			if not f then
				return true, "Nobody is there."
			end
			f.sky_quest, f.sky_step = n - 1, nil
			P.jobs[p], P.goal[p] = nil, nil
			local m = manOf(Rules.QUESTS[n].giver)
			X.put(p, m.isle, m.look[1], m.look[2], place(m.isle, m.at[1], m.at[2], 0))
			point(p)
			return true, nil, Rules.QUESTS[n].name .. ": talk to " .. m.name .. "."
		elseif type(to) == "string" and string.sub(to, 1, 4) == "nest" then
			local I = Land.BY[({ nest = "I06", nest2 = "I17", nest3 = "I24", nest4 = "I35", nest5 = "I43", nest6 = "I53" } :: any)[to] or "I06"]
			local x, z = Land.spot(I.id, 1, 24)
			local d = math.max(1, math.sqrt(x * x + z * z))
			X.put(p, I.id, x - x / d * 44, z - z / d * 44, place(I.id, x, z, 0))
			local nest = P.nests[I.id]
			if nest then
				nest.back = 0
			end
			return true, nil, I.name .. ": they live here."
		end
		return false
	end
	return P
end

return Play
