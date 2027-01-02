--[[
	AvatarView: draws an Engine/Avatar figure inside a ViewportFrame.

		local view = AvatarView.new(ctx, {
			size = UDim2, position = UDim2?, anchor = Vector2?, order = number?,
			framing = "portrait" | "full",   -- head and shoulders, or the whole figure
			feet = true,                     -- (full) large, its feet on the view's bottom edge
			spin = false,                    -- slowly turn (the character creator)
			chart = false,                   -- mugshot height lines behind the figure
			background = Color3?, zIndex = number?,
		})
		view:set(appearance)   -- rebuilds only when the figure would change
		view.frame             -- the holder Frame (parent it where you like)

	The figure's parts come from ctx.info.avatar (cosmetics and the looks of
	gear, conditions and forms), sent by the server on hello.

	(BitLeveling) A game whose player is an R6 rig (the Hunter style) draws that rig here instead,
	every figure on every screen: UI/RigView builds each look once and hands a copy to each view.
	There's no height chart behind it. In a scrolling list (the people you know) a figure is only
	built once its row scrolls into sight, so a long list costs only the rows you see.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local RigView = require(script.Parent.RigView)
local FigureReady = require(script.Parent.Parent:WaitForChild("FigureReady")) :: any

local Avatar = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Engine"):WaitForChild("Avatar"))

local C = Theme.colors
local new = Kit.new

local MATERIALS = {
	plastic = Enum.Material.SmoothPlastic,
	neon = Enum.Material.Neon,
	metal = Enum.Material.Metal,
	fabric = Enum.Material.Fabric,
	wood = Enum.Material.Wood,
}

local AvatarView = {}
AvatarView.__index = AvatarView
AvatarView.Avatar = Avatar -- the shared builder (catalog helpers for the creator)

local function makePart(spec)
	local part = Instance.new("Part")
	part.Name = spec.name or "Part"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = MATERIALS[spec.material] or Enum.Material.SmoothPlastic
	part.Color = Color3.fromRGB(spec.color[1], spec.color[2], spec.color[3])
	local cf = CFrame.new(spec.pos[1], spec.pos[2], spec.pos[3])
	if spec.rot then
		cf *= CFrame.Angles(math.rad(spec.rot[1]), math.rad(spec.rot[2]), math.rad(spec.rot[3]))
	end
	local size = spec.size
	if spec.shape == "ball" then
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.new(size[1], size[1], size[1])
	elseif spec.shape == "cyl" then
		-- Roblox cylinders run along X; turn them upright
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(size[2], size[1], size[3])
		cf *= CFrame.Angles(0, 0, math.rad(90))
	else
		part.Size = Vector3.new(size[1], size[2], size[3])
	end
	part.CFrame = cf
	return part
end

function AvatarView.new(ctx, opts)
	local self = setmetatable({}, AvatarView)
	self.ctx = ctx
	self.framing = opts.framing or "portrait"
	self.feet = opts.feet == true
	self.angle = opts.angle or -18
	self.signature = nil
	self.info = nil
	self.r6 = RigView.on()

	local holder = new("Frame", {
		Name = "Avatar",
		BackgroundColor3 = opts.background or C.panelLo,
		BackgroundTransparency = if opts.background == false then 1 else 0,
		BorderSizePixel = 0,
		Size = opts.size,
		Position = opts.position,
		AnchorPoint = opts.anchor,
		LayoutOrder = opts.order or 0,
		ClipsDescendants = true,
		ZIndex = opts.zIndex or 1,
	}, { Kit.corner(3) })
	if opts.chart and not self.r6 then
		-- mugshot height chart: faint lines behind the figure
		for i = 1, 5 do
			new("Frame", {
				BackgroundColor3 = C.strokeHi,
				BackgroundTransparency = 0.6,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 0, i / 6, 0),
				Size = UDim2.new(1, 0, 0, 1),
				ZIndex = holder.ZIndex,
				Parent = holder,
			})
		end
	end
	local viewport = new("ViewportFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
        Ambient=Color3.fromRGB(132,142,163),
        LightColor=Color3.fromRGB(255,235,214),
        LightDirection=Vector3.new(.62,-.82,.58),
		ZIndex = holder.ZIndex,
		Parent = holder,
	})
	local camera = new("Camera", { FieldOfView = 30, Parent = viewport })
	viewport.CurrentCamera = camera
	local model = new("Model", { Name = "Figure", Parent = viewport })

	self.frame = holder
	self.viewport = viewport
	self.camera = camera
	self.model = model

	if opts.spin then
		-- turn slowly while shown; stop for good once removed from the screen
		-- (the R6 rig sways side to side instead: its face stays in sight)
		local start = os.clock()
		local base = self.angle
		task.spawn(function()
			local shown = false
			while true do
				task.wait()
				if holder.Parent then
					shown = true
					if self.r6 then
						self.angle = base + math.sin((os.clock() - start) * 0.7) * 38
					else
						self.angle = (self.angle + 0.6) % 360
					end
					self:aim()
				elseif shown then
					break
				end
			end
		end)
	end
	return self
end

