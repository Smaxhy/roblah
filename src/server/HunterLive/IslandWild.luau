--[[
	AN ISLAND THAT ISN'T TAME (BitLeveling, server; beside IslandDay). A quiet day on Kettlehorn: any Hunter may go, and
	what lives there is still out. Everything is Games/BitLeveling/IslandArcs.DAY.<id>.wild:

	  packs    kettlekin where they belong, as strong as the place: E-rank on the beach, S-rank at the rim. They are only
	           there while somebody is near. So many packs put out in a day pay once
	  veins    black glass by the lava, each once a day for everybody
	  chests   the island's hidden ones, filled again each day
	  the drum in the crater. Beat it once and everybody up there is told who is with them; beat it again and Old Bellows
	           wakes: his whole fight (IslandBellows), against whoever stands in the crater. Lava shuts the way in. Who
	           falls is out of it and can watch from the ledge; when nobody is left he sleeps again. Then the drum rests

	The island's own engine does the work (IslandOps in its day mode: monsters, things, the lord), with the lava's rules
	(IslandLava) and the kin's ways (LavaKinWays) as in the arc, and none of the arc's stages.

		Wild.new(L, tools, R, D, help, v) -> W      v: the visit (IslandDay); W is v.wild
		W.fell(player, hum) -> bool   somebody went down: out of the fight, or carried to the beach
		W.view(player, card)          what the quiet day's card says of it
		W.up(player)                  into the crater, by the drum (the mod menu)
		W.wake(player) -> string?     beat the drum, twice in one (the mod menu, tests); why not
		W.state                       "still" | "asked" | "fight" | "rest"
		W.close()
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Wild = {}
local V = Vector3.new
Wild.TICK = 0.15
local NEAR, FAR = 270, 380 -- (a pack is up while somebody is this near; and gone again past that)
local LETTERS = { "E", "D", "C", "B", "A", "S" }

function Wild.new(L: any, tools: any, R: any, D: any, help: any, v: any): any
	local Kit, E = tools.Kit, tools.E
	local S = L.S
	local cfg = v.day.wild
	local Data = R.data
	local Shared = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim"))
	local Scaling = require(Shared:WaitForChild("Hunter"):WaitForChild("Scaling")) :: any
	local Rules = require(Shared:WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("LavaRules")) :: any
	local Ops = require(script.Parent:WaitForChild("IslandOps")) :: any
	local Rides = require(Shared:WaitForChild("Hunter"):WaitForChild("Rides")) :: any
	local Progression = require(Shared:WaitForChild("Hunter"):WaitForChild("Progression")) :: any
	local W: any = { state = "still", packs = {}, crew = {}, fought = {}, veins = {} }
	local rng = Random.new(math.floor(v.t0) % 100000 + 7)
	local ops = Ops.new(L, tools, R, v)
	local lava = ops.acts.lava
	local ev = E.private({ kind = "isleday", rank = 6, at = v.camp, data = {}, title = v.def.name, sub = "" })
	W.ops, W.ev, W.lava = ops, ev, lava
	local K: any = nil
	local T = ops.acts.story.bellows

	local function toast(p: any, text: string)
		pcall(S.pushTo, p, { toast = text })
	end
	local function dataOf(p: any): any
		local session = S.sessions[p]
		return session and session.profile and session.profile.Data
	end
	local function book(p: any): any
		local data = dataOf(p)
		if not data then
			return {}
		end
		data.islandDay = type(data.islandDay) == "table" and data.islandDay or {}
		return data.islandDay
	end
	local function today(): number
		return math.floor(R.now() / 86400)
	end
	local function rankOf(p: any): number
		return math.clamp(math.max(1, E.rankOfPlayer(p)), 1, 6)
	end
	local function up(p: any): boolean -- (on their feet)
		local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		return hum ~= nil and hum.Health > 0 and Kit.rootOf(p) ~= nil
	end
	local function inHall(p: any, more: number?): boolean
		local r = Kit.rootOf(p)
		if not r then
			return false
		end
		local q, H = r.Position - v.origin, Rules.HALL
		return (q.X - H[1]) ^ 2 + (q.Z - H[2]) ^ 2 < (H[3] + (more or 0)) ^ 2 and q.Y > H[4]
	end
	local function inCrater(): { any }
		local out = {}
		for _, p in R.players(v.arc) do
			if up(p) and inHall(p) then
				table.insert(out, p)
			end
		end
		return out
	end
	local function names(list: { any }): string
		local out = {}
		for i, p in list do
			if i <= 4 then
				table.insert(out, p.DisplayName or p.Name)
			end
		end
		return table.concat(out, ", ") .. (if #list > 4 then string.format(" and %d more", #list - 4) else "")
	end
	local function ledge(): (Vector3, Vector3)
		local q = cfg.drum.ledge
		return v.at(q[1], q[2], 4), v.at(cfg.drum.at[1], cfg.drum.at[2], 4)
	end
	local function putOut(p: any)
		local at, to = ledge()
		help.place(p, at + V((p.UserId % 5 - 2) * 2.6, 0, (p.UserId % 3) * 2.6), to)
		help.safeFor(p, 4)
	end

	-- ── the packs ──
	local function glass(p: any, n: number): string?
		local session = S.sessions[p]
		local life = session and L.lifeOf(session)
		if not life then
			return nil
		end
		ops.material(life, n)
		return ops.materialWords(n)
	end
	local function credit(pack: any)
		for p, had in pack.dealt do
			local c = ev.scores[p]
			local root = Kit.rootOf(p)
			if not c or c.dealt <= had or not p.Parent or not root or Kit.flat(root.Position, pack.g.at) > 260 then
				continue
			end
			local b = book(p)
			local was = b[v.arc .. "_packs"]
			local n = if type(was) == "table" and was.day == today() then (tonumber(was.n) or 0) + 1 else 1
			b[v.arc .. "_packs"] = { day = today(), n = n }
			if v.first then
				v.first.did(p, "pack")
			end
			local H = cfg.hunt
			if n == H.need then
				local own = rankOf(p)
				local money = math.max(1, math.floor(Kit.data().MISSION_PAY[own] * H.money + 0.5))
				local got = glass(p, H.glass)
				E.give(p, S.sessions[p], {
					xp = math.floor(Data.REWARD[v.arc].xp[own] * H.xp + 0.5), money = money, shards = 0, why = "event", stats = {},
					log = string.format("You put out %d packs of kettlekin on %s.", n, v.def.name),
					notice = { key = "isleday:hunt", level = "important", title = "FOUR PACKS PUT OUT", text = string.format("%d packs put out: %s and %s.", n, Kit.cash(S, money), got or "a story"), tone = "good" },
				})
			end
		end
	end
	local function setOut(pack: any, now: number)
		local def = pack.def
		local pos = v.at(def.at[1], def.at[2], 1)
		if def.round then
			pack.leg = rng:NextInteger(1, #def.round)
			pos = v.at(def.round[pack.leg][1], def.round[pack.leg][2], 1)
		end
		if #K.near(pos, NEAR) == 0 or not K.clearOf(pos, 46) then
			return
		end
		pack.g.at = pos
		K.ring(pack.g, def.kinds, def.n, 2, 13)
		pack.out = #pack.g.list > 0
		pack.nextLeg = now + 7
		pack.dealt = {}
		for _, p in R.players(v.arc) do
			pack.dealt[p] = ev.scores[p] and ev.scores[p].dealt or 0
		end
	end
	local function stepPack(pack: any, now: number)
		local g = pack.g
		K.prune(g)
		if not pack.out then
			if now >= pack.back then
				setOut(pack, now)
			end
			return
		end
		if #g.list == 0 then
			pack.out = false
			pack.back = now + 100
			credit(pack)
			return
		end
		for _, p in K.near(g.at, NEAR) do
			pack.dealt[p] = pack.dealt[p] or (ev.scores[p] and ev.scores[p].dealt or 0)
		end
		if #K.near(g.at, FAR) == 0 then
			K.drop(g)
			pack.out, pack.back = false, now + 4
			return
		end
		local round = pack.def.round
		if round and now >= pack.nextLeg then
			pack.nextLeg = now + 9
			for _, m in g.list do
				if m.target ~= nil then
					return
				end
			end
			pack.dir = pack.dir or 1
			if pack.leg + pack.dir > #round or pack.leg + pack.dir < 1 then
				pack.dir = -pack.dir
			end
			pack.leg += pack.dir
			g.at = v.at(round[pack.leg][1], round[pack.leg][2], 1)
			for i, m in g.list do
				m.home = g.at + V((i - 2) * 6, 0, (i % 2) * 6)
				pcall(function()
					m.hum:MoveTo(m.home)
				end)
			end
			pack.nextLeg = now + 16
		end
	end

	-- ── the glass ──
	local function vein(k: number, q: { number })
		local B = v.B
		B.group("Veins")
		local y = v.land.floor(q[1], q[2])
		for i = 0, 4 do
			local a = i * 1.26 + k
			local long = 4.2 + (i * 7 + k * 3) % 4 * 0.9
			local lean = CFrame.Angles(0.34 * math.sin(a), a, -0.34 * math.cos(a))
			B.put("GlassShard", V(q[1] + math.cos(a) * 1.7, y + long * 0.3, q[2] + math.sin(a) * 1.7), V(1.5, long, 1.3), Color3.fromRGB(44, 38, 52):Lerp(Color3.fromRGB(116, 44, 40), i % 3 * 0.32), Enum.Material.Glass, false, lean, { role = "crystal_shard" })
		end
		B.put("GlassFoot", V(q[1], y + 0.2, q[2]), V(5, 1, 4.6), Color3.fromRGB(52, 46, 54), Enum.Material.Basalt, false, CFrame.Angles(0, k, 0), { role = "rock_mass" })
		W.veins[k] = K.thing({
			name = "KettleGlass", keep = true, at = v.at(q[1], q[2], 2), size = V(4, 4, 4), clear = 1, verb = "Break it off", object = "Kettle glass", hold = 1.4, reach = 9,
			on = function(player)
				local b = book(player)
				local key = v.arc .. "_vein" .. k
				if b[key] == today() then
					toast(player, "You took this one today. It grows back by tomorrow.")
					return false
				end
				local got = glass(player, 1)
				if got then
					b[key] = today()
					toast(player, "You have " .. got .. " more. The craft bench knows what to do with it.")
					if v.first then
						v.first.did(player, "vein")
					end
				end
				return got ~= nil
			end,
		})
	end

	-- ── THE DRUM ──
	local drum: any = nil
	local function ask(text: string, object: string)
		pcall(function()
			drum.prompt.ActionText, drum.prompt.ObjectText = text, object
		end)
	end
	local function still()
		W.state = "still"
		ask("Beat the drum", "Old drum")
	end
	local function rest(seconds: number)
		W.state, W.restUntil = "rest", os.clock() + seconds
		ask("Listen", "The drum is resting")
	end
	-- everybody who is in his fight and still up
	local function crew(): { any }
		local out = {}
		for p in W.crew do
			if p.Parent then
				table.insert(out, p)
			end
		end
		return out
	end
	local function open()
		ops.crew = nil
		ops.unseal("RimSeal")
		R.light(v.arc, nil)
	end
	local function pay()
		local B = Scaling.BELLOWS.pay
		local list = E.standings(ev)
		for place, e in list do
			local p = e.player
			if not W.fought[p] then
				continue
			end
			local b, own = book(p), rankOf(p)
			local first = b[v.arc .. "_bellows"] ~= today()
			local P = if first then B.first else B.again
			b[v.arc .. "_bellows"] = today()
			local session = S.sessions[p]
			local life = session and L.lifeOf(session)
			if not life then
				continue
			end
			local had = S.opened.have(life)
			local bits = {}
			local n = glass(p, P.glass)
			if n then
				table.insert(bits, n)
			end
			-- (one of the mountain's own arms, the first time this record puts him down)
			if not b.bellowsArm then
				local found = ops.arm(p, life, 4)
				if found then
					b.bellowsArm = true
					table.insert(bits, found)
				end
			end
			-- (and what stood at the crater's edge and watched)
			local ram = Rides.wonBy("bellows_asleep", Progression.classKey(L.classOf(life)), life.flags)
			if ram then
				table.insert(bits, string.format("a %s that lets you ride it", ram.name))
				toast(p, string.format("A %s has followed you down. Call it from Mounts.", ram.name))
			end
			life.flags.bellows_asleep = true
			local money = math.max(1, math.floor(Kit.data().MISSION_PAY[own] * P.money + 0.5))
			E.give(p, session, { xp = math.floor(Data.REWARD[v.arc].xp[own] * P.xp + 0.5), money = 0, shards = if first then Data.REWARD[v.arc].shards else 6, why = "event", stats = { bosses = 1 } })
			Kit.grant(L, p, {
				money = money, loot = { rank = own, chance = 1, minStars = P.stars },
				log = string.format("You woke Old Bellows on %s and put him back to sleep%s. You brought home %s.", v.def.name, if #list > 1 then " with " .. names(crew()) else ", alone", table.concat(bits, ", ")),
			}, nil, nil, { title = if #list > 1 then string.format("OLD BELLOWS SLEEPS  ·  #%d", place) else "OLD BELLOWS SLEEPS", what = "hoard", rank = 6 }, had)
			if not first then
				toast(p, "He has paid you in full once today. Tomorrow he is worth more again.")
			end
		end
	end
	local function over(outcome: string)
		local took = os.clock() - (W.began or os.clock())
		if outcome == "won" then
			pay()
			local who = {}
			for p in W.fought do
				if p.Parent then
					table.insert(who, p)
				end
			end
			tools.news(string.format("%s beat the drum on %s and put Old Bellows back to sleep in %d minutes.", if #who > 3 then "A crew of " .. #who else names(who), v.def.name, math.max(1, math.floor(took / 60 + 0.5))), "good")
			ops.acts.bellows.off()
			open()
			rest(cfg.drum.calm)
		else
			ops.dayOff()
			open()
			rest(cfg.drum.again)
		end
		W.last = { outcome = outcome, took = took, crew = W.crew, fought = W.fought }
		W.crew, W.fought, W.back = {}, {}, {}
		ev.scores = {}
		for _, pack in W.packs do
			pack.dealt = {}
		end
	end
	W.over = over
	local function wake(): string?
		local who = inCrater()
		if #who == 0 then
			return "Nobody is in the crater."
		elseif D.left < cfg.drum.need then
			return "The sea closes too soon for this. Come back after the arc."
		end
		W.state, W.began, W.crew, W.fought, W.back = "fight", os.clock(), {}, {}, {}
		ev.scores = {}
		for _, pack in W.packs do
			pack.dealt = {}
		end
		for _, p in who do
			W.crew[p], W.fought[p] = true, true
			E.scoreOf(ev, p).pts = 0
		end
		ask("Listen", "Too late")
		ops.crew = crew
		lava.wake()
		K.seal("RimSeal")
		-- (whoever is up at the rim but not on its floor is on the outside of it)
		ops.finale(os.clock())
		return nil
	end
	-- beaten once: who is here. Beaten again: he wakes
	local function beat(player: any): boolean
		local now = os.clock()
		if W.state == "fight" then
			return false
		elseif W.state == "rest" then
			local left = math.max(1, math.ceil((W.restUntil - now) / 60))
			toast(player, string.format("It still hums. You can beat it again in %d minute%s.", left, if left == 1 then "" else "s"))
			return false
		elseif W.state == "asked" then
			local why = wake()
			if why then
				toast(player, why)
				still()
			end
			return why == nil
		end
		local who = inCrater()
		W.state, W.askedUntil = "asked", now + 12
		ask("Wake him", string.format("Old Bellows, with %d here", #who))
		Kit.notice(L, who, {
			key = "isleday:drum", level = "fight", title = "WAKE OLD BELLOWS?", tone = "danger", ends = workspace:GetServerTimeNow() + 11,
			text = string.format("Beat it again and he wakes for %s. Nobody gets in or out.", if #who == 1 then "you, alone" else names(who)),
		})
		return true
	end
	W.beat = beat
	-- into the crater, beside the drum (the mod menu)
	function W.up(player: any)
		local q = cfg.drum.at
		help.place(player, v.at(q[1] - 9, q[2] - 12, 4), v.at(0, -238, 20))
		help.safeFor(player, 4)
	end
	function W.wake(_player: any?): string?
		if W.state == "fight" then
			return "He is awake."
		end
		local why = wake()
		return why
	end
	local function stepFight(now: number)
		for p in table.clone(W.crew) do
			if not p.Parent or not Kit.rootOf(p) then
				W.crew[p] = nil
			elseif not inHall(p, 60) and not ops.acts.filming() then
				W.crew[p] = nil
				toast(p, "You left the crater. The lava closed behind you.")
			end
		end
		-- (his friends held him: once each, whoever he put out is let back in, onto the shore by the way in)
		for p, at in W.back do
			if type(at) == "number" and now >= at and #crew() > 0 and not ops.acts.filming() then
				W.back[p] = false
				local hum = p.Parent and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if hum and v.ashore[p] then
					hum.Health = math.max(hum.Health, hum.MaxHealth * T.back.health)
					W.crew[p] = true
					if not ops.acts.bellows.back(p) then
						W.up(p)
					end
					help.safeFor(p, 4)
					toast(p, "They held him. You're back in. This was the only time.")
				end
			end
		end
		for _, p in inCrater() do
			if not W.crew[p] then
				putOut(p)
				toast(p, "The lava has shut the crater. Wait until it's over.")
			end
		end
		if next(W.crew) == nil then
			over("lost")
		elseif now - W.began > cfg.drum.limit then
			for _, p in crew() do
				toast(p, "He is tired of you. The lava comes up, and he goes back to sleep.")
				putOut(p)
			end
			over("lost")
		end
	end

	-- ── somebody went down ──
	function W.fell(player: any, hum: any?): boolean
		if W.state == "fight" and W.crew[player] then
			W.crew[player] = nil
			if hum then
				hum.Health = math.max(1, hum.MaxHealth * 0.5)
			end
			putOut(player)
			local n = #crew()
			local again = n > 0 and W.back[player] == nil
			W.back[player] = if again then os.clock() + T.back.after else false
			Kit.notice(L, player, { key = "island:fell", level = "fight", title = "HE PUT YOU OUT", text = if again then string.format("%d still on their feet in there. If they hold him, you get back in once.", n) elseif n > 0 then string.format("%d still on their feet in there.", n) else "Nobody is left. He goes back to sleep, and the drum rests for a moment.", tone = "danger", ends = workspace:GetServerTimeNow() + (if again then T.back.after else 6) })
			return true
		end
		if hum then
			hum.Health = math.max(1, hum.MaxHealth * 0.6)
		end
		help.place(player, v.camp + V(0, 4, 0), v.entry)
		help.safeFor(player, 6)
		toast(player, "Doctor Crewe's people carried you back to the beach.")
		return true
	end

	-- ── the card ──
	-- how many packs this Hunter has put out today
	local function hunted(p: any): number
		local was = book(p)[v.arc .. "_packs"]
		return if type(was) == "table" and was.day == today() then tonumber(was.n) or 0 else 0
	end
	-- the nearest pack they can take: near their own rank if there is one, else a weaker one.
	-- One that has just been beaten counts as further off: it comes back in a minute and a half
	local function packFor(p: any, at: Vector3): (any, number)
		local own, now = rankOf(p), os.clock()
		local best, far, weak, weakFar = nil, math.huge, nil, math.huge
		for _, pack in W.packs do
			local r = pack.def.rank
			if r > own then
				continue
			end
			local d = Kit.flat(at, pack.g.at) + (if not pack.out and pack.back - now > 5 then 3000 else 0)
			if r >= own - 2 and d < far then
				best, far = pack, d
			elseif d < weakFar then
				weak, weakFar = pack, d
			end
		end
		best = if best and (far < 3000 or weakFar >= 3000) then best else weak or best
		return best, if best then Kit.flat(at, best.g.at) else 0
	end
	-- WHAT THERE IS TO DO UP HERE TODAY, each with how far: packs that pay, glass to break, and him
	local function todo(p: any, at: Vector3, out: any)
		local b, own = book(p), rankOf(p)
		local need, n = cfg.hunt.need, hunted(p)
		local goals = {}
		local pack, far = nil, 0
		if n < need then
			pack, far = packFor(p, at)
		end
		table.insert(goals, { name = "Packs", task = "Four put out in a day pay once.", have = math.min(n, need), need = need, far = if pack then math.floor(far + 0.5) else nil, done = n >= need })
		local got, glassFar = 0, math.huge
		for k, q in cfg.veins do
			if b[v.arc .. "_vein" .. k] == today() then
				got += 1
			else
				glassFar = math.min(glassFar, Kit.flat(at, v.at(q[1], q[2], 0)))
			end
		end
		table.insert(goals, { name = "Black glass", task = "Break it off beside the lava. The craft bench uses it.", have = got, need = #cfg.veins, far = if glassFar < math.huge then math.floor(glassFar + 0.5) else nil, done = got >= #cfg.veins })
		local drumAt = v.at(cfg.drum.at[1], cfg.drum.at[2], 6)
		table.insert(goals, { name = "Old Bellows", task = "Beat the drum in the crater twice, and he wakes.", have = 0, need = 1, far = math.floor(Kit.flat(at, drumAt) + 0.5), done = b[v.arc .. "_bellows"] == today() })
		out.goals = goals
		-- (two lights: the drum, always; and the nearest pack until four have paid, then the stamp book's next place)
		local marks, names = { Kit.v3t(drumAt) }, { "The drum" }
		if pack then
			out.objective = string.format("Put out %d more pack%s. The light shows one you can take.", need - n, if need - n == 1 then "" else "s")
			table.insert(marks, Kit.v3t(pack.g.at + V(0, 5, 0)))
			table.insert(names, LETTERS[pack.def.rank] .. "-rank pack")
		elseif out.progress and out.progress.have < out.progress.need and out.marks then
			table.insert(marks, out.marks[1])
			table.insert(names, out.markNames[1])
		end
		out.marks, out.markNames = marks, names
		-- (the one line on the screen: what is next, and the way there)
		out.line = if pack then string.format("Packs today %d of %d", n, need) else "The drum"
		out.lineAt = if pack then marks[2] else marks[1]
		out.how = if own >= 6 then "Beat the drum in the crater. Old Bellows is worth the climb." elseif own >= 4 then "Climb as high as you dare. Take three friends to the drum." else "Stay near the beach. The higher you climb, the stronger they get."
	end
	-- (for IslandFirst: where the next pack and the next glass are)
	function W.packAt(p: any, from: Vector3): Vector3?
		local pack = packFor(p, from)
		return pack and pack.g.at
	end
	function W.veinAt(p: any, from: Vector3): Vector3?
		local best, far, b = nil, math.huge, book(p)
		for k, q in cfg.veins do
			local at = v.at(q[1], q[2], 2)
			local d = Kit.flat(from, at)
			if b[v.arc .. "_vein" .. k] ~= today() and d < far then
				best, far = at, d
			end
		end
		return best
	end
	function W.view(player: any, out: any)
		local root = Kit.rootOf(player)
		if not root then
			return
		end
		lava.view(player, out)
		local f = ops.fight
		local body = f and f.m and f.m.model.PrimaryPart
		if W.crew[player] and body then
			out.sub = string.format("%d in the crater", #crew())
			out.boss = { name = v.def.boss.name, hp = math.max(0, math.floor(f.m.hum.Health)), maxHp = math.floor(math.max(1, f.max)), phase = f.phase, phases = v.def.boss.phases }
			out.progress = nil
			out.marks, out.markNames = { Kit.v3t(body.Position) }, { v.def.boss.name }
			out.line, out.lineAt = string.format("%s %d/%d", v.def.boss.name, f.phase or 1, v.def.boss.phases or 1), out.marks[1]
			if f.split then
				out.progress = { have = f.split.held or 0, need = 3, label = f.split.label or "Held at once" }
				out.objective = v.def.boss.split.say
			else
				out.objective = v.def.boss.line
				ops.acts.bellows.view(player, out)
			end
			return
		end
		if W.state == "fight" and inHall(player, 130) then
			out.objective = "The crater is shut. Wait until it's over."
			out.near = true
			out.line, out.lineAt = "The crater is shut", nil
			return
		end
		todo(player, root.Position, out)
		-- (how strong what lives here is: the place says it before the first blow does)
		local best, d = nil, 260
		for _, pack in W.packs do
			local far = Kit.flat(root.Position, pack.g.at)
			if far < d then
				best, d = pack, far
			end
		end
		if best then
			out.sub = string.format("%s-rank kettlekin near you", LETTERS[best.def.rank])
			if best.def.rank > rankOf(player) + 1 then
				out.objective = string.format("%s-rank kettlekin near you. Too strong for you alone.", LETTERS[best.def.rank])
				out.how = out.objective
				out.warn = true
				out.line, out.lineAt = LETTERS[best.def.rank] .. "-rank pack near", Kit.v3t(best.g.at)
			end
		end
		if inHall(player) then
			out.near = true -- (in the crater nothing else is on their card)
			out.objective = if W.state == "rest" then "He sleeps. The drum still hums." else "The drum by the way in wakes Old Bellows."
			out.marks, out.markNames = { Kit.v3t(v.at(cfg.drum.at[1], cfg.drum.at[2], 6)) }, { "The drum" }
			out.line, out.lineAt = if W.state == "rest" then "He sleeps" else "Beat the drum", out.marks[1]
		end
	end

	-- ── the clock ──
	local last, slow = os.clock(), 0
	local function step(now: number)
		local dt = math.clamp(now - last, 0, 1)
		last = now
		ops.dayStep(now, dt)
		if W.state == "fight" then
			stepFight(now)
		elseif W.state == "asked" and now >= W.askedUntil then
			still()
		elseif W.state == "rest" and now >= W.restUntil then
			lava.wake()
			still()
		end
		slow += dt
		if slow < 0.8 then
			return
		end
		slow = 0
		if #R.players(v.arc) == 0 or ops.acts.filming(now) then
			return
		end
		for _, pack in W.packs do
			stepPack(pack, now)
		end
	end
	W.step = step

	function W.close()
		if W.closed then
			return
		end
		W.closed = true
		if W.state == "fight" then
			ops.dayOff()
		end
		ops.clear()
		E.dismiss(ev)
		R.light(v.arc, nil)
	end

	-- ── it all stands ──
	K = ops.day({
		ev = ev, over = over,
		-- (his sparks: two for one Hunter, one more for each other)
		adds = function(n: number): number
			return math.min(n, 1 + #crew())
		end,
	})
	lava.erupt() -- (the way up has been open since the mountain blew it out)
	K.chests()
	for i, q in cfg.packs do
		local g = K.group("wild" .. i, v.at(q.at[1], q.at[2], 1), 92)
		g.rank, g.hp, g.bite = q.rank, Scaling.KETTLE.hp[q.rank], Scaling.KETTLE.bite[q.rank]
		table.insert(W.packs, { def = q, g = g, back = 0, out = false, dealt = {} })
	end
	for k, q in cfg.veins do
		vein(k, q)
	end
	local at = v.at(cfg.drum.at[1], cfg.drum.at[2], 5)
	drum = K.thing({ name = "WakeDrum", keep = true, at = at, size = V(5, 5, 5), clear = 1, verb = "Beat the drum", object = "Old drum", hold = 1.2, reach = 13, on = beat })
	W.drum = drum
	task.spawn(function()
		while not W.closed and R.live(v) and v.root.Parent do
			local ok, err = pcall(step, os.clock())
			if not ok and not W.warned then
				W.warned = true
				warn("[IslandWild] " .. tostring(err))
			end
			task.wait(Wild.TICK)
		end
	end)
	return W
end

return Wild
