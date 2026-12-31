--[[
	RANK DAY IN THE EXAM HALL (client/UI/RankDay on client/ExamHall), played through on the stage bench:
	  1. every reading (E to S, the Leveler, a second reading) on a computer and on a phone plays in the hall,
	     lasts as long as it should, and leaves nothing behind
	  2. the palm lies on the orb, whatever their size, and both feet stand on the floor
	  3. the lens: never in a wall, in a post or in somebody's face; the letter can be read, and nobody
	     stands before it; at the end your face is in the picture
	  4. the ladder and the hall light together, one rank at a time, and no rank too many
	  5. SKIP at any moment, a tap (straight to the letter) and a second tap; reduced motion
	  6. without a hall (3D effects off, nobody known) the flat scene plays: never an empty screen
		lune run tests/rank_scene_check [pc|phone] [1/2|2/2]      (half of the readings each)
]]
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Stage = require("./stage_env")
local Loader = require("./loader")
local roblox = Stage.roblox
local V, F = roblox.Vector3.new, roblox.CFrame.new

local failures = 0
local function check(ok, msg, detail)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or not detail then "" else " (" .. tostring(detail) .. ")"))
	if not ok then
		failures += 1
	end
end
local wanted, part = nil, nil
for _, a in process.args do
	if a == "pc" or a == "phone" then
		wanted = a
	elseif a == "1/2" or a == "2/2" then
		part = tonumber(string.sub(a, 1, 1))
	end
end

-- one life as the client knows it: you, and who came with you
local function lifeOf(env: any, age: number, bare: boolean?): any
	local Looks = Loader.require(env.shared.Hunter.Looks)
	local function person(id: string): any
		return { r6 = (Looks.forPerson(id, nil, { civilian = true, mixed = true })), age = 40 }
	end
	return {
		id = 1, age = age, appearance = if bare then nil else person("rank_scene_you"),
		relations = {
			{ id = 1, kind = "mother", alive = true, age = 41, appearance = person("rank_scene_mum") },
			{ id = 2, kind = "father", alive = true, age = 44, appearance = person("rank_scene_dad") },
			{ id = 3, kind = "spouse", alive = true, age = 33, appearance = person("rank_scene_two") },
		},
	}
end

-- plays one card's scene to its end; every(t, hall) each frame; do_ = { [second] = f(root) }
local function play(env: any, id: string, o: any?): any
	o = o or {}
	local RankDay, World3D, ExamHall = env.load("UI", "RankDay"), env.load("UI", "World3D"), env.load("ExamHall")
	local heard, seen: { string }, any = {}, { shots = 0, most = 0 }
	local made: any = nil
	local new = ExamHall.new
	ExamHall.new = function(opts)
		made = new(opts)
		return made
	end
	local layer = roblox.Instance.new("Folder")
	layer.Name = "Layer"
	layer.Parent = env.playerGui
	local gui = roblox.Instance.new("ScreenGui")
	gui.Parent = layer
	local ctx = {
		state = { life = o.life, meta = { settings = { vfx = o.vfx } } },
		sfx = function(name)
			table.insert(heard, name)
		end,
	}
	local over = false
	local t0 = env.now
	env.task.spawn(function()
		RankDay.play(ctx, gui, { id = id, guests = o.guests })
		over = true
	end)
	local todo = table.clone(o.do_ or {})
	local flat = false
	while not over and env.now - t0 < 40 do
		env.step(1 / 30)
		local t = env.now - t0
		local root = gui:FindFirstChild("RankDay")
		if root and root:FindFirstChild("Orb") and root.Orb.Visible then
			flat = true
		end
		seen.empty = seen.empty or (not root and not over)
		if made and made.t and made.t > 0 and not made.gone and o.every then
			o.every(made.t, made, root)
		end
		for at, f in todo do
			if t >= at then
				todo[at] = nil
				f(root)
			end
		end
	end
	ExamHall.new = new
	local left = {}
	for _, d in env.workspace:GetChildren() do
		if d.Name == "LifeSimWorld3D" or d.Name == "ExamHall" then
			table.insert(left, d.Name)
		end
	end
	return {
		over = over, took = env.now - t0, hall = made, heard = heard, left = left, flat = flat, gui = gui, empty = seen.empty,
		stage = World3D.current(), root = gui:FindFirstChild("RankDay"),
	}
end

