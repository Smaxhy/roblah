--[[
	THE EFFECT TEXTURES, BUILT ON THIS CLIENT (BitLeveling): the 48 pictures tools/vfx draws
	(sparks, smoke, glows, slashes, rings, runes...) come inside the place as data
	(Hunter/FxTexturePack, no upload and no Open Cloud key); this turns each one into an
	EditableImage at start, a few a frame, and hands out Content.fromObject(image) for the
	places Roblox takes one (client/FxSprites: an ImageLabel in a BillboardGui or a SurfaceGui).

		FxTextures.start()                 -- once (client/CombatFx.init calls it); never errors
		FxTextures.content(name)           -- Content (or nil: not built, not allowed, no room)
		FxTextures.has(name) / info(name)  -- { w, h, grid } (grid 4: a 4x4 flipbook)
		FxTextures.status()                -- { state, reason, built, bytes, skipped }
		FxTextures.clear()                 -- every image destroyed (tests)

	WHERE ROBLOX TAKES AN EDITABLEIMAGE (create.roblox.com/docs, December 2026): "EditableImage
	can be used in any Content property which takes an image, such as ImageLabel.ImageContent
	or MeshPart.TextureContent"; Decal.TextureContent and SurfaceAppearance.ColorMapContent name
	it too. ParticleEmitter.TextureContent, Beam.TextureContent and Trail.TextureContent only say
	"Supports asset URIs", so particles, beams and trails keep Roblox's own textures and the
	flash layer's Neon; the textured layer is drawn with ImageLabels (client/FxSprites).

	THE RULES (like the mesh kit's loader):
	  - Chunked: decoding stops every few milliseconds and yields (task.wait), so a frame never
	    hitches; the most used textures come first (FxTexturePack's order).
	  - Budget-aware: AssetService:CreateEditableImage returns nil once the device's editable
	    memory budget is spent: the loader waits and asks again for a minute and a half (AGAIN), then
	    stops there and keeps what it built ("partial"); a
	    phone or a low graphics level builds only its small set (BUDGET.base bytes). Each image,
	    once written, is turned into DataModel content (AssetService:CreateDataModelContentAsync,
	    "if an EditableImage no longer changes") and the editable copy destroyed, which gives the
	    budget back; where that isn't there, the EditableImage itself is used.
	  - Never errors: everything is pcalled. If EditableImage isn't allowed (a published game
	    without the "Enable Mesh / Image APIs" setting: Creator Dashboard, the game's Configure >
	    Settings; in Studio, Experience Settings > Security > "Allow Mesh / Image APIs"), the
	    state is "unavailable" with Roblox's message, and every effect keeps today's Neon look.
]]

local Purse: any = { share = function(_, want) return want end } -- (Hunter/FramePurse: what is built at once shares a frame)
pcall(function()
	Purse = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("FramePurse"))
end)
local FxTextures = {}

-- bytes of RGBA a tier may build (the PC builds the whole pack, about 10 MB)
FxTextures.BUDGET = { high = 16 * 1024 * 1024, base = 4_000_000 }
FxTextures.SLICE = { high = 0.006, base = 0.003 } -- seconds of work a frame
FxTextures.opaque = true -- (turn each finished image into DataModel content when Roblox can)

FxTextures.AGAIN = { 3, 6, 12, 25, 50 } -- (seconds between the tries when there's no room)
local function MeshTry(): any
	return require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("MeshTry"))
end

local state = { state = "idle", reason = nil :: string?, built = 0, bytes = 0, skipped = {} :: { string }, tier = "high" }
local made: { [string]: any } = {}
local images: { any } = {}
local gen = 0

local function packModule(): any
	local ok, Pack = pcall(function()
		local RS = game:GetService("ReplicatedStorage")
		local hunter = RS:WaitForChild("LifeSim"):WaitForChild("Hunter")
		return require(hunter:WaitForChild("FxTexturePack"))
	end)
	return if ok then Pack else nil
end
FxTextures._pack = packModule -- (tests swap it)

function FxTextures.status(): any
	return { state = state.state, reason = state.reason, built = state.built, bytes = state.bytes, skipped = table.clone(state.skipped), tier = state.tier }
end
function FxTextures.ready(): boolean
	return state.built > 0
end
function FxTextures.has(name: string): boolean
	return made[name] ~= nil
end
function FxTextures.content(name: string): any
	local m = made[name]
	return if m then m.content else nil
end
function FxTextures.info(name: string): any
	return made[name]
end

local function setState(s: string, why: string?)
	state.state = s
	if why then
		state.reason = why
	end
end

