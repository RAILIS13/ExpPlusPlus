local Lexer=Modules.Lexer
local Renamer={}
local function inferred(rhs)
    local n=rhs:match(':GetService%s*%(%s*["\']([%a_][%w_]*)["\']%s*%)') or rhs:match(':WaitForChild%s*%(%s*["\']([%a_][%w_]*)["\']%s*%)') or rhs:match(':FindFirstChild%s*%(%s*["\']([%a_][%w_]*)["\']%s*%)')
    if n then return n end
    n=rhs:match('^Instance%.new%s*%(%s*["\']([%a_][%w_]*)["\']%s*%)$')
    if n then return n end
    if rhs:match('^script%.Parent$') then return 'RootGui' end
    if rhs:match('^string%.split%s*%(') then return 'lines' end
    if rhs:match('^#%s*[%a_][%w_]*$') then return 'count' end
    if rhs:match('^%{%s*%}$') then return 'items' end
    n=Modules.ContextHints.infer(rhs) or Modules.AdvancedHints.infer(rhs) or Modules.ExpressionHints.infer(rhs) or Modules.FlowHints.infer(rhs) or Modules.AdvancedHints.more(rhs); if n then return n end
    n=rhs:match('%.([%a_][%w_]*)$'); if n then return n end
end
local reserved={['and']=true,['break']=true,['do']=true,['else']=true,['elseif']=true,['end']=true,['false']=true,['for']=true,['function']=true,['if']=true,['in']=true,['local']=true,['nil']=true,['not']=true,['or']=true,['repeat']=true,['return']=true,['then']=true,['true']=true,['until']=true,['while']=true,['continue']=true,['type']=true,['export']=true}
function Renamer.run(source)
    local ok,t=pcall(Lexer.scan,source)
    if not ok then return source,{changed=0,reason=tostring(t)} end
    local sig,used,lines={}, {},{}
    for _,x in ipairs(t) do
        if x.kind~='space' and x.kind~='comment' then
            sig[#sig+1]=x; x.index=#sig
            lines[x.line]=lines[x.line] or {}; table.insert(lines[x.line],x)
            if x.kind=='id' then used[x.text]=true end
        end
    end
    local function at(i) return sig[i] and sig[i].text or '' end
    -- Typed source is not transformed by this deliberately conservative pass.
    for i,x in ipairs(sig) do
        if x.text=='::' or ((x.text=='type' or x.text=='export') and x.kind=='id') or (x.text==':' and at(i+2)~='(') then
            return source,{changed=0,reason='Unsupported type or method syntax; original retained'}
        end
    end
    local scoped,scopeError=pcall(Modules.ScopeMap.build,sig)
    if not scoped then return source,{changed=0,reason=tostring(scopeError)} end
    local candidates={}
    local usage=Modules.UsageHints.collect(sig)
    local function isGenerated(name) return name:match('^v%d+$') or name:match('^v_u_%d+$') or name:match('^var%d+$') or name:match('^r%d+$') or name:match('^l_%w+_%d+$') end
    local function add(old,token,name,stop,scope)
        if not isGenerated(old) or not name or not name:match('^[%a_][%w_]*$') then return end
        if candidates[old]~=nil then candidates[old]=false;return end
        candidates[old]={token=token,name=name,stop=stop,scope=scope}
    end
    local sourceLines=string.split(source,'\n')
    for line=1,(sig[#sig] and sig[#sig].line or 0) do
        local a=lines[line]
        if a and a[1].text=='local' and a[3] and a[3].text=='=' then
            local joined=table.clone(a);local depth=0
            for j=4,#joined do local v=joined[j].text;if v=='(' or v=='{' or v=='[' then depth+=1 elseif v==')' or v=='}' or v==']' then depth-=1 end end
            local nextLine=line+1
            while depth>0 and nextLine<=line+40 and nextLine<=(sig[#sig] and sig[#sig].line or 0) do
                for _,tok in ipairs(lines[nextLine] or {}) do
                    joined[#joined+1]=tok;local v=tok.text;if v=='(' or v=='{' or v=='[' then depth+=1 elseif v==')' or v=='}' or v==']' then depth-=1 end
                end
                nextLine+=1
            end
            if depth==0 then a=joined end
        end
        if a and a[1].text=='local' then
            if #a>=4 and a[2].text=='function' and a[3].kind=='id' and a[4].text=='(' then
                local hint=sourceLines[line]:match('%-%-%s*name:%s*([%a_][%w_]*)')
                add(a[3].text,a[3],hint,a[3].index,a[1].scope)
            elseif #a>=4 and a[2].kind=='id' and a[3].text=='=' then
                local balance,valid=0,true
                for k=4,#a do
                    local v=a[k].text
                    if v=='(' or v=='{' or v=='[' then balance+=1 elseif v==')' or v=='}' or v==']' then balance-=1 end
                    if balance<0 or v==';' or v=='function' or v=='if' or v=='then' or v=='do' or v=='end' or v=='local' or (v==',' and balance==0) then valid=false end
                end
                local last=a[#a]
                if last.kind=='symbol' and not ({[')']=true,['}']=true,[']']=true})[last.text] and not last.text:match('^%d$') then valid=false end
                local follow=at(last.index+1)
                if ({['(']=true,['{']=true,['.']=true,[':']=true,['[']=true,['+']=true,['-']=true,['*']=true,['/']=true,['%']=true,['^']=true,['..']=true,['and']=true,['or']=true,['==']=true,['~=']=true,['<']=true,['>']=true,['<=']=true,['>=']=true})[follow] or (sig[last.index+1] and sig[last.index+1].kind=='string') then valid=false end
                if valid and balance==0 then
                    local rhs=source:sub(a[4].a,last.b):gsub("%s+"," ")
                    add(a[2].text,a[2],inferred(rhs) or usage[a[2].text],last.index,a[1].scope)
                end
            end
        end
    end
    -- Mark all possible local/for/function binding headers. Ambiguity rejects that name.
    local headers={}
    for i,x in ipairs(sig) do
        if x.text=='local' or x.text=='for' then
            local j=i+1
            if at(j)=='function' then j+=1 end
            while sig[j] and sig[j].kind=='id' do
                headers[j]=true; j+=1
                if at(j)~=',' then break end
                j+=1
            end
        end
        if x.text=='function' then
            local j=i+1
            while sig[j] and at(j)~='(' do headers[j]=true; j+=1 end
            if sig[j] then
                j+=1; local d=1
                while sig[j] and d>0 do
                    if at(j)=='(' then d+=1 elseif at(j)==')' then d-=1 end
                    headers[j]=true; j+=1
                end
            end
        end
    end
    local replacements,report,evidence={},{},{}
    -- Build an identifier index once instead of rescanning all tokens for every candidate.
    local occurrences={};local curly=0
    for i,x in ipairs(sig) do
        if x.text=='{' then curly+=1 elseif x.text=='}' then curly-=1 end
        if x.kind=='id' and candidates[x.text] then
            local refs=occurrences[x.text] or {};occurrences[x.text]=refs
            refs[#refs+1]={token=x,index=i,curly=curly}
        end
    end
    local names={}; for old,c in pairs(candidates) do if c then names[#names+1]=old end end; table.sort(names)
    for _,old in ipairs(names) do
        local c=candidates[old]; local refs={}; local safe=true
        for _,entry in ipairs(occurrences[old] or {}) do
            local i,x=entry.index,entry.token
            if x==c.token then refs[#refs+1]=x
            elseif at(i-1)=='.' or at(i-1)==':' then -- Member name, not a binding.
            elseif i<=c.stop or headers[i] or not Modules.ScopeMap.contains(c.scope,x.scope) or (entry.curly>0 and at(i+1)=='=') then safe=false; break
            else refs[#refs+1]=x end
        end
        if safe and not reserved[c.name] then
            local n=c.name; local k=2
            while used[n] or reserved[n] do n=c.name..k; k+=1 end
            used[n]=true
            for _,x in ipairs(refs) do replacements[x.a]=n end
            report[#report+1]=old..' -> '..n
            evidence[#evidence+1]={original=old,suggested=n,line=c.token.line,references=#refs-1,confidence='heuristic'}
        end
    end
    local out={}; for _,x in ipairs(t) do out[#out+1]=replacements[x.a] or x.text end
    return table.concat(out),{changed=#report,renames=report,evidence=evidence,reason='Scope-aware conservative pass; names are inferred'}
end
return Renamer
