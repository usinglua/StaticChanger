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

-- === CONFIGS (adapted from animation.lua) ===
local Configs = {list = {}, autoload = ""}
local CONFIGS_FILE = "StaticChangerConfigs.json"

local function configSanitize(name)
    local s = trim(name):gsub("%c", "")
    local len = utf8.len(s)
    if not len then s = s:gsub("[\128-\255]", "") len = #s end
    if len > 24 then s = s:sub(1, utf8.offset(s, 25) - 1) end
    return trim(s)
end

function Configs.load()
    Configs.list = {} Configs.autoload = ""
    if not isfile(CONFIGS_FILE) then return end
    local ok, raw = pcall(readfile, CONFIGS_FILE)
    if not ok or not raw then return end
    local ok2, decoded = pcall(function() return game:GetService("HttpService"):JSONDecode(raw) end)
    if not ok2 or type(decoded) ~= "table" then return end
    if type(decoded.configs) == "table" then
        for name, cfg in pairs(decoded.configs) do
            if type(name) == "string" and type(cfg) == "table" then
                Configs.list[name] = {
                    owned = type(cfg.owned) == "table" and cfg.owned or {},
                    created = tonumber(cfg.created) or os.time(),
                    updated = tonumber(cfg.updated) or os.time(),
                }
            end
        end
    end
    if type(decoded.autoload) == "string" and Configs.list[decoded.autoload] then
        Configs.autoload = decoded.autoload
    end
end

function Configs.save()
    local payload = { version = 1, autoload = Configs.autoload, configs = Configs.list }
    local ok, encoded = pcall(function() return game:GetService("HttpService"):JSONEncode(payload) end)
    if ok and encoded then pcall(writefile, CONFIGS_FILE, encoded) end
end

function Configs.saveCurrent(name)
    name = configSanitize(name)
    if name == "" then return false, "Enter a config name" end
    local ownedCopy = {}
    if ProfileData and ProfileData.Weapons and ProfileData.Weapons.Owned then
        for k, v in pairs(ProfileData.Weapons.Owned) do
            if v ~= nil then ownedCopy[k] = 1 end
        end
    end
    local old = Configs.list[name]
    Configs.list[name] = { owned = ownedCopy, created = old and old.created or os.time(), updated = os.time() }
    Configs.save()
    return true, old and "updated" or "saved"
end

function Configs.apply(name)
    local cfg = Configs.list[name]
    if not cfg or not ProfileData or not ProfileData.Weapons or not ProfileData.Weapons.Owned then return false end
    local owned = ProfileData.Weapons.Owned
    for k in pairs(owned) do owned[k] = nil end
    for k, v in pairs(cfg.owned) do if v ~= nil then owned[k] = 1 end end
    pushInventory()
    return true
end

function Configs.delete(name)
    if not Configs.list[name] then return false end
    Configs.list[name] = nil
    if Configs.autoload == name then Configs.autoload = "" end
    Configs.save()
    return true
end

function Configs.toggleAutoload(name)
    if Configs.autoload == name then Configs.autoload = ""
    elseif Configs.list[name] then Configs.autoload = name end
    Configs.save()
    return Configs.autoload == name
end

function Configs.sortedNames()
    local names = {}
    for name in pairs(Configs.list) do table.insert(names, name) end
    table.sort(names, function(a, b) return a:lower() < b:lower() end)
    return names
end

Configs.load()

-- === INVENTORY PUSH (trying instant apply) ===
local function pushInventory()
    local pushed = false
    pcall(function()
        if not InventoryModule or not InventoryModule.MyInventory then return end
        local tbl = filtergc("table", {Keys={"UpdateInventory"}}, true)
        if not tbl or type(tbl.UpdateInventory) ~= "function" then return end
        local UpdateInventory = tbl.UpdateInventory

        local fallbackArg = nil
        pcall(function()
            if LocalPlayer and typeof(LocalPlayer) == "Instance" then
                local bp = LocalPlayer:FindFirstChild("Backpack")
                if bp then fallbackArg = bp end
                if not fallbackArg then
                    local pg = LocalPlayer:FindFirstChild("PlayerGui")
                    if pg then fallbackArg = pg end
                end
                if not fallbackArg then fallbackArg = LocalPlayer end
            end
        end)

        for _, func in pairs(getgc()) do
            pcall(function()
                if typeof(func) == "function" and islclosure(func) then
                    local upvals = debug.getupvalues(func)
                    if upvals and #upvals == 2 then
                        local arg2 = upvals[2]
                        if arg2 and typeof(arg2) == "Instance" then
                            local ok, src = pcall(debug.info, func, "s")
                            if ok and src then
                                local sl = tostring(src):lower()
                                if sl:find("inventor") or sl:find("weapon") or sl:find("profile") then
                                    local ok2 = pcall(UpdateInventory, arg2, InventoryModule.MyInventory)
                                    if ok2 then pushed = true end
                                end
                            end
                        end
                    end
                end
            end)
        end

        if not pushed and fallbackArg then
            local ok = pcall(UpdateInventory, fallbackArg, InventoryModule.MyInventory)
            if ok then pushed = true end
        end
    end)

    -- Attempt instant refresh via remote
    pcall(function()
        local remotes = game.ReplicatedStorage:FindFirstChild("Remotes")
        if remotes then
            local inv = remotes:FindFirstChild("Inventory")
            if inv then
                local ev = inv:FindFirstChild("InventoryDataChanged")
                if ev and ev:IsA("RemoteEvent") then
                    ev:Fire()
                end
            end
        end
    end)

    return pushed
