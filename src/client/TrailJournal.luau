-- Shared by the map and city HUD. This journal lives for one play session.
-- Checkpoints are guidance only. Server combat, travel and rewards are unchanged.
local T={}
T.cities={Busan="Tide Hall",Tokyo="Night Market",Taipei="Orchid House",Reykjavik="North Lights",Singapore="Sky Gallery",Dubai="Sun Court",["New York"]="Central Exchange"}
T.island={"Cape light","Village","Orchard","Lava tube","Falls","Crater","Dawn Crown"}
T.found={}
local V=Vector3.new
-- (Jeju's ways, as server/HunterLive/Jeju lays them)
local nodes={
    Station=V(0,8,722),Quay=V(0,0,668),Village=V(0,0,590),Fork=V(0,0,490),
    S1=V(-64,0,390),S2=V(60,0,300),S3=V(-80,0,226),S4=V(96,0,166),S5=V(-92,0,104),S6=V(88,0,46),S7=V(-66,0,2),S8=V(0,0,-56),Crater=V(0,0,-150),
    E1=V(170,0,476),E2=V(320,0,440),Orchard=V(452,0,440),E3=V(600,0,404),E4=V(790,0,180),E5=V(850,0,-30),E6=V(912,0,-112),["Dawn Crown"]=V(1076,0,-120),
    N1=V(740,0,-250),N2=V(640,0,-400),N3=V(590,0,-520),["Crescent beach"]=V(648,0,-596),N4=V(470,0,-560),N5=V(330,0,-590),["Pony pasture"]=V(330,0,-470),
    N6=V(90,0,-600),N7=V(-60,0,-606),Falls=V(-196,0,-640),
    W1=V(-380,0,-540),W2=V(-520,0,-400),W3=V(-640,0,-260),W4=V(-600,0,-110),W5=V(-720,0,60),W6=V(-830,0,170),W7=V(-980,0,226),["Cape light"]=V(-1128,0,250),
    C1=V(-170,0,460),C2=V(-340,0,470),C3=V(-520,0,500),C4=V(-640,0,380),Mouth=V(-640,0,260),C5=V(-720,0,200),
    D1=V(-430,0,570),D2=V(-500,0,632),["Divers' cave"]=V(-640,0,552),
    T1=V(-540,0,200),T2=V(-440,0,130),["Lava tube"]=V(-384,0,50),T3=V(-470,0,-40),
}
local paths={
    {"Station","Quay","Village","Fork","S1","S2","S3","S4","S5","S6","S7","S8","Crater"},
    {"Fork","E1","E2","Orchard","E3","E4","E5","E6","Dawn Crown"},
    {"E5","N1","N2","N3","N4","N5","N6","N7","Falls","W1","W2","W3","W4","W5","W6","W7","Cape light"},
    {"N3","Crescent beach"},{"N5","Pony pasture"},
    {"Fork","C1","C2","C3","C4","Mouth","C5","W6"},{"C2","D1","D2","Divers' cave"},
    {"Mouth","T1","T2","Lava tube","T3","W4"},
}
local function flat(a,b)
    return math.sqrt((a.X-b.X)^2+(a.Z-b.Z)^2)
end
local links={}
for key in nodes do links[key]={} end
for _,path in paths do
    for i=2,#path do
        local a,b=path[i-1],path[i]
        links[a][b]=flat(nodes[a],nodes[b])
        links[b][a]=links[a][b]
    end
end
function T.path(start,goal)
    if not nodes[goal] then return {} end
    local from,best=nil,math.huge
    for id,p in nodes do
        local d=flat(start,p)
        if d<best then from,best=id,d end
    end
    local cost,parent,done={[from]=0},{},{}
    while true do
        local at,dist=nil,math.huge
        for key,value in cost do
            if not done[key] and value<dist then at,dist=key,value end
        end
        if not at or at==goal then break end
        done[at]=true
        for key,w in links[at] do
            if dist+w<(cost[key] or math.huge) then cost[key],parent[key]=dist+w,at end
        end
    end
    local out={}
    local id=parent[goal]
    while id do
        table.insert(out,1,nodes[id])
        id=parent[id]
    end
    if out[1] and flat(start,out[1])<12 then table.remove(out,1) end
    return out
end
function T.route(places,goal,here)
    if not places or not places[goal] or not places.Crater then return nil end
    local origin=places.Station-nodes.Station
    local steps=T.path(here-origin,goal)
    for i,p in steps do steps[i]=origin+p end
    return {steps=steps,index=1,goal=goal,places=places}
end
function T.nextPoint(route,here)
    local p=route.steps[route.index]
    while p and flat(here,p)<11 do
        route.index+=1
        p=route.steps[route.index]
    end
    return p or route.places[route.goal],p~=nil
end
function T.count(list)
    local done,total=0,0
    for key,value in list do
        total+=1
        if T.found[if type(key)=="number" then value else key] then done+=1 end
    end
    return done,total
end
return T
