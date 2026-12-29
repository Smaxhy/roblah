-- Saltwind's outer raid. Each terrace exposes the same door and spawn contract as DungeonBuilder.
local V, C, A, M = Vector3.new, Color3.fromRGB, CFrame.Angles, Enum.Material
local rock, ash, grass = C(47,45,54), C(82,73,71), C(75,105,73)
local foam, lava, brass = C(129,233,225), C(255,87,27), C(235,171,83)
local function build(spec)
	local model = Instance.new("Model")
	model.Name = "SaltwindCaldera"
	model:SetAttribute("Theme", spec.theme or "coral")
	model:SetAttribute("Rank", spec.rank)
	model:SetAttribute("Layout","linear")
	local rng = Random.new(spec.seed)
	local count, lights = 0, 0
	local parent = model
	local function put(name, pos, size, color, mat, solid, rotation, alpha, shape)
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.Size = name, true, size
		p.CFrame = CFrame.new(spec.origin + pos) * (rotation or CFrame.identity)
		p.Color, p.Material, p.Transparency = color, mat, alpha or 0
		p.CanCollide, p.CanTouch = solid == true, false
		p.CanQuery = solid == true
		p.CastShadow = mat ~= M.Neon and p.Transparency < 1
		if shape then p.Shape = shape end
		p.Parent = parent
		count += 1
		return p
	end
	local function disc(name,pos,w,h,col,mat)
		return put(name,pos,V(h,w,w),col,mat,false,A(0,0,math.pi/2),0,Enum.PartType.Cylinder)
	end
	local function lamp(p,col,range)
		local l = Instance.new("PointLight")
		l.Color,l.Range,l.Brightness,l.Parent = col,range,1.8,p
		lights += 1
	end
	local function smoke(p,col,rate,speed)
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Color = ColorSequence.new(col)
		e.Size = NumberSequence.new(7,38)
		e.Transparency = NumberSequence.new(0.52,1)
		e.Acceleration = V(5,2,0)
		e.Speed, e.Lifetime = NumberRange.new(speed), NumberRange.new(3,5)
		e.Rate, e.RotSpeed, e.Parent = rate, NumberRange.new(-20,20), p
	end
	local rooms, z = {}, 0
	local function delta(i) return ({0,44,-30})[(i-1)%3+1] end
	for i,stage in spec.stages do
		local last = i == #spec.stages
		local w = if last then 224 elseif i == 1 then 204 else 156
		local d = if last then 218 elseif i == 1 then 192 else 236
		local x = if i == 1 then 0 else (delta(i-1)+delta(i))/2
		local near, far = z, z-d
		local mid = V(x,0,z-d/2)
		parent = Instance.new("Model")
		parent.Name = "Terrace"..i
		local name = if last then "Beacon Head" elseif i == 1 then "Black Sand Landing" else "The Basalt Cut"
		parent:SetAttribute("RoomName",name)
		parent:SetAttribute("Kind",stage.kind)
		parent:SetAttribute("ArtCenter",spec.origin+mid)
		parent:SetAttribute("ArtSize",V(w,96,d))
		parent.Parent = model
		local floor = put("Floor",mid-V(0,5,0),V(w,10,d+6),if i==1 then C(182,153,119) elseif last then grass else ash,if i==1 then M.Sand elseif last then M.Grass else M.Basalt,true)
		floor:SetAttribute("Floor",true)
		put("Lid",mid+V(0,96,0),V(w+8,2,d+6),rock,M.Slate,true,nil,1):SetAttribute("Roof",true)
		for side=-1,1,2 do
			local edge = mid+V(side*(w/2+2),45,0)
			put("Boundary",edge,V(4,102,d+8),rock,M.Rock,true,nil,1)
			for k=1,14 do
				local t=(k-.5)/14
				local h=if side==-1 and i==1 then rng:NextNumber(1,4) else 12+math.sin(t*math.pi)*rng:NextNumber(14,52)
				local base=V(edge.X+side*12,0,near-d*t)
				put("Sea stack",base+V(0,h/2-5,0),V(24,h+10,25),if k%2==0 then rock else ash,M.Basalt,false,A(0,rng:NextNumber(-.24,.24),0))
				if h>16 then
					put("Turf",base+V(0,h,0),V(23,2,23),grass,M.Grass)
					if k%3==0 then
						put("Pine",base+V(0,h+6,0),V(2,13,2),ash,M.Wood)
						for j=1,3 do
							put("Bough",base+V(0,h+6+j*3,0),V(17-j*3,5,17-j*3),C(35,65+j*7,58),M.Grass,false,A(0,j*.63,0))
						end
					end
				end
			end
		end
		if i==1 then put("Shore",V(0,45,near+2),V(w+8,102,4),rock,M.Rock,true,nil,1) end
		local gate=V(delta(i),0,far-3)
		local door
		if last then
			put("Rim",V(x,45,far-2),V(w+8,102,4),rock,M.Basalt,true,nil,1)
		else
			for side=-1,1,2 do
				put("Dike",gate+V(side*110,46,0),V(200,100,6),rock,M.Basalt,true,nil,1)
				for k=1,8 do
					local h = rng:NextNumber(19,46)
					put("Basalt organ",gate+V(side*(17+13*(k-1)),h/2-2,0),V(14,h+4,7),ash,M.Basalt,false,A(0,.1*k,0))
				end
				put("Post",gate+V(side*12,9,0),V(4,18,6),rock,M.Slate,true)
				lamp(put("Signal",gate+V(side*12,12,3.2),V(.7,8,.4),foam,M.Neon),foam,26)
			end
			put("Lintel",gate+V(0,17,0),V(34,2,7),ash,M.Slate,true)
			put("Seal",gate+V(0,57,0),V(20,82,6),rock,M.Slate,true,nil,1)
			door=put("Door",gate+V(0,8,0),V(20,16,2),foam,M.ForceField,true,nil,.25)
			door:SetAttribute("Door",true)
		end
		for side=-1,1,2 do
			for j=-1,1 do
				local at=mid+V(side*(w/2-2),0,j*d*.26)
				put("Beacon post",at+V(0,5,0),V(1,10,1),rock,M.Metal)
				lamp(put("Beacon",at+V(0,11,0),V(2,2,2),brass,M.Neon),brass,60)
			end
		end
		local center=spec.origin+mid
		local spawns={}
		for j=1,16 do
			local a=j*math.pi/8
			local t=if j%2==0 then .24 else .36
			table.insert(spawns,center+V(w*t*math.cos(a),0,d*(t*math.sin(a)-.06)))
		end
		rooms[i]={index=i,kind=stage.kind,center=center,size=Vector2.new(w,d),floorY=center.Y,height=96,
			near=spec.origin+V(if i==1 then 0 else delta(i-1),0,near),spawns=spawns,door=door,name=name,
			bossSpot=if stage.kind=="boss" then center-V(0,0,d*.19) else nil}
		z=far-6
	end
	parent=model
	put("Sea",V(0,-11,z/2),V(860,5,-z+790),C(25,92,113),M.Glass)
	for i=1,16 do
		local at=V(-rng:NextNumber(160,355),-8,rng:NextNumber(z,95))
		local w=rng:NextNumber(28,85)
		disc("Breaker",at,w+8,.6,foam,M.Neon)
		disc("Skerry",at,w,rng:NextNumber(10,44),ash,M.Basalt)
	end
	-- Relief boats moored behind the landing. The bows point at the first door.
	for side=-1,1,2 do
		local at=V(side*41,-6,39)
		put("Hull",at,V(19,7,48),rock,M.Metal)
		put("Deck",at+V(0,4,0),V(17,1,45),ash,M.WoodPlanks)
		put("Wheelhouse",at+V(0,9,10),V(14,9,14),C(210,205,177),M.Metal)
		put("Bridge glass",at+V(0,11,2.8),V(12,3,.4),C(36,72,81),M.Glass)
		put("Radio",at+V(0,19,10),V(.5,13,.5),rock,M.Metal)
		put("Buoy",at+V(0,26,10),V(1,1,1),lava,M.Neon)
		for j=1,5 do
			put("Jetty",V(side*41,-.5,j*4-2),V(11,1,3.8),ash,M.WoodPlanks)
		end
	end
	local peak=V(44,0,z-193)
	for i=0,10 do
		local width=362-26*i
		local at=peak+V(0,i*20,0)
		disc("Caldera",at,width,24,if i<3 then grass elseif i%2==0 then rock else ash,M.Basalt)
		for j=1,8 do
			local a=j*math.pi/4+.13*i
			put("Spur",at+V(math.cos(a),0,math.sin(a))*width*.44,V(35,42,37),rock,M.Rock,false,A(.23,a,.36))
		end
		if i>1 then
			put("Lava",at+V(0,2,width/2+1),V(7,27,3),lava,M.Neon,false,A(-.58,0,0))
		end
	end
	local vent=disc("Crater",peak+V(0,214,0),94,3,lava,M.Neon)
	smoke(vent,ash,10,19)
	for j=1,10 do
		local a=j*math.pi/5
		put("Rim teeth",peak+V(math.cos(a)*53,216,math.sin(a)*53),V(20,18,28),rock,M.Rock,false,A(0,-a,.2))
	end
	local beacon=V(-85,0,z-28)
	disc("Headland",beacon,74,22,rock,M.Basalt)
	for j=0,4 do disc("Lighthouse",beacon+V(0,16+10*j,0),24-2*j,10,if j%2==0 then C(226,214,183) else C(159,52,39),M.Concrete) end
	disc("Gallery",beacon+V(0,62,0),25,2,rock,M.Metal)
	lamp(disc("Fresnel",beacon+V(0,68,0),14,10,brass,M.Neon),brass,52)
	disc("Cap",beacon+V(0,74,0),21,3,rock,M.Metal)
	model.Parent=spec.parent
	return {model=model,rooms=rooms,entry=CFrame.new(spec.origin+V(0,4,-18)),exit=spec.origin+V(0,0,-7),
		parts=count,lights=lights,theme=spec.theme,kind="linear",red=false}
end
return build
