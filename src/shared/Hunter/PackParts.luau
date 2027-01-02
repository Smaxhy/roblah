--[[
	THE MODELS' DATA, AS IT'S NEEDED (each client). The clothes in full, the monsters and the effect
	pictures are some 16 MB of packed text (Hunter/GarbPack, MonsterPack, FxTexturePack). Everything
	in ReplicatedStorage is sent before a player sees the game, so in a running game the server keeps
	that text to itself (server/ModelParts) and only each pack's index is sent. What a client then
	meets, it asks for here, a mesh at a time, many in one request.

	WHAT IS SEEN UNTIL IT COMES: a person is in their simpler shape (Hunter/GarbFar, which goes with
	the game); a Gate's monsters and its boss are asked for while you walk to its door, and one met
	before its model is here is a shadow in a dark mist (MonsterKit.veil); an effect has Roblox's own
	soft pictures. Weapons (Hunter/KitCodec) are fetched all of them while the menu is up
	(Hunter/KitFromData.start), so by the time anybody holds one it's here; one that's seen sooner goes
	first, and its own blocks show for that moment, as they do while its mesh is built.

		PackParts.away(pack)                      the server keeps this pack's data (false in the
		                                          tests and in Studio's edit mode: it's beside the index)
		PackParts.want(name, rows, level)         ask ahead; rows of { module, key, about how many bytes }
		PackParts.here(name, module, key)         the text, or nil: not here (yet)
		PackParts.settled(name, module, key)      it's here, or it isn't coming for now
		PackParts.text(name, module, key, size?, level?)   waits for it -> the text, or nil
		PackParts.drop(name, module, key)         it was used up: the text is let go
		PackParts.stats                           (the mod menu's and the checks')

	LEVELS: YOU goes before NEAR, NEAR before LATER; asking again with a lower one moves it forward.
		YOU     your own body, clothes and hair, and whoever is in a picture on the screen
		NEAR    monsters, effects
		LATER   the street's people in full
		SPARE   what nobody asked for yet: every weapon, from the first moment on, while the line is free

	EACH PART IS ASKED FOR ONCE AND KEPT. A request that fails is tried twice more; then the part is
	`settled` without its text, whoever wanted it stays as it was seen, and it may be asked for
	again a minute later (YOU: 15 s; and as soon as the server has answered anything since: one that has
	only just started may keep everybody waiting). ON A SLOW LINE the requests get smaller (about half a second each), so what
	happens in the game isn't held up behind a model.
]]
local PackParts = {}
PackParts.YOU, PackParts.NEAR, PackParts.LATER, PackParts.SPARE = 1, 2, 3, 4
PackParts.REMOTE = "ModelParts" -- (the RemoteFunction beside this module: server/ModelParts makes it)
PackParts.TRIES = 3
PackParts.PAUSE = { 1, 4 } -- seconds before the second and the third try
PackParts.TIMEOUT = 10 -- seconds a request may take
PackParts.AGAIN = 60 -- seconds before what couldn't come may be asked for again
PackParts.AGAIN_YOU = 15 -- (your own body and clothes)
PackParts.FLIGHTS = 2 -- requests on their way at once
PackParts.ROWS = 128 -- parts in one request (server/ModelParts takes no more)
PackParts.LEAST, PackParts.START, PackParts.MOST = 16_000, 64_000, 200_000 -- bytes asked for at once
PackParts.stats = { asked = 0, got = 0, bytes = 0, failed = 0, gone = 0, seconds = 0, target = PackParts.START }

type Part = { pack: string, mod: string, key: string, size: number, level: number, state: string, tries: number, text: string?, at: number, none: boolean? }
local parts: { [string]: Part } = {} -- state: "queued", "sent", "here", "gone"
local queues: { { list: { Part }, at: number } } = {}
for level = 1, 4 do
	queues[level] = { list = {}, at = 1 }
end
local flights = 0
local holdUntil = 0
local answeredAt = -math.huge -- (when the server last answered)
local pumping = false

local function id(pack: string, mod: string, key: string): string
	return pack .. "/" .. mod .. "/" .. key
end

function PackParts.away(pack: any): boolean
	local ok, served = pcall(function()
		return pack:GetAttribute("Served")
	end)
	return ok and served == true
end

-- the way to the server (the tests put their own in)
local remote: any = nil
function PackParts.invoke(rows: { { string } }): any
	-- (not there yet: looked for again the next time, never given up for good)
	remote = remote or (script.Parent :: any):WaitForChild(PackParts.REMOTE, PackParts.TIMEOUT)
	if not remote then
		error("no " .. PackParts.REMOTE, 0)
	end
	return remote:InvokeServer(rows)
end

local pump: () -> ()
local function enqueue(p: Part)
	p.state = "queued"
	table.insert(queues[p.level].list, p)
	pump()
end

