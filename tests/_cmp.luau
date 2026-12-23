local luau=require("@lune/luau") local fs=require("@lune/fs") local process=require("@lune/process")
for _,f in process.args do
 local src=fs.readFile(f)
 for o=0,2 do for d=0,2 do print(f,o,d) local ok,e=pcall(luau.compile,src,{optimizationLevel=o,debugLevel=d}) print(ok, not ok and e or #e) end end
end
