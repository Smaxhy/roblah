--[[
	SIGNS AND BOARDS IN THE STREET (server/HunterLive/WorkKit: Kit.board, Kit.free, Kit.claim).
	The owner: "FIX THE signs too, this is not appealing nor properly made" (a prompt read "A
	marker / Read" over a dark sign with stacked text, standing in the other boards).
		lune run tests/signs_check

	  1. a board's words: one clear title line that never stacks, a smaller line under it, a
	     dark face, a bright edge, a dark outline on the title, sharp at any size
	  2. no two signs stand in each other: boards asked for the same spot are moved along the
	     wall; a sign taken down gives its spot back; a fixed sign stays where it was asked
	  3. the boards by the Association's door, as the code places them, all stand clear
	  4. a memorial stone: its prompt names it (never "A marker"), its title is one line
	  5. every ProximityPrompt the server makes has an action and an object text
	Exit code 1 on any failure.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")

local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end
for _, k in { "Instance", "Vector3", "Vector2", "CFrame", "Color3", "Enum", "UDim", "UDim2" } do
	Loader.globals[k] = (roblox :: any)[k]
end
Loader.globals.typeof = function(v: any): string
	local t = typeof(v)
	return t
end
Loader.globals.game = { GetService = function()
	return { WaitForChild = function()
		return nil
	end }
end }
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Kit = Loader.require(server.HunterLive.WorkKit)
local V3 = roblox.Vector3
local world = roblox.Instance.new("Folder")

print("1. a board's words")
do
	local post, prompt = Kit.board(world, { name = "T", at = V3.new(500, 3, 0), text = "BIG HUNT · B-RANK\nSIGN UP: 40s\nat the plaza", color = roblox.Color3.fromRGB(255, 120, 96), action = "Big Hunt board", object = "The Association" })
	local sg = post:FindFirstChildOfClass("SurfaceGui")
	local face = sg and sg:FindFirstChild("Face")
	local words, sub = face and face:FindFirstChild("Words"), face and face:FindFirstChild("Sub")
	check(words ~= nil and words.Text == "BIG HUNT · B-RANK" and not string.find(words.Text, "\n") and words.TextWrapped == false and words.TextScaled, "the title is one line and never stacks", words and words.Text)
	check(sub ~= nil and sub.Text == "SIGN UP: 40s  ·  at the plaza" and sub.Visible, "what follows is a smaller line under it", sub and sub.Text)
	local c, b = words.TextColor3, face.BackgroundColor3
	local function lum(x: any): number
		return 0.2126 * x.R + 0.7152 * x.G + 0.0722 * x.B
	end
	check(lum(c) - lum(b) > 0.35 and lum(sub.TextColor3) - lum(b) > 0.6 and face:FindFirstChildOfClass("UIStroke") ~= nil and words:FindFirstChildOfClass("UIStroke") ~= nil, "bright words on a dark face, a bright edge, a dark outline on the title")
	check(sg.CanvasSize.X == post.Size.X * 50 and sg.CanvasSize.Y == post.Size.Y * 50, "as sharp on a small sign as on a big board (50 pixels a stud)")
	check(#post:GetChildren() >= 3 and prompt.ActionText == "Big Hunt board" and prompt.ObjectText == "The Association", "both faces, and a prompt that says what it is")
	Kit.boardText(post, "BIG HUNT")
	check(words.Text == "BIG HUNT" and sub.Visible == false and words.Size.Y.Scale == 1, "a board with one line gives it the whole face")
end

print("2. no two signs in each other")
do
	local spot = V3.new(0, 3, 0)
	local posts = {}
	for i = 1, 5 do
		posts[i] = Kit.board(world, { name = "B" .. i, at = spot, text = "BOARD " .. i })
	end
	local clash, sameWall = nil, true
	for i = 1, 5 do
		for j = i + 1, 5 do
			local a, b = posts[i], posts[j]
			if math.abs(a.CFrame.Position.X - b.CFrame.Position.X) < (a.Size.X + b.Size.X) / 2 + 1 then
				clash = i .. " and " .. j
			end
		end
		sameWall = sameWall and posts[i].CFrame.Position.Z == 0 and posts[i].CFrame.Position.Y == 3
	end
	check(posts[1].CFrame.Position == spot and clash == nil and sameWall, "five boards asked for one spot stand in a row along the wall, a gap between each", clash)
	local far = Kit.board(world, { name = "Far", at = V3.new(0, 3, 30), text = "ACROSS THE STREET" })
	check(far.CFrame.Position == V3.new(0, 3, 30), "a sign across the street is left where it was asked")
	local n0 = #Kit.spots
	local was = posts[2].CFrame.Position
	posts[2]:Destroy()
	local again = Kit.board(world, { name = "Again", at = was, text = "NEW" })
	check(again.CFrame.Position == was and #Kit.spots == n0, "a sign taken down gives its spot back")
	local fixed = Kit.board(world, { name = "Pier", at = spot, text = "RELIEF BOAT", fixed = true })
	check(fixed.CFrame.Position == spot, "a fixed sign stays exactly where it was asked")
end

print("3. the boards by the Association's door")
do
	Kit.spots = {}
	local at = V3.new(200, 0, 200)
	-- (as the code places them: Association desk and bench, Missions, the Big Hunt, the rankings
	-- board, the Gate-rights auction, a travel desk at the stop, a memorial where a boss fell)
	local asks = {
		{ "AssociationDesk", V3.new(10, 3, 9), 6 }, { "AssociationBench", V3.new(-10, 3, 9), 6 }, { "MissionBoard", V3.new(0, 3, 9), 6 },
		{ "HuntBoard", V3.new(-10, 3, 0), 6 }, { "RankingsBoard", V3.new(-10, 3.6, 0), 7 }, { "AuctionBoard", V3.new(10, 3, 0), 6 },
		{ "TravelDesk", V3.new(5, 1.5, 0), 4 }, { "CityMark", V3.new(8, 2.2, 8), 7 },
	}
	local placed = {}
	for _, a in asks do
		local p = Kit.free(at + a[2], a[3])
		Kit.claim(p, a[3], nil)
		table.insert(placed, { name = a[1], at = p, w = a[3] })
	end
	local bad = {}
	for i = 1, #placed do
		for j = i + 1, #placed do
			local a, b = placed[i], placed[j]
			if math.abs(a.at.Z - b.at.Z) < 4 and math.abs(a.at.X - b.at.X) < (a.w + b.w) / 2 + 1 then
				table.insert(bad, a.name .. " in " .. b.name)
			end
		end
	end
	check(#bad == 0, "none of the eight stands in another (the Big Hunt board and the rankings board used to share a spot)", table.concat(bad, "; "))
	local moved = 0
	for i, a in asks do
		if (placed[i].at - (at + a[2])).Magnitude > 0.01 then
			moved += 1
		end
	end
	check(moved >= 2 and moved <= 4, "only the ones that clashed were moved", moved)
end

print("4. a memorial stone")
do
	local arcs = fs.readFile("src/server/HunterLive/Arcs.luau")
	check(string.find(arcs, '"A marker"', 1, true) == nil and string.find(arcs, '"Memorial stone: "', 1, true) ~= nil and string.find(arcs, '"Read the memorial"', 1, true) ~= nil, "its prompt names it: Memorial stone, Read the memorial (never \"A marker\")")
	local title, sub = Kit.titleAndSub(string.gsub("HERE FELL\nVIGIL", "\n", " ") .. "\nthe central plaza")
	check(title == "HERE FELL VIGIL" and sub == "the central plaza", "its title is one line, the place under it", title)
end

print("5. every prompt says what it is")
do
	local bad = {}
	local function scan(dir: string)
		for _, name in fs.readDir(dir) do
			local path = dir .. "/" .. name
			if fs.isDir(path) then
				scan(path)
			elseif string.sub(name, -5) == ".luau" then
				local lines = string.split(fs.readFile(path), "\n")
				for i, line in lines do
					local v = string.match(line, "([%w_]+)%s*=%s*Instance%.new%(\"ProximityPrompt\"")
					if v then
						local block = table.concat(lines, "\n", i, math.min(#lines, i + 14))
						if not string.find(block, v .. ".ActionText", 1, true) or not string.find(block, v .. ".ObjectText", 1, true) then
							table.insert(bad, path .. ":" .. i)
						end
					end
				end
			end
		end
	end
	scan("src/server")
	check(#bad == 0, "every ProximityPrompt the server makes has an ActionText and an ObjectText", table.concat(bad, ", "))
end

print(if fails == 0 then "\nsigns_check: the signs hold." else string.format("\nsigns_check: %d failed", fails))
process.exit(if fails == 0 then 0 else 1)
