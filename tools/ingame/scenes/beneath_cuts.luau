--[[
	EVERY CUT OF THE DUNGEON BENEATH, in the live game, and what lies over it: PART=doors (into the opening film and out of it), two,
	three (the fight's next parts), last (the last blow, the ending film, the results), heir (and the heir's film).
		RIG_REAL=1 FPS=2 PART=doors lune run tools/ingame/play beneath_cuts OUTDIR       CLASS, SECS, FROM (the films from this
		many seconds before their end: 3), MONARCH=edges (whose outfit), WEAPON=starfall_edge, SLOW=6 (so many seconds a film needs to be built), FPSCAP
	Ten times a second it writes down what has changed: which cutscene has the camera, how black it is, which of the game's
	screens can be seen over it and what they say, and how many sounds of the place are on.
]]
local process = require("@lune/process")
local env = process.env
local part = env.PART or "doors"
local FROM = tonumber(env.FROM) or 3
local said: { [string]: any } = {}
local S_: any = {}
local LONG = { system = 47, systemend = 13.6, inherit = 14 }

local function words(K: any, g: any): string
	local out = {}
	local function shown(x: any): boolean
		while x and x ~= g do
			if x:IsA("GuiObject") and not x.Visible then
				return false
			end
			x = x.Parent
		end
		return true
	end
	for _, l in g:GetDescendants() do
		if l:IsA("TextLabel") or l:IsA("TextButton") then
			local t = string.gsub(l.Text, "<[^>]+>", "")
			if t ~= "" and l.TextTransparency < 0.9 and shown(l) then
				table.insert(out, t)
				if #out > 9 then
					break
				end
			end
		end
	end
	return table.concat(out, " | ")
end

return {
	seconds = tonumber(env.SECS) or 30, warm = 1, seed = 31, far = 1400, farFx = 900,
	hunter = { first = "Rowan", class = env.CLASS or "fighter", age = 27, rank = 6, form = if env.MONARCH then nil else "hunter_s", monarch = env.MONARCH, tier = if env.MONARCH then 3 else nil, met = true, admin = if part == "doors" then nil else { { op = "beneath", to = "ready" } } },
	place = { setup = function(K)
		local h = K.h
		local C, F = h.require(h.clientRoot.Cinematics), h.require(h.clientRoot.Films)
		F.warm = function()
			return true
		end
		F.tier = "low"
		if part == "heir" then
			h.require(h.sharedRoot.Beneath.Config).INHERIT.chance = 1
		end
		-- (in rounded pieces, and only the end of it: how they look is tools/films' business)
		if env.WEAPON then
			K.life.gear.weapon = h.require(h.sharedRoot.Hunter.Weapons).gearId(env.WEAPON, 5, false)
			h.wait(1)
		end
		local film, play = C.film, F.play
		F.play = function(n, q)
			local hud = q.hud
			q.from = math.max(q.from or 0, LONG[n] - FROM)
			if env.SLOW then
				h.wait(tonumber(env.SLOW))
			end
			print("  the film " .. n .. " begins")
			return play(n, q)
		end
		C.film = function(name, o)
			print("  film " .. tostring(name) .. " asked for")
			local made = K.World.editable
			K.World.editable = function()
				error("no shapes in this run", 0)
			end
			local ok, res, why = pcall(film, name, o)
			K.World.editable = made
			print("  film " .. tostring(name) .. " over: " .. tostring(ok) .. ", " .. tostring(res) .. ", " .. tostring(why))
			return res
		end
		local function till(f: () -> any)
			for _ = 1, 600 do
				h.wait(0.1)
				if f() then
					return
				end
			end
			print("  (waited a minute for nothing)")
		end
		local D = K.HL.dungeons
		if part == "doors" then
			h.admin({ op = "beneath", to = "doors", film = true })
			h.wait(2)
			return
		end
		h.admin({ op = "beneath", to = if part == "last" or part == "heir" then "last" else "boss" })
		till(function()
			local i = D.of(K.me)
			local g = i and i.boss and i.boss.system
			S_.g, S_.inst = g, i
			return g and g.seated and (part == "two" or part == "three" or g.S and g.S.sphere)
		end)
		if part == "three" then
			S_.g.fell = true
			till(function()
				return S_.g.began and not S_.inst.rooms[4].holdUntil
			end)
		end
	end },
	camera = { zoom = 20, pitch = -6, yaw = 0 },
	timeline = { if part == "doors" then { t = 1, move = { ahead = 1 }, long = 9 } else { t = 0, lock = true } },
	step = function(K, t)
		local h = K.h
		local ch = K.me.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.Health = hum.MaxHealth
		end
		local g = S_.g
		if g and t > 2 and not said.done then
			said.done = true
			if part == "two" then
				g.fell = true
			elseif part == "three" then
				for _, id in { "authority", "nullify", "execution", "fracture", "replicate", "correct", "command" } do
					g.P.seen[id] = true
				end
				g.P.seenAll, g.P.now = true, nil
				S_.inst.boss.m.hum.Health = S_.inst.boss.maxHp * 0.199
			else
				S_.inst.boss.m.felledBy = K.me
				S_.inst.boss.m.hum.Health = 0
			end
			print(string.format("  %5.1f s  now: %s", t, part))
		end
		local C = h.require(h.clientRoot.Cinematics)
		local cam = h.service("Workspace").CurrentCamera
		local inst = K.HL.dungeons.of(K.me)
		local now = {
			cut = string.format("film %s, cut %s, black %.0f, camera %s, room held %s, %s", tostring(h.require(h.clientRoot.Films).playing), tostring((C.current() or {}).kind), h.require(h.clientRoot.Beneath).dark(), tostring(cam.CameraType.Name), tostring(inst and inst.rooms[#inst.rooms].holdUntil ~= nil), tostring(inst and inst.state)),
		}
		for _, x in K.me.PlayerGui:GetChildren() do
			if x:IsA("ScreenGui") and x.Enabled then
				-- (the film's own letters come one by one)
				local w = if x.Name == "FilmWords" then "the film's words" else words(K, x)
				if w ~= "" then
					now["over it: " .. x.Name] = w
				end
			end
		end
		if t % 0.5 < 0.05 then
			-- (what can be heard that goes on by itself: the music, the place's own air)
			local list = {}
			for _, where in { h.service("SoundService"), h.service("Workspace"), K.me.PlayerGui } do
				for _, x in where:GetDescendants() do
					if x:IsA("Sound") and x.Playing and x.Looped and x.Volume > 0.01 then
						table.insert(list, string.format("%s %.2f", x.Name, x.Volume))
					end
				end
			end
			table.sort(list)
			now.cut ..= "; loops: " .. table.concat(list, ", ")
		elseif said.cut then
			now.cut ..= string.match(said.cut, "; loops: .*$") or ""
		end
		for what, line in now do
			local old = said[what]
			if old ~= line and (what == "cut" or C.active() or t % 1 < 0.05) then
				said[what] = line
				print(string.format("  %5.1f s  %s%s", t, if what == "cut" then "" else what .. " = ", line))
			end
		end
		for what in said do
			if string.sub(what, 1, 5) == "over " and now[what] == nil then
				said[what] = nil
				print(string.format("  %5.1f s  gone: %s", t, what))
			end
		end
	end,
	music = false,
}
