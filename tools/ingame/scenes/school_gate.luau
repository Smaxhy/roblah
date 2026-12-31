-- Something for somebody at school, in an E-rank's Gate (Games/BitLeveling/AfterSchool, server/HunterLive/AfterSchool).
-- STORY=band|soup, N=1|2 which of the two first answers; ALL=1: all four things side by side, nobody else in the hall
local process = require("@lune/process")
local env = process.env
local story, n, all = env.STORY or "band", tonumber(env.N) or 1, env.ALL == "1"
local one: any = nil
return {
	seconds = if all then 8 else 22, seed = 21,
	hunter = { first = "Remy", class = "fighter", preset = "start", age = 13 },
	place = { gate = { rank = 1 }, room = 2, setup = function(K: any)
		local sim, life = K.S.sim, K.life
		local X, D = sim.pack.afterSchool, K.HL.dungeons
		local inst = D.of(K.me)
		life.asch = { s = story, step = 1, ans = { n }, res = {}, done = {}, ask = table.clone(X.STORIES[story].asks[1][n]) }
		D.school.enters(inst, K.me)
		D.school.wake(inst, inst.rooms[inst.at])
		local w = inst.school and inst.school[K.me]
		one = w and w.things[1]
		assert(one, "nothing stands here")
		if all then
			local Things = K.h.require(K.h.sharedRoot.Hunter.SchoolThings)
			local at = K.me.Character:GetPivot()
			for _, m in table.clone(K.HL.npcs.monsters) do
				pcall(K.HL.npcs.removeMonster, m)
			end
			for i, what in { "trumpet", "triangle", "mushroom", "pepper" } do
				local m = Things.build(what)
				local p = at:PointToWorldSpace(K.h.roblox.Vector3.new((i - 2.5) * 6.5, 0, -9))
				m:PivotTo(K.h.roblox.CFrame.new(p.X, one.at.Y, p.Z) * (at - at.Position))
				m.Parent = inst.layout.model
			end
		end
	end },
	camera = { zoom = if all then 9 else 14, pitch = -14 },
	timeline = if all then { { t = 0, look = { pitch = -12, pace = 1 } } } else {
		{ t = 0, look = { at = function() return one.at end, pitch = -12, pace = 3 } },
		{ t = 2.5, move = { to = function() return one.at end, stop = 3 } },
		{ t = 9, look = { at = "foes", pitch = -11, pace = 3 } },
		{ t = 9.5, move = { to = "foe", stop = 5 } },
		{ t = 11, blows = 3, every = 0.36 },
		{ t = 13, blows = 3, every = 0.36 },
		{ t = 15, blows = 3, every = 0.36 },
	},
}
