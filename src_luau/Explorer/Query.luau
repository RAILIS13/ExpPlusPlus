local Q={}
function Q.matches(r,query)
    for term in query:lower():gmatch('%S+') do
        local neg=term:sub(1,1)=='!';if neg then term=term:sub(2) end
        local key,val=term:match('^(%a+):(.+)$');local yes
        if key=='class' then yes=r.class:lower()==val
        elseif key=='name' then yes=(r.name or r.path):lower():find(val,1,true)~=nil
        elseif key=='path' then yes=r.path:lower():find(val,1,true)~=nil
        else yes=r.path:lower():find(term,1,true)~=nil end
        if yes==neg then return false end
    end
    return true
end
return Q
