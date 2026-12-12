-- Conservative supplementary pass. Only unique generated binding names are changed.
local H={}
local reserved={};for w in ('and break do else elseif end false for function if in local nil not or repeat return then true until while continue type export self'):gmatch('%S+') do reserved[w]=true end
local events={InputBegan={'input','gameProcessed'},InputEnded={'input','gameProcessed'},InputChanged={'input','gameProcessed'},PlayerAdded={'player'},PlayerRemoving={'player'},CharacterAdded={'character'},CharacterRemoving={'character'},ChildAdded={'child'},ChildRemoved={'child'},DescendantAdded={'descendant'},DescendantRemoving={'descendant'},Touched={'otherPart'},TouchEnded={'otherPart'},Heartbeat={'deltaTime'},RenderStepped={'deltaTime'},Stepped={'time','deltaTime'},Activated={'input','clickCount'}}
local returns={pcall={'success','result'},xpcall={'success','result'},['string.find']={'matchStart','matchEnd'},['string.gsub']={'replacedText','replacementCount'},['coroutine.resume']={'success','result'},['math.modf']={'integerPart','fractionalPart'},['math.frexp']={'mantissa','exponent'},['math.noise']={'noise'}}
local methods={GetBoundingBox={'boundsCFrame','boundsSize'},WorldToViewportPoint={'viewportPoint','onScreen'},WorldToScreenPoint={'screenPoint','onScreen'},GetUserThumbnailAsync={'thumbnail','isReady'},GetGuiInset={'topLeftInset','bottomRightInset'},GetMouseDelta={'mouseDelta'},ToEulerAnglesXYZ={'angleX','angleY','angleZ'},ToOrientation={'angleX','angleY','angleZ'}}
local function generated(n) return n:match('^v%d+$') or n:match('^v_u_%d+$') or n:match('^var%d+$') or n:match('^r%d+$') or n:match('^p%d+$') or n:match('^a%d+$') or n:match('^l_%w+_%d+$') end
function H.run(source)
    local tokens=Modules.Lexer.scan(source);local sig,used={},{}
    for _,x in ipairs(tokens) do if x.kind~='space' and x.kind~='comment' then sig[#sig+1]=x;if x.kind=='id' then used[x.text]=true end end end
    local function at(i) return sig[i] and sig[i].text or '' end
    for i,t in ipairs(sig) do
        if t.text=='::' or t.text=='type' or t.text=='export' or (t.text==':' and at(i+2)~='(') then return source,{} end
    end
    Modules.ScopeMap.build(sig)
    local hints=Modules.UsageHints.collect(sig)
    local candidates,bindings={},{}
    local function bind(i,scope,stop,hint,kind)
        local t=sig[i];if not t or t.kind~='id' then return end
        local old=t.text;bindings[old]=(bindings[old] or 0)+1
        if generated(old) and hint and hint:match('^[%a_][%w_]*$') then candidates[old]={i=i,scope=scope,stop=stop,hint=hint,kind=kind} end
    end
    local function namesAt(i)
        local names={};while sig[i] and sig[i].kind=='id' and not reserved[at(i)] do names[#names+1]=i;i+=1;if at(i)~=',' then break end;i+=1 end
        return names,i
    end
    for i,t in ipairs(sig) do
        if t.text=='local' then
            if at(i+1)=='function' then bind(i+2,t.scope,i+2,nil,'function')
            else
                local names,j=namesAt(i+1);local multi=nil
                if #names>1 and at(j)=='=' then
                    local first=at(j+1);local dot=at(j+2);local second=at(j+3)
                    if dot=='.' and at(j+4)=='(' then multi=returns[first..'.'..second]
                    elseif dot=='(' then multi=returns[first]
                    elseif dot==':' and at(j+4)=='(' then multi=methods[second] end
                    if multi then
                        local start=dot=='(' and j+2 or j+4;local depth=0;local endAt=nil
                        for k=start,#sig do local v=at(k);if v=='(' then depth+=1 elseif v==')' then depth-=1;if depth==0 then endAt=k;break end end end
                        -- Only an isolated call on its own line or before a statement terminator.
                        local following=endAt and sig[endAt+1]
                        local continuation={['and']=true,['or']=true,['not']=true,['in']=true};local stopwords={['local']=true,['return']=true,['end']=true,['else']=true,['elseif']=true,['if']=true,['for']=true,['while']=true,[';']=true}
                        if not endAt or (following and not stopwords[following.text] and (following.line==sig[endAt].line or following.kind~='id' or continuation[following.text])) then multi=nil else j=endAt end
                    end
                end
                for k,idx in ipairs(names) do bind(idx,t.scope,j,multi and multi[k] or nil,'multiple result') end
            end
        elseif t.text=='function' then
            local j=i+1;while sig[j] and at(j)~='(' do j+=1 end
            if sig[j] then
                local names,finish=namesAt(j+1)
                local ev=nil
                if at(i-1)=='(' and at(i-2)=='Connect' and at(i-3)==':' then ev=events[at(i-4)] end
                for k,idx in ipairs(names) do bind(idx,sig[idx].scope,finish,(ev and ev[k]) or hints[at(idx)],'parameter') end
                if at(finish)~=')' then for _,idx in ipairs(names) do candidates[at(idx)]=nil end end
            end
        elseif t.text=='for' then
            local names,j=namesAt(i+1);local hint={}
            if at(j)=='=' then hint[1]='index'
            elseif at(j)=='in' then
                if at(j+1)=='ipairs' then hint={'index','item'} elseif at(j+1)=='pairs' then hint={'key','value'} end
            end
            local stop=nil
            for k=j+1,math.min(#sig,j+100) do if at(k)=='do' then stop=k;break elseif at(k)=='function' or at(k)=='end' or at(k)=='for' then break end end
            for k,idx in ipairs(names) do bind(idx,stop and sig[stop+1] and sig[stop+1].scope or nil,stop or #sig,stop and (hints[at(idx)] or hint[k]) or nil,'loop variable') end
        end
    end
    local replacements,evidence={},{}
    local occurrences={};local curly=0
    for i,x in ipairs(sig) do
        if x.text=='{' then curly+=1 elseif x.text=='}' then curly-=1 end
        if x.kind=='id' and candidates[x.text] then
            local list=occurrences[x.text] or {};occurrences[x.text]=list;list[#list+1]={i=i,x=x,curly=curly}
        end
    end
    local names={};for name in pairs(candidates) do names[#names+1]=name end;table.sort(names)
    for _,old in ipairs(names) do
        local c=candidates[old];local safe=bindings[old]==1 and c.scope~=nil and not reserved[c.hint];local refs={}
        if safe then for _,occ in ipairs(occurrences[old] or {}) do
            local i,x,curly=occ.i,occ.x,occ.curly
            if true then
                if i==c.i then refs[#refs+1]=x
                elseif at(i-1)=='.' or at(i-1)==':' then
                elseif i<=c.stop or not Modules.ScopeMap.contains(c.scope,x.scope) or (curly>0 and at(i+1)=='=') then safe=false;break
                else refs[#refs+1]=x end
            end
        end end
        if safe and #refs>0 then
            local name=c.hint;local suffix=2;while used[name] or reserved[name] do name=c.hint..suffix;suffix+=1 end;used[name]=true
            for _,x in ipairs(refs) do replacements[x.a]=name end
            evidence[#evidence+1]={original=old,suggested=name,line=sig[c.i].line,references=#refs-1,confidence='heuristic: '..c.kind}
        end
    end
    local out={};for _,x in ipairs(tokens) do out[#out+1]=replacements[x.a] or x.text end
    return table.concat(out),evidence
end
return H
