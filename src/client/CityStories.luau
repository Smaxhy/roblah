-- Two city stories. A destination uses the same direction arrow as the map.
local Audio=require(script.Parent.WorldSfx)
local M={}
local Theme=require(script.Parent.UI.Theme)
local Kit=require(script.Parent.UI.Kit)
local C=Theme.colors
local PICTURE={"act.stall","act.music"} -- (The last table, Side B)
local active
function M.close()
    if active then local w=active active=nil w.close() end
end
function M.open(gui,call,toast,route,start)
    if active then M.close() if not start then return end end
    if active then M.close() end
    local w
    w=Kit.window({parent=gui,name="CityStories",title="City stories",size=Vector2.new(440,470),zIndex=93,onClose=function() if active==w then active=nil end end})
    active=w
    local list=w.body
    local head=w.title
    local who=Kit.new("TextLabel",{Name="Who",BackgroundTransparency=1,Size=UDim2.new(1,0,0,18),Text="",FontFace=Theme.fonts.display,TextSize=14,TextColor3=C.accent,TextXAlignment=Enum.TextXAlignment.Left,LayoutOrder=1,ZIndex=list.ZIndex+1,Parent=list})
    who:GetPropertyChangedSignal("Text"):Connect(function()who.Visible=who.Text~=""end) -- (nobody speaks: no empty line)
    who.Visible=false
    local words=Kit.note(list,"",2,C.text)
    words.Name="Words" words.TextSize=14 words.LineHeight=1.15
    local hint=Kit.note(list,"",3)
    hint.Name="Hint"
    local buttons={}
    local version=0
    local function reset()
        version+=1
        for _,b in buttons do b:Destroy() end
        table.clear(buttons)
        hint.Text=""
    end
    local function option(i,text,cb,main)
        local b=Kit.button({name="Option"..i,text=text,plain=true,textSize=14,style=if main then "primary" else "secondary",size=UDim2.new(1,0,0,44),order=10+i,zIndex=list.ZIndex+1,parent=list,onClick=cb})
        buttons[i]=b
        return b
    end
    local menu,show
    -- (soft shapes of what is coming, a line when it is slow, TRY AGAIN when it doesn't come: Kit.ask. One
    -- page at a time: an answer for the one before is nobody's)
    local page=0
    local function load(key,shape,count,data,draw)
        reset()
        page+=1
        local mine=page
        who.Text,words.Text="",""
        Kit.ask({parent=list,order=2,key=key,shape=shape,count=count,ask=function()return Kit.good(call("hwStories",data))end,
            closed=function()return active~=w or mine~=page end,
            show=function(r)reset()draw(r)end})
    end
    -- (an answer that went wrong keeps its choices)
    local function ask(data)
        local r,why=Kit.good(call("hwStories",data))
        if active~=w then return nil end
        if not r then hint.Text=why or "No answer. Try again." end
        return r
    end
    function menu()
        head.Text="City stories"
        load("stories","rows",4,{},function(r)
            who.Text=""
            words.Text="Pick one and follow the arrow to the people in it. You can stop and come back: no year passes."
            local cards={}
            -- (one button is lit: the story you are in, else the first you haven't finished)
            local main=nil
            for i,row in r.list do
                if not row.ending and (main==nil or ((row.n or 1)>1 and (r.list[main].n or 1)<=1)) then main=i end
            end
            for i,row in r.list do
                local read=math.clamp((row.n or 1)-1,0,row.total or 1)
                table.insert(cards,{
                    id="Story_"..i,icon=PICTURE[i] or "act.book",tint=C.accent,title=row.name,
                    line=if row.ending then "You were there to the end." else (if read==0 then "It starts at: " else "Next at: ")..tostring(row.place),
                    bar=if row.ending then nil else {read/math.max(1,row.total or 1),read.." of "..row.total},
                    buttons={{if row.ending then "Read the ending" elseif read==0 then "Start" else "Go on",function()show(i)end,if i==main then "primary" else "secondary",name="Option"..i}},
                })
            end
            buttons[1]=Kit.deals(list,11,cards,{cols=1})
        end)
    end
    local story
    function show(id)
        load(nil,"page",1,{id=id},function(r)story(id,r)end)
    end
    function story(id,r)
        head.Text=r.name
        if r.ending then
            who.Text="Your ending" words.Text=r.ending
            option(1,"Other stories",menu)
            return
        end
        who.Text=r.who..", part "..r.n.." of 6"
        words.Text=r.text
        if not r.here then
            hint.Text="It goes on at the "..tostring(r.place)..". Follow the arrow and open Stories again there."
            option(1,"Show me the way",function()
                route(r.place,r.point,id)
                M.close()
            end,true)
            option(2,"Other stories",menu)
            return
        end
        route(nil)
        local answer=""
        local locked=false
        local rev=version
        local function tone(k)
            Audio.play(if r.notes then "bell.chime" else "bell.hit",nil,{volume=.65,pitch=({.76,.96,1.21})[k]})
            local b=buttons[k]
            b.BackgroundColor3=C.accent
            task.delay(.28,function()if b.Parent then b.BackgroundColor3=C.panelHi end end)
        end
        local function demo()
            if not r.notes then return end
            locked=true
            hint.Text="Watch and listen."
            for j=1,#r.notes do
                task.wait(.54)
                if active~=w or version~=rev then return end
                tone(tonumber(r.notes:sub(j,j)))
            end
            task.wait(.35)
            if active~=w or version~=rev then return end
            hint.Text=if r.n==4 then "Your turn. Play it backwards." else "Your turn. Repeat the melody."
            locked=false
        end
        for k,label in r.choices do
            option(k,label,function()
                if locked then return end
                if r.length then
                    tone(k)
                    answer..=tostring(k)
                    hint.Text="Played "..#answer.." of "..r.length
                    if #answer<r.length then return end
                end
                locked=true
                local result=ask({id=id,n=r.n,answer=if r.length then answer else k})
                if not result then
                    answer="" locked=false
                    if r.notes then locked=true task.wait(1) if active==w and rev==version then demo() end end
                    return
                end
                reset()
                Audio.play("holy.chime",nil,{volume=.55})
                words.Text=result.note
                who.Text=if result.done then "Your ending" else r.who
                if result.done then option(1,"Other stories",menu)
                else option(1,"Continue",function()show(id)end,true) option(2,"Other stories",menu) end
            end)
        end
        demo()
    end
    if start then show(start) else menu() end
end
return M
