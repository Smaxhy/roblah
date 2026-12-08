--[[
	WEAPON CARDS (BitLeveling, v0.20): the bits every weapon card shows, wherever it is (the
	Market, the Forge, the YOU tab's gear page): its stars, SHINY, and its enchants as small
	chips in each enchant's colour ("KEEN III", "FIRE INFUSION II").
		WeaponCard.enchantsOf(gearId)        the enchants in a gear id, as views (nil-safe)
		WeaponCard.chips(parent, list, opts) a row of chips (list: views with name, color)
		WeaponCard.stars(n, shiny)           "★★" plus a SHINY tag, as rich text
	Reads Hunter/Weapons from ReplicatedStorage.LifeSim when it's there (it always is in game).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local WeaponCard = {}

local weaponsModule: any = nil
local function weapons(): any
	if weaponsModule == nil then
		weaponsModule = false
		pcall(function()
			local shared = ReplicatedStorage:FindFirstChild("LifeSim")
			local hunter = shared and shared:FindFirstChild("Hunter")
			local m = hunter and hunter:FindFirstChild("Weapons")
			if m then
				weaponsModule = require(m :: any)
			end
		end)
	end
	return weaponsModule or nil
end
WeaponCard.weapons = weapons
-- (and Hunter/Forge: the Forge screen previews a picked enchant's numbers with it)
local forgeModule: any = nil
function WeaponCard.forge(): any
	if forgeModule == nil then
		forgeModule = false
		pcall(function()
			local shared = ReplicatedStorage:FindFirstChild("LifeSim")
			local hunter = shared and shared:FindFirstChild("Hunter")
			local m = hunter and hunter:FindFirstChild("Forge")
			if m then
				forgeModule = require(m :: any)
			end
		end)
	end
	return forgeModule or nil
end

local function rgb(t: any): Color3
	if typeof(t) == "Color3" then
		return t
	end
	if type(t) == "table" then
		return Color3.fromRGB(t[1] or 255, t[2] or 255, t[3] or 255)
	end
	return C.text
end
WeaponCard.rgb = rgb

-- the enchants of a gear id: { { key, id, lv, name, desc, color } } (empty when it has none)
function WeaponCard.enchantsOf(gearId: string?): { any }
	local W = weapons()
	if not W or type(gearId) ~= "string" or not string.find(gearId, "+", 1, true) then
		return {}
	end
	local base, _, _, list = W.parse(gearId)
	if not base then
		return {}
	end
	local E = W.Enchants
	local out = {}
	for _, e in E.sorted(list) do
		table.insert(out, { key = E.key(e), id = e.id, lv = e.lv, name = E.name(e), desc = E.describe(e), color = E.color(e) })
	end
	return out
end

function WeaponCard.stars(n: number?, shiny: boolean?): string
	return string.format('<font color="#ffc85a">%s</font>%s', string.rep("★", math.clamp(n or 1, 1, 3)), if shiny then '  <font color="#ffc85a"><b>SHINY</b></font>' else "")
end

-- a row of enchant chips. opts: { size = text size (11), order, position, name }
function WeaponCard.chips(parent: Instance, list: { any }?, opts: any?): Frame?
	opts = opts or {}
	if not list or #list == 0 then
		return nil
	end
	local row = new("Frame", {
		Name = opts.name or "Enchants",
		BackgroundTransparency = 1,
		Size = opts.size or UDim2.new(1, 0, 0, 18),
		Position = opts.position,
		LayoutOrder = opts.order or 0,
		ClipsDescendants = true,
		Parent = parent,
	}, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }),
	})
	local chips = {}
	for i, e in list do
		local col = rgb(e.color)
		chips[i] = new("TextLabel", {
			Name = "Enchant_" .. tostring(e.key or e.id or i),
			LayoutOrder = i,
			BackgroundColor3 = col:Lerp(Color3.new(0, 0, 0), 0.78),
			BackgroundTransparency = 0.1,
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = string.upper(e.name or e.id or "?"),
			TextColor3 = col:Lerp(Color3.new(1, 1, 1), 0.2),
			FontFace = F.displayMed,
			TextSize = opts.textSize or 11,
			Parent = row,
		}, { Kit.corner(4), Kit.padding(0, 6, 0, 6), Kit.stroke(col, 1, 0.45) })
	end
	-- (more chips than room: the ones that fit whole, then "+2" for the rest, never one cut in half)
	local more = new("TextLabel", {
		Name = "More",
		LayoutOrder = #list + 1,
		BackgroundColor3 = C.panelHi,
		BackgroundTransparency = 0.1,
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = "+" .. tostring(#list),
		TextColor3 = C.sub,
		FontFace = F.displayMed,
		TextSize = opts.textSize or 11,
		Visible = false,
		Parent = row,
	}, { Kit.corner(4), Kit.padding(0, 5, 0, 5) })
	local function fit()
		if not (Kit.alive and Kit.alive(row)) then
			return
		end
		local room = Kit.measure(row, "AbsoluteSize").X
		if room <= 1 then
			return
		end
		local gap, x, shown = 4, 0, 0
		local moreW = Kit.widthOf(more) + gap
		for i, chip in chips do
			local w = Kit.widthOf(chip)
			local tail = if i < #chips then moreW else 0
			if x + w + tail > room and i > 1 then
				break
			end
			shown, x = i, x + w + gap
		end
		for i, chip in chips do
			if chip.Visible ~= (i <= shown) then
				chip.Visible = i <= shown
			end
		end
		local left = #chips - shown
		if more.Visible ~= (left > 0) then
			more.Visible = left > 0
		end
		more.Text = "+" .. tostring(left)
	end
	Kit.onChange(row, "AbsoluteSize", fit)
	local layout = row:FindFirstChildOfClass("UIListLayout")
	if layout then
		Kit.onChange(layout, "AbsoluteContentSize", fit)
	end
	task.defer(fit)
	return row
end

return WeaponCard
