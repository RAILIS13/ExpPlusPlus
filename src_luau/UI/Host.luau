local H={}
function H.create(C)
    local W=Modules.Widgets;local studio=plugin~=nil and game:GetService('RunService'):IsStudio();local gui,main
    if studio then
        gui=plugin:CreateDockWidgetPluginGuiAsync('ExpPlusWorkspaceV7',DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Float,true,false,1050,700,420,320));gui.Title='Exp++'
        local b=plugin:CreateToolbar('Exp++'):CreateButton('ExpPlus','Open Exp++','');b.Click:Connect(function() gui.Enabled=not gui.Enabled end)
        main=W.frame(gui,UDim2.fromScale(1,1),UDim2.new(),C.outline)
    else
        local player=assert(game:GetService('Players').LocalPlayer,'LocalScript required')
        local parent=assert(player:WaitForChild('PlayerGui',10),'PlayerGui unavailable');local old=parent:FindFirstChild('ExpPlus');if old then old:Destroy() end
        gui=W.new('ScreenGui',parent,{Name='ExpPlus',ResetOnSpawn=false,DisplayOrder=20,IgnoreGuiInset=false})
        pcall(function() gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets end)
        main=W.frame(gui,UDim2.fromScale(1,1),UDim2.new(),C.outline)
    end
    return gui,main,studio
end
return H
