local LiveRig = require("./live_rig")
local env = LiveRig.boot({ players = 1, civilians = 1 })
env.Config.hunterLive.events = false
print("booted")
local A = env.Loader.require(env.shared.Hunter.Attributes)
local S = env.Loader.require(env.shared.Hunter.Scaling)
print(table.concat(A.problems(),";"), table.concat(S.problems(),";"))
local st={strength=100,agility=50,vitality=80,luck=20,charisma=20,intelligence=40,willpower=40}
print(A.effects(st).carry, A.load(A.armourOf("vault_shell3"),"heavy",st).name)
print(A.complete("fighter",{rank=1,stats=st,letters={strength="S"},shape="heavy",armour="heavy"}))
print(env.install())
local r=env.S.handlers.hwWalk(env.players[1],env.sessions[1],{on=true})
print("walk",r and r.ok)
