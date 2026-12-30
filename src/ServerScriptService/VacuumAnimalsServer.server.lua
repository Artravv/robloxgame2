-- VacuumAnimalsServer: authoritative animal catching, economy, pens and persistence
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local ServerStorage = game:GetService("ServerStorage")

local REMOTE_FOLDER = "VacuumAnimalsRemotes"
local remotes = ReplicatedStorage:FindFirstChild(REMOTE_FOLDER) or Instance.new("Folder")
remotes.Name = REMOTE_FOLDER
remotes.Parent = ReplicatedStorage
local function getRemote(name)
    local event = remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
    event.Name = name
    event.Parent = remotes
    return event
end
local Catch = getRemote("Catch")
local Upgrade = getRemote("Upgrade")
local Progress = getRemote("Progress")
local Sync = getRemote("Sync")

local LEVELS = {
    {name="Pocket Vacuum", range=42, duration=2.0, cost=0, color=Color3.fromRGB(56,184,218), accent=Color3.fromRGB(220,249,255), material=Enum.Material.SmoothPlastic},
    {name="Copper Vacuum", range=52, duration=1.8, cost=75, color=Color3.fromRGB(203,112,54), accent=Color3.fromRGB(255,201,112), material=Enum.Material.Metal},
    {name="Turbo Vacuum", range=64, duration=1.6, cost=220, color=Color3.fromRGB(129,76,220), accent=Color3.fromRGB(222,133,255), material=Enum.Material.Metal},
    {name="Neon Vacuum", range=78, duration=1.4, cost=520, color=Color3.fromRGB(47,184,132), accent=Color3.fromRGB(141,255,194), material=Enum.Material.Neon},
    {name="Crystal Vacuum", range=94, duration=1.2, cost=1200, color=Color3.fromRGB(82,174,225), accent=Color3.fromRGB(226,250,255), material=Enum.Material.Glass},
    {name="Galaxy Vacuum", range=112, duration=1.05, cost=2800, color=Color3.fromRGB(77,65,161), accent=Color3.fromRGB(255,105,203), material=Enum.Material.Metal},
    {name="Quantum Vacuum", range=132, duration=0.9, cost=6800, color=Color3.fromRGB(47,56,66), accent=Color3.fromRGB(144,255,74), material=Enum.Material.Metal},
    {name="Rainbow Vacuum", range=155, duration=0.75, cost=16000, color=Color3.fromRGB(239,92,139), accent=Color3.fromRGB(93,243,235), material=Enum.Material.Neon},
}
local ANIMALS = {
    {name="Bunny", rarity="Common", rate=1, weight=48, scale=0.78, color=Color3.fromRGB(238,226,205), accent=Color3.fromRGB(245,134,170), ears="long"},
    {name="Fox", rarity="Uncommon", rate=3, weight=30, scale=0.70, color=Color3.fromRGB(226,112,48), accent=Color3.fromRGB(255,215,132), ears="point"},
    {name="Deer", rarity="Rare", rate=7, weight=16, scale=0.80, color=Color3.fromRGB(150,103,64), accent=Color3.fromRGB(245,229,201), ears="antler"},
    {name="Dragon", rarity="Epic", rate=15, weight=6, scale=0.70, color=Color3.fromRGB(117,76,210), accent=Color3.fromRGB(80,224,205), ears="wing"},
}
local animalByName = {}
for _,kind in ipairs(ANIMALS) do animalByName[kind.name] = kind end

local store
local storeReady = pcall(function() store = DataStoreService:GetDataStore("VacuumAnimals_v1") end)
if not storeReady then warn("Vacuum Animals: DataStore unavailable; this session still works, but progress will not persist.") end

local map = workspace:FindFirstChild("VacuumAnimalsMap")
local animalTemplates = ServerStorage:FindFirstChild("VacuumAnimalTemplates")
local wild = workspace:FindFirstChild("WildAnimals") or Instance.new("Folder")
wild.Name = "WildAnimals"
wild.Parent = workspace
local pensFolder = workspace:FindFirstChild("PlayerPens") or Instance.new("Folder")
pensFolder.Name = "PlayerPens"
pensFolder.Parent = workspace
local profiles, plots, plotSlots = {}, {}, {}
local activeByPlayer, reservedAnimals = {}, {}
local nextAnimalId = 0

