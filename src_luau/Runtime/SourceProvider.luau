local S={}
function S.open(record,studio)
    if type(record.source)=='string' then return record.source,'Supplied source' end
    local o=record.object
    if not o or not o.Parent then return nil,'Object removed' end
    if not o:IsA('LuaSourceContainer') then return nil,'Select a script or use Properties' end
    if studio then
        local ok,text=pcall(function() return game:GetService('ScriptEditorService'):GetEditorSource(o) end)
        if ok and type(text)=='string' then return text,'Studio editor source' end
    end
    local supplied=o:GetAttribute('SourceText')
    if type(supplied)=='string' then return supplied,'Explicitly supplied source' end
    if not studio and Modules.Access.owned() then return Modules.NativeSource.read(o) end
    return nil,'No supplied source. Paste your own code or attach SourceText.'
end
return S
