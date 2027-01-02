-- Skyline and streetscape pieces use the existing rail-city facade pivots.
-- All details stay out of collisions, touch events, camera rays and run-course scoring.
local V,C,A,M=Vector3.new,Color3.fromRGB,CFrame.Angles,Enum.Material
local pi=math.pi
local metal,brass,ivory,glass,wood=C(32,46,62),C(191,133,61),C(234,216,185),C(62,107,130),C(119,74,55)
local function kit(parent,origin)
	local group=Instance.new("Model")
	group.Name="Architecture"
	local function block(name,x,y,z,w,h,d,col,mat,rot)
		local p=Instance.new("Part")
		p.Name,p.Anchored=name,true
		p.CanQuery,p.CanCollide,p.CanTouch=false,false,false
		p.CastShadow=h>3 and mat~=M.Neon
		p.Size=V(w,h,d)
		p.CFrame=CFrame.new(origin+V(x,y,z))*(rot or CFrame.identity)
		p.Color,p.Material=col,mat or M.Metal
		p.Parent=group
		return p
	end
	local function ring(name,x,y,z,r,n,width,col,mat,vertical)
		for j=1,n do
			local a=j*2*pi/n
			local p,q=r*math.sin(a),r*math.cos(a)
			local span=2*r*math.tan(pi/n)+.12
			if vertical then
				block(name,x+p,y+q,z,span,width,width,col,mat,A(0,0,-a))
			else
				block(name,x+p,y,z+q,span,width,width,col,mat,A(0,a,0))
			end
		end
	end
	group.Parent=parent
	return block,ring
