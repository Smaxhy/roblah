--[[
	THE FILMS (client/Films): one-shot effects of a quarter of a minute, played round the player's own body.
		Films.play("sixwings" | "volcano", o?) -> boolean      yields until it is over; false when it couldn't run
			o.tier       "low" | "mid" | "high" (else Films.tier, else guessed from this computer)
			o.character  whose body (else the player's own)
			o.hud        a function that hides the game's screens and returns one that shows them again
			o.onBeat     (name, t) at every beat of the film (the game plays its own sounds on them)
			o.say        (0..1) while it is being built
			o.from, o.to  only that stretch of it (seconds): moves use one
			o.onDone     when it is over, whatever happened
		Films.warm(name) makes its shapes beforehand (yields)       Films.forget() lets all kept shapes go
		Films.stop()     ends the one that plays, everything given back
		Films.playing    its name, or nil
	The film's sums: client/Films/<name>; its hands: client/Films/Kit. Offline: tools/films/shoot.
]]
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local FilmKit = require(script:WaitForChild("Kit"))

local Films: any = { playing = nil, tier = nil :: string?, last = nil }
local WHERE = { sixwings = "SixWings", volcano = "Volcano", system = "System", systemend = "SystemEnd", inherit = "Inherit", bridge = "Bridge" }
Films.NAMES = WHERE
-- what is known of this Hunter, for a film that writes it down: a function -> { strength = 120, agility = ... }
Films.facts = nil :: (() -> any)?
local stopping = false

function Films.has(name: string): boolean
	return WHERE[name] ~= nil and script:FindFirstChild(WHERE[name]) ~= nil
end
function Films.stop()
	stopping = Films.playing ~= nil
end
-- makes its shapes beforehand, a few thousandths of a second a frame, and keeps them: then it starts at once when it is played
function Films.warm(name: string): boolean
	if Films.playing or not Films.has(name) then
		return false
	end
	local kit: any = nil
	local ok, why = pcall(function()
		kit = FilmKit.new({ tier = Films.tier or FilmKit.guess(), bare = true })
		kit.only, kit.budget = "meshes", 0.002
		require(script:WaitForChild(WHERE[name])).new(kit)
		kit:build()
	end)
	if kit then
		pcall(kit.destroy, kit)
	end
	if not ok then
		warn("[Films] " .. name .. ", getting it ready: " .. tostring(why))
	end
	return ok
end
-- forgets the shapes that were kept (their memory)
function Films.forget()
	if not Films.playing then
		FilmKit.forget()
	end
end
function Films.play(name: string, o: any?): boolean
	o = o or {}
	if Films.playing or not Films.has(name) then
		return false
	end
	Films.playing, stopping = name, false
	local player = Players.LocalPlayer
	local kit, film, show = nil, nil, nil
	local step: any = nil
	local good, why = pcall(function()
		local asked = o.tier or Films.tier
		local tier = asked or FilmKit.guess()
		while true do
			kit = FilmKit.new({ tier = tier, character = o.character or (player and player.Character), origin = o.origin })
			if Films.facts then
				local ok, facts = pcall(Films.facts)
				kit.facts = if ok then facts else nil
			end
			film = require(script:WaitForChild(WHERE[name])).new(kit)
			if not kit:build(o.say) or stopping then
				error("stopped", 0)
			end
			-- (its heaviest moment is worked out once beforehand: too slow here, and it is built a size smaller)
			local cost = if film.trial and not asked then film.trial() else 0
			if cost < 0.011 or tier == "low" then
				break
			end
			kit:destroy()
			tier = if tier == "high" and cost < 0.02 then "mid" else "low"
			Films.tier = tier
		end
		if o.hud then
			local ok, back = pcall(o.hud)
			show = if ok and type(back) == "function" then back else nil
		end
		kit:take()
		local t = o.from or 0
		local over = math.min(o.to or film.length, film.length)
		local beat = 1
		-- (by their time, however they are written down: each is called at its own moment)
		local beats = table.clone(film.beats or {})
		table.sort(beats, function(a, b)
			return a[1] < b[1]
		end)
		while beats[beat] and beats[beat][1] < t do
			beat += 1
		end
		local done = false
		local slow = 0
		local failed: string? = nil
		film.at(t)
		kit:flush()
		RunService:BindToRenderStep("LifeSimFilm", Enum.RenderPriority.Last.Value, function(dt)
			if done then
				return
			end
			-- (a hitch stops the clock for its length: no moment is ever skipped)
			t += math.min(dt, 0.07)
			slow = slow * 0.95 + dt * 0.05
			if t >= over or stopping then
				done = true
				kit.finished = not stopping
				return
			end
			local ok, err = pcall(function()
				film.at(t)
				kit:flush()
			end)
			if not ok then
				failed, done = tostring(err), true
				return
			end
			while beats[beat] and beats[beat][1] <= t do
				if o.onBeat then
					task.spawn(o.onBeat, beats[beat][2], beats[beat][1])
				end
				beat += 1
			end
			if o.onTime then
				o.onTime(t)
			end
		end)
		step = true
		while not done do
			RunService.Heartbeat:Wait()
		end
		Films.last = { name = name, tier = tier, t = t, frame = slow, report = kit.report }
		if failed then
			error(failed, 0)
		end
	end)
	if step then
		RunService:UnbindFromRenderStep("LifeSimFilm")
	end
	if kit then
		local ok, err = pcall(kit.destroy, kit)
		if not ok then
			warn("[Films] " .. name .. ", putting it away: " .. tostring(err))
		end
	end
	if show then
		pcall(show)
	end
	Films.playing = nil
	if not good and why ~= "stopped" then
		warn("[Films] " .. name .. ": " .. tostring(why))
	end
	if o.onDone then
		pcall(o.onDone, good)
	end
	return good
end
return Films
