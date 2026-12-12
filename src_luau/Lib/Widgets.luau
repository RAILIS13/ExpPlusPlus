local W={}
function W.new(class,parent,props)
    local o=Instance.new(class)
    for k,v in pairs(props) do o[k]=v end
    o.Parent=parent;return o
end
function W.frame(parent,size,pos,color)
    return W.new('Frame',parent,{Size=size,Position=pos,BackgroundColor3=color,BorderSizePixel=0,ClipsDescendants=true})
end
function W.label(parent,text,size,pos,C)
    return W.new('TextLabel',parent,{Text=text,Size=size,Position=pos,BackgroundTransparency=1,TextColor3=C.text,Font=Enum.Font.SourceSans,TextSize=16,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd})
end
function W.button(parent,text,size,pos,C,fn)
    local b=W.new('TextButton',parent,{Text=text,Size=size,Position=pos,BackgroundColor3=C.surface,TextColor3=C.text,Font=Enum.Font.SourceSans,TextSize=16,BorderSizePixel=0})
    if fn then b.Activated:Connect(fn) end;return b
end
function W.input(parent,size,pos,C,placeholder)
    return W.new('TextBox',parent,{Size=size,Position=pos,Text='',PlaceholderText=placeholder,ClearTextOnFocus=false,BackgroundColor3=C.bg,TextColor3=C.text,PlaceholderColor3=C.muted,TextSize=16,Font=Enum.Font.SourceSans,BorderSizePixel=0})
end
function W.scroll(parent,size,pos,C)
    return W.new('ScrollingFrame',parent,{Size=size,Position=pos,BackgroundColor3=C.bg,BorderSizePixel=0,CanvasSize=UDim2.new(),ScrollBarThickness=5,ScrollingDirection=Enum.ScrollingDirection.XY})
end
function W.clear(parent) for _,o in ipairs(parent:GetChildren()) do o:Destroy() end end
return W
