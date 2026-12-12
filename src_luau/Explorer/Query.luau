-- Bounded, literal search. No user-controlled Lua patterns.
local Q={}
local function contains(hay,needle)
    if not needle:find('*',1,true) then return hay:find(needle,1,true)~=nil end
    local pos=1
    for _,piece in ipairs(string.split(needle,'*')) do
        if piece~='' then local a,b=hay:find(piece,pos,true);if not a then return false end;pos=b+1 end
    end
    return true
end
function Q.compile(query)
    if type(query)~='string' or #query>512 then return nil,'Search limit: 512 bytes' end
    local terms,buf,quoted={}, {},false
    local function push()
        if #buf==0 then return end
        local raw=table.concat(buf):lower();table.clear(buf)
        local neg=raw:sub(1,1)=='!';if neg then raw=raw:sub(2) end
        if raw=='' then return end
        local key,val=raw:match('^(%a+):(.+)$')
        if key~='class' and key~='name' and key~='path' then key='path';val=raw end
        terms[#terms+1]={key=key,value=val,neg=neg}
    end
    for i=1,#query do
        local c=query:sub(i,i)
        if c=='"' then quoted=not quoted
        elseif not quoted and c:match('%s') then push()
        else buf[#buf+1]=c end
    end
    if quoted then return nil,'Unclosed quote' end
    push();if #terms>32 then return nil,'Search limit: 32 terms' end
    return terms
end
function Q.test(r,terms)
    for _,t in ipairs(terms) do
        local yes
        if t.key=='class' then
            local v=r.class:lower();yes=t.value:find('*',1,true) and contains(v,t.value) or v==t.value
        elseif t.key=='name' then yes=contains((r.name or r.path):lower(),t.value)
        else yes=contains(r.path:lower(),t.value) end
        if yes==t.neg then return false end
    end
    return true
end
function Q.matches(r,query)
    local terms=Q.compile(query);return terms~=nil and Q.test(r,terms)
end
return Q
