--[[
	WHAT A Z MODE PUTS ON (client/FormSuit, client/FormAura; the owner: "z modes look very mediocre"):
		lune run tests/form_suit_check [form,form,...]
	  1. every class and every one of the Monarchs has a suit of its own in the pack, more of it at
	     each upgrade, and no two alike in size
	  2. on a real R6 body, at every rank: each piece sits on the limb it was drawn round, follows it when it
	     swings, weighs nothing and touches nothing
	  3. the coming: pieces start away from the body and are home on time, in order, each said once
	  4. wings fold back at a run and beat in the air, tails lift, nothing ever flies off
	  5. what they wear under it steps aside and comes back exactly as it was; nothing is left behind
	  6. where no mesh may be built it is still a whole suit, of fitted shapes and never a block
	  7. the aura: only Roblox's own pictures, behind the body, gone with the form; none with auras off
	Exit code 1 on any failure.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Stage = require("./stage_env")
local V, CF = roblox.Vector3.new, roblox.CFrame
local env = Stage.new({ device = "laptop", loud = true })
pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function()
	return env.now
end)
local Looks, R6Rig, Subs, Kit = env.hunter("Looks"), env.hunter("R6Rig"), env.hunter("Subclasses"), env.hunter("MonsterKit")
local Suit, Aura = env.load("FormSuit"), env.load("FormAura")
Suit.use(Kit)
local fails, n = 0, 0
local function check(ok: any, msg: string, detail: any?)
	n += 1
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end
local ALL: { any } = {}
for _, c in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
	table.insert(ALL, { who = c, class = c })
end
for _, x in Subs.list do
	if x.monarch then
		table.insert(ALL, { who = x.monarch.id, class = x.class, reign = x.monarch.id, sub = x.id })
	end
end
local only = nil
for _, a in process.args do
	if a ~= "--" then
		only = "," .. a .. ","
	end
end
local place = roblox.Instance.new("Folder")
place.Parent = env.workspace

-- 1
local sizes, same, missing, more = {}, {}, {}, {}
for _, x in ALL do
	local id = Suit.idFor(x.reign, x.class)
	if id ~= "form_" .. x.who then
		table.insert(missing, x.who)
		continue
	end
	local by = { 0, 0, 0 }
	for _, g in Kit.groups(id) do
		for r = 1, 3 do
			if g.rank <= r then
				by[r] += g.nt
			end
		end
	end
	if x.reign and not (by[1] < by[2] and by[2] < by[3]) then
		table.insert(more, x.who .. " " .. table.concat(by, "/"))
	end
	if by[3] > 16000 then
		table.insert(more, x.who .. " is " .. by[3] .. " triangles")
	end
	local lo, hi = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for _, g in Kit.groups(id) do
		lo, hi = lo:Min(g.at - g.size / 2), hi:Max(g.at + g.size / 2)
	end
	local s = hi - lo
	local key = string.format("%.1f %.1f %.1f %d", s.X, s.Y, s.Z, by[3])
	if sizes[key] then
		table.insert(same, x.who .. " = " .. sizes[key])
	end
	sizes[key] = x.who
end
check(#ALL >= 6 + 19 and #missing == 0, "all " .. #ALL .. " forms have a suit of their own", table.concat(missing, ", "))
check(#more == 0, "each upgrade adds to it, and none is over 16,000 triangles", table.concat(more, ", "))
check(#same == 0, "no two are the same size and shape", table.concat(same, ", "))

local function body(x: any, k: number): any
	local look = Looks.forPerson("suit:" .. x.who, nil, { class = x.class, civilian = false })
	local crown = if Looks.crownSet(x.reign) then x.reign elseif Looks.crownSet(x.sub) then x.sub else nil
	local model = R6Rig.build(look, { name = "Hunter", npc = true, class = x.class, rank = 7, crown = crown })
	R6Rig.pose(model, CF.new(k * 20, 3, 0))
	model.Parent = place
	return model
end
-- where each piece is, from the limb it hangs on
local function where(s: any): { [string]: any }
	local at = { HumanoidRootPart = s.weld.Part0.CFrame * s.weld.C0 }
	local function solve(name: string): any
		if not at[name] then
			local j = s.joints[name]
			local T = CF.new()
			pcall(function()
				T = j.Transform
			end)
			at[name] = (if j.Part0.Parent == s.model then solve(j.Part0.Name) else j.Part0.CFrame) * j.C0 * T * j.C1:Inverse()
		end
		return at[name]
	end
	for name in s.joints do
		solve(name)
	end
	return at
end
local LIMBS = { Body = "Torso", Head = "Head", ArmR = "Right Arm", ArmL = "Left Arm", LegR = "Right Leg", LegL = "Left Leg" }
local function turnOf(cf: any): number
	return math.deg(math.acos(math.clamp((cf.RightVector.X + cf.UpVector.Y - cf.LookVector.Z - 1) / 2, -1, 1)))
end
local function worn(model: any): { [string]: any }
	local out = {}
	for i, p in model:GetChildren() do
		if p:IsA("BasePart") then
			out[i .. p.Name] = string.format("%.3f %s", p.Transparency, tostring(p:GetAttribute("GarbClear")))
		end
	end
	return out
end
local bad = { rest = {}, follow = {}, weight = {}, come = {}, order = {}, wing = {}, tail = {}, wild = {}, garb = {}, left = {}, hid = {} }
local took: { number }, k = {}, 0
for _, x in ALL do
	if only and not string.find(only, "," .. x.who .. ",", 1, true) then
		continue
	end
	for _, rank in { 1, 2, 3 } do
		k += 1
		local tag = x.who .. " " .. rank
		local model = body(x, k)
		local id = Suit.idFor(x.reign, x.class)
		local design = Kit.design(id)
		local before = worn(model)
		-- 3
		local heard, last = {}, 0
		local s = Suit.on(model, id, { rank = rank, arrive = 0.77, landed = function(joint, limb)
			table.insert(heard, joint .. (if limb then "" else "?"))
		end })
		if not s then
			table.insert(bad.come, tag .. " doesn't build")
			continue
		end
		local ground = CF.new(k * 20, 0, 0)
		local at = where(s)
		for name in LIMBS do
			if s.joints[name] and (at[name].Position - ground.Position).Magnitude < 6 then
				table.insert(bad.come, tag .. " " .. name .. " is there from the start")
			end
		end
		for f = 1, 48 do
			local t0 = os.clock()
			Suit.move(s, 1 / 60)
			table.insert(took, os.clock() - t0)
			if #heard > last then
				last = #heard
			end
		end
		local n6 = 0
		for name in LIMBS do
			n6 += if s.joints[name] then 1 else 0
		end
		n6 += if s.joints.Back then 1 else 0
		if #heard ~= n6 or s.arrive or string.find(table.concat(heard), "?", 1, true) then
			table.insert(bad.order, tag .. ": " .. table.concat(heard, " "))
		end
		Suit.open(model)
		for _ = 1, 60 do
			Suit.move(s, 1 / 60)
		end
		-- 2: where it was drawn, and with the limb
		at = where(s)
		for _, j in design.joints do
			if LIMBS[j.name] then
				local want = ground * CF.new(j.rest.Position)
				local off = (at[j.name].Position - want.Position).Magnitude
				if off > 0.12 then
					table.insert(bad.rest, string.format("%s %s %.2f", tag, j.name, off))
				end
			end
		end
		local arm = model:FindFirstChild("Right Arm")
		local was = arm.CFrame
		arm.CFrame = was * CF.Angles(1.2, 0, 0.4) + V(0, 1, 0)
		local rel = was:ToObjectSpace(at.ArmR)
		local now = where(s).ArmR
		if (now.Position - (arm.CFrame * rel).Position).Magnitude > 0.02 then
			table.insert(bad.follow, tag)
		end
		arm.CFrame = was
		for _, p in s.model:GetDescendants() do
			if p:IsA("BasePart") and (p.CanCollide or p.CanTouch or p.CanQuery or p.Anchored or not p.Massless) then
				table.insert(bad.weight, tag .. " " .. p.Name)
				break
			end
		end
		-- 4
		local function pose(pace: number, back: number, climb: number): any
			s.pace, s.back, s.climb = pace, back, climb
			local far, wing, tail, turned = 0, 0, 0, {}
			for f = 1, 90 do
				Suit.move(s, 1 / 60)
				if f % 10 == 0 then
					local a = where(s)
					for name, c in a do
						far = math.max(far, (c.Position - (ground.Position + V(0, 3, 0))).Magnitude)
						local _ = name
					end
					if s.joints.WingR then
						local T = s.joints.WingR.Transform
						table.insert(turned, T)
						wing += turnOf(T) / 9
					end
					if s.joints.TailR then
						tail += turnOf(s.joints.TailR.Transform) / 9
					end
				end
			end
			local swing = 0
			for i = 2, #turned do
				swing = math.max(swing, turnOf(turned[1]:Inverse() * turned[i]))
			end
			return { far = far, wing = wing, tail = tail, swing = swing }
		end
		local still, run, air = pose(0, 0, 0), pose(26, 26, 0), pose(20, 20, -24)
		if math.max(still.far, run.far, air.far) > 8 then
			table.insert(bad.wild, string.format("%s %.1f", tag, math.max(still.far, run.far, air.far)))
		end
		local M = Suit.MOVE[id]
		if s.joints.WingR and M.run >= 8 and run.wing < still.wing + M.run * 0.4 then
			table.insert(bad.wing, string.format("%s stands %.0f, runs %.0f", tag, still.wing, run.wing))
		end
		if s.joints.TailR and (run.tail < still.tail + 12 or run.tail > 80) then
			table.insert(bad.tail, string.format("%s %.0f %.0f", tag, still.tail, run.tail))
		end
		-- 5
		for _, p in model:GetChildren() do
			if p:IsA("BasePart") and (string.find(p.Name, "^Garb_h_") or string.find(p.Name, "^Garb_w_cape") or string.find(p.Name, "^Garb_s_") or string.find(p.Name, "^Garb_b_pack")) and not string.find(p.Name, "mask") and not string.find(p.Name, "ear") and not string.find(p.Name, "glass") and not string.find(p.Name, "patch") and not string.find(p.Name, "monocle") then
				if p:GetAttribute("GarbClear") ~= 1 then
					table.insert(bad.hid, tag .. " " .. p.Name)
				end
			end
		end
		Suit.off(model)
		for _ = 1, 40 do
			Suit.step(1 / 60)
		end
		local after = worn(model)
		for key, v in before do
			if after[key] ~= v then
				table.insert(bad.garb, tag .. " " .. key .. " " .. v .. " -> " .. tostring(after[key]))
			end
		end
		if Suit.of(model) or s.model.Parent then
			table.insert(bad.left, tag)
		end
		model:Destroy()
	end
end
local function said(list: { string }, msg: string)
	check(#list == 0, msg, #list .. ": " .. table.concat(list, "; ", 1, math.min(6, #list)))
end
said(bad.come, "every piece comes from away, never there from the start")
said(bad.order, "each is home on time and says so once: legs, chest, back, arms, head")
said(bad.rest, "each sits on the limb it was drawn round")
said(bad.follow, "and goes where the limb goes")
said(bad.weight, "it weighs nothing and touches nothing")
said(bad.wing, "wings fold back at a run")
said(bad.tail, "tails lift at a run")
said(bad.wild, "nothing flies off the body, running or in the air")
said(bad.hid, "what would stick through it steps aside")
said(bad.garb, "and all of it comes back exactly as it was")
said(bad.left, "nothing is left behind")
local folder = env.workspace:FindFirstChild("FormSuits")
check(Suit.out() == 0 and (not folder or #folder:GetChildren() == 0), "no suit without its Hunter", Suit.out())
-- (nine in ten: the odd slow one is the computer's, busy with something else)
table.sort(took)
local most = took[math.max(1, math.floor(#took * 0.9))] or 0
check(most < 0.004, "moving one takes no time to speak of", string.format("%.2f ms", most * 1000))

-- a Hunter who leaves in the middle of it
do
	local model = body(ALL[8], 200)
	Suit.on(model, "form_" .. ALL[8].who, { rank = 3 })
	model:Destroy()
	Suit.step(1 / 60)
	check(Suit.out() == 0, "gone with whoever leaves")
end
-- the double of a Hunter in a filmed scene has it on too, and it goes with the double
do
	local real, double = body(ALL[8], 201), body(ALL[8], 202)
	local s = Suit.on(real, "form_" .. ALL[8].who, { rank = 2 })
	double.Parent = nil
	Suit.copy(real, double)
	local c = Suit.of(double)
	check(c ~= nil and c.id == s.id and c.open == 1, "the double in a filmed scene has it on")
	Suit.step(1 / 60)
	check(Suit.of(double) ~= nil, "also before it is put on its stage")
	double.Parent = place
	Suit.step(1 / 60)
	double:Destroy()
	Suit.step(1 / 60)
	check(Suit.of(double) == nil and Suit.of(real) ~= nil, "and it goes with the double")
	Suit.off(real, true)
	real:Destroy()
end
-- under the six wings (client/ArchFx) it leaves its own wings, tails and wheel off, whichever crown it is
do
	local wrong, less, most = {}, 0, 0
	for i, x in ALL do
		if x.reign then
			local function count(plain: boolean): (number, number)
				local model = body(x, i % 9) -- (near enough to be looked at)
				local s = Suit.on(model, "form_" .. x.who, { rank = 3, plain = plain })
				env.run(0.6, 30)
				Suit.step(1 / 60)
				local all, own = 0, 0
				for _, w in s.model:GetDescendants() do
					if w:IsA("Weld") and w.Part0 and w.Part0.Parent == s.model then
						all += 1
						if string.find(w.Part0.Name, "^Wing") or string.find(w.Part0.Name, "^Tail") or w.Part0.Name == "Halo" then
							own += 1
						end
					end
				end
				Suit.off(model, true)
				model:Destroy()
				return all, own
			end
			local a, n = count(false)
			local b, m = count(true)
			if m > 0 or b == 0 or a - n > b then
				table.insert(wrong, string.format("%s %d of %d, plain %d of %d", x.who, n, a, m, b))
			end
			less += if n > 0 then 1 else 0
			most = math.max(most, n)
		end
	end
	check(#wrong == 0 and less > 0, string.format("plain: %d crowns leave up to %d pieces of wings, tails and wheel off, and keep the rest", less, most), table.concat(wrong, "; "))
end
-- right before the camera it thins out (a wall behind you pushes the camera up against its spikes)
do
	local x = ALL[#ALL]
	local model = body(x, 0)
	local s = Suit.on(model, "form_" .. x.who, { rank = 3 })
	env.run(0.6, 30)
	local was, root = env.camera.CFrame, model:FindFirstChild("HumanoidRootPart")
	local function seen(d: number): number
		env.camera.CFrame = CF.new(root.CFrame.Position + roblox.Vector3.new(0, 0, d))
		Suit.step(1 / 60)
		Suit.step(1 / 60)
		local most = 0
		for _, p in s.model:GetDescendants() do
			if p:IsA("BasePart") then
				local ok, v = pcall(function() -- (never written: 0)
					return (p :: any).LocalTransparencyModifier
				end)
				most = math.max(most, if ok then v else 0)
			end
		end
		return most
	end
	local far, near, back = seen(12), seen(4.5), seen(9)
	check(far == 0 and near >= 0.8 and back == 0, "close to the camera it thins out, and comes back", string.format("%.2f, %.2f, %.2f", far, near, back))
	Suit.off(model, true)
	model:Destroy()
	env.camera.CFrame = was
end
-- 6
do
	local without = {}
	for i, x in ALL do
		local id = "form_" .. x.who
		local model = body(x, 210 + i)
		local s = Suit.on(model, id, { rank = 3 })
		env.run(0.5, 30)
		local shapes, block = 0, 0
		for _, d in s.model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.95 then
				shapes += 1
				if d.Name ~= "Shape" and not d:IsA("MeshPart") then
					block += 1
				end
			end
		end
		if shapes < 12 or block > 0 then
			table.insert(without, string.format("%s: %d shapes, %d blocks", x.who, shapes, block))
		end
		Suit.off(model, true)
		model:Destroy()
	end
	said(without, "without a mesh each is still a whole suit of fitted shapes")
end
-- 7
do
	local model = body(ALL[1], 0)
	env.camera.CFrame = CF.new(0, 8, 14)
	local far, foreign, front = {}, {}, {}
	for kind in Aura.KIND do
		Aura.on(model, { rise = kind, hue = roblox.Color3.new(1, 0.4, 0.2), accent = roblox.Color3.new(1, 0.9, 0.6) }, 3, { mine = true })
		local a = Aura.of(model)
		if not a then
			table.insert(far, kind)
			continue
		end
		for _ = 1, 30 do
			Aura.step(1 / 60, 0, function()
				return nil
			end, nil)
		end
		for _, e in a.emitters do
			if not string.find(e.pe.Texture, "^rbxasset://textures/particles/") then
				table.insert(foreign, kind .. " " .. e.pe.Texture)
			end
			if e.pe.Name ~= "Motes" and e.pe.ZOffset > -1 then
				table.insert(front, kind .. " " .. e.pe.Name)
			end
			if e.pe.Rate <= 0 then
				table.insert(far, kind .. " " .. e.pe.Name .. " never burns")
			end
		end
	end
	said(far, "each kind of aura burns")
	said(foreign, "with Roblox's own pictures only")
	said(front, "behind the body, never over the face or the fight")
	Aura.off(model, true)
	check(Aura.count() == 0, "gone with the form")
	Aura.on(model, { rise = "fire", hue = roblox.Color3.new(1, 0, 0), accent = roblox.Color3.new(1, 1, 1) }, 3, { low = true })
	check(Aura.count() == 0, "on a weak device nobody else's is drawn")
	local UiKit = env.load("UI", "Kit")
	if UiKit then
		UiKit.auras = false
		Aura.on(model, { rise = "fire", hue = roblox.Color3.new(1, 0, 0), accent = roblox.Color3.new(1, 1, 1) }, 3, { mine = true })
		check(Aura.count() == 0, "with Auras off there is none")
		UiKit.auras = true
	end
	model:Destroy()
end
check(#(env.errors or {}) == 0, "and no error on the way", (env.errors or {})[1])
print(string.format("%d checks, %d FAILED", n, fails))
process.exit(if fails > 0 then 1 else 0)