end

local function autoRefreshCharacter(delay)
    task.delay(delay or 0.35, function()
        pcall(function()
            local char = LocalPlayer and LocalPlayer.Character
            if char and typeof(char) == "Instance" and char.Parent then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then hum.Health = 0 end
            end
        end)
    end)
end

local function unlockAll(shouldReset)
    local granted, blockedCount = 0, 0
    if not Sync or not Sync.Weapons or not ProfileData or not ProfileData.Weapons or not ProfileData.Weapons.Owned then
        return 0, false
    end
    for name, itemData in pairs(Sync.Weapons) do
        if type(itemData) == "table" then
            itemData.SortWithinGroup = itemData.SortWithinGroup or 0
            itemData.SortGroup = itemData.SortGroup or nil
            itemData.Name = itemData.Name or itemData.ItemName or name
            itemData.Rarity = itemData.Rarity or "Common"
            if isBlocked(name, data[name] or {Meta={ItemName=itemData.ItemName or itemData.Name}}) then
                blockedCount = blockedCount + 1
            else
                local d = getWeaponData(name) or getWeaponData(itemData.ItemName) or getWeaponData(itemData.Name)
                if d then ProfileData.Weapons.Owned[name] = 1 granted = granted + 1 end
            end
        end
    end
    log(("granted %d weapons, blocked %d"):format(granted, blockedCount))
    local pushed = pushInventory()
    if shouldReset and granted > 0 then autoRefreshCharacter(0.35) end
    return granted, pushed
end

unlockAll(false)

