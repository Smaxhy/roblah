--[[
	THE SHATTERED SKY (Hunter/SkyLand, SkyPath, SkyRules; server/HunterLive/Sky, SkyGround, SkyPlay, SkyWhale).
		lune run tests/sky_check
	  1. the land: every road can be leapt, there and back; nothing stands in the way; the whale touches nothing
	  2. the way there: from the first badge on; a beast is lent; ground stands before you do
	  3. a region opens with its rank; a fall and a killing blow set you down, and never kill
	  4. the story of the first two regions, from Kessa's bundle to Tovan's frame
	  5. what lives there stays on its island and pays whoever ended it; chests, letters, the island book
	  6. its things: what each beast carries falls, once in a while; each has a model, in the hand and without meshes
	  7. home again: nothing stays behind
]]
local Rig = require("./work_rig")

Rig.run("sky_check", { hunters = { { "Hana", 501, 1, "fighter" }, { "Bo", 504, 2, "tanker" } }, maxSeconds = 4000 }, function(t)
	local check, S, V3 = t.check, t.S, t.Vector3
	local hana, bo = t.who[1], t.who[2]
	local A = S.HunterLive.arcs
	local X = A.sky
	check(X ~= nil and X.play ~= nil and X.whale ~= nil, "the land is there, with its people and its whale")
	if not X or not X.play or not X.whale then
		return
	end
	local Land, Rules, P, W = X.land, X.rules, X.play, X.whale
	local Path = W.path
	W.time = t.h.now
	local U = S.HunterLive.upgrades
	local function run(seconds: number)
		local left = seconds
		while left > 0 do
			t.wait(0.1)
			left -= 0.1
		end
	end
	local function put(w: any, id: string, x: number, z: number, up: number?)
		local I = Land.BY[id]
		X.ground.need(I.x + x, I.z + z, t.h.now())
		t.put(w.p, Land.world(I.x + x, I.y + (up or 3), I.z + z))
	end

	print("1. the land")
	local worst, lost = 0, 0
	for _, R in Land.ROADS do
		local list = Land.steps(R)
		for k = 2, #list do
			worst = math.max(worst, (list[k] - list[k - 1]).Magnitude)
			local there = Land.hop(list[k - 1], list[k] - list[k - 1], Rules.LEAP)
			local back = Land.hop(list[k], list[k - 1] - list[k], Rules.LEAP)
			if not there or (there.at - list[k]).Magnitude > 1 or not back or (back.at - list[k - 1]).Magnitude > 1 then
				lost += 1
			end
		end
	end
	check(#Land.ISLANDS == 60 and #Land.ROADS >= 59, "sixty islands and the roads between them", #Land.ROADS)
	check(worst <= Rules.LEAP.most, "no leap is too long", string.format("%.0f studs", worst))
	check(lost == 0, "every stone is one leap from the next, both ways", lost)
	local reached, line = { I01 = true }, { "I01" }
	while #line > 0 do
		local id = table.remove(line) :: string
		for _, R in Land.ROADS do
			local o = if R.from == id then R.to elseif R.to == id then R.from else nil
			if o and not reached[o] then
				reached[o] = true
				table.insert(line, o)
			end
		end
	end
	local far = {}
	for _, I in Land.ISLANDS do
		if I.rank <= 2 and not reached[I.id] then
			table.insert(far, I.id)
		end
	end
	check(#far == 0, "every island of the first two regions can be ridden to", table.concat(far, " "))
	local bad = {}
	for _, I in Land.ISLANDS do
		local L = Land.lanes(I)
		local chest = false
		for _, q in Land.things(I.id) do
			chest = chest or q.k == "chartchest"
			if q.k ~= "wharf" and (Land.within(I, q.x, q.z) < 2 or Land.offLane(I, q.x, q.z, L) < 9) then
				table.insert(bad, string.format("%s %s %.0f %.0f (rim %.0f, road %.0f)", I.id, q.k, q.x, q.z, Land.within(I, q.x, q.z), Land.offLane(I, q.x, q.z, L)))
			end
		end
		if not chest then
			table.insert(bad, I.id .. " has no chest")
		end
	end
	check(#bad == 0, "nothing stands on a road or over an edge, and every island has a chest", table.concat(bad, ", "))
	local touch = {}
	for _, a in Path.docks() do
		local what = Path.clear(a)
		if what then
			table.insert(touch, a.id .. ": " .. what)
		end
	end
	check(#touch == 0, "the whale comes near nothing on its way", table.concat(touch, ", "))
	local jump, fast = 0, 0
	local was: any = nil
	for i = 0, 3000 do
		local cf = Path.at(i / 10)
		if was then
			fast = math.max(fast, (cf.Position - was.Position).Magnitude * 10)
			jump = math.max(jump, 1 - cf.LookVector:Dot(was.LookVector))
		end
		was = cf
	end
	check(fast < 200 and jump < 0.01, "and swims without a jerk", string.format("%.0f studs a second at most", fast))

	print("2. the way there")
	for _, w in t.who do
		t.walk(w)
	end
	local stop = nil
	for _, s in hana.call("hwTravel", { list = true }).stops do
		stop = if s.id == Land.ID then s.line else stop
	end
	check(stop ~= nil, "the taxi's list has it", stop)
	local age = hana.life.age
	hana.life.age = 11
	check(not X.board(hana.p).ok, "nobody goes before twelve", X.board(hana.p).error)
	hana.life.age = age
	check(X.ground.count() == 0, "nothing of it stands while nobody is there")
	local mark = t.mark()
	local r = hana.call("hwTravel", { to = Land.ID })
	check(r.ok and r.moved and X.on(t.rootPos(hana.p)), "an E-rank goes", r.error or r.toast)
	local told = false
	for _, d in t.fxTo(hana.p, "come", mark) do
		told = told or d.fx == "shattered"
	end
	check(told, "her screen is told before she lands")
	check(X.ground.stands("I01"), "with ground under her")
	run(2)
	check(P.folk.Kessa ~= nil and P.folk.Varo ~= nil, "Kessa and Varo wait there")
	check(P.goal[hana.p] ~= nil and P.goal[hana.p].name == "Kessa", "and the light stands over Kessa", P.goal[hana.p] and P.goal[hana.p].name)
	local kp = P.folk.Kessa and P.folk.Kessa.model.PrimaryPart.Position
	check(kp ~= nil and (kp - t.rootPos(hana.p)).Magnitude < 40, "a few steps from where you arrive", kp and (kp - t.rootPos(hana.p)).Magnitude)
	run(3)
	check(X.ground.count() < 1500, "its ground is few parts", X.ground.count())
	check(X.board(bo.p).ok, "a D-rank comes too")
	run(1)

	print("3. ranks, falls")
	put(hana, "I11", 0, 0)
	run(1.2)
	local x, _, z = Land.of(t.rootPos(hana.p))
	local at = Land.at(x, z)
	check(at and at.id == "I01", "an E-rank is not let into the second region", at and at.id)
	put(bo, "I11", 0, 0)
	run(1.2)
	x, _, z = Land.of(t.rootPos(bo.p))
	at = Land.at(x, z)
	check(at and at.id == "I11", "a D-rank is", at and at.id)
	put(bo, "I21", 0, 0)
	run(1.2)
	x, _, z = Land.of(t.rootPos(bo.p))
	at = Land.at(x, z)
	check(at and at.id == "I11", "and not into the third: the wind sets him down where he came from", at and at.id)
	put(hana, "I05", 0, 0)
	run(1.2)
	local hh = hana.p.Character:FindFirstChildOfClass("Humanoid")
	hh.Health = hh.MaxHealth
	put(hana, "I05", 300, 300, -400)
	run(0.5)
	x, _, z = Land.of(t.rootPos(hana.p))
	at = Land.at(x, z)
	check(at and at.id == "I01" and hh.Health > hh.MaxHealth * 0.6, "a fall sets you down on the lowest island, well", at and at.id)
	check(X.fell(hana.p, hh) and hh.Health >= hh.MaxHealth * 0.6 and hana.life.alive ~= false, "a killing blow too")

	print("4. the story")
	run(0.5)
	check(P.talk(hana.p, "Varo") == "said", "Varo has only a word for her yet")
	check(P.talk(hana.p, "Kessa") == "took", "Kessa has work")
	check(hana.p.Character:GetAttribute("Mounted") ~= nil and U.beast(hana.session) ~= nil, "and brings the beast")
	check(P.goal[hana.p].isle == "I02", "the light goes to Button Field", P.goal[hana.p].isle)
	put(hana, "I02", 6, 0)
	run(1)
	check(P.goal[hana.p].name == "Kessa", "the bundle is on her back, and the light over Kessa")
	-- (a fall keeps it)
	put(hana, "I02", 100, 100, -500)
	run(0.5)
	local q, k = P.quest(hana.p)
	check(q.id == "Q01" and k == 2, "a fall keeps the bundle", k)
	local money = hana.life.money
	check(P.talk(hana.p, "Kessa") == "done", "Kessa has it back")
	check(hana.life.money > money and hana.life.flags.sky_quest == 1, "it pays", hana.life.money - money)
	check(string.find(table.concat(hana.life.stash or {}, " ") .. " " .. tostring(hana.life.gear.weapon), "w_reededge_", 1, true) ~= nil, "and she has Reed Edge")
	q = P.quest(hana.p)
	check(q.id == "Q02" and P.talk(hana.p, "Varo") == "said" and P.goal[hana.p].at == nil, "the next one waits for rank D")
	-- Bo: the whale
	bo.life.flags.sky_quest = 1
	P.goal[bo.p] = nil
	put(bo, "I01", -170, 8)
	run(1.2)
	check(P.talk(bo.p, "Varo") == "took", "Varo gives him the case")
	W.menu(bo.p, "whale")
	run(3)
	local _, ph = W.place()
	check(ph.dock == "I01", "the whale lies at the wharf", ph.dock)
	local b = W.board(bo.p, "I01")
	check(b.ok and W.rides(bo.p) and t.rootPos(bo.p).Y > Land.ORIGIN.Y, "he steps on", b.error)
	q, k = P.quest(bo.p)
	check(k == 2, "the case is on board", k)
	run(8)
	check(W.rides(bo.p), "nothing throws him off")
	run(28)
	q, k = P.quest(bo.p)
	check(k == 3, "he has seen the old river", k)
	run(24)
	x, _, z = Land.of(t.rootPos(bo.p))
	at = Land.at(x, z)
	check(not W.rides(bo.p) and at and at.id == "I11", "and gets off at Rivet Market", at and at.id)
	q, k = P.quest(bo.p)
	check(k == 4 and P.goal[bo.p].name == "Tovan", "with the case for Tovan", k)
	run(1.5)
	check(P.talk(bo.p, "Tovan") == "done" and P.talk(bo.p, "Tovan") == "took", "who takes it, and has work of his own")
	put(bo, "I15", -8, 14)
	run(1)
	q, k = P.quest(bo.p)
	check(k == 2, "the frame is on his back", k)
	put(bo, "I15", 40, 0)
	run(62)
	q, k = P.quest(bo.p)
	check(k == 1, "too slow, and it is warm: it hangs there again", k)
	put(bo, "I15", -8, 14)
	run(1)
	put(bo, "I11", 25, 20)
	run(1)
	check(P.talk(bo.p, "Tovan") == "done" and bo.life.flags.sky_longwake == true, "brought back cold, the Longwake is his")
	-- let go of the whale
	W.menu(bo.p, "whale")
	run(3)
	W.board(bo.p, "I01")
	run(22)
	local let = bo.call("hwSky", { off = true })
	run(0.5)
	x, _, z = Land.of(t.rootPos(bo.p))
	at = Land.at(x, z)
	check(let.ok and not W.rides(bo.p) and at and at.id == "I01" and not bo.p.Character.HumanoidRootPart.Anchored, "whoever jumps off is set down where they came from", at and at.id)

	print("5. what lives there, chests, letters, the book")
	put(hana, "I06", 0, 0)
	run(2.5)
	local nest = P.nests.I06
	check(nest ~= nil and #nest.list == Rules.NEST.n.lagoon480, "beasts live on Bellgrass", nest and #nest.list)
	local inside = 0
	run(6)
	for _, m in nest.list do
		local mx, my, mz = Land.of(m.model.PrimaryPart.Position)
		inside += if Land.within(nest.isle, mx - nest.isle.x, mz - nest.isle.z) > -2 and my > nest.isle.y - 12 then 1 else 0
	end
	check(inside == #nest.list, "and stay on it", inside)
	check(P.take(hana.p, "hunt", "I01").ok, "the board has a hunt")
	local dead = 0
	for _, m in table.clone(nest.list) do
		for _, fn in S.HunterLive.killHooks do
			pcall(fn, m, hana.life)
		end
		m.hum.Health = 0
		dead += 1
	end
	run(1.5)
	check(dead == 5 and #nest.list == 0 and P.jobs[hana.p] == nil, "ended by her, the hunt is done", P.jobs[hana.p] and P.jobs[hana.p].n)
	check(nest.back > t.h.now(), "and more of them come after a while")
	local c = Land.chest("I06")
	put(hana, "I06", c.x + 4, c.z)
	check(P.open(hana.p, "I06") and not P.open(hana.p, "I06"), "a chest opens once a day")
	check(P.take(hana.p, "post", "I01").ok, "a letter to carry")
	local j = P.jobs[hana.p]
	put(hana, j.isle, j.at.X - Land.ORIGIN.X - Land.BY[j.isle].x, j.at.Z - Land.ORIGIN.Z - Land.BY[j.isle].z)
	run(1)
	check(P.jobs[hana.p] == nil, "and it is there")
	local n = P.stamps(hana.p, "low")
	check(n >= 4, "the island book knows where she was", n)
	for _, I in Land.ISLANDS do
		if I.region == "low" then
			put(hana, I.id, 0, 0)
			run(0.8)
		end
	end
	n = P.stamps(hana.p, "low")
	check(n == 10, "all ten of Downnest", n)

	print("6. its things")
	do
		local H = t.h.sharedRoot.Hunter
		local Items, Weapons, Wear = t.h.require(H.SkyItems), t.h.require(H.Weapons), t.h.require(H.Wearables)
		local Kit, Solid, R6, Looks = t.h.require(H.WeaponKit), t.h.require(H.SolidKit), t.h.require(H.R6Rig), t.h.require(H.Looks)
		local loot = S.HunterLive.carnivalLoot
		local die, roll = 0.999, loot.roll
		loot.roll = function()
			return die
		end
		local function has(life: any, item: string): boolean
			local list = table.clone(life.stash or {})
			for _, more in { life.gear, life.wardrobe or {} } do
				for _, id in more do
					table.insert(list, id)
				end
			end
			for _, id in list do
				if id == item or string.find(tostring(id), "^w_" .. item .. "_") then
					return true
				end
			end
			return false
		end
		for kind, d in Items.DROPS do
			local life = bo.life
			life.stash = {}
			local before = has(life, d.item)
			die = 0.999
			loot.kill({ kind = kind }, life)
			local none = has(life, d.item) == before
			die = 0
			loot.kill({ kind = kind }, life)
			check(none and has(life, d.item), "a " .. kind .. " leaves " .. (Weapons.byId[d.item] or Wear.byId[d.item]).name)
		end
		loot.roll = roll
		for _, row in Items.LIST do
			local w = Weapons.byId[row.id]
			local rig = R6.build(table.clone(Looks.DEFAULT), { weapon = { base = row.id, stars = 1, shiny = false }, npc = true, class = w.class, rank = 1 })
			local n, solids, bare, near = 0, 0, 0, math.huge
			for _, q in rig:GetDescendants() do
				local piece = q:IsA("BasePart") and q:GetAttribute("KitPiece")
				if piece and string.find(piece, row.id, 1, true) then
					n += 1
					for _, side in { "Right Arm", "Left Arm" } do
						near = math.min(near, (rig:FindFirstChild(side).CFrame:PointToObjectSpace(q.CFrame.Position) - V3.new(0, -1, 0)).Magnitude)
					end
					local lead, known = Solid.arm(q, "full")
					if lead then
						solids += 1 + #lead:GetDescendants()
					elseif not known then
						bare += 1
					end
				end
			end
			check(Kit.of(w) == Kit.design(row.id) and w.named ~= nil and n >= 3 and near < 1.2 and solids >= 15 and bare == 0, row.name .. ": in the hand, and without meshes", string.format("%d pieces, %.1f from the hand, %d shapes, %d bare", n, near, solids, bare))
			rig:Destroy()
		end
		local Wedges = t.h.require(H.GarbWedges)
		local look = table.clone(Looks.DEFAULT)
		look.accessories = { "acc_x_leafsplit" }
		local rig = R6.build(look, { weapon = false, npc = true })
		local n, back, plain = 0, 0, 0
		for _, q in rig:GetDescendants() do
			local g = q:IsA("BasePart") and q:GetAttribute("GarbMesh")
			if type(g) == "string" and g:sub(1, 12) == "x_leafsplit." then
				n += 1
				back += if rig.Torso.CFrame:PointToObjectSpace(q.CFrame.Position).Z > 0.3 then 1 else 0
				plain += if Wedges.row((g:gsub("~.*", ""))) then 1 else 0
			end
		end
		check(n == 5 and back == 5 and plain == 5, "Leafsplit hangs down the back", string.format("%d pieces, %d behind, %d with plain shapes", n, back, plain))
		rig:Destroy()
	end

	print("7. home again")
	check(X.home(hana.p) and X.home(bo.p), "back to the city")
	run(3)
	check(next(X.here) == nil and next(P.goal) == nil, "the land lets go of them")
	run(64)
	check(X.ground.count() == 0 and next(P.folk) == nil and next(P.nests) == nil, "a minute later nothing of it is left", X.ground.count())
end)
