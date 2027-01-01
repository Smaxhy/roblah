-- THE FIGHT WITH THE SYSTEM, one thing after another in front of the lens (server/HunterLive/Beneath/Fight, client/Beneath/FightFx).
--	SHOT="sen_cleave@1,sen_sweep@6"   what is done, and when: ids of shared/Beneath/Attacks, or: fell (the guardian in front
--	                                  falls), cut (the corner stones / threads break), broken (the sphere is broken)
--	PART=1|2|3   SECS=12   CLASS=fighter   ZOOM=24 PITCH=-12   AT="0,26" (where the Hunter stands)   MOVE=1 (keeps walking aside)
--	FILM=1       the film plays first, whole (slow): what the fight looks like after it
--	LIVE=1       nothing is staged: it fights by itself
--	ARCH=1       the Hunter is a Monarch with the Arch Monarch's form (MONARCH=furnace is whose crown)
--	ARM=1        THE SYSTEM's own weapon of their class in the hand (with ARCH=1: one with the wings)
--	GFX=low      Settings > Display > Graphics (what Auto falls to on a slow laptop)
--	KEYS=1       the Hunter fights it: every move as soon as it is ready, blows in between (how much that is, a second)
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local V3, CF = roblox.Vector3.new, roblox.CFrame.new
local env = process.env
local shots = {}
for id, at in string.gmatch(env.SHOT or "sen_cleave@1", "([%w_]+)@([%d%.]+)") do
	table.insert(shots, { id = id, at = tonumber(at) })
