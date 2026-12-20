-- Jeju. The surface and the trail use the same height samples, so props stay on
-- their slopes. It is local to this destination and never modifies Workspace.Terrain.
local V, A, C, M = Vector3.new, CFrame.Angles, Color3.fromRGB, Enum.Material
local pi = math.pi
local Jeju = {}
local grid = 64
local basalt, slate, sand = C(46,51,59), C(76,84,86), C(205,183,146)
local leaf, pine, gold = C(93,132,78), C(34,83,70), C(255,185,75)
local sea, jade, white = C(29,93,119), C(77,214,188), C(236,227,204)
local timber, tile = C(112,73,53), C(42,65,84)
local function distance(x,z)
	return math.sqrt(x*x+z*z)
end
local function sample(x,z)
	local a=math.atan2(z,x)
	local edge=560+37*math.cos(3*a)+25*math.sin(5*a)-distance(x*.91,z)
	local r=distance(x,z+128)
	local h=math.min(7,edge*.32)
	local cone=math.max(0,158-math.abs(r-90)*.46)
	if r<90 then cone=140+r*.20 end
	local peak=math.max(0,68-distance(x-448,z+64)*.49)
	return math.max(-8,h+math.max(cone,peak))
end

-- Grid diagonal runs from (i+1,j) to (i,j+1).
function Jeju.height(x,z)
	local i,j=math.floor(x/grid)*grid,math.floor(z/grid)*grid
	local u,v=(x-i)/grid,(z-j)/grid
	local a,b,c,d=sample(i,j),sample(i+grid,j),sample(i,j+grid),sample(i+grid,j+grid)
	if u+v<=1 then return a+(b-a)*u+(c-a)*v end
	return d+(c-d)*(1-u)+(b-d)*(1-v)
end

