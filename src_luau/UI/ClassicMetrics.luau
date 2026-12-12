-- Compact classic Explorer metrics; independent of Roblox for layout tests.
local M={row=22,header=24,search=24,indent=15,icon=16,font=14,footer=18}
function M.tree(depth,flat)
    local x=flat and 0 or math.clamp(depth,0,30)*M.indent
    return x+3,x+19,x+39
end
function M.plan(w,h,focus,solo,editorOpen,propsOpen,rightWidth,split)
    w=math.max(1,w);h=math.max(1,h)
    local area=math.max(1,h-M.footer)
    if solo or w<560 then return {mode='single',area=area,right=w} end
    local right=math.clamp(rightWidth or math.floor(w*.39),190,math.min(w-100,math.floor(w*.62)))
    local upper=math.floor(area*math.clamp(split or .62,.30,.75))
    if not editorOpen then
        return {mode=propsOpen and h>=350 and 'dockSplit' or 'dock',area=area,right=right,upper=upper}
    end
    return {mode=propsOpen and h>=350 and 'triple' or 'dual',area=area,right=right,upper=upper}
end
return M
