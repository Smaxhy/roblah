-- ONE OF THE EVENT'S FILMS AS A PLAYER GETS IT (client/Beneath, client/Cinematics, client/Films): asked for by the server,
-- in the Gate, with the game's own screen round it. What plays, from which second, for how long, and what stands after it.
--	FILM=system|systemend   SEEN=1 (a second time)   CUT=short|full   SECS=36   CLASS=fighter
--	ALL=1 (the mod menu's Watch it all: no Gate, the opening film and the ending in a row; SECS=75)
--	MONARCH=edges (whose crown, and with it whose outfit)   WEAPON=starfall_edge (what is in the hand)
local process = require("@lune/process")
local env = process.env
local S_: any = {}
return {
	seconds = tonumber(env.SECS) or 36, warm = 1, seed = 31, far = 900, farFx = 900,
	hunter = { first = "Rowan", class = env.CLASS or "fighter", age = 27, rank = 6, monarch = env.MONARCH, met = true, admin = { { op = "beneath", to = "ready" } } },
	place = { setup = function(K)
		local h = K.h
		local C, Films = h.require(h.clientRoot.Cinematics), h.require(h.clientRoot.Films)
		local film, play = C.film, Films.play
		C.film = function(name, o)
			local from = h.now()
			print(string.format("  [%.1f] the film %s is asked for, from %s; cutscenes %s, active %s", from, tostring(name), tostring(o and o.from), C.mode(), tostring(C.active())))
			local out = film(name, o)
			print(string.format("  [%.1f] it answers %s after %.1f s; the last second it showed: %s", h.now(), tostring(out), h.now() - from, tostring(Films.last and Films.last.t)))
			return out
		end
		Films.play = function(...)
			local out = table.pack(pcall(play, ...))
			if not out[1] then
				print("  PLAYING IT FAILED: " .. tostring(out[2]))
				error(out[2], 0)
			end
			return table.unpack(out, 2, out.n)
		end
		if env.CUT then
			h.require(h.clientRoot.UI.Kit).cutscenes = env.CUT
		end
		h.require(h.clientRoot.HunterLive).walking = true -- (the button WALK, pressed in the city)
		K.life.flags.bn_saw_system = env.SEEN and true or nil
		if env.WEAPON then
			K.life.gear.weapon = h.require(h.sharedRoot.Hunter.Weapons).gearId(env.WEAPON, 5, false)
			h.wait(1)
		end
		if env.ALL then
			h.admin({ op = "beneath", to = "all" })
			return
		end
		h.admin({ op = "beneath", to = "boss", film = not env.SEEN })
		local inst = K.HL.dungeons.of(K.me)
		inst.noFilm = nil
		S_.inst = inst
	end },
	camera = { zoom = 24, pitch = -12 },
	timeline = {},
	step = function(K, t, _dt)
		local sec = math.floor(t)
		if sec ~= S_.sec then
			S_.sec = sec
			local b = S_.inst and S_.inst.boss
			print(string.format("  %d s: film %s, fighting %s", sec, tostring(K.h.require(K.h.clientRoot.Films).playing), tostring(b and b.system and b.system.seated)))
		end
	end,
}
