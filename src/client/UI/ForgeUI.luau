--[[
	THE FORGE SCREEN (BitLeveling, v0.20): your weapons, their stars and enchant slots, what each
	step costs against what you have, and the weapon's numbers before and after. Every step is
	certain (no chance, no failure): the cost is the whole story, so it's shown before the button.
		WEAPON        the chosen weapon: its card, FORGE A STAR (★ +1), its enchants (RAISE,
		              REMOVE), and the enchants it could take in a free slot (pick one, then
		              ENCHANT)
		YOUR WEAPONS  the one in your hand and your stash: pick one
		HOW IT WORKS  slots, levels, materials, and that nothing here is left to chance
	The server does every check and takes the cost (server/HunterForge); this only asks.
	Drawn in the Hunter style (UI/HunterUi.modal), enchants as chips (UI/WeaponCard), the weapon
	itself as a live 3D model you can turn (UI/ItemPreview), buttons with UI/Motion.
		ForgeUI.open(gui, call, toast?, view?)   ForgeUI.close()
]]

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local WeaponCard = require(script.Parent:WaitForChild("WeaponCard"))
local ItemPreview = require(script.Parent:WaitForChild("ItemPreview"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local ForgeUI = {}
local open: Frame? = nil

local FORGE = Color3.fromRGB(255, 150, 70)
local GOLD = Color3.fromRGB(255, 200, 90)
local RARITY = {
	common = Color3.fromRGB(200, 200, 206),
	rare = Color3.fromRGB(110, 170, 255),
	epic = Color3.fromRGB(190, 120, 255),
	legendary = GOLD,
	unreal = Color3.fromRGB(255, 110, 140),
}
local STAR_COLOR = { RARITY.common, RARITY.rare, RARITY.epic }
local LETTERS = { "E", "D", "C", "B", "A", "S" }

local function num(n: number?): string
	local s = tostring(math.floor(n or 0))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end
local function hex(c: Color3): string
	return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

function ForgeUI.close()
	if open then
		open:Destroy()
		open = nil
	end
end

function ForgeUI.open(gui: ScreenGui, call: (string, any?) -> any, toast: ((string, Color3?) -> ())?, first: any?)
	ForgeUI.close()
	local m = HunterUi.modal(gui, { name = "Forge", title = "THE FORGE", color = FORGE, maxSize = Vector2.new(900, 720), zIndex = 25, onClose = ForgeUI.close })
	local sub, body = m.sub, m.body
	open = m.frame
	local narrow = false
	pcall(function()
		narrow = (gui :: any).AbsoluteSize.X > 1 and (gui :: any).AbsoluteSize.X < 700
	end)

	local view: any = first
	local tab = "weapon"
	local chosen: string? = nil -- the weapon's gear id
	local picked: string? = nil -- an enchant picked for a free slot (its key)
	local message: { text: string, good: boolean }? = nil
	local render: () -> ()

	local function say(text: string?, good: boolean?)
		if not text then
			return
		end
		message = { text = text, good = good == true }
		if toast then
			toast(text, if good then C.good else C.crimsonHi)
		end
	end
	local function act(action: string, payload: any)
		local res = call(action, payload)
		if res and res.forge then
			view = res.forge
		end
		if res then
			say(res.toast or res.error, res.ok)
			-- (a weapon that changed has a new id: follow it)
			if res.ok and type(res.gear) == "string" then
				chosen = res.gear
				picked = nil
			end
		end
		render()
	end

	-- ── pieces ──
	local orderN = 0
	local function nextOrder(): number
		orderN += 1
		return orderN
	end
	local function heading(text: string, color: Color3?)
		Kit.text({ Name = "Heading", Text = text, FontFace = F.display, TextSize = 15, TextColor3 = color or FORGE, LayoutOrder = nextOrder(), Parent = body })
	end
	local function note(text: string, color: Color3?)
		Kit.text({ Name = "Note", Text = text, FontFace = F.uiMedium, TextSize = 13, TextColor3 = color or C.sub, LayoutOrder = nextOrder(), Parent = body })
	end
	local function button(parent: Instance, text: string, color: Color3, enabled: boolean, onClick: () -> (), order: number?): TextButton
		local b = new("TextButton", {
			Name = "Act",
			AutoButtonColor = false,
			Size = UDim2.fromOffset(0, 32),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = if enabled then color else C.panelLo,
			Text = text,
			TextColor3 = if enabled then C.onAccent else C.faint,
			FontFace = F.display,
			TextSize = 12,
			LayoutOrder = order or 2,
			Parent = parent,
		}, { Kit.round(), Kit.padding(0, 14, 0, 14), Kit.stroke(if enabled then color else C.stroke, 1, 0.4) })
		Motion.attach(b, { sound = "confirm" })
		Motion.setEnabled(b, enabled)
		b.Activated:Connect(function()
			if enabled then
				Motion.run(b, onClick)
			end
		end)
		return b
	end
	-- a cost, coloured by what you have: money, crystals, cores
	local function costText(cost: any?): string
		if not cost or not view then
			return ""
		end
		local okMoney = (view.money or 0) >= cost.money
		local okCrystals = (view.crystals or 0) >= cost.crystals
		local have = 0
		for r = cost.coreGrade or 1, 6 do
			have += (view.cores or {})[r] or 0
		end
		local okCores = have >= (cost.cores or 0)
		local bits = {
			string.format('<font color="%s">%s M won</font>', if okMoney then "#eac86c" else "#e2564c", num(cost.money)),
			string.format('<font color="%s">%d crystals</font>', if okCrystals then "#8fd3ff" else "#e2564c", cost.crystals),
		}
		if (cost.cores or 0) > 0 then
			table.insert(bits, string.format('<font color="%s">%d %s-rank core%s+</font>', if okCores then "#c8a2ff" else "#e2564c", cost.cores, LETTERS[cost.coreGrade] or "?", if cost.cores == 1 then "" else "s"))
		end
		return table.concat(bits, "  ·  ")
	end
	-- a number that changes: "9.5 → 12.6" (green when it goes up)
	local function delta(label: string, a: any, b: any, suffix: string?): string?
		if a == b then
			return nil
		end
		return string.format('%s %s<font color="#7ac28c"> → %s</font>', label, tostring(a) .. (suffix or ""), tostring(b) .. (suffix or ""))
	end
	local function previewLine(now: any, after: any): string
		local bits = {}
		for _, d in {
			delta("Power", now.power, after.power),
			delta("Damage +", now.damage, after.damage, "%"),
			delta("Attack", now.attack, after.attack),
			delta("Hit chance +", now.hit, after.hit, "%"),
			delta("Damage taken -", now.tough, after.tough, "%"),
			delta("Swing speed +", now.speed, after.speed, "%"),
			delta("Slots", now.slots, after.slots),
			delta("Worth", num(now.worth), num(after.worth)),
		} do
			if d then
				table.insert(bits, d)
			end
		end
		return table.concat(bits, "  ·  ")
	end
	-- a block: a row with a coloured edge, text on the left, actions on the right (under on a phone)
	local function block(edge: Color3, lines: { any }, actions: ((Frame) -> ())?): Frame
		local r = HunterUi.row(body, nextOrder(), edge, nil)
		Kit.padding(8, 10, 8, 12).Parent = r
		new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = r })
		for i, l in lines do
			if type(l) == "function" then
				l(r, i)
			else
				Kit.text({
					Name = l.name or "Line",
					Text = l.text,
					FontFace = l.font or F.uiMedium,
					TextSize = l.size or 13,
					TextColor3 = l.color or C.sub,
					LayoutOrder = i,
					Size = UDim2.new(1, 0, 0, 0),
					Parent = r,
				})
			end
		end
		if actions then
			local side = new("Frame", {
				Name = "Actions",
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 34),
				LayoutOrder = 100,
				Parent = r,
			}, {
				new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = if narrow then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			actions(side)
		end
		return r
	end

	local function find(gear: string?): any
		for _, w in (view and view.weapons) or {} do
			if w.gear == gear then
				return w
			end
		end
		return nil
	end

	-- the weapon's card: badge, name, stars, family, enchant chips, its numbers
	local function card(w: any)
		local color = if w.shiny then GOLD else STAR_COLOR[w.stars or 1] or C.text
		local row = HunterUi.row(body, nextOrder(), color, nil)
		if w.shiny then
			HunterUi.glow(row, GOLD, 0.1)
		end
		-- the weapon itself, turning (drag it), with its grade's badge on its corner
		local pv = if narrow then 96 else 132
		ItemPreview.weapon(row, w.gear or "", { name = "WeaponPreview", size = UDim2.fromOffset(pv, pv), position = UDim2.fromOffset(10, 10), corner = 8, drag = true })
		local badge = HunterUi.rankBadge(w.grade or "E", 30)
		badge.Position = UDim2.fromOffset(4, pv - 18)
		badge.Parent = row
		Kit.raise(badge, 4)
		-- (the lines go in a column of their own, beside the model)
		local r = new("Frame", { Name = "Lines", BackgroundTransparency = 1, Position = UDim2.fromOffset(pv + 20, 0), Size = UDim2.new(1, -(pv + 20), 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = row })
		Kit.padding(10, 12, 10, 0).Parent = r
		new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = r })
		Kit.text({ Name = "WeaponName", Text = string.format('%s%s', w.name or "?", if w.equipped then ' <font color="#9aa6c0">(in hand)</font>' else ""), FontFace = F.uiBold, TextSize = 16, TextColor3 = color, LayoutOrder = 1, Parent = r })
		Kit.text({ Name = "Facts", Text = string.format('%s · %s-grade %s · %s · %d of %d enchant slots used', WeaponCard.stars(w.stars, w.shiny), w.grade or "?", string.lower(w.family or ""), string.lower(w.element or "none") .. " element", (w.stats or {}).used or 0, w.slots or 1), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, Parent = r })
		WeaponCard.chips(r, w.enchants, { order = 3 })
		-- (buffs) its own buff, and the one the next star would bring
		WeaponCard.buffLine(r, w.buff, { order = 4, textSize = 13 })
		WeaponCard.buffLine(r, w.forgeBuff, { order = 5, textSize = 13, name = "ForgeBuff", lead = string.format("Forging to %s adds", string.rep("★", math.min(3, (w.stars or 1) + 1))) })
		local st = w.stats or {}
		local grid = new("Frame", { Name = "Stats", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 6, Parent = r }, {
			-- (a phone's column beside the model is narrow: two across in it, not one long stack)
			new("UIGridLayout", { CellSize = if narrow then UDim2.new(0.5, -3, 0, 42) else UDim2.fromOffset(132, 42), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		for i, cell in {
			{ "POWER", string.format("%.1f", st.power or 0) },
			{ "DAMAGE", "+" .. tostring(st.damage or 0) .. "%" },
			{ "ATTACK", tostring(st.attack or 0) .. " " .. string.upper(string.sub(st.stat or "", 1, 3)) },
			{ "HIT CHANCE", if (st.hit or 0) > 0 then "+" .. tostring(st.hit) .. "%" else "0%" },
			{ "DEFENSE", if (st.tough or 0) > 0 then "+" .. tostring(st.tough) .. "%" else "0%" },
			{ "SWING SPEED", if (st.speed or 0) > 0 then "+" .. tostring(st.speed) .. "%" else "0%" },
			{ "WORTH", num(st.worth) .. " M" },
		} do
			new("Frame", { Name = "Stat", LayoutOrder = i, BackgroundColor3 = C.panelLo, Parent = grid }, {
				Kit.corner(6),
				new("TextLabel", { Name = "Label", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -12, 0, 14), Text = cell[1], TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.displayMed, TextSize = 11, TextColor3 = C.faint }),
				new("TextLabel", { Name = "Value", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 19), Size = UDim2.new(1, -12, 0, 20), Text = cell[2], TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.uiBold, TextSize = 15, TextColor3 = C.text }),
			})
		end
	end

	local function weaponPage()
		local w = find(chosen)
		if not w then
			note("Pick a weapon on YOUR WEAPONS. You have none yet: the shops sell plain ones, and Gates drop the rest.")
			return
		end
		card(w)
		-- stars
		if w.forge then
			heading(string.format("FORGE A STAR: %s → %s", string.rep("★", w.stars), string.rep("★", w.stars + 1)))
			block(FORGE, {
				{ name = "Preview", text = previewLine(w.stats, w.forgeStats), color = C.text },
				{ name = "Cost", text = "Costs " .. costText(w.forge) },
			}, function(side)
				button(side, "FORGE ★", FORGE, w.forgeOk == true, function()
					act("fgForge", { gear = w.gear })
				end)
			end)
		else
			heading("STARS: ★★★")
			note("A masterwork: ★★★ is as far as forging goes.", C.faint)
		end
		-- the enchants on it
		heading(string.format("ENCHANTS: %d / %d", #(w.enchants or {}), w.slots or 1))
		for _, e in w.enchants or {} do
			local col = WeaponCard.rgb(e.color)
			local lines: { any } = {
				{ name = "EnchantName", text = string.format('<font color="%s"><b>%s</b></font>: %s', hex(col), e.name, e.desc), color = C.text, font = F.uiMedium, size = 14 },
			}
			if e.raise then
				table.insert(lines, { name = "Raise", text = string.format("Raise to %s (%s): %s", e.nextName or "the next level", e.nextDesc or "", costText(e.raise)) })
				local pv = previewLine(w.stats, e.raiseStats or w.stats)
				if pv ~= "" then
					table.insert(lines, { name = "RaisePreview", text = pv, color = C.text, size = 12 })
				end
			else
				table.insert(lines, { name = "Raise", text = "Level V: as strong as an enchant gets.", color = C.faint })
			end
			table.insert(lines, { name = "Remove", text = "Take it off: " .. costText(e.remove) .. " (nothing comes back)", color = C.faint, size = 12 })
			block(col, lines, function(side)
				if e.raise then
					button(side, "RAISE", col, e.raiseOk == true, function()
						act("fgRaise", { gear = w.gear, enchant = e.id })
					end, 1)
				end
				button(side, "REMOVE", C.crimson, e.removeOk == true, function()
					act("fgRemove", { gear = w.gear, enchant = e.id })
				end, 2)
			end)
		end
		local free = (w.slots or 1) - #(w.enchants or {})
		if free > 0 then
			note(string.format("%d free slot%s. A new enchant goes on at level I: %s", free, if free == 1 then "" else "s", costText(w.add)), C.text)
			-- the catalog: pick one, then confirm
			local have = {}
			for _, e in w.enchants or {} do
				have[e.id] = true
			end
			local grid = new("Frame", { Name = "Catalog", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = body }, {
				new("UIGridLayout", { CellSize = UDim2.fromOffset(if narrow then 150 else 196, 34), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			for i, e in (view and view.catalog) or {} do
				local col = WeaponCard.rgb(e.color)
				local taken = have[e.id] == true
				local on = picked == e.key
				local b = new("TextButton", {
					Name = "Pick_" .. e.key,
					LayoutOrder = i,
					AutoButtonColor = false,
					BackgroundColor3 = if on then col:Lerp(Color3.new(0, 0, 0), 0.35) else C.panelLo,
					Text = string.upper((string.gsub(e.name, "%s+I$", ""))),
					TextColor3 = if taken then C.faint else col:Lerp(Color3.new(1, 1, 1), 0.25),
					FontFace = F.displayMed,
					TextSize = 11,
					TextWrapped = true,
					Parent = grid,
				}, { Kit.corner(6), Kit.stroke(if on then Color3.new(1, 1, 1) else col, 1, if on then 0.2 else 0.6), Kit.padding(0, 6, 0, 6) })
				b.Activated:Connect(function()
					if not taken then
						picked = e.key
						render()
					end
				end)
			end
			local p = nil
			for _, e in (view and view.catalog) or {} do
				if e.key == picked then
					p = e
				end
			end
			if p then
				local col = WeaponCard.rgb(p.color)
				local lines: { any } = {
					{ name = "Picked", text = string.format('<font color="%s"><b>%s</b></font>: %s', hex(col), p.name, p.desc), color = C.text, size = 14 },
				}
				-- (what it does to this weapon's numbers, worked out here with the shared Forge)
				local W, Fg = WeaponCard.weapons(), WeaponCard.forge()
				if W and Fg then
					local okP, after = pcall(function()
						local base, stars, shiny, list = W.parse(w.gear)
						local more = table.clone(list or {})
						table.insert(more, { id = p.id, param = p.param, lv = 1 })
						return Fg.stats(W.gearId(base, stars, shiny, more))
					end)
					if okP and after then
						local pv = previewLine(w.stats, after)
						table.insert(lines, { name = "PickedPreview", text = if pv ~= "" then pv else "Its effect is in the fight itself (above), not in these numbers.", color = C.text, size = 12 })
					end
				end
				table.insert(lines, { name = "Cost", text = "Costs " .. costText(w.add) })
				block(col, lines, function(side)
					button(side, "ENCHANT", col, w.addOk == true, function()
						act("fgEnchant", { gear = w.gear, key = p.key })
					end)
				end)
			else
				note("Pick an enchant above to see what it does on this weapon.", C.faint)
			end
		else
			note("Every slot is full. Forge another star for one more, or take an enchant off.", C.faint)
		end
	end

	local function workshop()
        heading("Workshop   /   "..tostring(view.actions).." actions left",FORGE)
        note(string.format("%d frames   •   %d lenses   •   %d crystals",view.frames or 0,view.lenses or 0,view.crystals or 0))
        for _,job in {{"frames","Shape frames","Strength"},{"lenses","Polish lenses","Intelligence"}} do
            block(FORGE,{{text=job[2],size=15,color=C.text},{text="1 action pays 2M won and 2 parts. Earn 3 at 60 "..job[3]..".",size=13}},function(side)
                button(side,"WORK",FORGE,(view.actions or 0)>0,function() act("fgWorkshop",{job=job[1]}) end)
            end)
        end
        heading("Blueprints",GOLD)
        note("3 clears + 60 STR or INT craft 2-star gear. After 6 A/S clears, elite blueprints craft 3-star gear.")
        for _,r in view.recipes or {} do
            block(if r.elite then GOLD else FORGE,{{text=r.name,size=15,color=C.text},
                {text=string.format("%d frames  •  %d lenses  •  %s",r.frames,r.lenses,if r.elite then "48 crystals + 2 S cores" else "6 crystals"),size=13}},function(side)
                button(side,"CRAFT",FORGE,true,function() act("fgWorkshop",{job=r.base}) end)
            end)
        end
    end
    local function listPage()
		if not view or #view.weapons == 0 then
			note("You don't have any weapons. The shops sell plain ones; Gates drop the rest.")
			return
		end
		for _, w in view.weapons do
			local color = if w.shiny then GOLD else STAR_COLOR[w.stars or 1] or C.text
			local on = w.gear == chosen
			block(if on then FORGE else color, {
				{ name = "WeaponName", text = string.format('<font color="%s"><b>%s</b></font>%s', hex(color), w.name, if w.equipped then ' <font color="#9aa6c0">(in hand)</font>' else ""), color = C.text, size = 14 },
				{ name = "Facts", text = string.format("%s · %s-grade %s · power %.1f · %d of %d slots", WeaponCard.stars(w.stars, w.shiny), w.grade, string.lower(w.family or ""), (w.stats or {}).power or 0, #(w.enchants or {}), w.slots or 1), size = 12 },
				function(r, i)
					WeaponCard.chips(r, w.enchants, { order = i })
				end,
				function(r, i)
					if w.buff then
						WeaponCard.buffLine(r, w.buff, { order = i })
					else
						WeaponCard.buffLine(r, w.forgeBuff, { order = i, name = "ForgeBuff", lead = string.format("Forging to %s adds", string.rep("★", math.min(3, (w.stars or 1) + 1))) })
					end
				end,
			}, function(side)
				button(side, if on then "CHOSEN" else "FORGE THIS", FORGE, not on, function()
					chosen = w.gear
					picked = nil
					tab = "weapon"
					m.setTab("weapon")
					render()
				end)
			end)
		end
	end

	local function rulesPage()
		heading("NOTHING HERE IS LEFT TO CHANCE")
		note("Every step at the Forge is certain. You see the cost before the button; pay it and the weapon is changed, every time. No failures, no breaks, nothing sold for Robux.", C.text)
		heading("STARS")
		note("★ to ★★ and ★★ to ★★★. Each star makes the weapon stronger (×1.35, ×1.8 of its power) and gives it another enchant slot. A Shiny weapon has one slot more and costs half as much again to forge.")
		heading("ENCHANTS")
		note("Slots: ★ 1, ★★ 2, ★★★ 3, Shiny +1. One of each enchant a weapon. Levels I to V, each dearer than the last (×1, ×2, ×4, ×9, ×20), and dearer on a higher-grade weapon. Taking one off costs too, and nothing comes back. Enchants stay on the weapon wherever it goes: your stash, the Market, an heir.")
		heading("MATERIALS")
		note("Mana crystals: every Gate has them (a shard of each crystal you collect in the city, chests, cleared Gates, a raid's spoils). Monster cores: a Gate's boss carries one, graded by the Gate. A step on a weapon takes cores of its grade or better (the lowest are used first).")
		heading("THE MARKET")
		note(string.format("The Hunters' Market keeps %d%% of every sale. An enchanted weapon sells with its enchants.", math.floor(((view and view.economy and view.economy.fee) or 0.1) * 100 + 0.5)))
	end

	render = function()
		for _, ch in body:GetChildren() do
			if not (ch:IsA("UIListLayout") or ch:IsA("UIPadding")) then
				ch:Destroy()
			end
		end
		orderN = 0
		if not view then
			note("Loading the Forge...")
			return
		end
		if not chosen or not find(chosen) then
			chosen = view.weapons[1] and view.weapons[1].gear
		end
		local cores = {}
		for r = 1, 6 do
			table.insert(cores, LETTERS[r] .. " " .. tostring((view.cores or {})[r] or 0))
		end
		sub.Text = string.format(
			'Money <font color="#ffc85a"><b>%s M won</b></font>  ·  Mana crystals <font color="#8fd3ff"><b>%d</b></font>  ·  Monster cores <font color="#c8a2ff">%s</font>',
			num(view.money),
			view.crystals or 0,
			table.concat(cores, ", ")
		)
		if message then
			Kit.text({ Name = "Message", Text = message.text, FontFace = F.uiBold, TextSize = 13, TextColor3 = if message.good then C.good else C.crimsonHi, LayoutOrder = nextOrder(), Parent = body })
		end
		if tab == "weapon" then
			weaponPage()
		elseif tab=="workshop" then workshop()
        elseif tab == "list" then
			listPage()
		else
			rulesPage()
		end
	end

	m.tab("weapon", "WEAPON", function()
		tab = "weapon"
		render()
	end)
	m.tab("workshop","WORKSHOP",function()
        tab="workshop"
        render()
    end)
    m.tab("list", "BAG", function()
		tab = "list"
		render()
	end)
	m.tab("rules", "HOW IT WORKS", function()
		tab = "rules"
		render()
	end)
	m.setTab("weapon")
	render()
	if not first then
		task.spawn(act, "fgOpen", nil)
	end
	return {
		select = function(gear: string)
			chosen = gear
			render()
		end,
		pick = function(key: string?)
			picked = key
			render()
		end,
		tab = function(id: string)
			tab = id
			m.setTab(id)
			render()
		end,
	}
end

return ForgeUI
