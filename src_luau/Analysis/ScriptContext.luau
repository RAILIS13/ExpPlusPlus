-- Metadata classification only. Never attempts to recover server-only source.
local C={}
function C.classify(class,runContext,path)
 path=path or ''
 local private=path=='ServerScriptService' or path=='ServerStorage' or path:match('^ServerScriptService%.')~=nil or path:match('^ServerStorage%.')~=nil
 if private then return 'Server-only container; source requires authorized project access' end
 if class=='LocalScript' then return 'Client script; execution depends on placement' end
 if class=='ModuleScript' then return 'Module; runs in the context of its caller' end
 if class=='Script' then
  if runContext=='Client' then return 'Client RunContext script' end
  if runContext=='Server' then return 'Server RunContext script; do not assume source is replicated' end
  if runContext=='Plugin' then return 'Studio plugin context' end
  return 'Legacy script; execution depends on placement'
 end
 return 'Not a script'
end
function C.describe(obj)
 local context='';if obj:IsA('BaseScript') then local ok,v=pcall(function() return obj.RunContext.Name end);if ok then context=v end end
 return C.classify(obj.ClassName,context,obj:GetFullName())
end
return C
