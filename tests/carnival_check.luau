--[[
	THE NIGHT CARNIVAL, CHECKED (the art pack in tools/blender/sources/carnival and all that was made of it):
		lune run tests/carnival_check [bodies attacks items ...]
	  bodies   every creature builds, stands on the floor, has every joint the pack names, a page in the
	           Bestiary, and moves each of its joints in some pose
	  attacks  all 56: each lands exactly in the shape its mark shows (people stood in it, on its edge and
	           beside it), as long after the mark as it says, and can be drawn
	Exit code 1 on any failure.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Loader = require("./loader")
local I = roblox.Instance
local V, CF = roblox.Vector3.new, roblox.CFrame

local RandomStub = {}
RandomStub.__index = RandomStub
function RandomStub.new(seed)
	return setmetatable({ s = (seed or 1) % 2147483647 + 1 }, RandomStub)
end
function RandomStub:NextNumber(a, b)
	self.s = (self.s * 48271) % 2147483647
	return (a or 0) + self.s / 2147483647 * ((b or 1) - (a or 0))
end
function RandomStub:NextInteger(a, b)
	return a + math.floor(self:NextNumber() * (b - a + 1))
end
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	task = { spawn = function() end, delay = function() end, wait = function() return 0 end },
	RaycastParams = { new = function() return {} end },
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function() return shared end, FindFirstChild = function() return nil end }
		elseif name == "Players" then
			return { GetPlayers = function() return {} end }
		elseif name == "RunService" then
			return { RenderStepped = { Connect = function() end } }
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Kin = Loader.require(shared.Hunter.CarnivalKin)
local Attacks = Loader.require(shared.Hunter.CarnivalAttacks)
local Monsters = Loader.require(server.HunterLive.Monsters)

local failed, passed = 0, 0
local function check(ok: any, name: string, extra: any?)
	if ok then
		passed += 1
		print("  ok    " .. name)
	else
		failed += 1
		print("  FAIL  " .. name .. (if extra ~= nil and extra ~= "" then " (" .. tostring(extra) .. ")" else ""))
	end
end
local only = {}
for _, a in process.args do
	if a ~= "--" then
		only[a] = true
	end
end
local function section(name: string, fn: () -> ())
	if next(only) == nil or only[name] then
		print("== " .. name)
		fn()
	end
end
local function join(t: { string }): string
	return table.concat(t, "; ", 1, math.min(#t, 8)) .. (if #t > 8 then " ... and " .. (#t - 8) .. " more" else "")
end

-- ── the bodies ────────────────────────────────────────────────────────────────────
section("bodies", function()
	-- (what the pack itself names: the joints written in its models)
	local Pack = Loader.require(shared.Hunter.MonsterKit)
	local MonsterAnim = Loader.require(client.MonsterAnim)
	local Bestiary = Loader.require(shared.Hunter.Bestiary)
	local function jointsOf(file: string): { string }
		local raw = fs.readFile(file)
		local n = string.unpack("<I4", raw, 13)
		local doc = serde.decode("json", string.sub(raw, 21, 20 + n))
		local out = {}
		for _, node in doc.nodes do
			if node.mesh ~= nil and node.name then
				table.insert(out, node.name)
			end
		end
		return out
	end
	local bad, still, floor, pages, plain = {}, {}, {}, {}, {}
	local joints = 0
	local kinds = {}
	for kind in Kin.KINDS do
		table.insert(kinds, kind)
	end
	table.sort(kinds)
	for _, kind in kinds do
		local want = jointsOf("tools/blender/sources/carnival/creatures/" .. kind .. ".glb")
		local model, hum = Monsters.build(kind)
		local root = model.PrimaryPart
		root.CFrame = CF.new(0, hum.HipHeight + root.Size.Y / 2, 0)
		local has = {}
		for _, d in model:GetDescendants() do
			if d:IsA("Motor6D") then
				has[string.lower((string.gsub(string.gsub(d.Name, "Joint$", ""), "[^%w]", "")))] = d
			end
		end
		local lost = {}
		for _, j in want do
			joints += 1
			local k = string.lower((string.gsub(j, "[^%w]", "")))
			if not has[k] then
				table.insert(lost, j)
			end
		end
		if #lost > 0 then
			table.insert(bad, kind .. ": " .. table.concat(lost, ","))
		end
		local page = Bestiary.entry(kind)
		if not page or page.text ~= Kin.KINDS[kind].text or not Bestiary.FAMILIES[Monsters.DEFS[kind].family] then
			table.insert(pages, kind)
		end
		-- (which of them ever turn: standing, walking, each attack, hurt)
		local r = MonsterAnim.rig(model)
		local rest, moved = {}, {}
		for name, j in has do
			rest[name] = j.C0
		end
		local function look(secs: number, t: number): number
			for _ = 1, math.ceil(secs * 20) do
				t += 0.05
				MonsterAnim.animate(r, 0.05, t)
				MonsterAnim.applyOffline(model, r)
				for name, j in has do
					local now = j.C0 * j.Transform
					local was = rest[name]
					if (now.LookVector - was.LookVector).Magnitude > 0.03 or (now.UpVector - was.UpVector).Magnitude > 0.03 or (now.Position - was.Position).Magnitude > 0.05 then
						moved[name] = true
					end
				end
			end
			return t
		end
		local t = look(2, 0)
		for _ = 1, 30 do
			root.CFrame *= CF.new(0, 0, -hum.WalkSpeed * 0.05)
			t = look(0.05, t)
		end
		for act = 1, if kind == "last_guest" then 3 else 1 do
			model:SetAttribute("Act", act)
			for _, id in Attacks.of(kind) do
				model:SetAttribute("Charging", id)
				t = look(Attacks.LIST[id].t, t)
				model:SetAttribute("Charging", nil)
				model:SetAttribute("Special", (model:GetAttribute("Special") or 0) + 1)
				t = look(0.7, t)
			end
		end
		for name in has do
			if not moved[name] then
				table.insert(still, kind .. "." .. name)
			end
		end
		model:Destroy()
	end
	check(#kinds == 15 and #bad == 0, string.format("all 15 build with every joint of the pack (%d of them)", joints), join(bad))
	check(#still == 0, "every joint is used: each of them moves in some pose", join(still))
	check(#pages == 0, "each has a page in the Bestiary", join(pages))
end)

-- ── the attacks ───────────────────────────────────────────────────────────────────
section("attacks", function()
	local AI = Loader.require(server.HunterLive.MonsterAI)
	local Moves = AI.Carnival
	local n = 0
	for _ in Attacks.LIST do
		n += 1
	end
	check(n == 56, "there are 56 of them", n)
	local wrong, late, silent, seen = {}, {}, {}, 0
	-- (how far p is from the shape's edge: inside or out, counted again here by hand)
	local function sure(a: any, at: any, dir: any, p: any): boolean?
		local dx, dz = p.X - at.X, p.Z - at.Z
		local far = math.sqrt(dx * dx + dz * dz)
		local along, side = dx * dir.X + dz * dir.Z, -dx * dir.Z + dz * dir.X
		local e = 0.15
		local function pick(d: number): boolean? -- (d: over 0 inside)
			return if d > e then true elseif d < -e then false else nil
		end
		if a.shape == "circle" then
			return pick(a.r - far)
		elseif a.shape == "ring" then
			return pick(math.min(a.r - far, far - a.inner))
		elseif a.shape == "line" then
			local off = if a.lanes == 2 then math.abs(math.abs(side) - (a.gap / 2 + a.wide / 2)) else math.abs(side)
			return pick(math.min(a.wide / 2 - off, along, a.len - along))
		end
		if far < 1.8 then
			return nil -- (at its very feet: nobody can tell which side of it he stands)
		end
		local turn = math.abs(math.atan2(side, along))
		return pick(math.min(a.len - far, (math.rad(a.angle / 2) - turn) * math.max(far, 0.2)))
	end
	for id, a in Attacks.LIST do
		local def = Monsters.DEFS[a.by]
		for turn = 0, 1 do
			AI.reset()
			local home = I.new("Folder")
			local function stand(kind: string, at: any): any
				local model, hum = Monsters.build(kind)
				local root = model.PrimaryPart
				root.CFrame = CF.new(at.X, hum.HipHeight + root.Size.Y / 2, at.Z)
				hum.MaxHealth, hum.Health = 1000, 1000
				model.Parent = home
				return { model = model, hum = hum, def = Monsters.DEFS[kind], cds = {}, atk = 100, baseSpeed = 14 }
			end
			local m = stand(a.by, V(3, 0, -2))
			local ally = if a.at == "ally" then stand("stubbit", V(15, 0, 4)) else nil
			if ally and a.mend then
				ally.hum.Health = 300
			end
			-- the one it is after, and a crowd on a grid all round him
			local dir0 = CF.Angles(0, turn * 2.1 + 0.4, 0).LookVector
			local reach = if a.shape == "circle" then math.min((a.range or 20) * 0.7, 26) elseif a.shape == "ring" then (a.inner + a.r) / 2 else a.len * 0.6
			local mark = V(3, 3, -2) + V(dir0.X, 0, dir0.Z) * reach
			local crowd = { { kind = "player", victim = { UserId = 1, name = "mark" }, pos = mark } }
			for x = -12, 12 do
				for z = -12, 12 do
					local step = math.max(a.r or 0, a.len or 0) / 9
					local c = if a.shape == "circle" and a.at ~= "self" then (if ally then V(15, 3, 4) else mark) else V(3, 3, -2)
					table.insert(crowd, { kind = "player", victim = { UserId = #crowd + 1, name = x .. "," .. z }, pos = c + V(x * step + 0.037, 0, z * step + 0.021) })
				end
			end
			local hits, told, called, first = {}, {}, {}, nil
			local rnd = RandomStub.new(5)
			local ctx: any = {
				now = 100, rand = function() return rnd:NextNumber() end,
				move = function() end, face = function() end,
				allies = function() return if ally then { m, ally } else { m } end,
				spawn = function(kind)
					called[kind] = (called[kind] or 0) + 1
					return stand(kind, V(0, 0, 0))
				end,
				onHit = nil, whereIs = nil,
				targets = function(pos, r)
					local out = {}
					for _, v in crowd do
						if (v.pos - pos).Magnitude <= r then
							table.insert(out, v)
						end
					end
					return out
				end,
				fx = function(kind, d)
					table.insert(told, if type(kind) == "table" then kind else d)
				end,
			}
			ctx.onHit = function(_m, _kind, victim, mult)
				hits[victim] = (hits[victim] or 0) + 1
				first = first or ctx.now
			end
			AI.prepare(m, ctx.now)
			if ally then
				AI.prepare(ally, ctx.now)
			end
			m.cds = {}
			local coated = false
			local ok, cast = pcall(Moves.play, m, id, { kind = "player", victim = crowd[1].victim, pos = mark, live = function() return mark end }, ctx, { mult = 1 })
			if not ok or not cast then
				table.insert(wrong, id .. ": " .. tostring(cast))
				continue
			end
			for _ = 1, math.ceil((a.t + 3) / 0.25) do
				ctx.now += 0.25
				AI.update(if ally then { m, ally } else { m }, ctx)
				coated = coated or (ally ~= nil and ally.model:GetAttribute("Warded") == true)
			end
			local tele, land
			for _, d in told do
				if d.what == "cv_tele" then
					tele = d
				elseif d.what == "cv_lock" and tele then
					tele.at, tele.dir = d.at, d.dir
				elseif d.what == "cv_hit" and not land then
					land = d
				end
			end
			if not tele or not land then
				table.insert(silent, id)
				continue
			end
			-- (the mark shown, and where it says it landed, are one place)
			for i = 1, 3 do
				if math.abs(tele.at[i] - land.at[i]) > 0.01 or math.abs(tele.dir[i] - land.dir[i]) > 0.01 then
					table.insert(wrong, id .. ": lands beside its mark")
					break
				end
			end
			local at, dir = V(tele.at[1], tele.at[2], tele.at[3]), V(tele.dir[1], tele.dir[2], tele.dir[3])
			local inside, missed, extra = 0, 0, 0
			for _, v in crowd do
				local s = sure(a, at, dir, v.pos)
				if s ~= nil then
					seen += 1
					if s then
						inside += 1
						if not hits[v.victim] then
							missed += 1
						end
					elseif hits[v.victim] then
						extra += 1
					end
				end
			end
			if inside < 8 or missed > 0 or extra > 0 then
				table.insert(wrong, string.format("%s: %d inside, %d of them not hit, %d hit outside", id, inside, missed, extra))
			end
			if first and (first - 100 < a.t - 0.01 or first - 100 > a.t + 0.3) then
				table.insert(late, string.format("%s after %.2f, not %.2f", id, first - 100, a.t))
			end
			local most = 0
			for _, c in hits do
				most = math.max(most, c)
			end
			local should = (a.hits or 1) + (if a.pool then a.pool[1] else 0)
			if most ~= should then
				table.insert(wrong, string.format("%s: hits %d times, not %d", id, most, should))
			end
			if a.call and called[a.call.kind] ~= a.call.n then
				table.insert(wrong, id .. ": nobody comes out of it")
			end
			if a.mend and ally.hum.Health <= 300 then
				table.insert(wrong, id .. ": it mends nobody")
			end
			if a.coat and not coated then
				table.insert(wrong, id .. ": no coat")
			end
			home:Destroy()
		end
		-- (a warning you can act on, as long as the pack asks)
		if a.t < 0.6 then
			table.insert(late, id .. " is shown only " .. a.t)
		end
		if not def then
			table.insert(wrong, id .. " belongs to nobody")
		end
	end
	check(#silent == 0, "every one shows its mark, and lands", join(silent))
	check(#wrong == 0, string.format("who stands in the mark is hit, whoever stands beside it is not (%d places looked at)", seen), join(wrong))
	check(#late == 0, "each lands when its mark is full, not before", join(late))
	-- as the pack wrote them
	do
		local doc = serde.decode("json", fs.readFile("tools/blender/sources/carnival/attacks.json"))
		local off = {}
		local byName = {}
		for id, a in Attacks.LIST do
			byName[a.by .. a.name] = a
		end
		for _, w in doc do
			local a = byName[w.by .. w.name]
			for k, x in w do
				if not a or a[k] ~= x then
					table.insert(off, w.by .. "'s " .. w.name .. ": " .. k .. " " .. tostring(a and a[k]) .. ", not " .. tostring(x))
				end
			end
		end
		check(#off == 0 and #doc == 56, "names, shapes, sizes and warnings are the pack's own", join(off))
	end
	local Look = Loader.require(client.CarnivalFx).LOOK
	local dark = {}
	for id, a in Attacks.LIST do
		if not a.look or not Look[a.look] then
			table.insert(dark, id)
		end
	end
	check(#dark == 0, "every one has a look of its own", join(dark))
end)

print(string.format("the night carnival: %d checks, %d failed", passed + failed, failed))
process.exit(if failed == 0 then 0 else 1)
