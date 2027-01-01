--[[
	WHAT THE MOD MENU DOES ON THE TESTER'S OWN SCREEN (server/AdminTools/Actions rows with c = ...).
	Nothing here changes the game: it slows this screen's effects, shows what a dummy took, and
	paints the ground a move looked at. The server only sends an admin's screen anything to show.

		AdminLocal.run[c](ctx, job, mem) -> { ok, toast? , error?, shut? }
		AdminLocal.start(ctx)        listens (once), called when an admin's menu first opens
		AdminLocal.show(msg)         a { test = ... } message from server/AdminTools/Fight
]]

local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)
local Format = require(script.Parent.Format)

local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local AdminLocal = { run = {} :: { [string]: any } }
local L: any = AdminLocal

local function fxLib(): any
	local ok, m = pcall(function()
		return require(script.Parent.Parent:FindFirstChild("CombatFx") :: any)
	end)
	return if ok then m else nil
end

-- ── the layer the panels stand on ──
local gui: ScreenGui? = nil
function L.layer(): ScreenGui
	if not gui or not gui.Parent then
		gui = new("ScreenGui", { Name = "LifeSimModTools", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 40, Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui") })
	end
	return gui :: ScreenGui
end

-- ── slow motion: this screen's effects, at a share of their speed ──
local slowed: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
local slowConn: RBXScriptConnection? = nil
function L.slow(to: number)
	local s = math.clamp(tonumber(to) or 1, 0.05, 1)
	local fx = fxLib()
	if fx then
		fx.testScale = s
	end
	if slowConn then
		slowConn:Disconnect()
		slowConn = nil
	end
	for e, was in slowed do
		pcall(function()
			(e :: any).TimeScale = was
		end)
	end
	table.clear(slowed)
	if s < 1 then
		local function take(e: Instance)
			if e:IsA("ParticleEmitter") and slowed[e] == nil then
				slowed[e] = e.TimeScale
				e.TimeScale = e.TimeScale * s
			end
		end
		pcall(function()
			for _, e in workspace:GetDescendants() do
				take(e)
			end
			slowConn = workspace.DescendantAdded:Connect(take)
		end)
	end
end
function L.run.slow(_ctx: any, job: any): any
	local to = tonumber(job.payload and job.payload.to) or 1
	L.slow(to)
	return { ok = true, toast = if to >= 1 then "Full speed again." else "Effects run at " .. math.floor(to * 100 + 0.5) .. "% on your screen." }
end

-- ── what the effects are drawn with, on this screen ──
function L.run.pictures(_ctx: any, job: any): any
	local fx = fxLib()
	if not fx or not fx.pictures then
		return { error = "The effects aren't loaded yet." }
	end
	local ours = fx.pictures(job.payload and job.payload.ours == true)
	return { ok = true, toast = if ours then "Effects use our own pictures. If they vanish, switch back to Roblox." else "Effects use Roblox's particles and beams." }
end

-- ── cutscenes ── (client/Cinematics registers them; whatever is there is offered)
local function films(): any
	local ok, m = pcall(function()
		return require(script.Parent.Parent:FindFirstChild("Cinematics") :: any)
	end)
	return if ok then m else nil
end
-- (what each is called; one this doesn't know goes by its own id)
local FILM = {
	gateEnter = "Going into a Gate", doorCloses = "The Double Dungeon's door closes", gateCleared = "Gate cleared", gateFailed = "Gate failed",
	gateOpen = "A Gate opens in the street", worldBoss = "A world boss rises", crownRise = "A colossus rises", eventStart = "A city event starts",
	rankUp = "Rank up", classUp = "Class upgrade", crowning = "The crowning at the class trials", generic = "Fly to a place",
}
-- (these need the boss, or a rival, standing there: "Watch a boss come in" has them)
local NEEDS = { bossIntro = true, midBoss = true, bossPhase = true, lastBlow = true, duel = true }
function L.names(cat: any)
	cat.scenes = {}
	local M = films()
	for id in (M and type(M.KINDS) == "table" and M.KINDS) or {} do
		if not NEEDS[id] then
			table.insert(cat.scenes, { id = id, name = FILM[id] or (string.gsub(id, "(%l)(%u)", "%1 %2")) })
		end
	end
	table.sort(cat.scenes, function(a, b)
		return a.name < b.name
	end)
end
function L.unseen()
	local M = films()
	if M and M.forget then
		M.forget()
	end
end
-- the opening, over whatever is on the screen (client/OpeningSeven; story: client/OpeningCutscene; Skip ends it)
function L.run.opening(ctx: any, job: any): any
	local ok, film = pcall(function()
		return require(script.Parent.Parent:FindFirstChild("OpeningCutscene") :: any)
	end)
	local okSeven, seven = pcall(function()
		return require(script.Parent.Parent:FindFirstChild("OpeningSeven") :: any)
	end)
	if not (ok and film and film.play and okSeven and seven) then
		return { ok = false, error = "The opening isn't here." }
	end
	local story = job.payload ~= nil and job.payload.story == true
	local you = film.mine(ctx.state and ctx.state.life)
	task.delay(0.4, function()
		local good, why
		if story then
			good, why = pcall(film.play, "full", nil, nil, { you = you })
		else
			good, why = pcall(seven.play, { you = you })
		end
		if not good then
			warn("[mod menu] the opening: " .. tostring(why))
			if ctx.toast then
				ctx.toast("The opening stopped early. The report has why.")
			end
		end
	end)
	return { ok = true, toast = "The opening. Skip ends it.", shut = true }
end
function L.run.scene(_ctx: any, job: any): any
	local M = films()
	local id = job.payload and job.payload.id
	if not (M and M.play and M.KINDS and M.KINDS[id]) then
		return { ok = false, error = "That cutscene isn't here." }
	end
	local ch = game:GetService("Players").LocalPlayer.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return { ok = false, error = "Walk the city first." }
	end
	pcall(L.unseen)
	local p, look = root.Position, root.CFrame.LookVector
	local to = p + look * 30
	local ok, why = M.play({
		fx = "cine", kind = id, at = { to.X, to.Y, to.Z }, look = { p.X, p.Y, p.Z }, title = "Test", sub = FILM[id] or id,
		rank = 5, tier = 3, from = 4, to = 5, name = "Test", _test = true,
	})
	if not ok then
		return { ok = false, error = if why == "off" then "Cutscenes are off in Settings." else "It can't play here (" .. tostring(why) .. ")." }
	end
	return { ok = true, toast = "Playing: " .. (FILM[id] or id) .. "." }
end

-- ── the dummy's numbers ──
local board: any = nil
local function hideBoard()
	if board then
		board.frame:Destroy()
		board = nil
	end
end
local function showBoard(d: any)
	if not board or not board.frame.Parent then
		local frame = new("Frame", { Name = "DummyBoard", BackgroundColor3 = C.panel, BackgroundTransparency = 0.12, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.42, 0), Size = UDim2.fromOffset(196, 132), Parent = L.layer() }, { Kit.corner(10), Kit.stroke(C.strokeHi, 1, 0.7), Kit.padding(10, 12, 10, 12) })
		new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -28, 0, 18), Text = "Training dummy", FontFace = F.uiBold, TextSize = 13, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, Parent = frame })
		local x = new("TextButton", { Name = "DummyClose", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 8, 0, -8), Size = UDim2.fromOffset(32, 32), Text = "x", FontFace = F.uiBold, TextSize = 14, TextColor3 = C.sub, Parent = frame })
		x.Activated:Connect(hideBoard)
		local rows = {}
		for i, k in { { "last", "Last hit" }, { "best", "Biggest" }, { "dps", "A second" }, { "sum", "In 10 seconds" } } do
			local y = 24 + (i - 1) * 22
			new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, y), Size = UDim2.new(0.55, 0, 0, 20), Text = k[2], FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, Parent = frame })
			rows[k[1]] = new("TextLabel", { Name = "Dummy_" .. k[1], BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, y), Size = UDim2.new(0.45, 0, 0, 20), Text = "0", FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Right, Parent = frame })
		end
		board = { frame = frame, rows = rows }
	end
	for k, label in board.rows do
		label.Text = Format.number(tonumber(d[k]) or 0)
	end
	board.rows.last.TextColor3 = if d.crit then C.accentHi else C.text
