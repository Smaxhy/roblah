--[[
	WHAT A MOVE LOOKS LIKE ON A BUTTON (BitLeveling): one small drawn mark for each SHAPE of move
	(Hunter/Abilities), so the skill bar reads at a glance: a crescent is a slash, a bolt flies, a
	cross heals, a shield guards. Drawn from plain bars and rings (no images): nothing to upload.

		MoveIcon.make(shape, size, color) -> Frame        a transparent square with the mark in it
		MoveIcon.tint(icon, color, transparency)          the same mark, another colour
		MoveIcon.of(shape) -> the mark's name             "slash" | "bolt" | "heal" ...
]]

local MoveIcon = {}

-- shape -> mark
local OF = {
	projectile = "bolt", pierce = "bolt", shot = "bolt",
	volley = "fan", barrage = "fan",
	wave = "wave", lance = "beam", ray = "beam", laser = "beam", beam = "beam",
	spikes = "spikes", eruption = "spikes",
	nova = "burst", shockwave = "burst", implode = "burst",
	cone = "cone",
	slash = "slash",
	strike = "strike", combo = "strike",
	meteor = "fall", pillar = "fall", smite = "fall", rain = "fall",
	field = "field", storm = "field", orbit = "field",
	wall = "wall",
	chain = "chain",
	dash = "dash", leap = "dash",
	blink = "blink",
	dome = "shield", ward = "shield",
	aura = "up", haste = "up",
	motes = "heal", renew = "heal", cleanse = "heal",
	taunt = "taunt",
	curse = "down",
	construct = "figure",
}
-- by what a move does, for a shape this table doesn't know yet
local BY_KIND = {
	projectile = "bolt", dash = "dash", aoe = "burst", beam = "beam", strike = "strike", chain = "chain", zone = "field",
	buff = "up", heal = "heal", shield = "shield", taunt = "taunt", construct = "figure", blink = "blink",
}

