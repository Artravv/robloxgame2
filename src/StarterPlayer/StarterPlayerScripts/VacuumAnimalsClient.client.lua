-- VacuumAnimalsClient: cross-platform vacuum controls, tool visuals and HUD
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local UserInputService=game:GetService("UserInputService")
local GuiService=game:GetService("GuiService")
local RunService=game:GetService("RunService")

local player=Players.LocalPlayer
local remotes=ReplicatedStorage:WaitForChild("VacuumAnimalsRemotes")
local Catch=remotes:WaitForChild("Catch")
local Upgrade=remotes:WaitForChild("Upgrade")
local Progress=remotes:WaitForChild("Progress")
local Sync=remotes:WaitForChild("Sync")
local levels={
    {name="Pocket Vacuum",range=48,duration=2.0,cost=0,color=Color3.fromRGB(57,190,224)},
    {name="Copper Vacuum",range=65,duration=1.6,cost=75,color=Color3.fromRGB(238,143,69)},
    {name="Turbo Vacuum",range=90,duration=1.2,cost=220,color=Color3.fromRGB(168,102,255)},
}
local level=1
local petCount=0
local coinRate=0
local held=false
local liveBeam
local targetAttachment
local vacuumTip
local liveFraction=0
local liveDuration=2

local gui=Instance.new("ScreenGui")
gui.Name="VacuumAnimalsUI"
gui.ResetOnSpawn=false
gui.DisplayOrder=20
gui.IgnoreGuiInset=false
gui.Parent=player:WaitForChild("PlayerGui")
local function corner(object,radius)
    local c=Instance.new("UICorner")
    c.CornerRadius=UDim.new(0,radius or 12)
    c.Parent=object
end
local function text(parent,name,content,size,pos,textSize,color,font)
    local t=Instance.new("TextLabel")
    t.Name=name
    t.Size=size
    t.Position=pos
    t.BackgroundTransparency=1
    t.Text=content
    t.TextColor3=color or Color3.new(1,1,1)
    t.TextSize=textSize or 18
    t.TextScaled=false
    t.TextWrapped=true
    t.Font=font or Enum.Font.GothamBold
    t.TextXAlignment=Enum.TextXAlignment.Left
    t.Parent=parent
    local limit=Instance.new("UITextSizeConstraint")
    limit.MinTextSize=12
    limit.MaxTextSize=textSize or 18
    limit.Parent=t
    return t
end
local function panel(name,size,pos,color)
    local f=Instance.new("Frame")
    f.Name=name
    f.Size=size
    f.Position=pos
    f.BackgroundColor3=color or Color3.fromRGB(24,38,53)
    f.BackgroundTransparency=0.04
    f.Parent=gui
    corner(f,16)
    return f
end

local titlePanel=panel("TitlePanel",UDim2.fromOffset(330,44),UDim2.new(0,16,0,14),Color3.fromRGB(22,39,57))
local title=text(titlePanel,"Title","VACUUM ANIMALS!",UDim2.new(1,-20,1,-6),UDim2.new(0,12,0,3),23,Color3.fromRGB(255,218,87),Enum.Font.GothamBlack)
local coinPanel=panel("CoinPanel",UDim2.fromOffset(255,64),UDim2.new(0,16,0,66),Color3.fromRGB(24,38,53))
local coinText=text(coinPanel,"CoinText","Coins: 50",UDim2.new(1,-22,0,34),UDim2.new(0,12,0,4),27,Color3.fromRGB(255,221,92),Enum.Font.GothamBlack)
local penText=text(coinPanel,"PenText","Pets: 0  •  +0 coins / 10 sec",UDim2.new(1,-22,0,21),UDim2.new(0,12,0,39),13,Color3.fromRGB(193,218,231),Enum.Font.GothamMedium)

