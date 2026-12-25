--[[
	WHAT A PLAYER SEES OF EVERY MOVE: each move cast from the normal fight camera (14 studs behind, 7
	up), with the beats the server really sends for its play, on a device without our own pictures and
	meshes (the state the owner plays in), written a move a line for tools/vfx/see_moves.py, which
	measures how much of the screen it changes on a dark floor and on a pale one, for how long, and
	what of it lies behind the caster or under the floor.
		lune run tests/move_play_check beats FILE
		lune run tools/vfx/see_moves.luau FILE [part/of] [class,class | id,id] [--low] | python3 tools/vfx/see_moves.py OUT.json
	(--look=ID,ID: the same lines, with every scene kept, for see_moves.py --sheet)
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local stdio = require("@lune/stdio")
local H = require("./fx_harness")
local V = roblox.Vector3.new
local a = process.args
local file, part, of, only, low, root = a[1], 1, 1, nil, false, nil
for i = 2, #a do
	local p, n = string.match(a[i], "^(%d+)/(%d+)$")
	if p then
		part, of = tonumber(p) :: number, tonumber(n) :: number
	elseif a[i] == "--low" then
		low = true
	elseif string.sub(a[i], 1, 7) == "--root=" then
		root = string.sub(a[i], 8)
	else
		only = {}
		for _, w in string.split(a[i], ",") do
			only[w] = true
		end
	end
end
local takes = {}
for _, t in serde.decode("json", fs.readFile(file)) do
	takes[t.play .. " " .. t.form] = t
end
local h = H.new({ tier = if low then "low" else "high", step = 1 / 30, root = root })
local warned = {}
h.onWarn = function(t)
	table.insert(warned, string.sub(t, 1, 200))
end
local A, PlayFx = h.Abilities, h.optional("PlayFx")
local WEAPON = { fighter = "plain_katana", mage = "mana_staff", assassin = "shadowglass", tanker = "riot_shield", healer = "medic_scepter", ranger = "yew_longbow" }
local function P(v)
	return { v.X, v.Y, v.Z }
end
local function home(v: any)
	if type(v) == "table" and type(v[1]) == "number" and v[1] > 2000 then
		return { v[1] - 3000, v[2] - 1, v[3] - 2994 }
	elseif type(v) == "table" then
		for i, x in v do
			v[i] = home(x)
		end
	end
	return v
end
h.capture = true
-- (the moments after the server's answer; -1 is the end of the wind-up)
local AT = { 0.05, 0.12, 0.2, 0.3, 0.42, 0.6, 0.9 }
local list = {}
for _, ab in A.LIST or A.list or {} do
	table.insert(list, ab)
end
if #list == 0 then
	for _, ab in A.byId do
		table.insert(list, ab)
	end
end
table.sort(list, function(x, y)
	return x.id < y.id
end)
local EYE, LOOK = V(0, 10, 20), V(0, 4.5, 6)
for i, ab in list do
	if (i - 1) % of ~= part - 1 then
		continue
	end
	local class = ab.class or (type(ab.classes) == "table" and ab.classes[1]) or "fighter"
	if not WEAPON[class] then
		class = "fighter"
	end
	if only and not only[class] and not only[ab.id] then
		continue
	end
	h.reset()
	h.bursts = {}
	table.clear(warned)
	h.camera.CFrame = h.lookAt(EYE, LOOK)
	local at, to = V(0, 3, 6), V(0, 3, -9)
	h.casterModel = h.rig(WEAPON[class], at, 2)
	h.player = { Character = h.casterModel, UserId = 1 }
	local take = if ab.play then takes[ab.play .. " " .. tostring(ab.form)] else nil
	local reach = tonumber(ab.range) or 30
	if reach < 12 and not take then
		to = V(0, 3, 6 - math.max(5, reach * 0.8))
	end
	for _, off in { V(0, 0, 0), V(5, 0, 1.5), V(-4.6, 0, 2) } do
		for _, b in { { V(2.4, 3, 1.4), 3.4 }, { V(1.4, 1.4, 1.4), 5.6 }, { V(2.1, 2, 1.1), 1 } } do
			local p = roblox.Instance.new("Part")
			p.Size = b[1]
			p.CFrame = roblox.CFrame.new(to.X + off.X, b[2], to.Z + off.Z)
			p.Color = roblox.Color3.fromRGB(66, 60, 76)
			p.Parent = h.workspace
		end
	end
	for _, d in h.workspace:GetDescendants() do
		if d:IsA("BasePart") and not d:FindFirstAncestor("CombatFxPool") and not d:FindFirstAncestor("FxSprites") and d.Transparency < 0.99 then
			d:SetAttribute("Who", if d:FindFirstAncestorOfClass("Model") then "caster" else "foe")
		end
	end
	local msg: any = {
		fx = "ability", ability = ab.id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot, casterClass = class,
		player = 1, rank = ab.rank or 1, at = P(at), dir = P((to - at).Unit), floor = 0, radius = ab.radius, range = ab.range, duration = ab.duration, to = P(to),
		targets = { P(to), P(to + V(5, 0, 1.5)), P(to + V(-4.6, 0, 2)) }, healed = { P(at) },
	}
	local own = tonumber(ab.cast) or 0
	local cast = if own > 0 then math.max(own, 0.2) else 0.24
	local todo: { { any } } = {}
	if take then
		local was, now = nil, cast
		for _, b in take.beats do
			now += if was then math.min(b.t - was, 1.2) else 0
			was = b.t
			local d = home(table.clone(b.d))
			d.ability, d.element, d.tier, d.slot, d.casterClass, d.class, d.shape = ab.id, ab.element, ab.tier, ab.slot, class, class, ab.shape
			d.player = 1
			table.insert(todo, { now, d })
		end
	else
		table.insert(todo, { cast, msg })
	end
	local scenes, errs = {}, {}
	local function shoot(t: number)
		local d = h.dump("")
		d.frame, d.counts, d.lights, d.tag, d.gems = nil, nil, nil, nil, nil
		d.at = t
		table.insert(scenes, d)
	end
	local okC, whyC = pcall(function()
		if own > 0 then
			local c = table.clone(msg)
			c.cast = cast
			h.SkillFx.cast(c)
		else
			h.SkillFx.press(h.casterModel, ab.id)
		end
	end)
	if not okC then
		table.insert(errs, "cast: " .. string.sub(tostring(whyC), 1, 160))
	end
	h.advance(cast * 0.85)
	shoot(-1)
	local k = 1
	for _, t in AT do
		while todo[k] and todo[k][1] <= cast + t do
			h.advance(todo[k][1])
			local d = todo[k][2]
			local ok, why = pcall(if d.fx == "ability" then h.SkillFx.play else PlayFx.on, d)
			if not ok then
				table.insert(errs, tostring(d.ev or d.fx) .. ": " .. string.sub(tostring(why), 1, 160))
			end
			k += 1
		end
		h.advance(cast + t)
		shoot(t)
	end
	local W = h.optional("FxWatch")
	stdio.write(serde.encode("json", {
		id = ab.id, name = ab.name, class = class, tier = ab.tier, rank = ab.rank, slot = ab.slot, shape = ab.shape, play = ab.play, form = ab.form, element = ab.element, kind = ab.kind,
		cast = own, cooldown = ab.cooldown, beats = if take then #take.beats else 0, errors = errs, warned = table.clone(warned), scenes = scenes, bursts = h.bursts,
	}) .. "\n")
end
