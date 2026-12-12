local D={}
function D.new(limit) return {items={},active=nil,limit=limit or 8,nextId=0} end
function D.open(state,key,name,source)
    for _,doc in ipairs(state.items) do if doc.key==key then state.active=doc;return doc end end
    if #state.items>=state.limit then return nil,'Close a tab before opening another' end
    state.nextId+=1
    local doc={id=state.nextId,key=key,name=name,original=source or '',result='',report='',mode='Source',page=1}
    state.items[#state.items+1]=doc;state.active=doc;return doc
end
function D.select(state,id)
    for _,doc in ipairs(state.items) do if doc.id==id then state.active=doc;return doc end end
end
function D.close(state,id)
    for i,doc in ipairs(state.items) do
        if doc.id==id then
            table.remove(state.items,i)
            if state.active==doc then state.active=state.items[math.min(i,#state.items)] end
            return true
        end
    end
    return false
end
function D.update(doc,source,limit)
    if #source>limit then return false,'Source exceeds limit' end
    doc.original=source;doc.result='';doc.report='';doc.page=1;return true
end
return D
