--[[
	What there is to do on the Hollow Steppe, on paper (Hunter/SteppeRules, client/SteppeHud): a few seconds.
	  every trail has something to see or do at least every 20 seconds of a gallop; everything stands on ground you
	  can ride on; the camp's parts fit the budget; the compass points the right way; the wind only presses, and only
	  over the places it should; a pack is slower than a gallop; pay is a share of a mission's; words are short
		lune run tests/steppe_rules_check
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I, V3 = roblox.Instance, roblox.Vector3
local bad, good = 0, 0
local function check(name: string, ok: any, note: any?)
	if ok then
		good += 1
		print("  ok    " .. name .. (if note ~= nil then "  (" .. tostring(note) .. ")" else ""))
	else
		bad += 1
		print("  FAIL  " .. name .. (if note ~= nil then "  (" .. tostring(note) .. ")" else ""))
	end
end
local workspace = I.new("Folder")
Loader.globals = {
	Instance = I, Vector3 = V3, Vector2 = roblox.Vector2, UDim2 = roblox.UDim2, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, NumberRange = roblox.NumberRange, workspace = workspace, warn = print,
	task = { spawn = function(f, ...) f(...) end, wait = function() return 0 end, delay = function() end, defer = function() end },
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals.game = { GetService = function(_, name)
	return if name == "ReplicatedStorage" then { WaitForChild = function() return shared end, FindFirstChild = function() return nil end } else workspace
end }
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Land = Loader.require(shared.Hunter.SteppeLand)
local Rules = Loader.require(shared.Hunter.SteppeRules)
local Rides = Loader.require(shared.Hunter.Rides)

-- ── something every 20 seconds ──
local spots = {}
local function spot(x: number, z: number, what: string, r: number?)
	table.insert(spots, { x = x, z = z, what = what, r = r or 0 })
end
for _, q in Rules.GUSTS do
	spot(q[1], q[2], "wind")
end
for _, q in Rules.CHESTS do
	spot(q[1], q[2], "chest", 60) -- (its light is seen from afar)
end
for _, q in Rules.PACKS do
	spot(q.at[1], q.at[2], "pack", q.r)
end
for _, j in Rules.JOBS do
	for _, q in j.spots or {} do
		spot(q[1], q[2], j.id)
	end
end
for _, id in Land.ORDER do
	local p = Land.PLACES[id]
	if Rules.OPEN[id] and id ~= "grass" then
		spot(p.x, p.z, id, p.r)
	end
end
local GALLOP = 62 -- (a borrowed beast's long gallop, studs a second)
for _, t in Land.TRAILS do
	if Rules.OPEN[t.id] ~= nil and not Rules.OPEN[t.id] then
		continue
	end
	local since, worst, at = 0, 0, ""
	for i = 2, #t.nodes do
		local a, b = t.nodes[i - 1], t.nodes[i]
		local d = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
		for s = 0, d, 20 do
			local x, z = a[1] + (b[1] - a[1]) * s / d, a[2] + (b[2] - a[2]) * s / d
			if not Rules.OPEN[Land.region(x, z)] then
				since = 0
				continue
			end
			local near = false
			for _, q in spots do
				near = near or math.sqrt((q.x - x) ^ 2 + (q.z - z) ^ 2) < 170 + q.r
			end
			since = if near then 0 else since + 20
			if since > worst then
				worst, at = since, string.format("%d, %d", x, z)
			end
		end
	end
	check("trail " .. t.id .. ": something at least every 20 seconds", worst / GALLOP < 20, string.format("%.0f s at %s", worst / GALLOP, at))
end
local off = {}
for _, q in spots do
	if not Land.solid(q.x, q.z) or Land.inside(q.x, q.z) < 20 then
		table.insert(off, q.what .. " " .. q.x .. "," .. q.z)
	end
end
check("all of it stands on ground", #off == 0, table.concat(off, "; "))
for _, q in Rules.RACE.way do
	if not Land.solid(q[1], q[2]) then
		check("the race runs over ground", false, q[1] .. "," .. q[2])
	end
end

-- ── a leap over the canyon ──
do
	-- (HunterLive: a jump's push is 50 and 6 a rank, times the beast's leap; it falls at 196 studs a second squared)
	local function far(rank: number, pace: number, beast: any): number
		return pace * beast.speed * Rides.GALLOP.by * 2 * (50 + rank * 6) * beast.leap / 196.2
	end
	local least = far(1, 18, Rides.going(Rules.LENT.beast, Rules.LENT.level, 0))
	local stone = nil
	for _, t in Land.CANYON.things do
		if t.k == "ledge" and t.x == Land.LEAPS[1].x then
			stone = t
		end
	end
	check("the lent beast of the weakest Hunter leaps from the rim to the stone", stone and least > (96 - stone.long) / 2 + 4, string.format("%.0f studs, the gap is %.0f", least, (96 - stone.long) / 2))
	local great = far(5, 24, Rides.going("tiger", 250, 0))
	check("a great beast leaps all of it", great > 100, string.format("%.0f studs", great))
end

-- ── money and speed ──
local most = 0
for _, j in Rules.JOBS do
	most = math.max(most, j.pay)
	check(j.name .. ": short words", #j.name <= 22 and #j.line <= 92, #j.line)
end
check("a job pays no more than two and a half missions", most <= 2.5, most)
check("xp by rank only goes up", (function()
	for i = 2, 6 do
		if Rules.XP[i] <= Rules.XP[i - 1] then
			return false
		end
	end
	return true
end)())
local lent = Rides.going(Rules.LENT.beast, Rules.LENT.level, 0)
check("a beast is there to be lent", lent ~= nil)
check("you see the grass move for three seconds at least", Rules.PACK.seen >= 3)

-- ── the camp's parts ──
do
	local Camp = Loader.require(server.HunterLive.SteppeCamp)
	local root = I.new("Folder")
	local camp = Camp.raise(root)
	local n = 0
	for _, d in camp:GetDescendants() do
		n += if d:IsA("BasePart") then 1 else 0
	end
	check("the camp: under 900 parts", n > 50 and n < 900, n)
	local low = 0
	for _, d in camp:GetDescendants() do
		if d:IsA("BasePart") and d.CanCollide then
			local x, z, y = Land.of(d.CFrame.Position)
			if y + d.Size.Magnitude < (Land.y(x, z)) - 1 then
				low += 1
			end
		end
	end
	check("nothing of it is under the ground", low == 0, low)
	camp:Destroy()
end

-- ── the line at the top ──
do
	local Hud = Loader.require(client.SteppeHud)
	local eye = Land.at(-1000, 0, 10)
	local function mark(look: any, kind: string, text: string?, goal: any?): any
		for _, m in Hud.marks(eye, look, 400, goal) do
			if m.kind == kind and (not text or m.text == text) then
				return m
			end
		end
		return nil
	end
	local n = mark(V3.new(0, 0, -1), "way", "N")
	local e = mark(V3.new(0, 0, -1), "way", "E")
	check("you look north: N in the middle", n and math.abs(n.x) < 1, n and n.x)
	check("and east isn't on it", e == nil or e.x > 0)
	local ne = mark(V3.new(1, 0, -1).Unit, "way", "E")
	check("half round to the east: E comes in from the right", ne and ne.x > 50 and ne.x < 200, ne and ne.x)
	local g = mark(V3.new(0, 0, -1), "goal", nil, { at = Land.at(-1000, -500, 0), name = "x" })
	check("a goal ahead is in the middle, with how far", g and math.abs(g.x) < 1 and math.abs(g.far - 500) < 1, g and g.far)
	local b = mark(V3.new(0, 0, -1), "goal", nil, { at = Land.at(-1000, 500, 0), name = "x" })
	check("one behind you waits at the end of the line", b and math.abs(b.x) > 150 and math.abs(b.x) <= 200, b and b.x)
	for _, W in { 480, 667, 844, 1280, 1920 } do
		local x, y, w = Hud.place(W)
		check("on " .. W .. " wide: in the free strip at the top", x >= 100 and x + w <= W - 100 and y + Hud.TALL <= 62, x .. "+" .. w)
	end
end

-- ── the rider's marks leave room ──
do
	local M = Rules.RIDER.MOVES
	check("each of his moves is told a second and a third before", (function()
		for _, o in M do
			if o.after < 1.3 then
				return false
			end
		end
		return true
	end)())
	check("beside him is safe from the ring, and the ring can be ridden out of", M.ring.inner >= 20 and (M.ring.radius - M.ring.inner) / 2 / M.ring.after < 40)
	check("no blow is more than a quarter of a Health bar", (function()
		for _, o in M do
			if o.share > 0.25 then
				return false
			end
		end
		return true
	end)())
end
-- ── what people made there has a shape: nothing in the camp is a bare block ──
do
	local Craft = Loader.require(shared.Hunter.SteppeCraft)
	local held = I.new("Folder")
	local Camp = Loader.require(server.HunterLive.SteppeCamp)
	Camp.raise(held)
	Camp.posts(held, -352, 1364, 8.4)
	local missing, bare, uses = {}, {}, {}
	for _, p in held:GetDescendants() do
		if p.Name == "SteppeShape" then
			local kind = p:GetAttribute("SteppeShape")
			uses[kind] = true
			if not Craft.SHAPES[kind] or not Craft.MAT[kind] then
				table.insert(missing, kind)
			end
		elseif p:IsA("BasePart") and p.Parent.Name ~= "Stand" and string.find(p.Name, "Post") or string.find(p.Name, "Crate") or p.Name == "Lantern" or p.Name == "Lamp" or p.Name == "Canopy" then
			if p.Parent.Name ~= "Stand" then
				table.insert(bare, p.Name)
			end
		end
	end
	check("every shape the camp asks for is drawn", #missing == 0, table.concat(missing, " "))
	check("no post, crate, roof or lantern stands there as a block alone", #bare == 0, table.concat(bare, " "))
	check("the job board, the stall and the lanterns are among them", uses.racklong and uses.stall and uses.lantern and uses.lanternlight and uses.cagelight and uses.rackhome)
	-- (and what stands at the Edge: client/SteppeWorld, SteppeDroverView)
	for _, kind in { "plate", "plateslab", "crook", "crookglow", "ghost1", "ghost2", "ghost3", "ghost4", "noose", "lightgap" } do
		uses[kind] = true
		if not Craft.SHAPES[kind] or not Craft.MAT[kind] then
			table.insert(missing, kind)
		end
	end
	check("every shape of the Edge is drawn", #missing == 0, table.concat(missing, " "))
	local broken, most, name = {}, 0, ""
	for kind in uses do
		local m = Craft.SHAPES[kind]()
		local n, ok = #m.pos, #m.tri % 3 == 0 and #m.col == #m.pos and (m.nrm == nil or #m.nrm == #m.pos)
		for _, i in m.tri do
			ok = ok and i >= 1 and i <= n
		end
		-- (a shape without them has flat faces)
		for _, q in m.nrm or {} do
			ok = ok and q == q and math.abs(q.Magnitude - 1) < 0.01
		end
		if not ok then
			table.insert(broken, kind)
		end
		if #m.tri / 3 > most then
			most, name = #m.tri / 3, kind
		end
	end
	check("each is whole", #broken == 0, table.concat(broken, " "))
	check("and light enough for a phone", most < 6000, string.format("%s: %d faces", name, most))
end
-- ── the last boss: every move of his is told long enough before it lands ──
do
	local D = Rules.DROVER
	local short, far = {}, {}
	local E = Land.EDGE
	for id, o in D.MOVES do
		if o.after < 1.3 then
			table.insert(short, id)
		end
		-- (nobody dies of one of them: a typical S-rank takes 0.46 to 0.56 of a blow)
		if o.share * 1.12 * 0.75 > 0.5 then
			table.insert(far, id)
		end
	end
	check("the Drover: every mark is there for 1.3 seconds or more", #short == 0, table.concat(short, " "))
	check("and no move of his takes half of a Hunter", #far == 0, table.concat(far, " "))
	local used, unknown = {}, 0
	for _, list in { D.ONE, D.TWO, D.THREE } do
		for _, id in list do
			used[id] = true
			unknown += if D.MOVES[id] then 0 else 1
		end
	end
	local idle = 0
	for id in D.MOVES do
		idle += if used[id] then 0 else 1
	end
	check("each move has its place in the fight", unknown == 0 and idle == 0)
	check("out of the bell there is a way, and in again", E.outer - D.MOVES.bell.inner > 30 and D.MOVES.bell.inner / D.MOVES.bell.after < 30)
	check("half of the slabs stay", D.fall.first <= E.n / 2)
	-- (whoever is thrown off comes back on ground)
	for _, q in { E.home, E.come } do
		check("back on firm ground", Land.solid(q.x, q.z) and Land.inside(q.x, q.z) > 4, string.format("%d, %d", q.x, q.z))
	end
end
print(string.format("%d ok, %d failed", good, bad))
if bad > 0 then
	process.exit(1)
end
