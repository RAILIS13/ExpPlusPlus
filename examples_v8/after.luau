local linearVelocity = obj.AssemblyLinearVelocity
local health = obj:GetAttribute("Health")
local Humanoid = obj:FindFirstChildOfClass("Humanoid")
local Inventory2 = require(folder.Inventory)
return linearVelocity,health,Humanoid,Inventory2