local function addAnimalPart(model, name, size, position, color, shape, rotation)
    local part = shape == "Wedge" and Instance.new("WedgePart") or Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Color = color
    part.Material = Enum.Material.SmoothPlastic
    if shape == "Ball" then part.Shape = Enum.PartType.Ball end
    part.Anchored = true
    part.CanCollide = false
    part.CanTouch = false
    part.CFrame = CFrame.new(position) * (rotation or CFrame.new())
    part.Parent = model
    return part
end

local function makeAnimal(kind, position, parent)
    nextAnimalId += 1
    local template = animalTemplates and animalTemplates:FindFirstChild(kind.name)
    if template and template:IsA("Model") then
        local model = template:Clone()
        model.Name = kind.name
        model:SetAttribute("Kind", kind.name)
        model:SetAttribute("Rarity", kind.rarity)
        model:SetAttribute("CoinRate", kind.rate)
        model:SetAttribute("AnimalId", nextAnimalId)
        local mesh = model:FindFirstChildWhichIsA("MeshPart", true)
        if mesh then
            model.PrimaryPart = mesh
            mesh.TextureID = ""
            mesh.Color = kind.color
            mesh.Material = Enum.Material.SmoothPlastic
            for _, part in ipairs(model:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.Anchored = true
                    part.CanCollide = false
                    part.CanTouch = false
                    part.CanQuery = part == mesh
                end
            end
            local width, height, depth = mesh.Size.X, mesh.Size.Y, mesh.Size.Z
            local function detail(name, size, offset, color, shape)
                local part = shape == "Wedge" and Instance.new("WedgePart") or Instance.new("Part")
                part.Name = name
                part.Size = size
                part.Color = color
                part.Material = Enum.Material.SmoothPlastic
                if shape == "Ball" then part.Shape = Enum.PartType.Ball end
                part.Anchored = true
                part.CanCollide = false
                part.CanTouch = false
                part.CanQuery = false
                part.CFrame = mesh.CFrame * CFrame.new(offset)
                part.Parent = model
            end
            for _, side in ipairs({-1, 1}) do
                detail("Eye", Vector3.new(0.16, 0.18, 0.12), Vector3.new(side*width*0.11, height*0.08, -depth*0.42), Color3.fromRGB(29, 27, 35), "Ball")
                detail("EyeSparkle", Vector3.new(0.055, 0.06, 0.045), Vector3.new(side*width*0.11-0.02, height*0.1, -depth*0.46), Color3.new(1, 1, 1), "Ball")
            end
            detail("Muzzle", Vector3.new(width*0.22, height*0.13, 0.16), Vector3.new(0, -height*0.02, -depth*0.47), kind.accent, "Ball")
            if kind.name == "Bunny" then
                detail("PinkNose", Vector3.new(0.16, 0.13, 0.1), Vector3.new(0, height*0.01, -depth*0.5), Color3.fromRGB(244, 133, 171), "Ball")
                for _, side in ipairs({-1, 1}) do
                    detail("InnerEar", Vector3.new(0.12, height*0.23, 0.08), Vector3.new(side*width*0.17, height*0.35, -depth*0.06), Color3.fromRGB(248, 151, 183), "Ball")
                end
            elseif kind.name == "Fox" then
                detail("CreamChest", Vector3.new(width*0.38, height*0.3, 0.12), Vector3.new(0, -height*0.24, -depth*0.39), Color3.fromRGB(255, 222, 164), "Ball")
                detail("CreamTailTip", Vector3.new(width*0.19, height*0.2, 0.18), Vector3.new(0, -height*0.04, depth*0.47), Color3.fromRGB(255, 232, 198), "Ball")
            elseif kind.name == "Deer" then
                detail("CreamChest", Vector3.new(width*0.3, height*0.24, 0.12), Vector3.new(0, -height*0.22, -depth*0.39), Color3.fromRGB(248, 229, 198), "Ball")
                for spot=1, 4 do
                    local side = spot%2==0 and 1 or -1
                    detail("BackSpot", Vector3.new(0.16, 0.13, 0.1), Vector3.new(side*width*0.18, height*0.28, -depth*0.05+spot*0.12), Color3.fromRGB(255, 233, 196), "Ball")
                end
            elseif kind.name == "Dragon" then
                detail("LavenderBelly", Vector3.new(width*0.26, height*0.28, 0.12), Vector3.new(0, -height*0.24, -depth*0.38), Color3.fromRGB(211, 170, 239), "Ball")
                for _, side in ipairs({-1, 1}) do
                    detail("TurquoiseWing", Vector3.new(width*0.28, height*0.3, 0.12), Vector3.new(side*width*0.39, height*0.05, depth*0.02), Color3.fromRGB(74, 226, 218), "Wedge")
                end
            end
            model:ScaleTo(kind.scale or 0.75)
            model.Parent = parent
            model:PivotTo(CFrame.new(position))
            local tag = Instance.new("BillboardGui")
            tag.Name = "AnimalTag"
            tag.Adornee = mesh
            tag.Size = UDim2.fromOffset(205, 62)
            tag.StudsOffset = Vector3.new(0, 2.2, 0)
            tag.AlwaysOnTop = true
            tag.MaxDistance = 180
            tag.Parent = mesh
            local tagText = Instance.new("TextLabel")
            tagText.Size = UDim2.fromScale(1, 1)
            tagText.BackgroundColor3 = Color3.fromRGB(27, 39, 52)
            tagText.BackgroundTransparency = 0.06
            tagText.Text = string.upper(kind.name).."  •  "..string.upper(kind.rarity).."\n+"..kind.rate.." coins / 10 sec"
            tagText.TextColor3 = Color3.new(1, 1, 1)
            tagText.TextStrokeTransparency = 0.75
            tagText.TextScaled = true
            tagText.Font = Enum.Font.GothamBlack
            tagText.Parent = tag
            local tagCorner = Instance.new("UICorner")
            tagCorner.CornerRadius = UDim.new(0, 10)
            tagCorner.Parent = tagText
            return model
        end
        model:Destroy()
    end
    local model = Instance.new("Model")
    model.Name = kind.name
    model:SetAttribute("Kind", kind.name)
    model:SetAttribute("Rarity", kind.rarity)
    model:SetAttribute("CoinRate", kind.rate)
    model:SetAttribute("AnimalId", nextAnimalId)

    local body = addAnimalPart(model,"Body",Vector3.new(2.5,1.5,2.1),position,kind.color,"Ball")
    model.PrimaryPart = body
    local headPosition = position + Vector3.new(0,0.48,-0.78)
    local head = addAnimalPart(model,"Head",Vector3.new(1.25,1.18,1.08),headPosition,kind.color,"Ball")
    addAnimalPart(model,"Chest",Vector3.new(1.05,0.82,0.25),position+Vector3.new(0,-0.08,-0.93),kind.accent,"Ball")
    addAnimalPart(model,"Muzzle",Vector3.new(0.55,0.37,0.34),headPosition+Vector3.new(0,-0.2,-0.52),kind.accent,"Ball")
    addAnimalPart(model,"Nose",Vector3.new(0.19,0.16,0.12),headPosition+Vector3.new(0,-0.12,-0.72),Color3.fromRGB(47,37,43),"Ball")
    for _,side in ipairs({-1,1}) do
        addAnimalPart(model,"Eye",Vector3.new(0.18,0.2,0.1),headPosition+Vector3.new(side*0.29,0.16,-0.47),Color3.fromRGB(25,27,34),"Ball")
        addAnimalPart(model,"EyeSparkle",Vector3.new(0.055,0.06,0.045),headPosition+Vector3.new(side*0.29-0.025,0.205,-0.525),Color3.new(1,1,1),"Ball")
        addAnimalPart(model,"Paw",Vector3.new(0.5,0.33,0.55),position+Vector3.new(side*0.74,-0.53,-0.52),kind.accent,"Ball")
        addAnimalPart(model,"Paw",Vector3.new(0.52,0.36,0.58),position+Vector3.new(side*0.78,-0.5,0.55),kind.color,"Ball")
    end

    if kind.ears == "long" then
        for _,side in ipairs({-1,1}) do
            addAnimalPart(model,"BunnyEar",Vector3.new(0.34,1.05,0.38),headPosition+Vector3.new(side*0.38,0.82,-0.02),kind.color,"Ball",CFrame.Angles(0,0,side*0.13))
            addAnimalPart(model,"EarPink",Vector3.new(0.16,0.72,0.12),headPosition+Vector3.new(side*0.38,0.85,-0.2),kind.accent,"Ball",CFrame.Angles(0,0,side*0.13))
        end
        addAnimalPart(model,"CottonTail",Vector3.new(0.58,0.58,0.58),position+Vector3.new(0,0.05,1.02),Color3.fromRGB(255,248,238),"Ball")
        for _,side in ipairs({-1,1}) do
            addAnimalPart(model,"Cheek",Vector3.new(0.26,0.19,0.13),headPosition+Vector3.new(side*0.43,-0.19,-0.48),Color3.fromRGB(247,153,176),"Ball")
        end
    elseif kind.ears == "point" then
        for _,side in ipairs({-1,1}) do
            addAnimalPart(model,"FoxEar",Vector3.new(0.46,0.78,0.42),headPosition+Vector3.new(side*0.4,0.68,0),kind.color,"Wedge",CFrame.Angles(0,0,side*0.16))
            addAnimalPart(model,"EarCream",Vector3.new(0.22,0.4,0.14),headPosition+Vector3.new(side*0.4,0.68,-0.2),kind.accent,"Ball")
        end
        addAnimalPart(model,"BushyTail",Vector3.new(0.85,0.82,1.65),position+Vector3.new(0,0.15,1.15),kind.color,"Ball")
        addAnimalPart(model,"TailTip",Vector3.new(0.68,0.68,0.56),position+Vector3.new(0,0.15,1.95),kind.accent,"Ball")
        addAnimalPart(model,"ForeheadMark",Vector3.new(0.42,0.32,0.12),headPosition+Vector3.new(0,0.34,-0.48),kind.accent,"Ball")
    elseif kind.ears == "antler" then
        for _,side in ipairs({-1,1}) do
            addAnimalPart(model,"DeerEar",Vector3.new(0.56,0.3,0.4),headPosition+Vector3.new(side*0.67,0.08,0.03),kind.color,"Ball",CFrame.Angles(0,0,side*0.1))
            addAnimalPart(model,"AntlerStem",Vector3.new(0.17,0.82,0.17),headPosition+Vector3.new(side*0.42,0.84,0.02),kind.accent,"Ball",CFrame.Angles(0,0,side*0.18))
            addAnimalPart(model,"AntlerBranch",Vector3.new(0.14,0.52,0.14),headPosition+Vector3.new(side*0.62,1.06,0),kind.accent,"Ball",CFrame.Angles(0,0,-side*0.62))
            addAnimalPart(model,"AntlerTip",Vector3.new(0.12,0.36,0.12),headPosition+Vector3.new(side*0.24,1.31,0),kind.accent,"Ball",CFrame.Angles(0,0,side*0.12))
            for spot=1,3 do
                addAnimalPart(model,"Spots",Vector3.new(0.22,0.18,0.1),position+Vector3.new(side*(0.62+0.12*(spot%2)),0.34-(spot-1)*0.2,0.4+(spot-1)*0.25),kind.accent,"Ball")
            end
        end
        addAnimalPart(model,"DeerTail",Vector3.new(0.38,0.4,0.44),position+Vector3.new(0,0.25,1.05),kind.accent,"Ball")
    else
        for _,side in ipairs({-1,1}) do
            addAnimalPart(model,"DragonWing",Vector3.new(1.28,1.42,0.28),position+Vector3.new(side*1.25,0.56,0.15),kind.accent,"Wedge",CFrame.Angles(0,0,side*0.18))
            addAnimalPart(model,"DragonHorn",Vector3.new(0.25,0.63,0.25),headPosition+Vector3.new(side*0.43,0.7,0),Color3.fromRGB(250,220,117),"Wedge",CFrame.Angles(0,0,side*0.12))
            addAnimalPart(model,"DragonSpike",Vector3.new(0.2,0.42,0.2),position+Vector3.new(side*0.56,0.73,0.25),kind.accent,"Wedge",CFrame.Angles(0,0,side*0.1))
        end
        addAnimalPart(model,"TailBase",Vector3.new(0.68,0.62,0.82),position+Vector3.new(0,0.1,1.1),kind.color,"Ball")
        addAnimalPart(model,"TailTip",Vector3.new(0.4,0.4,0.62),position+Vector3.new(0,0.1,1.72),kind.accent,"Ball")
        addAnimalPart(model,"BellyPlate1",Vector3.new(0.72,0.25,0.4),position+Vector3.new(0,-0.35,-0.35),kind.accent,"Ball")
        addAnimalPart(model,"BellyPlate2",Vector3.new(0.64,0.25,0.38),position+Vector3.new(0,-0.35,0.02),kind.accent,"Ball")
    end

    local tag = Instance.new("BillboardGui")
    tag.Name = "AnimalTag"
    tag.Adornee = head
    tag.Size = UDim2.fromOffset(205,62)
    tag.StudsOffset = Vector3.new(0,1.65,0)
    tag.AlwaysOnTop = true
    tag.MaxDistance = 130
    tag.Parent = head
    local tagText = Instance.new("TextLabel")
    tagText.Size = UDim2.fromScale(1,1)
    tagText.BackgroundColor3 = Color3.fromRGB(27,39,52)
    tagText.BackgroundTransparency = 0.06
    tagText.Text = string.upper(kind.name).."  •  "..string.upper(kind.rarity).."\n+"..kind.rate.." coins / 10 sec"
    tagText.TextColor3 = Color3.new(1,1,1)
    tagText.TextStrokeTransparency = 0.75
    tagText.TextScaled = true
    tagText.Font = Enum.Font.GothamBlack
    tagText.Parent = tag
    local tagCorner = Instance.new("UICorner")
    tagCorner.CornerRadius = UDim.new(0,10)
    tagCorner.Parent = tagText

    model.Parent = parent
    return model
end
local function getCoinRate(profile)
    local total = 0
    for _,name in ipairs(profile.pets) do
        local kind = animalByName[name]
        if kind then total += kind.rate end
    end
    return total
end

local function createPen(player, slot)
    local col = (slot-1)%8
    local row = math.floor((slot-1)/8)
    local x = -56 + col*16
    local z = 61 + row*18
    local folder = Instance.new("Folder")
    folder.Name = "Pen_"..player.UserId
    folder:SetAttribute("OwnerUserId",player.UserId)
    folder.Parent = pensFolder
    local floor = Instance.new("Part")
    floor.Name = "PenFloor"
    floor.Size = Vector3.new(13,1,14)
    floor.Position = Vector3.new(x,0.6,z)
    floor.Color = Color3.fromRGB(232,205,149)
    floor.Material = Enum.Material.WoodPlanks
    floor.Anchored = true
    floor.Parent = folder
    for _,spec in ipairs({
        {Vector3.new(x,2.5,z-6.7),Vector3.new(13,3,0.6)},
        {Vector3.new(x,2.5,z+6.7),Vector3.new(13,3,0.6)},
        {Vector3.new(x-6.2,2.5,z),Vector3.new(0.6,3,14)},
        {Vector3.new(x+6.2,2.5,z),Vector3.new(0.6,3,14)},
    }) do
        local fence=Instance.new("Part")
        fence.Name="PenFence";fence.Size=spec[2];fence.Position=spec[1]
        fence.Color=Color3.fromRGB(116,78,46);fence.Material=Enum.Material.Wood
        fence.Anchored=true;fence.Parent=folder
    end
    local sign=Instance.new("Part")
    sign.Name="PenSign";sign.Size=Vector3.new(10,2,0.6)
    sign.Position=Vector3.new(x,4.6,z-7.25)
    sign.Color=Color3.fromRGB(50,130,205);sign.Anchored=true;sign.Parent=folder
    local gui=Instance.new("BillboardGui")
    gui.Name="OwnerLabel";gui.Size=UDim2.fromOffset(190,45)
    gui.AlwaysOnTop=true;gui.MaxDistance=100;gui.Adornee=sign;gui.Parent=sign
    local label=Instance.new("TextLabel")
    label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=0.1
    label.BackgroundColor3=Color3.fromRGB(28,50,73)
    label.Text=player.DisplayName.."'s PEN"
    label.TextScaled=true;label.Font=Enum.Font.GothamBold
    label.TextColor3=Color3.new(1,1,1);label.Parent=gui
    local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,10);corner.Parent=label
    plots[player]={folder=folder,x=x,z=z}
    plotSlots[player]=slot
