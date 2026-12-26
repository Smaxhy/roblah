--[[
	WHAT A FIGHT OF NOTHING BUT BASIC ATTACKS FEELS LIKE, MEASURED (client/HitFeel, MonsterAnim,
	PlayerAnim, CombatFx, Hunter/ComboStrings, client/UI/StringsHud).
		lune run tests/fight_feel_check
	  1. the blade stops in what it hits, the heavier the longer, and never long enough to feel stuck
	  2. a foe is moved the way it was struck (front, back, either side), more by a heavier blow, and
	     stands as it did soon after
	  3. a dodge, a guard or a skill is never more than a tenth of a second away, in any blow of any
	     weapon, and a quick "left, left, Q" is both blows and the move
	  4. over a long string the camera ends where it began, and never swings far off the foe
	  5. the hit is heard on the frame it is seen, and one blow is one hit sound of each kind
	  6. skills end a string or carry it on (ComboStrings.cast)
	  7. the lesson: left, left, right comes up near a foe, goes after two, and stays gone
]]
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local H = require("../tools/vfx/fx_harness")
local V, CF = roblox.Vector3.new, roblox.CFrame
local fails = 0
local function check(ok: any, what: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if detail ~= nil then ": " .. tostring(detail) else ""))
	if not ok then
		fails += 1
	end