-- a mark is a list of pieces in a unit square:
--   { "bar", x, y, length, width, degrees }   { "ring", x, y, diameter, width }
--   { "dot", x, y, diameter }                 { "box", x, y, w, h, degrees, radius }
local MARKS: { [string]: any } = {
	slash = { { "bar", 0.3, 0.7, 0.34, 0.1, -58 }, { "bar", 0.44, 0.43, 0.36, 0.13, -42 }, { "bar", 0.69, 0.25, 0.34, 0.1, -20 }, { "bar", 0.7, 0.62, 0.34, 0.07, -42 } },
	strike = { { "bar", 0.3, 0.52, 0.56, 0.1, -60 }, { "bar", 0.5, 0.5, 0.66, 0.1, -60 }, { "bar", 0.7, 0.48, 0.56, 0.1, -60 } },
	bolt = { { "box", 0.7, 0.3, 0.26, 0.26, 45, 0.04 }, { "bar", 0.42, 0.58, 0.44, 0.1, -45 }, { "bar", 0.24, 0.52, 0.2, 0.07, -45 }, { "bar", 0.48, 0.76, 0.2, 0.07, -45 } },
	fan = { { "bar", 0.5, 0.42, 0.52, 0.09, -90 }, { "bar", 0.31, 0.47, 0.52, 0.09, -114 }, { "bar", 0.69, 0.47, 0.52, 0.09, -66 }, { "dot", 0.5, 0.82, 0.16 } },
	beam = { { "dot", 0.22, 0.78, 0.3 }, { "bar", 0.56, 0.44, 0.76, 0.13, -45 }, { "bar", 0.42, 0.32, 0.26, 0.06, -45 }, { "bar", 0.68, 0.58, 0.26, 0.06, -45 } },
	wave = { { "ring", 0.24, 0.5, 0.3, 0.09 }, { "bar", 0.55, 0.3, 0.26, 0.1, 58 }, { "bar", 0.55, 0.7, 0.26, 0.1, -58 }, { "bar", 0.8, 0.27, 0.34, 0.1, 58 }, { "bar", 0.8, 0.73, 0.34, 0.1, -58 } },
	spikes = { { "bar", 0.2, 0.62, 0.42, 0.1, -72 }, { "bar", 0.36, 0.62, 0.42, 0.1, 72 }, { "bar", 0.44, 0.48, 0.66, 0.1, -76 }, { "bar", 0.6, 0.48, 0.66, 0.1, 76 }, { "bar", 0.7, 0.62, 0.42, 0.1, -72 }, { "bar", 0.85, 0.62, 0.42, 0.1, 72 } },
	burst = { { "ring", 0.5, 0.5, 0.34, 0.1 }, { "bar", 0.5, 0.14, 0.2, 0.09, 90 }, { "bar", 0.5, 0.86, 0.2, 0.09, 90 }, { "bar", 0.14, 0.5, 0.2, 0.09, 0 }, { "bar", 0.86, 0.5, 0.2, 0.09, 0 }, { "bar", 0.25, 0.25, 0.18, 0.09, 45 }, { "bar", 0.75, 0.75, 0.18, 0.09, 45 }, { "bar", 0.75, 0.25, 0.18, 0.09, -45 }, { "bar", 0.25, 0.75, 0.18, 0.09, -45 } },
	cone = { { "dot", 0.5, 0.84, 0.16 }, { "bar", 0.32, 0.5, 0.62, 0.09, 62 }, { "bar", 0.68, 0.5, 0.62, 0.09, -62 }, { "bar", 0.5, 0.16, 0.42, 0.09, 0 }, { "bar", 0.5, 0.38, 0.22, 0.08, 0 } },
	fall = { { "dot", 0.42, 0.66, 0.34 }, { "bar", 0.66, 0.36, 0.44, 0.09, -52 }, { "bar", 0.42, 0.28, 0.3, 0.07, -52 }, { "bar", 0.8, 0.62, 0.24, 0.07, -52 }, { "bar", 0.44, 0.93, 0.6, 0.07, 0 } },
	field = { { "ring", 0.5, 0.5, 0.78, 0.08 }, { "ring", 0.5, 0.5, 0.42, 0.08 }, { "dot", 0.5, 0.5, 0.13 } },
	wall = { { "box", 0.22, 0.5, 0.16, 0.7, 0, 0.04 }, { "box", 0.5, 0.5, 0.16, 0.84, 0, 0.04 }, { "box", 0.78, 0.5, 0.16, 0.7, 0, 0.04 } },
	chain = { { "bar", 0.34, 0.26, 0.44, 0.1, 118 }, { "bar", 0.5, 0.48, 0.44, 0.1, 0 }, { "bar", 0.62, 0.72, 0.46, 0.1, 118 } },
	dash = { { "bar", 0.55, 0.36, 0.36, 0.11, 45 }, { "bar", 0.55, 0.62, 0.36, 0.11, -45 }, { "bar", 0.8, 0.36, 0.36, 0.11, 45 }, { "bar", 0.8, 0.62, 0.36, 0.11, -45 }, { "bar", 0.2, 0.36, 0.24, 0.07, 0 }, { "bar", 0.16, 0.5, 0.3, 0.07, 0 }, { "bar", 0.2, 0.64, 0.24, 0.07, 0 } },
	blink = { { "ring", 0.3, 0.68, 0.36, 0.07 }, { "dot", 0.72, 0.3, 0.38 }, { "dot", 0.51, 0.5, 0.09 } },
	shield = { { "box", 0.5, 0.36, 0.62, 0.44, 0, 0.08 }, { "box", 0.5, 0.56, 0.44, 0.44, 45, 0.05 } },
	up = { { "bar", 0.35, 0.34, 0.44, 0.12, -45 }, { "bar", 0.65, 0.34, 0.44, 0.12, 45 }, { "bar", 0.35, 0.66, 0.44, 0.12, -45 }, { "bar", 0.65, 0.66, 0.44, 0.12, 45 } },
	down = { { "bar", 0.35, 0.34, 0.44, 0.12, 45 }, { "bar", 0.65, 0.34, 0.44, 0.12, -45 }, { "bar", 0.35, 0.66, 0.44, 0.12, 45 }, { "bar", 0.65, 0.66, 0.44, 0.12, -45 } },
	heal = { { "box", 0.5, 0.5, 0.76, 0.26, 0, 0.05 }, { "box", 0.5, 0.5, 0.26, 0.76, 0, 0.05 } },
	taunt = { { "ring", 0.5, 0.5, 0.86, 0.08 }, { "box", 0.5, 0.42, 0.13, 0.32, 0, 0.05 }, { "dot", 0.5, 0.7, 0.13 } },
	figure = { { "box", 0.5, 0.2, 0.26, 0.24, 0, 0.05 }, { "box", 0.5, 0.52, 0.38, 0.34, 0, 0.05 }, { "box", 0.23, 0.5, 0.12, 0.32, 0, 0.04 }, { "box", 0.77, 0.5, 0.12, 0.32, 0, 0.04 }, { "box", 0.39, 0.84, 0.15, 0.22, 0, 0.03 }, { "box", 0.61, 0.84, 0.15, 0.22, 0, 0.03 } },
}
MoveIcon.MARKS = MARKS

