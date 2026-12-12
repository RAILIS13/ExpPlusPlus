local UI={}
function UI.start()
    local C,W=Modules.Theme(),Modules.Widgets;local gui,main,studio=Modules.Host.create(C)
    local ctx={C=C,gui=gui,main=main,studio=studio,focus='Explorer',sideFocus='Explorer',panels={},editorOpen=false,propsOpen=false}
    if not studio then main.BackgroundTransparency=1 end
    local status=W.label(main,'  Ready',UDim2.new(),UDim2.new(),C);status.TextColor3=C.muted;status.TextSize=12;status.BackgroundTransparency=0;status.BackgroundColor3=C.surface;ctx.statusLabel=status
    ctx.status=function(message) if gui.Parent then status.Text='  '..tostring(message) end end
    for _,name in ipairs({'Editor','Explorer','Properties'}) do ctx.panels[name]=W.frame(main,UDim2.new(),UDim2.new(),C.panel) end
    local restore
    if not studio then
        restore=W.button(gui,'Exp++',UDim2.fromOffset(64,28),UDim2.new(1,-70,0,6),C,function() main.Visible=true;restore.Visible=false end);restore.Visible=false
    end
    ctx.hide=function() if ctx.commitEditor and not ctx.commitEditor() then return end;if studio then gui.Enabled=false else main.Visible=false;restore.Visible=true end end
    ctx.toggleFocus=function(name) ctx.focus=name;ctx.solo=not ctx.solo;if name=='Editor' then ctx.editorOpen=true end;Modules.Layout.arrange(ctx) end
    ctx.go=function(name)
        if name~='Editor' and ctx.commitEditor and not ctx.commitEditor() then return end
        ctx.focus=name;ctx.solo=false
        if name=='Editor' then ctx.editorOpen=true else ctx.sideFocus=name;if name=='Properties' then ctx.propsOpen=true end end
        Modules.Layout.arrange(ctx)
    end
    local props=Modules.PropertiesPanel.create(ctx,ctx.panels.Properties);local editor=Modules.EditorPanel.create(ctx,ctx.panels.Editor)
    ctx.select=function(record,open)
        ctx.selected=record.object;props.show(record.object)
        if open and record.object:IsA('LuaSourceContainer') then ctx.editorOpen=true;ctx.focus='Editor';editor.open(record)
        elseif open then ctx.go('Properties') end
        Modules.Layout.arrange(ctx)
    end
    local explorer=Modules.ExplorerPanel.create(ctx,ctx.panels.Explorer)
    local commands={
        {name='Explorer',run=function() ctx.go('Explorer') end},
        {name='Properties',run=function() ctx.go('Properties') end},
        {name='Script Editor',run=function() ctx.go('Editor') end},
        {name='Show / hide Properties split',run=function() ctx.propsOpen=not ctx.propsOpen;ctx.sideFocus='Explorer';Modules.Layout.arrange(ctx) end},
        {name='Close editor / return to game',run=function() if ctx.commitEditor and not ctx.commitEditor() then return end;ctx.editorOpen=false;ctx.focus='Explorer';ctx.sideFocus='Explorer';ctx.solo=false;Modules.Layout.arrange(ctx) end},
        {name='Open selected script',run=explorer.open},
        {name='Refresh Explorer',run=explorer.scan},
        {name='Toggle live Explorer refresh (optional)',run=explorer.toggleLive},
        {name='Switch Project / Runtime',run=explorer.switchMode},
        {name='Cycle class filter',run=explorer.cycleFilter},
        {name='Toggle hierarchy / flat search results',run=explorer.toggleHierarchy},
        {name='Show / hide default scripts',run=explorer.toggleSystem},
        {name='Star selected object',run=explorer.star},
        {name='New source document',run=function() ctx.go('Editor');ctx.newDocument() end},
        {name='Preview selected model',run=function() Modules.ModelPreview.show(ctx,ctx.selected) end},
        {name='Restore workspace layout',run=function() ctx.solo=false;Modules.Layout.arrange(ctx) end},
    }
    if ctx.studio then commands[#commands+1]={name='Trace Lab (Studio test models)',run=function() Modules.TracePanel.open(ctx) end} end
    for _,c in ipairs(ctx.editorCommands or {}) do commands[#commands+1]=c end
    if Modules.LocalScene.allowed(game:GetService('RunService')) then commands[#commands+1]={name='Local Scene / Output (Studio client)',run=function() Modules.ScenePanel.open(ctx) end} end
    if game:GetService('RunService'):IsStudio() then commands[#commands+1]={name='Output (Studio logs)',run=function() Modules.OutputPanel.open(ctx) end} end
    ctx.menu=function() Modules.CommandPalette.open(ctx,commands) end
    Modules.Splitters.attach(ctx);main:GetPropertyChangedSignal('AbsoluteSize'):Connect(function() Modules.Layout.arrange(ctx) end)
    Modules.Layout.arrange(ctx);explorer.scan();return gui
end
return UI
