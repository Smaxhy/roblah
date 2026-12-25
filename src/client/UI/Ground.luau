--[[
	THE GROUND BEHIND A PAGE (BitLeveling): plain on purpose. A dark wall, the floor it stands on and one
	soft light behind your Hunter, no picture: the page is what you look at. Three frames, nothing moves.

		local ground = Ground.page(parent)     behind a whole page, filling `parent`
		    ground.set({ color?, dead? })      the light: your rank's colour, faint; none once a life is over
		    ground.frame
		Ground.wall / Ground.floor             its colours, top to foot (the title stands on the same)
		Ground.make(class, props, parent?), Ground.box(name, color, size, pos, z, parent, alpha?), Ground.seq({ at, alpha }...)
]]

local Ground = {}

local rgb = Color3.fromRGB
Ground.wall = { rgb(9, 11, 15), rgb(22, 26, 34), rgb(31, 36, 46) } -- art: the wall, darkest at the top
Ground.floor = { rgb(20, 24, 31), rgb(9, 11, 15) } -- art: the floor, lightest where it meets the wall
local LIGHT = rgb(190, 205, 225) -- art: a plain light, no colour of its own
Ground.LINE = 0.62 -- (where the floor starts, down the screen)

function Ground.make(cls: string, props: any, parent: Instance?): any
	local i = Instance.new(cls)
	for k, v in props do
		(i :: any)[k] = v
	end
	i.Parent = parent
	return i
end
local make = Ground.make
function Ground.box(name: string, color: Color3, size: UDim2, pos: UDim2, z: number, parent: Instance, alpha: number?): any
	return make("Frame", { Name = name, BackgroundColor3 = color, BackgroundTransparency = alpha or 0, BorderSizePixel = 0, Size = size, Position = pos, ZIndex = z }, parent)
end
local box = Ground.box
function Ground.seq(...: any): NumberSequence
	local keys = {}
	for _, k in { ... } do
		table.insert(keys, NumberSequenceKeypoint.new(k[1], k[2]))
	end
	return NumberSequence.new(keys)
end
local seq = Ground.seq

-- the wall and the floor, in any frame; line: where they meet (a share of the height)
function Ground.lay(frame: Instance, line: number, z: number)
	local white = Color3.new(1, 1, 1)
	local w, f = Ground.wall, Ground.floor
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, w[1]), ColorSequenceKeypoint.new(0.55, w[2]), ColorSequenceKeypoint.new(1, w[3]) }) }, box("Wall", white, UDim2.fromScale(1, line), UDim2.new(), z, frame))
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(f[1], f[2]) }, box("Floor", white, UDim2.fromScale(1, 1 - line), UDim2.fromScale(0, line), z, frame))
end

function Ground.page(parent: any): any
	local page: any = {}
	local frame = make("Frame", { Name = "Ground", BackgroundColor3 = Ground.wall[1], BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 2 }, parent)
	page.frame = frame
	Ground.lay(frame, Ground.LINE, 2)
	-- (behind the person on the left; it is gone before it reaches the words)
	local light = box("Light", LIGHT, UDim2.fromScale(0.46, 1), UDim2.new(), 3, frame)
	make("UIGradient", { Transparency = seq({ 0, 0.97 }, { 0.42, 0.86 }, { 1, 1 }) }, light)
	-- (on a phone held upright nobody stands at the left: no light there either)
	local dead = false
	local function show()
		local at = frame.AbsoluteSize
		light.Visible = not dead and at.X >= at.Y
	end
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(show)
	show()
	function page.set(o: any)
		light.BackgroundColor3 = if o.color then LIGHT:Lerp(o.color, 0.55) else LIGHT
		dead = o.dead == true
		show()
	end
	return page
end

return Ground
