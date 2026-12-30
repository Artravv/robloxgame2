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
local AreaUnlock=remotes:WaitForChild("AreaUnlock")
local areas={{id="Meadow",name="PET MEADOW",cost=0},{id="Dino",name="DINO VALLEY",cost=250},{id="Volcano",name="VOLCANO RIDGE",cost=900},{id="Ocean",name="DEEP OCEAN",cost=2600},{id="Shadow",name="SHADOW CAVERNS",cost=7000}}
local speedCosts={0,180,520,1200,2600}
local penCosts={0,150,500,1300,3000}
local penCaps={12,20,32,48,72}
local levels={
    {name="Pocket Vacuum",range=48,duration=2.0,cost=0,power=1,color=Color3.fromRGB(56,184,218),accent=Color3.fromRGB(220,249,255),material=Enum.Material.SmoothPlastic},
    {name="Copper Vacuum",range=58,duration=1.8,cost=75,power=2,color=Color3.fromRGB(203,112,54),accent=Color3.fromRGB(255,201,112),material=Enum.Material.Metal},
    {name="Turbo Vacuum",range=70,duration=1.6,cost=220,power=3,color=Color3.fromRGB(129,76,220),accent=Color3.fromRGB(222,133,255),material=Enum.Material.Metal},
    {name="Neon Vacuum",range=84,duration=1.4,cost=520,power=4,color=Color3.fromRGB(47,184,132),accent=Color3.fromRGB(141,255,194),material=Enum.Material.Neon},
    {name="Crystal Vacuum",range=100,duration=1.2,cost=1200,power=5,color=Color3.fromRGB(82,174,225),accent=Color3.fromRGB(226,250,255),material=Enum.Material.Glass},
    {name="Galaxy Vacuum",range=118,duration=1.05,cost=2800,power=6,color=Color3.fromRGB(77,65,161),accent=Color3.fromRGB(255,105,203),material=Enum.Material.Metal},
    {name="Quantum Vacuum",range=138,duration=0.9,cost=6800,power=7,color=Color3.fromRGB(47,56,66),accent=Color3.fromRGB(144,255,74),material=Enum.Material.Metal},
    {name="Rainbow Vacuum",range=160,duration=0.75,cost=16000,power=8,color=Color3.fromRGB(239,92,139),accent=Color3.fromRGB(93,243,235),material=Enum.Material.Neon},
}
local level=1
local speedLevel=1
local penLevel=1
local unlockedAreas={Meadow=true}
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

local shopLauncher=Instance.new("TextButton")
shopLauncher.Name="ShopLauncher"
shopLauncher.Size=UDim2.fromOffset(190,54)
shopLauncher.AnchorPoint=Vector2.new(1,0)
shopLauncher.Position=UDim2.new(1,-16,0,16)
shopLauncher.BackgroundColor3=Color3.fromRGB(245,174,65)
shopLauncher.Text="🛒  VACUUM STORE"
shopLauncher.TextColor3=Color3.fromRGB(32,38,47)
shopLauncher.TextSize=17
shopLauncher.Font=Enum.Font.GothamBlack
shopLauncher.Parent=gui
corner(shopLauncher,15)

local shop=panel("ShopPanel",UDim2.new(0.9,0,0.78,0),UDim2.new(0.5,0,0.5,0),Color3.fromRGB(20,32,49))
shop.AnchorPoint=Vector2.new(1,0)
shop.Position=UDim2.new(1,-16,0,6)
shop.Visible=false
shop.ZIndex=10
local shopLimit=Instance.new("UISizeConstraint")
shopLimit.MinSize=Vector2.new(300,360)
shopLimit.MaxSize=Vector2.new(470,600)
shopLimit.Parent=shop
local function fitShop()
    local camera=workspace.CurrentCamera
    local viewport=camera and camera.ViewportSize or Vector2.new(1280,720)
    shop.Size=UDim2.fromOffset(math.min(470,viewport.X-32),math.min(600,viewport.Y-100))
end
fitShop()
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitShop)
end

