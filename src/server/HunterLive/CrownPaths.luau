-- A crown overrides only the Monarch moves. A Hunter keeps their class,
-- tree, weapon arts and original bar. Per-path presets belong to this life.
return function(L,U,Sub,Abilities)
    local R={}
    local presets,owned={},{}
    for _,ab in Abilities.list do
        if ab.ascendant and ab.upTier==3 and ab.subclass then
            local t=presets[ab.subclass] or {}
            presets[ab.subclass]=t
            -- (what only this Monarch can do comes first: Hunter/Reign)
            local own=type(ab.play)=="string" and string.sub(ab.play,1,6)=="reign_"
            local key=ab.subclass..ab.slot
            if not t[ab.slot] or (own and not owned[key]) then t[ab.slot]=ab.id owned[key]=own end
        end
    end
    local host=presets.beastcaller
    if host then
        host.E="mo_host_hawk_host"
        host.G="mo_host_marching_host"
    end
    local function chosen(life)
        local id=life and life.flags and life.flags.crownPath
        if type(id)=="string" and presets[id] then return id end
        return nil
    end
    function R.path(session)
        local id=chosen(L.lifeOf(session))
        return if id and U.tierOf(session)==3 then id else nil
    end
    function R.bar(session,life)
        local id=chosen(life)
        if not id or U.tierOf(session)~=3 then return nil end
        life.crownBars=life.crownBars or {}
        if not life.crownBars[id] then life.crownBars[id]=table.clone(presets[id]) end
        return life.crownBars[id]
    end
    function R.view(out,session)
        if out.tier~=3 then return end
        local id=R.path(session)
        out.path=id
        out.paths={}
        for sub,slots in presets do
            local s=Sub.byId[sub]
            local m=s.monarch
            local ult=Abilities.byId[slots.G]
            local name=if sub=="beastcaller" then "Summoner" elseif sub=="emberwright" then "Fire" elseif sub=="wildheart" then "Beast" elseif sub=="gravecaller" then "Necromancer" else m.short
            table.insert(out.paths,{id=sub,name=name,title=m.title,element=s.element,ultimate=ult and ult.name or "",hint=m.blurb})
            if sub==id then
                out.title=m.title
                out.monarch={title=m.title,blurb=m.blurb}
            end
        end
        local first={beastcaller=1,gravecaller=2,emberwright=3,wildheart=4}
        table.sort(out.paths,function(a,b)
            local x,y=first[a.id] or 10,first[b.id] or 10
            return if x==y then a.name<b.name else x<y
        end)
    end
    local lock=setmetatable({},{__mode="k"})
    function L.S.handlers.hwMonarch(p,s,payload)
        local life=L.lifeOf(s)
        local id=type(payload)=="table" and payload.path
        if not life or not U.subOf(s) or U.tierOf(s)~=3 then return {ok=false,error="Clear the SSS+ trial first."} end
        if type(id)~="string" or (id~="original" and not presets[id]) then return {ok=false,error="Unknown Monarch."} end
        if U.inGate(p) or U.formOf(s) or L.unsafe(p) then return {ok=false,error="Leave combat, your form, the Gate or duel before switching."} end
        local now=os.clock()
        if now<(lock[p] or 0) then return {ok=false,error="Wait "..math.ceil(lock[p]-now).."s to change crowns."} end
        lock[p]=now+15
        life.flags.crownPath=if id=="original" then nil else id
        U.move_attrs(p,s)
        L.refresh(p,s)
        local view=U.view(s)
        local ch=p.Character
        if ch and ch.PrimaryPart and ch:GetAttribute("HunterLive") then
            local pos=ch.PrimaryPart.Position
            local sub=Sub.byId[if id=="original" then U.subOf(s) else id]
            L.fx("crownChange",{at={pos.X,pos.Y,pos.Z},element=sub.element,path=sub.id})
        end
        return {ok=true,toast=view.title.." equipped. Open Moves to edit this bar.",ladder=view}
    end
    return R
end
