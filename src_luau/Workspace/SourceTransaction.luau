-- Explicit compare-and-swap for a developer's own Studio document, never a running script.
local T={}
function T.replace(current,expected,proposed)
    assert(type(current)=='string' and type(expected)=='string' and type(proposed)=='string','Invalid source transaction')
    assert(current==expected,'Source changed in native editor; reopen and merge manually')
    assert(#proposed<=180000,'Source exceeds limit')
    return proposed
end
function T.apply(run,service,target,expected,proposed)
    if not run:IsStudio() or run:IsRunning() then return false,'Stop playtest; Studio edit mode required' end
    if not target or not target.Parent or not target:IsA('LuaSourceContainer') then return false,'Original script no longer available' end
    local ok,err=pcall(function()
        service:UpdateSourceAsync(target,function(current) return T.replace(current,expected,proposed) end)
    end)
    if not ok then return false,tostring(err) end
    return true
end
return T
