-- The Shattered Sky, the first quarter of an hour: Kessa's round as an E-rank Hunter of level 5 plays it. The thieves on
-- Flax Steps, then the loose flags over the stones, then Old Mossback.
local function at(n: number, f: (any, any, any) -> ())
	return function(K)
		K.h.vtask.spawn(function()
			local X = K.HL.arcs.sky
			local life = X.L.lifeOf(X.S.sessions[K.me])
			life.flags.sky_quest, life.flags.sky_early, life.flags.sky_estep = 1, n - 1, nil
			X.deeds.clear(K.me)
			f(K, X, life)
			X.play.point(K.me)
		end)
	end
end
local function goal(K)
	local g = K.HL.arcs.sky.play.goal[K.me]
	return g and g.at
end
return {
	seconds = 34, warm = 10, seed = 95, far = 9000,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 13, rank = 1 },
	place = { setup = function(K)
		K.h.admin({ op = "shattered", to = "low" })
	end },
	camera = { zoom = 21, pitch = -14 },
	timeline = {
		{ t = -5, call = at(1, function(K, X)
			local data = X.S.sessions[K.me].profile.Data
			data.hlProg = data.hlProg or {}
			data.hlProg.xp = require(K.h.sharedRoot.Hunter.Progression).totalFor(5)
			local I = X.land.BY.I03
			X.put(K.me, "I03", 60, 20, X.land.world(I.x, I.y, I.z))
		end) },
		{ t = -1, look = { at = "foes", pitch = -14, pace = 9 } },
		{ t = 0, move = { to = "foe", stop = 4 } },
		{ t = 2, blows = 14, every = 0.4 },
		{ t = 4.5, move = { to = "foe", stop = 4 } },
		{ t = 9, call = at(2, function(K, X)
			local R = X.land.way("I01", "I05")
			local s, n = R.stones[1].p, R.stones[2].p
			local a, b = X.land.ORIGIN + s, X.land.ORIGIN + n
			K.me.Character:PivotTo(CFrame.lookAt(a + Vector3.new(0, 5, 0), Vector3.new(b.X, a.Y + 5, b.Z)))
		end) },
		{ t = 9.6, press = "V" },
		{ t = 9.8, look = { at = goal, pitch = -8, pace = 9 } },
		{ t = 12, hold = "Space" },
		{ t = 12.4, move = { ahead = 1, side = 0 } },
		{ t = 19, letgo = "Space" },
		{ t = 19.2, stop = true },
		{ t = 20, call = at(3, function(K, X)
			local I = X.land.BY.I08
			X.put(K.me, "I08", 50, 10, X.land.world(I.x, I.y, I.z))
		end) },
		{ t = 23.4, look = { at = "foes", pitch = -12, pace = 6 } },
		{ t = 25, move = { to = "foe", stop = 4 } },
		{ t = 26, blows = 20, every = 0.4 },
		{ t = 29, press = "Q" },
	},
	music = false,
}
