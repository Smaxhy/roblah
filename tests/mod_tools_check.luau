--[[
	THE MOD MENU'S TEST TOOLS on the real server (server/AdminTools: Presets, Fight, Gates).

		1  presets       the very numbers docs/BALANCE.md is measured with (tests/scaling_rig), and
		                 every one of them can be put on
		2  fights        foes, the dummy's count, the switches, what ends with them
		3  Gates         straight in, room by room, the boss and its phases, the end
		4  city, life    the clock and the sky, places, years, people, sagas, a cutscene
		5  checks        the quick checks (with something broken they say so), the walk, the report
		6  the visit     the switches end when the tester leaves, and what was given stays given; a tested life sets no
		                 record (that it is saved and comes back: tests/mod_saves_check)

		lune run tests/mod_tools_check [presets | server]
]]
local process = require("@lune/process")
local failures, passed = 0, 0
local function check(ok: any, msg: string, detail: any?)
	if ok then
		passed += 1
		print("  ok    " .. msg)
	else
		failures += 1
		print("  FAIL  " .. msg .. (if detail ~= nil then ": " .. tostring(detail) else ""))
	end
end
local only = process.args[1]

-- (each half has a Roblox of its own to stand in: together, one's parts end up in the other's)
if only == nil then
	local task = require("@lune/task")
	local codes, waiting = {}, 2
	for i, half in { "presets", "server" } do
		task.spawn(function()
			local r = process.exec("lune", { "run", "tests/mod_tools_check", half })
			codes[i] = r
			waiting -= 1
		end)
	end
	while waiting > 0 do
		task.wait(0.2)
	end
	local bad = false
	for _, r in codes do
		print(r.stdout)
		if not r.ok then
			print(r.stderr)
			bad = true
		end
	end
	process.exit(if bad then 1 else 0)
end

