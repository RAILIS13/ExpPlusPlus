local D={}
function D.parse(message)
    message=tostring(message)
    local source,line=message:match("Script '([^']+)', Line (%d+)")
    local column
    if not line then source,line,column=message:match('^([^\n]-):(%d+):(%d+):') end
    if not line then source,line=message:match('^([^\n]-):(%d+):') end
    return {source=source,line=tonumber(line),column=tonumber(column),message=message}
end
-- Literal filter and severity counts are pure, independently testable.
function D.filter(items,query,mode)
    local out,counts={},{Info=0,Warning=0,Error=0}
    local needle=tostring(query or ''):lower()
    for _,r in ipairs(items) do
        counts[r.level]=(counts[r.level] or 0)+1
        local match=mode==nil or mode=='All' or mode==r.level or (mode=='Problems' and (r.level=='Warning' or r.level=='Error'))
        if match and (needle=='' or r.message:lower():find(needle,1,true)) then out[#out+1]=r end
    end
    return out,counts
end
function D.bottom(count,rowHeight,windowHeight)
    return math.max(0,count*rowHeight-math.max(0,windowHeight))
end
function D.new(limit)
    limit=math.clamp(math.floor(tonumber(limit) or 120),1,500)
    local state={items={},limit=limit}
    function state.add(message,level)
        local record=D.parse(message);record.level=level or 'Info';record.message=record.message:sub(1,2000)
        if #state.items>=limit then table.remove(state.items,1) end;state.items[#state.items+1]=record;return record
    end
    function state.clear() table.clear(state.items) end
    return state
end
return D
