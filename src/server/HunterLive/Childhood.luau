--[[
	A CHILDHOOD YOU PLAY, on the server (BitLeveling, ORIGINAL GAME CONTENT; docs/EARLY_MID.md part 1). The life's
	card waits (life.pending); this puts the child in the place it happens in, watches where they have been, and
	answers the card with the ending they earned. Rules: Games/BitLeveling/Childhood; places and marks:
	ChildhoodPlays; the street: ChildhoodPlace; what the player sees and does: client/Childhood.

		chStart {}                    -> { ok, at = CFrame, place = name, parts, size, pace } | { ok = false }
		chEnd { n = ending, how? }    -> what "choose" answers: the card is done
		chEnd {}                      -> { ok = true }: skipped, the card is still there to be read

	THE CLIENT SAYS HOW IT WENT, THE SERVER KNOWS WHERE IT WENT: an ending counts only if the child stood at its
	marks. Otherwise it's the last one, which asks for nothing. (They are the same endings the card offers to
	anybody who reads it, so there is nothing to win by lying.)

	NOBODY STAYS HERE: left the game, another life, another body, ten minutes: the street comes down. The card
	was marked as begun (life.kid.seen), so it is there, to read, the next time.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Place = require(script.Parent:WaitForChild("ChildhoodPlace")) :: any
local Hunter = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")

local Childhood = {}
Childhood.LONGEST = 600 -- seconds a street stands for one child
Childhood.LOOK = 0.15 -- how often it is looked at where they are
Childhood.playing = {} :: { [any]: any }

-- how tall somebody of that age is, beside a grown body (as UI/RankDay has it)
function Childhood.sizeOf(age: number): number
	return math.clamp(0.5 + age * 0.03, 0.6, 1)
end

function Childhood.install(o: any)
	local S, sim, handlers, lifeAction = o.S, o.sim, o.handlers, o.lifeAction
	local api = sim.pack.childhood
	if not api then
		return
	end
	local playing = Childhood.playing

	local function drop(player: any)
		local p = playing[player]
		if not p then
			return
		end
		playing[player] = nil
		p.over = true
		if player.Character == p.body then
			player.Character = nil
		end
		pcall(p.body.Destroy, p.body)
		pcall(Place.drop, p.place)
	end
	Childhood.drop = drop

	-- the player's own body, a child's size: no weapon, no rank, nothing of a Hunter on it
	local function bodyOf(player: any, session: any, age: number, at: CFrame): (any, number)
		local size = Childhood.sizeOf(age)
		local look, opts = S.HunterLive.power.figureOf(session)
		local R6Rig = require(Hunter:WaitForChild("R6Rig")) :: any
		local model = R6Rig.build(look, { name = player.Name, weapon = false, rank = 0, civilian = true, accessories = opts.accessories, hair = opts.hair })
		local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
		;(require(Hunter:WaitForChild("Steady")) :: any).body(model)
		hum.MaxHealth, hum.Health = 100, 100
		hum.WalkSpeed, hum.JumpPower = 16, 50
		pcall(function()
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end)
		model:ScaleTo(size)
		model:SetAttribute("Child", age)
		model:PivotTo(at * CFrame.new(0, 3 * size + 0.1, 0))
		return model, size
	end

	function handlers.chStart(player: any, session: any): any
		drop(player)
		local life = session.profile.Data.life
		local event = life and life.alive and life.pending and sim.eventsById[life.pending]
		local view = event and api.view(sim, life, event)
		local play = view and api.play(event.id)
		if not play then
			return { ok = false, error = "There's nothing to walk to now." }
		end
		-- (just home from the city: a moment, until that body has gone)
		local since = os.clock()
		while player.Character and player.Character:GetAttribute("HunterLive") and os.clock() - since < 2 do
			task.wait(0.1)
		end
		local walking = player.Character
		if walking and walking:GetAttribute("HunterLive") then
			return { ok = false, error = "Come home first." }
		end
		api.state(life).seen = event.id
		local okP, place = pcall(Place.make, play.street, player)
		if not okP then
			warn("[Childhood] the street: " .. tostring(place))
			return { ok = false, error = "The street isn't there today." }
		end
		local start = play.start or { 0, 2 }
		local at = CFrame.new(Place.point(place.at, start)) * place.at.Rotation
		local okB, body, size = pcall(bodyOf, player, session, view.age, at)
		if not okB then
			warn("[Childhood] the child: " .. tostring(body))
			Place.drop(place)
			return { ok = false, error = "The street isn't there today." }
		end
		if Workspace.StreamingEnabled then
			pcall(player.RequestStreamAroundAsync, player, at.Position, 2)
		end
		if session.profile.Data.life ~= life or not player.Parent then
			body:Destroy()
			Place.drop(place)
			return { ok = false, error = "Gone." }
		end
		local p = { life = life, event = event.id, play = play, place = place, body = body, been = {}, began = os.clock(), over = false }
		playing[player] = p
		local old = player.Character
		body.Parent = Workspace
		player.Character = body
		if old and old ~= body then
			old:Destroy()
		end
		pcall(function()
			(body.PrimaryPart :: BasePart):SetNetworkOwner(player)
		end)
		task.spawn(function()
			while not p.over do
				task.wait(Childhood.LOOK)
				if p.over then
					return
				end
				local root = body.PrimaryPart
				if player.Character ~= body or not body.Parent or not root or session.profile.Data.life ~= life or life.pending ~= p.event or os.clock() - p.began > Childhood.LONGEST then
					drop(player)
					return
				end
				local v = place.at:PointToObjectSpace(root.CFrame.Position)
				p.x, p.s = v.X, -v.Z
				for key, m in play.marks or {} do
					if not p.been[key] and math.abs(v.Y - (m[4] or 3)) < 9 and (Vector2.new(v.X, -v.Z) - Vector2.new(m[1], m[2])).Magnitude < m[3] then
						p.been[key] = os.clock() - p.began
					end
				end
				if v.Y < -30 then
					body:PivotTo(at * CFrame.new(0, 3 * size + 0.5, 0)) -- (fell out of the street: back to where it starts)
				end
			end
		end)
		local n = 0
		for _, d in place.model:GetDescendants() do
			if d:IsA("BasePart") then
				n += 1
			end
		end
		return { ok = true, at = place.at, place = place.model.Name, parts = n, size = size }
	end

	-- the ending somebody earned: the one they say, if they were where it happens
	function Childhood.ending(play: any, been: { [string]: any }, n: any): number
		local ends = play.ends
		local want = if type(n) == "number" and n == n then ends[math.floor(n)] else nil
		if want then
			for _, key in want do
				if been[key] == nil then
					return #ends
				end
			end
			return math.floor(n)
		end
		return #ends
	end

	function handlers.chEnd(player: any, session: any, payload: any): any
		local p = playing[player]
		local life = session.profile.Data.life
		local n = type(payload) == "table" and payload.n
		if not p then
			return { ok = false, error = "There's nothing to walk to now." }
		end
		local been = p.been
		drop(player)
		if type(n) ~= "number" or not life or life ~= p.life or life.pending ~= p.event then
			return { ok = true }
		end
		local how = payload.how
		api.state(life).how = if how == "quick" or how == "late" or how == "won" or how == "lost" then how else nil
		return lifeAction(player, session, function(l)
			return sim:choose(l, Childhood.ending(p.play, been, n))
		end)
	end

	Players.PlayerRemoving:Connect(drop)
end

return Childhood