local shop=panel("ShopPanel",UDim2.fromOffset(300,213),UDim2.new(1,-316,0,14),Color3.fromRGB(25,41,59))
local shopHeader=text(shop,"ShopHeader","VACUUM SHOP",UDim2.new(1,-24,0,30),UDim2.new(0,14,0,10),22,Color3.fromRGB(255,218,87),Enum.Font.GothamBlack)
local currentText=text(shop,"CurrentVacuum","Equipped: Pocket Vacuum",UDim2.new(1,-24,0,27),UDim2.new(0,14,0,43),15,Color3.fromRGB(220,234,242))
local statsText=text(shop,"VacuumStats","Range 48 studs  •  Catch 2.0 sec",UDim2.new(1,-24,0,25),UDim2.new(0,14,0,69),14,Color3.fromRGB(182,211,226),Enum.Font.GothamMedium)
local pricesText=text(shop,"Prices","POCKET Free\nCOPPER 75 coins  •  TURBO 220 coins",UDim2.new(1,-24,0,43),UDim2.new(0,14,0,96),13,Color3.fromRGB(242,232,210),Enum.Font.GothamMedium)
local upgradeButton=Instance.new("TextButton")
upgradeButton.Name="UpgradeButton"
upgradeButton.Size=UDim2.new(1,-28,0,48)
upgradeButton.Position=UDim2.new(0,14,1,-59)
upgradeButton.BackgroundColor3=Color3.fromRGB(54,151,98)
upgradeButton.TextColor3=Color3.new(1,1,1)
upgradeButton.TextSize=17
upgradeButton.TextWrapped=true
upgradeButton.Font=Enum.Font.GothamBlack
upgradeButton.AutoButtonColor=true
upgradeButton.Parent=shop
corner(upgradeButton,12)

local guide=panel("GuidePanel",UDim2.fromOffset(330,102),UDim2.new(0,16,1,-120),Color3.fromRGB(24,38,53))
text(guide,"GuideTitle","HOW TO PLAY",UDim2.new(1,-18,0,23),UDim2.new(0,12,0,7),16,Color3.fromRGB(255,218,87),Enum.Font.GothamBlack)
text(guide,"GuideSteps","1  Walk into PET MEADOW\n2  Aim at a pet and hold to vacuum\n3  Take pets home; earn coins; upgrade",UDim2.new(1,-20,0,66),UDim2.new(0,12,0,31),14,Color3.fromRGB(236,243,248),Enum.Font.GothamMedium)

local catchHint=panel("CatchHint",UDim2.fromOffset(350,42),UDim2.new(0.5,-175,1,-58),Color3.fromRGB(25,47,63))
local hintText=text(catchHint,"HintText","HOLD LEFT MOUSE  •  AIM AT A PET",UDim2.new(1,-20,1,-6),UDim2.new(0,10,0,3),16,Color3.fromRGB(220,245,255),Enum.Font.GothamBlack)
local catchButton=Instance.new("TextButton")
catchButton.Name="CatchButton"
catchButton.Size=UDim2.fromOffset(170,82)
catchButton.AnchorPoint=Vector2.new(1,1)
catchButton.Position=UDim2.new(1,-18,1,-22)
catchButton.BackgroundColor3=Color3.fromRGB(33,147,216)
catchButton.Text="HOLD TO\nVACUUM"
catchButton.TextColor3=Color3.new(1,1,1)
catchButton.TextSize=20
catchButton.TextWrapped=true
catchButton.Font=Enum.Font.GothamBlack
catchButton.Visible=false
catchButton.Parent=gui
corner(catchButton,22)