local shopHeader=text(shop,"ShopHeader","THE VACUUM GARAGE",UDim2.new(1,-72,0,38),UDim2.new(0,20,0,14),25,Color3.fromRGB(255,218,87),Enum.Font.GothamBlack)
shopHeader.ZIndex=11
local shopSub=text(shop,"ShopSub","Tune your vacuum, add pen slots, and unlock new biomes.",UDim2.new(1,-44,0,38),UDim2.new(0,20,0,51),13,Color3.fromRGB(199,216,231),Enum.Font.GothamMedium)
shopSub.ZIndex=11
local shopClose=Instance.new("TextButton")
shopClose.Name="CloseShop"
shopClose.Size=UDim2.fromOffset(38,38)
shopClose.Position=UDim2.new(1,-52,0,13)
shopClose.BackgroundColor3=Color3.fromRGB(45,62,81)
shopClose.Text="X"
shopClose.TextColor3=Color3.new(1,1,1)
shopClose.TextSize=18
shopClose.Font=Enum.Font.GothamBlack
shopClose.Parent=shop
shopClose.ZIndex=12
corner(shopClose,12)

local currentCard=Instance.new("Frame")
currentCard.Name="EquippedCard"
currentCard.Size=UDim2.new(1,-36,0,64)
currentCard.Position=UDim2.new(0,18,0,98)
currentCard.BackgroundColor3=Color3.fromRGB(39,59,80)
currentCard.Parent=shop
currentCard.ZIndex=11
corner(currentCard,14)
local currentText=text(currentCard,"CurrentVacuum","EQUIPPED  •  Pocket Vacuum",UDim2.new(1,-18,0,25),UDim2.new(0,12,0,7),16,Color3.fromRGB(250,233,182),Enum.Font.GothamBlack)
currentText.ZIndex=12
local statsText=text(currentCard,"VacuumStats","RANGE 42 STUDS  •  CATCH 2.0 SEC",UDim2.new(1,-18,0,22),UDim2.new(0,12,0,34),13,Color3.fromRGB(214,231,242),Enum.Font.GothamBold)
statsText.ZIndex=12

local tierList=Instance.new("ScrollingFrame")
tierList.Name="VacuumCatalog"
tierList.Size=UDim2.new(1,-32,1,-234)
tierList.Position=UDim2.new(0,16,0,222)
tierList.BackgroundTransparency=1
tierList.BorderSizePixel=0
tierList.ScrollBarThickness=6
tierList.ScrollBarImageColor3=Color3.fromRGB(113,169,202)
tierList.CanvasSize=UDim2.new()
tierList.AutomaticCanvasSize=Enum.AutomaticSize.Y
tierList.ScrollingDirection=Enum.ScrollingDirection.Y
tierList.Parent=shop
tierList.ZIndex=11
local tierLayout=Instance.new("UIListLayout")
tierLayout.Padding=UDim.new(0,8)
tierLayout.SortOrder=Enum.SortOrder.LayoutOrder
tierLayout.Parent=tierList
local tierPadding=Instance.new("UIPadding")
tierPadding.PaddingBottom=UDim.new(0,8)
tierPadding.Parent=tierList
local tierCards={}
local coinBalance=50
local tabBar=Instance.new("Frame");tabBar.Name="ShopTabs";tabBar.Size=UDim2.new(1,-32,0,38);tabBar.Position=UDim2.new(0,16,0,168);tabBar.BackgroundTransparency=1;tabBar.Parent=shop;tabBar.ZIndex=12
local function makeTab(name,label,x)
    local b=Instance.new("TextButton");b.Name=name;b.Size=UDim2.new(1/3,-5,1,0);b.Position=UDim2.new(x,0,0,0);b.BackgroundColor3=Color3.fromRGB(54,85,110);b.Text=label;b.TextColor3=Color3.new(1,1,1);b.TextSize=12;b.Font=Enum.Font.GothamBlack;b.Parent=tabBar;b.ZIndex=12;corner(b,10);return b