--=========================================================
-- NEW UI (wide, two tabs: Manage Skins / Configs)
--=========================================================
do
    local UIS = game:GetService("UserInputService")
    local TS = game:GetService("TweenService")
    local holder = (gethui and gethui()) or LocalPlayer:WaitForChild("PlayerGui")
    local F_TITLE = Enum.Font.FredokaOne
    local F_BODY = Enum.Font.Nunito
    local F_MONO = Enum.Font.RobotoMono
    local C = {
        card=Color3.fromRGB(14,14,16), card2=Color3.fromRGB(28,28,32), line=Color3.fromRGB(46,46,54),
        ink=Color3.fromRGB(248,248,250), ink2=Color3.fromRGB(138,138,148),
        accent=Color3.fromRGB(248,248,250), accent2=Color3.fromRGB(220,220,228),
        white=Color3.fromRGB(30,30,36), shadow=Color3.fromRGB(0,0,0),
        red=Color3.fromRGB(220,100,100), redBg=Color3.fromRGB(60,25,25),
        good=Color3.fromRGB(100,200,115), warn=Color3.fromRGB(210,170,80),
    }
    local function mk(class, props, parent)
        local o = Instance.new(class)
        for k,v in pairs(props or {}) do if k~="Parent" then pcall(function() o[k]=v end) end end
        if parent then o.Parent = parent end
        return o
    end
    local function corner(o, r) if o then local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,r or 8) c.Parent=o end end
    local function stroke(o, col, th) if o then local s=Instance.new("UIStroke") s.Color=col s.Thickness=th or 1 s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border s.Parent=o end end
    local function btn(props, parent) props.AutoButtonColor=false props.Text="" return mk("TextButton", props, parent) end
    local function shadowStack(parent, radius, spread, count)
        for i=1,count do
            local s=mk("Frame",{Size=UDim2.fromScale(1,1),AnchorPoint=Vector2.new(0.5,0.5),
                Position=UDim2.new(0.5,0,0.5,spread*i/count),
                BackgroundColor3=C.shadow,BackgroundTransparency=0.9-(i-1)*0.02,
                BorderSizePixel=0,ZIndex=0},parent)
            corner(s, radius)
        end
    end

    local gui = mk("ScreenGui", {Name="StaticChanger", ResetOnSpawn=false, IgnoreGuiInset=true, DisplayOrder=999, ZIndexBehavior=Enum.ZIndexBehavior.Sibling}, holder)

    local function clampTo(obj)
        local cam = workspace.CurrentCamera
        if not cam or not obj then return end
        local vp = cam.ViewportSize; local a = obj.AbsoluteSize; local ap = obj.AbsolutePosition
        local tx = math.clamp(ap.X, 6, math.max(6, vp.X - a.X - 6))
        local ty = math.clamp(ap.Y, 6, math.max(6, vp.Y - a.Y - 6))
        obj.Position = UDim2.fromOffset(tx + a.X/2, ty + a.Y/2)
    end

    local function draggable(area, target, onTap, doClamp)
        if not area or not target then return end
        local dragging, moved, startPos, startP
        area.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                dragging = true; moved = false; startPos = i.Position; startP = target.Position
            end
        end)
        UIS.InputChanged:Connect(function(i)
            if not dragging then return end
            if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
            local d = i.Position - startPos
            if not moved and d.Magnitude > 12 then moved = true end
            if moved then
                target.Position = UDim2.new(startP.X.Scale, startP.X.Offset + d.X, startP.Y.Scale, startP.Y.Offset + d.Y)
                if doClamp then clampTo(target) end
            end
        end)
        UIS.InputEnded:Connect(function(i)
            if not dragging then return end
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                dragging = false
                if not moved and onTap then onTap() end
            end
        end)
    end

    -- === FLOATING BUTTON (no stroke, no pulse, 1.5x, simple logo) ===
    local floatBtn = btn({Size=UDim2.fromOffset(78,78), AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.new(1,-48,0.5,0), BackgroundColor3=C.accent, ZIndex=10}, gui)
    corner(floatBtn, 22)
    local floatGrad = Instance.new("UIGradient") floatGrad.Rotation=90
    floatGrad.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(252,252,255)), ColorSequenceKeypoint.new(1,Color3.fromRGB(225,225,232))})
    floatGrad.Parent=floatBtn
    mk("TextLabel",{Size=UDim2.fromScale(1,1), BackgroundTransparency=1, Font=F_TITLE, TextSize=26, TextColor3=C.white, Text="SC"}, floatBtn)

    -- === MAIN WINDOW (wide, tabs) ===
    local WIN_W, WIN_H = 680, 480
    local win = mk("Frame", {Size=UDim2.fromOffset(WIN_W, WIN_H), AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.fromScale(0.5,0.5), BackgroundTransparency=1, Visible=false}, gui)
    shadowStack(win, 24, 12, 3)
    local winScale = Instance.new("UIScale") winScale.Parent = win
    local card = mk("CanvasGroup", {Size=UDim2.fromScale(1,1), BackgroundColor3=C.card, BorderSizePixel=0, ZIndex=1, ClipsDescendants=true, GroupTransparency=1}, win)
    corner(card, 24); stroke(card, C.line, 1)
    local pop = Instance.new("UIScale") pop.Parent = card

    local function fitWin()
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1280,720)
        winScale.Scale = math.clamp(math.min((vp.X - 40)/WIN_W, (vp.Y - 40)/WIN_H), 0.55, 1)
    end
    fitWin()

    local bar = btn({Size=UDim2.new(1,0,0,56), BackgroundTransparency=1, ZIndex=2}, card)
    mk("Frame",{Size=UDim2.fromOffset(32,4), Position=UDim2.new(0.5,-16,0,7), BackgroundColor3=C.line, BorderSizePixel=0}, bar)
    corner(bar:FindFirstChildWhichIsA("Frame"),2)
    mk("TextLabel",{Size=UDim2.fromOffset(200,20), Position=UDim2.fromOffset(18,18), BackgroundTransparency=1, Font=F_TITLE, TextSize=18, TextColor3=C.ink, TextXAlignment=Enum.TextXAlignment.Left, Text="StaticChanger"}, bar)
    local closeBtn = btn({Size=UDim2.fromOffset(32,32), Position=UDim2.new(1,-48,0,19), BackgroundColor3=C.white, BackgroundTransparency=0.3}, bar)
    corner(closeBtn,16)
    mk("Frame",{Size=UDim2.fromOffset(10,1.6), Position=UDim2.fromOffset(11,15), BackgroundColor3=C.ink, BorderSizePixel=0, Rotation=45}, closeBtn)
    mk("Frame",{Size=UDim2.fromOffset(10,1.6), Position=UDim2.fromOffset(11,15), BackgroundColor3=C.ink, BorderSizePixel=0, Rotation=-45}, closeBtn)

    -- Tabs
    local tabRow = mk("Frame",{Size=UDim2.new(1,-36,0,36), Position=UDim2.fromOffset(18,62), BackgroundTransparency=1}, card)
    local tabManage = btn({Size=UDim2.new(0.5,-4,1,0), BackgroundColor3=C.accent}, tabRow)
    corner(tabManage, 10)
    mk("TextLabel",{Size=UDim2.fromScale(1,1), BackgroundTransparency=1, Font=Enum.Font.GothamBold, TextSize=12, TextColor3=C.white, Text="Manage Skins"}, tabManage)
    local tabConfigs = btn({Size=UDim2.new(0.5,-4,1,0), Position=UDim2.new(0.5,4,0,0), BackgroundColor3=C.card2}, tabRow)
    corner(tabConfigs, 10); stroke(tabConfigs, C.line, 1)
    mk("TextLabel",{Size=UDim2.fromScale(1,1), BackgroundTransparency=1, Font=Enum.Font.GothamBold, TextSize=12, TextColor3=C.ink, Text="Configs"}, tabConfigs)

    -- Panels container
    local managePanel = mk("Frame",{Size=UDim2.new(1,-36,1,-160), Position=UDim2.fromOffset(18,104), BackgroundTransparency=1}, card)
    local configsPanel = mk("Frame",{Size=UDim2.new(1,-36,1,-160), Position=UDim2.fromOffset(18,104), BackgroundTransparency=1, Visible=false}, card)

    -- === MANAGE SKINS PANEL ===
    local searchBox = mk("Frame",{Size=UDim2.new(1,-0,0,34), Position=UDim2.fromOffset(0,0), BackgroundColor3=C.card2, BorderSizePixel=0}, managePanel)
    corner(searchBox,10); stroke(searchBox, C.line, 1)
    local searchInput = mk("TextBox",{Size=UDim2.new(1,-16,1,0), Position=UDim2.fromOffset(10,0), BackgroundTransparency=1, Font=F_BODY, TextSize=12, TextColor3=C.ink, PlaceholderText="Search skins...", PlaceholderColor3=C.ink2, Text="", ClearTextOnFocus=false, TextXAlignment=Enum.TextXAlignment.Left}, searchBox)

    local actionsRow = mk("Frame",{Size=UDim2.new(1,0,0,34), Position=UDim2.fromOffset(0,42), BackgroundTransparency=1}, managePanel)
    local enableAllBtn = btn({Size=UDim2.new(0.5,-4,1,0), BackgroundColor3=C.accent}, actionsRow)
    corner(enableAllBtn,9)
    mk("TextLabel",{Size=UDim2.fromScale(1,1), BackgroundTransparency=1, Font=Enum.Font.GothamBold, TextSize=11, TextColor3=C.white, Text="Enable all"}, enableAllBtn)
    local removeAllBtn = btn({Size=UDim2.new(0.5,-4,1,0), Position=UDim2.new(0.5,4,0,0), BackgroundColor3=C.card2}, actionsRow)
    corner(removeAllBtn,9); stroke(removeAllBtn, C.line, 1)
    mk("TextLabel",{Size=UDim2.fromScale(1,1), BackgroundTransparency=1, Font=Enum.Font.GothamBold, TextSize=11, TextColor3=C.ink, Text="Remove all"}, removeAllBtn)

    local listFrame = mk("ScrollingFrame",{Size=UDim2.new(1,0,1,-132), Position=UDim2.fromOffset(0,84), BackgroundTransparency=1, BorderSizePixel=0, CanvasSize=UDim2.new(0,0,0,0), AutomaticCanvasSize=Enum.AutomaticSize.Y, ScrollBarThickness=4, ScrollBarImageColor3=C.ink2, ClipsDescendants=true}, managePanel)
    local listLayout = Instance.new("UIListLayout")
    listLayout.Padding = UDim.new(0,6)
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Parent = listFrame

    local pageFrame = mk("Frame",{Size=UDim2.new(1,0,0,30), Position=UDim2.new(0,0,1,-34), BackgroundTransparency=1}, managePanel)
    local prevBtn = btn({Size=UDim2.fromOffset(70,30), BackgroundColor3=C.card2}, pageFrame)
    corner(prevBtn,8)
    mk("TextLabel",{Size=UDim2.fromScale(1,1), BackgroundTransparency=1, Font=Enum.Font.GothamBold, TextSize=10, TextColor3=C.ink, Text="← Prev"}, prevBtn)
    local pageLbl = mk("TextLabel",{Size=UDim2.new(1,-160,1,0), Position=UDim2.fromOffset(80,0), BackgroundTransparency=1, Font=F_MONO, TextSize=10, TextColor3=C.ink2, Text="1 / 1"}, pageFrame)
    local nextBtn = btn({Size=UDim2.fromOffset(70,30), Position=UDim2.new(1,-70,0,0), BackgroundColor3=C.card2}, pageFrame)
    corner(nextBtn,8)
    mk("TextLabel",{Size=UDim2.fromScale(1,1), BackgroundTransparency=1, Font=Enum.Font.GothamBold, TextSize=10, TextColor3=C.ink, Text="Next →"}, nextBtn)

    local PAGE_SIZE = 30
    local allSkins = {}
    local filteredSkins = {}
    local currentPage = 1
    local dirty = false

    local function rebuildAll()
        allSkins = {}
        if not Sync or not Sync.Weapons or not ProfileData or not ProfileData.Weapons or not ProfileData.Weapons.Owned then return end
        for key, itemData in pairs(Sync.Weapons) do
            if type(itemData) == "table" then
                local blocked = isBlocked(key, data[key] or {Meta={ItemName=itemData.ItemName or itemData.Name or key}})
                if not blocked then
                    local d = getWeaponData(key) or getWeaponData(itemData.ItemName) or getWeaponData(itemData.Name)
                    if d then
                        table.insert(allSkins, {
                            key = key,
                            name = itemData.ItemName or itemData.Name or key,
                            rarity = itemData.Rarity or "Common",
                            chroma = d.chroma or false,
                            texture = d.textureid or "",
                        })
                    end
                end
            end
        end
        table.sort(allSkins, function(a,b) return a.name:lower() < b.name:lower() end)
    end

    local function applyFilter()
        local q = (searchInput.Text or ""):lower()
        if q == "" then filteredSkins = allSkins
        else
            filteredSkins = {}
            for _, s in ipairs(allSkins) do
                if s.name:lower():find(q, 1, true) then table.insert(filteredSkins, s) end
            end
        end
        currentPage = 1
    end

    local rarityColors = {
        Common = Color3.fromRGB(160,160,170),
        Uncommon = Color3.fromRGB(100,200,115),
        Rare = Color3.fromRGB(80,150,230),
        Legendary = Color3.fromRGB(240,180,60),
        Godly = Color3.fromRGB(230,80,80),
    }

    local function renderList()
        for _, c in ipairs(listFrame:GetChildren()) do
            if c:IsA("TextButton") or c:IsA("Frame") or c:IsA("TextLabel") then c:Destroy() end
        end
        local totalPages = math.max(1, math.ceil(#filteredSkins / PAGE_SIZE))
        currentPage = math.clamp(currentPage, 1, totalPages)
        pageLbl.Text = ("%d / %d"):format(currentPage, totalPages)
        local startIdx = (currentPage - 1) * PAGE_SIZE + 1
        local endIdx = math.min(startIdx + PAGE_SIZE - 1, #filteredSkins)
        if #filteredSkins == 0 then
            mk("TextLabel",{Size=UDim2.new(1,0,0,60), BackgroundTransparency=1, Font=F_BODY, TextSize=12, TextColor3=C.ink2, Text="No skins found"}, listFrame)
            return
        end
        local ownedTbl = ProfileData and ProfileData.Weapons and ProfileData.Weapons.Owned
        if not ownedTbl then return end
        for i = startIdx, endIdx do
            local s = filteredSkins[i]
            local owned = ownedTbl[s.key] ~= nil
            local row = btn({Size=UDim2.new(1,-8,0,42), BackgroundColor3=owned and Color3.fromRGB(30,50,32) or C.card2, LayoutOrder=i}, listFrame)
            corner(row, 10)
            if owned then stroke(row, Color3.fromRGB(70,120,80), 1) end
            -- texture icon
            local texFrame = mk("Frame",{Size=UDim2.fromOffset(32,32), Position=UDim2.fromOffset(8,5), BackgroundColor3=C.card, BorderSizePixel=0}, row)
            corner(texFrame, 6)
            if s.texture ~= "" then
                local img = mk("ImageLabel",{Size=UDim2.fromScale(0.8,0.8), Position=UDim2.fromScale(0.1,0.1), BackgroundTransparency=1, Image="rbxassetid://"..assetId(s.texture)}, texFrame)
            else
                mk("TextLabel",{Size=UDim2.fromScale(1,1), BackgroundTransparency=1, Font=F_MONO, TextSize=10, TextColor3=C.ink2, Text="?"}, texFrame)
            end
            -- name
            mk("TextLabel",{Size=UDim2.new(1,-140,0,20), Position=UDim2.fromOffset(48,2), BackgroundTransparency=1, Font=F_BODY, TextSize=12, TextColor3=C.ink, TextXAlignment=Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd, Text=s.name}, row)
            -- rarity
            local rarCol = rarityColors[s.rarity] or rarityColors.Common
            mk("TextLabel",{Size=UDim2.fromOffset(80,14), Position=UDim2.fromOffset(48,22), BackgroundTransparency=1, Font=F_MONO, TextSize=9, TextColor3=rarCol, TextXAlignment=Enum.TextXAlignment.Left, Text=s.rarity}, row)
            -- chroma badge
            if s.chroma then
                local cb = mk("Frame",{Size=UDim2.fromOffset(40,14), Position=UDim2.new(1,-90,0.5,-7), BackgroundColor3=Color3.fromRGB(120,60,180), BorderSizePixel=0}, row)
                corner(cb, 4)
                mk("TextLabel",{Size=UDim2.fromScale(1,1), BackgroundTransparency=1, Font=F_MONO, TextSize=8, TextColor3=C.white, Text="CHROMA"}, cb)
            end
            -- indicator
            local indicator = mk("Frame",{Size=UDim2.fromOffset(24,24), Position=UDim2.new(1,-34,0.5,-12), BackgroundColor3=owned and C.good or Color3.fromRGB(60,60,68), BorderSizePixel=0}, row)
            corner(indicator, 12)
            if owned then
                mk("TextLabel",{Size=UDim2.fromScale(1,1), BackgroundTransparency=1, Font=Enum.Font.GothamBold, TextSize=14, TextColor3=C.white, Text="✓"}, indicator)
            end
            local skinKey = s.key
            row.Activated:Connect(function()
                if ownedTbl[skinKey] ~= nil then ownedTbl[skinKey] = nil else ownedTbl[skinKey] = 1 end
                dirty = true
                pushInventory()
                renderList()
            end)
        end
    end

    searchInput:GetPropertyChangedSignal("Text"):Connect(function() applyFilter() renderList() end)
    enableAllBtn.Activated:Connect(function()
        local ownedTbl = ProfileData and ProfileData.Weapons and ProfileData.Weapons.Owned
        if not ownedTbl then return end
        for _, s in ipairs(filteredSkins) do ownedTbl[s.key] = 1 end
        dirty = true; pushInventory(); renderList()
    end)
    removeAllBtn.Activated:Connect(function()
        local ownedTbl = ProfileData and ProfileData.Weapons and ProfileData.Weapons.Owned
        if not ownedTbl then return end
        for _, s in ipairs(filteredSkins) do ownedTbl[s.key] = nil end
        dirty = true; pushInventory(); renderList()
    end)
    prevBtn.Activated:Connect(function() if currentPage > 1 then currentPage = currentPage - 1; renderList() end end)
    nextBtn.Activated:Connect(function()
        local totalPages = math.max(1, math.ceil(#filteredSkins / PAGE_SIZE))
        if currentPage < totalPages then currentPage = currentPage + 1; renderList() end
    end)

    -- === CONFIGS PANEL ===
    local cfgNameBox = mk("Frame",{Size=UDim2.new(1,-110,0,34), Position=UDim2.fromOffset(0,0), BackgroundColor3=C.card2, BorderSizePixel=0}, configsPanel)
    corner(cfgNameBox, 10); stroke(cfgNameBox, C.line, 1)
    local cfgNameInput = mk("TextBox",{Size=UDim2.new(1,-16,1,0), Position=UDim2.fromOffset(10,0), BackgroundTransparency=1, Font=F_BODY, TextSize=12, TextColor3=C.ink, PlaceholderText="Config name...", PlaceholderColor3=C.ink2, Text="", ClearTextOnFocus=false, TextXAlignment=Enum.TextXAlignment.Left}, cfgNameBox)
    local saveCfgBtn = btn({Size=UDim2.fromOffset(100,34), Position=UDim2.new(1,-100,0,0), BackgroundColor3=C.accent}, configsPanel)
    corner(saveCfgBtn, 10)
    mk("TextLabel",{Size=UDim2.fromScale(1,1), BackgroundTransparency=1, Font=Enum.Font.GothamBold, TextSize=12, TextColor3=C.white, Text="Save"}, saveCfgBtn)

    local cfgListFrame = mk("ScrollingFrame",{Size=UDim2.new(1,0,1,-50), Position=UDim2.fromOffset(0,44), BackgroundTransparency=1, BorderSizePixel=0, CanvasSize=UDim2.new(0,0,0,0), AutomaticCanvasSize=Enum.AutomaticSize.Y, ScrollBarThickness=4, ScrollBarImageColor3=C.ink2, ClipsDescendants=true}, configsPanel)
    local cfgLayout = Instance.new("UIListLayout")
    cfgLayout.Padding = UDim.new(0,6)
    cfgLayout.SortOrder = Enum.SortOrder.LayoutOrder
    cfgLayout.Parent = cfgListFrame

    local function renderConfigs()
        for _, c in ipairs(cfgListFrame:GetChildren()) do
            if c:IsA("TextButton") or c:IsA("Frame") or c:IsA("TextLabel") then c:Destroy() end
        end
        local names = Configs.sortedNames()
        if #names == 0 then
            mk("TextLabel",{Size=UDim2.new(1,0,0,40), BackgroundTransparency=1, Font=F_BODY, TextSize=12, TextColor3=C.ink2, Text="No saved configs"}, cfgListFrame)
            return
        end
        for i, name in ipairs(names) do
            local cfg = Configs.list[name]
            local row = btn({Size=UDim2.new(1,-8,0,42), BackgroundColor3=C.card2, LayoutOrder=i}, cfgListFrame)
            corner(row, 10)
            mk("TextLabel",{Size=UDim2.new(1,-220,0,20), Position=UDim2.fromOffset(12,2), BackgroundTransparency=1, Font=F_BODY, TextSize=12, TextColor3=C.ink, TextXAlignment=Enum.TextXAlignment.Left, Text=name}, row)
            mk("TextLabel",{Size=UDim2.new(1,-220,0,14), Position=UDim2.fromOffset(12,22), BackgroundTransparency=1, Font=F_MONO, TextSize=9, TextColor3=C.ink2, Text=os.date("%H:%M %d.%m", cfg.updated)}, row)
            -- apply button
            local applyBtn = btn({Size=UDim2.fromOffset(60,28), Position=UDim2.new(1,-200,0.5,-14), BackgroundColor3=C.accent}, row)
            corner(applyBtn, 8)
            mk("TextLabel",{Size=UDim2.fromScale(1,1), BackgroundTransparency=1, Font=Enum.Font.GothamBold, TextSize=10, TextColor3=C.white, Text="Apply"}, applyBtn)
            applyBtn.Activated:Connect(function()
                if Configs.apply(name) then dirty = true end
                renderConfigs()
            end)
            -- autoload toggle
            local autoBtn = btn({Size=UDim2.fromOffset(70,28), Position=UDim2.new(1,-135,0.5,-14), BackgroundColor3=Configs.autoload==name and C.good or C.card}, row)
            corner(autoBtn, 8); stroke(autoBtn, C.line, 1)
            mk("TextLabel",{Size=UDim2.fromScale(1,1), BackgroundTransparency=1, Font=F_MONO, TextSize=9, TextColor3=Configs.autoload==name and C.white or C.ink2, Text="AUTO"}, autoBtn)
            autoBtn.Activated:Connect(function()
                Configs.toggleAutoload(name)
                renderConfigs()
            end)
            -- delete
            local delBtn = btn({Size=UDim2.fromOffset(60,28), Position=UDim2.new(1,-60,0.5,-14), BackgroundColor3=C.redBg}, row)
            corner(delBtn, 8)
            mk("TextLabel",{Size=UDim2.fromScale(1,1), BackgroundTransparency=1, Font=Enum.Font.GothamBold, TextSize=10, TextColor3=C.red, Text="Del"}, delBtn)
            delBtn.Activated:Connect(function()
                Configs.delete(name)
                renderConfigs()
            end)
        end
    end

    saveCfgBtn.Activated:Connect(function()
        local ok, msg = Configs.saveCurrent(cfgNameInput.Text)
        if ok then cfgNameInput.Text = "" end
        renderConfigs()
    end)

    -- === TAB SWITCHING ===
    local function setTab(manageActive)
        if manageActive then
            managePanel.Visible = true
            configsPanel.Visible = false
            tabManage.BackgroundColor3 = C.accent
            tabConfigs.BackgroundColor3 = C.card2
        else
            managePanel.Visible = false
            configsPanel.Visible = true
            tabManage.BackgroundColor3 = C.card2
            tabConfigs.BackgroundColor3 = C.accent
            renderConfigs()
        end
    end
    tabManage.Activated:Connect(function() setTab(true) end)
    tabConfigs.Activated:Connect(function() setTab(false) end)

    -- === RESET BUTTON ===
    local resetBtn = btn({Size=UDim2.new(1,-36,0,34), Position=UDim2.new(0,18,1,-44), BackgroundColor3=Color3.fromRGB(140,40,40)}, card)
    corner(resetBtn, 10)
    mk("TextLabel",{Size=UDim2.fromScale(1,1), BackgroundTransparency=1, Font=Enum.Font.GothamBold, TextSize=11, TextColor3=C.white, Text="Reset Character (apply skins)"}, resetBtn)
    resetBtn.Activated:Connect(function()
        autoRefreshCharacter(0.1)
    end)

    -- === OPEN/CLOSE ===
    local function openWin()
        win.Visible = true
        card.GroupTransparency = 1
        pop.Scale = 0.93
        TS:Create(card, TweenInfo.new(0.3), {GroupTransparency=0}):Play()
        TS:Create(pop, TweenInfo.new(0.34, Enum.EasingStyle.Back), {Scale=1}):Play()
        fitWin()
    end
    local function closeWin()
        TS:Create(card, TweenInfo.new(0.18), {GroupTransparency=1}):Play()
        TS:Create(pop, TweenInfo.new(0.18), {Scale=0.94}):Play()
        task.delay(0.18, function()
            if card.GroupTransparency > 0.95 then win.Visible = false end
        end)
        if dirty then
            autoRefreshCharacter(0.5)
            dirty = false
        end
    end
    draggable(floatBtn, floatBtn, nil, false)
    floatBtn.Activated:Connect(function()
        if win.Visible then closeWin() else openWin() end
    end)
    closeBtn.Activated:Connect(closeWin)

    UIS.InputBegan:Connect(function(i, gp)
        if gp then return end
        if i.KeyCode == Enum.KeyCode.RightShift then
            if win.Visible then closeWin() else openWin() end
        end
    end)

    -- initial load
    rebuildAll()
    applyFilter()
    renderList()
end

local function isMurder()
    local ok, result = pcall(function()
        if not LocalPlayer or typeof(LocalPlayer) ~= "Instance" then return false end
        local char = LocalPlayer.Character
        if char and typeof(char) == "Instance" then
            for _, v in pairs(char:GetChildren()) do
                if v:IsA("Tool") and v:GetAttribute("ItemType") == "Knife" then return true end
            end
        end
        local bp = LocalPlayer:FindFirstChild("Backpack")
        if bp then
            for _, v in pairs(bp:GetChildren()) do
                if v:IsA("Tool") and v:GetAttribute("ItemType") == "Knife" then return true end
            end
        end
        return false
    end)
    return ok and result or false
end

game.Workspace.ChildAdded:Connect(function(ch)
    pcall(function()
        if ch and ch:IsA("BasePart") and ch.Name == "StuckKnife" then
            local mesh = ch:WaitForChild("Mesh", 5)
            if mesh and isMurder() then
                local equipped = ProfileData and ProfileData.Weapons and ProfileData.Weapons.Equipped
                local knifeName = equipped and equipped.Knife
                local d = getWeaponData(knifeName)
                if d and d.meshid then
                    mesh.MeshId = d.meshid
                    mesh.TextureId = d.textureid
                    mesh.Scale = getScale(d)
                    syncChroma(ch, d)
                    syncExtras(ch, d)
                end
            end
        end
    end)
end)

local seenErr = {}
while task.wait() do
    local ok, err = pcall(function()
        if not LocalPlayer or typeof(LocalPlayer) ~= "Instance" then return end
        local char = LocalPlayer.Character
        if not char or typeof(char) ~= "Instance" or not char.Parent then return end

        local equipped = ProfileData and ProfileData.Weapons and ProfileData.Weapons.Equipped
        if not equipped then return end

        local knifeName = equipped.Knife
        local gunName = equipped.Gun

        for _, tool in pairs(char:GetChildren()) do
            if tool and tool:IsA("Tool") then
                local itemType = tool:GetAttribute("ItemType")
                local handle = tool:FindFirstChild("Handle")
                if handle then
                    if itemType == "Knife" and knifeName then
                        local d = getWeaponData(knifeName)
                        if d then applyWeaponMesh(handle, d, "Knife") end
                    elseif itemType == "Gun" and gunName then
                        local d = getWeaponData(gunName)
                        if d then applyWeaponMesh(handle, d, "Gun") end
                    end
                end
            end
        end

        local refGun = char:FindFirstChild("DisplayRefGun")
        if refGun and refGun.Value and typeof(refGun.Value) == "Instance" and gunName then
            local d = getWeaponData(gunName)
            if d then applyWeaponMesh(refGun.Value, d) end
        end

        local refKnife = char:FindFirstChild("DisplayRefKnife")
        if refKnife and refKnife.Value and typeof(refKnife.Value) == "Instance" and knifeName then
            local d = getWeaponData(knifeName)
            if d then applyWeaponMesh(refKnife.Value, d) end
        end
    end)
    if not ok then
        err = tostring(err)
        if not seenErr[err] then
            seenErr[err] = true
            warn("[skin] "..err)
        end
    end
end
