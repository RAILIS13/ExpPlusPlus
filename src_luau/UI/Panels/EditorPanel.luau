local E={}
function E.create(ctx,panel)
    local W,C=Modules.Widgets,ctx.C;local docs=Modules.Documents.new(16);local config=Modules.Config;local opening=false;local generation=0
    local header=W.frame(panel,UDim2.new(1,0,0,29),UDim2.new(),C.panel)
    local title=W.label(header,'  Script Editor',UDim2.new(1,-110,1,0),UDim2.new(),C)
    local menuArrow=W.button(header,'',UDim2.fromOffset(35,28),UDim2.new(1,-110,0,0),C,function() ctx.menu() end);menuArrow.BackgroundTransparency=1;Modules.Disclosure.attach(menuArrow)(true,true,C.text)
    W.button(header,'+',UDim2.fromOffset(35,28),UDim2.new(1,-74,0,0),C,function() ctx.newDocument() end)
    W.button(header,'□',UDim2.fromOffset(35,28),UDim2.new(1,-37,0,0),C,function() ctx.toggleFocus('Editor') end)
    local tabstrip=W.scroll(panel,UDim2.new(1,0,0,32),UDim2.fromOffset(0,29),C);tabstrip.ScrollingDirection=Enum.ScrollingDirection.X
    local tools=W.scroll(panel,UDim2.new(1,0,0,33),UDim2.fromOffset(0,61),C);tools.ScrollingDirection=Enum.ScrollingDirection.X
    local searchbar=W.frame(panel,UDim2.new(1,0,0,33),UDim2.fromOffset(0,94),C.panel);searchbar.Visible=false
    local find=W.input(searchbar,UDim2.new(1,-135,1,-4),UDim2.fromOffset(3,2),C,'Find text or line number')
    local body=W.frame(panel,UDim2.new(1,0,1,-115),UDim2.fromOffset(0,94),C.bg)
    local surface=Modules.CodeSurface.create(ctx,body)
    local draft=W.input(body,UDim2.fromScale(1,1),UDim2.new(),C,'Paste source or HEX bytecode');draft.MultiLine=true;draft.TextWrapped=true;draft.Font=Enum.Font.Code;draft.TextSize=15;draft.TextXAlignment=Enum.TextXAlignment.Left;draft.TextYAlignment=Enum.TextYAlignment.Top;draft.Visible=false
    local outline=W.scroll(body,UDim2.new(1,0,1,0),UDim2.new(),C);outline.Visible=false;outline.ZIndex=5;outline.ScrollingDirection=Enum.ScrollingDirection.Y
    local footer=W.label(panel,'  Ln 1 | Luau',UDim2.new(1,-6,0,21),UDim2.new(0,3,1,-21),C);footer.TextColor3=C.muted;footer.TextSize=13
    local matchPos=0;local matchIndex=nil;local query='';local outlineOpen=false;local activeText='';local modeButtons={}
    local function commit()
        local d=docs.active
        if d and d.mode=='Edit' then
            if draft.Text~=d.original then
                local ok,err=Modules.Documents.update(d,draft.Text,config.MaxSource);if not ok then ctx.status(err);return false end
                d.renamedFor=nil;ctx.status('Draft saved locally; not executed')
            end
            d.mode='Source'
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
        local d=docs.active;local mode=d and d.mode or 'Source';title.Text='  ScriptViewer'..(d and (' - '..d.name) or '')
        for name,b in pairs(modeButtons) do b.BackgroundColor3=name==mode and C.accent or C.surface end
        outlineOpen=false;outline.Visible=false
        draft.Visible=d~=nil and mode=='Edit';surface.scroll.Visible=not draft.Visible
        if draft.Visible then draft.Text=d.original;footer.Text='  Draft only | Apply saves text, not running code';return end
        if d and mode=='Renamed' and d.renamedFor~=d.original then
            local result,r=Modules.Pipeline.rename(d.original);d.result=result;d.renamedFor=d.original;d.renameCount=r.changed;d.renameReport=tostring(r.reason)
        end
        activeText=d and (mode=='Renamed' and d.result or d.original) or '-- Select a script in Explorer or tap + to create a document.'
        surface.set(activeText,reset);footer.Text='  '..surface.count()..' lines | '..#activeText..' bytes | '..(mode=='Renamed' and (tostring(d.renameCount or 0)..' renamed (inferred)') or 'Luau');matchPos=0;matchIndex=nil;query=''
    end
    ctx.commitEditor=function() if docs.active and docs.active.mode=='Edit' then if not commit() then return false end;refresh(false) end;return true end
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
    for _,name in ipairs({'Source','Renamed'}) do tool(name,84,function() if docs.active and commit() then remember();docs.active.mode=name;refresh(true) end end,true) end
    tool('Edit',52,function()
        local d=docs.active;if not d or d.mode=='Edit' then return end
        if typeof(d.key)=='Instance' then
            local copy,err=Modules.Documents.open(docs,{},d.name..' (Draft)',d.original);if not copy then ctx.status(err);return end;if ctx.studio and d.studioSource then copy.target=d.key;copy.baseSource=d.original end;d=copy;redrawTabs()
        end
        d.mode='Edit';refresh(true);draft:CaptureFocus()
    end)
    tool('Apply',54,function() if commit() then refresh(true) end end)
    tool('Cancel',58,function() if docs.active and docs.active.mode=='Edit' then docs.active.mode='Source';refresh(true);ctx.status('Draft changes discarded') end end)
    tool('Find',48,function() searchbar.Visible=not searchbar.Visible;resize();if searchbar.Visible then find:CaptureFocus() end end)
    ctx.editorCommands={}
    local function command(name,fn) table.insert(ctx.editorCommands,{name=name,run=fn}) end
    local function report(name,text)
        local d,err=Modules.Documents.open(docs,{},name,text);if not d then ctx.status(err);return end
        d.mode='Source';redrawTabs();refresh(true);ctx.go('Editor')
    end
    local function decode(mode)
        if not docs.active or not commit() then return end;local d=docs.active
        local ok,text=pcall(Modules.Bytecode.hex,d.original,mode)
        report('Bytecode analysis',ok and text or ('-- Unsupported: '..tostring(text)))
    end
    command('Editor: undo saved edit',function() if docs.active and commit() then if Modules.Documents.travel(docs.active,'undo')~=nil then refresh(true);ctx.status('Edit undone') else ctx.status('Nothing to undo') end end end)
    command('Editor: redo saved edit',function() if docs.active and commit() then if Modules.Documents.travel(docs.active,'redo')~=nil then refresh(true);ctx.status('Edit restored') else ctx.status('Nothing to redo') end end end)
    command('Editor: decode supplied HEX',function() decode(nil) end)
    command('Editor: inspect supplied HEX opcodes',function() decode('inspect') end)
    command('Editor: supplied HEX control flow',function() decode('graph') end)
    command('Editor: source metrics',function() if docs.active and commit() then local ok,r=pcall(Modules.SourceMetrics.describe,docs.active.original);report('Source metrics',tostring(r)) end end)
    command('Editor: behavior JSON report',function() if docs.active and commit() then local ok,r=pcall(function() return Modules.BehaviorModel.describe(game:GetService('HttpService'):JSONDecode(docs.active.original)) end);report('Behavior report',tostring(r)) end end)
    command('Editor: rename report',function() if docs.active and commit() then local _,r=Modules.Pipeline.rename(docs.active.original);local lines={tostring(r.changed)..' bindings renamed',tostring(r.reason)};for _,e in ipairs(r.evidence or {}) do lines[#lines+1]=string.format('Line %d: %s -> %s (%d references)',e.line,e.original,e.suggested,e.references) end;report('Rename report',table.concat(lines,'\n')) end end)
    command('Editor: select and copy text',function() if not docs.active or body:FindFirstChild('ExpSelectionClose') then return end;local d=docs.active;local chosen=d.mode=='Edit' and draft.Text or activeText;local overlay=W.input(body,UDim2.new(1,0,1,-30),UDim2.new(),C,'Select and copy');overlay.ZIndex=12;overlay.MultiLine=true;overlay.TextWrapped=true;overlay.Font=Enum.Font.Code;overlay.Text=chosen;overlay.TextEditable=false;local close=W.button(body,'Close selection',UDim2.new(1,0,0,30),UDim2.new(0,0,1,-30),C,function() overlay:Destroy();body.ExpSelectionClose:Destroy() end);close.Name='ExpSelectionClose';close.ZIndex=12 end)
    command('Editor: zoom out',function() surface.zoom(-1) end);command('Editor: zoom in',function() surface.zoom(1) end)
    command('Editor: functions',function() if not docs.active or docs.active.mode=='Edit' then return end;outlineOpen=not outlineOpen;outline.Visible=outlineOpen;if outlineOpen then redrawOutline() end end)
    command('Editor: check draft syntax (if compiler available)',function()
        if not docs.active then return end
        local text=docs.active.mode=='Edit' and draft.Text or docs.active.original
        local ok,err=Modules.SyntaxGuard.check(text);ctx.status(ok==true and 'Syntax check passed (not executed)' or tostring(err or 'Syntax error'))
    end)
    if ctx.studio then command('Editor: apply saved draft to original (Studio edit mode)',function()
        local d=docs.active;if not d or not d.target or not d.baseSource then ctx.status('Open a native Studio source and create a draft first');return end
        if not commit() then return end
        if d.applying then ctx.status('Source update already in progress');return end
        d.applying=true;local proposed=d.original
        local ok,err=Modules.SourceTransaction.apply(game:GetService('RunService'),game:GetService('ScriptEditorService'),d.target,d.baseSource,proposed)
        d.applying=false
        if ok then
            d.baseSource=proposed
            for _,original in ipairs(docs.items) do if original.key==d.target then Modules.Documents.update(original,proposed,config.MaxSource) end end
            ctx.status('Project source updated in Studio; not executed')
        else ctx.status(err) end
        refresh(true)
    end) end
    if ctx.studio then command('Editor: open original in native Studio editor',function()
        if not docs.active or not commit() then return end
        local key=docs.active.key
        if typeof(key)~='Instance' or not key:IsA('LuaSourceContainer') then ctx.status('Select a project script first');return end
        if game:GetService('RunService'):IsRunning() then ctx.status('Stop playtest before editing project source');return end
        local ok,result=pcall(function() return game:GetService('ScriptEditorService'):OpenScriptDocumentAsync(key) end);ctx.status(ok and result and 'Native editor opened' or 'Native editor unavailable')
    end) end
    local function findNext(direction)
        if not docs.active or docs.active.mode=='Edit' then return end
        local n=tonumber(find.Text);if n then local line=surface.jump(n);footer.Text='  Ln '..line..' | Luau';return end
        if find.Text~=query or not matchIndex then
            query=find.Text;matchPos=0;local ok,index=pcall(Modules.FindIndex.build,activeText,query)
            if not ok then matchIndex=nil;ctx.status(index);return end;matchIndex=index
        end
        local match,i=Modules.FindIndex.step(matchIndex,matchPos,direction)
        if match then matchPos=i;surface.jump(match.line);footer.Text='  Ln '..match.line..', byte '..match.column..' | '..i..' / '..#matchIndex.matches..(matchIndex.limited and '+' or '') else ctx.status('No match') end
    end
    W.button(searchbar,'Prev',UDim2.fromOffset(45,29),UDim2.new(1,-132,0,2),C,function() findNext(-1) end)
    W.button(searchbar,'Next',UDim2.fromOffset(51,29),UDim2.new(1,-85,0,2),C,findNext)
    W.button(searchbar,'×',UDim2.fromOffset(29,29),UDim2.new(1,-31,0,2),C,function() searchbar.Visible=false;resize() end)
    find.FocusLost:Connect(function(enter) if enter then findNext() end end)
    ctx.newDocument=function()
        if not commit() then return end;remember();local d,err=Modules.Documents.open(docs,{},'Untitled.luau','');if not d then ctx.status(err);return end;d.mode='Edit';redrawTabs();refresh(true);ctx.focus='Editor';Modules.Layout.arrange(ctx)
    end
    ctx.jumpDiagnostic=function(record)
        if not record.line or not record.source then return false end
        for _,d in ipairs(docs.items) do
            if typeof(d.key)=='Instance' and d.key:GetFullName()==record.source then
                select(d.id);if docs.active~=d then return false end;d.mode='Source';refresh(true);ctx.go('Editor');local line=surface.jump(record.line);footer.Text='  Ln '..line..' | Output';return true
            end
        end
        return false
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
            d.report=ok and tostring(why) or tostring(text);d.failed=not ok or not text;d.studioSource=ctx.studio and not d.failed and d.report:sub(1,20)=='Studio editor source';if d.failed then d.original='-- Source unavailable: '..d.report:gsub('[\r\n]',' ');d.mode='Source' end
            ctx.status(d.report);redrawTabs();refresh(true)
        end)
    end}
end
return E
