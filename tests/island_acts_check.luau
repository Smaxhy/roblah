--[[
	SALTWIND PLAYED AS A STORY (server/HunterLive/IslandActs; Games/BitLeveling/IslandStory).
		lune run tests/island_acts_check
	  1. act one, the crossing: the boat, her people and what they say, the choice, the film; one leaves,
	     one goes over the side, one comes late; ashore at the place they chose, and nothing of the boat left
]]
local Rig = require("./work_rig")
local Loader = require("./loader")

Rig.run("island_acts_check", { hunters = { { "Hana", 501, 6, "fighter" }, { "Jun", 502, 6, "healer" }, { "Ari", 503, 6, "mage" }, { "Bo", 504, 6, "tanker" } }, maxSeconds = 20000 }, function(t)
	local check, S = t.check, t.S
	local hana, jun, ari, bo = t.who[1], t.who[2], t.who[3], t.who[4]
	local A, E = S.HunterLive.arcs, S.HunterLive.events
	local Vector3 = t.Vector3
	local R = A.islands
	local function vnow(): number
		return Loader.globals.os.clock()
	end
	local L = S.HunterLive.live or {}
	local Story = t.h.require(t.h.sharedRoot.Games.BitLeveling.IslandStory).ARC.saltwind
	for _, w in t.who do
		t.walk(w)
	end
	-- (every scene the server sent somebody)
	local function films(p: any, mark: any): { any }
		local out = {}
		for _, d in t.fxTo(p, "fx", mark) do
			if d.fx == "cine" and d.kind == "islandFilm" then
				table.insert(out, d)
			end
		end
		return out
	end
	-- (what somebody says over their head right now)
	local function said(name: string): string?
		for _, m in t.named(name) do
			local g = m:FindFirstChild("Saying", true)
			if g then
				return g.Line.Text
			end
		end
		return nil
	end
	local function sail(who: { any }, opts: any?): any
		local o = { wait = 2, rank = 6 }
		for k, v in opts or {} do
			o[k] = v
		end
		check(E.start("saltwind", o) ~= nil, "Saltwind is called from the mod menu")
		for _ = 1, 90 do
			if R.run and R.run.ev then
				break
			end
			t.wait(1)
		end
		local run = R.run
		if not run or not run.ev then
			return nil
		end
		for _, w in who do
			local r = w.call("hwArcJoin", { arc = "saltwind" })
			check(r.ok, w.name .. " takes the boat", r.error)
		end
		return run
	end

	print("1. the crossing")
	local m0 = t.mark()
	local run = sail({ hana, jun, bo })
	if not run then
		check(false, "the island stands")
		return
	end
	local ops, ev, X = run.ops, run.ev, run.ops.acts
	local boat = t.named("RideBoat")[1]
	check(boat ~= nil and X.riding() and ev.phase == "call", "they stand on the deck of a boat, and the operation waits")
	local deckY = t.rootPos(hana.p).Y
	check(deckY > 8 and deckY < 12 and A.onIsland(t.rootPos(hana.p)), "on her deck, in the island's own water", deckY)
	local folk = 0
	for _, id in { "ros", "maud", "tilda", "corin" } do
		folk += if X.who[id] and X.who[id].r.model.Parent then 1 else 0
	end
	check(folk == 4, "four people with a name sail with them", folk)
	local heard: { [string]: string } = {}
	for _ = 1, 30 do
		t.wait(1)
		for id, d in Story.cast do
			local line = said(d.name)
			if line then
				heard[line] = id
			end
		end
		local r = said("DeckRadio")
		if r then
			heard[r] = "radio"
		end
	end
	local n = 0
	for _ in heard do
		n += 1
	end
	check(n >= 4, "they say what they know, one after the other", n)
	print(string.format("  %d lines heard; phase %s; left %s", n, ev.phase, tostring(X.sail(vnow()))))
end)
