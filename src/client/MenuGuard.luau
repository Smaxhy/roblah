--[[
	SOMETHING IS ALWAYS ON THE SCREEN (the owner's picture of Jan 2: only the city, no title, no PLAY).
	Once the opening is over, this looks twice a second whether any screen of the game can be seen: on, with
	something on it. Two seconds without, and the screens that were switched off are switched on; if that
	isn't it, the menu is opened again; if that isn't it either, the app starts again.

		MenuGuard.start()              once; it runs as long as the player is here
		MenuGuard.seen() -> string?    the first thing of the game somebody can read or look at now
		MenuGuard.count                how often it had to step in
	It keeps still while a film, a story scene or the walked city has the screen: those have no menu.
]]
local Players = game:GetService("Players")

local MenuGuard: any = { count = 0, running = false }
MenuGuard.AFTER = 2 -- seconds with nothing to see
MenuGuard.SCENE = 15 -- and while the app says it is busy with a scene

-- (these lie over a screen; alone they aren't one)
local EXTRA = { LifeSimQuickBar = true, LifeSimToast = true, LifeSimBack = true, LifeSimFX = true, ActorsWings = true, TitleWipe = true, BitLevelingCurtain = true }
-- (and these are the app's own, never off at home)
local HOME = { "LifeSimMain", "LifeSimBack", "LifeSimSide", "LifeSimSheets", "LifeSimModal", "LifeSimToast", "LifeSimQuickBar" }

local function here(name: string): any
	local m = script.Parent:FindFirstChild(name)
	local ok, mod = pcall(require, m :: any)
	return if m and ok then mod else nil
end
local function playerGui(): Instance?
	return Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerGui")
end

local function look(o: Instance): string?
	for _, c in o:GetChildren() do
		if c:IsA("GuiObject") then
			if not c.Visible or (c:IsA("CanvasGroup") and c.GroupTransparency > 0.95) then
				continue
			end
			if (c:IsA("TextLabel") or c:IsA("TextButton")) and c.TextTransparency < 0.9 and string.find(c.Text, "%S") and c.AbsoluteSize.X > 2 and c.AbsoluteSize.Y > 2 then
				return c:GetFullName()
			end
			local deeper = look(c)
			if deeper then
				return deeper
			end
		elseif c:IsA("Folder") then
			local deeper = look(c)
			if deeper then
				return deeper
			end
		end
	end
	return nil
end
function MenuGuard.seen(): string?
	local pg = playerGui()
	for _, g in if pg then pg:GetChildren() else {} do
		if g:IsA("ScreenGui") and g.Enabled and not EXTRA[g.Name] then
			local at = look(g)
			if at then
				return at
			end
		end
	end
	return nil
end

-- (something else has the screen, and is meant to have it)
local function taken(): boolean
	local Films, Live, Cine = here("Films"), here("HunterLive"), here("Cinematics")
	local pg = playerGui()
	return (Films ~= nil and Films.playing ~= nil)
		or (Live ~= nil and Live.walking == true)
		or (Cine ~= nil and Cine.active ~= nil and Cine.active() == true)
		or (pg ~= nil and pg:FindFirstChild("OpeningCutsceneGui") ~= nil)
end

local function restart()
	local App = here("App")
	if App then
		App.reset()
		App.start()
	end
end
local STEPS = {
	{ "its screens are switched on again", function()
		local Seven, pg = here("OpeningSeven"), playerGui()
		if Seven then
			Seven.clear()
		end
		for _, name in HOME do
			local g: any = pg and pg:FindFirstChild(name)
			if g then
				g.Enabled = true
			end
		end
	end },
	{ "the menu is opened again", function()
		local App = here("App")
		local ctx = App and App.ctx
		if ctx and ctx.actions and ctx.actions.showMenu then
			ctx.actions.showMenu()
		else
			restart()
		end
	end },
	{ "the app starts again", restart },
}

-- (for the Output: what each screen was at that moment)
local function state(): string
	local out = {}
	local pg = playerGui()
	for _, g in if pg then pg:GetChildren() else {} do
		if g:IsA("ScreenGui") then
			table.insert(out, g.Name .. (if g.Enabled then "" else " (off)"))
		end
	end
	return table.concat(out, ", ")
end

function MenuGuard.start()
	if MenuGuard.running then
		return
	end
	MenuGuard.running = true
	task.spawn(function()
		local since, tried = os.clock(), 0
		while true do
			task.wait(0.5)
			local ok, err = pcall(function()
				if taken() or MenuGuard.seen() then
					since = os.clock()
					if tried > 0 and MenuGuard.seen() then
						tried = 0
					end
					return
				end
				local App = here("App")
				local st = App and App.ctx and App.ctx.state
				local scene = st and (st.cinema or st.applying or st.busy)
				if os.clock() - since < (if scene then MenuGuard.SCENE else MenuGuard.AFTER) then
					return
				end
				-- (the first is free; the others get time to come up)
				tried = tried % #STEPS + 1
				since = if tried == 1 then os.clock() - MenuGuard.AFTER else os.clock() + 2 * tried
				MenuGuard.count += 1
				warn("[BitLeveling] nothing of the game was on the screen: " .. STEPS[tried][1] .. ". Screens: " .. state())
				task.spawn(function()
					local fine, why = pcall(STEPS[tried][2])
					if not fine then
						warn("[BitLeveling] " .. STEPS[tried][1] .. ": " .. tostring(why))
					end
				end)
			end)
			if not ok then
				warn("[BitLeveling] the menu's guard: " .. tostring(err))
			end
		end
	end)
end

return MenuGuard
