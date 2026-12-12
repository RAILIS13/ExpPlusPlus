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
    doc.history=doc.history or Modules.EditHistory.new(doc.original)
    Modules.EditHistory.commit(doc.history,source)
    doc.original=source;doc.result='';doc.report='';doc.page=1;doc.renamedFor=nil;return true
end
function D.travel(doc,direction)
    if not doc.history then return nil end
    local source=direction=='undo' and Modules.EditHistory.undo(doc.history) or nil
    if direction=='redo' then source=Modules.EditHistory.redo(doc.history) end
    if source==nil then return nil end
    doc.original=source;doc.result='';doc.report='';doc.page=1;doc.renamedFor=nil;return source
end
return D
