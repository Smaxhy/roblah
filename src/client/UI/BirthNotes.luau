--[[
	UNDER THE STEPS OF THE CREATOR (BitLeveling, client): what helps you choose, where a step has little
	of its own to show and its lower half stood empty.

		BirthNotes.classes(parent, { order, zIndex })            CLASS, before you picked one: which two
		                                                         suit how you like to play
		BirthNotes.years(parent, era?, { order, narrow, zIndex }) WHEN: a line of years: born, the first
		                                                         Gates, Rank Day; nil: any of them
		BirthNotes.talents(ctx, parent, { order, zIndex })       TALENT: what a spin can bring, one of
		                                                         each kind, and how often
		BirthNotes.families(parent, spins, { order, zIndex })    FAMILY: what a name can bring, kind by
		                                                         kind: what it does, names like it, how often

	Everything in it came with the game or with hello (ctx.info, ctx.state.talent): nothing is asked here.
]]
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Format = require(script.Parent.Format)
local HunterUi = require(script.Parent.HunterUi)
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local BirthNotes = {}

local function panel(parent: Instance, name: string, title: string, o: any): Frame
	local z = o.zIndex or 2
	local f = new("Frame", { Name = name, BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o.order or 0, ZIndex = z, Parent = parent }, { Kit.corner(10), Kit.stroke(C.stroke, 1, 0.5), Kit.padding(10, 14, 14, 14), Kit.list(8) })
	Kit.section(f, title, 0)
	return f
end

-- WHICH CLASS SUITS YOU: three ways to play, two classes each, in their own colours
local WAYS = {
	{ "Get up close", "fighter", "takes on a crowd.", "assassin", "strikes first." },
	{ "Keep your distance", "mage", "throws magic.", "ranger", "never misses." },
	{ "Look after your team", "tanker", "takes the blows.", "healer", "gets everyone home." },
}
function BirthNotes.classes(parent: Instance, o: any): Frame
	local f = panel(parent, "ClassHelp", "Not sure? What sounds like you?", o)
	for i, w in WAYS do
		local pair = new("Frame", { Name = "Pair", BackgroundTransparency = 1, Size = UDim2.fromOffset(64, 30) })
		local said = {}
		for k, id in { w[2], w[4] } do
			local badge = HunterUi.classBadge(id, 30)
			badge.Position = UDim2.fromOffset((k - 1) * 34, 0)
			badge.Parent = pair
			local def = Theme.classes[id]
			table.insert(said, Format.color(def.name, def.color:Lerp(Color3.new(1, 1, 1), 0.2)) .. " " .. w[k * 2 + 1])
		end
		Kit.row({ name = "Way_" .. i, parent = f, order = i, plain = true, icon = pair, title = w[1], sub = table.concat(said, " ") })
	end
	return f
end