end
local vacuumTab=makeTab("VacuumTab","VACUUMS",0)
local upgradeTab=makeTab("UpgradeTab","UPGRADES",1/3)
local areaTab=makeTab("AreaTab","AREAS",2/3)
local function newShopList(name)
    local list=Instance.new("ScrollingFrame");list.Name=name;list.Size=UDim2.new(1,-32,1,-234);list.Position=UDim2.new(0,16,0,222);list.BackgroundTransparency=1;list.BorderSizePixel=0;list.ScrollBarThickness=6;list.ScrollBarImageColor3=Color3.fromRGB(113,169,202);list.AutomaticCanvasSize=Enum.AutomaticSize.Y;list.ScrollingDirection=Enum.ScrollingDirection.Y;list.Visible=false;list.Parent=shop;list.ZIndex=11
    local layout=Instance.new("UIListLayout");layout.Padding=UDim.new(0,8);layout.SortOrder=Enum.SortOrder.LayoutOrder;layout.Parent=list
    local pad=Instance.new("UIPadding");pad.PaddingBottom=UDim.new(0,8);pad.Parent=list
    return list
end
local upgradeList=newShopList("PlayerUpgradeCatalog")
local areaList=newShopList("AreaCatalog")
local upgradeCards={}
local function addShopCard(list,key,titleText,detailText,buttonText,color)
    local row=Instance.new("Frame");row.Name=key;row.Size=UDim2.new(1,-8,0,72);row.BackgroundColor3=Color3.fromRGB(30,46,64);row.Parent=list;row.ZIndex=11;corner(row,13)
    local titleLabel=text(row,"Title",titleText,UDim2.new(1,-130,0,25),UDim2.new(0,14,0,7),16,Color3.fromRGB(245,249,252),Enum.Font.GothamBlack);titleLabel.ZIndex=12
    local detail=text(row,"Detail",detailText,UDim2.new(1,-130,0,30),UDim2.new(0,14,0,35),12,Color3.fromRGB(180,204,222),Enum.Font.GothamMedium);detail.ZIndex=12
    local buy=Instance.new("TextButton");buy.Name="BuyButton";buy.Size=UDim2.fromOffset(112,48);buy.AnchorPoint=Vector2.new(1,0.5);buy.Position=UDim2.new(1,-9,0.5,0);buy.BackgroundColor3=color;buy.Text=buttonText;buy.TextColor3=Color3.new(1,1,1);buy.TextSize=12;buy.TextWrapped=true;buy.Font=Enum.Font.GothamBlack;buy.Parent=row;buy.ZIndex=13;corner(buy,11)
    upgradeCards[key]={button=buy,detail=detail};return buy
