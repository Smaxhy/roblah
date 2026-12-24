--[[
	SMALL SCENES IN THE STREET (server/HunterLive/StreetScenes): between the city's events there is
	always somebody to walk up to, and nothing about it ever pops up.
		lune run tests/street_scenes_check
]]
local Rig = require("./work_rig")

Rig.run("street_scenes_check", { hunters = { { "Mina", 501, 1, "fighter" }, { "Sol", 502, 5, "mage" } }, maxSeconds = 4000 }, function(t)
	local S, check = t.S, t.check
	local X = S.HunterLive.scenes
	check(X ~= nil, "the street scenes are installed")
	if not X then
		return
	end
	local V = t.Vector3
	local SC = t.h.require(t.h.serverRoot.HunterLive.StreetScenes)
	local ids, bad = {}, {}
	for _, d in SC.LIST do
		if ids[d.id] or not d.line or #d.line > 130 or not ((d.a and d.b) or (d.find and d.done and d.gain)) then
			table.insert(bad, d.id)
		end
		ids[d.id] = true
	end
	check(#SC.LIST >= 15 and #bad == 0, string.format("%d scenes, each whole and short enough to read over a head", #SC.LIST), table.concat(bad, ", "))
	local mina, sol = t.who[1], t.who[2]
	t.walk(mina)
	local plaza = t.h.require(t.h.serverRoot.HunterLive.Map).marks.plaza + V.new(0, 4, 0)
	t.put(mina.p, plaza)
	local m0 = t.mark()
	t.wait(20)
	local near = 0
	for _, sc in X.live do
		local d = (V.new(sc.at.X, 0, sc.at.Z) - V.new(plaza.X, 0, plaza.Z)).Magnitude
		near += if d > 25 and d < 220 then 1 else 0
	end
	check(#X.live == 2 and near == 2, string.format("two of them in the streets round Mina (%d)", near))
	local loud = 0
	for _, e in t.pushesTo(mina.p, m0) do
		loud += if type(e) == "table" and (e.toast or e.notice) and t.findText(e, X.live[1].def.name) then 1 else 0
	end
	check(loud == 0, "and nobody tells her: no notice, no pop-up", loud)
	-- a talk
	local function clear()
		for _, sc in X.live do
			sc.untilT = 0
		end
		t.wait(8)
	end
	clear()
	local talk = X.start(mina.p, "rookie") or X.start(mina.p, "bandage")
	check(talk ~= nil and #talk.prompts == 2, "someone with two answers")
	if talk then
		check(talk.says.Text == talk.def.line, "their words hang over them")
		talk.prompts[1].Triggered:Fire(mina.p)
		check(talk.says.Text == talk.def.line, "from across the street nothing happens")
		t.put(mina.p, talk.at + V.new(4, 3, 0))
		mina.life.stats.intelligence, mina.life.stats.charisma = 20, 20 -- (room to grow: a stat has its limit)
		local before = mina.life.stats.intelligence + mina.life.stats.charisma
		talk.prompts[2].Triggered:Fire(mina.p)
		check(talk.says.Text == talk.def.b[2], "an answer gets a line back")
		check(mina.life.stats.intelligence + mina.life.stats.charisma > before, "and leaves a small mark on the life")
		talk.prompts[1].Triggered:Fire(mina.p)
		check(talk.says.Text == talk.def.b[2], "answered once is answered")
		t.wait(24)
		check(table.find(X.live, talk) == nil, "and they go their way")
	end
	-- something lost
	clear()
	t.put(mina.p, plaza)
	local lost = X.start(mina.p, "bag")
	check(lost ~= nil and lost.thing ~= nil, "something is lying in the street")
	if lost then
		local pp = lost.thing.PrimaryPart:FindFirstChildOfClass("ProximityPrompt")
		t.put(mina.p, lost.thing.PrimaryPart.Position + V.new(3, 2, 0))
		pp.Triggered:Fire(mina.p)
		check(lost.holder == mina.p and lost.thing == nil and #lost.prompts == 1, "Mina picks it up")
		local money = mina.life.money or 0
		lost.prompts[1].Triggered:Fire(mina.p)
		check(lost.done[mina.p] and lost.says.Text == lost.def.done and (mina.life.money or 0) > money, "and brings it back, for a little money")
	end
	-- away with it all
	t.put(mina.p, plaza + V.new(4000, 0, 0))
	t.wait(10)
	local far = 0
	for _, sc in X.live do
		far += if (sc.at - plaza).Magnitude < 400 then 1 else 0
	end
	check(far == 0, "when nobody is near, nobody is left standing there", far)
	local _ = sol
end)