local progressBack=Instance.new("Frame")
progressBack.Name="CatchProgress"
progressBack.Size=UDim2.fromOffset(360,58)
progressBack.AnchorPoint=Vector2.new(0.5,1)
progressBack.Position=UDim2.new(0.5,0,1,-76)
progressBack.BackgroundColor3=Color3.fromRGB(22,37,52)
progressBack.Visible=false
progressBack.ClipsDescendants=true
progressBack.Parent=gui
corner(progressBack,14)
local progressFill=Instance.new("Frame")
progressFill.Name="Fill"
progressFill.Size=UDim2.fromScale(0,1)
progressFill.BackgroundColor3=Color3.fromRGB(61,205,132)
progressFill.Parent=progressBack
corner(progressFill,14)
local progressText=text(progressBack,"ProgressText","Vacuuming...",UDim2.new(1,-24,1,-8),UDim2.new(0,12,0,4),18,Color3.new(1,1,1),Enum.Font.GothamBlack)
progressText.ZIndex=4
local toast=text(gui,"Toast","",UDim2.fromOffset(380,42),UDim2.new(0.5,-190,0.22,0),18,Color3.fromRGB(255,240,172),Enum.Font.GothamBlack)
toast.BackgroundColor3=Color3.fromRGB(27,42,59)
toast.BackgroundTransparency=0.08
local targetInfo=panel("TargetInfo",UDim2.fromOffset(360,46),UDim2.new(0.5,-180,1,-176),Color3.fromRGB(28,48,66))
targetInfo.Visible=false
local targetText=text(targetInfo,"TargetText","",UDim2.new(1,-18,1,-6),UDim2.new(0,9,0,3),15,Color3.fromRGB(255,235,174),Enum.Font.GothamBlack)
targetText.TextXAlignment=Enum.TextXAlignment.Center
targetText.ZIndex=25
targetInfo.ZIndex=24
local currentTarget
local highlight=Instance.new("Highlight")
highlight.Name="VacuumTargetHighlight"
highlight.FillColor=Color3.fromRGB(255,219,92)
highlight.FillTransparency=0.82
highlight.OutlineColor=Color3.fromRGB(255,240,172)
highlight.OutlineTransparency=0.05
highlight.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
highlight.Parent=workspace

toast.Visible=false
corner(toast,12)

local function refreshShop()
    local current=levels[level]
    currentText.Text="Equipped: "..current.name
    statsText.Text=string.format("Range %d studs  •  Catch %.1f sec",current.range,current.duration)
    if level>=#levels then
        upgradeButton.Text="MAX LEVEL  •  TURBO VACUUM"
        upgradeButton.BackgroundColor3=Color3.fromRGB(75,115,91)
    else
        local nextLevel=levels[level+1]
        upgradeButton.Text=string.format("BUY %s  •  %d COINS",string.upper(nextLevel.name),nextLevel.cost)
        upgradeButton.BackgroundColor3=nextLevel.color
    end
end
local function showToast(message)
    toast.Text=message
    toast.Visible=true
    local mark=os.clock()
    toast:SetAttribute("ShownAt",mark)
    task.delay(2.3,function()
        if toast.Parent and toast:GetAttribute("ShownAt")==mark then toast.Visible=false end
    end)
end
local function refreshInputHint()
    local touch=UserInputService.PreferredInput==Enum.PreferredInput.Touch
    catchButton.Visible=touch
    catchHint.Visible=not touch
end
refreshInputHint()
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshInputHint)

local function removeVacuumVisual(character)
    local old=character:FindFirstChild("VacuumVisual")
    if old then old:Destroy() end
    vacuumTip=nil
