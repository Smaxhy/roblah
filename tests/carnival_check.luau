--[[
	THE NIGHT CARNIVAL, CHECKED (the art pack in tools/blender/sources/carnival and all that was made of it):
		lune run tests/carnival_check [bodies attacks items ...]
	  bodies   every creature builds, stands on the floor, has every joint the pack names, a page in the
	           Bestiary, and moves each of its joints in some pose
	  attacks  all 56: each lands exactly in the shape its mark shows (people stood in it, on its edge and
	           beside it), as long after the mark as it says, and can be drawn
	  items    the six weapons and the four worn things: whose they are, how often they fall, their models
	           with and without meshes, where they sit in the hand and on the body, what each does
	(on the live server: tests/carnival_live_check)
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

section("items", function()
	local Items = Loader.require(shared.Hunter.CarnivalItems)
	local Weapons = Loader.require(shared.Hunter.Weapons)
	local WeaponTraits = Loader.require(shared.Hunter.WeaponTraits)
	local WeaponKit = Loader.require(shared.Hunter.WeaponKit)
	local SolidKit = Loader.require(shared.Hunter.SolidKit)
	local Accessories = Loader.require(shared.Hunter.Accessories)
	local Wearables = Loader.require(shared.Hunter.Wearables)
	local Garb = Loader.require(shared.Hunter.Garb)
	local GarbWedges = Loader.require(shared.Hunter.GarbWedges)
	local R6Rig = Loader.require(shared.Hunter.R6Rig)
	local Looks = Loader.require(shared.Hunter.Looks)
	-- whose they are
	do
		local doc = { paperfang = "stubbit", interval = "vesperlace", downbeat = "drub", antlerbow = "giltstride", pipeburst = "hushpipe", paradehook = "votive",
			wr_borrowed_grin = "last_guest", wr_night_pin = "wickskate", wr_bellcrown = "tollbelly", wr_mothmantle = "selvage" }
		local bad, n = {}, 0
		for item, kind in doc do
			n += 1
			local d = Items.DROPS[kind]
			if not d or d.item ~= item then
				table.insert(bad, kind .. " does not carry " .. item)
			elseif not (Weapons.byId[item] or Wearables.byId[item]) then
				table.insert(bad, item .. " is no item of the game")
			end
		end
		for kind in Items.DROPS do
			n -= 1
			if not Monsters.DEFS[kind] then
				table.insert(bad, kind .. " is no creature")
			end
		end
		check(#bad == 0 and n == 0, "ten creatures carry the ten things the pack gives them", join(bad))
	end
	-- how often: the shares themselves, by a die that walks through all of its places
	do
		local bad = {}
		local rank = {}
		for _, r in Kin.ROWS do
			rank[r[1]] = r[3]
		end
		for kind, d in Items.DROPS do
			for _, elite in { false, true } do
				local got, turns = 0, 20000
				for i = 1, turns do
					if Items.roll(kind, function()
						return (i - 0.5) / turns
					end, elite) == d.item then
						got += 1
					end
				end
				local want = d.chance * (if elite then Items.BIG else 1)
				if math.abs(got / turns - want) > 1e-3 then
					table.insert(bad, string.format("%s: %.4f, not %.4f", kind, got / turns, want))
				end
			end
			local big = kind == "tollbelly" or kind == "votive" or kind == "last_guest"
			if d.chance > (if big then 0.12 else 0.015) or d.chance < 0.004 then
				table.insert(bad, kind .. ": " .. d.chance .. " is not fair")
			end
			if not big and d.chance > 0.013 - 0.0008 * (rank[kind] or 1) + 0.001 then
				table.insert(bad, kind .. ": too often for its rank")
			end
		end
		check(#bad == 0 and Items.roll("orc", function()
			return 0
		end) == nil, "each falls as often as it says: about one kill in a hundred, one mid-boss in fifteen, one Guest in ten", join(bad))
	end
	-- the weapons
	for _, row in Items.LIST do
		local w = Weapons.byId[row.id]
		local bad = {}
		if w.name ~= row.name or w.family ~= row.family or not w.gate then
			table.insert(bad, "the row")
		end
		local t = WeaponTraits.of(row.id)
		if not t or t.id ~= Items.TRAIT_OF[row.id] or not w.named then
			table.insert(bad, "no trait or no passive of its own")
		end
		if Weapons.sold(w) or w.price or Weapons.PLACE.carnival then
			table.insert(bad, "a shop sells it, or it lies in a hoard")
		end
		local design = WeaponKit.of(w)
		if not design or design ~= WeaponKit.design(row.id) then
			table.insert(bad, "no model of its own")
		end
		-- in the hand; and as it's drawn where a place may not build meshes: never a few plain boxes
		local rig = R6Rig.build(table.clone(Looks.DEFAULT), { weapon = { base = row.id, stars = 2, shiny = false }, npc = true, class = w.class, rank = 4 })
		local pieces, near, solids, bare = {}, math.huge, 0, 0
		for _, p in rig:GetDescendants() do
			if p:IsA("BasePart") and p:GetAttribute("KitPiece") and string.find(p:GetAttribute("KitPiece"), row.id, 1, true) then
				table.insert(pieces, p)
				for _, side in { "Right Arm", "Left Arm" } do
					local q = rig:FindFirstChild(side).CFrame:PointToObjectSpace(p.CFrame.Position) - V(0, -1, 0)
					near = math.min(near, q.Magnitude)
				end
			end
		end
		local shapes = {}
		for _, p in pieces do
			local lead, known = SolidKit.arm(p, "full")
			if lead then
				for _, q in { lead, table.unpack(lead:GetDescendants()) } do
					if q:IsA("BasePart") then
						solids += 1
						shapes[if q:IsA("WedgePart") then "Wedge" elseif q:IsA("Part") then q.Shape.Name else q.ClassName] = true
					end
				end
			elseif not known then
				bare += 1
			end
		end
		if #pieces < 3 then
			table.insert(bad, #pieces .. " pieces in the hand")
		elseif near > 1.2 then
			table.insert(bad, string.format("its nearest piece is %.1f studs from the hand", near))
		end
		if solids < 15 or bare > 0 or not (shapes.Wedge or shapes.Cylinder or shapes.CornerWedgePart) then
			table.insert(bad, solids .. " shapes without meshes, " .. bare .. " pieces with none")
		end
		check(#bad == 0, string.format("%s (%s, %s): %d pieces, %d shapes without meshes; %s", row.name, ("EDCBAS"):sub(row.grade, row.grade), row.family, #pieces, solids, t and t.name or "-"), join(bad))
	end
	-- the worn things
	local at = { x_borrowed_grin = { "Head", V(0, 0, -0.65), 0.35 }, x_bellcrown = { "Head", V(0, 0.6, 0), 0.45 }, x_night_pin = { "Torso", V(-0.5, 0.35, -0.65), 0.4 }, x_mothmantle = { "Torso", V(0, 0.35, 0.75), 0.4 } }
	for _, row in Items.PIECES do
		local bad = {}
		local def = Wearables.byId["wr_" .. row[1]]
		if not def or def.name ~= row[2] or def.slot ~= row[3] then
			table.insert(bad, "no wearable of the game")
		end
		local want = at[row[10]]
		local look = table.clone(Looks.DEFAULT)
		look.accessories = { "acc_" .. row[10] }
		local rig = R6Rig.build(look, { weapon = false, npc = true })
		local limb = rig:FindFirstChild(want[1])
		local n, slots, lo, hi = 0, {}, V(9, 9, 9), V(-9, -9, -9)
		for _, p in rig:GetDescendants() do
			local g = p:IsA("BasePart") and p:GetAttribute("GarbMesh")
			if type(g) == "string" and g:sub(1, #row[10] + 1) == row[10] .. "." then
				n += 1
				slots[g:sub(#row[10] + 2):gsub("~.*", "")] = true
				local c = limb.CFrame:ToObjectSpace(p.CFrame)
				for sx = -1, 1, 2 do
					for sy = -1, 1, 2 do
						for sz = -1, 1, 2 do
							local q = c * V(p.Size.X / 2 * sx, p.Size.Y / 2 * sy, p.Size.Z / 2 * sz)
							lo, hi = V(math.min(lo.X, q.X), math.min(lo.Y, q.Y), math.min(lo.Z, q.Z)), V(math.max(hi.X, q.X), math.max(hi.Y, q.Y), math.max(hi.Z, q.Z))
						end
					end
				end
				local shape = GarbWedges.row((g:gsub("~.*", "")))
				if not shape or #shape < 4 then
					table.insert(bad, g .. " has no shape for a place without meshes")
				end
			end
		end
		local mid = (lo + hi) / 2
		if n < 3 then
			table.insert(bad, n .. " pieces on the body")
		elseif (mid - want[2]).Magnitude > want[3] then
			table.insert(bad, string.format("sits at %.2f %.2f %.2f of the %s", mid.X, mid.Y, mid.Z, want[1]))
		end
		-- (it touches what it's worn on: half a head or half a chest away at the most)
		local gap = V(math.max(lo.X - 0.9, -hi.X - 0.9, 0), math.max(lo.Y - (if want[1] == "Head" then 0.6 else 1), 0), math.max(lo.Z - 0.62, -hi.Z - 0.62, 0))
		if gap.Magnitude > 0.12 then
			table.insert(bad, string.format("floats %.2f studs off", gap.Magnitude))
		end
		check(#bad == 0, string.format("%s: %d pieces, on the %s", row[2], n, want[1]:lower()), join(bad))
	end
end)

print(string.format("the night carnival: %d checks, %d failed", passed + failed, failed))
process.exit(if failed == 0 then 0 else 1)
