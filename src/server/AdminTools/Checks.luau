--[[
	THE CHECKS PAGE, the server's half (the mod menu). Three things:

		quick     goes over the game's own lists (every weapon, monster, boss, move, card, place)
		          a few milliseconds at a time, so nobody in the server feels it
		report    what this server knows for the report: its size, its memory, its last errors.
		          Only an admin's press is ever answered (server/Admin asks first)
		keep      the tester's own marks and pins, kept in their own save

		Checks.new(env) -> { ops, own, list() -> { check }, run(checks, breathe, budget?) -> { result } }
	A check: { name, items = { ... }, look = fn(item) -> problem? }. A result: { name, n, bad = { text } }.
]]

local LogService = game:GetService("LogService")
local Players = game:GetService("Players")

local Checks = {}

Checks.BUDGET = 0.004 -- seconds of work before the server gets its frame back
Checks.MOST_BAD = 6 -- (a list that is wrong everywhere says so in a few lines)
Checks.ERRORS = 12
local LINE = 320

function Checks.run(checks: { any }, breathe: () -> (), budget: number?): { any }
	local out = {}
	local most = budget or Checks.BUDGET
	local t = os.clock()
	for _, c in checks do
		local r = { name = c.name, n = 0, wrong = 0, bad = {} }
		table.insert(out, r)
		local ok, items = pcall(c.items)
		if not ok or type(items) ~= "table" then
			r.wrong = 1
			r.bad[1] = "could not start: " .. string.sub(tostring(items), 1, 160)
			continue
		end
		local since = 0
		for _, it in items do
			r.n += 1
			since += 1
			local fine, why = pcall(c.look, it)
			if not fine or why then
				r.wrong += 1
				if #r.bad < Checks.MOST_BAD then
					table.insert(r.bad, string.sub(tostring(why), 1, 160))
				end
			end
			if os.clock() - t > most or since >= (c.each or 250) then
				breathe()
				t, since = os.clock(), 0
			end
		end
		if c.done then
			pcall(c.done)
		end
	end
	return out
end

