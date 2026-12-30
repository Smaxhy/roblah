--[[
	THE KETTLE (the crater of Kettlehorn: Games/BitLeveling/LavaRules.HEXES, Hunter/KettleSkin, server/HunterLive/Kettlehorn):
	a lake of lava with pillars in it. What holds you up lies right under what you see, you get in and out, and the lake
	reaches the walls on every side.
		lune run tests/kettle_check
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local V3, CF = roblox.Vector3, require("./cframe")
local I = roblox.Instance
local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence,
	ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V3, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum, warn = print,
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals.game = { GetService = function(_, name)
	return if name == "ReplicatedStorage" then { WaitForChild = function()
		return shared
	end } else {}
end }
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Wave = Loader.require(shared.Hunter.Boilover)
local Rules = Loader.require(shared.Games.BitLeveling.LavaRules)
local Skin = Loader.require(shared.Hunter.KettleSkin)
local Lay = Loader.require(shared.Hunter.LavaLay)
local M = Loader.require(server.HunterLive.Kettlehorn)
local H, K = Rules.HEX, Rules.BY.kettle

print("THE SHAPES")
do
	local all = 0
	for _, list in { Lay.hexes(Rules), Lay.round(Rules) } do
		for _, m in list do
			all += #m.b.tri / 3
		end
	end
	check(all < 16000, string.format("%d triangles in the crater", all))
	for _, kind in { { "hex", Skin.HEXES }, { "hoop", Skin.HOOPS }, { "organ", Skin.ORGANS } } do
		local bad, n = 0, 0
		for v = 1, kind[2] do
			local b = Skin[kind[1]](v)
			for i = 1, #b.tri, 3 do
				local p, q, r = b.pos[b.tri[i]], b.pos[b.tri[i + 1]], b.pos[b.tri[i + 2]]
				local normal, mid = (q - p):Cross(r - p), (p + q + r) / 3
				n += 1
				if normal.Magnitude < 1e-5 then
					bad += 1
				elseif kind[1] == "hex" then
					-- (it looks up, or away from the middle)
					if normal.Y <= 0 and normal:Dot(V3.new(mid.X, 0, mid.Z)) <= 0 then
						bad += 1
					end
				end
			end
			check(#b.pos == #b.col, kind[1] .. " " .. v .. ": a color for every corner")
		end
		check(bad == 0, string.format("%s: %d faces, each looks out", kind[1], n), bad)
	end
end

print("THE FLOOR")
local root, B = nil, nil
do
	local kinds = { floor = 0, bridge = 0, deep = 0 }
	for _, q in Rules.HEXES do
		kinds[q.kind] += 1
	end
	check(kinds.floor == 18 and kinds.bridge == 2 and kinds.deep == 8, "eighteen pillars, two to come over on, eight that wait below", kinds.floor .. " " .. kinds.bridge .. " " .. kinds.deep)
	-- none in another, and each floor pillar touches at least two others
	local lonely, over = 0, 0
	for k, q in Rules.HEXES do
		local near = 0
		for j, o in Rules.HEXES do
			if j ~= k then
				local d = math.sqrt((q.x - o.x) ^ 2 + (q.z - o.z) ^ 2)
				if d < H.w - 0.5 then
					over += 1
				elseif d < H.w + 0.6 then
					near += 1
				end
			end
		end
		if near < 2 then
			lonely += 1
		end
	end
	check(over == 0 and lonely == 0, "side by side, none in another, none by itself", over .. " " .. lonely)
	-- the three blocks of one are exactly what you see
	local b = Skin.hex(1)
	local worst = 0
	for i = 0, 71 do
		local a = i / 72 * math.pi * 2
		local far = 0
		for j = 0, 2 do
			-- (how far out the block reaches that way)
			local t = j * math.pi / 3
			local c, s = math.cos(a - t), math.sin(a - t)
			far = math.max(far, math.min(H.w / 2 / math.max(1e-6, math.abs(c)), H.w / math.sqrt(3) / 2 / math.max(1e-6, math.abs(s))))
		end
		local seen = H.w / 2 / math.cos((a + math.pi / 6) % (math.pi / 3) - math.pi / 6)
		worst = math.max(worst, math.abs(far - seen))
	end
	check(worst < 0.05, "you can stand on all of it, and on nothing beside it", worst)
	check(#b.pos > 40, "and it is a pillar")
	check(H.floor > K.rest + 2 and H.floor < K.high and H.up > K.high + 0.8 and H.up - H.floor < 6.6, "the lake lies under it, comes over it, and a high one stays out of it, one jump up")
	check(Rules.within(K, 0, -166) > 0 and Rules.burns(0, 250, -166, 0) == nil and Rules.burns(0, 245, -166, 0) == K, "dry on a pillar, not beside it")
	check(Rules.hexTop(3, nil, 0) == 250 and math.abs(Rules.hexTop(3, "250 240 10 2", 11) - 245) < 0.01 and Rules.hexTop(3, "250 240 10 2", 30) == 240, "one goes down by the clock")
	check(math.abs(Rules.offset(K, 0, Rules.lake(290)) - 290) < 0.01 and math.abs(Rules.offset(K, 0, Rules.lake(245)) - 245) < 0.01, "and so does the lake, as far as anybody says")
end

print("THE PLACE")
do
	local land = M.land()
	local out, low = 0, 0
	local where = nil
	-- (a sheet of lava is never seen to end: where the ground is lower than the lake, the lake is)
	for x = -175, 175, 7 do
		for z = -290, -30, 7 do
			local y = land.bedrock(x, z)
			if y < K.rest and z < -60 then
				low += 1
				if Rules.within(K, x, z) < 0 then
					out += 1
					where = where or x .. " " .. z .. " " .. y
				end
			end
		end
	end
	check(low > 400 and out == 0, string.format("the lake reaches the walls (%d places)", low), out .. ", the first " .. tostring(where))
	-- the way in
	local last, worst = nil, 0
	for z = -20, -82, -2 do
		local y = land.under(0, z, 262) -- (the way lies on the ground)
		if last then
			worst = math.max(worst, y - last)
		end
		last = y
	end
	check(math.abs((last or 0) - H.shore) < 0.1 and worst < 4.5, "up the last of the way and onto the shore", string.format("%.1f, a step of %.1f", last or 0, worst))
	check(H.shore - H.bridge <= 4.1 and H.bridge - H.floor <= 4.1, "over the two near pillars onto the floor, and back up again")
	for _, q in Rules.HEXES do
		if q.kind ~= "bridge" and land.bedrock(q.x, q.z) > H.floor - 4 then
			check(false, "a pillar stands in the lake", q.x .. " " .. q.z .. " " .. land.bedrock(q.x, q.z))
		end
	end
	local line = {}
	for z = -290, -40, 14 do
		local row = {}
		for x = -168, 168, 14 do
			table.insert(row, string.format("%3d", land.bedrock(x, z)))
		end
		table.insert(line, table.concat(row, " "))
	end
	if process.args[1] == "map" then
		print(table.concat(line, "\n"))
	end
end
print(if failures == 0 then "kettle_check: all ok" else "kettle_check: " .. failures .. " FAILED")
if failures > 0 then
	process.exit(1)
end
