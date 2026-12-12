local V={}
function V.window(count,offset,height,rowHeight)
    assert(type(rowHeight)=="number" and rowHeight>0 and rowHeight<math.huge,"Invalid row height")
    if count<=0 then return 1,0 end
    height=math.max(0,height);offset=math.clamp(offset,0,math.max(0,count*rowHeight-height))
    local first=math.max(1,math.min(count,math.floor(offset/rowHeight)+1-2))
    local last=math.min(count,math.ceil((offset+height)/rowHeight)+2)
    return first,last
end
function V.attach(scroll,rowHeight,make,bind,recycle)
    local items,pool={},{};local width=0;local api={};local queued=false;local disposed=false;local connections={}
    local function draw()
        if disposed or not scroll.Parent then return end
        local first,last=V.window(#items,scroll.CanvasPosition.Y,scroll.AbsoluteWindowSize.Y,rowHeight)
        local count=math.max(0,last-first+1)
        for j=1,count do
            if not pool[j] then pool[j]=make(scroll) end
            local row=pool[j];row.frame.Visible=true;row.frame.Size=width>0 and UDim2.fromOffset(width,rowHeight) or UDim2.new(1,-5,0,rowHeight);row.frame.Position=UDim2.fromOffset(0,(first+j-2)*rowHeight);bind(row,items[first+j-1],first+j-1)
        end
        for j=count+1,#pool do local row=pool[j];if row.frame.Visible and recycle then recycle(row) end;row.frame.Visible=false end
    end
    local function schedule() if disposed or queued then return end;queued=true;task.defer(function() queued=false;draw() end) end
    connections[1]=scroll:GetPropertyChangedSignal('CanvasPosition'):Connect(schedule)
    connections[2]=scroll:GetPropertyChangedSignal('AbsoluteWindowSize'):Connect(schedule)
    function api.dispose()
        if disposed then return end;disposed=true
        for _,c in ipairs(connections) do c:Disconnect() end;table.clear(connections)
        for _,row in ipairs(pool) do if recycle then recycle(row) end;row.frame:Destroy() end
        table.clear(pool);items={}
    end
    connections[3]=scroll.Destroying:Connect(api.dispose)
    function api.set(new,reset,newWidth) if disposed then return end;items=new;width=newWidth or 0;scroll.CanvasSize=UDim2.fromOffset(width,#items*rowHeight);if reset then scroll.CanvasPosition=Vector2.zero end;draw() end
    function api.setRowHeight(height)
        if disposed then return end
        assert(type(height)=='number' and height>=12 and height<=80,'Invalid row height')
        local line=scroll.CanvasPosition.Y/rowHeight;rowHeight=height;scroll.CanvasSize=UDim2.fromOffset(width,#items*rowHeight);scroll.CanvasPosition=Vector2.new(scroll.CanvasPosition.X,line*rowHeight);draw()
    end
    function api.refresh() draw() end
    function api.jump(line) if disposed then return end;scroll.CanvasPosition=Vector2.new(scroll.CanvasPosition.X,math.max(0,(line-1)*rowHeight));draw() end
    return api
end
return V
