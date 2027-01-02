--[[
	THE MODELS' DATA, KEPT HERE AND HANDED OVER WHEN ASKED (the server's side of Hunter/PackParts).
	Everything in ReplicatedStorage is sent to a player before the game starts for them. The packed
	bodies, clothes, weapons, monsters and pictures are some 36 MB, so most of it doesn't go there: on start,
	before Shared is put into ReplicatedStorage, the data modules of the largest are moved into
	ServerStorage (LifeSimModels): the clothes in full, the weapons, the monsters, the effects' pictures. What goes
	with the game: every index and design (so "is there a model for this" is answered on both sides
	without the data), the people's simpler shapes (who isn't here in full yet is seen in those), and
	the bodies' and the city's kit. (What only the server reads at all: server/ServerKeep.)

		ModelParts.start(shared)       -- src/Install.server, before Shared goes into ReplicatedStorage
		ModelParts.answer(player, rows) -> { text | true | false } | "later" | nil

	ONE RemoteFunction (Hunter.ModelParts). rows: at most ROWS of { pack, module, key }. Every name is
	looked up in the packs' own tables; nothing else can be reached with one. For each row: its text;
	false, there's no such part; true, this answer is full (MOST bytes), ask for it again. "later":
	this player asked too often. nil: it isn't a request, or they've had everything several times over.

	The files stay where they are in the repo (src/shared/Hunter), beside their index: the tests, the
	Studio plugin and the tools read them there. They're moved here and not in the project files,
	because the kit (a folder dropped into ServerScriptService) can't put anything in ServerStorage.
]]
local ModelParts = {}
ModelParts.PACKS = { "GarbPack", "MonsterPack", "CarnivalPack", "LavaPack", "FxTexturePack" }
ModelParts.ROWS = 128
ModelParts.MOST = 256_000 -- bytes in one answer (the first row always goes)
ModelParts.BURST, ModelParts.RATE = 60, 8 -- requests: at once, and then a second
ModelParts.VISIT = 80_000_000 -- bytes a player may have in one visit (about three times all there is)

ModelParts.reader = function(mod: ModuleScript): any -- (the tests read the files)
	return (require :: any)(mod)
end

local packs: { [string]: { [string]: ModuleScript } } = {}
local data: { [ModuleScript]: any } = {}
local had: { [Player]: { left: number, at: number, bytes: number } } = {}

local function dataOf(mod: ModuleScript): any
	local d = data[mod]
	if d == nil then
		local ok, t = pcall(ModelParts.reader, mod)
		d = if ok and type(t) == "table" then t else false
		data[mod] = d
	end
	return d
end

-- is this one of a pack's data modules (Garb01, Hair03, Monsters12, Data7...)? The rest goes with the
-- game: the index, the designs, the people's simpler shapes (Far01..., MoreFar01...), and what's kept beside them
function ModelParts.isData(name: string): boolean
	local kind = string.match(name, "^(%a+)%d+$")
	return kind ~= nil and kind ~= "Designs" and kind ~= "Far" and kind ~= "MoreFar" and kind ~= "CarnivalFar"
end

function ModelParts.answer(player: Player, rows: any): any
	if type(rows) ~= "table" or #rows == 0 or #rows > ModelParts.ROWS then
		return nil
	end
	local h = had[player]
	local now = os.clock()
	if not h then
		h = { left = ModelParts.BURST, at = now, bytes = 0 }
		had[player] = h
	end
	h.left = math.min(ModelParts.BURST, h.left + (now - h.at) * ModelParts.RATE)
	h.at = now
	if h.left < 1 then
		return "later"
	end
	h.left -= 1
	if h.bytes > ModelParts.VISIT then
		return nil
	end
	local out: { any } = table.create(#rows)
	local bytes = 0
	for i = 1, #rows do
		local r = rows[i]
		local text: any = nil
		if type(r) == "table" and type(r[1]) == "string" and type(r[2]) == "string" and type(r[3]) == "string" then
			local pack = packs[r[1]]
			local mod = pack and pack[r[2]]
			local d = mod and dataOf(mod)
			text = d and d[r[3]]
		end
		if type(text) ~= "string" then
			out[i] = false
		elseif bytes > 0 and bytes + #text > ModelParts.MOST then
			out[i] = true
		else
			out[i] = text
			bytes += #text
		end
	end
	h.bytes += bytes
	return out
end

function ModelParts.start(shared: Instance)
	local hunter = shared:FindFirstChild("Hunter")
	if not hunter then
		return
	end
	local store = Instance.new("Folder")
	store.Name = "LifeSimModels"
	local remote = Instance.new("RemoteFunction")
	remote.Name = "ModelParts"
	remote.OnServerInvoke = ModelParts.answer
	remote.Parent = hunter
	store.Parent = game:GetService("ServerStorage")
	for _, name in ModelParts.PACKS do
		local index = hunter:FindFirstChild(name)
		if index then
			local box = Instance.new("Folder")
			box.Name = name
			box.Parent = store
			local mods: { [string]: ModuleScript } = {}
			for _, m in index:GetChildren() do
				if m:IsA("ModuleScript") and ModelParts.isData(m.Name) then
					mods[m.Name] = m
				end
			end
			packs[name] = mods
			index:SetAttribute("Served", true)
			for _, m in mods do
				m.Parent = box
			end
		end
	end
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		had[player] = nil
	end)
end

table.insert(ModelParts.PACKS, "WeaponPack") -- (fetched while the menu is up: Hunter/KitFromData.start)
table.insert(ModelParts.PACKS, "SteppePack")
table.insert(ModelParts.PACKS, "GotAwayPack")
table.insert(ModelParts.PACKS, "SkyPack")
table.insert(ModelParts.PACKS, "SystemPack")

return ModelParts
