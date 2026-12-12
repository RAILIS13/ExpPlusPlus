local P={}
function P.schema(class)
    local out,seen={},{};local schema=Modules.PropertySchema;local visited={}
    while class and not visited[class] do
        visited[class]=true;local entry=schema[class];if not entry then break end
        for _,p in ipairs(entry[2]) do if not seen[p[1]] then seen[p[1]]=true;out[#out+1]=p end end
        class=entry[1]
    end
    table.sort(out,function(a,b) if a[2]==b[2] then return a[1]<b[1] end return a[2]<b[2] end)
    return out
end
function P.rows(obj)
    local out={};if not obj or not obj.Parent then return out end
    for _,p in ipairs(P.schema(obj.ClassName)) do
        local ok,v=pcall(function() return obj[p[1]] end)
        if ok then out[#out+1]={name=p[1],category=p[2],kind=p[3],writable=p[4],value=v} end
    end
    local attrs=obj:GetAttributes();for k,v in pairs(attrs) do if k~='SourceText' then out[#out+1]={name=k,category='Attributes',kind=typeof(v),value=v,attribute=true,writable=true} end end
    for _,v in ipairs(obj:GetTags()) do out[#out+1]={name=v,category='Tags',kind='tag',value=true} end
    table.sort(out,function(a,b) if a.category==b.category then return a.name<b.name end return a.category<b.category end)
    return out
end
function P.format(v)
    if typeof(v)=='Color3' then return string.format('%d, %d, %d',math.round(v.R*255),math.round(v.G*255),math.round(v.B*255)) end
    return tostring(v):sub(1,1000)
end
return P
