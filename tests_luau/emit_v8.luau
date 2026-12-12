local M=require('../dist/MiniDex')
local s=[[local v1 = obj.AssemblyLinearVelocity
local v2 = obj:GetAttribute("Health")
local v3 = obj:FindFirstChildOfClass("Humanoid")
local v4 = require(folder.Inventory)
return v1,v2,v3,v4]]
local result=M.Pipeline.rename(s)
print(result)
