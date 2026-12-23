-- Eye-level detail runs between portals. All parts stay in a shallow shell.
local V,CF,A,M,C=Vector3.new,CFrame.new,CFrame.Angles,Enum.Material,Color3.fromRGB
local slate=C(45,52,67)
local sand=C(127,107,82)
local rust=C(113,69,46)
local light=C(252,194,117)
local function intervals(half,raw)
    local cuts={}
    for token in string.gmatch(raw or "0","[^,]+") do
        local p=tonumber(token)
        if p then table.insert(cuts,p) end
    end
    table.sort(cuts)
    local segments={}
    local cursor=-half+2
    for _,cut in cuts do
        if cut-14>cursor+6 then table.insert(segments,{cursor,math.min(half-2,cut-14)}) end
        cursor=math.max(cursor,cut+14)
    end
    if half-2>cursor+6 then table.insert(segments,{cursor,half-2}) end
    return segments
end
return function(folder,room,family,id,tint,low)
    local c,size=room:GetAttribute("ArtCenter"),room:GetAttribute("ArtSize")
    local rng=Random.new(room:GetAttribute("ArtSeed") or 73)
    -- (cut from the room's own rock)
    local wall=room:GetAttribute("WallTint")
    local slate=if typeof(wall)=="Color3" and family~="city" then wall:Lerp(slate,.3) else slate
    local lights,count=0,0
    for _,side in {"left","right","near","far"} do
        local across=side=="near" or side=="far"
        local half=(if across then size.X else size.Z)/2
        local sign=if side=="near" or side=="right" then 1 else -1
        local edge=(if across then size.Z else size.X)*.5
        local function part(name,x,y,depth,w,h,d,color,mat,tilt,wedge)
            count+=1
            local p=Instance.new(if wedge then "WedgePart" else "Part")
            p.Name=name p.Anchored=true p.CanTouch=false p.CanCollide=false p.CanQuery=false p.CastShadow=false
            p.Size=V(w,h,d)
            local offset=if across then V(x,y,sign*(edge-depth)) else V(sign*(edge-depth),y,x)
            p.CFrame=CF(c+offset)*A(0,if across then 0 else math.pi/2,tilt or 0)
            p.Color=color p.Material=mat
            p.Parent=folder
            return p
        end
        local function lamp(p,col)
            if lights>=(if low then 1 else 3) then return end
            local l=Instance.new("PointLight")
            l.Range=21 l.Color=col l.Brightness=1.12 l.Shadows=false l.Parent=p
            lights+=1
        end
        for _,span in intervals(half,room:GetAttribute("Open_"..side)) do
            local width=span[2]-span[1]
            local n=math.clamp(math.floor(width/16),1,if low then 2 else 5)
            local w=width/n
            for i=1,n do
                if not folder.Parent or count>=(if low then 54 else 142) then return end
                local x=span[1]+(i-.5)*w
                if family=="cave" then
                    local ice=id=="ice" or id=="crevasse"
                    local col=if ice then C(96,153,178) elseif id=="hive" or id=="nest" then sand elseif id=="lavatube" or id=="forge" then C(65,44,45) else slate
                    local mat=if ice then M.Ice else M.Rock
                    local seam=rng:NextNumber(4,9)
                    local slope=rng:NextNumber(-.125,.125)
                    local depth=rng:NextNumber(.5,1.3)
                    part("Folded bedrock",x,seam*.5,depth,w,seam+1,depth*2.2,col,mat,slope)
                    part("Overhang",x,seam+6.9,.42,w,12,1.7,col:Lerp(slate,.33),mat,slope)
                    local vein=part("Mineral fault",x,seam+.67,.82,w*.96,.23,1.2,tint,M.Neon,slope)
                    vein.Transparency=.28
                    if i==1 then lamp(vein,tint) end
                    if not low then
                        part("Scree",x-w*.15,1.4,1.74,w*.61,3.7,2.45,col:Lerp(slate,.41),M.Basalt,.14,true)
                        for k=-1,1 do
                            local length=rng:NextNumber(2,5)
                            local shard=part("Split geode",x+w*.26+k,1+length*.34,1.9,.9,length,.85,tint,if k==0 then M.Neon else M.Glass,k*-.42)
                            shard.Transparency=if k==0 then .37 else .18
                        end
                    end
                elseif family=="city" then
                    part("Shutter",x,5,.3,w-.7,10,.6,slate,M.DiamondPlate)
                    part("Shop canopy",x,10.6,1.3,w,1,3,if i%2==0 then rust else C(49,95,96),M.Fabric)
                    local strip=part("Shop lamp",x,10,1.85,w*.8,.18,.42,light,M.Neon)
                    if i==1 then lamp(strip,light) end
                    for k=-1,1,2 do part("Frame",x+k*(w*.5-.42),5,.8,.54,10,1.3,sand,M.Brick) end
                elseif family=="forest" then
                    part("Bole",x,9,.86,3,19,3,rust,M.Wood,.08)
                    for k=-1,1,2 do part("Buttress root",x+2*k,1,.97,2,7,2,rust,M.Wood,.71*k,true) end
                    local moss=part("Luminous moss",x,3,1.98,3.4,.5,2,C(170,235,123),M.Neon)
                    moss.Shape=Enum.PartType.Ball
                    if i==1 then lamp(moss,moss.Color) end
                else
                    local stone=if id=="crypt" then C(69,61,80) else C(88,95,111)
                    part("Plinth",x,1,.87,w,2,2.1,stone,M.Marble)
                    part("Carved niche",x,9,.32,w*.7,14,.66,slate,M.Basalt)
                    for k=-1,1,2 do
                        part("Fluted pier",x+k*w*.4,10,1,1.5,20,2,stone,M.Marble)
                        part("Crown moulding",x+k*w*.4,16,1.32,2.15,1,2.3,sand,M.Metal)
                    end
                    local jewel=part("Ward stone",x,9,1,2,2,1,tint,M.Neon,math.pi/4)
                    if i==1 then lamp(jewel,tint) end
                    if not low then
                        for k=-1,1,2 do part("Gable",x+k*w*.166,14,1.05,w*.38,.85,1.4,sand,M.Marble,-k*.44) end
                    end
                end
            end
            task.wait()
        end
    end
end
