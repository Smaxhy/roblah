--[[
	WEAPON CARDS (BitLeveling, v0.20): the bits every weapon card shows, wherever it is (the
	Market, the Forge, the YOU tab's gear page): its stars, SHINY, and its enchants as small
	chips in each enchant's colour ("KEEN III", "FIRE INFUSION II").
		WeaponCard.enchantsOf(gearId)        the enchants in a gear id, as views (nil-safe)
		WeaponCard.chips(parent, list, opts) a row of chips (list: views with name, color)
		WeaponCard.stars(n, shiny)           "★★" plus a SHINY tag, as rich text
		WeaponCard.buffOf(gearId)            a weapon's buff (Hunter/WeaponBuffs): { id, name, text, kind }
		WeaponCard.buffLine(parent, buff, o) the buff as one row: a mark for its kind, its name in
		                                     gold, then its one short line (it wraps, never cuts)
		WeaponCard.winged(gearId)            one of THE SYSTEM's six: what it does with the Arch Monarch's
		                                     wings, as another such row (nil for any other weapon)
		WeaponCard.withoutBuff(effect, buff) an effect line with the buff's own words taken out
		                                     (for a card that shows the buff line under it)
		WeaponCard.fightsWith(gearId)        how the weapon fights, in a few words ("Long thrusts,
		                                     reach 13") from Hunter/WeaponGrips
		WeaponCard.compare(gearId, wornId)   its power against the weapon in your hand: a line and
		                                     whether it's better (true), worse (false) or level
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
	return string.format('<font color="' .. Kit.tone.money .. '">%s</font>%s', string.rep("★", math.clamp(n or 1, 1, 5)), if shiny then ' <font color="' .. Kit.tone.money .. '"><b>SHINY</b></font>' else "")
end

-- ── buffs: a weapon's own signature effect, as one short line ──
-- the buff of a gear id (nil for none, or for something that isn't a weapon)
function WeaponCard.buffOf(gearId: string?): any?
	local W = weapons()
	if not W or type(W.buffFor) ~= "function" or type(gearId) ~= "string" then
		return nil
	end
	local ok, b = pcall(W.buffFor, gearId)
	if not ok or type(b) ~= "table" or type(b.name) ~= "string" then
		return nil
	end
	return { id = b.id, name = b.name, text = b.text or "", kind = b.kind }
end

-- THE SYSTEM's weapons (the ones above S: Hunter/Measure/Arms) and the Arch Monarch belong together: one row that says so
function WeaponCard.winged(gearId: string?): any?
	local W = weapons()
	if not W or type(gearId) ~= "string" then
		return nil
	end
	local ok, row = pcall(function(): any
		local w = W.byId[W.parse(gearId)]
		if not w or not w.over then
			return nil
		end
		local Hunter = (ReplicatedStorage :: any):FindFirstChild("LifeSim"):FindFirstChild("Hunter")
		local card = (require(Hunter:FindFirstChild("ArchMonarch")) :: any).MERGE.card
		return { id = "winged", name = card[1], text = card[2], kind = "winged" }
	end)
	return if ok then row else nil
end

-- each kind's mark and colour (plain marks every font has; no emoji)
local BUFF_MARK: { [string]: { any } } = {
	nova = { "*", Theme.tint.orange },
	chain = { "→", Theme.tint.blue },
	mark = { "◆", Theme.tint.violet },
	lifesteal = { "♥", Theme.tint.red },
	echo = { "≈", Theme.tint.teal },
	execute = { "×", Theme.tint.red },
	finisher = { "▶", Theme.tint.gold },
	ward = { "■", Theme.tint.blue },
	haste = { "»", Theme.tint.gold },
	crit = { "★", Theme.tint.gold },
	mana = { "●", Theme.tint.mana },
	fury = { "▲", Theme.tint.orange },
	precision = { "◇", Theme.tint.text },
	winged = { "◆", Theme.tint.gold },
}
local BUFF_DEFAULT = { "*", Theme.tint.gold }
WeaponCard.BUFF_MARK = BUFF_MARK

local function esc(s: string): string
	return (string.gsub(string.gsub(string.gsub(s, "&", "&amp;"), "<", "&lt;"), ">", "&gt;"))
end

-- an effect line without the buff's own words (the catalogue adds " Name: text" at its end)
function WeaponCard.withoutBuff(effect: string?, buff: any?): string
	local e = effect or ""
	if type(buff) ~= "table" or type(buff.name) ~= "string" then
		return e
	end
	local tail = " " .. buff.name .. ": " .. (buff.text or "")
	local at = string.find(e, tail, 1, true)
	if at then
		e = string.sub(e, 1, at - 1) .. string.sub(e, at + #tail)
	end
	return e
end

-- the buff as one row: [mark] Name: its line. opts: { order, position, size (its width; the
-- height follows the words), textSize (12, never under 11), lead (words before the name, e.g.
-- "Forging to ★★★ adds"), nameOnly (just the mark and the name: a small card), color (the
-- line's colour), zIndex, name }
function WeaponCard.buffLine(parent: Instance, buff: any?, opts: any?): Frame?
	opts = opts or {}
	if type(buff) ~= "table" or type(buff.name) ~= "string" then
		return nil
	end
	local mark = BUFF_MARK[buff.kind or ""] or BUFF_DEFAULT
	local col: Color3 = mark[2]
	local ts = math.max(11, opts.textSize or 12)
	local markW = ts + 6
	local width: UDim2 = opts.size or UDim2.new(1, 0, 0, 0)
	local z = opts.zIndex or 1
	local row = new("Frame", {
		Name = opts.name or "Buff",
		BackgroundTransparency = 1,
		Size = UDim2.new(width.X.Scale, width.X.Offset, 0, markW),
		AutomaticSize = Enum.AutomaticSize.Y,
		Position = opts.position,
		LayoutOrder = opts.order or 0,
		ZIndex = z,
		Parent = parent,
	})
	new("TextLabel", {
		Name = "Mark",
		BackgroundColor3 = col:Lerp(Color3.new(0, 0, 0), 0.75),
		BackgroundTransparency = 0.1,
		Size = UDim2.fromOffset(markW, markW),
		Text = mark[1],
		TextColor3 = col,
		FontFace = F.uiBold,
		TextSize = math.max(12, ts - 1),
		ZIndex = z,
		Parent = row,
	}, { Kit.corner(5), Kit.stroke(col, 1, 0.5) })
	local lead = if type(opts.lead) == "string" and opts.lead ~= "" then esc(opts.lead) .. " " else ""
	local text = if opts.nameOnly then "" else esc(buff.text or "")
	new("TextLabel", {
		Name = "Words",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(markW + 6, 3),
		Size = UDim2.new(1, -(markW + 6), 0, ts),
		AutomaticSize = Enum.AutomaticSize.Y,
		RichText = true,
		TextWrapped = true,
		Text = string.format('%s<font color="' .. Kit.tone.money .. '"><b>%s</b></font>%s', lead, esc(buff.name), if text ~= "" then ": " .. text else ""),
		TextColor3 = opts.color or C.sub,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		FontFace = F.uiMedium,
		TextSize = ts,
		ZIndex = z,
		Parent = row,
	})
	return row
end

-- a row of enchant chips. opts: { size = text size (11), order, position, name, room (the
-- row's width in pixels when the caller knows it: the fit works from it before layout) }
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
			TextSize = opts.textSize or 12,
			Parent = row,
		}, { Kit.corner(5), Kit.padding(0, 6, 0, 6), Kit.stroke(col, 1, 0.45) })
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
		TextSize = opts.textSize or 12,
		Visible = false,
		Parent = row,
	}, { Kit.corner(5), Kit.padding(0, 5, 0, 5) })
	local function fit()
		if not (Kit.alive and Kit.alive(row)) then
			return
		end
		local room = Kit.measure(row, "AbsoluteSize").X
		if room <= 1 then
			room = tonumber(opts.room) or 0
		end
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

-- ── (v-grips) how a weapon fights, and how it measures up to the one in your hand ──
local gripsModule: any = nil
local function grips(): any
	if gripsModule == nil then
		gripsModule = false
		pcall(function()
			local shared = ReplicatedStorage:FindFirstChild("LifeSim")
			local hunter = shared and shared:FindFirstChild("Hunter")
			local m = hunter and hunter:FindFirstChild("WeaponGrips")
			if m then
				gripsModule = require(m :: any)
			end
		end)
	end
	return gripsModule or nil
end
WeaponCard.grips = grips
local M1_WORDS = {
	slash = "Sword slashes", cleave = "Big two-handed swings", chop = "Heavy chops", smash = "Overhead smashes",
	thrust = "Long thrusts", lance = "Long charging thrusts", polearm = "Wide sweeps and thrusts", stab = "Fast stabs",
	dual = "Quick two-blade combos", punch = "Punches", lash = "Lashes", bash = "Shield bashes", shot = "Shoots arrows",
	throw = "Throws", cast = "Casts magic bolts", gust = "Wind gusts", heal = "Heals you and allies nearby",
}
WeaponCard.M1_WORDS = M1_WORDS
function WeaponCard.fightsWith(gearId: string?): string?
	local W, G = weapons(), grips()
	if not (W and G and type(gearId) == "string") then
		return nil
	end
	local base = W.parse(gearId)
	local def = base and W.byId[base]
	if not def then
		return nil
	end
	local g = G.of(def.family)
	local words = M1_WORDS[g.m1] or "Strikes"
	if g.heal and g.m1 ~= "heal" then
		words ..= ", heals allies"
	end
	if g.ranged then
		return string.format("%s  ·  range %d", words, math.floor((g.range or 80) + 0.5))
	end
	return string.format("%s  ·  reach %d%s", words, math.floor((g.reach or 9) + 0.5), if g.twoHanded then "  ·  two hands" else "")
end
function WeaponCard.compare(gearId: string?, wornId: string?): (string?, boolean?)
	local W = weapons()
	if not (W and type(gearId) == "string") then
		return nil
	end
	local base, stars, shiny, list = W.parse(gearId)
	if not base then
		return nil
	end
	local p = W.shown(base, stars, shiny, list)
	local wb, ws, wsh, wlist = W.parse(wornId)
	if not wb then
		return string.format("Power %s", tostring(p)), true
	end
	local q = W.shown(wb, ws, wsh, wlist)
	local d = p - q
	if d > 0 then
		return string.format("Power %s  ·  %s more than yours", tostring(p), tostring(d)), true
	elseif d < 0 then
		return string.format("Power %s  ·  %s less than yours", tostring(p), tostring(-d)), false
	end
	return string.format("Power %s  ·  same as yours", tostring(p)), nil
end

-- THE NUMBERS THAT MATTER, for a row in a list: { { word, value } }, three at most: its power, what
-- it grows with most, and the most it asks. The rest is a press away
local attributes: any = nil
function WeaponCard.numbers(gearId: string?): { any }
	local W = weapons()
	local out = {}
	pcall(function()
		local base, stars, shiny, list = W.parse(gearId)
		if not base then
			return
		end
		attributes = attributes or require((ReplicatedStorage:FindFirstChild("LifeSim") :: any):FindFirstChild("Hunter"):FindFirstChild("Attributes") :: any)
		table.insert(out, { "Power", tostring(W.shown(base, stars, shiny, list)) })
		local letters, needs = W.scaling(base, stars)
		local first = attributes.order(letters)[1]
		if first then
			table.insert(out, { "Grows with", attributes.NAMES[first] .. " " .. letters[first] })
		end
		local top, most = nil, 0
		for k, n in needs do
			if n > most then
				top, most = k, n
			end
		end
		if top then
			table.insert(out, { "Needs", attributes.NAMES[top] .. " " .. most })
		end
	end)
	return out
end

-- ── (v-grips) the skills a weapon's family brings (Hunter/Abilities: its arts, arts II and
-- techniques), with what opens each: the rank (the move's tier) and the weapon's level ──
local abilitiesModule: any = nil
local function abilities(): any
	if abilitiesModule == nil then
		abilitiesModule = false
		pcall(function()
			local shared = ReplicatedStorage:FindFirstChild("LifeSim")
			local hunter = shared and shared:FindFirstChild("Hunter")
			local m = hunter and hunter:FindFirstChild("Abilities")
			if m then
				abilitiesModule = require(m :: any)
			end
		end)
	end
	return abilitiesModule or nil
end
WeaponCard.abilities = abilities
local SLOT_ORDER = { Q = 1, E = 2, R = 3, T = 4, G = 5 }
-- { { id, name, slot, rank ("D"), wlevel (number?), desc, mastery (bool) } } sorted by what
-- opens first
function WeaponCard.skillsOf(gearId: string?): { any }
	local W, A = weapons(), abilities()
	local out = {}
	if not (W and A and type(gearId) == "string") then
		return out
	end
	local base = W.parse(gearId)
	local def = base and W.byId[base]
	if not def then
		return out
	end
	for _, ab in A.list do
		if ab.family == def.family then
			table.insert(out, {
				id = ab.id, name = ab.name, slot = ab.slot, tier = ab.tier,
				rank = (A.TIER_LETTER and A.TIER_LETTER[ab.tier]) or tostring(ab.tier),
				wlevel = ab.wlevel, desc = ab.desc, mastery = ab.unlock == "sk_weapon_mastery",
			})
		end
	end
	table.sort(out, function(a, b)
		if (a.wlevel or 0) ~= (b.wlevel or 0) then
			return (a.wlevel or 0) < (b.wlevel or 0)
		end
		if a.tier ~= b.tier then
			return a.tier < b.tier
		end
		return (SLOT_ORDER[a.slot] or 9) < (SLOT_ORDER[b.slot] or 9)
	end)
	return out
end

return WeaponCard
