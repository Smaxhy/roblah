--[[
	THE DOORS: walked up to by hand, the opening film in the live game, and the fight that stands there when it ends.
		RIG_REAL=1 FPS=1 lune run tools/ingame/play beneath_doors OUTDIR       CLASS, SECS, TIER (the film's size), SHAPES=yes (the film's own shapes: needs 8 GB)
	It says when the film begins and ends on the client, what the server thinks meanwhile, and where the camera is.
]]
local process = require("@lune/process")
local said: { [string]: any } = {}
return {
	seconds = tonumber(process.env.SECS) or 46, warm = 1, seed = 31, far = 1400, farFx = 900,
	hunter = { first = "Rowan", class = process.env.CLASS or "fighter", age = 27, rank = 6, form = "hunter_s" },
	place = { setup = function(K)
		if process.env.SHAPES ~= "yes" then
			K.h.require(K.h.clientRoot.Films).warm = function()
				return true
			end
		end
		local r = K.h.admin({ op = "beneath", to = "doors", film = true })
		print("  the doors: " .. tostring(r and (r.error or r.toast or r.words or r.ok)))
		K.h.wait(2)
		local C = K.h.require(K.h.clientRoot.Cinematics)
		local film = C.film
		K.h.require(K.h.clientRoot.Films).tier = process.env.TIER or "low" -- (this computer builds every shape by hand)
		C.film = function(name, o)
			local t0 = os.clock()
			print("  film " .. tostring(name) .. " asked for; mode " .. tostring(C.mode()) .. ", now " .. tostring((C.current() or {}).kind))
			-- (what the film looks like is tools/films' business: here it stands in rounded pieces, or this computer's memory is gone)
			local made = K.World.editable
			if process.env.SHAPES ~= "yes" then
				K.World.editable = function()
					error("no shapes in this run", 0)
				end
			end
			-- (its first and last breath: a whole film is fifteen minutes of sums here)
			local F = K.h.require(K.h.clientRoot.Films)
			local play = F.play
			F.play = function(n, q)
				q.from = tonumber(process.env.FROM) or 29.75
				return play(n, q)
			end
			local began = o.began
			o.began = function()
				print("  the film begins; the curtain is " .. tostring(K.h.require(K.h.clientRoot.Beneath).dark()))
				began()
			end
			local ok, res = pcall(film, name, o)
			F.play = play
			K.World.editable = made
			print(string.format("  film %s over: %s, %s, after %.1f s of work, at %s, tier %s", tostring(name), tostring(ok), tostring(res), os.clock() - t0, tostring(F.last and F.last.t), tostring(F.last and F.last.tier)))
			return res
		end
	end },
	camera = { zoom = 16, pitch = -6, yaw = 0 },
	timeline = {
		{ t = 1, move = { ahead = 1 }, long = 9 },
	},
	step = function(K, t)
		local inst = K.HL.dungeons.of(K.me)
		local C = K.h.require(K.h.clientRoot.Cinematics)
		local now = {
			film = tostring((C.current() or {}).kind or C.blocking()),
			room = inst and inst.at, state = inst and inst.state,
			bosses = inst and inst.boss and inst.boss.phase,
		}
		local line = string.format("film %s, room %s, %s, boss phase %s", now.film, tostring(now.room), tostring(now.state), tostring(now.bosses))
		if line ~= said.line then
			said.line = line
			local cam = K.h.service("Workspace").CurrentCamera
			print(string.format("  %5.1f s  %s; camera %s at %s", t, line, tostring(cam.CameraType), tostring(cam.CFrame.Position)))
		end
	end,
	music = false,
}
