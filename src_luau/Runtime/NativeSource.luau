local N={busy=false}
-- Optional, read-only adapter for scripts in a personally owned experience.
function N.available() return type(decompile)=='function' end
function N.read(object)
    if not Modules.Access.owned() then return nil,'Native source is available only in your personally owned place.' end
    if not object or not object.Parent or not (object:IsA('LocalScript') or object:IsA('ModuleScript') or (object:IsA('Script') and object.RunContext==Enum.RunContext.Client)) then return nil,'Select a live client script.' end
    if not N.available() then return nil,'Native decompiler is unavailable. Paste your own source instead.' end
    if N.busy then return nil,'A native read is already running.' end
    N.busy=true
    local ok,result=pcall(decompile,object)
    N.busy=false
    if not ok then return nil,'Native reader: '..tostring(result) end
    if type(result)~='string' or #result==0 then return nil,'Native reader returned no text.' end
    return result,'Native reader (owned experience); fidelity unverified'
end
return N