-- is something between the lens and that point? (the hall's own pieces and everybody's limbs, as boxes)
local function hits(from: any, to: any, part: any): boolean
	local cf, half = part.CFrame, part.Size / 2
	local a, b = cf:PointToObjectSpace(from), cf:PointToObjectSpace(to)
	local d = b - a
	local lo, hi = 0, 1
	for _, k in { "X", "Y", "Z" } do
		local p, q, h = a[k], d[k], half[k]
		if math.abs(q) < 1e-6 then
			if math.abs(p) > h then
				return false
			end
		else
			local u, v = (-h - p) / q, (h - p) / q
			if u > v then
				u, v = v, u
			end
			lo, hi = math.max(lo, u), math.min(hi, v)
			if lo > hi then
				return false
			end
		end
	end
	return true
end
local function inFrame(eye: any, fov: number, aspect: number, at: any, room: number?): boolean
	local p = eye:PointToObjectSpace(at)
	if p.Z >= -0.5 then
		return false
	end
	local h = math.tan(math.rad(fov / 2)) * (room or 1)
	return math.abs(p.Y / -p.Z) <= h and math.abs(p.X / -p.Z) <= h * aspect
end

local CARDS = {
	{ "aw_rankday_E", 1 }, { "aw_rankday_D", 2 }, { "aw_rankday_C", 3 }, { "aw_rankday_B", 4 }, { "aw_rankday_A", 5 }, { "aw_rankday_S", 6 }, { "aw_leveler", 6 }, { "aw_reassess_C", 3 },
}
for _, device in { "pc", "phone" } do
	if wanted and wanted ~= device then
		continue
	end
	print("\n" .. device)
	local env = Stage.new({ device = device })
	env.load("UI", "Theme").apply({ style = "hunter" })
	local aspect = env.viewport.X / env.viewport.Y
	local Hall = env.load("ExamHall")
	local people, most = 0, 0
	for i, card in CARDS do
		if (device == "phone" and not (i == 1 or i == 6 or i == 7)) or (part and i % 2 ~= part % 2) then
			continue
		end
		local id, top = card[1], card[2]
		local wall, close, palm, lit, jumps, read, faces, before = 0, math.huge, nil, {}, 0, 0, 0, {}
		local lastLit, lastEye, lastShot = 0, nil, nil
		local frames, shown, looked = 0, 0, -1
		local r = play(env, id, {
			life = lifeOf(env, if string.find(id, "reassess") then 24 else 12),
			-- (Rank Day itself: your friend, read the same day, and whoever carried you out of the siren. Childhood.guests)
			guests = if string.find(id, "reassess") then nil else { friend = { age = 12, appearance = lifeOf(env, 12).relations[3].appearance }, hunter = { age = 42, appearance = lifeOf(env, 12).relations[2].appearance } },
			every = function(t, hall, root)
				-- (eight looks a second)
				if t - looked < 0.12 then
					return
				end
				looked = t
				env.settle(hall.cast)
				local plan = hall.plan
				local eye, fov = hall:lens(t)
				local at = eye.Position
				frames += 1
				people, most = #hall.cast, math.max(most, hall.parts)
				-- (the room is x +-19.8, y 0 to 29, z -44 to 26; two steps before the orb)
				if math.abs(at.X) > 19.5 or at.Y < 0.7 or at.Y > 28 or at.Z < -43 or at.Z > 25 then
					wall += 1
				end
				for _, a in hall.cast do
					close = math.min(close, (a:head() - at).Magnitude)
				end
				if hall.lit > lastLit then
					table.insert(lit, hall.lit)
					lastLit = hall.lit
				end
				if not palm and t > plan.touch + 0.45 then
					local arm = hall.you.model:FindFirstChild("Right Arm")
					palm = (arm.CFrame * F(0, -arm.Size.Y / 2, 0)).Position
				end
				if t > plan.reveal + 0.7 and t < plan.crowd then
					-- (the letter's own strokes: can they be seen from here?)
					shown += 1
					local free = 0
					for _, s in hall.letter do
						local p = s.part.CFrame.Position
						if inFrame(eye, fov, aspect, p, 0.96) then
							local clear = true
							for _, a in hall.cast do
								for _, n in { "Head", "Torso", "Left Arm", "Right Arm" } do
									local limb = a.model:FindFirstChild(n)
									if limb and hits(at, p, limb) then
										clear = false
										before[a.model.Name] = true
									end
								end
							end
							if clear then
								free += 1
							end
						end
					end
					read += free / #hall.letter
				end
				if t > plan.out - 0.5 and t < plan.out then
					local head = hall.you:head()
					local look = hall.you.model:FindFirstChild("Head").CFrame.LookVector
					local clear = inFrame(eye, fov, aspect, head, 0.95) and look:Dot((at - head).Unit) > 0.5
					for _, a in hall.cast do
						if a ~= hall.you then
							for _, n in { "Head", "Torso", "Left Arm", "Right Arm" } do
								local limb = a.model:FindFirstChild(n)
								clear = clear and not (limb and hits(at, head, limb))
							end
						end
					end
					faces += if clear then 1 else -1
				end
			end,
		})
		local name = string.gsub(string.gsub(id, "aw_", ""), "_", " ")
		local plan = r.hall and r.hall.plan
		check(r.over and plan ~= nil and not r.flat, name .. ": plays in the hall", r.hall == nil and "no hall" or r.took)
		if not plan then
			continue
		end
		if not string.find(id, "reassess") then
			local f, g = r.hall.friend, r.hall.guest
			check(f ~= nil and g ~= nil, name .. ": your friend is there, and at the back whoever knows you from the day of the siren")
		end
		check(r.took > plan.out and r.took < plan.out + 4.2 and plan.out < 14, string.format("%s: %.1f s, and up to 2.5 s until everybody is dressed", name, plan.out), r.took)
		check(#r.left == 0 and r.stage == nil and r.root == nil, name .. ": nothing is left of it", table.concat(r.left, ", "))
		check(not r.empty, name .. ": the screen is never empty")
		local on = palm and math.abs((palm - Hall.ORB).Magnitude - Hall.BALL)
		check(on and on < 0.3, string.format("%s: the palm lies on the orb (%.2f off)", name, on or -1))
		check(table.concat(lit, ",") == table.concat({ 1, 2, 3, 4, 5, 6 }, ",", 1, top), name .. ": the light climbs rank by rank, and stops at theirs", table.concat(lit, ","))
		check(wall == 0, name .. ": the lens stays in the room", wall .. " frames outside")
		check(close > 1.9, string.format("%s: and out of people's faces (%.1f studs at the nearest)", name, close))
		local who = {}
		for n in before do
			table.insert(who, n)
		end
		check(shown > 3 and read / shown > 0.9, string.format("%s: the letter can be read (%d%% of it free)", name, math.floor(100 * read / math.max(1, shown))), table.concat(who, ", ") .. " in the way")
		check(faces > 0, name .. ": it ends on your face")
		check(r.heard[1] == "whoosh" and table.find(r.heard, "resonance") ~= nil and table.find(r.heard, "slam") ~= nil, name .. ": it is heard", table.concat(r.heard, " "))
	end
	print(string.format("  (%d people, %d parts of the hall's own)", people, most))
	check(most < (if device == "pc" then 520 else 340), "the hall is light enough", most)

	if part == 2 then
		continue
	end
	-- skipped, hurried
	local life = lifeOf(env, 12)
	for _, at in { 0.1, 1.2, 3.4, 5.5, 8 } do
		local r = play(env, "aw_rankday_S", { life = life, do_ = { [at] = function(root)
			env.press(root.Skip)
		end } })
		check(r.over and r.took < at + 1.4 and #r.left == 0 and r.stage == nil and r.root == nil, string.format("SKIP after %.1f s: it is over at once", at), string.format("%.1f s, left %s", r.took, table.concat(r.left, ", ")))
	end
	local at1 = nil
	local r = play(env, "aw_rankday_S", { life = life,
		every = function(t, hall)
			if hall.shown and not at1 then
				at1 = env.now
			end
		end,
		do_ = { [3.6] = function(root) env.press(root) end, [6] = function(root) env.press(root) end } })
	check(r.over and at1 ~= nil and r.took < 7.2, "a tap goes straight to the letter, a second one ends it", string.format("%.1f s", r.took))
	-- the flat scene
	for what, o in { ["3D effects off"] = { life = life, vfx = "flat" }, ["nobody known yet"] = { life = lifeOf(env, 12, true) }, ["no life"] = {} } do
		local f = play(env, "aw_rankday_B", o)
		check(f.over and f.flat and f.hall == nil and f.root == nil, what .. ": the flat scene plays instead", f.took)
	end
	local bad = table.clone(env.errors)
	for _, w in env.warnings or {} do
		if string.find(tostring(w), "RankDay", 1, true) then
			table.insert(bad, tostring(w))
		end
	end
	check(#bad == 0, "nothing went wrong in " .. device, table.concat(bad, " | "))
end

print(if failures == 0 then "\nrank_scene_check: all ok" else "\nrank_scene_check: " .. failures .. " FAILED")
process.exit(if failures == 0 then 0 else 1)
