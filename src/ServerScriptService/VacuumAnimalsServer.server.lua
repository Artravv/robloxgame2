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
local AreaUnlock = getRemote("AreaUnlock")
local Progress = getRemote("Progress")
local Sync = getRemote("Sync")

local LEVELS = {
    {name="Pocket Vacuum", range=48, duration=2.0, cost=0, power=1, color=Color3.fromRGB(56,184,218), accent=Color3.fromRGB(220,249,255), material=Enum.Material.SmoothPlastic},
    {name="Copper Vacuum", range=58, duration=1.8, cost=75, power=2, color=Color3.fromRGB(203,112,54), accent=Color3.fromRGB(255,201,112), material=Enum.Material.Metal},
    {name="Turbo Vacuum", range=70, duration=1.6, cost=220, power=3, color=Color3.fromRGB(129,76,220), accent=Color3.fromRGB(222,133,255), material=Enum.Material.Metal},
    {name="Neon Vacuum", range=84, duration=1.4, cost=520, power=4, color=Color3.fromRGB(47,184,132), accent=Color3.fromRGB(141,255,194), material=Enum.Material.Neon},
    {name="Crystal Vacuum", range=100, duration=1.2, cost=1200, power=5, color=Color3.fromRGB(82,174,225), accent=Color3.fromRGB(226,250,255), material=Enum.Material.Glass},
    {name="Galaxy Vacuum", range=118, duration=1.05, cost=2800, power=6, color=Color3.fromRGB(77,65,161), accent=Color3.fromRGB(255,105,203), material=Enum.Material.Metal},
    {name="Quantum Vacuum", range=138, duration=0.9, cost=6800, power=7, color=Color3.fromRGB(47,56,66), accent=Color3.fromRGB(144,255,74), material=Enum.Material.Metal},
    {name="Rainbow Vacuum", range=160, duration=0.75, cost=16000, power=8, color=Color3.fromRGB(239,92,139), accent=Color3.fromRGB(93,243,235), material=Enum.Material.Neon},
}
local ANIMALS = {
    {name="Bunny",area="Meadow",rarity="Common",rate=2,weight=40,minVacuum=1,catchTime=1.15,scale=0.9,color=Color3.fromRGB(238,226,205),accent=Color3.fromRGB(245,134,170),ears="long"},
    {name="Fox",area="Meadow",rarity="Uncommon",rate=5,weight=26,minVacuum=1,catchTime=1.7,scale=1,color=Color3.fromRGB(226,112,48),accent=Color3.fromRGB(255,215,132),ears="point"},
    {name="Deer",area="Meadow",rarity="Rare",rate=12,weight=15,minVacuum=2,catchTime=2.55,scale=1.35,color=Color3.fromRGB(150,103,64),accent=Color3.fromRGB(245,229,201),ears="antler"},
    {name="Golden Stag",area="Meadow",rarity="Legendary",rate=32,weight=4,minVacuum=3,catchTime=3.8,scale=1.5,color=Color3.fromRGB(230,177,57),accent=Color3.fromRGB(255,239,142),ears="antler"},
    {name="Moon Bunny",area="Meadow",rarity="Epic",rate=21,weight=4,minVacuum=3,catchTime=3.9,scale=1.05,color=Color3.fromRGB(104,135,202),accent=Color3.fromRGB(228,237,255),ears="long"},
    {name="Raptor",area="Dino",rarity="Rare",rate=18,weight=24,minVacuum=3,catchTime=2.7,scale=1.2,color=Color3.fromRGB(93,171,89),accent=Color3.fromRGB(242,205,97),ears="dino"},
    {name="Triceratops",area="Dino",rarity="Epic",rate=42,weight=14,minVacuum=4,catchTime=3.6,scale=1.5,color=Color3.fromRGB(76,130,119),accent=Color3.fromRGB(250,204,120),ears="dino"},
    {name="Pterodactyl",area="Dino",rarity="Epic",rate=48,weight=10,minVacuum=4,catchTime=3.8,scale=1.25,color=Color3.fromRGB(165,96,164),accent=Color3.fromRGB(255,193,116),ears="wing"},
    {name="T-Rex",area="Dino",rarity="Legendary",rate=105,weight=5,minVacuum=5,catchTime=4.8,scale=1.8,color=Color3.fromRGB(202,96,73),accent=Color3.fromRGB(255,218,136),ears="dino"},
    {name="Fossil Dragon",area="Dino",rarity="Mythic",rate=260,weight=1,minVacuum=7,catchTime=6.2,scale=1.65,color=Color3.fromRGB(231,213,167),accent=Color3.fromRGB(83,203,198),ears="wing"},
    {name="Ember Fox",area="Volcano",rarity="Epic",rate=62,weight=18,minVacuum=5,catchTime=3.9,scale=1.15,color=Color3.fromRGB(242,103,46),accent=Color3.fromRGB(255,211,91),ears="point"},
    {name="Lava Spider",area="Volcano",rarity="Epic",rate=76,weight=14,minVacuum=5,catchTime=4.2,scale=1.1,color=Color3.fromRGB(67,51,64),accent=Color3.fromRGB(255,96,44),ears="spider"},
    {name="Magma Dragon",area="Volcano",rarity="Legendary",rate=180,weight=7,minVacuum=6,catchTime=5.1,scale=1.65,color=Color3.fromRGB(123,44,43),accent=Color3.fromRGB(255,114,37),ears="wing"},
    {name="Phoenix",area="Volcano",rarity="Legendary",rate=210,weight=5,minVacuum=6,catchTime=5.4,scale=1.45,color=Color3.fromRGB(229,105,41),accent=Color3.fromRGB(255,224,91),ears="wing"},
    {name="Lava Titan",area="Volcano",rarity="Mythic",rate=480,weight=1,minVacuum=8,catchTime=6.8,scale=1.9,color=Color3.fromRGB(76,59,80),accent=Color3.fromRGB(255,71,35),ears="point"},
    {name="Neon Mutation Deer",area="Volcano",rarity="Legendary",rate=255,weight=3,minVacuum=7,catchTime=5.8,scale=1.55,color=Color3.fromRGB(43,223,164),accent=Color3.fromRGB(244,81,210),ears="antler"},
    {name="Clownfish",area="Ocean",rarity="Rare",rate=82,weight=20,minVacuum=5,catchTime=3,scale=1,color=Color3.fromRGB(245,132,52),accent=Color3.fromRGB(255,244,218),ears="fish"},
    {name="Moon Jelly",area="Ocean",rarity="Rare",rate=96,weight=16,minVacuum=6,catchTime=3.3,scale=1.1,color=Color3.fromRGB(116,185,237),accent=Color3.fromRGB(213,245,255),ears="jelly"},
    {name="Reef Shark",area="Ocean",rarity="Epic",rate=190,weight=11,minVacuum=6,catchTime=4.2,scale=1.45,color=Color3.fromRGB(81,145,178),accent=Color3.fromRGB(232,246,246),ears="fish"},
    {name="Megalodon",area="Ocean",rarity="Legendary",rate=420,weight=5,minVacuum=7,catchTime=5.5,scale=1.8,color=Color3.fromRGB(63,104,141),accent=Color3.fromRGB(221,240,243),ears="fish"},
    {name="Kraken",area="Ocean",rarity="Mythic",rate=820,weight=1,minVacuum=8,catchTime=7,scale=1.6,color=Color3.fromRGB(119,74,177),accent=Color3.fromRGB(75,231,213),ears="spider"},
    {name="Mutant Shark",area="Ocean",rarity="Mythic",rate=950,weight=2,minVacuum=8,catchTime=7.2,scale=1.85,color=Color3.fromRGB(69,220,174),accent=Color3.fromRGB(244,67,140),ears="fish"},
    {name="Vampire Bat",area="Shadow",rarity="Epic",rate=270,weight=14,minVacuum=7,catchTime=4.4,scale=1.15,color=Color3.fromRGB(79,57,102),accent=Color3.fromRGB(245,99,124),ears="wing"},
    {name="Vampire",area="Shadow",rarity="Legendary",rate=620,weight=7,minVacuum=7,catchTime=5.6,scale=1.4,color=Color3.fromRGB(77,49,82),accent=Color3.fromRGB(232,64,92),ears="vampire"},
    {name="Crystal Spider",area="Shadow",rarity="Mythic",rate=1200,weight=2,minVacuum=8,catchTime=7.5,scale=1.3,color=Color3.fromRGB(106,73,170),accent=Color3.fromRGB(84,235,255),ears="spider"},
    {name="Glitch Bunny",area="Shadow",rarity="Mythic",rate=1600,weight=1,minVacuum=8,catchTime=7.8,scale=1.2,color=Color3.fromRGB(42,43,86),accent=Color3.fromRGB(255,54,208),ears="long"},
}
local AREAS = {
    {id="Meadow",name="Pet Meadow",cost=0,startZ=18,endZ=-52,color=Color3.fromRGB(92,184,82),material=Enum.Material.Grass},
    {id="Dino",name="Dino Valley",cost=250,startZ=-55,endZ=-137,color=Color3.fromRGB(63,143,89),material=Enum.Material.Grass},
    {id="Volcano",name="Volcano Ridge",cost=900,startZ=-140,endZ=-222,color=Color3.fromRGB(87,66,72),material=Enum.Material.Basalt},
    {id="Ocean",name="Deep Ocean",cost=2600,startZ=-225,endZ=-307,color=Color3.fromRGB(33,130,161),material=Enum.Material.Sand},
    {id="Shadow",name="Shadow Caverns",cost=7000,startZ=-310,endZ=-392,color=Color3.fromRGB(73,61,126),material=Enum.Material.Slate},
}
local SPEED_COSTS={0,180,520,1200,2600}
local PEN_COSTS={0,150,500,1300,3000}
local PEN_CAPACITIES={12,20,32,48,72}
local areaById,animalByName={},{}
local TEMPLATE_BY_ANIMAL={["Golden Stag"]="Deer",["Moon Bunny"]="Bunny",["T-Rex"]="Raptor",["Fossil Dragon"]="Dragon",["Ember Fox"]="Fox",["Lava Spider"]="Crystal Spider",["Magma Dragon"]="Dragon",["Phoenix"]="Pterodactyl",["Lava Titan"]="Raptor",["Neon Mutation Deer"]="Deer",["Megalodon"]="Reef Shark",["Kraken"]="Crystal Spider",["Mutant Shark"]="Reef Shark",["Vampire"]="Vampire Bat",["Glitch Bunny"]="Bunny"}
for _,area in ipairs(AREAS) do areaById[area.id]=area end
for _,kind in ipairs(ANIMALS) do animalByName[kind.name]=kind end
local function rarityColor(r) return ({Common=Color3.fromRGB(115,190,126),Uncommon=Color3.fromRGB(75,168,122),Rare=Color3.fromRGB(71,158,235),Epic=Color3.fromRGB(174,100,235),Legendary=Color3.fromRGB(255,173,61),Mythic=Color3.fromRGB(255,81,146)})[r] or Color3.fromRGB(52,69,87) end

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
    local templateName=TEMPLATE_BY_ANIMAL[kind.name] or kind.name
    local template=animalTemplates and animalTemplates:FindFirstChild(templateName)
    if template and template:IsA("Model") then
        local model = template:Clone()
        model.Name = kind.name
        model:SetAttribute("Kind", kind.name)
        model:SetAttribute("Rarity", kind.rarity)
        model:SetAttribute("CoinRate", kind.rate)
        model:SetAttribute("AreaId",kind.area)
        model:SetAttribute("RequiredVacuum",kind.minVacuum)
        model:SetAttribute("CatchTime",kind.catchTime)
        model:SetAttribute("AnimalId", nextAnimalId)
        local mesh = model:FindFirstChildWhichIsA("MeshPart", true)
        if mesh then
            model.PrimaryPart = mesh
            if not template:GetAttribute("KeepTextureOnClone") then mesh.TextureID = "" end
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
            tagText.BackgroundColor3 = rarityColor(kind.rarity)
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
    model:SetAttribute("AreaId",kind.area)
    model:SetAttribute("RequiredVacuum",kind.minVacuum)
    model:SetAttribute("CatchTime",kind.catchTime)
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
    elseif kind.ears=="fish" then
        addAnimalPart(model,"DorsalFin",Vector3.new(0.65,0.8,0.22),position+Vector3.new(0,0.95,0.18),kind.accent,"Wedge")
        addAnimalPart(model,"FishTail",Vector3.new(0.85,1.05,0.25),position+Vector3.new(0,0.05,1.2),kind.accent,"Wedge")
        for _,side in ipairs({-1,1}) do addAnimalPart(model,"Fin",Vector3.new(0.75,0.55,0.22),position+Vector3.new(side*1.05,0,0.1),kind.accent,"Wedge") end
    elseif kind.ears=="jelly" then
        for n=1,6 do local side=n%2==0 and 1 or -1;addAnimalPart(model,"Tentacle",Vector3.new(0.16,1.15,0.16),position+Vector3.new(side*(0.2+math.floor((n-1)/2)*0.28),-0.9,0.1),kind.accent,"Ball") end
        addAnimalPart(model,"GlowCore",Vector3.new(0.38,0.38,0.38),position+Vector3.new(0,0.45,-0.5),Color3.new(1,1,1),"Ball")
    elseif kind.ears=="spider" then
        for _,side in ipairs({-1,1}) do for leg=1,4 do addAnimalPart(model,"SpiderLeg",Vector3.new(1.1,0.18,0.22),position+Vector3.new(side*1.15,0.05,(leg-2.5)*0.42),kind.accent,"Ball",CFrame.Angles(0,side*0.1,side*0.45)) end end
        for _,side in ipairs({-1,1}) do addAnimalPart(model,"ExtraEye",Vector3.new(0.11,0.12,0.1),headPosition+Vector3.new(side*0.45,0.31,-0.47),Color3.fromRGB(255,62,79),"Ball") end
    elseif kind.ears=="vampire" then
        for _,side in ipairs({-1,1}) do addAnimalPart(model,"BatWing",Vector3.new(1.5,1,0.2),position+Vector3.new(side*1.35,0.55,0.15),kind.accent,"Wedge") end
        addAnimalPart(model,"Cape",Vector3.new(1.65,1.65,0.18),position+Vector3.new(0,0.2,0.98),Color3.fromRGB(40,31,53),"Wedge")
        addAnimalPart(model,"FangL",Vector3.new(0.13,0.35,0.13),headPosition+Vector3.new(-0.2,-0.27,-0.53),Color3.new(1,1,1),"Wedge")
        addAnimalPart(model,"FangR",Vector3.new(0.13,0.35,0.13),headPosition+Vector3.new(0.2,-0.27,-0.53),Color3.new(1,1,1),"Wedge")
    elseif kind.ears=="dino" then
        for n=1,5 do addAnimalPart(model,"DinoPlate",Vector3.new(0.35,0.62,0.28),position+Vector3.new(0,0.9,0.78-n*0.32),kind.accent,"Wedge") end
        addAnimalPart(model,"DinoTail",Vector3.new(0.7,0.75,1.55),position+Vector3.new(0,0.15,1.45),kind.color,"Wedge")
        if kind.name=="Triceratops" then for _,side in ipairs({-1,1}) do addAnimalPart(model,"Horn",Vector3.new(0.2,0.7,0.2),headPosition+Vector3.new(side*0.4,0.75,-0.05),kind.accent,"Wedge") end end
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

    model:ScaleTo(kind.scale or 1)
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
    tagText.BackgroundColor3 = rarityColor(kind.rarity)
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
    local col=(slot-1)%5
    local row=math.floor((slot-1)/5)
    local x=-68+col*34
    local z=61+row*44
    local profile=profiles[player]
    local penLevel=profile and profile.penLevel or 1
    local penWidth=16+(penLevel-1)*3
    local penDepth=17+(penLevel-1)*5
    local folder = Instance.new("Folder")
    folder.Name = "Pen_"..player.UserId
    folder:SetAttribute("OwnerUserId",player.UserId)
    folder.Parent = pensFolder
    local floor = Instance.new("Part")
    floor.Name = "PenFloor"
    floor.Size = Vector3.new(penWidth,1,penDepth)
    floor.Position = Vector3.new(x,0.6,z)
    floor.Color = Color3.fromRGB(232,205,149)
    floor.Material = Enum.Material.WoodPlanks
    floor.Anchored = true
    floor.Parent = folder
    for _,spec in ipairs({
        {Vector3.new(x,2.5,z-penDepth/2),Vector3.new(penWidth,3,0.6)},
        {Vector3.new(x,2.5,z+penDepth/2),Vector3.new(penWidth,3,0.6)},
        {Vector3.new(x-penWidth/2,2.5,z),Vector3.new(0.6,3,penDepth)},
        {Vector3.new(x+penWidth/2,2.5,z),Vector3.new(0.6,3,penDepth)},
    }) do
        local fence=Instance.new("Part")
        fence.Name="PenFence";fence.Size=spec[2];fence.Position=spec[1]
        fence.Color=Color3.fromRGB(116,78,46);fence.Material=Enum.Material.Wood
        fence.Anchored=true;fence.Parent=folder
    end
    local sign=Instance.new("Part")
    sign.Name="PenSign";sign.Size=Vector3.new(10,2,0.6)
    sign.Position=Vector3.new(x,4.6,z-penDepth/2-0.55)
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
            local row=math.floor((i-1)/6)
            local col=(i-1)%6
            local pos=Vector3.new(plot.x+(col-2.5)*2.65,2,plot.z-((profiles[player].penLevel or 1)*2)-4+row*3.0)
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
    local payload={coins=coins.Value,level=profile.level,speedLevel=profile.speedLevel,penLevel=profile.penLevel,pets=profile.pets,unlockedAreas=profile.unlockedAreas}
    local ok,err=pcall(function()
        store:UpdateAsync("u"..player.UserId,function() return payload end)
    end)
    if not ok then warn("Vacuum Animals save failed for "..player.UserId..": "..tostring(err)) end
