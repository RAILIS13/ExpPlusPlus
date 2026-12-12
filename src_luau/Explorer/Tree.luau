local T={}
function T.collect(roots,alive,progress,includeSystem)
    local C=Modules.Config;local players=game:GetService("Players");local result,stack,seen={},{},{};local count=0
    for i=#roots,1,-1 do stack[#stack+1]={object=roots[i],depth=0} end
    while #stack>0 and count<C.MaxObjects do
        if not alive() then return {},true end
        local r=table.remove(stack);local o=r.object
        if not seen[o] and o.Parent and (includeSystem or not Modules.OriginFilter.isSystem(o.Name,o:GetFullName())) and not (o:IsA("Model") and players:GetPlayerFromCharacter(o)) then
            seen[o]=true;count+=1
            r.name=o.Name;r.path=o:GetFullName();r.class=o.ClassName
            local ok,kids=pcall(function() return o:GetChildren() end);kids=ok and kids or {}
            table.sort(kids,function(a,b) return a.Name<b.Name end)
            r.hasChildren=#kids>0;result[#result+1]=r
            for i=#kids,1,-1 do if #stack+count>=C.MaxObjects then break end;stack[#stack+1]={object=kids[i],depth=r.depth+1} end
            if count%C.Batch==0 then progress(count);task.wait() end
        end
    end
    return result,#stack>0 or count>=C.MaxObjects
end
function T.visible(records,expanded,query,filter,stars)
    local out={};local hiddenDepth=nil;query=query:lower()
    for _,r in ipairs(records) do
        if hiddenDepth and r.depth<=hiddenDepth then hiddenDepth=nil end
        local searching=query~='' or filter~='All'
        if (searching or not hiddenDepth) and (typeof(r.object)~="Instance" or r.object.Parent) and Modules.Query.matches(r,query) then
            local matches=filter=='All' or filter==r.class or (filter=='Scripts' and (r.class=='LocalScript' or r.class=='ModuleScript' or r.class=='Script')) or (filter=='Stars' and stars[r.object])
            if matches then out[#out+1]=r end
        end
        if not searching and not hiddenDepth and r.hasChildren and not expanded[r.object] then hiddenDepth=r.depth end
    end
    return out
end
return T