function Jeju.build(origin,sign)
	local root=Instance.new("Model")
	root.Name="Jeju"
	local function group(name)
		local m=Instance.new("Model")
		m.Name,m.Parent=name,root
		return m
	end
	local into=group("Hallasan")
	local function piece(name,pos,size,color,material,solid,rot,kind)
		local p=Instance.new(kind or "Part")
		p.Name,p.Anchored=name,true
		p.Size=size
		p.CFrame=CFrame.new(origin+pos)*(rot or CFrame.identity)
		p.Color,p.Material=color,material
		p.CanCollide=solid==true
		p.CanTouch,p.CanQuery=false,solid==true
		p.CastShadow=material~=M.Neon and size.Y>1.3
		p.Parent=into
		return p
	end
	local function disc(n,p,w,h,c,m,solid)
		local b=piece(n,p,V(h,w,w),c,m,solid,A(0,0,pi/2))
		b.Shape=Enum.PartType.Cylinder
		return b
	end
	local function point(x,z) return V(x,Jeju.height(x,z),z) end
	local function triangle(a,b,c,col,mat)
		local ab,ac,bc=b-a,c-a,c-b
		if ab.Magnitude>ac.Magnitude and ab.Magnitude>bc.Magnitude then
			a,c=c,a
		elseif ac.Magnitude>bc.Magnitude then
			a,b=b,a
		end
		ab,ac,bc=b-a,c-a,c-b
		local right=ac:Cross(ab).Unit
		local back=bc.Unit
		local up=back:Cross(right).Unit
		local height=math.abs(ab:Dot(up))
		local function half(v,r,z)
			local part=piece("Slope",(a+v)*.5,V(.42,height,math.abs((v-a):Dot(z))),col,mat,true,
				CFrame.fromMatrix(Vector3.zero,r,up,z),"WedgePart")
			part.CastShadow=false
		end
		half(b,right,back)
		half(c,-right,-back)
	end
	for i=-10,9 do
		for j=-10,9 do
			local x,z=i*grid,j*grid
			local a,b=point(x,z),point(x+grid,z)
			local c,d=point(x,z+grid),point(x+grid,z+grid)
			local top=math.max(a.Y,b.Y,c.Y,d.Y)
			if top<=-6 then continue end
			local h=(a.Y+b.Y+c.Y+d.Y)/4
			local col,mat=leaf,M.Grass
			if h<5 then col,mat=sand,M.Sand
			elseif h>122 then col,mat=slate,M.Basalt
			elseif h>86 then col,mat=C(85,106,82),M.Ground
			elseif x>=384 and z<0 then col,mat=basalt,M.Rock end
			col=col:Lerp(slate,((i*37+j*13)%7)*.023)
			if a.Y==b.Y and a.Y==c.Y and a.Y==d.Y then
				piece("Meadow",a+V(32,-.8,32),V(64,2,64),col,mat,true)
			else
				triangle(a,b,c,col,mat)
				triangle(d,c,b,col,mat)
			end
		end
	end
	-- Tide shelf under the whole island catches swimmers and covers the terrain boundary.
	piece("Shallows",V(0,-4,0),V(1410,4,1410),sea,M.Sand,true)
	piece("Water",V(0,-1.15,0),V(1960,.3,1960),sea,M.Glass).Transparency=.18
	for _,s in {-1,1} do
		piece("Current",V(s*690,115,0),V(3,260,1382),sea,M.SmoothPlastic,true).Transparency=1
		piece("Current",V(0,115,s*690),V(1382,260,3),sea,M.SmoothPlastic,true).Transparency=1
	end
	into=group("Crater lake")
	disc("Crater pool",V(0,155,-128),118,1,C(52,142,154),M.Glass,true)
	for j=1,26 do
		local a=j*2*pi/26
		local at=point(math.cos(a)*104,math.sin(a)*104-128)
		if math.abs(at.X)>23 then
			local h=6+(j*13)%19
			piece("Rim basalt",at+V(0,h/2-5,0),V(15,h+10,25),slate:Lerp(basalt,j%4/4),M.Basalt,true,A(.08,-a,.2))
		end
	end
	for j=1,3 do
		local vent=disc("Steam vent",point(-58-j*6,-152+j*18)+V(0,1,0),5,.5,jade,M.Neon)
		local e=Instance.new("ParticleEmitter")
		e.Texture="rbxasset://textures/particles/smoke_main.dds"
		e.Color=ColorSequence.new(white)
		e.Transparency=NumberSequence.new(.69,1)
		e.Size=NumberSequence.new(2,12)
		e.Speed,e.Lifetime,e.Rate=NumberRange.new(4,7),NumberRange.new(1.8,3),3
		e.Acceleration=V(2,2,0)
		e.Parent=vent
	end

	into=group("Blackstone ferry")
	local function board(at,caption)
		piece("Post",at+V(0,4,0),V(.65,8,.65),timber,M.Wood,true)
		local face=piece("Waymark",at+V(0,7,0),V(16,3,1),tile,M.Wood)
		piece("Cap",at+V(0,8.65,0),V(17,.35,1.35),gold,M.Metal)
		sign(face,Enum.NormalId.Back,caption,white,tile,Vector2.new(580,106))
        sign(face,Enum.NormalId.Front,"FERRY  ↑",white,tile,Vector2.new(580,106))
	end
	local function roof(at,w,d,c)
		for _,s in {-1,1} do
			piece("Tiled pitch",at+V(0,0,s*d/4),V(w,1.4,d*.54),c,M.Slate,true,A(s*.31,0,0))
			piece("Fascia",at+V(0,-d*.077,s*d/2),V(w+.45,.66,.85),timber,M.Wood)
		end
		piece("Ridge",at+V(0,d*.078,0),V(w+1,1.4,1.5),tile,M.Slate)
	end
	local dock=point(0,448)
	piece("Wharf",dock+V(0,-1.1,84),V(26,3,175),timber,M.WoodPlanks,true)
	for _,s in {-1,1} do
		for i=0,9 do
			if s==-1 and i==8 then continue end -- bridge entrance
			piece("Pile",dock+V(12*s,-3,i*18),V(1.5,13,1.5),basalt,M.Wood,true)
		end
		for _,z in {-6,6} do
			piece("Ferry gate",dock+V(10*s,6,z),V(1.6,12,1.6),tile,M.Metal,true)
		end
	end
	roof(dock+V(0,13,0),28,20,tile)
	local platform=piece("Ferry",dock+V(0,9,3),V(18,3,.6),tile,M.Metal)
	sign(platform,Enum.NormalId.Front,"JEJU   /   FERRY",white,tile,Vector2.new(580,96))
	local host=piece("Station",dock+V(0,3.8,0),V(.5,.5,.5),white,M.Metal)
	host.Transparency=1
	board(point(-14,407),"↑  CRATER LAKE")
	board(point(15,382),"ORCHARD  →")
	board(point(-16,340),"←  LAVA TUBE")
	for _,s in {-1,1} do
		for k=0,3 do
			local at=point(s*(51+k*43),403-(k%2)*37)
			piece("Volcanic wall",at+V(0,5,0),V(34,11,26),if k%2==0 then white else sand,M.Plaster,true)
			roof(at+V(0,12,0),39,31,if k%2==0 then tile else C(149,70,43))
			for j=-1,1 do
				piece("Recess",at+V(j*10,5.3,13.2),V(7,6,.45),timber,M.Wood)
				piece("Paper window",at+V(j*10,5.3,13.5),V(6,5,.25),if j==0 then tile else C(255,204,120),if j==0 then M.Wood else M.Neon)
				piece("Mullion",at+V(j*10,5.3,13.7),V(.35,5,.2),timber,M.Wood)
			end
			piece("Awning",at+V(0,9,15),V(30,.4,5),if k%2==0 then jade else gold,M.Fabric,false,A(.23,0,0))
		end
	end
	-- A named summit trail. The centre line remains free for running.
	for i=0,19 do
		local at=point(9*(-1)^i,313-i*17)
		piece("Trail marker",at+V(0,1.9,0),V(1.16,4.6,1.16),basalt,M.Basalt,true)
		piece("Trail blaze",at+V(0,4.25,0),V(1.22,.44,1.22),gold,M.Neon)
	end

	into=group("Citrus groves")
	for i=0,4 do
		for j=0,3 do
			local at=point(188+28*i,211+31*j+(i%2)*7)
			piece("Trunk",at+V(0,4,0),V(2,10,2),timber,M.Wood,true)
			local tree=piece("Mandarin",at+V(0,10,0),V(18,13,16),pine:Lerp(leaf,((i+j)%3)*.29),M.Grass)
			tree.Shape=Enum.PartType.Ball
			for k=1,4 do
				local a=k*pi/2+i+j
				local fruit=piece("Fruit",at+V(7.7*math.sin(a),7+k%3,7.2*math.cos(a)),V(1.7,1.7,1.7),C(249,139,32),M.SmoothPlastic)
				fruit.Shape=Enum.PartType.Ball
			end
		end
	end
	for i=1,10 do
		local at=point(171+15*i,339)
		piece("Dry stone",at+V(0,1.5,0),V(15,4,4),slate,M.Basalt,true,A(0,.07*(-1)^i,0))
	end
	-- A walk-through, double-ended lava tube. The flanks double as climbable ridges.
	into=group("Lava tube")
	local function caveX(z) return -376+16*math.sin(z/65) end
	for j=0,14 do
		local z=234-25*j
		local x=caveX(z)
		local at=point(x,z)
		local crown=28+5*math.sin(j*.83)
		for _,s in {-1,1} do
			local side=at+V(s*30,0,0)
			piece("Welded basalt",side+V(0,10,0),V(19,46,34),if j%2==0 then basalt else slate,M.Rock,true,A(0,.15*s*math.cos(j),.13*s))
			piece("Overhang",at+V(s*22,crown-4,0),V(22,16,34),basalt,M.Basalt,true,A(.08,0,-s*.54))
			local strip=piece("Calcite",at+V(s*15,crown-8,0),V(2,3+j%3,9),if j%4==0 then jade else sand,if j%4==0 then M.Neon else M.Limestone,false,A(.12,.06,-s*.28))
			if j%4==0 and s==1 then
				local l=Instance.new("PointLight")
				l.Color,l.Range,l.Brightness,l.Parent=jade,39,1.65,strip
			end
		end
		if j~=5 and j~=10 then
			piece("Vault",at+V(0,crown+4,0),V(49,12,32),slate,M.Rock,true,A(.09,0,.1*math.sin(j)))
			piece("Moss",at+V(0,crown+9,0),V(48,4,31),pine,M.Grass,false,A(.09,0,.1*math.sin(j)))
		end
	end
	board(point(-391,262),"LAVA TUBE")
	-- An east-coast lookout and the basalt coast beyond it.
	into=group("East headland")
	local summit=point(448,-64)
	disc("Lookout",summit+V(0,-2,0),37,5,timber,M.WoodPlanks,true)
	-- Join the pavilion deck to the slope below it.
	piece("Lookout approach",summit+V(0,-13.6,35),V(10,1,47),timber,M.WoodPlanks,true,A(.618,0,0))
	for j=0,7 do
		if j==0 then continue end
		local a=j*pi/4
		local at=summit+V(math.sin(a)*13,0,math.cos(a)*13)
		piece("Pavilion",at+V(0,6,0),V(1.1,13,1.1),timber,M.Wood,true)
	end
	roof(summit+V(0,14,0),34,33,tile)
	for j=-7,7 do
		for row=0,2 do
			local x=551+row*14+12*math.cos(j*.45)
			local h=14+(2-row)*12+8*math.sin(j*1.6)+j%3*3
			piece("Columnar basalt",V(x,h/2-5,j*15-56),V(15,h+10,16),if row==1 then slate else basalt,M.Basalt,true,A(0,j*.22,0))
		end
	end
	for i=0,8 do
		local a=pi*.62+i*.25
		local at=V(math.cos(a)*646,-3,math.sin(a)*610)
		local width=33+i%3*16
		disc("Reef",at,width,14,slate,M.Rock,true)
		disc("Foam",at+V(0,2.4,0),width+5,.3,white,M.SmoothPlastic)
	end
	into=group("Windbreak")
	local random=Random.new(1549)
	for i=1,85 do
		local x,z=random:NextNumber(-470,470),random:NextNumber(-460,349)
		local at=point(x,z)
		if math.abs(x)<34 or at.Y<5 or at.Y>111 or math.abs(x+376)<56 or (x>143 and z>172) or (x>370 and z<100) then continue end
		local h=random:NextNumber(13,28)
		local lean=random:NextNumber(-.16,.16)
		piece("Pine",at+V(0,h*.36,0),V(1.8,h,1.8),timber,M.Wood,false,A(0,0,lean))
		for j=1,3 do
			local w=h*(1.12-.23*j)
			piece("Needles",at+V(-h*.33*lean,h*(.36+j*.18),0),V(w,h*.34,w),if j==1 then pine else pine:Lerp(leaf,.15*j),M.Grass,false,A(0,i+j*.64,lean)).Shape=Enum.PartType.Ball
		end
	end
	into=group("Jade falls")
    local falls=point(-168,-480)
    for i=-6,6 do
        local h=33+8*math.cos(i*.87)+4*math.sin(i*9)
        local p=falls+V(i*6.5,-3,25+math.cos(i)*2)
        piece("Basalt organ",p+V(0,h/2,0),V(8,h,17),if i%2==0 then basalt else slate,M.Basalt,true,A(0,i*.09,0))
        piece("Fern shelf",p+V(0,h,0),V(8,1.2,17),pine,M.Grass,false,A(0,i*.09,0))
    end
    disc("Spring",falls+V(0,.32,5),37,.44,jade,M.Glass,false)
    for i=-4,4 do
        local h=37-1.4*math.abs(i)
        local p=falls+V(i*2.55,0,11+i%2)
        piece("Cascade",p+V(0,h/2,0),V(2.72,h,2.6),jade:Lerp(white,.21+(i%3)*.16),M.Glass,false,A(.18,0,0)).Transparency=.27
        piece("Lip",p+V(0,h-.25,6),V(2.7,1.4,7),jade,M.Glass,false)
        piece("Foam",p+V(0,.8, -4),V(5,2+i%3,6),white,M.SmoothPlastic,false).Shape=Enum.PartType.Ball
    end
    -- A bridge from the existing wharf. The tops match the wharf's .4 offset.
    into=group("Bell Reef")
    local bell=dock+V(-143,.4,144)
    piece("Breakwater",dock+V(-58,-.42,144),V(118,1.64,13),timber,M.WoodPlanks,true)
    for j=1,9 do
        local at=dock+V(-12*j,.4,144)
        piece("Deck seam",at,V(.32,.08,13),tile,M.Metal)
        for s=-1,1,2 do
            local pile=at+V(0,0,s*6.25)
            piece("Mooring",pile+V(0,-4,0),V(.9,14,.9),timber,M.Wood,true)
            piece("Cable",pile+V(0,2,0),V(12,.32,.32),sand,M.Fabric,true)
            if j%2==0 then disc("Amber",pile+V(0,3,0),1.2,.74,gold,M.Neon) end
        end
    end
    disc("Sea wall",bell-V(0,8,0),79,15,basalt,M.Basalt,true)
    disc("Bell court",bell-V(0,.5,0),77,1,sand,M.Pavement,true)
    for j=1,22 do
        local a=2*pi*j/22
        local r=V(math.cos(a),0,math.sin(a))
        if j>1 and j<21 then
            local h=6+(j*7)%10
            disc("Sea stack",bell+r*42+V(0,-10,0),12+j%4,h,slate,M.Rock,true)
            disc("Surf",bell+r*46+V(0,-7.6,0),14+j%4,.2,white,M.SmoothPlastic)
        end
        piece("Compass",bell+r*15,V(if j%2==0 then 5 else 2,.1,1),tile,M.Slate,false,A(0,-a,0))
    end
    local tower=bell+V(-21,0,0)
    for j=0,5 do
        disc("Lighthouse",tower+V(0,5+10*j,0),26-j*2,10,if j%2==0 then white else C(176,61,45),M.Brick,true)
        disc("Iron band",tower+V(0,10+10*j,0),26.4-j*2,.55,tile,M.Metal)
    end
    disc("Gallery",tower+V(0,61,0),24,2,tile,M.Metal,true)
    disc("Fresnel",tower+V(0,67,0),10,10,gold,M.Neon)
    for j=1,10 do
        local a=j*pi/5
        local r=V(math.cos(a),0,math.sin(a))
        piece("Frame",tower+r*7+V(0,67,0),V(.55,11,.55),tile,M.Metal)
        for k=0,2 do
            local p=tower+r*(13-k*2)+V(0,6+20*k,0)
            piece("Port",p,V(.42,4,1.8),if j%3==0 then gold else tile,M.Glass,false,A(0,-a,0))
        end
    end
    for j=0,4 do disc("Copper roof",tower+V(0,73+2*j,0),22-j*4,2,jade:Lerp(tile,.55),M.Metal) end
    for s=-1,1,2 do
        piece("Bell post",bell+V(0,8,s*6),V(1,16,1),timber,M.Wood,true)
        piece("Pull",bell+V(1,8,s*3),V(.4,11,.4),if s==1 then gold else jade,M.Fabric)
    end
    piece("Bell beam",bell+V(0,15,0),V(2,2,17),timber,M.Wood)
    for j=0,5 do disc("Bronze bell",bell+V(0,13.5-j,0),3+.15*j*j,1.1,gold,M.Metal) end
    disc("Clapper",bell+V(0,7.5,0),1.7,1.7,tile,M.Metal)
    local city={id="Jeju",name="Jeju",center=origin,size=V(1400,540,1400),tagline="Black sand, mandarin orchards and the mountain lake",
		color=jade,order=29,course={},places={
			Beacon=origin+bell+V(0,3,0),Station=origin+dock+V(0,3.8,0),
			Village=origin+point(47,431),Falls=origin+falls,
			Orchard=origin+point(230,260),
			["Lava tube"]=origin+point(caveX(135),135),
			Lookout=origin+summit+V(0,1,0),
			Crater=origin+point(0,-62),
		}}
	return root,city,host
end
return Jeju
