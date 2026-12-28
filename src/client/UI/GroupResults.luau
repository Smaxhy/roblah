--[[
	GROUP RESULTS (BitLeveling): the end of a Gate walked together, Hunter by Hunter. Each one's
	own: what they put down, the damage they dealt, what they found (their own chests, crystals and
	caches: nobody's find is anyone else's), the Hunter XP it came to, and the carry bonus for
	whoever carried someone through. Who was carried says so, with the share they kept; whoever
	pulled out early says that.

	It draws from plain data (server/HunterLive/Dungeon's G.results: the dungeon view's `results`
	at the end, and fx "groupResults" for a Hunter who pulled out) and knows nothing of remotes:

		GroupResults.new(parent, results, { wide = bool, z = ZIndex, order = LayoutOrder }) -> Frame
			results = { { name, userId, rank, kills, dealt, taken, money, chests, crystals,
			              weapons, potions, xp, downs, revives, state, carried? (the share kept,
			              in %), bonus? = { money, carried, xp }, me?, best? = { name, rank },
			              thanks? (they said it, to all) } }
		GroupResults.sorted(results) -> list         the order they're shown in (most damage first)
		GroupResults.key(results) -> string          what the rows say: another one, and they are drawn again

	A wide screen has a column each; a phone two lines a Hunter. client/UI/CombatHud's summary
	uses it when two or more Hunters went in.
]]

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Format = require(script.Parent.Format)

local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local GroupResults = {}

local RANKS = { "E", "D", "C", "B", "A", "S" }
local WHITE = Color3.new(1, 1, 1)
local GOLD = Theme.tint.gold
local HEAL = Theme.tint.green
local WARN = Theme.tint.orange
local DANGER = Theme.tint.red
GroupResults.MAX = 6

local function text(props: any): TextLabel
	local d: any = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		FontFace = F.uiBold,
		TextColor3 = C.text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		RichText = props.RichText,
		Text = "",
	}
	for k, v in props do
		d[k] = v
	end
	return new("TextLabel", d)
end

-- 1200 -> "1,200"; 48200 -> "48.2k"
local function num(n: any): string
	local v = math.floor(tonumber(n) or 0)
	if v >= 10000 then
		return string.format("%.1fk", v / 1000)
	end
	local s = tostring(v)
	local out = string.reverse((string.gsub(string.reverse(s), "(%d%d%d)", "%1,")))
	return (string.gsub(out, "^,", ""))
end
GroupResults.num = num

function GroupResults.sorted(results: { any }): { any }
	local list = {}
	for _, r in results or {} do
		if type(r) == "table" then
			table.insert(list, r)
		end
	end
	table.sort(list, function(a: any, b: any): boolean
		local da, db = tonumber(a.dealt) or 0, tonumber(b.dealt) or 0
		if da ~= db then
			return da > db
		end
		return tostring(a.name) < tostring(b.name)
	end)
	return list
end

function GroupResults.key(results: any): string
	local out = {}
	for _, r in if type(results) == "table" then results else {} do
		local best = type(r.best) == "table" and r.best.name or ""
		table.insert(out, table.concat({ tostring(r.userId), tostring(r.state), tostring(r.thanks), tostring(r.chests), tostring(r.crystals), tostring(r.weapons), tostring(r.xp), tostring(best) }, ","))
	end
	return table.concat(out, "|")
end

