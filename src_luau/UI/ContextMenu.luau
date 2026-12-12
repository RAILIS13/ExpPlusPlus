local M={}
function M.geometry(w,h,x,y,count)
    local width=math.max(1,math.min(224,w));local height=math.max(1,math.min(h,28+count*28))
    return math.clamp(x,0,math.max(0,w-width)),math.clamp(y,0,math.max(0,h-height)),width,height
end
function M.invoke(action)
    if type(action)~='table' or type(action.run)~='function' then return false,'Action unavailable' end
    return pcall(action.run)
end
function M.open(ctx,point,title,actions)
    local W,C=Modules.Widgets,ctx.C
    local old=ctx.main:FindFirstChild('ExpContextMenu');if old then old:Destroy() end
    local overlay=W.new('TextButton',ctx.main,{Name='ExpContextMenu',Text='',AutoButtonColor=false,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=48})
    overlay.Activated:Connect(function() overlay:Destroy() end)
    local origin=ctx.main.AbsolutePosition;local size=ctx.main.AbsoluteSize
    local x,y,w,h=M.geometry(size.X,size.Y,point.X-origin.X,point.Y-origin.Y,#actions)
    local frame=W.frame(overlay,UDim2.fromOffset(w,h),UDim2.fromOffset(x,y),C.surface);frame.ZIndex=49;frame.Active=true
    W.new('UIStroke',frame,{Color=C.outline,Thickness=1})
    local header=W.label(frame,'  '..title,UDim2.new(1,-28,0,28),UDim2.new(),C);header.ZIndex=50;header.TextSize=14
    W.button(frame,'X',UDim2.fromOffset(26,27),UDim2.new(1,-26,0,0),C,function() overlay:Destroy() end).ZIndex=51
    local list=W.scroll(frame,UDim2.new(1,0,1,-28),UDim2.fromOffset(0,28),C);list.ZIndex=50;list.ScrollingDirection=Enum.ScrollingDirection.Y;list.CanvasSize=UDim2.fromOffset(0,#actions*28)
    for i,a in ipairs(actions) do
        local b=W.button(list,'  '..a.name,UDim2.new(1,-3,0,27),UDim2.fromOffset(0,(i-1)*28),C,function() overlay:Destroy();local ok,err=M.invoke(a);if not ok then ctx.status("Action failed: "..tostring(err)) end end);b.ZIndex=51;b.TextSize=15;b.TextXAlignment=Enum.TextXAlignment.Left
    end
end
return M
