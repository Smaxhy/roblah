--[[
	THE STREET YOU GREW UP IN (BitLeveling, ORIGINAL GAME CONTENT; docs/EARLY_MID.md part 1): the small private
	place a childhood moment is played in. Made from the city's own pieces (Map.kit: its buildings, lamps, cars,
	shops and street furniture), one for each child, far from the city and from the other children, and taken down
	when they leave. What stands in it is plain data (Games/BitLeveling/ChildhoodPlays: `street`), so the client
	and the tests know where everything is without asking.

		Place.make(spec, key)  -> { model, at = CFrame, slot }   at: the start of the street, facing down it
		Place.point(at, p)     -> Vector3                          p = { x, s, y? }: x to the right, s down the street
		Place.drop(place)                                          the place and its slot, free again

	THE STREET runs from s = 0 to s = length. The road is in the middle (its top at 0), a pavement each side
	(0.6), then the houses, shoulder to shoulder. You can't walk out of it: there is a house at each end, and
	what looks like a way out (the side street where the Gate is) has a wall nobody sees.
]]

local Map = require(script.Parent:WaitForChild("Map")) :: any

local Place = {}
Place.ORIGIN = Vector3.new(14000, 0, 9000)
Place.APART = 1500 -- (further than anybody's streaming reaches)
local slots: { [number]: any } = {}

local V = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material
local rad = math.rad

function Place.point(at: CFrame, p: any): Vector3
	return (at * CFrame.new(p[1], p[3] or 0, -p[2])).Position
end

local STALLS = { rgb(220, 60, 60), rgb(60, 140, 220), rgb(240, 180, 50), rgb(70, 170, 90), rgb(230, 120, 40) }
local WARES = {
	{ rgb(226, 84, 62), rgb(240, 170, 60), rgb(120, 176, 80) },
	{ rgb(232, 206, 150), rgb(196, 130, 74), rgb(240, 226, 196) },
	{ rgb(236, 120, 130), rgb(246, 214, 120), rgb(110, 190, 170) },
}
local WALLS = { rgb(214, 196, 170), rgb(182, 112, 88), rgb(206, 214, 214), rgb(150, 128, 112), rgb(196, 170, 132), rgb(170, 182, 170), rgb(222, 206, 188) }
local STEEL, GREEN = rgb(66, 74, 84), rgb(84, 226, 140)
local CONCRETE = rgb(156, 156, 152)

-- ── one thing of a street ───────────────────────────────────────────────────
-- each gets the pen (b) and its own line of the data. b.at(x, s, y): where that is; b.solid / b.deco: a piece,
-- its size in the street's own terms (across, up, along), turned `yaw` degrees
local THING: { [string]: (any, any) -> () } = {}

function THING.stall(b, t)
	-- a market stall, its counter to the road (x < 0: it looks to the right)
	local m = b.group("Stall")
	local f = b.at(t.x, t.s, t.y or 0.6) * CFrame.Angles(0, rad((if t.x < 0 then -90 else 90) + (t.yaw or 0)), 0) * (t.tilt or CFrame.identity)
	local tone = STALLS[(t.n or 1) % #STALLS + 1]
	local ware = WARES[(t.n or 1) % #WARES + 1]
	b.put(m, true, "Counter", V(10, 3.4, 5), f * CFrame.new(0, 1.7, 0), rgb(130, 96, 64), M.Wood, "stall_counter")
	b.put(m, false, "Canopy", V(12, 0.4, 6), f * CFrame.new(0, 8, 0), tone, M.Fabric, "stall_canopy")
	b.put(m, false, "Goods", V(2.6, 2.4, 2.6), f * CFrame.new(3.4, 4.6, 1), rgb(150, 112, 70), M.Wood, "crate")
	for i = 0, 2 do
		b.put(m, false, "Tray", V(2.7, 0.9, 3), f * CFrame.new(-3.6 + i * 2.9, 3.85, -0.7), ware[i + 1], M.SmoothPlastic, "stall_tray")
	end
	b.put(m, false, "Cloth", V(10.2, 2.2, 0.2), f * CFrame.new(0, 2.1, -2.6), tone:Lerp(rgb(240, 232, 214), 0.4), M.Fabric)
	local lamp = b.put(m, false, "StallLamp", V(0.9, 1.3, 0.9), f * CFrame.new(-3.6, 7.2, -2.4), rgb(255, 196, 120), M.Neon, "paper_lantern")
	b.light(lamp, rgb(255, 196, 124), 18, 1.1)
	for _, px in { -5.6, 5.6 } do
		for _, pz in { -2.7, 2.7 } do
			b.put(m, false, "StallPole", V(0.4, 7.9, 0.4), f * CFrame.new(px, 3.95, pz), rgb(106, 76, 50), M.Wood, nil, true)
		end
	end
end
function THING.crates(b, t)
	-- crates and barrels somebody dropped, side by side (w across the street): low enough to jump
	local m = b.group("Crates")
	local x = t.x - t.w / 2
	local k = 0
	while x < t.x + t.w / 2 - 1 do
		k += 1
		local barrel = k % 4 == 3
		local s = if barrel then 2.4 else ({ 3, 2.6, 2.8 })[k % 3 + 1]
		local h = math.min(s, t.h or 3)
		b.put(m, true, if barrel then "Barrel" else "Crate", V(s, h, s), b.at(x + s / 2, t.s + (k % 2) * 0.9 - 0.4, h / 2 + (t.y or 0)) * CFrame.Angles(0, rad(k * 23 % 30 - 15), 0), if barrel then rgb(120, 84, 56) else rgb(150, 112, 70), M.Wood, if barrel then "barrel" else "crate")
		x += s + 0.15
	end
end
function THING.barrier(b, t)
	-- concrete barriers in a row across the road
	local m = b.group("Barriers")
	local n = math.max(1, math.floor(t.w / 7 + 0.5))
	for i = 1, n do
		b.put(m, true, "Barrier", V(t.w / n - 0.2, t.h or 2.6, 1.8), b.at(t.x + (i - 0.5 - n / 2) * t.w / n, t.s, (t.h or 2.6) / 2 + (t.y or 0)), if i % 2 == 0 then rgb(226, 226, 220) else rgb(236, 150, 60), M.Concrete, "barrier_jersey")
	end
end
function THING.car(b, t)
	b.kit.car(b.at(t.x, t.s, t.y or 0).Position, rad(t.yaw or 0), t.color, t.style, b.model)
end
function THING.bus(b, t)
	-- a bus across the road (or along it)
	local m = b.group("Bus")
	local f = b.at(t.x, t.s, 0) * CFrame.Angles(0, rad(t.yaw or 0), 0)
	b.put(m, true, "Body", V(7, 6.6, 30), f * CFrame.new(0, 4.7, 0), t.color or rgb(240, 180, 46), M.SmoothPlastic, "bus")
	for _, x in { -3.1, 3.1 } do
		for _, z in { -9.5, 9.5 } do
			b.put(m, false, "Wheel", V(1.2, 3.2, 3.2), f * CFrame.new(x, 1.6, z), rgb(20, 20, 22), M.SmoothPlastic, "wheel", nil, Enum.PartType.Cylinder)
		end
	end
end
function THING.shutters(b, t)
	-- a covered market's way in, its steel shutters stopped half way: too low for anybody grown
	local m = b.group("MarketGate")
	local W = b.half * 2
	local low = t.low or 4.5
	local n = 4
	for i = 0, n do
		b.put(m, true, "Post", V(1.4, 15, 1.4), b.at((i / n - 0.5) * (W - 1.4), t.s, 7.5), rgb(58, 74, 86), M.Metal, "post_arcade")
	end
	for i = 1, n do
		local w = (W - 1.4) / n - 1.4
		b.put(m, true, "Shutter", V(w, 11 - low, 0.4), b.at(((i - 0.5) / n - 0.5) * (W - 1.4), t.s, low + (11 - low) / 2), rgb(120, 132, 142), M.DiamondPlate, "shutter_roll")
	end
	local board = b.put(m, true, "MarketSign", V(W, 4, 1.8), b.at(0, t.s, 13), t.color or rgb(150, 40, 40), M.SmoothPlastic)
	b.sign(board, t.text or "MARKET HALL")
	b.wall(0, t.s, W, 0.6, 15, 60)
end
function THING.hall(b, t)
	-- the market hall's roof: ribs and glass over the street, lanterns under it
	local m = b.group("Hall")
	local W, mid, len = b.half * 2, (t.s + t.to) / 2, t.to - t.s
	for _, sx in { -1, 1 } do
		b.put(m, false, "Glass", V(W / 2 + 1, 0.4, len), b.at(sx * W / 4, mid, 19.6) * CFrame.Angles(0, 0, sx * -0.24), rgb(150, 190, 204), M.Glass, nil, nil, nil, 0.62)
	end
	local n = math.max(2, math.floor(len / 16))
	for i = 0, n do
		local s = t.s + len * i / n
		for _, sx in { -1, 1 } do
			b.put(m, false, "Rib", V(W / 2 + 1.4, 0.8, 0.8), b.at(sx * W / 4, s, 19.2) * CFrame.Angles(0, 0, sx * -0.24), rgb(58, 74, 86), M.Metal)
			b.put(m, false, "RibPost", V(0.9, 16.4, 0.9), b.at(sx * (W / 2 - 0.6), s, 8.2), rgb(58, 74, 86), M.Metal, "post_arcade")
		end
		if i > 0 then
			for k = -1, 1 do
				local lamp = b.put(m, false, "Lantern", V(2, 2.4, 2), b.at(k * 9, s - len / n / 2, 13.4 + math.abs(k) * 0.9), if (i + k) % 2 == 0 then rgb(255, 150, 86) else rgb(255, 206, 116), M.Neon, "paper_lantern")
				b.put(m, false, "Cord", V(0.1, 5, 0.1), b.at(k * 9, s - len / n / 2, 17), rgb(50, 50, 54), M.Metal)
				if k == 0 then
					b.light(lamp, rgb(255, 190, 120), 30, 1.3)
				end
			end
		end
	end
end
function THING.scaffold(b, t)
	-- a builder's scaffold round a house that has come down over the street: up the steps, along the boards, down
	local m = b.group("Scaffold")
	for _, d in t.decks do
		local x, s, y, w, l = d[1], d[2], d[3], d[4], d[5]
		b.put(m, true, "Boards", V(w, 0.5, l), b.at(x, s, y - 0.25), rgb(168, 128, 84), M.WoodPlanks, "plank_deck")
		if y > 3 then
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					b.put(m, false, "Pole", V(0.4, y + 5, 0.4), b.at(x + sx * (w / 2 - 0.3), s + sz * (l / 2 - 0.3), (y + 5) / 2), rgb(214, 168, 60), M.Metal, "scaffold_pole")
				end
			end
		else
			b.put(m, true, "Block", V(w - 0.6, y - 0.5, l - 0.6), b.at(x, s, (y - 0.5) / 2), rgb(150, 112, 70), M.Wood, "crate")
		end
	end
end
function THING.rubble(b, t)
	local m = b.group("Rubble")
	for i = 1, t.n or 5 do
		local s = b.dice:NextNumber(1.4, 3.4)
		b.put(m, false, "Rubble", V(s * 1.3, s, s), b.at(t.x + b.dice:NextNumber(-1, 1) * t.w / 2, t.s + b.dice:NextNumber(-2.4, 2.4), s * 0.3) * CFrame.Angles(b.dice:NextNumber(-0.4, 0.4), b.dice:NextNumber(0, 6), b.dice:NextNumber(-0.4, 0.4)), if i % 2 == 0 then rgb(120, 116, 110) else rgb(150, 98, 78), if i % 2 == 0 then M.Concrete else M.Brick, "rubble_chunk")
	end
end
function THING.tree(b, t)
	b.kit.tree(b.at(t.x, t.s, 0.6).Position, t.k or 1.2, b.model)
end
function THING.bench(b, t)
	b.kit.bench(b.at(t.x, t.s, t.y or 0.6).Position, t.across == true, b.model)
end
function THING.vending(b, t)
	b.kit.vending(b.at(t.x, t.s, 0.6).Position, if t.x < 0 then -90 else 90, t.color or rgb(40, 110, 200), b.model)
end
function THING.stop(b, t)
	-- a bus shelter on the right-hand pavement, open to the road
	b.kit.busStop(b.at(t.x, t.s, 0.6).Position, false, b.model)
end
function THING.planter(b, t)
	b.kit.planter(b.at(t.x, t.s, 0.6).Position, true, b.model)
end
function THING.cone(b, t)
	b.kit.cone(b.at(t.x, t.s, t.y or 0).Position, b.model)
end
function THING.hydrant(b, t)
	b.kit.hydrant(b.at(t.x, t.s, 0.6).Position, b.model)
end
function THING.puddle(b, t)
	-- rain that has stayed in the road: dark water with the sky in it, a crooked edge (a long pool and smaller ones that
	-- run into it). client/ChildhoodLook makes it splash
	local m = b.group("Puddle")
	m:SetAttribute("W", t.w)
	local d = Random.new(math.floor((t.s * 31 + t.x * 7) * 10) % 99991)
	local function pool(k: number, dx: number, ds: number, wide: number, long: number)
		-- (each a hair higher than the last: two faces at one height flicker)
		local p = b.put(m, false, "Water", V(0.05, wide, long), b.at(t.x + dx, t.s + ds, (t.y or 0) + 0.02 + k * 0.004) * CFrame.Angles(0, d:NextNumber(-0.6, 0.6), 0) * CFrame.Angles(0, 0, rad(90)), rgb(22, 28, 38), M.Glass, nil, nil, Enum.PartType.Cylinder)
		p.Reflectance = 0.24
		return p
	end
	m.PrimaryPart = pool(0, 0, 0, t.w * 0.8, t.w * 0.5)
	for k = 1, 5 do
		local a = k / 5 * math.pi * 2 + d:NextNumber(-0.5, 0.5)
		local r = t.w * d:NextNumber(0.24, 0.36)
		local w = t.w * d:NextNumber(0.2, 0.42)
		pool(k, math.cos(a) * r, math.sin(a) * r * 0.7, w, w * d:NextNumber(0.55, 0.9))
	end
end
function THING.flags(b, t)
	-- little flags on a line across the street
	local m = b.group("Flags")
	local W = b.half * 2 - 1
	local y = (t.y or 15) + 4 -- (over the camera of a child who stands on a table)
	b.put(m, false, "FlagLine", V(W, 0.12, 0.12), b.at(0, t.s, y), rgb(80, 62, 46), M.Fabric)
	for i = 1, 12 do
		b.put(m, false, "Flag", V(1.7, 1.9, 0.12), b.at((i - 6.5) / 12 * W, t.s, y - 1) * CFrame.Angles(0, 0, rad(45)), STALLS[i % #STALLS + 1], M.Fabric)
	end
end
function THING.house(b, t)
	-- one building where the data wants it (the far end of a place, a tower to look up at)
	b.kit.building(b.model, b.at(t.x, t.s, 0).Position, t.w, t.d, t.h, { look = t.look or "apartment", style = t.style, front = t.front or "s", shopfront = t.shop == true, color = t.color, hide = t.hide })
end
function THING.shelter(b, t)
	-- THE SHELTER'S DOOR: a concrete mouth in the wall at the end of the street, green light in it, room for
	-- everybody inside, and a steel shutter above it that comes down at the end (the client moves its own)
	local m = b.group("Shelter")
	local W, s = b.half * 2, t.s
	local D, H, DEEP = 16, 10, 18 -- (the way in: wide, high, deep)
	local side = (W - D) / 2
	for _, sx in { -1, 1 } do
		b.put(m, true, "ShelterWall", V(side, 15, 3), b.at(sx * (D + side) / 2, s + 1.5, 7.5), CONCRETE, M.Concrete)
		b.put(m, true, "Pier", V(2.6, 15.6, 4.4), b.at(sx * (D / 2 + 1.3), s + 1.4, 7.8), rgb(120, 124, 124), M.Concrete, "pier_stone")
		b.put(m, true, "InsideWall", V(1, H + 2, DEEP), b.at(sx * (D / 2 + 0.5), s + 3 + DEEP / 2, (H + 2) / 2), rgb(188, 196, 186), M.Concrete)
		local strip = b.put(m, false, "Strip", V(0.3, H - 0.6, 0.4), b.at(sx * (D / 2 - 0.2), s + 0.4, H / 2), GREEN, M.Neon)
		b.light(strip, GREEN, 26, 1.2)
		b.put(m, false, "HandRail", V(0.3, 0.4, DEEP - 2), b.at(sx * (D / 2 - 0.5), s + 3 + DEEP / 2, 3), GREEN, M.Metal)
		b.kit.planter(b.at(sx * (b.half - 4), s - 3.4, 0.6).Position, true, m)
	end
	b.put(m, true, "Lintel", V(W, 5.4, 4), b.at(0, s + 1.4, H + 2.7), CONCRETE, M.Concrete)
	b.put(m, true, "InsideRoof", V(D + 2, 1, DEEP), b.at(0, s + 3 + DEEP / 2, H + 1.5), rgb(120, 124, 124), M.Concrete)
	b.put(m, true, "InsideEnd", V(D + 2, H + 2, 1), b.at(0, s + 3 + DEEP, (H + 2) / 2), rgb(150, 160, 152), M.Concrete)
	b.put(m, false, "InsideDoor", V(8, 8, 0.4), b.at(0, s + 2.4 + DEEP, 4), rgb(70, 96, 84), M.Metal, "door_slab")
	b.put(m, false, "InsideFloor", V(D, 0.14, DEEP + 3), b.at(0, s + 1.5 + DEEP / 2, 0.07), rgb(140, 150, 140), M.Concrete)
	for k = 0, 2 do
		b.put(m, false, "FloorLine", V(D - 1, 0.05, 0.7), b.at(0, s - 2 - k * 2.4, 0.04), GREEN, M.Neon)
	end
	for _, sx in { -1, 1 } do
		b.kit.bench(b.at(sx * (D / 2 - 1.9), s + 13, 0.1).Position, false, m)
	end
	local lamp = b.put(m, false, "InsideLamp", V(8, 0.3, 1.2), b.at(0, s + 11, H + 0.8), rgb(255, 236, 200), M.Neon)
	b.light(lamp, rgb(255, 226, 180), 34, 2)
	local board = b.put(m, false, "ShelterSign", V(17, 3.2, 0.5), b.at(0, s - 0.85, H + 2.9), rgb(24, 112, 74), M.SmoothPlastic)
	b.sign(board, t.text or "SHELTER")
	local lit = b.put(m, false, "SignLight", V(17.6, 0.3, 0.8), b.at(0, s - 1, H + 4.7), GREEN, M.Neon)
	b.light(lit, GREEN, 34, 1)
	b.put(m, false, "ShutterRoll", V(D, 1.4, 1.2), b.at(0, s + 0.2, H + 0.5), rgb(120, 132, 142), M.Metal)
	b.kit.building(m, b.at(0, s + 3 + DEEP + 17, 0).Position, W + 14, 28, t.h or 48, { look = "apartment", front = "s", shopfront = false, color = rgb(196, 178, 156) })
	b.wall(0, s + 0.4, W, 1, 15, 60)
end

function THING.bell(b, t)
	-- a big old bell in its frame (x, s; y: what it stands on)
	local m = b.group("Bell")
	local y = t.y or 0
	for _, sx in { -1, 1 } do
		b.put(m, true, "BellPost", V(0.8, 8.6, 0.8), b.at(t.x + sx * 3, t.s, y + 4.3), rgb(150, 44, 44), M.Wood, "post_arcade")
	end
	b.put(m, false, "BellBeam", V(8, 0.8, 1), b.at(t.x, t.s, y + 8.6), rgb(150, 44, 44), M.Wood)
	-- (the kit's bell lies along its axle: stood on end)
	b.put(m, false, "RaceBell", V(4, 3.8, 3.8), b.at(t.x, t.s, y + 6.1) * CFrame.Angles(0, 0, math.rad(90)), rgb(214, 170, 74), M.Metal, "bell_great", nil, Enum.PartType.Cylinder)
end
function THING.steps(b, t)
	-- crates and boards to climb: { x, s, top, w, l }, each one a stack with a board on it
	local m = b.group("Steps")
	for i, d in t.list do
		local x, s, y, w, l = d[1], d[2], d[3], d[4], d[5]
		b.put(m, true, "Board", V(w, 0.5, l), b.at(x, s, y - 0.25), rgb(176, 136, 90), M.WoodPlanks, "plank_deck")
		if y > 1 then
			local n = math.max(1, math.floor((y - 0.5) / 3 + 0.5))
			local h = (y - 0.5) / n
			for k = 1, n do
				b.put(m, true, "Stack", V(w - 0.7, h, l - 0.7), b.at(x, s, (k - 0.5) * h), if (i + k) % 2 == 0 then rgb(150, 112, 70) else rgb(132, 96, 60), M.Wood, "crate")
			end
		end
	end
end
function THING.door(b, t)
	-- somebody's front door, on the front of a house (x < 0: the left side), lit
	local m = b.group("Door")
	local sx = if t.x < 0 then -1 else 1
	local x = sx * (b.half - 0.3)
	b.put(m, false, "DoorFrame", V(0.5, 8.4, 5.6), b.at(x, t.s, 0.6 + 4.2), rgb(236, 226, 206), M.Wood)
	b.put(m, false, "FrontDoor", V(0.6, 7.6, 4.4), b.at(x - sx * 0.1, t.s, 0.6 + 3.8), t.color or rgb(178, 52, 48), M.Wood, "door_slab")
	b.put(m, false, "DoorStep", V(2.6, 0.4, 6), b.at(x - sx * 1.4, t.s, 0.8), CONCRETE, M.Concrete)
	local lamp = b.put(m, false, "DoorLamp", V(0.8, 1, 0.8), b.at(x - sx * 0.8, t.s, 0.6 + 9.2), rgb(255, 206, 130), M.Neon, "paper_lantern")
	b.light(lamp, rgb(255, 200, 124), 22, 1.6)
end

-- ── a house as a child sees it: from right in front ─────────────────────────
-- What the city's houses leave out because nobody walks this close to them for a minute: a drainpipe down the corner,
-- the step at the door, a lamp over it, what holds the awning up, flowers on the first sill, and what a shop puts
-- out on the pavement. `m`: the house (Map.building); its front stands at `sx` x HALF; k: its number down the street.
local function kitRod(b: any, m: Model, from: Vector3, to: Vector3, color: Color3)
	b.put(m, false, "AwningRod", V(0.16, 0.16, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), color, M.Metal, nil, true)
end
local BOARDS = { "HOT BUNS", "FRESH FISH (IT WAVED)", "HAIRCUTS\nNO CRYING", "COMICS 2 FOR 1", "SOUP OF THE DAY\nSOUP", "KEYS CUT\nLOCKS TOO", "TODAY: CAKE", "WE FIX SHOES" }
local BLOOMS = { rgb(222, 92, 104), rgb(244, 196, 84), rgb(206, 132, 206) }
local function clear(b: any, x: number, s: number, reach: number): boolean
	for _, t in b.spec.things or {} do
		if t.x and t.s and math.abs(t.x - x) < (t.w or 6) / 2 + 3 and math.abs(t.s - s) < reach + 3 and t[1] ~= "puddle" then
			return false
		end
	end
	return true
end
local function dress(b: any, m: Model, sx: number, s: number, w: number, h: number, o: any, k: number)
	local wall = sx * b.half
	local yaw = CFrame.Angles(0, rad(if sx < 0 then -90 else 90), 0) -- (its front looks over the road)
	local iron = rgb(58, 62, 70)
	-- the pipe that brings the rain down, held to the wall
	local at = s + w / 2 - 2.6
	b.put(m, false, "DrainPipe", V(h - 1, 0.62, 0.62), b.at(wall - sx * 0.7, at, h / 2 + 0.7) * CFrame.Angles(0, 0, rad(90)), if k % 2 == 0 then iron else rgb(104, 112, 112), M.Metal, "pipe", nil, Enum.PartType.Cylinder)
	for y = 4, h - 3, 9 do
		b.put(m, false, "PipeClip", V(1.1, 0.35, 1.05), b.at(wall - sx * 0.5, at, y), iron, M.Metal)
	end
	-- the door: a worn step, and a lamp over it
	b.put(m, true, "DoorStep", V(2.2, 0.34, 6.4), b.at(wall - sx * 1.1, s, 0.77), rgb(150, 148, 142), M.Slate, "dais_step")
	if o.look ~= "shops" then
		local lamp = b.put(m, false, "DoorLamp", V(0.8, 1.1, 0.8), b.at(wall - sx * 0.8, s + 3.6, 7.2), rgb(255, 214, 150), M.Neon, "lantern_cage")
		if b.spec.dark and k % 2 == 0 then
			b.light(lamp, rgb(255, 206, 136), 16, 1.1)
		end
		-- (and flowers on the first sill)
		for i, ds in { -w / 4, w / 4 } do
			local y = 0.6 + 2 * 9 - 4 - 2.2
			if h > 20 then
				b.put(m, false, "SillBox", V(5.4, 0.9, 1.1), b.at(wall - sx * 1.5, s + ds, y) * yaw, rgb(118, 78, 58), M.Wood, "planter_long")
				for j = -1, 1 do
					b.put(m, false, "Blooms", V(1.7, 1.1, 1.2), b.at(wall - sx * 1.5, s + ds + j * 1.6, y + 0.8), if j == 0 then BLOOMS[(k + i) % #BLOOMS + 1] else rgb(96, 150, 84), M.Grass, "shrub")
				end
			end
		end
	end
	-- what the awning hangs from: two rods up to the wall (the kit's awning brings its own)
	for _, side in { -1, 1 } do
		local reach = math.min(w - 5.4, 18) / 2 - 1
		kitRod(b, m, b.at(wall, s + side * reach, 10.6).Position, b.at(wall - sx * 3.7, s + side * reach, 8.2).Position, iron)
	end
	-- a shop's own things, outside
	if o.look == "shops" or o.look == "brick" and k % 2 == 0 then
		local ware = WARES[k % #WARES + 1]
		local gs = s - 6.4
		if clear(b, wall - sx * 1.6, gs, 3) then
			b.put(m, true, "ShopTable", V(5.6, 2.2, 2), b.at(wall - sx * 1.7, gs, 1.7) * yaw, rgb(132, 98, 66), M.Wood, "crate")
			for i = -1, 1 do
				b.put(m, false, "Tray", V(1.8, 0.7, 1.9), b.at(wall - sx * 1.8, gs + i * 1.85, 3.12) * yaw * CFrame.Angles(rad(-14), 0, 0), ware[i + 2], M.SmoothPlastic, "stall_tray")
			end
		end
		local bs = s + 5.4
		if clear(b, wall - sx * 2.4, bs, 1) then
			-- (two boards leaning on each other; the words look at who comes up the street)
			local board = b.put(m, false, "ShopBoard", V(2.5, 2.9, 0.16), b.at(wall - sx * 2.4, bs, 2.0) * CFrame.Angles(rad(-12), 0, 0), rgb(44, 58, 54), M.SmoothPlastic)
			b.kit.sign(board, Enum.NormalId.Back, BOARDS[(k * 3 + (b.spec.seed or 1)) % #BOARDS + 1], rgb(250, 240, 214), board.Color, Vector2.new(150, 174))
			b.put(m, false, "ShopBoardBack", V(2.5, 2.9, 0.16), b.at(wall - sx * 2.4, bs + 0.72, 2.0) * CFrame.Angles(rad(12), 0, 0), rgb(120, 86, 56), M.Wood)
		end
	end
end

-- ── the street itself ───────────────────────────────────────────────────────
local function build(spec: any, at: CFrame, model: Model)
	local kit = Map.kit
	local b: any = { spec = spec, kit = kit, model = model, half = (spec.road or 26) / 2 + (spec.walk or 10), dice = Random.new(spec.seed or 1) }
	local L = spec.length
	function b.at(x: number, s: number, y: number?): CFrame
		return at * CFrame.new(x, y or 0, -s)
	end
	function b.group(name: string): Model
		return kit.model(name, model)
	end
	function b.put(parent: Instance, solid: boolean, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, role: string?, cover: boolean?, shape: any?, clear: number?): BasePart
		local p = (if solid then kit.part else kit.deco)({ Name = name, Size = size, CFrame = cf, Color = color, Material = material, Shape = shape or Enum.PartType.Block, Transparency = clear or 0, CastShadow = solid or size.Y > 3 }, parent)
		if role then
			kit.role(p, role)
		end
		if cover then
			kit.covered(p)
		end
		return p
	end
	function b.light(p: BasePart, color: Color3, range: number, bright: number)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright, false
		l.Parent = p
	end
	-- (words on a board that looks back up the street)
	function b.sign(p: BasePart, text: string)
		kit.sign(p, Enum.NormalId.Back, text, rgb(250, 246, 230), p.Color, Vector2.new(math.floor(120 * p.Size.X / p.Size.Y), 120))
	end
	-- a wall nobody sees: w across, l along, from y0 up to y1
	function b.wall(x: number, s: number, w: number, l: number, y0: number?, y1: number?)
		local lo, hi = y0 or 0, y1 or 60
		local p = kit.part({ Name = "Edge", Size = V(w, hi - lo, l), CFrame = b.at(x, s, (lo + hi) / 2), Transparency = 1, CastShadow = false, CanQuery = false }, model)
		p.CanTouch = false
	end
	local HALF, ROAD, WALK = b.half, spec.road or 26, spec.walk or 10
	local DEEP = 26
	local side = spec.side -- (the street the Gate is down: { s, w, x = 1 | -1 })

	-- the ground: asphalt under it all, a pavement down both sides with its kerb, the line in the road
	local ground = b.group("Ground")
	local road = b.put(ground, true, "Asphalt", V(420, 1, L + 190), b.at(0, L / 2, -0.5), if spec.wet then rgb(44, 48, 56) else spec.floor or rgb(80, 82, 88), M.Asphalt)
	road.CastShadow = false
	-- (after rain, and in it: dark, with a shine)
	road.Reflectance = if spec.wet then 0.14 else 0
	local FLAGS = if spec.wet then rgb(112, 114, 118) else CONCRETE
	for _, sx in { -1, 1 } do
		local s0 = -24
		local cuts = if side and side.x == sx then { { -24, side.s - side.w / 2 }, { side.s + side.w / 2, L + 4 } } else { { -24, L + 4 } }
		for _, c in cuts do
			local len = c[2] - c[1]
			local walk = b.put(ground, true, "Pavement", V(WALK, 1.2, len), b.at(sx * (ROAD / 2 + WALK / 2), c[1] + len / 2, 0), FLAGS, M.Pavement)
			walk.CastShadow = false
			walk.Reflectance = if spec.wet then 0.1 else 0
			local n = math.max(1, math.floor(len / 50 + 0.5))
			for i = 1, n do
				kit.role(b.put(ground, false, "Curb", V(0.8, 1.4, len / n), b.at(sx * (ROAD / 2 + 0.2), c[1] + (i - 0.5) * len / n, 0.1), rgb(176, 176, 170), M.Concrete), "curb", if sx > 0 then 90 else -90)
			end
		end
		local _ = s0
	end
	for s = 6, L - 12, 14 do
		b.put(ground, false, "Lane", V(0.6, 0.05, 7), b.at(0, s, 0.03), rgb(230, 210, 120), M.SmoothPlastic)
	end

	-- the houses, shoulder to shoulder down both sides
	local looks, lo, hi = spec.looks or { "shops", "brick", "apartment" }, (spec.heights or { 22, 40 })[1], (spec.heights or { 22, 40 })[2]
	local n = 0
	for _, sx in { -1, 1 } do
		local s = -26
		while s < L + 2 do
			n += 1
			local w = b.dice:NextInteger(25, 33)
			if side and side.x == sx and s + w > side.s - side.w / 2 and s < side.s + side.w / 2 then
				-- (what is left before the corner, then on from the other one)
				w = side.s - side.w / 2 - s
				if w < 12 then
					s = side.s + side.w / 2
					continue
				end
			elseif L + 2 - s - w < 14 then
				w = L + 2 - s
			end
			local h = b.dice:NextInteger(lo, hi)
			local tone = WALLS[(n * 3 + (spec.seed or 1)) % #WALLS + 1]
			local look = looks[n % #looks + 1]
			local house = kit.building(model, b.at(sx * (HALF + DEEP / 2), s + w / 2, 0).Position, DEEP, w - 1.4, h, {
				look = look, front = if sx < 0 then "e" else "w", hide = { [if sx < 0 then "w" else "e"] = true },
				color = tone, awning = STALLS[(n * 2) % #STALLS + 1],
			})
			if w > 20 then
				dress(b, house, sx, s + w / 2, w - 1.4, h, { look = look }, n)
			end
			-- (between two houses: a brick wall set back a step, never a slit of sky)
			b.put(model, false, "PartyWall", V(DEEP - 3, math.min(h, lo), 1.6), b.at(sx * (HALF + DEEP / 2 + 1.2), s + w, math.min(h, lo) / 2 + 0.6), rgb(96, 84, 78), M.Brick)
			s += w
		end
		-- the wall along their fronts, so nobody climbs an awning and is gone
		if side and side.x == sx then
			local a, z = side.s - side.w / 2, side.s + side.w / 2
			b.wall(sx * (HALF + 0.5), (a - 26) / 2, 1, a + 26)
			b.wall(sx * (HALF + 0.5), (z + L + 4) / 2, 1, L + 4 - z)
			b.wall(sx * (HALF + 2), side.s, 1, side.w)
		else
			b.wall(sx * (HALF + 0.5), L / 2 - 11, 1, L + 30)
		end
	end
	-- the house behind you, and the towers over the roofs
	kit.building(model, b.at(0, -26 - 15, 0).Position, HALF * 2 + 8, 26, math.floor((lo + hi) / 2) + 8, { look = "brick", front = "n", color = WALLS[(spec.seed or 1) % #WALLS + 1] })
	b.wall(0, -25, HALF * 2, 1)
	if not spec.open then
		-- (and the one at the far end, where nothing else closes it: a shelter does)
		local shut = false
		for _, t in spec.things or {} do
			shut = shut or t[1] == "shelter"
		end
		if not shut then
			kit.building(model, b.at(0, L + 17, 0).Position, HALF * 2 + 8, 26, hi, { look = looks[1], front = "s", color = WALLS[((spec.seed or 1) + 3) % #WALLS + 1] })
			b.wall(0, L + 3, HALF * 2, 1)
		end
	end
	for i, s in { 10, L * 0.45, L * 0.9 } do
		for _, sx in { -1, 1 } do
			if side and side.x == sx and math.abs(s - side.s) < 46 then
				continue
			end
			local h = b.dice:NextInteger(70, 120)
			kit.building(model, b.at(sx * (HALF + DEEP + 26 + i * 5), s, 0).Position, 34, 40, h, { style = if (i + (if sx > 0 then 1 else 0)) % 2 == 0 then "glass" else nil, look = "apartment", front = if sx < 0 then "e" else "w", shopfront = false, floor = 12, hide = { [if sx < 0 then "w" else "e"] = true } })
		end
	end
	-- the side street: houses down it, and somewhere for the Gate to stand
	if side then
		local sx, wide = side.x, side.w
		local walk = V(130, 1.2, 6)
		for _, z in { -1, 1 } do
			b.put(ground, true, "Pavement", walk, b.at(sx * (HALF + 65), side.s + z * (wide / 2 - 3), 0), CONCRETE, M.Pavement).CastShadow = false
			for i = 1, 3 do
				local w = 34
				kit.building(model, b.at(sx * (HALF + DEEP + 4 + (i - 0.5) * (w + 1)), side.s + z * (wide / 2 + 14), 0).Position, w - 1, 28, b.dice:NextInteger(lo, hi), { look = looks[(i + z) % #looks + 1], front = if z < 0 then "n" else "s", color = WALLS[(i * 2 + z) % #WALLS + 1] })
			end
		end
		kit.building(model, b.at(sx * (HALF + 150), side.s, 0).Position, 30, wide + 60, hi + 10, { look = "apartment", front = if sx < 0 then "e" else "w", shopfront = false })
	end
	-- lamps down both pavements, turn about
	for i, s in spec.lamps or { 20, 60, 100, 140, 180, 220, 260 } do
		if s < L - 6 then
			local sx = if i % 2 == 0 then 1 else -1
			if not (side and side.x == sx and math.abs(s - side.s) < side.w / 2 + 1) then
				kit.streetLamp(b.at(sx * (ROAD / 2 + 1.6), s, 0.6).Position, if sx > 0 then rad(90) else rad(-90), model, 15)
			end
		end
	end
	for _, t in spec.things or {} do
		if type(t.color) == "table" then
			t = table.clone(t)
			t.color = rgb(t.color[1], t.color[2], t.color[3])
		end
		THING[t[1]](b, t)
	end
end

function Place.make(spec: any, key: any): any
	local k = 1
	while slots[k] do
		k += 1
	end
	slots[k] = key
	local at = CFrame.new(Place.ORIGIN + V(0, 0, (k - 1) * Place.APART))
	local model = Instance.new("Model")
	model.Name = "Childhood" .. k
	local place = { model = model, at = at, slot = k }
	local ok, why = pcall(function()
		Map.apart(spec.seed or 1, function()
			build(spec, at, model)
		end)
	end)
	if not ok then
		Place.drop(place)
		error(why, 0)
	end
	model:SetAttribute("Childhood", k)
	model.Parent = workspace
	pcall(function()
		local WorldKit = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("WorldKit")) :: any
		WorldKit.watch(model)
	end)
	return place
end

function Place.drop(place: any)
	if place and slots[place.slot] ~= nil then
		slots[place.slot] = nil
	end
	if place and place.model then
		place.model:Destroy()
	end
end

return Place
