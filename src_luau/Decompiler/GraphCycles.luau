-- Iterative Kosaraju: actual strongly connected regions, no recursion.
local C={}
function C.inspect(graph)
    local blocks=graph.blocks;local seen,order={},{}
    for id,b in ipairs(blocks) do
        if b.reachable and not seen[id] then
            local stack={{id=id,next=1}};seen[id]=true
            while #stack>0 do
                local top=stack[#stack];local target=blocks[top.id].succ[top.next]
                if target then top.next+=1;if not seen[target] then seen[target]=true;stack[#stack+1]={id=target,next=1} end
                else order[#order+1]=top.id;table.remove(stack) end
            end
        end
    end
    local assigned,regions={},{};local cyclic=0
    for i=#order,1,-1 do
        local id=order[i]
        if not assigned[id] then
            local region={};local stack={id};assigned[id]=true
            while #stack>0 do
                local v=table.remove(stack);region[#region+1]=v
                for _,p in ipairs(blocks[v].pred) do if blocks[p].reachable and not assigned[p] then assigned[p]=true;stack[#stack+1]=p end end
            end
            table.sort(region);local loop=#region>1
            if not loop then for _,s in ipairs(blocks[id].succ) do if s==id then loop=true end end end
            if loop then cyclic+=1 end
            regions[#regions+1]={blocks=region,cyclic=loop}
        end
    end
    return {regions=regions,cyclic=cyclic}
end
return C
