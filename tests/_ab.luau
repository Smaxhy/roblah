local Loader = require("./loader")
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local A=Loader.require(root.Hunter.Abilities)
print(#A.list)
local n={} local dup={}
for _,ab in A.list do
 for _,c in A.CLASSES do if ab.class==c then local k=c.." "..ab.slot n[k]=(n[k] or 0)+1 end end
 local key=table.concat({ab.class,ab.group or "",ab.slot,ab.shape,ab.element or "",tostring(ab.subclass),tostring(ab.family),tostring(ab.upTier)},"|")
 dup[key]=dup[key] or {} table.insert(dup[key],ab.id..":"..ab.tier)
end
local ks={} for k,v in n do table.insert(ks,k.."="..v) end table.sort(ks) print(table.concat(ks,"  "))
local c=0 for k,v in dup do if #v>1 then c+=#v-1 if string.find(k,"fighter") or string.find(k,"healer") then print(k,table.concat(v," ")) end end end print("dups",c)
for _,ab in A.list do if ab.class=="healer" and not ab.subclass and not ab.upTier then print(ab.slot,ab.tier,ab.id,ab.shape,ab.kind,ab.mult,ab.heal,ab.unlock) end end
