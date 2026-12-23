local V,M,C=Vector3.new,Enum.Material,Color3.fromHex
return function(origin)
    local root=Instance.new("Model")
    root.Name="Saltwind"
    local function build(name,x,y,z,w,h,d,color,material,solid,angle)
        local p=Instance.new("Part")
        p.Name=name p.Anchored=true p.Size=V(w,h,d)
        p.CFrame=CFrame.new(origin+V(x,y,z))*CFrame.Angles(0,angle or 0,0)
        p.Material=material p.Color=C(color)
        p.CanCollide=solid==true p.CanTouch=false p.CanQuery=p.CanCollide
        p.CastShadow=h>3 p.Parent=root
        return p
    end
    local sea=build("Sapphire shelf",0,-2,0,1500,4,1500,"19668a",M.Glass,true)
    sea.Reflectance=.17
    -- (the last line of the shallows: the reef stands in front of it, server/HunterLive/Mountains)
    for _,s in {-1,1} do
        build("Current",s*728,115,0,3,240,1460,"19668a",M.SmoothPlastic,true).Transparency=1
        build("Current",0,115,s*728,1460,240,3,"19668a",M.SmoothPlastic,true).Transparency=1
    end
    -- Low, continuous sand bars shelter a deep inlet in the east.
    for i=-10,10 do
        local x=i*48
        local r=math.sqrt(112-i*i)
        local south=math.floor(35*r+35*math.cos(i*1.3))
        local north=math.floor(39*r+42*math.sin(i*.73))
        build("Tidal beach",x,1,(south-north)/2,48,4,north+south,"e4ca96",M.Sand,true)
        build("Grassland",x,2.9,(south-north)/2,48,1.6,north+south-64,"799b63",M.Grass,true)
        for _,z in {south,-north} do
            build("Surf",x,.09,z,48,.11,4,"8cede0",M.Neon).Transparency=.59
            if i%3~=0 then
                build("Basalt",x,3,z,23,14,21,"424859",M.Slate,true,i).Shape=Enum.PartType.Ball
            end
        end
    end
    local host=build("Station",0,7,386,1,1,1,"ffd885",M.Neon)
    build("Arrival pier",0,3.7,384,19,1,122,"966244",M.WoodPlanks,true)
    for _,s in {-1,1} do
        for j=1,6 do
            build("Mooring",s*9,3,320+j*20,1.4,8,1.4,"593a35",M.Wood,true)
        end
        for j=1,5 do
            local x,z=s*(35+j%2*6),322-29*j
            build("Fisher house",x,10,z,23,13,20,"f0dfba",M.Plaster,true)
            for _,k in {-1,1} do
                local roof=build("Tile eave",x+k*6,18,z,15,1,24,if s==1 then "a45640" else "305670",M.Slate,true)
                roof.CFrame*=CFrame.Angles(0,0,-k*.38)
            end
            build("Cedar door",x-s*11.55,7,z,1,7,4,"654337",M.Wood)
            for _,k in {-1,1} do build("Window",x-s*11.6,10,z+k*6,.4,4,3,"ffcf81",M.Neon) end
        end
    end
    -- The salt works and their wind-driven pumps
    for i=-1,1 do for j=-1,1 do
        local x,z=-224+i*62,73+j*62
        build("Brine",x,3.8,z,56,.26,56,if j==0 then "94dedf" else "d6b9cc",M.Glass,true)
        for _,s in {-1,1} do
            build("Salt bank",x+28*s,4,z,2,.88,57,"f4eadf",M.Marble,true)
            build("Salt bank",x,4,z+28*s,57,.88,2,"f4eadf",M.Marble,true)
        end
    end end
    for _,x in {-320,-132,250} do
        local z=if x>0 then 172 else 170
        build("Wind tower",x,22,z,16,37,16,"ebe0c5",M.Limestone,true)
        for i=1,4 do
            local a=i*math.pi*.5+.38
            local blade=build("Canvas sail",x+math.sin(a)*12,33+math.cos(a)*12,z+9,4,23,.7,"ffe9b7",M.Fabric)
            blade.CFrame*=CFrame.Angles(0,0,-a)
        end
    end
    for i=1,42 do
        local x,z=206+math.sin(i*2.4)*(50+i*2),12+math.cos(i*2.4)*(50+i*2)
        local h=9+i%8
        build("Juniper",x,4+h/2,z,2,h,2,"593732",M.Wood,true)
        build("Crown",x,5+h,z,16,h,14,"386454",M.Grass).Shape=Enum.PartType.Ball
    end
    for i=1,16 do
        local a=math.pi*i/8
        local x,z=math.sin(a)*100,-199+math.cos(a)*100
        local h=if i%3==0 then 19 else 43
        build("Crown ruin",x,4+h/2,z,12,h,12,"827d7b",M.Limestone,true,a)
        build("Capital",x,4+h,z,17,4,17,"d5bc85",M.Sandstone,true,a)
        if h>20 then build("Crown lintel",x,49,z,40,4,12,"b29465",M.Sandstone,true,a) end
    end
    for i=1,7 do build("Dais",0,3.7+i*.7,-199,72-i*7,1,72-i*7,"e6d0a5",M.Marble,true) end
    -- The quay radio. Thirty lanterns recall the last school ferry.
    for _,s in {-1,1} do
        for i=0,3 do build("Lantern post",12*s,8,309+i*6,.48,9,.48,"68392f",M.Wood,true) end
        for i=1,15 do
            local z=308.4+i*1.2
            local h=11.9-1.1*math.abs(math.sin((z-309)*math.pi/6))
            build("Passenger lantern",12*s,h,z,.76,1.1,.76,if i%3==0 then "9af8ec" else "ffd18a",M.Neon).Shape=Enum.PartType.Ball
        end
    end
    build("Radio booth",8,5,317,3,2.7,2,"315066",M.Metal,true)
    build("Dial",8,6.8,317,2.45,1.3,1.6,"233448",M.Metal,true)
    build("Receiver",7.9,7,317.87,1.8,.22,.1,"8cede0",M.Neon)
    build("Aerial",8.92,8.7,317,.09,3,.09,"ad9579",M.Metal)
    local city={name="Saltwind",id="Saltwind",order=30,center=origin,size=V(1400,540,1400),course={},color=C("8cede0"),tagline="Salt pans, juniper woods and the broken crown",
        places={Radio=origin+V(8,6,317),Station=origin+V(0,7,386),Village=origin+V(0,4,245),Saltern=origin+V(-224,4,73),Woods=origin+V(206,4,12),Sanctuary=origin+V(0,9,-199)}}
    return root,city,host
end