function Checks.new(env: any): any
	local S, sim, Content = env.S, env.sim, env.Content
	local K: any = { ops = {}, own = { "quick", "report", "keep" } }

	-- ── the last things that went wrong here ──
	local wrong: { any } = {}
	pcall(function()
		LogService.MessageOut:Connect(function(text, kind)
			if kind ~= Enum.MessageType.MessageError and kind ~= Enum.MessageType.MessageWarning then
				return
			end
			local line = string.sub(tostring(text), 1, LINE)
			local last = wrong[#wrong]
			if last and last.text == line then
				last.n += 1
				return
			end
			table.insert(wrong, { text = line, err = kind == Enum.MessageType.MessageError, n = 1 })
			if #wrong > 60 then
				table.remove(wrong, 1)
			end
		end)
	end)
	function K.errors(): { string }
		local out = {}
		-- (errors first: warnings only fill what is left)
		for _, want in { true, false } do
			for i = #wrong, 1, -1 do
				if #out < Checks.ERRORS and wrong[i].err == want then
					table.insert(out, (if want then "" else "warning: ") .. wrong[i].text .. (if wrong[i].n > 1 then "  (x" .. wrong[i].n .. ")" else ""))
				end
			end
		end
		return out
	end

	local function live(name: string): any
		local ok, m = pcall(function()
			return require(script.Parent.Parent:FindFirstChild("HunterLive"):FindFirstChild(name))
		end)
		return if ok then m else nil
	end
	local function pack(name: string): any
		local ok, m = pcall(function()
			local root = game:GetService("ReplicatedStorage"):FindFirstChild("LifeSim") :: any
			return require(root.Games.BitLeveling:FindFirstChild(name))
		end)
		return if ok then m else nil
	end

	-- ── what is looked at ──
	function K.list(): { any }
		local out = {}
		local function add(name: string, items: () -> any, look: (any) -> string?, done: (() -> ())?, each: number?)
			table.insert(out, { name = name, items = items, look = look, done = done, each = each })
		end
		add("What started with the server", function()
			local H = env.mod("Health")
			return if H then H.entries() else {}
		end, function(e)
			return if e.ok == false then tostring(e.name) .. ": " .. tostring(e.note) else nil
		end)
		add("Every button's action answers", function()
			local all = {}
			for name, fn in S.handlers do
				table.insert(all, { name, fn })
			end
			return all
		end, function(h)
			return if type(h[2]) ~= "function" then h[1] .. " has nothing behind it" else nil
		end)
		local body: Model? = nil
		add("Every weapon has a model", function()
			local W, R6 = env.mod("Weapons"), env.mod("R6Rig")
			body = R6.build({}, { npc = true, name = "WeaponCheck" })
			return W.list
		end, function(w)
			local M = env.mod("WeaponModels")
			M.detach(body)
			local parts = M.attach(body, w.id, 1, false)
			return if type(parts) ~= "table" or #parts == 0 then w.name .. " has no model" else nil
		end, function()
			if body then
				body:Destroy()
			end
		end, 4)
		add("Every monster has a body", function()
			return env.mod("Monsters").ORDER
		end, function(id)
			local m, hum = env.mod("Monsters").build(id)
			local bad = if not m or not hum then id .. " can't be built" elseif not m:FindFirstChildWhichIsA("BasePart", true) then id .. " has no parts" else nil
			if m then
				m:Destroy()
			end
			return bad
		end, nil, 2)
		add("Every boss has a room, a body and an entrance", function()
			local all = {}
			for id, b in Content.bosses or {} do
				if type(b) == "table" and b.name and b.kind ~= "halls" then
					table.insert(all, id)
				end
			end
			return all
		end, function(id)
			local Scenes, Builder, Monsters = pack("BossScenes"), live("DungeonBuilder"), env.mod("Monsters")
			local name = Content.bosses[id].name
			local scene = Scenes and Scenes.bosses and Scenes.bosses[id]
			if not scene then
				-- (a small one: the Gate's own kind of place, and the body its name and foe give it)
				local kind = Scenes and Scenes.kindFor(Content.bosses[id].enemy, name, Monsters)
				return if kind and Monsters and Monsters.DEFS[kind] then nil else name .. " has no body (" .. tostring(kind) .. ")"
			elseif not (Builder and table.find(Builder.themes, scene.theme)) then
				return name .. " has no room (" .. tostring(scene.theme) .. ")"
			elseif not (Monsters and Monsters.DEFS[scene.kind]) then
				return name .. " has no body (" .. tostring(scene.kind) .. ")"
			end
			-- (how each comes in: Games/BitLeveling/BossEntrances, when this build has it)
			local Ways = pack("BossEntrances")
			if Ways and Ways.pick then
				local way = Ways.pick(id, scene.kind, scene.theme)
				if not (way and Ways.list[way]) then
					return name .. " has no entrance"
				end
			end
			return nil
		end)
		add("Every move has its way to play", function()
			local A = env.mod("Abilities")
			local all = {}
			for _, p in A.problems() do
				table.insert(all, { bad = p })
			end
			for id, ab in A.byId do
				table.insert(all, { id = id, ab = ab })
			end
			return all
		end, function(x)
			local A = env.mod("Abilities")
			if x.bad then
				return x.bad
			end
			return if not x.ab.name or not (A.SHAPES == nil or A.SHAPES[x.ab.shape]) then tostring(x.id) .. " has no shape" else nil
		end)
		add("Every story card has words and answers", function()
			return Content.events or {}
		end, function(e)
			if type(e.text) ~= "string" and type(e.text) ~= "table" and type(e.texts) ~= "table" then
				return tostring(e.id) .. " has no words"
			end
			for _, c in e.choices or {} do
				if c.label == nil and c.text == nil then
					return tostring(e.id) .. " has an answer with no words"
				end
			end
			return nil
		end)
		add("Every place in the city is there", function()
			return if S.HunterLive then live("Travel").STOPS else {}
		end, function(stop)
			local _, Map = env.cityMods()
			if stop.mark and not (Map and (Map.marks[stop.mark] or Map.landmarks[stop.mark])) and stop.id ~= "ferry" then
				return stop.name .. " isn't on the map"
			end
			return nil
		end)
		add("Every player's save is sound", function()
			local all = {}
			for p, s in S.sessions do
				table.insert(all, { p, s })
			end
			return all
		end, function(x)
			local seen, bad = 0, nil :: string?
			local function walk(v: any, at: string, deep: number)
				seen += 1
				local kind = type(v)
				if bad or seen > 60000 then
					return
				elseif deep > 30 then
					bad = at .. " goes round and round"
				elseif kind == "function" or kind == "thread" or typeof(v) == "Instance" or typeof(v) == "Vector3" then
					bad = at .. " can't be saved"
				elseif kind == "number" and (v ~= v or math.abs(v) == math.huge) then
					bad = at .. " isn't a number any more"
				elseif kind == "table" then
					for k, inner in v do
						walk(inner, if #at < 80 then at .. "." .. tostring(k) else at, deep + 1)
					end
				end
			end
			walk(x[2].profile.Data, "save", 0)
			return if bad then x[1].Name .. ": " .. bad elseif seen > 60000 then x[1].Name .. ": the save is very big" else nil
		end)
		return out
	end

	-- ── the presses ──
	local busy = false
	function K.ops.quick(_who: any): (string?, string?, any)
		if busy then
			return "The checks are already running."
		end
		busy = true
		local t = os.clock()
		local ok, res = pcall(function()
			return Checks.run(K.list(), function()
				task.wait()
			end)
		end)
		busy = false
		if not ok then
			return "The checks broke: " .. string.sub(tostring(res), 1, 160)
		end
		local n, bad = 0, 0
		for _, r in res do
			n += r.n
			bad += r.wrong
		end
		return nil, string.format("%d things looked at in %.1f s: %s.", n, os.clock() - t, if bad == 0 then "all good" else bad .. " wrong"), { quick = res }
	end
	function K.ops.report(_who: any): (string?, string?, any)
		local mb = nil
		pcall(function()
			mb = math.floor((game:GetService("Stats") :: any):GetTotalMemoryUsageMb())
		end)
		local place, studio = 0, false
		pcall(function()
			place = game.PlaceVersion
			studio = game:GetService("RunService"):IsStudio()
		end)
		return nil, "Your report is ready.", { report = { players = #Players:GetPlayers(), memory = mb, place = place, studio = studio, errors = K.errors() } }
	end
	-- (their own notes in their own save: plain text, cut to size, never read by the game)
	local FIELDS = { marks = 6000, favs = 4000 }
	function K.ops.keep(who: any, a: any): (string?, string?)
		local tools = who.data.modTools or {}
		who.data.modTools = tools
		for field, most in FIELDS do
			if type(a[field]) == "string" then
				tools[field] = if a[field] == "" then nil else string.sub(a[field], 1, most)
			end
		end
		return nil, "Kept."
	end
	function K.ops.marksClear(who: any): (string?, string?, any)
		if who.data.modTools then
			who.data.modTools.marks = nil
		end
		return nil, "Your marks are cleared.", { cleared = true }
	end
	table.insert(K.own, "marksClear")
	return K
end

return Checks
