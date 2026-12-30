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
			if not foe and f.far < 120 and (not ga or f.m == ga.m) then
				foe = f
			end
		end
		if not foe or (ga and ga.step ~= "on") then
			local sign = inst.gaSign
			if sign and flat(sign.at - at).Magnitude > 9 then
				K.act.move({ move = { to = sign.at, stop = 7 } })
				K.act.look({ look = { at = sign.at + Vector3.new(0, 4, 0), pitch = -6, pace = 3 } })
			else
				K.act.stop()
			end
			return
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
	seconds = 40, fps = 4, seed = 5, warm = 0.5,
	hunter = { first = "Remy", class = "fighter", preset = "start", age = 14 },
	place = { setup = to("sign") },
	camera = { zoom = 14, pitch = -11 },
	timeline = {},
	step = bot({}),
}
O.getaway_d = {
	seconds = 80, fps = 4, seed = 5, warm = 0.5,
	hunter = { first = "Remy", class = "fighter", preset = "start", age = 14 },
	place = { setup = to("d") },
	camera = { zoom = 14, pitch = -11 },
	timeline = {},
	step = bot({}),
}
return O
