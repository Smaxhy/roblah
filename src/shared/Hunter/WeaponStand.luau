--[[
	A WEAPON THAT NOBODY HOLDS (BitLeveling): on a wall, a rack, in a barrel. It is the very model the city and
	the fights draw (Hunter/WeaponModels), as a unit of its own (attribute WeaponBase), so its meshes and its
	colours are laid on it like on any other (client/KitDresser). Never build plain bars for a blade: call this.

		WeaponStand.put(parent, id, at, opts) -> Model?      nil: no such weapon
			id      a gear id ("w_iron_mace_3+keen5") or a weapon's own ("iron_mace")
			at      its middle. +Y: the way its point looks; -Z: the way its flat side looks, out of the wall
			opts    hang = true    `at` is a hook: +Y is up, and its upper end is there. A blade hangs by its
			                       grip with the point down, an axe or a pole by its head
			        room           how far down from the hook it may reach: a longer one stands out over it
			        fine = true    all of its meshes (a picture looked at closely); else the lighter ones
			        plain = true   its family's parts: for a device that makes no meshes
			        name
		    A pair hangs crossed, a shield over the weapon that goes with it.
		WeaponStand.lengthOf(model) -> number                how long it is, end to end (attribute Long)
		WeaponStand.pick(n, opts) -> { ids }                 n that look well side by side, no family twice
			opts    seed, grade (1..6: the best among them; the others are near it), class,
			        set = "hang" (one hand's length) | "long" (great blades, poles) | "wall" (both, a
			        long one between two short ones)
		WeaponStand.choose(ids, n, opts) -> { ids }          n for a wall out of these (a shop's, your own):
			no family twice, nothing that doesn't hang (an orb, a book); the rest are pick's

	A RACK THE SERVER BUILDS carries only what hangs on it; every client that is near draws the weapons
	(client/WeaponRacks), so nothing of them is replicated:
		WeaponStand.rack(part, { { id, hook }, ... }, opts?)   hook: a CFrame in the part's own space
		                                                    opts: room, or lying = true: it lies across the
		                                                    wall, its middle there
		WeaponStand.fit(part, { hook }, what, opts?)        the same: chosen here (what: pick's opts, and
		                                                    ids: these first)
		WeaponStand.change(part, ids)                       a rack `fit` made, with these first now
		WeaponStand.best(ids, n) -> { ids }                 the strongest n of them
		WeaponStand.onRack(part) -> { { id = , at = CFrame in the world, hang = boolean, room = } }
]]

local WeaponStand = {}

WeaponStand.TAG = "WeaponRack"
WeaponStand.MOST = 8 -- on one rack

local V = Vector3.new
-- hung by the grip, the point (or the ball, or the chain) down; every other one by its head
local DOWN = {}
for _, f in { "sword", "katana", "odachi", "twinswords", "greatsword", "cleaver", "falchion", "rapier", "dagger", "daggers", "tanto", "sai", "spellblade", "flail", "whip", "chainblade", "hookswords", "karambit", "kunai", "bolas", "beads", "censer", "thurible", "sling", "claws", "katar" } do
	DOWN[f] = true
end

local mods: any = nil
local function hunter(): any
	if not mods then
		mods = {
			Weapons = require(script.Parent:WaitForChild("Weapons")) :: any,
			WeaponModels = require(script.Parent:WaitForChild("WeaponModels")) :: any,
		}
	end
	return mods
end

local function limb(model: Model, name: string, x: number)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = V(1, 2, 1)
	p.CFrame = CFrame.new(x, 0, 0)
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = model
	return p
end

-- what a weapon in the hand carries and one on a wall doesn't: what joins it to an arm, its swing's trail,
-- its sparks and its light
local LOOSE = { WeldConstraint = true, Weld = true, Motor6D = true, Trail = true, ParticleEmitter = true, PointLight = true, Beam = true }

-- where a hand's piece goes: its long way along `up`, its flat side to `out`, its middle at `at`
-- (its edge always to the same side: a row of them looks set out by somebody)
local function laid(wrist: BasePart, at: Vector3, up: Vector3, out: Vector3): CFrame
	local axis = wrist:GetAttribute("GripAxis") or V(0, 1, 0)
	local flat = wrist:GetAttribute("GripFlat") or V(1, 0, 0)
	local tip, tail = wrist:GetAttribute("GripTip") or 1, wrist:GetAttribute("GripTail") or 1
	local cf = wrist.CFrame
	local y = cf:VectorToWorldSpace(axis).Unit
	local z = cf:VectorToWorldSpace(flat)
	z = z - y * z:Dot(y)
	z = if z.Magnitude > 0.05 then z.Unit else (if math.abs(y.X) < 0.9 then V(1, 0, 0) else V(0, 0, 1)):Cross(y).Unit
	local edge = wrist:GetAttribute("GripEdge")
	if typeof(edge) == "Vector3" and cf:VectorToWorldSpace(edge):Dot(y:Cross(z)) < -0.05 then
		z = -z
	end
	local mid = cf.Position + y * ((tip - tail) / 2)
	local from = CFrame.fromMatrix(mid, y:Cross(z), y, z)
	local to = CFrame.fromMatrix(at, up:Cross(out), up, out)
	return to * from:Inverse()
end

function WeaponStand.put(parent: Instance?, id: string, at: CFrame, opts: any?): Model?
	local o = opts or {}
	local H = hunter()
	local base, stars, shiny, enchants = H.Weapons.parse(id)
	if not base then
		if not H.Weapons.byId[id] then
			return nil
		end
		base, stars, shiny, enchants = id, 1, false, nil
	end
	local model = Instance.new("Model")
	model.Name = o.name or "ShownWeapon"
	model:SetAttribute("Shown", id)
	if not o.fine then
		model:SetAttribute("SmallPicture", true)
	end
	if o.plain then
		model:SetAttribute("PlainWeapon", true)
	end
	limb(model, "Right Arm", 1.5)
	limb(model, "Left Arm", -1.5)
	local ok = pcall(function()
		H.WeaponModels.attach(model, base, stars, shiny)
		if enchants and #enchants > 0 then
			H.WeaponModels.enchant(model, enchants)
		end
	end)
	if not ok or model:GetAttribute("WeaponBase") == nil then
		model:Destroy()
		return nil
	end
	-- the pieces of each hand (known by the side of the body they came out on)
	local hands: { [string]: any } = {}
	for _, side in { "Right", "Left" } do
		local wrist = model:FindFirstChild("WeaponWrist" .. side)
		if wrist and wrist:IsA("BasePart") then
			hands[side] = { wrist = wrist, pieces = {} :: { BasePart }, long = (wrist:GetAttribute("GripTip") or 0) + (wrist:GetAttribute("GripTail") or 0) }
		end
	end
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") and (d:GetAttribute("WeaponPiece") or d:GetAttribute("WeaponPivot")) then
			local arm = H.WeaponModels.armOf(d)
			local side = if arm then (if arm.Name == "Left Arm" then "Left" else "Right") elseif d.CFrame.Position.X < 0 then "Left" else "Right"
			local hand = hands[side] or hands.Right or hands.Left
			if hand then
				table.insert(hand.pieces, d)
			end
		end
	end
	local two = hands.Right ~= nil and hands.Left ~= nil and #hands.Right.pieces > 0 and #hands.Left.pieces > 0
	local up, out = at.UpVector, at.LookVector
	local family = tostring(model:GetAttribute("WeaponFamily"))
	local shield = string.find(family, "shield") ~= nil or family == "buckler"
	local long = 0
	for _, hand in hands do
		if #hand.pieces > 0 then
			long = math.max(long, hand.long)
		end
	end
	local middle = at.Position
	if o.hang then
		local tall = long * (if two then 0.94 else 1)
		middle -= up * (tall / 2 - math.max(0, tall - (tonumber(o.room) or math.huge)))
		if DOWN[family] then
			up = -up
		end
	end
	for side, hand in hands do
		if #hand.pieces == 0 then
			continue
		end
		local way, mid = up, middle
		if two then
			-- (a pair is crossed; the shield lies over the weapon that goes with it)
			local s = if side == "Right" then 1 else -1
			if shield then
				if side == "Left" then
					mid += out * 0.45
				else
					way = (up + up:Cross(out) * 0.75).Unit
				end
			else
				way = (up + up:Cross(out) * (0.42 * s)).Unit
				mid += out * (0.12 * s) + up:Cross(out) * (if hand.long < 2.4 then 0.35 * s else 0)
			end
		end
		local move = laid(hand.wrist, mid, way, out)
		for _, p in hand.pieces do
			p.CFrame = move * p.CFrame
		end
	end
	-- (a deep one, a fist or a crossbow, comes forward: its back stays at the wall's face, never in it)
	local deep = 0
	for _, hand in hands do
		for _, p in hand.pieces do
			local c, size = p.CFrame, p.Size
			local half = math.abs(c.RightVector:Dot(out)) * size.X + math.abs(c.UpVector:Dot(out)) * size.Y + math.abs(c.LookVector:Dot(out)) * size.Z
			deep = math.max(deep, (at.Position - c.Position):Dot(out) + half / 2)
		end
	end
	if deep > 0.35 then
		for _, hand in hands do
			for _, p in hand.pieces do
				p.CFrame += out * (deep - 0.35)
			end
		end
	end
	for _, d in model:GetDescendants() do
		if LOOSE[d.ClassName] then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery, d.CastShadow = true, false, false, false, false
		end
	end
	for _, hand in hands do
		hand.wrist:Destroy()
	end
	for _, name in { "Right Arm", "Left Arm" } do
		local arm = model:FindFirstChild(name) :: BasePart?
		if arm then
			arm.CFrame = CFrame.new(at.Position)
		end
	end
	model:SetAttribute("Long", math.floor(long * 100 + 0.5) / 100)
	model.Parent = parent
	return model
end

function WeaponStand.lengthOf(model: Model): number
	return tonumber(model:GetAttribute("Long")) or 0
end

-- ── what hangs side by side ─────────────────────────────────────────────────
WeaponStand.SETS = {
	hang = { "sword", "axe", "katana", "mace", "falchion", "rapier", "cleaver", "hammer", "warpick", "flail", "tanto", "spellblade", "scepter", "dagger", "warclub" },
	long = { "greatsword", "spear", "halberd", "scythe", "odachi", "glaive", "trident", "greataxe", "warhammer", "staff", "lance", "bardiche" },
	slim = { "greatsword", "spear", "glaive", "trident", "halberd", "odachi" },
}
function WeaponStand.pick(n: number, opts: any?): { string }
	local o = opts or {}
	if o.set == "wall" then
		local long, short = {}, {}
		for i = 1, n do
			table.insert(if i % 3 == 2 then long else short, i)
		end
		local out = {}
		for set, at in { slim = long, hang = short } do
			local two = table.clone(o)
			two.set = set
			for k, id in WeaponStand.pick(#at, two) do
				out[at[k]] = id
			end
		end
		return out
	end
	local W = hunter().Weapons
	local best = math.clamp(math.floor(tonumber(o.grade) or 3), 1, 6)
	local s = math.floor(tonumber(o.seed) or 1) % 9973 + 17
	local function roll(k: number): number
		s = (s * 1103 + 12345) % 65521
		return s % k + 1
	end
	local fams = table.clone(WeaponStand.SETS[o.set or "hang"] or WeaponStand.SETS.hang)
	if o.class then
		-- (its own first; the rest of the wall is anybody's)
		table.sort(fams, function(a, b)
			local x, y = W.FAMILIES[a].class == o.class, W.FAMILIES[b].class == o.class
			if x ~= y then
				return x
			end
			return a < b
		end)
	else
		for i = #fams, 2, -1 do
			local k = roll(i)
			fams[i], fams[k] = fams[k], fams[i]
		end
	end
	local out = {}
	for i = 1, n do
		local fam = fams[(i - 1) % #fams + 1]
		local grade = math.max(1, best - (i + roll(2)) % 3)
		local near: any, off = nil, math.huge
		local seen = 0
		for _, w in W.list do
			if w.family == fam then
				local d = math.abs(w.grade - grade) + (if w.grade > best then 4 else 0)
				if d < off then
					near, off, seen = w, d, 1
				elseif d == off then
					seen += 1
					if roll(seen) == 1 then
						near = w
					end
				end
			end
		end
		if near then
			table.insert(out, near.id)
		end
	end
	return out
end

local HANGS: { [string]: boolean } = {}
local LONG: { [string]: boolean } = {}
for _, f in WeaponStand.SETS.long do
	LONG[f] = true
end
for _, set in WeaponStand.SETS do
	for _, f in set do
		HANGS[f] = true
	end
end
for _, f in { "axes", "twinswords", "daggers", "sai", "bow", "longbow", "recurve", "crossbow", "shield", "buckler", "towershield", "roundshield", "spikeshield", "shieldspear", "rod", "lotus", "hookswords" } do
	HANGS[f] = true
end
function WeaponStand.choose(ids: { string }, n: number, opts: any?): { string }
	local W = hunter().Weapons
	local out, seen, later = {}, {}, {}
	local short = opts and opts.set == "hang"
	for _, id in ids do
		local base = W.parse(id) or id
		local w = W.byId[base]
		if w and HANGS[w.family] and #out < n then
			-- (one of each kind; on a low wall a long one only when there's nothing else)
			if seen[w.family] or short and LONG[w.family] then
				table.insert(later, id)
			else
				seen[w.family] = true
				table.insert(out, id)
			end
		end
	end
	for _, id in later do
		if #out < n then
			table.insert(out, id)
		end
	end
	if #out < n then
		for _, id in WeaponStand.pick(n + #out, opts) do
			local w = W.byId[id]
			if #out < n and w and not seen[w.family] then
				seen[w.family] = true
				table.insert(out, id)
			end
		end
	end
	return out
end

-- ── a rack: what hangs on it is written on it ───────────────────────────────
function WeaponStand.rack(part: BasePart, list: { any }, opts: any?)
	local o = opts or {}
	local ids = {}
	part:SetAttribute("HangLying", if o.lying then true else nil)
	part:SetAttribute("HangRoom", o.room)
	for i = 1, WeaponStand.MOST do
		local e = list[i]
		if e then
			ids[i] = e[1]
			part:SetAttribute("HangAt" .. i, e[2])
		else
			part:SetAttribute("HangAt" .. i, nil)
		end
	end
	part:SetAttribute("Hang", table.concat(ids, "|"))
	if #ids > 0 and not part:HasTag(WeaponStand.TAG) then
		part:AddTag(WeaponStand.TAG)
	end
end
function WeaponStand.fit(part: BasePart, hooks: { CFrame }, what: any, opts: any?)
	local list = {}
	for i, id in WeaponStand.choose(what.ids or {}, #hooks, what) do
		list[i] = { id, hooks[i] }
	end
	WeaponStand.rack(part, list, opts)
	part:SetAttribute("HangGrade", what.grade)
	part:SetAttribute("HangSeed", what.seed)
end
function WeaponStand.change(part: BasePart, ids: { string })
	local hooks = {}
	for i = 1, WeaponStand.MOST do
		hooks[i] = part:GetAttribute("HangAt" .. i)
	end
	if #hooks > 0 then
		WeaponStand.fit(part, hooks, { ids = ids, set = "wall", grade = part:GetAttribute("HangGrade"), seed = part:GetAttribute("HangSeed") }, { room = part:GetAttribute("HangRoom") })
	end
end
function WeaponStand.best(ids: { string }, n: number): { string }
	local W = hunter().Weapons
	local rows = {}
	for i, id in ids do
		local base, stars, shiny = W.parse(id)
		if base then
			table.insert(rows, { id, W.power(base, stars or 1, shiny), i })
		end
	end
	table.sort(rows, function(a, b)
		if a[2] ~= b[2] then
			return a[2] > b[2]
		end
		return a[3] < b[3]
	end)
	local out = {}
	for i = 1, math.min(n, #rows) do
		out[i] = rows[i][1]
	end
	return out
end
function WeaponStand.onRack(part: BasePart): { any }
	local out = {}
	local text = part:GetAttribute("Hang")
	local hang, room = part:GetAttribute("HangLying") ~= true, part:GetAttribute("HangRoom")
	if type(text) == "string" then
		local i = 0
		for id in string.gmatch(text, "[^|]+") do
			i += 1
			local at = part:GetAttribute("HangAt" .. i)
			if typeof(at) == "CFrame" then
				table.insert(out, { id = id, at = part.CFrame * at, hang = hang, room = room })
			end
		end
	end
	return out
end

return WeaponStand
