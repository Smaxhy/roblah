--[[
	THE FORGE SCREEN (BitLeveling). The weapon is the picture: it lies on the anvil (UI/ForgeStage), or
	floats over the enchanting circle, and beside it stands ONE thing to do, what it changes in plain
	numbers, and what it asks. Every step is certain: the cost is the whole story.

		FORGE     the next star: before and after, what it takes, one button. The show is a few
		          seconds long (heat, three strikes, quench), can be skipped, and changes nothing.
		          (WEAPON | ARMOUR: runes for what you wear)
		ENCHANT   the circle: every slot is a socket. Press one: what is in it (raise it, put another
		          there, take it off), or what could go in: six families, a few each, and the pairs
		CRAFT     RECIPES | CRYSTALS | SCROLLS | WORK      (Games/BitLeveling/Crafting, blueprints)
		SHOP      BUY | SELL | MATERIALS: pictures, and the one you picked beside the one you use

	The strip along the bottom is every weapon you own: press one and it is on the anvil.
	What can't be done says why and where to get what is missing, once, over the button. Away from a
	forge everything can be looked at. The server does every check (server/HunterForge).

		ForgeUI.open(gui, call, toast?, view?) -> { select, pick, tab, stage }    ForgeUI.close()
]]

local Theme = require(script.Parent:WaitForChild("Theme"))
local Layers = require(script.Parent:WaitForChild("Layers")) :: any -- (one window at a time)
local Kit = require(script.Parent:WaitForChild("Kit"))
local WeaponCard = require(script.Parent:WaitForChild("WeaponCard"))
local ItemPreview = require(script.Parent:WaitForChild("ItemPreview"))
local ForgeStage = require(script.Parent:WaitForChild("ForgeStage"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local PutOn = require(script.Parent:WaitForChild("PutOn")) :: any
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local ForgeUI = {}
local open: any = nil

local LETTERS = { "E", "D", "C", "B", "A", "S" }
local ROMAN = { "I", "II", "III", "IV", "V" }
local STAR = "★"
-- (hers, on the anvil while you have none of your own: a plain sword, and the same with one more star)
local SAMPLE, SAMPLE_NEXT = "w_shortsword_1", "w_shortsword_2"
local CRYSTAL = Color3.fromRGB(143, 211, 255) -- art: a mana crystal's own blue
local CORE = Color3.fromRGB(200, 162, 255) -- art: a monster core's own violet

-- money the way the whole game says it (Engine/Money)
local okMoney, Money = pcall(function()
	return require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim", 5):WaitForChild("Engine", 5):WaitForChild("Money", 5)) :: any
end)
local function cash(n: number?): string
	if okMoney and Money then
		return Money.say(math.floor(n or 0))
	end
	return tostring(math.floor(n or 0)) .. " million won"
end
local function cashShort(n: number?): string
	if okMoney and Money and Money.short then
		return Money.short(math.floor(n or 0))
	end
	return tostring(math.floor(n or 0)) .. "M"
end
local function num(n: number?): string
	local out = string.reverse(string.gsub(string.reverse(tostring(math.floor(n or 0))), "(%d%d%d)", "%1,"))
	return (string.gsub(out, "^,", ""))
end
-- (its stars and its shine are drawn beside the name)
local function plainName(name: string?): string
	return (string.gsub(string.gsub(name or "", "★+%s*", ""), "^Shiny%s*", ""))
end
local function hex(c: Color3): string
	return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
local function stars(n: number?): string
	local k = math.clamp(n or 1, 1, 5)
	return string.rep(STAR, k) .. string.format('<font color="%s">%s</font>', hex(C.stroke), string.rep(STAR, 5 - k))
end

function ForgeUI.close()
	if open then
		local o = open
		open = nil
		pcall(o.stage.destroy)
		o.root:Destroy()
	end
end

function ForgeUI.open(gui: ScreenGui, call: (string, any?) -> any, toast: ((string, Color3?) -> ())?, first: any?)
	ForgeUI.close()
	local Z = 30
	local screen: any = gui
	local root = new("Frame", { Name = "Forge", Active = true, BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Z, Parent = gui })
	Layers.open(root, { kind = "full", bar = true, close = function()
		ForgeUI.close()
	end }) -- (UI/Layers: the only screen while it's up)
	-- (under the top bar's inset too: no strip of the city over a full screen)
	new("Frame", { Name = "ForgeBack", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Position = UDim2.fromOffset(0, -120), Size = UDim2.new(1, 0, 1, 240), ZIndex = Z - 1, Parent = root })

	local view: any = first
	local mode = "forge" -- forge | enchant | craft | shop | help
	local part: { [string]: string } = { forge = "weapon", craft = "recipes", shop = "buy" }
	local chosen: string? = nil -- the weapon on the anvil
	local socket: number? = nil -- the socket looked at
	local family: string? = nil
	local picked: string? = nil -- an enchant picked to go in (its key)
	local swapping = false
	local pick: any = nil -- what is picked on a CRAFT or SHOP page: { kind, id, row }
	local armed: string? = nil -- (SELL and TAKE OFF ask twice)
	local everyClass = false
	local craft: any = nil
	local working = false
	local render: () -> ()
	local renderFoot: () -> ()

	local stage = ForgeStage.new(root, { zIndex = Z, tier = view and view.tier or 2, look = nil })
	open = { root = root, stage = stage }
	local FPlace: any = nil
	pcall(function()
		FPlace = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim", 5):WaitForChild("Hunter", 5):WaitForChild("ForgePlace", 5) :: any)
	end)
	local Fg = WeaponCard.forge()
	local Ench = Fg and Fg.Enchants

	-- ── the frame of the page ──
	local head = new("Frame", { Name = "Head", BackgroundColor3 = C.panel, BackgroundTransparency = 0.12, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 52), ZIndex = Z + 12, Parent = root })
	local purse = new("TextLabel", { Name = "Purse", BackgroundTransparency = 1, Text = "", RichText = true, FontFace = F.uiBold, TextSize = 14, TextColor3 = C.money, TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = Z + 13, Parent = head })
	local tabs: any
	local panel = new("Frame", { Name = "Panel", BackgroundColor3 = C.panel, BorderSizePixel = 0, ZIndex = Z + 11, Parent = root })
	local body = new("ScrollingFrame", { Name = "Body", BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollBarImageColor3 = C.strokeHi, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = Z + 12, Parent = panel }, { Kit.list(8), Kit.padding(12, 16, 14, 16) })
	Kit.guard(body, { close = function()
		ForgeUI.close()
	end }) -- (UI/Kit: an answer that never comes is said, with TRY AGAIN)
	local foot = new("Frame", { Name = "Foot", BackgroundColor3 = C.panel, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = Z + 13, Parent = panel }, { Kit.list(8), Kit.padding(10, 16, 14, 16) })
	local strip = new("ScrollingFrame", { Name = "Weapons", BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.35, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.X, ZIndex = Z + 11, Parent = root }, { Kit.list(6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center), Kit.padding(4, 12, 4, 12) })
	local words = new("TextLabel", { Name = "Says", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Text = "", RichText = true, FontFace = F.uiMedium, TextSize = 14, TextColor3 = C.text, TextStrokeTransparency = 0.7, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom, ZIndex = Z + 9, Parent = root })

	local wide = true
	local tight = false -- (a phone held upright with a list open: the picture steps back, the strip goes)
	local bare = false -- (no weapon of your own: no strip of them, and hers lies on the anvil)
	local footH = 0
	local pageH = 1080 -- (how high the page is, known once it is placed)
	local function fitBody()
		footH = Kit.measure(foot, "AbsoluteSize").Y
		body.Position = UDim2.fromOffset(0, 0)
		body.Size = UDim2.new(1, 0, 1, -footH)
	end
	-- (the page starts under Roblox's own buttons and the game's top row. Roblox counts places from under its bar: a
	-- layer that covers the bar starts above nought)
	local function under(): number
		return math.max(0, -Kit.measure(screen, "AbsolutePosition").Y)
	end
	local function place()
		local drop = under()
		root.Position, root.Size = UDim2.fromOffset(0, drop), UDim2.new(1, 0, 1, -drop)
		local full = Kit.measure(screen, "AbsoluteSize")
		local s = Vector2.new(full.X, full.Y - drop)
		if s.X < 2 then
			return
		end
		pageH = s.Y
		wide = s.X >= 700 and s.X > s.Y * 1.1
		local small = s.Y < 520
		if wide then
			local pw = math.clamp(math.floor(s.X * 0.35), 320, 430)
			head.Size = UDim2.new(1, 0, 0, 52)
			tabs.frame.Position, tabs.frame.Size = UDim2.fromOffset(10, 4), UDim2.new(0.5, 0, 0, 44)
			purse.Position, purse.Size = UDim2.new(0.5, 10, 0, 0), UDim2.new(0.5, -74, 1, 0)
			panel.Position, panel.Size = UDim2.new(1, -pw, 0, 52), UDim2.new(0, pw, 1, -52)
			local sh = if bare then 0 elseif small then 62 else 92
			strip.Position, strip.Size = UDim2.new(0, 0, 1, -sh), UDim2.new(1, -pw, 0, sh)
			stage.frame.Position, stage.frame.Size = UDim2.fromOffset(0, 52), UDim2.new(1, -pw, 1, -52 - sh)
			words.Position, words.Size = UDim2.new(0, 18, 1, -sh - 12), UDim2.new(1, -pw - 130, 0, 44)
		else
			head.Size = UDim2.new(1, 0, 0, 92)
			tabs.frame.Position, tabs.frame.Size = UDim2.fromOffset(6, 48), UDim2.new(1, -12, 0, 44)
			purse.Position, purse.Size = UDim2.fromOffset(14, 0), UDim2.new(1, -76, 0, 50)
			local sh = if tight then math.clamp(math.floor(s.Y * 0.22), 150, 300) else math.clamp(math.floor(s.Y * 0.32), 190, 420)
			local strh = if tight or bare then 0 else 66
			stage.frame.Position, stage.frame.Size = UDim2.fromOffset(0, 92), UDim2.new(1, 0, 0, sh)
			strip.Position, strip.Size = UDim2.fromOffset(0, 92 + sh), UDim2.new(1, 0, 0, strh)
			panel.Position, panel.Size = UDim2.fromOffset(0, 92 + sh + strh), UDim2.new(1, 0, 1, -(92 + sh + strh))
			words.Position, words.Size = UDim2.new(0, 14, 0, 92 + sh - 8), UDim2.new(1, -110, 0, 40)
		end
		strip.Visible = not bare and (wide or not tight)
		purse.TextXAlignment = if wide then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
		fitBody()
	end
	local x = Kit.closeButton(head, ForgeUI.close, Z + 14)
	x.Name = "Close"
	x.Position = UDim2.new(1, -8, 0, 6)

	-- ── small pieces ──
	local n = 0
	local function order(): number
		n += 1
		return n
	end
	local function empty(host: Instance)
		for _, ch in host:GetChildren() do
			if ch:IsA("GuiObject") then
				ch:Destroy()
			end
		end
	end
	local function say(host: Instance, name: string, text: string, size: number?, color: Color3?, font: any?): TextLabel
		return Kit.text({ Name = name, Text = text, FontFace = font or F.uiMedium, TextSize = size or 14, TextColor3 = color or C.text, LayoutOrder = order(), ZIndex = Z + 14, Parent = host })
	end
	local function row(o: any): GuiObject
		o.parent, o.order, o.zIndex = o.parent or body, order(), Z + 13
		return Kit.row(o)
	end
	local function segments(items: any, at: string, onPick: (string) -> ())
		Kit.segments({ parent = body, order = order(), zIndex = Z + 13, items = items, at = at, onPick = onPick })
	end
	-- a number before and after, large: the thing this step is about
	local function change(label: string, a: string, b: string?, better: boolean?)
		local f = new("Frame", { Name = "Change", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = order(), ZIndex = Z + 13, Parent = body })
		new("TextLabel", { Name = "Label", BackgroundTransparency = 1, Size = UDim2.fromScale(0.42, 1), Text = label, FontFace = F.uiMedium, TextSize = 14, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = Z + 14, Parent = f })
		local text = if b and b ~= a then string.format('<font color="%s">%s</font>  →  <font color="%s">%s</font>', hex(C.sub), a, hex(if better == false then C.crimsonHi else C.good), b) else a
		new("TextLabel", { Name = "Value", BackgroundTransparency = 1, Position = UDim2.fromScale(0.42, 0), Size = UDim2.fromScale(0.58, 1), Text = text, RichText = true, FontFace = F.uiBold, TextSize = 17, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = Z + 14, Parent = f })
	end
	local function plus(v: number?): string
		return string.format("%+d%%", v or 0)
	end
	-- before and after of a weapon, only what moves
	local function changes(a: any, b: any, all: boolean?)
		if not a then
			return
		end
		local bb = b or a
		change("Power", num(a.power), num(bb.power), (bb.power or 0) >= (a.power or 0))
		change("Damage", plus(a.damage), plus(bb.damage), (bb.damage or 0) >= (a.damage or 0))
		if all or a.slots ~= bb.slots then
			change("Enchant slots", tostring(a.slots or 1), tostring(bb.slots or 1), (bb.slots or 1) >= (a.slots or 1))
		end
		if (a.speed or 0) ~= (bb.speed or 0) then
			change("Blow speed", plus(a.speed), plus(bb.speed), (bb.speed or 0) >= (a.speed or 0))
		end
		if (a.tough or 0) ~= (bb.tough or 0) then
			change("Damage taken", plus(-(a.tough or 0)), plus(-(bb.tough or 0)), (bb.tough or 0) >= (a.tough or 0))
		end
		if (a.hit or 0) ~= (bb.hit or 0) then
			change("Hit chance", string.format("%+.0f", a.hit or 0), string.format("%+.0f", bb.hit or 0), (bb.hit or 0) >= (a.hit or 0))
		end
	end
	-- what it takes: a cell each, what is asked large, what you have under it
	local function costs(cost: any?)
		if not cost or not view then
			return
		end
		local have = 0
		for r = cost.coreGrade or 1, 6 do
			have += (view.cores or {})[r] or 0
		end
		local cells = { { "won", cashShort(cost.money), cashShort(view.money), (view.money or 0) >= cost.money, C.money } }
		if (cost.crystals or 0) > 0 then
			table.insert(cells, { "crystals", num(cost.crystals), num(view.crystals), (view.crystals or 0) >= cost.crystals, CRYSTAL })
		end
		if (cost.cores or 0) > 0 then
			table.insert(cells, { (LETTERS[cost.coreGrade or 1] or "E") .. " cores", tostring(cost.cores), tostring(have), have >= cost.cores, CORE })
		end
		-- (what is short is one Admin Core Shard, for whoever has one: Hunter/Forge byShard)
		if (view.admin or 0) > 0 then
			local short = ((cost.crystals or 0) > (view.crystals or 0)) or ((cost.cores or 0) > have)
			if short then
				cells = { cells[1], { "core shard", "1", tostring(view.admin), true, CORE } }
			end
		end
		local f = new("Frame", { Name = "Cost", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52), LayoutOrder = order(), ZIndex = Z + 14, Parent = foot })
		for i, c in cells do
			local cell = new("Frame", { Name = "Cell_" .. c[1], BackgroundColor3 = if c[4] then C.panelHi else C.crimsonHi:Lerp(C.panelLo, 0.72), BorderSizePixel = 0, Position = UDim2.new((i - 1) / #cells, if i > 1 then 3 else 0, 0, 0), Size = UDim2.new(1 / #cells, -4, 1, 0), ZIndex = Z + 14, Parent = f }, { Kit.corner(8) })
			new("TextLabel", { Name = "Ask", BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 20), Text = c[2], FontFace = F.uiBold, TextSize = 17, TextScaled = false, TextColor3 = if c[4] then c[5] else C.crimsonHi, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = Z + 15, Parent = cell })
			new("TextLabel", { Name = "Have", BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 28), Size = UDim2.new(1, -12, 0, 16), Text = (if c[4] then "of " else "only ") .. c[3] .. " " .. c[1], FontFace = F.uiMedium, TextSize = 12, TextColor3 = if c[4] then C.sub else C.crimsonHi, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = Z + 15, Parent = cell })
		end
	end
	local function up(s: string): string
		return string.upper(string.sub(s, 1, 1)) .. string.sub(s, 2)
	end
	-- the one thing to do. why: what stops it (away from a forge comes first)
	local function primary(text: string, ok: any, why: string?, onClick: () -> (), away: boolean?)
		local stop = if away ~= false and view and view.away then view.away elseif not ok then (why or "Not now.") else nil
		if stop then
			say(foot, if away ~= false and view and view.away then "Away" else "Why", up(stop), 13, C.crimsonHi)
		end
		Kit.button({ name = "Do", text = text, style = "primary", enabled = stop == nil and not working, size = UDim2.new(1, 0, 0, Theme.buttonH.big), order = order(), zIndex = Z + 14, sound = "confirm", parent = foot, onClick = onClick })
	end
	local function second(host: Instance, items: any)
		local f = new("Frame", { Name = "More", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = order(), ZIndex = Z + 14, Parent = host })
		for i, it in items do
			Kit.button({ name = it.name, text = it.text, style = it.style or "ghost", enabled = it.ok ~= false and not working, plain = true, textSize = 14, position = UDim2.new((i - 1) / #items, if i > 1 then 4 else 0, 0, 0), size = UDim2.new(1 / #items, -4, 1, 0), zIndex = Z + 14, parent = f, onClick = it.onClick })
		end
	end

	local function find(gear: string?): any
		for _, w in (view and view.weapons) or {} do
			if w.gear == gear then
				return w
			end
		end
		return nil
	end
	local function note(text: string?, good: boolean?)
		if text and toast then
			toast(text, if good then C.good else C.crimsonHi)
		end
	end
	-- (which line she has today: by the weapon and what it carries, not by chance each time)
	local function speak(kind: string?)
		if not FPlace or not view or view.mine or mode == "enchant" then
			words.Text = ""
			return
		end
		local w = find(chosen)
		local k = kind or (if not w then "empty" elseif #(w.enchants or {}) > 0 and (w.stars or 1) < 3 then "charged" elseif (w.stars or 1) >= 5 then "best" elseif (w.stars or 1) >= 2 then "starred" else "plain")
		words.Text = string.format('<font color="%s">%s</font>  %s', hex(C.accentHi), FPlace.SMITH.name, if bare and mode == "forge" then "This one is mine. Bring me yours." elseif bare then "Pick one. I'll put it on the anvil." else FPlace.says(k, if w then #w.gear + (w.stars or 1) else 0))
	end

	-- ── asking the server ──
	local function ask(action: string, payload: any): any
		if working then
			return nil
		end
		working = true
		local okC, res = pcall(call, action, payload)
		working = false
		if not okC or type(res) ~= "table" then
			note("Could not reach the forge. Try again.", false)
			return nil
		end
		if res.forge then
			view = res.forge
			Kit.keep("forge", view)
		end
		if res.craft then
			craft = res.craft
			Kit.keep("forge/craft", craft)
		end
		return res
	end
	-- a step that is done and then shown: act "star" or "enchant"
	local function show(res: any, act: string, o: any)
		if not res then
			render()
			return
		end
		if not res.ok or type(res.gear) ~= "string" then
			note(res.error, false)
			Motion.sound("deny")
			render()
			return
		end
		chosen = res.gear
		picked, swapping, armed = nil, false, nil
		-- (while it runs the page waits: one line, no buttons)
		empty(foot)
		n = 900
		say(foot, "Working", o.line, 14, C.sub)
		words.Text = ""
		fitBody()
		o.to = res.gear
		o.short = view.seen and view.seen[act]
		o.done = function(good: number)
			if not root.Parent then
				return
			end
			note(res.toast, true)
			render()
			speak(if act == "star" then (if good >= 3 then "well" else "struck") else nil)
			task.spawn(function()
				local after = ask("fgStruck", { act = act, n = good })
				if after and after.forge and root.Parent and not stage.busy() then
					render()
				end
			end)
		end
		if act == "star" then
			stage.strike(o)
		else
			stage.bind(o)
		end
	end
	local function simple(action: string, payload: any)
		local res = ask(action, payload)
		if res then
			note(res.toast or res.error, res.ok)
			if res.ok then
				if type(res.gear) == "string" then
					chosen = res.gear
				end
				armed = nil
				Motion.sound("purchase")
			end
		end
		render()
	end

	-- EQUIP, at the anvil too: a weapon of yours that isn't in your hand goes there with one press. False
	-- when there is nothing to press (it's in your hand, or made for another class)
	local function equip(w: any?, main: boolean?): boolean
		if not w or w.equipped or (w.class and view.class and w.class ~= view.class) then
			return false
		end
		local b = PutOn.button({
			it = { id = w.gear }, text = if main then "EQUIP" else "EQUIP IT", better = main == true, size = UDim2.new(1, 0, 0, if main then Theme.buttonH.big else 40), order = order(), zIndex = Z + 14,
			enabled = not working,
			after = function(ok: boolean)
				if ok and root.Parent then
					ask("fgOpen", nil)
					render()
				end
			end,
		})
		b.Parent = foot
		return true
	end

	-- ── FORGE ──
	local function title(w: any)
		say(body, "Weapon", plainName(w.name), 22, C.text, F.title)
		local lv = w.level
		say(body, "Facts", string.format('<font color="%s">%s</font>   %s-grade %s%s', hex(if w.shiny then C.money else C.accentHi), stars(w.stars), w.grade, string.lower(w.family or ""), if w.shiny then ", shiny" else ""), 14, C.sub)
		if lv then
			say(body, "Level", if lv.level >= lv.max then string.format("Level %d, the highest: +%d%% weapon power", lv.level, lv.bonus) else string.format("Level %d from use: +%d%% weapon power", lv.level, lv.bonus), 13, C.faint)
		end
	end
	-- the power at every star, five posts side by side: where it stands, the next one, and what is still to come
	local function starPosts(w: any)
		local W = WeaponCard.weapons()
		if tight or not W or not Fg then
			return
		end
		local okP, power = pcall(function()
			local base, _, shiny, list = W.parse(w.gear)
			local out = {}
			for st = 1, 5 do
				out[st] = Fg.stats(W.gearId(base, st, shiny, list), (w.level and w.level.bonus or 0) / 100).power
			end
			return out
		end)
		if not okP or type(power) ~= "table" or (power[5] or 0) <= 0 then
			return
		end
		Kit.section(body, "Power at every star", order())
		local f = new("Frame", { Name = "Posts", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 132), LayoutOrder = order(), ZIndex = Z + 13, Parent = body })
		local now = w.stars or 1
		for st = 1, 5 do
			local color = if st <= now then C.accent elseif st == now + 1 then C.good else C.panelHi
			local words = if st == now then C.text elseif st == now + 1 then C.good else C.sub
			local h = math.max(8, math.floor(82 * (power[st] or 0) / power[5]))
			local post = new("Frame", { Name = "Star" .. st, BackgroundTransparency = 1, Position = UDim2.fromScale((st - 1) / 5, 0), Size = UDim2.fromScale(0.2, 1), ZIndex = Z + 13, Parent = f })
			new("Frame", { Name = "Bar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.new(1, -10, 0, h), BackgroundColor3 = color, BackgroundTransparency = if st < now then 0.45 else 0, BorderSizePixel = 0, ZIndex = Z + 13, Parent = post }, { Kit.corner(4) })
			new("TextLabel", { Name = "Power", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -24 - h), Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = num(power[st]), FontFace = F.uiBold, TextSize = 13, TextColor3 = words, ZIndex = Z + 14, Parent = post })
			new("TextLabel", { Name = "Which", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = if st == now then "NOW" elseif st == now + 1 then "NEXT" else st .. " ★", FontFace = F.display, TextSize = 12, TextColor3 = words, ZIndex = Z + 14, Parent = post })
		end
	end
	local toShop = { "Go to the shop", function()
		mode = "shop"
		tabs.set("shop")
		render()
	end }
	local function forgePage()
		if view.armor then
			segments({ { "weapon", "Weapon" }, { "armour", "Armor" } }, part.forge, function(id)
				part.forge, pick = id, nil
				render()
			end)
		end
		if part.forge == "armour" and view.armor then
			local a = view.armor
			say(body, "Weapon", a.name, 22, C.text, F.title)
			say(body, "Facts", string.format('<font color="%s">%s</font>   every six runes add a star', hex(C.accentHi), stars(a.stars)), 14, C.sub)
			local at = pick and pick.kind == "rune" and pick.id
			for _, r in a.rows do
				if not at and r.cost then
					at = r.key
				end
			end
			for _, r in a.rows do
				row({ name = "Rune_" .. r.key, title = r.name, sub = r.text, value = string.format("%d / 5", r.level), selected = r.key == at, valueColor = if r.level >= 5 then C.accentHi else nil, onClick = function()
					pick = { kind = "rune", id = r.key }
					render()
				end })
				if r.key == at then
					if r.cost then
						costs(r.cost)
						primary("Set rune " .. (r.level + 1), r.ok, r.why, function()
							local res = ask("fgForge", { gear = a.id, ward = r.key, level = r.level })
							if res then
								note(res.toast or res.error, res.ok)
								Motion.sound(if res.ok then "equip" else "deny")
							end
							render()
						end)
					else
						say(foot, "Full", "This rune is complete.", 14, C.sub)
					end
				end
			end
			return
		end
		local w = find(chosen)
		if not w then
			-- (what a star does, on hers: the real numbers of the next one)
			local a, b = Fg and Fg.stats(SAMPLE), Fg and Fg.stats(SAMPLE_NEXT)
			if a and b then
				Kit.section(body, "What one star does for this sword", order())
				changes(a, b)
			end
			-- (a phone: the numbers above say what a star is, and the button stays in sight)
			local cards = table.clone((require(script.Parent:WaitForChild("Soon") :: any) :: any).forge)
			if a and b and not wide then
				table.remove(cards, 1)
			end
			Kit.empty(body, "Bring your own, and it gets better.", order(), toShop, cards)
			return
		end
		title(w)
		if w.forge then
			Kit.section(body, "Star " .. ((w.stars or 1) + 1), order())
			changes(w.stats, w.forgeStats)
			if w.forgeBuff then
				say(body, "ForgeBuff", string.format('It also gains <font color="%s">%s</font>: %s', hex(C.accentHi), w.forgeBuff.name, w.forgeBuff.text), 14, C.text)
			end
			costs(w.forge)
			primary("Forge star " .. ((w.stars or 1) + 1), w.forgeOk, w.forgeWhy, function()
				show(ask("fgForge", { gear = w.gear }), "star", { line = "The step is done and paid. Watch it take." })
			end)
		else
			Kit.section(body, "Masterwork", order())
			changes(w.stats, nil, true)
			say(body, "Starfall", "All five stars. Every fifth blow that lands is a Starfall: half as strong again, and more for each enchant level on it.", 14, C.text)
			say(foot, "Full", "Nothing left to forge on this one. The circle can still change it.", 14, C.sub)
		end
		equip(w)
		-- (its passive, and what it does in these hands: Hunter/WeaponTraits, Forge.inHands)
		local pv, hands = w.passive, w.hands
		if pv then
			say(body, "Passive", string.format('<font color="%s">%s%s</font>: %s', hex(C.accentHi), pv.name, if (pv.rank or 0) > 0 then " " .. (ROMAN[pv.rank] or "") else ", asleep", pv.text), 13, C.sub)
		end
		if hands then
			say(body, "InHands", string.format("In your hands a blow does %s, a move %s.", num(hands.blow), num(hands.move)), 13, C.sub)
			if not hands.met then
				say(body, "Weak", string.format("%s. Until then it loses %d%% of its power and its passive sleeps.", hands.why or "It asks for more than you have", hands.lost or 0), 13, C.crimsonHi)
			elseif hands.stepNext then
				say(body, "Step", string.format("%s %d of %d: then the weapon counts %d%% more.", hands.stepStat, hands.stepHave or 0, hands.stepNext, hands.stepGives or 20), 13, C.faint)
			end
		end
		if w.buff then
			say(body, "Buff", string.format('<font color="%s">%s</font>: %s', hex(C.accentHi), w.buff.name, w.buff.text), 13, C.sub)
		end
		starPosts(w)
	end

	-- ── ENCHANT ──
	local function listOf(w: any): { any }
		local _, _, _, list = WeaponCard.weapons().parse(w.gear)
		return list or {}
	end
	-- the weapon's numbers with one more (or another) enchant on it
	local function after(w: any, e: any, without: string?): any
		local W = WeaponCard.weapons()
		if not W or not Fg then
			return nil
		end
		local okP, v = pcall(function()
			local base, st, shiny, list = W.parse(w.gear)
			local more = {}
			for _, q in list or {} do
				if q.id ~= without then
					table.insert(more, q)
				end
			end
			table.insert(more, e)
			return Fg.stats(W.gearId(base, st, shiny, more), (w.level and w.level.bonus or 0) / 100)
		end)
		return if okP then v else nil
	end
	-- the pairs one more enchant would make with what is on the weapon
	local function newPairs(w: any, e: any, without: string?): { any }
		if not Ench then
			return {}
		end
		local more, had = {}, {}
		for _, q in listOf(w) do
			if q.id ~= without then
				table.insert(more, q)
			end
		end
		for _, p in Ench.pairs(more) do
			had[p.id] = true
		end
		table.insert(more, e)
		local out = {}
		for _, p in Ench.pairs(more) do
			if not had[p.id] then
				table.insert(out, p)
			end
		end
		return out
	end
	local function onSocket(i: number)
		socket, family, picked, swapping, armed = i, nil, nil, false, nil
		render()
	end
	local function enchantPage()
		local w = find(chosen)
		if not w then
			-- (some of what the circle can set, in their own words and colours)
			local cards, seen = {}, {}
			for _, c in view.catalog or {} do
				if #cards < 4 and not seen[c.id] then
					seen[c.id] = true
					table.insert(cards, { id = c.id, title = c.name, line = up(c.desc) .. ".", icon = "act.star", tint = WeaponCard.rgb(c.color) })
				end
			end
			Kit.empty(body, "Set one of these in a weapon of your own.", order(), toShop, cards)
			return
		end
		local slots = w.slots or 1
		local on = w.enchants or {}
		if not socket or socket > slots then
			socket = math.min(#on + 1, slots)
		end
		-- (filled from the first: a press on a further empty one is the next empty one)
		local at = math.min(socket :: number, #on + 1)
		if not tight then
			say(body, "Weapon", plainName(w.name), 22, C.text, F.title)
		end
		local line = string.format("%d of %d slots filled.", #on, slots)
		if slots < 5 and w.forge then
			line ..= " Each star opens one more."
		end
		if not tight then
			say(body, "Facts", line, 14, C.sub)
		end
		for _, p in if tight then {} else w.pairs or {} do
			say(body, "Pair", string.format('<font color="%s">%s</font>  %s', hex(C.accentHi), p.name, p.line), 14, C.text)
		end
		local e = on[at]
		if e and not swapping then
			local col = WeaponCard.rgb(e.color)
			Kit.section(body, "Slot " .. at, order())
			say(body, "EnchantName", string.format('<font color="%s">%s</font>', hex(col), e.name), 22, C.text, F.title)
			say(body, "EnchantDesc", up(e.desc) .. ".", 14)
			local d = Ench and Ench.byId[e.id]
			if d and d.price then
				say(body, "Price", "The price: " .. d.price .. ".", 14, C.crimsonHi)
			end
			if e.raise then
				say(body, "Next", string.format('Next, %s: <font color="%s">%s</font>.', ROMAN[(e.lv or 1) + 1] or "", hex(C.good), e.nextDesc or ""), 14)
				if e.raiseStats and w.stats and e.raiseStats.power ~= w.stats.power then
					changes(w.stats, e.raiseStats)
				end
				costs(e.raise)
				primary("Raise to " .. (ROMAN[(e.lv or 1) + 1] or ""), e.raiseOk, e.raiseWhy, function()
					show(ask("fgRaise", { gear = w.gear, enchant = e.id }), "enchant", { socket = at, color = col, lv = (e.lv or 1) + 1, slots = slots, line = "It is done and paid. The stone goes back in." })
				end)
			else
				say(foot, "Full", "Level V: as strong as an enchant gets.", 14, C.sub)
			end
			-- (the other slots of it, each a press away: the page was empty under the one you read)
			if not tight and slots > 1 then
				Kit.section(body, "The other slots", order())
				for i = 1, slots do
					local q = on[i]
					if i ~= at and (q or i == #on + 1) then
						local dot = new("Frame", { Name = "Dot", BackgroundColor3 = if q then WeaponCard.rgb(q.color) else C.panelHi, BorderSizePixel = 0, Rotation = 45, Size = UDim2.fromOffset(14, 14) })
						row({ name = "Other_" .. i, icon = dot, title = if q then q.name else "Slot " .. i .. " is free", sub = if q then up(q.desc) else "Put an enchant in it", open = true, onClick = function()
							onSocket(i)
						end })
					end
				end
			end
			second(foot, {
				{ name = "Swap", text = "Put another here", onClick = function()
					swapping, family, picked, armed = true, nil, nil, nil
					render()
				end },
				{ name = "TakeOff", text = if armed == e.id then "Sure? " .. cashShort((e.remove or {}).money) else "Take it off", style = if armed == e.id then "danger" else "ghost", ok = view.away == nil, onClick = function()
					if armed ~= e.id then
						armed = e.id
						renderFoot()
						render()
						return
					end
					if not e.removeOk then
						note(e.removeWhy and up(e.removeWhy) or "Not now.", false)
						return
					end
					simple("fgRemove", { gear = w.gear, enchant = e.id })
				end },
			})
			return
		end
		-- something to put in
		local without = if swapping and e then e.id else nil
		if tight then
			-- (the row "All families" says where you are)
		elseif swapping and e then
			Kit.section(body, "In place of " .. e.name, order())
			say(body, "SwapNote", "The new one keeps level " .. (ROMAN[e.lv or 1] or "I") .. ".", 14, C.sub)
		else
			Kit.section(body, "Slot " .. at .. " is free", order())
		end
		local has = {}
		for _, q in on do
			if q.id ~= without then
				has[q.id] = q
			end
		end
		local fams = (Ench and Ench.FAMILIES) or {}
		if not family then
			for _, f in fams do
				local names = {}
				for _, id in f.ids do
					if has[id] then
						table.insert(names, has[id].name .. " is on it")
					end
				end
				local dot = new("Frame", { Name = "Dot", BackgroundColor3 = WeaponCard.rgb(f.color), BorderSizePixel = 0, Rotation = 45, Size = UDim2.fromOffset(14, 14) })
				row({ name = "Family_" .. f.id, icon = dot, title = f.name, sub = if #names > 0 then names[1] else f.line, open = true, onClick = function()
					family, picked = f.id, nil
					render()
				end })
			end
			if swapping then
				second(foot, { { name = "Keep", text = "Keep " .. (e and e.name or "it"), onClick = function()
					swapping = false
					render()
				end } })
			end
			return
		end
		local fam: any = nil
		for _, f in fams do
			if f.id == family then
				fam = f
			end
		end
		row({ name = "Back", title = "All families", sub = fam.name .. ": " .. fam.line, onClick = function()
			family, picked = nil, nil
			render()
		end })
		local inFam = {}
		for _, id in fam.ids do
			inFam[id] = true
		end
		local lv = if without and e then e.lv or 1 else 1
		for _, c in view.catalog or {} do
			if inFam[c.id] then
				local col = WeaponCard.rgb(c.color)
				local taken = has[c.id] ~= nil or (without == c.id and e ~= nil and e.param == c.param)
				local blocked = fam.id == "great" and w.great and w.great ~= without
				local d = { id = c.id, param = c.param, lv = lv }
				local sub = up(if Ench then Ench.describe(d) else c.desc)
				local makes = if taken or blocked then {} else newPairs(w, d, without)
				if #makes > 0 then
					sub ..= string.format('\n<font color="%s">Pairs: %s</font>', hex(C.accentHi), makes[1].name)
				end
				local dot = new("Frame", { Name = "Dot", BackgroundColor3 = col, BackgroundTransparency = if taken then 0.6 else 0, BorderSizePixel = 0, Rotation = 45, Size = UDim2.fromOffset(12, 12) })
				row({ name = "Pick_" .. c.key, icon = dot, title = string.gsub(c.name, "%s+I$", ""), sub = if taken then "Already on this weapon" else sub, selected = picked == c.key, enabled = not taken, height = if #makes > 0 then 74 else nil, onClick = function()
					picked = c.key
					render()
				end })
				if picked == c.key and not taken then
					local great = fam.id == "great"
					local def = Ench and Ench.byId[c.id]
					if def and def.price then
						say(foot, "Price", "The price: " .. def.price .. ".", 14, C.crimsonHi)
					end
					for _, p in makes do
						say(foot, "Pair", string.format('<font color="%s">%s</font>  %s', hex(C.accentHi), p.name, p.line), 13, C.text)
					end
					local st = after(w, d, without)
					if st and w.stats and st.power ~= w.stats.power then
						say(foot, "Damage", string.format('Power %s  →  <font color="%s">%s</font>', num(w.stats.power), hex(if st.power > w.stats.power then C.good else C.crimsonHi), num(st.power)), 14, C.text, F.uiBold)
					end
					costs(if great then w.addGreat else w.add)
					local okAdd, whyAdd = if great then w.addGreatOk else w.addOk, if great then w.addGreatWhy else w.addWhy
					if blocked then
						okAdd, whyAdd = false, "One great enchant a weapon. Swap the one it has."
					end
					primary(if without then "Swap it in" else "Set it in the circle", okAdd, whyAdd, function()
						show(ask("fgEnchant", { gear = w.gear, key = c.key, replaceId = without }), "enchant", { socket = at, color = col, lv = lv, slots = slots, line = "It is done and paid. The stone comes down." })
					end)
				end
			end
		end
		if not picked then
			say(foot, "PickOne", "Pick one to see what it takes.", 14, C.sub)
		end
	end

	-- ── CRAFT ──
	local CATS = { { "weapon", "Weapons" }, { "armor", "Armor" }, { "charm", "Accessories" }, { "scroll", "Scrolls" }, { "part", "Parts" } }
	local function isPick(kind: string, id: any): boolean
		return pick ~= nil and pick.kind == kind and pick.id == id
	end
	local function choose(kind: string, id: any)
		pick, armed = { kind = kind, id = id }, nil
		render()
	end
	local function craftPage()
		segments({ { "recipes", "Recipes" }, { "crystals", "Crystals" }, { "scrolls", "Scrolls" }, { "work", "Work" } }, part.craft, function(id)
			part.craft, pick = id, nil
			render()
		end)
		if part.craft == "work" then
			say(body, "Actions", string.format("%d action%s left this year. You have %d frames and %d lenses.", view.actions or 0, if view.actions == 1 then "" else "s", view.frames or 0, view.lenses or 0), 14, C.sub)
			for _, j in { { "frames", "Shape frames", "Strength" }, { "lenses", "Polish lenses", "Intelligence" } } do
				row({ name = "Job_" .. j[1], title = j[2], sub = "One action: 2 million won and 2 parts, 3 at 60 " .. j[3], selected = isPick("job", j[1]), onClick = function()
					choose("job", j[1])
				end })
				if isPick("job", j[1]) then
					primary("Work the shift", (view.actions or 0) > 0, "No actions left this year. Age up for more.", function()
						simple("fgWorkshop", { job = j[1] })
					end)
				end
			end
			Kit.section(body, "Blueprints", order())
			for _, r in view.recipes or {} do
				row({ name = "Blueprint_" .. r.base, title = r.name, sub = string.format("%d frames, %d lenses, %s", r.frames, r.lenses, if r.elite then "48 crystals and 2 S cores" else "6 crystals"), selected = isPick("blueprint", r.base), onClick = function()
					choose("blueprint", r.base)
				end })
				if isPick("blueprint", r.base) then
					local short = (view.frames or 0) < r.frames or (view.lenses or 0) < r.lenses or (view.crystals or 0) < (if r.elite then 48 else 6)
					primary("Build it", not short, "You are short of parts. Work a shift for frames and lenses; Gates give crystals.", function()
						simple("fgWorkshop", { job = r.base })
					end)
				end
			end
			if not pick then
				say(foot, "PickOne", "Three clears and 60 Strength or Intelligence make two-star gear.", 13, C.faint)
			end
			return
		end
		if not craft then
			Kit.ask({ parent = body, order = order(), key = "forge/craft", shape = "rows", count = 4, closed = function()
				return mode ~= "craft" or craft ~= nil or not root.Parent
			end, ask = function(): (any, any)
				local res, why = Kit.good(call("crView", nil))
				return res and res.craft, why
			end, show = function(c, old)
				craft = c
				render()
				if old then
					craft = nil -- (from before: the newest is on its way)
				end
			end })
			return
		end
		if part.craft == "crystals" then
			for _, r in craft.crystals or {} do
				local got = {}
				for g = 1, 6 do
					if (r.n[g] or 0) > 0 then
						table.insert(got, string.format("%s %d", LETTERS[g], r.n[g]))
					end
				end
				local dot = new("Frame", { Name = "Dot", BackgroundColor3 = Color3.fromRGB(r.color[1], r.color[2], r.color[3]), BorderSizePixel = 0, Rotation = 45, Size = UDim2.fromOffset(12, 12) })
				row({ name = "Crystal_" .. r.kind, icon = dot, title = r.name, sub = if #got > 0 then table.concat(got, "   ") else "From " .. tostring(r.from), selected = isPick("crystal", r.kind), onClick = function()
					choose("crystal", r.kind)
				end })
				if isPick("crystal", r.kind) then
					say(foot, "From", "From " .. tostring(r.from) .. ".", 13, C.sub)
					local ratio = craft.ratio or 4
					local some = 0
					for g = 5, 1, -1 do
						local times = (r.n[g] or 0) // ratio
						if times > 0 and some < 2 then
							some += 1
							local row2 = { { name = "Refine" .. g, text = string.format("%d %s to 1 %s", ratio, LETTERS[g], LETTERS[g + 1]), style = "secondary", onClick = function()
								simple("crRefine", { kind = r.kind, grade = g })
							end } }
							if times > 1 then
								table.insert(row2, { name = "RefineAll" .. g, text = string.format("%d %s to %d %s", times * ratio, LETTERS[g], times, LETTERS[g + 1]), style = "secondary", onClick = function()
									simple("crRefine", { kind = r.kind, grade = g, n = times })
								end })
							end
							second(foot, row2)
						end
					end
					if some > 0 then
						say(foot, "RefineNote", "There is a small fee. A higher grade works where a lower one is asked.", 13, C.faint)
					else
						say(foot, "NoRefine", string.format("Refining turns %d of one grade into 1 of the next.", craft.ratio or 4), 13, C.faint)
					end
				end
			end
			return
		end
		if part.craft == "scrolls" then
			if #(craft.scrolls or {}) == 0 then
				Kit.empty(body, "Your scrolls go here. They are made under Recipes.", order(), { "See the recipes", function() part.craft = "recipes" render() end })
			end
			for _, sc in craft.scrolls or {} do
				row({ name = "Scroll_" .. sc.id, title = sc.name, sub = sc.line, value = "x" .. sc.n, selected = isPick("scroll", sc.id), onClick = function()
					choose("scroll", sc.id)
				end })
				if isPick("scroll", sc.id) then
					primary("Use it", sc.ok, sc.why, function()
						simple("crUse", { id = sc.id })
					end, false)
				end
			end
			for _, b in craft.buffs or {} do
				say(body, "Buff", string.format("Working on you: %s, %d Gate%s left", b.name, b.gates or 1, if (b.gates or 1) == 1 then "" else "s"), 13, C.good)
			end
			return
		end
		say(body, "CraftsLeft", string.format("%d of %d crafts left this year.", craft.left or 0, craft.cap or 0), 14, C.sub)
		-- (what can be made now comes first)
		local ready = 0
		for _, r in craft.recipes or {} do
			if r.ok then
				ready += 1
			end
		end
		local function recipe(r: any)
			row({ name = "Recipe_" .. r.id, title = r.name, sub = r.line or tostring(r.needs), value = if r.ok then "Ready" else nil, valueColor = C.good, selected = isPick("recipe", r.id), onClick = function()
				choose("recipe", r.id)
			end })
			if isPick("recipe", r.id) then
				say(foot, "Needs", "Takes " .. tostring(r.needs) .. "." .. (if r.parts then string.format(" The %d missing part%s are made on the way.", r.parts, if r.parts == 1 then "" else "s") else ""), 14, C.text)
				primary("Craft it", r.ok, (r.missing or {})[1], function()
					local res = ask("crCraft", { id = r.id })
					if res then
						note(res.toast or res.error, res.ok)
						if res.ok then
							Motion.sound("unlock")
							stage.flash()
						end
					end
					render()
				end, false)
			end
		end
		if ready > 0 then
			Kit.section(body, "You can make these now", order())
			for _, r in craft.recipes or {} do
				if r.ok then
					recipe(r)
				end
			end
		end
		for _, cat in CATS do
			local some = false
			for _, r in craft.recipes or {} do
				if r.cat == cat[1] and not r.ok then
					if not some then
						some = true
						Kit.section(body, cat[2], order())
					end
					recipe(r)
				end
			end
		end
		if not pick then
			say(foot, "PickOne", "Pick something to see what it takes.", 14, C.sub)
		end
	end

	-- ── SHOP ──
	local CLASS_NAMES = { fighter = "Fighter", mage = "Mage", assassin = "Assassin", tanker = "Tanker", ranger = "Ranger", healer = "Healer" }
	local function grid(): Frame
		-- (as many as fit, and they fill the row)
		local room = math.floor(Kit.sizeOf(body).X) - 32
		local cols = math.max(3, math.floor((room + 8) / 84))
		local cell = math.floor((room - 8 * (cols - 1)) / cols)
		return new("Frame", { Name = "Stock", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order(), ZIndex = Z + 13, Parent = body }, {
			new("UIGridLayout", { CellSize = UDim2.fromOffset(cell, cell), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
	end
	local function tile(host: Instance, r: any, letter: string?, line: string, warn: boolean, onClick: () -> ()): TextButton
		local rar = ItemPreview.rarity(r.stars or 1, r.shiny)
		local t, picture = Kit.itemTile({ parent = host, name = "Item_" .. r.id, size = 84, order = order(), zIndex = Z + 13, color = rar.color, letter = letter, note = line, warn = warn, selected = pick ~= nil and pick.id == r.id, onClick = onClick })
		ItemPreview.lazy(picture, r.id, { size = UDim2.fromScale(1, 1), frame = false, tag = false, spin = false, zIndex = Z + 14 })
		return t
	end
	local function shopPage()
		segments({ { "buy", "Buy" }, { "sell", "Sell" }, { "materials", "Materials" } }, part.shop, function(id)
			part.shop, pick, armed = id, nil, nil
			render()
		end)
		if part.shop == "materials" then
			local sup = view.supply
			if not sup then
				Kit.empty(body, "She has no crystals or cores left this year. Gates have both.", order(), "gate")
				return
			end
			say(body, "Supplies", string.format("Dearer than a Gate gives them. This year she still has %d crystals and %d cores.", sup.crystalsLeft, sup.coresLeft), 14, C.sub)
			for _, k in { 1, 5, 20 } do
				local price = sup.crystal * k
				local ok = sup.crystalsLeft >= k and (view.money or 0) >= price
				row({ name = "Supply_" .. k, title = string.format("%d mana crystal%s", k, if k == 1 then "" else "s"), value = cashShort(price), valueColor = C.money, selected = isPick("crystals", k), onClick = function()
					choose("crystals", k)
				end })
				if isPick("crystals", k) then
					primary("Buy for " .. cash(price), ok, if sup.crystalsLeft < k then "She has no more this year. Gates give them." else "You need " .. cash(price) .. ".", function()
						simple("fgSupply", { kind = "crystals", n = k })
					end)
				end
			end
			for _, c in sup.cores or {} do
				row({ name = "Core_" .. c.grade, title = c.grade .. "-rank monster core", value = cashShort(c.price), valueColor = C.money, selected = isPick("core", c.gradeN), onClick = function()
					choose("core", c.gradeN)
				end })
				if isPick("core", c.gradeN) then
					primary("Buy for " .. cash(c.price), sup.coresLeft > 0 and (view.money or 0) >= c.price, if sup.coresLeft <= 0 then "She has no more this year. Every Gate's boss carries one." else "You need " .. cash(c.price) .. ".", function()
						simple("fgSupply", { kind = "core", grade = c.gradeN })
					end)
				end
			end
			return
		end
		if part.shop == "sell" then
			if #(view.sell or {}) == 0 then
				Kit.empty(body, "Weapons you could sell go here.", order(), { "See what she has", function() part.shop = "buy" render() end })
				return
			end
			say(body, "SellNote", "The workshop pays about a third of what a weapon is worth. The Auction House can pay more.", 14, C.sub)
			local g = grid()
			for _, r in view.sell do
				tile(g, r, nil, if r.inHand then "in hand" else cashShort(r.pay), false, function()
					choose("sell", r.id)
				end)
				if isPick("sell", r.id) then
					say(foot, "WeaponName", plainName(r.name) .. "  " .. string.rep(STAR, r.stars or 1), 17, C.text, F.title)
					say(foot, "Pay", "The workshop pays " .. cash(r.pay) .. ".", 14, C.sub)
					primary(if armed == r.id then "Sure? It is gone for good" else "Sell it", r.enabled, r.reason, function()
						if armed ~= r.id then
							armed = r.id
							render()
							return
						end
						simple("fgSell", { id = r.id })
						pick = nil
						render()
					end)
				end
			end
			if not pick then
				say(foot, "PickOne", "Pick one to see what it brings.", 14, C.sub)
			end
			return
		end
		local mine = view.class
		if mine then
			segments({ { "mine", CLASS_NAMES[mine] or mine }, { "all", "Every class" } }, if everyClass then "all" else "mine", function(id)
				everyClass, pick = id == "all", nil
				render()
			end)
		end
		local g = grid()
		local shown = 0
		for _, r in view.shop or {} do
			if everyClass or not mine or r.class == mine then
				shown += 1
				tile(g, r, r.grade, if r.owned then "yours" else cashShort(r.price), r.enabled == false and not r.owned, function()
					choose("buy", r.id)
				end)
				if isPick("buy", r.id) then
					local w = nil
					for _, q in view.weapons do
						if q.equipped then
							w = q
						end
					end
					say(foot, "WeaponName", plainName(r.name) .. "  " .. string.rep(STAR, r.stars or 1), 17, C.text, F.title)
					say(foot, "Facts", string.format("%s-grade %s, %s%s", r.grade or "?", string.lower(r.family or "weapon"), if r.class then "for a " .. (CLASS_NAMES[r.class] or r.class) else "for anyone", if r.shelf then ". Only this year" else ""), 13, C.sub)
					local a, b = w and w.stats, Fg and Fg.stats(r.id)
					if b then
						if a then
							say(foot, "Compare", string.format('Power <font color="%s">%s</font>, yours %s', hex(if b.power >= a.power then C.good else C.crimsonHi), num(b.power), num(a.power)), 14, C.text, F.uiBold)
						else
							say(foot, "Compare", "Power " .. num(b.power), 14, C.text, F.uiBold)
						end
					end
					-- (bought: the same button puts it in your hand)
					if not (r.owned and equip(find(r.id), true)) then
						primary("Buy for " .. cash(r.price), r.enabled, r.reason, function()
							simple("fgBuy", { id = r.id })
						end)
					end
				end
			end
		end
		if shown == 0 then
			Kit.empty(body, "No weapon for your class this year.", order(), if mine and not everyClass then { "Show every class", function() everyClass = true render() end } else "gate")
		elseif not pick then
			say(foot, "PickOne", if bare then "Pick one to see what it does." else "Pick one: it goes on the anvil, beside yours.", 14, C.sub)
		end
	end

	-- ── HOW IT WORKS ──
	local function helpPage()
		say(body, "Weapon", "How the forge works", 22, C.text, F.title)
		for _, t in {
			{ "Nothing here can fail", "You see what a step takes and what it gives. Pay it, and it is done." },
			{ "Stars", "Five of them. Each makes the weapon stronger and opens one enchant slot. A shiny weapon has one slot more." },
			{ "Enchants", "One of each, levels I to V. Some make a pair that does more. One great enchant a weapon: strong, with a price in the fight." },
			{ "Crystals and cores", "Every Gate gives crystals. Its boss carries a core. The first star and enchant levels I and II need no core." },
			{ "Weapon levels", "A weapon grows with use, up to level 20. Strikes in time at the anvil help a little." },
			{ "Where", "The smith on Market Street, a stall in every city, or a forge of your own." },
		} do
			say(body, "HelpHead", t[1], 14, C.accentHi, F.uiBold)
			say(body, "HelpText", t[2], 14, C.sub)
		end
		primary("Back to the anvil", true, nil, function()
			mode = "forge"
			tabs.set("forge")
			render()
		end, false)
	end

	-- ── the strip of your weapons ──
	local stripKey = ""
	local tiles: { [string]: any } = {}
	local function renderStrip()
		local ids = {}
		for _, w in view.weapons or {} do
			table.insert(ids, w.gear)
		end
		local key = table.concat(ids, ",") .. (if wide then "w" else "t") .. (if pageH < 520 then "s" else "")
		if key ~= stripKey then
			stripKey = key
			tiles = {}
			empty(strip)
			local px = if wide and pageH >= 520 then 80 else 54
			for i, w in view.weapons or {} do
				local rar = ItemPreview.rarity(w.stars or 1, w.shiny)
				local t, picture = Kit.itemTile({ parent = strip, name = "Weapon_" .. i, size = px, order = i, zIndex = Z + 12, color = rar.color, letter = w.grade, note = if px >= 80 and w.equipped then "in hand" else nil, onClick = function()
					if stage.busy() then
						return
					end
					chosen, socket, family, picked, swapping, armed, pick = w.gear, nil, nil, nil, false, nil, nil
					if mode == "shop" or mode == "craft" or mode == "help" then
						mode = "forge"
						part.forge = "weapon"
						tabs.set("forge")
					end
					render()
				end })
				ItemPreview.lazy(picture, w.gear, { size = UDim2.fromScale(1, 1), frame = false, tag = false, spin = false, zIndex = Z + 13 })
				tiles[w.gear] = { t, rar.color }
			end
		end
		for id, t in tiles do
			Kit.pickTile(t[1], id == chosen, t[2])
		end
	end

	-- ── drawing it all ──
	local lastPage = ""
	renderFoot = function()
		empty(foot)
	end
	-- (UI/Kit ask: soft shapes while it comes, a line when it is slow, TRY AGAIN when it doesn't)
	local asking = Kit.ask({ parent = body, key = "forge", shape = "rows", count = 5, go = false, closed = function()
		return not root.Parent
	end, ask = function(): (any, any)
		local res, why = Kit.good(call("fgOpen", nil))
		return res and res.forge, why
	end, show = function(v)
		view = v
		render()
	end })
	render = function()
		if not root.Parent or stage.busy() then
			return
		end
		if not view then
			return -- (what is coming stands there)
		end
		local page = mode .. "|" .. tostring(part[mode]) .. "|" .. tostring(family) .. "|" .. tostring(socket) .. "|" .. tostring(swapping)
		local keep = if page == lastPage then body.CanvasPosition else Vector2.zero
		lastPage = page
		empty(body)
		empty(foot)
		n = 0
		local want, none = mode == "enchant" and family ~= nil or mode == "shop", #(view.weapons or {}) == 0
		if want ~= tight or none ~= bare then
			tight, bare = want, none
			place()
		end
		if not chosen or not find(chosen) then
			chosen = nil
			for _, w in view.weapons or {} do
				if w.equipped or not chosen then
					chosen = w.gear
				end
			end
		end
		purse.Text = string.format('%s    <font color="%s">%s crystals</font>', cash(view.money), hex(CRYSTAL), num(view.crystals))
		stage.setPlace(view.tier or 2, if view.mine then view.look else FPlace and FPlace.SMITH.look, not view.mine)
		-- (the wall behind: what she sells; at your own forge, your own)
		local hang = {}
		if view.mine then
			for _, w in view.weapons or {} do
				if not w.equipped then
					table.insert(hang, w.gear)
				end
			end
		else
			-- (her finest first; of the same grade, what your class uses)
			local rows = {}
			for _, r in view.shop or {} do
				if not r.owned then
					table.insert(rows, r)
				end
			end
			table.sort(rows, function(a, b)
				if (a.rank or 0) ~= (b.rank or 0) then
					return (a.rank or 0) > (b.rank or 0)
				end
				if (a.class == view.class) ~= (b.class == view.class) then
					return a.class == view.class
				end
				return a.id < b.id
			end)
			for i, r in rows do
				hang[i] = r.id
			end
		end
		stage.wall(hang)
		if mode == "enchant" then
			enchantPage()
		elseif mode == "craft" then
			craftPage()
		elseif mode == "shop" then
			shopPage()
		elseif mode == "help" then
			helpPage()
		else
			forgePage()
		end
		-- the picture
		local w = find(chosen)
		if mode == "enchant" and w then
			stage.sockets(w.enchants, w.slots or 1, math.min(socket or 1, #(w.enchants or {}) + 1), onSocket)
			stage.scene("circle")
			stage.weapon(chosen)
			-- (the place takes the colour of the enchant you look at)
			local on = (w.enchants or {})[socket or 0]
			local tint = nil
			for _, c in view.catalog or {} do
				if picked and c.key == picked then
					tint = c.color
				end
			end
			if not tint and not family and on and not swapping then
				tint = on.color
			end
			stage.tint(tint and WeaponCard.rgb(tint) or nil)
		else
			stage.scene(if mode == "enchant" then "circle" else "forge")
			if mode == "enchant" then
				stage.sockets({}, 3, 1, function() end)
			end
			stage.weapon(if mode == "shop" and pick and (pick.kind == "buy" or pick.kind == "sell") then pick.id else chosen or SAMPLE)
		end
		speak()
		renderStrip()
		fitBody()
		body.CanvasPosition = keep
	end

	tabs = Kit.tabs({ parent = head, name = "Tabs", bg = C.panel, zIndex = Z + 13, items = { { "forge", "FORGE" }, { "enchant", "ENCHANT" }, { "craft", "CRAFT" }, { "shop", "SHOP" }, { "help", "?" } }, at = "forge", onPick = function(id)
		if stage.busy() then
			stage.skip()
		end
		mode, pick, armed = id, nil, nil
		render()
	end })
	place()
	Kit.onChange(root, "AbsoluteSize", function()
		place()
		if view then
			renderStrip()
		end
	end)
	Kit.onChange(foot, "AbsoluteSize", fitBody)
	Motion.enter(panel, 0.98)
	if first then
		asking.set(first)
	else
		asking.go()
		-- (a slow answer: the page has its name and the smith is at her anvil, not a black hole over the words)
		purse.Text = string.format('<font color="%s">The Forge</font>', hex(C.text))
		task.delay(0.8, function()
			if view == nil and open and open.root == root then
				pcall(function()
					stage.setPlace(2, FPlace and FPlace.SMITH.look, true)
					stage.scene("forge")
					stage.weapon(SAMPLE)
				end)
			end
		end)
	end
	-- (the names this screen's parts had before still open the right page)
	local OLD = { weapon = { "forge", "weapon" }, armor = { "forge", "armour" }, list = { "forge", "weapon" }, workshop = { "craft", "work" }, buy = { "shop", "buy" }, sell = { "shop", "sell" }, rules = { "help" } }
	return {
		stage = stage,
		select = function(gear: string)
			chosen, socket, picked, family, swapping = gear, nil, nil, nil, false
			render()
		end,
		-- an enchant picked for the free slot (by its key), or a row on a CRAFT / SHOP page (kind, id)
		pick = function(key: string?, id: any?)
			if id ~= nil then
				choose(key :: string, id)
				return
			end
			mode, picked = "enchant", key
			tabs.set("enchant")
			local e = key and string.match(key, "^(%a+)")
			family = e and Ench and Ench.familyOf[e] and Ench.familyOf[e].id or nil
			render()
		end,
		socket = onSocket,
		tab = function(id: string)
			local t = OLD[id] or { id }
			mode, pick = t[1], nil
			if t[2] then
				part[t[1]] = t[2]
			end
			tabs.set(mode)
			render()
		end,
	}
end

return ForgeUI
