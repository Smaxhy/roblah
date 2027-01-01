--[[
	THE DUNGEON BENEATH IN PLAIN BLOCKS: should its real place (Place.luau) fail to build, this one stands there
	instead, so nobody is ever left in front of nothing. Three bare halls, the doors' wall, and the plate (Beneath/Lay).
	Also what the fight's own tests use. The same table as Place.layout gives.
]]
local Plain = {}
local V3 = Vector3.new
local STONE, DARK = Color3.fromRGB(58, 58, 66), Color3.fromRGB(34, 34, 40)

function Plain.layout(spec: any): any
	local Lay = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Beneath"):WaitForChild("Lay")) :: any
	local o = spec.origin
	local model = Instance.new("Model")
	model.Name = "Beneath"
	local function block(name: string, size: Vector3, cf: CFrame, color: Color3?, parent: any?): BasePart
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.Size, p.CFrame = name, true, size, cf
		p.Material, p.Color = Enum.Material.Slate, color or STONE
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = parent or model
		return p
	end
	local WIDE, LONG, HIGH = 110, 150, 60
	local rooms = {}
	local z = o.Z
	for i = 1, 3 do
		local c = V3(o.X, o.Y, z - LONG / 2)
		block("Floor", V3(WIDE, 4, LONG), CFrame.new(c - V3(0, 2, 0)))
		for _, side in { -1, 1 } do
			block("Wall", V3(4, HIGH, LONG), CFrame.new(c + V3(side * (WIDE / 2 + 2), HIGH / 2, 0)), DARK)
		end
		local spawns = {}
		for k = 1, 8 do
			table.insert(spawns, c + V3(if k % 2 == 0 then 34 else -34, 0, LONG / 2 - 30 - k * 12))
		end
		table.insert(rooms, { center = c, size = Vector2.new(WIDE, LONG), floorY = o.Y, height = HIGH, H = HIGH, near = V3(o.X, o.Y, z - 6), spawns = spawns, name = spec.stages[i].name })
		z -= LONG
	end
	block("Doors", V3(WIDE, HIGH + 30, 6), CFrame.new(o.X, o.Y + (HIGH + 30) / 2, z - 3), DARK)
	-- the plate: far from everything
	local c = V3(o.X, o.Y, z - 1500)
	local plate = Instance.new("Folder")
	plate.Name = "Plate"
	plate.Parent = model
	for _, t in Lay.TILES do
		local slab = Instance.new("Model")
		slab.Name = "Slab" .. t.i
		for _, b in Lay.blocks(t.i) do
			block("Hold", V3(b.size[1], b.size[2], b.size[3]), CFrame.new(c + V3(t.x, -Lay.THICK / 2, t.z)) * CFrame.Angles(0, b.yaw, 0), STONE, slab)
		end
		slab.Parent = plate
	end
	local function ground(p: Vector3): number?
		if p.Z > z - 20 then
			return if math.abs(p.X - o.X) < WIDE / 2 and p.Z < o.Z and p.Y > o.Y - 6 then o.Y else nil
		end
		return if Lay.tileAt(p.X - c.X, p.Z - c.Z) and p.Y > c.Y - 6 then c.Y else nil
	end
	local size = Vector2.new(Lay.REACH * 2 + 40, Lay.REACH * 2 + 40)
	table.insert(rooms, {
		center = c, size = size, floorY = c.Y, height = 200, H = 200, name = "Beneath", near = c + V3(Lay.START[1], 0, Lay.START[2]),
		bossSpot = c + V3(Lay.STAND[1], 0, Lay.STAND[2]), spawns = { c }, open = true,
	})
	model.Parent = spec.parent
	return {
		model = model, kind = "beneath", entry = CFrame.lookAt(V3(o.X, o.Y + 3, o.Z - 8), V3(o.X, o.Y + 3, o.Z - 40)), exit = V3(o.X, o.Y, o.Z - 3), rooms = rooms,
		doorsBox = { cf = CFrame.new(o.X, o.Y + 10, z + 10), size = V3(60, 30, 22) }, doorsAt = CFrame.new(o.X, o.Y, z), plate = c,
		groundAt = ground, firmAt = function(_p: Vector3): boolean
			return true
		end,
	}
end

return Plain
