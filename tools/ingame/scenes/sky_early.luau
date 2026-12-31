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
	seconds = 27, warm = 10, seed = 95, far = 9000,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 13, rank = 1 },
	place = { setup = function(K)
		local X = K.HL.arcs.sky
		X.L.lifeOf(X.S.sessions[K.me]).flags.sky_seen = true -- (no first film: this is about what comes after it)
		K.h.admin({ op = "shattered", to = "low" })
	end },
	camera = { zoom = 21, pitch = -14 },
	timeline = {
		{ t = -5, call = at(1, function(K, X)
			local data = X.S.sessions[K.me].profile.Data
			data.hlProg = data.hlProg or {}
			data.hlProg.xp = K.h.require(K.h.sharedRoot.Hunter.Progression).totalFor(5)
			local I = X.land.BY.I03
			X.put(K.me, "I03", 60, 20, X.land.world(I.x, I.y, I.z))
		end) },
		{ t = -1, look = { at = "foes", pitch = -14, pace = 9 } },
		{ t = 0, move = { to = "foe", stop = 4 } },
		{ t = 2, blows = 10, every = 0.4 },
		{ t = 4.2, move = { to = "foe", stop = 4 } },
		{ t = 7, call = at(2, function(K, X)
			local V3, CF = K.h.roblox.Vector3, K.h.roblox.CFrame
			local list = X.land.steps((X.land.way("I01", "I05")))
			local a, b = X.land.ORIGIN + list[2], X.land.ORIGIN + list[3]
			K.me.Character:PivotTo(CF.lookAt(a + V3.new(0, 5, 0), V3.new(b.X, a.Y + 5, b.Z)))
		end) },
		{ t = 7.4, press = "V" },
		{ t = 7.6, look = { at = goal, pitch = -8, pace = 9 } },
		{ t = 9.6, hold = "Space" },
		{ t = 9.8, move = { ahead = 1, side = 0 } },
		{ t = 15.6, letgo = "Space" },
		{ t = 15.8, stop = true },
		{ t = 16.4, call = at(3, function(K, X)
			local I = X.land.BY.I08
			X.put(K.me, "I08", 50, 10, X.land.world(I.x, I.y, I.z))
		end) },
		{ t = 18.6, look = { at = "foes", pitch = -10, pace = 6 } },
		{ t = 20, move = { to = "foe", stop = 4 } },
		{ t = 21, blows = 14, every = 0.4 },
		{ t = 24, press = "Q" },
	},
	music = false,
}
