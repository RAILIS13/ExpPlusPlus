-- Place as a LocalScript in StarterPlayerScripts in your own blank Studio test place.
-- This is native Roblox Luau, separate from the declarative Local Scene tool.
local RunService = game:GetService('RunService')
if not RunService:IsStudio() or not RunService:IsClient() then return end
local player = game:GetService('Players').LocalPlayer
local gui = Instance.new('ScreenGui')
gui.Name = 'LocalCollectGame';gui.ResetOnSpawn = false;gui.Parent = player:WaitForChild('PlayerGui')
local label = Instance.new('TextLabel')
label.Size = UDim2.fromOffset(250,50);label.Position = UDim2.fromOffset(15,60)
label.BackgroundColor3 = Color3.fromRGB(35,40,50);label.TextColor3 = Color3.new(1,1,1);label.TextSize = 20;label.Parent = gui
local folder = Instance.new('Folder');folder.Name = 'LocalCollectScene';folder.Parent = workspace
local score = 0;local total = 8
local function update()
    label.Text = score == total and 'Complete!' or ('Collect: %d / %d'):format(score,total)
end
local function makePart(name,position,size,color)
    local part = Instance.new('Part');part.Name = name;part.Anchored = true;part.CanCollide = false
    part.Position = position;part.Size = size;part.Color = color;part.Parent = folder;return part
end
for index=1,total do
    local angle = index * math.pi * 2 / total
    local coin = makePart('Orb'..index,Vector3.new(math.cos(angle)*12,4,math.sin(angle)*12),Vector3.new(2,2,2),Color3.fromRGB(255,210,65))
    coin.Shape = Enum.PartType.Ball;coin.Material = Enum.Material.Neon
    local prompt = Instance.new('ProximityPrompt');prompt.ActionText='Collect';prompt.ObjectText='Orb';prompt.RequiresLineOfSight=false;prompt.MaxActivationDistance=10;prompt.Parent=coin
    local collected=false
    prompt.Triggered:Connect(function(who)
        if collected or who~=player then return end
        collected=true;score+=1;coin:Destroy();update();print('Local score:',score)
    end)
end
update()
script.Destroying:Connect(function() folder:Destroy();gui:Destroy() end)