-- Points the camera at the figure for this view's framing.
function AvatarView:aim()
	local info = self.info
	if not info then
		return
	end
	local target, dist
	if self.r6 then
		-- (the R6 rig: framed as the party screen frames it, NpcProfile.kit.portrait)
		if self.framing == "full" then
			local h = math.max(info.height, info.top or 0)
			target = Vector3.new(0, h * (if self.feet then 0.525 else 0.52), 0)
			dist = h * (if self.feet then 2.1 else 2.5)
		else
			target = Vector3.new(0, info.headY - info.headSize * 0.26, 0)
			dist = info.headSize * 5.9
		end
	elseif self.framing == "full" then
		local h = math.max(info.height, info.top or 0) -- room for a tall hat
		target = Vector3.new(0, h * 0.5, 0)
		dist = h * 2.25
	else
		target = Vector3.new(0, info.headY - info.headSize * 0.32, 0)
		dist = info.headSize * 4.6
	end
	local offset = CFrame.Angles(0, math.rad(self.angle or 0), 0) * Vector3.new(0, dist * 0.12, -dist)
	self.camera.CFrame = CFrame.lookAt(target + offset, target)
end

-- the scrolling list this view sits in, if any (its figure waits until it's in sight)
local function scrollerOf(inst: Instance): ScrollingFrame?
	local p = inst.Parent
	while p do
		if p:IsA("ScrollingFrame") then
			return p :: ScrollingFrame
		end
		if p:IsA("LayerCollector") then
			return nil
		end
		p = p.Parent
	end
	return nil
end

local function inSight(frame: GuiObject, scroller: ScrollingFrame): boolean
	local a, s = frame.AbsolutePosition, frame.AbsoluteSize
	local b, t = scroller.AbsolutePosition, scroller.AbsoluteSize
	local margin = 80
	return a.Y + s.Y >= b.Y - margin and a.Y <= b.Y + t.Y + margin and a.X + s.X >= b.X - margin and a.X <= b.X + t.X + margin
end

function AvatarView:setRig(appearance)
	local portrait = self.framing == "portrait"
	local sig = RigView.key(appearance, portrait)
	if sig == "" or sig == self.signature then
		return
	end
	-- (not on a screen yet: look again once the caller has put it somewhere)
	if self.frame.Parent == nil and not self.deferred then
		self.deferred = true
		self.pending = appearance
		task.defer(function()
			local want = self.pending
			self.pending = nil
			if want then
				self:setRig(want)
			end
		end)
		return
	end
	-- (in a list: wait until the row is in sight)
	local scroller = self.frame.Parent and scrollerOf(self.frame)
	if scroller and not (self.placed and inSight(self.frame, scroller)) then
		self.pending = appearance
		if not self.waiting then
			self.waiting = {}
			local function check()
				local want = self.pending
				if want and self.placed and self.frame.Parent and inSight(self.frame, scroller) then
					self.pending = nil
					for _, c in self.waiting or {} do
						c:Disconnect()
					end
					self.waiting = nil
					self:setRig(want)
				end
			end
			pcall(function()
				table.insert(self.waiting, scroller:GetPropertyChangedSignal("CanvasPosition"):Connect(check))
				table.insert(self.waiting, self.frame:GetPropertyChangedSignal("AbsolutePosition"):Connect(check))
				-- (a row thrown away unseen lets go of its list)
				table.insert(self.waiting, self.frame.Destroying:Connect(function()
					for _, c in self.waiting or {} do
						c:Disconnect()
					end
					self.waiting = nil
				end))
			end)
			-- (a new row's place in its list is only known after the next layout pass: until
			-- then every row reads as being at the top, in sight)
			task.delay(0.05, function()
				self.placed = true
				check()
			end)
		end
		return
	end
	self.signature = sig
	local copy, info = RigView.model(appearance, { portrait = portrait })
	if not copy then
		return
	end
	if not self.rig then
		RigView.shown(1)
		pcall(function()
			self.frame.Destroying:Connect(function()
				RigView.shown(-1)
			end)
		end)
	end
	if portrait then
		-- (head and shoulders: what's below the chest is never in the picture)
		local cut = info.headY - info.headSize * 1.9
		for _, d in copy:GetDescendants() do
			if d:IsA("BasePart") and d.Position.Y + d.Size.Y / 2 < cut then
				d:Destroy()
			end
		end
	end
	-- (only what differs changes hands: a pick in the creator is one new piece, not a hundred. Somebody
	-- else altogether: the one that stood there stays until this one is whole. client/FigureReady)
	local stands = self.rig and FigureReady.change(self.model, copy)
	if not stands then
		FigureReady.present(self.model, copy)
		self.rig = copy
	end
	self.info = info
	self:aim()
end

-- every view showing an R6 figure, so a kit tier arriving rebuilds what's on show
local live = setmetatable({}, { __mode = "k" })
local listening = false
local function rebuildShown()
	for view in live do
		local want = view.lastAppearance
		if want and view.frame and view.frame.Parent then
			view.signature = nil
			pcall(view.setRig, view, want)
		end
	end
end

function AvatarView:set(appearance)
	if not appearance then
		return
	end
	if not self.r6 and RigView.on() then
		-- (the R6 rig came after this view was made: the old figure goes)
		self.r6 = true
		self.signature = nil
		self.model:ClearAllChildren()
	end
	if self.r6 then
		self.lastAppearance = appearance
		live[self] = true
		if not listening then
			listening = true
			RigView.onForget(rebuildShown)
		end
		self:setRig(appearance)
		return
	end
	local sig = Avatar.signature(appearance)
	if sig == self.signature then
		return
	end
	self.signature = sig
	local pack = self.ctx.info and self.ctx.info.avatar
	if not pack then
		return
	end
	self.model:ClearAllChildren()
	local parts, info = Avatar.build(pack, appearance, { portrait = self.framing == "portrait", ground = self.framing == "full" })
	for _, spec in parts do
		makePart(spec).Parent = self.model
	end
	self.info = info
	self:aim()
end

return AvatarView
