-- VacuumAnimalsServer: authoritative animal catching, economy, pens and persistence
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")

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
    {name="Pocket Vacuum", range=48, duration=2.0, cost=0, color=Color3.fromRGB(57,190,224)},
    {name="Copper Vacuum", range=65, duration=1.6, cost=75, color=Color3.fromRGB(238,143,69)},
    {name="Turbo Vacuum", range=90, duration=1.2, cost=220, color=Color3.fromRGB(168,102,255)},
}
local ANIMALS = {
    {name="Bunny", rarity="Common", rate=1, weight=48, color=Color3.fromRGB(238,226,205), accent=Color3.fromRGB(245,134,170), ears="long"},
    {name="Fox", rarity="Uncommon", rate=3, weight=30, color=Color3.fromRGB(226,112,48), accent=Color3.fromRGB(255,215,132), ears="point"},
    {name="Deer", rarity="Rare", rate=7, weight=16, color=Color3.fromRGB(150,103,64), accent=Color3.fromRGB(245,229,201), ears="antler"},
    {name="Dragon", rarity="Epic", rate=15, weight=6, color=Color3.fromRGB(117,76,210), accent=Color3.fromRGB(80,224,205), ears="wing"},
}
local animalByName = {}
for _,kind in ipairs(ANIMALS) do animalByName[kind.name] = kind end

local store
local storeReady = pcall(function() store = DataStoreService:GetDataStore("VacuumAnimals_v1") end)
if not storeReady then warn("Vacuum Animals: DataStore unavailable; this session still works, but progress will not persist.") end

local map = workspace:FindFirstChild("VacuumAnimalsMap")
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
    local model = Instance.new("Model")
    model.Name = kind.name
    model:SetAttribute("Kind", kind.name)
    model:SetAttribute("Rarity", kind.rarity)
    model:SetAttribute("CoinRate", kind.rate)
    model:SetAttribute("AnimalId", nextAnimalId)

    local body = addAnimalPart(model,"Body",Vector3.new(2.6,1.8,2.1),position,kind.color,"Ball")
    local headPosition = position + Vector3.new(0,0.55,-0.78)
    local head = addAnimalPart(model,"Head",Vector3.new(1.25,1.2,1.2),headPosition,kind.color,"Ball")
    addAnimalPart(model,"Muzzle",Vector3.new(0.58,0.44,0.38),headPosition+Vector3.new(0,-0.18,-0.63),kind.accent,"Ball")
    for _,side in ipairs({-1,1}) do
        addAnimalPart(model,"Eye",Vector3.new(0.15,0.18,0.1),headPosition+Vector3.new(side*0.27,0.18,-0.53),Color3.fromRGB(28,30,38),"Ball")
    end
    if kind.ears == "long" then
        for _,side in ipairs({-1,1}) do
            addAnimalPart(model,"Ear",Vector3.new(0.32,1.05,0.4),headPosition+Vector3.new(side*0.38,0.95,0),kind.color,"Ball",CFrame.Angles(0,0,side*0.14))
            addAnimalPart(model,"EarInner",Vector3.new(0.16,0.65,0.12),headPosition+Vector3.new(side*0.38,0.95,-0.17),kind.accent,"Ball",CFrame.Angles(0,0,side*0.14))
        end
    elseif kind.ears == "point" then
        for _,side in ipairs({-1,1}) do
            addAnimalPart(model,"Ear",Vector3.new(0.42,0.76,0.42),headPosition+Vector3.new(side*0.4,0.72,0),kind.color,"Wedge",CFrame.Angles(0,0,side*0.18))
            addAnimalPart(model,"EarInner",Vector3.new(0.2,0.4,0.12),headPosition+Vector3.new(side*0.4,0.7,-0.17),kind.accent,"Ball")
        end
    elseif kind.ears == "antler" then
        for _,side in ipairs({-1,1}) do
            addAnimalPart(model,"Antler",Vector3.new(0.16,0.95,0.16),headPosition+Vector3.new(side*0.46,0.92,0),kind.accent,"Ball",CFrame.Angles(0,0,side*0.25))
            addAnimalPart(model,"AntlerBranch",Vector3.new(0.14,0.55,0.14),headPosition+Vector3.new(side*0.66,1.05,0),kind.accent,"Ball",CFrame.Angles(0,0,-side*0.65))
            addAnimalPart(model,"Ear",Vector3.new(0.55,0.28,0.45),headPosition+Vector3.new(side*0.68,0.05,0.1),kind.color,"Ball")
        end
    else
        for _,side in ipairs({-1,1}) do
            addAnimalPart(model,"Wing",Vector3.new(1.2,1.25,0.35),position+Vector3.new(side*1.25,0.5,0.2),kind.accent,"Wedge",CFrame.Angles(0,0,side*0.25))
            addAnimalPart(model,"Horn",Vector3.new(0.25,0.65,0.25),headPosition+Vector3.new(side*0.4,0.72,0),Color3.fromRGB(250,220,117),"Wedge",CFrame.Angles(0,0,side*0.16))
        end
    end
    model.PrimaryPart = body

    local tag = Instance.new("BillboardGui")
    tag.Name = "AnimalTag"
    tag.Adornee = head
    tag.Size = UDim2.fromOffset(190,58)
    tag.StudsOffset = Vector3.new(0,1.5,0)
    tag.AlwaysOnTop = true
    tag.MaxDistance = 130
    tag.Parent = head
    local tagText = Instance.new("TextLabel")
    tagText.Size = UDim2.fromScale(1,1)
    tagText.BackgroundColor3 = Color3.fromRGB(27,39,52)
    tagText.BackgroundTransparency = 0.08
    tagText.Text = string.upper(kind.name).."  •  "..string.upper(kind.rarity).."\n+"..kind.rate.." coins / 10 sec"
    tagText.TextColor3 = Color3.new(1,1,1)
    tagText.TextStrokeTransparency = 0.75
    tagText.TextScaled = true
    tagText.Font = Enum.Font.GothamBold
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
        return Vector3.new(math.random(-15,15),1.7,math.random(2,12))
    end
    return Vector3.new(math.random(-36,36),1.7,math.random(-30,12))
end

if #wild:GetChildren()==0 then
    for _,kind in ipairs(ANIMALS) do
        makeAnimal(kind,randomPosition(true),wild)
    end
    for _=1,4 do
        makeAnimal(chooseAnimal(),randomPosition(true),wild)
    end
end
task.spawn(function()
    while true do
        task.wait(3.5)
        if #wild:GetChildren()<14 then
            makeAnimal(chooseAnimal(),randomPosition(false),wild)
        end
    end
end)
print("VacuumAnimalsServer ready: meadow, shop, 4 species, server-authoritative catch")

