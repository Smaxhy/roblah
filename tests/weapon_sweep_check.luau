--[[
	EVERY WEAPON'S EFFECTS, WHERE THEY SHOULD BE AND GONE WHEN THEY SHOULD BE (client/WeaponFx, HitFeel,
	SignatureFx, PurposeFx, BlowFx, FxSprites), on the effects' offline clock with the real weapon
	models (Hunter/WeaponKit), dressed in their meshes the way client/KitDresser does it, and as the
	plain blocks that show until then:
		lune run tests/weapon_sweep_check [-- --all]        (--all: every weapon, not one a family)
	The Hunter stands far from the middle of the world and turned aside, so an effect drawn at the
	origin, or the wrong way round, is a long way off. For each weapon: the plain chain's four blows,
	its heavy attack and its strings' ends, then:
	  - nothing starts further from the weapon, the body or what was struck than a blow could reach
	  - what leaves the weapon (a shot, a bolt) leaves its own mark: Muzzle, Focus, or its tip
	  - no picture is asked for that isn't there, and nothing is drawn twice in one place
	  - nothing white and big stays past two frames
	  - when it is over, all of it is gone: sprites, planes, borrowed parts, lights, trails
	  - and cut short, by putting the weapon away, swapping it, falling, or being taken into a Gate, the
	    trails stop at once, nothing is drawn across the way there, and nothing is left behind
	  - the flash as a weapon is drawn covers what is seen of it, not the blocks under a mesh; an
	    orb thrown leaves the blocks as hidden as they were
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local H = require("../tools/vfx/fx_harness")
local V, CF = roblox.Vector3.new, roblox.CFrame
local ALL = table.find(process.args, "--all") ~= nil
local ONLY: { [string]: boolean }? = nil -- (--only=kiln,plain_katana)
local MODES = { "meshes", "blocks" }
local PART, PARTS = 1, 1 -- (--part=2/4: that share of the list)
for _, a in process.args do
	local p1, p2 = string.match(a, "^%-%-part=(%d+)/(%d+)$")
	if p1 then
		PART, PARTS = tonumber(p1) :: number, tonumber(p2) :: number
	end
	local m = string.match(a, "^%-%-mode=(.+)$")
	if m then
		MODES = { m }
	end
	local ids = string.match(a, "^%-%-only=(.+)$")
	if ids then
		ONLY = {}
		for id in string.gmatch(ids, "[^,]+") do
			(ONLY :: any)[id] = true
		end
	end
end

-- (@lune/roblox knows no default for this one: 0 until set)
local LTM = {}
local function tag(p: any): string
	local id = p:GetAttribute("_ltm")
	if not id then
		id = tostring(math.random()) .. tostring(os.clock())
		p:SetAttribute("_ltm", id)
	end
	return id
end
for _, cls in { "Part", "MeshPart", "WedgePart", "CornerWedgePart" } do
	pcall(function()
		roblox.implementProperty(cls, "LocalTransparencyModifier", function(self)
			return LTM[self:GetAttribute("_ltm") or ""] or 0
		end, function(self, v)
			LTM[tag(self)] = v
		end)
	end)
end
local cleared = 0
pcall(function()
	roblox.implementMethod("Trail", "Clear", function()
		cleared += 1
	end)
end)

local fails = 0
local function check(ok: any, what: string, list: { string }?)
	print((if ok then "  ok    " else "  FAIL  ") .. what)
	if not ok then
		fails += 1
		for i = 1, math.min(#(list or {}), 12) do
			print("          " .. (list :: any)[i])
		end
		if list and #list > 12 then
			print("          and " .. #list - 12 .. " more")
		end
	end
end

local HOME = CF.new(140, 3, -90) * CF.Angles(0, math.rad(115), 0)
local LIMBS = { "HumanoidRootPart", "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local ORDER = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip", "Right Wrist", "Left Wrist", "Right Carry", "Left Carry" }
-- the parts where their joints put them, every frame
local function rigged(model: any)
	local limbs, rides, motors = {}, {}, {}
	for _, n in LIMBS do
		limbs[n] = model:FindFirstChild(n)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("WeldConstraint") or d:IsA("Weld") then
			local a, b = d.Part0, d.Part1
			if a and b then
				local child, host = b, a
				if limbs[b.Name] == b and limbs[a.Name] ~= a then
					child, host = a, b
				end
				if limbs[child.Name] ~= child then
					table.insert(rides, { child, host, host.CFrame:Inverse() * child.CFrame })
				end
			end
		elseif d:IsA("Motor6D") then
			motors[d.Name] = motors[d.Name] or {}
			table.insert(motors[d.Name], d)
		end
	end
	return function()
		for _, n in ORDER do
			for _, m in motors[n] or {} do
				if m.Part0 and m.Part1 and m.Enabled ~= false then
					m.Part1.CFrame = m.Part0.CFrame * m.C0 * m.C1:Inverse()
				end
			end
		end
		for _ = 1, 2 do
			for _, r in rides do
				if r[1].Parent and r[2].Parent then
					r[1].CFrame = r[2].CFrame * r[3]
				end
			end
			for n, ms in motors do
				if not table.find(ORDER, n) then
					for _, m in ms do
						if m.Part0 and m.Part1 then
							m.Part1.CFrame = m.Part0.CFrame * m.C0 * m.C1:Inverse()
						end
					end
				end
			end
		end
	end
end
-- as client/KitDresser leaves a live Hunter: a mesh over each of the design's pieces, its blocks unseen
local function dress(model: any)
	for _, p in model:GetChildren() do
		if p:GetAttribute("KitWeapon") then
			local m = roblox.Instance.new("MeshPart")
			m.Name = p.Name .. "Mesh"
			m.Size, m.CFrame, m.Color, m.Material = p.Size, p.CFrame, p.Color, p.Material
			local w = roblox.Instance.new("WeldConstraint")
			w.Part0, w.Part1 = p, m
			w.Parent = m
			m.Parent = model
		elseif p:GetAttribute("KitBlock") then
			p:SetAttribute("KitHidden", true)
			p.LocalTransparencyModifier = 1
		end
	end
end

if #MODES > 1 then
	-- (each on a world of its own)
	for _, m in MODES do
		local args = { "run", "tests/weapon_sweep_check", "--", "--mode=" .. m }
		for _, a in process.args do
			table.insert(args, a)
		end
		if not process.exec("lune", args, { stdio = "inherit" }).ok then
			fails += 1
		end
	end
	process.exit(if fails > 0 then 1 else 0)
end
for _, mode in MODES do
	print("== " .. mode)
	local h = H.new({ tier = "high" })
	local said = {}
	h.onWarn = function(t)
		if not string.find(t, "FxTextures", 1, true) then
			table.insert(said, t)
		end
	end
	h.onError = function(e)
		table.insert(said, tostring(e))
	end
	local shared = h.shared
	local PA, HF, WFX, SFX, PFX = h.optional("PlayerAnim"), h.optional("HitFeel"), h.optional("WeaponFx"), h.optional("SignatureFx"), h.optional("PurposeFx")
	local feel, grips = Loader.require(shared.Hunter.WeaponFeel), Loader.require(shared.Hunter.WeaponGrips)
	local Strings, Weapons = Loader.require(shared.Hunter.ComboStrings), Loader.require(shared.Hunter.Weapons)
	local Models = Loader.require(shared.Hunter.WeaponModels)
	PA.useGrips(grips)
	PA.useFeel(feel)
	PA.useStrings(Strings)
	PFX.use({ ComboStrings = Strings, WeaponGrips = grips })
	HF.use({ feel = feel, grips = grips, strings = Strings })
	HF.init({ me = 1, root = h.wrap(h.fxRoot) })
	HF.wire(PA)
	PA.PREDICT = false
	h.optional("FxTextures")
	local Tex, Stock = h.optional("FxTextures"), h.optional("FxShipped")
	-- every picture asked for: is it there
	local missing, asked, dupes = {}, {}, {}
	local S = h.FxSprites
	local who = "?"
	local rawEmit, rawPlane = S.emit, S.plane
	local born = {}
	local function note(tex: string, o: any, kind: string)
		asked[tex] = true
		-- (what Roblox's own pictures draw needs none of ours: client/FxShipped)
		if not (Tex.has(tex) or Stock.can(tex)) then
			missing[tex] = who
		end
		local p = o and o.at
		if p then
			local c = o.color
			local key = string.format("%s %s %.2f %.2f %.2f %s %s %s", kind, tex, p.X, p.Y, p.Z, if c then c:ToHex() else "-", tostring(o.rot), tostring(o.delay) .. tostring(o.vel) .. tostring(o.life))
			if born[key] == h.now() then
				dupes[who .. ": " .. kind .. " " .. tex] = true
			end
			born[key] = h.now()
		end
	end
	S.emit = function(tex, o)
		note(tex, o, "sprite")
		return rawEmit(tex, o)
	end
	S.plane = function(tex, o)
		note(tex, o, "plane")
		return rawPlane(tex, o)
	end

	-- which weapons
	local pick, had = {}, {}
	for _, w in Weapons.list do
		if mode == "blocks" and not (ONLY or ALL) and not feel.isKit(w.id) then
			continue -- (where they start is the same with or without the mesh: the kit's twelve are enough)
		end
		if (ONLY and ONLY[w.id]) or (not ONLY and (ALL or feel.isKit(w.id) or not had[w.family])) then
			had[w.family] = true
			table.insert(pick, w)
		end
	end
	if PARTS > 1 then
		local some = {}
		for i, w in pick do
			if (i - 1) % PARTS + 1 == PART then
				table.insert(some, w)
			end
		end
		pick = some
	end
	local KitOf = Loader.require(shared.Hunter.WeaponKit)
	local far, left, white, muzzle, late, across, ghost, orb = {}, {}, {}, {}, {}, {}, {}, {}
	local n, blows = 0, 0

	-- (the arc against the blade itself: never drawn before the weapon is there, half of it as it lands)
	local ahead, arcs = {}, 0
	local Blow = h.optional("BlowFx")
	local wasHead = Blow.bladeHead
	Blow.bladeHead = function(cf, span, hit, k, blade)
		local f = wasHead(cf, span, hit, k, blade)
		arcs += 1
		local said, tag = false, who
		return function(age: number): number
			local ok, d = pcall(blade)
			local at = f(age)
			if ok and d and not said and age < hit * 0.9 and at > 0.05 then
				-- (how far the blade still has to come, against how far round the arc's end is)
				local x, y = d:Dot(cf.LookVector), d:Dot(cf.UpVector:Cross(cf.LookVector))
				local a = math.deg(math.atan2(y, x))
				local lead = (at - 0.5) * span - a
				lead = (lead + 180) % 360 - 180
				if lead > 12 then
					said = true
					table.insert(ahead, string.format("%s: %.0f degrees", tag, lead))
				end
			elseif not ok and not said then
				said = true
				table.insert(ahead, tag .. ": the blade can't be read")
			end
			return at
		end
	end

	local model, body, place, t, target
	local moved: any = nil
	local function setUp(w: any)
		h.reset()
		table.clear(born)
		h.camera.CFrame = h.lookAt((HOME * CF.new(10, 6, 9)).Position, HOME.Position)
		local proxy = h.rig(w.id, nil, 3)
		model = h.unwrap(proxy)
		local shift = HOME * CF.new(0, 3, 0):Inverse()
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.CFrame = shift * d.CFrame
			end
		end
		place = rigged(model)
		if mode == "meshes" then
			dress(model)
			place = rigged(model)
		end
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum then
			pcall(function()
				hum.MaxHealth, hum.Health = 100, 100
			end)
		end
		body = proxy
		h.casterModel = proxy
		h.player = { Character = proxy, UserId = 1 }
		t = PA.attach(proxy)
		t.sim = { fwd = 0, side = 0, vy = 0, yaw = 0, grounded = true }
		model:SetAttribute("Blocking", false)
		return proxy
	end
	local seen: { [string]: number } = {}
	-- where something is drawn against where it may be
	local function look(o: any)
		for _, e in S.live() do
			local at = if e.pos then V(e.pos[1], e.pos[2], e.pos[3]) else V(e.cf[1], e.cf[2], e.cf[3])
			local root = model:FindFirstChild("HumanoidRootPart")
			local gap = (at - HOME.Position).Magnitude
			local L = (target - HOME.Position)
			local along = math.clamp((at - HOME.Position):Dot(L.Unit), 0, L.Magnitude)
			local off = (at - (HOME.Position + L.Unit * along)).Magnitude
			if o.to then
				-- (taken away: nothing between there and here)
				if gap > 26 and (at - o.to).Magnitude > 26 then
					table.insert(across, string.format("%s: %s %.0f from where it was", who, e.tex, gap))
				end
			elseif off > (o.reach or 15) then
				far[string.format("%s: %s %.0f studs off", who, e.tex, off)] = true
			end
			local c = e.color
			if math.min(c[1], c[2], c[3]) > 0.93 and e.size > 3.4 and e.alpha > 0.45 and not e.dark then
				local key = string.format("%s %s %.1f %.1f %.1f", who, e.tex, at.X, at.Y, at.Z)
				seen[key] = (seen[key] or 0) + 1
				if seen[key] == 4 then
					table.insert(white, string.format("%s: %s, %.1f wide", who, e.tex, e.size))
				end
			end
			local _ = root
		end
		for _, d in h.workspace:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.95 and not d:IsDescendantOf(h.unwrap(model)) then
				local c = d.CFrame.Position
				if c.Magnitude < 1 and d.Size.Magnitude > 0.2 then
					far[who .. ": a part at the world's middle (" .. d.Name .. ")"] = true
				end
			elseif d:IsA("Beam") and d.Enabled and d.Attachment0 and d.Attachment0.Parent then -- (one that is off is a spare: client/FxShipped keeps them)
				local vis = false
				for _, k in d.Transparency.Keypoints do
					vis = vis or k.Value < 0.9
				end
				local p = (d.Attachment0.Parent.CFrame * d.Attachment0.CFrame).Position
				if vis and not o.to and (p - HOME.Position).Magnitude > (target - HOME.Position).Magnitude + 16 then
					far[string.format("%s: a line starts %.0f studs off", who, (p - HOME.Position).Magnitude)] = true
				end
			end
		end
	end
	local function run(seconds: number, o: any?)
		local stop = h.now() + seconds
		local k = 0
		while h.now() < stop - 1e-6 do
			h.advance(h.now() + math.min(1 / 60, stop - h.now()))
			if not (o and o.still) then
				t.combatUntil = PA.clock() + 5
				PA.step(1 / 60)
				place()
			end
			k += 1
			if o and o.watch and k % 2 == 1 then
				look(o)
			end
		end
	end
	local function trailsLit(m: any): boolean
		for _, d in m:GetDescendants() do
			if d:IsA("Trail") and d.Enabled then
				return true
			end
		end
		return false
	end
	local function leftovers(what: string)
		local L = h.live()
		local bits = {}
		for _, f in { "pooledParts", "sprites", "planes", "lightsOn", "spotsOn", "rigs", "loose" } do
			if (L[f] or 0) > 0 then
				table.insert(bits, L[f] .. " " .. f)
			end
		end
		if S.counts().trails > 0 then
			table.insert(bits, S.counts().trails .. " sprite trails")
		end
		if #bits > 0 then
			table.insert(left, who .. " " .. what .. ": " .. table.concat(bits, ", "))
		end
	end

	for _, w in pick do
		n += 1
		who = w.id
		local g = grips.of(w.family)
		local reach = math.min(grips.hitbox(w.family, false) - 2.6, 6)
		if g.ranged then
			reach = 16
		end
		setUp(w)
		target = (HOME * CF.new(0, 0, -reach)).Position
		run(0.5)
		local ldir = HOME.LookVector
		local function land(node: any, move: any, step: number?, heavy: boolean, beat: number, last: boolean)
			local el = Weapons.elementFor(w.id) or "none"
			if g.ranged and not (move and move.near) then
				local from = WFX.muzzleOf(body)
				local mark = model:FindFirstChild("Muzzle", true) or model:FindFirstChild("Focus", true)
				if not from then
					table.insert(muzzle, who .. ": no place to shoot from")
				elseif mark then
					local at = (mark.Parent.CFrame * mark.CFrame).Position
					if (at - from).Magnitude > 0.05 then
						table.insert(muzzle, string.format("%s: it leaves %.1f studs off its mark", who, (at - from).Magnitude))
					end
				end
				if from and (from - HOME.Position).Magnitude > 7.5 then
					table.insert(muzzle, string.format("%s: it shoots from %.1f studs away", who, (from - HOME.Position).Magnitude))
				end
				from = from or HOME.Position
				if move and not move.heal then
					PFX.shot(body, from, target, { string = move.id, beat = beat, element = el, player = 1 })
				elseif not move then
					SFX.shot(body, from, target, { heavy = heavy, element = el, player = 1 })
				end
			end
			HF.landed({ node = node, move = move and move.id, beat = beat, closing = last, at = { HOME.Position.X, 3, HOME.Position.Z }, dir = { ldir.X, 0, ldir.Z }, targets = { { target.X, target.Y, target.Z } }, ids = { 0 }, marks = { "" }, combo = step, heavy = heavy, hit = true, element = el, power = 1, player = 1 })
		end
		local function blow(b: any, upTo: number?)
			local node = if type(b) == "string" and b ~= "H" then b else nil
			local move = node and Strings.at(w.family, node, 1, w.id)
			local heavy = b == "H"
			local step = if node or heavy then nil else b
			PA.swing(body, { node = node, combo = step, heavy = heavy, element = w.element })
			local clip = t.swing.clip
			if upTo then
				run(clip.strike + (clip.hit - clip.strike) * upTo, { watch = true })
				return clip
			end
			local began = h.now()
			local hits = if move then move.hits else { { clip.hit, 1 } }
			for i, x in hits do
				local wait = x[1] - (h.now() - began)
				if wait > 0.001 then
					run(wait, { watch = true })
				end
				land(node, move, step, heavy, i, i == #hits)
			end
			run(0.4, { watch = true })
			blows += 1
			return clip
		end
		local list: { any } = if ALL then { 1, "H", "HH" } else { 1, 2, 4, "H", "LH", "LLH", "LLLH", "HH" }
		for _, b in list do
			who = w.id .. " " .. tostring(b)
			blow(b)
			run(0.5)
		end
		-- the wall behind it, and the last of the light on the floor
		who = w.id
		run(3)
		leftovers("after its blows")
		if trailsLit(model) then
			table.insert(left, who .. ": its trail stays on")
		end
		if mode == "meshes" then
			-- (an orb is out and back by now: is every block still unseen)
			for _, p in model:GetChildren() do
				if p:GetAttribute("KitHidden") and p.LocalTransparencyModifier < 1 then
					table.insert(orb, who .. ": " .. p.Name .. " shows over its mesh")
					break
				end
			end
		end
		-- drawn
		if n % 4 == 1 or feel.isKit(w.id) then
			local before = {}
			for _, c in h.fxRoot:GetChildren() do
				before[c] = true
			end
			WFX.equip(body, { parent = h.wrap(h.fxRoot), sound = false })
			local covers = 0
			for _, c in h.fxRoot:GetChildren() do
				if c.Name == "FxGhost" then
					covers += 1
					local wd = c:FindFirstChildOfClass("WeldConstraint")
					local over = wd and wd.Part0
					if not over or over:GetAttribute("KitHidden") or over.Transparency >= 0.9 then
						table.insert(ghost, who .. ": a flash over " .. (if over then over.Name else "nothing") .. ", which isn't seen")
						break
					end
				end
			end
			if covers == 0 then
				table.insert(ghost, who .. ": no flash as it is drawn")
			end
			run(2)
			leftovers("after being drawn")
		end
		-- cut short: four ways
		if n % 3 == 1 or feel.isKit(w.id) then
			for _, how in { "put away", "swapped", "fallen", "into a Gate" } do
				setUp(w)
				run(0.3)
				who = w.id .. " " .. how
				blow(if n % 2 == 0 then "H" else 4, 0.6)
				local to = nil
				local at0 = cleared
				if how == "put away" then
					Models.sheathe(body, true)
				elseif how == "swapped" then
					Models.attach(body, if w.id == "plain_katana" then "mana_staff" else "plain_katana", 1)
					PA.release(body)
					PA.attach(body)
					place = rigged(model)
				elseif how == "fallen" then
					local hum = model:FindFirstChildOfClass("Humanoid")
					pcall(function()
						hum.Health = 0
					end)
				else
					to = V(HOME.Position.X + 420, 60, HOME.Position.Z - 300)
					for _, d in model:GetDescendants() do
						if d:IsA("BasePart") then
							d.CFrame = CF.new(to - HOME.Position) * d.CFrame
						end
					end
				end
				run(0.05, { still = how ~= "into a Gate" })
				if trailsLit(model) then
					table.insert(late, who .. ": the trail is still on")
				end
				if S.counts().trails > 0 and how ~= "into a Gate" then
					table.insert(late, who .. ": it still drops light")
				end
				local _ = at0
				run(0.5, { watch = true, to = to or HOME.Position, still = how ~= "into a Gate" })
				run(3, { still = true })
				leftovers("")
				PA.release(body)
			end
		end
		PA.release(body)
	end
	local function keys(m: any): { string }
		local out = {}
		for k in m do
			table.insert(out, tostring(k))
		end
		table.sort(out)
		return out
	end
	print(string.format("  %d weapons, %d blows, %d pictures used", n, blows, #keys(asked)))
	check(#said == 0, "none of it goes wrong", said)
	check(next(far) == nil, "everything is drawn at the weapon, the Hunter or what was struck", keys(far))
	check(#muzzle == 0, "what is shot leaves the weapon", muzzle)
	local gone = {}
	for k, v in missing do
		table.insert(gone, k .. " (" .. v .. ")")
	end
	check(#gone == 0, "every picture it asks for is there", gone)
	check(next(dupes) == nil, "nothing is drawn twice in one place", keys(dupes))
	check(#white == 0, "nothing white and big outlives its flash", white)
	check(#ahead == 0 and arcs > 0, string.format("no arc runs ahead of its blade (%d arcs)", arcs), ahead)
	check(#left == 0, "and all of it is gone afterwards", left)
	check(#late == 0, "cut short, its trails stop at once", late)
	check(#across == 0, "nothing is drawn across the way into a Gate", across)
	check(#ghost == 0, "the flash as it is drawn covers what is seen of it", ghost)
	check(#orb == 0, "and no block shows through its mesh afterwards", orb)
	local _ = KitOf
end
print("")
if fails > 0 then
	print("weapon_sweep_check: " .. fails .. " FAILED")
	process.exit(1)
end
print("weapon_sweep_check: every weapon's effects are where they should be, and gone after")