end
local function addVacuumVisual(character)
    removeVacuumVisual(character)
    local hand=character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
    if not hand or not hand:IsA("BasePart") then return end
    local model=Instance.new("Model")
    model.Name="VacuumVisual"
    model.Parent=character
    local function toolPart(name,size,relative,color,shape)
        local part=Instance.new("Part")
        part.Name=name
        part.Size=size
        part.Color=color
        part.Material=Enum.Material.Metal
        part.Anchored=false
        part.CanCollide=false
        part.CanTouch=false
        part.CanQuery=false
        part.Massless=true
        if shape then part.Shape=shape end
        part.CFrame=hand.CFrame*relative
        part.Parent=model
        local weld=Instance.new("WeldConstraint")
        weld.Part0=hand
        weld.Part1=part
        weld.Parent=part
        return part
    end
    local body=toolPart("Canister",Vector3.new(0.8,1.15,0.8),CFrame.new(0,-0.4,0.05)*CFrame.Angles(0,0,math.rad(90)),levels[level].color,Enum.PartType.Cylinder)
    body.Material=Enum.Material.Metal
    toolPart("Grip",Vector3.new(0.28,0.75,0.28),CFrame.new(0,-0.7,0.34),Color3.fromRGB(34,42,51))
    toolPart("Hose",Vector3.new(0.34,0.34,1.25),CFrame.new(0,-0.38,-0.88),Color3.fromRGB(43,58,72))
    local nozzle=toolPart("Nozzle",Vector3.new(0.94,0.48,0.54),CFrame.new(0,-0.42,-1.63),Color3.fromRGB(57,190,224))
    local band=toolPart("NozzleBand",Vector3.new(1,0.12,0.58),CFrame.new(0,-0.42,-1.67),Color3.fromRGB(236,247,251))
    band.Material=Enum.Material.Neon
    local attachment=Instance.new("Attachment")
    attachment.Name="VacuumNozzle"
    attachment.Position=Vector3.new(0,0,-0.28)
    attachment.Parent=nozzle
    vacuumTip=attachment
end
local function onCharacter(character)
    task.wait(0.45)
    if character.Parent then addVacuumVisual(character) end
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then task.spawn(onCharacter,player.Character) end

local function findTarget()
    local camera=workspace.CurrentCamera
    local folder=workspace:FindFirstChild("WildAnimals")
    if not camera or not folder then return nil end
    local origin,direction
    if UserInputService.PreferredInput==Enum.PreferredInput.Touch or UserInputService.PreferredInput==Enum.PreferredInput.Gamepad then
        local ray=camera:ViewportPointToRay(camera.ViewportSize.X*0.5,camera.ViewportSize.Y*0.48)
        origin=ray.Origin
        direction=ray.Direction*levels[level].range
    else
        local mouse=player:GetMouse()
        local inset=GuiService:GetGuiInset()
        local ray=camera:ViewportPointToRay(mouse.X,mouse.Y)
        origin=ray.Origin
        direction=ray.Direction*levels[level].range
    end
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances={player.Character}
    local hit=workspace:Raycast(origin,direction,params)
    local model=hit and hit.Instance and hit.Instance:FindFirstAncestorOfClass("Model")
    if model and model.Parent==folder and model:GetAttribute("Kind") then return model end
    return nil
end

local function clearBeam()
    if liveBeam then liveBeam:Destroy();liveBeam=nil end
    if targetAttachment then targetAttachment:Destroy();targetAttachment=nil end
end
local function stopCatch(sendEnd)
    if sendEnd and held then Catch:FireServer("end") end
    held=false
    clearBeam()
    progressBack.Visible=false
    progressFill.Size=UDim2.fromScale(0,1)
end
local function beginCatch()
    if held then return end
    local target=findTarget()
    if not target then
        showToast("Aim at a pet in the meadow.")
        return
    end
    held=true
    liveDuration=levels[level].duration
    liveFraction=0
    progressText.Text="LOCKING ON: "..target.Name
    progressBack.Visible=true
    progressFill.Size=UDim2.fromScale(0,1)
    if vacuumTip and target.PrimaryPart then
        targetAttachment=Instance.new("Attachment")
        targetAttachment.Name="VacuumTarget"
        targetAttachment.Parent=target.PrimaryPart
        local beam=Instance.new("Beam")
        beam.Name="VacuumBeam"
        beam.Attachment0=vacuumTip
        beam.Attachment1=targetAttachment
        beam.Width0=0.72
        beam.Width1=0.22
        beam.FaceCamera=true
        beam.LightEmission=0.75
        beam.Color=ColorSequence.new(levels[level].color,Color3.fromRGB(215,255,255))
        beam.Parent=vacuumTip
        liveBeam=beam
    end
    Catch:FireServer("begin",target)
end

