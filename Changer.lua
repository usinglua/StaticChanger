local CONFIG = {
    Debug = true, RefreshData = false, LoadTime = 25,
    Blocked = {
        {"nik","scythe"},{"bronze"},{"gold"},{"silver"},{"red hallow"},
        {"red raygun"},{"red traveler"},{"red seer"},{"blue elite"},
        {"blue seer"},{"yellow seer"},
    },
    GripOverrides = {
        Harvester = CFrame.fromMatrix(Vector3.new(0,-0.35,0.55),Vector3.new(0,0,-1),Vector3.new(0,1,0),Vector3.new(1,0,0)),
        Gingerscope = CFrame.fromMatrix(Vector3.new(0,-0.55,0.80),Vector3.new(1,0,0),Vector3.new(0,1,0),Vector3.new(0,0,1)),
        Icepiercer = CFrame.fromMatrix(Vector3.new(0,-0.50,0.70),Vector3.new(1,0,0),Vector3.new(0,1,0),Vector3.new(0,0,1)),
        Evergun = CFrame.fromMatrix(Vector3.new(0,-0.45,0.65),Vector3.new(1,0,0),Vector3.new(0,1,0),Vector3.new(0,0,1)),
        ["Chroma Evergun"] = CFrame.fromMatrix(Vector3.new(0,-0.45,0.65),Vector3.new(1,0,0),Vector3.new(0,1,0),Vector3.new(0,0,1)),
        ["Traveler's Gun"] = CFrame.fromMatrix(Vector3.new(0,-0.50,0.70),Vector3.new(1,0,0),Vector3.new(0,1,0),Vector3.new(0,0,1)),
        ["Chroma Traveler's Gun"] = CFrame.fromMatrix(Vector3.new(0,-0.50,0.70),Vector3.new(1,0,0),Vector3.new(0,1,0),Vector3.new(0,0,1)),
        Raygun = CFrame.fromMatrix(Vector3.new(0,-0.40,0.60),Vector3.new(1,0,0),Vector3.new(0,1,0),Vector3.new(0,0,1)),
        ["Chroma Raygun"] = CFrame.fromMatrix(Vector3.new(0,-0.40,0.60),Vector3.new(1,0,0),Vector3.new(0,1,0),Vector3.new(0,0,1)),
        ["Chroma Evergreen"] = CFrame.fromMatrix(Vector3.new(0,-0.8,0.1),Vector3.new(1,0,0),Vector3.new(0,0,1),Vector3.new(0,-1,0)),
        Evergreen = CFrame.fromMatrix(Vector3.new(0,-0.8,0.1),Vector3.new(1,0,0),Vector3.new(0,0,1),Vector3.new(0,-1,0)),
        Gingerscythe = CFrame.fromMatrix(Vector3.new(0,-0.7,0.2),Vector3.new(1,0,0),Vector3.new(0,0,1),Vector3.new(0,-1,0)),
    },
    UseDataGrip = false, ChromaSpeed = 0.18,
}

if CONFIG.RefreshData or not isfile("mm2data.lua") then
    local result = request({Url="https://raw.githubusercontent.com/Lutosys/opensrc/refs/heads/main/mm2meshes.lua",Method="GET"})
    if result and result.Success then writefile("mm2data.lua", result.Body) end
end

local chunk = loadfile("mm2data.lua")
local data = chunk and chunk()
if not data then return warn("[skin] failed to load data") end

