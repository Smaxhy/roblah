-- Shared profiles for fitted clothing and weapon components. Built once on each client.
local okService, Service = pcall(function() return game:GetService("AssetService") end)
if not okService then Service = nil :: any end
local library={ready={},errors={}}
local profiles={
    Drape={{0,1,1,.065,.021},{.028,.998,.998,.06,.021},{.13,.983,.98,.051,.019},{.45,.94,.91,.028,.018},{.78,.897,.887,.018,.012},{.95,.848,.826,.009,.006},{1,.838,.81}},
    Coat={{0,.91,.93},{.04,.98,1},{.12,.97,.99,0,.017},{.23,.92,.975,0,.021},{.36,.91,.972},{.56,.958,.985},{.73,1,1},{.84,.99,.97},{.91,.956,.93},{.976,.77,.84},{1,.60,.78}},
    Pullover={{0,.88,.93},{.07,.91,.965},{.11,.98,1,0,.012},{.18,.99,.99,0,.018},{.25,.95,.97,0,.018},{.47,.94,.974},{.68,1,1},{.87,.97,.98},{.94,.88,.92},{1,.64,.78}},
    Sleeve={{0,.78,.8},{.06,.82,.84},{.11,.91,.935,0,.025},{.16,.83,.88},{.31,.86,.92},{.37,.89,.93,.01,.03},{.43,.93,.96,-.01,.018},{.52,.9,.95,0,.022},{.68,.98,1},{.83,1,.99},{.91,.936,.934},{.977,.76,.76},{1,.56,.58}},
    Trouser={{0,.71,.76},{.17,.77,.8},{.26,.84,.83},{.32,.82,.86,0,.027},{.37,.89,.93,-.016,.03},{.42,.85,.89},{.49,.91,.94,-.022},{.53,.877,.918,0,.015},{.62,.92,.95},{.79,.995,.986},{.95,1,1},{1,.975,.98}},
    Boot={{0,.95,.985},{.065,1,1},{.145,1,1},{.18,.96,.96},{.31,.967,.931,.013},{.45,.938,.801,.055},{.59,.897,.736,.094},{.76,.86,.71,.10},{.88,.92,.765,.095},{.94,.949,.79,.087},{1,.92,.78,.09}},
    Blade={{0,.92,.89},{.035,1,1},{.09,1,1},{.128,.896,.79},{.18,.9,.84},{.65,.82,.77},{1,.72,.69}},
    Arc={{0,1,1},{.2,1,1},{.78,.99,1},{1,1,1}},
    Point={{0,1,1},{.31,.84,.82},{.76,.43,.365},{1,.012,.008}},
    Quillon={{0,.25,.19,-.28},{.07,.65,.41,-.26},{.15,.66,.54,-.108},{.31,.74,.48,.06},{.41,.84,.73,.11},{.5,1,1,.12},{.59,.84,.73,.11},{.69,.74,.48,.06},{.85,.66,.54,-.108},{.93,.65,.41,-.26},{1,.25,.19,-.28}},
    Crystal={{0,.06,.06},{.24,.7,.7},{.44,1,1},{.64,.86,.86},{1,.025,.025}},
    Grip={{0,.9,.90},{.06,1,1},{.14,.91,.91},{.48,.86,.86},{.92,.94,.94},{1,1,1}},
    Collar={{0,.79,.79},{.09,1,1},{.23,1,1},{.29,.91,.91},{.71,.91,.91},{.77,1,1},{.91,1,1},{1,.79,.79}},
}
local function make(key,rows)
    local mesh=assert(Service:CreateEditableMesh(),"Mesh memory unavailable")
    local along=key=="Arc" or key=="Blade" or key=="Point" or key=="Grip" or key=="Collar"
    local edged=key=="Arc" or key=="Blade" or key=="Point"
    local count=if edged then 12 elseif key=="Crystal" then 6 elseif along or key=="Quillon" then 16 else 24
    local cross={{.82,0},{1,.27},{.76,.63},{0,1},{-.76,.63},{-1,.27},{-.82,0},{-1,-.27},{-.76,-.63},{0,-1},{.76,-.63},{1,-.27}}
    local exponent=if key=="Drape" or key=="Coat" or key=="Pullover" then .44 elseif key=="Boot" then .64 elseif key=="Trouser" then .75 else 1
    local function signed(n) return math.sign(n)*math.abs(n)^exponent end
    local rings,tex={},{}
    local normals={}
    local function normal(v)
        if not normals[v] then normals[v]=mesh:AddNormal() end
        return normals[v]
    end
    local cap=false
    local function tri(a,b,c,ta,tb,tc)
        local f=mesh:AddTriangle(a,b,c)
        mesh:SetFaceUVs(f,{ta,tb,tc})
        if not cap and not edged and key~="Crystal" then
            mesh:SetFaceNormals(f,{normal(a),normal(b),normal(c)})
        end
    end
    for i,row in rows do
        local ring,uv={},{}
        rings[i]=ring tex[i]=uv
        for j=0,count do
            local gap=.22+(1-row[1])*.35
            local angle=if key=="Drape" then -math.pi/2+gap+(math.pi*2-2*gap)*j/count else math.pi*2*j/count
            if j<count or key=="Drape" then
                local x,z=signed(math.cos(angle)),signed(math.sin(angle))
                if edged then x,z=cross[j+1][1],cross[j+1][2] end
                local fold=(row[5] or 0)*math.cos(5*angle+i*.82)
                x*=row[2]*.5+fold
                z=z*(row[3]*.5+fold)+(row[4] or 0)
                local y=row[1]-.5
                if key=="Drape" then y+=math.max(0,1-math.min(j,count-j)/3)*.10*(1-row[1]) end
                ring[j+1]=mesh:AddVertex(if along then Vector3.new(x,z,-y) else Vector3.new(x,y,z))
            end
            uv[j+1]=mesh:AddUV(Vector2.new(j/count,1-row[1]))
        end
        if key~="Drape" then ring[count+1]=ring[1] end
        if i>1 then
            local prev,t=rings[i-1],tex[i-1]
            for j=1,count do
                tri(prev[j],ring[j],ring[j+1],t[j],uv[j],uv[j+1])
                tri(prev[j],ring[j+1],prev[j+1],t[j],uv[j+1],t[j+1])
            end
        end
    end
    cap=true
    for _,i in (if key=="Drape" then {} else {1,#rows}) do
        local r,t=rings[i],tex[i]
        for j=2,count-1 do
            local b,c=j,j+1
            if i>1 then b,c=c,b end
            tri(r[1],r[b],r[c],t[1],t[b],t[c])
        end
    end
    local ok,result,content=pcall(Service.CreateDataModelContentAsync,Service,Content.fromObject(mesh))
    if not ok or not content or result~=Enum.CreateContentResult.Success then
        mesh:Destroy()
        error("Unable to bake profile "..key)
    end
    local success,template=pcall(Service.CreateMeshPartAsync,Service,content,{CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Precise})
    mesh:Destroy()
    assert(success and template,tostring(template))
    template.Name=key
    if key=="Drape" then pcall(function() template.DoubleSided=true end) end
    template:SetAttribute("Profile",key)
    library.ready[key]=template
end
function library.start()
    if library.started then return end
    library.started=true
    task.spawn(function()
        for _,name in {"Blade","Arc","Point","Quillon","Coat","Pullover","Sleeve","Trouser","Boot","Grip","Collar","Crystal","Drape"} do
            local ok,err=pcall(make,name,profiles[name])
            if not ok then library.errors[name]=tostring(err) end
            task.wait()
        end
    end)
end
return library