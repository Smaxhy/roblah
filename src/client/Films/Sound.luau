--[[
	WHAT THE FILMS SOUND LIKE IN THE GAME (client/Films): the game's own sounds (client/WorldSfx, AbilitySfx) on the
	films' own beats. client/Cinematics.film plays them. The films in a place of their own are silent.
		Sound.beat(film, beat)      one beat, where the camera is
	A beat: a list of { name, volume, pitch, later? }.
]]
local Workspace = game:GetService("Workspace")
local Sound = {}
Sound.OF = {
	sixwings = {
		start = { { "wind.night", 0.4, 1 } },
		jump = { { "earth.crack", 0.7, 1 }, { "ab.launch", 0.9, 0.9 } },
		sprout = { { "holy.rise", 0.8, 1 }, { "ab.nova", 0.7, 1.1 }, { "wind.burst", 0.9, 1 } },
		beat = { { "wind.big", 1, 0.8 }, { "ab.whoosh.big", 1, 0.8 } },
		dive = { { "ab.whoosh.big", 1, 1.1 }, { "fire.whoosh", 0.7, 0.8, 0.3 } },
		crash = { { "ab.boom.big", 1, 0.6 }, { "earth.quake", 1, 0.8 }, { "ab.bassdrop", 0.8, 1 } },
		shatter = { { "earth.burst", 1, 0.8 }, { "ab.debris", 0.8, 0.9, 0.2 } },
		sand = { { "wind.big", 0.9, 0.85 }, { "earth.rumble", 0.5, 1.2 } },
		water = { { "water.boom", 1, 0.85 }, { "water.flow", 0.8, 0.9 } },
		ice = { { "frost.shatter", 0.8, 0.75 }, { "frost.crackle", 0.9, 1 } },
		fire = { { "fire.explode", 1, 0.7 }, { "earth.quake", 0.7, 1 } },
		leaf = { { "holy.rise", 0.6, 1.1 }, { "wind.big", 0.7, 1 } },
		stone = { { "earth.burst", 0.9, 0.9 }, { "ab.slam", 0.8, 0.9, 0.35 } },
		wing = { { "wind.suck", 0.6, 1.1 }, { "holy.chime", 0.5, 1, 0.15 } },
		close = { { "wind.suck", 1, 0.8 }, { "ab.charge.big", 0.8, 0.8 } },
		breath = { { "void.suck", 0.8, 1 } },
		burst = { { "ab.boom.big", 1, 0.55 }, { "ab.bassdrop", 1, 0.9 }, { "holy.choir", 1, 1 } },
		pulse = { { "ab.nova", 0.7, 0.9 }, { "bell.chime", 0.6, 0.8 } },
		sweep = { { "wind.big", 1, 0.65 }, { "ab.boom.big", 0.9, 0.7 } },
		horizon = { { "earth.rumble", 0.5, 0.7 } },
		land = { { "ab.hit.light", 0.4, 0.9 }, { "wind.big", 0.5, 1 } },
	},
	volcano = {
		kneel = { { "water.flow", 0.3, 1 } },
		touch = { { "ab.bassdrop", 0.5, 0.8 }, { "fire.sizzle", 0.6, 1 } },
		crack = { { "earth.crack", 0.9, 0.75 }, { "earth.rumble", 0.8, 0.9 } },
		boil = { { "water.bubble", 1, 0.8 }, { "fire.sizzle", 0.9, 0.8 }, { "earth.quake", 0.7, 0.9 } },
		burst = { { "water.boom", 1, 0.7 }, { "ab.boom.big", 1, 0.65 }, { "earth.burst", 1, 0.75 } },
		ring = { { "water.splash", 1, 0.75 }, { "water.flow", 0.9, 0.8 } },
		hush = { { "wind.suck", 0.5, 0.75 } },
		breath = { { "void.suck", 0.6, 0.8 }, { "earth.rumble", 0.4, 0.7 } },
		erupt = { { "ab.boom.big", 1, 0.5 }, { "fire.explode", 1, 0.6 }, { "ab.bassdrop", 1, 0.8 }, { "earth.quake", 1, 0.7, 0.15 } },
		bolt = { { "bolt.hit", 0.6, 0.85 }, { "thunder", 0.7, 0.8, 0.12 } },
		rock = { { "fire.whoosh", 0.8, 0.8 }, { "water.boom", 0.8, 0.95, 0.3 } },
		fall = { { "ab.slam", 1, 0.65 }, { "earth.quake", 1, 0.75 }, { "fire.whoosh", 0.9, 0.65 } },
		fist = { { "ab.nova", 1, 0.8 }, { "ab.bassdrop", 0.9, 1.1 } },
		stone = { { "earth.crack", 1, 0.9 }, { "frost.cracks", 0.8, 0.7 }, { "ab.slam", 0.7, 0.8, 0.2 } },
		wind = { { "wind.big", 1, 0.8 } },
		calm = { { "water.flow", 0.35, 0.9 }, { "wind.big", 0.3, 0.9 } },
	},
}
local G: any = nil
function Sound.beat(film: string, beat: string)
	local list = Sound.OF[film] and Sound.OF[film][beat]
	if not list then
		return
	end
	G = G or (require(script.Parent.Parent:WaitForChild("ReignFx")) :: any).tools()
	local function play(s: any)
		local cam = Workspace.CurrentCamera
		G.sound(s[1], cam.CFrame.Position + cam.CFrame.LookVector * 6, s[2], s[3])
	end
	for _, s in list do
		if s[4] then
			task.delay(s[4], play, s)
		else
			play(s)
		end
	end
end
return Sound