end

local function sendState(player)
    local profile=profiles[player]
    local coins=player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Coins")
    if profile and coins then
        local ids={}; for _,area in ipairs(AREAS) do if profile.unlockedAreas[area.id] then table.insert(ids,area.id) end end
        Progress:FireClient(player,"state",coins.Value,profile.level,#profile.pets,getCoinRate(profile),profile.speedLevel,profile.penLevel,table.concat(ids,","))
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
    local profile={level=1,speedLevel=1,penLevel=1,pets={},unlockedAreas={Meadow=true}}
    if store then
        local ok,data=pcall(function() return store:GetAsync("u"..player.UserId) end)
        if ok and type(data)=="table" then
            coins.Value=math.max(0,math.floor(tonumber(data.coins) or 50))
            profile.level=math.clamp(math.floor(tonumber(data.level) or 1),1,#LEVELS)
            profile.speedLevel=math.clamp(math.floor(tonumber(data.speedLevel) or 1),1,#SPEED_COSTS)
            profile.penLevel=math.clamp(math.floor(tonumber(data.penLevel) or 1),1,#PEN_COSTS)
            if type(data.unlockedAreas)=="table" then for areaId,value in pairs(data.unlockedAreas) do if areaById[areaId] and value==true then profile.unlockedAreas[areaId]=true end end end
            profile.unlockedAreas.Meadow=true
            if type(data.pets)=="table" then
                for _,name in ipairs(data.pets) do
                    if animalByName[name] and #profile.pets<PEN_CAPACITIES[profile.penLevel] then table.insert(profile.pets,name) end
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
    local profile=profiles[player]
    local character=player.Character
    local root=character and character:FindFirstChild("HumanoidRootPart")
    local kind=model and animalByName[model:GetAttribute("Kind")]
    return level and profile and root and typeof(model)=="Instance" and model:IsA("Model")
        and model.Parent==wild and model.PrimaryPart and not model:GetAttribute("OwnerUserId")
        and kind and profile.unlockedAreas[kind.area] and level.power>=kind.minVacuum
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
    local kind=animalByName[model:GetAttribute("Kind")]
    local profile=profiles[player]
    if not profile or #profile.pets>=PEN_CAPACITIES[profile.penLevel] then Progress:FireClient(player,"message","Your pen is full. Upgrade your pen first."); return end
    local catchDuration=math.max(0.8,kind.catchTime*(level.duration/2)*math.max(0.58,1-(profile.speedLevel-1)*0.105))
    activeByPlayer[player]=model
    reservedAnimals[model]=player
    Progress:FireClient(player,"start",catchDuration,model.Name)
    task.delay(catchDuration,function()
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

local function handleUpgrade(player,upgradeType)
    local profile=profiles[player]
    local coins=player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Coins")
    if not profile or not coins then return end
    if upgradeType=="speed" or upgradeType=="pen" then
        local key=upgradeType=="speed" and "speedLevel" or "penLevel"
        local costs=upgradeType=="speed" and SPEED_COSTS or PEN_COSTS
        local current=profile[key]
        if current>=#costs then Progress:FireClient(player,"message",upgradeType.." upgrade is maxed out."); return end
        local price=costs[current+1]
        if coins.Value<price then Progress:FireClient(player,"message","Need "..(price-coins.Value).." more coins."); return end
        coins.Value-=price; profile[key]+=1
        if upgradeType=="pen" then local slot=plotSlots[player]; local old=plots[player] and plots[player].folder; if old then old:Destroy() end; plots[player]=nil; createPen(player,slot); placeOwnedAnimals(player,profile) end
        Progress:FireClient(player,"upgradeType",upgradeType,profile[key],coins.Value); sendState(player); save(player); return
    end
    if profile.level>=#LEVELS then Progress:FireClient(player,"message","Your vacuum is already maxed out."); return end
    local nextLevel=LEVELS[profile.level+1]
    if coins.Value<nextLevel.cost then Progress:FireClient(player,"message","Need "..(nextLevel.cost-coins.Value).." more coins."); return end
    coins.Value-=nextLevel.cost; profile.level+=1
    Progress:FireClient(player,"upgrade",profile.level,coins.Value); sendState(player); save(player)
end
Upgrade.OnServerEvent:Connect(handleUpgrade)
local function unlockArea(player,areaId)
    local profile=profiles[player]; local coins=player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Coins"); local target=areaById[areaId]
    if not profile or not coins or not target or profile.unlockedAreas[areaId] then return end
    local index; for i,area in ipairs(AREAS) do if area.id==areaId then index=i; break end end
    if not index or index<=1 or not profile.unlockedAreas[AREAS[index-1].id] then Progress:FireClient(player,"message","Unlock the previous area first."); return end
    if coins.Value<target.cost then Progress:FireClient(player,"message","Need "..(target.cost-coins.Value).." more coins for "..target.name.."."); return end
    coins.Value-=target.cost; profile.unlockedAreas[areaId]=true
    Progress:FireClient(player,"areaUnlocked",areaId,coins.Value); sendState(player); save(player)
end
AreaUnlock.OnServerEvent:Connect(unlockArea)

local function setupShopPrompt()
    local decor=map and map:FindFirstChild("VacuumAnimalsSetDressing")
    local counter=decor and decor:FindFirstChild("ShopCounter")
    local prompt=counter and counter:FindFirstChild("UpgradePrompt")
    if prompt and prompt:IsA("ProximityPrompt") then
        prompt.Triggered:Connect(handleUpgrade)
    end
end
setupShopPrompt()

local function setupWorldAreas()
    if not map then return end
    local previous=map:FindFirstChild("VacuumWorldAreas"); if previous then previous:Destroy() end
    local world=Instance.new("Folder"); world.Name="VacuumWorldAreas"; world.Parent=map
    local island=map:FindFirstChild("MainIsland"); if island then island.Size=Vector3.new(190,2,700); island.Position=Vector3.new(0,-1,-185) end
    local path=map:FindFirstChild("MainWalkway"); if path then path.Size=Vector3.new(18,0.35,430); path.Position=Vector3.new(0,0.18,-220) end
    local function part(name,size,pos,color,material,parent,transparency) local p=Instance.new("Part"); p.Name=name;p.Size=size;p.Position=pos;p.Color=color;p.Material=material;p.Anchored=true;p.CanCollide=true;p.CanTouch=false;p.Transparency=transparency or 0;p.Parent=parent;return p end
    for index=2,#AREAS do
        local area=AREAS[index]; local center=(area.startZ+area.endZ)/2; local length=area.startZ-area.endZ
        part(area.id.."Floor",Vector3.new(140,0.55,length),Vector3.new(0,-0.1,center),area.color,area.material,world)
        part(area.id.."Path",Vector3.new(18,0.18,length),Vector3.new(0,0.26,center),Color3.fromRGB(205,211,172),Enum.Material.Cobblestone,world)
        for _,side in ipairs({-1,1}) do part(area.id.."Border",Vector3.new(1,8,length),Vector3.new(side*70,3.8,center),area.color:Lerp(Color3.new(0,0,0),0.35),Enum.Material.Rock,world) end
        local gateZ=area.startZ
        for _,side in ipairs({-1,1}) do part(area.id.."ArchPost",Vector3.new(1.2,9,1.2),Vector3.new(side*10,4.5,gateZ),area.color,Enum.Material.Neon,world) end
        part(area.id.."ArchTop",Vector3.new(21,1,1.2),Vector3.new(0,9,gateZ),area.color,Enum.Material.Neon,world)
        local sign=part(area.id.."Sign",Vector3.new(1,1,1),Vector3.new(0,8,gateZ+1.3),Color3.fromRGB(25,38,53),Enum.Material.SmoothPlastic,world,1);sign.CanCollide=false;sign.CanQuery=false
        local face=Instance.new("BillboardGui");face.Size=UDim2.fromOffset(320,82);face.StudsOffset=Vector3.new(0,1.5,0);face.AlwaysOnTop=true;face.MaxDistance=420;face.Parent=sign
        local label=Instance.new("TextLabel");label.Size=UDim2.fromScale(1,1);label.BackgroundColor3=Color3.fromRGB(23,36,51);label.BackgroundTransparency=0.05;label.Text=string.upper(area.name).."\n"..area.cost.." COINS";label.TextColor3=area.color;label.TextStrokeTransparency=0.15;label.TextScaled=true;label.Font=Enum.Font.GothamBlack;label.Parent=face;local round=Instance.new("UICorner");round.CornerRadius=UDim.new(0,12);round.Parent=label
        local prompt=Instance.new("ProximityPrompt");prompt.Name="Unlock"..area.id;prompt.ActionText="Unlock area";prompt.ObjectText=area.name.." • "..area.cost.." coins";prompt.HoldDuration=0.4;prompt.MaxActivationDistance=14;prompt.RequiresLineOfSight=false;prompt.Parent=sign;prompt.Triggered:Connect(function(player) unlockArea(player,area.id) end)
        local decoCount=area.id=="Dino" and 14 or area.id=="Volcano" and 10 or area.id=="Ocean" and 18 or 12
        for n=1,decoCount do
            local side=(n%2==0 and 1 or -1);local x=side*math.random(area.id=="Ocean" and 24 or 28,area.id=="Ocean" and 62 or 58);local z=area.endZ+math.random(8,length-8)
            if area.id=="Dino" then part("DinoTreeTrunk",Vector3.new(2.2,8,2.2),Vector3.new(x,4,z),Color3.fromRGB(101,76,49),Enum.Material.Wood,world);part("DinoCanopy",Vector3.new(8,5,8),Vector3.new(x,9,z),Color3.fromRGB(72+math.random(0,35),150,70),Enum.Material.Grass,world)
            elseif area.id=="Volcano" then part("BasaltPillar",Vector3.new(math.random(5,10),math.random(8,18),math.random(5,10)),Vector3.new(x,4,z),Color3.fromRGB(58,53,64),Enum.Material.Basalt,world);part("LavaGlow",Vector3.new(1.2,math.random(5,12),2),Vector3.new(x+2,4,z-1),Color3.fromRGB(255,91,36),Enum.Material.Neon,world)
            elseif area.id=="Ocean" then part("CoralStem",Vector3.new(1.2,math.random(3,8),1.2),Vector3.new(x,2,z),Color3.fromRGB(246,108,130),Enum.Material.Neon,world);part("CoralBloom",Vector3.new(4,2.5,4),Vector3.new(x,5,z),Color3.fromRGB(67+math.random(0,100),156,218),Enum.Material.Glass,world,0.15)
            else part("ShadowCrystal",Vector3.new(3,math.random(5,11),3),Vector3.new(x,3,z),Color3.fromRGB(116,72,221),Enum.Material.Neon,world,0.08) end
        end
    end
end
setupWorldAreas()

local function chooseAnimal(areaId)
    local total=0; for _,kind in ipairs(ANIMALS) do if kind.area==areaId then total+=kind.weight end end
    local roll=math.random()*math.max(total,1)
    for _,kind in ipairs(ANIMALS) do if kind.area==areaId then roll-=kind.weight;if roll<=0 then return kind end end end
    for _,kind in ipairs(ANIMALS) do if kind.area==areaId then return kind end end;return ANIMALS[1]
end
local function randomPosition(areaId) local a=areaById[areaId] or AREAS[1];return Vector3.new(math.random(-55,55),1.7,math.random(math.floor(a.endZ+8),math.floor(a.startZ-8))) end
local function pickSpawnArea() local ids={"Meadow"};for _,p in pairs(profiles) do for _,a in ipairs(AREAS) do if a.id~="Meadow" and p.unlockedAreas[a.id] and not table.find(ids,a.id) then table.insert(ids,a.id) end end end;return ids[math.random(1,#ids)] end
local TweenService=game:GetService("TweenService")
local function wander(model) task.spawn(function() local kind=animalByName[model:GetAttribute("Kind")];local area=kind and areaById[kind.area];if not area then return end;while model.Parent==wild do task.wait(math.random(3,7));if model.Parent~=wild or reservedAnimals[model] or not model.PrimaryPart then continue end;local goal=randomPosition(area.id);local current=model:GetPivot().Position;goal=Vector3.new(math.clamp(goal.X,current.X-12,current.X+12),current.Y,math.clamp(goal.Z,current.Z-12,current.Z+12));local mover=Instance.new("CFrameValue");mover.Value=CFrame.lookAt(current,Vector3.new(goal.X,current.Y,goal.Z));local conn=mover:GetPropertyChangedSignal("Value"):Connect(function() if model.Parent==wild and not reservedAnimals[model] then model:PivotTo(mover.Value) end end);local tween=TweenService:Create(mover,TweenInfo.new(math.random(2,4),Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{Value=CFrame.lookAt(goal,Vector3.new(current.X,goal.Y,current.Z))});tween:Play();tween.Completed:Wait();conn:Disconnect();mover:Destroy() end end) end
for _,existing in ipairs(wild:GetChildren()) do existing:Destroy() end
for _,kind in ipairs(ANIMALS) do if kind.area=="Meadow" then local m=makeAnimal(kind,randomPosition("Meadow"),wild);wander(m) end end
for _=1,10 do local m=makeAnimal(chooseAnimal("Meadow"),randomPosition("Meadow"),wild);wander(m) end
task.spawn(function() while true do task.wait(2.4);if #wild:GetChildren()<50 then local area=pickSpawnArea();local m=makeAnimal(chooseAnimal(area),randomPosition(area),wild);wander(m) end end end)
print("VacuumAnimalsServer ready: "..#AREAS.." areas, "..#ANIMALS.." species, rarity gates, moving wildlife")



