local S={}
function S.find(source,query,after)
    if query=='' then return nil end
    local a,b=source:lower():find(query:lower(),math.max(1,after or 1),true)
    if not a then a,b=source:lower():find(query:lower(),1,true) end
    if not a then return nil end
    local _,lines=source:sub(1,a-1):gsub('\n','')
    return a,b,lines+1
end
return S
