local TextService = game:GetService("TextService")
local RootGui = script.Parent
local Base = RootGui:WaitForChild("Base")
local function UpdateEditor() -- name: UpdateEditor
    local text = Base.Text
    local lines = string.split(text, "\n")
    local count = #lines
    local buffer = table.create(count)
    return TextService, buffer
end
return UpdateEditor
