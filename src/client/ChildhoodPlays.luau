--[[
	WHAT HAPPENS IN THE STREET (BitLeveling; docs/EARLY_MID.md part 1): the three walked moments of a childhood,
	written with client/Childhood's toolkit. The streets, the people and their words are plain data
	(Games/BitLeveling/ChildhoodPlays); this is the order things happen in.

		Plays.ready(X)      before the picture comes up: everybody in their place
		Plays.siren(X)      eight: the way home, the siren, who you go back for, and who comes for you
		X.decided(n, how)   the ending is known; from there on only the film is left
]]

local Plays = {}

local V = Vector3.new
local rad, clamp, min, max = math.rad, math.clamp, math.min, math.max
local WHITE = Color3.new(1, 1, 1)

local ChildBody = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("ChildBody")) :: any

-- (the data's colors are { red, green, blue })
local function toned(c: any, none: Color3): Color3
	return if typeof(c) == "Color3" then c elseif type(c) == "table" then Color3.fromRGB(c[1], c[2], c[3]) else none
end

-- ── who is there ────────────────────────────────────────────────────────────
local function cast(X: any)
	X.who = {}
	for key, spec in X.play.people do
		local p = X.walk.people[key] or {}
		-- (a child of this street is your size, near enough; their own age says so when it is known)
		local child = spec.child or not (spec.scale or spec.role == "kin")
		local size = spec.scale or (if spec.role == "kin" then 1 else clamp(ChildBody.sizeOf(p.age or X.walk.age), X.size - 0.05, X.size + 0.04))
		X.who[key] = X.person({ name = p.name, appearance = p.appearance, scale = size, head = if child then ChildBody.headOf(if spec.child then 4 else X.walk.age) else nil, slow = spec.slow, x = 60, s = -20 })
	end
	X.names = {}
	for key, p in X.walk.people do
		X.names[key] = p.name
		if p.role then
			X.names[p.role] = p.name
		end
	end
end
-- a line of the play, with their names in it
local function words(X: any, key: string, i: number?): string?
	local w = X.play.words and X.play.words[key]
	if type(w) == "table" then
		w = w[i or 1]
	end
	-- (in a line of capitals the names are too)
	local loud = w ~= nil and not string.find(string.gsub(w, "{%w+}", ""), "%l")
	return w and (string.gsub(w, "{(%w+)}", function(k)
		local name = X.names[k] or (if k == "hunter" then X.Data.HUNTERS[X.play.hunter].short else nil)
		return if name and loud then string.upper(name) else name
	end))
end
local function put(w: any, x: number, s: number, turn: number?, y: number?)
	w.x, w.s, w.y, w.route = x, s, y, nil
	w.yaw = rad(turn or 0)
	w.toYaw = w.yaw
	w:put()
end
-- a pace that keeps somebody near you: `ahead` studs further down the street than you, never far off
local function beside(X: any, pace: number, ahead: number): any
	return function(w: any): number
		local _, s = X.me()
		return clamp(pace + (s + ahead - w.s) * 0.7, pace * 0.35, pace * 1.45)
	end
end

function Plays.ready(X: any)
	cast(X)
	Plays[X.walk.moment .. "Ready"](X)
end

-- ── eight: the siren ────────────────────────────────────────────────────────
local TOWN = { "office", "runner", "shopkeeper", "student", "salaryman" }
function Plays.sirenReady(X: any)
	local play, W = X.play, X.who
	local calm = play.spots.calm
	local pal = if play.people.with then W.with else W.a
	X.pal = pal
	local x = play.start[1]
	put(pal, x - 4, play.start[2] + 7, 0)
	pal.pose = "back"
	if pal ~= W.a then
		put(W.a, play.spots.a[1], play.spots.a[2], 150, play.spots.a[3])
	end
	put(W.b, play.spots.b[1], play.spots.b[2], 160, play.spots.b[3])
	-- people of the street, on their way somewhere
	X.town = {}
	for i = 1, if X.touch then 3 else 5 do
		local w = X.person({ name = "", preset = TOWN[(i + play.v) % #TOWN + 1], scale = 0.96 + (i % 3) * 0.03, x = (if i % 2 == 0 then 1 else -1) * (15 + i % 2), s = 20 + i * 17, turn = if i % 3 == 0 then 180 else 0, pose = if i % 2 == 0 then "ease" else "relax" })
		table.insert(X.town, w)
	end
	X.town[1]:go({ { -15, 70 } }, 4)
	if X.town[4] then
		X.town[4]:go({ { 15, 40 } }, 3.5)
	end
	local gate = play.gate
	X.gateAt = X.world(gate[1], gate[2], 15)
	-- (its flat side down the side street, to the road)
	X.gateCf = CFrame.lookAt(X.gateAt, X.world(0, gate[2], 15))
	local _ = calm
end

-- (something stands across the whole road: everybody goes round it, the same way you do)
local function round(X: any, from: number, road: { any })
	for _, p in X.play.lane or {} do
		if p[2] > from then
			table.insert(road, p)
		end
	end
end
local function brave(X: any, w: any, stop: number, pace: any, after: any?)
	-- down the street and in at the shelter's door
	local L = X.play.street.length
	local x = clamp(w.x, -9, 9)
	local road = { { x, w.s + 5 } }
	round(X, w.s + 5, road)
	for _, p in { { x * 0.8, L - 26 }, { stop, L - 4 }, { stop, L + 9 } } do
		table.insert(road, p)
	end
	w:go(road, pace, function(me)
		me.pose = "huddle"
		me:turn(0, L - 40)
		if after then
			after(me)
		end
	end)
end

function Plays.siren(X: any)
	local play, W, pal = X.play, X.who, X.pal
	local L = play.street.length
	local calm, spots = play.spots.calm, play.spots
	local T = X.T
	-- 1. the way home
	X.pace(15)
	X.music("childhood", 60)
	X.goal(words(X, "walk"))
	pal:go({ { calm[1] * 0.4, calm[2] - 12 }, { calm[1], calm[2] } }, 11, function(w)
		w:turn(calm[1] * 2, calm[2])
		w.pose = "wonder"
	end)
	X.point("pal", function()
		return pal:head() + V(0, 0.6, 0)
	end, pal.name)
	X.target = function()
		return calm[1] * 0.7, calm[2] - 4
	end
	X.sleep(1.1)
	pal:say(words(X, "calm", 1))
	X.till(function()
		return X.far(calm[1], calm[2]) < 11
	end, 16)
	X.point("pal", nil)
	pal:turn(X.me())
	pal.pose = "point"
	pal:say(words(X, "calm", 2))
	X.sleep(2.3)
	-- 2. the siren
	X.music("streetBreak", 80)
	local siren = X.loop("city.siren", X.world(0, L - 20, 24), { volume = 1.3, range = 900 })
	X.goal(nil)
	X.sky(play.siren, 1.6)
	X.shake(1.4)
	local gate: any = nil
	pcall(function()
		X.GateVfx.autoStep()
		gate = X.GateVfx.new(X.folder, X.gateCf, 14, { rank = 4 })
		X.gates = { gate }
		gate:open(1.6)
	end)
	X.sound("gate", "open", X.gateAt, { volume = 1.4, range = 900 })
	local side = if play.gate[1] > 0 then 1 else -1
	local beast = nil
	pcall(function()
		beast = X.Actors.monster(X.folder, play.beast[1], { scale = play.beast[2] })
	end)
	X.film(function()
		local gs = play.gate[2]
		pal.pose = "flinch"
		pal:turn(side * 40, gs)
		-- (up over the road, and down the side street to where the light is)
		X.shot({ from = { -side * 15, gs - 26, 9 }, to = { -side * 13, gs - 8, 11 }, at = { side * 60, gs, 9 }, atTo = { side * 120, gs, 14 }, seconds = 2.1, fov = 58, fovTo = 44 })
		for i, w in X.town do
			brave(X, w, -6 + i * 2.4, 16 + i)
		end
		X.sleep(1.1)
		if beast then
			beast:place(CFrame.lookAt(X.world(side * (math.abs(play.gate[1]) - 8), gs, 0), X.world(0, gs, 0)))
			beast:walk(X.world(side * 84, gs + 3, 0), 2.4)
			table.insert(X.each, { step = function(dt)
				if beast.dead then
					return false
				end
				beast:step(dt)
				return true
			end })
			X.sound("monsterOf", beast.model, "roar", { volume = 1.6 })
		end
		X.sound("city", "panic", X.world(0, gs, 4), { volume = 1 })
		X.sleep(1.4)
	end)
	X.unfilm()
	if beast then
		X.after(1.2, function()
			beast:place(CFrame.new(X.world(0, -120, -60)))
		end)
	end
	-- 3. run
	X.pace(20)
	X.goal(words(X, "run"), 40)
	pal:say(words(X, "siren"))
	local deep = 0
	for _, p in { spots.a, spots.b } do
		deep = max(deep, p[2])
	end
	local turnBack = min(deep + 9, L - 22)
	local green = function()
		return X.world(0, L + 1, 11)
	end
	X.point("door", green, "SHELTER", T.green)
	-- (where the way on isn't plain to see, an arrow stands on it until you're over)
	local way = play.way
	if way then
		X.point("way", function()
			return X.world(way[1], way[2], (way[3] or 4) + 3)
		end, "THIS WAY", T.gold)
	end
	X.target = function()
		local x, s = X.me()
		if way and s < way[2] + 4 then
			return way[1], (if math.abs(x - way[1]) > 3 then way[2] - 9 else way[2] + 6)
		end
		return 0, turnBack + 3
	end
	local mate = pal == W.a
	local px = -5
	if mate then
		-- (with you until the place it happens; there they stay)
		local road = { { px, calm[2] + 12 } }
		round(X, calm[2] + 12, road)
		table.insert(road, { px, spots.a[2] - 14 })
		table.insert(road, { spots.a[1], spots.a[2], spots.a[3] })
		pal:go(road, beside(X, 20, 5), function(w)
			w.caught = true
			w.pose = "flinch"
			w:turn(0, -40)
		end)
	else
		brave(X, pal, -4, beside(X, 20, 5))
	end
	-- (what they shout on the way: once each, as you come to it)
	local cues = { { play.hops[1][1] - 12, "jump" }, { play.hops[2][1] - 14, "under" } }
	X.till(function()
		local _, s = X.me()
		if way and s > way[2] + 3 then
			X.point("way", nil)
			way = nil
		end
		if cues[1] and s > cues[1][1] then
			local text = words(X, table.remove(cues, 1)[2])
			if text then
				(if math.abs(pal.s - s) < 40 then pal else W.a):say(text)
			end
		end
		return s > turnBack
	end, 40)
	local _, atS = X.me()
	-- 4. who do you go back for?
	local helped, how = nil, "quick"
	if atS > turnBack then
		if W.a.route or not W.a.caught and mate then
			put(W.a, spots.a[1], spots.a[2], 20, spots.a[3])
			W.a.pose = "flinch"
		end
		local clock = X.clock
		X.goal(nil)
		X.film(function()
			local function look(w: any, at: any, line: string?)
				local y = at[3] or X.ground(at[1])
				local cx = if at[1] < 0 then 1 else -1
				X.shot({ from = { at[1] + cx * 11, at[2] + 12, y + 5.5 }, to = { at[1] + cx * 8.5, at[2] + 9, y + 4.6 }, at = { at[1], at[2], y + 3 * w.scale }, seconds = 1.7, fov = 46 })
				w:turn(at[1] + cx * 8, at[2] + 9)
				if line then
					w:say(line, 1.7)
				end
				X.sleep(1.65)
			end
			W.a.pose, W.b.pose = "flinch", if play.people.b.child then "huddle" else "bend"
			look(W.a, spots.a, words(X, "stuckA"))
			look(W.b, spots.b, words(X, "stuckB"))
		end)
		X.unfilm(180)
		local _ = clock
		X.goal("WHO DO YOU GO BACK FOR?", 20)
		X.point("a", function()
			return W.a:head() + V(0, 0.6, 0)
		end, W.a.name, T.gold)
		X.point("b", function()
			return W.b:head() + V(0, 0.6, 0)
		end, W.b.name, T.gold)
		X.target = function()
			local want = X.choose or "a"
			if want == "door" then
				return 0, L + 8
			end
			return spots[want][1], spots[want][2], spots[want][3]
		end
		X.choice = true
		local near, at = nil, 0
		X.till(function()
			local x, s = X.me()
			if s > L + 1 then
				return true
			end
			local now = nil
			for _, key in { "a", "b" } do
				if X.far(spots[key][1], spots[key][2]) < 6.5 then
					now = key
				end
			end
			if now ~= near then
				near, at = now, X.t
				X.only = now
				X.press(nil)
				if now then
					-- (three good pulls, or one hand to take)
					local pulls = play.words.pulls or 3
					X.say("me", words(X, if now == "a" then "pullA" else "pullB"), 1.6)
					X.goal(words(X, if X.touch then "pullTap" else "pullKey"), X.left())
					X.press(words(X, "pull") or "PULL", function()
						pulls -= 1
						at = X.t
						X.shake(0.5)
						if pulls <= 0 then
							helped = now
						else
							X.sfx("whoosh")
							W[now].pose = if pulls % 2 == 0 then "brace" else "bend"
						end
					end)
				else
					X.goal(words(X, "run"), X.left())
				end
			end
			if near and X.t - at > X.HANDS then
				helped = near -- (whoever stands there and doesn't find the button: it goes all the same)
			end
			if helped then
				return true
			end
			return X.left() <= 0
		end, 40)
		X.press(nil)
		X.only = nil
		X.choice = false
		local other = if helped == "a" then "b" else "a"
		if helped then
			local w, o = W[helped], W[other]
			X.point("a", nil)
			X.point("b", nil)
			X.sfx("confirm")
			w:say(words(X, if helped == "a" then "freeA" else "freeB"))
			w.caught = nil
			-- (the other one gets out alone: nobody is left out here)
			brave(X, o, if other == "a" then -5 else 5, if o.slow then 13 else 19)
			X.after(1.6, function()
				o:say(words(X, "alone") or "I'm out! Go!")
			end)
			brave(X, w, 4, beside(X, if w.slow then 15 else 19, 2))
			X.goal(words(X, "back"), max(14, X.left()))
			X.target = function()
				return 0, L + 8
			end
			X.till(function()
				local _, s = X.me()
				return s > L + 3 or X.left() <= 0
			end, 30)
			how = if X.left() > 4 then "quick" else "late"
			-- (the server has to have seen you at the door too)
			X.decided(if helped == "a" then 1 else 2, how)
		else
			for _, key in { "a", "b" } do
				X.point(key, nil)
				brave(X, W[key], if key == "a" then -5 else 5, 20)
			end
			X.decided(3, if X.left() > 0 then "quick" else "late")
		end
	else
		-- (never got that far: the grown-ups carry you in)
		for _, key in { "a", "b" } do
			brave(X, W[key], if key == "a" then -5 else 5, 22)
		end
		X.decided(3, "late")
	end
	X.point("door", nil)
	X.goal(nil)
	X.target = nil
	X.n = if helped == "a" then 1 elseif helped == "b" then 2 else 3
	X.quiet(siren, 4)
	Plays.rescue(X, beast, helped)
end

-- the last seconds: it lands in the road, and somebody lands in front of it
function Plays.rescue(X: any, beast: any, helped: string?)
	local play, W = X.play, X.who
	local L = play.street.length
	local H = table.clone(X.Data.HUNTERS[play.hunter])
	H.color = toned(H.color, WHITE)
	X.fade(1, 0.25)
	X.sleep(0.4) -- (the server looks where you are six times a second: it has seen you at the door)
	X.film(function()
		-- everybody where they'd be: in the mouth of the shelter, looking out
		local me = X.double(1.6, L + 2.6)
		local first = if helped then W[helped] else W.a
		local second = if first == W.a then W.b else W.a
		if me then
			me.yaw, me.toYaw, me.pose = math.pi, math.pi, "brace"
		end
		put(first, -2.4, L + 3.6, 180)
		put(second, 5.4, L + 6.4, 180)
		first.pose, second.pose = "huddle", "huddle"
		if X.pal ~= first and X.pal ~= second then
			put(X.pal, -5.4, L + 6, 180)
			X.pal.pose = "huddle"
		end
		for i, w in X.town do
			put(w, -7 + i * 2.9, L + 11 + i % 2 * 2, 180)
			w.pose = if i % 2 == 0 then "huddle" else "lean"
		end
		for _, w in { me or first, first, second } do
			pcall(function()
				w.a:mood("afraid")
			end)
		end
		local hunter = X.person({ name = H.short, preset = H.preset, look = H.look, weapon = { base = H.weapon, stars = 2 }, rank = 5, class = H.class, x = 0, s = L - 60, scale = 1.08, hops = false })
		hunter.a:hide()
		-- 1. over your shoulders: the empty road, and then it isn't empty
		X.shot({ from = { 5.4, L + 10.5, 5.6 }, to = { 4.6, L + 9.4, 5 }, at = { -1, L - 30, 5 }, seconds = 2.6, fov = 54 })
		X.fade(0, 0.3)
		X.sleep(0.55)
		local down = X.world(0, L - 36, 0)
		if beast then
			local from = X.world(play.fromRoof[1], L - 52, 30)
			local fall, t = 0.42, 0
			beast:place(CFrame.lookAt(from, V(X.world(0, L, 30).X, from.Y, X.world(0, L, 30).Z)))
			while t < fall do
				t += task.wait()
				local k = min(1, t / fall)
				local p = from:Lerp(down, k) + V(0, math.sin(k * math.pi) * 5, 0)
				beast:place(CFrame.lookAt(p, V(X.world(0, L, 0).X, p.Y, X.world(0, L, 0).Z)))
				X.sleep(0)
			end
			X.fx("dust", down, 5, 26)
			X.fx("debris", down, 14, Color3.fromRGB(120, 116, 112), 12, 1.4) -- art: bits of the road
			X.fx("shockRing", down + V(0, 0.4, 0), Color3.fromRGB(190, 186, 180), 16, { dur = 0.5 }) -- art: dust
			X.sound("play", "air.pound", down, { volume = 1.6 })
			X.shake(2.4)
			X.sleep(0.3)
			X.sound("monsterOf", beast.model, "roar", { volume = 1.8 })
			X.shake(1.6)
		end
		X.sleep(0.75)
		-- 2. your faces
		X.shot({ from = { 0.6, L - 6.5, 2.9 }, to = { 0.5, L - 4.8, 3 }, at = { -0.2, L + 4, 3.1 }, seconds = 1.2, fov = 48 })
		if me then
			me.pose = if helped then "brace" else "flinch"
		end
		X.sleep(1)
		-- 3. it comes
		X.shot({ from = { 15, L - 22, 3.4 }, to = { 14, L - 12, 3.8 }, at = { 0, L - 30, 5 }, atTo = { 0, L - 12, 4.4 }, seconds = 0.85, fov = 58 })
		if beast then
			beast:walk(X.world(0, L - 17, 0), 0.8, { run = true, ease = "in" })
		end
		X.sleep(0.74)
		-- 4. and somebody is there
		hunter.a:show()
		put(hunter, 0, L - 9.5, 180)
		hunter.a:snap("land")
		hunter.pose = "land"
		X.fx("shockRing", X.world(0, L - 9.5, 0.4), H.color, 13, { dur = 0.45 })
		X.fx("dust", X.world(0, L - 9.5, 0), 3, 14)
		X.sound("play", "air.pound", X.world(0, L - 9.5, 2), { volume = 1.3 })
		X.shake(1.2)
		X.shot({ from = { 12.5, L - 4.5, 4.4 }, to = { 13.5, L - 5.5, 5 }, at = { -1, L - 13, 4.6 }, seconds = 1.7, fov = 52 })
		X.sleep(0.5)
		hunter.pose = function()
			local ok, p = pcall((require(script.Parent:FindFirstChild("PlayerAnim") :: any) :: any).blowPose, hunter.a.family, 1, if X.struck then "to" else "from")
			return if ok then p else hunter.a.now
		end
		X.sleep(0.16)
		X.struck = true
		local mid = X.world(0, L - 14, 4.4)
		local cut = CFrame.lookAt(mid, X.world(0, L - 30, 4.4)) * CFrame.Angles(0, 0, rad(-24))
		X.fx("slashArc", cut, { radius = 9, span = 210, width = 3, color = H.color, core = WHITE, dur = 0.42, sweep = 0.06 })
		X.fx("slashArc", cut * CFrame.new(0, 0, -3), { radius = 12, span = 170, width = 1.6, color = H.color, core = WHITE, dur = 0.5, sweep = 0.08 })
		X.sound("weapon", hunter.a.family, "swing", mid, { volume = 1.5 })
		X.sound("play", "ab.hit.heavy", mid, { volume = 1.4 })
		X.shake(2)
		if beast then
			beast:walk(X.world(-2, L - 40, 0), 0.5, { ease = "out" })
			X.sleep(0.34)
			-- (it goes the way all of them go: into light)
			pcall(function()
				X.GateVfx.flash(X.folder, X.world(-2, L - 36, 5), H.color, 16, 0.5)
			end)
			X.fx("shockRing", X.world(-2, L - 38, 0.4), H.color, 18, { dur = 0.6 })
			beast:hide()
		end
		if X.gates and X.gates[1] then
			X.gates[1]:close(1.5)
		end
		X.music(nil)
		if X.Music then
			pcall(X.Music.sting, "winSmall")
		end
		X.sky(play.sky, 3)
		X.sleep(0.75)
		-- 5. they turn round, and look down at you
		hunter.pose = "proud"
		put(hunter, 0.4, L - 7, 150)
		hunter:turn(1.6, L + 3)
		X.shot({ from = { 4.2, L + 6.6, 3.9 }, to = { 3.6, L + 5.8, 3.7 }, at = { 0.4, L - 7, 4.6 }, seconds = 3.6, fov = 46 })
		X.sleep(0.4)
		hunter:say(words(X, "says", X.n) or H.says, 3.1)
		if me then
			me.pose = "wonder"
		end
		X.sleep(3)
		-- 6. the shutter comes down between you
		hunter:turn(0, L - 60)
		X.shot({ from = { -0.6, L + 9.6, 5 }, at = { 0.4, L - 6, 4.2 }, seconds = 2, fov = 54 })
		local roll = X.place:FindFirstChild("ShutterRoll", true)
		if roll then
			local copy = roll:Clone()
			copy.Name = "ShutterDown"
			copy.CanCollide = false
			copy.Parent = X.folder
			local tall, top = 0.4, roll.CFrame * CFrame.new(0, -roll.Size.Y / 2, 0)
			X.sound("city", "door", roll.CFrame.Position, { volume = 1.3 })
			table.insert(X.each, { step = function(dt)
				tall = min(9.4, tall + dt * 8)
				copy.Size = V(roll.Size.X, tall, max(0.4, roll.Size.Z * 0.5))
				copy.CFrame = top * CFrame.new(0, -tall / 2, 0)
				return tall < 9.4
			end })
		end
		X.sleep(1.3)
	end)
end

-- ── five: a game in your own street ─────────────────────────────────────────
local LAVA = Color3.fromRGB(255, 120, 40) -- art: what they see
function Plays.streetReady(X: any)
	local play, W = X.play, X.who
	local spots = play.spots
	X.pal = W.a
	put(W.a, spots.first[1], spots.first[2], 180, spots.first[3])
	W.a.pose = if play.game == "lava" then "wave" else "ease"
	put(W.b, spots.b[1], spots.b[2], -90, spots.b[3])
	if play.game ~= "lava" then
		W.b.a:hide()
	else
		put(W.b, 60, -20)
	end
	if play.game == "ball" then
		local ball = Instance.new("Part")
		ball.Name, ball.Shape, ball.Size = "Ball", Enum.PartType.Ball, V(2.4, 2.4, 2.4)
		ball.Color, ball.Material = Color3.fromRGB(226, 74, 60), Enum.Material.SmoothPlastic -- art: a red ball
		ball.Anchored, ball.CanCollide, ball.CanQuery, ball.CanTouch = true, false, false, false
		local band = Instance.new("Part")
		band.Name, band.Shape, band.Size = "Band", Enum.PartType.Cylinder, V(0.7, 2.44, 2.44)
		band.Color, band.Material = Color3.fromRGB(250, 240, 220), Enum.Material.SmoothPlastic -- art: its band
		band.Anchored, band.CanCollide, band.CanQuery, band.CanTouch = true, false, false, false
		X.ball = { p = ball, band = band, x = spots.first[1] - 2, s = spots.first[2] - 6, y = 1.2, roll = 0 }
		band.Parent, ball.Parent = ball, X.folder
		Plays.ballAt(X, X.ball.x, X.ball.s, 1.2)
	end
end
function Plays.ballAt(X: any, x: number, s: number, y: number)
	local b = X.ball
	b.roll += math.sqrt((x - b.x) ^ 2 + (s - b.s) ^ 2) / 1.2
	local way = math.atan2(-(x - b.x), s - b.s)
	b.x, b.s, b.y = x, s, y
	b.p.CFrame = X.cf(x, s, y) * CFrame.Angles(0, way, 0) * CFrame.Angles(-b.roll, 0.4, 0.5)
	b.band.CFrame = b.p.CFrame
end
-- it flies: from where it is to there, so high, in so many seconds. A shadow would be Roblox's own
function Plays.ballTo(X: any, x: number, s: number, y: number, high: number, seconds: number, after: any?)
	local b = X.ball
	local x0, s0, y0, t = b.x, b.s, b.y, 0
	b.flying = true
	table.insert(X.each, { step = function(dt)
		t = min(seconds, t + dt)
		local k = t / seconds
		Plays.ballAt(X, x0 + (x - x0) * k, s0 + (s - s0) * k, y0 + (y - y0) * k + math.sin(k * math.pi) * high)
		if t >= seconds then
			b.flying = false
			X.sound("play", "air.pound", b.p.CFrame.Position, { volume = 0.3, pitch = 2 })
			if after then
				after()
			end
			return false
		end
		return true
	end })
end

-- how a street game ends: somebody calls, and there are two places to go
local function choose(X: any, a: any, b: any, seconds: number): string?
	local spots, W = X.play.spots, X.who
	X.goal(words(X, "ask"), seconds)
	X.point("a", a.at, words(X, "stay"), X.T.gold)
	X.point("b", b.at, words(X, "home"), X.T.green)
	X.choice = true
	X.target = function()
		local want = X.choose or "a"
		local p = if want == "a" then spots.a else (b.go or spots.b)
		return p[1], p[2], p[3]
	end
	local picked: string? = nil
	X.till(function()
		local _, _, y = X.me()
		if X.far(spots.a[1], spots.a[2]) < (a.r or 6) and math.abs(y - (spots.a[3] or 0)) < 5 then
			picked = "a"
		elseif X.far((b.go or spots.b)[1], (b.go or spots.b)[2]) < (b.r or 6) and math.abs(y - (spots.b[3] or 0)) < 6 then
			picked = "b"
		end
		return picked ~= nil or X.left() <= 0
	end, seconds + 2)
	X.choice = false
	X.point("a", nil)
	X.point("b", nil)
	X.target = nil
	local _ = W
	if picked then
		X.sfx("confirm")
	end
	return picked
end

local GAME: { [string]: (any) -> () } = {}
function GAME.tag(X: any)
	local play, W, spots = X.play, X.who, X.play.spots
	local pal = W.a
	local route = play.route
	local at = 0
	local function flee()
		-- (the spot furthest from you that isn't through you)
		local mx, ms = X.me()
		local best, most = nil, -1
		for i, p in route do
			if i ~= at then
				local far = math.sqrt((p[1] - mx) ^ 2 + (p[2] - ms) ^ 2) - 0.45 * math.sqrt((p[1] - pal.x) ^ 2 + (p[2] - pal.s) ^ 2)
				if far > most then
					best, most = i, far
				end
			end
		end
		at = best or 1
		pal:go({ route[at] }, function()
			local d, t = X.far(pal.x, pal.s), X.t - X.since
			-- (off like a shot; then never quite as quick as you are, and tired in the end: it can always be won.
			-- Far ahead they wait, and jump up and down)
			return if t < 1.5 then 23 elseif d > 26 then 5 else max(9.5, 15.2 - t * 0.35)
		end, flee)
	end
	local n = 0
	X.goal(words(X, "play") .. "   0/3")
	X.point("pal", function()
		return pal:head() + V(0, 0.6, 0)
	end, nil, X.T.gold)
	X.target = function()
		return pal.x, pal.s
	end
	X.since = X.t
	flee()
	local teased = X.t
	while n < 3 do
		X.till(function()
			if X.t - teased > 6 then
				teased = X.t
				pal:say(words(X, "tease", math.random(1, 3)), 1.6)
			end
			return X.t - X.since > 1.5 and X.far(pal.x, pal.s) < 4.2
		end, 25)
		n += 1
		X.sfx("confirm")
		X.fx("shockRing", X.world(pal.x, pal.s, 0.5), X.T.gold, 5, { dur = 0.4 })
		X.goal(words(X, "play") .. string.format("   %d/3", n))
		pal:stop(if n == 3 then "bend" else "flinch")
		pal:say(words(X, "caught", n), 1.7)
		X.sleep(if n == 3 then 1.2 else 0.55)
		pal.pose = "ease"
		if n < 3 then
			X.since, teased = X.t, X.t
			flee()
		end
	end
	X.point("pal", nil)
	-- and the other way round: now they're after you (it can be got through; and it's as good when it isn't)
	pal:say(words(X, "swap", 1), 1.8)
	local mx0, ms0 = X.me()
	pal:turn(mx0, ms0)
	X.goal(words(X, "run"), 12)
	X.target = function()
		-- (for somebody who only looks on: the spot furthest from them, on this side of them)
		local mx, ms = X.me()
		local best, most = route[1], -math.huge
		for _, p in route do
			local far = math.sqrt((p[1] - pal.x) ^ 2 + (p[2] - pal.s) ^ 2) - 0.4 * math.sqrt((p[1] - mx) ^ 2 + (p[2] - ms) ^ 2)
			if far > most then
				best, most = p, far
			end
		end
		return best[1], best[2]
	end
	X.sleep(1.4)
	pal.pose = "ease"
	-- (where they are, when they're behind you: an arrow at the edge)
	X.point("pal", function()
		return pal:head() + V(0, 0.6, 0)
	end, pal.name, X.T.gold)
	local got, from, aim = false, X.t, 0
	X.till(function()
		if X.t > aim then
			aim = X.t + 0.4
			local mx, ms = X.me()
			pal:go({ { mx, ms } }, function()
				-- (a little slower than you are, and slower still when they're nearly there)
				return if X.far(pal.x, pal.s) < 7 then 12.5 else 14.5
			end)
		end
		if X.t - teased > 5 then
			teased = X.t
			pal:say(words(X, "swap", 2), 1.5)
		end
		got = X.t - from > 1 and X.far(pal.x, pal.s) < 3
		return got or X.left() <= 0
	end, 14)
	X.target = nil
	X.point("pal", nil)
	pal:stop("bend")
	X.sfx("confirm")
	X.fx("shockRing", X.world(pal.x, pal.s, 0.5), X.T.gold, 5, { dur = 0.4 })
	pal:say(words(X, "swap", if got then 3 else 4), 1.8)
	X.goal(nil)
	X.sleep(1.5)
	pal.pose = "ease"
	pal:go({ { spots.a[1], spots.a[2] } }, 9)
end
function GAME.ball(X: any)
	local play, W, spots = X.play, X.who, X.play.spots
	local pal, ball = W.a, X.ball
	local top = spots.top
	local places = { { 4, 44 }, { -5, 34 }, { 7, 28 }, { -8, 50 }, { top[1], top[2], top[3] } }
	local n, all = 0, #places
	X.goal(words(X, "play") .. string.format("   0/%d", all))
	X.point("ball", function()
		return ball.p.CFrame.Position + V(0, 2, 0)
	end, nil, X.T.gold)
	X.target = function()
		return ball.x, ball.s, if ball.y > 3 then ball.y - 1.2 else nil
	end
	while n < all do
		X.till(function()
			return not ball.flying and X.far(ball.x, ball.s) < 3.4
		end, 25)
		n += 1
		local to = places[n]
		X.fx("dust", X.world(ball.x, ball.s, 0), 1, 5)
		X.sound("play", "air.pound", ball.p.CFrame.Position, { volume = 0.5, pitch = 1.6 })
		X.goal(words(X, "play") .. string.format("   %d/%d", n, all))
		if n < all then
			-- (to them, and back to you)
			Plays.ballTo(X, pal.x + 1, pal.s - 2, 1.2, 5, 0.75, function()
				local line = ({ words(X, "caught", 1), false, words(X, "tease", 1), words(X, "caught", 2) } :: any)[n]
				if line then
					pal:say(line, 1.5)
				end
				Plays.ballTo(X, to[1], to[2], 1.2, 4, 0.8)
			end)
			pal:turn(X.me())
			X.sleep(1.5)
			pal:go({ { -to[1] * 0.6, to[2] + 13 } }, 11, function(w)
				w:turn(X.me())
				w.pose = "ease"
			end)
		else
			Plays.ballTo(X, to[1], to[2], top[3] + 1.2, 12, 1.5)
			X.sleep(0.8)
			pal:say(words(X, "caught", 3), 1.4)
			pal.pose = "wonder"
			X.sleep(1)
		end
	end
	pal:say(words(X, "up"), 2)
	X.goal(words(X, "climb"))
	pal:go({ { spots.a[1], spots.a[2] } }, 10, function(w)
		w:turn(top[1], top[2])
		w.pose = "point"
	end)
	local way, i = play.street.things, 1
	local list = {}
	for _, t in way do
		if t[1] == "steps" then
			list = t.list
		end
	end
	X.target = function()
		-- (a box at a time)
		local _, _, y = X.me()
		while list[i + 1] and y > list[i][3] - 0.7 and X.far(list[i][1], list[i][2]) < 4 do
			i += 1
		end
		return list[i][1], list[i][2], list[i][3]
	end
	X.climbing = true
	X.till(function()
		local _, _, y = X.me()
		return X.far(ball.x, ball.s) < 4 and y > top[3] - 1.5
	end, 45)
	X.climbing = false
	X.point("ball", nil)
	X.target = nil
	X.sfx("confirm")
	X.say("me", words(X, "got") or "Got it!", 1.4)
	-- (under your arm from now on)
	table.insert(X.each, { step = function()
		if ball.gone then
			return false
		end
		local r = X.root()
		if r and not r.Anchored then
			local p = X.at:ToObjectSpace(r.CFrame * CFrame.new(1.5 * X.size, 0.1, -0.9 * X.size))
			ball.x, ball.s = p.X, -p.Z
			ball.p.CFrame = r.CFrame * CFrame.new(1.5 * X.size, 0.1, -0.9 * X.size)
			ball.band.CFrame = ball.p.CFrame
		end
		return true
	end })
end
function GAME.lava(X: any)
	local play, W, spots = X.play, X.who, X.play.spots
	local pal = W.a
	local list = {}
	for _, t in play.street.things do
		if t[1] == "steps" then
			list = t.list
		end
	end
	-- THE FLOOR: what the two of them see. Only here, only now, only on this screen
	local was = {}
	for _, d in X.place:GetDescendants() do
		if d:IsA("BasePart") and (d.Name == "Asphalt" or d.Name == "Pavement" or d.Name == "Lane") then
			table.insert(was, { d, d.Color, d.Material, d.Transparency })
		end
	end
	local function floor(on: boolean)
		for _, w in was do
			w[1].Color = if on then (if w[1].Name == "Pavement" then LAVA:Lerp(Color3.new(0.5, 0.05, 0), 0.4) else LAVA) else w[2] -- art: the kerbs are darker
			w[1].Material = if on then Enum.Material.CrackedLava else w[3]
			w[1].Transparency = if on and w[1].Name == "Lane" then 1 else w[4]
		end
	end
	X.floor = floor
	floor(true)
	X.sfx("whoosh")
	X.shake(0.6)
	local lamps = {}
	for i = 1, 7 do
		local a = Instance.new("Part")
		a.Name, a.Size, a.Transparency, a.Anchored, a.CanCollide, a.CanQuery = "Glow", V(1, 1, 1), 1, true, false, false
		a.CFrame = X.cf(if i % 2 == 0 then 8 else -8, i * 19, 1.5)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = LAVA, 30, 1.6
		l.Parent = a
		a.Parent = X.folder
		table.insert(lamps, a)
	end
	local last = #list - 2 -- (as far as you both get)
	local at, burnt, hot = 1, 0, 0
	X.goal(words(X, "play"))
	pal:go({ { list[2][1], list[2][2], list[2][3] } }, 12)
	X.point("next", function()
		local d = list[min(at + 1, #list)]
		return X.world(d[1], d[2], d[3] + 3.4)
	end, nil, X.T.gold)
	X.target = function()
		local d = list[min(at + 1, #list)]
		return d[1], d[2], d[3]
	end
	X.climbing = true
	local palAt = 2
	local smoke = 0
	X.till(function()
		local x, s, y = X.me()
		for i = at, min(at + 1, #list) do -- (one after the other: nobody runs through it to the end)
			local d = list[i]
			if math.abs(x - d[1]) < d[4] / 2 + 1 and math.abs(s - d[2]) < d[5] / 2 + 1 and y > d[3] - 0.8 and i > at then
				at = i
				X.sfx("confirm")
				if i == 3 or i == 5 or i == last - 2 then
					pal:say(words(X, "caught", if i == 3 then 1 elseif i == 5 then 2 else 3), 1.5)
				end
			end
		end
		if y < 0.9 and X.t > hot then
			hot = X.t + 2.6
			burnt += 1
			X.say("me", "HOT! HOT! HOT!", 1.2)
			pal:say(words(X, "tease", min(burnt, 3)), 1.9)
			X.fx("dust", X.world(x, s, 0), 1.6, 8, Color3.fromRGB(255, 150, 70)) -- art: a spark of it
		end
		if X.t > smoke then
			smoke = X.t + 0.5
			X.fx("dust", X.world(math.random(-16, 16), s + math.random(-4, 34), 0), 2, 3, Color3.fromRGB(255, 170, 90)) -- art: it bubbles
		end
		-- (one ahead of you, as far as the big gap)
		if palAt <= at and palAt < last and not pal.route then
			palAt += 1
			pal:go({ { list[palAt][1], list[palAt][2], list[palAt][3] } }, 13)
		end
		return at >= last + 1
	end, 70)
	X.burnt = burnt
	X.point("next", nil)
	X.climbing = true
	if palAt < last then
		put(pal, list[last][1], list[last][2], 0, list[last][3])
	end
	pal:turn(X.me())
end
function Plays.street(X: any)
	local play, W = X.play, X.who
	local spots, pal = play.spots, W.a
	X.pace(14)
	X.music("childhood", 90)
	X.goal(words(X, "go"))
	X.point("pal", function()
		return pal:head() + V(0, 0.6, 0)
	end, if play.game == "ball" then nil else pal.name)
	X.target = function()
		if play.game == "ball" then
			return X.ball.x, X.ball.s
		end
		return spots.first[1], spots.first[2], spots.first[3]
	end
	X.climbing = play.game == "lava"
	X.sleep(0.6)
	pal:say(words(X, "hello", 1), 2.6)
	X.till(function()
		local _, _, y = X.me()
		return X.far(spots.first[1], spots.first[2]) < (if play.game == "ball" then 9 else 5) and (not spots.first[3] or y > spots.first[3] - 0.8)
	end, 22)
	X.point("pal", nil)
	pal:turn(X.me())
	pal:say(words(X, "hello", 2), 1.8)
	if play.game == "tag" then
		-- (and they hit you on the arm)
		local x, s = X.me()
		pal:go({ { x + 1.6, s + 1.6 } }, 14)
		X.sleep(0.45)
		X.fx("shockRing", X.world(x, s, 1.6), X.T.gold, 4, { dur = 0.35 })
		X.sfx("tick")
		X.sleep(0.4)
	elseif play.game == "lava" then
		X.sleep(1.1)
	end
	X.pace(16)
	GAME[play.game](X)
	-- somebody calls
	local picked: string? = nil
	if play.game == "lava" then
		X.choose = X.choose or "a"
		local a, b = spots.a, spots.b
		pal.pose = "huddle"
		pal:say(words(X, "call"), 2.4)
		picked = choose(X, { at = function()
			return pal:head() + V(0, 0.6, 0)
		end, r = 5.4 }, { at = function()
			return X.world(b[1], b[2], b[3] + 4)
		end, r = 5.6 }, 16)
		local _ = a
	else
		put(W.b, spots.b[1], spots.b[2], -90, spots.b[3])
		W.b.a:show()
		W.b.pose = "wave"
		W.b:say(words(X, "call"), 2.6)
		X.after(2, function()
			pal:say(words(X, "again"), 2)
		end)
		picked = choose(X, { at = function()
			return pal:head() + V(0, 0.6, 0)
		end, r = 5.5 }, { at = function()
			return W.b:head() + V(0, 0.6, 0)
		end, r = 6 }, 16)
	end
	local n = if picked == "a" then 1 else 2
	X.sleep(0.35)
	X.decided(n, "quick")
	X.goal(nil)
	-- the last seconds
	X.film(function()
		local ends = if n == 1 then "endA" else "endB"
		if play.game == "lava" then
			X.floor(true)
			local d = if n == 1 then spots.a else spots.b
			local mx = if n == 1 then d[1] + 1.8 else d[1]
			local me = X.double(mx, d[2])
			if me then
				me.y = d[3]
				me.toYaw = if n == 1 then math.pi / 2 else 0
				me.pose = if n == 1 then "lean" else "proud"
			end
			if n == 1 then
				put(pal, d[1] - 1.6, d[2], -90, d[3])
				pal.pose = "ease"
			end
			local px = pal.x
			X.shot({ from = { d[1] + 5, d[2] + 13, d[3] + 4.4 }, to = { d[1] + 4, d[2] + 10.5, d[3] + 3.6 }, at = { if n == 1 then d[1] else (d[1] + px) / 2, d[2] - (if n == 1 then 0 else 4), d[3] + 2.2 }, seconds = 4.6, fov = 46 })
			pal:say(words(X, ends, 1), 2.1)
			X.sleep(2.2)
			X.floor(false) -- (somebody blinked: it's a road)
			pal:say(words(X, ends, 2), 2.2)
			X.sleep(2.2)
		elseif n == 1 then
			local me = X.double(spots.a[1] - 2, spots.a[2] - 1)
			put(pal, spots.a[1] + 1.6, spots.a[2] + 0.4, 60)
			if me then
				me.toYaw, me.pose = rad(-60), "ease"
				me:turn(pal.x, pal.s)
			end
			pal:turn(spots.a[1] - 2, spots.a[2] - 1)
			if X.ball then
				X.ball.gone = true
				Plays.ballAt(X, spots.a[1] - 0.2, spots.a[2] + 0.6, 1.2)
			end
			X.sky("dusk", 3)
			X.shot({ from = { spots.a[1] - 9, spots.a[2] + 11, 3.2 }, to = { spots.a[1] - 7, spots.a[2] + 13.5, 6 }, at = { spots.a[1], spots.a[2], 2.6 }, atTo = { spots.a[1], spots.a[2], 3 }, seconds = 5, fov = 48 })
			pal:say(words(X, ends, 1), 2.2)
			X.sleep(2.3)
			if me then
				me:go({ { spots.a[1] - 12, spots.a[2] - 14 } }, 13)
			end
			pal:say(words(X, ends, 2), 2.2)
			X.after(0.35, function()
				pal:go({ { spots.a[1] - 9, spots.a[2] - 20 } }, 14)
			end)
			X.sleep(2)
		else
			-- (from inside the door: the street, and somebody in it, waving)
			local me = X.double(-17, spots.b[2] + 2.6)
			put(pal, -6, spots.b[2] + 13, 100)
			pal.pose = "wave"
			if me then
				me:turn(pal.x, pal.s)
				me.pose = "wave"
			end
			if X.ball then
				X.ball.gone = true
				Plays.ballAt(X, -15.4, spots.b[2] + 4.2, 1.8)
			end
			X.sky("dusk", 3)
			X.shot({ from = { -21.6, spots.b[2] - 6, 5.4 }, to = { -21, spots.b[2] - 4.6, 5 }, at = { -10, spots.b[2] + 8, 2.6 }, seconds = 4.6, fov = 52 })
			pal:say(words(X, ends, 1), 2.4)
			X.sleep(2.5)
			pal:say(words(X, ends, 2), 1.9)
			X.sleep(1.9)
		end
	end)
end

-- ── eleven: a race, the night before ────────────────────────────────────────
function Plays.raceReady(X: any)
	local play, W = X.play, X.who
	local spots = play.spots
	X.rival = W.a
	put(W.a, spots.first[1], spots.first[2], 0, spots.first[3])
	W.a.pose = "lean"
	put(W.b, spots.wait[1], spots.wait[2], 180)
	W.b.pose = "wave"
	X.far_ = nil
	if play.lanterns then
		X.lit = {}
		for i, l in play.lanterns do
			local p = Instance.new("Part")
			p.Name, p.Size, p.Color, p.Material = "NightLantern", V(2.2, 2.6, 2.2), Color3.fromRGB(150, 110, 96), Enum.Material.SmoothPlastic -- art: a paper lantern, out
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.CFrame = X.cf(l[1], l[2], l[3] + 4.4)
			p:SetAttribute("WorldRole", "paper_lantern")
			p.Parent = X.folder
			X.lit[i] = { p = p, at = l }
		end
		pcall(function()
			(require(game:GetService("ReplicatedStorage").LifeSim.Hunter.WorldKit) :: any).dress(X.folder)
		end)
	end
end
local function light(X: any, i: number)
	local l = X.lit[i]
	if l.on then
		return
	end
	l.on = true
	l.p.Material, l.p.Color = Enum.Material.Neon, Color3.fromRGB(255, 190, 100) -- art: and lit
	local g = Instance.new("PointLight")
	g.Color, g.Range, g.Brightness = l.p.Color, 26, 2
	g.Parent = l.p
	X.fx("shockRing", l.p.CFrame.Position, l.p.Color, 6, { dur = 0.5 })
	X.sfx("confirm")
end

function Plays.race(X: any)
	local play, W = X.play, X.who
	local spots, rival, pal = play.spots, W.a, W.b
	local L = play.street.length
	X.pace(18)
	X.music("school", 30)
	X.keys(false)
	X.goal(nil)
	rival:turn(X.me())
	rival:say(words(X, "ready", 1), 2.6)
	X.sleep(2.5)
	rival:turn(rival.x, 200)
	rival:say(words(X, "ready", 2), 1.5)
	X.sleep(1.45)
	X.keys(true)
	X.music("fight", 60)
	X.sfx("confirm")
	X.climbing = play.game ~= "run"
	-- (from the place it goes wrong: you choose)
	local fell, back = false, nil
	local function falls()
		fell = true
		rival.pose = if play.game == "climb" then "huddle" elseif play.game == "run" then "sit" else "bend"
		rival:turn(rival.x, -40)
		rival:say(words(X, "fall"), 2.6)
	end
	local reached: () -> boolean
	if play.game == "run" then
		X.goal(words(X, "play"))
		rival:go({ { -7, 40 }, { spots.a[1], spots.a[2] } }, beside(X, 18.6, 7), falls)
		X.target = function()
			return 3, spots.a[2] - 2
		end
		reached = function()
			local _, s = X.me()
			return s > spots.a[2] - 12
		end
	elseif play.game == "climb" then
		X.goal(words(X, "play"))
		local up = {}
		for i, p in play.climb do
			up[i] = p
			if p[1] == spots.a[1] and p[2] == spots.a[2] then
				break
			end
		end
		local step = 1
		rival:go(up, function(w)
			-- (a board ahead of you, never two)
			local _, _, y = X.me()
			local ahead = (w.y or 0) - y
			return if ahead > 5 then 3 elseif ahead < -1 then 17 else 11
		end, falls)
		X.target = function()
			local _, _, y = X.me()
			while play.climb[step + 1] and X.far(play.climb[step][1], play.climb[step][2]) < 3.6 and y > (play.climb[step][3] or 0) - 0.8 do
				step += 1
			end
			-- (fell off: up again from where you are)
			while step > 2 and y < (play.climb[step - 1][3] or 0) - 2.2 do
				step -= 1
			end
			local p = play.climb[step]
			return p[1], p[2], p[3]
		end
		reached = function()
			local _, _, y = X.me()
			return y > spots.a[3] - 1 and (fell or y > spots.a[3] + 1.4)
		end
	else
		local n = 0
		X.goal(words(X, "play") .. "   0/5")
		local list = {}
		for i, l in play.lanterns do
			table.insert(list, { -l[1] * 0.8, l[2] + 3 })
			local _ = i
		end
		table.insert(list, { spots.a[1], spots.a[2] })
		rival:go(list, beside(X, 15, 6), falls)
		X.point("next", function()
			for i, l in X.lit do
				if not l.on then
					local _ = i
					return l.p.CFrame.Position + V(0, 2, 0)
				end
			end
			return nil
		end, nil, X.T.gold)
		local steps = {}
		for _, t in play.street.things do
			if t[1] == "steps" then
				steps = t.list
			end
		end
		X.target = function()
			for _, l in X.lit do
				if not l.on then
					-- (the high ones stand behind a low box: that one first)
					local _, _, y = X.me()
					if l.at[3] > 3 and y < 2 then
						for _, d in steps do
							if d[3] < 3 and math.abs(d[2] - l.at[2]) < 8 and math.abs(d[1] - l.at[1]) < 8 then
								return d[1], d[2], d[3]
							end
						end
					end
					return l.at[1], l.at[2], l.at[3]
				end
			end
			return 0, spots.a[2] - 4
		end
		reached = function()
			local x, s, y = X.me()
			for i, l in X.lit do
				if not l.on and math.abs(x - l.at[1]) < 3.6 and math.abs(s - l.at[2]) < 3.4 and y > l.at[3] - 0.8 then
					light(X, i)
					n += 1
					X.goal(words(X, "play") .. string.format("   %d/5", n))
				end
			end
			return n >= 5
		end
	end
	local cue1, cue2 = L * 0.22, L * 0.5
	X.till(function()
		local _, s = X.me()
		if cue1 and (s > cue1 or play.game == "climb" and rival.y and rival.y > 6) then
			cue1 = nil
			rival:say(words(X, "jump"), 1.8)
		elseif cue2 and (s > cue2 or play.game == "climb" and rival.y and rival.y > 12) then
			cue2 = nil
			rival:say(words(X, "under"), 1.8)
		end
		return reached()
	end, 75)
	if not fell then
		put(rival, spots.a[1], spots.a[2], 180, spots.a[3])
		falls()
	end
	X.point("next", nil)
	-- help, or the bell?
	local r = if play.game == "climb" then 4.4 else 5.5
	X.goal(words(X, "ask"), 14)
	X.point("a", function()
		return rival:head() + V(0, 0.6, 0)
	end, words(X, "stay"), X.T.gold)
	X.point("b", function()
		return X.world(spots.b[1], spots.b[2], (spots.b[3] or 0) + 7)
	end, words(X, "home"), X.T.green)
	local step = 1
	X.choice = true
	X.target = function()
		if (X.choose or "a") == "a" then
			return spots.a[1], spots.a[2], spots.a[3]
		end
		if play.game == "climb" then
			local _, _, y = X.me()
			for i = 1, #play.climb do
				if (play.climb[i][3] or 0) > y + 0.8 then
					step = i
					break
				end
			end
			local p = play.climb[step]
			return p[1], p[2], p[3]
		end
		return spots.b[1], spots.b[2]
	end
	local picked: string? = nil
	X.sleep(0.6)
	X.till(function()
		local _, _, y = X.me()
		if X.far(spots.a[1], spots.a[2]) < r and math.abs(y - (spots.a[3] or 0)) < 1.6 then
			back = back or X.t
			-- (standing by them, not running past)
			if X.t - back > 0.5 then
				picked = "a"
			end
		else
			back = nil
		end
		if X.far(spots.b[1], spots.b[2]) < 6 and math.abs(y - (spots.b[3] or 0)) < 3 then
			picked = "b"
		end
		return picked ~= nil or X.left() <= 0
	end, 16)
	X.choice = false
	X.point("a", nil)
	X.point("b", nil)
	X.goal(nil)
	X.target = nil
	local n = if picked == "a" then 1 elseif picked == "b" then 2 else 3
	if picked == "a" then
		rival:say(words(X, "helpA"), 2)
		X.sfx("confirm")
		X.sleep(1.2)
	elseif picked == "b" then
		X.sound("play", "bell.ring", X.world(spots.b[1], spots.b[2], 6), { volume = 1.6 })
		X.sleep(0.5)
	end
	if n == 3 then
		X.say("me", words(X, "lose"), 1.9)
		X.sleep(1.7)
	end
	X.decided(n, if n == 2 then "won" elseif n == 3 then "lost" else "quick")
	X.fade(1, 0.25)
	X.sleep(0.4)
	Plays.bell(X, n)
end

-- the last seconds of eleven: the two of you at the bell, and what is standing out there
function Plays.bell(X: any, n: number)
	local play, W = X.play, X.who
	local spots, rival, pal = play.spots, W.a, W.b
	local L = play.street.length
	X.film(function()
		-- (nobody rang it, up there: the two of you are still where they stopped)
		local quiet = n == 3 and play.game == "climb"
		local b = if quiet then spots.a else spots.b
		local y = b[3]
		local me = X.double(b[1] - 1.8, b[2] - 0.4)
		if me then
			me.y = y
		end
		-- (half to each other, half to us: faces, not backs)
		put(rival, b[1] + 1.8, b[2] - 0.2, 128, y)
		if not y then
			put(pal, b[1] + 5, b[2] + 2.4, 150)
		end
		pal.pose, rival.pose = "ease", if n == 2 then "bend" elseif n == 3 then "proud" else "ease"
		if me then
			me.toYaw, me.pose = rad(-128), if n == 2 then "proud" else "ease"
		end
		local h = y or 0
		X.music("childhood", 40)
		X.shot({ from = { b[1] + 1, b[2] - 12, h + 4 }, to = { b[1] + 0.6, b[2] - 10, h + 3.6 }, at = { b[1], b[2], h + 3 }, seconds = 5, fov = 46 })
		X.fade(0, 0.35)
		if not quiet then
			X.sound("play", "bell.ring", X.world(b[1], b[2], h + 6), { volume = 1.4 })
		end
		X.sleep(0.5)
		local ends = if n == 1 then "endA" elseif n == 2 then "endB" else "endC"
		rival:say(words(X, ends, 1), 2.1)
		X.sleep(2.2)
		rival:say(words(X, ends, 2), 2)
		X.sleep(2.1)
		-- and then the ground shakes
		X.music("uneasy", 30)
		X.shake(1.2)
		X.sound("gate", "break", X.world(0, L + 160, 20), { volume = 0.8, range = 900 })
		for _, w in { me or rival, rival, pal } do
			w:turn(0, L + 300)
			w.pose = "wonder"
		end
		X.sleep(0.8)
		local big = X.walk.away or { kind = "orc_warchief" }
		local out, tall = L + 190, 68
		local ok, beast = pcall(function()
			-- (as tall as the houses and a half, whatever it is)
			return X.Actors.monster(X.folder, big.kind, { tall = tall, id = big.id })
		end)
		if not (ok and beast) then
			warn("[Childhood] nothing over the roofs: " .. tostring(big.kind) .. " " .. tostring(beast))
		end
		if ok and beast then
			-- (a shape in the haze over the roofs, with one thing on it that you'd know again anywhere)
			local ground = X.world(-34, out + 8, -4)
			local own = big.mark ~= nil
			beast:place(CFrame.lookAt(ground, V(X.world(10, L, 0).X, ground.Y, X.world(10, L, 0).Z)))
			beast:walk(X.world(-8, out - 10, -4), 5)
			table.insert(X.each, { step = function(dt)
				beast:step(dt)
				return true
			end })
			local tone = toned(big.color, Color3.fromRGB(120, 210, 255)) -- art: the mark, when nobody has said
			for _, d in beast.model:GetDescendants() do
				if d:IsA("BasePart") then
					local c = d.Color
					local near = math.abs(c.R - tone.R) + math.abs(c.G - tone.G) + math.abs(c.B - tone.B) < 0.5
					if d.Material ~= Enum.Material.Neon then
						d.Color = c:Lerp(Color3.fromRGB(30, 30, 46), if own then (if near then 0.1 else 0.45) else 0.72) -- art: far off, against the light
					end
				end
			end
			if not own then
				Plays.mark(X, beast, tone)
			end
		end
		-- (over the roofs: there)
		local cs = min(b[2] - 14, L - 40)
		X.shot({ from = { b[1] + 6, cs, 41 }, to = { b[1] + 5, cs + 4, 50 }, at = { -20, out, 40 }, atTo = { -18, out, 43 }, seconds = 2.3, fov = 46, fovTo = 40 })
		X.sleep(2.2)
		X.caption(big.child)
		X.shot({ from = { b[1] + 5, cs + 4, 50 }, to = { b[1] + 3, cs + 12, 52 }, at = { -14, out, 44 }, atTo = { -9, out, 48 }, seconds = 3.6, fov = 32, fovTo = 24 })
		if ok and beast and not big.silent then
			X.sound("monsterOf", beast.model, "roar", { volume = 2, pitch = 0.6, range = 2000 })
		end
		X.shake(0.8)
		X.sleep(1.7)
		X.shake(1)
		X.sleep(if big.child then 1.9 else 1.3)
		X.caption(nil)
		-- three small people, and a very long way between
		if me then
			put(me, b[1] - 1.5, b[2] - 4, 0, y)
			me.pose = "wonder"
		end
		put(rival, b[1] + 1.5, b[2] - 3.8, 0, y)
		rival.pose = "wonder"
		if not y then
			put(pal, b[1] + 4.6, b[2] - 5.6, 0)
		end
		X.shot({ from = { b[1] + 0.3, b[2] + 2.4, h + 2.4 }, to = { b[1] + 0.2, b[2] + 1.8, h + 2.5 }, at = { b[1] + 0.2, b[2] - 5, h + 3 }, seconds = 5, fov = 58 })
		rival:say(words(X, "shape", 1), 1.7)
		X.sleep(1.8)
		rival:say(words(X, "shape", 3), 1.9)
		if me then
			me.pose = "huddle"
		end
		X.sleep(2)
	end)
end
-- the mark on it: three bright scratches across the chest, that you'd know again anywhere
function Plays.mark(X: any, beast: any, tone: Color3)
	local model = beast.model
	local size = model:GetExtentsSize()
	local root = beast.root
	for i = -1, 1 do
		local p = Instance.new("Part")
		p.Name, p.Material, p.Color = "Scar", Enum.Material.Neon, tone
		p.Size = V(size.Y * 0.012, size.Y * (0.26 - math.abs(i) * 0.05), size.Y * 0.012)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = false, false, false, false
		p.Massless = true
		p.CFrame = root.CFrame * CFrame.new(i * size.Y * 0.05, size.Y * 0.12, -size.Z * 0.42) * CFrame.Angles(0, 0, rad(-24))
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = root, p
		w.Parent = p
		if i == 0 then
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness = tone, 60, 3
			l.Parent = p
		end
		p.Parent = model
		-- (light, never a lit block: a Beam along it, which goes with the body)
		pcall(function()
			(require(script.Parent:WaitForChild("FxShipped")) :: any).wear(p, false, "rod", true)
		end)
	end
end

return Plays
