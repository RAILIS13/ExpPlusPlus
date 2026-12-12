local E={}
function E.create(ctx,panel)
    local W,C=Modules.Widgets,ctx.C;local M=Modules.ClassicMetrics
    local records,expanded,stars={}, {},setmetatable({},{__mode='k'})
    local chosen,scanning,mode,showSystem,filter,fi=nil,false,'Project',false,'All',1
    local filters={'All','Scripts','LocalScript','ModuleScript','Stars'}
    local header=W.frame(panel,UDim2.new(1,0,0,M.header),UDim2.new(),C.surface)
    local title=W.label(header,'Explorer',UDim2.new(1,-76,1,0),UDim2.fromOffset(4,0),C);title.TextXAlignment=Enum.TextXAlignment.Center;title.TextSize=M.font
    local function action(text,x,fn)
        local b=W.button(header,text,UDim2.fromOffset(24,M.header),UDim2.new(1,x,0,0),C,fn);b.BackgroundTransparency=1;b.TextSize=15;return b
    end
    action('⌄',-72,function() ctx.menu() end)
    action('□',-48,function() ctx.toggleFocus('Explorer') end)
    action('×',-24,function() ctx.hide() end)
    local searchbar=W.frame(panel,UDim2.new(1,0,0,M.search),UDim2.fromOffset(0,M.header),C.bg)
    local filterBtn=W.button(searchbar,'≡',UDim2.fromOffset(25,M.search),UDim2.new(),C,function() ctx.menu() end);filterBtn.BackgroundTransparency=1;filterBtn.TextSize=15
    local search=W.input(searchbar,UDim2.new(1,-27,1,-2),UDim2.fromOffset(25,1),C,'Filter workspace');search.TextXAlignment=Enum.TextXAlignment.Left;search.TextSize=M.font
    W.frame(panel,UDim2.new(1,0,0,1),UDim2.fromOffset(0,M.header+M.search),C.outline)
    local list=W.scroll(panel,UDim2.new(1,0,1,-M.header-M.search-1),UDim2.fromOffset(0,M.header+M.search+1),C);list.ScrollingDirection=Enum.ScrollingDirection.XY;list.ScrollBarThickness=4
    local render,scan;local tapObj,tapTime
    local virtual=Modules.VirtualList.attach(list,M.row,function(parent)
        local row={};row.frame=W.frame(parent,UDim2.new(1,-5,0,M.row),UDim2.new(),C.bg)
        row.arrow=W.button(row.frame,'',UDim2.fromOffset(18,M.row),UDim2.new(),C,function() local r=row.record;if r and r.hasChildren then expanded[r.object]=not expanded[r.object];render() end end);row.arrow.BackgroundTransparency=1;row.arrow.TextSize=13
        row.icon=W.new('ImageLabel',row.frame,{Size=UDim2.fromOffset(M.icon,M.icon),BackgroundTransparency=1,ZIndex=3})
        row.fallback=W.label(row.frame,'',UDim2.fromOffset(M.icon,M.row),UDim2.new(),C);row.fallback.TextSize=14;row.fallback.ZIndex=2
        row.name=W.button(row.frame,'',UDim2.new(),UDim2.new(),C,function()
            local r=row.record;if not r or not r.object.Parent then return end
            local now=os.clock();local double=tapObj==r.object and now-(tapTime or 0)<.45;tapObj=r.object;tapTime=now;chosen=r.object;ctx.select(r,double);render()
        end);row.name.TextXAlignment=Enum.TextXAlignment.Left;row.name.BackgroundTransparency=1;row.name.TextSize=M.font;row.name.TextTruncate=Enum.TextTruncate.AtEnd
        return row
    end,function(row,r)
        row.record=r;local a,b,c=M.tree(r.depth,search.Text~='' or filter~='All')
        row.frame.BackgroundColor3=chosen==r.object and C.accent or C.bg
        row.arrow.Position=UDim2.fromOffset(a,0);row.arrow.Text=r.hasChildren and (expanded[r.object] and '▾' or '▸') or ''
        row.icon.Position=UDim2.fromOffset(b,3);row.fallback.Position=UDim2.fromOffset(b,0);Modules.Icons.apply(row.icon,row.fallback,r.class,ctx.studio)
        row.name.Position=UDim2.fromOffset(c,0);row.name.Size=UDim2.new(1,-c-3,1,0);row.name.Text=(stars[r.object] and '★ ' or '')..r.name
    end)
    render=function(reset)
        local rows=Modules.Tree.visible(records,expanded,search.Text,filter,stars);local width=math.max(1,list.AbsoluteWindowSize.X-5)
        for _,r in ipairs(rows) do local _,_,x=M.tree(r.depth,search.Text~='' or filter~='All');width=math.max(width,x+math.min(#r.name,200)*8+14) end
        virtual.set(rows,reset,width);ctx.status(string.format('%s · %s · %d / %d',mode,filter,#rows,#records))
    end
    scan=function()
        if scanning then return end;scanning=true;ctx.status('Scanning project…')
        task.spawn(function()
            local roots=Modules.Roots.get(ctx.studio,mode);local ok,items,limited=pcall(Modules.Tree.collect,roots,function() return ctx.gui.Parent~=nil end,function(n) ctx.status('Scanned '..n) end,showSystem)
            scanning=false;if not ctx.gui.Parent then return end
            if not ok then ctx.status(items);return end
            records=items;render(true)
            ctx.status(#roots==0 and 'No authorized project roots' or (#records..' objects'..(limited and ' (limit)' or '')))
        end)
    end
    local token=0;search:GetPropertyChangedSignal('Text'):Connect(function() token+=1;local n=token;task.delay(.18,function() if ctx.gui.Parent and n==token then render(true) end end) end)
    list:GetPropertyChangedSignal('AbsoluteWindowSize'):Connect(function() if list.Parent then render() end end)
    return {scan=scan,render=render,open=function() for _,r in ipairs(records) do if r.object==chosen then ctx.select(r,true);break end end end,
        cycleFilter=function() fi=fi%#filters+1;filter=filters[fi];render(true) end,
        switchMode=function() if scanning then return end;mode=mode=='Project' and 'Runtime' or 'Project';chosen=nil;scan() end,
        toggleSystem=function() if scanning then return end;showSystem=not showSystem;scan() end,
        star=function() if chosen then stars[chosen]=not stars[chosen];render() end end}
end
return E
