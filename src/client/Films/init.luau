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
			o.onEnd      (END) when it is over, skipped too: how its last picture stands to the Hunter, if it is the game's own
			o.wall       by the clock on the wall: as long as it says, however slow the computer (else a hitch stops it)
			o.made       one that Films.make got ready
		Films.make(name, o?) -> made?         builds all of it, hidden (yields), to be played later; made.drop() puts it away
			o.quick      the size by what is known of this computer, nothing measured (under a loading screen all is slow)
			o.stop       () -> boolean: nobody wants it any more
		Films.warm(name) makes its shapes beforehand (yields)       Films.forget() lets all kept shapes go
		Films.stop()     ends the one that plays, everything given back       Films.abandon() the same for one that hangs
		Films.playing    its name, or nil
	The film's sums: client/Films/<name>; its hands: client/Films/Kit. Offline: tools/films/shoot.
]]
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local FilmKit = require(script:WaitForChild("Kit"))

local Films: any = { playing = nil, tier = nil :: string?, last = nil }
local WHERE = { sixwings = "SixWings", volcano = "Volcano", system = "System", systemend = "SystemEnd", inherit = "Inherit", bridge = "Bridge" }
Films.NAMES = WHERE
Films.STEP = 0.2 -- seconds: one picture never brings it further than this
Films.SETTLE = 1.1 -- seconds: so long a film that has an END takes to come to the light of the place it ends in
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
-- (quick: under a loading screen, where nothing else moves)
function Films.warm(name: string, quick: boolean?): boolean
	if Films.playing or not Films.has(name) then
		return false
	end
	local kit: any = nil
	local ok, why = pcall(function()
		kit = FilmKit.new({ tier = Films.tier or FilmKit.guess(quick), bare = true })
		kit.only, kit.budget = "meshes", if quick then 0.012 else 0.002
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
-- builds a film's stage: a size smaller when its heaviest moment would be too much for this computer
local function stage(name: string, o: any, tier: string, asked: string?, stop: () -> boolean): (any, any, string)
	local kit: any, film: any = nil, nil
	local player = Players.LocalPlayer
	local good, why = pcall(function()
		while true do
			kit = FilmKit.new({ tier = tier, character = o.character or (player and player.Character), origin = o.origin })
			kit.budget = o.budget
			if Films.facts then
				local ok, facts = pcall(Films.facts)
				kit.facts = if ok then facts else nil
			end
			film = require(script:WaitForChild(WHERE[name])).new(kit)
			-- (stopped while it is being built: the building hears it, and doesn't go on for another minute)
			local watch = task.spawn(function()
				while not kit.built and not kit.dead do
					if stop() then
						kit.stop = true
						return
					end
					task.wait(0.1)
				end
			end)
			local built = kit:build(o.say)
			pcall(task.cancel, watch)
			if not built or stop() then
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
	end)
	if not good then
		if kit then
			pcall(kit.destroy, kit)
		end
		error(why, 0)
	end
	return kit, film, tier
end
function Films.make(name: string, o: any?): any
	o = o or {}
	if Films.playing or not Films.has(name) then
		return nil
	end
	local asked = o.tier or Films.tier
	local kit: any, film: any, tier: any = nil, nil, nil
	local good, why = pcall(function()
		kit, film, tier = stage(name, o, asked or FilmKit.guess(o.quick), asked, o.stop or function()
			return false
		end)
	end)
	if not good then
		if why ~= "stopped" then
			warn("[Films] " .. name .. ", getting it ready: " .. tostring(why))
		end
		return nil
	end
	local made: any = { name = name, kit = kit, film = film, tier = tier }
	function made.drop()
		if not made.gone then
			made.gone = true
			pcall(kit.destroy, kit)
		end
	end
	return made
end
function Films.play(name: string, o: any?): boolean
	o = o or {}
	if Films.playing or not Films.has(name) or (o.made and (o.made.gone or o.made.name ~= name)) then
		return false
	end
	Films.playing, stopping = name, false
	local kit, film, show = nil, nil, nil
	local mine = {}
	Films.now = mine
	local step: any = nil
	local good, why = pcall(function()
		local tier: string
		if o.made then
			o.made.gone = true -- (it is this one's now, and put away with it)
			kit, film, tier = o.made.kit, o.made.film, o.made.tier
		else
			local asked = o.tier or Films.tier
			kit, film, tier = stage(name, o, asked or FilmKit.guess(), asked, function()
				return stopping
			end)
		end
		if o.hud then
			local ok, back = pcall(o.hud)
			show = if ok and type(back) == "function" then back else nil
			mine.show = show
		end
		mine.kit = kit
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
		local began: number? = nil -- (o.wall: when its first picture was shown)
		local failed: string? = nil
		film.at(t)
		kit:flush()
		RunService:BindToRenderStep("LifeSimFilm", Enum.RenderPriority.Last.Value, function(dt)
			if done or mine.gone then
				done = true
				return
			end
			-- (a hitch stops the clock for its length: no moment is ever skipped. But a computer that is slow all the time
			-- shows fewer pictures, not a longer film: at ten a second thirty seconds were forty-three, and the sound was
			-- over before it)
			if o.wall then
				began = began or os.clock() - t
				t = os.clock() - (began :: number)
			else
				t += math.min(dt, Films.STEP)
			end
			slow = slow * 0.95 + dt * 0.05
			if t >= over or stopping then
				done = true
				kit.finished = not stopping
				return
			end
			-- (one the game goes on from: no jump from its light to the place's)
			kit.settle = if film.END and over == film.length then math.clamp((t - over) / Films.SETTLE + 1, 0, 1) else 0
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
				-- (what goes over the film may break: the film itself ends when it should)
				local fine, whyNot = pcall(o.onTime, t)
				if not fine and not mine.said then
					mine.said = true
					warn("[Films] " .. name .. ", over the picture: " .. tostring(whyNot))
				end
			end
		end)
		step = true
		while not done and not mine.gone do
			RunService.Heartbeat:Wait()
		end
		Films.last = { name = name, tier = tier, t = t, frame = slow, report = kit.report }
		if o.onEnd and film.END then
			o.onEnd(film.END)
		end
		if failed then
			error(failed, 0)
		end
	end)
	if mine.gone then
		return false
	end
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
-- one that hangs is given up on: its step, its place, its camera and the screens it hid, now
function Films.abandon()
	local m = Films.now
	if not Films.playing or not m then
		return
	end
	m.gone = true
	pcall(RunService.UnbindFromRenderStep, RunService, "LifeSimFilm")
	if m.kit then
		pcall(m.kit.destroy, m.kit)
	end
	if m.show then
		pcall(m.show)
	end
	Films.playing = nil
end
return Films
