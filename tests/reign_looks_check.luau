--[[
	NOTHING A MONARCH WEARS OR LEAVES STANDING IS A BLOCK, with none of our own pictures or meshes there
	(client/ReignFx, client/ReignLooks):
	  - every form at every tier, on a body: no box, no lit shape, no bare sheet (tests/block_census);
	    welded to the body, touching nothing; not more pieces than sixteen of them on a server can carry
	  - a shape is where the look put it: moved and sized as the thing, whatever part it is made of
	  - every Monarch move the server sends (tests/move_play_check beats FILE), looked at as it plays
	Run: lune run tests/reign_looks_check [FILE of beats already made] ["crowd" | "furnace embers"]
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local H = require("../tools/vfx/fx_harness")
local Census = require("./block_census")
local V, CF = roblox.Vector3.new, roblox.CFrame
local failed = 0
-- (something after the file: "crowd", the sixteen alone; or a move's name, to look at a few of them)
local ONLY = process.args[2]
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil and extra ~= "" then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end
local h = H.new({ tier = "high", step = 1 / 20, noImages = true })
local errors = {}
h.onError = function(e)
	table.insert(errors, tostring(e))
end
h.onWarn = function(t)
	if (string.find(t, "Fx]", 1, true) or string.find(t, "[Effects]", 1, true)) then
		table.insert(errors, t)
	end
end
local ReignFx, PlayFx = h.optional("ReignFx"), h.optional("PlayFx")
local figure: any = nil
local census = Census(h, function(d: any): boolean
	-- (the body and what it holds; what it WEARS as a Monarch is looked at)
	return d.Name == "Figure" or (d.Name ~= "ReignForm" and figure ~= nil and d:FindFirstAncestorOfClass("Model") == h.unwrap(figure))
end)
local function told(): string
	local out = {}
	for _, r in census.rows() do
		table.insert(out, r.kind .. " " .. r.who .. " " .. r.shape .. " " .. r.material .. " " .. r.size .. " in " .. table.concat(r.at, ", ", 1, math.min(#r.at, 3)))
	end
	return #out .. ": " .. table.concat(out, "\n        ", 1, math.min(#out, 12))
end

-- 1. what they wear
local ids = {}
do
	ReignFx.on({ id = "?" })
	for id in ReignFx.KINDS do
		table.insert(ids, id)
	end
	table.sort(ids)
end
check(#ids == #h.require(h.sharedRoot.Hunter.Subclasses).list, "a look a crown (" .. #ids .. ")", #ids)
local most, who, loose = 0, "?", {}
for _, id in if ONLY then {} else ids do
	for tier = 1, 3 do
		h.reset()
		figure = h.rig("crystal_longsword", V(0, 3, 0), 2)
		h.casterModel = figure
		h.player = { Character = figure, UserId = 1 }
		figure:SetAttribute("Reign", id)
		if not ReignFx.form(figure, tier) then
			table.insert(loose, id .. " " .. tier .. ": no form")
			continue
		end
		h.advance(h.now() + 1.5)
		census.look(id .. " " .. tier)
		local n = 0
		for _, p in figure:FindFirstChild("ReignFormLook"):GetChildren() do
			n += 1
			if p.Anchored or p.CanCollide or not p.Massless or not p:FindFirstChildOfClass("Weld") then
				table.insert(loose, id .. " " .. tier)
				break
			end
		end
		if n > most then
			most, who = n, id .. " " .. tier
		end
	end
end
check(#loose == 0, "every form welds to the body and touches nothing", table.concat(loose, ", "))
check(most <= 64, "the biggest form is " .. most .. " pieces (" .. who .. ")")
check(#census.rows() == 0, "nothing a Monarch wears is a block", told())
census.clear()

-- 2. a shape is where it was put
do
	local G = ReignFx.tools()
	local cf = CF.new(3, 5, -2) * CF.Angles(0.3, 1.1, -0.4)
	local bad = {}
	for _, as in { "rod", "rodZ", "disc", "blade", "edge", "fang", "tooth", "sheet", "stone", "ball" } do
		local room = if as == "rodZ" then V(0.5, 0.5, 4) elseif as == "disc" then V(4, 4, 0.5) else V(1, 4, 0.5)
		local p = G.solid({ As = as, Size = room, CFrame = cf }, 5)
		G.put(p, cf)
		local off = (G.at(p).Position - cf.Position).Magnitude + (G.at(p).UpVector - cf.UpVector).Magnitude
		G.size(p, room * 2)
		local s = p.Size
		if off > 1e-3 or math.max(s.X, s.Y, s.Z) < 7.9 or p.Shape.Name == "Block" then
			table.insert(bad, as)
		end
	end
	-- (a leaf is one leaf: its two halves meet along their tall sides)
	local list = {}
	G.leaf(function(s, at, c, as)
		local p = G.solid({ As = as, Size = s, CFrame = at, Color = c }, 5)
		table.insert(list, p)
		return p
	end, V(2, 6, 0.4), cf, roblox.Color3.new(1, 0, 0), roblox.Color3.new(0, 0, 1))
	for i, p in list do
		-- (a wedge's tall side is its own +Z: it has to face the other half)
		local tall = (p.CFrame * CF.new(0, 0, p.Size.Z / 2)).Position
		if (tall - cf.Position).Magnitude > 0.05 or p.CFrame.UpVector:Dot(cf.UpVector) < 0.99 then
			table.insert(bad, "leaf " .. i)
		end
	end
	check(#bad == 0, "a shape is where the look put it", table.concat(bad, ", "))
end

-- 3. what their moves leave standing
local file = process.args[1]
if file == "--" then
	file = process.args[2]
end
if not file then
	file = (process.env.TMPDIR or "/tmp") .. "/reign_beats.json"
	local run = process.exec("lune", { "run", "tests/move_play_check", "beats", file })
	if not run.ok then
		check(false, "the server's side", run.stdout .. run.stderr)
		process.exit(1)
	end
end
local function home(v: any): any
	if type(v) == "table" and type(v[1]) == "number" and v[1] > 2500 then
		return { v[1] - 3000, v[2], v[3] - 3000 }
	end
	return v
end
local takes = serde.decode("json", fs.readFile(file))
-- (sixteen Monarchs in one street, everything they can leave standing at once, three times over)
if not ONLY or ONLY == "crowd" then
	h.reset()
	h.player = { UserId = 1 }
	local parts, out = 0, 0
	for turn = 1, 3 do
		for who = 1, 16 do
			for _, take in takes do
				if string.sub(take.play, 1, 6) == "reign_" then
					for _, b in take.beats do
						if b.d.fx == "reign" then
							local d = table.clone(b.d)
							d.player = who
							for k, v in d do
								d[k] = home(v)
							end
							d.n = if type(d.n) == "number" and d.id ~= "tide" then d.n + turn * 100 else d.n
							pcall(ReignFx.on, d)
						end
					end
				end
			end
		end
		out = math.max(out, ReignFx.out())
		h.advance(h.now() + 0.6) -- (what made room for the newer ones has gone)
		local n, by = 0, {}
		for _, x in h.workspace:GetDescendants() do
			-- (what stands is ours; the pools of moving pieces have caps of their own)
			if x:IsA("BasePart") and x.Parent.Name ~= "CombatFxPool" and x.Parent.Name ~= "FxSprites" then
				n += 1
				local k = x.Name .. " in " .. x.Parent.Name
				by[k] = (by[k] or 0) + 1
			end
		end
		parts = math.max(parts, n)
		if ONLY then
			for k, c in by do
				print("        " .. c .. " " .. k)
			end
		end
	end
	check(out > 20 and out <= 70, "sixteen Monarchs at once leave " .. out .. " things standing (70 at most)")
	check(parts <= 900, "made of " .. parts .. " parts (900 at most)")
	errors = {}
end
if ONLY == "crowd" then
	print("reign_looks_check: the crowd alone, " .. failed .. " failed")
	process.exit(if failed == 0 then 0 else 1)
end
local plays = 0
for _, take in takes do
	if string.sub(take.play, 1, 6) ~= "reign_" or (ONLY and not string.find(take.play .. " " .. take.form, ONLY)) then
		continue
	end
	plays += 1
	h.reset()
	figure = h.rig("crystal_longsword", V(0, 3, 0), 2)
	h.casterModel = figure
	h.player = { Character = figure, UserId = 1 }
	h.Abilities.byId[take.row.id] = take.row
	local name = take.play .. " " .. take.form
	local t0 = h.now()
	local function upTo(t: number)
		while h.now() < t0 + t - 1e-6 do
			h.advance(math.min(t0 + t, h.now() + 0.15))
			census.look(name, 0.15)
		end
	end
	for _, b in take.beats do
		local d = b.d
		for k, v in d do
			if type(v) == "table" and type(v[1]) == "number" then
				d[k] = home(v)
			elseif type(v) == "table" and type(v[1]) == "table" then
				for i, x in v do
					v[i] = if d.ev == "walk" then { x[1], x[2] - 3000, x[3] - 3000 } else home(x)
				end
			end
		end
		d.player = 1
		upTo(b.t)
		local ok, err
		if d.fx == "ability" then
			ok, err = pcall(h.SkillFx.play, d)
		elseif d.fx == "reign" then
			ok, err = pcall(ReignFx.on, d)
		else
			ok, err = pcall(PlayFx.on, d)
		end
		if not ok then
			table.insert(errors, name .. ": " .. tostring(err))
		end
		census.look(name, 0.05)
	end
	upTo((take.beats[#take.beats] or { t = 0 }).t + 1.2)
end
check(plays >= (if ONLY then 1 else 90), plays .. " Monarch moves played")
check(#census.rows() == 0, "nothing a Monarch leaves standing is a block", told())
check(#errors == 0, "nothing fails", #errors .. ": " .. table.concat(errors, " | ", 1, math.min(5, #errors)))
print(if failed == 0 then "reign_looks_check: all good" else "reign_looks_check: " .. failed .. " failed")
process.exit(if failed == 0 then 0 else 1)