local lastTargetRefresh=0
RunService.RenderStepped:Connect(function(dt)
    if held and progressBack.Visible then
        liveFraction=math.min(1,liveFraction+dt/math.max(liveDuration,0.1))
        progressFill.Size=UDim2.fromScale(liveFraction,1)
    elseif os.clock()-lastTargetRefresh>0.12 then
        lastTargetRefresh=os.clock()
        currentTarget=findTarget()
        highlight.Adornee=currentTarget
        if currentTarget then
            local kind=currentTarget:GetAttribute("Kind") or currentTarget.Name
            local rarity=currentTarget:GetAttribute("Rarity") or "PET"
            local rate=currentTarget:GetAttribute("CoinRate") or 0
            targetText.Text=string.upper(kind).."  •  "..string.upper(rarity).."  •  +"..rate.." COINS / 10 SEC"
            targetInfo.Visible=true
        else
            targetInfo.Visible=false
        end
    end
end)

upgradeButton.Activated:Connect(function() Upgrade:FireServer() end)
Progress.OnClientEvent:Connect(function(action,a,b,c,d)
    if action=="state" then
        coinText.Text="Coins: "..tostring(a)
        level=math.clamp(tonumber(b) or 1,1,#levels)
        petCount=tonumber(c) or 0
        coinRate=tonumber(d) or 0
        penText.Text=string.format("Pets: %d  •  +%d coins / 10 sec",petCount,coinRate)
        refreshShop()
    elseif action=="coins" then
        coinText.Text="Coins: "..tostring(a)
        coinRate=tonumber(b) or coinRate
        penText.Text=string.format("Pets: %d  •  +%d coins / 10 sec",petCount,coinRate)
    elseif action=="start" then
        liveDuration=tonumber(a) or levels[level].duration
        progressText.Text="VACUUMING "..string.upper(tostring(b)).."..."
    elseif action=="caught" then
        stopCatch(false)
        showToast("PET CAUGHT: "..string.upper(tostring(a)).."! Check your pen.")
    elseif action=="upgrade" then
        level=math.clamp(tonumber(a) or level,1,#levels)
        coinText.Text="Coins: "..tostring(b)
        refreshShop()
        showToast("UPGRADED: "..string.upper(levels[level].name))
        removeVacuumVisual(player.Character or Instance.new("Model"))
        if player.Character then addVacuumVisual(player.Character) end
    elseif action=="cancel" then
        stopCatch(false)
        showToast("Catch cancelled. Stay close to the pet.")
    elseif action=="message" then
        stopCatch(false)
        showToast(tostring(a))
    end
end)

local function bindInput()
    local folder=ReplicatedStorage:FindFirstChild("Inputs")
    local context=folder and folder:FindFirstChild("PlayContext")
    local action=context and context:FindFirstChild("VacuumCatch")
    local touchBinding=action and action:FindFirstChild("TouchBinding")
    local actionConnected=false
    if action and touchBinding then
        local ok=pcall(function() touchBinding.UIButton=catchButton end)
        if ok then
            action.Pressed:Connect(beginCatch)
            action.Released:Connect(function() stopCatch(true) end)
            actionConnected=true
        end
    end
    if not actionConnected then
        UserInputService.InputBegan:Connect(function(input,processed)
            if processed then return end
            if input.UserInputType==Enum.UserInputType.MouseButton1 or input.KeyCode==Enum.KeyCode.ButtonR2 then beginCatch() end
        end)
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType==Enum.UserInputType.MouseButton1 or input.KeyCode==Enum.KeyCode.ButtonR2 then stopCatch(true) end
        end)
        catchButton.InputBegan:Connect(function(input)
            if input.UserInputType==Enum.UserInputType.Touch then beginCatch() end
        end)
        catchButton.InputEnded:Connect(function(input)
            if input.UserInputType==Enum.UserInputType.Touch then stopCatch(true) end
        end)
    end
end
bindInput()
task.defer(function() Sync:FireServer() end)