end
-- (you, whoever's body it is at the time: the modules keep this one table)
local me = { UserId = 1, Character = nil }
local h = H.new({ tier = "high", noImages = true, livePlayer = me, sounds = true })
local warned = {}
h.onWarn = function(t)
	if not string.find(t, "FxTextures", 1, true) then
		table.insert(warned, t)
	end
end
h.onError = function(e)
	table.insert(warned, tostring(e))
end
local PA, HF, F, W = h.optional("PlayerAnim"), h.optional("HitFeel"), h.optional("CombatFx"), h.optional("WorldSfx")
local feel, grips, S = Loader.require(h.shared.Hunter.WeaponFeel), Loader.require(h.shared.Hunter.WeaponGrips), Loader.require(h.shared.Hunter.ComboStrings)
local Weapons = Loader.require(h.shared.Hunter.Weapons)
PA.useGrips(grips)
PA.useFeel(feel)
PA.useStrings(S)
h.optional("PurposeFx").use({ ComboStrings = S, WeaponGrips = grips })
HF.use({ feel = feel, grips = grips, strings = S })
HF.init({ me = 1, root = h.wrap(h.fxRoot) })
HF.wire(PA)

local BY_WEIGHT = { { "light", "shadowglass" }, { "medium", "plain_katana" }, { "heavy", "reaper_crescent" }, { "crushing", "forge_warhammer" } }

print("1. the blade stops")
do
	local lines, last, okAll = {}, 0, true
	local stops = {}
	local wasStop = F.hitstop
	F.hitstop = function(s, m)
		table.insert(stops, s)
		return wasStop(s, m)
	end
	for _, w in BY_WEIGHT do
		h.reset()
		local model = h.rig(w[2], V(0, 3, 0), 2)
		h.player, me.Character = me, model
		local t = PA.attach(model)
		t.sim = { fwd = 0, side = 0, vy = 0, yaw = 0, grounded = true }
		local got = {}
		for _, b in { 1, "LLH", "HH" } :: { any } do
			table.clear(stops)
			local node = if type(b) == "string" then b else nil
			local mv = node and S.at(Weapons.byId[w[2]].family, node, 1, w[2])
			PA.swing(model, { node = node, combo = if node then nil else b, element = "none" })
			local clip = t.swing.clip
			local stop = h.now() + clip.hit
			while h.now() < stop do
				h.advance(h.now() + 1 / 60)
				PA.step(1 / 60)
			end
			HF.landed({ node = node, move = mv and mv.id, closing = true, at = { 0, 3, -4 }, dir = { 0, 0, -1 }, targets = { { 0, 3, -6 } }, ids = { 0 }, marks = { "" }, combo = if node then nil else b, hit = true, element = "none", power = 1, player = 1 })
			-- (the pose itself stands still for that long)
			local at = PA.clock() - t.swing.at
			local held = 0
			for _ = 1, 20 do
				h.advance(h.now() + 1 / 60)
				PA.step(1 / 60)
				if PA.clock() - t.swing.at <= at + 1e-4 then
					held += 1
				else
					break
				end
			end
			table.insert(got, held)
			okAll = okAll and held >= 1 and held <= 11 and #stops == 1
			for _ = 1, 90 do
				h.advance(h.now() + 1 / 60)
				PA.step(1 / 60)
			end
		end
		table.insert(lines, string.format("%s %d / %d / %d", w[1], got[1], got[2], got[3]))
		okAll = okAll and got[1] >= last and got[2] > got[1] and got[3] >= got[2] - 1
		last = got[1]
		PA.release(model)
	end
	F.hitstop = wasStop
	check(okAll, "frames at 60 a second the weapon stands still: light blow / launcher / guard breaker", table.concat(lines, ", "))
end

print("2. foes are moved the way they are struck")
do
	-- (its own small world: the monsters' real rigs)
	local I = roblox.Instance
	local before = Loader.globals
	local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
	local Rand = {}
	Rand.__index = Rand
	function Rand.new(seed)
		return setmetatable({ s = (seed or 1) % 2147483647 + 1 }, Rand)
	end
	function Rand:NextNumber(a, b)
		self.s = (self.s * 48271) % 2147483647
		return (a or 0) + self.s / 2147483647 * ((b or 1) - (a or 0))
	end
	function Rand:NextInteger(a, b)
		return a + math.floor(self:NextNumber() * (b - a + 1))
	end
	Loader.globals = {
		Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Random = Rand,
		ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
		os = { clock = h.now, time = os.time, date = os.date },
		warn = function() end, task = { spawn = function() end, delay = function() end, wait = function()
			return 0
		end },
		game = { GetService = function(_, name)
			if name == "ReplicatedStorage" then
				return { WaitForChild = function()
					return shared
				end, FindFirstChild = function() end }
			elseif name == "Players" then
				return { GetPlayers = function()
					return {}
				end }
			elseif name == "RunService" then
				return { RenderStepped = { Connect = function() end } }
			end
			return {}
		end },
	}
	local Monsters = Loader.require(Loader.preload(Loader.node("src/server", "Server", nil)).HunterLive.Monsters)
	local Anim = Loader.require(Loader.preload(Loader.node("src/client", "Client", nil)).MonsterAnim)
	local seen, bad, n = {}, {}, 0
	local sent = {}
	local bends, small, flat, throws = {}, {}, {}, 0
	local DIRS = { { "front", V(0, 0, 1) }, { "back", V(0, 0, -1) }, { "left", V(1, 0, 0) }, { "right", V(-1, 0, 0) } }
	for _, id in Monsters.ORDER do
		local d = Monsters.DEFS[id]
		if seen[d.gait] then
			continue
		end
		seen[d.gait] = true
		n += 1
		local model = Monsters.build(id)
		local r = Anim.rig(model)
		r.phase, r.seed = 1, 7
		Anim.tracked[model] = r
		local root = model.PrimaryPart
		local function run(seconds: number, f: any?)
			for _ = 1, math.floor(seconds * 60 + 0.5) do
				h.advance(h.now() + 1 / 60)
				Anim.animate(r, 1 / 60, h.past + h.now()) -- (h.now starts over at a reset, the clock doesn't)
				if f then
					f()
				end
			end
		end
		-- (where the body hanging from the root is, and which way its top points)
		local function body(): (any, any)
			local jt = r.top[1]
			return jt.Transform.Position, jt.Transform.UpVector
		end
		run(1)
		-- (a string's blow bends it: two to three times the small push, straight again in half a second)
		do
			local tips = {}
			for _, bend in { false, true } do
				run(1.2)
				local _, u0 = body()
				local most = 0
				Anim.struck(model, V(0, 0, -1), 0.9, nil, { quiet = true, bend = bend })
				run(0.16, function()
					local _, u = body()
					most = math.max(most, math.deg(math.acos(math.clamp(u:Dot(u0), -1, 1))))
				end)
				run(0.5)
				local _, u = body()
				if math.deg(math.acos(math.clamp(u:Dot(u0), -1, 1))) > 9 then
					table.insert(bad, d.gait .. " stays bent")
				end
				table.insert(tips, most)
			end
			table.insert(bends, tips[2])
			table.insert(small, tips[1])
			if tips[2] < tips[1] then
				table.insert(bad, d.gait .. " bends less")
			end
			-- (thrown: down on the floor within half a second, up again at the end, never jumping between two frames)
			for _, how in { "back", "spin", "flat", "fold", "drive", "wall", "stumble" } do
				run(1)
				local _, u0 = body()
				local p1 = body()
				local worst, lay = 0, 0
				Anim.struck(model, V(0, 0, -1), 2, nil, { quiet = true, how = if how == "wall" or how == "stumble" then nil else how, last = true })
				throws += 1
				model:SetAttribute("Flung", string.format("%d|0|-1|1.05|%s", throws, if how == "wall" or how == "stumble" then how else "fly"))
				run(1.05, function()
					local p, u = body()
					worst = math.max(worst, (p - p1).Magnitude / math.max(1, r.size))
					p1 = p
					lay = math.max(lay, math.deg(math.acos(math.clamp(u:Dot(u0), -1, 1))))
				end)
				run(0.4)
				local _, u = body()
				local left = math.deg(math.acos(math.clamp(u:Dot(u0), -1, 1)))
				if lay < (if how == "wall" then 8 elseif how == "drive" or how == "stumble" then 20 elseif how == "fold" then 40 else 50) or worst > 1.6 or left > 12 then
					table.insert(flat, string.format("%s %s: %.0f deg, %.1f studs in a frame, %.0f left", d.gait, how, lay, worst, left))
				end
			end
		end
		for _, dir in DIRS do
			local far = {}
			for _, weight in { 0.6, 1.2, 2.4 } do
				run(1.2)
				local p0, u0 = body()
				local most, tip = 0, 0
				Anim.struck(model, root.CFrame:VectorToWorldSpace(dir[2]), weight, nil, { quiet = true })
				Anim.hold(model, 0.03 + weight * 0.04)
				run(0.5, function()
					local p, u = body()
					most = math.max(most, (p - p0):Dot(dir[2]))
					tip = math.max(tip, (u - u0):Dot(dir[2]))
				end)
				table.insert(far, most)
				if tip < 0.03 then
					table.insert(bad, string.format("%s (%s) %s tips %.2f", id, d.gait, dir[1], tip))
				end
			end
			-- (a foe that breathes and bobs has its own sway: a twentieth of a stud of it is let go)
			if not (far[1] > 0.12 and far[2] > far[1] - 0.05 and far[3] > far[2] and far[3] > far[1] * 1.3) then
				table.insert(bad, string.format("%s (%s) %s %.2f %.2f %.2f", id, d.gait, dir[1], far[1], far[2], far[3]))
			end
		end
		-- (and dead: a hard blow sends the body off, a light one doesn't)
		for _, hard in { true, false } do
			local m2 = Monsters.build(id)
			local r2 = Anim.rig(m2)
			r2.phase, r2.seed = 1, 7
			Anim.tracked[m2] = r2
			local function go(seconds: number)
				for _ = 1, math.floor(seconds * 60 + 0.5) do
					h.advance(h.now() + 1 / 60)
					Anim.animate(r2, 1 / 60, h.past + h.now())
				end
			end
			go(0.5)
			h.advance(h.now() + 1) -- (so many bodies in the air at once and no more)
			m2:FindFirstChildOfClass("Humanoid").Health = 0
			Anim.struck(m2, m2.PrimaryPart.CFrame:VectorToWorldSpace(V(0, 0, 1)), if hard then 2 else 0.8, nil, { quiet = true, kill = true, how = if hard then "back" else nil, last = hard })
			go(0.5)
			local jt = r2.top[1]
			local away = (jt.C0 * jt.Transform * jt.C1:Inverse() * (jt.C0 * jt.C1:Inverse()):Inverse()).Position
			local z = away.Z
			if r2.size <= 2.4 and ((hard and z < 4) or (not hard and math.abs(z) > 5)) then
				table.insert(sent, string.format("%s %s %.1f", d.gait, if hard then "hard" else "light", z))
			end
			Anim.tracked[m2] = nil
		end
		Anim.tracked[model] = nil
	end
	Loader.globals = before
	table.sort(bends)
	table.sort(small)
	local mid = math.ceil(#bends / 2)
	check(bends[1] >= 14 and bends[#bends] <= 70 and bends[mid] > small[mid] * 1.3, "a string's blow bends every one of them", string.format("%.0f to %.0f deg, half of them over %.0f; the same button over and over: %.0f to %.0f, half over %.0f", bends[1], bends[#bends], bends[mid], small[1], small[#small], small[mid]))
	check(#sent == 0, "killed by the last blow of a string it flies the way it was struck, by a quick one it drops where it stood", if #sent > 0 then table.concat(sent, "; ") else nil)
	check(#flat == 0, throws .. " throws, seven ways each: off its feet, and up again", if #flat > 0 then #flat .. " wrong: " .. table.concat(flat, "; ", 1, math.min(#flat, 12)) else nil)
	check(#bad == 0, string.format("%d ways of walking, struck from four sides at three weights: pushed and tipped along the blow, further the heavier", n), if #bad > 0 then #bad .. " wrong, " .. table.concat(bad, "; ", 1, math.min(#bad, 8)) else nil)
end

print("2b. a move moves what it lands on")
do
	local A = Loader.require(h.shared.Hunter.Abilities)
	HF.use({ mods = { Abilities = A } })
	h.reset()
	local MA = h.optional("MonsterAnim")
	local model = h.rig("plain_katana", V(0, 3, 0), 2)
	h.player, me.Character = me, model
	local foe = h.rig("plain_katana", V(0, 3, -8), 2)
	local rec: any = { root = foe:FindFirstChild("HumanoidRootPart") }
	MA.tracked[foe] = rec
	local struck, held, stops, was, hold, stop = {}, 0, 0, MA.struck, MA.hold, F.hitstop
	MA.struck = function(_, dir, force)
		table.insert(struck, { dir, force })
		rec.struckAt = h.past + h.now()
		return true
	end
	MA.hold = function()
		held += 1
	end
	F.hitstop = function(s, m)
		stops += 1
	end
	local function cast(id: string, slot: string, z: number)
		HF.move({ ability = id, slot = slot, player = 1, at = { 0, 3, 0 }, to = { 0, 3, z } })
	end
	h.advance(h.now() + 1)
	MA.onHurt(foe, rec, 0.1)
	check(#struck == 0, "a foe hurt by nothing of yours isn't yours to throw")
	cast("cleave", "Q", -8)
	MA.onHurt(foe, rec, 0.1)
	MA.onHurt(foe, rec, 0.1)
	check(#struck == 1 and struck[1][1].Z < -0.9 and stops == 1, "a move throws it away from you, once, and both stand on the blow", #struck .. " " .. stops)
	h.advance(h.now() + 6)
	local pull = nil
	for _, ab in A.list do
		if ab.pull and ab.mult > 0 and ab.kind ~= "projectile" and not ab.play then
			pull = ab
			break
		end
	end
	if pull then
		cast(pull.id, "R", -8)
		MA.onHurt(foe, rec, 0.1)
		check(#struck == 2 and struck[2][1].Z > 0.9 and struck[2][2] > struck[1][2], "a pull tips it toward you, and a bigger move throws harder", pull.id)
	end
	h.advance(h.now() + 12)
	MA.onHurt(foe, rec, 0.1)
	check(#struck == (if pull then 2 else 1), "and it is over when the move is")
	MA.struck, MA.hold, F.hitstop = was, hold, stop
	MA.tracked[foe] = nil
	local _ = held
end

print("3. a way out")
do
	local worst, name, quickest, qname = 0, "", 0, ""
	local Moves = h.optional("WeaponMoves")
	h.reset()
	for _, id in { "shadowglass", "plain_katana", "dragonkin_fang", "hunter_spear", "riot_shield", "forge_warhammer", "brawler_wraps", "yew_longbow", "mana_staff", "focus_orb", "medic_scepter", "hunting_whip", "reaper_crescent" } do
		local model = h.rig(id, V(0, 3, 0), 2)
		local t = PA.attach(model)
		local fam = Weapons.byId[id].family
		for _, b in { 1, 2, 3, 4, "H", "LH", "LLH", "LLLH", "HH", "D", "C", "CL", "CH" } :: { any } do
			PA.swing(model, { node = if type(b) == "string" and b ~= "H" then b else nil, combo = if type(b) == "number" then b else nil, heavy = b == "H", element = "none" })
			local clip, sw = t.swing.clip, t.swing
			-- (how long before it lands you can no longer leave it)
			local commit = 0
			for ms = 0, math.floor(clip.hit * 1000), 5 do
				sw.at = PA.clock() - ms / 1000
				local where, left = PA.phase(model)
				if where == "strike" then
					commit = left
					break
				end
			end
			sw.at = PA.clock()
			if commit > worst then
				worst, name = commit, fam .. " " .. tostring(b)
			end
			if type(b) == "number" and b < 4 then
				local _, left, quick = PA.phase(model)
				check(quick == true or left == 0, fam .. " " .. b .. " is known as a quick blow", nil)
				if clip.hit > quickest then
					quickest, qname = clip.hit, fam .. " " .. b
				end
			end
		end
		PA.release(model)
	end
	local _ = Moves
	print(string.format("        the slowest light blow lands after %.2f s (%s)", quickest, qname))
	check(worst <= 0.125, "once a blow is coming it lands before you are away: the longest that keeps you", string.format("%.3f s (%s)", worst, name))
end

print("4. the camera")
do
	local cam = h.camera or (h.globals and h.globals.workspace and h.globals.workspace.CurrentCamera)
	local lines, okAll = {}, true
	for _, w in BY_WEIGHT do
		local row = feel.of(Weapons.byId[w[2]].family)
		local home = CF.lookAt(V(0, 8, 14), V(0, 3, -6))
		local far, sum, n, spare = 0, 0, 0, nil
		local hits = 0
		local function step()
			cam.CFrame = home
			cam.FieldOfView = 70
			F._camStep(1 / 60)
			local a = math.deg(math.asin(math.min(1, cam.CFrame.LookVector:Cross(home.LookVector).Magnitude)))
			return a
		end
		-- (24 blows, one string after another, the fourth and the heavy ones as they are drawn)
		local seq = { 1, 2, "LLH", 1, 2, 3, 4, "HH" }
		for i = 1, 24 do
			local b = seq[(i - 1) % #seq + 1]
			local heavyish = type(b) == "string"
			local mv = if heavyish then S.at(Weapons.byId[w[2]].family, b, 1, w[2]) else nil
			hits += 1
			local model = h.rig(w[2], V(0, 3, 0), 2)
			h.player, me.Character = me, model
			HF.landed({ node = if heavyish then b else nil, move = mv and mv.id, closing = true, at = { 0, 3, -4 }, dir = { 0, 0, -1 }, targets = { { 0, 3, -6 } }, ids = { 0 }, marks = { if i % 6 == 0 then "crit" else "" }, combo = if heavyish then nil else b, hit = true, element = "none", power = 1, player = 1 }, true)
			model:Destroy()
			local wait = if mv then mv.wait else S.at(Weapons.byId[w[2]].family, "L", 1, w[2]).wait
			for _ = 1, math.floor(wait * 60) do
				local a = step()
				far, sum, n = math.max(far, a), sum + a, n + 1
			end
			h.advance(h.now() + wait)
		end
		for _ = 1, 90 do
			spare = step()
		end
		table.insert(lines, string.format("%s %.1f at most, %.2f on average", w[1], far, sum / n))
		okAll = okAll and far < 4 and sum / n < 1 and (spare or 0) < 0.02 and row ~= nil
	end
	check(okAll, "degrees off its line over 24 blows, and back on it after", table.concat(lines, "; "))
	-- (what stands out does so because the rest doesn't: an ordinary blow only knocks the view)
	local was, n = F.punch, 0
	F.punch = function()
		n += 1
	end
	local function one(d: any): number
		n = 0
		local model = h.rig("plain_katana", V(0, 3, 0), 2)
		h.player, me.Character = me, model
		local full = { closing = true, at = { 0, 3, -4 }, dir = { 0, 0, -1 }, targets = { { 0, 3, -6 } }, ids = { 0 }, marks = { "" }, hit = true, element = "none", power = 1, player = 1 }
		for k, v in d do
			full[k] = v
		end
		HF.landed(full, true)
		model:Destroy()
		return n
	end
	local plain, crit, last = one({ combo = 1 }) + one({ combo = 2 }), one({ combo = 1, marks = { "crit" } }), one({ combo = 4 })
	F.punch = was
	check(plain == 0 and crit == 1 and last == 1, "the view closes in for a crit and for the last of a string, never for an ordinary blow", plain .. " " .. crit .. " " .. last)
end

print("5. the sound")
do
	local heard = {}
	local was = W.play
	W.play = function(name, pos, o)
		table.insert(heard, { name = name, delay = (o and o.delay) or 0, at = h.now() })
		return true
	end
	local bad = {}
	for _, w in { "shadowglass", "plain_katana", "reaper_crescent", "forge_warhammer", "yew_longbow", "mana_staff" } do
		for _, element in { "none", "fire" } do
			h.reset()
			local model = h.rig(w, V(0, 3, 0), 2)
			h.player, me.Character = me, model
			local struckAt = nil
			local B = h.optional("BlowFx")
			local wasS = B.struck
			B.struck = function(...)
				struckAt = struckAt or h.now()
				return wasS(...)
			end
			table.clear(heard)
			HF.landed({ at = { 0, 3, -4 }, dir = { 0, 0, -1 }, targets = { { 0, 3, -30 } }, ids = { 0 }, marks = { "" }, combo = 1, hit = true, element = element, power = 1, player = 1 })
			for _ = 1, 40 do
				h.advance(h.now() + 1 / 60)
			end
			B.struck = wasS
			local bodies = 0
			for _, s in heard do
				if string.find(s.name, ".hit", 1, true) then
					bodies += 1
					if math.abs(s.at + s.delay - (struckAt or -9)) > 1 / 60 then
						table.insert(bad, string.format("%s: %s %.3f s off", w, s.name, s.at + s.delay - (struckAt or -9)))
					end
				end
			end
			if bodies ~= 1 then
				table.insert(bad, string.format("%s %s: %d hit sounds", w, element, bodies))
			end
			model:Destroy()
		end
	end
	W.play = was
	check(#bad == 0, "every hit is heard as it is seen, once", if #bad > 0 then table.concat(bad, "; ") else nil)
	-- (and what a monster's blow sounds like: nothing in client/HunterLive holds it back)
	local src = require("@lune/fs").readFile("src/client/HunterLive.luau")
	local a = string.find(src, 'elseif kind == "hit" then', 1, true) or 1
	local b = string.find(src, 'elseif kind == "kill" then', a, true) or a
	check(not string.find(string.sub(src, a, b), "delay = ", 1, true) or string.find(string.sub(src, a, b), "task.delay", 1, true) ~= nil and not string.find(string.sub(src, a, b), "{ rank = d.rank, delay", 1, true), "a blow you take sounds the moment it lands")
end

print("6. skills in a string")
do
	local function string2(path: string, landed: boolean?): any
		local st = S.new()
		local now = 10
		for i = 1, #path do
			local m = S.next(st, "katana", string.sub(path, i, i), now, 1, nil, {})
			if landed ~= false then
				S.landed(st, m, now + m.hit, true, false)
			end
			now = st.ready + 0.05
		end
		return st, now
	end
	local st, now = string2("LL")
	local link = S.cast(st, "skillQ", { kind = "aoe", cast = 0 }, now)
	check(link.how == "end" and link.n == 2 and link.edge == S.WORTH.link[2] and link.flow == 1, "left, left, then a blast: the string's ending")
	check(S.next(st, "katana", "L", now + 0.3, 1, nil, {}).path == "L", "and the next press starts a new one")
	st, now = string2("LL")
	link = S.cast(st, "skillE", { kind = "dash", cast = 0 }, now)
	check(link.how == "carry" and link.edge == 0 and S.next(st, "katana", "H", now + 0.4, 1, nil, {}).path == "LLH", "left, left, a dash, then right is still the launcher")
	st, now = string2("LL")
	check(S.cast(st, "skillE", { kind = "aoe", string = "carry" }, now).how == "carry", "a move may say which it is")
	st, now = string2("L")
	check(S.cast(st, "skillQ", { kind = "aoe" }, now).how == nil, "one blow is not a string")
	st, now = string2("LL", false)
	check(S.cast(st, "skillQ", { kind = "aoe" }, now).how == nil and S.linkOf(st, { kind = "aoe" }, now).edge == 0, "nor are two that hit nothing")
	check(S.cast(nil, "skillQ", { kind = "aoe" }, 5).n == 0 and S.cast(S.new(), "skillQ", { kind = "aoe" }, 5).how == nil, "and with no string at all it is a plain cast")
	st, now = string2("LLH")
	check(S.cast(st, "skillR", { kind = "beam" }, now).how == "end", "out of an ender that landed, too")
	local top = 0
	for i = 1, 12 do
		st.path, st.close, st.struck = "LL", 100, true
		top = math.max(top, S.cast(st, "skill" .. (({ "Q", "E", "R" })[i % 3 + 1]), { kind = "aoe" }, 20 + i).flow)
	end
	check(top == S.FLOW.most, "Flow has the same ceiling")
end

print("7. the lesson")
do
	local okH, Hud = pcall(Loader.require, h.client.UI.StringsHud)
	if not okH then
		check(false, "it loads", Hud)
	else
		local gui = h.wrap(roblox.Instance.new("Folder"))
		local learned, saved = false, 0
		local function begin()
			Hud.start({ gui = gui, hud = function() end, input = function()
				return "keys"
			end, known = function()
				return learned
			end, learn = function()
				learned = true
				saved += 1
			end })
		end
		begin()
		Hud.use(S)
		local function shown(): any
			local root = gui:FindFirstChild("Strings")
			local l = root and root:FindFirstChild("Lesson")
			return if l and l.Visible then l else nil
		end
		local function wait(s: number, near: boolean)
			for _ = 1, math.ceil(s / 0.1) do
				h.advance(h.now() + 0.1)
				Hud.step(near)
			end
		end
		-- (how many of the three are lit: a done one is its full colour)
		local function lit(): number
			local n = 0
			for i = 1, 3 do
				local c = (shown() :: any):FindFirstChild("Step" .. i)
				if c.Sign:GetAttribute("State") == "done" then
					n += 1
				end
			end
			return n
		end
		wait(1, false)
		check(shown() == nil, "nothing is shown with no foe about")
		wait(0.3, true)
		check(shown() ~= nil and lit() == 0, "near a foe the three buttons come up")
		local function play(path: string, gap: number)
			for i = 1, #path do
				Hud.blow(string.sub(path, 1, i), "katana", {}, 1.2, 0.25)
				wait(gap, true)
			end
		end
		Hud.blow("L", "katana", {}, 1.2, 0.25)
		Hud.step(true)
		local one = lit()
		wait(0.4, true)
		Hud.blow("LL", "katana", {}, 1.2, 0.25)
		check(one == 1 and lit() == 2, "each lights as it is pressed", one .. " " .. lit())
		wait(3, true)
		check(lit() == 0, "a string left unfinished starts again")
		play("LLH", 0.4)
		wait(1.5, true)
		check(shown() ~= nil and saved == 0, "after once it is still there")
		play("LLLH", 0.4)
		check(saved == 0, "another string isn't it")
		play("LLH", 0.4)
		check(saved == 1, "after twice it is learned, and saved once")
		wait(1.5, true)
		check(shown() == nil, "and gone")
		begin()
		wait(1, true)
		check(shown() == nil, "the next life doesn't see it")
		-- (the owner, Dec 24: "the combo keybind is stuck on thr screen")
		learned, saved = false, 0
		begin()
		wait(8, true)
		check(shown() ~= nil, "someone who never plays it still sees it for a while")
		wait(10, true)
		check(shown() == nil and saved == 1, "then it goes for good by itself", saved)
		learned = false
		begin()
		wait(1, true)
		Hud.blow("L", "katana", { H = { does = "launch" } }, 9, 0.25)
		local was = shown() ~= nil
		for _ = 1, 30 do
			h.advance(h.now() + 0.1) -- (the fight is over: nobody calls step)
		end
		local side = gui:FindFirstChild("Strings"):FindFirstChild("Side")
		check(was and shown() == nil and not side.Visible, "when the fight stops, nothing of it is left on the screen")
	end
end

check(#warned == 0, "no errors", if warned[1] then string.sub(warned[1], 1, 300) else nil)
print(string.format("\nfight_feel_check: %d failed", fails))
if fails > 0 then
	require("@lune/process").exit(1)
end
