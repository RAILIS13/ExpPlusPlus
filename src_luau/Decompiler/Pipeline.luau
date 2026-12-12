local P={}
local C=Modules.Config
function P.clear() end
function P.open(record,player)
    local source,reason=Modules.SourceProvider.open(record,player==true)
    if not source then return nil,reason end
    if type(source)~='string' then return nil,'Source unavailable' end
    if #source>C.MaxSource then return nil,'Source exceeds mobile limit; not truncated.' end
    if record.object then local ok,context=pcall(Modules.ScriptContext.describe,record.object);if ok then reason=(reason or 'Source ready')..' | '..context end end
    return source,reason or 'Source ready'
end
function P.rename(source)
    if #source>C.MaxSource then return source,{changed=0,reason='Mobile limit'} end
    local ok,result,report=pcall(Modules.Renamer.run,source)
    if not ok then return source,{changed=0,reason='Original retained: '..tostring(result)} end
    local extraOk,extra,evidence=pcall(Modules.BindingHints.run,result)
    if extraOk and #evidence>0 then
        result=extra;report.evidence=report.evidence or {};report.renames=report.renames or {}
        for _,e in ipairs(evidence) do table.insert(report.evidence,e);table.insert(report.renames,e.original..' -> '..e.suggested) end
        report.changed+=#evidence
    end
    if result==source then return source,report end
    local original=Modules.SyntaxGuard.check(source)
    local valid,err=Modules.SyntaxGuard.check(result)
    if original==false or valid==false then
        return source,{changed=0,reason='Syntax check rejected transformation: '..tostring(err or 'compiler unavailable or invalid original')}
    end
    if valid==true and original==true then report.reason='Syntax checked; semantic equivalence not proven';report.verified=true else report.reason='Unverified preview: compiler unavailable; original retained separately';report.verified=false end
    return result,report
end
return P
