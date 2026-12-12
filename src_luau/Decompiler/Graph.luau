-- Basic-block graph for explicitly supplied offline bytecode. No execution.
local G={}
function G.build(rows)
    assert(#rows<=20000,'Graph limit')
    local leaders,pcIndex={},{}
    if #rows==0 then return {blocks={},edges=0,loops=0,joins=0,reachable=0,unreachable=0} end
    leaders[rows[1].pc]=true
    for _,r in ipairs(rows) do pcIndex[r.pc]=true end
    for _,r in ipairs(rows) do
        if r.target then assert(pcIndex[r.target],'Invalid target');leaders[r.target]=true end
        if (r.target or not r.fall) and pcIndex[r.nextPc] then leaders[r.nextPc]=true end
    end
    local blocks,byPc={},{};local b
    for _,r in ipairs(rows) do
        if leaders[r.pc] then b={id=#blocks+1,first=r.pc,last=r.pc,count=0,succ={},pred={}};blocks[#blocks+1]=b end
        b.last=r.pc;b.count+=1;b.tail=r;byPc[r.pc]=b.id
    end
    local edges,loops=0,0
    for _,block in ipairs(blocks) do
        local r=block.tail;local targets={}
        if r.target then targets[#targets+1]=r.target end
        if r.fall and byPc[r.nextPc] then targets[#targets+1]=r.nextPc end
        local seen={}
        for _,pc in ipairs(targets) do
            local id=byPc[pc]
            if not seen[id] then seen[id]=true;block.succ[#block.succ+1]=id;local dst=blocks[id];dst.pred[#dst.pred+1]=block.id;edges+=1;if id<=block.id then loops+=1 end end
        end
        block.tail=nil
    end
    local stack={1};local visited={[1]=true};local reachable=0
    while #stack>0 do local id=table.remove(stack);reachable+=1;for _,n in ipairs(blocks[id].succ) do if not visited[n] then visited[n]=true;stack[#stack+1]=n end end end
    local joins=0
    for _,block in ipairs(blocks) do block.reachable=visited[block.id]==true;if #block.pred>1 then joins+=1 end end
    return {blocks=blocks,edges=edges,loops=loops,joins=joins,reachable=reachable,unreachable=#blocks-reachable}
end
function G.describe(g)
    local lines={'-- Offline control-flow graph; backward edges are not proof of loops.'}
    for _,b in ipairs(g.blocks) do
        local to={};for _,id in ipairs(b.succ) do to[#to+1]='B'..id end
        lines[#lines+1]=string.format('B%d [PC %d..%d] %s -> %s',b.id,b.first,b.last,b.reachable and '' or '(unreachable)',#to>0 and table.concat(to,', ') or 'exit')
    end
    local cycleInfo=Modules.GraphCycles.inspect(g)
    lines[#lines+1]=string.format('Reachable cyclic regions: %d',cycleInfo.cyclic)
    for _,r in ipairs(cycleInfo.regions) do if r.cyclic then local ids={};for _,id in ipairs(r.blocks) do ids[#ids+1]='B'..id end;lines[#lines+1]='Cycle region: '..table.concat(ids,', ') end end
    return table.concat(lines,'\n')
end
return G
