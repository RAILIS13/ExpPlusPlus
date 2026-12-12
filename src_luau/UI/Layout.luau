local L={}
function L.plan(w,h,focus,solo,rightWidth,split)
    local top=60;local bottom=20;local area=math.max(1,h-top-bottom)
    if solo or w<560 then return {mode='single',top=top,area=area} end
    local right=math.clamp(rightWidth or math.floor(w*.36),180,math.max(180,math.floor(w*.52)))
    if h<460 then return {mode='dual',top=top,area=area,right=right} end
    local upper=math.floor(area*math.clamp(split or .55,.3,.7))
    return {mode='triple',top=top,area=area,right=right,upper=upper}
end
function L.arrange(ctx)
    local p,s=ctx.panels,ctx.splitters
    local w,h=ctx.main.AbsoluteSize.X,ctx.main.AbsoluteSize.Y
    local plan=Modules.ClassicMetrics.plan(w,h,ctx.focus,ctx.solo,ctx.editorOpen,ctx.propsOpen,ctx.rightWidth,ctx.split)
    local area,right=plan.area,plan.right;local gap=5
    for _,panel in pairs(p) do panel.Visible=false end
    if s then s.vertical.Visible=plan.mode~='single';s.horizontal.Visible=plan.mode=='triple' or plan.mode=='dockSplit' end
    local function place(name,x,y,width,height)
        local panel=p[name];panel.Position=UDim2.fromOffset(x,y);panel.Size=UDim2.fromOffset(math.max(1,width),math.max(1,height));panel.Visible=true
    end
    if plan.mode=='single' then
        place(ctx.focus,0,0,w,area)
    else
        local x=w-right
        if plan.mode=='dual' or plan.mode=='triple' then place('Editor',0,0,x-gap,area) end
        if plan.mode=='triple' or plan.mode=='dockSplit' then
            place('Explorer',x,0,right,plan.upper)
            place('Properties',x,plan.upper+gap,right,area-plan.upper-gap)
            if s then s.horizontal.Position=UDim2.fromOffset(x,plan.upper);s.horizontal.Size=UDim2.fromOffset(right,gap) end
        else
            place(ctx.sideFocus or 'Explorer',x,0,right,area)
        end
        if s then s.vertical.Position=UDim2.fromOffset(x-gap,0);s.vertical.Size=UDim2.fromOffset(gap,area) end
    end
    if ctx.statusLabel then
        local statusWidth=(plan.mode=='dock' or plan.mode=='dockSplit') and right or w
        ctx.statusLabel.Position=UDim2.fromOffset(w-statusWidth,area)
        ctx.statusLabel.Size=UDim2.fromOffset(statusWidth,Modules.ClassicMetrics.footer)
    end
end
return L
