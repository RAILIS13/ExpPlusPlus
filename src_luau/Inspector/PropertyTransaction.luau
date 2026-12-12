-- Compare-and-swap for explicitly edited own Studio project properties.
local P={}
function P.apply(run,obj,record,value)
    if not run:IsStudio() or run:IsRunning() then return false,'Studio edit mode required' end
    if not obj or not obj.Parent or not record or not record.writable or record.name=='Parent' then return false,'Property unavailable or read-only' end
    local ok,err=pcall(function()
        local current
        if record.attribute then current=obj:GetAttribute(record.name) else current=obj[record.name] end
        assert(current==record.value,'Property changed since selection; refresh and retry')
        if record.attribute then obj:SetAttribute(record.name,value) else obj[record.name]=value end
    end)
    if not ok then return false,tostring(err) end
    return true
end
return P
