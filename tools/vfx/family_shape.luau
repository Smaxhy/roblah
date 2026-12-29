--[[
	A KIND'S SHAPE, AND HOW ALIKE TWO KINDS ARE (for tools/vfx/family_audit and
	tests/unique_models_check). Given Hunter/Monsters (built on @lune/roblox instances):

		Shape.of(Monsters, kind) -> { pieces = { [name] = count }, cells = { [key] = count }, n = parts }
		Shape.similar(a, b)       -> overlap 0..1 of the two shapes, and whether they are made of the
		                             same pieces (neither has a piece the other lacks)
		Shape.audit(Monsters)     -> every pair in every family, the too-alike ones, each family's closest

	A shape leaves out colour, material and the kind's size: each visible part is its name (digits
	off), its shape, its size and its place in the root's space, both over the kind's size, rounded.
	So a recolour, or the same body scaled up, has the same shape as the kind it copies.
]]
local Shape = {}

Shape.THRESHOLD = 0.8 -- (an overlap at or over this, of the same pieces, is a recolour or a resize)

local function q(x: number, step: number): number
	return math.floor(x / step + 0.5)
end

function Shape.of(Monsters: any, kind: string): any
	local model = Monsters.build(kind)
	local d = Monsters.DEFS[kind]
	local s = d.size
	local root = model.PrimaryPart
	local origin = root.CFrame
	local pieces, cells, n = {}, {}, 0
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and (p.Transparency < 0.95) then
			n += 1
			local name = string.gsub(p.Name, "%d+$", "")
			pieces[name] = (pieces[name] or 0) + 1
			local shape = if p:IsA("Part") then p.Shape.Name else p.ClassName
			local rel = origin:Inverse() * p.CFrame
			local sz = p.Size / s
			local at = rel.Position / s
			local key = string.format("%s|%s|%d,%d,%d|%d,%d,%d", name, shape, q(sz.X, 0.25), q(sz.Y, 0.25), q(sz.Z, 0.25), q(at.X, 0.5), q(at.Y, 0.5), q(at.Z, 0.5))
			cells[key] = (cells[key] or 0) + 1
		end
	end
	model:Destroy()
	return { pieces = pieces, cells = cells, n = n }
end

-- the overlap of two shapes (shared parts over all parts, counting repeats), and whether they are
-- made of the same pieces
function Shape.similar(a: any, b: any): (number, boolean)
	local inter, union = 0, 0
	local keys = {}
	for k in a.cells do
		keys[k] = true
	end
	for k in b.cells do
		keys[k] = true
	end
	for k in keys do
		local x, y = a.cells[k] or 0, b.cells[k] or 0
		inter += math.min(x, y)
		union += math.max(x, y)
	end
	local same = true
	for k in a.pieces do
		if not b.pieces[k] then
			same = false
		end
	end
	for k in b.pieces do
		if not a.pieces[k] then
			same = false
		end
	end
	return if union > 0 then inter / union else 1, same
end

function Shape.audit(Monsters: any): any
	local shapes = {}
	for _, kind in Monsters.ORDER do
		shapes[kind] = Shape.of(Monsters, kind)
	end
	local res = { kinds = #Monsters.ORDER, families = #Monsters.FAMILY_ORDER, pairs = 0, alike = {}, closest = {}, all = {}, threshold = Shape.THRESHOLD }
	for _, fam in Monsters.FAMILY_ORDER do
		local list = Monsters.FAMILIES[fam]
		local best = nil
		for i = 1, #list do
			for j = i + 1, #list do
				local a, b = list[i], list[j]
				local sim, same = Shape.similar(shapes[a], shapes[b])
				res.pairs += 1
				local row = { family = fam, a = a, b = b, sim = sim, same = same }
				table.insert(res.all, row)
				if same and sim >= Shape.THRESHOLD then
					table.insert(res.alike, row)
				end
				-- (the closest: the same pieces first, then the overlap)
				local score = sim + (if same then 1 else 0)
				if not best or score > best.score then
					best = { family = fam, a = a, b = b, sim = sim, same = same, score = score }
				end
			end
		end
		if best then
			table.insert(res.closest, best)
		end
	end
	return res
end

return Shape
