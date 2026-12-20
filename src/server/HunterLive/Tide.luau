-- The server picks the next stop. The client can only choose a rope.
local Tide = {}
function Tide.view(life,city,position)
	local f=life.flags
	if f.tideHome then return nil end
	local jeju=city and city.id=="Jeju"
	local key,title,hint
	if not f.tideHour then
		key=if city and city.places.Overlook then "Overlook" else "Station"
		title="1 / 3   The missing ferry"
		hint=if key=="Station" then "Take a train to Busan. Open TAXI → Story journal there." else "Climb to the east clock. Open TAXI → Story journal beside it."
	elseif not f.tideFruit then
		key=if jeju then "Orchard" else "Station"
		title="2 / 3   A parcel for Iseul"
		hint=if jeju then "Find the orange trees. Open TAXI → Story journal there." else "Travel to Jeju. Open TAXI → Story journal on the island."
	else
		key=if jeju then "Beacon" else "Station"
		title="3 / 3   The bell at sea"
		hint=if jeju then "Follow the wharf to the bell. Open TAXI → Story journal under it." else "Return to Jeju and look for the lighthouse."
	end
	local at=city and city.places[key]
	local near=key~="Station" and at and (at-position).Magnitude<16 and math.abs(at.Y-position.Y)<7
	local rope=if f.tideGreen or (not f.tideGold and f.tideCrew) then "Green" else "Gold"
	if near then
		if key=="Overlook" then hint="The clock stopped at three. Tap to open its tiny mail door."
		elseif key=="Orchard" then hint="A paper boat is caught in a tree. Tap to read the note."
		else hint="The first rope rings once. Which colour did Iseul write on the boat?" end
	end
	return {key=key,title=title,hint=hint,near=near==true,rope=rope}
end
function Tide.act(life,step,key,pattern)
	if not step or not step.near or step.key~=key then return nil,"Get closer and reopen TAXI → Story journal." end
	local f=life.flags
	if key=="Overlook" then
		f.tideHour=true
		return "A wet ferry ticket! Take it to the orchard on Jeju."
	elseif key=="Orchard" then
		f.tideFruit=true
		return "Iseul wrote, 'Pull "..step.rope.." once, then the other rope twice.' Find the Beacon."
	elseif key=="Beacon" then
		if pattern~=step.rope then return nil,"The bell went quiet. The note says "..step.rope.." first. Try again." end
		f.tideHome=true
		life.mats=life.mats or {}
		life.mats.crystals=(life.mats.crystals or 0)+3
		table.insert(life.scheduled,{event="tide_home",age=life.age+1})
		return (if pattern=="Green" then "Your reflection pulls you aboard." else "The lost fleet sails home.").." +3 crystals. Age up to meet Iseul."
	end
	return nil,"Follow the trail."
end
return Tide
