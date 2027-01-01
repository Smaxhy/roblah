--[[
	EVERY SHAPE A PLAYER COULD CALL "A BLOCK", counted while the real effect code plays on the fx rig
	(tools/vfx/fx_harness): who made it, how big, of what, and for how long it was in sight.

		local census = require("./block_census")(h, own)     own(part) -> true: a body, not an effect
		census.look(label)                                   once a frame, after h.advance
		census.rows() -> { { kind, who, name, shape, material, color, size, seconds, n, at = { label } } }

	kinds:  lit     a Neon part in sight that is not drawn as light (client/FxShipped.wear)
	        box     a plain Block, or a MeshPart with no mesh (Roblox draws a grey box), standing square or not
	        slab    a flat Block sheet lying or standing there
	        ribbon  (a Trail that is on, wider than 1 stud and bare, too)
	                a Beam with nothing to soften its edges, wider than 1 stud all the way along, or straight and
	                wider than 1 anywhere (a crescent, thin at its ends and bent, is a blade of light)
	        stub    a bare straight Beam less than six times as long as it is wide: a small white block (a ring of
	                them stood round a Hunter's feet: a short stroke has soft sides, client/FxShipped)
	        wide    a thing a stud across or more that you see through, or of plain colour (not stone, ice, steel,
	                wood), or a flat sheet of any of them: water, a shield, a wall of ice are strokes of light
	        board   a wedge of stone, ice or steel with a broad flat face, nothing lit on it: a plank of the wall it was
	                meant to be (a corner wedge comes to a point, and reads as a shard)
	        ball    a round thing over a stud across that is neither stone nor lit nor cracked
	(BUILT: the big things you can name that are meant to be solid: an anvil, a tree, a gate, a sun, a tower)
	        square  an emitter that throws plain squares (no texture)
]]
local LIT, BOX, SLAB = 0.45, 0.32, 0.6 -- (smaller than this, in studs, is a spark or a chip)
local FIRM = { Slate = true, Rock = true, Basalt = true, Granite = true, Concrete = true, Ice = true, Glacier = true, Metal = true, DiamondPlate = true, Wood = true, WoodPlanks = true, Limestone = true, Marble = true, Fabric = true, Sand = true, Grass = true, LeafyGrass = true, CrackedLava = true, Pebble = true, Cobblestone = true,
	Brick = true, Pavement = true, Asphalt = true, Ground = true, Mud = true, Sandstone = true, Snow = true, Salt = true, Plaster = true, CeramicTiles = true, ClayRoofTiles = true, RoofShingles = true, CorrodedMetal = true }
local SKIP = { livePart = true, takePart = true, part = true, solid = true, fxPart = true, bar = true, newPart = true, tweenPart = true, made = true, take = true, asLight = true, seg = true }

local BUILT = {
	["FormCrownFx.thing"] = "an anvil, a gate, riders, bells", ["FormCrownFx.tree"] = "a tree's trunk", ["FormCrownFx.fruit"] = "its fruit", ["FormUltFx.ball"] = "a sun under its petals",
	["CrownFront.effects"] = "a tower breaking up", ["Mountain"] = "a mountain, a hand of stone", ["Dawn.noon"] = "the noon sun's rays", ["Furnace.open"] = "a furnace's doors", ["FormCrownFx.pour"] = "bubbles of venom",
}
local BUILT_NAME = {
	Thread = "a thread it hangs by", Pane = "a sheet of ice, in splinters", Post = "an iron post", Link = "a chain's links", Leaf = "a leaf, a ticket, a page in the wind", Door = "a stone door", Dark = "the dark closing in, black smoke over its edges", Roof = "the ceiling of a place made for a scene", Water = "black water",
	RingStone = "a great stone ring", Stone = "a standing stone, a wall's stones (two wedges each: they break apart)", Step = "a stair of stone", Channel = "a groove cut in a stone", Letter = "a letter cut in a stone, not lit yet", Carved = "signs cut in a floor or a door, not lit yet",
	Mirror = "a standing mirror: its glass, its dark, its frame", Hole = "the dark behind a broken wall (the stones round it stay)", Anvil = "an anvil: foot, waist, face and horn", Shaft = "an arrow's shaft, with its head and its feathers", Plinth = "what a statue stands on",
	UltOrb = "a black sun: two hoops of light turn round it, and what it draws in runs to it",
	Throne = "a throne: steps, seat, cushion, pointed back, arms and posts of shaped pieces (client/BossProps)", Book = "an open book: boards, spine, a stack of leaves, brass corners (client/BossProps)",
	Snow = "a drift of snow and the clods that fall off it",
	Forged = "a great blade, shield, hammer, bell or plow put together of tubes, wedges and boards (client/PlayFxBladesKit)",
}
local function built(by: string, name: string): boolean
	if BUILT_NAME[name] then
		return true
	end
	for name in BUILT do
		if string.find(by, name, 1, true) then
			return true
		end
	end
	return false
end

return function(h: any, own: ((any) -> boolean)?): any
	local C: any = { step = 0 }
	local rows: { [string]: any } = {}

	-- who asked for this part: the first two functions of the game's own code under it
	local function who(): string
		local out = {}
		for level = 3, 40 do
			local src, line, name = debug.info(level, "sln")
			if src == nil then
				break
			end
			local file = string.match(src, "([%w_]+)%.luau") or string.match(src, "([%w_]+)$")
			if string.find(src, "src/", 1, true) and file and file ~= "FxShipped" and not SKIP[name or ""] and not (h.skip and h.skip[file]) then
				table.insert(out, file .. (if name and name ~= "" then "." .. name else "") .. ":" .. line)
				if #out >= 2 then
					break
				end
			end
		end
		return if #out > 0 then table.concat(out, " < ") else "?"
	end
	h.onSet = function(real: any, key: string)
		if key == "new" or key == "Name" or key == "Material" then
			local cls = real.ClassName
			if cls == "Part" or cls == "MeshPart" or cls == "Trail" then
				local w = who()
				if w ~= "?" then
					-- (on the part itself: Lune hands out a new face for the same instance each time)
					pcall(function()
						real:SetAttribute("MadeBy", w)
					end)
				end
			end
		end
	end

	local function add(kind: string, d: any, size: string, big: number, extra: any)
		local by = d:GetAttribute("MadeBy") or (d.Parent and d.Parent:GetAttribute("MadeBy")) or "?"
		local key = kind .. "|" .. (if h.lines then by else (string.gsub(by, ":%d+", ""))) .. "|" .. d.Name .. "|" .. extra.shape .. extra.material
		local r = rows[key]
		if not r then
			r = { kind = kind, who = by, name = d.Name, shape = extra.shape, material = extra.material, color = extra.color, size = size, big = big, seconds = 0, n = 0, at = {}, frame = -1, here = 0 }
			rows[key] = r
		end
		if big > r.big then
			r.big, r.size, r.color = big, size, extra.color
		end
		if r.frame ~= C.frame then
			r.frame, r.here = C.frame, 0
			r.seconds += C.dt
		end
		r.here += 1
		r.n = math.max(r.n, r.here)
		if not table.find(r.at, C.label) and #r.at < 40 then
			table.insert(r.at, C.label)
		end
	end
	local function place(a: any): any
		local p = a.Parent
		return if p and p:IsA("BasePart") then (p.CFrame * a.CFrame).Position else a.Position
	end
	local function hidden(d: any): boolean
		for _, c in d:GetChildren() do
			if c:IsA("SpecialMesh") and c.Scale.Magnitude < 0.01 then
				return true
			end
		end
		return false
	end
	C.frame, C.dt, C.label = 0, 1 / 30, "?"
	-- (labels under which anything at all was in sight: what never is on it drew nothing)
	C.seen = {} :: { [string]: boolean }
	local function clear(t: any): boolean
		local best = 1
		for _, k in t.Keypoints do
			best = math.min(best, k.Value)
		end
		return best >= 0.95
	end
	function C.look(label: string, dt: number?)
		C.frame += 1
		C.label, C.dt = label, dt or 1 / 30
		for _, d in h.workspace:GetDescendants() do
			local cls = d.ClassName
			if not C.seen[label] then
				if (cls == "Beam" or cls == "Trail") and d.Enabled and not clear(d.Transparency) then
					C.seen[label] = true
				elseif cls == "ParticleEmitter" and d.Enabled and d.Rate > 0 and not (own and own(d)) then
					C.seen[label] = true
				elseif (cls == "Part" or cls == "MeshPart") and d.Transparency < 0.95 and not (own and own(d)) then
					C.seen[label] = true
				end
			end
			if cls == "Part" or cls == "MeshPart" then
				if d.Transparency >= 0.95 or d:GetAttribute("OfLight") or hidden(d) or (own and own(d)) then
					continue
				end
				local s = d.Size
				local L, low = math.max(s.X, s.Y, s.Z), math.min(s.X, s.Y, s.Z)
				local mid = s.X + s.Y + s.Z - L - low
				local shape = if cls == "MeshPart" then (if d.MeshId == "" and not d:GetAttribute("Meshed") then "Block" else "Mesh") else d.Shape.Name
				-- (a block rounded by a mesh: an egg, a drop, or, flat, a pool)
				local egg = if shape == "Block" then d:FindFirstChildOfClass("SpecialMesh") else nil
				if egg and egg.MeshType.Name == "Sphere" then
					shape = if low < 0.5 and mid > 1.6 then "Cylinder" else "Ball"
				end
				local mat = d.Material.Name
				local extra = { shape = shape, material = mat, color = string.format("%d,%d,%d", d.Color.R * 255, d.Color.G * 255, d.Color.B * 255) }
				local size = string.format("%.2fx%.2fx%.2f", L, mid, low) .. (if d.Transparency > 0.04 then string.format(" (%.0f%% clear)", d.Transparency * 100) else "")
				if mat == "Neon" then
					-- (a dark disc is a hole, not a light: a Gate's basin and eye)
					if L > LIT and not (shape == "Cylinder" and math.max(d.Color.R, d.Color.G, d.Color.B) < 0.25) then
						add("lit", d, size, L * mid, extra)
					end
				elseif shape == "Wedge" and FIRM[mat] and mid >= 2 and L >= 3 and not d:FindFirstChildOfClass("Beam") and not built(d:GetAttribute("MadeBy") or "", d.Name) then
					add("board", d, size, L * mid, extra)
				elseif shape == "Ball" then
					if low >= 1.2 and not FIRM[mat] and mat ~= "ForceField" and d.Transparency < 0.6 and not d:FindFirstChildOfClass("Beam") and not built(d:GetAttribute("MadeBy") or "", d.Name) then
						add("ball", d, size, L * mid, extra)
					end
				elseif shape == "Wedge" or shape == "CornerWedge" then
					local see = d.Transparency > 0.05 and (not FIRM[mat] or mat == "Ice" or mat == "Glacier") -- (a stone may fade as it goes)
					if not BUILT_NAME[d.Name] and mid >= 1.1 and (see or not FIRM[mat] or (low < mid * 0.35 and mid > 1.6)) then
						add("wide", d, size, L * mid, extra)
					end
				elseif shape == "Cylinder" then
					-- (a dark one is a hole)
					if low < 0.5 and mid > 1.6 and not d:FindFirstChildOfClass("Beam") and d.Transparency > 0.05 and (not FIRM[mat] or mat == "Ice") and math.max(d.Color.R, d.Color.G, d.Color.B) > 0.3 then
						add("wide", d, size, L * mid, extra)
					end
				elseif shape == "Block" and not BUILT_NAME[d.Name] then
					if low <= 0.2 and mid > SLAB then
						add("slab", d, size, L * mid, extra)
					elseif L > BOX then
						add("box", d, size, L * mid, extra)
					end
				end
			elseif cls == "Trail" then
				if d.Enabled and d.Texture == "" and d.Attachment0 and d.Attachment1 and d.Transparency.Keypoints[1].Value < 0.95 then
					local wide = (place(d.Attachment0) - place(d.Attachment1)).Magnitude * d.WidthScale.Keypoints[1].Value
					if wide > 1 then
						add("ribbon", d, string.format("%.2f wide", wide), wide, { shape = "Trail", material = "-", color = "-" })
					end
				end
			elseif cls == "Beam" then
				if d.Texture == "" and math.min(d.Width0, d.Width1) >= 0.35 and d.Attachment0 and d.Attachment1 and d.Attachment0.Parent and math.abs(d.CurveSize0) + math.abs(d.CurveSize1) < 0.05 then
					local clear = 1
					for _, k in d.Transparency.Keypoints do
						clear = math.min(clear, k.Value)
					end
					local long = (place(d.Attachment0) - place(d.Attachment1)).Magnitude
					if long > 0.3 and long < math.min(d.Width0, d.Width1) * 6 and clear < 0.6 and d.Enabled ~= false then
						add("stub", d, string.format("%.2f by %.2f", long, d.Width0), long, { shape = "Beam", material = "-", color = "-" })
					end
				end
				if d.Texture == "" and (math.min(d.Width0, d.Width1) > 1 or (math.max(d.Width0, d.Width1) > 1 and math.abs(d.CurveSize0) + math.abs(d.CurveSize1) < 0.05)) and d.Attachment0 and d.Attachment0.Parent then
					local on = true
					pcall(function()
						on = d.Enabled ~= false and d.Transparency.Keypoints[1].Value + d.Transparency.Keypoints[#d.Transparency.Keypoints].Value < 1.9
					end)
					if on then
						add("ribbon", d, string.format("%.2f wide", math.max(d.Width0, d.Width1)), d.Width0 + d.Width1, { shape = "Beam", material = "-", color = "-" })
					end
				end
			end
		end
	end
	function C.emitted(pe: any)
		C.seen[C.label] = true
		if pe.Texture == "" or string.find(pe.Texture, "SquareParticle", 1, true) then
			add("square", pe, "?", 1, { shape = "Emitter", material = "-", color = "-" })
		end
	end
	function C.rows(): { any }
		local list = {}
		for _, r in rows do
			table.insert(list, r)
		end
		table.sort(list, function(a, b)
			return a.seconds * a.big * a.n > b.seconds * b.big * b.n
		end)
		return list
	end
	function C.clear()
		table.clear(rows)
	end
	return C
end
