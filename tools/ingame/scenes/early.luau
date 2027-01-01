--[[
	THE FIRST TWENTY MINUTES, played by somebody who has never seen the game: put down where NEXT GOAL puts them, up to
	the Gate, in, every hall to the boss, its chest, the plate at the end. Pictures four a second (fps): it is looked at,
	not filmed. The one who plays walks, swings, uses a move when it is there, drinks when hurt, and does what the
	screen says; it steps off the red about every third time.

		DEVICE=phone EVENTS=1 RIG_REAL=1 lune run tools/ingame/play early_gate1 OUTDIR
]]
local roblox = require("@lune/roblox")
local Vector3 = roblox.Vector3
local O: any = {}

local function flat(v: any): any
	return Vector3.new(v.X, 0, v.Z)
end
local function log(K: any, what: string)
	if K.saidLast ~= what then
		K.saidLast = what
		print(string.format("  %5.1f s  %s", K.now, what))
	end
end

-- which way now: a place, and how near is near enough
local function goal(K: any, D: any, inst: any, at: any): (any, number)
	local room = inst.rooms[inst.at]
	local L = room.layout
	local near = L.near or L.center
	if D.insideRoom(L, at) then
		return L.center, 5
	end
	if flat(near - at).Magnitude < 8 then
		return L.center, 5
	end
	-- (a tower: the next hall is over this one. Out of its far wall, along the outside of it up the ramp, and in at the
	-- same corner: DungeonBuilder's spiral)
	local below = inst.at > 1 and inst.rooms[inst.at - 1].layout
	if below and below.exitCF and near.Y - (below.floorY or below.center.Y) > 8 and not D.insideRoom(L, at) then
		if K.stairs ~= inst.at then
			local out, c = below.exitCF.Position, below.center
			local v = flat(out - c)
			local f = if math.abs(v.X) > math.abs(v.Z) then Vector3.new(math.sign(v.X), 0, 0) else Vector3.new(0, 0, math.sign(v.Z))
			local right = Vector3.new(-f.Z, 0, f.X)
			local half = (if f.X ~= 0 then below.size.Y else below.size.X) / 2
			local side = math.sign((near - c):Dot(right))
			local lane = right * (side * (half + 6 + 12) - (out - c):Dot(right))
			local foot, top = out + f * 15, flat(near) - f * 15 + Vector3.new(0, near.Y, 0)
			K.stairs, K.leg = inst.at, 1
			K.legs = { out - f * 6, foot, foot + lane, foot + lane + f * (top - foot):Dot(f), top, near + f * 8, L.center }
		end
		while K.leg < #K.legs and flat(K.legs[K.leg] - at).Magnitude < 4 do
			K.leg += 1
			log(K, string.format("up the tower, leg %d of %d", K.leg, #K.legs))
		end
		return K.legs[K.leg], 2
	end
	if inst.at > 1 then
		-- (to the way out of the hall behind first, on the line of the next one's way in)
		local off, last = near - L.center, inst.rooms[inst.at - 1].layout
		local n = if math.abs(off.X) > math.abs(off.Z) then Vector3.new(math.sign(off.X), 0, 0) else Vector3.new(0, 0, math.sign(off.Z))
		local far = (last.center - near):Dot(n) - (if n.X ~= 0 then last.size.X else last.size.Y) / 2 + 7
		local along = (at - near):Dot(n)
		local side = flat(at - near) - n * along
		if D.insideRoom(last, at) and far > 0 and flat(last.center - L.center).Magnitude > 40 and (along > far + 1.5 or side.Magnitude > 3) then
			return near + n * far, 1.5
		end
	end
	return near, 2
end

local function bot(o: any): (any, number, number) -> ()
	return function(K: any, t: number, dt: number)
		K.now = t
		if t < 0 then
			return
		end
		local r, D = K.body(), K.HL.dungeons
		if not r then
			return
		end
		local at = r.CFrame.Position
		local inst = D.of(K.me)
		-- a card or a plate that asks something: what it says first is pressed (after a look at it)
		local look = t > (K.lookAt or 0)
		if look then
			K.lookAt = t + 0.4
		end
		for _, w in if look then o.press or { "GO IN" } else {} do
			local b = K.button(w)
			if b then
				K.seenAt = K.seenAt or {}
				K.seenAt[w] = K.seenAt[w] or t
				if t - K.seenAt[w] > 1.6 then
					K.seenAt[w] = t + 4
					log(K, "presses " .. w)
					K.tap(b)
				end
			end
		end
		if not inst then
			-- the street: to the nearest Gate's banner, and its door
			if look and not (K.door and K.door.Parent) then
				local near = 260
				for _, p in K.h.service("Workspace"):GetDescendants() do
					if p.Name == "EnterGate" and p:IsA("ProximityPrompt") and p.Parent:IsA("BasePart") then
						local d = flat(p.Parent.CFrame.Position - at).Magnitude
						if d < near then
							near, K.door = d, p
						end
					end
				end
			end
			local prompt = K.door
			local best = prompt and prompt.Parent and prompt.Parent.CFrame.Position
			local far = best and flat(best - at).Magnitude or 0
			if best then
				if far > 11 then
					log(K, "walks to the Gate")
					K.act.move({ move = { to = best, stop = 9 } })
					K.act.look({ look = { at = best, pitch = -16, pace = 3 } })
				elseif t > (K.knock or 0) then
					K.knock = t + 9
					log(K, "holds E at the Gate")
					K.act.stop()
					prompt.Triggered:Fire(K.me)
				end
			end
			return
		end
		if inst.done then
			local chest = nil
			for _, c in inst.chests or {} do
				chest = if c.big and not c.opened[K.me] and c.model.Parent then c else chest
			end
			if chest then
				local p = chest.body.CFrame.Position
				if flat(p - at).Magnitude > 8 then
					log(K, "to the boss's chest")
					K.act.move({ move = { to = p, stop = 6 } })
					K.act.look({ look = { at = p, pitch = -18, pace = 3 } })
				else
					log(K, "opens the chest")
					K.act.stop()
					D.openChest(chest, K.me)
				end
			else
				log(K, "looks at the plate at the end")
				K.act.stop()
			end
			return
		end
		local room = inst.rooms[inst.at]
		if room.state ~= K.wasState or inst.at ~= K.wasAt then
			K.wasState, K.wasAt = room.state, inst.at
			log(K, string.format("hall %d of %d (%s%s): %s", inst.at, #inst.rooms, room.kind, if room.event then ", " .. room.event else "", tostring(room.state)))
		end
		-- three cards to pick from: read, then the first
		local powers = K.HL.power and K.HL.power.powers
		if look and powers and (powers.view(K.me) or {}).open then
			K.cardsAt = K.cardsAt or t
			if t - K.cardsAt > 3 then
				K.cardsAt = nil
				log(K, "picks a power")
				powers.pick(K.me, 1)
			end
		end
		local hum = K.me.Character:FindFirstChildOfClass("Humanoid")
		if hum.Health > 0 and hum.Health < hum.MaxHealth * 0.4 and t > (K.drank or 0) then
			K.drank = t + 6
			log(K, "drinks")
			K.press("X")
		end
		-- (on a ride: something slides down the deck. Two of three they jump, the third they learn it by)
		K.leap = function(hall: any, body: any, now: number)
			local g = hall.ride and hall.ride.log
			local L = hall.layout
			if not g or g.told then
				return
			end
			local along = math.clamp((body.CFrame.Position.Z - (L.center.Z - L.size.Y / 2)) / L.size.Y, 0, 1)
			if K.h.now() > g.from + along * 2.3 - 0.35 then
				g.told = true
				K.logs = (K.logs or 0) + 1
				log(K, "a log: " .. (if K.logs % 3 == 1 then "stands there" else "jumps") .. " at " .. now)
				if K.logs % 3 ~= 1 then
					K.press("Space")
				end
			end
		end
		local foe = nil
		for _, f in if room.state == "active" and not room.holdUntil then K.foes() else {} do
			if not foe and f.far < 120 then
				foe = f
			end
		end
		if foe then
			local reach = (if o.far then 20 else 5) + (foe.m.def and foe.m.def.size or 1)
			K.act.look({ look = { at = foe.at, pitch = -18, pace = 4 } })
			-- (the boss stumbles, and the screen says E: a moment to read it. Red at their feet: they dash off it now and then)
			local st = inst.stumble
			if st and not st.took[K.me] and t < (K.stood or t) + 6 then
				K.stood = K.stood or t
				if t > K.stood + 1.2 and t > (K.tryAt or 0) then
					K.tryAt = t + 1.5
					log(K, "it stumbles: presses E")
					K.press("E")
				end
			end
			local red = K.h.require(K.h.clientRoot.CombatWorld).markNear(at, 0)
			if red and not K.red then
				K.reds = (K.reds or 0) + 1
				if K.reds % 3 == 2 then
					log(K, "red at their feet: dashes")
					K.press("LeftShift")
				end
			end
			K.red = red
			K.leap(room, r, t)
			-- (the hall made for R: up to the heap that sleeps there, and R, as the line says)
			local nap = room.turn and room.turn.slot == "R" and room.turn.heap and not room.turn.up and room.turn.at
			if nap and not K.napped then
				if flat(nap - at).Magnitude > 9 then
					K.act.move({ move = { to = nap, stop = 7 } })
					K.act.look({ look = { at = nap, pitch = -18, pace = 3 } })
				else
					K.act.stop()
					K.napAt = K.napAt or t
					if t > K.napAt + 0.8 then
						K.napped = true
						log(K, "at the heap: presses R")
						K.press("R")
					end
				end
				K.last = at
				return
			end
			-- (the hall made for T: as its red fills)
			local blow = room.turn and room.turn.slot == "T" and room.turn.blow
			if blow and not blow.met and K.h.now() > blow.at - 0.8 then
				blow.met = true
				log(K, "the big swing comes down: presses T")
				K.press("T")
			end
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
					K.slot = ((K.slot or 0) % 4) + 1
					-- (a key that is still shut is tried once, read, and left alone)
					local slot = ({ "Q", "E", "R", "T" })[K.slot]
					local has = tostring(K.me.Character:GetAttribute("AbilityId" .. slot) or "") ~= ""
					K.shut = K.shut or {}
					if has or not K.shut[slot] then
						K.shut[slot] = not has
						K.press(slot)
					else
						K.move = t + 0.4
					end
				end
			end
		else
			local to, stop = goal(K, D, inst, at)
			-- (stones come down the ramp: over to the nearest lane that is not red)
			local show = inst.show
			local run = show and show.id == "ramp" and show.since and show.w and (at - show.ramp.foot):Dot(show.w.up)
			-- (on it: the hall it leads to lies beside it, a turn further)
			local reach = 0
			for _, x in run and show.w.x or {} do
				reach = math.max(reach, math.abs(x) + 6)
			end
			if run and run > -2 and run < show.w.len - 3 and math.abs((at - show.ramp.foot):Dot(show.w.right)) < reach then
				local w = show.w
				local side = (at - show.ramp.foot):Dot(w.right)
				local shut = {}
				for _, z in show.stones or {} do
					local down = if K.h.now() < z.at then w.len else w.len - (K.h.now() - z.at) * 32
					if down > run - 4 and down - run < 62 then
						shut[z.lane] = true
					end
				end
				local best, bd = side, 99
				for k, x in w.x do
					if not shut[k] and math.abs(x - side) < bd then
						best, bd = x, math.abs(x - side)
					end
				end
				if K.lane ~= best then
					K.lane = best
					log(K, string.format("on the ramp: over to the lane at %.0f", best))
				end
				to, stop = show.ramp.foot + w.up * math.min(w.len + 1, run + 9) + w.right * best, 1
			end
			-- (what the game itself points at: a stone one to try a new move on, the pup's mound, a ring to stand in)
			local les = inst.lesson
			local stone = les and les.stone and les.who[K.me] and les.stone
			if stone and room.state ~= "active" then
				to, stop = Vector3.new(stone.at.X, stone.at.Y, stone.at.Z), 7
				log(K, "goes to the stone one for " .. les.who[K.me])
				if flat(to - at).Magnitude < 9 and t > (K.tryAt or 0) then
					K.tryAt = t + 2.5
					log(K, "presses " .. les.who[K.me])
					K.press(les.who[K.me])
				end
			end
			local way = room.state == "active" and D.wayMark and D.wayMark.of(D, inst, K.me, room)
			if way and way.at then
				to, stop = Vector3.new(way.at[1], way.at[2], way.at[3]), 3
				log(K, "follows the mark: " .. tostring(way.word))
			end
			K.leap(room, r, t)
			-- (the way forks: to the left half of the deck, two chests)
			if room.ride and room.ride.phase == "fork" then
				local L = room.layout
				to, stop = Vector3.new(L.center.X - L.size.X * 0.25, at.Y, at.Z), 2
				log(K, "stands on the left half")
			end
			local task = room.state == "active" and room.task
			if task and not task.over and not way then
				if task.stones and task.order then
					-- (the stones in the order they lit)
					local s = task.stones[task.order[task.at + 1]]
					if s then
						to, stop = Vector3.new(s.at.X, s.at.Y, s.at.Z), 2
						log(K, "steps on stone " .. (task.at + 1))
					end
				elseif task.piles and task.taken > 0 then
					to, stop = Vector3.new(task.to.X, task.to.Y, task.to.Z), 3
					log(K, "leaves with what they took")
				end
			end
			if K.round and t < K.roundTill then
				-- (round what stands in the way, a desk, a pillar: as anybody would)
				K.act.move({ move = { to = K.round, stop = 0.5 } })
			elseif flat(to - at).Magnitude > stop then
				K.act.move({ move = { to = to, stop = stop } })
				K.act.look({ look = { at = to, pitch = -16, pace = 3 } })
			else
				K.act.stop()
			end
			-- (stuck against something: a hop)
			if K.last and flat(at - K.last).Magnitude < 0.05 and flat(to - at).Magnitude > stop + 1 then
				K.stuck = (K.stuck or 0) + dt
				if K.stuck > 0.7 then
					K.stuck = 0
					K.press("Space")
					local way = flat(to - at).Unit
					K.hand = -(K.hand or 1)
					K.tries = (K.tries or 0) + 1
					K.round = at + Vector3.new(-way.Z, 0, way.X) * K.hand * (7 + 3 * K.tries) + way * -2
					K.roundTill = t + 0.5 + 0.25 * math.min(6, K.tries)
				end
			end
		end
		-- (nobody fights and nothing changes for three quarters of a minute (a tower's ramp takes twenty seconds): the rest of the film would be the same picture)
		if foe or room.state == "active" or not K.lastFoe then
			K.lastFoe = t
		elseif t > K.lastFoe + 45 then
			log(K, string.format("gives up: stands at %s, wants to go to hall %d at %s", tostring(at), inst.at, tostring(room.layout.near or room.layout.center)))
			K.enough = true
		end
		if K.last and flat(at - K.last).Magnitude > 0.05 and not (K.roundTill and t < K.roundTill + 1) then
			K.tries = 0
		end
		K.last = at
	end
end
O.bot = bot

local function street(K: any)
	-- (as NEXT GOAL does it: out of the life's screen, put down in front of the nearest Gate)
	K.h.call("hwWalk", { on = false })
	K.h.wait(0.5)
	local r = K.h.call("hwWalk", { on = true, to = "gate" })
	print("  to the Gate:", r and r.ok, r and (r.toast or r.error))
	K.h.wait(1)
end

-- the first Gate, all of it, from the street
O.early_gate1 = {
	seconds = 115, fps = 4, seed = 4, warm = 0.5,
	hunter = { first = "Remy", class = "fighter", preset = "start", age = 12, tips = true },
	place = { setup = street },
	camera = { zoom = 14, pitch = -16 },
	timeline = {},
	step = bot({}),
}
-- somebody else's: a mage, a girl of thirteen
O.early_mage = {
	seconds = 170, fps = 4, seed = 9, warm = 0.5,
	hunter = { first = "Isha", class = "mage", preset = "start", gender = "f", age = 13, tips = true },
	place = { setup = street },
	camera = { zoom = 14, pitch = -16 },
	timeline = {},
	step = bot({ far = true }),
}
-- the second to the fifth, once the first is behind them (counts: what the game goes by)
for n = 2, 5 do
	O["early_gate" .. n] = {
		seconds = 170, fps = 4, seed = 10 + n, warm = 0.5,
		hunter = { first = "Remy", class = ({ "", "assassin", "ranger", "tanker", "fighter" })[n], preset = "start", age = 12, tips = true },
		place = {
			setup = function(K: any)
				local HW = K.h.require(K.h.sharedRoot.Engine.HunterWorld)
				local c = HW.state(K.life).counts
				c.raids, c.won = n - 1, n - 1
				-- (what those Gates gave: the moves they opened, a few levels, the hall made for the last move still owed)
				local prog = K.S.HunterLive.progress
				local st = prog.stateOf(K.session)
				st.stats = st.stats or {}
				st.stats.gates = n - 1
				prog.grant(K.me, K.session, K.h.require(K.h.sharedRoot.Hunter.Progression).totalFor(if n > 3 then n * 2 else n + 1), "kill")
				for k, slot in { "E", "R", "", "T" } do
					if k < n and slot ~= "" then
						prog.openSlot(K.me, K.session, slot)
					end
				end
				HW.state(K.life).slotHall = ({ "E", "R" })[n - 1]
				if n > 3 then
					-- (D-rank by then: a year older, the exam behind them)
					K.h.admin({ op = "rank", rank = 2 })
				end
				K.life.flags["hw_e_win"] = true
				street(K)
			end,
		},
		camera = { zoom = 14, pitch = -16 },
		timeline = {},
		step = bot({ far = n == 3 }),
	}
end
-- the exam for D-rank, from the letter's own card
O.early_exam = {
	seconds = 200, fps = 4, seed = 21, warm = 0.5,
	hunter = { first = "Remy", class = "fighter", preset = "start", age = 13, tips = true },
	place = {
		setup = function(K: any)
			local h, l, sim = K.h, K.life, K.S.sim
			local HW = h.require(h.sharedRoot.Engine.HunterWorld)
			local c = HW.state(l).counts
			c.raids, c.won = 8, 8
			for _, k in { "strength", "agility", "intelligence", "vitality" } do
				l.stats[k] = math.max(l.stats[k] or 0, 40)
			end
			l.battle, l.pending, l.run, l.queue = nil, nil, nil, {}
			local report, err = sim:forceEvent(l, "aw_reassess_D")
			print("  the letter:", report ~= nil, err)
			local r = h.call("choose", { index = 1 })
			print("  the exam:", r and r.ok, r and r.error)
			h.wait(1)
		end,
	},
	camera = { zoom = 14, pitch = -16 },
	timeline = {},
	step = bot({ press = { "GO IN", "START" } }),
}
-- the street, by somebody who doesn't go in: put down where NEXT GOAL puts them, a look round, a walk away and back
O.early_walk = {
	seconds = 44, fps = 4, seed = 4, warm = 0.5,
	hunter = { first = "Remy", class = "fighter", preset = "start", age = 12, tips = true },
	place = { setup = street },
	camera = { zoom = 14, pitch = -16 },
	timeline = {},
	step = function(K: any, t: number)
		K.now = t
		local r = K.body()
		if t < 0 or not r then
			return
		end
		K.from = K.from or r.CFrame.Position
		K.ahead = K.ahead or flat(r.CFrame.LookVector).Unit
		if t < 8 then
			K.act.look({ look = { yaw = t * 45, pitch = -10, pace = 3 } })
		else
			local to = K.from - K.ahead * (if t < 26 then 130 else 0)
			K.act.move({ move = { to = to, stop = 3 } })
			K.act.look({ look = { at = to, pitch = -14, pace = 3 } })
			log(K, if t < 26 then "walks away down the street" else "walks back")
		end
	end,
}
return O
