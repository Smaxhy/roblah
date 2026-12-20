-- Shared by the map and city HUD. This journal lives for one play session.
-- Checkpoints are guidance only. Server combat, travel and rewards are unchanged.
local T={}
T.cities={Busan="Tide Hall",Tokyo="Night Market",Taipei="Orchid House",Reykjavik="North Lights",Singapore="Sky Gallery",Dubai="Sun Court",["New York"]="Central Exchange"}
T.island={"Beacon","Village","Orchard","Lava tube","Falls","Crater","Lookout"}
T.found={}
local V=Vector3.new
local nodes={
    Wharf=V(0,0,592),Beacon=V(-143,0,592),
    Station=V(0,4,448),Village=V(47,0,431),Lane=V(0,0,430),Cross=V(0,0,320),
    West=V(-312,0,282),Mouth=V(-389,0,260),["Lava tube"]=V(-362,0,135),
    Bend=V(-376,0,5),North=V(-383,0,-161),Coast=V(-278,0,-420),Falls=V(-168,0,-480),
    Trail=V(0,0,155),Rim=V(0,0,-26),Crater=V(0,0,-62),
    East=V(230,0,320),Orchard=V(230,0,260),Fork=V(230,0,180),
    Bridge=V(448,0,180),Ramp=V(448,0,-9),Lookout=V(448,0,-64),
}
local paths={
    {"Station","Wharf","Beacon"},
    {"Station","Lane","Village"},{"Lane","Cross","West","Mouth","Lava tube","Bend","North","Coast","Falls"},
    {"Cross","Trail","Rim","Crater"},{"Cross","East","Orchard","Fork","Bridge","Ramp","Lookout"},
    {"Trail","Fork"},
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