if only ~= "server" then
	print("1. presets")
	local ScalingRig = require("./scaling_rig")
	local rig = ScalingRig.new({ cframe = true })
	local env = rig.env
	local L, shared = env.Loader, env.shared
	local PW = env.S.HunterLive.power
	local Presets = L.require(env.server.AdminTools.Presets)
	local P = Presets.new({
		sim = env.sim, Content = env.pack,
		mod = function(name: string)
			return L.require(shared.Hunter[name])
		end,
	})
	local function view(): { number }
		local v = PW.view(rig.session)
		return { v.totals.blow, v.totals.move }
	end
	local far = {}
	local function same(id: string, o: any)
		rig.dress(o)
		local want = view()
		local data = rig.session.profile.Data
		local err = P.wear(id, rig.life, data, o.class)
		if env.S.HunterLive.progress and env.S.HunterLive.progress.refresh then
			pcall(env.S.HunterLive.progress.refresh, rig.player, rig.session)
		end
		local got = view()
		for i = 1, 2 do
			if err or math.abs(got[i] / want[i] - 1) > 0.02 then
				table.insert(far, string.format("%s %s: %.0f, not %.0f %s", id, o.class, got[i], want[i], tostring(err or "")))
			end
		end
	end
	for _, class in ScalingRig.CLASSES do
		for r, L2 in { [3] = "C", [4] = "B", [5] = "A", [6] = "S" } do
			if class == "fighter" or r == 6 then
				same("typical" .. L2, { class = class, rank = r, kind = "typical" })
				if r >= 5 then
					same("perfect" .. L2, { class = class, rank = r, kind = "best" })
				end
			end
		end
		same("up" .. class .. "3", { class = class, rank = 6, kind = "best", up = 3 })
	end
	check(#far == 0, "typical and perfect presets hit exactly as hard as the builds the balance is measured with", table.concat(far, "\n          "))
	local bad, n = {}, 0
	local Ladder, G = L.require(shared.Hunter.Ladder), L.require(shared.Hunter.Progression)
	for _, which in { false, "class" } do
		for _, s in P.list(which or nil) do
			n += 1
			local data = rig.session.profile.Data
			local ok, err, words = pcall(P.wear, s.id, rig.life, data, "mage")
			if not ok or err or not words then
				table.insert(bad, s.id .. ": " .. tostring(err))
			end
			local class, up = string.match(s.id, "^up(%a+)(%d)$")
			if class then
				local r = tonumber(string.match(s.sub, "level (%d+)"))
				local key = G.classKey(class)
				if Ladder.effective(Ladder.stored(data.hlProg, key), env.sim.pack.forms[rig.life.form].hunterRank, rig.life.flags) ~= tonumber(up) or G.levelOf(data.hlProg.xp) ~= r then
					table.insert(bad, s.id .. ": not the upgrade or level it says")
				end
			end
		end
	end
	check(#bad == 0 and n >= 33, n .. " presets go on, each class up to its Monarch, at the level they say", table.concat(bad, "\n          "))
	-- (their own: saved, worn again the same, never more than six)
	local data = rig.session.profile.Data
	rig.dress({ class = "ranger", rank = 5, kind = "best" })
	local want = view()
	local admin = {}
	check(P.save("  <My ranger>  ", rig.life, data, admin, "A-rank") == nil and P.mine(admin)[1].name == "My ranger", "a Hunter is saved by name", P.mine(admin)[1] and P.mine(admin)[1].name)
	P.wear("start", rig.life, data, "healer")
	P.load("1", admin, rig.life, data)
	pcall(env.S.HunterLive.progress.refresh, rig.player, rig.session)
	local got = view()
	check(math.abs(got[1] / want[1] - 1) < 0.01 and math.abs(got[2] / want[2] - 1) < 0.01, "and put on again as it was", got[1] .. " not " .. want[1])
	for i = 2, 9 do
		P.save("n" .. i, rig.life, data, admin, "")
	end
	check(#P.mine(admin) == 6 and P.save("", rig.life, data, admin, "") ~= nil and P.load("77", admin, rig.life, data) ~= nil, "six at most, a name is needed, a missing one is refused")
	local size = #require("@lune/serde").encode("json", admin)
	check(size < 160000, string.format("six saved Hunters take %d KB of the save", size / 1000))
end

if only ~= "presets" then
	local Rig = require("../tools/ui/rig")
	local States = require("../tools/ui/states")
	States.pack = "BitLeveling"
	local h = Rig.boot("pc1366", { pack = "BitLeveling" })
	local crashed = nil
	Rig.run(h, function()
		local okAll, errAll = pcall(function()
			for _, s in States.list do
				if not States.forPack(s, "BitLeveling") then
					continue
				end
				pcall(h.dismissDaily)
				pcall(s.run, h)
				h.wait(s.settle or 0.6)
				if s.after then
					pcall(s.after, h)
				end
				if s.name == "hud" then
					break
				end
			end
			h.wait(2)
			pcall(h.dismissDaily)
			local S = h.S
			local session = h.session()
			local player = nil
			for p, s in S.sessions do
				if s == session then
					player = p
				end
			end
			local data = session.profile.Data
			local HL = S.HunterLive
			local function call(p: any): any
				local r
				repeat
					r = S.handlers.admin(player, session, p)
					if r.error == "Slow down a little." then
						h.wait(1)
					end
				until r.error ~= "Slow down a little."
				return r
			end
			local function yes(p: any, msg: string): any
				local r = call(p)
				check(r.ok, msg .. (if r.toast then "  (" .. tostring(r.toast) .. ")" else ""), r.error)
				return r
			end
			local age0, money0, prog0 = data.life.age, data.life.money, data.hlProg
			h.actions.openAdmin()
			h.wait(1)
			h.closeSheets()
			yes({ op = "stat", stat = "age", value = 24 }, "an age")
			yes({ op = "preset", id = "typicalB", class = "fighter" }, "a preset")
			check(data.life.tested == true and h.serverLife().age >= 20, "the life is marked: a test life")
			h.clearPending()
			S.handlers.hwWalk(player, session, { on = true })
			h.wait(2)
			local ch = player.Character
			check(ch ~= nil and ch:GetAttribute("HunterLive") == true, "walking the city")

			print("2. fights")
			local function out(): number
				local n = 0
				for _, m in HL.npcs.monsters do
					if m.testFoe and m.hum.Health > 0 then
						n += 1
					end
				end
				return n
			end
			local kind = h.require(h.sharedRoot.Hunter.Monsters).KINDS[2][1]
			yes({ op = "foe", id = kind, count = 5, foeRank = 4, strong = 3 }, "five foes")
			local f = nil
			for _, m in HL.npcs.monsters do
				f = if m.testFoe then m else f
			end
			check(out() == 5 and f.rank == 4, "five stand here, as strong as a B-rank's", out())
			for _ = 1, 9 do
				call({ op = "foe", id = kind, count = 20 })
			end
			check(out() <= 30, "never more than thirty", out())
			yes({ op = "foeHealth", share = 0 }, "one Health each")
			check(f.hum.Health <= 1.01, "they have one Health", f.hum.Health)
			yes({ op = "switch", id = "frozen" }, "freeze")
			h.wait(1)
			check(f.hum.WalkSpeed == 0 and f.testFrozen == player, "nothing moves", f.hum.WalkSpeed)
			yes({ op = "switch", id = "frozen", on = false }, "and off")
			check(f.hum.WalkSpeed > 0, "they walk again")
			yes({ op = "foesClear" }, "cleared")
			check(out() == 0, "none left", out())

			yes({ op = "switch", id = "never", on = true }, "never die")
			local hum = player.Character:FindFirstChildOfClass("Humanoid")
			for _ = 1, 4 do
				h.wait(0.6)
				HL.buffs.strikePlayer({ def = { dmg = 1, name = "x" }, rank = 6, player = true, hum = hum, model = {} }, player, 1e6)
			end
			check(hum.Health >= 1, "a blow of a million leaves one Health", hum.Health)
			yes({ op = "myHealth", share = 1 }, "full Health")
			check(S.testing ~= nil and S.testing.mana(player) == false, "the MP is still their own")
			yes({ op = "switch", id = "mana", on = true }, "free MP")
			yes({ op = "switch", id = "quick", on = true }, "no waiting")
			check(S.testing.mana(player) and S.testing.cd(player, 30) < 1 and S.testing.cd({}, 30) == 30, "for them alone")
			yes({ op = "dummy" }, "a dummy")
			local Tools = h.require(h.serverRoot.Admin).tools
			local m, d = Tools.fight.dummyOf(player)
			check(m ~= nil, "it stands there")
			S.testing.dealt(m, 100, player.UserId, false)
			S.testing.dealt(m, 300, player.UserId, true)
			S.testing.dealt(m, 200, player.UserId, false)
			local now = d.hits[#d.hits][1] -- (the game's clock, not this test's)
			local read = Tools.fight.read(d, now)
			check(read.last == 200 and read.best == 300 and read.dps == 60 and read.hits == 3, "last hit 200, biggest 300, 60 a second over ten", read.last .. " " .. read.best .. " " .. read.dps)
			check(Tools.fight.read(d, now + 11).dps == 0, "and none after eleven quiet seconds")
			h.wait(1)
			check(h.has("DummyBoard") and h.find("Dummy_best").Text == "300", "the numbers are on the tester's screen", h.has("DummyBoard") and h.find("Dummy_best").Text)
			call({ op = "foesClear" })

			print("3. Gates")
			h.clearPending()
			local t0 = os.clock()
			yes({ op = "gateIn", kind = "raid", rank = 3 }, "straight into a C-rank Gate")
			local D = HL.dungeons
			local inst = D.of(player)
			check(inst ~= nil and inst.rank == 3, "inside it", inst and inst.rank)
			if inst then
				h.wait(1)
				yes({ op = "gateNext" }, "the next room")
				check(inst.at == 2, "room 2", inst.at)
				h.waitFor(function()
					return inst.rooms[2].state == "active"
				end, 12, "room 2 never woke")
				yes({ op = "gateClear" }, "clear it")
				h.waitFor(function()
					return inst.rooms[2].state == "cleared"
				end, 12, "room 2 wasn't cleared")
				check(true, "it is done")
				yes({ op = "gateEnchant", on = true }, "its boss will be enchanted")
				yes({ op = "gateBoss" }, "the boss's room")
				h.waitFor(function()
					return inst.boss ~= nil and not inst.boss.mid
				end, 15, "the boss never came")
				check(inst.boss.enchanted == true, "and it is an enchanted one")
				h.wait(4)
				yes({ op = "bossPhase", phase = 2 }, "phase 2")
				-- (a boss that is still walking in, in its own scene, changes when that is over)
				h.waitFor(function()
					return inst.boss and inst.boss.phase >= 2
				end, 12, "the boss never changed")
				check(inst.boss and inst.boss.phase >= 2, "the boss is in it", inst.boss and inst.boss.phase)
				yes({ op = "gateEnd", how = "won" }, "won")
				h.wait(1)
				check(inst.done, "the Gate is over")
			end
			for _, k in { "red", "double" } do
				h.clearPending()
				local g = call({ op = "gateIn", kind = k, rank = 5 })
				local i2 = D.of(player)
				check(g.ok and i2 and i2.kind == k, "straight into a " .. k .. " one", g.error or (i2 and i2.kind))
				call({ op = "gateEnd", how = "out" })
				h.wait(0.5)
				check(D.of(player) == nil and data.life.alive, "and out of it, alive")
			end
			local boss = nil
			for id, b in h.require(h.sharedRoot.Games.BitLeveling.Bosses) do
				if type(b) == "table" and b.enemy == "gate_b" and b.kind ~= "halls" then
					boss = id
				end
			end
			yes({ op = "bossFight", id = boss }, "a boss by name")
			local i3 = D.of(player)
			check(i3 and i3.at == #i3.rooms, "in its own room")
			yes({ op = "bossAgain" }, "again")
			check(D.of(player) ~= i3 and D.of(player) ~= nil, "a new fight with it")
			call({ op = "gateEnd", how = "out" })
			h.wait(0.5)
			yes({ op = "trial", tier = 2, class = "mage" }, "a class trial")
			local i4 = D.of(player)
			check(i4 ~= nil and data.life.flags.class_mage == true, "inside it, as a Mage")
			call({ op = "gateEnd", how = "out" })
			h.wait(0.5)
			yes({ op = "bounty" }, "a bounty")
			print(string.format("        (all of that in %.1f s of game time)", os.clock() - t0))

			print("4. city and life")
			h.wait(1)
			yes({ op = "clock", hour = 23 }, "night")
			local City = h.require(h.serverRoot.HunterLive.CityLife)
			check(math.abs(City.clock - 23) < 0.2, "it is 23:00", City.clock)
			check(call({ op = "clock", hour = 1e12 }).ok and City.clock < 24 and call({ op = "clock", hour = "x" }).ok == false, "an hour that isn't one: held to the day, or refused")
			yes({ op = "weather", kind = "rain" }, "rain")
			check(call({ op = "weather", kind = "snowdragons" }).ok == false, "no such weather")
			yes({ op = "weather", kind = "clear" }, "clear")
			local root = player.Character.HumanoidRootPart
			local p0 = root.Position
			yes({ op = "spot", id = "hq_entrance" }, "to a place")
			check((root.Position - p0).Magnitude > 20, "moved there", (root.Position - p0).Magnitude)
			check(call({ op = "spot", id = "Vault" }).ok == false and call({ op = "goTo" }).ok == false and call({ op = "bring" }).ok == false, "no place like that; going to yourself: refused")
			yes({ op = "harbour" }, "the harbor")
			yes({ op = "liveEvent", kind = "break" }, "a city event starts")
			h.wait(2)
			call({ op = "eventsEnd" })
			local still = 0
			for _, ev in HL.events.list do
				still += if ev.kind == "break" then 1 else 0
			end
			check(still == 0, "and it ends", still)
			local L = data.life
			local a0 = L.age
			yes({ op = "years", n = 3 }, "three years")
			check(L.age == a0 + 3 and L.pending == nil, "older by three, nothing waiting", L.age)
			check(call({ op = "years", n = -5 }).ok and L.age == a0 + 4, "a wrong number: one year")
			yes({ op = "person", kind = "friend" }, "a new friend")
			check(call({ op = "person", kind = "dragon" }).ok == false, "no such kind of person")
			yes({ op = "bonds", value = 100 }, "everyone loves them")
			local low = 100
			for _, rel in L.relations do
				low = if rel.alive then math.min(low, rel.bond) else low
			end
			check(low == 100, "all at 100", low)
			yes({ op = "job", id = "police" }, "a job")
			check(L.career and L.career.id == "police" and call({ op = "job", id = "order" }).ok == false, "they have it; a wrong one is refused")

			print("   the page New")
			local People = HL.people
			-- who finds you for what you did as a child: each of the eight by name, and a life that never had that day has it now
			do
				local came, seen = "", 0
				for _, id in { "pal", "bo", "pip", "kin", "ryu", "hunter", "warden", "rival" } do
					local r = call({ op = "kidBack", who = id })
					local kid = People and People.live[player]
					if r.ok and kid and string.sub(kid.want.key, 1, 4) == "kid:" and #kid.want.text > 40 and not string.find(kid.want.text, "[{}]") then
						seen += 1
						came ..= " " .. kid.want.name
					else
						came ..= " (" .. id .. ": " .. tostring(r.error or (kid and kid.want.key)) .. ")"
					end
				end
				check(seen == 8, "whoever finds you for what you did as a child: all eight, by name", came)
				print("         " .. came)
				check(not call({ op = "kidBack", who = "nobody" }).ok, "and nobody by another name")
				L.kid.first = nil
			end
			yes({ op = "street", id = "tl_open_1" }, "somebody in the street has a story")
			local one = People and People.live[player]
			check(one ~= nil and one.want.card ~= nil and one.r.model:GetAttribute("StoryFor") == player.UserId, "they stand there now, with a mark for this Hunter alone", one and one.want.key)
			yes({ op = "street" }, "and again: the next one")
			local two = People and People.live[player]
			check(two ~= nil and two ~= one and two.want.card ~= nil, "somebody is there again, and the first has gone (another one, if this life fits another)", two and two.want.key)
			People.drop(player)
			local Order = HL.order
			yes({ op = "streets", how = "chaos" }, "the streets here fall into chaos")
			local worst, where = 0, nil
			for id, ar in Order.areas do
				if ar.level > worst then
					worst, where = ar.level, id
				end
			end
			check(worst == 2 and L.fo ~= nil and (L.fo.streets[L.district] or {}).u == 100, "in the city and in the life", where)
			yes({ op = "streets", how = "calm" }, "and calm down")
			check(where ~= nil and Order.areas[where].level == 0 and L.fo.streets[L.district] == nil, "both of them", where)
			check(call({ op = "streets", how = "on fire" }).ok == false, "a word it doesn't know is refused")
			-- (down and helped up: somebody near, then you; and healed is back on your feet)
			local folk = nil
			for _, c in HL.npcs.civilians do
				local at = c.model and c.model.Parent and c.model:FindFirstChild("HumanoidRootPart")
				if at and c.hum and c.hum.Health > 0 then
					folk = at
					break
				end
			end
			check(folk ~= nil, "people walk the streets", #HL.npcs.civilians)
			if folk then
				player.Character.HumanoidRootPart.CFrame = folk.CFrame * require("@lune/roblox").CFrame.new(0, 0, 4)
				yes({ op = "down", who = "near" }, "somebody near goes down")
				local lies = 0
				for _, c in HL.npcs.civilians do
					lies += if c.state == "down" and c.model:GetAttribute("Down") then 1 else 0
				end
				for _, r in HL.npcs.responders do
					lies += if r.knocked then 1 else 0
				end
				check(lies == 1, "one of them, and limp", lies)
			end
			local mine = player.Character:FindFirstChildOfClass("Humanoid")
			yes({ op = "down" }, "you go down")
			local died = h.signalsOf[mine] and h.signalsOf[mine].Died -- (Roblox says it by itself)
			if died then
				died:Fire()
			end
			h.wait(1)
			check(player.Character:GetAttribute("Down") == true, "you lie there and the clock runs")
			check(call({ op = "down" }).ok == false, "twice isn't possible")
			yes({ op = "heal" }, "healed")
			h.wait(3)
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			check(hum ~= nil and hum.Health > 0 and not player.Character:GetAttribute("Down"), "and back on your feet")
			local had = #S.HunterLive.incidents
			yes({ op = "leave" }, "a Gate opens that nobody else goes to")
			check(#S.HunterLive.incidents == had + 1 and S.HunterLive.incidents[had + 1].nobody == true, "and it's marked so")
			local Keep, Prog = HL.power.keep, h.require(h.sharedRoot.Hunter.Progression)
			yes({ op = "power" }, "a power to keep")
			check(Prog.levelOf(data.hlProg.xp) >= 15 and Keep.view(player) ~= nil and #Keep.view(player).open == 3, "three to pick from", Prog.levelOf(data.hlProg.xp))
			-- (an S-rank's ring: somebody lower gets it into the wardrobe and is told why)
			local low = call({ op = "friend" })
			check(low.ok == true or table.find(data.life.wardrobe or {}, "wr_little_grandfather") ~= nil, "the Pebble Ring from Jeju is theirs", low.error or low.toast)
			local form = data.life.form
			data.life.form = "hunter_s"
			yes({ op = "friend" }, "an S-rank puts it on")
			check((data.life.gear or {}).ring == "wr_little_grandfather" or (data.life.gear or {}).ring2 == "wr_little_grandfather", "it's on their hand")
			yes({ op = "friend", who = "tern" }, "and the Tern's Ring")
			check((data.life.gear or {}).ring == "wr_little_tern" or (data.life.gear or {}).ring2 == "wr_little_tern", "on the other")
			data.life.form = form
			yes({ op = "dailySeven" }, "day seven of the daily reward")
			session.daily = nil -- (they left)
			local day = S.handlers.hello(player, session).daily
			check(day ~= nil and day.day == 7 and day.prize ~= nil, "it's there the next time they join, with the outfit piece", day and day.day)
			yes({ op = "event", id = "tl_open_1", force = true }, "a story you play, from its list")
			h.clearPending()
			yes({ op = "event", id = "sg_guild_01", force = true }, "a saga's first card")
			check(L.pending ~= nil and L.pending.id == "sg_guild_01" or L.pending ~= nil, "it asks now")
			h.clearPending()

			print("   past rank S")
			local P = h.require(h.sharedRoot.Hunter.Progression)
			local Lad, Sub = h.require(h.sharedRoot.Hunter.Ladder), h.require(h.sharedRoot.Hunter.Subclasses)
			local function holds(): (string?, number, number)
				local class = nil
				for _, c in h.require(h.sharedRoot.Hunter.Abilities).CLASSES do
					class = if data.life.flags["class_" .. c] then c else class
				end
				local key = P.classKey(class)
				local ring = 0
				for _, id in data.hlProg.alloc[key] or {} do
					ring += if P.nodes[id] and P.nodes[id].upTier then 1 else 0
				end
				return Lad.subclassOf(data.hlProg, key, P, Sub), Lad.effective(Lad.stored(data.hlProg, key), Tools.env.rankOf(data.life), data.life.flags), ring
			end
			yes({ op = "class", id = "fighter" }, "a Fighter")
			for t = 1, 3 do
				h.clearPending()
				yes({ op = "upgrade", tier = t }, "class upgrade " .. t)
				local s, tier, ring = holds()
				check(s ~= nil and tier == t and ring > 0, "held, with a subclass and its own stars", tostring(s) .. " " .. tier .. " " .. ring)
			end
			h.clearPending()
			yes({ op = "upgrade", tier = 0 }, "and none again")
			local _, t0_, r0 = holds()
			check(t0_ == 0 and r0 == 0, "nothing of it is left", t0_ .. " " .. r0)
			local wrong = {}
			for _, s in Sub.list do
				h.clearPending()
				local a1 = call({ op = "subclass", id = s.id })
				local got = holds()
				local a2 = call({ op = "monarch", id = s.monarch.id })
				local got2, tier2, ring2 = holds()
				if not a1.ok or got ~= s.id or not a2.ok or got2 ~= s.id or tier2 ~= 3 or ring2 < 4 then
					table.insert(wrong, s.id .. ": " .. tostring(a1.error or a2.error) .. " " .. tostring(got) .. " " .. tostring(got2) .. " " .. tier2 .. " " .. ring2)
				end
			end
			check(#wrong == 0 and #Sub.list >= 18, "all " .. #Sub.list .. " subclasses and their Monarchs, each with its own sky", table.concat(wrong, "\n          "))
			check(call({ op = "monarch", id = "shadow" }).ok == false and call({ op = "subclass", id = "order" }).ok == false, "no such Monarch, no such subclass")
			yes({ op = "difficulty", id = "crisis" }, "the High-Danger World")
			check(data.life.difficulty == "crisis" and call({ op = "difficulty", id = "order" }).ok == false, "the life is in it; a wrong one is refused")
			-- a move of each class, on a dummy
			h.clearPending()
			local Ab = h.require(h.sharedRoot.Hunter.Abilities)
			local hit, seenClass = 0, {}
			for _, ab in Ab.list do
				if ab.kind == "strike" and not seenClass[ab.class] and (ab.cast or 0) < 1 then
					seenClass[ab.class] = true
					local r1 = call({ op = "tryMove", id = ab.id })
					h.wait(3)
					local _, dm = Tools.fight.dummyOf(player)
					hit += if r1.ok and dm and dm.count > 0 then 1 else 0
					if not (r1.ok and dm and dm.count > 0) then
						print("        " .. ab.name .. ": " .. tostring(r1.error or "nothing landed"))
					end
				end
			end
			check(hit >= 3, "moves they never learned land on the dummy", hit)
			call({ op = "foesClear" })
			check(S.testing ~= nil and S.testing.try(player) == nil, "and only that once")
			-- a layout picked for one Gate
			h.clearPending()
			yes({ op = "gateIn", rank = 4, layout = "maze" }, "a Gate laid out as a maze")
			check(D.of(player) and D.of(player).layout.kind == "maze" and D.forceLayout == nil, "it is one, and only that Gate", D.of(player) and D.of(player).layout.kind)
			call({ op = "gateEnd", how = "out" })
			h.wait(0.5)
			-- (one kind of way on, the two doors, and the Gate that opens a move)
			h.clearPending()
			yes({ op = "wayGate", way = "quiet" }, "straight into a way on")
			check(D.of(player) and D.of(player).way and D.of(player).way.id == "quiet" and session.wayOn == nil, "it is that kind", D.of(player) and D.of(player).way and D.of(player).way.id)
			call({ op = "gateEnd", how = "out" })
			h.wait(0.5)
			h.clearPending()
			yes({ op = "wayGate", doors = true }, "a cleared Gate with its two doors")
			local dn = D.of(player)
			check(dn and dn.done and dn.wayDoors and #dn.wayDoors == 2, "both stand", dn and dn.state)
			check(call({ op = "wayGate", way = "nonsense" }).ok ~= true, "and no such kind is refused")
			-- the hall only one class gets: that class, and at its door
			for _, class in { "mage", "tanker" } do
				h.clearPending()
				yes({ op = "classHall", class = class }, "a " .. class .. "'s own hall")
				h.wait(1)
				local there = D.of(player)
				local room = there and there.rooms[there.at]
				check(room and room.turn and room.turn.id == "mine_" .. class, "it is " .. class .. "'s, and they stand at it", room and room.turn and room.turn.id)
			end
			D.leave(player)
			h.wait(0.5)

			print("5. checks")
			local Checks = h.require(h.serverRoot.AdminTools.Checks)
			local r = Checks.run({ { name = "a", items = function() return { 1, 2, 3 } end, look = function(i) return if i == 2 then "two is wrong" elseif i == 3 then error("boom") else nil end }, { name = "b", items = function() error("no list") end, look = function() end } }, function() end)
			check(r[1].n == 3 and r[1].wrong == 2 and r[1].bad[1] == "two is wrong" and r[2].wrong == 1, "something wrong is said, and one broken check doesn't stop the rest")
			local slices = 0
			local t1 = os.clock()
			local res = Checks.run(Tools.checks.list(), function()
				slices += 1
			end)
			local n2 = 0
			for _, x in res do
				n2 += x.n
				check(x.wrong == 0, string.format("%s (%d)", x.name, x.n), table.concat(x.bad, "\n          "))
			end
			print(string.format("        %d things, %.1f s of work here, handed back %d times", n2, os.clock() - t1, slices))
			check(slices > 20, "the server gets its frames back in between", slices)
			check(call({ op = "keep", marks = string.rep("x", 7000) }).ok == false, "marks longer than allowed: refused")
			yes({ op = "keep", marks = "forge|ok|", favs = "heal" }, "marks and pins are kept")
			check(data.modTools.marks == "forge|ok|" and Tools.view(player).favs == "heal", "in the tester's own save")
			local rep = yes({ op = "report" }, "a report")
			check(type(rep.data) == "table" and type(rep.data.report.errors) == "table", "with the server's errors")
			check(call({ op = "marksClear" }).ask ~= nil and data.modTools.marks ~= nil, "clearing the marks asks first")

			print("6. the visit")
			check(#Tools.view(player).on == 3, "three switches are on", #Tools.view(player).on)
			local age1, money1, xp1, form1 = data.life.age, data.life.money, data.hlProg and data.hlProg.xp, data.life.form
			S.adminLeft(player, session)
			check(S.testing == nil, "they leave: every switch is off")
			check(age1 ~= age0 and data.life.age == age1 and data.life.money == money1 and data.life.tested == true and data.hlProg and data.hlProg.xp == xp1 and data.life.form == form1, "and everything that was given stays given", data.life.age)
		end)
		if not okAll then
			crashed = errAll
		end
	end, nil, 900)
	if crashed then
		check(false, "the check ran to the end", crashed)
	end
	for i = math.max(1, #h.errors - 5), #h.errors do
		print("  (error) " .. tostring(h.errors[i]))
	end
end

print(string.format("\nmod_tools_check: %d passed, %d failed", passed, failures))
process.exit(if failures == 0 then 0 else 1)
