local P={}
function P.search(commands,query)
    local out={};query=query:lower()
    for _,c in ipairs(commands) do if c.name:lower():find(query,1,true) then out[#out+1]=c end end
    return out
end
function P.open(ctx,commands)
    local W,C=Modules.Widgets,ctx.C
    local old=ctx.main:FindFirstChild('ExpCommandPalette');if old then old:Destroy() end
    local frame=W.frame(ctx.main,UDim2.new(.8,0,.8,0),UDim2.fromScale(.1,.1),C.panel);frame.Name='ExpCommandPalette';frame.ZIndex=25
    W.label(frame,'  Command Palette',UDim2.new(1,-50,0,30),UDim2.new(),C).ZIndex=26
    W.button(frame,'×',UDim2.fromOffset(44,28),UDim2.new(1,-44,0,0),C,function() frame:Destroy() end).ZIndex=27
    local input=W.input(frame,UDim2.new(1,-10,0,30),UDim2.fromOffset(5,32),C,'Search commands');input.ZIndex=26
    local list=W.scroll(frame,UDim2.new(1,-8,1,-68),UDim2.fromOffset(4,65),C);list.ZIndex=26;list.ScrollingDirection=Enum.ScrollingDirection.Y
    local function render()
        W.clear(list);local items=P.search(commands,input.Text)
        for i,c in ipairs(items) do local b=W.button(list,c.name,UDim2.new(1,-5,0,33),UDim2.fromOffset(0,(i-1)*35),C,function() frame:Destroy();c.run() end);b.TextXAlignment=Enum.TextXAlignment.Left;b.ZIndex=27 end
        list.CanvasSize=UDim2.fromOffset(0,#items*35)
    end
    input:GetPropertyChangedSignal('Text'):Connect(render);render()
end
return P