-- what they found, in a few words, and whom they helped up ("" when there is nothing to say)
local function found(r: any): string
	local bits = {}
	-- (their best find by its name, in its rank's colour)
	local best = type(r.best) == "table" and r.best or nil
	if best then
		local color = Theme.rankColors[math.clamp(math.floor(tonumber(best.rank) or 1), 1, 6)]
		table.insert(bits, string.format('<font color="#%s">%s</font>', color:Lerp(WHITE, 0.25):ToHex(), Format.escape(tostring(best.name))))
	end
	if (tonumber(r.chests) or 0) > 0 then
		table.insert(bits, string.format("%d chest%s", r.chests, if r.chests == 1 then "" else "s"))
	end
	if (tonumber(r.crystals) or 0) > 0 then
		table.insert(bits, string.format("%d crystal%s", r.crystals, if r.crystals == 1 then "" else "s"))
	end
	if (tonumber(r.weapons) or 0) > (if best then 1 else 0) then
		table.insert(bits, string.format("%d weapon%s", r.weapons, if r.weapons == 1 then "" else "s"))
	end
	local up = tonumber(r.revives) or 0
	return table.concat(bits, ", ") .. (if up > 0 then (if #bits > 0 then " · " else "") .. string.format("helped %d up", up) else "")
end

-- the tags after a name: YOU, CARRIED 25%, PULLED OUT, DOWN; and who isn't there any more, and why
local function tags(r: any): { { string } | any }
	local out = {}
	if r.me then
		table.insert(out, { "YOU", C.accentHi })
	end
	if r.carried then
		table.insert(out, { string.format("CARRIED %d%%", tonumber(r.carried) or 0), GOLD })
	end
	if r.state == "fled" then
		table.insert(out, { "PULLED OUT", WARN })
	elseif r.state == "down" then
		table.insert(out, { "DOWN", DANGER })
	elseif r.state == "fell" then
		table.insert(out, { "FELL", DANGER })
	elseif r.state == "away" then
		table.insert(out, { "LOST CONNECTION", C.sub })
	elseif r.state == "gone" then
		table.insert(out, { "LEFT", C.sub })
	end
	if r.thanks then
		table.insert(out, { "SAYS THANKS", GOLD })
	end
	return out
end

local function chip(parent: Instance, word: string, color: Color3, order: number, z: number)
	new("TextLabel", {
		Name = "Tag",
		BackgroundColor3 = color,
		BackgroundTransparency = 0.78,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(0, 17),
		AutomaticSize = Enum.AutomaticSize.X,
		FontFace = F.title,
		TextSize = 12,
		TextColor3 = color:Lerp(WHITE, 0.25),
		Text = word,
		LayoutOrder = order,
		ZIndex = z,
		Parent = parent,
	}, {
		Kit.corner(5),
		new("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }),
	})
end

-- the carry bonus line, when there is one
local function bonusLine(r: any): string?
	local b = r.bonus
	if type(b) ~= "table" or (tonumber(b.carried) or 0) <= 0 then
		return nil
	end
	return string.format("Carry bonus: carried %d through, +%s, +%s XP", b.carried, Format.money(b.money), num(b.xp))
end

-- a line under the name, indented to the name, that wraps (never cut, never over the next)
local function line(row: Instance, name: string, words: string, size: number, color: Color3, font: Font, order: number, z: number, rich: boolean?)
	local holder = new("Frame", { Name = name .. "Line", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = z, Parent = row }, {
		new("UIPadding", { PaddingLeft = UDim.new(0, 27), PaddingRight = UDim.new(0, 9) }),
	})
	text({ Name = name, RichText = rich == true, Text = words, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, FontFace = font, TextSize = size, TextColor3 = color, TextWrapped = true, TextTruncate = Enum.TextTruncate.None, ZIndex = z, Parent = holder })
end

function GroupResults.new(parent: Instance?, results: { any }, opts: any?): Frame
	local o = opts or {}
	local wide = o.wide ~= false
	local z = o.z or 1
	local list = GroupResults.sorted(results)
	local f = new("Frame", { Name = "GroupResults", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o.order or 0, ZIndex = z }, {
		Kit.list(4),
	})
	-- (the numbers are short: the name and its tags, YOU, CARRIED and PULLED OUT, get the room)
	local COLS = { { "KILLS", 0.08 }, { "DAMAGE", 0.12 }, { "FOUND", 0.11 }, { "XP", 0.11 } }
	local nameW = 1
	for _, c in COLS do
		nameW -= c[2]
	end
	if wide then
		-- the column heads
		local head = new("Frame", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 15), LayoutOrder = 0, ZIndex = z, Parent = f })
		text({ Name = "Hunter", Text = "HUNTER", Size = UDim2.new(nameW, 0, 1, 0), Position = UDim2.fromOffset(10, 0), FontFace = F.title, TextSize = 12, TextColor3 = C.faint, ZIndex = z, Parent = head })
		local x = nameW
		for _, c in COLS do
			text({ Name = c[1], Text = c[1], Position = UDim2.fromScale(x, 0), Size = UDim2.new(c[2], -8, 1, 0), FontFace = F.title, TextSize = 12, TextColor3 = C.faint, TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.None, ZIndex = z, Parent = head })
			x += c[2]
		end
	end
	for i, r in list do
		if i > GroupResults.MAX then
			break
		end
		-- a row is its lines in a column: the name (and, wide, the numbers beside it), then what
		-- they found, then the carry bonus; it grows with them
		local row = new("Frame", {
			Name = "Hunter" .. i,
			BackgroundColor3 = if r.me then C.panelHi else C.panelLo,
			BackgroundTransparency = if r.me then 0.05 else 0.3,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = i,
			ZIndex = z,
			Parent = f,
		}, {
			Kit.corner(5),
			new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 6) }),
			Kit.list(4),
		})
		if r.me then
			new("UIStroke", { Color = C.accent, Transparency = 0.45, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = row })
		end
		row:SetAttribute("UserId", r.userId)
		-- the name: rank letter, name, tags (a phone wraps the tags under a long name)
		local rank = math.clamp(math.floor(tonumber(r.rank) or 0), 0, 6)
		local top = new("Frame", { Name = "Top", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), AutomaticSize = if wide then Enum.AutomaticSize.None else Enum.AutomaticSize.Y, LayoutOrder = 1, ZIndex = z, Parent = row })
		-- (wide: clipped to its column, so a long name with every tag never runs under the numbers)
		local who = new("Frame", { Name = "Who", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(if wide then nameW else 1, -14, 0, 18), AutomaticSize = if wide then Enum.AutomaticSize.None else Enum.AutomaticSize.Y, ClipsDescendants = wide, ZIndex = z, Parent = top }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = not wide, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }),
		})
		text({ Name = "Rank", Text = if rank >= 1 then RANKS[rank] else "-", Size = UDim2.fromOffset(12, 18), FontFace = F.title, TextSize = if wide then 13 else 14, TextColor3 = if rank >= 1 then Theme.rankColors[rank] else C.faint, TextTruncate = Enum.TextTruncate.None, LayoutOrder = 1, ZIndex = z, Parent = who })
		text({ Name = "Name", Text = tostring(r.name or "A Hunter"), Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, TextSize = if wide then 13 else 14, TextColor3 = if r.state == "fled" or r.state == "gone" then C.sub else C.text, TextTruncate = Enum.TextTruncate.None, LayoutOrder = 2, ZIndex = z, Parent = who })
		for k, t in tags(r) do
			chip(who, t[1], t[2], 2 + k, z)
		end
		local under = found(r)
		local money = tonumber(r.money) or 0
		if wide then
			local values = {
				{ num(r.kills), C.text },
				{ num(r.dealt), GOLD },
				{ if money > 0 then num(money) .. "M" else "-", if money > 0 then C.text else C.faint },
				{ "+" .. num(r.xp), HEAL },
			}
			local x = nameW
			for c, col in COLS do
				text({ Name = col[1], Text = values[c][1], Position = UDim2.new(x, 0, 0, 0), Size = UDim2.new(col[2], -8, 1, 0), FontFace = F.title, TextSize = 14, TextColor3 = values[c][2], TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.None, ZIndex = z, Parent = top })
				x += col[2]
			end
		else
			line(row, "Numbers", string.format("%s kills · %s dmg · %s+%s XP", num(r.kills), num(r.dealt), if money > 0 then num(money) .. "M · " else "", num(r.xp)), 13, C.text, F.uiBold, 2, z)
		end
		if under ~= "" then
			line(row, "Found", under, 12, C.sub, F.uiMedium, 3, z, true)
		end
		local bonus = bonusLine(r)
		if bonus then
			line(row, "Bonus", bonus, 12, GOLD, F.uiBold, 4, z)
		end
	end
	if parent then
		f.Parent = parent
	end
	return f
end

return GroupResults
