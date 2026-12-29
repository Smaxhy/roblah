local Rig = require("../ui/rig")
local h = Rig.boot("pc1280", { pack = "BitLeveling", seed = 7, liveCity=false })
local K = h.require(h.sharedRoot.Hunter.KitCodec)
for _, k in {"kit","world"} do
 local e = K.entries(k)
 local nv, nt = 0,0
 for _, x in e do nt += x[6] or 0 end
 print(k, #e, nt, x)
 for i=1,3 do print(e[i][1], e[i][2], e[i][3], e[i][4], e[i][5], e[i][6], e[i][7]) end
 local t=os.clock()
 local n=0
 for i, x in e do local ok, m = pcall(K.load, x) if ok then nv += m.nv end if i > 3000 then break end end
 print("load 300", os.clock()-t, nv)
end
local a, n, t = K.arms(), 0, 0
for _, r in a do n += 1 t += r[6] or 0 end
print("arms", n, t)
