--[[
	A FORK SAYS WHAT IS BEHIND ITS DOORS (DungeonBuilder's "branch": one hall, two ways on, and they meet again).

	One side is always THE HOARD: strong guards, and a chest for each of the first places it keeps them. The other
	is the easy one, and which easy one it is changes: a quiet room that gives your Health back, a way with only a
	few of them in it, or somebody in a cage. Over each door hangs a board that says which in two short lines, the
	door burns in its colour, a strip of that colour runs over the floor to it, and beside it stands what you would
	find: gold, a lantern, bars. What the board says is what you get (tests/dungeon_fork_check).

		Forks.sides(rand, mine) -> { event, calm }, { event, calm }     left and right, for a plan's `branch`
		Forks.KEY(side)  -> "vault" | "rest" | "calm" | "rescue"        what kind of side one is
		Forks.sign(b, room, S, at, side, rank, mark, OW, OH, WT)        a door's board and the rest (at: its gapCF)
		Forks.line(left, right, rank)                                   the HUD's one line
]]
local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local Forks = {}
-- (what each kind is called, what it says under that, how the HUD puts it, and its colour)
Forks.SIDE = {
	vault = { name = "THE HOARD", says = "strong guards, %d chests", short = "the hoard and its guards", color = rgb(255, 190, 70) },
	rest = { name = "QUIET ROOM", says = "no fight, rest here", short = "a rest", color = rgb(112, 232, 150) },
	calm = { name = "EASY WAY", says = "only a few of them", short = "the easy way", color = rgb(108, 200, 255) },
	rescue = { name = "HELP!", says = "someone is caged in there", short = "someone to free", color = rgb(196, 150, 255) },
}
Forks.FEWER = 0.5 -- (of a hall's pack, on the easy way)

function Forks.chests(rank: number): number
	return if rank >= 5 then 3 else 2 -- (what Dungeon's roomDone leaves in a hoard)
end
function Forks.KEY(side: any): string?
	return if side.event == "vault" or side.event == "rest" or side.event == "rescue" then side.event elseif side.calm then "calm" else nil
end
function Forks.sides(rand: any, mine: string?): (any, any)
	local x = rand()
	local easy = if mine == "rescue" then { event = "rescue" } elseif x < 0.4 then { event = "rest" } elseif x < 0.75 then { calm = true } else { event = "rescue" }
	local hoard = { event = "vault" }
	if rand() < 0.5 then
		return easy, hoard
	end
	return hoard, easy
end
function Forks.line(left: any, right: any): string?
	local a, c = Forks.SIDE[Forks.KEY(left) or ""], Forks.SIDE[Forks.KEY(right) or ""]
	if not a or not c then
		return nil
	end
	return "Pick a door. LEFT: " .. a.short .. ". RIGHT: " .. c.short
end

-- (at: the floor in the middle of the way through, its X along the wall, looking out through it: +Z is this hall)
function Forks.sign(b: any, room: any, S: any, at: CFrame, side: any, rank: number, mark: any, OW: number, OH: number, WT: number)
	local key = Forks.KEY(side)
	local K = key and Forks.SIDE[key]
	if not K then
		return
	end
	local hue = K.color
	local z = WT / 2 + 2.2
	local face = at * CFrame.new(0, OH + 9, z)
	local board = b:solid(V3(30, 9, 1), face, rgb(32, 28, 32), M.WoodPlanks, { name = "ForkBoard", role = false })
	board.CanCollide, board.CanQuery = false, false
	board:SetAttribute("Fork", key)
	for s = -1, 1, 2 do
		b:deco(V3(31, 0.6, 1.3), face * CFrame.new(0, s * 4.7, 0), hue, M.Neon, { name = "ForkRim", role = false })
		b:deco(V3(0.6, 10, 1.3), face * CFrame.new(s * 15.3, 0, 0), hue, M.Neon, { name = "ForkRim", role = false })
		b:deco(V3(0.6, 6, 0.6), face * CFrame.new(s * 11, 7.6, 0), rgb(118, 112, 108), M.Metal, { name = "ForkChain", role = "chain" })
	end
	b:light(board, hue, 44, 1.7):SetAttribute("KeepLamp", true)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Fork"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 24
	gui.LightInfluence = 0
	gui.Parent = board
	for i, text in { K.name, string.format(K.says, Forks.chests(rank)) } do
		local t = Instance.new("TextLabel")
		t.Name = if i == 1 then "Name" else "Says"
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(0.94, if i == 1 then 0.54 else 0.3)
		t.Position = UDim2.fromScale(0.03, if i == 1 then 0.06 else 0.62)
		t.Font = if i == 1 then Enum.Font.GothamBlack else Enum.Font.GothamBold
		t.TextScaled = true
		t.TextColor3 = if i == 1 then hue else rgb(238, 240, 246)
		t.Text = text
		t.Parent = gui
	end
	-- a line of it over the floor: the two start side by side in the middle of the hall, and part
	do
		local door = (at * CFrame.new(0, 0, WT / 2 + 3)).Position
		local x = if door.X < room.cx then -1.7 else 1.7
		local from, turn = room:at(x, 0.12, room.D * 0.3), room:at(x, 0.12, room.D * 0.52)
		local bend = V3(door.X, turn.Y, math.min(turn.Z - 6, door.Z + 20))
		for _, leg in { { from, turn }, { turn, bend }, { bend, V3(door.X, turn.Y, door.Z) } } do
			local long = (leg[2] - leg[1]).Magnitude
			if long > 1 then
				b:deco(V3(2.4, 0.12, long + 1), CFrame.lookAt((leg[1] + leg[2]) / 2, leg[2]), hue, M.Neon, { transparency = 0.2, name = "ForkPath", role = false })
			end
		end
		for s = -1, 1, 2 do
			b:deco(V3(6, 0.14, 1.5), at * CFrame.new(s * 2, 0.16, WT / 2 + 9) * CFrame.Angles(0, -s * 0.8, 0), rgb(255, 255, 255):Lerp(hue, 0.45), M.Neon, { name = "ForkPath", role = false })
		end
	end
	-- and what you would find, beside the door
	for s = -1, 1, 2 do
		local foot = at * CFrame.new(s * (OW / 2 + 7), 0, WT / 2 + 5)
		if key == "vault" then
			mark(room, b:solid(V3(7, 4.4, 6), foot * CFrame.new(0, 2.2, 0), rgb(240, 188, 74), M.Foil, { name = "ForkHoard", role = "hoard_pile" }))
			b:deco(V3(1.4, 9, 1.4), foot * CFrame.new(0, 5, -2.4) * CFrame.Angles(0, 0, s * 0.35), rgb(150, 156, 170), M.Metal, { name = "ForkBlade", role = "banner_pole" })
		elseif key == "rescue" then
			for k = -1, 1 do
				b:deco(V3(0.7, 10, 0.7), foot * CFrame.new(k * 2, 5, 0), rgb(56, 54, 62), M.Metal, { name = "ForkBar", role = "bar_post" })
			end
			mark(room, b:solid(V3(6, 1, 3), foot * CFrame.new(0, 0.5, 0), rgb(56, 54, 62), M.Metal, { name = "ForkBar", role = false }))
		else
			mark(room, b:solid(V3(2.6, 6, 2.6), foot * CFrame.new(0, 3, 0), rgb(126, 122, 118), M.Slate, { name = "ForkLantern", role = "stone_lantern" }))
			b:deco(V3(1.5, 1.5, 1.5), foot * CFrame.new(0, 5, 0), hue, M.Neon, { name = "ForkGlow", role = false })
		end
	end
end

return Forks