-- THE YEARS OF THE LIFE YOU PICK, on one line. The line stays, the marks move.
local FROM, TO = -12, 23
function BirthNotes.years(parent: Instance, era: any?, o: any): Frame?
	if era and type(era.year) ~= "number" then
		return nil
	end
	local f = panel(parent, "YearLine", if era then "Your years" else "Your years: a surprise", o)
	local z = f.ZIndex + 1
	local at = new("Frame", { Name = "Line", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 92), LayoutOrder = 1, ZIndex = z, Parent = f }, {
		new("Frame", { Name = "Rule", BackgroundColor3 = C.strokeHi, BackgroundTransparency = 0.6, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 2), ZIndex = z }),
	})
	local edge = if o.narrow then 0.12 else 0.08
	local function mark(name: string, year: number, title: string, line: string?, color: Color3, up: boolean, big: boolean?)
		local x = edge + (1 - edge * 2) * (year - FROM) / (TO - FROM)
		local px = if big then 16 else 12
		new("Frame", { Name = name, BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.5), Size = UDim2.fromOffset(px, px), ZIndex = z + 1, Parent = at }, { Kit.round(), Kit.stroke(C.panelLo, 3, 0) })
		local w = if o.narrow then 92 else 150
		for i, words in { title, line or "" } do
			if words ~= "" then
				new("TextLabel", { Name = name .. (if i == 1 then "Title" else "Line"), BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(x, 0, 0.5, if up then -44 + (i - 1) * 16 else 12 + (i - 1) * 16), Size = UDim2.fromOffset(w, 16), Text = words, FontFace = if i == 1 then F.display else F.uiMedium, TextSize = 12, TextColor3 = if i == 1 then color:Lerp(Color3.new(1, 1, 1), 0.3) else C.sub, ZIndex = z + 1, Parent = at })
			end
		end
	end
	local gates = Theme.tint.orange
	if not era then
		mark("Gates", 0, "FIRST GATES", nil, gates, false)
		for i, y in { -11, 5, 14 } do
			mark("Born" .. i, y, "?", nil, C.accentHi, true)
		end
		Kit.note(f, "You find out when you are born.", 2)
		return f
	end
	local y = era.year
	mark("Gates", 0, "FIRST GATES", if y < 0 then "You are " .. -y elseif y > 0 then y .. " years before you" else "The same year", gates, false)
	mark("Born", y, "BORN", nil, C.accentHi, true, true)
	mark("RankDay", y + 12, "RANK DAY", "You are 12", C.good, true)
	for i, h in era.has or {} do
		if i <= 3 then
			Kit.text({ Name = "Has_" .. i, Text = Format.color("•  ", C.accentHi) .. Format.escape(h), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 1 + i, ZIndex = z, Parent = f })
		end
	end
	return f
end

local function often(n: number): string
	return if n >= 10 then string.format("%d%%", math.floor(n + 0.5)) else string.format("%.1f%%", n)
end
local function dot(color: Color3): Frame
	return new("Frame", { Name = "Dot", BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.fromOffset(12, 12) }, { Kit.round() })
end

-- WHAT A NAME CAN BRING: the rarest first: what it does for you, or names of that kind
function BirthNotes.families(parent: Instance, spins: any, o: any): Frame?
	local tiers = (spins and spins.tiers) or {}
	if #tiers == 0 then
		return nil
	end
	local f = panel(parent, "FamilyKinds", "What a name can bring", o)
	for i, t in tiers do
		local color = if t.color then Theme.rgb(t.color) else C.sub
		local like = if t.examples and #t.examples > 0 then "Names like " .. table.concat(t.examples, ", ") .. "." else nil
		Kit.row({
			name = "Kind_" .. tostring(t.id), parent = f, order = 1 + #tiers - i, plain = true, icon = dot(color), title = Format.color(Format.escape(t.name or ""), color),
			sub = if t.perk then Format.escape(t.perk) elseif like then Format.escape(like) else nil,
			value = often(tonumber(t.odds) or 0), valueColor = C.sub,
		})
	end
	return f
end

-- WHAT A SPIN CAN BRING: from the rarest to the plain ones, one talent of each, and how often
function BirthNotes.talents(ctx: any, parent: Instance, o: any): Frame?
	local st = ctx.state and ctx.state.talent
	local odds = (st and st.odds) or (ctx.info and ctx.info.talentTiers) or {}
	if #odds == 0 then
		return nil
	end
	local mine = st and st.talent and st.talent.id
	local f = panel(parent, "TalentKinds", "What a spin can bring", o)
	for i, t in odds do
		local one = nil
		for _, x in (ctx.info and ctx.info.traits) or {} do
			if x.talent == t.id and x.id ~= mine and x.desc then
				one = x
				break
			end
		end
		local color = if t.color then Theme.rgb(t.color) else C.sub
		Kit.row({
			name = "Kind_" .. tostring(t.id), parent = f, order = 1 + #odds - i, plain = true, icon = dot(color), title = Format.color(Format.escape(t.name or ""), color),
			sub = if one then Format.escape(one.name) .. ": " .. Format.escape(one.desc) else nil,
			value = often(tonumber(t.percent) or 0), valueColor = C.sub,
		})
	end
	return f
end

return BirthNotes