end
local speedButton=addShopCard(upgradeList,"SpeedUpgrade","VACUUM SPEED","Shorten every animal's catch time.","",Color3.fromRGB(67,154,220))
speedButton.Activated:Connect(function() if speedLevel<#speedCosts then Upgrade:FireServer("speed") end end)
local penButton=addShopCard(upgradeList,"PenUpgrade","BIGGER PENS","Add animal slots and expand your yard.","",Color3.fromRGB(70,183,120))
penButton.Activated:Connect(function() if penLevel<#penCosts then Upgrade:FireServer("pen") end end)
local areaButtons={}
for _,area in ipairs(areas) do
    local button=addShopCard(areaList,"Area"..area.id,area.name,"New species and higher coin rewards.","",Color3.fromRGB(91,140,183))
    areaButtons[area.id]=button
    button.Activated:Connect(function() if area.id~="Meadow" then AreaUnlock:FireServer(area.id) end end)
end
local function selectShopTab(which)
    tierList.Visible=which=="Vacuum";upgradeList.Visible=which=="Upgrades";areaList.Visible=which=="Areas"
    vacuumTab.BackgroundColor3=which=="Vacuum" and Color3.fromRGB(52,151,204) or Color3.fromRGB(54,85,110)
    upgradeTab.BackgroundColor3=which=="Upgrades" and Color3.fromRGB(52,151,204) or Color3.fromRGB(54,85,110)
    areaTab.BackgroundColor3=which=="Areas" and Color3.fromRGB(52,151,204) or Color3.fromRGB(54,85,110)
end
vacuumTab.Activated:Connect(function() selectShopTab("Vacuum") end)
upgradeTab.Activated:Connect(function() selectShopTab("Upgrades") end)
areaTab.Activated:Connect(function() selectShopTab("Areas") end)
selectShopTab("Vacuum")
for index,item in ipairs(levels) do
    local row=Instance.new("Frame")
    row.Name="VacuumTier"..index
    row.Size=UDim2.new(1,-8,0,68)
    row.BackgroundColor3=Color3.fromRGB(30,46,64)
    row.LayoutOrder=index
    row.Parent=tierList
    row.ZIndex=11
    corner(row,13)
    local swatch=Instance.new("Frame")
    swatch.Name="Color"
    swatch.Size=UDim2.fromOffset(9,48)
    swatch.Position=UDim2.new(0,8,0.5,-24)
    swatch.BackgroundColor3=item.color
    swatch.Parent=row
    swatch.ZIndex=12
    corner(swatch,5)
    local nameLabel=text(row,"TierName",item.name,UDim2.new(1,-144,0,23),UDim2.new(0,24,0,7),15,Color3.fromRGB(245,249,252),Enum.Font.GothamBlack)
    nameLabel.ZIndex=12
    local statLabel=text(row,"TierStats",string.format("%d range  •  %.2f sec",item.range,item.duration),UDim2.new(1,-144,0,20),UDim2.new(0,24,0,37),12,Color3.fromRGB(180,204,222),Enum.Font.GothamMedium)
    statLabel.ZIndex=12
    local buy=Instance.new("TextButton")
    buy.Name="BuyButton"
    buy.Size=UDim2.fromOffset(112,46)
    buy.AnchorPoint=Vector2.new(1,0.5)
    buy.Position=UDim2.new(1,-9,0.5,0)
    buy.BackgroundColor3=item.color
    buy.TextColor3=Color3.new(1,1,1)
    buy.TextSize=12
    buy.TextWrapped=true
    buy.Font=Enum.Font.GothamBlack
    buy.Parent=row
    buy.ZIndex=13
    corner(buy,11)
    tierCards[index]={button=buy,swatch=swatch,row=row}
    buy.Activated:Connect(function()
        if index==level+1 then Upgrade:FireServer() end
    end)
end
shopLauncher.Activated:Connect(function() shop.Visible=true end)
shopClose.Activated:Connect(function() shop.Visible=false end)

local guide=panel("GuidePanel",UDim2.fromOffset(330,102),UDim2.new(0,16,1,-120),Color3.fromRGB(24,38,53))
text(guide,"GuideTitle","HOW TO PLAY",UDim2.new(1,-18,0,23),UDim2.new(0,12,0,7),16,Color3.fromRGB(255,218,87),Enum.Font.GothamBlack)
text(guide,"GuideSteps","1  Catch pets in the meadow\n2  Upgrade power for rare animals\n3  Spend coins to unlock new biomes\n4  Grow your pen and earn faster",UDim2.new(1,-20,0,66),UDim2.new(0,12,0,31),14,Color3.fromRGB(236,243,248),Enum.Font.GothamMedium)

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
    currentText.Text="EQUIPPED  •  "..current.name
    statsText.Text=string.format("RANGE %d STUDS  •  POWER %d  •  RARITY GATES",current.range,current.power)
    for index,item in ipairs(levels) do
        local card=tierCards[index]
        local button=card.button
        card.swatch.BackgroundColor3=item.color
        if index<level then
            button.Text="OWNED"
            button.BackgroundColor3=Color3.fromRGB(57,79,91)
            button.Active=false
            button.AutoButtonColor=false
        elseif index==level then
            button.Text="EQUIPPED"
            button.BackgroundColor3=Color3.fromRGB(58,125,94)
            button.Active=false
            button.AutoButtonColor=false
        elseif index==level+1 then
            local shortfall=math.max(0,item.cost-coinBalance)
            button.Text=if shortfall>0 then string.format("%d COINS\nNEED %d",item.cost,shortfall) else string.format("BUY\n%d COINS",item.cost)
            button.BackgroundColor3=item.color
            button.Active=true
            button.AutoButtonColor=true
        else
            button.Text=string.format("LOCKED\n%d COINS",item.cost)
            button.BackgroundColor3=Color3.fromRGB(53,62,75)
            button.Active=false
            button.AutoButtonColor=false
        end
    end
    local speedCost=speedCosts[speedLevel+1]
    if speedCost then speedButton.Text=string.format("BUY\n%d COINS",speedCost);speedButton.Active=true;speedButton.AutoButtonColor=true
    else speedButton.Text="MAXED";speedButton.Active=false;speedButton.AutoButtonColor=false end
    upgradeCards.SpeedUpgrade.detail.Text=string.format("Level %d/%d  •  faster catches",speedLevel,#speedCosts)
    local penCost=penCosts[penLevel+1]
    if penCost then penButton.Text=string.format("BUY\n%d COINS",penCost);penButton.Active=true;penButton.AutoButtonColor=true
    else penButton.Text="MAXED";penButton.Active=false;penButton.AutoButtonColor=false end
    upgradeCards.PenUpgrade.detail.Text=string.format("%d/%d pet slots  •  wider display pen",petCount,penCaps[penLevel])
    local previous=true
    for _,area in ipairs(areas) do
        local button=areaButtons[area.id]
        if unlockedAreas[area.id] then button.Text="UNLOCKED";button.BackgroundColor3=Color3.fromRGB(58,125,94);button.Active=false;button.AutoButtonColor=false
        elseif previous then local shortfall=math.max(0,area.cost-coinBalance);button.Text=shortfall>0 and string.format("%d COINS\nNEED %d",area.cost,shortfall) or string.format("UNLOCK\n%d COINS",area.cost);button.BackgroundColor3=Color3.fromRGB(75,144,190);button.Active=true;button.AutoButtonColor=true
        else button.Text=string.format("LOCKED\n%d COINS",area.cost);button.BackgroundColor3=Color3.fromRGB(53,62,75);button.Active=false;button.AutoButtonColor=false end
        previous=unlockedAreas[area.id]==true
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
    local tier=levels[level]
    local body=toolPart("Canister",Vector3.new(0.88,1.24,0.88),CFrame.new(0,-0.4,0.05)*CFrame.Angles(0,0,math.rad(90)),tier.color,Enum.PartType.Cylinder)
    body.Material=tier.material or Enum.Material.Metal
    local canisterCap=toolPart("CanisterCap",Vector3.new(0.16,1.28,0.91),CFrame.new(0,-0.4,0.42)*CFrame.Angles(0,0,math.rad(90)),tier.accent,Enum.PartType.Cylinder)
    canisterCap.Material=Enum.Material.Metal
    local gauge=toolPart("PowerGauge",Vector3.new(0.26,0.26,0.13),CFrame.new(0,-0.12,-0.04),tier.accent,Enum.PartType.Ball)
    gauge.Material=Enum.Material.Neon
    if level>=4 then
        local finA=toolPart("PowerFinA",Vector3.new(0.18,0.72,0.42),CFrame.new(-0.49,-0.18,0.15),tier.accent)
        finA.Material=Enum.Material.Neon
        local finB=toolPart("PowerFinB",Vector3.new(0.18,0.72,0.42),CFrame.new(0.49,-0.18,0.15),tier.accent)
        finB.Material=Enum.Material.Neon
    end
    if level>=6 then
        for _,offset in ipairs({-0.3,0.3}) do
            local ring=toolPart("EnergyRing",Vector3.new(0.08,0.62,0.62),CFrame.new(offset,-0.4,0.05)*CFrame.Angles(0,0,math.rad(90)),tier.accent,Enum.PartType.Cylinder)
            ring.Material=Enum.Material.Neon
        end
    end
    if level==#levels then
        for index,color in ipairs({Color3.fromRGB(255,91,117),Color3.fromRGB(255,211,79),Color3.fromRGB(91,242,179),Color3.fromRGB(92,185,255)}) do
            local stripe=toolPart("RainbowStripe"..index,Vector3.new(0.1,0.64,0.64),CFrame.new(-0.26+index*0.16,-0.4,0.05)*CFrame.Angles(0,0,math.rad(90)),color,Enum.PartType.Cylinder)
            stripe.Material=Enum.Material.Neon
        end
    end
    toolPart("Grip",Vector3.new(0.28,0.75,0.28),CFrame.new(0,-0.7,0.34),Color3.fromRGB(34,42,51))
    toolPart("Hose",Vector3.new(0.34,0.34,1.25),CFrame.new(0,-0.38,-0.88),Color3.fromRGB(43,58,72))
    local nozzle=toolPart("Nozzle",Vector3.new(1.02,0.52,0.58),CFrame.new(0,-0.42,-1.63),tier.accent)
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
        showToast("Aim at a pet in an unlocked area.")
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
            local required=currentTarget:GetAttribute("RequiredVacuum") or 1
            local area=currentTarget:GetAttribute("AreaId") or "Meadow"
            local gate=required>levels[level].power and "  •  NEED VACUUM "..required or ""
            targetText.Text=string.upper(kind).."  •  "..string.upper(rarity).."  •  +"..rate.."/10s  •  "..string.upper(area)..gate
            targetInfo.Visible=true
        else
            targetInfo.Visible=false
        end
    end
end)

Progress.OnClientEvent:Connect(function(action,a,b,c,d,e,f,g)
    if action=="state" then
        coinText.Text="Coins: "..tostring(a)
        coinBalance=tonumber(a) or coinBalance
        level=math.clamp(tonumber(b) or 1,1,#levels)
        petCount=tonumber(c) or 0
        coinRate=tonumber(d) or 0
        speedLevel=math.clamp(tonumber(e) or speedLevel,1,#speedCosts)
        penLevel=math.clamp(tonumber(f) or penLevel,1,#penCosts)
        unlockedAreas={};for areaId in string.gmatch(tostring(g or "Meadow"),"[^,]+") do unlockedAreas[areaId]=true end;unlockedAreas.Meadow=true
        penText.Text=string.format("Pets: %d/%d  •  +%d coins / 10 sec",petCount,penCaps[penLevel],coinRate)
        refreshShop()
    elseif action=="coins" then
        coinText.Text="Coins: "..tostring(a)
        coinBalance=tonumber(a) or coinBalance
        coinRate=tonumber(b) or coinRate
        penText.Text=string.format("Pets: %d/%d  •  +%d coins / 10 sec",petCount,penCaps[penLevel],coinRate)
        refreshShop()
    elseif action=="start" then
        liveDuration=tonumber(a) or levels[level].duration
        progressText.Text="VACUUMING "..string.upper(tostring(b)).."..."
    elseif action=="caught" then
        stopCatch(false)
        showToast("PET CAUGHT: "..string.upper(tostring(a)).."! Check your pen.")
    elseif action=="upgradeType" then
        if a=="speed" then speedLevel=math.clamp(tonumber(b) or speedLevel,1,#speedCosts) elseif a=="pen" then penLevel=math.clamp(tonumber(b) or penLevel,1,#penCosts) end
        coinBalance=tonumber(c) or coinBalance;refreshShop();showToast(string.upper(tostring(a)).." UPGRADED")
    elseif action=="areaUnlocked" then
        unlockedAreas[tostring(a)]=true;coinBalance=tonumber(b) or coinBalance;refreshShop();showToast("AREA UNLOCKED: "..string.upper(tostring(a)))
    elseif action=="upgrade" then
        level=math.clamp(tonumber(a) or level,1,#levels)
        coinText.Text="Coins: "..tostring(b)
        coinBalance=tonumber(b) or coinBalance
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




