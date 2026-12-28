-- Local architectural detail for the occupied chamber. No changes to pathfinding or hit tests.
local V, A, C, M = Vector3.new, CFrame.Angles, Color3.fromRGB, Enum.Material
local styles = {}
for family, names in {
	cave={"cavern","mine","ice","nest","hive","lair","forge","burrows","crevasse","den","lavatube","obsidian","quarry","mushroom","slime"},
	court={"fort","throne","crypt","ruin","citadel","bastion","cathedral","sanctum","library","manor","tomb","lichtower","mirror"},
	city={"street","market"},
	forest={"grove","jungle","bamboo"},
} do
	for _,id in names do styles[id]=family end
end
-- (a newer place is cut as the older one it takes after)
for id, like in require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("PlaceKin")).LIKE do
	styles[id] = styles[id] or styles[like]
end
local hues = {ice=C(158,225,255), mine=C(255,177,76), nest=C(193,234,103), hive=C(255,183,64),
	lair=C(255,99,53),forge=C(255,118,62),crypt=C(163,148,255),ruin=C(87,227,201),throne=C(255,192,87)}
hues.grove,hues.jungle,hues.bamboo=C(190,236,140),C(236,226,130),C(206,240,170)
hues.slime,hues.lichtower,hues.mirror=C(150,255,160),C(140,255,170),C(214,218,255)
hues.lavatube,hues.obsidian=hues.lair,hues.forge
-- (a forest's leaves: two shades to mix, the lower ones, what they are made of, what hangs from them)
local LEAF={grove={C(32,72,62),C(58,104,66),C(40,86,66)},bamboo={C(72,118,62),C(128,162,84),C(92,138,70)},
	papergarden={C(236,190,196),C(250,226,222),C(244,206,206),M.Cardboard,C(250,238,226)}}
local function draw(root, room, family, id,low)
	local size, c = room:GetAttribute("ArtSize"),room:GetAttribute("ArtCenter")
	local w,h,d = size.X/2, size.Y, size.Z/2
	local rng = Random.new(room:GetAttribute("ArtSeed") or 1)
	local glow = hues[id] or C(99,212,230)
	local dark,stone=C(29,34,48),C(62,68,81)
	-- (cut from the room's own rock)
	local wall=room:GetAttribute("WallTint")
	if typeof(wall)=="Color3" and family~="city" then stone=wall:Lerp(stone,.2) dark=wall:Lerp(C(22,24,32),.5) end
	local count=0
    local function block(name,x,y,z,s,col,mat,rot,wedge)
        count+=1
        if count%24==0 then
            task.wait()
            if not root.Parent then error("room changed") end
        end
		local p=Instance.new(if wedge then "WedgePart" else "Part")
		p.Name=name
		p.Anchored=true
		p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
		p.CastShadow=false
		p.Color,p.Size,p.Material=col,s,mat or M.Slate
		p.CFrame=CFrame.new(c+V(x,y,z))*(rot or CFrame.identity)
		p.Parent=root
		return p
	end
	local function drift(p,color)
		local e=Instance.new("ParticleEmitter")
		e.Texture="rbxasset://textures/particles/sparkles_main.dds"
		e.Color=ColorSequence.new(color)
		e.Size=NumberSequence.new(.32,0)
		e.Speed=NumberRange.new(2,4)
		e.EmissionDirection=Enum.NormalId.Bottom
		e.SpreadAngle=Vector2.new(16,16)
		e.Rate,e.Lifetime,e.LightEmission=2,NumberRange.new(2,4),.8
		e.Parent=p
	end
    if low and family=="court" then return end
    if family=="forest" then
        local leaf=LEAF[id] or LEAF.grove
        for side=-1,1,2 do
            for i=1,12,(if low then 3 else 1) do
                local z=d*(i-6.5)/6
                local x=side*rng:NextNumber(math.min(w*.28,23),math.max(w*.36,w-14))
                -- (under this room's own roof, where it has one lower than the wood's)
                -- (broad boughs up against the roof: as balls they hung in the air on nothing)
                local y=math.max(24,h-3-rng:NextNumber(0,3))
                block("Needle veil",x,y,z,V(38,7,30),leaf[1]:Lerp(leaf[2],rng:NextNumber(0,.6)),leaf[4] or M.LeafyGrass,A(.05,i,.06))
                block("Needle veil",x-side*9,y-3.4,z+5,V(20,5,17),leaf[3],leaf[4] or M.LeafyGrass,A(-.06,i*1.7,.05))
                for j=1,3 do
                    local l=rng:NextNumber(6,19)
                    l=math.min(l,math.max(3,y-20))
                    local vine=block("Moss",x+j*4-8,y-l/2-3,z+(j%2)*5,V(.45,l,.34),leaf[5] or C(78,122,79),leaf[4] or M.Grass,A(.05,0,.08))
                    if i%3==1 and j==2 then drift(vine,C(236,242,134)) end
                end
            end
        end
        return
    end
    for side=-1,1,2 do
        if family=="court" then
            -- Recessed arcades above the door lintels. The voussoirs form a continuous arch.
            for bay=-2,2,2 do
                local z=d*.37*bay
                local rad=math.min(d*.155,(h-23)*.69)
                local y=h-rad-3
                local x=side*(w-1)
                block("Recess",x,y-1,z,V(1,rad+2,rad*2),dark,M.Slate)
                for k=0,8 do
                    local a=math.pi*(k+.5)/9
                    block("Arch",x-side*1.3,y+math.sin(a)*rad,z+math.cos(a)*rad,V(3,2.7,rad*.36),if k==4 then glow else stone,M.Marble,A(a-math.pi/2,0,0))
                end
                for k=-1,1,2 do
                    block("Pier",x-side*1.2,(y+19)/2,z+k*rad,V(3,y-18,2.7),stone,M.Marble)
                end
            end
        end
        if id=="hive" then
			-- Comb vaults hang above the Queen's flight lane, open toward the room.
			for bay=-2,2 do
				local x=side*w*.67
				local y=h-8-(bay%2)*3
				local z=bay*d*.32
				for j=1,6 do
					local angle=j*math.pi/3
					block("Wax",x,y+math.cos(angle)*5,z+math.sin(angle)*5,V(8,1,6),C(135,78,40),M.Sandstone,A(angle,0,0))
				end
				local cell=block("Honey",x+side*2,y,z,V(1,7,7),glow,M.Neon,A(.24*bay,0,0))
				cell.Transparency=.38
				if bay==0 then drift(cell,glow) end
			end
		elseif family=="cave" then
			-- A wandering fault line framed by tapering clusters of basalt.
			local phase=rng:NextNumber(0,6)
			for i=1,10,(if low then 2 else 1) do
				local z=(i-5.5)*d*.18
				local x=side*w*(.64+.16*math.sin(phase+i*.74))
				local len=math.min(h-22,rng:NextNumber(6,17))
				local wide=rng:NextNumber(5,10)
				block("Strata",x,h-1,z,V(wide*2,6,d*.27),stone,M.Rock,A(.12,.21*i,.18*side))
				for j=-1,1 do
					local tall=len*(if j==0 then 1 else .55)
					block("Tooth",x+j*wide*.42,h-tall/2,z,V(wide*.65,tall,wide),if j==0 then dark else stone,M.Basalt,A(math.pi,i+j,.11*j),true)
				end
				if i%3==1 then
					local vein=block("Geode",x,h-len*.73,z,V(.65,len*.68,.8),glow,M.Neon,A(.23,i,.14))
					if i==4 then drift(vein,glow) end
				end
			end
		elseif family=="court" then
			local silk=if id=="throne" then C(119,28,47) elseif id=="crypt" then C(53,42,81) else C(25,75,78)
			for bay=-1,1 do
				local z=d*.59*bay
				local x=side*(w-3)
				block("Corbel",x,22,z,V(6,6,7),stone)
				block("Capital",x,25,z,V(9,1,9),glow,M.Metal)
				block("Vault",side*w*.5,h-4,z,V(w+1,3,4),dark,M.Marble,A(0,0,-side*math.atan(7/w)))
				local drop=math.min(13,h-23)
				block("Standard",x-side*2,h-drop/2-2,z,V(.22,drop,6),silk,M.Fabric)
				block("Crest",x-side*2.2,h-2-drop*.52,z,V(.24,3,3),glow,M.Metal,A(math.pi/4,0,0))
				for edge=-1,1,2 do
					block("Braid",x-side*2.2,h-drop/2-2,z+edge*2.85,V(.25,drop,.15),glow,M.Metal)
				end
			end
			-- (the boss of the vault: a stone rose where its ribs meet, its lamp in the middle of it)
			for i=1,4 do
				local a=side*math.pi*(i-.5)/4
				block("Rose",math.cos(a)*8,h-3.4,math.sin(a)*8,V(4,3.4,6.6),stone,M.Marble,A(0,-a,0))
			end
			if side>0 then
				block("RoseHeart",0,h-3,0,V(9,2.6,9),dark,M.Marble,A(0,math.pi/4,0))
				drift(block("RoseLamp",0,h-4.8,0,V(3.4,1.2,3.4),glow,M.Neon,A(0,math.pi/4,0)),glow)
			end
		else
			for k=-2,2 do
				local z=k*d*.36
				local top=rng:NextNumber(36,69)
				local x=side*(w-2)
				block("Walkup",x,(top+21)/2,z,V(5,top-21,d*.33),dark,M.Concrete)
				block("Cornice",x,top,z,V(7,1,d*.35),stone,M.Metal)
				for floor=1,math.min(4,math.floor((top-21)/5)) do
					for j=-1,1 do
						if rng:NextNumber()>.32 then
							block("Window",x-side*2.6,20+floor*5,z+j*d*.094,V(.2,2.4,d*.052),if j==0 then glow else C(244,186,116),M.Neon)
						end
					end
				end
			end
			block("Skywalk",side*w/2,29,d*.32,V(w,1.3,6),stone,M.Metal)
			for j=-1,1,2 do block("Rail",side*w/2,31,d*.32+j*2.8,V(w,.24,.25),glow,M.Neon) end
		end
	end
end

local Art={}
-- (the pictures of the rooms draw the same detail: tools/blender/world_shots.luau)
Art.draw=draw
function Art.familyOf(id) return styles[id] end
function Art.hueOf(id) return hues[id] end
local current,folder,card
local seen=setmetatable({}, {__mode="k"})
function Art.clear()
	if card then card:Destroy() card=nil end
	if folder then folder:Destroy() end
	current,folder=nil,nil
end
function Art.step(model)
	local ch=game:GetService("Players").LocalPlayer.Character
	if not ch then Art.clear() return end
	local pos=ch:GetPivot().Position
	local id=model:GetAttribute("Theme")
	local family=styles[id]
	if model.Name=="SaltwindCaldera" then family="coast" end
	local found
	for _,room in model:GetChildren() do
		local c=room:GetAttribute("ArtCenter")
		local size=room:GetAttribute("ArtSize")
		if c and size then
			local p=pos-c
			if math.abs(p.X)<=size.X/2 and math.abs(p.Z)<=size.Z/2 and p.Y>=-5 and p.Y<=size.Y then
				found=room
				-- (a Gate of two places: this hall's own)
				local own=room:GetAttribute("Theme")
				if own then id=own family=styles[own] or family end
				break
			end
		end
	end
	if found and found:GetAttribute("Grove") then family="forest" end
    if found and found:GetAttribute("Hollow") then family="court" id="crypt" end
    if found and found:GetAttribute("Ride") then family=nil end -- (a hall that goes somewhere: its walls go by)
    if found==current then return end
	Art.clear()
	if not found or not family then return end
	current=found
	folder=Instance.new("Folder")
	folder.Name="ChamberArt"
	folder.Parent=workspace
	if family~="coast" then
        local owner=folder
        local low=workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.X<850
        pcall(function() low=low or require(script.Parent.Graphics).applied=="low" end)
        -- (the small things of a hall's scene, server/HunterLive/DungeonScenes: a weak device goes without)
        for _,p in found:GetDescendants() do
            if p:IsA("BasePart") and p:GetAttribute("Fine") then p.LocalTransparencyModifier=if low then 1 else 0 end
        end
        task.defer(function()
            if owner~=folder then return end
            local ok,err=pcall(function()
                require(script.Parent.ChamberWalls)(owner,found,family,id,hues[id] or model:GetAttribute("RoomTint") or C(99,212,230),low)
                if owner==folder then draw(owner,found,family,id,low) end
            end)
            if not ok and owner==folder then warn("[Chamber detail]",err) end
        end)
    end
	if not seen[found] then
		seen[found]=true
		if family=="coast" then
			-- A short establishing title. No camera takeover or input capture during the raid.
			local gui=game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
			if gui then
				card=Instance.new("ScreenGui")
				card.Name="SaltwindArrival"
				card.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
				card.ResetOnSpawn=true
				card.Parent=gui
				local title=Instance.new("TextLabel")
				title.AnchorPoint=Vector2.new(.5,.5)
				title.Position=UDim2.fromScale(.5,.29)
				title.Size=UDim2.fromScale(.65,.074)
				title.BackgroundTransparency=1
				title.TextColor3=C(255,235,192)
				title.TextStrokeTransparency=.32
				title.Font=Enum.Font.GothamBold
				title.TextScaled=true
				title.Text="S A L T W I N D   /   "..string.upper(found:GetAttribute("RoomName"))
				title.Parent=card
				local cap=Instance.new("UITextSizeConstraint")
				cap.MaxTextSize=22
				cap.Parent=title
				game:GetService("TweenService"):Create(title,TweenInfo.new(.8,Enum.EasingStyle.Quad,Enum.EasingDirection.Out,0,false,1.35),
					{TextTransparency=1,TextStrokeTransparency=1,Position=UDim2.fromScale(.5,.265)}):Play()
				game:GetService("Debris"):AddItem(card,2.3)
			end
		end
		local sound=if family=="court" or family=="coast" then "bell.ring" elseif family=="city" then "earth.crack" else "frost.shatter"
		require(script.Parent.WorldSfx).play(sound,pos+V(0,10,0),{volume=.24,pitch=.68})
	end
end
return Art
