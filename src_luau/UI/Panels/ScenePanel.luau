local P={}
local sample='-- Studio client preview | coordinates are world coordinates\npart Floor 0 3 0 32 1 32 105 115 135\npart Wall 0 8 15 32 10 1 180 190 205\nsphere Orb 0 8 0 4 4 4 65 170 255\nwedge Ramp 8 5 0 8 4 8 255 165 60\nprint Scene ready'
function P.open(ctx)
    local W,C=Modules.Widgets,ctx.C;local run=game:GetService('RunService')
    if not Modules.LocalScene.allowed(run) then ctx.status('Local Scene requires a Studio client playtest');return end
    local old=ctx.main:FindFirstChild('ExpScenePanel');if old then old.Visible=true;return end
    if not ctx.scene then
        ctx.scene=Modules.LocalScene.new(run,workspace,Instance)
        ctx.gui.Destroying:Connect(function() ctx.scene.clear() end)
    end
    local frame=W.frame(ctx.main,UDim2.new(1,-12,1,-12),UDim2.fromOffset(6,6),C.panel);frame.Name='ExpScenePanel';frame.ZIndex=30
    local function z(o) o.ZIndex=31;return o end
    z(W.label(frame,'  Local Scene | Studio client only',UDim2.new(1,-36,0,28),UDim2.new(),C))
    local editor=z(W.input(frame,UDim2.new(1,-8,.56,-64),UDim2.fromOffset(4,60),C,'Scene commands'));editor.MultiLine=true;editor.TextWrapped=false;editor.Font=Enum.Font.Code;editor.TextSize=14;editor.TextXAlignment=Enum.TextXAlignment.Left;editor.TextYAlignment=Enum.TextYAlignment.Top;editor.Text=ctx.sceneText or sample
    local output=z(W.scroll(frame,UDim2.new(1,-8,.44,-6),UDim2.new(0,4,.56,2),C));output.ScrollingDirection=Enum.ScrollingDirection.Y
    local count=0
    local function log(level,line,msg)
        count+=1;local text=string.format('[%s]%s %s',level,line>0 and (' L'..line..':') or '',msg)
        local b=W.button(output,text,UDim2.new(1,-6,0,26),UDim2.fromOffset(0,(count-1)*27),C,function()
            if line>0 then editor:CaptureFocus();local at=Modules.ScenePlan.offset(editor.Text,line);pcall(function() editor.CursorPosition=utf8.len(editor.Text:sub(1,at-1))+1 end) end
        end);b.ZIndex=32;b.TextXAlignment=Enum.TextXAlignment.Left;b.TextTruncate=Enum.TextTruncate.AtEnd;b.TextSize=14
        if level=='Error' then b.TextColor3=Color3.fromRGB(255,120,120) end;output.CanvasSize=UDim2.fromOffset(0,count*27)
    end
    local function apply(close)
        W.clear(output);count=0;local plan,err=ctx.scene.apply(editor.Text)
        if not plan then log('Error',err.line,err.message);return end
        ctx.sceneText=editor.Text;log('OK',0,tostring(#plan.parts)..' local preview objects')
        for _,entry in ipairs(plan.messages) do log('Info',entry.line,entry.message) end
        if close then frame.Visible=false end
    end
    z(W.button(frame,'Apply',UDim2.new(.17,-3,0,26),UDim2.fromOffset(2,30),C,function() apply(false) end))
    z(W.button(frame,'Apply & close',UDim2.new(.30,-3,0,26),UDim2.new(.17,1,0,30),C,function() apply(true) end))
    z(W.button(frame,'Clear scene',UDim2.new(.21,-3,0,26),UDim2.new(.47,1,0,30),C,function() ctx.scene.clear();W.clear(output);count=0;log('Info',0,'Scene removed') end))
    z(W.button(frame,'Undo',UDim2.new(.16,-3,0,26),UDim2.new(.68,1,0,30),C,function() local plan,err,source=ctx.scene.undo();W.clear(output);count=0;if plan then editor.Text=source;ctx.sceneText=source;log('OK',0,'Previous scene restored') else log('Error',err.line,err.message) end end))
    z(W.button(frame,'Redo',UDim2.new(.16,-3,0,26),UDim2.new(.84,1,0,30),C,function() local plan,err,source=ctx.scene.redo();W.clear(output);count=0;if plan then editor.Text=source;ctx.sceneText=source;log('OK',0,'Scene restored') else log('Error',err.line,err.message) end end))
    z(W.button(frame,'X',UDim2.fromOffset(32,27),UDim2.new(1,-32,0,0),C,function() frame.Visible=false end))
    log('Info',0,'Commands: part, sphere, wedge, cylinder, clone, move, resize, color, rotate, material, transparency, reflectance, delete, print')
end
return P
