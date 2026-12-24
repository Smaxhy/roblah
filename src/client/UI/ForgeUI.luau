--[[
	THE FORGE SCREEN (BitLeveling, v0.20): your weapons, their stars and enchant slots, what each
	step costs against what you have, and the weapon's numbers before and after. Every step is
	certain (no chance, no failure): the cost is the whole story, so it's shown before the button.
		WEAPON        the chosen weapon: its card, FORGE A STAR (★ +1), its enchants (RAISE,
		              REMOVE), and the enchants it could take in a free slot (pick one, then
		              ENCHANT)
		WORKSHOP      (the owner's) shifts for frames and lenses, and blueprints to craft
		CRAFT         mana crystals as materials (Games/BitLeveling/Crafting): your crystals by
		              kind and grade, REFINE, parts, your scrolls (USE), and every recipe with
		              what it needs, what's missing and where to get it (server: crView, crCraft,
		              crRefine, crUse)
		BAG           the one in your hand and your stash: pick one
		BUY           the shop's weapons (its own stock and prices), and materials the Forge
		              sells: mana crystals and monster cores (dear, and only so many a year)
		SELL          your weapons, for what the workshop pays (the one in hand: equip another first)
		HOW IT WORKS  slots, levels, materials, and that nothing here is left to chance
	Every button that can't be pressed says why, and where to get what's missing. Away from a
	forge (the city's forge stations, the anvil at home) the screen can be looked at, and says
	where to go. Money is said the one way the whole game says it (Engine/Money).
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
local STAR_COLOR = { RARITY.common, RARITY.rare, RARITY.epic, GOLD, RARITY.unreal }
local LETTERS = { "E", "D", "C", "B", "A", "S" }

local function num(n: number?): string
	local s = tostring(math.floor(n or 0))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end
-- money the way the whole game says it: "12 million won", "1.25 billion won" (Engine/Money)
local okMoney, Money = pcall(function()
	return require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim", 5):WaitForChild("Engine", 5):WaitForChild("Money", 5)) :: any
end)
local function cash(n: number?): string
	if okMoney and Money then
		return Money.say(math.floor(n or 0))
	end
	return num(n) .. " million won"
end
local function cashShort(n: number?): string
	if okMoney and Money and Money.short then
		return Money.short(math.floor(n or 0))
	end
	return num(n) .. "M"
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
	local m = HunterUi.modal(gui, { name = "Forge", title = "The Forge", color = FORGE, maxSize = Vector2.new(900, 720), zIndex = 25, onClose = ForgeUI.close })
	local sub, body = m.sub, m.body
	open = m.frame
	local narrow = false
	pcall(function()
		narrow = (gui :: any).AbsoluteSize.X > 1 and (gui :: any).AbsoluteSize.X < 700
	end)

	local view: any = first
	local tab = "weapon"
	local chosen: string? = nil -- the weapon's gear id
	local filter="All"
	local swap:any=nil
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
	local craft: any = nil -- (the CRAFT tab's own view: crView)
	local working=false
	local function act(action: string, payload: any)
		if working then return end
		working=true
		local success,res=pcall(call,action,payload)
		working=false
		if not success then say("Could not reach the forge. Try again.",false) render() return end
		if res and res.forge then
			view = res.forge
		end
		if res and res.craft then
			craft = res.craft
		end
		if res then
			say(res.toast or res.error, res.ok)
			-- (a weapon that changed has a new id: follow it)
			if res.ok and type(res.gear) == "string" then
				chosen = res.gear
                swap=nil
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
		Kit.text({ Name = "Heading", Text = text, FontFace = F.display, TextSize = 15, TextColor3 = C.text, LayoutOrder = nextOrder(), Parent = body })
	end
	local function note(text: string, color: Color3?)
		Kit.text({ Name = "Note", Text = text, FontFace = F.uiMedium, TextSize = 13, TextColor3 = color or C.sub, LayoutOrder = nextOrder(), Parent = body })
	end
	local function button(parent: Instance, text: string, color: Color3, enabled: boolean, onClick: () -> (), order: number?): TextButton
		local b = new("TextButton", {
			Name = "Act",
			AutoButtonColor = false,
			Size = UDim2.fromOffset(0, 42),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = (Kit.face(color, enabled)),
			Text = text,
			TextColor3 = select(2, Kit.face(color, enabled)),
			FontFace = F.display,
			TextSize = 12,
			LayoutOrder = order or 2,
			Parent = parent,
		}, { Kit.corner(8), Kit.padding(0, 14, 0, 14) })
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
		local haveMoney = (view.money or 0) >= cost.money
		local okCrystals = (view.crystals or 0) >= cost.crystals
		local have = 0
		for r = cost.coreGrade or 1, 6 do
			have += (view.cores or {})[r] or 0
		end
		local okCores = have >= (cost.cores or 0)
		local bits = {
			string.format('<font color="%s">%s</font>', if haveMoney then "#eac86c" else "#e2564c", cash(cost.money)),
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
			delta("Worth", cashShort(now.worth), cashShort(after.worth)),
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
				Size = UDim2.new(1, 0, 0, 46),
				LayoutOrder = 100,
				Parent = r,
			}, {
				new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = if narrow then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			actions(side)
		end
		return r
	end

	-- (away from a forge the screen can be looked at, but every step waits: it says where to go)
	local AWAY_SHORT = "Walk to a forge first: Market Street's weaponsmith, a city's forge stall, or your home anvil."
	local function can(ok: any, why: string?): (boolean, string?)
		if view and view.away then
			return false, AWAY_SHORT
		end
		if ok == true then
			return true, nil
		end
		return false, why or "You can't do that yet."
	end
	-- a line under a button that can't be pressed: what's missing, and where to get it
	local function whyLine(why: string?): any
		return { name = "Why", text = "Can't yet: " .. tostring(why), color = C.crimsonHi, size = 12 }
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
		-- (weapon levels) its level, and how far to the next
		if w.level then
			local lv = w.level
			Kit.text({
				Name = "WeaponLevel",
				Text = if lv.need > 0
					then string.format('<font color="#8fd3ff"><b>Level %d</b></font> · +%d%% weapon power · %d / %d XP to level %d. It grows as you fight with it: hits, kills, Gates cleared.', lv.level, lv.bonus, lv.into, lv.need, lv.level + 1)
					else string.format('<font color="#8fd3ff"><b>Level %d (max)</b></font> · +%d%% weapon power. It has grown as far as a weapon grows.', lv.level, lv.bonus),
				FontFace = F.uiMedium,
				TextSize = 12,
				TextColor3 = C.sub,
				LayoutOrder = 3,
				Parent = r,
			})
		end
		-- (buffs) its own buff, and the one the next star would bring
		WeaponCard.buffLine(r, w.buff, { order = 4, textSize = 13 })
		WeaponCard.buffLine(r, w.forgeBuff, { order = 5, textSize = 13, name = "ForgeBuff", lead = string.format("Forging to %s adds", string.rep("★", math.min(5, (w.stars or 1) + 1))) })
		-- (its passive, what it does in these hands, and the marks its stat has passed)
		local pv2, hands = w.passive, w.hands
		if pv2 then
			WeaponCard.buffLine(r, { name = pv2.name .. (if (pv2.rank or 0) > 0 then " " .. ({ "I", "II", "III" })[pv2.rank] else " (asleep)"), text = pv2.text, kind = "passive" }, { order = 5, textSize = 13, name = "Passive", lead = "Passive ·" })
		end
		if hands then
			local bits = { string.format('<font color="#8fd3ff"><b>In your hands</b></font> · a blow <b>%d</b> · a move <b>%d</b>', hands.blow or 0, hands.move or 0) }
			if not hands.met then
				table.insert(bits, string.format('<font color="#e2564c">%s. Until then it loses %d%% of its power and its passive sleeps.</font>', hands.why or "It asks for more than you have", hands.lost or 0))
			end
			if hands.stepStat then
				table.insert(bits, if hands.stepNext
					then string.format("%s %d of %d: at %d the weapon itself counts %d%% more (step %d of %d).", hands.stepStat, hands.stepHave or 0, hands.stepNext, hands.stepNext, hands.stepGives or 20, (hands.steps or 0) + 1, hands.stepsMost or 4)
					else string.format("%s %d: every step reached, +%d%% on the weapon itself.", hands.stepStat, hands.stepHave or 0, (hands.steps or 0) * (hands.stepGives or 20)))
			end
			Kit.text({ Name = "InHands", Text = table.concat(bits, "\n"), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 5, Parent = r })
		end
		local st = w.stats or {}
		local grid = new("Frame", { Name = "Stats", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 6, Parent = r }, {
			-- (a phone's column beside the model is narrow: two across in it, not one long stack)
			new("UIGridLayout", { CellSize = if narrow then UDim2.new(0.5, -3, 0, 42) else UDim2.fromOffset(132, 42), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		for i, cell in {
			{ "POWER", string.format("%d", st.power or 0) },
			{ "DAMAGE", "+" .. tostring(st.damage or 0) .. "%" },
			{ "ATTACK", tostring(st.attack or 0) .. " " .. string.upper(string.sub(st.stat or "", 1, 3)) },
			{ "HIT CHANCE", if (st.hit or 0) > 0 then "+" .. tostring(st.hit) .. "%" else "0%" },
			{ "DEFENSE", if (st.tough or 0) > 0 then "+" .. tostring(st.tough) .. "%" else "0%" },
			{ "SWING SPEED", if (st.speed or 0) > 0 then "+" .. tostring(st.speed) .. "%" else "0%" },
			{ "WORTH", cashShort(st.worth) },
			-- (weapon levels) how far it has grown with use
			{ "LEVEL", if w.level then string.format("%d / %d", w.level.level, w.level.max) else "1" },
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
			note("You have no weapon yet. Buy one on the BUY tab (the shop's own stock), or find one in a Gate.")
			block(FORGE, { { text = "Weapons for sale, at the shop's prices.", color = C.text } }, function(side)
				button(side, "GO TO BUY", FORGE, true, function()
					tab = "buy"
					m.setTab("buy")
					render()
				end)
			end)
			return
		end
		card(w)
		-- stars
		if w.forge then
			heading(string.format("STAR %d OF 5   •   +1 SLOT",w.stars+1),GOLD)
			local okF, whyF = can(w.forgeOk, w.forgeWhy)
			local lines: { any } = {
				{ name = "Preview", text = previewLine(w.stats, w.forgeStats), color = C.text },
				{ name = "Cost", text = "Costs " .. costText(w.forge) },
			}
			if not okF then
				table.insert(lines, whyLine(whyF))
			end
			block(FORGE, lines, function(side)
				button(side, "FORGE ★", FORGE, okF, function()
					act("fgForge", { gear = w.gear })
				end)
			end)
		else
			heading("★★★★★   /   MASTERWORK",GOLD)
			note("Starfall unlocked • Every fifth direct hit deals 50% extra damage, plus 5% per enchant level on the weapon (up to 150% extra).", C.faint)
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
			local okR, whyR = can(e.raiseOk, e.raiseWhy)
			local okX, whyX = can(e.removeOk, e.removeWhy)
			if e.raise and not okR then
				table.insert(lines, whyLine("raise: " .. tostring(whyR)))
			end
			if not okX and (okR or not e.raise or whyX ~= whyR) then
				table.insert(lines, whyLine("remove: " .. tostring(whyX)))
			end
			block(col, lines, function(side)
				if e.raise then
					button(side, "RAISE", col, okR, function()
						act("fgRaise", { gear = w.gear, enchant = e.id })
					end, 1)
				end
				button(side, "REMOVE", C.crimson, okX, function()
					act("fgRemove", { gear = w.gear, enchant = e.id })
				end, 2)
			end)
		end
		local free = (w.slots or 1) - #(w.enchants or {})
		if swap and swap.gear~=w.gear then swap=nil picked=nil end
        if #(w.enchants or {})>0 then
            heading("SWAP • KEEP YOUR LEVEL")
            note("Tap the enchant to replace, then pick a new one below. Pay the level I price once. Tap again to cancel.",C.text)
            for _,old in w.enchants do
                local on=swap and swap.id==old.id
                local b=new("TextButton",{Text=(if on then "Replacing  " else "Swap  ")..old.name,FontFace=F.uiBold,TextSize=14,Size=UDim2.new(1,0,0,38),LayoutOrder=nextOrder(),BackgroundColor3=if on then GOLD else C.panelLo,TextColor3=if on then C.onAccent else C.text,Parent=body},{Kit.corner(8)})
                b.Activated:Connect(function()
                    swap=if on then nil else {id=old.id,lv=old.lv,gear=w.gear,name=old.name,param=old.param}
                    picked=nil filter="All" render()
                end)
            end
        end
        if free > 0 or swap then
            if swap then note("Replacing "..swap.name.." • keep level "..swap.lv,GOLD)
            else note(string.format("%d free slot%s. A new enchant goes on at level I: %s", free, if free == 1 then "" else "s", costText(w.add)), C.text) end
			-- the catalog: pick one, then confirm
			local have = {}
			for _, e in w.enchants or {} do
				if not swap or swap.id~=e.id then have[e.id] = true end
			end
			local categories={keen="Hit",swift="Hit",ruin="Hit",precision="Hit",executioner="Hit",bane="Hit",gatebreaker="Hit",vigor="Guard",thorns="Guard",bulwark="Guard",leech="Guard"}
			local filters=new("Frame",{Size=UDim2.new(1,0,0,46),BackgroundTransparency=1,LayoutOrder=nextOrder(),Parent=body})
			for i,name in {"All","Hit","Guard","Skills"} do
				local on=name==filter
				local b=new("TextButton",{Text=name,FontFace=F.uiBold,TextSize=13,Position=UDim2.fromScale((i-1)*.25,0),Size=UDim2.new(.25,-4,0,42),BackgroundColor3=if on then GOLD else C.panelLo,TextColor3=if on then C.onAccent else C.text,Parent=filters},{Kit.corner(8)})
				b.Activated:Connect(function() filter=name picked=nil render() end)
			end
			local grid = new("Frame", { Name = "Catalog", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = body }, {
				new("UIGridLayout", { CellSize = UDim2.new(if narrow then .5 else .25,-6,0,46), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			for i, e in (view and view.catalog) or {} do
				if filter~="All" and (categories[e.id] or "Skills")~=filter then continue end
				local col = WeaponCard.rgb(e.color)
				local taken = have[e.id] == true or (swap and swap.id==e.id and swap.param==e.param)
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
                if swap then
                    p=table.clone(p)
                    local enc=WeaponCard.forge().Enchants
                    p.lv=swap.lv
                    p.name=enc.name(p)
                    p.desc=enc.describe(p)
                end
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
						if swap then
                            for i,e in more do if e.id==swap.id then table.remove(more,i) break end end
                        end
                        table.insert(more, { id = p.id, param = p.param, lv = if swap then swap.lv else 1 })
						return Fg.stats(W.gearId(base, stars, shiny, more))
					end)
					if okP and after then
						local pv = previewLine(w.stats, after)
						table.insert(lines, { name = "PickedPreview", text = if pv ~= "" then pv else "Its effect is in the fight itself (above), not in these numbers.", color = C.text, size = 12 })
					end
				end
				table.insert(lines, { name = "Cost", text = "Costs " .. costText(w.add) })
				local okE, whyE = can(w.addOk, w.addWhy)
				if not okE then
					table.insert(lines, whyLine(whyE))
				end
				block(col, lines, function(side)
					button(side, if swap then "SWAP" else "ENCHANT", col, okE, function()
						act("fgEnchant", { gear = w.gear, key = p.key, replaceId=swap and swap.id })
					end)
				end)
			else
				note("Pick an enchant above to see what it does on this weapon.", C.faint)
			end
		else
			note(if w.forge then "Forge another star to open a slot." else "All slots full. Tap a swap button above to change your build.",C.faint)
		end
	end

	local function workshop()
        heading("Workshop   /   "..tostring(view.actions).." actions left",FORGE)
        note(string.format("%d frames   •   %d lenses   •   %d crystals",view.frames or 0,view.lenses or 0,view.crystals or 0))
        if (view.actions or 0)<=0 then
            note("Can't work yet: no actions left this year. AGE UP for more.",C.crimsonHi)
        end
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
    -- ── CRAFT: mana crystals as materials ──
	local CRYSTAL = Color3.fromRGB(143, 211, 255)
	local CAT_NAMES = { part = "PARTS", weapon = "WEAPONS", armor = "ARMOUR", charm = "ACCESSORIES", scroll = "SCROLLS" }
	local function craftPage()
		if not craft then
			note("Counting your crystals...")
			return
		end
		heading(string.format("CRAFT   /   %d of %d crafts left this year", craft.left or 0, craft.cap or 0), CRYSTAL)
		note(craft.where or "", C.sub)
		local at = craft.at or {}
		note(if at.forge and at.assoc then "At a forge and the Association's bench: everything can be made here." elseif at.forge then "At a forge. Some scrolls are made at the Association's bench (the HQ)." elseif at.assoc then "At the Association's bench. Gear and parts are made at a forge." else "Not at a bench. Walk to a forge or to the Association's bench at the HQ.", if at.forge or at.assoc then C.good else C.crimsonHi)
		heading("YOUR CRYSTALS", CRYSTAL)
		for _, row in craft.crystals or {} do
			local bits = {}
			for g = 1, 6 do
				table.insert(bits, LETTERS[g] .. " " .. tostring(row.n[g] or 0))
			end
			local col = Color3.fromRGB(row.color[1], row.color[2], row.color[3])
			block(col, {
				{ name = "Kind", text = string.format('<font color="%s"><b>%s</b></font>   %s', hex(col), row.name, table.concat(bits, "  ·  ")), color = C.text, size = 14 },
				{ name = "From", text = "From " .. tostring(row.from) .. ".", size = 12 },
			}, function(side)
				local shown = 0
				for g = 1, 5 do
					if (row.n[g] or 0) >= (craft.ratio or 4) and shown < 3 then
						shown += 1
						button(side, string.format("REFINE %d %s INTO 1 %s", craft.ratio or 4, LETTERS[g], LETTERS[g + 1]), CRYSTAL, true, function()
							act("crRefine", { kind = row.kind, grade = g })
						end, g)
					end
				end
				if shown == 0 then
					Kit.text({ Name = "NoRefine", Text = string.format("Refining takes %d of one grade.", craft.ratio or 4), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.faint, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), Parent = side })
				end
			end)
		end
		local parts = {}
		for _, p in craft.parts or {} do
			table.insert(parts, string.format("%s %d", p.name, p.n))
		end
		note("Parts: " .. table.concat(parts, "  ·  "), C.text)
		heading("YOUR SCROLLS", GOLD)
		if #(craft.scrolls or {}) == 0 then
			note("No scrolls yet. Craft one below: magic scrolls, weapon scrolls and dungeon scrolls.", C.faint)
		end
		for _, sc in craft.scrolls or {} do
			local lines: { any } = {
				{ name = "ScrollName", text = string.format("<b>%s</b>  ·  x%d  ·  %s", sc.name, sc.n, if sc.kind == "consumable" then "consumable" else sc.kind .. " scroll"), color = C.text, size = 14 },
				{ name = "ScrollLine", text = sc.line, size = 12 },
			}
			if not sc.ok then
				table.insert(lines, whyLine(sc.why))
			end
			block(GOLD, lines, function(side)
				button(side, "USE", GOLD, sc.ok == true, function()
					act("crUse", { id = sc.id })
				end)
			end)
		end
		for _, b in craft.buffs or {} do
			note(string.format("Working on you: %s (%d Gate%s left)", b.name, b.gates or 1, if (b.gates or 1) == 1 then "" else "s"), C.good)
		end
		for _, cat in { "part", "scroll", "weapon", "armor", "charm" } do
			heading(CAT_NAMES[cat], FORGE)
			for _, r in craft.recipes or {} do
				if r.cat == cat then
					local lines: { any } = {
						{ name = "RecipeName", text = "<b>" .. r.name .. "</b>", color = C.text, size = 14 },
					}
					if r.line then
						table.insert(lines, { name = "RecipeLine", text = r.line, size = 12 })
					end
					table.insert(lines, { name = "Needs", text = "Needs: " .. tostring(r.needs), size = 12, color = C.text })
					for i, miss in r.missing or {} do
						if i <= 3 then
							table.insert(lines, { name = "Missing", text = (if i == 1 then "Can't yet: " else "Also: ") .. miss, color = C.crimsonHi, size = 12 })
						end
					end
					block(if r.ok then C.good else FORGE, lines, function(side)
						button(side, "CRAFT", FORGE, r.ok == true, function()
							act("crCraft", { id = r.id })
						end)
					end)
				end
			end
		end
	end
    local function listPage()
		if not view or #view.weapons == 0 then
			note("You don't have any weapons. Buy one on the BUY tab (the shop's own stock); Gates drop the rest.")
			return
		end
		for _, w in view.weapons do
			local color = if w.shiny then GOLD else STAR_COLOR[w.stars or 1] or C.text
			local on = w.gear == chosen
			block(if on then FORGE else color, {
				{ name = "WeaponName", text = string.format('<font color="%s"><b>%s</b></font>%s', hex(color), w.name, if w.equipped then ' <font color="#9aa6c0">(in hand)</font>' else ""), color = C.text, size = 14 },
				{ name = "Facts", text = string.format("%s · %s-grade %s · power %d · %d of %d slots%s", WeaponCard.stars(w.stars, w.shiny), w.grade, string.lower(w.family or ""), (w.stats or {}).power or 0, #(w.enchants or {}), w.slots or 1, if w.level then " · level " .. tostring(w.level.level) else ""), size = 12 },
				function(r, i)
					WeaponCard.chips(r, w.enchants, { order = i })
				end,
				function(r, i)
					if w.buff then
						WeaponCard.buffLine(r, w.buff, { order = i })
					else
						WeaponCard.buffLine(r, w.forgeBuff, { order = i, name = "ForgeBuff", lead = string.format("Forging to %s adds", string.rep("★", math.min(5, (w.stars or 1) + 1))) })
					end
				end,
			}, function(side)
				button(side, if on then "CHOSEN" else "FORGE THIS", FORGE, not on, function()
					chosen = w.gear
                    swap=nil
					picked = nil
					tab = "weapon"
					m.setTab("weapon")
					render()
				end)
			end)
		end
	end

	-- ── BUY: materials the Forge sells, and the shop's weapons at the shop's prices ──
	local CLASS_NAMES = { fighter = "Fighter", mage = "Mage", assassin = "Assassin", tanker = "Tanker", ranger = "Ranger", healer = "Healer" }
	local CLASS_ORDER = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
	local buyClass: string? = nil -- (nil: the life's own class, if it has one; "all": every class)
	local sellArmed: string? = nil -- (SELL asks twice: the weapon id armed by the first press)
	local function buyPage()
		local sup = view.supply
		if sup then
			heading("SUPPLIES: MATERIALS FOR THE FORGE", GOLD)
			note(string.format("Dearer than a Gate gives them, and only %d crystals and %d cores a year (AGE UP for more). This year: %d crystals and %d cores left.", sup.perYear.crystals, sup.perYear.cores, sup.crystalsLeft, sup.coresLeft))
			for _, n in { 1, 5 } do
				local price = sup.crystal * n
				local ok, why = can(sup.crystalsLeft >= n and (view.money or 0) >= price, if sup.crystalsLeft < n then (if sup.crystalsLeft <= 0 then "none left this year. AGE UP for more, or pick them up in Gates." else "only " .. sup.crystalsLeft .. " left this year.") else "you need " .. cash(price) .. ". Gates, bounties and city events pay.")
				local lines: { any } = {
					{ name = "Supply", text = string.format('<font color="#8fd3ff"><b>%d mana crystal%s</b></font> for %s', n, if n == 1 then "" else "s", cash(price)), color = C.text, size = 14 },
				}
				if not ok then
					table.insert(lines, whyLine(why))
				end
				block(Color3.fromRGB(143, 211, 255), lines, function(side)
					button(side, "BUY", FORGE, ok, function()
						act("fgSupply", { kind = "crystals", n = n })
					end)
				end)
			end
			for _, c in sup.cores or {} do
				local ok, why = can(sup.coresLeft > 0 and (view.money or 0) >= c.price, if sup.coresLeft <= 0 then "none left this year. AGE UP for more, or beat a Gate's boss." else "you need " .. cash(c.price) .. ". Gates, bounties and city events pay.")
				local lines: { any } = {
					{ name = "Supply", text = string.format('<font color="#c8a2ff"><b>%s-rank monster core</b></font> for %s', c.grade, cash(c.price)), color = C.text, size = 14 },
				}
				if not ok then
					table.insert(lines, whyLine(why))
				end
				block(Color3.fromRGB(200, 162, 255), lines, function(side)
					button(side, "BUY", FORGE, ok, function()
						act("fgSupply", { kind = "core", grade = c.gradeN })
					end)
				end)
			end
		end
		heading("WEAPONS: THE SHOP'S STOCK", FORGE)
		note("The same weapons and prices as the shop. A weapon you buy goes in your hand if it's empty, else in your stash: equip it from INVENTORY. Any weapon you own can be forged, in hand or in the stash.")
		-- a class to look at (your own first)
		local pick = buyClass or view.class or "all"
		local chips = new("Frame", { Name = "Classes", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = body }, {
			new("UIGridLayout", { CellSize = UDim2.fromOffset(if narrow then 96 else 104, 30), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		for i, c in { "all", table.unpack(CLASS_ORDER) } do
			local on = pick == c
			local b = new("TextButton", {
				Name = "Class_" .. c,
				LayoutOrder = i,
				AutoButtonColor = false,
				BackgroundColor3 = if on then FORGE else C.panelLo,
				Text = if c == "all" then "ALL" else string.upper(CLASS_NAMES[c] or c),
				TextColor3 = if on then C.onAccent else C.text,
				FontFace = F.displayMed,
				TextSize = 11,
				Parent = chips,
			}, { Kit.corner(6), Kit.stroke(if on then FORGE else C.stroke, 1, 0.5) })
			b.Activated:Connect(function()
				buyClass = c
				render()
			end)
		end
		local shown = 0
		for _, row in view.shop or {} do
			if pick ~= "all" and row.class ~= pick then
				continue
			end
			shown += 1
			local color = if row.shiny then GOLD else STAR_COLOR[row.stars or 1] or C.text
			local ok, why = can(row.enabled, row.reason)
			local lines: { any } = {
				{ name = "WeaponName", text = string.format('<font color="%s"><b>%s</b></font>%s', hex(color), row.name, if row.shelf then ' <font color="#ffc85a">(this year only)</font>' else ""), color = C.text, size = 14 },
				{ name = "Facts", text = string.format("%s · %s-grade %s · %s · power %s · %s", WeaponCard.stars(row.stars or 1, row.shiny), row.grade or "?", string.lower(row.family or ""), CLASS_NAMES[row.class or ""] or "any class", tostring(row.power or "?"), cash(row.price)), size = 12 },
			}
			if not ok then
				table.insert(lines, whyLine(why))
			end
			block(color, lines, function(side)
				button(side, "BUY", FORGE, ok, function()
					act("fgBuy", { id = row.id })
				end)
			end)
		end
		if shown == 0 then
			note(if pick == "all" then "Nothing for sale this year." else "No " .. (CLASS_NAMES[pick] or pick) .. " weapons for sale this year. Try ALL.", C.faint)
		end
	end
	-- ── SELL: your weapons, for what the workshop pays ──
	local function sellPage()
		heading("SELL TO THE WORKSHOP", FORGE)
		note(string.format("The workshop pays about a third of a weapon's worth (and a quarter of what its enchants cost). For more, list it on the Hunters' Market, which keeps %d%%.", math.floor(((view.economy and view.economy.fee) or 0.1) * 100 + 0.5)))
		if #(view.sell or {}) == 0 then
			note("You have no weapons to sell.", C.faint)
			return
		end
		for _, row in view.sell or {} do
			local color = if row.shiny then GOLD else STAR_COLOR[row.stars or 1] or C.text
			local ok, why = can(row.enabled, row.reason)
			local armed = sellArmed == row.id
			local lines: { any } = {
				{ name = "WeaponName", text = string.format('<font color="%s"><b>%s</b></font>%s', hex(color), row.name, if row.inHand then ' <font color="#9aa6c0">(in hand)</font>' else ""), color = C.text, size = 14 },
				{ name = "Pay", text = "The workshop pays " .. cash(row.pay) .. ".", size = 12 },
			}
			if not ok then
				table.insert(lines, whyLine(why))
			elseif armed then
				table.insert(lines, { name = "Sure", text = "Press SURE? SELL to sell it. Nothing comes back.", color = C.crimsonHi, size = 12 })
			end
			block(color, lines, function(side)
				button(side, if armed then "SURE? SELL" else "SELL", if armed then C.crimson else FORGE, ok, function()
					if sellArmed ~= row.id then
						sellArmed = row.id
						render()
						return
					end
					sellArmed = nil
					act("fgSell", { id = row.id })
				end)
			end)
		end
	end

	local function armorPage()
		local a=view.armor
		heading("ARMOUR   /   "..(a and a.name.."  "..string.rep("★",a.stars or 1) or "Nothing equipped"),GOLD)
		if not a then
			note("Equip armour in Gear. Try a Raid Vest from the shop or find coats and shells in Gate crystals.",C.text)
			return
		end
		note("Every 6 rune upgrades add a star, up to 5. Each extra star cuts monster damage by 1.5%. Defensive runes reduce monster damage by up to 32% combined.")
		for _,row in a.rows do
			local ok,why=can(row.ok,row.why)
			local color=if row.level==5 then GOLD elseif ok then C.good else C.sub
			local lines={
				{text=row.name.."    "..string.rep("◆ ",row.level)..string.rep("◇ ",5-row.level),color=color,font=F.uiBold,size=15},
				{text=row.text,color=C.text},
				{text=if row.cost then costText(row.cost) else "Complete",color=GOLD},
			}
			if row.cost and not ok then table.insert(lines,whyLine(why)) end
			block(color,lines,if row.cost then function(side)
				button(side,"Upgrade to "..(row.level+1),color,ok,function()
					act("fgForge",{gear=a.id,ward=row.key,level=row.level})
				end)
			end else nil)
		end
	end
	local function rulesPage()
		heading("PICK A WEAPON IN BAG")
		note("Every step at the Forge is certain. You see the cost before the button; pay it and the weapon is changed, every time. No failures, no breaks, nothing sold for Robux.", C.text)
		heading("STARS")
		note("Five stars give ×2.55 base power. Each new star opens one more enchant slot. A Shiny weapon has one slot more and costs half as much again to forge.")
		heading("ENCHANTS")
		note("One slot per star, plus one for Shiny. One of each enchant a weapon. Levels I to V, each dearer than the last (×1, ×2, ×4, ×9, ×20), and dearer on a higher-grade weapon. Taking one off costs too, and nothing comes back. Enchants stay on the weapon wherever it goes: your stash, the Market, an heir.")
		heading("MATERIALS")
		note("Mana crystals: every Gate has them (a shard of each crystal you collect in the city, chests, cleared Gates, a raid's spoils). Monster cores: a Gate's boss carries one, graded by the Gate; every third chest holds one too. A step on a weapon takes cores of its grade or better (the lowest are used first). The first star (★ to ★★) and enchant levels I and II need no cores at all. The Forge also sells both, on the BUY tab: dear, and only so many a year.")
		heading("WEAPON LEVELS")
		note("A weapon grows as you use it: every hit, every monster it finishes, every Gate it clears. Each level past the first adds 1% to its damage, up to level 20. Stars, enchants and shine stay as they are, and the level stays with the weapon when you forge it.")
		heading("WHERE TO WORK")
		note("You can look at this screen anywhere, but you work at a forge: the weaponsmith on Market Street (the Forge marker on the city map), a forge stall in another city, or the anvil in your own home (apartment tier 2).")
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
			'Money <font color="#ffc85a"><b>%s</b></font>  ·  Mana crystals <font color="#8fd3ff"><b>%d</b></font>  ·  Monster cores <font color="#c8a2ff">%s</font>',
			cash(view.money),
			view.crystals or 0,
			table.concat(cores, ", ")
		)
		if narrow then
			sub.Text=string.format("%s    •    %d crystals",cash(view.money),view.crystals or 0)
			note("Cores   "..table.concat(cores,"   "),C.sub)
		end
		if message then
			Kit.text({ Name = "Message", Text = message.text, FontFace = F.uiBold, TextSize = 13, TextColor3 = if message.good then C.good else C.crimsonHi, LayoutOrder = nextOrder(), Parent = body })
		end
		-- (away from a forge: where to go, before anything else)
		if tab == "craft" then
			-- (the CRAFT tab says where its own benches are)
		elseif view.away then
			block(C.crimson, { { name = "Away", text = view.away, color = C.text, size = 13 } }, nil)
		elseif view.at then
			note(if view.at == "home" then "At your own anvil, at home." else "At the forge.", C.good)
		end
		if tab == "weapon" then
			weaponPage()
		elseif tab=="armor" then armorPage()
		elseif tab=="workshop" then workshop()
		elseif tab == "craft" then
			craftPage()
        elseif tab == "list" then
			listPage()
		elseif tab == "buy" then
			buyPage()
		elseif tab == "sell" then
			sellPage()
		else
			rulesPage()
		end
	end

	m.tab("weapon", "WEAPON", function()
		tab = "weapon"
		render()
	end)
	m.tab("armor","ARMOUR",function()
		tab="armor"
		render()
	end)
	m.tab("workshop","WORKSHOP",function()
        tab="workshop"
        render()
    end)
	m.tab("craft", "CRAFT", function()
		tab = "craft"
		render()
		task.spawn(act, "crView", nil)
	end)
    m.tab("list", "BAG", function()
		tab = "list"
		render()
	end)
	m.tab("buy", "BUY", function()
		tab = "buy"
		render()
	end)
	m.tab("sell", "SELL", function()
		tab = "sell"
		sellArmed = nil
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
			if id == "craft" and not craft then
				task.spawn(act, "crView", nil)
			end
		end,
	}
end

return ForgeUI
