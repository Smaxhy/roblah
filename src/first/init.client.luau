--[[
	THE FIRST SCREEN (ReplicatedFirst: it arrives before anything else in the game).

	The loading screen itself (client/UI/LoadingScreen: the project file puts a copy here, with the Theme and
	the Logo it needs), up from the first moment, while the code and the models arrive. The game takes this very
	screen over when it is here (client/init: LoadingScreen.current, h.taken): one screen, one bar, one line of
	words, and nothing to jump between.

	How much there is to come the installer says (Install.server: the "Pieces" attribute on the shared code
	and on the client). It never holds the game: whatever screen of the game is up, this one goes.
]]
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NEXT = { "BitLevelingTitle", "OpeningCutsceneGui", "OpeningSevenGui", "BitLevelingRescue" }
local STUCK = 75 -- seconds until it says so

local me = Players.LocalPlayer
local pg = me:WaitForChild("PlayerGui")

local function isUp(): boolean
	for _, name in NEXT do
		if pg:FindFirstChild(name, true) then
			return true
		end
	end
	return false
end
if isUp() or pg:FindFirstChild("BitLevelingLoading") then
	return
end

pcall(function()
	(require(script:WaitForChild("Theme")) :: any).apply({ style = "hunter" })
end)
-- (a place built without it goes on with Roblox's own loading screen)
local screen = script:WaitForChild("LoadingScreen", 5)
if not screen then
	warn("[BitLeveling] the first screen has no LoadingScreen in this place file")
	return
end
local LoadingScreen: any = require(screen)
local ls = LoadingScreen.show(pg, {})
pcall(function()
	ReplicatedFirst:RemoveDefaultLoadingScreen()
end)

-- how much of what's coming is here: 0 to 1, or nil while nobody has said how much it is
local function here(): number?
	local got, want = 0, 0
	local shared = ReplicatedStorage:FindFirstChild("LifeSim")
	local runtime = pg:FindFirstChild("LifeSimRuntime")
	for _, r: any in { shared or false, (runtime and runtime:FindFirstChild("LifeSimClient")) or false } do
		local n = r and r:GetAttribute("Pieces")
		if type(n) == "number" and n > 0 then
			want += n
			got += math.min(n, #r:GetDescendants())
		end
	end
	return if want > 0 then got / want else nil
end

local began = os.clock()
while not ls.taken and ls.gui.Parent and not isUp() do
	local ok, share = pcall(here)
	if ok and share then
		ls.set(share * LoadingScreen.DOWNLOAD)
	end
	if os.clock() - began > STUCK then
		ls.step("Still nothing? Leave and join again.")
	end
	task.wait(0.1)
end
if not ls.taken and ls.gui.Parent then
	ls.finish()
end
