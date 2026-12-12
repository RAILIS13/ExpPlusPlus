local T={}
function T.collect(roots,alive,progress,includeSystem)
    local C=Modules.Config;local players=game:GetService("Players");local result,stack,seen={},{},{};local count=0;local truncated=false
    for i=#roots,1,-1 do stack[#stack+1]={object=roots[i],depth=0} end
    while #stack>0 and count<C.MaxObjects do
        if not alive() then return {},true end
        local r=table.remove(stack);local o=r.object
        if not seen[o] and o.Parent and (includeSystem or not Modules.OriginFilter.isSystem(o.Name,o:GetFullName())) and not (o:IsA("Model") and players:GetPlayerFromCharacter(o)) then
            seen[o]=true;count+=1
            r.name=o.Name;r.path=o:GetFullName();r.class=o.ClassName
            local ok,kids=pcall(function() return o:GetChildren() end);kids=ok and kids or {}
            table.sort(kids,function(a,b)
                local an,bn=a.Name:lower(),b.Name:lower()
                if an~=bn then return an<bn end
                if a.Name~=b.Name then return a.Name<b.Name end
                return a.ClassName<b.ClassName
            end)
            r.hasChildren=#kids>0;result[#result+1]=r
            for i=#kids,1,-1 do if #stack+count>=C.MaxObjects then truncated=true;break end;stack[#stack+1]={object=kids[i],depth=r.depth+1} end
            if count%C.Batch==0 then progress(count);task.wait() end
        end
    end
    -- Reflect actual indexed children, not children hidden by filters or limits.
    for i,r in ipairs(result) do local nextRow=result[i+1];r.hasChildren=nextRow~=nil and nextRow.depth>r.depth end
    return result,truncated or #stack>0 or count>=C.MaxObjects
end
function T.visible(records,expanded,query,filter,stars)
    local out={};local hiddenDepth=nil;local terms,err=Modules.Query.compile(query);if not terms then return out,err end;local searching=#terms>0 or filter~='All'
    for _,r in ipairs(records) do
        if hiddenDepth and r.depth<=hiddenDepth then hiddenDepth=nil end
        if (searching or not hiddenDepth) and (typeof(r.object)~="Instance" or r.object.Parent) and Modules.Query.test(r,terms) then
            local matches=filter=='All' or filter==r.class or (filter=='Scripts' and (r.class=='LocalScript' or r.class=='ModuleScript' or r.class=='Script')) or (filter=='Stars' and stars[r.object])
            if matches then out[#out+1]=r end
        end
        if not searching and not hiddenDepth and r.hasChildren and not expanded[r.object] then hiddenDepth=r.depth end
    end
    return out
end
-- Preserve the ancestry of search matches without modifying expansion state.
-- One forward pass constructs parent indices; one reverse pass marks ancestors.
function T.contextRows(records,matches)
    local wanted,marked,parents,stack,ancestors={}, {}, {}, {}, {}
    for _,r in ipairs(matches) do wanted[r.object]=true end
    for i,r in ipairs(records) do
        while #stack>0 and records[stack[#stack]].depth>=r.depth do table.remove(stack) end
        parents[i]=stack[#stack];stack[#stack+1]=i
        marked[i]=wanted[r.object] or false
    end
    for i=#records,1,-1 do if marked[i] and parents[i] then marked[parents[i]]=true end end
    local out={}
    for i,r in ipairs(records) do
        if marked[i] and (typeof(r.object)~='Instance' or r.object.Parent) then
            out[#out+1]=r
            if not wanted[r.object] then ancestors[r.object]=true end
        end
    end
    return out,ancestors
end
function T.anchor(rows,offset,rowHeight)
    local i=math.floor(math.max(0,offset)/rowHeight)+1
    local row=rows[i];return row and row.object or nil,math.max(0,offset)%rowHeight
end
function T.restoreAnchor(rows,object,remainder,rowHeight,fallback)
    if object~=nil then for i,r in ipairs(rows) do if r.object==object then return (i-1)*rowHeight+remainder end end end
    return fallback
end
return T
