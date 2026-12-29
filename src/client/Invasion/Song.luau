--[[
	THE MUSIC OF THE MONARCH INVASION (client). The game's one music player does the playing (client/Music); this
	says which of its cues fits what is on, and client/MusicWatch asks for it twice a second:

		warning   the city's own music goes on; the last seconds are quiet: only the tear hums
		waves     a fight in the streets
		hush      nothing at all, until it has landed
		stage1    a world boss
		scene     it goes on under the scene
		stage2    the biggest track there is
		ending    a win's fanfare, or the city again

	Your own: Hunter/Invasion/Hooks.sounds.music1 (first form) and music2 (second form), looped. While one of them
	plays the game's own music is still. Whoever is far away (Config.reach) hears the city as always.
]]
local Song = {}

Song.CUE = { waves = "streetBreak", stage1 = "worldBoss", scene = "worldBoss", stage2 = "bossLast" }
Song.LANDS = 3.2 -- seconds into its arrival: from here on the fight's track

function Song.new(env: any): any
	local kit = env.kit
	local it: any = {}
	local d: any = nil
	local own: any = nil -- { name, stop }
	local quiet: string? = nil

	local function silence(): string
		if not quiet then
			local ok, M = pcall(function()
				return require(script.Parent.Parent:FindFirstChild("Music") :: any) :: any
			end)
			quiet = if ok and M then M.QUIET else "quiet"
		end
		return quiet :: string
	end
	local function near(): boolean
		local p = kit.eye()
		local at = d and type(d.at) == "table" and d.at
		if not p or not at then
			return true
		end
		return math.sqrt((p.X - at[1]) ^ 2 + (p.Z - at[3]) ^ 2) <= env.cfg.reach
	end
	-- a track of your own for this form: it starts with it and fades out after it
	local function mine(name: string?)
		if own and own.name ~= name then
			own.stop(1.5)
			own = nil
		end
		local row: any = { name = name }
		if name and not own and kit.id("sounds", name, function()
			if own == row then
				own = nil -- (it doesn't come: the game's own track for this form)
			end
		end) then
			own = row
			row.stop = kit.hum(name, nil, nil, 0.55)
		end
	end

	-- the cue for this moment; nil: whatever the city would play anyway
	function it.cue(): string?
		if not d or not near() then
			return nil
		end
		if own then
			return silence()
		end
		local left = (d.ends or 0) - env.now()
		if d.name == "warning" then
			return if left < 7 then silence() else nil
		elseif d.name == "hush" then
			return silence()
		elseif d.name == "arrival" then
			return if env.now() - (d.began or 0) < Song.LANDS then silence() else Song.CUE.stage1
		end
		return Song.CUE[d.name]
	end

	function it.state(_self: any, state: any, was: any, late: any)
		d = state
		mine(if d.name == "stage1" or d.name == "scene" then "music1" elseif d.name == "stage2" then "music2" else nil)
		pcall(function()
			local M = require(script.Parent.Parent:FindFirstChild("Music") :: any) :: any
			-- (the next one is there before it is needed: it starts with the blow, not a second after it)
			if d.name == "waves" or d.name == "hush" then
				M.prepare(Song.CUE.stage1)
			elseif d.name == "stage1" then
				M.prepare(Song.CUE.stage2)
			elseif d.name == "ending" and d.outcome == "won" and was and not late and near() then
				M.sting("win")
			end
		end)
	end
	function it.clear()
		d = nil
		mine(nil)
	end
	return it
end

return Song
