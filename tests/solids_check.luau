--[[
	MESHES AS ROBLOX'S OWN SHAPES (Hunter/Solids, tools/blender/fit_solids.py): a packed sample (a goblin and
	three weapon meshes, tests/fixtures/solids_sample) comes out as it went in, and stands up as parts that are held,
	weigh nothing, stop nobody, and are what was asked for.
		lune run tests/solids_check
]]
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Loader = require("./loader")
local roblox: any = require("@lune/roblox")
local Lib = require("./pose_lib")
local shared: any = Lib.setup()
local V3, CF = roblox.Vector3.new, roblox.CFrame
local Solids = Loader.require(shared.Hunter.Solids)
local pack = require("./fixtures/solids_sample") :: any
local want = serde.decode("json", fs.readFile("tests/fixtures/solids_sample.json"))

local fails = 0
local function check(ok: any, what: string, why: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or not why then "" else ": " .. tostring(why)))
	if not ok then fails += 1 end
end

for name, L in want do
	local got = Solids.of(pack, name)
	local far, bad = 0, nil
	for _, w in L do
		far = math.max(far, math.abs(w.c[1]), math.abs(w.c[2]), math.abs(w.c[3]), w.z[1], w.z[2], w.z[3])
	end
	local step = far / 4095 * 0.51 + 2e-4
	for i, w in L do
		local g = got[i]
		if not g then
			bad = "only " .. #got .. " of " .. #L
			break
		end
		local x, y = g.cframe.XVector, g.cframe.YVector
		if g.shape ~= w.shape or g.group ~= w.group or g.keep ~= w.keep or g.look ~= w.look then
			bad = `{i}: {g.shape} {g.group} {g.keep}, not {w.shape} {w.group} {w.keep}`
		elseif (g.cframe.Position - V3(w.c[1], w.c[2], w.c[3])).Magnitude > step * 2 or (g.size - V3(w.z[1], w.z[2], w.z[3])).Magnitude > step * 2 then
			bad = `{i}: it is somewhere else, or of another size`
		elseif (x - V3(w.x[1], w.x[2], w.x[3])).Magnitude > 0.006 or (y - V3(w.y[1], w.y[2], w.y[3])).Magnitude > 0.006 then
			bad = `{i}: {w.shape} it is turned another way`
		elseif g.tone and math.abs(g.tone - w.tone) > 0.006 then
			bad = `{i}: tone {g.tone}, not {w.tone}`
		elseif w.tone == 1 and (math.abs(g.colour.R * 255 - w.rgb[1]) > 6 or math.abs(g.colour.B * 255 - w.rgb[3]) > 6) then
			bad = `{i}: another colour`
		end
	end
	check(#got == #L and not bad, `{name}: {#L} solids come out as they went in`, bad)
end

local g = Solids.of(pack, "goblin")
local eyes = 0
for _, s in g do if s.keep then eyes += 1 end end
local few = Solids.take(g, 12)
local still = 0
for _, s in few do if s.keep then still += 1 end end
check(#few == 12 and eyes >= 2 and still == math.min(eyes, 6), `of {#g} only 12: its {eyes} kept ones are among them`, `{#few}, {still}`)
check(Solids.take(g, 1000) == g and #Solids.take(g, 0) == 0, "no more than there are, or none at all")

local model = roblox.Instance.new("Model")
local host = roblox.Instance.new("Part")
host.CFrame = CF.new(10, 5, -3) * CF.Angles(0.3, 1.1, -0.4)
host.Parent = model
local parts, folder = Solids.build(g, { parent = model, weldTo = host, at = CF.new(0, 1, 0), scale = 2, most = 30, folder = "StandIn", shadow = 1.5 })
local bad, balls, shadows = nil, 0, 0
for i, p in parts do
	local s = Solids.take(g, 30)[i]
	local w = p:FindFirstChildOfClass("Weld")
	if not w or w.Part0 ~= host or w.Part1 ~= p then
		bad = p.Name .. " isn't held"
	elseif p.Anchored or p.CanCollide or p.CanTouch or p.CanQuery or not p.Massless then
		bad = "it is in the way, or weighs something"
	elseif (p.CFrame.Position - (host.CFrame * CF.new(0, 1, 0) * CF.new(s.cframe.Position * 2)).Position).Magnitude > 0.01 then
		bad = "it stands in the wrong place"
	elseif (p.Size - V3(math.max(0.05, s.size.X * 2), math.max(0.05, s.size.Y * 2), math.max(0.05, s.size.Z * 2))).Magnitude > 0.01 then
		bad = "it has the wrong size"
	elseif s.shape == "Ball" and p.Shape ~= roblox.Enum.PartType.Ball then
		local m = p:FindFirstChildOfClass("SpecialMesh")
		bad = bad or (not m and "a long ball that is a block") or nil
		balls += 1
	elseif s.shape ~= "Ball" and p.Shape.Name ~= s.shape then
		bad = s.shape .. " came as " .. p.Shape.Name
	end
	if p.CastShadow then shadows += 1 end
end
check(#parts == 30 and not bad, "thirty of them on a part, twice as big: held, light, in nobody's way", bad)
check(folder and folder.Name == "StandIn" and folder.Parent == model and #folder:GetChildren() == 30, "in a folder of their own")
check(balls > 3 and shadows > 0 and shadows < 30, `long balls are balls ({balls}); only the big ones cast a shadow ({shadows})`)

local hosts = {}
for _, s in g do
	if not hosts[s.group] and s.group % 2 == 0 then
		hosts[s.group] = roblox.Instance.new("Part")
	end
end
local n = 0
for _, s in g do if hosts[s.group] then n += 1 end end
local held = Solids.build(g, { parent = model, weldTo = hosts, colour = function(s: any) return roblox.Color3.new(0, 0, 1), if s.look == "glow" then roblox.Enum.Material.Neon else nil end })
local wrong = 0
for _, p in held do
	if p.Color ~= roblox.Color3.new(0, 0, 1) or not p:FindFirstChildOfClass("Weld").Part0 then wrong += 1 end
end
check(#held == n and wrong == 0, `each on the part of its own group, painted by the caller ({n})`, `{#held}, {wrong}`)

local flat = Solids.build({ { shape = "Block", size = V3(1, 2, 3), cframe = CF.Angles(0, math.pi / 2, 0) + V3(1, 0, 0), paint = 0, look = "", clear = 0, tone = 1, group = 0, keep = false } } :: any, { parent = model, scale = V3(4, 1, 1), anchored = true })
check((flat[1].Size - V3(1, 2, 12)).Magnitude < 0.01 and math.abs(flat[1].CFrame.X - 4) < 0.01 and flat[1].Anchored, "stretched one way: the side that lies that way grows", tostring(flat[1].Size))

print(if fails == 0 then "solids_check: all ok" else `solids_check: {fails} FAILED`)
process.exit(if fails == 0 then 0 else 1)
