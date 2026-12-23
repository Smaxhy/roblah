local Loader = require("./loader")
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local S=Loader.require(root.Hunter.Scaling)
local Mo={60,135,300,600,1100,2400}
for r=1,6 do local b=S.typicalBlow(r) local hp=Mo[r]*S.CURVE_HP[r]*(r>=3 and 1.1 or 1) print(r,"unit",S.typicalUnit(r),"blow",b,"trash",hp,"blows",hp/b) end
print(table.concat(S.problems(),"; "))
