local luau=require("@lune/luau") local fs=require("@lune/fs") local process=require("@lune/process")
for _,f in process.args do local src=fs.readFile(f)
 local at=string.find(src,"\n\tlocal S, sim",1,true) or string.find(src,"local BuildsMod",1,true)
 local best=-1
 for n=0,40 do local add="" for i=1,n do add..="\n\tlocal _z"..i.." = "..i end
  local s2=string.gsub(src,"\n\tlocal PW: any = {}",function(x) return x..add end,1)
  if pcall(luau.compile,s2,{optimizationLevel=1,debugLevel=2}) then best=n else break end end
 print(f,"slack",best) end
