local S={}
function S.create(ctx,parent)
    local W,C=Modules.Widgets,ctx.C
    local scroll=W.scroll(parent,UDim2.fromScale(1,1),UDim2.new(),C);scroll.ScrollingDirection=Enum.ScrollingDirection.XY
    local lineHeight=19;local fontSize=15;local rows={};local selected=nil;local raw='';local widths={};local highlighted={};local baseWidth=0;local virtual
    virtual=Modules.VirtualList.attach(scroll,lineHeight,function(p)
        local r={frame=W.frame(p,UDim2.new(),UDim2.new(),C.bg)}
        r.code=W.label(r.frame,'',UDim2.new(1,-58,1,0),UDim2.fromOffset(58,0),C);r.code.Font=Enum.Font.Code;r.code.TextSize=fontSize;r.code.TextTruncate=Enum.TextTruncate.None;r.code.RichText=true
        r.gutter=W.label(r.frame,'',UDim2.fromOffset(48,lineHeight),UDim2.new(),C);r.gutter.Font=Enum.Font.Code;r.gutter.TextSize=fontSize;r.gutter.TextXAlignment=Enum.TextXAlignment.Right;r.gutter.TextColor3=C.muted;r.gutter.BackgroundTransparency=0;r.gutter.BackgroundColor3=C.bg;r.gutter.ZIndex=3
        return r
    end,function(r,line,i)
        r.code.TextSize=fontSize;r.gutter.TextSize=fontSize;r.gutter.Size=UDim2.fromOffset(48,lineHeight);r.code.Text=line;r.frame.BackgroundColor3=selected==i and C.surface or C.bg
        r.gutter.Position=UDim2.fromOffset(scroll.CanvasPosition.X,0);r.gutter.Text=tostring(i)..' ';r.gutter.TextColor3=selected==i and C.text or C.muted
    end)
    local function dimensions(reset)
        virtual.set(rows,reset,math.max(baseWidth,scroll.AbsoluteWindowSize.X-5))
    end
    local api={scroll=scroll}
    function api.set(source,reset)
        raw=source;highlighted,widths=Modules.Highlighter.lines(source);rows=highlighted;selected=nil;baseWidth=0
        for _,w in ipairs(widths) do baseWidth=math.max(baseWidth,math.min(1002,w)*math.ceil(fontSize*.67)+80) end
        dimensions(reset)
    end
    function api.jump(line)
        line=math.clamp(math.floor(tonumber(line) or 1),1,math.max(1,#rows));selected=line;virtual.jump(line);return line
    end
    function api.zoom(delta)
        fontSize=math.clamp(fontSize+delta,11,24);lineHeight=fontSize+5;virtual.setRowHeight(lineHeight);baseWidth=0
        for _,w in ipairs(widths) do baseWidth=math.max(baseWidth,math.min(1002,w)*math.ceil(fontSize*.67)+80) end
        dimensions(false)
    end
    function api.count() return #rows end
    function api.text() return raw end
    function api.position() return scroll.CanvasPosition end
    function api.restore(pos) if pos then scroll.CanvasPosition=pos;virtual.refresh() end end
    scroll:GetPropertyChangedSignal('AbsoluteWindowSize'):Connect(function() dimensions(false) end)
    return api
end
return S
