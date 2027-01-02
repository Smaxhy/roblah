--[[
	THE PARTY of a server of your own (server/FriendServers, Crews.party), on the real server code:
	nobody begins before the host starts everyone; only the host picks; the others make a character
	and wait; or everyone goes on with the life they have.
		LIFESIM_PACK=BitLeveling lune run tests/party_lobby_check
]]
local process = require("@lune/process")
local Harness = require("./harness")
local vtask = Harness.task
local h = Harness.boot({ name = "pc", width = 1440, height = 900, inset = 58, touch = false, keyboard = true, mouse = true }, { seed = 12 })
local fails, finished = 0, false
local function check(ok: any, msg: string, why: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or why == nil then "" else ": " .. tostring(why)))
	if not ok then
		fails += 1
	end
end
local function driver()
	h.require(h.serverRoot).start()
	local function add(name: string, id: number)
		local fn = h.addPlayer(name, id)
		vtask.wait(0.5)
		return function(action: string, payload: any?)
			vtask.wait(0.25)
			return fn(action, payload)
		end
	end
	local ann, bo = add("Ann", 9002), add("Bo", 9003)
	ann("hello", { openingFinished = true })
	bo("hello", { openingFinished = true })
	local Crews = h.require(h.serverRoot.Crews)

	print("the guests are here before the host")
	check(Crews.party(9001, 9002, "Host") == true and Crews.party(9001, 9003, "Host") == true, "both are sent to the lobby")
	local s = ann("lobbyOpen")
	check(s.ok and s.crew.lobby and #s.crew.members == 2 and s.crew.waitHost == "Host" and not s.crew.captain, "one lobby, waiting for the host", s.error)
	check(not ann("lobbySet", { key = "difficulty", value = h.pack.difficulties.default }).ok, "a guest can't pick anything")
	check(ann("crewTogetherReady", { first = "Ann", confirm = true }).ok and bo("crewTogetherReady", { first = "Bo", confirm = true }).ok, "they make their characters")
	s = ann("crewState")
	check(s.crew.together.youReady and not s.crew.together.everyone, "ready, and still waiting for the host")
	check(not ann("crewTogetherStart").ok and ann("friends").life == nil, "nobody can start without the host")

	print("the host arrives")
	local host = add("Host", 9001)
	host("hello", { openingFinished = true })
	check(Crews.party(9001, 9001, "Host") == true, "the host is sent to the lobby too")
	s = host("crewState")
	check(s.crew.captain and s.crew.waitHost == nil and #s.crew.members == 3, "and leads it")
	check(not host("crewTogetherStart").ok, "no start before the host has a character")
	check(host("crewTogetherReady", { first = "Mina", confirm = true }).ok, "the host makes one")
	local go = host("crewTogetherStart")
	check(go.ok and go.life ~= nil, "START", go.error)
	local a, b = ann("friends").life, bo("friends").life
	check(a and b and a.alive and b.alive and a.year == go.life.year and b.year == go.life.year, "all three begin at once, in the same year")
	check(Crews.party(9001, 9002, "Host") == false, "a party that has begun holds nobody back")

	print("going on with the lives they have")
	check(host("lobbyOpen").ok, "the lobby opens again")
	check(not bo("lobbySet", { key = "lives", value = "keep" }).ok, "a guest can't choose that")
	s = host("lobbySet", { key = "lives", value = "keep" })
	check(s.ok and s.crew.lobby.lives == "keep" and s.crew.together.everyone, "with their own lives everyone is ready", s.error)
	go = host("crewTogetherStart")
	check(go.ok and go.goOn and go.life and go.life.first == "Mina", "the host goes on with the same life", go.error)
	check(ann("friends").life.first == a.first and ann("friends").life.year == a.year, "and so do the others")
	finished = true
end
Harness.run(driver, h, nil, 600)
check(finished, "the test ran to its end")
for _, e in h.errors do
	if not finished or string.find(e, "failed for", 1, true) then
		check(false, string.sub(tostring(e), 1, 300))
	end
end
print(if fails == 0 then "party_lobby_check: all ok" else fails .. " failed")
process.exit(if fails == 0 then 0 else 1)
