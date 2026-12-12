local E={}
function E.create(ctx,panel)
    local W,C=Modules.Widgets,ctx.C;local docs=Modules.Documents.new(16);local config=Modules.Config;local opening=false;local generation=0
    local header=W.frame(panel,UDim2.new(1,0,0,29),UDim2.new(),C.panel)
    local title=W.label(header,'  Script Editor',UDim2.new(1,-110,1,0),UDim2.new(),C)
    W.button(header,'⌄',UDim2.fromOffset(35,28),UDim2.new(1,-110,0,0),C,function() ctx.menu() end)
    W.button(header,'+',UDim2.fromOffset(35,28),UDim2.new(1,-74,0,0),C,function() ctx.newDocument() end)
    W.button(header,'□',UDim2.fromOffset(35,28),UDim2.new(1,-37,0,0),C,function() ctx.toggleFocus('Editor') end)
    local tabstrip=W.scroll(panel,UDim2.new(1,0,0,32),UDim2.fromOffset(0,29),C);tabstrip.ScrollingDirection=Enum.ScrollingDirection.X
    local tools=W.scroll(panel,UDim2.new(1,0,0,33),UDim2.fromOffset(0,61),C);tools.ScrollingDirection=Enum.ScrollingDirection.X
    local searchbar=W.frame(panel,UDim2.new(1,0,0,33),UDim2.fromOffset(0,94),C.panel);searchbar.Visible=false
    local find=W.input(searchbar,UDim2.new(1,-88,1,-4),UDim2.fromOffset(3,2),C,'Find text or line number')
    local body=W.frame(panel,UDim2.new(1,0,1,-115),UDim2.fromOffset(0,94),C.bg)
    local surface=Modules.CodeSurface.create(ctx,body)
    local draft=W.input(body,UDim2.fromScale(1,1),UDim2.new(),C,'Paste source or HEX bytecode');draft.MultiLine=true;draft.TextWrapped=true;draft.Font=Enum.Font.Code;draft.TextSize=15;draft.TextXAlignment=Enum.TextXAlignment.Left;draft.TextYAlignment=Enum.TextYAlignment.Top;draft.Visible=false
    local outline=W.scroll(body,UDim2.new(1,0,1,0),UDim2.new(),C);outline.Visible=false;outline.ZIndex=5;outline.ScrollingDirection=Enum.ScrollingDirection.Y
    local footer=W.label(panel,'  Ln 1 | Luau',UDim2.new(1,-6,0,21),UDim2.new(0,3,1,-21),C);footer.TextColor3=C.muted;footer.TextSize=13
    local buttons={};local matchPos=1;local query='';local outlineOpen=false;local activeText='';local modeButtons={}
    local function commit()
        local d=docs.active
        if d and d.mode=='Edit' and draft.Text~=d.original then
            local ok,err=Modules.Documents.update(d,draft.Text,config.MaxSource);if not ok then ctx.status(err);return false end
        end
        return true
    end
    local function resize()
        local y=searchbar.Visible and 127 or 94;body.Position=UDim2.fromOffset(0,y);body.Size=UDim2.new(1,0,1,-y-21)
    end
    local function redrawOutline()
        W.clear(outline);local entries=Modules.Outline.list(activeText);local h=29
        for i,r in ipairs(entries) do
            local b=W.button(outline,r.line..'   '..r.name,UDim2.new(1,-6,0,h-1),UDim2.fromOffset(2,(i-1)*h),C,function() outline.Visible=false;outlineOpen=false;surface.jump(r.line);footer.Text='  Ln '..r.line..' | Luau' end);b.TextXAlignment=Enum.TextXAlignment.Left;b.TextTruncate=Enum.TextTruncate.AtEnd;b.ZIndex=6
        end
        if #entries==0 then W.label(outline,'  No functions detected',UDim2.new(1,0,0,30),UDim2.new(),C).ZIndex=6 end
        outline.CanvasSize=UDim2.fromOffset(0,#entries*h)
    end
    local function refresh(reset)
        local d=docs.active;local mode=d and d.mode or 'Source';title.Text='  Script Editor'..(d and (' - '..d.name) or '')
        for name,b in pairs(modeButtons) do b.BackgroundColor3=name==mode and C.accent or C.surface end
        outlineOpen=false;outline.Visible=false
        draft.Visible=d~=nil and mode=='Edit';surface.scroll.Visible=not draft.Visible
        if draft.Visible then draft.Text=d.original;footer.Text='  Draft mode | changes remain in this tab';return end
        activeText=d and (mode=='Result' and d.result or mode=='Diff' and Modules.Diff.summary(d.original,d.result) or mode=='Info' and d.report or mode=='Outline' and (function() local o={} for _,f in ipairs(Modules.Outline.scan(d.original)) do o[#o+1]=string.format('%d  %s',f.line,f.name) end return #o>0 and table.concat(o,'\n') or '-- No named functions found' end)() or d.original) or '-- Select a script in Explorer or tap + to create a document.'
        surface.set(activeText,reset);footer.Text='  '..surface.count()..' lines | '..#activeText..' bytes | Luau';matchPos=1;query=''
    end
    local redrawTabs
    local function remember() local d=docs.active;if d and d.mode~='Edit' then d.scrollPosition=surface.position() end end
    local function select(id)
        if not commit() then return end;remember();local d=Modules.Documents.select(docs,id);refresh(true);if d then surface.restore(d.scrollPosition) end;redrawTabs()
    end
    redrawTabs=function()
        W.clear(tabstrip);local x=0
        for _,d in ipairs(docs.items) do
            local tab=W.frame(tabstrip,UDim2.fromOffset(170,30),UDim2.fromOffset(x,0),d==docs.active and C.bg or C.panel)
            local image=W.new('ImageLabel',tab,{BackgroundTransparency=1,Size=UDim2.fromOffset(18,18),Position=UDim2.fromOffset(6,6)})
            local fallback=W.label(tab,'',UDim2.fromOffset(18,30),UDim2.fromOffset(6,0),C);Modules.Icons.apply(image,fallback,d.class or 'ModuleScript',ctx.studio)
            local b=W.button(tab,d.name,UDim2.fromOffset(116,30),UDim2.fromOffset(26,0),C,function() select(d.id) end);b.BackgroundTransparency=1;b.TextTruncate=Enum.TextTruncate.AtEnd;b.TextXAlignment=Enum.TextXAlignment.Left
            local close=W.button(tab,'×',UDim2.fromOffset(27,30),UDim2.fromOffset(143,0),C,function() if commit() then Modules.Documents.close(docs,d.id);redrawTabs();refresh(true) end end);close.BackgroundTransparency=1
            if d==docs.active then W.frame(tab,UDim2.new(1,0,0,2),UDim2.new(),C.blue) end
            x+=171
        end
        tabstrip.CanvasSize=UDim2.fromOffset(x,0)
    end
    local x=0
    local function tool(name,width,fn,mode)
        local b=W.button(tools,name,UDim2.fromOffset(width,29),UDim2.fromOffset(x,1),C,fn);x+=width+2;if mode then modeButtons[name]=b end;tools.CanvasSize=UDim2.fromOffset(x,0);return b
    end
    for _,name in ipairs({'Source','Result','Diff','Info','Outline','Edit'}) do tool(name,59,function() if docs.active and commit() then remember();docs.active.mode=name;refresh(true) end end,true) end
    tool('Rename',70,function()
        if not docs.active or not commit() then return end;local d=docs.active
        local result,r=Modules.Pipeline.rename(d.original);d.result=result;d.report=tostring(r.changed)..' bindings renamed\n'..tostring(r.reason)..'\n'..table.concat(r.renames or {},'\n');d.mode='Result';ctx.status(tostring(r.changed)..' bindings renamed');refresh(true)
    end)
    local function decode(inspect)
        if not docs.active or not commit() then return end;local d=docs.active
        local ok,text,meta=pcall(Modules.Bytecode.hex,d.original,inspect and 'inspect' or nil)
        d.result=ok and text or '-- Unsupported: '..tostring(text);d.report=ok and 'Offline bytecode analysis' or tostring(text)
        if ok then for k,v in pairs(meta or {}) do d.report..='\n'..k..': '..tostring(v) end end
        d.mode='Result';ctx.status(ok and 'Analysis complete' or 'Unsupported input');refresh(true)
    end
    tool('Select text',90,function() if not docs.active or body:FindFirstChild('ExpSelectionClose') then return end;local d=docs.active;local chosen=d.mode=='Edit' and draft.Text or activeText;local overlay=W.input(body,UDim2.new(1,0,1,-30),UDim2.new(),C,'Select and copy');overlay.ZIndex=12;overlay.MultiLine=true;overlay.TextWrapped=true;overlay.Font=Enum.Font.Code;overlay.Text=chosen;overlay.TextEditable=false;local close=W.button(body,'Close selection',UDim2.new(1,0,0,30),UDim2.new(0,0,1,-30),C,function() overlay:Destroy();body.ExpSelectionClose:Destroy() end);close.Name='ExpSelectionClose';close.ZIndex=12 end)
    tool('Decode HEX',96,function() decode(false) end);tool('Opcodes',76,function() decode(true) end)
    tool('A−',40,function() surface.zoom(-1) end);tool('A+',40,function() surface.zoom(1) end)
    tool('Find',51,function() searchbar.Visible=not searchbar.Visible;resize();if searchbar.Visible then find:CaptureFocus() end end)
    tool('Functions',84,function() if not docs.active or docs.active.mode=='Edit' then return end;outlineOpen=not outlineOpen;outline.Visible=outlineOpen;if outlineOpen then redrawOutline() end end)
    local function findNext()
        if not docs.active or docs.active.mode=='Edit' then return end
        local n=tonumber(find.Text);if n then local line=surface.jump(n);footer.Text='  Ln '..line..' | Luau';return end
        if find.Text~=query then query=find.Text;matchPos=1 end
        local a,b,line=Modules.SearchText.find(activeText,query,matchPos)
        if a then matchPos=b+1;surface.jump(line);footer.Text='  Ln '..line..' | Match' else ctx.status('No match') end
    end
    W.button(searchbar,'Next',UDim2.fromOffset(51,29),UDim2.new(1,-85,0,2),C,findNext)
    W.button(searchbar,'×',UDim2.fromOffset(29,29),UDim2.new(1,-31,0,2),C,function() searchbar.Visible=false;resize() end)
    find.FocusLost:Connect(function(enter) if enter then findNext() end end)
    ctx.newDocument=function()
        if not commit() then return end;remember();local d,err=Modules.Documents.open(docs,{},'Untitled.luau','');if not d then ctx.status(err);return end;d.mode='Edit';redrawTabs();refresh(true);ctx.focus='Editor';Modules.Layout.arrange(ctx)
    end
    resize();refresh(true)
    return {open=function(r)
        if not commit() then return end
        if opening then ctx.status('Source reader busy');return end
        for _,d in ipairs(docs.items) do if d.key==r.object then if not d.failed then select(d.id);return end;Modules.Documents.close(docs,d.id);break end end
        remember();opening=true;generation+=1;local id=generation;ctx.status('Opening '..r.name..'…')
        task.delay(10,function() if opening and generation==id and ctx.gui.Parent then ctx.status('Reader still busy. Native calls cannot be safely cancelled.') end end)
        task.spawn(function()
            local ok,text,why=pcall(Modules.Pipeline.open,r,ctx.studio)
            opening=false;if not ctx.gui.Parent or id~=generation then return end
            if not commit() then return end
            local d,err=Modules.Documents.open(docs,r.object,r.name,ok and text or '')
            if not d then ctx.status(err);return end;d.class=r.class
            d.report=ok and tostring(why) or tostring(text);d.failed=not ok or not text;if d.failed then d.mode='Info' end
            ctx.status(d.report);redrawTabs();refresh(true)
        end)
    end}
end
return E
