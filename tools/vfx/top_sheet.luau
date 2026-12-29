--[[
	THE MOVES USED MOST, AS THEY REALLY GO: a class's own bar at a rank, each move played with every
	beat the server really sends for its play (tests/move_play_check beats), drawn at six moments:
	drawn in, loosed, the blow, a moment after, its last beat, what is left.
		lune run tests/move_play_check beats FILE
		lune run tools/vfx/top_sheet.luau <name> FILE class[,class] [rank] [--root=DIR] [--low] [--measure] [slots: QER...]
		python3 tools/vfx/render_fx.py <name> --out=PATH
	--measure draws nothing and says instead, for each: things out while it is drawn in, how hard it shook
	you, its light, things out at the five moments after, the pieces it is made of, and which other of
	its class it looks like.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local H = require("./fx_harness")
local V = roblox.Vector3.new
local a = process.args
local name, file, class = a[1], a[2], a[3]
local rank, root, low, slots, measure = 1, nil, false, nil, false
for i = 4, #a do
	if tonumber(a[i]) then
		rank = tonumber(a[i]) :: number
	elseif string.sub(a[i], 1, 7) == "--root=" then
		root = string.sub(a[i], 8)
	elseif a[i] == "--low" then
		low = true
	elseif a[i] == "--measure" then
		measure = true
	else
		slots = a[i]
	end
end
local takes = {}
for _, t in serde.decode("json", fs.readFile(file)) do
	takes[t.play .. " " .. t.form] = t
end
local h = H.new({ tier = if low then "low" else "high", step = 1 / 60, root = root })
h.onWarn = function(t)
	print("warn: " .. string.sub(t, 1, 300))
end
local A, PlayFx = h.Abilities, h.optional("PlayFx")
local WEAPON = { fighter = "plain_katana", mage = "mana_staff", assassin = "shadowglass", tanker = "riot_shield", healer = "medic_scepter", ranger = "yew_longbow" }
local function P(v)
	return { v.X, v.Y, v.Z }
end
-- (the server's rig stood at 3000, 3000 on a floor at 1, and faced -Z; here it stands at 0, 6 on 0)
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
-- (--measure) the pieces as they are asked for, and how hard the view was knocked
local X, F = h.FxPieces, h.CombatFx
local seen: { [string]: any } = {}
local into: any, onShake: any, onLight: any = nil, nil, nil
local function watch(t: any, shake: any, light: any)
	into, onShake, onLight = t, shake, light
end
local function things(): number
	local l = h.live()
	local n = X.linesOut() + (tonumber((F.counts() or {}).forms) or 0)
	for _, k in { "parts", "beams", "pooledParts", "sprites", "planes", "lightsOn" } do
		n += tonumber(l[k]) or 0
	end
	return n
end
local function alike(x: any, y: any): number
	local dot, nx, ny = 0, 0, 0
	for k, v in x do
		dot += v * (y[k] or 0)
		nx += v * v
	end
	for _, v in y do
		ny += v * v
	end
	return if nx > 0 and ny > 0 then dot / math.sqrt(nx * ny) else 0
end
if measure then
	local depth = 0
	for k, f in X do
		if type(f) == "function" and not table.find({ "look", "count", "onFloor", "flat", "round", "later", "heat", "linesOut", "near", "foes", "blows", "sprites" }, k) then
			X[k] = function(...)
				if into and depth == 0 then
					into[k] = (into[k] or 0) + 1
				end
				depth += 1
				local got = table.pack(pcall(f, ...))
				depth -= 1
				if not got[1] then
					error(got[2], 0)
				end
				return table.unpack(got, 2, got.n)
			end
		end
	end
	local shake0, light0 = F.shake, F.light
	F.shake = function(k, ...)
		if onShake then
			onShake(tonumber(k) or 0)
		end
		return shake0(k, ...)
	end
	F.light = function(at, c, r, b, ...)
		if onLight then
			onLight(tonumber(b) or tonumber(r) or 0)
		end
		return light0(at, c, r, b, ...)
	end
end
local EYE, AT = V(17, 9.5, 17), V(0, 3.2, -3)
local out = { scenes = {}, bursts = {}, texmap = {}, layout = { cols = 6, w = 340, h = 250 } }
h.capture = true
local wanted = {}
for _, c in string.split(class, ",") do
	local bar = A.resolveBar(c, nil, nil, rank, nil)
	for _, slot in A.SLOTS do
		if bar[slot] and A.byId[bar[slot]] and (not slots or string.find(slots, slot)) then
			table.insert(wanted, { c, slot, A.byId[bar[slot]] })
		end
	end
end
for _, w in wanted do
	local class, slot, ab = w[1], w[2], w[3]
	h.reset()
	h.bursts = {}
	h.camera.CFrame = h.lookAt(EYE, AT)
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
	local msg: any = {
		fx = "ability", ability = ab.id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot, casterClass = class,
		player = 1, rank = rank, at = P(at), dir = P((to - at).Unit), floor = 0, radius = ab.radius, range = ab.range, duration = ab.duration, to = P(to),
		targets = { P(to), P(to + V(5, 0, 1.5)), P(to + V(-4.6, 0, 2)) }, healed = { P(at) },
	}
	local function shoot(tag: string)
		local d = h.dump(tag)
		d.cam = { P(EYE), P(AT) }
		table.insert(out.scenes, d)
		for _, b in h.bursts do
			local c = table.clone(b)
			c.scene = #out.scenes
			table.insert(out.bursts, c)
		end
	end
	-- what happens, in order. A move with a cast is drawn in for that long; one without goes off when the
	-- server answers, and only the press comes before it
	local own = tonumber(ab.cast) or 0
	local cast = if own > 0 then math.max(own, 0.2) else 0.24
	local todo: { { any } } = {}
	if take then
		local was, now = nil, cast
		for _, b in take.beats do
			-- (what waits for a foe, or for its time to run out, comes a second later here)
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
	if ab.play == "riposte" then
		-- (the server's take had nobody to strike it: here somebody does)
		local function beat(ev: string, t: number): any
			return { cast + t, { fx = "play", play = ab.play, form = ab.form, ev = ev, n = 77, player = 1, ability = ab.id, element = ab.element, tier = ab.tier, slot = ab.slot, casterClass = class, class = class, shape = ab.shape, at = P(at), to = P(to), dir = msg.dir, floor = 0, radius = ab.radius, left = ab.duration } }
		end
		todo = { beat("set", 0), beat("took", 0.5), beat("answer", 0.56) }
	end
	-- (its last beat that isn't only its end)
	local last = cast
	for _, t in todo do
		if t[2].ev ~= "gone" and t[2].ev ~= "move" and t[2].fx ~= "ability" then
			last = t[1]
		end
	end
	local shots = if last - cast < 0.15 then { last + 0.06, last + 0.17, last + 0.32, last + 0.6, last + 1.3 } else { cast + 0.08, cast + 0.26, last + 0.07, last + 0.3, last + 1.1 }
	table.sort(shots)
	local made, shook, light, left = {}, 0, 0, {}
	if measure then
		watch(made, function(k: number)
			shook = math.max(shook, k)
		end, function(b: number)
			light = math.max(light, b)
		end)
	end
	if own > 0 then
		local c = table.clone(msg)
		c.cast = cast
		h.SkillFx.cast(c)
	else
		h.SkillFx.press(h.casterModel, ab.id)
	end
	h.advance(cast * 0.85)
	local wind = if measure then things() else 0
	shoot(string.format("%s  %s %s T%d %s %s", ab.name, ab.slot, ab.shape or "", ab.tier or 0, ab.element or "", if ab.play then ab.play .. "/" .. tostring(ab.form) else ""))
	local k = 1
	for _, t in shots do
		while todo[k] and todo[k][1] <= t do
			h.advance(todo[k][1])
			local d = todo[k][2]
			local ok, why = pcall(if d.fx == "ability" then h.SkillFx.play else PlayFx.on, d)
			if not ok then
				print(ab.id .. " " .. tostring(d.ev or d.fx) .. ": " .. string.sub(tostring(why), 1, 200))
			end
			k += 1
		end
		h.advance(t)
		table.insert(left, if measure then things() else 0)
		shoot(string.format("+%.2f", t - cast))
	end
	if measure then
		watch(nil)
		local worst, near = 0, ""
		for id, m in seen[class] or {} do
			local x = alike(m, made)
			if x > worst then
				worst, near = x, id
			end
		end
		seen[class] = seen[class] or {}
		seen[class][ab.id] = made
		local list = {}
		for name, n in made do
			table.insert(list, { name, n })
		end
		table.sort(list, function(x, y)
			return x[2] > y[2]
		end)
		for i, x in list do
			list[i] = if i < 9 then x[1] .. (if x[2] > 1 then " " .. x[2] else "") else nil
		end
		print(string.format("%-8s %s %-27s %-15s %4d %5.2f %5.1f | %s | %s%s", class, slot, ab.id, if ab.play then ab.play .. "/" .. tostring(ab.form) else ab.shape, wind, shook, light, table.concat(left, " "), table.concat(list, ", "), if worst > 0.8 then string.format("   ~ %s %.2f", near, worst) else ""))
	end
end
if measure then
	process.exit(0)
end
if not fs.isDir("tools/vfx/shots") then
	fs.writeDir("tools/vfx/shots")
end
fs.writeFile("tools/vfx/shots/" .. name .. "_dump.json", serde.encode("json", out))
print("wrote " .. name .. " (" .. #out.scenes .. " scenes)")
