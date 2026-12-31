-- The Shattered Sky, the first quarter of an hour, its second half: the bell run through the rings, and the look up from
-- the first post.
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
	seconds = 25, warm = 10, seed = 96, far = 9000,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 13, rank = 1 },
	place = { setup = function(K)
		local X = K.HL.arcs.sky
		local life = X.L.lifeOf(X.S.sessions[K.me])
		life.form = "hunter_e"
		life.flags.sky_seen, life.flags.sky_quest = true, 1 -- (no first film: this is about what comes after it)
		K.h.admin({ op = "shattered", to = "low" })
	end },
	camera = { zoom = 21, pitch = -12 },
	timeline = {
		{ t = -5, call = at(4, function(K, X)
			local V3 = K.h.roblox.Vector3
			local a = (X.land.steps((X.land.way("I01", "I06"))))[1]
			local I = X.land.BY.I01
			local d = V3.new(a.X - I.x, 0, a.Z - I.z)
			local at = d * (1 - 40 / d.Magnitude)
			X.put(K.me, "I01", at.X, at.Z, X.land.ORIGIN + a)
		end) },
		{ t = -4, press = "V" },
		{ t = -3, look = { at = goal, pitch = -10, pace = 9 } },
		{ t = 0, move = { ahead = 1, side = 0 } },
		{ t = 0.6, hold = "Space", long = 9.4 },
		{ t = 10, letgo = "Space" },
		{ t = 10.4, stop = true },
		{ t = 11, call = at(6, function(K, X)
			local I = X.land.BY.I09
			X.put(K.me, "I09", 4, 0, X.land.world(I.x, I.y, I.z - 60))
		end) },
	},
	music = false,
}
