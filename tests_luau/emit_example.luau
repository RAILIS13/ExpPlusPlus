local M=require('../dist/MiniDex')
local source=[=[local v_u_1 = game:GetService("TextService")
local v2 = script.Parent
local v3 = v2:WaitForChild("Base")
local function v_u_24() -- name: UpdateEditor
    local v9 = v3.Text
    local v10 = string.split(v9, "\n")
    local v11 = #v10
    local v12 = table.create(v11)
    return v_u_1, v12
end
return v_u_24]=]
local out,r=M.Pipeline.rename(source)
assert(r.changed==8,'Expected eight renamed bindings')
print(out)
