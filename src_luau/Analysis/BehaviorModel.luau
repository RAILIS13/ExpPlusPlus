-- Explicitly authored state-machine specification for recovering your own lost logic.
-- Does not inspect live events, remotes, other games, or generate executable server code.
local B={}
local function label(s) return type(s)=='string' and #s>0 and #s<=80 and not s:find('[%c]') end
function B.validate(spec)
    assert(type(spec)=='table' and type(spec.states)=='table' and type(spec.transitions)=='table','Expected states and transitions arrays')
    assert(#spec.states>0 and #spec.states<=100 and #spec.transitions<=500,'Specification limits')
    local known,map={},{}
    for _,s in ipairs(spec.states) do assert(label(s) and not known[s],'Invalid or duplicate state');known[s]=true;map[s]={} end
    assert(known[spec.initial],'Initial state missing')
    for _,t in ipairs(spec.transitions) do
        assert(type(t)=='table' and known[t.from] and known[t.to] and label(t.event),'Invalid transition')
        assert(not map[t.from][t.event],'Ambiguous transition');map[t.from][t.event]=t.to
    end
    local seen={[spec.initial]=true};local q={spec.initial}
    while #q>0 do local s=table.remove(q);for _,nextState in pairs(map[s]) do if not seen[nextState] then seen[nextState]=true;q[#q+1]=nextState end end end
    local unreachable={};for _,s in ipairs(spec.states) do if not seen[s] then unreachable[#unreachable+1]=s end end
    return {initial=spec.initial,map=map,unreachable=unreachable}
end
function B.simulate(model,events)
    assert(type(events)=='table' and #events<=1000,'Event limit');local state=model.initial;local trace={state}
    for _,event in ipairs(events) do assert(label(event),'Invalid event');state=model.map[state][event] or state;trace[#trace+1]=state end
    return trace
end
function B.describe(spec)
    local model=B.validate(spec);local out={'-- User-authored behavior model; hypothesis, not recovered server source.','Initial: '..model.initial}
    for _,t in ipairs(spec.transitions) do out[#out+1]=t.from..' -- '..t.event..' --> '..t.to end
    out[#out+1]='Unreachable states: '..(#model.unreachable>0 and table.concat(model.unreachable,', ') or 'none')
    return table.concat(out,'\n')
end
return B
