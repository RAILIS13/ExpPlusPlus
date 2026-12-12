local S={}
function S.attach(ctx)
    local W,C=Modules.Widgets,ctx.C;local main=ctx.main;local input=game:GetService('UserInputService')
    local vertical=W.frame(main,UDim2.new(),UDim2.new(),C.surface);vertical.Active=true;vertical.ZIndex=8
    local horizontal=W.frame(main,UDim2.new(),UDim2.new(),C.surface);horizontal.Active=true;horizontal.ZIndex=8
    local drag,kind;local connections={}
    local function begin(k,i)
        if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then drag=i;kind=k end
    end
    vertical.InputBegan:Connect(function(i) begin('vertical',i) end);horizontal.InputBegan:Connect(function(i) begin('horizontal',i) end)
    connections[1]=input.InputChanged:Connect(function(i)
        if not drag or not ctx.gui.Parent then return end
        if i~=drag and not (drag.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement) then return end
        local p=i.Position;local origin=main.AbsolutePosition;local size=main.AbsoluteSize
        if kind=='vertical' then ctx.rightWidth=size.X-(p.X-origin.X) else ctx.split=math.clamp((p.Y-origin.Y)/math.max(1,size.Y-Modules.ClassicMetrics.footer),.28,.72) end
        Modules.Layout.arrange(ctx)
    end)
    connections[2]=input.InputEnded:Connect(function(i) if i==drag then drag=nil;kind=nil end end)
    main.Destroying:Connect(function() for _,c in ipairs(connections) do c:Disconnect() end end)
    ctx.splitters={vertical=vertical,horizontal=horizontal}
end
return S
