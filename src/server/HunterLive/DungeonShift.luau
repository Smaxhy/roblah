--[[
	PLACES THAT CHANGE SHAPE WHILE YOU ARE IN THEM (S-rank and past it: server/HunterLive/Dungeon).

	A hall of an S-rank Gate has four to six great pieces of its own stone in its floor
	(Shift.build, called by DungeonBuilder once the hall is dressed). Half of them stand when you walk in.
	With every wave the ones standing sink and the ones lying flush rise, so the cover you had
	is gone and the way across is another one.

	Fair by rule: a piece's edge is drawn in the floor from the start; the ones about to move light up
	WARN seconds before; nothing rises where a Hunter or a monster stands (it waits for the next wave);
	no two pieces stand closer than GAP, nor that close to a wall, a door or anything else in the
	hall, so there is always a way round, whatever is up.
]]
local TweenService = game:GetService("TweenService")
local V3 = Vector3.new

local Shift = {}
Shift.WARN = 1.6 -- (seconds between the light and the move)
Shift.RISE = 1.1
Shift.GAP = 11 -- (studs left free round every piece)
Shift.MOST = 6
Shift.PARTS = Shift.MOST * 2 -- (what a hall's part budget puts aside for it)
Shift.FROM = 6 -- (the rank it starts at)
-- (floors of platforms, floors one above another and the one great room keep theirs)
Shift.LAYOUTS = { linear = true, branch = true, descent = true, maze = false, gauntlet = true, hub = true, loop = true, field = true, rush = true }

-- what they are made of, by the place's own word for it (DungeonPlaces `shifts`); the rest are its walls' stone
local LOOK = {
	ribs = { "vault_rib", Color3.fromRGB(222, 206, 180), Enum.Material.Limestone }, shards = { "crystal_shard", Color3.fromRGB(170, 220, 226), Enum.Material.Glass },
	tombs = { "sarcophagus" }, organ = { "pier_stone", Color3.fromRGB(226, 178, 84), Enum.Material.Metal }, dials = { "obelisk" }, wrecks = { "crate", Color3.fromRGB(104, 90, 90), Enum.Material.WoodPlanks },
}

-- does this hall have them?
function Shift.fits(room: any, layout: string): boolean
	return room.kind == "halls" and (room.rank or 1) >= Shift.FROM and Shift.LAYOUTS[layout] == true and not room.islands and not room.annex and not room.arena
		and not room.midSpot and not room.hole and not room.landing and (room.event == nil or room.event == "hazard") and room.W >= 60 and room.D >= 60
end

-- b, room, S: the builder's. X = { dist = boxDist, natural = is the wall's material rough rock, look = the place's own word }
function Shift.build(b: any, room: any, S: any, X: any)
	local W, D = room.W, room.D
	local w, d, h = 13, 6, 11
	local reach = w / 2
	local list, tried = {}, 0
	local ways = {}
	for side, offs in room.gaps or {} do
		for _, off in if type(offs) == "table" then offs else {} do
			table.insert(ways, if side == "near" then room:at(off, 0, 0) elseif side == "far" then room:at(off, 0, D) elseif side == "left" then room:at(-W / 2, 0, off) else room:at(W / 2, 0, off))
		end
	end
	table.insert(ways, room:at(0, 0, 0))
	table.insert(ways, room:at(0, 0, D))
	local r = b.rand
	while #list < Shift.MOST and tried < 60 do
		tried += 1
		local x = r(-(W / 2 - reach - Shift.GAP), W / 2 - reach - Shift.GAP)
		local z = r(reach + Shift.GAP + 14, D - reach - Shift.GAP - 14)
		local at = room:at(x, 0, z)
		local ok = true
		for _, p in ways do
			ok = ok and (V3(p.X, at.Y, p.Z) - at).Magnitude > 26
		end
		for _, o in list do
			ok = ok and (V3(o.x, at.Y, o.z) - at).Magnitude > reach * 2 + Shift.GAP
		end
		for _, box in room.blocks do
			ok = ok and X.dist(box, at + V3(0, 1, 0)) > reach + Shift.GAP * 0.7
		end
		if ok then
			local yaw = math.floor(r(0, 3.99)) * math.pi / 4
			local up = CFrame.new(at + V3(0, h / 2, 0)) * CFrame.Angles(0, yaw, 0)
			local down = up - V3(0, h + 0.3, 0)
			local isUp = #list % 2 == 0
			local look = LOOK[X.look or ""] or {}
			local color = look[2] or S.wall[1]:Lerp(Color3.new(1, 1, 1), 0.1)
			local part = b:solid(V3(w, h, d), if isUp then up else down, color, look[3] or S.wall[2], { name = "ShiftBlock", role = look[1] or (if X.natural then "rock_mass" else "pier_stone") })
			-- (its edge in the floor: seen before it ever moves)
			local mark = b:deco(V3(w + 1.6, 0.12, d + 1.6), CFrame.new(at + V3(0, 0.07, 0)) * CFrame.Angles(0, yaw, 0), S.wall[1]:Lerp(S.light, 0.45), Enum.Material.SmoothPlastic, { name = "ShiftMark", role = false, transparency = 0.25 })
			table.insert(list, { part = part, mark = mark, up = up, down = down, x = at.X, z = at.Z, r = reach, isUp = isUp, box = { x = at.X, z = at.Z, r = reach } })
			-- (nothing else is put where one can stand; it is no obstacle to walk round while it is down)
			table.insert(room.blocks, { cf = CFrame.new(at + V3(0, h / 2, 0)) * CFrame.Angles(0, yaw, 0), half = V3(w / 2, h / 2, d / 2), part = part, down = not isUp })
		end
	end
	return if #list >= 2 then list else nil
end

-- a wave begins: the ones that can change places do. busy(x, z, r) -> somebody is standing there
function Shift.wave(inst: any, room: any, X: any)
	local list = room.layout and room.layout.shift
	if type(list) ~= "table" or room.shifting then
		return
	end
	room.shifting = true
	local glow = X.glow or Color3.fromRGB(255, 210, 120)
	for _, o in list do
		o.was = o.was or o.mark.Color
		o.mark.Material = Enum.Material.Neon
		o.mark.Color = glow
		o.mark.Transparency = 0
	end
	if not room.shiftSaid then
		room.shiftSaid = true
		X.say(inst, "The stone is moving. What lights up in the floor is about to change.", "danger")
	end
	task.delay(Shift.WARN, function()
		room.shifting = nil
		if inst.done or room.state == "cleared" then
			return
		end
		local obstacles = room.layout.obstacles
		for _, o in list do
			if not (o.part and o.part.Parent) then
				continue
			end
			o.mark.Material = Enum.Material.SmoothPlastic
			o.mark.Color = o.was
			o.mark.Transparency = 0.25
			if o.isUp then
				o.isUp = false
				local at = obstacles and table.find(obstacles, o.box)
				if at then
					table.remove(obstacles, at)
				end
			elseif not X.busy(inst, room, o.x, o.z, o.r + 3) then
				o.isUp = true
				if obstacles and not table.find(obstacles, o.box) then
					table.insert(obstacles, o.box)
				end
			else
				continue
			end
			local to = if o.isUp then o.up else o.down
			local ok = pcall(function()
				TweenService:Create(o.part, TweenInfo.new(Shift.RISE, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = to }):Play()
			end)
			if not ok then
				o.part.CFrame = to
			end
		end
		X.moved(inst, room)
	end)
end

return Shift