end
local part = tonumber(env.PART) or 1
local px, pz = string.match(env.AT or "0,26", "([%-%d%.]+),([%-%d%.]+)")
local ARMS = { fighter = "bn_last_rule", tanker = "bn_shut_door", assassin = "bn_no_face", ranger = "bn_broken_orbit", mage = "bn_bare_core", healer = "bn_undo" }
local WHO = { sen = "sentinel", jud = "judicator", hol = "hollow", arc = "architect" }
local S_: any = {}
local hands: { any } = { { t = -2.5, look = { yaw = tonumber(env.YAW) or 0, pitch = tonumber(env.PITCH) or -12, pace = 9 } } }
if env.KEYS then
	table.insert(hands, { t = 0, lock = true })
	table.insert(hands, { t = 0.8, cast = "Z", tries = 1 })
	local keys = { "Q", "E", "R", "T", "G" }
	for k = 0, (tonumber(env.SECS) or 12) // 2 do
		table.insert(hands, { t = k * 2 + 0.1, move = { to = "boss", stop = 9 }, long = 0.8 })
		table.insert(hands, { t = k * 2 + 0.6, cast = keys[k % #keys + 1] })
		table.insert(hands, { t = k * 2 + 1.1, blows = 3, every = 0.3 })
	end
end
return {
	seconds = tonumber(env.SECS) or 12, warm = 3, seed = tonumber(env.SEED) or 31, far = 900, farFx = 900,
	hunter = { first = "Rowan", class = env.CLASS or "fighter", age = 27, rank = 6, monarch = if env.ARCH then env.MONARCH or "furnace" else env.MONARCH, tier = 3,
		arch = if env.ARCH then true else nil, met = true, admin = { { op = "beneath", to = "ready" } } },
	place = { setup = function(K)
		local h = K.h
		if not env.FILM then
			h.require(h.clientRoot.Cinematics).film = function() end -- (the film itself: client/Films, another scene)
			K.life.flags.bn_saw_system = true
		end
		if env.ARM then
			-- (the testers' menu puts it in the bag: from there into the hand)
			local base = ARMS[env.CLASS or "fighter"]
			h.admin({ op = "weaponNamed", base = base, stars = 5 })
			for i, x in K.life.stash or {} do
				if string.find(x, base, 1, true) then
					table.remove(K.life.stash, i)
					K.life.gear.weapon = x
					break
				end
			end
			h.wait(1)
		end
		h.admin({ op = "beneath", to = "boss", film = env.FILM ~= nil })
		local D = K.HL.dungeons
		local inst = D.of(K.me)
		if env.FILM then
			inst.noFilm = nil
			h.require(h.clientRoot.HunterLive).walking = true -- (the button WALK, pressed in the city)
			local C = h.require(h.clientRoot.Cinematics)
			local film = C.film
			C.film = function(...)
				local from = h.now()
				print("  a film is asked for")
				local out = table.pack(film(...))
				print(string.format("  and it gave %s after %.1f s", tostring(out[1]), h.now() - from))
				return table.unpack(out, 1, out.n)
			end
		end
		for _ = 1, if env.FILM then 900 else 300 do
			h.wait(0.1)
			if inst and inst.boss and inst.boss.system and inst.boss.system.seated then
				break
			end
		end
		local g = inst.boss.system
		print("  it is there: part " .. g.part .. ", seated " .. tostring(g.seated))
		S_.g, S_.inst = g, inst
		if env.LIVE then
			return
		end
		for _, q in g.G.list do
			q.nextAt = math.huge
		end
		if part >= 2 then
			g.fell = true
			for _ = 1, 200 do
				h.wait(0.1)
				if g.began and not inst.rooms[4].holdUntil then
					break
				end
			end
			g.P.plainLeft, g.P.nextAt = 99, math.huge
		end
		if part == 3 then
			for _, id in { "authority", "nullify", "execution", "fracture", "replicate", "correct", "command" } do
				g.P.seen[id] = true
			end
			g.P.seenAll, g.P.now = true, nil
			inst.boss.m.hum.Health = inst.boss.maxHp * 0.199
			for _ = 1, 200 do
				h.wait(0.1)
				if g.part == 3 and not inst.rooms[4].holdUntil then
					break
				end
			end
			g.S.nextAt = math.huge
		end
		print("  part " .. g.part .. " is staged")
		if env.MESH_FULL or env.MESH_TIME then
			local World = require("../world") :: any
			World.scene = World.now() -- (tools/ingame/world: from now on no memory for shapes, or each takes its time)
		end
		if env.GFX then
			h.require(h.clientRoot.Graphics).set(env.GFX)
		end
	end },
	camera = { zoom = tonumber(env.ZOOM) or 24, pitch = tonumber(env.PITCH) or -12 },
	timeline = hands,
	step = function(K, t, _dt)
		local g = S_.g
		if not g then
			return
		end
		local F = g.F
		local ch = K.me.Character
		local root, hum = ch and ch.PrimaryPart, ch and ch:FindFirstChildOfClass("Humanoid")
		if hum and not env.MORTAL then
			hum.Health = hum.MaxHealth
		end
		if not S_.placed and t > -2.9 and root then
			S_.placed = true
			root.CFrame = CF(F.place(tonumber(px) or 0, tonumber(pz) or 26) + V3(0, 3, 0))
		end
		local sec = math.floor(t)
		if env.KEYS and sec ~= S_.sec and sec % 5 == 0 then
			S_.sec = sec
			local hp = g.m.hum.Health
			for _, q in g.G.list do
				hp += if q.down then 0 else q.m.hum.Health
			end
			if S_.hp0 and sec > 0 then
				print(string.format("  %d s: %.2f M off it, %.0f a second", sec, (S_.hp0 - hp) / 1e6, (S_.hp0 - hp) / (t - S_.t0)))
			else
				S_.hp0, S_.t0 = hp, t
			end
		end
		if env.LIVE then
			return
		end
		if g.part == 2 then
			g.P.nextAt = math.huge
		elseif g.part == 3 then
			g.S.nextAt = math.huge
		end
		for k, q in g.G.list do
			q.nextAt = math.huge
			if S_.front and q ~= S_.front and not q.down and not q.b.leap and (q.b.at - F.c).Magnitude < 110 then
				-- (the others stay out of the picture)
				F.stand(q.b)
				F.put(q.b, F.place(if k % 2 == 0 then 92 else -92, 84), nil, true)
			end
		end
		for _, s in shots do
			local who = WHO[string.sub(s.id, 1, 3)]
			if who and not s.set and t > s.at - 1.2 then
				-- (it is brought in front of the lens first)
				s.set = true
				local q = nil
				for _, o in g.G.list do
					q = if o.who == who then o else q
				end
				q = q or g.G.land(who)
				q.nextAt = math.huge
				F.stand(q.b)
				-- (and the others out of the picture)
				for k, o in g.G.list do
					if o ~= q and not o.down then
						F.stand(o.b)
						F.put(o.b, F.place(if k % 2 == 0 then 92 else -92, 84), nil, true)
					end
				end
				S_.front = q
				local far = if who == "sentinel" then 24 elseif who == "hollow" then 26 else 40
				F.put(q.b, F.place(tonumber(px) or 0, (tonumber(pz) or 26) - far), V3(0, 0, 1), true)
				F.act(q.m, "idle", 0)
				s.q = q
			end
			if not s.done and t > s.at then
				s.done = true
				local here = F.people()
				local p = here[1]
				if who then
					print(string.format("  %.1f  %s: %.2f s", t, s.id, g.G.DO[s.id](s.q, p, here)))
				elseif s.id == "fell" then
					for _, q in g.G.list do
						if q == S_.front then
							q.m.guard(q.m, 1e12, false, nil)
							print("  falls: " .. q.who)
							break
						end
					end
				elseif s.id == "cut" then
					for _, o in table.clone(F.stones) do
						if o.look == "corner" or o.look == "thread" then
							F.smash(o)
						end
					end
				elseif s.id == "broken" then
					-- (somebody's last blow)
					local m = S_.inst.boss.m
					m.felledBy = here[1] and here[1].player
					m.hum.Health = 0
				elseif g.S and (g.S.DO[s.id] or s.id == "sphere") then
					if s.id == "sphere" then
						g.S.cast(os.clock())
					else
						g.S.DO[s.id](here)
					end
					print(string.format("  %.1f  %s", t, s.id))
				elseif g.P then
					print(string.format("  %.1f  %s: %.2f s", t, s.id, g.P.cast(s.id, here) or 0))
				end
			end
		end
	end,
	music = false,
}
