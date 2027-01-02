--[[
	THE RESTLESS GRAVE'S ULTIMATE in a fight, and what can go wrong with it: a pack falls and gets up for you, then the
	field stands up in the middle of the next.
		EDGE=none|army|dead|leave|twice|die|form lune run tools/ingame/play grave_ult OUT
	army: those you raised are out. dead: every foe is dead before it goes off. leave: you leave the Gate in the middle of
	it. twice: the key pressed again, and again. die: you are beaten in the middle of it. form: the ultimate of the form.
	PICTURE=1: how far the picture turned and moved in each frame, and who was in it
]]
local process = require("@lune/process")
local env = process.env
local edge = env.EDGE or "army"
local at = 1
local tl: { any } = {
	{ t = -1.6, look = { at = "foes", pitch = -10, pace = 3 } },
}
local function note(K, what: string)
	print(string.format("      GRAVE %.2f %s", K.World.now() - K.began, what))
end
local function army(K: any): any
	local U = K.HL.power.risen
	return U
end
if edge ~= "none" and edge ~= "form" or env.ARMY then
	table.insert(tl, { t = -1.5, call = function(K)
		local U = army(K)
		if U then
			U.call(K.me, 5, 60)
			note(K, "they stand: " .. #U.list(K.me))
		end
	end })
end
table.insert(tl, { t = at - 0.05, look = {} })
-- (MOVE: another one. The testers' menu casts it, whatever this Hunter's bar holds: server/AdminTools/Fight)
table.insert(tl, { t = at, call = function(K)
	local id = env.MOVE or if edge == "form" then "form_grave" else "mo_grave_field_stands_up"
	note(K, "casts " .. id .. ": " .. tostring(K.h.admin({ op = "tryMove", id = id })))
end })
if edge == "dead" then
	table.insert(tl, { t = at + 0.6, call = function(K)
		for _, f in K.foes() do
			f.m.hum.Health = 0
		end
		note(K, "every foe is dead")
	end })
elseif edge == "leave" then
	table.insert(tl, { t = at + 1.2, call = function(K)
		note(K, "leaves")
		K.HL.dungeons.leave(K.me)
	end })
elseif edge == "twice" then
	for i = 1, 6 do
		table.insert(tl, { t = at + 0.5 * i, press = "G" })
	end
elseif edge == "die" then
	table.insert(tl, { t = at + 1.3, call = function(K)
		note(K, "is beaten")
		K.me.Character.Humanoid.Health = 0
	end })
end
local was, last = nil, nil
return {
	seconds = tonumber(env.SECS or "8"), seed = 31, warm = 2.4, fps = tonumber(env.FPS or "24"),
	hunter = { first = "Kit", class = "mage", preset = "typicalB", monarch = "grave", tier = 3, age = 24 },
	place = { gate = { rank = 6, dungeon = env.PLACE or "citadel", layout = "linear" }, room = 2 },
	monsters = { only = true, { id = "grave_knight", rank = 6, at = { { -4, 16 }, { 1, 17 }, { 6, 16 }, { -8, 22 } }, tough = tonumber(env.TOUGH or "2"), hard = 0.5 } },
	camera = { zoom = 13, pitch = -11 },
	timeline = tl,
	music = false,
	step = function(K, t: number, dt: number)
		if t < 0.5 then
			return
		end
		local now = math.floor(t * 2)
		if now ~= last then
			last = now
			local n = 0
			local ws = K.h.service("Workspace")
			for _, p in ws:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 0.95 and p.Parent and string.find(p.Parent.Name, "Fx") then
					n += 1
				end
			end
			local ch = K.me.Character
			local cam = K.World.api.camera()
			local life = {}
			for _, f in K.foes() do
				table.insert(life, math.floor(f.m.hum.Health))
			end
			note(K, string.format("camera %s, view %d, foes' health %s, yours standing %d", tostring(cam.CameraType.Name), cam.FieldOfView, table.concat(life, " "), #K.HL.power.risen.list(K.me)))
			local R = K.HL.power.risen
			local mine = R.of(K.me)
			if mine then
				local _, rank, tier, crowned = R.able(K.me)
				note(K, string.format("your dead: %d, hidden %s, rank %s tier %s crowned %s", #mine.list, tostring(mine.hidden), tostring(rank), tostring(tier), tostring(crowned)))
			end
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			note(K, string.format("effect parts %d, foes %d, anchored %s, walks at %s, errors %d", n, #K.foes(), tostring(root and root.Anchored), tostring(hum and math.floor(hum.WalkSpeed)), #K.h.errors))
		end
		if env.PICTURE then
			local cf = K.World.api.camera().CFrame
			if was then
				local turn = math.deg(math.acos(math.clamp(was.LookVector:Dot(cf.LookVector), -1, 1)))
				local far = (cf.Position - was.Position).Magnitude
				if turn > 0.05 or far > 0.05 then
					note(K, string.format("picture turned %.1f moved %.2f roll %.1f", turn, far, math.deg(select(3, cf:ToOrientation()))))
				end
			end
			was = cf
		end
	end,
}
