-- Building plots stay in the inner 90 studs. Clear axes connect to the sidewalk graph.
local V,C,M=Vector3.new,Color3.fromRGB,Enum.Material
local ink,pearl,brass=C(33,49,66),C(222,220,205),C(219,157,76)
local function draw(parent,center,deco)
    return function(name,x,y,z,w,h,d,color,material,angle)
        return deco({Name=name,Size=V(w,h,d),CFrame=CFrame.new(center+V(x,y,z))*CFrame.Angles(0,0,angle or 0),
            Color=color,Material=material or M.Metal},parent)
    end
end
local B={}
function B.street(parent,center,c,deco,cross)
    local b=draw(parent,center,deco)
    local tone=if c.district.id=="industrial" then brass else pearl
    b("Service lane",0,.635,0,14,.08,96,C(71,77,84),M.Asphalt)
    for s=-1,1,2 do
        b("Curb inlay",s*6.4,.69,0,.28,.035,96,tone)
        if cross then
            b("Paved cut",s*27.5,.68,0,41,.055,12,C(146,146,139),M.Concrete)
        end
    end
    for j=-3,3 do
        if j%2~=0 then b("Lane dash",0,.69,j*13,.25,.04,8,tone) end
    end
    if cross then c.lanes=true else c.spine=true end
end
function B.court(parent,center,c,building,deco,heights)
    local mode=(c.i*7+c.j*5)%3
    local hi=if c.district.id=="downtown" then 120 elseif c.district.id=="guild" then 110 else 80
    B.street(parent,center,c,deco,true)
    for sx=-1,1,2 do
        for sz=-1,1,2 do
            local broad=if mode==0 then sx==sz elseif mode==1 then sx<0 else sz>0
            local w=if broad then 36 else (if mode==2 then 23 else 29)
            local d=if broad then 34 elseif mode==1 then 22 else 29
            local x,z=sx*(45-w/2),sz*(45-d/2)
            local glass=broad or mode==2
            local h=if broad then heights(hi-25,hi) else heights(25,49)
            local model=building(parent,center+V(x,0,z),w,d,h,{style=if glass then "glass" else nil,
                look=if glass then "office" else "brick",front=if sz>0 then "s" else "n",floor=if glass then 12 else nil,
                hide={[if sx>0 then "w" else "e"]=true,[if sz>0 then "n" else "s"]=true}})
            local b=draw(model,center,deco)
            local accent=c.district.color or brass
            local edge=x-sx*w/2
            b("Arcade roof",edge-sx*3,12,z,6,.65,d,ink)
            b("Eave lamp",edge-sx*5.8,11.6,z,.26,.24,d-.4,accent,M.Neon)
            b("Atrium windows",edge-sx*.22,6,z,.4,10,d-2,C(59,99,116),M.Glass)
            for side=-1,1,2 do
                b("Arcade rib",edge-sx*4.9,6.2,z+side*(d/2-2),.85,11.5,.85,pearl,M.Concrete)
                b("Stair shaft",x+side*(w/2-3),h*.5,z-sz*(d/2+.4),1.4,h,1.2,accent)
            end
            if not broad then
                b("Garden bed",edge-sx*3,1.15,z,2.8,1.1,9,pearl,M.Concrete)
                b("Boxwood",edge-sx*3,2.1,z,2.5,1.7,8.7,C(66,112,85),M.Grass)
            end
        end
    end