end

-- ── the ground a move looked at ──
local shown = 0
local function area(a: any)
	if shown > 24 then
		return
	end
	shown += 1
	local at = Vector3.new(a.at[1], a.at[2], a.at[3])
	local part = Instance.new("Part")
	part.Name = "ModHitArea"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Theme.tint.red
	part.Transparency = 0.72
	if a.kind == "line" and type(a.b) == "table" then
		local dir = Vector3.new(a.b[1], 0, a.b[3])
		dir = if dir.Magnitude > 0.01 then dir.Unit else Vector3.new(0, 0, -1)
		local len, wide = tonumber(a.c) or 10, tonumber(a.w) or 4
		part.Size = Vector3.new(wide * 2, 0.2, len)
		part.CFrame = CFrame.lookAt(at + dir * len / 2 - Vector3.new(0, 2.6, 0), at + dir * len - Vector3.new(0, 2.6, 0))
	else
		local r = tonumber(a.b) or 6
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(0.2, r * 2, r * 2)
		part.CFrame = CFrame.new(at - Vector3.new(0, 2.6, 0)) * CFrame.Angles(0, 0, math.rad(90))
	end
	part.Parent = workspace.CurrentCamera or workspace
	task.delay(0.6, function()
		part:Destroy()
		shown -= 1
	end)
end

function L.show(msg: any)
	if type(msg) ~= "table" then
		return
	end
	if msg.dummy then
		showBoard(msg.dummy)
	end
	if msg.area then
		pcall(area, msg.area)
	end
	if msg.off then
		hideBoard()
		L.slow(1)
	end
end

local listening = false
function L.start(_ctx: any)
	if listening then
		return
	end
	listening = true
	task.spawn(function()
		local ok, event = pcall(function()
			return game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Remotes"):WaitForChild("HunterLive", 30)
		end)
		if ok and event then
			(event :: RemoteEvent).OnClientEvent:Connect(function(d)
				if type(d) == "table" and d.test then
					L.show(d.test)
				end
			end)
		end
	end)
end

-- (the Checks page: the numbers, the walk, the report)
L.checks = require(script.Parent.AdminChecks)
L.checks.attach(L)

return AdminLocal
