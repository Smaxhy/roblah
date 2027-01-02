--[[
	KETTLEHORN (BitLeveling, server): the ground of the arc "The Mountain That Breathes". It isn't on any map: it came
	up out of the sea this morning. Built only while that arc is on (server/HunterLive/IslandArcs), taken away after it.
	Everything here is this game's own.

	About as big as Jeju, and higher: black rock round one mountain whose rim stands 400 studs over the water.
	  south      the Black Sand and the relief camp; the Skillet behind it: crust over lava
	  east       the Organ: pipes of basalt with lava between them; northeast the Whistles: white terraces, steam jets
	  north      Lowharbor: a stone town out of the deep, in a basin the sea still fills
	  west       the Long Pour: a river of lava down to the sea; southwest the Glasswood: a forest burned to glass
	  the peak   the south face is shut by a plug of rock until the mountain blows it out; then up into the Kettle

	The same shape of module as Jeju: Island.land(), .spots, .rounds, .places, .seals, .build. Where lava stands and
	how high is Games/BitLeveling/LavaRules' alone: this module digs the beds for it.
		Island.basin                 the drowned town: { x0, z0, x1, z1 }; its water is the group "Deep" until it is drained
		Island.drain(root, k)        that water, so far out (1: gone)
		Island.change(root, B)       the eruption: what falls is gone, what is new is laid
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Land = require(script.Parent:WaitForChild("IslandLand"))
local Props = require(script.Parent:WaitForChild("IslandProps"))
local Ground = require(script.Parent:WaitForChild("IslandGround"))
local Rules = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("LavaRules")) :: any

local Boilover = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Boilover")) :: any

local V, C, A, M = Vector3.new, Color3.fromRGB, CFrame.Angles, Enum.Material
local pi = math.pi
local hash = Land.hash

local Island: any = { id = "kettlehorn", name = "Kettlehorn", half = { 1316, 980 } }

local PEAK = { x = 0, z = -170 }
local BLACKROCK, WARM, PALE = C(58, 56, 64), C(92, 78, 76), C(124, 118, 122)
local LAVA, DEEP = C(255, 128, 48), C(206, 62, 28)
local STONE, COPPER, VERDI = C(112, 134, 132), C(176, 112, 74), C(96, 160, 144) -- (the Deepwrights': their stone, their metal, and what the sea made of it)
Island.basin = { -196, -868, 196, -680 }

local function far(x: number, z: number): number
	return math.sqrt(((x - PEAK.x) / 1.28) ^ 2 + (z - PEAK.z) ^ 2)
end
-- (how high the mountain stands, by how far from its middle)
local PROFILE = { { 452, 42 }, { 396, 84 }, { 336, 140 }, { 276, 204 }, { 220, 276 }, { 168, 344 }, { 122, 402 } }
local function heightAt(r: number): number
	for i = 2, #PROFILE do
		local a, b = PROFILE[i - 1], PROFILE[i]
		if r >= b[1] then
			return a[2] + (b[2] - a[2]) * math.clamp((a[1] - r) / (a[1] - b[1]), 0, 1)
		end
	end
	return PROFILE[#PROFILE][2]
end
local FLOOR, SHORE = Rules.HEX.floor, Rules.HEX.shore -- (the pillars you fight on, and the shore of the lake)
local SKILLET, ORGAN, POUR = Rules.BY.skillet, Rules.BY.organ, Rules.BY.pour

-- (which of its four steps the Long Pour is on at a place: it goes down in falls, each straight across it)
local function pourStep(x: number, _: number): number
	local pts = POUR.shape[3]
	for i = 1, #pts - 1 do
		if pts[i][3] ~= pts[i + 1][3] and x > (pts[i][1] + pts[i + 1][1]) / 2 then
			return pts[i][3]
		end
	end
	return pts[#pts][3]
end

-- ── the shape ─────────────────────────────────────────────────────────────────
local function inside(x: number, z: number): number
	local d = Land.blob(x, z, 0, -40, 1196, 806)
	d = Land.join(d, Land.blob(x, z, -1084, 70, 190, 130), 60)
	d = Land.join(d, Land.blob(x, z, 1060, 70, 192, 172), 60)
	d = Land.join(d, Land.blob(x, z, 0, -794, 336, 166), 40)
	d = math.min(d, -Land.blob(x, z, 0, 900, 250, 232)) -- the landing
	d = math.min(d, -Land.blob(x, z, 860, 700, 270, 170, 0.3)) -- the southeast bay
	d = math.min(d, -Land.blob(x, z, -720, -800, 280, 170, -0.2)) -- the northwest bay
	d = math.min(d, -Land.blob(x, z, 1160, -430, 190, 130)) -- the east bay
	d = math.min(d, -Land.blob(x, z, -780, 760, 220, 130, -0.2)) -- the southwest bay
	d += Land.roll(x, z, 84, 5) * 17 + Land.roll(x, z, 31, 2) * 9
	-- (the bay stops short of the Organ: its floor has a bank all round)
	d = math.max(d, Rules.within(ORGAN, x, z) + 34)
	-- (the Long Pour built itself two arms out into the sea, and runs down between them)
	if x < -1000 and x > -1204 then
		d = math.max(d, Rules.within(POUR, math.max(x, -1186), z) + 40)
	end
	return d
end
-- (the town's basin: its bed is under the sea)
local function deep(x: number, z: number): number
	return Land.blob(x, z, 0, -774, 190, 92)
end
local function sunk(x: number, z: number): number?
	return if deep(x, z) > 0 then -1 else nil
end
local function raise(x: number, z: number, d: number): number
	local h = if d < 34 then 2 elseif d < 62 then 10 else 18 + math.min(20, (d - 62) * 0.055) + math.abs(Land.roll(x, z, 92, 4)) * 9 - 4
	-- the west cape and the east head: old rims, broken off
	local cape = Land.blob(x, z, -1084, 70, 150, 92)
	if cape > 0 and d > 12 then
		h = math.max(h, 34)
	end
	local head = Land.blob(x, z, 1064, 70, 150, 130)
	if head > 0 and d > 10 then
		h = math.max(h, 42 + math.min(24, head * 0.5))
	end
	-- the white terraces of the Whistles
	local t = Land.blob(x, z, 690, -286, 208, 142)
	if t > 0 then
		h = math.max(h, 50 + math.min(56, math.floor(t / 15) * 8))
	end
	-- the ring round the drowned town: a wall of old harbor
	local q = Land.blob(x, z, 0, -774, 232, 134)
	if q > 0 and deep(x, z) <= 0 then
		h = math.clamp(h, 10, 18)
	end
	-- the mountain: ribs of rock with gullies between them, steeper than any of its neighbors
	local r = far(x, z)
	if r < 452 then
		local a = math.atan2(x - PEAK.x, z - PEAK.z)
		local rib = math.sin(a * 7 + 0.8 + r * 0.006) * 15 + math.sin(a * 13 - r * 0.011) * 7 + Land.roll(x, z, 44, 8) * 9
		h = math.max(h, if r < 104 then Rules.BY.kettle.bed else heightAt(r) + rib * math.clamp((r - 100) / 70, 0.25, 1) * math.clamp((470 - r) / 90, 0.3, 1))
	end
	-- (the crater: a lake, and one strip of shore on the side where you come in)
	if math.abs(x) < 98 and z > -98 and z < -56 then
		return SHORE
	end
	-- the beds the lava lies in, and dry ground round each
	for _, f in { SKILLET, ORGAN } do
		local w = Rules.within(f, x, z)
		if w > 4 then
			return f.bed
		elseif w > -34 then
			h = math.max(h, 26)
		end
	end
	local w = Rules.within(POUR, x, z)
	if w > -66 then -- (two cells of bank: a single one is levelled again)
		local at = pourStep(x, z)
		if w > -8 then -- (never narrower than two cells: a lone one is filled in again)
			return math.max(2, at - 8)
		end
		h = pourStep(x + 28, z) + 8 -- (a bank that stands over it even when it is high, and over the step above it)
	end
	return h
end
local KINDS = {
	sand = { top = C(66, 62, 70), alt = C(48, 46, 54), mat = M.Sand, rock = C(50, 48, 56) },
	basalt = { top = C(78, 78, 88), alt = C(58, 58, 68), mat = M.Basalt, rock = C(56, 56, 66), side = M.Basalt },
	ash = { top = C(134, 126, 124), alt = C(104, 98, 100), mat = M.Sand, rock = C(66, 62, 68), side = M.Basalt },
	rust = { top = C(108, 76, 66), alt = C(82, 62, 60), mat = M.Slate, rock = C(62, 52, 56), side = M.Basalt },
	crust = { top = C(74, 54, 50), alt = C(48, 42, 46), mat = M.Slate, rock = C(52, 44, 48), side = M.Basalt },
	glass = { top = C(104, 104, 112), alt = C(76, 78, 90), mat = M.Slate, rock = C(60, 62, 74), side = M.Basalt },
	white = { top = C(236, 228, 214), alt = C(212, 200, 186), mat = M.Limestone, rock = C(178, 166, 156), side = M.Limestone },
	drowned = { top = C(98, 122, 120), alt = C(72, 98, 100), mat = M.Slate, rock = C(66, 84, 90), side = M.Slate },
	scree = { top = C(84, 78, 84), alt = C(62, 58, 66), mat = M.Slate, rock = C(54, 52, 62), side = M.Basalt },
	burnt = { top = C(70, 54, 56), alt = C(48, 42, 48), mat = M.Slate, rock = C(46, 42, 50), side = M.Basalt },
	crater = { top = C(66, 58, 62), alt = C(92, 72, 68), mat = M.Slate, rock = C(52, 48, 56), side = M.Basalt },
}
local WOOD = { -800, 230, 268, 226 }
-- where the Hunter of the great film stands when it is over (client/Films "volcano"), and which way they look
Island.rock = Boilover.rock
local function wood(x: number, z: number): number
	return Land.blob(x, z, WOOD[1], WOOD[2], WOOD[3], WOOD[4])
end
local function kindOf(x: number, z: number, y: number, d: number): string
	local r = far(x, z)
	if deep(x, z) > -40 then
		return "drowned"
	elseif r < 110 then
		return "crater"
	elseif r < 440 and y > 200 then
		return "burnt"
	elseif r < 440 and y > 60 then
		return "scree"
	elseif Land.blob(x, z, 690, -286, 216, 150) > 0 and y > 40 then
		return "white"
	elseif Rules.within(SKILLET, x, z) > -30 or Rules.within(POUR, x, z) > -40 then
		return "crust"
	elseif Rules.within(ORGAN, x, z) > -30 then
		return "basalt"
	elseif y < 12 then
		return "sand"
	elseif wood(x, z) > 0 then
		return "glass"
	end
	local n = Land.roll(x, z, 120, 9)
	return if n > 0.34 then "rust" elseif n < -0.42 then "basalt" else "ash"
end

-- ── the ways ──────────────────────────────────────────────────────────────────
local TROD, SLAB, FLOW, OLD = C(126, 112, 108), C(96, 92, 98), C(70, 60, 64), C(126, 144, 138)
local paths = {
	{ id = "strand", w = 26, look = SLAB, mat = M.Slate, nodes = { { 0, 5, 668 }, { 0, 10, 590 }, { 0, 18, 500 } } },
	-- the new way up: lava that ran out of the crack in the south face, gone cold (nobody gets to it until the plug is blown out)
	{ id = "stair", w = 22, look = FLOW, mat = M.Basalt, bank = BLACKROCK, nodes = { { 0, 18, 500 }, { 60, 34, 404 }, { -66, 50, 330 }, { 80, 76, 258 }, { -84, 110, 186 }, { 84, 152, 124 }, { -56, 196, 66 }, { 22, 234, 14 }, { 0, 252, -34 }, { 0, SHORE, -54 }, { 0, SHORE, -74 } } },
	{ id = "east", w = 20, look = TROD, nodes = { { 0, 18, 500 }, { 180, 18, 510 }, { 330, 26, 480 }, { 452, 26, 440 }, { 590, 26, 420 }, { 724, 26, 376 }, { 806, 34, 230 }, { 858, 42, 70 }, { 838, 50, -90 }, { 772, 58, -214 }, { 862, 58, -268 }, { 862, 58, -356 }, { 780, 58, -436 }, { 640, 58, -430 }, { 540, 42, -520 }, { 400, 26, -596 }, { 240, 18, -630 }, { 96, 18, -632 } } },
	{ id = "head", w = 16, look = TROD, nodes = { { 858, 42, 70 }, { 960, 50, 74 }, { 1060, 58, 70 } } },
	{ id = "loft", w = 14, look = SLAB, mat = M.Basalt, plain = true, nodes = { { 590, 26, 420 }, { 618, 34, 468 }, { 660, 42, 494 } } },
	{ id = "terrace", w = 16, look = C(216, 204, 190), mat = M.Limestone, plain = true, nodes = { { 772, 58, -214 }, { 806, 66, -290 }, { 752, 82, -352 }, { 690, 98, -340 }, { 640, 106, -290 } } },
	{ id = "north", w = 20, look = TROD, nodes = { { 96, 18, -632 }, { -96, 18, -632 }, { -260, 26, -606 }, { -420, 34, -534 }, { -560, 50, -440 }, { -651, 58, -308 } } },
	{ id = "pourbridge", w = 14, bridge = true, own = true, nodes = { { -651, 58, -308 }, { -656, 58, -196 } } },
	{ id = "west", w = 20, look = TROD, nodes = { { -656, 58, -196 }, { -724, 42, -90 }, { -756, 34, 40 }, { -770, 34, 160 }, { -704, 26, 290 }, { -584, 26, 414 }, { -430, 26, 486 }, { -230, 26, 506 }, { 0, 18, 500 } } },
	{ id = "cape", w = 16, look = TROD, nodes = { { -756, 34, 40 }, { -880, 34, 20 }, { -1000, 34, 50 }, { -1090, 34, 70 } } },
	{ id = "shore", w = 16, look = TROD, nodes = { { -880, 34, 20 }, { -960, 26, -110 }, { -1030, 10, -214 } } },
	{ id = "dyke", w = 12, look = C(92, 72, 68), mat = M.Basalt, plain = true, nodes = { { -330, 26, 494 }, { -324, 24, 446 }, { -318, 18, 418 }, { -306, 20, 386 }, { -300, 26, 344 } } },
	-- up from the water, under the wave, to the road by the Skillet
	{ id = "held", w = 17, look = FLOW, mat = M.Basalt, plain = true, nodes = { { -403, 2, 742 }, { -396, 2, 722 }, { -387, 10, 668 }, { -380, 18, 624 }, { -352, 20, 556 }, { -330, 26, 494 } } },
	{ id = "quay", w = 18, look = OLD, mat = M.Cobblestone, plain = true, bank = C(82, 98, 100), nodes = { { 0, 18, -632 }, { 0, 12, -664 }, { 0, 2, -696 }, { 0, -6, -728 }, { 0, -6, -768 } } },
}
local pads = {
	{ x = 0, z = 590, r = 116, y = 10 }, -- the camp
	{ x = 0, z = 484, r = 44, y = 18 },
	{ x = -300, z = 330, r = 34, y = 26 }, -- the rock in the Skillet, with the station on it
	{ x = 664, z = 498, r = 36, y = 42 }, -- the loft of the Organ
	{ x = 636, z = -290, r = 44, y = 106 }, -- the top terrace
	{ x = 704, z = -308, r = 24, y = 82 },
	{ x = 1070, z = 70, r = 48, y = 58 }, -- the east head
	{ x = -1096, z = 74, r = 48, y = 34 }, -- the west cape
	{ x = -838, z = 238, r = 40, y = 26 }, -- the clearing in the Glasswood
	{ x = -1040, z = -214, r = 30, y = 10 }, -- where the Pour meets the sea
	{ x = 0, z = -632, r = 40, y = 18 }, -- over Lowharbor
	{ x = 0, z = -68, r = 24, y = SHORE }, -- the shore of the Kettle
}

local made: any = nil
function Island.land(pace: (() -> ())?): any
	if not made then
		made = Land.new({
			half = Island.half, cell = 28, step = 8, shore = 2, bed = -4,
			crags = 0.3, shade = C(20, 18, 24), scored = true,
			inside = inside, raise = raise, kind = kindOf, kinds = KINDS, sunk = sunk,
			paths = paths, rooms = {}, pads = pads,
		}, pace)
		-- (the crater's floor is pillars in a lake: whoever asks what they'd stand on there is told so)
		made.bedrock = made.floor
		function made.floor(x: number, z: number): number
			local k = Rules.hexAt(x, z)
			local y = made.bedrock(x, z)
			return if k and Rules.HEXES[k].kind ~= "deep" then math.max(y, Rules.hexRest(k)) else y
		end
	end
	return made
end

Island.east, Island.north = 1500, nil
Island.spots = {
	land = { 0, 722 },
	boat = { 9, 756 },
	camp = { 0, 590 },
	campSpawns = { { -150, 490 }, { 160, 516 }, { 60, 440 }, { -80, 450 } },
	fires = { { -58, 612 }, { 70, 566 }, { -40, 530 } },
	station = { -300, 330 },
	gauges = { { -120, 420 }, { -470, 440 }, { 424, 396 }, { 620, -440 }, { -604, -330 } }, -- listening stones, by the edge of the lava
	valves = { { 836, -250 }, { 712, -312 }, { 640, -268 } },
	people = { { 661, 495 }, { 1070, 66 }, { -1090, 80 } },
	pilot = { -838, 238 },
	nests = { { -650, 380 }, { -1036, -206 } },
	packs = { { 770, 300 }, { -480, -500 }, { 320, -616 }, { -740, 90 } },
	hearts = { { 80, 258 }, { -84, 186 }, { -56, 66 } }, -- on the new way, in order
	drum = { 0, -774 },
	chests = { { -300, 352 }, { 688, 512 }, { 628, -312 }, { -1112, 58 }, { -66, -70 } },
	crater = { 0, -170 },
	boilover = { -396, 716 }, -- under the great wave
	front = { nest = { -66, 330 }, queen = { 22, 14 } },
	runner = { -26, -36 },
	bossFrom = { 0, -230 },
	peak = { 0, -170 },
}
Island.rounds = {
	{ { 180, 510 }, { 330, 480 }, { 452, 440 }, { 590, 420 } },
	{ { 806, 230 }, { 858, 70 }, { 838, -90 } },
	{ { 640, -430 }, { 540, -520 }, { 400, -596 } },
	{ { 96, -632 }, { -96, -632 }, { -260, -606 }, { -420, -534 } },
	{ { -724, -90 }, { -756, 40 }, { -770, 160 }, { -704, 290 } },
	{ { -584, 414 }, { -430, 486 }, { -230, 506 } },
}
Island.places = {
	{ "Station", "land" }, { "Black Sand", "camp" }, { "The Skillet", "station" }, { "The Organ", "people", 1 }, { "The Whistles", "valves", 3 },
	{ "Lowharbor", "drum" }, { "The Long Pour", "nests", 2 }, { "The Glasswood", "pilot" }, { "The Kettle", "crater" }, { "The Boilover", "boilover" },
}
Island.seals = {
	{ name = "StairSeal", at = { 58, 34, 406 }, size = V(64, 44, 26), turn = -0.66 },
	{ name = "RimSeal", at = { 0, SHORE, -50 }, size = V(64, 62, 5), turn = 0 },
	{ name = "HarborSeal", at = { 0, 12, -662 }, size = V(30, 30, 5), turn = 0 },
}

-- ── what grows here now, and what was built down there ───────────────────────────────────────────
-- a tree of the Glasswood: charred, and what was its crown hangs from it as glass (client/LavaWorld draws that over
-- the bare trunk laid here: Hunter/LavaSkin.tree)
local GLASS = { C(148, 170, 176), C(196, 150, 112), C(120, 150, 138), C(176, 186, 196) }
function Island.tree(B: any, at: Vector3, h: number, k: number)
	local lean = A((hash(at.X, at.Z) - 0.5) * 0.16, hash(at.Z, k) * 6, (hash(k, at.X) - 0.5) * 0.16)
	local p = B.put("GlassTrunk", at + lean:VectorToWorldSpace(V(0, h * 0.36, 0)), V(h * 0.1, h * 0.72, h * 0.1), C(44, 40, 44), M.Wood, true, lean, { shadow = true })
	p:SetAttribute("Tree", k)
end
-- a dome of the Deepwrights: rings of dressed stone, a round door, one lit window (r: across)
function Island.dome(B: any, at: Vector3, r: number, turn: number, lit: boolean?)
	local tone = STONE:Lerp(C(74, 92, 96), hash(at.X, at.Z) * 0.5)
	local h = r * 0.3
	B.drum("DomeRing", at + V(0, h * 0.5, 0), r, h, tone, M.Slate, true, { shadow = true })
	B.drum("DomeRing", at + V(0, h * 1.35, 0), r * 0.86, h * 0.8, tone:Lerp(C(255, 255, 255), 0.06), M.Slate, true)
	B.drum("DomeRing", at + V(0, h * 2.05, 0), r * 0.62, h * 0.7, tone:Lerp(VERDI, 0.25), M.Slate, true)
	B.drum("DomeCap", at + V(0, h * 2.55, 0), r * 0.34, h * 0.5, COPPER:Lerp(VERDI, 0.7), M.CorrodedMetal, true)
	local out = V(math.sin(turn), 0, math.cos(turn))
	B.put("DomeDoor", at + out * (r * 0.485) + V(0, h * 0.52, 0), V(r * 0.2, h * 0.9, r * 0.06), C(40, 50, 56), M.Slate, false, A(0, turn, 0))
	for s = -1, 1, 2 do
		B.put("DomeJamb", at + out * (r * 0.5) + V(math.cos(turn), 0, -math.sin(turn)) * (s * r * 0.13) + V(0, h * 0.5, 0), V(r * 0.05, h, r * 0.08), COPPER:Lerp(VERDI, 0.5), M.CorrodedMetal, false, A(0, turn, 0))
	end
	if lit then
		local w = B.put("DomeWindow", at + V(math.sin(turn + 0.9), 0, math.cos(turn + 0.9)) * (r * 0.44) + V(0, h * 1.35, 0), V(r * 0.1, h * 0.36, r * 0.05), C(255, 176, 96), M.Neon, false, A(0, turn + 0.9, 0))
		return w
	end
	return nil
end
-- a kettledrum: a copper bowl on three feet, a skin of something that lived very deep
function Island.drum(B: any, at: Vector3, r: number)
	for k, q in { { 0.4, 0.16, 0.2 }, { 0.68, 0.34, 0.24 }, { 0.9, 0.56, 0.24 }, { 1, 0.78, 0.22 } } do
		B.drum("DrumBowl", at + V(0, r * q[2], 0), r * q[1], r * q[3], COPPER:Lerp(VERDI, 0.5 - k * 0.1), M.CorrodedMetal, true, { shadow = k == 4 })
	end
	B.drum("DrumRim", at + V(0, r * 0.9, 0), r * 1.06, r * 0.07, COPPER, M.Metal, true)
	B.drum("DrumSkin", at + V(0, r * 0.945, 0), r * 0.94, r * 0.03, C(214, 196, 164), M.Fabric, true)
	for k = 0, 2 do
		local a = k / 3 * pi * 2 + 0.4
		B.put("DrumFoot", at + V(math.cos(a) * r * 0.4, r * 0.14, math.sin(a) * r * 0.4), V(r * 0.1, r * 0.4, r * 0.1), COPPER:Lerp(VERDI, 0.6), M.CorrodedMetal, false, A(0.2 * math.sin(a), 0, -0.2 * math.cos(a)))
	end
end
-- a stone drummer, sitting (h tall): the people who lived here, as they cut themselves
function Island.drummer(B: any, at: Vector3, h: number, turn: number, broken: boolean?)
	local cf = CFrame.new(at) * A(0, turn, 0)
	local tone = STONE:Lerp(C(86, 104, 106), hash(at.X, at.Z) * 0.6)
	local function put(n, x, y, z, w, t, d, c, r)
		return B.put(n, cf:PointToWorldSpace(V(x, y, z) * h), V(w, t, d) * h, c or tone, M.Slate, n == "Plinth", A(0, turn, 0) * (r or CFrame.identity), { shadow = h > 16 })
	end
	put("Plinth", 0, 0.06, 0, 0.62, 0.14, 0.6, tone:Lerp(C(40, 52, 58), 0.4))
	put("Legs", 0, 0.2, 0.06, 0.52, 0.16, 0.4)
	put("Body", 0, 0.46, 0, 0.36, 0.38, 0.2)
	if not broken then
		put("Head", 0, 0.765, 0, 0.22, 0.24, 0.22, tone:Lerp(C(255, 255, 255), 0.07))
	else
		B.put("Head", V(at.X + math.cos(turn) * h * 0.55, at.Y + h * 0.1, at.Z + math.sin(turn) * h * 0.4), V(0.22, 0.24, 0.22) * h, tone, M.Slate, false, A(0.4, turn + 1, 0.9))
	end
	for s = -1, 1, 2 do
		put("Arm", s * 0.24, 0.5, 0.1, 0.11, 0.12, 0.34, nil, A(0.35, -s * 0.2, 0))
	end
	put("Lap drum", 0, 0.36, 0.26, 0.3, 0.12, 0.24, COPPER:Lerp(VERDI, 0.75))
end

-- how high the pipes stand out there: { x, z, how many, across, tall }
local PIPES = {
	{ 470, 378, 5, 15, 40 }, { 506, 486, 6, 14, 54 }, { 540, 350, 6, 15, 66 }, { 570, 520, 5, 14, 44 }, { 640, 336, 5, 15, 52 }, { 690, 316, 5, 14, 70 },
	{ 700, 440, 6, 15, 60 }, { 744, 452, 4, 14, 38 }, { 612, 540, 5, 13, 34 }, { 440, 500, 4, 14, 46 },
}

function Island.build(B: any, sign: any)
	local land = Island.land()
	local function on(x: number, z: number, up: number?): Vector3
		return V(x, land.top(x, z) + (up or 0), z)
	end
	local function clear(x: number, z: number, m: number): boolean
		if Boilover.covers(x, z, m + 4) then
			return false
		end
		for _, p in land.paths do
			if Land.onPath(p, x, z) < p.w / 2 + m then
				return false
			end
		end
		return true
	end
	local hot = {} -- (what glows by itself, for the lights: { part, range })
	B.group("Land")
	land.build(B)
	Props.sea(B, land, { color = C(24, 104, 122), shelf = C(78, 88, 92), rock = C(56, 56, 66), top = C(74, 68, 76), gap = { x = 0, z = 830, r = 170 }, free = function(x: number, z: number): boolean
		return Boilover.covers(x, z, 60) or Boilover.covers(x, z - 120, 0)
	end, stacks = 18, east = Island.east, hole = Island.basin })
	B.group("Shore")
	Props.surf(B, land, 2)

	-- ── LAVA ── one sheet a stretch (client/LavaWorld lifts them with the breath, and lays crust and light on them)
	B.group("Lava")
	local function sheet(f: any, x: number, z: number, w: number, d: number, y: number, turn: number?, tilt: number?): BasePart
		local p = B.put("LavaSheet", V(x, y - 1, z), V(w, 2, d), LAVA, M.CrackedLava, false, A(0, turn or 0, 0) * A(tilt or 0, 0, 0))
		p:SetAttribute("Field", f.id)
		p:SetAttribute("Rest", y)
		return p
	end
	-- (the sheets lie in the beds of the land itself, cell by cell, and reach a little into the rock round them: the bank
	-- stands over the lava at its highest, and no edge of a sheet is ever seen)
	local c = land.cell
	local function beds(f: any, i0: number, i1: number, j0: number, j1: number, bed: (number, number) -> number?): { [number]: { [number]: number } }
		local rows, all = {}, {}
		for j = j0, j1 do
			all[j] = {}
			local i = i0
			while i <= i1 do
				local y = bed((i + 0.5) * c, (j + 0.5) * c)
				if y then
					local from = i
					all[j][i] = y
					while i < i1 and bed((i + 1.5) * c, (j + 0.5) * c) == y do
						i += 1
						all[j][i] = y
					end
					-- (a row just like the one before it makes that one longer)
					local joined = false
					for _, r in rows do
						if r.a == from and r.b == i and r.y == y and r.j1 == j - 1 then
							r.j1, joined = j, true
						end
					end
					if not joined then
						table.insert(rows, { a = from, b = i, j0 = j, j1 = j, y = y })
					end
				end
				i += 1
			end
		end
		for _, r in rows do
			-- (not out over a fall: there the next sheet down begins)
			local w0, w1 = 3, 3
			for j = r.j0, r.j1 do
				local l, q = all[j][r.a - 1], all[j][r.b + 1]
				w0, w1 = if l and l ~= r.y or not land.isLand((r.a - 0.5) * c, (j + 0.5) * c) then 0 else w0, if q and q ~= r.y then 0 else w1
			end
			sheet(f, (r.a + r.b + 1) / 2 * c + (w1 - w0) / 2, (r.j0 + r.j1 + 1) / 2 * c, (r.b - r.a + 1) * c + w0 + w1, (r.j1 - r.j0 + 1) * c + 6, r.y)
		end
		return all
	end
	for _, f in { SKILLET, ORGAN } do
		local s = f.shape
		local r = math.max(s[4], s[5]) + c
		beds(f, math.floor((s[2] - r) / c), math.floor((s[2] + r) / c), math.floor((s[3] - r) / c), math.floor((s[3] + r) / c), function(x: number, z: number): number?
			return if Rules.within(f, x, z) > -24 and land.isLand(x, z) and land.ledge(x, z) < f.high then f.rest else nil
		end)
	end
	do
		-- (the lake in the crater: a sheet for each row, as wide as the crater is there)
		local K = Rules.BY.kettle
		for k = 0, 6 do
			local z = K.shape[3] - K.shape[5] + (k + 0.5) * K.shape[5] * 2 / 7
			sheet(K, 0, z, if k == 0 or k == 6 then 262 else K.shape[4] * 2, K.shape[5] * 2 / 7 + 0.4, K.rest)
		end
	end
	do
		local function bed(x: number, z: number): number?
			if Rules.within(POUR, x, z) <= -8 or x < -1204 or not land.isLand(x, z) then
				return nil
			end
			local at = pourStep(x, z)
			return if land.ledge(x, z) < at + 2.6 then at + POUR.rest else nil
		end
		local rows = beds(POUR, math.floor(-1232 / c), math.floor(-400 / c), math.floor(-400 / c), math.floor(-180 / c), bed)
		-- its falls: wherever a cell of it lies next to a lower one, a curtain over the edge between them
		local runs = {}
		for j, row in rows do
			for i, y in row do
				local low = row[i - 1]
				if low and low < y - 1 then
					table.insert(runs, { i = i, j = j, n = 1, y = y, low = low })
				elseif not low then
					-- (its mouth, into the sea; or over a low place in its bank)
					local x, z = (i - 0.5) * c, (j + 0.5) * c
					local g = if land.isLand(x, z) then land.ledge(x, z) else -7
					if g < y - 1 then
						table.insert(runs, { i = i, j = j, n = 1, y = y, low = g })
					end
				end
			end
		end
		table.sort(runs, function(p, q)
			return if p.i ~= q.i then p.i > q.i else p.j < q.j
		end)
		for n = #runs, 2, -1 do
			local p, q = runs[n - 1], runs[n]
			if p.i == q.i and p.y == q.y and p.low == q.low and p.j + p.n == q.j then
				p.n += q.n
				table.remove(runs, n)
			end
		end
		for _, r in runs do
			-- (a fall: the lip bends over, the face hangs, clear of the rock's own columns)
			local tall = r.y - r.low
			B.put("LavaFall", V(r.i * c - 5.8, (r.y + r.low) / 2 + 1.5, (r.j + r.n / 2) * c), V(r.n * c, tall + 5, 5), LAVA, M.CrackedLava, false, A(0, pi / 2, 0) * A(0.06, 0, 0))
		end
		-- its spring: out of a gash in the mountain
		B.put("LavaFall", V(-420, 104, -212), V(40, 70, 5), LAVA, M.CrackedLava, false, A(0, -pi / 2 + 0.1, 0) * A(-0.2, 0, 0))
		for s2 = -1, 1, 2 do
			B.put("Basalt", V(-414, 96, -212 + s2 * 29), V(20, 104, 18), BLACKROCK, M.Basalt, true, A(0.04, s2 * 0.3, 0.05), { shadow = true })
		end
		B.put("Basalt", V(-404, 146, -212), V(18, 20, 74), BLACKROCK:Lerp(PALE, 0.1), M.Basalt, true, A(0.02, 0.1, 0.05), { shadow = true })
	end

	-- ── the plates of the Skillet, and the rocks in it ── (server/HunterLive/LavaRules breaks them)
	B.group("Crust")
	for _, q in Rules.plates() do
		local open = clear(q.x, q.z, 9)
		for i = -1, 1 do
			for j = -1, 1 do
				open = open and land.ledge(q.x + i * 10, q.z + j * 9) < 14
			end
		end
		if open and Rules.within(SKILLET, q.x, q.z) > 3 then
			local w = Rules.CRUST.size
			local p = B.put("CrustPlate", V(q.x + (hash(q.n, 1) - 0.5) * 2, 16.6 + hash(q.n, 2) * 0.24, q.z + (hash(q.n, 3) - 0.5) * 2), V(w - 1.4 - hash(q.n, 4) * 2, 2.8, w * 0.9 - 1.2 - hash(q.n, 5) * 2), C(72, 58, 56):Lerp(C(42, 38, 44), hash(q.n, 6)), M.Basalt, true, A(0, (hash(q.n, 7) - 0.5) * 0.22, 0))
			p:SetAttribute("Plate", q.n)
		end
	end
	B.group("Skillet")
	for k, r in ipairs(Rules.ROCKS) do
		if k > 1 then
			for q = 0, 4 do
				local a = q / 5 * pi * 2 + k
				local w = r[3] * 0.52
				B.put("Basalt", V(r[1] + math.cos(a) * r[3] * 0.24, Rules.ROCKS.top / 2 - (q % 3) * 1.4, r[2] + math.sin(a) * r[3] * 0.24), V(w, Rules.ROCKS.top + 2, w), BLACKROCK:Lerp(PALE, hash(k, q) * 0.3), M.Basalt, true, A(0, a, 0))
			end
			B.drum("RockTop", V(r[1], Rules.ROCKS.top - 0.6, r[2]), r[3], 1.4, C(108, 98, 100), M.Slate, true)
		end
	end
	-- Dr. Crewe's station: a hut on legs, an antenna, instruments
	do
		local s = Island.spots.station
		local at = on(s[1] + 10, s[2] - 10)
		B.put("StationFloor", at + V(0, 2.2, 0), V(16, 1, 13), C(150, 156, 162), M.DiamondPlate, true, A(0, 0.3, 0))
		for i = -1, 1, 2 do
			for j = -1, 1, 2 do
				B.put("Post", at + A(0, 0.3, 0):VectorToWorldSpace(V(i * 7, 1, j * 5.4)), V(0.9, 3, 0.9), C(90, 96, 104), M.Metal, true, A(0, 0.3, 0))
			end
		end
		B.put("StationWall", at + A(0, 0.3, 0):VectorToWorldSpace(V(0, 6.6, -5.6)), V(15, 8, 0.8), C(226, 120, 62), M.Metal, true, A(0, 0.3, 0), { shadow = true })
		for i = -1, 1, 2 do
			B.put("StationWall", at + A(0, 0.3, 0):VectorToWorldSpace(V(i * 7.4, 6.6, -1.6)), V(0.8, 8, 8.6), C(226, 120, 62), M.Metal, true, A(0, 0.3, 0))
		end
		B.put("StationRoof", at + A(0, 0.3, 0):VectorToWorldSpace(V(0, 11.2, -1)), V(17.6, 0.8, 13), C(236, 238, 240), M.Metal, true, A(0, 0.3, 0) * A(-0.1, 0, 0), { shadow = true })
		B.put("Console", at + A(0, 0.3, 0):VectorToWorldSpace(V(-2, 4.6, -4)), V(8, 3.6, 2.4), C(76, 84, 96), M.Metal, true, A(0, 0.3, 0))
		B.put("Screen", at + A(0, 0.3, 0):VectorToWorldSpace(V(-2, 6.9, -4.4)), V(6.4, 2.4, 0.3), C(120, 220, 226), M.Neon, false, A(0, 0.3, 0) * A(-0.2, 0, 0))
		B.put("Mast", at + V(9, 13, -7), V(0.7, 26, 0.7), C(196, 200, 206), M.Metal, false)
		B.put("Dish", at + V(9, 20, -6), V(5.4, 5.4, 0.8), C(230, 232, 236), M.Metal, false, A(0.5, 0.4, 0))
		Props.crates(B, on(s[1] - 14, s[2] + 6), 0.7, 3)
		Props.lantern(B, on(s[1] - 6, s[2] + 16), C(255, 214, 140), 44)
	end

	-- ── THE BLACK SAND ── where the boats come in, and the camp
	-- THE BOILOVER (Hunter/Boilover): the wave that was put to stone, and the rock in the water before it
	B.group("Boilover")
	for k, q in Boilover.slabs(land.breathe) do
		local at = q.cf.Position
		if at.Y + q.size.Y / 2 > (if land.isLand(at.X, at.Z) then land.floor(at.X, at.Z) - 3 else -4) then
			B.put("HeldStone", at, q.size, C(64, 64, 74):Lerp(C(46, 46, 54), hash(k, 7)), M.Basalt, true, q.cf.Rotation, if q.wedge then { wedge = true } else nil)
		end
	end
	for k, q in Boilover.toes() do
		B.put("HeldStone", q.cf.Position, q.size, C(58, 58, 68):Lerp(C(46, 46, 54), hash(k, 8)), M.Basalt, true, q.cf.Rotation)
	end
	B.put("HeldStone", Boilover.PERCH.cf.Position, Boilover.PERCH.size, C(60, 60, 70), M.Basalt, true, Boilover.PERCH.cf.Rotation)
	do
		-- (the light of its cracks, for whoever walks under it)
		for k = 0, 2 do
			local p = B.put("SeamLight", Boilover.frame * V(Boilover.DOOR.x + (if k == 1 then 5 else -4), if k == 1 then 5 else 13, -62 - k * 26), V(0.4, 0.4, 0.4), C(255, 150, 80), M.Neon, false, nil, { clear = 1 })
			B.lamp(p, C(255, 150, 84), 27, 2.2)
		end
		-- (a lamp somebody hung in the way through)
		local at = Boilover.frame * V(Boilover.DOOR.x + 6.4, 0, -86)
		Props.lantern(B, on(at.X, at.Z), C(255, 214, 140), 30)
	end
	Props.sign(B, on(-350, 606), 2.9, "THE BOILOVER  ↓\nit stopped here", sign)
	B.group("Landing")
	Props.pier(B, V(0, 5, 660), V(0, 5, 800), 22)
	Props.boat(B, V(24, -1, 762), 0, C(206, 92, 52))
	Props.boat(B, V(-30, -1, 742), 0.5, C(70, 104, 128))
	for k = 0, 4 do
		Props.lantern(B, V(if k % 2 == 0 then 10 else -10, 5, 674 + k * 29), C(255, 214, 140), if k % 2 == 0 then 34 else nil)
	end
	Props.crates(B, V(-7, 5, 742), 0.3, 3)
	Props.sign(B, V(0, 5, 684), 0, "KETTLEHORN  ·  RELIEF LANDING", sign)
	B.group("Camp")
	Props.tent(B, on(34, 610), -0.8, C(236, 240, 236), true)
	Props.tent(B, on(-34, 606), 0.8, C(196, 96, 62))
	Props.tent(B, on(52, 574), -1.3, C(196, 96, 62))
	Props.crates(B, on(24, 574), 0.5, 4)
	Props.crates(B, on(-24, 572), -0.5, 3)
	Props.lantern(B, on(-15, 622), C(255, 214, 140), 46)
	Props.lantern(B, on(18, 588), C(255, 214, 140), 46)
	for k, a in { -0.5, -0.17, 0.17, 0.5 } do
		Props.barricade(B, on(math.sin(a) * 96, 590 - math.cos(a) * 66), a, 15)
	end
	-- sea casks: cold water out of the deep, for whoever has no frost of their own
	for k = 0, 4 do
		local at = on(-44 + k * 4.6, 576 + (k % 2) * 4)
		Props.barrel(B, at, C(74, 148, 176))
	end
	Props.sign(B, on(-30, 508), 0.2, "THE KETTLE  ↑\nshut by a rockfall", sign)
	Props.sign(B, on(48, 516), 0.2, "ORGAN · WHISTLES  →", sign)
	Props.sign(B, on(-66, 496), 0.4, "←  SKILLET · GLASSWOOD", sign)
	-- the hulls the mountain lifted out of the sea with it
	Props.boat(B, on(-150, 632), 1.2, C(120, 88, 74), 0.24)
	Props.boat(B, on(168, 616), -0.8, C(92, 108, 112), -0.2)

	-- ── THE ORGAN ──
	B.group("Organ")
	local floors = {}
	for k, p in PIPES do
		-- (a bundle: tall ones behind, short ones you can climb in front)
		for q = 0, p[3] - 1 do
			local a = q / p[3] * pi * 2 + k * 0.7
			local rr = if q == 0 then 0 else p[4] * 0.92
			local x, z = p[1] + math.cos(a) * rr, p[2] + math.sin(a) * rr
			if clear(x, z, p[4] * 0.5 + 1.5) then
				local step = if q % p[3] == 1 then 24.4 elseif q % p[3] == 2 then 30 else 34 + (p[5] - 34) * (0.4 + hash(k, q) * 0.7)
				B.put("Basalt", V(x, step / 2, z), V(p[4], step, p[4]), BLACKROCK:Lerp(C(120, 118, 128), hash(q, k) * 0.45), M.Basalt, true, A(0, a, 0), { shadow = step > 32 })
				if step < 26 then
					table.insert(floors, V(x, step, z))
				end
			end
		end
	end

	-- ── THE WHISTLES ── white terraces with a blue pool on each, and the jets
	B.group("Whistles")
	local POOL = { C(96, 206, 214), C(126, 220, 208), C(72, 176, 206) }
	for k, p in { { 836, -196, 30 }, { 690, -196, 26 }, { 860, -300, 30 }, { 800, -380, 26 }, { 620, -360, 24 }, { 596, -236, 22 }, { 736, -280, 20 } } do
		if clear(p[1], p[2], p[3] * 0.62) then
			local at = on(p[1], p[2])
			B.drum("Sinter", at + V(0, 0.4, 0), p[3] * 1.16, 1.6, C(244, 236, 222), M.Limestone, true)
			B.drum("SpringPool", at + V(0, 1.25, 0), p[3], 0.3, POOL[k % 3 + 1], M.Glass, false, { clear = 0.1 })
			B.drum("SpringEye", at + V(0, 1.3, 0), p[3] * 0.42, 0.3, C(38, 112, 150), M.Glass, false, { clear = 0.05 })
			B.drum("SpringRust", at + V(0, 0.9, 0), p[3] * 1.3, 0.7, C(222, 150, 88), M.Limestone, false)
		end
	end
	for k, j in Rules.JETS do
		local at = on(j[1], j[2])
		B.drum("JetRing", at + V(0, 0.3, 0), Rules.JET.r * 2, 1, C(250, 244, 234), M.Limestone, true)
		local eye = B.drum("JetEye", at + V(0, 0.75, 0), Rules.JET.r * 1.1, 0.3, C(60, 74, 82), M.Slate, false)
		eye:SetAttribute("Jet", k)
		for q = 0, 6 do
			local a = q / 7 * pi * 2
			B.put("JetTooth", at + V(math.cos(a) * Rules.JET.r * 1.05, 0.9, math.sin(a) * Rules.JET.r * 1.05), V(1.9, 2.2 + hash(q, k), 1.7), C(236, 226, 212), M.Limestone, false, A(0.2, -a, 0.2), { role = "rock_mass" })
		end
	end

	-- ── LOWHARBOR ── the town out of the deep
	B.group("Lowharbor")
	do
		local bed = -6
		local function low(x: number, z: number, up: number?): Vector3
			return V(x, land.floor(x, z) + (up or 0), z)
		end
		-- the drum hall: a round floor of dressed stone, eight pillars, and the great drum behind it
		B.drum("HallFloor", V(0, bed + 0.2, -774), 124, 1, STONE:Lerp(C(255, 255, 255), 0.05), M.Cobblestone, true)
		B.drum("HallRing", V(0, bed + 0.42, -774), 92, 0.8, STONE:Lerp(C(58, 78, 84), 0.4), M.Slate, true)
		B.drum("HallRing", V(0, bed + 0.52, -774), 84, 0.8, STONE:Lerp(C(255, 255, 255), 0.09), M.Cobblestone, true)
		B.drum("HallInlay", V(0, bed + 0.66, -774), 22, 0.7, COPPER:Lerp(VERDI, 0.4), M.CorrodedMetal, true)
		for k = 0, 7 do
			local a = k / 8 * pi * 2 + pi / 8
			local x, z = math.cos(a) * 71, -774 + math.sin(a) * 60
			local h = if k % 3 == 1 then 14 else 30 + (k % 2) * 4
			B.put("Plinth", V(x, bed + 1, z), V(9, 3, 9), STONE:Lerp(C(58, 78, 84), 0.4), M.Slate, true, A(0, -a, 0))
			B.drum("HallPillar", V(x, bed + h / 2, z), 5.6, h, STONE, M.Slate, true, { shadow = true, role = if h > 20 then "column_round" else "column_broken" })
			if h > 20 then
				B.drum("HallCap", V(x, bed + h + 1, z), 8.4, 2, COPPER:Lerp(VERDI, 0.7), M.CorrodedMetal, true)
			else
				B.drum("FallenPillar", V(x * 0.86, bed + 2.4, -774 + (z + 774) * 1.32), 5.2, 5, STONE:Lerp(C(58, 78, 84), 0.2), M.Slate, true)
			end
			-- weed that hasn't dried yet
			B.put("Weed", V(x + 2.6, bed + h * 0.46, z + 1), V(0.5, h * 0.6, 2.2), C(66, 122, 96), M.LeafyGrass, false, A(0.05, a, 0.06))
		end
		Island.drum(B, V(0, bed + 0.6, -826), 30)
		for s = -1, 1, 2 do
			Island.drum(B, V(s * 34, bed + 0.6, -818), 14)
			Island.drummer(B, V(s * 58, bed, -814), 20, s * -0.5, s == 1)
			Island.drummer(B, V(s * 15, bed, -712), 13, s * 0.3)
		end
		-- the town: domes on both sides of the hall, stairs that lead nowhere now, lamps that still burn
		for k, q in { { -112, -742, 30, 0.6, true }, { -148, -776, 26, 1.4 }, { -108, -812, 28, 2.2, true }, { 110, -740, 28, -0.7 }, { 146, -770, 30, -1.5, true }, { 112, -816, 26, -2.3 }, { -152, -812, 20, 2 }, { 154, -810, 18, -2 } } do
			if deep(q[1], q[2]) > 4 then
				local w = Island.dome(B, low(q[1], q[2]), q[3], q[4], q[5])
				if w and k % 4 == 1 then
					table.insert(hot, { w, 34 })
				end
			end
		end
		for k, q in { { -30, -716 }, { 32, -722 }, { -84, -774 }, { 84, -776 }, { -40, -836 }, { 44, -838 } } do
			if deep(q[1], q[2]) > 2 then
				local at = low(q[1], q[2])
				B.drum("LampFoot", at + V(0, 3.6, 0), 1.6, 8, COPPER:Lerp(VERDI, 0.6), M.CorrodedMetal, true)
				local g = B.put("LampGlobe", at + V(0, 8.8, 0), V(3, 3, 3), C(255, 184, 110), M.Neon, false, nil, { shape = Enum.PartType.Ball })
				B.drum("LampCap", at + V(0, 10.5, 0), 2.8, 0.8, COPPER:Lerp(VERDI, 0.5), M.CorrodedMetal, false)
				if k <= 4 then
					table.insert(hot, { g, 40 })
				end
			end
		end
		-- a stone boat, still tied up
		for k, q in { { -60, -844, 1.3 }, { 74, -716, -0.4 } } do
			local cf = CFrame.new(low(q[1], q[2], 2.4)) * A(0.05, q[3], 0.1)
			for i = -1, 1 do
				B.put("StoneHull", cf:PointToWorldSpace(V(0, math.abs(i) * 0.7, i * 7)), V(8 - math.abs(i) * 2.4, 4.4, 8), STONE:Lerp(C(58, 78, 84), 0.3), M.Slate, true, cf.Rotation * A(-i * 0.16, 0, 0), { shadow = true })
			end
			B.put("StoneHull", cf:PointToWorldSpace(V(0, 2.4, 0)), V(9, 1, 19), COPPER:Lerp(VERDI, 0.7), M.CorrodedMetal, false, cf.Rotation)
		end
		-- coral and shells on everything
		for k = 0, 22 do
			local a, r = k * 2.4, 0.45 + (k % 5) * 0.12
			local x, z = math.cos(a) * 176 * r, -774 + math.sin(a) * 84 * r
			if deep(x, z) > 6 and (x * x + (z + 774) ^ 2) > 66 ^ 2 and clear(x, z, 3) then
				local tint = ({ C(214, 118, 104), C(226, 172, 116), C(150, 118, 176), C(104, 168, 158) })[k % 4 + 1]
				for q = 0, 2 do
					B.put("Coral", low(x + q * 1.6 - 1.6, z + (q % 2) * 1.4, 1.3 + q * 0.4), V(1.1, 4 + hash(k, q) * 2, 1.1), tint, M.Limestone, false, A((q - 1) * 0.4, a, (q % 2) * 0.4))
				end
			end
		end
	end
	Props.sign(B, on(26, -622), 0, "LOWHARBOR  ↓\nthe water boils. Stay out", sign)
	B.group("Deep")
	do
		local q = Island.basin
		local w = B.put("DeepWater", V((q[1] + q[3]) / 2, 0.6, (q[2] + q[4]) / 2), V(q[3] - q[1], 1, q[4] - q[2]), C(30, 118, 128), M.SmoothPlastic, false)
		w:SetAttribute("Full", w.CFrame.Position.Y)
	end

	-- ── THE GLASSWOOD ──
	B.group("Glasswood")
	Props.scatter(land, -1080, 0, -540, 460, 150, 7, function(x, z, y)
		return wood(x, z) > 4 and y >= 18 and y < 60 and clear(x, z, 7) and (x + 838) ^ 2 + (z - 238) ^ 2 > 44 ^ 2
	end, function(x, y, z, h)
		if h < 0.82 then
			Island.tree(B, V(x, y, z), 24 + h * 26, math.floor(h * 97))
		else
			B.put("Trunk", V(x, y + 1.6, z), V(3.2, 17 + h * 6, 3.2), C(48, 42, 46), M.Wood, true, A(pi / 2 - 0.06, h * 31, 0))
			for q = 0, 2 do
				B.put("GlassShard", V(x + q * 3 - 3, y + 1.2, z + (q % 2) * 4 - 2), V(0.8, 3 + q, 4), GLASS[q + 1], M.Glass, false, A(0.5, h * 20 + q, 0.3), { wedge = true, clear = 0.28 })
			end
		end
	end)
	-- Hank Dorsey's helicopter, where the trees caught it
	do
		local s = Island.spots.pilot
		local cf = CFrame.new(on(s[1] - 14, s[2] - 12, 4)) * A(0.06, 0.8, 0.12)
		local function put(n, x, y, z, w, h, d, c, m, r, o)
			return B.put(n, cf:PointToWorldSpace(V(x, y, z)), V(w, h, d), c, m or M.Metal, n == "HeliBody", cf.Rotation * (r or CFrame.identity), o)
		end
		put("HeliBody", 0, 0, 0, 8, 7.6, 15, C(236, 152, 60), nil, nil, { shadow = true })
		put("HeliNose", 0, -0.8, 9, 7, 5.6, 4.6, C(236, 152, 60), nil, A(0.16, 0, 0))
		put("HeliGlass", 0, 1.6, 7.7, 7.2, 3.6, 4, C(120, 190, 208), M.Glass, A(0.5, 0, 0), { clear = 0.25 })
		put("HeliTail", 0, 1.6, -14, 2.4, 2.8, 16, C(226, 140, 52), nil, A(-0.06, 0, 0))
		put("HeliFin", 0, 4.6, -21.4, 0.8, 7, 3.6, C(96, 104, 116), nil, A(0.3, 0, 0))
		put("HeliMast", 0, 4.8, 0, 1.4, 2.4, 1.4, C(70, 76, 86))
		put("Rotor", 5.5, 5.2, -2.3, 26, 0.6, 1.6, C(52, 56, 64), nil, A(0, 0.4, -0.12))
		put("Rotor", -1, 5.4, -6, 1.6, 0.6, 15, C(52, 56, 64), nil, A(0.34, 0.5, 0.2))
		for q = -1, 1, 2 do
			put("HeliSkid", q * 3.6, -4.4, 0, 0.8, 0.8, 14, C(70, 76, 86), nil, A(0.04 * q, 0, 0))
		end
		put("HeliDoor", -4.2, 0.4, 2, 0.4, 5, 4.6, C(60, 70, 82))
	end

	-- ── the caps and heads ──
	B.group("Capes")
	for k, p in { { -1130, 110 }, { -1140, 30 }, { -1060, 124 } } do
		Props.crag(B, on(p[1], p[2], -3), 26 + k * 4, 30 + k * 8, BLACKROCK, M.Basalt)
	end
	-- the trawler that sat on the Kettle when it came up
	Props.boat(B, on(-1074, 46, 2), 0.9, C(60, 116, 128), 0.3)
	Props.crates(B, on(-1100, 96), 0.2, 3)
	Props.tent(B, on(1088, 84), 2.4, C(236, 184, 96))
	Props.crates(B, on(1052, 92), 0.6, 3)
	Props.lantern(B, on(1062, 54), C(255, 214, 140), 40)
	Props.lantern(B, on(-1088, 60), C(255, 214, 140), 40)

	-- ── the wild: broken rock everywhere, blocks the mountain threw, and vents ──
	B.group("Wild")
	Props.scatter(land, -1240, -900, 1240, 900, 236, 23, function(x, z, y)
		return y >= 10 and y < 60 and not Boilover.covers(x, z, 10) and wood(x, z) < 0 and Rules.within(SKILLET, x, z) < -8 and Rules.within(ORGAN, x, z) < -8 and Rules.within(POUR, x, z) < -12 and deep(x, z) < -30 and Land.blob(x, z, 690, -286, 216, 150) < 0
	end, function(x, y, z, h)
		if h < 0.5 then
			Props.rocks(B, V(x, y, z), 9 + h * 16, BLACKROCK:Lerp(C(96, 78, 74), h))
		elseif h < 0.68 then
			Props.columns(B, V(x, y, z), 4, 7, 14 + h * 26, h * 40, BLACKROCK)
		elseif h < 0.86 then
			-- (a bomb that came down here: round, split, still warm in its crack)
			B.put("Boulder", V(x, y + 2.6, z), V(10, 8, 9) * (0.7 + h * 0.5), C(56, 50, 56), M.Basalt, true, A(0.2, h * 30, 0.15), { shadow = true })
			B.put("BombCrack", V(x, y + 2.7, z), V(10.2, 0.7, 3) * (0.7 + h * 0.5), C(255, 118, 48), M.CrackedLava, false, A(0.5, h * 30, 0.7))
		else
			B.drum("VentRing", V(x, y + 0.6, z), 9, 2, C(104, 84, 76), M.Slate, false)
			B.drum("VentEye", V(x, y + 1.5, z), 5, 0.4, C(255, 138, 56), M.CrackedLava, false)
		end
	end)

	-- ── along the ways ──
	B.group("Wayside")
	Props.trail(B, land, {
		step = 27, stone = C(74, 70, 78), rocks = true, skip = { held = true, strand = true, dyke = true, quay = true, loft = true, terrace = true },
		turf = function()
			return nil -- (no grass on this rock: strips of it would only be loose slabs)
		end,
		grow = function(at: Vector3, h: number, x: number, z: number)
			local kind = land.kindAt(x, z)
			if kind == "glass" then
				B.put("GlassShard", at + V(0, 1.2, 0), V(0.7, 2.6 + h * 2, 2.4), GLASS[math.floor(h * 4) % 4 + 1], M.Glass, false, A(0.3, h * 20, 0.2), { wedge = true, clear = 0.25 })
			elseif kind == "white" then
				Props.rocks(B, at, 3 + h * 3, C(226, 216, 202), nil, false)
			elseif kind == "drowned" then
				B.put("Coral", at + V(0, 1.2, 0), V(1, 3 + h * 2, 1), C(214, 118, 104), M.Limestone, false, A(0.2, h * 9, 0.3))
			elseif h < 0.7 then
				Props.rocks(B, at, 3 + h * 5, BLACKROCK, nil, false)
			else
				-- (the first thing that grows on new rock)
				Props.fern(B, at, 4 + h * 4, C(96, 138, 86), 3)
			end
		end,
	})
	B.group("Banks")
	Ground.banks(B, land, { most = 8, corners = 26, KINDS = KINDS, keep = function(x: number, z: number): boolean
		return Boilover.covers(x, z, 0) -- (under the wave there is only its own rock)
	end })

	-- ── the coast ──
	B.group("Coast")
	for k, p in { { 330, 706 }, { 410, 684 }, { 470, 650 }, { 1130, 190 }, { 1170, 60 }, { 900, -500 }, { -1000, -440 } } do
		local x, z = p[1], p[2]
		local out = math.atan2(x, z + 40)
		Props.columns(B, V(x, 0, z), 6, 13, 34 + (k % 3) * 10, out, BLACKROCK)
		Props.columns(B, V(x + math.sin(out) * 14, 0, z + math.cos(out) * 14), 5, 13, 18 + (k % 2) * 7, out, BLACKROCK:Lerp(PALE, 0.3))
	end
	Props.arch(B, V(960, 0, 480), 76, 58, 0.5, C(60, 58, 68), nil)
	Props.arch(B, V(-1040, 0, -560), 64, 50, -0.6, C(60, 58, 68), nil)
	Props.stack(B, V(-770, 0, 838), 34, 104, C(60, 58, 68), nil)
	Props.stack(B, V(-344, 0, 856), 22, 52, C(70, 66, 74), nil)
	Props.stack(B, V(330, 0, -950), 40, 84, C(60, 58, 68), nil)

	-- ── THE MOUNTAIN ── crags on its ribs, veins of fire down its gullies, the plug in its south face, the crater
	B.group("Peak")
	for k = 0, 21 do
		local a = k * 2.399 + 0.5
		local r = 136 + (k * 53) % 250
		local x, z = PEAK.x + math.sin(a) * r * 1.28, PEAK.z + math.cos(a) * r
		if clear(x, z, 34) and Rules.within(POUR, x, z) < -30 then
			local y = land.ledge(x, z)
			for _, o in { { 24, 0 }, { -24, 0 }, { 0, 24 }, { 0, -24 } } do
				y = math.min(y, math.max(land.ledge(x + o[1], z + o[2]), y - 34))
			end
			Props.crag(B, V(x, y - 4, z), 40 + (k % 4) * 9, 64 + (k % 3) * 18, BLACKROCK:Lerp(C(72, 58, 60), hash(k, 2)), M.Basalt)
		end
	end
	B.group("Crater")
	for k = 0, 15 do
		local a = k / 16 * pi * 2 + 0.2
		local x, z = PEAK.x + math.sin(a) * 158, PEAK.z + math.cos(a) * 122
		if math.abs(math.sin(a / 2)) > 0.24 then
			local h = 74 + (k * 11) % 34
			B.put("RimTooth", V(x, land.ledge(x, z) - 10, z), V(30, h, 20), BLACKROCK:Lerp(C(76, 60, 62), hash(k, 5)), M.Basalt, true, A(0.1, a, 0.12), { shadow = true })
		end
	end
	-- THE FLOOR: six-sided pillars in the lake (Rules.HEXES). Three blocks make one, so that you stand on all of what you
	-- see; client/LavaWorld draws the pillar itself, and KettleFloor moves them while he fights
	local H = Rules.HEX
	for k, q in Rules.HEXES do
		local top = if q.kind == "bridge" then H.bridge elseif q.kind == "deep" then H.under else H.floor
		local tone = C(84, 78, 86):Lerp(C(104, 96, 100), hash(k, 3))
		for i = 0, 2 do
			local p = B.put("KettleHex", V(q.x, top - H.deep / 2 - i * 0.02, q.z), V(H.w, H.deep, H.w / math.sqrt(3)), tone, M.Basalt, true, A(0, i * pi / 3, 0), { shadow = i == 0 })
			p:SetAttribute("Hex", k)
		end
	end
	-- a kettledrum somebody carried all the way up here, by the way in: beat it, and what it kept asleep hears you
	Island.drum(B, V(48, SHORE, -71), 7)
	-- (the way out of the lake: Rules.STEPS)
	for k, q in Rules.STEPS do
		local foot = Rules.BY.kettle.bed - 3
		B.put("KettleStep", V(q[1], (Rules.STEP + foot) / 2, q[2]), V(9 + hash(k, 8) * 3, Rules.STEP - foot, 9 + hash(k, 9) * 2), BLACKROCK:Lerp(C(96, 60, 52), hash(k, 7) * 0.4), M.Basalt, true, A(0, k * 1.1, 0), { role = "rock_mass" })
	end
	-- where he sits, at the back: teeth of rock round the place where the lake is hottest
	for k = 0, 10 do
		local a = k / 11 * pi * 2 + 0.2
		-- (open to the front and the sides: whoever fights him close up has the camera there)
		if math.sin(a) < 0.12 then
			-- (its foot is in the bed of the lake, whatever its height)
			local up = 13 + hash(k, 4) * 15
			local head, foot = Rules.BY.kettle.rest + up * 0.8, H.under + 2
			B.put("KettleTooth", V(math.cos(a) * 35, (head + foot) / 2, -240 + math.sin(a) * 28), V(10 + hash(k, 6) * 5, head - foot, 8), BLACKROCK:Lerp(C(96, 60, 52), hash(k, 5) * 0.6), M.Basalt, false, A(0.3 * math.sin(a), -a, 0.3 * math.cos(a)), { role = "rock_mass" })
		end
	end
	-- the mountain still bleeds into it: down three of its walls
	-- (the wall's own face is 16 to 20 studs in front of these points: measured on its skin)
	for k, q in { { -72, -280, 0, 30, 112 }, { -154, -178, pi / 2, 34, 118 }, { 154, -178, -pi / 2, 28, 100 }, { -126, -238, pi / 2, 20, 84 } } do
		local out = V(math.sin(q[3]), 0, math.cos(q[3]))
		B.put("LavaFall", V(q[1], Rules.BY.kettle.rest + q[5] / 2 - 2, q[2]) + out * 19.5, V(q[4], q[5], 5), LAVA, M.CrackedLava, false, A(0, q[3], 0) * A(-0.03, 0, 0))
		-- (the lip it comes over)
		B.put("Basalt", V(q[1], Rules.BY.kettle.rest + q[5] + 1, q[2]) + out * 14, V(q[4] + 16, 9, 17), BLACKROCK:Lerp(C(96, 60, 52), 0.3), M.Basalt, true, A(0.12, q[3], 0.05 * (k % 2 * 2 - 1)), { shadow = true, role = "rock_mass" })
		for s = -1, 1, 2 do
			local side = V(math.cos(q[3]), 0, -math.sin(q[3])) * s * (q[4] / 2 + 5)
			B.put("Basalt", V(q[1], Rules.BY.kettle.rest + q[5] / 2 + 6, q[2]) + side + out * 14, V(12, q[5] + 26, 15), BLACKROCK, M.Basalt, true, A(0.04, q[3] + s * 0.4 + k, 0.03 * s), { shadow = true, role = "rock_mass" })
		end
	end
	-- (the lake's own light on the walls)
	for _, q in { { -84, -236 }, { 88, -196 }, { 0, -128 } } do
		B.lamp(B.put("LakeLight", V(q[1], Rules.BY.kettle.rest + 9, q[2]), V(0.4, 0.4, 0.4), LAVA, M.Neon, false, nil, { clear = 1 }), C(255, 132, 60), 60, 2.6)
	end
	-- THE PLUG: what fell into the south face long ago, on the first bend of what will be the way up
	B.group("Plug")
	for k, q in { { 58, 34, 406, 46, 40 }, { 34, 26, 424, 30, 26 }, { 82, 40, 392, 32, 34 }, { 28, 44, 376, 36, 34 }, { -10, 52, 352, 34, 30 }, { 84, 24, 430, 22, 22 } } do
		B.put("PlugRock", V(q[1], q[2] - 4, q[3]), V(q[4], q[5], q[4] * 0.8), BLACKROCK:Lerp(C(90, 74, 72), hash(k, 6)), M.Basalt, true, A(0.12, k * 1.3, 0.1), { shadow = true, role = "rock_mass" })
	end

	-- the bridge over the Pour: rope and planks. It doesn't outlive the eruption
	B.group("PourBridge")
	for _, p in paths do
		if p.id == "pourbridge" then
			Land.bridge(B, p)
		end
	end
	for _, h in hot do
		B.lamp(h[1], C(255, 176, 104), h[2], 2)
	end
end

-- how far out the drowned town's water is: 0 as it was, 1 gone
Island.EBB = 8
function Island.drain(root: Instance, k: number)
	local group = root:FindFirstChild("Deep")
	local water = group and group:FindFirstChild("DeepWater")
	if water and water:IsA("BasePart") then
		if k >= 1 then
			water:Destroy()
		else
			local at = water.CFrame.Position
			water.CFrame = CFrame.new(at.X, (water:GetAttribute("Full") or at.Y) - Island.EBB * k, at.Z)
		end
	end
end

-- THE ERUPTION: the plug is blown out of the south face, the bridge is gone; a causeway of cooled lava lies where it hung
function Island.change(root: Instance, B: any)
	for _, name in { "Plug", "PourBridge" } do
		local g = root:FindFirstChild(name)
		if g then
			g:Destroy()
		end
	end
	B.group("Causeway")
	local a, b = V(-651, 58, -308), V(-656, 58, -196)
	local n = 7
	for k = 0, n do
		local p = a:Lerp(b, k / n)
		local w = 20 + hash(k, 3) * 7
		B.put("Causeway", p + V((hash(k, 4) - 0.5) * 5, -9 + hash(k, 5) * 0.3, 0), V(w, 18, (b - a).Magnitude / n + 6), C(66, 56, 60):Lerp(C(42, 38, 44), hash(k, 6)), M.Basalt, true, A(0, (hash(k, 7) - 0.5) * 0.3, 0), { shadow = true })
	end
	-- what came out of the crack stands beside the way: lava that has only just stopped
	B.group("NewFlow")
	for k, q in { { 92, 34, 420, 26 }, { -30, 44, 372, 24 }, { 104, 66, 292, 26 }, { -116, 96, 222, 24 }, { 112, 140, 150, 22 } } do
		B.put("Basalt", V(q[1], q[2] - 4, q[3]), V(q[4], 22, q[4]), C(58, 48, 52), M.Basalt, true, A(0.14, k * 1.7, 0.1), { shadow = true })
		B.put("NewSeam", V(q[1], q[2] + 1, q[3]), V(q[4] * 1.03, 1.2, q[4] * 0.6), LAVA, M.CrackedLava, false, A(0.4, k * 1.7 + 0.5, 0.35))
	end
end

function Island.cameras(shot: any, sign: any): (any, any, any)
	local root = Instance.new("Model")
	root.Name = "Kettlehorn"
	local B = Land.builder(root, V(0, 0, 0))
	Island.build(B, sign)
	local land = Island.land()
	local function at(x, z, up)
		return V(x, land.floor(x, z) + up, z)
	end
	print(string.format("  kettlehorn: %d parts, %d real lights, ground %.2f million studs squared, peak %d", B.count, B.lights, land.area / 1e6, land.peak))
	return root, nil, {
		shot("sea", V(430, 34, 968), V(-40, 130, 0)), shot("held", V(-421, 9, 806), V(-392, 26, 700), 78), shot("under", V(-396, 5, 744), V(-404, 40, 700), 88), shot("door", V(-391, 13, 694), V(-404, 10, 760), 80), shot("back", V(-300, 60, 520), V(-440, 40, 700), 74), shot("held_far", V(-470, 70, 990), V(-370, 60, 500), 66), shot("beach", V(0, 12, 730), V(0, 90, 300)), shot("camp", at(8, 650, 7), at(0, 480, 30)), shot("skillet", at(-420, 480, 12), at(-280, 300, 6), 70),
		shot("organ", at(452, 446, 12), at(620, 400, 22), 74), shot("loft", at(664, 516, 9), at(540, 380, 10), 70), shot("whistles", at(772, -206, 10), at(690, -320, 14), 74), shot("terrace", at(624, -316, 14), V(820, 40, -190), 74),
		shot("harbor", at(0, -624, 9), at(0, -800, 6), 74), shot("hall", at(22, -724, 12), at(0, -826, 12), 74), shot("pour", V(-720, 70, -190), V(-560, 58, -250), 72), shot("mouth", V(-1190, 30, -200), V(-900, 40, -290), 70),
		shot("wood", at(-756, 60, 8), at(-850, 230, 12), 72), shot("pilot", at(-800, 268, 9), at(-850, 226, 8), 70), shot("cape", at(-1000, 50, 9), at(-1110, 70, 12)), shot("face", at(0, 520, 8), V(30, 120, 260), 66),
		shot("stair", V(-66, 62, 330), V(80, 110, 200)), shot("crater", V(4, SHORE + 8, -66), V(0, FLOOR + 22, -230), 84), shot("lake", V(-62, 296, -138), V(24, 244, -204), 84), shot("smoke", V(28, FLOOR + 6, -126), V(-40, 420, -270), 86), shot("floor", V(-34, FLOOR + 6, -122), V(60, FLOOR + 24, -250), 84), shot("rim", V(120, 372, -20), V(-420, 20, 640)), shot("air", V(1150, 780, 1500), V(0, 10, -20), 58, { far = true }),
		shot("west", V(-1500, 420, 300), V(-300, 40, -140), 58, { far = true }), shot("top", V(1, 2500, 1), V(0, 0, 0), 58, { far = true }),
	}
end

return Island