end
function B.station(parent,center,c,building,deco,sign)
    local b=draw(parent,center,deco)
    local jade=C(38,148,128)
    for s=-1,1,2 do
        local hall=building(parent,center+V(s*28,0,21),34,44,if s>0 then 44 else 27,{look="brick",front="n",sign=false})
        local wall=draw(hall,center,deco)
        wall("Ticket window",s*28,6,-1.4,29,8,.56,ink,M.Glass)
        wall("Station fascia",s*28,11,-2,34,1.1,2,jade)
        for _,z in {-36,-21,-6} do
            b("Truss column",s*17,8,z,1.4,15,1.4,ink)
            b("Truss wing",s*9,16,z,19,.8,1.2,pearl,M.Metal,-s*.19)
        end
        b("Daylight roof",s*10,16.6,-21,20.5,.42,34,C(94,154,169),M.Glass,-s*.19).Transparency=.4
        b("Departure light",s*15,14.5,-21,.5,.42,31,C(244,223,179),M.Neon)
        b("Tile guide",s*9,.69,-21,.54,.055,42,brass)
        for j=0,2 do
            b("Turnstile",s*(8+j*3.5),2.3,-18,1.2,3.2,5,ink)
            b("Turnstile cap",s*(8+j*3.5),4,-18,1.3,.24,5,jade,M.Neon)
        end
    end
    b("Concourse",0,.62,-21,88,.06,43,C(156,165,163),M.Concrete)
    local signPart=b("Transit entrance",0,12,-36.85,34,3.6,.55,jade)
    sign(signPart,Enum.NormalId.Front,"METRO",pearl,jade,Vector2.new(660,72))
    c.spine=true
end
-- A real raised floor, accessible from either end of a long ramp. Positive
-- X always points uphill locally; sx mirrors the whole kit onto the west side.
local function terrace(parent,center,sx,z,part,deco)
    local b=draw(parent,center,deco)
    local floor=draw(parent,center,part)
    local slope=math.atan2(9,18)
    floor("Garden deck",sx*35,9.1,z,18,1,24,C(136,97,70),M.WoodPlanks)
    floor("Access ramp",sx*17,4.77,z,math.sqrt(405),.65,8,C(167,126,90),M.WoodPlanks,sx*slope)
    for s=-1,1,2 do
        floor("Garden parapet",sx*35,10.9,z+s*11.45,18,2.6,1,pearl,M.Concrete)
        floor("Deck column",sx*40,4.6,z+s*9,1.6,8,1.6,ink)
        floor("Deck column",sx*29,4.6,z+s*9,1.6,8,1.6,ink)
        b("Ramp edge",sx*17,5.25,z+s*3.9,math.sqrt(405),.16,.24,brass,M.Metal,sx*slope)
        b("Vines",sx*35,12.35,z+s*11.45,15,1.3,1.3,C(56,119,85),M.Grass)
    end
    floor("Lookout rail",sx*43.45,10.9,z,1,2.6,22,pearl,M.Concrete)
    b("Deck light",sx*26,8.8,z,.12,.16,22,C(255,213,158),M.Neon)
end

