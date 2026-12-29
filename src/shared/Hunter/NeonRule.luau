--[[
	THE NEON RULE (BitLeveling). Neon is for small accents: thin trims, eyes, lamps, signs and
	the cores of effects. A big bright surface in Neon blooms into a smear (the play-test: "the
	neon is too much of a mess"), so anything bigger is built plain instead: SmoothPlastic, or
	Glass when it's see-through, in a dimmer colour. A builder that wants the light it gave adds
	a lamp (NeonRule.light).

	What counts (the part's three sizes, largest first: a >= b >= c):
	  - a TRIM: its middle size b is THIN or less (a lane line, a rim, a strip of light): Neon is kept
	  - SMALL: its biggest face (a x b; a ball or a disc a little less) is AREA square studs or
	    less (a lamp's bulb, an eye, a sign, a lens): Neon is kept
	  - DARK: its colour's brightest channel is DARK or less (an unlit backdrop: a night sky,
	    a switched-off screen): it doesn't glow, so Neon is kept
	  - FAINT: it's FAINT see-through or more (a light shaft, a soft shell): Neon is kept
	  - anything else is BIG: made plain
	A part marked NeonOK (an attribute) is never touched. A BACKDROP (a dungeon's sky, its moon,
	a sea of cloud below an island: it's Neon so the lamps don't light it) stays Neon, dimmed so
	its brightest channel is BACKDROP_CAP: a sky, not a light.

		NeonRule.big(size, color, transparency?, shape?) -> boolean
		NeonRule.plain(color, transparency?) -> (Enum.Material, Color3)
		NeonRule.fit(part) -> boolean            made plain (it was a big Neon surface), or dimmed (a backdrop)
		NeonRule.light(part, color?, range?, brightness?) -> Light?   a lamp on its big face
		NeonRule.area(part) -> number            its glow: face x opacity x brightness (0 unless it's Neon)
]]

local NeonRule = {}

NeonRule.AREA = 24 -- square studs: a face of about 5 x 5
NeonRule.THIN = 1.2 -- studs: a strip this narrow is a trim, however long
NeonRule.DARK = 0.22 -- a colour this dark doesn't glow
NeonRule.FAINT = 0.7 -- this see-through, it's a soft shell
NeonRule.DIM = 0.82 -- the plain colour, of the neon's
NeonRule.BACKDROP_CAP = 0.55
-- (accents by name that may be bigger than AREA: a street's blade signs)
NeonRule.ACCENT = { Sign = true }
NeonRule.BACKDROP = {
	Sky = true, CloudSea = true, SeaRoof = true, SkySlit = true, Aurora = true, Moon = true, MoonWindow = true,
	Mirage = true, SkyLights = true, Sheen = true, Cloud = true, Screen = true,
}

local function sorted(size: Vector3): (number, number, number)
	local x, y, z = size.X, size.Y, size.Z
	local a = math.max(x, y, z)
	local c = math.min(x, y, z)
	return a, x + y + z - a - c, c
end

local function round(shape: any): boolean
	if shape == nil then
		return false
	end
	local ok, ball = pcall(function()
		return shape == Enum.PartType.Ball or shape == Enum.PartType.Cylinder
	end)
	return ok and ball
end

-- the face that glows (square studs)
function NeonRule.face(size: Vector3, shape: any?): number
	local a, b = sorted(size)
	return a * b * (if round(shape) then 0.785 else 1)
end

function NeonRule.big(size: Vector3, color: Color3, transparency: number?, shape: any?): boolean
	local _, b = sorted(size)
	if b <= NeonRule.THIN then
		return false
	end
	if NeonRule.face(size, shape) <= NeonRule.AREA then
		return false
	end
	if math.max(color.R, color.G, color.B) <= NeonRule.DARK then
		return false
	end
	if (transparency or 0) >= NeonRule.FAINT then
		return false
	end
	return true
end

function NeonRule.plain(color: Color3, transparency: number?): (Enum.Material, Color3)
	local k = NeonRule.DIM
	local mat = if (transparency or 0) > 0.02 then Enum.Material.Glass else Enum.Material.SmoothPlastic
	return mat, Color3.new(color.R * k, color.G * k, color.B * k)
end

local function shapeOf(p: BasePart): any
	local ok, s = pcall(function()
		return (p :: any).Shape
	end)
	return if ok then s else nil
end

function NeonRule.fit(p: Instance): boolean
	if not p:IsA("BasePart") or p.Material ~= Enum.Material.Neon or p:GetAttribute("NeonOK") then
		return false
	end
	if NeonRule.ACCENT[p.Name] then
		return false
	end
	if NeonRule.BACKDROP[p.Name] then
		local c = p.Color
		local hi = math.max(c.R, c.G, c.B)
		if hi > NeonRule.BACKDROP_CAP then
			local k = NeonRule.BACKDROP_CAP / hi
			p.Color = Color3.new(c.R * k, c.G * k, c.B * k)
		end
		p:SetAttribute("NeonOK", true)
		return true
	end
	if not NeonRule.big(p.Size, p.Color, p.Transparency, shapeOf(p)) then
		return false
	end
	local mat, col = NeonRule.plain(p.Color, p.Transparency)
	p.Material = mat
	p.Color = col
	p:SetAttribute("WasNeon", true)
	return true
end

-- a lamp on the part's big face (the side its smallest size points along), once
function NeonRule.light(p: BasePart, color: Color3?, range: number?, brightness: number?): Instance?
	if p:FindFirstChildWhichIsA("Light") then
		return nil
	end
	local s = p.Size
	local face = if s.Y <= s.X and s.Y <= s.Z then Enum.NormalId.Top elseif s.X <= s.Z then Enum.NormalId.Right else Enum.NormalId.Front
	local l = Instance.new("SurfaceLight")
	l.Face = face
	l.Color = color or p.Color
	l.Range = range or 14
	l.Brightness = brightness or 1.2
	l.Angle = 120
	l.Shadows = false
	l.Parent = p
	return l
end

function NeonRule.area(p: Instance): number
	if not p:IsA("BasePart") or p.Material ~= Enum.Material.Neon or p.Transparency >= 0.99 then
		return 0
	end
	local c = p.Color
	return NeonRule.face(p.Size, shapeOf(p)) * (1 - p.Transparency) * math.max(c.R, c.G, c.B)
end

return NeonRule
