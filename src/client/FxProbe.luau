--[[
	DID THAT MOVE SHOW? (BitLeveling, client; the mod menu's "Cast all my moves"). It looks at what the
	effects have standing in the world, right after a move, through the camera you look through, and
	says how much of the screen it covers. So a move that draws nothing on THIS device, in THIS place
	(a picture not allowed here, a body that isn't there, a budget that ran out) is found by casting it,
	not by somebody noticing.

		FxProbe.look() -> { area, needs, wait }      once: the share of the screen lit without any
		                                             picture, the share that needs one, and the
		                                             pictures that haven't come yet
		FxProbe.tour(list, cast, say, done)          every move of `list` ({ { id, name } }), one after
		                                             another: cast(id) -> ok, why; say(i, n, name) as it
		                                             goes; done(report). -> stop()
		FxProbe.text(report) -> string               the report in plain words

	Nothing here changes the game or draws anything.
]]
local Workspace = game:GetService("Workspace")
local FxProbe = {}

FxProbe.FOR = 0.9 -- (seconds a move is watched for)
FxProbe.GAP = 0.35 -- (and before the next one, so one isn't counted as the other's)
FxProbe.NOTHING = 0.003 -- (of the screen: less than this and nobody has seen it)
FxProbe.LITTLE = 0.012
local function sibling(name: string): any
	local ok, m = pcall(function()
		return require(script.Parent:FindFirstChild(name) :: any)
	end)
	return if ok then m else nil
end
-- (where effects stand: client/CombatFx's folder has nearly all of them)
local function homes(): { Instance }
	local out = {}
	local C = sibling("CombatFx")
	local own = C and C.rootFolder()
	if own then
		table.insert(out, own)
	end
	for _, name in { "CombatFx", "WeaponFx" } do
		local f = Workspace:FindFirstChild(name)
		if f and f ~= own and not (own and f:IsDescendantOf(own)) then
			table.insert(out, f)
		end
	end
	return out
end

local function least(seq: any): number
	local t = 1
	for _, k in seq.Keypoints do
		t = math.min(t, k.Value)
	end
	return t
end
-- does a picture show here? (nil: this Roblox doesn't say)
local asked: { [string]: boolean } = {}
local function came(texture: string): boolean
	if texture == "" or string.sub(texture, 1, 11) == "rbxasset://" then
		return true -- (carried by every Roblox client)
	end
	if asked[texture] then
		return true
	end
	local ok, state = pcall(function()
		return (game:GetService("ContentProvider") :: any):GetAssetFetchStatus(texture)
	end)
	local here = not ok or state == Enum.AssetFetchStatus.Success
	if here then
		asked[texture] = true
	end
	return here
end

function FxProbe.look(): any
	local out = { area = 0, needs = 0, wait = {} :: { [string]: boolean } }
	local cam: any = Workspace.CurrentCamera
	if not cam then
		return out
	end
	local view = cam.ViewportSize
	local all = math.max(1, view.X * view.Y)
	local pxAt = view.Y / 2 / math.tan(math.rad(cam.FieldOfView) / 2) -- (pixels a stud is, one stud away)
	local function seen(p: Vector3): (Vector2?, number)
		local v = cam:WorldToViewportPoint(p)
		if v.Z <= 0.5 then
			return nil, 0
		end
		return Vector2.new(math.clamp(v.X, 0, view.X), math.clamp(v.Y, 0, view.Y)), pxAt / v.Z
	end
	local function add(texture: string, px: number)
		if not came(texture) then
			out.wait[texture] = true
			return
		end
		if texture == "" then
			out.area += px / all
		else
			out.needs += px / all
		end
	end
	for _, home in homes() do
		for _, d: any in home:GetDescendants() do
			if d:IsA("Beam") then
				local a, b = d.Attachment0, d.Attachment1
				if d.Enabled and a and b then
					local pa, sa = seen(a.WorldPosition)
					local pb, sb = seen(b.WorldPosition)
					if pa and pb then
						add(d.Texture, (pa - pb).Magnitude * (d.Width0 * sa + d.Width1 * sb) / 2 * (1 - least(d.Transparency)))
					end
				end
			elseif d:IsA("BasePart") then
				if d.Transparency < 0.95 and not d:GetAttribute("OfLight") then
					local p, s = seen(d.Position)
					if p and p.X > 0 and p.X < view.X and p.Y > 0 and p.Y < view.Y then
						local z = d.Size
						add("", math.max(z.X * z.Y, z.Y * z.Z, z.X * z.Z) * s * s * 0.6 * (1 - d.Transparency))
					end
				end
			elseif d:IsA("ParticleEmitter") and d.Enabled then
				-- (one that is told to Emit can't be asked how many it has out; one that runs can)
				local at = d.Parent and (if d.Parent:IsA("Attachment") then d.Parent.WorldPosition else d.Parent.Position)
				local p, s = seen(at)
				if p then
					local z = d.Size.Keypoints[1].Value * s
					add(d.Texture, z * z * 0.4 * math.min(12, d.Rate * d.Lifetime.Max) * (1 - least(d.Transparency)))
				end
			end
		end
	end
	return out
end

local function failures(): { [string]: string }
	local Watch, out = sibling("FxWatch"), {}
	if Watch then
		for name, e in Watch.report().failed do
			out[name .. " #" .. e.n] = name .. ": " .. string.sub(e.err, 1, 120)
		end
	end
	return out
end
local function pieces(): number
	local S, P = sibling("FxShipped"), sibling("FxPieces")
	return ((S and S.drawn) or 0) + ((P and P.made) or 0)
end

function FxProbe.tour(list: { any }, cast: (string) -> (boolean, string?), say: ((number, number, string) -> ())?, done: (any) -> ()): () -> ()
	local on = true
	local r: any = { n = 0, of = #list, nothing = {}, little = {}, refused = {}, broke = {}, wait = {}, rows = {} }
	task.spawn(function()
		for i, m in list do
			if not on then
				break
			end
			if say then
				say(i, #list, m.name)
			end
			local before, had, drawn = FxProbe.look(), failures(), pieces()
			local t0 = os.clock()
			local ok, why = cast(m.id)
			local row = { id = m.id, name = m.name, best = 0, at = 0, needs = 0 }
			if not ok then
				table.insert(r.refused, m.name .. " (" .. tostring(why or "no answer") .. ")")
			else
				repeat
					task.wait(0.04)
					local good, now = pcall(FxProbe.look)
					if good then
						local much = now.area - before.area
						if much > row.best then
							row.best, row.at = much, os.clock() - t0
						end
						row.needs = math.max(row.needs, now.needs - before.needs)
						for tex in now.wait do
							r.wait[tex] = true
						end
					end
				until os.clock() - t0 > (m.time or FxProbe.FOR) or not on
				r.n += 1
				row.pieces = pieces() - drawn
				table.insert(r.rows, row)
				if row.best + row.needs < FxProbe.NOTHING then
					table.insert(r.nothing, m.name .. (if row.pieces > 0 then " (it drew " .. row.pieces .. " pieces, none in sight)" else " (it drew no piece at all)"))
				elseif row.best < FxProbe.LITTLE then
					table.insert(r.little, string.format("%s (%.1f%% of the screen)", m.name, row.best * 100))
				end
				for k, words in failures() do
					if not had[k] then
						table.insert(r.broke, m.name .. ": " .. words)
					end
				end
			end
			task.wait(FxProbe.GAP)
		end
		r.stopped = not on
		on = false
		done(r)
	end)
	return function()
		on = false
	end
end

function FxProbe.text(r: any): string
	local out = {}
	table.insert(out, string.format("%d of %d moves cast%s.", r.n, r.of, if r.stopped then " (stopped early)" else ""))
	local wait = {}
	for tex in r.wait do
		table.insert(wait, tex)
	end
	table.sort(wait)
	for _, part in {
		{ "DREW NOTHING YOU COULD SEE", r.nothing, "none: every move showed" },
		{ "DREW VERY LITTLE", r.little, "none" },
		{ "BROKE WHILE DRAWING", r.broke, "none" },
		{ "WASN'T CAST", r.refused, "none" },
		{ "PICTURES THAT DIDN'T LOAD", wait, "none" },
	} do
		table.insert(out, "")
		table.insert(out, part[1] :: string .. " (" .. #part[2] .. ")")
		table.insert(out, if #part[2] == 0 then part[3] :: string else "- " .. table.concat(part[2], "\n- "))
	end
	return table.concat(out, "\n")
end

return FxProbe
