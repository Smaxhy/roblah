--[[
	EVERY ULTIMATE LOOKS LIKE ONE (client/UltFx): all moves with slot "G", each played through the
	client's own effect code as the server says it (tools/vfx/ult_takes: one message, or beat by beat for
	a move with a play of its own):
	  - all three beats are drawn: the call, a landing, what it leaves
	  - its front is really seen (from the ends of the lines and solids themselves, not from what the
	    code says) at 85% or more of how far the move truly reaches
	  - no plain block, no lit block, no bare ribbon (tests/block_census), also with none of our own
	    pictures (the harness's noImages) and with mesh drawing off
	  - never more pieces than UltFx.MOST, one move alone never more than its budget
	  - nothing solid between the camera and you, half a second after it went off
	  - another player's: no shake from beyond 60 studs, no dimming
	  - when it is over nothing of it is left
	With `big`: the big ordinary moves instead (slots R and T, client/BigFx) of the classes that are
	ready (UltFx.READY): the same, with their own smaller budget (UltFx.BIG), over a second and a half after
	they landed, and no two moves of one class with the same mark in the same element.
	Run: lune run tests/ult_fx_check [low|base|high] [part/of] [beats=FILE] [bare] [city | big [class=NAME] | marks] [table] [id ...]
	     (e.g. low 1/3; bare: no pictures and no meshes; city: only the Monarchs' last moves, as they
	     are cast in the streets, 500 to 700 studs wide: Hunter/Abilities.ULT.city; marks: only whose
	     mark is whose, for every class, which takes a second)
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

-- (a crash of Lune itself ends with exit code 0: the run is a child of this one, and only its own last
-- line counts)
if not process.env.ULT_FX_CHILD then
	local args = { "run", "tests/ult_fx_check", "--" }
	for _, a in process.args do
		if a ~= "--" then
			table.insert(args, a)
		end
	end
	local env = {}
	for k, v in process.env do
		env[k] = v
	end
	env.ULT_FX_CHILD = "1"
	local r = process.exec("lune", args, { env = env, stdio = { stderr = "inherit" } })
	print((string.gsub(r.stdout, "%s+$", "")))
	local last = string.match(r.stdout, "([^\n]+)%s*$") or ""
	if r.ok and string.match(last, "^ultimates %(.-%): all good$") then
		process.exit(0)
	end
	if not string.match(last, "^ultimates %(.-%): ") then
		print("ultimates: FAILED, it never got to its end (Lune crashed or was stopped)")
	end
	process.exit(1)
end

local tier, part, of, file, bare, say, only = "high", 1, 1, nil, false, false, {}
local city, big, marksOnly, class = false, false, false, nil
for _, a in process.args do
	local p, n = string.match(a, "^(%d+)/(%d+)$")
	if a == "low" or a == "base" or a == "high" then
		tier = a
	elseif p then
		part, of = tonumber(p) :: number, tonumber(n) :: number
	elseif string.sub(a, 1, 6) == "beats=" then
		file = string.sub(a, 7)
	elseif a == "bare" then
		bare = true
	elseif a == "city" then
		city = true
	elseif a == "big" then
		big = true
	elseif a == "marks" then
		big, marksOnly = true, true
	elseif string.sub(a, 1, 6) == "class=" then
		class = string.sub(a, 7)
	elseif a == "table" then
		say = true
	elseif a ~= "--" then
		table.insert(only, a)
	end
end
if not file and not marksOnly then
	file = (process.env.TMPDIR or "/tmp") .. "/play_beats.json"
	if not fs.isFile(file) then
		local run = process.exec("lune", { "run", "tests/move_play_check", "beats", file })
		if not run.ok then
			print("  FAIL  the server's side: " .. run.stdout .. run.stderr)
			process.exit(1)
		end
	end
end

local H = require("../tools/vfx/fx_harness")
local Takes = if marksOnly then nil else require("../tools/vfx/ult_takes")(file)
local V = roblox.Vector3.new
local h = H.new({ tier = tier, step = 1 / 20, random = true, noImages = bare })
local U, Fx, PlayFx, SkillFx = h.optional("UltFx"), h.CombatFx, h.optional("PlayFx"), h.SkillFx
local Pieces = h.optional("FxPieces")
if bare then
	Fx.gems = function()
		return false
	end
end
local errors: { string } = {}
h.onError = function(e)
	table.insert(errors, tostring(e))
end
h.onWarn = function(t)
	if string.find(t, "UltFx", 1, true) or string.find(t, "Fx]", 1, true) or string.find(t, "[Effects]", 1, true) then
		table.insert(errors, t)
	end
end
local census = require("./block_census")(h, function(d)
	local n = d.Name
	-- (only what UltFx makes: the rest is tests/plain_fx_check's)
	return not (string.sub(n, 1, 3) == "Ult")
end)
local shaken, dimmed = {}, 0
local shakeAt, shake = Fx.shakeAt, Fx.shake
local Post = h.optional("PostFx")
local dim = Post.dim
local mine, eyes = true, V(0, 0, 0)
local fromUlt = 0
Fx.shakeAt = function(pos, k, r)
	if string.find(debug.traceback(), "UltFx", 1, true) and (eyes - pos).Magnitude > 60 and r > 60 then
		table.insert(shaken, r)
	end
	return shakeAt(pos, k, r)
end
Fx.shake = function(k)
	if not mine and string.find(debug.traceback(), "UltFx", 1, true) then
		fromUlt += 1
	end
	return shake(k)
end
-- (at the picture itself, whoever asked for it: only what client/UltFx asked was counted here)
Post.dim = function(...)
	if not mine then
		dimmed += 1
	end
	return dim(...)
end

-- what of it can be seen right now: { x, z, r, y, opaque } for the ends of every line and solid
local host: any = nil
local function lines(): { any }
	local out = {}
	if not (host and host.Parent) then
		host = h.workspace:FindFirstChild("UltLines", true)
	end
	if not host then
		return out
	end
	for _, b in host:GetChildren() do
		if b.ClassName == "Beam" and b.Enabled ~= false then
			local tr = b.Transparency.Keypoints[1].Value
			if tr < 0.93 then
				table.insert(out, { a = b.Attachment0.CFrame.Position, b = b.Attachment1.CFrame.Position, x0 = b.Attachment0.CFrame.XVector, x1 = b.Attachment1.CFrame.XVector, c0 = b.CurveSize0, c1 = b.CurveSize1, w0 = b.Width0, w1 = b.Width1, tr = tr, le = b.LightEmission, tex = b.Texture })
			end
		end
	end
	return out
end
local function solids(): { any }
	local out = {}
	for _, p in h.workspace:GetDescendants() do
		if string.sub(p.Name, 1, 3) == "Ult" and p.Name ~= "UltLines" and p:IsA("BasePart") and p.Transparency < 0.93 and p.CFrame.Position.Y > -30 then
			table.insert(out, p)
		end
	end
	return out
end
local function flat(a: any, b: any): number
	return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
end

local list = {}
for id, ab in h.Abilities.byId do
	local mineToo = if big then (ab.slot == "R" or ab.slot == "T") and U ~= nil and U.READY[ab.class] == true and (class == nil or ab.class == class) and not marksOnly else ab.slot == "G"
	if mineToo and (#only == 0 or table.find(only, id)) and (not city or string.find(ab.play or "", "^reign_.*_crown$")) then
		table.insert(list, ab)
	end
end
table.sort(list, function(a, b)
	return a.id < b.id
end)
local bad: { [string]: { string } } = { call = {}, land = {}, left = {}, short = {}, block = {}, many = {}, way = {}, stays = {}, error = {}, far = {}, long = {}, alike = {}, early = {} }
local function fault(kind: string, id: string, what: string?)
	table.insert(bad[kind], id .. (if what then " " .. what else ""))
end
local rows, done, most = {}, 0, 0
local U_MOST = U and (if big then U.BIG else U.MOST)[tier] or 0
-- (those that are only on the one who makes them, and say no width: a ring at their feet)
local CLOSE = { shield = true, buff = true, heal = true, taunt = true }
local HANDS = { "fighter", "mage", "assassin", "tanker", "healer", "ranger" }
local CLASS = { fighter = "plain_katana", mage = "mana_staff", assassin = "shadowglass", tanker = "riot_shield", healer = "medic_scepter", ranger = "yew_longbow" }

-- one of them; whose: 1 yours, 9 somebody else's
local function play(ab: any, whose: number)
	h.reset()
	census.clear()
	table.clear(errors)
	host = nil
	local at = V(0, 3, 0)
	mine = whose == 1
	h.casterModel = h.rig(CLASS[ab.class] or "plain_katana", at, 2)
	h.player = { Character = if mine then h.casterModel else nil, UserId = 1 }
	eyes = if mine then V(0, 9, 16) else V(90, 12, 60)
	h.camera.CFrame = h.lookAt(eyes, if mine then V(0, 4, -6) else at)
	local told = { call = {}, land = {}, left = {}, sky = {}, city = {}, after = {} }
	U.told = function(what, _I, p, r)
		table.insert(told[what], { p = p, r = r, t = h.now() })
	end
	local beats, size = Takes.of(ab, whose)
	if big and not ab.radius and not ab.splash and not ab.play and (CLOSE[ab.kind] or ab.kind == "strike" or ab.kind == "projectile" or ab.kind == "construct" or ab.kind == "chain") then
		size = 4
	end
	if ab.play == "decoy" and ab.form ~= "burst" then
		size *= 0.45 -- (it calls them that far; what it does when it breaks is this wide: Plays.decoy)
	end
	local edges = if city then told.city else told.land
	if city then
		size = 0
		for _, b in beats do
			if b.d.fx == "play" and tonumber(b.d.radius) then
				b.d.city = h.Abilities.cityRadius(b.d)
				size = math.max(size, b.d.city)
			end
		end
	end
	local cast = 0.5
	local first = beats[1].d
	-- (what any class can learn is cast by each of them in turn: its form is the caster's)
	local as = if ab.class == "any" then HANDS[done % #HANDS + 1] else ab.class
	local c = { fx = "ability", ability = ab.id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot, casterClass = as, player = whose, rank = 6, at = { 0, 3, 0 }, dir = { 0, 0, -1 }, floor = 0, radius = ab.radius, range = ab.range, to = first.to or { 0, 3, -8 }, targets = {}, healed = {}, cast = cast }
	local t0 = h.now()
	-- (how far any of it was seen from the middle of each landing, and from the caster)
	local seen, ofCaster, peak, blocked, n = {}, 0, 0, 0, 0
	local head = V(0, 4.2, 0)
	local seenAt = 0
	local function look()
		n += 1
		peak = math.max(peak, U.count())
		census.look(ab.id, 1 / 20)
		if big and U.count() > 0 then
			seenAt = h.now()
		end
		if n % 2 == 1 then
			return
		end
		local L = lines()
		for _, l in L do
			ofCaster = math.max(ofCaster, flat(l.a, at), flat(l.b, at))
		end
		for i, m in edges do
			local s = seen[i] or 0
			if s < m.r * 0.97 and h.now() - m.t < (if city then 8 else 1.4) then
				for _, l in L do
					for _, p in { l.a, l.b } do
						local d = flat(p, m.p)
						if d > s and d < m.r * 1.12 + 1 and p.Y < (if city then 9 else 3) then
							s = d
						end
					end
				end
				seen[i] = s
			end
		end
		-- (between you and yourself)
		if mine and #told.land > 0 and h.now() - told.land[#told.land].t > 0.5 then
			local way = head - eyes
			local len = way.Magnitude
			for _, l in L do
				if l.le < 0.5 and l.tr < 0.5 then
					local b0, b3 = l.a, l.b
					local b1, b2 = b0 + l.x0 * l.c0, b3 - l.x1 * l.c1
					for j = 0, 6 do
						local k = j / 6
						local p = b0 * (1 - k) ^ 3 + b1 * (3 * k * (1 - k) ^ 2) + b2 * (3 * k * k * (1 - k)) + b3 * k ^ 3
						local q = (p - eyes):Dot(way) / len
						if q > 1 and q < len - 1.5 and ((p - eyes) - way / len * q).Magnitude < (l.w0 + (l.w1 - l.w0) * k) * 0.3 then
							blocked += 1
							break
						end
					end
				end
			end
			for _, p in solids() do
				if p.Transparency < 0.5 then
					local q = (p.CFrame.Position - eyes):Dot(way) / len
					local near = math.min(p.Size.X, p.Size.Y, p.Size.Z) * 0.5
					if q > 1 and q < len - 1.5 and ((p.CFrame.Position - eyes) - way / len * q).Magnitude < near then
						blocked += 1
					end
				end
			end
		end
	end
	local function till(t: number)
		while h.now() < t - 1e-6 do
			h.advance(math.min(t, h.now() + 1 / 20))
			look()
		end
	end
	SkillFx.cast(c)
	till(t0 + cast)
	local over = t0 + cast
	for _, b in beats do
		till(t0 + cast + b.t)
		if b.d.fx == "ability" then
			SkillFx.play(b.d)
		else
			PlayFx.on(b.d)
		end
		over = math.max(over, h.now() + math.min(14, tonumber(b.d.left) or tonumber(b.d.time) or (if ab.play then 0 else tonumber(ab.duration) or 0)))
	end
	till(over + (tonumber(ab.delay) or 0) + 1)
	-- (what stands there for a while is over when it says so; after the last landing: four and a half seconds)
	-- (one that flies lands when it gets there, which may be while we wait)
	for _ = 1, 4 do
		local last = over
		for _, m in told.land do
			last = math.max(last, m.t)
		end
		if h.now() >= last + 4.5 - 1e-6 then
			break
		end
		till(last + 4.5)
	end
	local id = ab.id .. (if mine then "" else " (another's)")
	most = math.max(most, peak)
	if #errors > 0 then
		fault("error", id, string.sub(errors[1], 1, 220))
	end
	for _, k in { "call", "land", "left" } do
		if #told[k] == 0 then
			fault(k, id)
		end
	end
	if city and (#told.city == 0 or #told.after == 0) then
		fault("land", id, "over the city: " .. #told.city .. " seen landing, " .. #told.after .. " left")
	end
	-- (a crown that gathers first, and says for how long, goes off when it strikes and not before)
	for _, b in beats do
		if b.d.ev and string.find(tostring(b.d.play), "_crown$") and tonumber(b.d.time) and tonumber(b.d.radius) then
			for _, m in told.land do
				if m.t < t0 + cast + b.t + b.d.time - 0.3 then
					fault("early", id, string.format("%.1f s before its blow", t0 + cast + b.t + b.d.time - m.t))
					break
				end
			end
			break
		end
	end
	if peak > U_MOST then
		fault("many", id, tostring(peak))
	end
	if U.count() > 0 or #lines() > 0 or #solids() > 0 then
		fault("stays", id, U.count() .. " counted, " .. #lines() .. " lines, " .. #solids() .. " solids")
	end
	if big then
		-- (from its last landing, or from when what stands there is over)
		local last = over
		for _, m in told.land do
			last = math.max(last, m.t)
		end
		if seenAt - last > 1.8 then
			fault("long", id, string.format("%.1f s after", seenAt - last))
		end
	end
	if blocked > 0 then
		fault("way", id, blocked .. " times")
	end
	for _, r in census.rows() do
		-- (a beam that isn't this file's is somebody else's to answer for: tests/plain_fx_check)
		if r.kind == "ribbon" and r.name ~= "Ult" then
			continue
		end
		fault("block", id, r.kind .. " " .. r.who .. " " .. r.size .. " " .. r.shape)
	end
	-- (its widest landing, as really seen, against how far the move truly goes)
	local far, said = 0, 0
	for i, m in edges do
		far = math.max(far, seen[i] or 0)
		said = math.max(said, m.r)
	end
	local lane = ab.kind == "beam" or (ab.kind == "dash" and not ab.play)
	if lane then
		far = math.max(far, ofCaster)
	end
	if far < size * 0.85 then
		fault("short", id, string.format("%s %s: seen %.0f of %.0f (said %.0f)", ab.kind, if ab.play then ab.play .. " " .. tostring(ab.form) else "", far, size, said))
	end
	table.insert(rows, string.format("%-34s %-10s %-9s %-16s %3d pieces  %5.1f of %5.1f studs  %d landings", id, ab.kind, ab.element or "", if ab.play then ab.play .. " " .. tostring(ab.form) else "-", peak, far, size, #told.land))
	done += 1
end

if not U then
	print("  FAIL  client/UltFx does not load")
	print("ultimates (" .. tier .. "): FAILED")
	process.exit(1)
end
for i, ab in list do
	if (i - 1) % of ~= part - 1 then
		continue
	end
	local ok, err = pcall(play, ab, 1)
	if not ok then
		fault("error", ab.id, tostring(err))
	end
	if i % 12 == 1 then
		ok, err = pcall(play, ab, 9)
		if not ok then
			fault("error", ab.id .. " (another's)", tostring(err))
		end
	end
end
if big then
	-- (whose mark is whose, over every class whether it is ready or not)
	U.Big = U.Big or (function()
		U._kit()
		local kit = U._kit()
		kit.X, kit.H, kit.Fx = Pieces, h.optional("FxHands"), Fx
		return h.optional("BigFx")(kit)
	end)()
	local by, n = {}, 0
	for id, m in U.Big.marks() do
		local ab = h.Abilities.byId[id]
		local key = U.Big.crowd(ab) .. ": " .. m.own .. " " .. m.edge .. " in " .. tostring(ab.element)
		n += 1
		if by[key] then
			fault("alike", id, "and " .. by[key] .. " (" .. key .. ")")
		end
		by[key] = id
		for _, k in { "fig", "road" } do
			if not (if k == "fig" then U.Big.DISC else U.Big.ROAD)[m[k]] then
				fault("alike", id, "has no " .. k .. " " .. tostring(m[k]))
			end
		end
	end
	print("        " .. n .. " big ordinary moves have a mark")
	if marksOnly and say then
		local all = {}
		for id, m in U.Big.marks() do
			local ab = h.Abilities.byId[id]
			table.insert(all, string.format("%-34s %-9s %-10s %-8s %-8s %-9s %-7s %d  %s", U.Big.crowd(ab), ab.element or "", if U.Big.road(ab) then "road" else "figure", m.own, m.fig, m.road, m.edge, m.v, id))
		end
		table.sort(all)
		print(table.concat(all, "\n"))
	end
	if n == 0 then
		fault("alike", "none", "found")
	end
end
if #shaken > 0 or fromUlt > 0 or dimmed > 0 then
	fault("far", "", #shaken .. " shakes reach past 60 studs, " .. fromUlt .. " shake everybody, " .. dimmed .. " dim another's screen")
end
if say then
	for _, r in rows do
		print("        " .. r)
	end
end
local failed = 0
local NAMES = {
	{ "error", "none of them fails" }, { "call", "each is called" }, { "land", "each lands" }, { "early", "no crown goes off before its blow" }, { "left", "each leaves something" }, { "short", "each is drawn as far as it reaches (85%)" },
	{ "block", "none shows a plain block, a lit block or a bare ribbon" }, { "many", "none passes " .. U_MOST .. " pieces (the most: " .. most .. ")" }, { "way", "nothing solid stands between you and yourself" },
	{ "far", "another's shakes nobody past 60 studs and dims nothing" }, { "stays", "nothing is left when it's over" },
}
if big then
	table.insert(NAMES, { "long", "each is over within 1.8 seconds of its landing" })
	table.insert(NAMES, { "alike", "no two of one class have the same mark in the same element" })
end
for _, n in NAMES do
	local t = bad[n[1]]
	if #t == 0 then
		print("  ok    " .. n[2])
	else
		failed += 1
		print("  FAIL  " .. n[2] .. ": " .. #t .. " (" .. table.concat(t, "; ", 1, math.min(#t, 14)) .. ")")
	end
end
print(done .. " played" .. (if #list == 0 and not marksOnly then ", none found" else ""))
if #list == 0 and not marksOnly then
	failed += 1
end
print("ultimates (" .. tier .. (if bare then ", bare" else "") .. (if city then ", city" elseif big then ", big" else "") .. "): " .. (if failed == 0 then "all good" else failed .. " FAILED"))
process.exit(if failed == 0 then 0 else 1)
