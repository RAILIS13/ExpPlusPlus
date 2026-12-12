local F={}
function F.analyze(words)
    local ops=Modules.Opcodes;local rows,byPc={},{};local pc=1
    while pc<=#words do
        local w=words[pc];local o=assert(ops[bit32.band(w,255)],'Unknown opcode')
        assert(pc+o.size-1<=#words,'Missing AUX')
        local a,b,c=bit32.extract(w,8,8),bit32.extract(w,16,8),bit32.extract(w,24,8)
        local d=bit32.extract(w,16,16);if d>=32768 then d-=65536 end
        local target
        if o.jump then target=pc+d+1 elseif o.fast then target=pc+c+2 elseif o.name=='LOADB' and c~=0 then target=pc+c+1 elseif o.name=='JUMPX' then local e=bit32.extract(w,8,24);if e>=8388608 then e-=16777216 end;target=pc+e+1 end
        local r={pc=pc,name=o.name,a=a,b=b,c=c,d=d,target=target,nextPc=pc+o.size,fall=o.fall and not(o.name=='LOADB' and c~=0),aux=o.size==2 and words[pc+1] or nil}
        rows[#rows+1]=r;byPc[pc]=r;pc+=o.size
    end
    local leaders={[1]=true};local branches=0
    for _,r in ipairs(rows) do
        if r.target then assert(byPc[r.target],'Invalid jump target');leaders[r.target]=true;branches+=1 end
        if (r.target or not r.fall) and byPc[r.nextPc] then leaders[r.nextPc]=true end
    end
    local blocks=0;local lines={};local backwardEdges,returns,conditionalEdges=0,0,0
    for _,r in ipairs(rows) do
        if r.target and r.target<=r.pc then backwardEdges+=1 end
        if r.target and r.fall then conditionalEdges+=1 end
        if r.name=='RETURN' then returns+=1 end
        if leaders[r.pc] then blocks+=1;lines[#lines+1]='-- Block '..blocks end
        lines[#lines+1]=string.format('%04d %-18s A=%d B=%d C=%d D=%d',r.pc,r.name,r.a,r.b,r.c,r.d)..(r.aux and string.format(' AUX=%08x',r.aux) or '')..(r.target and (' -> '..r.target) or '')
    end
    local visited,stack={},{};if byPc[1] then stack[1]=1 end
    while #stack>0 do local pc0=table.remove(stack);if not visited[pc0] then visited[pc0]=true;local r=byPc[pc0];if r.target and not visited[r.target] then stack[#stack+1]=r.target end;if r.fall and byPc[r.nextPc] and not visited[r.nextPc] then stack[#stack+1]=r.nextPc end end end
    local reachable,unreachable=0,0;for _,r in ipairs(rows) do if visited[r.pc] then reachable+=1 else unreachable+=1 end end
    local graph=Modules.Graph.build(rows)
    return table.concat(lines,'\n'),{edges=graph.edges,joins=graph.joins,reachableBlocks=graph.reachable,unreachableBlocks=graph.unreachable,blocks=blocks,branches=branches,operations=#rows,backwardEdges=backwardEdges,conditionalEdges=conditionalEdges,returns=returns,reachable=reachable,unreachable=unreachable},graph
end
return F
