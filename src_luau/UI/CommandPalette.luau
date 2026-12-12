local P={}
function P.search(commands,query)
    local ranked,out={},{};query=query:lower():match('^%s*(.-)%s*$')
    local terms={};for word in query:gmatch('%S+') do terms[#terms+1]=word end
    for i,c in ipairs(commands) do
        local name=c.name:lower();local all=true;local score=0
        for _,word in ipairs(terms) do local at=name:find(word,1,true);if not at then all=false;break end;score+=at end
        if all then
            if name==query then score=-2000 elseif name:sub(1,#query)==query then score-=1000 end
            ranked[#ranked+1]={command=c,score=score,index=i}
        end
    end
    table.sort(ranked,function(a,b) if a.score==b.score then return a.index<b.index end;return a.score<b.score end)
    for _,r in ipairs(ranked) do out[#out+1]=r.command end
    return out
end
function P.invoke(command)
    if type(command.run)~='function' then return false,'Command unavailable' end
    return pcall(command.run)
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
        for i,c in ipairs(items) do local b=W.button(list,c.name,UDim2.new(1,-5,0,33),UDim2.fromOffset(0,(i-1)*35),C,function() frame:Destroy();task.defer(function() local ok,err=P.invoke(c);if not ok then ctx.status('Command failed: '..tostring(err)) end end) end);b.TextXAlignment=Enum.TextXAlignment.Left;b.ZIndex=27 end
        if #items==0 then local empty=W.label(list,'No matching commands',UDim2.new(1,-8,0,35),UDim2.fromOffset(4,0),C);empty.TextColor3=C.muted;empty.ZIndex=27 end
        list.CanvasSize=UDim2.fromOffset(0,math.max(1,#items)*35);list.CanvasPosition=Vector2.zero
    end
    input:GetPropertyChangedSignal('Text'):Connect(render);render()
end
return P
