--[[
	HOW IT ENDS: the last sphere, the last blow, the ending film in the live game, what it leaves, and the way out.
		RIG_REAL=1 FPS=2 lune run tools/ingame/play beneath_end OUTDIR       CLASS, SECS, HEIR=1 (chosen: the heir's film too)
		AFTER=1   no films: what stands there once it is won, and where
	The films are played in rounded pieces, and only from FROM seconds before their end (their look: tools/films).
]]
local process = require("@lune/process")
local env = process.env
local said: { [string]: any } = {}
return {
	seconds = tonumber(env.SECS) or 46, warm = 1, seed = 31, far = 1400, farFx = 900,
	hunter = { first = "Rowan", class = env.CLASS or "fighter", age = 27, rank = 6, form = "hunter_s", admin = { { op = "beneath", to = "ready" } } },
	place = { setup = function(K)
		local h = K.h
		h.require(h.clientRoot.Films).warm = function()
			return true
		end
		h.require(h.clientRoot.Films).tier = "low"
		if env.HEIR then
			h.require(h.sharedRoot.Beneath.Config).INHERIT.chance = 1
		end
		local r = h.admin({ op = "beneath", to = "last" })
		print("  the last sphere: " .. tostring(r and (r.error or r.toast or r.ok)))
		local C, F = h.require(h.clientRoot.Cinematics), h.require(h.clientRoot.Films)
		local film, play = C.film, F.play
		F.play = function(n, q)
			local long = if n == "inherit" then 14 else 10
			q.from = math.max(q.from or 0, long - (tonumber(env.FROM) or 1))
			return play(n, q)
		end
		C.film = function(name, o)
			print("  film " .. tostring(name) .. " asked for")
			if env.AFTER then
				h.wait(0.5)
				return true
			end
			local made = K.World.editable
			K.World.editable = function()
				error("no shapes in this run", 0)
			end
			local ok, res = pcall(film, name, o)
			K.World.editable = made
			print("  film " .. tostring(name) .. " over: " .. tostring(ok) .. ", " .. tostring(res))
			return res
		end
		for _ = 1, 600 do
			h.wait(0.1)
			local inst = K.HL.dungeons.of(K.me)
			local g = inst and inst.boss and inst.boss.system
			if g and g.S and g.S.sphere then
				print("  its last sphere is over the middle")
				break
			end
		end
	end },
	camera = { zoom = 20, pitch = -4, yaw = 0 },
	timeline = {
		{ t = 0, lock = true },
		{ t = 1, move = { to = "boss", stop = 12 }, long = 2 },
		if env.AFTER then { t = 9, look = { yaw = 180, pitch = -8, pace = 3 } } else nil,
	},
	step = function(K, t)
		local inst = K.HL.dungeons.of(K.me)
		if t > 4 and not said.hit and inst and inst.boss then
			said.hit = true
			local m = inst.boss.m
			m.felledBy = K.me
			m.hum.Health = 0
			print(string.format("  %5.1f s  the last blow", t))
		end
		if env.AFTER and inst and inst.state == "won" and inst.exitGate and not said.after then
			said.after = true
			local root = K.me.Character.PrimaryPart
			local function rel(what, p)
				print(string.format("  %5.1f s  %s: %.0f to the right, %.0f ahead, %.0f up, %.0f studs away", t, what, p.X - root.Position.X, root.Position.Z - p.Z, p.Y - root.Position.Y, (p - root.Position).Magnitude))
			end
			for _, c in inst.chests or {} do
				rel("a chest" .. (if c.big then " (the boss's)" else ""), c.model:GetPivot().Position)
			end
			local g = inst.exitGate
			rel("the way out", if g:IsA("Model") then g:GetPivot().Position else g.Position)
		end
		local C = K.h.require(K.h.clientRoot.Cinematics)
		local line = string.format("film %s, black %.1f, %s, way out %s", tostring((C.current() or {}).kind or C.blocking()), K.h.require(K.h.clientRoot.Beneath).dark(),
			tostring(inst and inst.state), tostring(inst and inst.portal ~= nil))
		if line ~= said.line then
			said.line = line
			print(string.format("  %5.1f s  %s", t, line))
		end
	end,
	music = false,
}
