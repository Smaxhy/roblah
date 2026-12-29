--[[
	ONE MOVE, CAST AS THE GAME CASTS IT, on tools/vfx/fx_harness: its wind-up on the client, then the
	messages the server really sends for it (its own, or its play's beats from
	`lune run tests/move_play_check beats FILE`).
		local Cast = require("./cast_move")
		local C = Cast.new(h, FILE)
		C.list                                   every move, by id
		local m = C.begin(ab, { bare = true })   the caster, three foes in front, the wind-up started
		                                         (bare: the caster's body isn't in the world: far off,
		                                         or not streamed in)
		m.cast                                   when the server answers
		m.run(t, each?)                          on to t seconds after that; each(t) after every step
		m.errors                                 what failed
]]
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local V = roblox.Vector3.new
local Cast = {}
local WEAPON = { fighter = "plain_katana", mage = "mana_staff", assassin = "shadowglass", tanker = "riot_shield", healer = "medic_scepter", ranger = "yew_longbow" }
Cast.WEAPON = WEAPON
local function P(v)
	return { v.X, v.Y, v.Z }
end
-- (the server's rig stood at 3000, 3000: this one stands round 0)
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
function Cast.new(h: any, file: string)
	local C: any = { list = {} }
	local A, PlayFx = h.Abilities, h.optional("PlayFx")
	local takes = {}
	for _, t in serde.decode("json", fs.readFile(file)) do
		takes[t.play .. " " .. t.form] = t
	end
	for _, ab in A.list do
		table.insert(C.list, ab)
	end
	table.sort(C.list, function(x, y)
		return x.id < y.id
	end)
	function C.classOf(ab: any): string
		local class = ab.class or (type(ab.classes) == "table" and ab.classes[1]) or "fighter"
		return if WEAPON[class] then class else "fighter"
	end
	-- another Hunter's cast beside yours, dx studs aside: call what it returns with the time since your own
	-- cast (m.run's each), it hands on their beats as client/HunterLive does
	function C.theirs(ab: any, player: number, dx: number): (number) -> ()
		local take, class = takes[tostring(ab.play) .. " " .. tostring(ab.form)], C.classOf(ab)
		local todo: { { any } } = {}
		local function aside(v: any)
			if type(v) == "table" and type(v[1]) == "number" and type(v[3]) == "number" and v[1] > 2000 then
				return { v[1] - 3000 + dx, v[2] - 1, v[3] - 2994 }
			elseif type(v) == "table" then
				local out = {}
				for i, x in v do
					out[i] = aside(x)
				end
				return out
			end
			return v
		end
		local was, now = nil, 0
		for _, b in if take then take.beats else {} do
			now += if was then math.min(b.t - was, 1.2) else 0
			was = b.t
			local d = aside(b.d)
			d.ability, d.element, d.tier, d.slot, d.casterClass, d.class, d.shape, d.player = ab.id, ab.element, ab.tier, ab.slot, class, class, ab.shape, player
			table.insert(todo, { now, d })
		end
		local k = 1
		return function(t: number)
			while todo[k] and todo[k][1] <= t do
				local d = todo[k][2]
				h.CombatFx.asTheirs(if d.fx == "ability" then h.SkillFx.play elseif d.fx == "reign" then h.optional("ReignFx").on else PlayFx.on, d)
				k += 1
			end
		end
	end
	function C.begin(ab: any, o: any?): any
		o = o or {}
		local class = C.classOf(ab)
		h.reset()
		if PlayFx and PlayFx.clear then
			PlayFx.clear()
		end
		h.bursts = {}
		local at, to = V(0, 3, 6), V(0, 3, -9)
		if not o.bare then
			h.casterModel = h.rig(WEAPON[class], at, 2)
			h.player = { Character = h.casterModel, UserId = 1 }
		else
			h.player = nil
		end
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
		local m: any = { cast = cast, own = own, errors = {}, beats = if take then #take.beats else 0, later = {} }
		-- (when its later beats come, after its first: what it lets go, what it does as it ends)
		for i, q in todo do
			local ev = q[2].ev
			if i > 1 and ev and ev ~= "gone" and q[1] - cast > 0.5 then
				table.insert(m.later, { t = q[1] - cast, ev = ev })
			end
		end
		local ok, why = pcall(function()
			if own > 0 then
				local c = table.clone(msg)
				c.cast = cast
				h.SkillFx.cast(c)
			elseif h.casterModel then
				h.SkillFx.press(h.casterModel, ab.id)
			end
		end)
		if not ok then
			table.insert(m.errors, "cast: " .. string.sub(tostring(why), 1, 160))
		end
		local k = 1
		local function to_(t: number, each: any)
			if not each then
				return h.advance(t)
			end
			while h.now() < t - 1e-6 do
				h.advance(math.min(t, h.now() + h.step))
				each(h.now() - cast)
			end
		end
		function m.run(t: number, each: any)
			while todo[k] and todo[k][1] <= cast + t do
				to_(todo[k][1], each)
				local d = todo[k][2]
				local okB, whyB = pcall(if d.fx == "ability" then h.SkillFx.play elseif d.fx == "reign" then h.optional("ReignFx").on else PlayFx.on, d)
				if not okB then
					table.insert(m.errors, tostring(d.ev or d.fx) .. ": " .. string.sub(tostring(whyB), 1, 160))
				elseif d.fx ~= "ability" and whyB == false then
					table.insert(m.errors, tostring(d.play or d.fx) .. " " .. tostring(d.ev) .. ": nobody draws it")
				end
				k += 1
			end
			to_(cast + t, each)
		end
		return m
	end
	return C
end
return Cast
