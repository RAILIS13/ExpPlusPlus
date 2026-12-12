local S={}
local continuation={['=']=true,['(']=true,['[']=true,['{']=true,[',']=true,['return']=true,['+']=true,['-']=true,['*']=true,['/']=true,['//']=true,['%']=true,['^']=true,['..']=true,['and']=true,['or']=true,['not']=true,['==']=true,['~=']=true,['<']=true,['>']=true,['<=']=true,['>=']=true,['.']=true,[':']=true}
function S.build(sig)
    local root={kind='root'}
    local scope=root
    local function push(kind) scope={kind=kind,parent=scope} end
    local function pop(kind)
        if not scope.parent or (kind and scope.kind~=kind) then error('Ambiguous scope') end
        scope=scope.parent
    end
    for i,t in ipairs(sig) do
        t.scope=scope
        if t.kind=='id' then
            local v=t.text
            if v=='repeat' or v=='until' then error('repeat/until: original retained') end
            if v=='if' then
                local prev=sig[i-1]
                if prev and (continuation[prev.text] or (prev.line==t.line and not ({['then']=true,['do']=true,['else']=true,['end']=true,[';']=true})[prev.text])) then error('Possible if expression: original retained') end
            elseif v=='function' then push('function')
            elseif v=='then' then push('branch')
            elseif v=='do' then push('block')
            elseif v=='elseif' then pop('branch')
            elseif v=='else' then pop('branch');push('branch')
            elseif v=='end' then pop() end
        end
    end
    if scope~=root then error('Unbalanced scopes') end
    return root
end
function S.contains(parent,child)
    while child do if child==parent then return true end;child=child.parent end
    return false
end
return S
