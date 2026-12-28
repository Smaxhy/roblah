--[[
	YOUR FRIENDS ON YOUR SCREEN (client/FriendMarks): the gold name over each, the map's list, and the
	one line each of them sends you.
		lune run tests/friend_marks_check
]]
local process = require("@lune/process")
local Stage = require("./stage_env")
local roblox = Stage.roblox
local V, CF = roblox.Vector3, roblox.CFrame
local failures = 0
local function check(ok, msg, detail)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		failures += 1
	end
end

for _, device in { "pc", "phone" } do
	print(device)
	local env = Stage.new({ device = device })
	env.load("UI", "Theme").apply({ style = "hunter" })
	local Notices = env.load("Notices")
	local sent, finished = {}, {}
	Notices.finish = function(key)
		table.insert(finished, key)
	end
	Notices.send = function(n)
		table.insert(sent, n)
	end
	-- people: [user id] = { UserId, Character }
	local here = {}
	local Players = env.services.Players
	Players.GetPlayerByUserId = function(_, id)
		return here[id]
	end
	local function body(name, at)
		local m = roblox.Instance.new("Model")
		m.Name = name
		for _, p in { { "HumanoidRootPart", 3 }, { "Head", 4.5 } } do
			local b = roblox.Instance.new("Part")
			b.Name, b.Anchored = p[1], true
			b.CFrame = CF.new(at + V.new(0, p[2], 0))
			b.Parent = m
		end
		local hum = roblox.Instance.new("Humanoid")
		hum.MaxHealth, hum.Health = 100, 100
		hum.Parent = m
		m.Parent = env.workspace
		return m
	end
	local me = Players.LocalPlayer
	me.Character = body("Tester", V.new(0, 0, 0))
	local fire = nil
	local calls = {}
	local walking, busy = true, false
	local M = env.load("FriendMarks")
	M.start({
		event = { OnClientEvent = { Connect = function(_, fn)
			fire = fn
		end } },
		call = function(name, p)
			table.insert(calls, { name, p.uid, p.yes })
			return { ok = true }
		end,
		toast = function() end,
		walking = function()
			return walking
		end,
		busy = function()
			return busy
		end,
	})
	local function marks()
		local out = {}
		for _, g in env.playerGui:GetChildren() do
			if g.Name == "FriendMark" then
				out[g.Row.Who.Text] = g
			end
		end
		return out
	end
	local kai = { UserId = 2, Character = body("Kai", V.new(8, 0, 0)) }
	here[2] = kai
	fire({ mates = { { u = 2, n = "Kai", x = 8, y = 3, z = 0 }, { u = 3, n = "Rook", x = 300, y = 3, z = 0 }, { u = 4, n = "Ione", w = "In a Gate, C-rank", j = true } } })
	env.run(0.4, 30)
	local g = marks()
	check(g.Kai and g.Kai.Enabled and g.Kai.AlwaysOnTop and g.Kai.Adornee and g.Kai.Adornee.Name == "Head", "a friend close by has their name over them, through walls")
	check(g.Kai and not g.Kai.Row.Far.Visible and not g.Kai.Diamond.Visible, "with nothing else when they're right there")
	check(g.Rook and g.Rook.Enabled and g.Rook.Row.Far.Visible and g.Rook.Row.Far.Text == "300 m" and g.Rook.Diamond.Visible, "one too far to be on this screen has it too, with how far", g.Rook and g.Rook.Row.Far.Text)
	check(not g.Ione, "one in a Gate has none")
	check(kai.Character.Humanoid.DisplayDistanceType == roblox.Enum.HumanoidDisplayDistanceType.None, "and Roblox's own name isn't under it")
	-- he walks off, gets hurt
	for _, p in { "HumanoidRootPart", "Head" } do
		kai.Character[p].CFrame += V.new(32, 0, 0)
	end
	kai.Character.Humanoid.Health = 40
	env.run(0.3, 30)
	check(g.Kai.Row.Far.Visible and g.Kai.Row.Far.Text == "40 m", "how far, as he goes", g.Kai.Row.Far.Text)
	check(g.Kai.Health.Visible and math.abs(g.Kai.Health.Fill.Size.X.Scale - 0.4) < 0.01, "and his Health while he's hurt")
	-- far ones glide between two words
	fire({ mates = { { u = 2, n = "Kai", x = 40, y = 3, z = 0 }, { u = 3, n = "Rook", x = 260, y = 3, z = 0 } } })
	local seen = {}
	for _ = 1, 40 do
		env.step(1 / 30)
		seen[M.marks[3].at.X] = true
	end
	local n = 0
	for _ in seen do
		n += 1
	end
	check(n > 20 and math.abs(M.marks[3].at.X - 260) < 12, string.format("a far one glides to where they've gone (%d places on the way)", n))
	-- the map
	local list = M.list()
	check(#list == 2 and list[1].name == "Kai" and list[2].name == "Rook" and math.abs(list[1].far - 40) < 6, "the map's list, the nearest first")
	-- hidden in a scene and on the life screen
	busy = true
	env.run(0.2, 30)
	check(not g.Kai.Enabled, "none of it over a scene")
	busy, walking = false, false
	env.run(0.2, 30)
	check(not g.Kai.Enabled and kai.Character.Humanoid.DisplayDistanceType == roblox.Enum.HumanoidDisplayDistanceType.Viewer, "nor on the life screen; Roblox's name is back then")
	walking = true
	-- the arrow
	local places = {}
	local name = M.follow(3)
	places[name] = V.new(260, 3, 0)
	local on, moved = M.track(name, places)
	check(name == "Rook" and on and not moved, "the map's arrow leads to a friend")
	fire({ mates = { { u = 2, n = "Kai", x = 40, y = 3, z = 0 }, { u = 3, n = "Rook", x = 120, y = 3, z = 60 } } })
	on, moved = M.track(name, places)
	check(on and moved and places.Rook.X == 120, "goes where they go")
	fire({ mates = { { u = 2, n = "Kai", x = 40, y = 3, z = 0 }, { u = 3, n = "Rook", x = 6, y = 3, z = 6 } } })
	on = M.track(name, places)
	check(not on and places.Rook == nil, "and is over once you're there")
	-- a row
	fire({ mates = { { u = 2, n = "Kai", x = 40, y = 3, z = 0 }, { u = 4, n = "Ione", w = "In a Gate, C-rank", j = true } } })
	local gui = roblox.Instance.new("ScreenGui")
	gui.Parent = env.playerGui
	local done = 0
	for i, f in M.list() do
		M.row(gui, i, f, function()
			done += 1
		end)
	end
	local r2, r4 = gui:FindFirstChild("Friend_2"), gui:FindFirstChild("Friend_4")
	check(r2 and r2:FindFirstChild("frGo") and r2:FindFirstChild("frCall") and not r2.frGo.Visible == false, "a friend in the city: Go there, Call here")
	check(r4 and r4:FindFirstChild("frGo") and not r4:FindFirstChild("frCall"), "one in a Gate: JOIN")
	-- the lines
	fire({ friendCall = { u = 2, n = "Kai" } })
	fire({ gateMate = { u = 3, n = "Rook", r = "C" } })
	fire({ gateMate = { u = 4, n = "Ione", r = "A", inside = true, over = true } })
	check(#sent == 3 and sent[1].actions[1].text == "GO" and sent[2].actions[1].text == "JOIN" and #sent[1].actions == 2, "a call and a Gate: one small card each, with its answer on it")
	check(string.find(sent[3].text, "carry", 1, true) ~= nil and string.find(sent[3].title, "IS IN A GATE", 1, true) ~= nil, "over your rank, it says they carry you")
	sent[1].actions[2].onClick()
	sent[2].actions[1].onClick()
	check(calls[1][1] == "frAnswer" and calls[1][2] == 2 and calls[1][3] == false and calls[2][1] == "frJoin" and calls[2][2] == 3, "each answer goes to the server")
	local long = 0
	for _, s in sent do
		long = math.max(long, #s.text)
		if s.level ~= "important" then
			long = 999
		end
	end
	check(long <= 64, "few words, and they wait while you fight", long)
	-- beside a friend, and now?
	fire({ gateOffer = { u = 2, n = "Kai", goal = 3 } })
	local o = sent[4]
	check(o and o.title == "YOU'RE WITH KAI" and o.actions[1].text == "TO A GATE" and #o.text <= 64, "beside a friend in the street: a Gate together?", o and o.text)
	o.actions[1].onClick()
	check(calls[#calls][1] == "frGate" and calls[#calls][2] == 2, "one press, and the server's taxi takes them")
	fire({ gateMate = { u = 2, n = "Kai", r = "C" } })
	check(finished[#finished] == o.key, "he has found one himself: his line takes its place", finished[#finished])
	-- gone
	fire({ mates = {} })
	env.run(0.3, 30)
	check(next(marks()) == nil and #M.list() == 0, "whoever leaves has no mark left behind")
	check(#env.errors == 0 and #env.warnings == 0, "nothing failed in it", env.errors[1] or env.warnings[1])
end
if failures > 0 then
	print(failures .. " FAILED")
	process.exit(1)
end
print("\nYour friends are on your screen.")
