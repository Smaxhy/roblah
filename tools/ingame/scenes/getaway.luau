--[[
	THE ONE THAT GOT AWAY (server/HunterLive/GotAway), each meeting as somebody plays it who dodges and guards by what
	the screen says. ID=nib picks which of the twelve; pictures four a second.

		ID=nib DEVICE=phone EVENTS=1 RIG_REAL=1 lune run tools/ingame/play getaway_e OUTDIR
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Vector3 = roblox.Vector3
local O: any = {}

local function flat(v: any): any
	return Vector3.new(v.X, 0, v.Z)
end
local function log(K: any, what: string)
	if K.saidLast ~= what then
		K.saidLast = what
		print(string.format("  %5.1f s  %s", K.now or 0, what))
	end
end
-- hand: 0 .. 1, how often it does the right thing when something is coming
local function bot(o: any): (any, number, number) -> ()
	return function(K: any, t: number, _dt: number)
		K.now = t
		if process.env.DBG and t > 10.5 then
			print(string.format("   .. %.3f %d MB", t, gcinfo() // 1024)) -- (where the memory goes)
		end
		local r, D = K.body(), K.HL.dungeons
		local inst = r and D.of(K.me)
		if t < 0 or not r or not inst or not inst.rooms then
			return
		end
		local at = r.CFrame.Position
		local ga = inst.ga
		log(K, if ga then "it: " .. ga.step .. " " .. tostring(ga.moving or "") elseif inst.done then "the Gate is " .. tostring(inst.state) else "hall " .. inst.at .. " " .. tostring(inst.rooms[inst.at].state))
		local room = inst.rooms[inst.at]
		-- something is coming: out of it, or behind a guard
		local out = ga and ga.step == "on" and D.dangerAt and D.dangerAt(inst.id, at) or nil
		local guard = ga and ga.moving and string.find(ga.moving, "^" .. (o.guard or ga.row.guard.id)) ~= nil
		if guard and out and not K.held then
			K.held = t
			K.act.stop()
			K.act.hold({ hold = "F" })
		elseif K.held and t > K.held + 0.5 and not (guard and out) then
			K.held = nil
			K.act.letgo({ letgo = "F" })
		end
		if K.held then
			return
		end
		if out and not guard then
			if t > (K.dashAt or 0) then
				K.dashAt = t + 1.3
				K.act.move({ move = { to = at + out * 16, stop = 1 } })
				K.press("LeftShift")
			end
			return
		end
		local foe = nil
		for _, f in if not room.holdUntil or os.clock() > room.holdUntil then K.foes() else {} do
			if not foe and f.far < 120 and not f.m.model:GetAttribute("OnlySeen") and (not ga or f.m == ga.m) then
				foe = f
			end
		end
		if not foe or (ga and ga.step ~= "on") then
			local sign = inst.gaSign
			if sign and o.help and sign.n >= 1 and not sign.helped and flat(sign.at - at).Magnitude < 10 then
				K.helpAt = K.helpAt or t + 1.5
				if t > K.helpAt then
					D.gotAway.help(inst, K.me) -- (HELP UP, held)
				end
			end
			if sign and flat(sign.at - at).Magnitude > 9 then
				K.act.move({ move = { to = sign.at, stop = 7 } })
				K.act.look({ look = { at = sign.at + Vector3.new(0, 4, 0), pitch = -6, pace = 3 } })
			else
				K.act.stop()
			end
			return
		end
		if o.weak and process.env.QUICK then
			for _, f in K.foes() do
				f.m.hum.Health = 0 -- (QUICK=1: straight to what the scene is about)
			end
		end
		if o.weak and foe.m.hum and foe.m.hum.Health > 2 then
			foe.m.hum.Health = 2 -- (its fights are looked at elsewhere)
		end
		local reach = (if o.far then 20 else 5) + (foe.m.bulk or foe.m.def and foe.m.def.size or 1)
		K.act.look({ look = { at = foe.at, pitch = -10, pace = 4 } })
		if foe.far > reach then
			K.act.move({ move = { to = foe.at, stop = reach - 1.5 } })
		else
			K.act.stop()
			if t > (K.swing or 0) then
				K.beat = ((K.beat or 0) % 5) + 1
				K.swing = t + (if K.beat == 5 then 0.9 else 0.4)
				K.press(if K.beat == 5 then "right" else "click")
			end
			if t > (K.move or 6) then
				K.move = t + 5
				K.slot = ((K.slot or 0) % 2) + 1
				K.press(({ "Q", "E" })[K.slot])
			end
		end
	end
end
O.bot = bot

local ID = process.env.ID
local function to(what: string, weak: boolean?): (any) -> ()
	return function(K: any)
		local r = K.h.admin({ op = "gotAway", to = what, id = ID })
		print("  the menu:", r and r.ok, r and (r.toast or r.error))
		for _ = 1, 40 do
			K.h.wait(0.5)
			local inst = K.HL.dungeons.of(K.me)
			if inst and (inst.boss or not weak) and inst.at >= 1 then
				if weak then
					inst.boss.m.hum.Health = 1
				end
				break
			end
		end
	end
end
-- the third Gate, from the last blow on its boss
O.getaway_e = {
	seconds = 78, fps = 4, seed = 5, warm = 0.5,
	hunter = { first = "Remy", class = process.env.CLASS or "fighter", preset = "start", age = 12 },
	place = { setup = to("e", true) },
	camera = { zoom = 14, pitch = -11 },
	timeline = {},
	step = bot({ far = process.env.CLASS == "ranger" or process.env.CLASS == "mage" }),
}
O.getaway_sign = {
	seconds = tonumber(process.env.SECS) or 46, fps = tonumber(process.env.FPS) or 4, seed = 5, warm = 0.5,
	hunter = { first = "Remy", class = "fighter", preset = "start", age = 14 },
	place = { setup = to("sign") },
	camera = { zoom = 14, pitch = -11 },
	timeline = {},
	step = bot({ weak = true, help = process.env.HELP ~= "0" }),
}
O.getaway_d = {
	seconds = 62, fps = 4, seed = 5, warm = 0.5,
	hunter = { first = "Remy", class = "fighter", preset = "start", age = 14 },
	place = { setup = to("d") },
	camera = { zoom = 14, pitch = -11 },
	timeline = {},
	step = bot({}),
}
-- its card and what is behind it. PICK: the choice on the card. FIN: the button at the end of its den.
-- STOP=card: only the card, on the life's own screen
local PICK = tonumber(process.env.PICK) or 1
local FIN = tonumber(process.env.FIN) or 1
local function card(what: string, last: boolean): (any) -> ()
	return function(K: any)
		local h = K.h
		local r = h.admin({ op = "gotAway", to = what, id = ID })
		print("  the menu:", r and r.ok, r and (r.toast or r.error))
		h.wait(0.5)
		r = h.call("choose", { index = PICK })
		print("  the card:", r and r.ok, r and r.error)
		local D, inst = K.HL.dungeons, nil
		for _ = 1, 40 do
			h.wait(0.5)
			inst = D.of(K.me)
			if inst and inst.at >= 1 then
				break
			end
			local b = K.button("GO IN") or K.button("START")
			if b then
				K.tap(b)
			end
		end
		print("  in:", inst ~= nil, inst and inst.story)
		if inst and last then
			for i = 1, #inst.rooms - 1 do
				local room = inst.rooms[i]
				for _ = 1, 40 do
					h.wait(0.25)
					for _, m in if room.state == "active" and not room.holdUntil then table.clone(room.monsters) else {} do
						m.hum.Health = 0
					end
					if room.state == "cleared" then
						break
					end
				end
				if i < #inst.rooms - 1 then
					h.admin({ op = "gateNext" })
				end
			end
		end
	end
end
local walk = (require("./early") :: any).bot({ press = { "GO IN", "START" } })
local fight = bot({})
local function deep(o: any): (any, number, number) -> ()
	return function(K: any, t: number, dt: number)
		K.now = t
		local inst = K.HL.dungeons.of(K.me)
		if t < 0 or not inst or not inst.rooms then
			return walk(K, t, dt)
		end
		local ga = inst.ga
		if ga then
			if ga.m and ga.step == "on" and o.weak and t > (K.hurtAt or 0) then
				-- (its Health goes as fast as a whole party would take it: the scene is looked at, not measured)
				K.hurtAt = t + 0.25
				ga.m.hum.Health -= ga.m.hum.MaxHealth * o.weak * 0.25
			end
			if ga.step == "down" then
				K.act.stop()
				K.downAt = K.downAt or t
				if t > K.downAt + 5 and not K.chose then
					K.chose = true
					-- (the button itself, as a hand would)
					print(string.format("  %5.1f s  the end: %s", t, tostring(K.h.press("Answer" .. (1 + FIN)))))
				end
				return
			end
			return fight(K, t, dt)
		end
		local room = inst.rooms[inst.at]
		if room and room.state == "active" and not room.holdUntil then
			K.since = K.since or t
			if t > K.since + (o.hall or 6) then
				for _, m in table.clone(room.monsters) do
					if m.hum then
						m.hum.Health = 0
					end
				end
			end
		else
			K.since = nil
		end
		-- (up against a chest in the middle of a hall: round it)
		local r = K.body()
		local at = r and flat(r.CFrame.Position)
		if at then
			if t < (K.roundTill or 0) then
				return K.act.move({ move = { to = at + Vector3.new(14, 0, 2), stop = 1 } })
			end
			K.stood = if K.was and (at - K.was).Magnitude < 0.05 then (K.stood or 0) + dt else 0
			K.was = at
			if K.stood > 1.2 and room and room.state ~= "active" then
				K.stood, K.roundTill = 0, t + 0.7
				return
			end
		end
		return walk(K, t, dt)
	end
end
-- the chase, from its first hall to the last door and what comes of it
O.getaway_c = {
	seconds = 80, fps = 4, seed = 5, warm = 0.5,
	hunter = { first = "Remy", class = process.env.CLASS or "fighter", preset = "typicalC", age = 19 },
	place = { setup = card("c", false) },
	camera = { zoom = 14, pitch = -11 },
	timeline = {},
	step = deep({ hall = 5, weak = 0.03 }),
}
-- its den, from the last door
-- (WEAK=0.12 SECS=60: over in no time, to look at how it ends)
O.getaway_b = {
	seconds = tonumber(process.env.SECS) or 110, fps = 4, seed = 5, warm = 0.5,
	hunter = { first = "Remy", class = process.env.CLASS or "fighter", preset = "typicalB", age = 24 },
	place = { setup = card("den", true) },
	camera = { zoom = 14, pitch = -11 },
	timeline = {},
	step = deep({ weak = tonumber(process.env.WEAK) or 0.02 }),
}
return O