end
local City={}
function City.rail(parent,origin,style,accent)
	local b,ring=kit(parent,origin)
	for _,s in {-1,1} do
		-- Turn the blank end walls facing the central crossing into district-specific elevations.
		for _,j in {-1,1} do
			local h=if style=="port" then 32 elseif style=="rail" then 46+(j*s+2)*12 else 76+(j*s+2)*21
			local x,z=s*74,j*34.7
			local trim=if style=="brick" or style=="dune" then brass elseif style=="garden" then wood else metal
			b("Spandrel",x,h*.5+4,z,50,h-10,.6,trim)
			for k=-2,2 do
				b("Bay",x+10*k,h*.5+5,z-j*.5,7.8,h-16,.65,glass,M.Glass)
			end
			for floor=1,math.floor((h-10)/18) do
				b("Shadow line",x,18*floor,z-j,54,1.3,1.8,trim)
			end
			if style=="garden" then
				for floor=1,4 do
					b("Garden ledge",x,18*floor,z-j*2,53,1.5,5,ivory,M.Concrete)
					b("Living screen",x,18*floor+2,z-j*3,45,3,3,C(63,132,88),M.Grass)
				end
			elseif style=="dune" then
				for k=-1,1 do
					for q=-1,1,2 do
						b("Lattice",x+k*15,h/2+5,z-j*2,1.3,h-14,1.1,brass,M.Metal,A(0,0,q*math.atan(15/(h-14))))
					end
				end
			elseif style=="brick" then
				for k=1,3 do
					b("Setback",x,h+5+k*8,j*62,60-k*10,10,49-k*8,metal,M.Brick)
					b("Limestone",x,h+10+k*8,j*62,61-k*10,1,50-k*8,ivory,M.Limestone)
				end
			elseif style=="ice" then
				for q=-1,1,2 do
					b("Gable",x,h+8,j*62,67,2,33,ivory,M.Snow,A(q*.47,0,0)).CFrame*=CFrame.new(0,0,q*15)
				end
			elseif style=="port" then
				for k=-2,2 do
					b("Shed",x+k*11,h+4,j*62,12,.8,53,if k%2==0 then accent else ivory,M.CorrodedMetal,A(0,0,.29))
				end
			elseif style=="rail" then
				for k=-1,1 do
					b("Lightbox",x+k*15,17,z-j*2,11,7,2,if k==0 then accent else ivory,M.Neon)
					b("Slat",x+k*15,17,z-j*3.1,1,8,.35,metal)
				end
			else
				for q=-1,1,2 do
					b("Diagonal brace",x,h*.5+4,z-j*2,2,h-5,2,accent,M.Metal,A(0,0,q*math.atan(44/h)))
				end
			end
		end
	end
	-- Replace the empty end of the avenue with an open, walkable public hall.
	local hall=({port="TIDE HALL",rail="NIGHT MARKET",brick="CENTRAL EXCHANGE",
		garden="ORCHID HOUSE",ice="NORTH LIGHTS",future="SKY GALLERY",dune="SUN COURT"})[style]
	local trim=if style=="brick" or style=="dune" then brass elseif style=="garden" or style=="rail" then wood else metal
	local cap=if style=="brick" then 28 elseif style=="future" then 24 else 17
	for s=-1,1,2 do
		for i=0,3 do
			local x,z=s*26,-156-i*10
			local post=b("Column",x,cap/2-.1,z,2,cap-.2,2,trim)
			post.CanCollide,post.CanQuery=true,true
			b("Foot",x,1,z,3,2,3,ivory,M.Marble)
			b("Capital",x,cap-1,z,4,2,4,accent)
			if style=="rail" or style=="garden" then
				b("Rafter",s*14,cap+3,z,32,1.6,9,trim,M.Wood,A(0,0,-s*.21))
			elseif style=="port" or style=="future" then
				b("Sail",s*14,cap+1+i,z,30,.7,8,if i%2==0 then accent else ivory,M.Metal,A(0,0,s*.17))
				b("Sail mast",x,cap+1.6+i*.5,z,1.1,3.4+i,1.1,trim)
			else
				b("Vault",s*14,cap+1,z,29,2,10,ivory,M.Limestone)
				b("Fret",s*25,cap-4,z,9,.65,.65,accent,M.Metal,A(0,0,s*.83))
			end
		end
		for j=1,3 do
			local z=35+j*27
			local x=s*147
			b("Gallery",x,8,z,6,.6,24,trim)
			for k=-1,1,2 do b("Gallery post",x,5.7,z+k*9.8,.6,4.4,.6,trim) end
			for k=-1,1 do
				b("Pennant",x+s*2.6,6.8,z+k*6.8,1,2,6.4,if k%2==0 then accent else ivory,M.Fabric)
			end
			b("Stand",x,1.8,z,4,3.6,21,wood,M.WoodPlanks).CanCollide=true
			for k=-1,1 do b("Produce",x,4,z+6.6*k,3,1.6,5.6,if k%2==0 then accent else brass,M.Fabric) end
		end
	end
	-- (before the first vault, hung from the columns: inside it its name was half covered)
	local fascia=b("Destination",0,cap,-150.6,48,4,.7,trim)
	for s=-1,1,2 do b("Destination arm",s*23.9,cap-1,-153,.6,.6,4.4,trim) end
	local face=Instance.new("SurfaceGui")
	face.Face=Enum.NormalId.Back
	face.CanvasSize=Vector2.new(960,80)
	face.LightInfluence=.12
	face.Parent=fascia
	local label=Instance.new("TextLabel")
	label.BackgroundTransparency=1
	label.TextColor3=ivory
	label.Text=hall
	label.Font=Enum.Font.GothamBold
	label.TextSize=52
	label.Size=UDim2.fromScale(1,1)
	label.Parent=face
	local lamp=b("Cove light",0,cap-2.1,-150.9,26,.22,1,accent,M.Neon)
	local light=Instance.new("PointLight")
	light.Range,light.Brightness,light.Color,light.Parent=32,1.3,accent,lamp
	for i=1,5 do
		b("Wayfinding",6,.06,-30*i,1.2,.08,7,accent,M.Neon)
	end
	if style=="port" then
		-- An observation wheel on the opposite quay, above the cable bridge.
		ring("Wheel",0,89,-290,53,24,2.4,ivory,M.Metal,true)
		for i=1,12 do
			local a=i*pi/6
			local x,y=math.sin(a),math.cos(a)
			b("Spoke",x*26,89+y*26,-290,.8,53,.8,metal,M.Metal,A(0,0,-a))
			b("Cabin",x*53,85+y*53,-290,8,7,8,accent,M.Metal)
			b("Window",x*53,86+y*53,-285.9,7,3,.3,glass,M.Glass)
		end
		b("Axle",0,89,-287,5,5,10,metal)
		for s=-1,1,2 do b("A frame",s*16,45,-285,4,99,4,ivory,M.Metal,A(0,0,s*.34)) end
	elseif style=="rail" then
		for j=-2,2 do
			local z=-104+j*28
			b("Festival cable",0,17,z,84.6,.26,.26,metal)
			for k=-3,3 do
				local x=k*10
				b("Akari",x,15.5,z,2.8,4,2.8,if (j+k)%2==0 then accent else C(255,195,118),M.Neon).Shape=Enum.PartType.Ball
				b("Foot",x,13.95,z,1.6,.5,1.6,wood)
			end
		end
	elseif style=="garden" then
		-- (its lowest tier stands on a hall of columns set in the garden)
		b("Hall",0,4,-222,50,14,50,ivory,M.Marble)
		b("Plinth",0,-.2,-222,72,4,72,metal,M.Slate)
		for j=0,6 do
			local span=64-j*7
			b("Tier",0,18+j*18,-222,span,18,span,glass,M.Glass)
			b("Eave",0,27+j*18,-222,span+5,2,span+5,accent,M.Metal)
		end
		b("Spire",0,153,-222,1.7,48,1.7,ivory)
	elseif style=="brick" then
		-- (the tower's base: a stone block from the ground, its doors toward the avenue)
		b("Base",0,15,-239,82,38,82,ivory:Lerp(metal,.18),M.Limestone)
		b("Base course",0,33,-239,86,3,86,brass,M.Metal)
		for k=-2,2 do b("Portal",k*14,8,-197.6,8,18,1.6,metal,M.Metal) end
		for j=0,6 do
			local w=76-j*9
			b("Crown",0,46+j*26,-239,w,28,w,ivory,M.Limestone)
			for k=-1,1 do
				b("Rib",k*w*.29,46+j*26,-239+w*.5,3,27.6,1,brass,M.Metal)
			end
		end
		b("Needle",0,246,-239,2,75,2,accent,M.Metal)
	elseif style=="ice" then
		for j=-8,8 do
			local h=78-7*math.abs(j)
			b("Organ",j*6,h/2-2,-218,5.6,h+4,20,ivory,M.Concrete)
		end
		b("Belfry",0,82,-218,12,23,19,metal)
		b("Spire",0,108,-218,1.4,31,1.4,ivory)
	elseif style=="future" then
		for j=-1,1 do
			b("Atrium",j*57,50.5,-226,36,107,36,glass,M.Glass,A(0,0,j*.083))
			for k=1,7 do b("Deck",j*57-j*.083*(13*k-52),13*k,-226,38,.85,38,ivory) end
		end
		b("Sky garden",0,106,-226,195,6,49,metal)
		b("Rooftop",0,110,-226,186,3,42,C(46,111,76),M.Grass)
	elseif style=="dune" then
		for j=0,7 do
			local w=104-11*j
			b("Copper sail",j*4,17+33*j-(if j==0 then 1.5 else 0),-253,w,if j==0 then 37 else 34,w*.67,if j%2==0 then glass else metal,M.Glass)
			b("Golden edge",j*4-w*.5,17+33*j,-253+w*.335,1,34,1,accent,M.Metal)
		end
		b("Finial",28,300,-253,1.3,78,1.3,brass)
	end
end

-- A pedestrian second street runs behind the towers. Leave a cross street at z=0.
function City.quarter(parent,origin,style,accent)
 local b=kit(parent,origin)
 local function solid(...)
    local p=b(...)
    p.CanCollide,p.CanQuery=true,true
    return p
 end
 local green=C(62,125,89)
 local slate=C(51,65,80)
 for _,s in {-1,1} do
    local x=s*145
    -- The old slab between the two neighbourhoods becomes a walkable terrace.
    -- Both approaches leave the east-west road and the promenade open.
    local z=s*19
    local trim=if style=="brick" or style=="dune" then brass elseif style=="rail" or style=="port" then wood else metal
    for k=1,14 do
        local h=.52+k*.72
        solid("Terrace step",s*(79+2*k),h/2,z,2,h,10,if k%4==0 then trim else ivory,M.Pavement)
        if k%4==0 then
            for e=-1,1,2 do
                b("Guide lamp",s*(79+2*k),h+1,z+e*5,.55,2,.55,trim)
                b("Opal",s*(79+2*k),h+2,z+e*5,.65,.6,.65,accent,M.Neon)
            end
        end
    end
    -- A station clock on the east pavilion points to the ferry bell.
    if s==1 then
        local _,ring=kit(parent,origin)
        b("Clock stem",120,26,z,1.45,14,1.45,trim)
        b("Clock face",120,33,z,.5,11.6,11.6,metal,M.SmoothPlastic,A(0,pi/2,0)).Shape=Enum.PartType.Cylinder
        ring("Tide clock",120,33,z,6,16,.78,brass,M.Metal,true)
        for i=1,12 do
            local a=pi*i/6
            b("Hour",120+4.9*math.sin(a),33+4.9*math.cos(a),z,.42,1,.7,if i%3==0 then accent else ivory,M.Neon,A(0,0,-a))
        end
        b("Minute",120,35,z,.36,4,1,accent,M.Neon)
        b("Hour hand",121.4,33,z,3,.52,1,ivory,M.Metal)
        b("Hub",120,33,z,1.45,1.45,1.45,brass,M.Metal).Shape=Enum.PartType.Ball
    end
    solid("Overlook",s*120,10.05,z,24,1.1,17,trim,M.Metal)
    for e=-1,1,2 do
        solid("Balustrade",s*120,12.1,z+e*8.1,24,3,.34,glass,M.Glass).Transparency=.44
        for j=-1,1,2 do
            solid("Pavilion pier",s*(120+j*10),10.3,z+e*7,1,20,1,trim)
        end
    end
    solid("End rail",s*131,12,z,.4,3,16,glass,M.Glass).Transparency=.4
    if style=="port" or style=="dune" then
        for j=-1,1,2 do b("Canvas wing",s*120,21,z+j*5,26,.3,11,if j<0 then accent else ivory,M.Fabric,A(.24*j,0,0)) end
    elseif style=="rail" or style=="ice" then
        for j=-1,1,2 do b("Ridge",s*120,22,z+j*5,27,1,12,if style=="ice" then ivory else metal,M.Slate,A(.49*j,0,0)) end
        b("Ridge tile",s*120,24.6,z,28,1,1,accent)
    else
        for e=-1,1,2 do b("Purlin",s*120,20.1,z+e*7,27,.6,.7,trim) end
        for j=-3,3 do b("Pergola",s*(120+j*4),20.5,z,2.8,.6,19,if j%2==0 then trim else accent,M.Metal) end
    end
    b("Lens stand",s*120,11.6,z,1.3,2.2,1.3,trim)
    local marker=b("City lens",s*120,14,z,1.7,2.7,1.7,accent,M.Neon,A(0,.6,.68))
    for j=0,7 do
        local a=j*math.pi/4
        b("Compass",s*120+3*math.sin(a),10.66,z+3*math.cos(a),1.9,.09,.25,accent,M.Neon,A(0,a,0))
    end
    local deck=if style=="port" then wood elseif style=="dune" then ivory else slate
    solid("Promenade",x,.37,0,26,.48,341.6,deck,if style=="port" then M.WoodPlanks else M.Pavement)
    for _,k in {-1,1} do
        b("Inlay",x+k*10,.625,0,.27,.03,339,accent,M.Metal)
    end
    for i=-3,3 do
        if i==0 then continue end
        local z=i*46
        local q=(i*s+3)%4
        local out=s*177
        local inner=s*120
        local h=20+q*8
        if style=="port" then
            solid("Boathouse",inner,6,z,21,12,32,if q%2==0 then glass else ivory,M.WoodPlanks)
            for _,k in {-1,1} do b("Gable",inner+k*6,14,z,14,.8,35,metal,M.Metal,A(0,0,-k*.37)) end
            b("Tidal basin",out,.58,z,37,.1,46,C(40,127,150),M.Glass)
            solid("Pier",out,.6,z,36,.6,7,wood,M.WoodPlanks)
            b("Skiff",out,1.5,z+10,15,2,6,ivory,M.Wood).Shape=Enum.PartType.Ball
            b("Cabin",out,3,z+10,6,3,4,glass,M.Glass)
            b("Mast",out,7,z+10,.4,12,.4,wood)
        elseif style=="rail" then
            solid("Tea house",inner,7,z,22,14,36,wood,M.Wood)
            b("Shoji",inner+s*11.1,6,z,.3,10,30,ivory,M.Wood)
            for j=-2,2 do b("Lattice",inner+s*11.4,6,z+j*6,.4,11,.35,metal) end
            for j=1,2 do b("Eave",inner,8*j,z,28,1.2,40,metal,M.Slate) end
            solid("Inn",out,h/2,z,32,h,39,slate,M.Brick)
            for k=-1,1,2 do
                b("Gatepost",x+k*9,6,z,1,12,1,C(160,48,45),M.Wood)
                b("Lantern",x+k*6,10.7,z,2,3,2,accent,M.Neon).Shape=Enum.PartType.Ball
            end
            b("Lintel",x,12,z,25,.85,2,metal)
        elseif style=="garden" or style=="future" then
            local future=style=="future"
            local height=if future then 78+q*22 else 27+q*5
            solid("Atrium",out,height/2,z,30,height,32,if future then glass else ivory,if future then M.Glass else M.Marble)
            for j=1,4 do
                local y=j*height/4
                b("Sky garden",out-s*2,y,z,36,2,36,green,M.Grass)
                b("Lip",out-s*2,y-1.3,z,36,.6,36,if future then accent else wood,M.Metal)
            end
            solid("Garden bed",inner,1,z,21,2,31,green,M.Grass)
            b("Trunk",inner,8,z,2,15,2,wood,M.Wood)
            for k=-1,1 do
                b("Petal",inner+6*k,15-k*k*2,z+k*6,15,8,17,if future then green else accent,M.LeafyGrass,A(.2,k,.1)).Shape=Enum.PartType.Ball
            end
            if future then b("Sunshade",x,24,z,36,.8,19,glass,M.Glass,A(.19,0,0)).Transparency=.32 end
        elseif style=="dune" then
            solid("Souk",inner,8,z,21,16,38,ivory,M.Sandstone)
            solid("Court",out,h/2,z,30,h,38,C(185,128,75),M.Sandstone)
            b("Dome",out,h,z,26,21,26,brass,M.Metal).Shape=Enum.PartType.Ball
            for k=-1,1,2 do
                b("Shade",x+k*8,15,z,18,.35,33,if q%2==1 then ivory else accent,M.Fabric,A(0,0,k*.23))
                solid("Colonnade",x+k*11,8,z,2,16,2,ivory,M.Marble)
            end
            b("Hanging lamp",x,11,z,2,4,2,accent,M.Neon)
        elseif style=="ice" then
            solid("Lodge",inner,6,z,22,12,30,if q%2==0 then glass else C(155,61,56),M.WoodPlanks)
            for k=-1,1,2 do
                b("Snowcap",inner+k*6,17,z,18,1.2,33,ivory,M.Snow,A(0,0,-k*.77))
                b("Hearth",inner+s*11.1,6,z+k*7,.3,5,6,C(255,183,95),M.Neon)
            end
            for j=-1,1 do
                local y=h+10*math.cos(i+j)
                solid("Basalt coast",out,y/2,z+j*12,23,y,13,slate,M.Basalt,A(0,j*.2,0))
                b("Glacier",out,y,z+j*12,23.4,2,13.4,ivory,M.Snow,A(0,j*.2,0))
            end
        else
            for _,t in {inner,out} do
                local tall=if t==out then h*2 else h
                local w=if t==out then 30 else 21
                local face=t+(if t==out then -s else s)*(w/2+.18)
                solid("Brownstone",t,tall/2,z,w,tall,38,C(135+q*9,66,56),M.Brick)
                b("Parapet",t,tall,z,w+2,2,40,ivory,M.Concrete)
                for j=-1,1 do
                    b("Sash",face,tall/2+1,z+j*10,.32,tall-7,6,glass,M.Glass)
                end
                for j=1,math.floor(tall/14) do b("Sill",face,j*13,z,.8,1,34,metal) end
            end
        end
    end
 end
end

function City.seoul(parent,marks)
    if marks.pond then
        local b=kit(parent,marks.pond)
        for i=-9,9 do
            local h=.5+3.6*math.cos(i*pi/18)
            local plank=b("Moon bridge",i*4,h,0,4.1,.68,10,wood,M.WoodPlanks,A(0,0,-.156*math.sin(i*pi/18)))
            plank.CanCollide,plank.CanQuery=true,true
            for _,k in {-1,1} do
                b("Handrail",i*4,h+3,k*4.8,4.2,.35,.35,brass,M.Metal,A(0,0,-.156*math.sin(i*pi/18)))
                if i%2==0 then b("Post",i*4,h+1.6,k*4.8,.5,3.5,.5,wood) end
            end
        end
        for i=1,20 do
            local a=i*pi/10
            if math.abs(math.sin(a))>.3 then
                local x,z=27*math.cos(a),27*math.sin(a)
                b("Lotus leaf",x,.22,z,4,.16,3,C(52,127,91),M.Grass,A(0,a,0)).Shape=Enum.PartType.Ball
                b("Bloom",x,.54,z,1.3,.8,1.3,C(244,174,189),M.SmoothPlastic).Shape=Enum.PartType.Ball
            end
        end
    end
		if marks.plaza then
		local b,ring=kit(parent,marks.plaza)
		local aqua=C(122,225,237)
		ring("Pool inlay",0,2.05,0,16.5,28,.45,aqua,M.Neon,false)
		for i=0,7 do
			local a=i*pi/4
			local x,z=math.cos(a),math.sin(a)
			local nozzle=b("Jet",x*12,2.3,z*12,.7,.6,.7,brass)
			local jet=Instance.new("ParticleEmitter")
			jet.Texture="rbxasset://textures/particles/sparkles_main.dds"
			jet.Size=NumberSequence.new(.43,.18)
			jet.Color=ColorSequence.new(aqua,ivory)
			jet.Transparency=NumberSequence.new(.12,.86)
			jet.Rate=9
			jet.Speed=NumberRange.new(18,20)
			jet.Acceleration=V(-16*x,-34,-16*z)
			jet.Lifetime=NumberRange.new(1.06,1.14)
			jet.LightEmission=.37
			jet.Parent=nozzle
		end
		for j=1,3 do
			b("Fountain bowl",0,1.9+j*2,0,.5,18.4-4*j,18.4-4*j,ivory,M.Marble,A(0,0,pi/2)).Shape=Enum.PartType.Cylinder
			ring("Fountain crown",0,2+j*2,0,9-2*j,16,.48,if j==3 then aqua else brass,M.Metal,false)
		end
		b("Central column",0,5,0,2,8.6,2,ivory,M.Marble)
		b("GreatCrystal",0,12.4,0,2.8,6.6,2.8,aqua,M.Neon) -- (a cut stone over the water, its point in the column: client/WorldGlow)
	end
	if marks.hq then
		local b=kit(parent,marks.hq)
		for s=-1,1,2 do
			for j=1,4 do
				local h=55+11*j
				b("Crown fin",s*(21+5*j),125-h/2,0,3,h,43,metal,M.Metal)
				b("Fin light",s*(21+5*j),125-h/2,-22,.5,h,1,C(93,191,253),M.Neon)
			end
		end
		for j=1,3 do
			b("Upper gallery",0,94+j*8,0,57-9*j,8,44-6*j,glass,M.Glass)
			b("Roof edge",0,98+j*8,0,59-9*j,.7,46-6*j,ivory)
		end
	end
	if marks.market_gate then
		local b=kit(parent,marks.market_gate)
		for j=-1,1 do
			local x=j*13
			if j~=0 then b("Tie",x/2,22,j*17,13,.36,.36,metal) b("Tie",x/2,22,-j*17,13,.36,.36,metal) end
			b("Lintel",x,22,0,.36,.36,52,metal)
			for k=-3,3 do
				b("Paper lantern",x,20.55,k*7,2.6,4,2.6,if (j+k)%2==0 then C(244,106,65) else C(249,194,104),M.Neon).Shape=Enum.PartType.Ball
			end
		end
	end
	if marks.tv_tower_top then
		local b,ring=kit(parent,marks.tv_tower_top)
		ring("Signal",0,-38.65,0,18.6,16,.8,C(128,223,246),M.Neon,false)
		ring("Observation",0,-40,0,19,16,2,ivory,M.Metal,false)
		for j=1,8 do
			local a=j*pi/4
			b("Strut",9*math.sin(a),-40,9*math.cos(a),1.2,1.4,18,metal,M.Metal,A(0,a,0))
		end
	end
end
return City
