local E={}
function E.create(ctx,panel)
    local W,C=Modules.Widgets,ctx.C;local M=Modules.ClassicMetrics
    local records,expanded,stars={},setmetatable({},{__mode='k'}),setmetatable({},{__mode='k'})
    local hierarchy=true;local shown,ancestors={},{}
    local chosen,scanning,mode,showSystem,filter,fi=nil,false,'Project',false,'All',1
    local filters={'All','Scripts','LocalScript','ModuleScript','Stars'}
    local header=W.frame(panel,UDim2.new(1,0,0,M.header),UDim2.new(),C.surface)
    local title=W.label(header,'Explorer',UDim2.new(1,-76,1,0),UDim2.fromOffset(4,0),C);title.TextXAlignment=Enum.TextXAlignment.Center;title.TextSize=M.font
    local function action(text,x,fn)
        local b=W.button(header,text,UDim2.fromOffset(24,M.header),UDim2.new(1,x,0,0),C,fn);b.BackgroundTransparency=1;b.TextSize=15;return b
    end
    local menuButton=action('',-72,function() ctx.menu() end);Modules.Disclosure.attach(menuButton)(true,true,C.text)
    action('[]',-48,function() ctx.toggleFocus('Explorer') end)
    action('X',-24,function() ctx.hide() end)
    local searchbar=W.frame(panel,UDim2.new(1,0,0,M.search),UDim2.fromOffset(0,M.header),C.bg)
    local filterBtn=W.button(searchbar,'=',UDim2.fromOffset(25,M.search),UDim2.new(),C,function() ctx.menu() end);filterBtn.BackgroundTransparency=1;filterBtn.TextSize=15
    local search=W.input(searchbar,UDim2.new(1,-27,1,-2),UDim2.fromOffset(25,1),C,'Filter workspace (name: / class:)');search.TextXAlignment=Enum.TextXAlignment.Left;search.TextSize=M.font
    W.frame(panel,UDim2.new(1,0,0,1),UDim2.fromOffset(0,M.header+M.search),C.outline)
    local list=W.scroll(panel,UDim2.new(1,0,1,-M.header-M.search-1),UDim2.fromOffset(0,M.header+M.search+1),C);list.ScrollingDirection=Enum.ScrollingDirection.XY;list.ScrollBarThickness=4
    local render,scan;local tapObj,tapTime;local refreshQueued=false;local rootConnections={};local live=false;local pendingScan=false
    local function disconnectRoots() for _,c in ipairs(rootConnections) do c:Disconnect() end;table.clear(rootConnections) end
    panel.Destroying:Connect(disconnectRoots)
    local suppressObj,suppressTime
    local function openContext(row,position)
        local r=row.record;if not r or not r.object.Parent or not row.frame.Visible then return end
        local object=r.object;chosen=object;suppressObj=object;suppressTime=os.clock();tapObj=nil
        local function valid(fn) return function() if object.Parent then fn() else ctx.status('Object is no longer available') end end end
        local actions={
            {name=object:IsA('LuaSourceContainer') and 'Open script' or 'Properties',run=valid(function() ctx.select(r,true) end)},
            {name='Properties',run=valid(function() ctx.select(r,false);ctx.go('Properties') end)},
            {name=stars[object] and 'Remove favorite' or 'Add favorite',run=valid(function() stars[object]=not stars[object];render() end)},
            {name='Show full path',run=valid(function() ctx.status(object:GetFullName()) end)},
            {name='Refresh Explorer',run=function() scan() end},
        }
        if r.hasChildren and search.Text=='' and filter=='All' then table.insert(actions,2,{name=expanded[object] and 'Collapse' or 'Expand',run=valid(function() expanded[object]=not expanded[object];render() end)}) end
        render();Modules.ContextMenu.open(ctx,position,r.name,actions)
    end
    local virtual=Modules.VirtualList.attach(list,M.row,function(parent)
        local row={};row.frame=W.frame(parent,UDim2.new(1,-5,0,M.row),UDim2.new(),C.bg)
        row.arrow=W.button(row.frame,'',UDim2.fromOffset(18,M.row),UDim2.new(),C,function() local r=row.record;if r and r.hasChildren then expanded[r.object]=not expanded[r.object];render() end end);row.arrow.BackgroundTransparency=1;row.arrow.ZIndex=4;row.drawArrow=Modules.Disclosure.attach(row.arrow)
        row.icon=W.new('ImageLabel',row.frame,{Size=UDim2.fromOffset(M.icon,M.icon),BackgroundTransparency=1,ZIndex=3})
        row.fallback=W.label(row.frame,'',UDim2.fromOffset(M.icon,M.row),UDim2.new(),C);row.fallback.TextSize=14;row.fallback.ZIndex=2
        row.name=W.button(row.frame,'',UDim2.new(),UDim2.new(),C,function()
            local r=row.record;if not r or not r.object.Parent then return end
            local now=os.clock();if suppressObj==r.object and now-(suppressTime or 0)<1 then return end;local double=tapObj==r.object and now-(tapTime or 0)<.45;tapObj=r.object;tapTime=now;chosen=r.object;ctx.select(r,double);render()
        end);row.name.TextXAlignment=Enum.TextXAlignment.Left;row.name.BackgroundTransparency=1;row.name.TextSize=M.font;row.name.TextTruncate=Enum.TextTruncate.AtEnd
        row.name.InputBegan:Connect(function(input)
            if input.UserInputType==Enum.UserInputType.MouseButton2 then openContext(row,input.Position) elseif input.UserInputType==Enum.UserInputType.Touch then row.touchRecord=row.record and row.record.object end
        end)
        row.name.TouchLongPress:Connect(function(positions,state)
            if state==Enum.UserInputState.Begin and #positions>0 and row.frame.Visible and row.record and row.touchRecord==row.record.object then
                openContext(row,positions[1])
            end
        end)
        return row
    end,function(row,r)
        row.record=r;local a,b,c=M.tree(r.depth,not hierarchy and (search.Text~='' or filter~='All'))
        row.frame.BackgroundColor3=chosen==r.object and C.accent or C.bg
        row.arrow.Position=UDim2.fromOffset(a,0);local canExpand=r.hasChildren and search.Text=='' and filter=='All';row.arrow.Visible=canExpand;row.drawArrow(canExpand,expanded[r.object]==true,chosen==r.object and C.text or C.muted)
        row.icon.Position=UDim2.fromOffset(b,3);row.fallback.Position=UDim2.fromOffset(b,0);Modules.Icons.apply(row.icon,row.fallback,r.class,ctx.studio)
        row.name.Position=UDim2.fromOffset(c,0);row.name.Size=UDim2.new(1,-c-3,1,0);row.name.Text=(stars[r.object] and '★ ' or '')..r.name;row.name.TextColor3=ancestors[r.object] and chosen~=r.object and C.muted or C.text
    end,function(row) row.record=nil;row.touchRecord=nil end)
    render=function(reset)
        local anchor,remainder=Modules.Tree.anchor(shown,list.CanvasPosition.Y,M.row)
        local rows,queryError=Modules.Tree.visible(records,expanded,search.Text,filter,stars);local width=math.max(1,list.AbsoluteWindowSize.X-5)
        local matching=#rows;ancestors={}
        local searching=search.Text~='' or filter~='All'
        if hierarchy and searching and not queryError then rows,ancestors=Modules.Tree.contextRows(records,rows) end
        for _,r in ipairs(rows) do local _,_,x=M.tree(r.depth,not hierarchy and searching);width=math.max(width,x+math.min(#r.name,200)*8+14) end
        local oldY=list.CanvasPosition.Y;shown=rows
        virtual.set(rows,reset,width)
        if not reset then
            local y=Modules.Tree.restoreAnchor(rows,anchor,remainder,M.row,oldY)
            list.CanvasPosition=Vector2.new(list.CanvasPosition.X,math.clamp(y,0,math.max(0,#rows*M.row-list.AbsoluteWindowSize.Y)))
        end
        if queryError then ctx.status(queryError);return end;ctx.status(string.format('%s · %s · %d matches / %d rows',mode,filter,matching,#rows))
    end
    scan=function(reset)
        if not panel.Parent or not ctx.gui.Parent then return end
        if scanning then pendingScan=true;return end;scanning=true;ctx.status('Scanning project…')
        task.spawn(function()
            local roots={};local ok,items,limited=pcall(function() roots=Modules.Roots.get(ctx.studio,mode);return Modules.Tree.collect(roots,function() return ctx.gui.Parent~=nil end,function(n) ctx.status('Scanned '..n) end,showSystem) end)
            scanning=false;if not ctx.gui.Parent then return end
            if not ok then ctx.status(items);pendingScan=false;return end
            records=items;render(reset==true)
            disconnectRoots()
            if live then
                local function scheduleRefresh()
                    if refreshQueued then return end;refreshQueued=true
                    task.delay(1.5,function() refreshQueued=false;if panel.Parent and live then scan() end end)
                end
                for _,root in ipairs(roots) do
                    rootConnections[#rootConnections+1]=root.DescendantAdded:Connect(scheduleRefresh)
                    rootConnections[#rootConnections+1]=root.DescendantRemoving:Connect(scheduleRefresh)
                end
            end
            ctx.status(#roots==0 and 'No authorized project roots' or (#records..' objects'..(limited and ' (limit)' or '')))
            if pendingScan then pendingScan=false;task.defer(scan) end
        end)
    end
    local token=0;search:GetPropertyChangedSignal('Text'):Connect(function() token+=1;local n=token;task.delay(.18,function() if ctx.gui.Parent and n==token then render(true) end end) end)
    list:GetPropertyChangedSignal('AbsoluteWindowSize'):Connect(function() if list.Parent then render() end end)
    return {scan=scan,render=render,toggleLive=function() live=not live;if not live then disconnectRoots() end;ctx.status(live and 'Live refresh on' or 'Live refresh off');scan() end,open=function() for _,r in ipairs(records) do if r.object==chosen then ctx.select(r,true);break end end end,
        cycleFilter=function() fi=fi%#filters+1;filter=filters[fi];render(true) end,
        switchMode=function() if scanning then return end;mode=mode=='Project' and 'Runtime' or 'Project';chosen=nil;scan(true) end,
        toggleSystem=function() if scanning then return end;showSystem=not showSystem;scan() end,
        toggleHierarchy=function() hierarchy=not hierarchy;render(true);ctx.status(hierarchy and 'Search: hierarchy' or 'Search: flat') end,
        star=function() if chosen then stars[chosen]=not stars[chosen];render() end end}
end
return E
