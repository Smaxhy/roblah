--[[
	THE MONSTERS' BODIES AND THEIR MOVEMENT, MEASURED (Hunter/Monsters, client/MonsterAnim).
		lune run tests/monster_anim_check            every kind
		lune run tests/monster_anim_check -- --list  every kind's numbers (for a look by family)
	The play-test: "a lot of monsters have bugged anims". Every kind is built and its animation is
	run on real Motor6D joints (standing, walking at its own pace, striking), and measured:
	  1. NOTHING LOOSE: every part is held to the root by a joint or a weld, none is anchored
	  2. NO LIMB COMES OFF: a joint's pivot sits on (or just outside) both parts it joins, and no
	     joint is ever slid further than the monster allows while it stands, walks or strikes
	  3. NOT A T-POSE, NOT A SLIDE: walking moves its joints (legs step on a walker), and the
	     faster it goes the faster they cycle; standing still, the legs come to rest
	  4. IT FACES THE WAY IT WALKS: the head and the eyes are toward the root's front
	  5. A BLOW SHOWS: striking changes the pose, in the kind's own style
	     and a live one (MonsterAI.blow) is drawn back while the server counts, then struck at once
	  6. NO WILD POSE: no joint turns past a full half turn or goes to NaN
	  7. PROPORTIONS: the plain body (the place has no kit meshes here, as in a fresh Studio
	     place) is in proportion: no single block dwarfs the body, the body isn't a slab (a ray, a
	     centipede and a slime are meant to be: they are named), and a health bar's anchor
	     (BarY, when a kind carries one) is above the top of the body, not inside it
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local CF, V3 = roblox.CFrame, roblox.Vector3

local RandomStub = {}
RandomStub.__index = RandomStub
function RandomStub.new(seed)
	return setmetatable({ s = (seed or 1) % 2147483647 + 1 }, RandomStub)
end
function RandomStub:NextNumber(a, b)
	self.s = (self.s * 48271) % 2147483647
	local r = self.s / 2147483647
	return (a or 0) + r * ((b or 1) - (a or 0))
end
function RandomStub:NextInteger(a, b)
	return a + math.floor(self:NextNumber() * (b - a + 1))
end
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local warnings = {}
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	warn = function(...)
		table.insert(warnings, table.concat({ ... }, " "))
	end,
	task = { spawn = function() end, delay = function() end, wait = function() return 0 end },
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function()
				return nil
			end }
		elseif name == "Players" then
			return { GetPlayers = function()
				return {}
			end }
		elseif name == "RunService" then
			return { RenderStepped = { Connect = function() end } }
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Monsters = Loader.require(server.HunterLive.Monsters)
local MonsterAnim = Loader.require(client.MonsterAnim)

local LIST = false
for _, a in process.args do
	if a == "--list" then
		LIST = true
	end
