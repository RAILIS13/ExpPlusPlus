local Guard={}
function Guard.check(source)
    if type(loadstring)~='function' then return nil,'Compiler unavailable' end
    -- Compile only: never invoke the returned function.
    local ok,fn,err=pcall(loadstring,source)
    if not ok then return false,tostring(fn) end
    return type(fn)=='function',err
end
return Guard
