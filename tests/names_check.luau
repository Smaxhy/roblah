--[[
	A NAME NOBODY MADE. Luau takes a name it doesn't know for a global one, and that is nil: a local used above
	the line that makes it, a word spelled wrong, a module never required. The file still compiles, and the
	moment a player reaches that line it stops ("attempt to index nil"); a HUD's tick stopped like that and took
	the DASH and BLOCK keys and the dash marks with it.
		lune run tests/names_check
	Every file under src/ is compiled and the names it asks the world for are read out of its bytecode (the
	constants of its functions: no code of the game is run). Whatever Luau and Roblox don't have is named here,
	with the function that asks for it.
]]
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local HAS = {}
for name in string.gmatch([[
	_G _VERSION assert bit32 buffer coroutine debug error gcinfo getmetatable ipairs math newproxy next os pairs pcall
	print rawequal rawget rawlen rawset require select setmetatable string table tonumber tostring type typeof unpack
	utf8 vector xpcall
	game workspace script plugin shared task tick time elapsedTime wait delay spawn warn settings UserSettings version
	Axes BrickColor CFrame Color3 ColorSequence ColorSequenceKeypoint DateTime DockWidgetPluginGuiInfo Enum Faces Font
	FloatCurveKey Instance NumberRange NumberSequence NumberSequenceKeypoint OverlapParams PathWaypoint
	PhysicalProperties Random Ray RaycastParams Rect Region3 Region3int16 RotationCurveKey SharedTable TweenInfo UDim
	UDim2 Vector2 Vector2int16 Vector3 Vector3int16 Content
]], "%S+") do
	HAS[name] = true
end

-- the names of one compiled file: { { name, function, line } }
local function names(code: string): { { any } }
	local at = 1
	local function u8(): number
		at += 1
		return string.byte(code, at - 1)
	end
	local function u32(): number
		at += 4
		return (string.unpack("<I4", code, at - 4))
	end
	local function varint(): number
		local n, k = 0, 0
		while true do
			local b = u8()
			n += bit32.lshift(bit32.band(b, 127), k)
			if b < 128 then
				return n
			end
			k += 7
		end
	end
	local version = u8()
	assert(version >= 3 and version <= 9, "bytecode " .. version)
	local types = if version >= 4 then u8() else 0
	local words = {}
	for i = 1, varint() do
		local n = varint()
		words[i] = string.sub(code, at, at + n - 1)
		at += n
	end
	if types == 3 then
		while u8() ~= 0 do
			varint()
		end
	end
	local out = {}
	for _ = 1, varint() do
		at += 4
		if version >= 4 then
			at += 1
			local n = varint()
			at += n
		end
		local size = varint()
		at += size * 4
		local k, asks = {}, {}
		for i = 0, varint() - 1 do
			local kind = u8()
			if kind == 1 then
				at += 1
			elseif kind == 2 then
				at += 8
			elseif kind == 3 then
				k[i] = words[varint()]
			elseif kind == 4 then
				table.insert(asks, bit32.band(bit32.rshift(u32(), 20), 1023))
			elseif kind == 5 then
				for _ = 1, varint() do
					varint()
				end
			elseif kind == 6 then
				varint()
			elseif kind == 7 then
				at += 16
			elseif kind == 8 then
				for _ = 1, varint() do
					varint()
					at += 4
				end
			elseif kind ~= 0 then
				error("a constant of kind " .. kind)
			end
		end
		for _ = 1, varint() do
			varint()
		end
		local line = varint()
		local own = words[varint()] or "the file itself"
		if u8() == 1 then
			local gap = u8()
			at += size + (bit32.rshift(size - 1, gap) + 1) * 4
		end
		if u8() == 1 then
			for _ = 1, varint() do
				varint()
				varint()
				varint()
				at += 1
			end
			for _ = 1, varint() do
				varint()
			end
		end
		for _, i in asks do
			table.insert(out, { k[i], own, line })
		end
	end
	return out
end

-- (the check itself: it finds what it is for)
local seen = names(luau.compile("local function tick2() return Later.trying() end\nlocal Later = {}\nreturn { tick2, Later, math.floor(2) }"))
local good = false
for _, q in seen do
	good = good or q[1] == "Later" and q[2] == "tick2"
end
local n, bad = 0, if good then 0 else 1
print((if good then "  ok    " else "  FAIL  ") .. "a local used above the line that makes it is found")
local function walk(dir: string)
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			walk(path)
		elseif string.sub(name, -5) == ".luau" then
			local ok, list = pcall(function()
				return names(luau.compile(fs.readFile(path)))
			end)
			if not ok then
				bad += 1
				print("  FAIL  " .. path .. " can't be read: " .. tostring(list))
				continue
			end
			n += 1
			local told = {}
			for _, q in list do
				-- (Studio's own plugin runs what its maker types: tests/safety_scan keeps that word out of the game)
				if q[1] and not HAS[q[1]] and not told[q[1]] and not (q[1] == "loadstring" and string.sub(path, 1, 11) == "src/plugin/") then
					told[q[1]] = true
					bad += 1
					print(string.format("  FAIL  %s: nobody makes the name '%s' that %s (line %d) asks for", path, q[1], q[2], q[3]))
				end
			end
		end
	end
end
walk("src")
print(string.format("%d files read, %d names nobody made", n, bad))
if bad > 0 then
	process.exit(1)
end