local homes={C(200,218,224),C(213,176,154),C(177,196,178),C(221,211,184)}
function B.residential(parent,center,c,tall,building,part,deco,tree,bench,heights)
    local mode=(c.i+3*c.j+math.floor(c.i/3))%4
    local side=if (c.i+c.j)%2==0 then 1 else -1
    local high=if tall then heights(116,160) else heights(61,90)
    local accent=if mode==0 or mode==3 then C(52,105,116) else C(153,86,62)
    local count=0
    local function tower(x,z,w,d,ratio)
        count+=1
        local h=math.floor(high*ratio)
        local sign=if z<0 then -1 else 1
        local model=building(parent,center+V(x,0,z),w,d,h,{
            front=if z<0 then "n" else "s",look="apartment",hide={e=true,w=true},ends=true,
            color=homes[1+(c.i*7+c.j*3+count)%4],awning=accent})
        -- Keep all facade pieces inside the tower model during war damage.
        local wall=draw(model,center,deco)
        local facade=z+sign*(d*.5+.6)
        local col=x+side*(w*.5-5)
        wall("Stair core",col,h*.5,facade,5,h,1.6,accent,M.Concrete)
        wall("Stair glass",col,h*.5,facade+sign*.9,1.4,h-6,.26,ink,M.Glass)
        for level=16,h-4,24 do
            local bx=x-side*w*.21
            local width=math.min(w*.46,23)
            wall("Loggia",bx,level,facade+sign, width-.12,.55,3.4,pearl,M.Concrete)
            wall("Balustrade",bx,level+1.3,facade+sign*2.55,width,2.2,.32,accent,M.Glass).Transparency=.26
        end
    end
    local b=draw(parent,center,deco)
    b("Pedestrian street",0,.645,0,96,.07,13,C(123,130,134),M.Cobblestone)
    for s=-1,1,2 do
        b("Side drain",0,.695,s*6,95,.03,.34,ink)
    end
    c.crossWalk=true
    if mode==0 then
        -- Three heights frame an enclosed yard; one side is a full-height slab.
        tower(0,-30,84,26,1)
        tower(-26,30,33,28,.54)
        tower(26,30,33,28,.77)
        for _,x in {-25,25} do
            tree(center+V(x,.6,-11),1.1,parent)
            bench(center+V(x,.6,10),true,parent)
        end
    elseif mode==1 then
        -- Diagonal towers and a public rooftop tea garden on the empty corner.
        tower(-side*25,-28,37,31,1)
        tower(side*24,28,39,29,.75)
        terrace(parent,center,side,-27,part,deco)
        tree(center+V(-side*33,.6,28),1.4,parent)
        bench(center+V(-side*23,.6,28),false,parent)
    elseif mode==2 then
        -- Stepped townhouses above a covered east-west arcade.
        for s=-1,1,2 do
            tower(s*side*9,s*31,68,24,if s==1 then .61 else .83)
            for x=-33,33,22 do
                b("Pergola pier",x,6.3,s*9,1,11.4,1,accent,M.Concrete)
            end
            b("Pergola canopy",0,12,s*12,72,.55,9,ink,M.Metal)
            b("Eave ribbon",0,11.7,s*8,70,.15,.32,brass,M.Neon)
            tree(center+V(-s*side*36,.6,s*28),1.1,parent)
        end
    else
        -- A breezeway with one garden on each side and two through routes.
        c.crossWalk=nil c.lanes=true
        for s=-1,1,2 do
            tower(s*27,s*26,32,35,if s==1 then 1 else .71)
            local x,z=-s*27,s*26
            b("Rain garden",x,.65,z,29,.09,29,C(89,130,95),M.Grass)
            b("Lily pool",x,.74,z,16,.1,16,C(65,148,155),M.Glass)
            tree(center+V(x+11,.6,z-9),1.2,parent)
            bench(center+V(x-11,.6,z),false,parent)
        end
        b("Garden path",0,.717,0,11,.055,96,C(166,162,143),M.Concrete)
    end
end

function B.parking(parent,center,c,part,deco,car,hash)
    local b=draw(parent,center,deco)
    local kind=c.i%3
    -- The central parking site doubles as a rally point during attacks.
    c.lanes=true
    for sx=-1,1,2 do
        for sz=-1,1,2 do
            if kind==2 and sx==sz then
                terrace(parent,center,sx,sz*28,part,deco)
                continue
            end
            for i=1,3 do
                local x=sx*(5+11*i)
                b("Bay line",x+sx*5.5,.71,sz*28,.25,.04,17,pearl)
                if hash(c.i*7+sx*i,c.j*5+sz,4)<.67 then
                    car(center+V(x,.68,sz*28),if sz>0 then 0 else math.pi,nil,nil,parent)
                end
            end
            if kind==1 or kind==0 and sz<0 then
                local x,z=sx*27,sz*28
                b("Solar canopy",x,11,z,34,.6,18,C(33,59,88),M.Glass,.075*sx)
                for i=-2,2 do b("Panel separator",x+i*6,11.36+i*sx*.45,z,.2,.14,18,pearl) end
                for j=-1,1,2 do
                    local h=10+j*sx*1.2
                    b("Carport mast",x+j*16,h*.5+.68,z,1,h,1,ink)
                end
            end
        end
    end
    for j=-3,3 do
        if j~=0 then b("Access strip",0,.705,j*13,.3,.04,6,brass) end
    end
