--[[
	WHAT'S WORN OVER THE CLOTHES SITS ON THEM: a brooch on the coat's front or on a T-shirt's, a bracelet round
	the sleeve that's there, a pouch on the skirt's side. Every jewel and bag was modelled for one shirt, and
	over a robe or a suit of armour it was inside (worn, paid for, and never seen), over a T-shirt it hung in
	the air.

		GarbFit.note(ctx, limb, name, fem, extra, shift)    Hunter/Garb tells it each piece it puts on
		GarbFit.fit(ctx, limb, names, spot) -> Vector3?, Vector3?    the shift and the scale for these pieces
		                                            (an accessory's, together) worn at `spot`; nil: as modelled

	It reads Hunter/GarbDepths (tools/avatar/garb_depths.luau): for each side of a limb, how far out the
	clothes stand and how far in the jewel reaches, a fifth of a stud a place.
]]
local GarbFit = {}
local V = Vector3.new
GarbFit.GAP = 0.015 -- (studs between the cloth and what lies on it)
local UNIT, ROWS = 0.03, 12

local depths: any = nil
local function table_(): any
	if depths == nil then
		local ok, d = pcall(function()
			return (require :: any)(script.Parent:WaitForChild("GarbDepths"))
		end)
		depths = if ok then d else {}
	end
	return depths
end
local read: { [string]: { number } } = {} -- (a map's text -> its depths, 0 where there's nothing)
local function decode(text: string): { number }
	local m = read[text]
	if not m then
		m = {}
		local i = 1
		while i <= #text do
			local b, many = string.byte(text, i), 1
			if b == 35 then
				-- ("#", how many, which)
				many, b = string.byte(text, i + 1), string.byte(text, i + 2)
				many = (if many == 39 then 92 else many) - 40
				i += 2
			end
			local d = if b == 33 then 0 else ((if b == 39 then 92 else b) - 40) * UNIT
			for _ = 1, many do
				table.insert(m, d)
			end
			i += 1
		end
		read[text] = m
	end
	return m
end
local function mapOf(name: string, fem: boolean, side: string): { number }?
	local t = table_()
	local e = (if fem then t[name .. "~f"] else nil) or t[name]
	return if e and e[side] then decode(e[side]) else nil
end

function GarbFit.note(ctx: any, limb: string, name: string, fem: boolean, extra: Vector3, shift: Vector3)
	local first = string.sub(name, 1, 2)
	if first == "j_" or first == "b_" or first == "x_" then
		return
	end
	ctx.layers = ctx.layers or {}
	local l = ctx.layers[limb]
	if not l then
		l = {}
		ctx.layers[limb] = l
	end
	table.insert(l, { name = name, fem = fem, extra = extra, shift = shift })
end

local SIGN = { F = V(0, 0, -1), B = V(0, 0, 1), R = V(1, 0, 0), L = V(-1, 0, 0) }
-- how far out the clothes stand at each place of a side (rows: a leg's, seen from the hip, are ten up)
local function outer(ctx: any, limb: string, side: string, rows: number?, add: number?, into: { number }?): { number }
	local out = into or {}
	local cols = if limb == "Torso" and (side == "F" or side == "B") then 8 else 3
	for _, l in (ctx.layers or {})[limb] or {} do
		local m = mapOf(l.name, l.fem, side)
		if m then
			local axis = SIGN[side]
			local k = math.abs(l.extra:Dot(axis))
			local s = l.shift:Dot(axis) + (add or 0)
			for i, d in m do
				local at = i + (rows or 0) * cols
				if d > 0 and at >= 1 and at <= ROWS * cols then
					out[at] = math.max(out[at] or 0, d * k + s)
				end
			end
		end
	end
	return out
end
-- how much further out it must come on this side (less than 0: it hangs in the air), and how deep it is there
local function need(ctx: any, limb: string, names: { string }, side: string, most: number?): (number?, number)
	local cloth = outer(ctx, limb, side)
	if limb == "Torso" and (side == "R" or side == "L") then
		-- (a skirt's or a coat's tails hang from there on)
		cloth = outer(ctx, if side == "R" then "Right Leg" else "Left Leg", "R", 10, 0.5, cloth)
	elseif limb == "Torso" and side == "F" then
		for leg, from in { ["Left Leg"] = 0, ["Right Leg"] = 5 } do
			for i, d in outer(ctx, leg, "F", 10) do
				local at = (i - 1) // 3 * 8 + from + (i - 1) % 3 + 1
				cloth[at] = math.max(cloth[at] or 0, d)
			end
		end
	end
	local fem = ctx.body ~= nil and ctx.body.fem == true and limb == "Torso"
	local list = {}
	for _, name in names do
		for i, d in mapOf(name, fem, side) or {} do
			if d > 0 and (cloth[i] or 0) > 0 then
				table.insert(list, { cloth[i] + GarbFit.GAP - d, d })
			end
		end
	end
	if #list == 0 then
		return nil, 0
	end
	table.sort(list, function(a, b)
		return a[1] < b[1]
	end)
	-- (what covers a good part of a side sits on most of it, not on its one highest fold)
	local e = list[if #list > 6 then math.ceil(#list * (most or 0.85)) else #list]
	return e[1], e[2]
end
-- (something that goes round: as wide as what's in it, and where that is. a, b: the sides the axis comes
-- out of at its - and its + end) -> the scale along it and the shift
local function round_(ctx: any, limb: string, names: { string }, a: string, b: string, most: number?): (number, number)
	local n1, d1 = need(ctx, limb, names, a, most)
	local n2, d2 = need(ctx, limb, names, b, most)
	if n1 and n2 then
		local k = math.clamp((d1 + n1 + d2 + n2) / math.max(d1 + d2, 0.1), 0.86, 1.7)
		return k, math.clamp(((d2 + n2) - (d1 + n1) - (d2 - d1) * k) / 2, -0.4, 0.4)
	elseif n1 or n2 then
		local n, d = n1 or n2 or 0, if n1 then d1 else d2
		return math.clamp((d + n) / math.max(d, 0.1), 0.86, 1.7), 0
	end
	return 1, 0
end

local RING = { wrist = true, hand = true, band = true, ankle = true, thigh = true, waist = true, rig = true }
function GarbFit.fit(ctx: any, limb: string, names: { string }, spot: string): (Vector3?, Vector3?)
	if not ctx.layers then
		return nil, nil
	end
	if spot == "chest" or spot == "neck" then
		local n = need(ctx, limb, names, "F")
		return if n then V(0, 0, -math.clamp(n, -0.16, 0.7)) else nil, nil
	elseif spot == "pack" then
		local n = need(ctx, limb, names, "B")
		return if n then V(0, 0, math.clamp(n, -0.16, 0.6)) else nil, nil
	elseif spot == "hip" then
		for _, side in { "F", "R", "L" } do
			local n = need(ctx, limb, names, side)
			if n then
				return SIGN[side] * math.clamp(n, -0.16, 0.5), nil
			end
		end
		return nil, nil
	elseif RING[spot] then
		local fem = ctx.body ~= nil and ctx.body.fem == true and limb == "Torso"
		local round = false
		for _, name in names do
			round = round or (mapOf(name, fem, "R") ~= nil and mapOf(name, fem, "L") ~= nil) or (limb == "Torso" and mapOf(name, fem, "F") ~= nil and mapOf(name, fem, "B") ~= nil)
		end
		if not round then
			local n = need(ctx, limb, names, "R")
			return if n then V(math.clamp(n, -0.16, 0.5), 0, 0) else nil, nil
		end
		-- (a belt is pulled tight: it lies on most of what it goes round, not on the one plate that juts)
		local most = if spot == "waist" then 0.4 elseif spot == "rig" then 0.7 else nil
		local x, sx = round_(ctx, limb, names, "L", "R", most)
		local z, sz = round_(ctx, limb, names, "F", "B", most)
		if spot == "rig" then
			x, sx = math.clamp(x, 0.96, 1.06), 0 -- (its straps come down in front of the arms: as wide as the chest, whatever's on the shoulders)
		end
		if spot == "ankle" then
			-- (on the feet: a pair of big soles is no reason for boots twice the size)
			return nil, V(math.clamp(x, 0.94, 1.12), 1, math.clamp(z, 0.94, 1.12))
		end
		return V(sx, 0, sz), V(x, 1, z)
	end
	return nil, nil
end

-- (tests/worn_on_body_check) how far it still is off where it should be, so placed: more than 0 inside what's
-- under it, less than 0 in the air
function GarbFit.off(ctx: any, limb: string, names: { string }, spot: string, shift: Vector3?, scale: Vector3?): number?
	local most = if spot == "waist" then 0.4 elseif spot == "rig" then 0.7 else nil
	local worst: number? = nil
	for _, side in if spot == "pack" then { "B" } elseif spot == "rig" then { "F", "B" } elseif RING[spot] then { "F", "B", "R", "L" } else { "F" } do
		local n, d = need(ctx, limb, names, side, most)
		if n then
			local axis = SIGN[side]
			local now = d * (if scale then math.abs(scale:Dot(axis)) else 1) + (if shift then shift:Dot(axis) else 0)
			local left = d + n - now
			if not worst or math.abs(left) > math.abs(worst) then
				worst = left
			end
		end
	end
	return worst
end

return GarbFit
