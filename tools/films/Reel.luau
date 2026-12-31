--[[
	THE ARCH MONARCH'S MODE, DRAWN OFFLINE (client/ArchFx/Core): a Hunter on a floor, seen as a player sees them.
		lune run tools/films/shoot -- reel:NAME DIR TIMES [--low]      NAME: one of SHOW below
	tools/films/shoot.luau runs it like a film.
]]
return function(Core: any, F: any, V: any, CF: any, rgb: any): any
	local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi
	local D = V.new(0, 0, -1)
	local AT = V.new(0, 0, -34)
	-- what is played, when: { time, act, q, the wings' own motion }
	local SHOW: { [string]: any } = {
		come = { on = false, { 0, "come", { at = V.zero, time = 1.2, R = 26 }, "come" }, { 1.2, "wear" } },
		stand = { lit = "111111", cam = { 9, 5, 13, 0, 4, 0 } },
		back = { lit = "101010", {} },
		run = { lit = "111111", speed = 22, cam = { 12, 6, 12, 0, 4, 0 }, {} },
		fly = { lit = "111111", air = true, speed = 14, up = 14, cam = { 13, 16, 17, 0, 15, 0 }, {} },
		glide = { lit = "111111", air = true, speed = 70, up = 14, cam = { 14, 18, 16, 0, 15, 0 }, {} },
		sand = { { 0, "storm", { at = V.zero, to = AT, dir = D, R = 16, time = 0.65, hold = 2.4 }, "flick" } },
		stone = { { 0, "keys", { at = V.zero, to = D * 60, dir = D, R = 10.8, time = 0.52 }, "flick" } },
		ice = { { 0, "spears", { at = AT, R = 19.8, time = 1.5 }, "flick" }, { 1.5, "shatter", { at = AT, R = 21 } } },
		water = { { 0, "wave", { at = V.zero, to = D * 60, dir = D, R = 16, time = 0.78, k = 1 }, "flick" }, { 1.03, "wave", { at = D * 60, to = V.zero, dir = -D, R = 16, time = 0.78, k = 2 } } },
		fire = { { 0, "cone", { at = AT, R = 18, time = 3.5 }, "flick" } },
		leaf = { { 0, "tree", { at = AT, R = 23, time = 3.4 }, "flick" }, { 3.4, "bloom", { at = AT, R = 26 } } },
		dive = { rise = true, { 0, "rise", { at = V.zero, R = 20 }, "rise" }, { 0.2, "mark", { at = AT, R = 20, time = 1.1 } }, { 1.3, "dive", { at = V.zero, to = AT, time = 0.3 }, "dive" }, { 1.6, "crash", { at = AT, R = 20, k = 6 }, "crash" } },
		lands = { cam = { 0, 34, 62, 0, 4, -20 }, { 0, "break", { at = V.zero, R = 71, time = 4.1, turn = pi }, "lands" }, { 4.1, "beat", { at = V.zero, R = 82 } } },
		volley = { {} },
		-- (ArchFx/Realm: a wing with each blow, one a second; the steps; the ground and the sky; the coming; the bud)
		cuts = { lit = "111111" }, rounds = { lit = "111111", cam = { 0, 16, 30, 0, 2, -4 } },
		steps = { lit = "111111", cam = { 6, 9, 15, 0, 1, -4 } },
		seal = { lit = "101101", { 0, "seal", { at = V.zero, stays = true } } },
		crown = { lit = "111111", cam = { 0, 8, 60, 0, 44, -20 }, { 0, "crown", { at = V.zero, stays = true } }, { 0, "seal", { at = V.zero, stays = true } } },
		dawn = { on = false, lit = "000000", cam = { 0, 12, 34, 0, 9, -8 }, { 0, "dawn", { at = V.zero, time = 1.2, R = 24, high = 78 } }, { 0, "come", { at = V.zero, time = 1.2, R = 26 }, "come" }, { 1.2, "wear" } },
		bud = { lit = "111111", cam = { 0, 11, 27, 0, 5, -6 }, { 0, "bud", { at = V.zero, time = 1.1, R = 34 }, "bud" } },
	}
	for k = 1, 6 do
		table.insert(SHOW.cuts, { k - 1, "cut", { at = V.zero, dir = D, R = 24, kind = Core.KIND[k], k = k }, nil, k })
		table.insert(SHOW.rounds, { k - 1, "cut", { at = V.zero, dir = D, R = 28, kind = Core.KIND[k], k = k, last = true }, "flick" })
		table.insert(SHOW.steps, { 0.12 * k, "tread", { at = V.new(if k % 2 == 0 then 0.9 else -0.9, 0, 4 - k * 4.4), kind = Core.KIND[k], turn = k * 1.7 } })
	end
	-- (the same with a boss right in front of you, as in a fight: NAME .. "near")
	for _, n in { "sand", "stone", "ice", "water", "fire", "leaf" } do
		local s: any = { near = true }
		for i, e in SHOW[n] do
			local q = table.clone(e[3])
			if q.at == AT then
				q.at = V.new(0, 0, -11)
			end
			if q.to == AT then
				q.to = V.new(0, 0, -11)
			end
			s[i] = { e[1], e[2], q, e[4] }
		end
		SHOW[n .. "near"] = s
	end
	for k = 1, 10 do
		local w = k * 2.4
		table.insert(SHOW.fire, { 0.4 + 0.3 * k, "meteor", { at = AT, R0 = 18, to = AT + V.new(cos(w), 0, sin(w)) * (12 + 14 * (k % 3) / 2), time = 0.5 } })
	end
	for k = 1, 6 do
		table.insert(SHOW.lands, { 0.75 + (k - 1) * 0.5, "strike", { at = V.zero, R = 71, k = k, turn = pi + (k - 0.5) / 6 * pi * 2 } })
		table.insert(SHOW.volley, { 0.1, "quill", { kind = Core.KIND[k], at = V.new((k - 3.5) * 2.5, 6, 2), to = V.new((k - 3.5) * 1.6, 3, -26), bend = V.new((k - 3.5) * 5, 6, 0), time = 0.32 } })
	end
	return {
		new = function(kit: any, name: string, low: boolean): any
			local show = SHOW[name] or error("no such show: " .. name)
			local X = Core.new(kit, { low = low, n = if low then 0.4 else 1, rows = if low then Core.ROWS.low else nil })
			local floor = kit:pool({ shape = "block", n = 1, mat = "Slate", color = rgb(92, 96, 108), cast = false })
			local tile = kit:pool({ shape = "block", n = 200, mat = "Slate", color = rgb(108, 112, 124), cast = false })
			local wall = kit:pool({ shape = "block", n = 24, mat = "Slate", color = rgb(70, 74, 88) })
			local foe = kit:pool({ shape = "block", n = 12, mat = "Fabric", color = rgb(70, 40, 44) })
			local seen, X_on = {}, show.on ~= false
			if X_on then
				X.wear(true)
			end
			local last = 0
			-- (grown already when it starts)
			if X_on then
				for _ = 1, 40 do
					X.step(1 / 30, { back = CF.new(0, 3.35, 0.55), body = V.new(0, 3, 0), lit = show.lit or "110000", speed = show.speed, air = show.air })
				end
			end
			local t0 = X.t
			return { at = function(t: number)
				local dt = t - last
				last = t
				kit:env({ sun = V.new(0.45, 0.8, 0.35), sunColor = rgb(255, 244, 226), sunPower = 2.1, ambient = rgb(150, 166, 200), ambientPower = 0.85, shadow = 90, focus = V.new(0, 0, -20), hazeDensity = 0.0012, bloom = 0.35, exposure = 0, clock = 14, clouds = 0.3 })
				floor:set(1, CF.new(0, -0.55, -30), V.new(400, 1, 400))
				for i = 1, 200 do
					local x, z = (i - 1) % 20 - 9.5, math.floor((i - 1) / 20) - 7
					tile:set(i, CF.new(x * 14, -0.06, z * 14), V.new(13.6, 0.12, 13.6), rgb(100 + (i * 37) % 17, 104 + (i * 37) % 17, 118 + (i * 37) % 17))
				end
				for i = 1, 24 do
					wall:set(i, CF.new((i - 12.5) * 16, 14, -128), V.new(10, 30, 8))
				end
				if show.near then
					foe:set(1, CF.new(0, 7, -11), V.new(5, 7, 4))
					foe:set(2, CF.new(0, 12, -11), V.new(3, 3, 3))
					foe:set(3, CF.new(-1.6, 1.8, -11), V.new(1.8, 3.6, 2))
					foe:set(4, CF.new(1.6, 1.8, -11), V.new(1.8, 3.6, 2))
				end
				for i = if show.near then 7 else 1, 6 do
					local x = (i - 3.5) * 5
					foe:set(i * 2 - 1, CF.new(x, 2.5, -34 - 5 * (i % 2)), V.new(3, 5, 2))
					foe:set(i * 2, CF.new(x, 5.8, -34 - 5 * (i % 2)), V.new(1.6, 1.6, 1.6))
				end
				local y, tilt, z = show.up or 0, 0, 0
				if show.rise then
					y = 40 * F.span(0.05, 0.55, t) * (1 - F.span(1.3, 1.6, t) ^ 2)
					z = -34 * F.span(1.3, 1.6, t) ^ 2
					tilt = if t > 1.3 and t < 1.6 then -70 else 0
				end
				local root = CF.new(0, 3 + y, z) * CF.Angles(rad(tilt), 0, 0)
				if show.air then
					root = root * CF.Angles(rad(if show.speed > 40 then -58 else -14), 0, 0)
				end
				local function limb(x: number, yy: number, a: number, s: number): any
					return root * CF.new(x, yy, 0) * CF.Angles(rad(a), 0, rad(s)) * CF.new(0, -1 + (if yy > 0 then 0.5 else 0), 0)
				end
				local run = if show.speed and not show.air then sin(t * 11) * 50 else 0
				local cast = if show[1] and show[1][1] and not show.speed then 80 * F.bump(0, 0.08, 0.35, 0.6, t) else 0
				kit:body({ torso = root, head = root * CF.new(0, 1.55, 0), left = limb(-1.5, 0.5, -run + cast, -6), right = limb(1.5, 0.5, run + cast, 6), leftLeg = limb(-0.5, -1, run, 0), rightLeg = limb(0.5, -1, -run, 0) })
				for i, e in show do
					if type(i) == "number" and e[1] and t >= e[1] and not seen[i] then
						seen[i] = true
						if e[2] == "wear" then
							X.wear(true)
						else
							X.play(e[2], table.clone(e[3]))
							if e[2] == "dive" and X.find("mark") then
								X.find("mark").over = true
							end
						end
						if e[4] then
							X.motion(e[4])
						end
						if e[5] then
							X.jab(e[5])
						end
					end
				end
				local torso = root * CF.new(0, 0.35, 0.55)
				local c = show.cam or (if show.near then { 2.2, 7, 16, 1, 4.6, -10 } else { 0, 9.5 + y * 0.8, 20 + z, 0, 4 + y * 0.8, -14 + z })
				X.step(dt, { eye = V.new(c[1], c[2], c[3]), look = root.Position + V.new(0, 1, 0), back = torso, body = root.Position, speed = show.speed or 0, air = show.air or (show.rise and y > 3), lit = show.lit or "110000" })
				kit:cam(CF.lookAt(V.new(c[1], c[2], c[3]), V.new(c[4], c[5], c[6])), 70)
				local _ = t0
			end, X = X }
		end,
	}
end