end

local function placeOwnedAnimals(player, profile)
    local plot=plots[player]
    if not plot then return end
    for i,name in ipairs(profile.pets) do
        local kind=animalByName[name]
        if kind then
            local row=math.floor((i-1)/3)
            local col=(i-1)%3
            local pos=Vector3.new(plot.x+(col-1)*3.2,2,plot.z-3.5+row*2.5)
            local model=makeAnimal(kind,pos,plot.folder)
            model:SetAttribute("OwnerUserId",player.UserId)
        end
    end
end

local function save(player)
    local profile=profiles[player]
    local stats=player:FindFirstChild("leaderstats")
    local coins=stats and stats:FindFirstChild("Coins")
    if not profile or not coins or not store then return end
    local payload={coins=coins.Value,level=profile.level,pets=profile.pets}
    local ok,err=pcall(function()
        store:UpdateAsync("u"..player.UserId,function() return payload end)
    end)
    if not ok then warn("Vacuum Animals save failed for "..player.UserId..": "..tostring(err)) end
end

local function sendState(player)
    local profile=profiles[player]
    local coins=player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Coins")
    if profile and coins then
        Progress:FireClient(player,"state",coins.Value,profile.level,#profile.pets,getCoinRate(profile))
    end
end

local function addPlayer(player)
    if profiles[player] then return end
    local stats=Instance.new("Folder")
    stats.Name="leaderstats"
    stats.Parent=player
    local coins=Instance.new("IntValue")
    coins.Name="Coins"
    coins.Value=50
    coins.Parent=stats
    local profile={level=1,pets={}}
    if store then
        local ok,data=pcall(function() return store:GetAsync("u"..player.UserId) end)
        if ok and type(data)=="table" then
            coins.Value=math.max(0,math.floor(tonumber(data.coins) or 50))
            profile.level=math.clamp(math.floor(tonumber(data.level) or 1),1,#LEVELS)
            if type(data.pets)=="table" then
                for _,name in ipairs(data.pets) do
                    if animalByName[name] and #profile.pets<150 then table.insert(profile.pets,name) end
                end
            end
        elseif not ok then
            warn("Vacuum Animals load failed for "..player.UserId.."; continuing with session-only values.")
        end
    end
    profiles[player]=profile
    local used={}
    for _,slot in pairs(plotSlots) do used[slot]=true end
    local slot=1
    while used[slot] do slot+=1 end
    createPen(player,slot)
    placeOwnedAnimals(player,profile)
    sendState(player)

    task.spawn(function()
        while player.Parent do
            task.wait(10)
            if not player.Parent then break end
            local rate=getCoinRate(profile)
            if rate>0 then
                coins.Value+=rate
                Progress:FireClient(player,"coins",coins.Value,rate)
                save(player)
            end
        end
    end)
end

Players.PlayerAdded:Connect(function(player) task.spawn(addPlayer,player) end)
for _,player in ipairs(Players:GetPlayers()) do task.spawn(addPlayer,player) end
Players.PlayerRemoving:Connect(function(player)
    save(player)
    local animal=activeByPlayer[player]
    if animal then reservedAnimals[animal]=nil end
    activeByPlayer[player]=nil
    profiles[player]=nil
    if plots[player] then plots[player].folder:Destroy() end
    plots[player]=nil
    plotSlots[player]=nil
end)
game:BindToClose(function()
    for _,player in ipairs(Players:GetPlayers()) do save(player) end
end)

local function currentLevel(player)
    local profile=profiles[player]
    return profile and LEVELS[profile.level]
end
local function isValidTarget(player,model)
    local level=currentLevel(player)
    local character=player.Character
    local root=character and character:FindFirstChild("HumanoidRootPart")
    return level and root and typeof(model)=="Instance" and model:IsA("Model")
        and model.Parent==wild and model.PrimaryPart and not model:GetAttribute("OwnerUserId")
        and (root.Position-model.PrimaryPart.Position).Magnitude<=level.range
end

Catch.OnServerEvent:Connect(function(player,action,model)
    if action=="end" then
        local active=activeByPlayer[player]
        if active then reservedAnimals[active]=nil end
        activeByPlayer[player]=nil
        Progress:FireClient(player,"cancel")
        return
    end
    if action~="begin" then return end
    if activeByPlayer[player] then return end
    if not isValidTarget(player,model) then
        Progress:FireClient(player,"message","Aim at a nearby animal and move closer.")
        return
    end
    if reservedAnimals[model] then
        Progress:FireClient(player,"message","Someone else is catching that animal.")
        return
    end

    local level=currentLevel(player)
    activeByPlayer[player]=model
    reservedAnimals[model]=player
    Progress:FireClient(player,"start",level.duration,model.Name)
    task.delay(level.duration,function()
        if activeByPlayer[player]~=model or reservedAnimals[model]~=player then return end
        if not player.Parent or not isValidTarget(player,model) then
            activeByPlayer[player]=nil
            reservedAnimals[model]=nil
            Progress:FireClient(player,"cancel")
            return
        end
        local profile=profiles[player]
        local kind=animalByName[model:GetAttribute("Kind")]
        if not profile or not kind or model.Parent~=wild then
            activeByPlayer[player]=nil
            reservedAnimals[model]=nil
            Progress:FireClient(player,"cancel")
            return
        end
        activeByPlayer[player]=nil
        reservedAnimals[model]=nil
        table.insert(profile.pets,kind.name)
        local plot=plots[player]
        model:SetAttribute("OwnerUserId",player.UserId)
        model.Parent=plot.folder
        local i=#profile.pets
        local row=math.floor((i-1)/3)
        local col=(i-1)%3
        model:PivotTo(CFrame.new(plot.x+(col-1)*3.2,2,plot.z-3.5+row*2.5))
        Progress:FireClient(player,"caught",kind.name)
        sendState(player)
        save(player)
    end)
end)

local function handleUpgrade(player)
    local profile=profiles[player]
    local coins=player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Coins")
    if not profile or not coins then return end
    if profile.level>=#LEVELS then
        Progress:FireClient(player,"message","Your vacuum is already maxed out.")
        return
    end
    local nextLevel=LEVELS[profile.level+1]
    if coins.Value<nextLevel.cost then
        Progress:FireClient(player,"message","Need "..(nextLevel.cost-coins.Value).." more coins.")
        return
    end
    coins.Value-=nextLevel.cost
    profile.level+=1
    Progress:FireClient(player,"upgrade",profile.level,coins.Value)
    sendState(player)
    save(player)
end
Upgrade.OnServerEvent:Connect(handleUpgrade)

local function setupShopPrompt()
    local decor=map and map:FindFirstChild("VacuumAnimalsSetDressing")
    local counter=decor and decor:FindFirstChild("ShopCounter")
    local prompt=counter and counter:FindFirstChild("UpgradePrompt")
    if prompt and prompt:IsA("ProximityPrompt") then
        prompt.Triggered:Connect(handleUpgrade)
    end
end
setupShopPrompt()

local function chooseAnimal()
    local total=0
    for _,kind in ipairs(ANIMALS) do total+=kind.weight end
    local roll=math.random()*total
    for _,kind in ipairs(ANIMALS) do
        roll-=kind.weight
        if roll<=0 then return kind end
    end
    return ANIMALS[1]
end
local function randomPosition(nearEntrance)
    if nearEntrance then
        return Vector3.new(math.random(-25,25),1.7,math.random(1,12))
    end
    return Vector3.new(math.random(-62,62),1.7,math.random(-48,15))
end

if #wild:GetChildren()==0 then
    for _,kind in ipairs(ANIMALS) do
        makeAnimal(kind,randomPosition(true),wild)
    end
    for _=1,12 do
        makeAnimal(chooseAnimal(),randomPosition(true),wild)
    end
end
task.spawn(function()
    while true do
        task.wait(2.2)
        if #wild:GetChildren()<30 then
            makeAnimal(chooseAnimal(),randomPosition(false),wild)
        end
    end
end)
print("VacuumAnimalsServer ready: meadow, shop, 4 species, server-authoritative catch")




