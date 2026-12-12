-- Exp++ V12 | Explicit Studio test recording and offline inference
local Modules = {}
Modules.TraceVerifier = (function()
-- Passive inference over explicitly supplied, authorized synthetic/test traces.
-- No discovery of scripts, interception, automatic actions, or network calls.
local V={}
local MAX=4096
local function label(s)
    return type(s)=='string' and #s>=1 and #s<=80 and not s:find('[%c]') and utf8.len(s)~=nil
end
local function finite(n) return type(n)=='number' and n==n and math.abs(n)<math.huge end
local function validate(rows)
    assert(type(rows)=='table' and #rows<=MAX,'Expected up to 4096 observations')
    local count=0
    for k in pairs(rows) do assert(type(k)=='number' and k%1==0 and k>=1 and k<=#rows,'Expected dense observation array');count+=1 end
    assert(count==#rows,'Expected dense observation array')
    for i,r in ipairs(rows) do
        assert(type(r)=='table' and label(r.before) and label(r.event) and label(r.after),'Invalid observation '..i)
        assert(r.seconds==nil or (finite(r.seconds) and r.seconds>=0 and r.seconds<=86400),'Invalid duration '..i)
    end
    return rows
end
local function keys(t)
    local out={};for k in pairs(t) do out[#out+1]=k end;table.sort(out);return out
end
function V.learn(rows,minSupport)
    validate(rows);assert(#rows>0,'No training observations')
    minSupport=minSupport or 2;assert(finite(minSupport) and minSupport%1==0 and minSupport>=1 and minSupport<=MAX,'Invalid minimum support')
    local model={states={},transitions={},index={},observations=#rows,accepted=0,ambiguous=0,insufficient=0,minSupport=minSupport}
    local groups={}
    for _,r in ipairs(rows) do
        model.states[r.before]=true;model.states[r.after]=true
        groups[r.before]=groups[r.before] or {};local events=groups[r.before]
        events[r.event]=events[r.event] or {count=0,targets={},timed=0};local g=events[r.event]
        g.count+=1;g.targets[r.after]=(g.targets[r.after] or 0)+1
        if r.seconds~=nil then g.timed+=1;g.min=math.min(g.min or r.seconds,r.seconds);g.max=math.max(g.max or r.seconds,r.seconds) end
    end
    for _,state in ipairs(keys(groups)) do
        for _,event in ipairs(keys(groups[state])) do
            local g=groups[state][event];local targets=keys(g.targets)
            local edge={before=state,event=event,support=g.count,targets=g.targets,timed=g.timed,minSeconds=g.min,maxSeconds=g.max}
            if #targets>1 then edge.status='ambiguous';model.ambiguous+=1
            elseif g.count<minSupport then edge.status='insufficient';model.insufficient+=1
            else edge.status='accepted';edge.after=targets[1];model.accepted+=1 end
            model.transitions[#model.transitions+1]=edge
            model.index[state]=model.index[state] or {};model.index[state][event]=edge
        end
    end
    return model
end
function V.predict(model,state,event)
    local edges=model.index[state];local edge=edges and edges[event]
    if edge then return edge.after,edge.status end
    return nil,'unknown'
end
function V.verify(model,rows)
    validate(rows)
    local report={total=#rows,correct=0,incorrect=0,unknown=0,ambiguous=0,insufficient=0,examples={}}
    for i,r in ipairs(rows) do
        local predicted,status=V.predict(model,r.before,r.event)
        if status=='accepted' then
            if predicted==r.after then report.correct+=1 else report.incorrect+=1;status='incorrect' end
        else report[status]+=1 end
        if predicted~=r.after and #report.examples<20 then report.examples[#report.examples+1]={index=i,expected=r.after,predicted=predicted,status=status} end
    end
    report.coverage=report.total>0 and (report.correct+report.incorrect)/report.total or nil
    local evaluated=report.correct+report.incorrect
    report.accuracy=evaluated>0 and report.correct/evaluated or nil
    return report
end
function V.generate(model)
    local lines={'-- Exp++ V12: inferred TEST model; NOT recovered source.', '-- Pure state transition function. No Roblox side effects.','local transitions = {'}
    local previous=nil
    for _,e in ipairs(model.transitions) do
        if e.status=='accepted' then
            if e.before~=previous then
                if previous then lines[#lines+1]='    },' end
                lines[#lines+1]='    ['..string.format('%q',e.before)..'] = {';previous=e.before
            end
            lines[#lines+1]='        ['..string.format('%q',e.event)..'] = '..string.format('%q',e.after)..', -- '..e.support..' observations'
        end
    end
    if previous then lines[#lines+1]='    },' end
    lines[#lines+1]='}'
    lines[#lines+1]='return function(state, event)'
    lines[#lines+1]='    local events = transitions[state]'
    lines[#lines+1]='    if events and events[event] ~= nil then return events[event], true end'
    lines[#lines+1]='    return nil, false -- Unknown; do not invent a transition.'
    lines[#lines+1]='end'
    return table.concat(lines,'\n')
end
function V.describe(model,report)
    local out={string.format('Training: %d observations | %d accepted | %d ambiguous | %d insufficient',model.observations,model.accepted,model.ambiguous,model.insufficient)}
    if report then
        out[#out+1]=string.format('Validation: %d | correct %d | wrong %d | unknown %d | ambiguous %d | insufficient %d',report.total,report.correct,report.incorrect,report.unknown,report.ambiguous,report.insufficient)
        out[#out+1]='Coverage: '..(report.coverage and string.format('%.1f%%',report.coverage*100) or 'N/A')..' | accuracy on predictions: '..(report.accuracy and string.format('%.1f%%',report.accuracy*100) or 'N/A')
    end
    for _,e in ipairs(model.transitions) do
        local candidates={};for _,target in ipairs(keys(e.targets)) do candidates[#candidates+1]=target..' ('..e.targets[target]..')' end
        local timing=e.timed>0 and string.format(' | observed %.3f–%.3fs (%d)',e.minSeconds,e.maxSeconds,e.timed) or ''
        out[#out+1]=string.format('%s + %s => %s [%s; n=%d]%s',e.before,e.event,table.concat(candidates,', '),e.status,e.support,timing)
    end
    return table.concat(out,'\n')
end
return V

end)()
Modules.TestTraceRecorder = (function()
-- Opt-in Studio test helper. Use explicit labels from your own test harness.
-- This is not a passive observer of arbitrary live instances or scripts.
local R={}
function R.new(runService,clock)
    assert(runService:IsStudio(),'Trace recording is available only in Studio tests')
    clock=clock or os.clock
    local rows={};local api={};local pending=nil
    function api.begin(before,event)
        assert(not pending,'Finish the current test observation first')
        assert(#rows<4096,'Trace limit reached')
        pending={before=before,event=event,started=clock()}
    end
    function api.finish(after)
        assert(pending,'No active test observation')
        local record={before=pending.before,event=pending.event,after=after,seconds=clock()-pending.started}
        -- Validates the input without executing the model or the experiment.
        Modules.TraceVerifier.learn({record},1)
        rows[#rows+1]=record;pending=nil
    end
    function api.cancel() pending=nil end
    function api.snapshot() local out={};for i,r in ipairs(rows) do out[i]=table.clone(r) end;return out end
    function api.clear() pending=nil;table.clear(rows) end
    return api
end
return R

end)()
return Modules
