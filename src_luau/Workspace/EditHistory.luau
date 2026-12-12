-- Bounded per-document history; combined budget for past and future snapshots.
local H={}
local function integer(n,default,min,max)
    if type(n)~='number' or n~=n or math.abs(n)==math.huge then n=default end
    return math.clamp(math.floor(n),min,max)
end
function H.new(source,limit,bytes)
    assert(type(source)=='string')
    return {current=source,past={},future={},limit=integer(limit,24,1,100),bytes=integer(bytes,2000000,0,20000000)}
end
function H.usage(h)
    local n=0;for _,s in ipairs(h.past) do n+=#s end;for _,s in ipairs(h.future) do n+=#s end
    return n,#h.past+#h.future
end
local function trim(h,preferred,other)
    local size,count=H.usage(h)
    while size>h.bytes or count>h.limit do
        local stack=#other>0 and other or preferred
        size-=#table.remove(stack,1);count-=1
    end
end
function H.commit(h,text)
    assert(type(text)=='string')
    if text==h.current then return false end
    table.clear(h.future);h.past[#h.past+1]=h.current;h.current=text;trim(h,h.past,h.future);return true
end
function H.undo(h)
    if #h.past==0 then return nil end
    local target=table.remove(h.past);h.future[#h.future+1]=h.current;h.current=target;trim(h,h.future,h.past);return target
end
function H.redo(h)
    if #h.future==0 then return nil end
    local target=table.remove(h.future);h.past[#h.past+1]=h.current;h.current=target;trim(h,h.past,h.future);return target
end
return H
