--[[
	WHEN SOMEBODY SAYS SOMETHING (server). A few words over their head for three seconds, seldom:
	server/HunterLive/NpcLines has the words, this has the manners.

	  IN A GATE   three to five lines in all, spread over it, never two within GAP seconds, never the
	              same twice, never while the boss or the story has the word. What is of use comes first:
	              "Left!" when the ground under you is marked, "Behind you!", "Hold still, I've got you."

		Talk.bubble(model, line, seconds?) -> boolean    the words over a head (nobody says two at once)
		Talk.install(C) -> T                             C = { dangerAt, pose? }
		T.gate(st, r, when, now, urgent?) -> boolean     somebody in a Gate says a line for this moment
		T.turn(st, now)                                  once a turn: is there anything to say
		Talk.log                                         the last sixty: { t, line, who, when }
	st: AllyMind's (the Gate, its lead). No remote, no window, no sound: a small BillboardGui that is
	seen from near (server/HunterLive/CrownStreet's own look), gone by itself.
]]
local Lines = require(script.Parent:WaitForChild("NpcLines"))

local Talk = {
	GAP = 12, -- seconds between two lines in a Gate
	MOST = 5,
	log = {} :: { any },
	count = 0, -- how many in all
	last = {} :: { [string]: number }, -- [line] = when it was last said, anywhere
	AGAIN = 600, -- seconds before the same words are heard again on this server
}
-- how often each moment is worth a word
Talk.CHANCE = {
	start = 0.8, fight = 0.35, asleep = 0.7, lead = 0.9, fell = 0.5, horn = 0.9, big = 0.5, boss = 0.85, half = 0.4, left = 0.75, right = 0.75, back = 0.6, front = 0.6,
	behind = 0.6, low = 0.9, down = 0.85, up = 0.6, clear = 0.3, still = 0.5, way = 1, win = 1,
}

function Talk.bubble(model: any, line: string, seconds: number?): boolean
	local head = model and model:FindFirstChild("Head")
	if not head or head:FindFirstChild("Saying") then
		return false
	end
	local g = Instance.new("BillboardGui")
	g.Name = "Saying"
	g.Size, g.StudsOffset, g.SizeOffset = UDim2.fromOffset(220, 58), Vector3.new(0, 1.7, 0), Vector2.new(0, 0.5)
	g.MaxDistance, g.LightInfluence, g.AlwaysOnTop = 60, 0, false
	local t = Instance.new("TextLabel")
	t.Name, t.Text, t.Font, t.TextSize = "Line", line, Enum.Font.GothamMedium, 15
	t.BackgroundTransparency, t.TextWrapped, t.TextYAlignment = 1, true, Enum.TextYAlignment.Bottom
	t.TextColor3, t.TextStrokeTransparency, t.Size = Color3.fromRGB(238, 242, 250), 0.35, UDim2.fromScale(1, 1)
	t.Parent = g
	g.Parent = head
	task.delay(seconds or (1.9 + #line * 0.04), function()
		g:Destroy()
	end)
	return true
end
-- somebody's line for this moment, out of the words of who they are. nil: nothing left to say
function Talk.pick(set: any, who: { string }, now: number, said: { [string]: any }?): string?
	local pool = {}
	for _, key in who do
		for _, line in (set and set[key]) or {} do
			if not (said and said[line]) and now - (Talk.last[line] or -1e9) > Talk.AGAIN then
				-- (their own words twice as likely as anybody's)
				table.insert(pool, line)
				if key ~= "any" then
					table.insert(pool, line)
				end
			end
		end
	end
	return if #pool > 0 then pool[math.random(1, #pool)] else nil
end
function Talk.note(line: string, who: any, when: string, now: number)
	Talk.last[line] = now
	Talk.count += 1
	table.insert(Talk.log, { t = now, line = line, who = who, when = when })
	if #Talk.log > 60 then
		table.remove(Talk.log, 1)
	end
end
-- somebody's nature: the same every time you meet them
function Talk.nature(name: any): string
	local h = 5381
	local s = tostring(name)
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483647
	end
	return Lines.NATURES[h % #Lines.NATURES + 1]
end

function Talk.install(C: any): any
	local T: any = {}
	local function alive(r: any): boolean
		return r.model ~= nil and r.model.Parent ~= nil and r.hum.Health > 0
	end
	local function natureOf(r: any): string
		if not r.temper then
			r.temper = Talk.nature((r.ally and r.ally.name) or (r.model and r.model.Name) or "")
		end
		return r.temper
	end
	T.natureOf = natureOf
	local function book(st: any, now: number): any
		local t = st.talk
		if not t then
			t = { at = now + 2, n = 0, said = {} }
			st.talk = t
		end
		return t
	end
	-- the boss has the word, or a scene runs, or the story speaks
	local function hush(inst: any, now: number): boolean
		return now < (inst.wordsUntil or 0) or (inst.intro ~= nil and now < (inst.intro.untilT or 0) + 1)
	end
	T.hush = hush
	local DOWN = { down = true }
	local CALLED = { left = true, right = true, back = true, front = true, behind = true, low = true, boss = true, horn = true }
	function T.gate(st: any, r: any, when: string, now: number, urgent: boolean?): boolean
		local t = book(st, now)
		local inst = st.inst
		if not r or not alive(r) or (r.knocked and not DOWN[when]) or now < t.at or t.n >= Talk.MOST or hush(inst, now) then
			return false
		end
		-- (spread over the whole of it: a first one at the door, the last ones at the end)
		if not urgent then
			local far = (inst.at or 1) / math.max(1, #(inst.rooms or {}))
			if t.n >= 1 + math.floor((Talk.MOST - 1) * far + 0.2) then
				return false
			end
		end
		if math.random() > (Talk.CHANCE[when] or 0.5) * (if natureOf(r) == "quiet" and not urgent then 0.6 else 1) then
			t.at = math.max(t.at, now + (if urgent then 1.5 else 4))
			return false
		end
		local who = { "any", r.class or "fighter", natureOf(r) }
		if r.ally and r.ally.rel and (r.blade or 1) > 1.04 then
			table.insert(who, "close")
		end
		local line = Talk.pick(Lines.gate[when], who, now, t.said)
		if not line then
			return false
		end
		if string.find(line, "{first}", 1, true) then
			local life = inst.hostLife
			line = string.gsub(line, "{first}", tostring(life and life.first or "you"))
		end
		if not Talk.bubble(r.model, line) then
			return false
		end
		t.at, t.n, t.said[line] = now + Talk.GAP, t.n + 1, true
		Talk.note(line, r, when, now)
		if CALLED[when] and C.pose then
			C.pose(r, "call") -- (a hand beside the mouth)
		end
		return true
	end

	-- a player held out a hand: they say so, by name, whatever else is going on
	function T.thanks(r: any, name: string): boolean
		local now = os.clock()
		local line = Talk.pick(Lines.thanks, { "any", r.class or "fighter", natureOf(r) }, now)
		if not line then
			return false
		end
		line = string.gsub(line, "{who}", tostring(name))
		r.thanksAt = now
		if not Talk.bubble(r.model, line) then
			return false
		end
		Talk.note(line, r, "thanks", now)
		return true
	end

	local function someone(st: any, class: string?, at: Vector3?, reach: number?): any
		local best, bs = nil, math.huge
		for _, r in st.inst.allies or {} do
			local root = alive(r) and not r.knocked and r.model.PrimaryPart
			if root then
				local d = if at then (root.Position - at).Magnitude else math.random() * 30
				if d <= (reach or 60) then
					d -= if class and r.class == class then 1000 else 0
					if d < bs then
						best, bs = r, d
					end
				end
			end
		end
		return best
	end
	-- once a turn for the whole Gate: has anything happened that is worth a word
	function T.turn(st: any, now: number)
		local inst = st.inst
		local t = book(st, now)
		if not st.at or #(inst.allies or {}) == 0 then
			return
		end
		if inst.done then
			if not t.over then
				t.over = now + 1.6
			elseif now > t.over and t.over > 0 then
				t.over = -1
				t.at = math.min(t.at, now)
				T.gate(st, someone(st, nil, st.at), "win", now, true)
			end
			return
		end
		if not t.started and now - st.since > 2.4 then
			t.started = true
			T.gate(st, someone(st), "start", now)
		end
		-- they fell, or they are up again
		for _, r in inst.allies do
			if r.knocked and not t[r] then
				t[r] = "down"
				T.gate(st, r, "down", now, true)
			elseif not r.knocked and t[r] then
				t[r] = nil
				if now - (r.thanksAt or -99) > 5 then
					T.gate(st, r, "up", now, true)
				end
			end
		end
		local room = inst.rooms and inst.rooms[inst.at]
		local state = room and room.state
		if state ~= t.state or inst.at ~= t.room then
			if state == "active" then
				t.fight = { at = now + 1.4, boss = room.kind == "boss", till = now + 14 }
			elseif t.state == "active" then
				t.clear = now + 1.3
			end
			t.state, t.room = state, inst.at
		end
		if t.clear and now > t.clear then
			t.clear = nil
			T.gate(st, someone(st), "clear", now)
		end
		local f = t.fight
		if f and now > f.at then
			if f.boss then
				-- (it has the first word; theirs come when it is done, or not at all)
				if now > f.till then
					t.fight = nil
				elseif not hush(inst, now) then
					t.fight = nil
					T.gate(st, someone(st, if math.random() < 0.5 then "tanker" else nil), "boss", now, true)
				end
			else
				-- (a hall's pack, server/HunterLive/PackMind: it sleeps, or it has a leader. Each once a Gate)
				local g = room and room.formation
				g = if g and not g.plain then g else nil
				if g and not g.awake then
					local asleep = false
					for _, m in room.monsters or {} do
						asleep = asleep or (m.unaware == true and (m.act == "sleep" or m.act == "heap") and m.hum.Health > 0)
					end
					if asleep and not t.asleep and T.gate(st, someone(st, nil, st.at), "asleep", now, true) then
						t.asleep = true
					end
					f.at = now + 0.6 -- (and again when it has woken)
					return
				end
				local L = g and g.crowned and g.leader
				L = if L and L.lead and L.hum.Health > 0 and L.model.PrimaryPart and not t.lead then L else nil
				if L and now < t.at and now < f.till then
					return -- (somebody has just spoken: in a moment)
				end
				t.fight = nil
				if L then
					local r = someone(st, if math.random() < 0.5 then "tanker" else nil, st.at)
					if T.gate(st, r, "lead", now, true) then
						t.lead = true
						local at, here = L.model.PrimaryPart.Position, r.model.PrimaryPart.Position
						if C.face then
							C.face(r, here, at, now)
						end
						if C.pose then
							C.pose(r, "point")
							r.cool = math.max(r.cool or 0, now + 0.6) -- (its next blow waits: or nobody would see it point)
							r.showsTill = now + 0.6
						end
						return
					end
				end
				local big = false
				for _, m in room and room.monsters or {} do
					if (m.elite or m.mid) and m.hum.Health > 0 and not m.unaware then
						big = true
					end
				end
				T.gate(st, someone(st, if big or math.random() < 0.5 then "tanker" else nil), if big then "big" else "fight", now)
			end
		end
		if now < t.at then
			return
		end
		-- the ground under you, and what is behind you: worth the most
		local hum = st.hum
		if hum and hum.Health > 0 then
			local share = hum.Health / math.max(1, hum.MaxHealth)
			if share < 0.35 and now - (t.low or -99) > 40 then
				t.low = now
				if T.gate(st, someone(st, "healer", st.at, 50), "low", now, true) then
					return
				end
			end
			local g = room and room.formation
			if state == "active" and g and g.hornBy and now - (g.hornAt or -9) < 1 and not t.horn then
				t.horn = true
				T.gate(st, someone(st, nil, st.at, 50), "horn", now, true)
				return
			elseif state == "active" and g and g.fell and g.crowned and now - g.fell < 3 and not t.fell then
				t.fell = true
				T.gate(st, someone(st, nil, st.at, 50), "fell", now, true)
				return
			end
			if state == "active" and (t.calls or 0) < 2 and st.root then
				local away = C.dangerAt and C.dangerAt({ dungeon = inst.id }, st.at)
				if away then
					local look, right = st.root.CFrame.LookVector, st.root.CFrame.RightVector
					local f1, s1 = away:Dot(look), away:Dot(right)
					local word = if math.abs(s1) >= math.abs(f1) * 0.8 then (if s1 > 0 then "right" else "left") elseif f1 > 0 then "front" else "back"
					if T.gate(st, someone(st, nil, st.at, 45), word, now, true) then
						t.calls = (t.calls or 0) + 1
					end
					return
				end
				for _, m in room.monsters or {} do
					local mr = m.model.PrimaryPart
					if mr and m.hum.Health > 0 and m.model:GetAttribute("Charging") and (m.target == st.who or m.target == nil) then
						local off = mr.Position - st.at
						local flat = Vector3.new(off.X, 0, off.Z)
						if flat.Magnitude < 13 and flat.Magnitude > 1 and flat.Unit:Dot(st.root.CFrame.LookVector) < -0.45 then
							if T.gate(st, someone(st, nil, st.at, 45), "behind", now, true) then
								t.calls = (t.calls or 0) + 1
							end
							return
						end
					end
				end
			end
		end
		local boss = inst.boss
		if boss and boss.m and not boss.mid and not t.half then
			local h = boss.m.hum.Health / math.max(1, boss.m.hum.MaxHealth)
			if h < 0.5 and h > 0 then
				t.half = true
				T.gate(st, someone(st), "half", now)
			end
		end
	end
	return T
end

return Talk