end
local failures = 0
local function check(ok: boolean, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end
local function some(t: { string }, n: number?): string
	local out = {}
	for i = 1, math.min(#t, n or 10) do
		table.insert(out, t[i])
	end
	return table.concat(out, "; ") .. (if #t > (n or 10) then string.format(" (+%d more)", #t - (n or 10)) else "")
end

local LEGGED = { biped = true, stomp = true, golem = true, quad = true, centaur = true, crawler = true, hexapod = true, spider = true }
local function angleOf(cf: any): number
	local _, a = cf:ToAxisAngle()
	a = math.abs(a) % (2 * math.pi)
	return if a > math.pi then 2 * math.pi - a else a
end
-- how far a point is outside a part's box (0: inside)
local function outside(part: any, p: any): number
	local l = part.CFrame:PointToObjectSpace(p)
	local h = part.Size / 2
	local dx, dy, dz = math.max(0, math.abs(l.X) - h.X), math.max(0, math.abs(l.Y) - h.Y), math.max(0, math.abs(l.Z) - h.Z)
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end
local function isLeg(name: string): boolean
	return string.find(name, "Leg", 1, true) ~= nil or string.find(name, "Thigh", 1, true) ~= nil or string.find(name, "Hip", 1, true) ~= nil or string.find(name, "Foot", 1, true) ~= nil
end

-- (a body that is one round thing by design: a slime, a wisp, a spider's or an ant's abdomen)
local ROUND = { swim = true, tentacled = true, blob = true, orbit = true, float = true, hop = true, spider = true, hexapod = true, crawler = true }
local bad = { loose = {}, pivot = {}, slid = {}, still = {}, steps = {}, rest = {}, facing = {}, blow = {}, wild = {}, live = {}, block = {}, slab = {}, bar = {}, built = {}, dug = {} }
local rows = {}
for _, id in Monsters.ORDER do
	local d = Monsters.DEFS[id]
	local ok, err = pcall(function()
		local model, hum = Monsters.build(id)
		local root = model.PrimaryPart
		local s = d.size
		-- 1. nothing loose
		-- (by a number on each part: the same part asked for twice is two values here)
		local ids = 0
		for _, x in model:GetDescendants() do
			if x:IsA("BasePart") then
				ids += 1
				x:SetAttribute("CheckId", ids)
			end
		end
		local function no(p: any): number
			return p:GetAttribute("CheckId") or 0
		end
		local held = { [no(root)] = true }
		local links = {}
		local parts = {}
		for _, x in model:GetDescendants() do
			if x:IsA("BasePart") then
				table.insert(parts, x)
			elseif x:IsA("Motor6D") or x:IsA("WeldConstraint") or x:IsA("Weld") then
				table.insert(links, x)
			end
		end
		local grew = true
		while grew do
			grew = false
			for _, l in links do
				local a, b = l.Part0, l.Part1
				if a and b then
					if held[no(a)] and not held[no(b)] then
						held[no(b)] = true
						grew = true
					elseif held[no(b)] and not held[no(a)] then
						held[no(a)] = true
						grew = true
					end
				end
			end
		end
		local loose = 0
		for _, p in parts do
			if not held[no(p)] or (p.Anchored and p ~= root) then
				loose += 1
			end
		end
		if loose > 0 then
			table.insert(bad.loose, string.format("%s (%d)", id, loose))
		end
		-- 2. a joint's pivot is on both parts it joins (at rest)
		-- (or on what is welded to them: a wyvern's head sits on the neck its body carries. An
		-- elemental's orbs and fists float: that is what it is)
		local worstPivot, worstName = 0, ""
		local function off(p: any, at: any): number
			local best = outside(p, at)
			for _, l in links do
				if not l:IsA("Motor6D") and l.Part0 and l.Part1 and no(l.Part0) == no(p) then
					best = math.min(best, outside(l.Part1, at))
				end
			end
			return best
		end
		for _, l in links do
			if l:IsA("Motor6D") and l.Part0 and l.Part1 and d.gait ~= "orbit" and not (string.match(l.Name, "^Orb%d") or string.match(l.Name, "^Whirl%d") or string.match(l.Name, "^Tumble%d")) then
				-- (what goes round a body, orbs and rings, turns about the middle it circles)
				local pivot = (l.Part0.CFrame * l.C0).Position
				local on = if l.Part0 == root then 0 else off(l.Part0, pivot) -- (the root is never seen)
				if on > 0.9 * s then
					-- (a totem's faces: each turns on the one under it, all held by the post)
					for _, o in links do
						if o ~= l and o:IsA("Motor6D") and o.Part0 and o.Part1 and no(o.Part0) == no(l.Part0) then
							on = math.min(on, off(o.Part1, pivot))
						end
					end
				end
				local gap = math.max(on, off(l.Part1, pivot)) / s
				if gap > worstPivot then
					worstPivot, worstName = gap, l.Name
				end
			end
		end
		if worstPivot > 0.9 then
			table.insert(bad.pivot, string.format("%s %s %.2f", id, worstName, worstPivot))
		end
		-- 7. proportions (the plain body)
		local lo, hi = V3.new(math.huge, math.huge, math.huge), V3.new(-math.huge, -math.huge, -math.huge)
		local biggest, biggestName, volume = 0, "", 0
		for _, p in parts do
			if p.Transparency < 0.95 and p ~= root then
				local cf, h = p.CFrame, p.Size / 2
				local r, u, f = cf.RightVector, cf.UpVector, cf.LookVector
				local e = V3.new(math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(f.X) * h.Z, math.abs(r.Y) * h.X + math.abs(u.Y) * h.Y + math.abs(f.Y) * h.Z, math.abs(r.Z) * h.X + math.abs(u.Z) * h.Y + math.abs(f.Z) * h.Z)
				lo, hi = lo:Min(cf.Position - e), hi:Max(cf.Position + e)
				local v = p.Size.X * p.Size.Y * p.Size.Z
				volume += v
				if v > biggest then
					biggest, biggestName = v, p.Name
				end
			end
		end
		local box = hi - lo
		local share = biggest / math.max(1e-3, volume)
		local longest, shortest = math.max(box.X, box.Y, box.Z), math.min(box.X, box.Y, box.Z)
		if share > 0.72 and #parts > 4 and not ROUND[d.gait] and not ROUND[d.family] then
			table.insert(bad.block, string.format("%s %s %.0f%%", id, biggestName, share * 100))
		end
		if shortest / math.max(1e-3, longest) < 0.12 and not string.find(id, "_ray", 1, true) and not string.find(id, "centipede", 1, true) and not string.find(id, "train", 1, true) then
			table.insert(bad.slab, string.format("%s %.1fx%.1fx%.1f", id, box.X, box.Y, box.Z))
		end
		-- the health bar's anchor: above the top of the body
		local barY = model:GetAttribute("BarY")
		if type(barY) == "number" and root.CFrame.Position.Y + barY < hi.Y + 0.2 then
			table.insert(bad.bar, string.format("%s (top %.1f, bar %s)", id, hi.Y - root.CFrame.Position.Y, tostring(barY)))
		end
		-- 4. facing
		local look = root.CFrame.LookVector
		local head = model:FindFirstChild("Head")
		local faceBad = nil
		if head and head:IsA("BasePart") then
			local fwd = (head.CFrame.Position - root.CFrame.Position):Dot(look)
			if fwd < -0.35 * longest then
				faceBad = string.format("head %.1f behind", -fwd)
			end
			for _, p in parts do
				if string.sub(p.Name, 1, 3) == "Eye" and (p.CFrame.Position - head.CFrame.Position):Dot(look) < -0.05 * s and (p.CFrame.Position - head.CFrame.Position).Magnitude < head.Size.Magnitude then
					faceBad = "eyes on the back of the head"
				end
			end
		end
		if faceBad then
			table.insert(bad.facing, id .. " " .. faceBad)
		end
		-- the animation, measured
		local r = MonsterAnim.rig(model)
		assert(r, "no rig")
		r.phase, r.seed = 1, 7
		local function pose(): { [string]: any }
			local out = {}
			for name, j in r.joints do
				out[name] = j.Transform
			end
			return out
		end
		local t = 0
		local maxSlide, maxTurn, nan = 0, 0, false
		local maxName = ""
		local dug = 0
		local function see()
			-- (its feet stand on the floor, not in it: standing, walking and striking)
			if r.soles[1] and not r.sunk and not r.high and not r.deathT and d.gait ~= "flyer" and (r.aloftK or 0) < 0.02 then
				dug = math.max(dug, MonsterAnim.through(r) / s)
			end
			for name, j in r.joints do
				local tf = j.Transform
				local p = tf.Position
				if p.X ~= p.X or p.Y ~= p.Y or p.Z ~= p.Z then
					nan = true
				end
				if j.Part0 ~= root then
					maxSlide = math.max(maxSlide, p.Magnitude / s)
				end
				-- (an orb goes round its body and a slime's heart turns over: those may. And a weapon goes from over the
				-- shoulder to whoever is struck: tests/weapon_wrist_check follows it frame by frame)
				local held = (name == "HandR" or name == "HandL") and j.Part1 ~= nil and j.Part1:FindFirstChild("Tip" .. string.sub(name, 5)) ~= nil
				if angleOf(tf) > maxTurn and not held and string.sub(name, 1, 3) ~= "Orb" and not string.find(name, "^Whirl") and not string.find(name, "^Tumble") and name ~= "Nucleus" and name ~= "Halo" then
					maxTurn, maxName = angleOf(tf), name
				end
			end
		end
		-- standing
		for _ = 1, 45 do
			t += 1 / 30
			MonsterAnim.animate(r, 1 / 30, t)
			see()
		end
		local standLeg = 0
		for name, j in r.joints do
			if isLeg(name) then
				standLeg = math.max(standLeg, angleOf(j.Transform))
			end
		end
		-- walking at its own pace: how much each joint swings, and how many times the legs cycle
		local function walk(speed: number, seconds: number): (number, number, number)
			local swing, legSwing = {}, 0
			local lo2, hi2 = {}, {}
			local loA, hiA = {}, {}
			local crossings, lastSign, watch = 0, nil, nil
			for name in r.joints do
				if isLeg(name) and not watch then
					watch = name
				end
			end
			for _ = 1, math.floor(seconds * 30) do
				root.CFrame = root.CFrame * CF.new(0, 0, -speed / 30)
				t += 1 / 30
				MonsterAnim.animate(r, 1 / 30, t)
				see()
				for name, j in r.joints do
					local x, y, z = j.Transform:ToEulerAnglesXYZ()
					-- (whichever way it turns: a wing beats about Z, a leg about X)
					local lo3, hi3 = loA[name] or { x, y, z }, hiA[name] or { x, y, z }
					for i, v in { x, y, z } do
						lo3[i], hi3[i] = math.min(lo3[i], v), math.max(hi3[i], v)
					end
					loA[name], hiA[name] = lo3, hi3
					lo2[name] = math.min(lo2[name] or x, x)
					hi2[name] = math.max(hi2[name] or x, x)
					if name == watch then
						local mid = ((lo2[name] :: number) + (hi2[name] :: number)) / 2
						local sign = x >= mid
						if lastSign ~= nil and sign ~= lastSign then
							crossings += 1
						end
						lastSign = sign
					end
				end
			end
			local moved = 0
			for name in r.joints do
				swing[name] = (hi2[name] or 0) - (lo2[name] or 0)
				for i = 1, 3 do
					moved = math.max(moved, hiA[name][i] - loA[name][i])
				end
				if isLeg(name) then
					legSwing = math.max(legSwing, swing[name])
				end
			end
			return moved, legSwing, crossings
		end
		walk(d.speed, 0.6) -- (up to speed)
		local moved, legSwing, cyclesSlow = walk(d.speed * 0.5, 2)
		local _, _, cyclesFast = walk(d.speed, 2)
		local hasLegs = false
		for name in r.joints do
			if isLeg(name) then
				hasLegs = true
			end
		end
		if moved < 0.06 then
			table.insert(bad.still, string.format("%s (%s) %.2f", id, d.gait, moved))
		elseif LEGGED[d.gait] and hasLegs and legSwing < 0.16 then
			table.insert(bad.steps, string.format("%s (%s) legs %.2f", id, d.gait, legSwing))
		elseif LEGGED[d.gait] and hasLegs and cyclesFast < cyclesSlow - 1 then
			table.insert(bad.steps, string.format("%s (%s) slower steps when faster %d<%d", id, d.gait, cyclesFast, cyclesSlow))
		end
		-- it stops: the legs come to rest
		for _ = 1, 60 do
			t += 1 / 30
			MonsterAnim.animate(r, 1 / 30, t)
			see()
		end
		local restLeg = 0
		for name, j in r.joints do
			if isLeg(name) then
				restLeg = math.max(restLeg, angleOf(j.Transform))
			end
		end
		if LEGGED[d.gait] and hasLegs and restLeg > math.max(0.3, standLeg + 0.2) then
			table.insert(bad.rest, string.format("%s (%s) %.2f", id, d.gait, restLeg))
		end
		-- 5. a blow shows
		local before = pose()
		model:SetAttribute("Attacking", 1)
		local blow = 0
		for _ = 1, 18 do
			t += 1 / 30
			MonsterAnim.animate(r, 1 / 30, t)
			see()
			for name, j in r.joints do
				local delta = before[name]:Inverse() * j.Transform
				blow = math.max(blow, angleOf(delta), delta.Position.Magnitude / s)
			end
		end
		if blow < 0.2 then
			table.insert(bad.blow, string.format("%s (%s) %.2f", id, d.atk, blow))
		end
		-- 5b. THE LIVE BLOW: drawn back over the server's own time, then struck the moment it lands
		-- (hit or miss), never wound up a second time after it
		for _ = 1, 40 do
			t += 1 / 30
			MonsterAnim.animate(r, 1 / 30, t)
		end
		local calm = pose()
		local function far(): number
			local out = 0
			for name, j in r.joints do
				local delta = calm[name]:Inverse() * j.Transform
				out = math.max(out, angleOf(delta), delta.Position.Magnitude / s)
			end
			return out
		end
		model:SetAttribute("BlowTime", 0.5)
		model:SetAttribute("Charging", "blow")
		for _ = 1, 15 do
			t += 1 / 30
			MonsterAnim.animate(r, 1 / 30, t)
			see()
		end
		local drawn = far()
		local top = pose()
		model:SetAttribute("Charging", nil)
		model:SetAttribute("BlowOut", (model:GetAttribute("BlowOut") or 0) + 1)
		local struck = 0
		for i = 1, 5 do
			t += 1 / 30
			MonsterAnim.animate(r, 1 / 30, t)
			see()
			for name, j in r.joints do
				local delta = top[name]:Inverse() * j.Transform
				struck = math.max(struck, angleOf(delta), delta.Position.Magnitude / s)
			end
			local _ = i
		end
		if drawn < 0.12 or struck < 0.2 then
			table.insert(bad.live, string.format("%s (%s) drawn %.2f struck %.2f", id, d.atk, drawn, struck))
		end
		if maxSlide > 1.3 then
			table.insert(bad.slid, string.format("%s %.2f", id, maxSlide))
		end
		if dug > 0.06 then
			table.insert(bad.dug, string.format("%s %.2f", id, dug))
		end
		if nan or maxTurn > 3.05 then
			table.insert(bad.wild, string.format("%s %s %.2f%s", id, maxName, maxTurn, if nan then " NaN" else ""))
		end
		table.insert(rows, string.format("%-22s %-10s %-9s s%.1f box %4.1fx%4.1fx%4.1f big %-10s %3.0f%% pivot %.2f walk %.2f legs %.2f blow %.2f slide %.2f turn %.2f", id, d.family, d.gait, s, box.X, box.Y, box.Z, biggestName, share * 100, worstPivot, moved, legSwing, blow, maxSlide, maxTurn))
		local _ = hum
	end)
	if not ok then
		table.insert(bad.built, id .. ": " .. tostring(err))
	end
end
if LIST then
	for _, r in rows do
		print(r)
	end
end
print(string.format("== %d kinds, measured", #Monsters.ORDER))
check(#bad.built == 0, "every kind builds and animates" .. (if #bad.built > 0 then ": " .. some(bad.built, 4) else ""))
check(#bad.loose == 0, "nothing loose: every part is held to the root" .. (if #bad.loose > 0 then ": " .. some(bad.loose) else ""))
check(#bad.pivot == 0, "no limb hangs off its body: every joint's pivot is on the parts it joins" .. (if #bad.pivot > 0 then ": " .. some(bad.pivot) else ""))
check(#bad.slid == 0, "no limb is slid off while it stands, walks or strikes" .. (if #bad.slid > 0 then ": " .. some(bad.slid) else ""))
check(#bad.still == 0, "none walks in a T-pose: walking moves its joints" .. (if #bad.still > 0 then ": " .. some(bad.still) else ""))
check(#bad.steps == 0, "walkers step (no sliding), and step faster when they go faster" .. (if #bad.steps > 0 then ": " .. some(bad.steps) else ""))
check(#bad.rest == 0, "standing still, the legs come to rest" .. (if #bad.rest > 0 then ": " .. some(bad.rest) else ""))
check(#bad.dug == 0, "no foot goes through the floor, standing, walking or striking" .. (if #bad.dug > 0 then ": " .. some(bad.dug) else ""))
check(#bad.facing == 0, "every head and its eyes face the way it walks" .. (if #bad.facing > 0 then ": " .. some(bad.facing) else ""))
check(#bad.blow == 0, "a blow shows on every kind" .. (if #bad.blow > 0 then ": " .. some(bad.blow) else ""))
check(#bad.live == 0, "a live blow is drawn back over its own time and struck as it lands" .. (if #bad.live > 0 then ": " .. some(bad.live) else ""))
check(#bad.wild == 0, "no wild pose: no joint past a half turn, none NaN" .. (if #bad.wild > 0 then ": " .. some(bad.wild) else ""))
check(#bad.block == 0, "the plain body is in proportion: no single block is most of it" .. (if #bad.block > 0 then ": " .. some(bad.block) else ""))
check(#bad.slab == 0, "no body is a flat slab" .. (if #bad.slab > 0 then ": " .. some(bad.slab) else ""))
check(#bad.bar == 0, "the health bar's anchor is above the top of every body" .. (if #bad.bar > 0 then ": " .. some(bad.bar) else ""))
if failures > 0 then
	print(string.format("\nmonster_anim_check: %d failed", failures))
	process.exit(1)
end
print("\nEvery monster holds together, steps when it walks, faces forward, shows its blows and is in proportion.")
