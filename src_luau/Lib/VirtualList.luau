local V={}
function V.window(count,offset,height,rowHeight)
    local first=math.max(1,math.min(count,math.floor(math.max(0,offset)/rowHeight)+1-2))
    local last=math.min(count,math.ceil((offset+height)/rowHeight)+2)
    return first,last
end
function V.attach(scroll,rowHeight,make,bind)
    local items,pool={},{};local width=0;local api={};local queued=false
    local function draw()
        if not scroll.Parent then return end
        local first,last=V.window(#items,scroll.CanvasPosition.Y,scroll.AbsoluteWindowSize.Y,rowHeight)
        local count=math.max(0,last-first+1)
        for j=1,count do
            if not pool[j] then pool[j]=make(scroll) end
            local row=pool[j];row.frame.Visible=true;row.frame.Size=width>0 and UDim2.fromOffset(width,rowHeight) or UDim2.new(1,-5,0,rowHeight);row.frame.Position=UDim2.fromOffset(0,(first+j-2)*rowHeight);bind(row,items[first+j-1],first+j-1)
        end
        for j=count+1,#pool do pool[j].frame.Visible=false end
    end
    local function schedule() if queued then return end;queued=true;task.defer(function() queued=false;draw() end) end
    scroll:GetPropertyChangedSignal('CanvasPosition'):Connect(schedule);scroll:GetPropertyChangedSignal('AbsoluteWindowSize'):Connect(schedule)
    function api.set(new,reset,newWidth) items=new;width=newWidth or 0;scroll.CanvasSize=UDim2.fromOffset(width,#items*rowHeight);if reset then scroll.CanvasPosition=Vector2.zero end;draw() end
    function api.refresh() draw() end
    function api.jump(line) scroll.CanvasPosition=Vector2.new(scroll.CanvasPosition.X,math.max(0,(line-1)*rowHeight));draw() end
    return api
end
return V
