--[[
	THE STORM WALL OF THE HOLLOW STEPPE (server/HunterLive/SteppeStorm, Hunter/SteppeRules.STORM).
		lune run tests/steppe_storm_check
	  1. one comes by itself, seen long before it is there; it is faster than feet and slower than hooves
	  2. outside it nothing happens to anybody, and nothing in the camp
	  3. in it: lightning, each time marked long enough to get out of it; it never kills
	  4. the glass: ride over it, it pays; after ten a day it pays less
	  5. what hunts in it goes with it; its heart breaks for whoever rides beside it
	  6. it passes, and nothing of it stays
]]
local Rig = require("./work_rig")
local Loader = require("./loader")

Rig.run("steppe_storm_check", { hunters = { { "Hana", 501, 4, "fighter" }, { "Bo", 504, 4, "tanker" } }, maxSeconds = 3000 }, function(t)
	local check, S, V3 = t.check, t.S, t.Vector3
	local hana, bo = t.who[1], t.who[2]
	local X = S.HunterLive.arcs.steppe
	local W = X and X.storm
	check(W ~= nil, "it is there")
	if not W then
		return
	end
	local Land, D = X.land, X.rules.STORM
	local function now(): number
		return Loader.globals.os.clock()
	end
	local function run(seconds: number, each: (() -> ())?)
		local left = seconds
		while left > 0 do
			t.wait(0.1)
			left -= 0.1
			if each then
				each()
			end
		end
	end
	local function put(w: any, x: number, z: number)
		local ax, az = Land.ashore(x, z, 4)
		t.put(w.p, Land.at(ax, az, 3))
		return ax, az
	end
	local function hum(w: any): any
		return w.p.Character:FindFirstChildOfClass("Humanoid")
	end
	local function storms(p: any, since: number, key: string): { any }
		local out = {}
		for _, d in t.fxTo(p, "storm", since) do
			if d.fx == "steppe" and d.storm[key] ~= nil then
				table.insert(out, d.storm)
			end
		end
		return out
	end
	local function marks(p: any, since: number): { any }
		local out = {}
		for _, d in t.fxTo(p, "shape", since) do
			if d.fx == "telegraph" then
				table.insert(out, d)
			end
		end
		return out
	end

	print("1. it comes")
	for _, w in t.who do
		t.walk(w)
		check(X.board(w.p).ok, w.name .. " is on the steppe")
	end
	run(1)
	local Rides = t.h.require(t.h.sharedRoot.Hunter.Rides)
	local lent = Rides.going(X.rules.LENT.beast, X.rules.LENT.level, 0)
	-- (the slowest there is: an E-rank Hunter's 18 studs a second on their first beast and on the lent one, at the long gallop;
	-- and the fastest feet: an S-rank's 28)
	local first = Rides.going(X.rules.LENT.beast, Rides.FIRST, 0)
	local slow = 18 * math.min(lent.speed, first.speed) * Rides.GALLOP.by
	check(D.speed > 28 * 1.15 and D.speed < slow, "faster than feet, slower than the slowest beast at a gallop", D.speed .. " and " .. slow)
	check(W.nextAt ~= nil and W.nextAt - now() > 120, "the first one lets you look around first", W.nextAt - now())
	local mark = t.mark()
	W.nextAt = now()
	run(0.5)
	local word = storms(hana.p, mark, "t0")[1]
	check(word ~= nil and W.front(now()) ~= nil, "one comes, and every screen knows when")
	check(D.from - W.front(now()) > 3000, "you see it coming from far off", D.from - W.front(now()))
	check(not W.start(), "never two at once")

	print("2. outside it")
	W.t0 = now() - 40 -- (its front has gone over the camp: at -1740)
	put(hana, -1400, -290)
	hum(hana).MaxHealth, hum(hana).Health = 1000, 1000
	mark = t.mark()
	run(3)
	local x = Land.of(t.rootPos(hana.p))
	check(not W.inside(x, -290, now()) and #marks(hana.p, mark) == 0 and hum(hana).Health == 1000, "ahead of it nothing strikes")
	local bx, bz = Land.of(t.rootPos(bo.p))
	check(W.front(now()) > bx and not W.inside(bx, bz, now()), "it goes round the camp")
	check(#marks(bo.p, mark) == 0, "nothing strikes there")

	print("3. in it")
	local walking = X.L.walking
	local function ready(w: any)
		walking[w.p].invulnUntil, walking[w.p].lastMonsterHit = 0, 0
	end
	W.packs = 99 -- (nothing that hunts, yet)
	W.t0 = now() - 60
	put(hana, W.front(now()) - 200, -290)
	mark = t.mark()
	run(6)
	local list = marks(hana.p, mark)
	check(#list >= 1, "lightning strikes near her", #list)
	local short = 9
	for _, d in list do
		short = math.min(short, d.time)
	end
	check(short >= 1.4, "each strike is marked first", short)
	check(D.bolt.r / D.bolt.after < 16, "even on foot you get out of the mark")
	ready(hana)
	hum(hana).Health = 1000
	local at = t.rootPos(hana.p)
	local hx, hz = Land.of(at)
	W.bolt(hx, hz)
	run(D.bolt.after + 0.3)
	local lost = 1000 - hum(hana).Health
	check(lost > 60 and lost < 300, "one that hits hurts", lost)
	ready(hana)
	hum(hana).Health = 5
	W.bolt(hx, hz)
	run(D.bolt.after + 0.3)
	check(hum(hana).Health > 100 and X.on(t.rootPos(hana.p)), "and never kills: she is set back, on her feet", hum(hana).Health)
	hum(hana).Health = 1000

	print("4. the glass")
	W.t0 = now() - 60
	hx, hz = put(hana, W.front(now()) - 300, -290)
	run(0.3)
	walking[hana.p].invulnUntil = now() + 999
	local function one(): number
		local had = hana.life.money
		W.put(hx + 2, hz, now())
		run(0.3)
		return hana.life.money - had
	end
	local first = one()
	check(first > 0, "a piece pays", first)
	local book = X.book(hana.p)
	book.steppe_glass = D.glass.full
	local later = one()
	check(later > 0 and later < first * 0.6, "after " .. D.glass.full .. " a day it pays less", later)
	W.put(hx + 200, hz, now())
	mark = t.mark()
	run(1)
	check(#storms(hana.p, mark, "took") == 0, "one far away stays there")

	print("5. what hunts, and its heart")
	W.packs, W.packAt = 0, 0
	W.by[hana.p].since = now() - 20
	local n = 0
	run(3, function()
		n = math.max(n, #W.foes)
		put(hana, W.front(now()) - 300, -290)
	end)
	check(n == D.pack.n, "something hunts in it", n)
	for _, m in W.foes do
		m.model:PivotTo(t.CFrame.new(Land.at(-2900, 0, 6)))
	end
	W.t0 = now() - 90
	run(1)
	check(#W.foes == 0, "whom it leaves behind is gone")
	W.packs = 99
	local had = hana.life.money
	mark = t.mark()
	local function beside()
		local ax, az = W.heartAt(now())
		if ax then
			put(hana, ax + 8, az)
		end
	end
	W.heart.z = -500
	run(D.heart.need * 0.5, beside)
	check(not W.heart.broken and #storms(hana.p, mark, "beat") > 3, "beside its heart: you see it beat", #storms(hana.p, mark, "beat"))
	local card = X.view(hana.p, X.here[hana.p])
	check(card.title == "The storm wall" and card.progress and card.progress.have > 20, "the card says how far it is", card.progress and card.progress.have)
	run(D.heart.need, beside)
	check(W.heart.broken == true and #storms(hana.p, mark, "broke") == 1, "it breaks")
	check(hana.life.money > had, "and pays", hana.life.money - had)

	print("6. it passes")
	mark = t.mark()
	W.t0 = now() - (Land.HALF.x + D.deep + 100 - D.from) / D.speed
	run(1)
	check(W.front(now()) == nil and #storms(hana.p, mark, "over") == 1, "it is over the edge and gone")
	check(next(W.glass) == nil and #W.foes == 0 and next(W.by) == nil, "nothing of it stays")
	check(W.nextAt - now() > 600, "the next one takes its time", W.nextAt - now())
end)
