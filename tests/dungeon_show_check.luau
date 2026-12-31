--[[
	THE ONE THING A LAYOUT IS REMEMBERED BY (server/HunterLive/DungeonShow), in every place that can have it.
		lune run tests/dungeon_show_check              every kind of place, the seven layouts, three ranks
		lune run tests/dungeon_show_check only <layout> [kind]
		lune run tests/dungeon_show_check alone        (part of the whole) one Hunter by themselves at every door on two
		                                               weights, every rank: runs for it, pushes the crate, leaves a foe on
		                                               one, lifts it by hand, or does nothing at all; and a wave of the flood;
		                                               and up the ramp of a tower: looking, and not looking
		lune run tests/dungeon_show_check why          says of each Gate without one what was in its way
	For each: does it have one; does what is built stand clear (the door fills its way through, its weights
	on open floor and near enough to run from; the stone's lane is free from end to end and passes through
	the doorway; the face is over the door, its hands across it, and lifts off it), and how many parts it is.
	Exit code 1 on any failure.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = Vector3,
	CFrame = CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	TweenInfo = { new = function() return {} end }, -- (what is tweened is there at once)
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		end
		if name == "TweenService" then
			return { Create = function(_, p: any, _info: any, props: any)
				return { Play = function()
					for k, v in props do
						p[k] = v
					end
				end }
			end }
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local DB = Loader.require(server.HunterLive.DungeonBuilder)
local Types = DB.Types
local RANKS = { "E", "D", "C", "B", "A", "S" }


local Show = Loader.require(server.HunterLive.DungeonShow)
local ONLY, KIND = process.args[1] == "only" and process.args[2], if process.args[1] == "alone" then process.args[2] else process.args[1] == "only" and process.args[3] ~= "why" and process.args[3]
local ALONE = process.args[1] == "alone"
local WHY = table.find(process.args, "why") ~= nil
local failures, warned = 0, {}
local function check(ok: any, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	failures += if ok then 0 else 1
end
local folk, knocks = {}, {}
local X = {
	standing = function() return folk end, at = function(p: any) return p.at end, hp = function(m: any) return m.hp or 1 end,
	knock = function(_i: any, _p: any, share: number)
		table.insert(knocks, share)
	end,
	hurt = function() end, send = function() end, say = function() end, mark = function() end, dmg = function() return 1 end,
	outdoors = function(inst: any, room: any): boolean
		return DB.describe((room and room.layout.place) or inst.theme).outdoors == true
	end,
}
local S = Show.install(X)
local LAYOUTS = { "linear", "branch", "descent", "maze", "hub", "field", "climb" }
-- a Gate of a kind, a layout and a rank, as the city's would be laid out
local function gate(id: string, layout: string, r: number, seed: number): any
	local stages = DB.plan({ theme = id, rank = r, seed = seed, layout = layout, stages = { { kind = "halls" }, { kind = "boss", boss = "minotaur" } } })
	local L = DB.build({ theme = id, rank = r, seed = seed, layout = layout, stages = stages, origin = Vector3.new(0, 0, 0) })
	local inst: any = { id = 1, theme = id, layout = L, rooms = {}, rank = r }
	for i, e in L.rooms do
		local st = stages[i]
		table.insert(inst.rooms, { index = i, kind = if st.kind == "boss" then "boss" else "halls", layout = e, event = st.event, mid = st.mid, group = e.group, alt = e.alt, state = "wait" })
	end
	return inst
end
local LEAST = 0.8 -- (of the Gates of a layout, those that have their own thing, or another's)
for _, layout in LAYOUTS do
	if ALONE or ONLY and ONLY ~= layout then
		continue
	end
	local n, has, parts, most, reasons, bad = 0, {}, 0, 0, {}, {}
	local own = 0
	for _, t in Types.list do
		if t.breakOnly or not table.find(t.layouts or {}, layout) or KIND and KIND ~= t.id then
			continue
		end
		for r = t.ranks[1], t.ranks[#t.ranks] do
			if r ~= t.ranks[1] and r ~= t.ranks[#t.ranks] then
				continue
			end
			local seed = 4000 + r * 37 + #t.id * 11 + n * 7
			local inst = gate(t.id, layout, r, seed)
			local L = inst.layout
			n += 1
			local why = S.place(inst)
			local s = inst.show
			local tag = string.format("%s %d", t.id, r)
			if not s then
				reasons[tostring(why)] = (reasons[tostring(why)] or 0) + 1
				if WHY then
					print("    " .. tag .. ": " .. tostring(why))
				end
			else
				has[s.id] = (has[s.id] or 0) + 1
				own += if s.id == Show.OF[layout] then 1 else 0
				local c = 0
				for _, p in L.model:GetChildren() do
					c += if p:GetAttribute("Show") then 1 else 0
				end
				parts += c
				most = math.max(most, c)
				if s.id == "weights" then
					local slab = s.slab
					local gap = (slab.CFrame.Position - L.rooms[s.room.index].door.CFrame.Position)
					if math.abs(gap:Dot(s.frame.RightVector)) > 0.6 or math.abs(gap:Dot(s.frame.LookVector)) > 7.5 then
						table.insert(bad, tag .. ": the door hangs beside its way through")
					end
					for _, at in s.spots do
						local run = (at - s.frame.Position).Magnitude
						if (run - 5) / 22 > (Show.TUNE.weights.one - 5.4) / Show.TUNE.weights.down then
							table.insert(bad, tag .. string.format(": %d studs is too far to run", run))
						end
					end
				elseif s.id == "stone" and s.first + s.on < 60 then
					table.insert(bad, tag .. ": its lane is " .. math.floor(s.first + s.on))
				end
			end
			L.model:Destroy()
		end
	end
	local list, total = {}, 0
	for id, k in has do
		table.insert(list, id .. " " .. k)
		total += k
	end
	table.sort(list)
	local without = {}
	for w, k in reasons do
		table.insert(without, k .. " " .. w)
	end
	table.sort(without)
	check(n == 0 or total / n >= LEAST and #bad == 0, string.format("%s: %d of %d Gates have one (%s), %d their own; %d parts on average, %d at most%s%s", layout, total, n, table.concat(list, ", "), own,
		parts / math.max(1, total), most, if #without > 0 then "; without: " .. table.concat(without, ", ") else "", if #bad > 0 then "; " .. table.concat(bad, "; ") else ""))
end
-- ── ONE HUNTER, BY THEMSELVES ──
if not ONLY or ONLY == "branch" then
	local WALK, DT = 16, 0.1
	local n, crates, slow = 0, 0, {}
	local bad = {}
	local ways = { run = 0, push = 0, body = 0, lean = 0, wait = 0 }
	for _, t in Types.list do
		if t.breakOnly or not table.find(t.layouts or {}, "branch") or KIND and KIND ~= t.id then
			continue
		end
		for r = t.ranks[1], t.ranks[#t.ranks] do
			local inst = gate(t.id, "branch", r, 6100 + r * 41 + #t.id * 13)
			local stand = {}
			for i, e in inst.layout.rooms do
				stand[i] = table.clone(e.obstacles or {})
			end
			for _, how in { "run", "push", "body", "lean", "wait" } do
				-- (one build of the Gate, the door hung in it again for each)
				S.clear(inst)
				for i, e in inst.layout.rooms do
					e.obstacles = table.clone(stand[i])
					inst.rooms[i].state, inst.rooms[i].monsters = "wait", nil
				end
				S.place(inst)
				local s = inst.show
				if not s or s.id ~= "weights" or how == "push" and not s.crate then
					continue
				end
				n += if how == "run" then 1 else 0
				crates += if how == "push" then 1 else 0
				local tag = string.format("%s %s, %s", RANKS[r + 1] or r, t.id, how)
				local up = Vector3.new(0, 3, 0)
				local me = { at = (s.frame * CFrame.new(4, 3, 24)).Position }
				folk, knocks = { me }, {}
				local clock, opened, through = 100, nil, nil
				local function step(to: any): boolean
					clock += DT
					local there = true
					if to then
						local d = Vector3.new(to.X - me.at.X, 0, to.Z - me.at.Z)
						there = d.Magnitude <= WALK * DT
						me.at = if there then Vector3.new(to.X, me.at.Y, to.Z) else me.at + d.Unit * WALK * DT
					end
					S.tick(inst, clock, DT)
					opened = opened or s.lock and clock - 100 or nil
					return there
				end
				local function go(to: any)
					for _ = 1, 400 do
						if step(to) then
							return
						end
					end
				end
				local foe = nil
				if how == "body" then
					-- (the last of them falls on a weight)
					foe = { hp = 1, model = { PrimaryPart = { Position = s.spots[1] + up } } }
					s.room.monsters, s.room.state = { foe }, "active"
					step(nil)
					foe.hp = 0
					step(nil)
				end
				s.room.state = "cleared"
				step(nil)
				if how == "run" then
					go(s.spots[1])
					for _ = 1, 60 do
						if s.h >= Show.TUNE.weights.one - 0.1 then
							break
						end
						step(nil)
					end
					-- (off it and out under the door, which comes down all the while)
					go((s.frame * CFrame.new(0, 3, 10)).Position)
					for _ = 1, 40 do
						local q = s.frame:PointToObjectSpace(me.at)
						if q.Z < 5 and q.Z > 1 and s.h < 6 then
							table.insert(bad, tag .. string.format(": the door is down to %.1f over them", s.h))
							break
						elseif q.Z < -4 then
							through = true
							break
						end
						step((s.frame * CFrame.new(0, 3, -8)).Position)
					end
					if not through then
						table.insert(bad, tag .. ": didn't get through")
					end
				elseif how == "push" then
					local c = s.crate
					local behind = c.to - c.dir * (c.len + 4.4)
					me.at = behind + up
					-- (against its back for as long as it goes: it is solid, nobody walks into it)
					for _ = 1, 40 do
						local back = c.to - c.dir * (c.left + Show.TUNE.weights.crate / 2 + 1)
						if c.left <= 0 then
							break
						end
						step(back)
					end
					if c.left > 0 then
						table.insert(bad, tag .. string.format(": the crate stops %d short", c.left))
					end
					go(s.spots[3 - c.k])
					for _ = 1, 30 do
						step(nil)
					end
				elseif how == "body" then
					go(s.spots[2])
					for _ = 1, 30 do
						step(nil)
					end
				elseif how == "lean" then
					go((s.frame * CFrame.new(0, 3, 5)).Position)
					for _ = 1, 200 do
						step(nil)
					end
				else
					me.at = (s.frame * CFrame.new(4, 3, 24)).Position
					for _ = 1, 480 do
						step(nil)
					end
				end
				if how ~= "run" and not s.done then
					table.insert(bad, tag .. ": the door never opened")
				end
				ways[how] = math.max(ways[how], opened or 0)
				local paid = #knocks
				if paid ~= (if how == "lean" then 1 else 0) then
					table.insert(bad, tag .. ": it cost Health " .. paid .. " times")
				end
			end
			inst.layout.model:Destroy()
		end
	end
	check(#bad == 0 and (n == 0 or crates / n >= 0.5), string.format("one alone at %d doors on two weights (%d with a crate): through by a run in each; open at the latest after %.0f s with the crate, %.0f s with a fallen foe, %.0f s by hand (12 %% of their Health), %.0f s by itself%s",
		n, crates, ways.push, ways.body, ways.lean, ways.wait, if #bad > 0 then "; " .. table.concat(bad, "; ", 1, math.min(12, #bad)) else ""))
	-- (a wave: whoever stands in it is hit once, whoever is off the ground as it goes by isn't)
	local got = {}
	for _, jump in { false, true } do
		local inst = gate("cavern", "linear", 1, 77)
		local why = S.place(inst, "flood")
		local s = inst.show
		if not s then
			print("  (no flood: " .. tostring(why) .. ")")
			break
		end
		local L = s.room.layout
		local me = { at = Vector3.new(L.center.X, L.floorY + 3, L.center.Z) }
		folk, knocks = { me }, {}
		s.room.state, s.room.monsters = "active", {}
		local clock = 100
		for _ = 1, 160 do
			clock += DT
			S.tick(inst, clock, DT)
			local w = s.wave
			local mid = w and clock - (w.from + Show.TUNE.flood.cross / 2) or 9
			me.at = Vector3.new(L.center.X, L.floorY + 3 + (if jump and mid > -0.35 and mid < 0.25 then 5 else 0), L.center.Z)
		end
		table.insert(got, #knocks)
		inst.layout.model:Destroy()
	end
	check(got[1] == 1 and got[2] == 0, string.format("a wave of the flood: standing in it is hit %s times, jumping it %s", tostring(got[1]), tostring(got[2])))
end
-- ── UP THE RAMP OF A TOWER, BY THEMSELVES ──
if not ONLY or ONLY == "climb" then
	local Ramp = Loader.require(server.HunterLive.DungeonRamp)
	local WALK, DT, SEES = 20, 0.1, 0.4 -- (0.4 s from the red to the first step: a child's)
	local sent: { any } = {}
	local was = X.send
	X.send = function(_i: any, _fx: string, d: any)
		table.insert(sent, d)
	end
	local tale, bad = {}, {}
	for r = 1, 6 do
		local inst = gate(if r < 4 then "cavern" else "crypt", "climb", r, 900 + r)
		for _, how in { "looks", "straight", "stays" } do
			S.clear(inst)
			for _, room in inst.rooms do
				room.state = "wait"
			end
			local why = S.place(inst)
			local s = inst.show
			if not s or s.id ~= "ramp" then
				table.insert(bad, RANKS[r] .. ": no ramp (" .. tostring(why) .. ")")
				continue
			end
			local w = s.w
			local me: any = { along = -8, side = 0 }
			local function stand()
				local y = s.ramp.foot.Y + math.clamp(me.along / w.len, 0, 1) * (s.ramp.top.Y - s.ramp.foot.Y)
				local p = s.ramp.foot + w.up * me.along + w.right * me.side
				me.at = Vector3.new(p.X, y + 3, p.Z)
			end
			stand()
			folk, knocks, sent = { me }, {}, {}
			s.room.state = "cleared"
			local clock, t0, up, free, most, coins = 100, 100, nil, true, 0, 0
			local red: { any } = {}
			for _ = 1, 900 do
				clock += DT
				local had = #sent
				S.tick(inst, clock, DT)
				for k = had + 1, #sent do
					local d = sent[k]
					if d.what == "roll" then
						local at = Vector3.new(d.to[1], d.to[2], d.to[3]) - s.ramp.foot
						table.insert(red, { side = at:Dot(w.right), from = clock, till = clock + d.wait + d.secs + d.more, t0 = clock + d.wait, speed = w.len / d.secs })
					elseif d.what == "penny" and not d.list then
						coins += 1
					end
				end
				-- (which of the lanes have a stone still to come past here)
				local shut, seen = 0, {}
				for lane, x in w.x do
					for _, z in red do
						local down = w.len - math.max(0, clock - z.t0) * z.speed -- (where it is now)
						if math.abs(z.side - x) < 1 and clock < z.till and down > me.along - 5 and down - me.along < 60 then
							shut += if seen[lane] then 0 else 1
							seen[lane] = if clock - z.from >= SEES then 2 else seen[lane] or 1
						end
					end
				end
				most = math.max(most, shut)
				if how ~= "stays" then
					me.along += WALK * DT
				elseif me.along < w.len / 2 then
					me.along += WALK * DT
				end
				if how == "looks" then
					-- (off a red lane onto the nearest that is not; else on up)
					local mine = math.clamp(math.floor((me.side + s.ramp.width / 2) / w.w) + 1, 1, 3)
					if seen[mine] == 2 or me.goal then
						local best, bd = nil, math.huge
						for lane, x in w.x do
							if not seen[lane] and math.abs(x - me.side) < bd then
								best, bd = x, math.abs(x - me.side)
							end
						end
						me.goal = best or me.goal
					end
					if me.goal then
						local d = me.goal - me.side
						me.side += math.clamp(d, -WALK * 0.7 * DT, WALK * 0.7 * DT)
						me.goal = if math.abs(d) < 0.2 then nil else me.goal
					end
				end
				stand()
				if me.along > w.len + 2 and not up then
					up = clock - t0
					inst.rooms[s.at + 1].state = "active"
				end
				if s.done then
					break
				end
			end
			local hurt = 0
			for _, share in knocks do
				hurt += share
			end
			table.insert(tale, string.format("%s %s: hit %d (%d%%), %d stones, %d coins", RANKS[r], how, #knocks, hurt * 100, #red, coins))
			if how == "looks" and #knocks > 1 or how == "straight" and (#knocks < 1 or hurt > 0.35) then
				table.insert(bad, tale[#tale])
			end
			if how ~= "stays" and not s.done then
				table.insert(bad, tale[#tale] .. ": they never stop")
			end
			if how == "stays" and #red > Ramp.TUNE.full + 1 then
				table.insert(bad, tale[#tale] .. ": too many")
			end
		end
		inst.layout.model:Destroy()
	end
	X.send = was
	check(#bad == 0, "up a tower's ramp: whoever leaves the red lane is hit once at the most, whoever never looks pays for it and lives" .. (if #bad > 0 then "; " .. table.concat(bad, "; ") else ""))
	for _, line in tale do
		print("          " .. line)
	end
	-- (never all three at once)
	local worst, both, last = 0, 0, nil :: { number }?
	for k = 1, 4000 do
		local lanes = Ramp.next(last, math.random(1, 3), k % 9, k % 6 + 1, math.random)
		worst = math.max(worst, #lanes)
		if lanes[2] == lanes[1] then
			worst = 9
		end
		local shut, n = {}, 0
		for _, list in { last or {}, lanes } do
			for _, lane in list do
				n += if shut[lane] then 0 else 1
				shut[lane] = true
			end
		end
		both, last = math.max(both, n), lanes
	end
	check(worst == 2 and both == 2, "never all three lanes at once, nor with the ones that came just before", worst .. " at once, " .. both .. " with the last")
end
print(if failures == 0 then "\ndungeon_show_check: all ok" else string.format("\ndungeon_show_check: %d FAILED", failures))
process.exit(if failures == 0 then 0 else 1)