-- (tier: "high" a PC at a high graphics level; anything else builds the small set)
function FxTextures.start(opts: any?)
	if state.state ~= "idle" then
		return
	end
	local tier = (opts and opts.tier) or "high"
	state.tier = tier
	setState("loading")
	gen += 1
	local myGen = gen
	local function run()
		local AssetService
		local okA = pcall(function()
			AssetService = game:GetService("AssetService")
		end)
		if not okA or AssetService == nil then
			return setState("unavailable", "no AssetService")
		end
		local okF, create = pcall(function()
			return AssetService.CreateEditableImage
		end)
		if not okF or type(create) ~= "function" then
			return setState("unavailable", "no CreateEditableImage")
		end
		local okC, hasContent = pcall(function()
			return Content ~= nil and (Content :: any).fromObject ~= nil
		end)
		if not okC or not hasContent then
			return setState("unavailable", "no Content.fromObject")
		end
		-- a probe first: is EditableImage allowed here at all, and is there room?
		-- (while a player joins, bodies and clothes take all the room for a moment: it asks again
		-- for a while, seconds apart, before it leaves the effects without their pictures)
		local worked = false
		local function room(size: Vector2): (any, string?)
			for round = 1, #FxTextures.AGAIN + 1 do
				if gen ~= myGen then
					return nil, "stopped"
				end
				local img, why, msg = MeshTry().make(function()
					return AssetService:CreateEditableImage({ Size = size })
				end, { worked = worked })
				if img ~= nil then
					worked = true
					return img, nil
				elseif why == "refused" and not worked then
					return nil, msg
				end
				if FxTextures.AGAIN[round] then
					task.wait(FxTextures.AGAIN[round])
				end
			end
			return nil, "the device's editable memory budget is spent"
		end
		local probe, no = room(Vector2.new(4, 4))
		if probe == nil then
			return setState("unavailable", no)
		end
		pcall(function()
			probe:Destroy()
		end)
		local Pack = FxTextures._pack()
		if not Pack then
			return setState("unavailable", "no texture pack")
		end
		local budget = FxTextures.BUDGET[tier] or FxTextures.BUDGET.base
		local slice = FxTextures.SLICE[tier] or FxTextures.SLICE.base
		local t0 = os.clock()
		local function pause()
			if os.clock() - t0 > Purse.share("pictures", slice) then
				task.wait()
				t0 = os.clock()
			end
		end
		-- (a small device builds the biggest pictures at half their size: a quarter of the memory)
		local function halve(px: buffer, w: number, h: number): buffer
			local W, H = w // 2, h // 2
			local out = buffer.create(W * H * 4)
			for y = 0, H - 1 do
				for x = 0, W - 1 do
					local a = (y * 2 * w + x * 2) * 4
					local b, c, d = a + 4, a + w * 4, a + w * 4 + 4
					local o = (y * W + x) * 4
					for i = 0, 3 do
						buffer.writeu8(out, o + i, (buffer.readu8(px, a + i) + buffer.readu8(px, b + i) + buffer.readu8(px, c + i) + buffer.readu8(px, d + i)) // 4)
					end
				end
				if y % 32 == 31 then
					pause()
				end
			end
			return out
		end
		if Pack.want then
			Pack.want(Pack.names())
		end
		for _, name in Pack.names() do
			if gen ~= myGen then
				return
			end
			local e = Pack.info(name)
			local half = tier ~= "high" and e.w >= 512 and e.h >= 512
			local ew, eh = if half then e.w // 2 else e.w, if half then e.h // 2 else e.h
			local bytes = ew * eh * 4
			if state.bytes + bytes > budget then
				table.insert(state.skipped, name)
				continue
			end
			local okD, px = pcall(Pack.decode, name, { pause = pause })
			if not okD then
				table.insert(state.skipped, name)
				warn("[FxTextures] " .. name .. ": " .. tostring(px))
				continue
			end
			if half then
				px = halve(px, e.w, e.h)
			end
			local size = Vector2.new(ew, eh)
			local img, noRoom = room(size)
			if gen ~= myGen then
				return
			end
			if img == nil then
				-- (no room left on this device: keep what's built)
				setState("partial", noRoom)
				table.insert(state.skipped, name)
				return
			end
			local okW = pcall(function()
				img:WritePixelsBuffer(Vector2.zero, size, px)
			end)
			if not okW then
				pcall(img.Destroy, img)
				table.insert(state.skipped, name)
				continue
			end
			local content = nil
			pcall(function()
				content = Content.fromObject(img)
			end)
			if content == nil then
				pcall(img.Destroy, img)
				table.insert(state.skipped, name)
				continue
			end
			local keep = img
			if FxTextures.opaque then
				-- (a picture that won't change again: DataModel content, and the editable copy
				-- gives its memory back)
				pcall(function()
					local fn = (AssetService :: any).CreateDataModelContentAsync
					if type(fn) ~= "function" then
						return
					end
					local result, opaque = fn(AssetService, content)
					if opaque ~= nil and string.find(tostring(result), "Success") then
						content = opaque
						img:Destroy()
						keep = nil
					end
				end)
			end
			if gen ~= myGen then
				if keep then
					pcall(keep.Destroy, keep)
				end
				return
			end
			if keep then
				table.insert(images, keep)
			end
			made[name] = { content = content, w = ew, h = eh, grid = e.grid or 1, name = name }
			state.built += 1
			state.bytes += bytes
			pause()
		end
		if state.state == "loading" then
			setState(if #state.skipped > 0 then "partial" else "ready", if #state.skipped > 0 then "the small set (this device's budget)" else nil)
		end
	end
	task.spawn(function()
		local ok, err = pcall(run)
		if not ok then
			setState("unavailable", tostring(err))
		end
	end)
end

-- everything destroyed, back to the start (tests; a client never needs it)
function FxTextures.clear()
	gen += 1
	for _, img in images do
		pcall(img.Destroy, img)
	end
	table.clear(images)
	table.clear(made)
	state.state, state.reason, state.built, state.bytes = "idle", nil, 0, 0
	table.clear(state.skipped)
end

return FxTextures