local genv = (getgenv and getgenv()) or _G
local AssetService = game:GetService("AssetService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local function log(...) if CONFIG.Debug then print("[skin]", ...) end end
local function trim(s) return (tostring(s):gsub("^%s+",""):gsub("%s+$","")) end
local function assetId(s) if type(s)~="string" then return nil end return s:match("%d+") end
local function sameAsset(a,b) return assetId(a)==assetId(b) end

local function isBlocked(name,w)
    local itemName = (type(w)=="table" and type(w.Meta)=="table" and w.Meta.ItemName) or ""
    local hay = (tostring(name).." "..tostring(itemName)):lower()
    for _,group in ipairs(CONFIG.Blocked) do
        local all=true
        for _,word in ipairs(group) do if not hay:find(word,1,true) then all=false break end end
        if all then return true end
    end
    return false
end

local nameToKey = {}
for key,w in pairs(data) do
    nameToKey[key] = key
    if type(w)=="table" and type(w.Meta)=="table" and w.Meta.ItemName then
        nameToKey[w.Meta.ItemName] = key
        nameToKey[w.Meta.ItemName:lower()] = key
    end
end

local templates, pending = {}, {}
local function fetchTemplate(url)
    for attempt=1,3 do
        local ok,mp = pcall(function() return AssetService:CreateMeshPartAsync(url) end)
        if ok and mp then templates[url]=mp return end
        task.wait(0.35*attempt)
    end
    templates[url]=false
end
local function startFetch(url)
    if templates[url]==nil and not pending[url] then
        pending[url]=true
        task.delay(8,function() if templates[url]==nil then templates[url]=false end end)
        task.spawn(fetchTemplate,url)
    end
end
local function peekTemplate(url)
    local c=templates[url]
    if c~=nil then return c or nil end
    startFetch(url) return nil
end
local function getMeshTemplate(url)
    startFetch(url)
    local t0=os.clock()
    while templates[url]==nil and os.clock()-t0<8 do task.wait(0.05) end
    return templates[url] or nil
end
local function nativeSize(meshId)
    local id=assetId(meshId)
    if not id then return nil end
    local tpl=peekTemplate("rbxassetid://"..id)
    return tpl and tpl.Size or nil
end

local BASEPART = {Part=true,MeshPart=true,UnionOperation=true,WedgePart=true,CornerWedgePart=true,TrussPart=true,Seat=true,SpawnLocation=true}
local SKIP = {Script=true,LocalScript=true,ModuleScript=true,RigidConstraint=true,Weld=true,WeldConstraint=true,Motor6D=true,ManualWeld=true,Snap=true}
local EFFECT = {Sound=true,ParticleEmitter=true,Beam=true,Trail=true,Fire=true,Smoke=true,Sparkles=true,PointLight=true,SpotLight=true,SurfaceLight=true,Attachment=true}

local function treeFromDisplay(display)
    local root,cur
    for _,item in ipairs(display) do
        local n={Class=item.Class,Name=item.Name,Props=item.Props or {},Children={}}
        if BASEPART[item.Class] then
            if not root then root=n else table.insert(root.Children,n) end
            cur=n
        elseif cur then table.insert(cur.Children,n) end
    end
    return root
end

local function addChildren(d,list)
    for _,c in ipairs(list or {}) do
        local cls,p=c.Class,c.Props or {}
        if cls=="SpecialMesh" then
            if not d.meshid and p.MeshId and trim(p.MeshId)~="" then
                d.kind="special" d.meshid=trim(p.MeshId) d.textureid=trim(p.TextureId or "")
                d.scale=p.Scale or Vector3.one d.offset=p.Offset or Vector3.zero
            end
        elseif cls=="Decal" and (c.Name=="Chroma" or (p.Texture and tostring(p.Texture):lower():find("chroma"))) then
            table.insert(d.decals,{Texture=trim(p.Texture or ""),Face=p.Face or Enum.NormalId.Front,Color=p.Color3,Transparency=p.Transparency or 0})
        elseif BASEPART[cls] then table.insert(d.extras,c)
        elseif cls=="Attachment" then
            if p.RelCF and (c.Name=="CustomAttachment" or not d.attachCF) then d.attachCF=p.RelCF end
            table.insert(d.rootItems,c)
        elseif EFFECT[cls] or (not SKIP[cls] and not BASEPART[cls]) then table.insert(d.rootItems,c) end
    end
end

local function analyze(name,w)
    local tree=w.Model
    if type(tree)~="table" then tree=type(w.Display)=="table" and treeFromDisplay(w.Display) or nil end
    if not tree then return nil end
    local d={name=name,decals={},extras={},rootItems={}}
    d.chroma=(type(w.Meta)=="table" and w.Meta.Chroma) or false
    local root=tree local rest=tree.Children local containerKids
    if not BASEPART[tree.Class] then
        root=nil containerKids={}
        for _,c in ipairs(tree.Children or {}) do
            if not root and BASEPART[c.Class] then root=c else table.insert(containerKids,c) end
        end
        if not root then return nil end
        rest=root.Children
    end
    local rp=root.Props or {}
    d.partSize=rp.Size
    if root.Class=="MeshPart" and rp.MeshId and trim(rp.MeshId)~="" then
        d.kind="meshpart" d.meshid=trim(rp.MeshId) d.textureid=trim(rp.TextureID or rp.TextureId or "")
    end
    addChildren(d,rest)
    if containerKids then addChildren(d,containerKids) end
    if not d.meshid and #d.extras==0 and #d.rootItems==0 then return nil end
    d.hideRoot=not d.meshid
    return d
end

local dataCache = {}
local function getWeaponData(name)
    if not name then return nil end
    local key=nameToKey[name] or nameToKey[tostring(name):lower()] or name
    local c=dataCache[key]
    if c~=nil then return c or nil end
    local w=data[key] local d
    if type(w)=="table" and not isBlocked(key,w) then
        local ok,res=pcall(analyze,key,w)
        if ok then d=res end
    end
    dataCache[key]=d or false
    return d
end

local function getScale(d)
    if d.kind=="special" then return d.scale end
    local native=nativeSize(d.meshid)
    if native and d.partSize then return d.partSize/native end
    return Vector3.one
end

local chromaState=setmetatable({},{__mode="k"})
local liveDecals=setmetatable({},{__mode="k"})
local enforceSize=setmetatable({},{__mode="k"})
local liveSounds=setmetatable({},{__mode="k"})

local function clearChroma(part)
    local st=chromaState[part]
    if st then
        for _,dec in ipairs(st.decals) do
            liveDecals[dec]=nil
            pcall(function() dec:Destroy() end)
        end
        chromaState[part]=nil
    end
end

local function syncChroma(part,d)
    if not d or not part then return end
    if #d.decals==0 and not d.chroma then clearChroma(part) return end
    local st=chromaState[part]
    if st and st.key==d.name then
        local good=true
        for _,dec in ipairs(st.decals) do
            if not dec.Parent or not dec.Parent:IsDescendantOf(part) then good=false break end
        end
        if good then return end
    end
    clearChroma(part)
    for _,child in ipairs(part:GetDescendants()) do
        if child:IsA("Decal") and (child.Name=="Chroma" or child.Name:lower():find("chroma")) then child:Destroy() end
    end
    local list={}
    for _,dd in ipairs(d.decals) do
        local dec=Instance.new("Decal")
        dec.Name="Chroma" dec.Texture=dd.Texture dec.Face=dd.Face or Enum.NormalId.Front
        dec.Color3=dd.Color or Color3.new(1,0,0) dec.Transparency=dd.Transparency or 0
        dec.Parent=part
        liveDecals[dec]=true table.insert(list,dec)
    end
    if d.chroma and #list==0 then
        local dec=Instance.new("Decal")
        dec.Name="Chroma" dec.Texture="rbxassetid://0" dec.Face=Enum.NormalId.Front
        dec.Color3=Color3.new(1,0,0) dec.Transparency=0.99 dec.Parent=part
        liveDecals[dec]=true table.insert(list,dec)
    end
    chromaState[part]={key=d.name,decals=list}
end

RunService.RenderStepped:Connect(function()
    local hue=(os.clock()*CONFIG.ChromaSpeed)%1
    local c=Color3.fromHSV(hue,1,1)
    for dec in pairs(liveDecals) do
        if dec.Parent then dec.Color3=c else liveDecals[dec]=nil end
    end
    for part,size in pairs(enforceSize) do
        if part.Parent then
            if (part.Size-size).Magnitude>0.01 then part.Size=size end
        else enforceSize[part]=nil end
    end
end)

local mounts=setmetatable({},{__mode="k"})
local hidden=setmetatable({},{__mode="k"})

local function newMeshPart(meshId)
    local id=assetId(meshId)
    if id then
        local tpl=getMeshTemplate("rbxassetid://"..id)
        if tpl then return tpl:Clone() end
    end
    local mp=Instance.new("MeshPart")
    pcall(function() mp.MeshId=trim(meshId or "") end)
    return mp
end

local function buildNode(node,parent,ctx)
    local cls=node.Class
    if SKIP[cls] then return nil end
    local props=node.Props or {} local inst
    if cls=="MeshPart" then inst=newMeshPart(props.MeshId)
    else
        local ok,i=pcall(Instance.new,cls)
        if not ok or not i then ctx.failed[cls]=(ctx.failed[cls] or 0)+1 return nil end
        inst=i
    end
    pcall(function() inst.Name=node.Name or cls end)
    for k,v in pairs(props) do
        if k~="RelCF" and not (cls=="MeshPart" and k=="MeshId") then
            if type(v)=="string" then v=trim(v) end
            pcall(function() inst[k]=v end)
        end
    end
    if BASEPART[cls] then
        pcall(function() inst.Anchored=false inst.CanCollide=false inst.CanTouch=false inst.CanQuery=false inst.Massless=true end)
        if cls=="MeshPart" and props.Size then enforceSize[inst]=props.Size end
        table.insert(ctx.parts,{inst=inst,rel=props.RelCF})
    elseif cls=="Decal" and (node.Name=="Chroma" or (node.Name and node.Name:lower():find("chroma"))) then
        liveDecals[inst]=true
    elseif cls=="Sound" then
        pcall(function()
            if props.SoundId and trim(props.SoundId)~="" then inst.SoundId=trim(props.SoundId) end
            local n=(inst.Name or ""):lower()
            if inst.Looped or n:find("hold") or n:find("idle") or n:find("equip") or n:find("loop") then
                inst.Looped=true liveSounds[inst]=true
            end
        end)
    end
    inst.Parent=parent
    for _,child in ipairs(node.Children or {}) do buildNode(child,inst,ctx) end
    ctx.count=ctx.count+1
    return inst
end

local function destroyMount(target)
    local m=mounts[target]
    if m then
        m.dead=true
        for _,inst in ipairs(m.items) do pcall(function() inst:Destroy() end) end
        mounts[target]=nil
    end
end

local function syncExtras(target,d)
    if not target or not d then return end
    local m=mounts[target]
    if #d.extras==0 and #d.rootItems==0 then
        if m then destroyMount(target) end return
    end
    if m and m.name==d.name and (m.building or (m.folder and m.folder.Parent==target)) then return end
    if m then destroyMount(target) end
    m={name=d.name,building=true,items={}}
    mounts[target]=m
    task.spawn(function()
        local ctx={parts={},failed={},count=0}
        local folder=Instance.new("Folder")
        folder.Name="SkinExtras"
        table.insert(m.items,folder)
        for _,node in ipairs(d.extras) do buildNode(node,folder,ctx) end
        for _,node in ipairs(d.rootItems) do
            local inst=buildNode(node,target,ctx)
            if inst then table.insert(m.items,inst) end
        end
        if m.dead then
            for _,inst in ipairs(m.items) do pcall(function() inst:Destroy() end) end
            return
        end
        for _,p in ipairs(ctx.parts) do
            local w=Instance.new("Weld")
            w.Part0=target w.Part1=p.inst w.C0=p.rel or CFrame.new() w.Parent=p.inst
        end
        folder.Parent=target m.folder=folder m.building=false
        for _,inst in ipairs(m.items) do
            if inst:IsA("Sound") and inst.Looped and not inst.IsPlaying then
                pcall(function() inst:Play() end)
            end
        end
    end)
end

local function gripFor(d,meshid)
    if CONFIG.GripOverrides[d.name] then return CONFIG.GripOverrides[d.name] end
    if type(data[d.name])=="table" and type(data[d.name].Meta)=="table" then
        local iname=data[d.name].Meta.ItemName
        if iname and CONFIG.GripOverrides[iname] then return CONFIG.GripOverrides[iname] end
    end
    if CONFIG.UseDataGrip and d.attachCF then return d.attachCF end
    meshid=meshid or ""
    if meshid:find("79401392") then return CFrame.fromMatrix(Vector3.new(0,-0.7,-0.3),Vector3.new(1,0,0),Vector3.new(0,0,1),Vector3.new(0,-1,0))
    elseif meshid:find("6600918074") then return CFrame.new(1,-0.36,0,0,0,1,0,1,0,-1,0,0) end
    return CFrame.fromMatrix(Vector3.new(0,-0.5,0.7),Vector3.new(1,0,0),Vector3.new(0,1,0),Vector3.new(0,0,1))
end

local function applyWeaponMesh(part,d,weaponType)
    if not d or not part or not part:IsA("BasePart") then return end
    if d.meshid then
        if hidden[part] then part.Transparency=0 hidden[part]=nil end
        if part:IsA("MeshPart") then
            local sp=part:FindFirstChildOfClass("SpecialMesh")
            if sp then sp:Destroy() end
            local size=(d.kind=="meshpart" and d.partSize) or d.partSize or part.Size
            local meshChanged=not sameAsset(part.MeshId,d.meshid)
            local texChanged=not sameAsset(part.TextureID,d.textureid)
            if meshChanged then part.MeshId=d.meshid end
            if texChanged then part.TextureID=d.textureid end
            if meshChanged or (part.Size-size).Magnitude>0.01 then part.Size=size end
        else
            local mesh=part:FindFirstChildOfClass("SpecialMesh")
            if not mesh then mesh=Instance.new("SpecialMesh") mesh.Name="Mesh" mesh.Parent=part end
            local meshChanged=not sameAsset(mesh.MeshId,d.meshid)
            if meshChanged then
                mesh.MeshType=Enum.MeshType.FileMesh mesh.MeshId=d.meshid
                mesh.Offset=d.offset or Vector3.zero
            end
            if not sameAsset(mesh.TextureId,d.textureid) then mesh.TextureId=d.textureid end
            local scale=getScale(d)
            if meshChanged or (mesh.Scale-scale).Magnitude>0.001 then mesh.Scale=scale end
            if d.partSize and (meshChanged or (part.Size-d.partSize).Magnitude>0.01) then part.Size=d.partSize end
        end
    else
        if part.Transparency<1 then part.Transparency=1 hidden[part]=true end
    end
    syncChroma(part,d)
    syncExtras(part,d)
    if weaponType=="Gun" or weaponType=="Knife" then
        local tool=part:FindFirstAncestorOfClass("Tool")
        if tool then
            local g=gripFor(d,d.meshid)
            if tool.Grip~=g then tool.Grip=g end
        end
    end
end

local InventoryModule=require(game.ReplicatedStorage.Modules.InventoryModule)
local ProfileData=require(game.ReplicatedStorage.Modules.ProfileData)
local Sync=require(game.ReplicatedStorage.Database.Sync)

local function pushInventory()
    local pushed=false
    pcall(function()
        if not InventoryModule or not InventoryModule.MyInventory then return end
        local tbl=filtergc("table",{Keys={"UpdateInventory"}},true)
        if not tbl or type(tbl.UpdateInventory)~="function" then return end
        local UpdateInventory=tbl.UpdateInventory

        local fallbackArg=nil
        pcall(function()
            if LocalPlayer and typeof(LocalPlayer)=="Instance" then
                local bp=LocalPlayer:FindFirstChild("Backpack")
                if bp then fallbackArg=bp end
                if not fallbackArg then
                    local pg=LocalPlayer:FindFirstChild("PlayerGui")
                    if pg then fallbackArg=pg end
                end
                if not fallbackArg then fallbackArg=LocalPlayer end
            end
        end)

        for _,func in pairs(getgc()) do
            pcall(function()
                if typeof(func)=="function" and islclosure(func) then
                    local upvals=debug.getupvalues(func)
                    if upvals and #upvals==2 then
                        local arg2=upvals[2]
                        if arg2 and typeof(arg2)=="Instance" then
                            local ok,src=pcall(debug.info,func,"s")
                            if ok and src then
                                local sl=tostring(src):lower()
                                if sl:find("inventor") or sl:find("weapon") or sl:find("profile") then
                                    local ok2=pcall(UpdateInventory,arg2,InventoryModule.MyInventory)
                                    if ok2 then pushed=true end
                                end
                            end
                        end
                    end
                end
            end)
        end

        if not pushed and fallbackArg then
            local ok=pcall(UpdateInventory,fallbackArg,InventoryModule.MyInventory)
            if ok then pushed=true end
        end
    end)
    return pushed
end

local function autoRefreshCharacter(delay)
    task.delay(delay or 0.35,function()
        pcall(function()
            local char=LocalPlayer and LocalPlayer.Character
            if char and typeof(char)=="Instance" and char.Parent then
                local hum=char:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health>0 then hum.Health=0 end
            end
        end)
    end)
end

local function unlockAll(shouldReset)
    local granted,blockedCount=0,0
    if not Sync or not Sync.Weapons or not ProfileData or not ProfileData.Weapons or not ProfileData.Weapons.Owned then
        return 0,false
    end
    for name,itemData in pairs(Sync.Weapons) do
        if type(itemData)=="table" then
            itemData.SortWithinGroup=itemData.SortWithinGroup or 0
            itemData.SortGroup=itemData.SortGroup or nil
            itemData.Name=itemData.Name or itemData.ItemName or name
            itemData.Rarity=itemData.Rarity or "Common"
            if isBlocked(name,data[name] or {Meta={ItemName=itemData.ItemName or itemData.Name}}) then
                blockedCount=blockedCount+1
            else
                local d=getWeaponData(name) or getWeaponData(itemData.ItemName) or getWeaponData(itemData.Name)
                if d then ProfileData.Weapons.Owned[name]=1 granted=granted+1 end
            end
        end
    end
    log(("granted %d weapons, blocked %d"):format(granted,blockedCount))

    local pushed=false
    if shouldReset then
        pushed=pushInventory()
        if granted>0 then autoRefreshCharacter(0.35) end
    end
    return granted,pushed
end

unlockAll(false)

do
    local UIS=game:GetService("UserInputService")
    local TS=game:GetService("TweenService")
    local holder=(gethui and gethui()) or LocalPlayer:WaitForChild("PlayerGui")
    local F_TITLE=Enum.Font.FredokaOne
    local F_BODY=Enum.Font.Nunito
    local F_MONO=Enum.Font.RobotoMono
    local C={
        card=Color3.fromRGB(14,14,16),card2=Color3.fromRGB(28,28,32),line=Color3.fromRGB(46,46,54),
        ink=Color3.fromRGB(248,248,250),ink2=Color3.fromRGB(138,138,148),
        accent=Color3.fromRGB(248,248,250),accent2=Color3.fromRGB(220,220,228),
        white=Color3.fromRGB(30,30,36),shadow=Color3.fromRGB(0,0,0),
        red=Color3.fromRGB(220,100,100),redBg=Color3.fromRGB(60,25,25),
        good=Color3.fromRGB(100,200,115),warn=Color3.fromRGB(210,170,80),
    }
    local function mk(class,props,parent)
        local o=Instance.new(class)
        for k,v in pairs(props or {}) do if k~="Parent" then pcall(function() o[k]=v end) end end
        if parent then o.Parent=parent end
        return o
    end
    local function corner(o,r)
        if not o then return end
        local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,r or 8) c.Parent=o
    end
    local function stroke(o,col,th)
        if not o then return end
        local s=Instance.new("UIStroke")
        s.Color=col s.Thickness=th or 1 s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border s.Parent=o
        return s
    end
    local function btn(props,parent)
        props.AutoButtonColor=false
        props.Text=""
        return mk("TextButton",props,parent)
    end
    local function shadowStack(parent,radius,spread,count)
        for i=1,count do
            local s=mk("Frame",{Size=UDim2.fromScale(1,1),AnchorPoint=Vector2.new(0.5,0.5),
                Position=UDim2.new(0.5,0,0.5,spread*i/count),
                BackgroundColor3=C.shadow,BackgroundTransparency=0.9-(i-1)*0.02,
                BorderSizePixel=0,ZIndex=0},parent)
            corner(s,radius)
        end
    end

    local gui=mk("ScreenGui",{Name="StaticChanger",ResetOnSpawn=false,IgnoreGuiInset=true,
        DisplayOrder=999,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},holder)

    local function clampTo(obj)
        local cam=workspace.CurrentCamera
        if not cam or not obj then return end
        local vp=cam.ViewportSize local a=obj.AbsoluteSize local ap=obj.AbsolutePosition
        local tx=math.clamp(ap.X,6,math.max(6,vp.X-a.X-6))
        local ty=math.clamp(ap.Y,6,math.max(6,vp.Y-a.Y-6))
        obj.Position=UDim2.fromOffset(tx+a.X/2,ty+a.Y/2)
    end

    local function draggable(area,target,onTap,doClamp)
        if not area or not target then return end
        local dragging,moved,startPos,startP
        area.InputBegan:Connect(function(i)
            if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
                dragging=true moved=false startPos=i.Position startP=target.Position
            end
        end)
        UIS.InputChanged:Connect(function(i)
            if not dragging then return end
            if i.UserInputType~=Enum.UserInputType.MouseMovement and i.UserInputType~=Enum.UserInputType.Touch then return end
            local d=i.Position-startPos
            if not moved and d.Magnitude>12 then moved=true end
            if moved then
                target.Position=UDim2.new(startP.X.Scale,startP.X.Offset+d.X,startP.Y.Scale,startP.Y.Offset+d.Y)
                if doClamp then clampTo(target) end
            end
        end)
        UIS.InputEnded:Connect(function(i)
            if not dragging then return end
            if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
                dragging=false
                if not moved and onTap then onTap() end
            end
        end)
    end

    local loadWrap=mk("Frame",{Size=UDim2.fromOffset(250,146),AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.fromScale(0.5,0.5),BackgroundTransparency=1},gui)
    shadowStack(loadWrap,22,12,3)
    local loader=mk("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.card,BorderSizePixel=0,
        ZIndex=1,ClipsDescendants=true},loadWrap)
    corner(loader,22) stroke(loader,C.line,1)
    local logoL=mk("Frame",{Size=UDim2.fromOffset(30,30),Position=UDim2.fromOffset(16,14),
        BackgroundColor3=C.accent,BorderSizePixel=0},loader)
    corner(logoL,10)
    local logoLImg=mk("ImageLabel",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
        Image="rbxthumb://type=GameIcon&id=142823291&w=150&h=150",
        ScaleType=Enum.ScaleType.Crop},logoL)
    corner(logoLImg,10)
    local pulse=mk("Frame",{Size=UDim2.fromOffset(7,7),Position=UDim2.new(1,-26,0,26),
        BackgroundColor3=C.accent,BorderSizePixel=0},loader)
    corner(pulse,3.5)
    task.spawn(function()
        local ps=Instance.new("UIScale") ps.Parent=pulse
        while pulse.Parent do
            TS:Create(ps,TweenInfo.new(0.7,Enum.EasingStyle.Sine),{Scale=1.7}):Play() task.wait(0.7)
            TS:Create(ps,TweenInfo.new(0.7,Enum.EasingStyle.Sine),{Scale=1}):Play() task.wait(0.7)
        end
    end)
    mk("TextLabel",{Size=UDim2.new(1,-56,0,22),Position=UDim2.fromOffset(54,16),
        BackgroundTransparency=1,Font=F_TITLE,TextSize=19,TextColor3=C.ink,
        TextXAlignment=Enum.TextXAlignment.Left,Text="Loading skins"},loader)
    local lSub=mk("TextLabel",{Size=UDim2.new(1,-32,0,16),Position=UDim2.fromOffset(16,54),
        BackgroundTransparency=1,Font=F_BODY,TextSize=12,TextColor3=C.ink2,
        TextXAlignment=Enum.TextXAlignment.Left,Text="Preparing the library…"},loader)
    local lTrack=mk("Frame",{Size=UDim2.new(1,-32,0,6),Position=UDim2.fromOffset(16,84),
        BackgroundColor3=C.card2,BorderSizePixel=0},loader)
    corner(lTrack,3)
    local lFill=mk("Frame",{Size=UDim2.new(0,0,1,0),BackgroundColor3=C.accent,
        BorderSizePixel=0},lTrack)
    corner(lFill,3)
    local lPct=mk("TextLabel",{Size=UDim2.new(1,-32,0,14),Position=UDim2.fromOffset(16,100),
        BackgroundTransparency=1,Font=F_MONO,TextSize=10,TextColor3=C.ink2,
        TextXAlignment=Enum.TextXAlignment.Left,Text="0%"},loader)
    mk("TextLabel",{Size=UDim2.new(1,-32,0,14),Position=UDim2.new(1,-16,0,100),
        AnchorPoint=Vector2.new(1,0),BackgroundTransparency=1,Font=F_MONO,TextSize=10,
        TextColor3=C.ink2,TextXAlignment=Enum.TextXAlignment.Right,Text="StaticChanger"},loader)

    local CARD_H = 350
    local fitWrap=mk("Frame",{Size=UDim2.fromOffset(300,CARD_H),AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.fromScale(0.5,0.5),BackgroundTransparency=1,Visible=false},gui)
    shadowStack(fitWrap,24,12,3)
    local fitScale=Instance.new("UIScale") fitScale.Parent=fitWrap
    local card=mk("CanvasGroup",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.card,
        BorderSizePixel=0,ZIndex=1,ClipsDescendants=true,GroupTransparency=1},fitWrap)
    corner(card,24) stroke(card,C.line,1)
    local pop=Instance.new("UIScale") pop.Parent=card

    local function fit()
        local cam=workspace.CurrentCamera
        local vp=cam and cam.ViewportSize or Vector2.new(1280,720)
        fitScale.Scale=math.clamp(math.min((vp.X-40)/300,(vp.Y-40)/CARD_H),0.7,1)
    end
    fit()
    task.spawn(function() while gui.Parent do fit() task.wait(1) end end)

    local bar=btn({Size=UDim2.new(1,0,0,56),BackgroundTransparency=1,ZIndex=2},card)
    local barDecor=mk("Frame",{Size=UDim2.fromOffset(32,4),Position=UDim2.new(0.5,-16,0,7),
        BackgroundColor3=C.line,BorderSizePixel=0},bar)
    corner(barDecor,2)

    local logoBox=mk("Frame",{Size=UDim2.fromOffset(34,34),Position=UDim2.fromOffset(18,18),
        BackgroundColor3=C.accent,BorderSizePixel=0},bar)
    corner(logoBox,11)
    local logoImg=mk("ImageLabel",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
        Image="rbxthumb://type=GameIcon&id=142823291&w=150&h=150",
        ScaleType=Enum.ScaleType.Crop},logoBox)
    corner(logoImg,11)
    mk("TextLabel",{Size=UDim2.fromOffset(120,14),Position=UDim2.fromOffset(58,28),
        BackgroundTransparency=1,Font=F_MONO,TextSize=9,TextColor3=C.ink2,
        TextXAlignment=Enum.TextXAlignment.Left,Text="StaticChanger"},bar)

    local closeBtn=btn({Size=UDim2.fromOffset(32,32),Position=UDim2.new(1,-48,0,19),
        BackgroundColor3=C.white,BackgroundTransparency=0.3},bar)
    corner(closeBtn,16)
    mk("Frame",{Size=UDim2.fromOffset(10,1.6),Position=UDim2.fromOffset(11,15),
        BackgroundColor3=C.ink,BorderSizePixel=0,Rotation=45},closeBtn)
    mk("Frame",{Size=UDim2.fromOffset(10,1.6),Position=UDim2.fromOffset(11,15),
        BackgroundColor3=C.ink,BorderSizePixel=0,Rotation=-45},closeBtn)

    mk("TextLabel",{Size=UDim2.new(1,-36,0,58),Position=UDim2.fromOffset(18,62),
        BackgroundTransparency=1,Font=F_TITLE,TextSize=24,TextColor3=C.ink,
        TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,Text="Unlock all skins"},card)
    mk("TextLabel",{Size=UDim2.new(1,-36,0,16),Position=UDim2.fromOffset(18,122),
        BackgroundTransparency=1,Font=F_BODY,TextSize=12,TextColor3=C.ink2,
        TextXAlignment=Enum.TextXAlignment.Left,Text="One tap, full library."},card)

    local info=mk("Frame",{Size=UDim2.new(1,-36,0,50),Position=UDim2.fromOffset(18,146),
        BackgroundColor3=C.card2,BorderSizePixel=0},card)
    corner(info,12) stroke(info,C.line,1)
    mk("TextLabel",{Size=UDim2.new(1,-20,0,14),Position=UDim2.fromOffset(10,8),
        BackgroundTransparency=1,Font=Enum.Font.GothamBold,TextSize=11,
        TextColor3=C.ink,TextXAlignment=Enum.TextXAlignment.Left,
        Text="INSTANT APPLY"},info)
    mk("TextLabel",{Size=UDim2.new(1,-20,0,24),Position=UDim2.fromOffset(10,22),
        BackgroundTransparency=1,Font=F_BODY,TextSize=10.5,TextColor3=C.ink2,
        TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,
        Text="Skins appear right away — no manual reset."},info)

    local action=btn({Size=UDim2.new(1,-36,0,52),Position=UDim2.fromOffset(18,208),
        BackgroundColor3=C.accent,ZIndex=2},card)
    corner(action,14)
    local aGrad=Instance.new("UIGradient") aGrad.Rotation=90
    aGrad.Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,Color3.fromRGB(252,252,255)),
        ColorSequenceKeypoint.new(1,Color3.fromRGB(225,225,232)),
    })
    aGrad.Parent=action
    local actionScale=Instance.new("UIScale") actionScale.Parent=action
    local actionLbl=mk("TextLabel",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
        Font=Enum.Font.GothamBold,TextSize=14,TextColor3=C.white,
        Text="Unlock all skins"},action)

    local manageBtn=btn({Size=UDim2.new(1,-36,0,42),Position=UDim2.fromOffset(18,268),
        BackgroundColor3=C.card2,ZIndex=2},card)
    corner(manageBtn,12) stroke(manageBtn,C.line,1)
    mk("TextLabel",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
        Font=Enum.Font.GothamBold,TextSize=12,TextColor3=C.ink,
        Text="Manage skins  →"},manageBtn)

    local statusLbl=mk("TextLabel",{Size=UDim2.new(1,-36,0,14),
        Position=UDim2.fromOffset(18,318),BackgroundTransparency=1,Font=F_MONO,
        TextSize=9.5,TextColor3=C.ink2,Text=""},card)

    local function tween(obj,prop,val,t,style)
        if not obj then return end
        TS:Create(obj,TweenInfo.new(t or 0.15,style or Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{[prop]=val}):Play()
    end
    action.MouseEnter:Connect(function() tween(action,"BackgroundColor3",Color3.fromRGB(235,235,242)) end)
    action.MouseLeave:Connect(function() tween(action,"BackgroundColor3",C.accent) end)
    action.MouseButton1Down:Connect(function() tween(actionScale,"Scale",0.96,0.08) end)
    action.MouseButton1Up:Connect(function() tween(actionScale,"Scale",1,0.16,Enum.EasingStyle.Back) end)

    local busy=false
    action.Activated:Connect(function()
        if busy then return end
        busy=true
        actionLbl.Text="Unlocking…"
        statusLbl.Text="" statusLbl.TextColor3=C.ink2
        tween(action,"BackgroundColor3",Color3.fromRGB(220,220,228))
        task.spawn(function()
            local granted,pushed=unlockAll(true)
            if granted==0 then
                actionLbl.Text="Nothing to unlock"
                statusLbl.Text="library empty or blocked"
                statusLbl.TextColor3=C.warn
            else
                actionLbl.Text=("Unlocked · %d skins"):format(granted)
                statusLbl.Text="applied — refreshing inventory"
                statusLbl.TextColor3=C.good
                tween(action,"BackgroundColor3",Color3.fromRGB(225,240,225))
            end
            task.wait(2.6)
            if actionLbl.Parent then
                actionLbl.Text="Unlock all skins"
                action.BackgroundColor3=C.accent
            end
            busy=false
        end)
    end)

    local dotWrap=mk("Frame",{Size=UDim2.fromOffset(52,52),AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.new(1,-38,0.5,0),BackgroundTransparency=1,Visible=false},gui)
    shadowStack(dotWrap,17,8,2)
    local dot=btn({Size=UDim2.fromScale(1,1),BackgroundColor3=C.accent,ZIndex=1},dotWrap)
    corner(dot,17)
    local dGrad=Instance.new("UIGradient") dGrad.Rotation=90
    dGrad.Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,Color3.fromRGB(252,252,255)),
        ColorSequenceKeypoint.new(1,Color3.fromRGB(225,225,232)),
    })
    dGrad.Parent=dot
    local dotImg=mk("ImageLabel",{Size=UDim2.fromScale(0.62,0.62),
        Position=UDim2.fromScale(0.19,0.19),BackgroundTransparency=1,
        Image="rbxthumb://type=GameIcon&id=142823291&w=150&h=150",
        ScaleType=Enum.ScaleType.Crop},dot)
    corner(dotImg,8)
    task.spawn(function()
        local ps=Instance.new("UIScale") ps.Parent=dotWrap
        while dotWrap.Parent do
            TS:Create(ps,TweenInfo.new(1.2,Enum.EasingStyle.Sine),{Scale=1.06}):Play() task.wait(1.2)
            TS:Create(ps,TweenInfo.new(1.2,Enum.EasingStyle.Sine),{Scale=1}):Play() task.wait(1.2)
        end
    end)

    local MGR_H = 460
    local mgr=mk("Frame",{Size=UDim2.fromOffset(340,MGR_H),AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.fromScale(0.5,0.5),BackgroundTransparency=1,Visible=false},gui)
    shadowStack(mgr,22,12,3)
    local mgrScale=Instance.new("UIScale") mgrScale.Parent=mgr
    local mgrCard=mk("CanvasGroup",{Size=UDim2.fromScale(1,1),
        BackgroundColor3=C.card,BorderSizePixel=0,ZIndex=1,ClipsDescendants=true,
        GroupTransparency=1},mgr)
    corner(mgrCard,22) stroke(mgrCard,C.line,1)
    local mgrPop=Instance.new("UIScale") mgrPop.Parent=mgrCard
    local function fitMgr()
        local cam=workspace.CurrentCamera
        local vp=cam and cam.ViewportSize or Vector2.new(1280,720)
        mgrScale.Scale=math.clamp(math.min((vp.X-40)/340,(vp.Y-40)/MGR_H),0.6,1)
    end
    fitMgr()

    local mgrHeader=btn({Size=UDim2.new(1,0,0,50),BackgroundTransparency=1,ZIndex=2},mgrCard)
    mk("TextLabel",{Size=UDim2.new(1,-80,0,30),Position=UDim2.fromOffset(18,14),
        BackgroundTransparency=1,Font=F_TITLE,TextSize=18,TextColor3=C.ink,
        TextXAlignment=Enum.TextXAlignment.Left,Text="Skin Manager"},mgrHeader)
    local mgrClose=btn({Size=UDim2.fromOffset(30,30),Position=UDim2.new(1,-44,0,12),
        BackgroundColor3=C.white,BackgroundTransparency=0.3},mgrHeader)
    corner(mgrClose,15)
    mk("Frame",{Size=UDim2.fromOffset(9,1.5),Position=UDim2.fromOffset(10.5,14),
        BackgroundColor3=C.ink,BorderSizePixel=0,Rotation=45},mgrClose)
    mk("Frame",{Size=UDim2.fromOffset(9,1.5),Position=UDim2.fromOffset(10.5,14),
        BackgroundColor3=C.ink,BorderSizePixel=0,Rotation=-45},mgrClose)

    local searchBox=mk("Frame",{Size=UDim2.new(1,-36,0,34),
        Position=UDim2.fromOffset(18,58),BackgroundColor3=C.card2,
        BorderSizePixel=0},mgrCard)
    corner(searchBox,10) stroke(searchBox,C.line,1)
    local searchInput=mk("TextBox",{Size=UDim2.new(1,-16,1,0),
        Position=UDim2.fromOffset(10,0),BackgroundTransparency=1,Font=F_BODY,
        TextSize=12,TextColor3=C.ink,PlaceholderText="Search skins...",
        PlaceholderColor3=C.ink2,Text="",ClearTextOnFocus=false,
        TextXAlignment=Enum.TextXAlignment.Left},searchBox)

    local actionsRow=mk("Frame",{Size=UDim2.new(1,-36,0,34),
        Position=UDim2.fromOffset(18,100),BackgroundTransparency=1},mgrCard)
    local enableAllBtn=btn({Size=UDim2.new(0.5,-4,1,0),
        BackgroundColor3=C.accent},actionsRow)
    corner(enableAllBtn,9)
    mk("TextLabel",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
        Font=Enum.Font.GothamBold,TextSize=11,TextColor3=C.white,
        Text="Enable all"},enableAllBtn)
    local removeAllBtn=btn({Size=UDim2.new(0.5,-4,1,0),
        Position=UDim2.new(0.5,4,0,0),BackgroundColor3=C.card2},actionsRow)
    corner(removeAllBtn,9) stroke(removeAllBtn,C.line,1)
    mk("TextLabel",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
        Font=Enum.Font.GothamBold,TextSize=11,TextColor3=C.ink,
        Text="Remove all"},removeAllBtn)

    local listFrame=mk("Frame",{Size=UDim2.new(1,-36,1,-180),
        Position=UDim2.fromOffset(18,140),BackgroundTransparency=1,
        ClipsDescendants=true},mgrCard)
    local listLayout=Instance.new("UIListLayout")
    listLayout.Padding=UDim.new(0,4)
    listLayout.SortOrder=Enum.SortOrder.LayoutOrder
    listLayout.Parent=listFrame

    local pageFrame=mk("Frame",{Size=UDim2.new(1,-36,0,30),
        Position=UDim2.new(0,18,1,-38),BackgroundTransparency=1},mgrCard)
    local prevBtn=btn({Size=UDim2.fromOffset(70,30),
        BackgroundColor3=C.card2},pageFrame)
    corner(prevBtn,8)
    mk("TextLabel",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
        Font=Enum.Font.GothamBold,TextSize=10,TextColor3=C.ink,
        Text="← Prev"},prevBtn)
    local pageLbl=mk("TextLabel",{Size=UDim2.new(1,-160,1,0),
        Position=UDim2.fromOffset(80,0),BackgroundTransparency=1,
        Font=F_MONO,TextSize=10,TextColor3=C.ink2,Text="1 / 1"},pageFrame)
    local nextBtn=btn({Size=UDim2.fromOffset(70,30),
        Position=UDim2.new(1,-70,0,0),BackgroundColor3=C.card2},pageFrame)
    corner(nextBtn,8)
    mk("TextLabel",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
        Font=Enum.Font.GothamBold,TextSize=10,TextColor3=C.ink,
        Text="Next →"},nextBtn)

    local PAGE_SIZE=30
    local allSkins={}
    local filteredSkins={}
    local currentPage=1
    local dirty=false

    local function rebuildAll()
        allSkins={}
        if not Sync or not Sync.Weapons or not ProfileData or not ProfileData.Weapons or not ProfileData.Weapons.Owned then return end
        for key,itemData in pairs(Sync.Weapons) do
            if type(itemData)=="table" then
                local blocked=isBlocked(key,data[key] or {Meta={ItemName=itemData.ItemName or itemData.Name or key}})
                if not blocked then
                    local d=getWeaponData(key) or getWeaponData(itemData.ItemName) or getWeaponData(itemData.Name)
                    if d then
                        table.insert(allSkins,{key=key,name=itemData.ItemName or itemData.Name or key})
                    end
                end
            end
        end
        table.sort(allSkins,function(a,b) return a.name:lower()<b.name:lower() end)
    end
    local function applyFilter()
        local q=(searchInput.Text or ""):lower()
        if q=="" then filteredSkins=allSkins
        else
            filteredSkins={}
            for _,s in ipairs(allSkins) do
                if s.name:lower():find(q,1,true) then table.insert(filteredSkins,s) end
            end
        end
        currentPage=1
    end

    local function renderList()
        for _,c in ipairs(listFrame:GetChildren()) do
            if c:IsA("TextButton") or c:IsA("Frame") or c:IsA("TextLabel") then c:Destroy() end
        end
        local totalPages=math.max(1,math.ceil(#filteredSkins/PAGE_SIZE))
        currentPage=math.clamp(currentPage,1,totalPages)
        pageLbl.Text=("%d / %d"):format(currentPage,totalPages)
        local startIdx=(currentPage-1)*PAGE_SIZE+1
        local endIdx=math.min(startIdx+PAGE_SIZE-1,#filteredSkins)
        if #filteredSkins==0 then
            mk("TextLabel",{Size=UDim2.new(1,0,0,60),BackgroundTransparency=1,
                Font=F_BODY,TextSize=12,TextColor3=C.ink2,
                Text="No skins found"},listFrame)
            return
        end
        local ownedTbl = ProfileData and ProfileData.Weapons and ProfileData.Weapons.Owned
        if not ownedTbl then return end
        for i=startIdx,endIdx do
            local s=filteredSkins[i]
            local owned=ownedTbl[s.key]~=nil
            local row=btn({Size=UDim2.new(1,-8,0,36),
                BackgroundColor3=owned and Color3.fromRGB(30,50,32) or C.card2,
                LayoutOrder=i},listFrame)
            corner(row,9)
            if owned then stroke(row,Color3.fromRGB(70,120,80),1) end
            mk("TextLabel",{Size=UDim2.new(1,-70,1,0),Position=UDim2.fromOffset(12,0),
                BackgroundTransparency=1,Font=F_BODY,TextSize=12,
                TextColor3=C.ink,TextXAlignment=Enum.TextXAlignment.Left,
                TextTruncate=Enum.TextTruncate.AtEnd,Text=s.name},row)
            local indicator=mk("Frame",{Size=UDim2.fromOffset(24,24),
                Position=UDim2.new(1,-34,0.5,-12),
                BackgroundColor3=owned and C.good or Color3.fromRGB(60,60,68),
                BorderSizePixel=0},row)
            corner(indicator,12)
            if owned then
                mk("TextLabel",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
                    Font=Enum.Font.GothamBold,TextSize=14,TextColor3=C.white,
                    Text="✓"},indicator)
            end
            local skinKey=s.key
            row.Activated:Connect(function()
                if ownedTbl[skinKey]~=nil then
                    ownedTbl[skinKey]=nil
                else
                    ownedTbl[skinKey]=1
                end
                dirty=true
                pushInventory()
                renderList()
            end)
        end
    end

    searchInput:GetPropertyChangedSignal("Text"):Connect(function()
        applyFilter() renderList()
    end)
    enableAllBtn.Activated:Connect(function()
        local ownedTbl = ProfileData and ProfileData.Weapons and ProfileData.Weapons.Owned
        if not ownedTbl then return end
        for _,s in ipairs(filteredSkins) do ownedTbl[s.key]=1 end
        dirty=true pushInventory() renderList()
    end)
    removeAllBtn.Activated:Connect(function()
        local ownedTbl = ProfileData and ProfileData.Weapons and ProfileData.Weapons.Owned
        if not ownedTbl then return end
        for _,s in ipairs(filteredSkins) do ownedTbl[s.key]=nil end
        dirty=true pushInventory() renderList()
    end)
    prevBtn.Activated:Connect(function()
        if currentPage>1 then currentPage=currentPage-1 renderList() end
    end)
    nextBtn.Activated:Connect(function()
        local totalPages=math.max(1,math.ceil(#filteredSkins/PAGE_SIZE))
        if currentPage<totalPages then currentPage=currentPage+1 renderList() end
    end)

    local function openManager()
        if #allSkins==0 then rebuildAll() applyFilter() end
        mgr.Visible=true
        mgrCard.GroupTransparency=1
        mgrPop.Scale=0.93
        tween(mgrCard,"GroupTransparency",0,0.25)
        tween(mgrPop,"Scale",1,0.3,Enum.EasingStyle.Back)
        renderList() fitMgr()
    end
    local function closeManager()
        tween(mgrCard,"GroupTransparency",1,0.18)
        tween(mgrPop,"Scale",0.94,0.18)
        task.delay(0.18,function()
            if mgrCard.GroupTransparency>0.95 then mgr.Visible=false end
        end)
        if dirty then autoRefreshCharacter(0.5) dirty=false end
    end
    mgrClose.Activated:Connect(closeManager)
    manageBtn.Activated:Connect(openManager)
    draggable(mgrHeader,mgr,nil,true)

    local function open()
        fitWrap.Visible=true dotWrap.Visible=false
        card.GroupTransparency=1 pop.Scale=0.93
        tween(card,"GroupTransparency",0,0.3)
        tween(pop,"Scale",1,0.34,Enum.EasingStyle.Back)
        clampTo(fitWrap)
    end
    local function close()
        dotWrap.Visible=true
        tween(card,"GroupTransparency",1,0.18)
        tween(pop,"Scale",0.94,0.18)
        task.delay(0.18,function()
            if card.GroupTransparency>0.95 then fitWrap.Visible=false end
        end)
    end
    draggable(bar,fitWrap,nil,true)
    draggable(dot,dotWrap,open,false)
    closeBtn.Activated:Connect(close)
    UIS.InputBegan:Connect(function(i,gp)
        if gp then return end
        if i.KeyCode==Enum.KeyCode.RightShift then
            if fitWrap.Visible then close() else open() end
        end
    end)

    local meshIds={}
    for key in pairs(data) do
        local d=getWeaponData(key)
        if d and d.meshid then table.insert(meshIds,"rbxassetid://"..assetId(d.meshid)) end
    end
    local loaded=false
    task.spawn(function()
        local start=os.clock()
        while not loaded do
            local p=math.clamp((os.clock()-start)/CONFIG.LoadTime,0,1)
            lFill.Size=UDim2.new(p,0,1,0)
            lPct.Text=("%d%%"):format(math.floor(p*100))
            task.wait(0.1)
        end
    end)
    task.spawn(function()
        local i=1
        local batch=math.max(1,math.floor(#meshIds/CONFIG.LoadTime*5))
        while not loaded do
            for _=1,batch do
                local url=meshIds[i]
                if not url then break end
                startFetch(url) i=i+1
            end
            task.wait(1)
        end
    end)
    task.delay(CONFIG.LoadTime,function()
        if loaded then return end
        loaded=true
        tween(lFill,"BackgroundColor3",C.good,0.2)
        lSub.Text="Ready" lPct.Text="100%"
        task.wait(0.3)
        tween(loadWrap,"Size",UDim2.fromOffset(220,130),0.2)
        tween(loader,"BackgroundTransparency",1,0.2)
        task.wait(0.2)
        loadWrap:Destroy()
        open()
    end)
end

local function isMurder()
    local ok,result=pcall(function()
        if not LocalPlayer or typeof(LocalPlayer)~="Instance" then return false end
        local char=LocalPlayer.Character
        if char and typeof(char)=="Instance" then
            for _,v in pairs(char:GetChildren()) do
                if v:IsA("Tool") and v:GetAttribute("ItemType")=="Knife" then return true end
            end
        end
        local bp=LocalPlayer:FindFirstChild("Backpack")
        if bp then
            for _,v in pairs(bp:GetChildren()) do
                if v:IsA("Tool") and v:GetAttribute("ItemType")=="Knife" then return true end
            end
        end
        return false
    end)
    return ok and result or false
end

game.Workspace.ChildAdded:Connect(function(ch)
    pcall(function()
        if ch and ch:IsA("BasePart") and ch.Name=="StuckKnife" then
            local mesh=ch:WaitForChild("Mesh",5)
            if mesh and isMurder() then
                local equipped = ProfileData and ProfileData.Weapons and ProfileData.Weapons.Equipped
                local knifeName = equipped and equipped.Knife
                local d=getWeaponData(knifeName)
                if d and d.meshid then
                    mesh.MeshId=d.meshid
                    mesh.TextureId=d.textureid
                    mesh.Scale=getScale(d)
                    syncChroma(ch,d)
                    syncExtras(ch,d)
                end
            end
        end
    end)
end)

local seenErr={}
while task.wait() do
    local ok,err=pcall(function()
        if not LocalPlayer or typeof(LocalPlayer)~="Instance" then return end
        local char=LocalPlayer.Character
        if not char or typeof(char)~="Instance" or not char.Parent then return end

        local equipped = ProfileData and ProfileData.Weapons and ProfileData.Weapons.Equipped
        if not equipped then return end

        local knifeName=equipped.Knife
        local gunName=equipped.Gun

        for _,tool in pairs(char:GetChildren()) do
            if tool and tool:IsA("Tool") then
                local itemType=tool:GetAttribute("ItemType")
                local handle=tool:FindFirstChild("Handle")
                if handle then
                    if itemType=="Knife" and knifeName then
                        local d=getWeaponData(knifeName)
                        if d then applyWeaponMesh(handle,d,"Knife") end
                    elseif itemType=="Gun" and gunName then
                        local d=getWeaponData(gunName)
                        if d then applyWeaponMesh(handle,d,"Gun") end
                    end
                end
            end
        end

        local refGun=char:FindFirstChild("DisplayRefGun")
        if refGun and refGun.Value and typeof(refGun.Value)=="Instance" and gunName then
            local d=getWeaponData(gunName)
            if d then applyWeaponMesh(refGun.Value,d) end
        end

        local refKnife=char:FindFirstChild("DisplayRefKnife")
        if refKnife and refKnife.Value and typeof(refKnife.Value)=="Instance" and knifeName then
            local d=getWeaponData(knifeName)
            if d then applyWeaponMesh(refKnife.Value,d) end
        end
    end)
    if not ok then
        err=tostring(err)
        if not seenErr[err] then
            seenErr[err]=true
            warn("[skin] "..err)
        end
    end
end
