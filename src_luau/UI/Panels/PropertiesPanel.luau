local P={}
function P.create(ctx,panel)
    local W,C=Modules.Widgets,ctx.C;local selected;local collapsed={};local rows={}
    local header=W.frame(panel,UDim2.new(1,0,0,24),UDim2.new(),C.surface)
    local head=W.label(header,'Properties',UDim2.new(1,-100,1,0),UDim2.new(),C);head.TextXAlignment=Enum.TextXAlignment.Center;head.TextSize=14
    local menuArrow=W.button(header,'',UDim2.fromOffset(24,24),UDim2.new(1,-96,0,0),C,function() ctx.menu() end);menuArrow.BackgroundTransparency=1;Modules.Disclosure.attach(menuArrow)(true,true,C.text)
    W.button(header,'□',UDim2.fromOffset(24,24),UDim2.new(1,-72,0,0),C,function() ctx.toggleFocus('Properties') end).BackgroundTransparency=1
    local title=W.label(panel,'No selection',UDim2.new(1,-8,0,20),UDim2.fromOffset(4,24),C);title.TextColor3=C.muted
    local filter=W.input(panel,UDim2.new(1,-8,0,24),UDim2.fromOffset(4,44),C,'Filter Properties')
    local scroll=W.scroll(panel,UDim2.new(1,0,1,-69),UDim2.fromOffset(0,69),C);scroll.ScrollingDirection=Enum.ScrollingDirection.Y
    local render,refresh
    local virtual=Modules.VirtualList.attach(scroll,22,function(parent)
        local row={};row.frame=W.frame(parent,UDim2.new(1,-5,0,22),UDim2.new(),C.bg)
        row.label=W.label(row.frame,'',UDim2.new(.49,-4,1,0),UDim2.fromOffset(4,0),C)
        row.value=W.label(row.frame,'',UDim2.new(.51,-4,1,0),UDim2.new(.49,4,0,0),C)
        row.label.TextSize=14;row.value.TextSize=14;row.value.TextColor3=C.muted
        row.toggle=W.button(row.frame,'',UDim2.fromScale(1,1),UDim2.new(),C,function() local r=row.record;if r and r.header then collapsed[r.category]=not collapsed[r.category];render() end end);row.toggle.TextXAlignment=Enum.TextXAlignment.Left;row.toggle.TextSize=14;row.drawArrow=Modules.Disclosure.attach(row.toggle);row.toggle.TextXAlignment=Enum.TextXAlignment.Left
        row.edit=W.input(row.frame,UDim2.new(.51,-4,1,-2),UDim2.new(.49,4,0,1),C,'Value');row.edit.TextSize=15
        row.edit.FocusLost:Connect(function(enter)
            local r=row.record;if not enter or not r or r.header or not ctx.studio or game:GetService('RunService'):IsRunning() or not selected or row.boundObject~=selected then return end
            local ok,v=Modules.ValueParser.parse(row.edit.Text,r.value);if not ok then ctx.status(v);refresh();return end
            local success,err=Modules.PropertyTransaction.apply(game:GetService('RunService'),selected,r,v)
            ctx.status(success and ('Updated '..r.name) or tostring(err));refresh()
        end)
        return row
    end,function(row,r,i)
        if row.edit:IsFocused() then if row.record==r then return end;row.record=nil;row.edit:ReleaseFocus(false) end
        row.record=r;row.boundObject=selected;row.frame.BackgroundColor3=i%2==0 and C.panel or C.bg
        row.toggle.Visible=r.header==true;row.label.Visible=not r.header;row.value.Visible=false;row.edit.Visible=false
        if r.header then row.toggle.Text='     '..r.category;row.drawArrow(true,not collapsed[r.category],C.text);return end
        row.label.Text=r.name;local text=Modules.PropertyCatalog.format(r.value)
        local editable=ctx.studio and not game:GetService('RunService'):IsRunning() and r.writable and r.name~='Parent' and Modules.ValueParser.supports(r.value)
        row.edit.Visible=editable;row.value.Visible=not editable;row.edit.Text=text;row.value.Text=text
    end,function(row) row.record=nil;row.boundObject=nil;if row.edit:IsFocused() then row.edit:ReleaseFocus(false) end end)
    render=function(reset)
        local visible,last={},nil;local q=filter.Text:lower()
        for _,r in ipairs(rows) do if q=='' or (r.name..' '..r.category):lower():find(q,1,true) then
            if last~=r.category then last=r.category;visible[#visible+1]={header=true,category=last} end
            if not collapsed[last] or q~='' then visible[#visible+1]=r end
        end end
        virtual.set(visible,reset)
    end
    refresh=function() if selected and selected.Parent then rows=Modules.PropertyCatalog.rows(selected);title.Text=selected.Name..' : '..selected.ClassName else rows={};title.Text='No live selection' end;render() end
    W.button(panel,'3D',UDim2.fromOffset(24,24),UDim2.new(1,-48,0,0),C,function() Modules.ModelPreview.show(ctx,selected) end)
    W.button(panel,'↻',UDim2.fromOffset(24,24),UDim2.new(1,-24,0,0),C,refresh)
    filter:GetPropertyChangedSignal('Text'):Connect(function() render(true) end)
    local connections={};local generation=0;local queued=false;local alive=true
    local function disconnect()
        generation+=1;queued=false
        for _,c in ipairs(connections) do c:Disconnect() end;table.clear(connections)
    end
    panel.Destroying:Connect(function() alive=false;disconnect() end)
    return {show=function(obj)
        if not alive then return end
        disconnect();selected=obj;refresh();scroll.CanvasPosition=Vector2.zero
        if selected then
            local captured=selected;local revision=generation
            local function schedule()
                if queued or not alive or revision~=generation then return end;queued=true
                task.delay(.4,function()
                    if not alive or revision~=generation or captured~=selected then return end
                    queued=false;if not panel.Parent then return end
                    local focused=game:GetService('UserInputService'):GetFocusedTextBox()
                    if focused and focused:IsDescendantOf(scroll) then return end
                    refresh()
                end)
            end
            connections[1]=selected.Changed:Connect(schedule)
            connections[2]=selected.AttributeChanged:Connect(schedule)
            connections[3]=selected.AncestryChanged:Connect(schedule)
        end
    end}
end
return P
