--[[
	THE GUILD MAKER (BitLeveling, client): one window to found a guild or to change its name and
	logo. The logo as it will be on every banner, live; four strips of presets (emblem, shield,
	pattern, colours); RANDOM; the name. The server checks both (server/HunterLive/GuildBook), and
	what it says stands under the name.

		GuildMaker.open(parent, call, toast, { edit?, name?, logo?, nameWait?, done? })
			edit      changing one: name and logo are what it has, nameWait the seconds until
			          the name may change again
			done()    after it is founded or changed
]]

local Theme = require(script.Parent:WaitForChild("Theme")) :: any
local Kit = require(script.Parent:WaitForChild("Kit")) :: any
local Motion = require(script.Parent:WaitForChild("Motion")) :: any
local GuildLogo = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("GuildLogo")) :: any
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local GuildMaker = {}
GuildMaker.MAX = 20
local PARTS = { { "emblem", "Emblem" }, { "shape", "Shield" }, { "pattern", "Pattern" }, { "colors", "Colors" } }

function GuildMaker.open(parent: Instance, call: (string, any?) -> any, toast: (string, any?) -> (), o: any?)
	local opts = o or {}
	local old = parent:FindFirstChild("GuildMaker")
	if old then
		old:Destroy()
	end
	local size = Kit.measure(parent, "AbsoluteSize", Vector2.new(1200, 800))
	-- (a phone on its side: the logo and the name on the left, the presets on the right)
	local low = size.Y > 1 and size.Y < 480
	local w = Kit.window({ parent = parent, name = "GuildMaker", title = if opts.edit then "Your guild's look" else "Found your guild", size = Vector2.new(500, 604), page = low, zIndex = 88, tapOut = false })
	local body = w.body
	local Z = body.ZIndex + 1
	local foot = w.foot(68)
	local wide = (if low then math.min(size.X * 0.94, Kit.FRAME.page.X) else math.min(size.X * 0.94, Kit.FRAME.card.X)) - 36
	local logo = GuildLogo.read(opts.logo) or GuildLogo.random()
	local part = "emblem"
	local typed: string = opts.name or ""
	local working = false
	local locked = (opts.nameWait or 0) > 0

	-- the two halves
	local topH = if low then 176 else 116
	local face = if low then 84 else 116 -- (the square the logo stands on)
	local art = face - 20
	local whole = new("Frame", { Name = "Maker", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 10), ZIndex = Z, Parent = body })
	local top = new("Frame", { Name = "Top", BackgroundTransparency = 1, Size = if low then UDim2.fromOffset(230, topH) else UDim2.new(1, 0, 0, topH), ZIndex = Z, Parent = whole })
	local picks = new("Frame", { Name = "Picks", BackgroundTransparency = 1, Position = if low then UDim2.fromOffset(246, 0) else UDim2.fromOffset(0, topH + 12), Size = if low then UDim2.new(1, -246, 0, 300) else UDim2.new(1, 0, 0, 300), ZIndex = Z, Parent = whole })
	local W = if low then wide - 246 else wide

	local stage = new("Frame", { Name = "Stage", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.fromOffset(face, face), ZIndex = Z, Parent = top }, { Kit.corner(10) })
	local side = new("Frame", { Name = "Side", BackgroundTransparency = 1, Position = if low then UDim2.fromOffset(0, face + 8) else UDim2.fromOffset(130, 0), Size = if low then UDim2.new(1, 0, 0, 86) else UDim2.new(1, -130, 1, 0), ZIndex = Z, Parent = top })
	-- (sideways there is no height to spare: the box says what goes in it)
	local under = if low then 0 else 20
	Kit.text({ Name = "Label", Text = "Its name", Visible = not low, FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, ZIndex = Z + 1, Parent = side })
	local box = new("TextBox", {
		Name = "GuildName",
		BackgroundColor3 = C.panelLo,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, under),
		Size = UDim2.new(1, 0, 0, 42),
		Text = typed,
		PlaceholderText = if low then "Its name" else "3 to 20 letters",
		PlaceholderColor3 = C.faint,
		ClearTextOnFocus = false,
		TextEditable = not locked,
		FontFace = F.uiBold,
		TextSize = 17,
		TextColor3 = if locked then C.sub else C.text,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = Z + 1,
		Parent = side,
	}, { Kit.corner(8), Kit.padding(0, 12, 0, 12) })
	local said = Kit.text({ Name = "Said", Text = "", FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, Position = UDim2.fromOffset(0, under + 48), Size = UDim2.new(1, 0, 0, 0), ZIndex = Z + 1, Parent = side })
	local function say(text: string?, bad: boolean?)
		said.Text = text or (if locked then string.format("You can change the name in %d hours.", math.max(1, math.ceil(opts.nameWait / 3600))) else "Everybody sees it, so Roblox checks it.")
		said.TextColor3 = if bad then C.crimsonHi else C.sub
	end
	say(nil)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if #box.Text > GuildMaker.MAX then
			box.Text = string.sub(box.Text, 1, GuildMaker.MAX)
			return
		end
		if box.Text ~= typed then
			typed = box.Text
			say(nil)
		end
	end)

	local drawPicks: () -> ()
	local function show(pop: boolean?)
		for _, c in stage:GetChildren() do
			if c.Name == "GuildLogo" then
				c:Destroy()
			end
		end
		local f = GuildLogo.draw(stage, logo, { size = if pop then art - 10 else art, z = Z + 1, position = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5) })
		if pop then
			Kit.tween(f, 0.16, { Size = UDim2.fromOffset(art, art) }, Enum.EasingStyle.Back)
		end
	end
	local function set(key: string, id: string)
		if logo[key] == id then
			return
		end
		logo[key] = id
		show(true)
		drawPicks()
	end
	local function tile(name: string, x: number, y: number, px: number, on: boolean, onClick: () -> ()): TextButton
		local b = new("TextButton", { Name = name, Text = "", AutoButtonColor = false, BackgroundColor3 = if on then C.panelHi:Lerp(C.accent, 0.2) else C.panelHi, BorderSizePixel = 0, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(px, px), ZIndex = Z + 1, Parent = picks }, { Kit.corner(8) })
		if on then
			Kit.stroke(C.accent, 1.5, 0.1).Parent = b
		end
		Motion.attach(b, { sound = "tick" })
		b.Activated:Connect(onClick)
		return b
	end
	-- (every page fits without scrolling: a turned frame isn't cut off at a list's edge)
	drawPicks = function()
		for _, c in picks:GetChildren() do
			c:Destroy()
		end
		Kit.segments({ parent = picks, zIndex = Z + 1, items = PARTS, at = part, onPick = function(id: string)
			part = id
			drawPicks()
		end })
		local y = if Kit.thumb() >= 44 then 58 else 50
		if part == "colors" then
			local columns = if low then 6 else 8
			local wideHalf = if low then math.floor((W - 16) / 2) else W
			local high = 0
			for n, half in { { "c1", "c2", "The emblem and the edge" }, { "c2", "c1", "The shield" } } do
				-- (sideways: the two side by side)
				local left = if low then (n - 1) * (wideHalf + 16) else 0
				Kit.text({ Name = "Half", Text = half[3], FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, Position = UDim2.fromOffset(left, y), ZIndex = Z + 1, Parent = picks })
				local step = math.min(50, math.floor((wideHalf + 6) / columns))
				local px = math.min(44, step - 6)
				for i, x in GuildLogo.COLORS do
					local on = logo[half[1]] == x.id
					local col, line = (i - 1) % columns, math.floor((i - 1) / columns)
					local b = new("TextButton", { Name = "Color_" .. half[1] .. "_" .. x.id, Text = "", AutoButtonColor = false, BackgroundColor3 = x.c, BorderSizePixel = 0, Position = UDim2.fromOffset(left + col * step, y + 20 + line * (px + 6)), Size = UDim2.fromOffset(px, px), ZIndex = Z + 1, Parent = picks }, { Kit.corner(8), Kit.stroke(if on then C.text else C.stroke, if on then 2.5 else 1, if on then 0 else 0.5) })
					Motion.attach(b, { sound = "tick" })
					b.Activated:Connect(function()
						-- (the other one's colour: the two change places)
						if logo[half[2]] == x.id then
							logo[half[2]] = logo[half[1]]
						end
						set(half[1], x.id)
					end)
				end
				high = 20 + math.ceil(16 / columns) * (px + 6) + 8
				if not low then
					y += high
				end
			end
			if low then
				y += high
			end
		else
			local list = if part == "emblem" then GuildLogo.EMBLEMS elseif part == "shape" then GuildLogo.SHAPES else GuildLogo.PATTERNS
			local columns = if part == "emblem" then (if low then 10 elseif W >= 400 then 8 else 6) elseif part == "shape" then (if W >= 400 then 6 else 3) elseif low then 8 else 4
			local step = math.min(96, math.floor((W + 6) / columns))
			local px = step - 6
			for i, x in list do
				local b = tile("Pick_" .. x.id, ((i - 1) % columns) * step, y + math.floor((i - 1) / columns) * step, px, logo[part] == x.id, function()
					set(part, x.id)
				end)
				local with = table.clone(logo)
				with[part] = x.id
				GuildLogo.draw(b, with, { bare = part == "emblem" and C.text or nil, under = b.BackgroundColor3, size = math.floor(px * (if part == "emblem" then 0.72 else 0.84)), z = Z + 2, position = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5) })
			end
			y += math.ceil(#list / columns) * step
		end
		local high = if low then math.max(topH, y) else topH + 12 + y
		whole.Size = UDim2.new(1, 0, 0, high)
	end

	Kit.button({ name = "Random", text = "Random", style = "ghost", size = UDim2.new(0.36, -4, 0, Theme.buttonH.big), order = 1, zIndex = Z + 1, parent = foot, onClick = function()
		logo = GuildLogo.random()
		show(true)
		drawPicks()
	end })
	Kit.button({ name = "Make", text = if opts.edit then "Save" else "Found the guild", style = "primary", size = UDim2.new(0.64, -4, 0, Theme.buttonH.big), order = 2, zIndex = Z + 1, sound = "confirm", parent = foot, onClick = function()
		if working then
			return
		end
		if #typed < 3 then
			say("Give it a name first: at least 3 letters.", true)
			Kit.shake(box, 6, 0.25)
			return
		end
		working = true
		say(if locked then "Saving..." else "Checking the name...")
		local ok, res = pcall(call, "hwGuildHome", { op = if opts.edit then "edit" else "create", name = if opts.edit and typed == opts.name then nil else typed, logo = logo })
		working = false
		if not w.frame.Parent then
			return
		end
		if not ok or type(res) ~= "table" then
			say("No answer. Try again.", true)
			return
		end
		if res.refused or not res.ok then
			say(res.refused or res.error or "That didn't work. Try again.", true)
			Kit.shake(box, 6, 0.25)
			Motion.sound("deny")
			return
		end
		if res.said then
			toast(res.said)
		end
		w.close()
		if opts.done then
			opts.done()
		end
	end })
	show()
	drawPicks()
	return {
		logo = function(): any
			return logo
		end,
		part = function(id: string)
			part = id
			drawPicks()
		end,
		close = w.close,
	}
end

return GuildMaker