-- the next request: the lowest level first, in the order asked, as much as the line takes in a moment
local function take(): { Part }?
	local batch: { Part } = {}
	local bytes = 0
	for level = 1, 4 do
		local q = queues[level]
		while q.at <= #q.list do
			local p = q.list[q.at]
			-- (asked for again at another level since: it's in that line too)
			if p.state == "queued" and p.level == level then
				if #batch > 0 and bytes + p.size > PackParts.stats.target then
					return batch
				end
				p.state = "sent"
				bytes += p.size
				table.insert(batch, p)
			end
			q.at += 1
			if #batch >= PackParts.ROWS then
				return batch
			end
		end
		if q.at > 1 then
			q.list, q.at = {}, 1
		end
	end
	return if #batch > 0 then batch else nil
end

local function failed(batch: { Part })
	local tries = 0
	for _, p in batch do
		if p.state == "sent" then
			p.tries += 1
			tries = math.max(tries, p.tries)
			PackParts.stats.failed += 1
			if p.tries >= PackParts.TRIES then
				p.state, p.at = "gone", os.clock()
				PackParts.stats.gone += 1
			end
		end
	end
	if tries < PackParts.TRIES then
		task.wait(PackParts.PAUSE[tries] or 1)
	end
	for _, p in batch do
		if p.state == "sent" then
			enqueue(p)
		end
	end
end

local function send(batch: { Part })
	local rows = table.create(#batch)
	for i, p in batch do
		rows[i] = { p.pack, p.mod, p.key }
	end
	PackParts.stats.asked += 1
	flights += 1
	local over = false
	local function answered(reply: any)
		-- (one that comes after it was given up is still good)
		local bytes, later = 0, false
		if reply == "later" then
			later = true -- (asked too fast: the server says so, and it isn't a failure)
			holdUntil = os.clock() + 1
		end
		for i, p in batch do
			local text = if type(reply) == "table" then reply[i] else nil
			if type(text) == "string" then
				if p.state ~= "here" then
					p.state, p.text = "here", text
					bytes += #text
					PackParts.stats.got += 1
				end
			elseif p.state == "sent" then
				if text == true or later then
					enqueue(p) -- (more than one answer holds)
				elseif text == false then
					p.state, p.at, p.none = "gone", os.clock(), true -- (there's no such part)
					PackParts.stats.gone += 1
				end
			end
		end
		PackParts.stats.bytes += bytes
		return bytes
	end
	task.spawn(function()
		local t0 = os.clock()
		task.spawn(function()
			local ok, reply = pcall(PackParts.invoke, rows)
			local good = ok and (type(reply) == "table" or reply == "later")
			local bytes = if good then answered(reply) else 0
			if good then
				answeredAt = os.clock()
			end
			if over then
				return
			end
			over = true
			flights -= 1
			local took = os.clock() - t0
			PackParts.stats.seconds += took
			local target = PackParts.stats.target
			if not good or took > 1 then
				target /= 2
			elseif took < 0.35 and bytes > target * 0.6 then
				target *= 1.6
			end
			PackParts.stats.target = math.clamp(target, PackParts.LEAST, PackParts.MOST)
			failed(if good then {} else batch)
		end)
		while not over and os.clock() - t0 < PackParts.TIMEOUT do
			task.wait(0.25)
		end
		if not over then
			over = true
			flights -= 1
			PackParts.stats.target = PackParts.LEAST
			failed(batch)
		end
	end)
end

function pump()
	if pumping then
		return
	end
	pumping = true
	task.spawn(function()
		task.wait() -- (a whole figure asks at once: one request)
		while true do
			if flights >= PackParts.FLIGHTS or os.clock() < holdUntil then
				task.wait()
				continue
			end
			local batch = take()
			if not batch then
				break
			end
			send(batch)
		end
		pumping = false
	end)
end

local function ask(pack: string, mod: string, key: string, size: number?, level: number): Part
	local k = id(pack, mod, key)
	local p = parts[k]
	if not p then
		p = { pack = pack, mod = mod, key = key, size = (size or 8000) * 1.25, level = level, state = "queued", tries = 0, text = nil, at = 0 }
		parts[k] = p
		enqueue(p)
	elseif p.state == "gone" and (os.clock() - p.at >= (if level == PackParts.YOU then PackParts.AGAIN_YOU else PackParts.AGAIN) or (answeredAt > p.at and not p.none)) then
		p.tries, p.level = 0, level
		enqueue(p)
	elseif level < p.level then
		p.level = level
		if p.state == "queued" then
			enqueue(p)
		end
	end
	return p
end

function PackParts.want(pack: string, rows: { any }, level: number?)
	for _, r in rows do
		ask(pack, r[1], r[2], r[3], level or PackParts.LATER)
	end
end
function PackParts.here(pack: string, mod: string, key: string): string?
	local p = parts[id(pack, mod, key)]
	return if p then p.text else nil
end
function PackParts.settled(pack: string, mod: string, key: string): boolean
	local p = parts[id(pack, mod, key)]
	return p ~= nil and (p.state == "here" or p.state == "gone")
end
function PackParts.text(pack: string, mod: string, key: string, size: number?, level: number?): string?
	local p = ask(pack, mod, key, size, level or PackParts.NEAR)
	while p.state == "queued" or p.state == "sent" do
		task.wait()
	end
	return p.text
end
function PackParts.drop(pack: string, mod: string, key: string)
	local k = id(pack, mod, key)
	local p = parts[k]
	if p and p.state == "here" then
		parts[k] = nil
	end
end

return PackParts
