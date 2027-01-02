-- Server-side sight and pursuit. Cheap steering stays active while paths are computed.
local Paths=game:GetService("PathfindingService")
local Players=game:GetService("Players")
local V=Vector3.new
local Nav={}
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Exclude
params.IgnoreWater=true
params.RespectCanCollide=true
local running,credits=0,0
Nav.SEEK=7 -- seconds out of sight before they come looking
function Nav.begin(folder)
    local skip={folder}
    for _,p in Players:GetPlayers() do
        if p.Character then table.insert(skip,p.Character) end
    end
    params.FilterDescendantsInstances=skip
    credits=2
end
function Nav.visible(from,to)
    local delta=to-from
    if delta.Magnitude<.4 then return true end
    return workspace:Raycast(from,delta,params)==nil
end
local function within(m,p)
    local room=m.leash
    if not room then return true end
    local d=p-room.center
    return math.abs(d.X)<room.size.X*.5+1 and math.abs(d.Z)<room.size.Y*.5+1 and d.Y>=-8
end
local function request(m,state,from,goal,now)
    if credits<=0 or running>=3 or state.pending or now<state.refresh then return end
    running+=1 credits-=1 state.pending=true state.refresh=now+1.35
    task.spawn(function()
        local path
        local bodySize=if m.def then m.def.size or 1 else 1
        local post=m.footing and m.footing.r -- (a wide one's: HunterLive/Footing)
        local ok,points=pcall(function()
            path=Paths:CreatePath({AgentRadius=if post then math.clamp(math.ceil(post+.4),2,6) else math.clamp(math.ceil(bodySize*1.5),2,5),
                AgentHeight=math.clamp(math.ceil(bodySize*4),5,11),AgentCanJump=true,WaypointSpacing=6})
            path:ComputeAsync(from,goal)
            if path.Status~=Enum.PathStatus.Success then return nil end
            return path:GetWaypoints()
        end)
        running-=1 state.pending=false
        if path then path:Destroy() end
        if not ok or not points or #points<2 or m.pursuit~=state or not m.model.Parent or m.hum.Health<=0 then return end
        for _,wp in points do if not within(m,wp.Position) then return end end
        state.points=points state.next=2 state.goal=goal state.expires=os.clock()+3.5
    end)
end
-- The last clear sighting is the destination while a Hunter hides. A search ends
-- after four seconds: they look about their hall, and after Nav.SEEK they come where you are.
function Nav.pursue(m,target,from,to,now)
    if Nav.visible(from,to) then
        m.lastSeen={target=target,at=to,time=now}
        local pack=m.formation
        if pack then
            pack.sight=pack.sight or {}
            pack.sight[target]=m.lastSeen
        end
        m.pursuit=nil
        return false
    end
    local seen=m.lastSeen
    local report=m.formation and m.formation.sight and m.formation.sight[target]
    if report and now-report.time<1.5 and (not seen or seen.target~=target or report.time>seen.time+1) then
        seen=report m.lastSeen=seen
    end
    -- (gone from sight for long: they know this hall, and come and look where you are. Whoever never saw you at all, the
    -- last ones of a pack behind a corner, used to stand at its middle till you came to them)
    if not seen or seen.target~=target then
        if m.unseenOf~=target then m.unseenOf=target m.unseenAt=now end
    else
        m.unseenOf=nil
    end
    local since=if m.unseenOf==target then m.unseenAt else seen and seen.time
    if since and now-since>Nav.SEEK and m.leash and within(m,to) then
        seen={target=target,at=to,time=now}
        m.lastSeen=seen m.unseenOf=nil
    end
    if m.pursuit and (m.pursuit.target~=target or (seen and (m.pursuit.aim-seen.at).Magnitude>9)) then m.pursuit=nil end
    if not seen or seen.target~=target or now-seen.time>4 then
        m.pursuit=nil
        return true,nil
    end
    local goal=seen.at
    local state=m.pursuit
    if not state then
        state={refresh=now,next=2,target=target,aim=goal}
        m.pursuit=state
    end
    if (goal-from).Magnitude<4 then return true,nil end
    if Nav.visible(from,goal) then return true,goal end
    local points=state.points
    if points and now<state.expires then
        while state.next<=#points do
            local wp=points[state.next]
            local d=wp.Position-from
            if V(d.X,0,d.Z).Magnitude>3 then
                if wp.Action==Enum.PathWaypointAction.Jump then m.hum.Jump=true end
                return true,wp.Position,true
            end
            state.next+=1
        end
    end
    request(m,state,from,goal,now)
    return true,goal
end
-- Allied Hunters split ordinary targets but converge on vulnerable or dangerous ones.
function Nav.claim(r,m,now)
    if r.focus~=m then
        if r.focus and r.focus.engaged then r.focus.engaged[r]=nil end
        r.focus=m
    end
    if m then
        m.engaged=m.engaged or setmetatable({},{__mode="k"})
        m.engaged[r]=now+.7
    end
end
function Nav.bias(r,m,class,hp,now)
    local busy=0
    for ally,untilAt in m.engaged or {} do
        if ally~=r and untilAt>now and not ally.knocked then busy+=1 end
    end
    local score=if r.focus==m then -5 else 0
    if r.blocked==m then score+=34 end
    if not m.boss and hp>.22 then score+=math.min(3,busy)*13 end
    if m.npcHunter and (class=="ranger" or class=="assassin") then
        local role=m.model:GetAttribute("Class")
        if role=="healer" or role=="mage" then score-=19 end
    end
    if type(m.target)=="table" and rawget(m.target,"kind")=="hunter" and m.target.class=="healer" and class=="tanker" then
        score-=35
    end
    return score
end
-- A blocked pack member moves toward the last callout or the neutral rally
-- point. No continuously updated player position when behind a wall.
function Nav.rally(m,from,now)
    local goal=if m.leash then m.leash.center else m.follow or m.home
    if not goal then return from end
    goal=V(goal.X,from.Y,goal.Z)
    if (goal-from).Magnitude<6 then return from end
    return goal
end
return Nav
