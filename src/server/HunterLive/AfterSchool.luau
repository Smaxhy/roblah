--[[
	WHAT SOMEBODY AT SCHOOL WANTED OUT OF THIS GATE (BitLeveling, server). Games/BitLeveling/AfterSchool says what it is, for
	which life, and what comes of it; this is the Gate's half, for each Hunter in it who was asked for something:

		find    it stands in a hall, off the way, in a light of its own with its name over it: walk up and you have it.
		        Something that can be spoiled is spoiled by a blow, until the next hall is cleared: then it's wrapped up and safe
		        (so a Hunter who thinks clears the hall first and picks it up afterwards). Which hall is the Gate's own. A pepper grows in the boss's hall, and only while the boss lives
		photo   near the boss, on your feet, and still for two seconds: click
		clean   a hall (or two) without a blow, or a boss that lands no more than so many
		quick   the whole Gate, in the time a race takes (DungeonWays.TUNE.race)

		X = AfterSchool.install(K)     K: DungeonGoals' hands, with L and D
		X.enters(inst, player)   X.wake(inst, room)   X.took(inst, player, amount)   X.cleared(inst, room)
		X.tick(inst, now)        X.over(inst)
	Only its own Hunter can take a thing, and sees to it alone: a friend in the same Gate loses nothing by it.
]]
local Hunter = (_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter")
local Things = require(Hunter:WaitForChild("SchoolThings")) :: any

local V3 = Vector3.new
local AfterSchool = {}
AfterSchool.TUNE = {
	near = 5.5, -- (how near takes it)
	still = 2, step = 1.4, -- (seconds, and how far a foot may slip in them)
	blow = 0.012, gap = 0.45, -- (a blow takes at least this share of your Health; two in this time are one)
	hall = 50, more = 70, -- (seconds for each hall, and for the rest)
	note = 3.4, job = 8.2, -- (when the note is read, and what there is to do is said)
	crystals = 2,
	here = 2.2, -- (seconds after a hall wakes, and what shines in it is said)
	home = 7, -- (seconds after the end, and somebody is waiting for you at school)
}
local JOB = {
	trumpet = "Find the trumpet. It shines, in one of these halls. Clear a hall with it, without a hit, and it's safe.",
	triangle = "The trumpet and the triangle are in two of these halls. Clear a hall with them, without a hit, and they're safe.",
	mushroom = "Three blue mushrooms, one in each hall. Look away from the path.",
	careful = "Three blue mushrooms, one in each hall. Get hit before the hall is clear, and they burst.",
	pepper = "A red pepper grows in the boss's hall. Pick it before the boss falls.",
	photo = "Stand still near the boss for two seconds. The camera does the rest.",
	teeth = "Stand still right in front of the boss for two seconds. Closer than you'd like.",
	clean1 = "Clear the first hall without being hit.", clean2 = "Clear the first two halls without being hit.",
	boss = "The boss may hit you five times. Not six.",
	quick = "Be quick: %d:%02d for the whole Gate.",
}
local SAY = {
	trumpet = "The trumpet! It goes BAAARP. Now don't let anybody hit it.", triangle = "The triangle! It's smaller than you thought.",
	mushroom = "A blue one. It hums in the bag.", pepper = "You've got it! It's warm. It's getting warmer.",
	dent = { "HONK. That was a dent.", "HONK. And another.", "Hoonk." }, burst = { "Pop. There goes a mushroom. Your bag is blue.", "Pop.", "Pop." },
	safe = "You wrap it up in your jacket. Nothing can dent it now.", bag = "It's safe in the bag now.",
	-- (as you come into the hall it is in)
	here = { trumpet = "Something gold shines in this hall.", triangle = "Something silver shines in this hall.", mushroom = "Something blue glows in this hall.", pepper = "There's the pepper, right by the boss." },
	photo = "There it is. Go close, and stand still.", boss = "Five hits. Not six.",
	ash = "The pepper turns to ash. It only grew while the boss did.",
}

function AfterSchool.install(K: any): any
	local L, D = K.L, K.D
	local S, sim = L.S, L.sim
	local T = AfterSchool.TUNE
	local X: any = {}

	local function rules(): any
		return sim.pack.afterSchool
	end
	local function lifeOf(player: any): any
		local session = S.sessions[player]
		return session and L.lifeOf(session) or nil
	end
	local function tell(player: any, line: string, tone: string?, who: string?)
		if player.Parent then
			L.event:FireClient(player, { fx = "story", who = who or "", line = line, tone = tone or "info" })
		end
	end
	-- (what the camera round your neck does: client/SchoolCamera)
	local function camera(player: any, d: any)
		d.fx = "schoolShot"
		if player.Parent then
			L.event:FireClient(player, d)
		end
	end
	local function plain(inst: any): boolean
		return inst.raid and not inst.practice and not inst.storyDef and not inst.forest and not inst.maiden and not inst.story
	end
	local function flat(a: Vector3, b: Vector3): number
		return V3(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	local function result(player: any, w: any, q: number, again: boolean?)
		local life = lifeOf(player)
		if life and rules() then
			rules().result(life, q, again)
		end
		w.q = if w.q and not again then math.min(w.q, q) else q
	end
	local function well(inst: any, player: any, w: any, line: string)
		tell(player, line, "good")
		local at = K.at(player)
		if at and not w.paid then
			w.paid = true
			pcall(K.crystals, inst, at, T.crystals, at.Y - 3)
		end
	end
	-- the halls that can hold something: not a rest, not the boss's, not one of islands
	local function halls(inst: any): number
		local n = 0
		for _, room in inst.rooms do
			n += if room.kind == "halls" then 1 else 0
		end
		return n
	end

	function X.enters(inst: any, player: any)
		local life = lifeOf(player)
		if not plain(inst) or not life or not rules() or (inst.school and inst.school[player]) then
			return
		end
		local ask = rules().ask(sim, life)
		if not ask then
			return
		end
		inst.school = inst.school or {}
		local w: any = { ask = ask, got = 0, hits = 0, blow = 0, things = {}, held = {} }
		inst.school[player] = w
		local job = nil
		if ask.k == "find" then
			-- (no more things than there are halls to stand them in)
			w.want = table.clone(ask.things)
			while #w.want > 1 and not ask.boss and #w.want > halls(inst) do
				table.remove(w.want)
			end
			w.of = #w.want
			job = if ask.boss then JOB.pepper elseif w.want[1] == "mushroom" then (if ask.careful then JOB.careful else JOB.mushroom) elseif w.of > 1 then JOB.triangle else JOB.trumpet
		elseif ask.k == "photo" then
			job = if ask.near < 20 then JOB.teeth else JOB.photo
		elseif ask.k == "clean" then
			w.halls = math.min(ask.halls or 1, halls(inst))
			job = if ask.boss then JOB.boss elseif w.halls > 1 then JOB.clean2 else JOB.clean1
		elseif ask.k == "quick" then
			w.lasts = halls(inst) * T.hall + T.more
			job = string.format(JOB.quick, w.lasts // 60, w.lasts % 60)
		end
		local function later(after: number, line: string?, who: string?)
			task.delay(after, function()
				if line and not inst.done and D.instanceOf(inst.id) == inst and inst.players[player] == "in" then
					tell(player, line, "info", who)
				end
			end)
		end
		later(T.note, ask.note, ask.who .. "'s note")
		later(T.job, job)
	end

	-- (a moment after the hall's own words)
	local function say(inst: any, player: any, line: string)
		task.delay(T.here, function()
			if not inst.done and inst.players[player] == "in" then
				tell(player, line, "info")
			end
		end)
	end
	-- open floor in a hall, as far from the way through it as there is
	local function aside(room: any, salt: number): Vector3?
		local lay = room.layout
		if lay.islands then
			return nil
		end
		local a, b = lay.near or lay.center, lay.far or lay.center
		local dir = V3(b.X - a.X, 0, b.Z - a.Z)
		dir = if dir.Magnitude > 1 then dir.Unit else V3(0, 0, -1)
		local list = {}
		for _, s in lay.spawns or {} do
			local to = V3(s.X - a.X, 0, s.Z - a.Z)
			table.insert(list, { at = V3(s.X, lay.floorY or s.Y, s.Z), off = (to - dir * to:Dot(dir)).Magnitude })
		end
		table.sort(list, function(x: any, y: any): boolean
			return x.off > y.off
		end)
		local e = list[math.min(#list, 1 + salt % 2)]
		return if e then e.at else nil
	end
	function X.wake(inst: any, room: any)
		for player, w in inst.school or {} do
			local ask = w.ask
			local here = if ask.k == "find" then (if ask.boss then room.kind ~= "halls" and inst.rooms[#inst.rooms] == room else room.kind == "halls" and room.event ~= "rest") else false
			-- (which hall: this Gate's own, and never one too few left for what there is to find)
			if here and not ask.boss then
				local left = 0
				for i = room.index, #inst.rooms do
					local r = inst.rooms[i]
					left += if r.kind == "halls" and r.event ~= "rest" then 1 else 0
				end
				here = #w.want >= left or (inst.id * 7 + room.index * 5) % left < #w.want
			end
			local what = here and w.want[1]
			local at = what and aside(room, inst.id + room.index)
			if what and at then
				table.remove(w.want, 1)
				local m = Things.build(what)
				m:PivotTo(CFrame.new(at) * CFrame.Angles(0, inst.id % 6, 0))
				m.Parent = inst.layout.model
				table.insert(w.things, { what = what, m = m, at = at, boss = ask.boss, room = room.index })
				say(inst, player, SAY.here[what])
			end
			if ask.k == "quick" and not w.ends then
				w.ends = os.clock() + w.lasts
			end
			if room == inst.rooms[#inst.rooms] then
				w.hits = if ask.boss then 0 else w.hits
				if w.q == nil and (ask.k == "photo" or (ask.k == "clean" and ask.boss)) then
					say(inst, player, SAY[if ask.k == "photo" then "photo" else "boss"])
				end
			end
		end
	end

	-- a blow that landed
	function X.took(inst: any, player: any, amount: number)
		local w = inst.school and inst.school[player]
		local ch = player.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		local now = os.clock()
		if not w or inst.done or not h or amount < h.MaxHealth * T.blow or now - w.blow < T.gap then
			return
		end
		w.blow, w.still = now, nil
		if w.aimed then
			w.aimed = nil
			camera(player, { k = "off" })
		end
		local ask = w.ask
		if ask.k == "find" and ask.careful and #w.held > 0 then
			w.spoiled = (w.spoiled or 0) + 1
			local soft = w.held[1] == "mushroom"
			if soft then
				table.remove(w.held)
			end
			local lines = if soft then SAY.burst else SAY.dent
			if lines[w.spoiled] then
				tell(player, lines[w.spoiled], "danger")
			end
			if w.q then
				result(player, w, 1)
			end
		elseif ask.k == "clean" and w.q == nil then
			if ask.boss then
				if inst.boss and not inst.boss.mid then
					w.hits += 1
					tell(player, if w.hits <= ask.boss then string.format("That's %d of %d.", w.hits, ask.boss) else "That's one too many. It still counts that you got up.", if w.hits <= ask.boss then "info" else "danger")
					if w.hits > ask.boss then
						result(player, w, 1)
					end
				end
			else
				tell(player, "That was a hit. Somebody is going to hear about that.", "danger")
				result(player, w, 1)
			end
		end
	end
	function X.cleared(inst: any, room: any)
		for player, w in inst.school or {} do
			if w.ask.k == "find" and w.ask.careful and #w.held > 0 and inst.players[player] == "in" then
				tell(player, if w.held[1] == "mushroom" then SAY.bag else SAY.safe, "good")
				w.held = {}
			end
			if w.ask.k == "clean" and not w.ask.boss and w.q == nil and room.kind == "halls" and inst.players[player] == "in" then
				w.got += 1
				if w.got >= w.halls then
					result(player, w, 2)
					well(inst, player, w, "Not one scratch! Now somebody has got to carry something.")
				else
					tell(player, "One hall, and not a scratch. One more.", "good")
				end
			end
		end
	end
	local function gone(t: any)
		pcall(function()
			t.m:Destroy()
		end)
	end
	function X.tick(inst: any, now: number)
		if not inst.school or inst.done then
			return
		end
		for player, w in inst.school do
			local p = inst.players[player] == "in" and K.at(player)
			local ask = w.ask
			if not p then
				continue
			end
			if ask.k == "find" then
				for i = #w.things, 1, -1 do
					local t = w.things[i]
					if flat(p, t.at) <= T.near and math.abs(p.Y - t.at.Y) < 12 then
						table.remove(w.things, i)
						gone(t)
						w.got += 1
						w.first = w.first or t.what
						-- (no hall after this one: it goes straight into the bag)
						local more = inst.rooms[t.room].state ~= "cleared"
						for i = t.room + 1, #inst.rooms do
							more = more or inst.rooms[i].kind == "halls"
						end
						if ask.careful and more then
							table.insert(w.held, t.what)
						end
						local many = if w.of > 1 then string.format(" (%d of %d)", w.got, w.of) else ""
						tell(player, SAY[t.what] .. many, "good")
						K.send(inst, "wayBreak", { at = { t.at.X, t.at.Y, t.at.Z }, color = Things.COLOR[t.what] })
						result(player, w, 2)
					end
				end
			elseif ask.k == "photo" and w.q ~= 2 then
				local b = inst.boss
				local root = b and not b.mid and K.hp(b.m) > 0 and b.m.model.PrimaryPart
				local far = root and flat(p, root.Position) - math.max(root.Size.X, root.Size.Z) / 2
				if root and far <= math.max(30, ask.near) then
					if w.still and flat(p, w.stood) <= T.step then
						if now - w.still >= T.still then
							local close = far <= 15
							w.still, w.aimed = nil, nil
							-- (from far off it counts as well; go closer, and it's a better one)
							if close or w.q == nil then
								result(player, w, if close then 2 else 1, true)
								camera(player, { k = "click", good = close, model = b.m.model })
								if close then
									well(inst, player, w, "Click. You could count its teeth.")
								else
									tell(player, "Click. It's a bit far away. Closer, and it's a better one.", "good")
								end
							end
						elseif not w.aimed and now - w.still >= 0.3 and (w.q == nil or far <= 15) then
							w.aimed = true
							camera(player, { k = "aim", lasts = T.still - 0.3 })
						end
					else
						w.still, w.stood = now, p
						if w.aimed then
							w.aimed = nil
							camera(player, { k = "off" })
						end
					end
				else
					w.still = nil
					if w.aimed then
						w.aimed = nil
						camera(player, { k = "off" })
					end
				end
			elseif ask.k == "quick" and w.ends and w.q == nil then
				if now > w.ends then
					result(player, w, 1)
					tell(player, "It's late. They'll have started without you. Go on, run!", "danger")
				elseif w.ends - now <= 30 and not w.last then
					w.last = true
					tell(player, "Thirty seconds!", "danger")
				end
			end
		end
	end
	-- the boss is down
	function X.over(inst: any)
		-- (cards wait at home: say that somebody is, once the Gate has been counted)
		for player, st in inst.players do
			if st == "in" and (plain(inst) or inst.maiden) then
				task.delay(T.home, function()
					local life = lifeOf(player)
					local now = life and rules() and rules().state(life)
					if now and now.open and now.told ~= now.step then
						now.told = now.step
						tell(player, rules().name(sim, life, rules().STORIES[now.s].who) .. " is waiting at your desk at school. You'll see when you go home.", "info")
					end
				end)
			end
		end
		for player, w in inst.school or {} do
			local ask = w.ask
			for _, t in w.things do
				gone(t)
				if t.boss and inst.players[player] == "in" then
					tell(player, SAY.ash, "info")
				end
			end
			w.things = {}
			if inst.players[player] ~= "in" then
				continue
			end
			if ask.k == "find" and w.got > 0 then
				local whole = w.got >= w.of and not w.spoiled
				if whole then
					well(inst, player, w, if w.first == "mushroom" then "Every last mushroom, and all of them whole." elseif ask.boss then "The pepper's still warm. You carry it by the stalk." else "Not one dent. Wim's going to count.")
				else
					result(player, w, 1)
				end
			elseif ask.k == "clean" and ask.boss and w.q == nil then
				result(player, w, 2)
				well(inst, player, w, string.format("Down, and it hit you %s. %s is never going to believe it.", if w.hits == 0 then "not once" elseif w.hits == 1 then "once" else w.hits .. " times", ask.who))
			elseif ask.k == "quick" and w.q == nil then
				result(player, w, 2)
				well(inst, player, w, "In time! Now run.")
			end
		end
	end
	return X
end

return AfterSchool
