local P={}
function P.open(ctx)
    if not game:GetService('RunService'):IsStudio() then ctx.status('Output panel is for Studio tests');return end
    local W,C=Modules.Widgets,ctx.C;local old=ctx.main:FindFirstChild('ExpOutputPanel');if old then old.Visible=true;return end
    local frame=W.frame(ctx.main,UDim2.new(1,-12,.55,-6),UDim2.new(0,6,.45,0),C.panel);frame.Name='ExpOutputPanel';frame.ZIndex=35
    local function z(o) o.ZIndex=36;return o end
    z(W.label(frame,'  Output | Studio',UDim2.new(1,-155,0,28),UDim2.new(),C))
    local query=z(W.input(frame,UDim2.new(1,-122,0,26),UDim2.fromOffset(4,29),C,'Search output'))
    local list=z(W.scroll(frame,UDim2.new(1,-8,1,-59),UDim2.fromOffset(4,57),C));list.ScrollingDirection=Enum.ScrollingDirection.Y
    local log=Modules.Diagnostics.new(120);local mode='All';local follow=true;local queued=false;local alive=true;local dirty=true
    local v=Modules.VirtualList.attach(list,26,function(parent)
        local row={}
        local b=W.button(parent,'',UDim2.new(),UDim2.new(),C,function()
            local r=row.record;if not r then return end
            if r.line and ctx.jumpDiagnostic and ctx.jumpDiagnostic(r) then frame.Visible=false else ctx.status(r.message:sub(1,220)) end
        end);row.frame=b;b.ZIndex=37;b.TextXAlignment=Enum.TextXAlignment.Left;b.TextTruncate=Enum.TextTruncate.AtEnd;b.TextSize=14
        return row
    end,function(row,r)
        row.record=r;row.frame.Text='['..r.level..'] '..r.message:gsub('[\r\n]',' ')
        row.frame.TextColor3=r.level=='Error' and Color3.fromRGB(255,123,123) or r.level=='Warning' and Color3.fromRGB(240,190,95) or C.text
    end,function(row) row.record=nil end)
    local countLabel=z(W.label(frame,'',UDim2.fromOffset(50,26),UDim2.new(1,-118,0,29),C));countLabel.TextSize=12
    local function render()
        queued=false;if not alive or not frame.Visible then return end
        dirty=false
        local rows,counts=Modules.Diagnostics.filter(log.items,query.Text,mode)
        countLabel.Text=tostring(#rows)..'/'..tostring(#log.items)
        countLabel.TextColor3=counts.Error>0 and Color3.fromRGB(255,123,123) or C.muted
        v.set(rows,false)
        if follow then list.CanvasPosition=Vector2.new(0,Modules.Diagnostics.bottom(#rows,26,list.AbsoluteWindowSize.Y));v.refresh() end
    end
    local filter
    filter=z(W.button(frame,'All',UDim2.fromOffset(58,27),UDim2.new(1,-150,0,0),C,function()
        mode=mode=='All' and 'Problems' or mode=='Problems' and 'Error' or mode=='Error' and 'Warning' or mode=='Warning' and 'Info' or 'All'
        filter.Text=mode;render()
    end));filter.TextSize=12
    local auto
    auto=z(W.button(frame,'Follow',UDim2.fromOffset(62,26),UDim2.new(1,-64,0,29),C,function() follow=not follow;auto.Text=follow and 'Follow' or 'Paused';render() end));auto.TextSize=12
    z(W.button(frame,'Clear',UDim2.fromOffset(56,27),UDim2.new(1,-91,0,0),C,function() log.clear();render() end))
    z(W.button(frame,'X',UDim2.fromOffset(32,27),UDim2.new(1,-32,0,0),C,function() frame.Visible=false end))
    query:GetPropertyChangedSignal('Text'):Connect(render)
    frame:GetPropertyChangedSignal('Visible'):Connect(function() if frame.Visible and dirty then render() end end)
    local service=game:GetService('LogService')
    local function level(kind) return kind==Enum.MessageType.MessageError and 'Error' or kind==Enum.MessageType.MessageWarning and 'Warning' or 'Info' end
    local ok,history=pcall(function() return service:GetLogHistory() end)
    if ok and type(history)=='table' then for i=math.max(1,#history-119),#history do local r=history[i];log.add(r.message,level(r.messageType)) end end
    local conn=service.MessageOut:Connect(function(message,kind)
        log.add(message,level(kind));dirty=true
        if frame.Visible and not queued then queued=true;task.delay(.15,render) end
    end)
    frame.Destroying:Connect(function() alive=false;conn:Disconnect();v.dispose() end)
    render()
end
return P
