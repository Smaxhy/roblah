--[[
	IS THE PLACE OF AN ISLAND'S FILM HERE YET (client). An island is built minutes, sometimes seconds, before
	you stand on it, and Roblox sends a place piece by piece. Every film of the three islands asks for the real
	boat, the real gate, the real crater, and when one wasn't there yet it gave up: only its name came on the
	screen. ("island cutscebes also dont work and start".) Now client/Cinematics waits for the place, behind black.

		FilmPlace.ready(d) -> (boolean, what is missing)     d: what the server sent ({ story, film })
		FilmPlace.WAIT                                       the longest anybody waits, in seconds

	The server says how many parts a place has (attribute "FilmParts", HunterLive/IslandArcs.keep). A place counts as
	here with most of them, or when nothing more of it has come for a moment (a weak device never gets them all).
]]
local Workspace = game:GetService("Workspace")

local FilmPlace = { WAIT = 7, ENOUGH = 0.8, STILL = 1.2 }

FilmPlace.NEEDS = {
	saltwind = { crossing = { "RideBoat" }, tide = { "Drowned", "Tide" }, wings = { "GlassGate", "Peak" }, home = { "Harbour", "Peak" }, away = { "Land" } },
	jeju = { crossing = { "RideBoat" }, grey = { "Village" }, stair = { "Crater" }, home = { "Harbour", "Crater" }, away = { "Land" } },
	kettlehorn = {
		crossing = { "RideBoat" }, drum = { "Lowharbor" }, eruption = { "Land" }, wakes = { "Crater" }, rises = { "Crater" }, climbs = { "Crater" }, sleeps = { "Crater" },
		home = { "Landing", "Crater" }, away = { "Land" },
	},
} :: { [string]: { [string]: { string } } }

-- (how many parts of each were here at the last look, and since when)
local seen: { [Instance]: { n: number, at: number } } = setmetatable({}, { __mode = "k" }) :: any

local function parts(m: Instance): number
	local n = 0
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

function FilmPlace.root(id: string): Instance?
	for _, c in Workspace:GetChildren() do
		local root = if c.Name == "Island_" .. id then c else c:FindFirstChild("Island_" .. id)
		if root then
			return root
		end
	end
	return nil
end

function FilmPlace.ready(d: any, now: number?): (boolean, string?)
	local t = now or os.clock()
	-- (another land's film, client/SkyFilm: it asks for nothing here)
	local story = d.story or "saltwind"
	local need = (FilmPlace.NEEDS[story] or {})[d.film]
	if not need then
		return true, nil
	end
	local root = FilmPlace.root(story)
	if not root then
		return false, "the island"
	end
	for _, name in need do
		local m = root:FindFirstChild(name)
		local n = if m then parts(m) else 0
		if not m or n == 0 then
			return false, name
		end
		local all = m:GetAttribute("FilmParts")
		if type(all) == "number" and n < all * FilmPlace.ENOUGH then
			local was = seen[m]
			if not was or was.n ~= n then
				seen[m] = { n = n, at = t }
				return false, name
			elseif t - was.at < FilmPlace.STILL then
				return false, name
			end
		end
	end
	return true, nil
end

return FilmPlace