function MoveIcon.of(shape: string?, kind: string?): string
	-- (a mark may be asked for by its own name: client/UI/PowerPick)
	return OF[shape or ""] or (if MARKS[shape or ""] then shape :: string else nil) or BY_KIND[kind or ""] or "burst"
end

function MoveIcon.make(shape: string?, size: number, color: Color3, kind: string?): Frame
	local name = MoveIcon.of(shape, kind)
	local root = Instance.new("Frame")
	root.Name = "MoveIcon"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(size, size)
	root:SetAttribute("Mark", name)
	for _, p in MARKS[name] do
		local f = Instance.new("Frame")
		f.Name = "Piece"
		f.BorderSizePixel = 0
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(p[2], p[3])
		f.BackgroundColor3 = color
		local corner = Instance.new("UICorner")
		if p[1] == "bar" then
			f.Size = UDim2.fromOffset(math.max(2, size * p[4]), math.max(2, size * p[5]))
			f.Rotation = p[6]
			corner.CornerRadius = UDim.new(1, 0)
		elseif p[1] == "box" then
			f.Size = UDim2.fromOffset(math.max(2, size * p[4]), math.max(2, size * p[5]))
			f.Rotation = p[6]
			corner.CornerRadius = UDim.new(0, math.max(1, math.floor(size * p[7])))
		elseif p[1] == "ring" then
			local w = math.max(1.5, size * p[5])
			f.Size = UDim2.fromOffset(size * p[4] - w, size * p[4] - w)
			f.BackgroundTransparency = 1
			corner.CornerRadius = UDim.new(1, 0)
			local s = Instance.new("UIStroke")
			s.Color = color
			s.Thickness = w
			s.Parent = f
		else
			f.Size = UDim2.fromOffset(size * p[4], size * p[4])
			corner.CornerRadius = UDim.new(1, 0)
		end
		corner.Parent = f
		f.Parent = root
	end
	return root
end

function MoveIcon.tint(icon: Instance?, color: Color3?, transparency: number)
	if not icon then
		return
	end
	for _, d in icon:GetDescendants() do
		if d:IsA("UIStroke") then
			d.Transparency = transparency
			if color then
				d.Color = color
			end
		elseif d:IsA("Frame") then
			if not d:FindFirstChildOfClass("UIStroke") then
				d.BackgroundTransparency = transparency
			end
			if color then
				d.BackgroundColor3 = color
			end
		end
	end
end

return MoveIcon
