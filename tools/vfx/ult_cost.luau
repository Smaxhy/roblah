--[[
	WHAT A MOVE COSTS THE DEVICE: every ultimate of a class (or the named moves) cast once as the server says it, and
	for each: the most parts, beams, lights and glowing emitters out in one frame, how many things were made, how many
	properties were set a frame (on the average, and in the worst one), the particles thrown in the worst second, and
	how long after the key it lands.
		lune run tools/vfx/ult_cost BEATS.json [class=mage] [high|base|low] [slots=G] [id ...]
	BEATS.json: lune run tests/move_play_check beats FILE
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local V = roblox.Vector3.new
local file, tier, class, slots, only = nil, "base", "mage", "G", {}
for _, a in process.args do
	if string.find(a, "%.json$") then
		file = a
	elseif a == "high" or a == "base" or a == "low" then
		tier = a
	elseif string.sub(a, 1, 6) == "class=" then
		class = string.sub(a, 7)
	elseif string.sub(a, 1, 6) == "slots=" then
		slots = string.sub(a, 7)
	elseif a ~= "--" then
		table.insert(only, a)
	end
end
assert(file, "which beats?")
local H = require("./fx_harness")
local Takes = require("./ult_takes")(file)
local h = H.new({ tier = tier, step = 1 / 30, random = true })
local PlayFx, U = h.optional("PlayFx"), h.optional("UltFx")
local ARM = { fighter = "plain_katana", mage = "mana_staff", assassin = "shadowglass", tanker = "riot_shield", healer = "medic_scepter", ranger = "yew_longbow" }
local errors = {}
h.onError = function(e)
	table.insert(errors, tostring(e))
end
local made, thrown = 0, {}
-- WHY=1: who sets the most in the worst frame (file and function)
local WHY = process.env.WHY == "1"
local who: { [string]: number } = {}
h.onSet = function(_, k)
	if k == "new" then
		made += 1
	end
	if WHY then
		local names, last = {}, ""
		for i = 3, 40 do
			local src, line, name = debug.info(i, "sln")
			if not src then
				break
			end
			if not string.find(src, "fx_harness", 1, true) and not string.find(src, "ult_cost", 1, true) then
				local f = (string.match(src, "([%w_]+)%.luau") or string.match(src, "([%w_]+)%W*$") or src) .. ":" .. tostring(line)
				if f ~= last then
					table.insert(names, f)
					last = f
				end
			end
		end
		-- (the first drawer it came from, and the look that asked for it: NEAR=1 says every step between)
		local look = ""
		for _, n in names do
			if string.find(n, "^PlayFxM") or string.find(n, "^PlayFxB") or string.find(n, "^Grave") or string.find(n, "^Form") or string.find(n, "^UltFx") or string.find(n, "^ReignFx") or string.find(n, "^FxHands") then
				look ..= " < " .. n
			end
		end
		local key = if process.env.NEAR == "1" or look == "" then table.concat(names, " < ", 1, math.min(7, #names)) else (string.gsub(names[1], ":.*", "")) .. look
		who[key] = (who[key] or 0) + 1
	end
end
local worstWho: { [string]: number } = {}
h.onEmit = function(_, n)
	table.insert(thrown, { t = h.now(), n = n or 1 })
end
local list = {}
for id, ab in h.Abilities.byId do
	if (#only > 0 and table.find(only, id)) or (#only == 0 and string.find(slots, ab.slot, 1, true) and (class == "all" or ab.class == class)) then
		table.insert(list, ab)
	end
end
table.sort(list, function(a, b)
	return a.id < b.id
end)
print(string.format("%-32s %-18s | parts beams lights burn | made  | writes/f  worst | flecks/s | cast  lands", "move (" .. tier .. ")", "play"))
for _, ab in list do
	h.reset()
	table.clear(errors)
	local at = V(0, 3, 0)
	h.casterModel = h.rig(ARM[ab.class] or "mana_staff", at, 2)
	h.player = { Character = h.casterModel, UserId = 1 }
	h.camera.CFrame = h.lookAt(V(0, 9, 16), V(0, 4, -6))
	local beats = Takes.of(ab, 1)
	local cast = math.max(tonumber(ab.cast) or 0, 0.05)
	local first
	U.told = function(what)
		if what == "land" and not first then
			first = h.now()
		end
	end
	made, thrown, who, worstWho = 0, {}, {}, {}
	local top = { parts = 0, beams = 0, lights = 0, burn = 0 }
	local sum, frames, worst, worstAt = 0, 0, 0, 0
	local function till(t: number)
		while h.now() < t - 1e-6 do
			local w0 = H.writes.n
			h.advance(math.min(t, h.now() + 1 / 30))
			local w = H.writes.n - w0
			sum, frames = sum + w, frames + 1
			if w > worst then
				worst, worstAt = w, h.now()
				worstWho = who
			end
			who = {}
			local n = { parts = 0, beams = 0, lights = 0, burn = 0 }
			for _, d in h.workspace:GetDescendants() do
				if d:IsA("BasePart") then
					if d.Transparency < 0.98 and d.CFrame.Position.Y > -40 then
						n.parts += 1
					end
				elseif d.ClassName == "Beam" then
					n.beams += if d.Enabled and d.Transparency.Keypoints[1].Value + d.Transparency.Keypoints[#d.Transparency.Keypoints].Value < 1.97 then 1 else 0
				elseif d.ClassName == "PointLight" or d.ClassName == "SpotLight" then
					n.lights += if d.Enabled and d.Brightness > 0.02 then 1 else 0
				elseif d.ClassName == "ParticleEmitter" then
					n.burn += if d.Enabled and d.Rate > 0 then 1 else 0
				end
			end
			for k, v in n do
				top[k] = math.max(top[k], v)
			end
		end
	end
	local w0 = H.writes.n
	if (ab.cast or 0) > 0 then
		h.SkillFx.cast({ fx = "abilityCast", ability = ab.id, element = ab.element, tier = ab.tier, slot = ab.slot, casterClass = ab.class, player = 1, at = { 0, 3, 0 }, cast = cast, floor = 0 })
	end
	till(cast)
	local over = cast
	for _, b in beats do
		till(cast + b.t)
		local w1 = H.writes.n
		if b.d.fx == "ability" then
			h.SkillFx.play(b.d)
		else
			PlayFx.on(b.d)
		end
		local w = H.writes.n - w1
		sum += w
		if w > worst then
			worst, worstAt = w, h.now()
			worstWho = who
		end
		who = {}
		over = h.now() + math.min(12, tonumber(b.d.left) or tonumber(b.d.time) or tonumber(ab.duration) or 0)
	end
	till(over + 4)
	local flecks = 0
	for i, e in thrown do
		local n = 0
		for j = i, #thrown do
			if thrown[j].t - e.t > 1 then
				break
			end
			n += thrown[j].n
		end
		flecks = math.max(flecks, n)
	end
	print(string.format("%-32s %-18s | %5d %5d %6d %4d | %5d | %8d %6d @%.2f | %6d | %.2f %5.2f%s", ab.id, if ab.play then ab.play .. "/" .. tostring(ab.form) else ab.shape .. (if ab.delay then " d" .. ab.delay else ""), top.parts, top.beams, top.lights, top.burn, made, sum / math.max(1, frames), worst, worstAt, flecks, ab.cast or 0, first or -1, if #errors > 0 then "  ERR " .. errors[1] else ""))
	if WHY then
		local rows = {}
		for k, n in worstWho do
			table.insert(rows, { k, n })
		end
		table.sort(rows, function(a, b)
			return a[2] > b[2]
		end)
		for i = 1, math.min(tonumber(process.env.ROWS) or 14, #rows) do
			print(string.format("      %6d  %s", rows[i][2], rows[i][1]))
		end
	end
end