end

-- lots facing a lane, up to three a side: what players own stands on them (Games/BitLeveling/Property).
-- The server puts down what a body bumps into and a door; what each player sees is drawn by their own
-- client (client/PlaceSets). give(id, at, mass, door, w, d, h) tells the map about each one.
function B.lots(parent,center,c,deco,signText,give)
    local LifeSim=(_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"))
    local PlaceLook=require(LifeSim:WaitForChild("Hunter"):WaitForChild("PlaceLook"))
    local HomeLook=require(LifeSim:WaitForChild("Hunter"):WaitForChild("HomeLook"))
    local Property=require(LifeSim:WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("Property"))
    B.street(parent,center,c,deco,false)
    local street
    local taken={}
    for n,block in Property.BLOCKS do
        if block.cell==c.key then
            street=block.street
            for id,lot in Property.LOTS do
                if lot[1]==n then
                    local west=lot[2]<=3
                    local row=(lot[2]-1)%3-1
                    local home=HomeLook.SIZE[id]
                    local along=lot[3] or row*PlaceLook.W
                    local wide=if home then home.w else PlaceLook.W
                    for k=-1,1 do
                        if math.abs(k*PlaceLook.W-along)<wide/2 then taken[(if west then 1 else 4)+k+1]=true end
                    end
                    local at=CFrame.new(center+V(if west then -27 else 27,.6,along))*CFrame.Angles(0,if west then math.pi/2 else -math.pi/2,0)
                    local m=Instance.new("Model")
                    m.Name="Lot_"..id
                    m.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
                    m:SetAttribute("Place",id)
                    m.Parent=parent
                    local mass,door=(if home then HomeLook else PlaceLook).solid(m,at,id)
                    give(id,at,mass,door,if home then home.d else PlaceLook.D,wide,PlaceLook.SOLID)
                end
            end
        end
    end
    local b=draw(parent,center,deco)
    -- (where nobody builds: a little garden with a bench)
    for k=1,6 do
        if not taken[k] then
            local x,z=if k<=3 then -27 else 27,((k-1)%3-1)*PlaceLook.W
            b("Garden lawn",x,.72,z,29,.1,PlaceLook.W-1,C(96,142,82),M.Grass)
            b("Garden path",x,.78,z,29,.06,4,C(196,186,166),M.Slate)
            b("Garden hedge",x+(if x<0 then -14 else 14),1.9,z,1.4,2.6,PlaceLook.W-2,C(74,116,72),M.Grass)
            for s=-1,1,2 do
                b("Garden trunk",x+s*6,3,z+s*8,1,5,1,C(112,84,62),M.Wood)
                b("Garden crown",x+s*6,8,z+s*8,6,6,6,C(84,128,76),M.Grass)
            end
            b("Garden bench",x,1.6,z-3.4,6,.5,1.8,C(150,108,74),M.Wood)
            b("Garden bench leg",x,1.05,z-3.4,5,.7,1.2,ink,M.Metal)
            b("Garden bench back",x,2.6,z-4.2,6,1.6,.3,C(150,108,74),M.Wood)
        end
    end
    -- the lane's name at both ends
    for s=-1,1,2 do
        -- (the post ends under the plate: its words are free, on both faces)
        b("Lane post",7.2,4.42,s*45,.4,7.64,.4,ink)
        local plate=b("Lane name",7.2,9,s*45,7.6,1.6,.3,ink)
        for _,face in {Enum.NormalId.Back,Enum.NormalId.Front} do
            signText(plate,face,street or "",pearl,ink,Vector2.new(400,80))
        end
    end
end
return B
