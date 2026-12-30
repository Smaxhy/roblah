--[[
	WHAT THE FILMS SOUND LIKE IN THE GAME (client/Films): the game's own sounds (client/WorldSfx, AbilitySfx) on the
	films' own beats. client/Cinematics.film plays them. The films in a place of their own are silent.
		Sound.open(film, length)    it begins: what lies under it, the music made ready
		Sound.beat(film, beat)      one beat, where the camera is
		Sound.close(film, skipped)
	A beat: a list of { name, volume, pitch, later? }. UNDER: from that beat on these ambiences lie under the film.
	RISE: a recording that ends exactly so many seconds after the beat. SONG: the music starts with that beat and
	its biggest part begins so many seconds later.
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
Sound.UNDER = {
	sixwings = {
		start = { { "amb.wind", 0.55, 0.9 } },
		jump = { { "amb.wind", 0.9, 1.1 } },
		sprout = { { "amb.wind", 0.9, 1.1 }, { "amb.choir", 0.45, 1 } },
		crash = { { "amb.wind", 0.35, 0.85 } },
		sand = { { "amb.wind", 0.35, 0.85 }, { "amb.desert", 1, 1 } },
		water = { { "amb.wind", 0.35, 0.85 }, { "amb.water.lap", 1.2, 0.85 } },
		ice = { { "amb.wind.cold", 0.7, 1 }, { "amb.ice", 1.2, 1 } },
		fire = { { "amb.lava", 1, 1 }, { "amb.fire", 0.9, 0.9 } },
		leaf = { { "amb.wind", 0.35, 1 }, { "amb.forest", 1.1, 1 } },
		stone = { { "amb.wind", 0.35, 0.85 }, { "amb.cave", 1, 0.85 } },
		close = { { "amb.hum", 0.9, 0.7 }, { "amb.choir", 0.8, 0.9 } },
		burst = { { "amb.choir", 1.2, 1 }, { "amb.space", 0.7, 1 } },
		sweep = { { "amb.choir", 1, 1 }, { "amb.wind", 0.9, 1 } },
		land = { { "amb.wind", 0.6, 0.9 } },
	},
	volcano = {
		start = { { "amb.water.lap", 0.7, 0.95 }, { "amb.wind", 0.3, 0.9 } },
		crack = { { "amb.water.lap", 0.7, 0.8 }, { "amb.hum", 0.8, 0.6 } },
		boil = { { "amb.water.lap", 1, 0.7 }, { "amb.lava", 0.7, 0.8 } },
		burst = { { "amb.lava", 1, 0.85 }, { "amb.water.lap", 1, 0.7 } },
		hush = { { "amb.lava", 0.3, 0.7 }, { "amb.wind", 0.25, 0.7 } },
		erupt = { { "amb.lava", 1.2, 0.9 }, { "amb.thunder", 1, 0.9 }, { "amb.fire", 0.9, 0.8 } },
		stone = { { "amb.wind", 0.8, 0.8 }, { "amb.fire", 0.4, 0.8 } },
		calm = { { "amb.water.lap", 0.8, 0.95 }, { "amb.wind", 0.4, 0.9 } },
	},
}
Sound.RISE = {
	sixwings = { dive = { 0.85, volume = 0.6 }, close = { 1.2, volume = 0.8 } },
	volcano = { boil = { 0.8, volume = 0.6 }, hush = { 1, volume = 0.8 } },
}
Sound.SONG = {
	sixwings = { cue = "archMode", at = "sprout", lands = 11.2 }, -- (the burst: the mode plays on with it)
	volcano = { cue = "worldBoss", at = "crack", lands = 5.5 }, -- (the eruption)
}
local G: any = nil
local function near(name: string): any
	local ok, m = pcall(function()
		return require(script.Parent.Parent:WaitForChild(name)) :: any
	end)
	return if ok then m else nil
end
local begun = false
function Sound.open(film: string, length: number)
	local Scene, Music = near("SceneSfx"), near("Music")
	begun = true
	if Scene then
		pcall(Scene.open, { kind = "film", length = length }, { film = film, floor = Sound.UNDER[film].start })
	end
	if Music and Sound.SONG[film] then
		pcall(Music.prepare, Sound.SONG[film].cue)
	end
	Sound.beat(film, "start")
end
function Sound.close(film: string, skipped: boolean?)
	if not begun then
		return -- (it never came up)
	end
	local Scene, Music = near("SceneSfx"), near("Music")
	if Scene then
		pcall(Scene.close, skipped)
	end
	-- (the music goes on for a breath: whatever comes next may take it over)
	if Music and Sound.SONG[film] then
		pcall(Music.moment, Sound.SONG[film].cue, 3)
	end
	begun = false
end
function Sound.beat(film: string, beat: string)
	local Scene = near("SceneSfx")
	local under, rise, song = Sound.UNDER[film] and Sound.UNDER[film][beat], Sound.RISE[film] and Sound.RISE[film][beat], Sound.SONG[film]
	if Scene and under and beat ~= "start" then
		pcall(Scene.floor, under, if beat == "burst" or beat == "erupt" or beat == "crash" then 0.12 else 0.45)
	end
	if Scene and rise then
		pcall(Scene.rise, rise[1], { volume = rise.volume })
	end
	if song and song.at == beat then
		local Music = near("Music")
		if Music then
			pcall(Music.build, song.cue, song.lands, 30)
		end
	end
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
